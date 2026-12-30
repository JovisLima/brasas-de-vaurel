#!/usr/bin/env python3
"""As armaduras montadas com peças das que vieram do Tripo (tools/armaduras_do_tripo.py), repintadas: Couraça de Brasa, Traje
de Geada e Traje de Brasa. Cada peça vem do kit que está em DE, com a malha e o relevo dela, e a cor nova sai da cor antiga
(o claro continua claro, a costura continua no lugar). A Couraça de Brasa ganha rachaduras acesas, contínuas em volta da peça.

  python3 tools/armaduras_montadas.py <pasta dos kits prontos> <saída> [id ...]      (precisa de bpy, numpy, scipy, pillow)

Os kits de entrada são os de assets/modelos/tripo, já alisados. Depois: importar e tests/assar_armaduras.tscn.
"""
import io
import os
import sys

import bpy
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import armaduras_do_tripo as kits
import suavizar_detalhe as glb

DE = {
    'couraca_brasa': dict(elmo='couraca_pedra', peitoral='couraca_pedra', ombreira='armadura_eco', luva='couraca_pedra', cinto='couraca_pedra', bota='couraca_pedra'),
    'traje_geada': dict(elmo='gibao_la', peitoral='gibao_casca', ombreira='carapaca', luva='gibao_la', cinto='gibao_la', bota='gibao_la'),
    'traje_brasa': dict(elmo='manto_sal', peitoral='manto_sal', ombreira='couraca_ferro', luva='couraca_ferro', cinto='manto_sal', bota='manto_sal'),
}


def suave(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mistura(a, b, t):
    return a + (b - a) * np.asarray(t)[..., None]


def luz(c):
    return c @ np.array([0.3, 0.59, 0.11])


def quente(c):
    """0 no cinza e no azul, 1 no couro e no cobre."""
    return (c[:, 0] - c[:, 2]) / np.maximum(c.max(1), 0.02)


def rachaduras(P, celula, grossura, semente):
    """0 a 1: a linha entre as células de um mosaico em 3D, meio torta, que aparece e some."""
    rng = np.random.default_rng(semente)
    onda = lambda f, s: np.stack([np.sin(P @ v * f + s * k) for k, v in enumerate(rng.normal(size=(3, 3)))], 1)
    Q = P + onda(38, 1.7) * 0.0045 + onda(95, 0.9) * 0.0016
    lo, hi = Q.min(0), Q.max(0)
    n = int(np.prod((hi - lo) / celula + 1) * 1.1)
    d = cKDTree(rng.uniform(lo, hi, (n, 3))).query(Q, k=2, workers=-1)[0]
    vai = suave(onda(17, 2.3).sum(1), 0.0, 1.2)
    linha = np.exp(-((d[:, 1] - d[:, 0]) / grossura) ** 2)
    halo = np.exp(-((d[:, 1] - d[:, 0]) / (grossura * 4.5)) ** 2)
    return linha * vai, halo * vai


def couraca_brasa(c, P, de, nome):
    L, q = luz(c), quente(c)
    if de == 'armadura_eco':  # a placa rosada, o filete de latão e o cristal
        roxo = suave(c[:, 2] - c[:, 1], 0.06, 0.16)
        filete = suave(c[:, 1] - c[:, 2], 0.05, 0.11) * suave(L, 0.22, 0.34)
        placa = np.maximum(suave(c[:, 0] - c[:, 1], 0.05, 0.11) * (1 - filete), roxo)
        couro = mistura(c * 0.55, L[:, None] * [1.0, 0.62, 0.42] * 0.95, filete)
    else:
        placa = 1 - suave(q, 0.10, 0.24)
        roxo = np.zeros(len(c))
        couro = mistura(L[:, None] * [0.62, 0.52, 0.48], c * 0.75, suave(L, 0.25, 0.5))
    vidro = (0.035 + 0.62 * np.clip(L, 0, 1) ** 1.5)[:, None] * [0.96, 0.90, 1.0]
    nova = mistura(couro, vidro, placa)
    linha, halo = rachaduras(P, 0.066, 0.0017, 5)
    if nome == 'bota':  # a sola é cinza como a pedra, mas não racha
        placa = placa * suave(P[:, 1] - P[:, 1].min(), 0.09, 0.12)
    linha, halo = linha * placa * (1 - roxo), halo * placa * (1 - roxo)
    brilho = linha[:, None] * [0.95, 0.40, 0.10] + halo[:, None] * [0.30, 0.06, 0.01] + (roxo * (0.25 + L * 0.7))[:, None] * [0.95, 0.36, 0.08]
    nova = mistura(nova, np.array([0.95, 0.42, 0.12]) * np.ones((len(c), 1)), np.clip(linha + roxo * 0.9, 0, 1))
    return nova, brilho


def traje_geada(c, P, de, nome):
    L, q = luz(c), quente(c)
    if de == 'gibao_la':
        la = 1 - suave(q, 0.30, 0.42)
        return mistura(L[:, None] * [0.80, 0.93, 1.12] * 1.2, L[:, None] * [0.99, 1.04, 1.10], la), None
    la = suave(L, 0.42, 0.60) * (1 - suave(q, 0.42, 0.55))
    if de == 'carapaca':  # o osso da borda vira neve, o casco vira gelo escuro
        la = suave(q, 0.10, 0.25) * suave(L, 0.30, 0.45)
        return mistura(L[:, None] * [0.98, 1.16, 1.40] * 1.2, L[:, None] * [1.05, 1.10, 1.16] * 1.1, la), None
    geada = suave(c[:, 1] - c[:, 0], -0.02, 0.05)  # onde a casca tinha musgo
    base = L[:, None] * [0.90, 1.03, 1.20] * 1.22
    base = mistura(base, (0.25 + L * 1.1)[:, None] * [0.90, 0.98, 1.06], geada * 0.7)
    return mistura(base, L[:, None] * [1.00, 1.05, 1.11] * 1.05, la), None


def traje_brasa(c, P, de, nome):
    L, q = luz(c), quente(c)
    if de == 'couraca_ferro':  # o ferro vira cobre queimado
        metal = 1 - suave(q, 0.12, 0.26)
        return mistura(c * 0.62, (0.02 + L * 1.15)[:, None] * [1.18, 0.75, 0.55], metal), None
    cristal = suave(c[:, 0] - c[:, 1], 0.07, 0.12) * (1 - suave(c[:, 1] - c[:, 2], 0.015, 0.04)) * suave(L, 0.38, 0.5)
    couro = suave(q, 0.32, 0.46)
    nova = mistura(L[:, None] * [0.62, 0.575, 0.55], c * 0.62, couro)
    nova = mistura(nova, (0.25 + L * 0.75)[:, None] * [1.05, 0.46, 0.16], cristal)
    return nova, (cristal * L)[:, None] * [0.85, 0.30, 0.06]


PINTAR = {'couraca_brasa': couraca_brasa, 'traje_geada': traje_geada, 'traje_brasa': traje_brasa}


def montar(id_, pasta, saida):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    pares = []
    for de in sorted(set(DE[id_].values())):
        bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, 'kit_%s.glb' % de))
        vindos = {o.name.split('.')[0]: o for o in bpy.context.selected_objects if o.type == 'MESH'}
        for nome, o in vindos.items():
            if DE[id_].get(nome) != de:
                bpy.data.objects.remove(o)
                continue
            o.parent, o.name = None, nome + '_alta'
            b = o.copy()
            b.data = o.data.copy()
            b.name = nome
            bpy.context.scene.collection.objects.link(b)
            b.data.materials.clear()
            pares.append((o, b))
    pares.sort(key=lambda p: p[1].name)
    kits.assar(pares)
    bpy.ops.object.select_all(action='DESELECT')
    for _, b in pares:
        b.hide_render = False
        b.select_set(True)
    arq = os.path.join(saida, 'kit_%s.glb' % id_)
    bpy.ops.export_scene.gltf(filepath=arq, use_selection=True, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=95,
                              export_tangents=False, export_animations=False)
    repintar(arq, id_)
    print('KIT', id_, os.path.getsize(arq))


