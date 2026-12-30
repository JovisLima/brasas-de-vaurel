"""Base dos bigodes e adornos do personagem (usada por tools/gerar_adornos.py): lê o corpo do jogo, acha a pele em
qualquer ponto do rosto e faz as formas (mechas, faixas, tubos, chapas). Só numpy.

Tudo no espaço do corpo do arquivo: +X esquerda do personagem, +Y cima, +Z frente, corpo com 1,9 de altura.
"""
import json
import os
import struct

import numpy as np

TIPOS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def _acessor(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t = np.dtype(TIPOS[a["componentType"]])
    c = N[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride", 0) or t.itemsize * c
    idx = np.arange(a["count"])[:, None] * passo + np.arange(t.itemsize * c)[None] + ini
    r = np.frombuffer(b, np.uint8)[idx].copy().view(t).reshape(-1, c)
    return r / np.iinfo(t).max if a.get("normalized") else r


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-12)


def suave(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def curva(pontos, n):
    """Catmull-Rom por `pontos` (k, d), com `n` amostras igualmente espaçadas no comprimento."""
    p = np.asarray(pontos, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    fino = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, 24, endpoint=i == len(p) - 3)[:, None]
        a, b, c, d = p[i - 1], p[i], p[i + 1], p[i + 2]
        fino.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    f = np.vstack(fino)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(f, axis=0), axis=1))]
    alvo = np.linspace(0, s[-1], n)
    return np.stack([np.interp(alvo, s, f[:, k]) for k in range(f.shape[1])], 1)


