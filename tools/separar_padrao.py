#!/usr/bin/env python3
"""Fauna, montaria, mascote e bichos do mar refeitos no estilo dos monstros da noite (Tripo, um arquivo por criatura): o
mesmo preparo de separar_noite.py, com os nomes de arquivo que o jogo já usa.
Depois: tools/blender/padrao.py (esqueleto e animações).

  python3 tools/separar_padrao.py <pasta com carneiro/ potro/ ... (o .obj e as texturas)> <saída> [nomes...]

O Tripo entrega o bicho de quatro patas com a cara virada para quem olha a foto e o rabo para o lado. Aqui ele é
endireitado antes de reduzir: a linha do meio, do rabo ao focinho (LINHA), vira uma reta, e a cabeça de pescoço em pé gira
no próprio pescoço (CABECA).
"""
import os
import sys

import numpy as np
from scipy.ndimage import distance_transform_edt

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_noite as noite

kit = noite.kit
ARQUIVO = {"carneiro": "fau_carneiro", "potro": "fau_potro", "javali": "fau_javali", "lhama": "fau_lhama", "lobo": "fau_lobo",
           "urso_cinza": "fau_urso_cinza", "brasalisco": "bic_brasalisco", "eremita": "kit_eremita", "lagosta": "kit_lagosta"}
VOLTA = {n: 270 for n in ARQUIVO}
TRIS = {"carneiro": 7000, "potro": 7500, "javali": 7500, "lhama": 7500, "lobo": 7500, "urso_cinza": 8500, "brasalisco": 11000,
        "eremita": 6500, "lagosta": 8000}
# pelo em fiapos soltos trava a redução: a malha cheia vira antes uma casca só, com este grão
CASCA = {"carneiro": 0.005, "potro": 0.004, "javali": 0.005, "lhama": 0.005, "lobo": 0.004, "urso_cinza": 0.005}

# linha do meio vista de cima (x, y), do rabo ao focinho
LINHA = {
    "potro": [(0, 0.5), (0, 0), (0, -0.22), (0.02, -0.32), (0.055, -0.4), (0.1, -0.48)],
    "lobo": [(0.15, 0.5), (0.1, 0.4), (0.03, 0.28), (0, 0.18), (-0.025, 0), (-0.045, -0.2), (-0.035, -0.31), (0.01, -0.39), (0.1, -0.49)],
    "javali": [(0.17, 0.5), (0.115, 0.42), (0.075, 0.33), (0.03, 0.16), (-0.03, 0.02), (-0.075, -0.12), (-0.075, -0.24), (-0.035, -0.37), (0.02, -0.5)],
    "urso_cinza": [(-0.055, 0.5), (-0.05, 0.35), (-0.01, 0.13), (0.035, -0.05), (0.04, -0.16), (0.02, -0.27), (-0.03, -0.37), (-0.105, -0.49)],
    "carneiro": [(-0.13, 0.48), (-0.1, 0.35), (-0.04, 0.12), (0.035, -0.08), (0.095, -0.23), (0.08, -0.35), (0.015, -0.49)],
    "brasalisco": [(0.25, 0.47), (0.2, 0.41), (0.12, 0.32), (0.05, 0.22), (0, 0.12), (-0.04, -0.05), (-0.085, -0.2), (-0.095, -0.3), (-0.07, -0.39), (0, -0.5)],
}
# graus, eixo do pescoço (x, y) e altura em que o giro começa e termina
CABECA = {"lhama": (-40, (0.0, -0.37), 0.66, 0.79)}


