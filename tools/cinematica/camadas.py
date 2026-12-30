#!/usr/bin/env python3
"""Recorta as pinturas da cinemática e grava as camadas em assets/cinematica.

Entrada: pasta com <cena>.png (a pintura inteira), <cena>_fundo.png (sem o assunto) e <cena>_frente.png (só o
assunto, sobre magenta ou verde liso). A frente dá o recorte; a cor vem da pintura inteira, que não tem reflexo do
fundo liso (menos em COR_PROPRIA, onde o gerador mudou o desenho). Os RETOQUES apagam o que ele inventou. As de SEM_FRENTE
(os quadros i*, do mosaico da Irmã Calada, têm uma) entram inteiras, como fundo.
A 07_silencio não está na lista: a frente dela é o colosso do jogo, feita por pintar_colosso.py.

    python3 tools/cinematica/camadas.py <pasta das pinturas> [cena ...]      (precisa de Pillow e numpy)
"""
import pathlib
import sys
import numpy as np
from PIL import Image, ImageFilter

SAIDA = pathlib.Path(__file__).resolve().parents[2] / "assets/cinematica"
CENAS = ["01_sino_mae", "02_rachadura", "03_nevoa", "04a_carapacu", "04b_tecelao", "04c_arauto", "05_estilhaco", "06_vila", "08_viajante",
         "i1_ordem", "i2_alvorem", "i3_gesto", "i4_confronto"]
SEM_FRENTE = ["i4_confronto"]
# retângulos (x0, y0, x1, y1), em pixels da pintura, apagados da frente
RETOQUES = {
    "01_sino_mae": [(1235, 960, 1300, 1040), (1395, 1005, 1450, 1085)],
    "06_vila": [(1236, 800, 1358, 1175)],
}
# (y0, y1, x0, x1) em frações: a frente some aos poucos entre as duas alturas, só entre x0 e x1, para os pés
# entrarem na neve
DESBOTE = {"04a_carapacu": (0.70, 0.84, 0, 1), "04b_tecelao": (0.50, 0.62, 0, 1)}
COR_PROPRIA = ["02_rachadura", "04a_carapacu"]


def recortar(caminho, retoques, desbote, inteira):
    im = Image.open(caminho).convert("RGB")
    a = np.asarray(im).astype(np.float32)
    borda = np.concatenate([a[:12].reshape(-1, 3), a[:, :12].reshape(-1, 3), a[:, -12:].reshape(-1, 3)])
    verde = np.median(borda[:, 1] - np.maximum(borda[:, 0], borda[:, 2])) > 0
    # só os pixels de borda que são mesmo da cor chapada entram na medida
    croma = borda[:, 1] - np.maximum(borda[:, 0], borda[:, 2]) if verde else np.minimum(borda[:, 0], borda[:, 2]) - borda[:, 1]
    chave = np.median(borda[croma > 90], 0)
    forca = a[..., 1] - np.maximum(a[..., 0], a[..., 2]) if verde else np.minimum(a[..., 0], a[..., 2]) - a[..., 1]
    cheio = chave[1] - max(chave[0], chave[2]) if verde else min(chave[0], chave[2]) - chave[1]
    alfa = np.clip(1.0 - (forca / cheio - 0.10) / 0.62, 0, 1)
    # tira da cor o que é reflexo do fundo
    cor = (a - (1 - alfa[..., None]) * chave) / np.maximum(alfa[..., None], 0.05)
    cor = np.clip(cor, 0, 255)
    if verde:
        cor[..., 1] = np.minimum(cor[..., 1], cor[..., 0] * 0.8 + cor[..., 2] * 0.2)  # bronze: o verde nunca passa do vermelho
    else:
        sobra = np.clip(np.minimum(cor[..., 0], cor[..., 2]) - cor[..., 1] * 1.12, 0, None)
        perto = np.asarray(Image.fromarray(((alfa < 0.98) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(9))) > 0
        for c in (0, 2):
            cor[..., c] -= sobra * perto
    if inteira is not None:
        cor = np.asarray(inteira)
    alfa = np.asarray(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))).copy()
    for x0, y0, x1, y1 in retoques:
        alfa[y0:y1, x0:x1] = 0
    if desbote:
        y0, y1, x0, x1 = desbote
        y = np.linspace(0, 1, alfa.shape[0], dtype=np.float32)
        x = np.linspace(0, 1, alfa.shape[1], dtype=np.float32)
        faixa = np.clip((x - x0) / 0.03 + 1, 0, 1) * np.clip((x1 - x) / 0.03 + 1, 0, 1)
        some = np.clip((y - y0) / (y1 - y0), 0, 1)
        alfa = (alfa * (1 - some[:, None] * faixa[None])).astype(np.uint8)
    print(caminho.name, "verde" if verde else "magenta", chave.astype(int).tolist(), "cobre %.0f%%" % (alfa.mean() / 2.55))
    return Image.fromarray(np.dstack([cor.astype(np.uint8), alfa]), "RGBA")


def main():
    pasta = pathlib.Path(sys.argv[1])
    SAIDA.mkdir(parents=True, exist_ok=True)
    for cena in sys.argv[2:] or CENAS:
        if cena in SEM_FRENTE:
            Image.open(pasta / f"{cena}.png").convert("RGB").save(SAIDA / f"{cena}_fundo.webp", quality=88, method=4)
            continue
        Image.open(pasta / f"{cena}_fundo.png").convert("RGB").save(SAIDA / f"{cena}_fundo.webp", quality=88, method=4)
        inteira = None if cena in COR_PROPRIA else Image.open(pasta / f"{cena}.png").convert("RGB")
        recortar(pasta / f"{cena}_frente.png", RETOQUES.get(cena, []), DESBOTE.get(cena), inteira).save(SAIDA / f"{cena}_frente.webp", quality=88, method=4)


if __name__ == "__main__":
    main()
