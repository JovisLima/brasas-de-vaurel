# Reduz um colosso do Tripo para o jogo: textura de cor 2048, relevo 1024 (JPEG), sem metal/rugosidade,
# sem esqueleto (o rig do Tripo não serve; a animação fica no shader) e com a frente virada para +Z.
# Uso: python3 tools/reduzir_colosso.py entrada.glb saida.glb  (precisa de pygltflib, pillow e numpy)
import sys, io, pygltflib
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
g = pygltflib.GLTF2().load(src)
blob = g.binary_blob()
def img_bytes(i):
    bv = g.bufferViews[g.images[i].bufferView]
    return blob[bv.byteOffset or 0:(bv.byteOffset or 0) + bv.byteLength]
new = {}
for i, im in enumerate(g.images):
    pil = Image.open(io.BytesIO(img_bytes(i)))
    print(im.name, pil.size, pil.mode)
    if '_rm.' in (im.name or ''):
        continue
    lado = 2048 if 'basecolor' in im.name else 1024
    if pil.size[0] > lado:
        pil = pil.resize((lado, lado), Image.LANCZOS)
    b = io.BytesIO(); pil.convert('RGB').save(b, 'JPEG', quality=86); new[i] = b.getvalue()
# material: tira metal/rugosidade
m = g.materials[0]
m.pbrMetallicRoughness.metallicRoughnessTexture = None
m.pbrMetallicRoughness.metallicFactor = 0.0
m.pbrMetallicRoughness.roughnessFactor = 0.9
# textura/imagem do rm sai: remapeia índices
rm_img = [i for i, im in enumerate(g.images) if '_rm.' in (im.name or '')][0]
rm_tex = [t for t, tx in enumerate(g.textures) if tx.source == rm_img][0]
keep_imgs = [i for i in range(len(g.images)) if i != rm_img]
imap = {o: n for n, o in enumerate(keep_imgs)}
keep_tex = [t for t in range(len(g.textures)) if t != rm_tex]
tmap = {o: n for n, o in enumerate(keep_tex)}
m.pbrMetallicRoughness.baseColorTexture.index = tmap[m.pbrMetallicRoughness.baseColorTexture.index]
m.normalTexture.index = tmap[m.normalTexture.index]
g.textures = [g.textures[t] for t in keep_tex]
for tx in g.textures: tx.source = imap[tx.source]
# rebuild buffer: copy every non-image bufferView, then images
img_bvs = {im.bufferView: i for i, im in enumerate(g.images)}
out = bytearray(); bvmap = {}; newbvs = []
for k, bv in enumerate(g.bufferViews):
    if k in img_bvs:
        i = img_bvs[k]
        if i == rm_img: continue
        data = new[i]
    else:
        data = blob[(bv.byteOffset or 0):(bv.byteOffset or 0) + bv.byteLength]
    while len(out) % 4: out.append(0)
    nb = pygltflib.BufferView(buffer=0, byteOffset=len(out), byteLength=len(data), byteStride=bv.byteStride, target=bv.target)
    out += data; bvmap[k] = len(newbvs); newbvs.append(nb)
g.bufferViews = newbvs
for a in g.accessors:
    if a.bufferView is not None: a.bufferView = bvmap[a.bufferView]
g.images = [g.images[i] for i in keep_imgs]
for im in g.images:
    im.bufferView = bvmap[im.bufferView]; im.mimeType = 'image/jpeg'
    im.name = im.name.replace('.png', '.jpg')
g.buffers[0].byteLength = len(out)
g.set_binary_blob(bytes(out))
g.save_binary(dst)
# sem esqueleto: o rig do Tripo não serve; animação vai no shader
g = pygltflib.GLTF2().load(dst)
pr = g.meshes[0].primitives[0]
pr.attributes.JOINTS_0 = None; pr.attributes.WEIGHTS_0 = None
for n in g.nodes:
    n.skin = None
g.skins = []
# tira os nós dos ossos da cena (ficam soltos, sem filhos de malha)
g.save_binary(dst)
# sem esqueleto, as matrizes dos nós (giro de 90° e descida de meia altura) passariam a valer:
# zera para a malha ficar como o Tripo a mostrava (pés em y = 0)
g = pygltflib.GLTF2().load(dst)
for n in g.nodes:
    n.matrix = None
g.nodes[2].children = [3]
g.save_binary(dst)
# ...e gira a malha como o nó girava: a frente do bicho (+X no arquivo cru) vai para +Z,
# igual aos outros modelos do Tripo. (x, y, z) -> (-z, y, x)
import numpy as np
g = pygltflib.GLTF2().load(dst)
blob = bytearray(g.binary_blob())
pr = g.meshes[0].primitives[0]
for ai in (pr.attributes.POSITION, pr.attributes.NORMAL):
    a = g.accessors[ai]; bv = g.bufferViews[a.bufferView]
    off = (bv.byteOffset or 0) + (a.byteOffset or 0)
    arr = np.frombuffer(bytes(blob[off:off + a.count * 12]), dtype=np.float32).reshape(-1, 3).copy()
    arr = np.stack([-arr[:, 2], arr[:, 1], arr[:, 0]], 1).astype(np.float32)
    blob[off:off + a.count * 12] = arr.tobytes()
    a.min = arr.min(0).tolist(); a.max = arr.max(0).tolist()
g.set_binary_blob(bytes(blob))
g.save_binary(dst)
