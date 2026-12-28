# Carapaçu (chefe): caranguejo blindado com um castelo em ruína nas costas. 12,5 m por unidade do arquivo; anda a 1,7 m/s.
# Três patas por lado; pinça grande na direita dele ("e"), pequena na esquerda ("d"). Casco e castelo são uma pedra só:
# nada ali balança. Soltos, só os olhos nos pedúnculos e o sino do campanário.
# Aqui: o esqueleto e os pesos, placa por placa (cada uma gira inteira, só a emenda estica). Golpes em golpes_carapacu.py.
# As medidas são da malha de corpo_carapacu.py.
M_CARA = 12.5            # metres por unidade
V_CARA = 1.7 / M_CARA

# quadril, joelho, tornozelo e ponta de cada pata; ombro, cotovelo, punho e ponta de cada pinça; dobradiça e ponta do dedo
PATAS_CARA = {
    "pata1_e": [(-.155, -.13, .19), (-.30, -.23, .25), (-.345, -.285, .192), (-.37, -.347, 0)],
    "pata2_e": [(-.17, .045, .195), (-.305, .03, .305), (-.415, .055, .235), (-.463, .105, 0)],
    "pata3_e": [(-.165, .125, .165), (-.238, .268, .23), (-.25, .335, .172), (-.241, .408, 0)],
    "pata1_d": [(.12, -.11, .175), (.242, -.15, .225), (.295, -.187, .175), (.314, -.228, 0)],
    "pata2_d": [(.16, .045, .195), (.339, .03, .228), (.402, .015, .184), (.469, -.004, 0)],
    "pata3_d": [(.135, .17, .185), (.214, .262, .268), (.308, .30, .20), (.339, .349, 0)],
}
PINCAS_CARA = {
    "e": [(-.145, -.11, .235), (-.159, -.214, .245), (-.155, -.305, .205), (.02, -.374, .011)],
    "d": [(.10, -.12, .245), (.164, -.193, .25), (.188, -.244, .202), (.115, -.367, .019)],
}
DEDOS_CARA = {"e": [(-.085, -.30, .19), (.023, -.335, .108)], "d": [(.155, -.28, .185), (.105, -.34, .093)]}
# em volta de que eixo o dedo abre (para dentro e para cima, no plano da pinça)
EIXO_DEDO.update(garra_e=Vector((.28, -.74, .59)), garra_d=Vector((.228, .722, -.595)))
OLHOS_CARA = {"olho_e": [(-.045, -.187, .292), (-.057, -.212, .345)], "olho_d": [(-.001, -.187, .292), (.018, -.212, .345)]}
SINO_CARA = (.068, .110, .838)
TORRE_CARA = (.068, .110)   # eixo da torre alta
Z_TORRE_B = .60             # daqui para cima, perto do eixo, é a torre alta
MIOLO_CARA = .05            # a faixa do alto da textura (MIOLO em corpo_carapacu.py)
PUNHO_CARA = {"e": ((-.155, -.305, .205), .040), "d": ((.189, -.238, .196), .037)}   # carne no encaixe do punho: meio e raio (o que cabe na casca)


def rig_carapacu_novo(m, g):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, 0.02, 0.2), "cauda": (0, 0.02, 0.34), "pai": "raiz"},
        {"nome": "torre_a", "cabeca": (0.02, 0.08, 0.34), "cauda": (0.06, 0.11, 0.6), "pai": "corpo"},
        {"nome": "torre_b", "cabeca": (*TORRE_CARA, 0.6), "cauda": (*TORRE_CARA, 0.8), "pai": "torre_a"},
        {"nome": "sino", "cabeca": SINO_CARA, "cauda": (SINO_CARA[0], SINO_CARA[1], SINO_CARA[2] - 0.09), "pai": "torre_b"},
        {"nome": "cabeca", "cabeca": (-0.02, -0.11, 0.24), "cauda": (-0.02, -0.21, 0.24), "pai": "corpo"},
    ]
    ossos += [{"nome": n, "cabeca": a, "cauda": b, "pai": "cabeca"} for n, (a, b) in OLHOS_CARA.items()]
    for l, pts in PINCAS_CARA.items():
        ossos += cadeia(f"garra_{l}", [Vector(p) for p in pts], "corpo")
        ossos.append({"nome": f"garra_{l}_dedo", "cabeca": DEDOS_CARA[l][0], "cauda": DEDOS_CARA[l][1], "pai": f"garra_{l}_c"})
    for n, pts in PATAS_CARA.items():
        ossos += cadeia(n, [Vector(p) for p in pts], "corpo")
    return criar_armadura(ossos)


