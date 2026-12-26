"""Capa de tecido do jogador: corta, veste e amassa no Blender (modificador Cloth) o pano que o jogo simula ao vivo.

A capa antiga (assets/modelos/tripo/cos_capa.glb) é um sino fechado e duro. Daqui sai a nova, com a mesma arte:
- a gola com o broche, recortada da antiga (rígida, presa às costas) .......... capa_gola.glb
- a pintura das costas, da tira de cobre esquerda à direita, desenrolada ...... capa_pano_cor.jpg
- o molde do pano (setor de anel: 0,55 m na gola e 1,3 m na barra) vestido nos dois corpos com a simulação de
  tecido do Blender: a pose de descanso que o jogo usa para começar ........... capa_molde.json
- as rugas miúdas da simulação fina, num mapa de normais ...................... capa_pano_rugas.png

O movimento no jogo é calculado ao vivo com o mesmo molde (scripts/capa_viva.gd e capa_viva.glsl). "comparar" roda a
corrida e a parada no Blender, com o clipe do jogo, para acertar os números de lá pelos daqui.

Uso (bpy 4.5 por pip): python tools/blender/capa_tecido.py [gola] [pano] [vestir] [comparar] [fotos]
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TRIPO = os.path.join(RAIZ, "assets", "modelos", "tripo")
SAIDA = os.path.join(RAIZ, "assets", "modelos", "capa")
TEMP = os.environ.get("CAPA_TEMP", "/tmp/capa/b")

# Onde a capa antiga fica no jogo (Equipamento.CAPA_*): medida, fecho e inclinação, a partir do osso Spine2.
TAM = (0.66, 1.2)
FECHO = (0.0, 0.34, -0.1)
INCLINA = 0.1
CORPOS = {"m": ("jog_base_masculino.glb", 1.85), "f": ("jog_base_feminino.glb", 1.85 * 0.95)}

# Molde: colunas x linhas da malha que o jogo simula, e quantas vezes mais fina é a do Blender.
COLUNAS, LINHAS, FINO = 29, 31, 4
ABERTURA = math.radians(76)  # a gola segura o pano deste ângulo à esquerda até o mesmo à direita (0 = nuca)
COMPRIMENTO = 1.12
BARRA = 1.6  # largura do pano aberto na barra (m)
FRANZIDO = 1.14  # o pano é mais largo que a gola onde é costurado: daí nascem as dobras


def limpar():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def abrir(caminho):
    antes = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=caminho)
    return [o for o in bpy.context.scene.objects if o not in antes]


# ---------------------------------------------------------------- a capa antiga

class Antiga:
    """Malha e pintura da capa antiga. Eixos do Blender: +X esquerda dele, +Y costas, +Z cima; altura 1."""

    def __init__(self):
        limpar()
        self.obj = [o for o in abrir(os.path.join(TRIPO, "cos_capa.glb")) if o.type == "MESH"][0]
        me = self.obj.data
        me.calc_loop_triangles()
        self.v = [self.obj.matrix_world @ v.co for v in me.vertices]
        self.t = [tuple(t.vertices) for t in me.loop_triangles]
        uv = me.uv_layers[0].data
        self.uv = [[Vector((*uv[l].uv, 0.0)) for l in t.loops] for t in me.loop_triangles]
        self.poli = [t.polygon_index for t in me.loop_triangles]
        self.bvh = BVHTree.FromPolygons([tuple(v) for v in self.v], self.t)
        mat = me.materials[0]
        self.img = {}
        for n in mat.node_tree.nodes:
            if n.type == "TEX_IMAGE":
                usado = "normal" if any(l.to_node.type in ("NORMAL_MAP", "SEPARATE_COLOR") and l.to_node.type == "NORMAL_MAP" for l in n.outputs[0].links) else "cor"
                if usado not in self.img:
                    im = n.image
                    a = np.empty(im.size[0] * im.size[1] * 4, np.float32)
                    im.pixels.foreach_get(a)
                    self.img[usado] = a.reshape(im.size[1], im.size[0], 4)[..., :3]

    def cor(self, tri, ponto, qual="cor"):
        a = self.img[qual]
        p = barycentric_transform(ponto, *[self.v[i] for i in self.t[tri]], *self.uv[tri])
        h, w = a.shape[:2]
        # bilinear
        x, y = min(max(p.x, 0.0), 1.0) * w - 0.5, min(max(p.y, 0.0), 1.0) * h - 0.5
        x0, y0 = int(math.floor(x)), int(math.floor(y))
        fx, fy = x - x0, y - y0
        c = np.zeros(3)
        for dx, dy, k in ((0, 0, (1 - fx) * (1 - fy)), (1, 0, fx * (1 - fy)), (0, 1, (1 - fx) * fy), (1, 1, fx * fy)):
            c += a[min(max(y0 + dy, 0), h - 1), min(max(x0 + dx, 0), w - 1)] * k
        return c

    def fora(self, ang, z):
        """Superfície de fora no ângulo `ang` (0 = costas, + = esquerda) e altura z: (raio, triângulo, ponto)."""
        d = Vector((math.sin(ang), math.cos(ang), 0.0))
        h, _n, k, dist = self.bvh.ray_cast(d + Vector((0, 0, z)), -d, 1.0)
        return (None, -1, None) if h is None else (1.0 - dist, k, h)

    def beira(self, ang):
        """Altura em que a gola de cobre acaba e o pano começa, neste ângulo."""
        z = 0.70
        ultimo = z
        while z < 0.95:
            r, k, p = self.fora(ang, z)
            if r is not None:
                c = self.cor(k, p)
                if c[0] - c[2] > 0.16:  # cobre
                    return z
                ultimo = z
            z += 0.0025
        return ultimo


def cinza(c):
    return max(c) - min(c) < 0.10 and 0.12 < c[1] < 0.62


def para_o_jogo(p):
    """Ponto da capa antiga (eixos do Blender, altura 1) para o espaço do anexo UpperChest do jogo (m: +X esquerda, +Y cima, +Z frente)."""
    ex = TAM[0] / 0.6268310546875
    x, y, z = p[0] * ex, p[2] * TAM[1], -p[1] * TAM[1]
    c, s = math.cos(INCLINA), math.sin(INCLINA)
    return Vector((x, y * c - z * s + FECHO[1] - TAM[1], y * s + z * c + FECHO[2]))


# ---------------------------------------------------------------- o corpo

def osso(arm, nome):
    for b in arm.pose.bones:
        if b.name.split(":")[-1].split("_")[-1] == nome:
            return b
    raise KeyError(nome)


def girar_no_mundo(arm, nome, eixo, graus):
    """Gira o osso (e os filhos) em volta da própria cabeça, num eixo do mundo."""
    b = osso(arm, nome)
    m = arm.matrix_world @ b.matrix
    c = m.to_translation()
    g = Matrix.Translation(c) @ Matrix.Rotation(math.radians(graus), 4, Vector(eixo)) @ Matrix.Translation(-c)
    b.matrix = arm.matrix_world.inverted() @ g @ m
    bpy.context.view_layer.update()


class Corpo:
    """Corpo do jogador na escala do jogo (metros), com a origem no chão. `base`: matriz do anexo UpperChest nesta pose."""

    def __init__(self, sexo):
        limpar()
        arq, alto = CORPOS[sexo]
        novos = abrir(os.path.join(TRIPO, arq))
        self.arm = [o for o in novos if o.type == "ARMATURE"][0]
        self.malha = max([o for o in novos if o.type == "MESH"], key=lambda o: len(o.data.vertices))
        for o in novos:
            if o not in (self.arm, self.malha):
                bpy.data.objects.remove(o)
        zs = [(self.malha.matrix_world @ v.co).z for v in self.malha.data.vertices]
        self.esc = alto / (max(zs) - min(zs))
        raiz = self.arm
        while raiz.parent:
            raiz = raiz.parent
        raiz.scale = raiz.scale * self.esc
        bpy.context.view_layer.update()
        if self.arm.animation_data:
            self.arm.animation_data.action = None
        for b in self.arm.pose.bones:
            b.matrix_basis = Matrix()
        bpy.context.view_layer.update()
        self.repouso = {b.name: (self.arm.matrix_world @ b.matrix) for b in self.arm.pose.bones}

    def bracos_soltos(self):
        """Do A do modelo para os braços ao lado do corpo, um pouco à frente (a capa cai por trás deles)."""
        for lado, s in (("Left", 1), ("Right", -1)):
            girar_no_mundo(self.arm, lado + "Arm", (0, 1, 0), 20 * s)
            girar_no_mundo(self.arm, lado + "Arm", (1, 0, 0), -14)
            girar_no_mundo(self.arm, lado + "ForeArm", (1, 0, 0), -10)

    def anexo(self):
        """Espaço do anexo UpperChest (m, +X esquerda, +Y cima, +Z frente) no mundo do Blender, na pose de agora."""
        b = osso(self.arm, "Spine2")
        agora = (self.arm.matrix_world @ b.matrix)
        rep = self.repouso[b.name]
        eixos = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))).to_4x4()  # jogo -> Blender
        g = (agora.to_3x3().normalized() @ rep.to_3x3().normalized().inverted()).to_4x4()
        return Matrix.Translation(agora.to_translation()) @ g @ eixos


# ---------------------------------------------------------------- o molde

def molde():
    """Pontos do molde aberto na mesa, (LINHAS-1)*FINO+1 x (COLUNAS-1)*FINO+1: setor de anel, em metros."""
    a = Antiga()
    nu, nv = (COLUNAS - 1) * FINO + 1, (LINHAS - 1) * FINO + 1
    # a gola: por dentro da beira de cobre, com 1,5 cm escondido
    ring = []
    for i in range(0, 361):
        ang = -ABERTURA + 2 * ABERTURA * i / 360
        z = a.beira(ang) if abs(ang) < math.radians(88) else 0.85
        r, _k, _p = a.fora(ang, z - 0.012)
        r -= 0.008
        ring.append(para_o_jogo((math.sin(ang) * r, math.cos(ang) * r, z + 0.012)))
    ring = np.array(ring)
    for _ in range(12):  # tira o serrilhado da leitura da pintura
        ring[1:-1] = (ring[:-2] + 2 * ring[1:-1] + ring[2:]) / 4
    passo = np.linalg.norm(np.diff(ring, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(passo)])
    topo = s[-1]
    alvo = np.linspace(0, topo, nu)
    fecho = np.stack([np.interp(alvo, s, ring[:, k]) for k in range(3)], 1)
    topo *= FRANZIDO
    teta = (BARRA - topo) / COMPRIMENTO
    r0 = topo / teta
    plano = np.zeros((nv, nu, 2))
    for j in range(nv):
        r = r0 + COMPRIMENTO * j / (nv - 1)
        t = np.linspace(-teta / 2, teta / 2, nu)
        plano[j, :, 0] = np.sin(t) * r
        plano[j, :, 1] = r0 - np.cos(t) * r
    print("molde: gola %.3f m, barra %.3f m, abertura %.1f graus, r0 %.3f" % (topo, BARRA, math.degrees(teta), r0))
    return fecho, plano


def cone(fecho, plano):
    """O pano pendurado aberto, em volta da gola: de onde a simulação começa (espaço do anexo)."""
    nv, nu = plano.shape[:2]
    p = np.zeros((nv, nu, 3))
    tg = np.gradient(fecho, axis=0)
    fora = np.stack([tg[:, 2], np.zeros(nu), -tg[:, 0]], 1)
    fora /= np.linalg.norm(fora, axis=1)[:, None]
    if fora[nu // 2][2] > 0:
        fora = -fora
    giro = math.asin(min(0.9, (BARRA - np.linalg.norm(np.diff(fecho, axis=0), axis=1).sum()) / COMPRIMENTO / (2 * ABERTURA)))
    for j in range(nv):
        d = COMPRIMENTO * j / (nv - 1)
        p[j] = fecho + fora * math.sin(giro) * d + np.array([0, -math.cos(giro) * d, 0])
    return p


# ---------------------------------------------------------------- a simulação

def fazer_pano(nome, pts, plano):
    """Malha em grade com o formato inicial `pts` (mundo) e o descanso no molde aberto `plano`."""
    nv, nu = plano.shape[:2]
    me = bpy.data.meshes.new(nome)
    faces = [(j * nu + i, j * nu + i + 1, (j + 1) * nu + i + 1, (j + 1) * nu + i) for j in range(nv - 1) for i in range(nu - 1)]
    me.from_pydata([tuple(p) for p in pts.reshape(-1, 3)], [], faces)
    o = bpy.data.objects.new(nome, me)
    bpy.context.scene.collection.objects.link(o)
    o.shape_key_add(name="Basis")
    k = o.shape_key_add(name="molde")
    k.data.foreach_set("co", np.concatenate([plano, np.zeros((nv, nu, 1))], 2).reshape(-1).astype(np.float32))
    k.value = 0.0
    g = o.vertex_groups.new(name="preso")
    g.add(list(range(nu)), 1.0, "REPLACE")
    return o


def por_tecido(o, passos=12, colidir=True):
    """Lã encorpada: não estica, dobra macio."""
    m = o.modifiers.new("Tecido", "CLOTH")
    s, c = m.settings, m.collision_settings
    s.quality = passos
    s.mass = 0.35
    s.air_damping = 1.0
    s.tension_stiffness = s.compression_stiffness = 25
    s.shear_stiffness = 8
    s.bending_stiffness = 0.6
    s.tension_damping = s.compression_damping = s.shear_damping = 10
    s.bending_damping = 0.6
    s.vertex_group_mass = "preso"
    s.pin_stiffness = 1.0
    s.rest_shape_key = o.data.shape_keys.key_blocks["molde"]
    c.use_collision = colidir
    c.collision_quality = 4
    c.distance_min = 0.008
    c.use_self_collision = colidir
    c.self_distance_min = 0.006
    return m


def corpo_solido(corpo, folga=0.022):
    """Cópia parada do corpo (na pose de agora) com colisão; a folga conta a roupa por cima da pele."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(corpo.malha.evaluated_get(dg))
    me.transform(corpo.malha.matrix_world)
    o = bpy.data.objects.new("Corpo", me)
    bpy.context.scene.collection.objects.link(o)
    colisao(o, folga)
    return o


