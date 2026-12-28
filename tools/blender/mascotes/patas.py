# Mascotes de muitas patas: Carapacinho (caranguejo de gelo com um castelo nas costas) e Tecelãozinho (aranha de osso).
#
# Os dois são de placa dura e osso: cada segmento de pata é uma peça rígida e só a junta dobra. As juntas saem da própria
# malha: a pata é cortada nos vincos (pesos_regioes.py) e o osso gira no centro do anel do corte, então a peça de baixo roda
# dentro da de cima em vez de abrir um buraco. Os pés ficam presos no chão pela camada de anim_fluida.py.


# ---------------------------------------------------------------- peças e juntas tiradas da malha
def _arvore(m):
    return BVHTree.FromPolygons([v.co for v in m.data.vertices], [tuple(p.vertices) for p in m.data.polygons])


def anel_sementes(arv, centro, eixo, n=8, raio=0.07):
    """Pontos da superfície em volta de `centro`, vistos de dentro do membro: a semente pega a volta inteira da peça."""
    e = Vector(eixo).normalized()
    u = e.orthogonal().normalized()
    w = e.cross(u)
    out = []
    for k in range(n):
        d = u * math.cos(TAU * k / n) + w * math.sin(TAU * k / n)
        hit = arv.ray_cast(Vector(centro), d, raio)
        if hit[0] is not None:
            out.append(tuple(hit[0]))
    return out


def sementes_membro(arv, nome, pts, letras, fracoes=(0.35, 0.5, 0.65), raio=0.07):
    """Um anel de sementes em cada trecho de pts (do corpo para a ponta); a peça tem o nome do osso."""
    r = {}
    pts = [Vector(p) for p in pts]
    for a, b, l in zip(pts, pts[1:], letras):
        r[f"{nome}_{l}"] = [s_ for f in fracoes for s_ in anel_sementes(arv, a.lerp(b, f), b - a, raio=raio)]
    return r


def longe_dos_membros(m, trechos, tronco):
    """Centro das faces do tronco (tronco(ponto)) longe de todos os trechos (a, b, raio) de membro: sementes dele. Só com a
    distância, a ponta de um espinho do joelho também virava tronco."""
    seg = [(Vector(a), Vector(b) - Vector(a), r) for a, b, r in trechos]

    def fora(c):
        for a, d, r in seg:
            k = max(0.0, min(1.0, (c - a).dot(d) / d.length_squared))
            if (a + d * k - c).length < r:
                return False
        return True
    return [tuple(p.center) for p in m.data.polygons if tronco(p.center) and fora(p.center)]


