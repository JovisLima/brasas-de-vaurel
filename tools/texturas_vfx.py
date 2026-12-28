# Texturas de cálculo dos efeitos 3D (scripts/vfx_malhas.gd): não são desenhos, são mapas que os shaders leem.
#   python3 tools/texturas_vfx.py            (numpy + pillow; sempre o mesmo resultado)
# Grava em assets/efeitos/:
#   vfx_ruidos.png   512²    R riscos finos em pé · G riscos largos · B nuvem · A veios (tudo repete e é "equalizado":
#                            cortar em 0,3 apaga exatamente 30% da área, então a erosão anda por igual)
#   vfx_ruidos_rocha.png     a mesma, com rachaduras de pedra no lugar dos veios curvos (só ela: ... texturas_vfx.py rocha)
#   vfx_petalas.png  1024x8  perfis da borda em pontas: R chama · G lasca larga · B estilhaço fino · A ondas
#   vfx_fenda.png    1024x256 rachadura reta (repete na horizontal): R = 1/(1+d/largura) · G calor em volta · B sorteio por ramo
#   vfx_cratera.png  1024²   rachadura redonda: os mesmos canais
#   malhas/lajes.json        os pedaços do chão da cratera (tools/malhas_vfx.gd faz a malha com eles)
import json
import os
import sys

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
SAIDA = os.path.join(AQUI, "..", "assets", "efeitos")
rng = np.random.default_rng(20261226)


def borrar(a, su, sv):
    """Desfoque gaussiano que dá a volta nas bordas (su, sv em pixels)."""
    fv = np.fft.fftfreq(a.shape[0])[:, None]
    fu = np.fft.fftfreq(a.shape[1])[None, :]
    k = np.exp(-2.0 * np.pi ** 2 * ((fu * su) ** 2 + (fv * sv) ** 2))
    return np.fft.ifft2(np.fft.fft2(a) * k).real


def igualar(a):
    """Espalha os valores por igual entre 0 e 1."""
    ordem = np.argsort(a, axis=None)
    o = np.empty(a.size)
    o[ordem] = np.linspace(0.0, 1.0, a.size)
    return o.reshape(a.shape)


def normal(a):
    return (a - a.mean()) / (a.std() + 1e-9)


def ruidos(n=512):
    riscos = sum(p * normal(borrar(rng.standard_normal((n, n)), su, sv))
                 for su, sv, p in ((1.3, 46, 1.0), (3.2, 70, 0.8), (0.8, 22, 0.45)))
    largos = sum(p * normal(borrar(rng.standard_normal((n, n)), su, sv))
                 for su, sv, p in ((7, 60, 1.0), (15, 90, 0.8), (3, 34, 0.35)))
    nuvem = sum(p * normal(borrar(rng.standard_normal((n, n)), s, s))
                for s, p in ((34, 1.0), (15, 0.6), (7, 0.34), (3.2, 0.18), (1.5, 0.09)))
    v1 = normal(borrar(rng.standard_normal((n, n)), 17, 17))
    v2 = normal(borrar(rng.standard_normal((n, n)), 8, 8))
    veios = -np.minimum(np.abs(v1), np.abs(v2) * 1.25 + 0.05)
    im = np.stack([igualar(x) for x in (riscos, largos, nuvem, veios)], -1)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(SAIDA, "vfx_ruidos.png"))


