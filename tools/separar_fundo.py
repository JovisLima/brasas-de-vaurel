#!/usr/bin/env python3
"""Inimigos que só existem nas Fendas Profundas (Tripo, um arquivo por criatura): o mesmo preparo de separar_padrao.py.
Depois: tools/blender/fundo.py (esqueleto e animações) e tools/suavizar_detalhe.py (o meio-termo do estilo).

  python3 tools/separar_fundo.py <pasta com sineiro_afundado/ ... (o .obj e as texturas)> <saída> [nomes...]
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_padrao as padrao

noite, kit = padrao.noite, padrao.kit
ARQUIVO = {"sineiro_afundado": "fun_sineiro", "arrasta_corrente": "fun_arrasta", "isca_palida": "fun_isca",
           "porteiro_bronze": "fun_porteiro", "cicatriz": "fun_cicatriz", "coro_fundo": "fun_coro",
           "vaza_bronze": "fun_vaza", "sineta": "fun_sineta", "enguia": "fun_enguia", "revoada": "fun_revoada",
           "carcereiro": "fun_carcereiro", "vidreiro": "fun_vidreiro"}
# graus em volta do eixo de pé até a frente ficar em -Y no Blender
VOLTA = {n: 270 for n in ARQUIVO}
TRIS = {"sineiro_afundado": 7500, "arrasta_corrente": 9000, "isca_palida": 8000, "porteiro_bronze": 10000, "cicatriz": 7500, "coro_fundo": 8500,
        "vaza_bronze": 9000, "sineta": 4500, "enguia": 7500, "revoada": 4000, "carcereiro": 9500, "vidreiro": 14000}
# as bolhas de vidro vêm com casca por dentro e por fora: sem fechar numa só, a redução come o resto do corpo
CASCA = {"vidreiro": 0.0035}
# linha do meio vista de cima, do rabo ao focinho (ver separar_padrao.py)
padrao.LINHA = {}
padrao.CABECA = {}

if __name__ == "__main__":
    kit.assar = padrao.assar
    noite.ARQUIVO, noite.VOLTA, noite.TRIS, noite.CASCA = ARQUIVO, VOLTA, TRIS, CASCA
    noite.OLHOS, noite.ROSTO, noite.FUMACA = {}, {}, {}
    noite.AJUSTE = {n: padrao.endireitar for n in [*padrao.LINHA, *padrao.CABECA]}
    noite.separar(sys.argv[1], sys.argv[2], sys.argv[3:])
