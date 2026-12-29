#!/usr/bin/env python3
"""Kits de cenário das Fendas Profundas (Tripo, quatro peças soltas num arquivo só) -> um .glb por peça, com a textura
assada da malha cheia (cor e relevo). Base em y = 0, meio em x = z = 0, maior medida 1.

O Tripo entrega cada peça um pouco tombada e torta (ele imita a perspectiva do desenho). Aqui ela volta para o prumo e para
o esquadro, senão o piso não encaixa na ponte.

  python3 tools/separar_kit_fundo.py <pasta com kit_a/ kit_b/ kit_c/ (o .obj e a textura)> <saída> [kits...]
"""
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_kit_inimigos as kit
import separar_padrao as padrao

# ordem: cima esquerda, cima direita, baixo esquerda, baixo direita; triângulos de cada peça
KITS = {
    "kit_a": [("fun_piso", 5000), ("fun_ponte", 5000), ("fun_ponte_quebrada", 4500), ("fun_mureta", 3500)],
    "kit_b": [("fun_ancora", 5000), ("fun_arco", 5000), ("fun_lanterna", 3500), ("fun_poco", 6000)],
    "kit_c": [("fun_sino_caido", 6000), ("fun_estatua", 6000), ("fun_cristal", 4500), ("fun_bau", 4500)],
}
# onde passa o corte entre as peças, de 0 a 1: na largura da fila de cima, na da fila de baixo e na altura
CORTE = {"kit_a": (0.6, 0.41, 0.5)}
# sem corte: as quatro maiores peças ligadas, da que tem mais triângulos na malha cheia para a que tem menos
TAMANHO = {"kit_b": [3, 1, 0, 2], "kit_c": [0, 1, 2, 3]}
REDONDAS = ("fun_poco", "fun_cristal", "fun_sino_caido")
# nestas o prumo vem do piso em que se apoiam (a face de baixo do casco): em cima não há nada plano
APOIO = ("fun_ancora", "fun_arco", "fun_lanterna", "fun_sino_caido", "fun_estatua", "fun_cristal", "fun_bau")


def apoio(P):
    """Direção para cima da maior face de baixo do casco convexo da peça."""
    from scipy.spatial import ConvexHull
    h = ConvexHull(P)
    t = P[h.simplices]
    area = np.linalg.norm(np.cross(t[:, 1] - t[:, 0], t[:, 2] - t[:, 0]), axis=1)
    baixo = h.equations[:, 2] < -np.cos(np.radians(25))
    N, area = h.equations[baixo, :3], area[baixo]
    return -N[(((N @ N.T) > np.cos(np.radians(2.5))) @ area).argmax()]


def aprumar(o, nome):
    """As faces de cima ficam na horizontal e as dos lados em esquadro. A malha guarda três direções (cima, frente, lado); tomar
    cada uma como eixo novo desfaz de uma vez o tombo, o giro e o losango."""
    P, F = kit.coords(o), padrao.noite.faces(o)
    N = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    area = np.linalg.norm(N, axis=1) + 1e-12
    N /= area[:, None]

    def pico(d, lados=False, folga=20.0):
        """Direção em que mais faces concordam, perto de d."""
        k = N @ d
        sg = np.where(k < 0, -1.0, 1.0) if lados else 1.0
        M, k = N * np.reshape(sg, (-1, 1)), k * sg
        perto = k > np.cos(np.radians(folga))
        M, w = M[perto], area[perto]
        if len(M) < 50:
            return d
        celas = np.round(M / 0.035).astype(int)
        _, quem = np.unique(celas, axis=0, return_inverse=True)
        v = M[quem.ravel() == np.bincount(quem.ravel(), w).argmax()].mean(0)
        for aperto in (8, 5, 3, 3):
            q = M @ (v / np.linalg.norm(v)) > np.cos(np.radians(aperto))
            v = (M[q] * w[q, None]).sum(0)
        return v / np.linalg.norm(v)
    cima = apoio(P) if nome in APOIO else pico(np.array([0, 0, 1.0]))
    if nome in REDONDAS:
        a = np.array([1.0, 0, 0]) - cima * cima[0]
        a /= np.linalg.norm(a)
        A = np.stack([a, np.cross(cima, a), cima])
    else:
        lado = np.abs(N[:, 2]) < 0.35
        ang = np.degrees(np.arctan2(N[lado, 1], N[lado, 0])) % 90
        h = np.bincount((ang / 3).astype(int) % 30, area[lado], 30)
        h = h + 0.5 * (np.roll(h, 1) + np.roll(h, -1))
        g = np.radians(h.argmax() * 3 + 1.5)
        if g > np.pi / 4:
            g -= np.pi / 2
        x = pico(np.array([np.cos(g), np.sin(g), 0]), True)
        if nome in APOIO and nome != "fun_arco":  # peça solta: só gira, sem mexer no formato (o arco veio com as colunas tombadas)
            x -= cima * (x @ cima)
            x /= np.linalg.norm(x)
            y = np.cross(cima, x)
        else:
            y = pico(np.array([-np.sin(g), np.cos(g), 0]), True)
        A = np.stack([x, y, cima])
    print("PRUMO", nome, "tombo %.1f" % np.degrees(np.arccos(cima[2])), "giro %.1f" % np.degrees(np.arctan2(A[0, 1], A[0, 0])),
          "esquadro %.1f" % np.degrees(np.arccos(np.clip(A[0] @ A[1], -1, 1))))
    P = P @ A.T
    lo, hi = P.min(0), P.max(0)
    P = (P - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) / (hi - lo).max()
    o.data.vertices.foreach_set("co", P.astype("f4").ravel())
    o.data.update()


