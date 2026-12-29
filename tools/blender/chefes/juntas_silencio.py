# Medidas do Silêncio (chefe), usadas pelo corpo (corpo_silencio.py) e pelo esqueleto (rig_silencio.py).
# O dragão veio de quatro patas, com a cabeça virada para o lado e a cauda atravessada. Aqui: onde está cada junta nesse modelo,
# quanto cada osso gira para ele ficar em pé no ar (pose do chefe, que é o repouso do esqueleto) e as contas dos pesos.
# Unidade do modelo (19,6 m); +x é o lado "d", -y a frente, z o alto.
import numpy as np

FILA_TRONCO = [("quadril", (.0, .012, .232)), ("coluna", (.0, -.035, .252)), ("peito", (.0, -.086, .275)), ("pescoco_a", (.0, -.136, .322)),
               ("pescoco_b", (-.014, -.150, .351)), ("pescoco_c", (-.012, -.157, .380)), ("cabeca", (-.008, -.166, .410))]
CAUDA = [(.004, .050, .213), (.0253, .0944, .1796), (.062, .135, .1454), (.108, .164, .118), (.163, .185, .105), (.228, .198, .097), (.298, .2005, .0905), (.368, .199, .078), (.461, .195, .0)]
BRACO = {"d": [(.055, -.140, .300), (.058, -.154, .233), (.0705, -.178, .172), (.071, -.190, .137), (.0715, -.196, .1005)],
         "e": [(-.058, -.146, .305), (-.0505, -.150, .242), (-.0352, -.1745, .185), (-.0215, -.180, .148), (-.014, -.172, .1155)]}
PERNA = {"d": [(.045, .012, .212), (.053, .002, .158), (.0643, .0455, .131), (.0800, .0575, .072), (.0946, .0564, .0228)],
         "e": [(-.045, .012, .212), (-.049, .002, .158), (-.0557, .0460, .136), (-.0720, .0650, .078), (-.0830, .0713, .0363)]}
ASA = {
    "d": {"ombro": (.052, -.120, .322), "cotovelo": (.167, -.081, .353), "punho": (.213, -.094, .442), "no": (.236, -.101, .467),
          "dedo1": [(.285, -.101, .483), (.400, -.097, .466), (.447, -.101, .434)], "dedo2": [(.275, -.099, .449), (.380, -.085, .378), (.460, -.073, .305), (.488, -.071, .242)],
          "dedo3": [(.230, -.089, .420), (.265, -.082, .345), (.296, -.078, .260), (.291, -.076, .204)], "dedo4": [(.168, -.082, .345), (.168, -.075, .270), (.162, -.072, .232)],
          "flanco": [(.105, -.098, .328), (.095, -.092, .290), (.081, -.093, .250)]},
    "e": {"ombro": (-.052, -.120, .322), "cotovelo": (-.167, -.081, .353), "punho": (-.213, -.092, .445), "no": (-.237, -.099, .467),
          "dedo1": [(-.290, -.101, .488), (-.400, -.097, .470), (-.449, -.096, .428)], "dedo2": [(-.280, -.099, .452), (-.380, -.084, .390), (-.460, -.068, .340), (-.487, -.061, .280)],
          "dedo3": [(-.232, -.088, .420), (-.268, -.082, .350), (-.297, -.079, .260), (-.284, -.076, .195)], "dedo4": [(-.170, -.081, .340), (-.172, -.076, .270), (-.164, -.073, .228)],
          "flanco": [(-.125, -.090, .320), (-.100, -.097, .290), (-.087, -.098, .247)]}}
# quanto cada parte cresce, sempre em volta da junta de onde ela sai: (ossos, junta, vezes), do tronco para as pontas
CRESCE = [(("peito",), "peito", 1.10), (("ombro_asa_%s", "asa_%s_a", "asa_%s_b", "punho_%s", "dedo1_%s_a", "dedo1_%s_b", "dedo2_%s_a", "dedo2_%s_b", "dedo3_%s_a", "dedo3_%s_b", "dedo4_%s", "vela1_%s", "vela2_%s", "vela3_%s"), "ombro_asa_%s", 1.20),
          (("braco_%s_a", "braco_%s_b", "mao_%s", "dedos_%s"), "braco_%s_a", 1.16), (("mao_%s", "dedos_%s"), "mao_%s", 1.18), (("perna_%s_c", "pe_%s"), "perna_%s_c", 1.08), (("pe_%s",), "pe_%s", 1.12)]
