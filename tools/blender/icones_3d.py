#!/usr/bin/env python3
"""Ícones fotografados de modelo 3D, com o aro de cobre e a luz dos ícones pintados da interface.

Uso: python3 (com bpy) tools/blender/icones_3d.py <pasta> [gravar] [nome...]
Sem "gravar" só deixa os ícones grandes (520 px) e os de 64 px em <pasta>, para conferir; com ele, grava em
assets/interface/icones/. Sem nomes, faz todos.
- MATERIAIS: os do estoque que não têm desenho nas folhas pintadas. Enguia e junco saem do modelo do jogo; lã, couro,
  pele e seiva são modelados aqui, com a mesma forma que o orbe deles tem no chão (scripts/orbe_malhas.gd).
- COMIDAS: os pratos da Fogueira da Vila (scripts/pesca.gd), com os peixes do jogo, em comida_<id>.png.
- ARMAS: o próprio modelo da arma (assets/modelos/tripo/arm_<id>.glb), de ponta a ponta do aro, no lugar dos desenhos
  que mostravam outra peça (os antigos ficam em assets/interface/originais/icones_armas_v1).
- ARMADURAS: o peitoral do kit de cada uma (assets/modelos/tripo/kit_<id>.glb), em armadura_<id>.png.
"""
import math
import os
import random
import sys

import bpy
import bmesh  # só existe depois do bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TRIPO = os.path.join(RAIZ, "assets/modelos/tripo/%s.glb")
ICONES = os.path.join(RAIZ, "assets/interface/icones/%s.png")
FOLHA = os.path.join(RAIZ, "assets/interface/originais/icones.png")
LADO = 520  # o dobro do aro na folha original

## Por arma: [giro em volta do cabo (graus), inclinação para a câmera, quanto engrossa, para ler em 64 pixels].
ARMAS = {
    "badalo_arauto": [0, 14, 1.12],
    "malho_lodo": [0, 10, 1.1],
    "maca_fonte": [0, 12, 1.15],
    "lanca_mare": [0, 8, 1.45],
    "tenaz_carapacu": [0, 10, 1.1],
    "machado_madeira": [0, 12, 1.15],
    "machado_pedra": [0, 12, 1.15],
    "fuso_cinza": [0, 8, 1.45],
    "lamina_sino": [0, 10, 1.2],
    "racha_nevoa": [0, 10, 1.15],
}

## Por armadura: quanto clareia a pintura (as escuras somem no fundo do aro) e se tem brasa acesa.
ARMADURAS = {
    "gibao_casca": (1.7, 0.0), "gibao_la": (1.0, 0.0), "couraca_pedra": (1.3, 0.0), "capa_charco": (1.35, 0.0), "manto_sal": (1.0, 0.0),
    "couraca_ferro": (1.5, 0.0), "armadura_eco": (1.4, 0.0), "carapaca": (1.35, 0.0), "couraca_brasa": (2.0, 6.0),
}


# ------------------------------------------------------------------ cena

def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cena = bpy.context.scene
    r = cena.render
    r.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.samples = 48
    cena.cycles.use_denoising = True
    r.threads_mode = "FIXED"
    r.threads = 3
    r.resolution_x = r.resolution_y = LADO
    r.film_transparent = True
    cena.view_settings.view_transform = "Standard"
    mundo = bpy.data.worlds.new("mundo")
    cena.world = mundo
    mundo.use_nodes = True
    fundo = mundo.node_tree.nodes["Background"]
    fundo.inputs[0].default_value = (0.62, 0.55, 0.5, 1)
    fundo.inputs[1].default_value = 0.34
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = 2.0
    olho = bpy.data.objects.new("cam", cam)
    olho.location = (0, 0, 6)
    cena.collection.objects.link(olho)
    cena.camera = olho
    # a câmera olha de cima: x para a direita, y para cima, z para quem vê. Luz clara de cima à esquerda e a brasa
    # por baixo à direita, como nos ícones pintados
    for cor, forca, de, macia in [((1.0, 0.94, 0.84), 3.3, (-0.7, 0.95, 1.1), 0.25), ((1.0, 0.36, 0.1), 5.0, (0.85, -0.75, -0.12), 0.35),
            ((0.75, 0.85, 1.0), 0.9, (0.9, 0.6, 0.25), 0.5)]:
        sol = bpy.data.lights.new("sol", "SUN")
        sol.color = cor
        sol.energy = forca
        sol.angle = macia
        o = bpy.data.objects.new("sol", sol)
        o.rotation_euler = Vector(de).to_track_quat("Z", "Y").to_euler()
        cena.collection.objects.link(o)


def junta(o):
    bpy.context.scene.collection.objects.link(o)
    return o


