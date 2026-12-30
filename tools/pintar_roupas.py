#!/usr/bin/env python3
"""Pinta a roupa do personagem do jogador: a roupa inicial e a roupa de baixo de cada armadura.

Cada texel da textura do corpo sabe em que ponto do corpo está (posição, normal e osso), então os desenhos
(costura, acolchoado, malha de ferro, escamas) seguem o corpo e casam nas emendas do UV. A saída é uma camada
com transparência que o jogo põe por cima do tom de pele (detail_albedo do material): uma por corpo e roupa.

Uso: python3 tools/pintar_roupas.py [roupa ...]      (sem nomes, faz todas)
Saída: assets/modelos/tripo/roupas/<corpo>__<roupa>.webp e saia__<roupa>.webp
       (a malha da saia sai de tests/assar_roupas.tscn).
"""
import io
import json
import os
import struct
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageFilter

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'modelos', 'tripo')
CORPOS = ('jog_base_masculino', 'jog_base_feminino')
LADO = 2048        # o mesmo da pintura do corpo: com menos, uma ilha do UV vaza na vizinha (riscos no rosto)
K = LADO // 1024
TIPOS = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
NCOMP = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}

# ------------------------------------------------------------------ roupas
# torso/manga/perna: (material, cor). "enfeite": cor da barra e das costuras. "couro": cinto e tiras.
# "cano": onde começa a bota na perna (0 = quadril, 1 = tornozelo). Nas armaduras a bota do kit vai por cima e a
# perna de dentro dela é pintada de couro, para nada claro aparecer se a perna furar a bota ao dobrar.
# "cinto": pinta o cinto com fivela. "bota": cor da bota pintada (senão, a do couro).
# "ate": até onde vai a manga (0 = ombro, 1 = pulso). "colete": cor do colete por cima da camisa.
ROUPAS = {
    'inicial': dict(torso=('linho', (196, 178, 146)), manga=('linho', (196, 178, 146)), perna=('la', (84, 72, 62)),
                    colete=(74, 88, 84), enfeite=(136, 88, 58), couro=(84, 58, 40), ate=0.98, faixas=(158, 138, 108), cano=0.9, cinto=True),
    # as armaduras, na cor do kit de cada uma. "luva": a mão inteira de couro, que sai da braçadeira do kit
    'gibao_casca': dict(torso=('couro', (104, 74, 50)), manga=('linho', (146, 126, 96)), perna=('la', (80, 66, 50)),
                        enfeite=(150, 124, 88), couro=(82, 54, 36), bota=(88, 58, 38), luva=(92, 58, 38), ate=0.98),
    'gibao_la': dict(torso=('trico', (182, 168, 140)), manga=('trico', (182, 168, 140)), perna=('la', (108, 84, 62)),
                     enfeite=(96, 64, 44), couro=(88, 58, 40), bota=(88, 56, 38), luva=(92, 58, 40), ate=0.98),
    'couraca_pedra': dict(torso=('acolchoado', (92, 78, 68)), manga=('acolchoado', (92, 78, 68)),
                          perna=('la', (70, 66, 66)), enfeite=(132, 76, 52), couro=(76, 50, 38), bota=(74, 50, 38), luva=(72, 50, 38), ate=0.98),
    'capa_charco': dict(torso=('couro', (68, 66, 48)), manga=('linho', (92, 90, 62)), perna=('la', (64, 60, 46)),
                        enfeite=(142, 112, 70), couro=(62, 54, 38), bota=(60, 58, 44), luva=(64, 62, 48), ate=0.98),
    'manto_sal': dict(torso=('linho', (196, 182, 156)), manga=('linho', (196, 182, 156)),
                      perna=('la', (138, 118, 96)), enfeite=(112, 78, 56), couro=(98, 66, 48), bota=(98, 68, 50), luva=(170, 150, 122), ate=0.98),
    'couraca_ferro': dict(torso=('malha', (104, 108, 114)), manga=('malha', (104, 108, 114)),
                          perna=('acolchoado', (62, 56, 54)), enfeite=(96, 66, 46), couro=(82, 54, 38), bota=(80, 54, 40), luva=(76, 52, 40), ate=0.92),
    'armadura_eco': dict(torso=('acolchoado', (62, 50, 46)), manga=('escama', (118, 74, 66)),
                         perna=('la', (60, 48, 46)), enfeite=(138, 112, 70), couro=(58, 46, 40), bota=(60, 46, 40), luva=(52, 44, 40), ate=0.98),
    'carapaca': dict(torso=('escama', (46, 80, 74)), manga=('escama', (46, 80, 74)), perna=('couro', (62, 50, 44)),
                     enfeite=(160, 144, 112), couro=(62, 48, 40), bota=(58, 46, 40), luva=(56, 44, 40), ate=0.98),
    'couraca_brasa': dict(torso=('malha', (62, 58, 60)), manga=('malha', (62, 58, 60)), perna=('couro', (52, 46, 46)),
                          enfeite=(138, 66, 36), couro=(44, 36, 34), bota=(46, 38, 36), luva=(46, 38, 36), ate=0.98),
    'traje_geada': dict(torso=('trico', (188, 198, 206)), manga=('trico', (188, 198, 206)),
                        perna=('acolchoado', (82, 94, 110)), enfeite=(100, 118, 138), couro=(84, 92, 108), bota=(72, 84, 102), luva=(76, 88, 106), ate=0.98),
    'traje_brasa': dict(torso=('linho', (104, 94, 86)), manga=('linho', (104, 94, 86)), perna=('la', (68, 58, 54)),
                        enfeite=(148, 82, 50), couro=(64, 48, 40), bota=(62, 48, 42), luva=(78, 62, 54), ate=0.98),
    # os conjuntos visuais (scripts/visuais.gd)
    'vigilia': dict(torso=('malha', (128, 104, 78)), manga=('linho', (112, 40, 38)), perna=('la', (62, 40, 38)),
                    enfeite=(176, 132, 72), couro=(74, 44, 34), luva=(82, 48, 38), ate=0.98),
    'rastreador': dict(torso=('trico', (104, 122, 126)), manga=('trico', (104, 122, 126)), perna=('la', (62, 62, 62)),
                       enfeite=(182, 172, 154), couro=(76, 64, 56), luva=(78, 68, 60), ate=0.98),
    'quebra_colossos': dict(torso=('escama', (86, 74, 66)), manga=('couro', (62, 50, 48)), perna=('couro', (56, 46, 44)),
                            enfeite=(190, 172, 138), couro=(48, 38, 36), luva=(50, 40, 38), ate=0.98),
    'silencio': dict(torso=('malha', (58, 56, 76)), manga=('acolchoado', (46, 42, 60)), perna=('la', (38, 34, 48)),
                     enfeite=(158, 124, 68), couro=(40, 34, 44), luva=(38, 34, 46), ate=0.98),
    # os trajes sombrios (tools/roupas_sombrias.py), que servem a todas as classes. "luva": pinta a mão inteira de
    # couro; "mascara": nada de pele fora do rosto
    'assassino': dict(torso=('couro', (52, 48, 58)), manga=('couro', (52, 48, 58)), perna=('couro', (46, 43, 50)), enfeite=(72, 67, 81), couro=(40, 36, 42),
                   bota=(38, 34, 40), luva=(36, 33, 39), ate=0.98, sem_saia=True, mascara=True),
    'cacador_noturno': dict(torso=('couro', (46, 43, 48)), manga=('couro', (46, 43, 48)), perna=('couro', (50, 43, 40)), enfeite=(64, 60, 67), couro=(84, 58, 40),
                   bota=(62, 45, 34), luva=(56, 42, 34), ate=0.98, sem_saia=True, mascara=True),
    'algoz': dict(torso=('couro', (30, 27, 30)), manga=('couro', (30, 27, 30)), perna=('couro', (34, 28, 30)), enfeite=(42, 37, 42), couro=(48, 24, 26),
                   bota=(30, 27, 29), luva=(32, 26, 28), ate=0.98, sem_saia=True, mascara=True),
    'tecno': dict(torso=('couro', (34, 36, 48)), manga=('couro', (34, 36, 48)), perna=('couro', (32, 34, 46)), enfeite=(47, 50, 67), couro=(30, 32, 42),
                   bota=(30, 32, 42), luva=(28, 30, 40), ate=0.98, sem_saia=True, mascara=True),
    'ceifador': dict(torso=('couro', (44, 42, 42)), manga=('couro', (44, 42, 42)), perna=('couro', (42, 40, 40)), enfeite=(61, 58, 58), couro=(58, 50, 40),
                   bota=(38, 35, 34), luva=(36, 34, 34), ate=0.98, sem_saia=True, mascara=True),
    'cavaleiro': dict(torso=('couro', (50, 47, 52)), manga=('couro', (50, 47, 52)), perna=('couro', (46, 43, 46)), enfeite=(70, 65, 72), couro=(46, 38, 34),
                   bota=(42, 39, 42), luva=(38, 35, 38), ate=0.98, sem_saia=True, mascara=True),
    'espreitador': dict(torso=('couro', (40, 36, 54)), manga=('couro', (40, 36, 54)), perna=('couro', (38, 34, 50)), enfeite=(56, 50, 75), couro=(38, 32, 48),
                   bota=(34, 30, 46), luva=(34, 30, 46), ate=0.98, sem_saia=True, mascara=True),
    'alquimista': dict(torso=('couro', (54, 48, 46)), manga=('couro', (54, 48, 46)), perna=('couro', (52, 45, 40)), enfeite=(75, 67, 64), couro=(86, 60, 42),
                   bota=(64, 47, 36), luva=(56, 43, 35), ate=0.98, sem_saia=True, mascara=True),
    'feiticeiro': dict(torso=('couro', (44, 40, 56)), manga=('couro', (44, 40, 56)), perna=('couro', (42, 38, 52)), enfeite=(61, 56, 78), couro=(46, 34, 62),
                   bota=(40, 34, 50), luva=(38, 33, 48), ate=0.98, sem_saia=True, mascara=True),
    'mitico': dict(torso=('couro', (28, 26, 27)), manga=('couro', (28, 26, 27)), perna=('couro', (30, 27, 28)), enfeite=(39, 36, 37), couro=(36, 28, 26),
                   bota=(27, 25, 26), luva=(26, 24, 25), ate=0.98, sem_saia=True, mascara=True),
    # as roupas de tecido das classes: aqui só o que fica colado no corpo, debaixo dos panos (tools/costurar_roupas.py)
    'roupa_sineiro': dict(torso=('la', (96, 46, 48)), manga=('linho', (150, 122, 92)), perna=('la', (66, 40, 38)),
                          enfeite=(92, 42, 44), couro=(78, 48, 36), bota=(74, 44, 36), ate=0.98, cano=0.86, sem_saia=True),
    'roupa_mago': dict(torso=('la', (60, 58, 112)), manga=('linho', (70, 68, 120)), perna=('la', (46, 44, 70)),
                       enfeite=(98, 72, 130), couro=(56, 46, 60), bota=(72, 52, 92), ate=0.98, cano=0.86, sem_saia=True),
    'roupa_curandeira': dict(torso=('linho', (176, 166, 190)), manga=('linho', (184, 174, 196)), perna=('la', (104, 84, 104)),
                             enfeite=(98, 68, 98), couro=(92, 62, 48), bota=(96, 68, 60), ate=0.98, cano=0.86, sem_saia=True),
    'roupa_fundidor': dict(torso=('linho', (176, 152, 116)), manga=('linho', (176, 152, 116)), perna=('la', (70, 58, 52)),
                           enfeite=(150, 126, 94), couro=(56, 44, 40), luva=(84, 60, 44), ate=0.46, sem_saia=True),
    'roupa_batedor': dict(torso=('la', (150, 120, 62)), manga=('la', (150, 120, 62)), perna=('la', (86, 68, 50)),
                          enfeite=(98, 72, 50), couro=(84, 54, 40), ate=0.98, sem_saia=True),
    'roupa_andarilho': dict(torso=('linho', (172, 148, 114)), manga=('linho', (172, 148, 114)), perna=('la', (82, 72, 66)),
                            enfeite=(98, 74, 52), couro=(84, 54, 40), ate=0.98, faixas=(158, 138, 108), sem_saia=True),
    'roupa_armadilheiro': dict(torso=('la', (64, 90, 60)), manga=('la', (64, 90, 60)), perna=('la', (80, 66, 50)),
                               enfeite=(96, 72, 50), couro=(84, 54, 40), ate=0.98, sem_saia=True),
    'roupa_bardo': dict(torso=('linho', (188, 166, 132)), manga=('linho', (188, 166, 132)), perna=('la', (74, 52, 84)),
                        enfeite=(170, 138, 80), couro=(84, 54, 40), ate=0.98, sem_saia=True),
    'roupa_cacador': dict(torso=('la', (98, 74, 52)), manga=('la', (98, 74, 52)), perna=('la', (74, 70, 48)),
                          enfeite=(80, 92, 50), couro=(84, 54, 40), ate=0.98, faixas=(122, 104, 76), sem_saia=True),
    'roupa_baluarte': dict(torso=('acolchoado', (64, 62, 66)), manga=('acolchoado', (64, 62, 66)), perna=('la', (58, 62, 72)),
                           enfeite=(50, 72, 100), couro=(78, 68, 60), luva=(76, 68, 62), ate=0.98, sem_saia=True),
}


