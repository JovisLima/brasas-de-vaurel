# Fiapo (kit_fiapo): raposa-serpente de névoa, galhada, juba, duas patas e três caudas. Voa: não tem pé no chão nem PASSO.
#
# O modelo veio de lado e torcido: o peito olha para -X, a cabeça para (+X, -Y) e o corpo sai para +X. O esqueleto é montado
# nessa forma, a malha é pesada, e endireitar_fiapo desfaz a torção do pescoço e dobra a espinha aos poucos, até a cabeça e
# o peito olharem para -Y e o corpo sair para trás. Só então vêm as animações.
import numpy as np

# linhas de centro medidas na malha de origem (x, z); o y sai do meio da malha
FIAPO_ESPINHA = [(-0.31, 0.205), (-0.25, 0.215), (-0.19, 0.25), (-0.125, 0.275), (-0.06, 0.25), (-0.005, 0.2), (0.05, 0.15), (0.12, 0.115), (0.2, 0.105),
                 (0.275, 0.112), (0.335, 0.145), (0.362, 0.215)]
FIAPO_PESCOCO = [(-0.388, 0.008, 0.235), (-0.39, 0.012, 0.285), (-0.388, 0.016, 0.325), (-0.38, 0.014, 0.365), (-0.366, 0.006, 0.405)]
FIAPO_CAUDAS = {
    1: [(0.35, 0.265), (0.3, 0.318), (0.235, 0.33), (0.182, 0.305), (0.19, 0.262)],
    2: [(0.345, 0.285), (0.362, 0.34), (0.358, 0.395), (0.325, 0.428), (0.283, 0.4)],
    3: [(0.395, 0.115), (0.455, 0.175), (0.435, 0.245), (0.44, 0.3), (0.478, 0.28)],
}
# ombro, cotovelo, pulso, ponta dos dedos: "d" é o lado que vai ficar em +x depois de endireitar
FIAPO_PATAS = {
    "d": [(-0.315, -0.07, 0.195), (-0.35, -0.103, 0.16), (-0.362, -0.112, 0.105), (-0.362, -0.118, 0.062)],
    "e": [(-0.375, 0.065, 0.2), (-0.42, 0.075, 0.165), (-0.4, 0.045, 0.11), (-0.392, 0.03, 0.07)],
}
FIAPO_ORELHAS = {"d": [(-0.33, 0.035, 0.445), (-0.32, 0.08, 0.48), (-0.318, 0.112, 0.53)], "e": [(-0.395, -0.03, 0.445), (-0.44, -0.038, 0.48), (-0.474, -0.042, 0.53)]}
FIAPO_VERT = [f"espinha_{i}" for i in range(1, len(FIAPO_ESPINHA))]


def _ossos_fiapo(nome, pts, pai):
    return [{"nome": f"{nome}_{i + 1}", "cabeca": Vector(a), "cauda": Vector(b), "pai": pai if i == 0 else f"{nome}_{i}", "liga": i > 0}
            for i, (a, b) in enumerate(zip(pts, pts[1:]))]