def material(nome, cor, aspero=0.8, **mais):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*cor, 1)
    p.inputs["Roughness"].default_value = aspero
    p.inputs["Specular IOR Level"].default_value = mais.get("brilho", 0.25)
    if "dentro" in mais:  # cera, seiva: a luz entra e volta tingida
        p.inputs["Subsurface Weight"].default_value = 1.0
        p.inputs["Subsurface Radius"].default_value = mais["dentro"]
        p.inputs["Subsurface Scale"].default_value = mais.get("fundo", 0.2)
    if "manchas" in mais:  # [segunda cor, escala, relevo]
        outra, escala, relevo = mais["manchas"]
        nt = m.node_tree
        ru = nt.nodes.new("ShaderNodeTexNoise")
        ru.inputs["Scale"].default_value = escala
        ru.inputs["Detail"].default_value = 6.0
        faixa = nt.nodes.new("ShaderNodeValToRGB")
        faixa.color_ramp.elements[0].position = 0.36
        faixa.color_ramp.elements[1].position = 0.66
        faixa.color_ramp.elements[0].color = (*outra, 1)
        faixa.color_ramp.elements[1].color = (*cor, 1)
        nt.links.new(ru.outputs["Fac"], faixa.inputs["Fac"])
        nt.links.new(faixa.outputs["Color"], p.inputs["Base Color"])
        if relevo > 0.0:
            fino = nt.nodes.new("ShaderNodeTexNoise")
            fino.inputs["Scale"].default_value = escala * 5.0
            fino.inputs["Detail"].default_value = 4.0
            ba = nt.nodes.new("ShaderNodeBump")
            ba.inputs["Strength"].default_value = relevo
            ba.inputs["Distance"].default_value = 0.03
            nt.links.new(fino.outputs["Fac"], ba.inputs["Height"])
            nt.links.new(ba.outputs["Normal"], p.inputs["Normal"])
    return m


def tubo(pontos, raio, mat, raios=None, fechado=False):
    c = bpy.data.curves.new("tubo", "CURVE")
    c.dimensions = "3D"
    c.bevel_depth = raio
    c.bevel_resolution = 3
    c.use_fill_caps = True
    s = c.splines.new("POLY")
    s.points.add(len(pontos) - 1)
    for i, p in enumerate(pontos):
        s.points[i].co = (*p, 1)
        s.points[i].radius = raios[i] if raios else 1.0
    s.use_cyclic_u = fechado
    s.use_smooth = True
    c.materials.append(mat)
    return junta(bpy.data.objects.new("tubo", c))


def fotografar():
    arq = os.path.join(bpy.app.tempdir, "icone.png")
    bpy.context.scene.render.filepath = arq
    bpy.ops.render.render(write_still=True)
    return Image.open(arq).convert("RGBA")


def trazer(arq):
    """O modelo do jogo em pé (Y para cima, como na Godot), com o meio na origem. Devolve [pai, malhas, tamanho]."""
    bpy.ops.import_scene.gltf(filepath=TRIPO % arq)
    novos = list(bpy.context.selected_objects)
    bpy.context.view_layer.update()
    malhas = [o for o in novos if o.type == "MESH"]
    # do Z para cima do Blender para o Y para cima da folha
    em_pe = Matrix.Rotation(-math.pi / 2, 4, "X")
    pai = junta(bpy.data.objects.new("pai", None))
    for o in malhas:
        o.data.transform(em_pe @ o.matrix_world)
        o.parent = None
        o.matrix_world = Matrix.Identity(4)
    v = np.concatenate([np.array([p.co for p in o.data.vertices]) for o in malhas])
    meio = Vector((v.min(0) + v.max(0)) / 2)
    for o in malhas:
        o.data.transform(Matrix.Translation(-meio))
        o.parent = pai
        for m in o.data.materials:
            p = m.node_tree.nodes.get("Principled BSDF") if m and m.use_nodes else None
            if p:
                for nome, valor in [("Metallic", 0.12), ("Roughness", 0.75)]:
                    for liga in list(p.inputs[nome].links):
                        m.node_tree.links.remove(liga)
                    p.inputs[nome].default_value = valor
    return pai, malhas, v.max(0) - v.min(0)


def ganho(malhas, vezes, soma=(0, 0, 0), acende=0.0):
    """Clareia a pintura do modelo, para ler no fundo escuro; `acende` faz brilhar o que nela é laranja de brasa."""
    for m in {m for o in malhas for m in o.data.materials if m}:
        nt = m.node_tree
        p = nt.nodes["Principled BSDF"]
        if not p.inputs["Base Color"].links:
            continue
        de = p.inputs["Base Color"].links[0].from_socket
        mu = nt.nodes.new("ShaderNodeVectorMath")
        mu.operation = "MULTIPLY_ADD"
        mu.inputs[1].default_value = vezes
        mu.inputs[2].default_value = soma
        nt.links.new(de, mu.inputs[0])
        nt.links.new(mu.outputs[0], p.inputs["Base Color"])
        if acende > 0.0:
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            conta = nt.nodes.new("ShaderNodeMath")
            conta.operation = "SUBTRACT"
            nt.links.new(de, sep.inputs[0])
            nt.links.new(sep.outputs[0], conta.inputs[0])
            nt.links.new(sep.outputs[2], conta.inputs[1])
            forca = nt.nodes.new("ShaderNodeMath")
            forca.operation = "MULTIPLY"
            forca.inputs[1].default_value = acende
            nt.links.new(conta.outputs[0], forca.inputs[0])
            nt.links.new(forca.outputs[0], p.inputs["Emission Strength"])
            p.inputs["Emission Color"].default_value = (1.0, 0.3, 0.05, 1)


