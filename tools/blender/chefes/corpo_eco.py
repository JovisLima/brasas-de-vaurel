# Corpo do Eco-de-Pedra (chefe) a partir do modelo em alta do Ecozinho: o golem é cortado nos vincos em 19 pedras inteiras, uma
# por osso, com miolo de brasa nas juntas. Nas costas cresce um pedaço da Garganta dos Ecos: a fenda acesa por onde ele puxa o
# ar (ponto fraco), dois paredões e o arco por cima. A cabeça ganha queixo solto, para o rugido.
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0. Depois: tools/blender/antigos.py (esqueleto e animações).
# Uso: python3 tools/blender/chefes/corpo_eco.py modelo.obj textura.jpg saida.glb [--cor 4096] [--relevo 2048] [--espiar x.blend]
import argparse, math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from lajes import *  # noqa: E402,F403
from lajeado import *  # noqa: E402,F403
from juntas_eco import *  # noqa: E402,F403
from mathutils.kdtree import KDTree  # noqa: E402

FERRAMENTAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
MOD = os.path.join(FERRAMENTAS, "..", "..", "assets", "modelos", "tripo")
ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", help="só monta o corpo em alta e salva neste .blend, sem assar")
a = ap.parse_args()
LADOS = (("d", 1), ("e", -1))


def junta(nome, l="d"):
    x, y, z = JUNTAS_ECO[nome]
    return Vector((x if l == "d" else -x, y, z))


# --- as pedras: sementes do mascote, corte levado para o vinco mais perto ----------------------------------------
def sementes():
    dd = lambda pts: [(sg * x, y, z) for x, y, z in pts for sg in (1, -1)]
    sementes = {
        "torso": dd([(0.05, -0.2, 0.62), (0.1, -0.18, 0.7), (0.1, -0.17, 0.56), (0.12, 0.17, 0.66), (0.05, 0.19, 0.72), (0.08, 0.13, 0.52), (0.05, 0.1, 0.82),
                     (0.04, -0.13, 0.47), (0.14, 0.1, 0.55), (0.14, -0.12, 0.5), (0.07, -0.06, 0.78)]) + [(0.0, 0.17, 0.6), (0.0, 0.1, 0.8), (0.0, -0.2, 0.55)],
        "bacia": dd([(0.05, 0.1, 0.42), (0.1, 0.1, 0.43), (0.03, 0.08, 0.36)]) + [(0.0, -0.09, 0.34), (0.0, 0.08, 0.33), (0.0, -0.1, 0.38)],
        "cabeca": [(0.0, -0.18, 0.82), (0.03, -0.17, 0.77), (-0.03, -0.17, 0.77), (0.0, -0.1, 0.86), (0.04, -0.12, 0.82), (-0.04, -0.12, 0.82)],
    }
    P = {"braco": [(0.27, 0.0, 0.85), (0.33, 0.0, 0.73), (0.22, 0.06, 0.88), (0.27, -0.1, 0.72), (0.29, 0.1, 0.72), (0.3, 0.0, 0.63), (0.28, 0.0, 0.56), (0.25, 0.05, 0.55), (0.2, -0.08, 0.8)],
         "antebraco": [(0.41, -0.02, 0.52), (0.46, -0.05, 0.42), (0.33, -0.08, 0.42), (0.42, 0.04, 0.5), (0.35, 0.05, 0.42), (0.44, -0.12, 0.4)],
         "mao": [(0.4, -0.14, 0.22), (0.36, -0.15, 0.18), (0.27, -0.1, 0.28), (0.42, -0.08, 0.22), (0.35, -0.03, 0.2)],
         "coxa": [(0.12, -0.08, 0.38), (0.17, 0.0, 0.36), (0.12, 0.07, 0.33), (0.08, -0.03, 0.33)],
         "canela": [(0.17, -0.05, 0.16), (0.15, 0.07, 0.18), (0.21, 0.03, 0.2), (0.15, -0.1, 0.24), (0.1, 0.0, 0.18), (0.16, -0.09, 0.2)],
         "pe": [(0.18, -0.14, 0.04), (0.22, 0.0, 0.04), (0.15, 0.08, 0.04), (0.1, -0.06, 0.04), (0.26, -0.1, 0.03), (0.24, 0.05, 0.05)]}
    for l, sg in (("d", 1), ("e", -1)):
        for n, pts in P.items():
            sementes[n + "_" + l] = [(sg * x, y, z) for x, y, z in pts]
    return sementes


