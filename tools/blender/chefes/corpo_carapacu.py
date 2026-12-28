# Corpo do Carapaçu (chefe) a partir do modelo em alta do Carapacinho: castelo mais alto, campanário em ruína com um sino de
# bronze no alto da torre, e tudo assado numa malha leve (cor + relevo + sombra de fresta).
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0, largura das patas = 1 (a altura passa de 0,9).
# Uso: python3 tools/blender/chefes/corpo_carapacu.py modelo.obj textura.jpg saida.glb [--tris 56000] [--cor 4096] [--relevo 2048]
# Depois: tools/blender/antigos.py com esse .glb no lugar de col_carapacu.glb (esqueleto e animações).
# Precisa do módulo bpy (pip) e do Pillow; ~40 s de CPU.
import argparse, math, os, sys, tempfile, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403

RAIZ = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
MOD = os.path.join(RAIZ, "assets", "modelos", "tripo")
ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--tris", type=int, default=56000)
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048, help="lado do relevo no arquivo (é assado no dobro e reduzido)")
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", action="store_true", help="só monta a malha em alta e salva, sem assar")
a = ap.parse_args()

# --- medidas do castelo (unidades do modelo: 1 = largura das patas) -------------------------------------------
CASTELO_Z = 0.345        # daqui para cima é pedra; o que está abaixo não muda
CASTELO_ALTO = 1.30      # quanto a pedra estica
TORRE = (0.064, 0.108)   # eixo da torre alta
TORRE_ABRE = 1.38        # a coroa da torre abre para caber o campanário
SINO_LARGO = 0.098       # boca do sino
SINO_PRUMO = 16.6        # graus que o modelo do sino veio tombado
ROMBO = (0.05, 0.215, 0.312)  # o ponto fraco: um rombo na muralha de trás, no vão entre as duas torres (x, face da parede, z)
ROMBO_R = (0.036, 0.070)      # meia largura e meia altura
MIOLO = 0.05             # faixa livre no alto da textura: o miolo das juntas, que rig_carapacu.py usa nas tampas das pinças


# --- o caranguejo -------------------------------------------------------------------------------------------
corpo = ler(a.obj, "corpo")
co = coords(corpo) @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()


# castelo mais alto e um pouco mais largo; os joelhos (longe do meio) não mexem
perto = 1.0 - suave(np.hypot(co[:, 0], co[:, 1] - 0.05), 0.27, 0.31)
topo_antes = co[:, 2].max()
alto = suave(co[:, 2], CASTELO_Z - 0.02, CASTELO_Z + 0.10) * perto
co[:, 0] += co[:, 0] * 0.06 * alto
co[:, 1] += (co[:, 1] - 0.08) * 0.06 * alto
# a coroa da torre alta abre
dx, dy = co[:, 0] - TORRE[0] * 1.06, co[:, 1] - (0.08 + (TORRE[1] - 0.08) * 1.06)
naT = (1.0 - suave(np.hypot(dx, dy), 0.094, 0.112)) * suave(co[:, 2], 0.584, 0.620)
co[:, 0] += dx * (TORRE_ABRE - 1) * naT
co[:, 1] += dy * (TORRE_ABRE - 1) * naT
co[:, 2] += (np.maximum(co[:, 2] - CASTELO_Z, 0.0) * (CASTELO_ALTO - 1)) * perto
por_coords(corpo, co)
editar(corpo, lambda: bpy.ops.mesh.remove_doubles(threshold=2e-5), lambda: bpy.ops.mesh.normals_make_consistent(inside=False))
corpo_img = bpy.data.images.load(os.path.abspath(a.textura))


