# Sentinela do Sino Velho: passada, golpes, fúria e morte do templo que anda (esqueleto e medidas em chefes/rig_sentinela.py).
#
# Guarda de um templo e o próprio templo: tudo reto e medido, como arquitetura. O corpo se move em blocos (quadril, tronco, ombro,
# um depois do outro), prepara devagar, cai de uma vez e para seco. Só o que é bronze ainda se mexe depois da pancada: o sino da
# cabeça acena, as folhas da porta saltam e batem, a placa balança. Três limites do corpo: perna curta (o quadril não desce mais de
# um palmo e meio, e quem leva o punho ao chão é o tronco); o braço não sobe além de uns 120 graus (o telhado do ombro vai com ele);
# e pedra que se inclina sobe na própria quina, para não entrar na de baixo (_quinas).
# Quadros e pancadas são os do kit "sentinela" em scripts/golpes_colossos.gd; as peças de cada golpe, em scripts/vfx_golpes/sentinela.gd.
BASE_SEN = {"quadril.z": -0.010, "coluna.frente": 0.05, "peito.frente": 0.04, "braco_d.frente": 0.14, "braco_e.frente": 0.14,
            "braco_d.abre": 0.05, "braco_e.abre": 0.05, "braco_d.cotovelo": 0.24, "braco_e.cotovelo": 0.24}
ESCANCARADAS = 1.78   # as folhas da porta escancaradas (rad); o mesmo de scripts/portas_sentinela.gd


def _portas(P, k):
    """As duas folhas abrem para fora, k rad."""
    P.gira("porta_d", Z, k)
    P.gira("porta_e", Z, -k)


def _bronze(P, f, q, k=1.0):
    """O que ainda se mexe depois da pancada do quadro q: o sino da cabeça acena, as portas saltam e batem, os arcos estremecem."""
    d = f - q
    if d < 0 or d > 40:
        return
    P.gira("cabeca", X, 0.085 * k * math.exp(-d / 10.0) * math.sin(d * 0.40))
    P.gira("sino", X, -0.09 * k * math.exp(-d / 20.0) * math.sin(d * 0.21))
    P.gira("placa", X, -0.16 * k * math.exp(-d / 9.0) * abs(math.sin(d * 0.30)))
    _portas(P, 0.10 * k * math.exp(-d / 6.0) * abs(math.sin(d * 0.52)))
    for i, l in enumerate("de"):
        a = 0.022 * k * math.exp(-d / 5.0)
        P.gira(f"arco_{l}", X, a * math.sin(d * 2.3 + 1.9 * i))
        P.gira(f"arco_{l}", Y, a * math.sin(d * 2.8 + 2.7 * i))


def _somado(P, osso, i):
    return sum(a * e[i] for e, a in P[osso][0]) if osso in P else 0.0


def _quinas(P):
    """Pedra não entra em pedra: quem se inclina gira em volta da própria quina, ou seja, sobe um pouco. O sino da cabeça também."""
    fr, la = (_somado(P, "coluna", i) + _somado(P, "peito", i) for i in (0, 1))
    P.move("peito", (0, 0, 0.095 * abs(math.sin(fr)) + 0.13 * abs(math.sin(la))))
    cab = math.hypot(_somado(P, "cabeca", 0), _somado(P, "cabeca", 1))
    P.move("cabeca", (0, 0, max(0.0, 0.088 * math.sin(min(cab, 1.2)) - 0.013)))
    for l, sg in LADOS:   # o ombro que vem à frente ou vai para trás se afasta das colunas
        P.move(f"clavicula_{l}", (sg * 0.05 * abs(math.sin(_somado(P, f"clavicula_{l}", 2))), 0, 0))
    # a placa pende a prumo: o quadril que se inclina para a frente a deixa para trás
    P.gira("placa", X, -max(0.0, _somado(P, "quadril", 0)))
    return P


def pose_sentinela(g, base, f):
    """A pose das trilhas, mais o que só ele tem: as portas ("porta.abre"), o sino velho ("sino.balanca"), o braço que gira em volta
    dele mesmo ("braco_d.rola", + leva o antebraço para dentro) e o bronze que ressoa."""
    P = pose_do_golpe(g, base, f)
    for l, sg in LADOS:
        if f"braco_{l}.rola" in g.trilhas:
            P.setdefault(f"braco_{l}_a", ([], None))[0].insert(0, (Vector(Z), -sg * tr(f, g.trilhas[f"braco_{l}.rola"])))
    _portas(P, tr(f, g.trilhas["porta.abre"]) if "porta.abre" in g.trilhas else 0.0)
    if "sino.balanca" in g.trilhas:
        P.gira("sino", X, tr(f, g.trilhas["sino.balanca"]))
    for q, k in ((g.bate, 1.0),) if g.ressoa is None else g.ressoa:
        _bronze(P, f, q, k)
    return _quinas(P)


class GolpeSen(Golpe):
    """ressoa: [(quadro, força)] das pancadas que fazem o bronze dele soar; sem dizer, uma, na hora da batida."""
    ressoa = None

    def pose(self, base, f):
        return pose_sentinela(self, base, f)

    def plantado(self):
        return _soando(super().plantado(), self.ressoa)

    def espelho(self):
        return _soando(super().espelho(), self.ressoa)


def _soando(g, pancadas):
    g.ressoa = pancadas
    return g


class QuedaSen(Queda):
    ressoa = None

    def pose(self, base, f):
        return pose_sentinela(self, base, f)


def _acabar_sen(esq):
    """O telhado do ombro vai atrás do braço, e a coxa que sobe empurra a placa."""
    ombros = ombros_do_eco(esq, BASE_SEN, (0.85, 0.30, 0.25), (0.50, 0.45, 0.25))
    coxa = {l: esq.loc[f"perna_{l}_a"].to_quaternion() for l in "de"}

    def acabar(po):
        ombros(po)
        sobe = 0.0
        for l in "de":
            v = coxa[l] @ po[f"perna_{l}_a"][0] @ Vector((0, 1, 0))      # para onde a coxa aponta, no espaço do quadril
            sobe = max(sobe, math.atan2(-v.y, max(1e-3, -v.z)))
        if sobe > 0.30:
            o = esq.loc["placa"].to_quaternion()
            falta = 0.8 * (sobe - 0.30) - max(0.0, _giro_x(esq, po, "placa"))
            if falta > 0:
                po["placa"][0] = o.inverted() @ Quaternion(X, -falta) @ o @ po["placa"][0]
    return acabar


def _giro_x(esq, po, n):
    """Quanto o que pende já foi para a frente (rad)."""
    v = esq.loc[n].to_quaternion() @ po[n][0] @ Vector((0, 1, 0))
    return math.atan2(-v.y, -v.z)


# ================================================================ passada e o dia a dia

MARCHA_SEN = (64, 0.64, 0.125, 0.048)


