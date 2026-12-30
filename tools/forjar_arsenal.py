#!/usr/bin/env python3
"""Forja o Arsenal Sombrio (scripts/visuais.gd, "formas"): as armas com forma própria do visual "arma_sombria".

Seis saem direto de dois kits do Tripo feitos da prancha do usuário (cajado, lança e montante; cetro, cetro sombrio e
espada); o cetro longo é o sombrio com o cabo esticado, e a pedra da funda é feita aqui. As outras treze vieram do Tripo
uma a uma: tools/arsenal_do_tripo.py.

  python3 tools/forjar_arsenal.py <kit A.obj> <cor A> <kit B.obj> <cor B> <kit C.jpg> [arma ...] [--ver=<pasta>]

Formato das outras armas (tools/separar_kits_elementais.py): cabeça para +Y, fio para +X, maior medida = 1, base em y = 0.
`--ver` só desenha a prévia. Precisa de g++, numpy e Pillow. Os originais ficam em arte-tripo/arsenal-sombrio, na pasta
do projeto.
"""
import io
import json
import os
import struct
import sys
import tempfile

import numpy as np
from PIL import Image

from pedras_leves import PASTA, Glb, compilar, passar
from pintar_conjuntos import SAIDA, pinceladas, rampa, suave
from separar_kit_tripo import ilhas, ler_obj
from separar_kits_elementais import AJUSTES, DE_FRENTE, tapar

L = 2048  # cada quarto da folha: kit A, kit B, chapas daqui, arma original repintada
QUARTO = {"A": (0, 0), "B": (1, 0), "X": (0, 1), "O": (1, 1)}


