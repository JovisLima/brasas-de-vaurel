"""Caveira das terras perigosas (assets/interface/mapa/caveira.png): a do ícone "perigo", sem os ossos e em cor de osso,
para não confundir com a marca de perigo que os jogadores põem no mapa.

    python3 tools/icone_caveira.py
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

DE = "assets/interface/mapa/perigo.png"
PARA = "assets/interface/mapa/caveira.png"
LADO = 48  # aparece com uns 20 px: maior que isto, sem mipmaps, sai serrilhada

grande = Image.open(DE).convert("RGBA").resize((768, 768), Image.LANCZOS)
mascara = Image.new("L", grande.size, 0)
d = ImageDraw.Draw(mascara)
d.ellipse((168, 50, 602, 440), fill=255)
d.polygon([(178, 300), (188, 372), (262, 418), (270, 476), (322, 498), (432, 498), (488, 470), (500, 416), (576, 378), (592, 300)], fill=255)
# o que a elipse pegou dos ossos, dos dois lados do queixo
d.polygon([(168, 330), (188, 372), (262, 418), (262, 445), (168, 445)], fill=0)
d.polygon([(602, 330), (580, 376), (502, 416), (502, 445), (602, 445)], fill=0)

a = np.asarray(grande, np.float32) / 255.0
luz = np.clip((a[..., 0] * 0.6 + a[..., 1] * 0.9 - 0.12) / 0.75, 0.0, 1.0)[..., None]
escuro, osso = np.array([0.13, 0.07, 0.06]), np.array([1.0, 0.95, 0.82])
cor = escuro + (osso - escuro) * luz ** 0.8
alfa = np.asarray(mascara.filter(ImageFilter.GaussianBlur(2)), np.float32)[..., None] / 255.0
saida = Image.fromarray((np.concatenate([cor, alfa], 2) * 255).astype(np.uint8), "RGBA").crop((150, 32, 620, 502))
saida.resize((LADO, LADO), Image.LANCZOS).save(PARA)
