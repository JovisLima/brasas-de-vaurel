# Corpo da Sentinela do Sino Velho (chefe) a partir de um modelo em alta: um templo de pedra que anda, com um sino de bronze no
# lugar da cabeça. O corpo é cortado nos vincos em pedras inteiras, uma por osso, com bola de bronze em cada junta. As duas folhas
# da porta do peito são soltas e abrem para uma câmara acesa, onde pende o sino velho que ela guarda; nas costas, entre os dois
# grampos de bronze, a parede arrombada deixa ver a brasa (ponto fraco).
# Sai sem esqueleto, frente em +Z do jogo, pés em y = 0. Depois: tools/blender/antigos.py (esqueleto e animações).
# Uso: python3 tools/blender/chefes/corpo_sentinela.py modelo.obj textura.jpg saida.glb [--cor 4096] [--relevo 2048] [--espiar x.blend]
import argparse, math, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from oficina import *  # noqa: E402,F403
from lajes import centros, lajes, no_vinco, sem_migalhas  # noqa: E402
from raizes import grade, juntar  # noqa: E402
from bronze import argola, bola, borrar, corrente, metal, por, sino  # noqa: E402
from peca import Peca, abrir, arvore, ilhas, maior_ilha, perto  # noqa: E402
from juntas_sentinela import *  # noqa: E402,F403

ap = argparse.ArgumentParser()
ap.add_argument("obj"); ap.add_argument("textura"); ap.add_argument("saida")
ap.add_argument("--cor", type=int, default=4096)
ap.add_argument("--relevo", type=int, default=2048)
ap.add_argument("--fresta", type=float, default=0.5)
ap.add_argument("--espiar", help="só monta o corpo em alta e salva neste .blend, sem assar")
a = ap.parse_args()
LADOS = (("d", 1), ("e", -1))
PEDRA, PEDRA_CLARA, PEDRA_FUNDA = np.array([.505, .448, .335]), np.array([.640, .577, .470]), np.array([.185, .152, .088])   # medidas na pintura do modelo
AMBAR = np.array([.98, .46, .10])
CHAMA = np.array([.0015, .012, .516])   # de onde vem a luz da câmara: a brasa no chão dela
MEIO = .00125                            # onde as duas folhas da porta se encontram


def junta(nome, l="d"):
    x, y, z = JUNTAS_SEN[nome]
    return Vector((x if l == "d" else -x, y, z))


# --- as pedras: de que peça é cada lugar, com o corte levado para o vinco mais perto ----------------------------------------
def aro_do_punho(X, y):
    """A altura da beira de baixo do aro de bronze do punho, que é inclinado."""
    return .3700 - .19 * y + .05 * (X - .31)


def donos(p):
    X, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    r = np.full(len(p), "peito", "U16")
    I = lambda zs, vs: np.interp(z, zs, vs)
    braco = (z > .20) & (X > I((.20, .25, .28, .30, .35, .40, .45, .50, .55, .60, .635, .66), (.235, .222, .200, .195, .200, .200, .188, .178, .171, .167, .155, .150)))
    r[z < .4985] = "bacia"
    r[(X < .056) & (y < -.076) & (z < .4985) & (z > .335)] = "placa"
    r[(z < .397) & (X > .012) & (r != "placa")] = "coxa"
    canela = (z < .289) | ((y < -.066) & (z < .328) & (X > .055) & (X < .175))
    r[canela & (r == "coxa")] = "canela"
    r[(z < .088 - .10 * y + .06 * (X - .13)) & (r == "canela")] = "pe"
    r[braco & (z > .672)] = "ombreira"
    r[braco & (z <= .672)] = "braco"
    r[braco & (z < .520 + .27 * (X - .27) - .13 * y)] = "antebraco"
    r[braco & (z < aro_do_punho(X, y))] = "mao"
    r[(z > .8035) & (X > .098)] = "arco"
    raio = I((.770, .778, .79, .80, .83, .86, .885, .90, .915, .93, .99), (.094, .094, .092, .089, .080, .072, .066, .060, .050, .046, .046))
    r[(np.hypot(p[:, 0], y - .017) < raio) & (z > .770)] = "cabeca"
    lado = np.where(p[:, 0] > 0, "_d", "_e")
    return np.where(np.isin(r, ["peito", "bacia", "placa", "cabeca"]), r, np.char.add(r, lado))


def acertar(d, p):
    """As poucas lajes que ficaram com a pedra errada: o telhado de dentro é do peito, o aro do punho é do antebraço."""
    X, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    tipo = np.array([n.split("_")[0] for n in d]); lado = np.where(p[:, 0] > 0, "_d", "_e")
    beiral = (z > .662) & np.isin(tipo, ["ombreira", "peito"])         # a beira de dentro do telhado de cada ombro
    d = np.where(beiral, np.where(X > .1562, np.char.add("ombreira", lado), "peito"), d)
    d = np.where((tipo == "cabeca") & ((z < .772) | (y < -.0745)), "peito", d)
    d = np.where((tipo == "coxa") & (z > .415), "bacia", d)
    soleira = (X < .080) & (z > .4940) & (z < .5005) & np.isin(tipo, ["peito", "bacia"]) & (y < -.040)     # o degrau na frente das portas é da bacia
    d = np.where(soleira, np.where(y < -.0515, "bacia", "peito"), d)
    return np.where((tipo == "mao") & (z > aro_do_punho(X, y)), np.char.add("antebraco", lado), d)


# nas divisas, o topo da pedra de baixo é dela e o fundo da de cima também: (de cima, de baixo): para onde a de cima fica
DIVISAS = {("arco", "peito"): (0, 0, 1), ("cabeca", "peito"): (0, 0, 1), ("ombreira", "peito"): (1, 0, 0), ("braco", "peito"): (1, 0, 0), ("ombreira", "braco"): (0, 0, 1),
           ("braco", "antebraco"): (0, 0, 1), ("antebraco", "mao"): (0, 0, 1), ("peito", "bacia"): (0, 0, 1), ("placa", "bacia"): (0, -1, 0), ("bacia", "coxa"): (0, 0, 1),
           ("coxa", "canela"): (0, 0, 1), ("canela", "pe"): (0, 0, 1)}


