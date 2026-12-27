#!/usr/bin/env python3
"""Monta o escudo e as duas espadas do Baluarte com peças dos modelos do Tripo que o jogo já tem.

  python3 tools/montar_espada_escudo.py [pasta de saída]     # padrão: assets/modelos/tripo

- arm_escudo_vigia: a metade da frente do sino de arm_escudo_sino, achatada, com tábuas e correias atrás;
- arm_espada_vigia: arm_lamina_sino com a lâmina mais estreita e de ponta, repintada de ferro;
- arm_espada_sal: o punho de arm_lamina_sino com o cristal de arm_lanca_sal como lâmina.

Formato dos outros modelos: maior medida = 1, base em y = 0, centrado, uma textura JPEG embutida.
Só usa numpy e Pillow.
"""
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "modelos", "tripo")
SAIDA = sys.argv[1] if len(sys.argv) > 1 else RAIZ


def ler(nome):
    b = open(os.path.join(RAIZ, nome + ".glb"), "rb").read()
    tam = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + tam])
    dados = b[28 + tam:]

    def vista(i):
        v = j["bufferViews"][i]
        o = v.get("byteOffset", 0)
        return dados[o:o + v["byteLength"]]

    def acc(i, tipo, n):
        a = j["accessors"][i]
        total = a["count"] * (1 if a["type"] == "SCALAR" else n)
        return np.frombuffer(vista(a["bufferView"]), tipo, total, a.get("byteOffset") or 0).reshape(-1, n)

    p = j["meshes"][0]["primitives"][0]
    at = p["attributes"]
    cor = {5125: np.uint32, 5123: np.uint16}[j["accessors"][p["indices"]]["componentType"]]
    return {"p": acc(at["POSITION"], np.float32, 3).astype(float), "n": acc(at["NORMAL"], np.float32, 3).astype(float),
            "u": acc(at["TEXCOORD_0"], np.float32, 2).astype(float), "f": acc(p["indices"], cor, 3).astype(int),
            "img": Image.open(io.BytesIO(vista(j["images"][0]["bufferView"]))).convert("RGB")}


def cortar(m, eixo, valor, acima=True):
    """Fica só com o lado `acima` (ou abaixo) do plano eixo = valor, cortando os triângulos que o cruzam."""
    s = 1.0 if acima else -1.0
    v = np.hstack([m["p"], m["n"], m["u"]])
    d = (v[:, eixo] - valor) * s
    saida = []
    for t in m["f"]:
        dt = d[t]
        if (dt >= 0).all():
            saida.append(v[t])
        elif (dt >= 0).any():
            pol = []
            for i in range(3):
                a, b = t[i], t[(i + 1) % 3]
                if d[a] >= 0:
                    pol.append(v[a])
                if (d[a] >= 0) != (d[b] >= 0):
                    k = d[a] / (d[a] - d[b])
                    pol.append(v[a] + (v[b] - v[a]) * k)
            for i in range(1, len(pol) - 1):
                saida.append(np.array([pol[0], pol[i], pol[i + 1]]))
    q = np.array(saida).reshape(-1, 8)
    return {"p": q[:, :3].copy(), "n": q[:, 3:6].copy(), "u": q[:, 6:].copy(), "f": np.arange(len(q)).reshape(-1, 3), "img": m["img"]}


def girar_y(m, graus):
    a = np.radians(graus)
    r = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    m["p"] = m["p"] @ r.T
    m["n"] = m["n"] @ r.T


def normais(m, escala):
    """Normais depois de esticar a peça por `escala`."""
    n = m["n"] / escala
    m["n"] = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)


def mascara(m, quais, folga=3):
    """Onde, na textura, ficam os triângulos `quais`."""
    w, h = m["img"].size
    im = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(im)
    for t in m["f"][quais]:
        d.polygon([(float(x) * w, float(y) * h) for x, y in m["u"][t] % 1.0], fill=255)
    return np.asarray(im.filter(ImageFilter.MaxFilter(folga * 2 + 1)), float) / 255.0