class Malha:
    """Triângulos soltos com a pintura: p [n, 3], ix [t, 3], uv [t, 3, 2] na folha grande, n [t, 3, 3]."""

    def __init__(self, p, ix, uv, n=None):
        usa, novo = np.unique(ix, return_inverse=True)
        self.p, self.ix, self.uv = np.asarray(p, float)[usa], novo.reshape(-1, 3), uv
        self.n = self._normais() if n is None else n

    def _normais(self):
        a, b, c = (self.p[self.ix[:, k]] for k in range(3))
        f = np.cross(b - a, c - a)
        # os pontos repetidos na emenda da pintura são o mesmo ponto
        _, q = np.unique(np.round(self.p, 5), axis=0, return_inverse=True)
        q = q.ravel()
        s = np.zeros((q.max() + 1, 3))
        for k in range(3):
            np.add.at(s, q[self.ix[:, k]], f)
        s /= np.maximum(np.linalg.norm(s, axis=1, keepdims=True), 1e-12)
        return s[q[self.ix]]

    def corta(self, fica, fecha=True):
        m = self.p[self.ix].mean(1)
        k = fica(m[:, 0], m[:, 1], m[:, 2])
        u = Malha(self.p, self.ix[k], self.uv[k], self.n[k])
        if fecha:
            u.p, u.ix, u.uv, u.n, _ = tapar(u.p, u.ix, u.uv, u.n, 0.006)  # o fio das lâminas recortadas também é uma volta aberta, e enorme
        return u

    def leva(self, f):
        """Os pontos por `f(x, y, z)` -> (x, y, z). Do avesso (espelho), vira os triângulos."""
        q = np.stack(f(*self.p.T), 1)
        if self._avesso(f):
            return Malha(q, self.ix[:, ::-1], self.uv[:, ::-1])
        return Malha(q, self.ix, self.uv)

    def _avesso(self, f):
        """O sinal do determinante no meio da peça."""
        m = np.median(self.p, 0)
        h = 1e-3
        P = np.stack([m, m + [h, 0, 0], m + [0, h, 0], m + [0, 0, h]])
        q = np.stack(f(*P.T), 1)
        return np.linalg.det(q[1:] - q[0]) < 0

    def gira(self, graus, eixo="z", em=(0, 0, 0)):
        a = np.radians(graus)
        i, j = {"z": (0, 1), "x": (1, 2), "y": (2, 0)}[eixo]
        q = self.p - em
        r = q.copy()
        r[:, i], r[:, j] = q[:, i] * np.cos(a) - q[:, j] * np.sin(a), q[:, i] * np.sin(a) + q[:, j] * np.cos(a)
        R = np.eye(3)
        R[i, i] = R[j, j] = np.cos(a)
        R[i, j], R[j, i] = -np.sin(a), np.sin(a)
        return Malha(r + em, self.ix, self.uv, self.n @ R.T)

    def move(self, x=0.0, y=0.0, z=0.0):
        return Malha(self.p + [x, y, z], self.ix, self.uv, self.n)

    def escala(self, x, y=None, z=None, em=(0, 0, 0)):
        k = np.array([x, x if y is None else y, x if z is None else z])
        em = np.asarray(em)
        return self.leva(lambda a, b, c: tuple(((np.stack([a, b, c], 1) - em) * k + em).T))

    def espelha(self):
        return Malha(self.p * [-1, 1, 1], self.ix[:, ::-1], self.uv[:, ::-1], self.n[:, ::-1] * [-1, 1, 1])

    def na_curva(self, pontos, larg=1.0, grossa=1.0, de=None, ate=None):
        """Dobra a peça ao longo de uma curva no plano da arma: y vira o caminho, x fica de través. `larg`: número ou
        [valores] do começo ao fim."""
        y0, y1 = self.p[:, 1].min() if de is None else de, self.p[:, 1].max() if ate is None else ate
        c = suavizar(np.asarray(pontos, float))
        s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(c, axis=0), axis=1))])
        s /= s[-1]
        d = np.gradient(c, axis=0)
        d /= np.linalg.norm(d, axis=1, keepdims=True)

        def f(x, y, z):
            t = np.clip((y - y0) / (y1 - y0), 0, 1)
            cx, cy = np.interp(t, s, c[:, 0]), np.interp(t, s, c[:, 1])
            dx, dy = np.interp(t, s, d[:, 0]), np.interp(t, s, d[:, 1])
            k = np.interp(t, np.linspace(0, 1, np.size(larg)), np.atleast_1d(larg))
            g = np.interp(t, np.linspace(0, 1, np.size(grossa)), np.atleast_1d(grossa))
            return cx + dy * x * k, cy - dx * x * k, z * g
        return self.leva(f)

    def raspa(self, campo, belisca=True):
        """Fica só com o lado em que `campo(x, y)` é positivo, cortando os triângulos na linha. `belisca`: junta a frente e
        as costas na beira nova, que vira um fio."""
        s = campo(self.p[:, 0], self.p[:, 1])
        s = np.where(np.abs(s) < 1e-7, 1e-7, s)
        t = s[self.ix] > 0
        quantos = t.sum(1)
        P, U, N = [self.p[self.ix[quantos == 3]]], [self.uv[quantos == 3]], [self.n[quantos == 3]]
        beira = []
        for q in (1, 2):
            m = quantos == q
            i0 = np.argmax(t[m] if q == 1 else ~t[m], 1)  # o canto que está sozinho do seu lado
            o = (i0[:, None] + [0, 1, 2]) % 3
            pega = lambda G: np.take_along_axis(G[m], o[..., None], 1)  # noqa: B023, E731
            i, u, n = np.take_along_axis(self.ix[m], o, 1), pega(self.uv), pega(self.n)
            p = self.p[i]
            k1, k2 = ((s[i[:, 0]] / (s[i[:, 0]] - s[i[:, e]]))[:, None] for e in (1, 2))
            a, b = ([G[:, 0] + (G[:, e] - G[:, 0]) * k for G in (p, u, n)] for e, k in ((1, k1), (2, k2)))
            if q == 1:
                novos = [(( p[:, 0], u[:, 0], n[:, 0]), a, b)]
            else:
                novos = [(a, (p[:, 1], u[:, 1], n[:, 1]), (p[:, 2], u[:, 2], n[:, 2])), (a, (p[:, 2], u[:, 2], n[:, 2]), b)]
            beira += [a[0], b[0]]
            for tri in novos:
                for lista, e in ((P, 0), (U, 1), (N, 2)):
                    lista.append(np.stack([c[e] for c in tri], 1))
        P, U, N = np.concatenate(P).reshape(-1, 3), np.concatenate(U), np.concatenate(N)
        _, um, volta = np.unique(np.round(P, 6), axis=0, return_index=True, return_inverse=True)
        p, ix = P[um], volta.ravel().reshape(-1, 3)
        beira = np.unique(np.round(np.concatenate(beira), 6), axis=0) if beira else np.zeros((0, 3))
        if belisca and len(beira):
            chave = {tuple(c): i for i, c in enumerate(np.round(p, 6))}
            quem = np.array([chave[tuple(c)] for c in beira if tuple(c) in chave])
            q = p[quem]
            for i, k in enumerate(quem):
                p[k, 2] = q[((q[:, :2] - q[i, :2]) ** 2).sum(1) < 0.004 ** 2, 2].mean()
        boa = np.linalg.norm(np.cross(p[ix[:, 1]] - p[ix[:, 0]], p[ix[:, 2]] - p[ix[:, 0]]), axis=1) > 1e-12
        return Malha(p, ix[boa], U[boa], None if belisca else N[boa])

    def tira(self, *manchas, dois_lados=False):
        """Arranca os pedaços de fundo: cada mancha é um contorno [(x, y)] visto de frente."""
        r = self
        for c in manchas:
            for k in ((1, -1) if dois_lados else (1,)):
                r = r.raspa(lambda x, y: -dentro_de(c, x * k, y))  # noqa: B023
        return r

    def sem_migalhas(self, minimo=120):
        """Sem os farelos que ficaram soltos depois dos cortes."""
        _, q = np.unique(np.round(self.p, 5), axis=0, return_inverse=True)
        t = q.ravel()[self.ix]
        pai = np.arange(t.max() + 1)
        while True:  # cada ponto fica com o menor número do seu grupo
            novo = pai.copy()
            m = pai[t].min(1)
            for k in range(3):
                np.minimum.at(novo, t[:, k], m)
            novo = novo[novo]
            if (novo == pai).all():
                break
            pai = novo
        dono = pai[t[:, 0]]
        k = np.bincount(dono)[dono] >= minimo
        return Malha(self.p, self.ix[k], self.uv[k], self.n[k])

    def __add__(self, o):
        return Malha(np.vstack([self.p, o.p]), np.vstack([self.ix, o.ix + len(self.p)]), np.concatenate([self.uv, o.uv]), np.concatenate([self.n, o.n]))


def dentro_de(contorno, x, y):
    """Distância de (x, y) até o contorno fechado: positiva dentro."""
    c = np.asarray(contorno, float)
    d, par = np.full(x.shape, 9.0), np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(c, np.roll(c, -1, 0)):
        k = np.clip(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / max((bx - ax) ** 2 + (by - ay) ** 2, 1e-12), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - k * (bx - ax), y - ay - k * (by - ay)))
        if ay != by:
            par ^= ((y > ay) != (y > by)) & (x < ax + (y - ay) / (by - ay) * (bx - ax))
    return np.where(par, d, -d)


