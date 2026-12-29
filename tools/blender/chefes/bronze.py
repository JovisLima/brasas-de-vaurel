# Metal velho dos chefes: sinos, trombetas, correntes, rodas dentadas e tambores de bronze feitos em alta por conta, já pintados
# ponto a ponto na paleta do Badalinho (chapa de azinhavre, friso gasto até o dourado, ferrugem escorrida).
import math
import bpy
import numpy as np
from mathutils import Matrix, Vector
from oficina import fogo, ruido, suave
from raizes import curva, grade, juntar, quadros

CHAPA, VERDETE = np.array([.380, .352, .275]), np.array([.350, .378, .308])
OURO, OURO_CLARO = np.array([.540, .430, .290]), np.array([.690, .580, .415])
FUNDO = np.array([.120, .088, .056])
FERRUGEM, FERRUGEM_FUNDA = np.array([.450, .245, .120]), np.array([.235, .130, .078])
LATAO, LATAO_VERDE = np.array([.500, .385, .215]), np.array([.365, .370, .270])
FERRO, FERRO_CLARO = np.array([.205, .165, .115]), np.array([.355, .300, .215])
TAU = 2 * math.pi


def mistura(a, b, k):
    return a + (b - a) * np.asarray(k)[..., None]


def metal(p, friso, fundo, semente, ferrugem=.5, chapa=CHAPA, verde=VERDETE):
    """Cor do metal em cada ponto. friso e fundo, de 0 a 1: aresta gasta e fresta suja. A ferrugem escorre no rumo do z."""
    g1, g2, g3 = ruido(p, 15, semente), ruido(p, 52, semente + 3), ruido(p, 170, semente + 6)
    c = mistura(chapa, verde, suave(g1 + .5 * g2, -.30, .40)) * (1 + .13 * g3 + .12 * g2)[:, None]
    ouro = mistura(OURO, OURO_CLARO, suave(g2 + .7 * g3, -.15, .55))
    c = mistura(c, ouro, friso * .92)
    escorre = ruido(p * [1, 1, .15], 66, semente + 9)
    f = suave(.75 * ruido(p, 24, semente + 12) + .70 * escorre + .30 * g2 + .45 * fundo, .86 - ferrugem, 1.22 - ferrugem)
    c = mistura(c, mistura(FERRUGEM_FUNDA, FERRUGEM, suave(g3 + .9 * g2, -.45, .45)), f * (1 - .55 * friso) * .88)
    return mistura(c, FUNDO, np.clip(fundo, 0, 1) * .90)


def borrar(m, n):
    """Média de cada ponto da grade com os vizinhos (anéis x lados)."""
    for _ in range(n):
        m = (m + np.roll(m, 1, 1) + np.roll(m, -1, 1)) / 3
        c = np.vstack([m[:1], m, m[-1:]]); m = (c[:-2] + c[1:-1] + c[2:]) / 3
    return m


def cruz(u, v, h):
    """Distância (negativa dentro) à cruz de pontas abertas do Badalinho, de altura h, centrada na haste."""
    def braco(a, b, comp):
        gordo = h * (.028 + .052 * suave(np.abs(a) / comp, .72, 1.0))
        return np.maximum(np.abs(b) - gordo, np.abs(a) - comp)
    return np.minimum(braco(v, u, .5 * h), np.minimum(braco(u, v - .20 * h, .20 * h), braco(u, v + .36 * h, .10 * h)))


def _ogiva(u, v, a, ombro):
    """Distância ao arco gótico de meia largura a, com o pé dos arcos na altura `ombro`."""
    return np.where(v > ombro, np.hypot(np.abs(u) + a, v - ombro) - 2 * a, np.abs(u) - a)


# (raio, quanto desceu do topo) de um sino de igreja, em fração do raio e da altura
PERFIL_SINO = ((.0, .0), (.20, .004), (.38, .025), (.49, .080), (.535, .17), (.560, .30), (.590, .45), (.640, .60), (.725, .74), (.855, .875), (.965, .960), (1.0, 1.0))


