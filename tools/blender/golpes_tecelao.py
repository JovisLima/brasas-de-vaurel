# Tecelão de Cinza: golpes e passada da aranha de osso (esqueleto e medidas em chefes/rig_tecelao.py).
# Aranha não quica: o corpo pesado quase flutua por cima das patas e tudo o que é dela é costura. As garras da frente são as
# agulhas; o casulo é o peso, chega depois e volta depois; os carretéis da coroa rodam quando ela puxa fio. Osso é duro: nada
# balança sozinho. Cada golpe tem os quadros e a pancada de scripts/golpes_colossos.py.
TRONCO_PATAS = (*TRONCO_PATAS, "abdome")

_REPOUSO = {n: (tuple(membro_tec(n + "_d")[2]), tuple((membro_tec(n + "_d")[3] - membro_tec(n + "_d")[2]).normalized())) for n in ("braco1", "braco2")}
BASE_TEC = {"abdome.frente": 0.0}


def _roda_fusos(P, voltas, k=1.0):
    """Os cinco carretéis giram no próprio eixo, um sim e um não ao contrário. `voltas` em radianos."""
    for i in FUSOS_TEC:
        a, b = fuso_tec(i)
        P.gira(f"fuso_{i}", (b - a).normalized(), voltas * (1 if i % 2 else -1) * k)


def _fia(pontos, antes=None):
    """extra() de um golpe: quanto os carretéis já rodaram em cada quadro."""
    def fn(P, f, sg=1):
        _roda_fusos(P, tr(f, pontos))
        if antes:
            antes(P, f, sg)
    return fn


def _presas(P, t, k=1.0, n=2):
    """As quatro garras apalpam o ar, uma de cada vez, sem repetir a vizinha."""
    for i in (1, 2):
        for l, sg in LADOS:
            b, f = f"braco{i}_{l}", 0.27 * i + (0.5 if sg < 0 else 0.0)
            P.gira(b + "_a", X, -0.10 * k * onda(t, n, f))
            P.gira(b + "_a", Z, sg * 0.07 * k * onda(t, 1, f + 0.2))
            P.gira(b + "_b", X, -0.12 * k * onda(t, n, f - 0.13))
            P.gira(b + "_c", X, 0.14 * k * onda(t, n, f - 0.25))


