#!/usr/bin/env python3
"""Aves que levantam voo sem trocar de corpo (scripts/fauna_viva.gd, modo 7 do viva.gdshader).

  python3 tools/aves_em_fuga.py        (só precisa de numpy; lê e grava em assets/modelos/tripo/)

Flamingo, garça, coruja e pintarroxo não têm modelo voando nos kits. Aqui cada um ganha o seu a partir do próprio
corpo parado: pescoço, corpo e pernas vão para a pose de voo, e entram asas abertas (forma de uma ave voando dos
kits, pintada com as cores do próprio bicho). Sai viva_fuga.glb, sem textura: o jogo usa a do kit do corpo.

POSITION é a pose de voo. TEXCOORD_1 guarda (y, z) da pose parada, igual à do modelo do chão, para o shader
passar de uma à outra sem salto; nas asas é o ombro, com y - 4, que é como o shader sabe o que é asa.
"""
import heapq
import json
import os
import struct

import numpy as np

PASTA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "modelos", "tripo")
MARCA_ASA = 4.0
RAIZ = 0.05  # onde a asa começa no modelo de que ela veio (viva.gdshader, modo 2)


def ler(kit):
    b = open(os.path.join(PASTA, "viva_%s.glb" % kit), "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    j, dados = json.loads(b[20:20 + n]), b[28 + n:]

    def acesso(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        col = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
        tipo = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(dados, tipo, a["count"] * col, ini).reshape(-1, col)

    r = {}
    for no in j["nodes"]:
        if "mesh" in no:
            p = j["meshes"][no["mesh"]]["primitives"][0]
            at = p["attributes"]
            r[no["name"]] = (acesso(at["POSITION"]).astype(float), acesso(at["TEXCOORD_0"]).astype(float), acesso(p["indices"]).reshape(-1, 3).astype(int))
    return r


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def girar(p, piv, graus):
    """Gira cada ponto em x, em volta de (y, z); positivo leva a frente para baixo e as pernas para trás."""
    a = np.radians(graus)
    y, z = p[:, 1] - piv[0], p[:, 2] - piv[1]
    return np.c_[p[:, 0], piv[0] + y * np.cos(a) - z * np.sin(a), piv[1] + y * np.sin(a) + z * np.cos(a)]


def geodesica(p, t, ini):
    """Distância de cada ponto ao ponto `ini` andando pela malha."""
    _, inv = np.unique(p.round(4), axis=0, return_inverse=True)
    inv = inv.ravel()
    pos = np.zeros((inv.max() + 1, 3))
    pos[inv] = p
    viz = [set() for _ in pos]
    for a, b, c in inv[t]:
        viz[a] |= {b, c}
        viz[b] |= {a, c}
        viz[c] |= {a, b}
    d = np.full(len(pos), 9.0)
    d[inv[ini]] = 0
    fila = [(0.0, int(inv[ini]))]
    while fila:
        a, i = heapq.heappop(fila)
        if a > d[i]:
            continue
        for k in viz[i]:
            q = a + np.linalg.norm(pos[i] - pos[k])
            if q < d[k]:
                d[k] = q
                heapq.heappush(fila, (q, k))
    return d[inv]


def esticar(p, meio, alvo, cabeca, peso):
    """Desentorta o pescoço: a linha `meio` [(z, y)] vira uma quase reta que aponta para `alvo` graus."""
    m = np.array(meio, float)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(m, axis=0), axis=1))]
    fino = np.linspace(0, s[-1], 200)
    c = np.c_[np.interp(fino, s, m[:, 0]), np.interp(fino, s, m[:, 1])]
    janela = np.hanning(41) / np.hanning(41).sum()
    c = np.c_[[np.convolve(np.pad(c[:, i], 20, "reflect", reflect_type="odd"), janela, "valid") for i in (0, 1)]].T
    tg = np.gradient(c, axis=0)
    ang = np.unwrap(np.arctan2(tg[:, 1], tg[:, 0]))
    w = suave(0, 0.2, fino)
    novo = ang * (1 - w) + np.radians(alvo) * w
    # o fim (cabeça) fica com a inclinação que tinha
    passo = np.linalg.norm(tg, axis=1)[:, None]
    d = np.c_[np.cumsum(np.cos(novo)), np.cumsum(np.sin(novo))] * passo
    d = d - d[0] + c[0]
    q = p[:, [2, 1]]
    i = np.argmin(((q[:, None] - c[None]) ** 2).sum(2), axis=1)
    i[cabeca] = len(c) - 1
    gira = novo[i] - ang[i]
    r = q - c[i]
    v = np.c_[r[:, 0] * np.cos(gira) - r[:, 1] * np.sin(gira), r[:, 0] * np.sin(gira) + r[:, 1] * np.cos(gira)] + d[i]
    f = q + (v - q) * peso[:, None]
    return np.c_[p[:, 0], f[:, 1], f[:, 0]]