# --- o rombo e a brasa -----------------------------------------------------------------------------------------
def abrir_rombo(o, img):
    """Arranca os blocos da muralha em volta de ROMBO, afunda o buraco, entorta os que ficaram na beira e pinta a fuligem e o
    fogo que escapa pelas juntas."""
    x0, y0, z0 = ROMBO
    bm = bmesh.new(); bm.from_mesh(o.data); bm.normal_update()
    caixa = lambda p, f=0.0: abs(p.x - x0) < 0.105 + f and p.y > 0.13 and abs(p.z - z0) < 0.135 + f
    for _ in range(6):  # pontos bem juntos ali, para os blocos quebrados e a pintura saírem nítidos
        es = [e for e in bm.edges if e.calc_length() > 0.0019 and caixa(e.verts[0].co) and caixa(e.verts[1].co)
              and any(f.normal.y > -0.1 for f in e.link_faces)]
        if not es:
            break
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    normal_y = np.array([v.normal.y for v in bm.verts])
    bm.to_mesh(o.data); bm.free()
    p = coords(o)
    clara = claridade(o, img)
    aqui = np.flatnonzero((np.abs(p[:, 0] - x0) < 0.1) & (np.abs(p[:, 2] - z0) < 0.13) & (p[:, 1] > 0.15) & (normal_y > -0.2))
    q = p[aqui]
    torto = np.stack([ruido(q, 70, 3.0), ruido(q, 70, 9.0)], 1) * 0.0045 + np.stack([ruido(q, 260, 5.0), ruido(q, 260, 2.0)], 1) * 0.0012
    u, w = q[:, 0] - x0 + torto[:, 0], q[:, 2] - z0 + torto[:, 1]
    larg, alt = 0.034, 0.0195   # um bloco da muralha

    def bloco(u, w):  # em que bloco cai, onde dentro dele, e se ele se soltou
        fila = np.floor(w / alt)
        puxa = larg * 0.5 * (fila % 2) + larg * 0.3 * acaso(fila)
        col = np.floor((u + puxa) / larg)
        du, dw = u + puxa - (col + 0.5) * larg, w - (fila + 0.5) * alt
        longe = np.hypot((u - du) / ROMBO_R[0], (w - dw) / ROMBO_R[1]) + (acaso(fila, col, 0) - 0.5) * 0.34
        return fila, col, du, dw, longe < 1.0
    fila, col, du, dw, saiu = bloco(u, w)
    dos_lados = larg / 2 - np.abs(du) < alt / 2 - np.abs(dw)
    vizinho = bloco(np.where(dos_lados, u + np.sign(du) * larg * 0.6, u), np.where(dos_lados, w, w + np.sign(dw) * alt * 0.6))[4]
    perto = np.hypot(u / ROMBO_R[0], w / ROMBO_R[1])
    # só na pedra do vão: nem na neve, nem na torre redonda do lado, nem no casco embaixo, nem na torre alta
    pedra = (1 - suave(clara[aqui], 0.42, 0.56)) * (1 - suave(q[:, 1], 0.236, 0.247)) * suave(q[:, 2], 0.241, 0.250) * (1 - suave(q[:, 2], 0.402, 0.425))
    some = (1.0 - suave(perto, 1.7, 2.3)) * pedra
    saiu &= pedra > 0.3
    beira = np.minimum(larg / 2 - np.abs(du), alt / 2 - np.abs(dw))
    junta = 1.0 - suave(beira, 0.0005, 0.0024)
    r = [acaso(fila, col, k) for k in (1, 2, 3)]
    y = np.where(saiu, -0.046 + 0.02 * ruido(q, 45, 1.0) + 0.006 * ruido(q, 160, 4.0),
                 ((r[0] - 0.62) * 0.011 + du * (r[1] - 0.5) * 0.4 + dw * (r[2] - 0.5) * 0.5 - junta * 0.0042 + ruido(q, 150, 6.0) * 0.0012) * some)
    p[aqui, 1] = np.where(saiu, y0 + 0.004, q[:, 1]) + y   # o fundo sai de uma face só: o relevo que havia ali some
    por_coords(o, p)
    cor, cobre = np.zeros((len(p), 3)), np.zeros(len(p))
    calor = np.clip(1.35 - (perto - 0.9) / 1.05 + ruido(q, 38, 8.0) * 0.8, 0, 1) * some
    acende = suave(junta * calor, 0.36, 0.66) * (~saiu) * (~vizinho)
    fuligem = np.clip(1.0 - suave(perto, 0.95, 2.1), 0, 1) * (0.62 + 0.3 * ruido(q, 60, 7.0)) * pedra
    fogo = np.array([0.95, 0.33, 0.05]) + np.clip(junta * calor * 1.3 - 0.75, 0, 1)[:, None] * np.array([0.05, 0.42, 0.32])
    fundo = np.array([0.075, 0.045, 0.04]) + np.clip(0.55 - perto * 0.4 + ruido(q, 80, 2.0) * 0.3, 0, 1)[:, None] * np.array([0.34, 0.075, 0.015])
    # a quina que dá para o buraco recebe a luz de dentro
    morna = junta * vizinho * (~saiu)
    c = np.where(saiu[:, None], fundo, np.array([0.055, 0.045, 0.045]))
    c = c * (1 - morna[:, None]) + np.array([0.30, 0.10, 0.04]) * morna[:, None]
    c = c * (1 - acende[:, None]) + fogo * acende[:, None]
    cor[aqui], cobre[aqui] = c, np.where(saiu, 1.0, np.maximum(np.maximum(np.clip(fuligem, 0, 0.9), morna), acende))
    pintar(o, cor, cobre)


