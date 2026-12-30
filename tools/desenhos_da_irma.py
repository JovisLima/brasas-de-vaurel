#!/usr/bin/env python3
"""Os cinco desenhos a giz da Irmã Calada, um por andar das Fendas Profundas: um sinal de mão da língua da Ordem e, embaixo,
quem ela pede para poupar. Rodar da raiz do projeto (usa a letra do jogo). Os cinco sinais, em ordem, dizem "Não / derrubem / quem / segura / a porta".

  python3 tools/desenhos_da_irma.py assets/texturas/chao

Tudo por conta (numpy, scipy, Pillow), sem imagem de fora. Sai fundo_desenho_1..5.png, giz branco e o vermelho da Ferida.
"""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage as nd

N = 1024
FINAL = 512
GIZ = np.array([232, 226, 208], "f4")
FERIDA = np.array([206, 44, 30], "f4")
GROSSO = 1.4  # o traço tem de se ler da altura da câmera do jogo
rng = np.random.default_rng(19)


def ruido(n, escala, oitavas=3):
    r = np.zeros((n, n), "f4")
    for o in range(oitavas):
        q = max(2, int(n / escala * 2 ** o))
        r += np.asarray(Image.fromarray(rng.random((q, q)).astype("f4")).resize((n, n), 3)) / 2 ** o
    return (r - r.min()) / (r.max() - r.min())


# ---------------------------------------------------------------- formas (máscaras cheias, 0 ou 1)

def capsula(m, a, b, r0, r1=None):
    """Um dedo: círculo em `a`, círculo em `b` e o meio entre eles."""
    r1 = r0 if r1 is None else r1
    d = ImageDraw.Draw(m)
    a, b = np.array(a, "f4"), np.array(b, "f4")
    for t in np.linspace(0, 1, 40):
        p, r = a + (b - a) * t, r0 + (r1 - r0) * t
        d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=255)


def folha():
    return Image.new("L", (N, N), 0)


def contorno(m, t=9.0):
    """Traço de grossura `t` em volta da máscara."""
    t *= GROSSO
    a = np.asarray(m) > 127
    d = nd.distance_transform_edt(a) - nd.distance_transform_edt(~a)
    return np.clip(1.6 - np.abs(d) / t * 1.6, 0, 1)


