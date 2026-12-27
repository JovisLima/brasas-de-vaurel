# Carapaçu: golpes e passada do caranguejo com o castelo nas costas (esqueleto e medidas em chefes/rig_carapacu.py).
# Pinça grande na direita dele ("e"), pequena na esquerda ("d"). Casco e castelo são uma pedra só: quem trabalha são as
# pernas, o corpo inteiro e as pinças. Só o sino do campanário e os olhos chegam depois.

# guarda: pinças erguidas do chão, à frente da boca
BASE_CARA = {"garra_d.frente": 0.34, "garra_e.frente": 0.3, "garra_d.cotovelo": 0.2, "garra_e.cotovelo": 0.16, "garra_d.gira": 0.1, "garra_e.gira": 0.12,
             "garra_d.dedo": 0.12, "garra_e.dedo": 0.1}
_GD, _GE = (.12, -.40, .15), (-.02, -.42, .15)   # a ponta de cada pinça nessa guarda


def _guarda(P, k=1.0):
    for l, sg in LADOS:
        g = f"garra_{l}"
        P.gira(g + "_a", X, -k * BASE_CARA[g + ".frente"])
        P.gira(g + "_a", Z, sg * k * BASE_CARA[g + ".gira"])
        P.gira(g + "_b", X, -k * BASE_CARA[g + ".cotovelo"])


def _badala(P, f, pontos, periodo=20.0, de=0.0):
    """O sino do campanário toca: vai e volta na direção do vão do arco. `pontos` = força (rad) ao longo do clipe."""
    P.gira("sino", X, tr(f, pontos) * math.sin((f - de) * TAU / periodo))


def _olhar(P, t, n=1, k=1.0):
    """Os dois olhos varrem cada um para o seu lado, param, e voltam."""
    for i, o in enumerate(("olho_e", "olho_d")):
        a = curva((t * n + 0.37 * i) % 1.0, [(0, 0), (0.12, 1), (0.34, 0.9), (0.44, -0.7), (0.7, -0.6), (0.82, 0), (1, 0)])
        P.gira(o, Y, 0.3 * k * a)
        P.gira(o, X, 0.12 * k * a)