# ------------------------------------------------------------------ armas

def arma(nome):
    gira, inclina, gordo = ARMAS[nome]
    pai, malhas, tam = trazer("arm_" + nome)
    pai.matrix_world = Matrix.Rotation(math.radians(-45), 4, "Z") @ Matrix.Rotation(math.radians(inclina), 4, "X") \
        @ Matrix.Rotation(math.radians(gira), 4, "Y") @ Matrix.Diagonal((gordo, 1, gordo, 1)) @ Matrix.Scale(1.9 / max(tam), 4)


def armadura(nome):
    """O peitoral do kit, de frente, um nada virado para mostrar o volume."""
    clareia, brasa = ARMADURAS[nome]
    pai, malhas, _tam = trazer("kit_" + nome)
    peito = next(o for o in malhas if o.name.split(".")[0] == "peitoral")
    for o in malhas:
        o.hide_render = o is not peito
    ganho([peito], (clareia, clareia, clareia), (0.004, 0.004, 0.004), brasa)
    v = pontos(peito)
    meio, tam = (v.min(0) + v.max(0)) / 2, v.max(0) - v.min(0)
    pai.matrix_world = Matrix.Rotation(math.radians(14), 4, "X") @ Matrix.Rotation(math.radians(-16), 4, "Y") \
        @ Matrix.Scale(1.8 / max(tam), 4) @ Matrix.Translation(-Vector(meio))


# ------------------------------------------------------------------ materiais

def la():
    """Novelo: voltas de fio em seis rumos, cada rumo um pouco mais por fora, e a ponta solta."""
    fio = material("la", (0.66, 0.53, 0.35), 0.95, brilho=0.05, manchas=[(0.44, 0.32, 0.18), 5.0, 0.9])
    rumos = [(0.1, 0.2, 1.0), (1.0, 0.25, 0.2), (0.35, 1.0, 0.35), (0.75, -0.6, 0.45), (-0.55, 0.62, 0.6), (0.62, 0.7, 0.42)]
    for k, eixo in enumerate(rumos):
        z = Vector(eixo).normalized()
        x = z.orthogonal().normalized()
        y = z.cross(x)
        r = 0.62 + 0.032 * k
        voltas = 9 - k
        for i in range(voltas):
            d = (i - (voltas - 1) / 2) * 0.118
            if abs(d) >= r * 0.96:
                continue
            anel = math.sqrt(r * r - d * d)
            tubo([x * math.cos(a) * anel + y * math.sin(a) * anel + z * (d + 0.02 * math.sin(3 * a + i)) for a in np.linspace(0, math.tau, 72, endpoint=False)],
                0.066, fio, fechado=True)
    ponta = [Vector((0.2 + 0.62 * t, -0.62 - 0.2 * math.sin(t * 4.4) - 0.04 * t, 0.36 - 0.2 * t)) for t in np.linspace(0, 1, 40)]
    tubo(ponta, 0.06, fio)


## Pele aberta (metade direita, do pescoço ao rabo): a mesma forma dos orbes de couro e de pele no chão.
MEIA_PELE = [(0.0, 0.76), (0.2, 0.71), (0.27, 0.55), (0.48, 0.6), (0.74, 0.64), (0.82, 0.47), (0.66, 0.31), (0.55, 0.12), (0.54, -0.1),
    (0.62, -0.26), (0.82, -0.42), (0.79, -0.63), (0.57, -0.63), (0.38, -0.54), (0.16, -0.6), (0.06, -0.85), (0.0, -0.87)]
PELE = MEIA_PELE + [(-x, y) for x, y in MEIA_PELE[-2:0:-1]]


def contorno(torto=0.0):
    """O contorno da pele em pontos miúdos (Catmull-Rom); `torto` tira a simetria, para não parecer molde."""
    random.seed(9)
    base = [Vector((x + random.uniform(-torto, torto), y + random.uniform(-torto, torto))) for x, y in PELE]
    n = len(base)
    r = []
    for i in range(n):
        a, b, c, d = base[i - 1], base[i], base[(i + 1) % n], base[(i + 2) % n]
        for t in np.linspace(0, 1, 10, endpoint=False):
            r.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return r


def chapa(borda, grosso, mat, passo):
    """Folha com a borda dada, em malha fina e uniforme, pronta para ondular."""
    c = bpy.data.curves.new("chapa", "CURVE")
    c.dimensions = "2D"
    c.fill_mode = "BOTH"
    c.extrude = grosso
    c.bevel_depth = grosso * 0.6
    s = c.splines.new("POLY")
    s.points.add(len(borda) - 1)
    for i, p in enumerate(borda):
        s.points[i].co = (p[0], p[1], 0, 1)
    s.use_cyclic_u = True
    o = junta(bpy.data.objects.new("chapa", c))
    re = o.modifiers.new("fina", "REMESH")
    re.mode = "VOXEL"
    re.voxel_size = passo
    bpy.context.view_layer.update()
    m = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o)
    m.materials.clear()
    m.materials.append(mat)
    m.polygons.foreach_set("use_smooth", [True] * len(m.polygons))
    return junta(bpy.data.objects.new("chapa", m))


def pontos(o):
    v = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get("co", v)
    return v.reshape(-1, 3)