abrir_rombo(corpo, corpo_img)
luz_propria(corpo, corpo_img, por_cima=True)
brasas = [carvao(Vector((ROMBO[0] + x, ROMBO[1] + y, ROMBO[2] + z)), r, s, q) for x, y, z, r, s, q in (
    (0.000, -0.018, 0.004, 0.0350, 1, 1.0), (-0.017, -0.014, -0.038, 0.0210, 2, 0.75), (0.016, -0.014, -0.046, 0.0190, 3, 0.95),
    (0.015, -0.020, 0.042, 0.0200, 4, 0.7), (-0.016, -0.022, 0.039, 0.0165, 5, 0.9), (0.001, -0.022, 0.060, 0.0145, 6, 0.6),
    (0.002, -0.020, -0.052, 0.0120, 7, 0.7))]
passo("rombo aberto")
TX, TY = TORRE[0] * 1.06, 0.08 + (TORRE[1] - 0.08) * 1.06
TOPO = CASTELO_Z + (topo_antes - CASTELO_Z) * CASTELO_ALTO
passo("corpo em alta: topo %.3f" % TOPO)

# --- campanário: o arco em ruína aberto ao meio, uma trave e o sino ---------------------------------------------
arco = ler(os.path.join(MOD, "ruined_stone_arch.glb"), "arco")
img_arco = cor_de(arco)
soldar(arco)
liso = pedra_lisa(arco, img_arco)
cortar(arco, Vector((0, 0, -0.22)), Vector((0, 0, -1)))
lado2 = arco.copy(); lado2.data = arco.data.copy(); cena.collection.objects.link(lado2)
cortar(arco, Vector((-0.02, 0, 0)), Vector((1, 0.0, 0.35)).normalized(), liso)
cortar(lado2, Vector((0.05, 0, 0)), Vector((-1, 0.0, 0.5)).normalized(), liso)
E_ARCO, ABRE = 0.215, 0.029
for o, s in ((arco, -1), (lado2, 1)):
    o.data.transform(Matrix.Translation((TX + s * ABRE, TY, TOPO - 0.055 + 0.22 * E_ARCO * 1.12)) @ Matrix.Rotation(math.radians(-3 * s), 4, "Y") @ Matrix.Diagonal((E_ARCO, E_ARCO, E_ARCO * 1.12, 1)))
so(lado2, arco); bpy.ops.object.join(); arco = bpy.context.view_layer.objects.active
luz_propria(arco, img_arco, (0.80, 0.86, 0.95), 0.45, 1.0)

Z_TRAVE = TOPO + 0.097
bm = bmesh.new()  # a trave: tora de oito lados, torta e gasta, apoiada nos dois tocos do arco
bmesh.ops.create_cone(bm, cap_ends=True, segments=8, radius1=0.0125, radius2=0.0105, depth=0.178)
bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > 0.1], cuts=9)
bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Rotation(math.radians(90), 4, "Y"))
rng = np.random.default_rng(7)
for v in bm.verts:
    v.co += Vector((rng.uniform(-1, 1) * 0.004 if abs(v.co.x) > 0.08 else 0.0, *(rng.uniform(-1, 1, 2) * 0.0011)))
md = bpy.data.meshes.new("trave"); bm.to_mesh(md); bm.free()
md.uv_layers.new(name="UVMap")
trave = bpy.data.objects.new("trave", md); cena.collection.objects.link(trave)
luz_propria(trave, None, neve=1.0)
md.transform(Matrix.Translation((TX, TY, Z_TRAVE)) @ Matrix.Rotation(math.radians(3.0), 4, "Y"))

# o sino do jogo vem tombado, com tora e pedras coladas nele: endireita, encolhe para o perfil do bronze o que sobra
# para fora e corta a tora (quem o segura é a trave)
sino = ler(os.path.join(MOD, "mar_sino_gigante.glb"), "sino")
img_sino = cor_de(sino)
soldar(sino)
sino.data.transform(Matrix.Rotation(math.radians(SINO_PRUMO), 4, "X"))
cs = coords(sino)
meio = (cs[:, 2] > 0.35) & (cs[:, 2] < 0.5)
cs[:, :2] -= (np.percentile(cs[meio][:, :2], 2, 0) + np.percentile(cs[meio][:, :2], 98, 0)) / 2
perfil = np.interp(cs[:, 2], [0.0, 0.04, 0.12, 0.17, 0.21, 0.25, 0.29, 0.33, 0.37, 0.60, 0.64, 0.68, 0.72],
                   [0.12, 0.42, 0.41, 0.385, 0.345, 0.31, 0.28, 0.255, 0.24, 0.23, 0.17, 0.13, 0.12])