def pelo_topo(leve, dono, voltas=4):
    """Perto de cada divisa, a face passa para a pedra a que ela pertence pelo lado para onde olha."""
    f, co = leve.f, leve.co
    n = np.cross(co[f[:, 1]] - co[f[:, 0]], co[f[:, 2]] - co[f[:, 0]]); n /= np.linalg.norm(n, axis=1)[:, None] + 1e-15
    tipo = np.array([x.split("_")[0] for x in dono]); novo = dono.copy()
    for lado in (1, -1):
        meu = co[f].mean(1)[:, 0] * lado > 0
        for (cima, baixo), eixo in DIVISAS.items():
            a_, b_ = meu & (tipo == cima), meu & (tipo == baixo)
            pts = np.intersect1d(f[a_], f[b_])
            if not len(pts):
                continue
            na, nb = dono[a_][0], dono[b_][0]
            for _ in range(voltas):
                perto_ = np.isin(f, pts).any(1) & (a_ | b_); pts = np.unique(f[perto_])
            olha = n @ (np.array(eixo) * [lado, 1, 1])
            novo[perto_ & (olha > .62)] = nb; novo[perto_ & (olha < -.62)] = na
    return novo


def alisar(leve, dono, voltas=16):
    """A divisa entre as pedras sem serrilhado: quanto cada ponto é de cada peça, espalhado pelos vizinhos. (nomes, pontos x peças)"""
    nomes, d = np.unique(dono, return_inverse=True); n = len(leve.co); f = leve.f
    v = np.zeros((len(f), len(nomes)), np.float32); v[np.arange(len(f)), d] = 1
    q = np.bincount(f.ravel(), minlength=n)[:, None]
    for _ in range(voltas):
        p = np.zeros((n, len(nomes)), np.float32)
        for k in range(3):
            np.add.at(p, f[:, k], v)
        p /= q; v = (p[f[:, 0]] + p[f[:, 1]] + p[f[:, 2]]) / 3
    return nomes, p


inteiro, PELE, leve_o, leve = abrir(a.obj, a.textura, "corpo", 240000)
meio_leve = leve.co[leve.f].mean(1)
dono, _ = no_vinco(leve_o, donos(meio_leve), lajes(leve_o, lim=.12, celula=.010))
dono = sem_migalhas(leve_o, pelo_topo(leve, acertar(dono, meio_leve)))
bpy.data.objects.remove(leve_o, do_unlink=True)
passo("%d pedras" % len(set(dono)))
NOMES, campo = alisar(leve, dono)
viz, quanto = perto(arvore(leve.co), inteiro.co, 3)
campo = sum(campo[viz[:, k]] * quanto[:, k, None].astype(np.float32) for k in range(3))
q = np.maximum(np.bincount(inteiro.f.ravel(), minlength=len(campo)), 1)
for _ in range(10):         # dentro dos vincos o vizinho mais perto pode ser da outra parede: espalhado pela própria malha, o corte sai sem farpas
    m = (campo[inteiro.f[:, 0]] + campo[inteiro.f[:, 1]] + campo[inteiro.f[:, 2]]) / 3
    for c in range(campo.shape[1]):
        campo[:, c] = sum(np.bincount(inteiro.f[:, k], m[:, c], len(campo)) for k in range(3)) / q
dono = NOMES[(campo[inteiro.f[:, 0]] + campo[inteiro.f[:, 1]] + campo[inteiro.f[:, 2]]).argmax(1)]
atras = campo.max(1)[:, None] - campo       # quanto falta para o ponto ser desta peça (0 dentro dela)
del campo, viz, quanto, m
inteiro.at["n"] = np.zeros((len(inteiro.co), 3), np.float32)
v = np.cross(inteiro.co[inteiro.f[:, 1]] - inteiro.co[inteiro.f[:, 0]], inteiro.co[inteiro.f[:, 2]] - inteiro.co[inteiro.f[:, 0]]).astype(np.float32)
for k in range(3):
    np.add.at(inteiro.at["n"], inteiro.f[:, k], v)
inteiro.at["n"] /= np.linalg.norm(inteiro.at["n"], axis=1)[:, None] + 1e-20
passo("cada face com a pedra dela")


def unir(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-12)


SAIA, SAIA_FUNDA = .60, .0026


def tirar(nome):
    """As faces de uma pedra, sem as migalhas soltas. No telhado do ombro, onde a divisa não cai num vinco, o peito continua um pouco por
    baixo do ombro, para o corte não virar um risco preto."""
    k = list(NOMES).index(nome); usa = dono == nome
    inteiro.at["atras"] = atras[:, k]; f = inteiro.f; m = (inteiro.co[f[:, 0]] + inteiro.co[f[:, 1]]) / 2
    if nome == "peito":
        usa = usa | ((atras[f[:, 0], k] + atras[f[:, 1], k] + atras[f[:, 2], k]) / 3 < SAIA) & (m[:, 2] > .735) & (np.abs(m[:, 0]) > .125) & (np.abs(m[:, 0]) < .166)
    if nome.startswith("ombreira"):          # duas tiras soltas que só se veriam com o ombro levantado: embaixo e do lado do peito
        X = np.abs(m[:, 0]); usa = usa & ~((m[:, 2] < .670) & (X < .245) | (m[:, 2] < .764) & (X < .1595))
    p = inteiro.faces(usa)
    i = ilhas(p.f, len(p.co))[p.f[:, 0]]; q = np.bincount(i)
    p = p.faces(q[i] > .03 * q.max())
    fora = p.at.pop("n"); p.co -= fora * (SAIA_FUNDA * suave(p.at.pop("atras"), .02, .35) + .0002)[:, None]
    b = np.unique(np.concatenate(p.beiras())); p.co[b] += unir(p.co.mean(0) - p.co[b]) * .0004
    return p


def aneis(p, anel, voltas):
    """Continua a peça a partir de um contorno: cada volta é (pontos, cor de cada um). Devolve a última."""
    n = len(anel); i, j = np.arange(n), np.roll(np.arange(n), -1)
    limpa = p.at["cobre"][anel] < .01                       # a tinta nova começa na beira, sem passar pelo preto
    p.at["tinta"][anel] = np.where(limpa[:, None], np.clip(voltas[0][1], 0, 1), p.at["tinta"][anel])
    antes = anel
    for q, c in voltas:
        novo = p.por(q, np.zeros((0, 3)), np.clip(c, 0, 1))
        p.por(np.zeros((0, 3)), np.concatenate([np.stack([antes[i], antes[j], novo[j]], 1), np.stack([antes[i], novo[j], novo[i]], 1)]))
        antes = novo
    return antes


def leque(p, anel, meio, cor):
    c = p.por([meio], np.zeros((0, 3)), cor)[0]
    p.por(np.zeros((0, 3)), np.stack([anel, np.roll(anel, -1), np.full(len(anel), c)], 1))


