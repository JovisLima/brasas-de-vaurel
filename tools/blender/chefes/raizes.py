# Raízes, folhas, musgo e bolsas de seiva dos chefes do charco: peças feitas em alta por conta, já pintadas ponto a ponto.
import math
import bmesh
import bpy
import numpy as np
from oficina import acaso, cena, luz_propria, pintar, ruido, so, suave

CASCA, CASCA_FUNDA, CASCA_CLARA = np.array([.345, .285, .185]), np.array([.150, .115, .072]), np.array([.470, .405, .280])
MUSGO, MUSGO_CLARO = np.array([.270, .300, .075]), np.array([.430, .455, .135])


def seiva(t):
    """Cor da seiva acesa, de quase apagada (0) a branca de calor (1)."""
    t = np.clip(t, 0, 1)
    return np.stack([np.interp(t, (0, .25, .55, .8, 1), v) for v in ((.24, .62, .93, 1.0, 1.0), (.105, .27, .52, .72, .90), (.030, .030, .055, .20, .52))], -1)


def curva(pontos, passo):
    """Linha macia (Catmull-Rom) por estes pontos, com um ponto a cada `passo`."""
    p = np.asarray(pontos, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, 60, endpoint=False)[:, None]
    q = np.vstack([.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3) for a, b, c, d in zip(p, p[1:], p[2:], p[3:])] + [p[-2][None]])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    u = np.linspace(0, s[-1], max(4, int(s[-1] / passo)))
    return np.stack([np.interp(u, s, q[:, k]) for k in range(3)], 1), u


def quadros(q):
    """Direção da linha e dois lados dela em cada ponto, sem torcer."""
    d = np.gradient(q, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]
    lado = np.cross(d[0], [0, 0, 1.0] if abs(d[0][2]) < .9 else [1.0, 0, 0]); lado /= np.linalg.norm(lado)
    a = np.empty_like(q)
    for i, v in enumerate(d):
        lado = lado - v * lado.dot(v); lado /= np.linalg.norm(lado); a[i] = lado
    return d, a, np.cross(d, a)


_MATERIAL = []


def vestir(o, cor):
    """A cor de cada ponto, num material só para todas as peças feitas aqui."""
    pintar(o, np.clip(cor, 0, 1), np.ones(len(cor)))
    if not _MATERIAL:
        luz_propria(o, None, por_cima=True); _MATERIAL.append(o.data.materials[0])
    o.data.materials.clear(); o.data.materials.append(_MATERIAL[0])


def juntar(objs, nome):
    so(*objs[1:], objs[0])
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = nome
    return o


def grade(nome, p, cor, fecha=(True, True)):
    """Malha de anéis (p: anéis x lados x 3) com a cor de cada ponto e as pontas fechadas."""
    n, l = p.shape[:2]
    i = np.arange(n * l).reshape(n, l); j = np.roll(i, -1, 1)
    f = np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4).tolist()
    v, c = [p.reshape(-1, 3)], [cor.reshape(-1, 3)]
    for k, (anel, quer) in enumerate(((0, fecha[0]), (n - 1, fecha[1]))):
        if quer:
            m = n * l + len(v) - 1
            v.append(p[anel].mean(0)[None]); c.append(cor[anel].mean(0)[None])
            f += [(i[anel, a], j[anel, a], m) if k == 0 else (j[anel, a], i[anel, a], m) for a in range(l)]
    m = bpy.data.meshes.new(nome); m.from_pydata(np.vstack(v).tolist(), [], f); m.update()
    bm = bmesh.new(); bm.from_mesh(m)
    if bm.calc_volume(signed=True) < 0:     # pelo avesso ela sai preta no jogo: a luz bate do outro lado
        m.flip_normals()
    bm.free()
    m.uv_layers.new(name="UVMap")
    o = bpy.data.objects.new(nome, m); cena.collection.objects.link(o)
    o["anel"] = (n, l)
    vestir(o, np.vstack(c))
    return o


