# Monta as três peças da barca da travessia a partir do .obj do conector do Tripo (proa em -X, prancha em +X):
#   trv_barca.glb           casco sem a prancha e sem a tranca da popa (a passagem fica livre)
#   trv_barca_prancha.glb   a prancha, com a dobradiça na origem e deitada na horizontal (o jogo a levanta e abaixa)
#   trv_barca_quebrada.glb  a barca antes do conserto: rombo no convés, amurada partida e a prancha caída no fundo
# Saem em metros (COMP de ponta a ponta), com a proa em -Z, o meio do casco em x = z = 0 e a linha d'água em y = 0.
# As medidas do convés que saem na tela são as constantes de scripts/barca.gd.
# Uso: python3 tools/barca_do_tripo.py modelo.obj textura.jpg assets/modelos/tripo
import io, json, math, struct, sys
import numpy as np
from PIL import Image

COMP = 15.0
CALADO = 0.25  # quanto do casco fica dentro da água (m)
# tudo daqui para baixo em frações do comprimento, nos eixos do arquivo (x ao longo, y para cima, z para os lados)
DOBRADICA = 0.335
PRANCHA_Z = (-0.098, 0.070)

obj, tex, pasta = sys.argv[1:4]
v, vt, vn, tri = [], [], [], []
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
        c = [[int(x) - 1 for x in q.split("/")] for q in p[1:]]
        for k in range(1, len(c) - 1):
            tri.append([c[0], c[k], c[k + 1]])
v, vt, vn, tri = np.array(v), np.array(vt), np.array(vn), np.array(tri)
P, U, N = v[tri[:, :, 0]], vt[tri[:, :, 1]], vn[tri[:, :, 2]]  # (triângulos, 3, eixos)
C = P.mean(1)
x, y, z = C.T
em_z = (z > PRANCHA_Z[0]) & (z < PRANCHA_Z[1])
prancha = (x > DOBRADICA) & em_z & (y < 0.10)
tranca = (x > 0.27) & em_z & (y > 0.088) & ~prancha

rng = np.random.default_rng(7)
R = np.array([[0.0, 0, 1], [0, 1, 0], [1, 0, 0]])  # troca x por z ...
R[0, 2] = -1.0                                       # ... sem espelhar: x' = -z, z' = x


def jogo(p):
    q = p @ R.T * COMP
    q[..., 1] -= CALADO
    return q


def gira(p, n, eixo, ang, em=(0, 0, 0)):
    e = np.array(eixo, float) / np.linalg.norm(eixo)
    K = np.array([[0, -e[2], e[1]], [e[2], 0, -e[0]], [-e[1], e[0], 0]])
    M = np.eye(3) + math.sin(ang) * K + (1 - math.cos(ang)) * K @ K
    em = np.array(em, float)
    return (p - em) @ M.T + em, n @ M.T


