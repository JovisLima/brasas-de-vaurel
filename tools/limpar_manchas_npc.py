#!/usr/bin/env python3
"""Tira as manchas da textura das costas da Bia (cabelo e pontos escuros no vestido) e da mochila e das mangas
do Tobias (restos de azul e rosa). O modelo original não muda: sai uma textura nova ao lado dele,
assets/modelos/tripo/peles/limpas/npc_<npc>.jpg, que Tripo.personagem usa quando existe.

Cada texel ganha a posição dele no corpo; os que caem numa região e têm cor de mancha recebem a média das
cores boas mais próximas em 3D (por isso não aparece emenda de UV). Só numpy e Pillow.
  python3 tools/limpar_manchas_npc.py [bia] [tobias]
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageFilter

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "modelos", "tripo")


def ler_glb(arq):
    b = open(arq, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, dados = json.loads(b[20:20 + n]), b[28 + n:]

    def acc(i):
        a = j["accessors"][i]
        bv = j["bufferViews"][a["bufferView"]]
        c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        dt = np.dtype({5126: "<f4", 5125: "<u4", 5123: "<u2"}[a["componentType"]])
        ini = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        passo = bv.get("byteStride", dt.itemsize * c)
        cru = np.frombuffer(dados, np.uint8, passo * (a["count"] - 1) + dt.itemsize * c, ini)
        return np.lib.stride_tricks.as_strided(cru, (a["count"], dt.itemsize * c), (passo, 1)).copy().view(dt).reshape(a["count"], c)

    p = j["meshes"][0]["primitives"][0]
    mat = j["materials"][p["material"]]["pbrMetallicRoughness"]
    bv = j["bufferViews"][j["images"][j["textures"][mat["baseColorTexture"]["index"]]["source"]]["bufferView"]]
    ini = bv.get("byteOffset", 0)
    img = Image.open(io.BytesIO(dados[ini:ini + bv["byteLength"]])).convert("RGB")
    at = p["attributes"]
    return acc(at["POSITION"]), acc(at["NORMAL"]), acc(at["TEXCOORD_0"]), acc(p["indices"]).reshape(-1, 3).astype(int), img


def mapa_3d(pos, nor, uv, tri, w, h):
    """Posição e normal no corpo de cada texel (nan fora dos triângulos)."""
    mp = np.full((h, w, 3), np.nan, np.float32)
    mn = np.zeros((h, w, 3), np.float32)
    px = uv * [w, h] - 0.5
    for t in tri:
        a, b, c = px[t]
        x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1, 0)
        x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 2, [w, h])
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9 or x1 <= x0 or y1 <= y0:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
        u = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / det
        v = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / det
        d = (u >= -0.01) & (v >= -0.01) & (u + v <= 1.01)
        k = np.stack([1 - u - v, u, v], -1)[d]
        mp[gy[d], gx[d]] = k @ pos[t]
        mn[gy[d], gx[d]] = k @ nor[t]
    # sangria: quatro texels além da borda de cada ilha herdam a posição do vizinho
    for _ in range(4):
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            vp, vn = np.roll(mp, (dy, dx), (0, 1)), np.roll(mn, (dy, dx), (0, 1))
            falta = np.isnan(mp[..., 0]) & ~np.isnan(vp[..., 0])
            mp[falta], mn[falta] = vp[falta], vn[falta]
    return mp, mn


def regioes(npc, p, n, c):
    """Máscaras (região, mancha, bom) para cada conserto. `c` é a cor 0–1."""
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    r, g, b = c[..., 0], c[..., 1], c[..., 2]
    claro = c.max(-1)
    sat = (claro - c.min(-1)) / np.maximum(claro, 0.01)
    if npc == "bia":
        costas = (np.abs(x) < 0.2) & (y > 1.03) & (y < 1.37) & (n[..., 2] < 0.15)
        pano = (sat < 0.17) & (claro > 0.66)
        saia = (y > 0.27) & (y < 1.02) & (np.hypot(x / 0.31, z / 0.24) < 1.0) & (n[..., 2] < 0.45)
        escuro = (sat < 0.3) & (claro < 0.6)
        return [(costas, costas & ~pano, costas & pano), (saia, saia & escuro, saia & pano)]
    pano = (sat < 0.25) & (claro > 0.62)
    frio = b > r * 1.02
    rosa = (r > g * 1.35) & (b > g * 1.02)
    mochila = (z < -0.13) & (y > 0.98) & (y < 1.62)
    manga = (np.abs(x) > 0.23) & (np.abs(x) < 0.47) & (y > 0.98) & (y < 1.5) & (z > -0.13)
    lona = (r > b * 1.25) & ~rosa
    return [(mochila, mochila & (frio | rosa), mochila & lona), (manga, manga & ~pano, manga & pano)]


def main():
    for npc in sys.argv[1:] or ["bia", "tobias"]:
        pos, nor, uv, tri, img = ler_glb(os.path.join(PASTA, f"npc_{npc}.glb"))
        cor = np.asarray(img).astype(np.float32) / 255.0
        h, w = cor.shape[:2]
        p, n = mapa_3d(pos, nor, uv % 1.0, tri, w, h)
        suave = np.asarray(img.filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255.0
        nova = cor.copy()
        rng = np.random.default_rng(3)
        for regiao, ruim, bom in regioes(npc, p, n, suave):
            # a beirada borrada da mancha entra junto
            cheia = np.asarray(Image.fromarray((ruim * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(11))) > 0
            alvo = cheia & regiao
            bons = np.argwhere(bom & ~cheia)
            bons = bons[rng.permutation(len(bons))[:2500]]
            pb, cb = p[bons[:, 0], bons[:, 1]], suave[bons[:, 0], bons[:, 1]]
            onde = np.argwhere(alvo)
            print(npc, "manchas:", len(onde), "texels")
            for i in range(0, len(onde), 2000):
                o = onde[i:i + 2000]
                d = ((p[o[:, 0], o[:, 1]][:, None] - pb[None]) ** 2).sum(-1)
                ix = np.argpartition(d, 16, 1)[:, :16]
                k = 1.0 / (np.take_along_axis(d, ix, 1) + 1e-4)
                nova[o[:, 0], o[:, 1]] = (cb[ix] * k[..., None]).sum(1) / k.sum(1)[:, None]
            # grão leve, para o conserto não ficar liso demais ao lado do pano pintado
            nova[alvo] *= 1.0 + rng.normal(0, 0.012, (int(alvo.sum()), 1))
        Image.fromarray((nova.clip(0, 1) * 255).astype(np.uint8)).save(os.path.join(PASTA, "peles", "limpas", f"npc_{npc}.jpg"), quality=90)


main()
