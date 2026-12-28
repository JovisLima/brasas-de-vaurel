# Silencinho: dragão de sombra que nunca pousa. Paira batendo as asas devagar ("parado"), voa deitado com batidas fortes e
# um trecho de planar ("andar") e, de graça, encolhe e explode num rugido mudo ("gesto").
#
# A malha veio com a asa em pé (de escudo de armas), a cabeça olhando para o lado e a cauda atravessada. O esqueleto nasce
# nessa pose e gravar_repouso deixa tudo de voo: asa deitada, cabeça para a frente e cauda para trás. A pele da asa estava
# colada no flanco em pé: ali ela é cortada, tampada, e a beirada entra por baixo das costelas, deitada como a asa.
#
# Pesos da asa: a pele é uma casca de dois lados. O peso sai de um campo no plano (x, z) da asa, igual para os dois lados,
# puxado reto de um dedo ao outro; no meio de cada gomo há um osso de "vela", que estufa a pele com o ar.
import numpy as np

ASA_DEITA = math.radians(67)  # quanto a asa em pé gira para a frente até ficar paralela às costas

# pontos na pose de origem; a asa e as pernas têm um valor para cada lado (o modelo não é espelhado)
DRG_CAUDA = [(0.015, 0.035, 0.2), (0.03, 0.088, 0.174), (0.06, 0.123, 0.142), (0.105, 0.153, 0.114), (0.177, 0.182, 0.099),
             (0.257, 0.202, 0.09), (0.334, 0.21, 0.077), (0.406, 0.207, 0.061), (0.474, 0.194, 0.0)]
DRG_MEIO = (0.0, -0.05, 0.235)
DRG_PESCOCO = [(0.0, -0.14, 0.295), (0.0, -0.16, 0.33), (0.0, -0.168, 0.36), (0.0, -0.172, 0.392)]
DRG_PERNAS = {
    "perna1_d": [(0.05, -0.143, 0.24), (0.067, -0.153, 0.187), (0.068, -0.178, 0.115), (0.069, -0.19, 0.065)],
    "perna1_e": [(-0.05, -0.14, 0.24), (-0.057, -0.15, 0.197), (-0.036, -0.178, 0.14), (-0.034, -0.175, 0.085)],
    "perna2_d": [(0.04, 0.012, 0.192), (0.066, -0.012, 0.14), (0.085, 0.045, 0.075), (0.102, 0.04, 0.005)],
    "perna2_e": [(-0.03, 0.008, 0.192), (-0.043, -0.014, 0.14), (-0.055, 0.042, 0.09), (-0.071, 0.043, 0.023)],
}
DRG_ASA = {  # y de cada lado: a asa esquerda da malha é um pouco mais para a frente
    "ombro": [((0.055, 0.297), (-0.108, -0.108)), ((0.09, 0.302), (-0.099, -0.106))],
    "a": [((0.09, 0.302), (-0.099, -0.106)), ((0.175, 0.343), (-0.081, -0.091))],
    "b": [((0.175, 0.343), (-0.081, -0.091)), ((0.226, 0.45), (-0.092, -0.102))],
    "mao": [((0.226, 0.45), (-0.092, -0.102)), ((0.238, 0.49), (-0.1, -0.11))],
    "dedo1": [((0.24, 0.463), (-0.096, -0.11)), ((0.355, 0.456), (-0.081, -0.104)), ((0.46, 0.41), (-0.062, -0.097))],
    "dedo2": [((0.24, 0.447), (-0.092, -0.103)), ((0.37, 0.36), (-0.065, -0.083)), ((0.5, 0.22), (-0.036, -0.062))],
    "dedo3": [((0.222, 0.43), (-0.09, -0.099)), ((0.268, 0.305), (-0.061, -0.073)), ((0.302, 0.175), (-0.048, -0.066))],
    "dedo4": [((0.174, 0.335), (-0.08, -0.089)), ((0.165, 0.2), (-0.054, -0.066))],
    "flanco": [((0.074, 0.288), (-0.098, -0.105)), ((0.074, 0.2), (-0.095, -0.1))],
    "vela1": [((0.31, 0.43), (-0.085, -0.1)), ((0.45, 0.33), (-0.05, -0.08))],
    "vela2": [((0.27, 0.37), (-0.075, -0.09)), ((0.36, 0.25), (-0.055, -0.075))],
    "vela3": [((0.21, 0.35), (-0.07, -0.085)), ((0.23, 0.22), (-0.055, -0.068))],
}


def drg_ponto(p, lado):
    (x, z), (yd, ye) = p
    return Vector((x, yd, z)) if lado == "d" else Vector((-x, ye, z))


