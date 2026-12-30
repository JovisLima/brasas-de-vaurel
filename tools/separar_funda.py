"""Separa a bolsa e a pedra da funda do Tripo (arm_funda.glb), para as tiras poderem ser vivas (scripts/funda_viva.gd).
Escreve assets/modelos/tripo/arm_funda_bolsa.glb com duas malhas, "bolsa" e "pedra", sem textura (a cor é a da original,
com os mesmos UVs), em metros, com a boca da bolsa para +Y e a origem na boca, entre os dois nós em que as tiras prendem.

    python3 tools/separar_funda.py
"""
import json
import struct

import numpy as np
from PIL import Image

PASTA = "assets/modelos/tripo/"
METROS = 0.5          # o modelo inteiro tem 1 de altura; na mão a bolsa fica com uns 17 cm
FUNDO, BOCA = 0.2, 0.585   # onde a bolsa começa e acaba
TIRAS = [(-0.078, 0.125), (0.078, -0.115)]  # as duas tiras, na boca
GROSSA = 0.042


def ler():
    d = open(PASTA + "arm_funda.glb", "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    b = d[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        t = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a["componentType"]]
        k = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        return np.frombuffer(b, t, a["count"] * k, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, k)
    p = j["meshes"][0]["primitives"][0]
    return [acc(p["attributes"][x]) for x in ("POSITION", "NORMAL", "TEXCOORD_0")] + [acc(p["indices"]).reshape(-1, 3).astype(int)]


def main():
    v, n, uv, f = ler()
    cor = np.asarray(Image.open(PASTA + "arm_funda_0.jpg").convert("RGB")).astype(int)
    c, u = v[f].mean(1), uv[f].mean(1)
    tom = cor[(u[:, 1] * cor.shape[0]).astype(int) % cor.shape[0], (u[:, 0] * cor.shape[1]).astype(int) % cor.shape[1]]
    cinza = (np.abs(tom[:, 0] - tom[:, 2]) < 25) & (c[:, 1] > 0.5) & (np.hypot(c[:, 0] - 0.01, c[:, 2]) < 0.125)
    # alisa a beira da pedra: cada triângulo segue a maioria dos vizinhos
    for _ in range(4):
        voto = np.zeros(len(v))
        conta = np.zeros(len(v))
        for k in range(3):
            np.add.at(voto, f[:, k], cinza)
            np.add.at(conta, f[:, k], 1)
        cinza = (voto[f] / conta[f]).mean(1) > 0.5
    tira = np.min([np.hypot(c[:, 0] - x, c[:, 2] - z) for x, z in TIRAS], 0) < GROSSA
    bolsa = ~cinza & (c[:, 1] > FUNDO) & (c[:, 1] < 0.66) & ~(tira & (c[:, 1] > BOCA)) & ~((c[:, 1] > 0.625))
    meio = np.array([np.mean([t[0] for t in TIRAS]), BOCA, np.mean([t[1] for t in TIRAS])])
    malhas, pedacos, acessos, vistas = [], b"", [], []
    for nome, quais in (("bolsa", bolsa), ("pedra", cinza)):
        g = f[quais]
        usa, ix = np.unique(g, return_inverse=True)
        dados = [((v[usa] - meio) * METROS).astype("<f4"), n[usa].astype("<f4"), uv[usa].astype("<f4"), ix.reshape(-1).astype("<u2")]
        ids = []
        for k, a in enumerate(dados):
            vistas.append({"buffer": 0, "byteOffset": len(pedacos), "byteLength": a.nbytes, "target": 34963 if k == 3 else 34962})
            pedacos += a.tobytes() + b"\0" * (-a.nbytes % 4)
            ac = {"bufferView": len(vistas) - 1, "componentType": 5123 if k == 3 else 5126, "count": len(a), "type": ["VEC3", "VEC3", "VEC2", "SCALAR"][k]}
            if k == 0:
                ac["min"], ac["max"] = a.min(0).tolist(), a.max(0).tolist()
            acessos.append(ac)
            ids.append(len(acessos) - 1)
        malhas.append({"name": nome, "primitives": [{"attributes": {"POSITION": ids[0], "NORMAL": ids[1], "TEXCOORD_0": ids[2]}, "indices": ids[3]}]})
        print(nome, len(g), "triângulos", acessos[ids[0]]["min"], acessos[ids[0]]["max"])
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0, 1]}], "nodes": [{"name": m["name"], "mesh": i} for i, m in enumerate(malhas)],
         "meshes": malhas, "accessors": acessos, "bufferViews": vistas, "buffers": [{"byteLength": len(pedacos)}]}
    t = json.dumps(j).encode()
    t += b" " * (-len(t) % 4)
    open(PASTA + "arm_funda_bolsa.glb", "wb").write(
        struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(pedacos)) + struct.pack("<I4s", len(t), b"JSON") + t
        + struct.pack("<I4s", len(pedacos), b"BIN\0") + pedacos)


main()
