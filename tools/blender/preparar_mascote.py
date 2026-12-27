# Modelo do Tripo em alta (.obj + textura, uns 150 mil triângulos) → .glb leve do jogo com o detalhe guardado na textura:
# reduz a malha, abre uma UV nova e assa nela a cor, o relevo (normal) e um pouco de sombra de fresta da malha em alta.
# Sai com a frente em +Z, os pés em y = 0, centrado e com a maior medida = 1 (o que rig_criaturas.py espera).
# Uso: python3 tools/blender/preparar_mascote.py modelo.obj textura.jpg saida.glb [--tris 17000] [--giro -90]
#      [--cor 2048] [--relevo 1024] [--fresta 0.45] [--sem-fresta]
# Precisa do módulo bpy (pip) e do Pillow. Uns 40 s por modelo na CPU.
import argparse, math, os, sys, tempfile, time
import bpy
import numpy as np
from PIL import Image

ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--tris", type=int, default=17000)
ap.add_argument("--giro", type=float, default=-90.0)
ap.add_argument("--cor", type=int, default=2048)
ap.add_argument("--relevo", type=int, default=1024)
ap.add_argument("--fresta", type=float, default=0.45)
a = ap.parse_args()
t0 = time.time()


def passo(nome):
    print("  %5.1f s  %s" % (time.time() - t0, nome), flush=True)


bpy.ops.wm.read_factory_settings(use_empty=True)
cena = bpy.context.scene
bpy.ops.wm.obj_import(filepath=os.path.abspath(a.obj), forward_axis="NEGATIVE_Z", up_axis="Y")
malhas = [o for o in cena.objects if o.type == "MESH"]
for o in malhas:
    o.select_set(True)
bpy.context.view_layer.objects.active = malhas[0]
if len(malhas) > 1:
    bpy.ops.object.join()
alta = bpy.context.view_layer.objects.active
alta.name = "alta"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# posição: gira, centra, pés no chão, maior medida 1
n = len(alta.data.vertices)
co = np.empty(n * 3); alta.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
g = math.radians(a.giro)
co = co @ np.array([[math.cos(g), -math.sin(g), 0], [math.sin(g), math.cos(g), 0], [0, 0, 1]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()
alta.data.vertices.foreach_set("co", co.ravel())
alta.data.update()


def editar(*ops):
    bpy.ops.object.mode_set(mode="EDIT")
    for f in ops:
        bpy.ops.mesh.select_all(action="SELECT")
        f()
    bpy.ops.object.mode_set(mode="OBJECT")


editar(lambda: bpy.ops.mesh.remove_doubles(threshold=2e-5), lambda: bpy.ops.mesh.normals_make_consistent(inside=False))
alta.data.shade_smooth()
if alta.data.has_custom_normals:
    bpy.ops.mesh.customdata_custom_splitnormals_clear()
passo("lido e soldado")
tri_alta = sum(len(p.vertices) - 2 for p in alta.data.polygons)

# malha leve
baixa = alta.copy(); baixa.data = alta.data.copy(); baixa.name = "mascote"
cena.collection.objects.link(baixa)
bpy.ops.object.select_all(action="DESELECT")
baixa.select_set(True); bpy.context.view_layer.objects.active = baixa
dec = baixa.modifiers.new("dec", "DECIMATE"); dec.ratio = min(1.0, a.tris / tri_alta); dec.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="dec")
passo("malha leve")
while baixa.data.uv_layers:
    baixa.data.uv_layers.remove(baixa.data.uv_layers[0])
baixa.data.uv_layers.new(name="UVMap")
editar(lambda: bpy.ops.mesh.delete_loose(), lambda: bpy.ops.mesh.dissolve_degenerate(threshold=1e-5),
    lambda: bpy.ops.mesh.quads_convert_to_tris(),
    lambda: bpy.ops.uv.smart_project(angle_limit=math.radians(58), island_margin=0.0025, area_weight=0.2, scale_to_bounds=False))
baixa.data.shade_smooth()

passo("uv nova")

# assa
cena.render.engine = "CYCLES"
cena.cycles.device = "CPU"
cena.cycles.use_denoising = False
b = cena.render.bake
b.use_selected_to_active = True
b.cage_extrusion = 0.012
b.max_ray_distance = 0.03
b.margin = 8
b.margin_type = "EXTEND"


def material(obj, nome):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    obj.data.materials.clear(); obj.data.materials.append(m)
    return m, m.node_tree.nodes, m.node_tree.links


ma, ns, ls = material(alta, "alta")
ma.cycles.emission_sampling = "NONE"  # senão cada triângulo vira uma lâmpada e a assada leva mais de um minuto
im = ns.new("ShaderNodeTexImage"); im.image = bpy.data.images.load(os.path.abspath(a.textura))
em = ns.new("ShaderNodeEmission"); ls.new(im.outputs[0], em.inputs[0])
ls.new(em.outputs[0], ns["Material Output"].inputs[0])
mb, nb, lb = material(baixa, "mascote")
alvo = nb.new("ShaderNodeTexImage"); nb.active = alvo
alta.select_set(True); baixa.select_set(True); bpy.context.view_layer.objects.active = baixa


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
nor = assar("NORMAL", a.relevo, 4, False)
if a.fresta > 0:
    if cena.world is None:
        cena.world = bpy.data.worlds.new("w")
    cena.world.light_settings.distance = 0.12
    # a sombra da fresta é da própria malha leve: raio curto, sem o chão
    ao = assar("AO", a.relevo // 2, 24, False)[:, :, 0]
    ao = np.asarray(Image.fromarray((np.clip(ao, 0, 1) * 255).astype(np.uint8)).resize((a.cor, a.cor), Image.BICUBIC)) / 255.0
    cor = cor * (1.0 - a.fresta * (1.0 - np.clip(ao * 1.15, 0, 1)))[:, :, None]
tmp = tempfile.mkdtemp()


def guardar(px, nome, q):
    p = os.path.join(tmp, nome)
    Image.fromarray((np.clip(px, 0, 1) * 255 + 0.5).astype(np.uint8)).save(p, quality=q, subsampling=0)
    return bpy.data.images.load(p)


img_cor, img_nor = guardar(cor, "cor.jpg", 89), guardar(nor, "relevo.jpg", 92)
img_nor.colorspace_settings.name = "Non-Color"
nb.clear()
sai = nb.new("ShaderNodeOutputMaterial"); bsdf = nb.new("ShaderNodeBsdfPrincipled"); lb.new(bsdf.outputs[0], sai.inputs[0])
tc = nb.new("ShaderNodeTexImage"); tc.image = img_cor; lb.new(tc.outputs[0], bsdf.inputs["Base Color"])
tn = nb.new("ShaderNodeTexImage"); tn.image = img_nor
nm = nb.new("ShaderNodeNormalMap"); lb.new(tn.outputs[0], nm.inputs["Color"]); lb.new(nm.outputs[0], bsdf.inputs["Normal"])
bsdf.inputs["Roughness"].default_value = 0.9
bsdf.inputs["Metallic"].default_value = 0.0

bpy.data.objects.remove(alta, do_unlink=True)
bpy.ops.object.select_all(action="DESELECT"); baixa.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(a.saida), export_format="GLB", use_selection=True, export_yup=True,
    export_tangents=False, export_image_format="AUTO", export_animations=False)
print("PRONTO %s: %d → %d triângulos, %.1f MB, %.0f s" % (os.path.basename(a.saida), tri_alta, len(baixa.data.polygons),
    os.path.getsize(a.saida) / 1e6, time.time() - t0))
