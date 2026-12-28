# Corpo do Arauto de Ferrugem (chefe) a partir do modelo em alta do Badalinho: a armadura é separada em peças inteiras, uma por
# osso. As costas do sino do peito são rasgadas por uma fornalha acesa (ponto fraco), que alimenta um tambor com um leque de
# trombetas; a capa queimou no meio e cai em duas abas. Na mão direita, a maça-sino: cabo oco com bocal, sino rachado e badalo.
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0. Depois: tools/blender/antigos.py (esqueleto e animações).
# Uso: python3 tools/blender/chefes/corpo_arauto.py modelo.obj textura.jpg saida.glb [--cor 4096] [--relevo 2048] [--espiar x.blend]
import argparse, math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from lajes import *  # noqa: E402,F403
from raizes import curva, grade, juntar  # noqa: E402
from bronze import *  # noqa: E402,F403
from juntas_arauto import *  # noqa: E402,F403

FERRAMENTAS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", help="só monta o corpo em alta e salva neste .blend, sem assar")
a = ap.parse_args()
LADOS = (("d", 1), ("e", -1))


def junta(nome, l="d"):
    x, y, z = JUNTAS_ARAUTO[nome]
    return Vector((x if l == "d" else -x, y, z))


# --- as peças: sementes do mascote, corte levado para o vinco mais perto; o pano se conhece pela cor --------------
def sementes():
    dd = lambda pts: [(sg * x, y, z) for x, y, z in pts for sg in (1, -1)]
    r = {
        "sino": dd([(.10, -.09, .60), (.05, -.12, .66), (.14, -.05, .50), (.12, .0, .56), (.08, .12, .52), (.12, .07, .56), (.05, -.13, .52), (.05, -.09, .73), (.02, -.12, .60)]) + [(0, .13, .49), (0, -.15, .485), (0, .11, .56)],
        "gola": dd([(.045, -.055, .77), (.065, 0, .81), (.05, .05, .85)]) + [(0, -.07, .762), (0, .07, .84)],
        "cabeca": dd([(.03, -.03, .88), (.02, -.05, .82), (.03, .03, .89), (.085, 0, .89), (.05, 0, .97), (.045, 0, .87)]) + [(0, -.045, .90), (0, 0, .985), (0, .04, .90), (0, 0, .925)],
        "capa": dd([(.12, 0, .81), (.20, 0, .74), (.23, -.01, .70), (.12, .11, .77), (.10, .13, .66), (.06, .14, .62), (.12, -.06, .66), (.13, -.06, .62), (.17, .06, .70), (.08, -.03, .80)]) + [(0, .13, .79), (0, .14, .70), (0, .13, .62)],
        "medalha": dd([(.105, -.085, .738), (.115, -.085, .73)]),
        "saia_f": dd([(.03, -.09, .42), (.05, -.09, .38), (.02, -.09, .28), (.06, -.085, .34)]) + [(0, -.095, .36)],
        "saia_t": dd([(.04, .09, .42), (.09, .08, .40), (.13, .06, .38), (.05, .11, .32), (.10, .09, .34), (.02, .10, .36)]),
    }
    P = {
        "braco": [(.20, -.01, .69), (.21, -.03, .66), (.19, .03, .66), (.18, -.02, .645), (.22, .01, .67)],
        "roda": [(.205, -.02, .585), (.22, .03, .59), (.20, .035, .60), (.215, .03, .57)],
        "antebraco": [(.26, -.05, .53), (.285, -.02, .50), (.25, -.05, .47), (.24, .02, .53), (.26, .02, .50), (.265, -.03, .60), (.30, -.03, .455)],
        "mao": [(.29, -.05, .41), (.30, -.06, .40), (.28, -.02, .42)],
        "polegar": [(.225, -.06, .40), (.225, -.07, .37)],
        "dedos": [(.27, -.08, .35), (.29, -.08, .35), (.30, -.06, .36), (.26, -.05, .34)],
        "bacia": [(.05, -.04, .465), (.07, -.05, .455)],
        "sininho": [(.15, -.07, .40), (.17, -.07, .37), (.15, -.07, .345), (.14, -.05, .41), (.156, -.060, .468)],
        "coxa": [(.10, -.02, .38), (.12, -.02, .36), (.10, .03, .36), (.13, .0, .34)],
        "joelho": [(.13, -.06, .29), (.13, -.05, .25), (.075, .02, .27), (.17, .02, .27)],
        "canela": [(.14, -.02, .17), (.13, .06, .21), (.12, .05, .23), (.15, -.02, .13), (.13, .04, .15)],
        "pe": [(.20, -.09, .04), (.16, -.08, .04), (.22, -.05, .02), (.18, -.10, .015), (.10, .05, .075), (.13, .08, .08), (.15, -.03, .085), (.12, .09, .03), (.11, .06, .02)],
    }
    for l, sg in LADOS:
        for n, pts in P.items():
            r[n + "_" + l] = [(sg * x, y, z) for x, y, z in pts]
    return r


def cor_das_faces(o, caminho):
    im = np.asarray(Image.open(caminho).convert("RGB")).astype(np.float32)[::-1] / 255; h, w = im.shape[:2]
    uv = np.empty(len(o.data.loops) * 2); o.data.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2) % 1
    q = np.empty(len(o.data.polygons), int); o.data.polygons.foreach_get("loop_total", q); f = np.repeat(np.arange(len(q)), q)
    c = im[np.minimum((uv[:, 1] * h).astype(int), h - 1), np.minimum((uv[:, 0] * w).astype(int), w - 1)]
    return np.stack([np.bincount(f, c[:, k], len(q)) / q for k in range(3)], 1)