class Pele:
    """A pele da cabeça e do pescoço de um corpo."""

    def __init__(self, arquivo, esc=1.0, meio=np.zeros(3), orelha_x=0.104, faixa=(1.675, 1.768)):
        b = open(arquivo, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        j = json.loads(b[20:20 + n])
        b = b[20 + n + 8:]
        p = j["meshes"][0]["primitives"][0]
        a = p["attributes"]
        self.P = _acessor(j, b, a["POSITION"]).astype(float)
        self.Nv = unit(_acessor(j, b, a["NORMAL"]))
        self.uv = _acessor(j, b, a["TEXCOORD_0"]).astype(float)
        self.I = _acessor(j, b, p["indices"]).reshape(-1, 3).astype(int)
        self.P = (self.P - meio) / esc + meio
        alto = self.P[self.I][:, :, 1].min(1) > 1.32
        self.T = self.I[alto]
        self.A = self.P[self.T[:, 0]]
        self.E1 = self.P[self.T[:, 1]] - self.A
        self.E2 = self.P[self.T[:, 2]] - self.A
        # triângulos das orelhas: as faixas que dão a volta na cabeça passam por fora da conta deles
        c = self.P[self.T].mean(1)
        self.orelha = (np.abs(c[:, 0]) > orelha_x / esc) & (c[:, 1] > (faixa[0] - meio[1]) / esc + meio[1]) & (c[:, 1] < (faixa[1] - meio[1]) / esc + meio[1]) & (c[:, 2] < 0.03)

    def raios(self, o, d, fora=True, quais=None):
        """Onde cada raio (origem `o`, direção unitária `d`) cruza a pele: a batida mais longe (`fora`) ou a mais
        perto. Devolve distância (nan sem batida) e índice do triângulo."""
        o = np.atleast_2d(np.asarray(o, float))
        d = np.broadcast_to(np.atleast_2d(np.asarray(d, float)), o.shape)
        ts = np.full(len(o), np.nan)
        ks = np.full(len(o), -1)
        A, E1, E2 = self.A, self.E1, self.E2
        ids = np.arange(len(A)) if quais is None else np.nonzero(quais)[0]
        A, E1, E2 = A[ids], E1[ids], E2[ids]
        for i0 in range(0, len(o), 512):
            oo, dd = o[i0:i0 + 512, None], d[i0:i0 + 512, None]
            h = np.cross(dd, E2[None])
            det = (E1[None] * h).sum(-1)
            ok = np.abs(det) > 1e-14
            inv = np.where(ok, 1 / np.where(ok, det, 1), 0)
            s = oo - A[None]
            u = (s * h).sum(-1) * inv
            q = np.cross(s, E1[None])
            v = (dd * q).sum(-1) * inv
            t = (E2[None] * q).sum(-1) * inv
            ok &= (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (t > 1e-9)
            t = np.where(ok, t, -np.inf if fora else np.inf)
            k = t.argmax(1) if fora else t.argmin(1)
            tt = t[np.arange(len(k)), k]
            bom = np.isfinite(tt)
            ts[i0:i0 + 512][bom] = tt[bom]
            ks[i0:i0 + 512][bom] = ids[k[bom]]
        return ts, ks

    def normal(self, p, raio=0.012):
        """Normal macia da pele em volta de cada ponto (média das normais dos vértices próximos)."""
        p = np.atleast_2d(p)
        perto = self.P[:, 1] > 1.32
        V, Nv = self.P[perto], self.Nv[perto]
        d2 = ((p[:, None] - V[None]) ** 2).sum(-1)
        m = np.maximum(d2.min(1, keepdims=True), 0)
        w = np.exp(-(d2 - m) / (raio * raio))
        return unit((w[..., None] * Nv[None]).sum(1))

    def frente(self, x, y, raio=0.012):
        """Ponto da pele de frente (o mais à frente em x, y) e a normal macia dele. Fora do rosto, o ponto da borda."""
        x, y = np.broadcast_arrays(np.atleast_1d(np.asarray(x, float)), np.atleast_1d(np.asarray(y, float)))
        o = np.stack([x, y, np.full_like(x, 1.0)], 1)
        t, _ = self.raios(o, [0, 0, -1.0], fora=False)
        z = 1.0 - t
        for i in np.nonzero(np.isnan(z))[0]:
            # fora do contorno do rosto: encosta no ponto mais perto da borda, na mesma altura
            for enc in np.linspace(0.98, 0.0, 50):
                t1, _ = self.raios([[x[i] * enc, y[i], 1.0]], [0, 0, -1.0], fora=False)
                if not np.isnan(t1[0]):
                    z[i] = 1.0 - t1[0]
                    break
        p = np.stack([x, y, z], 1)
        return p, self.normal(p, raio)

    def volta(self, centro, dirs, orelhas=False):
        """Pele vista de dentro da cabeça: para cada direção a partir de `centro`, o ponto mais de fora."""
        dirs = unit(np.atleast_2d(dirs))
        o = np.broadcast_to(np.asarray(centro, float), dirs.shape)
        t, _ = self.raios(o, dirs, True, None if orelhas else ~self.orelha)
        return o + dirs * t[:, None]


RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "modelos", "tripo")
## Marcos do rosto de cada corpo, medidos na malha e na pintura da pele. nariz: base do nariz; boca: meio da linha
## da boca; canto: canto da boca; queixo: ponta de baixo; olho: meio do olho; testa: altura das faixas; lobo: furo do
## brinco; orelha_y/z: por onde a haste dos óculos passa, em cima da orelha; orelha_th: ângulo da frente da orelha visto
## do meio da boca (0 = frente do rosto), onde a barba acaba; pescoco_*: eixo do pescoço e altura dos colares atrás e dos lados;
## colar: altura deles na frente.
CORPOS = {
    "jog_base_masculino": {"nariz": 1.722, "asa": 0.020, "boca": 1.7045, "canto": (0.030, 1.7055), "queixo": 1.655,
                           "olho": (0.037, 1.781), "testa": 1.826, "lobo": (0.084, 1.732, 0.002),
                           "orelha_y": 1.797, "orelha_z": 0.004, "orelha_th": 80.0, "pescoco_z": -0.03, "pescoco_tras": 1.660,
                           "pescoco_lado": 1.640, "colar": 1.585, "esc": 0.75, "orelha_x": 0.0805, "orelha_faixa": (1.722, 1.80)},
    "jog_base_feminino": {"nariz": 1.723, "asa": 0.018, "boca": 1.7015, "canto": (0.0275, 1.7015), "queixo": 1.654,
                          "olho": (0.035, 1.781), "testa": 1.826, "lobo": (0.080, 1.733, -0.025),
                          "orelha_y": 1.796, "orelha_z": -0.022, "orelha_th": 97.0, "pescoco_z": -0.045, "pescoco_tras": 1.660,
                          "pescoco_lado": 1.640, "colar": 1.585, "esc": 0.76, "orelha_x": 0.0790, "orelha_faixa": (1.722, 1.80)},
}
PECAS = {}


def peca(nome):
    def f(func):
        PECAS[nome] = func
        return func
    return f


class Rosto:
    """O corpo e as medidas dele, com as coordenadas de rosto usadas pelos bigodes."""

    def __init__(self, nome):
        self.nome = nome
        m = CORPOS[nome]
        # as peças foram desenhadas para uma cabeça maior: a conta é feita com o rosto ampliado (1/esc) em volta da
        # boca, e a peça pronta encolhe de volta (Peca.encolher)
        self.esc, self.meio = m["esc"], np.array([0.0, m["boca"], 0.0])
        self.pele = Pele(os.path.join(RAIZ, nome + ".glb"), self.esc, self.meio, m["orelha_x"], m["orelha_faixa"])
        y = lambda v: (v - m["boca"]) / self.esc + m["boca"]
        self.m = dict(m, asa=m["asa"] / self.esc, canto=(m["canto"][0] / self.esc, y(m["canto"][1])), olho=(m["olho"][0] / self.esc, y(m["olho"][1])),
                      lobo=(m["lobo"][0] / self.esc, y(m["lobo"][1]), m["lobo"][2] / self.esc), orelha_z=m["orelha_z"] / self.esc, pescoco_z=m["pescoco_z"] / self.esc,
                      **{k: y(m[k]) for k in ("nariz", "boca", "queixo", "testa", "orelha_y", "pescoco_tras", "pescoco_lado", "colar")})

    def xy(self, X, Y):
        """X: 1 = canto da boca. Y: 0 = base do nariz, 1 = linha da boca, 3 = queixo (negativo sobe)."""
        X, Y = np.asarray(X, float), np.asarray(Y, float)
        a = self.m["nariz"] - self.m["boca"]
        b = (self.m["boca"] - self.m["queixo"]) / 2
        return X * self.m["canto"][0], np.where(Y < 1, self.m["nariz"] - Y * a, self.m["boca"] - (Y - 1) * b)


class Peca:
    """Uma peça sendo montada: vértices, cor, UV e ponto de apoio, separados por matéria."""

    def __init__(self):
        self.partes = {}

    def por(self, materia, v, f, uv=None, cor=None, apoio=None, n=None):
        """`apoio`: ponto da pele em que cada vértice se apoia (um só para a peça rígida inteira)."""
        v = np.asarray(v, float).reshape(-1, 3)
        k = len(v)
        f = np.asarray(f, int).reshape(-1, 3)
        uv = np.zeros((k, 2)) if uv is None else np.asarray(uv, float).reshape(-1, 2)
        cor = np.ones((k, 4)) if cor is None else np.asarray(cor, float)
        if cor.ndim == 1:
            cor = np.tile(cor, (k, 1))
        if cor.shape[1] == 3:
            cor = np.c_[cor, np.ones(k)]
        apoio = v if apoio is None else np.asarray(apoio, float)
        if apoio.ndim == 1:
            apoio = np.tile(apoio, (k, 1))
        if n is None:
            n = normais(v, f)
        self.partes.setdefault(materia, []).append((v, n, uv, cor, apoio, f))

    def encolher(self, r):
        """Volta do rosto ampliado para o tamanho do corpo (Rosto.esc)."""
        for ps in self.partes.values():
            ps[:] = [((p[0] - r.meio) * r.esc + r.meio, p[1], p[2], p[3], (p[4] - r.meio) * r.esc + r.meio, p[5]) for p in ps]
        return self

    def juntar(self):
        r = {}
        for m, ps in self.partes.items():
            base = np.cumsum([0] + [len(p[0]) for p in ps])
            r[m] = [np.vstack([p[i] for p in ps]) for i in range(5)] + [np.vstack([p[5] + b for p, b in zip(ps, base)])]
        return r

    def gravar(self, arq):
        """Cabeçalho JSON (uma linha) e depois, por matéria: posição, normal, uv, cor, apoio (float32) e índices (int32)."""
        r = self.juntar()
        cab = [{"materia": m, "v": len(p[0]), "t": len(p[5])} for m, p in r.items()]
        with open(arq, "wb") as a:
            c = json.dumps(cab).encode()
            a.write(struct.pack("<I", len(c)) + c)
            for p in r.values():
                for i in range(5):
                    a.write(p[i].astype("<f4").tobytes())
                a.write(p[5].astype("<i4").tobytes())
        return sum(len(p[5]) for p in r.values())


def normais(v, f):
    """Normais por vértice, juntando os vértices repetidos na mesma posição."""
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    _, inv = np.unique(np.round(v * 50000).astype(int), axis=0, return_inverse=True)
    inv = inv.reshape(-1)
    s = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(s, inv[f[:, k]], fn)
    return unit(s[inv])


def grade(nu, nv, fecha_u=False):
    """Triângulos de uma grade de nu x nv vértices (linha por linha de nv); vista de fora com (u x v) para fora."""
    a = np.arange(nu * nv).reshape(nu, nv)
    if fecha_u:
        a = np.vstack([a, a[:1]])
    p, q, r, s = a[:-1, :-1].ravel(), a[1:, :-1].ravel(), a[1:, 1:].ravel(), a[:-1, 1:].ravel()
    return np.vstack([np.stack([p, q, r], 1), np.stack([p, r, s], 1)])


def tangentes(c):
    return unit(np.gradient(c, axis=0))


def tubo(eixo, fora, larg, gross, lados=8, arco=None, escala_uv=60.0, tampas=False):
    """Tubo em volta de `eixo` (k, 3). `fora`: direção da grossura em cada ponto; `larg`/`gross`: meias medidas.
    `arco`: (de, até) em radianos, para uma casca aberta (0 = lado, pi/2 = para fora). Devolve v, f, uv, t (0 a 1) e a."""
    eixo = np.asarray(eixo, float)
    k = len(eixo)
    T = tangentes(eixo)
    fora = np.broadcast_to(np.asarray(fora, float), eixo.shape)
    Nn = unit(fora - T * (fora * T).sum(1, keepdims=True))
    B = np.cross(T, Nn)
    a = np.linspace(*(arco or (0, 2 * np.pi)), lados + 1)
    larg = np.broadcast_to(np.asarray(larg, float), (k,))
    gross = np.broadcast_to(np.asarray(gross, float), (k,))
    v = eixo[:, None] + B[:, None] * (larg[:, None] * np.cos(a))[..., None] + Nn[:, None] * (gross[:, None] * np.sin(a))[..., None]
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(eixo, axis=0), axis=1))]
    uv = np.stack([np.broadcast_to(a / (2 * np.pi) * np.maximum(larg.max(), gross.max()) * 4 * escala_uv, (k, lados + 1)),
                   np.broadcast_to((s * escala_uv)[:, None], (k, lados + 1))], -1)
    f = grade(k, lados + 1)
    v = v.reshape(-1, 3)
    uv = uv.reshape(-1, 2)
    if tampas:
        for lin, vira in ((0, 1), (k - 1, 0)):
            ini = lin * (lados + 1)
            c = len(v)
            v = np.vstack([v, eixo[lin]])
            uv = np.vstack([uv, uv[ini]])
            q = np.arange(lados)
            t = np.stack([np.full(lados, c), ini + q, ini + q + 1], 1)
            f = np.vstack([f, t[:, ::-1] if not vira else t])
    tt = np.repeat(np.linspace(0, 1, k), lados + 1)
    aa = np.tile(a, k)
    if tampas:
        tt = np.r_[tt, 0, 1]
        aa = np.r_[aa, 0, 0]
    return v, f, uv, tt, aa