def por_pontos(o, v):
    o.data.vertices.foreach_set("co", v.reshape(-1))
    o.data.update()


def couro():
    """Couro curtido: a pele aberta, com uma pata dobrada mostrando o avesso claro e a costura na beirada."""
    flor = material("couro", (0.46, 0.19, 0.07), 0.55, brilho=0.4, manchas=[(0.2, 0.07, 0.028), 2.6, 0.3])
    avesso = material("avesso", (0.78, 0.53, 0.31), 0.95, brilho=0.1, manchas=[(0.6, 0.36, 0.19), 5.0, 0.4])
    linha = material("linha", (0.9, 0.72, 0.46), 0.9)
    borda = contorno(0.035)
    o = chapa(borda, 0.018, flor, 0.016)
    o.data.materials.append(avesso)
    for p in o.data.polygons:
        if p.normal.z < -0.3:
            p.material_index = 1

    def ondula(v):
        """As ondas da pele e a dobra: passando da linha, ela enrola num rolinho e volta por cima."""
        x, y, z = v[:, 0], v[:, 1], v[:, 2]
        z = z + 0.075 * np.sin(4.2 * x + 2.3 * y + 0.4) + 0.05 * np.sin(6.5 * y - 3.0 * x) + 0.2 * (np.abs(x) ** 2.2 + 0.7 * np.abs(y) ** 2.2)
        para = np.array([0.78, 0.62])
        s = x * para[0] + y * para[1] - 0.66
        r = 0.07
        ang = np.clip(s / r, 0, math.pi)
        anda = np.where(s > 0, np.sin(ang) * r - np.maximum(s - math.pi * r, 0), s)
        fora = s > 0
        base = z.copy()
        z = np.where(fora, base * np.cos(ang) + (1 - np.cos(ang)) * (r + base.max() * 0.5), base)
        return np.stack([x + (anda - s) * para[0], y + (anda - s) * para[1], z], axis=1)

    por_pontos(o, ondula(pontos(o)))
    n = len(borda)
    dentro = []
    for i in range(n):
        d = (borda[(i + 3) % n] - borda[i - 3]).normalized()
        dentro.append(borda[i] + Vector((d.y, -d.x)) * 0.075)
    for i in range(0, n - 2, 4):
        trecho = np.array([[*dentro[i], 0.034], [*((dentro[i] + dentro[i + 2]) / 2), 0.05], [*dentro[i + 2], 0.034]])
        if (trecho[:, 0] * 0.78 + trecho[:, 1] * 0.62).max() < 0.6:
            tubo(ondula(trecho), 0.015, linha)
    for q in list(bpy.context.scene.collection.objects):
        if q.type in ("MESH", "CURVE"):
            q.matrix_world = Matrix.Rotation(math.radians(9), 4, "Z") @ Matrix.Rotation(math.radians(-14), 4, "X")


