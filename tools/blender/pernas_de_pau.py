"""Separa as pernas de pau do Tobias (um modelo só do Tripo) em duas peças leves, PernaE e PernaD, cada uma com a origem
na ponta de baixo, para scripts/pernas_de_pau.gd dar os passos. Uso: python pernas_de_pau.py <entrada.glb> <saida.glb>"""
import sys

import bpy  # antes do bmesh: é ele que o torna visível
import bmesh
from mathutils import Matrix

FACES = 7000

entrada, saida = sys.argv[-2:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=entrada)
o = next(x for x in bpy.data.objects if x.type == "MESH")
o.data.transform(o.matrix_world)
o.parent = None
o.matrix_world = Matrix()
for m in o.data.materials:
    # só a cor: o jogo usa material fosco próprio
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    for e in ("Metallic", "Roughness", "Normal"):
        for l in list(b.inputs[e].links):
            m.node_tree.links.remove(l)
for nome, s in (("PernaE", 1), ("PernaD", -1)):
    c = o.copy()
    c.data = o.data.copy()
    c.name = c.data.name = nome
    bpy.context.scene.collection.objects.link(c)
    bm = bmesh.new()
    bm.from_mesh(c.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x * s < 0], context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bm.to_mesh(c.data)
    bm.free()
    pe = [v.co for v in c.data.vertices if v.co.z < .05]
    eixo = (min(p.x for p in pe) + max(p.x for p in pe)) / 2
    print("EIXO", nome, round(eixo, 4), len(c.data.polygons))
    c.data.transform(Matrix.Translation((-eixo, 0, 0)))
    d = c.modifiers.new("d", "DECIMATE")
    d.ratio = FACES / len(c.data.polygons)
bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_apply=True, export_image_format="JPEG", export_image_quality=90)
