#!/usr/bin/env python3
"""Pinta os visuais (scripts/visuais.gd): os conjuntos de armadura e as armas que combinam com eles.

Nada é modelado de novo: cada conjunto junta peças de armaduras que o jogo já tem, e cada arma continua com a sua forma.
Aqui a pintura à mão delas troca de matéria. Cada texel é separado pela cor original em aço (cinza e azul), couro
(laranja e marrom), folha (verde) e cristal (roxo e rosa), e o claro-escuro das pinceladas corre numa rampa de cores
nova. Nas armas, o que é couro ou madeira se divide pela altura: cabo embaixo, ornato na cabeça.

Uso: python3 tools/pintar_conjuntos.py [visual ...] [--so-armas | --so-armaduras] [--arma=espada_vigia]
Saída: assets/modelos/tripo/conjuntos/<visual>__<kit>.jpg (1024), <visual>__enfeites.jpg e <visual>__arm_<arma>.jpg (512).
A roupa de baixo sai de tools/pintar_roupas.py <visual>, e a malha de tests/assar_visuais.tscn.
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
SAIDA = os.path.join(RAIZ, 'conjuntos')
TIPOS = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}
NCOMP = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

# Matéria -> cores do escuro ao claro (sRGB). Sombra puxada para o frio ou para o quente, como nas armaduras do jogo.
RAMPAS = {
    # Vigília do Sino
    'bronze': [(26, 17, 16), (70, 46, 32), (120, 82, 48), (166, 124, 76), (212, 182, 128)],
    'carmim': [(26, 10, 14), (66, 22, 26), (106, 38, 38), (138, 60, 52), (172, 98, 80)],
    'couro_vinho': [(20, 12, 12), (52, 30, 26), (86, 52, 40), (118, 76, 56), (150, 106, 78)],
    # Rastreador da Névoa
    'aco_nevoa': [(16, 22, 30), (50, 64, 76), (92, 110, 120), (142, 160, 166), (198, 210, 210)],
    'pano_nevoa': [(18, 24, 28), (40, 52, 58), (64, 80, 86), (94, 110, 114), (134, 148, 148)],
    'pelo_claro': [(44, 42, 42), (98, 92, 86), (150, 142, 130), (194, 186, 172), (226, 220, 206)],
    'couro_cinza': [(18, 16, 16), (46, 40, 38), (76, 66, 60), (106, 94, 84), (142, 130, 116)],
    # Quebra-Colossos
    'osso': [(44, 30, 24), (106, 84, 62), (164, 142, 110), (206, 188, 154), (234, 222, 194)],
    'couro_preto': [(12, 10, 12), (32, 26, 28), (54, 44, 44), (80, 66, 62), (112, 94, 86)],
    'sangue': [(26, 10, 10), (64, 24, 20), (102, 42, 32), (134, 66, 46), (168, 100, 70)],
    # Calador do Silêncio
    'noite': [(9, 8, 14), (26, 24, 38), (46, 44, 64), (74, 72, 98), (118, 116, 144)],
    'ouro_velho': [(28, 18, 14), (82, 58, 30), (140, 106, 54), (186, 152, 86), (222, 198, 138)],
    'violeta': [(26, 10, 44), (70, 34, 118), (120, 70, 184), (166, 122, 226), (214, 188, 250)],
    'couro_noite': [(12, 10, 16), (34, 28, 40), (56, 48, 62), (82, 72, 88), (116, 104, 122)],
    # as roupas de tecido das classes (tools/costurar_roupas.py)
    'acafrao': [(36, 19, 16), (92, 52, 32), (148, 91, 50), (190, 134, 78), (222, 180, 124)],
    'vinho': [(22, 9, 14), (54, 22, 28), (86, 38, 42), (116, 58, 56), (150, 92, 80)],
    'latao': [(34, 20, 12), (92, 60, 28), (152, 108, 48), (200, 156, 80), (238, 210, 146)],
    'cru': [(48, 34, 24), (110, 86, 60), (164, 138, 102), (204, 182, 146), (234, 220, 192)],
    'indigo': [(14, 13, 30), (36, 34, 74), (60, 58, 114), (94, 94, 150), (148, 148, 194)],
    'violeta_fosco': [(24, 14, 38), (60, 40, 86), (98, 70, 132), (138, 108, 170), (186, 162, 208)],
    'azul_noite': [(12, 16, 26), (28, 42, 62), (48, 70, 98), (78, 104, 134), (126, 152, 178)],
    'prata': [(34, 34, 42), (90, 94, 106), (144, 150, 160), (190, 196, 202), (230, 234, 236)],
    'lilas': [(58, 50, 72), (118, 106, 136), (170, 160, 186), (208, 200, 218), (236, 232, 240)],
    'ameixa': [(26, 14, 28), (62, 38, 64), (96, 64, 96), (132, 98, 132), (178, 148, 176)],
    'salvia': [(24, 32, 26), (58, 76, 60), (94, 116, 92), (134, 156, 126), (184, 200, 170)],
    'ferrugem': [(32, 14, 12), (80, 36, 26), (128, 60, 38), (168, 94, 62), (208, 146, 106)],
    'brasa': [(48, 18, 10), (120, 52, 22), (184, 92, 38), (220, 140, 70), (240, 194, 130)],
    'carvao': [(14, 12, 14), (36, 34, 36), (60, 58, 60), (90, 88, 88), (130, 126, 122)],
    'ferro': [(16, 16, 18), (46, 46, 50), (80, 80, 84), (120, 120, 122), (174, 172, 168)],
    'ocre': [(36, 25, 14), (90, 68, 32), (144, 114, 54), (184, 154, 84), (220, 198, 136)],
    'azul': [(14, 22, 34), (36, 58, 86), (62, 96, 134), (100, 138, 172), (156, 186, 208)],
    'azul_aco': [(18, 27, 34), (44, 66, 80), (76, 108, 126), (116, 150, 164), (172, 198, 206)],
    'verde': [(15, 23, 16), (38, 56, 38), (62, 88, 58), (96, 124, 84), (146, 170, 124)],
    'verde_escuro': [(11, 17, 13), (27, 41, 30), (45, 65, 46), (70, 92, 64), (108, 128, 94)],
    'roxo': [(24, 13, 34), (62, 38, 78), (100, 64, 122), (140, 102, 162), (188, 156, 200)],
    'musgo': [(19, 23, 13), (47, 56, 30), (78, 91, 48), (114, 128, 74), (162, 172, 114)],
    'folhagem': [(22, 24, 12), (58, 64, 26), (98, 104, 42), (142, 140, 62), (190, 178, 98)],
    # os trajes sombrios (roupas_sombrias.py)
    'couro_sombra': [(11, 10, 14), (30, 28, 34), (50, 47, 56), (74, 70, 80), (110, 105, 116)],
    'pano_sombra': [(10, 9, 13), (25, 23, 30), (41, 38, 48), (60, 56, 68), (88, 83, 96)],
    'aco_sombra': [(16, 16, 22), (44, 44, 54), (76, 77, 90), (118, 119, 132), (178, 180, 190)],
    'correia': [(17, 12, 10), (42, 31, 25), (69, 52, 42), (98, 76, 61), (134, 110, 90)],
    'cristal_roxo': [(40, 16, 78), (92, 44, 168), (142, 84, 220), (190, 140, 248), (236, 214, 255)],
    'castanho': [(23, 16, 12), (58, 41, 29), (94, 70, 48), (132, 104, 74), (176, 150, 114)],
}

# Peça -> [armadura de onde ela vem, matéria do aço, do couro, da folha e do cristal].
CONJUNTOS = {
    'vigilia': {
        'elmo': ('couraca_ferro', 'bronze', 'couro_vinho', 'carmim', 'bronze'),
        'peitoral': ('couraca_ferro', 'bronze', 'couro_vinho', 'carmim', 'bronze'),
        'cinto': ('couraca_pedra', 'bronze', 'couro_vinho', 'carmim', 'bronze'),
        'ombreira': ('traje_brasa', 'bronze', 'carmim', 'carmim', 'bronze'),
        'luva': ('couraca_ferro', 'bronze', 'couro_vinho', 'carmim', 'bronze'),
        'bota': ('couraca_pedra', 'bronze', 'couro_vinho', 'carmim', 'bronze'),
    },
    'rastreador': {
        'elmo': ('manto_sal', 'pano_nevoa', 'couro_cinza', 'aco_nevoa', 'pano_nevoa'),
        'peitoral': ('gibao_la', 'pelo_claro', 'couro_cinza', 'pano_nevoa', 'pelo_claro'),
        'cinto': ('capa_charco', 'aco_nevoa', 'couro_cinza', 'couro_cinza', 'aco_nevoa'),
        'ombreira': ('capa_charco', 'pano_nevoa', 'couro_cinza', 'pano_nevoa', 'pano_nevoa'),
        'luva': ('capa_charco', 'couro_cinza', 'couro_cinza', 'couro_cinza', 'aco_nevoa'),
        'bota': ('gibao_la', 'pelo_claro', 'couro_cinza', 'pano_nevoa', 'pelo_claro'),
    },
    'quebra_colossos': {
        'elmo': ('carapaca', 'osso', 'couro_preto', 'osso', 'osso'),
        'peitoral': ('armadura_eco', 'couro_preto', 'osso', 'sangue', 'sangue'),
        'cinto': ('carapaca', 'osso', 'couro_preto', 'osso', 'osso'),
        'ombreira': ('carapaca', 'osso', 'couro_preto', 'osso', 'osso'),
        'luva': ('carapaca', 'osso', 'couro_preto', 'osso', 'osso'),
        'bota': ('carapaca', 'osso', 'couro_preto', 'osso', 'osso'),
    },
    'silencio': {
        'elmo': ('couraca_brasa', 'noite', 'ouro_velho', 'noite', 'noite'),
        'peitoral': ('traje_brasa', 'noite', 'ouro_velho', 'couro_noite', 'violeta'),
        'cinto': ('armadura_eco', 'couro_noite', 'couro_noite', 'ouro_velho', 'violeta'),
        'ombreira': ('armadura_eco', 'couro_noite', 'noite', 'ouro_velho', 'violeta'),
        'luva': ('couraca_brasa', 'noite', 'ouro_velho', 'noite', 'noite'),
        'bota': ('couraca_brasa', 'noite', 'ouro_velho', 'noite', 'noite'),
    },
    # roupas das classes: só o que vem dos kits (o resto é pano, de costurar_roupas.py)
    # os trajes das classes: só a bota (e a luva) é de kit; os panos saem de costurar_roupas.py
    'roupa_fundidor': {'bota': ('traje_brasa', 'carvao', 'couro_preto', 'castanho', 'ferro'), 'luva': ('traje_brasa', 'castanho', 'couro_preto', 'castanho', 'ferro')},
    'roupa_batedor': {'bota': ('capa_charco', 'castanho', 'couro_vinho', 'castanho', 'latao')},
    'roupa_andarilho': {'bota': ('gibao_la', 'pelo_claro', 'couro_vinho', 'castanho', 'pelo_claro')},
    'roupa_armadilheiro': {'bota': ('gibao_casca', 'castanho', 'couro_vinho', 'castanho', 'latao')},
    'roupa_bardo': {'bota': ('manto_sal', 'castanho', 'castanho', 'couro_vinho', 'latao')},
    'roupa_cacador': {'bota': ('capa_charco', 'castanho', 'couro_vinho', 'musgo', 'latao')},
    'roupa_baluarte': {'bota': ('traje_brasa', 'azul_noite', 'couro_cinza', 'azul_noite', 'prata'), 'luva': ('traje_brasa', 'couro_cinza', 'couro_cinza', 'azul_noite', 'prata')},
}

# Armas: matéria do aço, do cabo, do ornato (o que é quente na cabeça da arma), da folha e do cristal.
ARMAS = {
    'vigilia': ('bronze', 'couro_vinho', 'carmim', 'carmim', 'bronze'),
    'rastreador': ('aco_nevoa', 'couro_cinza', 'pelo_claro', 'pano_nevoa', 'aco_nevoa'),
    'quebra_colossos': ('osso', 'couro_preto', 'sangue', 'couro_preto', 'osso'),
    'silencio': ('noite', 'couro_noite', 'ouro_velho', 'couro_noite', 'violeta'),
}
# Onde acaba o cabo e começa a cabeça (fração da altura).
CABECA = {
    'espada_vigia': 0.17, 'espada_sal': 0.17, 'lamina_sino': 0.17, 'montante_caldeira': 0.22, 'presas_eco': 0.2,
    'tenaz_carapacu': 0.5, 'machado_madeira': 0.6, 'machado_pedra': 0.6, 'racha_nevoa': 0.6, 'machado_gancho': 0.66,
    'martelo_pedra': 0.6, 'malho_lodo': 0.6, 'marreta_fornalha': 0.6, 'maca_fonte': 0.55, 'maca_sino': 0.55,
    'badalo_arauto': 0.5, 'cetro_sal': 0.6, 'lanca_sal': 0.78, 'lanca_mare': 0.75, 'fuso_cinza': 0.65,
    'cetro_brasa_negra': 0.7, 'cajado_aprendiz': 0.75, 'cajado_triade': 0.72, 'bastao_andarilho': 0.8,
    'foice_nevoa': 0.72, 'ancora_mare': 0.45, 'punhos_rocha': 0.0, 'arco_sentinela': 0.0, 'arco_caca': 1.1,
    'funda': 1.1, 'harpa_bardo': 0.0, 'escudo_vigia': 0.0, 'escudo_sino': 0.0, 'escudo_ambar': 0.0,
}
# Armas de cabeça quente (bronze, barro, cobre): ela é o metal da arma, e não o ornato.
CABECA_DE_METAL = ('lamina_sino', 'malho_lodo', 'badalo_arauto', 'maca_sino', 'cetro_sal', 'harpa_bardo', 'punhos_rocha', 'escudo_sino', 'maca_fonte')
# Cabo de madeira cinza ou com pontos de outra cor: tudo nele é cabo.
CABO_INTEIRO = ('bastao_andarilho', 'marreta_fornalha', 'machado_gancho', 'foice_nevoa', 'cetro_brasa_negra', 'lanca_mare', 'maca_sino',
                'ancora_mare', 'cajado_aprendiz', 'cajado_triade', 'cetro_sal', 'badalo_arauto')
# Os escudos são de chapa rosada num aro de cobre: o que separa os dois é a força da cor.
CORTE = {'escudo_vigia': (0.38, 0.50), 'escudo_ambar': (0.38, 0.50)}


def ler(arquivo):
    """As peças do .glb ({nome: (posições, uv, faces)}) e a pintura."""
    b = open(os.path.join(RAIZ, arquivo + '.glb'), 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    g = json.loads(b[20:20 + n])
    bruto = b[28 + n:]

    def acc(i):
        a = g['accessors'][i]
        bv = g['bufferViews'][a['bufferView']]
        t, k = np.dtype(TIPOS[a['componentType']]), NCOMP[a['type']]
        ini = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
        passo = bv.get('byteStride', 0) or t.itemsize * k
        ind = np.arange(a['count'])[:, None] * passo + np.arange(t.itemsize * k)[None] + ini
        r = np.frombuffer(bruto, np.uint8)[ind].copy().view(t).reshape(-1, k)
        return r / np.iinfo(t).max if a.get('normalized') else r

    pecas = {}
    for no in g['nodes']:
        if 'mesh' in no:
            p = g['meshes'][no['mesh']]['primitives'][0]
            pecas[no.get('name', '')] = (acc(p['attributes']['POSITION']).astype(float), acc(p['attributes']['TEXCOORD_0']).astype(float),
                                         acc(p['indices']).reshape(-1, 3).astype(int))
    tex = g['textures'][g['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
    bv = g['bufferViews'][g['images'][tex]['bufferView']]
    ini = bv.get('byteOffset', 0)
    return pecas, Image.open(io.BytesIO(bruto[ini:ini + bv['byteLength']])).convert('RGB')


def altura_no_uv(P, UV, F, lado):
    """A altura (0 a 1) de cada texel e quais são da peça."""
    alt = np.zeros((lado, lado), np.float32)
    dentro = np.zeros((lado, lado), bool)
    h = (P[:, 1] - P[:, 1].min()) / max(np.ptp(P[:, 1]), 1e-6)
    uv = UV * lado - 0.5
    for f in F:
        a, b, d = uv[f]
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), d)).astype(int), 0)
        x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), d)).astype(int) + 1, lado)
        det = (b[0] - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (b[1] - a[1])
        if x1 <= x0 or y1 <= y0 or abs(det) < 1e-9:
            continue
        x, y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        v = ((x - a[0]) * (d[1] - a[1]) - (d[0] - a[0]) * (y - a[1])) / det
        w = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / det
        u = 1 - v - w
        ok = (u >= -0.03) & (v >= -0.03) & (w >= -0.03)
        alt[y[ok], x[ok]] = u[ok] * h[f[0]] + v[ok] * h[f[1]] + w[ok] * h[f[2]]
        dentro[y[ok], x[ok]] = True
    return alt, dentro


def esticar(dentro, passos, *mapas):
    """Leva os mapas alguns texels para fora das ilhas, para as emendas não mostrarem a cor antiga."""
    dentro = dentro.copy()
    for _ in range(passos):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            viz = np.roll(dentro, (dy, dx), (0, 1)) & ~dentro
            for m in mapas:
                m[viz] = np.roll(m, (dy, dx), (0, 1))[viz]
            dentro |= viz
    return dentro


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def materias(img, corte=(0.20, 0.34)):
    """O quanto cada texel é aço, couro, folha e cristal (somam 1), pela cor já sem as pinceladas miúdas."""
    a = np.asarray(img.filter(ImageFilter.MedianFilter(5)).filter(ImageFilter.GaussianBlur(1.5))).astype(np.float32) / 255
    mx, mn = a.max(2), a.min(2)
    c = np.maximum(mx - mn, 1e-5)
    sat = c / np.maximum(mx, 1e-3)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    h = np.where(mx == r, ((g - b) / c) % 6, np.where(mx == g, (b - r) / c + 2, (r - g) / c + 4)) * 60
    cor = suave(corte[0], corte[1], sat) * suave(0.03, 0.10, mx)

    def faixa(de, ate, borda=10):
        d = (h - de) % 360
        larg = (ate - de) % 360
        return suave(-borda, borda, np.where(d > 180 + larg / 2, d - 360, d)) * suave(-borda, borda, larg - np.where(d > 180 + larg / 2, d - 360, d))

    couro = faixa(345, 54) * cor
    folha = faixa(54, 150) * cor
    cristal = faixa(255, 345) * cor
    resto = np.maximum(couro + folha + cristal, 1.0)
    couro, folha, cristal = couro / resto, folha / resto, cristal / resto
    return [np.clip(1 - couro - folha - cristal, 0, 1), couro, folha, cristal]


def rampa(nome, t):
    cores = (np.asarray(RAMPAS[nome], np.float32) / 255)
    x = np.linspace(0, 1, len(cores))
    return np.stack([np.interp(t, x, cores[:, k]) for k in range(3)], -1)


def trocar(img, dentro, pesos, nomes, chroma=0.10):
    """Cada matéria corre o seu claro-escuro inteiro na rampa nova; fica um pouco da cor antiga, que dá variação."""
    a = np.asarray(img).astype(np.float32) / 255
    lum = a @ np.array([0.3, 0.55, 0.15], np.float32)
    fora = np.zeros_like(a)
    for p, nome in zip(pesos, nomes):
        m = dentro & (p > 0.5)
        if m.sum() < 60:
            m = dentro
        lo, meio, hi = np.percentile(lum[m], (4, 50, 98))
        lo, hi = lo * 0.8, max(hi, lo + 0.12)
        t = np.clip((lum - lo) / (hi - lo), 0, 1)
        # o tom do meio cai perto do meio da rampa, em peça clara ou escura
        alvo = np.clip((meio - lo) / (hi - lo), 0.12, 0.88)
        t = t ** np.clip(np.log(0.47) / np.log(alvo), 0.55, 1.6)
        fora += p[..., None] * rampa(nome, t)
    cinza = lum[..., None]
    return np.clip(fora + (a - cinza) * chroma, 0, 1)


def salvar(a, nome, lado):
    im = Image.fromarray((a * 255 + 0.5).astype(np.uint8))
    if im.width != lado:
        im = im.resize((lado, lado), Image.LANCZOS)
    im.save(os.path.join(SAIDA, nome + '.jpg'), quality=90, subsampling=0)
    return nome


# Os enfeites que tests/assar_visuais.gd faz: duas faixas em pé (base da peça embaixo, ponta em cima) e o pano à direita.
# [matéria da faixa A, da faixa B, do pano, da barra e do emblema dele]
ENFEITES = {
    'vigilia': ('carmim', 'bronze', 'carmim', 'bronze'),
    'rastreador': ('osso', 'couro_cinza', None, None),
    'quebra_colossos': ('osso', 'couro_preto', 'sangue', 'osso'),
    'silencio': ('ouro_velho', 'noite', 'couro_noite', 'ouro_velho'),
}


def pinceladas(rng, lado, alto, largo):
    """Manchas compridas de `alto` x `largo` texels com borda de pincel, de 0 a 1."""
    r = Image.fromarray((rng.random((max(2, lado // alto), max(2, lado // largo))) * 255).astype(np.uint8))
    a = np.asarray(r.resize((lado, lado), Image.BICUBIC).filter(ImageFilter.MedianFilter(7))).astype(np.float32) / 255
    return (a - a.min()) / max(np.ptp(a), 1e-3)


def enfeites(visual):
    lado = 512
    rng = np.random.default_rng(sum(map(ord, visual)))
    v, u = np.mgrid[0:lado, 0:lado].astype(np.float32) / lado
    miudo = 0.6 * pinceladas(rng, lado, 40, 7) + 0.4 * pinceladas(rng, lado, 90, 18)
    largo = pinceladas(rng, lado, 60, 40)
    a_, b_, pano, metal = ENFEITES[visual]
    fora = np.zeros((lado, lado, 3), np.float32)
    # faixa A: escura na base (o que fica dentro do elmo) e clara na ponta; anéis no osso
    t = 0.30 + 0.42 * (1 - v) + 0.34 * (miudo - 0.5) + 0.10 * (largo - 0.5)
    if a_ == 'osso':
        t += 0.10 * np.sin(v * 95 + 3 * largo) * suave(0.25, 0.8, v) - 0.10 * suave(0.75, 1.0, v)
    if a_ == 'ouro_velho':
        t = 0.50 + 0.5 * (largo - 0.5) + 0.25 * (miudo - 0.5) + 0.22 * suave(0.10, 0.22, u) - 0.16 * suave(0.0, 0.08, 0.10 - np.abs(u - 0.125))
    fora[:] = rampa(a_, np.clip(t, 0.04, 0.96))
    if a_ == 'ouro_velho':
        # fissuras violeta, do som que escapou do sino
        veia = np.abs(pinceladas(rng, lado, 46, 40) - 0.5)
        k = (1 - suave(0.012, 0.04, veia))[..., None] * 0.85
        fora = fora * (1 - k) + rampa('violeta', np.full_like(u, 0.72)) * k
    tb = np.clip(0.46 + 0.35 * (miudo - 0.5) + 0.3 * (largo - 0.5), 0.05, 0.95)
    fora = np.where((u >= 0.25)[..., None], rampa(b_, tb), fora)
    if pano:
        x = (u - 0.52) / 0.46 * 2 - 1       # -1 a 1 na largura do pano
        dobra = 0.5 + 0.5 * np.cos(x * 5 + 0.6 * np.sin(v * 5))
        tp = 0.26 + 0.24 * dobra + 0.20 * (largo - 0.5) + 0.16 * (miudo - 0.5) - 0.10 * suave(0.12, 0.0, v)
        cor = rampa(pano, np.clip(tp, 0.03, 0.9))
        ouro = rampa(metal, np.clip(0.42 + 0.22 * dobra + 0.3 * (miudo - 0.5), 0.05, 0.92))
        torto = 0.012 * (largo - 0.5)
        barra = np.maximum(suave(0.80, 0.84, np.abs(x) + torto) * (1 - suave(0.93, 0.96, np.abs(x))), suave(0.89, 0.905, v + torto) * (1 - suave(0.955, 0.97, v)))
        # emblema: um sino (com a boca aberta e o badalo) ou, no Quebra-Colossos, três riscos de garra
        ey = (v - 0.54) / 0.19
        if visual == 'quebra_colossos':
            em = np.zeros_like(u)
            for i in (-1, 0, 1):
                em = np.maximum(em, 1 - suave(0.05, 0.10, np.abs(x - i * 0.30 + 0.16 * ey + 0.05 * np.sin(ey * 4 + i)) / np.sqrt(np.clip(1 - (ey / 1.05) ** 2, 1e-3, 1))))
            em *= np.abs(ey) < 1.05
        else:
            # o pano tem 0,19 m de largura e 0,36 de altura: ey corre 0,061 m, x corre 0,093 m
            meia = 0.27 + 0.07 * suave(-0.75, 0.2, ey) + 0.17 * suave(0.30, 0.80, ey) ** 1.5
            corpo = (1 - suave(-0.03, 0.03, np.abs(x) - meia * np.sqrt(np.clip((ey + 0.95) / 0.45, 0, 1)))) * (ey > -0.95) * (1 - suave(0.80, 0.85, ey))
            alca = 1 - suave(0.03, 0.07, np.abs(np.hypot(x, (ey + 1.05) * 0.66) - 0.12))
            corpo = np.maximum(corpo, alca * (ey < -0.9))
            vao = (1 - suave(0.0, 0.05, np.abs(ey - 0.50) - 0.03))
            badalo = 1 - suave(0.10, 0.14, np.hypot(x, (ey - 1.02) * 0.66))
            racha = (1 - suave(0.015, 0.04, np.abs(x - 0.06 * np.sin(ey * 9)))) * (ey > -0.2) * (visual == 'silencio')
            em = np.clip(np.maximum(corpo * (1 - vao * 0.9) * (1 - racha), badalo), 0, 1)
        gasto = 0.80 + 0.2 * suave(0.25, 0.5, miudo)
        k = (np.clip(np.maximum(barra, em), 0, 1) * gasto)[..., None]
        fora = np.where((u >= 0.5)[..., None], cor * (1 - k) + ouro * k, fora)
    return salvar(np.asarray(Image.fromarray((np.clip(fora, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))).astype(np.float32) / 255, visual + '__enfeites', lado)


def pintar_kit(args):
    visual, kit = args
    pecas, img = ler('kit_' + kit)
    lado = img.width
    pesos = materias(img)
    fora = np.asarray(img).astype(np.float32) / 255
    for peca, dd in CONJUNTOS[visual].items():
        if dd[0] != kit:
            continue
        _, dentro = altura_no_uv(*pecas[peca], lado)
        nova = trocar(img, dentro, pesos, dd[1:])
        borda = esticar(dentro, 4)
        fora = np.where(borda[..., None], nova, fora)
    return salvar(fora, '%s__%s' % (visual, kit), lado)


def pintar_arma(args):
    visuais, arma = args
    pecas, img = ler('arm_' + arma)
    lado = img.width
    alt, dentro = altura_no_uv(*next(iter(pecas.values())), lado)
    esticar(dentro, 6, alt)
    aco, couro, folha, cristal = materias(img, CORTE.get(arma, (0.20, 0.34)))
    cabeca = suave(-0.012, 0.012, alt - CABECA[arma])
    if arma in CABECA_DE_METAL:
        aco, couro = aco + couro * cabeca, couro * (1 - cabeca)
    if arma == 'punhos_rocha':
        aco, folha, cristal = aco + folha + cristal, folha * 0, cristal * 0
    if arma in CABO_INTEIRO:
        couro = couro + (aco + folha + cristal) * (1 - cabeca)
        aco, folha, cristal = aco * cabeca, folha * cabeca, cristal * cabeca
    pesos = [aco, couro * (1 - cabeca), couro * cabeca, folha, cristal]
    return [salvar(trocar(img, dentro, pesos, ARMAS[v]), '%s__arm_%s' % (v, arma), 512) for v in visuais]


def main():
    os.makedirs(SAIDA, exist_ok=True)
    quais = [a for a in sys.argv[1:] if not a.startswith('--')] or list(CONJUNTOS)
    so = [a.split('=')[1] for a in sys.argv if a.startswith('--arma=')]
    kits = sorted({(v, d[0]) for v in quais for d in CONJUNTOS.get(v, {}).values()}) if '--so-armas' not in sys.argv and not so else []
    armas = [([v for v in quais if v in ARMAS], a) for a in (so or CABECA)] if '--so-armaduras' not in sys.argv else []
    if '--so-armas' not in sys.argv and not so:
        for v in quais:
            if v in ENFEITES:
                enfeites(v)
    with Pool(4) as p:
        r1 = p.map_async(pintar_kit, kits, 1)
        r2 = p.map_async(pintar_arma, armas, 1)
        print(len(r1.get()), 'pinturas de armadura;', sum(len(x) for x in r2.get()), 'de arma')


if __name__ == '__main__':
    main()
