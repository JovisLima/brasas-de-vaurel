# Mãe-Lodo (chefe): a fera do charco, de quatro patas. 15,7 m por unidade do arquivo; anda a 1,5 m/s.
# Patas de urso ("braco" e "mao" na frente, "perna" e "pe" atrás), boca que abre, rabo de cinco ossos, três bolsas de seiva que
# incham e murcham, e o musgo, que pende sempre para o chão: cada tufo tem um osso que só anda, não gira (pender, em
# golpes_mae_lodo.py). Aqui: o esqueleto e os pesos. De que peça é cada ponto vem na segunda UV (juntas_mae_lodo.py, PECAS_LODO).
import numpy as np

_LODO = {}  # num canto só dele: as contas da forma têm nomes que já são de outras ferramentas (suave)
exec(compile(open(os.path.join(_aqui, "chefes", "juntas_mae_lodo.py"), encoding="utf-8").read(), "juntas_mae_lodo.py", "exec"), _LODO)
M_MAE = 15.7
V_MAE = 1.5 / M_MAE
FIO_MAE = _LODO["FIO_MAX"]
FECHA_MAE = _LODO["ABERTA"]   # a boca está aberta no arquivo: fechada, a mandíbula gira isto para cima

# onde cada junta gira (lado "d"; o "e" é o espelho)
JUNTAS_MAE = {
    "quadril": (0, .148, .205), "coluna": (0, .050, .245), "peito": (0, -.050, .278), "pescoco": (0, -.165, .320), "cabeca": (0, -.228, .385), "focinho": (0, -.415, .355),
    "queixo": tuple(_LODO["DOBRA"]), "ponta_queixo": (0, -.395, .285),
    "escapula": (.045, -.095, .345), "ombro": (.098, -.140, .262), "cotovelo": (.117, -.110, .155), "pulso": (.140, -.135, .056), "dedos": (.146, -.225, .012),
    "garupa": (.098, .148, .205), "joelho": (.122, .098, .112), "tornozelo": (.138, .168, .058), "dedos_tras": (.140, .075, .012)}
RABO_MAE = [(0, .211, .200), (0, .289, .175), (0, .372, .150), (0, .456, .125), (0, .525, .100), (0, .596, .080)]
# cada bolsa: de onde ela sai do lombo e para onde aponta
BOLSAS_MAE = {"bolsa_1": ((.003, .034, .312), (.003, .030, .418)), "bolsa_2": ((-.022, .082, .280), (-.066, .094, .335)), "bolsa_3": ((.017, .092, .272), (.060, .108, .332))}
MUSGO_MAE = _LODO["PECAS_LODO"][7:]


def junta_mae(nome, l="d"):
    x, y, z = JUNTAS_MAE[nome]
    return Vector((x if l == "d" else -x, y, z))


def _marca_mae(m):
    """(número da peça, valor) de cada ponto, da segunda UV."""
    n = len(m.data.loops)
    uv, de = np.empty(n * 2, np.float32), np.empty(n, np.int32)
    m.data.uv_layers[1].data.foreach_get("uv", uv)
    m.data.loops.foreach_get("vertex_index", de)
    uv = uv.reshape(-1, 2)
    peca, valor = np.zeros(len(m.data.vertices), int), np.zeros(len(m.data.vertices))
    peca[de], valor[de] = np.clip((uv[:, 0] * 64).astype(int), 0, len(_LODO["PECAS_LODO"]) - 1), np.clip(uv[:, 1], 0, 1)
    return peca, valor


def _pontos(m):
    co = np.empty(len(m.data.vertices) * 3, np.float32)
    m.data.vertices.foreach_get("co", co)
    return co.reshape(-1, 3).astype(float)


