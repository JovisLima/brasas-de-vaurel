# Peça de malha em vetores (pontos, triângulos, textura): cortar numa linha qualquer, espelhar, tampar e virar objeto, mesmo com
# um milhão de pontos. Usada pelos chefes que saem de modelo do Tripo em alta (corpo_silencio.py, corpo_sentinela.py).
import os
import bpy
import numpy as np
from mathutils.kdtree import KDTree
from oficina import cena, coords, ler, luz_propria, passo, pintar, por_coords, so

GIRA = np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]])   # do modelo do Tripo para os eixos dos chefes (frente em -y, z para cima)


def arvore(p):
    t = KDTree(len(p))
    for i, v in enumerate(p.tolist()):
        t.insert(v, i)
    t.balance()
    return t


def perto(t, q, n=1):
    """Os n pontos de t mais perto de cada ponto de q e quanto cada um pesa."""
    r, w = np.empty((len(q), n), int), np.empty((len(q), n))
    for i, v in enumerate(q.tolist()):
        for k, (_, j, d) in enumerate(t.find_n(v, n)):
            r[i, k], w[i, k] = j, 1 / (d + 1e-6)
    return r, w / w.sum(1, keepdims=True)


def ilhas(f, n):
    """O número da ilha de cada ponto."""
    pai = np.arange(n); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]]])
    while True:
        x, y = pai[e[:, 0]], pai[e[:, 1]]; m = np.minimum(x, y)
        novo = pai.copy(); np.minimum.at(novo, x, m); np.minimum.at(novo, y, m)
        for _ in range(4):
            novo = novo[novo]
        if (novo == pai).all():
            return pai
        pai = novo


def maior_ilha(p):
    i = ilhas(p.f, len(p.co)); q = np.bincount(i[p.f[:, 0]]).argmax()
    return p.faces(i[p.f[:, 0]] == q)


