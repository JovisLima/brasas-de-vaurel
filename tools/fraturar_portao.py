#!/usr/bin/env python3
"""Quebra a portaria (vil_portao.glb) em pedaços fechados e monta a queda dela (vil_portao_queda.glb).

A ruína sai da própria portaria: mesma pedra, mesma textura. Só numpy, sem Blender. Três passos:

  python3 tools/fraturar_portao.py quebrar /tmp/cacos.glb
  godot --headless --path . res://tools/queda_portao.tscn -- /tmp/cacos.glb /tmp/queda.json
  python3 tools/fraturar_portao.py juntar /tmp/cacos.glb /tmp/queda.json assets/modelos/tripo/vil_portao_queda.glb

No arquivo final: o nó "cacos" (um nó por pedaço + a animação "cair") e o nó "ruina" (todos os pedaços onde
pararam, numa malha só). Medidas em metros, frente da portaria em +Z, como no vil_portao.glb.
"""
import json
import struct
import sys

import numpy as np

ORIGEM = "assets/modelos/tripo/vil_portao.glb"
TAM = np.array([11.0, 5.575, 2.6])  # PORTAO_TAM em scripts/muralha.gd
SEMENTE = 11
# janelas da textura (u0, v0, u1, v1): pedra para o miolo dos cortes, tábua para as folhas quebradas
PEDRA = (0.211, 0.083, 0.27, 0.161)
TABUA = (0.595, 0.715, 0.67, 0.75)
MIN_VOLUME = 0.012  # m³: farelo menor que isso não vira pedaço


# ---------------------------------------------------------------- glb
def ler(caminho):
    b = open(caminho, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def dados(j, bn, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t = {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a["componentType"]]
    c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride", c * np.dtype(t).itemsize)
    bruto = np.frombuffer(bn, np.uint8)
    linhas = np.arange(a["count"])[:, None] * passo + ini + np.arange(c * np.dtype(t).itemsize)
    return bruto[linhas].tobytes() and np.frombuffer(bruto[linhas].tobytes(), t).reshape(-1, c)


class Escritor:
    def __init__(self):
        self.bin = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "tools/fraturar_portao.py"}, "scene": 0,
                  "scenes": [{"nodes": []}], "nodes": [], "meshes": [], "accessors": [], "bufferViews": []}

    def bloco(self, b, alvo=None):
        while len(self.bin) % 4:
            self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": len(b)}
        if alvo:
            v["target"] = alvo
        self.bin += b
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def acc(self, a, tipo, alvo=None):
        comp = 5125 if a.dtype == np.uint32 else 5126
        r = {"bufferView": self.bloco(a.tobytes(), alvo), "componentType": comp, "count": len(a), "type": tipo}
        if comp == 5126:
            q = a.reshape(len(a), -1)
            r["min"], r["max"] = q.min(0).tolist(), q.max(0).tolist()
        self.j["accessors"].append(r)
        return len(self.j["accessors"]) - 1

    def malha(self, nome, P, N, UV):
        chave = np.hstack([P.round(5), N.round(2), UV.round(5)])
        _, ini, inv = np.unique(chave, axis=0, return_index=True, return_inverse=True)
        at = {"POSITION": self.acc(P[ini].astype(np.float32), "VEC3", 34962),
              "NORMAL": self.acc(N[ini].astype(np.float32), "VEC3", 34962),
              "TEXCOORD_0": self.acc(UV[ini].astype(np.float32), "VEC2", 34962)}
        idx = self.acc(inv.reshape(-1).astype(np.uint32), "SCALAR", 34963)
        self.j["meshes"].append({"name": nome, "primitives": [{"attributes": at, "indices": idx, "material": 0}]})
        return len(self.j["meshes"]) - 1

    def no(self, **k):
        self.j["nodes"].append(k)
        return len(self.j["nodes"]) - 1

    def material(self, j, bn):
        """O material e as texturas do modelo de origem."""
        self.j["materials"] = [dict(j["materials"][0], name="vil_portao_queda")]
        self.j["textures"], self.j["samplers"] = j["textures"], j.get("samplers", [{}])
        self.j["images"] = []
        for im in j["images"]:
            v = j["bufferViews"][im["bufferView"]]
            o = v.get("byteOffset", 0)
            self.j["images"].append({"mimeType": im["mimeType"], "bufferView": self.bloco(bn[o:o + v["byteLength"]])})

    def salvar(self, caminho):
        while len(self.bin) % 4:
            self.bin.append(0)
        self.j["buffers"] = [{"byteLength": len(self.bin)}]
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(caminho, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.bin)))
            f.write(struct.pack("<I4s", len(t), b"JSON") + t)
            f.write(struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


# ---------------------------------------------------------------- corte
class Malha:
    """Malha fechada: posições partilhadas (V, F) e normal/uv por canto (N, T)."""

    def __init__(self, V, F, N, T):
        self.V, self.F, self.N, self.T = V, F, N, T


def _janela(p, w):
    """Planar em metros, indo e voltando dentro da janela da textura (sem emenda)."""
    k = np.abs((p * 0.45) % 2.0 - 1.0)
    return np.array([w[0], w[1]]) + k * np.array([w[2] - w[0], w[3] - w[1]])


def _dentro(p, poli):
    a, b = poli, np.roll(poli, -1, 0)
    c = (a[:, 1] > p[1]) != (b[:, 1] > p[1])
    with np.errstate(divide="ignore", invalid="ignore"):
        x = (b[:, 0] - a[:, 0]) * (p[1] - a[:, 1]) / (b[:, 1] - a[:, 1]) + a[:, 0]
    return bool(np.sum(c & (p[0] < x)) % 2)


def _area(q):
    return 0.5 * float(np.sum(q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]))


