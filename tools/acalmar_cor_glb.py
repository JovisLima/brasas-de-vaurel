# Acalma a cor da textura dentro de um .glb sem Blender: puxa o laranja/vermelho vivo (telhados, toldos,
# bases) para barro envelhecido e o branco chapado (rebocos, bordas) para cal suja. Malha, nós,
# materiais, animações e transparência ficam como estão; só as imagens mudam.
# Perfis:
#   "vila"   telhado laranja -> barro escuro gasto; branco -> cal encardida; saturação geral 0,85
#   "fogo"   como "vila", mas mantém o laranja do que brilha (bem claro e saturado)
#   "sino"   só um pouco (o Sino é o ponto de cor da vila)
#   "veio_ferro" rocha de ferro: branco chapado -> pedra cinza, listra vermelha -> ferrugem escura e fosca
#   "miudo"  capim e flores do Tripo: menos saturado e mais escuro, verde puxado para oliva
#   "sem_neve" tira a neve das copas: o branco frio vira agulha de pinheiro verde-musgo (árvore 4 -> 4b)
#   "gente"  moradores e vigias: pele salmão -> pele de verdade; laranja, vermelho e amarelo da roupa menos vivos
# Uso: python3 -I tools/acalmar_cor_glb.py <perfil> <entrada.glb> <saida.glb>
import sys, io
import numpy as np
import pygltflib
from PIL import Image

perfil, ent, sai = sys.argv[1], sys.argv[2], sys.argv[3]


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


DOSE = {"vila": (0.62, 0.72, 0.85), "fogo": (0.62, 0.74, 0.85), "sino": (0.72, 0.93, 0.9)}


def folhas(rgb):
	# variações de copa a partir da mesma árvore: "folha_escura" (verde-musgo fechado) e
	# "folha_outono" (ocre/âmbar apagado). Só mexe onde é verde; tronco e raízes ficam.
	hsv = rgb2hsv(rgb)
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	verde = np.clip(1 - np.abs(hh - 0.25) / 0.13, 0, 1) * np.clip((ss - 0.08) / 0.12, 0, 1)
	if perfil == "folha_escura":
		hh = hh + verde * 0.03
		vv = vv * (1 - 0.3 * verde)
		ss = ss * (1 + 0.05 * verde)
	else:
		hh = hh * (1 - verde) + (0.095 + (hh - 0.25) * 0.4) * verde
		ss = ss * (1 + 0.15 * verde)
		vv = vv * (1 - 0.04 * verde)
	return hsv2rgb(np.stack([hh % 1.0, np.clip(ss, 0, 1), vv], -1))


def sem_neve(rgb):
	# neve = claro e pouco saturado; vira verde-musgo escuro, com o brilho original guardando a variação
	hsv = rgb2hsv(rgb)
	ss, vv = hsv[..., 1], hsv[..., 2]
	neve = np.clip((vv - 0.26) / 0.2, 0, 1) * np.clip(1 - (ss - 0.12) / 0.25, 0, 1)
	agulha = np.array([0.21, 0.27, 0.13]) * (0.75 + 0.5 * vv[..., None])
	rgb = rgb * (1 - neve[..., None]) + agulha * neve[..., None]
	# o verde da árvore 4 é frio (azulado sob a luz do jogo): puxa para o verde-musgo das árvores 7
	return rgb * np.array([1.06, 1.01, 0.8])


def veio_ferro(rgb):
	hsv = rgb2hsv(rgb)
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	dist = np.minimum(np.abs(hh - 0.04), 1 - np.abs(hh - 0.04))
	ferrugem = np.clip(1 - dist / 0.09, 0, 1) * np.clip((ss - 0.2) / 0.2, 0, 1)
	# pedra: cinza morno mais escuro (o branco chapado era o que mais parecia desenho)
	lum = rgb.mean(-1, keepdims=True)
	pedra = lum * np.array([0.98, 0.95, 0.9]) * 0.62 + 0.06
	veio = np.stack([vv * 0.48, vv * 0.3, vv * 0.22], -1) + 0.03
	f = ferrugem[..., None]
	return pedra * (1 - f) + veio * f


def miudo(rgb):
	hsv = rgb2hsv(rgb)
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	verde = np.clip(1 - np.abs(hh - 0.22) / 0.12, 0, 1)
	hh = hh * (1 - verde) + (0.2 + (hh - 0.22) * 0.5) * verde
	roxo = np.clip(1 - np.abs(hh - 0.8) / 0.1, 0, 1)
	ss = ss * (0.58 - 0.2 * roxo)
	vv = vv * 0.82
	return hsv2rgb(np.stack([hh % 1.0, np.clip(ss, 0, 1), vv], -1))