kit = {"__file__": os.path.join(FERRAMENTAS, "antigos.py"), "__name__": "kit", "MASCOTES": {}}
for arq in ("rig_lib.py", "pesos_regioes.py"):
    exec(open(os.path.join(FERRAMENTAS, arq), encoding="utf-8").read(), kit)
inteiro = ler(a.obj, "inteiro")
co = coords(inteiro) @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()
por_coords(inteiro, co)
dono, meio = no_vinco(inteiro, np.array(kit["separar_regioes"](inteiro, sementes())), lajes(inteiro))
for l, _ in LADOS:   # o monte do ombro fica quando o braço sobe
    dono[(dono == "braco_" + l) & (meio[:, 2] > .64)] = "ombreira_" + l
dono[(dono == "torso") & (meio[:, 2] < .53)] = "ventre"
dono[dono == "torso"] = "peito"
dono = sem_migalhas(inteiro, dono)
passo("%d pedras" % len(set(dono)))


# --- a pintura: brasa na espiral do peito, nos olhos e nas rachaduras --------------------------------------------
def fogo(t):
    t = np.clip(t, 0, 1)
    return np.stack([np.interp(t, (0, .3, .65, 1), v) for v in ((.26, .74, .98, 1.0), (.045, .15, .40, .74), (.012, .012, .035, .21))], -1)


def onde_fica(o, lado):
    """Para cada ponto da textura, o lugar dele no corpo (-9 fora das peças)."""
    m = bpy.data.materials.new("lugar"); m.use_nodes = True
    img = bpy.data.images.new("lugar", lado, lado, alpha=False, float_buffer=True); img.colorspace_settings.name = "Non-Color"
    img.pixels.foreach_set(np.full(lado * lado * 4, -9, np.float32))
    n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n
    o.data.materials.clear(); o.data.materials.append(m)
    cena.render.engine = "CYCLES"; cena.cycles.device = "CPU"; cena.cycles.samples = 1
    so(o); bpy.ops.object.bake(type="POSITION", use_clear=False, margin=3)
    px = np.empty(lado * lado * 4, np.float32); img.pixels.foreach_get(px); bpy.data.images.remove(img)
    return px.reshape(lado, lado, 4)[:, :, :3]


ESPIRAL = np.array([(450, 432), (462, 385), (500, 364), (560, 369), (606, 400), (629, 450), (616, 512), (560, 560), (470, 589), (378, 574), (326, 520), (306, 455),
                    (301, 395), (320, 332), (378, 240), (470, 203), (572, 186), (640, 233), (722, 287), (778, 330), (818, 388), (862, 462), (816, 514), (770, 592),
                    (700, 681), (612, 742), (538, 792)], float)   # lida numa foto de frente
ESPIRAL = np.stack([-.03 + (ESPIRAL[:, 0] - 50) * .00012, .66 - (ESPIRAL[:, 1] - 41) * .00012], 1)
OLHOS = ((-.0165, .7783, 1), (.0255, .7786, -1))


def longe_da_linha(p, linha):
    d = np.full(len(p), 9.0); anda = np.zeros(len(p)); feito = 0.0
    total = np.linalg.norm(np.diff(linha, axis=0), axis=1).sum()
    for q0, q1 in zip(linha, linha[1:]):
        v = q1 - q0; c = np.linalg.norm(v)
        t = np.clip(((p - q0) @ v) / (v @ v), 0, 1)
        e = np.linalg.norm(p - q0 - t[:, None] * v, axis=1)
        k = e < d
        d[k], anda[k] = e[k], (feito + t[k] * c) / total
        feito += c
    return d, anda


