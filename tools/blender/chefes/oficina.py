# Oficina dos corpos de chefe (corpo_*.py): importar, cortar, pintar, reduzir e assar. Precisa do módulo bpy (pip) e do Pillow.
import math, os, sys, tempfile, time
import bpy
import bmesh  # só existe depois do bpy
import numpy as np
from mathutils import Matrix, Vector, noise
from mathutils.kdtree import KDTree
from PIL import Image

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
from ilhas_uv import desdobrar  # noqa: E402

t0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene


def passo(nome):
    print("  %5.1f s  %s" % (time.time() - t0, nome), flush=True)


def coords(o):
    co = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)


def por_coords(o, co):
    o.data.vertices.foreach_set("co", co.ravel()); o.data.update()


def so(*objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[-1]


def ler(caminho, nome):
    antes = set(cena.objects)
    if caminho.endswith(".obj"):
        bpy.ops.wm.obj_import(filepath=os.path.abspath(caminho), forward_axis="NEGATIVE_Z", up_axis="Y")
    else:
        bpy.ops.import_scene.gltf(filepath=caminho)
    novos = [o for o in cena.objects if o not in antes]
    malhas = [o for o in novos if o.type == "MESH"]
    for o in malhas:
        o.data.transform(o.matrix_world); o.parent = None; o.matrix_world = Matrix.Identity(4)
    for o in novos:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    so(*malhas)
    if len(malhas) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = nome
    return o


def editar(o, *ops):
    so(o)
    bpy.ops.object.mode_set(mode="EDIT")
    for f in ops:
        bpy.ops.mesh.select_all(action="SELECT")
        f()
    bpy.ops.object.mode_set(mode="OBJECT")


def luz_propria(o, imagem=None, cor=(1.0, 1.0, 1.0), satura=1.0, neve=0.0, por_cima=False):
    # material que só mostra a cor (para assar): a textura tingida ou, sem imagem, madeira velha; neve por cima do que olha para cima
    m = bpy.data.materials.new(o.name); m.use_nodes = True
    ns, ls = m.node_tree.nodes, m.node_tree.links

    def no(tipo, **val):
        n = ns.new(tipo)
        for k, v in val.items():
            if k in n.inputs:
                n.inputs[k].default_value = v
            else:
                setattr(n, k, v)
        return n
    lugar = no("ShaderNodeTexCoord")
    if imagem:
        im = no("ShaderNodeTexImage"); im.image = imagem
        saida = im.outputs[0]
    else:
        fibra = no("ShaderNodeMapping"); fibra.inputs["Scale"].default_value = (14, 260, 260)
        ls.new(lugar.outputs["Object"], fibra.inputs[0])
        gr = no("ShaderNodeTexNoise", Scale=1.0, Detail=4.0); ls.new(fibra.outputs[0], gr.inputs["Vector"])
        ra = no("ShaderNodeValToRGB"); ls.new(gr.outputs[0], ra.inputs[0])
        ra.color_ramp.elements[0].position = 0.3; ra.color_ramp.elements[0].color = (0.018, 0.013, 0.010, 1)
        ra.color_ramp.elements[1].position = 0.7; ra.color_ramp.elements[1].color = (0.115, 0.082, 0.060, 1)
        saida = ra.outputs[0]
    hs = no("ShaderNodeHueSaturation", Saturation=satura); ls.new(saida, hs.inputs["Color"])
    ti = no("ShaderNodeMix", data_type="RGBA", blend_type="MULTIPLY")
    ti.inputs[0].default_value = 1.0
    ls.new(hs.outputs[0], ti.inputs[6]); ti.inputs[7].default_value = (*cor, 1)
    saida = ti.outputs[2]
    if neve > 0:
        geo = no("ShaderNodeNewGeometry"); sep = no("ShaderNodeSeparateXYZ"); ls.new(geo.outputs["Normal"], sep.inputs[0])
        ru = no("ShaderNodeTexNoise", Scale=70.0, Detail=5.0); ls.new(lugar.outputs["Object"], ru.inputs["Vector"])
        so1 = no("ShaderNodeMath", operation="MULTIPLY_ADD"); ls.new(ru.outputs[0], so1.inputs[0]); so1.inputs[1].default_value = 0.9
        ls.new(sep.outputs[2], so1.inputs[2])
        fx = no("ShaderNodeMapRange"); ls.new(so1.outputs[0], fx.inputs[0])
        fx.inputs[1].default_value = 1.32 - 0.4 * neve; fx.inputs[2].default_value = 1.47 - 0.4 * neve
        mi = no("ShaderNodeMix", data_type="RGBA"); ls.new(fx.outputs[0], mi.inputs[0]); ls.new(saida, mi.inputs[6])
        mi.inputs[7].default_value = (0.50, 0.58, 0.68, 1)
        saida = mi.outputs[2]
    if por_cima:  # pintura feita ponto a ponto (pintar): cor e quanto ela cobre
        at = no("ShaderNodeAttribute"); at.attribute_name = "por_cima"
        mi = no("ShaderNodeMix", data_type="RGBA"); ls.new(at.outputs["Alpha"], mi.inputs[0]); ls.new(saida, mi.inputs[6]); ls.new(at.outputs["Color"], mi.inputs[7])
        saida = mi.outputs[2]
    em = no("ShaderNodeEmission", name="luz"); ls.new(saida, em.inputs[0])
    ls.new(em.outputs[0], ns["Material Output"].inputs[0])
    m.cycles.emission_sampling = "NONE"
    o.data.materials.clear(); o.data.materials.append(m)


def cor_de(o):  # a imagem de cor do material que veio no .glb
    for m in o.data.materials:
        b = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if b and b.inputs["Base Color"].links:
            n = b.inputs["Base Color"].links[0].from_node
            while n.type != "TEX_IMAGE":
                n = next(i.links[0].from_node for i in n.inputs if i.links)
            return n.image


def soldar(o):  # o .glb vem aberto nas costuras da UV: sem soldar, a malha leve sai rachada
    editar(o, lambda: bpy.ops.mesh.remove_doubles(threshold=2e-5), lambda: bpy.ops.mesh.normals_make_consistent(inside=False))


def pedra_lisa(o, img):  # um ponto da textura com a cor média da peça e pouco contraste, para tampar cortes
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)[:, :, :3]
    uv = np.empty(len(o.data.loops) * 2); o.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2)[::7] % 1.0
    r = max(4, w // 64)
    ix = np.clip((uv * (w, h)).astype(int), r, (w - r - 1, h - r - 1))
    media = px[ix[:, 1], ix[:, 0]].mean(0)
    nota = [np.abs(px[y - r:y + r, x - r:x + r].reshape(-1, 3).mean(0) - media).sum() + px[y - r:y + r, x - r:x + r].std() * 2 for x, y in ix]
    return uv[int(np.argmin(nota))]


def cortar(o, ponto, normal, tampa_uv=None):  # joga fora o lado da normal; tampa o corte com a cor de um ponto da textura
    bm = bmesh.new(); bm.from_mesh(o.data)
    r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=ponto, plane_no=normal, clear_outer=True)
    if tampa_uv is not None:
        bordas = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        novas = bmesh.ops.triangle_fill(bm, edges=bordas, use_beauty=True)["geom"]
        uv = bm.loops.layers.uv.active
        for f in novas:
            if isinstance(f, bmesh.types.BMFace):
                for l in f.loops:
                    l[uv].uv = (tampa_uv[0] + (l.vert.co.x + l.vert.co.y) * 0.03, tampa_uv[1] + l.vert.co.z * 0.03)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data); bm.free(); o.data.update()