class Peca:
    """co: pontos; f: triângulos; uv: um par por canto; por ponto: tinta (cor pintada por cima) e cobre (quanto), e o que mais se puser em `at`."""

    def __init__(self, co, f, uv, at=None):
        self.co, self.f, self.uv = np.asarray(co, float), np.asarray(f, np.int64), np.asarray(uv, np.float32)
        self.at = dict(at or {})
        self.at.setdefault("tinta", np.zeros((len(self.co), 3), np.float32)); self.at.setdefault("cobre", np.zeros(len(self.co), np.float32))

    @classmethod
    def do_objeto(cls, o, gira=np.eye(3)):
        m = o.data
        co = np.empty(len(m.vertices) * 3, np.float32); m.vertices.foreach_get("co", co)
        f = np.empty(len(m.loops), np.int32); m.loops.foreach_get("vertex_index", f)
        uv = np.empty(len(m.loops) * 2, np.float32); m.uv_layers.active.data.foreach_get("uv", uv)
        return cls(co.reshape(-1, 3).astype(float) @ np.asarray(gira).T, f.reshape(-1, 3), uv.reshape(-1, 3, 2))

    def faces(self, k):
        """Só estas faces, sem os pontos que sobram."""
        f = self.f[k]
        usa, novo = np.unique(f, return_inverse=True)
        return Peca(self.co[usa], novo.reshape(-1, 3), self.uv[k], {n: v[usa] for n, v in self.at.items()})

    def fatiar(self, v):
        """Corta as faces por onde passa v = 0 (um valor por ponto). Devolve de que lado cada face ficou (True: v > 0)."""
        v = np.where(np.abs(v) < 1e-9, 1e-9, v)
        s = v[self.f] > 0; n = s.sum(1); m = (n > 0) & (n < 3)
        fm, um, sm = self.f[m], self.uv[m], s[m]
        sozinho = np.where(sm.sum(1) == 1, sm.argmax(1), (~sm).argmax(1))
        r = (sozinho[:, None] + np.arange(3)) % 3
        fm, um = np.take_along_axis(fm, r, 1), np.take_along_axis(um, r[..., None], 1)
        pares = np.sort(np.concatenate([fm[:, [0, 1]], fm[:, [0, 2]]]), 1)
        ar, qual = np.unique(pares, axis=0, return_inverse=True); qual = qual.reshape(2, -1) + len(self.co)
        t = v[ar[:, 0]] / (v[ar[:, 0]] - v[ar[:, 1]])
        mete = lambda x: np.concatenate([x, (x[ar[:, 0]].T * (1 - t) + x[ar[:, 1]].T * t).T.astype(x.dtype)])
        self.co = mete(self.co); self.at = {n: mete(x) for n, x in self.at.items()}
        va, vb, vc = v[fm[:, 0]], v[fm[:, 1]], v[fm[:, 2]]
        ub = um[:, 0] + (um[:, 1] - um[:, 0]) * (va / (va - vb))[:, None]; uc = um[:, 0] + (um[:, 2] - um[:, 0]) * (va / (va - vc))[:, None]
        ab, ac = qual
        novas = np.concatenate([np.stack([fm[:, 0], ab, ac], 1), np.stack([ab, fm[:, 1], fm[:, 2]], 1), np.stack([ab, fm[:, 2], ac], 1)])
        uvs = np.concatenate([np.stack([um[:, 0], ub, uc], 1), np.stack([ub, um[:, 1], um[:, 2]], 1), np.stack([ub, um[:, 2], uc], 1)])
        lado = np.concatenate([va > 0, va < 0, va < 0])
        self.f, self.uv = np.concatenate([self.f[~m], novas]), np.concatenate([self.uv[~m], uvs.astype(np.float32)])
        return np.concatenate([n[~m] == 3, lado])

    def espelhada(self):
        return Peca(self.co * (-1, 1, 1), self.f[:, ::-1], self.uv[:, ::-1], self.at)

    def mais(self, outra, solda=None):
        """Junta outra peça. solda: distância em que os pontos de beira viram um só."""
        n = len(self.co)
        nada = lambda p, x: np.zeros((len(p.co),) + x.shape[1:], x.dtype)   # o que só uma das duas tem fica zerado na outra
        at = {k: np.concatenate([q.at[k] if k in q.at else nada(q, self.at.get(k, outra.at.get(k))) for q in (self, outra)]) for k in {**self.at, **outra.at}}
        r = Peca(np.concatenate([self.co, outra.co]), np.concatenate([self.f, outra.f + n]), np.concatenate([self.uv, outra.uv]), at)
        if solda:
            b = np.unique(np.concatenate(r.beiras() or [np.zeros(0, int)]))
            de = np.arange(len(r.co))
            _, primeiro, qual = np.unique(np.round(r.co[b] / solda).astype(np.int64), axis=0, return_index=True, return_inverse=True)
            de[b] = b[primeiro][qual.reshape(-1)]
            r.f = de[r.f]
            boa = (r.f[:, 0] != r.f[:, 1]) & (r.f[:, 1] != r.f[:, 2]) & (r.f[:, 0] != r.f[:, 2])
            r = r.faces(boa)
        return r

    def beiras(self):
        """Os contornos abertos, cada um como a fila de pontos no sentido em que a tampa deve girar."""
        a = np.concatenate([self.f[:, [0, 1]], self.f[:, [1, 2]], self.f[:, [2, 0]]])
        n = len(self.co)
        chave, volta = a[:, 0] * n + a[:, 1], a[:, 1] * n + a[:, 0]
        so_ = a[~np.isin(chave, volta)]
        prox = {}
        for i, j in so_:
            prox.setdefault(j, []).append(i)      # ao contrário da face
        r = []
        while prox:
            i = next(iter(prox)); anel = [i]
            while True:
                fila = prox.get(anel[-1])
                if not fila:
                    break
                j = fila.pop()
                if not fila:
                    del prox[anel[-1]]
                if j == anel[0]:
                    break
                anel.append(j)
            r.append(np.array(anel))
        return r

    def por(self, co, f, tinta=None, cobre=1.0):
        """Acrescenta pontos e faces (os índices das faces já contam os pontos velhos)."""
        n, m = len(self.co), len(co)
        self.co = np.concatenate([self.co, np.asarray(co, float).reshape(-1, 3)])
        for k, x in self.at.items():
            novo = np.zeros((m,) + x.shape[1:], x.dtype)
            if k == "tinta" and tinta is not None:
                novo[:] = tinta
            if k == "cobre":
                novo[:] = cobre
            self.at[k] = np.concatenate([x, novo])
        f = np.asarray(f, np.int64).reshape(-1, 3)
        self.f = np.concatenate([self.f, f]); self.uv = np.concatenate([self.uv, np.full((len(f), 3, 2), .001, np.float32) + np.array([[0, 0], [.001, 0], [0, .001]], np.float32)])
        return np.arange(n, n + m)

    def tampar(self, tinta=(.05, .045, .06), fundo=(0, 0, 0)):
        """Fecha cada contorno com um leque até o meio dele (deslocado de `fundo`)."""
        for anel in self.beiras():
            if len(anel) > 2:
                meio = {k: x[anel].mean(0) for k, x in self.at.items() if k not in ("tinta", "cobre")}
                c = self.por([self.co[anel].mean(0) + np.asarray(fundo)], np.zeros((0, 3)), tinta)[0]
                for k, x in meio.items():
                    self.at[k][c] = x
                self.por(np.zeros((0, 3)), np.stack([anel, np.roll(anel, -1), np.full(len(anel), c)], 1))
        return self

    def mudar(self, R=np.eye(3), pivo=(0, 0, 0), vezes=1.0, leva=(0, 0, 0)):
        self.co = (self.co - pivo) * vezes @ np.asarray(R).T + pivo + leva
        return self

    def copia(self):
        return Peca(self.co.copy(), self.f.copy(), self.uv.copy(), {k: v.copy() for k, v in self.at.items()})

    def objeto(self, nome, material):
        m = bpy.data.meshes.new(nome)
        m.vertices.add(len(self.co)); m.vertices.foreach_set("co", self.co.astype(np.float32).ravel())
        m.loops.add(self.f.size); m.loops.foreach_set("vertex_index", self.f.astype(np.int32).ravel())
        m.polygons.add(len(self.f)); m.polygons.foreach_set("loop_start", np.arange(0, self.f.size, 3, dtype=np.int32))
        m.uv_layers.new(name="UVMap").data.foreach_set("uv", self.uv.ravel())
        m.update(calc_edges=True); m.validate()
        o = bpy.data.objects.new(nome, m); cena.collection.objects.link(o)
        pintar(o, np.clip(self.at["tinta"], 0, 1), np.clip(self.at["cobre"], 0, 1))
        m.materials.append(material)
        return o


def abrir(caminho, textura, nome, faces):
    """(peça em alta, material, malha leve como objeto, pontos e triângulos dela)."""
    o = ler(caminho, nome)
    p = Peca.do_objeto(o, GIRA)
    luz_propria(o, bpy.data.images.load(os.path.abspath(textura)), por_cima=True)
    mat = o.data.materials[0]
    so(o)
    m = o.modifiers.new("dec", "DECIMATE"); m.ratio = faces / len(p.f); m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    por_coords(o, coords(o) @ GIRA.T)
    leve = Peca.do_objeto(o)
    passo("%s: %d triângulos em alta, %d na leve" % (nome, len(p.f), len(leve.f)))
    return p, mat, o, leve