def pintura():
    im = Image.open(a.textura).convert("RGB").resize((a.cor, a.cor), Image.BICUBIC)
    c = np.asarray(im)[::-1].astype(np.float32) / 255
    p = onde_fica(inteiro, 2048)
    p = np.stack([np.asarray(Image.fromarray(p[:, :, k]).resize((a.cor, a.cor), Image.BILINEAR)) for k in range(3)], 2)
    c = c.reshape(-1, 3).copy(); p = p.reshape(-1, 3)
    # o que já era brasa na pintura do mascote fica da cor da brasa dos chefes
    acesa = suave(c[:, 0] - c[:, 2], .40, .56) * suave(c[:, 0], .55, .72)
    i = np.flatnonzero(acesa > .01)
    c[i] = c[i] * (1 - acesa[i, None]) + fogo(.35 + .75 * suave(c[i, 1], .22, .62)) * acesa[i, None]
    # a espiral
    i = np.flatnonzero((p[:, 1] < -.14) & (np.abs(p[:, 0] - .022) < .07) & (np.abs(p[:, 2] - .606) < .062) & (p[:, 1] > -1))
    q = p[i][:, [0, 2]] + np.stack([ruido(p[i], 180, 2.0), ruido(p[i], 180, 5.0)], 1) * .0008 if len(i) < 400000 else p[i][:, [0, 2]]
    d, anda = longe_da_linha(q, ESPIRAL)
    vivo = np.exp(-(d / (.0024 - .0006 * anda)) ** 2) * (1 - .35 * anda)
    luz = np.exp(-(d / .0085) ** 2)[:, None] * .55
    base = c[i] * (1 - luz) + c[i] * np.array([1.65, .72, .42]) * luz
    k = suave(vivo, .16, .42)[:, None]
    c[i] = base * (1 - k) + fogo(vivo * 1.12) * k
    # os olhos
    for x, z, s in OLHOS:
        i = np.flatnonzero((p[:, 1] < -.12) & (p[:, 1] > -1) & (np.abs(p[:, 0] - x) < .03) & (np.abs(p[:, 2] - z) < .02))
        u, v = p[i, 0] - x, p[i, 2] - z
        u, v = u * .965 - v * .262 * s, (u * .262 * s + v * .965)
        r = (u / .0115) ** 2 + (v / .0040) ** 2
        luz = np.exp(-r / 3.2)[:, None] * .85
        base = c[i] * (1 - luz) + c[i] * np.array([1.9, .62, .30]) * luz
        k = (1 - suave(r, .55, 1.15))[:, None]
        c[i] = base * (1 - k) + fogo(1.15 - r * .55) * k
    arq = os.path.join(tempfile.mkdtemp(), "pintada.png")
    Image.fromarray((np.clip(c.reshape(a.cor, a.cor, 3)[::-1], 0, 1) * 255 + .5).astype(np.uint8)).save(arq)
    return bpy.data.images.load(arq)


img = pintura()
passo("pintura")


# --- cortar ------------------------------------------------------------------------------------------------------
def miolo():
    """O que se vê onde a pedra abre: crosta escura partida, com brasa nas frestas. A mesma em todas as peças."""
    m = bpy.data.materials.get("miolo")
    if m:
        return m
    m = bpy.data.materials.new("miolo"); m.use_nodes = True
    ns, ls = m.node_tree.nodes, m.node_tree.links
    onde = ns.new("ShaderNodeTexCoord")
    torce = ns.new("ShaderNodeTexNoise"); torce.inputs["Scale"].default_value = 26; ls.new(onde.outputs["Object"], torce.inputs["Vector"])
    soma = ns.new("ShaderNodeVectorMath"); soma.operation = "MULTIPLY_ADD"; ls.new(torce.outputs["Color"], soma.inputs[0]); soma.inputs[1].default_value = (.022,) * 3
    ls.new(onde.outputs["Object"], soma.inputs[2])
    vo = ns.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = 24; ls.new(soma.outputs[0], vo.inputs["Vector"])
    ra = ns.new("ShaderNodeValToRGB"); ls.new(vo.outputs["Distance"], ra.inputs[0])
    el = ra.color_ramp.elements
    el[0].position, el[0].color = 0, (*linear((1.0, .62, .14)), 1)
    el[1].position, el[1].color = 1, (*linear((.20, .115, .08)), 1)
    for pos, cor in ((.028, (.98, .36, .03)), (.062, (.46, .08, .012)), (.12, (.15, .07, .045))):
        e = el.new(pos); e.color = (*linear(cor), 1)
    em = ns.new("ShaderNodeEmission"); em.name = "luz"; ls.new(ra.outputs[0], em.inputs[0])
    ls.new(em.outputs[0], ns["Material Output"].inputs[0]); m.cycles.emission_sampling = "NONE"
    return m


