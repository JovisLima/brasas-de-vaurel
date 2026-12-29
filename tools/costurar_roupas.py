#!/usr/bin/env python3
"""Corta, veste e pinta as roupas de tecido das classes (scripts/visuais.gd, "panos").

Cada peça é um pano de verdade: uma grade com a medida do corte (roda, comprimento, franzido) que cai no corpo do
personagem com gravidade, dobra e encosta na pele e nas peças de baixo. O que sobra de pano vira prega. Depois cada ponto
ganha os ossos: a saia segue coxa e canela, o resto copia a pele que está debaixo, alisado para o pano não quebrar.

Uso: python3 tools/costurar_roupas.py [classe ...] [--so-pintura]
Saída: .godot/costura/<corpo>__<id>.json (a malha, que tests/assar_visuais.tscn grava em tripo/pele/) e
       assets/modelos/tripo/conjuntos/<id>__enfeites.jpg (a pintura dos panos).
A pintura do corpo (camisa, calça, sapato) sai de tools/pintar_roupas.py <id>, e a dos kits, de pintar_conjuntos.py <id>.
"""
import json
import os
import sys
from multiprocessing import Pool

os.environ.setdefault('OPENBLAS_NUM_THREADS', '1')  # antes do numpy: já roda um processo por corpo

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pintar_roupas as R  # noqa: E402
from pintar_conjuntos import SAIDA, pinceladas, rampa, suave  # noqa: E402

COSTURA = os.path.join(R.RAIZ, '..', '..', '..', '.godot', 'costura')
LADO = 1024
# Onde cada peça fica na pintura: [u0, u1, v0, v1].
LUGAR = {'saia': (0, 1, 0.0, 0.34), 'manta': (0, 1, 0.35, 0.51), 'manga': (0, 0.32, 0.52, 0.66), 'blusa': (0.34, 0.66, 0.52, 0.66),
         'colete': (0.68, 1, 0.52, 0.66), 'cabeca': (0, 1, 0.67, 0.80), 'painel': (0.0, 0.42, 0.81, 0.995), 'tira': (0.44, 0.62, 0.81, 0.995),
         'metal': (0.66, 0.75, 0.82, 0.98), 'couro': (0.78, 0.87, 0.82, 0.98), 'corda': (0.90, 0.98, 0.82, 0.89), 'beira': (0.90, 0.98, 0.91, 0.98)}
DEITADO = ('painel', 'tira')  # o comprimento do pano corre na horizontal da pintura


# ------------------------------------------------------------------ corpo
class Corpo:
    def __init__(self, arq):
        c = R.ler_glb(os.path.join(R.RAIZ, arq + '.glb'))
        self.P, self.N, self.nomes, self.J = c['P'].astype(np.float64), c['N'].astype(np.float64), c['nomes'], c['juntas']
        self.N /= np.maximum(np.linalg.norm(self.N, axis=1, keepdims=True), 1e-6)
        self.dom = np.array([c['nomes'][i] for i in c['dom']])
        self.peso = np.zeros((len(self.P), len(self.nomes)), np.float32)
        for k in range(4):
            np.add.at(self.peso, (np.arange(len(self.P)), c['J'][:, k]), c['W'][:, k])

    def de(self, *ossos):
        return np.isin(self.dom, ossos)


TRONCO = ('Hips', 'Spine', 'Spine1', 'Spine2')
BRACO_E, BRACO_D = ('LeftArm', 'LeftForeArm'), ('RightArm', 'RightForeArm')
PERNAS = ('LeftUpLeg', 'RightUpLeg', 'LeftLeg', 'RightLeg')


def anel(c, y, ossos, lados, folga, alto=0.025):
    """A volta do corpo na altura `y`, vista de cima: [lados, 3], de frente para a esquerda."""
    m = c.de(*ossos) & (np.abs(c.P[:, 1] - y) < alto)
    cz = (c.P[m, 2].min() + c.P[m, 2].max()) / 2
    a = 2 * np.pi * np.arange(lados) / lados
    d = np.stack([np.sin(a), np.cos(a)], 1)
    r = ((c.P[m][:, [0, 2]] - [0, cz]) @ d.T).max(0) + folga
    return np.stack([d[:, 0] * r, np.full(lados, y), cz + d[:, 1] * r], 1)


