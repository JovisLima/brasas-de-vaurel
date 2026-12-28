# Corpo do Tecelão de Cinza (chefe) a partir do modelo em alta do Tecelãozinho: a aranha é desmontada (peças de mascotes/patas.py)
# e montada outra vez mais alta, com seis patas que sustentam e quatro garras à frente, a coroa de carretéis em brasa e um rasgo
# no casulo por onde se vê o fogo de dentro. Cada pata é uma malha só, sem corte: vai para a pose do chefe dobrando nas juntas dela.
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0. Depois: tools/blender/antigos.py (esqueleto e animações).
# Uso: python3 tools/blender/chefes/corpo_tecelao.py modelo.obj textura.jpg saida.glb [--cor 4096] [--relevo 2048]
import argparse, math, os, sys, tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from juntas_tecelao import *  # noqa: E402,F403

ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.55)
a = ap.parse_args()

# as peças do mascote: mesmas sementes, na malha em alta
kit = {"__file__": os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "antigos.py"), "__name__": "kit", "MASCOTES": {}}
for arq in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py", "pesos_regioes.py", "mascotes/patas.py"):
    exec(open(os.path.join(os.path.dirname(kit["__file__"]), arq), encoding="utf-8").read(), kit)
VEIO, TOCO = kit["TECELAOZINHO"], kit["TOCOS_TECELAO"]

inteiro = ler(a.obj, "inteiro")
co = coords(inteiro) @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1.0]]).T
co -= [(co[:, 0].min() + co[:, 0].max()) / 2, (co[:, 1].min() + co[:, 1].max()) / 2, co[:, 2].min()]
co /= (co.max(0) - co.min(0)).max()
por_coords(inteiro, co)
dono = np.array(kit["separar_regioes"](inteiro, kit["pecas_tecelaozinho"](inteiro)))
passo("%d peças" % len(set(dono)))

# --- cor: a luz lilás dos carretéis vira brasa -----------------------------------------------------------------
img = bpy.data.images.load(os.path.abspath(a.textura))
w, h = img.size
px = np.empty(w * h * 4, dtype=np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)
c = px[:, :, :3]
forte = np.clip(c.max(2) * 1.05, 0, 1)
fogo = np.stack([0.72 + 0.28 * forte, 0.10 + 0.62 * forte ** 2.2, 0.02 + 0.30 * forte ** 4], 2)
cinza = c.mean(2, keepdims=True)
pano = cinza + (c - cinza) * 0.55                                   # menos roxo no resto
pano = np.clip((pano - 0.30) * 1.18 + 0.29, 0, 1) * np.array([1.03, 1.0, 0.965])   # osso claro, frestas fundas
lilas = suave(c[:, :, 2] - c[:, :, 1], 0.13, 0.30)[:, :, None]


def pintada(por_cima, quanto):  # o Cycles lê do arquivo, não dos pontos mexidos aqui
    r = pano * (1 - quanto) + por_cima * quanto
    arq = os.path.join(tempfile.mkdtemp(), "pintada.png")
    Image.fromarray((np.clip(r[::-1], 0, 1) * 255 + 0.5).astype(np.uint8)).save(arq)
    return bpy.data.images.load(arq)


img = pintada(fogo, lilas)
# os quatro olhos da caveira: em volta de cada um, tudo o que não é osso (preto, lilás e branco) vira brasa no miolo e breu na órbita
OLHOS = ((-.0243, -.2750, .2368), (-.0265, -.2727, .2529), (.0198, -.2705, .2366), (.0240, -.2658, .2557))
longe = np.full((h, w), 1e9)
for ponto in OLHOS:
    face = inteiro.data.polygons[inteiro.closest_point_on_mesh(Vector(ponto))[3]]
    x, y = np.mean([inteiro.data.uv_layers.active.data[i].uv for i in face.loop_indices], 0) % 1.0 * (w, h)
    for _ in range(3):   # o meio do olho é o meio do brilho branco dele
        claro = (np.hypot(np.arange(w) - x, np.arange(h)[:, None] - y) < w * .004) & (c.min(2) > .8)
        if claro.any():
            y, x = np.argwhere(claro).mean(0)
    longe = np.minimum(longe, np.hypot(np.arange(w) - x, np.arange(h)[:, None] - y) / w)
