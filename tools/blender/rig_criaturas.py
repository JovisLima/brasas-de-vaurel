# Esqueletos de cada criatura do Tripo. Cada função monta os ossos de um modelo já importado
# (rig_lib.importar) e devolve a armadura. As animações ficam em anim_criaturas.py.
#
# Convenção dos nomes: lado _e (esquerda do bicho, x < 0... olhando de frente fica à direita da foto)
# e _d; membros numerados da frente para trás; segmentos _a (perto do corpo) até a ponta.
from mathutils import Vector


def membro(g, ponta, comp, segs, banda=0.02, quebra=2.4, raiz=None):
    """Traça o membro a partir da ponta e devolve os pontos do corpo para a ponta."""
    pts, _ = g.tracar(Vector(ponta), comp, banda=banda, quebra=quebra)
    pts = list(reversed(pts))
    if raiz is not None:
        pts = [Vector(raiz)] + pts
    return reamostrar(pts, segs)


def ponto(m, x, z, r=0.04, y=None):
    """Ponto (x, y, z) no miolo da malha: y é o meio dos vértices perto de (x, z) se não for dado."""
    if y is None:
        ys = [v.co.y for v in m.data.vertices if abs(v.co.x - x) < r and abs(v.co.z - z) < r]
        y = (min(ys) + max(ys)) / 2 if ys else 0.0
    return Vector((x, y, z))


def rig_bipede(m, L, extras=()):
    """Bípede pelos marcos L (x, z) do lado x > 0; o outro lado é espelhado.
    L: quadril_z, peito_z, pescoco_z, topo_z, perna_x, joelho_z, tornozelo_z, ombro (x, z),
    cotovelo (x, z), pulso (x, z), mao (x, z), e opcionais joelho_x, pe_x, pe_frente (y do bico do pé)
    e so_e (marcos que mudam no lado x < 0).
    extras: ossos a mais (dicts de criar_armadura) com pai num osso daqui."""
    q = L["quadril_z"]
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": ponto(m, 0, q - 0.03), "cauda": ponto(m, 0, q + 0.05), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, q + 0.05), "cauda": ponto(m, 0, L["peito_z"]), "pai": "quadril", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, L["peito_z"]), "cauda": ponto(m, 0, L["pescoco_z"]), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, L["pescoco_z"]), "cauda": ponto(m, 0, L["topo_z"]), "pai": "peito", "liga": True},
    ]
    ambos = L
    for lado, sg in (("d", 1), ("e", -1)):
        L = {**ambos, **ambos.get("so_e", {})} if lado == "e" else ambos
        px = L["perna_x"]
        kx = L.get("joelho_x", px)
        fx = L.get("pe_x", kx)
        quad = ponto(m, sg * px, q)
        joe = ponto(m, sg * kx, L["joelho_z"])
        tor = ponto(m, sg * fx, L["tornozelo_z"])
        bico = Vector((sg * fx, L.get("pe_frente", tor.y - 0.08), 0.015))
        ossos += [
            {"nome": f"perna_{lado}_a", "cabeca": quad, "cauda": joe, "pai": "quadril"},
            {"nome": f"perna_{lado}_b", "cabeca": joe, "cauda": tor, "pai": f"perna_{lado}_a", "liga": True},
            {"nome": f"pe_{lado}", "cabeca": tor, "cauda": bico, "pai": f"perna_{lado}_b", "liga": True},
        ]
        ox, oz = L["ombro"]
        cx, cz = L["cotovelo"]
        wx, wz = L["pulso"]
        mx, mz = L["mao"]
        omb = ponto(m, sg * ox, oz)
        ossos += [
            {"nome": f"clavicula_{lado}", "cabeca": ponto(m, sg * 0.03, oz - 0.02), "cauda": omb, "pai": "peito"},
            {"nome": f"braco_{lado}_a", "cabeca": omb, "cauda": ponto(m, sg * cx, cz), "pai": f"clavicula_{lado}", "liga": True},
            {"nome": f"braco_{lado}_b", "cabeca": ponto(m, sg * cx, cz), "cauda": ponto(m, sg * wx, wz), "pai": f"braco_{lado}_a", "liga": True},
            {"nome": f"mao_{lado}", "cabeca": ponto(m, sg * wx, wz), "cauda": ponto(m, sg * mx, mz), "pai": f"braco_{lado}_b", "liga": True},
        ]
    ossos += list(extras)
    return criar_armadura(ossos)


