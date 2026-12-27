#!/usr/bin/env python3
"""Separa as pedras do calçamento (assets/texturas/chao/calcamento_pedra.jpg) e grava, para cada ponto da textura, a que
pedra ele pertence: é com isso que a beira das ruas da vila perde ou guarda pedras inteiras, em vez de cortar todas numa
linha reta (shaders/calcada.gdshaderinc).

Sai em assets/texturas/chao/calcamento_pedras.png, 512 x 512, cobrindo meia textura de lado (o desenho dela se repete a
cada metade):
  R, G  de onde está o ponto até o meio da pedra dele: 0,5 + distância / ALCANCE, na medida da textura (1 = ela inteira)
  B     0 na junta, 1 da beira da pedra para dentro (8 pontos)
A terra das juntas fica com a pedra mais perto.

Uso: python3 tools/calcamento_pedras.py [folha.png para conferir]   (precisa de numpy, Pillow e scipy)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ni

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "texturas", "chao")
N = 512
ALCANCE = 0.2
# juntas que a pintura quase não marca, riscadas à mão (x0, y0, x1, y1 no quadro de 512)
RISCOS = [(481, 358, 483, 470), (430, -52, 430, 50)]


def cara_de_junta(im):
    """0 a 1: a junta é escura, cor de terra ou verde de musgo; a pedra é cinza."""
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    macio = lambda a: ni.gaussian_filter(a, 1.0, mode="wrap")
    lum = macio(0.3 * r + 0.59 * g + 0.11 * b)
    return np.clip(np.maximum.reduce([(0.30 - lum) / 0.10, (macio(r - b) - 0.085) / 0.05, (macio(g - b) - 0.10) / 0.05]), 0, 1)


def separar(junta):
    """Número da pedra em cada ponto do quadro do meio (a conta é feita em 3 x 3 quadros, por causa da emenda) e a
    distância até a junta."""
    pedra = np.tile(junta < 0.42, (3, 3))
    pedra = ni.binary_fill_holes(ni.binary_opening(pedra, iterations=3))
    dist = ni.distance_transform_edt(pedra)
    # um miolo por pedra, das maiores para as menores: assim duas vizinhas de junta fraca não viram uma só
    marca = np.zeros(pedra.shape, np.int32)
    prox = 1
    for nivel in (44, 38, 32, 27, 23, 19, 15, 11, 8, 6, 4.5):
        ilhas, quantas = ni.label(dist > nivel)
        tem = np.zeros(quantas + 1, bool)
        tem[np.unique(ilhas[marca > 0])] = True
        area = np.bincount(ilhas.ravel(), minlength=quantas + 1)
        for i in range(1, quantas + 1):
            if not tem[i] and area[i] > 25:
                marca[ilhas == i] = prox
                prox += 1
    # cresce do miolo para a beira, uma camada de cada vez
    for nivel in range(44, -1, -1):
        while True:
            cresce = ni.grey_dilation(marca, size=(3, 3))
            novo = (dist > nivel) & (marca == 0) & (cresce > 0)
            if not novo.any():
                break
            marca[novo] = cresce[novo]
    perto = ni.distance_transform_edt(marca == 0, return_indices=True)[1]
    return marca[perto[0], perto[1]], dist


def main():
    im = Image.open(os.path.join(RAIZ, "calcamento_pedra.jpg")).convert("RGB").resize((N * 2, N * 2), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255
    quadros = [a[y:y + N, x:x + N] for y in (0, N) for x in (0, N)]
    junta = np.mean([cara_de_junta(q) for q in quadros], 0)
    risco = Image.new("L", (N * 3, N * 3))
    for x0, y0, x1, y1 in RISCOS:
        for ox in range(3):
            for oy in range(3):
                ImageDraw.Draw(risco).line([x0 + ox * N, y0 + oy * N, x1 + ox * N, y1 + oy * N], fill=255, width=7)
    junta[np.asarray(risco)[N:2 * N, N:2 * N] > 0] = 1.0
    pedra, dist = separar(junta)
    yy, xx = np.mgrid[0:3 * N, 0:3 * N]
    ids = np.unique(pedra[N:2 * N, N:2 * N])
    cy = ni.mean(yy, pedra, np.arange(pedra.max() + 1))
    cx = ni.mean(xx, pedra, np.arange(pedra.max() + 1))
    m = np.s_[N:2 * N, N:2 * N]
    dx = (cx[pedra] - xx)[m] / (N * 2)
    dy = (cy[pedra] - yy)[m] / (N * 2)
    assert max(np.abs(dx).max(), np.abs(dy).max()) < ALCANCE / 2, "pedra maior que o alcance"
    saida = np.stack([0.5 + dx / ALCANCE, 0.5 + dy / ALCANCE, np.clip(dist[m] / 8.0, 0, 1)], -1)
    Image.fromarray(np.round(saida * 255).astype(np.uint8)).save(os.path.join(RAIZ, "calcamento_pedras.png"), optimize=True)
    print(len(ids), "pedras; maior distância até o meio: %.3f" % max(np.abs(dx).max(), np.abs(dy).max()))
    if len(sys.argv) > 1:
        cores = np.random.default_rng(3).integers(60, 255, (pedra.max() + 1, 3)).astype(np.uint8)
        base = Image.fromarray((np.mean(quadros, 0) * 255).astype(np.uint8))
        folha = Image.new("RGB", (N * 2, N))
        folha.paste(base, (0, 0))
        folha.paste(Image.blend(base, Image.fromarray(cores[pedra[m]]), 0.45), (N, 0))
        folha.save(sys.argv[1])


if __name__ == "__main__":
    main()
