#!/usr/bin/env python3
# Tons de pele do personagem base: acha os texels de pele (rosto, pescoço, braços e mãos, pelos ossos e pela cor)
# e grava uma textura por tom, para o jogo trocar a textura de cor (sem shader).
# Uso: python3 tools/pele_jogador.py jog_base_x.glb pasta_saida prefixo
import sys, io, numpy as np, pygltflib
from PIL import Image, ImageDraw, ImageFilter
import colorsys

src, pasta, pref = sys.argv[1], sys.argv[2], sys.argv[3]
g = pygltflib.GLTF2().load(src); blob = g.binary_blob()
def acc(i):
    a = g.accessors[i]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a.type]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a.componentType]
    bv = g.bufferViews[a.bufferView]; off = (bv.byteOffset or 0) + (a.byteOffset or 0)
    tam = np.dtype(dt).itemsize * n
    if bv.byteStride and bv.byteStride != tam:  # dados intercalados (glb exportado pela Godot)
        bruto = np.frombuffer(blob, np.uint8, bv.byteStride * (a.count - 1) + tam, off)
        r = np.lib.stride_tricks.as_strided(bruto, (a.count, tam), (bv.byteStride, 1)).copy().view(dt)
    else:
        r = np.frombuffer(blob, dt, a.count * n, off)
    return r.reshape(-1, n) if n > 1 else r.reshape(-1)
pr = g.meshes[0].primitives[0]
UV = acc(pr.attributes.TEXCOORD_0); J = acc(pr.attributes.JOINTS_0).astype(int); W = acc(pr.attributes.WEIGHTS_0)
F = acc(pr.indices).reshape(-1, 3)
nomes = [g.nodes[j].name for j in g.skins[0].joints]
P = acc(pr.attributes.POSITION)
bv = g.bufferViews[g.images[0].bufferView]
img = Image.open(io.BytesIO(blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength])).convert('RGB')
L = img.size[0]
a = np.asarray(img).astype(np.float32) / 255.0
# cor de cada face: média da textura em 4 pontos do triângulo (no UV)
def amostra(uv):
    x = np.clip((uv[:, 0] * L).astype(int), 0, L - 1); y = np.clip((uv[:, 1] * L).astype(int), 0, L - 1)
    return a[y, x]
t = UV[F]
cf = (amostra(t.mean(1)) * 2 + amostra(t[:, 0] * 0.6 + t.mean(1) * 0.4) + amostra(t[:, 1] * 0.6 + t.mean(1) * 0.4) + amostra(t[:, 2] * 0.6 + t.mean(1) * 0.4)) / 5
def croma(c):
    s_ = c.sum(-1, keepdims=True) + 1e-4
    return np.concatenate([c / s_, s_ / 3], -1)
cc = croma(cf)
dom = J[np.arange(len(J)), np.argmax(W, 1)]
fdom = dom[F[:, 0]]
cab = np.array(['Head' in nm for nm in nomes])[fdom]
mao = np.array([('Hand' in nm) and ('Thumb' not in nm) for nm in nomes])[fdom]
# cor típica da pele: mediana das faces da cabeça (o rosto é quase todo pele)
ref = np.median(cc[cab], 0)
dist_ref = np.abs(cc[:, :2] - ref[:2]).sum(1)
seed = (cab | mao) & (dist_ref < 0.035)
# vizinhança por posição (as costuras do UV separam vértices)
import trimesh
from trimesh.graph import face_adjacency
tm = trimesh.Trimesh(P.astype(np.float64), F.astype(np.int64), process=False); tm.merge_vertices(digits_vertex=5)
adj = tm.face_adjacency
viz = [[] for _ in range(len(F))]
for x, y in adj:
    viz[x].append(y); viz[y].append(x)
pesc = np.array([('Head' in nm) or ('Neck' in nm) for nm in nomes])[fdom]
ok = np.zeros(len(F), bool); ok[seed] = True
ok[pesc & (dist_ref < 0.25)] = True
seed = ok.copy()
fila = list(np.nonzero(ok)[0])
pernas = np.array([any(k in nm for k in ('UpLeg', 'Leg', 'Foot', 'Toe')) for nm in nomes])[fdom]
while fila:
    f = fila.pop()
    for v in viz[f]:
        if ok[v] or pernas[v]:
            continue
        passo = np.abs(cc[v, :2] - cc[f, :2]).sum()
        if passo < 0.035 and dist_ref[v] < 0.07:
            ok[v] = True; fila.append(v)
print('faces de pele:', ok.sum(), 'de', len(F), 'sementes', seed.sum())
regiao = Image.new('L', img.size, 0); d = ImageDraw.Draw(regiao)
for f in F[ok]:
    d.polygon([(UV[i, 0] * L, UV[i, 1] * L) for i in f], fill=255)
regiao = np.array(regiao.filter(ImageFilter.MaxFilter(7))) > 0
mx = a.max(2); mn = a.min(2); sat = (mx - mn) / np.maximum(mx, 1e-5)
# fora o branco dos olhos e o preto das pupilas
m = regiao & (sat > 0.12) & (mx > 0.12)
print('texels de pele:', m.sum(), 'de', m.size)
mask = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.0))
mk = np.asarray(mask).astype(np.float32)[..., None] / 255.0
base = a[m].mean(0)
print('cor média da pele:', (base * 255).round())
# tons: alvo da cor média
TONS = {'1': (248, 206, 170), '2': None, '3': (176, 112, 74), '4': (122, 74, 46), '5': (82, 50, 34)}
for k, alvo in TONS.items():
    if alvo is None:
        out = a
    else:
        t = np.array(alvo, np.float32) / 255.0
        novo = np.clip(a / np.maximum(base, 1e-3) * t, 0, 1)
        out = a * (1 - mk) + novo * mk
    Image.fromarray((out * 255).astype(np.uint8)).save(f'{pasta}/{pref}_pele{k}.jpg', quality=90)
Image.fromarray((m * 255).astype(np.uint8)).save(f'/tmp/{pref}_mascara.png')