def rig_mae_lodo_novo(m, g):
    j = junta_mae
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": j("quadril"), "cauda": j("coluna"), "pai": "raiz"},
        {"nome": "coluna", "cabeca": j("coluna"), "cauda": j("peito"), "pai": "quadril"},
        {"nome": "peito", "cabeca": j("peito"), "cauda": j("pescoco"), "pai": "coluna"},
        {"nome": "pescoco", "cabeca": j("pescoco"), "cauda": j("cabeca"), "pai": "peito"},
        {"nome": "cabeca", "cabeca": j("cabeca"), "cauda": j("focinho"), "pai": "pescoco"},
        {"nome": "mandibula", "cabeca": j("queixo"), "cauda": j("ponta_queixo"), "pai": "cabeca"},
    ]
    for l in "de":
        ossos += [
            {"nome": f"clavicula_{l}", "cabeca": j("escapula", l), "cauda": j("ombro", l), "pai": "peito"},
            {"nome": f"braco_{l}_a", "cabeca": j("ombro", l), "cauda": j("cotovelo", l), "pai": f"clavicula_{l}"},
            {"nome": f"braco_{l}_b", "cabeca": j("cotovelo", l), "cauda": j("pulso", l), "pai": f"braco_{l}_a"},
            {"nome": f"mao_{l}", "cabeca": j("pulso", l), "cauda": j("dedos", l), "pai": f"braco_{l}_b"},
            {"nome": f"perna_{l}_a", "cabeca": j("garupa", l), "cauda": j("joelho", l), "pai": "quadril"},
            {"nome": f"perna_{l}_b", "cabeca": j("joelho", l), "cauda": j("tornozelo", l), "pai": f"perna_{l}_a"},
            {"nome": f"pe_{l}", "cabeca": j("tornozelo", l), "cauda": j("dedos_tras", l), "pai": f"perna_{l}_b"},
        ]
    for o in cadeia("rabo", [Vector(p) for p in RABO_MAE], "quadril"):
        ossos.append({**o, "liga": False})
    for n, (a, b) in BOLSAS_MAE.items():
        ossos.append({"nome": n, "cabeca": a, "cauda": b, "pai": "coluna"})
    # o musgo: o osso nasce no meio de onde os fios nascem
    peca, valor = _marca_mae(m)
    p = _pontos(m)
    p[:, 2] += valor * FIO_MAE
    for n in MUSGO_MAE:
        k = peca == _LODO["PECAS_LODO"].index(n)
        meio = p[k].mean(0)
        pai = {"barba": "mandibula", "coroa": "cabeca", "gola": "peito", "flanco": "coluna"}.get(n.split("_")[0], n)
        ossos.append({"nome": "musgo_" + n, "cabeca": meio, "cauda": meio - (0, 0, .08), "pai": pai})
    return criar_armadura(ossos)


# ---------------------------------------------------------------- pesos

def _plano(p, onde, n, meia):
    """0 atrás do plano que passa por `onde`, 1 na frente dele (para onde `n` aponta), macio numa faixa de `meia` para cada lado."""
    n = np.array(n, float)
    return _LODO["suave"]((p - np.array(onde)) @ (n / np.linalg.norm(n)), -meia, meia)


def _meio(a, b, c):
    """A direção do plano que corta a junta `b` ao meio."""
    u, v = Vector(b) - Vector(a), Vector(c) - Vector(b)
    return [*(u.normalized() + v.normalized())]


def _elos(p, dobras):
    """Pesos de uma fila de ossos: `dobras` = [(osso, onde começa, normal, meia faixa), ...]; o primeiro é dono do que sobra atrás."""
    r, resto = {}, np.ones(len(p))
    for (a, *_), (_b, onde, n, meia) in zip(dobras, dobras[1:]):
        k = _plano(p, onde, n, meia)
        r[a] = resto * (1 - k)
        resto = resto * k
    r[dobras[-1][0]] = resto
    return r


