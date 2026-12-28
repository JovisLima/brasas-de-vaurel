#!/usr/bin/env python3
"""Pinturas do rosto do personagem: cicatrizes e sardas (marca_NN), pinturas de guerra (rosto_NN), e as texturas dos
bigodes e adornos (fios, grao). Uso: python3 tools/pintar_rosto.py <pasta> [ids...]; depois tests/assar_adornos.tscn.

A pintura é a mesma nos dois corpos: o UV do rosto (assar_adornos._rosto) põe os olhos em u = 0,5 -/+ 0,15 e v = 0,5, a
base do nariz em v = 0,7, a boca em 0,785 e o queixo em 0,985. Um pixel (1024x1024) tem uns 0,32 mm nos dois eixos.
marca: a cor é relativa à pele (0,8 = igual a ela); rosto: branco com transparência (a cor vem da tinta escolhida).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

T = 1024
S = 2  # desenha no dobro e reduz
FAZ = {}
Y, X = np.mgrid[0:T, 0:T] / float(T)
X = X + 0.5 / T
Y = Y + 0.5 / T


def desenho(id_):
    def f(func):
        FAZ[id_] = func
        return func
    return f


def ruido(semente, celulas, oitavas=4, ex=1.0, ey=1.0):
    """Ruído macio de 0 a 1 (soma de grades aleatórias ampliadas)."""
    rng = np.random.default_rng(semente)
    r = np.zeros((T, T))
    peso = 0
    for o in range(oitavas):
        n = int(celulas * 2 ** o)
        g = Image.fromarray((rng.random((max(2, int(n * ey)), max(2, int(n * ex)))) * 255).astype(np.uint8))
        r += np.asarray(g.resize((T, T), Image.BICUBIC), float) / 255 / 2 ** o
        peso += 1 / 2 ** o
    r /= peso
    return np.clip((r - r.min()) / (r.max() - r.min()), 0, 1)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def linha(pontos, largura, borra=0.0015):
    """Traço por `pontos` (u, v) com `largura` (uma medida ou uma por ponto): 0 a 1."""
    p = np.array(pontos, float)
    w = np.interp(np.linspace(0, 1, 160), np.linspace(0, 1, len(np.atleast_1d(largura))), np.atleast_1d(largura))
    c = _curva(p, 160)
    im = Image.new("L", (T * S, T * S))
    d = ImageDraw.Draw(im)
    for (x, y), e in zip(c, w):
        r = e * T * S / 2
        d.ellipse([x * T * S - r, y * T * S - r, x * T * S + r, y * T * S + r], fill=255)
    for (a, b), e in zip(zip(c[:-1], c[1:]), w):
        d.line([tuple(a * T * S), tuple(b * T * S)], fill=255, width=max(1, int(e * T * S)))
    return _reduz(im, borra)


def _curva(p, n):
    if len(p) < 3:
        t = np.linspace(0, 1, n)[:, None]
        return p[0] * (1 - t) + p[-1] * t
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    fino = []
    for i in range(1, len(q) - 2):
        t = np.linspace(0, 1, 40)[:, None]
        a, b, c, d = q[i - 1], q[i], q[i + 1], q[i + 2]
        fino.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    f = np.vstack(fino)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]
    return np.stack([np.interp(np.linspace(0, s[-1], n), s, f[:, k]) for k in (0, 1)], 1)


def forma(pontos, borra=0.0015, macia=True):
    c = _curva(np.array(list(pontos) + [pontos[0]], float), 200) if macia else np.array(pontos, float)
    im = Image.new("L", (T * S, T * S))
    ImageDraw.Draw(im).polygon([tuple(q * T * S) for q in c], fill=255)
    return _reduz(im, borra)


def _reduz(im, borra):
    im = im.resize((T, T), Image.LANCZOS)
    if borra:
        im = im.filter(ImageFilter.GaussianBlur(borra * T))
    return np.asarray(im, float) / 255


def espelho(m):
    return np.maximum(m, m[:, ::-1])


def olhos():
    """1 na pele e 0 dentro dos olhos: a tinta não entra no olho nem cobre os cílios."""
    o = forma([(0.575, 0.514), (0.600, 0.480), (0.640, 0.463), (0.690, 0.470), (0.735, 0.497), (0.728, 0.514), (0.690, 0.540), (0.640, 0.546), (0.600, 0.534)], 0.003)
    return 1 - espelho(o)


def beira():
    """Some antes da beira da imagem: do lado de fora dela a pele repete o último pixel."""
    x = np.minimum(X, 1 - X)
    return suave(0.015, 0.07, x) * suave(0.002, 0.03, Y) * (1 - suave(0.965, 0.995, Y))


def gasta(m, semente, falha=0.35, fio=(26, 5)):
    """Tinta passada com o dedo: falhas no sentido do traço e beira irregular."""
    n = ruido(semente, 10, 5)
    r = ruido(semente + 1, 24, 3, *(1.0, 0.25))
    borda = suave(0.25, 0.65, m + (n - 0.5) * 0.35)
    return np.clip(borda * (1 - falha * suave(0.55, 0.9, n * 0.6 + r * 0.4)), 0, 1)


def cobre(a, curva):
    """Mais tinta onde ela é rala. O PC (Forward+) mistura a transparência na luz de verdade, e não na cor da tela: por
    trás da mesma tinta escura, a pele clara aparece muito mais do que nesta imagem ou em OpenGL."""
    return 1 - (1 - np.clip(a, 0, 1)) ** curva


def tinta(m, semente=1, falha=0.35, forca=0.92, com_olho=True):
    a = gasta(m, semente, falha) * forca
    if com_olho:
        a = a * olhos()
    # mais grossa na beira, como tinta que secou
    v = 0.9 + 0.1 * ruido(semente + 7, 30, 3)
    return np.dstack([v, v, v, cobre(a * beira(), 1.7)])


# ---------------------------------------------------------------- pinturas

@desenho("rosto_01")
def faixa_nos_olhos():
    # a faixa afina para os lados, em pinceladas, e acaba antes das orelhas
    ponta = suave(0.27, 0.42, np.abs(X - 0.5)) ** 1.5
    m = suave(0.405, 0.42, Y + 0.006 * np.sin(X * 37) - 0.055 * ponta) * (1 - suave(0.585, 0.605, Y + 0.02 * np.cos((X - 0.5) * 12) * (1 - ponta) + 0.008 * np.sin(X * 51) + 0.075 * ponta))
    # escorridos embaixo
    for u, c, w in ((0.245, 0.10, 0.012), (0.31, 0.055, 0.009), (0.385, 0.085, 0.011), (0.61, 0.06, 0.009), (0.655, 0.10, 0.012), (0.72, 0.05, 0.009), (0.765, 0.075, 0.011)):
        m = np.maximum(m, linha([(u, 0.57), (u + 0.003, 0.57 + c)], [w * 1.3, w * 0.7]))
    fio = 0.022 * np.sin(Y * 190) + 0.012 * np.sin(Y * 420 + 1.0)
    m *= 1 - suave(0.385, 0.405, np.abs(X - 0.5) + fio)
    return tinta(m, 11, 0.4)


@desenho("rosto_02")
def tres_riscos():
    m = np.zeros((T, T))
    for i in range(3):
        v = 0.625 + i * 0.044
        m = np.maximum(m, linha([(0.655 - i * 0.004, v + 0.012), (0.73, v + 0.004), (0.84 - i * 0.015, v - 0.02)], [0.022, 0.026, 0.012]))
    return tinta(espelho(m), 12, 0.45)


@desenho("rosto_03")
def marca_do_sino():
    # sino na testa
    corpo = forma([(0.5, 0.262), (0.523, 0.272), (0.531, 0.305), (0.537, 0.335), (0.556, 0.362), (0.556, 0.371), (0.5, 0.375), (0.444, 0.371), (0.444, 0.362), (0.463, 0.335), (0.469, 0.305), (0.477, 0.272)], 0.001)
    m = np.maximum(corpo, linha([(0.5, 0.232), (0.5, 0.262)], 0.012))
    m = np.maximum(m, linha([(0.4999, 0.39), (0.5, 0.392)], 0.026))
    m = m * (1 - linha([(0.452, 0.345), (0.5, 0.352), (0.548, 0.345)], 0.007, 0.001))
    # as ondas do som
    for i, (x, h) in enumerate(((0.60, 0.028), (0.638, 0.045), (0.678, 0.062))):
        m = np.maximum(m, espelho(linha([(x - 0.010, 0.325 - h), (x + 0.004, 0.325), (x - 0.010, 0.325 + h)], [0.004, 0.0115, 0.004])))
    m = np.maximum(m, linha([(0.5, 0.42), (0.5, 0.60)], [0.012, 0.016, 0.004]))
    m = np.maximum(m, linha([(0.5, 0.865), (0.5, 0.955)], [0.014, 0.008]))
    return tinta(m, 13, 0.25)


@desenho("rosto_04")
def meia_face():
    b = 0.503 + 0.012 * np.sin(Y * 23) + 0.02 * (ruido(3, 7, 4) - 0.5)
    m = suave(b - 0.006, b + 0.006, X)
    m *= suave(0.10, 0.16, Y + 0.05 * np.abs(X - 0.7)) * (1 - suave(0.855, 0.88, X + 0.09 * (ruido(5, 7, 5) - 0.5) + 0.05 * (ruido(6, 40, 3) - 0.5) + 0.10 * suave(0.62, 1.0, Y)))
    # embaixo acaba na linha do queixo, sem descer para o pescoço
    queixo = np.interp(X, [0.5, 0.60, 0.68, 0.76, 0.85, 1.0], [0.985, 0.975, 0.945, 0.895, 0.83, 0.74])
    m *= 1 - suave(-0.012, 0.012, Y - queixo + 0.03 * (ruido(8, 12, 4) - 0.5))
    return tinta(m, 14, 0.5, 0.88)


@desenho("rosto_05")
def lagrimas():
    m = espelho(linha([(0.65, 0.33), (0.652, 0.42), (0.65, 0.47)], [0.006, 0.026, 0.03]))
    m = np.maximum(m, espelho(linha([(0.65, 0.53), (0.652, 0.63), (0.645, 0.74), (0.63, 0.86)], [0.036, 0.03, 0.022, 0.004])))
    return tinta(m, 15, 0.35)


@desenho("rosto_06")
def queixo_riscado():
    m = np.zeros((T, T))
    for u, a, b, w in ((0.5, 0.845, 1.0, 0.020), (0.552, 0.842, 0.985, 0.014), (0.598, 0.832, 0.955, 0.010)):
        m = np.maximum(m, espelho(linha([(u, a), (u * 0.97 + 0.015, b)], [w, w * 0.85])))
    m = np.maximum(m, espelho(linha([(0.66, 0.70), (0.72, 0.665), (0.80, 0.64), (0.87, 0.63)], [0.006, 0.015, 0.012, 0.003])))
    for i in range(3):
        m = np.maximum(m, espelho(linha([(0.725 + 0.045 * i, 0.703 - 0.014 * i), (0.7251 + 0.045 * i, 0.703 - 0.014 * i)], 0.014)))
    m = np.maximum(m, linha([(0.5, 0.18), (0.5, 0.40)], [0.004, 0.016, 0.012]))
    return tinta(m, 16, 0.2, 0.9)


@desenho("rosto_07")
def mao_no_rosto():
    # palma na bochecha, dedos subindo pela testa e pela têmpora
    m = forma([(0.60, 0.80), (0.58, 0.70), (0.60, 0.615), (0.66, 0.585), (0.75, 0.585), (0.80, 0.62), (0.81, 0.72), (0.775, 0.82), (0.69, 0.86)], 0.002)
    m *= 1 - 0.75 * forma([(0.66, 0.72), (0.70, 0.67), (0.745, 0.70), (0.74, 0.77), (0.69, 0.79)], 0.018)
    for p, w in (([(0.605, 0.60), (0.575, 0.47), (0.560, 0.335)], [0.036, 0.040, 0.034]), ([(0.665, 0.585), (0.665, 0.43), (0.660, 0.262)], [0.038, 0.042, 0.036]),
                 ([(0.728, 0.585), (0.752, 0.44), (0.765, 0.292)], [0.036, 0.040, 0.034]), ([(0.785, 0.615), (0.835, 0.51), (0.868, 0.395)], [0.032, 0.034, 0.028]),
                 ([(0.605, 0.79), (0.535, 0.745), (0.455, 0.69)], [0.036, 0.040, 0.032])):
        dedo = linha(p, w, 0.002)
        junta = linha([np.array(p[1]) * 0.55 + np.array(p[0]) * 0.45, np.array(p[1]) * 0.56 + np.array(p[0]) * 0.44], 0.03, 0.006)
        m = np.maximum(m, dedo * (1 - 0.6 * junta))
    return tinta(m, 17, 0.55, 0.9)


@desenho("rosto_08")
def espirais():
    m = np.zeros((T, T))
    t = np.linspace(0, 1, 60)
    a = t * np.pi * 3.6 + 0.6
    r = 0.006 + 0.052 * t
    m = np.maximum(m, linha(np.stack([0.735 + np.cos(a) * r, 0.655 + np.sin(a) * r], 1), [0.013, 0.013, 0.009]))
    m = np.maximum(m, linha([(0.70, 0.40), (0.745, 0.375), (0.79, 0.395), (0.81, 0.45), (0.80, 0.52)], [0.004, 0.013, 0.013, 0.010, 0.003]))
    m = np.maximum(m, linha([(0.575, 0.30), (0.62, 0.27), (0.66, 0.29), (0.65, 0.325), (0.62, 0.32)], [0.004, 0.012, 0.012, 0.010, 0.006]))
    m = np.maximum(m, linha([(0.565, 0.90), (0.61, 0.925), (0.655, 0.90), (0.67, 0.86)], [0.004, 0.012, 0.010, 0.003]))
    m = espelho(m)
    m = np.maximum(m, linha([(0.5, 0.20), (0.5, 0.36)], [0.003, 0.014, 0.003]))
    for v in (0.885, 0.925):
        m = np.maximum(m, linha([(0.4999, v), (0.5, v)], 0.018))
    return tinta(m, 18, 0.2, 0.92)


# ---------------------------------------------------------------- marcas

def marca(altura, cor, alfa):
    """altura: relevo (0 a 1) para pintar o claro de um lado e o escuro do outro; cor (r, g, b) relativa à pele."""
    gy, gx = np.gradient(altura * T * 0.012)
    luz = np.clip(-gy * 0.9 - gx * 0.35, -0.5, 0.5)
    c = np.stack([np.full((T, T), 0.8 * k) if np.ndim(k) == 0 else 0.8 * k for k in cor], -1)
    c = c * (1 + 0.55 * luz)[..., None]
    a = np.clip(alfa + np.abs(luz) * 0.8, 0, 1)
    return np.dstack([np.clip(c, 0, 1), cobre(a * beira(), 1.35)])


def corte(pontos, largura, semente, pontos_de_costura=0, borda=2.6):
    """Cicatriz antiga: risco claro e liso no meio de uma beira mais escura e avermelhada."""
    n = ruido(semente, 40, 3)
    larg = np.atleast_1d(largura)
    dentro = suave(0.3, 0.7, linha(pontos, larg, 0.0012) + (n - 0.5) * 0.4)
    fora = linha(pontos, larg * borda, 0.006) * (0.7 + 0.5 * n)
    if pontos_de_costura:
        c = _curva(np.array(pontos, float), pontos_de_costura * 2 + 1)
        for i in range(1, len(c) - 1, 2):
            d = c[i + 1] - c[i - 1]
            d = np.array([-d[1], d[0]]) / np.linalg.norm(d) * 0.017
            p = linha([c[i] - d, c[i] + d], [0.003, 0.0055, 0.003], 0.001)
            dentro = np.maximum(dentro, p * 0.85)
            fora = np.maximum(fora, linha([c[i] - d, c[i] + d], 0.014, 0.004) * 0.6)
    claro = np.stack([1.14 + 0 * dentro, 0.98 + 0 * dentro, 0.96 + 0 * dentro], -1)
    escuro = np.array([0.80, 0.55, 0.52])
    cor = escuro + (claro - escuro) * dentro[..., None]
    alfa = np.maximum(dentro * 0.92, np.clip(fora, 0, 1) * 0.62)
    return dentro, cor, alfa


def juntar(*cs):
    h, cor, a = cs[0]
    for h2, c2, a2 in cs[1:]:
        m = (h2 > h) | ((a2 > a) & (h < 0.2))
        cor = np.where(m[..., None], c2, cor)
        h, a = np.maximum(h, h2), np.maximum(a, a2)
    return marca(h, [cor[..., 0], cor[..., 1], cor[..., 2]], a)


@desenho("marca_01")
def sardas():
    rng = np.random.default_rng(4)
    m = np.zeros((T, T))
    im = Image.new("L", (T * S, T * S))
    d = ImageDraw.Draw(im)
    for _ in range(420):
        lado = rng.choice([-1, 1])
        u = 0.5 + lado * abs(rng.normal(0.13, 0.085))
        v = rng.normal(0.615, 0.038) - 0.05 * np.exp(-((u - 0.5) / 0.05) ** 2)
        if rng.random() < 0.12:
            v = rng.uniform(0.30, 0.42)
        r = rng.uniform(0.0016, 0.0046) * T * S
        d.ellipse([u * T * S - r, v * T * S - r * rng.uniform(0.7, 1), u * T * S + r, v * T * S + r], fill=int(rng.uniform(90, 230)))
    m = _reduz(im, 0.0012) * olhos()
    return marca(np.zeros((T, T)), (0.62, 0.42, 0.34), m * 0.72)


@desenho("marca_02")
def corte_no_olho():
    m = juntar(corte([(0.600, 0.335), (0.625, 0.40), (0.643, 0.462)], [0.004, 0.012, 0.009], 21), corte([(0.660, 0.545), (0.682, 0.61), (0.715, 0.70)], [0.010, 0.014, 0.004], 22))
    m[..., 3] *= olhos()
    return m


@desenho("marca_03")
def corte_no_rosto():
    return juntar(corte([(0.815, 0.555), (0.765, 0.645), (0.715, 0.725), (0.690, 0.80)], [0.004, 0.014, 0.013, 0.004], 23, 6))


@desenho("marca_04")
def garras():
    cs = [corte([(0.250 + i * 0.052, 0.535 + 0.02 * abs(i - 1)), (0.275 + i * 0.050, 0.66), (0.318 + i * 0.044, 0.80 - 0.018 * abs(i - 1))], [0.003, 0.0145, 0.004], 24 + i) for i in range(3)]
    m = juntar(*cs)
    m[..., 3] *= olhos()
    return m


@desenho("marca_05")
def corte_no_nariz():
    return juntar(corte([(0.365, 0.585), (0.44, 0.592), (0.50, 0.577), (0.565, 0.585), (0.625, 0.565)], [0.004, 0.012, 0.014, 0.011, 0.003], 28))


@desenho("marca_06")
def queimadura():
    n = ruido(31, 9, 5)
    f = ruido(32, 34, 3)
    d = np.sqrt(((X - 0.825) / 0.17) ** 2 + ((Y - 0.60) / 0.27) ** 2)
    m = 1 - suave(0.62, 1.0, d + (n - 0.5) * 0.75)
    cordas = np.abs(ruido(33, 16, 3) - 0.5) * 2
    h = m * (0.35 + 0.65 * suave(0.05, 0.35, cordas))
    cor = np.stack([1.00 + 0.10 * (f - 0.5) + 0.05 * h, 0.70 + 0.17 * h, 0.67 + 0.17 * h], -1)
    r = marca(h * 0.8, [cor[..., 0], cor[..., 1], cor[..., 2]], m * 0.78)
    r[..., 3] *= olhos() * suave(0.02, 0.10, m)
    return r


# ---------------------------------------------------------------- texturas das peças

@desenho("fios")
def fios():
    """Fios no sentido do V, para bigodes: tileável nos dois eixos."""
    rng = np.random.default_rng(9)
    n = 256
    base = np.zeros((n, n))
    y = np.arange(n) / n
    for i in range(150):
        u0 = rng.random()
        w = rng.uniform(0.004, 0.02)
        fase = rng.random() * 6.283
        cx = (u0 + 0.012 * np.sin(y * 6.283 + fase)) % 1.0
        dd = np.abs((np.arange(n)[None] / n - cx[:, None] + 0.5) % 1.0 - 0.5)
        forca = rng.uniform(-1, 1) * (0.6 + 0.4 * np.sin(y * 6.283 * rng.integers(1, 3) + fase))[:, None]
        base += np.exp(-(dd / w) ** 2) * forca
    base = (base - base.mean()) / base.std()
    v = np.clip(0.86 + 0.085 * base, 0.5, 1.0)
    return np.dstack([v, v, v, np.ones_like(v)])


@desenho("grao")
def grao():
    """Grão pictórico leve para metal, couro, pano, osso e madeira (tileável)."""
    rng = np.random.default_rng(5)
    n = 256
    f = np.fft.fftfreq(n) * n
    k = np.sqrt(f[None] ** 2 + f[:, None] ** 2)
    k[0, 0] = 1
    r = np.real(np.fft.ifft2(np.fft.fft2(rng.normal(size=(n, n))) / k ** 1.15 * (k > 2)))
    r = (r - r.mean()) / r.std()
    v = np.clip(0.9 + 0.05 * r, 0.6, 1.0)
    return np.dstack([v, v, v, np.ones_like(v)])


def main():
    pasta = sys.argv[1]
    os.makedirs(pasta, exist_ok=True)
    for id_, f in FAZ.items():
        if sys.argv[2:] and not any(id_.startswith(s) for s in sys.argv[2:]):
            continue
        a = f()
        Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(pasta, id_ + ".png"))
        print(id_, flush=True)


if __name__ == "__main__":
    main()
