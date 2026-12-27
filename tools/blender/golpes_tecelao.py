# Tecelão de Cinza (12,5 m por unidade, 1,4 m/s): corpo alto e magro sobre seis patas finas, oito braços em quatro pares e
# um fuso em cada par. Costura de pé: dobra na cintura como um louva-a-deus, os fusos sobem e descem quase em pé, como a
# agulha da máquina, e o tear roda nas costas quando ele puxa muito fio. O véu cai sempre para o chão.
V_TEC = 1.4 / 12.5

_PATAS_TEC = {"e": [(-0.103, -0.1), (-0.196, 0.003), (-0.101, 0.075)], "d": [(0.112, -0.109), (0.203, -0.003), (0.109, 0.072)]}
_MAO_TEC = {"d": -0.071, "e": -0.039}  # o lado direito dele segura os fusos um pouco mais atrás


def rig_tecelao_novo(m, g):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": ponto(m, 0, 0.16), "cauda": ponto(m, 0, 0.36), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, 0.36), "cauda": ponto(m, 0, 0.6), "pai": "corpo", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, 0.6), "cauda": ponto(m, 0, 0.8), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, 0.8), "cauda": ponto(m, 0, 0.97), "pai": "peito", "liga": True},
        {"nome": "veu", "cabeca": (0, -0.1, 0.89), "cauda": (0, -0.125, 0.69), "pai": "cabeca"},
        {"nome": "tear", "cabeca": (0, 0.1, 0.7), "cauda": (0, 0.12, 0.95), "pai": "peito"},
        {"nome": "roda_tear", "cabeca": (0, 0.105, 0.845), "cauda": (0, 0.105, 0.945), "pai": "tear"},
    ]
    for l, sg in LADOS:
        y = _MAO_TEC[l]
        ossos += cadeia(f"braco1_{l}", [Vector((sg * 0.104, -0.025, 0.726)), Vector((sg * 0.168, -0.015, 0.653)), Vector((sg * 0.25, y, 0.727)), Vector((sg * 0.262, y, 0.65))], "peito")
        ossos += cadeia(f"braco2_{l}", [Vector((sg * 0.085, -0.025, 0.628)), Vector((sg * 0.15, -0.01, 0.548)), Vector((sg * 0.25, y, 0.54)), Vector((sg * 0.257, y, 0.392))], "peito")
    for l, lista in _PATAS_TEC.items():
        for i, (x, y) in enumerate(lista):
            ossos += cadeia(f"pata{i + 1}_{l}", membro(g, (x, y, 0.0), 0.3, 3), "corpo")
    return criar_armadura(ossos)


def _sobe(a, b, v):
    """0 em a, 1 em b, sem quina (a pode ser maior que b)."""
    k = max(0.0, min(1.0, (v - a) / (b - a)))
    return k * k * (3 - 2 * k)


def _fio(p):
    """Fio solto entre o corpo e o fuso: preso nas duas pontas, estica no meio."""
    l, x = "d" if p.x > 0 else "e", abs(p.x)
    if 0.56 < p.z <= 0.765:  # do punho de cima ao braço de baixo
        k = max(0.0, min(1.0, (p.z - 0.585) / 0.115))
        return {f"braco1_{l}_c": k, (f"braco2_{l}_b" if x < 0.225 else f"braco2_{l}_c"): 1.0 - k}
    preso, de = ("tear", 0.1) if p.z > 0.825 else ("peito", 0.135) if p.z > 0.765 else ("coluna", 0.11) if p.z > 0.36 else ("corpo", 0.12)
    k = max(0.0, min(1.0, (x - de) / (0.243 - de)))
    return {f"braco{1 if p.z > 0.6 else 2}_{l}_c": k, preso: 1.0 - k}


