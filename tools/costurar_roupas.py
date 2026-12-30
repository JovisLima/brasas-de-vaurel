#!/usr/bin/env python3
"""Corta, veste e pinta as roupas feitas por código (scripts/visuais.gd, "panos"): os trajes das classes e
os dez trajes sombrios (as receitas deles ficam em roupas_sombrias.py).

Cada peça é um pano de verdade: uma grade com a medida do corte (roda, comprimento, franzido) que cai no corpo do
personagem com gravidade, dobra e encosta na pele e nas peças de baixo. O que sobra de pano vira prega. Depois cada ponto
ganha os ossos: a saia segue coxa e canela, o resto copia a pele que está debaixo, alisado para o pano não quebrar.
O que fica solto (barra, abas, capa) leva junto uma grade de poucos pontos, que scripts/pano_vivo.gd balança no jogo.

Uso: python3 tools/costurar_roupas.py [id ...] [--so-pintura]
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
LUGAR_PADRAO = {'saia': (0, 1, 0.0, 0.34), 'manta': (0, 1, 0.35, 0.51), 'manga': (0, 0.32, 0.52, 0.66), 'blusa': (0.34, 0.66, 0.52, 0.66),
                'colete': (0.68, 1, 0.52, 0.66), 'cabeca': (0, 1, 0.67, 0.80), 'painel': (0.0, 0.42, 0.81, 0.995), 'tira': (0.44, 0.62, 0.81, 0.995),
                'metal': (0.64, 0.71, 0.82, 0.98), 'couro': (0.73, 0.80, 0.82, 0.98), 'folha': (0.82, 0.89, 0.82, 0.98),
                'corda': (0.91, 0.99, 0.82, 0.89), 'beira': (0.91, 0.99, 0.91, 0.98)}
LUGAR = dict(LUGAR_PADRAO)  # a roupa pode ter outra arrumação ("lugar" em ROUPAS)
DEITADO = ('painel', 'tira')  # o comprimento do pano corre na horizontal da pintura


# ------------------------------------------------------------------ corpo
# As receitas falam em alturas do primeiro corpo (1,900 m): sola, joelho, quadril, cintura, costelas, peito, pescoço, queixo,
# olhos e topo. `Corpo.alt` leva cada uma para o corpo de agora; corpo novo só muda ROSTO (queixo e olhos dele) e CABECA.
ALTURAS = (0.0, 0.527, 0.943, 1.039, 1.210, 1.351, 1.507, 1.588, 1.742, 1.900)
ROSTO = {'jog_base_masculino': (1.655, 1.781), 'jog_base_feminino': (1.654, 1.781)}
OMBRO = 0.044  # quanto o caminho do pescoço à ponta do ombro cresceu desde as receitas (m)
CABECA = 0.77  # largura da cabeça de agora sobre a das receitas


class Corpo:
    def __init__(self, arq):
        c = R.ler_glb(os.path.join(R.RAIZ, arq + '.glb'))
        self.P, self.N, self.nomes, self.J = c['P'].astype(np.float64), c['N'].astype(np.float64), c['nomes'], c['juntas']
        self.N /= np.maximum(np.linalg.norm(self.N, axis=1, keepdims=True), 1e-6)
        self.dom = np.array([c['nomes'][i] for i in c['dom']])
        self.peso = np.zeros((len(self.P), len(self.nomes)), np.float32)
        for k in range(4):
            np.add.at(self.peso, (np.arange(len(self.P)), c['J'][:, k]), c['W'][:, k])

        J = self.J
        self.nossas = (0.0, J['LeftLeg'][1], J['Hips'][1], J['Spine'][1], J['Spine1'][1], J['Spine2'][1], J['Neck'][1], *ROSTO[arq], self.P[:, 1].max())

    def alt(self, y):
        """A altura `y` de uma receita, no corpo de agora."""
        return np.interp(y, ALTURAS, self.nossas)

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
    `preso`: onde ele não se mexe. `solidos`: [(pontos, normais, folga, fundo)]; `fundo`: até onde, por dentro, ele empurra para fora."""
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
        for n_solido, ((sp, sn, folga, fundo), i) in enumerate(zip(solidos, viz)):
            d = ((F - sp[i]) * sn[i]).sum(1)
            longe = np.linalg.norm(F - sp[i], axis=1)
            bate = (d < folga) & (d > -fundo) & (longe < 0.16)
            if n_solido:  # pano por cima de pano: longe da beira dele (a boca da manga) não há em que bater
                bate &= longe ** 2 - d ** 2 < 0.035 ** 2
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


def pesos_da_saia(c, X, segue=0.96, desce=0.20):
    """Quadril em cima; dali para baixo a frente vai com a coxa e as costas com a canela, que é quem empurra o pano;
    `desce`: quanto abaixo do joelho as costas passam a ir só com a canela (menos, se há bota grossa por baixo)."""
    W = np.zeros(X.shape[:2] + (len(c.nomes),), np.float32)
    q, j = c.J['LeftUpLeg'], c.J['LeftLeg']
    y, x, z = X[..., 1], X[..., 0], X[..., 2] - q[2]
    coxa = segue * (1 - suave(q[1] - 0.18, q[1] + 0.05, y))
    esq = suave(-0.11, 0.11, x)
    tras = 1 - suave(-0.12, 0.10, z)
    canela = (1 - suave(j[1] - desce, j[1] + 0.16, y)) * (0.18 + 0.78 * tras)
    n = c.nomes.index
    W[..., n('Hips')] = 1 - coxa
    for lado, k in (('Left', esq), ('Right', 1 - esq)):
        W[..., n(lado + 'UpLeg')] = coxa * k * (1 - canela)
        W[..., n(lado + 'Leg')] = coxa * k * canela
    return W


# ------------------------------------------------------------------ peças
class Peca:
    """Malha pronta: pontos, uv, tom (cor do vértice), pesos e triângulos. `solta`: abaixo da cintura, vai com o balanço do
    pano (scripts/pano_vivo.gd); a bota e o que aperta a perna, não. `grade`: a da capa, que balança desde os ombros."""
    presas = 0

    def __init__(self, nome, P, UV, tom, W, F):
        self.nome, self.P, self.UV, self.tom, self.W, self.F = nome, P, UV, tom, W, F
        self.solta, self.grade = Peca.presas == 0, None


def presa(faz):
    """As peças costuradas por esta função não balançam."""
    def f(*a, **k):
        Peca.presas += 1
        try:
            return faz(*a, **k)
        finally:
            Peca.presas -= 1
    return f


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


def tubo(caminho, raio, W, lugar, voltas=6, tom=1.0, corda=0.0, fecha=False, nome_sup='roupa', raio2=None):
    """Corda ou cordão ao longo de `caminho` [n, 3]. `corda`: torcida, em gomos. `raio2`: na vertical, para cinto e tira."""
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
    r2 = r if raio2 is None else np.broadcast_to(np.asarray(raio2, float), (n,))
    linhas = []
    for k in range(voltas + 1):
        a = 2 * np.pi * k / voltas
        rr = 1 + corda * np.cos(2 * a + np.arange(n) * 2.1)
        linhas.append(caminho + x * (np.cos(a) * rr * r)[:, None] + y * (np.sin(a) * rr * r2)[:, None])
    X = np.stack(linhas, 1)
    if fecha:
        X = np.concatenate([X, X[:1]], 0)
        W = np.concatenate([W, W[:1]], 0)
        n += 1
    u0, u1, v0, v1 = LUGAR[lugar]
    comp = np.arange(n) / max(n - 1, 1)
    UV = np.stack([np.broadcast_to(u0 + (u1 - u0) * np.arange(voltas + 1) / voltas, (n, voltas + 1)),
                   np.broadcast_to((v0 + (v1 - v0) * (1 - np.abs(comp * (4 if fecha else 1) % 2 - 1)))[:, None], (n, voltas + 1))], -1)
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


def lamina(cam, larg, lado, W, lugar, dobra=0.0, colunas=3, tom=1.0, nome_sup='roupa', grosso=False):
    """Tira chata ao longo de `cam` [n, 3]: fita, pena, folha. `larg`: em cada ponto; `lado`: para onde ela abre;
    `dobra`: quanto o meio fica mais alto que as beiras (fração da largura)."""
    n = len(cam)
    t = np.gradient(cam, axis=0)
    lado = np.broadcast_to(np.asarray(lado, float), (n, 3))
    lado = lado / np.linalg.norm(lado, axis=1, keepdims=True)
    N = np.cross(t, lado)
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    k = np.linspace(-1, 1, colunas)
    larg = np.broadcast_to(np.asarray(larg, float), (n,))
    X = cam[:, None] + lado[:, None] * (k[None, :, None] * larg[:, None, None] / 2) - N[:, None] * (np.abs(k)[None, :, None] * larg[:, None, None] * dobra)
    p = de_grade('', X, np.repeat(W[:, None], colunas, 1), False, lugar, nome_sup=nome_sup, grosso=grosso, barra=0.004)
    p.tom = np.clip(p.tom * tom, 0.3, 1.12)
    return p