def tirar(nome):
    """Uma pedra: as faces dela, com os cortes fechados por um leque de miolo."""
    o = inteiro.copy(); o.data = inteiro.data.copy(); o.name = nome; cena.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero(dono != nome)], context="FACES")
    dentro = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
    for v in {v for e in bm.edges if e.is_boundary for v in e.verts}:   # duas pedras vizinhas não dividem ponto: cada uma segue o osso dela
        v.co += (dentro - v.co).normalized() * .0008
    fechar(bm)
    bm.to_mesh(o.data); bm.free()
    return o


def fechar(bm):
    tampa = bm.faces.layers.int.get("tampa") or bm.faces.layers.int.new("tampa")
    abertas = {e for e in bm.edges if e.is_boundary}
    while abertas:
        fila, anel = [abertas.pop()], []
        while fila:
            e = fila.pop(); anel.append(e)
            for v in e.verts:
                for f in v.link_edges:
                    if f in abertas:
                        abertas.discard(f); fila.append(f)
        vs = {v for e in anel for v in e.verts}
        c = bm.verts.new(sum((v.co for v in vs), Vector()) / len(vs))
        for e in anel:
            l = e.link_loops[0]
            f = bm.faces.new((l.link_loop_next.vert, l.vert, c)); f[tampa] = 1
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def vestir(o, por_cima=False):
    luz_propria(o, img, por_cima=por_cima)
    o.data.materials.append(miolo())
    t = np.zeros(len(o.data.polygons), np.int32)
    if "tampa" in o.data.attributes:
        o.data.attributes["tampa"].data.foreach_get("value", t)
    o.data.polygons.foreach_set("material_index", t)


def beira(o):
    """Distância de cada ponto ao corte mais perto."""
    t = np.zeros(len(o.data.polygons), np.int32); o.data.attributes["tampa"].data.foreach_get("value", t)
    vs = {v for f in np.flatnonzero(t) for v in o.data.polygons[f].vertices}
    arv = KDTree(max(1, len(vs)))
    for v in vs:
        arv.insert(o.data.vertices[v].co, v)
    arv.balance()
    return np.array([arv.find(v.co)[2] or 9 for v in o.data.vertices])


def crescer(o, k, pivo):
    o.data.transform(Matrix.Translation(pivo) @ Matrix.Scale(k, 4) @ Matrix.Translation(-pivo))


pedras = {n: tirar(n) for n in PECAS_ECO[:19] if n != "queixo"}
passo("cortado")


