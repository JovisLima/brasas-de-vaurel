#!/usr/bin/env python3
# Círculos de chão das habilidades com o meio livre: cada família tem um desenho próprio e o personagem continua visível.
#   fx_cura_borda  folhas e aro do circulo_cura, sem o miolo branco (cura em geral)
#   fx_tear_chao   aro costurado com fios cruzados (Fuso de Cinza)
#   fx_chuva_chao  aro de água irregular com pingos espalhados (Maça da Fonte Morna)
#   fx_sino_borda  onda do sino sem o clarão do centro (Badalo do Arauto)
# Uso: python3 tools/gerar_circulos_fx.py assets/efeitos   (não altera as texturas de origem)
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

pasta = sys.argv[1]
N = 1024
y, x = np.mgrid[:N, :N]
R = np.hypot(x - N / 2, y - N / 2) / (N / 2)


def suave(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def gravar(nome, alfa):
    im = np.full((N, N, 4), 255, np.uint8)
    im[..., 3] = (np.clip(alfa, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(im).save(os.path.join(pasta, nome + '.png'))


def sem_miolo(origem, nome, de, ate, resto):
    a = np.asarray(Image.open(os.path.join(pasta, origem + '.png')).convert('RGBA').resize((N, N)))[..., 3] / 255.0
    gravar(nome, a * (resto + (1 - resto) * suave(de, ate, R)))


def desenhar(f):
    """Desenha em 2x, com um halo suave em volta do traço."""
    im = Image.new('L', (N * 2, N * 2), 0)
    f(ImageDraw.Draw(im))
    im = im.resize((N, N), Image.LANCZOS)
    halo = np.asarray(im.filter(ImageFilter.GaussianBlur(9))) / 255.0
    return np.asarray(im) / 255.0 * 0.95 + halo * 0.7


def ponto(ang, r):
    return (N + math.cos(ang) * r * N, N + math.sin(ang) * r * N)


def tear(d):
    qtd = 28
    for i in range(qtd):  # fios cruzados entre dois aros
        a = math.tau * i / qtd
        for passo in (2, -2):
            d.line([ponto(a, 0.92), ponto(a + math.tau * passo / qtd, 0.72)], fill=190, width=5)
        px, py = ponto(a, 0.92)
        d.ellipse([px - 11, py - 11, px + 11, py + 11], fill=255)
    for r, w, f in ((0.92, 12, 255), (0.72, 6, 200)):
        d.ellipse([N - r * N, N - r * N, N + r * N, N + r * N], outline=f, width=w)


def chuva(d):
    rng = random.Random(5)
    for r, w, f, amp in ((0.92, 13, 255, 0.014), (0.85, 5, 150, 0.02)):
        pts = [ponto(math.tau * i / 360, r + amp * math.sin(i * math.tau / 360 * 9) + amp * 0.5 * math.sin(i * math.tau / 360 * 23)) for i in range(361)]
        d.line(pts, fill=f, width=w, joint='curve')
    for _ in range(26):  # pingos: dois círculos achatados pela perspectiva do próprio chão
        px, py = ponto(rng.uniform(0, math.tau), rng.uniform(0.32, 0.76))
        t = rng.uniform(18, 46)
        d.ellipse([px - t, py - t, px + t, py + t], outline=210, width=5)
        d.ellipse([px - t * 0.45, py - t * 0.45, px + t * 0.45, py + t * 0.45], outline=150, width=4)


sem_miolo('fx_circulo_cura', 'fx_cura_borda', 0.55, 0.78, 0.06)
sem_miolo('fx_onda_sino', 'fx_sino_borda', 0.24, 0.42, 0.08)
gravar('fx_tear_chao', desenhar(tear))
gravar('fx_chuva_chao', desenhar(chuva))