def aneis_de_corte(m, dono):
    """{(peça, peça): centro do anel onde elas se encostam}."""
    de, pts = _soldados(m)
    lados = {}
    for k, p in enumerate(m.data.polygons):
        vs = [de[i] for i in p.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            lados.setdefault((min(a, b), max(a, b)), []).append(k)
    soma = {}
    for (a, b), fs in lados.items():
        nomes = sorted({dono[f] for f in fs})
        if len(nomes) == 2:
            c = (pts[a] - pts[b]).length
            s_ = soma.setdefault(tuple(nomes), [Vector(), 0.0])
            s_[0] += (pts[a] + pts[b]) * 0.5 * c
            s_[1] += c
    return {k: v / c for k, (v, c) in soma.items() if c > 0}


def sementes_toco(arv, pts, raio):
    """O toco entre o corpo e a primeira junta (coxa da pata, ombro da pinça): um anel no meio de cada trecho."""
    pts = [Vector(p) for p in pts]
    return [s_ for a, b in zip(pts, pts[1:]) for f in (0.4, 0.7) for s_ in anel_sementes(arv, a.lerp(b, f), b - a, raio=raio)]


def osso_toco(aneis, nome, pts, tronco, junta, pai):
    """O toco gira no encaixe do corpo e divide a volta com a junta seguinte: nenhuma das duas emendas repuxa sozinha."""
    return {"nome": nome, "cabeca": aneis.get(tuple(sorted((nome, tronco))), Vector(pts[0])), "cauda": junta, "pai": pai}


def regra_haste(osso, pai, a, b, de, ate):
    """Segue o pai na raiz e o osso daí em diante: o encaixe do toco e a haste do olho cedem aos poucos, sem degrau."""
    a, d = Vector(a), Vector(b) - Vector(a)

    def peso(p):
        k = degrau((p - a).dot(d) / d.length_squared, de, ate)
        return {osso: k + 1e-3, pai: 1.0 - k}
    return peso


def pivos_membro(aneis, nome, pts, letras, tronco):
    """As juntas do membro no centro dos anéis de corte (a ponta fica onde está)."""
    out, ant = [], tronco
    for p, l in zip(pts, letras):
        n = f"{nome}_{l}"
        out.append(aneis.get(tuple(sorted((ant, n))), Vector(p)))
        ant = n
    return out + [Vector(pts[-1])]


def ponta_de(m, perto, raio=0.05):
    """O ponto mais baixo da garra: é ele que encosta no chão e não pode patinar."""
    p = Vector(perto)
    return min((v.co for v in m.data.vertices if (v.co - p).length < raio), key=lambda c: c.z).copy()


# ---------------------------------------------------------------- passada e poses dos bichos de muitas patas
class EsqueletoDuro(Esqueleto):
    """Junta de placa ou de osso é dobradiça: o eixo dela vai junto com o osso de cima (na biblioteca ele fica parado, e a pata
    que vira muito torcia no joelho) e ela para em `limite`, para não dobrar do avesso. Só o quadril gira para todo lado."""
    limite = 0.9

    def alcancar(self, po, M, ossos, alvo, eixos, voltas=40):
        raiz = M[ossos[0]].translation.copy()
        elos = [M[o].translation for o in ossos] + [self.ponta(M, ossos[-1])]
        cheio = sum((b - a).length for a, b in zip(elos, elos[1:]))
        ate = Vector(alvo) - raiz
        if ate.length > 0.985 * cheio:
            alvo = raiz + ate * (0.985 * cheio / ate.length)
        for _ in range(voltas):
            tip = self.ponta(M, ossos[-1])
            erro = Vector(alvo) - tip
            if erro.length < 3e-4:
                break
            if erro.length > 0.08:
                erro *= 0.08 / erro.length
            cols = []
            for i, n in enumerate(ossos):
                leva = (M[ossos[i - 1]].to_quaternion() @ self.rep[ossos[i - 1]].to_quaternion().inverted()) if i else Quaternion()
                for e in eixos[n]:
                    e_ = leva @ Vector(e)
                    cols.append((n, e_, e_.cross(tip - M[n].translation)))
            JJ = Matrix(((8e-4, 0, 0), (0, 8e-4, 0), (0, 0, 8e-4)))
            for _n, _e, c in cols:
                for i in range(3):
                    for j in range(3):
                        JJ[i][j] += c[i] * c[j]
            w = JJ.inverted() @ erro
            for n in ossos:
                q = Quaternion()
                for m_, e, c in cols:
                    if m_ == n:
                        q = Quaternion(e, max(-0.35, min(0.35, c.dot(w)))) @ q
                self.gira_mundo(po, M, n, q)
                if len(eixos[n]) == 1:
                    el = self.rep[n].to_quaternion().inverted() @ Vector(eixos[n][0])
                    ql = po[n][0]
                    ang = 2 * math.atan2(Vector((ql.x, ql.y, ql.z)).dot(el), ql.w)
                    ang = (ang + math.pi) % TAU - math.pi
                    po[n][0] = Quaternion(el, max(-self.limite, min(self.limite, ang)))
            for n in ossos:
                M[n] = self.matriz(po, n, M)


class PernasSoltas(Pernas):
    """Para o gesto: cada quadro sai da pose pedida, e não da perna do quadro anterior, que ia se enrolando aos poucos."""

    def resolver_clipe(self, poses, alvos, laco):
        for po, (desvios, solas) in zip(poses, alvos):
            self.resolver(po, desvios, solas)


def anim_patas(nome, C):
    """Como anim_volta_fluida, com patas de quantidade e juntas livres, centro da passada por pata, corpo próprio e gesto.
    C: andar, correr (quadros, apoio, meio passo, altura do pé); pes {pata: [ossos]}; toco {pata: osso da coxa, se tiver};
    fases {pata: fração}; centro {pata: y}
    corpo(P, t, acao), extras(P, t, prep, vai, acao), gesto (quadros, pose, pés), parado (quadros, pose, pés), frente [patas]."""
    def fn(arm):
        esq = EsqueletoDuro(arm)
        P_, pn = {}, Pernas(esq)
        for pata, ossos in C["pes"].items():
            p = Perna(arm, pata, 0.0)
            P_[pata] = p
            a, *resto = ossos
            toco = [C["toco"][pata]] if pata in C["toco"] else []
            pn.por(pata, toco + ossos, {**{o: (X, Y, Z) for o in toco + [a]}, **{b: (p.eixo_ergue,) for b in resto}})
            pn.pes[pata]["pisa"].z = 0.0  # a malha veio com patas até 0,02 acima do chão: todas encostam
        ps = PernasSoltas(esq)
        ps.pes = pn.pes
        molas = C.get("molas", ())
        centro = {p: Vector((0, C.get("centro", {}).get(p, 0.0), 0)) for p in P_}

        def marcha(m, acao):
            def pose(t):
                P = Pose()
                for n, p in P_.items():
                    ar = m.pe(n, t)[1]
                    p.ergue(P, 0.3 * ar, dobra=0.35 * ar)
                C["corpo"](P, t, acao)
                C["extras"](P, t, 0.0, 0.0, acao)
                return P
            amostrar_fluido(arm, acao, m.quadros, pose, True, pn, lambda t: ({n: m.pe(n, t)[0] + centro[n] for n in P_}, {}), molas, esq)

        def solto(q, pose, pes, sobra=0):
            # sobra: quadros no fim já na pose de chegada, para as molas (pinça, pano, cabeça) assentarem antes do "parado"
            k = (q + sobra) / q

            def fn_(t):
                P = Pose()
                pose(P, min(1.0, t * k), P_)
                return P
            return q + sobra, fn_, (lambda t: ({n: pes(n, min(1.0, t * k)) for n in P_}, {})) if pes else None

        BATE = GOLPE + 0.05

        def atacar(P, t, _):
            prep = curva(t, [(0, 0), (0.36, 1), (0.5, 1.07), (BATE, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (BATE, 1), (0.69, 0.84), (0.78, 0.9), (1, 0)])
            P.gira("corpo", X, -0.2 * prep + 0.14 * vai)
            P.move("raiz", (0, 0.04 * prep - 0.09 * vai, 0.03 * prep - 0.012 * vai))
            C["extras"](P, t, prep, vai, "atacar")

        def pes_ataque(n, t):
            if n not in C["frente"]:
                return Vector()
            return Vector((0, -0.04 * curva(t, [(0, 0), (0.48, 0), (BATE, 1), (0.8, 1), (0.95, 0), (1, 0)]),
                           0.09 * curva(t, [(0, 0), (0.3, 1), (0.5, 1), (BATE, 0), (1, 0)]) + 0.02 * pulso(t, 0.87, 0.07)))

        def dano(P, t, _):
            k = curva(t, [(0, 0), (0.16, 1), (0.45, -0.2), (0.7, 0.06), (1, 0)])
            P.move("raiz", (0, 0.045 * k, -0.025 * abs(k)))
            P.gira("corpo", X, -0.12 * k)
            P.gira("corpo", Y, 0.07 * k)
            C["extras"](P, 0.0, 0.4 * max(0, k), 0.0, "dano")

        def morrer(P, t, pp):  # as patas cedem, abrem para os lados e a barriga assenta no chão
            v = curva(t, [(0, 0), (0.18, -0.03), (0.52, 1.05), (0.64, 0.95), (0.76, 1.0), (1, 1)])
            P.gira("raiz", Y, 0.12 * v)
            for i, p in enumerate(pp.values()):
                p.ergue(P, 0.8 * max(0, v) + 0.05 * onda(t, 6, i / len(pp)) * pulso(t, 0.6, 0.35), dobra=0.1 * v)
            C["extras"](P, t, 0.25 * v, 0.0, "morrer")

        ma, mc = (Marcha(*C[k], C["fases"]) for k in ("andar", "correr"))
        for acao, laco, (q, f, pes) in (("parado", True, solto(*C["parado"])), ("gesto", False, solto(*C["gesto"], sobra=14)),
                                        ("atacar", False, solto(36, atacar, pes_ataque)), ("dano", False, solto(16, dano, None))):
            amostrar_fluido(arm, acao, q, f, laco, ps if acao == "gesto" else pn, pes, molas, esq)
        marcha(ma, "andar")
        marcha(mc, "correr")
        amostrar_fluido(arm, "morrer", 54, solto(54, morrer, None)[1], False, None, None, molas, esq)
        guardar_velocidade(nome, ma, mc)
    return fn


# ================================================================ Carapacinho
# Seis patas de andar, cada uma de um tamanho, e duas pinças: a grande (lado e) é um bloco só de gelo, sem dedo separado; a
# pequena (lado d) tem o dedo solto, que abre e fecha. Da coxa para a ponta: braço da pata, canela, pé e garra. O casco, o
# castelo e a barriga são um bloco só, no osso "corpo"; cada toco (coxa ou ombro) gira no encaixe redondo que tem na barriga.
CARAPACINHO = {
    "pata1_d": [(0.118, -0.098, 0.182), (0.246, -0.153, 0.243), (0.281, -0.183, 0.19), (0.32, -0.218, 0.112), (0.312, -0.231, 0.0)],
    "pata2_d": [(0.185, 0.047, 0.189), (0.335, 0.028, 0.238), (0.401, 0.02, 0.185), (0.462, 0.008, 0.118), (0.467, -0.002, 0.003)],
    "pata3_d": [(0.143, 0.174, 0.184), (0.222, 0.262, 0.28), (0.307, 0.298, 0.203), (0.361, 0.324, 0.135), (0.339, 0.348, 0.009)],
    "pata1_e": [(-0.188, -0.118, 0.194), (-0.305, -0.23, 0.25), (-0.336, -0.272, 0.203), (-0.374, -0.334, 0.12), (-0.366, -0.349, 0.011)],
    "pata2_e": [(-0.206, 0.047, 0.203), (-0.31, 0.032, 0.31), (-0.408, 0.055, 0.225), (-0.462, 0.074, 0.135), (-0.466, 0.104, 0.007)],
    "pata3_e": [(-0.168, 0.13, 0.16), (-0.243, 0.272, 0.235), (-0.25, 0.325, 0.187), (-0.261, 0.388, 0.112), (-0.24, 0.409, 0.0)],
}
PINCAS_CARAPACINHO = {
    "pinca_e": [(-0.135, -0.155, 0.246), (-0.16, -0.225, 0.235), (-0.165, -0.285, 0.2), (0.04, -0.376, 0.01)],
    "pinca_d": [(0.1, -0.155, 0.246), (0.16, -0.185, 0.235), (0.195, -0.25, 0.19), (0.117, -0.363, 0.018)],
}
TOCOS_CARAPACINHO = {  # do encaixe no corpo até a primeira junta
    "pata1_d": ("coxa1_d", [(0.055, -0.086, 0.205), (0.118, -0.098, 0.182)]), "pata1_e": ("coxa1_e", [(-0.105, -0.09, 0.215), (-0.188, -0.118, 0.194)]),
    "pata2_d": ("coxa2_d", [(0.115, 0.032, 0.213), (0.185, 0.047, 0.189)]), "pata2_e": ("coxa2_e", [(-0.135, 0.03, 0.22), (-0.206, 0.047, 0.203)]),
    "pata3_d": ("coxa3_d", [(0.1, 0.118, 0.2), (0.143, 0.174, 0.184)]), "pata3_e": ("coxa3_e", [(-0.13, 0.1, 0.193), (-0.168, 0.13, 0.16)]),
    "pinca_d": ("ombro_d", [(0.045, -0.12, 0.26), (0.1, -0.155, 0.246)]), "pinca_e": ("ombro_e", [(-0.115, -0.105, 0.25), (-0.135, -0.155, 0.246)]),
}
OLHOS_CARAPACINHO = {"e": [(-0.041, -0.176, 0.296), (-0.055, -0.212, 0.337)], "d": [(-0.001, -0.176, 0.294), (0.015, -0.212, 0.337)]}


def pecas_carapacinho(m):
    arv = _arvore(m)
    trechos = [(a, b, 0.05) for pts in CARAPACINHO.values() for a, b in zip(pts, pts[1:])]
    for pts in PINCAS_CARAPACINHO.values():
        trechos += [(pts[0], pts[1], 0.055), (pts[1], pts[2], 0.09), (pts[2], pts[3], 0.13)]
    trechos += [(a, b, 0.022) for a, b in OLHOS_CARAPACINHO.values()]
    trechos += [(pts[0], pts[-1], 0.045) for _, pts in TOCOS_CARAPACINHO.values()]
    s_ = {"corpo": longe_dos_membros(m, trechos, lambda c: abs(c.x) < 0.225 and -0.19 < c.y < 0.28) + [(-0.02, -0.16, 0.24), (-0.06, -0.15, 0.24), (0.02, -0.15, 0.24), (-0.02, -0.17, 0.33), (-0.1, -0.15, 0.32),
                                                   (0.06, -0.15, 0.32), (-0.02, -0.15, 0.29), (-0.075, -0.16, 0.29), (0.035, -0.16, 0.29), (-0.02, -0.19, 0.3)]}
    for n, pts in CARAPACINHO.items():
        s_.update(sementes_membro(arv, n, pts, "abcd"))
    for n, pts in TOCOS_CARAPACINHO.values():
        s_[n] = sementes_toco(arv, pts, 0.045)
    s_["pinca_e_a"] = anel_sementes(arv, (-0.145, -0.19, 0.24), (0.3, 1, -0.2)) + anel_sementes(arv, (-0.15, -0.205, 0.238), (0.3, 1, -0.2))
    s_["pinca_e_b"] = [(-0.17, -0.26, 0.26), (-0.21, -0.27, 0.22), (-0.2, -0.27, 0.17), (-0.14, -0.27, 0.235), (-0.15, -0.24, 0.2), (-0.18, -0.24, 0.26)]
    s_["pinca_e_c"] = [(0.0, -0.38, 0.02), (-0.1, -0.4, 0.1), (-0.17, -0.36, 0.15), (-0.12, -0.3, 0.2), (-0.05, -0.3, 0.15), (-0.03, -0.34, 0.08), (-0.1, -0.29, 0.12),
                       (-0.13, -0.38, 0.2), (-0.17, -0.31, 0.12), (-0.1, -0.28, 0.17), (-0.05, -0.32, 0.18)]
    s_["pinca_d_a"] = anel_sementes(arv, (0.13, -0.17, 0.243), (1, -0.6, -0.3)) + anel_sementes(arv, (0.145, -0.178, 0.24), (1, -0.6, -0.3))
    s_["pinca_d_b"] = [(0.19, -0.21, 0.26), (0.22, -0.22, 0.22), (0.16, -0.22, 0.2), (0.2, -0.24, 0.25), (0.19, -0.2, 0.18)]
    s_["pinca_d_c"] = [(0.12, -0.36, 0.03), (0.17, -0.34, 0.1), (0.21, -0.3, 0.14), (0.2, -0.26, 0.13), (0.19, -0.29, 0.2), (0.16, -0.29, 0.1), (0.15, -0.35, 0.09), (0.17, -0.24, 0.15)]
    s_["pinca_d_d"] = [(0.11, -0.345, 0.11), (0.11, -0.33, 0.14), (0.12, -0.3, 0.165), (0.12, -0.32, 0.13)]
    for l, (a, b) in OLHOS_CARAPACINHO.items():
        a, b = Vector(a), Vector(b)
        s_["olho_" + l] = [b + Vector((0, -0.01, 0.005)), b + Vector((0, 0.01, 0.0))] + anel_sementes(arv, a.lerp(b, 0.5), b - a, raio=0.02)
    return s_


def rig_carapacinho(m):
    aneis = aneis_de_corte(m, separar_regioes(m, pecas_carapacinho(m)))
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, 0.05, 0.2), "cauda": (0, 0.05, 0.4), "pai": "raiz"},
    ]
    for n, pts in CARAPACINHO.items():
        pts = pts[:-1] + [ponta_de(m, pts[-1])]
        toco, t_ = TOCOS_CARAPACINHO[n]
        juntas = pivos_membro(aneis, n, pts, "abcd", toco)
        ossos += [osso_toco(aneis, toco, t_, "corpo", juntas[0], "corpo"), *cadeia(n, juntas, toco)]
    for n, pts in PINCAS_CARAPACINHO.items():
        toco, t_ = TOCOS_CARAPACINHO[n]
        juntas = pivos_membro(aneis, n, pts, "abc", toco)
        ossos += [osso_toco(aneis, toco, t_, "corpo", juntas[0], "corpo"), *cadeia(n, juntas, toco)]
    dedo = aneis.get(("pinca_d_c", "pinca_d_d"), Vector((0.145, -0.265, 0.19)))
    ossos.append({"nome": "pinca_d_d", "cabeca": dedo, "cauda": Vector((0.108, -0.36, 0.09)), "pai": "pinca_d_c"})
    for l, (a, b) in OLHOS_CARAPACINHO.items():
        ossos.append({"nome": "olho_" + l, "cabeca": aneis.get(("corpo", "olho_" + l), Vector(a)), "cauda": Vector(b), "pai": "corpo"})
    return criar_armadura(ossos)


