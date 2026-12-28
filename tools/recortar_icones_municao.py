#!/usr/bin/env python3
"""Recorta a folha da munição das torres (3x3, fundo magenta liso) nas fotos da vitrine, nos ícones do estoque e no aviso
de torre sem munição.

Uso: python3 tools/recortar_icones_municao.py <folha_municao_v1.png> [raiz do projeto]
Gera assets/interface/vitrine/mun_<id>.png (sem fundo), assets/interface/icones/mun_<id>.png (no aro de cobre dos outros
materiais) e assets/interface/mapa/municao.png. A folha (ElevenLabs) fica em /mnt/project-files/arte-interface/icones-municao.
"""
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from recortar_icones_arvore import disco  # noqa: E402
from recortar_icones_mapa import maior_parte, recortar  # noqa: E402

NOMES = ["comum", "fogo", "gelo", "agua", "raio", "terra", "sombra", "aviso", None]
VITRINE = 224


def solto(cel, tira_rosa=True):
    """O objeto sem o fundo, centrado num quadrado, sem a cor do fundo que vazou no contorno."""
    a = np.asarray(cel.convert("RGB"), dtype=np.float32)
    fundo = np.median(a[:6].reshape(-1, 3), axis=0)
    # o fundo é rosa puro: pouco verde, com vermelho e azul altos e iguais
    alfa = np.clip((np.linalg.norm(a - fundo, axis=2) - 45) / 75, 0, 1)
    dentro = Image.fromarray((maior_parte(alfa > 0.4) * 255).astype(np.uint8))
    alfa *= np.asarray(dentro.filter(ImageFilter.MaxFilter(5))) > 0
    # um ponto para dentro: a beirada mais de fora é quase só fundo
    alfa = np.asarray(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)), dtype=np.float32) / 255
    k = np.maximum(alfa, 0.08)[..., None]
    cor = np.clip((a - fundo * (1 - k)) / k, 0, 255)
    # na beirada, o que sobrou de rosa vira cinza
    beira = np.asarray(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(7))) < 250
    rosa = tira_rosa * np.clip(np.minimum(cor[..., 0], cor[..., 2]) - cor[..., 1], 0, None) * beira
    cor[..., 0] -= rosa
    cor[..., 2] -= rosa
    ys, xs = np.nonzero(alfa > 0.5)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    peca = Image.fromarray(np.dstack([cor, alfa * 255]).astype(np.uint8), "RGBA").crop((x0, y0, x1, y1))
    lado = int(max(peca.size) * 1.06)
    q = Image.new("RGBA", (lado, lado), (40, 24, 16, 0))
    q.paste(peca, ((lado - peca.width) // 2, (lado - peca.height) // 2))
    return q


def menor(im, lado):
    return im.convert("RGBa").resize((lado, lado), Image.LANCZOS).convert("RGBA")


def no_aro(peca, icones):
    aro = icones.crop((1075 - 130, 132 - 130, 1075 + 130, 132 + 130)).convert("RGBA")
    dentro = Image.new("RGBA", (260, 260), (22, 15, 12, 255))
    dentro.alpha_composite(menor(peca, 186), (37, 37))
    aro.paste(dentro, (0, 0), disco(260, 106))
    aro.putalpha(disco(260, 125))
    return menor(aro, 64)


def main():
    folha = Image.open(sys.argv[1]).convert("RGB")
    raiz = sys.argv[2] if len(sys.argv) > 2 else "."
    arte = os.path.join(raiz, "assets/interface")
    icones = Image.open(os.path.join(arte, "originais/icones.png")).convert("RGB")
    w, h = folha.width / 3, folha.height / 3
    for i, nome in enumerate(NOMES):
        if nome is None:
            continue
        cel = folha.crop((round(i % 3 * w), round(i // 3 * h), round((i % 3 + 1) * w), round((i // 3 + 1) * h)))
        if nome == "aviso":
            recortar(cel).save(os.path.join(arte, "mapa/municao.png"))
            continue
        peca = solto(cel, nome != "sombra")  # a luz roxa dela não é sobra do fundo
        menor(peca, VITRINE).save(os.path.join(arte, "vitrine/mun_%s.png" % nome))
        no_aro(peca, icones).save(os.path.join(arte, "icones/mun_%s.png" % nome))


if __name__ == "__main__":
    main()
