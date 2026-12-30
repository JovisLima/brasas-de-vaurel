"""Capa de tecido do jogador: corta, veste e amassa no Blender (modificador Cloth) o pano que o jogo simula ao vivo.

A capa antiga (assets/modelos/tripo/cos_capa.glb) é um sino fechado e duro. Daqui sai a nova, com a mesma arte:
- a gola com o broche, recortada da antiga (rígida, presa às costas) .......... capa_gola.glb
- a pintura das costas, da tira de cobre esquerda à direita, desenrolada ...... capa_pano_cor.jpg
- o molde do pano (setor de anel: 0,55 m na gola e 1,3 m na barra) vestido nos dois corpos com a simulação de
  tecido do Blender: a pose de descanso que o jogo usa para começar ........... capa_molde.json (e a do guarda)
- as rugas miúdas da simulação fina, num mapa de normais ...................... capa_pano_rugas.png
- o Guarda do Sino sem a capa, que era da mesma malha do corpo, e a pintura dela  guarda_sem_capa.glb, capa_guarda_cor.jpg

O movimento no jogo é calculado ao vivo com o mesmo molde (scripts/capa_viva.gd e capa_viva.glsl).

Uso (bpy 4.5 por pip): python tools/blender/capa_tecido.py [gola] [pano] [corpo_guarda] [vestir [m] [f] [guarda]] [amassar] [rugas] [exportar]
"""
import io
import json
import math
import os
import struct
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
# A gola antiga era para um pescoço mais grosso: quanto ela encolhe em volta dele (largura, altura e fundura), o ponto
# que fica no lugar (altura e fundura, no espaço do anexo) e quanto sobe, para as alças das armaduras passarem por baixo (m). O jogo põe a peça do mesmo jeito (CapaViva.GOLA).
GOLA = (0.83, 0.92, 0.95)
GOLA_MEIO = (0.0, 0.10, 0.03)
GOLA_SOBE = 0.014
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

def fecho_da_gola():
    """Por onde a capa do jogador é presa: por dentro da beira de cobre da gola, com 1,5 cm escondido (espaço do anexo, m)."""
    a = Antiga()
    ring = []
    for i in range(0, 361):
        ang = -ABERTURA + 2 * ABERTURA * i / 360
        z = a.beira(ang) if abs(ang) < math.radians(88) else 0.85
        r, _k, _p = a.fora(ang, z - 0.012)
        r -= 0.008
        ring.append(para_o_jogo((math.sin(ang) * r, math.cos(ang) * r, z + 0.012)))
    ring = (np.array(ring) - GOLA_MEIO) * GOLA + GOLA_MEIO + [0, GOLA_SOBE, 0]
    for _ in range(12):  # tira o serrilhado da leitura da pintura
        ring[1:-1] = (ring[:-2] + 2 * ring[1:-1] + ring[2:]) / 4
    return ring