def separar(o):
    kit = {"__file__": os.path.join(FERRAMENTAS, "antigos.py"), "__name__": "kit", "MASCOTES": {}}
    for arq in ("rig_lib.py", "pesos_regioes.py"):
        exec(open(os.path.join(FERRAMENTAS, arq), encoding="utf-8").read(), kit)
    dono, _ = no_vinco(o, np.array(kit["separar_regioes"](o, sementes())), lajes(o))
    dono = sem_migalhas(o, dono)
    # vinho é pano, o resto é ferro (o laranja da fenda do peito também é vermelho, mas quase não tem azul)
    c, m = cor_das_faces(o, a.textura), centros(o)
    v = np.where(c[:, 2] > .24 * c[:, 0], (c[:, 0] - c[:, 1]) / np.maximum(.05, c[:, 0]), 0)
    bm = bmesh.new(); bm.from_mesh(o.data)
    e = np.array([(x.link_faces[0].index, x.link_faces[1].index) for x in bm.edges if len(x.link_faces) == 2]); bm.free()
    for _ in range(6):
        v = (v + np.bincount(e[:, 0], v[e[:, 1]], len(v)) + np.bincount(e[:, 1], v[e[:, 0]], len(v))) / (1 + np.bincount(e.ravel(), minlength=len(v)))
    pano, alto = v > .36, m[:, 2] > .55
    lado = np.where(m[:, 0] > 0, "d", "e")
    dono[pano & alto & np.isin(dono, ["sino", "gola", "medalha", "braco_d", "braco_e"])] = "capa"
    dono[pano & ~alto & (dono == "sino") & (m[:, 1] > 0)] = "saia_t"; dono[pano & ~alto & (dono == "sino")] = "saia_f"
    dono[(np.abs(np.abs(m[:, 0]) - .1065) ** 2 + (m[:, 2] - .7425) ** 2 < .0275 ** 2) & (m[:, 1] < -.055) & (dono != "sino")] = "medalha"
    k = ~pano & (dono == "capa")     # o ferro que a capa escondia: de fora é ombro, de dentro não serve
    dono[k] = np.where(np.abs(m[k, 0]) > .13, np.char.add("braco_", lado[k]), "sobra")
    dono[np.char.startswith(dono.astype(str), "sininho") & (np.hypot(np.abs(m[:, 0]) - .152, m[:, 1] + .062) > .052)] = "sino"
    return sem_migalhas(o, dono, .02)


inteiro = ler(a.obj, "inteiro")
co = coords(inteiro) @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()
por_coords(inteiro, co)
dono = separar(inteiro)
passo("%d peças" % len(set(dono)))


# --- a pintura: fogo na fenda do peito, atrás do visor e nas frestas da grade -------------------------------------
def pintura():
    im = Image.open(a.textura).convert("RGB").resize((a.cor, a.cor), Image.BICUBIC)
    c = np.asarray(im)[::-1].astype(np.float32) / 255
    p = onde_fica(inteiro, 2048)
    p = np.stack([np.asarray(Image.fromarray(p[:, :, k]).resize((a.cor, a.cor), Image.BILINEAR)) for k in range(3)], 2)
    c = c.reshape(-1, 3).copy(); p = p.reshape(-1, 3)
    acesa = suave(c[:, 0] - c[:, 2], .36, .52) * suave(c[:, 0], .48, .66)
    i = np.flatnonzero(acesa > .01)
    c[i] = c[i] * (1 - acesa[i, None]) + fogo(.32 + .75 * suave(c[i, 1], .18, .55)) * acesa[i, None]
    x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    # o que é escuro atrás do visor: dois olhos na fenda, e a luz que vaza pela fresta do meio e pelas da grade
    i = np.flatnonzero((x < .036) & (y < -.016) & (y > -1) & (z > .790) & (z < .853))
    escuro = 1 - suave(c[i].max(1), .20, .34)
    x, z = x[i], z[i]
    na_fenda = suave(z, .8370, .8395)
    olho = np.exp(-((x - .0165) / .0095) ** 2 - ((z - .8445) / .0050) ** 2)
    meio = (1 - suave(x, .0055, .0075)) * suave(z, .792, .838)
    grade_ = suave(x, .0075, .009) * (1 - suave(x, .030, .032)) * (1 - na_fenda)
    t = np.maximum.reduce([na_fenda * (.34 + .80 * olho), (1 - na_fenda) * meio * .62, grade_ * .40])
    k = (escuro * suave(t, .10, .25))[:, None]
    c[i] = c[i] * (1 - k) + fogo(t) * k
    arq = os.path.join(tempfile.mkdtemp(), "pintada.png")
    Image.fromarray((np.clip(c.reshape(a.cor, a.cor, 3)[::-1], 0, 1) * 255 + .5).astype(np.uint8)).save(arq)
    return bpy.data.images.load(arq)


img = pintura()
passo("pintura")


# --- cortar e vestir ----------------------------------------------------------------------------------------------
def escuro():
    """O que se vê onde a armadura abre: ferro preto de fuligem."""
    m = bpy.data.materials.get("escuro")
    if m:
        return m
    m = bpy.data.materials.new("escuro"); m.use_nodes = True
    ns, ls = m.node_tree.nodes, m.node_tree.links
    ru = ns.new("ShaderNodeTexNoise"); ru.inputs["Scale"].default_value = 40
    onde = ns.new("ShaderNodeTexCoord"); ls.new(onde.outputs["Object"], ru.inputs["Vector"])
    ra = ns.new("ShaderNodeValToRGB"); ls.new(ru.outputs[0], ra.inputs[0])
    ra.color_ramp.elements[0].position, ra.color_ramp.elements[0].color = .35, (*linear((.070, .052, .042)), 1)
    ra.color_ramp.elements[1].position, ra.color_ramp.elements[1].color = .70, (*linear((.170, .115, .080)), 1)
    em = ns.new("ShaderNodeEmission"); em.name = "luz"; ls.new(ra.outputs[0], em.inputs[0])
    ls.new(em.outputs[0], ns["Material Output"].inputs[0]); m.cycles.emission_sampling = "NONE"
    return m


def tirar(*nomes, tampa=True, fina=True, aparo=None):
    """Uma peça do mascote. tampa: fecha os cortes; fina: dobra a malha, para a ferrugem ter ponto onde se agarrar; aparo: mexe na malha antes."""
    o = inteiro.copy(); o.data = inteiro.data.copy(); o.name = nomes[0]; cena.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.flatnonzero(~np.isin(dono, nomes))], context="FACES")
    if aparo:
        aparo(bm)
    if tampa:
        dentro = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
        for v in {v for e in bm.edges if e.is_boundary for v in e.verts}:   # peças vizinhas não dividem ponto: cada uma segue o osso dela
            v.co += (dentro - v.co).normalized() * .0008
        fechar(bm)
    if fina:
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.to_mesh(o.data); bm.free()
    return o


