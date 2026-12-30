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


def dentro_de(p, t):
    """O ponto está mesmo dentro da casca de triângulos `t`? (ângulo sólido: aceita casca com furos)"""
    a, b, c = (t[:, k] - p for k in range(3))
    la, lb, lc = (np.linalg.norm(v, axis=1) for v in (a, b, c))
    cima = (a * np.cross(b, c)).sum(1)
    baixo = la * lb * lc + (a * b).sum(1) * lc + (b * c).sum(1) * la + (c * a).sum(1) * lb
    return abs(np.arctan2(cima, baixo).sum()) > np.pi


def lacos(pos, normal, tri, menor=MENOR, perto=None):
    """Um triângulo por peça grande: do ponto mais fundo dela dentro de uma peça maior até a pele mais perto. Com `perto`, num
    ponto da costura do UV dela perto dali: o triângulo fica sem área e não aparece nem quando a peça sai do lugar."""
    peca = pecas(pos, tri)
    tamanho = np.bincount(peca)
    ordem = [k for k in np.argsort(-tamanho) if tamanho[k] >= menor]
    novos = []
    for n, k in enumerate(ordem[1:], 1):
        dela = np.where(peca == k)[0]
        melhor = (-np.inf,)
        for maior in ordem[:n]:
            dono = np.where(peca == maior)[0]
            d, q = cKDTree(pos[dono]).query(pos[dela])
            dentro = ((pos[dela] - pos[dono[q]]) * normal[dono[q]]).sum(1) < 0
            casca = pos[tri[peca[tri[:, 0]] == maior]]
            for i in np.where(dentro)[0][np.argsort(-d[dentro])]:  # num canto, a normal da pele mais perto engana
                if dentro_de(pos[dela[i]], casca):
                    break
                dentro[i] = False
            fundo = np.where(dentro, d, -d)
            if perto is not None:
                _, lugar, vezes = np.unique(pos[dela], axis=0, return_inverse=True, return_counts=True)
                fundo = -np.linalg.norm(pos[dela] - perto, axis=1) - (vezes[lugar.ravel()] < 2)
            i = fundo.argmax()
            melhor = max(melhor, (fundo[i], dela[i], dono[q[i]]))
        fundo, a, c = melhor
        t = tri[(tri == a).any(1)][0]
        par = [v for v in dela if v != a and (pos[v] == pos[a]).all()] if perto is not None else []  # na costura: triângulo sem área
        novos.append((a, par[0] if par else next(v for v in t if v != a), c))
        print("  peça de %d vértices amarrada a %.3f de fundo" % (tamanho[k], fundo))
    return np.array(novos, int).reshape(-1, 3)


def amarrar(caminho, saida=None, perto=None):
    """`perto`: ponto nos eixos do Blender (ver `lacos`)."""
    perto = perto and np.array([perto[0], perto[2], -perto[1]])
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
        novos = lacos(ler(p["attributes"]["POSITION"]), ler(p["attributes"]["NORMAL"]), tri, perto=perto)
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