def alinhar(b, quanto=.012):
    """O contorno sem os dentes do corte: cada ponto na média dos vizinhos dele ao longo da volta."""
    k = np.arange(len(b) // 2 + 1)
    return np.fft.irfft(np.fft.rfft(b, axis=0) * np.exp(-.5 * (2 * math.pi * k * quanto) ** 2)[:, None], len(b), axis=0)


def lascas(q, tam, semente):
    """Pedra partida: cada lasca é uma face com a inclinação dela. (quanto cada ponto sobe, o tom da lasca, 0 na quina e 1 no meio)"""
    sorte = np.random.default_rng(int(semente * 100)); lo, hi = q.min(0) - tam, q.max(0) + tam
    s = sorte.uniform(lo, hi, (int(np.prod((hi - lo) / tam)) + 2, 3)); t = arvore(s); perto_ = [t.find_n(v, 2) for v in q.tolist()]
    i = np.array([a_[0][1] for a_ in perto_]); vao_ = np.array([a_[1][2] - a_[0][2] for a_ in perto_])
    return ((q - s[i]) * sorte.normal(0, .26, (len(s), 3))[i]).sum(1), sorte.uniform(0, 1, len(s))[i], suave(vao_ / tam, .02, .22)


def bruta(p, funda=.018, semente=1.0, cor=PEDRA, escura=.34, ate=1.0):
    """Fecha cada corte com pedra partida, afundada para dentro da peça. funda: um número, ou função do meio do corte (None: este fica
    aberto). ate: menos que 1 deixa o meio aberto (só a beira vira para dentro, onde outra peça tapa o resto)."""
    dentro = p.co.mean(0); quanto_ = funda if callable(funda) else lambda m: funda
    for k, anel in enumerate(sorted(p.beiras(), key=len)[::-1]):
        beira_ = p.co[anel]; meio = beira_.mean(0)
        if quanto_(meio) is None:
            continue
        if len(anel) < 60:
            leque(p, anel, meio, cor * .5)
            continue
        eixo = unir(dentro - meio); funda = quanto_(meio); lisa = alinhar(beira_)
        us = [u for u in (.015, .04, .07, .11, .16, .22, .29, .37, .46, .55, .64, .73, .82, .91) if u <= ate]
        q = np.concatenate([(beira_ + (lisa - beira_) * suave(u, 0, .11)) * (1 - u) + meio * u + eixo * funda * math.sin(min(1, u * 2) * math.pi / 2) for u in us])
        u = np.repeat(us, len(anel)); sobe, tom, cheia = lascas(q, .015, semente + k); g = ruido(q, 150, semente + k + 5)
        c = cor * (.74 + .42 * tom + .20 * g)[:, None] * (.62 + .38 * cheia)[:, None]
        c = (c + (PEDRA_CLARA - c) * (suave(g + tom, .75, 1.4) * .5)[:, None]) * (1 - escura * suave(u, .05, .6))[:, None]
        q = q + eixo * ((sobe + .0007 * g) * suave(u, .01, .10))[:, None]
        fim = aneis(p, anel, [(q[u == v], c[u == v]) for v in us])
        if ate >= 1:
            leque(p, fim, meio + eixo * funda, cor * (1 - escura))
    return p


FEITAS = [n for n in PECAS_SEN if n not in ("ventre", "sino", "porta_d", "porta_e")]
pedras = {n: tirar(n) for n in FEITAS}
passo("cortado")


# --- a brasa dos olhos e da fresta das portas: o amarelo pintado vira a cor da brasa dos chefes ------------------------------
def pintura_em(p):
    """A cor da textura em cada ponto da peça."""
    im = bpy.data.images[0]; w, h = im.size
    global _PX
    if "_PX" not in globals():
        _PX = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(_PX); _PX = _PX.reshape(h, w, 4)[:, :, :3]
    v = np.empty((len(p.co), 2), np.float32); v[p.f.ravel()] = p.uv.reshape(-1, 2)
    v %= 1.0
    return _PX[np.minimum((v[:, 1] * h).astype(int), h - 1), np.minimum((v[:, 0] * w).astype(int), w - 1)]


def tingir(p, cor, quanto):
    """Mais uma camada de tinta sobre a peça."""
    c0, k0 = p.at["tinta"].astype(float), p.at["cobre"].astype(float); k = np.asarray(quanto, float)
    novo = k + k0 * (1 - k)
    p.at["tinta"] = ((cor * k[:, None] + c0 * (k0 * (1 - k))[:, None]) / np.maximum(novo, 1e-6)[:, None]).astype(np.float32); p.at["cobre"] = novo.astype(np.float32)


def brasa_da_pintura(p, onde, ganho=1.0):
    """O que o modelo pintou de amarelo ou laranja aceso, só em `onde`, na cor da brasa dos chefes."""
    c = pintura_em(p)
    k = onde * suave(c[:, 0] - c[:, 2], .22, .40)
    tingir(p, fogo(np.clip(.28 + .80 * suave(c[:, 1], .25, .75) * ganho, 0, 1)), k)
    return int((k > .5).sum())


# os olhos: a fenda na testa do sino, um pouco mais alta que a do modelo, para se ver de longe
p = pedras["cabeca"]
v = p.co[:, 2] - OLHO[1]; frente_ = p.co[:, 1] < -.005
p.co[:, 2] += np.where(frente_, np.sign(v) * np.minimum(np.abs(v) * .65, .0032) * (1 - suave(np.abs(v), .010, .032)) * (1 - suave(np.abs(p.co[:, 0]), .046, .066)), 0)
v = np.abs(p.co[:, 2] - OLHO[1]) / .0072; u = np.abs(p.co[:, 0] - .0) / OLHO[0]
print("  olhos: %d pontos" % brasa_da_pintura(p, frente_ * (u < 1.05) * (v < 1.12), 1.15))
tingir(p, np.array([.62, .22, .05]), .42 * frente_ * np.exp(-np.clip(np.maximum(u - 1, (v - 1) * .22), 0, 9) / .16) * (p.at["cobre"] < .5))


# --- as portas do peito: duas folhas de bronze soltas, com avesso e a beira acesa ------------------------------------------------
peito = pedras["peito"]
x0, x1, z0, z1 = PORTAL
q = peito.co
vao = peito.fatiar(np.where(q[:, 1] < -.030, np.minimum.reduce([q[:, 0] - x0, x1 - q[:, 0], q[:, 2] - z0, z1 - q[:, 2]]), -.01))
portas, peito = peito.faces(vao), peito.faces(~vao)
do_lado = portas.fatiar(portas.co[:, 0] - MEIO)
BRONZE_FUNDO = np.array([.105, .098, .070])


def folha(p, l):
    p = maior_ilha(p)
    a_, b_ = (MEIO, x1) if l == "d" else (x0, MEIO)
    for k, (lo, hi) in ((0, (a_, b_)), (2, (z0, z1))):
        p.co[:, k] = (p.co[:, k] - (lo + hi) / 2) * (1 - 2 * BATENTE / (hi - lo)) + (lo + hi) / 2
    plano = float(np.median(p.co[:, 1]))
    fresta = np.abs(p.co[:, 0] - MEIO)
    brasa_da_pintura(p, 1 - suave(fresta, .006, .010))
    tingir(p, fogo(.95 - fresta / .0060), 1 - suave(fresta, .0016, .0034))
    v = p.copia(); v.f, v.uv = v.f[:, ::-1], v.uv[:, ::-1]                       # o avesso: a chapa batida, com o relevo ao contrário
    v.co[:, 1] = np.maximum(AVESSO + (plano - p.co[:, 1]) * .55, p.co[:, 1] + .006)
    v.at["cobre"][:] = 0
    luz = np.exp(-np.linalg.norm((v.co - CHAMA) * [1, .4, 1], axis=1) / .085)      # a luz de dentro bate no avesso
    tingir(v, AMBAR * .72, .16 + .62 * luz)
    tingir(v, fogo(.80 - fresta / .006), 1 - suave(fresta, .0022, .0045))
    n = len(p.co); anel = max(p.beiras(), key=len)
    r = p.mais(v)
    frente, tras = r.co[anel], r.co[anel + n]
    no_meio = np.abs(frente[:, 0] - MEIO) < BATENTE + 2e-4
    para_dentro = np.stack([np.where(no_meio, (1 if l == "d" else -1), 0), 0 * no_meio, 0 * no_meio], 1) * .0022   # o sulco aceso da beira do meio
    voltas = []
    for u, k, quente in ((.10, 0, .75), (.24, 1, .50), (.45, 1, .18), (.70, 1, .06), (.84, 0, .10), (1.0, 0, .30)):
        c = np.where(no_meio[:, None], fogo(np.full(len(anel), quente)) * (.55 + .45 * suave(quente, .05, .5)), BRONZE_FUNDO)
        voltas.append((frente * (1 - u) + tras * u + para_dentro * k, c))
    aneis(r, anel, voltas)
    print("  folha %s: %d faces, plano %.4f, relevo %.4f, avesso %.4f a %.4f, contorno %d" % (l, len(p.f), plano, p.co[:, 1].min(), v.co[:, 1].min(), v.co[:, 1].max(), len(anel)))
    return r


pedras["porta_d"], pedras["porta_e"] = folha(portas.faces(do_lado), "d"), folha(portas.faces(~do_lado), "e")


# --- a câmara: blocos de pedra acesos pela brasa do chão -------------------------------------------------------------------------
def blocos(u, v, lu, lv, semente):
    """Fiadas de pedra: quanto cada ponto sobe (0 na junta, 1 na pedra) e um tom por bloco."""
    fila = np.floor(v / lv); u = u + acaso(fila, semente) * lu
    col = np.floor(u / lu)
    beira_ = np.minimum((.5 - np.abs(u / lu % 1 - .5)) * lu, (.5 - np.abs(v / lv % 1 - .5)) * lv)
    return suave(beira_, .0004, .0026), acaso(col, fila, semente)


def iluminada(p, tom, junta_, semente):
    """Pedra da câmara com a luz da brasa: forte perto do chão, morna no alto."""
    d = np.linalg.norm((p - CHAMA) * [1, 1, .62], axis=1)
    g = ruido(p, 70, semente) + .5 * ruido(p, 190, semente + 2)
    pedra = (PEDRA * (.42 + .28 * tom + .13 * g)[:, None]) * (.30 + .70 * junta_)[:, None]
    k = np.clip(1.25 * np.exp(-d / .075) * (.72 + .28 * junta_ + .20 * g), 0, 1)[:, None]
    return np.clip(pedra * (1 - .55 * k) + (AMBAR * (.55 + .45 * k)) * k, 0, 1)


def chapa(p, cor, olha):
    """Peça de uma grade de pontos (n x m x 3), virada para o ponto `olha`."""
    n, m = p.shape[:2]; i = np.arange(n * m).reshape(n, m); q = p.reshape(-1, 3)
    a_, b_, c_, d_ = i[:-1, :-1].ravel(), i[1:, :-1].ravel(), i[1:, 1:].ravel(), i[:-1, 1:].ravel()
    f = np.concatenate([np.stack([a_, b_, c_], 1), np.stack([a_, c_, d_], 1)])
    fora = np.cross(q[f[:, 1]] - q[f[:, 0]], q[f[:, 2]] - q[f[:, 0]])
    if ((olha - q[f].mean(1)) * fora).sum() < 0:
        f = f[:, ::-1]
    r = Peca(np.zeros((0, 3)), np.zeros((0, 3)), np.zeros((0, 3, 2))); r.por(q, f, cor.reshape(-1, 3))
    return r


def camara():
    cx0, cx1, cz0, cz1, fundo = CAMARA; frente, ps = -.0375, .0015
    dentro = np.array([(cx0 + cx1) / 2, 0, (cz0 + cz1) / 2])
    cantos = np.array([(cx0, cz0), (cx1, cz0), (cx1, cz1), (cx0, cz1), (cx0, cz0)], float); normais = np.array([(0, 1), (-1, 0), (0, -1), (1, 0)], float)
    lados_ = []
    for k in range(4):     # chão, lado d, teto, lado e
        a_, b_ = cantos[k], cantos[k + 1]; c = np.linalg.norm(b_ - a_)
        S_, Y_ = np.meshgrid(np.linspace(0, c, int(c / ps) + 1), np.linspace(frente, fundo, int((fundo - frente) / ps) + 1), indexing="ij")
        # nas paredes as fiadas ficam deitadas; no chão e no teto elas correm para o fundo
        jn, tom = blocos(Y_, S_, .046, .034, 3.0 + k) if k % 2 else blocos(S_, Y_, .040, .036, 3.0 + k)
        base = np.stack([a_[0] + (b_ - a_)[0] / c * S_, Y_, a_[1] + (b_ - a_)[1] / c * S_], -1)
        q = base.reshape(-1, 3)
        sobe = .0052 * jn.ravel() * (.55 + .45 * tom.ravel()) + .0012 * ruido(q, 60, 7.0 + k)
        q = q + np.array([normais[k][0], 0, normais[k][1]]) * sobe[:, None]
        lados_.append(chapa(q.reshape(*S_.shape, 3), iluminada(q, tom.ravel(), jn.ravel(), 11.0 + k), dentro))
    X_, Z_ = np.meshgrid(np.linspace(cx0, cx1, int((cx1 - cx0) / ps) + 1), np.linspace(cz0, cz1, int((cz1 - cz0) / ps) + 1), indexing="ij")
    jn, tom = blocos(X_, Z_, .048, .034, 9.0)
    q = np.stack([X_, np.full_like(X_, fundo), Z_], -1).reshape(-1, 3)
    q[:, 1] -= .0055 * jn.ravel() * (.55 + .45 * tom.ravel()) + .0012 * ruido(q, 60, 9.0)
    lados_.append(chapa(q.reshape(*X_.shape, 3), iluminada(q, tom.ravel(), jn.ravel(), 19.0), dentro))
    r = lados_[0]
    for outra in lados_[1:]:
        r = r.mais(outra)
    return r


# a beira do vão continua para dentro até as paredes da câmara
anel = max((b for b in peito.beiras() if (np.abs(peito.co[b][:, 0]) < .085).all() and (peito.co[b][:, 1] < -.03).all()), key=len)
beira_ = peito.co[anel].copy(); fora = np.sign(beira_[:, [0, 2]] - [(x0 + x1) / 2, (z0 + z1) / 2]) * np.stack([np.minimum(beira_[:, 0] - x0, x1 - beira_[:, 0]) < 4e-4, np.minimum(beira_[:, 2] - z0, z1 - beira_[:, 2]) < 4e-4], 1)
voltas = []
for u, sai in ((.10, 0), (.55, 0), (1.0, 0), (1.0, 1)):
    q = beira_.copy(); q[:, 1] = beira_[:, 1] * (1 - u) + (-.0340) * u; q[:, [0, 2]] += fora * .0095 * sai
    voltas.append((q, np.outer(1 + .3 * ruido(q, 80, 4.0), BRONZE_FUNDO * (1.25 - .3 * u))))
fim = aneis(peito, anel, voltas)
print("  batente: %d pontos, y %.4f a %.4f" % (len(anel), beira_[:, 1].min(), beira_[:, 1].max()))
passo("portas e câmara")


# --- a brecha das costas, entre os grampos: a parede arrombada e a brasa lá dentro --------------------------------------------------
def abrir_brecha(p, funda=.034):
    cx, cz, mx, mz = BRECHA
    q = p.co; r = np.full(len(q), 9.0)
    i = np.flatnonzero((q[:, 1] > .085) & (np.abs(q[:, 0] - cx) < mx * 1.6) & (np.abs(q[:, 2] - cz) < mz * 1.9))
    liso = q[i] * [1, 0, 1]; u, w = (q[i, 0] - cx) / mx, (q[i, 2] - cz) / mz
    r[i] = (np.abs(u) ** 2.4 + np.abs(w) ** 2.4) ** (1 / 2.4) + .22 * ruido(liso, 36, 3.0) + .10 * ruido(liso, 120, 5.0)
    p.at["r"] = r.astype(np.float32)
    k = p.fatiar(1 - p.at["r"].astype(float)); p = p.faces(~k); r = p.at.pop("r").astype(float)
    g = np.zeros(len(r)); i = np.flatnonzero(r < 3); g[i] = ruido(p.co[i], 60, 6.0)
    tingir(p, np.array([.27, .095, .035]), .80 * np.exp(-np.clip(r - 1, 0, 9) / (.13 * (1 + .6 * g))))
    anel = max((b for b in p.beiras() if (p.co[b][:, 1] > .08).all() and (np.abs(p.co[b][:, 2] - cz) < mz * 2).all()), key=len)
    b = p.co[anel].copy(); c = b.mean(0); chao = c[1] - funda; voltas = []
    for u, d in [(.0, .05), (.005, .15), (.015, .35), (.03, .6), (.06, .82), (.11, 1.0)] + [(x, 1.0) for x in np.linspace(.145, .975, 38)]:
        q = b * (1 - u) + c * u; q[:, 1] = b[:, 1] * (1 - d) + chao * d
        fr, grao = np.empty(len(q)), np.empty(len(q))
        for i, x in enumerate(q):
            v = Vector(x); torto = noise.noise_vector(v * 46) * .55
            dd, onde = noise.voronoi(v * 72 + torto); d2, _ = noise.voronoi(v * 165 + torto * 1.5)
            fr[i], grao[i] = min(dd[1] - dd[0], .10 + 1.1 * (d2[1] - d2[0])), acaso(*[round(k_, 3) for k_ in onde[0]])
        q[:, 1] += suave(d, .7, 1.0) * (.0062 * suave(fr, .02, .45) + .004 * (grao - .5)) * (1 if u > .12 else .5)
        q[:, [0, 2]] += ((c - b)[:, [0, 2]] * (.05 * ruido(q, 70, 8.0) * suave(d, .1, .5) * (1 - suave(u, .1, .3)))[:, None])
        calor = np.clip(.35 + .85 * suave(u, .0, .55) + .25 * (grao - .5), 0, 1); frincha = 1 - suave(fr, .03, .20)
        crosta = np.array([.105, .062, .045]) * (1 + .8 * grao[:, None]) + np.array([.30, .055, .008]) * (suave(calor + .5 * ruido(q, 55, 14.0), .75, 1.25) * .8)[:, None]
        brasa = crosta + (fogo(np.clip(.36 + .66 * calor * frincha, 0, 1)) - crosta) * suave(frincha * (.55 + .6 * calor), .25, .60)[:, None]
        parede = PEDRA_FUNDA * (1 + .5 * ruido(q, 110, 12.0))[:, None]; parede = parede + (np.array([.80, .27, .05]) - parede) * (.85 * suave(d, .15, 1.0))
        k = suave(d, .75, 1.0) * suave(u, .04, .12)
        voltas.append((q, parede * (1 - k) + brasa * k))
    leque(p, aneis(p, anel, voltas), np.array([c[0], chao, c[2]]), fogo(np.array(.7)))
    print("  brecha: contorno %d, meio %s, fundo em y %.3f" % (len(anel), c.round(4), chao))
    return p


peito = abrir_brecha(peito)
q = peito.co       # a fresta pintada das portas não escorre para a soleira
tingir(peito, BRONZE_FUNDO * 1.5, (np.abs(q[:, 0] - MEIO) < .012) * (q[:, 1] < -.03) * (q[:, 2] < .512) * suave(pintura_em(peito) @ [1, 0, -1], .10, .24))
# a trinca que desce da brecha até o cinto
i = np.flatnonzero((q[:, 1] > .08) & (np.abs(q[:, 0]) < .016) & (q[:, 2] > .498) & (q[:, 2] < .612))
z = q[i, 2]; linha = np.stack([z * 0, z * 0, z], 1)
d = np.abs(q[i, 0] - .0004 - .0011 * ruido(linha, 55, 2.0)); viva = suave(z, .498, .515) * (1 - suave(z, .598, .610)) * (.75 + .5 * ruido(linha, 26, 4.0))
k = np.zeros(len(q)); k[i] = .55 * np.exp(-(d / .0050) ** 2) * viva; tingir(peito, np.array([.42, .15, .045]), np.clip(k, 0, 1))
t = np.zeros(len(q)); t[i] = .92 - d / .0045; k = np.zeros(len(q)); k[i] = (1 - suave(d, .0011, .0024)) * np.clip(viva * 1.6, 0, 1); tingir(peito, fogo(t), k)
passo("brecha")


# --- o miolo dos ombros --------------------------------------------------------------------------------------------------------------
def cantaria(p, jn, tom, semente):
    """Pedra aparelhada com musgo nas juntas. jn: 0 na junta e 1 na pedra; tom: um por pedra. (quanto cada ponto sobe, a cor)"""
    g, g2 = ruido(p, 34, semente), ruido(p, 120, semente + 1)
    c = (PEDRA + (PEDRA_CLARA - PEDRA) * np.clip(.55 + .40 * g + .25 * g2 + .35 * (tom - .5), 0, 1)[:, None]) * (.45 + .55 * jn)[:, None]
    limo = suave(.7 * ruido(p, 26, semente + 5) + .4 * g2 + .35 * (1 - jn), .22, .60)[:, None] * .75
    c = c * (1 - limo) + np.array([.300, .315, .105]) * (1 + .5 * g2)[:, None] * limo
    return -.0035 * (1 - jn) + .0022 * g + .0011 * g2 + .0022 * (tom - .5), np.clip(c, 0, 1)


def cerne(p, sg, semente):
    """O miolo do telhado do ombro: um bloco de pedra inteiro por baixo das telhas, para o lugar em que o arco assenta não aparecer oco
    quando o ombro se mexe."""
    q = p.co * [sg, 1, 1]; (x0, x1), (y0, y1), chao, ps = (.1580, .2715), (-.0420, .1130), .6885, .0040
    alto = np.full((int((x1 - x0) / ps) + 2, int((y1 - y0) / ps) + 2), -1.0)          # a altura das telhas em cada quadradinho...
    i, j = np.round((q[:, 0] - x0) / ps).astype(int), np.round((q[:, 1] - y0) / ps).astype(int)
    k = (i >= 0) & (i < alto.shape[0]) & (j >= 0) & (j < alto.shape[1]) & (q[:, 2] > .755)
    np.maximum.at(alto, (i[k], j[k]), q[k, 2]); falta = alto < 0; alto[falta] = alto[~falta].mean()
    for volta in range(600):                                                             # ...e, no buraco do arco, a dos vizinhos
        m = np.pad(alto, 1, mode="edge"); m = (m[:-2, 1:-1] + m[2:, 1:-1] + m[1:-1, :-2] + m[1:-1, 2:]) / 4
        alto = np.where(falta | (volta > 596), m, alto)
    t = np.linspace(0, 2 * math.pi, 400, endpoint=False); a_, b_, r = (x1 - x0) / 2, (y1 - y0) / 2, .010
    volta = np.stack([np.sign(np.cos(t)) * (a_ - r) + r * np.cos(t), np.sign(np.sin(t)) * (b_ - r) + r * np.sin(t)], 1)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.roll(volta, -1, 0) - volta, axis=1))]); u = np.linspace(0, s[-1], 360, endpoint=False)
    volta = np.stack([np.interp(u, s, np.append(volta[:, e], volta[0, e])) for e in (0, 1)], 1)
    normal = np.roll(volta, -1, 0) - np.roll(volta, 1, 0); normal = unir(np.stack([normal[:, 1], -normal[:, 0], 0 * u], 1))
    perfil = [(e, 0.0, 0) for e in np.linspace(0, 1, 40)] + [(1.0, e, 1) for e in np.linspace(0, 1, 46)[1:]] + [(e, 1.0, 2) for e in np.linspace(1, 0, 22)[1:]]
    P0, fora, jn, tom = [], [], [], []
    for escala, desce, parte in perfil:
        x, y = (x0 + x1) / 2 + volta[:, 0] * escala, (y0 + y1) / 2 + volta[:, 1] * escala
        fx, fy = np.clip((x - x0) / ps, 0, alto.shape[0] - 1.001), np.clip((y - y0) / ps, 0, alto.shape[1] - 1.001); ix, iy = fx.astype(int), fy.astype(int); fx, fy = fx - ix, fy - iy
        topo = (alto[ix, iy] * (1 - fx) + alto[ix + 1, iy] * fx) * (1 - fy) + (alto[ix, iy + 1] * (1 - fx) + alto[ix + 1, iy + 1] * fx) * fy
        topo = topo - .0075 - .005 * suave(escala, .93, 1.0) * (parte == 0) - .005 * (parte > 0)
        z = topo * (1 - desce) + chao * desce
        j_, t_ = blocos(u, z, .050, .036, semente) if parte == 1 else blocos(x + .3, y + .3, .052, .040, semente + 1)
        P0.append(np.stack([x, y, z], 1)); jn.append(j_); tom.append(t_); fora.append(normal if parte == 1 else np.tile([0, 0, 1.0 - parte], (len(u), 1)))
    P0, fora, jn, tom = np.stack(P0), np.stack(fora), np.stack(jn), np.stack(tom)
    sobe, c = cantaria(P0.reshape(-1, 3), jn.ravel(), tom.ravel(), semente)
    r = P0 + fora * sobe.reshape(*jn.shape, 1); c = np.clip(c * 1.55, 0, 1)      # parado ele fica tapado, e a sombra assada o escurece pela metade
    return grade("cerne", (r * [sg, 1, 1])[:, ::sg], c.reshape(*P0.shape)[:, ::sg])


