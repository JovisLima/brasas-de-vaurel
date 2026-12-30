"""Peças de cabeça, olhos, orelhas e pescoço do personagem (usado por tools/gerar_adornos.py).

Ângulos em volta da cabeça em graus: 0 = testa, 90 = lado esquerdo do personagem, 180 = nuca, -90 = lado direito.
"""
import numpy as np

from adornos_base import *  # noqa: F403
from adornos_pelos import anel, tranca, tt_

COURO = np.array([0.40, 0.25, 0.15])
COURO_CLARO = np.array([0.66, 0.46, 0.29])
MADEIRA = np.array([0.44, 0.31, 0.20])
OSSO = np.array([0.93, 0.87, 0.74])
AMBAR = np.array([1.0, 0.60, 0.18])


# ---------------------------------------------------------------- formas comuns

def por_angulo(pontos):
    """Função suave de um ângulo (graus) que passa por `pontos` [(ângulo, valor)], fechando a volta."""
    a = np.array([q[0] for q in pontos], float) % 360
    v = np.array([q[1] for q in pontos], float)
    o = np.argsort(a)
    a, v = a[o], v[o]
    x = np.arange(0, 360)
    y = np.interp(x, np.r_[a[-1] - 360, a, a[0] + 360], np.r_[v[-1], v, v[0]])
    g = np.exp(-(np.arange(-24, 25) / 9.0) ** 2)
    y = np.convolve(np.r_[y[-24:], y, y[:24]], g / g.sum(), "valid")
    return lambda th: np.interp(np.asarray(th, float) % 360, np.r_[x, 360], np.r_[y, y[0]])


def raio_da_cabeca(r, th, y):
    """Distância do eixo da cabeça até a pele, na altura y de cada ângulo (sem as orelhas)."""
    th, y = np.broadcast_arrays(np.asarray(th, float), np.asarray(y, float))
    a = np.radians(th.ravel())
    o = np.stack([np.zeros(a.size), y.ravel(), np.zeros(a.size)], 1)
    t, _ = r.pele.raios(o, np.stack([np.sin(a), 0 * a, np.cos(a)], 1), True, ~r.pele.orelha)
    return t.reshape(th.shape)


class Volta:
    """A linha de uma faixa em volta da cabeça: altura por ângulo e a pele debaixo dela, alisada."""

    def __init__(self, r, y, alto=0.012, folga=0.0012):
        self.y = y if callable(y) else (lambda th: np.full(np.shape(th), float(y)))
        self.th = np.arange(0, 360, 3.0)
        self.vs = np.linspace(-1, 1, 7)
        self.alto = alto
        R = np.stack([raio_da_cabeca(r, self.th, self.y(self.th) + v * alto) for v in self.vs], 1)
        for j in range(R.shape[1]):
            bom = ~np.isnan(R[:, j])
            R[:, j] = np.interp(self.th, self.th[bom], R[bom, j], period=360)
        g = np.exp(-(np.arange(-4, 5) / 2.0) ** 2)
        g /= g.sum()
        liso = np.stack([np.convolve(np.r_[c[-4:], c, c[:4]], g, "valid") for c in R.T], 1)
        self.R = np.maximum(liso, R) + folga

    def raio(self, th, v=0.0):
        th, v = np.broadcast_arrays(np.asarray(th, float) % 360, np.asarray(v, float))
        x = th / 3.0
        i = x.astype(int) % len(self.th)
        i2 = (i + 1) % len(self.th)
        u = x - np.floor(x)
        w = np.clip((v + 1) / 2, 0, 1) * (len(self.vs) - 1.0001)
        j = w.astype(int)
        q = w - j
        R = self.R
        return (R[i, j] * (1 - q) + R[i, j + 1] * q) * (1 - u) + (R[i2, j] * (1 - q) + R[i2, j + 1] * q) * u

    def ponto(self, th, v=0.0, fora=0.0):
        """Ponto a `fora` metros da pele no ângulo `th`; v = -1 a 1 na altura da faixa (pode passar disso)."""
        th, v, fora = np.broadcast_arrays(np.asarray(th, float), np.asarray(v, float), np.asarray(fora, float))
        a = np.radians(th)
        R = self.raio(th, v) + fora
        return np.stack([np.sin(a) * R, self.y(th) + v * self.alto, np.cos(a) * R], -1)

    def base(self, th):
        """Base (x, y, z) de um enfeite preso na faixa: y para cima da pele, z para fora."""
        p0, p1 = self.ponto(th, -1.0), self.ponto(th, 1.0)
        a = np.radians(th)
        cima = unit(p1 - p0)
        fora = np.array([np.sin(a), 0, np.cos(a)])
        fora = unit(fora - cima * (fora @ cima))
        return np.stack([np.cross(cima, fora), cima, fora])