def suave(x, a0, a1):
    t = np.clip((x - a0) / (a1 - a0), 0, 1)
    return t * t * (3 - 2 * t)


def linear(c):  # as cores daqui para baixo são as que se vê na tela
    c = np.asarray(c, float)
    return np.where(c < 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def pintar(o, cor, quanto):
    at = o.data.color_attributes.get("por_cima") or o.data.color_attributes.new("por_cima", "FLOAT_COLOR", "POINT")
    at.data.foreach_set("color", np.concatenate([linear(cor), np.asarray(quanto)[:, None]], 1).astype(np.float32).ravel())


def ruido(p, escala, semente=0.0):
    return np.array([noise.noise(Vector(q) * escala + Vector((semente, semente * 1.7, -semente))) for q in p])


def acaso(*ns):
    s = np.sin(sum(np.asarray(n) * k for n, k in zip(ns, (127.1, 311.7, 74.7)))) * 43758.5453
    return s - np.floor(s)


def claridade(o, img):  # quanto a textura é clara em cada ponto da malha (a neve passa de 0,5)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)[:, :, :3].mean(2)
    uv = np.empty(len(o.data.loops) * 2); o.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2) % 1.0
    v = np.empty(len(o.data.loops), int); o.data.loops.foreach_get("vertex_index", v)
    c = px[np.minimum((uv[:, 1] * h).astype(int), h - 1), np.minimum((uv[:, 0] * w).astype(int), w - 1)]
    return np.bincount(v, c, len(o.data.vertices)) / np.maximum(1, np.bincount(v, minlength=len(o.data.vertices)))


