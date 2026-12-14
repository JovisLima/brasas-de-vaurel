# Separa o kit de armadura do Tripo (peças soltas numa imagem só) em um .glb com um nó por peça.
# Uso: python3 tools/separar_kit.py kit_do_tripo.glb assets/modelos/tripo/kit_<armadura>.glb
# Os nomes das peças saem da posição na imagem (2 filas x 3 colunas, ver arte-tripo/teste-armadura-em-pecas.md).
# Precisa de: pip install trimesh pygltflib pillow scipy networkx
import sys, io, struct, numpy as np, trimesh
from trimesh.graph import connected_component_labels
from pygltflib import GLTF2
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
g0 = GLTF2().load(src)
blob = g0.binary_blob()
def bv_bytes(i):
    bv = g0.bufferViews[i]; return blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]
def acc(i):
    a = g0.accessors[i]; n = {'SCALAR':1,'VEC2':2,'VEC3':3}[a.type]
    dt = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a.componentType]
    raw = bv_bytes(a.bufferView); off = a.byteOffset or 0
    return np.frombuffer(raw, dt, a.count * n, off).reshape(-1, n) if n > 1 else np.frombuffer(raw, dt, a.count, off)
pr = g0.meshes[0].primitives[0]
P, N, UV = acc(pr.attributes.POSITION), acc(pr.attributes.NORMAL), acc(pr.attributes.TEXCOORD_0)
F = acc(pr.indices).reshape(-1, 3).astype(np.int64)
img = Image.open(io.BytesIO(bv_bytes(g0.images[0].bufferView))).convert('RGB')
print('textura', img.size)
if img.size[0] > 1024: img = img.resize((1024, 1024), Image.LANCZOS)
jb = io.BytesIO(); img.save(jb, 'JPEG', quality=88); jpg = jb.getvalue()
t = trimesh.Trimesh(P.copy(), F.copy(), process=False); t.merge_vertices(digits_vertex=4)
lab = connected_component_labels(t.face_adjacency, node_count=len(F))
NOMES = {('cima',0):'elmo',('cima',1):'peitoral',('cima',2):'ombreira',('baixo',0):'luva',('baixo',1):'cinto',('baixo',2):'bota'}
# agrupa as ilhas pela casa da grade (uma peça pode vir em mais de uma ilha, como frente e costas do peitoral)
ymeio = (P[:, 1].min() + P[:, 1].max()) / 2
grupos = {}
for l in np.unique(lab):
    c = P[F[lab == l]].reshape(-1, 3).mean(0)
    nome = NOMES[('cima' if c[1] > ymeio else 'baixo', 0 if c[0] < -0.2 else (2 if c[0] > 0.2 else 1))]
    grupos.setdefault(nome, []).append(l)
pecas = []
for nome, ls in grupos.items():
    f = F[np.isin(lab, ls)]
    vs, inv = np.unique(f.ravel(), return_inverse=True)
    p = P[vs].astype(np.float32); p = p - (p.min(0) + p.max(0)) / 2
    pecas.append((nome, p, N[vs].astype(np.float32), UV[vs].astype(np.float32), inv.reshape(-1, 3).astype(np.uint32)))
assert len(pecas) == 6, 'esperava 6 peças, achei %d: %s' % (len(pecas), sorted(grupos))
pecas.sort(key=lambda x: x[0])
buf = bytearray(); bvs = []; accs = []; meshes = []; nodes = []
def add(arr, target, tipo, comp, mm=False):
    while len(buf) % 4: buf.append(0)
    off = len(buf); b = arr.tobytes(); buf.extend(b)
    bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(b), **({'target': target} if target else {})})
    a = {'bufferView': len(bvs) - 1, 'componentType': comp, 'count': len(arr), 'type': tipo}
    if mm: a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
    accs.append(a); return len(accs) - 1
for nome, p, n, uv, f in pecas:
    ip = add(p, 34962, 'VEC3', 5126, True); inn = add(n, 34962, 'VEC3', 5126); iu = add(uv, 34962, 'VEC2', 5126)
    ii = add(f.ravel(), 34963, 'SCALAR', 5125)
    meshes.append({'name': nome, 'primitives': [{'attributes': {'POSITION': ip, 'NORMAL': inn, 'TEXCOORD_0': iu}, 'indices': ii, 'material': 0}]})
    nodes.append({'name': nome, 'mesh': len(meshes) - 1})
    print(nome, len(f), 'tris, tamanho', (p.max(0) - p.min(0)).round(3))
while len(buf) % 4: buf.append(0)
off = len(buf); buf.extend(jpg); bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(jpg)})
import json
j = {'asset': {'version': '2.0', 'generator': 'brasas-separar-kit'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}],
     'nodes': nodes, 'meshes': meshes, 'accessors': accs, 'bufferViews': bvs,
     'buffers': [{'byteLength': len(buf)}], 'images': [{'bufferView': len(bvs) - 1, 'mimeType': 'image/jpeg'}],
     'samplers': [{}], 'textures': [{'source': 0, 'sampler': 0}],
     'materials': [{'name': 'couraca_ferro', 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 1.0}}]}
js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
while len(buf) % 4: buf.append(0)
out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + bytes(buf)
open(dst, 'wb').write(out); print('gravado', dst, len(out))
