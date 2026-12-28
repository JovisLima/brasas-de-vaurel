# Corpo da Mãe-Lodo (chefe) a partir do modelo em alta da Lodinha: a fera do charco endireitada e posta em pose de chefe (pescoço
# erguido, ombros altos), com o musgo pendurado de novo no prumo. A boca é cortada na linha dos lábios e abre, com a garganta
# de seiva acesa; na cabeça cresce uma coroa de raízes e, nas costas, bolsas de seiva com as crias dentro (o ponto fraco).
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0. Depois: tools/blender/antigos.py (esqueleto e animações).
# Uso: python3 tools/blender/chefes/corpo_mae_lodo.py modelo.obj textura.jpg saida.glb [--cor 4096] [--relevo 2048] [--espiar x.blend]
import argparse, math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from juntas_mae_lodo import *  # noqa: E402,F403
from raizes import *  # noqa: E402,F403
from mathutils.bvhtree import BVHTree  # noqa: E402

ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", help="só monta o corpo em alta e salva neste .blend, sem assar")
a = ap.parse_args()
OSSO = {n: i for i, n in enumerate(PECAS_LODO)}
sorte = np.random.default_rng(12)

corpo = ler(a.obj, "corpo")
co = coords(corpo) @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()


# --- o musgo que pende: enchendo o corpo de baixo para cima, cada fio é uma ilha pequena que só depois encosta no resto ----
def fios(o, co, maior=1400, menor=.012):
    """Para cada ponto, o número do fio dele (-1 se é corpo), e onde cada fio nasce."""
    e = np.empty(len(o.data.edges) * 2, int); o.data.edges.foreach_get("vertices", e); e = e.reshape(-1, 2)
    n, z = len(co), co[:, 2]
    ordem = np.argsort(z); vez = np.empty(n, int); vez[ordem] = np.arange(n)
    p, q = np.concatenate([e[:, 0], e[:, 1]]), np.concatenate([e[:, 1], e[:, 0]]); s = np.argsort(p); q = q[s]
    ini = np.concatenate([[0], np.cumsum(np.bincount(p, minlength=n))])
    pai, tem, baixo = list(range(n)), [[i] for i in range(n)], z.copy()

    def acha(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]; i = pai[i]
        return i
    fio, nasce = np.full(n, -1), []
    for i in ordem:
        rs = sorted({acha(j) for j in q[ini[i]:ini[i + 1]] if vez[j] < vez[i]}, key=lambda r: -len(tem[r]))
        for r in rs[1:]:
            if len(tem[rs[0]]) > maior >= len(tem[r]) and z[i] - baixo[r] > menor:
                fio[tem[r]] = len(nasce); nasce.append(co[i])
            pai[r] = rs[0]; tem[rs[0]] += tem[r]; tem[r] = []; baixo[rs[0]] = min(baixo[rs[0]], baixo[r])
        if rs:
            pai[i] = rs[0]; tem[rs[0]].append(i); tem[i] = []
    return fio, np.array(nasce)


fio_cru, nasce = fios(corpo, co)
passo("%d fios de musgo" % len(nasce))
reto = endireitar(co)
nasce = endireitar(nasce)
por_coords(corpo, reto)


# --- a boca: um corte na linha dos lábios, de um canto ao outro ---------------------------------------------------
def cortar_labios(o):
    """Separa o lábio de cima do de baixo. Devolve o lado de cada ponto (1 no lábio de baixo, -1 no de cima) e os dois contornos,
    do lado e para o lado d, começando e acabando no canto da boca."""
    bm = bmesh.new(); bm.from_mesh(o.data)
    acima = lambda c: c.z - LABIO_Z - LABIO_SOBE * (LABIO_Y - c.y)
    na_boca = lambda vs: all(v.co.y < CANTO_Y and abs(v.co.x) < .080 for v in vs)
    geo = [g for g in (*bm.verts, *bm.edges, *bm.faces) if na_boca([g] if isinstance(g, bmesh.types.BMVert) else g.verts)]
    r = bmesh.ops.bisect_plane(bm, geom=geo, plane_co=(0, LABIO_Y, LABIO_Z), plane_no=Vector((0, LABIO_SOBE, 1)).normalized(), dist=1e-6)
    linha = {e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)}
    partes = []
    while linha:
        fila, parte = [linha.pop()], []
        while fila:
            e = fila.pop(); parte.append(e)
            for v in e.verts:
                for f in v.link_edges:
                    if f in linha:
                        linha.discard(f); fila.append(f)
        partes.append(parte)
    parte = max(partes, key=lambda p: max(v.co.x for e in p for v in e.verts) - min(v.co.x for e in p for v in e.verts))
    print("  corte da boca:", len(partes), "linhas; a dos lábios tem", len(parte), "arestas")
    bmesh.ops.split_edges(bm, edges=parte)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.verts.index_update()
    contornos = []
    for sinal in (-1, 1):    # -1: lábio de cima
        viz = {}
        for e in bm.edges:
            if e.is_boundary and acima(e.link_faces[0].calc_center_median()) * -sinal > 0:
                u, v = e.verts
                viz.setdefault(u.index, []).append(v.index); viz.setdefault(v.index, []).append(u.index)
        bm.verts.ensure_lookup_table()
        i = min((k for k, v in viz.items() if len(v) == 1), key=lambda k: bm.verts[k].co.x)
        anda = [i]
        while True:
            prox = [k for k in viz[anda[-1]] if len(anda) < 2 or k != anda[-2]]
            if not prox:
                break
            anda.append(prox[0])
        contornos.append(anda)
    bm.to_mesh(o.data); bm.free()
    lado = np.zeros(len(o.data.vertices), int)
    lado[contornos[0]], lado[contornos[1]] = -1, 1
    lado[[contornos[0][0], contornos[0][-1]]] = 0
    return lado, contornos


