# Corpo do Silêncio (chefe) a partir de dois modelos em alta do dragão de sombra: o corpo (que veio de quatro patas) é posto em pé no
# ar, e a cabeça, feita à parte, é endireitada, ganha uma coroa de chifres igual dos dois lados e uma boca que abre, com a garganta
# acesa. No peito, o sino que não toca (rachado, sem badalo); nas costas, entre as asas, o rasgo onde arde a última brasa (ponto fraco).
# Sai com o esqueleto e os pesos da pele macia (juntas_silencio.py, pesos_silencio.py), frente em +Z do jogo, garras rente a y = 0.
# Depois: tools/blender/antigos.py (animações).
# Uso: python3 tools/blender/chefes/corpo_silencio.py corpo.obj corpo.jpg cabeca.obj cabeca.jpg saida.glb [--cor 4096] [--relevo 2048] [--espiar x.blend]
import argparse, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from raizes import curva, grade, quadros  # noqa: E402
from bronze import argola, corrente as fila_de_elos, por, sino  # noqa: E402
from peca import Peca, abrir, arvore, maior_ilha, perto  # noqa: E402
from juntas_silencio import *  # noqa: E402,F403
from pesos_silencio import NOMES_SIL, QUAL, ao_longo, degrau, pesos_silencio, quatro_ossos, sementes_silencio  # noqa: E402
from pesos_regioes import separar_regioes  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

ap = argparse.ArgumentParser()
for n in ("corpo", "cor_corpo", "cabeca", "cor_cabeca", "saida"):
    ap.add_argument(n)
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", help="só monta o corpo em alta e salva neste .blend, sem assar")
a = ap.parse_args()
sorte = np.random.default_rng(7)
unir = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def sombra(t):
    """Cor da luz dele, de quase apagada (0) a lilás branco (1)."""
    t = np.clip(t, 0, 1)
    return np.stack([np.interp(t, (0, .3, .65, 1), v) for v in ((.085, .25, .56, .86), (.045, .10, .32, .73), (.115, .44, .95, 1.0))], -1)


# --- o corpo: de que osso é cada ponto, sem a cabeça e o sino pequenos que vieram, na pose do chefe -------------------
corpo, PELE, leve_o, leve = abrir(a.corpo, a.cor_corpo, "corpo", 200000)
sem = sementes_silencio(); pecas_ = sorted(sem)
dono = np.array([pecas_.index(n) for n in separar_regioes(leve_o, sem, 14.0)])
Wl, de_l = pesos_silencio(leve.co, leve.f, dono, pecas_)
bpy.data.objects.remove(leve_o, do_unlink=True)
viz, pv = perto(arvore(leve.co), corpo.co, 3)
W = sum(Wl[viz[:, k]] * pv[:, k:k + 1].astype(np.float32) for k in range(3))
fora = np.isin(de_l[viz[:, 0]], [pecas_.index("cabeca"), pecas_.index("sino")]) | ((corpo.co[:, 2] > .432) & (corpo.co[:, 1] < -.10) & (np.abs(corpo.co[:, 0]) < .08))
corpo.at["W"], corpo.at["tronco"] = W, (de_l[viz[:, 0]] == pecas_.index("tronco")).astype(np.float32)
corpo = maior_ilha(corpo.faces(~fora[corpo.f].any(1)))
ARO = max(corpo.beiras(), key=len)   # onde o pescoço foi cortado
print("  contornos fechados:", [len(b) for b in corpo.beiras()])
corpo.tampar(tinta=(.155, .145, .195))
passo("pesos")
T, OSSOS = repouso_silencio()
ONDE = {n: (np.array(x), np.array(y)) for n, _, x, y in OSSOS}
cresceu = crescer_partes(corpo.co, corpo.at["W"], NOMES_SIL)
corpo.co, _ = por_na_pose(cresceu, corpo.at["W"], T, NOMES_SIL)
# o alto do pescoço é da cabeça: a emenda das duas peças não abre quando ele dobra
eixo = unir(ONDE["cabeca"][0] - ONDE["pescoco_c"][0])
k = degrau((corpo.co - ONDE["cabeca"][0]) @ eixo, -.022, .002) * (np.linalg.norm(corpo.co - ONDE["cabeca"][0], axis=1) < .07)
corpo.at["W"] *= (1 - k)[:, None].astype(np.float32); corpo.at["W"][:, QUAL["cabeca"]] += k.astype(np.float32)
passo("pose do chefe")


