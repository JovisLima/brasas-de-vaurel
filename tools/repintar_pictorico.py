# Repinta a textura de cor de .glb no estilo pictórico semi-realista (como o PR 106 fez com os modelos do
# Tripo): oclusão e normal assadas no Blender, menos saturação, vermelho vivo puxado para terracota,
# luz pintada de cima (quente) e de baixo (fria) e filtro de pincel (Kuwahara). Só a imagem dentro do
# .glb muda: malha, nós, materiais e animações ficam como estão. A transparência (folhas) é mantida.
# Perfis: "arvore" (copa mais calma e variada, tronco marrom-acinzentado), "pedra" (mais cinza,
# frestas fundas), "tenda" (lona encardida bege e terracota no lugar do branco com vermelho chapado).
# Uso (Blender como módulo: uv venv -p 3.11; uv pip install bpy pygltflib pillow numpy):
#   python -I tools/repintar_pictorico.py <perfil> <entrada.glb> <saida.glb> [lado_bake=512]
import sys, io, math
import numpy as np
import bpy
import pygltflib
from PIL import Image

perfil, ent, sai = sys.argv[1], sys.argv[2], sys.argv[3]
LADO_BAKE = int(sys.argv[4]) if len(sys.argv) > 4 else 512


def rgb2hsv(c):
	r, g, b = c[..., 0], c[..., 1], c[..., 2]
	mx = c.max(-1); mn = c.min(-1); d = mx - mn + 1e-6
	h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6.0
	s = np.where(mx > 0, (mx - mn) / (mx + 1e-6), 0)
	return np.stack([h, s, mx], -1)


def hsv2rgb(x):
	h, s, v = x[..., 0] * 6, x[..., 1], x[..., 2]
	i = np.floor(h).astype(int) % 6; f = h - np.floor(h)
	p = v * (1 - s); q = v * (1 - s * f); t = v * (1 - s * (1 - f))
	r = np.select([i == k for k in range(6)], [v, q, p, p, t, v])
	g = np.select([i == k for k in range(6)], [t, v, v, q, p, p])
	b = np.select([i == k for k in range(6)], [p, p, t, v, v, q])
	return np.stack([r, g, b], -1)


def box(a, r):
	p = np.pad(a, ((r + 1, r), (r + 1, r), (0, 0)), mode='edge')
	c = p.cumsum(0).cumsum(1)
	k = 2 * r + 1
	return (c[k:, k:] - c[:-k, k:] - c[k:, :-k] + c[:-k, :-k]) / (k * k)


