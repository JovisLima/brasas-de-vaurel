#!/usr/bin/env python3
"""Separa os dois kits das armas elementais (Tripo, exportados em OBJ com a textura de cor) nas peças do jogo:

- kit 1: arm_montante_caldeira, arm_foice_nevoa, arm_ancora_mare
- kit 2: arm_arco_sentinela, arm_punhos_rocha, arm_presas_eco

  python3 tools/separar_kits_elementais.py <kit1.obj> <cor1> <kit2.obj> <cor2> [pasta de saída]

Cada peça sai em pé, no formato das outras armas (cabeça para +Y, fio ou flecha para +X, chata em Z, maior medida = 1, base
em y = 0, caixa centrada) e com uma textura só dela. Consertos do que o Tripo entendeu do jeito dele:
- o cabo do montante veio curto para duas mãos (estica);
- a âncora veio com os braços embaixo (vira de ponta-cabeça) e com a travessa larga demais para as mãos (encolhe);
- o arco veio com a corda e as flechas grudadas: saem todas, porque a corda de verdade é a do arco_jogador.gd;
- as manoplas vieram coladas pelo punho: fica a de baixo, espelhada para ser a da esquerda (o jogo espelha a outra).
Quem reduz e passa a pintura para a folha nova é o núcleo de tools/pedras_leves.py. Precisa de g++, numpy e Pillow.
Os originais ficam em arte-tripo/kits-armas-elementais, na pasta do projeto.
"""
import os
import sys
import tempfile

import numpy as np
from PIL import Image

from pedras_leves import PASTA, Glb, compilar, passar
from separar_kit_tripo import ilhas, ler_obj

# a pintura já traz as quinas claras e as frestas escuras
AJUSTES = ["borda=0", "fresta=0", "oclusao=0", "fundo=1"]
# lado +X do arquivo de cada peça visto do kit: (x novo, y novo, z novo) = linhas da matriz
DE_FRENTE = np.array([[0, 0, -1], [0, 1, 0], [1, 0, 0]], np.float32)
DE_COSTAS = np.array([[0, 0, 1], [0, 1, 0], [-1, 0, 0]], np.float32)
DE_PONTA_CABECA = np.diag([-1, -1, 1]).astype(np.float32)


def virar(graus):
    a = np.radians(graus)
    return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]], np.float32)


def tapar(p, f, uv_f, n_f, maior=np.inf):
    """Fecha os buracos que ficaram onde se cortou: um leque da borda até o meio, com a cor da borda. Os de área acima de
    `maior` ficam abertos."""
    inv, prim = {}, np.empty(len(p), int)
    for i, c in enumerate(map(tuple, np.round(p, 5))):
        prim[i] = inv.setdefault(c, i)
    t = prim[f]
    lados = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]])
    dono = np.concatenate([np.arange(len(f))] * 3)
    canto = np.repeat([0, 1, 2], len(f))
    ha = set(map(tuple, lados))
    solta = np.array([(b, a) not in ha for a, b in lados])
    segue = {a: (b, dono[i], canto[i]) for i, (a, b) in zip(np.where(solta)[0], lados[solta])}
    novos_p, novos_f, novos_uv, novos_n = [], [], [], []
    feitos = 0
    while segue:
        comeco = next(iter(segue))
        volta, a = [], comeco
        while a in segue:
            b, d, c = segue.pop(a)
            volta.append((a, b, uv_f[d, c]))
            a = b
        if a != comeco or len(volta) < 3:
            continue
        meio = np.mean([p[x[0]] for x in volta], 0)
        if sum(np.linalg.norm(np.cross(p[b] - meio, p[a] - meio)) for a, b, _ in volta) / 2 > maior:
            continue
        k = len(p) + len(novos_p)
        novos_p.append(meio)
        n = sum(np.cross(p[b] - meio, p[a] - meio) for a, b, _ in volta)
        n = n / max(np.linalg.norm(n), 1e-9)
        for a, b, u in volta:
            novos_f.append((b, a, k))
            novos_uv.append((u, u, u))
            novos_n.append((n, n, n))
        feitos += 1
    if feitos:
        p = np.vstack([p, np.array(novos_p, np.float32)])
        f = np.vstack([f, np.array(novos_f)])
        uv_f = np.concatenate([uv_f, np.array(novos_uv, np.float32)])
        n_f = np.concatenate([n_f, np.array(novos_n, np.float32)])
    return p, f, uv_f, n_f, feitos


def sem(p, f, tira):
    """Triângulos que sobram depois de tirar os que têm o meio dentro de `tira(x, y, z)`."""
    m = p[f].mean(1)
    return ~tira(m[:, 0], m[:, 1], m[:, 2])


def arco(p, f, tom):
    """O que fica do arco: sem as duas flechas (uma de cada lado do cabo, abrindo para trás) e sem a corda. `tom` =
    vermelho menos azul de cada triângulo: a haste da flecha é de madeira, o resto é gelo."""
    def tira(x, y, z):
        fora = np.interp(x, [0.18, 0.24, 0.28, 0.33, 0.39], [0.04, 0.031, 0.024, 0.021, 0.016]) - 0.004
        flecha = (np.abs(y - 0.4748) < 0.0125) & (x < 0.392) & ((x > 0.298) | (np.abs(z - 0.033) > fora) | (x < 0.2215))
        resto = (np.abs(y - 0.4748) < 0.016) & (x > 0.3) & (tom > 8)
        na_corda = np.interp(y, [0.14, 0.2, 0.36, 0.55, 0.7, 0.8, 0.86], [0.308, 0.305, 0.302, 0.3, 0.2995, 0.297, 0.2945])
        corda = (np.hypot(x - na_corda, z - 0.0337) < 0.0055) & (y > 0.13) & (y < 0.872)
        return flecha | resto | corda | ((x < 0.2215) & (np.abs(y - 0.4748) < 0.022))
    return sem(p, f, tira)