def pele_neve():
    """Pele de cabra-da-neve: a pele aberta coberta de tufos brancos, do lombo para as beiradas."""
    avesso = material("avesso", (0.6, 0.38, 0.22), 0.95)
    pelo = material("pelo", (1, 1, 1), 0.95, brilho=0.05)
    cor = pelo.node_tree.nodes.new("ShaderNodeVertexColor")
    cor.layer_name = "cor"
    pelo.node_tree.links.new(cor.outputs["Color"], pelo.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    borda = [p * 0.9 for p in contorno(0.02)]

    def alto(x, y):
        return 0.24 * math.exp(-(x / 0.36) ** 2) + 0.05

    o = chapa([p * 1.05 for p in borda], 0.03, avesso, 0.02)
    v = pontos(o)
    v[:, 2] += [alto(x, y) - 0.05 for x, y in v[:, :2]]
    por_pontos(o, v)
    mapa = Image.new("L", (400, 400))
    ImageDraw.Draw(mapa).polygon([(200 + p.x * 200, 200 - p.y * 200) for p in borda], fill=255)
    verts, faces, cores = [], [], []
    passo = 0.06
    for i in range(-20, 21):
        for j in range(-20, 21):
            x, y = i * passo + random.uniform(-0.6, 0.6) * passo, (j + 0.5 * (i % 2)) * passo + random.uniform(-0.6, 0.6) * passo
            if max(abs(x), abs(y)) > 0.98 or mapa.getpixel((int(200 + x * 200), int(200 - y * 200))) == 0:
                continue
            rumo = math.atan2(y * 0.7 - 0.5, x * 1.3 + random.uniform(-0.1, 0.1)) + random.uniform(-0.3, 0.3)
            curva = random.uniform(-0.7, 0.7)
            comp, larg = random.uniform(0.22, 0.32), random.uniform(0.045, 0.075)
            tom = random.uniform(-0.07, 0.05) - 0.16 * math.exp(-(x / 0.11) ** 2)  # o lombo é mais escuro
            px, py, z0, k = x, y, alto(x, y), len(verts)
            for t in np.linspace(0, 1, 6):
                a = rumo + curva * t
                w = larg * (1 - t ** 1.7) * (0.65 + 0.35 * min(1.0, t * 4))
                z = z0 * (1 - 0.35 * t) + 0.07 * math.sin(math.pi * min(1.0, t * 1.1)) + 0.02 * random.random()
                lado = (-math.sin(a) * w, math.cos(a) * w)
                verts += [(px + lado[0], py + lado[1], z - w * 0.7), (px, py, z + w * 0.25), (px - lado[0], py - lado[1], z - w * 0.7)]
                m = min(1.0, t * 1.5)
                cores += [(0.33 + 0.55 * m + tom, 0.43 + 0.48 * m + tom, 0.6 + 0.36 * m + tom, 1)] * 3
                px += math.cos(a) * comp / 5
                py += math.sin(a) * comp / 5
            for f in range(5):
                b = k + f * 3
                faces += [(b, b + 1, b + 4, b + 3), (b + 1, b + 2, b + 5, b + 4)]
    m = bpy.data.meshes.new("tufos")
    m.from_pydata(verts, [], faces)
    at = m.color_attributes.new("cor", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.array(cores, dtype=np.float32).reshape(-1))
    m.materials.append(pelo)
    q = junta(bpy.data.objects.new("tufos", m))
    for p in (o, q):
        p.matrix_world = Matrix.Rotation(math.radians(-7), 4, "Z") @ Matrix.Rotation(math.radians(-8), 4, "X")


def junco():
    """O junco do charco (nat_junco), apertado num feixe com corda."""
    pai, malhas, tam = trazer("nat_junco")
    for o in malhas:
        v = pontos(o)
        alt = (v[:, 1] + tam[1] / 2) / tam[1]
        aperta = 0.5 + 0.75 * np.clip(np.abs(alt - 0.24) / 0.5, 0, 1) ** 1.2
        v[:, 0] *= aperta
        v[:, 2] *= aperta
        por_pontos(o, v)
    ganho(malhas, (1.3, 1.3, 1.3))
    corda = material("corda", (0.62, 0.42, 0.2), 0.95, brilho=0.1, manchas=[(0.4, 0.24, 0.1), 14.0, 0.8])
    e = 1.86
    for i in range(3):
        y = (-0.5 + 0.2 + 0.042 * i) * e
        tubo([Vector((math.cos(a) * 0.27, y + 0.02 * math.sin(a), math.sin(a) * 0.27)) for a in np.linspace(0, math.tau, 48, endpoint=False)], 0.042, corda, fechado=True)
    pai.matrix_world = Matrix.Scale(e / tam[1], 4)
    giro = Matrix.Rotation(math.radians(-14), 4, "Z") @ Matrix.Rotation(math.radians(8), 4, "X")
    for o in bpy.context.scene.collection.objects:
        if o.type in ("EMPTY", "CURVE"):
            o.matrix_world = giro @ o.matrix_world


def seiva_lodo():
    """Seiva grossa e verde que escorre de uma raiz cortada."""
    random.seed(4)
    casca = material("casca", (0.2, 0.12, 0.06), 0.95, brilho=0.1, manchas=[(0.09, 0.05, 0.03), 7.0, 1.0])
    miolo = material("miolo", (0.55, 0.38, 0.2), 0.9)
    seiva = material("seiva", (0.2, 0.25, 0.022), 0.3, brilho=0.45, dentro=(0.6, 0.8, 0.08), fundo=0.12, manchas=[(0.085, 0.1, 0.012), 3.4, 0.0])
    raiz = [Vector((-0.86 + 1.66 * t, 0.56 + 0.16 * math.sin(t * 4.2), 0.03 * math.sin(t * 9.0))) for t in np.linspace(0, 1, 40)]
    tubo(raiz, 0.19, casca, [1.0 + 0.1 * math.sin(i * 0.9) - 0.12 * i / 40 for i in range(40)])
    fim, antes = raiz[-1], raiz[-3]
    d = (fim - antes).normalized()
    tubo([fim, fim + d * 0.015], 0.15, miolo)
    bolas = bpy.data.metaballs.new("seiva")
    bolas.resolution = bolas.render_resolution = 0.035
    bolas.threshold = 0.35
    o = junta(bpy.data.objects.new("seiva", bolas))
    bolas.materials.append(seiva)

    def bola(x, y, z, r):
        e = bolas.elements.new()
        e.co = (x, y, z)
        e.radius = r * 1.5

    for t in np.linspace(0, 1, 9):  # a capa por cima da raiz
        bola(-0.44 + 0.86 * t, 0.66 - 0.05 * t, 0.13, 0.17 - 0.05 * abs(t - 0.5))
    for t in np.linspace(0, 1, 10):  # a gota grande
        bola(0.02, 0.5 - 0.92 * t, 0.12, 0.12 + 0.27 * t ** 1.9)
    for x, ate, r in [(-0.42, 0.02, 0.1), (0.42, 0.14, 0.085)]:
        for t in np.linspace(0, 1, 8):
            bola(x, 0.56 + (ate - 0.56) * t, 0.12, 0.075 + r * t ** 2.4 * 0.8)
    clara = material("bolha", (0.5, 0.58, 0.12), 0.3, brilho=0.5)
    for x, y, z, r in [(-0.12, -0.5, 0.44, 0.045), (0.1, -0.33, 0.45, 0.03), (0.16, -0.56, 0.42, 0.036)]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=(x, y, z))
        bpy.context.object.data.materials.append(clara)
        bpy.ops.object.shade_smooth()


