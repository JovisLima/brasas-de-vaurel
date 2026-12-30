#!/usr/bin/env python3
"""Prepara as texturas dos modelos do Tripo para o build Windows e para testes com imagem na nuvem.

Os .import não vão para o git, então cada máquina começa com as texturas soltas (sem compressão de placa de
vídeo): são uns 6,7 GB de memória de vídeo. Este script pede compressão e limita o lado a 1024 px, e apaga do
cache só o que mudou; depois é preciso importar de novo (godot --headless --path . --import).

Os colossos (col_*) ficam de fora do limite: tamanho cheio e compressão de alta qualidade (BC7), porque a tela
da luta é deles. Chão, runas, teias e fissuras não passam por aqui (ficam em assets/texturas e assets/efeitos). As construções (NITIDAS) ficam em até 2048.

Uso: python3 tools/texturas_do_build.py [--conferir]
"""
import glob
import os
import re
import sys

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
LIMITE = 1024
CHEIAS = ("col_",)
# Construção: 2048. A 1024 telhado, torre e muro ficavam desfocados na câmera do jogo (usuário, 29/12/2026). Cada
# pintura passa de 0,7 para 2,7 MB de memória de vídeo.
NITIDAS = ("vil_", "acp_", "ag_", "cz_", "are_", "ru_", "ruined_", "broken_", "lg_pier", "lg_coluna", "mar_", "trv_barca")


def quer(nome: str) -> dict:
    cheia = nome.startswith(CHEIAS)
    return {
        "compress/mode": "2",
        "compress/high_quality": "true" if cheia else "false",
        "process/size_limit": "0" if cheia else str(2048 if nome.startswith(NITIDAS) else LIMITE),
    }


def main() -> int:
    so_conferir = "--conferir" in sys.argv
    mudou = 0
    for caminho in sorted(glob.glob(os.path.join(RAIZ, "assets/modelos/tripo/**/*.jpg.import"), recursive=True)):
        nome = os.path.basename(caminho)[: -len(".import")]
        texto = open(caminho, encoding="utf-8").read()
        novo = texto
        pedidos = quer(nome)
        if "/conjuntos/" in caminho:  # visuais.gd: soltas, não vêm de um .glb, então ninguém pede os mipmaps delas
            pedidos["mipmaps/generate"] = "true"
        for chave, valor in pedidos.items():
            novo = re.sub(r"(?m)^%s=.*$" % re.escape(chave), "%s=%s" % (chave, valor), novo)
        if novo == texto:
            continue
        mudou += 1
        if so_conferir:
            continue
        open(caminho, "w", encoding="utf-8").write(novo)
        for velho in glob.glob(os.path.join(RAIZ, ".godot/imported", glob.escape(nome) + "-*")):
            os.remove(velho)
    print("%d texturas %s" % (mudou, "por preparar" if so_conferir else "preparadas; agora importe de novo"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
