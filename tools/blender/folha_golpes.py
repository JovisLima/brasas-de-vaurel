# Folha de conferência dos clipes de um .glb: cada linha é um clipe visto de um lado, quadro a quadro, com a linha do
# chão e um risco por metro. Desenho simples (triângulos ordenados pela distância), feito em segundos sem placa de vídeo.
#
#   python3 tools/blender/folha_golpes.py modelo.glb saida.jpg "soco_d:lado,frente:0,8,16,24,28,30,34,42,52" ...
#
# clipe[:vistas][:quadros][:avanço por segundo:quadro da pancada]. O avanço empurra o corpo como no jogo, para ver se o
# pé cravado escorrega. Metros por unidade: METROS=11.74 no ambiente (padrão 11.74); LADO=300 é o tamanho de cada quadro e COLUNAS=6 quantos por linha.
# De perto: MEIO=x,y,z (o ponto no centro do quadro) e JANELA=0.3 (quanto cabe nele, em unidades do arquivo; o padrão é 1.5).
import os
import sys

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw

LADO = int(os.environ.get("LADO", 300))
COLUNAS = int(os.environ.get("COLUNAS", 6))
METROS = float(os.environ.get("METROS", 11.74))
MEIO = [float(v) for v in os.environ.get("MEIO", "0,-0.12,0.47").split(",")]
JANELA = float(os.environ.get("JANELA", 1.5))
VISTAS = {"lado": (1, 0, 0.1), "lado2": (-1, 0, 0.1), "frente": (0, -1, 0.12), "tras": (0, 1, 0.15), "jogo": (0.35, -1, 0.9), "cima": (0.001, -0.02, 1),
          "quina": (0.8, -1, 0.35)}


def abrir(caminho):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=caminho)
    arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
    malha = max((o for o in bpy.data.objects if o.type == 'MESH' and o.parent == arm), key=lambda o: len(o.data.polygons))
    for o in bpy.data.objects:
        if o.type == 'MESH' and o != malha:
            o.hide_viewport = True
    arm.animation_data_create()
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    return arm, malha


def cores_por_face(malha):
    """Cor média da textura em cada triângulo (uma leitura no meio dele)."""
    me = malha.data
    me.calc_loop_triangles()
    n = len(me.loop_triangles)
    tri = np.empty(n * 3, np.int32)
    lp = np.empty(n * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", tri)
    me.loop_triangles.foreach_get("loops", lp)
    uv = np.empty(len(me.loops) * 2, np.float32)
    me.uv_layers[0].data.foreach_get("uv", uv)
    meio = uv.reshape(-1, 2)[lp.reshape(-1, 3)].mean(1)
    im = next((i for i in bpy.data.images if i.size[0] > 8), None)
    if im is None:
        return tri.reshape(-1, 3), np.full((n, 3), 150.0)
    w, h = im.size
    px = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)
    x = np.clip((meio[:, 0] % 1.0) * w, 0, w - 1).astype(int)
    y = np.clip((meio[:, 1] % 1.0) * h, 0, h - 1).astype(int)
    return tri.reshape(-1, 3), np.clip(px[y, x, :3] ** 0.8 * 330, 0, 255)