def suavizar(c, n=60):
    """Catmull-Rom pelos pontos, com passo igual."""
    p = np.vstack([2 * c[0] - c[1], c, 2 * c[-1] - c[-2]])
    r = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, 24, endpoint=False)[:, None]
        r.append(0.5 * (2 * p[i] + (p[i + 1] - p[i - 1]) * t + (2 * p[i - 1] - 5 * p[i] + 4 * p[i + 1] - p[i + 2]) * t ** 2 + (3 * p[i] - p[i - 1] - 3 * p[i + 1] + p[i + 2]) * t ** 3))
    r = np.vstack(r + [c[-1:]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(r, axis=0), axis=1))])
    return np.stack([np.interp(np.linspace(0, s[-1], n), s, r[:, k]) for k in range(2)], 1)


def grade(X, uv, fecha=False):
    """Malha de uma grade [linhas, colunas, 3]; `uv` [linhas, colunas, 2] no quarto X da folha."""
    l, c = X.shape[:2]
    a = (np.arange(l - 1)[:, None] * c + np.arange(c - 1)[None]).ravel()
    ix = np.concatenate([np.stack([a, a + 1, a + c], 1), np.stack([a + 1, a + c + 1, a + c], 1)])
    return Malha(X.reshape(-1, 3), ix, na_folha(uv.reshape(-1, 2), "X")[ix])


def na_folha(uv, q):
    return (np.clip(uv, 0.001, 0.999) + QUARTO[q]) / 2


# ------------------------------------------------------------------ chapas daqui
def folha_x(prancha):
    """O quarto X: [0..0,5] x [0..0,5] escudo; à direita, chapa com runas; embaixo, cristal, couro e metal liso."""
    rng = np.random.default_rng(7)
    f = np.zeros((L, L, 3), np.float32)
    h = L // 2
    im = prancha.resize((2048, 2048))
    k = 2048 / 1932
    f[:h, :h] = np.asarray(im.crop([int(q * k) for q in (357 - 400, 570, 357 + 400, 1370)]).resize((h, h), Image.LANCZOS)) / 255
    v, u = np.mgrid[0:h, 0:h].astype(np.float32) / h
    base = 0.46 + 0.12 * (pinceladas(rng, h, 130, 34) - 0.5) + 0.26 * (pinceladas(rng, h, 260, 200) - 0.5)
    e = np.minimum.reduce([u, 1 - u, v, 1 - v])
    p = rampa("aco_sombra", np.clip(base - 0.10, 0.05, 0.9))
    fio = lambda d, l: 1 - suave(l, l * 1.9, np.abs(d))  # noqa: E731
    por = lambda a, c, m: a * (1 - m[..., None]) + c * m[..., None]  # noqa: E731
    p = por(p, rampa("aco_sombra", np.clip(base - 0.36, 0.02, 0.9)), fio(e - 0.105, 0.010))
    p = por(p, rampa("aco_sombra", np.clip(base + 0.26, 0.05, 0.97)), 1 - suave(0.05, 0.075, e))
    # a runa no meio: losango e garras, acesos
    x, y = np.abs(u - 0.5) * 2, (v - 0.5) * 2
    runa = np.maximum.reduce([fio(x * 1.25 + np.abs(y) - 0.42, 0.030), fio(x - 0.14 - 0.5 * y ** 2, 0.022) * (np.abs(y) > 0.38) * (np.abs(y) < 0.80),
                              fio(x - 0.52 + 0.35 * np.abs(y), 0.022) * (np.abs(y) < 0.55), (x * 1.6 + np.abs(y) < 0.20).astype(np.float32)])
    halo = np.asarray(Image.fromarray((runa * 255).astype(np.uint8)).resize((64, 64), Image.BOX).resize((h, h), Image.BICUBIC)) / 255.0
    p = por(p, np.array([0.40, 0.20, 0.72], np.float32) + 0 * p, np.clip(halo * 0.75, 0, 0.6).astype(np.float32))
    p = por(p, np.array([0.80, 0.58, 1.0], np.float32) + 0 * p, runa.astype(np.float32))
    f[:h, h:] = p
    q = h // 2
    f[h:h + q, :q] = rampa("cristal_roxo", np.clip(base[:q, :q] + 0.10, 0.05, 0.95))
    f[h:h + q, q:h] = rampa("correia", np.clip(base[:q, q:h] - 0.12, 0.05, 0.9))
    f[h:h + q, h:] = rampa("aco_sombra", np.clip(base[:q] - 0.02, 0.05, 0.9))
    f[h + q:, :] = rampa("aco_sombra", np.clip(np.tile(base[q:], (1, 2)) - 0.22, 0.03, 0.9))
    bola = np.asarray(im.crop([int(e * k) for e in (1715 - 98, 966 - 98, 1715 + 98, 966 + 98)]).resize((q, q), Image.LANCZOS)) / 255
    f[h + q:, -q:] = np.clip(bola * 0.92, 0, 1)
    return Image.fromarray((np.clip(f, 0, 1) * 255).astype(np.uint8))


CRISTAL, LISO, BOLA = (0.02, 0.23, 0.52, 0.73), (0.52, 0.98, 0.52, 0.73), (0.75, 1.0, 0.75, 1.0)


def em(lugar, u, v):
    return np.stack([lugar[0] + (lugar[1] - lugar[0]) * u, lugar[2] + (lugar[3] - lugar[2]) * v], -1)