def rig_fiapo(m):
    meio = lambda p, r=0.03: ponto(m, p[0], p[1], r)
    ossos = [{"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
             {"nome": "peito", "cabeca": Vector((-0.355, 0.012, 0.2)), "cauda": Vector((-0.388, 0.01, 0.262)), "pai": "raiz"}]
    ossos += _ossos_fiapo("espinha", [meio(p, 0.05) for p in FIAPO_ESPINHA], "peito")
    ossos += _ossos_fiapo("pescoco", FIAPO_PESCOCO, "peito")
    ossos.append({"nome": "cabeca", "cabeca": Vector(FIAPO_PESCOCO[-1]), "cauda": Vector((-0.285, -0.075, 0.375)), "pai": "pescoco_4"})
    for l in "de":
        ossos.append({"nome": f"orelha_{l}", "cabeca": Vector(FIAPO_ORELHAS[l][0]), "cauda": Vector(FIAPO_ORELHAS[l][2]), "pai": "cabeca"})
        ossos += _ossos_fiapo(f"pata_{l}", FIAPO_PATAS[l], "peito")
    for k, pts in FIAPO_CAUDAS.items():
        ossos += _ossos_fiapo(f"cauda{k}", [meio(p) for p in pts], FIAPO_VERT[-1] if k < 3 else FIAPO_VERT[-2])
    return criar_armadura(ossos)


# ---------------------------------------------------------------- pesos
def _rede_fiapo(m):
    """Pontos soldados (sem as emendas da textura): índice de cada vértice, posições e arestas."""
    de, pts = _soldados(m)
    pares = ((de[e.vertices[0]], de[e.vertices[1]]) for e in m.data.edges)
    return np.array(de), np.array([tuple(p) for p in pts]), np.array(sorted({(min(a, b), max(a, b)) for a, b in pares if a != b}))


def _ida_e_volta_fiapo(E):
    a, b = np.concatenate([E[:, 0], E[:, 1]]), np.concatenate([E[:, 1], E[:, 0]])
    ordem = np.argsort(a, kind="stable")
    return a[ordem], b[ordem]


def _na_linha_fiapo(P, linha, guia=None):
    """Para cada ponto: posição ao longo da linha quebrada (0 no começo) e a distância até ela. guia: posição esperada pela
    superfície; sem ela a barriga da cauda enrolada pegava o osso da ponta, que está mais perto pelo ar."""
    L = np.array([tuple(p) for p in linha])
    comp = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(L, axis=0), axis=1))])
    u, d, melhor = np.zeros(len(P)), np.full(len(P), 1e9), np.full(len(P), 1e9)
    for i in range(len(L) - 1):
        ab = L[i + 1] - L[i]
        k = (P - L[i]) @ ab / (ab @ ab)
        k = np.clip(k, -9 if i == 0 else 0, 9 if i == len(L) - 2 else 1)  # além das pontas segue reto
        dd = np.linalg.norm(P - L[i] - np.clip(k, 0, 1)[:, None] * ab, axis=1)
        v = comp[i] + k * (comp[i + 1] - comp[i])
        custo = dd if guia is None else dd + 0.8 * np.abs(v - guia)
        m_ = custo < melhor
        melhor[m_], d[m_], u[m_] = custo[m_], dd[m_], v[m_]
    return u, d, comp


def _da_ponta_fiapo(P, E, ponta):
    """Distância de cada ponto até `ponta` andando pela superfície."""
    viz = [[] for _ in P]
    for a, b in E.tolist():
        l = float(np.linalg.norm(P[a] - P[b]))
        viz[a].append((b, l))
        viz[b].append((a, l))
    dist = np.full(len(P), 1e9)
    i = int(np.argmin(np.linalg.norm(P - np.array(tuple(ponta)), axis=1)))
    dist[i], fila = 0.0, [(0.0, i)]
    while fila:
        d, i = heapq.heappop(fila)
        if d <= dist[i]:
            for j, l in viz[i]:
                if d + l < dist[j]:
                    dist[j] = d + l
                    heapq.heappush(fila, (d + l, j))
    return dist


def _juntas_fiapo(W, onde, u, comp, nomes, col, macio=1.0):
    """Cada junta passa o peso de um osso ao seguinte numa faixa macia tão larga quanto os ossos dela: a dobra não tem quina.
    nomes: [osso de trás, osso 1, osso 2, ...]; comp: onde fica cada junta."""
    W[onde] = 0.0
    passo_ = []
    for j in range(len(nomes) - 1):
        antes = comp[j] - comp[j - 1] if j else comp[1] - comp[0]
        meia = 0.5 * macio * min(antes, comp[j + 1] - comp[j])
        x = np.clip((u[onde] - comp[j]) / (2 * meia) + 0.5, 0, 1)
        passo_.append(x * x * (3 - 2 * x))
    resto = np.ones(len(onde))
    for j in range(len(nomes) - 1, 0, -1):  # do fim para o começo: quem já passou pela junta j é do osso j
        W[onde, col[nomes[j]]] = resto * passo_[j - 1]
        resto = resto * (1 - passo_[j - 1])
    W[onde, col[nomes[0]]] += resto