def _orelhas(ids, P):
    """Triângulos de um polígono simples (anti-horário) por corte de orelhas."""
    ids = list(ids)
    tri = []
    while len(ids) > 3:
        n = len(ids)
        q = P[ids]
        a, c = np.roll(q, 1, 0), np.roll(q, -1, 0)
        z = (q[:, 0] - a[:, 0]) * (c[:, 1] - q[:, 1]) - (q[:, 1] - a[:, 1]) * (c[:, 0] - q[:, 0])
        achou = -1
        for i in np.argsort(-z):  # as mais abertas primeiro
            if z[i] <= 1e-12:
                break
            A, B, C = a[i], q[i], c[i]
            s = [(v[0] - u[0]) * (q[:, 1] - u[1]) - (v[1] - u[1]) * (q[:, 0] - u[0]) for u, v in ((A, B), (B, C), (C, A))]
            d = (s[0] > 1e-12) & (s[1] > 1e-12) & (s[2] > 1e-12)
            if not d.any():
                achou = int(i)
                break
        if achou < 0:
            achou = int(np.argmin(np.abs(z)))  # sobra degenerada: tira o canto mais reto
        tri.append((ids[achou - 1], ids[achou], ids[(achou + 1) % n]))
        ids.pop(achou)
    tri.append(tuple(ids))
    return tri


