#!/usr/bin/env python3
"""Devolve à pintura de um .glb o desenho fino (telha, tábua, junta de pedra) que a repintura fosca apagou.

O usuário gosta do estilo das construções, mas viu telhado e torre "desfocados" (29/12/2026). A repintura de 14/12
(repintar_pictorico.py) trocou a cor e alisou tudo; o arquivo do Tripo de antes dela tem o mesmo recorte de UV. Daqui sai só
a diferença de claro e escuro do original contra a média dos vizinhos na superfície, e ela entra (reforçada) por cima da
pintura de hoje, junto com um risco escuro nos vãos e um claro nas quinas, tirados da própria forma. A cor, a paleta e a luz continuam as de hoje. A conta é feita em 3D porque ilhas vizinhas na imagem não são
vizinhas no modelo.

Uso (Python com numpy, scipy e pillow):
  python3 tools/devolver_nitidez.py <modelo.glb> <original.glb ou imagem> <saida.glb> [forca=2.6] [quina=1.4] [contorno=3.5] [risco=5] [raio=0.02] [lado=2048] [teto=0.6]
`raio` é a fração do tamanho do modelo; `teto` é o máximo que um pixel clareia ou escurece. Rodar uma vez só, a partir do arquivo de antes no Git.
"""
import io
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
from scipy.spatial import cKDTree

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from suavizar_detalhe import dado, gravar, jpg, ler, norma, pixels, trocar_imagens  # noqa: E402

Image.MAX_IMAGE_PIXELS = None
LUZ = np.array([0.3, 0.59, 0.11], np.float32)


def imagem(g, b, i):
    v = g["bufferViews"][g["images"][i]["bufferView"]]
    return Image.open(io.BytesIO(bytes(b[v.get("byteOffset", 0):][:v["byteLength"]]))).convert("RGB")


def da_cor(g, mat):
    t = mat.get("pbrMetallicRoughness", {}).get("baseColorTexture")
    return None if t is None else g["textures"][t["index"]]["source"]


def abrir(caminho):
    if open(caminho, "rb").read(4) != b"glTF":
        return Image.open(caminho).convert("RGB")
    g, b = ler(caminho)
    return imagem(g, b, next(i for i in (da_cor(g, m) for m in g["materials"]) if i is not None))