lado, (cima, baixo) = cortar_labios(corpo)
arv = KDTree(len(reto))
for i, p in enumerate(reto):
    arv.insert(p, i)
arv.balance()
reto = coords(corpo)
fio = np.array([fio_cru[arv.find(v.co)[1]] for v in corpo.data.vertices])

# --- a pose do chefe ----------------------------------------------------------------------------------------------
p, raizes_fio = forma(reto), forma(nasce)
fio[(fio >= 0) & (de_pata(nasce)[fio] > .5) & (nasce[fio][:, 2] < .17)] = -1    # os das patas ficam na pele delas
e_fio = fio >= 0
de = fio[e_fio]
prumo = suave(nasce[de][:, 2] - reto[e_fio][:, 2], 0, .012)[:, None]
p[e_fio] = p[e_fio] * (1 - prumo) + (raizes_fio[de] + reto[e_fio] - nasce[de]) * prumo     # cada fio pende reto de onde nasce
w = do_queixo(p, lado)
w[e_fio] = do_queixo(raizes_fio)[de]
nasce_z = raizes_fio.copy()


def turma(q):
    """Em que osso de musgo fica o fio que nasce em q (chefe), ou None: fio curto da cara, que vai com ela."""
    x, y, z = q
    l = "d" if x > 0 else "e"
    if z > .425 and y < -.06:
        return "coroa_" + l
    if y < -.215:
        return None
    if y > .20:
        return "rabo_" + "abc"[int(y > .33) + int(y > .45)]
    return ("gola_" if y < -.055 else "flanco_") + l


osso, valor = np.where(w > 1e-3, OSSO["pele_queixo"], OSSO["corpo"]), w.copy()
for i, q in enumerate(raizes_fio):
    t = turma(q)
    k = fio == i
    if t:
        osso[k], valor[k] = OSSO[t], np.clip((q[2] - p[k, 2]) / FIO_MAX, 0, 1)
passo("pose; fios por osso: " + ", ".join("%s %d" % (n, sum(turma(q) == n for q in raizes_fio)) for n in PECAS_LODO[8:]))


_pele = BVHTree.FromPolygons([Vector(q) for q in p], [tuple(f.vertices) for f in corpo.data.polygons])


def pele_embaixo(q):
    """Altura da pele do queixo embaixo de cada ponto."""
    r = [_pele.ray_cast(Vector(v) - Vector((0, 0, .0015)), Vector((0, 0, -1)), .12)[0] for v in q]
    return np.array([v.z if v else u[2] - .004 for v, u in zip(r, q)])