def cortar(m, ponto, normal):
    """Fica com o lado de trás do plano e fecha o corte com pedra."""
    d = (m.V - ponto) @ normal
    d[np.abs(d) < 1e-7] = -1e-7
    s = d[m.F] > 0
    k = s.sum(1)
    if not k.any():
        return m
    if (k == 3).all():
        return None
    V = list(m.V)
    novo = {}

    def meio(a, b):
        c = (min(a, b), max(a, b))
        if c not in novo:
            t = d[c[0]] / (d[c[0]] - d[c[1]])
            novo[c] = len(V)
            V.append(m.V[c[0]] + (m.V[c[1]] - m.V[c[0]]) * t)
        return novo[c]

    fica = k == 0
    F, N, T = [m.F[fica]], [m.N[fica]], [m.T[fica]]
    f2, n2, t2, prox = [], [], [], {}
    for i in np.nonzero((k == 1) | (k == 2))[0]:
        f, n, t = m.F[i], m.N[i], m.T[i]
        cantos, sai, entra = [], None, None
        for e in range(3):
            g = (e + 1) % 3
            a, b = f[e], f[g]
            if d[a] <= 0:
                cantos.append((a, n[e], t[e]))
            if (d[a] > 0) != (d[b] > 0):
                w = d[a] / (d[a] - d[b])
                p = meio(a, b)
                cantos.append((p, n[e] + (n[g] - n[e]) * w, t[e] + (t[g] - t[e]) * w))
                if d[a] <= 0:
                    sai = p
                else:
                    entra = p
        prox.setdefault(entra, []).append(sai)  # a tampa corre no sentido contrário da casca
        for e in range(1, len(cantos) - 1):
            c = (cantos[0], cantos[e], cantos[e + 1])
            f2.append([x[0] for x in c])
            n2.append([x[1] for x in c])
            t2.append([x[2] for x in c])
    V = np.array(V)
    # contornos do corte
    ux = np.cross(normal, [0.0, 1.0, 0.0] if abs(normal[1]) < 0.9 else [1.0, 0.0, 0.0])
    ux /= np.linalg.norm(ux)
    P = np.stack([V @ ux, V @ np.cross(normal, ux)], 1)
    voltas = []
    while prox:
        ini = next(iter(prox))
        p, v = ini, []
        while p in prox:
            v.append(p)
            q = prox[p].pop()
            if not prox[p]:
                del prox[p]
            p = q
            if p == ini:
                break
        if len(v) > 2:
            voltas.append(v)
    fora = [v for v in voltas if _area(P[v]) > 0]
    furos = [v for v in voltas if _area(P[v]) < 0]
    donos = [[] for _ in fora]
    for h in furos:
        cand = [i for i, o in enumerate(fora) if _dentro(P[h[0]], P[o])]
        if cand:
            donos[min(cand, key=lambda i: _area(P[fora[i]]))].append(h)
    for o, hs in zip(fora, donos):
        o = list(o)
        for h in sorted(hs, key=lambda h: -P[h][:, 0].max()):
            i = int(np.argmax(P[h][:, 0]))
            h = h[i:] + h[:i]
            j = int(np.argmin(((P[o] - P[h[0]]) ** 2).sum(1)))
            o = o[:j + 1] + h + [h[0]] + o[j:]
        for a, b, c in _orelhas(o, P):
            f2.append([a, b, c])
            n2.append([normal] * 3)
            t2.append([_janela(P[x], PEDRA) for x in (a, b, c)])
    if f2:
        F.append(np.array(f2))
        N.append(np.array(n2, float))
        T.append(np.array(t2, float))
    return Malha(V, np.vstack(F), np.vstack(N), np.vstack(T))


def soltos(m):
    """Separa o que não está ligado."""
    pai = list(range(len(m.V)))

    def raiz(a):
        while pai[a] != a:
            pai[a] = pai[pai[a]]
            a = pai[a]
        return a

    for a, b, c in m.F:
        pai[raiz(a)] = raiz(b)
        pai[raiz(b)] = raiz(c)
    g = np.array([raiz(a) for a in m.F[:, 0]])
    return [Malha(m.V, m.F[g == k], m.N[g == k], m.T[g == k]) for k in np.unique(g)]


def volume(m):
    a, b, c = (m.V[m.F[:, i]] for i in range(3))
    return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6.0)


def tabua(centro, tam, giro):
    """Uma ripa das folhas do portão."""
    c = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * tam * 0.5
    R = np.array([[np.cos(giro), -np.sin(giro), 0], [np.sin(giro), np.cos(giro), 0], [0, 0, 1]])
    V = c @ R.T + centro
    lados = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    F, N, T = [], [], []
    for l in lados:
        n = np.cross(V[l[1]] - V[l[0]], V[l[2]] - V[l[0]])
        n /= np.linalg.norm(n)
        cantos = [(TABUA[0], TABUA[1]), (TABUA[0], TABUA[3]), (TABUA[2], TABUA[3]), (TABUA[2], TABUA[1])]
        for t in ((0, 1, 2), (0, 2, 3)):
            F.append([l[i] for i in t])
            N.append([n] * 3)
            T.append([cantos[i] for i in t])
    return Malha(V, np.array(F), np.array(N), np.array(T, float))