def raiz(pontos, r0, r1, semente, fibras=5, volta=2.2, passo=.0024, lados=44, musgo=.5, acesa=0.0, nos=(), nome="raiz"):
    """Uma raiz retorcida: fibras em corda, casca nas frestas, musgo no que olha para cima. acesa: quanto a seiva aparece nas
    frestas do pé dela; nos: (onde, quanto) dos calombos."""
    q, s = curva(pontos, passo)
    u = s / s[-1]
    bambo = np.stack([ruido(np.stack([s * 9, s * 0 + semente, s * 0 + k], 1), 1.0, semente + k) for k in (0, 5, 9)], 1)
    q = q + bambo * (r0 * .55 * suave(u, .02, .25))[:, None]
    d, a, b = quadros(q)
    th = np.linspace(0, 2 * np.pi, lados, endpoint=False)
    R = r1 + (r0 - r1) * (1 - u) ** .85
    for onde, quanto in nos:
        R = R * (1 + quanto * np.exp(-((u - onde) / .035) ** 2))
    R = R * (1 - suave(u, .965, 1.0) * .75)
    T, U = np.meshgrid(th, u); S = U * s[-1]
    P0 = np.stack([np.cos(T) * 1.3, np.sin(T) * 1.3, S * 13], -1).reshape(-1, 3)
    torce = ruido(P0, .55, semente + 2).reshape(T.shape)
    corda = np.abs(np.sin(.5 * fibras * (T + volta * 2 * np.pi * U + torce * .9) + semente))        # vales vivos entre fibras redondas
    fina = np.abs(np.sin(1.5 * fibras * (T + volta * 2 * np.pi * U * 1.15 + torce * 1.4) + semente * 2))
    grao = ruido(P0 * [2.2, 2.2, 1.0], 1.6, semente + 4).reshape(T.shape)
    r = R[:, None] * (.76 + .30 * corda ** .62 + .055 * fina ** .6 + .10 * grao)
    fora = a[:, None] * np.cos(T)[..., None] + b[:, None] * np.sin(T)[..., None]
    c = CASCA + (CASCA_CLARA - CASCA) * (suave(corda, .72, 1.0) * (.55 + .5 * grao))[..., None]
    c = c + (CASCA_FUNDA - c) * ((1 - suave(corda, .10, .55)) * .92)[..., None]
    c = c * (1 - .20 * (1 - fina ** .5))[..., None] * (1 + .16 * grao)[..., None]
    if acesa > 0:
        vivo = (1 - suave(U, acesa * .45, acesa)) * suave(ruido(P0 * [.8, .8, .30], .8, semente + 7).reshape(T.shape), -.10, .30)
        k = (1 - suave(corda, .16, .42)) * vivo
        c = c + (np.array([.50, .27, .07]) - c) * ((1 - suave(corda, .3, .70)) * vivo * .55)[..., None]   # a luz lambe a beira
        c = c + (seiva(.72 - corda * 1.2) - c) * suave(k, .15, .6)[..., None]
    cima = fora[..., 2] + .55 * ruido(P0, 1.1, semente + 11).reshape(T.shape)
    m = suave(cima, .95 - musgo, 1.25 - musgo)
    folhudo = ruido(P0 * [4, 4, 3.2], 2.0, semente + 13).reshape(T.shape)
    r = r + m * (.0016 + .0018 * folhudo)
    c = c + ((MUSGO + (MUSGO_CLARO - MUSGO) * suave(folhudo, -.25, .45)[..., None]) - c) * (m * .92)[..., None]
    return grade(nome, q[:, None] + fora * r[..., None], c)


def enrosca(pontos, r, semente, voltas, r0, r1, de=0.0, ate=1.0):
    """Pontos de uma raiz mais fina que sobe enrolada noutra de raio r (função de 0 a 1)."""
    q, s = curva(pontos, .012)
    d, a, b = quadros(q)
    u = s / s[-1]; k = (u >= de) & (u <= ate)
    g = semente + (u - de) * voltas * 2 * np.pi
    return (q + (a * np.cos(g)[:, None] + b * np.sin(g)[:, None]) * r(u)[:, None])[k]


