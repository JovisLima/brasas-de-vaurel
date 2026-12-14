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
    cotovelo (x, z), pulso (x, z), mao (x, z), e opcionais joelho_x, pe_x, pe_frente (y do bico do pé).
    extras: ossos a mais (dicts de criar_armadura) com pai num osso daqui."""
    q = L["quadril_z"]
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": ponto(m, 0, q - 0.03), "cauda": ponto(m, 0, q + 0.05), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, q + 0.05), "cauda": ponto(m, 0, L["peito_z"]), "pai": "quadril", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, L["peito_z"]), "cauda": ponto(m, 0, L["pescoco_z"]), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, L["pescoco_z"]), "cauda": ponto(m, 0, L["topo_z"]), "pai": "peito", "liga": True},
    ]
    for lado, sg in (("d", 1), ("e", -1)):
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
    # manto vazio que flutua: em vez de pernas, quatro abas do manto que ondulam
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": ponto(m, 0, 0.28), "cauda": ponto(m, 0, 0.42), "pai": "raiz"},
        {"nome": "coluna", "cabeca": ponto(m, 0, 0.42), "cauda": ponto(m, 0, 0.6), "pai": "quadril", "liga": True},
        {"nome": "peito", "cabeca": ponto(m, 0, 0.6), "cauda": ponto(m, 0, 0.76), "pai": "coluna", "liga": True},
        {"nome": "cabeca", "cabeca": ponto(m, 0, 0.76), "cauda": ponto(m, 0, 0.97), "pai": "peito", "liga": True},
    ]
    for nome, x, y in (("f", 0, -0.07), ("t", 0, 0.08), ("e", -0.1, 0.0), ("d", 0.1, 0.0)):
        pts = [Vector((x * 0.8, y * 0.8, 0.34)), Vector((x, y, 0.2)), Vector((x * 1.1, y * 1.1, 0.09)), Vector((x * 1.2, y * 1.2, 0.0))]
        ossos += cadeia(f"manto_{nome}", pts, "quadril")
    for lado, sg in (("d", 1), ("e", -1)):
        pts = [ponto(m, sg * 0.03, 0.64), ponto(m, sg * 0.15, 0.66), ponto(m, sg * 0.2, 0.48),
               ponto(m, sg * 0.21, 0.36), ponto(m, sg * 0.21, 0.21)]
        ossos.append({"nome": f"clavicula_{lado}", "cabeca": pts[0], "cauda": pts[1], "pai": "peito"})
        ossos += [{"nome": f"braco_{lado}_a", "cabeca": pts[1], "cauda": pts[2], "pai": f"clavicula_{lado}", "liga": True},
                  {"nome": f"braco_{lado}_b", "cabeca": pts[2], "cauda": pts[3], "pai": f"braco_{lado}_a", "liga": True},
                  {"nome": f"mao_{lado}", "cabeca": pts[3], "cauda": pts[4], "pai": f"braco_{lado}_b", "liga": True}]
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