# a cabeça feita à parte: o modelo dela, já endireitado, cresce, inclina e assenta no alto do pescoço; onde a boca dobra e a ponta do queixo
CABECA_SIL = {"giro": -6, "pivo": np.array((0, .285, -.115)), "vezes": .25, "leva": np.array((0, -.004, .004))}
COLAR_SIL, BOCA_SINO = np.array((0, -.1023, .4655)), np.array((0, -.1431, .3663))   # de onde a corrente do sino pende, no colar, e a boca dele (pose do chefe)
DOBRA_BOCA, PONTA_QUEIXO = np.array((0, -.020, -.070)), np.array((0, -.150, -.236))
LADOS_SIL = (("d", 1), ("e", -1))


def ossos_silencio():
    """[(osso, pai, cabeça, cauda)] na pose em que o modelo veio, do pai para o filho."""
    r = []
    pai = "raiz"
    for (n, a), (_, b) in zip(FILA_TRONCO, FILA_TRONCO[1:]):
        r.append((n, pai, a, b)); pai = n
    r.append(("cabeca", pai, FILA_TRONCO[-1][1], (.045, -.215, .400)))
    r.append(("queixo", "cabeca", FILA_TRONCO[-1][1], (.045, -.215, .400)))
    r.append(("sino", "peito", (.0, -.197, .318), (.0, -.205, .285)))
    pai = "quadril"
    for i, s in enumerate("abcdefgh"):
        r.append(("cauda_" + s, pai, CAUDA[i], CAUDA[i + 1])); pai = "cauda_" + s
    for l, _ in LADOS_SIL:
        for pts, nomes, pai in ((BRACO[l], ("braco_%s_a", "braco_%s_b", "mao_%s", "dedos_%s"), "peito"), (PERNA[l], ("perna_%s_a", "perna_%s_b", "perna_%s_c", "pe_%s"), "quadril")):
            for n, a, b in zip(nomes, pts, pts[1:]):
                r.append((n % l, pai, a, b)); pai = n % l
        A = ASA[l]
        meio = lambda p, q, k=.5: tuple(np.array(p) * (1 - k) + np.array(q) * k)
        r += [("ombro_asa_" + l, "peito", A["ombro"], meio(A["ombro"], A["cotovelo"], .22)), ("flanco_" + l, "peito", A["flanco"][0], A["flanco"][2]),
              ("asa_%s_a" % l, "ombro_asa_" + l, meio(A["ombro"], A["cotovelo"], .22), A["cotovelo"]), ("asa_%s_b" % l, "asa_%s_a" % l, A["cotovelo"], A["punho"]),
              ("punho_" + l, "asa_%s_b" % l, A["punho"], A["no"]),
              ("dedo1_%s_a" % l, "punho_" + l, A["no"], A["dedo1"][1]), ("dedo1_%s_b" % l, "dedo1_%s_a" % l, A["dedo1"][1], A["dedo1"][2]),
              ("dedo2_%s_a" % l, "punho_" + l, A["no"], A["dedo2"][1]), ("dedo2_%s_b" % l, "dedo2_%s_a" % l, A["dedo2"][1], A["dedo2"][3]),
              ("dedo3_%s_a" % l, "punho_" + l, A["punho"], A["dedo3"][1]), ("dedo3_%s_b" % l, "dedo3_%s_a" % l, A["dedo3"][1], A["dedo3"][3]),
              ("dedo4_" + l, "asa_%s_a" % l, A["cotovelo"], A["dedo4"][2])]
        for k, a, b, pai in (("1", "dedo1", "dedo2", "dedo2_%s_a"), ("2", "dedo2", "dedo3", "dedo3_%s_a"), ("3", "dedo3", "dedo4", "asa_%s_b")):
            topo = A["no"] if k != "3" else meio(A["punho"], A["cotovelo"])
            fundo = meio(A[a][1] if k == "1" else A[a][2], A[b][2])
            r.append(("vela%s_%s" % (k, l), pai % l, meio(topo, fundo, .35), fundo))
    return r


# ---------------------------------------------------------------- contas de pose
def giro(*eixos):
    """giro(("x", graus), ("z", graus), ...): o primeiro é aplicado primeiro."""
    R = np.eye(3)
    for e, g in eixos:
        c, s = np.cos(np.radians(g)), np.sin(np.radians(g))
        R = np.array({"x": ((1, 0, 0), (0, c, -s), (0, s, c)), "y": ((c, 0, s), (0, 1, 0), (-s, 0, c)), "z": ((c, -s, 0), (s, c, 0), (0, 0, 1))}[e]) @ R
    return R


