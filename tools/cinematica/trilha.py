#!/usr/bin/env python3
"""Monta assets/cinematica/abertura.ogg: a trilha única da cinemática de abertura.

Corta e mistura músicas e sons que já estão no jogo (todos CC0, ver CREDITOS.md de assets/musica e
assets/sons) com sinos, graves e estrondos sintetizados aqui, no tempo exato das cenas de
scripts/cinematica.gd. Mudou "dura" de alguma cena lá? Ajuste DURA abaixo e rode de novo:

    python3 tools/cinematica/trilha.py      (precisa de numpy e ffmpeg)
"""
import numpy as np
from mesa import RAIZ, TAXA, abrir, estilhacos, estrondo, gravar, ler, por, sino, subida, zumbido

SAIDA = RAIZ / "assets/cinematica/abertura.ogg"
DURA = [9.0, 7.0, 8.5, 9.5, 8.5, 8.5, 8.5, 14.0]  # segundos de cada cena, igual a CENAS em cinematica.gd
QUADROS = [0.35, 1.95, 3.55]  # entrada de cada colosso na página em quadrinhos
LOGO = 7.0  # segundo do logotipo dentro da última cena
C = [sum(DURA[:i]) for i in range(len(DURA) + 1)]  # começo de cada cena
FIM = C[-1]
abrir(FIM + 1.5)

# 1. O Sino-Mãe: música calma e duas badaladas inteiras (sol, a nota da música do dia)
por(ler("musica/dia.ogg", 0, C[1]), 0, 9, .3, .08, .25)
por(sino(98.0, 8), .5, -2, eco=.6)
por(sino(98.0, 7), 4.6, -5, eco=.6)
por(ler("sons/amb_passaros.ogg", 0, 9) if (RAIZ / "assets/sons/amb_passaros.ogg").exists() else np.zeros(10, np.float32), 0, -20, 1, 1)

# 2. A rachadura: a música corta no estouro, junto do clarão que abre a cena
b = C[1]
por(subida(1.4), b - 1.4, -6)
por(estrondo(4.5, 40), b, 3, eco=.7)
por(estilhacos(), b, -3, eco=.8)
por(sino(92.0, 6, True), b, 1, eco=.9)
por(ler("sons/estrondo.ogg", tom=.5), b + .05, 3, eco=.5)
for k, d in enumerate([1.5, 2.3, 2.9, 3.9]):  # os pedaços caindo longe
    por(estrondo(1.8, 55 - 4 * k), b + d, -11 - 1.5 * k, eco=.9)
por(zumbido(7.5, [49.0, 58.3]), b + .6, -2, 2.0, 2.5)

# 3. A névoa: tema da noite, vento e sussurros
por(ler("musica/noite.ogg", 53.5, DURA[2] + 1.4), C[2] - .4, 1, 1.2, 1.2, .1)
por(ler("sons/amb_vento.ogg", 2, 18), C[1] + 1.6, -5, 2, 3)
for k, d in enumerate([1.4, 3.1, 4.4, 5.9, 7.0]):
    por(ler("sons/sombra_%d.ogg" % (k % 2 + 1), tom=.6 - .04 * k), C[2] + d, -5, eco=.9)

# 4. Os colossos: tambores e uma pancada por quadro
por(np.concatenate([ler("musica/tambores.ogg")] * 2)[:int((DURA[3] + .2) * TAXA)], C[3], 0, .05, 1.0, .1)
por(zumbido(DURA[3] + .5, [43.65, 49.0]), C[3], 0, .3, 1)
for k, q in enumerate(QUADROS):
    q += .26
    por(estrondo(2.6, 50 - 5 * k), C[3] + q, 2, eco=.6)
    por(ler("sons/colosso_%d.ogg" % (k + 1), tom=.62), C[3] + q + .12, 5, eco=.8)
por(subida(1.3), C[4] - 1.7, -12, sai=.3)

# 5 e 6. O estilhaço e a vila: a música da primeira cena volta, agora mais cheia
por(ler("musica/dia.ogg", 54, DURA[4] + DURA[5] + .5), C[4], 6.5, 1.5, 1.2, .25)
por(ler("sons/amb_fogo.ogg", 3, 9), C[4], -12, 1.5, 2)
for d in [1.2, 1.9, 2.6, 4.2, 4.9, 5.6]:
    por(ler("sons/forja.ogg", tom=1.0 - .02 * (d % 1)), C[5] + d, -13, eco=.5)
por(sino(196.0, 6), C[5] + 6.6, -8, eco=.6)

# 7. O Silêncio: quase nada. Um grave, um coração e o vento
por(zumbido(DURA[6] + .8, [36.7, 38.9]), C[6] - .3, 3, 1.5, .5)
por(ler("sons/amb_vento.ogg", 20, 9), C[6], -11, 1.5, 1)
for d in np.arange(1.0, 7.6, 1.35):
    por(estrondo(.7, 42), C[6] + d, -9)
    por(estrondo(.6, 38), C[6] + d + .28, -13)
por(ler("sons/monstro_1.ogg", tom=.35), C[6] + 5.0, -4, eco=1)

# 8. O viajante: orquestra, e a parte forte dela entra com o logotipo e a badalada
por(ler("musica/colosso_eco.ogg", 18 - LOGO, DURA[7] + 1.0), C[7], 6, 1.5, 3.2, .12)
m = C[7] + LOGO
por(subida(1.6), m - 1.6, -9)
por(estrondo(4, 44), m, 0, eco=.6)
por(sino(130.8, 8), m, 1, eco=.7)
por(sino(130.8, 5), m + 4.2, -4, eco=.7)

gravar(SAIDA)
print("trilha: %.1f s em %s" % (FIM, SAIDA))