# --- fechar as pedras -----------------------------------------------------------------------------------------------------------------
BRONZE_ESCURO = np.array([.150, .150, .115])
na_porta = lambda m: abs(m[0]) < .03 and m[1] < 0 and .55 < m[2] < .66
pedras["peito"] = bruta(peito, lambda m: None if na_porta(m) else .002 if m[2] < .52 else .006 if m[2] > .74 else .014, 2.0)
p = pedras["placa"]; anel = max(p.beiras(), key=len); b = p.co[anel]; lisa = alinhar(b)
fim = aneis(p, anel, [((b + lisa) / 2 + [0, .003, 0], np.tile(BRONZE_ESCURO, (len(b), 1))), (lisa + [0, .0095, 0], np.tile(BRONZE_ESCURO * .8, (len(b), 1)))])
leque(p, fim, p.co[fim].mean(0), BRONZE_ESCURO * .7)
# por dentro do sino da cabeça, um cone escuro
p = pedras["cabeca"]
R_, T_ = np.meshgrid(np.linspace(0, 1, 40), np.linspace(0, 2 * math.pi, 121), indexing="ij")
q = np.stack([(.090 - .070 * R_ ** .8) * np.cos(T_), .017 + (.090 - .070 * R_ ** .8) * np.sin(T_), .779 + .075 * R_ ** 1.2], -1)
p = p.mais(chapa(q, BRONZE_ESCURO * (1 - .75 * R_[..., None]) * (1 + .2 * ruido(q.reshape(-1, 3), 60, 3.0).reshape(R_.shape)[..., None]), np.array([0, .017, .70])))
t = np.linspace(0, 2 * math.pi, 40, endpoint=False)
c = p.por(np.concatenate([[(0, .017, .854)], np.stack([.0205 * np.cos(t), .017 + .0205 * np.sin(t), 0 * t + .8538], 1)]), np.zeros((0, 3)), BRONZE_ESCURO * .2)
p.por(np.zeros((0, 3)), np.stack([np.full(40, c[0]), np.roll(c[1:], -1), c[1:]], 1))
pedras["cabeca"] = p
print("  boca do sino:", sorted((len(b) for b in p.beiras()), reverse=True)[:8])
cernes = {l: cerne(pedras["ombreira_" + l], sg, 51.0 + sg) for l, sg in LADOS}
for n, p in pedras.items():
    tipo = n.split("_")[0]
    if tipo not in ("peito", "placa", "cabeca", "porta"):
        arco = tipo == "arco"            # a base dele só se vê na morte: mais clara, para a sombra assada não a deixar preta
        bruta(p, {"arco": .002, "pe": .014, "bacia": .022, "ombreira": .012}.get(tipo, .022), 5.0 + PECAS_SEN.index(n), PEDRA * (1.6 if arco else 1.0),
              .10 if arco else .34, .16 if tipo == "ombreira" else 1.0)
