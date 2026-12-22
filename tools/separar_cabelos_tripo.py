#!/usr/bin/env python3
"""Separa o kit de cabelos compridos do Tripo (OBJ, seis cabeças de manequim com cabelo) em um GLB por cabelo,
sem o manequim, no formato de tools/separar_kit_tripo.py.

  python3 tools/separar_cabelos_tripo.py <pasta do OBJ>          # compridos (kit "d"): cabelo_07b a cabelo_12b
  python3 tools/separar_cabelos_tripo.py <pasta do OBJ> curtos   # curtos e trança (kit "e"): cabelo_NNc

O manequim tem cor de pele e o cabelo é cinza, mas a sombra pintada mistura os dois. Por isso o corte sai de um
passeio aleatório pela malha: partes que com certeza são rosto/pescoço ou cabelo (pela posição na cabeça) espalham
o rótulo para os vizinhos, e a troca de cor ou uma dobra para dentro (a beira do cabelo) segura a passagem. O
triângulo da beira é cortado ao meio, então a borda sai lisa. No fim mostra "kit" e "dz" para
visual_jogador.CABELOS. Só usa numpy e Pillow.
"""
import glob
import os
import sys

import numpy as np
from PIL import Image

from separar_kit_tripo import gravar, ilhas, ler_obj

# nome: (centro z e y da peça no kit, graus que levam o rosto para +X)
PECAS = {"cabelo_07b": (0.35, 0.68, 0), "cabelo_08b": (-0.03, 0.73, 32), "cabelo_09b": (-0.35, 0.73, 0),
         "cabelo_10b": (0.34, 0.2, 180), "cabelo_11b": (0.0, 0.2, 0), "cabelo_12b": (-0.35, 0.2, -4)}
# Kit "e": cabeça no mesmo tamanho em todas e cor bem separada (cinza no cabelo, pêssego na pele).
CURTOS = {"cabelo_02c": (0.35, 0.76, 0), "cabelo_03c": (0.0, 0.76, 0), "cabelo_04c": (-0.34, 0.76, 0),
          "cabelo_05c": (0.35, 0.25, 0), "cabelo_06c": (0.0, 0.25, 0), "cabelo_10c": (-0.35, 0.25, 0)}
CURTOS_NARIZ = 0.150  # do nariz ao meio do crânio
CURTOS_OLHO = 0.262  # do pé do pescoço aos olhos
PRESOS = ("cabelo_08b", "cabelo_09b", "cabelo_10b", "cabelo_11b")  # orelha e nuca à mostra
# Medidas do manequim a partir do meio da tampa do pescoço (unidades do kit): meio do crânio e altura dos olhos.
CRANIO_X = 0.03
OLHO_Y = 0.175


def cor_dos_triangulos(img, uv):
    b = np.array([(i / 6, j / 6, 1 - (i + j) / 6) for i in range(7) for j in range(7 - i)])
    p = np.einsum("kb,fbd->fkd", b, uv)
    h, w = img.shape[:2]
    y = np.clip(((1 - p[..., 1]) * h).astype(int), 0, h - 1)
    x = np.clip((p[..., 0] * w).astype(int), 0, w - 1)
    return img[y, x].mean(1)


def sementes(nome, q, nn, sat, cor):
    """(pele, cabelo): triângulos de rótulo certo. `q` = centro a partir da tampa do pescoço, rosto em +X."""
    x, y, z = q.T
    lado = abs(z)
    r = np.hypot(x - 0.023, z)
    tranca = nome == "cabelo_10b"
    solto = nome in ("cabelo_07b", "cabelo_12b")
    rosto = (y > 0.085) & (y < (0.12 if tranca else 0.19)) & (nn[:, 0] > 0.3) & (x > 0.05)
    rosto &= lado < (0.028 if nome == "cabelo_07b" else 0.05)
    orelha = (sat > 0.3) & (cor[:, 0] > 110) & (lado > 0.07) & (y > 0.12) & (y < 0.19) & (x > -0.03) & (x < 0.06)
    pescoco = (y < 0.07) & (np.hypot(x, z) < 0.07) & (abs(nn[:, 1]) < 0.6)
    cab = (y > 0.28) | ((r > 0.14) & (y < 0.2) & ~((x > 0.05) & (lado < 0.07)))
    cab |= ((x < -0.09) & (y > 0.14)) | ((y < 0.12) & ((lado > 0.082) | (x < -0.082)))
    if nome in PRESOS:
        cab |= (x < -0.03) & (y > 0.18) & (r > 0.07)
    if nome in ("cabelo_10b", "cabelo_11b"):
        cab |= (x < 0.02) & (y > 0.205) & (r > 0.07)
    if nome == "cabelo_07b":  # a mecha da franja, na frente da testa
        cab |= (y > 0.165) & (y < 0.22) & (z < -0.04) & (z > -0.055) & (x > 0.09)
    pele = rosto & ~cab
    if nome in PRESOS:
        pele |= orelha & ~cab
    if not solto:
        pele |= pescoco
    return pele, cab & ~pele