def rig_dragao(m):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        # o corpo gira em volta do meio das costelas, e não dos pés
        {"nome": "corpo", "cabeca": DRG_MEIO, "cauda": (0.0, -0.05, 0.29), "pai": "raiz"},
        {"nome": "quadril", "cabeca": DRG_MEIO, "cauda": DRG_CAUDA[0], "pai": "corpo"},
        {"nome": "peito", "cabeca": DRG_MEIO, "cauda": DRG_PESCOCO[0], "pai": "corpo"},
        {"nome": "sino", "cabeca": (-0.002, -0.192, 0.283), "cauda": (-0.002, -0.212, 0.252), "pai": "peito"},
    ]
    ossos += cadeia("cauda", DRG_CAUDA, "quadril")
    ossos += cadeia("pescoco", DRG_PESCOCO, "peito")
    ossos.append({"nome": "cabeca", "cabeca": DRG_PESCOCO[-1], "cauda": (0.045, -0.196, 0.41), "pai": "pescoco_c"})
    for n, pts in DRG_PERNAS.items():
        ossos += cadeia(n, pts, "peito" if "1" in n else "quadril")
    for l, _ in LADOS:
        def osso(n, k, pai, i=0, j=1):
            pts = DRG_ASA[k]
            ossos.append({"nome": n, "cabeca": drg_ponto(pts[i], l), "cauda": drg_ponto(pts[j], l), "pai": pai})
        osso(f"ombro_{l}", "ombro", "peito")
        osso(f"flanco_{l}", "flanco", "peito")
        osso(f"asa_{l}_a", "a", f"ombro_{l}")
        osso(f"asa_{l}_b", "b", f"asa_{l}_a")
        osso(f"mao_{l}", "mao", f"asa_{l}_b")
        for k in "123":
            osso(f"dedo{k}_{l}_a", "dedo" + k, f"mao_{l}")
            osso(f"dedo{k}_{l}_b", "dedo" + k, f"dedo{k}_{l}_a", 1, 2)
        osso(f"dedo4_{l}", "dedo4", f"asa_{l}_a")
        for k, pai in (("1", f"dedo2_{l}_a"), ("2", f"dedo3_{l}_a"), ("3", f"asa_{l}_b")):
            osso(f"vela{k}_{l}", "vela" + k, pai)
    return criar_armadura(ossos)


# ---------------------------------------------------------------- pesos
def drg_projeta(p, pts):
    """Lugar de p ao longo da linha pts, em número de ossos (1,5 = meio do segundo osso), e a distância até ela."""
    melhor = (1e9, 0.0)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        ab = b - a
        t = (p - a).dot(ab) / ab.length_squared
        t = max(0.0 if i else -1.0, min(1.0 if i + 2 < len(pts) else 2.0, t))
        d = (a + ab * max(0.0, min(1.0, t)) - p).length
        if d < melhor[0]:
            melhor = (d, i + t)
    return melhor[1], melhor[0]


def drg_corrente(s, nomes):
    """Peso macio ao longo de uma fila de ossos: cada ponto divide entre o osso dele e os dois vizinhos, sem quina."""
    n = len(nomes)
    s = max(0.0, min(n - 1e-6, s))
    i, f = int(s), s - int(s)
    w = {}
    for j, k in ((i - 1, 0.5 * (1 - f) ** 2), (i, 0.5 + f * (1 - f)), (i + 1, 0.5 * f * f)):
        o = nomes[max(0, min(n - 1, j))]
        w[o] = w.get(o, 0.0) + k
    return w


def drg_juntas(s, nomes, juntas):
    """Peso duro ao longo de um membro: um osso só, com a dobra em volta de cada junta: [(lugar, meia largura)]."""
    w, resta = {}, 1.0
    for o, (j, r) in zip(nomes, juntas):
        k = degrau(s, j - r, j + r)
        w[o] = resta * (1 - k)
        resta *= k
    w[nomes[-1]] = resta
    return {o: k for o, k in w.items() if k > 0.0}