pedras["cabeca"].co[:, 2] += SOBE_SINO
passo("pedras fechadas")


# --- o bronze que fica por dentro: pescoço, cintura, eixos e bolas das juntas, o sino velho e a corrente dele ----------------------------
def torno(perfil, semente, frisos=(), forma=None, ferrugem=.45, lados=300, ps=.0016, nome="torno"):
    """Bronze torneado em volta do z. perfil: (raio, altura); frisos: altura de cada anel gasto; forma(x, y, z): entorta a peça pronta."""
    r_, z_ = np.array(perfil, float).T; s = np.concatenate([[0], np.cumsum(np.hypot(np.diff(r_), np.diff(z_)))])
    u = np.linspace(0, s[-1], int(s[-1] / ps)); r_, z_ = np.interp(u, s, r_), np.interp(u, s, z_)
    T, Z = np.meshgrid(np.linspace(0, 2 * math.pi, lados, endpoint=False), z_); R = np.repeat(r_[:, None], lados, 1)
    anel = np.max([np.exp(-((Z - f) / .0034) ** 4) for f in frisos] + [0 * Z], 0) * (R > .8 * r_.max())
    P0 = np.stack([np.cos(T) * R, np.sin(T) * R, Z], -1).reshape(-1, 3)
    sobe = .0026 * anel + .0014 * ruido(P0, 40, semente).reshape(Z.shape) * (R > .001)
    cor = metal(P0, anel.ravel(), np.clip((borrar(anel, 4) - anel) * 2.4, 0, .8).ravel(), semente, ferrugem).reshape(*Z.shape, 3)
    x, y, z = np.cos(T) * (R + sobe), np.sin(T) * (R + sobe), Z
    return grade(nome, np.stack(forma(x, y, z) if forma else (x, y, z), -1), cor)