def fogo(t):
    """Cor da brasa dos chefes, de quase apagada (0) a amarela de calor (1)."""
    t = np.clip(t, 0, 1)
    return np.stack([np.interp(t, (0, .3, .65, 1), v) for v in ((.26, .74, .98, 1.0), (.045, .15, .40, .74), (.012, .012, .035, .21))], -1)


def onde_fica(o, lado):
    """Para cada ponto da textura, o lugar dele no corpo (-9 fora das peças)."""
    m = bpy.data.materials.new("lugar"); m.use_nodes = True
    img = bpy.data.images.new("lugar", lado, lado, alpha=False, float_buffer=True); img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.full(lado * lado * 4, -9, np.float32))
    n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n
    o.data.materials.clear(); o.data.materials.append(m)
    cena.render.engine = "CYCLES"; cena.cycles.device = "CPU"; cena.cycles.samples = 1
    so(o); bpy.ops.object.bake(type="POSITION", use_clear=False, margin=3)
    px = np.empty(lado * lado * 4, np.float32); img.pixels.foreach_get(px); bpy.data.images.remove(img)
    return px.reshape(lado, lado, 4)[:, :, :3]


def fechar(bm):
    """Tampa cada buraco da peça com um leque até o meio dele; as faces novas ficam marcadas em "tampa"."""
    tampa = bm.faces.layers.int.get("tampa") or bm.faces.layers.int.new("tampa")
    abertas = {e for e in bm.edges if e.is_boundary}
    while abertas:
        fila, anel = [abertas.pop()], []
        while fila:
            e = fila.pop(); anel.append(e)
            for v in e.verts:
                for f in v.link_edges:
                    if f in abertas:
                        abertas.discard(f); fila.append(f)
        vs = {v for e in anel for v in e.verts}
        c = bm.verts.new(sum((v.co for v in vs), Vector()) / len(vs))
        for e in anel:
            l = e.link_loops[0]
            f = bm.faces.new((l.link_loop_next.vert, l.vert, c)); f[tampa] = 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def beira(o):
    """Distância de cada ponto ao corte mais perto."""
    t = np.zeros(len(o.data.polygons), np.int32); o.data.attributes["tampa"].data.foreach_get("value", t)
    vs = {v for f in np.flatnonzero(t) for v in o.data.polygons[f].vertices}
    arv = KDTree(max(1, len(vs)))
    for v in vs:
        arv.insert(o.data.vertices[v].co, v)
    arv.balance()
    return np.array([arv.find(v.co)[2] or 9 for v in o.data.vertices])


def crescer(o, k, pivo):
    o.data.transform(Matrix.Translation(pivo) @ Matrix.Scale(k, 4) @ Matrix.Translation(-pivo))


def descolar(lista, folga=.0005):
    """Ponto de duas pedras no mesmo lugar (a linha da boca, o pé da verga) prenderia uma na outra: quem exporta junta os pesos dos
    pontos coincidentes. A segunda recua um fio para dentro dela mesma."""
    ja = {}
    for o, n in lista:
        p = coords(o); k = np.round(p / 1e-4).astype(np.int64)
        meio = (p.min(0) + p.max(0)) / 2
        for i, c in enumerate(map(tuple, k)):
            if ja.setdefault(c, n) != n:
                p[i] += (meio - p[i]) / np.linalg.norm(meio - p[i]) * folga
        o.data.vertices.foreach_set("co", p.astype(np.float32).ravel())