class CampoAsa:
    """Pesos da asa num plano (x, z) quadriculado: os ossos mandam em volta deles e o resto sai esticado reto entre eles."""
    H = 0.005

    def __init__(self, tris, l):
        self.l = l
        self.x0, self.z0, nx, nz = 0.03, 0.14, 100, 78
        casa = np.zeros((nz, nx), bool)
        for a, b, c in tris:  # onde há pele
            n = max(1, int(max((a - b).length, (b - c).length, (c - a).length) / (self.H * 0.5)))
            for i in range(n + 1):
                for j in range(n + 1 - i):
                    p = a + (b - a) * (i / n) + (c - a) * (j / n)
                    casa[self._casa(abs(p.x), p.z)[::-1]] = True
        arms = [f"ombro_{l}", f"asa_{l}_a", f"asa_{l}_b", f"mao_{l}"]
        self.nomes = ["peito"] + arms + [f"flanco_{l}", f"dedo4_{l}"] + [f"dedo{k}_{l}_{s_}" for k in "123" for s_ in "ab"] + [f"vela{k}_{l}" for k in "123"]
        ix = {n: i for i, n in enumerate(self.nomes)}
        W = np.zeros((nz, nx, len(self.nomes)))
        fixo = np.zeros((nz, nx), bool)
        P = lambda k: [Vector((q[0][0], 0, q[0][1])) for q in DRG_ASA[k]]
        braco = [Vector((0.03, 0, 0.29))] + P("ombro") + P("b") + [P("mao")[1]]
        linhas = [(P("dedo4"), 0.007, lambda s_: {f"asa_{l}_a": 1 - degrau(s_, -0.05, 0.2), f"dedo4_{l}": degrau(s_, -0.05, 0.2)})]
        for k in "123":  # a primeira falange nasce da mão; a dobra do meio é comprida, para o dedo curvar em vez de quebrar
            linhas.append((P("dedo" + k), 0.007, lambda s_, k=k: drg_juntas(s_, [f"mao_{l}", f"dedo{k}_{l}_a", f"dedo{k}_{l}_b"], [(0.05, 0.13), (1.0, 0.45)])))
        linhas.append((braco, 0.014, lambda s_: drg_juntas(s_, ["peito"] + arms, [(1.05, 0.7), (2.05, 0.55), (3.0, 0.2), (3.95, 0.12)])))
        for pts, raio, regra in linhas:
            for j in range(nz):
                for i in range(nx):
                    if casa[j, i]:
                        s_, d = drg_projeta(Vector((self.x0 + i * self.H, 0, self.z0 + j * self.H)), pts)
                        if d < raio:
                            W[j, i] = 0.0
                            for o, k in regra(s_).items():
                                W[j, i, ix[o]] = k
                            fixo[j, i] = True
        for j in range(nz):  # a beirada cortada do flanco
            z = self.z0 + j * self.H
            if z < 0.279 and casa[j].any():
                i0 = int(np.argmax(casa[j]))
                if self.x0 + i0 * self.H < 0.11:
                    for i in (i0, i0 + 1):
                        if not fixo[j, i]:
                            W[j, i], fixo[j, i] = 0.0, True
                            W[j, i, ix[f"flanco_{l}"]] = 1.0
        # começa do osso mais perto e relaxa até a pele ficar esticada
        js, is_ = np.nonzero(fixo)
        for j, i in zip(*np.nonzero(casa & ~fixo)):
            q = int(np.argmin((js - j) ** 2 + (is_ - i) ** 2))
            W[j, i] = W[js[q], is_[q]]
        solto = casa & ~fixo
        cheio = casa.astype(float)[..., None]
        for volta in range(1505):
            soma, n = np.zeros_like(W), np.zeros((nz, nx, 1))
            soma[1:] += (W * cheio)[:-1]; n[1:] += cheio[:-1]
            soma[:-1] += (W * cheio)[1:]; n[:-1] += cheio[1:]
            soma[:, 1:] += (W * cheio)[:, :-1]; n[:, 1:] += cheio[:, :-1]
            soma[:, :-1] += (W * cheio)[:, 1:]; n[:, :-1] += cheio[:, 1:]
            novo = soma / np.maximum(n, 1)
            onde = solto if volta < 1500 else casa  # as últimas voltas amaciam também a beira dos ossos
            W[onde] = novo[onde]
        # as velas: peso máximo no meio do gomo, zero em cima dos dedos e perto do punho
        junta = lambda ns: W[..., [ix[n] for n in ns]].sum(axis=2)
        d1, d2, d3 = (junta([f"dedo{k}_{l}_a", f"dedo{k}_{l}_b"]) for k in "123")
        d4 = junta([f"dedo4_{l}"])
        zz, xx = np.mgrid[0:nz, 0:nx] * self.H
        longe = np.hypot(xx + self.x0 - 0.23, zz + self.z0 - 0.45)
        rampa = np.clip((longe - 0.07) / 0.09, 0, 1)
        rampa = rampa * rampa * (3 - 2 * rampa)
        for k, a, b in (("1", d1, d2), ("2", d2, d3), ("3", d3, d4)):
            v = 0.75 * 4 * a * b * rampa
            W *= (1 - v)[..., None]
            W[..., ix[f"vela{k}_{l}"]] = v
        self.W, self.casa = W, casa

    def _casa(self, x, z):
        return int(round((x - self.x0) / self.H)), int(round((z - self.z0) / self.H))

    def __call__(self, p):
        fx, fz = (abs(p.x) - self.x0) / self.H, (p.z - self.z0) / self.H
        i, j = int(math.floor(fx)), int(math.floor(fz))
        w, t = np.zeros(len(self.nomes)), 0.0
        for dj in (0, 1):
            for di in (0, 1):
                a, b = max(0, min(self.casa.shape[1] - 1, i + di)), max(0, min(self.casa.shape[0] - 1, j + dj))
                k = (1 - abs(fx - i - di)) * (1 - abs(fz - j - dj)) if self.casa[b, a] else 0.0
                w += k * self.W[b, a]
                t += k
        if t < 1e-6:
            js, is_ = np.nonzero(self.casa)
            q = int(np.argmin((js - fz) ** 2 + (is_ - fx) ** 2))
            w, t = self.W[js[q], is_[q]], 1.0
        w = w / t
        # quatro ossos por ponto no jogo: o quinto sai aos poucos, sem degrau na pele
        corta = np.sort(w)[-5]
        w = np.maximum(0.0, w - corta)
        return {n: float(k) for n, k in zip(self.nomes, w) if k > 0.0}


DRG_FILA = [Vector(p) for p in DRG_CAUDA[::-1] + [DRG_MEIO] + DRG_PESCOCO]
DRG_NOMES = [f"cauda_{s_}" for s_ in "hgfedcba"] + ["quadril", "peito"] + [f"pescoco_{s_}" for s_ in "abc"] + ["cabeca"]


def drg_tronco(p):
    """Cauda, tronco e pescoço numa curva só."""
    s_, _ = drg_projeta(p, DRG_FILA)
    return drg_corrente(s_, DRG_NOMES)