FIAPO_SEMENTES = {
    "cabeca": [(-0.29, -0.1, 0.37), (-0.31, -0.05, 0.4), (-0.345, -0.03, 0.43), (-0.36, -0.01, 0.45), (-0.33, -0.08, 0.43), (-0.3, -0.03, 0.43),
               (-0.39, -0.04, 0.56), (-0.33, 0.02, 0.55), (-0.38, -0.08, 0.5), (-0.29, 0.03, 0.5), (-0.36, 0.0, 0.46)],
    "orelha_d": [(-0.322, 0.08, 0.478), (-0.32, 0.06, 0.47)],
    "orelha_e": [(-0.44, -0.038, 0.478), (-0.425, -0.035, 0.47)],
    "pescoco": [(-0.43, 0.05, 0.34), (-0.39, 0.09, 0.36), (-0.46, 0.0, 0.33), (-0.37, -0.05, 0.33), (-0.34, 0.04, 0.35), (-0.45, 0.02, 0.4), (-0.35, 0.08, 0.38), (-0.42, -0.06, 0.35)],
    "tronco": [(x, y, z) for x, z in FIAPO_ESPINHA[:-1] for y in (-0.05, 0.08)] + [(x, 0.02, z + 0.08) for x, z in FIAPO_ESPINHA[:9]] + [(x, 0.02, z - 0.08) for x, z in FIAPO_ESPINHA[:9]]
    + [(-0.37, 0.07, 0.25), (-0.43, 0.0, 0.23), (-0.38, -0.07, 0.24), (-0.38, 0.0, 0.14), (0.38, 0.04, 0.2), (0.33, 0.0, 0.2)],
    "pata_d": [(-0.345, -0.1, 0.17), (-0.36, -0.11, 0.11), (-0.36, -0.12, 0.07)],
    "pata_e": [(-0.42, 0.075, 0.165), (-0.4, 0.045, 0.11), (-0.39, 0.03, 0.075)],
    "cauda1": [(x, 0.03, z) for x, z in FIAPO_CAUDAS[1][1:]],
    "cauda2": [(x, 0.05, z) for x, z in FIAPO_CAUDAS[2][1:]],
    "cauda3": [(x, 0.03, z) for x, z in FIAPO_CAUDAS[3][1:]],
}


