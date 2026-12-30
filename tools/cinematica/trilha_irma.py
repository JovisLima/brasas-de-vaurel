#!/usr/bin/env python3
"""Monta assets/cinematica/irma.ogg: a trilha do mosaico da Irmã Calada, no tempo de scripts/mosaico.gd.

A vila some aos poucos do som, como na luta com ela: o fogo das torres se apaga, o sino de Alvorém é cortado no meio de
uma badalada, sobra um coração, e só o Sino-Brasa volta a tocar no último quadro. Os sons são os do jogo (CC0, ver
assets/sons/CREDITOS.md). Mudou um tempo de QUADROS lá? Ajuste aqui e rode de novo:

    python3 tools/cinematica/trilha_irma.py      (precisa de numpy e ffmpeg)
"""
import numpy as np
from mesa import RAIZ, TAXA, abrir, estrondo, filtrar, gravar, ler, por, sino, subida, zumbido

SAIDA = RAIZ / "assets/cinematica/irma.ogg"
EM = [0.5, 7.0, 14.6, 20.6]  # entrada de cada quadro, igual a QUADROS em mosaico.gd
QUEIMA = 28.4
CORTE = 10.3  # ela solta a corda
abrir(QUEIMA + 1.6)


def abafar(som, corte):
    return np.stack([filtrar(som[:, i], corte) for i in range(2)], 1)


for k, e in enumerate(EM):  # cada quadro bate no lugar
    por(estrondo(1.4, 58 - 4 * k), e + .25, -7, eco=.5)

# 1. As torres se apagam: o fogo cai um degrau a cada chiado
por(ler("sons/amb_grilos.ogg", 0, 7), 0, -20, 1, .8)
por(ler("sons/amb_vento.ogg", 2, 13), 0, -12, 1.5, 3)
por(zumbido(7.4, [49.0, 58.3]), 0, -2, 1.5, 1.2)
fogo = ler("sons/amb_fogo.ogg", 3, 7)
for k, (de, ate) in enumerate([(0.2, 1.5), (1.5, 3.3), (3.3, 5.0)]):
    por(fogo[int(de * TAXA):int(ate * TAXA)], de, -6 - 6 * k, .15, .08)
    por(ler("sons/chiado_%d.ogg" % (k % 3 + 1), tom=.8), ate, -5 - 2 * k, eco=.8)
por(estrondo(2.2, 40), 4.7, -5, eco=.9)

# 2. Alvorém: três badaladas claras, e a última é cortada no meio
for k, d in enumerate([7.5, 8.8, 10.0]):
    som = sino(220.0, 6)
    if k < 2:
        som = som[:int((CORTE - d) * TAXA)]
    else:
        som = som[:int(.32 * TAXA)]
    por(som, d, -4, sai=.05, eco=.25)
por(subida(3.2), CORTE - 3.2, -13, sai=.03)
por(ler("sons/amb_vento.ogg", 20, 5), CORTE + .5, -17, 1.5, 2)
por(zumbido(4.6, [36.7]), CORTE + .3, -6, 1.2, 1)

# 3. O dedo nos lábios: um coração, uma badalada ouvida de baixo d'água e o que ela fere
for d in np.arange(15.0, 20.4, 1.3):
    por(estrondo(.7, 42), d, -8)
    por(estrondo(.6, 38), d + .28, -12)
fundo = sino(98.0, 5)
por(filtrar(fundo, 240), 15.7, 3, .05, 1.5, eco=1)
por(ler("sons/monstro_1.ogg", tom=.35), 17.0, -6, eco=1)
por(ler("sons/chiado_2.ogg", tom=.6), 19.0, -7, eco=.9)

# 4. O confronto: o Sino-Brasa responde e os tambores crescem até a página queimar
por(sino(130.8, 7), 21.0, 0, eco=.7)
por(sino(130.8, 5), 24.4, -2, eco=.7)
tambor = np.concatenate([ler("musica/tambores.ogg")] * 2)[:int(6.6 * TAXA)]
tambor = tambor * (np.linspace(.25, 1, len(tambor), dtype=np.float32) ** 1.4)[:, None]
por(tambor, 21.9, -1, .6, .25, .1)
por(zumbido(7.6, [43.65, 65.4]), 21.0, 0, 2.0, .5)
por(subida(2.0), QUEIMA - 2.0, -8, sai=.1)
por(estrondo(1.6, 42), QUEIMA, 0, eco=.4)
por(ler("sons/fogo_brota_1.ogg"), QUEIMA + .05, -4, eco=.3)

gravar(SAIDA, some=1.0)
print("trilha: %.1f s em %s" % (QUEIMA + 1.6, SAIDA))