def drg_sino(p):
    """O sino do peito é duro; a tira que o segura fica com o corpo."""
    k = degrau(p.y, -0.187, -0.197)
    w = {o: x * (1 - k) for o, x in drg_tronco(p).items()}
    w["sino"] = k
    return w


def drg_perna(nome):
    pts = [Vector(q) for q in DRG_PERNAS[nome]]

    def f(p):
        s_, _ = drg_projeta(p, pts)
        w = drg_juntas(s_, [nome + "_a", nome + "_b", nome + "_c"], [(1.0, 0.22), (2.0, 0.16)])
        k = degrau(s_, -0.25, 0.55)  # a coxa sai do corpo aos poucos
        r = {o: x * k for o, x in w.items()}
        for o, x in drg_tronco(p).items():
            r[o] = r.get(o, 0.0) + x * (1 - k)
        return r
    return f


def drg_sementes():
    S = {
        "tronco": [(0.0, -0.08, 0.33), (0.0, -0.03, 0.3), (0.0, 0.02, 0.26), (0.0, -0.1, 0.18), (0.0, -0.03, 0.17), (0.0, -0.18, 0.22), (0.0, -0.2, 0.32), (0.0, -0.2, 0.35),
                   (0.0, -0.13, 0.36), (0.03, -0.17, 0.35), (-0.03, -0.17, 0.35), (0.02, 0.06, 0.24), (0.03, 0.09, 0.14), (0.1, 0.15, 0.13), (0.25, 0.2, 0.1), (0.4, 0.2, 0.06)]
        + dos_dois([(0.055, -0.06, 0.22), (0.05, -0.03, 0.24), (0.045, 0.03, 0.24), (0.05, -0.17, 0.29), (0.05, -0.1, 0.33), (0.035, -0.09, 0.3)]),
        "cabeca": [(0.063, -0.2, 0.37), (0.03, -0.21, 0.42), (0.0, -0.21, 0.42), (-0.03, -0.17, 0.46), (-0.07, -0.16, 0.47), (0.03, -0.17, 0.44), (-0.02, -0.14, 0.44), (0.03, -0.18, 0.39),
                   (-0.02, -0.2, 0.41), (0.0, -0.13, 0.42)],
        "sino": [(0.0, -0.215, 0.255), (0.012, -0.21, 0.26), (-0.012, -0.21, 0.26), (0.0, -0.2, 0.255), (0.0, -0.22, 0.265)],
    }
    for l, sg in LADOS:
        y0 = -0.09 if l == "d" else -0.1
        S["asa_" + l] = [(sg * x, y0 + d, z) for x, z in ((0.09, 0.25), (0.09, 0.225), (0.1, 0.3), (0.14, 0.32), (0.13, 0.25), (0.3, 0.35), (0.3, 0.44), (0.09, 0.27)) for d in (-0.02, 0.02)]
    for n, pts in DRG_PERNAS.items():
        a, b, c, d = (Vector(q) for q in pts)
        S[n] = [tuple(q) for q in (a.lerp(b, 0.7), b, b.lerp(c, 0.5), c, c.lerp(d, 0.6), d)]
    return S


def pesos_dragao(m, arm):
    for g in list(m.vertex_groups):
        m.vertex_groups.remove(g)
    dono = separar_regioes(m, drg_sementes(), 14.0)
    # a pele da asa solta do flanco, do braço para baixo
    dono = descolar(m, dono, lambda a, b, p: a.startswith("asa") and not b.startswith("asa") and p.z < 0.28)
    regras = {"tronco": drg_tronco, "cabeca": rigido("cabeca"), "sino": drg_sino}
    for n in DRG_PERNAS:
        regras[n] = drg_perna(n)
    for l, _ in LADOS:
        tris = [[m.data.vertices[i].co for i in f.vertices] for f, n in zip(m.data.polygons, dono) if n == "asa_" + l]
        regras["asa_" + l] = CampoAsa(tris, l)
    de, pts = _soldados(m)
    votos = [{} for _ in pts]
    for f, n in zip(m.data.polygons, dono):
        for i in f.vertices:
            votos[de[i]][n] = votos[de[i]].get(n, 0) + 1
    peca = [max(sorted(v), key=lambda n: v[n]) for v in votos]
    peso = []
    for p, n in zip(pts, peca):
        w = regras[n](p)
        t = sum(w.values())
        peso.append({o: k / t for o, k in w.items()})
    viz = [set() for _ in pts]
    for e in m.data.edges:
        a, b = de[e.vertices[0]], de[e.vertices[1]]
        if a != b:
            viz[a].add(b)
            viz[b].add(a)
    puro = [dict(w) for w in peso]
    _alisar_emendas(peso, viz, peca, 5)
    for i, (p, n) in enumerate(zip(pts, peca)):  # na pele o alisamento chegava a um lado só da casca, e um furava o outro
        k = degrau(p.z, 0.305, 0.28) if n.startswith("asa") else 0.0
        if k > 0.0:
            peso[i] = {o: k * puro[i].get(o, 0.0) + (1 - k) * peso[i].get(o, 0.0) for o in set(puro[i]) | set(peso[i])}
    _gravar_pesos(m, de, peso)
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    drg_repouso(m, arm)