def _aneis(a, b, raio, onde, voltas=8):
    """Sementes em volta do osso a-b, na casca da placa."""
    a, b = Vector(a), Vector(b)
    d = (b - a).normalized()
    u = d.orthogonal().normalized()
    v = d.cross(u)
    return [tuple(a.lerp(b, k) + (u * math.cos(TAU * i / voltas) + v * math.sin(TAU * i / voltas)) * raio) for k in onde for i in range(voltas)]


def sementes_carapacu():
    s = {}
    for n, (h, k, t, p) in PATAS_CARA.items():
        s[n + "_a"] = _aneis(h, k, 0.03, (0.35, 0.55, 0.75))
        s[n + "_b"] = _aneis(k, t, 0.035, (0.35, 0.6))
        s[n + "_c"] = _aneis(t, p, 0.035, (0.3, 0.55, 0.75)) + [p]
    for l, (o, c, p, t) in PINCAS_CARA.items():
        n = f"garra_{l}"
        s[n + "_a"] = _aneis(o, c, 0.045, (0.35, 0.55, 0.8))
        s[n + "_b"] = _aneis(c, p, 0.055, (0.4, 0.6))
    # a palma e o dedo de cada pinça: vistos a olho na malha
    s["garra_e_c"] = [(-.17, -.36, .17), (-.1, -.41, .12), (-.05, -.41, .06), (.0, -.385, .025), (-.02, -.39, .05), (-.15, -.36, .1), (-.11, -.34, .07), (-.06, -.33, .04), (-.19, -.33, .15), (-.1, -.38, .22), (.02, -.374, .011)]
    s["garra_e_dedo"] = [(-.06, -.31, .2), (-.03, -.31, .17), (.0, -.32, .13), (.02, -.335, .11), (-.05, -.29, .16), (-.03, -.33, .15), (-.01, -.33, .1)]
    s["garra_d_c"] = [(.2, -.31, .17), (.2, -.33, .12), (.17, -.36, .07), (.14, -.37, .04), (.115, -.367, .019), (.18, -.34, .17), (.17, -.28, .1), (.19, -.35, .1)]
    s["garra_d_dedo"] = [(.13, -.3, .16), (.115, -.32, .13), (.105, -.34, .095), (.14, -.28, .17), (.12, -.3, .12)]
    s["corpo"] = [(0, 0, .18), (.08, .02, .17), (-.08, .02, .18), (0, .12, .18), (0, -.08, .18), (0, -.15, .36), (.08, -.14, .34), (-.1, -.14, .34), (.17, -.1, .31), (-.18, -.1, .31),
                  (.2, .05, .27), (-.2, .05, .28), (.12, .2, .27), (-.1, .22, .25), (0, .25, .28), (0, -.13, .19), (.05, -.12, .18), (-.06, -.12, .18), (-.02, -.18, .325), (.1, -.16, .29), (-.14, -.16, .29)]
    s["cabeca"] = [(-.035, -.21, .23), (-.005, -.21, .23), (-.02, -.21, .19), (-.045, -.2, .2), (.005, -.2, .2), (-.02, -.2, .26), (-.06, -.19, .26), (.02, -.19, .26)]
    for n, (a, b) in OLHOS_CARA.items():
        s[n] = _aneis(a, b, .008, (.3, .6, .9), 5) + [b]
    s["sino"] = [(SINO_CARA[0] + .035 * math.cos(a), SINO_CARA[1] + .035 * math.sin(a), SINO_CARA[2] - z) for z in (.03, .055, .08) for a in (0, 1.5, 3, 4.5)]
    s["castelo"] = _aneis((*TORRE_CARA, .5), (*TORRE_CARA, .78), .085, (0, .3, .6, .95)) + _aneis((0, .12, .37), (0, .12, .6), .11, (0, .3, .6)) + \
        [(TORRE_CARA[0] + x, TORRE_CARA[1], z) for x in (-.085, .085) for z in (.72, .78, .81)] + [(TORRE_CARA[0] + x, TORRE_CARA[1], .848) for x in (-.07, 0, .07)]
    return s


