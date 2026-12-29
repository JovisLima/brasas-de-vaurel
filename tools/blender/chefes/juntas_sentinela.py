# Medidas da Sentinela do Sino Velho (chefe), usadas pelo corpo (corpo_sentinela.py) e pelo esqueleto (rig_sentinela.py).
# Unidade do modelo (10,27 m); +x é o lado "d", -y a frente, z o alto.
# As peças do corpo: cada uma é uma pedra (ou um bronze) inteira e segue um osso só. A ordem é a marca que vai no arquivo (segunda UV).
PECAS_SEN = ["peito", "ventre", "bacia", "placa", "cabeca", "sino", "porta_d", "porta_e", "arco_d", "arco_e"] + [
    p + "_" + l for p in ("ombreira", "braco", "antebraco", "mao", "coxa", "canela", "pe") for l in "de"]
OSSO_SEN = {"ventre": "coluna", "bacia": "quadril",
            **{p + "_" + l: o % l for l in "de" for p, o in (("braco", "braco_%s_a"), ("antebraco", "braco_%s_b"), ("coxa", "perna_%s_a"), ("canela", "perna_%s_b"))}}
OSSO_SEN = {p: OSSO_SEN.get(p, p) for p in PECAS_SEN}
# onde cada junta gira (lado "d"; o "e" é o espelho)
JUNTAS_SEN = {"cintura": (0, .010, .462), "costelas": (0, .010, .500), "pescoco": (0, .017, .800),
              "ombro": (.222, .010, .668), "cotovelo": (.282, -.012, .515), "pulso": (.312, -.035, .368),
              "quadril": (.108, .008, .398), "joelho": (.118, .018, .290), "tornozelo": (.142, .010, .088)}
# a bola de bronze de cada junta fica no meio da pedra, não no eixo (o cotovelo dobra mais na frente e o joelho mais atrás)
BOLA_SEN = {"ombro": (-.015, .010, 0), "cotovelo": (0, .024, 0), "pulso": (0, .004, 0), "quadril": (-.004, -.004, 0), "joelho": (-.008, -.020, 0), "tornozelo": (0, -.002, 0)}
PUNHO_SEN = (.318, -.052, .262)   # onde o punho encosta no chão, com o braço caído
BICO_SEN = (.175, -.135, .015)
# o vão das portas no peito: x de um lado e do outro, pé e alto; a linha em que as folhas se encontram
PORTAL = (-.0745, .0775, .5055, .7005)
BATENTE = .0015
AVESSO = -.0395                   # y do lado de dentro das folhas
DOBRADICA = -.036                 # y do eixo das folhas (na quina de trás, para abrirem sem raspar na coluna)
CAMARA = (-.0785, .0815, .5010, .7045, .068)   # x0, x1, chão, teto e fundo da câmara do sino
BRECHA = (.0, .6765, .057, .0325)  # nas costas, entre os dois grampos de bronze: meio (x, z), meia largura e meia altura
OLHO = (.0385, .8636)             # a fenda dos olhos no sino da cabeça: meia largura e altura (antes de ele subir)
SOBE_SINO = .016                  # quanto o sino da cabeça sobe do telhado, para acenar sem raspar nele
ESTANDARTE = (0, -.082, .496)     # de onde pende a placa de bronze entre as pernas
SINO_SEN = (.0015, .014, .574, .700)   # o sino velho da câmara: meio da boca (x, y, z) e a altura de onde ele pende
