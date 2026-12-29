# Eco-de-Pedra (chefe): o golem do cânion. 11,74 m por unidade do arquivo; anda a 1,6 m/s.
# Dezenove pedras soltas, cada uma presa a um osso só, com miolo de brasa em cada junta (corpo_eco.py): nada estica. Nas costas,
# presos ao peito, a garganta acesa (ponto fraco) e o arco do cânion. O queixo abre; o monte do ombro acompanha o braço de leve.
# Aqui: o esqueleto e os pesos. Golpes em golpes_eco.py; medidas em juntas_eco.py.
exec(open(os.path.join(_aqui, "chefes", "juntas_eco.py"), encoding="utf-8").read(), globals())
M_ECO = 11.74
V_ECO = 1.6 / M_ECO


def junta_eco(nome, l="d"):
    x, y, z = JUNTAS_ECO[nome]
    return Vector((x if l == "d" else -x, y, z))


def rig_eco_novo(m, g):
    """Nenhum osso é ligado ao pai: na morte cada pedra sai do lugar sozinha (desabar, em golpes_eco.py), e osso ligado não anda."""
    j = junta_eco
    meio = lambda n: Vector((0, j(n).y, j(n).z))
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": meio("quadril"), "cauda": meio("cintura"), "pai": "raiz"},
        {"nome": "coluna", "cabeca": meio("cintura"), "cauda": meio("costelas"), "pai": "quadril"},
        {"nome": "peito", "cabeca": meio("costelas"), "cauda": (0, -.02, .76), "pai": "coluna"},
        {"nome": "cabeca", "cabeca": meio("pescoco"), "cauda": (0, -.10, .87), "pai": "peito"},
        {"nome": "queixo", "cabeca": meio("queixo"), "cauda": (0, -.17, .735), "pai": "cabeca"},
    ]
    for n, a, b in (("arco_d", (.14, .13, .74), (.12, .11, VERGA)), ("arco_e", (-.14, .13, .74), (-.12, .11, VERGA)), ("arco_c", (0, .108, VERGA), (0, .106, 1.16))):
        ossos.append({"nome": n, "cabeca": a, "cauda": b, "pai": "peito"})
    for l, sg in LADOS:
        punho, bico = Vector((sg * PUNHO_ECO[0], *PUNHO_ECO[1:])), Vector((sg * BICO_ECO[0], *BICO_ECO[1:]))
        ossos += [
            {"nome": f"perna_{l}_a", "cabeca": j("quadril", l), "cauda": j("joelho", l), "pai": "quadril"},
            {"nome": f"perna_{l}_b", "cabeca": j("joelho", l), "cauda": j("tornozelo", l), "pai": f"perna_{l}_a"},
            {"nome": f"pe_{l}", "cabeca": j("tornozelo", l), "cauda": bico, "pai": f"perna_{l}_b"},
            {"nome": f"clavicula_{l}", "cabeca": (sg * .06, .01, .70), "cauda": j("ombro", l), "pai": "peito"},
            {"nome": f"ombreira_{l}", "cabeca": j("ombro", l), "cauda": j("ombro", l) + Vector((sg * .04, 0, .10)), "pai": f"clavicula_{l}"},
            {"nome": f"braco_{l}_a", "cabeca": j("ombro", l), "cauda": j("cotovelo", l), "pai": f"clavicula_{l}"},
            {"nome": f"braco_{l}_b", "cabeca": j("cotovelo", l), "cauda": j("pulso", l), "pai": f"braco_{l}_a"},
            {"nome": f"mao_{l}", "cabeca": j("pulso", l), "cauda": punho, "pai": f"braco_{l}_b"},
        ]
    for n, (x, y, z0, z1, _, (tx, ty), _) in AGULHAS_ECO.items():
        ossos.append({"nome": n, "cabeca": (x, y, z0 + .02), "cauda": (x + tx, y + ty, z1), "pai": "ombreira_" + n[7]})
    return criar_armadura(ossos)


def anotar_ossos(m):
    """Guarda de que osso é cada ponto, antes de o esqueleto antigo sair (o corpo pronto não leva mais a marca das peças)."""
    if not m.vertex_groups:
        return
    m["osso_nomes"] = [g.name for g in m.vertex_groups]
    at = m.data.attributes.new("osso_velho", "INT", "POINT")
    at.data.foreach_set("value", [max(v.groups, key=lambda g: g.weight).group if v.groups else 0 for v in m.data.vertices])


def pesos_por_marca(m, arm, pecas, osso_de, nome):
    """Cada ponto segue o osso da pedra dele: a marca vem do assado (segunda UV, o lugar da peça na lista `pecas`) ou, no arquivo que já
    saiu daqui, do peso antigo."""
    ossos = [osso_de[p] for p in pecas]
    dono = [None] * len(m.data.vertices)
    if len(m.data.uv_layers) > 1:
        marca = m.data.uv_layers[1]
        for l, d in zip(m.data.loops, marca.data):
            if abs(d.uv.x * 64 % 1 - 0.5) < 0.2:
                dono[l.vertex_index] = ossos[int(d.uv.x * 64)]
        m.data.uv_layers.remove(marca)
    else:
        nomes = list(m["osso_nomes"])
        for v, d in zip(m.data.vertices, m.data.attributes["osso_velho"].data):
            dono[v.index] = nomes[d.value]
    if "osso_velho" in m.data.attributes:
        m.data.attributes.remove(m.data.attributes["osso_velho"])
    m.vertex_groups.clear()
    grupos = {b.name: m.vertex_groups.new(name=b.name) for b in arm.data.bones}
    conta = {}
    for i, o in enumerate(dono):
        o = o or "peito"
        grupos[o].add([i], 1.0, 'REPLACE')
        conta[o] = conta.get(o, 0) + 1
    print("PESOS %s:" % nome, conta, "SEM MALHA:", [o for o in ossos if o not in conta])


def pesos_eco_novo(m, arm):
    pesos_por_marca(m, arm, PECAS_ECO, OSSO_ECO, "eco")


CRIATURAS["col_eco"]["rig"] = rig_eco_novo
CRIATURAS["col_eco"]["pesos"] = pesos_eco_novo