def cintura(x, y, z):
    """Oval mais chata na frente (por causa das portas); atrás e dos lados a borda sobe por dentro do peito, para o vão não aparecer
    quando ele se inclina."""
    alto = suave(y / .125, -.45, .15) * suave(z, .470, .4960) * (np.hypot(x, y) > .108)
    return x, .010 + y * np.where(y > 0, .088, .062) / .125, z + .034 * alto


def soco():
    """A laje redonda em que o sino da cabeça assenta: cunhas de pedra com musgo na beira."""
    prof = np.array([(0, .752), (.099, .752), (.1015, .756), (.1015, .7785), (.0985, .7815), (0, .7815)]); s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(prof, axis=0), axis=1))])
    u = np.linspace(0, s[-1], int(s[-1] / .0014)); T, U = np.meshgrid(np.linspace(0, 2 * math.pi, 420, endpoint=False), u)
    R, Z = np.interp(U, s, prof[:, 0]), np.interp(U, s, prof[:, 1])
    volta = T / (2 * math.pi) * 11 + .18 * np.sin(T * 3); cunha = np.floor(volta)
    jn = suave(np.minimum((.5 - np.abs(volta % 1 - .5)) * 2 * math.pi * R / 11, np.where(Z > .775, np.abs(R - .058), 9)), .0004, .0026)
    P0 = np.stack([np.cos(T) * R, np.sin(T) * R, Z], -1).reshape(-1, 3)
    sobe, c = cantaria(P0, jn.ravel(), acaso(cunha % 11, 5.0).ravel(), 3.0)
    fora = np.where((np.abs(Z - .767) < .0105)[..., None], np.stack([np.cos(T), np.sin(T), 0 * T], -1), np.stack([0 * T, 0 * T, np.sign(Z - .767)], -1)).reshape(-1, 3)
    p = P0 + fora * sobe[:, None] + [0, .017, 0]
    p[:, 1] = np.where(p[:, 1] < -.060, -.060 + (p[:, 1] + .060) * .12, p[:, 1])       # atrás do frontão ela é reta
    return grade("soco", p.reshape(*T.shape, 3), c.reshape(*T.shape, 3))


