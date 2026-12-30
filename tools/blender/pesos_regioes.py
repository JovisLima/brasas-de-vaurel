# Pesos por peça. O peso automático mede só a distância até o osso, e numa malha soldada (casco, cabeça, pinças e torre
# numa peça só) a pinça carregava meia cabeça e um pedaço da torre. Aqui a malha é separada nas peças que o olho vê,
# andando pela superfície a partir de sementes e pagando caro para atravessar um vinco; cada peça só obedece aos ossos
# dela. Onde duas peças que se mexem separadas estavam coladas (a pinça encostada na cabeça), a malha é descolada e o
# buraco tampado; nas outras emendas o peso é alisado para esticar sem rasgar.
import heapq
import math
import bmesh
import numpy as np
from mathutils import Quaternion, Vector, noise
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree


DENSIDADE_MIOLO = 0.5  # quanto de textura cabe em cada unidade do modelo, nas tampas pintadas (miolo, em descolar)


def _soldados(malha, perto=2.5e-5):
    """Índice do ponto (vértices no mesmo lugar contam como um) e os pontos. Por distância, não por arredondamento: dois
    vizinhos de emenda que caíam em casas diferentes viravam um furo que não existe."""
    kd = KDTree(len(malha.data.vertices))
    for v in malha.data.vertices:
        kd.insert(v.co, v.index)
    kd.balance()
    de, pts = [-1] * len(malha.data.vertices), []
    for v in malha.data.vertices:
        if de[v.index] >= 0:
            continue
        for _, i, _ in kd.find_range(v.co, perto):
            if de[i] < 0:
                de[i] = len(pts)
        pts.append(v.co.copy())
    return de, pts


def separar_regioes(malha, sementes, vinco=14.0):
    """sementes: {peça: [(x, y, z), ...]} na escala do arquivo. Devolve a peça de cada face.
    vinco: quanto custa atravessar um vale entre duas faces (0 = só a distância)."""
    de, pts = _soldados(malha)
    meio, nor, arestas = [], [], {}
    for k, p in enumerate(malha.data.polygons):
        vs = [de[i] for i in p.vertices]
        meio.append(p.center.copy())
        nor.append(p.normal.copy())
        for a, b in zip(vs, vs[1:] + vs[:1]):
            if a != b:
                arestas.setdefault((min(a, b), max(a, b)), []).append(k)
    viz = [[] for _ in meio]
    for fs in arestas.values():
        for i in range(len(fs)):
            for j in range(i + 1, len(fs)):
                a, b = fs[i], fs[j]
                d = meio[b] - meio[a]
                custo = d.length
                if d.dot(nor[a]) > 1e-6 and (-d).dot(nor[b]) > -1e-6:  # vale
                    ang = math.acos(max(-1.0, min(1.0, nor[a].dot(nor[b]))))
                    custo *= 1.0 + vinco * ang * ang
                viz[a].append((b, custo))
                viz[b].append((a, custo))
    kd = KDTree(len(meio))
    for i, c in enumerate(meio):
        kd.insert(c, i)
    kd.balance()
    dono, dist, fila = [None] * len(meio), [1e18] * len(meio), []
    for nome, lista in sementes.items():
        for s in lista:
            i = kd.find(Vector(s))[1]
            dist[i] = 0.0
            dono[i] = nome
            heapq.heappush(fila, (0.0, i))
    while fila:
        d, i = heapq.heappop(fila)
        if d > dist[i]:
            continue
        for j, c in viz[i]:
            if d + c < dist[j]:
                dist[j], dono[j] = d + c, dono[i]
                heapq.heappush(fila, (d + c, j))
    # ilha solta (lasca que não toca em nada) fica com a peça mais perto
    certos = [i for i, n in enumerate(dono) if n]
    kd2 = KDTree(len(certos))
    for i in certos:
        kd2.insert(meio[i], i)
    kd2.balance()
    return [n or dono[kd2.find(meio[i])[1]] for i, n in enumerate(dono)]


def _retalho(face, uv):
    """(s, t) de -1 a 1 -> UV dentro desta face. Com um ponto só de UV não há tangente, e o mapa de normais sai preto."""
    a, b, c = (l[uv].uv.copy() for l in face.loops[:3])
    g = (a + b + c) / 3
    return lambda s, t: g + (a - g) * 0.4 * s + (b - g) * 0.4 * t


def _area_uv(face, uv):
    a, b, c = (l[uv].uv for l in face.loops[:3])
    return abs((b - a).cross(c - a))


