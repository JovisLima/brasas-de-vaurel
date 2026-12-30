#!/usr/bin/env python3
"""Faz a frente de uma cena da cinemática com o colosso do jogo, sem gerador de imagem: dá pinceladas à foto dele em pose
(tests/posar_colosso.tscn), põe o ar da cena entre ele e a câmera e some com o corpo dentro da névoa.

    python3 tools/cinematica/pintar_colosso.py <foto.png> <cena> [previa.jpg]      (precisa de Pillow e numpy)

A foto já vem no enquadramento da pintura (as poses estão em tools/cinematica/poses/). O fundo da cena não muda. Corpo novo de
um colosso: fotografar de novo com a mesma pose e rodar isto.
"""
import pathlib
import sys
import numpy as np
from PIL import Image, ImageFilter

ARTE = pathlib.Path(__file__).resolve().parents[2] / "assets/cinematica"
# "some": alturas entre as quais o corpo entra na névoa; "ar": de que altura para baixo o ar da cena o cobre, e quanto;
# "pincel": raio das pinceladas (pixels) e quanto delas entra; "luz": quanto da cor da foto fica (vermelho, verde, azul);
# "banco": a névoa pintada que tapa os pés dele: de que canto do fundo ela é copiada (x0, y0, x1, y1) e para onde vai (x, y)
CENAS = {
    "07_silencio": {"some": (0.405, 0.448), "ar": (0.16, 0.46, 0.42), "ar_geral": 0.05, "pincel": (4, 0.75), "luz": (0.82, 0.88, 0.90),
                    "banco": ((1760, 640, 2380, 800), (1240, 546))},
    "04a_carapacu": {"some": (0.77, 0.835), "ar": (0.35, 0.82, 0.32), "ar_geral": 0.03, "pincel": (5, 0.75), "luz": (0.90, 0.94, 1.0)},
    "04b_tecelao": {"some": (0.535, 0.59), "ar": (0.22, 0.58, 0.45), "ar_geral": 0.07, "pincel": (5, 0.75), "luz": (0.82, 0.80, 0.84)},
    "04c_arauto": {"some": (0.755, 0.82), "ar": (0.40, 0.80, 0.34), "ar_geral": 0.03, "pincel": (5, 0.75), "luz": (0.86, 0.80, 0.74)},
}


def pincelar(im, raio):
    """Kuwahara de oito lados, a mesma ideia do cine_quadro.gdshader: a cor escorre em manchas que respeitam o contorno."""
    alto, largo = im.shape[:2]
    y, x = np.mgrid[-raio:raio + 1, -raio:raio + 1].astype(np.float32)
    longe = np.hypot(x, y)
    angulo = np.arctan2(y, x)
    folga = raio + 1
    cheia = np.pad(im, ((folga, folga), (folga, folga), (0, 0)), mode="edge")
    forma = cheia.shape[:2]
    trans = np.fft.rfft2(cheia, axes=(0, 1))
    trans2 = np.fft.rfft2(cheia ** 2, axes=(0, 1))
    total = np.zeros_like(im)
    peso = np.zeros((alto, largo, 1), np.float32)
    for k in range(8):
        desvio = np.abs((angulo - k * np.pi / 4 + np.pi) % (2 * np.pi) - np.pi)
        fatia = np.where(longe < 0.5, 1.0, np.clip(1.4 - desvio / (np.pi / 8), 0, 1)) * np.exp(-(longe / raio) ** 2 * 1.6) * (longe <= raio)
        nucleo = np.zeros(forma, np.float32)
        nucleo[:2 * raio + 1, :2 * raio + 1] = fatia / fatia.sum()
        nucleo = np.roll(nucleo, (-raio, -raio), (0, 1))
        f = np.conj(np.fft.rfft2(nucleo))[..., None]
        media = np.fft.irfft2(trans * f, s=forma, axes=(0, 1))[folga:-folga, folga:-folga].astype(np.float32)
        quad = np.fft.irfft2(trans2 * f, s=forma, axes=(0, 1))[folga:-folga, folga:-folga].astype(np.float32)
        varia = np.maximum(quad - media ** 2, 0).sum(-1, keepdims=True)
        p = 1.0 / (1.0 + (varia * 700.0) ** 2.5)
        total += media * p
        peso += p
    return total / np.maximum(peso, 1e-6)