def pesos_fiapo(m, arm):
    """Miolo do corpo pesado pela linha de centro; mecha de pelo herda o peso da raiz dela (equação do calor pela superfície),
    então balança inteira com o pedaço de corpo onde nasce e não estica para o osso que por acaso passa perto da ponta."""
    nomes = [b.name for b in arm.data.bones if b.use_deform]
    col = {n: i for i, n in enumerate(nomes)}
    osso = lambda n: arm.data.bones[n]
    linha = lambda ns: [osso(n).head_local for n in ns] + [osso(ns[-1]).tail_local]
    de, P, E = _rede_fiapo(m)
    votos = [{} for _ in P]
    for f, nome in zip(m.data.polygons, separar_regioes(m, FIAPO_SEMENTES, 6.0)):
        for i in f.vertices:
            votos[de[i]][nome] = votos[de[i]].get(nome, 0) + 1
    peca = np.array([max(sorted(v), key=lambda n: v[n]) for v in votos])

    W = np.zeros((len(P), len(nomes)))
    preso = np.zeros(len(P), bool)
    onde = lambda n: np.nonzero(peca == n)[0]
    W[onde("cabeca"), col["cabeca"]] = 1.0
    preso[onde("cabeca")] = True
    for l in "de":
        u, _, comp = _na_linha_fiapo(P, linha([f"orelha_{l}"]))
        _juntas_fiapo(W, onde(f"orelha_{l}"), u - 0.25 * comp[1], comp, ["cabeca", f"orelha_{l}"], col, 0.8)
        ns = [f"pata_{l}_{i}" for i in (1, 2, 3)]
        u, _, comp = _na_linha_fiapo(P, linha(ns))
        _juntas_fiapo(W, onde(f"pata_{l}"), u, comp, ["peito"] + ns, col)
        preso[onde(f"orelha_{l}")] = preso[onde(f"pata_{l}")] = True
    for k in (1, 2, 3):
        ns = [f"cauda{k}_{i}" for i in (1, 2, 3, 4)]
        comp = _na_linha_fiapo(P[:1], linha(ns))[2]
        u, _, comp = _na_linha_fiapo(P, linha(ns), comp[-1] - _da_ponta_fiapo(P, E, osso(ns[-1]).tail_local))
        _juntas_fiapo(W, onde(f"cauda{k}"), u, comp, [osso(ns[0]).parent.name] + ns, col)
        preso[onde(f"cauda{k}")] = True
    ns = [f"pescoco_{i}" for i in (1, 2, 3, 4)]
    u, longe, comp = _na_linha_fiapo(P, linha(ns))
    todos = np.arange(len(P))
    antes = W.copy()
    _juntas_fiapo(W, todos, u, comp, ["peito"] + ns, col)
    gola, W = W, antes
    v, d, comp = _na_linha_fiapo(P, linha(FIAPO_VERT))
    i = onde("tronco")
    _juntas_fiapo(W, i, v, comp, ["peito"] + FIAPO_VERT, col)
    # mesma gola para o alto do peito: ali a torção do pescoço já começa, e some na direção do lombo
    k = np.clip((-0.315 - P[i, 0]) / 0.05, 0, 1)[:, None]
    k = k * k * (3 - 2 * k)
    W[i] = (1 - k) * W[i] + k * gola[i]
    j = onde("pescoco")
    W[j] = gola[j]
    for i, x, d_, corte in ((i, v, d, 55), (j, u, longe, 45)):  # o miolo manda; o resto (mechas) herda dele
        faixa = np.digitize(x[i], np.linspace(x[i].min(), x[i].max(), 14))
        for f in set(faixa):
            q = i[faixa == f]
            preso[q[d_[q] <= np.percentile(d_[q], corte)]] = True

    # média dos vizinhos (o mais perto conta mais), ponto a ponto
    de_, para = _ida_e_volta_fiapo(E)
    forca = 1.0 / np.maximum(np.linalg.norm(P[de_] - P[para], axis=1), 1e-4)

    def media(quem):
        usa = quem[de_]
        a, b, k = de_[usa], para[usa], forca[usa]
        ini = np.nonzero(np.concatenate([[True], a[1:] != a[:-1]]))[0]
        k = k / np.repeat(np.add.reduceat(k, ini), np.diff(np.append(ini, len(a))))
        return lambda: np.add.reduceat(W[b] * k[:, None], ini, axis=0)
    solto, macia = ~preso, peca != "cabeca"
    calor = media(solto)
    for _ in range(400):
        W[solto] = calor()
    calor = media(macia)
    for _ in range(6):  # tira as quinas entre as peças; a cabeça com a galhada fica dura
        W[macia] = 0.5 * W[macia] + 0.5 * calor()

    # forquilha das caudas: a dobra se espalha pela raiz delas em vez de abrir na fresta
    caudas = np.char.startswith(peca, "cauda")
    perto = np.zeros(len(P), bool)
    a, b = E[:, 0], E[:, 1]
    emenda = (peca[a] != peca[b]) & (caudas[a] | caudas[b])
    perto[a[emenda]] = perto[b[emenda]] = True
    for _ in range(7):
        toca = perto[a] | perto[b]
        perto[a[toca]] = perto[b[toca]] = True
    calor = media(perto)
    for _ in range(22):
        W[perto] = 0.5 * W[perto] + 0.5 * calor()

    for g in list(m.vertex_groups):
        m.vertex_groups.remove(g)
    _gravar_pesos(m, de, [{nomes[j]: float(w[j]) for j in np.argsort(-w)[:4] if w[j] > 0.004} for w in W])
    m.parent = arm
    for md in list(m.modifiers):
        if md.type == 'ARMATURE':
            m.modifiers.remove(md)
    m.modifiers.new("Armature", 'ARMATURE').object = arm


# ---------------------------------------------------------------- pose de descanso
def pose_mundo(arm, G, move=None):
    """Pose a partir do giro que cada osso deve ter no mundo ({osso: quaternion}); quem não está em G vai com o pai."""
    P = Pose()
    todos = {}
    for b in arm.data.bones:
        pai = todos[b.parent.name] if b.parent else Quaternion()
        q = G.get(b.name)
        todos[b.name] = pai if q is None else q
        if q is not None:
            eixo, ang = (pai.inverted() @ q).to_axis_angle()
            P.gira(b.name, eixo, ang)
    for n, v in (move or {}).items():
        P.move(n, v)
    return P


def guinada(z=0.0, x=0.0, y=0.0):
    """Guinada (Z), depois arfagem (X), depois rolagem (Y), em radianos."""
    return Quaternion(Z, z) @ Quaternion(X, x) @ Quaternion(Y, y)


