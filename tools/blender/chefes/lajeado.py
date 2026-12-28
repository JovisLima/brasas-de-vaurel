# Rocha de cânion feita à mão: pilhas de lajes quebradas, fundidas numa malha só e pintadas camada por camada, no mesmo
# traço do modelo em alta (arenito em listras, quina clara, vinco escuro). Usado por corpo_eco.py.
from oficina import *  # noqa: F401,F403

# cor da listra (o que se vê na tela) e quanto ela aparece
LISTRAS = [((.462, .262, .152), 6), ((.51, .30, .18), 5), ((.565, .355, .225), 3), ((.40, .22, .124), 4), ((.655, .455, .305), 2), ((.325, .172, .09), 2)]
AREIA = np.array([.655, .46, .31])


def camadas(z0, z1, semente, fina=.014, grossa=.046):
    """Camadas entre z0 e z1. A mesma semente dá as mesmas camadas em qualquer peça (as listras casam)."""
    r = np.random.default_rng(semente)
    zs, tom = [-1.0], []
    pesos = np.array([p for _, p in LISTRAS], float); pesos /= pesos.sum()
    while zs[-1] < 2.0:
        zs.append(zs[-1] + r.uniform(fina, grossa))
        t = r.choice(len(LISTRAS), p=pesos)
        tom.append(t if not tom or t != tom[-1] else r.choice(len(LISTRAS), p=pesos))
    zs, tom = np.array(zs), np.array(tom)
    return [(max(z0, zs[i]), min(z1, zs[i + 1]), i) for i in range(len(tom)) if zs[i + 1] > z0 + .004 and zs[i] < z1 - .004], zs, tom


def bloco(bm, contorno, a, b, r, torto=.03):
    """Uma laje: contorno (x, y) no sentido anti-horário, com as quinas de cima e de baixo comidas."""
    c = np.asarray(contorno, float); meio = c.mean(0); n = len(c)
    h = b - a
    tx, ty = r.uniform(-torto, torto, 2)
    q = min(.34, .0050 / h)
    aneis = []
    for f, s in ((-.05, .0070), (q, .0), (1 - q, r.uniform(-.0015, .0015)), (1.05, r.uniform(.0050, .0100))):
        v = c - meio; d = np.linalg.norm(v, axis=1, keepdims=True)
        p = meio + v * np.maximum(.3, 1 - s / np.maximum(d, 1e-4))
        aneis.append([bm.verts.new((x, y, a + h * f + (x - meio[0]) * tx + (y - meio[1]) * ty)) for x, y in p])
    for u, v in zip(aneis, aneis[1:]):
        for k in range(n):
            bm.faces.new((u[k], u[(k + 1) % n], v[(k + 1) % n], v[k]))
    bm.faces.new(aneis[0][::-1]); bm.faces.new(aneis[-1])


def redondo(x, y, rx, ry, giro, r, solta=.10):
    n = r.integers(8, 13)
    ang = (np.arange(n) + r.uniform(-.3, .3, n)) * math.tau / n
    raio = 1 + solta * r.uniform(-1, .7, n)
    p = np.stack([np.cos(ang) * raio * rx, np.sin(ang) * raio * ry], 1)
    c, s = math.cos(giro), math.sin(giro)
    return p @ np.array([[c, s], [-s, c]]) + (x, y)


def parede(xa, xb, y, meia, r, passo_=.030, solta=.010):
    """Contorno de um trecho de paredão de xa a xb: a face da frente e a de trás quebradas em facetas."""
    n = max(2, round((xb - xa) / passo_))
    xs = np.linspace(xa, xb, n + 1)
    miolo = lambda s: [(x + r.uniform(-.3, .3) * passo_ * (0 < i < n), y + s * (meia(x) + r.uniform(-solta, solta * .6))) for i, x in enumerate(xs)]
    frente, tras = miolo(-1), miolo(1)
    lado = lambda x: [(x + r.uniform(-.004, .008) * (1 if x == xb else -1), y + r.uniform(-.3, .3) * meia(x))]
    return frente + lado(xb) + tras[::-1] + lado(xa)


