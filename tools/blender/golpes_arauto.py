# Arauto de Ferrugem: passada, golpes, fúria e morte (esqueleto e medidas em chefes/rig_arauto.py; 11,0 m por unidade, 1,9 m/s).
#
# Uma armadura vazia que abre cortejo: marcha solene, o pé crava, tudo o que é ferro para junto com ele. O que dá vida é o que
# está PENDURADO: os sinos do cinto, as sinetas do tambor, o badalo dentro do sino da maça, as saias e as abas da capa balançam
# de verdade (pêndulos com o peso e o tamanho deles, que batem nas coxas e no sino do peito e não os atravessam).
# O braço da maça não é escrito: escreve-se por onde o cabo passa, e o braço inteiro se resolve atrás dele (BracoNoCabo).
# Quadros e pancadas são os do kit "arauto" em scripts/golpes_colossos.gd; as peças de cada golpe, em scripts/vfx_golpes/arauto.gd.
# O sino da maça sai do cabo por uma corrente (osso "sino"); os elos são desenhados no jogo, por scripts/corrente_arauto.gd.
BASE_ARA = {"quadril.z": -0.010, "coluna.frente": 0.03, "peito.frente": 0.02, "braco_d.abre": 0.06, "braco_d.cotovelo": 0.22, "braco_d.frente": 0.10}
# onde a mão segura o cabo e para onde ele aponta, junto do peito em repouso: sino baixo, à frente e por fora da perna
GUARDA_ARA = ((-0.345, 0.012, 0.397), (0.02, -0.90, -0.43))
TROMBAS_ARA = tuple(f"tromba_{i}" for i in range(1, 7))
VER_MACA = bool(os.environ.get("VER_MACA"))  # escreve em que quadros a maça entra no corpo ou no chão, e o que o braço sofre


# ================================================================ contas de giro (vetores e matrizes do numpy)