cs[:, :2] *= np.minimum(1.0, perfil / np.maximum(np.hypot(cs[:, 0], cs[:, 1]), 1e-6))[:, None]
por_coords(sino, cs)
cortar(sino, Vector((0, 0, 0.705)), Vector((0, 0, 1)), (0.5, 0.5))
E_SINO = SINO_LARGO / 0.80
Z_SINO = Z_TRAVE - 0.008   # onde o sino pendura (o osso "sino" gira aqui)
sino.data.transform(Matrix.Translation((TX, TY, Z_SINO - 0.70 * E_SINO)) @ Matrix.Rotation(math.radians(70), 4, "Z") @ Matrix.Scale(E_SINO, 4))
luz_propria(sino, img_sino, (1.45, 1.10, 0.72), 1.05, 0.5)
altas = [corpo, arco, trave, sino, *brasas]
for o in altas:
    o.data.shade_smooth()
    if o.data.has_custom_normals:
        so(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
passo("campanário montado")
if a.espiar:  # a cor das peças como luz fraca: dá para ver a montagem sem assar
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.saida).replace(".glb", ".blend"))
    sys.exit()

# --- malha leve ---------------------------------------------------------------------------------------------
leves = []
for o, tris in ((corpo, a.tris), (arco, 3400), (trave, 400), (sino, 2600), *((b, 560 if i == 0 else 170) for i, b in enumerate(brasas))):
    antes = sum(len(p.vertices) - 2 for p in o.data.polygons)
    b = o.copy(); b.data = o.data.copy(); cena.collection.objects.link(b)
    so(b)
    dec = b.modifiers.new("dec", "DECIMATE"); dec.ratio = min(1.0, tris / antes); dec.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier="dec")
    leves.append(b)
so(*leves[1:], leves[0]); bpy.ops.object.join()
baixa = bpy.context.view_layer.objects.active
baixa.name = baixa.data.name = "corpo_malha"
while baixa.data.uv_layers:
    baixa.data.uv_layers.remove(baixa.data.uv_layers[0])
baixa.data.uv_layers.new(name="UVMap")
editar(baixa, lambda: bpy.ops.mesh.delete_loose(), lambda: bpy.ops.mesh.dissolve_degenerate(threshold=1e-5),
    lambda: bpy.ops.mesh.quads_convert_to_tris())
baixa.data.validate()
passo("%d ilhas na textura" % desdobrar(baixa))
uvs = np.empty(len(baixa.data.loops) * 2); baixa.data.uv_layers[0].data.foreach_get("uv", uvs)
uvs[1::2] *= 1.0 - MIOLO
baixa.data.uv_layers[0].data.foreach_set("uv", uvs)
baixa.data.shade_smooth()
passo("malha leve: %d triângulos" % len(baixa.data.polygons))

# --- assa ---------------------------------------------------------------------------------------------------
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.use_denoising = False
b = cena.render.bake
b.use_selected_to_active = True
b.cage_extrusion = 0.008
b.max_ray_distance = 0.022
b.margin = 8
b.margin_type = "EXTEND"
mb = bpy.data.materials.new("carapacu"); mb.use_nodes = True
nb, lb = mb.node_tree.nodes, mb.node_tree.links
baixa.data.materials.clear(); baixa.data.materials.append(mb)
for p in baixa.data.polygons:
    p.material_index = 0
alvo = nb.new("ShaderNodeTexImage"); nb.active = alvo
so(*altas, baixa)


def assar(tipo, lado, amostras, cor=True):
    img = bpy.data.images.new("b_" + tipo, lado, lado, alpha=False, float_buffer=not cor)
    img.colorspace_settings.name = "sRGB" if cor else "Non-Color"
    alvo.image = img
    cena.cycles.samples = amostras
    bpy.ops.object.bake(type=tipo)
    passo("assou " + tipo)
    px = np.empty(lado * lado * 4, dtype=np.float32); img.pixels.foreach_get(px)
    return px.reshape(lado, lado, 4)[::-1, :, :3]