# --- o rasgo das costas: entre as asas, a pele aberta e a última brasa lá dentro ----------------------------------------
def rasgo(p, de, ate, larga=.022, funda=.025):
    a_, t = np.array(de), unir(np.subtract(ate, de)); L = np.linalg.norm(np.subtract(ate, de))
    costas = unir(np.array((0, 1.0, 0)) - t * t[1])
    q = p.co - a_; l, u, v = q @ t, q[:, 0], q @ costas
    casa = (l > -.03) & (l < L + .03) & (np.abs(u) < .05) & (v > -.005) & (p.at["tronco"] > .5)
    # a altura da pele sem os espinhos, ao longo das costas
    ls = np.linspace(-.03, L + .03, 26); alto = np.array([np.percentile(v[casa & (np.abs(l - x) < .008) & (np.abs(u) < .012)], 28) for x in ls])
    alto = np.convolve(np.pad(alto, 3, "edge"), np.ones(7) / 7, "valid")
    linha = lambda k_, sem_: np.interp(l, *(lambda g_: (g_, ruido(np.stack([g_ * k_, 0 * g_, 0 * g_], 1), 1.0, sem_)))(np.linspace(-.05, L + .05, 400)))
    onda = .009 * linha(28, 4.0) + .004 * linha(90, 5.0)
    x = (l / L - .5) * 2
    meia = larga * np.clip(1 - np.abs(x) ** 1.7, 0, 1) ** .75 * (1 + .55 * np.where(u > 0, linha(75, 8.0), linha(70, 12.0)) + .30 * np.where(u > 0, linha(210, 9.0), linha(190, 13.0))) + 1e-4
    e = np.abs(u - onda) / meia; e = np.where(np.abs(x) < 1, e, 9)
    base = np.interp(l, ls, alto) - u * u * 9
    dentro = casa & (e < 1.0)
    chao = base - funda * np.clip(1 - e ** 2.6, 0, 1) ** .7
    grao = np.zeros(len(p.co)); fr = np.zeros(len(p.co))
    ix = np.nonzero(casa & (e < 1.15))[0]
    for i in ix:
        d, onde = noise.voronoi(Vector(p.co[i]) * 105 + noise.noise_vector(Vector(p.co[i]) * 60) * .45)
        fr[i], grao[i] = d[1] - d[0], acaso(*[round(k_, 3) for k_ in onde[0]])
    chao = chao + np.where(dentro, .0065 * suave(fr, .02, .45) * (1 - e ** 4), 0)
    beico = casa & (e >= 1.0) & (e < 1.9)
    novo = np.where(dentro, np.minimum(v, chao), np.where(beico, np.maximum(np.minimum(v, base + .012), base + .0055 * (1.9 - e) / .9), v))
    p.co = p.co + costas * (novo - v)[:, None]
    calor = np.clip(1.05 - .55 * e + .25 * (grao - .5), 0, 1)
    frincha = 1 - suave(fr, .03, .20)
    crosta = np.array([.075, .050, .058]) * (1 + .8 * grao[:, None])
    c = crosta + (fogo(np.clip(.40 + .62 * calor * frincha, 0, 1)) - crosta) * suave(frincha * (.55 + .6 * calor), .25, .60)[:, None]
    tostado = np.array([.050, .034, .044])
    t_ = np.where(dentro[:, None], c, tostado + (np.array([.42, .10, .03]) - tostado) * (np.clip(1.25 - e, 0, .25) / .25 * .55)[:, None])
    q_ = np.where(dentro, 1.0, np.where(casa & (e < 2.4), .85 * suave(2.4 - e, 0, 1.2), 0))
    p.at["tinta"] = np.where(q_[:, None] > 0, t_, p.at["tinta"]).astype(np.float32); p.at["cobre"] = np.maximum(p.at["cobre"], q_).astype(np.float32)
    meio = a_ + t * L / 2 + costas * float(np.interp(L / 2, ls, alto))
    print("  rasgo: meio %s, %d pontos dentro" % (meio.round(3), dentro.sum()))
    return meio


