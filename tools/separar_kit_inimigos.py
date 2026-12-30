#!/usr/bin/env python3
"""Separa os 4 kits de inimigos do Tripo (dezembro, 4 criaturas por kit, imagem -> modelo) em um .glb por
criatura, no formato do jogo: frente em +Z, pés no chão, maior medida 1, textura e relevo próprios de 1024
assados da malha cheia (Cycles). Depois: tools/blender/kit_inimigos.py (esqueleto e animações).

  python3 tools/separar_kit_inimigos.py <pasta com a.obj b.obj c.obj d.obj ou subpastas a/ b/ c/ d/> <saída> [nomes...]

Precisa de bpy, numpy e scipy (pip). A volta de cada uma até a frente (YAW) foi achada pela simetria
(`simetria`) e conferida em foto; só serve para estes kits.
"""
import glob
import math
import os
import sys

import bpy
import numpy as np

# linha de cima (esquerda, direita), linha de baixo (esquerda, direita)
KITS = {
    "a": ["aranha_musgo", "espantalho", "planta_boca", "vespa"],
    "b": ["lagarto_gola", "abutre", "tatu_rocha", "golem_minerio"],
    "c": ["salamandra", "morcego_cinza", "serpente_sal", "marujo_sal"],
    "d": ["ieti", "tigre_gelo", "jacare_lodo", "mosquito"],
}
# graus em volta do eixo de pé para a frente ficar em -Y no Blender (+Z no arquivo)
YAW = {"aranha_musgo": 264, "espantalho": 275, "planta_boca": 283, "vespa": 280, "lagarto_gola": 270, "abutre": 273,
       "tatu_rocha": 270, "golem_minerio": 270, "salamandra": 270, "morcego_cinza": 268, "serpente_sal": 225, "marujo_sal": 272,
       "ieti": 270, "tigre_gelo": 271, "jacare_lodo": 270, "mosquito": 267}
# a folha é vista de cima e algumas saíram inclinadas: graus em volta de X (depois da volta YAW) até os pés
# ficarem no mesmo plano, e em volta de Y
INCLINA = {"aranha_musgo": (-30, -9), "lagarto_gola": (-9, 0), "salamandra": (-6, 0)}
# meio do corpo fora do meio da caixa (asas ou patas mais compridas de um lado): quanto andar em X e Y depois
DESLOCA = {"mosquito": (-0.075, 0.0)}
TRI = {"aranha_musgo": 9000, "espantalho": 9500, "planta_boca": 8500, "golem_minerio": 8500, "ieti": 9000, "tigre_gelo": 9000, "jacare_lodo": 9000}
TRI_PADRAO = 8000
# até que distância dois pontos viram um só antes de reduzir; pele fina de asa precisa de menos, senão as duas faces se fundem e abre furo
SOLDA = {}
LADO = 1024


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def so(o):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def coords(o):
    c = np.empty(len(o.data.vertices) * 3, "f4")
    o.data.vertices.foreach_get("co", c)
    return c.reshape(-1, 3)