def vestir(o, cor=None, cobre=None, ferrugem=.42, semente=1.0):
    """A pintura do mascote com a ferrugem por cima; cor e cobre: o que esta peça tem a mais."""
    p = coords(o)
    g2, g3 = ruido(p, 52, semente + 3), ruido(p, 170, semente + 6)
    f = suave(.85 * ruido(p, 13, semente + 12) + .55 * ruido(p, 31, semente + 15) + .60 * ruido(p * [1, 1, .14], 60, semente + 9) + .32 * g2 + .16 * g3, .72 - ferrugem, 1.06 - ferrugem) * .80
    c = mistura(FERRUGEM_FUNDA, FERRUGEM, suave(g3 + .9 * g2, -.45, .45))
    if cor is not None:
        manda = cobre > f
        c[manda], f[manda] = cor[manda], cobre[manda]
    pintar(o, c, f)
    luz_propria(o, img, por_cima=True)
    o.data.materials.append(escuro())
    t = np.zeros(len(o.data.polygons), np.int32)
    if "tampa" in o.data.attributes:
        o.data.attributes["tampa"].data.foreach_get("value", t)
    o.data.polygons.foreach_set("material_index", t)


def virar(o):
    """Do avesso: o que se vê por dentro."""
    o.data.flip_normals()
    return o


extras = []          # (objeto, peça, triângulos)


def mais(o, peca, tris):
    extras.append((o, peca, tris))
    return o


# --- o sino do peito e a fornalha das costas ----------------------------------------------------------------------
PRETO = np.array([.120, .088, .066])
raio_sino = lambda z: np.interp(z, *RAIO_SINO)
_SORTE = np.random.default_rng(11)
_BICOS = np.where(np.arange(18) % 2, _SORTE.uniform(1.0, 1.20, 18), _SORTE.uniform(.60, .86, 18))      # um para dentro, um para fora
_ONDE = np.arange(18) + _SORTE.uniform(-.24, .24, 18)


def beira_do_rasgo(phi):
    """Raio do rasgo (1 = a elipse da FORNALHA) em cada direção: chapa que arrebentou, em bicos."""
    u = np.asarray(phi) / TAU % 1 * 18
    return np.interp(u, np.concatenate([_ONDE - 18, _ONDE, _ONDE + 18]), np.tile(_BICOS, 3))


def costas(x, z, fora=0.0):
    """Ponto na parede de trás do sino, `fora` para fora dela."""
    r = raio_sino(z) + fora
    return np.stack([x, MEIO_SINO + np.sqrt(np.maximum(1e-6, r ** 2 - np.asarray(x) ** 2)), z], -1)


def sino_do_peito():
    """A frente do mascote e, atrás, a mesma frente girada, sem o que cabe no rasgo."""
    frente = tirar("sino", tampa=False)
    bm = bmesh.new(); bm.from_mesh(frente.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, MEIO_SINO + .007, 0), plane_no=(0, 1, 0), clear_outer=True)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z < .468], context="FACES")
    bm.to_mesh(frente.data); bm.free()
    tras = frente.copy(); tras.data = frente.data.copy(); tras.name = "sino_tras"; cena.collection.objects.link(tras)
    tras.data.transform(Matrix.Translation((.002, 2 * MEIO_SINO, 0)) @ Matrix.Rotation(math.pi, 4, "Z"))
    x0, z0, mx, mz = FORNALHA
    bm = bmesh.new(); bm.from_mesh(tras.data)
    uv = bm.loops.layers.uv.active      # onde a argola e a fivela saíram, na frente, ficou um buraco miúdo
    for f in bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=90)["faces"]:
        vizinha = next(g for e in f.edges for g in e.link_faces if g is not f and g.loops[0][uv].uv.length > 0)
        for l in f.loops:
            l[uv].uv = vizinha.loops[0][uv].uv

    def quanto(p):
        u, v = (p[:, 0] - x0) / mx, (p[:, 2] - z0) / mz
        return np.hypot(u, v)
    for _ in range(2):
        q = quanto(np.array([v.co for v in bm.verts])); bm.verts.index_update()
        es = [e for e in bm.edges if .90 < q[e.verts[0].index] < 1.40 and e.calc_length() > .0016]
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.faces.ensure_lookup_table()
    q = quanto(np.array([f.calc_center_median() for f in bm.faces]))
    bmesh.ops.delete(bm, geom=[f for f, k in zip(bm.faces[:], q) if k < 1.12], context="FACES")
    bm.to_mesh(tras.data); bm.free()
    p = coords(tras); perto = np.clip(1 - (quanto(p) - 1.1) / .60, 0, 1) * (1 + .35 * ruido(p, 40, 4.0))
    vestir(tras, np.tile(np.array([.150, .068, .038]), (len(p), 1)), np.clip(perto, 0, 1) ** 1.4 * .92, semente=2.0)     # chapa tostada em volta do fogo
    vestir(frente, semente=1.0)
    return frente, tras


