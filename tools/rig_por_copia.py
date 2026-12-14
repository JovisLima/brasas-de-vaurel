#!/usr/bin/env python3
# Dá esqueleto a um personagem do Tripo que veio sem rig, copiando os pesos de um personagem já rigado
# (mesma pose em A, de frente para +Z). Os dois são alinhados pela caixa (altura, largura dos braços e fundo)
# e cada vértice novo pega a média dos pesos dos vizinhos mais perto no modelo rigado.
# O resultado usa o mesmo esqueleto (mixamorig:*) do modelo de origem, então corpo.gd e as animações valem.
# Uso: python3 tools/rig_por_copia.py rigado.glb sem_rig.glb saida.glb [lado_textura=2048]
import sys, io, numpy as np, pygltflib
from scipy.spatial import cKDTree
from PIL import Image

src_f, alvo_f, out_f = sys.argv[1], sys.argv[2], sys.argv[3]
LADO = int(sys.argv[4]) if len(sys.argv) > 4 else 2048


def abrir(f):
    g = pygltflib.GLTF2().load(f)
    blob = g.binary_blob()
    def acc(i):
        a = g.accessors[i]
        n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}[a.type]
        dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16, 5121: np.uint8}[a.componentType]
        bv = g.bufferViews[a.bufferView]
        off = (bv.byteOffset or 0) + (a.byteOffset or 0)
        stride = bv.byteStride
        isz = np.dtype(dt).itemsize * n
        if stride and stride != isz:
            raw = np.frombuffer(blob, np.uint8, a.count * stride, off).reshape(a.count, stride)[:, :isz]
            arr = np.frombuffer(raw.tobytes(), dt).reshape(a.count, n)
        else:
            arr = np.frombuffer(blob, dt, a.count * n, off).reshape(a.count, n)
        if a.normalized and dt != np.float32:
            arr = arr.astype(np.float32) / np.iinfo(dt).max
        return arr if n > 1 else arr.reshape(-1)
    return g, blob, acc


def matriz(n):
    if n.matrix:
        return np.array(n.matrix, dtype=np.float64).reshape(4, 4).T
    t = np.array(n.translation or [0, 0, 0], dtype=np.float64)
    q = n.rotation or [0, 0, 0, 1]
    s = np.array(n.scale or [1, 1, 1], dtype=np.float64)
    x, y, z, w = q
    r = np.array([[1 - 2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)],
                  [2*(x*y+z*w), 1 - 2*(x*x+z*z), 2*(y*z-x*w)],
                  [2*(x*z-y*w), 2*(y*z+x*w), 1 - 2*(x*x+y*y)]])
    m = np.eye(4)
    m[:3, :3] = r * s
    m[:3, 3] = t
    return m


def mundos(g):
    W = [None] * len(g.nodes)
    def visita(i, pai):
        W[i] = pai @ matriz(g.nodes[i])
        for c in g.nodes[i].children or []:
            visita(c, W[i])
    for r in g.scenes[g.scene or 0].nodes:
        visita(r, np.eye(4))
    return W


# ---- origem rigada: posição de cada vértice na pose de descanso (mundo)
gs, bs, accs = abrir(src_f)
Ws = mundos(gs)
no_malha = next(i for i, n in enumerate(gs.nodes) if n.mesh is not None and n.skin is not None)
skin = gs.skins[gs.nodes[no_malha].skin]
IBM = accs(skin.inverseBindMatrices).reshape(-1, 4, 4).transpose(0, 2, 1).astype(np.float64)
pr = gs.meshes[gs.nodes[no_malha].mesh].primitives[0]
Ps = accs(pr.attributes.POSITION).astype(np.float64)
Js = accs(pr.attributes.JOINTS_0).astype(np.int64)
Ws_ = accs(pr.attributes.WEIGHTS_0).astype(np.float64)
Ws_ /= np.maximum(Ws_.sum(1, keepdims=True), 1e-9)
M = np.stack([Ws[j] @ IBM[k] for k, j in enumerate(skin.joints)])  # por junta
Ph = np.c_[Ps, np.ones(len(Ps))]
mundo_s = np.zeros((len(Ps), 3))
for k in range(4):
    mundo_s += Ws_[:, k:k+1] * np.einsum('nij,nj->ni', M[Js[:, k]], Ph)[:, :3]
# matriz de descanso comum (para voltar do mundo para o espaço da malha)
Mrest = M[np.argmax(np.bincount(Js[:, 0]))]

