#!/usr/bin/env python3
# Kits de objetos do Tripo (lote 10): 6 peças soltas numa grade 2x3 -> um .glb por peça.
# Uso: gltfpack -i kit.glb -o red.glb -si 0.06 -noq -kn -km; python3 tools/separar_kit_objetos.py red.glb assets/modelos/tripo nome1,nome2,...,nome6 [GAP] [colunas]
# Os nomes vão na ordem da grade (fila de cima da esquerda para a direita, depois a de baixo). GAP 0 se peças se tocam.
# Cada peça sai com a maior medida = 1, base em y = 0, centrada, só a textura de cor (JPEG 1024).
import sys, io, json, struct, numpy as np, trimesh, pygltflib
from trimesh.graph import connected_component_labels
from PIL import Image


def carregar(f):
    g=pygltflib.GLTF2().load(f); blob=g.binary_blob()
    def acc(i):
        a=g.accessors[i]; n={'SCALAR':1,'VEC2':2,'VEC3':3}[a.type]
        dt={5126:np.float32,5125:np.uint32,5123:np.uint16}[a.componentType]
        bv=g.bufferViews[a.bufferView]; off=(bv.byteOffset or 0)+(a.byteOffset or 0)
        arr=np.frombuffer(blob,dt,a.count*n,off)
        return arr.reshape(-1,n) if n>1 else arr
    pr=g.meshes[0].primitives[0]
    return g,blob,acc(pr.attributes.POSITION),acc(pr.attributes.NORMAL),acc(pr.attributes.TEXCOORD_0),acc(pr.indices).reshape(-1,3).astype(np.int64)
src, pasta, nomes = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
LADO = 1024
g, blob, P, N, UV, F = carregar(src)
def bv_bytes(i):
    bv = g.bufferViews[i]; return blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]
pr = g.meshes[0].primitives[0]
mat = g.materials[pr.material or 0]
ti = g.textures[mat.pbrMetallicRoughness.baseColorTexture.index].source
img = Image.open(io.BytesIO(bv_bytes(g.images[ti].bufferView))).convert('RGB')
if img.size[0] > LADO: img = img.resize((LADO, LADO), Image.LANCZOS)
jb = io.BytesIO(); img.save(jb, 'JPEG', quality=88); jpg = jb.getvalue()
t = trimesh.Trimesh(P.copy(), F.copy(), process=False); t.merge_vertices(digits_vertex=4)
lab = connected_component_labels(t.face_adjacency, node_count=len(F))
comps = []
for l in np.unique(lab):
    idx = np.nonzero(lab == l)[0]
    pts = P[F[idx]].reshape(-1, 3)
    comps.append([idx, pts.min(0), pts.max(0), len(idx)])
# junta componentes cujas caixas quase se tocam (partes da mesma peça)
pai = list(range(len(comps)))
def raiz(a):
    while pai[a] != a: pai[a] = pai[pai[a]]; a = pai[a]
    return a
GAP = float(sys.argv[4]) if len(sys.argv) > 4 else 0.015
# colunas da grade (3 nos kits 2x3; 2 no kit 2x2). Kit de uma fila só: ponha o número de peças.
COLS = int(sys.argv[5]) if len(sys.argv) > 5 else 3
grandes = [i for i, c in enumerate(comps) if c[3] >= 30]
for ii, a in enumerate(grandes):
    for b in grandes[ii + 1:]:
        A, B = comps[a], comps[b]
        gap = np.maximum(0, np.maximum(A[1] - B[2], B[1] - A[2])).max()
        if gap < GAP: pai[raiz(a)] = raiz(b)
grupos = {}
for i in range(len(comps)): grupos.setdefault(raiz(i), []).append(i)
tam = {r: sum(comps[i][3] for i in m) for r, m in grupos.items()}
ordem = sorted(grupos, key=lambda r: -tam[r])
n = len(nomes)
pecas = ordem[:n]
def caixa(r):
    lo = np.min([comps[i][1] for i in grupos[r]], 0); hi = np.max([comps[i][2] for i in grupos[r]], 0); return lo, hi