def normais(p, t):
    _, inv = np.unique(p.round(4), axis=0, return_inverse=True)
    inv = inv.ravel()
    face = np.cross(p[t[:, 1]] - p[t[:, 0]], p[t[:, 2]] - p[t[:, 0]])
    n = np.zeros((inv.max() + 1, 3))
    for k in range(3):
        np.add.at(n, inv[t[:, k]], face)
    n = n[inv]
    return n / (np.linalg.norm(n, axis=1)[:, None] + 1e-12)


def flamingo(p, t):
    d = geodesica(p, t, int(np.argmax(p[:, 1])))
    y, z = p[:, 1], p[:, 2]
    v = pernas(p, 0.42, -0.03, 88, y < 0.43)
    cabeca = ((y > 0.72) & (z > 0.25)) | ((y > 0.86) & (z > 0.17))
    linha = [(0.17, 0.5), (0.21, 0.54), (0.235, 0.6), (0.235, 0.655), (0.205, 0.7), (0.165, 0.755), (0.135, 0.81), (0.12, 0.86), (0.14, 0.91), (0.18, 0.945), (0.24, 0.95)]
    return esticar(v, linha, 6, cabeca, 1 - suave(0.6, 0.76, d))


def pernas(p, alto, z, graus, quais):
    # os dedos esticam junto com a perna
    v = np.where((quais & (p[:, 1] < 0.09))[:, None], girar(p, (0.03, z), 80 * suave(0.075, 0.045, p[:, 1])), p)
    return np.where(quais[:, None], girar(v, (alto, z), graus * suave(alto, alto - 0.07, p[:, 1])), v)


def garca(p, t):
    d = geodesica(p, t, int(np.argmax(p[:, 2])))
    y, z = p[:, 1], p[:, 2]
    v = pernas(p, 0.37, -0.07, 62, (y < 0.37) & ((z > -0.13) | (y < 0.2)))
    w = 1 - suave(0.42, 0.62, d)
    v = girar(v, (0.68, 0.1), 12 * w)
    v = girar(v, (0.83, 0.1), -36 * (1 - suave(0.32, 0.44, d)))
    return girar(v, (0.5, 0.0), 27)


def coruja(p, t):
    v = girar(p, (0.66, 0.02), -58 * suave(0.58, 0.74, p[:, 1]))
    return girar(v, (0.45, 0.0), 60)


def pintarroxo(p, t):
    y = p[:, 1]
    v = pernas(p, 0.15, 0.02, 80, (y < 0.15) & (p[:, 2] > -0.1))
    v = girar(v, (0.55, 0.1), -14 * suave(0.45, 0.65, y))
    return girar(v, (0.4, 0.0), 18)


# corpo: kit, função da pose, de quem vem a forma da asa, envergadura, ombro (y, z) na pose de voo e na parada, corda,
# de onde sai a cor das penas (caixa |x| mín., y mín., y máx., z mín., z máx.) e da ponta (ou None)
AVES = {
    "flamingo": ("aves_chao", flamingo, "gaivota_voando", 1.42, (0.64, 0.06), (0.62, 0.02), 1.25, (0.1, 0.48, 0.72, -0.2, 0.1), (0.0, 0.7, 0.8, 0.31, 0.39)),
    "garca": ("aves_chao", garca, "gaivota_voando", 1.5, (0.6, 0.08), (0.62, 0.02), 1.35, (0.1, 0.4, 0.75, -0.2, 0.1), None),
    "coruja": ("extremos", coruja, "aguia_voando", 1.7, (0.56, 0.04), (0.58, 0.0), 1.0, (0.0, 0.7, 1.0, -0.4, 0.1), None),
    "pintarroxo": ("aves_voo", pintarroxo, "azulao_voando", 1.6, (0.56, 0.06), (0.5, 0.0), 1.0, (0.24, 0.32, 0.44, -0.2, 0.0), None),
}


