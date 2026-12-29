#!/usr/bin/env python3
"""Os cinco chefes das Fendas no estilo dos colossos novos (Tripo, um arquivo por chefe): o mesmo preparo de separar_noite.py e
separar_padrao.py, com os nomes de arquivo que o jogo já usa, mais triângulos e a pintura em 2048 (o relevo fica em 1024).
Depois: tools/blender/fendas.py (esqueleto e animações) e, uma vez só, tools/suavizar_detalhe.py.

  python3 tools/separar_fendas.py <pasta com guardiao/ besouro_raiz/ ... (o .obj e a textura)> <saída> [nomes...]
"""
import os
import sys

import bpy
import numpy as np
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_padrao as padrao

noite, kit = padrao.noite, padrao.kit
ARQUIVO = {"guardiao": "ini_guardiao", "besouro_raiz": "fen_besouro_raiz", "escoria": "fen_escoria", "escorpiao_sal": "fen_escorpiao_sal",
           "sapo_badalo": "fen_sapo_badalo"}
VOLTA = {n: 270 for n in ARQUIVO}
VOLTA["guardiao"] = 275
TRIS = {"guardiao": 18000}
# asa fina: as duas faces não podem virar uma só
SOLDA = {"guardiao": 0.00005}
LINHA = {}
# meio do corpo fora do meio da caixa: quanto andar em X e Y
DESLOCA = {"guardiao": (0.022, -0.05)}
# membrana fina como papel: depois de reduzida, uma face atravessa a outra. (até que grossura, quanto cada face anda para fora)
ENGROSSA = {"guardiao": (0.012, 0.0028)}


def engrossar(alta):
    """Afasta as duas faces do que é fino: a face de trás é o ponto mais perto com a normal ao contrário."""
    nome = alta.name.removesuffix("_alta")
    fino, quanto = ENGROSSA[nome]
    P = kit.coords(alta).astype(float)
    F = noite.faces(alta)
    c = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    _, junto = np.unique(P.round(5), axis=0, return_inverse=True)  # a costura do UV não pode abrir
    junto = junto.ravel()
    N = np.stack([np.bincount(junto[F].ravel(), np.repeat(c[:, k], 3)) for k in range(3)], 1)[junto]
    N /= np.linalg.norm(N, axis=1)[:, None] + 1e-12
    meio = P[F].mean(1)
    Nf = c / (np.linalg.norm(c, axis=1)[:, None] + 1e-12)
    quais = np.random.default_rng(1).permutation(len(F))[:400000]
    arv = cKDTree(np.c_[meio[quais], 0.02 * Nf[quais]])
    amostra = np.random.default_rng(2).permutation(len(P))[:200000]
    g = arv.query(np.c_[P[amostra], -0.02 * N[amostra]], workers=-1)[0]
    d = cKDTree(P[amostra]).query(P, k=6, workers=-1)[1]
    k = np.clip((fino - g[d].mean(1)) / (0.4 * fino), 0, 1)
    k = (np.bincount(junto, k) / np.bincount(junto))[junto]
    print("FINO", nome, "%.0f%% da malha, grossura de %.4f" % (100 * (k > 0.5).mean(), np.median(g[g < fino])))
    alta.data.vertices.foreach_set("co", (P + N * (k * quanto)[:, None]).astype("f4").ravel())
    alta.data.update()


def assar(alta, baixa, _assar=kit.assar):
    _assar(alta, baixa)
    for n in baixa.data.materials[0].node_tree.nodes:
        if n.type != "TEX_IMAGE":
            continue
        im = n.image
        if im.name.startswith("nor"):
            im.scale(1024, 1024)
        p = np.empty(len(im.pixels), "f4")
        im.pixels.foreach_get(p)
        p = p.reshape(im.size[1], im.size[0], 4)
        if im.name.startswith("cor"):  # o raio que passa entre duas peças deixa um caco preto: vale a cor mais perto
            furo = p[..., :3].max(2) < 0.004
            print("FUROS", alta.name, "%.1f%%" % (100 * furo.mean()))
            i = padrao.distance_transform_edt(furo, return_distances=False, return_indices=True)
            p[..., :3] = p[i[0], i[1], :3]
        else:  # relevo pelo avesso sombreia de preto: fica liso
            p[p[..., 2] < 0.62, :3] = (0.5, 0.5, 1)
        im.pixels.foreach_set(p.ravel())
        im.update()
        im.pack()


if __name__ == "__main__":
    kit.assar, kit.LADO = assar, 2048
    kit.SOLDA.update(SOLDA)
    noite.ARQUIVO, noite.VOLTA, noite.TRIS, noite.CASCA = ARQUIVO, VOLTA, TRIS, {}
    noite.OLHOS, noite.ROSTO, noite.FUMACA = {}, {}, {}
    padrao.LINHA, padrao.CABECA = LINHA, {}
    kit.DESLOCA.update(DESLOCA)
    noite.AJUSTE = {**{n: padrao.endireitar for n in LINHA}, **{n: engrossar for n in ENGROSSA}}
    noite.separar(sys.argv[1], sys.argv[2], sys.argv[3:])
