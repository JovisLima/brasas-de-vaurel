#!/usr/bin/env python3
"""Pinta o rosto dos chefes sem elemento no aro de cobre dos ícones de elemento (os que ficam ao lado da barra de vida).

Uso: python3 tools/icones_chefes.py <pasta com os rostos de tests/assar_chefes.tscn> <icones-elementos-original.png> [raiz do projeto]
Grava assets/interface/icones/chefe_<tipo>.png (64 px) e, na pasta dos rostos, grande_<tipo>.png (512 px) para conferir.
A folha dos elementos fica em /mnt/project-files/arte-interface.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
from pintar_retratos import kuwahara  # noqa: E402

LADO = 512
# o medalhão da Terra na folha (1280x720): meio, raio de fora e raio do vão
MEIO, FORA, VAO = (638.5, 515.5), 148.0, 131.0
# tipo: cor da luz que sai de trás dele
CHEFES = {
    "capitao": (1.0, 0.5, 0.18),
    "sineiro_mor": (0.35, 0.6, 0.75),
    "isca_mae": (0.95, 0.75, 0.35),
    "porteiro_rei": (1.0, 0.32, 0.16),
    "cicatriz_velha": (1.0, 0.25, 0.2),
}


def raios(meio=(LADO - 1) / 2):
    y, x = np.mgrid[0:LADO, 0:LADO]
    return np.hypot(x - meio, y - meio) / (LADO / 2)


def degrau(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def borrar(a, r):
    return np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), dtype=np.float32) / 255


def medalhao(folha):
    """O aro da folha, com o vão limpo e escuro. Volta a cor, a transparência e onde o vão deixa ver o rosto."""
    r = FORA * 1.01
    aro = folha.crop((round(MEIO[0] - r), round(MEIO[1] - r), round(MEIO[0] + r), round(MEIO[1] + r))).convert("RGB")
    aro = np.asarray(aro.resize((LADO, LADO), Image.LANCZOS), dtype=np.float32) / 255
    d = raios() * r
    chao = np.array([0.16, 0.1, 0.07]) * (1 - np.clip(d / VAO, 0, 1) ** 1.5)[..., None] + np.array([0.035, 0.025, 0.022])
    vao = 1 - degrau(VAO - 2.5, VAO + 1.0, d)
    return aro * (1 - vao[..., None]) + chao * vao[..., None], 1 - degrau(FORA - 1.5, FORA + 0.5, d), vao


def rosto(im):
    """Pinceladas, cor mais viva e contorno escuro, para ler em 64 pixels."""
    im = im.convert("RGBA").resize((LADO, LADO), Image.LANCZOS)
    a = np.asarray(im, dtype=np.float32) / 255
    alfa = a[..., 3]
    # o fundo entra com a cor da beirada, senão a pincelada puxa preto para o contorno
    cor = a[..., :3]
    peso = borrar(alfa, 6)[..., None] + 1e-3
    cheio = np.stack([borrar(cor[..., i] * alfa, 6) for i in range(3)], axis=2) / peso
    cor = np.where(alfa[..., None] > 0.5, cor, np.clip(cheio, 0, 1))
    cor = kuwahara(cor.astype(np.float64), 2)
    cinza = (cor @ np.array([0.299, 0.587, 0.114]))[..., None]
    cor = np.clip(cinza + (cor - cinza) * 1.25, 0, 1)
    # as luzes do rosto ocupam a escala toda
    v = cinza[alfa > 0.5]
    lo, hi = np.percentile(v, 4), np.percentile(v, 99)
    cor = np.clip((cor - lo) / (hi * 1.1 - lo), 0, 1) ** 1.12
    beira = degrau(0.55, 1.0, borrar(alfa, 5))[..., None]
    return cor * (0.35 + 0.65 * beira), alfa


def icone(im, cor_luz, folha):
    quadro, fora, vao = medalhao(folha)
    cor, alfa = rosto(im)
    halo = borrar(borrar(alfa, 26), 22)[..., None] * vao[..., None]
    quadro = quadro + halo * np.array(cor_luz) * 0.34
    # o pescoço some no escuro do fundo
    y = np.linspace(0, 1, LADO)[:, None]
    some = alfa * vao * (1 - 0.75 * degrau(0.72, 0.97, y))
    out = quadro * (1 - some[..., None]) + cor * some[..., None]
    rgba = np.dstack([np.clip(out, 0, 1), fora])
    return Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA")


def main():
    pasta, folha = Path(sys.argv[1]), Image.open(sys.argv[2])
    raiz = Path(sys.argv[3] if len(sys.argv) > 3 else ".")
    for tipo, luz in CHEFES.items():
        origem = pasta / f"{tipo}.png"
        if not origem.exists():
            continue
        im = icone(Image.open(origem), luz, folha)
        im.save(pasta / f"grande_{tipo}.png")
        im.resize((64, 64), Image.LANCZOS).save(raiz / "assets/interface/icones" / f"chefe_{tipo}.png")
        print("ícone:", tipo)


if __name__ == "__main__":
    main()
