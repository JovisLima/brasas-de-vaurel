#!/usr/bin/env python3
"""Recorta as folhas de ícones do minimapa (Dreamina, fundo magenta liso) em assets/interface/mapa/<nome>.png.

Uso: python3 tools/recortar_icones_mapa.py <pasta com folha1.png, folha2.png e folha3.png> [raiz do projeto]
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

LADO = 96
# Fio claro em volta de tudo, para o ícone se destacar do chão escuro do mapa (px na imagem final).
FIO = 4
COR_FIO = (255, 240, 208)
FOLHAS = [
    ("folha1", 4, ["sino", "portao", "torre", "forja", "curtume", None, "bau", "acampamento", "ninho", None, "pilar",
                   "portal", "ruina", None, "quadro", "marco"]),
    ("folha2", 4, ["bicho", "montaria", "perdido", "caravana", "andante", "aqui", "perigo", "peca", None, None,
                   "serraria", "pedreira", "cozinha", "pilar_apagado", "balsa", None]),
    ("folha3", 2, ["conserto", "segredo", "melhoria", "fenda"]),
]
# Desenho estreito demais para se ler pequeno.
ALARGAR = {"fenda": 1.7}


def maior_parte(m):
    """Só os pedaços do desenho que pesam (tira farelo e lasca do vizinho na beirada da célula)."""
    im = Image.fromarray((m * 255).astype(np.uint8))
    partes = []
    while True:
        ys, xs = np.nonzero(np.asarray(im) == 255)
        if len(ys) == 0:
            break
        ImageDraw.floodfill(im, (int(xs[0]), int(ys[0])), 128)
        parte = np.asarray(im) == 128
        partes.append(parte)
        im.paste(0, mask=Image.fromarray((parte * 255).astype(np.uint8)))
    maior = max((p.sum() for p in partes), default=0)
    return np.logical_or.reduce([p for p in partes if p.sum() > 0.02 * maior] or [m])


def recortar(cel, alargar=1.0):
    a = np.asarray(cel.convert("RGB"), dtype=np.float32)
    borda = np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3), a[:, -8:].reshape(-1, 3)])
    fundo = np.median(borda, axis=0)
    dist = np.linalg.norm(a - fundo, axis=2)
    alfa = np.clip((dist - 30) / 45, 0, 1)
    bom = Image.fromarray((maior_parte(alfa > 0.4) * 255).astype(np.uint8))
    alfa *= np.asarray(bom.filter(ImageFilter.MaxFilter(5))) > 0
    # tira do contorno a cor do fundo que se misturou nele
    k = np.maximum(alfa, 0.05)[..., None]
    cor = np.clip((a - fundo * (1 - k)) / k, 0, 255)
    ys, xs = np.nonzero(alfa > 0.5)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    lado = int(max(y1 - y0, x1 - x0) * 1.04)
    im = Image.fromarray(np.dstack([cor, alfa * 255]).astype(np.uint8), "RGBA").crop((x0, y0, x1, y1))
    if alargar != 1.0:
        im = im.resize((int(im.width * alargar), im.height), Image.LANCZOS)
    q = Image.new("RGBA", (lado, lado), (40, 24, 16, 0))
    q.paste(im, ((lado - im.width) // 2, (lado - im.height) // 2))
    # reduz com a cor pesada pela transparência, para a beirada não clarear
    dentro = LADO - 2 * FIO - 2
    p = q.convert("RGBa").resize((dentro, dentro), Image.LANCZOS).convert("RGBA")
    icone = Image.new("RGBA", (LADO, LADO), COR_FIO + (0,))
    icone.paste(p, (FIO + 1, FIO + 1))
    volta = icone.getchannel("A").filter(ImageFilter.MaxFilter(2 * FIO - 1)).filter(ImageFilter.GaussianBlur(0.8))
    fio = Image.new("RGBA", (LADO, LADO), COR_FIO + (255,))
    fio.putalpha(volta)
    return Image.alpha_composite(fio, icone)


def main():
    pasta = sys.argv[1]
    raiz = sys.argv[2] if len(sys.argv) > 2 else "."
    destino = os.path.join(raiz, "assets/interface/mapa")
    os.makedirs(destino, exist_ok=True)
    for arq, n, nomes in FOLHAS:
        im = Image.open(os.path.join(pasta, arq + ".png")).convert("RGB")
        w = im.width / n
        h = im.height / n
        for i, nome in enumerate(nomes):
            if nome:
                x, y = (i % n) * w, (i // n) * h
                recortar(im.crop((round(x), round(y), round(x + w), round(y + h))), ALARGAR.get(nome, 1.0)).save(os.path.join(destino, nome + ".png"))


if __name__ == "__main__":
    main()