def curva(pontos, passo=0.004):
    """Catmull-Rom pelos pontos, em passos curtos."""
    p = np.array(pontos, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    r = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        for t in np.linspace(0, 1, max(2, int(np.linalg.norm(c - b) / passo)), endpoint=False):
            r.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(r + [p[-2]])


def linha_reta(P, pontos, largo=0.05):
    """Cada ponto da linha leva a sua volta consigo, e cada vértice segue a média dos pontos mais próximos dele (como pele
    presa a ossos): pata aberta do lado de dentro da curva não rasga."""
    c = curva(pontos, 0.02)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))]
    t = np.gradient(c, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    N = P.copy()
    for i in range(0, len(P), 50000):
        v = P[i:i + 50000, None, :2] - c[None]
        d = (v ** 2).sum(2)
        w = np.exp(-(d - d.min(1)[:, None]) / (2 * largo ** 2))
        w /= w.sum(1)[:, None]
        # o que passa das pontas da linha segue reto
        N[i:i + 50000, 1] = -(w * (s + (v * t).sum(2))).sum(1)
        N[i:i + 50000, 0] = (w * (v[..., 1] * t[:, 0] - v[..., 0] * t[:, 1])).sum(1)
    return N


def girar_cabeca(P, graus, eixo, baixo, cima):
    k = np.clip((P[:, 2] - baixo) / (cima - baixo), 0, 1)
    a = np.radians(graus) * k * k * (3 - 2 * k) * (P[:, 1] < 0)
    x, y = P[:, 0] - eixo[0], P[:, 1] - eixo[1]
    return np.c_[x * np.cos(a) - y * np.sin(a) + eixo[0], x * np.sin(a) + y * np.cos(a) + eixo[1], P[:, 2]]


def endireitar(alta):
    nome = alta.name.removesuffix("_alta")
    P = kit.coords(alta)
    if nome in LINHA:
        P = linha_reta(P, LINHA[nome])
    if nome in CABECA:
        P = girar_cabeca(P, *CABECA[nome])
    lo, hi = P.min(0), P.max(0)
    P = (P - [0, (lo[1] + hi[1]) / 2, lo[2]]) / (hi - lo).max()
    alta.data.vertices.foreach_set("co", P.astype("f4").ravel())
    alta.data.update()


def tinta(o, nome):
    """O raio do assado passa entre dois fiapos de pelo e deixa um caco preto: a cor vem do ponto pintado mais perto.
    E o musgo do urso vira cinza velha, porque ele só vive no Campo de Cinzas."""
    for n in o.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE":
            continue
        im = n.image
        p = np.empty(len(im.pixels), "f4")
        im.pixels.foreach_get(p)
        p = p.reshape(im.size[1], im.size[0], 4)
        if im.name.startswith("cor"):
            furo = p[..., :3].max(2) < 0.004
            print("FUROS", nome, "%.1f%%" % (100 * furo.mean()))
            i = distance_transform_edt(furo, return_distances=False, return_indices=True)
            p[..., :3] = p[i[0], i[1], :3]
            if nome == "urso_cinza":
                r, g, b = p[..., 0], p[..., 1], p[..., 2]
                k = np.clip((g / (r + 1e-4) - 0.88) / 0.05, 0, 1) * np.clip((0.74 - b / (g + 1e-4)) / 0.14, 0, 1)
                k = k[..., None]
                luz = (p[..., :3] @ [0.3, 0.6, 0.1])[..., None]
                p[..., :3] = p[..., :3] * (1 - k) + luz * [1.12, 1.03, 0.96] * k
        else:
            # relevo virado para dentro (o raio pegou o avesso de um fiapo) sombreia de preto: fica liso
            p[p[..., 2] < 0.62, :3] = (0.5, 0.5, 1)
        im.pixels.foreach_set(p.ravel())
        im.update()
        im.pack()


def assar(alta, baixa, _assar=kit.assar):
    _assar(alta, baixa)
    tinta(baixa, alta.name.removesuffix("_alta"))


if __name__ == "__main__":
    kit.assar = assar
    noite.ARQUIVO, noite.VOLTA, noite.TRIS, noite.CASCA = ARQUIVO, VOLTA, TRIS, CASCA
    noite.OLHOS, noite.ROSTO, noite.FUMACA = {}, {}, {}
    noite.AJUSTE = {n: endireitar for n in [*LINHA, *CABECA]}
    noite.separar(sys.argv[1], sys.argv[2], sys.argv[3:])