def pilha(por_camada, z0, z1, semente, nome, camada=7, voxel=.0020, fendas=.5):
    """por_camada(z, i, r) -> contornos das lajes daquela altura."""
    r = np.random.default_rng(semente * 101 + 7)
    faixas, zs, tom = camadas(z0, z1, camada)
    bm = bmesh.new()
    for a, b, i in faixas:
        for c in por_camada((a + b) / 2, i, r):
            bloco(bm, c, a, b, r)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    md = bpy.data.meshes.new(nome); bm.to_mesh(md); bm.free()
    o = bpy.data.objects.new(nome, md); cena.collection.objects.link(o)
    fundir(o, voxel)
    gastar(o, semente, fendas)
    listrar(o, zs, tom, semente)
    return o


def fundir(o, voxel, alisa=2):
    m = o.modifiers.new("vx", "REMESH"); m.mode = "VOXEL"; m.voxel_size = voxel; m.use_smooth_shade = True
    s = o.modifiers.new("lisa", "SMOOTH"); s.factor = .5; s.iterations = alisa
    so(o)
    for n in ("vx", "lisa"):
        bpy.ops.object.modifier_apply(modifier=n)


def normais(o):
    n = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("normal", n)
    return n.reshape(-1, 3)


def quina(o, voltas=2):
    """Quanto cada ponto é quina (positivo) ou vinco (negativo)."""
    e = np.empty(len(o.data.edges) * 2, int); o.data.edges.foreach_get("vertices", e); e = e.reshape(-1, 2)
    p, n = coords(o), normais(o)
    grau = np.maximum(1, np.bincount(e.ravel(), minlength=len(p)))
    soma = lambda v: np.bincount(e[:, 0], v[e[:, 1]], len(p)) + np.bincount(e[:, 1], v[e[:, 0]], len(p))
    m = np.stack([soma(p[:, k]) for k in range(3)], 1) / grau[:, None]
    c = ((p - m) * n).sum(1)
    for _ in range(voltas):
        c = (c + soma(c) / grau) / 2
    return c


def gastar(o, semente, fendas=.5):
    """O tempo: lascas, poros e fendas em pé."""
    p, n = coords(o), normais(o)
    d = ruido(p * [1, 1, 1.6], 38, semente) * .0030 + ruido(p * [1, 1, 2.2], 110, semente + 3) * .0012
    if fendas > 0:
        f = np.abs(ruido(p * [1, 1, .22], 21, semente + 9))
        d -= fendas * .006 * (1 - suave(f, .0, .055)) * suave(ruido(p, 9, semente + 4), -.1, .25)
    por_coords(o, p + n * d[:, None])


def listrar(o, zs, tom, semente):
    p, n = coords(o), normais(o)
    z = p[:, 2] + ruido(p * [1, 1, .4], 7, semente + 2) * .007 + ruido(p * [1, 1, .6], 45, semente + 5) * .0016
    i = np.clip(np.searchsorted(zs, z) - 1, 0, len(tom) - 2)
    pal = np.array([c for c, _ in LISTRAS])
    # a listra desmancha na de cima
    u = np.clip((z - zs[i]) / (zs[i + 1] - zs[i]), 0, 1)
    passa = suave(u, .70, 1.0)[:, None] * .75
    c = pal[tom[i]] * (1 - passa) + pal[tom[i + 1]] * passa
    c = c * (1 + .17 * ruido(p * [.35, .35, 6.0], 40, semente + 6)[:, None]) * (1 + .22 * ruido(p, 14, semente + 8)[:, None])
    # o sol desbotou o que olha para cima
    cima = suave(n[:, 2] + ruido(p, 30, semente + 12) * .5, .45, .95)[:, None] * .62
    c = c * (1 - cima) + AREIA * (1 + .16 * ruido(p, 24, semente + 13)[:, None]) * cima
    k = quina(o)
    k = k / np.percentile(np.abs(k), 92)
    claro, escuro = suave(k, .35, 1.5)[:, None], suave(-k, .3, 1.5)[:, None]
    c = c * (1 - .5 * claro) + (c * .55 + np.array([.78, .58, .41]) * .5) * .5 * claro
    c = c * (1 - .66 * escuro) + np.array([.145, .07, .04]) * .66 * escuro
    pintar(o, np.clip(c, 0, 1), np.ones(len(p)))
    luz_propria(o, None, por_cima=True)