def pesos_carapacinho(m, arm):
    s_ = pecas_carapacinho(m)
    regras = {n: rigido(n) for n in s_}
    for l, (a, b) in OLHOS_CARAPACINHO.items():  # a haste do olho é mole: curva do pé até o meio e leva a bolinha inteira
        regras["olho_" + l] = regra_haste("olho_" + l, "corpo", a, b, -0.1, 0.55)
    for n, pts in TOCOS_CARAPACINHO.values():
        regras[n] = regra_haste(n, "corpo", pts[0], pts[-1], 0.0, 0.5)
    return pesar_pecas(m, arm, s_, regras, alisa=2)


def ombro(P, l, eixo, ang):
    """Ergue ou abre a pinça repartindo a volta entre o ombro e a primeira junta."""
    P.gira(f"ombro_{l}", eixo, 0.45 * ang)
    P.gira(f"pinca_{l}_a", eixo, 0.55 * ang)


def corpo_carapacinho(P, t, acao):
    """O peso do castelo: a cada trio de patas que pisa o corpo afunda, tomba para o lado do trio e volta."""
    k = 1.5 if acao == "correr" else 1.0
    baixo = -0.03 if acao == "correr" else -0.012
    P.move("raiz", (0.012 * k * onda(t, 1, 0.08), 0, baixo + 0.009 * k * onda(t, 2, 0.12) + 0.003 * k * onda(t, 4, 0.3)))
    P.gira("corpo", Y, 0.045 * k * onda(t, 1, 0.0))
    P.gira("corpo", Z, 0.05 * k * onda(t, 1, 0.22))
    P.gira("corpo", X, (0.07 if acao == "correr" else 0.02) + 0.018 * k * onda(t, 2, 0.32))