def fornalha():
    """A chapa revirada para fora em volta do rasgo, a cova em brasa, os carvões e a grade arrebentada."""
    x0, z0, mx, mz = FORNALHA
    NC = 56
    phi = np.linspace(0, TAU, 400, endpoint=False)
    b = beira_do_rasgo(phi)
    lingua = np.clip((1.12 - b) / .5, 0, 1)        # os bicos que entram no rasgo se reviram para fora
    # (raio de base, quanto do bico, quanto para fora, quanto do revirado) do corte da chapa: da parede para a ponta e de volta por dentro
    corte = [(1.40, 0, -.0040, 0), (1.35, 0, .0004, 0), (1.29, 0, .0010, 0), (1.22, 0, .0012, 0), (1.15, .25, .0025, .10), (1.06, .60, .0035, .36), (1.0, .85, .0042, .70), (1.0, 1.0, .0040, 1.0), (1.0, 1.0, .0015, 1.02), (1.0, .85, -.0002, .66),
             (1.04, .60, -.0015, .28), (1.10, .25, -.005, .04), (1.14, 0, -.014, 0), (1.18, 0, -.032, 0)]
    base, puxa, d_, h_ = (np.interp(np.linspace(0, 1, NC), np.linspace(0, 1, len(corte)), [c[k] for c in corte]) for k in range(4))
    K, PHI = np.meshgrid(np.linspace(0, 1, NC), phi, indexing="ij")
    raio = base[:, None] + (b[None] - 1) * puxa[:, None]; sai = d_[:, None] + h_[:, None] * lingua[None] ** 1.2 * .034
    x, z = x0 + mx * raio * np.cos(PHI), z0 + mz * raio * np.sin(PHI)
    # a chapa é um remendo preso com rebites, de aro grosso
    aro = np.exp(-((raio - 1.325) / .040) ** 4) * (K < .4)
    pino = np.exp(-((((PHI * 20 / TAU) % 1 - .5) * TAU / 20 * 1.235 * mx * 1.4) ** 2 + ((raio - 1.235) * mx * 1.4) ** 2) / .0036 ** 2) * (K < .4)
    P = costas(x, z, sai + .0034 * aro + .0040 * pino); q = P.reshape(-1, 3)
    P = P + (.0012 * ruido(q, 70, 2.0)).reshape(K.shape)[..., None]
    gasto = np.maximum.reduce([np.clip(1 - np.abs(K - .47) / .10, 0, 1), aro, pino])
    cor = metal(q, gasto.ravel(), np.zeros(K.size), 6.0, .55).reshape(*K.shape, 3)
    queima = suave(K, .16, .50) * (1 - np.clip(1 - np.abs(K - .47) / .07, 0, 1) * .5) * (1 - .7 * pino)
    cor = mistura(cor, np.array([.135, .062, .038]), queima * .75)
    cor = mistura(cor, fogo(.16 + .62 * suave(K, .56, 1.0) + .12 * ruido(q, 60, 8.0).reshape(K.shape)), suave(K, .56, .80))
    mais(grade("rasgo", P, cor, (False, False)), "sino", 1900)
    # a cova: um oco em brasa, visto por dentro
    u, th = np.linspace(.02, math.pi - .02, 70), np.linspace(0, TAU, 120, endpoint=False)
    T, U = np.meshgrid(th, u)
    q = np.stack([np.sin(U) * np.cos(T) * (mx + .030), .088 + np.sin(U) * np.sin(T) * .062, z0 + np.cos(U) * (mz + .030)], -1).reshape(-1, 3)
    q = q * (1 + .05 * ruido(q, 34, 5.0))[:, None]
    calor = .30 + .34 * ruido(q, 30, 6.0) + .30 * ruido(q, 75, 7.0) + .24 * suave(-q[:, 1], -.13, -.03)
    cova = virar(grade("cova", q.reshape(*T.shape, 3), fogo(calor).reshape(*T.shape, 3)))
    bm = bmesh.new(); bm.from_mesh(cova.data)
    lim = lambda c: c.y > MEIO_SINO + math.sqrt(max(0, float(raio_sino(c.z)) ** 2 - c.x ** 2)) - .022
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if lim(f.calc_center_median())], context="FACES"); bm.to_mesh(cova.data); bm.free()
    mais(cova, "sino", 500)
    for i, (x, y, z, r, quente) in enumerate(((-.022, .086, .552, .033, .95), (.024, .088, .548, .032, .8), (.002, .100, .540, .024, 1.0), (.0, .078, .590, .035, 1.0), (-.030, .082, .606, .026, .7), (.031, .080, .600, .026, .9), (.006, .076, .636, .027, .7))):
        mais(carvao(Vector((x, y, z)), r, 40 + i, quente), "sino", 170)
    # a grade: três barras, a do meio arrebentada para fora
    barra = lambda x, zs, fora: [tuple(costas(x + dx, z, f)) for z, f, dx in zip(zs, fora, (0, .001, -.001, .0))]
    zs = np.linspace(z0 - mz * 1.12, z0 + mz * 1.12, 4)
    for i, x in enumerate((-.0235, .0245)):
        mais(cabo(barra(x, zs, (-.004, .0045, .005, -.004)), .0042, 60 + i, aneis=(.5,), ferrugem=.75, lados=36, passo=.0016, chapa=PRETO, verde=PRETO), "sino", 120)
    mais(cabo(barra(.001, (zs[0], zs[0] + .022, zs[0] + .040, zs[0] + .050), (-.004, .003, .013, .027)), .0042, 63, ferrugem=.8, lados=36, passo=.0016, chapa=PRETO, verde=PRETO), "sino", 110)
    mais(cabo(barra(.001, (zs[3], zs[3] - .020, zs[3] - .034, zs[3] - .042), (-.004, .003, .011, .022)), .0042, 64, ferrugem=.8, lados=36, passo=.0016, chapa=PRETO, verde=PRETO), "sino", 110)


def forro():
    """Por dentro do sino do peito: parede escura onde a pintura do mascote não tem nada, aberta na fenda e na fornalha, e o fundo."""
    zs = np.linspace(.478, .755, 40); th = np.linspace(0, TAU, 160, endpoint=False)
    T, Z = np.meshgrid(th, zs); R = raio_sino(Z) - .010
    P = np.stack([np.sin(T) * R, MEIO_SINO - np.cos(T) * R, Z], -1)
    c = metal(P.reshape(-1, 3), np.zeros(P[..., 0].size), np.full(P[..., 0].size, .55), 9.0, .6).reshape(P.shape)
    o = grade("forro", P, c * .62, (False, True))
    bm = bmesh.new(); bm.from_mesh(o.data)
    x0, z0, mx, mz = FORNALHA

    def aberta(f):
        c = f.calc_center_median()
        if c.y < 0:
            return abs(c.x - .018) < .062
        return math.hypot((c.x - x0) / (mx + .010), (c.z - z0) / (mz + .010)) < 1
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if aberta(f)], context="FACES"); bm.to_mesh(o.data); bm.free()
    mais(o, "sino", 400)
    r = np.linspace(.0, 1, 24); T, K = np.meshgrid(th, r); R = K * .147
    P = np.stack([np.sin(T) * R, MEIO_SINO - np.cos(T) * R, .492 - .012 * K ** 2], -1)
    mais(grade("fundo", P, np.full(P.shape, .085) * [1.0, .72, .55], (False, False)), "sino", 120)