def pesos_tecelao(m, arm):
    def dois(nome, pts):
        r = {}
        for l, sg in LADOS:  # a mão do lado "e" fica mais atrás
            r[nome % l] = [(sg * x, y if l == "d" else y * (1 - 0.43 * max(0.0, min(1.0, (x - .12) / .13))), z) for x, y, z in pts]
        return r
    sementes = {
        "cabeca": [(0, -.1, .95), (0, -.13, .85), (.04, -.12, .8), (-.04, -.12, .8), (0, -.12, .72), (.04, -.1, .9), (-.04, -.1, .9), (0, 0, .97), (.05, -.05, .93), (-.05, -.05, .93)],
        "manto": [(0, -.12, .6), (0, -.12, .5), (0, -.1, .4), (.08, -.06, .5), (-.08, -.06, .5), (.08, -.05, .4), (-.08, -.05, .4), (.09, 0, .8), (-.09, 0, .8), (.11, -.03, .82), (-.11, -.03, .82),
                  (0, .05, .5), (0, .06, .7), (0, .05, .3), (0, -.08, .25), (.1, 0, .3), (-.1, 0, .3), (0, -.1, .66), (.06, -.08, .7), (-.06, -.08, .7), (.07, 0, .6), (-.07, 0, .6)],
        "tear": [(.1, .11, .85), (-.1, .11, .85), (0, .11, .95), (0, .11, .74), (0, .1, .85), (.05, .1, .8), (-.05, .1, .8), (0, .09, .68)],
        **dois("braco1_%s", [(.12, -.03, .74), (.145, -.02, .715), (.17, -.02, .686), (.2, -.03, .7), (.12, -.02, .675), (.145, -.015, .645), (.163, -.01, .62), (.185, -.02, .64), (.21, -.04, .67)]),
        **dois("fuso1_%s", [(.255, -.095, .725), (.255, -.05, .72), (.258, -.073, .87), (.26, -.075, .8), (.262, -.075, .68), (.27, -.08, .74)]),
        **dois("braco2_%s", [(.1, -.02, .64), (.125, -.015, .61), (.153, -.01, .586), (.19, -.03, .57), (.22, -.05, .56), (.105, -.02, .57), (.125, -.015, .53), (.146, -.01, .51), (.18, -.03, .515), (.21, -.05, .52)]),
        **dois("fuso2_%s", [(.256, -.1, .536), (.256, -.05, .53), (.258, -.07, .59), (.256, -.072, .41), (.258, -.072, .47), (.261, -.075, .63), (.27, -.08, .54)]),
    }

    def manto(p):
        x = abs(p.x)
        if (p.z > 0.83 and p.y > 0.045 and x > 0.075) or x > (0.142 if p.z > 0.765 else 0.114 if p.z > 0.27 else 9.0):
            return _fio(p)
        a, b = _sobe(0.29, 0.43, p.z), _sobe(0.53, 0.67, p.z)
        return {"corpo": 1.0 - a, "coluna": a * (1.0 - b), "peito": a * b}

    def cabeca(p):
        frente, veu, alto = _sobe(-0.045, -0.075, p.y), _sobe(0.92, 0.83, p.z), _sobe(0.84, 0.9, p.z)
        return {"veu": frente * veu, "cabeca": frente * (1.0 - veu) + (1.0 - frente) * alto, "peito": (1.0 - frente) * (1.0 - alto)}

    def tear(p):
        if abs(p.x) > 0.109:
            return _fio(p)
        k = _sobe(0.111, 0.104, math.hypot(p.x, p.z - 0.845)) * _sobe(0.066, 0.076, p.y)
        return {"roda_tear": k, "tear": 1.0 - k}

    def braco(i, l, ombro, cot, pulso):
        def fn(p):
            x = abs(p.x)
            if (i == 2 and p.z < 0.49) or (i == 1 and ((p.z > 0.765 and x > 0.15) or p.z < 0.598)):
                return _fio(p)
            a, b, c = _sobe(ombro - 0.022, ombro + 0.012, x), _sobe(cot - 0.02, cot + 0.02, x), _sobe(pulso - 0.012, pulso + 0.012, x)
            return {"peito": 1.0 - a, f"braco{i}_{l}_a": a * (1.0 - b), f"braco{i}_{l}_b": a * b * (1.0 - c), f"braco{i}_{l}_c": a * b * c}
        return fn

    def fuso(i, l):
        def fn(p):
            longe = math.hypot(abs(p.x) - 0.257, p.y - _MAO_TEC[l]) > 0.046
            return _fio(p) if longe else {f"braco{i}_{l}_c": 1.0}
        return fn
    ossos = {"cabeca": cabeca, "manto": manto, "tear": tear}
    for l, _sg in LADOS:
        ossos[f"braco1_{l}"], ossos[f"braco2_{l}"] = braco(1, l, 0.105, 0.168, 0.235), braco(2, l, 0.085, 0.15, 0.232)
        ossos[f"fuso1_{l}"], ossos[f"fuso2_{l}"] = fuso(1, l), fuso(2, l)
    for l, lista in _PATAS_TEC.items():
        for i, (x, y) in enumerate(lista):
            n = f"pata{i + 1}_{l}"
            sementes[n] = [(x, y, 0.0), (x * .97, y * .97, .1), (x * .85, y * .9, .2)]
            ossos[n] = [n + "_a", n + "_b", n + "_c", "corpo"]

    def soltar(a, b, p):
        if a.startswith("fuso1") and b.startswith("fuso2"):
            return True
        return a == "cabeca" and b == "manto" and p.z < 0.8 and p.y < -0.04  # a barra do véu não é costurada no peito
    # por baixo do véu não há rosto: é um oco (as brasas dele são do jogo). No peito, o pano do manto continua
    pesar_por_peca(m, sementes, ossos, soltar=soltar, alisa=1, escura=lambda c, q: "manto" not in q and abs(c.x) < 0.09 and 0.6 < c.z < 0.97 and c.y < 0.02)


