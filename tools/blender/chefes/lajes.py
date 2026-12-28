# Separa um modelo de pedra feito de uma casca só nas lajes que o olho vê (superfícies entre um vinco e outro), para cortar o
# corpo sempre no vinco: a borda de cada peça é a borda de uma pedra. Usado pelos chefes de rocha (corpo_eco.py).
import heapq
from itertools import count
import bmesh
import numpy as np


def centros(o):
    c = np.empty(len(o.data.polygons) * 3); o.data.polygons.foreach_get("center", c)
    return c.reshape(-1, 3)


def lajes(o, lim=.12, celula=.022, semente=3):
    """Devolve a laje de cada face. lim: quanto vinco (rad, na média da fronteira) separa duas pedras."""
    cen = centros(o); n = len(cen)
    bm = bmesh.new(); bm.from_mesh(o.data)
    v = np.array([(e.link_faces[0].index, e.link_faces[1].index, e.calc_length(), max(0.0, -e.calc_face_angle_signed(0.0)))
                  for e in bm.edges if len(e.link_faces) == 2]); bm.free()
    A, B, L, ang = v[:, 0].astype(int), v[:, 1].astype(int), v[:, 2], v[:, 3]
    custo = np.linalg.norm(cen[A] - cen[B], axis=1) * (1 + 60 * ang ** 2) + 1e-7
    viz = [[] for _ in range(n)]
    for a, b, c in zip(A.tolist(), B.tolist(), custo.tolist()):
        viz[a].append((b, c)); viz[b].append((a, c))
    # retalhos miúdos, que crescem pagando caro para atravessar vinco
    cel = {}
    for i in np.random.default_rng(semente).permutation(n).tolist():
        cel.setdefault(tuple((cen[i] / celula).astype(int)), i)
    rot, dist, fila = [-1] * n, [1e18] * n, []
    for k, i in enumerate(cel.values()):
        rot[i], dist[i] = k, 0.0; fila.append((0.0, i))
    heapq.heapify(fila)
    while fila:
        x, i = heapq.heappop(fila)
        if x > dist[i]:
            continue
        for j, c in viz[i]:
            if x + c < dist[j]:
                dist[j], rot[j] = x + c, rot[i]; heapq.heappush(fila, (x + c, j))
    rot = np.array(rot)
    # junta os vizinhos sem vinco entre eles, do mais liso para o mais fundo
    adj = {k: {} for k in range(len(cel))}
    for i in np.flatnonzero(rot[A] != rot[B]).tolist():
        a, b = int(rot[A[i]]), int(rot[B[i]])
        q = adj[a].setdefault(b, [0.0, 0.0]); adj[b][a] = q
        q[0] += L[i]; q[1] += L[i] * ang[i]
    pai, vez = list(range(len(cel))), count()
    fila = [(q[1] / q[0], next(vez), a, b, q[0]) for a in adj for b, q in adj[a].items() if a < b]; heapq.heapify(fila)
    while fila:
        m, _, a, b, l = heapq.heappop(fila)
        if m > lim:
            break
        if pai[a] != a or pai[b] != b or b not in adj[a] or adj[a][b][0] != l:
            continue
        pai[b] = a; del adj[a][b]
        for c, q in adj.pop(b).items():
            if c == a:
                continue
            w = adj[a].get(c, (0.0, 0.0)); novo = [q[0] + w[0], q[1] + w[1]]
            adj[a][c] = adj[c][a] = novo; adj[c].pop(b, None)
            heapq.heappush(fila, (novo[1] / novo[0], next(vez), min(a, c), max(a, c), novo[0]))

    def acha(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]; i = pai[i]
        return i
    return np.unique([acha(r) for r in rot.tolist()], return_inverse=True)[1]


def no_vinco(o, dono, laje):
    """Cada laje inteira para a peça que tem a maior parte dela. Devolve (peça de cada face, centro da laje de cada face)."""
    area = np.empty(len(laje)); o.data.polygons.foreach_get("area", area)
    nomes, d = np.unique(dono, return_inverse=True)
    voto = np.zeros((laje.max() + 1, len(nomes))); np.add.at(voto, (laje, d), area)
    cen, soma = centros(o), np.bincount(laje, area)
    meio = np.stack([np.bincount(laje, area * cen[:, k]) / soma for k in range(3)], 1)
    return nomes[voto.argmax(1)][laje].astype("U16"), meio[laje]


def sem_migalhas(o, dono, minimo=.10):
    """Pedaço solto de uma peça dentro de outra (menor que `minimo` dela) passa para quem o cerca."""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    dono = dono.copy()
    for _ in range(3):
        ilha, tam, quem = np.full(len(dono), -1), [], []
        for f in bm.faces:
            if ilha[f.index] >= 0:
                continue
            k = len(tam); ilha[f.index] = k; fila, n = [f], 0
            while fila:
                g = fila.pop(); n += 1
                for e in g.edges:
                    for h in e.link_faces:
                        if ilha[h.index] < 0 and dono[h.index] == dono[f.index]:
                            ilha[h.index] = k; fila.append(h)
            tam.append(n); quem.append(dono[f.index])
        maior = {}
        for n, q in zip(tam, quem):
            maior[q] = max(maior.get(q, 0), n)
        solta = {k for k, (n, q) in enumerate(zip(tam, quem)) if n < minimo * maior[q]}
        if not solta:
            break
        volta = {}
        for e in bm.edges:
            if len(e.link_faces) == 2:
                a, b = (f.index for f in e.link_faces)
                for i, j in ((a, b), (b, a)):
                    if ilha[i] in solta and dono[j] != dono[i]:
                        volta.setdefault(ilha[i], {}).setdefault(dono[j], 0); volta[ilha[i]][dono[j]] += 1
        for k, v in volta.items():
            dono[ilha == k] = max(v, key=v.get)
    bm.free()
    return dono
