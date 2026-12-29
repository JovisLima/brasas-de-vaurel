# Pesos do Silêncio (chefe): quanto cada osso manda em cada ponto do modelo que veio (juntas_silencio.py), antes da pose do chefe.
# A malha é separada nas peças que o olho vê (pesos_regioes.separar_regioes); cada peça tem a sua regra, e as emendas são alisadas
# andando pela superfície. A pele da asa é uma casca de dois lados: o peso sai de um campo no plano (x, z) dela, igual para os
# dois, esticado reto de um dedo ao outro; no meio de cada gomo há um osso de "vela", que estufa a pele ou faz a prega do manto.
import numpy as np

from juntas_silencio import ASA, BRACO, CAUDA, FILA_TRONCO, LADOS_SIL, PERNA, ossos_silencio

NOMES_SIL = [o[0] for o in ossos_silencio()]
QUAL = {n: i for i, n in enumerate(NOMES_SIL)}


def degrau(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def ao_longo(p, pts):
    """Lugar de cada ponto ao longo da linha pts, em número de ossos (1,5 = meio do segundo), e a distância até ela."""
    pts = np.asarray(pts, float)
    onde, perto = np.zeros(len(p)), np.full(len(p), 1e9)
    for i, (a, b) in enumerate(zip(pts, pts[1:])):
        ab = b - a
        t = np.clip((p - a) @ ab / (ab @ ab), 0 if i else -1, 1 if i + 2 < len(pts) else 2)
        d = np.linalg.norm(a + np.outer(np.clip(t, 0, 1), ab) - p, axis=1)
        k = d < perto
        onde[k], perto[k] = (i + t)[k], d[k]
    return onde, perto


def corrente(s, nomes, W, k):
    """Peso macio ao longo de uma fila de ossos: cada ponto divide entre o osso dele e os dois vizinhos, sem quina."""
    n = len(nomes)
    s = np.clip(s, 0, n - 1e-6); i = s.astype(int); f = s - i
    ix = np.array([QUAL[o] for o in nomes])
    for j, w in ((i - 1, .5 * (1 - f) ** 2), (i, .5 + f * (1 - f)), (i + 1, .5 * f * f)):
        W[k, ix[np.clip(j, 0, n - 1)]] += w


def juntas(s, nomes, dobras):
    """[(osso, peso)] ao longo de um membro: um osso só, com a dobra em volta de cada junta: (lugar, meia largura)."""
    r, resta = [], np.ones(len(s))
    for o, (j, m) in zip(nomes, dobras):
        k = degrau(s, j - m, j + m)
        r.append((o, resta * (1 - k))); resta = resta * k
    return r + [(nomes[-1], resta)]


def sementes_silencio():
    S = {"tronco": [(0, -.03, .29), (0, .02, .26), (0, -.08, .21), (0, -.03, .205), (0, -.185, .25), (0, -.19, .35), (0, -.12, .36), (0, -.17, .40), (.03, -.17, .35), (-.03, -.17, .35), (.02, .09, .21), (.05, .14, .17),
                    (.2, .195, .115), (.35, .2, .09), (.44, .196, .04), (0, -.19, .32), (-.03, -.15, .41), (.005, -.17, .385), (-.035, -.135, .40)],
         "cabeca": [(0, -.2, .43), (.04, -.2, .43), (0, -.15, .47), (-.05, -.14, .50), (.03, -.12, .45), (.062, -.2, .40), (.056, -.2, .388), (.045, -.18, .41), (-.05, -.14, .46), (.03, -.16, .425)],
         "sino": [(0, -.21, .29), (.012, -.205, .29), (-.012, -.205, .29), (0, -.2, .305), (0, -.212, .283), (0, -.196, .285)]}
    for l, sg in LADOS_SIL:
        S["tronco"] += [(sg * x, y, z) for x, y, z in ((.05, -.05, .25), (.045, -.03, .27), (.04, .045, .225), (.03, -.175, .29), (.04, -.10, .345), (.035, -.03, .22), (.045, -.09, .25), (.05, -.08, .29))]
        for n, pts in (("braco_", BRACO[l]), ("perna_", PERNA[l])):
            q = [np.array(v) for v in pts]
            S[n + l] = [tuple(a + (b - a) * t) for i, (a, b) in enumerate(zip(q, q[1:])) for t in ((0, .35, .7) if i else (.5, .8))] + [tuple(q[-1])]
        S["asa_" + l] = [(sg * x, y, z) for x, z in ((.11, .325), (.14, .335), (.12, .28), (.09, .29), (.17, .30), (.25, .40), (.35, .44), (.36, .36), (.24, .47), (.45, .33), (.27, .30)) for y in (-.12, -.06)]
    return S


class CampoAsa:
    H, X0, Z0, NX, NZ = .004, .030, .176, 120, 92

    def __init__(self, tri, l):
        """tri: os triângulos da asa (n, 3, 3)."""
        rng = np.random.default_rng(3)
        b = rng.random((len(tri), 24, 2)); s = b.sum(2) > 1; b[s] = 1 - b[s]
        q = np.einsum("nki,nij->nkj", np.concatenate([1 - b.sum(2, keepdims=True), b], 2), tri).reshape(-1, 3)
        casa = np.zeros((self.NZ, self.NX), bool)
        i, j = self._casa(q); casa[np.clip(j, 0, self.NZ - 1), np.clip(i, 0, self.NX - 1)] = True
        A = ASA[l]
        P = lambda *v: [(abs(x), 0, z) for x, _, z in v]
        braco = [f"ombro_asa_{l}", f"asa_{l}_a", f"asa_{l}_b", f"punho_{l}"]
        self.nomes = ["peito"] + braco + [f"flanco_{l}", f"dedo4_{l}"] + [f"dedo{k}_{l}_{s_}" for k in "123" for s_ in "ab"] + [f"vela{k}_{l}" for k in "123"]
        ix = {n: i for i, n in enumerate(self.nomes)}
        zz, xx = np.mgrid[0:self.NZ, 0:self.NX] * self.H
        g = np.stack([xx + self.X0, 0 * xx, zz + self.Z0], -1).reshape(-1, 3)
        W = np.zeros((self.NZ * self.NX, len(self.nomes))); fixo = np.zeros(len(W), bool); viva = casa.reshape(-1)

        def linha(pts, raio, nomes, dobras):
            s_, d = ao_longo(g, pts)
            k = (d < raio) & viva
            W[k] = 0
            for o, w in juntas(s_, nomes, dobras):
                W[k, ix[o]] += w[k]
            fixo[k] = True
        linha(P(*A["flanco"]), .006, ["peito", f"flanco_{l}"], [(.35, .35)])
        linha(P(A["cotovelo"], *A["dedo4"][1:]), .007, [f"asa_{l}_a", f"dedo4_{l}"], [(.10, .14)])
        # a primeira falange nasce do punho; a dobra do meio é comprida, para o dedo curvar em vez de quebrar
        d1, d2, d3 = A["dedo1"], A["dedo2"], A["dedo3"]
        linha(P(A["no"], d1[0], d1[1], d1[2]), .008, [f"punho_{l}", f"dedo1_{l}_a", f"dedo1_{l}_b"], [(.45, .45), (2.0, .45)])
        linha(P(A["no"], d2[0], d2[1], d2[2], d2[3]), .008, [f"punho_{l}", f"dedo2_{l}_a", f"dedo2_{l}_b"], [(.45, .45), (2.0, .55)])
        linha(P(A["punho"], d3[0], d3[1], d3[2], d3[3]), .008, [f"punho_{l}", f"dedo3_{l}_a", f"dedo3_{l}_b"], [(.5, .5), (2.0, .55)])
        o, c = np.array(A["ombro"]), np.array(A["cotovelo"])
        linha(P((.030, 0, .312), A["ombro"], o + (c - o) * .22, c, A["punho"], A["no"]), .013, ["peito"] + braco, [(1.05, .75), (2.05, .8), (3.0, .22), (4.0, .30)])
        # onde a pele encosta no corpo ela é do corpo
        k = viva & (g[:, 0] < .064) & (g[:, 2] < .318); W[k] = 0; W[k, 0] = 1; fixo[k] = True
        W, fixo = W.reshape(self.NZ, self.NX, -1), fixo.reshape(self.NZ, self.NX)
        js, is_ = np.nonzero(fixo)
        for j, i in zip(*np.nonzero(casa & ~fixo)):  # começa do osso mais perto e relaxa até a pele ficar esticada
            q = int(np.argmin((js - j) ** 2 + (is_ - i) ** 2)); W[j, i] = W[js[q], is_[q]]
        solto, cheio = casa & ~fixo, casa.astype(float)[..., None]
        n = np.zeros((self.NZ, self.NX, 1)); n[1:] += cheio[:-1]; n[:-1] += cheio[1:]; n[:, 1:] += cheio[:, :-1]; n[:, :-1] += cheio[:, 1:]
        for volta in range(1206):
            soma, c = np.zeros_like(W), W * cheio
            soma[1:] += c[:-1]; soma[:-1] += c[1:]; soma[:, 1:] += c[:, :-1]; soma[:, :-1] += c[:, 1:]
            novo = soma / np.maximum(n, 1)
            onde = solto if volta < 1200 else casa  # as últimas voltas amaciam também a beira dos ossos
            W[onde] = novo[onde]
        # as velas: peso máximo no meio do gomo, zero em cima dos dedos e perto do punho
        junta = lambda ns: W[..., [ix[n] for n in ns]].sum(2)
        f1, f2, f3 = (junta([f"dedo{k}_{l}_a", f"dedo{k}_{l}_b"]) for k in "123"); f4 = junta([f"dedo4_{l}"])
        rampa = degrau(np.hypot(xx + self.X0 - .225, zz + self.Z0 - .455), .05, .15)
        for k, a, b in (("1", f1, f2), ("2", f2, f3), ("3", f3, f4)):
            v = .8 * 4 * a * b * rampa
            W *= (1 - v)[..., None]; W[..., ix[f"vela{k}_{l}"]] = v
        self.W, self.casa = W, casa

    def _casa(self, p):
        return np.round((np.abs(p[:, 0]) - self.X0) / self.H).astype(int), np.round((p[:, 2] - self.Z0) / self.H).astype(int)

    def __call__(self, p):
        fx, fz = (np.abs(p[:, 0]) - self.X0) / self.H, (p[:, 2] - self.Z0) / self.H
        i, j = np.floor(fx).astype(int), np.floor(fz).astype(int)
        w, t = np.zeros((len(p), len(self.nomes))), np.zeros(len(p))
        for dj in (0, 1):
            for di in (0, 1):
                a, b = np.clip(i + di, 0, self.NX - 1), np.clip(j + dj, 0, self.NZ - 1)
                k = np.abs(1 - di - (fx - i)) * np.abs(1 - dj - (fz - j)) * self.casa[b, a]
                w += k[:, None] * self.W[b, a]; t += k
        fora = np.nonzero(t < 1e-6)[0]
        js, is_ = np.nonzero(self.casa)
        for q in fora:
            m = int(np.argmin((js - fz[q]) ** 2 + (is_ - fx[q]) ** 2)); w[q], t[q] = self.W[js[m], is_[m]], 1
        return w / t[:, None]


def pesos_silencio(p, f, peca, nomes):
    """p: pontos da malha leve; f: triângulos; peca: de que peça é cada face (número em `nomes`). Devolve pontos x ossos."""
    n = len(p)
    votos = np.zeros((n, len(nomes)), np.int32)
    for k in range(3):
        np.add.at(votos, (f[:, k], peca), 1)
    de = votos.argmax(1)
    W = np.zeros((n, len(NOMES_SIL)), np.float32)
    ar = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1), axis=0)
    a, b = np.r_[ar[:, 0], ar[:, 1]], np.r_[ar[:, 1], ar[:, 0]]
    grau = np.maximum(np.bincount(a, minlength=n), 1)
    media = lambda v: np.bincount(a, v[b], n) / grau

    do = lambda nome: np.nonzero(de == nomes.index(nome))[0]
    fila = [np.array(q) for q in CAUDA[::-1]] + [np.array(q) for _, q in FILA_TRONCO[1:]] + [np.array((.03, -.20, .45))]
    nome_fila = ["cauda_" + c for c in "hgfedcba"] + [o for o, _ in FILA_TRONCO]
    s, _ = ao_longo(p, fila)
    for _ in range(6):  # espinho longe do eixo cai em dois ossos: o lugar é alisado pela superfície
        s = media(s)
    k = np.r_[do("tronco"), do("cabeca")]; corrente(s[k], nome_fila, W, k)
    W[do("sino"), QUAL["sino"]] = 1
    for l, _ in LADOS_SIL:
        for peca_, pts, ns, dobras, raiz in (("braco_", BRACO[l], ("braco_%s_a", "braco_%s_b", "mao_%s", "dedos_%s"), ((1.0, .24), (2.0, .22), (3.0, .30)), (-.30, .45)),
                                             ("perna_", PERNA[l], ("perna_%s_a", "perna_%s_b", "perna_%s_c", "pe_%s"), ((1.0, .30), (2.0, .24), (3.0, .22)), (-.20, .60))):
            k = do(peca_ + l); t, _ = ao_longo(p[k], pts)
            q = degrau(t, *raiz)
            for o, w in juntas(t, [x % l for x in ns], dobras):
                W[k, QUAL[o]] += w * q
            Y = np.zeros((len(k), len(NOMES_SIL)), np.float32); corrente(s[k], nome_fila, Y, np.arange(len(k)))
            W[k] += Y * (1 - q)[:, None]
        k = do("asa_" + l)
        campo = CampoAsa(p[f[peca == nomes.index("asa_" + l)]].astype(float), l)
        W[np.ix_(k, [QUAL[o] for o in campo.nomes])] = campo(p[k].astype(float))
    # emendas: alisar pela superfície só perto delas, e na pele da asa só junto do corpo
    beira = (de[a] != de[b]) & (de[a] != nomes.index("cabeca")) & (de[b] != nomes.index("cabeca"))
    beira = beira.astype(float)
    perto = np.minimum(np.bincount(a, beira, n), 1)
    for _ in range(9):
        perto = np.maximum(perto, np.maximum.reduceat(perto[b][np.argsort(a, kind="stable")], np.r_[0, np.cumsum(np.bincount(a, minlength=n))[:-1]]) - .1)
    perto *= (de != nomes.index("sino")) & (de != nomes.index("cabeca"))
    asa = np.isin(de, [nomes.index("asa_d"), nomes.index("asa_e")])
    perto *= np.where(asa, 1 - degrau(np.abs(p[:, 0]), .064, .085), 1)
    perto = degrau(perto, 0, .8)
    ativo = np.nonzero(perto > 0)[0]
    colunas = np.nonzero(W[ativo].any(0))[0]
    for _ in range(26):
        N = np.stack([media(W[:, c])[ativo] for c in colunas], 1)
        W[np.ix_(ativo, colunas)] += (N - W[np.ix_(ativo, colunas)]) * perto[ativo, None]
    return W / W.sum(1, keepdims=True), de


def quatro_ossos(W):
    """Quatro ossos por ponto no jogo: o quinto sai aos poucos, sem degrau na pele."""
    corta = np.partition(W, -5, axis=1)[:, -5]
    W = np.maximum(0, W - corta[:, None])
    return W / W.sum(1, keepdims=True)
