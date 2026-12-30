# Arauto de Ferrugem (chefe): uma armadura vazia com um sino no lugar do peito, a fornalha acesa nas costas e um leque de
# trombetas. 11,0 m por unidade do arquivo; anda a 1,9 m/s. Ferro inteiro: cada chapa segue um osso só. Macio, só o pano (capa e
# saias). O que é pendurado (sinos, sinetas, badalo) balança de verdade, em golpes_arauto.py. A maça fica na mão "e".
# Aqui: o esqueleto e os pesos. De que peça é cada ponto vem na segunda UV (juntas_arauto.py, PECAS_ARAUTO).
import numpy as np

_ARA = {}  # num canto só dele, para os nomes das medidas não esbarrarem nos de outras ferramentas
exec(compile(open(os.path.join(_aqui, "chefes", "juntas_arauto.py"), encoding="utf-8").read(), "juntas_arauto.py", "exec"), _ARA)
M_ARA = 11.0
V_ARA = 1.9 / M_ARA
MACA_MAO, MACA_RUMO, _ = _ARA["eixo_maca"]()
# até onde o pano que pende chega: de cima para baixo, no meio das costas da saia, na frente dela e na aba da capa
SAIA_F_ARA = [(0, -.094, .452), (0, -.094, .385), (0, -.093, .315), (0, -.088, .225)]
SAIA_T_ARA = [(.066, .098, .440), (.074, .110, .365), (.080, .122, .285)]
ABA_ARA = ((.112, .112, .775), (.112, .132, .590))
MANTO_ARA = ((.120, .020, .790), (.225, .030, .680))


def junta_arauto(nome, l="d"):
    x, y, z = _ARA["JUNTAS_ARAUTO"][nome]
    return Vector((x if l == "d" else -x, y, z))


def _na_maca(t):
    """Ponto a `t` da mão ao longo do cabo, em repouso."""
    return Vector(MACA_MAO) + Vector(MACA_RUMO) * t


def rig_arauto_novo(m, g):
    """Quase nenhum osso é ligado ao pai: na morte cada peça da armadura sai do lugar sozinha (desabar), e osso ligado não anda."""
    j = junta_arauto
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": (0, .004, .447), "cauda": j("cintura"), "pai": "raiz"},
        {"nome": "coluna", "cabeca": j("cintura"), "cauda": j("peito"), "pai": "quadril"},
        {"nome": "peito", "cabeca": j("peito"), "cauda": (0, 0, .78), "pai": "coluna"},
        {"nome": "cabeca", "cabeca": j("pescoco"), "cauda": (0, -.004, 1.0), "pai": "peito"},
        {"nome": "queixo", "cabeca": j("queixo"), "cauda": (0, -.062, .80), "pai": "cabeca"},
    ]
    for l, sg in LADOS:
        lado = lambda v: Vector((sg * v[0], v[1], v[2]))
        bico = lado(_ARA["BICO_ARAUTO"])
        ossos += [
            {"nome": f"perna_{l}_a", "cabeca": j("quadril", l), "cauda": j("joelho", l), "pai": "quadril"},
            {"nome": f"joelho_{l}", "cabeca": j("joelho", l), "cauda": j("joelho", l) + Vector((0, -.05, 0)), "pai": f"perna_{l}_a"},
            {"nome": f"perna_{l}_b", "cabeca": j("joelho", l), "cauda": j("tornozelo", l), "pai": f"perna_{l}_a"},
            {"nome": f"pe_{l}", "cabeca": j("tornozelo", l), "cauda": bico, "pai": f"perna_{l}_b"},
            {"nome": f"clavicula_{l}", "cabeca": (sg * .055, .012, .715), "cauda": j("ombro", l), "pai": "peito"},
            {"nome": f"manto_{l}", "cabeca": lado(MANTO_ARA[0]), "cauda": lado(MANTO_ARA[1]), "pai": f"clavicula_{l}"},
            {"nome": f"aba_{l}", "cabeca": lado(ABA_ARA[0]), "cauda": lado(ABA_ARA[1]), "pai": "peito"},
            {"nome": f"braco_{l}_a", "cabeca": j("ombro", l), "cauda": j("cotovelo", l), "pai": f"clavicula_{l}"},
            {"nome": f"roda_{l}", "cabeca": j("cotovelo", l), "cauda": j("cotovelo", l) + Vector((0, .05, 0)), "pai": f"braco_{l}_a"},
            {"nome": f"braco_{l}_b", "cabeca": j("cotovelo", l), "cauda": j("pulso", l), "pai": f"braco_{l}_a"},
            {"nome": f"mao_{l}", "cabeca": j("pulso", l), "cauda": lado((-MACA_MAO[0], *MACA_MAO[1:])), "pai": f"braco_{l}_b"},
            {"nome": f"sininho_{l}", "cabeca": j("sininho", l), "cauda": j("sininho", l) - Vector((0, 0, .11)), "pai": "peito"},
            {"nome": f"saia_t_{l}_a", "cabeca": lado(SAIA_T_ARA[0]), "cauda": lado(SAIA_T_ARA[1]), "pai": "quadril"},
            {"nome": f"saia_t_{l}_b", "cabeca": lado(SAIA_T_ARA[1]), "cauda": lado(SAIA_T_ARA[2]), "pai": f"saia_t_{l}_a"},
        ]
    no, meio, ponta, (p0, _p1, p2), _ = _ARA["mao_aberta"]()
    ossos += [{"nome": "dedos_d", "cabeca": no, "cauda": meio, "pai": "mao_d"}, {"nome": "pontas_d", "cabeca": meio, "cauda": ponta, "pai": "dedos_d"},
              {"nome": "polegar_d", "cabeca": p0, "cauda": p2, "pai": "mao_d"}]
    for o in cadeia("saia_f", [Vector(p) for p in SAIA_F_ARA], "quadril"):
        ossos.append({**o, "liga": False})
    x, y, z, r, c = _ARA["TAMBOR"]
    ossos.append({"nome": "tambor", "cabeca": (x, y, z), "cauda": (x, y, z + .08), "pai": "peito"})
    for i in range(6):
        pts = _ARA["tromba"](i)
        ossos.append({"nome": f"tromba_{i + 1}", "cabeca": pts[0], "cauda": pts[-1], "pai": "tambor"})
    for l, sg in LADOS:
        topo = Vector((x + sg * (c / 2 + .014), y + .004, z - .012))
        ossos.append({"nome": f"sineta_{l}", "cabeca": topo, "cauda": topo - Vector((0, 0, .10)), "pai": "tambor"})
    gargalo, boca = _ARA["MACA_GARGALO"], _ARA["MACA_BOCA"]
    ossos += [{"nome": "maca", "cabeca": MACA_MAO, "cauda": _na_maca(gargalo), "pai": "mao_e"},
              {"nome": "sino", "cabeca": _na_maca(gargalo), "cauda": _na_maca(boca), "pai": "maca"},
              {"nome": "badalo", "cabeca": _na_maca(boca - .125), "cauda": _na_maca(boca + .026), "pai": "sino"}]
    return criar_armadura(ossos)


