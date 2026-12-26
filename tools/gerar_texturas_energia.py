#!/usr/bin/env python3
# Texturas de energia dos portais e das orbes, em tons de cinza (a cor e o movimento vêm do shader), no método do
# guia de texturas de VFX que o usuário mandou: ruído sem emenda, distorcido por outro ruído, um desenho por canal.
#   fx_energia  512x512, sem emenda nos dois eixos. Três máscaras numa imagem só (uma leitura = três desenhos):
#               R = névoa macia · G = fios esticados no eixo X (em volta do vórtice) · B = raios finos (elétrico)
#   fx_centelha 128x128, alfa. Fagulha comprida de quatro pontas (losango fino), para partículas e brilhos.
# Uso: python3 tools/gerar_texturas_energia.py assets/efeitos
import os, sys
import numpy as np
from PIL import Image

pasta = sys.argv[1]
N = 512
rng = np.random.default_rng(20261226)


def perlin(nx, ny, semente):
    """Ruído de Perlin sem emenda, com nx por ny células. Volta de -1 a 1."""
    r = np.random.default_rng(semente)
    ang = r.random((ny, nx)) * 2 * np.pi
    gx, gy = np.cos(ang), np.sin(ang)
    u = np.arange(N) / N * nx
    v = np.arange(N) / N * ny
    iu, iv = u.astype(int), v.astype(int)
    fu, fv = u - iu, v - iv
    su = fu * fu * fu * (fu * (fu * 6 - 15) + 10)
    sv = (fv * fv * fv * (fv * (fv * 6 - 15) + 10))[:, None]

    def canto(dx, dy):
        a, b = (iv + dy) % ny, (iu + dx) % nx
        return gx[a][:, b] * (fu - dx) + gy[a][:, b] * (fv - dy)[:, None]

    topo = canto(0, 0) * (1 - su) + canto(1, 0) * su
    base = canto(0, 1) * (1 - su) + canto(1, 1) * su
    return (topo * (1 - sv) + base * sv) * 1.5


def fbm(nx, ny, oitavas, semente, ganho=0.5):
    s, amp, tot = np.zeros((N, N)), 1.0, 0.0
    for o in range(oitavas):
        s += perlin(nx * 2 ** o, ny * 2 ** o, semente + o) * amp
        tot += amp
        amp *= ganho
    return s / tot


def torcer(im, dx, dy):
    """Lê a imagem deslocada (em pixels), dando a volta nas beiras: continua sem emenda."""
    y, x = np.mgrid[:N, :N].astype(float)
    x, y = (x + dx) % N, (y + dy) % N
    x0, y0 = np.floor(x).astype(int) % N, np.floor(y).astype(int) % N
    fx, fy = x - np.floor(x), y - np.floor(y)
    x1, y1 = (x0 + 1) % N, (y0 + 1) % N
    return (im[y0, x0] * (1 - fx) + im[y0, x1] * fx) * (1 - fy) + (im[y1, x0] * (1 - fx) + im[y1, x1] * fx) * fy


def nivel(a, baixo=1.0, alto=99.0):
    b, c = np.percentile(a, [baixo, alto])
    return np.clip((a - b) / (c - b), 0, 1)


# R: névoa macia, dobrada sobre si mesma (não parece ruído de computador)
q1, q2 = fbm(3, 3, 4, 10), fbm(3, 3, 4, 20)
nevoa = nivel(torcer(fbm(4, 4, 5, 30), q1 * 90, q2 * 90))

# G: fios compridos no eixo X, de espessuras diferentes, com começo e fim macios
base = torcer(fbm(2, 18, 4, 40, 0.6), q1 * 40, q2 * 26)
finos = torcer(fbm(3, 44, 2, 50, 0.5), q2 * 30, q1 * 16)
fios = nivel(1.0 - np.abs(base) * 2.6, 8, 99.5) ** 2.2 * 0.75 + nivel(1.0 - np.abs(finos) * 3.0, 20, 99.5) ** 3.0 * 0.45
fios = nivel(fios * (0.35 + 0.65 * nivel(fbm(3, 5, 3, 60))), 2, 99.7)

# B: raios: linhas finas onde o ruído passa pelo zero, tortas e com galhos
r1 = torcer(fbm(4, 4, 5, 70, 0.55), q2 * 34, q1 * 34)
r2 = torcer(fbm(8, 8, 4, 80, 0.55), q1 * 20, q2 * 20)
raios = np.exp(-np.abs(r1) * 46) + np.exp(-np.abs(r2) * 60) * 0.45 * nivel(fbm(5, 5, 2, 90))
raios = nivel(raios + np.exp(-np.abs(r1) * 11) * 0.22, 2, 99.7)

im = np.stack([nevoa, fios, raios], axis=-1)
Image.fromarray((im * 255 + 0.5).astype(np.uint8), 'RGB').save(os.path.join(pasta, 'fx_energia.png'))

# fagulha: losango fino de quatro pontas, com o miolo cheio e um halo leve
M = 128
y, x = np.mgrid[:M, :M]
x, y = np.abs((x + 0.5) / M * 2 - 1), np.abs((y + 0.5) / M * 2 - 1)
ponta = np.clip(1.0 - (x / 0.30) ** 0.62 - (y / 0.97) ** 0.62, 0, 1)
cheia = np.clip(ponta * 3.4, 0, 1)
halo = np.exp(-((x / 0.22) ** 2 + (y / 0.42) ** 2)) * 0.30 * np.clip(1.0 - np.maximum(x, y), 0, 1)
alfa = np.clip(cheia + halo * (1 - cheia), 0, 1)
fa = np.full((M, M, 4), 255, np.uint8)
fa[..., 3] = (alfa * 255 + 0.5).astype(np.uint8)
Image.fromarray(fa, 'RGBA').save(os.path.join(pasta, 'fx_centelha.png'))
