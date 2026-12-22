#!/usr/bin/env python3
"""Desenha o cursor do jogo (lâmina de brasa com cabo de bronze) em 32 e 48 px, normal e "sobre botão".
Saída: assets/interface/cursor_<normal|mao>_<32|48>.png. A ponta fica em (1, 1) px do canto."""
import os

from PIL import Image, ImageDraw, ImageFilter

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "interface")
N = 512


def desenhar(aceso):
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # silhueta de seta: fácil de achar na tela; a metade de baixo escurece como o gume de uma lâmina
    ponta = (26, 26)
    corpo = [ponta, (366, 196), (232, 232), (196, 366)]
    cabo = [(222, 222), (262, 192), (432, 362), (362, 432), (192, 262)]
    escuro = (28, 16, 14, 255)
    d.line(corpo + [ponta, corpo[1]], fill=escuro, width=52, joint="curve")
    d.line(cabo + cabo[:2], fill=escuro, width=44, joint="curve")
    d.polygon(cabo, fill=(120, 74, 40, 255))
    d.line([(236, 214), (404, 382)], fill=(176, 118, 62, 255), width=22)
    d.ellipse([352, 352, 446, 446], fill=escuro)
    d.ellipse([368, 368, 430, 430], fill=(255, 170, 70, 255) if aceso else (196, 134, 70, 255))
    claro, sombra = ((255, 214, 130, 255), (255, 128, 40, 255)) if aceso else ((246, 230, 204, 255), (214, 150, 92, 255))
    d.polygon([ponta, corpo[1], corpo[2]], fill=claro)
    d.polygon([ponta, corpo[2], corpo[3]], fill=sombra)
    if aceso:
        brilho = Image.new("RGBA", (N, N), (255, 120, 30, 0))
        a = im.getchannel("A").filter(ImageFilter.GaussianBlur(26)).point(lambda x: int(x * 0.55))
        brilho.putalpha(a)
        im = Image.alpha_composite(brilho, im)
    return im


for nome, aceso in (("normal", False), ("mao", True)):
    grande = desenhar(aceso)
    for t in (32, 48):
        grande.resize((t, t), Image.LANCZOS).save(os.path.join(SAIDA, f"cursor_{nome}_{t}.png"))