def extras_carapacinho(P, t, prep, vai, acao):
    n = 2 if acao == "parado" else 1
    k = {"parado": 0.6, "andar": 1.0, "correr": 1.15}.get(acao, 0.4)
    alto = {"parado": 0.12, "andar": 0.3, "correr": 0.4}.get(acao, 0.12)
    for l, sg in LADOS:
        f = 0.0 if sg > 0 else 0.5
        # ergue e abre no preparo; fecha e crava no golpe
        ombro(P, l, X, -alto - 0.07 * k * onda(t, n, f + 0.1) - 0.75 * prep - 0.16 * vai)
        ombro(P, l, Z, sg * (0.05 * k * onda(t, n, f + 0.3) + 0.3 * prep - 0.15 * vai))
        P.gira(f"pinca_{l}_b", X, -0.05 * k * onda(t, n, f + 0.0) - 0.25 * prep)
        P.gira(f"pinca_{l}_c", X, 0.4 * alto + 0.08 * k * onda(t, n, f - 0.12) - 0.2 * prep)
    P.gira("pinca_d_d", Y, 0.12 * k * (0.5 + 0.5 * onda(t, n, 0.4)) + 0.35 * prep - 0.05 * vai)
    if acao in ("andar", "correr"):
        for l, sg in LADOS:
            P.gira("olho_" + l, X, 0.06 * k * onda(t, 2, 0.1 * sg))