def saco_da_boca(bm, vs):
    """O céu, o chão e a garganta: anéis que vão dos lábios até a goela. Devolve pontos (boca fechada), pesos e cores novos."""
    n = len(cima)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(p[cima], axis=0), axis=1))]); s /= s[-1]
    ang = np.pi * (1 - s)
    G = DOBRA + [0, .004, .002]
    M = 15
    novos, pesos, cores = [], [], []
    base = len(p)
    aneis = {}
    for sinal, contorno in ((-1, cima), (1, baixo)):
        labio = p[contorno]
        goela = G + np.stack([.040 * np.cos(ang), np.zeros(n), -sinal * .030 * np.sin(ang)], 1)
        linhas = [list(contorno)]
        for j in range(1, M + 4):
            t = min(1, j / M)
            q = labio * (1 - t) + goela * t
            fundo = np.sin(np.pi * t ** .62) * np.sin(ang) ** .6 * (.026 if sinal < 0 else .017)
            if sinal > 0:     # o chão não fura o queixo
                fundo = np.minimum(fundo, np.maximum(.0015, q[:, 2] - pele_embaixo(q) - .007))
            q[:, 2] -= sinal * fundo
            if j > M:      # a goela desce para dentro do pescoço
                k = (j - M) / 3
                q = G + (q - G) * (1 - .62 * k) + np.array([0, .055, -.020]) * k
            rugas = np.sin(t * 34 + .6 * np.cos(ang * 2)) if sinal < 0 else 0
            q[:, 2] += .0011 * rugas * (t < 1)
            wj = do_queixo(q, sinal) * (1 - suave(j, M, M + 3)) + .35 * suave(j, M, M + 3)
            grao = ruido(q, 70, 3.0 + sinal)
            quente = suave(t, .52, 1.0) + (.62 * np.exp(-((t - .40) / .20) ** 2) * suave(grao + .5 * ruido(q, 34, 6.0), -.05, .40) if sinal > 0 else .25 * suave(grao, .15, .4) * t)
            carne = np.array([.255, .135, .085]) * (1 + .5 * grao[:, None]) * (1 - .25 * (np.asarray(rugas) < -.2))[..., None]
            c = carne + (seiva(quente * .95 + .1 * grao) - carne) * suave(quente, .18, .55)[:, None]
            if j == 1:
                c = np.tile([.29, .215, .150], (n, 1)) * (1 + .4 * grao[:, None])
            inicio = base + len(novos)
            novos += list(q); pesos += list(wj); cores += list(c)
            linhas.append(list(range(inicio, inicio + n)))
        aneis[sinal] = linhas
    novos, pesos, cores = np.array(novos), np.array(pesos), np.array(cores)
    for q in novos:
        vs.append(bm.verts.new(q))
    for j in range(1, M + 4):   # solda as bochechas: a ponta do anel de baixo usa o ponto do de cima
        for k in (0, -1):
            aneis[1][j][k] = aneis[-1][j][k]
    for sinal in (-1, 1):
        L = aneis[sinal]
        for la, lb in zip(L, L[1:]):
            for i in range(n - 1):
                quad = [la[i], la[i + 1], lb[i + 1], lb[i]]
                quad = [v for v, u in zip(quad, quad[1:] + quad[:1]) if v != u]
                if len(set(quad)) >= 3:
                    try:
                        bm.faces.new([vs[v] for v in quad])
                    except ValueError:
                        pass
    fim = aneis[-1][-1] + aneis[1][-1][-2:0:-1]
    bm.faces.new([vs[v] for v in fim])
    return novos, pesos, cores


bm = bmesh.new(); bm.from_mesh(corpo.data); bm.verts.ensure_lookup_table()
for v, q in zip(bm.verts, p):
    v.co = q
vs = list(bm.verts)
novos, pesos, cores = saco_da_boca(bm, vs)
soltos = [v for v in bm.verts if not v.link_faces]
bm.verts.index_update()
fica = np.array([bool(v.link_faces) for v in bm.verts])
bmesh.ops.delete(bm, geom=soltos, context="VERTS")
bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
print("  bordas abertas depois do saco:", sum(e.is_boundary for e in bm.edges))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
bm.to_mesh(corpo.data); bm.free()
tinta = np.concatenate([np.zeros((len(p), 3)), cores])[fica]
cobre = np.concatenate([np.zeros(len(p)), np.ones(len(cores))])[fica]
fechada = np.concatenate([p, novos])[fica]
w = np.concatenate([w, pesos])[fica]
osso = np.concatenate([osso, np.where(pesos > 1e-3, OSSO["pele_queixo"], OSSO["corpo"])])[fica]
valor = np.concatenate([valor, pesos])[fica]
fio = np.concatenate([fio, np.full(len(pesos), -1)])[fica]
C_CIMA, C_BAIXO = p[cima], p[baixo]
passo("boca")

# --- as bolsas de seiva nas costas: a pele afunda num ninho embaixo de cada uma -------------------------------------
# (y, graus para o lado d, raio, osso, crias)
BOLSAS = [(.030, 2, .057, "bolsa_1", 3), (.088, -40, .041, "bolsa_2", 2), (.100, 37, .043, "bolsa_3", 2), (.008, 50, .026, "corpo", 1), (.014, -52, .024, "corpo", 1),
          (.140, -5, .030, "corpo", 2), (.176, 24, .020, "corpo", 1), (.168, -30, .021, "corpo", 1), (.060, 72, .019, "corpo", 1), (.052, -74, .020, "corpo", 1)]