def apontar(d, base, rumo):
    """O giro `base`, corrigido pelo caminho mais curto para a direção d do osso apontar para `rumo`."""
    d, r = base @ np.asarray(d, float), np.asarray(rumo, float)
    d, r = d / np.linalg.norm(d), r / np.linalg.norm(r)
    v, c = np.cross(d, r), d @ r
    K = np.array(((0, -v[2], v[1]), (v[2], 0, -v[0]), (-v[1], v[0], 0)))
    return (np.eye(3) + K + K @ K / (1 + c)) @ base


# osso, quanto ele acompanha o tronco (graus) e para onde aponta na pose do chefe (lado "d")
MEMBROS = {"braco": (("braco_%s_a", -14, (.40, -.10, -.91)), ("braco_%s_b", -44, (.16, -.72, -.62)), ("mao_%s", -34, (.02, -.66, -.75)), ("dedos_%s", -30, (-.04, -.42, -.90))),
           "perna": (("perna_%s_a", -34, (.22, -.62, -.75)), ("perna_%s_b", -26, (.16, .46, -.87)), ("perna_%s_c", -26, (.14, -.22, -.97)), ("pe_%s", -4, (.12, .02, -.99)))}


def pose_do_chefe():
    """{osso: giro em relação ao modelo que veio}: em pé no ar, de frente, braços soltos à frente e cauda para trás."""
    P = {"quadril": giro(("x", -46)), "coluna": giro(("x", -42)), "peito": giro(("x", -36)), "sino": giro(("x", -10)),
         "cabeca": giro(("z", -46), ("x", 8))}
    for n, base, rumo in (("pescoco_a", (-8, -24), (.0, -.10, 1)), ("pescoco_b", (-22, -8), (.0, -.34, 1)), ("pescoco_c", (-36, 8), (.0, -.66, 1))):
        i = [o for o, _ in FILA_TRONCO].index(n)
        P[n] = apontar(np.subtract(FILA_TRONCO[i + 1][1], FILA_TRONCO[i][1]), giro(("z", base[0]), ("x", base[1])), rumo)
    desce = (-52, -60, -50, -30, -10, 6, 18, 30)
    for i, s in enumerate("abcdefgh"):
        d = np.subtract(CAUDA[i + 1], CAUDA[i])
        P["cauda_" + s] = giro(("z", 90 - np.degrees(np.arctan2(d[1], d[0]))), ("x", desce[i] - np.degrees(np.arctan2(d[2], np.hypot(d[0], d[1])))))
    for l, sg in LADOS_SIL:
        for pts, membro in ((BRACO[l], MEMBROS["braco"]), (PERNA[l], MEMBROS["perna"])):
            for a, b, (n, base, rumo) in zip(pts, pts[1:], membro):
                P[n % l] = apontar(np.subtract(b, a), giro(("x", base)), np.multiply(rumo, (sg, 1, 1)))
        concha = lambda g: giro(("x", -12), ("z", -sg * g))
        P["flanco_" + l] = giro(("x", -24))
        P["ombro_asa_" + l] = concha(-6)
        for n, g in (("asa_%s_a", -8), ("asa_%s_b", 0), ("punho_%s", 6), ("dedo1_%s_a", 9), ("dedo1_%s_b", 18), ("dedo2_%s_a", 8), ("dedo2_%s_b", 16), ("dedo3_%s_a", 4), ("dedo3_%s_b", 8), ("dedo4_%s", -4),
                     ("vela1_%s", 12), ("vela2_%s", 8), ("vela3_%s", 1)):
            P[n % l] = concha(g)
    return P


CHAO_SIL = np.array((.0, -.010, .050))   # para onde vai o meio do quadril em x e y, e a altura da ponta da garra do pé mais baixa


def crescer_partes(p, W, nomes):
    """Cresce as partes de CRESCE. p: pontos (n, 3) no modelo que veio; W: pesos deles, uma coluna por osso de `nomes`."""
    onde = {n: np.array(a, float) for n, _, a, _ in ossos_silencio()}
    p = np.array(p, float)
    for grupo, junta, k in CRESCE:
        for l in ("d", "e") if "%s" in junta else ("",):
            ns = [n % l if l else n for n in grupo]
            pivo = onde[junta % l if l else junta]
            w = W[:, [nomes.index(n) for n in ns]].sum(1)
            p += (p - pivo) * (w * (k - 1))[:, None]
            for n in onde:   # a junta de quem cresce anda junto (a do próprio pivô fica)
                if n in ns:
                    onde[n] = pivo + (onde[n] - pivo) * k
    return p


