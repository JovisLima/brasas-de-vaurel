#!/usr/bin/env python3
"""Recorta as folhas de ícones da árvore de habilidades (Dreamina, 4x3, fundo quase preto).

Uso: python3 tools/recortar_icones_arvore.py <pasta das folhas> [raiz do projeto]
Gera assets/interface/icones/arvore/<chave>.png (nós e emblemas dos galhos) e, da 12ª posição das
folhas dos ofícios, os materiais do estoque em assets/interface/icones/<material>.png, com o medalhão
de cobre dos outros ícones (assets/interface/originais/icones.png).
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LADO_NO = 128
LADO_EMBLEMA = 96
FOLHAS = [("01_combate", "combate", "c", None), ("02_vila", "vila", "v", None),
          ("03_fundidor", "fundidor", "o", "ferro"), ("04_batedor", "batedor", "o", "cristal_eco"),
          ("05_curandeira", "curandeira", "o", "cristal_sal"), ("06_andarilho", "andarilho", "o", "gelo"),
          ("07_sineiro", "sineiro", "o", "ambar"), ("08_armadilheiro", "armadilheiro", "o", "enxofre"),
          ("09_bardo", "bardo", "o", "cinza"), ("10_cacador", "cacador", "o", "obsidiana")]


def celula(im, n, colunas=4, linhas=3):
    w, h = im.width / colunas, im.height / linhas
    x, y = (n % colunas) * w, (n // colunas) * h
    return im.crop((round(x), round(y), round(x + w), round(y + h)))


def quadro(cel, losango=False, folga=0.95):
    """Quadrado em volta do desenho, para ele caber no círculo (ou no losango) que o jogo recorta."""
    a = np.asarray(cel, dtype=np.int16)
    h, w = a.shape[:2]
    borda = np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3)])
    fundo = np.median(borda, axis=0)
    forte = np.abs(a - fundo).max(axis=2) > 45
    # pedaço do desenho vizinho que entrou pela beirada da célula não conta e é apagado
    masc = Image.fromarray((forte * 255).astype(np.uint8))
    beira = [(x, y) for x in range(w) for y in (0, h - 1)] + [(x, y) for y in range(h) for x in (0, w - 1)]
    sobra = np.zeros_like(forte)
    for ponto in beira:
        if masc.getpixel(ponto) == 255:
            ImageDraw.floodfill(masc, ponto, 128)
            parte = np.asarray(masc) == 128
            if parte.sum() < 0.4 * forte.sum():
                sobra |= parte
            masc.paste(0, mask=Image.fromarray((parte * 255).astype(np.uint8)))
    if sobra.any():
        forte &= ~sobra
        larga = np.asarray(Image.fromarray((sobra * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(21))) > 0
        cel = Image.fromarray(np.where(larga[..., None], fundo, a).astype(np.uint8))
    ys, xs = np.nonzero(forte)
    x0, x1 = np.percentile(xs, [0.3, 99.7])
    y0, y1 = np.percentile(ys, [0.3, 99.7])
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    dx, dy = np.abs(xs - cx), np.abs(ys - cy)
    raio = np.percentile(dx + dy if losango else np.hypot(dx, dy), 99.5)
    lado = int(round(2 * raio / folga))
    # a beirada da célula some no fundo, para o vizinho não aparecer nem ficar emenda
    masc = Image.new("L", cel.size, 0)
    m = 14
    ImageDraw.Draw(masc).rectangle((m, m, w - m, h - m), fill=255)
    masc = masc.filter(ImageFilter.GaussianBlur(m / 2))
    base = Image.new("RGB", (lado, lado), tuple(int(v) for v in fundo))
    base.paste(cel, (round(lado / 2 - cx), round(lado / 2 - cy)), masc)
    return base


def disco(lado, raio, suave=1.0):
    m = Image.new("L", (lado * 4, lado * 4), 0)
    c, r = lado * 2, raio * 4
    ImageDraw.Draw(m).ellipse((c - r, c - r, c + r, c + r), fill=255)
    return m.resize((lado, lado), Image.LANCZOS).filter(ImageFilter.GaussianBlur(suave))


def medalhao(cel, icones):
    # o aro do ícone de sal: nada do desenho passa por cima dele
    aro = icones.crop((1075 - 130, 132 - 130, 1075 + 130, 132 + 130)).convert("RGBA")
    dentro = quadro(cel, folga=0.92).resize((216, 216), Image.LANCZOS)
    cheio = Image.new("RGB", (260, 260))
    cheio.paste(dentro, (22, 22))
    aro.paste(cheio, (0, 0), disco(260, 106))
    aro.putalpha(disco(260, 125))
    return aro.resize((64, 64), Image.LANCZOS)


def main():
    pasta = sys.argv[1]
    raiz = sys.argv[2] if len(sys.argv) > 2 else "."
    icones = os.path.join(raiz, "assets/interface/icones")
    destino = os.path.join(icones, "arvore")
    os.makedirs(destino, exist_ok=True)
    folha16 = Image.open(os.path.join(raiz, "assets/interface/originais/icones.png")).convert("RGB")
    correcao = Image.open(os.path.join(pasta, "folha01_correcao_v1.png")).convert("RGB")
    for arq, chave, letra, material in FOLHAS:
        im = Image.open(os.path.join(pasta, "folha%s_v1.png" % arq)).convert("RGB")
        for n in range(10):
            cel = celula(im, n)
            if chave == "combate" and n == 7:
                cel = celula(correcao, 0, 2, 2)
            q = quadro(cel, losango=letra == "o" and n == 2, folga=1.12 if letra == "o" and n == 2 else 0.95)
            q.resize((LADO_NO, LADO_NO), Image.LANCZOS).save(os.path.join(destino, "%s_%s%d.png" % (chave, letra, n + 1)))
        cel = celula(correcao, 2, 2, 2) if chave == "combate" else celula(im, 10)
        e = quadro(cel).resize((LADO_EMBLEMA, LADO_EMBLEMA), Image.LANCZOS).convert("RGBA")
        e.putalpha(disco(LADO_EMBLEMA, LADO_EMBLEMA / 2 - 1.5, 0.6))
        e.save(os.path.join(destino, "galho_%s.png" % chave))
        if material:
            medalhao(celula(im, 11), folha16).save(os.path.join(icones, material + ".png"))


if __name__ == "__main__":
    main()