def parado_carapacinho(P, t, pp):
    """Respira fundo, ajeita o peso do castelo, a pinça grande sobe e desce devagar e os olhos vigiam cada um para um lado."""
    olha = curva(t, [(0, 0), (0.12, 0), (0.24, 1), (0.42, 1), (0.56, -0.8), (0.72, -0.8), (0.84, 0), (1, 0)])
    P.move("raiz", (0.008 * olha, 0, -0.008 + 0.009 * onda(t, 2)))
    P.gira("corpo", Z, 0.05 * olha)
    P.gira("corpo", Y, 0.025 * olha)
    P.gira("corpo", X, 0.018 * onda(t, 2, 0.2))
    extras_carapacinho(P, t, 0.0, 0.0, "parado")
    abre = curva(t, [(0, 0), (0.25, 0), (0.45, 1), (0.55, 1), (0.7, 0), (1, 0)])
    P.gira("pinca_e_c", Z, -0.16 * abre)
    P.gira("pinca_e_c", X, -0.12 * abre)
    P.gira("pinca_d_d", Y, 0.3 * (pulso(t, 0.3, 0.05) + pulso(t, 0.4, 0.05) + pulso(t, 0.82, 0.08)))
    for l, sg, f in (("d", 1, 0.0), ("e", -1, 0.13)):
        v = curva((t + f) % 1.0, [(0, 0), (0.1, 0), (0.18, 1), (0.36, 1), (0.44, -0.7), (0.62, -0.7), (0.72, 0), (1, 0)])
        P.gira("olho_" + l, Y, 0.35 * v)
        P.gira("olho_" + l, X, 0.15 * onda(t, 2, 0.3 + 0.2 * sg))


def pes_parado_carapacinho(n, t):
    # de vez em quando uma pata se ajeita: levanta pouco e pisa de novo no mesmo lugar
    onde = {"pata1_d": 0.1, "pata2_e": 0.34, "pata3_d": 0.62, "pata1_e": 0.88}.get(n)
    return Vector((0, 0, 0.03 * pulso(t, onde, 0.045))) if onde else Vector()


def gesto_carapacinho(P, t, pp):
    """Ameaça de rei: encolhe, ergue o castelo e as duas pinças, abre tudo e treme de raiva, estala duas vezes e desaba no lugar."""
    encolhe = curva(t, [(0, 0), (0.14, 1), (0.28, 0), (1, 0)])
    sobe = curva(t, [(0, 0), (0.14, 0), (0.32, 1.08), (0.4, 1.0), (0.74, 1.0), (0.86, -0.12), (0.93, 0.03), (1, 0)])
    treme = curva(t, [(0, 0), (0.34, 0), (0.44, 1), (0.66, 1), (0.74, 0), (1, 0)])
    balanca = onda(t, 5) * treme
    parado_carapacinho(P, 0.0, pp)
    P.move("raiz", (0.006 * balanca, 0.02 * sobe, -0.028 * encolhe + 0.05 * sobe))
    P.gira("corpo", X, 0.06 * encolhe - 0.2 * sobe)
    P.gira("corpo", Y, 0.05 * balanca)
    P.gira("corpo", Z, 0.03 * onda(t, 5, 0.25) * treme)
    estala = pulso(t, 0.48, 0.045) + pulso(t, 0.6, 0.045)
    for l, sg in LADOS:
        ombro(P, l, X, -0.22 * encolhe - 0.85 * max(0, sobe) - 0.12 * pulso(t, 0.88, 0.1) + 0.05 * balanca * sg)
        ombro(P, l, Z, sg * (-0.1 * encolhe + 0.6 * sobe - 0.14 * estala))
        P.gira(f"pinca_{l}_b", X, -0.25 * sobe)
        P.gira(f"pinca_{l}_c", X, -0.3 * sobe + 0.2 * estala)
        P.gira(f"olho_{l}", Y, sg * 0.25 * sobe)
    P.gira("pinca_d_d", Y, 0.4 * sobe - 0.4 * estala)


MASCOTES["masc_carapacinho"] = {"rig": rig_carapacinho, "pesos": pesos_carapacinho, "anim": anim_patas("masc_carapacinho", {
    "andar": (32, 0.6, 0.075, 0.05), "correr": (15, 0.36, 0.125, 0.06),
    "pes": {n: [f"{n}_{l}" for l in "abcd"] for n in CARAPACINHO}, "toco": {n: o for n, (o, _) in TOCOS_CARAPACINHO.items()},
    # tripé alternado: três patas no chão enquanto as outras três avançam, com um nada de atraso da frente para trás
    "fases": {"pata1_e": 0.0, "pata2_d": 0.03, "pata3_e": 0.06, "pata1_d": 0.5, "pata2_e": 0.53, "pata3_d": 0.56},
    "centro": {"pata1_e": 0.03, "pata1_d": 0.03, "pata3_e": -0.03, "pata3_d": -0.02},
    "frente": ("pata1_e", "pata1_d"), "corpo": corpo_carapacinho, "extras": extras_carapacinho,
    "parado": (150, parado_carapacinho, pes_parado_carapacinho), "gesto": (76, gesto_carapacinho, None),
    "molas": [Mola(["olho_e", "olho_d"], 3.0, 0.2, 1.3), Mola(["pinca_e_b", "pinca_e_c"], 3.0, 0.55, 0.7), Mola(["pinca_d_b", "pinca_d_c"], 3.6, 0.5, 0.7)],
})}