olho = (1 - suave(longe, .0068, .0083)) * suave(c[:, :, 2] - c[:, :, 1], -.02, .01)
t = np.clip((c.max(2) - .13) / .62, 0, 1) * (1 - suave(longe, .0030, .0046))
brasa = np.stack([np.interp(t, (0, .25, .55, 1), tom) for tom in ((.05, .80, 1.0, 1.0), (.03, .10, .32, .64), (.03, .02, .03, .16))], 2)
img_olhos = pintada(brasa, olho[:, :, None])


def tirar(nomes, nome):
    """Uma peça nova só com as faces dessas regiões."""
    o = inteiro.copy(); o.data = inteiro.data.copy(); o.name = nome; cena.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    fora = np.flatnonzero(~np.isin(dono, nomes))
    bmesh.ops.delete(bm, geom=[bm.faces[i] for i in fora], context="FACES")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=2e-5)
    bm.to_mesh(o.data); bm.free()
    # sobras miúdas que a separação deixou longe da peça
    maior_ilha(o)
    tampar(o, pedra_lisa(o, img))
    return o


def maior_ilha(o, minimo=0.02):
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table()
    visto, some = set(), []
    for f in bm.faces:
        if f.index in visto:
            continue
        visto.add(f.index); ilha, fila = [f], [f]
        while fila:
            for e in fila.pop().edges:
                for v in e.link_faces:
                    if v.index not in visto:
                        visto.add(v.index); ilha.append(v); fila.append(v)
        if len(ilha) < minimo * len(bm.faces):
            some += ilha
    if some:
        bmesh.ops.delete(bm, geom=some, context="FACES")
    bm.to_mesh(o.data); bm.free()


def quadro(p, q, normal):
    e1 = (q - p).normalized()
    e3 = (normal - e1 * normal.dot(e1)).normalized()
    return np.array((e1, e3.cross(e1), e3)).T


FIRME, MACIO = .035, .020   # em volta da junta o osso só cresce por igual; e meia largura da faixa em que um trecho vira o outro


def dobrar(o, junta, alvo, grosso):
    """Leva a perna inteira da pose do mascote para a do chefe (quatro pontos cada: raiz, joelho, tornozelo, ponta). O enfeite
    das juntas não estica: o comprimento que falta sai do meio de cada haste."""
    p = coords(o)
    n1, n2 = ((j[1] - j[0]).cross(j[3] - j[1]).normalized() for j in (junta, alvo))
    novo = []
    for a1, b1, a2, b2 in zip(junta, junta[1:], alvo, alvo[1:]):
        q = (p - np.array(a1)) @ quadro(a1, b1, n1)
        x, l1, l2 = q[:, 0].copy(), (b1 - a1).length, (b2 - a2).length
        q *= grosso
        meio = grosso * FIRME + (x - FIRME) * (l2 - 2 * grosso * FIRME) / (l1 - 2 * FIRME)
        q[:, 0] = np.where(x < FIRME, grosso * x, np.where(x > l1 - FIRME, l2 - grosso * (l1 - x), meio))
        novo.append(np.array(a2) + q @ quadro(a2, b2, n2).T)
    passou = [suave((p - np.array(j)) @ np.array(meio_da_dobra(i, j, k)), -MACIO, MACIO)[:, None] for i, j, k in zip(junta, junta[1:], junta[2:])]
    por_coords(o, novo[0] * (1 - passou[0]) + passou[0] * (novo[1] * (1 - passou[1]) + novo[2] * passou[1]))


# --- as dez pernas: de onde vem cada uma ------------------------------------------------------------------------
FONTE = {"braco1_d": "pata1_d", "braco1_e": "pata1_e", "braco2_d": "pata2_d", "braco2_e": "pata2_e", "pata1_d": "pata2_d", "pata1_e": "pata3_e",
         "pata2_d": "pata3_e", "pata2_e": "pata2_e", "pata3_d": "pata2_d", "pata3_e": "pata3_e"}