# guarda: um pouco curvado, os cotovelos soltos
BASE_TEC = {"coluna.frente": 0.05, "peito.frente": 0.04}


def _tremor_tec(P, f, sg=1):
    """Rugido: o corpo todo treme e as linhas zumbem."""
    k = tr(f, [(8, 0), (30, 0.6, 'l'), (34, 1), (56, 0.8), (66, 0)])
    P.gira("peito", Z, 0.02 * k * math.sin(f * 3.1))
    P.gira("cabeca", Y, 0.05 * k * math.sin(f * 2.3))
    for i in (1, 2):
        for l, s_ in LADOS:
            P.gira(f"braco{i}_{l}_b", X, 0.05 * k * math.sin(f * 3.7 + i + s_))


def golpes_tecelao_novos(fases):
    G = lambda *a, **k: golpe_patas(fases, *a, **k)

    def solto(i, l):
        return ((1 if l == "d" else -1) * 0.25, _MAO_TEC[l], 0.727 if i == 1 else 0.54)

    def braco(i, l, entra, sai, fim, alvo, mira):
        """Punho no espaço do peito, no lado "d" (o "e" vira espelho). mira: para onde aponta a ponta de baixo do fuso."""
        sg = 1 if l == "d" else -1
        v = lambda p: (sg * p[0], p[1], p[2])
        em_pe = (0.05, 0.0, -1.0)
        return {f"braco{i}_{l}": ([(entra, solto(i, l))] + [(q, v(p), *m) for q, p, *m in alvo] + [(fim, solto(i, l))],
                                  [(max(0, entra - 2), 0), (entra + 6, 1), (sai, 1), (fim, 0)],
                                  [(entra, v(em_pe))] + [(q, v(p), *m) for q, p, *m in mira] + [(fim, v(em_pe))], "peito")}

    def todos(fn):
        r = {}
        for i in (1, 2):
            for l, _sg in LADOS:
                r.update(fn(i, l))
        return r

    # chicote: o ombro vai lá atrás, o corpo destorce e o braço estala por cima
    chicote = G(56, 30, {
        "raiz.z": [(0, 0), (14, -0.02), (24, 0.02), (30, -0.07, 'b'), (42, -0.06), (56, 0)],
        "raiz.y": [(0, 0), (16, 0.03), (24, 0.036), (30, 0.012, 'b'), (42, 0.016), (56, 0)],
        "raiz.x": [(0, 0), (16, -0.02), (24, -0.025), (30, 0.015, 'b'), (42, 0.012), (56, 0)],
        "corpo.giro": [(0, 0), (15, 0.12), (24, 0.16), (30, -0.1, 'b'), (42, -0.09), (56, 0)],
        "corpo.frente": [(0, 0), (24, -0.06), (30, 0.04, 'b'), (42, 0.03), (56, 0)],
        "coluna.giro": [(0, 0), (14, 0.3), (23, 0.38), (30, -0.36, 'b'), (42, -0.3), (56, 0)],
        "coluna.frente": [(0, 0), (14, -0.12), (23, -0.18), (30, 0.42, 'b'), (33, 0.47, 'f'), (42, 0.4), (56, 0)],
        "coluna.lado": [(0, 0), (16, -0.12), (24, -0.16), (30, 0.14, 'b'), (42, 0.12), (56, 0)],
        "peito.giro": [(0, 0), (15, 0.3), (24, 0.4), (29, -0.32, 'b'), (42, -0.28), (56, 0)],
        "peito.frente": [(0, 0), (16, -0.1), (24, -0.15), (30, 0.3, 'b'), (42, 0.26), (56, 0)],
        "cabeca.giro": [(0, 0), (15, -0.35), (24, -0.45), (30, 0.25, 'b'), (42, 0.2), (56, 0)],
        "tear.lado": [(0, 0), (24, -0.12), (31, 0.16, 'b'), (38, -0.05, 'f'), (46, 0)],
        "roda_tear.lado": [(0, 0), (18, 0.6), (26, 0.9), (32, -1.6, 'b'), (56, -2.0)],
    }, {**braco(1, "d", 4, 45, 56, [(14, (.27, .06, .84)), (23, (.2, .13, .88)), (26, (.17, .02, .935), 'l'), (28, (.13, -.16, .87), 'l'), (30, (.08, -.235, .72), 'l'), (34, (.03, -.21, .62), 'f'), (43, (.03, -.2, .62))],
                [(14, (-.1, -.5, -.85)), (23, (-.1, -.75, -.65)), (26, (-.05, -.35, -.93), 'l'), (28, (0, .4, -.9), 'l'), (30, (0, .95, -.1), 'l'), (43, (0, .9, .1))]),
        **braco(2, "d", 5, 45, 56, [(16, (.26, .06, .64)), (24, (.22, .12, .66)), (31, (.1, -.21, .58), 'b'), (43, (.08, -.19, .55))], [(24, (-.1, -.5, -.9)), (31, (0, .6, -.7), 'b'), (43, (0, .5, -.7))]),
        **braco(1, "e", 4, 45, 56, [(16, (.16, -.19, .72)), (24, (.15, -.2, .73)), (31, (.29, .08, .76), 'b'), (43, (.29, .07, .75))], [(24, (-.3, -.5, -.8)), (31, (.25, .4, -.85), 'b'), (43, (.2, .35, -.85))]),
        **braco(2, "e", 5, 45, 56, [(16, (.17, -.18, .58)), (24, (.16, -.19, .58)), (32, (.27, .08, .58), 'b'), (43, (.27, .07, .57))], [(24, (-.3, -.4, -.8)), (32, (.25, .3, -.9), 'b'), (43, (.2, .3, -.9))])},
        anda=V_TEC, lados=True, sobe=0.06,
        patas={"pata1_d": [(12, 30, (0.01, -0.1), [(20, (0.02, -0.04, 0.08)), (26, (0.02, -0.095, 0.1))])]})

    # costura: dobrado na cintura, um fuso de cada vez, em ziguezague; no fim os quatro puxam a linha e ele se ergue
    pica = {"braco1_d": 26.0, "braco2_e": 30.2, "braco2_d": 34.4, "braco1_e": 38.6}

    def agulha(i, l):
        q = pica[f"braco{i}_{l}"]
        alto, baixo = ((.19, .03, .9), (.1, -.225, .775)) if i == 1 else ((.24, .02, .73), (.1, -.23, .67))
        meio = tuple(a + (b - a) * 0.45 for a, b in zip(baixo, alto))
        puxa = (.24, .07, .85) if i == 1 else (.27, .06, .66)
        chao = (0, -.97, -.2)
        return braco(i, l, 3, 56, 67, [(12, alto), (q - 3.4, alto), (q, baixo, 'b'), (q + 3, baixo), (q + 7, meio), (46.5, meio), (51, puxa, 'b'), (56, puxa)],
                     [(12, (.1, -.2, -.97)), (q - 3.4, (.05, -.8, -.6)), (q, chao, 'b'), (46, chao), (51, (.2, -.6, -.7), 'b')])
    costura = G(68, 26, {
        "raiz.z": [(0, 0), (12, 0.025), (18, 0.02), (26, -0.07, 'b'), (45, -0.085), (51, 0.02, 'b'), (57, 0.015), (68, 0)],
        "raiz.y": [(0, 0), (12, 0.02), (26, 0.045, 'b'), (45, 0.05), (51, 0.03, 'b'), (68, 0)],
        "corpo.frente": [(0, 0), (12, -0.05), (26, 0.04, 'b'), (45, 0.05), (51, -0.05, 'b'), (68, 0)],
        "coluna.frente": [(0, 0), (12, -0.16), (17, -0.12), (26, 0.5, 'b'), (45, 0.55), (51, -0.14, 'b'), (57, -0.1), (68, 0)],
        "peito.frente": [(0, 0), (12, -0.12), (17, -0.08), (26, 0.4, 'b'), (28, 0.27), (30.2, 0.42, 'b'), (32.3, 0.29), (34.4, 0.43, 'b'), (36.5, 0.3), (38.6, 0.45, 'b'), (45, 0.36), (51, -0.2, 'b'), (57, -0.15), (68, 0)],
        "peito.giro": [(0, 0), (12, 0.12), (22, 0.15), (26, -0.2, 'b'), (30.2, 0.2, 'b'), (34.4, -0.2, 'b'), (38.6, 0.2, 'b'), (46, 0), (68, 0)],
        "peito.lado": [(0, 0), (22, -0.06), (26, 0.1, 'b'), (30.2, -0.1, 'b'), (34.4, 0.1, 'b'), (38.6, -0.1, 'b'), (46, 0), (68, 0)],
        "cabeca.frente": [(0, 0), (12, 0.1), (26, -0.2), (45, -0.22), (52, 0.05), (68, 0)],
        "roda_tear.lado": [(0, 0), (24, 0.4), (45, 4.0, 'l'), (52, 1.5, 'b'), (68, 1.2)],
    }, todos(agulha), anda=V_TEC, sobe=0.05, treme=0.006,
        patas={"pata1_d": [(8, 25, (0.02, -0.08))], "pata1_e": [(10, 27, (-0.02, -0.08))]})

    # varredura: os oito braços abertos e o corpo destorcendo três quartos de volta, com o tear rodando
    aberto = lambda i: (.312, -.03, .735) if i == 1 else (.296, -.03, .57)
    varrer = G(62, 30, {
        "raiz.z": [(0, 0), (16, -0.055), (25, -0.085), (36, -0.085), (46, -0.05), (62, 0)],
        "raiz.x": [(0, 0), (16, 0.02), (25, 0.03), (36, -0.03), (46, -0.02), (62, 0)],
        "corpo.giro": [(0, 0), (17, 0.2), (25, 0.26), (36, -0.26), (46, -0.2), (62, 0)],
        "coluna.giro": [(0, 0), (16, 0.55), (24, 0.68), (36, -0.68), (46, -0.58), (62, 0)],
        "peito.giro": [(0, 0), (17, 0.5), (25, 0.6), (37, -0.62), (46, -0.52), (62, 0)],
        "coluna.frente": [(0, 0), (16, 0.04), (25, 0.06), (31, 0.22), (40, 0.1), (62, 0)],
        "coluna.lado": [(0, 0), (16, 0.1), (25, 0.14), (31, 0.02), (37, -0.12), (46, -0.08), (62, 0)],
        "cabeca.giro": [(0, 0), (17, -0.5), (25, -0.6), (37, 0.55), (46, 0.45), (62, 0)],
        "roda_tear.lado": [(0, 0), (14, 0.5), (25, 2.0), (38, 11.0, 'l'), (52, 15.0, 'f'), (62, 15.7)],
    }, todos(lambda i, l: braco(i, l, 3, 46, 60, [(14, aberto(i)), (46, aberto(i))], [(14, (.6, -.1, -.8)), (24, (.8, 0, -.6)), (36, (.9, 0, -.45)), (46, (.6, 0, -.8))])),
        anda=V_TEC, lados=True, sobe=0.05)

    # teia: ergue tudo, puxa a teia do céu de uma vez e depois abre os braços apertando a malha
    fora = lambda l, i, k: tuple(k * c / math.hypot(*_PATAS_TEC[l][i]) for c in _PATAS_TEC[l][i])

    def puxa_teia(i, l):
        a, b, c = ((.15, -.05, .935), (.06, -.19, .63), (.25, -.13, .66)) if i == 1 else ((.2, -.05, .8), (.09, -.18, .53), (.25, -.12, .53))
        return braco(i, l, 3, 64, 80, [(14, (.24, -.12, .7 if i == 1 else .55)), (28, a), (36, a), (40, b, 'b'), (44, b), (56, c), (64, c)],
                     [(14, (.1, -.1, -1)), (28, (.25, 0, -1)), (36, (.25, 0, -1)), (40, (0, -.45, -.9), 'b'), (56, (.5, -.45, -.75)), (64, (.5, -.45, -.75))])
    teia = G(86, 40, {
        "raiz.z": [(0, 0), (10, -0.04), (28, 0.05), (36, 0.056), (40, -0.1, 'b'), (42, -0.112, 'f'), (62, -0.1), (75, -0.02), (86, 0)],
        "corpo.frente": [(0, 0), (28, -0.06), (36, -0.07), (40, 0.1, 'b'), (62, 0.08), (78, 0)],
        "coluna.frente": [(0, 0), (10, 0.1), (28, -0.2), (36, -0.25), (40, 0.46, 'b'), (42, 0.5, 'f'), (62, 0.42), (78, 0)],
        "peito.frente": [(0, 0), (10, 0.08), (28, -0.16), (36, -0.2), (41, 0.32, 'b'), (56, 0.16), (64, 0.14), (78, 0)],
        "cabeca.frente": [(0, 0), (28, -0.2), (36, -0.22), (41, 0.1, 'b'), (62, 0.05), (78, 0)],
        "roda_tear.lado": [(0, 0), (20, 1.0), (38, 5.0), (60, 17.0, 'l'), (78, 21.0, 'f'), (86, 21.99)],
    }, todos(puxa_teia), treme=0.008,
        patas={f"pata{i + 1}_{l}": [(3 + 3 * ((i * 2 + (l == "d")) % 5), 13 + 3 * ((i * 2 + (l == "d")) % 5), fora(l, i, 0.05)), (68 + 2 * i, 78 + 2 * i, (0.0, 0.0))] for i in range(3) for l in "de"})

    # arremesso: fecha-se inteiro em volta do peito, o tear dispara e os braços se abrem soltando os fusos das costas
    def abraca(i, l):
        k = 0.0 if l == "d" else 0.02
        junto, solta = ((-.01, -.165 - k, .75 + k), (.235, -.05, .9)) if i == 1 else ((.02, -.17 + k, .6), (.29, -.03, .66))
        return braco(i, l, 3, 48, 64, [(15, junto), (27, junto), (34, solta, 'b'), (48, solta)],
                     [(15, (.5, -.3, -.8)), (27, (.6, -.3, -.75)), (34, (-.5, 0, -.85) if i == 1 else (.3, .3, -.9), 'b'), (48, (-.4, 0, -.9) if i == 1 else (.3, .2, -.9))])
    lancar = G(66, 34, {
        "raiz.z": [(0, 0), (16, -0.055), (27, -0.075), (34, 0.03, 'b'), (46, 0.025), (66, 0)],
        "raiz.y": [(0, 0), (16, -0.02), (27, -0.025), (34, 0.03, 'b'), (46, 0.025), (66, 0)],
        "corpo.frente": [(0, 0), (27, 0.1), (34, -0.08, 'b'), (48, -0.06), (66, 0)],
        "coluna.frente": [(0, 0), (15, 0.25), (27, 0.34), (34, -0.24, 'b'), (37, -0.28, 'f'), (48, -0.2), (66, 0)],
        "peito.frente": [(0, 0), (15, 0.2), (27, 0.26), (34, -0.2, 'b'), (48, -0.16), (66, 0)],
        "cabeca.frente": [(0, 0), (16, 0.15), (27, 0.2), (34, -0.15, 'b'), (48, -0.1), (66, 0)],
        "tear.frente": [(0, 0), (16, -0.1), (27, -0.16), (34, 0.14, 'b'), (40, 0.04, 'f'), (50, 0)],
        "roda_tear.lado": [(0, 0), (14, 1.0), (27, 7.0), (40, 18.0, 'l'), (56, 24.0, 'f'), (66, 25.13)],
    }, todos(abraca), anda=V_TEC, sobe=0.05)

    # invocar: dobra até embaixo e puxa a linha da terra, mão sobre mão, até ficar inteiro em pé
    def puxa_linha(i, l):
        a = (i == 1) == (l == "d")  # dois pares se revezam
        baixo, alto, fim = ((.08, -.2, .6), (.18, -.08, .84), (.19, -.05, .925)) if i == 1 else ((.09, -.2, .5), (.2, -.09, .68), (.27, -.04, .72))
        chao = (0, -.8, -.6)
        q = [(12, baixo), (18, baixo), (24, alto, 'b'), (30, baixo), (36, alto, 'b')] if a else [(14, alto), (18, alto), (24, baixo), (30, alto, 'b'), (35, baixo)]
        return braco(i, l, 3, 60, 80, q + [(42, fim, 'b'), (58, fim)], [(12, chao), (35, chao), (42, (.3, 0, -.95), 'b'), (58, (.3, 0, -.95))])
    invocar = G(84, 42, {
        "raiz.z": [(0, 0), (13, -0.1), (22, -0.085), (32, -0.06), (42, 0.035, 'b'), (58, 0.03), (84, 0)],
        "corpo.frente": [(0, 0), (13, 0.2), (32, 0.14), (42, -0.05, 'b'), (58, -0.04), (84, 0)],
        "coluna.frente": [(0, 0), (13, 0.62), (18, 0.64), (24, 0.5), (30, 0.48), (36, 0.3), (42, -0.2, 'b'), (58, -0.16), (84, 0)],
        "peito.frente": [(0, 0), (13, 0.44), (18, 0.46), (24, 0.26), (30, 0.36), (36, 0.14), (42, -0.18, 'b'), (58, -0.14), (84, 0)],
        "peito.giro": [(0, 0), (14, -0.16), (24, 0.16), (30, -0.16), (36, 0.14), (42, 0), (84, 0)],
        "cabeca.frente": [(0, 0), (13, 0.1), (42, -0.15, 'b'), (58, -0.12), (84, 0)],
        "roda_tear.lado": [(0, 0), (18, 0.5), (24, 2.2, 'b'), (30, 4.0, 'b'), (36, 6.0, 'b'), (44, 9.0, 'b'), (70, 12.57)],
    }, todos(puxa_linha), sobe=0.05,
        patas={"pata1_d": [(3, 12, (0.015, -0.05)), (62, 72, (0.0, 0.0))], "pata1_e": [(6, 15, (-0.015, -0.05)), (65, 75, (0.0, 0.0))]})

    # rugido: encolhe tremendo e explode com tudo aberto, o véu no ar
    rugido = G(80, 34, {
        "raiz.z": [(0, 0), (14, -0.06), (27, -0.085), (34, 0.045, 'b'), (56, 0.04), (80, 0)],
        "raiz.y": [(0, 0), (27, 0.02), (34, -0.03, 'b'), (56, -0.025), (80, 0)],
        "coluna.frente": [(0, 0), (14, 0.28), (27, 0.36), (34, -0.26, 'b'), (56, -0.2), (80, 0)],
        "peito.frente": [(0, 0), (14, 0.22), (27, 0.28), (34, -0.24, 'b'), (56, -0.18), (80, 0)],
        "cabeca.frente": [(0, 0), (14, 0.2), (27, 0.25), (34, -0.25, 'b'), (56, -0.2), (80, 0)],
        "veu.frente": [(0, 0), (30, 0), (36, -0.27, 'b'), (43, -0.17), (50, -0.25), (57, -0.16), (68, 0)],
        "roda_tear.lado": [(0, 0), (30, 1.5), (38, 7.0, 'b'), (56, 12.0), (78, 12.57)],
    }, todos(lambda i, l: braco(i, l, 3, 57, 74, [(14, (.06, -.17, .74 if i == 1 else .6)), (27, (.03, -.165, .75 if i == 1 else .61)), (34, (.27, .02, .885) if i == 1 else (.3, .02, .64), 'b'), (57, (.275, .02, .88) if i == 1 else (.3, .02, .63))],
                                [(27, (.4, -.3, -.85)), (34, (-.35, -.1, -.95) if i == 1 else (.45, 0, -.9), 'b'), (57, (-.3, -.1, -.95) if i == 1 else (.4, 0, -.9))])),
        extra=_tremor_tec)

    # pisada: empina nas quatro patas de trás e finca as duas da frente como estacas
    pisar = G(54, 30, {
        "raiz.z": [(0, 0), (10, -0.03), (22, 0.05), (25, 0.052), (30, -0.09, 'b'), (32, -0.1, 'f'), (42, -0.085), (54, 0)],
        "raiz.y": [(0, 0), (22, 0.06), (30, -0.05, 'b'), (42, -0.045), (54, 0)],
        "corpo.frente": [(0, 0), (22, -0.3), (25, -0.31), (30, 0.16, 'b'), (42, 0.14), (54, 0)],
        "coluna.frente": [(0, 0), (22, 0.08), (30, 0.2, 'b'), (42, 0.18), (54, 0)],
        "peito.frente": [(0, 0), (22, 0.06), (30, 0.14, 'b'), (42, 0.12), (54, 0)],
        "cabeca.frente": [(0, 0), (22, 0.2), (30, -0.1, 'b'), (54, 0)],
    }, todos(lambda i, l: braco(i, l, 3, 44, 54, [(20, (.29, .02, .83) if i == 1 else (.29, .03, .62)), (25, (.29, .02, .83) if i == 1 else (.29, .03, .62)), (30, (.24, -.13, .64) if i == 1 else (.24, -.14, .49), 'b'), (43, (.24, -.13, .65) if i == 1 else (.24, -.14, .5))],
                                [(25, (.2, -.1, -1)), (30, (.1, -.3, -.95), 'b'), (43, (.1, -.3, -.95))])),
        anda=V_TEC, treme=0.014,
        patas={"pata1_d": [(6, 30, (0.015, -0.085), [(16, (0.02, -0.09, 0.2)), (25, (0.02, -0.11, 0.24))])],
               "pata1_e": [(8, 30, (-0.015, -0.08), [(17, (-0.02, -0.08, 0.17)), (25, (-0.02, -0.1, 0.2))])]})
    return {"chicote": chicote, "costura": costura, "varrer": varrer, "teia": teia, "lancar": lancar, "invocar": invocar, "rugido": rugido, "pisar": pisar}


CRIATURAS["col_tecelao"]["rig"] = rig_tecelao_novo
CRIATURAS["col_tecelao"]["pesos"] = pesos_tecelao
PATAS_NOVOS["col_tecelao"] = (golpes_tecelao_novos, BASE_TEC, [Mola(["veu"], 1.8, 0.35), Mola(["tear"], 1.6, 0.3)])
