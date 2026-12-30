# Eco-de-Pedra: passada, golpes, fúria e morte do golem do cânion (esqueleto e medidas em chefes/rig_eco.py).
#
# Dezenove pedras empilhadas, cada uma dura como pedra: nada balança, nada amolece. O que dá vida a ele é o PESO: demora para
# sair do lugar, cai de uma vez, bate e para seco, e aí tudo o que está solto em cima dele (arco, agulhas, montes dos ombros)
# estremece e assenta. Dois limites do corpo: o tronco não passa de uns 35 graus para a frente (senão o arco das costas entra
# na frente do punho), e o monte do ombro acompanha o braço que sobe, para a pedra do braço não atravessá-lo.
# Quadros e pancadas são os do kit "eco" em scripts/golpes_colossos.gd; as peças de cada golpe, em scripts/vfx_golpes/eco.gd.
BASE_ECO = {"quadril.z": -0.012, "coluna.frente": 0.13, "peito.frente": 0.09, "cabeca.frente": 0.02,
            "braco_d.frente": 0.28, "braco_e.frente": 0.28, "braco_d.abre": 0.05, "braco_e.abre": 0.05, "braco_d.cotovelo": 0.18, "braco_e.cotovelo": 0.18}
SOLTAS_ECO = ("arco_c", "arco_d", "arco_e", *AGULHAS_ECO, "ombreira_d", "ombreira_e")


def _chocalho(P, f, k, passo=2.3):
    """As pedras soltas batem umas nas outras: cada uma no seu tempo, sem sair do lugar. k em radianos."""
    if k <= 1e-4:
        return
    for i, n in enumerate(SOLTAS_ECO):
        a = k * (0.35 if n.startswith(("arco", "ombreira")) else 1.0)
        P.gira(n, X, a * math.sin(f * passo + 1.9 * i))
        P.gira(n, Y, a * math.sin(f * (passo + 0.5) + 2.7 * i))


def pose_eco(g, base, f):
    """A pose das trilhas, mais o que só ele tem: o queixo que abre e as pedras soltas que estremecem depois da pancada."""
    P = pose_do_golpe(g, base, f)
    P.gira("queixo", X, max(0.0, tr(f, g.trilhas["queixo.abre"])) if "queixo.abre" in g.trilhas else 0.0)
    if g.treme:
        _chocalho(P, f, 2.2 * g.treme * tr(f, [(g.bate - 0.5, 0), (g.bate + 0.5, 1, 'l'), (g.bate + 11, 0, 'f')]))
    return P


class GolpeEco(Golpe):
    def pose(self, base, f):
        return pose_eco(self, base, f)


class QuedaEco(Queda):
    def pose(self, base, f):
        return pose_eco(self, base, f)


def ombros_do_eco(esq, base=BASE_ECO, tetos=(1.0, 0.32, 0.3), ganhos=(0.6, 0.3, 0.25)):
    """O monte do ombro (com as agulhas) vai atrás do braço: gira bem quando o braço sobe para a frente, pouco quando abre, porque
    ali as agulhas bateriam no arco. Medido a partir da postura de guarda, em que ele fica como foi esculpido. `tetos` e `ganhos`:
    até quanto e em que proporção ele acompanha, em volta de X, Y e Z."""
    def giro(q, l):
        b = esq.loc[f"braco_{l}_a"].to_quaternion()
        r = b @ q @ b.inverted()
        r = r if r.w >= 0 else -r
        e, a = r.to_axis_angle()
        return e * a
    P = Pose()
    for l, sg in LADOS:
        braco(P, l, sg, frente=base["braco_d.frente"], abre=base["braco_d.abre"])
    guarda = {l: giro(esq.pose(P)[f"braco_{l}_a"][0], l) for l in "de"}

    def acabar(po):
        for l in "de":
            v = giro(po[f"braco_{l}_a"][0], l) - guarda[l]
            v = Vector([math.copysign(teto * (1 - math.exp(-abs(x) * k / teto)), x) for x, teto, k in zip(v, tetos, ganhos)])
            o = esq.loc[f"ombreira_{l}"].to_quaternion()
            if v.length > 1e-5:
                po[f"ombreira_{l}"][0] = o.inverted() @ Quaternion(v.normalized(), v.length) @ o @ po[f"ombreira_{l}"][0]
    return acabar


# ================================================================ passada e o dia a dia

MARCHA_ECO = (72, 0.64, 0.133, 0.055)


def _altura_da_perna(esq, pn, m, sola):
    """Quanto o quadril desce em cada quadro para a perna de apoio ficar quase esticada, sem subir e descer a cada passo."""
    alto = []
    for f in range(m.quadros):
        z = 0.0
        for l in "de":
            d, _, u, k = m.pe(l, f / m.quadros)
            if u is None:
                junta = esq.rep[f"perna_{l}_a"].translation
                comp = 0.993 * sum(esq.comp[o] for o in pn.pes[l]["ossos"])
                longe = junta - (pn.pes[l]["pisa"] + pn.meio[l] + d + pn.rolar(l, sola(u, k)))
                z = min(z, math.sqrt(max(0.0, comp ** 2 - longe.x ** 2 - longe.y ** 2)) - longe.z)
        alto.append(z)
    n = len(alto)
    baixo = [min(alto[(i + k) % n] for k in range(-5, 6)) for i in range(n)]
    macio = [sum(baixo[(i + k) % n] for k in range(-5, 6)) / 11 for i in range(n)]
    fundo = min(macio)
    return [fundo + 0.4 * (z - fundo) for z in macio]