def virada_para_fora(m, dentro=None):
    """As faces de uma peça convexa, viradas para fora."""
    c = m.p.mean(0) if dentro is None else np.asarray(dentro)
    a, b, d = (m.p[m.ix[:, k]] for k in range(3))
    vira = (np.cross(b - a, d - a) * ((a + b + d) / 3 - c)).sum(1) < 0
    ix, uv = m.ix.copy(), m.uv.copy()
    ix[vira], uv[vira] = ix[vira][:, ::-1], uv[vira][:, ::-1]
    p = m.p[ix].reshape(-1, 3)  # quinas vivas: cada face com os pontos dela
    return Malha(p, np.arange(len(p)).reshape(-1, 3), uv, np.repeat(np.cross(p[1::3] - p[::3], p[2::3] - p[::3])[:, None], 3, 1) /
                 np.maximum(np.linalg.norm(np.cross(p[1::3] - p[::3], p[2::3] - p[::3]), axis=1), 1e-12)[:, None, None])


def cano(pontos, raio, lugar=LISO, voltas=8, rep=4.0):
    """Tubo por um caminho [n, 3]."""
    c = np.asarray(pontos, float)
    t = np.gradient(c, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    z = np.array([0, 0, 1.0])
    x = np.cross(t, z)
    x /= np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-9)
    y = np.cross(t, x)
    a = 2 * np.pi * np.arange(voltas + 1) / voltas
    r = np.broadcast_to(raio, (len(c),))
    X = c[:, None] + (x[:, None] * np.cos(a)[None, :, None] + y[:, None] * np.sin(a)[None, :, None]) * r[:, None, None]
    v = np.abs((np.linspace(0, rep, len(c)) % 2) - 1)
    m = grade(X, em(lugar, np.repeat((np.arange(voltas + 1) / voltas)[None], len(c), 0), np.repeat(v[:, None], voltas + 1, 1)))
    k = np.cross(m.p[m.ix[0, 1]] - m.p[m.ix[0, 0]], m.p[m.ix[0, 2]] - m.p[m.ix[0, 0]])
    if k @ (m.p[m.ix[0]].mean(0) - c[0]) < 0:
        m = Malha(m.p, m.ix[:, ::-1], m.uv[:, ::-1])
    return m


# ------------------------------------------------------------------ as peças dos kits e o arsenal
def dos_kits(args):
    r = {}
    for q, obj in (("A", args[0]), ("B", args[2])):
        v, vt, vn, f = ler_obj(obj)
        vt[:, 1] = 1.0 - vt[:, 1]
        parte = ilhas(v, f)
        for nome, z in ({"montante": -0.30, "lanca": 0.0, "cajado": 0.30} if q == "A" else {"espada": -0.40, "cetro_sombrio": -0.06, "cetro": 0.34}).items():
            meios = {k: v[f[parte == k][:, :, 0]].reshape(-1, 3)[:, 2] for k in np.unique(parte)}
            k = min(meios, key=lambda i: abs((meios[i].min() + meios[i].max()) / 2 - z))
            t = f[parte == k]
            u, ix = np.unique(t[:, :, 0], return_inverse=True)
            p = v[u] @ DE_FRENTE.T
            lo, hi = p.min(0), p.max(0)
            p = (p - [(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]) / (hi - lo)[1]
            r[nome] = Malha(p, ix.reshape(-1, 3), na_folha(vt[t[:, :, 1]] % 1.0, q), vn[t[:, :, 2]] @ DE_FRENTE.T)
    return r


# ------------------------------------------------------------------ o fundo que veio grudado
# O Tripo recebeu as armas com sobras do fundo da prancha em volta (véus roxos ao lado das lâminas, dentro das meias-luas,
# em volta da orbe) e fez delas malha. Aqui elas saem: o lado bom de cada lâmina é recortado e espelhado, e o resto é
# arrancado mancha por mancha. Medidas na arma de frente, com altura 1 e base em y = 0.
def metade(m, lado, eixo, contorno, chanfro=0.0, aperta=0.0):
    """As duas metades iguais, feitas do lado bom (`lado`: +1 direita, -1 esquerda), recortado pelo `contorno` [(x, y)] de
    cima para baixo. `eixo`: [(y, x)] do meio da arma. `chanfro`: em que largura a beira afina até o fio. `aperta`: quanto o
    corte entra além do contorno."""
    e = np.asarray(sorted(eixo), float)
    m = m.leva(lambda x, y, z: ((x - np.interp(y, e[:, 0], e[:, 1])) * lado, y, z))
    c = [((x - np.interp(y, e[:, 0], e[:, 1]) * lado), y) for x, y in contorno]
    c = [(-0.05, c[0][1])] + c + [(-0.05, c[-1][1])]
    m = m.raspa(lambda x, y: x, False)
    if chanfro:
        meio = np.median(m.p[:, 2])
        k = 0.14 + 0.86 * np.clip((dentro_de(c, m.p[:, 0], m.p[:, 1]) - aperta) / chanfro, 0, 1) ** 0.85
        m = Malha(np.stack([m.p[:, 0], m.p[:, 1], meio + (m.p[:, 2] - meio) * k], 1), m.ix, m.uv)
    m = m.raspa(lambda x, y: dentro_de(c, x, y) - aperta)
    m.p[np.abs(m.p[:, 0]) < 2e-6, 0] = 0
    m = Malha(m.p, m.ix, m.uv)
    # na emenda do meio, a normal não tem lado
    n = m.n.copy()
    n[m.p[m.ix][..., 0] == 0, 0] = 0
    n /= np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)
    m = Malha(m.p, m.ix, m.uv, n)
    return m + m.espelha()


def frente_dos_dois_lados(m):
    """As costas iguais à frente (as costas da lança vieram com um laço e uma lasca grudados)."""
    m = m.gira(90, "y").raspa(lambda x, y: x, False)
    m.p[np.abs(m.p[:, 0]) < 2e-6, 0] = 0
    return (m + m.espelha()).gira(-90, "y")