def molde(ring, comprimento=COMPRIMENTO, barra=BARRA, franzido=FRANZIDO, decote=False):
    """Pontos do fecho e do pano aberto na mesa, (LINHAS-1)*FINO+1 x (COLUNAS-1)*FINO+1: setor de anel, em metros.
    `decote`: o alto do pano é cortado na curva do fecho (que sobe para os ombros), para a barra ficar reta."""
    nu, nv = (COLUNAS - 1) * FINO + 1, (LINHAS - 1) * FINO + 1
    passo = np.linalg.norm(np.diff(ring, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(passo)])
    alvo = np.linspace(0, s[-1], nu)
    fecho = np.stack([np.interp(alvo, s, ring[:, k]) for k in range(3)], 1)
    sobe = (fecho[:, 1] - fecho[nu // 2, 1]).clip(0) if decote else np.zeros(nu)
    topo = np.hypot(np.diff(fecho[:, 0]), np.diff(fecho[:, 2])).sum() if decote else s[-1]
    topo *= franzido
    teta = (barra - topo) / comprimento
    r0 = topo / teta
    plano = np.zeros((nv, nu, 2))
    t = np.linspace(-teta / 2, teta / 2, nu)
    for j in range(nv):
        r = (r0 - sobe) + (comprimento + sobe) * j / (nv - 1)
        plano[j, :, 0] = np.sin(t) * r
        plano[j, :, 1] = r0 - np.cos(t) * r
    print("molde: gola %.3f m, barra %.3f m, abertura %.1f graus, r0 %.3f" % (topo, barra, math.degrees(teta), r0))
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
    fio = np.concatenate([np.zeros((1, nu)), np.cumsum(np.linalg.norm(np.diff(plano, axis=0), axis=2), axis=0)])
    abre = np.linalg.norm(np.diff(plano[-1], axis=0), axis=1).sum() - np.linalg.norm(np.diff(fecho, axis=0), axis=1).sum()
    virada = np.arccos(np.clip(np.dot(fora[0], fora[-1]), -1, 1))  # quanto a gola dá a volta no pescoço
    giro = math.asin(min(0.9, abre / fio.mean(1)[-1] / max(virada, 0.6)))
    for j in range(nv):
        p[j] = fecho + fora * math.sin(giro) * fio[j][:, None]
        p[j, :, 1] -= math.cos(giro) * fio[j]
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


def por_tecido(o, passos=12, nele_mesmo=True):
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
    c.use_collision = True
    c.collision_quality = 4 if nele_mesmo else 2
    c.distance_min = 0.008
    c.use_self_collision = nele_mesmo
    c.self_distance_min = 0.006
    return m


def corpo_solido(corpo, folga=0.030, tris=6000):
    """Cópia parada e aliviada do corpo (na pose de agora) com colisão; a folga conta a roupa por cima da pele."""
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(corpo.malha.evaluated_get(dg))
    me.transform(corpo.malha.matrix_world)
    o = bpy.data.objects.new("Corpo", me)
    bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.modifiers.new("d", "DECIMATE").ratio = min(1.0, tris / max(1, len(me.polygons)))
    bpy.ops.object.modifier_apply(modifier="d")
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


def simular(quem, plano, ini, quadros, dobra=0.6, passos=12, nele_mesmo=True):
    """Solta o pano (pontos `ini`, no espaço do anexo) em cima do corpo parado. Devolve os pontos no fim, (nv, nu, 3)."""
    if quem == "guarda":
        ax = Guarda().por_na_cena()
    else:
        c = Corpo(quem)
        c.bracos_soltos()
        ax = c.anexo()
        corpo_solido(c)
        c.malha.hide_render = True
    pts = np.array([ax @ Vector(p) for p in ini.reshape(-1, 3)]).reshape(ini.shape)
    # quase nada de desalinho, para as dobras não nascerem espelhadas
    r = np.random.default_rng(3)
    pts[1:] += r.normal(0, 0.0015, pts[1:].shape)
    pano = fazer_pano("Pano", pts, plano)
    por_tecido(pano, passos, nele_mesmo).settings.bending_stiffness = dobra
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, quadros
    pano.modifiers["Tecido"].point_cache.frame_end = quadros
    for f in range(1, quadros + 1):
        sc.frame_set(f)
        if f % 10 == 0:
            print("%s: quadro %d de %d" % (quem, f, quadros), flush=True)
    v = avaliar(pano)
    inv = ax.inverted()
    return np.array([inv @ Vector(p) for p in v]).reshape(ini.shape)


def vestir(quem, fecho, plano):
    """O pano cai do cone aberto em volta da gola até assentar no corpo."""
    return simular(quem, plano[::FINO, ::FINO], cone(fecho[::FINO], plano[::FINO, ::FINO]), 110)


def amassar(quem, fecho, plano, grosso):
    """A malha FINO vezes mais fina continua de onde o pano grosso assentou, com dobra mais macia: dela saem as rugas."""
    fino = adensar(adensar(grosso, FINO, 0), FINO, 1)
    fino[0] = fecho
    return simular(quem, plano, fino, 40, 0.12, 6, False)


def adensar(p, vezes, eixo):
    """Curva (Catmull-Rom) que passa pelos pontos, com `vezes` mais pontos no eixo dado."""
    p = np.moveaxis(p, eixo, 0)
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]], [2 * p[-1] - p[-2]]])
    r = []
    for o in range((len(p) - 1) * vezes + 1):
        i, f = divmod(o, vezes)
        f /= vezes
        a, b, c, d = q[i], q[i + 1], q[i + 2], q[min(i + 3, len(q) - 1)]
        r.append(0.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - 3 * c + d - a) * f ** 3))
    return np.moveaxis(np.array(r), 0, eixo)