class _Pano:
    """A superfície de uma peça, para copiar a textura dela numa tampa: a tampa inteira é levada, sem girar, para um lugar
    vizinho e de mesma direção da peça, e cada ponto pega a UV de onde caiu. Assim o corte parece continuação do pano ou
    da pedra em volta, em vez de um remendo liso."""

    def __init__(self, faces, uv):
        self.tri = [([l.vert.co.copy() for l in f.loops[:3]], [l[uv].uv.copy() for l in f.loops[:3]]) for f in faces if _area_uv(f, uv) > 1e-9]
        v = [p for t, _ in self.tri for p in t]
        self.bvh = BVHTree.FromPolygons(v, [(i * 3, i * 3 + 1, i * 3 + 2) for i in range(len(self.tri))])
        self.leva = Vector()

    def acha_lugar(self, pontos, normal, largo, luz=None, tom=0.0):
        """tom: claridade da pintura em volta do corte, para a cópia não sair mais clara nem mais escura."""
        lado = normal.orthogonal().normalized()
        custo = 1e9
        for i in range(12):
            d = Quaternion(normal, math.tau * i / 12) @ lado
            for k in (1.1, 1.5, 2.0, 2.6):
                t, c, claro = d * largo * k, 0.0, 0.0
                for p in pontos:
                    loc, n, i_, dist = self.bvh.find_nearest(p + t)
                    c += dist / largo + 0.6 * (1.0 - n.dot(normal))
                    claro += luz(self._em(i_, loc)) if luz else 0.0
                c = c / len(pontos) + 0.05 * k + 5.0 * abs(claro / len(pontos) - tom)
                if c < custo:
                    custo, self.leva = c, t
        return custo

    def _em(self, i, p):
        """UV do ponto p no plano do triângulo i (sem sair muito dele)."""
        (a, b, c), us = self.tri[i]
        u, v, w = b - a, c - a, p - a
        uu, uvv, vv, wu, wv = u.dot(u), u.dot(v), v.dot(v), w.dot(u), w.dot(v)
        det = uu * vv - uvv * uvv
        if abs(det) < 1e-18:
            return us[0]
        s, t = (wu * vv - wv * uvv) / det, (wv * uu - wu * uvv) / det
        s, t = max(-0.5, min(1.5, s)), max(-0.5, min(1.5, t))
        return us[0] + (us[1] - us[0]) * s + (us[2] - us[0]) * t

    def uvs(self, pontos):
        """UV dos três cantos de um triângulo da tampa."""
        qs = [p + self.leva for p in pontos]
        cada = [self.bvh.find_nearest(q) for q in qs]
        r = [self._em(i, loc) for loc, _, i, _ in cada]
        loc, _, i, _ = self.bvh.find_nearest(sum(qs, Vector()) / 3)
        (a, b, c), us = self.tri[i]
        densidade = max((us[1] - us[0]).length / max((b - a).length, 1e-6), (us[2] - us[0]).length / max((c - a).length, 1e-6))
        junto = max((r[k] - r[k - 1]).length for k in range(3)) < 3.0 * densidade * max((qs[k] - qs[k - 1]).length for k in range(3))
        return r if junto else [self._em(i, q) for q in qs]  # caiu em duas ilhas da textura: fica com a do meio


def _pintura(malha):
    """(u, v) -> claridade da textura ali, de 0 a 1 (None sem textura)."""
    img = next((n.image for mat in malha.data.materials if mat and mat.use_nodes for l in mat.node_tree.links
                for n in [l.from_node] if l.to_socket.name == "Base Color" and n.type == "TEX_IMAGE" and n.image), None)
    if img is None:
        return None
    w, h = img.size
    px = np.empty(w * h * 4, np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)[:, :, :3].mean(axis=2)
    return lambda q: float(px[int(q.y * h) % h, int(q.x * w) % w])


