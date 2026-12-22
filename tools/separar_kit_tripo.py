#!/usr/bin/env python3
"""Separa um kit gerado no Tripo (exportado em OBJ, várias peças na mesma malha) em um GLB por peça, no
formato dos outros modelos do jogo: maior medida = 1, base em y = 0, centrado, textura JPEG embutida.

  python3 tools/separar_kit_tripo.py cabelos <pasta do OBJ>   # cabelo_05b (Topete)
  python3 tools/separar_kit_tripo.py plantas <pasta do OBJ>   # nat_margaridas, nat_campainhas...

Cabelos: o kit vem com cabeças de manequim coladas no cabelo. A cabeça careca do mesmo kit é encaixada no
rosto de cada uma (ICP) e o que coincide com ela sai. No fim mostra os valores de "kit" e "olho" para
visual_jogador.CABELOS. Só usa numpy e Pillow.
"""
import glob
import io
import json
import os
import struct
import sys

import numpy as np
from PIL import Image

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "modelos", "tripo")
# posição da peça no kit (centro em y e z) -> nome
PLANTAS = {(0.57, 0.38): "nat_margaridas", (0.57, 0.01): "nat_campainhas", (0.57, -0.36): "nat_botoes_ouro",
           (0.14, 0.37): "nat_capim", (0.15, 0.0): "nat_capim_palha", (0.15, -0.36): "nat_samambaia"}
# nome: (centro z da peça, centro y, graus para o rosto ficar em +X, altura mínima do rosto na peça)
CABELOS = {"cabelo_05b": (-0.13, 0.6, False)}  # os compridos: tools/separar_cabelos_tripo.py
CARECA = (-0.376, 0.59)
OLHO_CARECA = 0.5  # altura dos olhos na cabeça careca (fração)
TOM_CABELO = 125.0
FOLGA = 0.007      # distância do manequim (unidades do kit) que conta como manequim


def ler_obj(arq):
    v, vt, vn, f = [], [], [], []
    for l in open(arq):
        p = l.split()
        if not p:
            continue
        if p[0] == "v":
            v.append(p[1:4])
        elif p[0] == "vt":
            vt.append(p[1:3])
        elif p[0] == "vn":
            vn.append(p[1:4])
        elif p[0] == "f":
            q = [tuple(int(k) for k in x.split("/")) for x in p[1:]]
            f += [(q[0], q[i], q[i + 1]) for i in range(1, len(q) - 1)]
    return [np.array(x, np.float32) for x in (v, vt, vn)] + [np.array(f) - 1]


def ilhas(v, f):
    """Número da parte ligada de cada triângulo."""
    inv = np.unique(np.round(v, 4), axis=0, return_inverse=True)[1].ravel()
    t = inv[f[:, :, 0]]
    lab = np.arange(inv.max() + 1)
    while True:
        novo = lab.copy()
        np.minimum.at(novo, t.ravel(), np.repeat(lab[t].min(1), 3))
        novo = novo[novo]
        if (novo == lab).all():
            return lab[t[:, 0]]
        lab = novo


def perto(a, b):
    d = np.empty(len(a))
    ix = np.empty(len(a), int)
    for i in range(0, len(a), 1000):
        q = ((a[i:i + 1000, None] - b[None]) ** 2).sum(-1)
        ix[i:i + 1000] = q.argmin(1)
        d[i:i + 1000] = np.sqrt(q.min(1))
    return d, ix


def encaixar(careca, p):
    """Escala e deslocamento que levam o rosto da careca (frente em +X) para o rosto de `p`."""
    rosto = careca[(careca[:, 0] > careca[:, 0].max() - 0.09) & (careca[:, 1] < careca[:, 1].min() + 0.2)][::7]
    alvo = p[p[:, 1] > p[:, 1].max() - 0.45]
    melhor = (9.0, 1.0, np.zeros(3))
    for dx in np.linspace(-0.03, 0.03, 4):
        for y in np.linspace(alvo[:, 1].min(), alvo[:, 1].max(), 14):
            s = 1.0
            t = np.array([alvo[:, 0].max() - rosto[:, 0].max() + dx, y - rosto[:, 1].mean(), np.median(p[:, 2]) - rosto[:, 2].mean()])
            for _ in range(12):
                d, ix = perto(rosto * s + t, alvo)
                w = d < np.quantile(d, 0.75)
                a, b = rosto[w], alvo[ix[w]]
                am, bm = a.mean(0), b.mean(0)
                s = np.clip(((a - am) * (b - bm)).sum() / ((a - am) ** 2).sum(), 0.8, 1.15)
                t = bm - s * am
            e = np.sort(d)[:int(len(d) * 0.75)].mean()
            if e < melhor[0]:
                melhor = (e, s, t)
    return melhor