# --- a cabeça e o queixo solto -----------------------------------------------------------------------------------
def soltar_queixo(cab):
    """Corta a cara na linha da boca; o queixo sai inteiro, de um lado ao outro."""
    ponto, normal = Vector((0, -.170, .7484)), Vector((0, .115, -1)).normalized()   # o corte sobe para trás, até perto da orelha
    q = cab.copy(); q.data = cab.data.copy(); q.name = "queixo"; cena.collection.objects.link(q)
    tras = JUNTAS_ECO["queixo"][1] + .012
    for o, sinal in ((q, 1), (cab, -1)):
        bm = bmesh.new(); bm.from_mesh(o.data)
        tampa = bm.faces.layers.int.get("tampa")
        frente = lambda vs: all(v.co.y < tras + .004 for v in vs)
        geo = [g for g in (*bm.verts, *bm.edges, *bm.faces) if frente([g] if isinstance(g, bmesh.types.BMVert) else g.verts)]
        bmesh.ops.bisect_plane(bm, geom=geo, plane_co=ponto, plane_no=normal, dist=1e-6)
        baixo = lambda f: normal.dot(f.calc_center_median() - ponto) > 0 and f.calc_center_median().y < tras
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if baixo(f) != (sinal > 0)], context="FACES")
        fechar(bm); bm.to_mesh(o.data); bm.free()
    return q


pedras["queixo"] = soltar_queixo(pedras["cabeca"])
pe = junta("pescoco")
for n in ("cabeca", "queixo"):
    crescer(pedras[n], CABECA_MAIOR, pe)
for l, _ in LADOS:
    crescer(pedras["mao_" + l], PUNHO_MAIOR, junta("pulso", l))
    crescer(pedras["antebraco_" + l], 1 + (PUNHO_MAIOR - 1) * .5, junta("cotovelo", l))


# --- a garganta nas costas ---------------------------------------------------------------------------------------
RODA = (-.01, .70)   # (y, z) do eixo em volta do qual as costas viram nuca


def ao_longo(p):
    """Caminho da garganta: s sobe pelas costas e dobra por cima do ombro até a nuca. Devolve s e a direção para fora da pedra."""
    y, z = p[:, 1] - RODA[0], p[:, 2] - RODA[1]
    ang = np.arctan2(np.maximum(0, z), np.maximum(1e-4, y))
    return np.where(z < 0, z, ang * .19), np.stack([np.zeros(len(p)), np.cos(ang), np.sin(ang)], 1)


def eixo_garganta(s):
    return .012 * np.sin(np.asarray(s) * 21 + 15.3) + .004 * np.sin(np.asarray(s) * 55 + 38.5)


def abrir_garganta(o):
    """Uma fenda de cânion estreita, de paredes onduladas, acesa por dentro."""
    s0, s1 = GARGANTA
    bm = bmesh.new(); bm.from_mesh(o.data)
    for _ in range(5):
        p = np.array([v.co for v in bm.verts]); s, fora = ao_longo(p); bm.verts.index_update(); bm.normal_update()
        n = np.array([v.normal for v in bm.verts])
        ok = (np.abs(p[:, 0]) < .062) & (s > s0 - .02) & (s < s1 + .02) & (p[:, 1] > -.02) & ((n * fora).sum(1) > -.2)
        es = [e for e in bm.edges if ok[e.verts[0].index] and ok[e.verts[1].index] and e.calc_length() > .0028]
        if not es:
            break
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    n = np.array([v.normal for v in bm.verts])
    bm.to_mesh(o.data); bm.free()
    p = coords(o); s, fora = ao_longo(p)
    aqui = np.flatnonzero((np.abs(p[:, 0]) < .062) & (s > s0 - .012) & (s < s1 + .012) & (p[:, 1] > -.02) & ((n * fora).sum(1) > -.05))
    q, s, fora = p[aqui], s[aqui], fora[aqui]
    chapa = np.stack([q[:, 0], s, np.zeros(len(q))], 1)                    # a pedra desenrolada: o desenho não estica na curva
    camada = np.floor(s / .016 + ruido(chapa * [1, .4, 1], 14, 3.0) * .9)   # cada camada da rocha entra ou sai um pouco
    onda = (acaso(camada) - .5) * .009 + .003 * np.sin(s * 95 + q[:, 0] * 40)
    alto = (s - s0) / (s1 - s0)
    larga = .004 + (.017 + .014 * suave(alto, .2, .6)) * suave(alto, .0, .26) * (1 - suave(alto, .84, 1.0) * .8)
    d = np.abs(q[:, 0] - eixo_garganta(s) + ruido(chapa, 60, 4.0) * .004) + onda - larga     # negativo: dentro
    d = np.where((alto < 0) | (alto > 1), np.maximum(d, .004), d)
    dentro = d < 0
    fundo = suave(-d, .0, .015)
    # as paredes descem em degraus, uma camada por vez
    p[aqui] = q - fora * np.where(dentro, .074 * fundo + .004 * ruido(chapa, 70, 1.0) * fundo, -.004 * np.exp(-(d / .006) ** 2))[:, None]
    por_coords(o, p)
    cor, cobre = np.zeros((len(p), 3)), np.zeros(len(p))
    meio_ = np.clip(-d / np.maximum(.012, larga), 0, 1)
    risco = np.abs(np.modf(np.abs(s * 74 + ruido(chapa * [1, .5, 1], 30, 6.0) * .9 + np.abs(q[:, 0]) * 9))[0] - .5) * 2     # as paredes listradas do cânion
    calor = np.clip(.14 + 1.0 * meio_ ** .8 - .34 * suave(risco, .62, .95) * (1 - meio_ * .75) + .10 * ruido(chapa, 40, 8.0), 0, 1)
    c = fogo(calor)
    perto_ = np.exp(-np.clip(d, 0, 1) / .010)       # a luz de dentro lambe a beira
    morna = np.array([.60, .235, .085]) * (1 + .3 * ruido(q, 60, 7.0)[:, None])
    cor[aqui] = np.where(dentro[:, None], c, morna)
    cobre[aqui] = np.where(dentro, suave(-d, -.001, .003), perto_ * .62)
    return cor, cobre