def carvao(centro, raio, semente, quente=1.0):
    """Um bloco de brasa: crosta escura e cinza, partida em placas, com o fogo nas frestas."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=6, radius=1.0)
    n = np.array([v.co for v in bm.verts])
    s = semente * 3.7
    forma = 1.0 + 0.30 * ruido(n, 1.1, s) + 0.16 * ruido(n, 2.4, s + 1)
    placa = np.zeros(len(n)); tom = np.zeros(len(n))
    for i, v in enumerate(n):
        q = Vector(v) * 1.45 + Vector((s, -s, s * 0.5)) + noise.noise_vector(Vector(v) * 3.1 + Vector((s, s, s))) * 0.22
        d, onde = noise.voronoi(q)
        placa[i] = d[1] - d[0]
        tom[i] = acaso(*[round(k, 3) for k in onde[0]])
    fresta = 1.0 - suave(placa, 0.015, 0.05 + 0.13 * np.clip(0.5 + ruido(n, 1.3, s + 8) * 1.3, 0, 1))
    forma *= 1.0 + (tom - 0.5) * 0.10 - fresta * 0.10 + ruido(n, 9.0, s) * 0.018
    for v, f in zip(bm.verts, forma):
        v.co = v.co * f * raio
    gira = Matrix.Rotation(semente * 2.1, 3, "Z") @ Matrix.Rotation(semente * 1.3, 3, "X")
    bmesh.ops.transform(bm, verts=bm.verts, matrix=(Matrix.Translation(centro) @ gira.to_4x4() @ Matrix.Diagonal((1.0, 0.8, 1.15, 1))))
    md = bpy.data.meshes.new("carvao"); bm.to_mesh(md); bm.free()
    md.uv_layers.new(name="UVMap")
    o = bpy.data.objects.new("carvao", md); cena.collection.objects.link(o)
    calor = np.clip(quente * (0.70 + 0.9 * ruido(n, 1.5, s + 5)), 0, 1)
    vivo = suave(fresta * (0.55 + 0.6 * calor), 0.30, 0.62)
    miolo = suave(fresta * (0.5 + 0.65 * calor), 0.62, 1.0)
    crosta = np.array([0.085, 0.055, 0.05]) + np.clip(tom * 0.7 + ruido(n, 14, s) * 0.5 - 0.15, 0, 1)[:, None] * np.array([0.20, 0.17, 0.16])
    morno = np.clip(calor * 1.2 - 0.35 + ruido(n, 5.0, s + 2) * 0.6, 0, 1) * (0.35 + 0.65 * fresta)
    crosta = crosta * (1 - morno[:, None] * 0.8) + np.array([0.46, 0.09, 0.02]) * morno[:, None] * 0.8
    fogo = np.array([0.96, 0.34, 0.05]) * (1 - miolo[:, None]) + np.array([1.0, 0.80, 0.42]) * miolo[:, None]
    pintar(o, crosta * (1 - vivo[:, None]) + fogo * vivo[:, None], np.ones(len(n)))
    luz_propria(o, None, por_cima=True)
    return o


def nuvens(h, w, escalas, rng):  # ruído macio em camadas, de 0 a 1; escalas: (células na altura, peso)
    r = np.zeros((h, w))
    for n, peso in escalas:
        g = Image.fromarray(rng.random((n + 3, int(n * w / h) + 3)).astype(np.float32)).resize((w + 2 * w // n, h + 2 * h // n), Image.BICUBIC)
        r += np.asarray(g)[h // n:h // n + h, w // n:w // n + w] * peso
    return (r - r.min()) / (r.max() - r.min())


def tampar(o, uv_ponto):
    """Fecha os buracos da peça com faces da cor de um ponto da textura."""
    bm = bmesh.new(); bm.from_mesh(o.data)
    bordas = [e for e in bm.edges if e.is_boundary]
    novas = bmesh.ops.holes_fill(bm, edges=bordas, sides=0)["faces"] if bordas else []
    novas = bmesh.ops.triangulate(bm, faces=novas)["faces"] if novas else []
    uv = bm.loops.layers.uv.active
    for f in novas:
        for l in f.loops:
            l[uv].uv = (uv_ponto[0] + (l.vert.co.x + l.vert.co.y) * 0.03, uv_ponto[1] + l.vert.co.z * 0.03)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data); bm.free(); o.data.update()


def marcar(o, osso, valor=0.0):
    """De que osso é cada ponto, e um valor de 0 a 1 que vai junto (assar_corpo com marca="pontos")."""
    n = len(o.data.vertices)
    for nome, tipo, v in (("osso", "INT", np.int32), ("valor", "FLOAT", np.float32)):
        at = o.data.attributes.get(nome) or o.data.attributes.new(nome, tipo, "POINT")
        at.data.foreach_set("value", np.broadcast_to(np.asarray(osso if nome == "osso" else valor, v), n).copy())


def marca_de(o):
    osso, valor = np.empty(len(o.data.vertices), np.int32), np.empty(len(o.data.vertices), np.float32)
    o.data.attributes["osso"].data.foreach_get("value", osso); o.data.attributes["valor"].data.foreach_get("value", valor)
    return osso, valor


def _herdar(leve, alta):  # a redução embaralha os números: cada ponto da malha leve pega a marca do ponto em alta mais perto
    arv = KDTree(len(alta.data.vertices))
    for i, v in enumerate(alta.data.vertices):
        arv.insert(v.co, i)
    arv.balance()
    k = np.array([arv.find(v.co)[1] for v in leve.data.vertices])
    osso, valor = marca_de(alta)
    marcar(leve, osso[k], valor[k])


def menos_aneis(o, lados, tris):
    """A versão leve de uma peça torneada (raizes.grade): menos lados, e só os anéis que mais fazem falta no perfil. Nessas peças lisas o
    decimador gasta tudo nos frisos e fecha o resto com meia dúzia de faces enormes, que o assado não acha."""
    n, l = o["anel"]; co = coords(o)
    p = co[:n * l].reshape(n, l, 3)[:, np.round(np.linspace(0, l, lados, endpoint=False)).astype(int)]
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=2).mean(1))])
    usa = [0, n - 1]
    while len(usa) < tris // (2 * lados):
        pior, qual = 0.0, None
        for a, b in zip(usa, usa[1:]):
            k = np.arange(a + 1, b)
            if len(k):
                reto = p[a] + (p[b] - p[a]) * ((s[k] - s[a]) / max(s[b] - s[a], 1e-9))[:, None, None]
                d = np.linalg.norm(p[k] - reto, axis=2).max(1); i = d.argmax()
                if d[i] > pior:
                    pior, qual = d[i], int(k[i])
        if qual is None:
            break
        usa = sorted(usa + [qual])
    p = p[usa]; n = len(usa)
    i = np.arange(n * lados).reshape(n, lados); j = np.roll(i, -1, 1)
    f = np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4).tolist()
    pontas = co[l * o["anel"][0]:]
    for k, anel in enumerate((0, n - 1)[:len(pontas)]):
        f += [(i[anel, a], j[anel, a], n * lados + k) if k == 0 else (j[anel, a], i[anel, a], n * lados + k) for a in range(lados)]
    m = bpy.data.meshes.new("leve"); m.from_pydata(np.vstack([p.reshape(-1, 3), pontas]).tolist(), [], f); m.update()
    bm = bmesh.new(); bm.from_mesh(m)
    if bm.calc_volume(signed=True) < 0:
        m.flip_normals()
    bm.free()
    b = bpy.data.objects.new("leve", m); cena.collection.objects.link(b)
    return b


def tapar(px, achou):
    """O que o assado não achou (o raio passou por fora da peça) fica com a cor dos vizinhos mais perto, e não preto."""
    if achou.all() or len(px) < 2:
        return px
    n = len(px) // 2; k = achou.reshape(n, 2, n, 2).sum((1, 3))
    menor = tapar((px * achou[..., None]).reshape(n, 2, n, 2, -1).sum((1, 3)) / np.maximum(k, 1)[..., None], k > 0).astype(np.float32)
    return np.where(achou[..., None], px, np.repeat(np.repeat(menor, 2, 0), 2, 1))


def assar_corpo(grupos, saida, nome, cor=4096, relevo=2048, fresta=0.5, acesa=None, marca=None, peso=None, esqueleto=None):
    """Assa peças soltas numa malha leve e exporta. grupos: [([objetos em alta], [triângulos de cada um]), ...]; cada grupo é
    assado longe dos outros, para a junta de uma peça não sair pintada com a vizinha. Só a sombra de fresta vê todos juntos.
    acesa(cor): 0 a 1, o que não leva sombra (brasa, olhos). marca: um número por grupo (menor que 64), que sai na segunda UV para
    quem for pôr o esqueleto saber de que peça é cada ponto; "pontos": o número e um valor de 0 a 1 vêm ponto a ponto (marcar).
    peso(centros): quanto cada face pede de textura. esqueleto(malha leve, grupo de cada ponto): põe os pesos nela e devolve a armadura,
    que sai junto no arquivo (chefe de pele macia: quem anima lê os pesos de lá)."""
    faixas, leves, total = [], [], 0
    for altas, tris in grupos:
        for o, n in zip(altas, tris):
            o.data.shade_smooth()
            if o.data.has_custom_normals:
                so(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
            if o.get("lados"):   # peça torneada, com quantos lados a versão leve fica
                b = menos_aneis(o, o["lados"], n)
            else:
                b = o.copy(); b.data = o.data.copy(); cena.collection.objects.link(b)
                so(b)
                antes = sum(len(p.vertices) - 2 for p in o.data.polygons)
                dec = b.modifiers.new("dec", "DECIMATE"); dec.ratio = min(1.0, n / antes); dec.use_collapse_triangulate = True
                bpy.ops.object.modifier_apply(modifier="dec")
            editar(b, lambda: bpy.ops.mesh.delete_loose(), lambda: bpy.ops.mesh.dissolve_degenerate(threshold=1e-5), lambda: bpy.ops.mesh.quads_convert_to_tris())
            for at in [x.name for x in b.data.color_attributes]:
                b.data.color_attributes.remove(b.data.color_attributes[at])
            if marca == "pontos":
                _herdar(b, o)
            leves.append(b); faixas.append((len(faixas), len(b.data.vertices)))
    de_quem = [i for i, (altas, _) in enumerate(grupos) for _o in altas]
    for b, i in zip(leves, de_quem):  # em que grupo cada ponto está sobrevive à junção
        b.data.attributes.new("grupo", "INT", "POINT").data.foreach_set("value", np.full(len(b.data.vertices), i, np.int32))
    so(*leves[1:], leves[0]); bpy.ops.object.join()
    baixa = bpy.context.view_layer.objects.active
    baixa.name = baixa.data.name = "corpo_malha"
    while baixa.data.uv_layers:
        baixa.data.uv_layers.remove(baixa.data.uv_layers[0])
    baixa.data.uv_layers.new(name="UVMap")
    baixa.data.validate()
    passo("%d triângulos, %d ilhas na textura" % (len(baixa.data.polygons), desdobrar(baixa, peso=peso)))
    baixa.data.shade_smooth()
    g = np.empty(len(baixa.data.vertices), np.int32); baixa.data.attributes["grupo"].data.foreach_get("value", g)
    if marca:
        v = np.empty(len(baixa.data.loops), np.int32); baixa.data.loops.foreach_get("vertex_index", v)
        osso, valor = marca_de(baixa) if marca == "pontos" else (np.asarray(marca)[g], np.full(len(g), .5))
        u = np.stack([(osso[v] + .5) / 64, valor[v]], 1)
        baixa.data.uv_layers.new(name="marca").data.foreach_set("uv", u.ravel())
        baixa.data.uv_layers.active_index = 0
    baixa.data.attributes.remove(baixa.data.attributes["grupo"])
    arm = esqueleto(baixa, g) if esqueleto else None
    junto = coords(baixa)

    def afastar(k):
        c = junto.copy(); c[:, 0] += g * k; por_coords(baixa, c)
        for i, (altas, _) in enumerate(grupos):
            for o in altas:
                o.location.x = i * k
        bpy.context.view_layer.update()
    cena.render.engine = "CYCLES"
    cena.cycles.device = "CPU"
    cena.cycles.use_denoising = False
    b = cena.render.bake
    b.use_selected_to_active = True
    b.cage_extrusion, b.max_ray_distance, b.margin, b.margin_type = 0.008, 0.022, 8, "EXTEND"
    mb = bpy.data.materials.new(nome); mb.use_nodes = True
    nb, lb = mb.node_tree.nodes, mb.node_tree.links
    baixa.data.materials.clear(); baixa.data.materials.append(mb)
    baixa.data.polygons.foreach_set("material_index", np.zeros(len(baixa.data.polygons), np.int32))
    alvo = nb.new("ShaderNodeTexImage"); nb.active = alvo
    todas = [o for altas, _ in grupos for o in altas]
    if os.environ.get("ESPIAR"):
        bpy.ops.wm.save_as_mainfile(filepath=os.environ["ESPIAR"])
    so(*todas, baixa)

    def assar(tipo, lado, amostras, cor_=True):
        img = bpy.data.images.new("b_" + tipo, lado, lado, alpha=False, float_buffer=not cor_)
        img.colorspace_settings.name = "sRGB" if cor_ else "Non-Color"
        alvo.image = img
        cena.cycles.samples = amostras
        bpy.ops.object.bake(type=tipo)
        passo("assou " + tipo)
        px = np.empty(lado * lado * 4, dtype=np.float32); img.pixels.foreach_get(px)
        return px.reshape(lado, lado, 4)[::-1, :, :3]
    afastar(2.5)
    # às vezes a malha leve sai estragada da redução e o assado inteiro fica preto: ver isso em segundos, não no fim
    if assar("EMIT", 128, 1).mean() < 0.02:
        sys.exit("assado preto: rodar de novo")
    pc = assar("EMIT", cor, 1); pc = tapar(pc, pc.max(2) > 0)
    pn = assar("NORMAL", relevo * 2, 4, False); pn[pn[:, :, 2] < 0.5] = (0.5, 0.5, 1.0); pn = pn * 2.0 - 1.0      # sem raio, ou batido pelo avesso
    pn = (pn[0::2, 0::2] + pn[1::2, 0::2] + pn[0::2, 1::2] + pn[1::2, 1::2]) / 4.0
    pn = pn / np.maximum(1e-6, np.linalg.norm(pn, axis=2, keepdims=True)) * 0.5 + 0.5
    afastar(0.0)
    if fresta > 0:
        cena.world = cena.world or bpy.data.worlds.new("w")
        cena.world.light_settings.distance = 0.12
        ao = assar("AO", 2048, 24, False)[:, :, :1]; ao = tapar(ao, ao[:, :, 0] > 0)[:, :, 0]
        ao = np.asarray(Image.fromarray((np.clip(ao, 0, 1) * 255).astype(np.uint8)).resize((cor, cor), Image.BICUBIC)) / 255.0
        luz = acesa(pc) if acesa else 0.0
        pc = pc * (1.0 - fresta * (1.0 - luz) * (1.0 - np.clip(ao * 1.15, 0, 1)))[:, :, None]
    tmp = tempfile.mkdtemp()

    def guardar(px, arq, q):
        p = os.path.join(tmp, arq)
        Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p, quality=q, subsampling=0)
        return bpy.data.images.load(p)
    ic, ir = guardar(pc, nome + "_basecolor.jpg", 89), guardar(pn, nome + "_normal.jpg", 92)
    ir.colorspace_settings.name = "Non-Color"
    nb.clear()
    sai = nb.new("ShaderNodeOutputMaterial"); bsdf = nb.new("ShaderNodeBsdfPrincipled"); lb.new(bsdf.outputs[0], sai.inputs[0])
    tc = nb.new("ShaderNodeTexImage"); tc.image = ic; lb.new(tc.outputs[0], bsdf.inputs["Base Color"])
    tn = nb.new("ShaderNodeTexImage"); tn.image = ir
    nm = nb.new("ShaderNodeNormalMap"); lb.new(tn.outputs[0], nm.inputs["Color"]); lb.new(nm.outputs[0], bsdf.inputs["Normal"])
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Metallic"].default_value = 0.0
    for o in todas:
        bpy.data.objects.remove(o, do_unlink=True)
    so(*[o for o in (arm, baixa) if o])
    bpy.ops.export_scene.gltf(filepath=os.path.abspath(saida), export_format="GLB", use_selection=True, export_yup=True,
        export_tangents=False, export_image_format="AUTO", export_animations=False, export_skins=arm is not None)
    c = coords(baixa)
    print("PRONTO %s: %d triângulos, %.1f MB, %.0f s; x %.3f a %.3f, y %.3f a %.3f, z %.3f a %.3f" % (os.path.basename(saida),
        len(baixa.data.polygons), os.path.getsize(saida) / 1e6, time.time() - t0, *(v for i in range(3) for v in (c[:, i].min(), c[:, i].max()))))
