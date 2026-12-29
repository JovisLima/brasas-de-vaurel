#!/usr/bin/env python3
"""As armas do Arsenal Sombrio que o Tripo fez inteiras, uma por arquivo (a manopla, a maça...): viram
assets/modelos/tripo/arm_sombrio_<nome>.glb, e o mapa do que acende. As de kit: tools/forjar_arsenal.py.

Uso: python3 tools/arsenal_do_tripo.py <arquivo .zip com o .obj> <nome> [giro=<graus em volta do prumo>] [vira] [apruma] [ver=<foto.png>]
  vira: de cabeça para baixo (a manopla chega com os dedos para o chão)
  apruma: endireita pelo cabo a arma que chega tombada
Pedaços soltos no ar, longe da arma (sobras do fundo da imagem), saem sozinhos.
O arquivo de saída tem altura 1, a base em y = 0 e o meio em x = z = 0; o tamanho na mão está em Visuais.FORMAS.
"""
import os
import sys
import tempfile
import zipfile

import numpy as np
from PIL import Image

import forjar_arsenal as F
from forjar_arsenal import AJUSTES, PASTA, Glb, Malha, acender, compilar, ler_obj, passar

TRIS = {"punhos": 6500, "maca": 6000, "martelo": 6500, "harpa": 7000, "arco_caca": 6500, "arco_sentinela": 6500,
        "adaga": 4500, "machado": 5500, "machado_duplo": 6000, "foice": 6500, "ancora": 6500, "escudo": 5500, "tenaz": 6000}


def sem_sobras(m, longe=0.03):
    """Só a arma: tira os pedaços que não chegam perto do maior deles nem do que já se juntou a ele."""
    _, w = np.unique(np.round(m.p, 4), axis=0, return_inverse=True)
    t = w.reshape(-1)[m.ix]
    g = np.arange(w.max() + 1)
    while True:  # o menor número de cada pedaço
        n = g.copy()
        for a, b in ((0, 1), (1, 2), (2, 0)):
            np.minimum.at(n, t[:, a], g[t[:, b]])
            np.minimum.at(n, t[:, b], g[t[:, a]])
        n = n[n]
        if (n == g).all():
            break
        g = n
    de = g[t[:, 0]]
    ids, q = np.unique(de, return_counts=True)
    pontos = {i: m.p[np.unique(m.ix[de == i])] for i in ids}
    fica, falta = [ids[np.argmax(q)]], set(ids) - {ids[np.argmax(q)]}
    perto = True
    while perto and falta:
        perto = [i for i in falta if min(np.sqrt(((pontos[i][:, None] - np.concatenate([pontos[j] for j in fica])[None, k:k + 800]) ** 2).sum(2)).min()
                                         for k in range(0, sum(len(pontos[j]) for j in fica), 800)) < longe]
        fica += perto
        falta -= set(perto)
    if falta:
        print("   sobras do fundo tiradas: %d pedaços, %d triângulos" % (len(falta), sum(q[list(ids).index(i)] for i in falta)))
    v = np.isin(de, fica)
    return Malha(m.p, m.ix[v], m.uv[v], m.n[v])


def aprumar(m, de=0.12, ate=0.50):
    """Gira a malha para o cabo (entre estas alturas, de 0 a 1) ficar no prumo."""
    P = m.p[np.unique(m.ix)]
    y = (P[:, 1] - P[:, 1].min()) / np.ptp(P[:, 1])
    k = np.linspace(de, ate, 13)
    f = np.array([(P[v].min(0) + P[v].max(0)) / 2 for v in ((y >= a) & (y < b) for a, b in zip(k, k[1:])) if v.sum() > 6])
    ax, az = np.polyfit(f[:, 1], f[:, 0], 1)[0], np.polyfit(f[:, 1], f[:, 2], 1)[0]
    print("   aprumada: %.1f e %.1f graus" % (np.degrees(np.arctan(ax)), np.degrees(np.arctan(az))))
    return m.gira(np.degrees(np.arctan(ax)), "z").gira(-np.degrees(np.arctan(az)), "x")


def calcar(m):
    """A manopla no jeito da luva do jogo: polegar em +X, mão e punho na mesma linha, cano mais curto (chegava ao cotovelo) e a
    palma no eixo. A altura 1 é a da peça já encurtada."""
    m = m.espelha().gira(-13.0, "x")
    p = m.p.copy()
    baixo = p[:, 1] < 0.55
    p[baixo, 1] = 0.55 - (0.55 - p[baixo, 1]) * 0.62
    p[:, 1] -= p[:, 1].min()
    p /= p[:, 1].max()
    m = Malha(p, m.ix, m.uv)
    v = p[(p[:, 1] > 0.50) & (p[:, 1] < 0.66)]
    print("   palma: %s a %s" % (v.min(0).round(3), v.max(0).round(3)))
    c = (v.min(0) + v.max(0)) / 2
    return m.move(-c[0], 0.0, -c[2])