# ---------------------------------------------------------------- pose de voo gravada no repouso
def drg_poe(esq, po, M, n, W):
    """Osso n na matriz W (espaço da armadura)."""
    p = esq.pai[n]
    base = ((M[p] @ esq.loc[n]) if p else esq.loc[n]).inverted() @ W
    po[n] = [base.to_quaternion().normalized(), base.translation.copy()]
    M[n] = W


def drg_vira(esq, po, M, n, q):
    """Osso n virado por q em relação à pose de origem, seguindo a junta do pai."""
    p = esq.pai[n]
    onde = (M[p] @ esq.loc[n]).translation
    drg_poe(esq, po, M, n, Matrix.Translation(onde) @ (q @ esq.rep[n].to_quaternion()).to_matrix().to_4x4())


def drg_repouso(m, arm):
    esq = Esqueleto(arm)
    po = esq.pose({})
    M = esq.fk(po)
    # cauda: cada osso vira no chão até apontar para trás e só depois inclina; o espinhaço continua por cima
    desce = [-34, -30, -24, -18, -12, -6, 0, 6]
    for i, s_ in enumerate("abcdefgh"):
        d = Vector(DRG_CAUDA[i + 1]) - Vector(DRG_CAUDA[i])
        rumo = Quaternion(Z, math.pi / 2 - math.atan2(d.y, d.x))
        tem = math.atan2(d.z, math.hypot(d.x, d.y))
        drg_vira(esq, po, M, "cauda_" + s_, Quaternion(X, math.radians(desce[i]) - tem) @ rumo)
    # pescoço e cabeça: a volta inteira dividida pelos quatro ossos
    for n, k in (("pescoco_a", 0.2), ("pescoco_b", 0.5), ("pescoco_c", 0.8), ("cabeca", 1.0)):
        drg_vira(esq, po, M, n, Quaternion(Z, math.radians(-62) * k))
    for l, sg in LADOS:
        drg_vira(esq, po, M, f"ombro_{l}", Quaternion(X, ASA_DEITA * 0.5))
        for n in esq.ordem:
            if n.startswith(("asa_" + l, "mao_" + l)) or (n[:4] in ("dedo", "vela") and n.split("_")[1] == l):
                drg_vira(esq, po, M, n, Quaternion(X, ASA_DEITA))
        # beirada da pele: do ombro para trás, por dentro das costelas
        a, b = Vector((sg * 0.056, -0.095, 0.285)), Vector((sg * 0.036, -0.008, 0.25))
        q = Quaternion(X, ASA_DEITA)
        d0 = q @ (esq.rep[f"flanco_{l}"].to_quaternion() @ Vector((0, 1, 0)))
        q = d0.rotation_difference(b - a) @ q
        drg_poe(esq, po, M, f"flanco_{l}", Matrix.Translation(a) @ (q @ esq.rep[f"flanco_{l}"].to_quaternion()).to_matrix().to_4x4())
    gravar_repouso(m, arm, po)
    drg_normais(m)


def drg_normais(m):
    """Luz lisa refeita na pose nova: a malha vem com a normal média de cada ponto (pesada pelo ângulo das faces), e a que
    sobra do corte e do giro da cauda deixa facetas."""
    de, pts = _soldados(m)
    soma = [Vector() for _ in pts]
    co = [v.co for v in m.data.vertices]
    for f in m.data.polygons:
        vs = list(f.vertices)
        for k, i in enumerate(vs):
            a, b = co[vs[k - 1]] - co[i], co[vs[(k + 1) % len(vs)]] - co[i]
            soma[de[i]] += f.normal * a.angle(b, 0.0)
    m.data.normals_split_custom_set_from_vertices([soma[de[v.index]].normalized() for v in m.data.vertices])


# ---------------------------------------------------------------- animação
def drg_mole(x, teto):
    """Segura o valor abaixo de `teto` sem quina (junta que não dobra além do natural)."""
    return teto * math.tanh(x / teto)