def pesos_do_lugar(p):
    """{osso: peso de cada ponto} do corpo, com a boca fechada, pelo lugar dele: a fila do rabo à cabeça, e as patas por cima."""
    s, J = _LODO["suave"], JUNTAS_MAE
    x, y, z = p.T
    lado = np.abs(x)
    frente = _elos(p, [("quadril",), ("coluna", J["coluna"], (0, -1, .2), .060), ("peito", J["peito"], (0, -1, .25), .060), ("pescoco", (0, -.172, .325), (0, -.85, .53), .055),
                       ("cabeca", (0, -.222, .352), (0, -.946, .32), .038)])
    tras = _elos(p, [("quadril",)] + [("rabo_" + "abcde"[i], RABO_MAE[i], (0, 1, -.3), .038) for i in range(5)])
    atras = y > .12
    tronco = {o: np.where(atras, 0, w) for o, w in frente.items()}
    for o, w in tras.items():
        tronco[o] = np.where(atras, w, tronco.get(o, 0))
    # as patas: do ombro ou da garupa para baixo, por fora do peito e da barriga
    janela = lambda a, b, folga: s(y, a - folga, a + folga) * (1 - s(y, b - folga, b + folga))
    pata_f = s(lado, .046, .082) * (1 - s(z, .182, .278)) * janela(-.245, -.052, .024)
    pata_f = np.maximum(pata_f, (1 - s(z, .115, .150)) * s(lado, .046, .070) * (y < -.0) )
    pata_t = s(lado, .046, .080) * (1 - s(z, .162, .250)) * janela(.044, .222, .020)
    pata_t = np.maximum(pata_t, (1 - s(z, .100, .128)) * s(lado, .046, .070) * (y > .0) * (1 - s(y, .222, .240)))
    escapula = .8 * s(lado, .030, .085) * janela(-.225, -.045, .035) * s(z, .15, .22) * (1 - s(z, .33, .40))
    r = {}
    for lt, sg in (("d", 1), ("e", -1)):
        meu = (x * sg > 0)
        q = p * (sg, 1, 1)
        jf = [J[n] for n in ("ombro", "cotovelo", "pulso", "dedos")]
        jt = [J[n] for n in ("garupa", "joelho", "tornozelo", "dedos_tras")]
        f = _elos(q, [("a",), ("b", jf[1], _meio(*jf[:3]), .026), ("mao", jf[2], _meio(*jf[1:]), .016)])
        t = _elos(q, [("a",), ("b", jt[1], _meio(*jt[:3]), .022), ("pe", jt[2], _meio(*jt[1:]), .016)])
        for o, n in (("a", f"braco_{lt}_a"), ("b", f"braco_{lt}_b"), ("mao", f"mao_{lt}")):
            r[n] = f[o] * pata_f * meu
        for o, n in (("a", f"perna_{lt}_a"), ("b", f"perna_{lt}_b"), ("pe", f"pe_{lt}")):
            r[n] = t[o] * pata_t * meu
        r[f"clavicula_{lt}"] = escapula * (1 - pata_f) * (1 - pata_t) * meu
    sobra = 1 - sum(r.values())
    for o, w in tronco.items():
        r[o] = r.get(o, 0) + w * sobra
    return r


def pesos_mae_lodo(m, arm):
    peca, valor = _marca_mae(m)
    nomes = _LODO["PECAS_LODO"]
    p = _pontos(m)
    ossos = [b.name for b in arm.data.bones]
    W = np.zeros((len(p), len(ossos)))

    def do_lugar(k, onde, quanto):
        for o, w in pesos_do_lugar(onde).items():
            W[k, ossos.index(o)] += w * quanto
    for i, n in enumerate(nomes):
        k = np.nonzero(peca == i)[0]
        if not len(k):
            print("PESOS mae_lodo: SEM MALHA", n)
            continue
        q, v = p[k], valor[k]
        if n == "corpo":
            do_lugar(k, q, 1.0)
        elif n == "pele_queixo":
            W[k, ossos.index("mandibula")] += v
            do_lugar(k, _LODO["abrir"](q, v, -FECHA_MAE), 1 - v)
        elif n in ("cabeca", "mandibula"):
            W[k, ossos.index(n)] = 1.0
        elif n.startswith("bolsa"):
            W[k, ossos.index(n)] += v
            do_lugar(k, q, 1 - v)
        else:
            W[k, ossos.index("musgo_" + n)] += v
            onde = q + np.outer(v * FIO_MAE, (0, 0, 1))
            if n.startswith("coroa") or n == "barba":
                W[k, ossos.index("cabeca" if n != "barba" else "mandibula")] += 1 - v
            else:
                do_lugar(k, onde, 1 - v)
    # no máximo quatro ossos por ponto
    corte = np.sort(W, 1)[:, -4][:, None]
    W = np.where(W >= np.maximum(corte, 1e-3), W, 0)
    W /= W.sum(1, keepdims=True)
    m.vertex_groups.clear()
    for i, o in enumerate(ossos):
        vg = m.vertex_groups.new(name=o)
        for j_ in np.nonzero(W[:, i])[0]:
            vg.add([int(j_)], float(W[j_, i]), 'REPLACE')
    conta = {o: int((W.argmax(1) == i).sum()) for i, o in enumerate(ossos)}
    print("PESOS mae_lodo:", conta)


CRIATURAS["col_mae_lodo"]["rig"] = rig_mae_lodo_novo
CRIATURAS["col_mae_lodo"]["pesos"] = pesos_mae_lodo
