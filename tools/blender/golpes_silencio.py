# Clipes do Silêncio (19,6 m por unidade, 1,6 m/s). Trilhas e classes em golpes_colossos.py; esqueleto em chefes/rig_silencio.py.
#
# O dragão de sombra é o único colosso que não pisa: paira um metro acima do chão, em pé, com as asas dobradas como um manto, as
# patas penduradas e a cauda escorrendo. O corpo não tem peso, tem intenção: demora, demora, e o golpe já aconteceu. Depois da
# pancada ele fica imóvel (os outros ainda estão caindo) e só as asas, a cauda e o sino continuam andando: as molas estão neles,
# nunca nos braços.
#
# Canais além dos comuns:
#   pescoco.frente/.lado/.giro  repartido pelos três ossos    boca.abre  mandíbula
#   asa.manto   1 fechada como manto (a postura de guarda), 0 aberta; asa_d.manto e asa_e.manto somam só de um lado
#   asa.bate    para cima (+) ou para baixo (-); asa.frente: varre para a frente (+); asa.estufa: a pele cheia de vento
#   cauda.sobe/.lado  repartido pelos oito ossos    cauda.onda/.vez  onda que desce por ela (força e hora, em voltas)
#   perna_d.jarrete  dobra o tornozelo    pe_d.ponta  dedos para trás
#   dedos_d.fecha     garra: + fecha, - abre        ar.vento  quanto o pano e a cauda ondulam (1 = o normal)
BASE_SIL = {"asa.manto": 1.0, "ar.vento": 1.0, "dedos_d.fecha": 0.10, "dedos_e.fecha": 0.22, "perna_d.coxa": 0.10, "perna_e.coxa": -0.06, "perna_d.joelho": 0.16,
            "perna_e.joelho": 0.04, "braco_d.cotovelo": 0.10, "braco_e.cotovelo": 0.0, "braco_e.abre": 0.04}
MANTO_Q = manto_fechado()
# a pele da asa: em volta de que eixo cada vela estufa e cada dedo ondula (no arquivo, para fora do corpo)
FORA_SIL = {o: (OSSOS_SIL[o][2] - OSSOS_SIL[o][1]).normalized().cross(Vector([float(x) for x in _SIL["repouso_silencio"]()[0][o][0] @ np.array((0, 1.0, 0))])).normalized() for o in MANTO_Q}
DEDOS_SIL = [osso_da_asa(n, l) for l in "de" for n in ("dedo1_a", "dedo2_a", "dedo3_a", "dedo4")]
PONTAS_SIL = [osso_da_asa(n, l) for l in "de" for n in ("dedo1_b", "dedo2_b", "dedo3_b", "vela1", "vela2", "vela3")]
PANO = [Mola(["punho_d", "punho_e"], 2.4, 0.55, 0.5), Mola(DEDOS_SIL, 1.7, 0.42, 0.7), Mola(PONTAS_SIL, 1.4, 0.34, 0.85),
        Mola(["cauda_" + c for c in "bcdefgh"], 1.5, 0.42, 0.6), Mola(["perna_d_c", "perna_e_c", "pe_d", "pe_e"], 1.9, 0.38, 0.6)]
# voando, a asa bate de verdade: o pano mais firme, para a ponta vir atrás sem estalar
PANO_VOO = [PANO[0], Mola(DEDOS_SIL, 2.4, 0.65, 0.5), Mola(PONTAS_SIL, 2.2, 0.7, 0.45), Mola(["cauda_" + c for c in "bcdefgh"], 2.2, 0.8, 0.35), PANO[4]]


# ---------------------------------------------------------------- a pose

def asa_na_pose(P, l, sg, k, bate=0.0, frente=0.0, estufa=0.0):
    """Asa entre aberta (k 0) e manto (1). Os dedos juntam primeiro e o braço dobra depois; abrindo, é o contrário."""
    alvo = {}
    for n in MANTO_SIL:
        o = osso_da_asa(n, l)
        kb = suave(k / 0.8) if n[0] in "dv" else suave((k - 0.12) / 0.88)
        alvo[o] = Quaternion().slerp(MANTO_Q[o], kb)
        if n[0] == "v":
            P.gira(o, FORA_SIL[o], estufa * (1.0 - 0.6 * k))
        q = alvo.get(OSSOS_SIL[o][0], Quaternion()).inverted() @ alvo[o]
        if q.w < 0:
            q = -q
        if q.angle > 1e-5:
            P.gira(o, q.axis.copy(), q.angle)
    aberta = 1.0 - max(0.0, min(1.0, k))
    for n, parte in (("ombro_asa", 0.6 + 0.4 * (1 - aberta)), ("asa_a", 0.25 * aberta), ("asa_b", 0.15 * aberta)):
        o = osso_da_asa(n, l)
        P.gira(o, Y, -sg * bate * parte)
        P.gira(o, Z, -sg * frente * parte)


def ar_no_pano(P, t, vento=1.0):
    """O que nunca para de todo: a cauda, a barra das asas e os dedos delas. `t` em segundos; fecha em 4 s (e em 2 s se `vento` vier de `andar`)."""
    for i, c in enumerate("abcdefgh"):
        P.gira("cauda_" + c, Z, vento * (0.020 + 0.010 * i) * math.sin(TAU * (0.25 * t - 0.09 * i)))
        P.gira("cauda_" + c, X, vento * (0.012 + 0.006 * i) * math.sin(TAU * (0.5 * t - 0.12 * i + 0.2)))
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.17
        for j, n in enumerate(("vela1", "vela2", "vela3")):
            o = osso_da_asa(n, l)
            P.gira(o, FORA_SIL[o], vento * 0.11 * math.sin(TAU * (0.5 * t - 0.17 * j + f)))
        for j, n in enumerate(("dedo1_b", "dedo2_b", "dedo3_b", "dedo4")):
            o = osso_da_asa(n, l)
            P.gira(o, FORA_SIL[o], vento * 0.05 * math.sin(TAU * (0.25 * t - 0.13 * j + f)))


def vulto(v, t, olha=0.5):
    """Dos canais (com a postura de guarda já somada) para a pose. olha: quanto o pescoço e a cabeça desfazem o que o tronco faz."""
    q = lambda n: v.get(n, 0.0)
    P = Pose()
    ar_no_pano(P, t, q("ar.vento"))
    P.move("quadril", (q("quadril.x"), q("quadril.y"), q("quadril.z")))
    soma = {c: sum(q(o + c) for o in ("quadril", "coluna", "peito")) for c in (".lado", ".frente", ".giro")}
    for o in ("quadril", "coluna", "peito", "cabeca"):
        k = -0.4 * olha if o == "cabeca" else 0.0
        P.gira(o, Y, q(o + ".lado") + k * soma[".lado"])
        P.gira(o, X, q(o + ".frente") + k * soma[".frente"])
        P.gira(o, Z, q(o + ".giro") + k * soma[".giro"])
    for o, parte in (("pescoco_a", 0.3), ("pescoco_b", 0.35), ("pescoco_c", 0.35)):
        P.gira(o, Y, parte * (q("pescoco.lado") - 0.6 * olha * soma[".lado"]))
        P.gira(o, X, parte * (q("pescoco.frente") - 0.6 * olha * soma[".frente"]))
        P.gira(o, Z, parte * (q("pescoco.giro") - 0.6 * olha * soma[".giro"]))
    P.gira("queixo", X, q("boca.abre"))
    for i, c in enumerate("abcdefgh"):
        P.gira("cauda_" + c, X, q("cauda.sobe") * (0.07 + 0.0157 * i))
        P.gira("cauda_" + c, Z, q("cauda.lado") * (0.07 + 0.0157 * i))
        P.gira("cauda_" + c, X, q("cauda.onda") * (0.4 + 0.12 * i) * math.sin(TAU * (q("cauda.vez") - 0.085 * i)))
    for l, sg in LADOS:
        b, p = f"braco_{l}", f"perna_{l}"
        braco(P, l, sg, frente=q(b + ".frente"), abre=q(b + ".abre"), cotovelo=q(b + ".cotovelo"), pulso=q(b + ".pulso"), gira=q(b + ".gira"))
        P.gira(f"dedos_{l}", X, q(f"dedos_{l}.fecha"))
        perna(P, l, coxa=q(p + ".coxa"), joelho=q(p + ".joelho"), abre=q(p + ".abre"), sg=sg)
        P.gira(p + "_c", X, -q(p + ".jarrete"))
        P.gira(f"pe_{l}", X, q(f"pe_{l}.ponta"))
        a = f"asa_{l}"
        asa_na_pose(P, l, sg, q("asa.manto") + q(a + ".manto"), q("asa.bate") + q(a + ".bate"), q("asa.frente") + q(a + ".frente"), q("asa.estufa"))
    return P