def esfera(c, r, esc=(1, 1, 1), nu=14, nv=9, eixo=None):
    """Esfera (ou ovo, com `esc`) em `c`; `eixo`: base 3x3 cujas linhas são os eixos x, y, z da peça."""
    u = np.linspace(0, 2 * np.pi, nu + 1)
    w = np.linspace(0, np.pi, nv)
    p = np.stack([np.sin(w)[None] * np.cos(u)[:, None], np.broadcast_to(np.cos(w)[None], (nu + 1, nv)), np.sin(w)[None] * np.sin(u)[:, None]], -1)
    q = p.reshape(-1, 3) * np.asarray(esc) * r
    if eixo is not None:
        q = q @ np.asarray(eixo)
    f = grade(nu + 1, nv)
    uv = np.stack(np.meshgrid(u / 6.283, w / 3.1416, indexing="ij"), -1).reshape(-1, 2)
    v = q + np.asarray(c)
    return v, arrumar(v, f, c), uv


def arrumar(v, f, centro):
    """Vira os triângulos de uma forma convexa para fora de `centro` (Godot e o arquivo usam a mesma ordem do glTF)."""
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    m = (n * (v[f].mean(1) - np.asarray(centro))).sum(1) < 0
    f = f.copy()
    f[m] = f[m][:, ::-1]
    return f