def anim_sentinela_nova(arm):
    esq = Esqueleto(arm)
    esq.acabar = _acabar_sen(esq)
    pn = pernas_dois(esq, Pele(arm, esq))
    m = Marcha(*MARCHA_SEN, {"d": 0.0, "e": 0.5})

    def guarda(P, k=1.0):
        P.move("quadril", (0, 0, BASE_SEN["quadril.z"]))
        for o in ("coluna", "peito"):
            P.gira(o, X, k * BASE_SEN[o + ".frente"])
        P.gira("cabeca", X, -0.55 * k * (BASE_SEN["coluna.frente"] + BASE_SEN["peito.frente"]))
        for l, sg in LADOS:
            braco(P, l, sg, frente=BASE_SEN["braco_d.frente"], abre=BASE_SEN["braco_d.abre"], cotovelo=BASE_SEN["braco_d.cotovelo"])
        return P

    # ---- parado: monta guarda. O templo respira pelas portas, que rangem abertas um palmo e tornam a fechar; o sino da cabeça se vira
    # inteiro para olhar, e uma vez por volta o peso troca de perna
    def parado(t):
        P = guarda(Pose())
        f = t * 150
        peso = curva(t, [(0, -1), (0.32, -1), (0.44, 1), (0.82, 1), (0.94, -1), (1, -1)])
        olha = curva(t, [(0, 0), (0.06, 0), (0.14, 1), (0.36, 1), (0.48, -1), (0.70, -1), (0.80, 0), (1, 0)])
        ar = onda(t, 2, 0.05)
        P.move("quadril", (0.014 * peso, 0, -0.002 - 0.0015 * ar))
        P.gira("quadril", Y, 0.010 * peso)
        P.gira("coluna", Y, -0.013 * peso)
        P.gira("peito", X, -0.014 * ar)
        P.gira("peito", Z, 0.05 * olha)
        P.gira("cabeca", Z, 0.42 * olha)
        P.gira("cabeca", X, 0.018 * ar + 0.05 * pulso(t, 0.25, 0.06) - 0.03 * pulso(t, 0.60, 0.08))
        P.gira("sino", X, 0.05 * onda(t, 4, 0.1))
        _portas(P, 0.045 * max(0.0, ar) + 0.012)
        for l, sg in LADOS:
            P.gira(f"clavicula_{l}", Y, -sg * 0.022 * ar)
            braco(P, l, sg, frente=0.02 * ar + 0.025 * sg * peso, cotovelo=0.03 * ar)
        for q in (64, 141):       # o peso assenta na outra perna: o bronze responde baixinho
            _bronze(P, (f - q) % 150, 0, 0.22)
        return _quinas(P)

    # ---- andar: passo de guarda, medido. O pé crava, o tronco assenta num bloco só, as portas batem e o sino da cabeça dobra uma vez
    def sola(u, k):
        return 0.40 * suave((k - 0.62) / 0.38) if u is None else 0.40 * (1 - suave(u / 0.6)) - 0.10 * suave((u - 0.55) / 0.35)

    alto = _altura_da_perna(esq, pn, m, sola)

    def andar(t):
        P = guarda(Pose())
        f = t * m.quadros
        meio = m.quadros / 2
        c = math.cos(TAU * t)                       # 1 com o pé "d" na frente, chegando
        x = math.cos(TAU * (t - 0.30))              # 1 com o peso todo na perna "d"
        cai = sum(math.exp(-((f - q) % m.quadros) / 2.2) for q in (0, meio))            # 1 na pisada, some em uns 6 quadros
        chega = sum(suave(1 - ((q - f) % m.quadros) / 7.0) for q in (0, meio))          # sobe antes da pisada
        P.move("quadril", (0.026 * x, 0, alto[round(f) % m.quadros] - BASE_SEN["quadril.z"] + 0.005 * chega - 0.004 * cai))
        P.gira("quadril", Z, -0.085 * c)
        P.gira("quadril", Y, 0.022 * x)
        P.gira("coluna", Y, -0.016 * x)
        P.gira("coluna", Z, 0.075 * c)
        P.gira("coluna", X, 0.018 + 0.016 * cai - 0.010 * chega)
        P.gira("peito", Z, 0.085 * math.cos(TAU * (t - 0.03)))
        P.gira("cabeca", Z, -0.075 * c)
        P.gira("cabeca", Y, -0.022 * math.cos(TAU * (t - 0.40)))
        for l, sg in LADOS:
            # o braço vai com a perna do outro lado, um pouco atrasado, e o punho chega à frente com o cotovelo mais dobrado
            vai = -sg * math.cos(TAU * (t - 0.045))
            braco(P, l, sg, frente=0.24 * vai + 0.02, cotovelo=0.12 * max(0.0, vai), abre=0.02)
            P.gira(f"clavicula_{l}", Z, -sg * 0.05 * vai)
            perna(P, l, coxa=0.32 * m.pe(l, t)[1], joelho=0.55 * m.pe(l, t)[1], sg=sg)
        for q in (0, meio):
            _bronze(P, (f - q) % m.quadros, 0, 0.42)
        return _quinas(P)

    def pes(t):
        r, so = {}, {}
        for l in "de":
            d, _, u, k = m.pe(l, t)
            so[l] = sola(u, k)
            r[l] = d + pn.meio[l]
        return r, so

    amostrar_fluido(arm, "parado", 150, parado, True, pn, None, (), esq)
    amostrar_fluido(arm, "andar", m.quadros, andar, True, pn, pes, (), esq)
    gravar_golpes(arm, esq, pn, BASE_SEN, {**CURTOS_SEN, **SEN}, ())
    v = MORTE_SEN
    v.ossos = set(esq.ordem)
    pn.joelho = JOELHOS
    amostrar_fluido(arm, "morrer", v.quadros, lambda t: v.pose(BASE_SEN, t * v.quadros), False, pn, pes_do_golpe(v, pn), (), esq, cai=False,
                    antes=lambda po, t: prender_maos(esq, v, po, t * v.quadros),
                    fim=lambda poses: desabar(arm, esq, poses, SOLTA_SEN, FOLGA_SEN, M_SEN, {}, (1300.0, 0.80, 0.05, 0.50), ROLA_SEN, PASSA_SEN))
    guardar_velocidade("col_sentinela", m)


# ================================================================ os golpes

def _forca_no_chao(P, f, sg=1):
    """Fazendo força contra o chão antes de erguer a muralha: a pedra vibra curto e o bronze chocalha."""
    k = tr(f, [(13, 0), (27, 1, 'l'), (30, 0)])
    P.gira("coluna", X, 0.010 * k * math.sin(f * 2.7))
    P.gira("cabeca", Y, 0.016 * k * math.sin(f * 3.1))
    _portas(P, 0.05 * k * abs(math.sin(f * 1.3)))
    for l, s_ in LADOS:
        P.gira(f"clavicula_{l}", Y, 0.016 * k * math.sin(f * 3.4 + s_))


def _soa_o_peito(P, f, sg=1):
    """O peito é um sino: depois da pancada o corpo inteiro vibra curto, e isso vai morrendo."""
    k = tr(f, [(39, 0), (41, 1, 'l'), (52, 0.45), (72, 0, 'f')])
    P.gira("coluna", X, 0.014 * k * math.sin(f * 2.9))
    P.gira("peito", Y, 0.015 * k * math.sin(f * 3.3))
    P.gira("cabeca", Y, 0.030 * k * math.sin(f * 2.5 + 1))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.018 * k * math.sin(f * 3.1 + s_))


