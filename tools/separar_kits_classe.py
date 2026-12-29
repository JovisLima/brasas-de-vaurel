#!/usr/bin/env python3
"""Separa os dois kits das armas de classe (Tripo, exportados em OBJ com a textura de cor) nas peças do jogo:

- kit 1: arm_marreta_fornalha, arm_bastao_andarilho, arm_machado_gancho
- kit 2: arm_arco_caca, arm_cetro_sal, arm_maca_sino

  python3 tools/separar_kits_classe.py <kit1.obj> <cor1> <kit2.obj> <cor2> [pasta de saída]

Mesmo formato de tools/separar_kits_elementais.py (cabeça para +Y, fio ou flecha para +X, maior medida = 1, base em y = 0).
O arco veio com a corda e uma flecha grudadas: saem as duas, porque as de verdade são do arco_jogador.gd.
A Funda e a Harpa, as outras duas armas de classe, já existiam (arm_funda, arm_harpa_bardo).
Os originais ficam em arte-tripo/kits-armas-classe, na pasta do projeto.
"""
import os
import sys
import tempfile
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from pedras_leves import PASTA, Glb, compilar, passar
from separar_kit_tripo import ilhas, ler_obj
from separar_kits_elementais import AJUSTES, DE_COSTAS, DE_FRENTE, tapar

# peça -> (kit, z do meio dela no kit, matriz, triângulos, altura da mão em fração do comprimento)
PECAS = {
    "arm_marreta_fornalha": (0, 0.32, DE_FRENTE, 6500, 0.22),
    "arm_bastao_andarilho": (0, -0.02, DE_FRENTE, 6000, 0.30),
    "arm_machado_gancho": (0, -0.33, DE_FRENTE, 5500, 0.14),
    "arm_arco_caca": (1, 0.34, DE_COSTAS, 6500, 0.44),
    "arm_cetro_sal": (1, -0.02, DE_FRENTE, 6000, 0.14),
    "arm_maca_sino": (1, -0.35, DE_FRENTE, 6000, 0.14),
}
# a flecha do arco no kit: da ponta até o laço vermelho das penas (x, y, z)
FLECHA = np.array([[-0.0585, 0.4855, 0.188], [0.0506, 0.503, 0.4025]])


def sem_corda_nem_flecha(v, t):
    """Triângulos do arco sem a flecha (ela passa encostada no cabo) e sem a corda (o risco mais atrás em cada altura)."""
    m = v[t].mean(1)
    eixo = FLECHA[1] - FLECHA[0]
    k = np.clip((m - FLECHA[0]) @ eixo / (eixo @ eixo), 0, 1)
    tira = np.linalg.norm(m - (FLECHA[0] + k[:, None] * eixo), axis=1) < 0.0135
    tira |= (m[:, 2] > 0.392) & (m[:, 0] > 0.03) & (np.abs(m[:, 1] - 0.51) < 0.07)
    ys, cs = [], []
    for y in np.arange(0.13, 0.86, 0.02):
        q = m[(np.abs(m[:, 1] - y) < 0.006) & ~tira]
        if len(q) == 0:
            continue
        q = q[q[:, 2] < q[:, 2].min() + 0.011]
        if q[:, 2].max() < 0.25:
            ys.append(y)
            cs.append((q[:, [0, 2]].min(0) + q[:, [0, 2]].max(0)) / 2)
    cs = np.array(cs)
    fora = np.poly1d(np.polyfit(ys, cs[:, 0], 2))(m[:, 1]), np.interp(m[:, 1], ys, cs[:, 1])
    tira |= (np.hypot(m[:, 0] - fora[0], m[:, 2] - fora[1]) < 0.0085) & (m[:, 1] > 0.085) & (m[:, 1] < 0.89)
    return ~tira


def fazer(args):
    nome, v, vt, vn, t, cor, saida, nucleo = args
    _, _, giro, tris, mao = PECAS[nome]
    if nome == "arm_arco_caca":
        t = t[sem_corda_nem_flecha(v, t[:, :, 0])]
        parte = ilhas(v, t)
        ids, n = np.unique(parte, return_counts=True)
        t = t[parte == ids[n.argmax()]]
    q, ix = np.unique(t[:, :, 0], return_inverse=True)
    ix = ix.reshape(-1, 3)
    p, uv, n = v[q] @ giro.T, vt[t[:, :, 1]], vn[t[:, :, 2]] @ giro.T
    p, ix, uv, n, buracos = tapar(p, ix, uv, n)
    lo, hi = p.min(0), p.max(0)
    p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo).max()
    na_mao = p[np.abs(p[:, 1] - mao) < 0.02]
    c, jx = np.unique(np.hstack([ix.reshape(-1, 1), np.round(uv.reshape(-1, 2), 6), np.round(n.reshape(-1, 3), 3)]), axis=0, return_inverse=True)
    with tempfile.TemporaryDirectory() as tmp:
        r = passar(p[c[:, 0].astype(int)], c[:, 3:6], c[:, 1:3], jx.astype("<i4").reshape(-1, 3), cor, None, ["tris=%d" % tris] + AJUSTES, nucleo, tmp)
    g = Glb()
    g.malha(nome, nome, "", *r[:4], False)
    g.gravar(os.path.join(saida, nome + ".glb"))
    return "%s: %s, %d KB; caixa %s; cabo em x = %.3f, z = %.3f na altura da mão (x de %.3f a %.3f); %d buracos fechados" % (nome, r[4], os.path.getsize(os.path.join(saida, nome + ".glb")) // 1024,
        np.round(np.ptp(p, 0), 3), (na_mao[:, 0].min() + na_mao[:, 0].max()) / 2, (na_mao[:, 2].min() + na_mao[:, 2].max()) / 2, na_mao[:, 0].min(), na_mao[:, 0].max(), buracos)


def ler(par):
    v, vt, vn, f = ler_obj(par)
    vt[:, 1] = 1.0 - vt[:, 1]
    return v, vt, vn, f, ilhas(v, f)


def main():
    saida = sys.argv[5] if len(sys.argv) > 5 else PASTA
    with tempfile.TemporaryDirectory() as tmp, ProcessPoolExecutor(3) as pool:
        nucleo = compilar(tmp)
        kits = list(pool.map(ler, [sys.argv[1], sys.argv[3]]))
        cores = [Image.open(sys.argv[i]).convert("RGB") for i in (2, 4)]
        tarefas = []
        for nome, (kit, z, *_) in PECAS.items():
            v, vt, vn, f, parte = kits[kit]
            meios = {k: v[f[parte == k][:, :, 0]].reshape(-1, 3) for k in np.unique(parte)}
            k = min(meios, key=lambda q: abs((meios[q][:, 2].min() + meios[q][:, 2].max()) / 2 - z))
            tarefas.append((nome, v, vt, vn, f[parte == k], cores[kit], saida, nucleo))
        for linha in pool.map(fazer, tarefas):
            print(linha)


if __name__ == "__main__":
    main()
