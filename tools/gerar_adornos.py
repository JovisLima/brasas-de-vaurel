#!/usr/bin/env python3
"""Bigodes, barbas e adornos do personagem, feitos por código e medidos na pele de cada corpo (masculino e feminino).

Uso: python3 tools/gerar_adornos.py <pasta de saída> [ids...]
Depois: ADORNOS=<pasta> godot --headless --path . res://tests/assar_adornos.tscn  (grava as malhas com os ossos do
corpo em assets/modelos/tripo/adornos/). Peça nova: uma função com @peca("id") em tools/adornos_pelos.py (pelos) ou
tools/adornos_pecas.py (o resto) e uma linha em scripts/adornos.gd.

Cada bigode e barba sai em duas versões: a cheia, para o lobby e as prévias, e a "_leve", para a partida.

Matérias (os materiais estão em scripts/adornos.gd): "pelo" (cor do cabelo), "metal" (cor do metal escolhido),
"pano" (cor da tinta escolhida), "fixo" (cor do próprio vértice), "gema" (âmbar com brilho) e "vidro" (lentes).
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import adornos_pecas  # noqa: E402,F401
import adornos_pelos  # noqa: E402,F401
from adornos_base import CORPOS, PECAS, Rosto  # noqa: E402


def main():
    saida = sys.argv[1]
    so = sys.argv[2:]
    os.makedirs(saida, exist_ok=True)
    for nome in CORPOS:
        r = Rosto(nome)
        for id_, f in PECAS.items():
            if so and not any(id_.startswith(s) for s in so):
                continue
            tris = f(r).encolher(r).gravar(os.path.join(saida, "%s__%s.bin" % (nome, id_)))
            leve = ""
            if id_.startswith(("bigode", "barba")):  # as outras peças, o assar_adornos simplifica
                adornos_pelos.LEVE[0] = True
                leve = ", leve %d" % f(r).encolher(r).gravar(os.path.join(saida, "%s__%s_leve.bin" % (nome, id_)))
                adornos_pelos.LEVE[0] = False
            print(nome, id_, tris, "triângulos" + leve, flush=True)


if __name__ == "__main__":
    main()