# peça -> (kit, z do meio dela no kit, matriz, triângulos, altura da mão em fração do comprimento)
PECAS = {
    "arm_montante_caldeira": (0, 0.35, DE_FRENTE, 6500, 0.19),
    "arm_foice_nevoa": (0, -0.07, DE_FRENTE, 6000, 0.30),
    "arm_ancora_mare": (0, -0.33, DE_PONTA_CABECA @ DE_FRENTE, 7500, 0.40),
    "arm_arco_sentinela": (1, 0.32, DE_COSTAS, 7000, 0.44),
    "arm_punhos_rocha": (1, -0.05, np.diag([-1, 1, 1]).astype(np.float32) @ DE_PONTA_CABECA @ DE_FRENTE, 5000, 0.5),
    "arm_presas_eco": (1, -0.38, virar(20.0) @ DE_FRENTE, 4500, 0.12),
}


def main():
    kits = []
    for i in (1, 3):
        v, vt, vn, f = ler_obj(sys.argv[i])
        vt[:, 1] = 1.0 - vt[:, 1]
        kits.append((v, vt, vn, f, ilhas(v, f), Image.open(sys.argv[i + 1]).convert("RGB")))
    saida = sys.argv[5] if len(sys.argv) > 5 else PASTA
    with tempfile.TemporaryDirectory() as tmp:
        nucleo = compilar(tmp)
        for nome, (kit, z, giro, tris, mao) in PECAS.items():
            v, vt, vn, f, parte, cor = kits[kit]
            meios = {k: v[f[parte == k][:, :, 0]].reshape(-1, 3) for k in np.unique(parte)}
            k = min(meios, key=lambda q: abs((meios[q][:, 2].min() + meios[q][:, 2].max()) / 2 - z))
            t = f[parte == k]
            q, ix = np.unique(t[:, :, 0], return_inverse=True)
            ix = ix.reshape(-1, 3)
            p, uv, n = v[q] @ giro.T, vt[t[:, :, 1]], vn[t[:, :, 2]] @ giro.T
            if np.linalg.det(giro) < 0:
                ix, uv, n = ix[:, ::-1], uv[:, ::-1], n[:, ::-1]
            fica = np.ones(len(ix), bool)
            if nome == "arm_arco_sentinela":
                c = np.asarray(cor)[(uv.mean(1)[:, 1] * cor.size[1]).astype(int) % cor.size[1], (uv.mean(1)[:, 0] * cor.size[0]).astype(int) % cor.size[0]].astype(int)
                fica = arco(p, ix, c[:, 0] - c[:, 2])
            elif nome == "arm_punhos_rocha":
                fica = sem(p, ix, lambda x, y, z: y < -0.405)  # do meio da faixa vermelha do punho para a mão
            elif nome == "arm_montante_caldeira":
                # o cabo de couro cabia uma mão só: estica entre o pomo e a guarda, e a lâmina sobe junto
                a = (p[:, 1] - p[:, 1].min()) / np.ptp(p[:, 1])
                p[:, 1] += np.clip(a - 0.06, 0, 0.1) * 0.95 * np.ptp(p[:, 1])
            elif nome == "arm_ancora_mare":
                # a travessa fica a um quinto do anel: encolhe no comprimento, sem mexer no cabo
                a = (p[:, 1] - p[:, 1].min()) / np.ptp(p[:, 1])
                peso = np.clip(1.0 - np.abs(a - 0.2) / 0.09, 0, 1)
                eixo = np.median(p[(a > 0.4) & (a < 0.6)][:, 0])
                p[:, 0] = eixo + (p[:, 0] - eixo) * (1.0 - 0.36 * np.minimum(1.0, peso * 2.0))
            p, ix, uv, n, buracos = tapar(p, ix[fica], uv[fica], n[fica])
            usa, ix = np.unique(ix, return_inverse=True)
            p, ix = p[usa], ix.reshape(-1, 3)
            lo, hi = p.min(0), p.max(0)
            p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo).max()
            na_mao = p[np.abs(p[:, 1] - mao) < 0.02]
            if nome == "arm_arco_sentinela":
                na_mao = na_mao[na_mao[:, 0] < na_mao[:, 0].min() + 0.09]
            c, jx = np.unique(np.hstack([ix.reshape(-1, 1), np.round(uv.reshape(-1, 2), 6), np.round(n.reshape(-1, 3), 3)]), axis=0, return_inverse=True)
            r = passar(p[c[:, 0].astype(int)], c[:, 3:6], c[:, 1:3], jx.astype("<i4").reshape(-1, 3), cor, None, ["tris=%d" % tris] + AJUSTES, nucleo, tmp)
            g = Glb()
            g.malha(nome, nome, "", *r[:4], False)
            g.gravar(os.path.join(saida, nome + ".glb"))
            print("%s: %s, %d KB; caixa %s; cabo em x = %.3f na altura da mão; %d buracos fechados" % (nome, r[4], os.path.getsize(os.path.join(saida, nome + ".glb")) // 1024,
                np.round(np.ptp(p, 0), 3), (na_mao[:, 0].min() + na_mao[:, 0].max()) / 2, buracos))


if __name__ == "__main__":
    main()