p0, p1 = ONDE["coluna"][0], ONDE["pescoco_a"][0]
BRASA = rasgo(corpo, p0 + (p1 - p0) * .40, p0 + (p1 - p0) * 1.02)
passo("rasgo")


# --- a cabeça: meia cabeça espelhada, os chifrões abertos em V ----------------------------------------------------------
def endireitada(co):
    m = unir((.691, .723, -.009)); z = np.array([0, 0, 1.0]); z -= m * (z @ m); z = unir(z)
    return (co - (.207, -.241, .407)) @ np.stack([m, np.cross(z, m), z]).T


cab, COURO, leve_o, leve = abrir(a.cabeca, a.cor_cabeca, "cabeca", 150000)
cab.co, leve.co = endireitada(cab.co), endireitada(leve.co)
por_coords(leve_o, leve.co)
SEM_CABECA = {
    "cranio": [(-.05, .0, .05), (.05, .0, .05), (0, -.1, -.05), (-.1, .1, .0), (.1, .1, 0), (-.08, .15, .15), (.08, .15, .15), (0, .3, .1), (0, -.19, -.2), (-.06, .05, .2), (.09, .05, .2), (.03, -.05, .15)],
    "pescoco": [(0, .15, -.38), (.1, .3, -.38), (-.05, .35, -.38), (.05, .15, -.25), (.05, .45, -.3), (-.09, .3, -.25)],
    "chifrao1": [(.02, .5, .27), (.03, .65, .28), (.08, .78, .4), (.14, .74, .52)], "chifrao2": [(.05, .40, .38), (.07, .5, .45), (.10, .555, .55)], "frente": [(.03, .04, .33), (.03, .12, .40), (.03, .24, .42)]}
ns = sorted(SEM_CABECA)
dono = np.array([ns.index(n) for n in separar_regioes(leve_o, SEM_CABECA, 14.0)])
bpy.data.objects.remove(leve_o, do_unlink=True)
votos = np.zeros((len(leve.co), len(ns)), int)
for k in range(3):
    np.add.at(votos, (leve.f[:, k], dono), 1)
de_leve, viz_cab = votos.argmax(1), perto(arvore(leve.co), cab.co)[0][:, 0]
de = de_leve[viz_cab]
da = lambda n: maior_ilha(cab.faces((de[cab.f] == ns.index(n)).sum(1) >= 2))
passo("peças da cabeça")

col = (de_leve == ns.index("pescoco")).astype(float)   # a pele do pescoço, sem as cristas que caem por cima dela
for _ in range(14):
    soma, q = np.zeros(len(col)), np.zeros(len(col))
    for i, j in ((0, 1), (1, 2), (2, 0)):
        np.add.at(soma, leve.f[:, i], col[leve.f[:, j]]); np.add.at(q, leve.f[:, i], 1)
    col = .4 * col + .6 * soma / np.maximum(q, 1)
garganta = degrau(.27 - cab.co[:, 1], 0, .06) * degrau(.14 - np.abs(cab.co[:, 0]), 0, .05)
cab.at["gola"] = degrau(-cab.co[:, 2], .065, .185) * (cab.co[:, 1] > .06) * np.maximum(degrau(col[viz_cab], .25, .75), garganta)
meia = cab.faces(np.isin(de[cab.f], [ns.index("cranio"), ns.index("pescoco")]).sum(1) >= 2)
meia = meia.faces(~meia.fatiar(meia.co[:, 0]))
meia = meia.faces(meia.fatiar(np.where(meia.co[:, 1] > .06, meia.co[:, 2] + .205 + .012 * np.sin(meia.co[:, 1] * 40), 1)))
meia.co[np.abs(meia.co[:, 0]) < 2e-6, 0] = 0
meia = maior_ilha(meia)
# o olho: a fresta lilás de cada lado, lisa e um pouco maior que a pintada
e1, e2 = unir((.0, .77, .64)), unir((.0, -.64, .77)); q = meia.co - (0, -.0865, -.0265)
olho = 1 - ((q @ e1) / .0235) ** 2 - ((q @ e2 - .10 * np.abs(q @ e1)) / .0098) ** 2
olho = np.where(meia.co[:, 0] < -.02, olho, -9)
meia.at["tinta"] = np.where((olho > -2.2)[:, None], np.where((olho > 0)[:, None], sombra(.56 + .5 * suave(olho, .05, .75)), sombra(.30 + .12 * olho)), 0).astype(np.float32)
meia.at["cobre"] = np.where(olho > 0, 1.0, np.clip(.75 * (1 + olho / 2.2), 0, .75) * (olho > -2.2)).astype(np.float32)
cranio = meia.mais(meia.espelhada(), solda=1e-6)
print("  contornos do crânio:", sorted(len(b) for b in cranio.beiras())[::-1][:8])
n = len(cranio.co); cranio.tampar(tinta=(.155, .145, .195)); cranio.at["gola"][n:] = 0   # o meio das tampas fica dentro do pescoço

