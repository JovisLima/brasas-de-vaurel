# Sentinela do Sino Velho (chefe): um templo de pedra que anda, com um sino de bronze no lugar da cabeça. 10,27 m por unidade do
# arquivo; anda a 1,9 m/s. Vinte e quatro peças soltas, cada uma presa a um osso só (corpo_sentinela.py): nada estica. As folhas da
# porta do peito giram nas dobradiças, e o sino velho pende na câmara atrás delas. Depois da fúria quem as segura abertas é o jogo
# (scripts/portas_sentinela.gd).
# Aqui: o esqueleto e os pesos. Golpes em golpes_sentinela.py; medidas em juntas_sentinela.py.
exec(open(os.path.join(_aqui, "chefes", "juntas_sentinela.py"), encoding="utf-8").read(), globals())
M_SEN = 10.27
V_SEN = 1.9 / M_SEN


def junta_sen(nome, l="d"):
    x, y, z = JUNTAS_SEN[nome]
    return Vector((x if l == "d" else -x, y, z))


def rig_sentinela_novo(m, g):
    """Nenhum osso é ligado ao pai: a pedra de cima sobe na quina quando ele se inclina, e na morte cada uma cai sozinha (desabar)."""
    j = junta_sen
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": (0, j("quadril").y, j("quadril").z), "cauda": j("cintura"), "pai": "raiz"},
        {"nome": "coluna", "cabeca": j("cintura"), "cauda": j("costelas"), "pai": "quadril"},
        {"nome": "peito", "cabeca": j("costelas"), "cauda": (0, .010, .76), "pai": "coluna"},
        {"nome": "cabeca", "cabeca": j("pescoco"), "cauda": (0, .017, .95), "pai": "peito"},
        {"nome": "sino", "cabeca": (SINO_SEN[0], SINO_SEN[1], SINO_SEN[3]), "cauda": SINO_SEN[:3], "pai": "peito"},
        {"nome": "placa", "cabeca": ESTANDARTE, "cauda": (0, ESTANDARTE[1], .340), "pai": "quadril"},
    ]
    for l, sg in LADOS:
        x = PORTAL[1 if l == "d" else 0]
        punho, bico = Vector((sg * PUNHO_SEN[0], *PUNHO_SEN[1:])), Vector((sg * BICO_SEN[0], *BICO_SEN[1:]))
        ossos += [
            {"nome": f"porta_{l}", "cabeca": (x, DOBRADICA, PORTAL[2]), "cauda": (x, DOBRADICA, PORTAL[3]), "pai": "peito"},
            {"nome": f"arco_{l}", "cabeca": (sg * .155, .010, .800), "cauda": (sg * .150, .010, .950), "pai": "peito"},
            {"nome": f"perna_{l}_a", "cabeca": j("quadril", l), "cauda": j("joelho", l), "pai": "quadril"},
            {"nome": f"perna_{l}_b", "cabeca": j("joelho", l), "cauda": j("tornozelo", l), "pai": f"perna_{l}_a"},
            {"nome": f"pe_{l}", "cabeca": j("tornozelo", l), "cauda": bico, "pai": f"perna_{l}_b"},
            {"nome": f"clavicula_{l}", "cabeca": (sg * .060, .010, .690), "cauda": j("ombro", l), "pai": "peito"},
            {"nome": f"ombreira_{l}", "cabeca": j("ombro", l), "cauda": j("ombro", l) + Vector((sg * .03, 0, .09)), "pai": f"clavicula_{l}"},
            {"nome": f"braco_{l}_a", "cabeca": j("ombro", l), "cauda": j("cotovelo", l), "pai": f"clavicula_{l}"},
            {"nome": f"braco_{l}_b", "cabeca": j("cotovelo", l), "cauda": j("pulso", l), "pai": f"braco_{l}_a"},
            {"nome": f"mao_{l}", "cabeca": j("pulso", l), "cauda": punho, "pai": f"braco_{l}_b"},
        ]
    return criar_armadura(ossos)


CRIATURAS["col_sentinela"] = {"rig": rig_sentinela_novo, "pesos": lambda m, arm: pesos_por_marca(m, arm, PECAS_SEN, OSSO_SEN, "sentinela")}
