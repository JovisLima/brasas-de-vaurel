# Separa um kit de natureza do Tripo (8 árvores, rochas ou plantas numa grade de 2 filas x 4 colunas, num .glb só) em um .glb
# leve por peça: junta os pedaços de cada uma, reduz a malha, abre uma UV nova e pinta de novo a cor
# do original nela (cada árvore com a textura só dela). Base em y = 0, meio do tronco em x = z = 0, altura 1.
# Uso: python3 tools/separar_kit_natureza.py kit.glb pasta_saida TRIS nome1 ... nome8
#   ordem: fila de cima da esquerda para a direita, depois a de baixo; "-" pula a árvore.
#   ILHAS=1 (variável de ambiente): kit fora da grade; cada peça é um grupo de pedaços encostados, na mesma ordem.
#   nome:sat:brilho (ex.: nat_arvore_ouro:0.6:0.9) acalma a cor da copa.
# Precisa de: pip install numpy scipy pillow fast-simplification xatlas
import os, sys, io, json, struct
import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
import fast_simplification, xatlas

src, pasta, TRIS, nomes = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4:]
LADO = 1024 if TRIS > 1000 else 512
b = open(src, 'rb').read()
n = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + n]); blob = b[28 + n:]


def bv(i):
    v = j['bufferViews'][i]; o = v.get('byteOffset', 0); return blob[o:o + v['byteLength']]


def acc(i):
    a = j['accessors'][i]; k = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a['componentType']]
    return np.frombuffer(bv(a['bufferView']), t, a['count'] * k, a.get('byteOffset', 0)).reshape(-1, k)


pr = j['meshes'][0]['primitives'][0]
P = acc(pr['attributes']['POSITION']).astype(np.float64)
UV = acc(pr['attributes']['TEXCOORD_0'])
F = acc(pr['indices']).reshape(-1, 3).astype(np.int64)
mat = j['materials'][0]['pbrMetallicRoughness']
tex = np.asarray(Image.open(io.BytesIO(bv(j['images'][j['textures'][mat['baseColorTexture']['index']]['source']]['bufferView']))).convert('RGB'))
# solda os vértices repetidos das costuras e acha os pedaços ligados
_, inv = np.unique(np.round(P, 5), axis=0, return_inverse=True); inv = inv.ravel()
W = np.zeros((inv.max() + 1, 3)); W[inv] = P
FW = inv[F]
e = np.concatenate([FW[:, [0, 1]], FW[:, [1, 2]]])
_, lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (len(W), len(W))), directed=False)
lf = lab[FW[:, 0]]
ids, cont = np.unique(lf, return_counts=True)
meio = np.array([W[FW[lf == l].ravel()].mean(0) for l in ids])
g = cont >= 40
ys = np.sort(meio[g][:, 1]); k = np.argmax(np.diff(ys)); corte = (ys[k] + ys[k + 1]) / 2
dono = np.zeros(len(ids), int)
for fila, m in enumerate([meio[:, 1] > corte, meio[:, 1] <= corte]):
    x = meio[m][:, 0]; w = cont[m]
    c = np.linspace(-0.375, 0.375, 4)
    for _ in range(20):
        q = np.abs(x[:, None] - c).argmin(1)
        c = np.array([np.average(x[q == i], weights=w[q == i]) if (q == i).any() else c[i] for i in range(4)])
    dono[m] = fila * 4 + np.abs(x[:, None] - c).argmin(1)
if os.environ.get('ILHAS'):
    # as caixas que se cruzam nos três eixos viram uma peça só; os farelos vão para a peça mais perto
    cx = np.array([np.r_[W[FW[lf == l].ravel()].min(0), W[FW[lf == l].ravel()].max(0)] for l in ids])
    gr = np.where(g)[0]; pai = np.arange(len(ids))
    for a_ in gr:
        for b_ in gr:
            if (np.minimum(cx[a_, 3:], cx[b_, 3:]) - np.maximum(cx[a_, :3], cx[b_, :3]) > 0.006).all():
                pai[pai == pai[b_]] = pai[a_]
    grupos = sorted({pai[a_] for a_ in gr}, key=lambda q: (meio[q, 1] <= corte, meio[pai == q][:, 0].mean()))
    centros = [meio[(pai == q) & g].mean(0) for q in grupos]
    for c_ in range(len(ids)):
        dono[c_] = grupos.index(pai[c_]) if g[c_] else int(np.argmin([np.linalg.norm(meio[c_] - q) for q in centros]))
dono_f = dono[np.searchsorted(ids, lf)]
print('pedaços', len(ids), 'por árvore', np.bincount(dono_f, minlength=8))
rng = np.random.default_rng(7)


