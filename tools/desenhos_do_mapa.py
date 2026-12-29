#!/usr/bin/env python3
"""Monta o que o mapa desenha e não veio das folhas do Dreamina (essas são de recortar_icones_mapa.py), em assets/interface/mapa/:

- medalha_<tipo>.png: o fundo dos ícones, com uma forma e uma cor por tipo (minimapa.TIPO_DE);
- desenhos.png: as árvores e pedras de cada terra, quatro por linha (mapa_pintado.LINHAS), e o vulcão na última;
- barca.png e marco_<bioma>.png: ícones tirados dos modelos do jogo.

Uso: python3 tools/desenhos_do_mapa.py <pasta com as fotos de tests/assar_mapa.tscn> [raiz do projeto]
"""
import os
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

LADO = 96
TINTA = (38, 24, 18)
FIO = (255, 240, 208)
LINHAS = ["bosque", "campina", "pedreira", "salinas", "canion", "cinzas", "gelo", "charco"]
# tipo -> (cor do aro, cor do miolo)
MEDALHAS = {
    "vila": ((226, 148, 66), (74, 45, 30)),
    "achado": ((116, 150, 236), (34, 42, 78)),
    "gente": ((96, 190, 128), (27, 62, 48)),
    "perigo": ((222, 66, 48), (78, 22, 24)),
}
ICONES = ["barca"] + ["marco_" + b for b in LINHAS]


def recortada(caminho, realce=(1.25, 1.12, 1.12)):
    """A foto rente ao desenho, num quadrado, com a cor mais viva (cor, contraste, brilho)."""
    im = Image.open(caminho).convert("RGBA")
    a = im.getchannel("A")
    im = im.crop(a.point(lambda v: 255 if v > 12 else 0).getbbox())
    a = im.getchannel("A")
    rgb = im.convert("RGB")
    rgb = ImageEnhance.Color(rgb).enhance(realce[0])
    rgb = ImageEnhance.Contrast(rgb).enhance(realce[1])
    rgb = ImageEnhance.Brightness(rgb).enhance(realce[2])
    rgb.putalpha(a)
    return rgb