def anim_tecelao_novo(arm):
    """Os clipes de sempre: parado, andar, atacar e dano."""
    def parado(t):
        P = Pose()
        r = onda(t, 1, 0.1)
        olha = curva(t, [(0, 0), (0.12, 0), (0.2, 1), (0.4, 1), (0.5, -0.8), (0.72, -0.8), (0.82, 0), (1, 0)])
        P.move("raiz", (0.004 * olha, 0, 0.006 * r))
        P.gira("corpo", X, 0.014 * onda(t, 1, 0.2))
        P.gira("corpo", Z, 0.03 * olha)
        P.gira("abdome", X, 0.03 * onda(t, 1, 0.0))
        P.gira("cabeca", Z, 0.16 * olha)
        P.gira("cabeca", Y, 0.09 * curva(t, [(0, 0), (0.24, 0), (0.3, 1), (0.4, 1), (0.5, 0), (0.56, -1), (0.7, -1), (0.8, 0), (1, 0)]))
        _presas(P, t, 1.0, 2)
        _roda_fusos(P, TAU * t)
        return P

    def andar(t):
        P = Pose()
        P.move("raiz", (0.006 * onda(t, 1, 0.1), 0, 0))
        P.gira("corpo", Z, 0.026 * onda(t, 1, 0.2))
        P.gira("corpo", Y, 0.016 * onda(t, 1, 0.05))
        P.gira("abdome", Z, -0.045 * onda(t, 1, 0.06))
        P.gira("abdome", X, 0.018 * onda(t, 2, 0.1))
        P.gira("cabeca", Z, -0.03 * onda(t, 1, 0.2))
        _presas(P, t, 0.8, 1)
        _roda_fusos(P, TAU * t)
        return P

    def atacar(t):
        """Ergue as garras e finca as quatro juntas."""
        P = Pose()
        sobe = curva(t, [(0, 0), (0.4, 1), (0.49, 1.05), (GOLPE, -0.4), (0.62, -0.42), (0.8, -0.3), (1, 0)])
        alto, baixo = max(0, sobe), max(0, -sobe)
        P.gira("corpo", X, -0.2 * alto + 0.32 * baixo)
        P.gira("abdome", X, 0.14 * alto - 0.2 * baixo)
        P.move("raiz", (0, 0.03 * alto - 0.07 * baixo, 0.03 * alto - 0.09 * baixo))
        P.gira("cabeca", X, 0.15 * alto - 0.25 * baixo)
        for i in (1, 2):
            for l, sg in LADOS:
                P.gira(f"braco{i}_{l}_a", X, -0.55 * alto + 0.5 * baixo)
                P.gira(f"braco{i}_{l}_a", Z, sg * 0.2 * alto)
                P.gira(f"braco{i}_{l}_b", X, -0.35 * alto + 0.2 * baixo)
                P.gira(f"braco{i}_{l}_c", X, -0.3 * alto)
        _roda_fusos(P, 3.0 * alto)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.4, 0.75), (1, 0)])
        P.move("raiz", (0, 0.035 * k, -0.03 * k))
        P.gira("corpo", X, -0.1 * k)
        P.gira("corpo", Y, 0.05 * k)
        P.gira("abdome", X, 0.1 * k)
        P.gira("cabeca", X, 0.25 * k)
        for i in (1, 2):
            for l, sg in LADOS:  # recolhe as garras na frente da caveira
                P.gira(f"braco{i}_{l}_a", Z, -sg * 0.16 * k)
                P.gira(f"braco{i}_{l}_b", X, -0.4 * k)
        return P
    amostrar(arm, "parado", 120, parado)
    amostrar(arm, "andar", 44, andar)
    amostrar(arm, "atacar", 44, atacar, laco=False)
    amostrar(arm, "dano", 22, dano, laco=False)


def socos_tecelao():
    """Andando: o que ela faz com as garras sem parar as patas (golpe_por_cima.gd)."""
    def espeta(sgs):
        def fn(t):
            P = Pose()
            for i in (1, 2):
                a = 0.03 * (i - 1)
                arma = curva(t, [(0, 0), (0.36 + a, 1), (0.48 + a, 1.05), (GOLPE + a, 0), (1, 0)])
                vai = curva(t, [(0, 0), (0.48 + a, 0), (GOLPE + a, 1), (0.68, 1), (1, 0)])
                for l, sg in LADOS:
                    k = 1.0 if sg == sgs else 0.2
                    b = f"braco{i}_{l}"
                    P.gira(b + "_a", X, (-0.65 * arma + 0.42 * vai) * k)
                    P.gira(b + "_a", Z, sg * (0.35 * arma - 0.25 * vai) * k)
                    P.gira(b + "_b", X, (-0.5 * arma + 0.3 * vai) * k)
                    P.gira(b + "_c", X, (-0.35 * arma + 0.15 * vai) * k)
            P.gira("cabeca", X, 0.12 * curva(t, [(0, 0), (0.45, -1), (GOLPE, 1), (1, 0)]))
            return P
        return fn

    def varrer(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.38, 1), (0.46, 1), (0.66, -1), (0.8, -0.9), (1, 0)])
        abre = curva(t, [(0, 0), (0.38, 1), (0.8, 1), (1, 0)])
        for i in (1, 2):
            for l, sg in LADOS:
                P.gira(f"braco{i}_{l}_a", Z, 0.6 * arma + sg * 0.15 * abre)
                P.gira(f"braco{i}_{l}_a", X, 0.15 * abre)
                P.gira(f"braco{i}_{l}_c", X, -0.5 * abre)
        P.gira("cabeca", Z, 0.2 * arma)
        return P

    def lancar(t):
        P = Pose()
        arma = curva(t, [(0, 0), (0.42, 1), (0.5, 1), (0.62, 0), (1, 0)])
        solta = curva(t, [(0, 0), (0.5, 0), (0.62, 1), (0.75, 0.8), (1, 0)])
        P.gira("abdome", X, -0.12 * arma + 0.26 * solta)
        for i in (1, 2):
            for l, sg in LADOS:
                P.gira(f"braco{i}_{l}_a", X, -0.4 * arma + 0.1 * solta)
                P.gira(f"braco{i}_{l}_b", X, -0.4 * arma)
        _roda_fusos(P, 9.0 * suave(min(1.0, t / 0.8)) if t < 1 else 0.0)
        return P
    return {"soco_d": (38, espeta(1), False), "soco_e": (38, espeta(-1), False), "varrer": (42, varrer, False), "lancar": (44, lancar, False)}