def anim_eco_novo(arm):
    esq = Esqueleto(arm)
    esq.acabar = ombros_do_eco(esq)
    pn = pernas_dois(esq, Pele(arm, esq))
    m = Marcha(*MARCHA_ECO, {"d": 0.0, "e": 0.5})

    def guarda(P, k=1.0):
        P.move("quadril", (0, 0, BASE_ECO["quadril.z"]))
        for o in ("coluna", "peito", "cabeca"):
            P.gira(o, X, k * BASE_ECO[o + ".frente"])
        P.gira("cabeca", X, -0.55 * k * (BASE_ECO["coluna.frente"] + BASE_ECO["peito.frente"]))
        for l, sg in LADOS:
            braco(P, l, sg, frente=BASE_ECO["braco_d.frente"], abre=BASE_ECO["braco_d.abre"], cotovelo=BASE_ECO["braco_d.cotovelo"])
        return P

    # ---- parado: respira como a terra respira; de vez em quando troca o peso de perna e olha para um lado e para o outro
    def parado(t):
        P = guarda(Pose())
        f = t * 140
        peso = curva(t, [(0, -1), (0.30, -1), (0.42, 1), (0.80, 1), (0.92, -1), (1, -1)])
        olha = curva(t, [(0, 0), (0.08, 0), (0.16, 1), (0.34, 1), (0.46, -0.9), (0.68, -0.9), (0.78, 0), (1, 0)])
        ar = onda(t, 2, 0.05)
        P.move("quadril", (0.017 * peso, 0, -0.002 - 0.002 * ar))
        P.gira("quadril", Y, 0.012 * peso)
        P.gira("coluna", Y, -0.016 * peso)
        P.gira("coluna", X, -0.012 * ar)
        P.gira("peito", X, -0.02 * ar)
        P.gira("peito", Z, 0.05 * olha)
        P.gira("cabeca", Z, 0.30 * olha)
        P.gira("cabeca", Y, 0.05 * olha)
        P.gira("cabeca", X, 0.03 * ar)
        P.gira("queixo", X, 0.05 * max(0.0, -ar) + 0.10 * pulso(t, 0.40, 0.05))
        for l, sg in LADOS:
            P.gira(f"clavicula_{l}", Y, -sg * 0.03 * ar)
            braco(P, l, sg, frente=0.02 * ar + 0.03 * sg * peso, cotovelo=0.03 * ar)
            P.gira(f"mao_{l}", X, -0.10 * pulso(t, 0.40 if sg > 0 else 0.90, 0.05))
        # cada vez que o peso assenta na outra perna, as pedras soltas estalam
        _chocalho(P, f, 0.010 * (math.exp(-abs(f - 59) / 3.0) + math.exp(-abs(f - 129) / 3.0)))
        return P

    # ---- andar: cada passo é uma queda que ele segura; o pé crava, o corpo assenta seco e as pedras das costas estremecem
    def sola(u, k):
        return 0.42 * suave((k - 0.62) / 0.38) if u is None else 0.42 * (1 - suave(u / 0.6)) - 0.10 * suave((u - 0.55) / 0.35)

    alto = _altura_da_perna(esq, pn, m, sola)

    def andar(t):
        P = guarda(Pose())
        f = t * m.quadros
        c = math.cos(TAU * t)                       # 1 com o pé "d" na frente, chegando
        x = math.cos(TAU * (t - 0.30))              # 1 com o peso todo na perna "d"
        cai = sum(math.exp(-((f - q) % m.quadros) / 2.2) for q in (0, m.quadros / 2))       # 1 na pisada, some em uns 6 quadros
        chega = sum(suave(1 - ((q - f) % m.quadros) / 7.0) for q in (0, m.quadros / 2))     # sobe antes da pisada
        P.move("quadril", (0.030 * x, 0, alto[round(f) % m.quadros] - BASE_ECO["quadril.z"] + 0.006 * chega - 0.004 * cai))
        P.gira("quadril", Z, -0.075 * c)
        P.gira("quadril", Y, 0.020 * x)
        P.gira("coluna", Y, 0.022 * x)
        P.gira("coluna", Z, 0.095 * c)
        P.gira("coluna", X, 0.030 + 0.022 * cai - 0.012 * chega)
        P.gira("peito", Z, 0.085 * math.cos(TAU * (t - 0.03)))
        P.gira("peito", X, 0.012 * cai)
        P.gira("cabeca", Z, -0.09 * c)
        P.gira("cabeca", Y, -0.03 * x)
        P.gira("cabeca", X, -0.028 * cai)
        P.gira("queixo", X, 0.05 * cai)
        for l, sg in LADOS:
            # o braço vai com a perna do outro lado, um pouco atrasado, e o punho chega à frente com o cotovelo mais dobrado
            vai = -sg * math.cos(TAU * (t - 0.045))
            braco(P, l, sg, frente=0.21 * vai + 0.02, cotovelo=0.08 * max(0.0, vai), abre=0.02)
            P.gira(f"clavicula_{l}", Z, -sg * 0.05 * vai)
            perna(P, l, coxa=0.32 * m.pe(l, t)[1], joelho=0.55 * m.pe(l, t)[1], sg=sg)
        _chocalho(P, f % (m.quadros / 2), 0.020 * cai)
        return P

    def pes(t):
        r, so = {}, {}
        for l in "de":
            d, _, u, k = m.pe(l, t)
            so[l] = sola(u, k)
            r[l] = d + pn.meio[l]
        return r, so

    amostrar_fluido(arm, "parado", 140, parado, True, pn, None, (), esq)
    amostrar_fluido(arm, "andar", m.quadros, andar, True, pn, pes, (), esq)
    gravar_golpes(arm, esq, pn, BASE_ECO, {**CURTOS_ECO, **ECO}, ())
    v = MORTE_ECO
    v.ossos = set(esq.ordem)
    pn.joelho = JOELHOS
    amostrar_fluido(arm, "morrer", v.quadros, lambda t: v.pose(BASE_ECO, t * v.quadros), False, pn, pes_do_golpe(v, pn), (), esq, cai=False,
                    antes=lambda po, t: prender_maos(esq, v, po, t * v.quadros), fim=lambda poses: desabar(arm, esq, poses))
    guardar_velocidade("col_eco", m)


# ================================================================ os golpes

def _dois(canal, pts):
    return {canal % "d": pts, canal % "e": pts}


def _espelha(alvos):
    """As duas mãos juntas: a "e" faz o que a "d" faz, do outro lado (os alvos e, se houver, a mira)."""
    vira = lambda pts: [(p[0], (-p[1][0], *p[1][1:]), *p[2:]) for p in pts]
    pts, pesos, *resto = alvos
    return {"d": alvos, "e": (vira(pts), pesos, *map(vira, resto[:1]), *resto[1:])}


def _treme_rugido(P, f, sg=1):
    """Puxando o ar, o corpo inteiro vibra cada vez mais forte e as pedras soltas chocalham; no rugido, tudo treme do peito para fora."""
    k = tr(f, [(14, 0), (72, 1, 'l'), (77, 0.3), (79, 1.3), (92, 0.7), (102, 0)])
    P.gira("coluna", X, 0.010 * k * math.sin(f * 2.9))
    P.gira("peito", Z, 0.010 * k * math.sin(f * 3.7 + 1))
    P.gira("queixo", X, 0.05 * k * math.sin(f * 2.6))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.014 * k * math.sin(f * 3.3 + s_))
    _chocalho(P, f, 0.045 * k)