def rig_eco(m, g):
    # gigante de pedra do cânion: braços longos e punhos enormes, cabeça afundada nos ombros
    return rig_bipede(m, {"quadril_z": 0.35, "peito_z": 0.6, "pescoco_z": 0.8, "topo_z": 0.98,
                          "perna_x": 0.1, "joelho_z": 0.18, "tornozelo_z": 0.05, "pe_x": 0.12,
                          "ombro": (0.21, 0.64), "cotovelo": (0.25, 0.47), "pulso": (0.25, 0.36), "mao": (0.25, 0.26)})


def rig_sentinela(m, g):
    # armadura de pedra do Sino Velho: ombreiras largas, punhos de pedra
    return rig_bipede(m, {"quadril_z": 0.38, "peito_z": 0.62, "pescoco_z": 0.82, "topo_z": 0.98,
                          "perna_x": 0.12, "joelho_z": 0.2, "tornozelo_z": 0.06, "pe_x": 0.14,
                          "ombro": (0.25, 0.66), "cotovelo": (0.29, 0.5), "pulso": (0.29, 0.37), "mao": (0.3, 0.25)})


def rig_arauto(m, g):
    # arauto de ferrugem: corpo de lata comprido; na mão do lado x < 0 leva o sino-maça
    maca = [{"nome": "maca", "cabeca": ponto(m, -0.21, 0.3), "cauda": ponto(m, -0.21, 0.09), "pai": "mao_e"}]
    return rig_bipede(m, {"quadril_z": 0.52, "peito_z": 0.68, "pescoco_z": 0.8, "topo_z": 0.98,
                          "perna_x": 0.085, "joelho_z": 0.28, "tornozelo_z": 0.07, "pe_x": 0.1,
                          "ombro": (0.18, 0.66), "cotovelo": (0.215, 0.52), "pulso": (0.22, 0.39), "mao": (0.22, 0.31)},
                      extras=maca)


def rig_mae_lodo(m, g):
    # mãe de lodo: corpanzil mole, pernas curtas e braços compridos que pingam
    return rig_bipede(m, {"quadril_z": 0.25, "peito_z": 0.5, "pescoco_z": 0.72, "topo_z": 0.95,
                          "perna_x": 0.11, "joelho_z": 0.13, "tornozelo_z": 0.04, "pe_x": 0.12,
                          "ombro": (0.22, 0.52), "cotovelo": (0.25, 0.35), "pulso": (0.25, 0.2), "mao": (0.25, 0.1)})


def rig_tecelao(m, g):
    # tronco de inseto em pé sobre seis patas, quatro braços com fusos e o tear (anel) nas costas
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": ponto(m, 0, 0.16), "cauda": ponto(m, 0, 0.36), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, 0.36), "cauda": ponto(m, 0, 0.6), "pai": "corpo", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, 0.6), "cauda": ponto(m, 0, 0.8), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, 0.8), "cauda": ponto(m, 0, 0.97), "pai": "peito", "liga": True},
        {"nome": "tear", "cabeca": Vector((0, 0.1, 0.7)), "cauda": Vector((0, 0.12, 0.95)), "pai": "peito"},
    ]
    for lado, sg in (("d", 1), ("e", -1)):
        for i, (omb, cot, mao, pon) in enumerate((((0.11, 0.77), (0.18, 0.67), (0.24, 0.72), (0.27, 0.8)),
                                                   ((0.12, 0.61), (0.19, 0.52), (0.24, 0.55), (0.27, 0.62)))):
            n = f"braco{i + 1}_{lado}"
            pts = [ponto(m, sg * omb[0], omb[1], 0.03), ponto(m, sg * cot[0], cot[1], 0.03),
                   ponto(m, sg * mao[0], mao[1], 0.03), ponto(m, sg * pon[0], pon[1], 0.03)]
            ossos += cadeia(n, pts, "peito" if i == 0 else "coluna")
    patas = {"e": [(-0.103, -0.1), (-0.196, 0.003), (-0.101, 0.075)],
             "d": [(0.112, -0.109), (0.203, -0.003), (0.109, 0.072)]}
    for lado, lista in patas.items():
        for i, (x, y) in enumerate(lista):
            pts = membro(g, (x, y, 0.0), 0.3, 3)
            ossos += cadeia(f"pata{i + 1}_{lado}", pts, "corpo")
    return criar_armadura(ossos)