def sino(raio, alto, semente, cruzes=7, racha=None, lascas=2, ferrugem=.5, lados=300, passo=.013, grosso=.075, relevo=1.0, luz=fogo, nome="sino"):
    """Sino de boca para baixo: boca em z = 0, topo em z = alto. racha: (lado em rad, de que descida até a boca, meia largura):
    fenda em brasa (ou na cor de `luz`). lascas: mordidas no beiço."""
    fora_, _ = curva([(r * raio, 0, (1 - d) * alto) for r, d in PERFIL_SINO], raio * passo)
    fora_ = fora_[:, [0, 2]]
    t = np.gradient(fora_, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    g = raio * grosso * (1 + .55 * suave(1 - fora_[:, 1] / alto, .72, .95))
    dentro = fora_ - n * g[:, None]; dentro[:, 0] = np.maximum(dentro[:, 0], 0)
    beira = (fora_[-1] + dentro[-1]) / 2
    arco = [beira + (fora_[-1] - beira) * math.cos(a) + np.array([0, -1.0]) * g[-1] * .42 * math.sin(a) for a in np.linspace(.25, math.pi - .25, 9)]
    p2 = np.vstack([fora_, arco, dentro[::-1]])
    n2 = np.vstack([n, np.tile([0, -1.0], (len(arco), 1)), -n[::-1]])
    d1 = 1 - fora_[:, 1] / alto
    desce = np.concatenate([d1, np.ones(len(arco)), d1[::-1]])
    lado_ = np.concatenate([np.ones(len(fora_)), np.full(len(arco), .5), np.zeros(len(fora_))])
    th = np.linspace(0, TAU, lados, endpoint=False)
    T, D = np.meshgrid(th, desce); R = np.repeat(p2[:, :1], lados, 1); Z = np.repeat(p2[:, 1:], lados, 1); F = np.repeat(lado_[:, None], lados, 1)
    # frisos, cruzes em arcos góticos e a renda de losangos perto da boca
    anel = lambda onde, larga: np.exp(-((D - onde) / larga) ** 4)
    alto_ = np.maximum.reduce([anel(.085, .012), anel(.125, .008), anel(.640, .012), anel(.675, .008), anel(.845, .008), anel(.880, .014), anel(.985, .020)])
    h = .50 * alto; meio = .375
    passo_a = TAU / cruzes
    U = ((T + passo_a / 2) % passo_a - passo_a / 2) * R; V = (meio - D) * alto
    c = 1 - suave(cruz(U, V + .02 * alto, h * .78), -.004 * raio, .010 * raio)
    a = np.abs(_ogiva(U, V, .5 * passo_a * R * .84, .10 * h)); a = np.where((V > -.5 * h) & (V < .5 * h), a, 9)
    a = (1 - suave(a, .008 * raio, .022 * raio)) * .8
    m = round(cruzes * 3.4); los = TAU / m
    W = np.abs((T + los / 2) % los - los / 2) / (los / 2); Q = np.abs(D - .760) / .058
    renda = (1 - suave(np.abs(W + Q - .80), .09, .20)) * (Q < 1) + (1 - suave(W + Q, .10, .26)) * (Q < 1)
    desenho = np.maximum.reduce([alto_, c, a, np.clip(renda, 0, 1) * .75]) * (F == 1)
    fresta = np.clip((borrar(desenho, 5) - desenho) * 2.6, 0, 1)
    P0 = np.stack([np.cos(T) * R, np.sin(T) * R, Z], -1).reshape(-1, 3)
    amassa = ruido(P0, 1.3 / raio, semente).reshape(T.shape)
    sobe = raio * relevo * (.030 * desenho + .026 * amassa * (F > 0) + .006 * ruido(P0, 9 / raio, semente + 2).reshape(T.shape))
    fundo = np.clip(fresta * .8 + (F == 0) * .75, 0, 1); friso = np.clip(desenho * 1.1 + (F == .5) * .7, 0, 1)
    cor = metal(P0 * (.075 / raio), friso.ravel(), fundo.ravel(), semente, ferrugem).reshape(*T.shape, 3)
    if racha:
        th0, d0, larga = racha
        eixo = th0 + .16 * np.interp(D, np.linspace(0, 1, 40), ruido(np.stack([np.linspace(0, 1, 40) * 5, np.zeros(40), np.zeros(40)], 1), 1.0, semente + 20)) * 1.6
        eixo = eixo + .05 * np.sign(np.sin(D * 46 + semente)) * np.abs(np.sin(D * 23 + semente))
        x = np.abs((T - eixo + math.pi) % TAU - math.pi) * R
        w = larga * raio * suave(D, d0, d0 + .30) * (1 + .35 * np.sin(D * 37 + 2))
        k = 1 - suave(x - w, -.012 * raio, .012 * raio); k = k * (D > d0)
        sobe = sobe * (1 - k) - raio * .10 * k * suave(w - x, 0, .05 * raio) * np.where(F == 1, 1, 0) + raio * .020 * np.exp(-((x - w) / (.05 * raio)) ** 2) * (D > d0) * (F == 1)
        quente = luz(.40 + .55 * np.clip(1 - x / np.maximum(w, 1e-6), 0, 1) + .14 * ruido(P0, 6 / raio, semente + 30).reshape(T.shape))
        cor = mistura(cor, np.array([.30, .105, .035]) if luz is fogo else luz(np.array(.12)) * .8, np.exp(-np.clip(x - w, 0, 9) / (.055 * raio)) * (D > d0) * .75)
        cor = mistura(cor, quente, k)
    R = R + sobe * np.repeat(n2[:, :1], lados, 1); Z = Z + sobe * np.repeat(n2[:, 1:], lados, 1)
    if lascas:
        r = np.random.default_rng(int(semente * 100) + 1)
        falta = np.zeros(lados)
        for i in range(lascas):
            onde, larga, fundo_ = TAU * (i + r.uniform(.2, .8)) / lascas, r.uniform(.12, .30), alto * r.uniform(.04, .11)
            x = np.abs((th - onde + math.pi) % TAU - math.pi) / larga
            falta = np.maximum(falta, fundo_ * np.clip(1 - x, 0, 1) ** .55 * (1 + .35 * np.sin(th * 61 + i) * np.clip(1 - x, 0, 1)))
        come = Z < falta[None] - 1e-9
        cor = mistura(cor, OURO_CLARO * .9, come * .8)
        Z = np.maximum(Z, falta[None])
    return grade(nome, np.stack([np.cos(T) * R, np.sin(T) * R, Z], -1), cor)


def trombeta(pontos, r0, boca, semente, fundo=.20, aneis=(.10, .16, .52, .74, .78), ferrugem=.5, quebrada=0.0, brasa=.75, abre=.64, engrossa=.30, chapa=CHAPA, verde=VERDETE, lados=110, passo=.0030, nome="trombeta"):
    """Trombeta de bronze pela linha destes pontos: cano fino que abre em sino na ponta, oca, com a brasa lá no fundo.
    quebrada: em vez da boca, o cano acaba rasgado (quanto do comprimento o rasgo come)."""
    q, s = curva(pontos, passo)
    u = s / s[-1]; d, a, b = quadros(q)
    R = r0 * (1 + engrossa * u ** 1.3)
    if not quebrada:
        k = np.clip((u - abre) / (1 - abre), 0, 1); R = R + (boca - R[-1]) * (.30 * k ** 1.8 + .70 * k ** 4.5)
    th = np.linspace(0, TAU, lados, endpoint=False)
    T, U = np.meshgrid(th, u)
    grossa = .16 * r0
    P0 = (q[:, None] + (a[:, None] * np.cos(T)[..., None] + b[:, None] * np.sin(T)[..., None]) * R[:, None, None]).reshape(-1, 3)
    anel = np.zeros_like(U)
    for onde in aneis:
        anel = np.maximum(anel, np.exp(-(((U - onde) * s[-1]) / (.24 * r0)) ** 4))
    if not quebrada:
        anel = np.maximum(anel, suave(U, 1 - .012 / s[-1], 1.0))
    rebite = np.exp(-((((T * 9 / TAU + .5) % 1 - .5) * TAU / 9 * R[:, None]) ** 2 + (((U * s[-1] / (r0 * 1.5) + .5) % 1 - .5) * r0 * 1.5) ** 2) / (.13 * r0) ** 2) * (np.abs((T - 1.0 + math.pi) % TAU - math.pi) < .33) * (U < abre)
    emenda = np.exp(-(((T - 1.0 + math.pi) % TAU - math.pi) * R[:, None] / (.30 * r0)) ** 4) * (U < abre) * .5
    amassa = ruido(P0, .30 / r0, semente).reshape(T.shape) * (1 - .6 * suave(U, abre, 1.0))
    sobe = r0 * (.17 * anel + .13 * rebite + .06 * emenda + .15 * amassa + .02 * ruido(P0, 3.4 / r0, semente + 4).reshape(T.shape))
    friso = np.clip(anel + rebite, 0, 1); suja = np.clip((borrar(np.maximum(anel, emenda), 4) - np.maximum(anel, emenda)) * 2.2, 0, .8)
    cor = metal(P0, friso.ravel(), suja.ravel(), semente, ferrugem, chapa, verde).reshape(*T.shape, 3)
    fora = a[:, None] * np.cos(T)[..., None] + b[:, None] * np.sin(T)[..., None]
    p = q[:, None] + fora * (R[:, None] + sobe)[..., None]
    if quebrada:     # a ponta rasgada: cada lado acaba num ponto diferente do cano
        r = ruido(np.stack([np.cos(th), np.sin(th), th * 0], 1), 1.6, semente + 9) + .55 * ruido(np.stack([np.cos(th), np.sin(th), th * 0], 1), 5.5, semente + 11)
        fim = 1 - quebrada * suave(r, -.6, .6)
        W = U * np.where(U > .5, 1 - (1 - fim[None]) * suave(U, .5, 1.0), 1.0)
        base = np.stack([np.interp(W, u, q[:, i]) for i in range(3)], -1)
        abre_ = suave(U, .80, 1.0) * r0 * (.10 + .55 * np.clip(r, 0, 1))[None]
        p = base + fora * (R[:, None] + sobe + abre_)[..., None]
        cor = mistura(cor, OURO_CLARO, suave(U, .985, 1.0) * .8)
    # por dentro: volta da boca até o fundo, onde o fogo aparece
    v = np.linspace(1, 1 - fundo, 46)
    i0 = np.interp(v, u, np.arange(len(u)))
    pega = lambda m: m[np.floor(i0).astype(int)] + (m[np.minimum(np.floor(i0).astype(int) + 1, len(u) - 1)] - m[np.floor(i0).astype(int)]) * (i0 % 1).reshape(-1, *([1] * (m.ndim - 1)))
    centro = pega(q); casca = pega(p)
    vai = casca - centro[:, None] if not quebrada else casca - pega(base)
    raio = np.linalg.norm(vai, axis=-1, keepdims=True)
    centro = centro[:, None] if not quebrada else pega(base)
    pd = centro + vai / raio * np.maximum(raio - grossa, .3 * raio)
    K = np.repeat(np.linspace(0, 1, 46)[:, None], lados, 1)
    ferro = metal(pd.reshape(-1, 3), np.zeros(pd[..., 0].size), np.full(pd[..., 0].size, .45), semente + 40, ferrugem, chapa, verde).reshape(*pd.shape)
    ferro = mistura(ferro, FUNDO * .55, suave(K, .12, .50))
    lambe = ruido(pd.reshape(-1, 3), 1.6 / r0, semente + 41).reshape(K.shape) * .16      # o fogo lambe as paredes, não é um disco liso
    ferro = mistura(ferro, fogo(.02 + .46 * suave(K + lambe, .50, 1.05)), suave(K + lambe, .44, .78) * brasa)
    # no fundo, um leito de carvões: crosta escura com o fogo nas frestas
    meio = pd[-1].mean(0); J = np.linspace(1, .04, 16)[1:, None, None]
    leito = meio + (pd[-1] - meio)[None] * J + d[np.searchsorted(u, 1 - fundo)] * (r0 * .55 * (1 - J ** 2))
    q_ = leito.reshape(-1, 3)
    frio = suave(ruido(q_, 1.5 / r0, semente + 43) + .5 * ruido(q_, 3.6 / r0, semente + 44), -.12, .40)
    carvoes = fogo(np.clip(.62 - .55 * frio + .18 * (1 - J.reshape(-1, 1)[:, 0].repeat(lados)), .03, 1)).reshape(*leito.shape)
    carvoes = carvoes * brasa + FUNDO * (1 - brasa)
    return grade(nome, np.concatenate([p, pd, leito]), np.concatenate([cor, ferro, carvoes]))


def cabo(pontos, r, semente, aneis=(), punho=None, ferrugem=.4, lados=80, passo=.0022, boca=0.0, chapa=CHAPA, verde=VERDETE, nome="cabo"):
    """Cano reto com anéis; punho: (de, até) o trecho enrolado em couro, em fração; boca: o cano abre no começo, como um bocal."""
    q, s = curva(pontos, passo); u = s / s[-1]; d, a, b = quadros(q)
    th = np.linspace(0, TAU, lados, endpoint=False); T, U = np.meshgrid(th, u); S = U * s[-1]
    R = r * (1 + boca * np.clip(1 - S / (r * 2.6), 0, 1) ** 1.6)
    anel = np.zeros_like(U)
    for onde in aneis:
        anel = np.maximum(anel, np.exp(-((S - onde * s[-1]) / (.30 * r)) ** 4))
    fora = a[:, None] * np.cos(T)[..., None] + b[:, None] * np.sin(T)[..., None]
    P0 = (q[:, None] + fora * R[..., None]).reshape(-1, 3)
    no_punho = np.zeros_like(U)
    if punho:
        no_punho = suave(U, punho[0] - .004, punho[0] + .004) * (1 - suave(U, punho[1] - .004, punho[1] + .004))
    volta = ((S / (r * .95) + T / TAU) % 1 - .5) * 2
    tira = (1 - np.abs(volta) ** 3)
    sobe = r * (.26 * anel + no_punho * (.10 + .10 * tira) + .05 * ruido(P0, 1.2 / r, semente).reshape(T.shape))
    suja = np.clip((borrar(anel, 4) - anel) * 2.4, 0, .8)
    cor = metal(P0, np.clip(anel, 0, 1).ravel(), suja.ravel(), semente, ferrugem, chapa, verde).reshape(*T.shape, 3)
    g = ruido(P0, 90, semente + 5).reshape(T.shape)
    couro = mistura(np.array([.105, .062, .045]), np.array([.265, .155, .110]), np.clip(tira * .75 + g * .5, 0, 1))
    cor = mistura(cor, couro, no_punho)
    return grade(nome, q[:, None] + fora * (R + sobe)[..., None], cor)


def argola(raio, fio, semente, ferrugem=.5, comprida=1.0, nome="argola"):
    """Argola deitada em xy, no centro; comprida estica em x."""
    A, B = np.meshgrid(np.linspace(0, TAU, 28, endpoint=False), np.linspace(0, TAU, 72, endpoint=False))
    P = np.stack([(raio + fio * np.cos(A)) * np.cos(B), (raio + fio * np.cos(A)) * np.sin(B), fio * np.sin(A)], -1)
    P[..., 0] += np.sign(P[..., 0]) * raio * (comprida - 1) * suave(np.abs(np.cos(B)), 0, .35)
    n = P.reshape(-1, 3)
    n = n + (.05 * fio * ruido(n, 2.0 / fio, semente))[:, None]
    m = bpy.data.meshes.new(nome); l, c = P.shape[:2]
    i = np.arange(l * c).reshape(l, c); j = np.roll(i, -1, 1); k = np.roll(i, -1, 0); jk = np.roll(j, -1, 0)
    m.from_pydata(n.tolist(), [], np.stack([i, k, jk, j], -1).reshape(-1, 4).tolist()); m.update()
    import bmesh
    bm = bmesh.new(); bm.from_mesh(m)
    if bm.calc_volume(signed=True) < 0:
        m.flip_normals()
    bm.free(); m.uv_layers.new(name="UVMap")
    o = bpy.data.objects.new(nome, m); bpy.context.scene.collection.objects.link(o)
    from raizes import vestir
    vestir(o, metal(n, np.clip(np.cos(A.ravel()) * .7, 0, 1) * .55, np.zeros(len(n)), semente, ferrugem, FERRO_CLARO, FERRO))
    return o


def corrente(de, ate, elo, fio, semente, barriga=0.0, ferrugem=.55, nome="corrente"):
    """Elos de `de` a `ate`, um deitado e um em pé; barriga: quanto ela cai no meio."""
    de, ate = np.asarray(de, float), np.asarray(ate, float)
    u = np.linspace(0, 1, 60)[:, None]
    q = de + (ate - de) * u; q[:, 2] -= barriga * 4 * (u * (1 - u))[:, 0]
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    n = max(1, round(s[-1] / (elo * 1.55)))
    objs = []
    for i in range(n):
        onde = [np.interp((i + .5) / n * s[-1], s, q[:, k]) for k in range(3)]
        v = Vector([np.interp(min(1, (i + 1) / n) * s[-1], s, q[:, k]) - np.interp(i / n * s[-1], s, q[:, k]) for k in range(3)])
        o = argola(elo * .60, fio, semente + i, ferrugem, 1.42)
        o.data.transform(Matrix.Translation(onde) @ (v.to_track_quat("X", "Z").to_matrix() @ Matrix.Rotation((i % 2) * math.pi / 2, 3, "X")).to_4x4())
        objs.append(o)
    return juntar(objs, nome)


def tambor(raio, comprido, semente, ferrugem=.55, abas=4, rebites=14, lados=200, nome="tambor"):
    """Tambor deitado em x, de tampas abauladas e abas rebitadas."""
    perfil = [(0, -.5 * comprido - .28 * raio), (.45 * raio, -.5 * comprido - .24 * raio), (.86 * raio, -.5 * comprido - .10 * raio), (raio, -.5 * comprido + .05 * raio)]
    perfil = perfil + [(raio, x) for x in np.linspace(-.5 * comprido, .5 * comprido, 8)[1:-1]] + [(r, -x) for r, x in perfil[::-1]]
    q, _ = curva([(r, 0, x) for r, x in perfil], raio * .018)
    th = np.linspace(0, TAU, lados, endpoint=False)
    T, X = np.meshgrid(th, q[:, 2]); R = np.repeat(np.maximum(q[:, :1], 0), lados, 1)
    onde = np.linspace(-.5 * comprido + .06 * raio, .5 * comprido - .06 * raio, abas)
    aba = np.max([np.exp(-((X - o) / (.085 * raio)) ** 6) for o in onde], 0) * (R > .9 * raio)
    pino = np.max([np.exp(-((((T * rebites / TAU + i * .5) % 1 - .5) * TAU / rebites * raio) ** 2 + (X - o) ** 2) / (.045 * raio) ** 2) for i, o in enumerate(onde)], 0) * (R > .9 * raio)
    P0 = np.stack([X, np.cos(T) * R, np.sin(T) * R], -1).reshape(-1, 3)
    sobe = raio * (.055 * aba + .05 * pino + .030 * ruido(P0, 1.4 / raio, semente).reshape(T.shape))
    suja = np.clip((borrar(aba, 5) - aba) * 2.2 + (borrar(pino, 3) - pino) * 2, 0, .85)
    cor = metal(P0, np.clip(aba * .8 + pino, 0, 1).ravel(), suja.ravel(), semente, ferrugem)
    return grade(nome, np.stack([X, np.cos(T) * (R + sobe), np.sin(T) * (R + sobe)], -1), cor.reshape(*T.shape, 3))


def roda_dentada(raio, larga, dentes, semente, furo=.26, ferrugem=.6, nome="roda"):
    """Roda dentada de ferro, eixo em x, com raios vazados pintados de fundo."""
    lados = dentes * 16
    th = np.linspace(0, TAU, lados, endpoint=False)
    dente = suave(np.cos(th * dentes), -.25, .25)
    fora = raio * (.84 + .16 * dente)
    rr = np.concatenate([np.linspace(.02, 1, 40), np.ones(6), np.linspace(1, .02, 40)])
    xx = np.concatenate([np.full(40, -.5), np.linspace(-.5, .5, 6), np.full(40, .5)]) * larga
    T, K = np.meshgrid(th, rr); X = np.repeat(xx[:, None], lados, 1)
    R = K * fora[None]
    r_ = R / raio
    cubo = 1 - suave(r_, furo * .85, furo)
    aro = suave(r_, .66, .70) * (1 - suave(r_, .80, .84) * .5)
    raios = (np.abs(((T * 5 / TAU) % 1) - .5) * TAU / 5 * r_ < .075) * 1.0
    alto = np.clip(np.maximum.reduce([cubo, aro, borrar(raios, 2)]), 0, 1)
    X = X * (.62 + .38 * alto + .30 * (1 - suave(r_, .02, .13)))
    P0 = np.stack([X, np.cos(T) * R, np.sin(T) * R], -1).reshape(-1, 3)
    P0 = P0 + (raio * .012 * ruido(P0, 5 / raio, semente))[:, None]
    fundo = np.clip((1 - alto) * .85, 0, 1)
    cor = metal(P0, np.clip(borrar(alto, 2) * .5 * (alto > .6), 0, 1).ravel(), fundo.ravel(), semente, ferrugem, FERRO_CLARO, FERRO)
    return grade(nome, P0.reshape(*T.shape, 3), cor.reshape(*T.shape, 3))


def bola(centro, raio, semente, ferrugem=.5, achata=(1, 1, 1), chapa=FERRO_CLARO, verde=FERRO, nome="bola"):
    """Bola de ferro com cinta: badalo e junta."""
    u = np.linspace(0, math.pi, 60); th = np.linspace(0, TAU, 90, endpoint=False)
    T, U = np.meshgrid(th, u)
    n = np.stack([np.sin(U) * np.cos(T), np.sin(U) * np.sin(T), np.cos(U)], -1)
    cinta = np.exp(-((U - math.pi / 2) / .16) ** 4)
    P0 = (n * (raio * (1 + .06 * cinta))[..., None]).reshape(-1, 3)
    P0 = P0 * (1 + .035 * ruido(P0, 2.2 / raio, semente))[:, None]
    cor = metal(P0, (cinta * .6).ravel(), (np.clip(borrar(cinta, 4) - cinta, 0, 1) * 2).ravel(), semente, ferrugem, chapa, verde)
    return grade(nome, (P0 * achata + np.asarray(centro)).reshape(*T.shape, 3), cor.reshape(*T.shape, 3))


def por(o, onde=(0, 0, 0), rumo=None, gira=0.0, base="Z"):
    """Leva a peça para `onde`, com o eixo `base` dela apontado para `rumo`."""
    m = Matrix.Rotation(gira, 4, base)
    if rumo is not None:
        eixo = Vector({"X": (1, 0, 0), "Z": (0, 0, 1)}[base])
        m = eixo.rotation_difference(Vector(rumo).normalized()).to_matrix().to_4x4() @ m
    o.data.transform(Matrix.Translation(onde) @ m)
    return o