def carregar(pasta, letra):
    """O kit inteiro, com Z para cima."""
    arq = sorted(glob.glob(os.path.join(pasta, letra, "**", "*.obj"), recursive=True) + glob.glob(os.path.join(pasta, letra + ".obj")))[0]
    limpar()
    bpy.ops.wm.obj_import(filepath=arq)
    o = bpy.context.selected_objects[0]
    so(o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return o


def partes(o):
    """Índice da criatura (0 a 3) de cada triângulo, pela posição do pedaço ligado na folha."""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    me = o.data
    me.calc_loop_triangles()
    F = np.empty(len(me.polygons) * 3, int)
    me.polygons.foreach_get("vertices", F)
    F = F.reshape(-1, 3)
    P = coords(o)
    _, solda = np.unique(np.round(P, 4), axis=0, return_inverse=True)
    solda = solda.ravel()
    f = solda[F]
    n = solda.max() + 1
    g = coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), (n, n))
    _, lab = connected_components(g, directed=False)
    lab = lab[f[:, 0]]
    c = P[F].mean(1)
    # centro de cada pedaço; os grandes definem o corte, os soltos vão com o grande mais perto
    ids, cont = np.unique(lab, return_counts=True)
    larg = 0 if np.ptp(P[:, 0]) > np.ptp(P[:, 1]) else 1
    meio = [np.array([c[lab == i].mean(0) for i in ids[np.argsort(-cont)[:4]]])]
    m = meio[0]
    alto = np.argsort(-m[:, 2])
    ordem = [*sorted(alto[:2], key=lambda i: m[i, larg]), *sorted(alto[2:], key=lambda i: m[i, larg])]
    grandes = [ids[np.argsort(-cont)[i]] for i in ordem]
    from scipy.spatial import cKDTree
    arv = [cKDTree(c[lab == g_]) for g_ in grandes]
    dono = np.zeros(len(F), int)
    for i in ids:
        q = c[lab == i]
        dono[lab == i] = int(np.argmin([a.query(q[:: max(1, len(q) // 50)])[0].min() for a in arv]))
    return dono, larg


def simetria(P):
    """Graus em volta de Z que deixam a peça mais espelhada em X (a frente ainda pode ser o contrário)."""
    from scipy.spatial import cKDTree
    q = P[np.random.default_rng(1).permutation(len(P))[:5000]]
    q = q - (q.min(0) + q.max(0)) / 2
    def erro(a):
        c, s = math.cos(a), math.sin(a)
        r = np.c_[q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c, q[:, 2]]
        t = cKDTree(r)
        return min(np.minimum(t.query(r * [-1, 1, 1] + [d, 0, 0])[0], 0.05).mean() for d in np.linspace(-0.06, 0.06, 7))
    g = min(range(0, 180, 4), key=lambda d: erro(math.radians(d)))
    g = min(np.arange(g - 4, g + 4.1, 1), key=lambda d: erro(math.radians(d)))
    return float(g)


def separar_uma(o, dono, i, nome):
    """Cópia só da criatura `i`, virada para a frente, no chão e com a maior medida 1."""
    alta = o.copy()
    alta.data = o.data.copy()
    bpy.context.scene.collection.objects.link(alta)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(alta.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[k] for k in np.nonzero(dono != i)[0]], context="FACES")
    bm.to_mesh(alta.data)
    bm.free()
    P = coords(alta)
    a = math.radians(YAW.get(nome, 0))
    c, s = math.cos(a), math.sin(a)
    P = np.c_[P[:, 0] * c - P[:, 1] * s, P[:, 0] * s + P[:, 1] * c, P[:, 2]]
    ix, iy = (math.radians(v) for v in INCLINA.get(nome, (0, 0)))
    P = np.c_[P[:, 0], P[:, 1] * math.cos(ix) - P[:, 2] * math.sin(ix), P[:, 1] * math.sin(ix) + P[:, 2] * math.cos(ix)]
    P = np.c_[P[:, 0] * math.cos(iy) + P[:, 2] * math.sin(iy), P[:, 1], P[:, 2] * math.cos(iy) - P[:, 0] * math.sin(iy)]
    lo, hi = P.min(0), P.max(0)
    P = (P - [(lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2]]) / (hi - lo).max() + [*DESLOCA.get(nome, (0, 0)), 0]
    alta.data.vertices.foreach_set("co", P.astype("f4").ravel())
    alta.data.update()
    alta.name = nome + "_alta"
    return alta


FINO = {}  # {nome: (pontos -> máscara, triângulos)}: parte com a sua própria conta (rosto, elmo), reduzida depois do resto


def reduzir(alta, nome):
    baixa = alta.copy()
    baixa.data = alta.data.copy()
    bpy.context.scene.collection.objects.link(baixa)
    so(baixa)
    baixa.data.materials.clear()
    for uv in list(baixa.data.uv_layers):
        baixa.data.uv_layers.remove(uv)
    if baixa.data.has_custom_normals:
        bpy.ops.mesh.customdata_custom_splitnormals_clear()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=SOLDA.get(nome, 0.0004))
    bpy.ops.object.mode_set(mode="OBJECT")
    total, passos = TRI.get(nome, TRI_PADRAO), [(None, 0)]
    if nome in FINO:
        dentro = FINO[nome][0](coords(baixa))
        g = baixa.vertex_groups.new(name="fino")
        g.add([int(i) for i in np.nonzero(dentro)[0]], 1.0, "REPLACE")
        intacto = sum(1 for p in baixa.data.polygons if dentro[p.vertices[0]] and dentro[p.vertices[1]] and dentro[p.vertices[2]])
        passos = [(True, intacto - FINO[nome][1]), (False, 0)]
    for guarda, sobra in passos:
        d = baixa.modifiers.new("d", "DECIMATE")
        d.ratio = (total + sobra) / len(baixa.data.polygons)
        if guarda is not None:
            d.vertex_group, d.invert_vertex_group = "fino", guarda
        bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.shade_smooth()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.delete_loose()
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), margin_method="FRACTION", island_margin=3 / LADO, area_weight=0.3)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=3 / LADO)
    bpy.ops.object.mode_set(mode="OBJECT")
    baixa.vertex_groups.clear()
    baixa.name = "corpo"
    return baixa


def assar(alta, baixa):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    sc.cycles.use_denoising = False
    sc.render.bake.use_selected_to_active = True
    sc.render.bake.cage_extrusion = 0.012
    sc.render.bake.max_ray_distance = 0.03
    sc.render.bake.margin = 8
    mat = bpy.data.materials.new("corpo")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Metallic"].default_value = 0.0
    baixa.data.materials.append(mat)
    imgs = {}
    for tipo in ("cor", "nor"):
        im = bpy.data.images.new(tipo, LADO, LADO)
        if tipo == "nor":
            im.colorspace_settings.name = "Non-Color"
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = im
        imgs[tipo] = n
    # a cor da malha cheia sai sem luz nenhuma: emissão com a textura dela
    for m in alta.data.materials:
        t = m.node_tree
        tex = next(l.from_node for l in t.links if l.to_socket.name == "Base Color")
        em = t.nodes.new("ShaderNodeEmission")
        t.links.new(tex.outputs[0], em.inputs[0])
        saida = next(n for n in t.nodes if n.type == "OUTPUT_MATERIAL")
        m["_orig"] = 1
        t.links.new(em.outputs[0], saida.inputs[0])
    bpy.ops.object.select_all(action="DESELECT")
    alta.select_set(True)
    baixa.select_set(True)
    bpy.context.view_layer.objects.active = baixa
    for tipo, passe in (("cor", "EMIT"), ("nor", "NORMAL")):
        nt.nodes.active = imgs[tipo]
        bpy.ops.object.bake(type=passe)
        imgs[tipo].image.pack()
    nt.links.new(imgs["cor"].outputs[0], bsdf.inputs["Base Color"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(imgs["nor"].outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], bsdf.inputs["Normal"])


def exportar(o, arq):
    so(o)
    bpy.ops.export_scene.gltf(filepath=arq, use_selection=True, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=90,
                              export_tangents=False, export_animations=False)


if __name__ == "__main__":
    origem, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    for letra, nomes in KITS.items():
        if quais and not set(quais) & set(nomes):
            continue
        if not (glob.glob(os.path.join(origem, letra, "**", "*.obj"), recursive=True) or os.path.exists(os.path.join(origem, letra + ".obj"))):
            continue
        o = carregar(origem, letra)
        dono, _ = partes(o)
        for i, nome in enumerate(nomes):
            if quais and nome not in quais:
                continue
            alta = separar_uma(o, dono, i, nome)
            if nome not in YAW:
                print("SIMETRIA", nome, simetria(coords(alta)))
            baixa = reduzir(alta, nome)
            assar(alta, baixa)
            exportar(baixa, os.path.join(saida, f"kit_{nome}.glb"))
            print("SEPARADA", nome, int((dono == i).sum()), "->", len(baixa.data.polygons), "alt %.3f" % coords(baixa)[:, 2].max())
            for x in (alta, baixa):
                bpy.data.objects.remove(x)