def sementes_curtos(q, sat, cor):
    """O mesmo para o kit "e", pela cor; `q` = centro a partir do meio do crânio e do pé do pescoço."""
    x, y, z = q.T
    rosto = (y > 0.1) & (y < 0.24) & (x > 0.07) & (abs(z) < 0.05) & (sat > 0.2)
    pele = rosto | (sat > 0.36) | ((y < 0.05) & (sat > 0.2))
    return pele, (sat < 0.14) & ~pele


def passeio(p, nn, cor, inv, pele, cab, voltas=3000):
    """Chance (0 a 1) de cada triângulo ser manequim."""
    n = len(p)
    cen = p.mean(1)
    e = np.concatenate([np.sort(inv[:, [i, (i + 1) % 3]], 1) for i in range(3)])
    dono = np.tile(np.arange(n), 3)
    chave = e[:, 0].astype(np.int64) * 10 ** 7 + e[:, 1]
    o = np.argsort(chave, kind="stable")
    m = chave[o][1:] == chave[o][:-1]
    i, j = dono[o][:-1][m], dono[o][1:][m]
    croma = cor / np.maximum(cor.sum(1, keepdims=True), 1)
    luz = np.log(np.maximum(cor.mean(1), 8))
    dv = cen[j] - cen[i]
    dobra = np.clip((nn[i] * dv).sum(1) - (nn[j] * dv).sum(1), 0, None) / np.maximum(np.linalg.norm(dv, axis=1), 1e-6)
    w = np.exp(-(np.linalg.norm(croma[i] - croma[j], axis=1) / 0.012) ** 2 - ((luz[i] - luz[j]) / 0.12) ** 2
               - dobra * 3 - (1 - (nn[i] * nn[j]).sum(1)) * 2) + 1e-4
    x = np.where(pele, 1.0, np.where(cab, 0.0, 0.5))
    soma = np.maximum(np.bincount(i, w, n) + np.bincount(j, w, n), 1e-9)
    for _ in range(voltas):
        y = (np.bincount(i, w * x[j], n) + np.bincount(j, w * x[i], n)) / soma
        x = np.where(pele | cab, x, y)
    return x


def cortar(cantos, c):
    """Fica com a parte de cada triângulo onde `c` (por canto) < 0; `cantos` = (n, 3, atributos)."""
    dentro = c < 0
    n = dentro.sum(1)
    sai = [cantos[n == 3]]
    for quantos in (1, 2):
        s = n == quantos
        a, d, k = cantos[s], c[s], dentro[s]
        # gira para o canto sozinho ficar em primeiro
        so = np.argmax(k if quantos == 1 else ~k, 1)
        ix = (so[:, None] + np.arange(3)) % 3
        a, d = np.take_along_axis(a, ix[:, :, None], 1), np.take_along_axis(d, ix, 1)
        corte = [a[:, 0] + (a[:, i] - a[:, 0]) * (d[:, 0] / (d[:, 0] - d[:, i]))[:, None] for i in (1, 2)]
        if quantos == 1:
            sai.append(np.stack([a[:, 0], corte[0], corte[1]], 1))
        else:
            sai += [np.stack([corte[0], a[:, 1], a[:, 2]], 1), np.stack([corte[0], a[:, 2], corte[1]], 1)]
    return np.concatenate(sai)