def _ate_osso(p, a, b):
    """Distância de p ao segmento a-b e em que ponto dele (0 a 1)."""
    a, b = Vector(a), Vector(b)
    k = max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared))
    return (a + (b - a) * k - p).length, k


def _cabe(peca, p):
    """A peça pode ter uma face aqui? A coxa não sobe pela saia do casco, nem a cara escorre para as pinças."""
    if peca.startswith("pata") and peca.endswith("_a"):
        d, k = _ate_osso(p, *PATAS_CARA[peca[:-2]][:2])
        return d < 0.05 and k > 0.02
    if peca.endswith("_a") and peca.startswith("garra"):
        d, k = _ate_osso(p, *PINCAS_CARA[peca[6]][:2])
        coxa = _ate_osso(p, *PATAS_CARA["pata1_" + peca[6]][:2])[0]
        return d < 0.065 and p.z < .305 and d < coxa * 1.4
    if peca == "cabeca":
        return abs(p.x + .02) < .066 and p.z > .15 and _ate_osso(p, *DEDOS_CARA["e"])[0] > .05
    if peca.startswith("olho"):
        return _ate_osso(p, *OLHOS_CARA[peca])[0] < .02
    if peca in ("corpo", "castelo"):
        for l in "de":
            o, c, p_, _ = PINCAS_CARA[l]
            d, k = _ate_osso(p, o, c)
            if (k > .35 and d < .045) or _ate_osso(p, c, p_)[0] < .05:
                return False
        return p.z > .13
    return True


def acertar_pecas(m, dono):
    """Face numa peça que não cabe ali passa para a vizinha que cabe, de fora para dentro."""
    de, _ = _soldados(m)
    viz, por_aresta = [[] for _ in dono], {}
    for k, f in enumerate(m.data.polygons):
        vs = [de[i] for i in f.vertices]
        for a, b in zip(vs, vs[1:] + vs[:1]):
            por_aresta.setdefault((min(a, b), max(a, b)), []).append(k)
    for fs in por_aresta.values():
        for i in fs:
            viz[i] += [j for j in fs if j != i]
    meio = [f.center.copy() for f in m.data.polygons]
    eixo = Vector((*SINO_CARA[:2], 0))
    dono = list(dono)
    for i, p in enumerate(meio):  # o sino é o que pende por dentro do arco
        if SINO_CARA[2] - .1 < p.z < SINO_CARA[2] - .006 and (Vector((p.x, p.y, 0)) - eixo).length < (.036 if p.z > SINO_CARA[2] - .05 else .053):
            dono[i] = "sino"
    fora = {i for i, n in enumerate(dono) if not _cabe(n, meio[i])}
    while fora:
        novo = {}
        for i in fora:
            votos = {}
            for j in viz[i]:
                if j not in fora and _cabe(dono[j], meio[i]):
                    votos[dono[j]] = votos.get(dono[j], 0) + 1
            if votos:
                novo[i] = max(sorted(votos), key=votos.get)
        if not novo:
            break
        for i, n in novo.items():
            dono[i] = n
        fora -= set(novo)
    # ilha de poucas faces no meio de outra placa: é da placa em volta
    visto = [False] * len(dono)
    for i in range(len(dono)):
        if visto[i]:
            continue
        ilha, fila = [], [i]
        visto[i] = True
        while fila:
            a = fila.pop()
            ilha.append(a)
            for b in viz[a]:
                if not visto[b] and dono[b] == dono[i]:
                    visto[b] = True
                    fila.append(b)
        if len(ilha) < 60:
            votos = {}
            for a in ilha:
                for b in viz[a]:
                    if dono[b] != dono[a]:
                        votos[dono[b]] = votos.get(dono[b], 0) + 1
            if votos:
                for a in ilha:
                    dono[a] = max(sorted(votos), key=votos.get)
    return dono