def ruidos_rocha(n=512):
    """A vfx_ruidos com outros veios: rachaduras de pedra (placas quebradas, em zigue-zague, com ramos finos), e não fios
    curvos. É a pele elemental dos colossos de corpo novo (scripts/pele_elemental.gd)."""
    r = np.random.default_rng(7)
    X, Y = np.meshgrid(np.arange(n) / n, np.arange(n) / n)

    def dente(k):  # serra que repete em 1: entorta a fenda em quinas
        return np.abs((X * k[0] + Y * k[1] + k[2]) % 1.0 - 0.5) * 2 - 0.5

    def placas(qtd, torto, some, larga):
        """Quanto cada ponto está perto da beira de uma placa (1 = no meio da rachadura)."""
        px = X + torto * (sum(6 * dente(k) for k in ((3, 5, .1), (7, -4, .6), (13, 9, .3))) + 1.6 * normal(borrar(r.standard_normal((n, n)), 4, 4)))
        py = Y + torto * (sum(6 * dente(k) for k in ((4, -3, .4), (5, 8, .2), (11, -14, .9))) + 1.6 * normal(borrar(r.standard_normal((n, n)), 4, 4)))
        c = r.random((qtd, 2))
        d1 = np.full((n, n), 9.0); i1 = np.zeros((n, n), int)
        for i, (cx, cy) in enumerate(c):
            d = np.hypot((px - cx + 0.5) % 1.0 - 0.5, (py - cy + 0.5) % 1.0 - 0.5)
            i1 = np.where(d < d1, i, i1); d1 = np.minimum(d, d1)
        fica = r.random((qtd, qtd)) > some   # parte das beiras não racha: a fenda morre no meio da placa
        fica &= fica.T
        grossa = r.uniform(0.35, 1.0, (qtd, qtd)); grossa = np.maximum(grossa, grossa.T)
        m1 = np.full((n, n), 99.0); m2 = m1.copy()  # as duas beiras mais perto, em larguras de fenda
        meu = c[i1]
        vx, vy = (px - meu[..., 0] + 0.5) % 1.0 - 0.5, (py - meu[..., 1] + 0.5) % 1.0 - 0.5
        for i, (cx, cy) in enumerate(c):
            ax, ay = (cx - meu[..., 0] + 0.5) % 1.0 - 0.5, (cy - meu[..., 1] + 0.5) % 1.0 - 0.5
            comp = np.hypot(ax, ay) + 1e-9
            d = comp / 2 - (vx * ax + vy * ay) / comp
            d = np.where((i1 != i) & fica[i1, i], d / (larga * grossa[i1, i]), 99.0)
            m2 = np.where(d < m1, m1, np.minimum(m2, d)); m1 = np.minimum(m1, d)
        # onde três fendas se encontram elas afinam: senão o nó vira uma mancha acesa
        return np.exp(-m1 * (1.0 + 1.6 * np.exp(-0.8 * (m2 - m1))))
    grande = placas(34, 0.0030, 0.22, 0.016)
    miudo = placas(230, 0.0016, 0.45, 0.0045)
    forca = 0.35 + 0.65 * igualar(borrar(r.standard_normal((n, n)), 22, 22))
    veios = np.maximum(grande * (0.55 + 0.45 * forca), miudo * 0.8 * forca) + 0.02 * igualar(borrar(r.standard_normal((n, n)), 5, 5))
    im = np.asarray(Image.open(os.path.join(SAIDA, "vfx_ruidos.png"))).copy()
    # onde a dobra juntou fendas demais sobra uma poça acesa: ela apaga, e ficam só as linhas
    poca = borrar((igualar(veios) > 0.9).astype(float), 5, 5)
    veios = veios * (1.0 - 0.6 * np.clip((poca - 0.5) / 0.2, 0, 1))
    # a potência afina a fenda: os shaders acendem de 0,84 para cima, e nesta pintura nítida a linha grossa parece tinta
    im[:, :, 3] = (igualar(borrar(veios, 0.6, 0.6)) ** 1.6 * 255 + 0.5).astype(np.uint8)
    Image.fromarray(im, "RGBA").save(os.path.join(SAIDA, "vfx_ruidos_rocha.png"))


def perfil(n, qtd, alt, larg, ponta, torto=0.0):
    """Pontas em volta de um círculo: para cada ângulo, até onde a borda chega (0–1)."""
    u = np.arange(n) / n
    h = np.zeros(n)
    for i in range(qtd):
        c = (i + rng.uniform(-0.35, 0.35)) / qtd
        a = rng.uniform(*alt)
        w = rng.uniform(*larg) / qtd
        d = (u - c + 0.5) % 1.0 - 0.5
        d = d - torto * w * np.sign(rng.uniform(-1, 1)) * (1 - np.minimum(np.abs(d) / w, 1)) ** 2
        h = np.maximum(h, a * np.clip(1.0 - np.abs(d) / w, 0, 1) ** ponta)
    return h


def petalas(n=1024):
    base = 0.34 + 0.05 * np.sin(np.arange(n) / n * 2 * np.pi * 3)
    chama = np.maximum(base, np.maximum(perfil(n, 17, (0.62, 1.0), (0.75, 1.15), 0.8, 0.35), perfil(n, 41, (0.45, 0.72), (0.7, 1.0), 0.9)))
    lasca = np.maximum(base * 1.1, perfil(n, 11, (0.7, 1.0), (0.62, 0.95), 0.62))
    fino = np.maximum(base * 0.8, np.maximum(perfil(n, 34, (0.5, 1.0), (0.5, 0.8), 1.15), perfil(n, 90, (0.35, 0.6), (0.6, 0.9), 1.0)))
    onda = 0.72 + 0.28 * normal(borrar(rng.standard_normal((1, n)), 22, 0))[0] / 3.0
    im = np.clip(np.stack([chama, lasca, fino, onda], -1), 0, 1)
    im = np.repeat(im[None], 8, 0)
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(SAIDA, "vfx_petalas.png"))