def kuwahara(rgb, r):
	m = box(rgb, max(r // 2, 1))
	v = (box(rgb * rgb, max(r // 2, 1)) - m * m).sum(2)
	d = r // 2
	best = None; out = np.zeros_like(rgb)
	for oy, ox in [(-d, -d), (-d, d), (d, -d), (d, d)]:
		mm = np.roll(np.roll(m, oy, 0), ox, 1); vv = np.roll(np.roll(v, oy, 0), ox, 1)
		if best is None:
			best = vv.copy(); out[:] = mm
		else:
			sel = vv < best
			best = np.where(sel, vv, best); out = np.where(sel[..., None], mm, out)
	return out


def repintar(cor, ao, nz):
	hsv = rgb2hsv(np.clip(cor, 0, 1))
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	vermelho = np.clip(1 - np.minimum(hh, 1 - hh) / 0.08, 0, 1)
	verde = np.clip(1 - np.abs(hh - 0.3) / 0.12, 0, 1)
	if perfil == "arvore":
		# verde vivo e chapado -> oliva/verde-acinzentado; vermelho das raízes/tronco -> marrom
		ss = ss * (0.84 - 0.1 * verde) * (1 - 0.45 * vermelho)
		hh = (hh + 0.03 * vermelho - 0.015 * verde) % 1.0
		vv = vv * (0.95 - 0.1 * vermelho - 0.06 * verde)
	elif perfil == "pedra":
		ss = ss * 0.6 * (1 - 0.3 * vermelho)
		hh = (hh + 0.02 * vermelho) % 1.0
		vv = vv * 0.96
	elif perfil == "tenda":
		# branco -> lona bege encardida; vermelho chapado -> terracota desbotado
		# lona azulada/acinzentada -> bege: tons frios viram o ocre claro da lona
		frio = np.clip(1 - np.abs(hh - 0.6) / 0.14, 0, 1) * np.clip(vv / 0.35, 0, 1)
		bege = hsv2rgb(np.stack([np.full_like(hh, 0.085), np.full_like(hh, 0.32), np.clip(vv * 1.12, 0, 1)], -1))
		claro = np.clip((vv - 0.62) / 0.3, 0, 1) * np.clip(1 - ss / 0.25, 0, 1)
		hh = np.where(claro > 0, hh * (1 - claro) + 0.09 * claro, hh)
		ss = ss * (1 - claro) + 0.28 * claro
		vv = vv * (1 - 0.2 * claro)
		hh = (hh + 0.035 * vermelho) % 1.0
		ss = ss * (1 - 0.35 * vermelho)
		vv = vv * (1 - 0.18 * vermelho)
	else:
		ss = ss * 0.68 * (1 - 0.25 * vermelho)
		hh = (hh + 0.025 * vermelho) % 1.0
		vv = vv * (0.94 - 0.08 * vermelho)
	cor = hsv2rgb(np.stack([hh, ss, vv], -1))
	if perfil == "tenda":
		# mistura em RGB (misturar o matiz passava pelo verde)
		cor = cor * (1 - frio[..., None]) + bege * frio[..., None]
	fresta = 0.5 if perfil == "pedra" else 0.38
	cor = cor * ((1 - fresta) + fresta * ao)
	cor = cor * (0.86 + 0.26 * np.clip(nz, 0, 1))
	quente = np.array([1.02, 0.99, 0.94]); frio = np.array([0.93, 0.95, 1.02])
	cor = cor * (frio + (quente - frio) * np.clip(nz, 0, 1))
	if perfil == "tenda":
		# manchas de encardido em escala grande
		h, w = cor.shape[:2]
		rng = np.random.default_rng(7)
		ruido = np.array(Image.fromarray((rng.random((max(h // 64, 2), max(w // 64, 2))) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)) / 255.0
		cor = cor * (0.86 + 0.14 * ruido[..., None]) * np.array([1.0, 0.97, 0.92])
	return kuwahara(np.clip(cor, 0, 1), 6 if min(cor.shape[:2]) >= 1024 else 4)


# ---- glb original
g = pygltflib.GLTF2().load(ent)
blob = g.binary_blob()
def bv_bytes(i):
	bv = g.bufferViews[i]
	return bytes(blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength])
cores = set()
for m in g.materials:
	if m.pbrMetallicRoughness and m.pbrMetallicRoughness.baseColorTexture is not None:
		cores.add(g.textures[m.pbrMetallicRoughness.baseColorTexture.index].source)
orig_bytes = {i: bv_bytes(g.images[i].bufferView) for i in cores}

# ---- bake no Blender
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=ent)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 12
malhas = [o for o in sc.objects if o.type == 'MESH']
# imagem do Blender -> índice no glb (pelo conteúdo empacotado)
def indice_de(img):
	if img.packed_file is None:
		return None
	d = bytes(img.packed_file.data)
	for i, b in orig_bytes.items():
		if b == d:
			return i
	return None
acum = {}  # índice -> [soma ao, soma nz, cont] no tamanho do bake
for o in malhas:
	for slot in o.material_slots:
		mat = slot.material
		if mat is None or not mat.use_nodes:
			continue
		nt = mat.node_tree
		bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
		if bsdf is None or not bsdf.inputs['Base Color'].links:
			continue
		texn = bsdf.inputs['Base Color'].links[0].from_node
		if texn.type != 'TEX_IMAGE' or texn.image is None:
			continue
		idx = indice_de(texn.image)
		if idx is None:
			continue
		bpy.context.view_layer.objects.active = o
		for x in sc.objects:
			x.select_set(x == o)
		mapas = {}
		for tipo in ('AO', 'NORMAL'):
			im = bpy.data.images.new('b_' + tipo, LADO_BAKE, LADO_BAKE, float_buffer=True)
			im.colorspace_settings.name = 'Non-Color'
			# fundo neutro onde não há UV
			im.pixels.foreach_set(np.tile(np.array([1.0, 1.0, 1.0, 1.0] if tipo == 'AO' else [0.5, 0.5, 1.0, 1.0], np.float32), LADO_BAKE * LADO_BAKE))
			for s2 in o.material_slots:
				if s2.material and s2.material.use_nodes:
					no = s2.material.node_tree.nodes.new('ShaderNodeTexImage'); no.image = im; no.name = 'bake_alvo'
					s2.material.node_tree.nodes.active = no
			if tipo == 'NORMAL':
				sc.render.bake.normal_space = 'OBJECT'
			try:
				bpy.ops.object.bake(type=tipo, margin=4, use_clear=False)
			except Exception as e:
				print('bake falhou', o.name, e)
			a = np.array(im.pixels[:], dtype=np.float32).reshape(LADO_BAKE, LADO_BAKE, 4)[::-1]  # topo em cima
			mapas[tipo] = a
			for s2 in o.material_slots:
				if s2.material and s2.material.use_nodes:
					n = s2.material.node_tree.nodes.get('bake_alvo')
					if n:
						s2.material.node_tree.nodes.remove(n)
		ao = mapas['AO'][..., 0]
		nz = mapas['NORMAL'][..., 2]  # Z do Blender = para cima, em 0..1
		if idx not in acum:
			acum[idx] = [ao.copy(), nz.copy(), 1]
		else:
			acum[idx][0] = np.minimum(acum[idx][0], ao)
			acum[idx][1] = (acum[idx][1] * acum[idx][2] + nz) / (acum[idx][2] + 1)
			acum[idx][2] += 1

# ---- nova imagem e troca dentro do glb
novos = {}
for idx, (ao, nz, _) in acum.items():
	im = Image.open(io.BytesIO(orig_bytes[idx]))
	tem_alfa = im.mode in ('RGBA', 'LA') or (im.mode == 'P' and 'transparency' in im.info)
	im = im.convert('RGBA')
	W, H = im.size
	arr = np.asarray(im).astype(np.float32) / 255.0
	ao_r = np.asarray(Image.fromarray((np.clip(ao, 0, 1) * 255).astype(np.uint8)).resize((W, H), Image.BILINEAR)).astype(np.float32)[..., None] / 255.0
	nz_r = np.asarray(Image.fromarray((np.clip(nz, 0, 1) * 255).astype(np.uint8)).resize((W, H), Image.BILINEAR)).astype(np.float32)[..., None] / 255.0
	cor = repintar(arr[..., :3], ao_r, nz_r)
	out = io.BytesIO()
	if tem_alfa:
		Image.fromarray(np.concatenate([(cor * 255).astype(np.uint8), (arr[..., 3:] * 255).astype(np.uint8)], -1), 'RGBA').save(out, 'PNG', optimize=True)
		mime = 'image/png'
	else:
		Image.fromarray((cor * 255).astype(np.uint8), 'RGB').save(out, 'JPEG', quality=88)
		mime = 'image/jpeg'
	novos[idx] = (out.getvalue(), mime)

# reconstrói o buffer: copia cada bufferView, trocando os das imagens repintadas
img_bv = {g.images[i].bufferView: i for i in novos}
dados = bytearray()
for k, bv in enumerate(g.bufferViews):
	b = novos[img_bv[k]][0] if k in img_bv else bv_bytes(k)
	while len(dados) % 4:
		dados.append(0)
	bv.byteOffset = len(dados)
	bv.byteLength = len(b)
	bv.buffer = 0
	dados.extend(b)
while len(dados) % 4:
	dados.append(0)
for i, (_, mime) in novos.items():
	g.images[i].mimeType = mime
g.buffers = [pygltflib.Buffer(byteLength=len(dados))]
g.set_binary_blob(bytes(dados))
g.save_binary(sai)
print('ok', ent.split('/')[-1], 'imagens', len(novos))
