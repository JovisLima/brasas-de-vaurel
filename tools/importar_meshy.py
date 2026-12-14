# Converte um .fbx do Meshy/Tripo (uma malha só, texturas embutidas) num .glb leve para o jogo:
# malha reduzida (Decimate), textura de cor em JPEG e normal; sem metal/rugosidade (fica fosco).
# Uso (Blender como módulo: uv venv -p 3.11; uv pip install bpy):
#   python -I tools/importar_meshy.py entrada.fbx saida.glb <triângulos> [lado=1024] [sem_normal]
import sys, os, bpy
src, dst, tris = sys.argv[1], sys.argv[2], int(sys.argv[3])
LADO = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
COM_NORMAL = not (len(sys.argv) > 5 and sys.argv[5] == "sem_normal")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=src)
obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
atual = sum(len(p.vertices) - 2 for p in obj.data.polygons)
if atual > tris:
	mod = obj.modifiers.new("reduzir", "DECIMATE")
	mod.ratio = tris / atual
	bpy.ops.object.modifier_apply(modifier=mod.name)
cor = None
nor = None
for im in bpy.data.images:
	if im.name.startswith("Image_0"):
		cor = im
	elif im.name.startswith("Image_2"):
		nor = im
for im in (cor, nor):
	if im is not None and max(im.size) > LADO:
		im.scale(LADO, LADO)
mat = bpy.data.materials.new(os.path.splitext(os.path.basename(dst))[0])
mat.use_nodes = True
nt = mat.node_tree
bsdf = nt.nodes["Principled BSDF"]
bsdf.inputs["Roughness"].default_value = 0.92
bsdf.inputs["Metallic"].default_value = 0.0
if cor is not None:
	tc = nt.nodes.new("ShaderNodeTexImage")
	tc.image = cor
	nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
if nor is not None and COM_NORMAL:
	tn = nt.nodes.new("ShaderNodeTexImage")
	tn.image = nor
	tn.image.colorspace_settings.name = "Non-Color"
	nm = nt.nodes.new("ShaderNodeNormalMap")
	nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
	nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
obj.data.materials.clear()
obj.data.materials.append(mat)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", use_selection=True, export_image_format="JPEG",
	export_jpeg_quality=88, export_apply=True, export_yup=True)
print("OK", dst, sum(len(p.vertices) - 2 for p in obj.data.polygons))
