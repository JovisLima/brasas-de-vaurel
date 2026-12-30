#!/usr/bin/env python3
"""Texturas do piso redondo das Fendas Profundas: 16 lajotas pintadas (a 15ª é a faixa de bronze) e a rosa dos ventos do meio.

  python3 tools/texturas_fundo.py <pintura de pedra .jpg/.png> assets/texturas/chao
"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

L = 256
rng = np.random.default_rng(11)


def ruido(n, escala, oitavas=4):
    """Ruído suave de 0 a 1, em n x n."""
    r = np.zeros((n, n))
    for o in range(oitavas):
        q = max(2, int(n / escala * 2 ** o))
        r += np.asarray(Image.fromarray(rng.random((q, q)).astype("f4")).resize((n, n), 3)) / 2 ** o
    return (r - r.min()) / (r.max() - r.min())


def pedras(pintura, quantas):
    """Os pedaços da pintura com menos riscos escuros (junta, bronze), virados e espelhados."""
    a = np.asarray(Image.open(pintura).convert("RGB")).astype("f4") / 255
    a = a[: a.shape[0] // 2, : a.shape[1] // 2]  # a outra metade é espelho
    luz = a.mean(2)
    risco = np.abs(luz - nd.uniform_filter(luz, 61)) + (luz < 0.33) * 0.6
    t = 150
    custo = nd.uniform_filter(risco, t)
    l = []
    for vez in range(4000):
        y, x = rng.integers(t // 2, a.shape[0] - t // 2), rng.integers(t // 2, a.shape[1] - t // 2)
        l.append((custo[y, x], y, x))
    l.sort()
    usados, r = [], []
    for c, y, x in l:
        if all(abs(y - j) + abs(x - i) > t * 0.55 for j, i in usados):
            usados.append((y, x))
            p = a[y - t // 2:y + t // 2, x - t // 2:x + t // 2]
            p = np.rot90(p, rng.integers(4))
            r.append(np.asarray(Image.fromarray((p * 255).astype("uint8")).resize((L, L), 3)).astype("f4") / 255)
        if len(r) == quantas:
            break
    return r


def beira(torto=4.0, canto=18.0):
    """Distância (px) até a borda gasta da lajota, com os cantos comidos."""
    y, x = np.mgrid[0:L, 0:L].astype("f4") + 0.5
    dx, dy = np.minimum(x, L - x), np.minimum(y, L - y)
    d = np.minimum(dx, dy)
    q = canto * rng.uniform(0.5, 1.3)
    d = np.minimum(d, (np.hypot(np.minimum(dx - q, 0), np.minimum(dy - q, 0)) * -1 + q))
    return d - ruido(L, 60) * torto - ruido(L, 22) * 3.0


def trinca(alt):
    """Uma ou duas rachaduras finas, de um lado ao outro."""
    m = np.zeros((L, L), "f4")
    for k in range(rng.integers(1, 3)):
        p, a = np.array([rng.uniform(30, L - 30), 0.0]), np.pi / 2 + rng.uniform(-0.5, 0.5)
        while 0 <= p[0] < L and 0 <= p[1] < L:
            m[int(p[1]), int(p[0])] = 1
            a += rng.normal(0, 0.22)
            a = np.clip(a, 0.3, np.pi - 0.3)
            p += [np.cos(a), np.sin(a)]
    return np.clip(nd.gaussian_filter(m, 1.0) * 3.4, 0, 1)


def lajota(p, com_trinca):
    d = beira()
    dentro = np.clip(d / 2.2, 0, 1)
    media = p.mean((0, 1))
    c = media + (p - nd.gaussian_filter(p, (40, 40, 0))) * 1.15 + (nd.gaussian_filter(p, (40, 40, 0)) - media) * 0.35
    c = c * (0.9 + 0.2 * ruido(L, 110)[..., None])
    gasta = np.exp(-((d - 9) / 6.0) ** 2)  # quina clara, gasta pelos pés
    c = c * (1 + 0.16 * gasta[..., None])
    sombra = np.clip((d + 2) / 7.0, 0, 1) ** 0.5
    junta = np.array([0.27, 0.25, 0.235]) * (0.8 + 0.4 * ruido(L, 20)[..., None])
    alt = np.clip(d / 12.0, 0, 1) ** 0.7
    if com_trinca:
        t = trinca(alt)
        c = c * (1 - 0.42 * t[..., None])
        alt = alt - 0.5 * t
    c = junta * (1 - dentro[..., None]) + c * (0.55 + 0.45 * sombra[..., None]) * dentro[..., None]
    return c, alt + 0.12 * (c.mean(2) - c.mean())


BRONZE, PATINA, BRILHO = np.array([0.36, 0.3, 0.17]), np.array([0.2, 0.29, 0.235]), np.array([0.62, 0.53, 0.31])


def bronze(n, luz):
    """Bronze velho: `luz` de 0 a 1 vai da pátina ao gasto."""
    m = np.clip(ruido(n, n / 5) * 1.5 - 0.35, 0, 1)[..., None]
    c = BRONZE * (1 - m) + PATINA * m
    return (c + (BRILHO - c) * np.clip(luz - 0.35, 0, 1)[..., None]) * (0.72 + 0.5 * ruido(n, n / 18)[..., None])


def faixa():
    """Friso de bronze (corre em x): duas bordas salientes e losangos no meio."""
    y, x = np.mgrid[0:L, 0:L] / L
    borda = np.exp(-(((np.abs(y - 0.5) - 0.36) / 0.05) ** 2))
    los = np.clip(1 - (np.abs((x * 4) % 1 - 0.5) * 2 + np.abs(y - 0.5) * 4.6), 0, 1)
    alt = np.maximum(borda, np.clip(los * 3, 0, 1) * 0.8) * (np.abs(y - 0.5) < 0.46)
    c = bronze(L, 0.25 + 0.75 * alt)
    c *= np.where(np.abs(y - 0.5) < 0.46, 1.0, 0.35)[..., None] * (0.6 + 0.4 * np.clip(alt * 2 + 0.3, 0, 1)[..., None])
    return c, alt


def rosa(n=1024):
    """A rosa dos ventos de bronze, com alfa: oito pontas facetadas, miolo e dois anéis."""
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    alt, luz, cobre = np.zeros((n, n)), np.zeros((n, n)), np.zeros((n, n))
    for pontas, giro, longo, largo in ((4, np.pi / 4, 0.52, 0.2), (4, 0.0, 0.8, 0.17)):
        b = np.mod(a - giro + np.pi / pontas, 2 * np.pi / pontas) - np.pi / pontas
        ao, lado = r * np.cos(b), r * np.sin(b)
        meia = np.where(ao < largo, ao * 0.9, largo * 0.9 * np.clip((longo - ao) / (longo - largo), 0, 1))
        d = (meia - np.abs(lado)) * n / 2
        m = np.clip(d / 2.0, 0, 1) * (ao > 0)
        f = np.where(lado > 0, 0.92, 0.36) + 0.25 * np.exp(-(np.abs(lado) * n / 2 / 3) ** 2)
        alt, luz, cobre = np.where(m > 0, np.clip(d / 14, 0, 1), alt), luz * (1 - m) + f * m, np.maximum(cobre, m)
    for raio, larg in ((0.86, 0.045), (0.6, 0.02), (0.13, 0.03)):
        m = np.clip((larg - np.abs(r - raio)) * n / 2 / 2, 0, 1)
        f = 0.55 + 0.4 * np.exp(-((r - raio) / (larg * 0.5)) ** 2)
        alt, luz, cobre = np.maximum(alt, m * 0.8), luz * (1 - m) + f * m, np.maximum(cobre, m)
    c = bronze(n, luz)
    # sombra na pedra em volta do metal, para parecer encaixado nela
    s = np.clip(nd.gaussian_filter(cobre, 7) * 1.5, 0, 0.75) * (1 - cobre)
    alfa = np.clip(cobre + s, 0, 1) * np.clip((0.97 - r) * 40, 0, 1)
    gasto = np.clip(ruido(n, 90) * 1.9 - 0.1, 0.72, 1)
    c = c * cobre[..., None] + 0.09 * (1 - cobre[..., None])
    return np.dstack([c, alfa * (cobre * gasto + (1 - cobre))])


def salvar(nome, a, q=92):
    Image.fromarray((np.clip(a, 0, 1) * 255).astype("uint8")).save(nome, quality=q)


if __name__ == "__main__":
    destino = sys.argv[2]
    ps = pedras(sys.argv[1], 15)
    print("pedaços", len(ps))
    cor, alt = np.zeros((4 * L, 4 * L, 3)), np.zeros((4 * L, 4 * L))
    for i in range(16):
        c, h = faixa() if i == 14 else lajota(ps[i % len(ps)], i % 3 == 1)
        s = np.s_[i // 4 * L:(i // 4 + 1) * L, i % 4 * L:(i % 4 + 1) * L]
        cor[s], alt[s] = c, h
    salvar(destino + "/fundo_lajotas.jpg", cor)
    gx, gy = nd.sobel(nd.gaussian_filter(alt, 1.0), 1), nd.sobel(nd.gaussian_filter(alt, 1.0), 0)
    n = np.dstack([-gx * 1.1, gy * 1.1, np.ones_like(gx)])  # verde para cima, como a Godot espera
    salvar(destino + "/fundo_lajotas_n.jpg", n / np.linalg.norm(n, axis=2, keepdims=True) * 0.5 + 0.5, 95)
    salvar(destino + "/fundo_rosa.png", rosa())