ECO = {
    # Martelo de um braço: recua no pé direito, o punho sobe acima da cabeça, o pé esquerdo dá o passo e o corpo cai junto.
    "soco": GolpeEco(52, 30, {
        "quadril.y": [(0, 0), (12, 0.035), (22, 0.04), (30, -0.09, 'b'), (41, -0.088), (52, -0.005)],
        "quadril.x": [(0, 0), (12, 0.035), (22, 0.04), (30, -0.03), (41, -0.03), (52, 0)],
        "quadril.z": [(0, 0), (8, -0.03), (21, -0.004), (30, -0.105, 'b'), (32, -0.113, 'f'), (41, -0.105), (52, 0)],
        "quadril.frente": [(0, 0), (16, -0.06), (23, -0.08), (30, 0.14, 'b'), (41, 0.13), (52, 0)],
        "quadril.giro": [(0, 0), (14, 0.22), (23, 0.26), (30, -0.30, 'b'), (41, -0.28), (52, 0)],
        "coluna.frente": [(0, 0), (16, -0.18), (24, -0.24), (30, 0.17, 'b'), (32, 0.20, 'f'), (41, 0.17), (51, 0)],
        "coluna.lado": [(0, 0), (16, -0.10), (24, -0.13), (30, 0.17, 'b'), (41, 0.16), (51, 0)],
        "coluna.giro": [(0, 0), (16, 0.26), (24, 0.32), (30, -0.28, 'b'), (41, -0.26), (51, 0)],
        "peito.frente": [(0, 0), (18, -0.10), (25, -0.14), (30, 0.07, 'b'), (41, 0.06), (51, 0)],
        "peito.giro": [(0, 0), (18, 0.18), (25, 0.22), (30, -0.20, 'b'), (41, -0.19), (51, 0)],
        "queixo.abre": [(0, 0), (18, 0.08), (26, 0.14), (30, 0.42, 'b'), (38, 0.30), (48, 0)],
        "clavicula_d.sobe": [(0, 0), (18, 0.34), (26, 0.40), (30, -0.12, 'b'), (41, -0.10), (50, 0)],
        "clavicula_d.tras": [(0, 0), (18, 0.20), (26, 0.25), (30, -0.35, 'b'), (41, -0.32), (50, 0)],
        "braco_d.frente": [(0, 0), (8, 0.35), (19, 2.25), (26, 2.45, 'l'), (30, 0.85, 'b'), (41, 0.8), (52, 0)],
        "braco_d.abre": [(0, 0), (10, 0.45), (22, 0.22), (30, 0.0), (52, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 1.15), (22, 0.62), (26, 0.72), (30, 0.05, 'b'), (41, 0.06), (52, 0)],
        "braco_d.pulso": [(0, 0), (20, 0.25), (30, -0.05, 'b'), (52, 0)],
        "braco_e.frente": [(0, 0), (16, 0.70), (24, 0.80), (30, -0.50, 'b'), (41, -0.46), (52, 0)],
        "braco_e.abre": [(0, 0), (16, 0.10), (30, 0.36), (41, 0.34), (52, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.35), (30, 0.70), (41, 0.66), (52, 0)],
    }, {"d": [(0, 52, 0.02, -0.06)], "e": [(0, 8, 0, 0.13), (26, 52, -0.02, -0.27)]},
        {"d": ([(26, (0.10, -0.20, 0.62)), (30, (0.03, -0.44, 0.035), 'b'), (52, (0.03, -0.44, 0.035))], [(27, 0), (30, 1, 'b'), (41, 1), (47, 0)])},
        anda=V_ECO, sobe=0.05, lados=True, treme=0.016,
        firme=({"d": [(0, 3, 0, 0), (12, 52, 0.03, 0.07)], "e": [(0, 12, 0, 0), (27, 43, -0.02, -0.14), (51, 52, 0, 0)]}, None)),

    # Rasteira: abaixa o ombro, joga o braço lá atrás e ara a terra de um lado ao outro com o corpo inteiro.
    "varrer": GolpeEco(58, 32, {
        "quadril.y": [(0, 0), (16, 0.03), (26, 0.035), (33, -0.05, 'b'), (44, -0.02), (58, 0)],
        "quadril.x": [(0, 0), (16, 0.045), (26, 0.06), (36, -0.04), (46, -0.02), (58, 0)],
        "quadril.z": [(0, 0), (16, -0.10), (26, -0.135), (33, -0.14), (43, -0.085), (57, 0)],
        "quadril.frente": [(0, 0), (16, 0.10), (26, 0.12), (33, 0.17), (44, 0.08), (56, 0)],
        "quadril.lado": [(0, 0), (16, 0.10), (27, 0.18), (32, 0.04), (37, -0.10), (56, 0)],
        "quadril.giro": [(0, 0), (18, 0.32), (26, 0.36), (37, -0.42), (45, -0.38), (58, 0)],
        "coluna.frente": [(0, 0), (16, 0.12), (26, 0.14), (33, 0.22), (44, 0.10), (56, 0)],
        "coluna.lado": [(0, 0), (16, 0.22), (27, 0.36), (32, 0.12), (36, -0.20), (46, -0.10), (56, 0)],
        "coluna.giro": [(0, 0), (18, 0.42), (26, 0.48), (37, -0.52), (45, -0.46), (58, 0)],
        "peito.giro": [(0, 0), (19, 0.20), (26, 0.24), (38, -0.28), (46, -0.24), (58, 0)],
        "queixo.abre": [(0, 0), (22, 0.08), (29, 0.12), (33, 0.36, 'b'), (42, 0.22), (52, 0)],
        "clavicula_d.tras": [(0, 0), (18, 0.30), (26, 0.35), (36, -0.40), (46, -0.35), (57, 0)],
        "clavicula_d.sobe": [(0, 0), (18, 0.05), (24, 0.05), (29, -0.25), (46, 0.05), (57, 0)],
        "braco_d.frente": [(0, 0), (16, -0.25), (26, -0.35), (33, 0.75), (40, 1.20), (47, 1.0), (58, 0)],
        "braco_d.abre": [(0, 0), (16, 0.75), (26, 0.90), (33, 0.25), (40, -0.25), (47, -0.2), (58, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.05), (33, 0.0), (42, 0.45), (58, 0)],
        "braco_e.frente": [(0, 0), (18, 0.60), (26, 0.65), (37, -0.45), (46, -0.40), (58, 0)],
        "braco_e.abre": [(0, 0), (18, 0.15), (37, 0.50), (46, 0.42), (58, 0)],
        "braco_e.cotovelo": [(0, 0), (18, 0.60), (37, 0.45), (58, 0)],
    }, {"d": [(0, 4, 0, 0), (13, 58, 0.09, -0.02)], "e": [(0, 9, 0, 0.12), (24, 58, -0.07, -0.25)]},
        {"d": ([(25, (0.46, 0.22, 0.46)), (28, (0.58, 0.06, 0.18), 'l'), (29, (0.54, -0.05, 0.09), 'l'), (30, (0.47, -0.18, 0.06), 'l'), (31, (0.36, -0.35, 0.05), 'l'),
                (32, (0.17, -0.50, 0.05), 'l'), (33, (-0.08, -0.54, 0.05), 'l'), (34, (-0.27, -0.47, 0.06), 'l'), (36, (-0.40, -0.32, 0.16), 'l'),
                (40, (-0.38, -0.22, 0.34), 'f'), (58, (-0.38, -0.22, 0.4))],
               [(25, 0), (28, 1), (36, 1), (42, 0)])},
        anda=V_ECO, sobe=0.05, lados=True, treme=0.0,
        firme=({"d": [(0, 4, 0, 0), (13, 47, 0.09, 0.08), (56, 58, 0, 0)], "e": [(0, 11, 0, 0), (24, 58, -0.06, -0.11)]}, None)),

    # Pisão: abre os braços, o joelho sobe até a barriga, o corpo pende para trás e a perna desce como um bate-estacas.
    "pisar": GolpeEco(50, 30, {
        "quadril.x": [(0, 0), (12, -0.06), (24, -0.065), (30, -0.005, 'b'), (50, 0)],
        "quadril.y": [(0, 0), (14, 0.035), (24, 0.045), (30, -0.06, 'b'), (40, -0.055), (50, -0.005)],
        "quadril.z": [(0, 0), (8, -0.03), (20, 0.004), (30, -0.10, 'b'), (32, -0.108, 'f'), (40, -0.10), (50, 0)],
        "quadril.frente": [(0, 0), (16, -0.13), (24, -0.16), (30, 0.12, 'b'), (40, 0.11), (50, 0)],
        "quadril.lado": [(0, 0), (14, -0.13), (24, -0.16), (30, 0.05, 'b'), (50, 0)],
        "quadril.giro": [(0, 0), (16, -0.14), (24, -0.18), (30, 0.14, 'b'), (50, 0)],
        "coluna.frente": [(0, 0), (14, -0.15), (24, -0.22), (30, 0.16, 'b'), (32, 0.19, 'f'), (40, 0.16), (50, 0)],
        "coluna.lado": [(0, 0), (14, 0.10), (24, 0.12), (30, 0.04), (50, 0)],
        "peito.frente": [(0, 0), (18, -0.10), (24, -0.13), (30, 0.07, 'b'), (40, 0.06), (50, 0)],
        "queixo.abre": [(0, 0), (18, 0.10), (26, 0.16), (30, 0.42, 'b'), (38, 0.28), (47, 0)],
        "braco_d.frente": [(0, 0), (16, 0.20), (24, 0.25), (30, -0.38, 'b'), (40, -0.34), (50, 0)],
        "braco_e.frente": [(0, 0), (16, 0.25), (24, 0.30), (30, -0.30, 'b'), (40, -0.26), (50, 0)],
        "braco_d.abre": [(0, 0), (16, 0.85), (24, 1.0), (30, 0.32, 'b'), (40, 0.30), (50, 0)],
        "braco_e.abre": [(0, 0), (16, 0.95), (24, 1.1), (30, 0.36, 'b'), (40, 0.33), (50, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.55), (24, 0.6), (30, 0.20, 'b'), (50, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.5), (24, 0.55), (30, 0.20, 'b'), (50, 0)],
        "perna_d.joelho": [(4, 0), (16, 1.1), (24, 1.15), (30, 0.2)],
        "perna_d.coxa": [(4, 0), (16, 1.0), (24, 1.15), (30, 0.3)],
        "perna_d.abre": [(4, 0), (16, 0.2), (30, 0.0)],
    }, {"e": [(0, 50, -0.01, -0.05)], "d": [(0, 5, 0, 0.13), (30, 50, 0.03, -0.29)]},
        anda=V_ECO, lados=True, treme=0.018,
        voos={"d": [(5, (0, 0.13, 0)), (15, (0.04, -0.11, 0.155)), (24, (0.045, -0.25, 0.20)), (26, (0.045, -0.28, 0.195)), (30, (0.03, -0.29, 0), 'b')]},
        firme=({"e": [(0, 50, -0.01, 0.06)], "d": [(0, 5, 0, 0.0), (30, 42, 0.03, -0.17), (49, 50, 0, 0)]},
               {"d": [(5, (0, 0, 0)), (15, (0.04, -0.09, 0.155)), (24, (0.045, -0.14, 0.20)), (26, (0.045, -0.16, 0.195)), (30, (0.03, -0.17, 0), 'b'),
                      (42, (0.03, -0.17, 0)), (46, (0.02, -0.08, 0.04)), (49, (0, 0, 0))]})),

    # Palmas: abre os braços até o peito estalar e fecha as duas mãos na frente do rosto.
    "palmas": GolpeEco(64, 35, {
        "quadril.y": [(0, 0), (18, 0.045), (29, 0.05), (35, -0.06, 'b'), (48, -0.055), (64, 0)],
        "quadril.z": [(0, 0), (10, -0.045), (24, -0.015), (35, -0.07, 'b'), (37, -0.076, 'f'), (48, -0.066), (64, 0)],
        "quadril.frente": [(0, 0), (20, -0.08), (29, -0.10), (35, 0.10, 'b'), (48, 0.09), (64, 0)],
        "coluna.frente": [(0, 0), (20, -0.20), (29, -0.27), (35, 0.12, 'b'), (48, 0.10), (63, 0)],
        "peito.frente": [(0, 0), (20, -0.16), (29, -0.22), (35, 0.08, 'b'), (48, 0.06), (63, 0)],
        "queixo.abre": [(0, 0), (20, 0.22), (30, 0.30), (35, 0.10, 'b'), (48, 0.05), (60, 0)],
        **_dois("clavicula_%s.tras", [(0, 0), (22, 0.42), (30, 0.50), (35, -0.42, 'b'), (48, -0.38), (63, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (12, 0.35), (24, 0.55), (30, 0.5), (35, 1.05, 'b'), (48, 0.98), (64, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (12, 0.6), (24, 1.1), (30, 1.2), (35, 0.0, 'b'), (48, 0.02), (64, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (12, 0.55), (24, 0.22), (35, 0.10), (64, 0)]),
    }, {"d": [(0, 64, 0.03, 0.07)], "e": [(0, 18, -0.02, 0.0), (33, 52, -0.03, -0.13), (62, 64, -0.02, -0.02)]},
        _espelha(([(31, (0.44, -0.05, 0.58)), (35, (0.085, -0.47, 0.52), 'b'), (64, (0.085, -0.47, 0.52))], [(31, 0), (35, 1, 'b'), (48, 1), (56, 0)])),
        sobe=0.04, treme=0.014),

    # Pedregulho: enfia as mãos no chão, arranca um bloco, ergue acima da cabeça e joga com o corpo inteiro.
    "arremessar": GolpeEco(82, 47, {
        "quadril.y": [(0, 0), (12, 0.05), (20, 0.05), (34, 0.02), (41, 0.045), (47, -0.06, 'b'), (60, -0.05), (82, 0)],
        "quadril.z": [(0, 0), (12, -0.13), (20, -0.125), (32, -0.01), (41, -0.02), (47, -0.05, 'b'), (52, -0.065), (62, -0.055), (82, 0)],
        "quadril.frente": [(0, 0), (12, 0.22), (20, 0.20), (33, -0.06), (41, -0.10), (47, 0.08, 'b'), (52, 0.14), (62, 0.12), (82, 0)],
        "coluna.frente": [(0, 0), (12, 0.24), (20, 0.22), (33, -0.18), (41, -0.27), (47, 0.05, 'b'), (52, 0.17), (62, 0.14), (81, 0)],
        "peito.frente": [(0, 0), (12, 0.06), (20, 0.04), (33, -0.14), (41, -0.20), (48, 0.06, 'b'), (62, 0.05), (81, 0)],
        "cabeca.frente": [(0, 0), (12, 0.20), (20, 0.18), (32, -0.08), (47, 0), (82, 0)],
        "queixo.abre": [(0, 0), (12, 0.05), (22, 0.20), (30, 0.10), (41, 0.16), (47, 0.42, 'b'), (56, 0.25), (70, 0)],
        **_dois("braco_%s.frente", [(0, 0), (12, 0.75), (20, 0.70), (33, 2.3), (41, 2.5), (47, 1.75, 'b'), (53, 0.75), (62, 0.6), (82, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (12, 0.10), (20, 0.15), (27, 0.75), (36, 0.40), (41, 0.55), (47, 0.05, 'b'), (82, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (12, 0.0), (33, -0.05), (47, -0.05), (62, 0.05), (82, 0)]),
    }, {"d": [(0, 82, 0.04, 0.06)], "e": [(0, 34, -0.04, 0.0), (46, 66, -0.03, -0.14), (78, 82, -0.02, -0.03)]},
        _espelha(([(8, (0.26, -0.30, 0.2)), (12, (0.17, -0.36, 0.03), 'b'), (19, (0.16, -0.34, 0.04)), (26, (0.18, -0.38, 0.50)), (34, (0.19, -0.12, 1.22)),
                   (41, (0.19, -0.03, 1.25), 'l'), (47, (0.18, -0.46, 1.00), 'b'), (52, (0.20, -0.50, 0.45), 'f'), (82, (0.25, -0.3, 0.3))],
                  [(6, 0), (12, 1), (48, 1), (56, 0)])),
        sobe=0.045, treme=0.008),

    # Rugido-Eco: fecha-se como um punho puxando o ar por 2,6 s, com a fenda das costas à mostra; no fim abre tudo de uma vez.
    "rugido": GolpeEco(112, 78, {
        "quadril.y": [(0, 0), (18, 0.03), (72, 0.045, 'l'), (78, -0.04, 'b'), (94, -0.036), (112, 0)],
        "quadril.z": [(0, 0), (18, -0.075), (72, -0.105, 'l'), (78, -0.012, 'b'), (80, -0.022, 'f'), (94, -0.022), (112, 0)],
        "quadril.frente": [(0, 0), (18, 0.10), (72, 0.14, 'l'), (78, -0.13, 'b'), (94, -0.12), (112, 0)],
        "coluna.frente": [(0, 0), (18, 0.13), (72, 0.17, 'l'), (78, -0.24, 'b'), (81, -0.28, 'f'), (94, -0.25), (112, 0)],
        "peito.frente": [(0, 0), (18, 0.07), (72, 0.10, 'l'), (78, -0.19, 'b'), (94, -0.17), (112, 0)],
        "cabeca.frente": [(0, 0), (18, 0.16), (72, 0.30, 'l'), (77, 0.12), (80, -0.36, 'b'), (94, -0.32), (112, 0)],
        "queixo.abre": [(0, 0), (12, 0.20), (72, 0.32, 'l'), (76, 0.02), (79, 0.62, 'b'), (94, 0.54), (106, 0)],
        **_dois("clavicula_%s.tras", [(0, 0), (20, -0.34), (72, -0.44, 'l'), (78, 0.45, 'b'), (94, 0.40), (112, 0)]),
        "braco_d.frente": [(0, 0), (20, 0.62), (72, 0.72, 'l'), (79, -0.10, 'b'), (94, -0.06), (112, 0)],
        "braco_e.frente": [(0, 0), (20, 0.52), (72, 0.62, 'l'), (79, -0.10, 'b'), (94, -0.06), (112, 0)],
        **_dois("braco_%s.abre", [(0, 0), (10, 0.35), (22, -0.12), (72, -0.20, 'l'), (79, 1.05, 'b'), (94, 0.98), (112, 0)]),
        "braco_d.cotovelo": [(0, 0), (20, 1.10), (72, 1.30, 'l'), (79, 0.32, 'b'), (94, 0.36), (112, 0)],
        "braco_e.cotovelo": [(0, 0), (20, 1.20), (72, 1.40, 'l'), (79, 0.32, 'b'), (94, 0.36), (112, 0)],
    }, {"d": [(0, 4, 0, 0.03), (16, 112, 0.06, 0.03)], "e": [(0, 112, -0.045, -0.03)]}, sobe=0.03, extra=_treme_rugido, olha=0.4),

    # Chama: junta as mãos embaixo e ergue as duas, como quem puxa a serra para cima.
    "invocar": GolpeEco(76, 36, {
        "quadril.z": [(0, 0), (18, -0.085), (36, -0.008, 'b'), (54, -0.012), (76, 0)],
        "quadril.y": [(0, 0), (18, 0.03), (36, -0.02), (54, -0.02), (76, 0)],
        "quadril.frente": [(0, 0), (18, 0.10), (36, -0.06, 'b'), (54, -0.05), (76, 0)],
        "coluna.frente": [(0, 0), (18, 0.15), (24, 0.16), (36, -0.18, 'b'), (54, -0.16), (76, 0)],
        "peito.frente": [(0, 0), (18, 0.06), (36, -0.14, 'b'), (54, -0.12), (76, 0)],
        "cabeca.frente": [(0, 0), (18, 0.10), (38, -0.20), (54, -0.18), (76, 0)],
        "queixo.abre": [(0, 0), (18, 0.06), (38, 0.40), (54, 0.34), (68, 0)],
        **_dois("clavicula_%s.sobe", [(0, 0), (20, -0.08), (38, 0.32), (54, 0.28), (76, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (18, 0.25), (24, 0.3), (38, 1.15), (54, 1.08), (76, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (18, 0.32), (24, 0.35), (38, 0.28), (54, 0.26), (76, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (18, 0.25), (24, 0.3), (38, 0.75), (54, 0.70), (76, 0)]),
    }, {"d": [(0, 4, 0, 0), (15, 68, 0.04, 0.03), (75, 76, 0, 0)], "e": [(0, 76, -0.03, -0.03)]}, sobe=0.03, extra=lambda P, f, sg=1: _chocalho(P, f, 0.02 * tr(f, [(18, 0), (36, 1), (54, 0.4), (62, 0)]))),

    # Fúria: bate no peito três vezes (cada batida abre uma rachadura) e crava os dois punhos no chão.
    "furia": QuedaEco(98, 60, {
        "quadril.y": [(0, 0), (14, 0.02), (44, 0.03), (53, 0.045), (60, -0.09, 'b'), (78, -0.085), (98, 0)],
        "quadril.z": [(0, 0), (12, -0.035), (20, -0.01), (26, -0.028, 'b'), (30, -0.01), (35, -0.028, 'b'), (39, -0.01), (44, -0.03, 'b'), (52, 0.004), (60, -0.15, 'b'), (63, -0.158, 'f'),
                      (78, -0.15), (98, 0)],
        "quadril.frente": [(0, 0), (16, -0.08), (44, -0.08), (53, -0.13), (60, 0.16, 'b'), (78, 0.15), (98, 0)],
        "coluna.frente": [(0, 0), (16, -0.13), (44, -0.15), (53, -0.27), (60, 0.17, 'b'), (62, 0.20, 'f'), (78, 0.17), (97, 0)],
        "coluna.giro": [(0, 0), (19, 0.14), (26, -0.12, 'b'), (35, 0.12, 'b'), (44, -0.12, 'b'), (53, 0), (98, 0)],
        "peito.frente": [(0, 0), (16, -0.13), (44, -0.15), (53, -0.21), (60, 0.07, 'b'), (78, 0.06), (97, 0)],
        "peito.giro": [(0, 0), (19, 0.14), (26, -0.14, 'b'), (35, 0.14, 'b'), (44, -0.14, 'b'), (53, 0), (98, 0)],
        "cabeca.frente": [(0, 0), (18, -0.18), (44, -0.24), (53, -0.30), (60, -0.05, 'b'), (68, -0.30), (80, -0.26), (97, 0)],
        "queixo.abre": [(0, 0), (16, 0.10), (26, 0.32, 'b'), (31, 0.14), (35, 0.34, 'b'), (40, 0.14), (44, 0.38, 'b'), (53, 0.24), (60, 0.58, 'b'), (78, 0.50), (92, 0)],
        "braco_d.frente": [(0, 0), (19, 0.42), (26, 0.75, 'b'), (31, 0.42), (35, 0.35), (39, 0.48), (44, 0.75, 'b'), (53, 2.25), (60, 0.9, 'b'), (78, 0.85), (98, 0)],
        "braco_d.abre": [(0, 0), (19, 0.60), (26, -0.12, 'b'), (31, 0.50), (38, 0.62), (44, -0.12, 'b'), (53, 0.15), (60, 0.05), (98, 0)],
        "braco_d.cotovelo": [(0, 0), (19, 1.30), (26, 1.65, 'b'), (31, 1.25), (38, 1.30), (44, 1.65, 'b'), (53, 0.55), (60, 0.05, 'b'), (78, 0.08), (98, 0)],
        "braco_e.frente": [(0, 0), (14, 0.30), (26, 0.36), (29, 0.48), (35, 0.75, 'b'), (41, 0.42), (53, 2.25), (60, 0.9, 'b'), (78, 0.85), (98, 0)],
        "braco_e.abre": [(0, 0), (14, 0.50), (28, 0.65), (35, -0.12, 'b'), (41, 0.50), (53, 0.15), (60, 0.05), (98, 0)],
        "braco_e.cotovelo": [(0, 0), (14, 1.0), (28, 1.30), (35, 1.65, 'b'), (41, 1.25), (53, 0.55), (60, 0.05, 'b'), (78, 0.08), (98, 0)],
    }, {"d": [(0, 5, 0, 0), (16, 88, 0.05, 0.03), (97, 98, 0, 0)], "e": [(0, 98, -0.03, -0.03)]},
        _espelha(([(54, (0.24, -0.25, 0.7)), (60, (0.20, -0.46, 0.035), 'b'), (98, (0.20, -0.46, 0.035))], [(55, 0), (60, 1, 'b'), (78, 1), (87, 0)])),
        sobe=0.03, treme=0.022, olha=0.4,
        extra=lambda P, f, sg=1: _chocalho(P, f, 0.03 * sum(math.exp(-(f - q) / 3.0) for q in (26, 35, 44) if f >= q))),
}


def _no_peito(batidas):
    """{braço: [quadros]}: a mão fechada vem de lado e martela o próprio peito, como gorila. Tudo medido no osso do peito, para a
    pancada pegar com o tronco em qualquer posição. Entre uma e outra o punho recua uns dois metros."""
    def lado(l, qs):
        sg = 1 if l == "d" else -1
        perto, longe = (sg * 0.165, -0.265, 0.655), (sg * 0.37, -0.30, 0.60)
        alvos = [(qs[0] - 13, longe)]
        for q in qs:
            alvos += [(q - 5, longe), (q, perto, 'b'), (q + 2, (sg * 0.18, -0.275, 0.655), 'f')]
        g = GolpeEco(0, 0, {}, maos={l: (alvos, [(qs[0] - 14, 0), (qs[0] - 6, 1), (qs[-1] + 2, 1), (qs[-1] + 8, 0)], [(0, (-sg * 0.93, 0.05, 0.12))], "peito")})
        return g
    gs = [lado(l, qs) for l, qs in batidas.items()]

    def depois(esq, po, f):
        for g in gs:
            prender_maos(esq, g, po, f)
    return depois


ECO["furia"].depois = _no_peito({"d": (26, 44), "e": (35,)})


# ================================================================ a morte: de joelhos, os punhos no chão, o último rugido para o céu

MORTE_ECO = QuedaEco(195, 82, {
    "quadril.y": [(0, 0), (8, 0.05, 'f'), (16, 0.045), (30, -0.07, 'b'), (46, -0.09, 'b'), (62, -0.075), (82, -0.08), (92, -0.095), (110, -0.095)],
    "quadril.z": [(0, 0), (8, -0.03), (16, -0.02), (30, -0.205, 'b'), (33, -0.195, 'f'), (37, -0.205), (110, -0.205)],
    "quadril.frente": [(0, 0), (8, -0.12, 'f'), (16, -0.09), (30, 0.06, 'b'), (46, 0.16, 'b'), (62, 0.06), (78, 0.04), (90, 0.18, 'b'), (112, 0.18), (130, 0.42, 'b')],
    "quadril.giro": [(0, 0), (8, 0.14, 'f'), (30, -0.05), (46, 0), (110, 0)],
    "coluna.frente": [(0, 0), (8, -0.20, 'f'), (18, -0.12), (30, 0.08, 'b'), (46, 0.17, 'b'), (49, 0.20, 'f'), (64, -0.10), (79, -0.16), (90, 0.18, 'b'), (112, 0.18), (130, 0.46, 'b')],
    "peito.frente": [(0, 0), (8, -0.14, 'f'), (30, 0.04, 'b'), (46, 0.08, 'b'), (64, -0.12), (79, -0.17), (90, 0.08, 'b'), (110, 0.08)],
    "cabeca.frente": [(0, 0), (8, -0.18, 'f'), (30, 0.18, 'b'), (46, 0.22), (64, -0.34), (79, -0.42), (91, 0.36, 'b'), (110, 0.36)],
    "queixo.abre": [(0, 0), (6, 0.36, 'f'), (20, 0.14), (30, 0.30, 'b'), (38, 0.10), (46, 0.24, 'b'), (56, 0.12), (63, 0.60, 'f'), (79, 0.62), (90, 0.10), (110, 0.16)],
    **_dois("clavicula_%s.sobe", [(0, 0), (46, 0.0), (52, 0.22), (78, 0.26), (89, 0.0, 'b')]),
    **_dois("braco_%s.abre", [(0, 0), (9, 0.55, 'f'), (18, 0.45), (30, 0.25, 'b'), (46, 0.10), (110, 0.08)]),
    "braco_d.frente": [(0, 0), (9, 0.25, 'f'), (30, 0.05), (38, 0.55), (46, 0.9, 'b'), (110, 0.85)],
    "braco_e.frente": [(0, 0), (9, -0.30, 'f'), (30, 0.0), (39, 0.55), (48, 0.9, 'b'), (110, 0.85)],
    **_dois("braco_%s.cotovelo", [(0, 0), (9, 0.4), (30, 0.45), (46, 0.08, 'b'), (110, 0.12)]),
}, None,
    {"d": ([(38, (0.28, -0.42, 0.25)), (46, (0.23, -0.46, 0.035), 'b'), (110, (0.23, -0.46, 0.035))], [(36, 0), (46, 1, 'b'), (110, 1)]),
     "e": ([(38, (-0.28, -0.42, 0.28)), (49, (-0.25, -0.43, 0.035), 'b'), (110, (-0.25, -0.43, 0.035))], [(38, 0), (49, 1, 'b'), (110, 1)])},
    extra=lambda P, f, sg=1: _forca_de_pedra(P, f), olha=0.3, treme=0.0,
    pes_livres={"d": [(0, (0.0, 0.0, 0.0)), (30, (0.0, 0.10, 0.0), 'b')], "e": [(0, (0.0, 0.0, 0.0)), (6, (0, 0.0, 0.0)), (13, (-0.01, 0.12, 0.0)), (30, (-0.01, 0.13, 0.0), 'b')]},
    solas={"d": [(16, 0.0), (30, 1.05, 'b')], "e": [(6, 0), (9, 0.3), (13, 0), (18, 0.0), (30, 1.05, 'b')]})


JOELHOS = {l: Vector((sg * 0.12, -1, -0.35)) for l, sg in LADOS}      # para onde eles apontam enquanto ele se ajoelha

# quadro em que cada pedra se solta: de cima para baixo, uma puxando a outra (o queixo vai com a cabeça)
SOLTA_ECO = {"arco_c": 99, "agulha_e1": 101, "arco_e": 103, "agulha_d1": 104, "agulha_e2": 106, "agulha_d3": 106, "arco_d": 107, "cabeca": 108, "agulha_d2": 109, "ombreira_e": 112, "ombreira_d": 115,
             "braco_e_a": 117, "braco_e_b": 117, "mao_e": 118, "braco_d_a": 121, "braco_d_b": 121, "mao_d": 122, "peito": 124, "coluna": 126, "quadril": 128,
             "perna_e_a": 129, "perna_d_a": 130, "perna_e_b": 131, "perna_d_b": 132, "pe_e": 132, "pe_d": 133}
# as pedras de dentro da pilha se encostam muito: na conta da queda são menores, para não se empurrarem ao se soltar
FOLGA_ECO = {"peito": 0.80, "coluna": 0.62, "quadril": 0.70, "perna_d_a": 0.76, "perna_e_a": 0.76, "perna_d_b": 0.80, "perna_e_b": 0.80, "braco_d_a": 0.76, "braco_e_a": 0.76, "ombreira_d": 0.80, "ombreira_e": 0.80}


def _casca(p):
    """Envoltória convexa dos pontos: [pontos, normais das faces, pares de pontos das arestas]."""
    import bmesh
    import numpy as np
    bm = bmesh.new()
    for v in np.unique(np.round(p, 6), axis=0):
        bm.verts.new(tuple(v))
    r = bmesh.ops.convex_hull(bm, input=bm.verts)
    for v in {v for k in ("geom_interior", "geom_unused") for v in r[k] if isinstance(v, bmesh.types.BMVert) and v.is_valid}:
        bm.verts.remove(v)
    bm.verts.index_update()
    bm.normal_update()
    saida = (np.array([v.co[:] for v in bm.verts]), np.array([f.normal[:] for f in bm.faces]), np.array([[v.index for v in e.verts] for e in bm.edges]))
    bm.free()
    return saida


def _aparar(cascas, onde, solta, passa, chao=0.002):
    """Pedra sai de dentro de pedra: na hora em que a primeira das duas se solta, cada casca perde a fatia em que entra na vizinha (metade
    para cada uma), e a que entra no chão, o que está abaixo dele. Sem isso elas se empurram e saem voando. cascas: {osso: (pontos,
    normais, arestas)} no espaço do arquivo; onde(osso, quadro): a matriz que o leva ao lugar; passa: {osso: os que não batem nele}."""
    import numpy as np

    def corta(n, q, eixo, ate):
        """Fica só o lado eixo·x <= ate (no mundo do quadro q)."""
        M = np.array(onde(n, q))
        e, a = M[:3, :3].T @ eixo, ate - eixo @ M[:3, 3]
        p, _, ar = cascas[n]
        s = p @ e - a
        if s.max() <= 0:
            return
        i, j = ar[(s[ar[:, 0]] > 0) != (s[ar[:, 1]] > 0)].T
        k = (s[i] / (s[i] - s[j]))[:, None]
        cascas[n] = _casca(np.concatenate([p[s <= 0], p[i] + (p[j] - p[i]) * k]))

    nomes = list(cascas)
    for n in nomes:
        corta(n, solta[n], np.array([0, 0, -1.0]), -chao)
    for volta in range(3):
        pior = 0.0
        for i, a in enumerate(nomes):
            for b in nomes[i + 1:]:
                if b in passa.get(a, ()) or a in passa.get(b, ()):
                    continue
                q = min(solta[a], solta[b])
                A, B = (np.array(onde(n, q)) for n in (a, b))
                pa, pb = (cascas[n][0] @ M[:3, :3].T + M[:3, 3] for n, M in ((a, A), (b, B)))
                ns = np.concatenate([cascas[a][1] @ A[:3, :3].T, -cascas[b][1] @ B[:3, :3].T])
                entra = (pa @ ns.T).max(0) - (pb @ ns.T).min(0)
                k = int(entra.argmin())
                if entra[k] <= 1e-4:
                    continue
                pior = max(pior, float(entra[k]))
                meio = ((pa @ ns[k]).max() + (pb @ ns[k]).min()) / 2
                corta(a, q, ns[k], meio)
                corta(b, q, -ns[k], -meio)
        if pior <= 1e-3:
            break


def desabar(arm, esq, poses, solta=SOLTA_ECO, folga=FOLGA_ECO, metros=M_ECO, juntos={"cabeca": ("queixo",)}, materia=(1200.0, 0.85, 0.02, 0.55), rola={}, passa=None):
    """As peças caem de verdade: cada uma é um corpo rígido (Bullet, em metros), parado na pose do clipe até o quadro em que se
    solta. O resultado volta para o clipe como posição e giro de cada osso. juntos: {osso: os que caem presos nele}; materia: peso
    por m³, atrito, quanto quica e quanto o giro freia (rola: {osso: outro freio}, para o que é redondo). passa: {osso: os que não batem
    nele}, e então cada casca é aparada onde entra na vizinha (_aparar) em vez de só encolher de `folga`. Escreve onde e quando cada uma
    chega ao chão (as listas CAI do visual)."""
    import numpy as np
    malha = next(o for o in arm.children if o.type == 'MESH')
    dono = np.array([max(v.groups, key=lambda g: g.weight).group for v in malha.data.vertices])
    co = np.array([v.co for v in malha.data.vertices])
    nomes = [g.name for g in malha.vertex_groups]
    cena = bpy.context.scene
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.rigidbody.world_add()
    mundo = cena.rigidbody_world
    mundo.collection = bpy.data.collections.new("pedras")
    mundo.substeps_per_frame, mundo.solver_iterations, mundo.use_split_impulse = 20, 40, True
    mundo.point_cache.frame_start, mundo.point_cache.frame_end = 0, len(poses) - 1
    cena.gravity = (0, 0, -15.0)  # um pouco mais que a de verdade: com 13 m de altura a queda parecia em câmera lenta

    def corpo(nome, me, tipo):
        o = bpy.data.objects.new("fis_" + nome, me)
        cena.collection.objects.link(o)
        o.rotation_mode = 'QUATERNION'
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.rigidbody.object_add(type=tipo)
        o.select_set(False)
        o.rigid_body.collision_shape = 'CONVEX_HULL' if tipo == 'ACTIVE' else 'BOX'
        o.rigid_body.use_margin, o.rigid_body.collision_margin = True, 0.02
        o.rigid_body.friction, o.rigid_body.restitution = materia[1:3]
        return o
    chao = bpy.data.meshes.new("chao")
    chao.from_pydata([(x, y, z) for x in (-60, 60) for y in (-60, 60) for z in (-2, 2)], [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
    feitos = [corpo("chao", chao, 'PASSIVE')]
    feitos[0].location.z = -2.0
    for i in range(1, len(passa or {}) + 1):
        feitos[0].rigid_body.collision_collections[i] = True
    pedras, FK = {}, [esq.fk(po) for po in poses]
    pontos = {n: co[np.isin(dono, [nomes.index(c) for c in (n, *juntos.get(n, ()))])] for n in solta}
    if passa is not None:
        cascas = {n: _casca(p) for n, p in pontos.items()}
        _aparar(cascas, lambda n, f: FK[f][n] @ esq.rep[n].inverted(), solta, passa)
        pontos = {n: c[0] for n, c in cascas.items()}
    for n, quando in solta.items():
        com = [n, *juntos.get(n, ())]
        p = pontos[n]
        meio = (p.min(0) + p.max(0)) / 2
        me = bpy.data.meshes.new(n)
        me.from_pydata([tuple(v) for v in (p - meio) * folga.get(n, 0.86) * metros], [], [])
        o = corpo(n, me, 'ACTIVE')
        vol = float(np.prod(p.max(0) - p.min(0))) * metros ** 3
        o.rigid_body.mass = max(200.0, materia[0] * vol)
        o.rigid_body.linear_damping, o.rigid_body.angular_damping = 0.05, rola.get(n, materia[3])  # pedra bruta não rola como bola
        for i, (quem, quais) in enumerate((passa or {}).items(), 1):    # cada um destes bate num grupo só dele, em que os da lista não estão
            o.rigid_body.collision_collections[i] = n not in quais
            if n == quem:
                o.rigid_body.collision_collections[0] = False
        o.rigid_body.kinematic = True
        for f in range(0, quando + 1):
            if f < 80 and f % 8:
                continue
            M = FK[f][n] @ esq.rep[n].inverted() @ Matrix.Translation(meio)
            o.location, o.rotation_quaternion = M.translation * metros, M.to_quaternion()
            o.keyframe_insert("location", frame=f)
            o.keyframe_insert("rotation_quaternion", frame=f)
        o.rigid_body.keyframe_insert("kinematic", frame=quando - 1)
        o.rigid_body.kinematic = False
        o.rigid_body.keyframe_insert("kinematic", frame=quando)
        pedras[n] = (o, Vector(meio), quando, com)
        feitos.append(o)
    rastro = {n: [] for n in solta}
    for f in range(len(poses)):
        cena.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        M = {}
        cai = {}
        for n, (o, meio, quando, com) in pedras.items():
            if f > quando:
                w = o.evaluated_get(dg).matrix_world
                D = Matrix.Translation(w.translation / metros) @ w.to_quaternion().to_matrix().to_4x4() @ Matrix.Translation(-meio)
                cai[n] = D @ esq.rep[n]
                for j in com[1:]:  # a boca, a maça na mão: ficam como estavam
                    cai[j] = cai[n] @ FK[quando][n].inverted() @ FK[quando][j]
                rastro[n].append((f, *w.translation))
        for n in esq.ordem:
            pai = M[esq.pai[n]] if esq.pai[n] else Matrix()
            if n in cai:
                L = esq.loc[n].inverted() @ pai.inverted() @ cai[n]
                poses[f][n] = [L.to_quaternion(), L.translation.copy()]
            M[n] = esq.matriz(poses[f], n, M)
    for n, p in rastro.items():     # chegou ao chão: a queda para de repente
        vz = [(b[3] - a[3]) * 30 for a, b in zip(p, p[1:])]
        k = next((i for i in range(1, len(vz)) if vz[i - 1] < -2.0 and vz[i] > vz[i - 1] * 0.45), None)
        if k is not None:
            tam = max(pedras[n][0].dimensions)
            print("CAI %-12s quadro %d  frente %.1f  lado %.1f  tamanho %.1f  a %.0f m/s" % (n, p[k + 1][0], -p[k + 1][2], -p[k + 1][1], tam, -vz[k - 1]))
    for o in feitos:
        bpy.data.objects.remove(o)
    bpy.ops.rigidbody.world_remove()


def _forca_de_pedra(P, f):
    """Tentando se erguer e no último rugido: vibra curto, cada vez mais, e as pedras das costas chocalham."""
    k = tr(f, [(52, 0), (64, 0.7), (78, 1.6, 'l'), (84, 0)])
    P.gira("coluna", X, 0.012 * k * math.sin(f * 2.7))
    P.gira("cabeca", X, 0.016 * k * math.sin(f * 3.1 + 2))
    P.gira("queixo", X, 0.05 * k * math.sin(f * 2.6))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.012 * k * math.sin(f * 3.3 + s_))
    _chocalho(P, f, 0.05 * k + 0.05 * sum(math.exp(-(f - q) / 3.0) for q in (30, 46, 49) if f >= q))


def encurtado(g, quadros, bate):
    """O mesmo golpe em menos tempo: o preparo e a volta encolhem cada um por si."""
    def q(f):
        return f * bate / g.bate if f <= g.bate else bate + (f - g.bate) * (quadros - bate) / (g.quadros - g.bate)
    pts = lambda v: [(q(p[0]), *p[1:]) for p in v]
    pis, voos = g.firme or (g.pisadas, g.voos)
    return type(g)(quadros, bate, {n: pts(v) for n, v in g.trilhas.items()}, {l: [(q(a), q(b), x, y) for a, b, x, y in v] for l, v in pis.items()},
                   {l: (pts(a), pts(w), *r) for l, (a, w, *r) in g.maos.items()}, 0.0, g.sobe, False, g.extra, g.olha, g.treme, {l: pts(v) for l, v in (voos or {}).items()})


def _dano_eco():
    """Um golpe nele: a pedra não amolece, só recua um palmo, a cabeça estala para trás e volta."""
    p = lambda k: [(0, 0), (3, k, 'f'), (9, 0.35 * k), (17, 0)]
    return GolpeEco(18, 3, {"quadril.y": p(0.02), "quadril.z": p(-0.012), "coluna.frente": p(-0.09), "peito.frente": p(-0.07), "peito.giro": p(0.10), "cabeca.frente": p(-0.12), "cabeca.giro": p(0.08),
                            "queixo.abre": p(0.30), **_dois("braco_%s.frente", p(0.16)), **_dois("braco_%s.abre", p(0.10)), **_dois("braco_%s.cotovelo", p(0.18))}, treme=0.010)


# os clipes que o jogo pede de qualquer criatura
CURTOS_ECO = {"atacar": encurtado(ECO["soco"], 42, 23), "lancar": encurtado(ECO["arremessar"], 44, 24), "dano": _dano_eco()}

CRIATURAS["col_eco"]["anim"] = anim_eco_novo