def rig_silencio(m, g):
    # manto vazio que flutua: as botas pendem soltas embaixo dele, uma tira do manto cai na frente e outra atrás, e a mão
    # é uma garra que abre e fecha (o feixe de dedos tem osso próprio)
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": ponto(m, 0, 0.32), "cauda": ponto(m, 0, 0.44), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, 0.44), "cauda": ponto(m, 0, 0.6), "pai": "quadril", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, 0.6), "cauda": ponto(m, 0, 0.76), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, 0.76), "cauda": ponto(m, 0, 0.97), "pai": "peito", "liga": True},
    ]
    for nome, y in (("f", -0.055), ("t", 0.075)):
        ossos += cadeia(f"manto_{nome}", [Vector((0, y * 0.8, 0.34)), Vector((0, y, 0.25)), Vector((0, y * 1.05, 0.17)), Vector((0, y * 1.1, 0.09))], "quadril")
    for lado, sg in (("d", 1), ("e", -1)):
        quadril, joelho, tornozelo = Vector((sg * 0.05, 0.01, 0.33)), Vector((sg * 0.068, 0.002, 0.185)), Vector((sg * 0.082, 0.015, 0.06))
        ossos += [{"nome": f"perna_{lado}_a", "cabeca": quadril, "cauda": joelho, "pai": "quadril"},
                  {"nome": f"perna_{lado}_b", "cabeca": joelho, "cauda": tornozelo, "pai": f"perna_{lado}_a", "liga": True},
                  {"nome": f"pe_{lado}", "cabeca": tornozelo, "cauda": Vector((sg * 0.095, -0.075, 0.015)), "pai": f"perna_{lado}_b", "liga": True}]
        pts = [ponto(m, sg * 0.03, 0.64), ponto(m, sg * 0.15, 0.66), ponto(m, sg * 0.2, 0.48), ponto(m, sg * 0.21, 0.36),
               Vector((sg * 0.212, -0.045, 0.283)), Vector((sg * 0.184, -0.034, 0.19))]
        ossos.append({"nome": f"clavicula_{lado}", "cabeca": pts[0], "cauda": pts[1], "pai": "peito"})
        for n, pai, k in ((f"braco_{lado}_a", f"clavicula_{lado}", 1), (f"braco_{lado}_b", f"braco_{lado}_a", 2), (f"mao_{lado}", f"braco_{lado}_b", 3),
                          (f"dedos_{lado}", f"mao_{lado}", 4)):
            ossos.append({"nome": n, "cabeca": pts[k], "cauda": pts[k + 1], "pai": pai, "liga": True})
    return criar_armadura(ossos)


# ---------------------------------------------------------------- mobs e chefes bípedes
BIPEDES = {
    # Bruto: carrega uma pedra nas costas, braços até os joelhos
    "ini_bruto": dict(quadril_z=0.36, peito_z=0.6, pescoco_z=0.74, topo_z=0.88, perna_x=0.11, joelho_z=0.18,
                      tornozelo_z=0.05, ombro=(0.25, 0.72), cotovelo=(0.29, 0.5), pulso=(0.28, 0.3), mao=(0.28, 0.17)),
    "ini_bruto_negro": dict(quadril_z=0.34, peito_z=0.58, pescoco_z=0.76, topo_z=0.9, perna_x=0.15, joelho_z=0.17,
                            tornozelo_z=0.05, ombro=(0.33, 0.7), cotovelo=(0.37, 0.48), pulso=(0.37, 0.3), mao=(0.37, 0.18)),
    # Pavio Apagado: capuz pontudo, pernas escondidas na túnica, braços abertos
    "ini_pavio": dict(quadril_z=0.34, peito_z=0.52, pescoco_z=0.62, topo_z=1.0, perna_x=0.08, joelho_z=0.17,
                      tornozelo_z=0.04, ombro=(0.12, 0.58), cotovelo=(0.19, 0.47), pulso=(0.24, 0.42), mao=(0.26, 0.37)),
    # Guardião da Fenda: morcego de pé, asas nos braços, orelhas enormes
    "ini_guardiao": dict(quadril_z=0.24, peito_z=0.4, pescoco_z=0.5, topo_z=0.75, perna_x=0.1, joelho_z=0.12,
                         tornozelo_z=0.04, ombro=(0.12, 0.46), cotovelo=(0.24, 0.4), pulso=(0.3, 0.3), mao=(0.32, 0.14)),
    # Cuspidor: sapo de pé, cabeça enorme, bracinhos
    "ini_cuspidor": dict(quadril_z=0.2, peito_z=0.45, pescoco_z=0.6, topo_z=0.98, perna_x=0.13, joelho_z=0.09,
                         tornozelo_z=0.03, ombro=(0.2, 0.42), cotovelo=(0.27, 0.34), pulso=(0.28, 0.27), mao=(0.28, 0.2)),
    # Capitão do acampamento: brutamontes de panela na cabeça
    "acp_chefinho": dict(quadril_z=0.26, peito_z=0.5, pescoco_z=0.7, topo_z=1.0, perna_x=0.15, joelho_z=0.12,
                         tornozelo_z=0.04, ombro=(0.3, 0.58), cotovelo=(0.38, 0.4), pulso=(0.38, 0.24), mao=(0.38, 0.13)),
    # Escória Viva: escória de forja com um balde de metal fundido na mão
    "fen_escoria": dict(quadril_z=0.34, peito_z=0.58, pescoco_z=0.76, topo_z=1.0, perna_x=0.11, joelho_z=0.17,
                        tornozelo_z=0.05, ombro=(0.28, 0.62), cotovelo=(0.35, 0.45), pulso=(0.35, 0.32), mao=(0.35, 0.22)),
    # Urso Cinzento: de pé, barrigudo
    "fau_urso_cinza": dict(quadril_z=0.2, peito_z=0.5, pescoco_z=0.72, topo_z=1.0, perna_x=0.16, joelho_z=0.1,
                           tornozelo_z=0.03, ombro=(0.28, 0.58), cotovelo=(0.36, 0.45), pulso=(0.38, 0.36), mao=(0.39, 0.29)),
}


