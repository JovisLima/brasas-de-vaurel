#!/usr/bin/env python3
"""Separa o kit dos dois cajados do Mago (Tripo, exportado em OBJ com a textura de cor) nas peças do jogo:

- arm_cajado_aprendiz   galho de freixo torto, com ganchos na ponta e couro na pegada
- arm_cajado_triade     cabo escuro com coroa de chifres de bronze e um sininho

  python3 tools/separar_kit_cajados.py <modelo.obj> <textura de cor> [pasta de saída]

Mesmo caminho de tools/separar_kit_baluarte.py: cada um sai com a frente para +Z, a maior medida = 1, a base em y = 0 e
o cabo no meio, com uma textura só dele. O vão da ponta fica vazio: o orbe é do jogo e troca de cor com o elemento
(vfx_mago.gd, COROA). Os originais ficam em arte-tripo/kit-cajados, na pasta do projeto.
"""
import os
import sys
import tempfile

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pedras_leves import PASTA, Glb, compilar, passar
from separar_kit_baluarte import AJUSTES
from separar_kit_tripo import ilhas, ler_obj

# está do lado +Z do kit? -> nome e triângulos. O kit olha para +X, com os dois lado a lado em Z.
PECAS = {True: ("arm_cajado_aprendiz", 6000), False: ("arm_cajado_triade", 6500)}
GIRO = np.array([[0.0, 0, -1], [0, 1, 0], [1, 0, 0]])  # +X do kit vira +Z


def main():
    v, vt, vn, f = ler_obj(sys.argv[1])
    cor = Image.open(sys.argv[2]).convert("RGB")
    saida = sys.argv[3] if len(sys.argv) > 3 else PASTA
    vt[:, 1] = 1.0 - vt[:, 1]
    parte = ilhas(v, f)
    with tempfile.TemporaryDirectory() as tmp:
        nucleo = compilar(tmp)
        for k in np.unique(parte):
            t = f[parte == k]
            nome, tris = PECAS[bool(v[t[:, :, 0]][:, :, 2].mean() > 0.0)]
            c, ix = np.unique(t.reshape(-1, 3), axis=0, return_inverse=True)
            p = v[c[:, 0]] @ GIRO.T
            lo, hi = p.min(0), p.max(0)
            p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo).max()
            r = passar(p, vn[c[:, 2]] @ GIRO.T, vt[c[:, 1]], ix.astype("<i4").reshape(-1, 3), cor, None, ["tris=%d" % tris] + AJUSTES, nucleo, tmp)
            g = Glb()
            g.malha(nome, nome, "", *r[:4], False)
            g.gravar(os.path.join(saida, nome + ".glb"))
            print("%s: %s, %d KB" % (nome, r[4], os.path.getsize(os.path.join(saida, nome + ".glb")) // 1024))


if __name__ == "__main__":
    main()