class Alfaiate:
    """Costura uma roupa num corpo. Cada peça nova encosta na pele e nas que já estão vestidas."""

    def __init__(self, corpo):
        self.c = corpo
        self.solidos = []
        self.desce = 0.20  # ver pesos_da_saia
        self.rasas = set()  # dos sólidos, os que são só uma casca aberta (a chapa da canela): não puxam quem está atrás deles
        self.tronco = []
        self.pecas = []
        self.grades = {}

    def _solidos(self, ossos, folga, entre=0.007):
        m = self.c.de(*ossos) if ossos else np.ones(len(self.c.P), bool)
        return [(self.c.P[m], self.c.N[m], folga, 9.0)] + [(p, n, entre, 0.035 if i in self.rasas else 9.0) for i, (p, n) in enumerate(self.solidos)]

    def _guarda(self, nome, X, W, fecha, lugar, solido=True, **k):
        N = normais(X, fecha)
        if solido:
            self.solidos.append((X.reshape(-1, 3), N.reshape(-1, 3)))
        if (solido or lugar == 'painel') and not nome.startswith('manga'):  # o braço fica fora da volta do cinto
            self.tronco.append(X.reshape(-1, 3))
        self.grades[nome] = (X, N, W)
        self.pecas.append(de_grade(nome, X, W, fecha, lugar, **k))
        if nome == 'capa':
            self.pecas[-1].grade = X, W

    def osso(self, nome):
        w = np.zeros(len(self.c.nomes), np.float32)
        w[self.c.nomes.index(nome)] = 1
        return w

    def encosta(self, cam, folga=0.008):
        """Empurra um caminho para fora do que já está vestido; devolve também os pesos de lá."""
        P = np.concatenate([self.c.P] + [p for p, _ in self.solidos])
        N = np.concatenate([self.c.N] + [n for _, n in self.solidos])
        for _ in range(3):
            i = perto(cam, P)
            cam = cam + N[i] * np.maximum(folga - ((cam - P[i]) * N[i]).sum(1), 0)[:, None]
        return cam, pesos_da_pele(self.c, cam[:, None], False, TRONCO + ('LeftShoulder', 'RightShoulder', 'Neck'), 0)[:, 0]

    def fora(self, cam):
        """Para onde o corpo está virado em cada ponto do caminho."""
        return self.c.N[perto(cam, self.c.P)]

    def saia(self, y0, y1, roda, franze=1.2, colunas=64, linhas=24, nome='saia', bico=0.0, folga=0.010, abre=0.0, lugar='saia', rasgo=None):
        """Da cintura (y0) até y1; `roda`: a volta da barra em metros; `franze`: pano a mais na cintura; `abre`: meia abertura
        da frente, em radianos (casaco); `rasgo`: quanto do pano sobra em cada coluna (de 0 a 1)."""
        c = self.c
        ang = (2 * np.pi * np.arange(colunas) / colunas) if abre == 0 else np.linspace(abre, 2 * np.pi - abre, colunas)
        topo = anel(c, y0, TRONCO, 720, folga + 0.004)[np.round(ang / (2 * np.pi) * 720).astype(int) % 720]
        volta = np.linalg.norm(np.roll(topo, -1, 0) - topo, axis=1).sum()
        if self.tronco:  # por cima de outra saia: começa fora dela
            topo = topo + (topo - topo.mean(0)) * [0.05, 0, 0.05]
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
            a = ang
            onda = np.cos(a * 11 + 0.7 * np.sin(a * 2)) * 0.016 * min(1.0, t * 2.2 + 0.15)
            X[i] += np.stack([np.sin(a), a * 0, np.cos(a)], 1) * onda[:, None]
        larg = np.repeat((volta * franze * (1 - f) + max(roda, volta * franze) * f) / colunas, colunas, 1)
        comp = (y0 - y1) * (1.02 + bico * np.cos(ang)[None])
        alt = np.repeat(comp / (linhas - 1), linhas, 0)
        preso = np.zeros((linhas, colunas), bool)
        preso[0] = True
        X = cair(X, larg, alt, abre == 0, preso, self._solidos(TRONCO + PERNAS, folga))
        k = {}
        if rasgo is not None:
            q = np.linspace(0, 1, linhas)[:, None] * np.asarray(rasgo)[None]
            X = np.stack([np.stack([np.interp(q[:, j] * (linhas - 1), range(linhas), X[:, j, e]) for e in range(3)], 1) for j in range(colunas)], 1)
            k = {'v': q}  # a pintura fica onde estava: o rasgão corta a barra
        self._guarda(nome, X, pesos_da_saia(c, X, desce=self.desce), abre == 0, lugar, **k)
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
            X = cair(X, larg, alt, True, preso, [(c.P[m], c.N[m], 0.017, 9.0) for m in [c.de(lado + 'Arm', lado + 'ForeArm', lado + 'Shoulder')]], passos=100, dobra=0.3)
            self._guarda('manga' + lado, X, pesos_da_pele(c, X, True, (lado + 'Arm', lado + 'ForeArm', lado + 'Shoulder'), 5), True, 'manga')

    def manta(self, comp, roda, colunas=64, linhas=14, gola=0.012, y_gola=None, abre=0.0, nome='manta', folga=0.012, lugar='manta', escuro=0.55, entre=0.012, recorte=None):
        """Pelerine, xale ou poncho: do pescoço para baixo, por cima dos ombros. `comp`: função do ângulo (0 = frente) ou
        número; `abre`: meia abertura da frente, em radianos (0 = fechada)."""
        c = self.c
        y = y_gola or c.J['Neck'][1] + 0.030
        aro = anel(c, y, ('Neck', 'Head'), 256, gola, 0.03)
        ang = (2 * np.pi * np.arange(colunas) / colunas) if abre == 0 else np.linspace(abre, 2 * np.pi - abre, colunas)
        idx = ang / (2 * np.pi) * 256
        i0 = np.floor(idx).astype(int) % 256
        topo = aro[i0] + (aro[(i0 + 1) % 256] - aro[i0]) * (idx % 1)[:, None]
        L = np.array([comp(a) if callable(comp) else comp for a in ang]) + OMBRO * np.sin(ang) ** 2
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
        X = cair(X, larg, alt, abre == 0, preso, self._solidos(ossos, folga, entre), dobra=0.15)
        if recorte:  # a barra em pontas ou ondas: `recorte` diz quanto do pano fica em cada ângulo
            for j, a in enumerate(ang):
                q = t[:, 0] * recorte(a) * (linhas - 1)
                X[:, j] = np.stack([np.interp(q, range(linhas), X[:, j, k].copy()) for k in range(3)], 1)
        W = pesos_da_pele(c, X, abre == 0, TRONCO + ('LeftArm', 'RightArm', 'LeftShoulder', 'RightShoulder', 'Neck'), 16)
        k = suave(c.J['Hips'][1] - 0.02, c.J['Hips'][1] + 0.10, X[..., 1])[..., None]
        W = W * k + pesos_da_saia(c, X, desce=self.desce) * (1 - k)
        self._guarda(nome, X, W, abre == 0, lugar, escuro=escuro)
        return X

    def volta_da_cabeca(self, y, ang):
        """Raio da cabeça (a envoltória, sem os vãos) na altura `y`, visto do eixo dela, em cada ângulo (0 = frente)."""
        c = self.c
        m = c.de('Head', 'HeadTop_End', 'Neck') & (np.abs(c.P[:, 1] - np.clip(y, c.alt(1.58), 1.885)) < 0.022)
        d = np.stack([np.sin(ang), np.cos(ang)], 1)
        return ((c.P[m][:, [0, 2]] - [0, self.eixo]) @ d.T).max(0)

    def capuz(self, fundo=0.03, bico=0.05, larga=0.030, colunas=40, linhas=30, base=0.10, rosto=(0.112, 1.700, 0.146), rolo=0.011, testa=False):
        """Capuz solto na cabeça, que cai pela nuca e abre na gola. `rosto`: meia largura, altura do meio e meia altura da
        abertura; `fundo`: quanto a beira passa da testa; `bico`: a ponta atrás; `base`: quanto a barra abre sobre os ombros;
        `testa`: linhas a mais no alto da abertura, que fecha redonda."""
        c = self.c
        self.eixo = eixo = c.J['Head'][2] + 0.03
        alto = c.P[:, 1].max() + 0.030
        baixo = c.J['Neck'][1] + 0.012
        s = np.concatenate([np.linspace(0.0, 0.42, linhas * 6 // 10) ** 1.15 / 0.42 ** 0.15, np.linspace(0.42, 1, linhas - linhas * 6 // 10 + 1)[1:]])
        w, yc, h = rosto
        w, h, yc = w * CABECA, (c.alt(yc + h) - c.alt(yc - h)) / 2, (c.alt(yc + h) + c.alt(yc - h)) / 2
        if testa:
            s = np.unique(np.concatenate([s, (alto - yc - h * np.array([1.0, 0.985, 0.94, 0.86, 0.75])) / (alto - baixo)]))
            linhas = len(s)
        X = np.zeros((linhas, colunas, 3))
        for i, t in enumerate(s):
            y = alto + (baixo - alto) * t
            # o alto fecha em cúpula; embaixo abre sobre os ombros
            cupula = np.sqrt(np.clip(1 - (1 - min(t / 0.30, 1.0)) ** 2.2, 0, 1))
            abre = base * suave(0.74, 1.0, t)
            k = (y - yc) / h
            boca = w * np.sqrt(max(1 - k * k, 0)) if k > 0 else w * (1 - 0.35 * min(-k, 1.2) ** 2)
            r_lado = 0.133 * CABECA + larga + abre
            t0 = np.arcsin(min(boca / r_lado, 0.95)) if k < 1 else 0.0
            ang = np.linspace(t0, 2 * np.pi - t0, colunas)
            r = self.volta_da_cabeca(max(y, c.alt(1.66)), ang) + larga
            frente = np.cos(ang) > 0
            r = r + np.where(frente, fundo * np.cos(ang) ** 2, 0) + bico * suave(0.55, 1.0, -np.cos(ang)) * np.exp(-((t - 0.16) / 0.20) ** 2)
            r = r * cupula + abre
            X[i] = np.stack([np.sin(ang) * r, np.full(colunas, y), eixo + np.cos(ang) * r - 0.02 * (1 - cupula)], 1)
        X[..., 1] -= 0.045 * suave(0.0, 0.16, s)[:, None] * np.clip(-np.cos(np.linspace(0, 2 * np.pi, colunas)), 0, 1)[None] * (s[:, None] < 0.5)
        larg = np.concatenate([np.linalg.norm(X[:, 1:] - X[:, :-1], axis=2), np.zeros((linhas, 1))], 1) * 1.06
        alt = np.concatenate([np.linalg.norm(X[1:] - X[:-1], axis=2), np.zeros((1, colunas))], 0) * 1.07
        preso = np.zeros((linhas, colunas), bool)
        preso[:, [0, 1, 2, -3, -2, -1]] = True  # a beira do rosto não murcha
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

    def painel(self, y0, y1, larg0, larg1, lado=1, colunas=9, linhas=20, nome='painel', ossos=TRONCO, bico=0.05, saia=True, lugar='painel', dx=0.0, cola=0, solido=True, ponta=0.0, rasgo=None):
        """Pano reto na frente (lado 1) ou nas costas (-1), preso em y0: estola, avental, tabardo. `ponta`: quanto as beiras
        são mais curtas que o meio (fração do comprimento); `rasgo`: quanto do pano sobra em cada coluna."""
        c = self.c
        k = np.linspace(-1, 1, colunas)
        todos = np.concatenate([c.P[c.de('LeftShoulder', 'RightShoulder', *ossos)]] + self.tronco)
        X = np.zeros((linhas, colunas, 3))
        frente = np.zeros((linhas, colunas))
        ys = np.linspace(y0, y1, linhas)
        for i, y in enumerate(ys):
            w = larg0 + (larg1 - larg0) * i / (linhas - 1)
            for j in range(colunas):
                m = (np.abs(todos[:, 1] - y) < 0.035) & (np.abs(todos[:, 0] - dx - k[j] * w / 2 * lado) < 0.035)
                frente[i, j] = (todos[m, 2] * lado).max() if m.any() else np.nan
            ok = ~np.isnan(frente[i])
            frente[i] = np.interp(np.arange(colunas), np.flatnonzero(ok), frente[i][ok]) if ok.any() else frente[i - 1]
            X[i, :, 0] = dx + k * w / 2 * lado
            X[i, :, 1] = y
        for i in range(1, linhas):
            frente[i] = np.maximum(frente[i], frente[i - 1] - 0.01)
        X[..., 2] = (frente + 0.016) * lado
        larg = np.repeat((larg0 + (larg1 - larg0) * np.linspace(0, 1, linhas) / 1)[:, None] / (colunas - 1), colunas, 1)
        alt = np.repeat(((y0 - y1) / (linhas - 1) * (1 + bico * (1 - np.abs(k))))[None], linhas, 0)
        preso = np.zeros((linhas, colunas), bool)
        preso[:cola + 1] = True  # as primeiras linhas ficam coladas (o peito do avental, até o cinto)
        X = cair(X, larg, alt, False, preso, self._solidos(TRONCO + PERNAS, 0.012), passos=100, dobra=0.5)
        if ponta or rasgo is not None:
            for j in range(colunas):
                q = np.linspace(0, linhas - 1, linhas) * (1 - ponta * abs(k[j])) * (1 if rasgo is None else rasgo[j])
                X[:, j] = np.stack([np.interp(q, range(linhas), X[:, j, e].copy()) for e in range(3)], 1)
        W = pesos_da_pele(c, X, False, ossos, 6)
        if saia:
            q = c.J['Hips'][1]
            k = suave(q + 0.02, q + 0.10, X[..., 1])[..., None]
            baixo = pesos_da_saia(c, X, desce=self.desce)
            if nome == 'capa':  # larga, ela vai com as duas pernas: com um lado em cada uma, a passada a rasgava no meio
                n = c.nomes.index
                baixo[:] = 0
                baixo[..., n('Hips')], baixo[..., n('LeftUpLeg')], baixo[..., n('RightUpLeg')] = 0.5, 0.25, 0.25
            W = W * k + baixo * (1 - k)
        self._guarda(nome, X, W, False, lugar, solido)
        return X

    def cinto(self, y, raio=0.013, lugar='corda', corda=0.18, colunas=48, folga=0.006, inclina=0.0, alto=None):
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
        self.pecas.append(tubo(P, raio, W, lugar, 6, 1.0, corda, True, raio2=alto))
        return P, W

    def fivela(self, P, W, i=0, l=0.026, a=0.024, r=0.0045, fora=0.010):
        """Um aro de metal quadrado em cima do cinto `P`, no ponto `i`."""
        n = P[i] - P.mean(0)
        n[1] = 0
        self.aro_quadrado(P[i], n, W[i], l, a, r, fora)

    def aro_quadrado(self, p, n, w, l=0.026, a=0.024, r=0.0045, fora=0.010, x=None, voltas=5):
        """A fivela no ponto `p`, virada para `n`; `x`: o rumo da correia (deitado, se não disser)."""
        n = n / np.linalg.norm(n)
        x = np.cross([0, 1.0, 0], n) if x is None else x - n * (x @ n)
        x /= np.linalg.norm(x)
        y = np.cross(n, x)
        c = p + n * fora
        cam = np.array([c + x * l * u + y * a * v for u, v in ((-1, -0.8), (-1, 0), (-1, 0.8), (-0.8, 1), (0, 1), (0.8, 1), (1, 0.8), (1, 0), (1, -0.8), (0.8, -1), (0, -1), (-0.8, -1))])
        self.pecas.append(tubo(cam, r, np.repeat(w[None], len(cam), 0), 'metal', voltas, 1.05, 0, True))
        self.pecas.append(tubo(np.array([c, c + x * l]), r * 0.8, np.repeat(w[None], 2, 0), 'metal', voltas, 1.05))

    def tira(self, y, amp, a0, larg=0.022, grossa=0.005, lugar='couro', colunas=56, folga=0.006):
        """Correia atravessada no peito, do ombro ao quadril: volta inteira, mais alta no ângulo `a0`."""
        todos = np.concatenate([self.c.P[self.c.de(*TRONCO, 'LeftShoulder', 'RightShoulder')]] + self.tronco)
        cz = self.c.J['Spine'][2] + 0.01
        P = []
        for a in 2 * np.pi * np.arange(colunas) / colunas:
            yy = y + amp * np.cos(a - a0)
            d = np.array([np.sin(a), np.cos(a)])
            q = todos[np.abs(todos[:, 1] - yy) < 0.03][:, [0, 2]] - [0, cz]
            q = q[np.hypot(*q.T) < 0.30]
            P.append([d[0], yy, d[1], (q @ d).max() + folga])
        P = np.array(P)
        r = np.array([np.convolve(np.pad(P[:, 3], 3, 'wrap'), np.ones(7) / 7, 'valid')])[0]
        X = np.stack([P[:, 0] * r, P[:, 1], cz + P[:, 2] * r], 1)
        X, W = self.encosta(X, folga)
        self.pecas.append(tubo(X, grossa, W, lugar, 6, 1.0, 0, True, raio2=larg))
        return X, W

    def aplique(self, grade, u, v, lu, lv, esp=0.010, lugar='couro', nl=5, nc=5, redondo=0.0, tom=1.0):
        """Remendo com volume por cima de uma grade: bolso, aba, bolsa, broche. `u`, `v`: o meio (frações da grade; u = 0 é a
        frente); `lu`, `lv`: meia medida; `redondo`: cantos."""
        X, N, W = self.grades[grade]
        L, C = X.shape[:2]
        k = np.concatenate([[-1.0], np.linspace(-0.9, 0.9, nc), [1.0]])
        m = np.concatenate([[-1.0], np.linspace(-0.9, 0.9, nl), [1.0]])
        vv, uu = np.meshgrid(m, k, indexing='ij')
        if redondo:
            uu, vv = uu * np.sqrt(1 - redondo * vv ** 2 / 2), vv * np.sqrt(1 - redondo * uu ** 2 / 2)
        a, b = np.clip((v + vv * lv) * (L - 1), 0, L - 1.001), (u + uu * lu) * C
        i, j = np.floor(a).astype(int), np.floor(b).astype(int)
        fa, fb = (a - i)[..., None], (b - j)[..., None]
        pega = lambda G: (G[i, j % C] * (1 - fa) + G[i + 1, j % C] * fa) * (1 - fb) + (G[i, (j + 1) % C] * (1 - fa) + G[i + 1, (j + 1) % C] * fa) * fb  # noqa: E731
        P, n, w = pega(X), pega(N), pega(W)
        alto = np.full(P.shape[:2], esp) + esp * 0.35 * (1 - uu ** 2) * (1 - vv ** 2)
        beira = np.zeros(P.shape[:2], bool)
        beira[[0, -1]] = beira[:, [0, -1]] = True
        alto[beira] = -0.003
        p = de_grade('', P + n * alto[..., None], w, False, lugar, grosso=False)
        t = np.full(P.shape[:2], tom)
        t[beira] = 0.55
        p.tom = t.ravel()
        self.pecas.append(p)
        meio = P[P.shape[0] // 2, P.shape[1] // 2] + n[P.shape[0] // 2, P.shape[1] // 2] * esp * 1.35
        return meio, n[P.shape[0] // 2, P.shape[1] // 2], w[P.shape[0] // 2, P.shape[1] // 2]

    def bolso(self, grade, u, v, lu, lv, esp=0.009, lugar='couro', aba='couro'):
        """Bolso com aba e botão."""
        self.aplique(grade, u, v, lu, lv, esp, lugar)
        p, n, w = self.aplique(grade, u, v - lv * 0.62, lu * 1.10, lv * 0.42, esp * 1.7, aba, 3, 5, tom=1.1)
        self.botao(p + [0, -0.004, 0], n, w)

    def cordao(self, grade='manta', i=1, r=0.016):
        """Dois broches nas beiras da frente e o cordão que os une."""
        X, N, W = self.grades[grade]
        a, b = X[i, 1] + N[i, 1] * 0.006, X[i, -2] + N[i, -2] * 0.006
        t = np.linspace(0, 1, 9)[:, None]
        cam = a * (1 - t) + b * t + np.array([0, -1.0, 0.2]) * 0.05 * np.sin(np.pi * t)
        cam, w = self.encosta(cam, 0.010)
        self.pecas.append(tubo(cam, 0.005, w, 'metal', 5, 1.0, 0.15))
        self.botao(a, N[i, 1], W[i, 1], r)
        self.botao(b, N[i, -2], W[i, -2], r)

    def botao(self, p, n, w, r=0.008):
        a = 2 * np.pi * np.arange(7) / 6
        x = np.cross([0, 1.0, 0], n)
        x /= np.linalg.norm(x)
        y = np.cross(n, x)
        X = np.stack([p + n * h * r + (x * np.cos(a)[:, None] + y * np.sin(a)[:, None]) * r * k for h, k in ((0.9, 0.02), (0.75, 0.75), (-0.2, 1.0))])
        self.pecas.append(de_grade('', X, np.repeat(np.repeat(w[None, None], 3, 0), 7, 1), False, 'metal', grosso=False))

    def folhas(self, grade, linhas, quantas, comp=0.075, larg=0.040, sai=0.35, de=0.0, semente=3, nome_sup='roupa'):
        """Folhas em telhado por cima de uma grade; `linhas`: as alturas (0 a 1); `sai`: quanto a ponta se afasta."""
        X, N, W = self.grades[grade]
        L, C = X.shape[:2]
        rng = np.random.default_rng(semente)
        for q, v in enumerate(linhas):
            for k in range(quantas):
                u = de + (1 - 2 * de) * (k + 0.5 * (q % 2) + rng.uniform(-0.18, 0.18) + (0.25 if de else 0)) / quantas
                i, j = min(int(v * (L - 1)), L - 2), int(u * C) % C
                n = N[i, j]
                desce = X[i + 1, j] - X[i, j]
                desce /= np.linalg.norm(desce)
                l = np.cross(n, desce) + desce * rng.uniform(-0.25, 0.25)
                f = rng.uniform(0.85, 1.2)
                t = np.linspace(0, 1, 5)[:, None]
                d = np.cross(l, n)
                d *= np.sign(d @ desce) / np.linalg.norm(d)
                cam = X[i, j] + n * (0.006 + t * sai * comp * f * (1 - 0.35 * t)) + d * t * comp * f
                self.pecas.append(lamina(cam, larg * f * np.array([0.25, 0.85, 1.0, 0.68, 0.04]), l, np.repeat(W[i, j][None], 5, 0), 'folha', 0.16, 3, rng.uniform(0.74, 1.12), nome_sup))

    def pluma(self, p, d, comp, larg, w, curva=(0, -0.3, -0.3), nome_sup='elmo'):
        t = np.linspace(0, 1, 12)[:, None]
        cam = p + np.asarray(d, float) * comp * t + np.asarray(curva, float) * comp * t ** 2
        cheia = np.interp(t[:, 0], [0, 0.12, 0.3, 0.7, 0.92, 1], [0.12, 0.35, 0.9, 1.0, 0.6, 0.05])
        cheia = cheia * (1 + 0.10 * np.sin(np.arange(12) * 2.4))
        lado = np.cross(np.gradient(cam, axis=0), [1.0, 0.25, 0.1])
        self.pecas.append(lamina(cam, larg * cheia, lado, np.repeat(w[None], 12, 0), 'folha', 0.14, 5, 1.05, nome_sup))

    def fita(self, p, d, comp, larg, w, lugar='tira', nome_sup='roupa', cai=0.75, onda=0.02, fim=1.15):
        """Ponta de pano que sai de `p` na direção `d` e cai."""
        d = np.asarray(d, float) / np.linalg.norm(d)
        t = np.linspace(0, 1, 9)[:, None]
        cam = p + d * comp * 0.42 * np.sqrt(t) * (1 - 0.25 * t) + np.array([0, -1.0, 0]) * comp * cai * t ** 1.4 + d * onda * np.sin(t * 7)
        W = w if w.ndim == 2 else np.repeat(w[None], 9, 0)
        self.pecas.append(lamina(cam, larg * np.linspace(0.6, fim, 9), np.cross(d, [0, 1.0, 0.01]), W, lugar, 0.10, 4, 1.0, nome_sup, True))
        return cam

    def gola(self, alto=0.08, abre=0.03, abertura=0.0, folga=0.022, desce=0.0, linhas=5, colunas=40, lugar='manta', bico=0.0):
        """Gola em pé em volta do pescoço. `bico`: quanto ela sobe mais atrás."""
        c = self.c
        y = c.J['Neck'][1] + 0.018 - desce
        aro = anel(c, y, ('Neck', 'Head'), 256, folga, 0.03)
        if self.tronco:
            pass
        ang = (2 * np.pi * np.arange(colunas) / colunas) if abertura == 0 else np.linspace(abertura, 2 * np.pi - abertura, colunas)
        topo = aro[np.round(ang / (2 * np.pi) * 256).astype(int) % 256]
        d = np.stack([np.sin(ang), np.zeros(colunas), np.cos(ang)], 1)
        X = []
        for t in np.linspace(1, 0, linhas):  # de cima para baixo, como as outras peças
            sobe = (alto + bico * np.clip(-np.cos(ang), 0, 1)) * t
            X.append(topo + d * (abre * t ** 1.5 + 0.004 * np.sin(ang * 7) * t)[:, None] + np.stack([ang * 0, sobe, ang * 0], 1))
        X = np.stack(X)
        W = pesos_da_pele(c, X, abertura == 0, ('Neck', 'Spine2'), 3)
        self._guarda('gola', X, W, abertura == 0, lugar, solido=False, grosso=False)
        cam = X[0]
        self.pecas.append(tubo(cam, 0.005, W[0], 'beira', 5, 1.0, 0, abertura == 0))
        return X

    def cachecol(self, raio=0.030, alto=0.040, y=None, folga=0.020, voltas=2, lugar='tira', semente=1):
        """Lenço grosso enrolado no pescoço."""
        c = self.c
        rng = np.random.default_rng(semente)
        y = y or c.J['Neck'][1] + 0.022
        fora = []
        for k in range(voltas):
            n = 40
            a = 2 * np.pi * np.arange(n) / n
            base = anel(c, y, ('Neck', 'Head'), n, folga + raio + 0.010 * k, 0.03)
            f = rng.uniform(0, 6, 3)
            base[:, 1] += -0.040 * k + 0.012 * np.cos(a + f[0]) - 0.020 * np.cos(a) + 0.030 * k * np.sin(a * 1 + f[1]) * 0.4
            P = np.concatenate([self.c.P[self.c.de(*TRONCO, 'LeftShoulder', 'RightShoulder', 'Neck')]] + self.tronco)
            W = pesos_da_pele(c, base[:, None], False, ('Neck', 'Spine2'), 0)[:, 0]
            r = raio * (1 + 0.16 * np.sin(a * 3 + f[1]) + 0.08 * np.sin(a * 7 + f[2]))
            self.pecas.append(tubo(base, r, W, lugar, 8, 1.0 - 0.10 * k, 0.07, True, raio2=r * alto / raio))
            fora.append((base, W))
        return fora[-1]

    def colete(self, abre=0.30, esp=0.013, v0=0.0, v1=1.0, lugar='colete'):
        """Por cima da blusa, aberto na frente."""
        X, N, W = self.grades['blusa']
        L, C = X.shape[:2]
        n = 40
        u = np.linspace(abre, 2 * np.pi - abre, n) / (2 * np.pi) * C
        j = np.floor(u).astype(int)
        f = (u - j)[None, :, None]
        i0, i1 = int(v0 * (L - 1)), int(v1 * (L - 1)) + 1
        P, M, w = (G[i0:i1, j % C] * (1 - f) + G[i0:i1, (j + 1) % C] * f for G in (X, N, W))
        P = P + M * esp
        self._guarda('colete', P, w, False, lugar)
        for q in (0, -1):
            self.pecas.append(tubo(P[:, q], 0.005, w[:, q], 'beira', 5))

    def chapeu(self, perfil, aba=None, y=1.800, folga=0.022, colunas=44, incl=0.16, amassa=0.0, linhas_aba=5, faixa=0.020, semente=2):
        """Chapéu torneado e torto. `perfil`: [(altura, fração do raio da cabeça, desvio x, desvio z)] da ponta até a cabeça.
        `aba`: função do ângulo -> (largura, quanto a beira sobe). `incl`: cai para trás."""
        c = self.c
        self.eixo = eixo = c.J['Head'][2] + 0.03
        y = c.alt(y)
        ang = 2 * np.pi * np.arange(colunas) / colunas
        r0 = np.maximum(self.volta_da_cabeca(y - 0.02, ang), self.volta_da_cabeca(y + 0.02, ang)) + folga
        base = y + incl * np.cos(ang) * r0
        d = np.stack([np.sin(ang), np.cos(ang)], 1)
        X, v = [], []
        rng = np.random.default_rng(semente)
        f1, f2 = rng.uniform(0, 6, 2)
        for q, (h, f, dx, dz) in enumerate(perfil):
            r = r0 * f * (1 + amassa * np.sin(ang * 3 + f1 + h * 30) * (h > 0.02) + amassa * 0.5 * np.sin(ang * 5 + f2 - h * 47) * (h > 0.02))
            X.append(np.stack([d[:, 0] * r + dx, base * min(f * 2, 1) + (y - 0.0) * (1 - min(f * 2, 1)) + h, eixo + d[:, 1] * r + dz], 1))
            v.append(0.70 * q / (len(perfil) - 1))
        if aba:
            for q in range(1, linhas_aba + 1):
                t = q / linhas_aba
                w, sobe = (np.array(z) for z in zip(*[aba(a) for a in ang]))
                X.append(np.stack([d[:, 0] * (r0 + w * t), base + sobe * t ** 1.7, eixo + d[:, 1] * (r0 + w * t)], 1))
                v.append(0.70 + 0.30 * t)
        X = np.stack(X)
        W = np.broadcast_to(self.osso('Head'), X.shape[:2] + (len(c.nomes),)).copy()
        self._guarda('chapeu', X, W, True, 'cabeca', solido=False, nome_sup='elmo', escuro=0.72, v=np.repeat(np.array(v)[:, None], colunas, 1))
        if faixa:
            i = len(perfil) - 1
            cam = X[i] * 0.55 + X[i - 1] * 0.45
            cam = cam + np.stack([d[:, 0], ang * 0, d[:, 1]], 1) * 0.004
            self.pecas.append(tubo(cam, 0.005, W[0], 'beira', 6, 1.0, 0, True, nome_sup='elmo', raio2=faixa))
        return X

    def touca(self, borda, folga=0.016, linhas=13, colunas=44, prega=0.004, alto=0.022, rolo=0.008):
        """Pano justo na cabeça. `borda`: função do ângulo -> altura da beira."""
        c = self.c
        self.eixo = eixo = c.J['Head'][2] + 0.03
        cima = c.P[:, 1].max()
        ang = 2 * np.pi * np.arange(colunas) / colunas
        yb = c.alt(np.array([borda(a) for a in ang]))
        X = np.zeros((linhas, colunas, 3))
        for q, t in enumerate(np.linspace(0, 1, linhas)):
            y = yb + (cima + alto - yb) * np.cos(t * np.pi / 2)
            corte = cima - 0.10 * CABECA
            r = np.array([self.volta_da_cabeca(min(yy, corte), ang[k:k + 1])[0] for k, yy in enumerate(y)]) + folga
            r = r * np.sqrt(np.clip(1 - np.clip((y - corte) / (cima + alto - corte), 0, 1) ** 2, 0, 1))
            r = r + prega * np.sin(ang * 9 + 2.0 * np.sin(t * 4)) * min(t * 2, 1)
            X[q] = np.stack([np.sin(ang) * r, y, eixo + np.cos(ang) * r], 1)
        W = np.broadcast_to(self.osso('Head'), X.shape[:2] + (len(c.nomes),)).copy()
        self._guarda('chapeu', X, W, True, 'cabeca', solido=False, nome_sup='elmo', escuro=0.72)
        if rolo:
            self.pecas.append(tubo(X[-1], rolo, W[0], 'beira', 6, 1.0, 0, True, nome_sup='elmo'))
        return X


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


def mago(al):
    """Túnica até o chão com mangas em boca de sino, pelerine de pontas, gola alta e o chapéu pontudo caído."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.16, 2.45, 1.35, folga=0.016)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 1.02, 0.46, 1.00, curva=2.4)
    al.painel(cint + 0.01, 0.36, 0.13, 0.18)
    P, W = al.cinto(cint + 0.004, 0.006, 'tira', 0.0, alto=0.028)
    al.fivela(P, W, 0)
    for k, d in ((4, 0.36), (5, 0.47)):
        al.painel(cint + 0.01, cint - d, 0.045, 0.065, colunas=4, linhas=14, nome='ponta%d' % k, lugar='tira', dx=P[k][0] * 0.95)
    al.manta(lambda a: 0.235 + 0.075 * np.abs(np.cos(a * 4)) ** 1.5, 1.95)
    al.gola(0.105, 0.055, 0.55, bico=0.03, lugar='manta')
    al.chapeu([(0.40, 0.02, 0.05, -0.20), (0.405, 0.10, 0.04, -0.17), (0.385, 0.18, 0.02, -0.13), (0.345, 0.27, 0.0, -0.095), (0.29, 0.38, -0.012, -0.066), (0.23, 0.51, -0.014, -0.044),
               (0.17, 0.65, -0.010, -0.026), (0.11, 0.79, -0.004, -0.012), (0.055, 0.92, 0, -0.004), (0.02, 0.985, 0, 0), (0.0, 1.0, 0, 0)],
              lambda a: (0.120 + 0.012 * np.sin(a * 3 + 1), -0.020 + 0.022 * np.sin(a * 2 + 0.6) + 0.018 * np.cos(a * 3)), amassa=0.045)


def curandeira(al):
    """Vestido de duas saias, avental com o ramo, xale preso no peito e véu."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.15, 2.45, 1.30, folga=0.014)
    al.saia(cint + 0.006, 0.47, 1.95, 1.45, nome='sobre', lugar='colete', colunas=56, linhas=18, folga=0.016)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 0.99, 0.46, 0.52)
    al.painel(cint + 0.01, 0.40, 0.22, 0.27, colunas=11)
    P, W = al.cinto(cint + 0.004, 0.006, 'couro', 0.0, alto=0.018)
    al.fivela(P, W, 0, 0.020, 0.019)
    for u in (0.20, 0.27):
        al.aplique('sobre', u, 0.13, 0.030, 0.085, 0.030, redondo=0.8)
    al.manta(lambda a: 0.30 + 0.13 * np.clip(-np.cos(a), 0, 1) ** 2 + 0.11 * np.clip(np.cos(a), 0, 1) ** 4, 1.95)
    X, N, W = al.grades['manta']
    al.botao(X[5, 0] + N[5, 0] * 0.004, N[5, 0], W[5, 0], 0.026)
    al.capuz(fundo=0.014, bico=0.0, larga=0.024, base=0.075, rosto=(0.118, 1.705, 0.135), rolo=0.009)


def fundidor(al):
    """Camisa de manga arregaçada, avental comprido de couro, lenço amarrado na cabeça."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.76, 1.45, 1.25, linhas=12, folga=0.018)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 0.50, 0.47, 0.43, linhas=10, sobra=1.10, curva=1.0)
    for lado in ('Left', 'Right'):
        X, N, W = al.grades['manga' + lado]
        for k in (0, 1):  # as duas voltas da manga arregaçada
            al.pecas.append(tubo(X[-1 - k] + N[-1 - k] * 0.004, 0.015, W[-1 - k], 'manga', 6, 1.05 - 0.2 * k, 0, True))
    al.manta(lambda a: 0.215 + 0.05 * np.cos(a) ** 2, 1.62, escuro=0.7)
    y0 = J['Spine2'][1] + 0.03
    al.painel(y0, 0.30, 0.29, 0.58, colunas=17, linhas=26, cola=1)
    X, N, W = al.grades['painel']
    for j, l in ((1, -1), (-2, 1)):  # as alças: do peito, por cima do ombro, às costas
        a = X[0, j]
        l = np.sign(a[0])
        cam = np.array([a, [l * 0.115, a[1] + 0.07, a[2] - 0.01], [l * 0.105, J['Neck'][1] - 0.005, 0.02], [l * 0.10, J['Neck'][1] - 0.01, -0.06], [l * 0.06, J['Spine2'][1] + 0.06, -0.18], [-l * 0.04, cint + 0.02, -0.17]])
        t = np.linspace(0, 5, 26)
        cam = np.stack([np.interp(t, range(6), cam[:, k]) for k in range(3)], 1)
        cam = alisar(cam[:, None], False, 6)[:, 0]
        cam, Wc = al.encosta(cam, 0.013)
        cam, Wc = al.encosta(alisar(cam[:, None], False, 5)[:, 0], 0.008)
        al.pecas.append(lamina(cam, 0.034, np.cross(np.gradient(cam, axis=0), al.fora(cam)), Wc, 'couro', 0.0, 4, 1.0, grosso=True))
        al.botao(a + N[0, j] * 0.006 + [0, -0.012, 0], N[0, j], W[0, j], 0.011)
    P, W = al.cinto(cint + 0.004, 0.007, 'couro', 0.0, alto=0.030)
    al.fivela(P, W, 0, 0.034, 0.032, 0.006)
    al.aplique('saia', 0.25, 0.26, 0.055, 0.20, 0.034, redondo=0.6)
    al.touca(lambda a: 1.742 + 0.052 * np.cos(a) - 0.012 * np.cos(2 * a))
    X, N, W = al.grades['chapeu']
    k = X.shape[1] // 2
    p = X[-1, k] + N[-1, k] * 0.010
    al.pecas.append(tubo(p + np.array([[-0.026, 0.004, 0], [-0.012, 0.012, -0.012], [0.012, 0.012, -0.012], [0.026, 0.004, 0]]), [0.006, 0.016, 0.016, 0.006], W[-1, :4], 'beira', 6, 1.0, nome_sup='elmo'))
    for d, c in (((0.55, 0.1, -1.0), 0.17), ((-0.45, 0.0, -1.0), 0.14)):
        al.fita(p, d, c, 0.050, W[-1, k], 'cabeca', 'elmo')


def batedor(al):
    """Túnica curta, lenço de ponta no peito, chapéu de bico com pena e correia da bolsa."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.64, 1.75, 1.30, linhas=16, folga=0.018)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 0.97, 0.45, 0.31, curva=1.0)
    P, W = al.cinto(cint + 0.004, 0.006, 'couro', 0.0, alto=0.022)
    al.fivela(P, W, 0)
    p = al.aplique('saia', 0.74, 0.26, 0.060, 0.22, 0.034, redondo=0.5)
    al.bolso('saia', 0.24, 0.22, 0.034, 0.16, 0.026)
    al.manta(lambda a: 0.19 + 0.17 * np.clip(np.cos(a), 0, 1) ** 3 + 0.10 * np.clip(-np.cos(a), 0, 1) ** 3, 1.62)
    al.tira(1.23, 0.21, 0.9, 0.018)
    base, W = al.cachecol(0.024, 0.032, voltas=2)
    for d, c in (((0.35, 0.1, -1.0), 0.34), ((-0.15, 0.0, -1.0), 0.27)):
        al.fita(base[21] + [0, 0, -0.01], d, c, 0.085, W[21], fim=1.3)
    al.chapeu([(0.112, 0.03, 0, -0.045), (0.112, 0.35, 0, -0.035), (0.100, 0.62, 0, -0.022), (0.075, 0.82, 0, -0.010), (0.045, 0.94, 0, -0.003), (0.018, 0.99, 0, 0), (0.0, 1.0, 0, 0)],
              lambda a: (0.045 + 0.105 * np.clip(np.cos(a), 0, 1) ** 2.2, 0.050 * (1 - np.clip(np.cos(a), 0, 1) ** 1.2) - 0.022 * np.clip(np.cos(a), 0, 1) ** 4), incl=0.10, amassa=0.02, faixa=0.014)
    X, N, W = al.grades['chapeu']
    al.pluma(X[4, 9] + N[4, 9] * 0.004, (0.32, 0.55, -0.55), 0.27, 0.062, W[0, 0], (0.10, -0.12, -0.45))


def andarilho(al):
    """Poncho comprido, cachecol grosso e chapéu de aba larga."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.62, 1.70, 1.25, linhas=16, folga=0.018)
    al.mangas(0.10, 0.98, 0.45, 0.36, curva=1.0)
    al.manta(lambda a: 0.38 + 0.33 * np.abs(np.cos(a)) ** 1.5, 2.55, colunas=80, linhas=22, entre=0.020)
    X, N, W = al.grades['manta']
    for k in range(0, X.shape[1], 2):  # franja
        d = np.array([0, -1.0, 0]) + N[-1, k] * 0.12
        cam = X[-1, k] + d * np.linspace(0, 0.045, 3)[:, None]
        al.pecas.append(lamina(cam, [0.012, 0.011, 0.003], np.cross(d, N[-1, k]), np.repeat(W[-1, k][None], 3, 0), 'corda', 0, 2))
    base, W = al.cachecol(0.034, 0.044, voltas=2)
    al.fita(base[34] + [0, -0.01, 0.02], (-0.25, 0.1, 1.0), 0.44, 0.105, W[34], fim=1.1, cai=0.90)
    al.fita(base[19] + [0, 0, -0.01], (0.2, 0.1, -1.0), 0.50, 0.105, W[19], fim=1.15)
    al.chapeu([(0.118, 0.03, 0, 0.0), (0.112, 0.34, 0, 0.0), (0.122, 0.60, 0, -0.004), (0.108, 0.80, 0, -0.004), (0.065, 0.92, 0, 0), (0.022, 0.985, 0, 0), (0.0, 1.0, 0, 0)],
              lambda a: (0.150 + 0.010 * np.sin(a * 2 + 1), -0.014 + 0.026 * np.cos(2 * a + np.pi) + 0.010 * np.sin(a * 3)), amassa=0.02, faixa=0.018)
    X, N, W = al.grades['chapeu']
    al.pluma(X[4, 34] + N[4, 34] * 0.004, (-0.35, 0.55, -0.45), 0.17, 0.040, W[0, 0], (-0.10, -0.10, -0.35))


def armadilheiro(al):
    """Casaco aberto cheio de bolsos, com pala e gola em pé, corda no quadril e gorro de orelheiras."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.46, 1.90, 1.25, folga=0.016, abre=0.13, colunas=60)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004, sobra=1.06, roda=1.08)
    al.mangas(0.10, 0.96, 0.47, 0.42, curva=1.0)
    for lado in ('Left', 'Right'):
        X, N, W = al.grades['manga' + lado]
        al.pecas.append(tubo(X[-2] + N[-2] * 0.003, 0.010, W[-2], 'beira', 6, 1.0, 0, True, raio2=0.026))
    al.painel(J['Spine2'][1] + 0.02, cint, 0.05, 0.05, colunas=3, linhas=8, lugar='couro', saia=False, cola=7)
    X, N, W = al.grades['painel']
    for i in (1, 3, 5):
        al.botao(X[i, 1] + N[i, 1] * 0.005, N[i, 1], W[i, 1], 0.010)
    for u in (0.135, 0.865):
        al.bolso('saia', u, 0.42, 0.058, 0.15, 0.011)
        al.bolso('blusa', u - 0.02 if u < 0.5 else u + 0.02, 0.52, 0.050, 0.22, 0.010)
    for u in (0.30, 0.70):
        al.bolso('saia', u, 0.50, 0.050, 0.13, 0.013)
    P, W = al.cinto(cint + 0.004, 0.007, 'couro', 0.0, alto=0.026)
    al.fivela(P, W, 0, 0.030, 0.028)
    al.manta(lambda a: 0.225 + 0.035 * np.cos(a) ** 2, 1.70, abre=0.06)
    X, W = al.tira(1.235, 0.20, -0.9, 0.022)
    al.gola(0.075, 0.034, 0.42, bico=0.012, lugar='manta')
    # o rolo de corda, no quadril
    p, n, w = al.aplique('saia', 0.255, 0.08, 0.02, 0.03, 0.012)
    a = 2 * np.pi * np.arange(18) / 18
    x = np.cross([0, 1.0, 0], n)
    for k in range(3):
        r = 0.070 - 0.006 * k
        cam = p + n * (0.010 + 0.011 * k) + np.array([0, -0.075 - 0.004 * k, 0]) + x * np.sin(a)[:, None] * r + np.array([0, 1.0, 0]) * np.cos(a)[:, None] * r * 1.15
        al.pecas.append(tubo(cam, 0.0085, np.repeat(w[None], 18, 0), 'corda', 5, 1.0, 0.18, True))
    al.touca(lambda a: 1.800 - 0.012 * (1 - np.cos(a)) - 0.135 * np.exp(-((np.abs(np.angle(np.exp(1j * a))) - 1.62) / 0.42) ** 2) - 0.05 * np.clip(-np.cos(a), 0, 1), folga=0.018, prega=0.0, rolo=0.012, colunas=56)


def bardo(al):
    """Camisa bufante, colete bordado, capa curta e boina de pluma."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.70, 1.75, 1.60, linhas=14, folga=0.018)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004, sobra=1.10, roda=1.12)
    al.colete(0.30)
    al.mangas(0.10, 0.93, 0.52, 0.66, curva=0.8, sobra=1.12)
    for lado in ('Left', 'Right'):  # o punho aperta a manga
        X, N, W = al.grades['manga' + lado]
        co, pu = J[lado + 'ForeArm'], J[lado + 'Hand']
        p = co + (pu - co) * 0.93
        r = X[-1] - X[-1].mean(0)
        r /= np.linalg.norm(r, axis=1, keepdims=True)
        for k, (d, l) in enumerate(((0.0, 0.049), (0.05, 0.056))):
            anel_ = p + (pu - co) * (d - 0.02) + r * l
            al.pecas.append(tubo(anel_, 0.010 - 0.003 * k, W[-1], 'beira' if k == 0 else 'manga', 6, 1.0, 0, True, raio2=0.014))
    P, W = al.cinto(cint + 0.004, 0.006, 'couro', 0.0, alto=0.020)
    al.fivela(P, W, 0)
    al.manta(lambda a: 0.17 + 0.42 * np.clip(-np.cos(a), 0, 1) ** 0.8 + 0.12 * np.abs(np.sin(a)), 2.15, linhas=20, abre=0.16)
    al.gola(0.050, 0.045, 0.30, lugar='blusa')
    al.cordao()
    al.chapeu([(0.118, 0.03, 0.040, -0.030), (0.128, 0.45, 0.045, -0.032), (0.126, 0.90, 0.045, -0.032), (0.106, 1.26, 0.040, -0.030), (0.070, 1.46, 0.030, -0.024), (0.036, 1.42, 0.018, -0.014),
               (0.012, 1.18, 0.006, -0.005), (0.0, 1.0, 0, 0), (-0.018, 1.0, 0, 0)], None, amassa=0.035, incl=0.18, y=1.812, faixa=0.013)
    X, N, W = al.grades['chapeu']
    al.pluma(X[6, 7] + N[6, 7] * 0.006, (0.42, 0.62, 0.05), 0.36, 0.085, W[0, 0], (0.10, -0.42, -0.75))


def cacador(al):
    """Capuz e manto cobertos de folhas por cima da túnica curta."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.60, 1.75, 1.25, linhas=16, folga=0.018)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004)
    al.mangas(0.10, 0.97, 0.45, 0.32, curva=1.0)
    P, W = al.cinto(cint + 0.004, 0.006, 'couro', 0.0, alto=0.024)
    al.fivela(P, W, 0)
    al.bolso('saia', 0.21, 0.22, 0.036, 0.17, 0.028)
    al.aplique('saia', 0.78, 0.24, 0.050, 0.20, 0.030, redondo=0.6)
    al.manta(lambda a: 0.31 + 0.20 * np.clip(-np.cos(a), 0, 1) ** 1.5 + 0.03 * np.cos(a) ** 2, 2.05, linhas=16)
    al.folhas('manta', (0.36, 0.52, 0.68, 0.84), 20, 0.090, 0.052)
    al.folhas('manta', (0.97,), 22, 0.085, 0.050, 0.15, semente=5)
    al.capuz(bico=0.075, larga=0.026)
    al.folhas('capuz', (0.86, 0.97), 13, 0.080, 0.046, 0.30, de=0.03, semente=8)
    al.folhas('capuz', (0.30,), 5, 0.070, 0.040, 0.45, de=0.10, semente=4, nome_sup='elmo')


def baluarte(al):
    """Tabardo comprido com a torre, por cima do acolchoado, e o rolo de pano na cabeça."""
    J = al.c.J
    cint = J['Spine'][1] + 0.005
    al.saia(cint, 0.50, 1.75, 1.20, linhas=18, folga=0.018)
    al.blusa(J['Spine2'][1] - 0.02, cint + 0.004, sobra=1.06, roda=1.08)
    al.mangas(0.10, 0.66, 0.47, 0.30, curva=1.0)  # acaba dentro da braçadeira
    al.painel(J['Spine2'][1] + 0.07, 0.27, 0.30, 0.42, colunas=15, linhas=28, cola=1, nome='frente', solido=False)
    al.painel(J['Spine2'][1] + 0.07, 0.27, 0.30, 0.42, lado=-1, colunas=15, linhas=28, cola=1, nome='costas', solido=False)
    P, W = al.cinto(cint + 0.004, 0.008, 'couro', 0.0, alto=0.032)
    al.fivela(P, W, 0, 0.036, 0.034, 0.006)
    al.bolso('saia', 0.25, 0.22, 0.036, 0.15, 0.026)
    al.manta(0.265, 1.90, colunas=96, linhas=11, folga=0.026, entre=0.016, recorte=lambda a: 0.80 + 0.20 * np.sqrt(np.abs(np.sin(a * 7))))
    al.gola(0.055, 0.020, 0.0, lugar='manta')
    # touca justa, o rolo em volta e a ponta do pano caída de um lado
    al.touca(lambda a: 1.800 + 0.012 * np.cos(a) - 0.03 * np.clip(-np.cos(a), 0, 1), folga=0.020, rolo=0, alto=0.050, prega=0.008)
    X, N, W = al.grades['chapeu']
    ang = 2 * np.pi * np.arange(X.shape[1]) / X.shape[1]
    r = 0.031 * (1 + 0.07 * np.sin(ang * 9))
    rolo = X[-1] + np.stack([np.sin(ang), np.full(len(ang), 0.7), np.cos(ang)], 1) * 0.016
    al.pecas.append(tubo(rolo, r, W[0], 'beira', 9, 1.0, 0.05, True, nome_sup='elmo'))
    p = rolo[12] + [0.012, 0.022, 0]
    al.fita(p, (0.9, 0.35, -0.2), 0.36, 0.105, W[0, 0], 'cabeca', 'elmo', cai=0.80, fim=1.35)
    al.aplique('chapeu', 0.0, 0.99, 0.018, 0.035, 0.046, 'metal', redondo=1.0)


COURO = 'couro_vinho'
ROUPAS = {
    # cores: (pano, barra, fio, {mudanças em BARRA}) de cada peça
    'roupa_sineiro': dict(costura=sineiro, saia=('vinho', 'acafrao', 'latao'), manta=('acafrao', 'vinho', 'latao'), manga=('vinho', 'acafrao', 'latao'),
                          blusa=('vinho', 'acafrao', 'latao'), cabeca=('acafrao', 'vinho', 'latao'),
                          painel=('acafrao', 'vinho', 'vinho'), emblema='sino', metal='latao', couro=COURO, corda='cru'),
    'roupa_mago': dict(costura=mago, saia=('indigo', 'noite', 'prata', dict(desenho='estrelas', rep=16, todo='salpico', linhas=6, faixa=0.86, ar=1.0)),
                       manta=('noite', 'indigo', 'prata', dict(desenho='', faixa=0.90)), manga=('indigo', 'noite', 'prata', dict(faixa=0.84, desenho='estrelas', rep=7)),
                       blusa=('indigo', 'noite', 'prata'), cabeca=('indigo', 'noite', 'prata', dict(todo='salpico', rep=9, linhas=4, faixa=0.95, ar=1.3)),
                       painel=('noite', 'violeta_fosco', 'prata'), tira=('violeta_fosco', 'noite'), beira='violeta_fosco', emblema='lua', emblema_v=(0.72, 0.075), metal='prata', couro='couro_noite', corda='cru'),
    'roupa_curandeira': dict(costura=curandeira, saia=('ameixa', 'lilas', 'cru', dict(desenho='folhas', rep=30, faixa=0.86, gira=1)), colete=('lilas', 'ameixa', 'cru', dict(faixa=0.92, sombra=0.08)),
                             manta=('salvia', 'cru', 'salvia', dict(desenho='folhas', rep=30, faixa=0.80)), manga=('lilas', 'ameixa', 'cru', dict(faixa=0.88)), blusa=('lilas', 'ameixa', 'cru'),
                             cabeca=('lilas', 'ameixa', 'cru', dict(luz=0.22)), painel=('cru', 'cru', 'salvia'), painel_luz=0.26, emblema='ramo', emblema_v=(0.50, 0.17), emblema_l=0.60, beira='lilas', metal='prata', couro=COURO, corda='cru'),
    'roupa_fundidor': dict(costura=fundidor, saia=('cru', 'cru', 'castanho', dict(faixa=1.0)), manta=('cru', 'cru', 'castanho', dict(faixa=1.0, luz=0.10)), manga=('cru', 'cru', 'cru', dict(faixa=1.0, luz=0.10)),
                           blusa=('cru', 'cru', 'cru', dict(luz=0.10)), cabeca=('ferrugem', 'carvao', 'cru', dict(faixa=1.0, todo='salpico', rep=14, linhas=5)), painel=('castanho', 'couro_preto', 'brasa'),
                           emblema='chama', emblema_v=(0.185, 0.085), emblema_l=0.36, beira='ferrugem', metal='ferro', couro='couro_preto', corda='cru'),
    'roupa_batedor': dict(costura=batedor, saia=('ocre', 'castanho', 'ocre', dict(desenho='zigue', rep=26, faixa=0.84)), manta=('ferrugem', 'castanho', 'ocre', dict(desenho='zigue', rep=30, faixa=0.84)),
                          manga=('ocre', 'castanho', 'ocre', dict(faixa=0.88)), blusa=('ocre', 'castanho', 'ocre'), cabeca=('castanho', 'castanho', 'ocre', dict(faixa=0.97)), painel=('ferrugem', 'castanho', 'ocre'),
                          tira=('ferrugem', 'castanho'), folha=('ferrugem', 'cru'), beira='ferrugem', emblema='', metal='latao', couro=COURO, corda='cru'),
    'roupa_andarilho': dict(costura=andarilho, saia=('castanho', 'castanho', 'cru', dict(faixa=1.0)), manta=('azul', 'azul_noite', 'cru', dict(todo='faixas', linhas=3.0, rep=40, faixa=0.93, desenho='', luz=0.08)),
                            manga=('cru', 'castanho', 'cru', dict(faixa=0.92)), cabeca=('castanho', 'castanho', 'cru', dict(faixa=0.97)), painel=('azul_noite', 'cru', 'cru'), tira=('ferrugem', 'cru'), listras=7,
                            folha=('azul', 'cru'), beira='azul_noite', emblema='', metal='latao', couro=COURO, corda='cru'),
    'roupa_armadilheiro': dict(costura=armadilheiro, saia=('verde', 'verde', 'musgo', dict(faixa=0.95, desenho='', lados=0.02)), manta=('verde_escuro', 'castanho', 'musgo', dict(faixa=0.88, desenho='')),
                               manga=('verde', 'castanho', 'musgo', dict(faixa=1.0)), blusa=('verde', 'castanho', 'musgo'), cabeca=('castanho', 'castanho', 'cru', dict(faixa=1.0)), painel=('verde', 'castanho', 'musgo'),
                               beira='cru', emblema='', metal='latao', couro=COURO, corda='cru'),
    'roupa_bardo': dict(costura=bardo, saia=('roxo', 'carmim', 'ouro_velho', dict(desenho='flor', rep=22, faixa=0.80)), manta=('carmim', 'roxo', 'ouro_velho', dict(desenho='flor', rep=30, faixa=0.84)),
                        manga=('cru', 'cru', 'cru', dict(faixa=1.0, luz=0.14)), blusa=('cru', 'cru', 'cru', dict(luz=0.14)), colete=('roxo', 'carmim', 'ouro_velho', dict(todo='flor', rep=12, linhas=4, faixa=0.90, lados=0.05, um=1)),
                        cabeca=('roxo', 'carmim', 'ouro_velho', dict(faixa=1.0)), painel=('roxo', 'carmim', 'ouro_velho'), folha=('cru', 'carmim'), beira='ouro_velho', emblema='', metal='latao', couro=COURO, corda='cru'),
    'roupa_cacador': dict(costura=cacador, saia=('castanho', 'musgo', 'cru', dict(desenho='folhas', rep=28, faixa=0.84)), manta=('musgo', 'musgo', 'musgo', dict(faixa=1.0, luz=-0.06)),
                          manga=('castanho', 'musgo', 'cru', dict(faixa=0.88)), blusa=('castanho', 'musgo', 'cru'), cabeca=('musgo', 'castanho', 'musgo', dict(faixa=1.0)), painel=('musgo', 'castanho', 'cru'),
                          folha=('folhagem', 'musgo'), beira='castanho', emblema='', metal='latao', couro=COURO, corda='cru'),
    'roupa_baluarte': dict(costura=baluarte, saia=('carvao', 'azul_noite', 'azul_aco', dict(todo='trama', rep=22, linhas=5, faixa=0.94, desenho='', fraco=0.35)), manta=('azul_noite', 'azul_noite', 'prata', dict(faixa=0.90, desenho='')),
                           manga=('carvao', 'azul_noite', 'azul_aco', dict(todo='trama', rep=8, linhas=7, faixa=0.92, fraco=0.35)), blusa=('carvao', 'azul_noite', 'azul_aco'), cabeca=('azul_noite', 'azul_noite', 'prata', dict(faixa=0.94)),
                           painel=('azul_aco', 'azul_noite', 'prata'), emblema='torre', emblema_v=(0.58, 0.145), emblema_l=0.66, beira='azul_aco', metal='prata', couro='couro_cinza', corda='cru'),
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
    if nome == 'lua':
        lua = (1 - suave(0.72, 0.78, np.hypot(x, y))) * suave(0.60, 0.66, np.hypot(x - 0.34, y + 0.10))
        return np.maximum(lua, estrela(x - 0.36, y + 0.06, 0.40))
    if nome == 'ramo':
        fora = (1 - suave(0.03, 0.07, np.abs(x - 0.06 * np.sin(y * 3)))) * (np.abs(y) < 0.98)
        for i, yy in enumerate((-0.92, -0.45, -0.45, 0.05, 0.05, 0.52, 0.52)):
            l = 0 if i == 0 else (1 if i % 2 else -1)
            g = l * 0.95
            a, b = x - l * 0.34, y - yy + 0.10
            fora = np.maximum(fora, folhinha((a * np.cos(g) + b * np.sin(g)) / 0.34, (-a * np.sin(g) + b * np.cos(g)) / -0.36))
        return fora
    if nome == 'chama':
        t = (1 - y) / 2
        larg = 0.62 * np.sin(np.pi * np.clip(t, 0, 1) ** 0.62) * (1 - 0.35 * t)
        d = np.abs(x - 0.16 * np.sin(t * 5.5)) - larg
        dentro = np.abs(x - 0.10 * np.sin(t * 6)) - 0.45 * larg * (t < 0.55) * (1 - t)
        return (1 - suave(-0.03, 0.03, d)) * (t > 0) * (t < 1) * suave(-0.03, 0.04, dentro)
    if nome == 'torre':
        ax = np.abs(x)
        corpo = (ax < 0.42 - 0.05 * (y < 0.9)) & (y > -0.35) & (y < 0.95)
        alto = (ax < 0.62) & (y > -0.62) & (y < -0.30)
        ameia = (ax < 0.62) & (y > -0.95) & (y < -0.60) & ((ax < 0.14) | ((ax > 0.34) & (ax < 0.62)))
        porta = (ax < 0.17) & (y > 0.42 - 0.10 * np.sqrt(np.clip(1 - (ax / 0.17) ** 2, 0, 1))) & (y < 0.96)
        olho = (ax < 0.07) & (np.abs(y - 0.02) < 0.14)
        return ((corpo | alto | ameia) & ~porta & ~olho & ~((np.abs(y + 0.30) < 0.03) & (ax < 0.62))).astype(np.float32)
    return np.zeros_like(x)


# Como a barra de cada peça sai quando a roupa não diz nada. rep: quantas vezes o desenho cabe na volta.
BARRA = {'saia': dict(faixa=0.835, desenho='ondas', rep=22, luz=0.07, sombra=0.12, torto=1), 'manta': dict(faixa=0.745, desenho='losango', rep=32, luz=0.13, sombra=0.06, torto=2),
         'manga': dict(faixa=0.86, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2), 'blusa': dict(faixa=1.0, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2),
         'colete': dict(faixa=1.0, desenho='', rep=10, luz=0.04, sombra=0.0, torto=2), 'cabeca': dict(faixa=0.90, desenho='', rep=24, luz=0.11, sombra=0.05, torto=2)}


def estrela(x, y, r, pontas=4):
    """Estrela de `pontas` em volta de (0, 0)."""
    a = np.arctan2(x, -y)
    raio = np.hypot(x, y)
    k = np.abs(((a / (2 * np.pi) * pontas) % 1) - 0.5) * 2  # 1 na ponta
    return 1 - suave(0.9, 1.1, raio / (r * (0.30 + 0.70 * k ** 2.5)))


def folhinha(x, y):
    """Folha em pé, de -1 a 1, com a nervura."""
    larg = 0.52 * np.sqrt(np.clip(1 - y * y, 0, 1)) * (1 + 0.35 * y)
    m = 1 - suave(-0.06, 0.06, np.abs(x) - larg)
    return m * (1 - 0.8 * (1 - suave(0.03, 0.08, np.abs(x))) * (y > -0.7))


def desenho(nome, u, w, k):
    """O bordado: 0 a 1. `u` dá a volta na peça; `w` desce (na barra, de 0 a 1 dentro dela)."""
    x = np.abs(((u * k['rep']) % 1) - 0.5) * 2
    if nome == 'ondas':
        return np.maximum.reduce([1 - suave(0.06, 0.14, np.abs(np.hypot(x * 0.55, (1 - w) * 0.86) - rr)) for rr in (0.34, 0.66)])
    if nome == 'losango':
        return 1 - suave(0.40, 0.60, x * 1.3 + np.abs(w - 0.5) * 2)
    if nome == 'zigue':
        return np.maximum.reduce([1 - suave(0.09, 0.17, np.abs(w - c - 0.38 * (x - 0.5))) for c in (0.30, 0.68)])
    if nome == 'estrelas':
        s = ((u * k['rep']) % 1 - 0.5) * 2
        return np.maximum(estrela(s, (w - 0.5) * 1.5, 0.72), 1 - suave(0.05, 0.10, np.hypot(np.abs(s) - 1, (w - 0.5) * 1.5)))
    if nome == 'folhas':
        s = ((u * k['rep']) % 1 - 0.5) * 2
        g = 0.9 * (1 if k.get('gira', 1) else 0)
        yy, xx = s * np.cos(g) - (w - 0.5) * 1.6 * np.sin(g), s * np.sin(g) + (w - 0.5) * 1.6 * np.cos(g)
        return folhinha(xx / 0.8, yy / 0.86)
    if nome == 'chama':
        return (1 - suave(-0.05, 0.05, (1 - w) - 0.15 - 0.75 * (1 - x) ** 1.6)) * (1 - (1 - suave(-0.05, 0.05, (1 - w) - 0.36 * (1 - x) ** 1.4)) * 0.8)
    if nome == 'ameia':
        return suave(-0.03, 0.03, w - np.where(x < 0.5, 0.12, 0.50))
    if nome == 'flor':
        s = ((u * k['rep']) % 1 - 0.5) * 2
        t = (w - 0.5) * 1.7
        petala = 1 - suave(0.9, 1.1, np.hypot(s, t) / (0.42 + 0.24 * np.cos(np.arctan2(t, s) * 5)))
        return np.maximum(petala * (1 - (1 - suave(0.10, 0.16, np.hypot(s, t)))), 1 - suave(0.06, 0.12, np.hypot(np.abs(s) - 1, t)))
    if nome == 'trama':  # xadrez miúdo, como acolchoado
        y = np.abs(((w * k['linhas']) % 1) - 0.5) * 2
        return np.maximum(1 - suave(0.05, 0.13, np.abs(x - y)), 1 - suave(0.05, 0.13, np.abs(x + y - 1)))
    if nome == 'salpico':  # estrelas soltas no pano inteiro
        U, V = u * k['rep'], w * k['linhas']
        U = U + 0.5 * (np.floor(V) % 2)
        i, j = np.floor(U) % k['rep'], np.floor(V)
        h = lambda q: np.modf(np.abs(np.sin(i * 12.9898 + j * 78.233 + q) * 43758.547))[0]  # noqa: E731
        s, t = (U % 1 - 0.5 - (h(1) - 0.5) * 0.5) * 2, (V % 1 - 0.5 - (h(2) - 0.5) * 0.4) * 2
        g = 0.16 + 0.30 * h(3) ** 2
        return estrela(s * k.get('ar', 1), t, g * 1.5) * (h(4) > 0.18)
    if nome == 'faixas':  # listras deitadas de poncho, com um zigue no meio
        t = (w * k['linhas']) % 1
        z = 1 - suave(0.05, 0.10, np.abs(t - 0.5 - 0.10 * (x - 0.5) * 2))
        return np.maximum.reduce([1 - suave(0.02, 0.045, np.abs(t - 0.22)), 1 - suave(0.02, 0.045, np.abs(t - 0.78)), z])
    return np.zeros_like(u)


def arrumar(id_):
    """Onde cada peça desta roupa fica na pintura."""
    LUGAR.clear()
    LUGAR.update(LUGAR_PADRAO, **ROUPAS[id_].get('lugar', {}))


def pintar(id_):
    r = ROUPAS[id_]
    arrumar(id_)
    if 'pinta' in r:  # os trajes sombrios têm oficina própria (roupas_sombrias.py)
        r['pinta'](id_, r)
        return
    LADO, z = r.get('lado', globals()['LADO']), r.get('lado', globals()['LADO']) // globals()['LADO']  # noqa: N806
    rng = np.random.default_rng(sum(map(ord, id_)))
    V, U = np.mgrid[0:LADO, 0:LADO].astype(np.float32) / LADO
    miudo = 0.6 * pinceladas(rng, LADO, 46 * z, 9 * z) + 0.4 * pinceladas(rng, LADO, 110 * z, 22 * z)
    largo = pinceladas(rng, LADO, 90 * z, 60 * z)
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
        k = dict(BARRA.get(l, BARRA['blusa']), **k)
        m, u, v = onde(l)
        por(m, rampa(pano, np.clip(base + k['luz'] - k['sombra'] * v, 0.05, 0.94)))
        if k.get('todo'):
            por(m, rampa(fio, np.clip(base + 0.12, 0.05, 0.95)), desenho(k['todo'], u, (v * k['linhas']) % 1 if k.get('um') else v, k) * gasto * k.get('fraco', 1))
        f = k['faixa']
        if f >= 1:
            continue
        vv = v + 0.006 * (largo - 0.5) * k['torto']
        por(m, rampa(barra, np.clip(base - 0.01, 0.05, 0.9)), suave(f - 0.004, f + 0.004, vv))
        if k.get('lados'):  # a barra sobe pelas duas beiras da frente
            por(m, rampa(barra, np.clip(base - 0.01, 0.05, 0.9)), 1 - suave(k['lados'], k['lados'] * 1.15, np.minimum(u, 1 - u)))
        e = (1 - f) * 0.045  # a grossura do fio
        fios = np.maximum(1 - suave(e, e * 2, np.abs(vv - f - (1 - f) * 0.10)), 1 - suave(e, e * 2, np.abs(vv - 1 + (1 - f) * 0.18)))
        w = (vv - f - (1 - f) * 0.14) / ((1 - f) * 0.64)
        d = desenho(k['desenho'], u, w, k) * (w > 0) * (w < 1)
        por(m, rampa(fio, np.clip(base + 0.11, 0.05, 0.95)), np.maximum(fios, d * 0.9) * gasto * (vv > f))
    # painel, com o emblema (0,17 m de largura; o comprimento muda pouco de uma roupa para outra)
    m, u, v = onde('painel')
    x = u * 2 - 1
    por(m, rampa(r['painel'][0], np.clip(base + r.get('painel_luz', 0.05) - 0.08 * v, 0.05, 0.92)))
    por(m, rampa(r['painel'][1], np.clip(base - 0.02, 0.05, 0.9)), np.maximum(suave(0.74, 0.78, np.abs(x)), suave(0.925, 0.935, v)))
    fio = (1 - suave(0.02, 0.05, np.abs(np.abs(x) - 0.66))) * (v < 0.905)
    onde_, meia = r.get('emblema_v', (0.70, 0.13))
    em = np.maximum(emblema(r['emblema'], x / r.get('emblema_l', 0.72), (v - onde_) / meia), (1 - suave(0.004, 0.010, np.abs(v - 0.90))) * (np.abs(x) < 0.68))
    por(m, rampa(r['painel'][2], np.clip(base + 0.06, 0.05, 0.95)), np.maximum(fio, em) * gasto)
    m, u, v = onde('tira')
    c = r.get('tira', r['painel'])
    por(m, rampa(c[0], np.clip(base + 0.04, 0.05, 0.9)))
    if r.get('listras'):
        por(m, rampa(c[1], np.clip(base, 0.05, 0.9)), suave(0.30, 0.36, np.abs(((v * r['listras']) % 1) - 0.5) * 2 * 0.62))
    m, u, v = onde('folha', 0.006)
    if 'folha' in r:  # a folha (ou a pena): nervura no meio, riscos para as beiras
        x = np.abs(u * 2 - 1)
        por(m, rampa(r['folha'][0], np.clip(base + 0.10 - 0.16 * v + 0.10 * np.sin((v * 9 - x * 1.5) * 2 * np.pi) * suave(0.1, 0.5, x), 0.05, 0.95)))
        por(m, rampa(r['folha'][1], np.clip(base + 0.12, 0.05, 0.95)), (1 - suave(0.06, 0.16, x)) * 0.9)
    m, u, v = onde('metal', 0.01)
    por(m, rampa(r['metal'], np.clip(base + 0.06 + 0.10 * np.sin(u * 12), 0.05, 0.95)))
    m, u, v = onde('couro', 0.01)
    por(m, rampa(r['couro'], np.clip(base, 0.05, 0.95)))
    m, u, v = onde('beira', 0.01)
    por(m, rampa(r.get('beira', r['cabeca'][1]), np.clip(base + 0.05, 0.05, 0.95)))
    m, u, v = onde('corda', 0.01)
    por(m, rampa(r['corda'], np.clip(0.52 + 0.30 * np.sin((u * 2 + v * 8) * 2 * np.pi) + 0.25 * (miudo - 0.5), 0.05, 0.95)))
    im = Image.fromarray((np.clip(fora, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(3))
    im.save(os.path.join(SAIDA, id_ + '__enfeites.jpg'), quality=90, subsampling=0)


# ------------------------------------------------------------------ o balanço
COLUNAS, LINHAS = 12, 4  # os pontos que balançam em volta da saia, da cintura à barra
COLUNAS_CAPA, LINHAS_CAPA = 5, 5


def balanco(al):
    """Para scripts/pano_vivo.gd: os pontos do pano que ele calcula (em anéis da cintura à barra e, na capa, em faixas dos
    ombros à barra) e, em cada vértice, entre quais ele está: coluna, linha (0 = preso) e grade (0 saia, 1 capa)."""
    c, soltas = al.c, [p for p in al.pecas if p.solta]
    alto, eixo = c.J['LeftUpLeg'][1] + 0.05, c.J['LeftUpLeg'][2]
    saia = [p for p in soltas if p.grade is None]
    P = np.concatenate([p.P for p in saia])
    P = P[P[:, 1] < alto]
    fora = []
    for p in al.pecas:
        p.C = np.zeros((len(p.P), 3), np.float32)
    if len(P) > 200 and alto - np.percentile(P[:, 1], 2) > 0.12:
        baixo = np.percentile(P[:, 1], 2)
        a, r = np.arctan2(P[:, 0], P[:, 2] - eixo), np.hypot(P[:, 0], P[:, 2] - eixo)
        X = np.zeros((LINHAS + 1, COLUNAS, 3))
        for i in range(LINHAS + 1):
            y = alto + (baixo - alto) * i / LINHAS
            raio = np.full(COLUNAS, np.nan)
            for j in range(COLUNAS):
                d = np.abs((a - 2 * np.pi * j / COLUNAS + np.pi) % (2 * np.pi) - np.pi)
                m = (d < 0.30) & (np.abs(P[:, 1] - y) < 0.05)
                if m.sum() > 3:
                    raio[j] = np.percentile(r[m], 60)
            ok = np.flatnonzero(~np.isnan(raio))  # onde não há pano (a abertura da frente), vai no meio dos vizinhos
            raio = np.interp(np.arange(COLUNAS), np.concatenate([ok - COLUNAS, ok, ok + COLUNAS]), np.tile(raio[ok], 3)) if len(ok) else np.hypot(X[i - 1, :, 0], X[i - 1, :, 2] - eixo)
            t = 2 * np.pi * np.arange(COLUNAS) / COLUNAS
            X[i] = np.stack([np.sin(t) * raio, np.full(COLUNAS, y), eixo + np.cos(t) * raio], 1)
        fora.append((X, pesos_da_saia(c, X, desce=al.desce), True))
        for p in saia:
            q = np.arctan2(p.P[:, 0], p.P[:, 2] - eixo) / (2 * np.pi) * COLUNAS % COLUNAS
            p.C = np.stack([q, np.clip((alto - p.P[:, 1]) / (alto - baixo) * LINHAS, 0, LINHAS), q * 0], 1)
    for p in soltas:
        if p.grade is None:
            continue
        X, W = p.grade
        nl, nc = X.shape[:2]
        i = np.round(np.linspace(0, nl - 1, LINHAS_CAPA + 1)).astype(int)
        j = np.round(np.linspace(0, nc - 1, COLUNAS_CAPA)).astype(int)
        fora.append((X[i][:, j], W[i][:, j], False))
        k = perto(p.P, X.reshape(-1, 3))
        p.C = np.stack([k % nc / (nc - 1) * (COLUNAS_CAPA - 1), k // nc / (nl - 1) * LINHAS_CAPA, k * 0 + 1.0], 1)
    r = []
    for X, W, volta in fora:
        X, W = X.reshape(-1, 3), W.reshape(-1, W.shape[-1])
        i = np.argsort(-W, 1)[:, :4]
        w = np.take_along_axis(W, i, 1)
        r.append({'colunas': COLUNAS if volta else COLUNAS_CAPA, 'volta': volta, 'P': np.round(X, 4).ravel().tolist(), 'B': i.ravel().tolist(), 'W': np.round(w / w.sum(1, keepdims=True), 4).ravel().tolist()})
    return r


# ------------------------------------------------------------------
def costurar(tarefa):
    corpo, id_ = tarefa
    arrumar(id_)
    c = Corpo(corpo)
    al = ROUPAS[id_].get('alfaiate', Alfaiate)(c)
    ROUPAS[id_]['costura'](al)
    balancam = balanco(al)
    # quatro ossos por ponto, somando 1
    sup = {}
    for p in al.pecas:
        s = sup.setdefault(p.nome, dict(P=[], UV=[], tom=[], B=[], W=[], F=[], C=[], n=0))
        i = np.argsort(-p.W, 1)[:, :4]
        w = np.take_along_axis(p.W, i, 1)
        w = np.where(w < 0.02, 0, w)
        w /= w.sum(1, keepdims=True)
        s['P'].append(p.P); s['UV'].append(p.UV); s['tom'].append(p.tom); s['B'].append(i); s['W'].append(w); s['F'].append(p.F + s['n']); s['C'].append(p.C)
        s['n'] += len(p.P)
    fora = {'ossos': c.nomes, 'sup': {}, 'balanco': balancam}
    for nome, s in sup.items():
        fora['sup'][nome] = {k: np.round(np.concatenate(s[k]).ravel(), 5).tolist() for k in ('P', 'UV', 'tom', 'B', 'W', 'F', 'C')}
    os.makedirs(COSTURA, exist_ok=True)
    with open(os.path.join(COSTURA, '%s__%s.json' % (corpo, id_)), 'w') as f:
        json.dump(fora, f)
    return '%s %s: %d triângulos' % (corpo, id_, sum(len(s) // 3 for s in (x['F'] for x in fora['sup'].values())))


def main():
    import roupas_sombrias
    ROUPAS.update(roupas_sombrias.ROUPAS)
    quais = [a for a in sys.argv[1:] if not a.startswith('--')] or list(ROUPAS)
    for id_ in quais:
        pintar(id_)
    if '--so-pintura' in sys.argv:
        return
    with Pool(4) as p:
        for x in p.imap_unordered(costurar, [(c, i) for i in quais for c in R.CORPOS], 1):
            print(x, flush=True)


if __name__ == '__main__':
    import costurar_roupas  # o módulo, e não este script: roupas_sombrias.py usa o mesmo
    costurar_roupas.main()