bvh = BVHTree.FromPolygons([Vector(q) for q in fechada], [tuple(f.vertices) for f in corpo.data.polygons])


class Ninho:
    """Onde uma bolsa assenta: acha o dorso olhando de fora para o meio do corpo, sem contar as plantas."""
    def __init__(self, y, graus, r):
        g = math.radians(graus)
        self.r, self.cima = r, np.array([math.sin(g), 0, math.cos(g)])
        self.lado, self.y = np.array([math.cos(g), 0, -math.sin(g)]), np.array([0, 1.0, 0])
        self.eixo = np.array([0, y, np.interp(y, (0, .2), (.28, .22))])
        h = [self.pele(k * r * .6, a) for k, a in [(0, 0)] + [(1, a) for a in np.linspace(0, 6.28, 10)[:-1]]]
        self.centro = self.eixo + self.cima * (np.percentile(h, 25) + r * .50)

    def pele(self, longe, a):
        """Distância do eixo do corpo à pele, na direção da bolsa, num ponto em volta dela."""
        q = self.eixo + (self.lado * math.cos(a) + self.y * math.sin(a)) * longe
        toque = bvh.ray_cast(Vector(q + self.cima * .5), Vector(-self.cima))[0]
        return (np.array(toque) - self.eixo) @ self.cima if toque else .06

    def cavar(self, p):
        d = p - self.centro; h = d @ self.cima
        ro = np.sqrt(np.maximum(0, (d ** 2).sum(1) - h ** 2))
        k = (ro < self.r * 1.02) & (h > -self.r * 1.5)
        p[k] -= self.cima * np.maximum(0, h[k] + np.sqrt((self.r * 1.02) ** 2 - ro[k] ** 2) * .93)[:, None]


ninhos = [Ninho(*b[:3]) for b in BOLSAS]
for n in ninhos:
    n.cavar(fechada)
passo("ninhos: " + " ".join("(%.3f %.3f %.3f)" % tuple(n.centro) for n in ninhos))

aberta = abrir(fechada, w)
e_fio = (fio >= 0) & (w > 1e-3)       # os fios dos lábios descem com o lábio, sem girar
if e_fio.any():
    onde = raizes_fio[fio[e_fio]]
    aberta[e_fio] = fechada[e_fio] + abrir(onde, w[e_fio]) - onde
por_coords(corpo, aberta)
marcar(corpo, osso, valor)


# --- a pintura: olhos e veias de seiva, ponto a ponto da textura ----------------------------------------------------
def onde_fica(o, lado_px):
    """Para cada ponto da textura, o lugar dele no corpo (-9 fora das peças)."""
    m = bpy.data.materials.new("lugar"); m.use_nodes = True
    img = bpy.data.images.new("lugar", lado_px, lado_px, alpha=False, float_buffer=True); img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.full(lado_px * lado_px * 4, -9, np.float32))
    n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n
    o.data.materials.clear(); o.data.materials.append(m)
    cena.render.engine = "CYCLES"; cena.cycles.device = "CPU"; cena.cycles.samples = 1
    so(o); bpy.ops.object.bake(type="POSITION", use_clear=False, margin=3)
    px = np.empty(lado_px * lado_px * 4, np.float32); img.pixels.foreach_get(px); bpy.data.images.remove(img)
    return px.reshape(lado_px, lado_px, 4)[:, :, :3]


def nuvem(q, escala, semente):
    """Ruído macio em 3D feito com senos: rápido o bastante para milhões de pontos."""
    r = np.random.default_rng(semente); s = np.zeros(len(q), np.float32)
    for k in range(9):
        v = r.normal(size=3); v *= escala * r.uniform(.6, 1.5) / np.linalg.norm(v)
        s += np.sin(q @ v.astype(np.float32) + r.uniform(0, 6.28) + 1.4 * np.sin(q @ (v[[1, 2, 0]] * .73).astype(np.float32) + r.uniform(0, 6.28)))
    return s / 4.2


