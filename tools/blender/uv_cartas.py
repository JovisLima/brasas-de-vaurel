"""UV de malha orgânica reduzida (folhas, garras, rachaduras) que aproveita a textura: poucas cartas grandes no lugar de milhares
de pedacinhos. O smart_project do Blender cobria de 4 a 15% da textura dos mascotes; aqui são de 32 a 44%, então a pintura fica
de duas a três vezes mais nítida no mesmo arquivo.

    from uv_cartas import abrir_uv, encher      (dentro do Blender ou com o módulo bpy; precisa de numpy)
"""
import heapq, math
import bpy, bmesh
import numpy as np


def _cartas(nor, are, cen, viz, cone, voltas=3):
    """Uma carta por face: cada carta cresce de uma semente enquanto a face fica a menos de `cone` graus do normal médio dela."""
    F = len(nor)
    lim = math.cos(math.radians(cone))
    tam = math.sqrt(are.sum())

    def crescer(sementes, dono, soma):
        fila = [(0.0, f, i) for i, f in sementes]
        heapq.heapify(fila)
        while fila:
            custo, f, i = heapq.heappop(fila)
            if dono[f] >= 0:
                continue
            t = math.sqrt(soma[i] @ soma[i])
            n = soma[i] / t if t > 0 else nor[f]
            if n @ nor[f] < lim:
                continue
            dono[f] = i
            soma[i] = soma[i] + nor[f] * (are[f] + 1e-12)
            for g in viz[f]:
                if dono[g] < 0 and n @ nor[g] >= lim:
                    heapq.heappush(fila, (custo + (1.0 - n @ nor[g]) + np.linalg.norm(cen[g] - cen[f]) / tam * 2.0, g, i))

    def sobras(dono, soma):
        for f in np.argsort(-are):
            if dono[f] < 0:
                soma.append(np.zeros(3))
                crescer([(len(soma) - 1, f)], dono, soma)

    dono, soma = np.full(F, -1), []
    sobras(dono, soma)
    for _ in range(voltas):
        # a semente vai para o meio da carta e todas crescem juntas: as divisas ficam mais curtas
        k = len(soma)
        meio, area, normal = np.zeros((k, 3)), np.zeros(k), np.zeros((k, 3))
        np.add.at(meio, dono, cen * are[:, None])
        np.add.at(area, dono, are)
        np.add.at(normal, dono, nor * are[:, None])
        meio /= area[:, None] + 1e-20
        normal /= np.linalg.norm(normal, axis=1)[:, None] + 1e-20
        longe = np.linalg.norm(cen - meio[dono], axis=1) / tam * 2.0 + 1 - (nor * normal[dono]).sum(1)
        o = np.lexsort((longe, dono))
        d = dono[o]
        sementes = o[np.r_[True, d[1:] != d[:-1]]]
        dono, soma = np.full(F, -1), [np.zeros(3) for _ in sementes]
        crescer(list(enumerate(sementes)), dono, soma)
        sobras(dono, soma)
    return dono


def _juntar(dono, nor, are, viz, divisa, cone):
    """A carta menor entra na vizinha de divisa mais comprida, se as duas juntas ainda couberem em `cone` graus."""
    lim = math.cos(math.radians(cone))
    faces = {}
    for f, c in enumerate(dono.tolist()):
        faces.setdefault(c, []).append(f)
    soma = {c: (nor[fs] * are[fs][:, None]).sum(0) for c, fs in faces.items()}
    fila = [(len(fs), c) for c, fs in faces.items()]
    heapq.heapify(fila)
    while fila:
        n, c = heapq.heappop(fila)
        if len(faces.get(c, ())) != n:
            continue
        borda = {}
        for f in faces[c]:
            for g, l in zip(viz[f], divisa[f]):
                if dono[g] != c:
                    borda[int(dono[g])] = borda.get(int(dono[g]), 0.0) + l
        for d, _ in sorted(borda.items(), key=lambda x: -x[1]):
            s = soma[c] + soma[d]
            m = s / (np.linalg.norm(s) + 1e-20)
            if (nor[faces[c]] @ m).min() >= lim and (nor[faces[d]] @ m).min() >= lim:
                faces[d] += faces.pop(c)
                soma[d] = s
                dono[faces[d]] = d
                heapq.heappush(fila, (len(faces[d]), d))
                break
    return dono


def _areas(uv):
    a, b, c = uv[:, 0], uv[:, 1], uv[:, 2]
    return ((b[:, 0] - a[:, 0]) * (c[:, 1] - a[:, 1]) - (c[:, 0] - a[:, 0]) * (b[:, 1] - a[:, 1])) / 2