def _arranca(P, f, sg=1):
    """Puxando as próprias portas: a cada tranco elas cedem mais um pouco e o corpo inteiro treme de força."""
    k = tr(f, [(12, 0), (44, 1, 'l'), (48, 0), (49, 1.2), (62, 0, 'f')])
    P.gira("coluna", X, 0.012 * k * math.sin(f * 2.7))
    P.gira("peito", Y, 0.012 * k * math.sin(f * 3.4 + 1))
    P.gira("cabeca", X, 0.020 * k * math.sin(f * 3.1 + 2))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.014 * k * math.sin(f * 3.3 + s_))


SEN = {
    # Gancho: senta nas pernas, o punho passa rente ao chão e sobe com o corpo inteiro atrás.
    "gancho": GolpeSen(54, 27, {
        "quadril.y": [(0, 0), (14, 0.045), (21, 0.045), (27, -0.03, 'b'), (32, -0.055, 'f'), (42, -0.045), (54, 0)],
        "quadril.x": [(0, 0), (14, 0.035), (21, 0.035), (28, -0.01), (42, -0.02), (54, 0)],
        "quadril.z": [(0, 0), (14, -0.090), (21, -0.110), (26, -0.090), (32, 0.008, 'f'), (42, 0.0), (54, 0)],
        "quadril.frente": [(0, 0), (14, 0.16), (21, 0.20), (27, 0.12), (32, -0.10, 'f'), (42, -0.07), (54, 0)],
        "quadril.lado": [(0, 0), (14, 0.08), (21, 0.12), (27, 0.05), (32, -0.06, 'f'), (42, -0.05), (54, 0)],
        "quadril.giro": [(0, 0), (14, 0.26), (21, 0.32), (27, -0.08, 'b'), (32, -0.26, 'f'), (42, -0.22), (54, 0)],
        "coluna.frente": [(0, 0), (14, 0.12), (21, 0.16), (27, 0.10), (32, -0.13, 'f'), (42, -0.10), (54, 0)],
        "coluna.lado": [(0, 0), (14, 0.14), (21, 0.20), (27, 0.09), (32, -0.12, 'f'), (42, -0.09), (54, 0)],
        "coluna.giro": [(0, 0), (14, 0.22), (22, 0.28), (28, -0.12, 'b'), (33, -0.24, 'f'), (42, -0.20), (54, 0)],
        "peito.frente": [(0, 0), (14, 0.08), (22, 0.10), (32, -0.13, 'f'), (42, -0.10), (54, 0)],
        "peito.giro": [(0, 0), (15, 0.10), (22, 0.14), (29, -0.12, 'b'), (42, -0.12), (54, 0)],
        "cabeca.frente": [(0, 0), (20, -0.08), (32, -0.16), (42, -0.10), (54, 0)],
        "clavicula_d.tras": [(0, 0), (16, 0.26), (22, 0.30), (28, -0.22, 'b'), (42, -0.20), (54, 0)],
        "clavicula_d.sobe": [(0, 0), (16, -0.10), (26, -0.10), (32, 0.30, 'f'), (42, 0.26), (54, 0)],
        "braco_d.frente": [(0, 0), (12, -0.50), (21, -0.70), (27, 0.70, 'b'), (32, 2.0, 'f'), (42, 1.9), (54, 0)],
        "braco_d.abre": [(0, 0), (12, 0.22), (21, 0.25), (27, 0.05), (42, -0.05), (54, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.80), (21, 0.55), (27, 0.35), (32, 0.95, 'f'), (42, 0.90), (54, 0)],
        "braco_e.frente": [(0, 0), (14, 0.65), (22, 0.75), (30, -0.45, 'b'), (42, -0.40), (54, 0)],
        "braco_e.abre": [(0, 0), (14, 0.10), (30, 0.30), (42, 0.26), (54, 0)],
        "braco_e.cotovelo": [(0, 0), (14, 1.0), (22, 1.05), (30, 0.85), (42, 0.80), (54, 0)],
    }, {"d": [(0, 26, 0.03, -0.06), (32, 54, 0.02, -0.09)], "e": [(0, 7, 0, 0.13), (20, 54, -0.03, -0.27)]},
        {"d": ([(18, (0.36, 0.16, 0.27)), (22, (0.36, 0.05, 0.19), 'l'), (25, (0.30, -0.09, 0.180), 'l'), (27, (0.21, -0.29, 0.245), 'l'), (29, (0.11, -0.38, 0.47), 'l'),
                (31, (0.06, -0.37, 0.77), 'l'), (34, (0.05, -0.27, 0.97), 'f'), (54, (0.05, -0.27, 0.97))], [(17, 0), (22, 1), (35, 1), (43, 0)])},
        anda=V_SEN, sobe={"d": 0.012, "e": 0.05}, lados=True,
        firme=({"d": [(0, 3, 0, 0), (11, 26, 0.04, 0.06), (32, 48, 0.03, 0.04), (53, 54, 0, 0)], "e": [(0, 10, 0, 0), (21, 44, -0.03, -0.12), (52, 54, 0, 0)]}, None)),

    # Dois punhos: junta as mãos acima do sino da cabeça e o corpo inteiro cai em cima delas.
    "dois_punhos": GolpeSen(58, 32, {
        "quadril.y": [(0, 0), (14, 0.045), (25, 0.05), (32, -0.08, 'b'), (43, -0.075), (58, -0.005)],
        "quadril.z": [(0, 0), (9, -0.035), (22, 0.006), (32, -0.135, 'b'), (34, -0.143, 'f'), (43, -0.135), (58, 0)],
        "quadril.frente": [(0, 0), (18, -0.10), (26, -0.13), (32, 0.42, 'b'), (43, 0.40), (57, 0)],
        "coluna.frente": [(0, 0), (18, -0.13), (27, -0.17), (32, 0.27, 'b'), (34, 0.30, 'f'), (43, 0.27), (57, 0)],
        "peito.frente": [(0, 0), (19, -0.10), (27, -0.13), (32, 0.22, 'b'), (43, 0.19), (57, 0)],
        "cabeca.frente": [(0, 0), (20, -0.02), (32, -0.05, 'b'), (57, 0)],
        **_dois("clavicula_%s.sobe", [(0, 0), (20, 0.34), (28, 0.38), (32, -0.18, 'b'), (43, -0.17), (56, 0)]),
        **_dois("clavicula_%s.tras", [(0, 0), (20, 0.12), (28, 0.12), (32, -0.36, 'b'), (43, -0.34), (56, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (8, 0.45), (21, 1.95), (28, 2.10, 'l'), (32, 1.05, 'b'), (43, 1.0), (58, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (10, 0.28), (21, 0.02), (28, -0.08), (32, -0.12), (43, -0.10), (58, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (10, 1.0), (21, 1.10), (28, 1.30), (32, 0.10, 'b'), (43, 0.12), (58, 0)]),
    }, {"d": [(0, 58, 0.03, -0.06)], "e": [(0, 8, 0, 0.13), (27, 58, -0.04, -0.33)]},
        _espelha(([(27, (0.075, -0.06, 0.99)), (32, (0.062, -0.35, 0.050), 'b'), (58, (0.062, -0.35, 0.050))], [(28, 0), (32, 1, 'b'), (43, 1), (50, 0)])),
        anda=V_SEN, sobe=0.055, lados=True, treme=0.014,
        firme=({"d": [(0, 3, 0, 0), (12, 58, 0.04, 0.10)], "e": [(0, 13, 0, 0), (28, 46, -0.04, -0.15), (56, 58, 0, 0)]}, None)),

    # Marcha: joelho no alto, a perna desce esticada e o pé inteiro bate no chão. O braço contrário marca o passo.
    # `marcha` sai da caminhada; `marcha_segue` emenda na pisada anterior, com o outro pé.
    "marcha": GolpeSen(40, 22, {
        "quadril.x": [(0, 0), (9, -0.045), (18, -0.050), (22, -0.012, 'b'), (40, 0)],
        "quadril.z": [(0, 0), (7, -0.02), (16, 0.010), (22, -0.085, 'b'), (24, -0.090, 'f'), (31, -0.08), (40, 0)],
        "quadril.y": [(0, 0), (12, 0.025), (18, 0.03), (22, -0.04, 'b'), (31, -0.035), (40, 0)],
        "quadril.frente": [(0, 0), (12, -0.10), (18, -0.14), (22, 0.10, 'b'), (31, 0.09), (40, 0)],
        "quadril.lado": [(0, 0), (10, -0.13), (18, -0.17), (22, 0.04, 'b'), (40, 0)],
        "quadril.giro": [(0, 0), (12, -0.16), (18, -0.20), (22, 0.12, 'b'), (31, 0.10), (40, 0)],
        "coluna.frente": [(0, 0), (12, -0.05), (18, -0.07), (22, 0.12, 'b'), (24, 0.15, 'f'), (31, 0.12), (40, 0)],
        "coluna.giro": [(0, 0), (12, 0.18), (18, 0.24), (22, -0.12, 'b'), (31, -0.10), (40, 0)],
        "coluna.lado": [(0, 0), (12, 0.10), (18, 0.13), (24, 0), (40, 0)],
        "cabeca.frente": [(0, 0), (12, 0.04), (18, 0.05), (22, 0.0, 'b'), (40, 0)],
        "braco_e.frente": [(0, 0), (12, 0.85), (18, 1.0), (22, -0.32, 'b'), (31, -0.28), (40, 0)],
        "braco_e.cotovelo": [(0, 0), (12, 1.05), (18, 1.2), (22, 0.35, 'b'), (40, 0)],
        "braco_d.frente": [(0, 0), (12, -0.45), (18, -0.58), (22, 0.32, 'b'), (31, 0.28), (40, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.35), (18, 0.4), (22, 0.6, 'b'), (40, 0)],
        "braco_d.abre": [(0, 0), (18, 0.12), (22, 0.20), (40, 0)],
        "braco_e.abre": [(0, 0), (18, 0.08), (22, 0.22), (40, 0)],
        "perna_d.joelho": [(3, 0), (11, 1.15), (18, 1.0), (22, 0.1)],
        "perna_d.coxa": [(3, 0), (11, 1.0), (18, 1.25), (22, 0.3)],
    }, {"e": [(0, 40, -0.01, -0.06)], "d": [(0, 4, 0, 0.13), (22, 40, 0.02, -0.295)]},
        anda=V_SEN, lados=True, treme=0.014,
        voos={"d": [(4, (0, 0.13, 0)), (11, (0.02, -0.09, 0.135)), (17, (0.025, -0.27, 0.170)), (19, (0.025, -0.30, 0.165)), (22, (0.02, -0.295, 0), 'b')]},
        firme=({"e": [(0, 40, -0.01, 0.03)], "d": [(0, 4, 0, 0), (22, 33, 0.02, -0.1), (39, 40, 0, 0)]},
               {"d": [(4, (0, 0, 0)), (11, (0.02, -0.10, 0.135)), (17, (0.025, -0.155, 0.170)), (19, (0.025, -0.16, 0.165)), (22, (0.02, -0.1, 0), 'b'), (33, (0.02, -0.1, 0)),
                      (36, (0.01, -0.05, 0.03)), (39, (0, 0, 0))]})),

    "marcha_segue": GolpeSen(38, 20, {
        "quadril.x": [(0, 0.012), (8, -0.045), (16, -0.050), (20, -0.012, 'b'), (38, 0)],
        "quadril.z": [(0, -0.08), (7, -0.02), (14, 0.010), (20, -0.088, 'b'), (22, -0.093, 'f'), (29, -0.08), (38, 0)],
        "quadril.y": [(0, -0.035), (10, 0.02), (16, 0.03), (20, -0.04, 'b'), (29, -0.035), (38, 0)],
        "quadril.frente": [(0, 0.09), (10, -0.10), (16, -0.14), (20, 0.10, 'b'), (29, 0.09), (38, 0)],
        "quadril.lado": [(0, -0.04), (9, -0.13), (16, -0.17), (20, 0.04, 'b'), (38, 0)],
        "quadril.giro": [(0, -0.10), (10, -0.16), (16, -0.20), (20, 0.12, 'b'), (29, 0.10), (38, 0)],
        "coluna.frente": [(0, 0.12), (10, -0.05), (16, -0.07), (20, 0.12, 'b'), (22, 0.15, 'f'), (29, 0.12), (38, 0)],
        "coluna.giro": [(0, 0.10), (10, 0.18), (16, 0.24), (20, -0.12, 'b'), (29, -0.10), (38, 0)],
        "coluna.lado": [(0, 0), (10, 0.10), (16, 0.13), (22, 0), (38, 0)],
        "cabeca.frente": [(0, 0), (10, 0.04), (16, 0.05), (20, 0.0, 'b'), (38, 0)],
        "braco_e.frente": [(0, 0.28), (10, 0.85), (16, 1.0), (20, -0.32, 'b'), (29, -0.28), (38, 0)],
        "braco_e.cotovelo": [(0, 0.6), (10, 1.05), (16, 1.2), (20, 0.35, 'b'), (38, 0)],
        "braco_d.frente": [(0, -0.28), (10, -0.45), (16, -0.58), (20, 0.32, 'b'), (29, 0.28), (38, 0)],
        "braco_d.cotovelo": [(0, 0.35), (10, 0.35), (16, 0.4), (20, 0.6, 'b'), (38, 0)],
        "braco_d.abre": [(0, 0.22), (16, 0.12), (20, 0.20), (38, 0)],
        "braco_e.abre": [(0, 0.20), (16, 0.08), (20, 0.22), (38, 0)],
        "perna_d.joelho": [(1, 0), (9, 1.15), (16, 1.0), (20, 0.1)],
        "perna_d.coxa": [(1, 0), (9, 1.0), (16, 1.25), (20, 0.3)],
    }, {"e": [(0, 38, -0.02, -0.16)], "d": [(0, 1, 0.01, 0.03), (20, 38, 0.02, -0.283)]},
        anda=V_SEN, lados=True, treme=0.014,
        voos={"d": [(1, (0.01, 0.03, 0)), (9, (0.02, -0.13, 0.135)), (15, (0.025, -0.27, 0.170)), (17, (0.025, -0.30, 0.165)), (20, (0.02, -0.283, 0), 'b')]},
        firme=({"e": [(0, 38, -0.02, -0.06)], "d": [(0, 1, 0.01, 0.03), (20, 32, 0.02, -0.1), (37, 38, 0, 0)]},
               {"d": [(1, (0.01, 0.03, 0)), (9, (0.02, -0.11, 0.135)), (15, (0.025, -0.155, 0.170)), (17, (0.025, -0.16, 0.165)), (20, (0.02, -0.1, 0), 'b'), (32, (0.02, -0.1, 0)),
                      (35, (0.01, -0.05, 0.03)), (37, (0, 0, 0))]})),

    # Badalada: abre o corpo, ergue o punho ao lado do sino da cabeça e bate nas próprias portas. O som as escancara e joga os braços
    # para fora; atrás delas o sino velho balança, e elas voltam rangendo.
    "badalada": GolpeSen(88, 40, {
        "quadril.y": [(0, 0), (18, 0.03), (34, 0.04), (40, 0.0, 'b'), (48, -0.045, 'f'), (68, -0.035), (88, 0)],
        "quadril.z": [(0, 0), (16, -0.040), (34, -0.045), (40, -0.030), (48, -0.025), (68, -0.025), (88, 0)],
        "quadril.frente": [(0, 0), (18, -0.08), (34, -0.12), (40, 0.08, 'b'), (48, -0.09, 'f'), (68, -0.07), (88, 0)],
        "quadril.giro": [(0, 0), (18, 0.18), (34, 0.24), (40, -0.06, 'b'), (50, 0), (88, 0)],
        "coluna.frente": [(0, 0), (18, -0.10), (34, -0.14), (40, 0.12, 'b'), (48, -0.15, 'f'), (68, -0.12), (88, 0)],
        "coluna.giro": [(0, 0), (18, 0.24), (34, 0.30), (40, -0.10, 'b'), (50, 0), (88, 0)],
        "coluna.lado": [(0, 0), (18, 0.05), (34, 0.07), (40, -0.03, 'b'), (50, 0), (88, 0)],
        "peito.frente": [(0, 0), (18, -0.08), (34, -0.11), (40, 0.08, 'b'), (48, -0.14, 'f'), (68, -0.11), (88, 0)],
        "cabeca.frente": [(0, 0), (20, -0.08), (34, -0.10), (40, 0.10, 'b'), (50, -0.22, 'f'), (68, -0.17), (88, 0)],
        "clavicula_d.tras": [(0, 0), (20, 0.28), (34, 0.32), (40, -0.12, 'b'), (48, 0.26, 'f'), (68, 0.22), (88, 0)],
        "clavicula_e.tras": [(0, 0), (20, 0.20), (34, 0.24), (40, 0.12), (48, 0.28, 'f'), (68, 0.24), (88, 0)],
        "clavicula_d.sobe": [(0, 0), (20, 0.24), (34, 0.30), (40, 0.04, 'b'), (68, 0.08), (88, 0)],
        "braco_d.frente": [(0, 0), (12, 0.40), (26, 0.70), (34, 0.65), (40, 1.00, 'b'), (49, 0.12, 'f'), (68, 0.12), (88, 0)],
        "braco_d.abre": [(0, 0), (12, 0.55), (26, 1.10), (34, 1.18), (40, 0.25, 'b'), (49, 0.95, 'f'), (68, 0.85), (88, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.90), (26, 1.25), (34, 1.35), (40, 1.55, 'b'), (49, 0.30, 'f'), (68, 0.34), (88, 0)],
        "braco_d.rola": [(0, 0), (34, 0.1), (39, 1.25, 'l'), (41, 1.25), (48, 0.1, 'f'), (56, 0), (88, 0)],
        "braco_e.frente": [(0, 0), (18, -0.12), (34, -0.20), (40, -0.10), (49, 0.12, 'f'), (68, 0.12), (88, 0)],
        "braco_e.abre": [(0, 0), (18, 0.45), (34, 0.55), (40, 0.50), (49, 0.92, 'f'), (68, 0.82), (88, 0)],
        "braco_e.cotovelo": [(0, 0), (18, 0.30), (34, 0.34), (49, 0.26), (88, 0)],
        "porta.abre": [(0, 0), (20, 0.05), (39, 0.02), (40, 0.0), (45, 1.10, 'f'), (56, 0.80), (64, 0.86), (78, 0.10, 's'), (80, 0.0, 'b'), (88, 0)],
        "sino.balanca": [(0, 0), (39, 0), (45, -0.55, 'f'), (54, 0.10), (63, -0.38), (72, 0.08), (80, -0.10), (88, 0)],
    }, {"d": [(0, 4, 0, 0), (17, 80, 0.05, 0.06), (87, 88, 0, 0)], "e": [(0, 88, -0.05, -0.03)]},
        {"d": ([(34, (0.43, -0.09, 0.80)), (37, (0.30, -0.30, 0.70), 'l'), (40, (0.120, -0.135, 0.605), 'b'), (42, (0.125, -0.145, 0.605)), (88, (0.30, -0.25, 0.62))],
               [(33, 0), (38, 1), (42, 1), (46, 0)], [(0, (-0.92, 0.38, 0.0))], "peito")},
        sobe=0.03, extra=_soa_o_peito, olha=0.35),

    # Muralha: agacha, crava os punhos no chão, faz força e ergue a parede com as mãos.
    "muralha": GolpeSen(72, 34, {
        "quadril.y": [(0, 0), (14, 0.03), (27, 0.035), (34, 0.0, 'b'), (40, -0.02, 'f'), (54, -0.02), (72, 0)],
        "quadril.z": [(0, 0), (13, -0.138, 'b'), (27, -0.146), (34, -0.05, 'b'), (40, -0.004, 'f'), (54, -0.008), (72, 0)],
        "quadril.frente": [(0, 0), (13, 0.42, 'b'), (27, 0.45), (34, 0.12, 'b'), (40, -0.07, 'f'), (54, -0.05), (72, 0)],
        "coluna.frente": [(0, 0), (13, 0.26, 'b'), (27, 0.29), (34, 0.08, 'b'), (40, -0.13, 'f'), (54, -0.10), (72, 0)],
        "peito.frente": [(0, 0), (13, 0.20, 'b'), (27, 0.23), (34, 0.0, 'b'), (40, -0.11, 'f'), (54, -0.09), (72, 0)],
        "cabeca.frente": [(0, 0), (14, -0.10), (27, -0.14), (40, -0.08), (72, 0)],
        **_dois("clavicula_%s.tras", [(0, 0), (13, -0.34, 'b'), (27, -0.36), (36, -0.10), (54, 0), (72, 0)]),
        **_dois("clavicula_%s.sobe", [(0, 0), (13, -0.16, 'b'), (30, -0.02), (40, 0.28, 'f'), (54, 0.25), (72, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (13, 0.95), (27, 0.95), (34, 1.3, 'b'), (40, 1.75, 'f'), (54, 1.68), (72, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (7, 0.30), (13, 0.08), (27, 0.08), (40, 0.18), (54, 0.18), (72, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (7, 0.7), (13, 0.15), (27, 0.12), (34, 0.6, 'b'), (40, 0.55), (54, 0.55), (72, 0)]),
        **_dois("braco_%s.pulso", [(0, 0), (13, 0.0), (27, 0.0), (40, 0.55), (54, 0.45), (72, 0)]),
    }, {"d": [(0, 3, 0, 0), (12, 64, 0.05, 0.08), (71, 72, 0, 0)], "e": [(0, 2, 0, 0), (11, 62, -0.05, -0.10), (70, 72, 0, 0)]},
        _espelha(([(8, (0.27, -0.24, 0.24)), (13, (0.170, -0.30, 0.045), 'b'), (27, (0.170, -0.30, 0.038)), (34, (0.21, -0.38, 0.46), 'b'), (40, (0.25, -0.33, 0.80), 'f'), (54, (0.26, -0.32, 0.79)),
                   (72, (0.30, -0.2, 0.45))], [(6, 0), (13, 1), (42, 1), (56, 0)])),
        sobe=0.03, extra=_forca_no_chao),

    # Blocos: a pedra sobe do chão até a palma, ele a encosta no ombro, torce o corpo e empurra como um peso de arremesso.
    "blocos": GolpeSen(64, 40, {
        "quadril.y": [(0, 0), (16, 0.04), (33, 0.05), (40, -0.055, 'b'), (50, -0.045), (64, 0)],
        "quadril.x": [(0, 0), (16, 0.03), (33, 0.04), (40, -0.02, 'b'), (64, 0)],
        "quadril.z": [(0, 0), (12, -0.035), (33, -0.080), (40, -0.01, 'b'), (43, 0.0, 'f'), (52, -0.03), (64, 0)],
        "quadril.frente": [(0, 0), (16, -0.05), (33, -0.09), (40, 0.13, 'b'), (52, 0.11), (64, 0)],
        "quadril.giro": [(0, 0), (16, 0.26), (33, 0.38), (40, -0.24, 'b'), (52, -0.21), (64, 0)],
        "coluna.frente": [(0, 0), (16, -0.05), (33, -0.10), (40, 0.14, 'b'), (46, 0.20, 'f'), (52, 0.17), (64, 0)],
        "coluna.giro": [(0, 0), (16, 0.25), (33, 0.38), (40, -0.25, 'b'), (52, -0.22), (64, 0)],
        "coluna.lado": [(0, 0), (16, 0.09), (33, 0.14), (40, -0.09, 'b'), (52, -0.07), (64, 0)],
        "peito.giro": [(0, 0), (16, 0.12), (33, 0.18), (40, -0.14, 'b'), (52, -0.12), (64, 0)],
        "cabeca.giro": [(0, 0), (33, -0.15), (42, 0), (64, 0)],
        "clavicula_d.tras": [(0, 0), (18, 0.18), (33, 0.28), (40, -0.34, 'b'), (52, -0.28), (64, 0)],
        "clavicula_d.sobe": [(0, 0), (18, 0.12), (33, 0.16), (40, 0.26, 'b'), (52, 0.08), (64, 0)],
        "braco_d.frente": [(0, 0), (9, -0.30), (20, 0.65), (33, 0.55), (40, 1.75, 'b'), (46, 1.4, 'f'), (52, 1.2), (64, 0)],
        "braco_d.abre": [(0, 0), (9, 0.40), (20, 0.60), (33, 0.68), (40, 0.0, 'b'), (52, -0.05), (64, 0)],
        "braco_d.cotovelo": [(0, 0), (9, 0.4), (20, 1.55), (33, 1.65), (40, 0.12, 'b'), (52, 0.25), (64, 0)],
        "braco_d.pulso": [(0, 0), (9, 0.4), (20, -0.4), (33, -0.5), (40, 0.3, 'b'), (52, 0.2), (64, 0)],
        "braco_e.frente": [(0, 0), (16, 1.0), (33, 1.25), (40, -0.32, 'b'), (52, -0.28), (64, 0)],
        "braco_e.abre": [(0, 0), (16, 0.15), (33, 0.12), (40, 0.42, 'b'), (52, 0.34), (64, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.30), (33, 0.15), (40, 0.80, 'b'), (52, 0.7), (64, 0)],
    }, {"d": [(0, 5, 0, -0.03), (17, 41, 0.04, -0.04), (49, 64, 0.01, -0.28)], "e": [(0, 8, 0, 0.12), (30, 64, -0.03, -0.34)]},
        {"d": ([(14, (0.40, 0.02, 0.50)), (20, (0.40, -0.03, 0.78)), (33, (0.37, 0.07, 0.74)), (37, (0.30, -0.14, 0.80), 'l'), (40, (0.16, -0.39, 0.90), 'b'), (46, (0.08, -0.42, 0.66), 'f'),
                (64, (0.12, -0.35, 0.5))], [(12, 0), (19, 1), (42, 1), (52, 0)])},
        anda=V_SEN, sobe=0.05, lados=True,
        firme=({"d": [(0, 4, 0, 0), (14, 42, 0.05, 0.08), (56, 64, 0, 0.0)], "e": [(0, 14, 0, 0), (30, 50, -0.04, -0.13), (62, 64, 0, 0)]}, None)),

    # Rugido: fecha-se como um templo em vigília, e abre o peito de uma vez; as portas escancaram e tornam a fechar.
    "rugido": GolpeSen(72, 32, {
        "quadril.y": [(0, 0), (20, 0.025), (32, -0.04, 'b'), (52, -0.035), (72, 0)],
        "quadril.z": [(0, 0), (20, -0.065), (32, -0.015, 'b'), (52, -0.02), (72, 0)],
        "quadril.frente": [(0, 0), (20, 0.14), (32, -0.11, 'b'), (52, -0.09), (72, 0)],
        "coluna.frente": [(0, 0), (20, 0.14), (27, 0.16), (32, -0.15, 'b'), (52, -0.13), (72, 0)],
        "peito.frente": [(0, 0), (20, 0.10), (27, 0.12), (32, -0.15, 'b'), (52, -0.12), (72, 0)],
        "cabeca.frente": [(0, 0), (20, 0.16), (33, -0.24, 'b'), (52, -0.20), (72, 0)],
        **_dois("clavicula_%s.tras", [(0, 0), (20, -0.25), (32, 0.32, 'b'), (52, 0.28), (72, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (20, 0.60), (27, 0.65), (33, 0.05, 'b'), (52, 0.05), (72, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (10, 0.30), (22, -0.05), (33, 0.95, 'b'), (52, 0.88), (72, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (20, 1.10), (27, 1.2), (33, 0.40, 'b'), (52, 0.42), (72, 0)]),
        "porta.abre": [(0, 0), (30, 0), (36, 1.0, 'f'), (46, 0.8), (62, 0.06), (64, 0, 'b'), (72, 0)],
        "sino.balanca": [(0, 0), (31, 0), (37, -0.5, 'f'), (46, 0.08), (55, -0.25), (64, 0)],
    }, {"d": [(0, 4, 0, 0), (15, 64, 0.05, 0.04), (71, 72, 0, 0)], "e": [(0, 72, -0.035, -0.03)]}, sobe=0.03),

    # Chama: junta as mãos embaixo e ergue as duas, como quem levanta uma coluna.
    "invocar": GolpeSen(76, 36, {
        "quadril.z": [(0, 0), (18, -0.075), (36, -0.008, 'b'), (54, -0.012), (76, 0)],
        "quadril.y": [(0, 0), (18, 0.025), (36, -0.02), (54, -0.02), (76, 0)],
        "quadril.frente": [(0, 0), (18, 0.14), (36, -0.06, 'b'), (54, -0.05), (76, 0)],
        "coluna.frente": [(0, 0), (18, 0.14), (24, 0.15), (36, -0.12, 'b'), (54, -0.10), (76, 0)],
        "peito.frente": [(0, 0), (18, 0.08), (36, -0.11, 'b'), (54, -0.09), (76, 0)],
        "cabeca.frente": [(0, 0), (18, 0.08), (38, -0.16), (54, -0.14), (76, 0)],
        **_dois("clavicula_%s.sobe", [(0, 0), (20, -0.08), (38, 0.28), (54, 0.25), (76, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (18, 0.35), (24, 0.40), (38, 1.65), (54, 1.58), (76, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (18, 0.35), (24, 0.38), (38, 0.22), (54, 0.20), (76, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (18, 0.30), (24, 0.34), (38, 0.70), (54, 0.65), (76, 0)]),
        "porta.abre": [(0, 0), (30, 0.02), (38, 0.42, 'f'), (56, 0.34), (68, 0, 'b'), (76, 0)],
    }, {"d": [(0, 4, 0, 0), (15, 68, 0.05, 0.03), (75, 76, 0, 0)], "e": [(0, 76, -0.035, -0.03)]}, sobe=0.03),

    # Fúria: agarra as argolas das próprias portas e puxa. Elas cedem aos trancos (quadros 20, 27, 34 e 41) e escancaram de uma vez: o
    # sino velho aparece, aceso, e dobra. Dali em diante elas não fecham mais.
    "furia": GolpeSen(100, 48, {
        "quadril.y": [(0, 0), (16, 0.02), (44, 0.035), (48, -0.02, 'b'), (54, -0.045, 'f'), (78, -0.04), (100, 0)],
        "quadril.z": [(0, 0), (16, -0.060), (44, -0.082), (48, -0.035, 'b'), (54, -0.015, 'f'), (78, -0.02), (100, 0)],
        "quadril.frente": [(0, 0), (16, 0.10), (44, 0.13), (48, 0.0, 'b'), (54, -0.12, 'f'), (78, -0.10), (100, 0)],
        "coluna.frente": [(0, 0), (16, 0.10), (20, 0.05, 'b'), (24, 0.11), (27, 0.05, 'b'), (31, 0.12), (34, 0.05, 'b'), (38, 0.13), (41, 0.05, 'b'), (45, 0.14), (49, -0.12, 'b'), (55, -0.17, 'f'), (78, -0.14), (100, 0)],
        "peito.frente": [(0, 0), (16, 0.06), (44, 0.09), (49, -0.12, 'b'), (55, -0.16, 'f'), (78, -0.13), (100, 0)],
        "cabeca.frente": [(0, 0), (16, 0.14), (44, 0.20), (49, -0.14, 'b'), (56, -0.28, 'f'), (78, -0.24), (100, 0)],
        **_dois("clavicula_%s.tras", [(0, 0), (14, 0.10), (44, 0.16), (49, 0.32, 'b'), (78, 0.28), (100, 0)]),
        **_dois("braco_%s.frente", [(0, 0), (14, 1.00), (44, 0.95), (49, 0.45, 'b'), (56, 0.08, 'f'), (78, 0.08), (100, 0)]),
        **_dois("braco_%s.abre", [(0, 0), (8, 0.45), (14, 0.22), (44, 0.34), (49, 0.90, 'b'), (56, 1.05, 'f'), (78, 0.95), (100, 0)]),
        **_dois("braco_%s.cotovelo", [(0, 0), (14, 1.50), (44, 1.45), (49, 0.55, 'b'), (56, 0.28, 'f'), (78, 0.32), (100, 0)]),
        **_dois("braco_%s.rola", [(0, 0), (5, 0.1), (14, 1.40), (45, 1.40), (50, 0.35, 'b'), (57, 0, 'f'), (100, 0)]),
        "porta.abre": [(0, 0), (18, 0), (20, 0.10, 'b'), (24, 0.08), (27, 0.20, 'b'), (31, 0.17), (34, 0.32, 'b'), (38, 0.29), (41, 0.46, 'b'), (45, 0.44), (49, 1.95, 'b'), (54, 1.66), (59, 1.86), (65, 1.76),
                       (72, ESCANCARADAS), (100, ESCANCARADAS)],
        "sino.balanca": [(0, 0), (46, 0), (52, -0.62, 'f'), (61, 0.10), (70, -0.48), (79, 0.10), (88, -0.26), (100, 0)],
    }, {"d": [(0, 4, 0, 0), (15, 90, 0.05, 0.04), (99, 100, 0, 0)], "e": [(0, 5, 0, 0), (14, 88, -0.05, -0.04), (98, 100, 0, 0)]},
        _espelha(([(8, (0.23, -0.27, 0.55)), (14, (0.128, -0.140, 0.602)), (41, (0.140, -0.160, 0.602)), (45, (0.146, -0.166, 0.602)), (49, (0.300, -0.230, 0.63), 'b'), (100, (0.36, -0.15, 0.62))],
                  [(6, 0), (14, 1), (47, 1), (52, 0)], [(0, (-0.90, 0.43, 0.0))], "peito")),
        sobe=0.03, extra=_arranca, olha=0.35),
}
SEN["badalada"].ressoa = ((40, 1.5),)
SEN["muralha"].ressoa = ((13, 0.8), (34, 0.7))
SEN["blocos"].ressoa = ((40, 0.7),)
SEN["furia"].ressoa = ((20, 0.4), (27, 0.5), (34, 0.6), (41, 0.7))


def _dano_sen():
    """Um golpe nele: a pedra não amolece, só recua um palmo; o sino da cabeça estala para trás e as portas batem."""
    p = lambda k: [(0, 0), (3, k, 'f'), (9, 0.35 * k), (17, 0)]
    g = GolpeSen(18, 3, {"quadril.y": p(0.018), "quadril.z": p(-0.010), "coluna.frente": p(-0.06), "peito.frente": p(-0.05), "peito.giro": p(0.09), "cabeca.frente": p(-0.13), "cabeca.giro": p(0.07),
                         "porta.abre": [(0, 0), (4, 0.14, 'f'), (9, 0, 'b')], **_dois("braco_%s.frente", p(0.14)), **_dois("braco_%s.abre", p(0.09)), **_dois("braco_%s.cotovelo", p(0.16))}, treme=0.008)
    g.ressoa = ()
    return g


# os clipes que o jogo pede de qualquer criatura
CURTOS_SEN = {"atacar": encurtado(SEN["gancho"], 42, 23), "lancar": encurtado(SEN["blocos"], 44, 24), "dano": _dano_sen()}


# ================================================================ a morte: de joelhos, a última badalada, e o templo vira ruína

def _ultimo_folego(P, f, sg=1):
    """Tentando se erguer e na última badalada: vibra curto, cada vez mais."""
    k = tr(f, [(50, 0), (64, 0.7), (82, 1.5, 'l'), (88, 0)])
    P.gira("coluna", X, 0.010 * k * math.sin(f * 2.7))
    P.gira("cabeca", Y, 0.020 * k * math.sin(f * 3.1 + 2))
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", Z, 0.010 * k * math.sin(f * 3.3 + s_))
        P.gira(f"arco_{l}", X, 0.020 * k * math.sin(f * 2.3 + s_))


MORTE_SEN = QuedaSen(200, 84, {
    "quadril.y": [(0, 0), (8, 0.05, 'f'), (16, 0.045), (30, -0.02, 'b'), (46, -0.04, 'b'), (64, -0.01), (84, -0.01), (95, -0.04), (112, -0.04)],
    "quadril.z": [(0, 0), (8, -0.025), (16, -0.02), (30, -0.238, 'b'), (33, -0.228, 'f'), (37, -0.236), (112, -0.236)],
    "quadril.frente": [(0, 0), (8, -0.11, 'f'), (16, -0.08), (30, 0.06, 'b'), (46, 0.24, 'b'), (64, -0.02), (84, -0.06), (95, 0.26, 'b'), (112, 0.28), (126, 0.45, 'b')],
    "quadril.giro": [(0, 0), (8, 0.12, 'f'), (30, -0.05), (46, 0.10), (64, 0), (110, 0)],
    "coluna.frente": [(0, 0), (8, -0.13, 'f'), (18, -0.08), (30, 0.10, 'b'), (46, 0.18, 'b'), (49, 0.20, 'f'), (64, -0.08), (84, -0.13), (95, 0.20, 'b'), (112, 0.22), (126, 0.32, 'b')],
    "coluna.giro": [(0, 0), (8, 0.10, 'f'), (30, 0), (46, 0.12, 'b'), (64, 0), (112, 0)],
    "peito.frente": [(0, 0), (8, -0.10, 'f'), (30, 0.05, 'b'), (46, 0.10, 'b'), (64, -0.09), (84, -0.14), (95, 0.14, 'b'), (112, 0.16)],
    "cabeca.frente": [(0, 0), (8, -0.16, 'f'), (30, 0.14, 'b'), (46, 0.18), (64, -0.22), (84, -0.30), (96, 0.24, 'b'), (112, 0.24)],
    "clavicula_d.sobe": [(0, 0), (30, 0), (46, 0.10, 'b'), (64, 0.10), (95, -0.10), (112, -0.10)],
    **_dois("clavicula_%s.tras", [(0, 0), (8, 0.20, 'f'), (30, 0), (46, -0.10), (66, 0.26), (84, 0.30), (95, -0.12, 'b'), (112, -0.12)]),
    "braco_d.frente": [(0, 0), (9, 0.20, 'f'), (30, 0.05), (38, 0.50), (46, 0.75, 'b'), (56, 0.6), (68, 0.10), (84, 0.05), (96, 0.30, 'b'), (112, 0.30)],
    "braco_e.frente": [(0, 0), (9, -0.25, 'f'), (30, 0.10), (46, 0.35), (68, 0.10), (84, 0.05), (97, 0.30, 'b'), (112, 0.30)],
    **_dois("braco_%s.abre", [(0, 0), (9, 0.45, 'f'), (18, 0.38), (30, 0.22, 'b'), (46, 0.12), (68, 0.70), (84, 0.80), (96, 0.12, 'b'), (112, 0.12)]),
    **_dois("braco_%s.cotovelo", [(0, 0), (9, 0.35), (30, 0.40), (46, 0.15, 'b'), (68, 0.35), (84, 0.30), (97, 0.15, 'b'), (112, 0.15)]),
    # ele só morre depois da fúria: as portas já estão escancaradas, e é o sino velho que dá a última badalada
    "porta.abre": [(0, ESCANCARADAS), (8, 1.62, 'f'), (18, ESCANCARADAS), (30, 1.60, 'b'), (38, ESCANCARADAS), (84, ESCANCARADAS), (90, 1.9, 'f'), (112, ESCANCARADAS)],
    "sino.balanca": [(0, 0), (6, -0.30, 'f'), (16, 0.08), (26, -0.18), (31, -0.40, 'f'), (41, 0.05), (50, -0.45), (60, 0.0), (68, -0.15), (76, 0.10), (84, -0.75, 'b'), (92, -0.10), (101, -0.75), (112, -0.62)],
}, None,
    {"d": ([(38, (0.29, -0.36, 0.25)), (46, (0.25, -0.34, 0.045), 'b'), (110, (0.25, -0.34, 0.045))], [(36, 0), (46, 1, 'b'), (56, 1), (64, 0)])},
    extra=_ultimo_folego, olha=0.3, treme=0.0,
    pes_livres={"d": [(0, (0.0, 0.0, 0.0)), (30, (0.0, 0.150, 0.0), 'b')], "e": [(0, (0.0, 0.0, 0.0)), (6, (0, 0.0, 0.0)), (13, (-0.01, 0.12, 0.0)), (30, (-0.01, 0.170, 0.0), 'b')]},
    solas={"d": [(16, 0.0), (30, 1.10, 'b')], "e": [(6, 0), (9, 0.3), (13, 0), (18, 0.0), (30, 1.10, 'b')]})
MORTE_SEN.ressoa = ((30, 1.6), (46, 1.0), (84, 1.2))

# quadro em que cada peça se solta: o sino velho sai pelo vão das portas no meio do balanço; depois de cima para baixo, uma puxando a outra
SOLTA_SEN = {"sino": 98, "arco_e": 99, "arco_d": 102, "cabeca": 105, "porta_e": 108, "ombreira_e": 110, "porta_d": 111, "ombreira_d": 113, "braco_e_a": 114, "braco_e_b": 114, "mao_e": 115,
             "braco_d_a": 117, "braco_d_b": 117, "mao_d": 118, "peito": 120, "coluna": 122, "placa": 122, "quadril": 124, "perna_e_a": 125, "perna_d_a": 126, "perna_e_b": 127, "perna_d_b": 128,
             "pe_e": 128, "pe_d": 129}
FOLGA_SEN = {n: 0.97 for n in SOLTA_SEN}
PASSA_SEN = {"sino": ("peito", "coluna", "quadril", "placa")}    # a câmara é oca: a casca do peito, não
ROLA_SEN = {"sino": 0.12, "cabeca": 0.18}      # sino rola; pedra lavrada, não

CRIATURAS["col_sentinela"]["anim"] = anim_sentinela_nova
