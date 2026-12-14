#!/usr/bin/env python3
# Kit do acampamento-forte (o .fbx "acamps" do usuário): separa as peças em um .glb por peça, em metros.
# 1) Godot importa o .fbx e grava um .glb (GLTFDocument), com a textura de cor e a normal à parte.
# 2) python3 tools/separar_forte.py kit.glb pasta_saida 13 grupos.json   (13 = metros por unidade do kit)
#    grupos.json: {"acf_portal": [0, 1], ...} com os números das partes soltas (rode com um 5º argumento,
#    plot.png, para ver os números no mapa de cima).
# 3) gltfpack -i peca.glb -o red.glb -si <fração> -sa -noq -kn  (o material leva uma textura 4x4 só para o
#    gltfpack não jogar fora as UVs; a cor de verdade vem do atlas no shader camp_fort_painterly).
# Cada peça sai centrada em X/Z com a base em y = 0.
# Separa o kit do acampamento-forte (um .glb com tudo) em uma peça por arquivo, em metros.
# Uso: python3 separar_forte.py kit.glb pasta_saida K
import sys, json, numpy as np, trimesh, pygltflib
from trimesh.graph import connected_component_labels
src, pasta, K = sys.argv[1], sys.argv[2], float(sys.argv[3])
g = pygltflib.GLTF2().load(src); blob = g.binary_blob()
def acc(i):
    a = g.accessors[i]; n = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a.type]
    dt = {5126:np.float32,5125:np.uint32,5123:np.uint16}[a.componentType]
    bv = g.bufferViews[a.bufferView]; off = (bv.byteOffset or 0) + (a.byteOffset or 0)
    arr = np.frombuffer(blob, dt, a.count*n, off)
    return arr.reshape(-1, n) if n > 1 else arr
pr = g.meshes[0].primitives[0]
P = acc(pr.attributes.POSITION).astype(np.float64); N = acc(pr.attributes.NORMAL); UV = acc(pr.attributes.TEXCOORD_0)
F = acc(pr.indices).reshape(-1, 3).astype(np.int64)
# a malha pode ter transformação no nó
for nd in g.nodes:
    if nd.mesh == 0 and nd.matrix:
        M = np.array(nd.matrix).reshape(4, 4).T
        P = (np.c_[P, np.ones(len(P))] @ M.T)[:, :3]; N = N @ M[:3, :3].T
        N = N / np.linalg.norm(N, axis=1, keepdims=True)
    elif nd.mesh == 0:
        R = trimesh.transformations.quaternion_matrix([nd.rotation[3], *nd.rotation[:3]] if nd.rotation else [1, 0, 0, 0])
        S = np.diag(list(nd.scale or [1, 1, 1]) + [1])
        T = trimesh.transformations.translation_matrix(nd.translation or [0, 0, 0])
        M = T @ R @ S
        P = (np.c_[P, np.ones(len(P))] @ M.T)[:, :3]; N = N @ R[:3, :3].T
t = trimesh.Trimesh(P.copy(), F.copy(), process=False); t.merge_vertices(digits_vertex=5)
lab = connected_component_labels(t.face_adjacency, node_count=len(F))
if len(sys.argv) > 5:
    import matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
    c = t.triangles_center
    sel = np.random.default_rng(0).choice(len(c), 150000, replace=False)
    fig, ax = plt.subplots(figsize=(14, 13)); ax.scatter(c[sel, 0], c[sel, 2], c=lab[sel] % 20, cmap='tab20', s=0.3)
    for l in np.unique(lab):
        m0 = c[lab == l].mean(0); ax.text(m0[0], m0[2], str(l), fontsize=12, weight='bold')
    ax.set_aspect('equal'); ax.invert_yaxis(); ax.grid(True); plt.savefig(sys.argv[5], dpi=70); sys.exit()
GRUPOS = json.load(open(sys.argv[4]))
info = {}
for nome, comps in GRUPOS.items():
    fi = np.nonzero(np.isin(lab, comps))[0]
    ff = F[fi]; usados, inv = np.unique(ff.ravel(), return_inverse=True)
    p = P[usados] * K; n = N[usados].astype(np.float32); uv = UV[usados].astype(np.float32)
    mn, mx = p.min(0), p.max(0)
    p = p - np.array([(mn[0]+mx[0])/2, mn[1], (mn[2]+mx[2])/2])
    p = p.astype(np.float32); idx = inv.reshape(-1, 3).astype(np.uint32)
    info[nome] = {'tam': (mx-mn).round(3).tolist(), 'tris': int(len(idx)), 'centro_kit': (((mn+mx)/2)/K).round(4).tolist()}
    out = pygltflib.GLTF2()
    import io
    from PIL import Image
    pb = io.BytesIO(); Image.new('RGB', (4, 4), (128, 110, 90)).save(pb, 'PNG'); png = pb.getvalue()
    bufs = [idx.tobytes(), p.tobytes(), n.tobytes(), uv.tobytes(), png]
    data = b''; views = []
    for b in bufs:
        views.append((len(data), len(b))); data += b + b'\0' * ((4 - len(b) % 4) % 4)
    out.buffers = [pygltflib.Buffer(byteLength=len(data))]
    out.bufferViews = [pygltflib.BufferView(buffer=0, byteOffset=o, byteLength=l, target=(34963 if i == 0 else (34962 if i < 4 else None))) for i, (o, l) in enumerate(views)]
    out.images = [pygltflib.Image(bufferView=4, mimeType='image/png')]
    out.textures = [pygltflib.Texture(source=0)]
    out.accessors = [
        pygltflib.Accessor(bufferView=0, componentType=5125, count=idx.size, type='SCALAR'),
        pygltflib.Accessor(bufferView=1, componentType=5126, count=len(p), type='VEC3', min=p.min(0).tolist(), max=p.max(0).tolist()),
        pygltflib.Accessor(bufferView=2, componentType=5126, count=len(n), type='VEC3'),
        pygltflib.Accessor(bufferView=3, componentType=5126, count=len(uv), type='VEC2')]
    out.materials = [pygltflib.Material(name='acf_kit', pbrMetallicRoughness=pygltflib.PbrMetallicRoughness(metallicFactor=0.0, roughnessFactor=0.9, baseColorTexture=pygltflib.TextureInfo(index=0)))]
    out.meshes = [pygltflib.Mesh(name=nome, primitives=[pygltflib.Primitive(attributes=pygltflib.Attributes(POSITION=1, NORMAL=2, TEXCOORD_0=3), indices=0, material=0)])]
    out.nodes = [pygltflib.Node(name=nome, mesh=0)]
    out.scenes = [pygltflib.Scene(nodes=[0])]; out.scene = 0
    out.set_binary_blob(data)
    out.save(f'{pasta}/{nome}.glb')
json.dump(info, open(f'{pasta}/info.json', 'w'), indent=1)
for k, v in info.items(): print(k, v)
