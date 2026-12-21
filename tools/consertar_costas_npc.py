# Conserta as costas dos NPCs do Meshy (Ivo, Ilda...): a textura gerada saiu com um xadrez de
# retalhos brancos e vermelhos nas costas da camisa (a projeção de trás falhou). Sem Blender nem Meshy:
# para cada texel de um triângulo virado para trás, na faixa da camisa, pega a cor da FRENTE no mesmo
# (x, y) do corpo (espelho pelo eixo Z) e pinta por cima. Tiras, cintos e o que for escuro ficam.
# Uso: python3 -I tools/consertar_costas_npc.py <entrada.glb> <saida.glb> [y_min y_max] [tudo]
# (y_min/y_max em frações da altura). Feitos: ivo 0.64 0.85, ilda 0.61 0.85. Na Bia (vestido) não adiantou: as manchas das costas
# ficaram (tentado com tudo lisa).
import sys, io
import numpy as np
import pygltflib
from PIL import Image, ImageFilter

ent, sai = sys.argv[1], sys.argv[2]
f0 = float(sys.argv[3]) if len(sys.argv) > 3 else 0.5
f1 = float(sys.argv[4]) if len(sys.argv) > 4 else 0.85
# "tudo": troca também o que é escuro (vestido claro com manchas escuras, como a Bia)
opcoes = sys.argv[5:]
tudo = "tudo" in opcoes
# "lisa": as costas levam a cor mediana da frente em cada altura (sem copiar bolsos e ervas da frente)
lisa = "lisa" in opcoes
# "inverter": modelo virado para -Z (a frente é o outro lado)
inverter = "inverter" in opcoes

g = pygltflib.GLTF2().load(ent)
blob = bytearray(g.binary_blob())


def ler(acc_i):
	a = g.accessors[acc_i]
	bv = g.bufferViews[a.bufferView]
	n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a.type]
	dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a.componentType]
	off = (bv.byteOffset or 0) + (a.byteOffset or 0)
	stride = bv.byteStride or (n * np.dtype(dt).itemsize)
	if stride == n * np.dtype(dt).itemsize:
		return np.frombuffer(bytes(blob[off:off + a.count * stride]), dt).reshape(a.count, n)
	raw = np.frombuffer(bytes(blob[off:off + a.count * stride]), np.uint8).reshape(a.count, stride)
	return raw[:, :n * np.dtype(dt).itemsize].copy().view(dt).reshape(a.count, n)


prim = g.meshes[0].primitives[0]
pos = ler(prim.attributes.POSITION).astype(np.float64)
if inverter:
	pos[:, 2] *= -1.0
	pos[:, 0] *= -1.0
uv = ler(prim.attributes.TEXCOORD_0).astype(np.float64)
tri = ler(prim.indices).reshape(-1, 3).astype(np.int64)
mat = g.materials[prim.material]
src = g.textures[mat.pbrMetallicRoughness.baseColorTexture.index].source
img = g.images[src]
bv = g.bufferViews[img.bufferView]
tex = np.asarray(Image.open(io.BytesIO(bytes(blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]))).convert("RGB")).copy()
H, W = tex.shape[:2]

alt = pos[:, 1].max() - pos[:, 1].min()
y0 = pos[:, 1].min()
p0, p1, p2 = pos[tri[:, 0]], pos[tri[:, 1]], pos[tri[:, 2]]
# normal pelas normais dos vértices (o Meshy deixa triângulos com a ordem trocada; o produto vetorial
# apontava para dentro neles e as manchas desses triângulos ficavam)
if prim.attributes.NORMAL is not None:
	vn = ler(prim.attributes.NORMAL).astype(np.float64)
	if inverter:
		vn[:, 2] *= -1.0
		vn[:, 0] *= -1.0
	nrm = vn[tri[:, 0]] + vn[tri[:, 1]] + vn[tri[:, 2]]
else:
	nrm = np.cross(p1 - p0, p2 - p0)
nrm /= np.linalg.norm(nrm, axis=1, keepdims=True) + 1e-12
cy = (p0[:, 1] + p1[:, 1] + p2[:, 1]) / 3 - y0


def amostrar(u, v):
	x = np.clip((u % 1.0) * W, 0, W - 1).astype(int)
	y = np.clip((v % 1.0) * H, 0, H - 1).astype(int)
	return tex[y, x]


# mapa da frente: projeção ortográfica dos triângulos virados para +Z (o mais à frente vence)
G = 512
xmin, xmax = pos[:, 0].min(), pos[:, 0].max()
def gx(x): return (x - xmin) / (xmax - xmin) * (G - 1)
def gy(y): return (y - y0) / alt * (G - 1)
frente = np.zeros((G, G, 3), np.float64)
zbuf = np.full((G, G), -1e9)
cheio = np.zeros((G, G), bool)
for t in np.where(nrm[:, 2] > 0.2)[0]:
	a, b, c = pos[tri[t]]
	ua, ub, uc = uv[tri[t]]
	xs = np.array([gx(a[0]), gx(b[0]), gx(c[0])]); ys = np.array([gy(a[1]), gy(b[1]), gy(c[1])])
	ix0, ix1 = int(max(xs.min(), 0)), int(min(xs.max() + 1, G - 1))
	iy0, iy1 = int(max(ys.min(), 0)), int(min(ys.max() + 1, G - 1))
	if ix1 < ix0 or iy1 < iy0:
		continue
	X, Y = np.meshgrid(np.arange(ix0, ix1 + 1) + 0.5, np.arange(iy0, iy1 + 1) + 0.5)
	d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
	if abs(d) < 1e-9:
		continue
	l0 = ((ys[1] - ys[2]) * (X - xs[2]) + (xs[2] - xs[1]) * (Y - ys[2])) / d
	l1 = ((ys[2] - ys[0]) * (X - xs[2]) + (xs[0] - xs[2]) * (Y - ys[2])) / d
	l2 = 1 - l0 - l1
	dentro = (l0 >= -0.01) & (l1 >= -0.01) & (l2 >= -0.01)
	if not dentro.any():
		continue
	z = l0 * a[2] + l1 * b[2] + l2 * c[2]
	u = l0 * ua[0] + l1 * ub[0] + l2 * uc[0]
	v = l0 * ua[1] + l1 * ub[1] + l2 * uc[1]
	jj, ii = np.where(dentro)
	for j, i in zip(jj, ii):
		gyy, gxx = iy0 + j, ix0 + i
		if z[j, i] > zbuf[gyy, gxx]:
			zbuf[gyy, gxx] = z[j, i]
			frente[gyy, gxx] = amostrar(np.array([u[j, i]]), np.array([v[j, i]]))[0]
			cheio[gyy, gxx] = True