OLHOS = []
def pintura():
    im = Image.open(a.textura).convert("RGB").resize((a.cor, a.cor), Image.BICUBIC)
    c = np.asarray(im)[::-1].astype(np.float32).reshape(-1, 3) / 255
    q = onde_fica(corpo, 2048)
    q = np.stack([np.asarray(Image.fromarray(q[:, :, k]).resize((a.cor, a.cor), Image.BILINEAR)) for k in range(3)], 2).reshape(-1, 3)
    vale = q[:, 0] > -1
    # o que já era seiva na pintura do mascote acende na cor da seiva do chefe
    acesa = suave(c[:, 0] - c[:, 2], .33, .47) * suave(c[:, 0], .50, .66)
    i = np.flatnonzero(acesa > .01)
    c[i] = c[i] * (1 - acesa[i, None]) + seiva(.30 + .75 * suave(c[i, 1], .24, .62)) * acesa[i, None]
    # veias nas pernas, no peito e escorrendo das bolsas: seiva no fundo das rugas
    i = np.flatnonzero(vale & (q[:, 2] > .050) & (q[:, 2] < .40) & (q[:, 1] < .26) & (q[:, 1] > -.24))
    g = q[i]
    perna = suave(np.abs(g[:, 0]), .085, .115) * (1 - suave(g[:, 2], .235, .29)) * (.35 + .65 * suave(-g[:, 0], -.02, .05))    # do lado d o mascote já tem
    peito = suave(-g[:, 1], .125, .16) * (1 - suave(np.abs(g[:, 0]), .03, .075)) * (1 - suave(g[:, 2], .26, .31))
    flanco = suave(np.abs(g[:, 0]), .055, .085) * suave(g[:, 2], .20, .25) * suave(g[:, 1], -.03, .02) * (1 - suave(g[:, 1], .14, .19))
    onde = np.maximum(np.maximum(perna * suave(g[:, 2], .060, .095), peito * .8), flanco * .8)
    comprida = nuvem(g * np.float32([1, 1, .30]), 62, 1)          # riscos em pé, como lodo que escorre
    quebra = nuvem(g, 26, 2)
    escuro = 1 - suave(c[i].mean(1), .16, .30)
    fina = np.abs(comprida) + .20 * (1 - onde) + .12 * suave(-quebra, -.35, .25) - .05 * escuro
    vivo = (1 - suave(fina, .022, .062)) * suave(onde, .25, .6)
    luz = (1 - suave(fina, .03, .20)) * suave(onde, .25, .6)
    c[i] = c[i] * (1 - .30 * luz[:, None]) + np.array([.62, .30, .06]) * .30 * luz[:, None]
    c[i] = c[i] * (1 - vivo[:, None]) + seiva(.38 + .5 * suave(quebra, -.2, .6)) * vivo[:, None]
    # os olhos: âmbar aceso com a pupila em fenda
    for s, lugar in OLHOS:
        d = q - lugar
        i = np.flatnonzero(vale & ((d ** 2).sum(1) < .030 ** 2) & (q[:, 0] * s > 0))
        u, v = -d[i, 1], d[i, 2]         # ao longo do focinho e para cima
        u, v = u * .94 - v * .34, u * .34 + v * .94
        r = (u / .0165) ** 2 + (v / .0072) ** 2
        luz = np.exp(-r / 2.4)[:, None] * .55
        base = c[i] * (1 - luz) + np.array([.50, .30, .11]) * luz
        k = (1 - suave(r, .62, 1.15))[:, None]
        iris = seiva(1.02 - r * .52 + .10 * np.sin(np.arctan2(v, u) * 19))
        fenda = (1 - suave(np.abs(u) / .0030 + (v / .0075) ** 2 * .8, .55, 1.0))[:, None]
        iris = iris * (1 - fenda) + np.array([.05, .025, .012]) * fenda
        c[i] = base * (1 - k) + iris * k
    arq = os.path.join(tempfile.mkdtemp(), "pintada.png")
    Image.fromarray((np.clip(c.reshape(a.cor, a.cor, 3)[::-1], 0, 1) * 255 + .5).astype(np.uint8)).save(arq)
    return bpy.data.images.load(arq)


# o olho está onde a pintura do mascote é mais acesa, nos dois lados da cara
px = np.asarray(Image.open(a.textura).convert("RGB").resize((1024, 1024), Image.BICUBIC))[::-1].astype(float) / 255
uv = np.empty(len(corpo.data.loops) * 2); corpo.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2) % 1
v = np.empty(len(corpo.data.loops), int); corpo.data.loops.foreach_get("vertex_index", v)
cl = px[np.minimum((uv[:, 1] * 1024).astype(int), 1023), np.minimum((uv[:, 0] * 1024).astype(int), 1023)]
brilho = np.zeros(len(aberta)); np.maximum.at(brilho, v, cl[:, 0] - cl[:, 2])
for s in (1, -1):
    k = (aberta[:, 0] * s > .035) & (aberta[:, 1] < -.29) & (aberta[:, 1] > -.40) & (aberta[:, 2] > .355) & (aberta[:, 2] < .42) & (brilho > .30) & (cobre < .5)
    if k.sum() >= 3:
        OLHOS.append((s, np.average(aberta[k], axis=0, weights=brilho[k] ** 3)))