# ================================================================ Tecelãozinho
# São dez patas (quatro no lado d, seis no lado e), cada uma de um tamanho: as cinco da frente saem do tórax, as cinco de trás
# do casulo. Coxa, canela, pé e garra são ossos duros; a pata4_e veio com um segmento a menos.
TECELAOZINHO = {
    "pata1_d": ("corpo", [(0.09, -0.16, 0.184), (0.155, -0.192, 0.264), (0.233, -0.234, 0.162), (0.27, -0.253, 0.093), (0.278, -0.265, 0.004)]),
    "pata2_d": ("corpo", [(0.107, -0.082, 0.165), (0.235, -0.091, 0.315), (0.344, -0.095, 0.207), (0.392, -0.1, 0.113), (0.407, -0.094, 0.006)]),
    "pata3_d": ("abdome", [(0.212, 0.108, 0.288), (0.258, 0.122, 0.366), (0.396, 0.161, 0.247), (0.463, 0.167, 0.132), (0.488, 0.169, 0.01)]),
    "pata4_d": ("abdome", [(0.18, 0.234, 0.21), (0.243, 0.309, 0.257), (0.283, 0.349, 0.197), (0.318, 0.386, 0.12), (0.352, 0.406, 0.0)]),
    "pata1_e": ("corpo", [(-0.08, -0.215, 0.188), (-0.085, -0.288, 0.265), (-0.094, -0.378, 0.173), (-0.101, -0.428, 0.095), (-0.098, -0.445, 0.011)]),
    "pata2_e": ("corpo", [(-0.112, -0.178, 0.196), (-0.208, -0.222, 0.29), (-0.26, -0.295, 0.198), (-0.296, -0.342, 0.1), (-0.3, -0.361, 0.007)]),
    "pata3_e": ("corpo", [(-0.195, -0.1, 0.245), (-0.24, -0.103, 0.375), (-0.384, -0.18, 0.269), (-0.459, -0.226, 0.143), (-0.49, -0.24, 0.023)]),
    "pata4_e": ("abdome", [(-0.122, -0.007, 0.188), (-0.196, 0.004, 0.268), (-0.311, 0.026, 0.147), (-0.354, 0.039, 0.013)]),
    "pata5_e": ("abdome", [(-0.186, 0.125, 0.286), (-0.236, 0.155, 0.37), (-0.345, 0.217, 0.251), (-0.42, 0.239, 0.134), (-0.452, 0.242, 0.01)]),
    "pata6_e": ("abdome", [(-0.12, 0.26, 0.208), (-0.162, 0.344, 0.258), (-0.193, 0.389, 0.197), (-0.224, 0.424, 0.12), (-0.251, 0.439, 0.001)]),
}
TOCOS_TECELAO = {  # as patas do tórax têm coxa à vista; as outras já saem do pano
    "pata1_d": ("coxa1_d", [(0.045, -0.13, 0.22), (0.09, -0.16, 0.184)]), "pata2_d": ("coxa2_d", [(0.045, -0.08, 0.2), (0.107, -0.082, 0.172)]),
    "pata1_e": ("coxa1_e", [(-0.05, -0.155, 0.225), (-0.08, -0.213, 0.19)]), "pata2_e": ("coxa2_e", [(-0.06, -0.135, 0.225), (-0.112, -0.178, 0.2)]),
    "pata3_e": ("coxa3_e", [(-0.06, -0.1, 0.205), (-0.135, -0.095, 0.188), (-0.195, -0.1, 0.245)]),
}
FUSOS = {1: [(-0.112, 0.06, 0.425), (-0.138, 0.055, 0.545)], 2: [(-0.046, 0.058, 0.46), (-0.068, 0.055, 0.585)], 3: [(0.025, 0.052, 0.46), (0.028, 0.063, 0.615)],
         4: [(0.092, 0.086, 0.45), (0.122, 0.107, 0.585)], 5: [(0.137, 0.143, 0.425), (0.162, 0.165, 0.54)]}
SAIA = {"tras": (0, 1), "d": (1, 0), "frente": (0, -1), "e": (-1, 0)}
MEIO_CASULO = Vector((0.015, 0.13, 0.0))


def letras_pata(pts):
    return "abcd"[:len(pts) - 1]


def pecas_tecelaozinho(m):
    arv = _arvore(m)
    trechos = [(a, b, 0.033) for _, pts in TECELAOZINHO.values() for a, b in zip(pts, pts[1:])]
    trechos += [(a, b, 0.033) for _, pts in TOCOS_TECELAO.values() for a, b in zip(pts, pts[1:])]
    trechos += [(Vector(a).lerp(Vector(b), -0.15), b, 0.04) for a, b in FUSOS.values()]
    # a caveira inteira menos as duas presas é uma peça; o pescoço atrás dela é tronco, senão a coxa ao lado subia por ele
    presas = [((sg * 0.024, -0.262, 0.2), (sg * 0.018, -0.275, 0.14), 0.017) for sg in (1, -1)]
    s_ = {"tronco": longe_dos_membros(m, trechos, lambda c: (abs(c.x) < 0.2 and -0.235 < c.y < 0.33) or (abs(c.x) < 0.06 and -0.243 < c.y < 0.0)),
          "cabeca": longe_dos_membros(m, presas, lambda c: c.y < -0.243 and abs(c.x) < 0.062 and c.z > 0.13)}
    for n, (_, pts) in TECELAOZINHO.items():
        s_.update(sementes_membro(arv, n, pts, letras_pata(pts), raio=0.035))
        if n in TOCOS_TECELAO:
            s_[TOCOS_TECELAO[n][0]] = sementes_toco(arv, TOCOS_TECELAO[n][1], 0.03)
            continue
        q = Vector(pts[0])  # do lado de dentro do quadril já é pano do casulo
        dentro = Vector((0.015, min(q.y, 0.13), 0.24)) - q
        s_["tronco"] += anel_sementes(arv, q + dentro.normalized() * 0.028, dentro, raio=0.035)
    for i, (a, b) in FUSOS.items():
        a, b = Vector(a), Vector(b)
        s_[f"fuso_{i}"] = [p for f in (0.15, 0.35, 0.6) for p in anel_sementes(arv, a.lerp(b, f), b - a, raio=0.035)]
    for l, sg in LADOS:
        s_["quelicera_" + l] = [(sg * 0.022, -0.275, 0.175), (sg * 0.02, -0.28, 0.16), (sg * 0.018, -0.275, 0.145), (sg * 0.024, -0.265, 0.185)]
    return s_


