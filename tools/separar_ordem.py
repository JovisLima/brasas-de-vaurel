#!/usr/bin/env python3
"""Modelos da Ordem do Pavio Apagado (Tripo, um arquivo por personagem ou objeto) no formato do jogo: frente em
+Z, pés no chão, maior medida 1, textura e relevo de 1024 assados da malha cheia. Aproveita separar_kit_inimigos.py
(menos a parte de separar) e já põe na mão o objeto de cada um: ele entra na mesma malha e na mesma textura, com um
segundo material só para tools/blender/ordem_pavio.py saber quais faces são dele (lá vira uma superfície só).

  python3 tools/separar_ordem.py <pasta com irma_calada/ sabotador/ ... (o .obj e as texturas)> <saída> [nomes...]

O pé de cabra do Sabotador é feito aqui (duas curvas de ferro); os outros objetos vieram do Tripo.
"""
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import separar_kit_inimigos as kit

# graus em volta do eixo de pé até a frente ficar em -Y no Blender
VOLTA = {"irma_calada": 270, "sabotador": 270, "abafador": 270, "portador_cinza": 270}
TRIS = {"irma_calada": 14000, "sabotador": 7500, "abafador": 8500, "portador_cinza": 8500, "apagador": 2200, "turibulo": 1600, "pe_de_cabra": 300}
# personagem: (objeto, tamanho, a palma da mão direita dele (x < 0), onde a mão pega, do pé ao topo do objeto, em volta
# de X em graus). Os braços vêm abertos: o que vai apontado para -Y fica de pé quando o cotovelo dobra (ordem_pavio.py).
NA_MAO = {
    "irma_calada": ("apagador", 0.98, (-0.32, -0.048, 0.672), 0.47, 90),
    "sabotador": ("pe_de_cabra", 0.42, (-0.425, -0.065, 0.79), 0.16, 90),
    "portador_cinza": ("turibulo", 0.3, (-0.425, -0.115, 0.735), 0.97, 0),
}