# a boca: a mandíbula sai inteira, da linha dos lábios até a dobra da face
LABIOS = np.array([(-.200, -.300), (-.160, -.260), (-.1565, -.236), (-.155, -.212), (-.150, -.199), (-.142, -.190), (-.133, -.178), (-.123, -.170), (-.117, -.162), (-.107, -.152), (-.100, -.140), (-.093, -.129), (-.085, -.121),
                   (-.076, -.112), (-.070, -.101), (-.060, -.093), (-.052, -.083), (-.040, -.077), (-.027, -.069), (-.020, -.052), (.10, .15)])
RUMO_BOCA, SOBE_BOCA = unir((0, -.612, -.791)), unir((0, -.791, .612))
queixo = cranio.copia()
corta = lambda p: p.fatiar(np.minimum(np.minimum((np.interp(p.co[:, 1], LABIOS[:, 0], LABIOS[:, 1]) - p.co[:, 2]) * .62, -((p.co[:, 1] + .024) * .065 + (p.co[:, 2] + .066) * .012) / .0661), .09 - np.abs(p.co[:, 0])))
k = corta(queixo); queixo = maior_ilha(queixo.faces(k))
k = corta(cranio); cranio = maior_ilha(cranio.faces(~k))


def forro(p, sinal, fundo):
    """Fecha o corte da boca com o céu (sinal 1) ou o chão (-1): anéis que vão dos lábios até o meio, afundando, acesos na garganta."""
    beiras = sorted(p.beiras(), key=len)[::-1]
    print("  boca, contornos:", [len(b) for b in beiras][:6])
    anel = beiras[0]; labio = p.co[anel].copy(); n = len(anel)
    s = (labio - DOBRA_BOCA) @ RUMO_BOCA; L = s.max()
    meio = DOBRA_BOCA + np.outer(np.clip(s, .012, L - .030), RUMO_BOCA)
    antes, M = anel, 16
    for j in range(1, M + 1):
        u = j / M
        q = labio * (1 - u) + meio * u + SOBE_BOCA * sinal * fundo * math.sin(u * math.pi / 2) ** .7 * np.clip((L - np.clip(s, 0, L)) / .05, .35, 1)[:, None]
        q = q + SOBE_BOCA * (.0013 * np.sin(u * 40))
        t = suave(s, .115, .01) * suave(np.full(n, u), .15, .75)
        c = np.array([.120, .062, .118]) * (1 + .4 * ruido(q, 80, 2.0 + sinal))[:, None]
        c = c + (sombra(.35 + .65 * t) - c) * suave(t, .05, .55)[:, None]
        novo = p.por(q, np.zeros((0, 3)), c)
        a_, b_ = np.arange(n), np.roll(np.arange(n), -1)
        p.por(np.zeros((0, 3)), np.concatenate([np.stack([antes[a_], antes[b_], novo[b_]], 1), np.stack([antes[a_], novo[b_], novo[a_]], 1)]))
        antes = novo
    p.tampar()
    return labio, s


def dente(base, rumo, comp, r, dobra):
    """Um dente em gancho: anéis que afinam, dobrando para `dobra`."""
    u = np.linspace(0, 1, 9)[:, None]; th = np.linspace(0, 2 * math.pi, 9, endpoint=False)
    linha = np.asarray(base) + np.asarray(rumo) * u * comp + np.asarray(dobra) * u ** 2 * comp * .28
    d, e, g = quadros(linha)
    raio = r * (1 - u ** 1.5) + r * .04
    pts = linha[:, None] + (e[:, None] * np.cos(th)[None, :, None] + g[:, None] * np.sin(th)[None, :, None]) * raio[:, :, None]
    c = np.array([.17, .13, .19]) + (np.array([.66, .61, .72]) - np.array([.17, .13, .19])) * u ** .7
    n, l = 9, 9; i = np.arange(n * l).reshape(n, l); j = np.roll(i, -1, 1)
    f = np.concatenate([np.stack([i[:-1], j[:-1], j[1:]], -1).reshape(-1, 3), np.stack([i[:-1], j[1:], i[1:]], -1).reshape(-1, 3)])
    q = Peca(np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3, 2))); q.por(pts.reshape(-1, 3), f, np.repeat(c, l, 0))
    return q.tampar(tinta=(.62, .57, .68))