# ---------------------------------------------------------------- pesos

def _pano_ara(peca, p):
    """{osso: peso} do pano, pelo lugar de cada ponto."""
    def s(x, a, b):
        t = np.clip((x - a) / (b - a), 0, 1)
        return t * t * (3 - 2 * t)
    x, y, z = p.T
    if peca == "saia_f":
        b, c = s(-z, -.405, -.365), s(-z, -.335, -.295)
        topo = 1 - s(-z, -.462, -.436)
        return {"quadril": topo, "saia_f_a": (1 - topo) * (1 - b), "saia_f_b": (1 - topo) * b * (1 - c), "saia_f_c": (1 - topo) * b * c}
    d = s(x, -.050, .050)
    if peca == "saia_t":
        solta = s(-z, -.452, -.405) * s(y, -.04, .05)
        b = s(-z, -.395, -.335)
        return {"quadril": 1 - solta, **{f"saia_t_{l}_{e}": solta * k * q for l, k in (("d", d), ("e", 1 - d)) for e, q in (("a", 1 - b), ("b", b))}}
    # a capa: a gola é do peito, o ombro acompanha o braço e as abas de trás pendem soltas
    lado = np.abs(x)
    ombro = s(lado, .100, .172) * s(-z, -.835, -.775)
    aba = s(y, .060, .112) * s(-z, -.790, -.700)
    ombro = ombro * (1 - .75 * aba)
    r = {"peito": np.maximum(0, 1 - ombro - aba * (1 - ombro))}
    for l, k in (("d", x > 0), ("e", x <= 0)):
        r[f"manto_{l}"], r[f"aba_{l}"] = ombro * k, aba * (1 - ombro) * k
    return r


def pesos_arauto_novo(m, arm):
    nomes = _ARA["PECAS_ARAUTO"]
    peca, _ = marca_das_pecas(m, len(nomes))
    p = pontos_da_malha(m)
    ossos = [b.name for b in arm.data.bones]
    W = np.zeros((len(p), len(ossos)))
    dobra = np.array([*arm.data.bones["pontas_d"].head_local]); rumo = np.array([*arm.data.bones["pontas_d"].tail_local]) - dobra
    for i, n in enumerate(nomes):
        k = np.nonzero(peca == i)[0]
        if not len(k):
            print("PESOS arauto: SEM MALHA", n)
        elif n in ("capa", "saia_f", "saia_t"):
            for o, w in _pano_ara(n, p[k]).items():
                W[k, ossos.index(o)] += w
        elif n == "dedos_d":
            t = np.clip((p[k] - dobra) @ (rumo / np.linalg.norm(rumo)) / .012 + .5, 0, 1)
            W[k, ossos.index("dedos_d")], W[k, ossos.index("pontas_d")] = 1 - t, t
        else:
            o = _ARA["OSSO_ARAUTO"][n]
            W[k, ossos.index(o if o in ossos else "mao_e")] = 1.0       # os dedos da mão da maça já vêm fechados no cabo
    print("PESOS arauto:", por_pesos(m, ossos, W))


CRIATURAS["col_arauto"]["rig"] = rig_arauto_novo
CRIATURAS["col_arauto"]["pesos"] = pesos_arauto_novo