aneis = kit["aneis_de_corte"](inteiro, dono)   # a junta de verdade é o meio do vinco entre um osso e outro
grupos = []
for nome, fonte in FONTE.items():
    sg = 1 if nome.endswith("_d") else -1
    toco, base = TOCO[fonte]
    o = tirar([toco] + [fonte + "_" + l for l in "abcd"], nome)
    ponta = min((v.co for v in o.data.vertices), key=lambda c: c.z).copy()
    junta = [Vector(base[0]), aneis[fonte + "_a", fonte + "_b"], aneis[fonte + "_b", fonte + "_c"], ponta]
    if fonte[-1] != nome[-1]:
        vira = Matrix.Diagonal((-1, 1, 1))
        o.data.transform(vira.to_4x4()); o.data.flip_normals()
        junta = [vira @ p for p in junta]
    dobrar(o, junta, [Vector((sg * x, y, z)) for x, y, z in MEMBROS_TEC[nome[:-2]]], 1.7 if nome.startswith("pata") else 1.45)
    luz_propria(o, img)
    grupos.append(([o], [2900]))
passo("pernas montadas")

sobe = Vector((0, 0, ERGUE))
cabeca = tirar(["cabeca", "quelicera_d", "quelicera_e"], "cabeca")
# as presas vinham com um remendo claro e um escuro: agora vão do osso à ponta queimada aos poucos
p = coords(cabeca)
presa = np.unique([i for f in np.flatnonzero(np.isin(dono, ["quelicera_d", "quelicera_e"])) for i in inteiro.data.polygons[f].vertices])
arv = kit["KDTree"](len(presa))
for i in presa:
    arv.insert(inteiro.data.vertices[i].co, int(i))
arv.balance()
e_presa = np.array([arv.find(q)[2] < 5e-5 for q in p])
desce = 1 - suave(p[:, 2] + .012 * ruido(p * [1, 1, .2], 300, 2.0), .148, .182)
risco = (1 + .22 * ruido(p * [1, 1, .15], 420, 5.0))[:, None]
pintar(cabeca, (np.array([.60, .575, .53]) * (1 - desce[:, None]) + np.array([.115, .095, .088]) * desce[:, None]) * risco, e_presa * .9 * (1 - suave(p[:, 2], .180, .198)))
pe = Vector(PESCOCO)
cabeca.data.transform(Matrix.Translation(pe + sobe + Vector((0, .022, -.008))) @ Matrix.Scale(CABECA_MAIOR, 4) @ Matrix.Translation(-pe))
luz_propria(cabeca, img_olhos, por_cima=True)
grupos.append(([cabeca], [6500]))
for i, (b0, b1) in FUSOS_TEC.items():
    o = tirar(["fuso_%d" % i], "fuso_%d" % i)
    b0 = Vector(b0)
    o.data.transform(Matrix.Translation(b0 + sobe - Vector((0, 0, .012))) @ Matrix.Scale(FUSO_MAIOR, 4) @ Matrix.Translation(-b0))
    luz_propria(o, img)
    grupos.append(([o], [1500]))
tronco = tirar(["tronco"], "tronco")
tronco.data.transform(Matrix.Translation(sobe))
passo("tronco: %d faces" % len(tronco.data.polygons))