def ossos_crescidos():
    o = ossos_silencio()
    nomes = [n for n, *_ in o]
    ini, fim = np.array([a for *_, a, _ in o], float), np.array([b for *_, b in o], float)
    W = np.eye(len(o))
    pai = [nomes.index(p) if p in nomes else i for i, (_, p, *_x) in enumerate(o)]
    # a cabeça do osso é do pai; a ponta é dele
    return [(n, p, a, b) for (n, p, *_), a, b in zip(o, crescer_partes(ini, W[pai], nomes), crescer_partes(fim, W, nomes))]


def repouso_silencio():
    """{osso: (giro 3x3, cabeça antes, cabeça depois)} e [(osso, pai, cabeça, cauda)] já na pose do chefe."""
    P = pose_do_chefe()
    T, ossos = {}, []
    P["queixo"] = P["cabeca"]
    for n, pai, a, b in ossos_crescidos():
        a, b = np.array(a, float), np.array(b, float)
        onde = a.copy() if pai == "raiz" else T[pai][0] @ (a - T[pai][1]) + T[pai][2]
        T[n] = (P[n], a, onde)
        ossos.append((n, pai, onde, P[n] @ (b - a) + onde))
    pes = min(o[3][2] for o in ossos if o[0].startswith("pe_"))
    leva = np.array((0 - T["quadril"][2][0], CHAO_SIL[1] - T["coluna"][2][1], CHAO_SIL[2] - pes))
    T = {n: (R, a, b + leva) for n, (R, a, b) in T.items()}
    ossos = [(n, p, a + leva, b + leva) for n, p, a, b in ossos]
    j = T["cabeca"][2]
    novo = {"cabeca": (j, na_cabeca((0, -.190, -.170), j)), "queixo": (na_cabeca(DOBRA_BOCA, j), na_cabeca(PONTA_QUEIXO, j)), "sino": (COLAR_SIL, BOCA_SINO)}
    return T, [(n, p, *novo.get(n, (a, b))) for n, p, a, b in ossos]


def na_cabeca(v, junta):
    """Um ponto do modelo da cabeça, na pose do chefe. junta: onde está a junta da cabeça."""
    C = CABECA_SIL
    return (np.asarray(v) - C["pivo"]) * C["vezes"] @ giro(("x", C["giro"])).T + junta + C["leva"]


def quaternio(R):
    """(w, x, y, z) de uma matriz de giro."""
    K = np.array(((R[0, 0] - R[1, 1] - R[2, 2], 0, 0, 0), (R[1, 0] + R[0, 1], R[1, 1] - R[0, 0] - R[2, 2], 0, 0), (R[2, 0] + R[0, 2], R[2, 1] + R[1, 2], R[2, 2] - R[0, 0] - R[1, 1], 0),
                  (R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1], R.trace()))) / 3
    x, y, z, w = np.linalg.eigh(K, UPLO="L")[1][:, -1]
    return np.array((w, x, y, z))


def vezes(a, b):
    w, x, y, z = np.moveaxis(np.asarray(a), -1, 0); s, t, u, v = np.moveaxis(np.asarray(b), -1, 0)
    return np.stack([w * s - x * t - y * u - z * v, w * t + x * s + y * v - z * u, w * u - x * v + y * s + z * t, w * v + x * u - y * t + z * s], -1)


def por_na_pose(p, W, T, nomes, bloco=200000):
    """Leva os pontos p com os pesos W (pontos x ossos) para a pose T, por quatérnio duplo: a junta dobra sem murchar.
    Devolve os pontos e o giro (quatérnio) de cada um."""
    Q = np.array([quaternio(T[n][0]) for n in nomes])
    t = np.array([T[n][2] - T[n][0] @ T[n][1] for n in nomes])
    D = .5 * vezes(np.c_[np.zeros(len(t)), t], Q)
    sinal = np.sign(Q @ Q.T); sinal[sinal == 0] = 1
    fora, giros = np.empty_like(p), np.empty((len(p), 4))
    for i in range(0, len(p), bloco):
        w = W[i:i + bloco].astype(float); w = w * sinal[w.argmax(1)]
        r, d = w @ Q, w @ D
        k = np.linalg.norm(r, axis=1, keepdims=True); r /= k; d /= k
        x = p[i:i + bloco]; v = r[:, 1:]
        gira = x + 2 * np.cross(v, np.cross(v, x) + r[:, :1] * x)
        fora[i:i + bloco] = gira + 2 * (r[:, :1] * d[:, 1:] - d[:, :1] * v + np.cross(v, d[:, 1:]))
        giros[i:i + bloco] = r
    return fora, giros


def girar(q, v):
    return v + 2 * np.cross(q[:, 1:], np.cross(q[:, 1:], v) + q[:, :1] * v)
