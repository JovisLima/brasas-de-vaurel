#!/usr/bin/env python3
"""Recorta as folhas de ícones da árvore de habilidades (4x3, fundo quase preto).

Uso: python3 tools/recortar_icones_arvore.py <pasta das folhas> [raiz do projeto] [classe]
Gera assets/interface/icones/arvore/<chave>.png (nós e emblemas dos galhos) e, da 12ª posição das
folhas dos ofícios, um material do estoque ou uma arma em assets/interface/icones/<nome>.png, com o
medalhão de cobre dos outros ícones (assets/interface/originais/icones.png). Com `classe`, só as dela.
As folhas ficam em /mnt/project-files/arte-interface/icones-arvore: 01 a 10 do Dreamina, 11 a 14 do
Seedream (ElevenLabs), com o pedido de cada uma ao lado.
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
          ("09_bardo", "bardo", "o", "cinza"), ("10_cacador", "cacador", "o", "obsidiana"),
          ("11_baluarte_lamina", "baluarte", "c", "arma_espada_vigia"),
          ("12_baluarte_muralha", "baluarte", "o", "arma_espada_sal"),
          ("13_mago_tormenta", "mago", "c", None), ("14_mago_dominio", "mago", "o", None)]


# desenho comprido demais para caber inteiro no círculo: (folga, quanto o centro anda para a direita)
APROXIMA = {"baluarte_c3": (1.42, 0.13), "baluarte_c4": (1.12, 0.02)}


def cortes(vazio, partes):
    """Onde cortar: no meio do vão vazio mais perto de cada divisa da grade (o desenho às vezes passa dela)."""
    tam = len(vazio)
    r = [0]
    for k in range(1, partes):
        divisa = round(k * tam / partes)
        perto = min(np.nonzero(vazio)[0], key=lambda i: abs(i - divisa), default=divisa)
        a = b = perto
        while a > 0 and vazio[a - 1]:
            a -= 1
        while b < tam - 1 and vazio[b + 1]:
            b += 1
        r.append((a + b) // 2)
    return r + [tam]


def celula(im, n, colunas=4, linhas=3):
    a = np.asarray(im, dtype=np.int16)
    forte = np.abs(a - np.median(a[:8].reshape(-1, 3), axis=0)).max(axis=2) > 45
    xs = cortes(forte.mean(axis=0) < 0.0005, colunas)
    ys = cortes(forte.mean(axis=1) < 0.0005, linhas)
    c, l = n % colunas, n // colunas
    return im.crop((xs[c], ys[l], xs[c + 1], ys[l + 1]))


def quadro(cel, losango=False, folga=0.95, direita=0.0):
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
    cx += direita * lado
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


def arma(cel, icones):
    """A arma por cima do aro, de ponta a ponta, como nos outros ícones de arma."""
    a = np.asarray(cel, dtype=np.int16)
    fundo = np.median(np.concatenate([a[:6].reshape(-1, 3), a[-6:].reshape(-1, 3)]), axis=0)
    masc = Image.fromarray(((np.abs(a - fundo).max(axis=2) > 16) * 255).astype(np.uint8))
    masc = masc.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
    # só a peça maior: o brilho solto em volta fica de fora
    m = np.asarray(masc)
    y, x = [int(v) for v in np.argwhere(m == 255)[np.argmin(np.abs(np.argwhere(m == 255) - np.array(m.shape) / 2).sum(axis=1))]]
    ImageDraw.floodfill(masc, (x, y), 128)
    masc = masc.point(lambda v: 255 if v == 128 else 0)
    ys, xs = np.nonzero(np.asarray(masc))
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    # de canto a canto do quadrado: a ponta e o pomo passam um pouco do aro
    lado = int(round(1.68 * np.hypot(xs - cx, ys - cy).max()))
    caixa = (round(cx - lado / 2), round(cy - lado / 2), round(cx + lado / 2), round(cy + lado / 2))
    peca = cel.convert("RGBA")
    peca.putalpha(masc.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(1.2)))
    peca = peca.crop(caixa).resize((260, 260), Image.LANCZOS)
    claro = np.asarray(peca, dtype=np.float32)
    luz = claro[..., :3].max(axis=2)[claro[..., 3] > 200].mean()
    if luz < 120:  # lâmina escura sumiria no fundo escuro, no tamanho da tela
        claro[..., :3] = 255 * (claro[..., :3] / 255) ** 0.72
        peca = Image.fromarray(claro.astype(np.uint8))
    aro = icones.crop((1075 - 130, 132 - 130, 1075 + 130, 132 + 130)).convert("RGBA")
    aro.paste(Image.new("RGB", (260, 260), (27, 16, 12)), (0, 0), disco(260, 106))
    aro.putalpha(disco(260, 125))
    sombra = Image.new("RGBA", aro.size, (0, 0, 0, 0))
    sombra.paste((0, 0, 0, 190), (7, 9), peca.getchannel("A"))
    aro.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(5)))
    aro.alpha_composite(peca)
    return aro.resize((64, 64), Image.LANCZOS)


def main():
    pasta = sys.argv[1]
    raiz = sys.argv[2] if len(sys.argv) > 2 else "."
    classe = sys.argv[3] if len(sys.argv) > 3 else ""
    icones = os.path.join(raiz, "assets/interface/icones")
    destino = os.path.join(icones, "arvore")
    os.makedirs(destino, exist_ok=True)
    folha16 = Image.open(os.path.join(raiz, "assets/interface/originais/icones.png")).convert("RGB")
    correcao = Image.open(os.path.join(pasta, "folha01_correcao_v1.png")).convert("RGB")
    for arq, chave, letra, item in FOLHAS:
        if classe not in ("", chave):
            continue
        im = Image.open(os.path.join(pasta, "folha%s_v1.png" % arq)).convert("RGB")
        for n in range(10):
            cel = celula(im, n)
            if chave == "combate" and n == 7:
                cel = celula(correcao, 0, 2, 2)
            nome = "%s_%s%d" % (chave, letra, n + 1)
            losango = letra == "o" and n == 2
            folga, direita = APROXIMA.get(nome, (1.12 if losango else 0.95, 0.0))
            q = quadro(cel, losango, folga, direita)
            q.resize((LADO_NO, LADO_NO), Image.LANCZOS).save(os.path.join(destino, nome + ".png"))
        cel = celula(correcao, 2, 2, 2) if chave == "combate" else celula(im, 10)
        e = quadro(cel).resize((LADO_EMBLEMA, LADO_EMBLEMA), Image.LANCZOS).convert("RGBA")
        e.putalpha(disco(LADO_EMBLEMA, LADO_EMBLEMA / 2 - 1.5, 0.6))
        # galho de luta próprio (letra "c" numa folha de classe) tem emblema separado do da classe
        luta = "_combate" if letra == "c" and chave != "combate" else ""
        e.save(os.path.join(destino, "galho_%s%s.png" % (chave, luta)))
        if item:
            faz = arma if item.startswith("arma_") else medalhao
            faz(celula(im, 11), folha16).save(os.path.join(icones, item + ".png"))


if __name__ == "__main__":
    main()
