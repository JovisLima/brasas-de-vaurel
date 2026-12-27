"""Bigodes e barbas do personagem, feitos de mechas sobre a pele (usado por tools/gerar_adornos.py)."""
import numpy as np

from adornos_base import *  # noqa: F403

## Versão leve, para a partida (tools/gerar_adornos.py liga): a câmera fica a mais de 11 m e uma mecha tem menos de um
## pixel. Menos mechas, mais grossas e com menos lados, no mesmo contorno.
LEVE = [False]

# ---------------------------------------------------------------- bigodes

def bigode(r, caminho, larg, gross, n=26, camadas=3, corre=0.5, desce=0.5, solto=None, base=0.8, ponta=0.35, semente=1,
           mecha=(0.0030, 0.0021), passos=8, livre=None, avanco=0.0, so_lado=None):
    """Bigode feito de mechas. `caminho`: linha do meio (X, Y do rosto) do nariz até a ponta, lado esquerdo; o direito é
    o espelho com outro sorteio. `larg`/`gross`: meia largura e grossura (m) ao longo do caminho (lista de amostras).
    `corre`: quanto do caminho cada mecha percorre; `desce`: quanto ela atravessa a largura, de cima para baixo;
    `solto`: afastamento da pele (m) ao longo do caminho (pontas no ar); `ponta`: onde a mecha começa a afinar;
    `livre`: daqui em diante (0 a 1) o caminho não segue mais a pele, cai reto, `avanco` metros mais à frente no fim."""
    p = Peca()
    rng = np.random.default_rng(semente)
    alturas = [0.5 + 0.5 * cam / max(camadas - 1, 1) for cam in range(camadas)]
    aberta, fechada, miolo = 4, 6, (16, 8)
    if LEVE[0]:
        alturas, passos, n = [1.0], 5, int(n * 0.45)
        mecha = (mecha[0] * 2.1, mecha[1] * 1.3)
        aberta, fechada, miolo = 3, 4, (8, 6)
    K = 60
    c = curva(np.array(caminho, float), K)
    t = np.linspace(0, 1, K)
    amostra = lambda v: np.interp(t, np.linspace(0, 1, len(v)), v) if np.ndim(v) else np.full(K, float(v))
    larg, gross = amostra(larg), amostra(gross)
    solto = amostra(solto if solto is not None else 0.0)
    for lado in (1, -1):
        x, y = r.xy(c[:, 0], c[:, 1])
        d2 = tangentes(np.stack([x, y], 1))
        perp = np.stack([d2[:, 1], -d2[:, 0]], 1)  # para baixo de quem vai do nariz para a ponta
        zl = nl = None
        if livre is not None:
            ql, nl = r.pele.frente([np.interp(livre, t, x) * lado], [np.interp(livre, t, y)], 0.016)
            zl = ql[0, 2]

        def lugar(s, v, alt):
            """Ponto do bigode: s ao longo do caminho, v na largura (-1 em cima, 1 embaixo), alt = fração da grossura."""
            s = np.clip(s, 0, 1)
            pos = lambda a: np.interp(s, t, a)
            px = pos(x) + pos(perp[:, 0]) * pos(larg) * v
            py = pos(y) + pos(perp[:, 1]) * pos(larg) * v
            px = np.maximum(px, -0.003)
            q, nn = r.pele.frente(px * lado, py, 0.016)
            if livre is not None:
                f = suave(livre - 0.12, livre + 0.05, s)[:, None]
                zz = zl + avanco * np.clip((s - livre) / (1 - livre), 0, 1)
                q = np.c_[q[:, :2], q[:, 2] * (1 - f[:, 0]) + zz * f[:, 0]]
                nn = unit(nn * (1 - f) + nl * f)
            h = pos(solto) + pos(gross) * np.sqrt(np.clip(1 - 0.85 * v * v, 0, 1)) * alt
            nn = unit(nn * np.array([1, 0.55, 1]))
            return q + nn * h[:, None], nn, q

        # miolo: fecha os vãos entre as mechas
        s = np.linspace(0, 0.97, miolo[0])
        eixo, nn, q = lugar(s, np.zeros_like(s), 0.4)
        fim = np.clip((1 - s) / 0.3, 0.05, 1) ** 0.6
        v, f, uv, tt, aa = tubo(eixo, nn, np.interp(s, t, larg) * base * fim, np.interp(s, t, gross) * 0.42 * fim, miolo[1])
        p.por("pelo", v, f, uv, np.full((len(v), 3), 0.5), np.repeat(q, miolo[1] + 1, 0))
        for cam, alt in enumerate(alturas):
            nk = n if cam < len(alturas) - 1 else int(n * 0.75)
            centro = 5 if cam > 0 else 3
            for i in range(nk + centro):
                if i < nk:
                    u = (i + rng.uniform(0.0, 1.0)) / nk
                    s0 = u * (1 - corre * 0.7)
                    lado_v = rng.uniform(-1, 1)
                else:  # as do meio cobrem a emenda dos dois lados
                    s0 = rng.uniform(0, 0.02)
                    lado_v = -0.8 + 1.6 * (i - nk) / (centro - 1)
                # perto do nariz os fios descem mais retos
                abre = 0.45 + 0.55 * suave(0, 0.4, s0) if desce > 0.7 else 1.0
                s1 = min(s0 + corre * abre * rng.uniform(0.8, 1.15), 1.0)
                v0 = np.clip(lado_v - desce * 0.5, -0.95, 0.75)
                v1 = np.clip(lado_v + desce * 0.5, -0.9, 0.97)
                k = np.linspace(0, 1, passos)
                eixo, nn, q = lugar(s0 + (s1 - s0) * k, v0 + (v1 - v0) * k ** 1.2, alt * (0.9 + 0.14 * np.sin(k * np.pi)))
                forma = suave(0, 0.18, k) * 0.5 + 0.5
                forma *= np.clip((1 - k) / (1 - ponta), 0.04, 1) ** 0.75
                w = mecha[0] * rng.uniform(0.75, 1.25)
                g = mecha[1] * rng.uniform(0.8, 1.2)
                # só a casca de fora: por baixo a mecha encosta nas outras (as pontas no ar são fechadas)
                no_ar = np.interp(s1, t, solto) > 0.002 or (livre is not None and s1 > livre)
                v, f, uv, tt, aa = tubo(eixo, nn, w * forma, g * forma, fechada if no_ar else aberta, None if no_ar else (-0.35, np.pi + 0.35))
                tom = rng.uniform(0.66, 0.98) * (0.64 + 0.36 * alt)
                luz = 0.76 + 0.24 * np.clip(np.sin(aa), -0.6, 1)
                raiz = 0.8 + 0.2 * suave(0, 0.35, tt)
                cor = np.repeat((tom * luz * raiz)[:, None], 3, 1)
                p.por("pelo", v, f, uv + rng.uniform(0, 1, 2), np.clip(cor, 0, 1), np.repeat(q, len(v) // passos, 0))
    return p


@peca("bigode_01")
def fino(r):
    return bigode(r, [(0.06, 0.6), (0.45, 0.58), (0.85, 0.7), (1.12, 0.95)], [0.0022, 0.0030, 0.0027, 0.0008],
                  [0.0024, 0.0032, 0.0028, 0.001], n=16, camadas=2, corre=0.35, desce=0.8, mecha=(0.0016, 0.0011), base=0.75, passos=6)


@peca("bigode_02")
def cheio(r):
    return bigode(r, [(0.0, 0.5), (0.45, 0.55), (0.9, 0.85), (1.2, 1.25)], [0.0110, 0.0118, 0.0098, 0.003],
                  [0.0095, 0.0098, 0.0078, 0.003], n=24, corre=0.3, desce=1.5, mecha=(0.0032, 0.0022), base=0.85, semente=2)


@peca("bigode_03")
def guidao(r):
    return bigode(r, [(0.0, 0.42), (0.45, 0.55), (0.95, 0.85), (1.3, 0.85), (1.52, 0.35), (1.46, -0.2), (1.28, -0.12)],
                  [0.0080, 0.0088, 0.0068, 0.0042, 0.0030, 0.0021, 0.0009], [0.0085, 0.0098, 0.0082, 0.0052, 0.0034, 0.0024, 0.001],
                  n=16, camadas=2, corre=0.5, desce=0.35, solto=[0, 0, 0.001, 0.004, 0.006, 0.006, 0.006], mecha=(0.0031, 0.0023), semente=3, passos=10)


@peca("bigode_04")
def morsa(r):
    return bigode(r, [(0.0, 0.78), (0.5, 0.95), (0.95, 1.25), (1.25, 1.75)], [0.0200, 0.021, 0.0185, 0.007],
                  [0.0135, 0.0145, 0.012, 0.005], n=26, corre=0.26, desce=1.5, mecha=(0.0046, 0.0031), base=0.9, semente=4)


@peca("bigode_05")
def ferradura(r):
    return bigode(r, [(0.0, 0.42), (0.5, 0.48), (0.93, 0.7), (1.1, 1.1), (1.0, 1.75), (0.82, 2.4)],
                  [0.0078, 0.0088, 0.0090, 0.0088, 0.0082, 0.005], [0.008, 0.0088, 0.0085, 0.008, 0.007, 0.004],
                  n=24, corre=0.24, desce=0.8, mecha=(0.0034, 0.0023), semente=5, passos=7)


@peca("bigode_06")
def pontas_longas(r):
    return bigode(r, [(0.06, 0.42), (0.5, 0.5), (0.95, 0.75), (1.12, 1.25), (1.06, 2.1), (0.98, 3.2), (0.92, 4.6)],
                  [0.0048, 0.0062, 0.0062, 0.0055, 0.0046, 0.0036, 0.001], [0.0052, 0.0064, 0.0062, 0.0055, 0.0048, 0.0036, 0.0012],
                  n=14, camadas=2, corre=0.5, desce=0.25, solto=[0, 0, 0, 0.001, 0.002, 0.003, 0.003], mecha=(0.0028, 0.0021), semente=6,
                  passos=10, livre=0.36, avanco=0.004)


@peca("bigode_07")
def imperial(r):
    return bigode(r, [(0.0, 0.5), (0.5, 0.62), (0.95, 0.75), (1.28, 0.48), (1.52, -0.1), (1.64, -0.75)],
                  [0.0090, 0.0112, 0.0112, 0.0098, 0.0082, 0.0055], [0.0095, 0.0118, 0.0115, 0.0098, 0.0078, 0.005],
                  n=22, camadas=2, corre=0.4, desce=0.3, solto=[0, 0, 0, 0.002, 0.004, 0.007], mecha=(0.0038, 0.0027), semente=7, passos=9,
                  ponta=0.15)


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
    p = bigode(r, [(0.0, 0.5), (0.5, 0.58), (0.95, 0.85), (1.14, 1.35)], [0.0092, 0.0105, 0.0095, 0.006],
               [0.0092, 0.0105, 0.0095, 0.007], n=20, camadas=2, corre=0.45, desce=0.4, mecha=(0.0034, 0.0024), semente=8, passos=8)
    for lado in (1, -1):
        x, y = r.xy(np.array([1.1, 1.17, 1.12, 1.05, 1.0]), np.array([1.05, 1.5, 2.3, 3.2, 4.1]))
        q, nn = r.pele.frente(x[:2] * lado, y[:2], 0.016)
        z0, z1 = q[0, 2] + 0.006, q[1, 2] + 0.008
        eixo = np.stack([x * lado, y, [z0, z1, z1 + 0.003, z1 + 0.003, z1 + 0.001]], 1)
        c = tranca(p, eixo, nn[1] * [0.6, 0, 1], 0.0082, 4.2, apoio=q[1])
        fim, d = c[-1], unit(c[-1] - c[-3])
        anel(p, c[-4], d, 0.0062, 0.010, apoio=q[1])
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


def barba(r, alto, baixo, gross, cair=((0, 0.0), (90, 0.0)), fecha=0.0, n=230, camadas=3, comp=0.4, mecha=(0.0036, 0.0024),
          semente=1, passos=7, de=0.0, frente=0.0, tufo=0.35, beira=0.35):
    """Barba feita de mechas sobre o queixo. `alto`/`baixo`: contorno de cima e de baixo, pares (th, ph) de um lado;
    `gross`: grossura (th, m); `cair`: quanto a barba pende depois do contorno de baixo (th, m), fechando `fecha` (0 a 1)
    para o meio e indo `frente` metros à frente; `de`: ângulo em que começa (costeletas); `comp`: tamanho das mechas."""
    p = Peca()
    rng = np.random.default_rng(semente)
    por_camada = n // camadas
    alturas = [0.55 + 0.45 * cam / max(camadas - 1, 1) for cam in range(camadas)]
    aberta, fechada, folha = 4, 6, (22, 48, 12, 7)
    if LEVE[0]:
        alturas, passos, por_camada = [1.0], 5, int(por_camada * 0.62)
        mecha = (mecha[0] * 1.8, mecha[1] * 1.3)
        aberta, fechada, folha = 3, 4, (10, 22, 6, 4)
    qx = Queixo(r)
    ate = max(a for a, _ in alto)
    tab = lambda pares, th: np.interp(np.abs(th), [a for a, _ in pares], [b for _, b in pares])

    def lugar(th, w, alt):
        """w: 0 = contorno de cima, 1 = contorno de baixo, até 2 = ponta do que pende. alt = fração da grossura."""
        th, w, alt = np.broadcast_arrays(np.asarray(th, float), np.asarray(w, float), np.asarray(alt, float))
        u, b = tab(alto, th), tab(baixo, th)
        q, nn = qx.em(th, u + (b - u) * np.minimum(w, 1.0))
        L = tab(cair, th)
        g = tab(gross, th)
        solta = np.clip(L / 0.012, 0, 1)
        g = g * (beira + (1 - beira) * suave(0, 0.3, w)) * (1 - (1 - solta) * 0.55 * suave(0.7, 1.0, w))
        lateral = suave(ate, ate - 14, np.abs(th)) * (suave(de - 1, de + 9, np.abs(th)) if de > 0 else 1.0)
        g = g * (0.35 + 0.65 * lateral)
        nn = unit(nn * np.array([1, 0.6, 1]))
        pos = q + nn * (g * alt)[..., None]
        k = np.clip(w - 1.0, 0, 1)
        pos = pos.copy()
        pos[..., 0] *= 1 - fecha * k ** 1.15
        pos[..., 1] -= k * L * (0.72 + 0.28 * np.clip(alt, 0, 1))
        pos[..., 2] += frente * np.sin(k * np.pi * 0.6) - k ** 2 * 0.012 * np.clip(L / 0.05, 0, 1)
        fora = unit(np.where((k > 0)[..., None], nn * np.array([1, 0.2, 1]), nn))
        return pos, fora, q

    # miolo: uma folha por baixo das mechas, para a pele não aparecer entre elas
    for lado in ((1, -1) if de > 0 else (0,)):
        th = np.linspace(de + 3, ate - 2, folha[0]) * lado if lado else np.linspace(-ate + 2, ate - 2, folha[1])
        w = np.r_[np.linspace(0.03, 1, folha[2]), np.linspace(1.12, 1.86, folha[3])]
        A, W = np.meshgrid(th, w, indexing="ij")
        pos, fora, q = lugar(A, W, 0.55)
        f = grade(len(th), len(w))
        v = pos.reshape(-1, 3)
        nn = fora.reshape(-1, 3)
        fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        if (fn * nn[f[:, 0]]).sum() < 0:
            f = f[:, ::-1]
        p.por("pelo", v, f, np.stack([A.ravel() * 0.09, W.ravel() * 3], 1), np.full((len(v), 3), 0.6), q.reshape(-1, 3), nn)
    larg = ate - de
    for cam, alt in enumerate(alturas):
        for i in range(por_camada):
            # espalhadas por igual (sequência de baixa discrepância), com um pouco de sorteio
            a = (i * 0.754877666 + rng.uniform(0, 0.06) + cam * 0.37) % 1.0
            b = (i * 0.569840291 + rng.uniform(0, 0.06) + cam * 0.61) % 1.0
            if de > 0:
                lado = 1 if i % 2 else -1
                th0 = lado * (de + larg * (0.04 + 0.92 * a))
            else:
                th0 = (a * 2 - 1) * ate * 0.97
            L = tab(cair, th0)
            u0, b0 = tab(alto, th0), tab(baixo, th0)
            pele_m = np.radians(u0 - b0) * 0.10
            total = 1.0 + (0.98 if L > 0.004 else 0.0)
            # mais mechas onde há mais comprimento: em cima da pele e no que pende
            w0 = b * (1.0 + (0.62 * min(L / 0.05, 1.0) if L > 0.004 else 0.0)) * (0.93 if L <= 0.004 else 1.0)
            tam = comp * rng.uniform(0.8, 1.2)
            w1 = min(w0 + tam * (0.045 / max(pele_m, 0.02) if w0 < 1 else 1.0), total)
            k = np.linspace(0, 1, passos)
            puxa = -th0 * 0.10 * tufo if L > 0.004 else th0 * 0.05
            th_ = th0 + (puxa + rng.uniform(-3.0, 3.0)) * k + rng.uniform(-1.5, 1.5) * np.sin(k * np.pi)
            eixo, nn, q = lugar(th_, w0 + (w1 - w0) * k, alt * (0.86 + 0.2 * np.sin(k * np.pi * 0.9)))
            forma = (suave(0, 0.2, k) * 0.5 + 0.5) * np.clip((1 - k) / 0.68, 0.05, 1) ** 0.75
            pende = w1 > 1.05
            esc = rng.uniform(0.8, 1.25) * (1.25 if pende else 1.0)
            v, f, uv, tt, aa = tubo(eixo, nn, mecha[0] * esc * forma, mecha[1] * esc * forma, fechada if pende else aberta, None if pende else (-0.35, np.pi + 0.35))
            tom = rng.uniform(0.72, 1.0) * (0.84 + 0.16 * (alt - 0.55) / 0.45)
            luz = 0.76 + 0.24 * np.clip(np.sin(aa), -0.6, 1)
            raiz = 0.8 + 0.2 * suave(0, 0.35, tt)
            p.por("pelo", v, f, uv + rng.uniform(0, 1, 2), np.clip(np.repeat((tom * luz * raiz)[:, None], 3, 1), 0, 1), np.repeat(q, len(v) // passos, 0))
    return p


CONTORNO = [(0, -13), (14, -12), (24, -6), (32, 1), (45, 5), (58, 13), (70, 23), (79, 31), (86, 34)]
DEBAIXO = [(0, -60), (30, -58), (55, -48), (72, -34), (86, -12)]


@peca("barba_01")
def barba_curta(r):
    return barba(r, CONTORNO, DEBAIXO, [(0, 0.0085), (30, 0.0075), (60, 0.0055), (88, 0.0035)], n=360, comp=0.34, mecha=(0.0033, 0.0021), semente=21)


@peca("barba_02")
def barba_longa(r):
    return barba(r, CONTORNO, [(0, -36), (30, -36), (55, -32), (72, -24), (86, -8)],
                 [(0, 0.017), (30, 0.016), (60, 0.0105), (88, 0.004)], cair=[(0, 0.088), (25, 0.080), (50, 0.050), (70, 0.022), (88, 0.004)],
                 fecha=0.42, n=400, comp=0.46, mecha=(0.0046, 0.0030), semente=22, passos=8, frente=0.004)


@peca("barba_03")
def cavanhaque(r):
    return barba(r, [(0, -13), (14, -12), (24, -8), (29, -14)], [(0, -36), (18, -36), (29, -33)],
                 [(0, 0.0115), (18, 0.0095), (29, 0.004)], cair=[(0, 0.034), (12, 0.027), (22, 0.010), (29, 0.002)],
                 fecha=0.6, n=140, comp=0.55, mecha=(0.0034, 0.0023), semente=23, passos=7, frente=0.004)


@peca("barba_05")
def barba_trancada(r):
    p = barba(r, CONTORNO, [(0, -40), (30, -40), (55, -38), (72, -28), (86, -10)],
              [(0, 0.0125), (30, 0.0115), (60, 0.0075), (88, 0.0035)], cair=[(0, 0.024), (25, 0.018), (45, 0.010), (70, 0.004), (88, 0.0)],
              fecha=0.5, n=330, comp=0.42, mecha=(0.0040, 0.0026), semente=25, passos=7, frente=0.002)
    qx = Queixo(r)
    q, nn = qx.em([0.0], [-40.0])
    o = q[0]
    eixo = o + np.array([[0, 0.004, 0.004], [0, -0.016, 0.008], [0, -0.045, 0.010], [0, -0.075, 0.007], [0, -0.100, 0.002]])
    c = tranca(p, eixo, [0, 0, 1.0], 0.0165, 4.0, apoio=o, fim=0.62)
    ponta(p, c, 0.0128, o, 0.034, 82)
    for lado in (1, -1):
        q, nn = qx.em([30.0 * lado], [-38.0])
        o = q[0] + nn[0] * 0.006
        eixo = o + np.array([[0, 0.003, 0], [-0.002 * lado, -0.016, 0.003], [-0.006 * lado, -0.038, 0.003], [-0.009 * lado, -0.056, 0.0]])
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
    return barba(r, [(32, -12), (40, 0), (52, 9), (66, 20), (78, 31), (86, 35)], [(32, -26), (44, -36), (58, -40), (72, -34), (86, -10)],
                 [(32, 0.006), (45, 0.0115), (62, 0.0125), (76, 0.009), (88, 0.004)], cair=[(32, 0.0), (50, 0.008), (62, 0.012), (74, 0.006), (88, 0)],
                 n=250, comp=0.42, mecha=(0.0040, 0.0027), semente=26, de=32.0, tufo=0.0)