def main():
    pasta = sys.argv[1]
    curtos = "curtos" in sys.argv[2:]
    v, vt, vn, f = ler_obj(glob.glob(os.path.join(pasta, "*.obj"))[0])
    img = Image.open(glob.glob(os.path.join(pasta, "*basecolor*"))[0]).convert("RGB")
    lab = ilhas(v, f)
    ks, n = np.unique(lab, return_counts=True)
    centro = {}
    for k in ks[n > 1000]:
        p = v[f[lab == k][:, :, 0].ravel()]
        centro[k] = (p.min(0) + p.max(0)) / 2
    todos = np.unique(np.round(v, 5), axis=0, return_inverse=True)[1].ravel()
    # a pele do manequim que vaza na textura da beira e a sombra marrom viram cinza: a cor vem do jogo
    px = np.asarray(img, np.float32)
    cinza = px.mean(2, keepdims=True)
    limpa = Image.fromarray(np.clip(cinza * [1.03, 1.0, 0.95], 0, 255).astype(np.uint8)).resize((1024, 1024), Image.LANCZOS)
    for nome, (z, y, graus) in (CURTOS if curtos else PECAS).items():
        k = min(centro, key=lambda q: (centro[q][2] - z) ** 2 + (centro[q][1] - y) ** 2)
        t = f[lab == k]
        a = np.radians(graus)
        giro = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
        p, no = v[t[:, :, 0]] @ giro.T, vn[t[:, :, 2]] @ giro.T
        nn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        area = np.linalg.norm(nn, axis=1)
        nn /= area[:, None] + 1e-12
        cen = p.mean(1)
        # tampa do pescoço: o plano virado para baixo com mais área
        baixo = nn[:, 1] < -0.9
        h = np.round(cen[:, 1] / 0.01)
        y0 = max(np.unique(h[baixo]), key=lambda q: area[baixo & (h == q)].sum()) * 0.01
        tampa = baixo & (abs(cen[:, 1] - y0) < 0.012)
        base = (cen[tampa] * area[tampa, None]).sum(0) / area[tampa].sum()
        p -= base
        cor = cor_dos_triangulos(px, vt[t[:, :, 1]])
        sat = (cor[:, 0] - cor[:, 2]) / np.maximum(cor[:, 0], 1)
        cranio, olho = CRANIO_X, OLHO_Y
        if curtos:
            pe = cen[:, 1].min()
            nariz = cen[(sat > 0.3) & (abs(cen[:, 1] - pe - 0.2) < 0.03), 0].max()
            nova = np.array([nariz - CURTOS_NARIZ, pe, base[2]])
            p += base - nova
            base = nova
            cranio, olho = 0.0, CURTOS_OLHO
            pele, cab = sementes_curtos(cen - base, sat, cor)
        else:
            pele, cab = sementes(nome, cen - base, nn, sat, cor)
        inv = todos[t[:, :, 0]]
        x = passeio(p, nn, cor, inv, pele | tampa, cab & ~tampa)
        # por vértice, alisado na beira, e o corte passa no meio do triângulo
        for _ in range(4):
            peso = np.maximum(np.bincount(inv.ravel(), np.repeat(area, 3)), 1e-12)
            pv = np.bincount(inv.ravel(), np.repeat(x * area, 3)) / peso
            x = pv[inv].mean(1)
        cantos = cortar(np.concatenate([p, no, vt[t[:, :, 1]]], 2), pv[inv] - 0.5)
        if nome == "cabelo_10b":
            # a trança veio com o cabelo até as sobrancelhas: sobe a beira da frente até a linha da testa
            q = cantos[:, :, :3]
            frente = np.clip((q[..., 0] + 0.02) / 0.1, 0, 1)
            frente = frente * frente * (3 - 2 * frente)
            alvo = np.where(q[..., 1] < 0.30, 0.30 - (0.30 - q[..., 1]) * 0.55, q[..., 1])
            q[..., 1] += (alvo - q[..., 1]) * frente
        u, ix = np.unique(np.round(cantos.reshape(-1, 8), 5), axis=0, return_inverse=True)
        fi = ix.reshape(-1, 3)
        fi = np.repeat(fi[:, :, None], 3, 2)
        li = ilhas(u[:, :3], fi)
        ls, ln = np.unique(li, return_counts=True)
        fi = fi[np.isin(li, ls[ln > 60])]
        m, _, _ = gravar(nome, u[:, :3], u[:, 6:8], u[:, 3:6], fi, limpa)
        w = u[fi[:, :, 0].ravel(), :3]
        lo, hi = w.min(0), w.max(0)
        print(f'{nome}: {len(t)} -> {len(fi)} triângulos; "kit": {m:.3f}, "olho": {(olho - lo[1]) / (hi[1] - lo[1]):.3f}, '
              f'"dz": {(lo[0] + hi[0]) / 2 - cranio:.3f}, z {(lo[2] + hi[2]) / 2:+.3f}')


if __name__ == "__main__":
    main()