def rig_tecelaozinho(m):
    aneis = aneis_de_corte(m, separar_regioes(m, pecas_tecelaozinho(m)))
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, -0.03, 0.24), "cauda": (0, -0.19, 0.24), "pai": "raiz"},
        {"nome": "abdome", "cabeca": (0, -0.03, 0.25), "cauda": (0.015, 0.3, 0.28), "pai": "corpo"},
        {"nome": "cabeca", "cabeca": (0, -0.2, 0.255), "cauda": (0, -0.285, 0.25), "pai": "corpo"},
        {"nome": "tira", "cabeca": (0.053, -0.165, 0.21), "cauda": (0.055, -0.17, 0.075), "pai": "corpo"},
    ]
    for l, sg in LADOS:
        ossos.append({"nome": "quelicera_" + l, "cabeca": aneis.get(("cabeca", "quelicera_" + l), Vector((sg * 0.024, -0.258, 0.2))), "cauda": (sg * 0.018, -0.275, 0.14), "pai": "cabeca"})
    for i, (a, b) in FUSOS.items():
        ossos.append({"nome": f"fuso_{i}", "cabeca": aneis.get((f"fuso_{i}", "tronco"), Vector(a)), "cauda": b, "pai": "abdome"})
    for n, (dx, dy) in SAIA.items():
        c = MEIO_CASULO + Vector((dx * 0.15, dy * 0.15, 0))
        ossos.append({"nome": "saia_" + n, "cabeca": c + Vector((0, 0, 0.29)), "cauda": c * 1.0 + Vector((-dx * 0.03, -dy * 0.03, 0.05)), "pai": "abdome"})
    for n, (pai, pts) in TECELAOZINHO.items():
        pts = pts[:-1] + [ponta_de(m, pts[-1])]
        toco, t_ = TOCOS_TECELAO.get(n, ("tronco", None))
        juntas = pivos_membro(aneis, n, pts, letras_pata(pts), toco)
        if t_:
            ossos.append(osso_toco(aneis, toco, t_, "tronco", juntas[0], pai))
            pai = toco
        ossos += cadeia(n, juntas, pai)
    return criar_armadura(ossos)


def pano_tecelaozinho(p):
    """Tórax, cintura e casulo. A barra do pano desce para os ossos da saia, menos em volta das patas que saem dela."""
    cab = degrau(-p.y, 0.195, 0.24) * (1.0 - degrau(abs(p.x), 0.05, 0.07))
    tras = degrau(p.y, -0.06, -0.015)
    w = {"cabeca": cab, "abdome": (1 - cab) * tras, "corpo": (1 - cab) * (1 - tras)}
    solto = degrau(0.3 - p.z, 0.0, 0.24) * tras
    for n, (pai, pts) in TECELAOZINHO.items():
        if pai == "abdome":
            solto *= degrau((Vector(pts[0]) - p).length, 0.03, 0.1)
    d = p - MEIO_CASULO
    lados = {n: max(0.0, 0.25 + (d.x * dx + d.y * dy) / 0.17) ** 2 for n, (dx, dy) in SAIA.items()}
    soma = sum(lados.values())
    for n, k in lados.items():
        w["saia_" + n] = w["abdome"] * solto * k / soma
    w["abdome"] *= 1.0 - solto
    fio = degrau(0.205 - p.z, 0.0, 0.08) * max(degrau(p.x, 0.03, 0.045), degrau(0.155 - p.z, 0.0, 0.02) * degrau(p.x, 0.0, 0.015)) * (1.0 - degrau(p.x, 0.075, 0.09)) * degrau(-p.y, 0.12, 0.15) * (1 - cab)
    w = {o: k * (1 - fio) for o, k in w.items()}
    w["tira"] = fio
    return {o: k for o, k in w.items() if k > 1e-4}


def pesos_tecelaozinho(m, arm):
    s_ = pecas_tecelaozinho(m)
    return pesar_pecas(m, arm, s_, {n: pano_tecelaozinho if n == "tronco" else rigido(n) for n in s_}, alisa=1)


def corpo_tecelaozinho(P, t, acao):
    """Aranha não quica: o tórax quase flutua por cima das patas; só o casulo pesa e chega atrasado."""
    k = 1.6 if acao == "correr" else 1.0
    P.move("raiz", (0.005 * k * onda(t, 1, 0.1), 0, (-0.02 if acao == "correr" else -0.004) + 0.0035 * k * onda(t, 2, 0.15)))
    P.gira("corpo", Z, 0.022 * k * onda(t, 1, 0.2))
    P.gira("corpo", Y, 0.014 * k * onda(t, 1, 0.05))
    P.gira("corpo", X, (0.04 if acao == "correr" else 0.0) + 0.008 * k * onda(t, 2, 0.35))


def extras_tecelaozinho(P, t, prep, vai, acao):
    n = 2 if acao == "parado" else 1
    k = {"parado": 1.0, "andar": 1.0, "correr": 1.5}.get(acao, 0.6)
    P.gira("abdome", X, 0.022 * k * onda(t, 2, 0.1) + 0.14 * prep - 0.08 * vai)
    P.gira("abdome", Z, -0.03 * k * onda(t, 1, 0.05))
    P.gira("cabeca", X, 0.03 * k * onda(t, 2, 0.3) - 0.25 * prep + 0.2 * vai)
    P.gira("cabeca", Z, 0.05 * k * onda(t, 1, 0.45) if acao != "parado" else 0.0)
    for l, sg in LADOS:
        P.gira("quelicera_" + l, X, 0.1 * k * onda(t, 2 * n, 0.25 * sg) - 0.5 * prep + 0.3 * vai)
        P.gira("quelicera_" + l, Y, -sg * (0.08 + 0.08 * k * onda(t, 2 * n, 0.25 * sg) + 0.3 * prep))
    for i, (sn, (dx, dy)) in enumerate(SAIA.items()):  # a barra ondula em roda, cada lado depois do vizinho
        P.gira("saia_" + sn, X, 0.05 * k * onda(t, n, 0.25 * i))
        P.gira("saia_" + sn, Y, 0.05 * k * onda(t, n, 0.25 * i + 0.25))
    P.gira("tira", X, 0.12 * k * onda(t, n, 0.3))
    P.gira("tira", Y, 0.06 * k * onda(t, n, 0.6))


def fusos_tremem(P, t, voltas, k, giro=0.0):
    for i, (a, b) in FUSOS.items():
        P.gira(f"fuso_{i}", X, 0.05 * k * onda(t, voltas, 0.23 * i))
        P.gira(f"fuso_{i}", Y, 0.05 * k * onda(t, voltas, 0.23 * i + 0.31))
        P.gira(f"fuso_{i}", (Vector(b) - Vector(a)).normalized(), giro * onda(t, voltas * 0.5, 0.17 * i))