def nuvens(alto, largo, semente=7):
    """Ruído em camadas, de 0 a 1, mais largo do que alto, como faixas de névoa."""
    rng = np.random.default_rng(semente)
    soma = np.zeros((alto, largo), np.float32)
    for i, forca in enumerate((1.0, 0.6, 0.35, 0.2)):
        n = 4 * 2 ** i
        grade = Image.fromarray((rng.random((n * 2, n * 2)) * 255).astype(np.uint8)).resize((largo, alto), Image.BICUBIC)
        soma += np.asarray(grade, np.float32) / 255 * forca
    return (soma - soma.min()) / (soma.max() - soma.min())


def main():
    cena = sys.argv[2]
    c = CENAS[cena]
    fundo = Image.open(ARTE / f"{cena}_fundo.webp").convert("RGB")
    foto = np.asarray(Image.open(sys.argv[1]).convert("RGBA").resize(fundo.size, Image.LANCZOS), np.float32) / 255
    alfa = foto[..., 3:]
    # a cor entra multiplicada pelo recorte: senão o preto de fora suja a borda da pincelada
    junto = np.dstack([foto[..., :3] * alfa, alfa])
    raio, quanto = c["pincel"]
    junto = pincelar(junto, raio) * quanto + junto * (1 - quanto)
    alfa = np.clip(junto[..., 3], 0, 1)
    cor = np.clip(junto[..., :3] / np.maximum(junto[..., 3:], 1e-3), 0, 1)
    brilho = np.clip((cor.max(-1) - 0.62) / 0.25, 0, 1)[..., None]  # olhos, veias e contorno da lua ficam como estão
    cor *= np.array(c["luz"], np.float32) * (1 - brilho) + brilho

    alto, largo = alfa.shape
    y = np.linspace(0, 1, alto, dtype=np.float32)[:, None]
    ruido = nuvens(alto, largo)
    ar = np.asarray(fundo.filter(ImageFilter.GaussianBlur(largo / 40)), np.float32) / 255
    de, ate, quanto = c["ar"]
    veu = np.clip((y - de) / (ate - de), 0, 1) ** 1.6 * quanto * (0.7 + 0.6 * ruido) + c["ar_geral"]
    veu = np.clip(veu, 0, 1)[..., None] * (1 - brilho * 0.6)
    cor = cor * (1 - veu) + ar * veu
    y0, y1 = c["some"]
    some = np.clip((y + (ruido - 0.5) * 0.05 - y0) / (y1 - y0), 0, 1)
    alfa = alfa * (1 - some * some * (3 - 2 * some))
    if "banco" in c:
        de, (x, y) = c["banco"]
        nevoa = np.asarray(fundo.crop(de), np.float32) / 255
        h, w = nevoa.shape[:2]
        v, u = np.mgrid[0:h, 0:w].astype(np.float32)
        beira = 1 - np.hypot((u / w - 0.5) * 2, (v / h - 0.5) * 2)
        cobre = np.clip((beira + (ruido[y:y + h, x:x + w] - 0.5) * 0.7) / 0.55, 0, 1)
        cobre = (cobre * cobre * (3 - 2 * cobre) * np.clip(beira / 0.12, 0, 1))[..., None]
        a = alfa[y:y + h, x:x + w, None]
        novo = cobre + a * (1 - cobre)
        cor[y:y + h, x:x + w] = (nevoa * cobre + cor[y:y + h, x:x + w] * a * (1 - cobre)) / np.maximum(novo, 1e-4)
        alfa[y:y + h, x:x + w] = novo[..., 0]
    alfa = np.where(alfa < 0.012, 0, alfa)

    frente = Image.fromarray((np.dstack([cor, alfa]) * 255).round().astype(np.uint8), "RGBA")
    frente.save(ARTE / f"{cena}_frente.webp", quality=90, method=6)
    print(cena, "cobre %.0f%% da pintura" % (alfa.mean() * 100))
    if len(sys.argv) > 3:
        tudo = fundo.convert("RGBA")
        tudo.alpha_composite(frente)
        tudo.convert("RGB").save(sys.argv[3], quality=93)


if __name__ == "__main__":
    main()