cor, cobre = abrir_garganta(pedras["peito"])
for n, o in pedras.items():
    # perto das juntas a pedra é tostada
    quente = np.exp(-(beira(o) / .0075) ** 2) * (.62 + .5 * ruido(coords(o), 40, 2.0))
    c, k = np.tile(np.array([.23, .085, .04]), (len(quente), 1)), np.clip(quente, 0, .8)
    if n == "peito":
        manda = cobre > k
        c[manda], k[manda] = cor[manda], cobre[manda]
    pintar(o, c, k)
    vestir(o, True)
passo("garganta aberta")

# --- o cânion que ele carrega ------------------------------------------------------------------------------------
I = lambda z, zs, vs: float(np.interp(z, zs, vs))
vira = lambda z: float(eixo_garganta(np.arctan2(max(0, z - RODA[1]), .16) * .19))


def pe_do_paredao(x):
    """Onde a rocha acaba em cima das pedras das costas: lascas de alturas diferentes, mais altas nas pontas."""
    return .735 + .30 * max(0, abs(x) - .09) + .034 * math.sin(x * 47 + 1.3) + .018 * math.sin(x * 101)


def canion(z, i, r):
    sorte = np.random.default_rng(i * 17 + 3)
    degrau = .012 * sorte.uniform(-1, 1)
    fora = [I(z, (.70, .80, .90, .98, 1.06, 1.12, 1.17), v) for v in ((.205, .222, .205, .180, .158, .122, .060), (.225, .238, .218, .184, .160, .116, .052))]
    vao = I(z, (.70, .80, .88, .96, 1.02, 1.055, 1.080), (.030, .036, .060, .086, .072, .040, .0))
    desvio = vira(z) if z < .9 else .010 * math.sin(z * 23)
    fundo = I(z, (.70, .90, 1.05, 1.17), (.056, .064, .052, .036)) * (1 + .10 * sorte.uniform(-1, 1))
    y = I(z, (.70, .85, 1.17), (.140, .118, .106))
    pecas = []
    trechos = [(-fora[1] + degrau, fora[0] + degrau)] if vao < .030 else [(-fora[1] + degrau, desvio - vao), (desvio + vao, fora[0] + degrau)]
    for xa, xb in trechos:
        lance = np.random.default_rng(i // 3 * 31 + (xa > 0) * 7)   # a mesma trinca em pé atravessa três camadas
        n = max(1, round((xb - xa) / (.12 if z > .84 else .075) + lance.uniform(-.4, .4)))
        cortes = np.linspace(xa, xb, n + 1); cortes[1:-1] += lance.uniform(-.022, .022, n - 1) + r.uniform(-.004, .004, n - 1)
        for a_, b_ in zip(cortes, cortes[1:]):
            if z < pe_do_paredao((a_ + b_) / 2):
                continue
            m = fundo * r.uniform(.90, 1.08)
            pecas.append(parede(a_ - .004, b_ + .004, y + r.uniform(-.008, .008), lambda x: m * (1 - .30 * min(1, abs(x) / .24) ** 2), r))
    return pecas


def agulha(x, y, z0, z1, rr, tomba=(0.0, 0.0), sorte=0):
    """Chaminé de fada: monte de lascas no pé, coluna comida pelo vento e a pedra dura equilibrada em cima."""
    def f(z, i, r):
        u = (z - z0) / (z1 - z0)
        d = np.random.default_rng(i * 17 + 3 + sorte)
        k = I(u, (0, .16, .34, .52, .68, .76, .90, 1.0), (1.75, 1.30, 1.02, .86, .60, 1.12, 1.06, .62)) * (1 + d.uniform(-.17, .17))
        dx, dy = d.uniform(-.16, .16, 2) * rr
        return [redondo(x + tomba[0] * u + dx, y + tomba[1] * u + dy, rr * k * d.uniform(.92, 1.12), rr * k * d.uniform(.78, .98), d.uniform(0, 6), r, solta=.26)]
    return f


def pedaco(z0, z1, lado, nome, semente):
    """Um dos três pedaços do arco: os pilares dos dois lados da garganta e a verga que assenta neles. As camadas casam."""
    def so_este(z, i, r):
        return [c for c in canion(z, i, r) if not lado or np.mean([x for x, _ in c]) * lado > 0]
    o = pilha(so_este, z0, z1, semente, nome)
    p = coords(o)   # a luz da garganta sobe pelas paredes de dentro
    d = np.abs(p[:, 0] - np.array([vira(z) for z in np.linspace(.6, 1.2, 601)])[np.clip(((p[:, 2] - .6) * 1000).astype(int), 0, 600)])
    k = np.clip((1 - suave(p[:, 2], .78, 1.0)) * np.exp(-(np.clip(d - .026, 0, 1) / .034) ** 2) * (1 + .3 * ruido(p, 34, 3.0)), 0, 1)[:, None]
    at = o.data.color_attributes["por_cima"]; c = np.empty(len(p) * 4, np.float32); at.data.foreach_get("color", c); c = c.reshape(-1, 4)
    c[:, :3] = c[:, :3] * (1 + k * (np.array([3.0, 1.15, .46]) - 1)) + linear(np.array([.46, .17, .05])) * k ** 2 * .6   # iluminada, não pintada: as listras continuam
    at.data.foreach_set("color", c.ravel())
    return o


extras = [(pedaco(.70, VERGA, 1, "arco_d", 3), "arco_d", 3000), (pedaco(.70, VERGA, -1, "arco_e", 4), "arco_e", 3000), (pedaco(VERGA, 1.17, 0, "arco_c", 5), "arco_c", 2200)]
for i, (n, m) in enumerate(AGULHAS_ECO.items()):
    extras.append((pilha(agulha(*m), m[2], m[3], 11 + i, n), n, (640, 420, 320, 560, 360)[i]))
passo("cânion")


def zimbro(onde, alto, giro, tomba):
    o = ler(os.path.join(MOD, "nat_zimbro_canion.glb"), "zimbro")
    p = coords(o); bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < .05], context="FACES")   # sem a pedra em que ele veio
    bm.to_mesh(o.data); bm.free()
    im = cor_de(o)
    o.data.transform(Matrix.Translation(onde) @ Matrix.Rotation(tomba[0], 4, "X") @ Matrix.Rotation(tomba[1], 4, "Y") @ Matrix.Rotation(giro, 4, "Z") @ Matrix.Scale(alto, 4) @ Matrix.Translation((0, 0, -.10)))
    luz_propria(o, im, cor=(.92, .86, .66), satura=.85)
    return o