def gravar(nome, v, vt, vn, f, img, folha=False):
    """GLB da peça. Devolve (maior medida, base y, altura) no tamanho do kit."""
    c, ix = np.unique(f.reshape(-1, 3), axis=0, return_inverse=True)
    p, u, n = v[c[:, 0]].copy(), vt[c[:, 1]].copy(), vn[c[:, 2]].copy()
    u[:, 1] = 1.0 - u[:, 1]
    lo, hi = p.min(0), p.max(0)
    m = float((hi - lo).max())
    p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / m
    if folha:
        # folha fina pega a luz como o chão (normal quase toda para cima); com a normal da malha, de cima, o
        # tufo lia como um borrão escuro
        n = n * 0.4 + [0, 1, 0]
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
    jpg = io.BytesIO()
    img.save(jpg, "JPEG", quality=88)
    partes = [p.astype("<f4").tobytes(), n.astype("<f4").tobytes(), u.astype("<f4").tobytes(), ix.astype("<u4").tobytes(), jpg.getvalue()]
    vistas, dados = [], b""
    for i, b in enumerate(partes):
        vistas.append({"buffer": 0, "byteOffset": len(dados), "byteLength": len(b)})
        if i < 4:
            vistas[-1]["target"] = 34963 if i == 3 else 34962
        dados += b + b"\0" * (-len(b) % 4)
    j = {"asset": {"version": "2.0", "generator": "separar_kit_tripo.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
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
    return m, float(lo[1]), float(hi[1] - lo[1])


def main():
    tipo, pasta = sys.argv[1:3]
    v, vt, vn, f = ler_obj(glob.glob(os.path.join(pasta, "*.obj"))[0])
    img = Image.open(glob.glob(os.path.join(pasta, "*basecolor*"))[0]).convert("RGB").resize((1024, 1024), Image.LANCZOS)
    lab = ilhas(v, f)
    centro = {}
    for k in np.unique(lab):
        p = v[f[lab == k][:, :, 0].ravel()]
        centro[k] = (p.min(0) + p.max(0)) / 2
    if tipo == "plantas":
        dono = {k: min(PLANTAS, key=lambda q: (q[0] - c[1]) ** 2 + (q[1] - c[2]) ** 2) for k, c in centro.items()}
        # o verde do gerador é escuro para o campo do jogo: clareia os tons médios
        img = Image.fromarray((255 * (np.asarray(img) / 255.0) ** 0.68).astype(np.uint8))
        for q, nome in PLANTAS.items():
            s = np.isin(lab, [k for k in dono if dono[k] == q])
            print(nome, int(s.sum()), "triângulos", gravar(nome, v, vt, vn, f[s], img, True))
        return
    achar = lambda z, y: f[lab == min(centro, key=lambda k: (centro[k][2] - z) ** 2 + (centro[k][1] - y) ** 2)]
    careca = v[np.unique(achar(*CARECA)[:, :, 0])]
    olho = careca[:, 1].min() + np.ptp(careca[:, 1]) * OLHO_CARECA
    for nome, (z, y, virar) in CABELOS.items():
        fp = achar(z, y)
        w, nw = v.copy(), vn.copy()
        if virar:
            w *= [-1, 1, -1]
            nw *= [-1, 1, -1]
        p = w[np.unique(fp[:, :, 0])]
        erro, s, t = encaixar(careca, p)
        d = np.full(len(w), 9.0)
        usados = np.unique(fp[:, :, 0])
        d[usados] = perto(w[usados], careca * s + t)[0]
        # no rosto a folga é maior: olhos e sobrancelhas de cada manequim são um pouco diferentes
        c = (w - t) / s
        rosto = (c[:, 0] > (careca[:, 0].min() + careca[:, 0].max()) / 2 + 0.03) & (c[:, 1] < olho + 0.045)
        meio = (careca.min(0) + careca.max(0)) / 2
        # acima da linha do cabelo (alta na testa, baixa na nuca) nada sai: o que encosta no manequim ali é o
        # vão entre as mechas, e tirar abria furos
        raio = np.maximum(np.hypot(c[:, 0] - meio[0], c[:, 2] - meio[2]), 1e-6)
        frente = (c[:, 0] - meio[0]) / raio
        desce = np.where(frente > 0, 0.4 - 0.15 * frente, 0.4 - 0.25 * frente)
        couro = c[:, 1] > careca[:, 1].max() - np.ptp(careca[:, 1]) * desce
        sai = (d < np.where(rosto, 0.022, FOLGA)) & ~couro
        fica = fp[~sai[fp[:, :, 0]].all(1)]
        q = c[fica[:, :, 0]].mean(1)
        # pescoço do manequim; na trança (toda puxada para trás) também o que sobrou de rosto, orelha e queixo
        fora = (q[:, 1] < olho - 0.075) & (np.hypot(q[:, 0] - meio[0] + 0.015, q[:, 2] - meio[2]) < 0.062)
        if virar:
            fora |= (q[:, 0] > meio[0] - 0.03) & (q[:, 1] < olho + 0.03)
        fora |= q[:, 1] < olho - 0.02  # cabelo curto: atrás da orelha e no pescoço só há sobra
        fica = fica[~fora]
        # sobras do manequim (ilhas soltas) saem também
        li = ilhas(w, fica)
        alto = np.array([c[fica[li == q][:, :, 0], 1].max() for q in np.unique(li)])
        fica = fica[np.isin(li, np.unique(li)[alto > olho + 0.03])]
        # cinza como os outros cabelos: a cor vem do jogo
        cinza = np.asarray(img, np.float32).mean(2, keepdims=True)
        cinza = Image.fromarray(np.clip(cinza * TOM_CABELO / cinza.mean() * [1.03, 1.0, 0.95], 0, 255).astype(np.uint8))
        m, base, alt = gravar(nome, w, vt, nw, fica, cinza)
        meio = fica[:, :, 0].ravel()
        cx = (w[meio].min(0) + w[meio].max(0)) / 2
        cab = (careca.min(0) + careca.max(0)) / 2 * s + t
        print(f"{nome}: {len(fp)} -> {len(fica)} triângulos, erro {erro:.4f}; \"olho\": {((olho * s + t[1]) - base) / alt:.3f}, "
              f"\"kit\": {m / s:.3f}, cabeça {(cab[0] - cx[0]) / s:+.3f} à frente do meio da peça")


if __name__ == "__main__":
    main()