def _acomodar_fiapo(P0, P1, E, livre, voltas=25):
    """Depois da torção, cada pedacinho de pelo volta ao formato que tinha (só girado): a malha entre a cabeça e o peito
    reparte a torção sem dobrar nem rasgar triângulo. Superfície o mais rígida possível (ARAP), em numpy puro."""
    a, b = _ida_e_volta_fiapo(E)
    ini = np.nonzero(np.concatenate([[True], a[1:] != a[:-1]]))[0]
    soma = lambda v: np.add.reduceat(v, ini, axis=0)
    e0 = P0[a] - P0[b]
    w = 1.0 / np.maximum(np.linalg.norm(e0, axis=1), 1e-3)[:, None]
    grau, X = soma(w), P1.copy()
    for _ in range(voltas):
        U, _s, Vt = np.linalg.svd(soma((w * (X[a] - X[b]))[:, :, None] * e0[:, None, :]))
        U[:, :, 2] *= np.sign(np.linalg.det(U @ Vt))[:, None]
        R = U @ Vt
        alvo = soma(w * np.einsum("nij,nj->ni", 0.5 * (R[a] + R[b]), e0))
        r = np.where(livre, alvo - soma(w * (X[a] - X[b])), 0.0)  # gradiente conjugado, um eixo de cada vez
        z = r / grau
        p, rz = z.copy(), (r * z).sum(0)
        for _k in range(40):
            Ap = np.where(livre, soma(w * (p[a] - p[b])), 0.0)
            k = rz / np.maximum((p * Ap).sum(0), 1e-20)
            X, r = X + k * p, r - k * Ap
            z = r / grau
            novo = (r * z).sum(0)
            p, rz = z + (novo / np.maximum(rz, 1e-20)) * p, novo
    return X


FIAPO_PEITO = 38.0  # graus que o peito vira; o resto até a cabeça e até o corpo é repartido entre as juntas
FIAPO_CURVA = [56, 76, 95, 109, 113, 109, 103, 97, 93, 90, 90]
FIAPO_FITA = {  # arfagem de cada osso com a cauda esticada para trás
    1: (-0.75, -1.15, -1.5, -1.6), 2: (-0.8, -1.15, -1.55, -1.75), 3: (-0.8, -1.45, -1.25, -0.7)}
FIAPO_PAVAO = {1: (-0.5, -0.95, -1.2, -1.3), 2: (0.2, 0.0, -0.2, -0.2), 3: (0.45, -0.15, 0.0, 0.0)}  # e em pé, no leque do gesto
FIAPO_MEIO = 0.35  # o descanso fica no meio do caminho entre a cauda enrolada e a fita: nenhum dos dois dobra demais
FIAPO_LEQUE = {1: 0.48, 2: -0.08, 3: -0.48}


def ajuste_fiapo(m, arm):
    r = math.radians
    G = {"peito": Quaternion(Z, r(FIAPO_PEITO))}
    for i, g in enumerate(FIAPO_CURVA):
        G[f"espinha_{i + 1}"] = Quaternion(Z, r(g))
    # a torção do pescoço se desfaz aos poucos, e ele se inclina para pôr a cabeça no meio do peito
    for i, (k, lado) in enumerate(((0.18, 0.1), (0.4, 0.2), (0.62, 0.22), (0.83, 0.12))):
        G[f"pescoco_{i + 1}"] = Quaternion(Y, lado) @ Quaternion(Z, r(FIAPO_PEITO + (-45.0 - FIAPO_PEITO) * k))
    G["cabeca"] = Quaternion(Z, r(-45.0))
    for l in "de":
        G[f"pata_{l}_1"] = Quaternion(Z, r(56.0))
    for k, a in FIAPO_LEQUE.items():  # as três caudas nasceram no mesmo plano: abre um pouco para os lados
        for j in range(4):
            G[f"cauda{k}_{j + 1}"] = Quaternion(Y, a * (0.6 if j == 0 else 1.0)) @ Quaternion(X, FIAPO_MEIO * FIAPO_FITA[k][j]) @ Quaternion(Z, r(90.0))
    for n, x in ((FIAPO_VERT[-2], -0.14), (FIAPO_VERT[-1], -0.28)):
        G[n] = Quaternion(X, x) @ G[n]
    esq = Esqueleto(arm)
    M = esq.fk(esq.pose(pose_mundo(arm, G)))
    cab, fim = M["cabeca"].translation, esq.ponta(M, FIAPO_VERT[-1])
    m.modifiers["Armature"].use_deform_preserve_volume = True  # torção grande de uma vez: sem afinar o pescoço
    de, P0, E = _rede_fiapo(m)
    nomes = {g.index: g.name for g in m.vertex_groups}
    livre = np.zeros(len(P0), bool)
    for v in m.data.vertices:
        gola = sum(g.weight for g in v.groups if nomes[g.group].startswith(("pescoco", "peito")))
        junta = max((g.weight for g in v.groups), default=1.0) < 0.93 and not any(nomes[g.group][:4] in ("cabe", "orel") for g in v.groups)
        livre[de[v.index]] = gola > 0.6 or junta
    gravar_repouso(m, arm, esq.pose(pose_mundo(arm, G, {"peito": (-cab.x, -0.5 * (cab.y + fim.y), 0.0)})))
    P1 = np.zeros_like(P0)
    for v in m.data.vertices:
        P1[de[v.index]] = v.co
    acomodada = _acomodar_fiapo(P0, P1, E, livre[:, None])
    m.data.vertices.foreach_set("co", acomodada[de].astype(np.float32).ravel())
    m.data.update()


