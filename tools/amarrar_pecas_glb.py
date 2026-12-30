# Amarra ao corpo as peças soltas de um .glb (patas, pinças, chifres) com um triângulo escondido lá dentro.
# Ao fazer os níveis de detalhe, a Godot joga fora peças inteiras para caber no limite: o Besouro-Raiz, que tem as patas
# separadas do casco, ficava sem nenhuma de longe e na versão leve das crias (Modelos.leve). Com um triângulo que liga a raiz
# da pata à pele do corpo, tudo conta como uma peça só. Não cria vértice nem mexe em pintura, esqueleto e animações.
# Precisa de numpy e scipy (o Python do Blender serve). tools/blender/fendas.py já chama.
#
#   python3 tools/amarrar_pecas_glb.py assets/modelos/tripo/fen_besouro_raiz.glb
import json
import struct
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree

MENOR = 200  # peça com menos vértices que isto (lasca de musgo, farpa) pode sumir de longe
TIPOS = {5121: "<u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}


def pecas(pos, tri):
    """Número da peça de cada vértice. Vértices no mesmo lugar (emenda de pintura) são o mesmo ponto, como na Godot."""
    _, ponto = np.unique(pos, axis=0, return_inverse=True)
    t = ponto.ravel()[tri]
    a, b = np.concatenate([t[:, 0], t[:, 1]]), np.concatenate([t[:, 1], t[:, 2]])
    n = int(ponto.max()) + 1
    return connected_components(coo_matrix((np.ones(len(a)), (a, b)), (n, n)), directed=False)[1][ponto.ravel()]


def lacos(pos, normal, tri, menor=MENOR):
    """Um triângulo por peça grande: do ponto mais fundo dela dentro da maior peça até a pele mais perto."""
    peca = pecas(pos, tri)
    tamanho = np.bincount(peca)
    corpo = np.where(peca == tamanho.argmax())[0]
    pele = cKDTree(pos[corpo])
    novos = []
    for k in np.where(tamanho >= menor)[0]:
        if k == tamanho.argmax():
            continue
        dela = np.where(peca == k)[0]
        d, q = pele.query(pos[dela])
        dentro = ((pos[dela] - pos[corpo[q]]) * normal[corpo[q]]).sum(1) < 0
        i = np.where(dentro, d, -d).argmax()
        t = tri[(tri == dela[i]).any(1)][0]
        novos.append((dela[i], next(v for v in t if v != dela[i]), corpo[q[i]]))
        print("  peça de %d vértices amarrada a %.3f de fundo" % (tamanho[k], d[i] if dentro[i] else -d[i]))
    return np.array(novos, int).reshape(-1, 3)


def amarrar(caminho, saida=None):
    dados = open(caminho, "rb").read()
    n = struct.unpack("<I", dados[12:16])[0]
    j, bruto = json.loads(dados[20:20 + n]), dados[28 + n:]
    blocos = [bytes(bruto[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) for v in j["bufferViews"]]

    def ler(i):
        a = j["accessors"][i]
        c = {"SCALAR": 1, "VEC3": 3}[a["type"]]
        return np.frombuffer(blocos[a["bufferView"]], TIPOS[a["componentType"]], a["count"] * c, a.get("byteOffset", 0)).reshape(-1, c)

    for p in (p for m in j["meshes"] for p in m["primitives"]):
        tri = ler(p["indices"]).reshape(-1, 3).astype(int)
        novos = lacos(ler(p["attributes"]["POSITION"]), ler(p["attributes"]["NORMAL"]), tri)
        a = j["accessors"][p["indices"]]
        assert sum(x.get("bufferView") == a["bufferView"] for x in j["accessors"]) == 1, "bloco dividido"
        todos = np.concatenate([tri, novos])
        blocos[a["bufferView"]] = todos.astype(TIPOS[a["componentType"]]).tobytes()
        a.update(count=todos.size, byteOffset=0)
        print("%s: %d peças amarradas ao corpo" % (caminho.split("/")[-1], len(novos)))
    corpo = bytearray()
    for v, bloco in zip(j["bufferViews"], blocos):
        corpo += b"\0" * (-len(corpo) % 4)
        v.update(byteOffset=len(corpo), byteLength=len(bloco))
        corpo += bloco
    corpo += b"\0" * (-len(corpo) % 4)
    j["buffers"][0]["byteLength"] = len(corpo)
    texto = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    texto += b" " * (-len(texto) % 4)
    with open(saida or caminho, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(texto) + len(corpo)))
        f.write(struct.pack("<I4s", len(texto), b"JSON") + texto + struct.pack("<I4s", len(corpo), b"BIN\0") + corpo)


if __name__ == "__main__":
    for c in sys.argv[1:]:
        amarrar(c)