def _tremor_tec(P, f, sg=1):
    """Rugido: o corpo todo treme e os fios zumbem."""
    k = tr(f, [(8, 0), (30, 0.6, 'l'), (34, 1), (56, 0.8), (66, 0)])
    P.gira("corpo", Z, 0.012 * k * math.sin(f * 3.1))
    P.gira("cabeca", Y, 0.05 * k * math.sin(f * 2.3))
    for i in (1, 2):
        for l, s_ in LADOS:
            P.gira(f"braco{i}_{l}_b", X, 0.05 * k * math.sin(f * 3.7 + i + s_))


def garra_tec(i, l, entra, sai, fim, alvo, mira):
    """Punho no espaço do corpo, no lado "d" (o "e" vira espelho). mira: para onde aponta a garra."""
    sg = 1 if l == "d" else -1
    v = lambda p: (sg * p[0], p[1], p[2])
    punho, rumo = _REPOUSO[f"braco{i}"]
    return {f"braco{i}_{l}": ([(entra, v(punho))] + [(q, v(p), *m) for q, p, *m in alvo] + [(fim, v(punho))],
                              [(max(0, entra - 2), 0), (entra + 6, 1), (sai, 1), (fim, 0)],
                              [(entra, v(rumo))] + [(q, v(p), *m) for q, p, *m in mira] + [(fim, v(rumo))], "corpo")}