def fio(topo, comprido, r, semente, passo=.0028, lados=14, cor=1.0):
    """Um fio de musgo que pende reto de `topo`: grosso em cima, com calombos, ponta redonda."""
    s = np.arange(0, comprido, passo); u = s / comprido
    q = np.stack([topo[0] + r * 1.6 * ruido(np.stack([s, s * 0, s * 0], 1), 26, semente) * u, topo[1] + r * 1.6 * ruido(np.stack([s, s * 0, s * 0], 1), 26, semente + 3) * u, topo[2] - s], 1)
    th = np.linspace(0, 2 * np.pi, lados, endpoint=False)
    T, U = np.meshgrid(th, u)
    P0 = np.stack([np.cos(T), np.sin(T), U * comprido / r * .33], -1).reshape(-1, 3)
    calombo = ruido(P0, 1.1, semente + 5).reshape(T.shape)
    R = r * (1.0 - .55 * U) * (1 + .42 * calombo) * np.sqrt(np.clip(1 - ((U - .93) / .075).clip(0, 1) ** 2, .02, 1))
    p = q[:, None] + np.stack([np.cos(T) * R, np.sin(T) * R, np.zeros_like(R)], -1)
    claro = suave(calombo + .35 * U + .25 * ruido(P0, 3.0, semente + 8).reshape(T.shape), -.15, .60)
    c = np.array([.205, .185, .075]) * (1 - claro[..., None]) + np.array([.415, .400, .150]) * claro[..., None]
    return grade("fio", p, c * cor)


def folha(onde, para, comprida, larga, semente):
    """Uma folha grossa, dobrada na nervura."""
    para = np.asarray(para, float); para = para / np.linalg.norm(para)
    lado = np.cross(para, [0, 0, 1.0]); lado /= max(1e-6, np.linalg.norm(lado))
    cima = np.cross(lado, para)
    u = np.linspace(0, 1, 26); th = np.linspace(0, 2 * np.pi, 24, endpoint=False)
    T, U = np.meshgrid(th, u)
    w = larga * np.sin(np.pi * np.clip(U, 0, 1) ** .72) ** .8 + larga * .06
    x, z = np.cos(T) * w, np.sin(T) * larga * .16 * (1 - U * .6)
    z = z + np.abs(np.cos(T)) * w * .34 - (U ** 2) * comprida * .30
    p = np.asarray(onde) + para * (U * comprida)[..., None] + lado * x[..., None] + cima * z[..., None]
    P0 = p.reshape(-1, 3)
    c = MUSGO + (MUSGO_CLARO - MUSGO) * suave(.35 + U * .5 + .5 * ruido(P0, 90, semente).reshape(T.shape) - .7 * np.exp(-(np.cos(T) / .14) ** 2), .1, .95)[..., None]
    return grade("folha", p, c * (.9 + .25 * acaso(semente)))


def _cria(x, y, giro):
    """Distância (negativa dentro) ao desenho da cria enrolada num plano: corpo que afina até o rabo, cabeça, quatro patinhas. E a dos olhos."""
    d = np.full(len(x), 9.0)
    ponto = lambda a: (.50 - .13 * a ** 2, giro + a * 4.9)      # espiral do focinho (a = 0) à ponta do rabo
    for a in np.linspace(0, 1, 46):
        r, g = ponto(a)
        gordo = np.interp(a, (0, .06, .13, .20, .32, .46, .62, .80, 1), (.085, .150, .165, .120, .165, .150, .088, .050, .012))
        d = np.minimum(d, np.hypot(x - r * math.cos(g), y - r * math.sin(g)) - gordo)
    for a, comp in ((.27, .24), (.44, .22)):       # patinhas, para fora e para dentro
        r, g = ponto(a)
        for lado in (1, -1):
            for k in np.linspace(.3, 1, 7):
                rr, gg = r + lado * comp * k, g - .30 * k ** 2
                d = np.minimum(d, np.hypot(x - rr * math.cos(gg), y - rr * math.sin(gg)) - (.040 if k < .95 else .058))
    r, g = ponto(.085)
    return d, np.hypot(x - (r + .075) * math.cos(g), y - (r + .075) * math.sin(g))


