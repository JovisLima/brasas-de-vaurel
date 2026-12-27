#!/usr/bin/env python3
"""Faz a versão leve das peças secundárias do cenário (pedras dos paredões, ruínas, arvorezinhas): a forma grande em
poucos triângulos, e o que saiu da malha volta como luz, na textura de relevo (normal), com as bordas pintadas (quina
gasta mais clara, fresta mais escura, sem mudar o tom médio da peça).

O original não muda: a versão leve fica ao lado dele, em assets/modelos/tripo/lev_<nome>.glb, e quem decide usar uma ou
outra é scripts/modelos.gd (LEVES e LEVES_DE_LONGE). Chefes, colossos, portão e praça do sino não entram aqui.

Uso: python3 tools/pedras_leves.py            refaz todas as da LISTA (uns 2 min; precisa de g++, numpy e Pillow)
     python3 tools/pedras_leves.py pen_laje   só as que forem citadas
Depois: godot --headless --path . --import, e comparar com a cheia em tests/malhas_leves.tscn.

Ajustes de cada peça (o que faltar fica no padrão do núcleo, tools/pedras_leves.cpp):
  tris     triângulos da malha leve
  borda    quanto a quina clareia; fresta, quanto a fresta escurece; oclusao, a sombra nos cantos fechados
  costas   1 = as costas (-Z) valem tanto quanto a frente; menos que 1 = gasta menos triângulos ali (paredão)
  fundo    o mesmo para o que olha para baixo
  ajuste   voltas que devolvem o volume que a redução tira (folhagem encolhe sem isso)
  junta    distância, em fração do tamanho da peça, em que dois vértices viram um (malha rasgada precisa de mais)
  lado     lado das texturas (1024)
"""
import io
import json
import os
import re
import struct
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

AQUI = os.path.dirname(os.path.abspath(__file__))
PASTA = os.path.join(AQUI, "..", "assets", "modelos", "tripo")

ROCHA = ["tris=1200", "costas=0.5"]
FOLHAGEM = ["borda=0.12", "fresta=0.2", "oclusao=0.25", "fundo=1", "ajuste=3"]
LISTA = {
    # paredões (scripts/lajes.gd)
    "pen_musgo": ROCHA,
    "pen_laje": ROCHA,
    "pen_ruina": ROCHA,
    "cliff_wall_tall": ROCHA,
    "cliff_corner": ROCHA,
    "cliff_low_ridge": ["tris=900", "costas=0.5"],
    # muretas, colunas e arco das pontes (scripts/vila_arte.gd)
    "ruined_stone_wall": ["tris=1500"],
    "broken_columns_cluster": ["tris=2000"],
    "ruined_stone_arch": ["tris=2500"],
    # monte de ossos dos acampamentos (scripts/exploracao.gd): 0,5 m de altura, vinha com 42 mil
    "acp_ossos": ["tris=900", "junta=0.005", "lado=512"],
    # arvorezinhas e, só para longe, as árvores de copa cheia
    "nat_pinheirinho4": ["tris=1500"] + FOLHAGEM,
    "nat_arvore4": ["tris=2000"] + FOLHAGEM,
    "nat_arvore4b": ["tris=2000"] + FOLHAGEM,
    "nat_arvore5": ["tris=3000"] + FOLHAGEM,
    "nat_arvore7": ["tris=2000"] + FOLHAGEM,
    "nat_arvore7b": ["tris=2000"] + FOLHAGEM,
    "nat_arvore7c": ["tris=2000"] + FOLHAGEM,
}