def enguia():
    """A Enguia-Brasa da pesca (bic_enguia), de cima e um pouco de lado, com as rachas de brasa acesas."""
    pai, malhas, tam = trazer("bic_enguia")
    ganho(malhas, (1.5, 2.0, 1.7), (0.012, 0.03, 0.026), 3.0)
    for o in malhas:
        # mais gorda que o real, para ler pequeno; solda antes, senão ela abre nas costuras
        b = bmesh.new()
        b.from_mesh(o.data)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=0.0005)
        b.to_mesh(o.data)
        b.free()
        gorda = o.modifiers.new("gorda", "DISPLACE")
        gorda.mid_level = 0.0
        gorda.strength = 0.03
    pai.matrix_world = Matrix.Rotation(math.radians(58), 4, "X") @ Matrix.Scale(1.8 / max(tam), 4)
    # o olho aceso, na cabeça (a ponta rombuda, embaixo à direita): é ele que diz que o S é um bicho
    bpy.context.view_layer.update()
    v = np.array([o.matrix_world @ q.co for o in malhas for q in o.data.vertices])
    focinho = v[v[:, 0] > 0.15][:, 1].min()
    perto = v[(v[:, 0] > 0.15) & (v[:, 1] < focinho + 0.24) & (v[:, 1] > focinho + 0.17)]
    olho = perto[perto[:, 2].argmax()] + (-0.01, 0, 0.03)
    for raio, dz, cor in [(0.07, 0.0, (1.0, 0.5, 0.06)), (0.034, 0.06, (0.01, 0.005, 0.005))]:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=raio, location=olho + (0, 0, dz))
        aceso = material("olho", cor, 0.5)
        aceso.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (*cor, 1)
        aceso.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.0
        bpy.context.object.data.materials.append(aceso)


MATERIAIS = {"la": la, "couro": couro, "pele_neve": pele_neve, "junco": junco, "seiva_lodo": seiva_lodo, "enguia": enguia}


# ------------------------------------------------------------------ comidas

def torno(perfil, mat, lados=56, onda=0.0):
    """Peça redonda: `perfil` = [(raio, altura)], girado em volta do eixo de pé. `onda` franze a beirada."""
    v, f = [], []
    for r, y in perfil:
        for k in range(lados):
            a = math.tau * k / lados
            fr = onda * math.sin(a * 11) * max(0.0, r - 0.6)
            v.append((math.cos(a) * r * (1 + fr), y + fr * 0.6, math.sin(a) * r * (1 + fr)))
    for i in range(len(perfil) - 1):
        for k in range(lados):
            q = (k + 1) % lados
            f.append((i * lados + k, (i + 1) * lados + k, (i + 1) * lados + q, i * lados + q))
    m = bpy.data.meshes.new("torno")
    m.from_pydata(v, [], f)
    m.polygons.foreach_set("use_smooth", [True] * len(f))
    m.materials.append(mat)
    return junta(bpy.data.objects.new("torno", m))


def bicho(arq, comp, onde, giro, tinta):
    """Peixe do jogo dentro do prato: comprimento, lugar, giros (graus em X, Y, Z) e a tinta por cima da pintura."""
    pai, malhas, tam = trazer(arq)
    ganho(malhas, tinta)
    gira = Matrix.Identity(4)
    for eixo, g in zip("XYZ", giro):
        gira = Matrix.Rotation(math.radians(g), 4, eixo) @ gira
    pai.matrix_world = Matrix.Translation(onde) @ gira @ Matrix.Scale(comp / max(tam), 4)


def cubo(onde, lado, giro, mat):
    bpy.ops.mesh.primitive_cube_add(size=lado, location=onde, rotation=[math.radians(g) for g in giro])
    o = bpy.context.object
    q = o.modifiers.new("quina", "BEVEL")
    q.width = lado * 0.09
    q.segments = 2
    o.data.materials.append(mat)


def inclina(graus, z=0.0):
    """Vira o prato todo para a câmera, para ver o que tem dentro."""
    m = Matrix.Rotation(math.radians(z), 4, "Z") @ Matrix.Rotation(math.radians(graus), 4, "X")
    bpy.context.view_layer.update()
    for o in bpy.context.scene.collection.objects:
        if o.parent is None and o.type in ("MESH", "CURVE", "EMPTY"):
            o.matrix_world = m @ o.matrix_world


def caldo():
    """Caldo de Névoa: tigela de madeira, caldo claro e a sardela saindo dele."""
    madeira = material("madeira", (0.42, 0.21, 0.09), 0.8, manchas=[(0.24, 0.11, 0.045), 4.0, 0.5])
    torno([(0, -0.5), (0.36, -0.5), (0.4, -0.42), (0.7, -0.12), (0.86, 0.22), (0.88, 0.3), (0.8, 0.31), (0.74, 0.2), (0.6, 0.0)], madeira)
    torno([(0.0, 0.17), (0.76, 0.17)], material("caldo", (0.5, 0.66, 0.62), 0.35, manchas=[(0.32, 0.5, 0.5), 2.5, 0.0]))
    bicho("bic_sardela", 1.15, (0.02, 0.26, 0.02), (0, 24, 20), (0.8, 0.95, 1.05))
    folha = material("folha", (0.2, 0.42, 0.08), 0.8)
    for x, z in [(-0.36, 0.42), (0.3, 0.46), (0.5, 0.1), (-0.1, 0.56)]:
        cubo((x, 0.19, z), 0.1, (5, 40 * x * 9, 0), folha)
    inclina(38)


