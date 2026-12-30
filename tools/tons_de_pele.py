#!/usr/bin/env python3
"""Tons de pele dos corpos do jogador: a mesma pintura do corpo, com a pele levada à cor de cada tom.

A pele sai de pintar_roupas.classes (cor e osso), então olho, camisa e couro não mudam. A sombra pintada fica mais fraca
(FORCA), porque a luz do jogo já faz a dela.
Uso: python3 tools/tons_de_pele.py      (grava assets/modelos/tripo/peles/calmas/<corpo>_pele1..5.jpg)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pintar_roupas as pr

## Cor do meio da pele em cada tom (sRGB): as mesmas dos corpos de antes, que cabelo, touca e adornos já conhecem.
TONS = {1: (227, 193, 165), 2: (182, 138, 110), 3: (151, 123, 94), 4: (104, 82, 61), 5: (70, 56, 43)}
## Altura do queixo no arquivo de cada corpo: em cima é rosto, embaixo é pescoço.
QUEIXO = {'jog_base_masculino': 1.655, 'jog_base_feminino': 1.654}
FORCA = 0.66       # 1 = toda a sombra da pintura
COR = 0.62         # quanto da diferença de cor dentro da pele (lábio, faces) fica


def fazer(corpo):
    c = pr.ler_glb(os.path.join(pr.RAIZ, corpo + '.glb'))
    L = c['img'].size[0]
    assado = pr.assar_posicoes(c, L)
    cls = pr.classes(c, L, assado)
    a = np.asarray(c['img']).astype(np.float32) / 255
    mx, mn = a.max(2), a.min(2)
    sat = (mx - mn) / np.maximum(mx, 1e-3)
    lum = a @ np.array([0.3, 0.59, 0.11], np.float32)
    # dentro da pele: fora o olho (claro e sem cor) e o preto da sobrancelha e da pálpebra
    pele = (cls == 3) * np.clip((sat - 0.22) / 0.14, 0, 1) * np.clip((lum - 0.13) / 0.10, 0, 1)
    pele = np.asarray(Image.fromarray((pele * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32)[..., None] / 255
    dentro = (cls == 3) & assado[4] & (pele[..., 0] > 0.9)
    # cada parte tem a sua cor do meio (o Tripo pinta o pescoço mais claro que o rosto e as mãos): as três chegam
    # à mesma cor, sem emenda
    pos = assado[0]
    x, y, z = np.abs(pos[..., 0]), pos[..., 1], pos[..., 2]
    q, W = QUEIXO[corpo], np.array([0.3, 0.59, 0.11], np.float32)
    rampa = lambda v, p0, p1: pr.degrau(v, p0, p1).astype(np.float32)
    cabeca = rampa(y, q - 0.030, q + 0.015)
    mao = rampa(x, 0.26, 0.34)
    pesos = [cabeca * (1 - mao), (1 - cabeca) * (1 - mao), mao]
    onde = [(y > q + 0.01) & (y < q + 0.17) & (z > 0.04), (y < q - 0.02) & (y > q - 0.10) & (x < 0.08), x > 0.34]
    base = sum(w[..., None] * np.median(a[dentro & o], 0) for w, o in zip(pesos, onde)).astype(np.float32)
    lb = base @ W
    claro = np.clip(lum / np.maximum(lb, 1e-3), 0.05, 2.2)[..., None] ** FORCA
    matiz = (a / np.maximum(lum, 1e-3)[..., None]) / np.maximum(base / np.maximum(lb, 1e-3)[..., None], 1e-3)
    matiz = np.clip(matiz, 0.5, 1.8) ** COR
    for k, alvo in TONS.items():
        t = np.array(alvo, np.float32) / 255
        novo = np.clip(t * claro * matiz, 0, 1)
        # sem estourar no tom claro
        novo = np.where(novo > 0.86, 0.86 + (novo - 0.86) * 0.45, novo)
        out = a * (1 - pele) + novo * pele
        Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8)).save(
            os.path.join(pr.RAIZ, 'peles', 'calmas', f'{corpo}_pele{k}.jpg'), quality=92, subsampling=0)
    print(corpo, 'pele', round(float(dentro.mean()), 3))
    return cls


if __name__ == '__main__':
    for corpo in pr.CORPOS:
        cls = fazer(corpo)
        if len(sys.argv) > 1:
            Image.fromarray((cls * 80).astype(np.uint8)).save(os.path.join(sys.argv[1], corpo + '_classes.png'))