def rig_mob_bipede(arquivo):
    def f(m, g):
        extras = []
        if arquivo == "ini_guardiao":
            for lado, sg in (("d", 1), ("e", -1)):
                extras.append({"nome": f"orelha_{lado}", "cabeca": ponto(m, sg * 0.08, 0.7), "cauda": ponto(m, sg * 0.2, 0.98), "pai": "cabeca"})
        if arquivo in ("ini_bruto", "ini_bruto_negro"):
            extras.append({"nome": "carga", "cabeca": ponto(m, 0, 0.8), "cauda": ponto(m, 0, 0.99), "pai": "peito"})
        return rig_bipede(m, BIPEDES[arquivo], extras)
    return f


def rig_carapacu(m, g):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, 0.03, 0.2), "cauda": (0, 0.03, 0.33), "pai": "raiz"},
        {"nome": "torre_a", "cabeca": (0, 0.03, 0.33), "cauda": (0, 0.02, 0.62), "pai": "corpo", "liga": True},
        {"nome": "torre_b", "cabeca": (0, 0.02, 0.62), "cauda": (0, -0.02, 0.9), "pai": "torre_a", "liga": True},
        {"nome": "olho_torre_e", "cabeca": (-0.05, -0.08, 0.88), "cauda": (-0.05, -0.1, 0.98), "pai": "torre_b"},
        {"nome": "olho_torre_d", "cabeca": (0.05, -0.08, 0.88), "cauda": (0.05, -0.1, 0.98), "pai": "torre_b"},
        {"nome": "cabeca", "cabeca": (0, -0.12, 0.27), "cauda": (0, -0.22, 0.33), "pai": "corpo"},
    ]
    # garras (da ponta da pinça até o ombro)
    for lado, ponta in (("e", (-0.139, -0.271, 0.257)), ("d", (0.122, -0.26, 0.226))):
        pts = membro(g, ponta, 0.35, 3)
        ossos += cadeia(f"garra_{lado}", pts, "corpo")
    patas = {"e": [(-0.215, -0.093), (-0.304, 0.029), (-0.21, 0.111), (-0.119, 0.217)],
             "d": [(0.24, -0.075), (0.309, 0.044), (0.269, 0.148), (0.15, 0.201)]}
    for lado, lista in patas.items():
        for i, (x, y) in enumerate(lista):
            pts = membro(g, (x, y, 0.0), 0.4, 3)
            ossos += cadeia(f"pata{i + 1}_{lado}", pts, "corpo")
    return criar_armadura(ossos)


