#!/usr/bin/env python3
"""Tira o detalhe fino demais (poro, ruga, sujeira) da pintura e do relevo de um .glb, sem mexer em corpo, ossos nem clipes.

É o meio-termo que o usuário pediu em 29/12/2026: nem realista, nem cartoon. As ilhas de UV desses modelos têm poucos
pixels, então borrar a imagem mistura pedaços que não são vizinhos no corpo. Aqui cada pixel vai para o lugar dele em 3D e
a conta é feita entre vizinhos da superfície:
  1. pintura: média dos vizinhos de cor parecida (mancha de pincel, com a borda entre cores inteira);
  2. relevo: média da direção dos vizinhos, para a forma grande ficar e a rugosidade sair;
  3. pintura à mão: quina um pouco mais clara, vão mais escuro, cor mais viva. O que acende (brasa, olho) fica como está.

Uso (Python com numpy, scipy e pillow):
  python3 tools/suavizar_detalhe.py <entrada.glb> <saida.glb> [raio=0.008] [cor=0.8] [relevo=0.55] [viva=1.3] [clara=1.06] [quina=1.0] [cara=0.4] [risco=0.3] [solta=0]
`raio` é a fração do tamanho do modelo; `cor` e `relevo` vão de 0 (como era) a 1 (tudo liso). Sempre a partir do
arquivo do Git de antes do ajuste: rodar duas vezes alisa duas vezes. `solta=1`: as malhas do arquivo são peças soltas, todas
no mesmo lugar (os kits de armadura): uma não é vizinha da outra, e o tamanho que vale é o da maior.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image
from scipy.spatial import cKDTree

TIPOS = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}
NC = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


# Ossos do rosto: ali o alisado é mais fraco (`cara`), senão o olho some.
CARA = ("head", "cabeca", "jaw", "mandibula", "focinho", "queixo")


def ler(caminho):
    d = open(caminho, "rb").read()
    n = struct.unpack("<I", d[12:16])[0]
    return json.loads(d[20:20 + n]), bytearray(d[28 + n:])


def gravar(caminho, g, b):
    j = json.dumps(g, separators=(",", ":")).encode()
    j += b" " * (-len(j) % 4)
    b = bytes(b) + b"\0" * (-len(b) % 4)
    g_total = 12 + 8 + len(j) + 8 + len(b)
    with open(caminho, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, g_total) + struct.pack("<II", len(j), 0x4E4F534A) + j)
        f.write(struct.pack("<II", len(b), 0x004E4942) + b)


def dado(g, b, i):
    a = g["accessors"][i]
    v = g["bufferViews"][a["bufferView"]]
    t = np.dtype(TIPOS[a["componentType"]])
    n = NC[a["type"]]
    ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = v.get("byteStride", t.itemsize * n)
    r = np.lib.stride_tricks.as_strided(np.frombuffer(b, t, offset=ini, count=1), (a["count"], n), (passo, t.itemsize)).copy()
    return r.astype(np.float64) / np.iinfo(t).max if a.get("normalized") else r


def trocar_imagens(g, b, novas):
    """Refaz o bloco binário com as imagens novas (índice -> bytes) no lugar das antigas."""
    por_vista = {g["images"][i]["bufferView"]: x for i, x in novas.items()}
    saida = bytearray()
    for k, v in enumerate(g["bufferViews"]):
        o = v.get("byteOffset", 0)
        peda = por_vista.get(k, bytes(b[o:o + v["byteLength"]]))
        saida += b"\0" * (-len(saida) % 4)
        v["byteOffset"], v["byteLength"] = len(saida), len(peda)
        saida += peda
    g["buffers"][0]["byteLength"] = len(saida) + (-len(saida) % 4)
    return saida


def norma(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def pixels(uv, tri, lado):
    """Para cada triângulo, os pixels que ele cobre: (linha, coluna, triângulo, pesos)."""
    ys, xs, ts, ws = [], [], [], []
    p = uv[tri] * lado - 0.5
    for t, (a, b, c) in enumerate(p):
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int) - 1
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1
        x, y = np.meshgrid(np.arange(max(x0, 0), min(x1, lado - 1) + 1), np.arange(max(y0, 0), min(y1, lado - 1) + 1))
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9 or x.size == 0:
            continue
        w1 = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / det
        w2 = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / det
        # um pixel de folga, para a margem da ilha acompanhar
        folga = 1.0 / max(np.sqrt(abs(det)), 1.0)
        ok = (w1 >= -folga) & (w2 >= -folga) & (w1 + w2 <= 1 + folga)
        ys.append(y[ok]); xs.append(x[ok]); ts.append(np.full(ok.sum(), t))
        ws.append(np.stack([1 - w1[ok] - w2[ok], w1[ok], w2[ok]], 1))
    return np.concatenate(ys), np.concatenate(xs), np.concatenate(ts), np.concatenate(ws)


def suavizar(g, b, op):
    prims = [p for m in g["meshes"] for p in m["primitives"]]
    novas = {}
    for mat_i, mat in enumerate(g["materials"]):
        pbr = mat.get("pbrMetallicRoughness", {})
        meus = [p for p in prims if p.get("material") == mat_i]
        if not meus or "baseColorTexture" not in pbr:
            continue
        ic = g["textures"][pbr["baseColorTexture"]["index"]]["source"]
        inn = g["textures"][mat["normalTexture"]["index"]]["source"] if "normalTexture" in mat else None

        def abre(i):
            v = g["bufferViews"][g["images"][i]["bufferView"]]
            return Image.open(io.BytesIO(bytes(b[v.get("byteOffset", 0):][:v["byteLength"]]))).convert("RGB")

        P, N, U, F, H, soma = [], [], [], [], [], 0
        ossos = [g["nodes"][j].get("name", "").lower() for j in g["skins"][0]["joints"]] if g.get("skins") else []
        da_cara = np.array([any(k in o for k in CARA) for o in ossos] + [False], float)
        for p in meus:
            a = p["attributes"]
            P.append(dado(g, b, a["POSITION"])); N.append(dado(g, b, a["NORMAL"])); U.append(dado(g, b, a["TEXCOORD_0"]))
            H.append((da_cara[dado(g, b, a["JOINTS_0"]).astype(int)] * dado(g, b, a["WEIGHTS_0"])).sum(1) if "JOINTS_0" in a else np.zeros(len(P[-1])))
            F.append(dado(g, b, p["indices"]).reshape(-1, 3).astype(np.int64) + soma)
            soma += len(P[-1])
        tam = np.ptp(np.concatenate(P), axis=0).max()
        if op["solta"]:
            tam = max(np.ptp(q, axis=0).max() for q in P)
            P = [q + [k * tam * 10, 0, 0] for k, q in enumerate(P)]
        P, N, U, F, H = map(np.concatenate, (P, N, U, F, H))
        cheia = abre(ic)
        lado = min(cheia.size[0], 2048)
        im = cheia.resize((lado, lado), Image.BOX) if cheia.size[0] != lado else cheia
        cor = np.asarray(im, np.float64) / 255
        y, x, t, w = pixels(U, F, lado)
        # pixel coberto por dois triângulos (folga): fica o mais de dentro
        ordem = np.argsort(-w.min(1), kind="stable")
        _, u = np.unique(y[ordem] * lado + x[ordem], return_index=True)
        y, x, t, w = (q[ordem][u] for q in (y, x, t, w))
        pos = np.einsum("ij,ijk->ik", w, P[F[t]])
        nor = norma(np.einsum("ij,ijk->ik", w, N[F[t]]))
        cara = np.clip(np.einsum("ij,ij->i", w, H[F[t]]), 0, 1)
        raio = op["raio"] * tam
        c = cor[y, x]
        # vizinhos sorteados dentro do raio: grade fina o bastante para uns 60 por pixel
        area = 0.5 * np.linalg.norm(np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]), axis=1).sum()
        quer = min(len(pos), int(60 * area / (np.pi * raio ** 2)))
        rng = np.random.default_rng(7)
        # a amostra segue a área no corpo, não os pixels: cada pixel vale a área do triângulo dele
        e1, e2 = P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]
        at = 0.5 * np.linalg.norm(np.cross(e1, e2), axis=1)
        peso = at[t] / np.bincount(t, minlength=len(F))[t]
        am = rng.choice(len(pos), quer, replace=False, p=peso / peso.sum())
        dist, viz = cKDTree(pos[am]).query(pos, k=48, distance_upper_bound=raio * 1.6, workers=-1)
        viz = am[np.where(np.isfinite(dist), viz, 0)].astype(np.int32)
        esp = np.exp(-(dist / raio) ** 2 * 1.5).astype(np.float32)  # sem vizinho, distância infinita: peso zero
        del dist
        fatias = [slice(i, i + 200000) for i in range(0, len(pos), 200000)]
        for f in fatias:  # em fatias: um colosso tem milhões de pixels
            esp[f] *= np.clip(np.einsum("ij,ikj->ik", nor[f], nor[viz[f]]), 0, 1) ** 2  # não atravessa peça fina

        def media(q, corte=0.0):
            """Média dos vizinhos; com `corte`, só dos que têm cor parecida."""
            r = np.empty_like(q)
            for f in fatias:
                v, p = q[viz[f]], esp[f]
                if corte:
                    # medida contra o claro do próprio lugar: em pintura escura a diferença entre duas manchas é pequena
                    dif = np.linalg.norm(v - q[f][:, None], axis=2) / (q[f].mean(1)[:, None] + 0.12) * 0.45
                    p = p * np.exp(-(dif / corte) ** 2)
                s = p.sum(1, keepdims=True)
                r[f] = np.where(s > 1e-6, np.einsum("ij,ijk->ik", p, v) / np.maximum(s, 1e-9), q[f])
            return r

        # 1. pintura: três voltas, cada vez mais exigente com a cor
        base = media(c)
        for corte in (0.16, 0.10, 0.08):
            base = media(base, corte)
        maior, menor = c.max(1), c.min(1)
        # brasa e olho: cor viva e clara; o jogo os reconhece pela cor
        aceso = np.clip((maior - menor - 0.38) / 0.12, 0, 1) * np.clip((maior - 0.5) / 0.15, 0, 1)
        # risco forte (fivela, cicatriz, olho escuro) volta em parte: some o miúdo, não o desenho
        resto = np.linalg.norm(c - base, axis=1) / (base.mean(1) + 0.12)
        fica = np.clip((resto - op["risco"]) / 0.35, 0, 1) * 0.8
        nova = c + (base - c) * (op["cor"] * (1 - fica) * (1 - cara * (1 - op["cara"])))[:, None]
        # 2. relevo
        if inn is not None:
            ni = abre(inn)
            escala = ni.size[0] != lado
            nn = np.asarray(ni.resize((lado, lado), Image.BILINEAR) if escala else ni, np.float64) / 255 * 2 - 1
            uv = U[F]
            d1, d2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
            det = d1[:, 0] * d2[:, 1] - d2[:, 0] * d1[:, 1]
            det = np.where(np.abs(det) < 1e-14, 1e-14, det)[:, None]
            T = ((e1 * d2[:, 1:2] - e2 * d1[:, 1:2]) / det)[t]
            B = ((e2 * d1[:, 0:1] - e1 * d2[:, 0:1]) / det)[t]
            T = norma(T - nor * (T * nor).sum(1, keepdims=True))
            lado_b = np.sign((np.cross(nor, T) * B).sum(1, keepdims=True))
            B = np.cross(nor, T) * np.where(lado_b == 0, 1, lado_b)
            m = nn[y, x]
            # no glTF o verde aponta para cima e o v do UV para baixo
            sinal = -1.0
            obj = norma(T * m[:, :1] + sinal * B * m[:, 1:2] + nor * m[:, 2:])
            liso = norma(media(obj))
            obj = norma(obj + (liso - obj) * (op["relevo"] * (1 - cara * (1 - op["cara"])))[:, None])
            tan = np.stack([(obj * T).sum(1), sinal * (obj * B).sum(1), np.maximum((obj * nor).sum(1), 0.05)], 1)
            nn[y, x] = norma(tan)
            novas[inn] = jpg(nn * 0.5 + 0.5)
        else:
            obj = liso = nor
        # 3. quina clara e vão escuro: a superfície foge do vizinho (quina) ou vem ao encontro dele (vão)
        curva = np.empty((len(pos), 1))
        for f in fatias:
            rel = np.einsum("ijk,ik->ij", pos[viz[f]] - pos[f][:, None], liso[f])
            curva[f, 0] = -(rel * esp[f]).sum(1) / np.maximum(esp[f].sum(1), 1e-9) / raio
        curva = media(curva)[:, 0]
        nova = nova * (1 + np.clip(curva * 1.6, -0.22, 0.28) * op["quina"])[:, None]
        cinza = nova @ np.array([0.3, 0.59, 0.11])
        nova = cinza[:, None] + (nova - cinza[:, None]) * op["viva"]
        nova = np.clip(nova * op["clara"], 0, 1)
        nova = nova + (c - nova) * aceso[:, None]
        cor[y, x] = nova
        if im is not cheia:
            # 4096 (colossos): a conta é na metade, e do que era mais fino que isso volta só o que `cor` deixa
            def sobe(q):
                return np.stack([np.asarray(Image.fromarray(q[..., k].astype(np.float32)).resize(cheia.size, Image.BILINEAR)) for k in range(3)], 2)
            grande = np.asarray(cheia, np.float32) / 255
            cor = sobe(cor) + (grande - sobe(np.asarray(im, np.float32) / 255)) * (1 - op["cor"])
        novas[ic] = jpg(cor)
        print("  pixels %d, vizinhos %d, raio %.4f, aceso %.1f%%" % (len(pos), quer, raio, 100 * (aceso > 0.5).mean()))
    return trocar_imagens(g, b, novas)


def jpg(a):
    s = io.BytesIO()
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(s, "JPEG", quality=93, subsampling=0)
    return s.getvalue()


def main():
    op = {"raio": 0.008, "cor": 0.8, "relevo": 0.55, "viva": 1.3, "clara": 1.06, "quina": 1.0, "cara": 0.4, "risco": 0.3, "solta": 0}
    for a in sys.argv[3:]:
        op[a.split("=")[0]] = float(a.split("=")[1])
    g, b = ler(sys.argv[1])
    for i in g["images"]:
        if i.get("mimeType") != "image/jpeg":
            sys.exit("só sei trocar imagem jpeg: " + str(i))
    gravar(sys.argv[2], g, suavizar(g, b, op))


if __name__ == "__main__":
    main()