def pe_de_cabra():
    """Barra de ferro com a unha curvada na ponta, de pé, maior medida 1."""
    c = bpy.data.curves.new("pe", "CURVE")
    c.dimensions = "3D"
    c.bevel_depth = 0.022
    c.bevel_resolution = 1
    s = c.splines.new("POLY")
    pts = [(0, 0.05, 0.0), (0, 0.015, 0.05), (0, 0, 0.12), (0, 0, 0.82), (0, -0.02, 0.92), (0, -0.075, 0.98), (0, -0.15, 0.97), (0, -0.2, 0.91)]
    s.points.add(len(pts) - 1)
    for p, q in zip(s.points, pts):
        p.co = (*q, 1)
    o = bpy.data.objects.new("pe", c)
    bpy.context.scene.collection.objects.link(o)
    kit.so(o)
    bpy.ops.object.convert(target="MESH")
    im = bpy.data.images.new("ferro", 64, 64)
    r = np.random.default_rng(3)
    v = r.normal(0, 0.02, (64, 64, 1)) + np.array([0.17, 0.14, 0.125])
    v[r.random((64, 64)) > 0.86] = (0.3, 0.17, 0.1)  # ferrugem
    im.pixels.foreach_set(np.dstack([np.clip(v, 0, 1), np.ones((64, 64))]).astype("f4").ravel())
    m = bpy.data.materials.new("ferro")
    m.use_nodes = True
    n = m.node_tree.nodes.new("ShaderNodeTexImage")
    n.image = im
    co = m.node_tree.nodes.new("ShaderNodeTexCoord")
    m.node_tree.links.new(co.outputs["Generated"], n.inputs[0])
    m.node_tree.links.new(n.outputs[0], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    o.data.materials.clear()
    o.data.materials.append(m)
    return o


def trazer(origem, nome):
    """O modelo cheio, sem apagar o que já está na cena."""
    if nome == "pe_de_cabra":
        return pe_de_cabra()
    limpa, kit.limpar = kit.limpar, lambda: None
    o = kit.carregar(origem, nome)
    kit.limpar = limpa
    return o


def de_pe(P):
    """O apagador veio atravessado: o cabo (a direção mais comprida) vai para Z, com a cabeça, que é mais larga, em cima."""
    Q = P - P.mean(0)
    _, _, V = np.linalg.svd(Q[:: max(1, len(Q) // 5000)], full_matrices=False)
    for _ in range(3):  # de novo só com o cabo: a cabeça é torta e puxa o eixo
        z = Q @ V[0]
        cabo = Q[np.linalg.norm(Q - Q.mean(0) - np.outer(z, V[0]), axis=1) < 0.06]
        _, _, V = np.linalg.svd(cabo[:: max(1, len(cabo) // 5000)] - cabo.mean(0), full_matrices=False)
    z = Q @ V[0]
    larga = lambda m: np.linalg.norm(Q[m] - np.outer(z[m], V[0]), axis=1).max()
    if larga(z < z.min() + 0.3) > larga(z > z.max() - 0.3):
        V[0] = -V[0]
    x = np.cross([0.0, 1.0, 0.0], V[0])
    x /= np.linalg.norm(x)
    R = np.array([x, np.cross(V[0], x), V[0]])
    Q = (Q - cabo.mean(0)) @ R.T
    Q[:, 2] -= Q[:, 2].min()
    return Q / Q[:, 2].max()


def sem_roxo(o):
    """O cabo do apagador saiu arroxeado: volta para madeira escura."""
    for im in {n.image for m in o.data.materials for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and "basecolor" in n.image.name.lower()}:
        px = np.empty(len(im.pixels), "f4")
        im.pixels.foreach_get(px)
        px = px.reshape(-1, 4)
        r, g, b = px[:, 0], px[:, 1], px[:, 2]
        roxo = np.clip((np.minimum(r, b) - g) / (g + 0.02) * 4, 0, 1)[:, None]
        lum = (0.3 * r + 0.6 * g + 0.1 * b)[:, None]
        px[:, :3] = px[:, :3] * (1 - roxo) + lum * np.array([1.35, 1.05, 0.82]) * roxo
        im.pixels.foreach_set(px.ravel())
        im.update()


def por_na_mao(alta, tam, mao, pega, graus):
    P = kit.coords(alta)
    if alta.name.startswith("apagador"):
        P = de_pe(P)
        sem_roxo(alta)
    P = (P - [0, 0, pega * P[:, 2].max()]) * tam
    c, s = math.cos(math.radians(graus)), math.sin(math.radians(graus))
    P = np.c_[P[:, 0], P[:, 1] * c - P[:, 2] * s, P[:, 1] * s + P[:, 2] * c] + mao
    alta.data.vertices.foreach_set("co", P.astype("f4").ravel())
    alta.data.update()


def juntar(a, b):
    bpy.ops.object.select_all(action="DESELECT")
    b.select_set(True)
    a.select_set(True)
    bpy.context.view_layer.objects.active = a
    bpy.ops.object.join()


def so_uv(o):
    kit.so(o)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), margin_method="FRACTION", island_margin=3 / kit.LADO, area_weight=0.3)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, margin_method="FRACTION", margin=3 / kit.LADO)
    bpy.ops.object.mode_set(mode="OBJECT")


if __name__ == "__main__":
    origem, saida, *quais = sys.argv[1:]
    os.makedirs(saida, exist_ok=True)
    for nome in quais or list(VOLTA):
        kit.YAW[nome] = VOLTA.get(nome, 0)
        kit.TRI.update(TRIS)
        kit.limpar()
        o = trazer(origem, nome)
        alta = kit.separar_uma(o, np.zeros(len(o.data.polygons), int), 0, nome)
        bpy.data.objects.remove(o)
        baixa = kit.reduzir(alta, nome)
        n_corpo = len(baixa.data.polygons)
        if nome in NA_MAO:
            obj, *onde = NA_MAO[nome]
            o = trazer(origem, obj)
            a2 = kit.separar_uma(o, np.zeros(len(o.data.polygons), int), 0, obj)
            bpy.data.objects.remove(o)
            por_na_mao(a2, *onde)
            b2 = kit.reduzir(a2, obj)
            juntar(alta, a2)
            juntar(baixa, b2)
            so_uv(baixa)
        kit.assar(alta, baixa)
        if nome in NA_MAO:
            m = baixa.data.materials[0].copy()
            m.name = "objeto"
            baixa.data.materials.append(m)
            baixa.data.polygons.foreach_set("material_index", (np.arange(len(baixa.data.polygons)) >= n_corpo).astype("i4"))
        kit.exportar(baixa, os.path.join(saida, f"ord_{nome}.glb"))
        P = kit.coords(baixa)
        print("PRONTO", nome, len(baixa.data.polygons), "caixa", P.min(0).round(3), P.max(0).round(3))