def cintas(metades):
    """As duas metades do sino vão presas por uma cinta rebitada de cada lado, que esconde a emenda."""
    p = np.concatenate([coords(o) for o in metades])
    zs = np.linspace(.4695, .735, 120); th = np.linspace(0, TAU, 60, endpoint=False)
    T, Z = np.meshgrid(th, zs)
    larga, alta = .0115, .0046
    u = np.sign(np.cos(T)) * np.abs(np.cos(T)) ** .4 * larga; v = np.sign(np.sin(T)) * np.abs(np.sin(T)) ** .45 * alta
    passo_ = .0215
    pino = np.exp(-((((Z - zs[0]) / passo_ % 1 - .5) * passo_) ** 2 + u ** 2) / .0036 ** 2) * (np.sin(T) > .3)
    for i, (_, sg) in enumerate(LADOS):
        k = (np.abs(p[:, 1] - MEIO_SINO - .001) < .016) & (p[:, 0] * sg > .05)
        r = np.array([(p[k & (np.abs(p[:, 2] - z) < .0035), 0] * sg).max(initial=0) for z in zs])
        r = np.where(r > 0, r, raio_sino(zs)); r = np.convolve(np.pad(r, 3, "edge"), np.ones(7) / 7, "valid")
        R = r[:, None] + v + .0030 * pino
        a_ = u / r[:, None]
        P = np.stack([sg * R * np.cos(a_), MEIO_SINO + .001 + R * np.sin(a_), Z], -1)
        c = metal(P.reshape(-1, 3), np.clip(pino + (np.abs(u) > larga * .93) * .8, 0, 1).ravel(), np.zeros(T.size), 12.0 + i, .58).reshape(P.shape)
        mais(grade("cinta", P, c), "sino", 300)


sino_f, sino_t = sino_do_peito()
cintas((sino_f, sino_t)); fornalha(); forro()
passo("sino e fornalha")


# --- a capa: aberta no meio das costas, de beira queimada ----------------------------------------------------------
def abrir_capa():
    o = tirar("capa", tampa=False)
    corte = lambda z: .054 + .036 * suave(.80 - z, .0, .17) + .010 * np.sin(z * 90) + .006 * np.sin(z * 233 + 1)

    def longe(p):      # negativo dentro do buraco
        x, z = p[:, 0], p[:, 2]
        d = np.abs(x - .004) - corte(z) + .007 * ruido(p, 60, 3.0)
        topo = z - (.806 + .006 * np.sin(x * 120))
        return np.where((p[:, 1] < .05), 1.0, np.maximum(d, topo))
    bm = bmesh.new(); bm.from_mesh(o.data)
    for _ in range(2):
        q = longe(np.array([v.co for v in bm.verts])); bm.verts.index_update()
        es = [e for e in bm.edges if min(abs(q[e.verts[0].index]), abs(q[e.verts[1].index])) < .012 and e.calc_length() > .0018]
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    velhas = {e for e in bm.edges if e.is_boundary}
    q = longe(np.array([f.calc_center_median() for f in bm.faces]))
    bmesh.ops.delete(bm, geom=[f for f, k in zip(bm.faces[:], q) if k < 0], context="FACES")
    bm.normal_update()
    novas = [e for e in bm.edges if e.is_boundary and e not in velhas]
    # a beira vira para dentro: pano grosso, não papel
    for desce, abre in ((.0035, -.0010), (.0045, .0060)):
        r = bmesh.ops.extrude_edge_only(bm, edges=novas)["geom"]
        vs = [g for g in r if isinstance(g, bmesh.types.BMVert)]; novas = [g for g in r if isinstance(g, bmesh.types.BMEdge)]
        for v in vs:
            lado = math.copysign(1, v.co.x) if v.co.z < .795 else 0
            v.co += Vector((lado * abre, -desce, abre if not lado else 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(o.data); bm.free()
    p = coords(o); d = longe(p) + .004 * ruido(p, 90, 5.0)
    queima = np.where(p[:, 1] < .05, 0, 1 - suave(d, .002, .042 + .018 * ruido(p, 24, 6.0)))
    preto = np.array([.070, .040, .034]); viva = np.exp(-((d - .001) / .0028) ** 2) * suave(ruido(p, 38, 8.0), .16, .34) * (p[:, 1] > .05)
    cor = mistura(np.tile(preto, (len(p), 1)), fogo(.34 + .3 * ruido(p, 80, 9.0)), np.clip(viva * 1.6, 0, 1))
    # as pontas da barra também são gastas e sujas
    barra = 1 - suave(p[:, 2] - .036 * ruido(p, 18, 10.0), .585, .67)
    cobre = np.maximum(queima * .93, barra * .42)
    cobre = np.maximum(cobre, np.clip(viva * 1.6, 0, 1))
    vestir(o, cor, cobre, ferrugem=.12, semente=3.0)
    return o


capa = abrir_capa()
passo("capa")

# --- o tambor, os canos que trazem o calor da fornalha e as trombetas ----------------------------------------------
tx, ty, tz, tr_, tl = TAMBOR
mais(por(tambor(tr_, tl, 2.0, ferrugem=.55), (tx, ty, tz)), "tambor", 1300)
for i, sg in enumerate((1, -1)):
    canos = [tuple(costas(sg * .066, .532, -.004)), tuple(costas(sg * .072, .562, .018)), (sg * .074, ty - .004, .650), (sg * .068, ty + .012, .715), (sg * .064, ty + .006, .752)]
    mais(cabo(canos, .0105, 70 + i, aneis=(.05, .20, .55, .80, .97), ferrugem=.62, lados=60), "tambor", 420)
for i, (_, _, l, boca, rasgo) in enumerate(TROMBAS_ARAUTO):
    pts = tromba(i)
    o = trombeta(pts, .0160 - .0008 * i, boca, 80 + i, ferrugem=.44 + .06 * (i % 3), quebrada=rasgo, brasa=.92, abre=.50, engrossa=.62, chapa=LATAO, verde=LATAO_VERDE)
    mais(o, "tromba_%d" % (i + 1), 520 if rasgo else 1500)
    d = (Vector(pts[1]) - Vector(pts[0])).normalized()
    mais(por(bola((0, 0, 0), .0235, 90 + i, .5, (1, 1, .62)), Vector(pts[0]) + d * .018, d), "tromba_%d" % (i + 1), 130)
passo("trombetas")


# --- sinetas penduradas nas pontas do tambor ------------------------------------------------------------------------
def sineta(onde, raio, semente, peca, elos=2):
    x, y, z = onde
    fio = raio * .15; elo = raio * .62
    de = z
    mais(corrente((x, y, de), (x, y, de - elos * elo * 1.55), elo, fio, semente, ferrugem=.6), peca, 60 * elos)
    topo = de - elos * elo * 1.55
    mais(por(argola(raio * .34, fio * 1.1, semente + 3, .5), (x, y, topo - raio * .20), (0, 1, 0)), peca, 60)
    mais(por(sino(raio, raio * 1.46, semente, cruzes=5, lascas=1, ferrugem=.48, lados=180, passo=.022), (x, y, topo - raio * .45 - raio * 1.46)), peca, 380)
    mais(bola((x, y, topo - raio * .45 - raio * 1.52), raio * .27, semente + 5, .5), peca, 50)


for l, sg in LADOS:
    sineta((tx + sg * (tl / 2 + .014), ty + .004, tz - .012), .030 if l == "d" else .026, 5.0 + sg, "sineta_" + l)


# --- a cabeça e o visor solto ---------------------------------------------------------------------------------------
def soltar_visor(cab):
    """A chapa de baixo do elmo sai inteira pela fenda dos olhos, contorna o disco da dobradiça e vira o queixo."""
    q = cab.copy(); q.data = cab.data.copy(); q.name = "queixo"; cena.collection.objects.link(q)
    cy, cz = JUNTAS_ARAUTO["queixo"][1:]
    planos = [((0, -.03, .8415), (0, 0, 1)), ((0, .002, .80), (0, 1, 0))]
    for o, quer in ((q, True), (cab, False)):
        bm = bmesh.new(); bm.from_mesh(o.data)
        for ponto, normal in planos:
            geo = [g for g in (*bm.verts, *bm.edges, *bm.faces) if all(v.co.z < .872 for v in ([g] if isinstance(g, bmesh.types.BMVert) else g.verts))]
            bmesh.ops.bisect_plane(bm, geom=geo, plane_co=ponto, plane_no=normal, dist=1e-6)

        def baixo(f):
            c = f.calc_center_median()
            disco = abs(c.x) > .034 and math.hypot(c.y - cy, c.z - cz) < .021
            return c.z < .8415 and c.y < .002 and not disco
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if baixo(f) != quer], context="FACES")
        # a chapa tem espessura: a beira volta para dentro
        novas = [e for e in bm.edges if e.is_boundary]
        for quanto in (.0045, .0060):
            r = bmesh.ops.extrude_edge_only(bm, edges=novas)["geom"]
            vs = [g for g in r if isinstance(g, bmesh.types.BMVert)]; novas = [g for g in r if isinstance(g, bmesh.types.BMEdge)]
            for v in vs:
                para = Vector((0, .006, min(v.co.z, .86) if quer else max(v.co.z, .80))) - v.co
                v.co += para.normalized() * quanto
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:]); bm.to_mesh(o.data); bm.free()
    return q