class Folha:
    """Junta os traços brancos e os vermelhos."""

    def __init__(self):
        self.branco = np.zeros((N, N), "f4")
        self.verm = np.zeros((N, N), "f4")

    def risco(self, pts, t=9.0, cor="branco", torto=3.0):
        t *= GROSSO
        m = folha()
        d = ImageDraw.Draw(m)
        p = np.array(pts, "f4")
        if len(p) > 1 and torto > 0:
            q = []
            for a, b in zip(p[:-1], p[1:]):
                n = max(2, int(np.hypot(*(b - a)) / 26))
                q += [a + (b - a) * i / n + rng.normal(0, torto, 2) * (0 < i) for i in range(n)]
            p = np.array(q + [p[-1]])
        d.line([tuple(x) for x in p], fill=255, width=int(t * 1.7), joint="curve")
        for x in (p[0], p[-1]):
            d.ellipse([x[0] - t * 0.85, x[1] - t * 0.85, x[0] + t * 0.85, x[1] + t * 0.85], fill=255)
        alvo = getattr(self, cor)
        np.maximum(alvo, nd.gaussian_filter(np.asarray(m).astype("f4") / 255, 1.6), out=alvo)

    def forma(self, m, t=9.0, cheio=0.0, cor="branco"):
        """O contorno e, por dentro, giz esfregado."""
        a = np.asarray(m) > 127
        alvo = getattr(self, cor)
        # o que está por trás da forma se apaga: quem desenha não atravessa os traços
        dentro = nd.binary_erosion(a, iterations=int(t * 0.6))
        self.branco[dentro] *= 0.0
        self.verm[dentro] *= 0.0
        x, y = np.meshgrid(np.arange(N), np.arange(N))
        hach = np.clip(np.sin((x + y * 0.72) / 6.4 + ruido(N, 120) * 7) * 1.4, 0, 1)
        np.maximum(alvo, contorno(m, t), out=alvo)
        # um vão escuro entre o contorno e o miolo: sem ele os dedos se emendam vistos de longe
        miolo = nd.binary_erosion(a, iterations=int(t * 1.9))
        np.maximum(alvo, nd.gaussian_filter(miolo * hach, 1.5) * cheio, out=alvo)

    def salvar(self, nome):
        # a mão treme, o giz falha na pedra e deixa pó em volta
        dx, dy = (ruido(N, 90) - 0.5) * 16, (ruido(N, 90) - 0.5) * 16
        y, x = np.mgrid[0:N, 0:N]
        torce = lambda c: nd.map_coordinates(c, [y + dy, x + dx], order=1)
        b, v = torce(self.branco), torce(self.verm)
        grao = np.clip((ruido(N, 7, 2) - 0.27) * 3.4, 0, 1) * np.clip(ruido(N, 60) * 1.5 + 0.35, 0.45, 1)
        po = nd.gaussian_filter(np.maximum(b, v), 13) * 0.3 * ruido(N, 20)
        a = np.clip(np.maximum(b, v) * grao + po, 0, 1)
        q = (nd.gaussian_filter(v, 3) / (nd.gaussian_filter(b, 3) + nd.gaussian_filter(v, 3) + 1e-3))[..., None]
        cor = GIZ * (1 - q) + FERIDA * q
        img = Image.fromarray(np.dstack([cor, a * 255]).clip(0, 255).astype("uint8"), "RGBA")
        img.resize((FINAL, FINAL), Image.LANCZOS).save(nome, optimize=True)


# ---------------------------------------------------------------- mãos. (0, 0) é o meio da palma, `e` o tamanho

def vira(p, c, e, g, espelha):
    x, y = p
    x = -x if espelha else x
    s, k = np.sin(g), np.cos(g)
    return (c[0] + (x * k - y * s) * e, c[1] + (x * s + y * k) * e)


def mao(f, c, e, g=0.0, espelha=False, dedos=(1, 1, 1, 1), polegar=1.0, abre=1.0, t=9.0):
    """`dedos`: comprimento de cada um, do indicador ao mínimo (0 = dobrado). `abre`: o quanto se afastam."""
    m = folha()
    v = lambda x, y: vira((x, y), c, e, g, espelha)
    # palma e punho
    for a, b, r in [((-0.2, -0.16), (-0.18, 0.3), 0.3), ((0.2, -0.14), (0.16, 0.3), 0.3), ((0, 0), (0, 0.78), 0.27)]:
        capsula(m, v(*a), v(*b), r * e)
    raiz = [(-0.36, -0.36), (-0.12, -0.43), (0.12, -0.42), (0.35, -0.33)]
    compr = [0.74, 0.86, 0.79, 0.6]
    ang = [-0.24, -0.07, 0.09, 0.27]
    for (x, y), l, a, q in zip(raiz, compr, ang, dedos):
        if q > 0:
            capsula(m, v(x, y), v(x + np.sin(a * abre) * l * q, y - np.cos(a * abre) * l * q), 0.125 * e, 0.1 * e)
    if polegar > 0:
        capsula(m, v(-0.34, 0.16), v(-0.34 - 0.52 * polegar, -0.22 - 0.1 * (1 - polegar)), 0.15 * e, 0.105 * e)
    f.forma(m, t, 0.6)
    # os dobrados: a segunda falange por cima da palma
    for (x, y), q in zip(raiz, dedos):
        if q == 0:
            d = folha()
            capsula(d, v(x * 0.96, y - 0.02), v(x * 0.92, y + 0.27), 0.125 * e)
            f.forma(d, t * 0.85, 0.6)
    if polegar == 0:
        d = folha()
        capsula(d, v(-0.4, 0.16), v(0.08, 0.05), 0.13 * e)
        f.forma(d, t * 0.85, 0.6)