def grava(nome, partes, lado):
    pos = np.concatenate([a for a, _, _ in partes]).reshape(-1, 3)
    nor = np.concatenate([b for _, b, _ in partes]).reshape(-1, 3)
    uv = np.concatenate([c for _, _, c in partes]).reshape(-1, 2)
    junto, idx = np.unique(np.round(np.hstack([pos, nor, uv]), 5), axis=0, return_inverse=True)
    dados = [junto[:, :3].astype("<f4"), junto[:, 3:6].astype("<f4"), junto[:, 6:].astype("<f4"), idx.reshape(-1).astype("<u4")]
    im = Image.open(tex).convert("RGB")
    if max(im.size) > lado:
        im = im.resize((lado, lado), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "JPEG", quality=88)
    blob, bvs = b"", []
    for d in [p.tobytes() for p in dados] + [b.getvalue()]:
        bvs.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(d)})
        blob += d + b"\0" * (-len(d) % 4)
    n = len(junto)
    g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "modelo", "mesh": 0}],
         "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
         "materials": [{"name": "modelo", "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.9}}],
         "textures": [{"source": 0}], "images": [{"name": "cor", "mimeType": "image/jpeg", "bufferView": 4}],
         "accessors": [{"bufferView": 0, "componentType": 5126, "count": n, "type": "VEC3", "min": dados[0].min(0).tolist(), "max": dados[0].max(0).tolist()},
                       {"bufferView": 1, "componentType": 5126, "count": n, "type": "VEC3"},
                       {"bufferView": 2, "componentType": 5126, "count": n, "type": "VEC2"},
                       {"bufferView": 3, "componentType": 5125, "count": len(idx), "type": "SCALAR"}],
         "bufferViews": bvs, "buffers": [{"byteLength": len(blob)}]}
    j = json.dumps(g).encode()
    j += b" " * (-len(j) % 4)
    with open(f"{pasta}/{nome}.glb", "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(blob)) + struct.pack("<I4s", len(j), b"JSON") + j + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(nome, n, "vértices", len(idx) // 3, "triângulos", dados[0].min(0).round(2), dados[0].max(0).round(2))


Q, NQ = jogo(P), N @ R.T

# prancha: da dobradiça (na soleira) até a ponta, deitada
topo = prancha & (NQ.mean(1)[:, 1] > 0.8)
a, bb = np.polyfit(Q.mean(1)[topo][:, 2], Q.mean(1)[topo][:, 1], 1)
eixo_z = DOBRADICA * COMP
soleira = a * eixo_z + bb
dob = np.array([np.mean(Q[prancha][..., 0]), soleira, eixo_z])
pp, pn = gira(Q, NQ, (1, 0, 0), math.atan(a), dob)
pp -= dob
# as farpas dos batentes da popa que entraram no recorte voltam para o casco
cx, cy, cz = pp.mean(1).T
prancha &= (np.abs(cx) < 1.02) & (np.abs(cy) < 0.45) & ((cz > 0.45) | (np.abs(cy) < 0.09))
casco = ~prancha & ~tranca
pp, pn = pp[prancha], pn[prancha]
grava("trv_barca_prancha", [(pp, pn, U[prancha])], 1024)
grava("trv_barca", [(Q[casco], NQ[casco], U[casco])], 2048)

# quebrada: pedaços a menos, com a borda irregular (sorteio por triângulo perto da beira)
ruido = rng.uniform(0.8, 1.25, len(C))
rombo = (((x - 0.13) / 0.085) ** 2 + ((z + 0.035) / 0.06) ** 2 < ruido) & (y < 0.062)
rombo |= (((x + 0.12) / 0.05) ** 2 + ((z - 0.05) / 0.035) ** 2 < ruido) & (y < 0.062)
amurada = (z > 0.07) & (y > 0.075) & (x > -0.06 + 0.02 * ruido) & (x < 0.17 + 0.02 * ruido)
amurada |= (z < -0.08) & (y > 0.09) & (x > 0.12 + 0.02 * ruido) & (x < 0.24)
fica = casco & ~rombo & ~amurada
partes = [(Q[fica], NQ[fica], U[fica])]
# a prancha caída, atravessada no convés, e um resto da amurada solto do outro lado
cp, cn = gira(pp, pn, (0, 1, 0), 2.2)
cp, cn = gira(cp, cn, (1, 0, 0.3), 0.16)
partes.append((cp + np.array([-0.1, 0.62, -0.5]), cn, U[prancha]))
solto = (z > 0.07) & (y > 0.105) & (x > 0.02) & (x < 0.15)
meio = Q[solto].reshape(-1, 3).mean(0)
sp, sn = gira(Q[solto] - meio, NQ[solto], (0, 0, 1), 1.45)
sp, sn = gira(sp, sn, (0, 1, 0), 0.7)
partes.append((sp + np.array([-0.5, 0.52, -1.9]), sn, U[solto]))
grava("trv_barca_quebrada", partes, 1024)

conves = casco & (NQ.mean(1)[:, 1] > 0.8) & (np.abs(z + 0.012) < 0.1) & (x > -0.2) & (x < 0.27) & (y < 0.055)
print("dobradiça", dob.round(3), "convés", round(float(np.median(Q[conves][..., 1])), 3), "prancha até", round(float(pp[..., 2].max()), 3),
      "largura", pp[..., 0].min().round(2), pp[..., 0].max().round(2))