def main():
    op = {"forca": 2.6, "quina": 1.4, "contorno": 3.5, "risco": 5.0, "raio": 0.02, "lado": 2048, "teto": 0.6}
    for a in sys.argv[4:]:
        op[a.split("=")[0]] = float(a.split("=")[1])
    g, b = ler(sys.argv[1])
    prims = [p for m in g["meshes"] for p in m["primitives"]]
    ic = next(i for i in (da_cor(g, m) for m in g["materials"]) if i is not None)
    P, N, U, F, soma = [], [], [], [], 0
    for p in prims:
        a = p["attributes"]
        P.append(dado(g, b, a["POSITION"])); N.append(dado(g, b, a["NORMAL"])); U.append(dado(g, b, a["TEXCOORD_0"]))
        F.append(dado(g, b, p["indices"]).reshape(-1, 3).astype(np.int64) + soma)
        soma += len(P[-1])
    P, N, U, F = map(np.concatenate, (P, N, U, F))
    U = U - np.floor(U.min(0)) if U.min() < -0.01 or U.max() > 1.01 else U
    lado = int(op["lado"])
    hoje = imagem(g, b, ic)
    cor = np.asarray(hoje.resize((lado, lado), Image.LANCZOS) if hoje.size[0] != lado else hoje, np.float32) / 255
    orig = np.asarray(abrir(sys.argv[2]).resize((lado, lado), Image.LANCZOS), np.float32) / 255 @ LUZ
    y, x, t, w = pixels(U, F, lado)
    # pedaço da imagem que vários triângulos usam (as brasas das bacias): fica como está
    dentro = w.min(1) > 0.02
    vezes = np.bincount((y * lado + x)[dentro], minlength=lado * lado)
    repete = np.bincount(t[dentro], vezes[(y * lado + x)[dentro]] > 1, minlength=len(F)) > 0.3 * np.bincount(t[dentro], minlength=len(F))
    repete &= np.bincount(t[dentro], minlength=len(F)) > 0
    presa = np.zeros(lado * lado, bool)
    presa[(y * lado + x)[repete[t]]] = True
    ordem = np.argsort(-w.min(1), kind="stable")
    _, u = np.unique(y[ordem] * lado + x[ordem], return_index=True)
    y, x, t, w = (q[ordem][u] for q in (y, x, t, w))
    pos = np.einsum("ij,ijk->ik", w, P[F[t]]).astype(np.float32)
    nor = norma(np.einsum("ij,ijk->ik", w, N[F[t]])).astype(np.float32)
    raio = op["raio"] * np.ptp(P, axis=0).max()
    # média na superfície: a grade de cubos (meio raio, separada pela direção da face) junta os pixels; depois cada
    # pixel olha as médias dos cubos em volta
    lo = np.log(orig[y, x] + 0.06)
    lh = np.log(cor[y, x] @ LUZ + 0.06)
    e1, e2 = P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]]
    peso = (0.5 * np.linalg.norm(np.cross(e1, e2), axis=1))[t] / np.bincount(t, minlength=len(F))[t] + 1e-12
    dir_ = np.abs(nor).argmax(1)
    face = dir_ * 2 + (nor[np.arange(len(nor)), dir_] > 0)
    cubo = np.floor((pos - pos.min(0)) / (raio * 0.5)).astype(np.int64)
    _, qual = np.unique(((cubo[:, 0] * 4096 + cubo[:, 1]) * 4096 + cubo[:, 2]) * 6 + face, return_inverse=True)
    s = np.bincount(qual, peso)
    med = lambda q: np.bincount(qual, peso * q) / s
    cp, cn = np.stack([med(pos[:, k]) for k in range(3)], 1), norma(np.stack([med(nor[:, k]) for k in range(3)], 1))
    d, v = cKDTree(cp).query(pos, k=min(14, len(cp)), distance_upper_bound=raio * 1.5, workers=-1)
    ok = np.isfinite(d)
    v = np.where(ok, v, 0)
    p = np.where(ok, np.exp(-(np.where(ok, d, 0) / raio) ** 2 * 1.5), 0) * s[v] * np.clip(np.einsum("ij,ikj->ik", nor, cn[v]), 0, 1) ** 2
    soma_p = np.maximum(p.sum(1), 1e-20)
    fundo = lambda q: (p * med(q)[v]).sum(1) / soma_p
    det_o, det_h = lo - fundo(lo), lh - fundo(lh)
    # o que a pintura de hoje já tem não entra duas vezes: vale o mais forte dos dois
    falta = np.where(np.abs(det_o) > np.abs(det_h), det_o - np.where(det_o * det_h > 0, det_h, 0), 0)
    # a forma: a média dos vizinhos fica para fora da superfície no vão (escurece) e para dentro na quina (clareia)
    curva = sum((p * (cp[v, k] - pos[:, k:k + 1])).sum(1) / soma_p * nor[:, k] for k in range(3)) / raio
    curva = np.clip(-curva * 1.8, -0.3, 0.16) * op["quina"]
    # contorno: na divisa entre duas peças (telha com telha, pedra com pedra) o tom do original dá um salto; um risco
    # escuro de um a dois centímetros no lado mais escuro separa as duas, como no desenho a pincel
    fino = np.zeros((lado, lado), np.float32)
    fino[y, x] = det_o
    dentro_ = np.zeros((lado, lado), np.float32)
    dentro_[y, x] = 1
    k = op["risco"] * lado / 2048
    borrao = gaussian_filter(fino, k) / np.maximum(gaussian_filter(dentro_, k), 1e-3)
    contorno = np.clip((fino - borrao)[y, x] * op["contorno"], -0.45, 0.14)
    falta = np.tanh((falta * op["forca"] + curva + contorno) / op["teto"]) * op["teto"]
    c = cor[y, x]
    # brasa pintada: fica como está
    aceso = np.clip((c.max(1) - c.min(1) - 0.38) / 0.12, 0, 1) * np.clip((c.max(1) - 0.5) / 0.15, 0, 1)
    aceso = np.maximum(aceso, np.clip(fundo(aceso) * 8, 0, 1))  # e o carvão em volta dela também
    aceso = np.maximum(aceso, presa[y * lado + x])
    cor[y, x] = c * np.exp(falta * (1 - aceso))[:, None]
    # fora das ilhas a imagem não aparece: 12 pixels de borda repetida e, dali em diante, cor lisa (peça de kit usa só um
    # pedaço da folha do kit, e assim o resto quase não pesa no arquivo)
    usado = np.zeros((lado, lado), bool)
    usado[y, x] = True
    longe, (iy, ix) = distance_transform_edt(~usado, return_indices=True)
    cor = np.where((longe < 12)[..., None], cor[iy, ix], c.mean(0))
    gravar(sys.argv[3], g, trocar_imagens(g, b, {ic: jpg(cor)}))
    print("%s: %d -> %d, detalhe %.3f, parado %.1f%%" % (os.path.basename(sys.argv[3]), hoje.size[0], lado, np.abs(falta).mean(), 100 * (aceso > 0.5).mean()))


if __name__ == "__main__":
    main()