def colisao(o, folga):
    o.modifiers.new("Colisao", "COLLISION")
    o.collision.thickness_outer = folga
    o.collision.thickness_inner = 0.1
    o.collision.damping = 0.4
    o.collision.cloth_friction = 8


def avaliar(o):
    dg = bpy.context.evaluated_depsgraph_get()
    e = o.evaluated_get(dg)
    a = np.empty(len(e.data.vertices) * 3, np.float32)
    e.data.vertices.foreach_get("co", a)
    return a.reshape(-1, 3)


def vestir(sexo, fecho, plano, quadros=110):
    """Pendura o pano no corpo parado e deixa cair. Devolve os pontos no espaço do anexo, (nv, nu, 3)."""
    c = Corpo(sexo)
    c.bracos_soltos()
    ax = c.anexo()
    corpo = corpo_solido(c)
    ini = cone(fecho, plano)
    pts = np.array([ax @ Vector(p) for p in ini.reshape(-1, 3)]).reshape(ini.shape)
    # quase nada de desalinho, para as dobras não nascerem espelhadas
    r = np.random.default_rng(3)
    pts[1:] += r.normal(0, 0.0015, pts[1:].shape)
    pano = fazer_pano("Pano", pts, plano)
    por_tecido(pano)
    c.malha.hide_render = True
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, quadros
    pano.modifiers["Tecido"].point_cache.frame_end = quadros
    for f in range(1, quadros + 1):
        sc.frame_set(f)
    v = avaliar(pano)
    inv = ax.inverted()
    fim = np.array([inv @ Vector(p) for p in v]).reshape(ini.shape)
    return fim, corpo, pano