cor = assar("EMIT", a.cor, 1)
nor = assar("NORMAL", a.relevo * 2, 4, False) * 2.0 - 1.0
nor = (nor[0::2, 0::2] + nor[1::2, 0::2] + nor[0::2, 1::2] + nor[1::2, 1::2]) / 4.0
nor = nor / np.maximum(1e-6, np.linalg.norm(nor, axis=2, keepdims=True)) * 0.5 + 0.5
if a.fresta > 0:
    cena.world = cena.world or bpy.data.worlds.new("w")
    cena.world.light_settings.distance = 0.12
    ao = assar("AO", 2048, 24, False)[:, :, 0]
    ao = np.asarray(Image.fromarray((np.clip(ao, 0, 1) * 255).astype(np.uint8)).resize((a.cor, a.cor), Image.BICUBIC)) / 255.0
    luz = np.clip((np.abs(cor[:, :, 2] - cor[:, :, 0]) - 0.35) * 5, 0, 1)   # olhos, vitrais e brasa acesos não levam sombra
    cor = cor * (1.0 - a.fresta * (1.0 - luz) * (1.0 - np.clip(ao * 1.15, 0, 1)))[:, :, None]


# o miolo das juntas: carne escura e fria, com fibras e um pouco de geada
fh, fw = int(a.cor * MIOLO), a.cor
rng = np.random.default_rng(3)
massa = nuvens(fh, fw, ((4, 1.0), (9, 0.6), (20, 0.35), (48, 0.2)), rng)
fibra = np.abs(nuvens(fh, fw, ((6, 1.0), (15, 0.7)), rng) - 0.5) * 2
geada = np.clip((nuvens(fh, fw, ((12, 1.0), (34, 0.8), (90, 0.5)), rng) - 0.66) * 5, 0, 1)
carne = np.array([0.085, 0.125, 0.15]) + massa[:, :, None] * np.array([0.10, 0.155, 0.18])
carne *= (0.55 + 0.45 * np.clip(fibra * 4, 0, 1))[:, :, None]
carne = carne * (1 - geada[:, :, None] * 0.45) + np.array([0.52, 0.64, 0.74]) * geada[:, :, None] * 0.45
cor[:fh - 8] = carne[:fh - 8]
alto = massa * 0.7 + np.clip(fibra * 4, 0, 1) * 0.5 + geada * 0.2
dy, dx = np.gradient(alto * 5.0)
nn = np.stack([-dx, dy, np.ones_like(dx)], 2); nn /= np.linalg.norm(nn, axis=2, keepdims=True)
passo_n = a.cor // a.relevo
nor[:(fh - 8) // passo_n] = (nn[::passo_n, ::passo_n] * 0.5 + 0.5)[:(fh - 8) // passo_n]
tmp = tempfile.mkdtemp()


def guardar(px, nome, q):
    p = os.path.join(tmp, nome)
    Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p, quality=q, subsampling=0)
    return bpy.data.images.load(p)


# os nomes são os do modelo antigo: a Godot solta as texturas ao lado do .glb com eles, e não sobra arquivo órfão
img_cor, img_nor = guardar(cor, "col_carapacu_basecolor.jpg", 89), guardar(nor, "col_carapacu_normal.jpg", 92)
img_nor.colorspace_settings.name = "Non-Color"
nb.clear()
sai = nb.new("ShaderNodeOutputMaterial"); bsdf = nb.new("ShaderNodeBsdfPrincipled"); lb.new(bsdf.outputs[0], sai.inputs[0])
tc = nb.new("ShaderNodeTexImage"); tc.image = img_cor; lb.new(tc.outputs[0], bsdf.inputs["Base Color"])
tn = nb.new("ShaderNodeTexImage"); tn.image = img_nor
nm = nb.new("ShaderNodeNormalMap"); lb.new(tn.outputs[0], nm.inputs["Color"]); lb.new(nm.outputs[0], bsdf.inputs["Normal"])
bsdf.inputs["Roughness"].default_value = 0.9
bsdf.inputs["Metallic"].default_value = 0.0
for o in altas:
    bpy.data.objects.remove(o, do_unlink=True)
so(baixa)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(a.saida), export_format="GLB", use_selection=True, export_yup=True,
    export_tangents=False, export_image_format="AUTO", export_animations=False)
c = coords(baixa)
print("PRONTO %s: %d triângulos, %.1f MB, %.0f s; x %.3f a %.3f, y %.3f a %.3f, altura %.3f; sino pendura em (%.3f, %.3f, %.3f)" % (
    os.path.basename(a.saida), len(baixa.data.polygons), os.path.getsize(a.saida) / 1e6, time.time() - t0,
    c[:, 0].min(), c[:, 0].max(), c[:, 1].min(), c[:, 1].max(), c[:, 2].max(), TX, TY, Z_SINO))