def quebrar(saida):
    j, bn = ler(ORIGEM)
    p = j["meshes"][0]["primitives"][0]
    P = dados(j, bn, p["attributes"]["POSITION"]).astype(float)
    N = dados(j, bn, p["attributes"]["NORMAL"]).astype(float)
    T = dados(j, bn, p["attributes"]["TEXCOORD_0"]).astype(float)
    I = dados(j, bn, p["indices"]).reshape(-1, 3).astype(int)
    lo, hi = P.min(0), P.max(0)
    esc = TAM / (hi - lo)
    P = (P - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) * esc
    N = N / esc
    N /= np.linalg.norm(N, axis=1)[:, None]
    V, inv = np.unique(P.round(5), axis=0, return_inverse=True)
    F = inv.reshape(-1)[I]
    bom = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2])
    casa = Malha(V, F[bom], N[I][bom], T[I][bom])
    rng = np.random.default_rng(SEMENTE)
    # sementes: grade solta, mais fina embaixo (blocos) e no arco
    s = []
    for x in np.arange(-5.0, 5.1, 1.1):
        for y in np.arange(0.5, 6.0, 0.95):
            s.append([x, y, rng.uniform(-0.8, 0.8)] + rng.uniform(-0.36, 0.36, 3) * [1, 1, 0.5])
    s = np.array(s)
    pecas = []
    for i, a in enumerate(s):
        m = casa
        for k in np.argsort(((s - a) ** 2).sum(1))[1:26]:
            n = s[k] - a
            m = cortar(m, (a + s[k]) / 2, n / np.linalg.norm(n))
            if m is None:
                break
        if m is not None:
            pecas += [q for q in soltos(m) if volume(q) > MIN_VOLUME]
    total = volume(casa)
    print("volume da portaria %.2f m³, dos pedaços %.2f m³, %d pedaços" % (total, sum(volume(q) for q in pecas), len(pecas)))
    for i in range(7):  # folhas de madeira do arco
        pecas.append(tabua(np.array([-1.15 + 0.38 * i, 1.2 + rng.uniform(-0.2, 0.2), 0.0]), np.array([0.32, rng.uniform(1.3, 2.3), 0.12]), rng.uniform(-0.15, 0.15)))
    e = Escritor()
    e.material(j, bn)
    for i, m in enumerate(pecas):
        usados = np.unique(m.F)
        c = (m.V[usados].min(0) + m.V[usados].max(0)) / 2
        n = m.N.reshape(-1, 3)
        n = n / np.maximum(np.linalg.norm(n, axis=1)[:, None], 1e-9)
        nome = "caco_%02d" % i
        k = e.malha(nome, (m.V[m.F] - c).reshape(-1, 3), n, m.T.reshape(-1, 2))
        e.j["scenes"][0]["nodes"].append(e.no(name=nome, mesh=k, translation=c.tolist()))
    e.salvar(saida)


# ---------------------------------------------------------------- queda
def girar(q, v):
    u = q[:3]
    return v + 2.0 * np.cross(u, np.cross(u, v) + q[3] * v)


def juntar(cacos, queda, saida):
    j, bn = ler(cacos)
    r = json.load(open(queda))
    e = Escritor()
    e.material(j, bn)
    tempo = e.acc(np.arange(r["quadros"], dtype=np.float32) / r["fps"], "SCALAR")
    anim = {"name": "cair", "samplers": [], "channels": []}
    filhos, P, N, T = [], [], [], []
    for n in j["nodes"]:
        pr = j["meshes"][n["mesh"]]["primitives"][0]
        i = dados(j, bn, pr["indices"]).reshape(-1)
        p, nn, t = (dados(j, bn, pr["attributes"][a])[i] for a in ("POSITION", "NORMAL", "TEXCOORD_0"))
        mov = np.array(r["cacos"][n["name"]], np.float32)  # x y z qx qy qz qw por quadro
        k = e.malha(n["name"], p, nn, t)
        no = e.no(name=n["name"], mesh=k, translation=mov[0, :3].tolist(), rotation=mov[0, 3:].tolist())
        filhos.append(no)
        for a, b, cam, tipo in ((0, 3, "translation", "VEC3"), (3, 7, "rotation", "VEC4")):
            anim["samplers"].append({"input": tempo, "output": e.acc(mov[:, a:b].copy(), tipo), "interpolation": "LINEAR"})
            anim["channels"].append({"sampler": len(anim["samplers"]) - 1, "target": {"node": no, "path": cam}})
        q, o = mov[-1, 3:].astype(float), mov[-1, :3]
        if r["some"].get(n["name"]):
            continue  # afundou no chão no meio do caminho
        P.append(girar(q, p) + o)
        N.append(girar(q, nn))
        T.append(t)
    e.j["animations"] = [anim]
    e.j["scenes"][0]["nodes"] = [e.no(name="cacos", children=filhos),
                                 e.no(name="ruina", mesh=e.malha("ruina", np.vstack(P), np.vstack(N), np.vstack(T)))]
    e.salvar(saida)


if __name__ == "__main__":
    {"quebrar": quebrar, "juntar": juntar}[sys.argv[1]](*sys.argv[2:])