def anim_carapacu_novo(arm):
    """Os clipes de sempre: parado, andar, atacar e dano."""
    def parado(t):
        P = Pose()
        r = onda(t)
        P.move("raiz", (0.004 * onda(t, 1, 0.2), 0, 0.007 * r))
        P.gira("corpo", X, 0.012 * onda(t, 1, 0.1))
        _guarda(P, 1.0)
        for i, (l, sg) in enumerate(LADOS):
            P.gira(f"garra_{l}_a", X, 0.05 * onda(t, 1, 0.3 + 0.4 * i))
            P.gira(f"garra_{l}_b", X, 0.05 * onda(t, 1, 0.1 + 0.4 * i))
            # abre devagar e fecha num estalo, uma pinça de cada vez
            u = (t + 0.5 * i) % 1.0
            abre_dedo(P, f"garra_{l}", 0.1 + 0.42 * curva(u, [(0, 0), (0.3, 1), (0.36, 1), (0.385, 0), (0.42, 0.45), (0.46, 0.45), (0.48, 0), (1, 0)]))
        P.gira("cabeca", X, 0.03 * r)
        P.gira("sino", X, 0.05 * onda(t, 2, 0.4))
        _olhar(P, t)
        return P

    def andar(t):
        P = Pose()
        P.move("raiz", (0.006 * onda(t, 1, 0.1), 0, 0))
        P.gira("corpo", Y, 0.02 * onda(t, 1, 0.05))
        P.gira("corpo", Z, 0.03 * onda(t, 1, 0.25))
        P.gira("corpo", X, 0.012 * onda(t, 2, 0.15))
        P.gira("sino", X, 0.17 * onda(t, 1, 0.4))
        _guarda(P, 1.15)
        for i, (l, sg) in enumerate(LADOS):
            P.gira(f"garra_{l}_a", X, 0.07 * onda(t, 1, 0.5 * i))
            P.gira(f"garra_{l}_a", Z, sg * 0.05 * onda(t, 1, 0.2 + 0.5 * i))
            P.gira(f"garra_{l}_b", X, 0.05 * onda(t, 1, 0.5 * i - 0.12))
            abre_dedo(P, f"garra_{l}", 0.14 + 0.08 * onda(t, 1, 0.5 * i - 0.2))
        _olhar(P, t, 1, 0.5)
        return P

    def atacar(t):
        """As duas pinças sobem abertas e caem juntas à frente."""
        P = Pose()
        sobe = curva(t, [(0, 0), (0.4, 1), (0.49, 1.05), (GOLPE, -0.35), (0.62, -0.38), (0.8, -0.25), (1, 0)])
        alto, baixo = max(0, sobe), max(0, -sobe)
        abre = curva(t, [(0, 0), (0.34, 1), (0.5, 1), (GOLPE + 0.03, 0), (1, 0)])
        _guarda(P, 1.0)
        for l, sg in LADOS:
            P.gira(f"garra_{l}_a", X, -0.8 * alto + (0.55 if l == "d" else 0.4) * baixo)
            P.gira(f"garra_{l}_a", Z, sg * (0.45 * alto - 0.1 * baixo))
            P.gira(f"garra_{l}_b", X, -0.5 * alto + 0.1 * baixo)
            abre_dedo(P, f"garra_{l}", 0.1 + 0.6 * abre)
        P.gira("corpo", X, -0.16 * alto + 0.4 * baixo)
        P.move("raiz", (0, 0.03 * alto - 0.1 * baixo, 0.03 * alto - 0.08 * baixo))
        P.gira("cabeca", X, 0.12 * alto - 0.2 * baixo)
        return P

    def dano(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.18, 1), (0.4, 0.75), (1, 0)])
        P.move("raiz", (0, 0.035 * k, -0.035 * k))
        P.gira("corpo", X, -0.1 * k)
        P.gira("corpo", Y, 0.05 * k)
        P.move("cabeca", (0, 0.02 * k, 0.005 * k))
        _guarda(P, 1.0)
        for l, sg in LADOS:  # recolhe as pinças na frente da cara e baixa os olhos
            P.gira(f"garra_{l}_a", X, -0.35 * k)
            P.gira(f"garra_{l}_a", Z, -sg * 0.15 * k)
            P.gira(f"garra_{l}_b", X, -0.45 * k)
            abre_dedo(P, f"garra_{l}", 0.1 * (1 - k))
            P.gira(f"olho_{l}", X, 0.9 * k)
        return P
    amostrar(arm, "parado", 96, parado)
    amostrar(arm, "andar", 44, andar)
    amostrar(arm, "atacar", 44, atacar, laco=False)
    amostrar(arm, "dano", 22, dano, laco=False)


def socos_carapacu():
    """A pinçada dele andando: uma pinça recua aberta e morde à frente. As pernas seguem na passada (golpe_por_cima.gd)."""
    def pinca(sgs):
        def fn(t):
            P = Pose()
            arma = curva(t, [(0, 0), (0.36, 1), (0.48, 1.05), (GOLPE, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.48, 0), (GOLPE, 1), (0.68, 1), (1, 0)])
            morde = curva(t, [(0, 0), (0.3, 1), (0.52, 1), (GOLPE + 0.03, 0), (1, 0)])
            _guarda(P, 1.0)
            for l, sg in LADOS:
                k = 1.0 if sg == sgs else 0.2
                P.gira(f"garra_{l}_a", X, (-0.55 * arma + (0.32 if l == "d" else 0.22) * vai) * k)
                P.gira(f"garra_{l}_a", Z, sg * (0.6 * arma - 0.2 * vai) * k)
                P.gira(f"garra_{l}_b", X, (-0.6 * arma + 0.3 * vai) * k)
                P.gira(f"garra_{l}_b", Z, sg * 0.35 * arma * k)
                abre_dedo(P, f"garra_{l}", 0.1 + 0.65 * morde * k)
            P.gira("cabeca", X, 0.1 * arma - 0.08 * vai)
            return P
        return fn
    return {"soco_d": (38, pinca(1), False), "soco_e": (38, pinca(-1), False)}