if len(OLHOS) == 1:     # no mascote só um olho está aberto: o outro fica no mesmo lugar do lado de lá, na pele
    s, l = OLHOS[0]
    pele = BVHTree.FromPolygons([Vector(q) for q in aberta], [tuple(f.vertices) for f in corpo.data.polygons])
    do_lado = pele.ray_cast(Vector((-s * .2, l[1], l[2])), Vector((s, 0, 0)))[0]
    OLHOS.append((-s, np.array(do_lado)))
print("  olhos:", [(s, l.round(4).tolist()) for s, l in OLHOS])
img = pintura()
pintar(corpo, tinta, cobre)
luz_propria(corpo, img, por_cima=True)
passo("pintura")

grupos = [([corpo], [36000])]


# --- a coroa de raízes ----------------------------------------------------------------------------------------------
def coroa(s, semente):
    r = np.random.default_rng(semente)
    E = lambda *pts: [np.array([s * x, y, z]) + r.uniform(-1, 1, 3) * .007 * (i > 1) for i, (x, y, z) in enumerate(pts)]
    viga = E((.030, -.205, .405), (.078, -.200, .462), (.140, -.180, .505), (.204, -.170, .562), (.246, -.186, .638), (.243, -.222, .715), (.205, -.262, .775))
    dentro = E((.016, -.185, .420), (.040, -.160, .500), (.066, -.140, .580), (.062, -.142, .662), (.034, -.168, .728))
    partes = [raiz(viga, .029, .0042, semente, 5, 1.5, passo=.0019, lados=84, acesa=.62, nos=((.40, .22), (.62, .25)), musgo=.62),
              raiz(dentro, .020, .0034, semente + 1, 4, 1.4, passo=.0019, lados=64, acesa=.50, nos=((.55, .25),), musgo=.55),
              raiz(enrosca(viga, lambda u: .024 - .017 * u, semente + .3, 2.1, 0, 0, .02, .74), .0105, .0030, semente + 2, 3, 1.5, musgo=.35),
              raiz(enrosca(viga, lambda u: .025 - .016 * u, semente + 3.4, 1.7, 0, 0, .0, .55), .0085, .0026, semente + 3, 3, 1.2, musgo=.35),
              raiz(enrosca(dentro, lambda u: .017 - .010 * u, semente + 1.1, 1.8, 0, 0, .0, .7), .0070, .0024, semente + 4, 3, 1.2, musgo=.3)]
    galhos = [  # (pontos, grossura)
        (E((.082, -.200, .462), (.098, -.258, .500), (.118, -.318, .540), (.116, -.352, .604)), .0135),      # o galho da testa, para a frente
        (E((.112, -.300, .528), (.140, -.332, .552), (.152, -.340, .590)), .0070),
        (E((.142, -.180, .506), (.158, -.118, .556), (.152, -.066, .618), (.128, -.040, .682)), .0135),      # para trás
        (E((.156, -.105, .568), (.188, -.076, .600), (.196, -.052, .648)), .0070),
        (E((.206, -.170, .564), (.262, -.158, .574), (.312, -.176, .600), (.336, -.206, .652)), .0125),      # para fora
        (E((.286, -.166, .586), (.318, -.140, .628), (.314, -.128, .676)), .0065),
        (E((.206, -.170, .566), (.186, -.142, .628), (.168, -.140, .698), (.176, -.160, .752)), .0120),      # para cima
        (E((.180, -.140, .650), (.146, -.120, .690), (.128, -.124, .738)), .0062),
        (E((.246, -.186, .640), (.292, -.196, .684), (.308, -.222, .738)), .0095),
        (E((.243, -.222, .714), (.258, -.262, .744), (.246, -.296, .776)), .0062),
        (E((.066, -.140, .582), (.094, -.112, .630), (.098, -.100, .686)), .0080),
        (E((.020, -.215, .425), (.026, -.250, .470), (.040, -.268, .520)), .0085)]                            # espinho do meio da testa
    pontas = []
    for i, (pts, g) in enumerate(galhos):
        partes.append(raiz(pts, g, .0022, semente + 10 + i, 3, 1.3, musgo=.5, acesa=.30 if i in (0, 11) else 0))
        pontas.append((pts[-1], pts[-1] - pts[-2]))
    for pts in (viga, dentro):
        pontas.append((pts[-1], pts[-1] - pts[-2]))
    madeira = juntar(partes, "coroa")
    marcar(madeira, OSSO["cabeca"])
    folhas = []
    for i, (q, d) in enumerate(pontas):
        d = d / np.linalg.norm(d)
        for j in range(int(r.integers(2, 5))):
            para = d + r.normal(size=3) * .75
            folhas.append(folha(q - d * r.uniform(.0, .022), para, r.uniform(.018, .031), r.uniform(.0065, .0100), float(semente + i * 7 + j)))
    folhas = juntar(folhas, "folhas"); marcar(folhas, OSSO["cabeca"])
    # cortinas de musgo nos galhos que saem para os lados
    fios_, onde = [], [(galhos[4][0], .18, .75, 6, .150), (viga, .34, .60, 6, .125), (galhos[2][0], .25, .70, 4, .110), (galhos[0][0], .35, .80, 3, .075), (galhos[8][0], .3, .8, 3, .100)]
    for pts, u0, u1, n, maior in onde:
        q, c = curva(pts, .004)
        for j, u in enumerate(np.linspace(u0, u1, n)):
            k = int(u * (len(q) - 1)); comp = maior * r.uniform(.55, 1.0) * (.75 + .25 * math.sin(math.pi * j / max(1, n - 1)))
            o = fio_novo(q[k] + [0, 0, -.004], comp, r.uniform(.0030, .0050), float(semente + j * 3.1 + u))
            fios_.append(o)
            marcar(o, OSSO["coroa_" + ("d" if s > 0 else "e")], np.clip((q[k][2] - coords(o)[:, 2]) / FIO_MAX, 0, 1))
    return madeira, folhas, juntar(fios_, "cortina")