def faixa(p, volta, gross, materia, cor=(1, 1, 1), de=0.0, ate=360.0, n=120, topo=None, fundo=None, perfil=None, pinta=None, dobra=None, ajusta=None):
    """Faixa em volta da cabeça. `topo`/`fundo`: até onde ela vai na altura (v por ângulo; padrão 1 e -1);
    `perfil`: [(v, fração da grossura)] de baixo para cima; `pinta(th, v, d)`: cor por vértice; `dobra(th, v)`: relevo (m);
    `ajusta(pontos, apoios)`: devolve os pontos no lugar final e quais ficam (os triângulos sem nenhum ponto saem)."""
    perfil = np.array(perfil or [(-1, 0), (-1, 0.75), (-0.86, 1), (0.86, 1), (1, 0.75), (1, 0)], float)
    fecha = ate - de >= 359.9
    th = np.linspace(de, ate, n + 1)
    A, K = np.meshgrid(th, np.arange(len(perfil)), indexing="ij")
    v = perfil[K, 0]
    if topo is not None or fundo is not None:
        t = topo(A) if topo else np.ones_like(A)
        f = fundo(A) if fundo else -np.ones_like(A)
        v = f + (v + 1) / 2 * (t - f)
    d = perfil[K, 1]
    fora = d * gross
    if dobra is not None:
        fora = fora + dobra(A, v) * d
    P = volta.ponto(A, v, fora)
    ap = volta.ponto(A, np.clip(v, -1, 1), 0.0)
    F = grade(n + 1, len(perfil))
    c = np.tile(np.asarray(cor, float), (P.size // 3, 1))
    if pinta is not None:
        c = np.clip(c * pinta(A, v, d).reshape(-1, 1), 0, 1)
    V = P.reshape(-1, 3)
    nn = normais(V, F)
    fo = V - np.array([0, 1, 0]) * V[:, 1:2]
    if (nn * fo).sum() < 0:
        F = F[:, ::-1]
    if ajusta is not None:
        V, fica = ajusta(V, ap.reshape(-1, 3))
        F = F[fica[F].any(1)]
    uv = np.stack([np.radians(A).ravel() * 6.0, v.ravel() * volta.alto * 60], 1)
    p.por(materia, V, F, uv, c, ap.reshape(-1, 3))
    if not fecha:  # tampas nas pontas
        k = len(perfil)
        for lin in (0, n):
            q = V[lin * k:lin * k + k]
            cen = q.mean(0)
            f = np.array([[k, i, (i + 1) % k] for i in range(k)])
            f = np.vstack([f, f[:, ::-1]])
            p.por(materia, np.vstack([q, cen]), f, None, c[lin * k], ap.reshape(-1, 3)[lin * k])
    return volta


def toro(p, c, eixos, R, r, materia, cor=(1, 1, 1), apoio=None, nu=20, nv=8, arco=(0, 360), achata=1.0):
    """Anel de tubo redondo. `eixos`: base com x e y no plano do anel e z na direção do furo."""
    a = np.radians(np.linspace(arco[0], arco[1], nu + 1))
    b = np.linspace(0, 2 * np.pi, nv + 1)
    e = np.asarray(eixos, float)
    d = np.cos(a)[:, None] * e[0] + np.sin(a)[:, None] * e[1]
    v = np.asarray(c) + d[:, None] * (R + r * np.cos(b))[None, :, None] + e[2][None, None] * (r * achata * np.sin(b))[None, :, None]
    f = grade(nu + 1, nv + 1)
    if np.linalg.det(e) < 0:
        f = f[:, ::-1]
    uv = np.stack(np.meshgrid(a * R * 60, b * r * 60, indexing="ij"), -1)
    luz = 0.80 + 0.20 * np.broadcast_to(np.cos(b), (nu + 1, nv + 1))
    p.por(materia, v.reshape(-1, 3), f, uv, np.outer(luz.ravel(), cor), apoio)


def bola(p, c, raio, materia, cor=(1, 1, 1), apoio=None, esc=(1, 1, 1), nu=10, nv=7, eixo=None):
    v, f, uv = esfera(np.asarray(c, float), raio, esc, nu, nv, eixo)
    p.por(materia, v, f, uv, cor, apoio)


def peca_torno(p, perfil, c, eixo, materia, cor=(1, 1, 1), apoio=None, lados=16, sombra=None):
    v, f, uv = torno(perfil, c, eixo, lados)
    k = np.tile(np.asarray(cor, float), (len(v), 1))
    if sombra is not None:
        k *= np.tile(np.asarray(sombra, float), lados + 1)[:, None]
    nn = normais(v, f)
    p.por(materia, v, f, uv, k, apoio, nn)


def sino(p, c, eixos, alto, apoio=None):
    """Sininho com a alça em cima; `c` = topo da alça."""
    e = np.asarray(eixos, float)
    toro(p, np.asarray(c) - e[1] * alto * 0.12, np.stack([e[0], e[1], e[2]]), alto * 0.10, alto * 0.035, "metal", apoio=apoio, nu=12, nv=6)
    perfil = [(0.60, -0.02), (0.52, 0.20), (0.44, 0.45), (0.36, 0.70), (0.0, 0.92)]  # por dentro
    fora = [(0.0, 1.0), (0.24, 0.97), (0.40, 0.84), (0.47, 0.62), (0.50, 0.42), (0.51, 0.40), (0.54, 0.37), (0.54, 0.33), (0.52, 0.30), (0.58, 0.16), (0.70, 0.03), (0.69, -0.02), (0.60, -0.02)]
    m = alto * 0.8
    o = np.asarray(c) - e[1] * (alto * 0.2 + m)
    s = [1, 1, 1, 0.98, 0.9, 0.7, 1, 1, 0.7, 0.92, 1, 0.9, 0.5]
    peca_torno(p, [(a * m, b * m) for a, b in fora[::-1]], o, e, "metal", apoio=apoio, lados=18, sombra=s[::-1])
    peca_torno(p, [(a * m, b * m) for a, b in perfil[::-1]], o, e, "metal", (0.35, 0.35, 0.35), apoio, 14)
    bola(p, o + e[1] * m * -0.04, m * 0.17, "metal", (0.75, 0.75, 0.75), apoio, nu=8, nv=6)


def gema(p, c, eixos, larg, alto, apoio=None, engaste=True, fundo=0.45):
    """Pedra de âmbar oval, com o engaste de metal. z dos `eixos` = para fora."""
    e = np.asarray(eixos, float)
    k = 16
    aneis = [(1.0, 0.0), (0.92, 0.45), (0.66, 0.82), (0.30, 0.98), (0.0, 1.0)]
    a = np.linspace(0, 2 * np.pi, k + 1)
    prof = min(larg, alto) * fundo * 2
    v = np.stack([np.stack([np.cos(a) * larg * q, np.sin(a) * alto * q, np.full(k + 1, h * prof)], 1) for q, h in aneis], 1).reshape(-1, 3)
    f = grade(k + 1, len(aneis))
    V = v @ e + np.asarray(c)
    fn = np.cross(V[f[:, 1]] - V[f[:, 0]], V[f[:, 2]] - V[f[:, 0]])
    if (fn @ e[2]).sum() < 0:
        f = f[:, ::-1]
    # mais clara em cima e escura na beira, como âmbar com luz dentro
    y = v[:, 1] / alto
    bri = np.clip(0.55 + 0.30 * y + 0.35 * np.tile([0.0, 0.35, 0.7, 1.0, 1.0], k + 1), 0.35, 1.15)
    p.por("gema", V, f, v[:, :2] * 40, np.clip(np.outer(bri, AMBAR), 0, 1), apoio)
    if engaste:
        b = np.linspace(0, 2 * np.pi, 7)
        rr = min(larg, alto) * 0.17
        d = np.stack([np.cos(a), np.sin(a), 0 * a], 1)
        v = (d * [larg, alto, 0])[:, None] + d[:, None] * (rr * np.cos(b))[None, :, None] + np.array([0, 0, 1.0]) * (rr * np.sin(b) + rr * 0.4)[None, :, None]
        V = v.reshape(-1, 3) @ e + np.asarray(c)
        f = grade(k + 1, 7)
        uv = np.zeros((len(V), 2))
        luz = np.tile(0.82 + 0.18 * np.sin(b), k + 1)
        p.por("metal", V, f, uv, np.outer(luz, (1, 1, 1)), apoio)


def pena(p, base, direcao, plano, comp, larg, cores, apoio=None, arco=0.12, semente=0, materia="fixo"):
    """Pena: haste clara e as duas barbas, com falhas na beira. `plano`: para onde a face olha; `arco`: curva para trás."""
    rng = np.random.default_rng(semente)
    d = unit(direcao)
    n = unit(np.asarray(plano, float) - d * (np.asarray(plano, float) @ d))
    s = np.cross(d, n)
    k = 15
    t = np.linspace(0, 1, k)
    eixo = np.asarray(base) + d * (t * comp)[:, None] - n * (arco * comp * t ** 2)[:, None]
    u = np.array([-1, -0.55, 0, 0.55, 1.0])
    w = larg * np.clip(np.sin(np.pi * np.clip(t * 0.93 + 0.05, 0, 1)) ** 0.55, 0.05, 1) * suave(0.06, 0.24, t)
    w[-1] = larg * 0.10
    V, C = [], []
    c0, c1, c2 = (np.asarray(c, float) for c in cores)
    falha = np.ones((k, 5))
    for lado in (0, 4):
        for i in rng.choice(np.arange(4, k - 2), 3, replace=False):
            falha[i, lado] = rng.uniform(0.55, 0.75)
    for i in range(k):
        for j, uu in enumerate(u):
            ww = w[i] * uu * falha[i, j]
            # as barbas caem para a ponta da pena e formam um V raso
            q = eixo[i] + s * ww - n * abs(ww) * 0.22 + d * abs(ww) * 0.55 * (1 - 0.5 * t[i])
            V.append(q)
            cor = c0 * (1 - suave(0.45, 0.72, t[i])) + c1 * suave(0.45, 0.72, t[i])
            cor = cor * (1 - suave(0.86, 0.95, t[i])) + c2 * suave(0.86, 0.95, t[i])
            C.append(cor * (0.82 + 0.18 * (1 - abs(uu)) + 0.10 * ((i + j) % 2)))
    f = grade(k, 5)
    p.por(materia, np.array(V), f, np.stack(np.meshgrid(t * 3, u, indexing="ij"), -1).reshape(-1, 2), np.clip(C, 0, 1), apoio)
    v, f, uv, tt, aa = tubo(np.vstack([np.asarray(base) - d * comp * 0.06, eixo]) + n * 0.0002, n, np.linspace(0.0011, 0.0003, k + 1), np.linspace(0.0011, 0.0003, k + 1), 5)
    p.por(materia, v, f, uv, (0.86, 0.80, 0.68), apoio)


def folha(p, base, direcao, plano, comp, larg, cor, apoio):
    d = unit(direcao)
    n = unit(np.asarray(plano, float) - d * (np.asarray(plano, float) @ d))
    s = np.cross(d, n)
    t = np.array([0.0, 0.25, 0.55, 0.82, 1.0])
    w = np.array([0.08, 0.8, 1.0, 0.6, 0.02]) * larg
    V, C = [], []
    for i in range(5):
        for u in (-1, 0, 1):
            V.append(np.asarray(base) + d * comp * t[i] + s * w[i] * u + n * (abs(u) * w[i] * 0.45 - comp * 0.25 * t[i] ** 2))
            C.append(np.asarray(cor) * (0.72 if u == 0 else 1.0) * (0.85 + 0.15 * t[i]))
    p.por("fixo", np.array(V), grade(5, 3), np.stack(np.meshgrid(t, [0, 0.5, 1.0], indexing="ij"), -1).reshape(-1, 2), np.clip(C, 0, 1), apoio)


# ---------------------------------------------------------------- cabeça

def linha_da_testa(r, frente=0.0, lado=0.0, tras=0.0):
    """Altura de uma faixa que passa pela testa, por cima das orelhas e desce um pouco na nuca."""
    y = r.m["testa"]
    return por_angulo([(0, y + frente), (35, y + frente * 0.7), (90, y - 0.004 + lado), (140, y - 0.010 + tras), (180, y - 0.014 + tras),
                       (220, y - 0.010 + tras), (270, y - 0.004 + lado), (325, y + frente * 0.7)])


def relevo_metal(A, v, d):
    return np.where(d < 0.5, 0.55, 0.86 + 0.14 * d)


@peca("cabeca_01")
def tiara_do_sino(r):
    p = Peca()
    vt = Volta(r, linha_da_testa(r, 0.004), 0.0042)
    def topo(A):
        a = np.abs((A + 180) % 360 - 180)
        return 1 + 9.5 * np.exp(-(a / 8.5) ** 2) + 5.0 * np.exp(-((a - 23) / 6.0) ** 2) + 2.6 * np.exp(-((a - 42) / 6.0) ** 2)
    # atrás é uma fita fina; na frente a chapa sobe em pontas e fica em pé, sem deitar com a testa
    alta = Volta(r, linha_da_testa(r, 0.004), 0.0042)
    ponto0 = alta.ponto
    def em_pe(th, v=0.0, fora=0.0):
        q = ponto0(th, np.clip(v, -1, 1), fora)
        sobe = np.maximum(np.asarray(v, float) - 1, 0) * alta.alto
        a = np.radians(np.asarray(th, float))
        q = q + np.stack([-np.sin(a) * sobe * 0.16, sobe, -np.cos(a) * sobe * 0.16], -1)
        return q
    alta.ponto = em_pe
    faixa(p, alta, 0.0026, "metal", n=200, topo=topo, perfil=[(-1, 0), (-1, 0.8), (-0.8, 1), (-0.45, 1), (0.55, 1), (0.9, 0.9), (1, 0.5), (0.9, 0.05), (0.2, 0.0)], pinta=relevo_metal)
    # friso de baixo e contas na beira de cima
    for s in (-0.9,):
        th = np.linspace(0, 360, 121)
        v, f, uv, tt, aa = tubo(vt.ponto(th, s, 0.0026), np.stack([np.sin(np.radians(th)), 0 * th, np.cos(np.radians(th))], 1), 0.0011, 0.0011, 6)
        p.por("metal", v, f, uv, (0.92, 0.92, 0.92), np.repeat(vt.ponto(th, s), 7, 0))
    for th in (0, 23, -23, 42, -42):
        t = float(topo(np.array(th)))
        bola(p, em_pe(float(th), t + 0.35, 0.0015), 0.0036 if th == 0 else 0.0028, "metal", apoio=vt.ponto(float(th)))
    b0 = vt.base(0.0)
    e0 = np.stack([b0[0], unit(np.array([0, 1, -0.16])), np.cross(b0[0], unit(np.array([0, 1, -0.16])))])
    gema(p, em_pe(0.0, 4.0, 0.0028), e0, 0.0064, 0.0095, vt.ponto(0.0))
    for l in (1, -1):
        gema(p, em_pe(23.0 * l, 2.2, 0.0027), vt.base(23.0 * l), 0.0038, 0.0048, vt.ponto(23.0 * l))
    c = vt.ponto(0.0, -1.0, 0.0045)
    toro(p, c + [0, -0.0012, 0], np.eye(3)[[2, 1, 0]], 0.0020, 0.0006, "metal", apoio=vt.ponto(0.0), nu=10, nv=5)
    sino(p, c + [0, -0.0022, 0.0004], np.eye(3), 0.0190, vt.ponto(0.0))
    return p


@peca("cabeca_02")
def diadema(r):
    p = Peca()
    y = r.m["testa"]
    ya = por_angulo([(0, y - 0.017), (9, y - 0.010), (28, y + 0.002), (60, y + 0.003), (90, y + 0.0), (150, y - 0.008), (180, y - 0.010), (210, y - 0.008), (270, y), (300, y + 0.003), (332, y + 0.002), (351, y - 0.010)])
    vt = Volta(r, ya, 0.004)
    th = np.linspace(0, 360, 181)
    a = np.radians(th)
    fora = np.stack([np.sin(a), 0 * a, np.cos(a)], 1)
    for i in range(3):  # três fios torcidos
        f1 = a * 15 + i * 2 * np.pi / 3
        eixo = vt.ponto(th, 0.44 * np.sin(f1), 0.0018 + 0.0014 * np.cos(f1))
        v, f, uv, tt, aa = tubo(eixo, fora, 0.0016, 0.0016, 5)
        luz = np.repeat(0.78 + 0.22 * np.cos(f1), 6)
        p.por("metal", v, f, uv, np.outer(luz, (1, 1, 1)), np.repeat(vt.ponto(th), 6, 0))
    for th0, w, h in ((0, 0.0070, 0.0090), (19, 0.0044, 0.0054), (-19, 0.0044, 0.0054), (37, 0.0034, 0.0040), (-37, 0.0034, 0.0040)):
        gema(p, vt.ponto(float(th0), 0.0, 0.0022), vt.base(float(th0)), w, h, vt.ponto(float(th0)))
    # gota pendurada
    ap = vt.ponto(0.0)
    c = vt.ponto(0.0, 0.0, 0.0050) + [0, -0.0110, 0]
    toro(p, c, np.eye(3)[[2, 1, 0]], 0.0018, 0.0005, "metal", apoio=ap, nu=10, nv=5)
    gota(p, c + [0, -0.0016, 0], np.eye(3), 0.0140, ap)
    return p


def gota(p, c, eixos, alto, apoio, capa=True):
    """Gota de âmbar com capinha de metal; `c` = topo."""
    e = np.asarray(eixos, float)
    perfil = [(0.0, 0.0), (0.16, 0.02), (0.30, 0.12), (0.36, 0.28), (0.33, 0.46), (0.22, 0.66), (0.11, 0.84), (0.0, 1.0)]
    o = np.asarray(c) - e[1] * alto
    v, f, uv = torno([(a * alto, b * alto) for a, b in perfil], o, e, 14)
    h = np.tile([b for _, b in perfil], 15)
    p.por("gema", v, f, uv, np.clip(np.outer(0.62 + 0.5 * h, AMBAR), 0, 1), apoio)
    if capa:
        peca_torno(p, [(0.24 * alto, 0.70 * alto), (0.20 * alto, 0.78 * alto), (0.10 * alto, 0.94 * alto), (0.0, 1.0 * alto)], o, e, "metal", apoio=apoio, lados=12)


@peca("cabeca_03")
def faixa_de_pano(r):
    p = Peca()
    vt = Volta(r, linha_da_testa(r, 0.006, 0.004, 0.004), 0.0165, 0.0016)
    no = 148.0
    def dobras(A, v):
        a = np.radians(A)
        perto = np.exp(-(((A - no + 180) % 360 - 180) / 38.0) ** 2)
        return 0.0014 * np.sin(v * 5.2 + 1.3 * np.sin(a * 2.0) + a * 1.0) + 0.0022 * perto * np.sin(v * 9.0 + a * 3) + 0.0008 * np.sin(v * 11 + a * 5)
    def aperta(A):
        return 1 - 0.55 * np.exp(-(((A - no + 180) % 360 - 180) / 20.0) ** 2)
    def luz(A, v, d):
        return np.where(d < 0.5, 0.6, 0.86) + 90 * dobras(A, v) * (d > 0.5)
    per = [(-1, 0), (-1.0, 0.7)] + [(v, 1.0) for v in np.linspace(-0.92, 0.92, 11)] + [(1.0, 0.7), (1, 0)]
    faixa(p, vt, 0.0030, "pano", n=132, topo=lambda A: aperta(A), fundo=lambda A: -aperta(A), perfil=per, pinta=luz, dobra=dobras)
    # nó e as duas pontas do pano
    ap = vt.ponto(no)
    b = vt.base(no)
    c = vt.ponto(no, 0.0, 0.0072)
    v, f, uv = esfera(c, 1.0, (0.0105, 0.0125, 0.0082), 16, 11, b)
    q = (v - c) @ b.T
    rel = np.sin(q[:, 1] * 620 + q[:, 0] * 260)
    v = v + b[2] * (rel * 0.0009)[:, None]
    p.por("pano", v, f, uv * 3, np.repeat((0.84 + 0.14 * rel)[:, None], 3, 1), ap)
    for i, (abre, comp, solta) in enumerate(((-0.35, 0.115, 0.010), (0.30, 0.090, 0.016))):
        k = 14
        t = np.linspace(0, 1, k)
        lado = b[0] * abre
        eixo = c + (unit(lado + b[1] * -0.55 + b[2] * 0.4) * 0.016)[None] * suave(0, 0.25, t)[:, None] \
            + np.array([0, -1.0, 0]) * (comp * t)[:, None] + lado * (0.020 * np.sin(t * 2.2))[:, None] + b[2] * (solta * np.sin(t * np.pi * 0.9) + 0.003 * np.sin(t * 9 + i))[:, None]
        larg = 0.0045 + 0.0078 * suave(0, 0.45, t)
        T = tangentes(eixo)
        nn = unit(b[2] - T * (T @ b[2])[:, None])
        s = np.cross(T, nn)
        us = np.linspace(-1, 1, 7)
        onda = 0.0016 * np.sin(us[None] * 4.2 + t[:, None] * 3 + i) * suave(0, 0.3, t)[:, None]
        corte = (0.010 * np.abs(us) if i == 0 else 0.008 * (us + 1) / 2)[None] * (t[:, None] > 0.99)
        V = eixo[:, None] + s[:, None] * (larg[:, None] * us)[..., None] + nn[:, None] * onda[..., None] + np.array([0, -1.0, 0]) * corte[..., None]
        L = np.clip(0.80 + 110 * onda + 0.08 * (1 - t[:, None]), 0.5, 1)
        f = grade(k, 7)
        p.por("pano", V.reshape(-1, 3), f, np.stack(np.meshgrid(t * 5, us, indexing="ij"), -1).reshape(-1, 2), np.repeat(L.reshape(-1, 1), 3, 1), ap)
    return p


@peca("cabeca_04")
def coroa_de_galhos(r):
    p = Peca()
    rng = np.random.default_rng(44)
    vt = Volta(r, linha_da_testa(r, 0.007, 0.004, 0.002), 0.010, 0.0012)
    th = np.linspace(0, 360, 121)
    a = np.radians(th)
    fora = np.stack([np.sin(a), 0 * a, np.cos(a)], 1)
    fios = []
    for i in range(4):
        fase = i * 2 * np.pi / 4
        n1 = 5 + (i % 2)
        ang = a * n1 + fase
        eixo = vt.ponto(th, 0.62 * np.sin(ang) + 0.12 * np.sin(a * 3 + i), 0.0050 + 0.0036 * np.cos(ang))
        g = (0.0031 - 0.0004 * i) * (1 + 0.18 * np.sin(a * 13 + i * 2))
        g[-1] = g[0]
        v, f, uv, tt, aa = tubo(eixo, fora, g, g, 6, escala_uv=30)
        luz = np.clip(0.80 + 0.22 * np.sin(aa) + 0.10 * np.repeat(np.sin(a * 31 + i), 7), 0.45, 1.15)
        cor = (MADEIRA * [1.0, 0.98, 0.95]) * (1 + 0.12 * (i - 1.5) / 1.5)
        p.por("fixo", v, f, uv, np.clip(np.outer(luz, cor), 0, 1), np.repeat(vt.ponto(th), 7, 0))
        fios.append(eixo)
    # galhinhos que saem para cima, folhas e frutinhas
    for th0 in (14, 40, 66, 97, 131, 164, 199, 231, 262, 292, 318, 344):
        th0 = th0 + rng.uniform(-4, 4)
        b = vt.base(th0)
        ap = vt.ponto(th0)
        o = vt.ponto(th0, 0.3, 0.006)
        frente = max(np.cos(np.radians(th0)), 0)
        comp = rng.uniform(0.017, 0.026) + 0.014 * frente
        lado = b[0] * rng.uniform(-0.6, 0.6)
        eixo = o + np.linspace(0, 1, 6)[:, None] * comp * unit(b[1] + b[2] * 0.30 + lado) + b[2] * (0.004 * np.sin(np.linspace(0, 2.6, 6)))[:, None]
        g = np.linspace(0.0021, 0.0006, 6)
        v, f, uv, tt, aa = tubo(eixo, b[2], g, g, 5, escala_uv=30)
        p.por("fixo", v, f, uv, np.outer(0.75 + 0.2 * np.sin(aa) + 0.2 * tt, MADEIRA), ap)
        for j in range(3):
            q = eixo[2 + j]
            d = unit(b[1] * rng.uniform(0.2, 0.9) + b[0] * rng.uniform(0.6, 1.0) * (1 if j % 2 else -1) + b[2] * rng.uniform(0.2, 0.6))
            cor = [np.array([0.42, 0.52, 0.22]), np.array([0.55, 0.58, 0.25]), np.array([0.72, 0.48, 0.18])][rng.integers(3)]
            folha(p, q, d, b[2] + b[1] * 0.4, rng.uniform(0.013, 0.018), rng.uniform(0.0038, 0.005), cor, ap)
        for j in range(rng.integers(1, 4)):
            q = o + b[0] * rng.uniform(-0.007, 0.007) + b[1] * rng.uniform(-0.006, 0.002) + b[2] * rng.uniform(0.003, 0.0055)
            bola(p, q, rng.uniform(0.0023, 0.0031), "fixo", (0.74, 0.14, 0.09), ap, nu=8, nv=6)
    return p


@peca("cabeca_05")
def faixa_com_penas(r):
    p = Peca()
    vt = Volta(r, linha_da_testa(r, 0.004), 0.0085)
    costura = lambda A, v, d: np.where(d < 0.5, 0.55, 0.92 - 0.14 * (np.abs(v) > 0.8))
    faixa(p, vt, 0.0028, "fixo", COURO, n=120, perfil=[(-1, 0), (-1, 0.7), (-0.88, 1), (-0.6, 1.08), (0, 1.15), (0.6, 1.08), (0.88, 1), (1, 0.7), (1, 0)], pinta=costura)
    # losangos claros bordados na frente e nos lados
    for k in range(-7, 8):
        th = k * 13.0
        c = vt.ponto(th, 0.0, 0.0034)
        b = vt.base(th)
        w, h = (0.0052, 0.0052) if k % 2 == 0 else (0.0024, 0.0024)
        v = np.array([[w, 0, 0], [0, h, 0], [-w, 0, 0], [0, -h, 0], [0, 0, 0.0010]])
        f = np.array([[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]])
        p.por("pano" if k % 2 == 0 else "fixo", v @ b + c, f, None, (0.95, 0.95, 0.95) if k % 2 == 0 else COURO_CLARO * 1.25, vt.ponto(th))
    th0 = 62.0
    b = vt.base(th0)
    ap = vt.ponto(th0)
    o = vt.ponto(th0, 0.0, 0.0050)
    cores = [((0.36, 0.24, 0.16), (0.90, 0.84, 0.72), (0.16, 0.12, 0.10)), ((0.80, 0.72, 0.58), (0.55, 0.36, 0.20), (0.20, 0.14, 0.11)), ((0.30, 0.21, 0.15), (0.72, 0.52, 0.30), (0.14, 0.11, 0.09))]
    for i, (inc, comp, larg) in enumerate(((0.30, 0.150, 0.0155), (0.75, 0.128, 0.0142), (1.30, 0.102, 0.0125))):
        d = unit(b[1] * np.cos(inc) + b[0] * np.sin(inc) + b[2] * 0.10)
        # cada pena com o seu apoio: no jogo elas se abrem, uma por uma, por cima do cabelo cheio (adornos_cabelo.gd)
        pena(p, o + d * 0.004 + b[2] * (0.0010 * (2 - i)), d, b[2], comp, larg, cores[i], vt.ponto(th0 + 0.4 * (i + 1)), 0.10, 50 + i)
    gema(p, o, b, 0.0066, 0.0066, ap)
    # tirinhas com contas penduradas
    for i, (dx, comp) in enumerate(((-0.0035, 0.034), (0.0035, 0.026))):
        k = 7
        t = np.linspace(0, 1, k)
        eixo = o + b[0] * dx + np.array([0, -1.0, 0]) * (0.004 + comp * t)[:, None] + b[2] * (0.0015 + 0.004 * np.sin(t * 2.5))[:, None]
        v, f, uv, tt, aa = tubo(eixo, b[2], 0.0010, 0.0010, 5)
        p.por("fixo", v, f, uv, COURO_CLARO, ap)
        bola(p, eixo[-1], 0.0030, "metal", apoio=ap)
        bola(p, eixo[-2] + [0, 0.0006, 0], 0.0026, "fixo", (0.72, 0.18, 0.12), ap)
    return p


def chifre(p, base, eixos, comp, raio, lado, apoio, n=22):
    """Chifre curvo com anéis. `eixos`: x para o lado, y para cima, z para fora."""
    e = np.asarray(eixos, float)
    t = np.linspace(0, 1, n)
    ang = t * 1.75
    x = lado * (np.sin(ang) * 0.62) * comp * 0.8
    y = (1 - np.cos(ang * 0.96)) * comp * 0.72 + t * comp * 0.22
    z = np.sin(t * np.pi) * comp * 0.10 - t ** 2 * comp * 0.12
    eixo = np.asarray(base) + np.stack([x, y, z], 1) @ e
    g = raio * (1 - t) ** 0.72 + 0.0005
    g = g * (1 + 0.075 * np.sin(t * 58) * (1 - suave(0.55, 0.85, t)))
    v, f, uv, tt, aa = tubo(eixo, e[2], g, g, 12, tampas=True)
    anelado = np.sin(tt * 58) * (1 - suave(0.55, 0.85, tt))
    cor = OSSO * (0.50 + 0.45 * suave(0.0, 0.55, tt) + 0.10 * anelado)[:, None]
    cor = cor * (1 - suave(0.80, 1.0, tt)[:, None] * 0.45)
    p.por("fixo", v, f, uv, np.clip(cor, 0, 1), apoio)


@peca("cabeca_06")
def tiara_de_chifres(r):
    p = Peca()
    vt = Volta(r, linha_da_testa(r, 0.006), 0.0060)
    def fundo(A):
        a = np.abs((A + 180) % 360 - 180)
        return -1 - 1.5 * np.exp(-(a / 7.0) ** 2)
    faixa(p, vt, 0.0026, "metal", n=150, fundo=fundo, perfil=[(-1, 0), (-1, 0.8), (-0.84, 1.25), (-0.62, 1.0), (0.62, 1.0), (0.84, 1.25), (1, 0.8), (1, 0)], pinta=lambda A, v, d: np.where(d < 0.5, 0.55, np.where(d > 1.1, 1.0, 0.72)))
    for l in (1, -1):
        th = 40.0 * l
        b = vt.base(th)
        c = vt.ponto(th, 0.35, 0.0030)
        ap = vt.ponto(th)
        cima = unit(b[1] * 0.55 + b[2] * 0.85)
        e = np.stack([unit(b[0] - cima * (b[0] @ cima)), cima, np.cross(unit(b[0] - cima * (b[0] @ cima)), cima)])
        peca_torno(p, [(0.0118, -0.006), (0.0124, -0.002), (0.0124, 0.001), (0.0112, 0.0035), (0.0112, 0.006), (0.0118, 0.0072), (0.0104, 0.0084), (0.0070, 0.0086)], c, e, "metal", apoio=ap, lados=18)
        # o chifre abre para o lado e sobe
        cc = np.stack([np.array([1.0, 0, 0]), np.array([0, 1.0, 0]), np.array([0, 0, 1.0])])
        chifre(p, c + cima * 0.005, np.stack([unit(cc[0] * 0.9 + b[2] * 0.25 * 0), unit(cima * 0.55 + cc[1] * 0.75), unit(b[2])]), 0.098, 0.0118, l, ap)
    gema(p, vt.ponto(0.0, -0.45, 0.0026), vt.base(0.0), 0.0044, 0.0062, vt.ponto(0.0))
    for th in (12, 22, -12, -22, 60, -60, 74, -74):
        bola(p, vt.ponto(float(th), 0.0, 0.0026), 0.0017, "metal", apoio=vt.ponto(float(th)), nu=8, nv=5)
    return p


@peca("cabeca_07")
def oculos_de_forja(r):
    p = Peca()
    vt = Volta(r, linha_da_testa(r, 0.014, 0.004, -0.002), 0.0085)
    faixa(p, vt, 0.0026, "fixo", COURO, n=120, pinta=lambda A, v, d: np.where(d < 0.5, 0.55, 0.95 - 0.16 * (np.abs(v) > 0.8)))
    for l in (1, -1):
        th = 24.0 * l
        b = vt.base(th)
        ap = vt.ponto(th)
        # as lentes olham quase para a frente, inclinadas como a testa
        z = unit(b[2] * 0.55 + vt.base(0.0)[2] * 0.6)
        y = unit(b[1] - z * (b[1] @ z))
        e = np.stack([np.cross(y, z), y, z])
        c = vt.ponto(th, 0.0, 0.0010)
        eixo = np.stack([e[0], z, -y])  # torno em volta de z
        R = 0.0205
        peca_torno(p, [(R * 0.80, -0.010), (R * 1.04, -0.008), (R * 1.08, -0.002), (R * 1.00, 0.004)], c, eixo, "fixo", COURO * 0.8, ap, 22)
        peca_torno(p, [(R * 0.98, 0.003), (R * 1.08, 0.004), (R * 1.08, 0.0065), (R * 0.98, 0.0075), (R * 0.96, 0.0125), (R * 1.06, 0.0135), (R * 1.06, 0.0165), (R * 0.95, 0.0178), (R * 0.82, 0.0172), (R * 0.80, 0.0130)], c, eixo, "metal", apoio=ap, lados=24,
                   sombra=[0.6, 1, 1, 0.65, 0.7, 1, 1, 1, 0.85, 0.5])
        # lente de âmbar abaulada
        peca_torno(p, [(R * 0.82, 0.0135), (R * 0.60, 0.0152), (R * 0.32, 0.0162), (0.0, 0.0166)], c, eixo, "gema", AMBAR * [0.85, 0.75, 0.8], ap, 22, [0.55, 0.75, 0.95, 1.0])
        for k in range(6):
            a = np.radians(k * 60 + 30)
            bola(p, c + (e[0] * np.cos(a) + e[1] * np.sin(a)) * R * 1.03 + z * 0.0100, 0.0016, "metal", (0.8, 0.8, 0.8), ap, nu=7, nv=5)
    # ponte entre as duas
    c0, z0 = vt.ponto(0.0, 0.0, 0.0085), vt.base(0.0)
    k = np.linspace(-1, 1, 9)
    eixo = c0 + z0[0] * (k * 0.0125)[:, None] + z0[1] * (0.002 * (1 - k ** 2))[:, None] + z0[2] * (0.002 * (1 - k ** 2) - 0.001)[:, None]
    v, f, uv, tt, aa = tubo(eixo, z0[2], 0.0034, 0.0020, 8)
    p.por("metal", v, f, uv, (0.9, 0.9, 0.9), vt.ponto(0.0))
    # fivelas do couro
    for th in (66.0, -66.0):
        b = vt.base(th)
        c = vt.ponto(th, 0.0, 0.0032)
        for q0, q1 in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            a0 = c + b[0] * q0[0] * 0.0058 + b[1] * q0[1] * 0.0105
            a1 = c + b[0] * q1[0] * 0.0058 + b[1] * q1[1] * 0.0105
            v, f, uv, tt, aa = tubo(np.linspace(a0, a1, 3), b[2], 0.0013, 0.0013, 6, tampas=True)
            p.por("metal", v, f, uv, (0.92, 0.92, 0.92), vt.ponto(th))
    return p


# ---------------------------------------------------------------- olhos

def tira_do_tapa_olho(r, p, lado, chapa, materia="fixo", cor=COURO):
    """A tira que sai de debaixo da placa do tapa-olho, passa rente por cima da orelha do mesmo lado e sobe pela testa do
    outro lado."""
    ox, oy = r.m["olho"]
    y = r.m["testa"]
    sobe = [(18, oy + 0.022), (30, oy + 0.012), (46, oy + 0.014), (70, oy + 0.028), (92, y - 0.012), (140, y - 0.014), (180, y - 0.004), (225, y + 0.012),
            (270, y + 0.020), (310, y + 0.017), (345, y + 0.000), (2, oy + 0.040)]
    vt = Volta(r, por_angulo([(a * lado, h) for a, h in sobe]), 0.0040)
    faixa(p, vt, 0.0020, materia, cor, n=150, pinta=lambda A, v, d: np.where(d < 0.5, 0.55, 0.95 - 0.12 * (np.abs(v) > 0.8)), ajusta=chapa.por_baixo)
    return vt


class Chapa:
    """Placa abaulada sobre o olho, encostada na pele em toda a volta. `P`: pontos (volta, do meio à beira, 3);
    `rho`: 0 no meio, 1 na beira."""

    def __init__(self, r, lado, larg, alto, bojo, desce=0.0, n=40, k=9, forma=2.3, folga=0.0010):
        ox, oy = r.m["olho"]
        self.lado, self.larg, self.alto, self.forma = lado, larg, alto, forma
        self.cx, self.cy = ox * 1.02, oy - 0.001 + desce
        self.a = np.linspace(0, 2 * np.pi, n + 1)
        rho = np.linspace(0, 1, k)
        e = self.contorno(self.a)
        X = self.cx + (e * np.cos(self.a))[:, None] * larg * rho
        Y = self.cy + (e * np.sin(self.a))[:, None] * alto * rho
        q, nn = r.pele.frente(X.ravel() * lado, Y.ravel(), 0.014)
        q = q.reshape(n + 1, k, 3)
        # por dentro a placa passa reta por cima do olho: altura da beira de cada raio, mais o bojo
        beira = q[:, -1:]
        meio = beira[:-1, 0].mean(0)
        z = beira[..., 2] * rho ** 1.0 + meio[2] * (1 - rho)
        z = np.maximum(z, q[..., 2]) + bojo * (1 - rho ** 2.4) + folga
        self.P = np.stack([q[..., 0], q[..., 1], z], -1)
        self.P[:, 0] = self.P[:-1, 0].mean(0)
        self.rho = np.tile(rho, (n + 1, 1))
        f = grade(n + 1, k)
        nn = normais(self.P.reshape(-1, 3), f).reshape(self.P.shape)
        self.N = nn * np.sign(nn[..., 2].sum())

    def contorno(self, a):
        return (np.abs(np.cos(a)) ** self.forma + np.abs(np.sin(a)) ** self.forma) ** (-1 / self.forma)

    def ate(self, a, dist):
        """O rho que fica a `dist` metros do meio, no ângulo `a`."""
        e = self.contorno(a)
        return dist / np.hypot(e * np.cos(a) * self.larg, e * np.sin(a) * self.alto)

    def em(self, a, rho, fora=0.0):
        """Ponto da placa e a normal dela, `fora` metros acima."""
        a, rho = np.broadcast_arrays(np.asarray(a, float) % (2 * np.pi), np.asarray(rho, float))
        x = a / (2 * np.pi) * (self.P.shape[0] - 1)
        y = np.clip(rho, 0, 0.99999) * (self.P.shape[1] - 1)
        i, j = x.astype(int), y.astype(int)
        u, v = (x - i)[..., None], (y - j)[..., None]
        q, n = ((g[i, j] * (1 - v) + g[i, j + 1] * v) * (1 - u) + (g[i + 1, j] * (1 - v) + g[i + 1, j + 1] * v) * u for g in (self.P, self.N))
        n = unit(n)
        return q + n * np.asarray(fora, float)[..., None], n

    def por_baixo(self, V, ap):
        """A tira perto da placa: afina, passa por baixo da beira e some no meio, onde ninguém vê."""
        u, w = (V[:, 0] * self.lado - self.cx) / self.larg, (V[:, 1] - self.cy) / self.alto
        a = np.arctan2(w, u)
        rho = np.where(V[:, 2] > 0, np.hypot(u, w) / self.contorno(a), 9.0)
        V = ap + (V - ap) * (0.2 + 0.8 * suave(1.0, 1.3, rho))[:, None]
        q, _ = self.em(a, rho)
        V[:, 2] = np.where(rho < 1.0, np.minimum(V[:, 2], q[:, 2] - 0.0007), V[:, 2])
        return V, rho > 0.7


def no_rosto(r):
    """Apoio do que fica no rosto e não pode sair do lugar com o cabelo: a ponta do nariz, onde nenhum corte passa."""
    return r.pele.frente([0.0], [r.m["nariz"] + 0.012], 0.01)[0][0]


def placa(p, chapa, ap, materia, cor, gross, pinta=None):
    P = chapa.P
    n, k = P.shape[:2]
    f = grade(n, k)
    V = P.reshape(-1, 3)
    fn = np.cross(V[f[:, 1]] - V[f[:, 0]], V[f[:, 2]] - V[f[:, 0]])
    if fn[:, 2].sum() < 0:
        f = f[:, ::-1]
    c = np.tile(np.asarray(cor, float), (len(V), 1))
    if pinta is not None:
        c = np.clip(c * pinta.reshape(-1, 1), 0, 1)
    p.por(materia, V, f, V[:, :2] * 60, c, ap)
    # a beira, com grossura
    b = P[:, -1]
    T = tangentes(np.vstack([b[-2], b, b[1]]))[1:-1]
    v, fb, uv, tt, aa = tubo(b + [0, 0, gross * 0.3], np.array([0, 0, 1.0]), gross, gross, 7)
    p.por(materia, v, fb, uv, np.asarray(cor) * 0.85, ap)


def tapa_olho_couro(r, lado):
    p = Peca()
    ch = Chapa(r, lado, 0.0285, 0.0225, 0.0045, 0.002)
    tira_do_tapa_olho(r, p, lado, ch)
    A = np.tile(ch.a[:, None], (1, ch.rho.shape[1]))
    luz = 0.92 - 0.16 * (np.abs(ch.rho - 0.86) < 0.06) + 0.06 * np.sin(A * 3 + ch.rho * 5)
    ap = no_rosto(r)
    placa(p, ch, ap, "fixo", COURO * 0.9, 0.0016, pinta=luz)
    # costura em volta
    passo = 2 * np.pi / 40
    for i in range(40):
        m, nn = ch.em(np.linspace(i + 0.22, i + 0.78, 3) * passo, 0.825, 0.0004)
        v, f, uv, tt, aa = tubo(m, nn, 0.00075, 0.0006, 4)
        p.por("fixo", v, f, uv, COURO_CLARO * 1.2, ap)
    return p


@peca("olhos_01")
def tapa_olho_esquerdo(r):
    return tapa_olho_couro(r, 1)


@peca("olhos_02")
def tapa_olho_direito(r):
    return tapa_olho_couro(r, -1)


@peca("olhos_03")
def tapa_olho_de_metal(r):
    p = Peca()
    ch = Chapa(r, 1, 0.0300, 0.0255, 0.0050, 0.001, n=44, k=11, forma=2.8)
    tira_do_tapa_olho(r, p, 1, ch)
    ap = no_rosto(r)
    placa(p, ch, ap, "metal", (0.86, 0.86, 0.86), 0.0017, pinta=np.where(np.abs(ch.rho - 0.8) < 0.06, 0.55, 1.0))
    # sol gravado: aro, raios em relevo e a pedra no meio, tudo deitado na curva da placa
    a = np.linspace(0, 2 * np.pi * 26 / 24, 27)
    m, nn = ch.em(a, ch.ate(a, 0.0088), 0.0002)
    v, f, uv, tt, aa = tubo(m, nn, 0.0011, 0.0011, 6)
    p.por("metal", v, f, uv, np.repeat((0.80 + 0.20 * np.sin(aa))[:, None], 3, 1), ap)
    c, n = ch.em(0.0, 0.0)
    x = unit(np.cross([0, 1.0, 0], n))
    gema(p, c, np.stack([x, np.cross(n, x), n]), 0.0042, 0.0042, ap)
    for k in range(12):
        a = k * np.pi / 6
        m, nn = ch.em(a, np.linspace(ch.ate(a, 0.0112), 0.71, 5), 0.0003)
        v, f, uv, tt, aa = tubo(m, nn, np.array([0.0015, 0.0016, 0.0013, 0.0008, 0.0002]), 0.0008, 5)
        p.por("metal", v, f, uv, (1, 1, 1), ap)
    for k in range(8):
        bola(p, ch.em((k + 0.5) * np.pi / 4, 0.9, 0.0003)[0], 0.0021, "metal", (1, 1, 1), ap, nu=8, nv=6)
    return p


def lente(p, c, e, R, apoio, cor=(0.80, 0.92, 0.96, 0.10)):
    k = 20
    a = np.linspace(0, 2 * np.pi, k + 1)
    v = np.vstack([np.asarray(c) + (np.cos(a)[:, None] * e[0] + np.sin(a)[:, None] * e[1]) * R, np.asarray(c) + e[2] * R * 0.10])
    f = np.array([[k + 1, i, i + 1] for i in range(k)])
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    if (fn @ e[2]).sum() < 0:
        f = f[:, ::-1]
    p.por("vidro", v, f, None, cor, apoio)


def haste(r, s0, l, folga=0.0044):
    """Linha da haste dos óculos: sai do aro em `s0`, corre reta por fora da têmpora, passa por cima da orelha e desce
    escondida atrás dela. `folga`: por fora do cabelo raspado, que fica a 3 mm da pele."""
    y, z = r.m["orelha_y"], r.m["orelha_z"]
    ida, volta = 22, 9
    t = np.linspace(0, 1, ida)
    Y = np.r_[s0[1] + (y - s0[1]) * t, y - 0.034 * np.sin(np.linspace(0, 1, volta + 1)[1:] * 1.15) ** 1.6]
    Z = np.r_[s0[2] + (z - s0[2]) * t, z - 0.026 * np.sin(np.linspace(0, 1, volta + 1)[1:] * np.pi / 2)]
    o = np.stack([0 * Y, Y, Z], 1)
    x, _ = r.pele.raios(o, [l, 0, 0.0], True, ~r.pele.orelha)
    bom = ~np.isnan(x)
    k = np.arange(len(x))
    x = np.interp(k, k[bom], x[bom]) + np.r_[np.full(ida, folga), np.linspace(folga, 0.0022, volta)]
    # estica como um arame: reta onde a pele deixa
    X = x.copy()
    X[0] = s0[0] * l
    for _ in range(400):
        X[1:ida] = np.maximum(x[1:ida], (X[:ida - 1] + X[2:ida + 1]) / 2)
    return curva(np.stack([X * l, Y, Z], 1), 34)


@peca("olhos_04")
def oculos_redondos(r):
    p = Peca()
    ox, oy = r.m["olho"]
    # descansam no nariz: a ponte encosta na pele e as lentes passam na frente dos cílios
    ap = no_rosto(r)
    R = 0.0235
    beira = [r.pele.frente(ox * 1.04 + R * np.cos(a), oy - 0.003 + R * np.sin(a), 0.01)[0] for a in (np.linspace(0, 2 * np.pi, 16),)][0]
    for l in (1, -1):
        z = unit(np.array([0.16 * l, -0.05, 1.0]))
        x = unit(np.cross([0, 1.0, 0], z))
        e = np.stack([x, np.cross(z, x), z])
        c = np.array([(ox * 1.04) * l, oy - 0.003, 0.0])
        # a lente fica o mais perto que dá sem encostar
        d = (beira * [l, 1, 1] - c) @ z
        dentro = np.sqrt((((beira * [l, 1, 1] - c) - np.outer(d, z)) ** 2).sum(1))
        c = c + [0, 0, (np.percentile(d, 92) + 0.0022) / z[2]]
        toro(p, c, e, R, 0.00155, "metal", apoio=ap, nu=36, nv=8)
        lente(p, c, e, R * 0.98, ap)
        s0 = c + e[0] * R * l + e[1] * 0.004
        v, f, uv, tt, aa = tubo(haste(r, s0, l), np.array([l, 0, 0.0]), 0.0013, 0.0010, 6, tampas=True)
        p.por("metal", v, f, uv, (0.92, 0.92, 0.92), ap)
        bola(p, s0, 0.0024, "metal", apoio=ap, nu=8, nv=6)
        if l == 1:
            cs = [c]
        else:
            cs.append(c)
    # ponte em arco por cima do nariz
    q1, q0 = cs
    a0, a1 = q0 + [R * 0.93, R * 0.36, 0.0008], q1 + [-R * 0.93, R * 0.36, 0.0008]
    topo = (a0 + a1) / 2
    topo[2] = max(topo[2] + 0.002, r.pele.frente([0.0], [topo[1] + 0.003], 0.01)[0][0, 2] + 0.0022)
    eixo = curva([a0, a0 * 0.6 + topo * 0.4 + [0, 0.003, 0.0005], topo + [0, 0.004, 0], a1 * 0.6 + topo * 0.4 + [0, 0.003, 0.0005], a1], 13)
    v, f, uv, tt, aa = tubo(eixo, np.array([0, 0, 1.0]), 0.0016, 0.0013, 7)
    p.por("metal", v, f, uv, (1, 1, 1), ap)
    return p


def corrente(p, eixo, raio, apoio, passo=0.0042):
    """Corrente de elos ao longo de `eixo`."""
    s = np.linalg.norm(np.diff(eixo, axis=0), axis=1).sum()
    n = max(int(s / passo), 2)
    c = curva(eixo, n)
    T = tangentes(c)
    for i in range(n):
        b = base_de(T[i], [0, 0, 1.0])
        x = b[0] if i % 2 else b[2]
        z = np.cross(x, T[i])
        toro_oval(p, c[i], np.stack([T[i], x, z]), passo * 0.60, raio * 1.6, raio * 0.55, apoio)


def toro_oval(p, c, e, a, b, r, apoio, nu=10, nv=5):
    u = np.linspace(0, 2 * np.pi, nu + 1)
    w = np.linspace(0, 2 * np.pi, nv + 1)
    d = np.cos(u)[:, None] * e[0] * a + np.sin(u)[:, None] * e[1] * b
    n = unit(np.cos(u)[:, None] * e[0] * b + np.sin(u)[:, None] * e[1] * a)
    v = np.asarray(c) + d[:, None] + n[:, None] * (r * np.cos(w))[None, :, None] + np.asarray(e[2])[None, None] * (r * np.sin(w))[None, :, None]
    f = grade(nu + 1, nv + 1)
    if np.linalg.det(np.asarray(e)) < 0:
        f = f[:, ::-1]
    p.por("metal", v.reshape(-1, 3), f, None, np.repeat(np.tile(0.8 + 0.2 * np.cos(w), nu + 1)[:, None], 3, 1), apoio)


@peca("olhos_05")
def monoculo(r):
    p = Peca()
    l = 1
    ox, oy = r.m["olho"]
    R = 0.0238
    a = np.linspace(0, 2 * np.pi, 16)
    beira = r.pele.frente(ox * 1.03 + R * np.cos(a), oy - 0.003 + R * np.sin(a), 0.01)[0]
    z = unit(np.array([0.24, -0.04, 1.0]))
    x = unit(np.cross([0, 1.0, 0], z))
    e = np.stack([x, np.cross(z, x), z])
    c = np.array([ox * 1.03, oy - 0.003, 0.0])
    d = (beira - c) @ z
    c = c + [0, 0, (np.percentile(d, 85) + 0.0016) / z[2]]
    ap = no_rosto(r)
    toro(p, c, e, R, 0.0020, "metal", apoio=ap, nu=36, nv=8)
    toro(p, c - z * 0.0014, e, R * 0.98, 0.0014, "metal", (0.8, 0.8, 0.8), ap, 36, 6)
    lente(p, c, e, R * 0.98, ap)
    # corrente do aro até a orelha, caindo pela bochecha
    s0 = c + e[0] * R * 0.80 - e[1] * R * 0.62
    toro(p, s0 + [0.0012, -0.0014, 0], np.eye(3), 0.0022, 0.0006, "metal", apoio=ap, nu=10, nv=5)
    xo, yo, zo = r.m["lobo"]
    k = np.linspace(0, 1, 9)
    ini, fim = s0 + [0.0016, -0.0034, 0], np.array([xo + 0.004, yo + 0.004, zo + 0.012])
    m = ini * (1 - k)[:, None] + fim * k[:, None]
    m[:, 1] -= 0.030 * 4 * k * (1 - k)
    # por fora da bochecha
    q = r.pele.volta(np.array([0, 0, 0.0]) + [0, 1.70, 0], m - np.array([0, 1.70, 0]))
    dm, dq = np.linalg.norm(m - [0, 1.70, 0], axis=1), np.linalg.norm(q - [0, 1.70, 0], axis=1)
    m = np.array([0, 1.70, 0]) + (m - [0, 1.70, 0]) * (np.maximum(dm, dq + 0.0026) / dm)[:, None]
    corrente(p, m, 0.0010, ap, 0.0046)
    return p


# ---------------------------------------------------------------- orelhas

def nas_duas(r, f):
    """Monta o brinco `f(peça, lobo, lado)` nas duas orelhas."""
    p = Peca()
    x, y, z = r.m["lobo"]
    for l in (1, -1):
        f(p, np.array([x * l, y, z]), l)
    return p


def gancho(p, o, l, R=0.0042, apoio=None):
    """Argolinha que atravessa o lobo; devolve onde a peça pendura."""
    e = np.stack([np.array([0, 0, 1.0]), np.array([0, 1.0, 0]), np.array([1.0, 0, 0])])
    c = o + [0.0008 * l, -R * 0.55, 0]
    toro(p, c, np.stack([np.array([1.0, 0, 0]), np.array([0, 1.0, 0]), np.array([0, 0, 1.0])]), R, 0.00085, "metal", apoio=apoio, nu=16, nv=6)
    return c + [0, -R, 0]


@peca("orelhas_01")
def argolas(r):
    def f(p, o, l):
        R = 0.0165
        # a argola atravessa o lobo da frente para trás e pende virada a meio caminho entre a frente e o lado
        z = unit(np.array([1.0, 0, 0.9 * l]))
        x = unit(np.cross([0, 1.0, 0], z))
        e = np.stack([x, np.array([0, 1.0, 0]), z])
        c = o + [0.0012 * l, -R + 0.0030, 0]
        toro(p, c, e, R, 0.0021, "metal", apoio=o, nu=30, nv=8)
        for a in (-0.6, 0.0, 0.6):
            q = c + (e[0] * np.sin(a) - e[1] * np.cos(a)) * R
            bola(p, q, 0.0037 if a == 0 else 0.0030, "metal", apoio=o, nu=9, nv=7)
    return nas_duas(r, f)


@peca("orelhas_02")
def sininhos(r):
    def f(p, o, l):
        c = gancho(p, o, l, apoio=o)
        sino(p, c + [0, 0.0012, 0], np.eye(3), 0.0265, o)
    return nas_duas(r, f)


@peca("orelhas_03")
def gotas_de_ambar(r):
    def f(p, o, l):
        c = gancho(p, o, l, apoio=o)
        bola(p, c + [0, -0.0020, 0], 0.0024, "metal", apoio=o)
        gota(p, c + [0, -0.0038, 0], np.eye(3), 0.0260, o)
    return nas_duas(r, f)


@peca("orelhas_04")
def penas(r):
    cores = [((0.34, 0.23, 0.16), (0.88, 0.80, 0.66), (0.17, 0.13, 0.11)), ((0.82, 0.74, 0.60), (0.56, 0.36, 0.20), (0.22, 0.15, 0.11))]
    def f(p, o, l):
        c = gancho(p, o, l, apoio=o)
        bola(p, c + [0, -0.0022, 0], 0.0028, "metal", apoio=o)
        for i, (tz, comp, larg) in enumerate(((0.10, 0.074, 0.0088), (-0.32, 0.058, 0.0076))):
            d = unit(np.array([0.10 * l, -1.0, tz]))
            pena(p, c + [0.0006 * l * (1 - 2 * i), -0.0046, 0], d, np.array([l, 0.0, 0.25]), comp, larg, cores[i], o, -0.06, 60 + i)
        bola(p, c + [0, -0.0062, 0], 0.0022, "fixo", (0.74, 0.16, 0.10), o, nu=8, nv=6)
    return nas_duas(r, f)


def presa(p, topo, direcao, frente, comp, raio, apoio, cor=OSSO, capa=True, dobra=0.30):
    """Dente curvo, da capa de metal até a ponta. `frente`: para onde ele se curva; `dobra`: quanto (parte do tamanho)."""
    d = unit(direcao)
    n = unit(np.asarray(frente, float) - d * (np.asarray(frente, float) @ d))
    t = np.linspace(0, 1, 9)
    eixo = np.asarray(topo) + d * (t * comp)[:, None] + n * (comp * dobra * t ** 2)[:, None]
    g = raio * (1 - t ** 1.6) ** 0.9 + 0.0002
    v, f, uv, tt, aa = tubo(eixo, n, g, g * 0.82, 8, tampas=True)
    p.por("fixo", v, f, uv, np.clip(cor * (0.66 + 0.36 * suave(0, 0.5, tt))[:, None], 0, 1), apoio)
    if capa:
        b = base_de(-d, n)
        peca_torno(p, [(raio * 1.15, -comp * 0.18), (raio * 1.22, -comp * 0.12), (raio * 1.10, 0.0), (raio * 0.5, comp * 0.07), (0, comp * 0.08)], topo, b, "metal", apoio=apoio, lados=10)


@peca("orelhas_05")
def presas(r):
    def f(p, o, l):
        c = gancho(p, o, l, apoio=o)
        presa(p, c + [0, -0.0018, 0], [0.05 * l, -1, 0], [0, 0, 1.0], 0.031, 0.0046, o)
    return nas_duas(r, f)


@peca("orelhas_06")
def aneis_na_orelha(r):
    p = Peca()
    x, y, z = r.m["lobo"]
    q = np.unique(r.pele.P[r.pele.T[r.pele.orelha]].reshape(-1, 3).round(5), axis=0)
    for l in (1, -1):
        o = q[q[:, 0] * l > 0.112]
        meio = np.array([0.112 * l, o[:, 1].mean() - 0.004, o[:, 2].mean() + 0.006])
        for g, R in ((74, 0.0062), (42, 0.0060), (12, 0.0056)):
            g = np.radians(g)
            fora = unit(np.array([0.45 * l, np.sin(g), -np.cos(g) * 0.8]))
            c = o[((o - meio) @ fora).argmax()]
            # o anel abraça a beira: o plano dele corta a beira da orelha de través
            tang = unit(np.cross(fora, [l * 1.0, 0, 0]))
            e = np.stack([fora, np.cross(tang, fora), tang])
            toro(p, c - fora * R * 0.45, e, R, 0.0017, "metal", apoio=c, nu=18, nv=7, achata=1.6)
        c = np.array([x * l, y + 0.002, z])
        gema(p, c + [0.0012 * l, 0, 0], np.stack([np.array([0, 0, -1.0 * l]), np.array([0, 1.0, 0]), np.array([1.0 * l, 0, 0])]), 0.0040, 0.0040, c)
    return p


# ---------------------------------------------------------------- pescoço

class Colar:
    """Linha em volta do pescoço, esticada como um cordão: presa na nuca (180) e na frente (0), ela procura o caminho
    mais curto por fora da pele. `ponto(th)`: th = 0 a 360 ao longo dela, começando na frente para a esquerda."""

    def __init__(self, r, pontos, fora, estica=160):
        y = por_angulo(pontos)
        self.th = np.arange(0, 360, 3.0)
        a = np.radians(self.th)
        eixo = np.array([0, 0, r.m["pescoco_z"]])
        self.fora = fora

        def pele(P):
            """Quanto cada ponto está dentro da pele, medido na horizontal a partir do eixo do pescoço, e a normal."""
            d = P - eixo
            d[:, 1] = 0
            raio = np.linalg.norm(d, axis=1)
            d = d / raio[:, None]
            t, _ = r.pele.raios(np.stack([0 * raio, P[:, 1], 0 * raio], 1) + eixo, d, False)
            bom = ~np.isnan(t)
            t = np.interp(self.th, self.th[bom], t[bom], period=360)
            return t - raio, d

        P = np.stack([np.sin(a), 0 * a, np.cos(a)], 1) * 0.05 + eixo
        P[:, 1] = y(self.th)
        falta, d = pele(P)
        P += d * falta[:, None]
        n = r.pele.normal(P, 0.010)
        P += n * fora
        presos = [0, len(P) // 2]
        for i in range(estica):
            Q = (np.roll(P, 1, 0) + np.roll(P, -1, 0)) * 0.5
            Q[presos] = P[presos]
            falta, d = pele(Q - 0.0)
            n = r.pele.normal(Q, 0.010)
            # distância até a pele no sentido da normal, com a folga do cordão
            entra = falta * np.clip((n * d).sum(1), 0.15, 1) + fora
            P = Q + n * np.maximum(entra, 0)[:, None]
        self.P = P
        self.n = r.pele.normal(P, 0.010)

    def _no(self, tab, th):
        th = np.asarray(th, float) % 360
        x = np.r_[self.th, 360]
        return np.stack([np.interp(th, x, np.r_[tab[:, k], tab[:1, k]]) for k in range(3)], -1)

    def ponto(self, th, fora=None):
        P = self._no(self.P, th)
        return P if fora is None else P + self._no(self.n, th) * (fora - self.fora)

    def normal(self, th):
        return unit(self._no(self.n, th))

    def por_comprimento(self, n, de=0.0, ate=360.0):
        """Ângulos de `n` pontos igualmente espaçados no comprimento."""
        th = np.linspace(de, ate, 721)
        q = self.ponto(th)
        s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]
        return np.interp(np.linspace(0, s[-1], n), s, th), s[-1]


def deitado(r, c, comp, folga):
    """Direção de um pingente de `comp` metros preso em `c`: ele deita no peito, com a ponta a `folga` da pele."""
    ys = c[1] - np.linspace(0.1, 1.2, 40) * comp
    q, n = r.pele.frente(np.full(40, c[0]), ys, 0.02)
    i = np.abs(np.linalg.norm(q - c, axis=1) - comp).argmin()
    return unit(q[i] + n[i] * folga - c)


def cordao(p, col, raio, cor, n=100, materia="fixo"):
    th = np.linspace(0, 360, n + 1)
    a = np.radians(th)
    v, f, uv, tt, aa = tubo(col.ponto(th), col.normal(th), raio, raio, 6)
    risco = 0.85 + 0.15 * np.sin(np.repeat(a * 60, 7) + aa * 2)
    p.por(materia, v, f, uv, np.outer(risco, cor), np.repeat(col.ponto(th, 0.0), 7, 0))


def alturas(r, frente, abre=0.012, lado=0.0, tras=0.0):
    m = r.m
    return [(0, frente), (28, frente + abre), (60, (m["pescoco_lado"] + frente) / 2 + 0.010), (90, m["pescoco_lado"] + lado), (135, m["pescoco_tras"] - 0.004 + tras), (180, m["pescoco_tras"] + tras),
            (225, m["pescoco_tras"] - 0.004 + tras), (270, m["pescoco_lado"] + lado), (300, (m["pescoco_lado"] + frente) / 2 + 0.010), (332, frente + abre)]


@peca("pescoco_01")
def cordao_do_sino(r):
    p = Peca()
    col = Colar(r, alturas(r, r.m["colar"] - 0.062, 0.030), 0.0045)
    cordao(p, col, 0.0021, COURO)
    c = col.ponto(0.0)
    ap = col.ponto(0.0, 0.0)
    for th in (9, -9):
        q = col.ponto(float(th))
        bola(p, q, 0.0042, "fixo", (0.72, 0.20, 0.13), col.ponto(float(th), 0.0))
        q = col.ponto(float(th) * 1.75)
        bola(p, q, 0.0036, "metal", apoio=col.ponto(float(th) * 1.75, 0.0))
    y = -deitado(r, c, 0.034, 0.019)
    sino(p, c + [0, 0.0005, 0.0010], np.stack([np.array([1.0, 0, 0]), y, np.cross([1.0, 0, 0], y)]), 0.038, ap)
    return p


@peca("pescoco_02")
def colar_de_contas(r):
    p = Peca()
    col = Colar(r, alturas(r, r.m["colar"] + 0.002), 0.0052)
    th, s = col.por_comprimento(47)
    n = 46
    for i in range(n):
        t = th[i]
        d = abs((t + 180) % 360 - 180) / 180
        g = (0.0058 - 0.0016 * d) * (0.92 if i % 2 else 1.0)
        c, ap = col.ponto(t), col.ponto(t, 0.0)
        if i % 6 == 0:
            bola(p, c, g * 1.08, "gema", AMBAR, ap, nu=10, nv=8)
        elif i % 3 == 0:
            bola(p, c, g * 0.92, "metal", (1, 1, 1), ap, nu=9, nv=7)
        else:
            tom = [MADEIRA * 1.25, MADEIRA * 0.85, np.array([0.70, 0.56, 0.38])][(i * 7) % 3]
            bola(p, c, g, "fixo", tom, ap, nu=9, nv=7)
    cordao(p, col, 0.0009, COURO * 0.7, 72)
    return p


@peca("pescoco_03")
def colar_de_presas(r):
    p = Peca()
    col = Colar(r, alturas(r, r.m["colar"] + 0.004), 0.0048)
    cordao(p, col, 0.0017, COURO)
    for i in range(-4, 5):
        th = i * 11.5
        c, ap = col.ponto(th), col.ponto(th, 0.0)
        comp = 0.040 - 0.0045 * abs(i)
        # a ponta volta para o peito, sem encostar
        d = deitado(r, c, comp, 0.0035 + 0.20 * comp)
        presa(p, c + [0, -0.0010, 0.0008], d, [0, 0, -1.0], comp, 0.0056 - 0.0003 * abs(i), ap, dobra=0.20)
        if i < 4:
            t2 = th + 5.75
            bola(p, col.ponto(t2), 0.0033, "fixo", (0.72, 0.20, 0.13) if i % 2 else MADEIRA * 1.2, col.ponto(t2, 0.0))
    return p


@peca("pescoco_04")
def torque(r):
    p = Peca()
    m = r.m
    col = Colar(r, [(0, m["colar"] + 0.022), (45, m["colar"] + 0.030), (90, m["pescoco_lado"] + 0.004), (180, m["pescoco_tras"] + 0.002), (270, m["pescoco_lado"] + 0.004), (315, m["colar"] + 0.030)], 0.0062, 60)
    th = np.linspace(17, 343, 60)
    ap = col.ponto(180.0, 0.0)
    eixo = col.ponto(th)
    k = 150
    c = curva(eixo, k)
    T = tangentes(c)
    t = np.linspace(0, 1, k)
    at = np.interp(t, np.linspace(0, 1, 60), th)
    N = col.normal(at)
    N = unit(N - T * (N * T).sum(1, keepdims=True))
    B = np.cross(T, N)
    base = np.repeat(col.ponto(at, 0.0), 7, 0)
    for i in range(3):  # três fios grossos torcidos
        w = t * 2 * np.pi * 11 + i * 2 * np.pi / 3
        m3 = c + N * (np.cos(w) * 0.0027)[:, None] + B * (np.sin(w) * 0.0027)[:, None]
        v, f, uv, tt, aa = tubo(m3, N, 0.0025, 0.0025, 6)
        luz = np.repeat(0.78 + 0.22 * np.cos(w), 7)
        p.por("metal", v, f, uv, np.outer(luz, (1, 1, 1)), base)
    for lin, s in ((0, -1), (-1, 1)):
        q, d = c[lin], T[lin] * s
        q0 = col.ponto(th[lin], 0.0)
        anel(p, q - d * 0.002, d, 0.0058, 0.0062, apoio=q0, lados=14)
        bola(p, q + d * 0.0072, 0.0082, "metal", (1, 1, 1), q0, nu=16, nv=11)
        gema(p, q + d * 0.0072 + unit(N[lin]) * 0.0062, np.stack([np.cross(np.array([0, 1.0, 0]), unit(N[lin])), np.array([0, 1.0, 0]), unit(N[lin])]), 0.0036, 0.0036, q0)
    return p