# o que é escuro ou cinza na frente (avental, tiras, lenço) não vai para as costas: cada célula escura pega a
# cor clara mais perto na mesma linha (a camisa ao lado)
mx = frente.max(-1); mn = frente.min(-1)
sat = (mx - mn) / np.maximum(mx, 1)
# camisa: clara (branca) ou de cor viva; avental e tiras são cinza/marrom apagado
claro = cheio & ((frente.mean(-1) > 135) | ((sat > 0.35) & (mx > 90)))
for yy in range(G):
	xs_ok = np.where(claro[yy])[0]
	if xs_ok.size == 0:
		continue
	for xx in np.where(cheio[yy] & ~claro[yy])[0]:
		frente[yy, xx] = frente[yy, xs_ok[np.argmin(np.abs(xs_ok - xx))]]
if lisa:
	for yy in range(G):
		ok = np.where(claro[yy])[0]
		if ok.size:
			frente[yy, cheio[yy]] = np.median(frente[yy, ok], axis=0)
# suaviza o mapa da frente (tira detalhe fino: botões, rugas) e preenche buracos
fr = Image.fromarray(np.clip(frente, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))
frente = np.asarray(fr).astype(np.float64)

# pinta as costas
saida = tex.astype(np.float64)
mudou = 0
alvo = np.where((nrm[:, 2] < -0.25) & (cy > f0 * alt) & (cy < f1 * alt))[0]
for t in alvo:
	a, b, c = pos[tri[t]]
	ta, tb, tc = uv[tri[t]] * [W, H]
	xs = np.array([ta[0], tb[0], tc[0]]); ys = np.array([ta[1], tb[1], tc[1]])
	ix0, ix1 = int(max(np.floor(xs.min()) - 1, 0)), int(min(np.ceil(xs.max()) + 1, W - 1))
	iy0, iy1 = int(max(np.floor(ys.min()) - 1, 0)), int(min(np.ceil(ys.max()) + 1, H - 1))
	if ix1 < ix0 or iy1 < iy0:
		continue
	X, Y = np.meshgrid(np.arange(ix0, ix1 + 1) + 0.5, np.arange(iy0, iy1 + 1) + 0.5)
	d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
	if abs(d) < 1e-9:
		continue
	l0 = ((ys[1] - ys[2]) * (X - xs[2]) + (xs[2] - xs[1]) * (Y - ys[2])) / d
	l1 = ((ys[2] - ys[0]) * (X - xs[2]) + (xs[0] - xs[2]) * (Y - ys[2])) / d
	l2 = 1 - l0 - l1
	# um pouco além da borda do triângulo, para não sobrar fio da cor velha na costura
	dentro = (l0 >= -0.15) & (l1 >= -0.15) & (l2 >= -0.15)
	if not dentro.any():
		continue
	px = l0 * a[0] + l1 * b[0] + l2 * c[0]
	py = l0 * a[1] + l1 * b[1] + l2 * c[1]
	fx = np.clip(gx(px), 0, G - 1).astype(int); fy = np.clip(gy(py), 0, G - 1).astype(int)
	cor_f = frente[fy, fx]
	sub = saida[iy0:iy1 + 1, ix0:ix1 + 1]
	velho = tex[iy0:iy1 + 1, ix0:ix1 + 1].astype(np.float64)
	# fica o que é escuro (tiras, cinto, avental) e o que já bate com a frente
	lum = velho.mean(-1)
	dif = np.abs(velho - cor_f).sum(-1)
	troca = dentro & ((lum > 70) | tudo) & (dif > 60) & (cor_f.mean(-1) > 40)
	# a frente leva a sombra/luz da textura de trás (só a cor muda)
	luz = np.clip(lum / np.maximum(cor_f.mean(-1), 1), 0.75, 1.15)[..., None]
	nova = np.clip(cor_f * np.where(velho.mean(-1, keepdims=True) > 150, 1.0, luz), 0, 255)
	sub[troca] = nova[troca]
	mudou += int(troca.sum())

res = Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8))
b = io.BytesIO()
res.save(b, "JPEG", quality=92)
img.mimeType = "image/jpeg"
novos = {img.bufferView: b.getvalue()}
out = bytearray()
for k, bvv in enumerate(g.bufferViews):
	dados = novos[k] if k in novos else bytes(blob[bvv.byteOffset or 0:(bvv.byteOffset or 0) + bvv.byteLength])
	while len(out) % 4:
		out.append(0)
	bvv.byteOffset = len(out)
	bvv.byteLength = len(dados)
	out += dados
while len(out) % 4:
	out.append(0)
g.buffers[0].byteLength = len(out)
g.set_binary_blob(bytes(out))
g.save_binary(sai)
print("ok", sai, mudou, "texels")