# ------------------------------------------------------------------ corpo
def ler_glb(caminho):
    b = open(caminho, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    g = json.loads(b[20:20 + n])
    bruto = b[28 + n:]

    def acc(i):
        a = g['accessors'][i]
        bv = g['bufferViews'][a['bufferView']]
        k = NCOMP[a['type']]
        ini = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        return np.frombuffer(bruto, TIPOS[a['componentType']], a['count'] * k, ini).reshape(a['count'], k)

    p = g['meshes'][0]['primitives'][0]
    at = p['attributes']
    bv = g['bufferViews'][g['images'][0]['bufferView']]
    img = Image.open(io.BytesIO(bruto[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']]))
    pele = g['skins'][0]
    nomes = [g['nodes'][j]['name'].replace('mixamorig_', '') for j in pele['joints']]
    inv = acc(pele['inverseBindMatrices']).reshape(-1, 4, 4).transpose(0, 2, 1)
    juntas = {nm: np.linalg.inv(m)[:3, 3] for nm, m in zip(nomes, inv)}
    J, W = acc(at['JOINTS_0']).astype(int), acc(at['WEIGHTS_0'])
    return dict(P=acc(at['POSITION']), N=acc(at['NORMAL']), UV=acc(at['TEXCOORD_0']),
                F=acc(p['indices']).reshape(-1, 3).astype(int), dom=J[np.arange(len(J)), W.argmax(1)],
                J=J, W=W, nomes=nomes, juntas=juntas, img=img.convert('RGB'))


def assar_posicoes(c, lado):
    """Posição, normal e osso de cada texel; `miolo` marca os texels das ilhas do UV e
    `dentro` soma a eles uma borda."""
    pos = np.zeros((lado, lado, 3), np.float32)
    nor = np.zeros((lado, lado, 3), np.float32)
    osso = np.zeros((lado, lado), np.int16)
    dentro = np.zeros((lado, lado), bool)
    uv = c['UV'] * lado - 0.5
    for f in c['F']:
        t = uv[f]
        x0, y0 = np.maximum(np.floor(t.min(0)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(t.max(0)).astype(int) + 1, lado)
        if x1 <= x0 or y1 <= y0:
            continue
        a, b, d = t
        det = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        v = ((x - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (y - a[1])) / det
        w = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / det
        u = 1 - v - w
        ok = (u >= -0.02) & (v >= -0.02) & (w >= -0.02)
        if not ok.any():
            continue
        yy, xx = y[ok], x[ok]
        k = np.stack([u[ok], v[ok], w[ok]], 1)
        pos[yy, xx] = k @ c['P'][f]
        nor[yy, xx] = k @ c['N'][f]
        osso[yy, xx] = c['dom'][f][k.argmax(1)]
        dentro[yy, xx] = True
    miolo = dentro.copy()
    # estica para fora das ilhas
    for _ in range(5 * K):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            viz = np.roll(dentro, (dy, dx), (0, 1)) & ~dentro
            for m in (pos, nor, osso):
                m[viz] = np.roll(m, (dy, dx), (0, 1))[viz]
            dentro |= viz
    nor /= np.maximum(np.linalg.norm(nor, axis=2, keepdims=True), 1e-5)
    return pos, nor, osso, dentro, miolo


def classes(c, lado, assado):
    """O que cada texel é na pintura original: 0 camisa, 1 calça, 2 couro (bota e munhequeira), 3 pele. A cor separa o que
    é vizinho (pano é menos saturado que pele, couro é mais escuro) e o osso diz o que pode haver em cada parte."""
    img = c['img'].resize((lado, lado), Image.BOX).filter(ImageFilter.MedianFilter(4 * K + 1))
    a = np.asarray(img).astype(np.float32) / 255
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    pos, _, osso, _, _ = assado
    nomes = np.array(c['nomes'])
    eh = lambda *ts: np.isin(osso, [i for i, n in enumerate(nomes) if any(n.endswith(t) for t in ts)])
    y = pos[..., 1]
    r = np.where(sat > 0.31, 3, 0).astype(np.uint8)
    r[(y < float(c['juntas']['Neck'][1]) - 0.045) & ~eh('Head')] = 0  # do colo para baixo, no tronco, é tudo camisa
    r[eh('Head')] = 3
    r[y < float(c['juntas']['Spine'][1]) + 0.045] = np.where(sat < 0.285, 0, 1)[y < float(c['juntas']['Spine'][1]) + 0.045]
    perna = eh('Hips', 'UpLeg', 'LeftLeg', 'RightLeg') & (y < float(c['juntas']['Hips'][1]) + 0.05)
    r[perna] = 1
    r[eh('Foot', 'ToeBase') | (perna & (y < 0.172))] = 2
    for l in ('Left', 'Right'):
        a0, b0 = c['juntas'][l + 'ForeArm'], c['juntas'][l + 'Hand']
        t = (pos - a0) @ (b0 - a0) / float((b0 - a0) @ (b0 - a0))
        m = eh(l + 'ForeArm', l + 'Hand')
        r[m] = np.where((mx < 0.44) & (t > 0.12) & (t < 1.06), 2, 3)[m]
        r[eh(l + 'Arm') & (t > -0.25)] = 3
    dedo = np.isin(osso, [i for i, n in enumerate(nomes) if 'Hand' in n and not n.endswith('Hand')])
    r[dedo] = 3
    return np.asarray(Image.fromarray(r).filter(ImageFilter.MedianFilter(4 * K + 1)))


# ------------------------------------------------------------------ pintura
def ruido(p, escala, semente=0):
    """Ruído de valor 3D suave (0..1)."""
    q = p * escala + semente * 17.31
    i = np.floor(q).astype(np.int64)
    f = q - i
    f = f * f * (3 - 2 * f)

    def h(x, y, z):
        n = (x * 73856093) ^ (y * 19349663) ^ (z * 83492791) ^ (semente * 2654435)
        n = (n ^ (n >> 13)) * 1274126177 & 0xffffffff
        return ((n ^ (n >> 16)) & 0xffff) / 65535.0

    s = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                k = (f[..., 0] if dx else 1 - f[..., 0]) * (f[..., 1] if dy else 1 - f[..., 1]) \
                    * (f[..., 2] if dz else 1 - f[..., 2])
                s = s + h(i[..., 0] + dx, i[..., 1] + dy, i[..., 2] + dz) * k
    return s.astype(np.float32)


def degrau(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def onda(x):
    """Distância (0..0,5) até a linha inteira mais próxima."""
    return np.abs(x - np.round(x))


def tecido(tipo, u, v, p, so=None):
    """Claro/escuro do material (em volta de 1). u: metros em volta; v: metros ao longo (para baixo).
    `so`: máscara; só calcula onde ela é maior que zero."""
    if so is not None:
        onde = so > 0.002
        r = np.ones(u.shape, np.float32)
        r[onde] = tecido(tipo, u[onde], v[onde], p[onde])
        return r
    man = ruido(p, 9, 1) * 0.6 + ruido(p, 26, 2) * 0.4          # manchas de pincel
    fio = ruido(np.stack([u * 260, v * 34, u * 0], -1), 1, 3)   # pincelada ao longo da peça
    s = 0.86 + 0.24 * man + 0.09 * (fio - 0.5)
    if tipo == 'linho':
        dobra = ruido(np.stack([u * 34 + v * 9, v * 7, u * 0], -1), 1, 4)
        s = s * (0.84 + 0.3 * dobra)
    elif tipo == 'la':
        dobra = ruido(np.stack([u * 20 + v * 14, v * 11, u * 0], -1), 1, 5)
        s = s * (0.8 + 0.34 * dobra)
    elif tipo == 'couro':
        risco = ruido(np.stack([u * 60, v * 60, u * 0], -1), 1, 6)
        s = s * (0.84 + 0.26 * ruido(p, 14, 7)) * (1 - 0.22 * degrau(risco, 0.72, 0.9))
    elif tipo == 'acolchoado':
        a, b = (u + v) / 0.062, (u - v) / 0.062
        d = np.minimum(onda(a), onda(b))
        s = s * (0.66 + 0.46 * np.sqrt(np.clip(d * 2, 0, 1)))
    elif tipo == 'trico':
        coluna = u / 0.024
        d = onda(coluna)
        ponto = onda(v / 0.017 + d * 1.3)
        s = s * (0.7 + 0.42 * np.sqrt(np.clip(d * 2, 0, 1))) * (0.9 + 0.26 * ponto)
    elif tipo == 'malha':
        lin = np.floor(v / 0.019)
        a = u / 0.022 + 0.5 * (lin % 2)
        dx, dy = (a - np.round(a)), v / 0.019 - lin - 0.5
        r = np.sqrt((dx * 1.05) ** 2 + dy ** 2)
        s = s * (0.74 + 0.4 * np.exp(-((r - 0.34) / 0.17) ** 2)) * (1.0 - 0.14 * dy)
    elif tipo == 'escama':
        alto = 0.036
        lin = np.floor(v / alto)
        a = u / 0.044 + 0.5 * (lin % 2)
        dx, dy = a - np.round(a), v / alto - lin
        borda = dy + 1.5 * dx * dx      # arredondada embaixo
        s = s * (1.12 - 0.34 * np.clip(borda, 0, 1)) * (1 - 0.42 * degrau(borda, 0.86, 1.0))
        s = s * (0.93 + 0.14 * ruido(np.stack([np.round(a), lin, lin * 0], -1), 1.7, 8))
    return s


class Tela:
    def __init__(self, forma):
        self.cor = np.zeros(forma + (3,), np.float32)
        self.a = np.zeros(forma, np.float32)

    def por(self, mascara, cor, luz=1.0):
        m = np.clip(mascara, 0, 1)[..., None]
        c = np.asarray(cor, np.float32) / 255
        novo = c * (luz[..., None] if isinstance(luz, np.ndarray) else luz)
        self.cor = self.cor * (1 - m) + novo * m
        self.a = np.maximum(self.a, m[..., 0])

    def sombra(self, mascara, forca):
        self.cor *= (1 - np.clip(mascara, 0, 1) * forca)[..., None]


def faixa(x, a, b, e=0.0025):
    return degrau(x, a - e, a + e) * (1 - degrau(x, b - e, b + e))


def pintar_corpo(c, assado, cls, r):
    pos, nor, osso, dentro, miolo_uv = assado
    J = c['juntas']
    nomes = np.array(c['nomes'])
    eh = lambda *ts: np.isin(osso, [i for i, n in enumerate(nomes) if any(n.endswith(t) for t in ts)])
    x, y, z = pos[..., 0], pos[..., 1], pos[..., 2]
    t = Tela(x.shape)
    mao = np.isin(osso, [i for i, n in enumerate(nomes) if 'Hand' in n])
    suave = lambda m, k=0.6 * K: np.asarray(Image.fromarray((m * 255).astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(k))).astype(np.float32) / 255

    # ---- medidas ao longo de cada parte
    ang = np.arctan2(x, z)
    raio = 0.155
    cintura = float(J['Spine'][1]) - 0.015
    ut, vt = ang * raio, 1.5 - y
    lado = np.where(x >= 0, 1.0, -1.0)
    om, co, pu = J['LeftArm'], J['LeftForeArm'], J['LeftHand']
    q = np.stack([np.abs(x), y, z], -1)
    eixo = (pu - om) / np.linalg.norm(pu - om)
    comp = float(np.linalg.norm(pu - om))
    ao = (q - om) @ eixo                       # metros do ombro para o pulso
    cot = float((co - om) @ eixo) / comp
    e1 = np.cross(eixo, [0, 0, 1.0]); e1 /= np.linalg.norm(e1)
    e2 = np.cross(eixo, e1)
    ab = np.arctan2((q - om) @ e2, (q - om) @ e1)
    ub, tb = ab * 0.055, ao / comp
    # cava: um corte reto na altura do ombro (pelo osso saía serrilhada)
    cava = float(om[0]) - 0.006
    osso_braco = eh('LeftArm', 'RightArm')
    # as costas largas passam da cava embaixo do braço: longe do eixo dele é tronco
    do_braco = np.linalg.norm(q - om - ao[..., None] * eixo, axis=-1)
    braco = eh('ForeArm') | (osso_braco & ((cls == 3) | (tb > 0.35))) \
        | (eh('LeftArm', 'RightArm', 'Shoulder', 'Spine2', 'Spine1') & (np.abs(x) > cava) & ((y > float(om[1]) - 0.075) | (do_braco < np.where(osso_braco, 0.125, 0.085))))
    qd, jo, to = J['LeftUpLeg'], J['LeftLeg'], J['LeftFoot']
    tp = np.clip((qd[1] - y) / (qd[1] - to[1]), -0.3, 1.3)
    cx = np.where(tp < 0.5, qd[0] + (jo[0] - qd[0]) * tp * 2, jo[0] + (to[0] - jo[0]) * (tp * 2 - 1))
    cz = np.where(tp < 0.5, qd[2] + (jo[2] - qd[2]) * tp * 2, jo[2] + (to[2] - jo[2]) * (tp * 2 - 1))
    ap = np.arctan2(np.abs(x) - cx, z - cz)    # 0 = frente; positivo = lado de fora
    up, vp = ap * 0.075, qd[1] - y
    joelho = float((qd[1] - jo[1]) / (qd[1] - to[1]))

    # ---- acerta as manchas da pintura original (cor de uma parte vazada na outra, nas bordas do UV)
    cls = cls.copy()
    tronco_osso = eh('Hips', 'Spine', 'Spine1', 'Spine2', 'Shoulder', 'LeftArm', 'RightArm', 'Neck')
    miolo = Image.fromarray(((cls == 3) * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(8 * K + 1)).filter(ImageFilter.MaxFilter(10 * K + 1))
    cls[(cls == 3) & (np.asarray(miolo) == 0) & tronco_osso & (y > cintura)] = 0
    meio_osso = eh('Hips', 'Spine', 'Spine1', 'Spine2')
    cls[np.isin(cls, (1, 2, 3)) & meio_osso & (y > cintura) & (y < cintura + 0.16)] = 0
    cls[np.isin(cls, (1, 2)) & tronco_osso & (y > cintura)] = 0
    cls[np.isin(cls, (0, 3)) & ~mao & ~eh('ForeArm') & (y < cintura)] = 1
    cls[mao | eh('Head', 'HeadTop_End')] = 3
    cls[eh('ForeArm') & (cls < 2)] = 2
    cano = eh('Foot', 'ToeBase') | (eh('LeftLeg', 'RightLeg') & (tp > r.get('cano', 0.74)))
    era_pe = cls == 2
    cls[cano] = 2                          # a bota sobe e cobre o tornozelo
    camisa, calca, couro, pele = (cls == 0), (cls == 1), (cls == 2), (cls == 3)

    # luz pintada: de cima para baixo e uma sombra leve atrás e por dentro
    luz = 0.88 + 0.2 * np.clip(nor[..., 1] * 0.7 + nor[..., 2] * 0.35 + 0.2, -0.6, 1)
    # dobras que a pintura original da calça já tinha
    cinza = np.asarray(c['img'].resize(x.shape[::-1], Image.BOX).convert('L')).astype(np.float32)
    base = np.median(cinza[calca])
    dobra_c = np.clip(cinza / base, 0.7, 1.25) ** 0.8

    # ---- calça
    tipo, cor = r['perna']
    m = suave(calca)
    lz = tecido(tipo, up, vp, pos, so=m) * luz * dobra_c
    t.por(m, cor, lz)
    if r.get('faixas'):                        # tiras de pano enroladas da canela ao tornozelo
        d = (vp + up * 0.32) / 0.034
        f = d - np.floor(d)
        mf = m * degrau(tp, joelho + 0.13, joelho + 0.14)
        t.por(mf, r['faixas'], tecido('linho', up, vp, pos, so=mf) * luz * (0.62 + 0.5 * np.sqrt(f)))
        t.sombra(m * faixa(tp, joelho + 0.105, joelho + 0.135, 0.01), 0.35)
    # joelheira de couro costurada
    dj = np.sqrt((ap / 0.95) ** 2 + ((tp - joelho) / 0.115) ** 4) + 0.05 * (ruido(pos, 30, 9) - 0.5)
    mj = m * (1 - degrau(dj, 0.93, 1.0))
    t.sombra(m * (1 - degrau(dj, 1.0, 1.16)), 0.35)
    t.por(mj, r['couro'], tecido('couro', up, vp, pos, so=mj) * luz * 1.12)
    ponto = (onda((np.arctan2((tp - joelho) / 0.115, ap)) * 5.5) > 0.2)
    t.por(mj * faixa(dj, 0.8, 0.87, 0.015) * ponto, np.array(r['couro']) * 1.75, 1.0)
    # costura do lado de fora
    t.sombra(m * np.exp(-((up - 0.118) / 0.0022) ** 2) * (nor[..., 0] * lado > 0), 0.4)

    # ---- camisa (tronco e manga curta) e manga até o pulso
    tipo, cor = r['torso']
    m = suave(camisa)
    tronco = m * ~braco
    t.por(m, cor, tecido(tipo, ut, vt, pos, so=m) * luz)
    tipo_m, cor_m = r['manga']
    na_manga = braco & (camisa | pele) & (tb < r['ate'])
    mm = suave(na_manga | (camisa & braco))
    # a manga continua por baixo da munhequeira (sem fresta de pele)
    t.por(mm, cor_m, tecido(tipo_m, ub, ao, pos, so=mm) * luz * (1 - 0.2 * np.exp(-((tb - cot) / 0.045) ** 2)))
    t.sombra((mm + tronco) * np.exp(-((np.abs(x) - cava) / 0.004) ** 2) * (tb < 0.35), 0.4)        # cava
    # punho
    pun = r['ate'] - 0.05
    t.por(mm * degrau(tb, pun - 0.004, pun + 0.004), r['enfeite'], tecido('linho', ub, ao, pos, so=mm) * luz)

    # ---- tronco: colete, gola, barra
    colo = pele & ~braco & ~mao & (y > J['Spine2'][1]) & (np.abs(x) < om[0])
    # distância no corpo (no UV, a pele do pescoço encosta em pedaços que não são vizinhos dela)
    perto_gola = np.zeros(x.shape, np.float32)
    pts = pos[colo][::23 * K * K]
    perto = (((pts[:, None] - pts[None]) ** 2).sum(-1) < 0.03 ** 2).sum(1)
    pts = pts[perto > np.median(perto) * 0.35]      # fora os salpicos soltos
    cand = np.nonzero(camisa & (y > pts[:, 1].min() - 0.02) & dentro)
    pc = pos[cand]
    for i in range(0, len(pc), 4000):
        d2 = ((pc[i:i + 4000, None] - pts[None]) ** 2).sum(-1).min(1)
        perto_gola[cand[0][i:i + 4000], cand[1][i:i + 4000]] = 1 - degrau(np.sqrt(d2), 0.0125, 0.0145)
    if r.get('colete'):
        # aberto na frente em V, preso por cordão
        abre = 0.012 + 0.075 * degrau(y, float(J['Spine2'][1]) - 0.03, float(J['Neck'][1]) - 0.02)
        frente = z > 0
        d = np.where(frente, np.abs(x) - abre, 1.0)
        mc = tronco * degrau(d, -0.0015, 0.0015) * (~braco)
        t.sombra(tronco * (1 - degrau(np.abs(d), 0.0, 0.018)), 0.4)
        t.por(mc, r['colete'], tecido('la', ut, vt, pos, so=mc) * luz)
        t.por(mc * faixa(d, 0.001, 0.013), r['enfeite'], tecido('linho', ut, vt, pos, so=mc) * luz)
        t.sombra(mc * faixa(d, 0.013, 0.017), 0.4)
        # cordão em X
        baixo, topo = cintura + 0.05, float(J['Spine2'][1]) + 0.06
        k = (y - baixo) / 0.036
        zz = onda(k * 0.5) * 2
        larg = abre + 0.012
        corda = np.minimum(np.abs(np.abs(x) / larg - zz), np.abs(np.abs(x) / larg - (1 - zz)))
        t.por(tronco * frente * (np.abs(x) < larg) * faixa(y, baixo, topo) * (1 - degrau(corda * larg, 0.0028, 0.0046)),
              r['couro'], 1.25)
    t.por(m * perto_gola * ~braco, r['enfeite'], tecido('linho', ut, vt, pos, so=m * perto_gola * ~braco) * luz * 0.95)

    # ---- cinto de couro com fivela
    desce = y - cintura
    if r.get('cinto'):          # nas armaduras o cinto é a peça do kit
        na_cintura = suave((camisa | calca) & ~braco & ~mao)
        mc = na_cintura * faixa(desce, -0.028, 0.028)
        t.sombra(na_cintura * faixa(desce, -0.05, 0.042, 0.012), 0.45)
        t.por(mc, r['couro'], tecido('couro', ut, vt, pos, so=mc) * luz * 1.05)
        t.por(mc * (faixa(np.abs(desce), 0.0195, 0.0225, 0.001)) * (onda(ut / 0.012) > 0.17), np.array(r['couro']) * 1.8, 1.0)
        cxf = np.maximum(np.abs(x) / 0.036, np.abs(desce) / 0.031)
        fr = (z > 0)
        t.por(na_cintura * fr * faixa(cxf, 0.62, 1.0, 0.05), (186, 146, 78), 0.8 + 0.4 * ruido(pos, 60, 11) + 4 * desce)
        t.por(na_cintura * fr * (np.abs(x) < 0.003 + 0.0 * x) * (np.abs(desce) < 0.02), (206, 168, 96), 1.0)

    # ---- munhequeira e bota: o couro da roupa, com as dobras da pintura original
    bc = np.median(cinza[couro & era_pe])
    m = suave(couro)
    dobra = np.where(era_pe, np.clip(cinza / bc, 0.55, 1.5), 1.0)
    cor_c = np.where((cano & ~mao)[..., None], r.get('bota', r['couro']), r['couro'])
    t.por(m, cor_c, suave(dobra / 2, 0.8 * K) * 2 * luz * (0.86 + 0.24 * ruido(pos, 12, 12)))
    if r.get('luva'):  # couro fino na mão, com as juntas marcadas (sem os arranhões do couro grosso: pareciam pintas)
        ml = suave(mao)
        t.por(ml, r['luva'], (0.94 + 0.12 * ruido(pos, 14, 7)) * luz * (0.80 + 0.35 * np.clip(cinza / max(np.median(cinza[mao]), 1), 0.5, 1.3)))
    m_bota = m * cano
    if r.get('cano'):
        t.sombra(m_bota * faixa(tp, 0.9, 0.915, 0.004), 0.4)
        t.por(m_bota * faixa(tp, 0.93, 0.955, 0.003), r['enfeite'], tecido('couro', up, vp, pos, so=m_bota) * luz)

    out = np.dstack([np.clip(t.cor, 0, 1), np.clip(t.a, 0, 1)])
    out[~dentro] = 0
    if r.get('mascara'):  # capuz e máscara: fora do rosto, nada de pele (pescoço, orelhas, pulsos)
        cara = eh('Head', 'HeadTop_End') & (z > float(J['Head'][2]) + 0.045) & (np.abs(x) < 0.080) & (y > float(J['Head'][1]) - 0.01)
        tampa = dentro & ~cara
        a = out[tampa][:, 3:]
        out[tampa] = np.concatenate([out[tampa][:, :3] * a + np.array(r['luva'], np.float32) / 255 * (1 - a), a * 0 + 1], 1)
    # em volta das ilhas do rosto a camada fica vazia: o filtro da textura puxava a cor da ilha vizinha (riscos)
    rosto = (cara if r.get('mascara') else eh('Head', 'HeadTop_End')) & dentro
    perto = np.asarray(Image.fromarray(rosto).convert('L').filter(ImageFilter.MaxFilter(K + 1))) > 0
    out[perto & ~(miolo_uv & ~rosto), 3] = 0
    return out


def pintar_saia(r, larg=512, alto=192):
    """Textura da barra da túnica: u = volta inteira, v = da cintura (0) à barra (1)."""
    u, v = np.meshgrid((np.arange(larg) + 0.5) / larg, (np.arange(alto) + 0.5) / alto)
    m_u, m_v = u * 1.0, v * 0.26
    a = u * 2 * np.pi
    p = np.stack([np.sin(a) * 0.16, 1.0 - m_v, np.cos(a) * 0.16], -1).astype(np.float32)
    tipo, cor = ('la', r['colete']) if r.get('colete') else r['torso']
    # o desenho fecha na volta: número inteiro de repetições
    passo = {'acolchoado': 0.062, 'trico': 0.024, 'malha': 0.022, 'escama': 0.044}.get(tipo, 0.05)
    s = tecido(tipo, u * round(1.0 / passo) * passo, m_v, p)
    prega = 0.5 + 0.5 * np.cos(a * 12)
    s = s * (0.8 + 0.28 * prega) * (1 - 0.35 * np.exp(-v / 0.12)) * (1.04 - 0.12 * v)
    t = Tela(u.shape)
    t.por(np.ones_like(u), cor, s)
    t.sombra(faixa(v, 0.79, 0.84, 0.01), 0.45)
    t.por(degrau(v, 0.83, 0.84), r['enfeite'], tecido('linho', m_u, m_v, p) * (0.82 + 0.28 * prega))
    t.sombra(degrau(v, 0.965, 1.0), 0.45)
    return np.clip(t.cor, 0, 1)


def _fazer(tarefa):
    corpo, ids = tarefa
    c = ler_glb(os.path.join(RAIZ, corpo + '.glb'))
    assado = assar_posicoes(c, LADO)
    cls = classes(c, LADO, assado)
    for id_ in ids:
        a = pintar_corpo(c, assado, cls, ROUPAS[id_])
        Image.fromarray((a * 255).round().astype(np.uint8), 'RGBA').save(
            os.path.join(RAIZ, 'roupas', f'{corpo}__{id_}.webp'), quality=88, method=2, exact=True)
        print(corpo, id_, flush=True)


def main():
    quais = sys.argv[1:] or list(ROUPAS)
    os.makedirs(os.path.join(RAIZ, 'roupas'), exist_ok=True)
    for id_ in quais:
        if ROUPAS[id_].get('sem_saia'):
            continue
        Image.fromarray((pintar_saia(ROUPAS[id_]) * 255).round().astype(np.uint8)).save(
            os.path.join(RAIZ, 'roupas', f'saia__{id_}.webp'), quality=92)
    tarefas = [(corpo, quais[i::2]) for corpo in CORPOS for i in range(2) if quais[i::2]]
    with Pool(min(4, os.cpu_count() or 1)) as p:
        p.map(_fazer, tarefas, chunksize=1)


if __name__ == '__main__':
    main()