class VooDragao:
    """Põe o dragão no ar a partir de poucos sinais no tempo: quanto a asa está erguida, quanto está recolhida e a
    inclinação do corpo. Antebraço, mão, ponta dos dedos e pele repetem o braço alguns quadros depois."""

    def __init__(self, esq):
        self.esq = esq
        self.frente = Quaternion(X, ASA_DEITA) @ Z  # borda de ataque da asa
        self.cima = Quaternion(X, ASA_DEITA) @ Y    # costas da asa
        self.ergue_eixo = {n: ((esq.rep[n].to_quaternion() @ Vector((0, 1, 0))).cross(self.cima)).normalized() for n in esq.ordem}

    def ergue(self, P, osso, ang):
        P.gira(osso, self.ergue_eixo[osso], ang)

    def asas(self, P, f, bate, dobra, atraso=2.2, torce=0.35, vela=1.0, mole=1.0, deita=0.0):
        """bate(f), dobra(f): sinais no quadro f. O braço manda; o resto chega depois. deita: borda de ataque
        mais para a frente e para baixo que no repouso."""
        b = [bate(f - atraso * k) for k in range(5)]
        d = [dobra(f - 0.7 * atraso * k) for k in range(3)]
        desce = drg_mole(b[1] - b[0], 0.5)  # positivo na batida para baixo: o ar empurra a pele para cima
        for l, sg in LADOS:
            for osso, k, tw in ((f"ombro_{l}", 0.45, 0.5), (f"asa_{l}_a", 0.55, 0.5)):
                P.gira(osso, X, (torce * desce + deita) * tw)
                P.gira(osso, self.cima, sg * 0.1 * d[0])
                P.gira(osso, self.frente, sg * k * b[0])
            # antebraço sobe para a frente, mão e dedos caem para trás: a asa encurta na subida
            P.gira(f"asa_{l}_b", X, torce * desce)
            P.gira(f"asa_{l}_b", self.cima, -sg * 0.42 * d[0])
            self.ergue(P, f"asa_{l}_b", drg_mole(mole * (b[1] - b[0]), 0.42))
            P.gira(f"mao_{l}", self.cima, sg * 0.62 * d[1])
            self.ergue(P, f"mao_{l}", drg_mole(mole * (b[2] - b[1]), 0.36))
            for k, fecha, solta in (("1", 0.2, 0.5), ("2", 0.1, 0.8), ("3", -0.05, 0.8)):
                P.gira(f"dedo{k}_{l}_a", self.cima, sg * fecha * d[2])
                self.ergue(P, f"dedo{k}_{l}_a", drg_mole(0.45 * mole * solta * (b[3] - b[2]), 0.25))
                self.ergue(P, f"dedo{k}_{l}_b", drg_mole(0.9 * mole * solta * (b[4] - b[3]), 0.36) - 0.06)
            self.ergue(P, f"dedo4_{l}", drg_mole(0.6 * mole * (b[2] - b[1]), 0.3))
            for k, q in (("1", 1.0), ("2", 1.2), ("3", 1.0)):
                self.ergue(P, f"vela{k}_{l}", vela * q * drg_mole(0.9 * (b[2] - b[1]), 0.3) + 0.05 * vela)

    def cabeca(self, po, alvo):
        """A cabeça mira o mundo e não o corpo: o tronco sobe e desce e o olhar fica parado."""
        M = self.esq.fk(po)
        quer = alvo @ self.esq.rep["cabeca"].to_quaternion()
        self.esq.gira_mundo(po, M, "cabeca", quer @ M["cabeca"].to_quaternion().inverted())


def drg_batida(p, desce=0.46):
    """1 com a asa em cima, -1 embaixo; `desce`: fração da batida gasta descendo."""
    p %= 1.0
    return math.cos(math.pi * p / desce) if p < desce else -math.cos(math.pi * (p - desce) / (1 - desce))


def drg_recolhe(p, desce=0.46):
    """0 com a asa aberta, 1 no meio da subida."""
    p %= 1.0
    return 0.0 if p < desce else math.sin(math.pi * ((p - desce) / (1 - desce)) ** 0.85) ** 2