class Vulto(Golpe):
    def pose(self, base, f):
        v = dict(base)
        for n, pts in self.trilhas.items():
            v[n] = v.get(n, 0.0) + tr(f, pts)
        P = vulto(v, f / 30.0, self.olha)
        if self.extra:
            self.extra(P, f)
        return P


# ---------------------------------------------------------------- o sino que não toca

PRUMO, RAIO_SINO = Vector((0, 0, -1)), 0.027
EIXO_SINO = (OSSOS_SIL["sino"][2] - OSSOS_SIL["sino"][1]).normalized()


def badalar(esq, poses, laco):
    """O sino pende do colar: fica a prumo quando o peito se inclina para a frente, encosta nele quando se inclina para trás, e
    balança um pouco depois do corpo. Corre com o clipe pronto (depois das molas)."""
    n = len(poses)
    pai = esq.pai["sino"]
    dt, w, am = 1.0 / FPS / 4, TAU * 0.9, 0.2
    onde, giros = [], []
    for po in poses:
        M = esq.fk(po)
        R = (M[pai].to_quaternion() @ esq.rep[pai].to_quaternion().inverted())
        onde.append(M[pai] @ esq.loc["sino"].translation)
        giros.append(R)

    def alvo(i, puxa):
        """Para onde ele quer apontar, visto do peito: o prumo, sem entrar no peito."""
        g = giros[i].inverted() @ puxa.normalized()
        dentro = g.dot(FORA_PEITO)
        if dentro < 0:
            g = g - FORA_PEITO * dentro
        return g.normalized() if g.length > 1e-4 else EIXO_SINO.copy()
    d, vel = None, Vector()
    voltas = 3 if laco else 1
    fim = {}
    for q in range((n - 1) * voltas + 1 if laco else n):
        i = q % (n - 1) if laco else q
        h, g = (i - 1) % (n - 1) if laco else max(0, i - 1), (i + 1) % (n - 1) if laco else min(n - 1, i + 1)
        # o tranco do colar (aceleração do ponto de onde ele pende) entra no prumo
        ac = (onde[g] - onde[i] * 2 + onde[h]) * FPS * FPS * M_SIL
        puxa = Vector((0, 0, -9.8)) - Vector([max(-6.0, min(6.0, 0.22 * c)) for c in ac])
        quer = giros[i] @ alvo(i, puxa)
        if d is None:
            d = quer.copy()
        for _ in range(4):
            vel += ((quer - d) * w * w - vel * 2 * am * w) * dt
            d = (d + vel * dt).normalized()
            passa = d.angle(PRUMO) - 1.05
            if passa > 0:   # pesado: não chega a deitar no ar
                d = Quaternion(d.cross(PRUMO).normalized(), passa) @ d
                vel *= 0.8
        p, L = onde[i], esq.comp["sino"]
        if p.z + d.z * L < RAIO_SINO:   # deita no chão
            dz = max(-0.98, min(0.98, (RAIO_SINO - p.z) / L))
            chato = Vector((d.x, d.y, 0.0)) if Vector((d.x, d.y, 0.0)).length > 0.05 else Vector((0, -1, 0))
            d = chato.normalized() * math.sqrt(1.0 - dz * dz) + Vector((0, 0, dz))
            vel *= 0.3
        r = giros[i].inverted() @ d
        dentro = r.dot(FORA_PEITO)
        if dentro < 0:   # bateu no peito: para ali
            r = (r - FORA_PEITO * dentro).normalized(); d = giros[i] @ r
            vel -= (giros[i] @ FORA_PEITO) * min(0.0, vel.dot(giros[i] @ FORA_PEITO)) * 1.3
        fim[i] = r.copy()
    if laco:
        fim[n - 1] = fim[0]
    rep = esq.rep["sino"].to_quaternion()
    for i, po in enumerate(poses):
        po["sino"][0] = (rep.inverted() @ EIXO_SINO.rotation_difference(fim[i]) @ rep).normalized()


# quanto de cauda (escama, espinho) há embaixo da ponta de cada osso dela
FUNDO_CAUDA = dict(zip("abcdefgh", (0.039, 0.030, 0.025, 0.020, 0.0255, 0.030, 0.034, 0.024)))


def rente(esq, poses, folga=0.013, macio=0.006, cai=None):
    """A cauda não entra no chão: o pedaço que passaria dele deita e escorre por cima, e o resto continua apontando para onde ia.
    cai(quadro, i): quanto (0 a 1) o pedaço i já desabou, em S, para trás do corpo."""
    for q, po in enumerate(poses):
        M0 = esq.fk(po)
        rumo = {c: (esq.ponta(M0, "cauda_" + c) - M0["cauda_" + c].translation).normalized() for c in FUNDO_CAUDA}
        if cai:
            tras = M0["quadril"].translation - M0["peito"].translation
            tras = Vector((tras.x, tras.y, 0.0)).normalized()
            for i, c in enumerate(FUNDO_CAUDA):
                s_ = Quaternion(Z, 0.55 * math.sin(0.85 * i - 0.6)) @ tras
                rumo[c] = rumo[c].lerp((s_ + Vector((0, 0, -0.6))).normalized(), cai(q, i)).normalized()
        M = dict(M0)
        for c, fundo in FUNDO_CAUDA.items():
            n = "cauda_" + c
            M[n] = esq.matriz(po, n, M)
            p, L, d = M[n].translation, esq.comp[n], rumo[c]
            z, piso = p.z + L * d.z, fundo + folga
            z = piso + macio * math.log1p(math.exp(min(60.0, (z - piso) / macio)))
            if (z - p.z) / L - d.z < 1e-3:   # longe do chão: aponta para onde ia, mesmo a pino
                esq.gira_mundo(po, M, n, (esq.ponta(M, n) - p).normalized().rotation_difference(d))
                M[n] = esq.matriz(po, n, M)
                continue
            dz = max(-0.98, min(0.98, (z - p.z) / L))
            chato = Vector((d.x, d.y, 0.0))
            quer = chato.normalized() * math.sqrt(1.0 - dz * dz) + Vector((0, 0, dz)) if chato.length > 1e-5 else d
            esq.gira_mundo(po, M, n, (esq.ponta(M, n) - p).normalized().rotation_difference(quer))
            M[n] = esq.matriz(po, n, M)


# o peito onde ele encosta: a direção que sai da pele, a prumo com o sino do arquivo
FORA_PEITO = (Vector((0, -1, 0)) - EIXO_SINO * Vector((0, -1, 0)).dot(EIXO_SINO)).normalized()


# ---------------------------------------------------------------- os golpes

def _par(canal, pts):
    return {canal % "d": pts, canal % "e": pts}


def _solucos(P, f, sg=1):
    """Lágrimas: dois soluços com o rosto nas mãos, e na cabeça jogada para trás um tremor fino."""
    k = pulso(f, 16, 5) + 0.8 * pulso(f, 24, 5)
    P.gira("coluna", X, 0.07 * k)
    P.gira("pescoco_b", X, 0.08 * k)
    P.gira("cabeca", X, 0.07 * k)
    for l, s_ in LADOS:
        P.gira(f"ombro_asa_{l}", Y, -s_ * 0.13 * k)
    t = tr(f, [(38, 0), (42, 1), (58, 0.6), (66, 0)])
    P.gira("cabeca", Y, 0.03 * t * math.sin(f * 1.9))
    P.gira("queixo", X, 0.05 * t * math.sin(f * 2.6))


def _jorra(P, f, sg=1):
    """Sopro: o corpo inteiro treme enquanto o jato sai, como quem segura uma mangueira."""
    t = tr(f, [(14, 0), (36, 0.5, 'l'), (43, 0), (45, 1, 'l'), (66, 0.8), (72, 0)])
    P.gira("coluna", X, 0.015 * t * math.sin(f * 2.3))
    P.gira("peito", Z, 0.02 * t * math.sin(f * 1.7 + 1.0))
    P.gira("pescoco_b", X, 0.02 * t * math.sin(f * 2.9))
    P.gira("queixo", X, 0.03 * t * math.sin(f * 3.7))