def aquecer(o, forca=.7):
    """A luz da brasa do chão da câmara na peça."""
    p = coords(o); k = forca * np.exp(-np.clip(np.linalg.norm(p - CHAMA, axis=1) - .045, 0, 9) / .075)[:, None]
    at = o.data.color_attributes["por_cima"]; c = np.empty(len(p) * 4, np.float32); at.data.foreach_get("color", c); c = c.reshape(-1, 4)
    c[:, :3] = c[:, :3] * (1 + k * (np.array([3.4, 1.35, .50]) - 1)) + linear(AMBAR * .55) * k ** 2 * .45
    at.data.foreach_set("color", c.ravel())
    return o


def torneada(o, lados):
    """Diz com quantos lados a peça de torno fica na malha leve (oficina.menos_aneis)."""
    o["lados"] = lados
    return o


extras = [(camara().objeto("camara", PELE), "peito", 2400)]
BRASAS = ((-.047, .020, .505, .017), (-.022, .044, .507, .020), (.012, .038, .505, .018), (.041, .024, .506, .019), (.060, .050, .502, .013), (-.062, .052, .502, .014), (.002, .010, .502, .012), (.029, .000, .501, .011), (-.030, -.002, .501, .011))
for i, (x, y, z, r) in enumerate(BRASAS):
    o = carvao(Vector((x, y, z + r * .35)), r, 21 + i, 1.0)
    c = coords(o); c[:, 2] = np.maximum(c[:, 2], CAMARA[2] + .0004); por_coords(o, c)      # nada passa para baixo do peito, que se abre quando ele se inclina
    extras.append((o, "peito", 130))