def dentadura(p, labio, s, sinal, onde, comp):
    for s_, c in zip(onde, comp):
        for sg in (1, -1):
            k = np.argmin(np.abs(s - s_) + 9 * (labio[:, 0] * sg < .002))
            b = labio[k] * (.80, 1, 1) + SOBE_BOCA * sinal * .003
            p = p.mais(dente(b, unir(SOBE_BOCA * -sinal + RUMO_BOCA * .22 - np.array((sg * .10, 0, 0))), c, c * .19, -RUMO_BOCA))
    return p


lc, sc = forro(cranio, 1, .022); lq, sq = forro(queixo, -1, .013)
cranio = dentadura(cranio, lc, sc, 1, (.196, .176, .152, .130, .110, .090, .070, .050), (.028, .040, .022, .028, .020, .024, .017, .013))
queixo = dentadura(queixo, lq, sq, -1, (.186, .164, .141, .120, .100, .080, .060), (.036, .020, .025, .018, .020, .015, .012))
passo("boca")

def raiz(c):
    """A base do chifre, onde ele foi cortado, afunda em ponta para dentro do crânio em vez de acabar numa tampa chata."""
    maior = max(c.beiras(), key=len)
    return c.tampar(tinta=(.135, .125, .165), fundo=(np.array((0, .20, .06)) - c.co[maior].mean(0)) * .55)


chifres = []
for nome, graus, pivo, leva in (("chifrao1", 24, (0, .35, .20), (.018, -.045, -.018)), ("chifrao2", 8, (.02, .28, .28), (-.004, -.040, -.036))):
    c = raiz(da(nome)).mudar(giro(("y", graus)), pivo, 1.0, leva)
    chifres += [(nome, c), (nome, c.espelhada())]
chifres.append(("frente", raiz(da("frente")).mudar(leva=(-.033, -.004, -.042))))

for p in [cranio, queixo] + [c for _, c in chifres]:
    p.co = na_cabeca(p.co, ONDE["cabeca"][0])
# a gola: a beira de baixo da cabeça encosta na pele do pescoço e anda com ela. Cada ponto só chega mais perto ou mais longe do
# eixo do pescoço (nunca escorrega de lado): a malha não se amontoa
junto = np.linalg.norm(corpo.co - ONDE["cabeca"][0], axis=1) < .085
gola_ = corpo.faces(junto[corpo.f].all(1))
bvh = BVHTree.FromPolygons(gola_.co.tolist(), gola_.f.tolist())
g = cranio.at["gola"]; ix = np.nonzero(g > 0)[0]
base_, eixo = ONDE["cabeca"][0], unir(ONDE["cabeca"][0] - ONDE["pescoco_c"][0])
e1 = np.array((1.0, 0, 0)); e1 = unir(e1 - eixo * eixo[0]); e2 = np.cross(eixo, e1)
no_eixo = lambda p: (lambda q_: (q_ @ eixo, q_ @ e1, q_ @ e2))(p - base_)
h, x_, y_ = no_eixo(cranio.co[ix]); r_, th = np.hypot(x_, y_), np.arctan2(y_, x_)
hs, NT = np.arange(-.080, .004, .003), 60
setor = lambda t_: np.floor(t_ / (2 * math.pi) * NT).astype(int) % NT
roda = lambda v, n: np.stack([np.roll(v, k_, -1) for k_ in range(-n, n + 1)])
# a pele da garganta desce até passar da borda do pescoço cortado
ha, xa, ya = no_eixo(corpo.co[ARO]); ta, tg, cheio = setor(np.arctan2(ya, xa)), setor(th), g[ix] > .9
borda, baixo = (np.array([v[t_ == j].min() if (t_ == j).any() else np.nan for j in range(NT)]) for v, t_ in ((ha, ta), (h[cheio], tg[cheio])))
desce = np.nan_to_num(np.clip(np.nanmax(roda(baixo, 2), 0) - (np.nanmin(roda(borda, 2), 0) - .007), 0, .025))
desce = roda(desce, 3).mean(0)
print("  garganta: desce de %.4f a %.4f" % (desce.min(), desce.max()))
baixa = np.interp((th / (2 * math.pi) * NT) % NT, np.arange(NT + 1) + .5, np.append(desce, desce[0]), period=NT) * g[ix]
cranio.co[ix] -= np.outer(baixa, eixo); h = h - baixa
raio_ = np.full((len(hs), NT), np.nan)
for i, h_ in enumerate(hs):
    for j in range(NT):
        t_ = 2 * math.pi * j / NT; d_ = e1 * math.cos(t_) + e2 * math.sin(t_)
        onde_ = bvh.ray_cast(Vector(base_ + eixo * h_ + d_ * .07), Vector(-d_), .07)[0]
        if onde_ is not None:
            raio_[i, j] = .07 - np.linalg.norm(np.array(onde_) - (base_ + eixo * h_ + d_ * .07))