# ---- alvo sem rig
ga, ba, acca = abrir(alvo_f)
pa = ga.meshes[0].primitives[0]
Pa = acca(pa.attributes.POSITION).astype(np.float64)
Na = acca(pa.attributes.NORMAL).astype(np.float32) if pa.attributes.NORMAL is not None else None
UVa = acca(pa.attributes.TEXCOORD_0).astype(np.float32)
Fa = acca(pa.indices).astype(np.uint32)
Wa = mundos(ga)
no_a = next(i for i, n in enumerate(ga.nodes) if n.mesh is not None)
Pa_m = (np.c_[Pa, np.ones(len(Pa))] @ Wa[no_a].T)[:, :3]


def caixa(p):
    return p.min(0), p.max(0)

smin, smax = caixa(mundo_s)
amin, amax = caixa(Pa_m)
print('origem', smin.round(3), smax.round(3))
print('alvo  ', amin.round(3), amax.round(3))
# alvo -> espaço do mundo da origem, eixo a eixo
esc = (smax - smin) / np.maximum(amax - amin, 1e-9)
cs = (smin + smax) / 2; ca = (amin + amax) / 2
alvo_em_s = (Pa_m - ca) * esc + cs
alvo_em_s[:, 1] = (Pa_m[:, 1] - amin[1]) * esc[1] + smin[1]

# ---- pesos pelos vizinhos (K mais perto, peso pelo inverso da distância)
arv = cKDTree(mundo_s)
K = 8
d, idx = arv.query(alvo_em_s, k=K)
w_viz = 1.0 / np.maximum(d, 1e-5) ** 2
nj = len(skin.joints)
acc_w = np.zeros((len(Pa), nj))
for k in range(K):
    for c in range(4):
        np.add.at(acc_w, (np.arange(len(Pa)), Js[idx[:, k], c]), w_viz[:, k] * Ws_[idx[:, k], c])
# lado certo: um vértice claramente de um lado do corpo não pega peso dos ossos do outro lado
# (evita a perna de dentro grudar na outra, entre as coxas)
nomes = [gs.nodes[j].name or '' for j in skin.joints]
dom = Js[np.arange(len(Js)), np.argmax(Ws_, 1)]
lado_x = {}
for lado in ('Left', 'Right'):
    ids = [k for k, nm in enumerate(nomes) if lado in nm]
    msk = np.isin(dom, ids)
    lado_x[lado] = np.sign(mundo_s[msk, 0].mean()) if msk.any() else 0.0
for lado, outro in (('Left', 'Right'), ('Right', 'Left')):
    ids_outro = [k for k, nm in enumerate(nomes) if outro in nm]
    deste = alvo_em_s[:, 0] * lado_x[lado] > 0.012
    acc_w[np.ix_(np.nonzero(deste)[0], ids_outro)] = 0.0
top = np.argsort(-acc_w, axis=1)[:, :4]
tw = np.take_along_axis(acc_w, top, 1)
tw /= np.maximum(tw.sum(1, keepdims=True), 1e-9)
print('distância média ao vizinho: %.4f (máx %.4f)' % (d[:, 0].mean(), d[:, 0].max()))

# ---- posições do alvo no espaço da malha da origem (pose de descanso)
loc = (np.c_[alvo_em_s, np.ones(len(Pa))] @ np.linalg.inv(Mrest).T)[:, :3].astype(np.float32)
if Na is not None:
    R = np.linalg.inv(Mrest[:3, :3]).astype(np.float64)
    Nn = (Na.astype(np.float64) / np.maximum(esc, 1e-9)) @ R.T
    Nn /= np.maximum(np.linalg.norm(Nn, axis=1, keepdims=True), 1e-9)
    Na = Nn.astype(np.float32)

# ---- textura de cor
def bv_bytes(g, blob, i):
    bv = g.bufferViews[i]
    return blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]
mat = ga.materials[pa.material or 0]
img_i = ga.textures[mat.pbrMetallicRoughness.baseColorTexture.index].source
img = Image.open(io.BytesIO(bv_bytes(ga, ba, ga.images[img_i].bufferView))).convert('RGB')
if img.size[0] > LADO:
    img = img.resize((LADO, LADO), Image.LANCZOS)
jb = io.BytesIO(); img.save(jb, 'JPEG', quality=90); jpg = jb.getvalue()