from raizes import fio as fio_novo  # noqa: E402  (o nome "fio" aqui é o número do fio de cada ponto)
for s, semente in ((1, 21), (-1, 47)):
    madeira, folhas, cortina = coroa(s, semente)
    grupos += [([madeira], [5200]), ([folhas], [700]), ([cortina], [900])]
passo("coroa")


# --- presas, dentes e barba ----------------------------------------------------------------------------------------
def dente(base, para, comp, r, curva_, semente):
    para = np.asarray(para, float); para /= np.linalg.norm(para)
    pts = [base - para * comp * .25, base + para * comp * .30, base + para * comp * .70 + np.asarray(curva_) * comp * .10, base + para * comp + np.asarray(curva_) * comp * .32]
    q, s = curva(pts, .0012); u = s / s[-1]
    d, e1, e2 = quadros(q)
    th = np.linspace(0, 2 * np.pi, 20, endpoint=False); T, U = np.meshgrid(th, u)
    R = r * np.sqrt(np.clip(1 - U ** 1.9, .004, 1)) * (1 + .05 * np.abs(np.sin(T * 3 + semente)))
    P0 = np.stack([np.cos(T), np.sin(T), U * 1.5], -1).reshape(-1, 3)
    risco = ruido(P0 * [3, 3, .5], 1.5, semente).reshape(T.shape)
    c = np.array([.200, .130, .070]) + (np.array([.660, .580, .420]) - np.array([.200, .130, .070])) * suave(U + .22 * risco, .18, .62)[..., None]
    return grade("dente", q[:, None] + (e1[:, None] * np.cos(T)[..., None] + e2[:, None] * np.sin(T)[..., None]) * R[..., None], c * (1 + .10 * risco[..., None]))


def no_labio(C, u):
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(C, axis=0), axis=1))]); s /= s[-1]
    q = np.array([np.interp(u, s, C[:, k]) for k in range(3)]); t = np.array([np.interp(min(1, u + .02), s, C[:, k]) - np.interp(max(0, u - .02), s, C[:, k]) for k in range(3)])
    fora = np.array([t[1], -t[0], 0]); fora /= np.linalg.norm(fora)
    return q, fora if fora[1] < .2 else -fora


dentes = {"cabeca": [], "mandibula": []}
for u, comp, r, pra_fora in ((.33, .046, .0082, .10), (.67, .044, .0080, .10), (.25, .024, .0052, -.02), (.75, .025, .0052, -.02), (.41, .020, .0045, .0), (.59, .021, .0045, .0),
                             (.47, .016, .0040, .0), (.54, .015, .0040, .0), (.18, .018, .0045, -.05), (.82, .018, .0045, -.05), (.12, .013, .0038, -.1), (.88, .013, .0038, -.1)):
    q, fora = no_labio(C_CIMA, u)
    dentes["cabeca"].append(dente(q - fora * .0055 + [0, 0, .003], np.array([0, 0, -1]) + fora * pra_fora, comp, r, -fora * .6, u * 50))
for u, comp, r, pra_fora in ((.275, .070, .0110, .42), (.725, .066, .0108, .42), (.37, .026, .0055, .05), (.63, .025, .0055, .05), (.44, .017, .0042, .0), (.56, .018, .0042, .0),
                             (.20, .020, .0048, .0), (.80, .020, .0048, .0), (.14, .014, .0040, .0), (.86, .014, .0040, .0)):
    q, fora = no_labio(C_BAIXO, u)
    dentes["mandibula"].append(dente(q - fora * (.0045 if comp < .05 else .001) + [0, 0, -.004], np.array([0, 0, 1]) + fora * pra_fora, comp, r, [0, 0, 1.0], u * 50 + 7))
