# Medidas do Arauto de Ferrugem (chefe), usadas pelo corpo (corpo_arauto.py) e pelo esqueleto (rig_arauto.py).
# Unidade do modelo (11 m); +x é o lado "d", -y a frente, z o alto. A maça fica na mão "e".
# As peças do corpo, na ordem da marca que vai no arquivo (segunda UV): cada uma segue um osso só, menos o pano (capa e saias).
_PARES = ("braco", "roda", "antebraco", "mao", "polegar", "dedos", "coxa", "joelho", "canela", "pe", "sininho")
PECAS_ARAUTO = ["sino", "bacia", "cabeca", "queixo", "capa", "saia_f", "saia_t", "tambor", "maca", "sinao", "badalo"] + [p + "_" + l for p in _PARES for l in "de"] + [
    "tromba_%d" % i for i in range(1, 7)] + ["sineta_d", "sineta_e"]
OSSO_ARAUTO = {"sino": "peito", "bacia": "quadril", "sinao": "sino",
               **{p + "_" + l: o % l for l in "de" for p, o in (("braco", "braco_%s_a"), ("antebraco", "braco_%s_b"), ("coxa", "perna_%s_a"), ("canela", "perna_%s_b"))}}
OSSO_ARAUTO = {p: OSSO_ARAUTO.get(p, p) for p in PECAS_ARAUTO}
# onde cada junta gira (lado "d"; o "e" é o espelho)
JUNTAS_ARAUTO = {"cintura": (0, .0, .465), "peito": (0, .0, .515), "pescoco": (0, .004, .800), "queixo": (0, .004, .858),
                 "ombro": (.160, .012, .712), "cotovelo": (.214, .014, .585), "pulso": (.283, -.032, .447),
                 "quadril": (.088, .004, .447), "joelho": (.116, .012, .275), "tornozelo": (.150, .050, .080), "sininho": (.150, -.062, .474)}
BICO_ARAUTO, CALCANHAR_ARAUTO = (.205, -.075, .0), (.140, .085, .0)      # a bola do pé e o calcanhar, no chão
CABECA_MAIOR, MAO_MAIOR, MANOPLA_MAIOR = 1.10, 1.14, 1.07
MEIO_SINO = -.003                                     # y do eixo do sino do peito
RAIO_SINO = ((.47, .50, .52, .54, .56, .60, .64, .66, .68, .70, .72, .74, .76), (.163, .152, .141, .133, .128, .127, .126, .123, .120, .117, .107, .080, .040))
FORNALHA = (.0, .612, .047, .086)                     # x, z, meia largura e meia altura do rasgo das costas
TAMBOR = (.0, .164, .782, .043, .190)                 # x, y, z, raio e comprimento
# trombetas: de onde saem do tambor (x), quanto abrem do prumo (graus, + para o lado "d"), comprimento, raio da boca, rasgo da ponta
TROMBAS_ARAUTO = ((.020, 8, .400, .070, 0), (.046, 30, .365, .063, 0), (.066, 53, .305, .056, 0), (.082, 77, .240, .048, 0), (-.032, -16, .350, .062, 0), (-.068, -44, .165, .0, .34))
# os dedos da mão direita no mascote (nó, juntas, ponta) e quanto cada junta fecha (graus) para abraçar o cabo
DEDOS_MACA = {"indicador": ((-.272, -.070, .390), (-.275, -.070, .357), (-.262, -.066, .337), (-.250, -.063, .322)), "medio": ((-.292, -.048, .372), (-.290, -.050, .350), (-.277, -.047, .330), (-.265, -.045, .314)),
              "anular": ((-.305, -.022, .372), (-.300, -.020, .345), (-.287, -.012, .322)), "minimo": ((-.310, .008, .378), (-.305, .012, .352), (-.295, .012, .340))}
FECHA_MACA = {"indicador": (8, 42, 31), "medio": (8, 42, 31), "anular": (14, 88), "minimo": (14, 92)}
POLEGAR_MACA, FECHA_POLEGAR = ((-.262, -.055, .425), (-.246, -.060, .392), (-.238, -.060, .360)), (12, -30)
# a maça: o cabo passa por dentro da mão fechada, no rumo dos nós dos dedos (eixo_maca). Distâncias da mão ao longo dele: bocal,
# gargalo (onde a corrente sai) e boca do sino
MACA_BOCAL, MACA_GARGALO, MACA_BOCA = -.135, .168, .345
SINO_RAIO = .098


def eixo_maca():
    """(meio da mão no cabo, para onde ele aponta, lado da palma), em repouso e já com a mão no tamanho do chefe."""
    import numpy as np
    k = {n: np.array(v[0]) for n, v in DEDOS_MACA.items()}
    rumo = k["indicador"] - k["minimo"]; rumo /= np.linalg.norm(rumo)
    desce = np.array((0, 0, -1.0)); desce -= rumo * (desce @ rumo); desce /= np.linalg.norm(desce)
    palma = np.cross(rumo, desce)
    meio = (k["medio"] + k["anular"]) / 2 + palma * .0245 + desce * .0115
    punho = np.array(JUNTAS_ARAUTO["pulso"]) * (-1, 1, 1)
    return tuple(punho + (meio - punho) * MAO_MAIOR), tuple(rumo), tuple(palma)


def tromba(i):
    """Os quatro pontos por onde passa a trombeta i: sobe para trás e, no fim, se debruça para a frente."""
    import math
    x, graus, l, _, rasgo = TROMBAS_ARAUTO[i]
    s, c = math.sin(math.radians(graus)), math.cos(math.radians(graus))
    y, z = TAMBOR[1], TAMBOR[2] + TAMBOR[3] * .6
    if rasgo:
        return [(x, y, z), (x + s * l * .5, y + .030, z + c * l * .5), (x + s * l, y + .045, z + c * l)]
    return [(x, y, z), (x + s * l * .34, y + .17 * l, z + c * l * .36), (x + s * l * .72, y + .19 * l, z + c * l * .74), (x + s * l * 1.06, y - .05 * l, z + c * l * .99)]


def mao_aberta():
    """A mão livre ("d"), já no tamanho do chefe: nó, meio e ponta dos dedos (no meio dos quatro), as três juntas do polegar e o rumo dos nós."""
    import numpy as np
    punho = np.array(JUNTAS_ARAUTO["pulso"])
    leva = lambda v: tuple(punho + (np.array(v) * (-1, 1, 1) - punho) * MAO_MAIOR)
    meio = lambda i: np.mean([v[i] for v in DEDOS_MACA.values()], 0)
    rumo = np.array(DEDOS_MACA["indicador"][0]) - np.array(DEDOS_MACA["minimo"][0])
    return leva(meio(0)), leva(meio(1)), leva(meio(-1)), [leva(v) for v in POLEGAR_MACA], tuple(rumo / np.linalg.norm(rumo) * (-1, 1, 1))
