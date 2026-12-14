# Converte os penhascos e ruínas modulares do usuário (.fbx do Tripo, 1,5 a 2,5 milhões de triângulos)
# em .glb leves para o jogo: malha reduzida (Decimate), textura de cor e de relevo (normal) em JPEG.
# Os nomes dos modelos continuam os do usuário (cliff_wall_tall.glb etc.).
# Uso (Blender como módulo Python, pip install bpy pillow):
#   python -I tools/importar_penhascos.py <pasta dos .fbx/.png> <pasta das texturas extras> <saída> [lado=1024]
import sys, os, bpy
from PIL import Image

ORIG, EXTRA, SAIDA = sys.argv[1], sys.argv[2], sys.argv[3]
LADO = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
TMP = os.path.join(SAIDA, "_tmp")
os.makedirs(TMP, exist_ok=True)

# nome: [fbx, cor, normal ou None, triângulos]
PECAS = {
	"cliff_wall_tall": ["cliff_wall_tall (1).fbx", "cliff_wall_tall (1).png", "cliff_wall_tall (3).png", 9000],
	"cliff_corner": ["cliff_corner (1).fbx", "cliff_corner (1).png", "cliff_corner (3).png", 9000],
	"cliff_low_ridge": ["cliff_low_ridge (1).fbx", "cliff_low_ridge (1).png", "cliff_low_ridge (3).png", 5000],
	"ruined_stone_wall": ["ruined_stone_wall (1).fbx", "ruined_stone_wall (1).png", "ruined_stone_wall (3).png", 6000],
	"ruined_stone_arch": ["ruined_stone_arch.fbx", "ruined_stone_arch.png", None, 12000],
	"broken_columns_cluster": ["broken_columns_cluster (1).fbx", "broken_columns_cluster (1).png", "broken_columns_cluster (3).png", 9000],
}


def achar(nome):
	for pasta in (ORIG, EXTRA):
		p = os.path.join(pasta, nome)
		if os.path.exists(p):
			return p
	raise FileNotFoundError(nome)


def jpg(src, dst, normal=False):
	im = Image.open(src).convert("RGB")
	if max(im.size) > LADO:
		im = im.resize((LADO, LADO), Image.LANCZOS)
	im.save(dst, "JPEG", quality=92 if normal else 88)
	return dst


for nome, (fbx, cor, nor, tris) in PECAS.items():
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.fbx(filepath=achar(fbx))
	obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	atual = sum(len(p.vertices) - 2 for p in obj.data.polygons)
	if atual > tris:
		mod = obj.modifiers.new("reduzir", "DECIMATE")
		mod.ratio = tris / atual
		bpy.ops.object.modifier_apply(modifier=mod.name)
	# material novo: só cor + normal, fosco
	mat = bpy.data.materials.new(nome)
	mat.use_nodes = True
	nt = mat.node_tree
	bsdf = nt.nodes["Principled BSDF"]
	bsdf.inputs["Roughness"].default_value = 0.92
	bsdf.inputs["Metallic"].default_value = 0.0
	tc = nt.nodes.new("ShaderNodeTexImage")
	tc.image = bpy.data.images.load(jpg(achar(cor), os.path.join(TMP, nome + "_cor.jpg")))
	nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
	if nor:
		tn = nt.nodes.new("ShaderNodeTexImage")
		tn.image = bpy.data.images.load(jpg(achar(nor), os.path.join(TMP, nome + "_normal.jpg"), True))
		tn.image.colorspace_settings.name = "Non-Color"
		nm = nt.nodes.new("ShaderNodeNormalMap")
		nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
		nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
	obj.data.materials.clear()
	obj.data.materials.append(mat)
	obj.name = nome
	bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, nome + ".glb"), export_format="GLB",
		export_yup=True, export_image_format="JPEG", export_apply=True, use_selection=False)
	print("feito", nome, atual, "->", sum(len(p.vertices) - 2 for p in obj.data.polygons))