def acalmar(c, sat, brilho):
    cinza = (c @ np.array([0.299, 0.587, 0.114]))[:, None]
    # só a copa (cor viva): a casca fica como veio
    viva = np.clip((c.max(1) - c.min(1)) / 110.0, 0, 1)[:, None]
    s = 1 - (1 - sat) * viva
    return np.clip((cinza + (c - cinza) * s) * (1 - (1 - brilho) * viva), 0, 255)


for i, item in enumerate(nomes):
    if item == "-" or not (dono_f == i).any():
        continue
    ped = item.split(':'); nome = ped[0]
    sat = float(ped[1]) if len(ped) > 1 else 1.0; bri = float(ped[2]) if len(ped) > 2 else 1.0
    m = dono_f == i
    f, fw = F[m], FW[m]
    # nuvem de pontos coloridos na superfície original, por área
    a, bb, cc = P[f[:, 0]], P[f[:, 1]], P[f[:, 2]]
    area = np.linalg.norm(np.cross(bb - a, cc - a), axis=1)
    q = rng.choice(len(f), 500000, p=area / area.sum())
    r = rng.random((len(q), 2)); vira = r.sum(1) > 1; r[vira] = 1 - r[vira]
    pts = a[q] + (bb[q] - a[q]) * r[:, :1] + (cc[q] - a[q]) * r[:, 1:]
    u = UV[f[q, 0]] + (UV[f[q, 1]] - UV[f[q, 0]]) * r[:, :1] + (UV[f[q, 2]] - UV[f[q, 0]]) * r[:, 1:]
    H, L = tex.shape[:2]
    cor = tex[np.clip((u[:, 1] * H).astype(int), 0, H - 1), np.clip((u[:, 0] * L).astype(int), 0, L - 1)].astype(float)
    nor = np.cross(bb - a, cc - a)[q]; nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-12
    # malha leve
    vs, iv = np.unique(fw.ravel(), return_inverse=True)
    v2, f2 = W[vs].astype(np.float32), iv.reshape(-1, 3).astype(np.int32)
    if len(f2) > TRIS:
        v2, f2 = fast_simplification.simplify(v2, f2, target_count=TRIS, agg=4)
    vmap, f3, uv = xatlas.parametrize(v2.astype(np.float32), f2.astype(np.uint32))
    v3 = v2[vmap].astype(np.float64)
    # normais: suaves entre faces parecidas e com quina onde a dobra passa de ~40 graus, para os tufos da copa
    # não virarem uma massa só; por isso cada canto de face ganha o seu vértice
    fn = np.cross(v2[f2[:, 1]] - v2[f2[:, 0]], v2[f2[:, 2]] - v2[f2[:, 0]])
    fu = fn / (np.linalg.norm(fn, axis=1, keepdims=True) + 1e-12)
    faces_do = [[] for _ in range(len(v2))]
    for t_, tri in enumerate(f2):
        for c_ in tri: faces_do[c_].append(t_)
    novo, v4, n4, u4 = {}, [], [], []
    f4 = np.zeros_like(f3)
    for t_ in range(len(f3)):
        for c_ in range(3):
            viz_ = [q for q in faces_do[vmap[f3[t_, c_]]] if fu[q] @ fu[t_] > 0.76]
            nn = fn[viz_].sum(0) if viz_ else fn[t_]
            nn = nn / (np.linalg.norm(nn) + 1e-12)
            k_ = (f3[t_, c_], *np.round(nn, 2))
            if k_ not in novo:
                novo[k_] = len(v4); v4.append(v3[f3[t_, c_]]); n4.append(nn); u4.append(uv[f3[t_, c_]])
            f4[t_, c_] = novo[k_]
    v3, n3, uv, f3 = np.array(v4), np.array(n4, np.float32), np.array(u4), f4
    # pinta a textura nova: cada texel procura o ponto mais próximo do original (olhando para o mesmo lado)
    peso = 0.01
    arv = cKDTree(np.hstack([pts, nor * peso]))
    img = np.zeros((LADO, LADO, 3)); cheio = np.zeros((LADO, LADO), bool)
    alvo_p, alvo_n, alvo_t = [], [], []
    for t in f3:
        tu = uv[t] * LADO - 0.5
        x0, y0 = np.floor(tu.min(0) - 1).astype(int); x1, y1 = np.ceil(tu.max(0) + 1).astype(int)
        gx, gy = np.meshgrid(np.arange(max(x0, 0), min(x1, LADO - 1) + 1), np.arange(max(y0, 0), min(y1, LADO - 1) + 1))
        d = (tu[1, 1] - tu[2, 1]) * (tu[0, 0] - tu[2, 0]) + (tu[2, 0] - tu[1, 0]) * (tu[0, 1] - tu[2, 1])
        if abs(d) < 1e-9:
            continue
        l0 = ((tu[1, 1] - tu[2, 1]) * (gx - tu[2, 0]) + (tu[2, 0] - tu[1, 0]) * (gy - tu[2, 1])) / d
        l1 = ((tu[2, 1] - tu[0, 1]) * (gx - tu[2, 0]) + (tu[0, 0] - tu[2, 0]) * (gy - tu[2, 1])) / d
        ok = (l0 >= -0.02) & (l1 >= -0.02) & (l0 + l1 <= 1.02)
        l = np.stack([l0[ok], l1[ok], 1 - l0[ok] - l1[ok]], 1)
        nt = np.cross(v3[t[1]] - v3[t[0]], v3[t[2]] - v3[t[0]]); nt = nt / (np.linalg.norm(nt) + 1e-12)
        alvo_p.append(l @ v3[t]); alvo_n.append(np.repeat(nt[None], ok.sum(), 0)); alvo_t.append(np.stack([gy[ok], gx[ok]], 1))
    ap, an, at = np.concatenate(alvo_p), np.concatenate(alvo_n), np.concatenate(alvo_t)
    _, viz = arv.query(np.hstack([ap, an * peso]), k=3, workers=-1)
    c = acalmar(cor[viz].mean(1), sat, bri)
    # vãos entre os tufos e cantos escondidos mais escuros (sombra pintada): a superfície mais perto de um ponto à frente
    # (medido na malha leve, a mesma dos texels, para ela não fazer sombra em si mesma)
    solta = cKDTree(ap[::max(1, len(ap) // 150000)])
    som = np.ones(len(ap))
    for d_ in (0.03, 0.07):
        r_ = d_ * np.ptp(v3[:, 1])
        som *= 0.55 + 0.45 * np.clip(solta.query(ap + an * r_ * 1.0, workers=-1)[0] / (r_ * 0.95), 0, 1) 
    c = c * np.clip(som * 1.08, 0.3, 1.0)[:, None]
    img[at[:, 0], at[:, 1]] = c; cheio[at[:, 0], at[:, 1]] = True
    # margem em volta das ilhas (senão o mip escurece as bordas)
    _, (iy, ix) = __import__('scipy.ndimage', fromlist=['x']).distance_transform_edt(~cheio, return_indices=True)
    jb = io.BytesIO(); Image.fromarray(img[iy, ix].astype(np.uint8)).save(jb, 'JPEG', quality=88)
    # base no chão, tronco no meio, altura 1
    y0, y1 = v3[:, 1].min(), v3[:, 1].max(); h = y1 - y0
    pe = v3[v3[:, 1] < y0 + 0.12 * h]
    v3 -= [(pe[:, 0].min() + pe[:, 0].max()) / 2, y0, (pe[:, 2].min() + pe[:, 2].max()) / 2]
    v3 = (v3 / h).astype(np.float32)
    buf = bytearray(); bvs = []; ac = []

    def add(arr, alvo, tipo, comp, mm=False):
        while len(buf) % 4: buf.append(0)
        bvs.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': arr.nbytes, 'target': alvo}); buf.extend(arr.tobytes())
        ac.append({'bufferView': len(bvs) - 1, 'componentType': comp, 'count': arr.size if tipo == 'SCALAR' else len(arr), 'type': tipo})
        if mm: ac[-1].update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        return len(ac) - 1
    at_ = {'POSITION': add(v3, 34962, 'VEC3', 5126, True), 'NORMAL': add(n3, 34962, 'VEC3', 5126), 'TEXCOORD_0': add(uv.astype(np.float32), 34962, 'VEC2', 5126)}
    ii = add(f3.astype(np.uint32).ravel(), 34963, 'SCALAR', 5125)
    while len(buf) % 4: buf.append(0)
    bvs.append({'buffer': 0, 'byteOffset': len(buf), 'byteLength': len(jb.getvalue())}); buf.extend(jb.getvalue())
    while len(buf) % 4: buf.append(0)
    d = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0, 'name': nome}],
         'meshes': [{'name': nome, 'primitives': [{'attributes': at_, 'indices': ii, 'material': 0}]}],
         'materials': [{'name': nome, 'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 0.9}}],
         'textures': [{'source': 0}], 'images': [{'name': nome, 'mimeType': 'image/jpeg', 'bufferView': len(bvs) - 1}],
         'accessors': ac, 'bufferViews': bvs, 'buffers': [{'byteLength': len(buf)}]}
    js = json.dumps(d, separators=(',', ':')).encode(); js += b' ' * (-len(js) % 4)
    with open('%s/%s.glb' % (pasta, nome), 'wb') as o:
        o.write(struct.pack('<4sII', b'glTF', 2, 28 + len(js) + len(buf)) + struct.pack('<I4s', len(js), b'JSON') + js + struct.pack('<I4s', len(buf), b'BIN\0') + bytes(buf))
    print(nome, 'tris', m.sum(), '->', len(f3), 'textura', round(cheio.mean(), 2), 'largura/altura', round(float(np.ptp(v3[:, 0])), 2))