def espeto():
    """Espeto Salgado: a sardela assada no espeto, com o sal por cima."""
    tubo([(-1.12, 0.0, 0.0), (1.12, 0.0, 0.0)], 0.038, material("vara", (0.55, 0.36, 0.17), 0.9))
    bicho("bic_sardela", 1.78, (0, 0, 0), (0, 0, 0), (1.05, 0.66, 0.32))
    sal = material("sal", (0.95, 0.93, 0.9), 0.6)
    random.seed(3)
    for i in range(16):
        cubo((random.uniform(-0.6, 0.34), random.uniform(-0.1, 0.2), 0.29), random.uniform(0.035, 0.06), (random.uniform(0, 90), random.uniform(0, 90), 0), sal)
    inclina(6, 40)


def torta():
    """Torta de Enguia-Brasa: massa dourada, recheio de brasa e a enguia por cima."""
    massa = material("massa", (0.74, 0.44, 0.15), 0.85, manchas=[(0.5, 0.24, 0.07), 3.5, 0.4])
    torno([(0, -0.34), (0.62, -0.34), (0.8, 0.02), (0.92, 0.08), (0.92, 0.16), (0.82, 0.2), (0.7, 0.14), (0.66, 0.06)], massa, 88, 0.13)
    torno([(0.0, 0.1), (0.72, 0.1)], material("recheio", (0.62, 0.17, 0.03), 0.6, manchas=[(0.36, 0.07, 0.02), 5.0, 0.5]))
    bicho("bic_enguia", 1.12, (0, 0.2, 0), (0, 0, 0), (1.5, 2.0, 1.7))
    inclina(56)


def refresco():
    """Peixe no Gelo: a sardela deitada nos cubos de gelo."""
    gelo = material("gelo", (0.42, 0.66, 0.86), 0.3, brilho=0.5, dentro=(0.3, 0.6, 1.0), fundo=0.15, manchas=[(0.62, 0.82, 0.95), 2.2, 0.0])
    for onde, giro in [((-0.52, -0.3, 0.0), (18, 24, 6)), ((0.02, -0.4, 0.12), (24, -18, -4)), ((0.54, -0.28, 0.0), (12, 40, 10)), ((-0.24, 0.02, -0.4), (20, 10, 0)), ((0.3, 0.04, -0.4), (20, 50, 0))]:
        cubo(onde, 0.56, giro, gelo)
    bicho("bic_sardela", 1.62, (0.0, 0.2, 0.36), (12, 0, 14), (0.75, 0.92, 1.05))


def ensopado():
    """Ensopado de Viagem: panela de ferro com alça, caldo grosso e pedaços de raiz e de peixe."""
    ferro = material("ferro", (0.12, 0.11, 0.12), 0.6, brilho=0.4, manchas=[(0.2, 0.17, 0.16), 5.0, 0.4])
    torno([(0, -0.6), (0.34, -0.6), (0.7, -0.38), (0.84, -0.04), (0.8, 0.2), (0.74, 0.28), (0.84, 0.36), (0.8, 0.41), (0.7, 0.36), (0.66, 0.2)], ferro)
    torno([(0.0, 0.27), (0.74, 0.27)], material("caldo", (0.5, 0.2, 0.05), 0.4, manchas=[(0.32, 0.09, 0.025), 3.0, 0.4]))
    tubo([(math.cos(a) * 0.82, 0.3 + math.sin(a) * 0.62, -0.08) for a in np.linspace(0.05, math.pi - 0.05, 32)], 0.035, ferro)
    raiz = material("raiz", (0.85, 0.36, 0.06), 0.8)
    batata = material("batata", (0.8, 0.62, 0.32), 0.85)
    for onde, lado, mat in [((-0.38, 0.3, 0.2), 0.2, raiz), ((0.12, 0.3, 0.4), 0.22, batata), ((0.42, 0.3, -0.02), 0.19, raiz), ((-0.12, 0.3, -0.22), 0.22, batata), ((-0.42, 0.3, -0.24), 0.15, batata)]:
        cubo(onde, lado, (20, 70 * onde[0], 14), mat)
    bicho("bic_sardela", 0.8, (0.18, 0.4, 0.02), (0, -30, -38), (0.9, 0.8, 0.7))
    inclina(34)


COMIDAS = {"caldo": caldo, "espeto": espeto, "torta": torta, "refresco": refresco, "ensopado": ensopado}


# ------------------------------------------------------------------ pintura