def _castelo_ou_casco(p):
    """Tudo pedra: quem está no alto obedece à torre alta, o resto ao castelo; nenhum dos dois se mexe sozinho."""
    if p.z > Z_TORRE_B and math.hypot(p.x - TORRE_CARA[0], p.y - TORRE_CARA[1]) < .14:
        return {"torre_b": 1.0}
    return {"torre_a": 1.0}


def pesos_carapacu(m, arm):
    s = sementes_carapacu()
    ossos = {n: (lambda p, n=n: {n: 1.0}) for n in s}
    ossos["castelo"] = _castelo_ou_casco
    vizinhas = {("cabeca", "corpo"), ("olho_e", "cabeca"), ("olho_d", "cabeca"), ("olho_e", "corpo"), ("olho_d", "corpo"), ("castelo", "corpo")}
    for n in [*PATAS_CARA, "garra_e", "garra_d"]:
        vizinhas |= {(n + "_a", "corpo"), (n + "_b", n + "_a")}
    vizinhas |= {(n + "_c", n + "_b") for n in PATAS_CARA}

    def soltar(a, b, p):  # palma e dedo de cada pinça giram inteiros, encaixados: presos, a casca virava uma membrana esticada
        return (a, b) not in vizinhas and (b, a) not in vizinhas

    def miolo(centro, pecas):  # entre as placas das pinças aparece a carne escura das juntas
        return (0.0, 1.0 - MIOLO_CARA + 0.004, 1.0, 0.998) if any(n.startswith("garra") for n in pecas) else None
    pesar_por_peca(m, s, ossos, vinco=18.0, alisa=1, soltar=soltar, acerta=acertar_pecas, miolo=miolo)
    for l, (meio, raio) in PUNHO_CARA.items():
        _encaixe(m, Vector(PINCAS_CARA[l][1]), Vector(meio), raio, f"garra_{l}_b")


def _encaixe(m, de, centro, raio, osso):
    """Bola de carne no eixo do punho: a palma gira em volta dela, e o vão que abre atrás mostra carne, não um buraco."""
    eixo = (centro - de).normalized()
    u = eixo.orthogonal().normalized()
    w = eixo.cross(u)
    bm = bmesh.new()
    bm.from_mesh(m.data)
    uv, pesos, g = bm.loops.layers.uv.active, bm.verts.layers.deform.verify(), m.vertex_groups[osso].index
    v0, v1, em_volta, filas = 1.0 - MIOLO_CARA + .004, .998, 22, 12
    pontos = []
    for i in range(filas + 1):
        a = math.pi * i / filas
        linha = []
        for k in range(em_volta):
            d = eixo * math.cos(a) + (u * math.cos(TAU * k / em_volta) + w * math.sin(TAU * k / em_volta)) * math.sin(a)
            v = bm.verts.new(centro + d * raio * (1 + .09 * noise.noise(d * 3.1 + centro * 40)))
            v[pesos][g] = 1.0
            linha.append(v)
        pontos.append(linha)
    de_u = .12 if osso.startswith("garra_e") else .55
    for i in range(filas):
        for k in range(em_volta):
            cantos = [(i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)]
            f = bm.faces.new([pontos[a][b % em_volta] for a, b in cantos])
            f.smooth = True
            for l, (a, b) in zip(f.loops, cantos):  # a altura vai e volta na faixa, sem emenda no meio da bola
                l[uv].uv = (de_u + b / em_volta * TAU * raio * DENSIDADE_MIOLO, v0 + (v1 - v0) * (1 - abs(a / filas * 2 - 1)))
    bm.to_mesh(m.data)
    bm.free()
    m.data.update()


CRIATURAS["col_carapacu"]["rig"] = rig_carapacu_novo
CRIATURAS["col_carapacu"]["pesos"] = pesos_carapacu