# ---------------------------------------------------------------- animações
def _caudas_fiapo(G, t, amp, fase, abre=0.0, corre=0.0, ondas=0.8, n=1):
    """Cada cauda continua a onda do corpo com um atraso só dela, para as três nunca baterem juntas.
    abre: quanto o leque abre; corre: 0 = enroladas para cima, 1 = esticadas para trás como fitas."""
    for k, (lado, atraso) in {1: (1.0, 0.1), 2: (-0.12, 0.0), 3: (-1.0, 0.24)}.items():
        for j in range(4):
            f = TAU * (n * t - fase - atraso * (1.0 - 0.95 * corre) - ondas * 0.12 * (j + 1))
            a = amp * (0.8 + 0.22 * j)
            G[f"cauda{k}_{j + 1}"] = (guinada(a * math.cos(f) - 0.3 * lado * corre, (corre - FIAPO_MEIO) * FIAPO_FITA[k][j]
                                              + (0.55 + 0.4 * corre) * a * math.sin(f + lado * (1.0 - 0.7 * corre)), 0.0)
                                      @ Quaternion(Y, abre * lado * (0.6 if j == 0 else 1.0)))


def _corpo_fiapo(t, lado, alto, rola, ondas, curva=0.0, estica=0.0, declive=None, n=1):
    """Onda que corre da cabeça para a cauda no plano do chão e, um quarto de volta depois, na vertical: o corpo nada em
    parafuso. lado/alto/rola: (no peito, na garupa), em radianos; estica: quanto do S de descanso se desfaz."""
    G = {}
    for i, nome in enumerate(["peito"] + FIAPO_VERT):
        c = i / len(FIAPO_VERT)
        f = TAU * (n * t - ondas * c)
        cresce = lambda ab: ab[0] + (ab[1] - ab[0]) * c
        G[nome] = guinada(cresce(lado) * math.cos(f) + curva * math.sin(TAU * c), cresce(alto) * math.sin(f) - estica * (declive[nome] if declive else 0.0),
                          cresce(rola) * math.sin(f))
    return G


def _patas_fiapo(G, t, tras, dobra, k=1.0, n=1):
    """tras: o braço todo para trás; dobra: a mão recolhe para baixo do peito. As duas remam desencontradas."""
    for l, sg in LADOS:
        f = TAU * (n * t + (0.0 if sg > 0 else 0.42))
        a = tras + 0.13 * k * math.sin(f)
        G[f"pata_{l}_1"] = guinada(0.0, a, -0.05 * sg)
        G[f"pata_{l}_2"] = guinada(0.0, a + dobra + 0.16 * k * math.sin(f - 0.9), -0.05 * sg)
        G[f"pata_{l}_3"] = guinada(0.0, a + dobra * 1.5 + 0.24 * k * math.sin(f - 1.8), -0.05 * sg)


def _cabeca_fiapo(G, olhar, pescoco=0.0):
    """A cabeça aponta para onde `olhar` manda e o pescoço reparte o caminho desde o peito; pescoco: inclina para a frente."""
    for i, k in enumerate((0.15, 0.4, 0.65, 0.88)):
        G[f"pescoco_{i + 1}"] = Quaternion(X, pescoco * (0.4, 0.8, 1.0, 0.8)[i]) @ mistura_q(G["peito"], olhar, k)
    G["cabeca"] = olhar


def _orelhas_fiapo(P, d, e):
    P.gira("orelha_d", Z, -0.22 * d)
    P.gira("orelha_d", X, -0.12 * d)
    P.gira("orelha_e", Z, 0.22 * e)
    P.gira("orelha_e", X, -0.12 * e)