class Campo:
    """Distância às rachaduras medida em larguras: 0 no meio da rachadura, 1 na beira dela."""

    def __init__(self, larg, alt, volta):
        self.esc = alt  # 1 unidade = a altura da imagem
        self.q = np.full((alt, larg), 1e3, np.float32)
        self.d = np.full((alt, larg), 1e3, np.float32)
        self.s = np.zeros((alt, larg), np.float32)
        self.volta = volta

    def traco(self, a, b, wa, wb, sorte):
        if self.volta:
            comp = self.q.shape[1] / self.esc
            for k in (-1, 0, 1):
                self._um((a[0] + k * comp, a[1]), (b[0] + k * comp, b[1]), wa, wb, sorte)
        else:
            self._um(a, b, wa, wb, sorte)

    def _um(self, a, b, wa, wb, sorte):
        e, (alt, larg) = self.esc, self.q.shape
        m = 0.24
        x0, x1 = int((min(a[0], b[0]) - m) * e), int((max(a[0], b[0]) + m) * e) + 1
        y0, y1 = int((min(a[1], b[1]) - m) * e), int((max(a[1], b[1]) + m) * e) + 1
        x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, larg), min(y1, alt)
        if x1 <= x0 or y1 <= y0:
            return
        X, Y = np.meshgrid((np.arange(x0, x1) + 0.5) / e, (np.arange(y0, y1) + 0.5) / e)
        ab = np.subtract(b, a)
        t = np.clip(((X - a[0]) * ab[0] + (Y - a[1]) * ab[1]) / max(ab @ ab, 1e-9), 0, 1)
        d = np.hypot(X - a[0] - t * ab[0], Y - a[1] - t * ab[1])
        q = d / (wa + (wb - wa) * t)
        sl = np.s_[y0:y1, x0:x1]
        menor = q < self.q[sl]
        self.s[sl] = np.where(menor, sorte, self.s[sl])
        self.q[sl] = np.minimum(self.q[sl], q)
        self.d[sl] = np.minimum(self.d[sl], d)

    def quebrada(self, a, b, wa, wb, sorte, passo=0.035, torto=0.35):
        """Vai de `a` a `b` em zigue-zague."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a)
        n = max(1, int(L / passo))
        lado = np.array([-(b - a)[1], (b - a)[0]]) / max(L, 1e-9)
        p, wp = a, wa
        for i in range(1, n + 1):
            k = i / n
            r = a + (b - a) * k + (lado * rng.uniform(-torto, torto) * passo if i < n else 0.0)
            w = (wa + (wb - wa) * k) * rng.uniform(0.75, 1.25)
            self.traco(p, r, wp, w, sorte)
            p, wp = r, w

    def ramo(self, p, ang, comp, w, fundo=0):
        """Rachadura que anda, entorta e solta ramos."""
        sorte = rng.random()
        p = np.asarray(p, float)
        andou, w0, rumo = 0.0, w, ang
        while andou < comp:
            passo = rng.uniform(0.018, 0.045)
            ang = rumo + (ang - rumo) * 0.35 + rng.uniform(-0.6, 0.6)
            r = p + passo * np.array([np.cos(ang), np.sin(ang)])
            w1 = max(0.0016, w0 * max(0.0, 1 - (andou + passo) / comp) ** 0.8)
            self.traco(p, r, w, w1, sorte)
            if fundo < 2 and rng.random() < 0.3:
                self.ramo(r, ang + rng.choice([-1, 1]) * rng.uniform(0.5, 1.15), (comp - andou) * rng.uniform(0.25, 0.6), w1 * 0.7, fundo + 1)
            p, w = r, w1
            andou += passo
        return p

    def gravar(self, nome):
        im = np.stack([1.0 / (1.0 + self.q), np.exp(-self.d / 0.05), self.s, np.ones_like(self.q)], -1)
        Image.fromarray((np.clip(im, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(SAIDA, nome))


def fenda():
    c = Campo(1024, 256, True)
    n = 46
    y = 0.5 + np.array([rng.uniform(-0.085, 0.085) for _ in range(n)]) + 0.05 * np.sin(np.arange(n) / n * 2 * np.pi * 2)
    x = (np.arange(n) + rng.uniform(-0.3, 0.3, n)) / n * 4.0
    w = rng.uniform(0.035, 0.085, n)
    for i in range(n):
        j = (i + 1) % n
        b = (x[j] + (4.0 if j == 0 else 0.0), y[j])
        c.traco((x[i], y[i]), b, w[i], w[j], 0.5)
        if rng.random() < 0.62:
            lado = 1 if rng.random() < 0.5 else -1
            c.ramo((x[i], y[i]), lado * rng.uniform(0.55, 1.25), rng.uniform(0.16, 0.42), w[i] * rng.uniform(0.3, 0.55), 1)
    c.gravar("vfx_fenda.png")


def cortar(pol, n, d):
    """Parte do polígono com x·n <= d."""
    out = []
    for i in range(len(pol)):
        a, b = pol[i], pol[(i + 1) % len(pol)]
        da, db = a @ n - d, b @ n - d
        if da <= 0:
            out.append(a)
        if (da < 0) != (db < 0) and abs(da - db) > 1e-12:
            out.append(a + (b - a) * (da / (da - db)))
    return out


def lajes_e_cratera():
    # pedaços pequenos no meio e maiores na beira
    pts, r = [], 0.0
    aneis = [(0.0, 1), (0.13, 5), (0.27, 8), (0.44, 10), (0.65, 11), (0.88, 12)]
    for raio, qtd in aneis:
        g = rng.uniform(0, 2 * np.pi)
        for i in range(qtd):
            a = g + 2 * np.pi * (i + rng.uniform(-0.28, 0.28)) / qtd
            q = raio * rng.uniform(0.9, 1.1)
            pts.append((q * np.cos(a), q * np.sin(a)))
    pts = np.array(pts)
    borda = [np.array([np.cos(a), np.sin(a)]) * rng.uniform(0.9, 1.08) for a in np.linspace(0, 2 * np.pi, 26, endpoint=False)]
    c = Campo(1024, 1024, False)
    esc = 0.31  # as lajes ocupam o miolo da textura; as rachaduras compridas vão até a beira
    pedacos = []
    feitas = set()
    for i, p in enumerate(pts):
        pol = [b.copy() for b in borda]
        for j, q in enumerate(pts):
            if i != j:
                n = q - p
                L = np.linalg.norm(n)
                pol = cortar(pol, n / L, float((p + q) @ n) / (2 * L))
        if len(pol) < 3:
            continue
        pedacos.append({"centro": np.mean(pol, 0).tolist(), "pontos": [v.tolist() for v in pol]})
        for k in range(len(pol)):
            a, b = pol[k], pol[(k + 1) % len(pol)]
            chave = tuple(sorted([tuple(np.round(a, 3)), tuple(np.round(b, 3))]))
            if chave in feitas or np.linalg.norm(a - b) < 0.02:
                continue
            feitas.add(chave)
            ra, rb = np.linalg.norm(a), np.linalg.norm(b)
            wa, wb = (0.0045 + 0.0135 * max(0.0, 1 - x) ** 1.3 for x in (ra, rb))
            c.quebrada(a * esc + 0.5, b * esc + 0.5, wa, wb, rng.random(), 0.02, 0.4)
    for i in range(15):
        a = 2 * np.pi * (i + rng.uniform(-0.3, 0.3)) / 15
        ini = esc * rng.uniform(0.72, 0.98)
        c.ramo(np.array([np.cos(a), np.sin(a)]) * ini + 0.5, a, (0.48 - ini) * rng.uniform(0.6, 1.15), rng.uniform(0.006, 0.011), 1)
    c.gravar("vfx_cratera.png")
    with open(os.path.join(SAIDA, "malhas", "lajes.json"), "w") as f:
        json.dump({"escala_na_textura": esc, "pedacos": pedacos}, f)
    print(len(pedacos), "lajes")


if __name__ == "__main__":
    if sys.argv[1:] == ["rocha"]:
        ruidos_rocha()
        sys.exit()
    os.makedirs(os.path.join(SAIDA, "malhas"), exist_ok=True)
    ruidos()
    ruidos_rocha()
    petalas()
    fenda()
    lajes_e_cratera()