# ---------------------------------------------------------------- automáticos por forma de corpo
def pes_agrupados(m, raio=0.07, alto=0.03, minimo=4):
    """Grupos de vértices encostados no chão (as pontas das patas), maiores primeiro."""
    vs = [v.co for v in m.data.vertices if v.co.z < alto]
    grupos = []
    for v in vs:
        for gr in grupos:
            if (gr["c"].xy - v.xy).length < raio:
                gr["p"].append(v)
                gr["c"] = sum(gr["p"], Vector()) / len(gr["p"])
                break
        else:
            grupos.append({"c": v.copy(), "p": [v]})
    grupos = [gr for gr in grupos if len(gr["p"]) >= minimo]
    grupos.sort(key=lambda gr: -len(gr["p"]))
    return [Vector((gr["c"].x, gr["c"].y, 0.0)) for gr in grupos]


def coluna_em(m, x, y, r=0.05, acima=0.0):
    """Meio do corpo (z) na coluna vertical em (x, y): entre o vértice mais baixo e o mais alto acima de `acima`."""
    zs = [v.co.z for v in m.data.vertices if abs(v.co.x - x) < r and abs(v.co.y - y) < r and v.co.z > acima]
    if not zs:
        return None
    return (min(zs) + max(zs)) / 2, min(zs), max(zs)


def rig_quadrupede(m, g, cauda=True, sela=False):
    """Bicho de quatro patas olhando para -Y: patas pelos quadrantes dos pés, coluna sobre elas,
    pescoço e cabeça até o ponto mais à frente, rabo até o mais atrás."""
    vs = [v.co for v in m.data.vertices]
    baixos = [v for v in vs if v.z < 0.03]
    ymeio = sum(v.y for v in baixos) / len(baixos)
    pes = {}
    for lado, sx in (("d", 1), ("e", -1)):
        for fr, sy in (("1", -1), ("2", 1)):
            q = [v for v in baixos if v.x * sx > 0 and (v.y - ymeio) * sy > 0]
            c = sum(q, Vector()) / len(q)
            pes[(fr, lado)] = Vector((c.x, c.y, 0.0))
    yf = (pes[("1", "d")].y + pes[("1", "e")].y) / 2
    yt = (pes[("2", "d")].y + pes[("2", "e")].y) / 2
    zl = max(v.z for v in vs) * 0.25
    zf, bf, _ = coluna_em(m, 0, yf, acima=zl)
    zt, bt, _ = coluna_em(m, 0, yt, acima=zl)
    ombro = Vector((0, yf, zf))
    anca = Vector((0, yt, zt))
    meio = (ombro + anca) / 2
    frente = min(vs, key=lambda v: v.y - 0.3 * v.z)  # focinho
    tras = max(vs, key=lambda v: v.y)
    altura_corpo = (bf + bt) / 2
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": anca, "cauda": meio, "pai": "raiz"},
        {"nome": "peito", "cabeca": meio, "cauda": ombro, "pai": "quadril", "liga": True},
    ]
    # pescoço e cabeça: do ombro até o focinho, passando pelo alto da cabeça
    yc = frente.y * 0.55 + ombro.y * 0.45
    zc = coluna_em(m, 0, yc, r=0.06, acima=altura_corpo)
    nuca = Vector((0, yc, zc[0] if zc else ombro.z + 0.1))
    ossos += [
        {"nome": "pescoco", "cabeca": ombro, "cauda": nuca, "pai": "peito", "liga": True},
        {"nome": "cabeca", "cabeca": nuca, "cauda": Vector((0, frente.y, frente.z)), "pai": "pescoco", "liga": True},
    ]
    if cauda and tras.y > anca.y + 0.06:
        pts = [anca, anca.lerp(Vector(tras), 0.5), Vector(tras)]
        ossos += cadeia("rabo", pts, "quadril")
    for (fr, lado), p in pes.items():
        topo = Vector((p.x * 0.7, p.y, altura_corpo + 0.03))
        pts = membro(g, p, (topo - p).length * 1.1, 3)
        pts[0] = topo
        ossos += cadeia(f"pata{fr}_{lado}", pts, "peito" if fr == "1" else "quadril")
    return criar_armadura(ossos)