def _cresce(P, f, sg=1):
    """Onda Muda: um tremor que cresce com os braços e as asas e morre de uma vez no corte."""
    t = tr(f, [(20, 0), (60, 1, 'l'), (63, 0)])
    for l, s_ in LADOS:
        P.gira(f"braco_{l}_a", X, 0.025 * t * math.sin(f * 2.6 + s_))
        P.gira(f"dedos_{l}", X, 0.09 * t * math.sin(f * 3.4 + 2 * s_))
        P.gira(f"asa_{l}_b", Y, 0.02 * t * math.sin(f * 2.1 + s_))
    P.gira("cabeca", Y, 0.02 * t * math.sin(f * 2.2))


SILENCIO = {
    # Garras: recua como quem vai embora, a asa sai da frente, a garra sobe aberta atrás dos chifres e rasga o ar na diagonal, até o quadril do outro lado.
    "garras": Vulto(56, 28, {
        "quadril.y": [(0, 0), (14, 0.04), (22, 0.047), (28, -0.095, 'b'), (40, -0.088), (56, 0)],
        "quadril.x": [(0, 0), (22, 0.027), (28, -0.013, 'b'), (40, -0.02), (56, 0)],
        "quadril.z": [(0, 0), (14, 0.013), (22, 0.034), (28, -0.02, 'b'), (33, -0.034, 'f'), (42, -0.02), (56, 0)],
        "quadril.giro": [(0, 0), (14, 0.34), (22, 0.42), (28, -0.28, 'b'), (33, -0.46, 'f'), (42, -0.4), (56, 0)],
        "quadril.frente": [(0, 0), (16, -0.1), (22, -0.12), (28, 0.3, 'b'), (42, 0.26), (56, 0)],
        "quadril.lado": [(0, 0), (14, 0.08), (22, 0.11), (28, -0.1, 'b'), (33, -0.15, 'f'), (42, -0.13), (56, 0)],
        "coluna.giro": [(0, 0), (15, 0.24), (23, 0.3), (28, -0.2, 'b'), (33, -0.32, 'f'), (42, -0.28), (55, 0)],
        "coluna.frente": [(0, 0), (16, -0.14), (23, -0.18), (28, 0.24, 'b'), (33, 0.3, 'f'), (42, 0.26), (55, 0)],
        "coluna.lado": [(0, 0), (16, 0.1), (23, 0.13), (28, -0.12, 'b'), (42, -0.13), (55, 0)],
        "peito.giro": [(0, 0), (16, 0.18), (24, 0.22), (28, -0.16, 'b'), (33, -0.26, 'f'), (42, -0.22), (55, 0)],
        "peito.frente": [(0, 0), (18, -0.1), (24, -0.12), (28, 0.14, 'b'), (42, 0.12), (55, 0)],
        "pescoco.frente": [(0, 0), (20, -0.18), (28, 0.2, 'b'), (42, 0.14), (56, 0)],
        "cabeca.frente": [(0, 0), (20, 0.12), (28, 0.05, 'b'), (42, 0.05), (56, 0)],
        "boca.abre": [(0, 0), (20, 0.08), (28, 0.5, 'b'), (36, 0.42), (48, 0)],
        "braco_d.frente": [(0, 0), (10, -0.35), (18, 0.0), (24, 0.25), (28, 1.25, 'b'), (33, 1.0, 'f'), (42, 0.85), (56, 0)],
        "braco_d.abre": [(0, 0), (10, 0.9), (18, 2.0), (24, 2.45), (28, 0.1, 'b'), (33, -0.3, 'f'), (42, -0.25), (56, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.1), (22, -0.1), (25, -0.2), (28, -0.5, 'b'), (34, -0.25), (56, 0)],
        "braco_d.pulso": [(0, 0), (18, -0.45), (25, -0.6), (29, 0.35, 'b'), (42, 0.3), (56, 0)],
        "dedos_d.fecha": [(0, 0), (12, -0.35), (24, -0.55), (28, -0.3, 'b'), (34, 0.5), (42, 0.45), (56, 0)],
        "braco_e.frente": [(0, 0), (16, 0.55), (24, 0.65), (30, -0.7, 'b'), (42, -0.6), (56, 0)],
        "braco_e.abre": [(0, 0), (16, 0.05), (24, 0.0), (30, 0.35, 'b'), (42, 0.3), (56, 0)],
        "braco_e.cotovelo": [(0, 0), (16, 0.45), (24, 0.5), (30, 0.1, 'b'), (56, 0)],
        "dedos_e.fecha": [(0, 0), (22, 0.4), (30, -0.4, 'b'), (42, -0.3), (56, 0)],
        "asa_d.manto": [(0, 0), (8, -0.25), (18, -0.62), (24, -0.7), (30, -0.62, 'b'), (42, -0.4), (56, 0)],
        "asa_d.bate": [(0, 0), (18, 0.1), (24, 0.12), (30, 0.3, 'b'), (42, 0.18), (56, 0)],
        "asa_d.frente": [(0, 0), (18, -0.15), (24, -0.15), (30, -0.8, 'b'), (34, -0.95, 'f'), (42, -0.8), (56, 0)],
        "asa_e.manto": [(0, 0), (20, 0.0), (31, -0.3, 'b'), (42, -0.2), (56, 0)],
        "asa_e.frente": [(0, 0), (18, -0.5), (24, -0.55), (30, 0.4, 'b'), (42, 0.35), (56, 0)],
        "perna_d.coxa": [(0, 0), (20, 0.25), (28, -0.35, 'b'), (34, -0.5, 'f'), (56, 0)],
        "perna_e.coxa": [(0, 0), (20, 0.4), (28, -0.4, 'b'), (34, -0.55, 'f'), (56, 0)],
        "cauda.lado": [(0, 0), (20, 0.7), (32, -1.0, 'b'), (42, -0.7), (56, 0)],
        "cauda.sobe": [(0, 0), (22, -0.2), (32, 0.7, 'b'), (42, 0.5), (56, 0)],
    }, None, {"d": ([(22, (0.25, 0.0, 0.58)), (25, (0.2, -0.16, 0.56), 'l'), (27, (0.09, -0.29, 0.42), 'l'), (28, (-0.01, -0.35, 0.32), 'l'), (30, (-0.14, -0.33, 0.2), 'l'),
                     (33, (-0.22, -0.22, 0.14), 'f'), (56, (-0.22, -0.2, 0.14))], [(23, 0), (26, 1), (34, 1), (44, 0)])},
        anda=V_SIL, lados=True),

    # Manto: fecha-se nas próprias asas como um botão de flor, torce para um lado e as abre rodando a volta inteira, rentes ao chão.
    "manto": Vulto(82, 36, {
        "quadril.z": [(0, 0), (20, -0.034), (27, -0.04), (36, 0.03, 'b'), (52, 0.02), (82, 0)],
        "quadril.giro": [(0, 0), (20, 0.75), (27, 0.85), (31, 0.15), (36, -2.2, 'l'), (42, -4.7, 'l'), (56, -TAU, 'f'), (82, -TAU)],
        "quadril.lado": [(27, 0), (34, 0.1), (44, -0.06), (56, 0)],
        "coluna.frente": [(0, 0), (20, 0.3), (27, 0.36), (35, -0.14, 'b'), (52, -0.08), (81, 0)],
        "peito.frente": [(0, 0), (20, 0.18), (27, 0.22), (35, -0.12, 'b'), (52, -0.08), (81, 0)],
        "pescoco.frente": [(0, 0), (20, 0.35), (27, 0.42), (36, -0.3, 'b'), (52, -0.18), (82, 0)],
        "cabeca.frente": [(0, 0), (20, 0.3), (27, 0.36), (36, 0.0, 'b'), (82, 0)],
        "boca.abre": [(0, 0), (30, 0), (36, 0.5, 'b'), (50, 0.3), (62, 0)],
        "coluna.giro": [(0, 0), (20, 0.25), (28, 0.34), (36, -0.3), (50, -0.16), (70, 0)],
        **_par("braco_%s.frente", [(0, 0), (12, 0.45), (20, 0.6), (27, 0.65), (34, -0.1, 'b'), (52, -0.15), (82, 0)]),
        **_par("braco_%s.abre", [(0, 0), (20, -0.35), (27, -0.4), (35, 1.3, 'b'), (46, 1.15), (58, 0.6), (82, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (20, 0.9), (27, 1.0), (35, -0.5, 'b'), (50, -0.4), (82, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (20, 0.5), (27, 0.6), (35, -0.5, 'b'), (52, -0.3), (82, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (20, 0.6), (27, 0.7), (35, -0.1, 'b'), (82, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (20, 0.8), (27, 0.9), (35, -0.1, 'b'), (56, 0.0), (82, 0)]),
        **_par("perna_%s.jarrete", [(0, 0), (20, 0.5), (27, 0.6), (35, 0, 'b'), (82, 0)]),
        "asa.manto": [(0, 0), (27, 0), (31, -0.2), (36, -1.0, 'b'), (50, -0.95), (74, 0)],
        "asa.frente": [(0, 0), (18, 0.85), (27, 1.0), (34, 0.0, 'b'), (40, -0.12), (56, 0), (82, 0)],
        "asa.bate": [(0, 0), (20, -0.06), (27, -0.08), (36, -0.5, 'b'), (48, -0.42), (66, 0), (82, 0)],
        "asa.estufa": [(30, 0), (38, 0.35, 'b'), (50, 0.2), (64, 0)],
        "cauda.lado": [(0, 0), (20, 1.4), (27, 1.6), (38, -1.7, 'b'), (52, -0.9), (72, 0)],
        "cauda.sobe": [(0, 0), (20, 0.3), (38, 1.1, 'b'), (52, 0.7), (76, 0)],
    }, olha=0.0),

    # Mãos: mergulha os braços na própria sombra e puxa três vezes; a cada puxão uma mão enorme fecha debaixo de alguém. As asas, erguidas por cima, dão cada tranco.
    "maos": Vulto(104, 36, {
        "quadril.y": [(0, 0), (14, 0.034), (24, 0.03, 'b'), (72, 0.03), (88, 0.02), (104, 0)],
        "quadril.z": [(0, 0), (13, 0.034), (24, -0.135, 'b'), (33, -0.146), (36, -0.125, 'b'), (46, -0.146), (51, -0.125, 'b'), (61, -0.15), (66, -0.095, 'b'), (76, -0.09), (90, 0.013), (104, 0)],
        "quadril.lado": [(24, 0), (33, 0.04), (36, -0.1, 'b'), (46, -0.06), (51, 0.1, 'b'), (61, 0.03), (66, 0), (104, 0)],
        "quadril.frente": [(0, 0), (13, -0.12), (24, 0.5, 'b'), (33, 0.56), (36, 0.46, 'b'), (46, 0.56), (51, 0.46, 'b'), (61, 0.6), (66, 0.32, 'b'), (76, 0.32), (90, -0.04), (104, 0)],
        "coluna.frente": [(0, 0), (13, -0.16), (24, 0.36, 'b'), (33, 0.42), (36, 0.32, 'b'), (46, 0.42), (51, 0.32, 'b'), (61, 0.44), (66, 0.22, 'b'), (76, 0.22), (90, -0.05), (103, 0)],
        "coluna.giro": [(24, 0), (33, -0.08), (36, 0.24, 'b'), (46, 0.08), (51, -0.24, 'b'), (61, 0), (104, 0)],
        "peito.frente": [(0, 0), (13, -0.12), (24, 0.24, 'b'), (66, 0.14), (76, 0.14), (103, 0)],
        "pescoco.frente": [(0, 0), (13, -0.2), (25, 0.1), (36, -0.15, 'b'), (46, 0.1), (51, -0.15, 'b'), (61, 0.1), (66, -0.35, 'b'), (76, -0.3), (104, 0)],
        "cabeca.frente": [(0, 0), (24, 0), (36, -0.12, 'b'), (46, 0.0), (51, -0.12, 'b'), (61, 0.0), (66, -0.2, 'b'), (76, -0.15), (104, 0)],
        "boca.abre": [(0, 0), (30, 0.05), (36, 0.32, 'b'), (45, 0.08), (51, 0.32, 'b'), (60, 0.08), (66, 0.6, 'b'), (76, 0.45), (92, 0)],
        **_par("braco_%s.frente", [(0, 0), (13, 0.3), (24, 1.0, 'b'), (76, 0.95), (90, 0.4), (104, 0)]),
        **_par("braco_%s.abre", [(0, 0), (13, 1.3), (24, 0.05, 'b'), (76, 0.1), (90, 0.3), (104, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (13, 0.2), (24, -0.4, 'b'), (76, 0.1), (90, 0.3), (104, 0)]),
        "dedos_d.fecha": [(0, 0), (13, -0.5), (32, -0.45), (36, 0.8, 'b'), (44, -0.4), (62, -0.4), (66, 0.9, 'b'), (80, 0.7), (104, 0)],
        "dedos_e.fecha": [(0, 0), (13, -0.5), (47, -0.45), (51, 0.8, 'b'), (59, -0.4), (62, -0.4), (66, 0.9, 'b'), (80, 0.7), (104, 0)],
        "perna_d.coxa": [(0, 0), (13, -0.1), (24, 0.55), (76, 0.5), (90, -0.1), (104, 0)],
        "perna_e.coxa": [(0, 0), (13, -0.1), (24, 0.4), (76, 0.35), (90, -0.1), (104, 0)],
        **_par("perna_%s.joelho", [(0, 0), (13, 0.1), (24, 1.3), (76, 1.2), (90, 0.2), (104, 0)]),
        **_par("perna_%s.jarrete", [(0, 0), (13, 0.0), (24, 0.5), (76, 0.45), (90, 0.1), (104, 0)]),
        "asa.manto": [(0, 0), (13, -0.4), (25, -0.8), (66, -0.85), (78, -0.7), (102, 0)],
        "asa.bate": [(0, 0), (13, 0.35), (24, 0.1, 'b'), (32, 0.4), (36, 0.05, 'b'), (46, 0.42), (51, 0.05, 'b'), (61, 0.5), (66, -0.1, 'b'), (78, 0.1), (100, 0)],
        "asa.frente": [(0, 0), (24, -0.25), (76, -0.2), (100, 0)],
        "asa.estufa": [(24, 0), (32, -0.15), (36, 0.25, 'b'), (46, -0.15), (51, 0.25, 'b'), (61, -0.15), (66, 0.35, 'b'), (80, 0)],
        "cauda.sobe": [(0, 0), (13, -0.2), (25, 0.75, 'b'), (76, 0.7), (100, 0)],
        "cauda.lado": [(24, 0), (36, 0.4), (51, -0.4), (66, 0.3), (90, 0)],
    }, None,
        {"d": ([(18, (0.2, -0.2, 0.34)), (24, (0.1, -0.25, 0.03), 'b'), (33, (0.095, -0.25, -0.03)), (36, (0.115, -0.22, 0.03), 'b'), (46, (0.1, -0.25, -0.02)), (61, (0.095, -0.25, -0.04)),
                (66, (0.12, -0.21, 0.06), 'b'), (78, (0.125, -0.2, 0.07)), (92, (0.14, -0.17, 0.2)), (104, (0.14, -0.17, 0.2))], [(17, 0), (24, 1, 'b'), (74, 1), (89, 0)]),
         "e": ([(18, (-0.2, -0.2, 0.34)), (24, (-0.1, -0.25, 0.03), 'b'), (33, (-0.095, -0.25, -0.02)), (47, (-0.095, -0.25, -0.04)), (51, (-0.115, -0.22, 0.03), 'b'), (61, (-0.095, -0.25, -0.04)),
                (66, (-0.12, -0.21, 0.06), 'b'), (78, (-0.125, -0.2, 0.07)), (92, (-0.14, -0.17, 0.2)), (104, (-0.14, -0.17, 0.2))], [(17, 0), (24, 1, 'b'), (74, 1), (89, 0)])},
        olha=0.55),

    # Onda Muda: rege. Sobe os braços e as asas como quem puxa a orquestra inteira para cima, de boca aberta e sem som nenhum, e corta: os punhos fecham, a boca fecha e nada mais se mexe.
    "onda_muda": Vulto(114, 66, {
        "quadril.z": [(0, 0), (15, -0.03), (54, 0.088), (61, 0.095), (66, -0.02, 'b'), (69, -0.034, 'f'), (88, -0.03), (114, 0)],
        "quadril.y": [(0, 0), (15, -0.013), (54, 0.02), (66, -0.02, 'b'), (88, -0.02), (114, 0)],
        "quadril.frente": [(0, 0), (15, 0.14), (54, -0.08), (61, -0.1), (66, 0.12, 'b'), (88, 0.12), (113, 0)],
        "coluna.frente": [(0, 0), (15, 0.26), (54, -0.18), (61, -0.22), (66, 0.2, 'b'), (69, 0.24, 'f'), (88, 0.22), (113, 0)],
        "peito.frente": [(0, 0), (15, 0.14), (54, -0.14), (61, -0.17), (66, 0.12, 'b'), (88, 0.12), (113, 0)],
        "pescoco.frente": [(0, 0), (15, 0.3), (54, -0.4), (61, -0.5), (66, 0.25, 'b'), (88, 0.25), (113, 0)],
        "cabeca.frente": [(0, 0), (15, 0.12), (54, -0.25), (61, -0.32), (66, 0.22, 'b'), (88, 0.22), (113, 0)],
        "boca.abre": [(0, 0), (15, 0), (54, 0.5), (62, 0.62), (66, -0.04, 'b'), (90, 0)],
        **_par("braco_%s.frente", [(0, 0), (15, 0.35), (34, 0.4), (54, 0.1), (61, 0.05), (66, 0.75, 'b'), (88, 0.75), (114, 0)]),
        **_par("braco_%s.abre", [(0, 0), (15, -0.2), (34, 0.8), (54, 1.75), (61, 1.95), (66, -0.25, 'b'), (88, -0.25), (114, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (15, 0.1), (34, -0.1), (54, -0.5), (61, -0.5), (66, 0.7, 'b'), (88, 0.7), (114, 0)]),
        **_par("braco_%s.pulso", [(0, 0), (15, 0.3), (34, 0.4), (54, -0.3), (61, -0.45), (66, 0.35, 'b'), (88, 0.35), (113, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (15, 0.25), (40, -0.4), (61, -0.55), (66, 0.95, 'b'), (88, 0.95), (112, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (15, 0.2), (54, -0.15), (66, 0.2, 'b'), (114, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (15, 0.25), (54, -0.05), (66, 0.4, 'b'), (88, 0.3), (114, 0)]),
        "asa.manto": [(0, 0), (15, 0.0), (40, -0.7), (54, -0.96), (61, -1.0), (66, -0.5, 'b'), (88, -0.42), (112, 0)],
        "asa.bate": [(0, 0), (15, -0.05), (40, 0.12), (54, 0.36), (61, 0.42), (66, -0.42, 'b'), (72, -0.36, 'f'), (88, -0.3), (112, 0)],
        "asa.frente": [(0, 0), (15, 0.16), (54, -0.15), (61, -0.2), (66, 0.55, 'b'), (88, 0.45), (112, 0)],
        "asa.estufa": [(50, 0), (61, -0.2), (67, 0.4, 'b'), (80, 0.1), (96, 0)],
        "cauda.sobe": [(0, 0), (15, 0.25), (54, -0.4), (61, -0.5), (69, 0.8, 'b'), (88, 0.5), (114, 0)],
    }, extra=_cresce, olha=0.3),

    # Lágrimas: chora com o rosto nas mãos, embrulhado nas asas, e joga a cabeça para trás com tudo aberto; a chuva vem depois.
    "lagrimas": Vulto(86, 40, {
        "quadril.z": [(0, 0), (12, -0.027), (28, -0.037), (40, 0.05, 'b'), (60, 0.04), (86, 0)],
        "quadril.y": [(0, 0), (12, 0.013), (40, 0.0), (86, 0)],
        "quadril.frente": [(0, 0), (12, 0.12), (28, 0.15), (40, -0.12, 'b'), (60, -0.1), (86, 0)],
        "coluna.frente": [(0, 0), (12, 0.24), (28, 0.28), (40, -0.26, 'b'), (60, -0.22), (85, 0)],
        "peito.frente": [(0, 0), (12, 0.14), (28, 0.17), (40, -0.24, 'b'), (60, -0.2), (85, 0)],
        "pescoco.frente": [(0, 0), (12, 0.4), (28, 0.5), (40, -0.65, 'b'), (60, -0.55), (85, 0)],
        "cabeca.frente": [(0, 0), (12, 0.35), (28, 0.42), (40, -0.5, 'b'), (60, -0.42), (85, 0)],
        "boca.abre": [(0, 0), (12, 0.08), (28, 0.12), (40, 0.68, 'b'), (58, 0.55), (74, 0)],
        **_par("braco_%s.frente", [(0, 0), (12, 0.8), (28, 0.85), (40, -0.35, 'b'), (60, -0.3), (86, 0)]),
        **_par("braco_%s.abre", [(0, 0), (12, -0.2), (28, -0.25), (40, 0.85, 'b'), (60, 0.7), (86, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (12, 1.2), (28, 1.3), (40, -0.4, 'b'), (60, -0.3), (86, 0)]),
        **_par("braco_%s.pulso", [(0, 0), (12, 0.2), (28, 0.25), (40, -0.4, 'b'), (60, -0.3), (86, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (12, 0.2), (28, 0.3), (40, -0.5, 'b'), (60, -0.35), (86, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (12, 0.35), (28, 0.4), (40, -0.3, 'b'), (60, -0.25), (86, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (12, 0.4), (28, 0.5), (40, 0.0, 'b'), (86, 0)]),
        "asa.manto": [(0, 0), (28, 0), (40, -0.85, 'b'), (60, -0.75), (84, 0)],
        "asa.frente": [(0, 0), (12, 0.8), (28, 0.95), (40, -0.3, 'b'), (60, -0.2), (86, 0)],
        "asa.bate": [(0, 0), (28, -0.05), (40, 0.22, 'b'), (60, 0.12), (84, 0)],
        "asa.estufa": [(28, 0), (42, 0.3, 'b'), (60, 0.1), (80, 0)],
        "cauda.sobe": [(0, 0), (12, 0.4), (28, 0.5), (41, -0.5, 'b'), (60, -0.3), (86, 0)],
    }, None, {"d": ([(0, (0.06, -0.2, 0.44)), (12, (0.05, -0.2, 0.485)), (28, (0.046, -0.2, 0.49)), (34, (0.09, -0.22, 0.46))], [(4, 0), (12, 1), (28, 1), (35, 0)], [(0, (-0.12, 0.05, 1)), (28, (-0.2, 0.12, 1))], "cabeca"),
              "e": ([(0, (-0.06, -0.2, 0.44)), (13, (-0.05, -0.202, 0.48)), (28, (-0.046, -0.202, 0.485)), (34, (-0.09, -0.22, 0.46))], [(5, 0), (13, 1), (28, 1), (35, 0)], [(0, (0.12, 0.05, 1)), (28, (0.2, 0.12, 1))], "cabeca")},
        extra=_solucos, olha=0.2),

    # Sopro: arma o pescoço como uma serpente, com o peito para o céu e as asas abertas, e cospe o corpo inteiro para a frente pela boca.
    "sopro": Vulto(106, 44, {
        "quadril.y": [(0, 0), (16, 0.04), (36, 0.05), (44, -0.067, 'b'), (68, -0.057), (106, 0)],
        "quadril.z": [(0, 0), (16, 0.02), (36, 0.047), (44, 0.0, 'b'), (68, 0.0), (80, -0.02), (106, 0)],
        "quadril.frente": [(0, 0), (16, -0.12), (36, -0.17), (44, 0.3, 'b'), (68, 0.27), (80, 0.24), (106, 0)],
        "coluna.frente": [(0, 0), (16, -0.18), (36, -0.25), (44, 0.24, 'b'), (68, 0.22), (80, 0.28), (105, 0)],
        "peito.frente": [(0, 0), (16, -0.16), (36, -0.25), (44, 0.1, 'b'), (68, 0.09), (80, 0.18), (105, 0)],
        "pescoco.frente": [(0, 0), (16, -0.45), (36, -0.7), (43, -0.2), (46, 0.34, 'b'), (68, 0.3), (80, 0.45), (105, 0)],
        "cabeca.frente": [(0, 0), (16, 0.15), (36, 0.32), (43, -0.2), (46, -0.75, 'b'), (68, -0.7), (80, -0.05), (105, 0)],
        "boca.abre": [(0, 0), (16, 0.12), (36, 0.22), (41, 0.1), (45, 0.72, 'b'), (68, 0.66), (74, 0.3), (92, 0)],
        **_par("braco_%s.frente", [(0, 0), (16, -0.35), (36, -0.55), (44, -1.1, 'b'), (68, -1.0), (80, -0.35), (106, 0)]),
        **_par("braco_%s.abre", [(0, 0), (16, 0.45), (36, 0.7), (44, 0.4, 'b'), (68, 0.4), (80, 0.15), (106, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (16, -0.2), (36, -0.3), (44, -0.45, 'b'), (68, -0.4), (106, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (16, -0.3), (36, -0.45), (44, 0.7, 'b'), (68, 0.6), (106, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (16, 0.15), (36, 0.25), (44, -0.5, 'b'), (68, -0.45), (106, 0)]),
        "asa.manto": [(0, 0), (16, -0.35), (36, -0.85), (44, -0.6, 'b'), (68, -0.55), (100, 0)],
        "asa.bate": [(0, 0), (16, 0.12), (36, 0.34), (44, -0.12, 'b'), (68, -0.08), (100, 0)],
        "asa.frente": [(0, 0), (16, -0.08), (36, 0.1), (44, -0.6, 'b'), (68, -0.52), (100, 0)],
        "asa.estufa": [(16, 0), (36, 0.25), (45, -0.35, 'b'), (68, -0.25), (90, 0)],
        "cauda.sobe": [(0, 0), (36, -0.4), (46, 1.1, 'b'), (68, 0.95), (104, 0)],
        "ar.vento": [(0, 0), (40, 0), (46, 0.7), (68, 0.6), (90, 0)],
    }, extra=_jorra, olha=0.4),

    # Invocar: finca as duas garras no ar à frente do peito e abre a noite como uma cortina, com os braços e com as asas.
    "invocar": Vulto(82, 38, {
        "quadril.y": [(0, 0), (14, -0.027), (22, -0.034), (38, 0.034, 'b'), (56, 0.03), (82, 0)],
        "quadril.z": [(0, 0), (14, -0.02), (22, -0.023), (38, 0.037, 'b'), (56, 0.03), (82, 0)],
        "quadril.frente": [(0, 0), (14, 0.16), (22, 0.19), (38, -0.12, 'b'), (56, -0.1), (81, 0)],
        "coluna.frente": [(0, 0), (14, 0.14), (22, 0.17), (38, -0.17, 'b'), (56, -0.14), (81, 0)],
        "peito.frente": [(0, 0), (14, 0.04), (22, 0.06), (38, -0.2, 'b'), (56, -0.16), (81, 0)],
        "pescoco.frente": [(0, 0), (14, 0.12), (22, 0.16), (38, 0.1, 'b'), (56, 0.08), (81, 0)],
        "cabeca.frente": [(0, 0), (22, 0.05), (38, -0.2, 'b'), (56, -0.15), (81, 0)],
        "boca.abre": [(0, 0), (22, 0.05), (38, 0.5, 'b'), (54, 0.4), (72, 0)],
        **_par("braco_%s.frente", [(0, 0), (14, 0.9), (22, 0.95), (38, 0.6, 'b'), (56, 0.5), (82, 0)]),
        **_par("braco_%s.abre", [(0, 0), (14, -0.2), (22, -0.25), (38, 1.15, 'b'), (56, 1.0), (82, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (14, 0.2), (22, 0.15), (38, -0.1, 'b'), (56, -0.1), (82, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (12, -0.45), (18, 0.5, 'b'), (38, 0.7), (42, -0.5, 'b'), (56, -0.35), (82, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (22, -0.2), (38, 0.2, 'b'), (56, 0.15), (82, 0)]),
        "asa.manto": [(0, 0), (22, 0), (30, -0.15), (39, -0.75, 'b'), (56, -0.6), (80, 0)],
        "asa.frente": [(0, 0), (14, 0.36), (22, 0.44), (39, 0.1, 'b'), (56, 0.08), (82, 0)],
        "asa.bate": [(0, 0), (22, 0), (39, 0.12, 'b'), (56, 0.06), (82, 0)],
        "asa.estufa": [(24, 0), (40, 0.35, 'b'), (56, 0.1), (76, 0)],
        "cauda.sobe": [(0, 0), (22, 0.3), (40, -0.3, 'b'), (82, 0)],
    }, None, {"d": ([(9, (0.1, -0.24, 0.47)), (14, (0.024, -0.275, 0.45), 'b'), (22, (0.02, -0.28, 0.445)), (30, (0.12, -0.26, 0.46)), (38, (0.215, -0.1, 0.5), 'b'), (56, (0.215, -0.1, 0.48))],
                    [(6, 0), (14, 1), (46, 1), (62, 0)]),
              "e": ([(9, (-0.1, -0.24, 0.47)), (14, (-0.024, -0.275, 0.45), 'b'), (22, (-0.02, -0.28, 0.445)), (30, (-0.12, -0.26, 0.46)), (38, (-0.215, -0.1, 0.5), 'b'), (56, (-0.215, -0.1, 0.48))],
                    [(6, 0), (14, 1), (46, 1), (62, 0)])}, olha=0.4),

    # Troca de ato: desaba embrulhado nas asas até o chão, um instante de nada, e se ergue de dentro delas, maior, com tudo aberto.
    "rugido": Vulto(92, 42, {
        "quadril.z": [(0, 0), (10, 0.013), (24, -0.1, 'b'), (33, -0.105), (42, 0.115, 'b'), (62, 0.095), (92, 0)],
        "quadril.y": [(0, 0), (24, 0.05), (42, 0.0), (92, 0)],
        "quadril.frente": [(0, 0), (24, 0.35, 'b'), (33, 0.4), (42, -0.13, 'b'), (62, -0.1), (91, 0)],
        "coluna.frente": [(0, 0), (24, 0.42, 'b'), (33, 0.46), (42, -0.24, 'b'), (62, -0.2), (91, 0)],
        "peito.frente": [(0, 0), (24, 0.25, 'b'), (33, 0.3), (42, -0.24, 'b'), (62, -0.2), (91, 0)],
        "pescoco.frente": [(0, 0), (24, 0.55, 'b'), (33, 0.6), (43, -0.55, 'b'), (62, -0.45), (91, 0)],
        "cabeca.frente": [(0, 0), (24, 0.35, 'b'), (33, 0.4), (43, -0.4, 'b'), (62, -0.32), (91, 0)],
        "boca.abre": [(0, 0), (34, 0), (43, 0.75, 'b'), (62, 0.62), (78, 0)],
        **_par("braco_%s.frente", [(0, 0), (24, 0.45, 'b'), (33, 0.5), (42, 0.2, 'b'), (62, 0.15), (92, 0)]),
        **_par("braco_%s.abre", [(0, 0), (24, 0.0), (33, -0.05), (42, 1.5, 'b'), (62, 1.3), (76, 0.6), (92, 0)]),
        **_par("braco_%s.cotovelo", [(0, 0), (24, 0.8), (33, 0.9), (42, -0.45, 'b'), (62, -0.35), (92, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (24, 0.4), (33, 0.5), (42, -0.6, 'b'), (62, -0.45), (92, 0)]),
        **_par("perna_%s.coxa", [(0, 0), (24, 0.9, 'b'), (33, 0.95), (42, -0.15, 'b'), (92, 0)]),
        **_par("perna_%s.joelho", [(0, 0), (24, 1.45, 'b'), (33, 1.5), (42, -0.05, 'b'), (92, 0)]),
        **_par("perna_%s.jarrete", [(0, 0), (24, 1.0, 'b'), (33, 1.05), (42, 0.0, 'b'), (92, 0)]),
        "asa.manto": [(0, 0), (33, 0), (42, -1.0, 'b'), (62, -0.95), (88, 0)],
        "asa.frente": [(0, 0), (24, 0.8, 'b'), (33, 0.95), (42, -0.25, 'b'), (62, -0.18), (90, 0)],
        "asa.bate": [(0, 0), (24, 0.55, 'b'), (33, 0.5), (42, 0.42, 'b'), (52, 0.34), (62, 0.36), (88, 0)],
        "asa.estufa": [(33, 0), (43, 0.45, 'b'), (58, 0.12), (76, 0)],
        "cauda.sobe": [(0, 0), (24, 0.9, 'b'), (33, 0.95), (43, -0.55, 'b'), (62, -0.4), (92, 0)],
        "cauda.lado": [(0, 0), (24, 0.7), (33, 0.75), (44, -0.4, 'b'), (92, 0)],
    }, olha=0.1),

    "dano": Vulto(18, 5, {
        "quadril.y": [(0, 0), (5, 0.034, 'f'), (18, 0)],
        "quadril.z": [(0, 0), (6, 0.013), (18, 0)],
        "coluna.frente": [(0, 0), (4, -0.18, 'f'), (18, 0)],
        "pescoco.frente": [(0, 0), (5, -0.4, 'f'), (18, 0)],
        "cabeca.lado": [(0, 0), (5, 0.16), (18, 0)],
        "boca.abre": [(0, 0), (5, 0.42, 'f'), (18, 0)],
        **_par("braco_%s.frente", [(0, 0), (6, 0.35), (18, 0)]),
        **_par("braco_%s.abre", [(0, 0), (6, 0.3), (18, 0)]),
        **_par("dedos_%s.fecha", [(0, 0), (6, -0.45), (18, 0)]),
        "asa.manto": [(0, 0), (7, -0.24), (18, 0)],
        "asa.bate": [(0, 0), (6, 0.12), (18, 0)],
    }, olha=0.0),
}


def _batida(q):
    """Uma batida de asa em 60 quadros: desce aberta e puxa para a frente, dobra o punho e sobe meio fechada. De -1 a 1 ou de 0 a 1:
    bate (alto e baixo), abre (quanto a asa está aberta), frente, estufa (o ar na pele), sobe (o corpo, que vem depois da asa)."""
    q %= 60.0
    return {"bate": tr(q, [(0, 1), (22, -0.9), (27, -1.0, 'f'), (52, 0.94), (60, 1)]),
            "abre": tr(q, [(0, 1), (20, 0.95), (40, 0.42), (55, 0.98), (60, 1)]),
            "frente": tr(q, [(0, -0.55), (24, 1), (42, 0.0), (60, -0.55)]),
            "estufa": tr(q, [(0, 0), (11, -1), (24, -0.15), (38, 0.5), (52, 0), (60, 0)]),
            "sobe": -math.cos(TAU * (q - 6.0) / 60.0)}


def _parado(t):
    """Quatro segundos: rema devagar com as asas para ficar no ar, respira sem ar, procura com o pescoço comprido e, uma vez, a cabeça pende de lado de repente, como quem ouviu alguém."""
    q = t * 120.0
    v = dict(BASE_SIL)
    mais = lambda n, x: v.__setitem__(n, v.get(n, 0.0) + x)
    b = _batida(q)
    mais("quadril.z", 0.012 * b["sobe"])
    mais("quadril.x", 0.008 * onda(t, 1, 0.1))
    mais("quadril.frente", 0.012 * onda(t, 2, 0.3))
    mais("quadril.lado", 0.016 * onda(t, 1, 0.35))
    mais("coluna.frente", 0.018 * onda(t, 2, 0.2))
    mais("coluna.giro", 0.035 * onda(t, 1))
    mais("peito.frente", -0.012 - 0.03 * onda(t, 2, 0.12))
    mais("pescoco.frente", 0.05 * onda(t, 2, 0.05) + 0.03)
    mais("pescoco.giro", 0.24 * onda(t, 1, 0.08))
    mais("cabeca.giro", 0.12 * onda(t, 1, 0.04))
    mais("cabeca.frente", 0.03 * onda(t, 2, 0.0))
    pende = tr(q, [(66, 0), (71, 1, 'f'), (92, 0.92), (108, 0)])
    mais("cabeca.lado", 0.26 * pende)
    mais("pescoco.lado", 0.12 * pende)
    mais("boca.abre", 0.03 + 0.02 * onda(t, 2, 0.3) + tr(q, [(70, 0), (76, 0.2), (90, 0.16), (100, 0)]))
    mais("asa.manto", -0.08 - 0.30 * b["abre"])
    mais("asa.bate", 0.24 * b["bate"])
    mais("asa.frente", 0.10 * b["frente"])
    mais("asa.estufa", 0.16 * b["estufa"])
    mais("cauda.lado", 0.25 * onda(t, 1, 0.3))
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.37
        mais(f"braco_{l}.frente", 0.06 * onda(t, 1, f))
        mais(f"braco_{l}.abre", 0.03 * onda(t, 2, f))
        mais(f"braco_{l}.cotovelo", 0.07 * onda(t, 1, f + 0.1))
        mais(f"braco_{l}.pulso", 0.1 * onda(t, 1, f + 0.2))
        mais(f"dedos_{l}.fecha", 0.2 * onda(t, 2, f + 0.3))
        mais(f"perna_{l}.coxa", 0.03 * onda(t, 2, 0.27 * sg))
        mais(f"perna_{l}.joelho", 0.05 * onda(t, 2, 0.27 * sg - 0.12))
        mais(f"pe_{l}.ponta", 0.08 * onda(t, 2, f))
    return vulto(v, t * 4.0, 0.5)


def _andar(t):
    """Dois segundos: uma batida de asa inteira. O corpo vai deitado no ar, sobe depois da batida e afunda enquanto a asa volta; a cabeça puxa e os braços, as pernas e a cauda vêm atrás."""
    v = dict(BASE_SIL)
    mais = lambda n, x: v.__setitem__(n, v.get(n, 0.0) + x)
    b = _batida(t * 60.0)
    mais("quadril.z", 0.019 * b["sobe"])
    mais("quadril.y", -0.010 * onda(t, 1, 0.8))
    mais("quadril.x", 0.010 * onda(t, 1))
    mais("quadril.frente", 0.32 - 0.05 * onda(t, 1, 0.0))
    mais("quadril.lado", 0.04 * onda(t, 1, 0.25))
    mais("quadril.giro", 0.04 * onda(t, 1, 0.1))
    mais("coluna.frente", 0.10 + 0.04 * onda(t, 1, 0.2))
    mais("coluna.giro", -0.05 * onda(t, 1, 0.05))
    mais("peito.frente", 0.05 - 0.05 * onda(t, 1, 0.05))
    mais("pescoco.frente", 0.12 + 0.05 * onda(t, 1, 0.0))
    mais("cabeca.frente", -0.08 + 0.03 * onda(t, 1, 0.9))
    mais("cabeca.lado", 0.05 * onda(t, 1, 0.4))
    mais("boca.abre", 0.04)
    mais("asa.manto", -0.76 * b["abre"])
    mais("asa.bate", 0.06 + 0.56 * b["bate"])
    mais("asa.frente", 0.02 + 0.20 * b["frente"])
    mais("asa.estufa", 0.32 * b["estufa"])
    mais("ar.vento", -0.65)
    mais("cauda.sobe", 0.36)
    mais("cauda.onda", 0.12)
    mais("cauda.vez", t - 0.42)
    mais("cauda.lado", 0.20 * onda(t, 1, 0.55))
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.5
        mais(f"braco_{l}.frente", -0.4 + 0.12 * onda(t, 1, f))
        mais(f"braco_{l}.abre", 0.1 + 0.04 * onda(t, 2, f))
        mais(f"braco_{l}.cotovelo", 0.05 + 0.1 * onda(t, 1, f - 0.1))
        mais(f"braco_{l}.pulso", -0.25 + 0.15 * onda(t, 1, f - 0.2))
        mais(f"dedos_{l}.fecha", 0.05 + 0.2 * onda(t, 1, f + 0.3))
        mais(f"perna_{l}.coxa", -0.42 + 0.1 * onda(t, 1, f + 0.5))
        mais(f"perna_{l}.joelho", 0.24 + 0.12 * onda(t, 1, f + 0.35))
        mais(f"perna_{l}.jarrete", -0.1)
        mais(f"pe_{l}.ponta", 0.3 + 0.12 * onda(t, 1, f + 0.2))
    return vulto(v, t * 4.0, 0.72)


def _morrer(f):
    """Leva as garras ao rosto, as asas batem duas vezes sem achar o ar, e ele desce: dobra, tomba para a frente e fica estendido debaixo das próprias asas."""
    v = dict(BASE_SIL)
    a = lambda n, *p: v.__setitem__(n, v.get(n, 0.0) + tr(f, p))
    a("quadril.y", (0, 0), (10, 0.034, 'f'), (40, 0.013), (80, -0.02), (104, 0.07))
    a("quadril.z", (0, 0), (12, 0.03, 'f'), (34, 0.01), (46, 0.022), (62, -0.10), (80, -0.18, 'b'), (102, -0.225, 'b'), (120, -0.23))
    a("quadril.frente", (0, 0), (10, -0.2, 'f'), (34, -0.02), (62, 0.25), (80, 0.62, 'b'), (102, 1.32, 'b'), (120, 1.36, 'f'))
    a("quadril.lado", (0, 0), (40, 0.05), (80, 0.12), (102, 0.05))
    a("quadril.giro", (0, 0), (62, 0.0), (102, -0.2), (120, -0.2))
    a("coluna.frente", (0, 0), (10, -0.26, 'f'), (34, 0.18), (62, 0.3), (80, 0.38), (102, 0.12, 'b'), (120, 0.1))
    a("coluna.giro", (0, 0), (60, 0.0), (102, 0.07))
    a("peito.frente", (0, 0), (10, -0.2, 'f'), (34, 0.14), (62, 0.2), (80, 0.24), (102, 0.04, 'b'), (120, 0.0))
    a("pescoco.frente", (0, 0), (10, -0.6, 'f'), (34, 0.4), (62, 0.45), (80, 0.1), (94, -0.5), (104, -0.15, 'b'), (120, -0.12))
    a("pescoco.lado", (0, 0), (62, 0.1), (102, 0.3), (120, 0.32))
    a("cabeca.frente", (0, 0), (10, -0.3, 'f'), (34, 0.3), (62, 0.3), (80, 0.1), (94, -0.7), (104, -1.2, 'b'), (120, -1.18))
    a("cabeca.lado", (0, 0), (62, 0.1), (102, 0.4), (120, 0.45))
    a("boca.abre", (0, 0), (10, 0.7, 'f'), (28, 0.3), (44, 0.12), (62, 0.3), (84, 0.45), (106, 0.2), (120, 0.16))
    a("asa.manto", (0, 0), (10, -0.75, 'f'), (24, -0.3), (34, -0.7), (44, -0.35), (54, -0.72), (66, -0.45), (82, -0.6), (102, -0.88, 'b'), (120, -0.9))
    a("asa.bate", (0, 0), (10, 0.3, 'f'), (24, -0.1), (32, 0.34), (42, -0.28, 'b'), (52, 0.3), (62, -0.2, 'b'), (80, 0.35), (104, -0.45, 'b'), (120, -0.5))
    a("asa_d.bate", (90, 0), (105, -0.15, 'b'))
    a("asa.frente", (0, 0), (10, -0.3, 'f'), (30, 0.15), (62, 0.05), (82, -0.25), (105, 0.25, 'b'), (120, 0.29))   # deitado, "para a frente" é para o chão
    a("cauda.sobe", (0, 0), (10, -0.5, 'f'), (40, 0.1), (70, 0.4), (102, -1.35), (120, -1.4))
    a("cauda.lado", (0, 0), (30, 0.4), (62, -0.3), (102, 0.5), (120, 0.5))
    a("ar.vento", (0, 0), (10, 0.6), (80, 0.3), (106, -1.0), (120, -1.0))
    for l, sg in LADOS:
        d = 0 if sg > 0 else 5  # uma mão cai depois da outra
        # cai de quatro e os braços escorregam: um para a frente, o outro para o lado do corpo
        a(f"braco_{l}.frente", (0, 0), (10, -0.3, 'f'), (30, 0.9), (44 + d, 0.9), (64 + d, 0.1), (82, 0.5), *(((92, 1.4), (103, 2.4, 'b')) if sg > 0 else ((90, 0.35), (103, -0.6, 'b'))))
        a(f"braco_{l}.abre", (0, 0), (10, 0.9, 'f'), (30, -0.15), (44 + d, -0.1), (66 + d, 0.3), (82, 0.35), (103, 0.45 if sg > 0 else 1.1, 'b'))
        a(f"braco_{l}.cotovelo", (0, 0), (10, -0.3, 'f'), (30, 1.3), (44 + d, 1.2), (64 + d, -0.1), (82, -0.2), (103, -0.1 if sg > 0 else 0.45))
        a(f"braco_{l}.pulso", (0, 0), (30, 0.2), (66, -0.2), (82, -0.5), (103, 0.1 if sg > 0 else -0.1))
        a(f"dedos_{l}.fecha", (0, 0), (10, -0.55, 'f'), (30, 0.3), (66, 0.1), (104, -0.3))
        a(f"perna_{l}.coxa", (0, 0), (30, 0.15), (62, 0.6), (80, 0.85), (102, -0.12, 'b'))
        a(f"perna_{l}.joelho", (0, 0), (30, 0.2), (62, 1.0), (80, 1.3), (102, -0.42 if sg > 0 else -0.3, 'b'))
        a(f"perna_{l}.jarrete", (0, 0), (62, 0.4), (80, 0.7), (102, 0.15, 'b'))
        a(f"perna_{l}.abre", (0, 0), (62, 0.1), (102, 0.3 if sg > 0 else 0.16))
        a(f"pe_{l}.ponta", (0, 0), (80, 0.3), (102, 0.7))
    return vulto(v, f / 30.0, 0.0)


ROSTO_SIL = {"d": ([(0, (0.06, -0.2, 0.44)), (30, (0.05, -0.2, 0.485)), (46, (0.05, -0.2, 0.48))], [(16, 0), (30, 1), (44, 1), (58, 0)], [(0, (-0.15, 0.08, 1))], "cabeca"),
             "e": ([(0, (-0.06, -0.2, 0.44)), (31, (-0.05, -0.202, 0.48)), (50, (-0.05, -0.202, 0.475))], [(17, 0), (31, 1), (48, 1), (63, 0)], [(0, (0.15, 0.08, 1))], "cabeca")}


def anim_silencio(arm):
    esq = Esqueleto(arm)

    def soltar(poses, laco, folga=0.013):
        badalar(esq, poses, laco)
        rente(esq, poses, folga)
    esq.soltar = soltar
    so = [n for n in os.environ.get("SO", "").split(",") if n]       # SO=garras,parado: só estes clipes, para conferir depressa
    if not so or "parado" in so:
        amostrar_fluido(arm, "parado", 120, _parado, True, molas=PANO, esq=esq)
    if not so or "andar" in so:
        amostrar_fluido(arm, "andar", 60, _andar, True, molas=PANO_VOO, esq=esq)
    if not so or "morrer" in so:
        rosto = Vulto(120, 0, {}, None, ROSTO_SIL)

        def morto(poses, laco):   # o corpo descansa no chão; a cauda e o sino deitam ao lado dele
            assentar(arm, esq, poses, fora=("cauda", "sino", "vela", "punho", "asa", "dedo1", "dedo2", "dedo3", "dedo4"))
            badalar(esq, poses, laco)
            rente(esq, poses, 0.0, cai=lambda f, i: tr(f, [(84 + 1.5 * i, 0), (101 + 1.5 * i, 1, 'b')]))
        esq.soltar = morto
        amostrar_fluido(arm, "morrer", 120, lambda t: _morrer(t * 120.0), False, molas=PANO, esq=esq, cai=False, antes=lambda po, t: prender_maos(esq, rosto, po, t * 120.0))
        esq.soltar = soltar
    gravar_golpes(arm, esq, None, BASE_SIL, {n: g for n, g in SILENCIO.items() if not so or n in so}, PANO)
    if not so or "atacar" in so:
        g = SILENCIO["garras"]
        gravar_golpes(arm, esq, None, BASE_SIL, {"atacar": Vulto(g.quadros, g.bate, g.trilhas, None, g.maos, g.anda, olha=g.olha)}, PANO)


CRIATURAS["col_silencio"].update(anim=anim_silencio, fotos={"parado": [0.25], "andar": [0.25], "garras_d": [0.4, 0.5], "morrer": [1.0]})
