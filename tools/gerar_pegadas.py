#!/usr/bin/env python3
"""Gera assets/efeitos/fx_pegadas.png: relevo das marcas no chão (scripts/rastros.gd, pegada.gdshader).
Uso: python3 tools/gerar_pegadas.py   (precisa de numpy e Pillow)
5 desenhos lado a lado (256 px cada), a ponta do pé para cima:
0 bota direita, 1 pata com garras, 2 pé de colosso, 3 furos das patas de caranguejo/aranha, 4 arrasto de lodo.
R = altura (170/255 = nível do chão, 0 = fundo, acima = beirada erguida), G/B = inclinação em x e y,
A = onde a marca existe."""
import os
import numpy as np
from PIL import Image

N = 256
S = 2                 # desenha no dobro e reduz
INCL = 16.0           # inclinação máxima guardada (altura por largura da célula)
M = N * S
ys, xs = np.mgrid[0:M, 0:M]
X = (xs + 0.5) / M * 2 - 1
Y = (ys + 0.5) / M * 2 - 1
rng = np.random.default_rng(7)


def ruido(n):
    g = rng.random((n + 1, n + 1))
    t = (np.arange(M) + 0.5) / M * n
    i = t.astype(int)
    f = t - i
    f = f * f * (3 - 2 * f)
    a = g[np.ix_(i, i)] * (1 - f) + g[np.ix_(i, i + 1)] * f
    b = g[np.ix_(i + 1, i)] * (1 - f) + g[np.ix_(i + 1, i + 1)] * f
    return a * (1 - f[:, None]) + b * f[:, None]


def fbm(n):
    return (ruido(n) + ruido(n * 2) * 0.5 + ruido(n * 4) * 0.25) / 1.75


def elipse(cx, cy, rx, ry, ang=0.0):
    c, s = np.cos(ang), np.sin(ang)
    x, y = X - cx, Y - cy
    x, y = x * c + y * s, -x * s + y * c
    k = np.sqrt((x / rx) ** 2 + (y / ry) ** 2)
    return (k - 1) * min(rx, ry)


def junta(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def cova(d, parede=0.1, borda=0.16, alto=0.4, tremor=0.05):
    """d < 0 dentro. Parede inclinada, beirada irregular de material empurrado."""
    d = d + (fbm(9) - 0.5) * tremor
    dentro = suave(0.0, -parede, d)
    h = -dentro
    fora = np.clip(d / borda, 0, 1)
    monte = np.where(d > 0, np.sin(np.pi * np.sqrt(fora)) * (1 - fora), 0)
    h = h + monte * alto * (0.35 + 1.1 * fbm(12))
    return h, dentro


def bota():
    d = junta(elipse(0.03, -0.28, 0.36, 0.46, 0.08), elipse(-0.02, 0.50, 0.28, 0.27), 0.22)
    d = junta(d, elipse(0.03, 0.2, 0.2, 0.3), 0.12)
    h, dentro = cova(d, 0.09, 0.2, 0.42)
    # calcanhar e bola do pé afundam mais que o arco; ranhuras da sola
    h += dentro * 0.4 * np.exp(-((Y - 0.18) / 0.16) ** 2)
    miolo = suave(-0.08, -0.14, d)
    sola = suave(0.1, 0.6, np.sin(Y * 34 + np.abs(X) * 6)) * miolo
    sola *= 1 - np.exp(-((Y - 0.18) / 0.1) ** 2)
    return h + sola * 0.17


def pata():
    d = elipse(0, 0.28, 0.36, 0.32)
    for x, y, a in [(-0.44, -0.12, -0.5), (-0.17, -0.36, -0.15), (0.17, -0.36, 0.15), (0.44, -0.12, 0.5)]:
        d = np.minimum(d, elipse(x, y, 0.13, 0.2, a))
        d = np.minimum(d, elipse(x * 1.32, y - 0.27, 0.045, 0.11, a))
    return cova(d, 0.08, 0.14, 0.35)[0]


def colosso():
    d = junta(elipse(0, 0.22, 0.44, 0.46), elipse(0, -0.2, 0.5, 0.3), 0.2)
    for x, y in [(-0.36, -0.42), (0.0, -0.52), (0.36, -0.42)]:
        d = junta(d, elipse(x, y, 0.17, 0.2, x * 0.7), 0.05)
    h, dentro = cova(d, 0.1, 0.24, 0.5, 0.1)
    h += dentro * (fbm(8) - 0.5) * 0.35
    # rachaduras que saem do pé
    ang = np.arctan2(Y, X) + (fbm(6) - 0.5) * 0.7
    raia = np.abs(np.sin(ang * 4.5 + 0.7))
    r = np.hypot(X, Y)
    racha = suave(0.10, 0.0, raia * r) * suave(0.02, 0.1, d) * suave(0.97, 0.7, r)
    return h - racha * 0.4


def furos():
    d = np.full_like(X, 9.0)
    for x, y, a in [(-0.45, -0.42, -0.35), (0.42, -0.08, 0.3), (-0.35, 0.5, -0.1)]:
        d = np.minimum(d, elipse(x, y, 0.13, 0.27, a))
    return cova(d, 0.13, 0.2, 0.5, 0.05)[0]


def arrasto():
    d = elipse(0, 0, 0.66, 0.72)
    h, dentro = cova(d, 0.3, 0.24, 0.35, 0.3)
    return h * 0.8 + dentro * 0.35 * (np.sin(X * 15 + fbm(5) * 7) * 0.5 + 0.2)


celulas = []
for f in (bota, pata, colosso, furos, arrasto):
    # tudo morre antes da borda da célula (os mipmaps não vazam para a vizinha)
    fim = suave(0.97, 0.8, np.maximum(np.abs(X), np.abs(Y)))
    h = np.clip(f() * fim, -1, 0.5)
    h = h.reshape(N, S, N, S).mean((1, 3))
    gy, gx = np.gradient(h, 1.0 / N)
    alfa = np.clip(np.maximum(-h * 5.0, h * 6.0), 0, 1)
    c = np.stack([(h + 1) / 1.5, 0.5 + gx / (2 * INCL), 0.5 + gy / (2 * INCL), alfa], -1)
    celulas.append((np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8))
saida = os.path.join(os.path.dirname(__file__), "..", "assets", "efeitos", "fx_pegadas.png")
Image.fromarray(np.concatenate(celulas, 1), "RGBA").save(saida)
print("ok", os.path.normpath(saida))
