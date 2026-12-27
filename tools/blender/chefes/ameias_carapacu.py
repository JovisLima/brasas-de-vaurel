# Pedaços da muralha do Carapaçu (as pedras que ele arremessa), arrancados do corpo já assado por corpo_carapacu.py: a peça usa
# a mesma textura do corpo; a face quebrada vai marcada e quem pinta é o shader (scripts/vfx/pedaco.gdshader).
# Uso: python3 tools/blender/chefes/ameias_carapacu.py corpo.glb saida.json
# Depois: godot --headless --path . -s tools/malhas_ameias.gd -- saida.json   (grava assets/efeitos/malhas/ameia_*.res)
import json, math, sys
import bpy
import bmesh  # só existe depois do bpy
import numpy as np
from mathutils import Matrix, Vector

METROS = 12.5
# em metros do jogo (x à direita dele, y para cima, z para trás): meio da peça, para onde corre a parede (graus), meio
# comprimento, meia grossura, topo da busca, quanto o pé quebra torto e a semente da quebra (destas, a peça sai fechada)
PEDACOS = [
    {"meio": (-0.15, 8.76, 0.80), "rumo": 45, "comp": 0.36, "gros": 0.25, "topo": 9.7, "torto": 14, "semente": 22},
    {"meio": (0.79, 6.28, -0.54), "rumo": 0, "comp": 0.42, "gros": 0.27, "topo": 7.6, "torto": -18, "semente": 10},
    {"meio": (0.728, 7.24, 2.341), "rumo": 105, "comp": 0.42, "gros": 0.21, "topo": 8.2, "torto": 10, "semente": 1},
]
LADO = 1.3   # maior lado da peça pronta, para um "tam" de 1 m: a parede é fina, e assim pesa como o bloco de 1 m

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[1])
corpo = max((o for o in bpy.context.scene.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
corpo.data.transform(corpo.matrix_world)
corpo.data.transform(Matrix(((-METROS, 0, 0, 0), (0, 0, METROS, 0), (0, METROS, 0, 0), (0, 0, 0, 1))))


def corta(bm, ponto, normal, quebra=None):  # joga fora o lado da normal; com a camada, tampa o corte
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=ponto, plane_no=normal, clear_outer=True)
    bordas = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge) and len(e.link_faces) < 2]
    if quebra is not None and bordas:
        for f in bmesh.ops.triangle_fill(bm, edges=bordas, use_beauty=True, use_dissolve=False, normal=normal)["geom"]:
            if isinstance(f, bmesh.types.BMFace):
                f[quebra] = 1


def so_o_maior(bm):
    visto, grupos = set(), []
    bm.verts.index_update()
    for v in bm.verts:
        if v.index in visto:
            continue
        pilha, g = [v], []
        visto.add(v.index)
        while pilha:
            w = pilha.pop(); g.append(w)
            for e in w.link_edges:
                o = e.other_vert(w)
                if o.index not in visto:
                    visto.add(o.index); pilha.append(o)
        grupos.append(g)
    grupos.sort(key=lambda g: sum(len(v.link_faces) for v in g))
    bmesh.ops.delete(bm, geom=[v for g in grupos[:-1] for v in g], context="VERTS")


saida = []
inteiro = bmesh.new(); inteiro.from_mesh(corpo.data)
bmesh.ops.triangulate(inteiro, faces=inteiro.faces[:])
bmesh.ops.remove_doubles(inteiro, verts=inteiro.verts[:], dist=2e-4)
for k, p in enumerate(PEDACOS):
    bm = inteiro.copy()
    rng = np.random.default_rng(p["semente"])
    quebra = bm.faces.layers.int.new("quebra")
    m = Vector(p["meio"])
    a = math.radians(p["rumo"])
    ao_longo = Vector((math.cos(a), 0, math.sin(a)))
    cima = Vector((0, 1, 0))
    fora = ao_longo.cross(cima)
    corta(bm, Vector((0, p["topo"], 0)), cima)
    corta(bm, m - cima * 0.35, -cima)
    for s in (-1, 1):   # rente à parede: tira o piso e o que mais encosta nela
        corta(bm, m + fora * s * p["gros"], (fora * s).normalized(), quebra)
    # a quebra: em cada ponta, dois planos tortos que se encontram a meia altura; embaixo, outros dois
    alto = m + cima * 0.32
    for s in (-1, 1):
        for t in (-1, 1):
            n = ao_longo * s + cima * t * math.tan(math.radians(6 + rng.uniform(0, 13))) + fora * rng.uniform(-0.22, 0.22)
            corta(bm, alto + ao_longo * s * p["comp"], n.normalized(), quebra)
    for t in (-1, 1):
        n = -cima + ao_longo * t * math.tan(math.radians(abs(p["torto"]) + rng.uniform(-4, 4))) + fora * rng.uniform(-0.2, 0.2)
        corta(bm, m + ao_longo * 0.12 * math.copysign(1, p["torto"]), n.normalized(), quebra)
    so_o_maior(bm)
    abertas = [e for e in bm.edges if len(e.link_faces) == 1]
    if abertas:
        for f in bmesh.ops.holes_fill(bm, edges=abertas, sides=0)["faces"]:
            f[quebra] = 1
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.normal_update()
    restam = sum(1 for e in bm.edges if len(e.link_faces) != 2)
    base = Matrix((ao_longo, cima, fora))
    pos = np.array([tuple(base @ v.co) for v in bm.verts])
    pos -= (pos.min(0) + pos.max(0)) / 2
    fator = LADO / (pos.max(0) - pos.min(0)).max()
    bm.verts.index_update()
    uv = bm.loops.layers.uv.active
    P, N, U, Q = [], [], [], []
    for f in bm.faces:
        for l in f.loops:
            P.append((pos[l.vert.index] * fator).tolist())
            perto = [g.normal for g in l.vert.link_faces if not g[quebra] and g.normal.dot(f.normal) > 0.35]
            N.append(list(base @ (f.normal if f[quebra] or not perto else sum(perto, Vector()).normalized())))
            U.append([l[uv].uv.x, 1.0 - l[uv].uv.y])
            Q.append(int(f[quebra]))
    saida.append({"nome": "ameia_%d" % k, "pos": P, "normal": N, "uv": U, "quebra": Q})
    print("ameia_%d: %d triângulos (%d na quebra), %d arestas abertas, %s m" % (k, len(bm.faces), sum(1 for f in bm.faces if f[quebra]), restam, np.round(pos.max(0) - pos.min(0), 2)))
json.dump(saida, open(sys.argv[2], "w"))