def desenhar(co, tri, cor, vista, desloca):
    olho = Vector(VISTAS[vista]).normalized()
    dire = Vector((0, 0, 1)).cross(olho).normalized()
    cima = olho.cross(dire)
    O, D, C = (np.array(v) for v in (olho, dire, cima))
    co = co + np.array(desloca)
    esc = LADO / JANELA
    meio = np.array(MEIO)
    p = co - meio
    x, y, z = p @ D * esc + LADO / 2, LADO * 0.5 - p @ C * esc, p @ O
    a, b, c = co[tri[:, 0]], co[tri[:, 1]], co[tri[:, 2]]
    nor = np.cross(b - a, c - a)
    nor /= np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9)
    luz = 0.42 + 0.58 * np.clip(nor @ np.array((0.35, -0.45, 0.82)), 0, 1) + 0.12 * np.clip(nor @ O, 0, 1)
    ve = nor @ O > -0.05
    im = Image.new("RGB", (LADO, LADO), (62, 66, 74))
    d = ImageDraw.Draw(im)
    # chão: riscos de metro em metro, o do colosso (0) mais claro
    for m in range(-8, 13):
        for eixo in (0, 1):
            pa, pb = ((-0.6, -m / METROS, 0), (0.6, -m / METROS, 0)) if eixo == 0 else ((m / METROS, -1.0, 0), (m / METROS, 0.7, 0))
            q = [(np.array(v) - meio) for v in (pa, pb)]
            d.line([(v @ D * esc + LADO / 2, LADO * 0.5 - v @ C * esc) for v in q], fill=(150, 130, 90) if m == 0 and eixo == 0 else (84, 88, 96))
    pts = np.stack([x[tri], y[tri]], 2)
    prof = z[tri].mean(1)
    rgb = np.clip(cor * luz[:, None], 0, 255).astype(int)
    for i in np.argsort(prof):
        if ve[i]:
            d.polygon([tuple(v) for v in pts[i]], fill=tuple(rgb[i]))
    return im


def principal(glb, saida, pedidos):
    arm, malha = abrir(glb)
    tri, cor = cores_por_face(malha)
    linhas = []
    dg = bpy.context.evaluated_depsgraph_get()
    for ped in pedidos:
        p = ped.split(":")
        clipe = p[0]
        vistas = (p[1] if len(p) > 1 and p[1] else "lado").split(",")
        act = next((a for a in bpy.data.actions if a.name == clipe or a.name.startswith(clipe + "_") and a.name.split("_")[-1] == arm.name), None) or bpy.data.actions.get(clipe)
        if act is None:
            print("sem clipe", clipe, sorted(a.name for a in bpy.data.actions))
            continue
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and act.slots:
            arm.animation_data.action_slot = act.slots[0]
        fps = bpy.context.scene.render.fps
        ini, fim = act.frame_range
        total = (fim - ini) * 30.0 / fps
        qs = [float(q) for q in p[2].split(",")] if len(p) > 2 and p[2] else list(np.linspace(0, total, 10))
        vel, bate = (float(p[3]), float(p[4])) if len(p) > 4 else (0.0, 1e9)
        fotos = {v: [] for v in vistas}
        for q in qs:
            f = ini + q * fps / 30.0
            bpy.context.scene.frame_set(int(f), subframe=f - int(f))
            ev = malha.evaluated_get(dg)
            me = ev.to_mesh()
            co = np.empty(len(me.vertices) * 3, np.float32)
            me.vertices.foreach_get("co", co)
            co = co.reshape(-1, 3)
            mw = np.array(malha.matrix_world)
            co = co @ mw[:3, :3].T + mw[:3, 3]
            ev.to_mesh_clear()
            for v in vistas:
                im = desenhar(co, tri, cor, v, (0, -vel * min(q, bate) / 30.0, 0))
                ImageDraw.Draw(im).text((4, 3), "%s q%g" % (clipe if q == qs[0] else "", q), fill=(255, 230, 160))
                fotos[v].append(im)
        for v in vistas:
            linhas += [fotos[v][i:i + COLUNAS] for i in range(0, len(fotos[v]), COLUNAS)]
    if not linhas:
        return
    W = Image.new("RGB", (LADO * max(len(l) for l in linhas), LADO * len(linhas)), (30, 30, 34))
    for j, l in enumerate(linhas):
        for i, im in enumerate(l):
            W.paste(im, (i * LADO, j * LADO))
    W.save(saida, quality=88)
    print("FOLHA", saida, W.size)


principal(sys.argv[1], sys.argv[2], sys.argv[3:])