def rig_radial(m, g, n_pes=8, raio=0.07, extras=None, comp=0.4):
    """Corpo no meio com patas em volta (Rastejante, Besouro-Raiz, Escorpião): patas traçadas
    dos pés até o corpo, numeradas da frente para trás de cada lado."""
    mn, mx = limites(m)
    pes = pes_agrupados(m, raio=raio)[:n_pes]
    zc = coluna_em(m, 0, (mn.y + mx.y) / 2, r=0.08)
    corpo_z = zc[0] if zc else mx.z * 0.4
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, 0.02, corpo_z * 0.6), "cauda": (0, 0.02, corpo_z * 1.2), "pai": "raiz"},
    ]
    for lado, sx in (("d", 1), ("e", -1)):
        lista = sorted([p for p in pes if p.x * sx > 0], key=lambda p: p.y)
        for i, p in enumerate(lista):
            pts = membro(g, p, comp, 3)
            ossos += cadeia(f"pata{i + 1}_{lado}", pts, "corpo")
    if extras:
        ossos += extras(m, g, corpo_z)
    return criar_armadura(ossos)


def rig_rastejante(m, g):
    # caldeirão vivo de bolhas sobre seis patinhas finas, com a boca (tampa) em cima
    def extras(m, g, z):
        mn, mx = limites(m)
        return [{"nome": "boca", "cabeca": (0, 0.0, z * 1.2), "cauda": (0, -0.05, mx.z), "pai": "corpo"}]
    return rig_radial(m, g, n_pes=6, extras=extras, comp=0.3)


def rig_escorpiao(m, g):
    # escorpião de sal-gema: oito patas, duas pinças erguidas e o rabo por cima com o cristal
    def extras(m, g, z):
        vs = [v.co for v in m.data.vertices]
        out = []
        for lado, sg in (("d", 1), ("e", -1)):
            ponta = max((v for v in vs if v.z > 0.45 and v.x * sg > 0), key=lambda v: v.x * sg + 0.3 * v.z)
            out += cadeia(f"pinca_{lado}", membro(g, ponta, 0.5, 3), "corpo")
        topo = max(vs, key=lambda v: v.z)
        out += cadeia("rabo", membro(g, topo, 1.0, 5), "corpo")
        return out
    return rig_radial(m, g, n_pes=8, extras=extras, comp=0.35)


def rig_besouro(m, g):
    # besouro-raiz de pé, de casco coberto de raízes nas costas e bracinhos com garras
    casco = [{"nome": "casco", "cabeca": ponto(m, 0, 0.5), "cauda": ponto(m, 0, 0.98), "pai": "peito"}]
    return rig_bipede(m, {"quadril_z": 0.36, "peito_z": 0.55, "pescoco_z": 0.62, "topo_z": 0.78,
                          "perna_x": 0.12, "joelho_z": 0.18, "tornozelo_z": 0.04, "pe_x": 0.13,
                          "ombro": (0.2, 0.46), "cotovelo": (0.25, 0.36), "pulso": (0.26, 0.28), "mao": (0.26, 0.22)},
                      extras=casco)


def rig_asa(m, g):
    # Asa-Fuligem: morcego de fuligem com asas abertas, patinhas e rabo
    vs = [v.co for v in m.data.vertices]
    mn, mx = limites(m)
    zc = coluna_em(m, 0, 0, r=0.06)
    zc = zc[0] if zc else mx.z * 0.5
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": ponto(m, 0, zc * 0.7), "cauda": ponto(m, 0, zc * 1.15), "pai": "raiz"},
        {"nome": "cabeca", "cabeca": ponto(m, 0, zc * 1.15), "cauda": ponto(m, 0, mx.z), "pai": "corpo", "liga": True},
    ]
    for lado, sg in (("d", 1), ("e", -1)):
        ponta = max(vs, key=lambda v: v.x * sg)
        ossos += cadeia(f"asa_{lado}", membro(g, ponta, abs(ponta.x) * 1.2, 3), "corpo")
    for i, p in enumerate(sorted(pes_agrupados(m, raio=0.1)[:2], key=lambda p: p.x)):
        lado = "e" if p.x < 0 else "d"
        ossos += cadeia(f"perna_{lado}", membro(g, p, zc * 0.8, 2), "corpo")
    tras = max(vs, key=lambda v: v.y)
    if tras.y > 0.12:
        ossos += cadeia("rabo", membro(g, tras, tras.y * 1.3, 3), "corpo")
    return criar_armadura(ossos)


def rig_vulto(m, g):
    # Vulto: fumaça em forma de gente; uma coluna que ondula da base até a cabeça
    mn, mx = limites(m)
    pts = [ponto(m, 0, mx.z * k, r=0.08) for k in (0.02, 0.22, 0.42, 0.62, 0.8, 1.0)]
    ossos = [{"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False}]
    ossos += cadeia("fumaca", pts, "raiz")
    arm = criar_armadura(ossos)
    return arm