def gente(rgb):
	hsv = rgb2hsv(rgb)
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	perto = np.minimum(np.abs(hh - 0.035), 1 - np.abs(hh - 0.035))
	quente = np.clip(1 - (perto - 0.03) / 0.05, 0, 1)
	# pele: salmão claro, nem branco nem vermelho cheio
	pele = quente * np.clip((vv - 0.6) / 0.2, 0, 1) * np.clip((ss - 0.2) / 0.1, 0, 1) * np.clip((0.78 - ss) / 0.1, 0, 1)
	volta = np.where(hh > 0.5, hh - 1, hh)
	hh = (volta + (0.062 - volta) * 0.7 * pele) % 1.0
	ss = ss * (1 - 0.3 * pele)
	vivo = np.clip((ss - 0.55) / 0.25, 0, 1) * (1 - pele)
	ss = ss * (1 - 0.25 * vivo)
	vv = vv * (1 - 0.1 * vivo - 0.05 * pele)
	return hsv2rgb(np.stack([hh, np.clip(ss, 0, 1), vv], -1))


def acalmar(rgb):
	if perfil == "gente":
		return gente(rgb)
	if perfil == "veio_ferro":
		return veio_ferro(rgb)
	if perfil == "miudo":
		return miudo(rgb)
	if perfil == "sem_neve":
		return sem_neve(rgb)
	if perfil.startswith("folha_"):
		return folhas(rgb)
	hsv = rgb2hsv(rgb)
	hh, ss, vv = hsv[..., 0], hsv[..., 1], hsv[..., 2]
	sat_lar, escurece, sat_geral = DOSE[perfil]
	# faixa laranja/vermelha (0,94..0,11), só onde já é saturada
	dist = np.minimum(np.abs(hh - 0.04), 1 - np.abs(hh - 0.04))
	laranja = np.clip(1 - dist / 0.075, 0, 1) * np.clip((ss - 0.25) / 0.25, 0, 1)
	if perfil == "fogo":
		laranja = laranja * (1 - np.clip((vv - 0.85) / 0.1, 0, 1) * np.clip((ss - 0.6) / 0.2, 0, 1))
	ss = ss * (1 - laranja * (1 - sat_lar))
	vv = vv * (1 - laranja * (1 - escurece))
	hh = np.where(laranja > 0, (hh + laranja * 0.02) % 1.0, hh)
	# branco chapado -> cal encardida (morno, um pouco mais escuro)
	# (misturado em RGB: misturar o matiz de um branco azulado passava pelo verde)
	claro = np.clip((vv - 0.62) / 0.2, 0, 1) * np.clip(1 - ss / 0.32, 0, 1)
	ss = ss * sat_geral
	rgb = hsv2rgb(np.stack([hh, ss, vv], -1))
	if perfil != "sino":
		lum = rgb.mean(-1, keepdims=True)
		cal = lum * np.array([1.0, 0.94, 0.84]) * 0.74
		rgb = rgb * (1 - claro[..., None]) + cal * claro[..., None]
	return rgb


g = pygltflib.GLTF2().load(ent)
blob = bytearray(g.binary_blob())
novos = {}
for i, img in enumerate(g.images):
	if img.bufferView is None:
		continue
	bv = g.bufferViews[img.bufferView]
	dados = bytes(blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength])
	im = Image.open(io.BytesIO(dados))
	# pula mapas que não são cor (normal, rugosidade): só imagens usadas como baseColor
	usada_cor = False
	for m in g.materials:
		pbr = m.pbrMetallicRoughness
		if pbr and pbr.baseColorTexture is not None and g.textures[pbr.baseColorTexture.index].source == i:
			usada_cor = True
	if not usada_cor:
		continue
	modo = im.mode
	a = np.asarray(im.convert("RGBA")).astype(np.float32) / 255.0
	rgb = acalmar(a[..., :3])
	out = np.concatenate([np.clip(rgb, 0, 1), a[..., 3:]], -1)
	res = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
	b = io.BytesIO()
	if img.mimeType == "image/jpeg" or modo == "RGB":
		res.convert("RGB").save(b, "JPEG", quality=92)
		img.mimeType = "image/jpeg"
	else:
		res.save(b, "PNG", optimize=True)
		img.mimeType = "image/png"
	novos[img.bufferView] = b.getvalue()

# remonta o buffer com as imagens novas (alinhado a 4 bytes)
saida = bytearray()
for k, bv in enumerate(g.bufferViews):
	if k in novos:
		dados = novos[k]
	else:
		dados = bytes(blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength])
	while len(saida) % 4:
		saida.append(0)
	bv.byteOffset = len(saida)
	bv.byteLength = len(dados)
	saida += dados
while len(saida) % 4:
	saida.append(0)
g.buffers[0].byteLength = len(saida)
g.set_binary_blob(bytes(saida))
g.save_binary(sai)
print("ok", sai, len(novos), "imagens")
