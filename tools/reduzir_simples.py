# Deixa um objeto do Tripo leve para espalhar aos milhares: só a textura de cor (JPEG, lado máximo LADO),
# sem metal/rugosidade nem relevo (normal map). A malha não muda.
# Uso: python3 tools/reduzir_simples.py entrada.glb saida.glb [lado=1024]  (precisa de pygltflib e pillow)
import sys, io, pygltflib
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
LADO = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
g = pygltflib.GLTF2().load(src)
blob = g.binary_blob()
def bv_bytes(i):
    bv = g.bufferViews[i]
    o = bv.byteOffset or 0
    return blob[o:o + bv.byteLength]
m = g.materials[0]
pbr = m.pbrMetallicRoughness
cor_tex = pbr.baseColorTexture.index
cor_img = g.textures[cor_tex].source
pil = Image.open(io.BytesIO(bv_bytes(g.images[cor_img].bufferView))).convert('RGB')
if max(pil.size) > LADO:
    pil = pil.resize((LADO, LADO), Image.LANCZOS)
b = io.BytesIO(); pil.save(b, 'JPEG', quality=88); jpg = b.getvalue()
pbr.metallicRoughnessTexture = None
pbr.metallicFactor = 0.0
pbr.roughnessFactor = 0.9
m.normalTexture = None
m.occlusionTexture = None
m.emissiveTexture = None
img_bvs = {im.bufferView for im in g.images}
out = bytearray(); bvs = []; bvmap = {}
for i, bv in enumerate(g.bufferViews):
    if i in img_bvs:
        continue
    while len(out) % 4: out.append(0)
    d = bv_bytes(i)
    bvmap[i] = len(bvs)
    bvs.append(pygltflib.BufferView(buffer=0, byteOffset=len(out), byteLength=len(d), byteStride=bv.byteStride, target=bv.target))
    out += d
while len(out) % 4: out.append(0)
bvs.append(pygltflib.BufferView(buffer=0, byteOffset=len(out), byteLength=len(jpg)))
out += jpg
for a in g.accessors:
    a.bufferView = bvmap[a.bufferView]
im = g.images[cor_img]
g.images = [pygltflib.Image(name=im.name, mimeType='image/jpeg', bufferView=len(bvs) - 1)]
tx = g.textures[cor_tex]
g.textures = [pygltflib.Texture(sampler=tx.sampler, source=0)]
pbr.baseColorTexture.index = 0
g.bufferViews = bvs
g.buffers = [pygltflib.Buffer(byteLength=len(out))]
g.set_binary_blob(bytes(out))
g.save_binary(dst)