TIPOS = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
CONTA = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def abrir(caminho):
    """O JSON e o bloco binário de um .glb."""
    b = open(caminho, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    k = 20 + n
    m = struct.unpack("<I", b[k:k + 4])[0]
    return j, b[k + 8:k + 8 + m]


def acessor(j, b, i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    t = np.dtype(TIPOS[a["componentType"]])
    c = CONTA[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride", 0) or t.itemsize * c
    if passo == t.itemsize * c:
        return np.frombuffer(b, t, a["count"] * c, ini).reshape(-1, c)
    cru = np.frombuffer(b, "u1", passo * (a["count"] - 1) + t.itemsize * c, ini)
    linhas = np.lib.stride_tricks.as_strided(cru, (a["count"], t.itemsize * c), (passo, 1))
    return np.frombuffer(linhas.tobytes(), t).reshape(-1, c)


def imagem(j, b, tex):
    im = j["images"][j["textures"][tex]["source"]]
    v = j["bufferViews"][im["bufferView"]]
    o = v.get("byteOffset", 0)
    return Image.open(io.BytesIO(b[o:o + v["byteLength"]])).convert("RGB")


def assar(j, b, malha, args, nucleo, tmp):
    """Passa uma malha do .glb pelo núcleo (ver `passar`)."""
    p = j["meshes"][malha]["primitives"][0]
    at = p["attributes"]
    pos, nor, uv = (acessor(j, b, at[k]).astype("<f4") for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    idx = acessor(j, b, p["indices"]).astype("<i4").reshape(-1, 3)
    mat = j["materials"][p["material"]]
    cor = imagem(j, b, mat["pbrMetallicRoughness"]["baseColorTexture"]["index"])
    rel = imagem(j, b, mat["normalTexture"]["index"]) if "normalTexture" in mat else None
    return passar(pos, nor, uv, idx, cor, rel, args, nucleo, tmp)


def passar(pos, nor, uv, idx, cor, rel, args, nucleo, tmp):
    """Passa uma malha pelo núcleo. Devolve vértices (posição, normal, tangente, uv), triângulos, cor e relevo."""
    ent, sai = os.path.join(tmp, "e.bin"), os.path.join(tmp, "s.bin")
    with open(ent, "wb") as f:
        f.write(struct.pack("<6i", len(pos), len(idx), *cor.size, *(rel.size if rel else (0, 0))))
        f.write(np.hstack([pos, nor, uv]).astype("<f4").tobytes())
        f.write(idx.tobytes())
        f.write(cor.tobytes())
        if rel:
            f.write(rel.tobytes())
    r = subprocess.run([nucleo, ent, sai] + args, capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(r.stderr or "o núcleo parou com o código %d" % r.returncode)
    s = open(sai, "rb").read()
    nv, nt, lado = struct.unpack("<3i", s[:12])
    v = np.frombuffer(s, "<f4", nv * 12, 12).reshape(-1, 12)
    k = 12 + nv * 48
    f = np.frombuffer(s, "<i4", nt * 3, k).reshape(-1, 3)
    k += nt * 12
    c = np.frombuffer(s, "u1", lado * lado * 3, k).reshape(lado, lado, 3)
    n = np.frombuffer(s, "u1", lado * lado * 3, k + c.size).reshape(lado, lado, 3)
    return v, f, Image.fromarray(c), Image.fromarray(n), r.stdout.strip()


class Glb:
    """Monta um .glb com um nó por malha, cada um com o seu material e as suas duas texturas."""
    def __init__(self):
        self.b = bytearray()
        self.j = {"asset": {"version": "2.0", "generator": "tools/pedras_leves.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [], "meshes": [],
            "materials": [], "textures": [], "images": [], "accessors": [], "bufferViews": [], "samplers": [{"magFilter": 9729, "minFilter": 9987}]}

    def vista(self, dados, alvo=None):
        while len(self.b) % 4:
            self.b.append(0)
        v = {"buffer": 0, "byteOffset": len(self.b), "byteLength": len(dados)}
        if alvo:
            v["target"] = alvo
        self.b += dados
        self.j["bufferViews"].append(v)
        return len(self.j["bufferViews"]) - 1

    def acessor(self, m, tipo, comp, alvo, limites=False):
        a = {"bufferView": self.vista(m.tobytes(), alvo), "componentType": comp, "count": m.size // CONTA[tipo], "type": tipo}
        if limites:
            a["min"], a["max"] = m.min(0).tolist(), m.max(0).tolist()
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def textura(self, im, nome, **jpg):
        f = io.BytesIO()
        im.save(f, "JPEG", optimize=True, **jpg)
        self.j["images"].append({"name": nome, "mimeType": "image/jpeg", "bufferView": self.vista(f.getvalue())})
        self.j["textures"].append({"sampler": 0, "source": len(self.j["images"]) - 1})
        return len(self.j["textures"]) - 1

    def malha(self, nome_no, nome, letra, v, f, cor, relevo, dois_lados):
        at = {"POSITION": self.acessor(v[:, 0:3].astype("<f4"), "VEC3", 5126, 34962, True), "NORMAL": self.acessor(v[:, 3:6].astype("<f4"), "VEC3", 5126, 34962),
            "TANGENT": self.acessor(v[:, 6:10].astype("<f4"), "VEC4", 5126, 34962), "TEXCOORD_0": self.acessor(v[:, 10:12].astype("<f4"), "VEC2", 5126, 34962)}
        ind = self.acessor(f.astype("<u2" if len(v) < 65536 else "<u4").reshape(-1, 1), "SCALAR", 5123 if len(v) < 65536 else 5125, 34963)
        c = self.textura(cor, letra + "cor", quality=88)
        r = self.textura(relevo, letra + "normal", quality=92, subsampling=0)
        self.j["materials"].append({"name": nome, "pbrMetallicRoughness": {"baseColorTexture": {"index": c}, "metallicFactor": 0.0, "roughnessFactor": 1.0},
            "normalTexture": {"index": r}, "doubleSided": dois_lados})
        self.j["meshes"].append({"name": nome, "primitives": [{"attributes": at, "indices": ind, "material": len(self.j["materials"]) - 1}]})
        self.j["nodes"].append({"name": nome_no, "mesh": len(self.j["meshes"]) - 1})
        self.j["scenes"][0]["nodes"].append(len(self.j["nodes"]) - 1)

    def gravar(self, caminho):
        while len(self.b) % 4:
            self.b.append(0)
        self.j["buffers"] = [{"byteLength": len(self.b)}]
        t = json.dumps(self.j, separators=(",", ":")).encode()
        t += b" " * (-len(t) % 4)
        with open(caminho, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(t) + 8 + len(self.b)))
            f.write(struct.pack("<I4s", len(t), b"JSON") + t)
            f.write(struct.pack("<I4s", len(self.b), b"BIN\0") + self.b)


def fazer(nome, nucleo):
    j, b = abrir(os.path.join(PASTA, nome + ".glb"))
    g = Glb()
    diz = []
    nos = [n for n in j["nodes"] if "mesh" in n]
    with tempfile.TemporaryDirectory() as tmp:
        for i, no in enumerate(nos):
            v, f, cor, relevo, conta = assar(j, b, no["mesh"], LISTA[nome], nucleo, tmp)
            letra = "abcdefghij"[i] + "_" if len(nos) > 1 else ""
            # sem ponto no nome: a Godot corta o nome da imagem no ponto
            dois_lados = j["materials"][j["meshes"][no["mesh"]]["primitives"][0]["material"]].get("doubleSided", False)
            g.malha(re.sub(r"\W", "_", no.get("name", nome)), (nome + "_" + letra).rstrip("_"), letra, v, f, cor, relevo, dois_lados)
            diz.append("  %s%s" % (letra, conta))
    saida = os.path.join(PASTA, "lev_" + nome + ".glb")
    g.gravar(saida)
    return "\n".join(["%s: %d KB" % (nome, os.path.getsize(saida) // 1024)] + diz)


def compilar(pasta):
    """Compila o núcleo dentro de `pasta` e devolve o caminho dele."""
    nucleo = os.path.join(pasta, "pedras_leves")
    subprocess.run(["g++", "-O2", "-std=c++17", "-pthread", os.path.join(AQUI, "pedras_leves.cpp"), "-o", nucleo], check=True)
    return nucleo


def main():
    nomes = sys.argv[1:] or list(LISTA)
    for n in nomes:
        if n not in LISTA:
            sys.exit("%s não está na LISTA" % n)
    with tempfile.TemporaryDirectory() as tmp:
        nucleo = compilar(tmp)
        with ThreadPoolExecutor(os.cpu_count()) as grupo:
            for r in grupo.map(lambda n: fazer(n, nucleo), nomes):
                print(r, flush=True)


if __name__ == "__main__":
    main()