def encaixar(im, lado, dentro, pe=False):
    """Reduz com a cor pesada pela transparência e centra (com `pe`, encosta embaixo)."""
    k = dentro / max(im.size)
    p = im.convert("RGBa").resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS).convert("RGBA")
    q = Image.new("RGBA", (lado, lado), TINTA + (0,))
    folga = (lado - dentro) // 2
    q.paste(p, ((lado - p.width) // 2, lado - folga - p.height if pe else (lado - p.height) // 2))
    return q


def contorno(im, grosso, cor, macio=0.7):
    volta = im.getchannel("A").filter(ImageFilter.MaxFilter(2 * grosso + 1)).filter(ImageFilter.GaussianBlur(macio))
    fundo = Image.new("RGBA", im.size, cor + (255,))
    fundo.putalpha(volta)
    return Image.alpha_composite(fundo, im)


def desenho(caminho):
    """Peça da folha: contorno de tinta e uma sombra curta no pé, como carimbo de atlas."""
    q = contorno(encaixar(recortada(caminho, (1.05, 1.05, 1.12)), LADO, LADO - 14, True), 2, TINTA)
    s = Image.new("L", (LADO * 4, LADO * 4), 0)
    larg = q.getbbox()
    ImageDraw.Draw(s).ellipse([larg[0] * 4 + 24, (LADO - 15) * 4, larg[2] * 4 + 8, (LADO - 3) * 4], fill=95)
    s = s.resize((LADO, LADO), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6))
    sombra = Image.new("RGBA", (LADO, LADO), TINTA + (0,))
    sombra.putalpha(s)
    return Image.alpha_composite(sombra, q)


def forma(tipo, n, dentro):
    """Máscara da medalha, `dentro` pontos para dentro da beira: quadrado de cantos redondos, roda, oitavado ou losango."""
    m = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(m)
    f = n * 0.035 + dentro
    if tipo == "vila":
        r = n * 0.055
        d.rounded_rectangle([f + r, f + r, n - f - r, n - f - r], radius=max(2, n * 0.2 - dentro * 0.7), fill=255)
    elif tipo == "achado":
        d.ellipse([f, f, n - f, n - f], fill=255)
    elif tipo == "gente":
        pts = [(n / 2 + (n / 2 - f) * np.cos(np.pi / 8 + np.pi / 4 * k), n / 2 + (n / 2 - f) * np.sin(np.pi / 8 + np.pi / 4 * k)) for k in range(8)]
        d.polygon(pts, fill=255)
    else:
        # losango gordo: cabe o ícone sem as pontas sumirem
        yy, xx = np.mgrid[0:n, 0:n]
        r = n / 2 - n * 0.012 - dentro * 1.12
        dentro_dele = (np.abs(xx + 0.5 - n / 2) / r) ** 1.32 + (np.abs(yy + 0.5 - n / 2) / r) ** 1.32 <= 1.0
        m = Image.fromarray((dentro_dele * 255).astype(np.uint8))
    return m


def medalha(tipo):
    cor, miolo = (np.array(c, dtype=np.float32) for c in MEDALHAS[tipo])
    n = LADO * 4
    yy, xx = np.mgrid[0:n, 0:n] / float(n)
    luz = np.clip(1.25 - (xx * 0.45 + yy * 0.85), 0, 1.25)
    im = np.zeros((n, n, 4), dtype=np.float32)
    camadas = [
        (0, np.array(TINTA, dtype=np.float32)[None, None] * np.ones((n, n, 1))),
        (n * 0.03, cor[None, None] * (0.55 + 0.75 * luz[..., None])),
        (n * 0.085, np.array(TINTA, dtype=np.float32)[None, None] * np.ones((n, n, 1))),
        (n * 0.105, miolo[None, None] * (1.55 - 1.15 * np.hypot(xx - 0.42, yy - 0.36)[..., None] * 1.3)),
    ]
    for dentro, tinta in camadas:
        m = np.asarray(forma(tipo, n, dentro), dtype=np.float32)[..., None] / 255
        im[..., :3] = im[..., :3] * (1 - m) + np.clip(tinta, 0, 255) * m
        im[..., 3:] = np.maximum(im[..., 3:], m * 255)
    pronta = Image.fromarray(im.astype(np.uint8), "RGBA").convert("RGBa").resize((LADO, LADO), Image.LANCZOS).convert("RGBA")
    # sombra curta para soltar do mapa
    s = Image.new("RGBA", (LADO, LADO), TINTA + (0,))
    s.putalpha(ImageChops.offset(pronta.getchannel("A"), 0, 2).filter(ImageFilter.GaussianBlur(1.8)).point(lambda v: int(v * 0.55)))
    return Image.alpha_composite(s, pronta)


def main():
    fotos = sys.argv[1]
    raiz = sys.argv[2] if len(sys.argv) > 2 else "."
    destino = os.path.join(raiz, "assets/interface/mapa")
    for t in MEDALHAS:
        medalha(t).save(os.path.join(destino, "medalha_%s.png" % t))
    folha = Image.new("RGBA", (LADO * 4, LADO * (len(LINHAS) + 1)), TINTA + (0,))
    for y, b in enumerate(LINHAS):
        for x in range(4):
            folha.paste(desenho(os.path.join(fotos, "%s_%d.png" % (b, x))), (x * LADO, y * LADO))
    folha.paste(desenho(os.path.join(fotos, "vulcao.png")), (0, len(LINHAS) * LADO))
    folha.save(os.path.join(destino, "desenhos.png"))
    for n in ICONES:
        q = contorno(encaixar(recortada(os.path.join(fotos, n + ".png")), LADO, LADO - 12), 2, TINTA)
        contorno(q, 3, FIO, 0.8).save(os.path.join(destino, n + ".png"))


if __name__ == "__main__":
    main()