def punho_na_corrente(f, c, e, espelha=False, t=9.0):
    """Mão fechada de lado, quatro dedos em volta de um elo."""
    v = lambda x, y: vira((x, y), c, e, 0.0, espelha)
    m = folha()
    capsula(m, v(0.42, 0.0), v(1.5, 0.16), 0.34 * e, 0.27 * e)
    capsula(m, v(0.1, -0.2), v(0.1, 0.28), 0.42 * e)
    f.forma(m, t, 0.55)
    for i in range(4):
        d = folha()
        capsula(d, v(-0.3, -0.43 + i * 0.3), v(0.2, -0.45 + i * 0.3), 0.145 * e)
        f.forma(d, t * 0.85, 0.6)


def elo(f, c, a, b, t=9.0, cor="branco"):
    x = np.linspace(0, 2 * np.pi, 30)
    f.risco(np.dstack([c[0] + np.cos(x) * a, c[1] + np.sin(x) * b])[0], t, cor, 1.0)


# ---------------------------------------------------------------- quem segura

def guardiao(f, c, e, caido=False, t=8.0):
    """Uma figura enorme de ombros largos e braços abertos, com um sino no lugar do rosto."""
    g = np.pi / 2 * 0.94 if caido else 0.0
    v = lambda x, y: vira((x, y), c, e, g, False)
    m = folha()
    capsula(m, v(0, -0.3), v(0, 0.22), 0.36 * e, 0.24 * e)
    capsula(m, v(-0.3, -0.42), v(0.3, -0.42), 0.2 * e)
    for s in (-1, 1):
        capsula(m, v(s * 0.16, 0.3), v(s * 0.24, 0.92), 0.15 * e, 0.13 * e)
        if caido:
            capsula(m, v(s * 0.42, -0.44), v(s * 0.8, 0.12), 0.13 * e, 0.12 * e)
        else:
            capsula(m, v(s * 0.42, -0.44), v(s * 1.02, -0.2), 0.14 * e, 0.12 * e)
            capsula(m, v(s * 1.02, -0.2), v(s * 1.1, 0.3), 0.12 * e, 0.15 * e)
    f.forma(m, t, 0.7)
    cab = folha()
    ImageDraw.Draw(cab).polygon([v(-0.15, -1.26), v(0.15, -1.26), v(0.24, -0.94), v(0.4, -0.64), v(-0.4, -0.64), v(-0.24, -0.94)], fill=255)
    f.forma(cab, t, 1.0)


def ferida(f, c, larga, abre, t=9.0):
    """A rachadura no chão, de lado a lado. `abre`: meia altura no meio."""
    x = np.linspace(-1, 1, 15)
    z = np.array([(-1) ** i for i in range(15)]) * 9.0 + rng.normal(0, 4, 15)
    for s in (-1, 1):
        f.risco(np.dstack([c[0] + x * larga, c[1] + z + s * abre * (1 - x * x)])[0], t, "verm", 1.0)
    if abre > 14:
        for i in range(9):
            q = (i - 4) / 4.4
            y0 = c[1] - abre * (1 - q * q) - 16
            f.risco([(c[0] + q * larga, y0), (c[0] + q * larga * 1.16, y0 - 34 - 46 * (1 - abs(q)))], t * 0.8, "verm", 1.0)


def roda(f, r=478, t=7.0):
    """A roda em volta, riscada de uma vez e que não fecha direito."""
    a = np.linspace(-0.3, 2 * np.pi - 0.42, 90)
    q = r + np.linspace(0, 16, 90) + np.sin(a * 3) * 5
    f.risco(np.dstack([N / 2 + np.cos(a) * (q - 16), N / 2 + np.sin(a) * (q - 16)])[0], t, torto=1.0)