def repintar(arq, id_):
    g, b = glb.ler(arq)
    m = g['materials'][0]
    ic = g['textures'][m['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
    v = g['bufferViews'][g['images'][ic]['bufferView']]
    cor = np.asarray(Image.open(io.BytesIO(bytes(b[v.get('byteOffset', 0):][:v['byteLength']]))).convert('RGB'), np.float64) / 255
    lado = len(cor)
    aceso = np.zeros_like(cor)
    feito = np.zeros((lado, lado), bool)
    for k, no in enumerate(n for n in g['nodes'] if 'mesh' in n):
        for p in g['meshes'][no['mesh']]['primitives']:
            P, U = glb.dado(g, b, p['attributes']['POSITION']), glb.dado(g, b, p['attributes']['TEXCOORD_0'])
            F = glb.dado(g, b, p['indices']).reshape(-1, 3).astype(np.int64)
            y, x, t, w = glb.pixels(U, F, lado)
            pos = np.einsum('ij,ijk->ik', np.clip(w, 0, 1), P[F[t]])
            nova, brilho = PINTAR[id_](cor[y, x], pos + k, DE[id_][no['name'].split('.')[0]], no['name'].split('.')[0])
            aceso[y, x] = 0 if brilho is None else np.clip(brilho, 0, 1)
            cor[y, x] = np.clip(nova, 0, 1)
            feito[y, x] = True
    # a margem das ilhas fica com a cor nova do vizinho: com a antiga, a emenda aparecia como um risco
    perto = distance_transform_edt(~feito, return_distances=False, return_indices=True)
    cor, aceso = cor[tuple(perto)], aceso[tuple(perto)]
    novas = {ic: glb.jpg(cor)}
    b = glb.trocar_imagens(g, b, novas)
    if aceso.max() > 0:
        im = Image.fromarray((aceso * 255 + 0.5).astype(np.uint8)).resize((1024, 1024), Image.BOX)
        s = io.BytesIO()
        im.save(s, 'JPEG', quality=90)
        b += b'\0' * (-len(b) % 4)
        g['bufferViews'].append({'buffer': 0, 'byteOffset': len(b), 'byteLength': len(s.getvalue())})
        b += s.getvalue()
        g['images'].append({'bufferView': len(g['bufferViews']) - 1, 'mimeType': 'image/jpeg', 'name': 'brilho'})
        g['textures'].append({'source': len(g['images']) - 1, 'sampler': 0} if g.get('samplers') else {'source': len(g['images']) - 1})
        m['emissiveTexture'] = {'index': len(g['textures']) - 1}
        m['emissiveFactor'] = [1, 1, 1]
        g['buffers'][0]['byteLength'] = len(b) + (-len(b) % 4)
    glb.gravar(arq, g, b)


if __name__ == '__main__':
    pasta, saida, *quais = sys.argv[1:]
    for id_ in quais or DE:
        montar(id_, pasta, saida)