def anim_fiapo(arm):
    esq = Esqueleto(arm)
    declive = {"peito": 0.0}
    for n in FIAPO_VERT:
        d = arm.data.bones[n].tail_local - arm.data.bones[n].head_local
        declive[n] = math.atan2(d.z, d.y)
    declive[FIAPO_VERT[-2]] *= 1.05
    declive[FIAPO_VERT[-1]] *= 1.05
    das_caudas = lambda vezes, ganho: [Mola([f"cauda{k}_{j}" for j in (1, 2, 3, 4)], hz * vezes, 0.4, ganho) for k, hz in ((1, 1.7), (2, 1.5), (3, 1.9))]
    molas = [Mola([f"pata_{l}_{j}" for j in (2, 3)], 2.0, 0.35, 0.8) for l in "de"] + [Mola([f"orelha_{l}" for l in "de"], 3.2, 0.3, 1.2)]

    def pairar(t):
        """Parado no ar: corpo em S que ondula devagar, cabeça curiosa, caudas soltas e patas penduradas."""
        G = _corpo_fiapo(t, (0.05, 0.3), (0.03, 0.15), (0.03, 0.12), 0.85, curva=0.2)
        _caudas_fiapo(G, t, 0.3, 0.85, corre=0.1, abre=0.1 + 0.1 * onda(t, 1, 0.3))
        for n, x in ((FIAPO_VERT[-2], 0.12), (FIAPO_VERT[-1], 0.24)):  # garupa em pé, longe da terceira cauda
            G[n] = G[n] @ Quaternion(X, x)
        for j in range(4):
            G[f"cauda3_{j + 1}"] = Quaternion(X, -0.16) @ G[f"cauda3_{j + 1}"]
        _patas_fiapo(G, t, 0.05, 0.1)
        _cabeca_fiapo(G, guinada(0.1 * onda(t, 1, 0.1), 0.05 * onda(t, 1, 0.35), 0.06 * onda(t, 1, 0.55)), 0.05 + 0.05 * onda(t, 1, 0.2))
        return G

    def parado(t):
        P = pose_mundo(arm, pairar(t), {"raiz": (0.008 * onda(t, 1, 0.4), 0, 0.022 * onda(t, 1))})
        _orelhas_fiapo(P, pulso(t, 0.32, 0.06) + 0.7 * pulso(t, 0.42, 0.05), pulso(t, 0.72, 0.06))
        return P

    def andar(t):
        """Dragão chinês: a cabeça vai na frente quase parada, o S do corpo corre para trás e cresce até as caudas."""
        G = _corpo_fiapo(t, (0.12, 0.62), (0.1, 0.42), (0.06, 0.3), 0.95, estica=0.55, declive=declive)
        _caudas_fiapo(G, t, 0.34, 0.95, corre=1.0)
        G["peito"] = guinada(0.1 * math.cos(TAU * t), 0.1 + 0.04 * onda(t), 0.07 * onda(t))
        _patas_fiapo(G, t, 0.45, 0.75, 0.8)
        _cabeca_fiapo(G, guinada(0.03 * onda(t, 1, 0.2), 0.05 + 0.02 * onda(t, 1, 0.1), 0.04 * onda(t, 1, 0.5)), 0.4)
        P = pose_mundo(arm, G, {"raiz": (0, 0, 0)})
        _orelhas_fiapo(P, 0.7 + 0.2 * onda(t), 0.7 + 0.2 * onda(t, 1, 0.5))
        return P

    def gesto(t):
        """Persegue as próprias caudas: enrola o corpo num anel, dá uma volta inteira no lugar, desenrola com as três caudas
        abrindo em leque, cabeça erguida, e volta a pairar."""
        G = pairar(t)
        enrola = curva(t, [(0, 0), (0.05, -0.05), (0.3, 1), (0.46, 1), (0.68, 0), (1, 0)])
        volta = curva(t, [(0.03, 0), (0.7, 1), (1, 1)])
        leque = curva(t, [(0.44, 0), (0.68, 1.08), (0.74, 1), (0.84, 0.95), (1, 0)])
        treme = pulso(t, 0.76, 0.14) * onda(t, 7)
        for n in FIAPO_VERT + [f"cauda{k}_{j}" for k in (1, 2, 3) for j in (1, 2, 3, 4)]:  # o leque abre reto, dos dois lados igual
            G[n] = mistura_q(G[n], Quaternion(), 0.8 * min(1.0, leque))
        for i, nome in enumerate(["peito"] + FIAPO_VERT):
            c = i / len(FIAPO_VERT)
            G[nome] = guinada(-3.3 * c * enrola, 0.25 * enrola * math.sin(math.pi * c) + 0.35 * leque * c * c, 0.3 * enrola) @ G[nome]
        for k, lado in ((1, 1.3), (2, -0.12), (3, -1.05)):
            for j in range(4):
                n = f"cauda{k}_{j + 1}"
                G[n] = (guinada(-3.3 * enrola * (1 + 0.06 * j)) @ Quaternion(Y, (0.75 * leque + 0.05 * treme) * lado * (0.55, 1.0, 1.1, 1.1)[j])
                        @ Quaternion(X, (FIAPO_PAVAO[k][j] - FIAPO_MEIO * FIAPO_FITA[k][j]) * leque) @ G[n])
        ergue = pulso(t, 0.76, 0.2)
        olhar = guinada(0.35 * enrola, -0.22 * ergue + 0.1 * enrola, 0.25 * enrola + 0.12 * treme) @ G["cabeca"]
        _cabeca_fiapo(G, olhar, 0.05 + 0.3 * enrola - 0.2 * ergue)
        for l in "de":
            for j, q in ((1, 0.35), (2, 0.9), (3, 1.2)):
                G[f"pata_{l}_{j}"] = Quaternion(X, q * enrola - 0.12 * ergue * j) @ G[f"pata_{l}_{j}"]
        P = pose_mundo(arm, G)
        P.gira("raiz", Z, TAU * volta)
        P.move("raiz", (0.008 * onda(t, 1, 0.4), 0, 0.022 * onda(t) + 0.09 * pulso(t, 0.4, 0.38)))
        _orelhas_fiapo(P, 0.8 * enrola + 0.6 * treme, 0.8 * enrola - 0.6 * treme)
        return P

    def firmar(poses, ossos, quanto, meio=None):
        """O meio destes ossos fica no lugar e o resto é que mexe: devolve à raiz o que o balanço tirou dele."""
        lugar = []
        for po in poses:
            M = esq.fk(po)
            lugar.append(sum((M[n].translation for n in ossos), Vector()) / len(ossos))
        meio = meio or sum(lugar[:-1], Vector()) / (len(lugar) - 1)
        for po, p in zip(poses, lugar):
            po["raiz"][1] = po["raiz"][1] - l_arm(arm.pose.bones["raiz"], Vector([(a - b) * k for a, b, k in zip(p, meio, quanto)]))

    prontas = {}
    for acao, quadros, fn, laco in (("parado", 120, parado, True), ("andar", 38, andar, True), ("gesto", 90, gesto, False)):
        poses = [esq.pose(fn(0.0 if laco and f == quadros else f / quadros)) for f in range(quadros + 1)]
        if acao == "andar":  # a cabeça não sacode
            firmar(poses, ["cabeca"], (0.8, 0.8, 0.8))
        elif acao == "gesto":  # solto no ar, roda em volta do próprio meio, sem sair do lugar
            M = esq.fk(poses[0])
            firmar(poses, FIAPO_VERT, (1, 1, 0), sum((M[n].translation for n in FIAPO_VERT), Vector()) / len(FIAPO_VERT))
        aplicar_molas(esq, poses, das_caudas(*{"parado": (1.0, 0.9), "andar": (1.3, 0.7), "gesto": (2.0, 0.8)}[acao]) + molas, laco)
        if acao == "gesto":  # começa e termina exatamente no primeiro quadro do parado, já com o atraso das molas
            for f, po in enumerate(poses):
                k = suave(min(f, quadros - f) / 9)
                for n, (q, d) in prontas["parado"][0].items():
                    po[n] = [mistura_q(q, po[n][0], k), d.lerp(po[n][1], k)]
        prontas[acao] = poses
        amostrar_fluido(arm, acao, quadros, lambda t: Pose(), laco, esq=esq, cai=False, antes=lambda po, t, ps=poses, q=quadros: po.update(ps[round(t * q)]))


MASCOTES["kit_fiapo"] = {"rig": rig_fiapo, "pesos": pesos_fiapo, "ajuste": ajuste_fiapo, "anim": anim_fiapo}