extras.append((zimbro(Vector((-.205, .085, .905)), .165, .6, (.05, -.22)), "arco_e", 1500))
extras.append((zimbro(Vector((.155, .155, .985)), .100, 2.4, (-.25, .18)), "arco_d", 900))


# --- o miolo das juntas ------------------------------------------------------------------------------------------
def bola(onde, raio, semente, quente, peca, tris, achata=(1, 1, 1)):
    o = carvao(Vector((0, 0, 0)), raio, semente, quente)
    o.data.transform(Matrix.Translation(onde) @ Matrix.Diagonal((*achata, 1)))
    extras.append((o, peca, tris))


bola(junta("cintura"), .088, 1, .8, "bacia", 420, (1.22, 1.08, .75))
bola(junta("costelas"), .108, 2, .8, "ventre", 420, (1.30, 1.10, .62))
bola(junta("pescoco") + Vector((0, .01, -.01)), .046, 3, .7, "peito", 240)
bola(junta("queixo") + Vector((0, -.034, .0)), .036, 4, 1.0, "cabeca", 240, (1.0, 1.15, .72))
for i, (l, sg) in enumerate(LADOS):
    s = 10 + i * 7
    bola(junta("ombro", l) + Vector((sg * .012, 0, -.075)), .064, s, .8, "braco_" + l, 300, (1, 1.05, 1.1))
    bola(junta("cotovelo", l), .058, s + 1, 1.0, "antebraco_" + l, 340)
    bola(junta("pulso", l), .060, s + 2, .9, "mao_" + l, 300)
    bola(junta("quadril", l), .070, s + 3, .8, "coxa_" + l, 300)
    bola(junta("joelho", l), .058, s + 4, 1.0, "canela_" + l, 340)
    bola(junta("tornozelo", l), .058, s + 5, .9, "pe_" + l, 300)