cab = tirar("cabeca", tampa=False)
visor = soltar_visor(cab)
pesc = junta("pescoco")
mais(carvao(Vector((0, .004, .842)), .0335, 33, 1.0), "cabeca", 200)
for o in (cab, visor, extras[-1][0]):
    crescer(o, CABECA_MAIOR, pesc)
vestir(cab, semente=4.0, ferrugem=.36); vestir(visor, semente=5.0, ferrugem=.36)
passo("cabeça")

# --- o resto da armadura --------------------------------------------------------------------------------------------
TOPO = {"braco": ("ombro", "cotovelo", .050), "coxa": ("quadril", "joelho", .014)}      # onde a peça é aparada, da junta de cima para a de baixo


def eixo(n, l):
    a = junta(TOPO[n][0], l)
    return a, (junta(TOPO[n][1], l) - a).normalized()


def em_volta(p, a, u):
    """(quanto desce no eixo, lado em rad, distância dele) de cada ponto, e os dois rumos do lado."""
    e1 = np.array(u.cross(Vector((0, 1, 0))).normalized()); e2 = np.cross(u, e1); w = np.asarray(p) - np.array(a)
    x, y = w @ e1, w @ e2
    return w @ np.array(u), np.arctan2(y, x) % TAU, np.hypot(x, y), e1, e2


CINTO_COXA, FUNDO_COXA, LADOS_COXA = .066, .150, 90      # onde a coxa ainda é inteira em volta, até onde vai o forro
FEITIO = {}


def feitio_da_coxa(p, l):
    """O raio da coxa em volta do eixo, a cada 3 mm; onde o mascote não tem chapa (por dentro, junto do sino), o da volta inteira mais perto."""
    a, u = eixo("coxa", l); t, lado, r, _, _ = em_volta(p, a, u)
    ts = np.arange(TOPO["coxa"][2] - .002, FUNDO_COXA, .003); j = (lado / TAU * LADOS_COXA).astype(int) % LADOS_COXA; js = np.arange(LADOS_COXA)

    def volta(t0, t1):
        m = np.full(LADOS_COXA, 9.0); k = (t >= t0) & (t < t1); np.minimum.at(m, j[k], r[k])
        ha = m < 9
        return m, ha, np.interp(js, js[ha], m[ha], period=LADOS_COXA)
    cinto = volta(CINTO_COXA - .006, CINTO_COXA + .006)[2] * 1.02
    mapa = []
    for t0 in ts:
        m, ha, cheio = volta(t0 - .003, t0 + .003) if t0 >= CINTO_COXA else (*volta(t0 - .003, t0 + .003)[:2], cinto)
        mapa.append(np.where(ha, np.minimum(m, cheio), cheio))
    FEITIO[l] = ts, np.array(mapa), cinto
    return cinto


