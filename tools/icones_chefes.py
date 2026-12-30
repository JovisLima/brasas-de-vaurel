#!/usr/bin/env python3
"""Pinta o rosto dos chefes no aro de cobre dos ícones de elemento: é o que fica ao lado da barra de vida.

Uso: python3 tools/icones_chefes.py <pasta com os rostos de tests/assar_chefes.tscn> <icones-elementos-original.png> [raiz do projeto]
Grava assets/interface/icones/chefe_<tipo>.png (128 px) e, na pasta dos rostos, grande_<tipo>.png (512 px) para conferir.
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
# cor da luz que sai de trás de cada um
CHEFES = {
    "capitao": (1.0, 0.5, 0.18),
    "sineiro_mor": (0.35, 0.6, 0.75),
    "isca_mae": (0.95, 0.75, 0.35),
    "porteiro_rei": (1.0, 0.32, 0.16),
    "cicatriz_velha": (1.0, 0.25, 0.2),
    "carapacu": (0.45, 0.75, 0.95),
    "tecelao": (1.0, 0.5, 0.18),
    "mae_lodo": (0.55, 0.75, 0.35),
    "eco": (1.0, 0.5, 0.2),
    "sentinela": (1.0, 0.7, 0.3),
    "arauto": (1.0, 0.55, 0.2),
    "silencio": (0.6, 0.35, 1.0),
    "irma_calada": (0.75, 0.6, 0.85),
    "bruto_elite": (1.0, 0.42, 0.14),
    "guardiao": (0.65, 0.42, 1.0),
    "besouro_raiz": (0.7, 0.6, 0.25),
    "escoria": (1.0, 0.5, 0.15),
    "escorpiao_sal": (0.5, 0.65, 1.0),
    "sapo_badalo": (0.4, 0.75, 0.55),
}
# os colossos que o tempo do dia veste (Elementos.NOME_VARIANTE): ganham também chefe_<tipo>_<elemento>.png
VESTEM = ("carapacu", "tecelao", "mae_lodo", "eco", "sentinela", "arauto")
# por elemento, a carne no escuro e no claro (CARNE em scripts/pele_elemental.gd, mais viva) e a luz (Elementos.PALETAS)
ELEMENTOS = {
    "fogo": ((0.08, 0.02, 0.02), (1.0, 0.5, 0.2), (1.0, 0.6, 0.12)),
    "gelo": ((0.03, 0.15, 0.3), (0.74, 0.93, 1.0), (0.55, 0.92, 1.0)),
    "agua": ((0.01, 0.07, 0.16), (0.2, 0.62, 0.78), (0.2, 0.75, 1.0)),
    "raio": ((0.04, 0.04, 0.12), (0.52, 0.54, 0.8), (1.0, 0.9, 0.45)),
    "terra": ((0.1, 0.06, 0.03), (0.8, 0.6, 0.36), (1.0, 0.75, 0.3)),
    "sombra": ((0.03, 0.01, 0.07), (0.44, 0.32, 0.68), (0.8, 0.4, 1.0)),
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
    """Pinceladas, cor mais viva e contorno escuro, para ler pequeno na tela."""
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


def vestir(im, cor, elemento):
    """O mesmo rosto com a carne do elemento; o que é aceso nele (olhos, rachaduras) passa a ter a luz do elemento."""
    escuro, claro, luz = (np.array(c) for c in ELEMENTOS[elemento])
    foto = np.asarray(im.convert("RGB").resize((LADO, LADO), Image.LANCZOS), dtype=np.float32) / 255
    alto, baixo = foto.max(axis=2), foto.min(axis=2)
    aceso = degrau(0.9, 1.0, alto) * np.maximum(degrau(0.4, 0.6, (alto - baixo) / (alto + 1e-3)), degrau(0.9, 0.97, baixo))
    aceso = np.clip(borrar(aceso, 2) * 1.6, 0, 1)[..., None]
    cinza = (cor @ np.array([0.299, 0.587, 0.114]))[..., None]
    carne = escuro + (claro - escuro) * np.clip(cinza * 1.4, 0, 1) ** 1.2
    carne = carne * 0.86 + cor * 0.14
    quente = luz + (1 - luz) * np.clip(cinza * 1.6 - 0.7, 0, 1) * 0.7
    brilho = borrar(aceso[..., 0], 14)[..., None] * luz * 0.55
    return np.clip(carne * (1 - aceso) + quente * aceso + brilho, 0, 1)


def icone(im, folha, tipo, elemento=""):
    quadro, fora, vao = medalhao(folha)
    cor, alfa = rosto(im)
    cor_luz = CHEFES[tipo]
    if elemento:
        cor, cor_luz = vestir(im, cor, elemento), ELEMENTOS[elemento][2]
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
    for tipo in CHEFES:
        if not (pasta / f"{tipo}.png").exists():
            continue
        im = Image.open(pasta / f"{tipo}.png")
        for el in ["", *ELEMENTOS] if tipo in VESTEM else [""]:
            nome = f"{tipo}_{el}" if el else tipo
            pronto = icone(im, folha, tipo, el)
            pronto.save(pasta / f"grande_{nome}.png")
            pronto.resize((128, 128), Image.LANCZOS).save(raiz / "assets/interface/icones" / f"chefe_{nome}.png")
            print("ícone:", nome)


if __name__ == "__main__":
    main()