def descolar(lista, folga=.0005):
    """Ponto de duas pedras no mesmo lugar (a linha da boca, o pé da verga) prenderia uma na outra: quem exporta junta os pesos dos
    pontos coincidentes. A segunda recua um fio para dentro dela mesma."""
    ja = {}
    for o, n in lista:
        p = coords(o); k = np.round(p / 1e-4).astype(np.int64)
        meio = (p.min(0) + p.max(0)) / 2
        for i, c in enumerate(map(tuple, k)):
            if ja.setdefault(c, n) != n:
                p[i] += (meio - p[i]) / np.linalg.norm(meio - p[i]) * folga
        o.data.vertices.foreach_set("co", p.astype(np.float32).ravel())


descolar([(pedras[n], n) for n in PECAS_ECO[:19]] + [(o, n) for o, n, _ in extras])
TRIS = {"peito": 9000, "ventre": 2200, "bacia": 2300, "cabeca": 2500, "queixo": 700, "ombreira": 3300, "braco": 1500, "antebraco": 3000, "mao": 2600, "coxa": 1500, "canela": 1800, "pe": 2100}
grupos = [([pedras[n]], [TRIS[n.split("_")[0]]]) for n in PECAS_ECO[:19]] + [([o], [t]) for o, _, t in extras]
marca = [*range(19)] + [PECAS_ECO.index(n) for _, n, _ in extras]
bpy.data.objects.remove(inteiro, do_unlink=True)
print("TOTAL pedido:", sum(t for _, ts in grupos for t in ts))
for (os_, ts), i in zip(grupos, marca):
    os_[0]["peca"], os_[0]["tris"] = i, ts[0]
if a.espiar:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.espiar)); passo("salvo"); sys.exit()
assar_corpo(grupos, a.saida, "col_eco", a.cor, a.relevo, a.fresta, lambda c: np.clip((c[:, :, 0] - c[:, :, 2] * 2.4 - .35) * 5, 0, 1), marca=marca)
