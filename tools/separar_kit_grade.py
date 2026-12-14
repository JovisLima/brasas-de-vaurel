# Separa um kit do Tripo (6 peças soltas numa grade de 2 filas x 3 colunas, numa imagem só) em
# um .glb por peça, com a base no chão (y = 0) e o meio em x = z = 0. Uma peça pode vir em vários
# pedaços soltos: vale a casa da grade onde fica o meio de cada pedaço.
# Uso: python3 tools/separar_kit_grade.py kit.glb pasta_saida cima_esq cima_meio cima_dir baixo_esq baixo_meio baixo_dir
# Precisa de: pip install trimesh pygltflib pillow scipy networkx
import sys, io, json, numpy as np, trimesh
from trimesh.graph import connected_component_labels
from pygltflib import GLTF2
from PIL import Image
src, pasta, nomes = sys.argv[1], sys.argv[2], sys.argv[3:9]
g0 = GLTF2().load(src)
blob = g0.binary_blob()
def bv_bytes(i):
    bv = g0.bufferViews[i]; return blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]
def acc(i):
    a = g0.accessors[i]; n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a.type]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a.componentType]
    raw = bv_bytes(a.bufferView); off = a.byteOffset or 0
    return np.frombuffer(raw, dt, a.count * n, off).reshape(-1, n) if n > 1 else np.frombuffer(raw, dt, a.count, off)
pr = g0.meshes[0].primitives[0]
P, N, UV = acc(pr.attributes.POSITION), acc(pr.attributes.NORMAL), acc(pr.attributes.TEXCOORD_0)
F = acc(pr.indices).reshape(-1, 3).astype(np.int64)
img = Image.open(io.BytesIO(bv_bytes(g0.images[0].bufferView))).convert('RGB')
if img.size[0] > 1024: img = img.resize((1024, 1024), Image.LANCZOS)
jb = io.BytesIO(); img.save(jb, 'JPEG', quality=88); jpg = jb.getvalue()
t = trimesh.Trimesh(P.copy(), F.copy(), process=False); t.merge_vertices(digits_vertex=4)
lab = connected_component_labels(t.face_adjacency, node_count=len(F))
x0, x1 = P[:, 0].min(), P[:, 0].max()
# filas: o maior vão entre os meios (em y) dos pedaços grandes
cy = []
for l in np.unique(lab):
    m = lab == l
    cy.append((P[F[m]].reshape(-1, 3)[:, 1].mean(), m.sum()))
ys = np.sort([c for c, n in cy if n >= 20])
k = np.argmax(np.diff(ys)); corte_y = (ys[k] + ys[k + 1]) / 2
print('corte entre filas em y =', round(float(corte_y), 3))
grupos = {i: [] for i in range(6)}
for l in np.unique(lab):
    m = lab == l
    c = P[F[m]].reshape(-1, 3).mean(0)
    col = min(2, int((c[0] - x0) / (x1 - x0) * 3))
    fila = 0 if c[1] > corte_y else 1
    grupos[fila * 3 + col].append(F[m])
for i, nome in enumerate(nomes):
    f = np.concatenate(grupos[i])
    vs, inv = np.unique(f.ravel(), return_inverse=True)
    p = P[vs].astype(np.float32).copy()
    p[:, 0] -= (p[:, 0].min() + p[:, 0].max()) / 2
    p[:, 2] -= (p[:, 2].min() + p[:, 2].max()) / 2
    p[:, 1] -= p[:, 1].min()
    n, uv, ff = N[vs].astype(np.float32), UV[vs].astype(np.float32), inv.reshape(-1, 3).astype(np.uint32)
    buf = bytearray(); bvs = []; accs = []
    def add(arr, target, tipo, comp, mm=False):
        while len(buf) % 4: buf.append(0)
        off = len(buf); b = arr.tobytes(); buf.extend(b)
        bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(b), **({'target': target} if target else {})})
        a = {'bufferView': len(bvs) - 1, 'componentType': comp, 'count': len(arr), 'type': tipo}
        if mm: a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        accs.append(a); return len(accs) - 1
    ip = add(p, 34962, 'VEC3', 5126, True); inn = add(n, 34962, 'VEC3', 5126); iu = add(uv, 34962, 'VEC2', 5126)
    ii = add(ff.ravel(), 34963, 'SCALAR', 5125)
    while len(buf) % 4: buf.append(0)
    off = len(buf); buf.extend(jpg); bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(jpg)})
    j = {'asset': {'version': '2.0', 'generator': 'brasas-separar-kit-grade'}, 'scene': 0, 'scenes': [{'nodes': [0]}],
         'nodes': [{'name': nome, 'mesh': 0}],
         'meshes': [{'name': nome, 'primitives': [{'attributes': {'POSITION': ip, 'NORMAL': inn, 'TEXCOORD_0': iu}, 'indices': ii, 'material': 0}]}],
         'accessors': accs, 'bufferViews': bvs, 'buffers': [{'byteLength': len(buf)}],
         'images': [{'bufferView': len(bvs) - 1, 'mimeType': 'image/jpeg'}], 'samplers': [{}], 'textures': [{'source': 0, 'sampler': 0}],
         'materials': [{'name': nome, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 1.0}}]}
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
    while len(buf) % 4: buf.append(0)
    out = bytearray(b'glTF') + (2).to_bytes(4, 'little') + (12 + 8 + len(js) + 8 + len(buf)).to_bytes(4, 'little')
    out += len(js).to_bytes(4, 'little') + b'JSON' + js + len(buf).to_bytes(4, 'little') + b'BIN\x00' + buf
    open(f'{pasta}/{nome}.glb', 'wb').write(out)
    print(nome, len(ff), 'tris,', len(grupos[i]), 'pedaços, tamanho', (p.max(0) - p.min(0)).round(3))
