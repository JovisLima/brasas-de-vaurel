"""Bigodes e barbas do personagem, feitos de mechas sobre a pele (usado por tools/gerar_adornos.py)."""
import numpy as np

from adornos_base import *  # noqa: F403

## Versão leve, para a partida (tools/gerar_adornos.py liga): a câmera fica a mais de 11 m e uma mecha tem menos de um
## pixel. Menos mechas, mais grossas e com menos lados, no mesmo contorno.
LEVE = [False]

def mecha(p, eixo, fora, apoio, larg, gross, tom, solta=False, lados=6, ponta=0.5, raiz=0.62, comeco=0.6, abre=0.3):
    """Uma mecha esculpida, como as do cabelo: nasce escura e estreita debaixo da de cima, engorda e acaba em ponta, com
    o sulco escuro dos lados. `ponta`: onde começa a afinar; `raiz`: a luz dela no começo; `comeco`: a largura no começo
    (0 = nasce em ponta) e `abre`: onde chega à largura toda; `solta`: fechada por trás."""
    k = len(eixo)
    t = np.linspace(0, 1, k)
    forma = (comeco + (1 - comeco) * suave(0, abre, t)) * np.clip((1 - t) / (1 - ponta), 0.03, 1) ** 0.65
    v, f, uv, tt, aa = tubo(eixo, fora, larg * forma, gross * forma ** 0.8, lados, None if solta else (-0.35, np.pi + 0.35))
    luz = 0.46 + 0.54 * np.clip(np.sin(aa), 0, 1) ** 0.7
    luz = tom * luz * (raiz + (1 - raiz) * suave(0.0, abre + 0.25, tt))
    p.por("pelo", v, f, uv, np.clip(np.repeat(luz[:, None], 3, 1), 0, 1), np.repeat(apoio, len(v) // k, 0))


# ---------------------------------------------------------------- bigodes

def bigode(r, caminho, larg, gross, fileiras=5, colunas=4, corre=0.5, desce=0.5, mechas=(0.0040, 0.0022), solto=None,
           base=0.8, semente=1, passos=9, livre=None, avanco=0.0, meio=0):
    """Bigode feito de mechas. `caminho`: linha do meio (X, Y do rosto) do nariz até a ponta, lado esquerdo; o direito é
    o espelho com outro sorteio. `larg`/`gross`: meia largura e grossura (m) ao longo do caminho (lista de amostras).
    `fileiras`/`colunas`: quantas mechas ao longo do caminho e na largura; `corre`: quanto do caminho cada uma percorre;
    `desce`: quanto ela atravessa a largura, de cima para baixo; `mechas`: meia largura e grossura delas; `meio`: mechas
    que descem retas debaixo do nariz; `solto`: afastamento da pele (m) ao longo do caminho (pontas no ar);
    `livre`: daqui em diante (0 a 1) o caminho não segue mais a pele, cai reto, `avanco` metros mais à frente no fim."""
    p = Peca()
    rng = np.random.default_rng(semente)
    lados, miolo = 6, (16, 8)
    if LEVE[0]:
        passos, lados, miolo = 5, 4, (8, 6)
        fileiras, colunas = max(int(fileiras * 0.7 + 0.5), 2), max(int(colunas * 0.7 + 0.5), 1)
        mechas = (mechas[0] * 1.45, mechas[1] * 1.3)
    K = 60
    c = curva(np.array(caminho, float), K)
    t = np.linspace(0, 1, K)
    amostra = lambda v: np.interp(t, np.linspace(0, 1, len(v)), v) if np.ndim(v) else np.full(K, float(v))
    larg, gross = amostra(larg), amostra(gross)
    solto = amostra(solto if solto is not None else 0.0)
    fina = (larg / larg.max()) ** 0.55
    metades = []
    for lado in (1, -1):
        x, y = r.xy(c[:, 0], c[:, 1])
        d2 = tangentes(np.stack([x, y], 1))
        perp = np.stack([d2[:, 1], -d2[:, 0]], 1)  # para baixo de quem vai do nariz para a ponta
        zl = nl = None
        if livre is not None:
            ql, nl = r.pele.frente([np.interp(livre, t, x) * lado], [np.interp(livre, t, y)], 0.016)
            zl = ql[0, 2]

        def lugar(s, v, alt):
            """Ponto do bigode: s ao longo do caminho (negativo: passa do meio para o outro lado), v na largura (-1 em
            cima, 1 embaixo), alt = fração da grossura."""
            passa = np.minimum(s, 0) * 0.08
            s = np.clip(s, 0, 1)
            pos = lambda a: np.interp(s, t, a)
            px = np.maximum(pos(x) + pos(perp[:, 0]) * pos(larg) * v, 0) + passa
            py = pos(y) + pos(perp[:, 1]) * pos(larg) * v
            q, nn = r.pele.frente(px * lado, py, 0.016)
            if livre is not None:
                f = suave(livre - 0.12, livre + 0.05, s)[:, None]
                zz = zl + avanco * np.clip((s - livre) / (1 - livre), 0, 1)
                q = np.c_[q[:, :2], q[:, 2] * (1 - f[:, 0]) + zz * f[:, 0]]
                nn = unit(nn * (1 - f) + nl * f)
            h = pos(solto) + pos(gross) * np.sqrt(np.clip(1 - 0.85 * v * v, 0.1, 1)) * alt
            nn = unit(nn * np.array([1, 0.55, 1]))
            return q + nn * h[:, None], nn, q

        k = np.linspace(0, 0.97, miolo[0])
        metades.append((lugar(k, np.zeros_like(k), 0.22), k))

        def por(s0, v0, corre, desce, primeira):
            """Uma mecha de (s0, v0), aparada onde o bigode acaba."""
            fim = min(1.0, (1.0 - s0) / corre)
            if fim < 0.3:
                return
            tk = np.linspace(0, 1, passos)
            s, v = s0 + corre * fim * tk, v0 + desce * fim * tk
            na_beira = v0 < -0.85  # nasce na pele, e não debaixo de outra mecha
            sobe = np.full(passos, 0.62 if primeira else 0.40)
            sobe += (1 - sobe[0]) * suave(0, 0.35 if primeira else 0.65, tk) + 0.04 * np.sin(tk * np.pi)
            if na_beira:
                sobe *= suave(-0.12, 0.10 if v0 < -1.05 else 0.22, tk)
            eixo, nn, q = lugar(s, v, sobe)
            w = mechas[0] * rng.uniform(0.85, 1.15) * np.interp(s, t, fina)
            g = mechas[1] * rng.uniform(0.9, 1.1) * np.interp(s, t, fina)
            no_ar = np.interp(s[-1], t, solto) > 0.002 or (livre is not None and s[-1] > livre)
            mecha(p, eixo, nn, q, w, g, rng.uniform(0.84, 1.0), no_ar, lados, raiz=0.8 if primeira or na_beira else 0.64,
                  comeco=0.4 if na_beira else 0.6, abre=0.2)

        for i in range(fileiras):
            for j in range(colunas):
                s0 = (i + 0.5 * (j % 2) + rng.uniform(-0.18, 0.18)) / fileiras * (1 - corre * 0.72)
                if i == 0:  # as duas metades se cruzam debaixo do nariz
                    s0 = rng.uniform(-0.045, 0.0) + 0.5 * (j % 2) / fileiras * (1 - corre) * (desce > 1)
                v0 = -0.96 + max(2.0 - desce, 0.0) * j / max(colunas - 1, 1) + rng.uniform(-0.06, 0.06)
                por(s0, v0, corre * rng.uniform(0.85, 1.18), desce, i == 0)
        for j in range(meio):  # por cima da emenda
            por(-0.05 + 0.07 * j / max(meio - 1, 1) + rng.uniform(0, 0.012), -1.1 + rng.uniform(-0.04, 0.04), corre * 0.3, desce + 0.1, True)
    # miolo, de uma ponta à outra: fecha os vãos entre as mechas
    (e1, n1, q1), k = metades[0]
    e2, n2, q2 = metades[1][0]
    eixo, nn, q, s = np.vstack([e2[:0:-1], e1]), np.vstack([n2[:0:-1], n1]), np.vstack([q2[:0:-1], q1]), np.r_[k[:0:-1], k]
    fim = np.clip((1 - s) / 0.3, 0.05, 1) ** 0.6
    v, f, uv, tt, aa = tubo(eixo, nn, np.interp(s, t, larg) * base * fim, np.interp(s, t, gross) * 0.34 * fim, miolo[1])
    p.por("pelo", v, f, uv, np.full((len(v), 3), 0.46), np.repeat(q, miolo[1] + 1, 0))
    return p


@peca("bigode_01")
def fino(r):
    return bigode(r, [(0.05, 0.62), (0.45, 0.58), (0.85, 0.7), (1.14, 0.98)], [0.0016, 0.0031, 0.0029, 0.0008],
                  [0.0022, 0.0033, 0.0030, 0.001], 7, 2, 0.36, 0.7, (0.0021, 0.0012), base=0.75, passos=7)


@peca("bigode_02")
def cheio(r):
    return bigode(r, [(0.0, 0.5), (0.45, 0.55), (0.9, 0.85), (1.2, 1.25)], [0.0112, 0.0118, 0.0098, 0.003],
                  [0.0095, 0.0098, 0.0078, 0.003], 11, 2, 0.36, 1.5, (0.0044, 0.0024), base=0.72, semente=2, meio=2)


@peca("bigode_03")
def guidao(r):
    return bigode(r, [(0.0, 0.42), (0.45, 0.55), (0.95, 0.85), (1.3, 0.85), (1.52, 0.35), (1.46, -0.2), (1.28, -0.12)],
                  [0.0082, 0.0092, 0.0074, 0.0048, 0.0033, 0.0023, 0.0009], [0.0088, 0.0100, 0.0085, 0.0056, 0.0036, 0.0025, 0.001],
                  6, 4, 0.46, 0.45, (0.0036, 0.0024), solto=[0, 0, 0.001, 0.004, 0.006, 0.006, 0.006], semente=3, passos=12)


@peca("bigode_04")
def morsa(r):
    return bigode(r, [(0.0, 0.78), (0.5, 0.95), (0.95, 1.25), (1.25, 1.75)], [0.0200, 0.021, 0.0185, 0.007],
                  [0.0135, 0.0145, 0.012, 0.005], 11, 2, 0.30, 1.55, (0.0060, 0.0032), base=0.76, semente=4, passos=11, meio=3)


@peca("bigode_05")
def ferradura(r):
    return bigode(r, [(0.0, 0.42), (0.5, 0.48), (0.93, 0.7), (1.1, 1.1), (1.0, 1.75), (0.82, 2.4)],
                  [0.0080, 0.0092, 0.0094, 0.0092, 0.0084, 0.004], [0.0082, 0.0090, 0.0088, 0.0084, 0.0074, 0.0035],
                  12, 3, 0.27, 0.9, (0.0040, 0.0024), semente=5, passos=9, meio=1)


@peca("bigode_06")
def pontas_longas(r):
    return bigode(r, [(0.0, 0.42), (0.5, 0.5), (0.95, 0.75), (1.12, 1.25), (1.06, 2.1), (0.98, 3.2), (0.92, 4.6)],
                  [0.0050, 0.0068, 0.0068, 0.0060, 0.0050, 0.0038, 0.001], [0.0054, 0.0070, 0.0068, 0.0060, 0.0052, 0.0038, 0.0012],
                  7, 3, 0.42, 0.35, (0.0034, 0.0022), solto=[0, 0, 0, 0.001, 0.002, 0.003, 0.003], semente=6, passos=12, livre=0.36, avanco=0.004)


@peca("bigode_07")
def imperial(r):
    return bigode(r, [(0.0, 0.5), (0.5, 0.62), (0.95, 0.75), (1.28, 0.48), (1.52, -0.1), (1.64, -0.75)],
                  [0.0092, 0.0114, 0.0114, 0.0100, 0.0080, 0.0030], [0.0095, 0.0118, 0.0115, 0.0098, 0.0076, 0.003],
                  7, 4, 0.42, 0.40, (0.0044, 0.0026), solto=[0, 0, 0, 0.002, 0.004, 0.007], semente=7, passos=10)


def tranca(p, eixo, fora, raio, voltas, cor=(0.86, 0.86, 0.86), apoio=None, passos=8, fim=0.7, materia="pelo"):
    """Trança de três mechas ao longo de `eixo` (k, 3)."""
    lados = 6
    if LEVE[0]:
        lados, passos = 4, 5
    n = int(voltas * passos) + 1
    c = curva(eixo, n)
    T = tangentes(c)
    fora = unit(np.asarray(fora) - T * (T @ np.asarray(fora))[:, None])
    B = np.cross(T, fora)
    t = np.linspace(0, 1, n)
    r = raio * (1 - (1 - fim) * t)
    for i in range(3):
        a = 2 * np.pi * (t * voltas + i / 3.0)
        m = c + B * (np.sin(a) * r * 0.62)[:, None] + fora * (np.sin(2 * a) * r * 0.42)[:, None]
        v, f, uv, tt, aa = tubo(m, fora, r * 0.56, r * 0.5, lados)
        luz = 0.62 + 0.38 * np.clip(0.5 + 0.6 * np.repeat(np.sin(2 * a), lados + 1) + 0.3 * np.sin(aa), 0, 1)
        p.por(materia, v, f, uv + i * 0.31, np.outer(luz, cor), apoio)
    return c


def anel(p, c, eixo, raio, alto, materia="metal", cor=(1, 1, 1), apoio=None, lados=12, frisos=True):
    """Anel de metal largo (para prender tranças), com um friso em cada beira."""
    h = alto / 2
    perfil = [(raio * 0.8, -h), (raio * 1.1, -h), (raio * 1.16, -h * 0.72), (raio, -h * 0.5), (raio, h * 0.5), (raio * 1.16, h * 0.72), (raio * 1.1, h), (raio * 0.8, h)]
    if LEVE[0]:
        frisos, lados = False, 7
    v, f, uv = torno(perfil if frisos else [perfil[0], perfil[1], perfil[-2], perfil[-1]], c, base_de(eixo), lados)
    p.por(materia, v, f, uv, cor, apoio)


@peca("bigode_08")
def trancado(r):
    p = bigode(r, [(0.0, 0.5), (0.5, 0.58), (0.95, 0.85), (1.14, 1.35)], [0.0092, 0.0106, 0.0096, 0.006],
               [0.0092, 0.0105, 0.0095, 0.007], 5, 4, 0.48, 0.45, (0.0040, 0.0024), semente=8)
    for lado in (1, -1):
        x, y = r.xy(np.array([1.1, 1.17, 1.12, 1.05, 1.0]), np.array([1.05, 1.5, 2.3, 3.2, 4.1]))
        q, nn = r.pele.frente(x[:2] * lado, y[:2], 0.016)
        z0, z1 = q[0, 2] + 0.006, q[1, 2] + 0.008
        eixo = np.stack([x * lado, y, [z0, z1, z1 + 0.003, z1 + 0.003, z1 + 0.001]], 1)
        c = tranca(p, eixo, nn[1] * [0.6, 0, 1], 0.0082, 4.2, apoio=q[1])
        fim, d = c[-1], unit(c[-1] - c[-3])
        anel(p, c[-4], d, 0.0076, 0.010, apoio=q[1])
        # tufo depois do anel
        rng = np.random.default_rng(80)
        fios, lados, cheio = (4, 3, 1.5) if LEVE[0] else (7, 5, 1.0)
        for i in range(fios):
            a = i * 2 * np.pi / fios
            desv = np.array([np.cos(a), 0, np.sin(a)])
            e = np.linspace(0, 1, 5)[:, None]
            m = fim - d * 0.006 + d * e * rng.uniform(0.018, 0.024) + desv * (0.0022 + 0.0022 * np.sin(e * np.pi))
            g = cheio * (1 - tt_(5) ** 2 * 0.95)
            v, f, uv, tt, aa = tubo(m, desv, 0.0027 * g, 0.0022 * g, lados)
            p.por("pelo", v, f, uv, np.repeat((0.6 + 0.3 * np.clip(np.sin(aa), 0, 1))[:, None], 3, 1), q[1])
    return p


def tt_(n):
    return np.linspace(0, 1, n)


# ---------------------------------------------------------------- barbas

class Queixo:
    """A pele do queixo e das bochechas por ângulos vistos do meio da boca: `th` = lado (0 = frente, 90 = orelha) e
    `ph` = altura (0 = boca, negativo desce até debaixo do queixo), em graus."""
    TH = np.linspace(-112, 112, 113)
    PH = np.linspace(-66, 58, 63)

    def __init__(self, r):
        self.c = np.array([0.0, r.m["boca"] + 0.008, 0.0])
        a, b = np.meshgrid(np.radians(self.TH), np.radians(self.PH), indexing="ij")
        d = np.stack([np.sin(a) * np.cos(b), np.sin(b), np.cos(a) * np.cos(b)], -1).reshape(-1, 3)
        t, _ = r.pele.raios(np.broadcast_to(self.c, d.shape), d, False, ~r.pele.orelha)
        t = np.where(np.isnan(t), 0.1, t)
        q = self.c + d * t[:, None]
        self.q = q.reshape(len(self.TH), len(self.PH), 3)
        self.n = np.vstack([r.pele.normal(q[i:i + 512], 0.016) for i in range(0, len(q), 512)]).reshape(self.q.shape)

    def em(self, th, ph):
        th, ph = np.broadcast_arrays(np.asarray(th, float), np.asarray(ph, float))
        x = np.clip((th - self.TH[0]) / (self.TH[1] - self.TH[0]), 0, len(self.TH) - 1.001)
        y = np.clip((ph - self.PH[0]) / (self.PH[1] - self.PH[0]), 0, len(self.PH) - 1.001)
        i, j = x.astype(int), y.astype(int)
        u, v = (x - i)[..., None], (y - j)[..., None]
        r = []
        for g in (self.q, self.n):
            r.append((g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u)
        return r[0], unit(r[1])


def barba(r, alto, baixo, gross, cair=((0, 0.0), (90, 0.0)), fecha=0.0, comp=0.040, mechas=(0.0052, 0.0024), linhas=6,
          semente=1, passos=9, de=0.0, frente=0.0, varre=34.0, aperto=0.80, beira=0.30, p=None):
    """Barba feita de mechas sobre o queixo. `alto`/`baixo`: contorno de cima e de baixo, pares (th, ph) de um lado, com a
    orelha em th = 86 (cada corpo estica até a dele); `gross`: grossura (th, m); `cair`: quanto a barba pende depois do
    contorno de baixo (th, m), fechando `fecha` (0 a 1) para o meio e indo `frente` metros à frente; `de`: ângulo em que
    começa (costeletas); `comp`: tamanho das mechas (m); `mechas`: meia largura e grossura; `linhas`: quantas fileiras,
    da de cima para a de baixo; `varre`: quanto as mechas da bochecha correm para a frente (graus); `aperto`: distância
    entre as vizinhas, em larguras; `p`: a peça que recebe as mechas, se já houver uma."""
    p = p or Peca()
    rng = np.random.default_rng(semente)
    lados, folha = 6, (22, 52, 12, 7)
    if LEVE[0]:
        passos, lados, folha = 5, 4, (10, 22, 6, 4)
        mechas = (mechas[0] * 1.5, mechas[1] * 1.3)
        linhas = max(int(linhas * 0.62 + 0.5), 2)
        comp = comp * 1.15
    qx = Queixo(r)
    # a orelha do corpo feminino fica mais atrás
    lim = 45.0
    ate = max(a for a, _ in alto)
    k_or = (r.m["orelha_th"] - lim) / (86.0 - lim) if ate > 80 else 1.0
    no = lambda th: np.where(np.abs(th) > lim, lim + (np.abs(th) - lim) / k_or, np.abs(th))  # ângulo do corpo -> do contorno
    tab = lambda pares, th: np.interp(no(th), [a for a, _ in pares], [b for _, b in pares])
    ate = lim + (ate - lim) * k_or if ate > lim else ate

    def lugar(th, w, alt):
        """w: 0 = contorno de cima, 1 = contorno de baixo, 2 = fim do que pende. alt = fração da grossura."""
        th, w, alt = np.broadcast_arrays(np.asarray(th, float), np.asarray(w, float), np.asarray(alt, float))
        u, b = tab(alto, th), tab(baixo, th)
        q, nn = qx.em(th, u + (b - u) * np.minimum(w, 1.0))
        L = tab(cair, th)
        g = tab(gross, th)
        solta = np.clip(L / 0.012, 0, 1)
        g = g * (beira + (1 - beira) * suave(0, 0.3, w)) * (1 - (1 - solta) * 0.55 * suave(0.7, 1.0, w))
        lateral = suave(ate, ate - 16, np.abs(th)) * (suave(de - 1, de + 9, np.abs(th)) if de > 0 else 1.0)
        g = g * (0.22 + 0.78 * lateral)
        nn = unit(nn * np.array([1, 0.6, 1]))
        pos = q + nn * (g * alt)[..., None]
        k = np.clip(w - 1.0, 0, 1.6)
        pos = pos.copy()
        pos[..., 0] *= 1 - fecha * np.where(k < 1, k ** 1.15, 1 + 0.4 * (k - 1))
        pos[..., 1] -= k * L * (0.72 + 0.28 * np.clip(alt, 0, 1))
        pos[..., 2] += frente * np.sin(np.minimum(k, 1) * np.pi * 0.6) - k ** 2 * 0.012 * np.clip(L / 0.05, 0, 1)
        fora = unit(np.where((k > 0)[..., None], nn * np.array([1, 0.2, 1]), nn))
        return pos, fora, q

    # miolo: uma folha escura por baixo das mechas, para a pele não aparecer entre elas
    for lado in ((1, -1) if de > 0 else (0,)):
        th = np.linspace(de + 3, ate - 2, folha[0]) * lado if lado else np.linspace(-ate + 2, ate - 2, folha[1])
        w = np.r_[np.linspace(0.05, 1, folha[2]), np.linspace(1.12, 1.8, folha[3])]
        A, W = np.meshgrid(th, w, indexing="ij")
        pos, fora, q = lugar(A, W, 0.45 * suave(-0.02, 0.2, W))
        f = grade(len(th), len(w))
        v = pos.reshape(-1, 3)
        nn = fora.reshape(-1, 3)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (fn * nn[f[:, 0]]).sum() < 0:
            f = f[:, ::-1]
        p.por("pelo", v, f, np.stack([A.ravel() * 0.09, W.ravel() * 3], 1),
              np.repeat((0.46 + 0.26 * suave(0.35, 0.0, W.ravel()))[:, None], 3, 1), q.reshape(-1, 3), nn)

    raio = 0.108  # do meio da boca à pele, em média
    grau = np.degrees(1.0 / raio)
    passo_th = mechas[0] * 2 * aperto * grau
    for linha in range(linhas):
        # as fileiras de cima, junto da bochecha, são mais finas e curtas
        fino = 0.72 + 0.28 * suave(0, 1.6, linha)
        colunas = np.arange(-ate + 1.5, ate - 1.0, passo_th * (0.85 + 0.15 * fino)) + (linha % 2) * passo_th * 0.5
        for th0 in colunas + rng.uniform(-0.22, 0.22, len(colunas)) * passo_th:
            if abs(th0) > ate - 1.5 or (de > 0 and abs(th0) < de + 1.5):
                continue
            u0, b0, L0 = float(tab(alto, th0)), float(tab(baixo, th0)), float(tab(cair, th0))
            pele_m = max(np.radians(u0 - b0) * raio, 0.010)
            tudo = pele_m + (L0 if L0 > 0.004 else 0.0)
            costeleta = float(suave(ate - 16, ate - 5, abs(th0)))
            tam = comp * rng.uniform(0.85, 1.2) * (0.80 + 0.20 * fino) * (1 - 0.35 * costeleta)
            # cada fileira nasce mais embaixo; a última acaba junto do contorno, umas mechas antes e outras depois
            nasce = (linha + rng.uniform(-0.15, 0.25)) / max(linhas - 1, 1) * max(tudo - comp * 0.8, 0.0)
            if linha == 0:  # a beira de cima não é uma linha certinha
                nasce = rng.uniform(-0.006, 0.004)
            tam = min(tam, tudo - nasce + comp * (rng.uniform(-0.05, 0.22) if L0 > 0.004 else 0.06))
            if tam < 0.012:
                continue
            larg = mechas[0] * rng.uniform(0.82, 1.18) * fino * (1 - 0.40 * costeleta)
            # caminho: desce e, na bochecha, corre para a frente
            sent = np.radians(varre) * float(suave(14, 48, abs(th0))) * (1 - 0.55 * costeleta) + rng.uniform(-0.10, 0.10)
            ds = tam / (passos - 1)
            th, w = th0, nasce / pele_m if nasce < pele_m else 1.0 + (nasce - pele_m) / max(L0, 1e-4)
            cam = [(th, w)]
            for i in range(passos - 1):
                L = float(tab(cair, th))
                hp = max(np.radians(float(tab(alto, th) - tab(baixo, th))) * raio, 0.010)
                if w < 1.0:
                    w2 = w + ds * np.cos(sent) / hp
                    w = 1.0 + (w2 - 1.0) * hp / max(L, 0.004) if w2 > 1.0 else w2
                else:
                    w += ds / max(L, 0.004)
                    sent *= 0.8
                th -= np.sign(th0) * ds * np.sin(sent) * grau
                cam.append((th, w))
            cam = np.array(cam)
            t = np.linspace(0, 1, passos)
            # nasce debaixo da mecha de cima e acaba por cima da de baixo
            sobe = 0.42 + 0.58 * suave(0, 0.75, t) - 0.10 * suave(0.8, 1.0, t)
            abre = float(np.clip(0.014 / tam, 0.15, 0.6))
            if linha == 0:  # e as mechas dela saem da pele
                sobe = -0.12 + 1.02 * suave(0, abre * 1.3, t)
            eixo, nn, q = lugar(cam[:, 0] + np.sign(rng.uniform(-1, 1)) * rng.uniform(0, 1.4) * np.sin(t * np.pi), cam[:, 1], sobe)
            mecha(p, eixo, nn, q, larg, mechas[1] * (larg / mechas[0]) ** 0.7, rng.uniform(0.84, 1.0), bool(cam[-1, 1] > 1.05), lados,
                  raiz=0.78 if linha == 0 else 0.62, comeco=0.12 if linha == 0 else 0.6, abre=abre if linha == 0 else 0.3)
    return p


## Contornos com a orelha em 86 graus; os três últimos pontos de cima são a costeleta, que sobe até o cabelo.
CONTORNO = [(0, -13), (14, -12), (24, -6), (32, 1), (45, 6), (58, 13), (68, 21), (75, 30), (79, 40), (82, 46), (86, 47)]
DEBAIXO = [(0, -33), (16, -32), (32, -33), (48, -33), (60, -32), (72, -28), (80, -15), (86, 4)]


def papada(p, r, gross, semente):
    """A barba que cobre a pele por baixo do queixo, de um lado ao outro do maxilar."""
    return barba(r, [(0, -29), (30, -29), (56, -27)], [(0, -54), (30, -53), (56, -46)], [(0, gross), (40, gross * 0.8), (56, gross * 0.5)],
                 comp=0.026, mechas=(0.0060, 0.0024), linhas=3, semente=semente, passos=6, p=p)


@peca("barba_01")
def barba_curta(r):
    p = barba(r, CONTORNO, DEBAIXO, [(0, 0.0110), (30, 0.0095), (60, 0.0065), (88, 0.0042)],
              cair=[(0, 0.013), (30, 0.011), (55, 0.008), (72, 0.005), (80, 0.0), (88, 0.0)],
              fecha=0.10, comp=0.040, mechas=(0.0060, 0.0025), linhas=5, semente=21, frente=0.001)
    return papada(p, r, 0.009, 121)


@peca("barba_02")
def barba_longa(r):
    return barba(r, CONTORNO, [(0, -26), (30, -27), (55, -29), (72, -26), (80, -12), (86, 6)],
                 [(0, 0.017), (30, 0.016), (60, 0.0105), (88, 0.0045)], cair=[(0, 0.108), (25, 0.098), (50, 0.056), (70, 0.018), (80, 0.0), (88, 0.0)],
                 fecha=0.42, comp=0.066, mechas=(0.0076, 0.0033), linhas=7, semente=22, passos=11, frente=0.003, varre=26.0)


@peca("barba_03")
def cavanhaque(r):
    return barba(r, [(0, -13), (14, -12), (24, -8), (29, -14)], [(0, -27), (18, -27), (29, -27)],
                 [(0, 0.0120), (18, 0.0100), (29, 0.0045)], cair=[(0, 0.056), (10, 0.050), (20, 0.030), (29, 0.008)],
                 fecha=0.5, comp=0.044, mechas=(0.0056, 0.0025), linhas=5, semente=23, passos=9, frente=0.003, varre=20.0)


@peca("barba_05")
def barba_trancada(r):
    p = barba(r, CONTORNO, DEBAIXO,
              [(0, 0.0135), (30, 0.0120), (60, 0.0078), (88, 0.0042)], cair=[(0, 0.030), (25, 0.024), (45, 0.014), (70, 0.006), (80, 0.0), (88, 0.0)],
              fecha=0.5, comp=0.044, mechas=(0.0062, 0.0027), linhas=5, semente=25, frente=0.001)
    papada(p, r, 0.009, 125)
    qx = Queixo(r)
    q, nn = qx.em([0.0], [-36.0])
    o = q[0]
    eixo = o + np.array([[0, 0.004, 0.004], [0, -0.018, 0.006], [0, -0.047, 0.007], [0, -0.077, 0.004], [0, -0.102, 0.000]])
    c = tranca(p, eixo, [0, 0, 1.0], 0.0165, 4.0, apoio=o, fim=0.62)
    ponta(p, c, 0.0128, o, 0.034, 82)
    for lado in (1, -1):
        q, nn = qx.em([31.0 * lado], [-34.0])
        o = q[0] + nn[0] * 0.006
        eixo = o + np.array([[0, 0.003, 0], [-0.002 * lado, -0.018, 0.003], [-0.006 * lado, -0.040, 0.003], [-0.009 * lado, -0.058, 0.0]])
        c = tranca(p, eixo, unit(nn[0] * [1, 0, 1]), 0.0095, 3.4, apoio=q[0], fim=0.65)
        ponta(p, c, 0.0084, q[0], 0.020, 83)
    return p


def ponta(p, c, raio, apoio, comp, semente):
    """Anel de metal no fim da trança `c` e o tufo que sobra depois dele."""
    fim, d = c[-1], unit(c[-1] - c[-3])
    anel(p, c[-4], d, raio, raio * 1.7, apoio=apoio)
    rng = np.random.default_rng(semente)
    fios, passos, lados, cheio = (5, 4, 3, 0.62) if LEVE[0] else (9, 6, 5, 0.44)
    for i in range(fios):
        a = i * 2 * np.pi / fios
        desv = np.array([np.cos(a), 0, np.sin(a)])
        e = np.linspace(0, 1, passos)[:, None]
        m = fim - d * raio + d * e * comp * rng.uniform(0.75, 1.05) + desv * raio * (0.32 + 0.42 * np.sin(e * np.pi * 0.85))
        g = raio * cheio * (1 - tt_(passos) ** 2 * 0.95)
        v, f, uv, tt, aa = tubo(m, desv, g, g * 0.8, lados)
        p.por("pelo", v, f, uv, np.repeat((0.6 + 0.3 * np.clip(np.sin(aa), 0, 1))[:, None], 3, 1), apoio)


@peca("barba_06")
def costeletas(r):
    return barba(r, [(32, -12), (40, 0), (52, 9), (64, 18), (74, 31), (79, 41), (82, 46), (86, 47)], [(32, -20), (42, -30), (54, -33), (64, -32), (72, -28), (80, -15), (86, 5)],
                 [(32, 0.005), (45, 0.0110), (62, 0.0125), (76, 0.009), (88, 0.0045)], cair=[(32, 0.004), (44, 0.012), (58, 0.018), (70, 0.012), (80, 0.0), (88, 0)],
                 comp=0.046, mechas=(0.0062, 0.0027), linhas=5, semente=26, de=32.0, varre=16.0)