def pintar(m, mask, rampa, fogo=None):
    """Repinta a área pela luz que a pintura já tem. rampa: [(luz, cor)]; `fogo`: cor da rachadura acesa."""
    a = np.asarray(m["img"], float)
    luz = a @ [0.3, 0.59, 0.11] / 255.0
    na_area = luz[mask > 0.5]
    lo, hi = np.percentile(na_area, 2), np.percentile(na_area, 98)
    x = np.clip((luz - lo) / (hi - lo), 0, 1)
    pontos = [q for q, _ in rampa]
    novo = np.stack([np.interp(x, pontos, [c[i] for _, c in rampa]) for i in range(3)], -1)
    # a rachadura em brasa da lâmina original: vermelho forte
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    brasa = np.clip((r - b - 95) / 50.0, 0, 1) * np.clip((r - g - 48) / 30.0, 0, 1)
    if fogo is not None:
        novo = novo * (1 - brasa[..., None]) + np.array(fogo, float) * (0.55 + 0.45 * x[..., None]) * brasa[..., None]
    mk = mask[..., None]
    m["img"] = Image.fromarray(np.clip(a * (1 - mk) + novo * mk, 0, 255).astype(np.uint8))


def caixa(x0, x1, y0, y1, z0, z1, uv):
    """Caixa com a mesma cor (ponto uv da textura) em todas as faces."""
    v, n, f = [], [], []
    for eixo in range(3):
        for lado in (0, 1):
            o = [(eixo + 1) % 3, (eixo + 2) % 3]
            lim = [(x0, x1), (y0, y1), (z0, z1)]
            base = len(v)
            for a, b in ((0, 0), (1, 0), (1, 1), (0, 1)):
                p = [0.0, 0.0, 0.0]
                p[eixo] = lim[eixo][lado]
                p[o[0]] = lim[o[0]][a]
                p[o[1]] = lim[o[1]][b]
                v.append(p)
                q = [0.0, 0.0, 0.0]
                q[eixo] = 1.0 if lado else -1.0
                n.append(q)
            f += [[base, base + 1, base + 2], [base, base + 2, base + 3]] if lado else [[base, base + 2, base + 1], [base, base + 3, base + 2]]
    return {"p": np.array(v), "n": np.array(n), "u": np.tile(uv, (len(v), 1)).astype(float), "f": np.array(f)}


def juntar(pecas, imagens, lado=1024):
    """Uma malha só e uma textura só: as imagens ficam lado a lado (cada peça diz a sua em "i")."""
    k = len(imagens)
    atlas = Image.new("RGB", (lado * k, lado))
    for i, im in enumerate(imagens):
        atlas.paste(im.resize((lado, lado), Image.LANCZOS), (lado * i, 0))
    p, n, u, f, base = [], [], [], [], 0
    for m in pecas:
        uv = m["u"] % 1.0
        p.append(m["p"])
        n.append(m["n"])
        u.append(np.stack([(np.clip(uv[:, 0], 0.001, 0.999) + m.get("i", 0)) / k, uv[:, 1]], 1))
        f.append(m["f"] + base)
        base += len(m["p"])
    return np.vstack(p), np.vstack(n), np.vstack(u), np.vstack(f), atlas