for i, j in [(i, i - 1) for i in range(1, len(hs))] + [(i, i + 1) for i in range(len(hs) - 2, -1, -1)]:
    raio_[i] = np.where(np.isnan(raio_[i]), raio_[j], raio_[i])
for j, topo_ in enumerate(np.nanmin(roda(borda, 1), 0) - .003):   # acima do corte do pescoço vale o que ele tinha logo abaixo
    i = max(0, int(np.searchsorted(hs, topo_)) - 1) if np.isfinite(topo_) else len(hs) - 1
    raio_[i + 1:, j] = raio_[i, j]
liso = np.stack([np.nanmedian(roda(raio_[max(0, i - 1):i + 2], 3), (0, 1)) for i in range(len(hs))])   # sem os espinhos da nuca
print("  pele do pescoço na frente, de baixo para cima:", liso[::3, setor(np.arctan2(e2 @ (0, -1, 0), e1 @ (0, -1, 0)))].round(4).tolist())
fi = np.clip((h - hs[0]) / .003, 0, len(hs) - 1.001); i0 = fi.astype(int); fi -= i0
tj = (th / (2 * math.pi) * NT) % NT; j0 = tj.astype(int) % NT; tj -= np.floor(tj); j1 = (j0 + 1) % NT
pele_ = (liso[i0, j0] * (1 - tj) + liso[i0, j1] * tj) * (1 - fi) + (liso[i0 + 1, j0] * (1 - tj) + liso[i0 + 1, j1] * tj) * fi
print("  gola: %d pontos, altura %.3f a %.3f, raio da pele %.3f a %.3f, da cabeça %.3f a %.3f" % (len(ix), h.min(), h.max(), pele_.min(), pele_.max(), r_.min(), r_.max()))
cranio.co[ix] += (np.outer(x_, e1) + np.outer(y_, e2)) / np.maximum(r_, 1e-6)[:, None] * ((pele_ + .0018 - r_) * g[ix])[:, None]
cranio.at["W"] = np.zeros((len(cranio.co), len(NOMES_SIL)), np.float32); cranio.at["W"][:, QUAL["cabeca"]] = 1
for i in ix:
    f_ = bvh.find_nearest(cranio.co[i])[2]
    cranio.at["W"][i] = cranio.at["W"][i] * (1 - g[i]) + gola_.at["W"][gola_.f[f_, 0]] * g[i]
print("  dobra da boca %s, ponta do focinho %s, meio dos olhos %s" % tuple(na_cabeca(v, ONDE["cabeca"][0]).round(4) for v in (DOBRA_BOCA, (0, -.19, -.17), (0, -.087, -.03))))
passo("cabeça")