def torno(perfil, c, eixo, lados=16):
    """Peça de revolução: `perfil` (k, 2) = raio e altura ao longo de `eixo` (base 3x3 com o Y na altura). De baixo para
    cima o perfil é visto de fora; de cima para baixo, por dentro."""
    p = np.asarray(perfil, float)
    a = np.linspace(0, 2 * np.pi, lados + 1)
    q = np.stack([p[:, 0][None] * np.cos(a)[:, None], np.broadcast_to(p[:, 1][None], (lados + 1, len(p))), p[:, 0][None] * np.sin(a)[:, None]], -1).reshape(-1, 3)
    v = q @ np.asarray(eixo) + np.asarray(c)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]
    uv = np.stack([np.repeat(a / 6.283 * p[:, 0].max() * 6.283 * 60, len(p)), np.tile(s * 60, lados + 1)], 1)
    return v, grade(lados + 1, len(p))[:, ::-1], uv


def base_de(y, z=None):
    """Base (linhas x, y, z) com o Y dado e o Z o mais perto possível de `z`."""
    y = unit(y)
    z = np.array([0, 0, 1.0]) if z is None else np.asarray(z, float)
    if abs(float(y @ unit(z))) > 0.98:
        z = np.array([1.0, 0, 0])
    z = unit(z - y * (z @ y))
    return np.stack([np.cross(y, z), y, z])