def gravar(nome, p, n, u, f, img):
    lo, hi = p.min(0), p.max(0)
    p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / float((hi - lo).max())
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    c, ix = np.unique(np.hstack([np.round(p, 5), np.round(n, 3), np.round(u, 5)]), axis=0, return_inverse=True)
    ix = ix.ravel()[f.ravel()]
    p, n, u = c[:, :3], c[:, 3:6], c[:, 6:]
    jpg = io.BytesIO()
    img.save(jpg, "JPEG", quality=88)
    partes = [p.astype("<f4").tobytes(), n.astype("<f4").tobytes(), u.astype("<f4").tobytes(), ix.astype("<u4").tobytes(), jpg.getvalue()]
    vistas, dados = [], b""
    for i, b in enumerate(partes):
        vistas.append({"buffer": 0, "byteOffset": len(dados), "byteLength": len(b)})
        if i < 4:
            vistas[-1]["target"] = 34963 if i == 3 else 34962
        dados += b + b"\0" * (-len(b) % 4)
    j = {"asset": {"version": "2.0", "generator": "montar_espada_escudo.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
         "nodes": [{"mesh": 0, "name": nome}],
         "meshes": [{"name": nome, "primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
         "accessors": [
             {"bufferView": 0, "componentType": 5126, "count": len(p), "type": "VEC3", "min": p.min(0).tolist(), "max": p.max(0).tolist()},
             {"bufferView": 1, "componentType": 5126, "count": len(p), "type": "VEC3"},
             {"bufferView": 2, "componentType": 5126, "count": len(p), "type": "VEC2"},
             {"bufferView": 3, "componentType": 5125, "count": int(ix.size), "type": "SCALAR"}],
         "materials": [{"name": nome, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0, "roughnessFactor": 0.95}}],
         "textures": [{"source": 0}], "images": [{"name": "cor", "mimeType": "image/jpeg", "bufferView": 4}],
         "bufferViews": vistas, "buffers": [{"byteLength": len(dados)}]}
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    with open(os.path.join(SAIDA, nome + ".glb"), "wb") as arq:
        arq.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(dados)))
        arq.write(struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(dados), b"BIN\0") + dados)
    print(nome, len(ix) // 3, "triângulos", "tam", np.round(p.max(0) - p.min(0), 3), len(dados) // 1024, "KB")


def tabuas(lado=512):
    """Costas do escudo: três tábuas escuras com pinceladas, e uma faixa de couro embaixo (v > 0.88)."""
    rng = np.random.default_rng(7)
    y, x = np.mgrid[0:lado, 0:lado] / float(lado)
    veio = sum(np.sin(y * k * 3.0 + np.sin(x * (9 + k) + k) * 1.7 + x * 40) / (2 + k) for k in range(1, 7))
    base = np.array([104, 70, 46]) * (1.0 + 0.13 * veio[..., None])
    prancha = np.floor(x * 5.0)
    base *= (1.0 + 0.1 * np.sin(prancha * 2.4 + 1.0))[..., None]
    junta = np.abs(x * 5.0 - np.round(x * 5.0))
    base *= np.where(junta < 0.035, 0.45, np.where(junta < 0.09, 1.12, 1.0))[..., None]
    base += rng.normal(0, 3.0, base.shape)
    couro = y > 0.88
    base[couro] = np.array([128, 66, 40]) * (0.9 + 0.2 * np.sin(x[couro] * 60)[:, None] * 0.3)
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    return im.filter(ImageFilter.GaussianBlur(0.8))


def escudo():
    m = ler("arm_escudo_sino")
    girar_y(m, -13.0)  # um painel de ferro bem de frente
    corte = 0.06
    m = cortar(m, 2, corte)
    fundo = 0.52
    m["p"][:, 2] = (m["p"][:, 2] - corte) * fundo
    normais(m, np.array([1.0, 1.0, fundo]))
    # costas: do lado esquerdo ao direito da silhueta, altura por altura
    perto = m["p"][m["p"][:, 2] < 0.03]
    ys = np.linspace(perto[:, 1].min(), perto[:, 1].max(), 48)
    lados = []
    for y in ys:
        q = perto[np.abs(perto[:, 1] - y) < 0.022]
        lados.append([q[:, 0].min(), q[:, 0].max()])
    lados = np.array(lados)
    # sem os degraus da amostragem: mediana e média de vizinhos, um tico para dentro da borda
    viz = np.clip(np.arange(48)[:, None] + np.arange(-2, 3), 0, 47)
    lados = np.median(lados[viz], axis=1)
    lados = lados[viz].mean(1) * 0.985
    xe, xd = lados[:, 0], lados[:, 1]
    v, uv, f = [], [], []
    for i, y in enumerate(ys):
        v += [[xe[i], y, 0.0], [xd[i], y, 0.0]]
        uv += [[0.5 + xe[i], 0.86 * (1 - y)], [0.5 + xd[i], 0.86 * (1 - y)]]
        if i:
            a = i * 2
            f += [[a - 2, a, a - 1], [a - 1, a, a + 1]]
    costas = {"p": np.array(v), "n": np.tile([0.0, 0.0, -1.0], (len(v), 1)), "u": np.array(uv), "f": np.array(f), "i": 1}
    # correias do antebraço e a pega
    correias = [caixa(-0.17, 0.17, y, y + 0.055, -0.02, 0.0, (0.3, 0.94)) for y in (0.36, 0.62)]
    correias += [caixa(sx - 0.03, sx + 0.03, y, y + 0.055, -0.03, 0.0, (0.7, 0.94)) for y in (0.36, 0.62) for sx in (-0.17, 0.17)]
    for c in correias:
        c["i"] = 1
    gravar("arm_escudo_vigia", *juntar([m, costas] + correias, [m["img"], tabuas()]))


def espada_vigia():
    m = ler("arm_lamina_sino")
    y = m["p"][:, 1]
    lamina = y[m["f"]].mean(1) > 0.405
    pintar(m, mascara(m, lamina, 1), [(0.0, (38, 40, 50)), (0.35, (98, 104, 118)), (0.7, (158, 166, 178)), (1.0, (232, 236, 240))], fogo=(52, 50, 58))
    # lâmina mais estreita, com ponta
    k = np.interp(y, [0.40, 0.47, 0.80, 0.93, 1.0], [1.0, 0.74, 0.66, 0.42, 0.06])
    g = np.interp(y, [0.40, 0.47, 0.86, 1.0], [1.0, 0.8, 0.7, 0.35])
    m["p"][:, 0] *= k
    m["p"][:, 2] *= g
    # a ponta sobe um pouco no meio: as duas quinas da lâmina larga viram uma só
    x = np.abs(m["p"][:, 0])
    m["p"][:, 1] += np.where(y > 0.86, (1.0 - np.clip(x / 0.08, 0, 1)) * (y - 0.86) * 0.35, 0.0)
    gravar("arm_espada_vigia", *juntar([m], [m["img"]]))


def espada_sal():
    cabo = ler("arm_lamina_sino")
    cabo = cortar(cabo, 1, 0.405, False)
    # copo e guarda mais claros e frios que os da lendária; o cabo em musgo
    a = np.asarray(cabo["img"], float)
    cinza = a @ [0.3, 0.59, 0.11]
    cabo["img"] = Image.fromarray(np.clip(a * 0.72 + cinza[..., None] * 0.28 * [1.02, 1.03, 1.06] + 4, 0, 255).astype(np.uint8))
    sal = ler("arm_lanca_sal")
    sal = cortar(sal, 1, 0.70)
    y0, y1 = 0.355, 1.06
    e = np.array([1.42, (y1 - y0) / (sal["p"][:, 1].max() - 0.70), 1.15])
    sal["p"] = (sal["p"] - [0, 0.70, 0]) * e + [0, y0, 0]
    normais(sal, e)
    # cintura logo acima da guarda: o cristal abre a partir do copo
    k = np.interp(sal["p"][:, 1], [y0, y0 + 0.07, y0 + 0.2], [0.55, 0.92, 1.0])
    sal["p"][:, 0] *= k
    sal["i"] = 1
    gravar("arm_espada_sal", *juntar([cabo, sal], [cabo["img"], sal["img"]]))


if __name__ == "__main__":
    escudo()
    espada_vigia()
    espada_sal()