def anim_dragao(arm):
    esq = Esqueleto(arm)
    voo = VooDragao(esq)
    molas = [Mola([f"cauda_{s_}" for s_ in "defgh"], 2.0, 0.6, 0.5), Mola(["sino"], 1.8, 0.22, 0.8),
             Mola([f"perna{k}_{l}_{s_}" for k in "12" for l in "de" for s_ in "bc"], 2.6, 0.4, 0.9)]

    def cauda(P, n, t, forca=1.0, curva_=(0.0,) * 8, lado=0.06):
        """A onda nasce na bacia e corre até a ponta, crescendo."""
        for i, s_ in enumerate("abcdefgh"):
            P.gira("cauda_" + s_, X, curva_[i] + forca * (0.04 + 0.004 * i) * onda(t, n, -0.085 * i - 0.1))
            P.gira("cauda_" + s_, Z, lado * (0.6 + 0.1 * i) * onda(t, 1, -0.09 * i))

    def pernas(P, frente, tras, t, n, k=1.0):
        for l, sg in LADOS:
            for nome, abre, fase in ((f"perna1_{l}", frente, 0.0), (f"perna2_{l}", tras, 0.12)):
                for s_, a in zip("abc", abre):
                    P.gira(f"{nome}_{s_}", X, a + 0.05 * k * onda(t, n, fase + 0.04 * sg - 0.08 * "abc".index(s_)))
                P.gira(nome + "_a", Y, sg * 0.03 * k * onda(t, 1, 0.3 * sg))

    # ---------------------------------------------------- pairar: três batidas de 1,2 s, cada uma um pouco diferente
    QP, NP = 108, 3
    PE_P, DEITA_P = -0.5, 0.3  # corpo em pé; a asa deita um pouco mais que ele, para empurrar o ar para baixo
    CAUDA_P = (0.1, 0.1, 0.09, 0.07, 0.06, 0.04, 0.03, 0.02)

    def fase_p(f):
        t = f / QP
        return NP * t + 0.03 * math.sin(TAU * t)

    def bate_p(f):
        return 0.06 + 0.68 * (1 + 0.07 * onda(f / QP, 1, 0.1)) * drg_batida(fase_p(f))

    def dobra_p(f):
        return 0.55 * drg_recolhe(fase_p(f))

    def corpo_p(P, t, k=1.0):
        p = fase_p(t * QP)
        sobe = -math.cos(TAU * (p - 0.07))
        P.move("corpo", (0.012 * k * onda(t, 1), 0.008 * k * onda(t, NP, 0.1), 0.03 * k * sobe))
        P.gira("corpo", X, 0.045 * k * math.sin(TAU * (p - 0.05)))
        P.gira("corpo", Y, 0.035 * k * onda(t, 1, 0.2))
        P.gira("peito", X, -0.05 * k * math.sin(TAU * (p - 0.12)))
        P.gira("quadril", X, 0.06 * k * math.sin(TAU * (p - 0.2)))
        for i, s_ in enumerate("abc"):
            P.gira("pescoco_" + s_, X, 0.05 * k * math.sin(TAU * (p - 0.15 - 0.08 * i)))

    def parado(t):
        P = Pose()
        voo.asas(P, t * QP, bate_p, dobra_p, deita=DEITA_P)
        P.gira("corpo", X, PE_P)
        P.gira("sino", X, 0.3)  # o sino pende para o chão, não para onde o peito aponta
        corpo_p(P, t)
        for s_, a in zip("abc", (0.3, 0.14, 0.0)):
            P.gira("pescoco_" + s_, X, a)
        cauda(P, NP, t, 0.8, CAUDA_P)
        pernas(P, (0.3, 0.12, 0.25), (0.42, 0.1, 0.35), t, NP)
        return P

    def olhar_p(t):
        return Quaternion(Z, 0.14 * onda(t, 1, 0.55)) @ Quaternion(X, -0.3 + 0.03 * onda(t, NP, -0.2)) @ Quaternion(Y, 0.05 * onda(t, 1, 0.4))

    # ---------------------------------------------------- voar: três batidas fortes e um trecho de planar
    QA, NA = 112, 4
    CAUDA_A = (0.03, 0.03, 0.01, 0.0, -0.02, -0.04, -0.04, -0.02)

    def forca_a(f):
        t = (f / QA) % 1.0
        return curva(t, [(0.0, 1.0), (0.6, 1.0), (0.74, 0.0), (0.84, 0.0), (0.98, 1.0), (1.0, 1.0)])

    def bate_a(f):
        t = f / QA
        k = forca_a(f)
        return 0.12 + k * (0.74 * drg_batida(NA * t, 0.44) - 0.07) + 0.012 * (1 - k) * onda(t, 9)  # planando, a asa só treme no vento

    def dobra_a(f):
        return 0.95 * forca_a(f) * drg_recolhe(NA * f / QA, 0.44) + 0.08

    def andar(t):
        P = Pose()
        f = t * QA
        k = forca_a(f)
        p = NA * t
        voo.asas(P, f, bate_a, dobra_a)
        P.gira("corpo", X, 0.26 + 0.05 * k * math.sin(TAU * (p - 0.05)) - 0.05 * (1 - k))
        P.gira("corpo", Y, 0.07 * onda(t, 1, 0.15))
        P.gira("sino", X, -0.15)
        P.move("corpo", (0.012 * onda(t, 1), 0, -0.028 * k * math.cos(TAU * (p - 0.07)) - 0.006 * (1 - k)))
        P.gira("peito", X, -0.06 * k * math.sin(TAU * (p - 0.12)))
        P.gira("quadril", X, 0.08 * k * math.sin(TAU * (p - 0.2)))
        for i, (s_, a) in enumerate(zip("abc", (0.48, 0.36, 0.08))):
            P.gira("pescoco_" + s_, X, a + 0.05 * k * math.sin(TAU * (p - 0.15 - 0.08 * i)))
        cauda(P, NA, t, 0.35 + 0.3 * k, CAUDA_A, 0.06)
        pernas(P, (0.72, 0.22, 0.5), (0.8, 0.35, 0.6), t, NA, 0.7)
        return P

    def olhar_a(t):
        return Quaternion(Z, 0.06 * onda(t, 1, 0.5)) @ Quaternion(X, -0.37 + 0.03 * onda(t, NA, -0.2)) @ Quaternion(Y, 0.05 * onda(t, 1, 0.1))

    # ---------------------------------------------------- gesto: encolhe, explode aberto e solta um rugido que ninguém ouve
    QG = 84
    alto = bate_p(0.0)

    def fala(f, pontos):
        return curva(f / QG, pontos)

    def bate_g(f):
        if f <= 0:
            return bate_p(f)
        return fala(f, [(0, alto), (0.2, -0.78), (0.29, -0.88), (0.365, 0.56), (0.43, 0.4), (0.7, 0.34), (0.76, 0.48), (0.88, -0.38), (1, alto)]) \
            + 0.012 * pulso(f / QG, 0.55, 0.16) * math.sin(f * 1.9)

    def dobra_g(f):
        return fala(f, [(0, dobra_p(0.0)), (0.22, 1.5), (0.29, 1.65), (0.365, -0.2), (0.5, -0.12), (0.72, -0.1), (0.88, 0.0), (0.94, 0.5), (1, dobra_p(0.0))])

    def enc_g(t):  # encolhido
        return curva(t, [(0, 0), (0.21, 1), (0.29, 1.08), (0.37, -0.08), (0.45, 0), (1, 0)])

    def rug_g(t):  # aberto, de cabeça erguida
        return curva(t, [(0, 0), (0.29, 0), (0.4, 1.1), (0.48, 1), (0.7, 0.92), (0.92, 0), (1, 0)])

    def gesto(t):
        P = Pose()
        f = t * QG
        enc, rug = enc_g(t), rug_g(t)
        treme = pulso(t, 0.55, 0.17) * math.sin(f * 1.9)
        voo.asas(P, f, bate_g, dobra_g, deita=DEITA_P * (1 - 0.6 * rug))
        P.gira("corpo", X, PE_P + 0.42 * enc - 0.12 * rug)
        P.gira("sino", X, 0.3 * (1 - enc))
        corpo_p(P, 0.0)
        P.move("corpo", (0, 0.02 * enc - 0.015 * rug, -0.045 * enc + 0.075 * curva(t, [(0, 0), (0.3, 0), (0.42, 1), (0.74, 0.5), (0.8, 0.55), (0.92, 0.9), (1, 0)])))
        P.gira("peito", X, 0.2 * enc - 0.14 * rug)
        P.gira("quadril", X, -0.26 * enc + 0.1 * rug)
        for i, (s_, a, e, r) in enumerate(zip("abc", (0.3, 0.14, 0.0), (0.3, 0.28, 0.2), (-0.2, -0.2, -0.16))):
            P.gira("pescoco_" + s_, X, a + e * enc_g(t - 0.01 * i) + r * rug_g(t - 0.012 * i) + 0.008 * treme)
        # a cauda se enrola por baixo e desenrola da bacia para a ponta, como um chicote
        solta = [(0.1 + 0.035 * i) * enc_g(t - 0.016 * i) - (0.06 + 0.012 * i) * rug_g(t - 0.022 * i) for i in range(8)]
        balanca = [0.03 * math.sin(TAU * (1.5 * t - 0.08 * i)) * math.sin(math.pi * t) for i in range(8)]
        cauda(P, NP, 0.0, 0.8, [c - k + b for c, k, b in zip(CAUDA_P, solta, balanca)])
        pernas(P, (0.3 - 0.45 * enc + 0.1 * rug, 0.12 + 0.7 * enc - 0.1 * rug, 0.25 + 0.3 * enc - 0.3 * rug),
               (0.42 - 0.75 * enc + 0.15 * rug, 0.1 + 0.6 * enc, 0.35 - 0.2 * enc - 0.2 * rug), 0.0, NP)
        return P

    def olhar_g(t):
        enc, rug = enc_g(t - 0.02), rug_g(t - 0.024)
        treme = pulso(t, 0.55, 0.17) * math.sin(t * QG * 1.9)
        return Quaternion(X, 0.5 * enc - 0.9 * rug + 0.015 * treme) @ Quaternion(Y, 0.1 * rug * math.sin(TAU * 2 * t)) @ olhar_p(0.0)

    def poses(quadros, pose, olhar, laco):
        r = []
        for f in range(quadros + 1):
            t = 0.0 if laco and f == quadros else f / quadros
            po = esq.pose(pose(t))
            voo.cabeca(po, olhar(t))
            r.append(po)
        return r

    p_parado = poses(QP, parado, olhar_p, True)
    # o gesto nasce e morre dentro do "parado": as molas já vêm balançando dele, e o fim encosta no primeiro quadro
    antes = [{o: [q.copy(), d.copy()] for o, (q, d) in po.items()} for po in p_parado[QP - 36:QP]]
    p_gesto = antes + poses(QG, gesto, olhar_g, False)
    p_andar = poses(QA, andar, olhar_a, True)
    aplicar_molas(esq, p_parado, molas, True)
    aplicar_molas(esq, p_andar, molas, True)
    aplicar_molas(esq, p_gesto, molas, False)
    p_gesto = p_gesto[36:]
    for f, po in enumerate(p_gesto):
        k = max(1 - degrau(f, 0, 5), degrau(f, QG - 14, QG))
        for o in po:
            po[o] = [mistura_q(po[o][0], p_parado[0][o][0], k), po[o][1].lerp(p_parado[0][o][1], k)]
    for nome, ps in (("parado", p_parado), ("andar", p_andar), ("gesto", p_gesto)):
        drg_grava(arm, nome, ps)


def drg_grava(arm, nome, poses):
    """Grava as poses prontas como ação e faixa NLA (o fim de amostrar_fluido, que não aceita poses de fora)."""
    act = bpy.data.actions.new(nome)
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    ant = {}
    for f, po in enumerate(poses):
        for pb in arm.pose.bones:
            q = po[pb.name][0]
            if pb.name in ant and ant[pb.name].dot(q) < 0:
                q = -q
            ant[pb.name] = q
            pb.rotation_quaternion = q
            pb.location = po[pb.name][1]
            pb.keyframe_insert("rotation_quaternion", frame=f)
            pb.keyframe_insert("location", frame=f)
    tr = arm.animation_data.nla_tracks.new()
    tr.name = nome
    tr.strips.new(nome, 0, act)
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()


MASCOTES["masc_silencinho"] = {"rig": rig_dragao, "pesos": pesos_dragao, "anim": anim_dragao}
