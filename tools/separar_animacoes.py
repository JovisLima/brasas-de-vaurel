"""Separa clipes de um .glb de animações num .glb pequeno, só com o esqueleto (sem malha nem textura).

Uso: python3 tools/separar_animacoes.py <entrada.glb> <saida.glb> <clipe> [clipe...]
Usado com a Universal Animation Library (Quaternius, CC0) em assets/modelos/personagens/espada/.
"""
import json
import struct
import sys


def main():
    entrada, saida, clipes = sys.argv[1], sys.argv[2], sys.argv[3:]
    with open(entrada, "rb") as f:
        dados = f.read()
    n = struct.unpack("<I", dados[12:16])[0]
    j = json.loads(dados[20:20 + n])
    binario = dados[28 + n:]
    achados = {a["name"]: a for a in j["animations"]}
    faltam = [c for c in clipes if c not in achados]
    if faltam:
        sys.exit("sem o clipe: %s (tem: %s)" % (faltam, sorted(achados)))
    novo, vistas, acessos, mapa = bytearray(), [], [], {}

    def acesso(i):
        if i in mapa:
            return mapa[i]
        a = dict(j["accessors"][i])
        v = j["bufferViews"][a["bufferView"]]
        comp = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
        assert a["componentType"] == 5126 and "byteStride" not in v
        ini = v.get("byteOffset", 0) + a.pop("byteOffset", 0)
        tam = a["count"] * comp * 4
        a["bufferView"] = len(vistas)
        vistas.append({"buffer": 0, "byteOffset": len(novo), "byteLength": tam})
        novo.extend(binario[ini:ini + tam])
        mapa[i] = len(acessos)
        acessos.append(a)
        return mapa[i]

    anims = []
    for c in clipes:
        a = achados[c]
        anims.append({"name": c, "channels": a["channels"], "samplers": [
            dict(s, input=acesso(s["input"]), output=acesso(s["output"])) for s in a["samplers"]]})
    pele = dict(j["skins"][0])
    if "inverseBindMatrices" in pele:
        pele["inverseBindMatrices"] = acesso(pele["inverseBindMatrices"])
    nos = []
    for no in j["nodes"]:
        no = dict(no)
        no.pop("mesh", None)
        no.pop("skin", None)
        no.pop("extensions", None)
        nos.append(no)
    fora = {"asset": j["asset"], "scene": j.get("scene", 0), "scenes": j["scenes"], "nodes": nos, "skins": [pele],
            "animations": anims, "accessors": acessos, "bufferViews": vistas, "buffers": [{"byteLength": len(novo)}]}
    texto = json.dumps(fora, separators=(",", ":")).encode()
    texto += b" " * (-len(texto) % 4)
    novo.extend(b"\0" * (-len(novo) % 4))
    fora_bin = struct.pack("<III", 0x46546C67, 2, 28 + len(texto) + len(novo))
    fora_bin += struct.pack("<II", len(texto), 0x4E4F534A) + texto + struct.pack("<II", len(novo), 0x004E4942) + bytes(novo)
    with open(saida, "wb") as f:
        f.write(fora_bin)
    print(saida, len(fora_bin) // 1024, "KB")


if __name__ == "__main__":
    main()