def achatar(o, piso=0.446, resto=0.2):
    """As pedras das quinas da laje quase somem no nível do piso: lajes vizinhas viram um chão só."""
    P = kit.coords(o)
    alto = P[:, 2] > piso
    P[alto, 2] = piso + (P[alto, 2] - piso) * resto
    o.data.vertices.foreach_set("co", P.astype("f4").ravel())
    o.data.update()


def donos(o, letra):
    """Índice da peça de cada triângulo. Vale a casa da grade onde fica o meio de cada pedaço ligado, e não os pedaços
    maiores: a ponte quebrada são dois."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    F = padrao.noite.faces(o)
    P = kit.coords(o)
    _, solda = np.unique(np.round(P, 4), axis=0, return_inverse=True)
    f = solda.ravel()[F]
    n = f.max() + 1
    _, lab = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n)), directed=False)
    lab = lab[f[:, 0]]
    c = P[F].mean(1)
    larg = 0 if np.ptp(P[:, 0]) > np.ptp(P[:, 1]) else 1
    lo, tam = P.min(0), np.ptp(P, axis=0)
    dono = np.zeros(len(F), int)
    if letra in TAMANHO:
        from scipy.spatial import cKDTree
        ids, cont = np.unique(lab, return_counts=True)
        ordem = np.argsort(-cont)
        for k in ordem[:6]:
            q = c[lab == ids[k]]
            print("PEDACO", letra, cont[k], "de", q.min(0).round(2), "a", q.max(0).round(2))
        arv = [cKDTree(c[lab == ids[k]][::7]) for k in ordem[:4]]
        for i in ids:
            dono[lab == i] = TAMANHO[letra][int(np.argmin([a.query(c[lab == i][::50])[0].min() for a in arv]))]
        return dono
    cima, baixo, cv = CORTE.get(letra, (0.5, 0.5, 0.5))
    for i in np.unique(lab):
        q = c[lab == i]
        m = ((q.min(0) + q.max(0)) / 2 - lo) / tam
        dono[lab == i] = 2 + (m[larg] > baixo) if m[2] < cv else int(m[larg] > cima)
        if len(q) > 3000:
            print("PEDACO", letra, len(q), "largura %.2f altura %.2f" % (m[larg], m[2]))
    return dono


if __name__ == "__main__":
    origem, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    for letra in quais or KITS:
        letra, _, so_uma = letra.partition(":")  # kit_b:fun_arco faz uma peça só
        o = kit.carregar(origem, letra)
        dono = donos(o, letra)
        for i, (nome, tris) in enumerate(KITS[letra]):
            if so_uma and nome != so_uma:
                continue
            kit.TRI[nome] = tris
            alta = kit.separar_uma(o, dono, i, nome)
            aprumar(alta, nome)
            if os.environ.get("SO_PRUMO"):
                bpy.data.objects.remove(alta)
                continue
            baixa = kit.reduzir(alta, nome)
            padrao.assar(alta, baixa)
            if nome == "fun_piso":
                achatar(baixa)
            kit.exportar(baixa, os.path.join(saida, nome + ".glb"))
            P = kit.coords(baixa)
            print("PRONTO", nome, len(baixa.data.polygons), "caixa", P.min(0).round(3), P.max(0).round(3))
            for x in (alta, baixa):
                bpy.data.objects.remove(x)