def parado_tecelaozinho(P, t, pp):
    """Respira pelo casulo, entorta a cabeça curiosa de um lado para o outro e mastiga o ar."""
    olha = curva(t, [(0, 0), (0.1, 0), (0.16, 1), (0.34, 1), (0.42, -0.8), (0.6, -0.8), (0.68, 0), (1, 0)])
    torce = curva(t, [(0, 0), (0.2, 0), (0.26, 1), (0.34, 1), (0.42, 0), (0.48, -0.7), (0.58, -0.7), (0.66, 0), (1, 0)])
    P.move("raiz", (0.006 * olha, 0, -0.004 + 0.006 * onda(t, 2)))
    P.gira("corpo", Z, 0.06 * olha)
    P.gira("corpo", X, 0.012 * onda(t, 2, 0.2))
    extras_tecelaozinho(P, t, 0.0, 0.0, "parado")
    P.gira("cabeca", Z, 0.22 * olha)
    P.gira("cabeca", Y, 0.2 * torce)
    fusos_tremem(P, t, 3, 0.25)


def pes_parado_tecelaozinho(n, t):
    # as patas tateiam o chão, uma de cada vez, sem ordem
    onde = {"pata1_e": (0.18, 0.26), "pata4_d": (0.4,), "pata2_d": (0.52,), "pata5_e": (0.66,), "pata1_d": (0.78, 0.85), "pata3_e": (0.93,)}.get(n, ())
    return Vector((0, 0, 0.035 * sum(pulso(t, c, 0.035) for c in onde)))


def tece(t):
    """(patas erguidas 0..1, tecendo 0..1, ângulo da laçada)."""
    return (curva(t, [(0, 0), (0.06, 0), (0.24, 1), (0.8, 1), (0.95, 0), (1, 0)]), curva(t, [(0, 0), (0.2, 0), (0.32, 1), (0.72, 1), (0.82, 0), (1, 0)]),
            TAU * 3 * suave((t - 0.2) / 0.62))


def gesto_tecelaozinho(P, t, pp):
    """Senta no casulo, ergue as duas patas da frente e tece o ar em laçadas cruzadas, com os fusos zunindo nas costas."""
    k, j, a = tece(t)
    parado_tecelaozinho(P, 0.0, pp)
    P.move("raiz", (0.006 * j * math.sin(a), 0.035 * k, 0.012 * k + 0.004 * j * math.sin(2 * a)))
    P.gira("corpo", X, -0.17 * k + 0.015 * j * math.sin(2 * a))
    P.gira("corpo", Z, 0.05 * j * math.sin(a))
    P.gira("abdome", X, 0.09 * k + 0.02 * j * math.sin(2 * a + 0.8))
    P.gira("cabeca", X, 0.22 * k + 0.05 * j * math.sin(2 * a))
    P.gira("cabeca", Y, 0.14 * j * math.sin(a + 0.5))
    P.gira("cabeca", Z, 0.1 * j * math.sin(a))
    for l, sg in LADOS:
        P.gira("quelicera_" + l, Y, -sg * 0.2 * j * (0.5 + 0.5 * math.sin(3 * a)))
    # sobe em arco, com o joelho alto e a garra apontada para o trabalho; a coxa do lado e quase não deita para trás, senão fura o xale
    for n, vira, arco in (("pata1_d", -0.95, (0.55, 0.25, 0.1, -0.1)), ("pata1_e", -0.25, (0.1, 0.65, 0.2, -0.1))):
        for o, g in zip("abcd", arco):
            P.gira(f"{n}_{o}", pp[n].eixo_ergue, g * k)
        P.gira(f"{n}_a", Z, 0.5 * vira * k)
        P.gira(TOCOS_TECELAO[n][0], Z, 0.5 * vira * k)
    fusos_tremem(P, t, 20, 1.3 * j, 0.25 * j)


def pes_gesto_tecelaozinho(n, t):
    k, j, a = tece(t)
    if n not in ("pata1_d", "pata1_e"):
        return Vector()
    sg = 1 if n == "pata1_d" else -1
    pisa = Vector(TECELAOZINHO[n][1][-1])
    alto = Vector((0.13, -0.4, 0.37) if sg > 0 else (-0.14, -0.45, 0.33)) - pisa
    laco = Vector((-sg * 0.065 * math.cos(a), -0.025 * math.sin(2 * a), sg * 0.06 * math.sin(a)))  # uma sobe por dentro enquanto a outra desce
    arco = Vector((sg * 0.05, -0.02, 0.0)) * math.sin(math.pi * k)
    return alto * k + arco + laco * j


MASCOTES["masc_tecelaozinho"] = {"rig": rig_tecelaozinho, "pesos": pesos_tecelaozinho, "anim": anim_patas("masc_tecelaozinho", {
    "andar": (22, 0.62, 0.055, 0.04), "correr": (14, 0.38, 0.11, 0.05),
    "pes": {n: [f"{n}_{l}" for l in letras_pata(pts)] for n, (_, pts) in TECELAOZINHO.items()}, "toco": {n: o for n, (o, _) in TOCOS_TECELAO.items()},
    # onda: de cada lado as patas vizinhas se alternam e o passo corre de trás para a frente
    "fases": {"pata6_e": 0.0, "pata5_e": 0.42, "pata4_e": 0.84, "pata3_e": 0.26, "pata2_e": 0.68, "pata1_e": 0.1,
              "pata4_d": 0.5, "pata3_d": 0.92, "pata2_d": 0.34, "pata1_d": 0.76},
    "frente": ("pata1_e", "pata1_d", "pata2_e"), "corpo": corpo_tecelaozinho, "extras": extras_tecelaozinho,
    "parado": (150, parado_tecelaozinho, pes_parado_tecelaozinho), "gesto": (76, gesto_tecelaozinho, pes_gesto_tecelaozinho),
    "molas": [Mola(["saia_tras", "saia_d", "saia_e", "saia_frente"], 1.9, 0.3, 1.0), Mola(["tira"], 2.0, 0.3, 0.9), Mola(["cabeca"], 4.0, 0.5, 0.6)],
})}