def aparar(n, l):
    """O alto do braço e o da coxa viviam debaixo da capa e do sino e saíram rasgados do mascote: aqui acabam num corte limpo, na bola da junta."""
    (a, u), topo = eixo(n, l), TOPO[n][2]

    def aparo(bm):
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=a + u * topo, plane_no=u, clear_inner=True)
        restam = set(bm.verts)
        while restam:      # lascas soltas que sobram rente ao corte
            ilha = [restam.pop()]
            for v in ilha:
                for e in v.link_edges:
                    w = e.other_vert(v)
                    if w in restam:
                        restam.discard(w); ilha.append(w)
            if max((v.co - a) @ u for v in ilha) < topo + .020:
                bmesh.ops.delete(bm, geom=ilha, context="VERTS")
        if n == "coxa":      # as abas que acompanhavam o sino voltam para junto da perna
            p = np.array([v.co for v in bm.verts]); cinto = feitio_da_coxa(p, l)
            t, lado, r, _, _ = em_volta(p, a, u)
            teto = np.interp(lado / TAU * LADOS_COXA - .5, np.arange(LADOS_COXA), cinto, period=LADOS_COXA) + .003
            for v, t_, r_, x in zip(bm.verts, t, r, teto):
                if t_ < CINTO_COXA + .012 and r_ > x:
                    no_eixo = a + u * float(t_)
                    k = float(suave(t_, CINTO_COXA + .012, CINTO_COXA - .006))
                    v.co += (no_eixo - v.co).normalized() * float((r_ - x) * .85) * k
    return aparo


def forro_da_coxa(l, semente):
    """A chapa por baixo da coxa: fecha o lado de dentro, que no mascote não existia, e acaba em cima num aro de bronze."""
    a, u = eixo("coxa", l); ts, mapa, cinto = FEITIO[l]
    dentro = borrar(mapa, 2) - .0035
    topo = TOPO["coxa"][2]
    aro = borrar(np.tile(cinto, (3, 1)), 4)[1] + .0065
    linhas = [(topo - .006, np.full(LADOS_COXA, .030), 0), (topo - .0045, aro - .003, .6), (topo - .003, aro, 1), (topo + .003, aro + .0012, 1), (topo + .009, aro, 1), (topo + .0105, aro - .003, .6)]
    linhas += [(t, r, 0) for t, r in zip(ts, dentro) if t > topo + .011]
    T = np.array([v[0] for v in linhas]); R = np.array([v[1] for v in linhas]); friso = np.repeat(np.array([v[2] for v in linhas])[:, None], LADOS_COXA, 1)
    # três pontos a mais entre cada par: a ferrugem precisa de onde se agarrar
    f = np.linspace(0, len(T) - 1, (len(T) - 1) * 3 + 1); i = np.minimum(f.astype(int), len(T) - 2); k = f - i
    T = T[i] + (T[i + 1] - T[i]) * k; R = R[i] + (R[i + 1] - R[i]) * k[:, None]; friso = friso[i] + (friso[i + 1] - friso[i]) * k[:, None]
    th = (np.arange(LADOS_COXA) + .5) / LADOS_COXA * TAU
    _, _, _, e1, e2 = em_volta(np.zeros((1, 3)), a, u)
    P = np.array(a) + T[:, None, None] * np.array(u) + R[..., None] * (np.cos(th)[None, :, None] * e1 + np.sin(th)[None, :, None] * e2)
    suja = np.clip(1 - np.abs(T - topo - .013) / .006, 0, 1)[:, None] * .8 * (friso < .1)
    cor = metal(P.reshape(-1, 3), friso.ravel(), suja.ravel(), semente, .5, CHAPA * .80, VERDETE * .78).reshape(P.shape)
    mais(grade("forro_coxa", P, cor), "coxa_" + l, 620)


def ombro(l, semente):
    """A bola do ombro e a saia dela: um sino curto de boca para o cotovelo, por onde o braço sai."""
    a, u = eixo("braco", l)
    mais(bola(a + Vector((.006 if l == "d" else -.006, .010, -.010)), .052, semente, .45), "braco_" + l, 420)
    o = sino(.063, .080, semente + 40, cruzes=9, lascas=2, ferrugem=.5, lados=200, relevo=1.2, nome="ombro")
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > .044], context="FACES")      # o resto fica dentro da bola
    bm.to_mesh(o.data); bm.free()
    mais(por(o, a + u * (TOPO["braco"][2] + .003), -u), "braco_" + l, 620)


pecas = {"cabeca": cab, "queixo": visor, "capa": capa}
for i, n in enumerate(["bacia", "saia_f", "saia_t"] + [p + "_" + l for p in ("braco", "roda", "antebraco", "mao", "polegar", "dedos", "coxa", "joelho", "canela", "pe", "sininho") for l in "de"]):
    pecas[n] = tirar(*([n, "bacia_d", "bacia_e"] if n == "bacia" else [n]), tampa=not n.startswith(("saia", "coxa")), aparo=aparar(n[:-2], n[-1]) if n[:-2] in TOPO else None)
gola = tirar("gola", tampa=False); medalha = tirar("medalha")


def dobrar(o, dedos, rumo, giros):
    """Fecha os dedos em volta do cabo. dedos: {nome: [nó, junta, junta, ponta]}; giros: quanto cada junta dobra em volta de `rumo`."""
    p = coords(o); q = p.copy()
    linhas = {n: [Vector(v) for v in pts] for n, pts in dedos.items()}
    longe, onde = {}, {}
    for n, pts in linhas.items():
        d = np.full(len(p), 9.0); s = np.zeros(len(p))
        for k, (b, c) in enumerate(zip(pts, pts[1:])):
            v = np.array(c - b); t = ((p - np.array(b)) @ v) / (v @ v)
            e = np.linalg.norm(p - np.array(b) - np.clip(t, 0 if k else -2, 1 if k < len(pts) - 2 else 2)[:, None] * v, axis=1)
            m = e < d; d[m], s[m] = e[m], k + np.clip(t[m], -1, 1)
        longe[n], onde[n] = d, s
    nomes = list(linhas); quem = np.argmin([longe[n] for n in nomes], 0)
    for i, n in enumerate(nomes):
        pts, k = linhas[n], quem == i
        r, s = p[k].copy(), onde[n][k]
        for j in reversed(range(len(pts) - 1)):
            peso = suave(s, j - .16, j + .16)
            ang = peso * giros[n][j]
            e = np.array(rumo) / np.linalg.norm(rumo); c = np.array(pts[j]); w = r - c
            r = c + w * np.cos(ang)[:, None] + np.cross(e, w) * np.sin(ang)[:, None] + np.outer(w @ e, e) * (1 - np.cos(ang))[:, None]
        q[k] = r
    por_coords(o, q)


