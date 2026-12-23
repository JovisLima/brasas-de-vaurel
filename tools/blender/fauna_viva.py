#!/usr/bin/env python3
"""Bichos de enfeite (scripts/fauna_viva.gd): separa os kits gerados no Tripo e grava um .glb por kit, com
uma malha por bicho e a textura do kit dividida por todos (5 texturas para 42 bichos).

  python3 tools/blender/fauna_viva.py <pasta com uma pasta por kit, cada uma com o .obj e o .jpg> <saída>

Cada bicho é uma ilha da malha. Aqui ele ganha: frente em +Z (rumo da tabela, acertado pela simetria),
corpo na horizontal, espinha reta (os que nadam vêm curvados), menos triângulos, maior medida = 1 e os pés
em y = 0 (os que nadam e voam ficam centrados). Não tem esqueleto: quem mexe é o viva.gdshader.
"""
import glob
import json
import os
import sys

import bpy
import numpy as np
from PIL import Image, ImageEnhance

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from separar_kit_tripo import ilhas, ler_obj  # noqa: E402

# kit -> [(nome, (y, z) do meio da peça no kit, rumo (z, x), arfagem em graus, modo, triângulos)]
# modo: "chao" = pés em 0; "meio" = centrado; "reto" = centrado com a espinha endireitada
with open(os.path.splitext(os.path.abspath(__file__))[0] + ".json") as arq_kits:
    KITS = json.load(arq_kits)
# os vermelhos do Tripo gritam ao lado da arte fosca do jogo
SATURACAO = {"terra": 0.62, "aves_voo": 0.62}


def girar(p, eixo, a):
    c, s = np.cos(a), np.sin(a)
    r = {"y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "x": [[1, 0, 0], [0, c, -s], [0, s, c]]}[eixo]
    return p @ np.array(r).T


def espelho(p, passo=0.03):
    """Quanto a peça difere do próprio reflexo em x (0 = simétrica)."""
    x = p[:, 0] - (p[:, 0].max() + p[:, 0].min()) / 2
    cel = lambda s: set(map(tuple, np.round(np.c_[s * x, p[:, 1], p[:, 2]] / passo).astype(int)))
    a, b = cel(1), cel(-1)
    return 1 - len(a & b) / len(a | b)


def endireitar(p, eixo):
    """Tira a curva da espinha: o meio de cada fatia ao longo de z vai para a reta."""
    z = p[:, 2]
    faixas = np.linspace(z.min(), z.max(), 15)
    zs, ms = [], []
    for a, b in zip(faixas[:-1], faixas[1:]):
        q = p[(z >= a) & (z <= b), eixo]
        if len(q) > 8:
            zs.append((a + b) / 2)
            ms.append(np.median(q))
    p[:, eixo] -= np.polyval(np.polyfit(zs, ms, 4), z)
    return p


def preparar(v, item):
    nome, _, rumo, arfagem, modo, _ = item
    p = v - (v.max(0) + v.min(0)) / 2
    p = p / np.ptp(p, 0).max()
    base = -np.arctan2(rumo[1], rumo[0])
    if rumo != [-1, 0]:
        q = p[:: max(1, len(p) // 4000)]
        base = min((base + np.radians(k) for k in range(-24, 25, 3)), key=lambda a: espelho(girar(q, "y", a)))
    p = girar(p, "y", base)
    p = girar(p, "x", np.radians(arfagem))
    if modo == "reto":
        p = endireitar(endireitar(p, 1), 0)
    elif modo == "reto_chao":
        p = endireitar(p, 0)
    p -= (p.max(0) + p.min(0)) / 2
    p /= np.ptp(p, 0).max()
    if modo in ("chao", "reto_chao"):
        p[:, 1] -= p[:, 1].min()
    return p


def kit(pasta, itens, saida):
    v, vt, _, f = ler_obj(glob.glob(pasta + "/*.obj")[0])
    lab = ilhas(v, f)
    centros = {}
    for i in np.unique(lab):
        q = v[f[lab == i][:, :, 0].ravel()]
        centros[i] = (q.max(0) + q.min(0)) / 2
    bpy.ops.wm.read_factory_settings(use_empty=True)
    im = ImageEnhance.Color(Image.open(glob.glob(pasta + "/*.jpg")[0]).convert("RGB")).enhance(SATURACAO.get(os.path.basename(pasta), 0.78))
    arq = "/tmp/viva_%s.jpg" % os.path.basename(pasta)
    im.save(arq, quality=90)
    mat = bpy.data.materials.new("viva")
    mat.use_nodes = True
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(arq)
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    mat.node_tree.links.new(tex.outputs[0], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.95
    for item in itens:
        i = min(centros, key=lambda k: np.hypot(centros[k][1] - item[1][0], centros[k][2] - item[1][1]))
        t = f[lab == i]
        us, inv = np.unique(t[:, :, 0], return_inverse=True)
        p = preparar(v[us].astype(float), item)
        me = bpy.data.meshes.new(item[0])
        # glTF (x, y, z) -> Blender (x, -z, y)
        me.from_pydata(np.c_[p[:, 0], -p[:, 2], p[:, 1]].tolist(), [], inv.reshape(-1, 3).tolist())
        me.uv_layers.new().data.foreach_set("uv", vt[t[:, :, 1]].ravel())
        me.materials.append(mat)
        o = bpy.data.objects.new(item[0], me)
        bpy.context.collection.objects.link(o)
        bpy.context.view_layer.objects.active = o
        m = o.modifiers.new("d", "DECIMATE")
        m.ratio = min(1.0, item[5] / len(t))
        bpy.ops.object.modifier_apply(modifier="d")
        me.shade_smooth()
        q = np.array([w.co[:] for w in me.vertices])
        print(item[0], len(me.polygons), "tri; larg %.2f alt %.2f comp %.2f" % (np.ptp(q[:, 0]), np.ptp(q[:, 2]), np.ptp(q[:, 1])))
    bpy.ops.export_scene.gltf(filepath=saida, export_format="GLB", export_image_format="JPEG", export_image_quality=90, export_yup=True)


if __name__ == "__main__":
    for nome, itens in KITS.items():
        if len(sys.argv) < 4 or nome in sys.argv[3:]:
            kit(os.path.join(sys.argv[1], nome), itens, os.path.join(sys.argv[2], "viva_%s.glb" % nome))