def _face_mais_escura(faces, uv, luz):
    """A face grande de textura mais escura do modelo: é a cor de um oco (por baixo de um véu, dentro de uma boca)."""
    def claro(f):
        g = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
        return max(luz(q) for q in [g] + [g.lerp(l[uv].uv, 0.5) for l in f.loops])
    grandes = sorted(faces, key=lambda f: -_area_uv(f, uv))[:max(200, len(faces) // 6)]
    return min(grandes, key=claro)


def _entre_aneis(m, n):
    """Triângulos entre um anel de m pontos (o de fora) e um de n (o de dentro): (de fora?, i, j), em que i e j são os
    cantos de onde o triângulo sai em cada anel."""
    r, i, j = [], 0, 0
    while i < m or j < n:
        fora = j >= n or (i < m and (i + 1) / m <= (j + 1) / n)
        r.append((fora, i, j))
        i, j = i + fora, j + (not fora)
    return r


def _carne(bm, p, centro, normal, largo, fundo, grao=0.0075):
    """Tampa de carne: uma película repuxada entre os pontos p do corte, afundada e encaroçada, para o corte parecer o
    miolo da junta e não um papel dobrado. Devolve [(face, qual ponto de p fica mais perto)]."""
    beira = sum((a - b).length for a, b in zip(p, p[1:] + p[:1]))
    voltas = max(2, min(16, round(largo / grao)))
    conta = [len(p)] + [max(6, min(len(p), round(beira * 0.8 * (1 - j / voltas) / grao))) for j in range(1, voltas)]
    aneis, pontos = [], []
    for j, m in enumerate(conta):
        aneis.append(list(range(len(pontos), len(pontos) + m)))
        for t in range(m):
            x = t / m * len(p)
            q = p[int(x)].lerp(p[(int(x) + 1) % len(p)], x - int(x))
            pontos.append(q.lerp(centro, j / voltas))
    pontos.append(centro.copy())
    tri = []  # três pontos e a fração da volta em que está
    for (fora, dentro), (m, n) in zip(zip(aneis, aneis[1:]), zip(conta, conta[1:])):
        for de_fora, i, j in _entre_aneis(m, n):
            if de_fora:
                tri.append((fora[i], fora[(i + 1) % m], dentro[j % n], (i + 0.5) / m))
            else:
                tri.append((fora[i % m], dentro[(j + 1) % n], dentro[j], (j + 0.5) / n))
    tri += [(aneis[-1][i], aneis[-1][(i + 1) % conta[-1]], len(pontos) - 1, (i + 0.5) / conta[-1]) for i in range(conta[-1])]
    viz = [set() for _ in pontos]
    for a, b, c, _ in tri:
        viz[a] |= {b, c}; viz[b] |= {a, c}; viz[c] |= {a, b}
    # repuxa: cada ponto de dentro fica na média dos vizinhos, e as pontas da beira somem poucos anéis para dentro
    n0, n = len(p), len(pontos) - len(p)
    A, B = np.eye(n), np.zeros((n, 3))
    for i in range(n):
        for k in viz[n0 + i]:
            if k < n0:
                B[i] += np.array(pontos[k]) / len(viz[n0 + i])
            else:
                A[i, k - n0] -= 1 / len(viz[n0 + i])
    for i, q in enumerate(np.linalg.solve(A, B)):
        pontos[n0 + i] = Vector(q)
    vs = [bm.verts.new(q) for q in pontos]
    for i in range(n0, len(pontos)):
        q = pontos[i]
        d = min(1.0, min((q - b).length for b in p) / 0.025)
        d = d * d * (3 - 2 * d)
        nervo = 1 - abs(noise.noise(q * 34)) * 2.2 + noise.noise(q * 95) * 0.35
        vs[i].co = q + normal * d * (nervo * 0.007 - fundo)
    return [(bm.faces.new((vs[a], vs[b], vs[c])), int(f * len(p)) % len(p)) for a, b, c, f in tri]


def descolar(malha, dono, soltar, folga=3e-4, escura=None, miolo=None):
    """Descola as peças em que soltar(a, b, meio da aresta) diz que sim e tampa os buracos dos dois lados. Onde o corte
    acaba no meio da malha (dali em diante as peças seguem presas), cada lábio é tampado até a mesma reta entre as pontas
    do corte, e o vão não abre quando um deles se mexe. escura(centro, peças) -> True: esta tampa é um oco, bem escura.
    miolo(centro, peças) -> (u0, v0, u1, v1) ou None: a tampa usa este pedaço da textura, pintado para isso, e não uma cópia
    da casca. Devolve a peça de cada face."""
    de, pts = _soldados(malha)
    faces = [[de[i] for i in p.vertices] for p in malha.data.polygons]
    meio = [p.center.copy() for p in malha.data.polygons]
    por_aresta = {}
    for k, vs in enumerate(faces):
        for a, b in zip(vs, vs[1:] + vs[:1]):
            if a != b:
                por_aresta.setdefault((min(a, b), max(a, b)), []).append(k)
    corte = {e for e, fs in por_aresta.items() if any(
        dono[a] != dono[b] and (soltar(dono[a], dono[b], (pts[e[0]] + pts[e[1]]) / 2) or soltar(dono[b], dono[a], (pts[e[0]] + pts[e[1]]) / 2)) for a in fs for b in fs)}
    if not corte:
        return dono
    # leque: as faces em volta de um ponto que seguem ligadas entre si sem atravessar o corte
    em = {i: [] for e in corte for i in e}
    for k, vs in enumerate(faces):
        for i in set(vs):
            if i in em:
                em[i].append(k)
    leque, onde = {}, {}
    for i, fs in em.items():
        chefe = {k: k for k in fs}

        def raiz(k):
            while chefe[k] != k:
                k = chefe[k]
            return k
        for k in fs:
            for j in set(faces[k]) - {i}:
                e = (min(i, j), max(i, j))
                if e not in corte:
                    for o in por_aresta[e]:
                        chefe[raiz(o)] = raiz(k)
        grupos = {}
        for k in fs:
            leque[(i, k)] = raiz(k)
            grupos.setdefault(raiz(k), []).append(k)
        for g, ks in grupos.items():
            onde[(i, g)] = pts[i].copy()
            d = sum((meio[k] for k in ks), Vector()) / len(ks) - pts[i]
            if len(grupos) > 1 and d.length > 1e-9:  # recua um fio: no mesmo lugar, os pesos seriam somados de novo
                onde[(i, g)] += d.normalized() * folga
    # contorno de cada lado do corte, no sentido contrário ao das faces dele
    prox, chega = {}, set()
    for a, b in corte:
        for k in por_aresta[(a, b)]:
            vs = faces[k]
            for p, q in zip(vs, vs[1:] + vs[:1]):
                if {p, q} == {a, b}:
                    prox.setdefault((q, leque[(q, k)]), []).append(((p, leque[(p, k)]), k))
                    chega.add((p, leque[(p, k)]))
    bocas = []
    while prox:
        i = ini = next((n for n in prox if n not in chega), next(iter(prox)))
        laco = []
        while i in prox:
            j, k = prox[i].pop()
            if not prox[i]:
                del prox[i]
            laco.append((i, k))
            i = j
            if i == ini:
                break
        if i != ini:
            laco.append((i, laco[-1][1]))
        n = len(laco)
        pontas = [t for t in range(n) if n > 3 and laco[t - 1][0][0] == laco[(t + 1) % n][0][0]]
        if len(pontas) < 2:
            bocas.append(laco)
            continue
        for a, b in zip(pontas, pontas[1:] + [pontas[0] + n]):
            bocas.append([laco[t % n] for t in range(a, b + 1)])
        bocas.append([laco[t] for t in pontas])
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    camada = bm.faces.layers.int.new("_peca")
    qual = bm.faces.layers.int.new("_face")
    sold = bm.verts.layers.int.new("_ponto")
    bm.faces.index_update()
    bm.verts.index_update()
    nomes = sorted(set(dono))
    for f in bm.faces:
        f[camada], f[qual] = nomes.index(dono[f.index]), f.index
    for v in bm.verts:
        v[sold] = de[v.index]
    bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if tuple(sorted((e.verts[0][sold], e.verts[1][sold]))) in corte])
    for v in bm.verts:
        if v[sold] in em and v.link_faces:
            v.co = onde[(v[sold], leque[(v[sold], v.link_faces[0][qual])])]
    uv = bm.loops.layers.uv.active
    velhas = list(bm.faces)
    luz = _pintura(malha) if uv else None
    oco = _face_mais_escura(velhas, uv, luz) if luz and escura else None
    tampas, panos = 0, {}
    for boca in bocas:
        if len(boca) < 3:
            continue
        p = [onde[no] for no, _ in boca]
        centro = sum(p, Vector()) / len(p)
        largo = max((q - centro).length for q in p) or 1.0
        ex = (p[0] - centro).normalized()
        ey = sum(((q - centro).cross(o - centro) for q, o in zip(p, p[1:] + p[:1])), Vector()).normalized().cross(ex)
        molde = next(f for f in velhas if f[qual] == boca[0][1])
        if uv:  # a cor da tampa vem da maior face das peças dali: as do contorno são tiras sem área na textura
            quais = {nomes.index(dono[k]) for _, k in boca}
            perto = [f for f in velhas if f[camada] in quais and (f.calc_center_median() - centro).length < largo * 1.3]
            pinta = _retalho(oco if oco and escura(centro, {nomes[q] for q in quais}) else max(perto or [molde], key=lambda f: _area_uv(f, uv)), uv)
        normal = ex.cross(ey)
        pano = None
        faixa = miolo(centro, {dono[k] for _, k in boca}) if uv and miolo else None
        if faixa:  # a faixa vai e volta na altura (espelhada, sem emenda), com a tampa cortada em cada dobra
            u0, v0, u1, v1 = faixa
            novas = _carne(bm, p, centro, normal, largo, largo * 0.16)
            for f, t in novas:
                f[camada], f.material_index, f.smooth = nomes.index(dono[boca[t][1]]), molde.material_index, True
            tira = (v1 - v0) / DENSIDADE_MIOLO
            geo = {x for f, _ in novas for x in (f, *f.edges, *f.verts)}
            for d in range(math.floor(-largo * 1.5 / tira), math.ceil(largo * 1.5 / tira) + 1):
                geo |= set(bmesh.ops.bisect_plane(bm, geom=[x for x in geo if x.is_valid], plane_co=centro + ey * d * tira, plane_no=ey)["geom"])
            de_u = u0 + (u1 - u0 - 2 * largo * DENSIDADE_MIOLO) * ((centro.x * 7.3 + centro.y * 3.1 + centro.z * 5.7) % 1.0) + largo * DENSIDADE_MIOLO
            for f in {x for x in geo if x.is_valid and isinstance(x, bmesh.types.BMFace)}:
                dobra = math.floor((f.calc_center_median() - centro).dot(ey) / tira)
                for l in f.loops:
                    d = l.vert.co - centro
                    v = min(1.0, max(0.0, d.dot(ey) / tira - dobra))
                    l[uv].uv = Vector((de_u + d.dot(ex) * DENSIDADE_MIOLO, v0 + (v1 - v0) * (1 - v if dobra % 2 else v)))
                tampas += 1
            continue
        if uv and largo > 0.006 and not (oco and escura(centro, {nomes[q] for q in quais})):
            peca = nomes.index(dono[boca[0][1]])
            if peca not in panos:
                panos[peca] = _Pano([f for f in velhas if f[camada] == peca], uv)
            pano = panos[peca]
            volta = [f for f in velhas if f[camada] == peca and (f.calc_center_median() - centro).length < largo * 1.5]
            tons = [luz(sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)) for f in volta] if luz else []
            pano.acha_lugar([centro] + [centro.lerp(q, 0.7) for q in p[::max(1, len(p) // 10)]], normal, largo, luz if tons else None, float(np.median(tons)) if tons else 0.0)
        # anéis da beira para o meio, repuxados como uma película: a tampa grande fica lisa e aceita a textura copiada
        voltas = max(1, min(9, round(largo / 0.012))) if pano else 1
        aneis = [[bm.verts.new(q.lerp(centro, j / voltas)) for q in p] for j in range(voltas)]
        c = bm.verts.new(centro)
        for _ in range(12 if voltas > 1 else 0):
            novo = [[(aneis[j - 1][t].co + (aneis[j + 1][t].co if j + 1 < voltas else c.co) + aneis[j][t - 1].co + aneis[j][(t + 1) % len(p)].co) / 4
                     for t in range(len(p))] for j in range(1, voltas)]
            for j, linha in enumerate(novo):
                for v, q in zip(aneis[j + 1], linha):
                    v.co = q
            c.co = sum((v.co for v in aneis[-1]), Vector()) / len(p)
        for j in range(voltas):
            for t, a in enumerate(aneis[j]):
                b = aneis[j][(t + 1) % len(p)]
                cantos = [(a, b, c)] if j + 1 == voltas else [(a, b, aneis[j + 1][(t + 1) % len(p)]), (a, aneis[j + 1][(t + 1) % len(p)], aneis[j + 1][t])]
                for vs in cantos:
                    f = bm.faces.new(vs)
                    f[camada] = nomes.index(dono[boca[t][1]])
                    f.material_index, f.smooth = molde.material_index, True if pano else molde.smooth
                    if pano:
                        for l, q in zip(f.loops, pano.uvs([v.co for v in vs])):
                            l[uv].uv = q
                    elif uv:
                        for l in f.loops:
                            d = (l.vert.co - centro) / largo
                            l[uv].uv = pinta(d.dot(ex), d.dot(ey))
                    tampas += 1
    bm.normal_update()
    r = [nomes[f[camada]] for f in bm.faces]
    for camadas, nome in ((bm.faces.layers.int, "_peca"), (bm.faces.layers.int, "_face"), (bm.verts.layers.int, "_ponto")):
        camadas.remove(camadas[nome])
    bm.to_mesh(malha.data)
    bm.free()
    malha.data.update()
    print("DESCOLADO arestas %d, bocas %d, faces de tampa %d" % (len(corte), len(bocas), tampas))
    return r


def pesar_por_peca(malha, sementes, ossos, vinco=14.0, alisa=2, soltar=None, escura=None, acerta=None, miolo=None):
    """ossos: {peça: regra}. A regra é uma lista de ossos permitidos (o peso automático, só com eles) ou uma função
    (ponto) -> {osso: peso}. alisa: voltas de alisamento, só perto das emendas entre peças.
    acerta(malha, dono) -> dono: conserta a separação antes de descolar e pesar."""
    dono = separar_regioes(malha, sementes, vinco)
    if acerta:
        dono = acerta(malha, dono)
    if soltar:
        dono = descolar(malha, dono, soltar, escura=escura, miolo=miolo)
    de, pts = _soldados(malha)
    votos = [{} for _ in pts]
    for p, nome in zip(malha.data.polygons, dono):
        for i in p.vertices:
            votos[de[i]][nome] = votos[de[i]].get(nome, 0) + 1
    peca = [max(sorted(v), key=lambda n: v[n]) if v else None for v in votos]
    auto = _peso_automatico(malha, de, len(pts))
    peso = []
    for i, p in enumerate(pts):
        regra = ossos[peca[i]] if peca[i] else next(iter(ossos.values()))
        if callable(regra):
            w = regra(p)
        else:
            w = {o: k for o, k in auto[i].items() if o in regra}
            if sum(w.values()) < 0.05:
                w = {regra[0]: 1.0}
        t = sum(w.values())
        peso.append({o: k / t for o, k in w.items()})
    viz = [set() for _ in pts]
    for e in malha.data.edges:
        a, b = de[e.vertices[0]], de[e.vertices[1]]
        if a != b:
            viz[a].add(b)
            viz[b].add(a)
    _alisar_emendas(peso, viz, peca, alisa)
    _gravar_pesos(malha, de, peso)
    return peca


def _alisar_emendas(peso, viz, peca, voltas):
    """Mistura os pesos só em volta de onde uma peça encosta na outra."""
    perto = {i for i in range(len(peso)) if any(peca[j] != peca[i] for j in viz[i])}
    for _ in range(max(0, voltas - 1)):
        perto |= {j for i in perto for j in viz[i]}
    for _ in range(voltas):
        novo = {}
        for i in perto:
            m = {o: 0.5 * k for o, k in peso[i].items()}
            for j in viz[i]:
                for o, k in peso[j].items():
                    m[o] = m.get(o, 0.0) + 0.5 * k / len(viz[i])
            novo[i] = m
        for i, m in novo.items():
            peso[i] = m


def _peso_automatico(malha, de, n):
    """O peso que o esqueleto deu a cada ponto soldado: [{osso: peso}]."""
    nomes = {g.index: g.name for g in malha.vertex_groups}
    auto = [{} for _ in range(n)]
    for v in malha.data.vertices:
        for g in v.groups:
            auto[de[v.index]][nomes[g.group]] = max(auto[de[v.index]].get(nomes[g.group], 0.0), g.weight)
    return auto


def _gravar_pesos(malha, de, peso):
    for g in malha.vertex_groups:
        g.remove(range(len(malha.data.vertices)))
    grupos = {g.name: g for g in malha.vertex_groups}
    for v in malha.data.vertices:
        w = sorted(peso[de[v.index]].items(), key=lambda x: -x[1])[:4]
        t = sum(k for _, k in w)
        for o, k in w:
            if o not in grupos:
                grupos[o] = malha.vertex_groups.new(name=o)
            grupos[o].add([v.index], k / t, 'REPLACE')


def soltar_membros(malha, peca, ossos, ate, macio, alisa=9):
    """Bicho de pele mole com o braço nascido colado no corpo: abaixo da altura `ate` corta a emenda e fecha os dois lados.
    peca: (centro da face) -> nome da peça. ossos: {peça: osso -> é dela?}. Os ossos de fora somem do peso aos poucos, de
    `macio` (alto) até `ate`; alisa: voltas de alisamento em volta da axila, onde braço e corpo seguem ligados."""
    dono = descolar(malha, [peca(f.center) for f in malha.data.polygons], lambda a, b, p: a != b and p.z < ate)
    de, pts = _soldados(malha)
    votos = [{} for _ in pts]
    viz = [set() for _ in pts]
    for f, nome in zip(malha.data.polygons, dono):
        vs = [de[i] for i in f.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            votos[a][nome] = votos[a].get(nome, 0) + 1
            if a != b:
                viz[a].add(b)
                viz[b].add(a)
    peso, dono = [], [max(sorted(v), key=lambda n: v[n]) if v else next(iter(ossos)) for v in votos]
    for p, auto, nome in zip(pts, _peso_automatico(malha, de, len(pts)), dono):
        k = max(0.0, min(1.0, (p.z - ate) / (macio - ate)))
        w = {o: x * (1.0 if ossos[nome](o) else k * k * (3 - 2 * k)) for o, x in auto.items()}
        t = sum(w.values())
        peso.append({o: x / t for o, x in w.items() if x > 0.0} if t > 0.02 else {})
    vazios = [i for i, w in enumerate(peso) if not w]
    while vazios:  # ponto de tampa, ou que só tinha osso de fora: fica com a média dos vizinhos já resolvidos
        novo = {}
        for i in vazios:
            bons = [peso[j] for j in viz[i] if peso[j]]
            if bons:
                m = {}
                for w in bons:
                    for o, x in w.items():
                        m[o] = m.get(o, 0.0) + x / len(bons)
                novo[i] = m
        if not novo:  # lasca solta: o ponto resolvido mais perto, da mesma peça
            certos = {n: [i for i, w in enumerate(peso) if w and dono[i] == n] for n in ossos}
            for i in vazios:
                novo[i] = peso[min(certos[dono[i]], key=lambda j: (pts[j] - pts[i]).length_squared)]
        for i, w in novo.items():
            peso[i] = w
        vazios = [i for i in vazios if i not in novo]
    _alisar_emendas(peso, viz, dono, alisa)
    _gravar_pesos(malha, de, peso)


def encher_vao(malha, centro, raios, osso, cor_em, voltas=(14, 8)):
    """Miolo escuro por dentro do corpo: a malha gerada é oca, e quando a peça que tampava o vão sai do lugar dava para ver
    através do bicho. cor_em: ponto da malha de onde sai a cor (uma só)."""
    c, r = Vector(centro), Vector(raios)
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    uv = bm.loops.layers.uv.active
    alvo = Vector(cor_em)
    perto = min((f for f in bm.faces if _area_uv(f, uv) > 1e-6), key=lambda f: (f.calc_center_median() - alvo).length_squared)
    pinta, mat = _retalho(perto, uv), perto.material_index
    grupo = malha.vertex_groups.get(osso) or malha.vertex_groups.new(name=osso)
    pesos = bm.verts.layers.deform.verify()
    n, m = voltas

    def ponto(i, j):
        a, b = math.tau * i / n, math.pi * j / m
        return c + Vector((r.x * math.sin(b) * math.cos(a), r.y * math.sin(b) * math.sin(a), r.z * math.cos(b)))

    def vert(p):
        v = bm.verts.new(p)
        v[pesos][grupo.index] = 1.0
        return v
    aneis = [[vert(ponto(i, j)) for i in range(n)] for j in range(1, m)]
    aneis = [[vert(ponto(0, 0))] * n] + aneis + [[vert(ponto(0, m))] * n]
    for i in range(n):
        k = (i + 1) % n
        for j in range(m):
            a, b = aneis[j], aneis[j + 1]
            for cantos in (((a, i, j, i), (b, i, j + 1, i), (b, k, j + 1, i + 1)), ((a, i, j, i), (b, k, j + 1, i + 1), (a, k, j, i + 1))):
                vs = [anel[q] for anel, q, _, _ in cantos]
                if len(set(vs)) < 3:
                    continue
                f = bm.faces.new(vs)
                f.smooth, f.material_index = True, mat
                for l, (_, _, dj, di) in zip(f.loops, cantos):
                    l[uv].uv = pinta(2.0 * di / n - 1.0, 2.0 * dj / m - 1.0)
    bm.normal_update()
    bm.to_mesh(malha.data)
    bm.free()
    malha.data.update()


def tirar_vao(malha, centro, raios):
    """Tira o miolo de uma montagem anterior, antes de separar as peças."""
    c, r = Vector(centro), Vector(raios)
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    velhas = [f for f in bm.faces if all(abs(((v.co.x - c.x) / r.x) ** 2 + ((v.co.y - c.y) / r.y) ** 2 + ((v.co.z - c.z) / r.z) ** 2 - 1.0) < 2e-3 for v in f.verts)]
    if velhas:
        bmesh.ops.delete(bm, geom=velhas, context='FACES')
        bm.to_mesh(malha.data)
        malha.data.update()
    bm.free()


def fechar_furos(malha, ate=10):
    """Tampa os furinhos que vieram do gerador (um quadradinho faltando aqui e ali): por eles se via o preto de dentro do
    corpo. A cor continua a das faces vizinhas; onde elas vêm de partes diferentes da textura, a da maior delas."""
    de, pts = _soldados(malha)
    usos = {}
    for p in malha.data.polygons:
        vs = [de[i] for i in p.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            if a != b:
                usos.setdefault((min(a, b), max(a, b)), []).append((a, b, p.index))
    prox = {}
    for us in usos.values():
        if len(us) == 1:
            a, b, f = us[0]
            prox.setdefault(b, []).append((a, f))  # o contorno do furo corre ao contrário das faces em volta
    furos = []
    while prox:
        ini = i = next(iter(prox))
        laco = []
        while i in prox:
            j, f = prox[i].pop()
            if not prox[i]:
                del prox[i]
            laco.append((i, f))
            i = j
            if i == ini:
                break
        if i == ini and 3 <= len(laco) <= ate:
            furos.append(laco)
    if not furos:
        return
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    bm.faces.ensure_lookup_table()
    uv = bm.loops.layers.uv.active
    velhas = {f: bm.faces[f] for laco in furos for _, f in laco}
    feitas = 0
    for laco in furos:
        vs = [bm.verts.new(pts[i]) for i, _ in laco]
        centro = sum((v.co for v in vs), Vector()) / len(vs)
        # a cor de cada canto é a da face que termina ali
        cor = []
        for i, f in laco:
            cor.append(min((l for l in velhas[f].loops), key=lambda l: (l.vert.co - pts[i]).length)[uv].uv.copy())
        meio = sum(cor, Vector((0, 0))) / len(cor)
        emenda = max((c - meio).length for c in cor) > 0.02  # os vizinhos vêm de ilhas diferentes da textura
        maior = max((velhas[f] for _, f in laco), key=lambda f: _area_uv(f, uv))
        pinta = _retalho(maior, uv) if emenda else None
        largo = max((v.co - centro).length for v in vs) or 1.0
        ex = (vs[0].co - centro).normalized()
        ey = maior.normal.cross(ex)
        c = bm.verts.new(centro)
        for t, a in enumerate(vs):
            b = vs[(t + 1) % len(vs)]
            f = bm.faces.new((a, b, c))
            f.material_index, f.smooth = maior.material_index, True
            for l in f.loops:
                k = t if l.vert is a else (t + 1) % len(vs)
                d = (l.vert.co - centro) / largo
                l[uv].uv = pinta(d.dot(ex), d.dot(ey)) if pinta else (meio if l.vert is c else cor[k])
            feitas += 1
    bm.normal_update()
    bm.to_mesh(malha.data)
    bm.free()
    malha.data.update()
    print("FUROS fechados %d (%d faces)" % (len(furos), feitas))


# ---------------------------------------------------------------- corpos que saem prontos da oficina (chefes/corpo_*.py)

def pontos_da_malha(m):
    co = np.empty(len(m.data.vertices) * 3, np.float32)
    m.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(float)


def marca_das_pecas(m, quantas):
    """(número da peça, valor) de cada ponto, da segunda UV."""
    n = len(m.data.loops)
    uv, de = np.empty(n * 2, np.float32), np.empty(n, np.int32)
    m.data.uv_layers[1].data.foreach_get("uv", uv)
    m.data.loops.foreach_get("vertex_index", de)
    uv = uv.reshape(-1, 2)
    peca, valor = np.zeros(len(m.data.vertices), int), np.zeros(len(m.data.vertices))
    peca[de], valor[de] = np.clip((uv[:, 0] * 64).astype(int), 0, quantas - 1), np.clip(uv[:, 1], 0, 1)
    return peca, valor


def por_pesos(m, ossos, W):
    """Grava os pesos W (pontos x ossos), no máximo quatro ossos por ponto."""
    corte = np.sort(W, 1)[:, -4][:, None]
    W = np.where(W >= np.maximum(corte, 1e-3), W, 0)
    W /= W.sum(1, keepdims=True)
    m.vertex_groups.clear()
    for i, o in enumerate(ossos):
        vg = m.vertex_groups.new(name=o)
        for j in np.nonzero(W[:, i])[0]:
            vg.add([int(j)], float(W[j, i]), 'REPLACE')
    return {o: int((W.argmax(1) == i).sum()) for i, o in enumerate(ossos)}