def pincel(im, r=5):
    """Kuwahara: cada ponto toma a média do canto mais liso em volta. A foto vira mancha de tinta, sem borrar a quina."""
    a = np.asarray(im, dtype=np.float32) / 255.0
    peso = a[..., 3]
    cor = a[..., :3] * peso[..., None]
    luz = cor.mean(axis=2)
    n = 2 * r // 2 + 1
    melhor, saida = np.full(peso.shape, np.inf, np.float32), cor.copy()
    m = ndimage.uniform_filter(luz, n)
    var = ndimage.uniform_filter(luz * luz, n) - m * m
    media = np.stack([ndimage.uniform_filter(cor[..., k], n) for k in range(3)] + [ndimage.uniform_filter(peso, n)], axis=2)
    d = r // 2 + 1
    for dy in (-d, d):
        for dx in (-d, d):
            v = np.roll(var, (dy, dx), (0, 1))
            c = np.roll(media, (dy, dx), (0, 1))
            troca = (v < melhor) & (c[..., 3] > 0.5)
            melhor = np.where(troca, v, melhor)
            saida = np.where(troca[..., None], c[..., :3] / np.maximum(c[..., 3:], 0.01) * peso[..., None], saida)
    rgb = saida / np.maximum(peso[..., None], 0.004)
    return np.clip(rgb, 0, 1), peso


def vivo(rgb, cor=1.18, contraste=1.12):
    """Cor e contraste dos ícones pintados: sombra funda, claro limpo."""
    luz = (rgb * [0.3, 0.59, 0.11]).sum(axis=2, keepdims=True)
    rgb = luz + (rgb - luz) * cor
    return np.clip((rgb - 0.42) * contraste + 0.44, 0, 1)


def disco(raio, suave=1.5):
    m = Image.new("L", (LADO * 2, LADO * 2), 0)
    ImageDraw.Draw(m).ellipse((LADO - raio * 2, LADO - raio * 2, LADO + raio * 2, LADO + raio * 2), fill=255)
    return m.resize((LADO, LADO), Image.LANCZOS).filter(ImageFilter.GaussianBlur(suave))


def compor(foto, cabe, halo=None):
    """O desenho por cima do aro de cobre (o do ícone de sal), com contorno escuro e sombra. `cabe` = raio do desenho em
    relação ao vão do aro: 1 encosta no cobre."""
    rgb, peso = pincel(foto)
    peca = Image.fromarray((np.dstack([vivo(rgb), peso]) * 255).astype(np.uint8))
    ys, xs = np.nonzero(peso > 0.5)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    e = cabe * 212 / np.hypot(xs - cx, ys - cy).max()
    novo = peca.resize((round(LADO * e), round(LADO * e)), Image.LANCZOS)
    peca = Image.new("RGBA", (LADO, LADO))
    peca.paste(novo, (round(LADO / 2 - cx * e), round(LADO / 2 - cy * e)))
    folha = Image.open(FOLHA).convert("RGBA")
    aro = folha.crop((1075 - 130, 132 - 130, 1075 + 130, 132 + 130)).resize((LADO, LADO), Image.LANCZOS)
    y, x = np.mgrid[0:LADO, 0:LADO]
    longe = np.clip(np.hypot(x - LADO * 0.46, y - LADO * 0.44) / 230, 0, 1)[..., None]
    chao = np.array([44, 27, 18]) * (1 - longe) + np.array([12, 8, 7]) * longe
    aro.paste(Image.fromarray(chao.astype(np.uint8)), (0, 0), disco(212))
    alfa = peca.getchannel("A")
    if halo:
        brilho = np.asarray(alfa.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(26)), dtype=np.float32)[..., None] / 255
        a = np.asarray(aro, dtype=np.float32).copy()
        a[..., :3] = np.clip(a[..., :3] + np.array(halo) * brilho, 0, 255)
        aro = Image.fromarray(a.astype(np.uint8))
    aro.putalpha(disco(250))
    sombra = Image.new("RGBA", aro.size)
    sombra.paste((0, 0, 0, 200), (12, 16), alfa)
    aro.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(9)))
    risco = Image.new("RGBA", aro.size)
    risco.paste((20, 9, 6, 235), (0, 0), alfa.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5)))
    aro.alpha_composite(risco)
    aro.alpha_composite(peca)
    return aro


def main():
    args = sys.argv[1:]
    pasta = args.pop(0)
    os.makedirs(pasta, exist_ok=True)
    grava = "gravar" in args
    nomes = [a for a in args if a != "gravar"] or list(MATERIAIS) + ["comida_" + c for c in COMIDAS] + ["arma_" + a for a in ARMAS] + ["armadura_" + a for a in ARMADURAS]
    for nome in nomes:
        limpar()
        if nome.startswith("arma_"):
            arma(nome[5:])
            cabe = 1.2  # de ponta a ponta, passando um pouco do cobre
        elif nome.startswith("armadura_"):
            armadura(nome[9:])
            cabe = 1.02
        elif nome.startswith("comida_"):
            COMIDAS[nome[7:]]()
            cabe = 1.0
        else:
            MATERIAIS[nome]()
            cabe = 0.97
        grande = compor(fotografar(), cabe)
        grande.save(os.path.join(pasta, nome + "_grande.png"))
        pequeno = grande.resize((64, 64), Image.LANCZOS)
        pequeno.save(ICONES % nome if grava else os.path.join(pasta, nome + ".png"))
        print("ícone", nome, flush=True)


if __name__ == "__main__":
    main()