def alisar(p, vezes, eixo):
    """Curva macia (B-spline) por uma fileira de pontos: a mesma com que o jogo desenha o pano."""
    p = np.moveaxis(p, eixo, 0)
    q = np.concatenate([[2 * p[0] - p[1]], p, [2 * p[-1] - p[-2]]])
    r = []
    for o in range((len(p) - 1) * vezes + 1):
        i = min(o // vezes, len(p) - 2)
        f = o / vezes - i
        w = ((1 - f) ** 3, 4 - 6 * f * f + 3 * f ** 3, 1 + 3 * f + 3 * f * f - 3 * f ** 3, f ** 3)
        r.append(sum(q[i + k] * w[k] for k in range(4)) / 6)
    return np.moveaxis(np.array(r), 0, eixo)


def rugas(fino, lado=512):
    """Mapa de normais com o que a malha fina do Blender tem a mais que a do jogo: as rugas miúdas."""
    # sem o granulado do tamanho da própria malha
    k = np.exp(-0.5 * (np.arange(-4, 5) / 1.5) ** 2)
    k /= k.sum()
    for eixo in (0, 1):
        q = np.moveaxis(fino, eixo, 0)
        q = np.concatenate([2 * q[:1] - q[4:0:-1], q, 2 * q[-1:] - q[-2:-6:-1]])
        fino = np.moveaxis(sum(q[i:len(q) - 8 + i] * k[i] for i in range(9)), 0, eixo)
    liso = alisar(alisar(fino[::FINO, ::FINO], FINO, 0), FINO, 1)

    def base(p):
        t = np.gradient(p, axis=1)
        b = np.gradient(p, axis=0)
        n = np.cross(t, b)
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        t /= np.linalg.norm(t, axis=2, keepdims=True)
        return t, np.cross(n, t), n

    t, b, n = base(liso)
    m = base(fino)[2]
    r = np.stack([(m * k).sum(2) for k in (t, b, n)], 2)
    r[..., 2] = np.maximum(r[..., 2], 0.35)
    # nas pontas a conta do liso não vale: some até a beira
    nv, nu = r.shape[:2]
    beira = np.minimum(np.minimum(np.arange(nu), np.arange(nu)[::-1])[None, :], np.arange(nv)[::-1][:, None]) / (2.0 * FINO)
    r[..., :2] *= np.clip(beira, 0, 1)[..., None]
    r /= np.linalg.norm(r, axis=2, keepdims=True)
    canais = [np.asarray(Image.fromarray(r[..., k].astype(np.float32)).resize((lado, lado), Image.BICUBIC)) for k in range(3)]
    r = np.stack(canais, 2)
    r /= np.linalg.norm(r, axis=2, keepdims=True)
    print("rugas: inclinação média %.1f graus, máxima %.1f" % (np.degrees(np.arccos(np.clip(r[..., 2], -1, 1))).mean(), np.degrees(np.arccos(np.clip(r[..., 2], -1, 1))).max()))
    Image.fromarray(((r * 0.5 + 0.5) * 255 + 0.5).clip(0, 255).astype(np.uint8)).save(os.path.join(SAIDA, "capa_pano_rugas.png"))


# ---------------------------------------------------------------- pintura e gola

def pintar(lado=1024):
    """Desenrola a pintura das costas da capa antiga, de uma tira de cobre à outra, no molde (u = largura, v = da gola à barra)."""
    a = Antiga()

    def macio(x, sigma):
        k = np.exp(-0.5 * (np.arange(-3 * sigma, 3 * sigma + 1) / sigma) ** 2)
        k /= k.sum()
        x = np.pad(x, [(len(k) // 2,) * 2] + [(0, 0)] * (x.ndim - 1), mode="edge")
        return np.apply_along_axis(lambda c: np.convolve(c, k, "valid"), 0, x)

    # onde cada tira de cobre acaba, por fora, em cada altura: as beiradas da capa nova
    alt = np.linspace(0.12, 0.80, 60)
    bordas = {}
    for lado_x in (-1, 1):
        b = []
        for z in alt:
            g, ultimo = 80.0, 94.0
            while g < 104:
                r, k, p = a.fora(math.radians(g * lado_x), z)
                if r is not None:
                    c = a.cor(k, p)
                    if c[0] - c[2] > 0.16:
                        ultimo = g
                g += 0.25
            b.append(ultimo)
        b = np.array([np.median(b[max(0, i - 4):i + 5]) for i in range(len(b))])
        bordas[lado_x] = macio(b, 5) - 0.8
    print("tiras de cobre: %.1f e %.1f graus" % (-bordas[-1].mean(), bordas[1].mean()))
    beira = [a.beira(math.radians(min(max(g, -82), 82))) for g in np.linspace(-94, 94, 61)]
    beira = np.convolve(np.pad(beira, 4, mode="edge"), np.ones(9) / 9, "valid")
    na, baixo = 241, 0.022
    us = np.linspace(0, 1, na)
    # caminho medido pela superfície em cada fileira, para o desenho não espremer nos lados. O das fileiras vizinhas é
    # amaciado: sem isto o desenho saía serrilhado
    gs, cam = np.zeros((lado, na)), np.zeros((lado, na))
    for y in range(lado):
        v = (y + 0.5) / lado
        zs = np.interp(us, np.linspace(0, 1, 61), beira) * (1 - v) + baixo * v
        gs[y] = np.interp(us, [0, 1], [-np.interp(zs[0], alt, bordas[-1]), np.interp(zs[-1], alt, bordas[1])])
        pts = []
        for g, z in zip(gs[y], zs):
            r, k, p = a.fora(math.radians(g), z)
            pts.append(p if p is not None else (pts[-1] if pts else Vector((0, 0, z))))
        cam[y, 1:] = np.cumsum([(pts[i + 1].xy - pts[i].xy).length for i in range(na - 1)])
        cam[y] /= cam[y, -1]
    cam = macio(cam, 40)
    img = np.zeros((lado, lado, 3), np.float32)
    for y in range(lado):
        v = (y + 0.5) / lado
        for x in range(lado):
            u = np.interp((x + 0.5) / lado, cam[y], us)
            z = float(np.interp(u, np.linspace(0, 1, 61), beira)) * (1 - v) + baixo * v
            r, k, p = a.fora(math.radians(np.interp(u, us, gs[y])), z)
            if k >= 0:
                img[y, x] = a.cor(k, p)
            elif y:
                img[y, x] = img[y - 1, x]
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


# ---------------------------------------------------------------- a capa do Guarda do Sino

GUARDA = "npc_vigia_guarda_sino.glb"
ALTO_GUARDA = 1.8  # vigia.gd
# por onde a capa dele é presa, por dentro da barra do capuz e das ombreiras (altura 1, eixos do glTF: x, y cima, z frente)
FECHO_GUARDA = [(-.172, .690, -.055), (-.155, .712, -.078), (-.130, .714, -.093), (-.104, .694, -.104), (-.052, .650, -.114),
                (0.0, .635, -.115), (.052, .650, -.114), (.104, .694, -.104), (.130, .714, -.093), (.155, .712, -.078), (.172, .690, -.055)]


class Guarda:
    """O guarda do Sino, lido direto do .glb: a capa dele é da mesma malha do corpo."""

    def __init__(self):
        with open(os.path.join(TRIPO, GUARDA), "rb") as f:
            d = f.read()
        n = struct.unpack("<I", d[12:16])[0]
        self.j = json.loads(d[20:20 + n])
        self.bin = d[28 + n:]
        prim = self.j["meshes"][0]["primitives"][0]
        self.v = {k: self.ler(i) for k, i in prim["attributes"].items()}
        self.t = self.ler(prim["indices"]).reshape(-1, 3).astype(np.int64)
        b = self.j["bufferViews"][self.j["images"][0]["bufferView"]]
        self.img = np.asarray(Image.open(io.BytesIO(self.bin[b.get("byteOffset", 0):b.get("byteOffset", 0) + b["byteLength"]])).convert("RGB"))
        uv = self.v["TEXCOORD_0"][self.t].mean(1)
        self.cor = self.texel(uv)
        self.p = self.v["POSITION"][self.t].mean(1)

    def ler(self, i):
        a = self.j["accessors"][i]
        b = self.j["bufferViews"][a["bufferView"]]
        tipo = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        ini = b.get("byteOffset", 0) + a.get("byteOffset", 0)
        r = np.frombuffer(self.bin, tipo, a["count"] * c, ini)
        return r.copy() if c == 1 else r.reshape(-1, c).copy()

    def texel(self, uv):
        h, w = self.img.shape[:2]
        return self.img[(uv[:, 1] * h).astype(int) % h, (uv[:, 0] * w).astype(int) % w] / 255.0

    def ilhas(self, faces):
        """Número da ilha de cada face de `faces` (ligadas por canto no mesmo lugar)."""
        q = np.unique(np.round(self.v["POSITION"] * 20000).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)
        pai = np.arange(q.max() + 1)

        def raiz(x):
            while pai[x] != x:
                pai[x] = pai[pai[x]]
                x = pai[x]
            return x

        for a, b, c in q[self.t[faces]]:
            a, b, c = raiz(a), raiz(b), raiz(c)
            pai[b] = a
            pai[raiz(c)] = a
        return np.array([raiz(x) for x in q[self.t[faces][:, 0]]])

    def separar(self):
        """Quais triângulos são da capa: o pano vermelho das costas, da barra do capuz para baixo, por fora e por dentro."""
        x, y, z = self.p.T
        verm = (self.cor[:, 0] > self.cor[:, 1] * 1.55) & (self.cor[:, 2] > self.cor[:, 1] * .9) & (self.cor[:, 0] > .10)
        corte = np.interp(np.abs(x), [0, .052, .104, .130, .16, .2], [.623, .640, .685, .700, .690, .66]) - .003
        tanga = (z > .02) & (np.abs(x) < .15)
        alvo = np.nonzero(verm & (y < corte) & (z < .06) & ~tanga)[0]
        il = self.ilhas(alvo)
        nomes, conta = np.unique(il, return_counts=True)
        capa = np.zeros(len(self.t), bool)
        capa[alvo[np.isin(il, nomes[conta > 400])]] = True
        # o que ficou solto depois do corte (beirada, avesso) sai junto
        fica = np.nonzero(~capa)[0]
        il = self.ilhas(fica)
        nomes, conta = np.unique(il, return_counts=True)
        capa[fica[np.isin(il, nomes[conta < 150])]] = True
        print("capa do guarda: %d de %d triângulos" % (capa.sum(), len(capa)))
        return capa

    def sem_capa(self):
        """Tira a capa e fecha as costas, que por baixo dela eram ocas. Deixa em `v` e `t` só o que o corpo usa."""
        t = self.t[~self.separar()]
        usados, novo = np.unique(t, return_inverse=True)
        v = {k: a[usados] for k, a in self.v.items()}
        t = novo.reshape(-1, 3)
        # as costas: um remendo curvo, da cor da calça, do cinto até dentro do capuz
        x, y, z = self.p.T
        calca = np.nonzero((y > .40) & (y < .48) & (z < 0) & (np.abs(x) < .1) & (self.cor.max(1) < .3))[0]
        meio = np.median(self.cor[calca], axis=0)
        tom = calca[np.argmin(np.abs(self.cor[calca] - meio).sum(1))]
        uv = self.v["TEXCOORD_0"][self.t[tom]].mean(0)
        nomes = [self.j["nodes"][n]["name"].split(":")[-1] for n in self.j["skins"][0]["joints"]]
        px, py = np.meshgrid(np.linspace(-.168, .168, 13), np.linspace(.70, .495, 9))
        pz = np.interp(py, [.495, .55, .60, .66, .70], [-.040, -.072, -.086, -.088, -.072]) + .062 * (np.abs(px) / .168) ** 2.6
        p = np.stack([px, py, pz], 2)
        n = np.cross(np.gradient(p, axis=0), np.gradient(p, axis=1))
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        n *= -np.sign(n[..., 2:3])
        alto = np.clip((py.reshape(-1) - .56) / .08, 0, 1)
        k = len(p.reshape(-1, 3))
        novos = {"POSITION": p.reshape(-1, 3), "NORMAL": n.reshape(-1, 3), "TEXCOORD_0": np.tile(uv, (k, 1)),
                 "JOINTS_0": np.tile([nomes.index("Spine1"), nomes.index("Spine2"), 0, 0], (k, 1)),
                 "WEIGHTS_0": np.stack([1 - alto, alto, alto * 0, alto * 0], 1)}
        base = len(v["POSITION"])
        nv, nu = px.shape
        i = np.array([[a, a + nu, a + 1, a + 1, a + nu, a + nu + 1] for j in range(nv - 1) for a in range(j * nu, j * nu + nu - 1)]).reshape(-1, 3)
        i = i[:, ::-1] if np.cross(p.reshape(-1, 3)[i[0, 1]] - p.reshape(-1, 3)[i[0, 0]], p.reshape(-1, 3)[i[0, 2]] - p.reshape(-1, 3)[i[0, 0]])[2] > 0 else i
        self.v = {k: np.concatenate([a, novos[k].astype(a.dtype)]) for k, a in v.items()}
        self.t = np.concatenate([t, i + base])

    def por_na_cena(self):
        """O corpo sem a capa como colisão, em metros. Devolve a matriz do anexo das costas (osso Spine2)."""
        limpar()
        self.sem_capa()
        # o pano passa por baixo do capuz e das ombreiras: dali para cima só as costas (o remendo, no fim) contam
        conta = (self.v["POSITION"][self.t][:, :, 1].mean(1) < .55) | (np.arange(len(self.t)) >= len(self.t) - 192)
        me = bpy.data.meshes.new("Corpo")
        me.from_pydata([(x * ALTO_GUARDA, -z * ALTO_GUARDA, y * ALTO_GUARDA) for x, y, z in self.v["POSITION"]], [], [tuple(int(i) for i in t) for t in self.t[conta]])
        o = bpy.data.objects.new("Corpo", me)
        bpy.context.scene.collection.objects.link(o)
        colisao(o, 0.02)
        return Matrix.Translation(Vector((self.costas[0], -self.costas[2], self.costas[1]))) @ Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0))).to_4x4()

    @property
    def costas(self):
        """O osso Spine2 na pose de descanso, em metros (x esquerda, y cima, z frente)."""
        s = self.j["skins"][0]
        k = [self.j["nodes"][n]["name"].split(":")[-1] for n in s["joints"]].index("Spine2")
        m = self.ler(s["inverseBindMatrices"])[k].reshape(4, 4).T
        return np.linalg.inv(m)[:3, 3] * ALTO_GUARDA

    def fecho(self):
        p = np.array(FECHO_GUARDA) * ALTO_GUARDA - self.costas
        for _ in range(3):  # curva macia pelos pontos dados
            p = np.concatenate([p[:1], np.stack([p[:-1] * .75 + p[1:] * .25, p[:-1] * .25 + p[1:] * .75], 1).reshape(-1, 3), p[-1:]])
        return p

    def salvar(self, caminho):
        """O corpo sem a capa, com o mesmo esqueleto e sem pintura nem animação: no jogo, só a malha troca."""
        self.sem_capa()
        j = {"asset": {"version": "2.0", "generator": "capa_tecido.py"}, "scene": 0, "scenes": self.j["scenes"], "nodes": self.j["nodes"], "skins": self.j["skins"],
             "accessors": [], "bufferViews": [], "materials": [{"name": "guarda", "doubleSided": True}]}
        dados = b""

        def por(a, tipo, comp, alvo=None):
            nonlocal dados
            dados += b"\0" * (-len(dados) % 4)
            j["bufferViews"].append({"buffer": 0, "byteOffset": len(dados), "byteLength": a.nbytes, **({"target": alvo} if alvo else {})})
            ac = {"bufferView": len(j["bufferViews"]) - 1, "componentType": comp, "count": len(a), "type": tipo}
            if tipo == "VEC3" and alvo:
                ac["min"], ac["max"] = [float(x) for x in a.min(0)], [float(x) for x in a.max(0)]
            j["accessors"].append(ac)
            dados += a.tobytes()
            return len(j["accessors"]) - 1

        tipos = {"POSITION": ("VEC3", 5126), "NORMAL": ("VEC3", 5126), "TEXCOORD_0": ("VEC2", 5126), "JOINTS_0": ("VEC4", 5121), "WEIGHTS_0": ("VEC4", 5126)}
        at = {k: por(self.v[k], *tipos[k], 34962) for k in tipos}
        ix = por(self.t.reshape(-1).astype(np.uint16), "SCALAR", 5123, 34963)
        j["meshes"] = [{"name": "guarda_sem_capa", "primitives": [{"attributes": at, "indices": ix, "material": 0}]}]
        ib = self.ler(self.j["skins"][0]["inverseBindMatrices"])
        j["skins"] = [{**self.j["skins"][0], "inverseBindMatrices": por(ib, "MAT4", 5126)}]
        dados += b"\0" * (-len(dados) % 4)
        j["buffers"] = [{"byteLength": len(dados)}]
        t = json.dumps(j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(caminho, "wb") as f:
            f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(dados)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(dados), 0x004E4942) + dados)
        print("guarda sem a capa: %d triângulos, %d KB" % (len(self.t), os.path.getsize(caminho) // 1024))

    def pintar(self, lado=256):
        """A pintura das costas da capa dele, vista de trás, no pano novo."""
        capa = self.separar()
        p = self.v["POSITION"]
        b = BVHTree.FromPolygons([tuple(q) for q in p], [tuple(int(i) for i in t) for t in self.t[capa]])
        faces = self.t[capa]
        img = np.zeros((lado, lado, 3), np.float32)
        for r in range(lado):
            y = np.interp((r + .5) / lado, [0, 1], [.615, .135])
            meia = np.interp(y, [.13, .3, .5, .615], [.235, .235, .2, .15])
            for c in range(lado):
                x = np.interp((c + .5) / lado, [0, 1], [-meia, meia])
                h, _n, k, _d = b.ray_cast(Vector((x, y, -1)), Vector((0, 0, 1)))
                if h is None:
                    img[r, c] = img[r, c - 1] if c else (img[r - 1, c] if r else 0)
                    continue
                uv = barycentric_transform(h, *[Vector(p[i]) for i in faces[k]], *[Vector((*self.v["TEXCOORD_0"][i], 0)) for i in faces[k]])
                img[r, c] = self.texel(np.array([[uv.x, uv.y]]))[0]
        return img


def exportar():
    """O molde e a pose vestida de cada um, para o jogo. Lê o que "vestir" deixou em TEMP; quem não foi vestido de novo fica como está."""
    with open(os.path.join(SAIDA, "capa_molde.json")) as arq:
        d = json.load(arq)
    d.update({"colunas": COLUNAS, "linhas": LINHAS})
    for quem in list(CORPOS) + ["guarda"]:
        if not os.path.exists(os.path.join(TEMP, "vestido_%s.npy" % quem)):
            continue
        m = np.load(os.path.join(TEMP, "molde_%s.npz" % ("guarda" if quem == "guarda" else "jogador")))
        v = np.load(os.path.join(TEMP, "vestido_%s.npy" % quem))
        d[quem] = {"plano": [round(float(x), 5) for x in m["plano"][::FINO, ::FINO].reshape(-1)], "vestido": [round(float(x), 5) for x in v.reshape(-1)]}
    os.makedirs(SAIDA, exist_ok=True)
    with open(os.path.join(SAIDA, "capa_molde.json"), "w") as arq:
        json.dump(d, arq, separators=(",", ":"))


def molde_de(quem):
    if quem == "guarda":
        fecho, plano = molde(Guarda().fecho(), 0.95, 1.5, 1.12, decote=True)
    else:
        fecho, plano = molde(fecho_da_gola())
    np.savez(os.path.join(TEMP, "molde_%s.npz" % ("guarda" if quem == "guarda" else "jogador")), fecho=fecho, plano=plano)
    return fecho, plano


def salvar_imagem(img, nome):
    Image.fromarray((np.clip(img, 0, 1) * 255 + 0.5).astype(np.uint8)).save(os.path.join(SAIDA, nome), quality=93)


if __name__ == "__main__":
    os.makedirs(TEMP, exist_ok=True)
    os.makedirs(SAIDA, exist_ok=True)
    pedidos = sys.argv[1:]
    todos = list(CORPOS) + ["guarda"]
    quais = [p for p in pedidos if p in todos] or todos
    if "vestir" in pedidos:
        for quem in quais:
            np.save(os.path.join(TEMP, "vestido_%s.npy" % quem), vestir(quem, *molde_de(quem)))
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TEMP, "vestido_%s.blend" % quem))
    if "amassar" in pedidos:
        fecho, plano = molde_de("m")
        np.save(os.path.join(TEMP, "fino_m.npy"), amassar("m", fecho, plano, np.load(os.path.join(TEMP, "vestido_m.npy"))))
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(TEMP, "fino_m.blend"))
    if "rugas" in pedidos:
        rugas(np.load(os.path.join(TEMP, "fino_m.npy")))
    if "gola" in pedidos:
        fazer_gola()
    if "pano" in pedidos:
        salvar_imagem(pintar(), "capa_pano_cor.jpg")
    if "corpo_guarda" in pedidos:
        Guarda().salvar(os.path.join(SAIDA, "guarda_sem_capa.glb"))
        salvar_imagem(Guarda().pintar(), "capa_guarda_cor.jpg")
    if "exportar" in pedidos:
        exportar()
