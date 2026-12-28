#!/usr/bin/env python3
"""Recorta da folha pintada (assets/interface/originais/icones.png) os 16 ícones em tamanho grande, para o palco da ficha
e os quadros da vitrine dos NPCs: assets/interface/vitrine/<nome>.png, 224 px. Os de 64 px da HUD continuam em icones/.
Uso: python3 tools/recortar_icones_grandes.py"""
import os

import numpy as np
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
FOLHA = os.path.join(RAIZ, "assets/interface/originais/icones.png")
DESTINO = os.path.join(RAIZ, "assets/interface/vitrine/%s.png")
RAIO = 125  # do aro, na folha
LINHAS = [
    (132, [152, 460, 766, 1075, 1382], ["madeira", "pedra", "brasa", "sal", "machado"]),
    (400, [152, 460, 766, 1075, 1382], ["espada", "escudo", "armadura", "sino", "pocao"]),
    (676, [125, 383, 640, 897, 1154, 1410], ["peixe", "carne", "mapa", "coracao", "escama", "fio"]),
]

folha = np.asarray(Image.open(FOLHA).convert("RGB")).astype(np.float32)
for cy, centros, nomes in LINHAS:
    for cx, nome in zip(centros, nomes):
        m = RAIO + 5
        y0, x0 = max(0, cy - m), max(0, cx - m)
        peca = np.zeros((2 * m, 2 * m, 3), np.float32)
        corte = folha[y0:cy + m, x0:cx + m]
        oy, ox = y0 - (cy - m), x0 - (cx - m)
        peca[oy:oy + corte.shape[0], ox:ox + corte.shape[1]] = corte
        yy, xx = np.mgrid[0:2 * m, 0:2 * m]
        r = np.hypot(xx - m + 0.5, yy - m + 0.5)
        # dentro do aro, tudo; fora dele, só a peça que passa da beira (o fundo da folha é preto)
        alfa = np.maximum(np.clip(RAIO + 0.5 - r, 0, 1), np.clip((peca.max(2) - 34.0) / 40.0, 0, 1))
        img = np.dstack([peca, alfa * 255.0]).clip(0, 255).astype(np.uint8)
        Image.fromarray(img, "RGBA").resize((224, 224), Image.LANCZOS).save(DESTINO % nome)