# --- o sino que não toca --------------------------------------------------------------------------------------------------
def pendente():
    """O sino grande, rachado e vazio, encostado no peito: uma corrente curta desce do colar que já veio nele."""
    raio, alto = .027, .052
    a_, boca = np.array((0, -.1372, .4180)), BOCA_SINO
    u = unir(boca - a_)
    escuro = lambda t: sombra(.25 + .75 * np.clip(t, 0, 1))
    o = sino(raio, alto, 5.0, cruzes=6, racha=(-math.pi / 2 + .35, .16, .055), lascas=3, ferrugem=.62, luz=escuro)
    objs = [por(o, boca, -u), por(argola(.0085, .0027, 31, .5), a_ - u * .006, (1, 0, 0)), fila_de_elos(COLAR_SIL, a_ - u * .012, .0080, .0021, 33, barriga=.002)]
    # quanto o sino e a corrente ficam longe da pele: nem furando, nem no ar
    p = corpo.co[(np.abs(corpo.co[:, 0]) < .012) & (corpo.at["tronco"] > .5) & (corpo.co[:, 1] < ONDE["pescoco_a"][0][1])]
    frente = lambda z: p[np.abs(p[:, 2] - z) < .004, 1].min()
    print("  sino: folga até o peito, da boca para o colar:", [round(float(frente(z) - (q_[1] + r_)), 4) for q_, r_ in ((boca, raio), (boca - u * .02, raio * .8), (a_, raio * .6), (COLAR_SIL, 0)) for z in (q_[2],)])
    return objs


sino_o = pendente()
passo("sino")

# --- as peças, com quantos triângulos cada uma leva na malha leve e de que osso ela é (ou a peça em alta, com os pesos da pele) -------
lista = [(corpo.objeto("corpo", PELE), 62000, corpo), (cranio.objeto("cranio", COURO), 11500, cranio), (queixo.objeto("queixo", COURO), 2600, "queixo")]
lista += [(c.objeto(n, COURO), 1500 if n != "frente" else 800, "cabeca") for n, c in chifres]
lista += [(o, t, "sino") for o, t in zip(sino_o, (3000, 140, 300))]
descolar([(o, i) for i, (o, _, _) in enumerate(lista[1:])])
print("TOTAL pedido:", sum(t for _, t, _ in lista), "em", len(lista), "grupos")
if a.espiar:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.espiar)); passo("salvo"); sys.exit()


def esqueleto(malha, grupo):
    """A armadura na pose do chefe e os pesos na malha leve: os da pele vêm do ponto em alta mais perto."""
    from rig_lib import criar_armadura
    arm = criar_armadura([{"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, .1, 0), "deforma": False}] + [{"nome": n, "pai": p, "cabeca": x, "cauda": y} for n, p, x, y in OSSOS])
    nomes = NOMES_SIL
    p = coords(malha); P_ = np.zeros((len(p), len(nomes)))
    for i, (_, _, osso) in enumerate(lista):
        k = np.nonzero(grupo == i)[0]
        if isinstance(osso, str):
            P_[k, nomes.index(osso)] = 1
        else:
            P_[k] = quatro_ossos(osso.at["W"][perto(arvore(osso.co), p[k])[0][:, 0]].astype(float))
    for j, n in enumerate(nomes):
        vg = malha.vertex_groups.new(name=n)
        for i in np.nonzero(P_[:, j] > .002)[0].tolist():
            vg.add([i], float(P_[i, j]), "REPLACE")
    malha.parent = arm; malha.modifiers.new("Armature", "ARMATURE").object = arm
    passo("esqueleto: %d ossos" % len(arm.data.bones))
    return arm


def peso(c):
    """Quanto cada lugar pede de textura: a cabeça e as mãos, que todos olham, mais que a pele das asas."""
    r = np.ones(len(c))
    r[np.abs(c[:, 0]) > .13] = .62
    r[(c[:, 2] > ONDE["cabeca"][0][2] - .02) & (np.abs(c[:, 0]) < .09) & (c[:, 1] < .10)] = 2.3
    for l in "de":
        for o in ("mao_", "pe_"):
            r[np.linalg.norm(c - (ONDE[o + l][0] + ONDE[o + l][1]) / 2, axis=1) < .05] = 1.5
    return r


assar_corpo([([o], [round(t * .92)]) for o, t, _ in lista], a.saida, "col_silencio", a.cor, a.relevo, a.fresta,
            lambda c: np.clip(np.maximum((c[:, :, 0] - c[:, :, 2] * 2.4 - .35) * 5, (c[:, :, 2] - c[:, :, 0] - .16) * 7), 0, 1), peso=peso, esqueleto=esqueleto)