cent = {r: sum(caixa(r)) / 2 for r in pecas}
# o resto vai para a peça mais perto (pedaços soltos)
membros = {r: list(grupos[r]) for r in pecas}
for r in ordem[n:]:
    c = sum(caixa(r)) / 2
    perto = min(pecas, key=lambda q: np.linalg.norm(cent[q] - c))
    if tam[r] > len(F) * 0.01: print('  aviso: grupo de', tam[r], 'faces juntado a outra peça')
    membros[perto] += grupos[r]
print('  tamanhos das peças:', [tam[r] for r in pecas], 'resto', sum(tam[r] for r in ordem[n:]))
# ordem da imagem: fila de cima (y alto / z para trás) e depois a de baixo; cada fila da esquerda para a direita
def folga(vals):
    v = sorted(vals, reverse=True); return v[COLS - 1] - v[COLS] if len(v) > COLS else 0.0
usa_y = folga([cent[r][1] for r in pecas]) >= folga([-cent[r][2] for r in pecas])
print('  filas por', 'altura (y)' if usa_y else 'fundo (z)')
lin = {r: (cent[r][1] if usa_y else -cent[r][2]) for r in pecas}
por_lin = sorted(pecas, key=lambda r: -lin[r])
cima = sorted(por_lin[:COLS], key=lambda r: cent[r][0]); baixo = sorted(por_lin[COLS:], key=lambda r: cent[r][0])
for nome, r in zip(nomes, cima + baixo):
    idx = np.concatenate([comps[i][0] for i in membros[r]])
    f = F[idx]
    vs, inv = np.unique(f.ravel(), return_inverse=True)
    p = P[vs].astype(np.float32).copy()
    lo, hi = p.min(0), p.max(0)
    p -= np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2], np.float32)
    p /= float((hi - lo).max())
    nn = N[vs].astype(np.float32); uv = UV[vs].astype(np.float32); fi = inv.reshape(-1, 3).astype(np.uint32)
    buf = bytearray(); bvs = []; accs = []
    def add(arr, target, tipo, comp, mm=False):
        while len(buf) % 4: buf.append(0)
        off = len(buf); b = arr.tobytes(); buf.extend(b)
        bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(b), **({'target': target} if target else {})})
        a = {'bufferView': len(bvs) - 1, 'componentType': comp, 'count': len(arr), 'type': tipo}
        if mm: a['min'] = arr.min(0).tolist(); a['max'] = arr.max(0).tolist()
        accs.append(a); return len(accs) - 1
    ip = add(p, 34962, 'VEC3', 5126, True); inn = add(nn, 34962, 'VEC3', 5126); iu = add(uv, 34962, 'VEC2', 5126)
    ii = add(fi.ravel(), 34963, 'SCALAR', 5125)
    while len(buf) % 4: buf.append(0)
    off = len(buf); buf.extend(jpg); bvs.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(jpg)})
    j = {'asset': {'version': '2.0', 'generator': 'brasas-separar-kit'}, 'scene': 0, 'scenes': [{'nodes': [0]}],
         'nodes': [{'name': nome, 'mesh': 0}], 'meshes': [{'name': nome, 'primitives': [{'attributes': {'POSITION': ip, 'NORMAL': inn, 'TEXCOORD_0': iu}, 'indices': ii, 'material': 0}]}],
         'accessors': accs, 'bufferViews': bvs, 'buffers': [{'byteLength': len(buf)}],
         'images': [{'bufferView': len(bvs) - 1, 'mimeType': 'image/jpeg'}], 'samplers': [{}], 'textures': [{'source': 0, 'sampler': 0}],
         'materials': [{'name': nome, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 1.0}}]}
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' ' * ((4 - len(js) % 4) % 4)
    while len(buf) % 4: buf.append(0)
    out = struct.pack('<III', 0x46546C67, 2, 12 + 8 + len(js) + 8 + len(buf)) + struct.pack('<II', len(js), 0x4E4F534A) + js + struct.pack('<II', len(buf), 0x004E4942) + bytes(buf)
    open(f'{pasta}/{nome}.glb', 'wb').write(out)
    print('  ', nome, len(fi), 'tris', (hi - lo).round(3), 'centro', ((lo + hi) / 2).round(2))