extras.append((torneada(torno([(0, .744), (.054, .746), (.054, .762), (.046, .768), (.046, .800), (.051, .805), (.051, .818), (.040, .826), (0, .828)], 31, (.752, .784, .811), nome="pescoco"), 22), "peito", 420))
extras.append((torneada(soco(), 33), "peito", 800))
# o beiço da boca do sino da cabeça; por dentro ele sobe rente à parede, atrás do furo que ficou onde o sino encostava no frontão
extras.append((torneada(por(torno([(.0790, .7768), (.0856, .7758), (.0878, .7776), (.0878, .7800), (.0862, .7818), (.0808, .7824), (.0784, .7850), (.0761, .7890), (.0744, .7932)],
                         36, (.7788,), ferrugem=.35, nome="beico"), (0, .017, SOBE_SINO)), 40), "cabeca", 720))
extras.append((torneada(torno([(0, .434), (.112, .436), (.125, .444), (.125, .4960), (.114, .4962), (.107, .4955), (0, .4955)], 32, (.449, .462, .487), cintura, nome="cintura"), 36), "ventre", 900))
bx, by, bz, alto = SINO_SEN
o = por(sino(.046, .074, 7.0, cruzes=6, racha=(-math.pi / 2 + .55, .30, .05), lascas=2, ferrugem=.55, lados=260), (bx, by, bz))
extras.append((aquecer(o), "sino", 1500))
argola_ = por(argola(.0085, .0030, 33, .5), (bx, by, bz + .0815), (1, 0, 0))
extras.append((aquecer(juntar([argola_, corrente((bx, by, alto + .004), (bx, by, bz + .088), .0100, .0026, 34)], "elos")), "sino", 420))
extras.append((aquecer(torneada(bola((bx, by, bz - .001), .0125, 35, .6, (1, 1, 1.2)), 12), .9), "sino", 160))
VERDE_OSSO = dict(chapa=np.array([.380, .352, .275]), verde=np.array([.350, .378, .308]))
for i, (l, sg) in enumerate(LADOS):
    extras.append((torneada(cernes[l], 36), "ombreira_" + l, 1000))
    for k, (j, raio, peca, tris) in enumerate((("ombro", .052, "braco_", 260), ("cotovelo", .046, "antebraco_", 260), ("pulso", .044, "mao_", 240), ("quadril", .052, "coxa_", 260), ("joelho", .048, "canela_", 260), ("tornozelo", .046, "pe_", 240))):
        extras.append((torneada(bola(np.array(junta(j, l)) + BOLA_SEN[j], raio, 41 + i * 7 + k, .5, **VERDE_OSSO), 16), peca + l, tris))
    e = torneada(torno([(0, 0), (.036, .001), (.036, .012), (.030, .015), (.030, .090), (0, .091)], 61 + i, (.006, .040, .062), lados=160, nome="eixo"), 14)
    extras.append((por(e, (sg * .112, .010, .668), (sg, 0, 0)), "peito", 160))
passo("bronzes")

TRIS = {"peito": 17000, "cabeca": 6000, "porta": 3600, "arco": 3600, "ombreira": 3800, "braco": 2600, "antebraco": 2900, "mao": 3000, "coxa": 2000, "canela": 3800, "pe": 2700, "bacia": 5500, "placa": 1200}
lista = [(p.objeto(n, PELE), n, TRIS[n.split("_")[0]]) for n, p in pedras.items()] + extras
for o, n, t in lista:
    o["peca"], o["tris"] = PECAS_SEN.index(n), t
print("TOTAL pedido:", sum(t for _, _, t in lista), "em", len(lista), "grupos")
if a.espiar:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(a.espiar)); passo("salvo"); sys.exit()


def peso(c):
    """Quanto cada lugar pede de textura: a cabeça e as portas, que todos olham, mais que o resto."""
    r = np.ones(len(c)); X = np.abs(c[:, 0])
    r[(c[:, 2] > .78) & (X < .10)] = 1.7
    r[(X < .080) & (c[:, 1] < -.035) & (c[:, 2] > .495) & (c[:, 2] < .71)] = 1.8
    return r


assar_corpo([([o], [t]) for o, _, t in lista], a.saida, "col_sentinela", a.cor, a.relevo, a.fresta,
            lambda c: np.clip((c[:, :, 0] - c[:, :, 2] * 2.4 - .35) * 5, 0, 1), marca=[PECAS_SEN.index(n) for _, n, _ in lista], peso=peso)