# --- o rasgo no casulo ----------------------------------------------------------------------------------------
def abrir_rasgo(o):
    x0, z0 = RASGO
    larg, alt = RASGO_R
    bm = bmesh.new(); bm.from_mesh(o.data)
    perto_ = lambda p: abs(p.x - x0) < larg * 2.6 and abs(p.z - z0) < alt * 2.0 and p.y > 0.2
    for _ in range(5):
        es = [e for e in bm.edges if e.calc_length() > 0.0028 and perto_(e.verts[0].co) and perto_(e.verts[1].co)]
        if not es:
            break
        bmesh.ops.subdivide_edges(bm, edges=es, cuts=1)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.to_mesh(o.data); bm.free()
    p = coords(o)
    aqui = np.flatnonzero((np.abs(p[:, 0] - x0) < larg * 2.5) & (np.abs(p[:, 2] - z0) < alt * 1.9) & (p[:, 1] > 0.2))
    q = p[aqui]
    v = (q[:, 2] - z0) / alt
    boca = larg * np.clip(1 - np.abs(v) ** 1.6, 0, 1)      # amêndoa em pé
    fiapo = ruido(q * [0.35, 0, 1], 95, 4.0) * 0.012 + ruido(q * [0.5, 0, 1], 260, 7.0) * 0.004
    d = np.abs(q[:, 0] - x0 - 0.012 * np.sin(v * 2.5)) + fiapo - boca    # negativo: dentro
    dentro = d < 0
    fundo = suave(-d, 0.0, 0.012)
    face = q[:, 1].copy()
    # a beira do pano enrola para fora; o buraco afunda até um leito onde ficam as brasas
    p[aqui, 1] = face + np.where(dentro, -0.052 * fundo + 0.006 * ruido(q, 60, 1.0), 0.010 * np.exp(-(d / 0.010) ** 2) * (np.abs(v) < 1.05))
    por_coords(o, p)
    cor, cobre = np.zeros((len(p), 3)), np.zeros(len(p))
    fora = np.clip(d / 0.045, 0, 1)
    tisna = np.clip(1.15 - fora * 1.25 + ruido(q, 45, 3.0) * 0.55, 0, 1) * (np.abs(v) < 1.55)
    fio = np.exp(-((d - 0.0015) / 0.0035) ** 2) * (np.abs(v) < 1.0)          # a barra do pano queimando
    centelha = suave(ruido(q, 170, 9.0) - fora * 0.55, 0.22, 0.4) * tisna * (~dentro)
    c_ = np.where(dentro[:, None], np.array([0.16, 0.035, 0.012]), np.array([0.05, 0.042, 0.042]))
    quente = np.clip(fio + 0.8 * centelha, 0, 1)
    c_ = c_ * (1 - quente[:, None]) + np.array([1.0, 0.42, 0.07]) * quente[:, None]
    cor[aqui] = c_
    cobre[aqui] = np.where(dentro, 1.0, np.maximum(np.clip(tisna, 0, 0.92), quente))
    # a barra rasgada do casulo também arde devagar
    b = np.flatnonzero((p[:, 1] > -0.05) & (p[:, 2] < ERGUE + 0.17))
    r = p[b]
    baixo = np.clip((ERGUE + 0.125 - r[:, 2]) / 0.09 + ruido(r, 26, 11.0) * 0.6, 0, 1)
    vivo = suave(ruido(r, 60, 13.0) + baixo * 0.42, 0.52, 0.66) * baixo
    cb = np.array([0.055, 0.046, 0.045]) * (1 - vivo[:, None]) + np.array([0.98, 0.36, 0.05]) * vivo[:, None]
    novo = np.maximum(baixo * 0.8, vivo)
    troca = novo > cobre[b]
    cor[b[troca]], cobre[b[troca]] = cb[troca], novo[troca]
    pintar(o, cor, cobre)
    return float(np.median(face[np.hypot((q[:, 0] - x0) / larg, v) < 0.5]))


y0 = abrir_rasgo(tronco)
luz_propria(tronco, img, por_cima=True)
x0, z0 = RASGO
brasas = [carvao(Vector((x0 + x, y0 + y, z0 + z)), r, s, q) for x, y, z, r, s, q in (
    (.000, -.030, .004, .042, 1, 1.0), (-.014, -.026, -.050, .024, 2, .85), (.016, -.027, .048, .025, 3, .9), (.018, -.026, -.036, .018, 4, 1.0), (-.018, -.030, .038, .019, 5, .8))]
grupos.append(([tronco, *brasas], [21000, 900, 300, 300, 200, 200]))
bpy.data.objects.remove(inteiro, do_unlink=True)
passo("rasgo aberto em y %.3f" % y0)
assar_corpo(grupos, a.saida, "col_tecelao", a.cor, a.relevo, a.fresta, lambda c: np.clip((c[:, :, 0] - c[:, :, 2] - 0.3) * 5, 0, 1))
