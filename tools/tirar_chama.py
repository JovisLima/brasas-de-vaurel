#!/usr/bin/env python3
"""Tira a chama (ou a fumaça) esculpida dos modelos com fogo e põe carvão em brasa no lugar.

O gerador de modelos entrega o fogo como um calombo maciço, que não se mexe, não apaga na chuva e aparece por baixo da
chama viva do jogo (Fx.fogo). Aqui saem só as faces dele, e o buraco vira um leito de brasa com carvões, pintado num
canto da textura que ficou livre. O resto da malha, da textura e do material fica como veio.

  python3 tools/tirar_chama.py                # todos os modelos da tabela, no próprio arquivo
  python3 tools/tirar_chama.py pr_fogareiro   # só um

Serve uma vez para cada modelo (de novo, só com o arquivo original do gerador). Precisa de numpy e Pillow. Depois:
godot --headless --path . --import. Quando a chama era o ponto mais alto, o modelo fica mais baixo: o programa mostra a
conta, e quem usa a peça (structure.gd, pira.gd...) pede a altura nova para ela continuar do mesmo tamanho.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw

PASTA = "assets/modelos/tripo/"
# cor média da face: laranja e amarelo; laranja escuro; amarelo; creme
FOGO = lambda c: c[:, 0] - c[:, 2] > 75
LARANJA = lambda c: (c[:, 0] > 95) & (c[:, 2] < c[:, 0] * 0.42)
AMARELO = lambda c: (c[:, 0] > 190) & (c[:, 2] < c[:, 0] * 0.45) & (c[:, 1] > 110)
CREME = lambda c: (c[:, 2] > c[:, 0] * 0.56) & (c[:, 0] > 120)
# modelo: o que sai [x, z, raio, acima desta altura, cor], os leitos [x, y, z, raio, quantos carvões, raio dos carvões]
# e se a brasa está acesa. Tudo nas medidas do arquivo.
MODELOS = {
    # a fumaça, e os carvões que tinham cor de barro
    "vil_torre_n1": ([(0.0, 0.0, 0.2, 0.87, None), (0.0, 0.0, 0.053, 0.8, None)],
                     [(0.0, 0.824, 0.0, 0.057, 14, 0.044)], True),
    "vil_torre_n2": ([(0.001, -0.0285, 0.069, 0.857, None), (0.001, -0.0285, 0.09, 0.87, None)],
                     [(0.001, 0.858, -0.0285, 0.081, 15, 0.063)], True),
    "vil_torre_n3": ([(0.0, -0.011, 0.066, 0.775, FOGO)], [(0.0, 0.781, -0.011, 0.052, 11, 0.045)], True),
    "vil_portao": ([(-0.27, -0.001, 0.046, 0.574, None), (-0.27, -0.001, 0.06, 0.589, None),
                    (0.304, -0.005, 0.043, 0.575, None), (0.304, -0.005, 0.06, 0.589, None)],
                   [(-0.27, 0.576, -0.001, 0.056, 14, 0.041), (0.304, 0.577, -0.005, 0.055, 14, 0.039)], True),
    "pr_fogareiro": ([(-0.07, -0.09, 0.19, 0.49, CREME)],
                     [(-0.05, 0.468, -0.07, 0.18, 6, 0.1), (0.0, 0.462, -0.01, 0.0, 12, 0.25)], True),
    "est_braseiro": ([(0.004, -0.014, 0.03, 0.262, AMARELO)], [(0.005, 0.269, -0.014, 0.033, 7, 0.028)], True),
    "cz_pilar_braseiro": ([(0.0395, 0.1555, 0.055, 0.55, None), (0.045, 0.178, 0.062, 0.56, None),
                           (-0.018, 0.201, 0.016, 0.556, None)],
                          [(0.0395, 0.549, 0.1555, 0.061, 13, 0.046)], True),
    "are_pilar_brasa": ([(0.02, 0.02, 0.145, 0.8, LARANJA)], [(0.034, 0.845, 0.002, 0.145, 18, 0.108)], True),
    "ru_lume": ([(-0.027, -0.002, 0.114, 0.795, None), (-0.027, -0.002, 0.17, 0.832, None),
                 (-0.12, -0.11, 0.016, 0.81, None)],
                [(-0.027, 0.797, -0.002, 0.13, 16, 0.094)], False),
}
# do pé do carvão (brasa) para o topo (cinza): [altura, cor]
ACESA = [(0.0, (255, 178, 70)), (0.1, (243, 126, 36)), (0.24, (190, 62, 18)), (0.38, (100, 34, 20)), (0.52, (50, 39, 37)),
         (0.8, (58, 50, 48)), (1.0, (80, 72, 68))]
APAGADA = [(0.0, (88, 40, 28)), (0.12, (66, 38, 31)), (0.3, (47, 40, 38)), (0.6, (55, 49, 47)), (1.0, (78, 72, 69))]


# ---------------------------------------------------------------- arquivo
class Glb:
    TIPO = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    LARGO = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}

    def __init__(self, caminho):
        b = open(caminho, "rb").read()
        n = struct.unpack("<I", b[12:16])[0]
        self.j = json.loads(b[20:20 + n])
        corpo = b[28 + n:]
        self.partes = [corpo[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in self.j["bufferViews"]]

    def dados(self, i):
        a = self.j["accessors"][i]
        c = self.LARGO[a["type"]]
        x = np.frombuffer(self.partes[a["bufferView"]], self.TIPO[a["componentType"]], a["count"] * c, a.get("byteOffset", 0))
        return x.reshape(-1, c) if c > 1 else x

    def troca(self, i, x):
        a = self.j["accessors"][i]
        a["count"] = len(x)
        a.pop("byteOffset", None)
        if a["type"] == "SCALAR":
            a["componentType"] = 5123 if x.max() < 65535 else 5125
        elif "min" in a:
            a["min"], a["max"] = x.min(0).tolist(), x.max(0).tolist()
        self.partes[a["bufferView"]] = x.astype(self.TIPO[a["componentType"]]).tobytes()

    def salva(self, caminho):
        corpo = bytearray()
        for v, p in zip(self.j["bufferViews"], self.partes):
            corpo += b"\0" * (-len(corpo) % 4)
            v["byteOffset"], v["byteLength"] = len(corpo), len(p)
            corpo += p
        self.j["buffers"][0]["byteLength"] = len(corpo)
        corpo += b"\0" * (-len(corpo) % 4)
        t = json.dumps(self.j, separators=(",", ":"), ensure_ascii=False).encode()
        t += b" " * (-len(t) % 4)
        with open(caminho, "wb") as f:
            f.write(b"glTF" + struct.pack("<II", 2, 28 + len(t) + len(corpo)))
            f.write(struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(corpo), 0x004E4942) + corpo)


# ---------------------------------------------------------------- o que sai
def marcar(pos, tri, uv, img, regras):
    """Faces da chama: as das regras, mais as ilhas que ficaram presas dentro dela."""
    h, w = img.shape[:2]
    cor = np.zeros((len(tri), 3))
    for peso in ([0.34, 0.33, 0.33], [0.6, 0.2, 0.2], [0.2, 0.6, 0.2], [0.2, 0.2, 0.6]):
        t = np.einsum("ijk,j->ik", uv[tri], np.array(peso)) % 1.0
        cor += img[(t[:, 1] * h).astype(int) % h, (t[:, 0] * w).astype(int) % w] / 4.0
    meio = pos[tri].mean(1)
    sai = np.zeros(len(tri), bool)
    for x, z, raio, y, qual in regras:
        perto = (np.hypot(meio[:, 0] - x, meio[:, 2] - z) < raio) & (meio[:, 1] > y)
        sai |= perto & (qual(cor) if qual else True)
        sai |= perto & presas(pos, tri, sai)
    return sai


def presas(pos, tri, sai):
    """Pedaços pequenos que só encostam em faces marcadas."""
    ponto = np.unique(np.round(pos / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].reshape(-1)[tri]
    dono = np.arange(ponto.max() + 1)
    resto = ponto[~sai]
    while True:
        menor = dono[resto].min(1)
        novo = dono.copy()
        np.minimum.at(novo, resto.reshape(-1), np.repeat(menor, 3))
        novo = novo[novo]
        if (novo == dono).all():
            break
        dono = novo
    conta = np.bincount(dono[resto[:, 0]], minlength=len(dono))
    return ~sai & (conta[dono[ponto[:, 0]]] < max(20, sai.sum() * 0.3))


# ---------------------------------------------------------------- leito de brasa
def leito(x, y, z, raio, quantos, espalha, sorte):
    """Um disco de brasa (raio 0 = sem ele) com carvões por cima: posições, normais e [volta, altura] de cada canto."""
    p, n, c = [], [], []
    sobe = 0.12 * max(raio, espalha)
    if raio > 0.0:
        lados = 18
        for i in range(lados):
            a = [2 * np.pi * (i + k) / lados for k in (1, 0)]
            p += [(x, y + sobe, z)] + [(x + np.cos(v) * raio, y, z + np.sin(v) * raio) for v in a]
            n += [(0.0, 1.0, 0.0)] * 3
            c += [((i + 0.5) / lados, 0.0), ((i + 1) / lados, 0.3), (i / lados, 0.3)]
    f = (1 + 5 ** 0.5) / 2
    ico = np.array([(-1, f, 0), (1, f, 0), (-1, -f, 0), (1, -f, 0), (0, -1, f), (0, 1, f), (0, -1, -f), (0, 1, -f),
                    (f, 0, -1), (f, 0, 1), (-f, 0, -1), (-f, 0, 1)]) / np.hypot(1, f)
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6),
             (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7),
             (9, 8, 1)]
    volta = sorte.uniform(0, 6.28)
    for i in range(quantos):
        longe = np.sqrt((i + 0.5) / quantos)
        a = volta + i * 2.39996 + sorte.uniform(-0.25, 0.25)
        tam = espalha * np.sqrt(1.25 / quantos) * sorte.uniform(0.7, 1.25)
        gira = np.linalg.qr(sorte.normal(size=(3, 3)))[0]
        gira[:, 0] *= np.sign(np.linalg.det(gira))
        v = (ico * sorte.uniform(0.72, 1.2, (12, 1))) @ gira * (1.0, 0.72, 0.8)
        s, k = np.sin(a * 3.7), np.cos(a * 3.7)
        v = v @ np.array([(k, 0, s), (0, 1, 0), (-s, 0, k)]) * tam
        chao = y + sobe * (1.0 - longe ** 2)
        v += (x + np.cos(a) * longe * espalha, chao + tam * 0.18, z + np.sin(a) * longe * espalha)
        meio = v.mean(0)
        alto = np.clip((v[:, 1] - chao) / (v[:, 1].max() - chao), 0.0, 1.0)
        alto *= sorte.uniform(0.75, 1.0)  # uns mais escuros que os outros
        lado = (np.arctan2(v[:, 2] - meio[2], v[:, 0] - meio[0]) / (2 * np.pi)) % 1.0
        for t in faces:
            q = v[list(t)]
            if q[:, 1].max() < chao - tam * 0.1:
                continue  # enterrada na brasa
            face = np.cross(q[1] - q[0], q[2] - q[0])
            face /= np.linalg.norm(face)
            u = lado[list(t)].copy()
            if np.ptp(u) > 0.5:
                u[u < 0.5] += 1.0  # não deixa a face dar a volta inteira na pintura
            p += list(q)
            n += [face * 0.45 + (w - meio) / np.linalg.norm(w - meio) * 0.55 for w in q]
            c += list(zip(np.minimum(u, 1.0), alto[list(t)]))
    n = np.array(n, np.float32)
    return np.array(p, np.float32), n / np.linalg.norm(n, axis=1, keepdims=True), np.array(c)


def ruido(lado, passo, sorte):
    """Manchas macias de 0 a 1, com `passo` manchas por lado."""
    g = Image.fromarray((sorte.random((passo, passo)) * 255).astype(np.uint8)).resize((lado, lado), Image.BICUBIC)
    return np.asarray(g) / 255.0


def pintar(lado, cores, sorte):
    """Quadrado de tinta: de baixo (pé do carvão, em brasa) para cima (cinza)."""
    alto = 1.0 - (np.arange(lado)[:, None] + 0.5) / lado + (ruido(lado, 7, sorte) - 0.5) * 0.22
    onde = [k for k, _ in cores]
    q = np.stack([np.interp(alto, onde, [c[i] for _, c in cores]) for i in range(3)], -1)
    return q * (0.86 + 0.28 * ruido(lado, 13, sorte))[:, :, None]


def canto_livre(uv, tri, tam):
    """Maior quadrado da textura que nenhuma face usa: [x, y, lado] em pontos."""
    m = Image.new("L", (tam, tam), 0)
    d = ImageDraw.Draw(m)
    for t in uv[tri] * tam:
        q = [tuple(v) for v in t]
        d.polygon(q, fill=1)
        d.line(q + [q[0]], fill=1, width=5)
    usado = np.asarray(m) > 0
    maior = np.zeros((tam + 1, tam + 1), int)
    for y in range(tam):  # maior quadrado que termina em cada ponto
        for x in np.nonzero(~usado[y])[0]:
            maior[y + 1, x + 1] = 1 + min(maior[y, x], maior[y, x + 1], maior[y + 1, x])
    y, x = np.unravel_index(maior.argmax(), maior.shape)
    lado = int(maior[y, x])
    return x - lado, y - lado, lado


def repintar(g, qual, x, y, tinta):
    """Troca um quadrado da imagem `qual` e grava com a mesma compressão, para o resto não perder nada."""
    parte = g.j["images"][qual]["bufferView"]
    de = Image.open(io.BytesIO(g.partes[parte]))
    im = de.convert("RGB")
    im.paste(Image.fromarray(np.clip(tinta, 0, 255).astype(np.uint8)), (x, y))
    s = io.BytesIO()
    im.save(s, "JPEG", qtables=de.quantization, subsampling="4:2:0", optimize=True)
    g.partes[parte] = s.getvalue()


# ---------------------------------------------------------------- um modelo
def trocar(nome, de=None, para=None):
    regras, leitos, viva = MODELOS[nome]
    g = Glb(de or PASTA + nome + ".glb")
    prim = g.j["meshes"][0]["primitives"][0]
    at = prim["attributes"]
    pos, nor, uv = (g.dados(at[k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    tri = g.dados(prim["indices"]).astype(np.int64).reshape(-1, 3)
    mat = g.j["materials"][prim["material"]]
    imagem = lambda t: g.j["textures"][t["index"]]["source"]
    base = imagem(mat["pbrMetallicRoughness"]["baseColorTexture"])
    img = np.asarray(Image.open(io.BytesIO(g.partes[g.j["images"][base]["bufferView"]])).convert("RGB")).astype(float)
    sai = marcar(pos, tri, uv, img, regras)
    antes = pos[np.unique(tri)]
    tri = tri[~sai]
    usa, novo = np.unique(tri, return_inverse=True)
    pos, nor, uv, tri = pos[usa], nor[usa], uv[usa], novo.reshape(-1, 3)
    if leitos:
        tam = img.shape[0]
        x, y, lado = canto_livre(uv, tri, tam)
        x, y, lado = x + max(0, lado - 160) // 2, y + max(0, lado - 160) // 2, min(lado, 160)
        sorte = np.random.default_rng(7)
        repintar(g, base, x, y, pintar(lado, ACESA if viva else APAGADA, sorte))
        if "normalTexture" in mat:
            repintar(g, imagem(mat["normalTexture"]), x, y, np.full((lado, lado, 3), (128, 128, 255)))
        if "metallicRoughnessTexture" in mat["pbrMetallicRoughness"]:
            repintar(g, imagem(mat["pbrMetallicRoughness"]["metallicRoughnessTexture"]), x, y, np.full((lado, lado, 3), (255, 243, 0)))
        for l in leitos:
            p, n, c = leito(*l, sorte)
            c = c * (lado - 8) + 4.0  # longe da beira do quadrado, para a tinta do vizinho não vazar de longe
            c = np.stack([(x + c[:, 0]) / tam, (y + lado - c[:, 1]) / tam], -1)
            tri = np.concatenate([tri, np.arange(len(p)).reshape(-1, 3) + len(pos)])
            pos, nor, uv = np.concatenate([pos, p]), np.concatenate([nor, n]), np.concatenate([uv, c.astype(np.float32)])
        print(f"{nome}: leito pintado em ({x}, {y}), lado {lado}")
    print(f"{nome}: saíram {sai.sum()} faces de {len(sai)}, ficou com {len(tri)}; largura {np.ptp(antes[:, 0]):.4f} -> "
          f"{np.ptp(pos[:, 0]):.4f}, altura {np.ptp(antes[:, 1]):.4f} -> {np.ptp(pos[:, 1]):.4f} "
          f"(x{np.ptp(pos[:, 1]) / np.ptp(antes[:, 1]):.4f}), fundo {np.ptp(antes[:, 2]):.4f} -> {np.ptp(pos[:, 2]):.4f}")
    g.troca(at["POSITION"], pos)
    g.troca(at["NORMAL"], nor)
    g.troca(at["TEXCOORD_0"], uv)
    g.troca(prim["indices"], tri.reshape(-1))
    g.salva(para or PASTA + nome + ".glb")


if __name__ == "__main__":
    for nome in sys.argv[1:] or MODELOS:
        trocar(nome)