# ---------------------------------------------------------------- pintura e gola

def pintar(lado=1024):
    """Desenrola a pintura das costas da capa antiga, de uma tira de cobre à outra, no molde (u = largura, v = da gola à barra)."""
    a = Antiga()
    # onde cada tira de cobre acaba, por fora: as beiradas da capa nova
    bordas = {}
    for lado_x in (-1, 1):
        for z in np.linspace(0.12, 0.80, 18):
            g, ultimo = 80.0, 94.0
            while g < 104:
                r, k, p = a.fora(math.radians(g * lado_x), z)
                if r is not None:
                    c = a.cor(k, p)
                    if c[0] - c[2] > 0.16:
                        ultimo = g
                g += 0.25
            bordas.setdefault(lado_x, []).append(ultimo)
    esq, dir_ = [float(np.median(bordas[k])) - 0.4 for k in (1, -1)]
    print("tiras de cobre: %.1f e %.1f graus" % (-dir_, esq))
    img = np.zeros((lado, lado, 3), np.float32)
    nor = np.zeros((lado, lado, 3), np.float32)
    beira = [a.beira(math.radians(min(max(g, -82), 82))) for g in np.linspace(-dir_, esq, 61)]
    beira = np.convolve(np.pad(beira, 4, mode="edge"), np.ones(9) / 9, "valid")
    baixo = 0.022
    for y in range(lado):
        v = (y + 0.5) / lado
        # largura medida pela superfície, para o desenho não espremer nos lados
        gs = np.linspace(-dir_, esq, 241)
        us = np.linspace(0, 1, 241)
        zs = np.interp(us, np.linspace(0, 1, 61), beira) * (1 - v) + baixo * v
        pts = []
        for g, z in zip(gs, zs):
            r, k, p = a.fora(math.radians(g), z)
            pts.append(p if p is not None else (pts[-1] if pts else Vector((0, 0, z))))
        s = np.concatenate([[0], np.cumsum([(pts[i + 1].xy - pts[i].xy).length for i in range(240)])])
        s /= s[-1]
        for x in range(lado):
            u = (x + 0.5) / lado
            g = np.interp(u, s, gs)
            z = float(np.interp(np.interp(u, s, us), np.linspace(0, 1, 61), beira)) * (1 - v) + baixo * v
            r, k, p = a.fora(math.radians(g), z)
            if k >= 0:
                img[y, x] = a.cor(k, p)
            elif x:
                img[y, x] = img[y, x - 1]
    return img