def entre(m, y0, y1):
    return m.raspa(lambda x, y: np.minimum(y - y0, y1 - y), False)


def limpar(K):
    r = dict(K)
    # espada: a lâmina é o lado direito (o esquerdo tem o véu), a guarda e o pomo são o esquerdo
    e = K["espada"]
    eixo = [(0.0, 0.0), (0.35, 0.0), (0.92, 0.010), (1.0, 0.0105)]
    lam = metade(e, 1, eixo, [(0.0109, 0.985), (0.0205, 0.957), (0.0275, 0.938), (0.0345, 0.912), (0.0405, 0.885), (0.0440, 0.855), (0.0440, 0.700), (0.0437, 0.600), (0.0448, 0.500), (0.0470, 0.458), (0.0525, 0.436), (0.0612, 0.420), (0.0525, 0.404),
                              (0.0463, 0.386), (0.0440, 0.370), (0.0425, 0.355), (0.0470, 0.343), (0.0580, 0.3325), (0.0500, 0.318), (0.0468, 0.305), (0.0490, 0.295), (0.0560, 0.2845)], 0.020)
    baixo = [(0.0560, 0.2850), (0.090, 0.290), (0.108, 0.310), (0.130, 0.310), (0.130, 0.225), (0.1030, 0.2315), (0.0970, 0.2440), (0.0880, 0.2520), (0.0740, 0.2545), (0.0500, 0.2540), (0.0420, 0.2495), (0.0320, 0.2430), (0.0262, 0.2365), (0.0262, 0.2230)]
    r["espada"] = lam + metade(e, -1, [(0, 0), (1, 0)], baixo) + entre(e, 0.0735, 0.2230) + metade(entre(e, -1, 0.0735), -1, [(0, 0), (1, 0)], [(0.06, 0.08), (0.06, -0.01)])
    # montante: o lado esquerdo é o bom; o direito perdeu meia lâmina, e o pomo, um pedaço
    e = K["montante"]
    cima = [(0.0005, 0.999), (0.0205, 0.950), (0.0355, 0.900), (0.0475, 0.853), (0.0438, 0.842), (0.0432, 0.700), (0.0430, 0.615), (0.0445, 0.592), (0.0485, 0.580), (0.0432, 0.568), (0.0403, 0.550), (0.0405, 0.500), (0.0440, 0.472), (0.0520, 0.452),
            (0.0640, 0.440), (0.0530, 0.427), (0.0468, 0.412), (0.0450, 0.398), (0.0470, 0.384), (0.0535, 0.374), (0.0640, 0.366), (0.0530, 0.352), (0.0478, 0.338), (0.0465, 0.322), (0.0600, 0.317), (0.080, 0.36), (0.140, 0.36), (0.140, 0.25), (0.0300, 0.25), (0.0300, 0.2480)]
    r["montante"] = metade(e, -1, [(0, -0.001), (1, 0)], cima, 0.020) + entre(e, 0.0960, 0.2480).raspa(lambda x, y: 0.0188 - x) + metade(entre(e, -1, 0.0960), -1, [(0, -0.002), (0.1, 0.0015)], [(0.06, 0.10), (0.06, -0.01)])
    # lança: a cabeça é o lado esquerdo, o do aço claro, com as meias-luas abertas; as fitas do cabo ficam
    e = K["lanca"]
    cabeca = [(0.0008, 0.9985), (0.0075, 0.975), (0.0145, 0.957), (0.0203, 0.935), (0.0285, 0.900), (0.0330, 0.875), (0.0355, 0.864), (0.0325, 0.852), (0.0313, 0.820), (0.0330, 0.785), (0.0375, 0.765), (0.0430, 0.752), (0.0495, 0.7355),
              (0.0410, 0.7315), (0.0330, 0.7260), (0.0265, 0.7180), (0.0245, 0.7090), (0.0270, 0.6985), (0.0330, 0.6920), (0.0415, 0.6885), (0.0510, 0.6890), (0.0590, 0.6930), (0.0645, 0.7010), (0.0665, 0.7100), (0.0670, 0.7200), (0.0670, 0.7320), (0.0710, 0.7355),
              (0.0780, 0.7200), (0.0855, 0.7060), (0.0903, 0.6850), (0.0905, 0.6720), (0.0875, 0.6550), (0.0795, 0.6340), (0.0675, 0.6135), (0.0645, 0.6165), (0.0635, 0.6320), (0.0595, 0.6450), (0.0525, 0.6525), (0.0430, 0.6550), (0.0320, 0.6540),
              (0.0235, 0.6490), (0.0185, 0.6390), (0.0165, 0.6280), (0.0165, 0.6220)]
    meio = entre(e, 0.1500, 0.6243).tira([(-0.040, 0.590), (-0.12, 0.590), (-0.12, 0.63), (-0.040, 0.63)], [(0.040, 0.590), (0.12, 0.590), (0.12, 0.63), (0.040, 0.63)], [(-0.0245, 0.63), (-0.0245, 0.604), (-0.04, 0.604), (-0.04, 0.63)], [(-0.0165, 0.292), (-0.0165, 0.1495), (-0.04, 0.1495), (-0.04, 0.292)])
    r["lanca"] = metade(frente_dos_dois_lados(entre(e, 0.60, 2)), -1, [(0, 0), (1, 0)], cabeca, 0.020, 0.0013) + meio + metade(entre(e, -1, 0.1500), 1, [(0, 0), (1, 0)], [(0.05, 0.16), (0.05, -0.01)])
    # cetro sombrio: véus entre a orbe e o anel, sobras escuras por fora
    orbe = lambda x, y: np.hypot(x - 0.001, y - 0.786) - 0.0532  # noqa: E731
    e = K["cetro_sombrio"].tira(
        [(0.058, 0.786), (0.072, 0.7835), (0.090, 0.776), (0.108, 0.7685), (0.1115, 0.766), (0.112, 0.756), (0.106, 0.744), (0.098, 0.735), (0.088, 0.7295), (0.079, 0.7283), (0.070, 0.735), (0.066, 0.750), (0.060, 0.775)],
        [(0.140, 0.872), (0.1395, 0.858), (0.1390, 0.840), (0.1392, 0.826), (0.150, 0.8195), (0.175, 0.830), (0.175, 0.872), (0.147, 0.874)], [(0.150, 0.8035), (0.219, 0.7885), (0.23, 0.82), (0.155, 0.82)],
        [(0.0735, 1.02), (0.0740, 0.985), (0.0800, 0.956), (0.0920, 0.929), (0.1060, 0.9125), (0.1170, 0.9090), (0.1300, 0.9115), (0.1500, 0.9175), (0.150, 0.94), (0.11, 1.02)],
        [(0.03, 0.925), (0.0515, 0.930), (0.0560, 0.955), (0.0630, 0.977), (0.0690, 0.993), (0.0715, 1.02), (0.03, 1.02)], dois_lados=True)
    e = e.tira([(0.0015, 0.9510), (0.0060, 0.925), (0.03, 0.925), (0.03, 0.97), (0.0015, 0.97)], [(0.0010, 0.9510), (-0.0050, 0.925), (-0.03, 0.925), (-0.03, 0.97), (0.0010, 0.97)])
    veu = [(0.0070, 0.7350), (0.0100, 0.720), (0.0165, 0.705), (0.0235, 0.6945), (0.0310, 0.6880), (0.0430, 0.6870), (0.0530, 0.6910), (0.0640, 0.7010), (0.070, 0.715), (0.070, 0.752), (0.030, 0.752)]
    fumo = [(0.0140, 0.8680), (0.0090, 0.8530), (0.0050, 0.8380), (0.0120, 0.8250), (0.040, 0.825), (0.040, 0.868)]
    for k in (1, -1):
        for c in (veu, fumo):
            e = e.raspa(lambda x, y: -np.minimum(dentro_de(c, x * k, y), orbe(x, y)))  # noqa: B023
    r["cetro_sombrio"] = e.sem_migalhas()
    # cetro: a orbe veio num hexágono; véus nas quatro bocas de metal
    orbe2 = lambda x, y: np.hypot(x, y - 0.808) - 0.0668  # noqa: E731
    e = K["cetro"].tira(
        [(0.0805, 1.02), (0.0815, 0.988), (0.0845, 0.972), (0.11, 0.975), (0.11, 1.02)],
        [(0.1065, 0.6765), (0.0970, 0.6845), (0.0860, 0.6885), (0.0750, 0.6855), (0.0660, 0.6765), (0.0605, 0.6635), (0.0612, 0.6500), (0.0640, 0.6462), (0.080, 0.648), (0.11, 0.667)],
        [(0.0290, 0.6080), (0.0300, 0.6000), (0.0345, 0.5945), (0.0385, 0.5870), (0.0370, 0.5765), (0.0262, 0.5742), (0.0262, 0.55), (0.0700, 0.55), (0.0735, 0.5620), (0.0725, 0.5710), (0.0735, 0.5850), (0.0710, 0.6000), (0.0655, 0.6110), (0.0570, 0.6170), (0.0450, 0.6182), (0.0350, 0.6155)], dois_lados=True)
    hexa = [(0.0095, 0.7490), (0.0125, 0.7400), (0.0170, 0.7310), (0.0245, 0.7230), (0.0325, 0.7182), (0.0395, 0.7192), (0.0425, 0.7265), (0.0520, 0.7310), (0.077, 0.770), (0.077, 0.840), (0.058, 0.8835), (0.0, 0.8835), (0.0, 0.84)]
    for k in (1, -1):
        e = e.raspa(lambda x, y: -np.minimum(dentro_de(hexa, x * k, y), orbe2(x, y)))  # noqa: B023
    r["cetro"] = e.sem_migalhas()
    # cajado: um canto roxo atrás do cristal, a cola embaixo dele, e lascas escuras soltas pela madeira
    r["cajado"] = K["cajado"].tira(
        [(-0.0120, 1.01), (-0.0110, 0.9970), (-0.0315, 0.9715), (-0.0365, 0.9550), (-0.0405, 0.9250), (-0.0415, 0.9100), (-0.07, 0.91), (-0.07, 1.01)],
        [(0.0430, 0.8930), (0.0375, 0.8740), (0.0300, 0.8655), (0.0335, 0.8580), (0.0342, 0.8450), (0.0362, 0.8380), (0.0385, 0.8250), (0.047, 0.825), (0.05, 0.893)],
        [(0.0310, 0.8665), (0.0120, 0.8505), (0.0060, 0.8440), (0.0190, 0.8450), (0.0240, 0.8580)],
        [(-0.0170, 0.8110), (-0.0060, 0.8055), (0.0000, 0.8000), (0.0060, 0.8055), (0.0115, 0.8100), (0.014, 0.835), (-0.02, 0.835)],
        [(-0.0800, 0.9410), (-0.0880, 0.9300), (-0.0945, 0.9200), (-0.11, 0.913), (-0.115, 0.95), (-0.082, 0.95)],
        [(-0.0275, 0.4230), (-0.0275, 0.3500), (-0.0290, 0.3350), (-0.06, 0.335), (-0.06, 0.423)], [(0.0045, 0.3560), (0.0030, 0.3400), (0.0028, 0.3050), (0.03, 0.305), (0.03, 0.356)],
        [(-0.0258, 0.5350), (-0.0258, 0.4750), (-0.06, 0.475), (-0.06, 0.535)], [(0.0125, 0.5480), (0.0120, 0.5240), (0.03, 0.524), (0.03, 0.548)]).sem_migalhas()
    return r