def _dobradas(uv, dono, lado=2048):
    """Carta que passa por cima dela mesma: quanto da área dela (0 a 1) tem duas faces no mesmo ponto da textura."""
    conta = np.zeros((lado, lado), np.uint8)
    pontos = []
    for t in uv * lado:
        x0, y0 = np.floor(t.min(0)).astype(int)
        x1, y1 = np.ceil(t.max(0)).astype(int)
        gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
        a, b, c = t
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9 or gx.size == 0:
            pontos.append(None)
            continue
        u = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d
        v = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d
        m = (u > 0.02) & (v > 0.02) & (u + v < 0.98)
        q = ((gy[m] - 0.5).astype(int).clip(0, lado - 1), (gx[m] - 0.5).astype(int).clip(0, lado - 1))
        conta[q] += 1
        pontos.append(q)
    soma, dupla = {}, {}
    for q, c in zip(pontos, dono.tolist()):
        if q is not None:
            soma[c] = soma.get(c, 0) + len(q[0])
            dupla[c] = dupla.get(c, 0) + int((conta[q] > 1).sum())
    return {c: dupla[c] / max(1, soma[c]) for c in soma}


def abrir_uv(ob, lado=2048, vao=4.0, cone=75.0, cone_junta=86.0, fala=print):
    """Refaz a UV do objeto (já ativo e selecionado). `vao`: pontos da textura entre duas cartas. Devolve quanto dela é usado."""
    me = ob.data
    if not me.uv_layers:
        me.uv_layers.new(name="UVMap")
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.faces.ensure_lookup_table()
    bm.normal_update()
    nor = np.array([f.normal for f in bm.faces])
    are = np.array([f.calc_area() for f in bm.faces])
    cen = np.array([f.calc_center_median() for f in bm.faces])
    viz, divisa = [[] for _ in nor], [[] for _ in nor]
    for e in bm.edges:
        if len(e.link_faces) == 2:
            a, b = (f.index for f in e.link_faces)
            viz[a].append(b); viz[b].append(a)
            divisa[a].append(e.calc_length()); divisa[b].append(divisa[a][-1])
    dono = _juntar(_cartas(nor, are, cen, viz, cone), nor, are, viz, divisa, cone_junta)
    for vez in range(8):
        for e in bm.edges:
            e.seam = bool(len(e.link_faces) != 2 or dono[e.link_faces[0].index] != dono[e.link_faces[1].index])
        bm.to_mesh(me)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.unwrap(method="ANGLE_BASED", fill_holes=True, margin=0.001)
        bpy.ops.object.mode_set(mode="OBJECT")
        uv = np.empty(len(me.loops) * 2)
        me.uv_layers.active.data.foreach_get("uv", uv)
        uv = uv.reshape(-1, 3, 2)
        s, dobra = _areas(uv), _dobradas(uv, dono)
        # carta virada do avesso em algum canto, muito esticada ou por cima dela mesma: divide só ela
        ruins = []
        for c in np.unique(dono):
            fs = np.where(dono == c)[0]
            if len(fs) < 4:
                continue
            peso = are[fs] / are[fs].sum()
            razao = np.abs(s[fs]) / (are[fs] + 1e-20)
            media = (razao * peso).sum()
            avesso = peso[s[fs] * np.sign(s[fs].sum()) <= 0].sum()
            if avesso > 0.002 or peso[(razao < media * 0.25) | (razao > media * 4)].sum() > 0.1 or dobra.get(c, 0) > 0.02:
                ruins.append(c)
        if not ruins or vez == 7:
            break
        novo = dono.max() + 1
        for c in ruins:
            # parte ao meio no comprimento, pelas vizinhas: cada metade é um pedaço só
            fs = np.where(dono == c)[0]
            q = cen[fs] - np.average(cen[fs], axis=0, weights=are[fs] + 1e-20)
            lado_ = dict(zip(fs.tolist(), (q @ np.linalg.svd(q, full_matrices=False)[2][0] > 0).tolist()))
            while lado_:
                f, l = lado_.popitem()
                pilha = [f]
                while pilha:
                    f = pilha.pop()
                    dono[f] = novo
                    for g in viz[f]:
                        if lado_.get(g) == l:
                            del lado_[g]
                            pilha.append(g)
                novo += 1
    bm.free()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="ANY", scale=True, margin_method="FRACTION", margin=vao / lado, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uso = float(np.abs(_areas(uv.reshape(-1, 3, 2))).sum())
    fala("  uv: %d cartas, %.0f%% da textura, %d ruins" % (len(np.unique(dono)), uso * 100, len(ruins)))
    return uso


def encher(cor, tem):
    """Pinta o que ficou vazio entre as cartas com a cor de perto (média das escalas menores). De longe o jogo usa a textura
    reduzida, e o fundo preto escurecia o bicho inteiro. cor: (lado, lado, canais); tem: (lado, lado), 1 onde foi pintado."""
    tem = tem.astype(np.float32)
    if cor.shape[0] == 1:
        return cor
    p = (cor * tem[..., None]).reshape(cor.shape[0] // 2, 2, cor.shape[1] // 2, 2, -1).sum((1, 3))
    w = tem.reshape(tem.shape[0] // 2, 2, tem.shape[1] // 2, 2).sum((1, 3))
    menor = encher(p / np.maximum(w, 1e-6)[..., None], np.minimum(w, 1.0))
    return cor * tem[..., None] + menor.repeat(2, 0).repeat(2, 1) * (1 - tem[..., None])