for n, lista in dentes.items():
    o = juntar(lista, "dentes_" + n)
    if n == "mandibula":
        por_coords(o, abrir(coords(o), 1.0))
    marcar(o, OSSO[n]); grupos.append(([o], [520]))
seivas = []
for i, (u, dentro) in enumerate(((.24, .012), (.31, .017), (.45, .011), (.57, .020), (.69, .014), (.78, .012))):
    (q0, fora), (q1, _) = no_labio(C_CIMA, u), no_labio(C_BAIXO, u + sorte.uniform(-.02, .02))
    de, ate = q0 - fora * dentro + [0, 0, .008], abrir((q1 - fora * dentro - [0, 0, .006])[None], 1.0)[0]
    o = fio_de_seiva(de, ate, sorte.uniform(.0030, .0048), i * 3.3)
    z = coords(o); marcar(o, OSSO["pele_queixo"], np.clip((de[2] - z[:, 2]) / (de[2] - ate[2]), 0, 1)); seivas.append(o)
grupos.append(([juntar(seivas, "seiva")], [420]))
barba = []
for i, (x, y) in enumerate([(-.030, -.375), (-.012, -.392), (.008, -.396), (.026, -.380), (-.040, -.345), (.038, -.350), (-.018, -.350), (.014, -.345), (.0, -.318), (-.030, -.312), (.028, -.310)]):
    alvo = bvh.ray_cast(Vector((x, y, .1)), Vector((0, 0, 1)))[0]
    if alvo is None or alvo.z > .36:
        continue
    q = np.array(alvo) + [0, 0, .004]
    q2 = abrir(q[None], do_queixo(q[None], 1))[0]
    o = fio_novo(q2, sorte.uniform(.045, .105) * (1.15 - abs(x) * 9), sorte.uniform(.0032, .0052), 80 + i * 2.7)
    marcar(o, OSSO["barba"], np.clip((q2[2] - coords(o)[:, 2]) / FIO_MAX, 0, 1)); barba.append(o)
grupos.append(([juntar(barba, "barba")], [700]))
passo("dentes e barba")

# --- as bolsas e as raízes que as seguram ----------------------------------------------------------------------------
dedos = []
for i, (nh, (_, _, r, n, crias)) in enumerate(zip(ninhos, BOLSAS)):
    o = bolsa(nh.centro, r, 1.3 + i * 2.1, crias, nh.cima, nome=n)
    marcar(o, OSSO[n], 0.0 if n == "corpo" else suave((coords(o) - nh.centro) @ nh.cima / r, -.95, -.35))
    grupos.append(([o], [560 if r > .05 else 320 if r > .03 else 130]))
    quantas = 7 if r > .05 else 6 if r > .03 else 4
    for j in range(quantas):
        g = 2 * math.pi * (j + sorte.uniform(-.25, .25)) / quantas + i
        torto, alto = sorte.uniform(-.5, .5), sorte.uniform(.20, .80)

        def f(rr, h, dg=0):
            return nh.centro + (nh.lado * math.cos(g + dg) + nh.y * math.sin(g + dg)) * rr * r + nh.cima * h * r
        onde = lambda rr: float(np.clip((nh.pele(rr * r, g) - (nh.centro - nh.eixo) @ nh.cima) / r, -1.9, -.1))     # altura da pele ali
        h0, h1 = onde(1.95), onde(1.45)
        dedos.append(raiz([f(2.0, h0 - .35), f(1.62, h0 + .02), f(1.28, max(h1, -.75) + .12, torto * .2), f(1.13, -.10, torto * .5), f(1.09 - .35 * alto ** 2, .15 + .45 * alto, torto * .8), f(1.02 - .52 * alto ** 2, .35 + .70 * alto, torto * 1.1)],
                          r * .16 + .0022, .0018, 60 + i * 9 + j, 3, .9, passo=.0030, lados=30, musgo=.55))
o = juntar(dedos, "dedos"); marcar(o, OSSO["corpo"]); grupos.append(([o], [3800]))
passo("bolsas")

print("TOTAL pedido:", sum(t for _, ts in grupos for t in ts))
if a.espiar:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.espiar)); passo("salvo"); sys.exit()
assar_corpo(grupos, a.saida, "col_mae_lodo", a.cor, a.relevo, a.fresta, lambda c: np.clip((c[:, :, 0] - c[:, :, 2] * 2.4 - .35) * 5, 0, 1), marca="pontos")