def sino(f, c, e, t=8.0):
    v = lambda x, y: (c[0] + x * e, c[1] + y * e)
    m = folha()
    ImageDraw.Draw(m).polygon([v(-0.2, -0.6), v(0.2, -0.6), v(0.34, -0.1), v(0.42, 0.24), v(0.6, 0.5), v(-0.6, 0.5), v(-0.42, 0.24), v(-0.34, -0.1)], fill=255)
    f.forma(m, t, 0.3)
    f.risco([v(0, 0.52), v(0, 0.68)], t * 1.5, torto=0)


# ---------------------------------------------------------------- os cinco

def nao(f):
    guardiao(f, (512, 768), 134)
    ferida(f, (512, 902), 205, 4)
    mao(f, (512, 340), 196)


def derrubem(f):
    ferida(f, (512, 826), 272, 62)
    guardiao(f, (486, 806), 158, caido=True)
    # a mão que tomba, com o arco de onde ela veio
    mao(f, (450, 356), 206, g=1.95, dedos=(1, 1, 1, 1), abre=0.25, polegar=0.7)
    for r in (300, 356):
        a = np.linspace(-1.28, -0.42, 14)
        f.risco(np.dstack([420 + np.cos(a) * r, 440 + np.sin(a) * r])[0], 7.0, torto=1.5)


def quem(f):
    guardiao(f, (512, 326), 172)
    for a in np.linspace(np.pi * 1.08, np.pi * 1.92, 9):
        f.risco([(512 + np.cos(a) * 262, 290 + np.sin(a) * 200), (512 + np.cos(a) * 330, 290 + np.sin(a) * 250)], 7.0, torto=1.0)
    mao(f, (512, 762), 176, dedos=(1.12, 0, 0, 0), polegar=0, abre=-0.4)


def segura(f):
    for i in range(6):
        y = 148 + i * 98
        elo(f, (512, y), 40 if i % 2 == 0 else 13, 62)
    punho_na_corrente(f, (512, 300), 168)
    punho_na_corrente(f, (512, 548), 168, espelha=True)
    ferida(f, (512, 838), 262, 8)
    for s in (-1, 1):
        f.risco([(512 + s * 36, 690), (512 + s * 180, 808)], 9.0)


def porta(f):
    # as duas mãos juntas, folha contra folha, dentro do arco
    a = np.linspace(np.pi, 2 * np.pi, 40)
    for r in (286, 322):
        f.risco([(512 - r, 640)] + list(zip(512 + np.cos(a) * r, 372 + np.sin(a) * r)) + [(512 + r, 640)], 8.0, torto=1.5)
    f.risco([(170, 644), (854, 644)], 9.0)
    mao(f, (398, 432), 196, abre=0.1, polegar=0.55, espelha=True)
    mao(f, (626, 432), 196, abre=0.1, polegar=0.55)
    f.risco([(512, 196), (512, 640)], 8.0, "verm", 2.0)
    # os quatro sinais dos outros andares, na ordem, e a assinatura
    e = 58
    mao(f, (268, 742), e, t=5.5)
    mao(f, (420, 742), e, g=1.95, abre=0.25, polegar=0.7, t=5.5)
    mao(f, (590, 752), e, dedos=(1.12, 0, 0, 0), polegar=0, abre=-0.4, t=5.0)
    elo(f, (752, 690), 9, 26, 5.0)
    elo(f, (752, 800), 9, 26, 5.0)
    punho_na_corrente(f, (752, 744), e * 0.78, t=5.0)
    sino(f, (384, 874), 58)
    m = folha()
    letra = ImageFont.truetype("assets/fontes/Alegreya.ttf", 68)
    letra.set_variation_by_axes([800])
    ImageDraw.Draw(m).text((436, 836), "Alvorém", font=letra, fill=255)
    np.maximum(f.branco, np.asarray(m).astype("f4") / 255, out=f.branco)


def main():
    pasta = sys.argv[1]
    for i, faz in enumerate([nao, derrubem, quem, segura, porta]):
        f = Folha()
        roda(f)
        faz(f)
        f.salvar("%s/fundo_desenho_%d.png" % (pasta, i + 1))


main()