def bolsa(centro, raio, semente, crias=3, cima=(0, 0, 1), nome="bolsa"):
    """Bolsa de seiva acesa, com o pé para o lado contrário de `cima`: a pele fina deixa ver a luz e, na contraluz, as crias enroladas."""
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=7 if raio > .03 else 6, radius=1.0)
    n = np.array([v.co for v in bm.verts])
    torto = n + .25 * np.stack([ruido(n, 2.2, semente + k) for k in (1, 4, 7)], 1)
    veia = np.minimum(np.abs(ruido(torto, 1.7, semente + 9)), np.abs(ruido(torto, 3.4, semente + 12)) * 1.6 + .015)
    na_veia = 1 - suave(veia, .008, .085)
    forma = 1 + .11 * ruido(n, 1.2, semente) + .030 * ruido(n, 3.6, semente + 2)
    sorte = np.random.default_rng(int(semente * 100) + 7)
    sombra, olho, miolo = np.zeros(len(n)), np.zeros(len(n)), np.zeros(len(n))
    comeca = sorte.uniform(0, 6.28)
    for i in range(crias):
        g = comeca + 2 * np.pi * i / crias
        d = np.array([math.cos(g), math.sin(g), sorte.uniform(.35, .75)]); d /= np.linalg.norm(d)
        e1 = np.cross(d, [0, 0, 1.0]); e1 /= np.linalg.norm(e1); e2 = np.cross(d, e1)
        tam, mao = sorte.uniform(.78, .92), sorte.choice([-1, 1])
        k = np.flatnonzero(n @ d > .15)
        dist, vista = _cria((n[k] @ e1) / tam + .03 * ruido(n[k], 6, semente + i), (n[k] @ e2) / tam * mao, sorte.uniform(0, 6.28))
        sombra[k] = np.maximum(sombra[k], 1 - suave(dist, -.035, .055))
        miolo[k] = np.maximum(miolo[k], 1 - suave(dist, -.16, -.03))
        olho[k] = np.maximum(olho[k], 1 - suave(vista, .022, .046))
    # funda e escura embaixo, clara onde a luz atravessa em cima; mancha de nata aqui e ali
    luz = .47 + .20 * n[:, 2] + .13 * ruido(n, 1.4, semente + 5) + .05 * ruido(n, 7.0, semente + 6)
    luz = luz + .14 * np.exp(-((1 - sombra) / .5) ** 2) * (1 - sombra)          # a cria é contornada de luz
    cor = seiva(np.clip(luz * .86, .22, .62))      # mais clara que isto ela estoura em branco no jogo e some com as crias
    cor = cor + (np.array([.46, .200, .040]) - cor) * (na_veia * .45)[:, None]
    dentro = np.array([.400, .165, .035]) * (1 - miolo[:, None]) + np.array([.150, .062, .024]) * miolo[:, None]
    cor = cor + (dentro - cor) * (sombra * .94)[:, None]
    cor = cor + (seiva(.86) - cor) * olho[:, None]
    pe = 1 - suave(n[:, 2] + .12 * ruido(n, 3.0, semente + 15), -.55, -.05)
    cor = cor + (np.array([.190, .135, .065]) - cor) * (pe * .95)[:, None]
    cima = np.asarray(cima, float); e1 = np.cross([0, 1.0, 0], cima); e1 /= np.linalg.norm(e1)
    p = np.asarray(centro) + (n * (forma + na_veia * .020 + sombra * .012)[:, None] * raio * [1, 1, .94]) @ np.stack([e1, np.cross(cima, e1), cima])
    for v, c in zip(bm.verts, p):
        v.co = c
    m = bpy.data.meshes.new(nome); bm.to_mesh(m); bm.free(); m.uv_layers.new(name="UVMap")
    o = bpy.data.objects.new(nome, m); cena.collection.objects.link(o)
    vestir(o, cor)
    return o


def fio_de_seiva(de, ate, r, semente):
    """Um fio grosso de seiva esticado de um lábio ao outro: gordo nas pontas, fino no meio."""
    de, ate = np.asarray(de, float), np.asarray(ate, float)
    u = np.linspace(0, 1, 40); th = np.linspace(0, 2 * np.pi, 14, endpoint=False)
    T, U = np.meshgrid(th, u)
    q = de + (ate - de) * u[:, None]
    q[:, :2] += .0016 * np.stack([ruido(np.stack([u, u * 0, u * 0], 1), 3.0, semente + k) for k in (0, 4)], 1) * np.sin(np.pi * u)[:, None]
    R = r * (.26 + .74 * np.abs(2 * U - 1) ** 2.4) * (1 + .5 * np.exp(-((U - .56) / .05) ** 2))
    p = q[:, None] + np.stack([np.cos(T) * R, np.sin(T) * R, np.zeros_like(R)], -1)
    return grade("fio_de_seiva", p, seiva(.62 + .2 * np.cos(T * 1.0 + semente)))
