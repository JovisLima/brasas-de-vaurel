# Converte os kits de rochas do Meshy (um .fbx com 4 rochas numa grade 2 x 2) em um .glb por kit com
# 4 nós, um por rocha ("a", "b", "c", "d"), cada um com a base no chão e centrado em x/z, a face
# trabalhada para +Z do .glb. Textura de cor e de relevo (normal) em JPEG, divididas pelas 4 rochas.
# Usado pelos paredões (scripts/lajes.gd) como peças "<kit>#<índice>".
# Uso (Blender como módulo Python: pip install bpy pillow):
#   python -I tools/importar_rochas_meshy.py <pasta com as pastas *_texture_fbx> <saída> [lado=2048]
import sys, os, glob, bpy, bmesh
from mathutils import Vector
from PIL import Image

ORIG, SAIDA = sys.argv[1], sys.argv[2]
LADO = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
TMP = os.path.join(SAIDA, "_tmp")
os.makedirs(TMP, exist_ok=True)

# nome do kit no jogo: parte do nome do arquivo do Meshy
KITS = {
	"pen_musgo": "Mossy_Stone_Cliffs",
	"pen_ruina": "Mossbound_Stone_Ruins",
	"pen_laje": "Mossy_Stone_Platforms",
}


def jpg(src, dst, normal=False):
	im = Image.open(src).convert("RGB")
	if max(im.size) > LADO:
		im = im.resize((LADO, LADO), Image.LANCZOS)
	im.save(dst, "JPEG", quality=92 if normal else 88)
	return dst


for kit, parte in KITS.items():
	fbx = glob.glob(os.path.join(ORIG, "*%s*" % parte, "*.fbx"))[0]
	base = fbx[:-4]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.fbx(filepath=fbx)
	obj = [o for o in bpy.data.objects if o.type == "MESH"][0]
	bpy.context.view_layer.objects.active = obj
	obj.select_set(True)
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	# separa as ilhas e junta por casa da grade (x: esquerda/direita, z: fila de cima/de baixo)
	bpy.ops.object.mode_set(mode="EDIT")
	bpy.ops.mesh.select_all(action="SELECT")
	bpy.ops.mesh.separate(type="LOOSE")
	bpy.ops.object.mode_set(mode="OBJECT")
	casas = {}
	for o in [o for o in bpy.data.objects if o.type == "MESH"]:
		c = sum((o.matrix_world @ v.co for v in o.data.vertices), Vector()) / max(len(o.data.vertices), 1)
		casas.setdefault((0 if c.z > 0 else 1, 0 if c.x < 0 else 1), []).append(o)
	assert len(casas) == 4, "esperava 4 rochas em %s, achei %d" % (kit, len(casas))
	# lascas soltas longe da rocha principal (ficavam boiando e aumentavam a caixa da peça): fora
	for chave, partes in casas.items():
		maior = max(partes, key=lambda o: len(o.data.vertices))
		vs = [maior.matrix_world @ v.co for v in maior.data.vertices]
		mn = Vector([min(v[k] for v in vs) for k in range(3)]) - Vector((0.02, 0.02, 0.02))
		mx = Vector([max(v[k] for v in vs) for k in range(3)]) + Vector((0.02, 0.02, 0.02))
		manter = []
		for o in partes:
			c = sum((o.matrix_world @ v.co for v in o.data.vertices), Vector()) / max(len(o.data.vertices), 1)
			if o == maior or all(mn[k] <= c[k] <= mx[k] for k in range(3)):
				manter.append(o)
			else:
				bpy.data.objects.remove(o)
		casas[chave] = manter
	# material novo: cor + normal, fosco
	mat = bpy.data.materials.new(kit)
	mat.use_nodes = True
	nt = mat.node_tree
	bsdf = nt.nodes["Principled BSDF"]
	bsdf.inputs["Roughness"].default_value = 0.92
	bsdf.inputs["Metallic"].default_value = 0.0
	tc = nt.nodes.new("ShaderNodeTexImage")
	tc.image = bpy.data.images.load(jpg(base + ".png", os.path.join(TMP, kit + "_cor.jpg")))
	nt.links.new(tc.outputs["Color"], bsdf.inputs["Base Color"])
	tn = nt.nodes.new("ShaderNodeTexImage")
	tn.image = bpy.data.images.load(jpg(base + "_normal.png", os.path.join(TMP, kit + "_normal.jpg"), True))
	tn.image.colorspace_settings.name = "Non-Color"
	nm = nt.nodes.new("ShaderNodeNormalMap")
	nt.links.new(tn.outputs["Color"], nm.inputs["Color"])
	nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
	nomes = "abcd"
	for i, chave in enumerate(sorted(casas)):
		partes = casas[chave]
		bpy.ops.object.select_all(action="DESELECT")
		for o in partes:
			o.select_set(True)
		bpy.context.view_layer.objects.active = partes[0]
		if len(partes) > 1:
			bpy.ops.object.join()
		o = bpy.context.view_layer.objects.active
		vs = [o.matrix_world @ v.co for v in o.data.vertices]
		mn = Vector([min(v[k] for v in vs) for k in range(3)])
		mx = Vector([max(v[k] for v in vs) for k in range(3)])
		centro = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
		for v in o.data.vertices:
			v.co = o.matrix_world.inverted() @ ((o.matrix_world @ v.co) - centro)
		o.location = (0, 0, 0)
		o.data.materials.clear()
		o.data.materials.append(mat)
		o.name = nomes[i]
		o.data.name = kit + "_" + nomes[i]
		print(kit, nomes[i], len(o.data.polygons), "faces, tamanho", tuple(round(a, 3) for a in (mx - mn)))
	bpy.ops.export_scene.gltf(filepath=os.path.join(SAIDA, kit + ".glb"), export_format="GLB",
		export_yup=True, export_image_format="JPEG", export_apply=True, use_selection=False)
	print("gravado", kit)