# ------------------------------------------------------------------ pano
def cair(X, larg, alt, fecha, preso, solidos, passos=170, dobra=0.12, g=9.8, rigor=6):
    """Deixa a grade X [linhas, colunas, 3] cair. `larg` e `alt`: a medida do pano entre vizinhos, em cada ponto.
    `preso`: onde ele não se mexe. `solidos`: [(pontos, normais, folga)]."""
    X = X.copy()
    fixo = X[preso].copy()
    ant = X.copy()
    nl, nc = X.shape[:2]
    dt = 1 / 60
    pares = []
    solto = (~preso).astype(np.float64)

    def junta(a, b, r, k):
        ia, ib = (np.ravel_multi_index(q, (nl, nc)) for q in (a, b))
        wa, wb = solto.ravel()[ia], solto.ravel()[ib]
        s = np.maximum(wa + wb, 1e-9)
        pares.append((ia, ib, r, k * wa / s, k * wb / s))

    L, C = np.mgrid[0:nl, 0:nc]
    for passo_c, k in ((1, 1.0), (2, dobra)):
        fim = nc if fecha else nc - passo_c
        for par in range(2 * passo_c if passo_c > 1 else 2):
            m = (C < fim) & ((C // passo_c) % 2 == par % 2) if passo_c == 1 else (C < fim) & (C % 4 == par)
            a = (L[m], C[m])
            b = (L[m], (C[m] + passo_c) % nc)
            junta(a, b, larg[a] * passo_c, k)
    for passo_l, k in ((1, 1.0), (2, dobra)):
        for par in range(2 * passo_l):
            m = (L < nl - passo_l) & (L % (2 * passo_l) == par)
            a = (L[m], C[m])
            junta(a, (L[m] + passo_l, C[m]), alt[a] * passo_l, k)
    for dc in (1, -1):
        for par in range(2):
            m = (L < nl - 1) & (L % 2 == par)
            if not fecha:
                m &= (C + dc >= 0) & (C + dc < nc)
            a = (L[m], C[m])
            b = (L[m] + 1, (C[m] + dc) % nc)
            junta(a, b, np.hypot((larg[a] + larg[b]) / 2, alt[a]), 0.35)
    viz = None
    for p in range(passos):
        v = (X - ant) * 0.965
        ant = X.copy()
        X = X + v
        X[..., 1] -= g * dt * dt
        X[preso] = fixo
        F = X.reshape(-1, 3)
        for _ in range(rigor):
            for a, b, r, ka, kb in pares:
                # cada ponto aparece uma vez só em cada lado
                pa, pb = F.take(a, 0), F.take(b, 0)
                d = pb - pa
                n = np.sqrt(np.einsum('ij,ij->i', d, d)) + 1e-9
                e = (n - r) / n
                F[a] = pa + d * (e * ka)[:, None]
                F[b] = pb - d * (e * kb)[:, None]
        if p % 6 == 0:
            viz = [perto(X.reshape(-1, 3), s[0]) for s in solidos]
        F = X.reshape(-1, 3)
        A = ant.reshape(-1, 3)
        for (sp, sn, folga), i in zip(solidos, viz):
            d = ((F - sp[i]) * sn[i]).sum(1)
            longe = np.linalg.norm(F - sp[i], axis=1)
            bate = (d < folga) & (longe < 0.16)
            F[bate] += sn[i][bate] * (folga - d[bate])[:, None]
            A[bate] += (F[bate] - A[bate]) * 0.45
        X = F.reshape(X.shape)
        X[preso] = fixo
    return X


def perto(a, b, n=1):
    """Índice do ponto de b mais perto de cada um de a (ou os n mais perto)."""
    fora = []
    bb = (b * b).sum(1).astype(np.float32)
    bf = b.astype(np.float32)
    for i in range(0, len(a), 1500):
        d = bb - 2 * a[i:i + 1500].astype(np.float32) @ bf.T
        fora.append(d.argmin(1) if n == 1 else np.argpartition(d, n, 1)[:, :n])
    return np.concatenate(fora)


def normais(X, fecha):
    c = np.concatenate([X[:, -1:], X, X[:, :1]], 1) if fecha else np.concatenate([2 * X[:, :1] - X[:, 1:2], X, 2 * X[:, -1:] - X[:, -2:-1]], 1)
    dc = c[:, 2:] - c[:, :-2]
    dl = np.gradient(X, axis=0)
    n = np.cross(dl, dc)
    return n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9)


def alisar(A, fecha, vezes, segura=None):
    """Média com os vizinhos da grade. `segura`: onde fica como está."""
    B = A.copy()
    for _ in range(vezes):
        c = np.concatenate([B[:, -1:], B, B[:, :1]], 1) if fecha else np.concatenate([B[:, :1], B, B[:, -1:]], 1)
        s = c[:, 2:] + c[:, :-2]
        l = np.concatenate([B[:1], B, B[-1:]], 0)
        B = (B * 2 + s + l[2:] + l[:-2]) / 6
        if segura is not None:
            B[segura] = A[segura]
    return B


# ------------------------------------------------------------------ ossos
def pesos_da_pele(c, X, fecha, ossos, vezes=14):
    F = X.reshape(-1, 3)
    m = np.flatnonzero(c.de(*ossos))
    i = perto(F, c.P[m], 10)
    d = np.linalg.norm(F[:, None] - c.P[m][i], axis=2)
    w = 1 / (d + 0.01) ** 2
    p = (c.peso[m][i] * w[..., None]).sum(1) / w.sum(1)[:, None]
    return alisar(p.reshape(X.shape[:2] + (-1,)), fecha, vezes)


def pesos_da_saia(c, X, segue=0.92):
    """Quadril em cima; dali para baixo a frente vai com a coxa e as costas com a canela, que é quem empurra o pano."""
    W = np.zeros(X.shape[:2] + (len(c.nomes),), np.float32)
    q, j = c.J['LeftUpLeg'], c.J['LeftLeg']
    y, x, z = X[..., 1], X[..., 0], X[..., 2] - q[2]
    coxa = segue * (1 - suave(q[1] - 0.24, q[1] + 0.05, y))
    esq = suave(-0.13, 0.13, x)
    tras = 1 - suave(-0.12, 0.10, z)
    canela = (1 - suave(j[1] - 0.20, j[1] + 0.16, y)) * (0.18 + 0.78 * tras)
    n = c.nomes.index
    W[..., n('Hips')] = 1 - coxa
    for lado, k in (('Left', esq), ('Right', 1 - esq)):
        W[..., n(lado + 'UpLeg')] = coxa * k * (1 - canela)
        W[..., n(lado + 'Leg')] = coxa * k * canela
    return W


# ------------------------------------------------------------------ peças
class Peca:
    """Malha pronta: pontos, uv, tom (cor do vértice), pesos e triângulos."""

    def __init__(self, nome, P, UV, tom, W, F):
        self.nome, self.P, self.UV, self.tom, self.W, self.F = nome, P, UV, tom, W, F


def de_grade(nome, X, W, fecha, lugar, barra=0.007, u=None, v=None, grosso=True, nome_sup='roupa', escuro=0.55):
    """Fecha a grade numa malha: bainha com espessura na beira de baixo e o claro-escuro das pregas no vértice."""
    N = normais(X, fecha)
    c = np.concatenate([X[:, -1:], X, X[:, :1]], 1) if fecha else np.concatenate([X[:, :1], X, X[:, -1:]], 1)
    funda = ((c[:, 2:] + c[:, :-2]) / 2 - X)
    funda = (funda * N).sum(2)
    larg = np.linalg.norm(c[:, 2:] - c[:, :-2], axis=2).mean() / 2
    funda = alisar(funda[..., None], fecha, 1)[..., 0]
    tom = np.clip(0.93 - 3.2 * funda / larg, escuro, 1.12)
    nl, nc = X.shape[:2]
    if v is None:
        v = np.repeat(np.linspace(0, 1, nl)[:, None], nc, 1)
    if u is None:
        u = np.repeat((np.arange(nc) / (nc if fecha else nc - 1))[None], nl, 0)
    if grosso:  # a bainha: vira para fora e volta por dentro
        X = np.concatenate([X, X[-1:] + N[-1:] * barra * 0.2 + [0, -barra * 0.6, 0], X[-1:] - N[-1:] * barra, X[-2:-1] - N[-2:-1] * barra], 0)
        W = np.concatenate([W, W[-1:], W[-1:], W[-2:-1]], 0)
        tom = np.concatenate([tom, tom[-1:], tom[-1:] * 0.5, tom[-1:] * 0.4], 0)
        v = np.concatenate([v, v[-1:], v[-1:] - 0.01, v[-1:] - 0.06], 0)
        u = np.concatenate([u, u[-1:], u[-1:], u[-1:]], 0)
        nl += 3
    if fecha:
        X, W, tom, v = (np.concatenate([a, a[:, :1]], 1) for a in (X, W, tom, v))
        u = np.concatenate([u, np.ones_like(u[:, :1])], 1)
        nc += 1
    u0, u1, v0, v1 = LUGAR[lugar]
    if lugar in DEITADO:
        u, v = v, u
    UV = np.stack([u0 + (u1 - u0) * (np.clip(u, 0.004, 0.996) if lugar in DEITADO else u), v0 + (v1 - v0) * np.clip(v, 0.004, 0.996)], -1)
    a = (np.arange(nl - 1)[:, None] * nc + np.arange(nc - 1)[None]).ravel()
    F = np.concatenate([np.stack([a, a + nc, a + 1], 1), np.stack([a + 1, a + nc, a + nc + 1], 1)])
    return Peca(nome_sup, X.reshape(-1, 3), UV.reshape(-1, 2), tom.ravel(), W.reshape(nl * nc, -1), F)


def tubo(caminho, raio, W, lugar, voltas=6, tom=1.0, corda=0.0, fecha=False, nome_sup='roupa'):
    """Corda ou cordão ao longo de `caminho` [n, 3]. `corda`: torcida, em gomos."""
    n = len(caminho)
    ant = np.roll(caminho, 1, 0) if fecha else np.concatenate([caminho[:1], caminho[:-1]])
    dep = np.roll(caminho, -1, 0) if fecha else np.concatenate([caminho[1:], caminho[-1:]])
    t = dep - ant
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    ref = np.where(np.abs(t[:, 1:2]) > 0.8, [[0, 0, 1.0]], [[0, 1.0, 0]])
    x = np.cross(ref, t)
    x /= np.linalg.norm(x, axis=1, keepdims=True)
    y = np.cross(t, x)
    r = np.broadcast_to(np.asarray(raio, float), (n,))
    linhas = []
    for k in range(voltas + 1):
        a = 2 * np.pi * k / voltas
        rr = r * (1 + corda * np.cos(2 * a + np.arange(n) * 2.1))
        linhas.append(caminho + x * (np.cos(a) * rr)[:, None] + y * (np.sin(a) * rr)[:, None])
    X = np.stack(linhas, 1)
    if fecha:
        X = np.concatenate([X, X[:1]], 0)
        W = np.concatenate([W, W[:1]], 0)
        n += 1
    u0, u1, v0, v1 = LUGAR[lugar]
    comp = np.arange(n) / max(n - 1, 1)
    UV = np.stack([np.broadcast_to(u0 + (u1 - u0) * np.arange(voltas + 1) / voltas, (n, voltas + 1)),
                   np.broadcast_to((v0 + (v1 - v0) * (comp * (4 if fecha else 1) % 1.0))[:, None], (n, voltas + 1))], -1)
    nc = voltas + 1
    a = (np.arange(n - 1)[:, None] * nc + np.arange(nc - 1)[None]).ravel()
    F = np.concatenate([np.stack([a, a + 1, a + nc], 1), np.stack([a + 1, a + nc + 1, a + nc], 1)])
    tons = np.full((n, nc), tom) * (0.92 + 0.16 * np.sin(np.arange(n) * 2.1)[:, None] * (corda > 0))
    return Peca(nome_sup, X.reshape(-1, 3), UV.reshape(-1, 2), tons.ravel(), np.repeat(W[:, None], nc, 1).reshape(n * nc, -1), F)


def sininho(p, w, alto, lados=8):
    """Um sino pendurado em `p`, com o badalo."""
    perfil = [(0.0, 0.10), (-0.04, 0.12), (-0.12, 0.30), (-0.45, 0.40), (-0.74, 0.50), (-0.90, 0.70), (-1.0, 0.70), (-0.97, 0.56), (-0.6, 0.30)]
    a = 2 * np.pi * np.arange(lados + 1) / lados
    X = np.stack([np.stack([p[0] + np.sin(a) * r * alto * 0.78, np.full(lados + 1, p[1] + y * alto), p[2] + np.cos(a) * r * alto * 0.78], 1) for y, r in perfil])
    nl, nc = X.shape[:2]
    u0, u1, v0, v1 = LUGAR['metal']
    UV = np.stack([np.broadcast_to(u0 + (u1 - u0) * np.arange(nc) / lados, (nl, nc)), np.broadcast_to(np.linspace(v0, v1, nl)[:, None], (nl, nc))], -1)
    tom = np.repeat(np.array([0.8, 0.9, 1.05, 0.98, 0.92, 1.12, 0.9, 0.4, 0.25])[:, None], nc, 1)
    b = (np.arange(nl - 1)[:, None] * nc + np.arange(nc - 1)[None]).ravel()
    F = np.concatenate([np.stack([b, b + nc, b + 1], 1), np.stack([b + 1, b + nc, b + nc + 1], 1)])
    return Peca('roupa', X.reshape(-1, 3), UV.reshape(-1, 2), tom.ravel(), np.repeat(w[None], nl * nc, 0), F)


class Alfaiate:
    """Costura uma roupa num corpo. Cada peça nova encosta na pele e nas que já estão vestidas."""

    def __init__(self, corpo):
        self.c = corpo
        self.solidos = []
        self.tronco = []
        self.pecas = []
        self.grades = {}

    def _solidos(self, ossos, folga, entre=0.007):
        m = self.c.de(*ossos) if ossos else np.ones(len(self.c.P), bool)
        return [(self.c.P[m], self.c.N[m], folga)] + [(p, n, entre) for p, n in self.solidos]

    def _guarda(self, nome, X, W, fecha, lugar, solido=True, **k):
        N = normais(X, fecha)
        if solido:
            self.solidos.append((X.reshape(-1, 3), N.reshape(-1, 3)))
            if not nome.startswith('manga'):  # o braço fica fora da volta do cinto
                self.tronco.append(X.reshape(-1, 3))
        self.grades[nome] = (X, N, W)
        self.pecas.append(de_grade(nome, X, W, fecha, lugar, **k))

    def saia(self, y0, y1, roda, franze=1.2, colunas=64, linhas=24, nome='saia', bico=0.0, folga=0.010):
        """Da cintura (y0) até y1; `roda`: a volta da barra em metros; `franze`: pano a mais na cintura."""
        c = self.c
        topo = anel(c, y0, TRONCO, colunas, folga + 0.004)
        volta = np.linalg.norm(np.roll(topo, -1, 0) - topo, axis=1).sum()
        f = np.linspace(0, 1, linhas)[:, None]
        meio = topo.mean(0)
        abre = lambda t: (volta * (1 - t) + roda * t) / volta * np.minimum(1.0, 0.55 + 0.45)  # noqa: E731
        X = np.zeros((linhas, colunas, 3))
        for i in range(linhas):
            t = f[i, 0]
            k = 1 + (abre(t) - 1) * 0.72
            X[i] = meio + (topo - meio) * [k, 1, k]
            X[i, :, 1] = y0 + (y1 - y0) * t
            # começa já com as pregas: sem isso o pano a mais estica para os lados
            a = 2 * np.pi * np.arange(colunas) / colunas
            onda = np.cos(a * 11 + 0.7 * np.sin(a * 2)) * 0.016 * min(1.0, t * 2.2 + 0.15)
            X[i] += np.stack([np.sin(a), a * 0, np.cos(a)], 1) * onda[:, None]
        larg = np.repeat((volta * franze * (1 - f) + max(roda, volta * franze) * f) / colunas, colunas, 1)
        ang = 2 * np.pi * np.arange(colunas) / colunas
        comp = (y0 - y1) * (1.02 + bico * np.cos(ang)[None])
        alt = np.repeat(comp / (linhas - 1), linhas, 0)
        preso = np.zeros((linhas, colunas), bool)
        preso[0] = True
        X = cair(X, larg, alt, True, preso, self._solidos(TRONCO + PERNAS, folga))
        self._guarda(nome, X, pesos_da_saia(c, X), True, 'saia')
        return X

    def blusa(self, y0, y1, sobra=1.12, roda=1.18, colunas=48, linhas=10):
        """O pano do tronco, do peito à cintura, com sobra que cai por cima do cinto."""
        c = self.c
        A, B = anel(c, y0, TRONCO, colunas, 0.012), anel(c, y1, TRONCO, colunas, 0.012)
        t = np.linspace(0, 1, linhas)[:, None, None]
        X = A * (1 - t) + B * t
        meio = X.mean(1, keepdims=True)
        X = meio + (X - meio) * (1 + 0.10 * np.sin(np.pi * t))
        volta = np.linalg.norm(np.roll(X, -1, 1) - X, axis=2).sum(1) / colunas
        larg = np.repeat(volta[:, None] * (1 + (roda - 1) * np.sin(np.pi * t[:, :, 0])), colunas, 1)
        alt = np.full((linhas, colunas), (y0 - y1) * sobra / (linhas - 1))
        preso = np.zeros((linhas, colunas), bool)
        preso[[0, -1]] = True
        X = cair(X, larg, alt, True, preso, self._solidos(TRONCO, 0.010), passos=90)
        self._guarda('blusa', X, pesos_da_pele(c, X, True, TRONCO, 6), True, 'blusa', grosso=False)

    def mangas(self, t0, t1, volta0, volta1, sobra=1.04, colunas=20, linhas=16, curva=1.6):
        """Tubo do ombro (t=0) ao pulso (1); `volta0`/`volta1`: a boca de cima e a de baixo, em metros."""
        c = self.c
        for lado in ('Left', 'Right'):
            om, co, pu = c.J[lado + 'Arm'], c.J[lado + 'ForeArm'], c.J[lado + 'Hand']
            total = np.linalg.norm(co - om) + np.linalg.norm(pu - co)
            cot = np.linalg.norm(co - om) / total
            ts = np.linspace(t0, t1, linhas)
            eixo = np.array([om + (co - om) * (t / cot) if t < cot else co + (pu - co) * ((t - cot) / (1 - cot)) for t in ts])
            eixo = alisar(eixo[:, None], False, 2)[:, 0]
            rumo = np.gradient(eixo, axis=0)
            rumo /= np.linalg.norm(rumo, axis=1, keepdims=True)
            x = np.cross(rumo, [0, 0, 1.0])
            x /= np.linalg.norm(x, axis=1, keepdims=True)
            z = np.cross(x, rumo)
            a = 2 * np.pi * np.arange(colunas) / colunas
            f = ((ts - t0) / (t1 - t0)) ** curva
            volta = volta0 * (1 - f) + volta1 * f
            r = volta / (2 * np.pi)
            X = eixo[:, None] + (x[:, None] * np.cos(a)[None, :, None] + z[:, None] * np.sin(a)[None, :, None]) * r[:, None, None]
            if (normais(X, True) * (X - eixo[:, None])).sum() < 0:  # do avesso
                X = X[:, ::-1]
            larg = np.repeat(volta[:, None] / colunas, colunas, 1)
            alt = np.full((linhas, colunas), total * (t1 - t0) * sobra / (linhas - 1))
            preso = np.zeros((linhas, colunas), bool)
            preso[0] = True
            X = cair(X, larg, alt, True, preso, [(c.P[m], c.N[m], 0.017) for m in [c.de(lado + 'Arm', lado + 'ForeArm', lado + 'Shoulder')]], passos=100, dobra=0.3)
            self._guarda('manga' + lado, X, pesos_da_pele(c, X, True, (lado + 'Arm', lado + 'ForeArm', lado + 'Shoulder'), 5), True, 'manga')

    def manta(self, comp, roda, colunas=64, linhas=14, gola=0.012, y_gola=None, abre=0.0, nome='manta', ponta=None, folga=0.012):
        """Pelerine, xale ou poncho: do pescoço para baixo, por cima dos ombros. `comp`: função do ângulo (0 = frente) ou
        número; `abre`: meia abertura da frente, em radianos (0 = fechada)."""
        c = self.c
        y = y_gola or c.J['Neck'][1] + 0.030
        aro = anel(c, y, ('Neck', 'Head'), 256, gola, 0.03)
        ang = (2 * np.pi * np.arange(colunas) / colunas) if abre == 0 else np.linspace(abre, 2 * np.pi - abre, colunas)
        idx = ang / (2 * np.pi) * 256
        i0 = np.floor(idx).astype(int) % 256
        topo = aro[i0] + (aro[(i0 + 1) % 256] - aro[i0]) * (idx % 1)[:, None]
        L = np.array([comp(a) if callable(comp) else comp for a in ang])
        t = np.linspace(0, 1, linhas)[:, None]
        dirs = np.stack([np.sin(ang), np.zeros(colunas), np.cos(ang)], 1)
        X = topo[None] + dirs[None] * (t * L)[..., None] * 0.94
        X[..., 1] += -0.33 * t * L + 0.02 * np.minimum(t * 6, 1)
        meia = np.linalg.norm(topo[1:] - topo[:-1], axis=1).mean()
        larg = np.repeat(meia * (1 - t) + roda / colunas * t, colunas, 1)
        alt = np.repeat((L / (linhas - 1))[None], linhas, 0)
        preso = np.zeros((linhas, colunas), bool)
        preso[0] = True
        ossos = TRONCO + BRACO_E + BRACO_D + ('LeftShoulder', 'RightShoulder', 'Neck')
        X = cair(X, larg, alt, abre == 0, preso, self._solidos(ossos, folga), dobra=0.15)
        W = pesos_da_pele(c, X, abre == 0, TRONCO + ('LeftArm', 'RightArm', 'LeftShoulder', 'RightShoulder', 'Neck'), 16)
        self._guarda(nome, X, W, abre == 0, 'manta')
        return X

    def volta_da_cabeca(self, y, ang):
        """Raio da cabeça (a envoltória, sem os vãos) na altura `y`, visto do eixo dela, em cada ângulo (0 = frente)."""
        c = self.c
        m = c.de('Head', 'HeadTop_End', 'Neck') & (np.abs(c.P[:, 1] - np.clip(y, 1.58, 1.885)) < 0.022)
        d = np.stack([np.sin(ang), np.cos(ang)], 1)
        return ((c.P[m][:, [0, 2]] - [0, self.eixo]) @ d.T).max(0)

    def capuz(self, fundo=0.03, bico=0.05, larga=0.030, colunas=40, linhas=30, base=0.10, rosto=(0.112, 1.700, 0.146), rolo=0.011):
        """Capuz solto na cabeça, que cai pela nuca e abre na gola. `rosto`: meia largura, altura do meio e meia altura da
        abertura; `fundo`: quanto a beira passa da testa; `bico`: a ponta atrás; `base`: quanto a barra abre sobre os ombros."""
        c = self.c
        self.eixo = eixo = c.J['Head'][2] + 0.03
        alto = c.P[:, 1].max() + 0.030
        baixo = c.J['Neck'][1] + 0.012
        s = np.concatenate([np.linspace(0.0, 0.42, linhas * 6 // 10) ** 1.15 / 0.42 ** 0.15, np.linspace(0.42, 1, linhas - linhas * 6 // 10 + 1)[1:]])
        X = np.zeros((linhas, colunas, 3))
        w, yc, h = rosto
        for i, t in enumerate(s):
            y = alto + (baixo - alto) * t
            # o alto fecha em cúpula; embaixo abre sobre os ombros
            cupula = np.sqrt(np.clip(1 - (1 - min(t / 0.30, 1.0)) ** 2.2, 0, 1))
            abre = base * suave(0.74, 1.0, t)
            k = (y - yc) / h
            boca = w * np.sqrt(max(1 - k * k, 0)) if k > 0 else w * (1 - 0.35 * min(-k, 1.2) ** 2)
            r_lado = 0.133 + larga + abre
            t0 = np.arcsin(min(boca / r_lado, 0.95)) if k < 1 else 0.0
            ang = np.linspace(t0, 2 * np.pi - t0, colunas)
            r = self.volta_da_cabeca(max(y, 1.66), ang) + larga
            frente = np.cos(ang) > 0
            r = r + np.where(frente, fundo * np.cos(ang) ** 2, 0) + bico * suave(0.55, 1.0, -np.cos(ang)) * np.exp(-((t - 0.16) / 0.20) ** 2)
            r = r * cupula + abre
            X[i] = np.stack([np.sin(ang) * r, np.full(colunas, y), eixo + np.cos(ang) * r - 0.02 * (1 - cupula)], 1)
        X[..., 1] -= 0.045 * suave(0.0, 0.16, s)[:, None] * np.clip(-np.cos(np.linspace(0, 2 * np.pi, colunas)), 0, 1)[None] * (s[:, None] < 0.5)
        larg = np.concatenate([np.linalg.norm(X[:, 1:] - X[:, :-1], axis=2), np.zeros((linhas, 1))], 1) * 1.06
        alt = np.concatenate([np.linalg.norm(X[1:] - X[:-1], axis=2), np.zeros((1, colunas))], 0) * 1.07
        preso = np.zeros((linhas, colunas), bool)
        preso[:, [0, -1]] = True
        preso[0] = True
        X = cair(X, larg, alt, False, preso, self._solidos(('Head', 'HeadTop_End', 'Neck', 'Spine2', 'LeftShoulder', 'RightShoulder'), 0.012, 0.013), passos=70, dobra=0.25)
        cab = suave(c.J['Neck'][1] + 0.02, c.J['Head'][1] + 0.04, X[..., 1])[..., None]
        W = pesos_da_pele(c, X, False, ('Neck', 'Spine2', 'LeftShoulder', 'RightShoulder'), 6)
        so = np.zeros(len(c.nomes), np.float32)
        so[c.nomes.index('Head')] = 1
        W = W * (1 - cab) + so * cab
        self._guarda('capuz', X, W, False, 'cabeca', nome_sup='elmo', escuro=0.76)
        # a beira enrolada em volta do rosto
        fecha = int(np.argmax(np.linalg.norm(X[:, 0] - X[:, -1], axis=1) > 0.012))
        cam = np.concatenate([X[fecha:, 0][::-1], X[fecha:, -1]])
        Wc = np.concatenate([W[fecha:, 0][::-1], W[fecha:, -1]])
        cam = np.array([np.convolve(np.pad(cam[:, k], 2, 'edge'), np.ones(5) / 5, 'valid') for k in range(3)]).T
        self.pecas.append(tubo(cam, rolo, Wc, 'beira', 6, 1.0, nome_sup='elmo'))
        return X

    def painel(self, y0, y1, larg0, larg1, lado=1, colunas=9, linhas=20, nome='painel', ossos=TRONCO, bico=0.05, saia=True, lugar='painel'):
        """Pano reto na frente (lado 1) ou nas costas (-1), preso em y0: estola, avental, tabardo."""
        c = self.c
        k = np.linspace(-1, 1, colunas)
        todos = np.concatenate([c.P[c.de(*ossos)]] + [p for p, _ in self.solidos])
        X = np.zeros((linhas, colunas, 3))
        frente = np.zeros((linhas, colunas))
        ys = np.linspace(y0, y1, linhas)
        for i, y in enumerate(ys):
            w = larg0 + (larg1 - larg0) * i / (linhas - 1)
            for j in range(colunas):
                m = (np.abs(todos[:, 1] - y) < 0.035) & (np.abs(todos[:, 0] - k[j] * w / 2) < 0.035)
                frente[i, j] = (todos[m, 2] * lado).max() if m.any() else -9
            X[i, :, 0] = k * w / 2 * lado
            X[i, :, 1] = y
        for i in range(1, linhas):
            frente[i] = np.maximum(frente[i], frente[i - 1] - 0.01)
        X[..., 2] = (frente + 0.016) * lado
        larg = np.repeat((larg0 + (larg1 - larg0) * np.linspace(0, 1, linhas) / 1)[:, None] / (colunas - 1), colunas, 1)
        alt = np.repeat(((y0 - y1) / (linhas - 1) * (1 + bico * (1 - np.abs(k))))[None], linhas, 0)
        preso = np.zeros((linhas, colunas), bool)
        preso[0] = True
        X = cair(X, larg, alt, False, preso, self._solidos(TRONCO + PERNAS, 0.012), passos=100, dobra=0.5)
        W = pesos_da_saia(c, X) if saia else pesos_da_pele(c, X, False, ossos, 6)
        self._guarda(nome, X, W, False, lugar)
        return X

    def cinto(self, y, raio=0.013, lugar='corda', corda=0.18, colunas=48, folga=0.006, inclina=0.0):
        todos = np.concatenate([self.c.P[self.c.de(*TRONCO)]] + self.tronco)
        a = 2 * np.pi * np.arange(colunas) / colunas
        m = np.abs(todos[:, 1] - y) < 0.03
        cz = self.c.J['Spine'][2] + 0.01
        d = np.stack([np.sin(a), np.cos(a)], 1)
        perto_ = todos[m][:, [0, 2]] - [0, cz]
        perto_ = perto_[np.hypot(*perto_.T) < 0.30]
        r = (perto_ @ d.T).max(0) + folga
        P = np.stack([d[:, 0] * r, y - inclina * np.cos(a), cz + d[:, 1] * r], 1)
        W = pesos_da_pele(self.c, P[:, None], False, TRONCO, 0)[:, 0]
        W = (W + np.roll(W, 1, 0) + np.roll(W, -1, 0)) / 3
        self.pecas.append(tubo(P, raio, W, lugar, 6, 1.0, corda, True))
        return P, W


# ------------------------------------------------------------------ roupas
def sineiro(al):
    """Manto longo cor de açafrão, pelerine com sininhos na barra, estola com o sino, corda na cintura."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.19, 2.35, 1.35, folga=0.016)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 1.0, 0.46, 0.74)
    al.painel(cint + 0.01, 0.40, 0.15, 0.19)
    P, W = al.cinto(cint)
    al.cinto(cint + 0.021, 0.010)
    X = al.manta(lambda a: 0.31 + 0.03 * np.cos(a) ** 2, 2.05)
    _, N, Wm = al.grades['manta']
    for k in range(0, X.shape[1], 4):
        al.pecas.append(sininho(X[-1, k] + N[-1, k] * 0.006 + [0, 0.002, 0], Wm[-1, k], 0.042))
    al.capuz()
    # a ponta da corda, com um sino maior
    i = 5
    p = P[i]
    desce = np.array([p + [0.006 * np.sin(k * 0.9), -0.030 * k, 0.012 + 0.006 * min(k, 6)] for k in range(9)])
    saia, Ns, Ws = al.grades['saia']
    pt = saia.reshape(-1, 3)
    j = perto(desce, pt)
    fora = ((desce - pt[j]) * Ns.reshape(-1, 3)[j]).sum(1)
    desce += Ns.reshape(-1, 3)[j] * np.maximum(0.016 - fora, 0)[:, None]
    w = Ws.reshape(len(pt), -1)[j]
    al.pecas.append(tubo(desce, 0.009, w, 'corda', 5, 1.0, 0.18))
    al.pecas.append(sininho(desce[-1], w[-1], 0.075))


ROUPAS = {
    # cores: [pano, barra, fio] de cada peça
    'roupa_sineiro': dict(costura=sineiro, saia=('vinho', 'acafrao', 'latao'), manta=('acafrao', 'vinho', 'latao'), manga=('vinho', 'acafrao', 'latao'),
                          blusa=('vinho', 'acafrao', 'latao'), cabeca=('acafrao', 'vinho', 'latao'),
                          painel=('acafrao', 'vinho', 'vinho'), emblema='sino', metal='latao', couro='couro_vinho', corda='cru'),
}


# ------------------------------------------------------------------ pintura
def emblema(nome, x, y):
    """Desenho em volta de (0, 0), de -1 a 1; y para baixo."""
    if nome == 'sino':
        meia = 0.30 + 0.08 * suave(-0.75, 0.2, y) + 0.22 * suave(0.30, 0.80, y) ** 1.5
        corpo = (1 - suave(-0.03, 0.03, np.abs(x) - meia * np.sqrt(np.clip((y + 0.95) / 0.45, 0, 1)))) * (y > -0.95) * (1 - suave(0.78, 0.84, y))
        alca = 1 - suave(0.03, 0.08, np.abs(np.hypot(x, y + 1.02) - 0.14))
        vao = 1 - suave(0.0, 0.05, np.abs(y - 0.48) - 0.03)
        badalo = 1 - suave(0.12, 0.17, np.hypot(x, y - 0.98))
        return np.clip(np.maximum(np.maximum(corpo, alca * (y < -0.9)) * (1 - vao * 0.9), badalo), 0, 1)
    return np.zeros_like(x)


# Como a barra de cada peça sai quando a roupa não diz nada. rep: quantas vezes o desenho cabe na volta.
BARRA = {'saia': dict(faixa=0.835, desenho='ondas', rep=22, luz=0.07, sombra=0.12, torto=1), 'manta': dict(faixa=0.745, desenho='losango', rep=32, luz=0.13, sombra=0.06, torto=2),
         'manga': dict(faixa=0.86, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2), 'blusa': dict(faixa=1.0, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2),
         'colete': dict(faixa=1.0, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2), 'cabeca': dict(faixa=0.90, desenho='', rep=24, luz=0.11, sombra=0.05, torto=2)}


def desenho(nome, u, w, k):
    """O bordado: 0 a 1. `u` dá a volta na peça; `w` desce (na barra, de 0 a 1 dentro dela)."""
    x = np.abs(((u * k['rep']) % 1) - 0.5) * 2
    if nome == 'ondas':
        return np.maximum.reduce([1 - suave(0.06, 0.14, np.abs(np.hypot(x * 0.55, (1 - w) * 0.86) - rr)) for rr in (0.34, 0.66)])
    if nome == 'losango':
        return 1 - suave(0.40, 0.60, x * 1.3 + np.abs(w - 0.5) * 2)
    return np.zeros_like(u)


def pintar(id_):
    r = ROUPAS[id_]
    rng = np.random.default_rng(sum(map(ord, id_)))
    V, U = np.mgrid[0:LADO, 0:LADO].astype(np.float32) / LADO
    miudo = 0.6 * pinceladas(rng, LADO, 46, 9) + 0.4 * pinceladas(rng, LADO, 110, 22)
    largo = pinceladas(rng, LADO, 90, 60)
    fora = np.zeros((LADO, LADO, 3), np.float32)

    def onde(l, borda=0.004):
        u0, u1, v0, v1 = LUGAR[l]
        m = (U >= u0 - borda) & (U <= u1 + borda) & (V >= v0 - borda) & (V <= v1 + borda)
        a, b = np.clip((U - u0) / (u1 - u0), 0, 1), np.clip((V - v0) / (v1 - v0), 0, 1)
        return (m, b, a) if l in DEITADO else (m, a, b)

    def por(m, cor, k=1.0):
        kk = np.broadcast_to(np.asarray(k, np.float32), m.shape)[m][:, None]
        fora[m] = fora[m] * (1 - kk) + cor[m] * kk

    base = 0.50 + 0.30 * (miudo - 0.5) + 0.26 * (largo - 0.5)
    gasto = 0.78 + 0.22 * suave(0.25, 0.5, miudo)
    # saia, manta, manga, blusa, colete e capuz: o pano, a barra (de `faixa` para baixo) com dois fios e um desenho
    for l in ('saia', 'manta', 'manga', 'blusa', 'colete', 'cabeca'):
        if l not in r:
            continue
        pano, barra, fio, k = (r[l] + ({},))[:4]
        k = dict(BARRA[l], **k)
        m, u, v = onde(l)
        por(m, rampa(pano, np.clip(base + k['luz'] - k['sombra'] * v, 0.05, 0.94)))
        if k.get('todo'):
            por(m, rampa(fio, np.clip(base + 0.12, 0.05, 0.95)), desenho(k['todo'], u, v, k) * gasto)
        f = k['faixa']
        if f >= 1:
            continue
        vv = v + 0.006 * (largo - 0.5) * k['torto']
        por(m, rampa(barra, np.clip(base - 0.01, 0.05, 0.9)), suave(f - 0.004, f + 0.004, vv))
        e = (1 - f) * 0.045  # a grossura do fio
        fios = np.maximum(1 - suave(e, e * 2, np.abs(vv - f - (1 - f) * 0.10)), 1 - suave(e, e * 2, np.abs(vv - 1 + (1 - f) * 0.18)))
        w = (vv - f - (1 - f) * 0.14) / ((1 - f) * 0.64)
        d = desenho(k['desenho'], u, w, k) * (w > 0) * (w < 1)
        por(m, rampa(fio, np.clip(base + 0.11, 0.05, 0.95)), np.maximum(fios, d * 0.9) * gasto * (vv > f))
    # painel, com o emblema (0,17 m de largura; o comprimento muda pouco de uma roupa para outra)
    m, u, v = onde('painel')
    x = u * 2 - 1
    por(m, rampa(r['painel'][0], np.clip(base + 0.05 - 0.08 * v, 0.05, 0.92)))
    por(m, rampa(r['painel'][1], np.clip(base - 0.02, 0.05, 0.9)), np.maximum(suave(0.74, 0.78, np.abs(x)), suave(0.925, 0.935, v)))
    fio = (1 - suave(0.02, 0.05, np.abs(np.abs(x) - 0.66))) * (v < 0.905)
    em = np.maximum(emblema(r['emblema'], x / 0.72, (v - 0.70) / 0.13), (1 - suave(0.004, 0.010, np.abs(v - 0.90))) * (np.abs(x) < 0.68))
    por(m, rampa(r['painel'][2], np.clip(base + 0.06, 0.05, 0.95)), np.maximum(fio, em) * gasto)
    m, u, v = onde('tira')
    por(m, rampa(r['painel'][0], np.clip(base, 0.05, 0.9)))
    m, u, v = onde('metal', 0.01)
    por(m, rampa(r['metal'], np.clip(base + 0.06 + 0.10 * np.sin(u * 12), 0.05, 0.95)))
    m, u, v = onde('couro', 0.01)
    por(m, rampa(r['couro'], np.clip(base, 0.05, 0.95)))
    m, u, v = onde('beira', 0.01)
    por(m, rampa(r['cabeca'][1] if 'cabeca' in r else r['couro'], np.clip(base + 0.05, 0.05, 0.95)))
    m, u, v = onde('corda', 0.01)
    por(m, rampa(r['corda'], np.clip(0.52 + 0.30 * np.sin((u * 2 + v * 8) * 2 * np.pi) + 0.25 * (miudo - 0.5), 0.05, 0.95)))
    im = Image.fromarray((np.clip(fora, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    im.save(os.path.join(SAIDA, id_ + '__enfeites.jpg'), quality=90, subsampling=0)


# ------------------------------------------------------------------
def costurar(tarefa):
    corpo, id_ = tarefa
    c = Corpo(corpo)
    al = Alfaiate(c)
    ROUPAS[id_]['costura'](al)
    # quatro ossos por ponto, somando 1
    sup = {}
    for p in al.pecas:
        s = sup.setdefault(p.nome, dict(P=[], UV=[], tom=[], B=[], W=[], F=[], n=0))
        i = np.argsort(-p.W, 1)[:, :4]
        w = np.take_along_axis(p.W, i, 1)
        w = np.where(w < 0.02, 0, w)
        w /= w.sum(1, keepdims=True)
        s['P'].append(p.P); s['UV'].append(p.UV); s['tom'].append(p.tom); s['B'].append(i); s['W'].append(w); s['F'].append(p.F + s['n'])
        s['n'] += len(p.P)
    fora = {'ossos': c.nomes, 'sup': {}}
    for nome, s in sup.items():
        fora['sup'][nome] = {k: np.round(np.concatenate(s[k]).ravel(), 5).tolist() for k in ('P', 'UV', 'tom', 'B', 'W', 'F')}
    os.makedirs(COSTURA, exist_ok=True)
    with open(os.path.join(COSTURA, '%s__%s.json' % (corpo, id_)), 'w') as f:
        json.dump(fora, f)
    return '%s %s: %d triângulos' % (corpo, id_, sum(len(s) // 3 for s in (x['F'] for x in fora['sup'].values())))


def main():
    quais = [a for a in sys.argv[1:] if not a.startswith('--')] or list(ROUPAS)
    for id_ in quais:
        pintar(id_)
    if '--so-pintura' in sys.argv:
        return
    with Pool(4) as p:
        for x in p.imap_unordered(costurar, [(c, i) for i in quais for c in R.CORPOS], 1):
            print(x, flush=True)


if __name__ == '__main__':
    main()