def _pulsa_frio(P, f, sg=1):
    """Geada: com a pinça enterrada, o frio sai aos trancos."""
    k = tr(f, [(38, 0), (40, 1, 'l'), (58, 0.6), (62, 0)])
    pulso = max(0.0, math.sin((f - 38) * TAU / 7.0)) ** 2 * k
    P.gira("corpo", X, 0.028 * pulso)
    P.gira("cabeca", X, 0.05 * pulso)


def _estala_pinca(P, f, sg=1):
    """Rugido de caranguejo: as pinças abertas batem três vezes."""
    k = tr(f, [(30, 0), (32, 1, 'l'), (54, 1), (58, 0)])
    bate = abs(math.sin((f - 32) * math.pi / 8.0))
    for l, s_ in LADOS:
        abre_dedo(P, f"garra_{l}", 0.8 * bate * k)
        P.gira(f"olho_{l}", Y, 0.12 * k * math.sin(f * 2.1 + s_))
    _badala(P, f, [(30, 0), (34, 0.75, 'l'), (56, 0.6), (80, 0)], 17.0, 31.0)


def _fora_cara(l, i, k):
    x, y = PATAS_CARA[f"pata{i}_{l}"][3][:2]
    return (k * x / math.hypot(x, y), k * y / math.hypot(x, y))