# ---- monta o glb: nós/esqueleto da origem + malha nova
out = pygltflib.GLTF2()
out.asset = pygltflib.Asset(version='2.0', generator='rig_por_copia')
dados = bytearray()
def add(arr, alvo=None):
    off = len(dados)
    b = np.ascontiguousarray(arr).tobytes()
    dados.extend(b)
    while len(dados) % 4:
        dados.append(0)
    out.bufferViews.append(pygltflib.BufferView(buffer=0, byteOffset=off, byteLength=len(b), target=alvo))
    return len(out.bufferViews) - 1
def acessor(arr, tipo, comp, alvo=None, mm=False):
    bv = add(arr, alvo)
    a = pygltflib.Accessor(bufferView=bv, componentType=comp, count=len(arr), type=tipo)
    if mm:
        a.min = arr.min(0).tolist(); a.max = arr.max(0).tolist()
    out.accessors.append(a)
    return len(out.accessors) - 1
FLOAT, U16, U32 = 5126, 5123, 5125
atr = pygltflib.Attributes(
    POSITION=acessor(loc, 'VEC3', FLOAT, 34962, True),
    TEXCOORD_0=acessor(UVa, 'VEC2', FLOAT, 34962),
    JOINTS_0=acessor(top.astype(np.uint16), 'VEC4', U16, 34962),
    WEIGHTS_0=acessor(tw.astype(np.float32), 'VEC4', FLOAT, 34962))
if Na is not None:
    atr.NORMAL = acessor(Na, 'VEC3', FLOAT, 34962)
ind = acessor(Fa.astype(np.uint32), 'SCALAR', U32, 34963)
img_bv = add(np.frombuffer(jpg, np.uint8))
out.images = [pygltflib.Image(bufferView=img_bv, mimeType='image/jpeg')]
out.samplers = [pygltflib.Sampler()]
out.textures = [pygltflib.Texture(source=0, sampler=0)]
out.materials = [pygltflib.Material(name='corpo', pbrMetallicRoughness=pygltflib.PbrMetallicRoughness(
    baseColorTexture=pygltflib.TextureInfo(index=0), metallicFactor=0.0, roughnessFactor=0.9))]
out.meshes = [pygltflib.Mesh(name='corpo', primitives=[pygltflib.Primitive(attributes=atr, indices=ind, material=0)])]
ibm_acc = acessor(IBM.transpose(0, 2, 1).reshape(-1, 16).astype(np.float32), 'MAT4', FLOAT)
# copia os nós da origem
for n in gs.nodes:
    nn = pygltflib.Node(name=n.name, children=list(n.children or []), translation=n.translation, rotation=n.rotation, scale=n.scale, matrix=n.matrix)
    out.nodes.append(nn)
out.nodes[no_malha].mesh = 0
out.nodes[no_malha].skin = 0
out.skins = [pygltflib.Skin(joints=list(skin.joints), inverseBindMatrices=ibm_acc, skeleton=skin.skeleton)]
out.scenes = [pygltflib.Scene(nodes=list(gs.scenes[gs.scene or 0].nodes))]
out.scene = 0
out.buffers = [pygltflib.Buffer(byteLength=len(dados))]
out.set_binary_blob(bytes(dados))
out.save_binary(out_f)
print('ok', out_f, len(Pa), 'vértices', len(Fa) // 3, 'triângulos')
if '--debug' in sys.argv:
    for nome, msk in [('mão', (np.abs(Pa_m[:, 0]) > 0.24) & (Pa_m[:, 1] < 0.55)), ('antebraço', (np.abs(Pa_m[:, 0]) > 0.2) & (Pa_m[:, 1] > 0.55) & (Pa_m[:, 1] < 0.65)), ('ombro', (np.abs(Pa_m[:, 0]) > 0.12) & (Pa_m[:, 1] > 0.75))]:
        dj = top[msk, 0]
        u, c = np.unique(dj, return_counts=True)
        print(nome, [(nomes[a], b) for a, b in sorted(zip(u, c), key=lambda x: -x[1])[:5]])
    # origem
    for nome, msk in [('mão origem', (np.abs(mundo_s[:, 0]) > 0.22) & (mundo_s[:, 1] < 0.55))]:
        u, c = np.unique(dom[msk], return_counts=True)
        print(nome, [(nomes[a], b) for a, b in sorted(zip(u, c), key=lambda x: -x[1])[:5]])
