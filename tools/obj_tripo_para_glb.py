# Converte o .obj exportado pelo conector do Tripo num .glb que a Godot abre. O .glb do conector vem com
# EXT_meshopt_compression, que a Godot 4.6 não lê; o .obj (zip) traz a mesma malha e a textura de cor.
# Gira a malha em volta de Y (o jogo espera a frente em +Z) e põe os pés em y = 0.
# Uso: python3 tools/obj_tripo_para_glb.py modelo.obj textura.jpg saida.glb [giro em graus=0] [lado da textura=2048]
#      [braços: ombro_x,ombro_y,teto_y,graus] = abaixa os braços de um modelo que veio em T (medidas do arquivo;
#      só o que passa de ombro_x para fora e fica abaixo de teto_y gira em volta do ombro)
# A Ruína Andante (and_ruina.glb): giro -90, lado 2048, braços 0.19,0.57,0.625,62
import io, json, math, struct, sys
import numpy as np
from PIL import Image

obj, tex, dst = sys.argv[1:4]
giro = math.radians(float(sys.argv[4])) if len(sys.argv) > 4 else 0.0
lado = int(sys.argv[5]) if len(sys.argv) > 5 else 2048
v, vt, vn, idx, mapa, cantos = [], [], [], [], {}, []
for linha in open(obj):
    p = linha.split()
    if not p:
        continue
    if p[0] == "v":
        v.append([float(x) for x in p[1:4]])
    elif p[0] == "vt":
        vt.append([float(p[1]), 1.0 - float(p[2])])
    elif p[0] == "vn":
        vn.append([float(x) for x in p[1:4]])
    elif p[0] == "f":
        c = []
        for q in p[1:]:
            if q not in mapa:
                mapa[q] = len(cantos)
                cantos.append([int(x) - 1 for x in q.split("/")])
            c.append(mapa[q])
        for k in range(1, len(c) - 1):
            idx += [c[0], c[k], c[k + 1]]
cantos = np.array(cantos)
c, s = math.cos(giro), math.sin(giro)
rot = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
pos = (np.array(v) @ rot.T)[cantos[:, 0]]
pos[:, 1] -= pos[:, 1].min()
nor = (np.array(vn) @ rot.T)[cantos[:, 2]]
if len(sys.argv) > 6:
    ox, oy, teto, graus = [float(x) for x in sys.argv[6].split(",")]
    sinal = np.sign(pos[:, 0])
    w = np.clip((np.abs(pos[:, 0]) - ox) / 0.05, 0, 1) * (pos[:, 1] > oy - 0.14)
    # perto do ombro, o beiral do telhado (acima do teto ou longe do meio) não acompanha o braço;
    # a braçadeira de madeira, logo depois do beiral, chega um pouco mais alto que o braço
    ax = np.abs(pos[:, 0])
    w *= (ax > ox + 0.08) | (pos[:, 1] < np.where(ax > ox + 0.05, teto + 0.018, teto))
    a = -sinal * w * math.radians(graus)
    ca, sa = np.cos(a), np.sin(a)
    dx, dy = pos[:, 0] - sinal * ox, pos[:, 1] - oy
    pos[:, 0], pos[:, 1] = sinal * ox + dx * ca - dy * sa, oy + dx * sa + dy * ca
    nx, ny = nor[:, 0].copy(), nor[:, 1].copy()
    nor[:, 0], nor[:, 1] = nx * ca - ny * sa, nx * sa + ny * ca
partes = [pos.astype("<f4"), nor.astype("<f4"), np.array(vt)[cantos[:, 1]].astype("<f4"), np.array(idx, dtype="<u4")]
im = Image.open(tex).convert("RGB")
if max(im.size) > lado:
    im = im.resize((lado, lado), Image.LANCZOS)
b = io.BytesIO()
im.save(b, "JPEG", quality=88)
blob, bvs = b"", []
for d in [p.tobytes() for p in partes] + [b.getvalue()]:
    bvs.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(d)})
    blob += d + b"\0" * (-len(d) % 4)
g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "modelo", "mesh": 0}],
     "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
     "materials": [{"name": "modelo", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.9}}],
     "textures": [{"source": 0}], "images": [{"name": "cor", "mimeType": "image/jpeg", "bufferView": 4}],
     "accessors": [{"bufferView": 0, "componentType": 5126, "count": len(pos), "type": "VEC3", "min": pos.min(0).tolist(), "max": pos.max(0).tolist()},
                   {"bufferView": 1, "componentType": 5126, "count": len(pos), "type": "VEC3"},
                   {"bufferView": 2, "componentType": 5126, "count": len(pos), "type": "VEC2"},
                   {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"}],
     "bufferViews": bvs, "buffers": [{"byteLength": len(blob)}]}
j = json.dumps(g).encode()
j += b" " * (-len(j) % 4)
with open(dst, "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
print(dst, len(pos), "vértices", len(idx) // 3, "triângulos", pos.min(0).round(3), pos.max(0).round(3))
