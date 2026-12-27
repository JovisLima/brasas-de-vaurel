# Pesos por peça. O peso automático mede só a distância até o osso, e numa malha soldada (casco, cabeça, pinças e torre
# numa peça só) a pinça carregava meia cabeça e um pedaço da torre. Aqui a malha é separada nas peças que o olho vê,
# andando pela superfície a partir de sementes e pagando caro para atravessar um vinco; cada peça só obedece aos ossos
# dela. Onde duas peças que se mexem separadas estavam coladas (a pinça encostada na cabeça), a malha é descolada e o
# buraco tampado; nas outras emendas o peso é alisado para esticar sem rasgar.
import heapq
import math
import bmesh
from mathutils import Vector
from mathutils.kdtree import KDTree


def _soldados(malha):
    """Índice do ponto (vértices no mesmo lugar contam como um) e os pontos."""
    ids, pts, de = {}, [], []
    for v in malha.data.vertices:
        c = (round(v.co.x, 5), round(v.co.y, 5), round(v.co.z, 5))
        if c not in ids:
            ids[c] = len(pts)
            pts.append(v.co.copy())
        de.append(ids[c])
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


def descolar(malha, dono, soltar, folga=3e-4):
    """Descola as peças em que soltar(a, b, meio da aresta) diz que sim e tampa os buracos. Devolve a peça de cada face."""
    de, pts = _soldados(malha)
    por_aresta = {}
    for k, p in enumerate(malha.data.polygons):
        vs = [de[i] for i in p.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            if a != b:
                por_aresta.setdefault((min(a, b), max(a, b)), []).append(k)
    corte = {e for e, fs in por_aresta.items() if any(
        dono[a] != dono[b] and (soltar(dono[a], dono[b], (pts[e[0]] + pts[e[1]]) / 2) or soltar(dono[b], dono[a], (pts[e[0]] + pts[e[1]]) / 2)) for a in fs for b in fs)}
    if not corte:
        return dono
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    camada = bm.faces.layers.int.new("_peca")
    sold = bm.verts.layers.int.new("_ponto")
    bm.faces.index_update()
    bm.verts.index_update()
    nomes = sorted(set(dono))
    for f in bm.faces:
        f[camada] = nomes.index(dono[f.index])
    for v in bm.verts:
        v[sold] = de[v.index]

    def par(e):
        a, b = e.verts[0][sold], e.verts[1][sold]
        return (min(a, b), max(a, b))
    bmesh.ops.split_edges(bm, edges=[e for e in bm.edges if par(e) in corte and len({f[camada] for f in e.link_faces}) > 1])
    nas_bordas = {i for e in corte for i in e}
    uv = bm.loops.layers.uv.active
    # contorno do buraco de cada peça, no sentido contrário ao das faces dela
    lados = {}
    for e in bm.edges:
        if par(e) in corte:
            for l in e.link_loops:
                lados.setdefault(l.face[camada], []).append((l.link_loop_next.vert[sold], l.vert[sold], l))
    # cada lado do corte recua um fio para dentro da própria peça: no mesmo lugar, os pesos seriam somados de novo
    novo = {}
    for v in bm.verts:
        if v[sold] in nas_bordas and v.link_faces:
            pecas = {f[camada] for f in v.link_faces}
            if len(pecas) == 1:
                k = (v[sold], next(iter(pecas)))
                novo.setdefault(k, []).append(v)
    for (i, pc), vs in novo.items():
        fs = {f for v in vs for f in v.link_faces}
        alvo = sum((f.calc_center_median() for f in fs), Vector()) / len(fs)
        d = alvo - pts[i]
        if d.length > 1e-9:
            for v in vs:
                v.co = pts[i] + d.normalized() * folga
    tampas = 0
    for pc, arcos in lados.items():
        prox = {}
        for a, b, l in arcos:
            prox.setdefault(a, []).append((b, l))
        while prox:
            ini = next(iter(prox))
            cam, laco, i = [ini], [], ini
            while i in prox:
                b, l = prox[i].pop()
                if not prox[i]:
                    del prox[i]
                laco.append(l)
                i = b
                if i == ini:
                    break
                cam.append(i)
            if len(cam) < 3:
                continue
            p = []
            for i in cam:
                vs = novo.get((i, pc))
                p.append(vs[0].co.copy() if vs else pts[i].copy())
            centro = sum(p, Vector()) / len(p)
            onde = laco[len(laco) // 2][uv].uv.copy() if uv else None
            vs = [bm.verts.new(c) for c in p]
            c = bm.verts.new(centro)
            for v, i in zip(vs, cam):
                v[sold] = i
            c[sold] = -1
            for a, b in zip(vs, vs[1:] + vs[:1]):
                f = bm.faces.new((a, b, c))
                f[camada] = pc
                f.material_index = laco[0].face.material_index
                f.smooth = laco[0].face.smooth
                if uv:
                    for l in f.loops:
                        l[uv].uv = onde
                tampas += 1
    bm.normal_update()
    bm.faces.index_update()
    r = [nomes[f[camada]] for f in bm.faces]
    bm.faces.layers.int.remove(camada)
    bm.verts.layers.int.remove(bm.verts.layers.int["_ponto"])
    bm.to_mesh(malha.data)
    bm.free()
    malha.data.update()
    print("DESCOLADO arestas %d, faces de tampa %d" % (len(corte), tampas))
    return r


def pesar_por_peca(malha, sementes, ossos, vinco=14.0, alisa=2, soltar=None):
    """ossos: {peça: regra}. A regra é uma lista de ossos permitidos (o peso automático, só com eles) ou uma função
    (ponto) -> {osso: peso}. alisa: voltas de alisamento, só perto das emendas entre peças."""
    dono = separar_regioes(malha, sementes, vinco)
    if soltar:
        dono = descolar(malha, dono, soltar)
    de, pts = _soldados(malha)
    votos = [{} for _ in pts]
    for p, nome in zip(malha.data.polygons, dono):
        for i in p.vertices:
            votos[de[i]][nome] = votos[de[i]].get(nome, 0) + 1
    peca = [max(sorted(v), key=lambda n: v[n]) if v else None for v in votos]
    nomes = {g.index: g.name for g in malha.vertex_groups}
    auto = [{} for _ in pts]
    for v in malha.data.vertices:
        for g in v.groups:
            auto[de[v.index]][nomes[g.group]] = max(auto[de[v.index]].get(nomes[g.group], 0.0), g.weight)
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
    perto = {i for i in range(len(pts)) if any(peca[j] != peca[i] for j in viz[i])}
    for _ in range(max(0, alisa - 1)):
        perto |= {j for i in perto for j in viz[i]}
    for _ in range(alisa):
        novo = {}
        for i in perto:
            m = {o: 0.5 * k for o, k in peso[i].items()}
            for j in viz[i]:
                for o, k in peso[j].items():
                    m[o] = m.get(o, 0.0) + 0.5 * k / len(viz[i])
            novo[i] = m
        for i, m in novo.items():
            peso[i] = m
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
    return peca