def golpes_carapacu_novos(fases):
    G = lambda *a, **k: golpe_patas(fases, *a, **k)
    dois = lambda canal, pts: {canal % "d": pts, canal % "e": pts}
    # ergue a pinça fechada por cima da cabeça, nas pernas de trás, e o corpo inteiro desce com ela
    martelo = G(54, 30, {
        "raiz.z": [(0, 0), (10, 0.01), (22, 0.045), (26, 0.045), (30, -0.05, 'b'), (32, -0.056, 'f'), (42, -0.05), (54, 0)],
        "raiz.y": [(0, 0), (14, 0.045), (24, 0.06), (30, -0.085, 'b'), (42, -0.08), (54, 0)],
        "raiz.x": [(0, 0), (14, -0.02), (24, -0.03), (30, 0.014, 'b'), (42, 0.012), (54, 0)],
        "corpo.frente": [(0, 0), (12, -0.09), (24, -0.2), (30, 0.17, 'b'), (32, 0.19, 'f'), (42, 0.17), (54, 0)],
        "corpo.lado": [(0, 0), (14, -0.08), (24, -0.12), (30, 0.09, 'b'), (42, 0.08), (54, 0)],
        "corpo.giro": [(0, 0), (14, 0.12), (24, 0.17), (30, -0.13, 'b'), (42, -0.12), (54, 0)],
        "cabeca.frente": [(0, 0), (24, 0.14), (30, -0.12, 'b'), (42, -0.1), (54, 0)],
        "garra_d.dedo": [(0, 0), (12, 0.7), (18, 0.75), (21, -0.1, 'b')],
        "garra_e.frente": [(0, 0), (16, 0.3), (24, 0.35), (30, 0.06, 'b'), (42, 0.08), (54, 0)],
        "garra_e.gira": [(0, 0), (16, 0.25), (30, 0.4), (42, 0.35), (54, 0)],
        "garra_e.dedo": [(0, 0), (24, 0.3), (32, 0.5), (42, 0.4), (54, 0)],
    }, {"garra_d": ([(4, _GD), (13, (0.26, -0.36, 0.46)), (22, (0.21, -0.2, 0.66)), (26, (0.2, -0.19, 0.67), 'l'), (28, (0.15, -0.42, 0.48), 'l'),
                     (30, (0.08, -0.5, 0.012), 'b'), (54, (0.08, -0.5, 0.012))], [(2, 0), (12, 1), (43, 1), (51, 0)])},
        anda=V_CARA, lados=True, treme=0.014,
        patas={"pata1_d": [(8, 30, (0.02, -0.06), [(17, (0.035, -0.06, 0.12)), (25, (0.035, -0.09, 0.14))])]})

    # abaixa, abre os dois braços por cima das pernas da frente e fecha num corte só
    tesoura = G(56, 29, {
        "raiz.z": [(0, 0), (12, -0.04), (23, -0.05), (29, -0.02, 'b'), (42, -0.02), (56, 0)],
        "raiz.y": [(0, 0), (14, 0.05), (23, 0.065), (29, -0.1, 'b'), (31, -0.108, 'f'), (42, -0.095), (56, 0)],
        "corpo.frente": [(0, 0), (14, -0.08), (23, -0.11), (29, 0.12, 'b'), (42, 0.11), (56, 0)],
        "cabeca.frente": [(0, 0), (22, 0.08), (29, -0.1, 'b'), (42, -0.08), (56, 0)],
        **dois("garra_%s.dedo", [(0, 0), (12, 0.75), (26, 0.85), (29, -0.1, 'b'), (34, 0.05), (56, 0)]),
    }, {"garra_d": ([(4, _GD), (12, (0.36, -0.36, 0.34)), (23, (0.45, -0.24, 0.42)), (26, (0.4, -0.42, 0.34), 'l'), (28, (0.2, -0.55, 0.26), 'l'), (29, (0.05, -0.58, 0.22), 'l'),
                     (33, (0.08, -0.56, 0.2), 'f'), (56, (0.08, -0.56, 0.2))], [(2, 0), (11, 1), (43, 1), (52, 0)]),
        "garra_e": ([(4, _GE), (12, (-0.4, -0.38, 0.34)), (23, (-0.54, -0.24, 0.44)), (26, (-0.46, -0.45, 0.32), 'l'), (28, (-0.2, -0.6, 0.2), 'l'), (29, (-0.02, -0.62, 0.15), 'l'),
                     (33, (-0.06, -0.6, 0.14), 'f'), (56, (-0.06, -0.6, 0.14))], [(2, 0), (11, 1), (43, 1), (52, 0)])},
        anda=V_CARA, treme=0.01)

    # agacha e a pinça rala o chão de um lado ao outro, levada pelo corpo que gira em cima das patas
    varrer = G(60, 32, {
        "raiz.z": [(0, 0), (14, -0.045), (25, -0.07), (36, -0.07), (46, -0.04), (60, 0)],
        "raiz.x": [(0, 0), (16, 0.03), (25, 0.04), (36, -0.035), (46, -0.03), (60, 0)],
        "raiz.y": [(0, 0), (16, 0.03), (25, 0.03), (33, -0.07, 'b'), (46, -0.05), (60, 0)],
        "corpo.giro": [(0, 0), (16, 0.24), (25, 0.32), (37, -0.32), (46, -0.27), (60, 0)],
        "corpo.lado": [(0, 0), (16, 0.08), (25, 0.13), (31, 0.1), (37, -0.05), (60, 0)],
        "corpo.frente": [(0, 0), (16, 0.03), (25, 0.05), (32, 0.13), (38, 0.11), (46, 0.08), (60, 0)],
        "cabeca.giro": [(0, 0), (16, -0.1), (25, -0.12), (37, 0.1), (46, 0.08), (60, 0)],
        "garra_d.dedo": [(0, 0), (16, 0.45), (25, 0.5), (38, 0.45), (46, 0, 'b')],
        "garra_e.frente": [(0, 0), (16, 0.35), (25, 0.45), (37, 0.05), (46, 0.0), (60, 0)],
        "garra_e.gira": [(0, 0), (16, -0.1), (37, 0.45), (46, 0.35), (60, 0)],
    }, {"garra_d": ([(4, _GD), (14, (0.44, -0.3, 0.36)), (22, (0.5, -0.22, 0.32)), (26, (0.49, -0.3, 0.1), 'l'), (28, (0.44, -0.42, 0.03), 'l'), (30, (0.32, -0.52, 0.03), 'l'),
                     (32, (0.13, -0.58, 0.03), 'l'), (34, (-0.07, -0.57, 0.02), 'l'), (36, (-0.22, -0.5, 0.08), 'l'), (41, (-0.26, -0.42, 0.26), 'f'), (60, (-0.2, -0.4, 0.26))],
                    [(3, 0), (13, 1), (43, 1), (54, 0)])},
        anda=V_CARA, lados=True)

    # empina, junta o frio lá em cima e enterra a pinça até o punho
    geada = G(82, 36, {
        "raiz.z": [(0, 0), (10, -0.03), (24, 0.06), (31, 0.065), (36, -0.055, 'b'), (38, -0.062, 'f'), (58, -0.06), (67, -0.02), (82, 0)],
        "raiz.y": [(0, 0), (24, 0.06), (31, 0.065), (36, -0.06, 'b'), (58, -0.06), (82, 0)],
        "corpo.frente": [(0, 0), (10, 0.05), (24, -0.22), (31, -0.25), (36, 0.17, 'b'), (38, 0.19, 'f'), (58, 0.18), (66, 0.04), (82, 0)],
        "corpo.lado": [(0, 0), (24, -0.08), (31, -0.09), (36, 0.07, 'b'), (58, 0.07), (68, 0)],
        "cabeca.frente": [(0, 0), (24, 0.14), (36, -0.1, 'b'), (58, -0.1), (74, 0)],
        "garra_d.dedo": [(0, 0), (14, 0.8), (28, 0.85), (33, -0.1, 'b')],
        "garra_e.dedo": [(0, 0), (20, 0.5), (34, 0.5), (60, 0.4), (74, 0)],
    }, {"garra_d": ([(4, _GD), (12, (0.2, -0.42, 0.24)), (24, (0.2, -0.24, 0.68)), (31, (0.19, -0.22, 0.69), 'l'), (33, (0.15, -0.42, 0.46), 'l'), (36, (0.09, -0.47, -0.055), 'b'),
                     (59, (0.09, -0.47, -0.055)), (66, (0.13, -0.47, 0.22), 'b'), (82, _GD)], [(2, 0), (11, 1), (67, 1), (77, 0)]),
        "garra_e": ([(4, _GE), (14, (-0.3, -0.42, 0.2)), (24, (-0.36, -0.36, 0.42)), (31, (-0.37, -0.35, 0.43)), (34, (-0.32, -0.44, 0.2), 'l'), (37, (-0.23, -0.44, 0.02), 'b'), (62, (-0.23, -0.44, 0.02)), (82, _GE)],
                    [(2, 0), (13, 1), (61, 1), (74, 0)])},
        lados=True, extra=_pulsa_frio, treme=0.014,
        patas={"pata1_d": [(9, 36, (0.03, -0.045), [(18, (0.045, -0.045, 0.12)), (31, (0.045, -0.07, 0.15))]), (70, 79, (0.0, 0.0))],
               "pata1_e": [(13, 36, (-0.03, -0.035), [(22, (-0.035, -0.035, 0.08)), (31, (-0.035, -0.05, 0.1))]), (72, 81, (0.0, 0.0))]})

    # sobe nas pontas das patas, abre as pinças para o céu e larga o castelo inteiro de barriga no chão
    torre = G(88, 40, {
        "raiz.z": [(0, 0), (8, -0.05), (25, 0.06), (34, 0.075), (40, -0.134, 'b'), (42, -0.142, 'f'), (58, -0.136), (74, -0.02), (88, 0)],
        "corpo.frente": [(0, 0), (8, 0.04), (25, -0.1), (34, -0.12), (40, 0.015, 'b'), (58, 0.012), (80, 0)],
        "cabeca.y": [(0, 0), (30, -0.008), (40, 0.02, 'b'), (58, 0.018), (78, 0)],
        "cabeca.z": [(0, 0), (36, 0), (41, 0.012, 'b'), (58, 0.01), (78, 0)],
        **dois("garra_%s.dedo", [(0, 0), (12, 0.75), (36, 0.85), (41, 0.2, 'b'), (60, 0.3), (80, 0)]),
    }, {"garra_d": ([(4, _GD), (16, (0.36, -0.36, 0.48)), (26, (0.34, -0.22, 0.64)), (35, (0.32, -0.2, 0.67), 'l'), (40, (0.32, -0.42, 0.015), 'b'), (60, (0.32, -0.42, 0.015)),
                     (88, _GD)], [(2, 0), (13, 1), (62, 1), (80, 0)]),
        "garra_e": ([(4, _GE), (16, (-0.42, -0.36, 0.48)), (26, (-0.4, -0.22, 0.68)), (35, (-0.38, -0.2, 0.71), 'l'), (40, (-0.36, -0.46, 0.015), 'b'), (60, (-0.36, -0.46, 0.015)),
                     (88, _GE)], [(2, 0), (13, 1), (62, 1), (80, 0)])},
        treme=0.008, extra=lambda P, f, sg=1: _badala(P, f, [(39, 0), (41, 0.7, 'l'), (62, 0.45), (88, 0)], 21.0, 40.0),
        patas={f"pata{i}_{l}": [(3 + 2 * ((i * 2 + (l == "d") * 3) % 5), 13 + 2 * ((i * 2 + (l == "d") * 3) % 5), _fora_cara(l, i, 0.03)), (66 + 3 * i, 76 + 3 * i, (0.0, 0.0))]
               for i in range(1, 4) for l in "de"})

    # o castelo vira funda: o corpo inteiro vai para trás e volta como um estalo, as pinças seguram o chão
    lancar = G(66, 36, {
        "raiz.z": [(0, 0), (12, -0.03), (28, 0.0), (36, -0.035, 'b'), (50, -0.03), (66, 0)],
        "raiz.y": [(0, 0), (14, 0.02), (28, 0.045), (36, -0.085, 'b'), (50, -0.07), (66, 0)],
        "corpo.frente": [(0, 0), (14, -0.08), (28, -0.24), (32, -0.25), (36, 0.19, 'b'), (38, 0.21, 'f'), (50, 0.16), (66, 0)],
        "corpo.lado": [(0, 0), (12, 0.05), (20, -0.05), (28, 0.03), (36, 0), (66, 0)],
        "cabeca.frente": [(0, 0), (28, 0.12), (36, -0.12, 'b'), (50, -0.1), (66, 0)],
        **dois("garra_%s.dedo", [(0, 0), (12, 0.45), (44, 0.45), (60, 0)]),
    }, {"garra_d": ([(4, _GD), (12, (0.2, -0.36, 0.015), 'b'), (66, (0.2, -0.36, 0.015))], [(2, 0), (12, 1), (47, 1), (58, 0)]),
        "garra_e": ([(4, _GE), (14, (-0.21, -0.41, 0.015), 'b'), (66, (-0.21, -0.41, 0.015))], [(2, 0), (14, 1), (47, 1), (58, 0)])},
        anda=V_CARA, treme=0.01)

    rugido = G(80, 32, {
        "raiz.z": [(0, 0), (14, -0.06), (24, -0.07), (32, 0.045, 'b'), (56, 0.04), (80, 0)],
        "raiz.y": [(0, 0), (22, 0.03), (32, -0.03, 'b'), (56, -0.03), (80, 0)],
        "corpo.frente": [(0, 0), (14, 0.08), (24, 0.1), (32, -0.19, 'b'), (56, -0.16), (80, 0)],
        "cabeca.frente": [(0, 0), (24, 0.1), (32, -0.12, 'b'), (56, -0.1), (80, 0)],
        "cabeca.y": [(0, 0), (24, 0.015), (32, -0.012, 'b'), (56, -0.01), (80, 0)],
    }, {"garra_d": ([(4, _GD), (16, (0.1, -0.4, 0.14)), (24, (0.09, -0.39, 0.13)), (33, (0.34, -0.3, 0.55), 'b'), (56, (0.36, -0.3, 0.53)), (80, _GD)], [(2, 0), (13, 1), (57, 1), (72, 0)]),
        "garra_e": ([(4, _GE), (16, (-0.06, -0.42, 0.14)), (24, (-0.05, -0.41, 0.13)), (33, (-0.42, -0.32, 0.6), 'b'), (56, (-0.44, -0.32, 0.58)), (80, _GE)], [(2, 0), (13, 1), (57, 1), (72, 0)])},
        extra=_estala_pinca)

    invocar = G(76, 36, {
        "raiz.z": [(0, 0), (16, -0.05), (36, 0.035, 'b'), (54, 0.03), (76, 0)],
        "corpo.frente": [(0, 0), (16, 0.07), (36, -0.16, 'b'), (54, -0.13), (76, 0)],
        "corpo.giro": [(0, 0), (18, 0.08), (28, -0.08), (38, 0), (76, 0)],
        "cabeca.frente": [(0, 0), (20, 0.08), (36, -0.12), (54, -0.1), (76, 0)],
        **dois("garra_%s.dedo", [(0, 0), (30, 0.1), (38, 0.85, 'b'), (54, 0.75), (70, 0)]),
    }, {"garra_d": ([(4, _GD), (12, (0.14, -0.47, 0.015), 'b'), (18, (0.15, -0.45, 0.17)), (24, (0.12, -0.48, 0.015), 'b'), (36, (0.22, -0.34, 0.6), 'b'), (54, (0.24, -0.34, 0.58)),
                     (76, _GD)], [(2, 0), (10, 1), (55, 1), (70, 0)]),
        "garra_e": ([(4, _GE), (12, (-0.12, -0.44, 0.18)), (18, (-0.1, -0.5, 0.015), 'b'), (24, (-0.12, -0.46, 0.18)), (29, (-0.08, -0.5, 0.015), 'b'), (38, (-0.26, -0.36, 0.66), 'b'), (54, (-0.28, -0.36, 0.64)),
                     (76, _GE)], [(2, 0), (10, 1), (55, 1), (70, 0)])})

    # empina com as quatro patas da frente no ar e finca todas de uma vez
    pisar = G(52, 28, {
        "raiz.z": [(0, 0), (10, -0.02), (22, 0.05), (28, -0.045, 'b'), (30, -0.05, 'f'), (40, -0.045), (52, 0)],
        "raiz.y": [(0, 0), (22, 0.06), (28, -0.035, 'b'), (40, -0.035), (52, 0)],
        "corpo.frente": [(0, 0), (22, -0.27), (24, -0.28), (28, 0.09, 'b'), (40, 0.08), (52, 0)],
        "corpo.lado": [(0, 0), (22, -0.06), (28, 0.045, 'b'), (52, 0)],
        "cabeca.frente": [(0, 0), (22, 0.14), (28, -0.08, 'b'), (52, 0)],
        **dois("garra_%s.frente", [(0, 0), (22, 0.45), (28, 0.05, 'b'), (52, 0)]),
        **dois("garra_%s.gira", [(0, 0), (22, 0.5), (28, 0.25, 'b'), (52, 0)]),
        **dois("garra_%s.dedo", [(0, 0), (20, 0.65), (28, 0, 'b')]),
    }, anda=V_CARA, lados=True, treme=0.013,
        patas={"pata1_d": [(6, 28, (0.02, -0.07), [(16, (0.03, -0.07, 0.17)), (24, (0.03, -0.09, 0.2))])],
               "pata1_e": [(8, 28, (-0.02, -0.06), [(17, (-0.03, -0.06, 0.15)), (24, (-0.03, -0.08, 0.17))])],
               "pata2_d": [(7, 28, (0.02, -0.03), [(16, (0.03, -0.03, 0.09)), (24, (0.03, -0.04, 0.11))])],
               "pata2_e": [(9, 28, (-0.02, -0.03), [(17, (-0.03, -0.03, 0.08)), (24, (-0.03, -0.04, 0.1))])]})
    return {"martelo": martelo, "tesoura": tesoura, "varrer": varrer, "geada": geada, "torre": torre, "lancar": lancar, "rugido": rugido, "invocar": invocar, "pisar": pisar}


MOLAS_CARA = [Mola(["olho_e", "olho_d"], 2.6, 0.3, 0.8), Mola(["sino"], 1.1, 0.12, 0.35)]
PATAS_NOVOS = {"col_carapacu": (golpes_carapacu_novos, BASE_CARA, MOLAS_CARA)}
