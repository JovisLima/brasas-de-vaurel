#!/usr/bin/env python3
"""Separa o kit de armas do Baluarte (Tripo, exportado em OBJ com a textura de cor) nas quatro peças do jogo:

- arm_escudo_vigia   escudo de ferro com um sino no meio
- arm_escudo_ambar   escudo com um cristal de âmbar, para as armas raras e lendárias
- arm_espada_vigia   espada simples de ferro
- arm_espada_sal     espada com cristais de sal nos fios

  python3 tools/separar_kit_baluarte.py <modelo.obj> <textura de cor> [pasta de saída]

O kit vem com as quatro numa malha e numa textura só. Cada uma sai no formato dos outros modelos (frente para +Z, maior
medida = 1, base em y = 0, centrada) e no peso das outras armas: uns 6 mil triângulos e uma textura só dela. Quem reduz e
passa a pintura para a folha nova é o núcleo de tools/pedras_leves.py. Precisa de g++, numpy e Pillow. Os originais
ficam em arte-tripo/kit-baluarte, na pasta do projeto.
"""
import os
import sys
import tempfile

import numpy as np
from PIL import Image

from pedras_leves import PASTA, Glb, compilar, passar
from separar_kit_tripo import ilhas, ler_obj

# (está em cima?, está do lado +Z do kit?) -> nome, triângulos e quanto a peça gira em volta de Y para a frente ficar
# reta em +Z: o kit olha para +X, com cada peça um pouco virada (medido pela simetria dela)
PECAS = {(True, True): ("arm_escudo_vigia", 6500, -115.5), (True, False): ("arm_escudo_ambar", 6500, -70.0),
         (False, True): ("arm_espada_vigia", 5000, -103.0), (False, False): ("arm_espada_sal", 6500, -88.0)}
# a pintura já traz as quinas claras e as frestas escuras
AJUSTES = ["borda=0", "fresta=0", "oclusao=0", "fundo=1"]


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
            q = v[t[:, :, 0]].reshape(-1, 3)
            nome, tris, graus = PECAS[(bool(q[:, 1].mean() > 0.56), bool(q[:, 2].mean() > 0.0))]
            a = np.radians(graus)
            giro = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
            c, ix = np.unique(t.reshape(-1, 3), axis=0, return_inverse=True)
            p = v[c[:, 0]] @ giro.T
            lo, hi = p.min(0), p.max(0)
            p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo).max()
            r = passar(p, vn[c[:, 2]] @ giro.T, vt[c[:, 1]], ix.astype("<i4").reshape(-1, 3), cor, None, ["tris=%d" % tris] + AJUSTES, nucleo, tmp)
            g = Glb()
            g.malha(nome, nome, "", *r[:4], False)
            g.gravar(os.path.join(saida, nome + ".glb"))
            print("%s: %s, %d KB" % (nome, r[4], os.path.getsize(os.path.join(saida, nome + ".glb")) // 1024))


if __name__ == "__main__":
    main()