def encordoar(m, folha):
    """O Tripo deixa as cordas da harpa pela metade: tira os tocos e estica seis, de cravelha a cravelha. Sai virada como a do jogo."""
    vao = [(-0.058, 0.215), (0.082, 0.215), (0.150, 0.50), (0.185, 0.70), (0.150, 0.775), (-0.110, 0.775), (-0.150, 0.70), (-0.110, 0.45)]
    c = m.p[m.ix]
    fora = (np.abs(c[:, :, 2]) > 0.012).any(1)  # a parede de dentro da moldura fica
    for k in range(3):
        fora |= F.dentro_de(vao, c[:, k, 0], c[:, k, 1]) < 0
    m = Malha(m.p, m.ix[fora], m.uv[fora], m.n[fora])
    # o ponto mais roxo e claro da pintura
    f = folha.astype(float)
    roxo = np.minimum(f[..., 0], f[..., 2]) - f[..., 1]
    y, x = np.unravel_index(np.argmax(roxo + 0.4 * f[..., 2]), roxo.shape)
    uv = np.array([(x + 0.5) / f.shape[1], (y + 0.5) / f.shape[0]])
    for a, b in zip(np.linspace(-0.088, 0.115, 6), np.linspace(-0.045, 0.080, 6)):
        r = F.cano([(b, 0.165, 0.0), ((a + b) / 2, 0.50, 0.0), (a, 0.825, 0.0)], 0.0042, F.CRISTAL, 5, 1.0)
        r.uv[:] = uv
        m = m + r
    return m.gira(np.degrees(0.639), "y")


def main():
    arq, nome = sys.argv[1:3]
    op = dict(a.split("=", 1) if "=" in a else (a, "1") for a in sys.argv[3:])
    with tempfile.TemporaryDirectory() as tmp:
        zipfile.ZipFile(arq).extractall(tmp)
        dentro = [os.path.join(d, f) for d, _, fs in os.walk(tmp) for f in fs]
        v, vt, vn, f = ler_obj(next(a for a in dentro if a.endswith(".obj")))
        cor = Image.open(next(a for a in sorted(dentro) if a.lower().endswith((".jpg", ".jpeg", ".png")) and "normal" not in a.lower())).convert("RGB")
        vt[:, 1] = 1.0 - vt[:, 1]
        g = np.radians(float(op.get("giro", 0)))
        R = np.array([[np.cos(g), 0, np.sin(g)], [0, 1, 0], [-np.sin(g), 0, np.cos(g)]], np.float32)
        if "vira" in op:
            R = np.diag([-1.0, -1.0, 1.0]).astype(np.float32) @ R
        m = Malha(v @ R.T, f[:, :, 0], vt[f[:, :, 1]] % 1.0, vn[f[:, :, 2]] @ R.T)
        m = sem_sobras(m)
        if "apruma" in op:
            m = aprumar(m)
        usados = m.p[np.unique(m.ix)]
        lo, hi = usados.min(0), usados.max(0)
        m = Malha((m.p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo)[1], m.ix, m.uv, m.n)
        if nome == "harpa":
            m = encordoar(m, np.asarray(cor))
        if nome == "punhos":
            m = calcar(m)
        print("%s: %d triângulos, caixa %s" % (nome, len(m.ix), np.round((hi - lo) / (hi - lo)[1], 3)), flush=True)
        P = m.p[np.unique(m.ix)]
        c = P[(P[:, 1] > 0.12) & (P[:, 1] < 0.5)]
        print("   cabo em x = %.3f, z = %.3f" % tuple((c.min(0) + c.max(0))[[0, 2]] / 2))
        if "ver" in op:
            Image.fromarray(F.previa(m, np.asarray(cor), 600, ((0, 0), (90, 0), (180, 0), (35, 25)))).save(op["ver"])
            return
        c, jx = np.unique(np.hstack([m.ix.reshape(-1, 1), np.round(m.uv.reshape(-1, 2), 6), np.round(m.n.reshape(-1, 3), 3)]), axis=0, return_inverse=True)
        r = passar(m.p[c[:, 0].astype(int)], c[:, 3:6], c[:, 1:3], jx.astype("<i4").reshape(-1, 3), cor, None, ["tris=%d" % TRIS.get(nome, 6500)] + AJUSTES, compilar(tmp), tmp)
        s = Glb()
        s.malha("arm_sombrio_" + nome, "arm_sombrio_" + nome, "", *r[:4], False)
        saida = os.path.join(PASTA, "arm_sombrio_%s.glb" % nome)
        s.gravar(saida)
        acender(saida, nome)
        print("   %s, %d KB" % (r[4], os.path.getsize(saida) // 1024), flush=True)


if __name__ == "__main__":
    main()