def _un(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def _gira(eixo, ang):
    """Giro de `ang` em volta de `eixo` (vetor de tamanho 1); os dois podem vir em lote."""
    ang = np.asarray(ang, float)
    x, y, z = np.moveaxis(np.broadcast_to(eixo, (*ang.shape, 3)), -1, 0)
    c, s = np.cos(ang), np.sin(ang)
    k = 1 - c
    return np.stack([c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s,
                     z * x * k - y * s, z * y * k + x * s, c + z * z * k], -1).reshape(*ang.shape, 3, 3)


def _leva(a, b):
    """O menor giro que leva `a` até `b`."""
    v = np.cross(a, b)
    s = np.linalg.norm(v)
    if s < 1e-9:
        v = np.cross(a, (1.0, 0, 0) if abs(a[0]) < 0.9 else (0, 1.0, 0))
    return _gira(_un(v), math.atan2(s, float(np.dot(a, b))))


def _quadro_do_cabo(d, n):
    """Três eixos: `d`, `n` (perpendicular a ele) e o que falta, em colunas."""
    return np.stack([d, n, np.cross(d, n)], -1)


def _mat(M):
    return np.array(M)


def _trilho(f, quadros, V, modos):
    """Curva que passa pelos pontos V. Modo de cada um: 's' para nele; 'c' passa por ele sem parar; 'b' chega acelerando e para
    seco; 'f' sai correndo do anterior e assenta; 'l' em linha reta."""
    if f <= quadros[0]:
        return V[0]
    if f >= quadros[-1]:
        return V[-1]
    i = next(k for k in range(len(quadros) - 1) if f <= quadros[k + 1])

    def passa(k):
        if modos[k] != 'c' or k in (0, len(quadros) - 1):
            return np.zeros(3)
        a, b = quadros[k] - quadros[k - 1], quadros[k + 1] - quadros[k]
        return ((V[k] - V[k - 1]) / a * b + (V[k + 1] - V[k]) / b * a) / (a + b)
    t = quadros[i + 1] - quadros[i]
    reta, m = (V[i + 1] - V[i]) / t, modos[i + 1]
    sai = reta * (2.4 if m == 'f' else 1.0) if m in 'fl' else passa(i)
    chega = reta * (2.2 if m == 'b' else 1.0) if m in 'bl' else passa(i + 1)
    s = (f - quadros[i]) / t
    return (2 * s ** 3 - 3 * s ** 2 + 1) * V[i] + (s ** 3 - 2 * s ** 2 + s) * t * sai + (3 * s ** 2 - 2 * s ** 3) * V[i + 1] + (s ** 3 - s ** 2) * t * chega


# ================================================================ o braço atrás do cabo

class BracoNoCabo:
    """Acha a pose do braço que segura o cabo. Quem manda é o cabo: onde a mão o segura e para onde ele aponta, em cada quadro.
    Sobram dois giros, o da mão em volta do cabo e o do cotovelo em volta da linha do ombro ao punho; entre todas as saídas do
    clipe inteiro fica a que menos quebra o punho e torce o antebraço, com o cotovelo para fora, sem entrar no sino do peito e
    sem trancos de um quadro para o outro."""
    N = 24          # quantos ângulos experimenta em cada giro
    QUEBRA = 0.90   # daqui em diante o cabo cede em vez do punho, rad

    def __init__(self, esq, l, cede=True):
        self.esq, self.l, self.cede = esq, l, cede
        self.ossos = (f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}")
        lado = np.array((1.0 if l == "d" else -1.0, 1, 1))
        vira = np.array((-1.0 if l == "d" else 1.0, 1, 1))
        self.S0, self.E0, self.W0 = (np.array(_ARA["JUNTAS_ARAUTO"][n]) * lado for n in ("ombro", "cotovelo", "pulso"))
        self.G0, self.u0 = np.array(MACA_MAO) * vira, _un(np.array(MACA_RUMO) * vira)
        self.L1, self.L2 = np.linalg.norm(self.E0 - self.S0), np.linalg.norm(self.W0 - self.E0)
        self.maior, self.menor = 0.993 * (self.L1 + self.L2), 0.118
        self.sobe0, self.vai0 = _un(self.E0 - self.S0), _un(self.W0 - self.E0)
        self.n0 = _un(np.cross(self.E0 - self.S0, self.W0 - self.E0))
        self.p0 = _un(np.cross(self.u0, self.vai0))                      # marca a mão: de lado, em relação ao cabo e ao antebraço
        self.gosta = _un((0.55 * lado[0], 0.35, -0.75))                   # para onde o cotovelo aponta quando pode

    def contas(self, S, W, e):
        """Do ombro, do punho e do lado do cotovelo: (cotovelo, giro do braço, giro do antebraço sem torcer, quanto falta)."""
        a = W - S
        d = np.linalg.norm(a, axis=-1, keepdims=True)
        a = a / d
        dd = np.clip(d, self.menor, self.maior)
        x = (self.L1 ** 2 - self.L2 ** 2 + dd ** 2) / (2 * dd)
        E = S + a * x + e * np.sqrt(np.maximum(0, self.L1 ** 2 - x ** 2))
        n = np.cross(e, a)
        sobe, vai = _un(E - S), _un(S + a * dd - E)
        Ra = _quadro_do_cabo(sobe, n) @ _quadro_do_cabo(self.sobe0, self.n0).T
        Rf = _quadro_do_cabo(vai, n) @ _quadro_do_cabo(self.vai0, self.n0).T
        return E, Ra, Rf, (d - dd)[..., 0]

    def sofre(self, Rf, R):
        """(quanto o punho quebra, quanto o antebraço torce), em rad."""
        Q = np.swapaxes(Rf, -1, -2) @ R
        quebra = np.arccos(np.clip(np.einsum("i,...ij,j->...", self.vai0, Q, self.vai0), -1, 1))
        ax = np.stack([Q[..., 2, 1] - Q[..., 1, 2], Q[..., 0, 2] - Q[..., 2, 0], Q[..., 1, 0] - Q[..., 0, 1]], -1)
        return quebra, 2 * np.arctan2(ax @ self.vai0, 1 + np.trace(Q, axis1=-2, axis2=-1))

    def resolver(self, Ms, G, u, laco):
        """-> por quadro: (giro do braço, do antebraço, da mão). G e u: o cabo, por quadro. Onde o braço não chega ou o punho
        quebraria, é o cabo que cede um pouco: self.cabo fica com ele como saiu."""
        n, N = len(Ms), self.N
        S = np.array([[*M[self.ossos[0]].translation] for M in Ms])
        D = np.array([_mat(M["peito"] @ self.esq.rep["peito"].inverted()) for M in Ms])
        ang = np.arange(N) * TAU / N
        T, voltas = [], (3 if laco else 1)
        custo, volta_de, cotovelos = None, [], None
        guarda = []
        for q in range(n * voltas):
            t = q % n
            T.append(_leva(u[t - 1] if q else self.u0, u[t]) @ (T[-1] if q else np.eye(3)))
            R = _gira(u[t], ang) @ T[-1]
            W = G[t] - R @ (self.G0 - self.W0)
            a = _un(W - S[t])
            quer = D[t][:3, :3] @ self.gosta
            e1 = np.cross(a, quer); e1 = _un(np.cross(e1, a) + 1e-9)
            e = np.cos(ang)[None, :, None] * e1[:, None] + np.sin(ang)[None, :, None] * np.cross(a, e1)[:, None]
            E, _Ra, Rf, falta = self.contas(S[t], W[:, None], e)
            quebra, torce = self.sofre(Rf, R[:, None])
            c = (quebra / 0.62) ** 2 + 14 * np.maximum(0, quebra - 0.72) ** 2 + 0.35 * (torce / 1.2) ** 2 + 10 * np.maximum(0, np.abs(torce) - 1.75) ** 2
            c = c + 0.55 * (1 - e @ quer) + (falta / 0.03) ** 2
            # antebraço, cotovelo e mão fora do sino do peito, do elmo e do tambor
            for k, grosso in ((0.0, 0.040), (0.45, 0.046), (1.0, 0.040)):
                c = c + (np.maximum(0, _entra_no_corpo(D[t], E * (1 - k) + W[:, None] * k, grosso + 0.012)) / 0.016) ** 2
            c, E = c.reshape(-1), E.reshape(-1, 3)
            guarda.append((R, W, e))
            if q == 0:
                custo = c
            else:
                longe = np.maximum(0, (cotovelos ** 2).sum(1)[:, None] + (E ** 2).sum(1)[None] - 2 * cotovelos @ E.T)
                gira = (ang[:, None] - ang[None] + math.pi) % TAU - math.pi
                passo = custo[:, None] + 90 * longe + 1.1 * np.repeat(np.repeat(gira ** 2, N, 0), N, 1)
                volta_de.append(passo.argmin(0))
                custo = passo.min(0) + c
            cotovelos = E
        k, caminho = int(custo.argmin()), []
        for v in reversed([np.zeros(N * N, int)] + volta_de):
            caminho.append(k)
            k = v[k]
        caminho = caminho[::-1][n:2 * n] if laco else caminho[::-1]
        ini = n if laco else 0
        lado = np.array([guarda[ini + t][0][k // N] @ self.p0 for t, k in enumerate(caminho)])
        coto = np.array([guarda[ini + t][2][k // N, k % N] for t, k in enumerate(caminho)])
        # os 24 ângulos viram um caminho liso
        quais = np.arange(n)[:, None] + np.arange(-6, 7)
        quais = quais % n if laco else np.clip(quais, 0, n - 1)
        g = np.exp(-0.5 * (np.arange(-6, 7) / 2.0) ** 2)
        lisa = lambda v: np.einsum("tk...,k->t...", v[quais], g / g.sum())
        lado, coto = lisa(lado), lisa(coto)
        for volta in range(5):
            lado = _un(lado - u * (lado * u).sum(1, keepdims=True))
            R = _quadro_do_cabo(u, lado) @ _quadro_do_cabo(self.u0, self.p0).T
            W = G - np.einsum("tij,j->ti", R, self.G0 - self.W0)
            a = _un(W - S)
            coto = _un(coto - a * (coto * a).sum(1, keepdims=True))
            _E, Ra, Rf, falta = self.contas(S, W, coto)
            quebra, torce = self.sofre(Rf, R)
            if volta == 4 or not self.cede:
                break
            G = G - a * lisa(np.maximum(falta, 0)[quais][:, 5:8].max(1))[:, None]
            passou = lisa(np.maximum(0, quebra - self.QUEBRA)[quais][:, 5:8].max(1))
            vai, quer = R @ self.vai0, Rf @ self.vai0
            for t in np.nonzero(passou > 1e-3)[0]:
                endireita = _gira(_un(np.cross(vai[t], quer[t]) + 1e-9), min(0.8 * passou[t], quebra[t]))
                u[t], lado[t] = endireita @ u[t], endireita @ lado[t]
        self.medidas, self.cabo = (quebra, torce, falta), (G, u)
        return Ra, Rf @ _gira(self.vai0, 0.9 * torce), R


def _entra_no_corpo(D, p, folga):
    """Quanto cada ponto (no mundo) está dentro do sino do peito, do elmo ou do tambor das trombetas, com `folga` em volta."""
    p = (p - D[:3, 3]) @ D[:3, :3]
    r = np.hypot(p[..., 0], p[..., 1] - _ARA["MEIO_SINO"])
    z = p[..., 2]
    perfil = np.interp(z, *_PERFIL_ARA)
    x, y, zt, raio, comp = _ARA["TAMBOR"]
    fora = np.maximum(np.abs(p[..., 0]) - comp / 2, 0)
    return np.maximum(perfil + folga - r, np.where(z > 0.70, raio + folga - np.sqrt((p[..., 1] - y) ** 2 + (z - zt) ** 2 + fora ** 2), -1.0))


# raio do que está em volta do eixo do tronco, por altura: o sino do peito, a gola e o elmo
_PERFIL_ARA = np.array([(0.42, -1.0), (0.445, 0.12), *zip(*_ARA["RAIO_SINO"]), (0.80, 0.075), (0.88, 0.098), (0.97, 0.090), (1.02, 0.03), (1.05, -1.0)]).T


def _por_giro(esq, po, M, osso, R):
    """Põe o osso com o giro R (do repouso até agora, no mundo) e devolve a matriz dele a M."""
    pai = (M[esq.pai[osso]] @ esq.loc[osso]).to_quaternion()
    quer = (Matrix(R.tolist()) @ esq.rep[osso].to_3x3()).to_quaternion()
    po[osso][0] = pai.inverted() @ quer
    M[osso] = esq.matriz(po, osso, M)


def _giro_de(esq, M, osso):
    return _mat((M[osso] @ esq.rep[osso].inverted()).to_3x3())


# ================================================================ o que pende

G_ARA = 9.8 * 1.35 / M_ARA      # um pouco mais que a gravidade de verdade: em bicho de 11 m a queda parecia em câmera lenta


def _pende(anc, comps, laco, ar=0.8, duro=0.0, molde=None, limita=None):
    """Um fio de elos `comps` preso em `anc` (por quadro): onde fica a ponta de cada elo (quadro, elo, xyz). `molde`: onde cada ponta
    estaria se fosse dura, e `duro` (1/s) quanto ela volta para lá. limita(quadro, pontos): tira os pontos de dentro do que é sólido."""
    n, sub = len(anc), 8
    dt = 1.0 / FPS / sub
    if molde is None:
        molde = anc[:, None] + np.cumsum(comps)[None, :, None] * np.array((0, 0, -1.0))
    x, v = molde[0].copy(), np.zeros((len(comps), 3))
    r = np.zeros((n, len(comps), 3))
    volta = 1 - math.exp(-duro * dt)
    for q in range((n * 3) if laco else n + 12):
        i = q % n if laco else max(0, q - 12)                  # antes de começar, assenta no primeiro quadro
        ant = (i - 1) % n if laco else max(0, i - 1) if q > 12 else 0
        for k in range(sub):
            s = (k + 1) / sub
            v = (v + np.array((0, 0, -G_ARA)) * dt) * math.exp(-ar * dt)
            novo = x + v * dt
            if duro:
                novo += (molde[ant] + (molde[i] - molde[ant]) * s - novo) * volta
            pe = anc[ant] + (anc[i] - anc[ant]) * s
            for _ in range(2):
                if limita:
                    novo = limita(i, novo)
                p = pe
                for j, c in enumerate(comps):
                    d = novo[j] - p
                    novo[j] = p + d * (c / max(1e-9, math.sqrt(d @ d)))
                    p = novo[j]
            v = (novo - x) / dt
            x = novo
        r[i] = x
    return r


def _fora_da_capsula(p, a, b, raio):
    """Empurra os pontos para fora da barra de `a` até `b`."""
    d = b - a
    k = np.clip((p - a) @ d / (d @ d), 0, 1)
    w = p - (a + k[:, None] * d)
    r = np.linalg.norm(w, axis=1)
    m = r < raio
    if m.any():
        p = p.copy()
        p[m] += w[m] * ((raio - r[m]) / np.maximum(r[m], 1e-9))[:, None]
    return p


def _aponta(esq, po, M, osso, alvo):
    """Gira o osso para a ponta dele ficar no rumo de `alvo`."""
    h = M[osso].translation
    esq.gira_mundo(po, M, osso, (esq.ponta(M, osso) - h).rotation_difference(Vector(alvo) - h))
    M[osso] = esq.matriz(po, osso, M)


def soltos_arauto(esq):
    """A última passada sobre cada clipe, com os pés já no lugar: o braço vai atrás do cabo e tudo o que pende balança."""
    bracos = {"e": BracoNoCabo(esq, "e"), "d": BracoNoCabo(esq, "d", False)}
    rumo = _un(_ARA["mao_aberta"]()[4])
    comps = lambda ossos: [esq.comp[o] for o in ossos]

    def meia_dobra(po, M, osso, de, ate, k=0.5):
        """Roda de junta: fica no meio do caminho entre os dois ossos."""
        A, B = _giro_de(esq, M, de), _giro_de(esq, M, ate)
        q = Quaternion().slerp(Matrix((A.T @ B).tolist()).to_quaternion(), k)
        _por_giro(esq, po, M, osso, A @ _mat(q.to_matrix()))

    def soltar(poses, laco):
        g, n = esq.golpe, len(poses) - (1 if laco else 0)
        Ms = [esq.fk(po) for po in poses[:n]]
        # ---- os braços e o cabo
        braco = bracos["e"]
        por = {"e": braco.resolver(Ms, *g.cabo(esq, Ms), laco)}
        G, u = braco.cabo
        if VER_MACA:
            relatorio(esq, g, Ms, G, u, braco.medidas)
        pega = [0.0] * n
        if g.mao:
            onde, peso = g.mao
            pega = [tr(f, peso) for f in range(n)]
            t = np.array([tr(f, onde) for f in range(n)])[:, None] if isinstance(onde, list) else onde
            por["d"] = bracos["d"].resolver(Ms, G + u * t, u, laco)
            if VER_MACA:
                k = np.array(pega) > 0.98
                q_, t_, f_ = (np.abs(v[k]).max() if k.any() else 0.0 for v in bracos["d"].medidas)
                print("    mão esquerda no cabo: punho %.0f graus, antebraço %.0f, falta %.3f" % (math.degrees(q_), math.degrees(t_), f_))
        for f in range(n):
            po, M = poses[f], Ms[f]
            for l, giros in por.items():
                k = 1.0 if l == "e" else pega[f]
                if k <= 0.001:
                    continue
                soltas = [po[o][0].copy() for o in bracos[l].ossos]
                for o, R in zip(bracos[l].ossos, giros):
                    _por_giro(esq, po, M, o, R[f])
                if k < 0.999:
                    for o, q in zip(bracos[l].ossos, soltas):
                        po[o][0] = mistura_q(q, po[o][0], k)
            k = max(pega[f], g.fecha(f))
            for o, a in (("dedos_d", -0.42), ("pontas_d", -1.32), ("polegar_d", -0.35)):
                q = Quaternion(Vector(rumo), a * k)
                r = esq.rep[o].to_quaternion()
                po[o][0] = r.inverted() @ q @ r
            M = Ms[f] = esq.fk(po)
            # ---- o que segue o corpo: rodas das juntas e o ombro da capa atrás do braço
            for l in "de":
                meia_dobra(po, M, f"joelho_{l}", f"perna_{l}_a", f"perna_{l}_b")
                meia_dobra(po, M, f"roda_{l}", f"braco_{l}_a", f"braco_{l}_b")
                A, B = _giro_de(esq, M, f"clavicula_{l}"), _giro_de(esq, M, f"braco_{l}_a")
                q = Matrix((A.T @ B).tolist()).to_quaternion()
                q = q if q.w >= 0 else -q
                if q.angle > 1e-4:
                    q = Quaternion(q.axis, 0.95 * (1 - math.exp(-0.62 * q.angle / 0.95)))
                _por_giro(esq, po, M, f"manto_{l}", A @ _mat(q.to_matrix()))
            g.por_o_sino(esq, po, M, f)
            Ms[f] = esq.fk(po)
        pender(poses[:n], Ms, laco)
        if laco:
            poses[n] = {o: [v[0].copy(), v[1].copy()] for o, v in poses[0].items()}

    def pender(poses, Ms, laco):
        n = len(poses)
        junta = lambda o: np.array([[*M[o].translation] for M in Ms])
        ponta = lambda o: np.array([[*esq.ponta(M, o)] for M in Ms])
        D = np.array([_mat(M["peito"] @ esq.rep["peito"].inverted()) for M in Ms])
        pernas_ = [(junta(f"perna_{l}_a"), junta(f"perna_{l}_b"), junta(f"pe_{l}")) for l in "de"]

        def nas_pernas(folga):
            def limita(f, p):
                for h, j, t in pernas_:
                    p = _fora_da_capsula(p, h[f], j[f], 0.050 + folga)
                    p = _fora_da_capsula(p, j[f], t[f], 0.046 + folga)
                return p
            return limita

        def no_tronco(folga):
            def limita(f, p):
                e = _entra_no_corpo(D[f], p, folga)
                if (e > 0).any():
                    q = (p - D[f][:3, 3]) @ D[f][:3, :3]
                    v = q - np.array((0, _ARA["MEIO_SINO"], 0)); v[:, 2] = 0
                    p = p + (_un(v) * np.maximum(e, 0)[:, None]) @ D[f][:3, :3].T
                return p
            return limita

        def no_cone(eixo, pe, meia):
            """O badalo só vai até a parede do sino."""
            c, s = math.cos(meia), math.sin(meia)

            def limita(f, p):
                w = p[0] - pe[f]
                a, d = eixo[f], math.sqrt(w @ w)
                if w @ a < c * d:
                    fora = w - a * (w @ a)
                    p = np.array([pe[f] + d * (a * c + fora / max(1e-9, math.sqrt(fora @ fora)) * s)])
                return p
            return limita

        def por(ossos, r):
            for f in range(n):
                for o, alvo in zip(ossos, r[f]):
                    M = Ms[f]
                    M[o] = esq.matriz(poses[f], o, M)
                    _aponta(esq, poses[f], M, o, alvo)

        for l in "de":
            o = f"sininho_{l}"
            por([o], _pende(junta(o), comps([o]), laco, 0.9, limita=nas_pernas(0.034)))
            o = f"sineta_{l}"
            por([o], _pende(junta(o), comps([o]), laco, 0.7, limita=no_tronco(0.034)))
            pano = [f"saia_t_{l}_a", f"saia_t_{l}_b"]
            por(pano, _pende(junta(pano[0]), comps(pano), laco, 2.2, 5.0, np.stack([ponta(o) for o in pano], 1), nas_pernas(0.010)))
            o = f"aba_{l}"
            por([o], _pende(junta(o), comps([o]), laco, 2.6, 4.0, ponta(o)[:, None], no_tronco(0.012)))
        pano = ["saia_f_a", "saia_f_b", "saia_f_c"]
        por(pano, _pende(junta(pano[0]), comps(pano), laco, 2.2, 5.0, np.stack([ponta(o) for o in pano], 1), nas_pernas(0.010)))
        eixo = _un(ponta("sino") - junta("sino"))
        por(["badalo"], _pende(junta("badalo"), comps(["badalo"]), laco, 0.5, limita=no_cone(eixo, junta("badalo"), 0.30)))
    return soltar


# ================================================================ conferência: a maça não entra em nada

def _solidos(esq, M):
    """[(nome, a, b, raio em a, raio em b)] do que a maça não pode atravessar, na pose M."""
    P = lambda o, p: np.array([*(M[o] @ esq.rep[o].inverted() @ Vector(p))])
    r = []
    for l, sg in LADOS:
        h, j, t = (np.array([*M[o].translation]) for o in (f"perna_{l}_a", f"perna_{l}_b", f"pe_{l}"))
        r += [("coxa_" + l, h, j, 0.055, 0.050), ("canela_" + l, j, t, 0.050, 0.045), ("pe_" + l, t, np.array([*esq.ponta(M, f"pe_{l}")]), 0.045, 0.040)]
    for i in range(6):
        pts, boca = _ARA["tromba"](i), _ARA["TROMBAS_ARAUTO"][i][3]
        w = [P(f"tromba_{i + 1}", p) for p in pts]
        for k in range(len(w) - 1):
            r.append((f"tromba_{i + 1}", w[k], w[k + 1], 0.016 + 0.004 * k, boca * 0.8 if k == len(w) - 2 and boca else 0.02 + 0.004 * k))
    return r


def relatorio(esq, g, Ms, G, u, medidas):
    quebra, torce, falta = medidas
    n = len(Ms)
    print("  maça: punho até %.0f graus (q%d), antebraço %.0f (q%d), falta %.3f (q%d)" % (math.degrees(quebra.max()), quebra.argmax(), math.degrees(np.abs(torce).max()), np.abs(torce).argmax(), falta.max(), falta.argmax()))
    print("    punho por quadro:", " ".join("%d:%.0f" % (f, math.degrees(quebra[f])) + ("!%.0f" % (falta[f] * 1000) if falta[f] > 0.012 else "") for f in range(0, n, 1) if quebra[f] > 0.9 or falta[f] > 0.012))
    # o cabo e o sino como bolas ao longo do eixo: (distância da mão, raio)
    bolas = [(-0.12, 0.014), (-0.07, 0.014), (0.10, 0.014), (0.15, 0.02), (0.205, 0.045), (0.245, 0.058), (0.285, 0.070), (0.320, 0.084)]
    bate = {}
    for f in range(n):
        solto = g.sino and tr(f, g.sino[1]) > 0.02
        c = np.array([G[f] + u[f] * t for t, _ in bolas])
        raios = np.array([b for _, b in bolas])
        if solto:
            c, raios = c[:4], raios[:4]
        D = _mat(Ms[f]["peito"] @ esq.rep["peito"].inverted())
        dentro = _entra_no_corpo(D, c, 0.0) + raios
        bate.setdefault("tronco", []).append((dentro.max(), f))
        for nome, a, b, ra, rb in _solidos(esq, Ms[f]):
            d = b - a
            k = np.clip((c - a) @ d / (d @ d), 0, 1)
            longe = np.linalg.norm(c - (a + k[:, None] * d), axis=1)
            bate.setdefault(nome, []).append(((ra + (rb - ra) * k + raios - longe).max(), f))
        if not solto:
            m, r = G[f] + u[f] * _ARA["MACA_BOCA"], _ARA["SINO_RAIO"]
            bate.setdefault("chao", []).append((-(m[2] - r * math.sqrt(max(0.0, 1 - u[f][2] ** 2))), f))
    ruins = {k: (max(v), sorted(f for x, f in v if x > 0.012)) for k, v in bate.items()}
    for k, ((x, f), qs) in ruins.items():
        if x > 0.012:
            print("    BATE em %s: %.3f no quadro %d (quadros %d a %d)" % (k, x, f, qs[0], qs[-1]))


# ================================================================ os golpes: classe

class GolpeArauto(Queda):
    """maca: [(quadro, onde a mão segura o cabo, para onde ele aponta[, modo[, junto de]])]; modos de _trilho; junto de "peito" (o
    padrão), de outro osso, ou "" (no mundo). mao: (a que distância da outra a mão esquerda pega o cabo, [(quadro, 0 a 1)]).
    sino: (caminho, peso[, boca[, mira]]) do sino solto na corrente. caminho(f, ponta do cabo) diz onde está o gargalo; peso 0 =
    encaixado no cabo; boca: para onde ela aponta (sem isso, no rumo da corrente); mira: quanto o cabo aponta para o sino."""

    def __init__(self, *a, maca=None, mao=None, sino=None, **k):
        super().__init__(*a, **k)
        self.maca, self.mao, self.sino = maca or [(0, *GUARDA_ARA)], mao, sino

    def _igual(self, g):
        for n in ("maca", "mao", "sino", "pes_livres", "solas"):
            setattr(g, n, getattr(self, n))
        return g

    def plantado(self):
        return self._igual(super().plantado())

    def espelho(self):      # a maça está sempre na mão direita, seja qual for o pé que pisa
        return self._igual(super().espelho())

    def depois(self, esq, po, f):
        esq.golpe = self

    def pose(self, base, f):
        P = pose_do_golpe(self, base, f)
        P.gira("queixo", X, max(0.0, tr(f, self.trilhas["queixo.abre"])) if "queixo.abre" in self.trilhas else 0.0)
        if self.treme:
            _estremece(P, f, 2.0 * self.treme * tr(f, [(self.bate - 0.5, 0), (self.bate + 0.5, 1, 'l'), (self.bate + 12, 0, 'f')]))
        return P

    def fecha(self, f):
        return tr(f, self.trilhas["mao_d.fecha"]) if "mao_d.fecha" in self.trilhas else 0.12

    def cabo(self, esq, Ms):
        qs, modos = [k[0] for k in self.maca], [k[3] if len(k) > 3 else 's' for k in self.maca]
        G, u = [], []
        for f, M in enumerate(Ms):
            D = {o: _mat(M[o] @ esq.rep[o].inverted()) if o else np.eye(4) for o in {(k[4] if len(k) > 4 else "peito") for k in self.maca}}
            lugar = [D[k[4] if len(k) > 4 else "peito"] for k in self.maca]
            g = _trilho(f, qs, np.array([d[:3, :3] @ np.array(k[1]) + d[:3, 3] for d, k in zip(lugar, self.maca)]), modos)
            r = _un(_trilho(f, qs, np.array([d[:3, :3] @ _un(k[2]) for d, k in zip(lugar, self.maca)]), modos))
            if self.sino and len(self.sino) > 3:
                k = tr(f, self.sino[3])
                if k > 0.001:
                    mira = _un(np.array([*self.sino[0](f, Vector(g))]) - g)
                    r = _gira(_un(np.cross(r, mira) + 1e-9), k * math.acos(max(-1.0, min(1.0, float(r @ mira))))) @ r
            G.append(g)
            u.append(r)
        return np.array(G), np.array(u)

    def por_o_sino(self, esq, po, M, f):
        k = tr(f, self.sino[1]) if self.sino else 0.0
        if k <= 0.0005:
            return
        caminho, _peso, *boca = self.sino
        ponta = esq.ponta(M, "maca")
        casa = M["maca"] @ esq.loc["sino"]
        onde = caminho(f, ponta)
        rumo = tr3(f, boca[0]) if boca and boca[0] else onde - ponta
        agora = (casa.to_3x3() @ Vector((0, 1, 0))).normalized()
        giro = Quaternion().slerp(agora.rotation_difference(rumo.normalized()), min(1.0, k * 1.6))
        base = casa.inverted() @ (Matrix.Translation(ponta.lerp(onde, k)) @ (giro @ casa.to_quaternion()).to_matrix().to_4x4())
        po["sino"] = [base.to_quaternion(), base.translation.copy()]


class Guarda(GolpeArauto):
    """Parado e andando: a maça na guarda, com o balanço de `leva(f)` -> (quanto a mão sai do lugar, quanto o cabo se inclina)."""

    def __init__(self, leva, fecha=0.12):
        super().__init__(1, 1, {})
        self.leva, self.k = leva, fecha

    def fecha(self, f):
        return self.k

    def cabo(self, esq, Ms):
        G, u = [], []
        for f, M in enumerate(Ms):
            D = _mat(M["peito"] @ esq.rep["peito"].inverted())
            anda, inclina = self.leva(f)
            G.append(D[:3, :3] @ (np.array(GUARDA_ARA[0]) + anda) + D[:3, 3])
            u.append(D[:3, :3] @ _un(_un(GUARDA_ARA[1]) + inclina))
        return np.array(G), np.array(u)


def _estremece(P, f, k, passo=2.6):
    """As trombetas vibram, cada uma no seu tom. k em radianos."""
    if k > 1e-4:
        for i, n in enumerate(TROMBAS_ARA):
            P.gira(n, X, k * math.sin(f * passo + 1.9 * i))
            P.gira(n, Y, k * math.sin(f * (passo + 0.6) + 2.7 * i))


def em_volta(giro, raio, altura, centro=(0.0, -0.02)):
    """Caminho em volta do corpo: giro em graus a partir da frente (+ = lado "d", à esquerda dele), raio e altura em trilhas."""
    def caminho(f, ponta):
        a, r = math.radians(tr(f, giro)), tr(f, raio)
        return Vector((centro[0] + r * math.sin(a), centro[1] - r * math.cos(a), tr(f, altura)))
    return caminho


def pendulo(angulo, comprido, frente=0.0):
    """Sino pendurado na ponta do cabo, balançando de um lado ao outro (+ = lado "d")."""
    def caminho(f, ponta):
        a, c = tr(f, angulo), tr(f, comprido)
        return ponta + Vector((c * math.sin(a), -c * frente, -c * math.cos(a)))
    return caminho


# ================================================================ passada e o dia a dia

MARCHA_ARA = (70, 0.62, 0.125, 0.050)


def anim_arauto_novo(arm):
    esq = Esqueleto(arm)
    esq.soltar = soltos_arauto(esq)
    pn = pernas_dois(esq, Pele(arm, esq))
    m = Marcha(*MARCHA_ARA, {"d": 0.0, "e": 0.5})

    def guarda(P):
        P.move("quadril", (0, 0, BASE_ARA["quadril.z"]))
        for o in ("coluna", "peito"):
            P.gira(o, X, BASE_ARA[o + ".frente"])
        P.gira("cabeca", X, -0.55 * (BASE_ARA["coluna.frente"] + BASE_ARA["peito.frente"]))
        braco(P, "d", 1, frente=BASE_ARA["braco_d.frente"], abre=BASE_ARA["braco_d.abre"], cotovelo=BASE_ARA["braco_d.cotovelo"])
        return P

    # ---- parado: em posição de sentido, como quem espera a hora de anunciar; troca o peso de perna e olha para os dois lados
    pesa = lambda t: curva(t, [(0, -1), (0.32, -1), (0.44, 1), (0.82, 1), (0.94, -1), (1, -1)])

    def parado(t):
        P = guarda(Pose())
        f = t * 140
        peso, ar = pesa(t), onda(t, 2, 0.05)
        olha = curva(t, [(0, 0), (0.08, 0), (0.15, 1), (0.33, 1), (0.45, -0.95), (0.68, -0.95), (0.78, 0), (1, 0)])
        P.move("quadril", (0.016 * peso, 0, -0.002 - 0.002 * ar))
        P.gira("quadril", Y, 0.012 * peso)
        P.gira("coluna", Y, -0.018 * peso)
        P.gira("coluna", X, -0.010 * ar)
        P.gira("peito", X, -0.014 * ar)
        P.gira("peito", Z, 0.05 * olha)
        P.gira("cabeca", Z, 0.34 * olha)
        P.gira("cabeca", X, 0.02 * ar)
        P.gira("queixo", X, 0.03 * max(0.0, -ar) + 0.16 * pulso(t, 0.24, 0.05) + 0.12 * pulso(t, 0.58, 0.05))
        P.gira("clavicula_d", Y, -0.02 * ar)
        braco(P, "d", 1, frente=0.02 * ar + 0.03 * peso, cotovelo=0.03 * ar)
        _estremece(P, f, 0.006 * (math.exp(-abs(f - 62) / 4.0) + math.exp(-abs(f - 132) / 4.0)))
        return P

    def leva_parado(f):
        t = f / 140
        p, ar = pesa(t), onda(t, 2, 0.0)
        return np.array((0.006 * p, 0.0, 0.003 * ar)), np.array((0.03 * p, 0.0, 0.025 * ar))

    # ---- andar: marcha de cortejo, o tronco em pé e a cabeça alta; o pé crava e tudo o que é pendurado bate atrás dele
    def sola(u, k):
        return 0.40 * suave((k - 0.62) / 0.38) if u is None else 0.40 * (1 - suave(u / 0.6)) - 0.12 * suave((u - 0.55) / 0.35)

    alto = _altura_da_perna(esq, pn, m, sola)
    cai = lambda f: sum(math.exp(-((f - q) % m.quadros) / 2.4) for q in (0, m.quadros / 2))          # 1 na pisada, some em uns 6 quadros
    chega = lambda f: sum(suave(1 - ((q - f) % m.quadros) / 7.0) for q in (0, m.quadros / 2))        # sobe antes da pisada

    def andar(t):
        P = guarda(Pose())
        f = t * m.quadros
        c = math.cos(TAU * t)                       # 1 com o pé "d" na frente, chegando
        x = math.cos(TAU * (t - 0.30))              # 1 com o peso todo na perna "d"
        P.move("quadril", (0.026 * x, 0, alto[round(f) % m.quadros] - BASE_ARA["quadril.z"] + 0.005 * chega(f) - 0.004 * cai(f)))
        P.gira("quadril", Z, -0.085 * c)
        P.gira("quadril", Y, 0.022 * x)
        P.gira("coluna", Y, 0.012 * x)
        P.gira("coluna", Z, 0.095 * c)
        P.gira("coluna", X, 0.010 + 0.016 * cai(f) - 0.010 * chega(f))
        P.gira("peito", Z, 0.080 * math.cos(TAU * (t - 0.03)))
        P.gira("peito", X, 0.010 * cai(f))
        P.gira("cabeca", Z, -0.085 * c)
        P.gira("cabeca", Y, -0.022 * x)
        P.gira("cabeca", X, -0.020 * cai(f))
        P.gira("queixo", X, 0.05 * cai(f))
        vai = -math.cos(TAU * (t - 0.045))          # o braço livre vai com a perna do outro lado
        braco(P, "d", 1, frente=0.26 * vai, cotovelo=0.06 + 0.12 * max(0.0, vai), abre=0.02)
        P.gira("clavicula_d", Z, -0.05 * vai)
        P.gira("clavicula_e", Z, 0.04 * vai)
        for l, sg in LADOS:
            perna(P, l, coxa=0.34 * m.pe(l, t)[1], joelho=0.60 * m.pe(l, t)[1], sg=sg)
        _estremece(P, f % (m.quadros / 2), 0.014 * cai(f))
        return P

    def leva_andar(f):
        t = f / m.quadros
        c = math.cos(TAU * (t - 0.05))
        return np.array((0.004 * c, -0.020 * c, 0.004 * chega(f) - 0.006 * cai(f - 1.5))), np.array((0.02 * c, 0.0, 0.035 * math.cos(TAU * (t - 0.12)) + 0.03 * chega(f) - 0.04 * cai(f - 1.5)))

    def pes(t):
        r, so = {}, {}
        for l in "de":
            d, _, u, k = m.pe(l, t)
            so[l] = sola(u, k)
            r[l] = d + pn.meio[l]
        return r, so

    so = [n for n in os.environ.get("SO", "").split(",") if n]       # SO=malho,andar: só estes clipes, para conferir depressa
    quer = lambda n: not so or n in so
    esq.golpe = Guarda(leva_parado)
    if quer("parado"):
        amostrar_fluido(arm, "parado", 140, parado, True, pn, None, (), esq)
    esq.golpe = Guarda(leva_andar, 0.25)
    if quer("andar"):
        amostrar_fluido(arm, "andar", m.quadros, andar, True, pn, pes, (), esq)
    gravar_golpes(arm, esq, pn, BASE_ARA, {n: g for n, g in {**CURTOS_ARA, **ARAUTO}.items() if quer(n)}, ())
    v = MORTE_ARA
    v.ossos = set(esq.ordem)
    if quer("morrer"):
        amostrar_fluido(arm, "morrer", v.quadros, lambda t: v.pose(BASE_ARA, t * v.quadros), False, pn, pes_do_golpe(v, pn), (), esq, cai=False,
                        antes=lambda po, t: prender_maos(esq, v, po, t * v.quadros),
                        fim=lambda poses: (desabar(arm, esq, poses, SOLTA_ARA, FOLGA_ARA, M_ARA, JUNTOS_ARA, (700.0, 0.6, 0.12, 0.40)), _capa_murcha(esq, poses)))
    guardar_velocidade("col_arauto", m)


# ================================================================ os golpes

def _sopra(P, f, sg=1):
    """Pregão: enche o peito tremendo e, enquanto sopra, o corpo inteiro vibra com a nota e as trombetas das costas respondem."""
    k = tr(f, [(14, 0), (34, 0.5, 'l'), (39, 0.2), (41, 1), (66, 0.8, 'l'), (74, 0)])
    P.gira("coluna", X, 0.010 * k * math.sin(f * 2.9))
    P.gira("peito", Z, 0.008 * k * math.sin(f * 3.7 + 1))
    _estremece(P, f, 0.05 * k)


def _treme_toques(quais, forca):
    """As trombetas respondem a cada toque do sino."""
    return lambda P, f, sg=1: _estremece(P, f, forca * sum(math.exp(-(f - q) / 5.0) for q in quais if f >= q))


ARAUTO = {
    # Malho: o sino dá a volta por trás do ombro, sobe acima do elmo e o corpo inteiro cai com ele, de boca no chão.
    "malho": GolpeArauto(56, 30, {
        "quadril.y": [(0, 0), (12, 0.035), (23, 0.045), (30, -0.085, 'b'), (42, -0.080), (56, -0.01)],
        "quadril.x": [(0, 0), (12, -0.035), (23, -0.040), (30, 0.015), (42, 0.015), (56, 0)],
        "quadril.z": [(0, 0), (8, -0.03), (22, -0.004), (30, -0.110, 'b'), (32, -0.118, 'f'), (42, -0.110), (56, -0.005)],
        "quadril.frente": [(0, 0), (16, -0.05), (24, -0.08), (30, 0.14, 'b'), (42, 0.13), (56, 0)],
        "quadril.giro": [(0, 0), (14, -0.24), (23, -0.30), (30, 0.26, 'b'), (42, 0.24), (56, 0)],
        "coluna.frente": [(0, 0), (16, -0.14), (25, -0.22), (30, 0.20, 'b'), (32, 0.23, 'f'), (42, 0.20), (55, 0)],
        "coluna.lado": [(0, 0), (16, 0.08), (25, 0.12), (30, -0.12, 'b'), (42, -0.11), (55, 0)],
        "coluna.giro": [(0, 0), (16, -0.26), (24, -0.32), (30, 0.26, 'b'), (42, 0.24), (55, 0)],
        "peito.frente": [(0, 0), (18, -0.08), (26, -0.12), (30, 0.08, 'b'), (42, 0.07), (55, 0)],
        "peito.giro": [(0, 0), (18, -0.14), (25, -0.18), (30, 0.16, 'b'), (42, 0.15), (55, 0)],
        "queixo.abre": [(0, 0), (18, 0.10), (26, 0.16), (30, 0.42, 'b'), (38, 0.28), (48, 0)],
        "clavicula_e.sobe": [(0, 0), (16, 0.24), (26, 0.36), (30, -0.10, 'b'), (42, -0.08), (54, 0)],
        "clavicula_e.tras": [(0, 0), (16, 0.24), (25, 0.26), (30, -0.34, 'b'), (42, -0.30), (54, 0)],
        "braco_d.frente": [(0, 0), (16, 0.75), (24, 0.90), (30, -0.45, 'b'), (42, -0.42), (56, 0)],
        "braco_d.abre": [(0, 0), (16, 0.10), (30, 0.42), (42, 0.40), (56, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.25), (30, 0.75), (42, 0.70), (56, 0)],
        "mao_d.fecha": [(0, 0.12), (16, 0.0), (30, 0.8), (42, 0.75), (56, 0.12)],
    }, {"e": [(0, 56, -0.02, -0.06)], "d": [(0, 8, 0, 0.13), (26, 56, 0.03, -0.28)]},
        anda=V_ARA, treme=0.018,
        maca=[(0, *GUARDA_ARA), (8, (-0.385, 0.040, 0.450), (-0.02, -0.66, -0.75), 'c'), (13, (-0.408, 0.062, 0.600), (-0.20, 0.62, -0.76), 'c'), (18, (-0.370, 0.060, 0.800), (-0.18, 0.95, 0.22), 'c'),
              (24, (-0.287, 0.018, 0.970), (-0.16, 0.90, 0.42), 'c'), (26, (-0.278, 0.006, 0.982), (-0.14, 0.87, 0.47)), (28, (-0.226, -0.196, 0.900), (0.12, 0.05, 0.99), 'c'),
              (30, (-0.09, -0.29, 0.322), (0.0, -0.66, -0.75), 'b', ""), (42, (-0.09, -0.29, 0.322), (0.0, -0.66, -0.75), 's', ""), (56, *GUARDA_ARA)],
        firme=({"e": [(0, 3, 0, 0), (12, 56, -0.03, 0.08)], "d": [(0, 13, 0, 0), (28, 46, 0.03, -0.14), (55, 56, 0, 0)]}, None)),

    # Volteio: solta o sino, arrasta-o pela corrente atrás das costas e roda o corpo inteiro para jogá-lo num arco rente ao chão.
    "varrer": GolpeArauto(70, 34, {
        "quadril.y": [(0, 0), (14, 0.035), (26, 0.040), (34, -0.035), (44, -0.045), (70, 0)],
        "quadril.x": [(0, 0), (14, -0.04), (26, -0.045), (35, 0.015), (44, 0.04), (70, 0)],
        "quadril.z": [(0, 0), (14, -0.055), (26, -0.09), (34, -0.06), (44, -0.07), (70, 0)],
        "quadril.frente": [(0, 0), (16, 0.06), (26, 0.08), (34, 0.07), (44, 0.02), (70, 0)],
        "quadril.giro": [(0, 0), (14, -0.34), (25, -0.46), (34, 0.05, 'l'), (39, 0.46, 'f'), (50, 0.40), (70, 0)],
        "coluna.frente": [(0, 0), (16, 0.10), (26, 0.13), (34, 0.13), (44, 0.01), (70, 0)],
        "coluna.lado": [(0, 0), (16, -0.10), (26, -0.14), (34, 0.04), (42, 0.14), (70, 0)],
        "coluna.giro": [(0, 0), (14, -0.36), (26, -0.50), (34, 0.02, 'l'), (40, 0.48, 'f'), (50, 0.40), (70, 0)],
        "peito.giro": [(0, 0), (16, -0.18), (27, -0.26), (34, 0.0, 'l'), (40, 0.26, 'f'), (50, 0.22), (70, 0)],
        "queixo.abre": [(0, 0), (22, 0.08), (29, 0.12), (34, 0.38, 'b'), (44, 0.24), (56, 0)],
        "clavicula_e.tras": [(0, 0), (16, 0.26), (27, 0.32), (35, -0.28), (50, -0.22), (70, 0)],
        "braco_d.frente": [(0, 0), (14, 0.60), (26, 0.75), (36, -0.40), (46, -0.45), (70, 0)],
        "braco_d.abre": [(0, 0), (14, 0.15), (26, 0.20), (36, 0.95), (46, 0.85), (70, 0)],
        "braco_d.cotovelo": [(0, 0), (14, 0.70), (26, 0.80), (38, 0.35), (70, 0)],
        "mao_d.fecha": [(0, 0.12), (26, 0.8), (38, 0.1), (70, 0.12)],
    }, {"d": [(0, 9, 0.0, 0.1), (24, 70, 0.05, -0.2)], "e": [(0, 25, -0.03, -0.04), (37, 70, -0.05, -0.3)]},
        anda=V_ARA, sobe=0.045, olha=0.7,
        maca=[(0, *GUARDA_ARA), (5, (-0.360, 0.010, 0.412), (-0.42, -0.78, -0.42), 'c'), (10, (-0.375, -0.010, 0.440), (-0.92, -0.15, -0.35), 'c'), (15, (-0.383, -0.035, 0.470), (-0.76, 0.52, -0.36), 'c'), (26, (-0.389, -0.060, 0.483), (-0.70, 0.62, -0.32)),
              (31, (-0.364, -0.165, 0.466), (-0.70, -0.66, 0.15), 'c'), (34, (-0.234, -0.292, 0.488), (0.25, -0.93, 0.18), 'c'), (37, (-0.098, -0.333, 0.533), (0.88, -0.45, 0.10), 'c'),
              (41, (-0.012, -0.315, 0.550), (0.87, -0.28, 0.40)), (50, (-0.008, -0.306, 0.557), (0.45, -0.62, 0.64)), (60, (-0.225, -0.205, 0.440), (0.25, -0.95, -0.05), 'c'), (70, *GUARDA_ARA)],
        sino=(em_volta([(6, -130), (14, -150), (26, -165), (30, -118, 'b'), (32, -66, 'l'), (34, -8, 'l'), (36, 46, 'l'), (38, 82, 'l'), (43, 106, 'f'), (50, 78), (56, 40)],
                       [(6, 0.44), (14, 0.50), (26, 0.53), (30, 0.62), (34, 0.68), (37, 0.65), (43, 0.56), (50, 0.55), (56, 0.46)],
                       [(6, 0.22), (13, 0.105, 'b'), (26, 0.10), (31, 0.135), (34, 0.135), (37, 0.17), (43, 0.27, 'f'), (50, 0.29), (56, 0.42)]),
              [(5, 0), (14, 1), (41, 1), (56, 0)], None, [(5, 0), (14, 0.35), (41, 0.35), (54, 0)]),
        firme=({"d": [(0, 5, 0, 0), (17, 58, 0.06, -0.08), (68, 70, 0, 0)], "e": [(0, 58, -0.05, 0.08), (69, 70, 0, 0)]}, None)),

    # Pisão de lado, de lutador: a perna abre e sobe quase até o quadril, o corpo pende para o outro lado, e tudo cai de uma vez.
    "pisar": GolpeArauto(50, 25, {
        "quadril.x": [(0, 0), (10, -0.065), (20, -0.08), (25, 0.015, 'b'), (36, 0.015), (50, 0)],
        "quadril.y": [(0, 0), (20, 0.02), (25, -0.03, 'b'), (36, -0.03), (50, 0)],
        "quadril.z": [(0, 0), (8, -0.025), (19, -0.004), (25, -0.11, 'b'), (27, -0.118, 'f'), (36, -0.105), (50, 0)],
        "quadril.lado": [(0, 0), (12, -0.26), (20, -0.36), (25, 0.06, 'b'), (36, 0.05), (50, 0)],
        "quadril.frente": [(0, 0), (20, -0.02), (25, 0.12, 'b'), (36, 0.11), (50, 0)],
        "coluna.lado": [(0, 0), (12, 0.02), (20, 0.04), (25, 0.10, 'b'), (36, 0.08), (50, 0)],
        "coluna.frente": [(0, 0), (20, -0.06), (25, 0.18, 'b'), (27, 0.21, 'f'), (36, 0.18), (50, 0)],
        "coluna.giro": [(0, 0), (20, 0.18), (25, -0.10, 'b'), (36, -0.10), (50, 0)],
        "peito.frente": [(0, 0), (20, -0.05), (25, 0.08, 'b'), (36, 0.07), (50, 0)],
        "queixo.abre": [(0, 0), (16, 0.10), (21, 0.16), (25, 0.42, 'b'), (34, 0.28), (46, 0)],
        "braco_d.abre": [(0, 0), (12, 0.75), (20, 1.05), (25, 0.35, 'b'), (36, 0.32), (50, 0)],
        "braco_d.frente": [(0, 0), (20, 0.10), (25, 0.30, 'b'), (36, 0.26), (50, 0)],
        "braco_d.cotovelo": [(0, 0), (12, 0.55), (20, 0.45), (25, 0.70, 'b'), (36, 0.60), (50, 0)],
        "braco_e.abre": [(0, 0), (12, 0.70), (20, 0.95), (25, 0.40, 'b'), (36, 0.36), (50, 0)],
        "braco_e.frente": [(0, 0), (20, 0.05), (25, 0.30, 'b'), (36, 0.26), (50, 0)],
        "braco_e.cotovelo": [(0, 0), (12, 0.40), (20, 0.35), (25, 0.70, 'b'), (36, 0.60), (50, 0)],
    }, {"e": [(0, 50, -0.02, -0.05)], "d": [(0, 4, 0, 0.12), (25, 50, 0.07, -0.3)]},
        anda=V_ARA, lados=True, treme=0.020,
        maca=[(0, *GUARDA_ARA), (10, (-0.405, -0.045, 0.540), (-0.45, -0.75, 0.48), 'c'), (20, (-0.391, -0.010, 0.695), (-0.42, -0.42, 0.80)), (25, (-0.384, -0.103, 0.472), (-0.10, -0.99, 0.06), 'b'),
              (36, (-0.384, -0.106, 0.470), (-0.10, -0.99, 0.03)), (50, *GUARDA_ARA)],
        voos={"d": [(4, (0, 0.12, 0)), (12, (0.14, -0.04, 0.17)), (18, (0.20, -0.2, 0.29)), (20, (0.20, -0.22, 0.29)), (25, (0.07, -0.3, 0), 'b')]},
        firme=({"e": [(0, 50, -0.02, 0.0)], "d": [(0, 4, 0, 0), (25, 38, 0.07, -0.20), (48, 50, 0, 0)]},
               {"d": [(4, (0, 0, 0)), (12, (0.15, -0.03, 0.17)), (18, (0.20, -0.13, 0.29)), (20, (0.20, -0.15, 0.29)), (25, (0.07, -0.20, 0), 'b'), (38, (0.07, -0.20, 0)), (43, (0.04, -0.10, 0.04)),
                      (48, (0, 0, 0))]})),

    # Dobre de finados: ergue o cabo com as duas mãos e deixa o sino pender da corrente; ele vai e volta, e dobra três vezes.
    "dobre": GolpeArauto(136, 42, {
        "quadril.x": [(0, 0), (20, 0.025), (42, -0.040), (57, 0), (72, 0.040), (87, 0), (102, -0.040), (120, 0), (136, 0)],
        "quadril.y": [(0, 0), (22, 0.040), (110, 0.040), (136, 0)],
        "quadril.z": [(0, 0), (18, -0.045), (42, -0.030), (57, -0.060), (72, -0.030), (87, -0.060), (102, -0.030), (118, -0.045), (136, 0)],
        "quadril.lado": [(0, 0), (42, -0.08), (57, 0), (72, 0.08), (87, 0), (102, -0.08), (120, 0), (136, 0)],
        "quadril.frente": [(0, 0), (22, -0.04), (110, -0.04), (136, 0)],
        "coluna.lado": [(0, 0), (24, 0.06), (42, -0.14), (57, 0.0), (72, 0.14), (87, 0.0), (102, -0.14), (120, 0), (136, 0)],
        "coluna.frente": [(0, 0), (22, -0.10), (110, -0.10), (136, 0)],
        "coluna.giro": [(0, 0), (24, -0.08), (42, 0.13), (72, -0.13), (102, 0.13), (120, 0), (136, 0)],
        "peito.frente": [(0, 0), (22, -0.08), (110, -0.08), (136, 0)],
        "cabeca.frente": [(0, 0), (22, 0.10), (110, 0.10), (136, 0)],
        "cabeca.lado": [(0, 0), (42, 0.12), (72, -0.12), (102, 0.12), (120, 0), (136, 0)],
        "queixo.abre": [(0, 0), (36, 0.05), (42, 0.36, 'b'), (60, 0.08), (66, 0.08), (72, 0.38, 'b'), (90, 0.08), (96, 0.08), (102, 0.42, 'b'), (122, 0)],
        "clavicula_e.sobe": [(0, 0), (22, 0.26), (110, 0.26), (134, 0)],
        "clavicula_e.tras": [(0, 0), (22, -0.20), (110, -0.20), (134, 0)],
        "clavicula_d.sobe": [(0, 0), (22, 0.26), (110, 0.26), (134, 0)],
        "clavicula_d.tras": [(0, 0), (22, -0.30), (110, -0.30), (134, 0)],
        "braco_d.frente": [(0, 0), (22, 1.4), (110, 1.4), (136, 0)],
        "braco_d.abre": [(0, 0), (22, -0.2), (110, -0.2), (136, 0)],
        "braco_d.cotovelo": [(0, 0), (22, 0.9), (110, 0.9), (136, 0)],
    }, {"d": [(0, 4, 0, 0), (16, 124, 0.055, 0.05), (133, 136, 0, 0)], "e": [(0, 8, 0, 0), (21, 128, -0.055, -0.03), (135, 136, 0, 0)]},
        sobe=0.03, olha=0.35, extra=_treme_toques((42, 72, 102), 0.05),
        maca=[(0, *GUARDA_ARA), (9, (-0.324, -0.170, 0.547), (0.03, -0.96, 0.20), 'c'), (22, (-0.105, -0.215, 0.885), (0.32, -0.94, -0.10)), (110, (-0.105, -0.215, 0.885), (0.32, -0.94, -0.10)),
              (124, (-0.305, -0.185, 0.535), (0.0, -0.97, 0.20), 'c'), (136, *GUARDA_ARA)],
        mao=(-0.092, [(12, 0), (23, 1), (108, 1), (120, 0)]),
        sino=(pendulo([(14, 0), (27, -0.75), (42, 0.95), (72, -0.95), (102, 0.95), (118, -0.2), (128, 0)], [(10, 0.05), (26, 0.28), (108, 0.28), (124, 0.05)]),
              [(10, 0), (20, 1), (112, 1), (126, 0)])),

    # Pregão: leva o bocal da maça ao elmo como corneta, enche o peito até ranger e sopra; o som sai pelo sino.
    "pregao": GolpeArauto(92, 40, {
        "quadril.y": [(0, 0), (20, 0.045), (34, 0.055), (40, -0.045, 'b'), (66, -0.04), (92, 0)],
        "quadril.z": [(0, 0), (20, -0.04), (34, -0.025), (40, -0.07, 'b'), (66, -0.065), (92, 0)],
        "quadril.frente": [(0, 0), (20, -0.07), (34, -0.10), (40, 0.09, 'b'), (66, 0.08), (92, 0)],
        "quadril.giro": [(0, 0), (20, -0.12), (66, -0.12), (92, 0)],
        "coluna.giro": [(0, 0), (20, -0.20), (66, -0.20), (92, 0)],
        "peito.giro": [(0, 0), (20, -0.18), (66, -0.18), (92, 0)],
        "coluna.frente": [(0, 0), (20, -0.14), (34, -0.21), (40, 0.10, 'b'), (66, 0.09), (92, 0)],
        "peito.frente": [(0, 0), (20, -0.10), (34, -0.15), (40, 0.04, 'b'), (66, 0.04), (92, 0)],
        "cabeca.frente": [(0, 0), (20, 0.0), (34, -0.05), (40, 0.05, 'b'), (66, 0.04), (92, 0)],
        "queixo.abre": [(0, 0), (20, 0.10), (34, 0.20), (40, 0.05, 'b'), (66, 0.05), (80, 0)],
        "clavicula_e.sobe": [(0, 0), (20, 0.18), (66, 0.18), (88, 0)],
        "clavicula_e.tras": [(0, 0), (20, -0.15), (66, -0.20), (88, 0)],
        "clavicula_d.sobe": [(0, 0), (20, 0.20), (66, 0.20), (88, 0)],
        "clavicula_d.tras": [(0, 0), (20, -0.38), (66, -0.42), (88, 0)],
        "braco_d.frente": [(0, 0), (20, 1.3), (66, 1.3), (92, 0)],
        "braco_d.cotovelo": [(0, 0), (20, 0.5), (66, 0.5), (92, 0)],
    }, {"d": [(0, 4, 0, 0), (17, 82, 0.05, -0.07), (91, 92, 0, 0)], "e": [(0, 9, 0, 0), (22, 86, -0.05, 0.07), (92, 92, 0, 0)]},
        sobe=0.035, extra=_sopra, olha=0.8,
        maca=[(0, *GUARDA_ARA), (9, (-0.330, -0.200, 0.562), (0.18, -0.96, 0.20), 'c'), (20, (0.0, -0.246, 0.822), (0.03, -0.99, -0.05), 's', "cabeca"), (66, (0.0, -0.246, 0.822), (0.03, -0.99, -0.05), 's', "cabeca"),
              (80, (-0.310, -0.215, 0.565), (0.20, -0.96, 0.18), 'c'), (92, *GUARDA_ARA)],
        mao=(0.082, [(11, 0), (22, 1), (66, 1), (78, 0)])),

    # Sino rachado: sacode a maça no alto fora de compasso, com o tronco dando trancos atrás dela.
    "badalar": GolpeArauto(68, 30, {
        "quadril.z": [(0, 0), (12, -0.035), (20, 0.0), (24, -0.028), (30, 0.004, 'b'), (36, -0.028), (41, 0.0), (50, -0.018), (68, 0)],
        "quadril.x": [(0, 0), (14, -0.02), (22, 0.028), (30, -0.032, 'b'), (37, 0.028), (44, -0.018), (68, 0)],
        "coluna.frente": [(0, 0), (16, -0.11), (44, -0.10), (68, 0)],
        "coluna.lado": [(0, 0), (14, -0.07), (21, 0.12, 'b'), (25, 0.02), (30, -0.14, 'b'), (37, 0.12, 'b'), (43, -0.09), (68, 0)],
        "coluna.giro": [(0, 0), (14, -0.14), (21, 0.10), (30, -0.16, 'b'), (37, 0.12), (44, -0.06), (68, 0)],
        "peito.frente": [(0, 0), (16, -0.08), (44, -0.07), (68, 0)],
        "cabeca.lado": [(0, 0), (21, -0.18), (30, 0.22, 'b'), (37, -0.18), (44, 0.10), (68, 0)],
        "queixo.abre": [(0, 0), (16, 0.08), (21, 0.30, 'b'), (25, 0.10), (30, 0.42, 'b'), (34, 0.12), (37, 0.34, 'b'), (48, 0)],
        "clavicula_e.sobe": [(0, 0), (14, 0.34), (46, 0.34), (66, 0)],
        "braco_d.abre": [(0, 0), (16, 0.45), (30, 0.65, 'b'), (44, 0.50), (68, 0)],
        "braco_d.frente": [(0, 0), (16, 0.22), (44, 0.28), (68, 0)],
        "braco_d.cotovelo": [(0, 0), (16, 0.90), (30, 0.65, 'b'), (44, 0.80), (68, 0)],
        "mao_d.fecha": [(0, 0.12), (16, 0.8), (46, 0.8), (68, 0.12)],
    }, {"e": [(0, 68, -0.02, -0.06)], "d": [(0, 7, 0, 0.12), (24, 68, 0.03, -0.24)]},
        anda=V_ARA, olha=0.3, extra=_treme_toques((21, 30, 37), 0.04),
        maca=[(0, *GUARDA_ARA), (7, (-0.385, -0.120, 0.556), (-0.15, -0.85, 0.50), 'c'), (14, (-0.280, -0.125, 0.925), (-0.48, 0.30, 0.82), 'c'), (17, (-0.284, -0.104, 0.950), (-0.72, 0.38, 0.58)),
              (21, (-0.262, -0.103, 0.958), (0.66, -0.02, 0.75), 'b'), (25, (-0.298, -0.106, 0.943), (0.16, 0.12, 0.98), 'c'), (30, (-0.303, -0.103, 0.938), (-0.82, 0.38, 0.42), 'b'),
              (34, (-0.297, -0.100, 0.945), (0.14, 0.14, 0.98), 'c'), (37, (-0.264, -0.100, 0.960), (0.68, 0.0, 0.73), 'b'), (43, (-0.320, -0.100, 0.922), (-0.32, 0.22, 0.92)),
              (48, (-0.300, -0.107, 0.898), (0.15, -0.10, 0.98), 'c'), (58, (-0.380, -0.139, 0.613), (0.0, -0.90, 0.43), 'c'), (68, *GUARDA_ARA)],
        firme=({"e": [(0, 68, -0.03, 0.0)], "d": [(0, 5, 0, 0), (16, 58, 0.05, -0.04), (67, 68, 0, 0)]}, None)),

    # Chamado dos sinos: aponta a maça para o céu, segura, e puxa para baixo como quem puxa a corda de uma torre.
    "invocar": GolpeArauto(78, 40, {
        "quadril.z": [(0, 0), (14, -0.035), (28, 0.006), (34, 0.008), (40, -0.11, 'b'), (52, -0.10), (78, 0)],
        "quadril.y": [(0, 0), (28, 0.025), (40, -0.01, 'b'), (52, -0.01), (78, 0)],
        "quadril.frente": [(0, 0), (28, -0.07), (40, 0.13, 'b'), (52, 0.12), (78, 0)],
        "coluna.frente": [(0, 0), (28, -0.16), (34, -0.18), (40, 0.21, 'b'), (52, 0.19), (78, 0)],
        "coluna.lado": [(0, 0), (28, 0.10), (34, 0.11), (40, -0.06, 'b'), (52, -0.05), (78, 0)],
        "coluna.giro": [(0, 0), (28, -0.12), (40, 0.12, 'b'), (52, 0.10), (78, 0)],
        "peito.frente": [(0, 0), (28, -0.12), (34, -0.14), (40, 0.09, 'b'), (52, 0.08), (78, 0)],
        "cabeca.frente": [(0, 0), (28, -0.26), (34, -0.28), (40, -0.05, 'b'), (78, 0)],
        "queixo.abre": [(0, 0), (22, 0.12), (34, 0.34), (40, 0.10, 'b'), (56, 0.05), (70, 0)],
        "clavicula_e.sobe": [(0, 0), (26, 0.42), (34, 0.44), (40, -0.05, 'b'), (76, 0)],
        "braco_d.frente": [(0, 0), (28, 0.40), (40, -0.35, 'b'), (52, -0.30), (78, 0)],
        "braco_d.abre": [(0, 0), (28, 0.30), (40, 0.50, 'b'), (52, 0.42), (78, 0)],
        "braco_d.cotovelo": [(0, 0), (28, 0.40), (40, 0.80, 'b'), (52, 0.72), (78, 0)],
        "mao_d.fecha": [(0, 0.12), (28, 0.0), (40, 0.9, 'b'), (52, 0.8), (78, 0.12)],
    }, {"d": [(0, 4, 0, 0), (17, 68, 0.05, -0.06), (77, 78, 0, 0)], "e": [(0, 78, -0.04, 0.03)]},
        sobe=0.035, treme=0.014, olha=0.2,
        maca=[(0, *GUARDA_ARA), (8, (-0.359, -0.190, 0.562), (0.10, -0.90, 0.42), 'c'), (18, (-0.306, -0.138, 0.865), (0.25, -0.30, 0.92), 'c'), (26, (-0.278, -0.076, 1.003), (0.38, 0.0, 0.92)),
              (34, (-0.284, -0.060, 1.017), (0.40, 0.03, 0.92)), (40, (-0.29, -0.23, 0.53), (-0.02, -0.74, 0.66), 'b'), (52, (-0.29, -0.23, 0.53), (-0.02, -0.76, 0.64)), (78, *GUARDA_ARA)]),

    # Fúria: bate o sino da mão no sino rachado do peito, duas vezes; a ferrugem salta.
    "furia": GolpeArauto(94, 52, {
        "quadril.y": [(0, 0), (14, 0.03), (22, 0.0), (28, 0.02), (42, 0.040), (52, -0.03, 'b'), (72, -0.02), (94, 0)],
        "quadril.z": [(0, 0), (14, -0.035), (22, -0.025), (42, -0.065), (52, -0.025, 'b'), (72, -0.02), (94, 0)],
        "quadril.giro": [(0, 0), (14, -0.18), (22, 0.05, 'b'), (40, -0.30), (52, 0.08, 'b'), (72, 0.05), (94, 0)],
        "quadril.frente": [(0, 0), (22, 0.05), (42, 0.08), (52, -0.10, 'b'), (72, -0.08), (94, 0)],
        "coluna.frente": [(0, 0), (22, 0.08), (42, 0.13), (52, -0.15, 'b'), (55, -0.19, 'f'), (72, -0.15), (93, 0)],
        "coluna.giro": [(0, 0), (14, -0.22), (22, 0.06, 'b'), (40, -0.36), (52, 0.10, 'b'), (72, 0.05), (93, 0)],
        "peito.frente": [(0, 0), (22, 0.04), (42, 0.07), (52, -0.15, 'b'), (72, -0.12), (93, 0)],
        "cabeca.frente": [(0, 0), (22, 0.10), (42, 0.14), (54, -0.36, 'b'), (72, -0.30), (93, 0)],
        "queixo.abre": [(0, 0), (15, 0.10), (22, 0.32, 'b'), (30, 0.14), (42, 0.20), (54, 0.58, 'b'), (72, 0.50), (88, 0)],
        "braco_d.frente": [(0, 0), (22, 0.40), (42, 0.60), (53, -0.25, 'b'), (72, -0.20), (94, 0)],
        "braco_d.abre": [(0, 0), (22, 0.30), (42, 0.25), (53, 1.00, 'b'), (72, 0.90), (94, 0)],
        "braco_d.cotovelo": [(0, 0), (22, 0.70), (42, 0.85), (53, 0.35, 'b'), (72, 0.30), (94, 0)],
        "mao_d.fecha": [(0, 0.12), (22, 0.9), (46, 0.9), (53, 0.1), (94, 0.12)],
    }, {"d": [(0, 6, 0, 0), (17, 84, 0.05, 0.02), (93, 94, 0, 0)], "e": [(0, 24, -0.02, 0.0), (36, 94, -0.04, 0.05)]},
        sobe=0.03, treme=0.030, olha=0.3, extra=_treme_toques((22,), 0.05),
        maca=[(0, *GUARDA_ARA), (8, (-0.425, -0.120, 0.505), (-0.28, -0.90, 0.33), 'c'), (15, (-0.440, -0.160, 0.580), (-0.28, -0.55, 0.79)), (22, (-0.300, -0.105, 0.575), (0.74, -0.40, 0.18), 'b'),
              (25, (-0.335, -0.16, 0.58), (0.40, -0.70, 0.35), 'f'), (42, (-0.424, -0.032, 0.708), (-0.36, 0.18, 0.92)), (52, (-0.300, -0.105, 0.575), (0.74, -0.40, 0.18), 'b'),
              (56, (-0.36, -0.20, 0.60), (0.10, -0.80, 0.55), 'f'), (72, (-0.415, -0.160, 0.525), (-0.24, -0.80, 0.55)), (94, *GUARDA_ARA)]),
}


def _no_tempo(g, quadros, bate):
    """O mesmo golpe em menos tempo, com a maça junto."""
    q = lambda f: f * bate / g.bate if f <= g.bate else bate + (f - g.bate) * (quadros - bate) / (g.quadros - g.bate)
    c = encurtado(g, quadros, bate)
    c.maca = [(q(k[0]), *k[1:]) for k in g.maca]
    return c


def _dano_ara():
    """Um golpe nele: o ferro não amolece, só recua um palmo, a cabeça estala para trás e volta; os sinos é que contam a história."""
    p = lambda k: [(0, 0), (3, k, 'f'), (9, 0.35 * k), (17, 0)]
    return GolpeArauto(18, 3, {"quadril.y": p(0.02), "quadril.z": p(-0.012), "coluna.frente": p(-0.08), "peito.frente": p(-0.06), "peito.giro": p(0.10), "cabeca.frente": p(-0.12), "cabeca.giro": p(0.08),
                               "queixo.abre": p(0.34), "braco_d.frente": p(0.16), "braco_d.abre": p(0.14), "braco_d.cotovelo": p(0.18)}, treme=0.012,
                       maca=[(0, *GUARDA_ARA), (3, (-0.358, -0.035, 0.415), (-0.05, -0.98, -0.18), 'f'), (9, (-0.350, -0.005, 0.402), (0.0, -0.94, -0.33)), (18, *GUARDA_ARA)])


# os clipes que o jogo pede de qualquer criatura
CURTOS_ARA = {"atacar": _no_tempo(ARAUTO["malho"], 42, 23), "dano": _dano_ara()}


# ================================================================ a morte: de joelhos, apoiado na maça, e a armadura vazia cai aos pedaços

_BENGALA = (-0.075, -0.345, 0.352), (0.0, -0.45, -0.89)       # o sino da maça de boca no chão, o cabo em pé
MORTE_ARA = GolpeArauto(190, 62, {
    "quadril.y": [(0, 0), (7, 0.05, 'f'), (18, 0.07), (30, 0.05), (42, -0.01, 'b'), (62, -0.03, 'b'), (110, -0.03)],
    "quadril.x": [(0, 0), (14, -0.03), (26, 0.03), (42, 0.0), (110, 0.0)],
    "quadril.z": [(0, 0), (7, -0.02), (30, -0.035), (42, -0.215, 'b'), (45, -0.205, 'f'), (50, -0.215), (110, -0.215)],
    "quadril.frente": [(0, 0), (7, -0.10, 'f'), (28, -0.04), (42, 0.08, 'b'), (54, 0.02), (62, 0.10, 'b'), (110, 0.12)],
    "quadril.lado": [(0, 0), (14, 0.06), (26, -0.06), (42, 0.02), (110, 0.0)],
    "coluna.frente": [(0, 0), (7, -0.16, 'f'), (28, -0.05), (42, 0.14, 'b'), (54, -0.04), (62, 0.16, 'b'), (78, 0.20), (110, 0.24)],
    "coluna.giro": [(0, 0), (7, 0.16, 'f'), (28, -0.05), (54, -0.10), (62, 0.06, 'b'), (110, 0.06)],
    "peito.frente": [(0, 0), (7, -0.12, 'f'), (28, 0.02), (42, 0.08, 'b'), (54, -0.06), (62, 0.08, 'b'), (110, 0.10)],
    "cabeca.frente": [(0, 0), (7, -0.26, 'f'), (24, 0.05), (42, 0.30, 'b'), (54, -0.18), (62, 0.10, 'b'), (80, 0.42), (110, 0.46)],
    "cabeca.lado": [(0, 0), (24, 0.08), (42, 0.10), (54, 0), (80, 0.14), (110, 0.14)],
    "queixo.abre": [(0, 0), (6, 0.40, 'f'), (20, 0.14), (42, 0.36, 'b'), (50, 0.10), (62, 0.50, 'b'), (78, 0.16), (110, 0.22)],
    "clavicula_d.tras": [(0, 0), (52, 0), (62, -0.34), (110, -0.34)],
    "clavicula_e.tras": [(0, 0), (7, 0.25, 'f'), (28, 0.05), (62, -0.22), (110, -0.22)],
    "braco_d.frente": [(0, 0), (8, 0.55, 'f'), (18, 0.25), (28, 0.35), (42, 0.55), (62, 1.0), (110, 1.0)],
    "braco_d.abre": [(0, 0), (9, 0.70, 'f'), (28, 0.40), (42, 0.20, 'b'), (62, 0.0), (110, 0.0)],
    "braco_d.cotovelo": [(0, 0), (9, 0.5), (28, 0.35), (42, 0.30, 'b'), (110, 0.4)],
}, None, extra=lambda P, f, sg=1: _nas_ultimas(P, f), olha=0.2, treme=0.0,
    maca=[(0, *GUARDA_ARA), (8, (-0.398, -0.052, 0.522), (-0.50, -0.63, 0.60), 'f'), (26, (-0.341, -0.070, 0.412), (0.02, -0.98, -0.18)), (42, (-0.310, -0.184, 0.430), (0.08, -0.93, 0.35), 'b'),
          (54, (-0.204, -0.278, 0.640), (0.0, -0.45, 0.89)), (62, *_BENGALA, 'b', ""), (190, *_BENGALA, 's', "")],
    mao=(-0.092, [(56, 0), (64, 1), (190, 1)]),
    pes_livres={"d": [(0, (0, 0, 0)), (18, (0, 0, 0)), (23, (0.02, 0.05, 0.035)), (29, (0.03, 0.10, 0.0)), (42, (0.02, 0.16, 0.0), 'b')],
                "e": [(0, (0, 0, 0)), (4, (0, 0, 0)), (10, (-0.02, 0.07, 0.04)), (16, (-0.03, 0.14, 0.0)), (42, (-0.02, 0.17, 0.0), 'b')]},
    solas={"d": [(18, 0), (22, 0.3), (29, 0.0), (32, 0.0), (42, 1.10, 'b')], "e": [(4, 0), (8, 0.3), (16, 0.0), (31, 0.0), (42, 1.10, 'b')]})

# quadro em que cada peça se solta: as trombetas uma a uma, o elmo, os braços, o sino do peito, as pernas; a maça fica por último,
# em pé, com a manopla ainda agarrada nela
SOLTA_ARA = {"tromba_6": 82, "sineta_e": 86, "tromba_4": 89, "tromba_5": 92, "sineta_d": 95, "tromba_3": 97, "tromba_1": 100, "tromba_2": 102, "cabeca": 106, "tambor": 109,
             "braco_d_a": 113, "braco_d_b": 113, "mao_d": 114, "braco_e_a": 116, "braco_e_b": 117, "peito": 119, "sininho_e": 120, "sininho_d": 121, "quadril": 123,
             "perna_e_a": 125, "perna_d_a": 126, "perna_e_b": 127, "perna_d_b": 128, "pe_e": 128, "pe_d": 129, "mao_e": 134}
JUNTOS_ARA = {"cabeca": ("queixo",), "mao_d": ("dedos_d", "pontas_d", "polegar_d"), "mao_e": ("maca", "sino", "badalo"), "peito": ("aba_d", "aba_e", "manto_d", "manto_e"),
              "quadril": ("saia_f_a", "saia_f_b", "saia_f_c", "saia_t_d_a", "saia_t_d_b", "saia_t_e_a", "saia_t_e_b"),
              **{f"braco_{l}_a": (f"roda_{l}",) for l in "de"}, **{f"perna_{l}_a": (f"joelho_{l}",) for l in "de"}}
# as peças se encaixam umas nas outras: na conta da queda são menores, para não se empurrarem ao se soltar
FOLGA_ARA = {"peito": 0.80, "quadril": 0.62, "cabeca": 0.84, "tambor": 0.7, "perna_d_a": 0.72, "perna_e_a": 0.72, "perna_d_b": 0.80, "perna_e_b": 0.80, "braco_d_a": 0.70, "braco_e_a": 0.70, "mao_d": 0.8,
             **{t: 0.80 for t in TROMBAS_ARA}}


def _capa_murcha(esq, poses):
    """Sem o braço por baixo, o ombro da capa escorre pelo sino: pende do prumo, em vez de tombar armado com ele."""
    for l, sg in LADOS:
        q0, osso = SOLTA_ARA[f"braco_{l}_a"], f"manto_{l}"
        for f in range(q0 + 1, len(poses)):
            M = esq.fk(poses[f])
            frente = Matrix(_giro_de(esq, M, "peito").tolist()) @ Vector((0, -1, 0))
            prumo = Quaternion(Z, math.atan2(frente.x, -frente.y)) @ Quaternion(Y, sg * tr(f, [(q0, 0.2), (q0 + 15, 0.95, 'b'), (q0 + 22, 0.80), (q0 + 30, 0.86)]))
            q = Matrix(_giro_de(esq, M, osso).tolist()).to_quaternion().slerp(prumo, tr(f, [(q0, 0), (q0 + 18, 0.92, 's')]))
            _por_giro(esq, poses[f], M, osso, _mat(q.to_matrix()))


def _nas_ultimas(P, f):
    """De joelhos, tenta erguer a maça mais uma vez: vibra curto, cada vez mais. Depois, a ferrugem range até soltar."""
    k = tr(f, [(44, 0), (53, 1.0), (58, 0)]) + tr(f, [(66, 0), (90, 0.8, 'l'), (120, 1.0)])
    P.gira("coluna", X, 0.010 * k * math.sin(f * 2.7))
    P.gira("cabeca", X, 0.016 * k * math.sin(f * 3.1 + 2))
    P.gira("queixo", X, 0.04 * k * math.sin(f * 2.6))
    _estremece(P, f, 0.05 * k + 0.05 * sum(math.exp(-(f - q) / 4.0) for q in (42, 62) if f >= q))


CRIATURAS["col_arauto"]["anim"] = anim_arauto_novo