def do_jogo(nome, malha=0):
    """Uma arma que já existe, no quarto O da folha, e a pintura dela."""
    b = open(os.path.join(PASTA, nome + ".glb"), "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g, bruto = json.loads(b[20:20 + n]), b[28 + n:]

    def acc(i):
        a, k = g["accessors"][i], {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[g["accessors"][i]["type"]]
        bv = g["bufferViews"][a["bufferView"]]
        return np.frombuffer(bruto, {5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]], a["count"] * k, bv.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(a["count"], k)
    p = g["meshes"][malha]["primitives"][0]
    ix = acc(p["indices"]).reshape(-1, 3).astype(int)
    im = None
    if g.get("images"):
        bv = g["bufferViews"][g["images"][0]["bufferView"]]
        im = Image.open(io.BytesIO(bruto[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB")
    return Malha(acc(p["attributes"]["POSITION"]), ix, na_folha(acc(p["attributes"]["TEXCOORD_0"])[ix], "O"), acc(p["attributes"]["NORMAL"])[ix]), im


def escurecer(im, claro=1.0):
    """A pintura de uma arma do jogo no metal sombrio: cinza vira aço, madeira e couro vira couro escuro, o que brilha
    colorido vira roxo aceso."""
    c = np.asarray(im.resize((L, L), Image.LANCZOS)).astype(np.float32) / 255
    y = c @ np.array([0.3, 0.55, 0.15], np.float32)
    mx, mn = c.max(2), c.min(2)
    sat = (mx - mn) / np.maximum(mx, 0.02)
    aceso = suave(0.62, 0.80, mx) * suave(0.55, 0.75, sat)
    couro = suave(0.30, 0.45, sat) * (c[..., 0] > c[..., 2]) * (1 - aceso)
    t = np.clip((y / max(np.percentile(y, 97), 0.05)) ** 0.9 * 0.86 * claro, 0.03, 0.97)
    r = rampa("aco_sombra", t)
    for m, k in ((couro, "correia"), (aceso, "cristal_roxo")):
        r = r * (1 - m[..., None]) + rampa(k, np.clip(t * (0.85 if k == "correia" else 1.1), 0.03, 0.97)) * m[..., None]
    return Image.fromarray((np.clip(r, 0, 1) * 255).astype(np.uint8))


# ------------------------------------------------------------------ receitas


def cabo_longo(K, alto, grosso=1.0):
    """A haste da lança, sem a cabeça, com `alto` de comprimento."""
    return K["lanca"].corta(lambda x, y, z: y < 0.605).leva(lambda x, y, z: (x * grosso, y / 0.605 * alto, z * grosso))


def cetro_longo(K):
    """O cetro sombrio numa haste de duas mãos."""
    c = K["cetro_sombrio"].corta(lambda x, y, z: y > 0.45).leva(lambda x, y, z: (x * 0.70, 0.62 + (y - 0.45) * 0.69, z * 0.70))
    return cabo_longo(K, 0.66, 1.0) + c


def pedra(K):
    """A pedra rachada da prancha, lascada em facetas."""
    rng = np.random.default_rng(4)
    a, b = np.linspace(0, 2 * np.pi, 13), np.linspace(0, np.pi, 8)
    r = np.repeat(1 + rng.uniform(-0.07, 0.07, (8, 1)), 13, 1) + rng.uniform(-0.05, 0.05, (8, 13))
    r[:, -1], r[0], r[-1] = r[:, 0], 1, 1
    X = np.stack([np.sin(b)[:, None] * np.cos(a) * r, np.cos(b)[:, None] * r, np.sin(b)[:, None] * np.sin(a) * r], -1)
    return virada_para_fora(grade(X * 0.5, em(BOLA, 0.5 + X[..., 0] * 0.42, 0.5 - X[..., 1] * 0.42)))


def receitas(K):
    """nome -> (malha, triângulos, altura da mão). Sem altura da mão: entra no lugar da peça antiga, do mesmo tamanho."""
    return {
        "espada": lambda: (K["espada"], 5500, 0.16), "montante": lambda: (K["montante"], 6000, 0.19), "lanca": lambda: (K["lanca"], 6000, 0.30),
        "cajado": lambda: (K["cajado"], 6500, 0.50), "cetro": lambda: (K["cetro"], 6500, 0.24), "cetro_sombrio": lambda: (K["cetro_sombrio"], 6500, 0.27),
        "cetro_longo": lambda: (cetro_longo(K), 6500, 0.24),
        "pedra": lambda: (pedra(K), 700, None),
    }


def previa(m, folha, lado=700, vistas=((0, 0), (90, 0), (35, 25))):
    """Desenho sem jogo: pontos sorteados nos triângulos, com a pintura e uma luz."""
    a, b, c = (m.p[m.ix[:, k]] for k in range(3))
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    rng = np.random.default_rng(1)
    t = rng.choice(len(area), 3000000, p=area / area.sum())
    w = rng.dirichlet((1, 1, 1), len(t)).astype(np.float32)
    P = np.einsum("tc,tcd->td", w, m.p[m.ix[t]])
    N = np.einsum("tc,tcd->td", w, m.n[t])
    T = np.einsum("tc,tcd->td", w, m.uv[t])
    cor = folha[(T[:, 1] * folha.shape[0]).astype(int).clip(0, folha.shape[0] - 1), (T[:, 0] * folha.shape[1]).astype(int).clip(0, folha.shape[1] - 1)] / 255.0
    P = P - (m.p.min(0) + m.p.max(0)) / 2
    k = lado * 0.94 / np.ptp(m.p, 0).max()
    r = []
    for g, h in vistas:
        g, h = np.radians(g), np.radians(h)
        R = np.array([[1, 0, 0], [0, np.cos(h), -np.sin(h)], [0, np.sin(h), np.cos(h)]]) @ np.array([[np.cos(g), 0, np.sin(g)], [0, 1, 0], [-np.sin(g), 0, np.cos(g)]])
        q, n = P @ R.T, N @ R.T
        v = n[:, 2] > 0
        q, n, cc = q[v], n[v], cor[v]
        o = np.argsort(q[:, 2])
        im = np.full((lado, lado, 3), 0.80, np.float32)
        z = np.full((lado, lado), -9.0)
        i, j = (lado / 2 - q[o, 1] * k).astype(int).clip(0, lado - 1), (lado / 2 + q[o, 0] * k).astype(int).clip(0, lado - 1)
        luz = 0.55 + 0.75 * np.clip(n[o] @ np.array([-0.35, 0.55, 0.76]), 0, 1)
        im[i, j] = np.clip(cc[o] * luz[:, None] * 1.35, 0, 1)
        del z
        r.append((im * 255).astype(np.uint8))
    return np.concatenate(r, 1)


def acender(arq, nome):
    """conjuntos/arma_sombria__<nome>_brilho.jpg: só o que é cristal ou runa, com a cor dele, no escuro (a emissão)."""
    b = open(arq, "rb").read()
    n = struct.unpack("<I", b[12:16])[0]
    g, bruto = json.loads(b[20:20 + n]), b[28 + n:]
    t = g["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    bv = g["bufferViews"][g["images"][g["textures"][t]["source"]]["bufferView"]]
    im = Image.open(io.BytesIO(bruto[bv.get("byteOffset", 0):bv.get("byteOffset", 0) + bv["byteLength"]])).convert("RGB")
    c = np.asarray(im.resize((512, 512), Image.BOX)).astype(np.float32) / 255
    mx, mn = c.max(2), c.min(2)
    k = suave(0.36, 0.58, (mx - mn) / np.maximum(mx, 0.02)) * suave(0.50, 0.78, mx) * (c[..., 2] >= c[..., 1])
    k = np.maximum(k, suave(0.62, 0.8, mx) * suave(0.10, 0.18, c[..., 0] - c[..., 1]) * (c[..., 2] > 0.7))  # o miolo quase branco
    Image.fromarray((np.clip(c * k[..., None], 0, 1) * 255).astype(np.uint8)).save(os.path.join(SAIDA, "arma_sombria__%s_brilho.jpg" % nome), quality=85)


def main():
    global PRANCHA
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    ver = next((a[6:] for a in sys.argv if a.startswith("--ver=")), "")
    PRANCHA = open(args[4], "rb").read()
    K = limpar(dos_kits(args))
    folha = Image.new("RGB", (2 * L, 2 * L))
    for q, im in (("A", Image.open(args[1]).convert("RGB")), ("B", Image.open(args[3]).convert("RGB")), ("X", folha_x(Image.open(args[4]).convert("RGB")))):
        folha.paste(im.resize((L, L)), (QUARTO[q][0] * L, QUARTO[q][1] * L))
    folha.paste(escurecer(do_jogo("arm_punhos_rocha")[1], 0.52), (L, L))
    with tempfile.TemporaryDirectory() as tmp:
        nucleo = None if ver else compilar(tmp)
        for nome, fazer in receitas(K).items():
            if args[5:] and nome not in args[5:]:
                continue
            m, tris, mao = fazer()
            bruto = m.p.min(0), m.p.max(0)
            alto = np.ptp(m.p, 0)[1]
            m = m.move(*-np.array([(bruto[0][0] + bruto[1][0]) / 2, bruto[0][1], (bruto[0][2] + bruto[1][2]) / 2]))
            m = Malha(m.p / alto, m.ix, m.uv, m.n)
            onde = "mão em x = %.4f" % np.median(m.p[np.abs(m.p[:, 1] - mao) < 0.02][:, 0]) if mao else "comprimento %.4f, origem em y = %.4f, x = %.4f" % (alto, -bruto[0][1], (bruto[0][0] + bruto[1][0]) / 2)
            print("%s: %d triângulos, caixa %s; %s" % (nome, len(m.ix), np.round(np.ptp(m.p, 0), 3), onde), flush=True)
            if ver:
                Image.fromarray(previa(m, np.asarray(folha))).save(os.path.join(ver, nome + ".png"))
                continue
            c, jx = np.unique(np.hstack([m.ix.reshape(-1, 1), np.round(m.uv.reshape(-1, 2), 6), np.round(m.n.reshape(-1, 3), 3)]), axis=0, return_inverse=True)
            r = passar(m.p[c[:, 0].astype(int)], c[:, 3:6], c[:, 1:3], jx.astype("<i4").reshape(-1, 3), folha, None, ["tris=%d" % tris] + AJUSTES, nucleo, tmp)
            g = Glb()
            g.malha("arm_sombrio_" + nome, "arm_sombrio_" + nome, "", *r[:4], False)
            arq = os.path.join(PASTA, "arm_sombrio_%s.glb" % nome)
            g.gravar(arq)
            acender(arq, nome)
            print("   %s, %d KB" % (r[4], os.path.getsize(arq) // 1024), flush=True)


if __name__ == "__main__":
    main()