def golpes_tecelao_novos(fases):
    G = lambda *a, **k: golpe_patas(fases, *a, **k)

    def todas(fn):
        r = {}
        for i in (1, 2):
            for l, _sg in LADOS:
                r.update(fn(i, l))
        return r

    # chicote: a garra sobe para trás com o corpo torcido e estala o fio por cima
    chicote = G(56, 30, {
        "raiz.z": [(0, 0), (14, -0.02), (24, 0.03), (30, -0.07, 'b'), (42, -0.06), (56, 0)],
        "raiz.y": [(0, 0), (16, 0.04), (24, 0.05), (30, -0.03, 'b'), (42, -0.025), (56, 0)],
        "raiz.x": [(0, 0), (16, -0.02), (24, -0.025), (30, 0.02, 'b'), (42, 0.015), (56, 0)],
        "corpo.giro": [(0, 0), (15, 0.22), (24, 0.3), (30, -0.22, 'b'), (42, -0.18), (56, 0)],
        "corpo.frente": [(0, 0), (14, -0.12), (24, -0.2), (30, 0.2, 'b'), (33, 0.22, 'f'), (42, 0.17), (56, 0)],
        "corpo.lado": [(0, 0), (16, -0.1), (24, -0.13), (30, 0.1, 'b'), (42, 0.08), (56, 0)],
        "abdome.giro": [(0, 0), (18, -0.12), (26, -0.18), (33, 0.2, 'b'), (44, 0.12), (56, 0)],
        "abdome.frente": [(0, 0), (24, 0.12), (32, -0.12, 'b'), (44, -0.06), (56, 0)],
        "cabeca.giro": [(0, 0), (15, -0.2), (24, -0.28), (30, 0.2, 'b'), (42, 0.15), (56, 0)],
    }, {**garra_tec(1, "d", 3, 45, 56, [(14, (.22, -.22, .72)), (23, (.18, -.06, .82)), (26, (.16, -.22, .82), 'l'), (28, (.12, -.42, .70), 'l'), (30, (.08, -.55, .50), 'l'), (34, (.05, -.55, .42), 'f'), (43, (.05, -.54, .43))],
                          [(14, (.2, .3, 1)), (23, (.1, .8, .7)), (26, (.05, .1, 1), 'l'), (28, (0, -.7, .7), 'l'), (30, (-.05, -1, -.25), 'l'), (34, (-.05, -.9, -.45), 'f'), (43, (-.05, -.9, -.4))]),
        **garra_tec(2, "d", 4, 45, 56, [(16, (.27, -.28, .50)), (24, (.27, -.24, .54)), (31, (.18, -.42, .33), 'b'), (43, (.18, -.41, .34))], [(24, (.4, -.4, .6)), (31, (0, -.6, -.8), 'b'), (43, (0, -.6, -.8))]),
        **garra_tec(1, "e", 4, 45, 56, [(16, (.10, -.46, .46)), (24, (.09, -.47, .47)), (31, (.24, -.38, .52), 'b'), (43, (.24, -.38, .51))], [(24, (-.2, -.7, -.6)), (31, (.4, -.6, -.4), 'b'), (43, (.4, -.6, -.4))])},
        anda=V_TEC, lados=True, sobe=0.06, extra=_fia([(0, 0), (22, 1.0), (32, 9.0, 'b'), (56, TAU * 2)]))

    # costura: uma agulha de cada vez, em ziguezague; no fim as quatro puxam a linha e ela empina
    pica = {"braco1_d": 26.0, "braco2_e": 30.2, "braco2_d": 34.4, "braco1_e": 38.6}

    def agulha(i, l):
        q = pica[f"braco{i}_{l}"]
        alto, baixo = ((.13, -.36, .70), (.10, -.50, .33)) if i == 1 else ((.22, -.34, .60), (.21, -.41, .32))
        meio = tuple(a + (b - a) * 0.4 for a, b in zip(baixo, alto))
        puxa = (.16, -.30, .72) if i == 1 else (.25, -.27, .58)
        chao = (0, -.25, -.97)
        return garra_tec(i, l, 3, 56, 67, [(12, alto), (q - 3.4, alto), (q, baixo, 'b'), (q + 3, baixo), (q + 7, meio), (46.5, meio), (51, puxa, 'b'), (56, puxa)],
                         [(12, (.1, -.75, .5)), (q - 3.4, (.05, -.9, .1)), (q, chao, 'b'), (46, chao), (51, (.1, -.7, .5), 'b'), (56, (.1, -.7, .4))])
    costura = G(68, 26, {
        "raiz.z": [(0, 0), (12, 0.03), (18, 0.03), (26, -0.06, 'b'), (45, -0.075), (51, 0.035, 'b'), (57, 0.03), (68, 0)],
        "raiz.y": [(0, 0), (12, 0.03), (26, -0.03, 'b'), (45, -0.035), (51, 0.04, 'b'), (57, 0.035), (68, 0)],
        "corpo.frente": [(0, 0), (12, -0.15), (18, -0.13), (26, 0.2, 'b'), (28, 0.12), (30.2, 0.2, 'b'), (32.3, 0.13), (34.4, 0.21, 'b'), (36.5, 0.14), (38.6, 0.22, 'b'), (45, 0.18), (51, -0.2, 'b'), (57, -0.16), (68, 0)],
        "corpo.giro": [(0, 0), (12, 0.08), (22, 0.1), (26, -0.1, 'b'), (30.2, 0.1, 'b'), (34.4, -0.1, 'b'), (38.6, 0.1, 'b'), (46, 0), (68, 0)],
        "corpo.lado": [(0, 0), (22, -0.04), (26, 0.06, 'b'), (30.2, -0.06, 'b'), (34.4, 0.06, 'b'), (38.6, -0.06, 'b'), (46, 0), (68, 0)],
        "abdome.frente": [(0, 0), (12, 0.08), (28, -0.1, 'b'), (45, -0.1), (53, 0.16, 'b'), (68, 0)],
        "cabeca.frente": [(0, 0), (12, 0.1), (26, -0.12), (45, -0.12), (52, 0.12), (68, 0)],
    }, todas(agulha), anda=V_TEC, sobe=0.05, treme=0.005, extra=_fia([(0, 0), (24, 1.5), (45, 8.0, 'l'), (52, 16.0, 'b'), (68, TAU * 3)]))

    # varredura: garras abertas em leque, fios esticados em volta e o corpo inteiro torcendo por cima das patas
    leque = lambda i: ((.22, -.48, .43), (.45, -.85, -.12)) if i == 1 else ((.255, -.38, .31), (.75, -.6, -.2))
    varrer = G(62, 30, {
        "raiz.z": [(0, 0), (16, -0.04), (25, -0.06), (36, -0.06), (46, -0.035), (62, 0)],
        "raiz.x": [(0, 0), (16, 0.03), (25, 0.04), (36, -0.04), (46, -0.03), (62, 0)],
        "corpo.giro": [(0, 0), (16, 0.45), (25, 0.55), (36, -0.55), (46, -0.46), (62, 0)],
        "corpo.lado": [(0, 0), (16, 0.08), (25, 0.1), (31, 0.0), (37, -0.1), (46, -0.07), (62, 0)],
        "corpo.frente": [(0, 0), (16, 0.03), (31, 0.09), (40, 0.05), (62, 0)],
        "abdome.giro": [(0, 0), (18, -0.16), (27, -0.24), (34, 0.05), (40, 0.24), (50, 0.12), (62, 0)],
        "cabeca.giro": [(0, 0), (17, -0.3), (25, -0.36), (37, 0.34), (46, 0.28), (62, 0)],
    }, todas(lambda i, l: garra_tec(i, l, 3, 46, 60, [(14, leque(i)[0]), (46, leque(i)[0])], [(14, leque(i)[1]), (46, leque(i)[1])])),
        anda=V_TEC, lados=True, sobe=0.05, extra=_fia([(0, 0), (14, 0.5), (25, 2.0), (38, 11.0, 'l'), (52, 17.0, 'f'), (62, TAU * 3)]))

    # teia: empina, junta o fio acima da cabeça, puxa a rede do céu de uma vez e depois aperta a malha no chão
    def puxa_teia(i, l):
        a, b, c = ((.09, -.27, .77), (.08, -.50, .34), (.17, -.48, .33)) if i == 1 else ((.16, -.27, .66), (.17, -.41, .32), (.25, -.36, .32))
        return garra_tec(i, l, 3, 64, 80, [(14, (.18, -.42, .5 if i == 1 else .42)), (28, a), (36, a), (40, b, 'b'), (44, b), (56, c), (64, c)],
                         [(14, (.3, -.8, .1)), (28, (-.35, -.15, 1)), (36, (-.35, -.15, 1)), (40, (0, -.35, -.95), 'b'), (56, (.35, -.35, -.9)), (64, (.35, -.35, -.9))])
    teia = G(86, 40, {
        "raiz.z": [(0, 0), (10, -0.03), (28, 0.06), (36, 0.065), (40, -0.07, 'b'), (42, -0.08, 'f'), (62, -0.07), (75, -0.02), (86, 0)],
        "raiz.y": [(0, 0), (28, 0.05), (36, 0.055), (40, -0.04, 'b'), (62, -0.03), (86, 0)],
        "corpo.frente": [(0, 0), (10, 0.06), (28, -0.3), (36, -0.34), (40, 0.2, 'b'), (42, 0.22, 'f'), (62, 0.17), (78, 0)],
        "abdome.frente": [(0, 0), (10, -0.05), (28, 0.22), (36, 0.25), (42, -0.12, 'b'), (62, -0.08), (78, 0)],
        "cabeca.frente": [(0, 0), (28, 0.05), (36, 0.05), (41, -0.12, 'b'), (62, -0.08), (78, 0)],
    }, todas(puxa_teia), treme=0.008, extra=_fia([(0, 0), (20, 1.0), (38, 6.0), (60, 22.0, 'l'), (78, 25.0, 'f'), (86, TAU * 4)]))

    # arremesso: fecha as garras, o casulo recua, a coroa inteira se debruça por cima e dispara os carretéis
    def abraca(i, l):
        junto, solta = ((.05, -.38, .52), (.19, -.42, .62)) if i == 1 else ((.10, -.36, .40), (.27, -.33, .44))
        return garra_tec(i, l, 3, 48, 64, [(15, junto), (27, junto), (34, solta, 'b'), (48, solta)],
                         [(15, (.3, -.4, -.85)), (27, (.3, -.4, -.85)), (34, (.6, -.5, .6), 'b'), (48, (.6, -.5, .5))])
    lancar = G(66, 34, {
        "raiz.z": [(0, 0), (16, -0.05), (27, -0.07), (34, 0.01, 'b'), (46, 0.0), (66, 0)],
        "raiz.y": [(0, 0), (16, 0.04), (27, 0.055), (34, -0.03, 'b'), (46, -0.02), (66, 0)],
        "corpo.frente": [(0, 0), (15, -0.08), (27, -0.12), (34, 0.12, 'b'), (48, 0.08), (66, 0)],
        "abdome.frente": [(0, 0), (15, -0.12), (27, -0.16), (34, 0.34, 'b'), (37, 0.38, 'f'), (48, 0.26), (66, 0)],
        "cabeca.frente": [(0, 0), (27, 0.1), (34, -0.15, 'b'), (48, -0.1), (66, 0)],
    }, todas(abraca), anda=V_TEC, sobe=0.05, extra=_fia([(0, 0), (14, 1.0), (27, 8.0), (40, 26.0, 'l'), (56, 30.0, 'f'), (66, TAU * 5)]))

    # invocar: abaixa a cara no chão e puxa a linha da terra, garra sobre garra, até ficar empinada
    def puxa_linha(i, l):
        a = (i == 1) == (l == "d")  # dois pares se revezam
        baixo, alto, fim = ((.08, -.48, .36), (.12, -.38, .62), (.13, -.27, .75)) if i == 1 else ((.16, -.42, .31), (.20, -.34, .52), (.21, -.26, .60))
        chao = (0, -.4, -.9)
        q = [(12, baixo), (18, baixo), (24, alto, 'b'), (30, baixo), (36, alto, 'b')] if a else [(14, alto), (18, alto), (24, baixo), (30, alto, 'b'), (35, baixo)]
        return garra_tec(i, l, 3, 60, 80, q + [(42, fim, 'b'), (58, fim)], [(12, chao), (35, chao), (42, (.35, -.3, .9), 'b'), (58, (.35, -.3, .9))])
    invocar = G(84, 42, {
        "raiz.z": [(0, 0), (13, -0.09), (22, -0.08), (32, -0.055), (42, 0.055, 'b'), (58, 0.05), (84, 0)],
        "raiz.y": [(0, 0), (13, -0.03), (32, -0.02), (42, 0.05, 'b'), (58, 0.045), (84, 0)],
        "corpo.frente": [(0, 0), (13, 0.2), (18, 0.21), (24, 0.13), (30, 0.16), (36, 0.06), (42, -0.3, 'b'), (58, -0.26), (84, 0)],
        "corpo.giro": [(0, 0), (14, -0.08), (24, 0.08), (30, -0.08), (36, 0.07), (42, 0), (84, 0)],
        "abdome.frente": [(0, 0), (13, -0.08), (32, -0.05), (44, 0.24, 'b'), (58, 0.2), (84, 0)],
        "cabeca.frente": [(0, 0), (13, -0.1), (42, 0.1, 'b'), (58, 0.08), (84, 0)],
    }, todas(puxa_linha), sobe=0.05, extra=_fia([(0, 0), (18, 0.5), (24, 3.0, 'b'), (30, 5.5, 'b'), (36, 8.0, 'b'), (44, 14.0, 'b'), (70, TAU * 3)]))

    # rugido: encolhe tremendo e explode empinada, com as quatro garras no ar
    rugido = G(80, 34, {
        "raiz.z": [(0, 0), (14, -0.06), (27, -0.085), (34, 0.06, 'b'), (56, 0.055), (80, 0)],
        "raiz.y": [(0, 0), (27, 0.02), (34, 0.05, 'b'), (56, 0.045), (80, 0)],
        "corpo.frente": [(0, 0), (14, 0.1), (27, 0.14), (34, -0.36, 'b'), (56, -0.32), (80, 0)],
        "abdome.frente": [(0, 0), (27, -0.06), (36, 0.3, 'b'), (56, 0.24), (80, 0)],
        "cabeca.frente": [(0, 0), (14, 0.12), (27, 0.16), (34, -0.12, 'b'), (56, -0.1), (80, 0)],
    }, todas(lambda i, l: garra_tec(i, l, 3, 57, 74, [(14, (.07, -.36, .46) if i == 1 else (.12, -.36, .38)), (27, (.06, -.34, .47) if i == 1 else (.11, -.34, .38)), (34, (.20, -.32, .74) if i == 1 else (.29, -.24, .56), 'b'), (57, (.20, -.32, .73) if i == 1 else (.29, -.24, .55))],
                                    [(27, (.2, -.5, -.8)), (34, (.35, -.35, .9) if i == 1 else (.85, -.3, .45), 'b'), (57, (.35, -.35, .9) if i == 1 else (.85, -.3, .45))])),
        extra=_fia([(0, 0), (30, 1.5), (38, 12.0, 'b'), (56, 22.0), (78, TAU * 4)], _tremor_tec))

    # pisada: empina e finca as quatro garras como estacas
    pisar = G(54, 30, {
        "raiz.z": [(0, 0), (10, -0.03), (22, 0.06), (25, 0.062), (30, -0.07, 'b'), (32, -0.08, 'f'), (42, -0.065), (54, 0)],
        "raiz.y": [(0, 0), (22, 0.05), (30, -0.05, 'b'), (42, -0.045), (54, 0)],
        "corpo.frente": [(0, 0), (22, -0.3), (25, -0.31), (30, 0.2, 'b'), (42, 0.17), (54, 0)],
        "abdome.frente": [(0, 0), (22, 0.18), (32, -0.12, 'b'), (42, -0.08), (54, 0)],
        "cabeca.frente": [(0, 0), (22, 0.12), (30, -0.1, 'b'), (54, 0)],
    }, todas(lambda i, l: garra_tec(i, l, 3, 44, 54, [(20, (.12, -.36, .72) if i == 1 else (.22, -.32, .58)), (25, (.12, -.36, .73) if i == 1 else (.22, -.32, .59)), (30, (.09, -.50, .34) if i == 1 else (.21, -.40, .32), 'b'), (43, (.09, -.50, .34) if i == 1 else (.21, -.40, .32))],
                                    [(25, (.1, -.85, .3)), (30, (0, -.25, -.97), 'b'), (43, (0, -.25, -.97))])), anda=V_TEC, treme=0.012)
    return {"chicote": chicote, "costura": costura, "varrer": varrer, "teia": teia, "lancar": lancar, "invocar": invocar, "rugido": rugido, "pisar": pisar}


PATAS_NOVOS["col_tecelao"] = (golpes_tecelao_novos, BASE_TEC, [])