MACA_MAO, MACA_RUMO, PALMA = eixo_maca()
graus = lambda d: {n: [math.radians(v) for v in vs] for n, vs in d.items()}
dobrar(pecas["dedos_e"], DEDOS_MACA, MACA_RUMO, graus(FECHA_MACA))
dobrar(pecas["polegar_e"], {"polegar": POLEGAR_MACA}, MACA_RUMO, graus({"polegar": FECHA_POLEGAR}))
for l, sg in LADOS:
    crescer(pecas["antebraco_" + l], MANOPLA_MAIOR, junta("cotovelo", l))
    for n in ("mao_", "polegar_", "dedos_"):
        crescer(pecas[n + l], MAO_MAIOR, junta("pulso", l))
for i, (n, o) in enumerate(list(pecas.items())[3:]):
    pano = n.startswith("saia")
    if pano:
        p = coords(o); suja = (1 - suave(p[:, 2] - .05 * ruido(p, 16, 20.0 + i), .27, .40)) * .5
        vestir(o, np.tile(np.array([.110, .055, .048]), (len(p), 1)), suja, ferrugem=.16, semente=6.0 + i)
    else:
        vestir(o, semente=6.0 + i)
vestir(gola, semente=40.0); vestir(medalha, semente=41.0, ferrugem=.25)

# o miolo das juntas: bolas de ferro que fecham o vão quando o membro dobra
for i, (l, sg) in enumerate(LADOS):
    s = 20 + 7 * i
    ombro(l, s)
    mais(bola(junta("cotovelo", l), .030, s + 1, .45), "roda_" + l, 200)
    mais(bola(junta("pulso", l) + Vector((sg * .002, -.004, -.004)), .026, s + 2, .45), "mao_" + l, 160)
    mais(bola(junta("quadril", l), .050, s + 3, .45), "coxa_" + l, 280)
    forro_da_coxa(l, s + 50)
    mais(bola(junta("joelho", l), .036, s + 4, .45), "joelho_" + l, 220)
    mais(bola(junta("tornozelo", l) + Vector((-sg * .006, -.022, .018)), .034, s + 5, .45), "pe_" + l, 180)
mais(bola((0, .002, .470), .090, 34, .6, (1, 1, .66)), "bacia", 160)      # a cintura: sem ela, o sino que se inclina abre um vão


# --- a maça-sino ----------------------------------------------------------------------------------------------------
def maca():
    """O cabo é oco e tem bocal: no pregão ele sopra por ali, e o som sai pelo sino da outra ponta."""
    m, u = Vector(MACA_MAO), Vector(MACA_RUMO)
    em = lambda t: m + u * t
    L = MACA_GARGALO - MACA_BOCAL
    fr = lambda t: (t - MACA_BOCAL) / L
    mais(cabo([em(MACA_BOCAL), em(-.03), em(.07), em(MACA_GARGALO)], .0148, 101, aneis=(.035, fr(-.062), fr(.062), fr(.078), fr(.128), .955, .985), punho=(fr(-.054), fr(.055)), ferrugem=.42, boca=.95), "maca", 900)
    mais(por(bola((0, 0, 0), .0235, 102, .4, (1, 1, .70)), em(MACA_GARGALO - .006), u), "maca", 180)
    alto = MACA_BOCA - MACA_GARGALO - .014
    b = sino(SINO_RAIO, alto, 3.0, cruzes=7, racha=(-1.2, .20, .060), lascas=3, ferrugem=.52)
    mais(por(b, em(MACA_BOCA), -u, gira=GIRO_SINAO), "sinao", 3000)
    mais(por(argola(.0150, .0052, 104, .45), em(MACA_GARGALO + .008), u.cross(Vector((0, 0, 1)))), "sinao", 130)
    mais(por(bola((0, 0, 0), .030, 105, .4, (1, 1, 1.12)), em(MACA_BOCA - .006), u), "badalo", 280)
    mais(cabo([em(MACA_BOCA - .125), em(MACA_BOCA - .07), em(MACA_BOCA - .02)], .0070, 106, ferrugem=.5, lados=40), "badalo", 60)
    mais(por(bola((0, 0, 0), .0125, 107, .4), em(MACA_BOCA + .026), u), "badalo", 60)


GIRO_SINAO = 0.0
maca()
passo("maça")

TRIS = {"sino_f": 5000, "sino_t": 2800, "gola": 1100, "medalha": 360, "cabeca": 2700, "queixo": 1000, "capa": 3400, "bacia": 400, "saia_f": 900, "saia_t": 1300, "braco": 800, "roda": 620, "antebraco": 1600,
        "mao": 600, "polegar": 330, "dedos": 800, "coxa": 600, "joelho": 800, "canela": 1000, "pe": 1900, "sininho": 560}
lista = [(sino_f, "sino", TRIS["sino_f"]), (sino_t, "sino", TRIS["sino_t"]), (gola, "sino", TRIS["gola"]), (medalha, "sino", TRIS["medalha"])]
lista += [(o, n, TRIS[n if n in TRIS else n.rsplit("_", 1)[0]]) for n, o in pecas.items()] + extras
descolar([(o, n) for o, n, _ in lista])
grupos = [([o], [round(t * .9)]) for o, _, t in lista]      # a malha leve sai com uns 8% a mais que o pedido
marca = [PECAS_ARAUTO.index(n) for _, n, _ in lista]
bpy.data.objects.remove(inteiro, do_unlink=True)
print("TOTAL pedido:", sum(t for _, _, t in lista), "em", len(lista), "grupos")
if a.espiar:
    for (o, n, _), i in zip(lista, marca):
        o["peca"], o.name = i, n + "." + o.name
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.espiar)); passo("salvo"); sys.exit()
assar_corpo(grupos, a.saida, "col_arauto", a.cor, a.relevo, a.fresta, lambda c: np.clip((c[:, :, 0] - c[:, :, 2] * 2.4 - .35) * 5, 0, 1), marca=marca)