def cortar(v, t, uv, campo):
    """Fica com a parte da malha em que `campo` (um número por vértice) é positivo, cortando os triângulos na linha do zero."""
    nv, nt, nuv, novos = list(v), [], [], {}

    def meio(a, b, ua, ub):
        k = campo[a] / (campo[a] - campo[b])
        ch = (min(a, b), max(a, b))
        if ch not in novos:
            novos[ch] = len(nv)
            nv.append(v[a].lerp(v[b], k))
        return novos[ch], ua.lerp(ub, k)

    for tri, tuv in zip(t, uv):
        pol = []
        for i in range(3):
            a, b, ua, ub = tri[i], tri[(i + 1) % 3], tuv[i], tuv[(i + 1) % 3]
            if campo[a] >= 0:
                pol.append((a, ua))
            if (campo[a] >= 0) != (campo[b] >= 0):
                pol.append(meio(a, b, ua, ub))
        for i in range(1, len(pol) - 1):
            nt.append((pol[0][0], pol[i][0], pol[i + 1][0]))
            nuv.append((pol[0][1], pol[i][1], pol[i + 1][1]))
    return nv, nt, nuv


def fazer_gola(tris=5000, lado=1024):
    """A gola de cobre com o broche, cortada da capa antiga na linha em que ela encosta no pano, já no lugar do jogo."""
    a = Antiga()
    graus = np.arange(-180, 181, 2.0)
    alt = np.array([a.beira(math.radians(g)) for g in graus])
    for lado_x in (-1, 1):  # nas tiras de cobre dos lados a leitura desce pela tira: liga os vizinhos
        no = (graus * lado_x > 80) & (graus * lado_x < 100)
        alt[no] = np.interp(graus[no], graus[~no], alt[~no])
    frente = np.abs(graus) > 128
    alt[~frente] = np.convolve(np.pad(alt, 3, mode="wrap"), np.ones(7) / 7, "valid")[~frente]
    campo = []
    for p in a.v:
        g = math.degrees(math.atan2(p.x, p.y))
        campo.append(p.z - float(np.interp(g, graus, alt)) + 0.004)
    v, t, uv = cortar(a.v, a.t, a.uv, campo)
    # atrás do broche sobra pano cinza: sai o que é cinza e está abaixo da faixa
    ft, fuv = [], []
    for tri, tuv in zip(t, uv):
        c = sum((v[i] for i in tri), Vector()) / 3
        m = sum(tuv, Vector()) / 3
        h, w = a.img["cor"].shape[:2]
        cor = a.img["cor"][min(h - 1, max(0, int(m.y * h))), min(w - 1, max(0, int(m.x * w)))]
        g = abs(math.degrees(math.atan2(c.x, c.y)))
        if g > 135 and c.z < 0.80 and cinza(cor):
            continue
        ft.append(tri)
        fuv.append(tuv)
    usados = sorted({i for tri in ft for i in tri})
    de = {i: k for k, i in enumerate(usados)}
    mat = a.obj.data.materials[0]
    pts = []
    for i in usados:
        g = para_o_jogo(v[i])
        pts.append((g.x, -g.z, g.y))
    me = bpy.data.meshes.new("Gola")
    me.from_pydata(pts, [], [tuple(de[i] for i in tri) for tri in ft])
    lay = me.uv_layers.new(name="velho")
    for f, tuv in zip(me.polygons, fuv):
        for k, l in enumerate(f.loop_indices):
            lay.data[l].uv = tuv[k].xy
    me.materials.append(mat)
    o = bpy.data.objects.new("Gola", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.data.objects.remove(a.obj)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    # solda, tira migalhas soltas e alivia
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0004)
    bpy.ops.object.mode_set(mode="OBJECT")
    tirar_migalhas(o, 60)
    n = len(o.data.polygons)
    if n > tris:
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = tris / n
        bpy.ops.object.modifier_apply(modifier="d")
    for f in o.data.polygons:
        f.use_smooth = True
    # pintura num quadro próprio, menor
    o.data.uv_layers.new(name="novo")
    o.data.uv_layers.active = o.data.uv_layers["novo"]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    imgs = assar(o, mat, lado)
    o.data.uv_layers.remove(o.data.uv_layers["velho"])
    novo = bpy.data.materials.new("gola")
    novo.use_nodes = True
    nt, b = novo.node_tree, novo.node_tree.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.86
    tc = nt.nodes.new("ShaderNodeTexImage")
    tc.image = imgs["cor"]
    nt.links.new(tc.outputs[0], b.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = imgs["normal"]
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(tn.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    o.data.materials.clear()
    o.data.materials.append(novo)
    os.makedirs(SAIDA, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, "capa_gola.glb"), use_selection=True, export_image_format="JPEG", export_jpeg_quality=90, export_yup=True)
    print("gola: %d triângulos" % len(o.data.polygons))
    return o


def tirar_migalhas(o, minimo):
    """Apaga os pedaços soltos com menos de `minimo` faces."""
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    visto, fora = set(), []
    for f in bm.faces:
        if f in visto:
            continue
        fila, ilha = [f], []
        visto.add(f)
        while fila:
            x = fila.pop()
            ilha.append(x)
            for e in x.edges:
                for y in e.link_faces:
                    if y not in visto:
                        visto.add(y)
                        fila.append(y)
        if len(ilha) < minimo:
            fora += ilha
    bmesh.ops.delete(bm, geom=fora, context="FACES")
    bm.to_mesh(o.data)
    bm.free()


def assar(o, mat, lado):
    """Passa a cor e o relevo do material antigo (uv "velho") para o quadro novo (uv ativo)."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 4
    nt = mat.node_tree
    uvn = nt.nodes.new("ShaderNodeUVMap")
    uvn.uv_map = "velho"
    tex_cor = None
    for n in list(nt.nodes):
        if n.type == "TEX_IMAGE":
            nt.links.new(uvn.outputs[0], n.inputs["Vector"])
            if any(l.to_socket.name == "Base Color" for l in n.outputs[0].links) or tex_cor is None:
                tex_cor = n
        if n.type == "NORMAL_MAP":
            n.uv_map = "velho"
    saida = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"][0]
    antes = saida.inputs["Surface"].links[0].from_socket
    r = {}
    for nome in ("cor", "normal"):
        im = bpy.data.images.new("gola_" + nome, lado, lado)
        if nome == "normal":
            im.colorspace_settings.name = "Non-Color"
        alvo = nt.nodes.new("ShaderNodeTexImage")
        alvo.image = im
        nt.nodes.active = alvo
        if nome == "cor":
            em = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(tex_cor.outputs[0], em.inputs[0])
            nt.links.new(em.outputs[0], saida.inputs["Surface"])
            bpy.ops.object.bake(type="EMIT", margin=6)
            nt.links.new(antes, saida.inputs["Surface"])
        else:
            bpy.ops.object.bake(type="NORMAL", margin=6)
        im.pack()
        r[nome] = im
    return r


def exportar():
    """O molde e a pose vestida dos dois corpos, para o jogo. Lê o que "vestir" deixou em TEMP."""
    m = np.load(os.path.join(TEMP, "molde.npz"))
    f = (m["plano"].shape[0] - 1) // (LINHAS - 1)
    d = {"colunas": COLUNAS, "linhas": LINHAS, "comprimento": COMPRIMENTO, "plano": [round(float(x), 5) for x in m["plano"][::f, ::f].reshape(-1)]}
    for sexo in CORPOS:
        v = np.load(os.path.join(TEMP, "vestido_%s.npy" % sexo))
        f = (v.shape[0] - 1) // (LINHAS - 1)
        d[sexo] = [round(float(x), 5) for x in v[::f, ::f].reshape(-1)]
    os.makedirs(SAIDA, exist_ok=True)
    with open(os.path.join(SAIDA, "capa_molde.json"), "w") as arq:
        json.dump(d, arq, separators=(",", ":"))


if __name__ == "__main__":
    os.makedirs(TEMP, exist_ok=True)
    pedidos = sys.argv[1:]
    if "vestir" in pedidos:
        fecho, plano = molde()
        np.savez(os.path.join(TEMP, "molde.npz"), fecho=fecho, plano=plano)
        for sexo in [p for p in pedidos if p in CORPOS] or list(CORPOS):
            fim, corpo, pano = vestir(sexo, fecho, plano)
            np.save(os.path.join(TEMP, "vestido_%s.npy" % sexo), fim)
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TEMP, "vestido_%s.blend" % sexo))
    if "gola" in pedidos:
        o = fazer_gola()
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TEMP, "gola.blend"))
    if "pano" in pedidos:
        os.makedirs(SAIDA, exist_ok=True)
        img = pintar()
        Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(SAIDA, "capa_pano_cor.jpg"), quality=93)
    if "exportar" in pedidos:
        exportar()