def asas(ave, corpo, doador, rng):
    kit, _, _, enverg, voo, parado, corda, penas, ponta = AVES[ave]
    p, uv, t = corpo
    a, _, ta = doador
    ta = ta[(np.abs(a[ta][:, :, 0]) > RAIZ).all(1) & (np.abs(a[ta][:, :, 0]).max(1) > 0.09)]
    # fora o rabo e os pés, que também passam da raiz: só o que está ligado à ponta da asa
    pontas = np.concatenate([ta[geodesica(a, ta, int(np.argmax(l * a[:, 0])))[ta].min(1) < 8] for l in (1, -1)])
    q = a[pontas].reshape(-1, 3)
    raiz = q[np.abs(q[:, 0]) < 0.12]
    q = np.c_[q[:, 0], (q[:, 1] - raiz[:, 1].mean()) * 0.8, (q[:, 2] - (raiz[:, 2].max() + raiz[:, 2].min()) / 2) * corda] * enverg
    # cada triângulo com uma cor só, tirada das penas do próprio corpo
    def cores(c):
        m = p[t].mean(1)
        ok = (np.abs(m[:, 0]) >= c[0]) & (m[:, 1] > c[1]) & (m[:, 1] < c[2]) & (m[:, 2] > c[3]) & (m[:, 2] < c[4])
        assert ok.sum() > 2, ave
        return uv[t[ok]].mean(1)
    n = len(q) // 3
    cor = cores(penas)[rng.integers(0, len(cores(penas)), n)]
    if ponta:
        m = q.reshape(-1, 3, 3).mean(1)
        u = np.abs(m[:, 0]) / (enverg / 2)
        tras = np.array([m[np.abs(u - k) < 0.12, 2].min() for k in u])
        frente = np.array([m[np.abs(u - k) < 0.12, 2].max() for k in u])
        preta = ((m[:, 2] - tras) < 0.3 * (frente - tras)) & (u > 0.3) | (u > 0.8)
        cor[preta] = cores(ponta)[rng.integers(0, len(cores(ponta)), preta.sum())]
    v = q + [0, voo[0], voo[1]]
    s = np.tile([parado[0] - MARCA_ASA, parado[1]], (len(q), 1))  # fechada: some dentro do ombro
    return v, np.repeat(cor, 3, axis=0), np.arange(len(q)).reshape(-1, 3), s, normais(q, np.arange(len(q)).reshape(-1, 3))


def montar():
    kits = {k: ler(k) for k in ("aves_chao", "aves_voo", "extremos")}
    feitas = {}
    for ave, linha in AVES.items():
        p, uv, t = corpo = kits[linha[0]][ave]
        v = linha[1](p, t)
        av, auv, at, asy, an = asas(ave, corpo, kits["aves_voo"][linha[2]], np.random.default_rng(7))
        feitas[ave] = (np.r_[v, av], np.r_[normais(v, t), an], np.r_[uv, auv], np.r_[p[:, 1:], asy], np.r_[t, at + len(p)])
        print(ave, len(t) + len(at), "tri; larg %.2f alt %.2f comp %.2f" % tuple(np.ptp(feitas[ave][0], axis=0)))
    return feitas


def gravar(feitas, saida):
    j = {"asset": {"version": "2.0", "generator": "tools/aves_em_fuga.py"}, "scene": 0, "scenes": [{"nodes": list(range(len(feitas)))}],
         "nodes": [], "meshes": [], "accessors": [], "bufferViews": []}
    dados = b""

    def por(v, tipo, alvo):
        nonlocal dados
        v = np.ascontiguousarray(v, "<u2" if tipo == "SCALAR" else "<f4")
        a = {"bufferView": len(j["bufferViews"]), "componentType": 5123 if tipo == "SCALAR" else 5126, "count": len(v), "type": tipo}
        if tipo == "VEC3":
            a["min"], a["max"] = v.min(0).tolist(), v.max(0).tolist()
        j["bufferViews"].append({"buffer": 0, "byteOffset": len(dados), "byteLength": v.nbytes, "target": alvo})
        j["accessors"].append(a)
        dados += v.tobytes() + b"\0" * (-v.nbytes % 4)
        return len(j["accessors"]) - 1

    for i, (ave, (p, n, uv, s, t)) in enumerate(feitas.items()):
        nome = ave + "_voando"
        at = {"POSITION": por(p, "VEC3", 34962), "NORMAL": por(n, "VEC3", 34962), "TEXCOORD_0": por(uv, "VEC2", 34962), "TEXCOORD_1": por(s, "VEC2", 34962)}
        j["meshes"].append({"name": nome, "primitives": [{"attributes": at, "indices": por(t.ravel(), "SCALAR", 34963)}]})
        j["nodes"].append({"mesh": i, "name": nome})
    j["buffers"] = [{"byteLength": len(dados)}]
    txt = json.dumps(j, separators=(",", ":")).encode()
    txt += b" " * (-len(txt) % 4)
    with open(saida, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(txt) + len(dados)) + struct.pack("<I4s", len(txt), b"JSON") + txt + struct.pack("<I4s", len(dados), b"BIN\0") + dados)


if __name__ == "__main__":
    gravar(montar(), os.path.join(PASTA, "viva_fuga.glb"))
