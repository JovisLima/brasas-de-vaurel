# Tecelão de Cinza (chefe): a aranha de osso. 13,3 m por unidade do arquivo; anda a 1,4 m/s.
# Seis patas sustentam; à frente, quatro garras ("braco1" e "braco2", de cada lado) são as agulhas dele. Nas costas do casulo
# a coroa de cinco carretéis ("fuso_1" a "fuso_5"), que rodam quando ele puxa fio; atrás, o rasgo por onde se vê a brasa.
# Aqui: o esqueleto e os pesos. Cada pata é uma malha fechada (corpo_tecelao.py): cada trecho segue um osso só e dobra numa
# faixa curta na junta. No tronco só a cintura, que é pano, dobra. Golpes em golpes_tecelao.py; medidas em juntas_tecelao.py.
exec(open(os.path.join(_aqui, "chefes", "juntas_tecelao.py"), encoding="utf-8").read(), globals())
M_TEC = 13.3
V_TEC = 1.4 / M_TEC
_SOBE = Vector((0, 0, ERGUE))
_CINTURA = Vector((0, -.035, .25)) + _SOBE


def membro_tec(nome):
    """Raiz, cotovelo, punho e ponta de um membro ("braco1_d"), no arquivo."""
    sg = 1 if nome.endswith("_d") else -1
    return [Vector((sg * x, y, z)) for x, y, z in MEMBROS_TEC[nome[:-2]]]


def fuso_tec(i):
    a, b = (Vector(p) for p in FUSOS_TEC[i])
    a2 = a + _SOBE - Vector((0, 0, .012))
    return a2, a2 + (b - a) * FUSO_MAIOR


def rig_tecelao_novo(m, g):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": _CINTURA, "cauda": (0, -.17, .41), "pai": "raiz"},
        {"nome": "abdome", "cabeca": _CINTURA, "cauda": (.012, .28, .46), "pai": "corpo"},
        {"nome": "cabeca", "cabeca": (0, -.2, .425), "cauda": (0, -.30, .42), "pai": "corpo"},
        {"nome": "tear", "cabeca": (.01, .08, .60), "cauda": (.01, .08, .72), "pai": "abdome"},
        {"nome": "roda_tear", "cabeca": (.01, .08, .74), "cauda": (.01, .08, .84), "pai": "tear"},
    ]
    for i in FUSOS_TEC:
        a, b = fuso_tec(i)
        ossos.append({"nome": f"fuso_{i}", "cabeca": a, "cauda": b, "pai": "tear"})
    for n in MEMBROS_TEC:
        for l in "de":
            ossos += cadeia(f"{n}_{l}", membro_tec(f"{n}_{l}"), "corpo")
    return criar_armadura(ossos)


FAIXA_TEC = .020   # meia largura da faixa em que a pata dobra, em cada junta


def pesos_tecelao(m, arm):
    """Cada ilha da malha é uma pata, um carretel, a caveira ou o tronco. Só a pata se divide, nos planos das juntas dela."""
    de, pts = _soldados(m)
    pai = list(range(len(pts)))

    def acha(i):
        while pai[i] != i:
            pai[i] = pai[pai[i]]
            i = pai[i]
        return i
    for p in m.data.polygons:
        vs = [de[i] for i in p.vertices]
        for v in vs[1:]:
            pai[acha(v)] = acha(vs[0])
    ilhas = {}
    for i in {de[i] for i in range(len(m.data.vertices))}:
        ilhas.setdefault(acha(i), []).append(i)
    membros = {f"{n}_{l}": membro_tec(f"{n}_{l}") for n in MEMBROS_TEC for l in "de"}
    eixos = {**membros, **{f"fuso_{i}": fuso_tec(i) for i in FUSOS_TEC}}

    def longe(p, linha):
        return min((a + (b - a) * max(0.0, min(1.0, (p - a).dot(b - a) / (b - a).length_squared)) - p).length for a, b in zip(linha, linha[1:]))
    macio = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(max(0.0, min(1.0, (x - a) / (b - a))))
    maior = max(ilhas, key=lambda k: len(ilhas[k]))
    peso, achadas = {}, {}
    for k, vs in ilhas.items():
        dono = None
        if k != maior:
            amostra = [pts[i] for i in vs[::max(1, len(vs) // 60)]]
            meio = sum(amostra, Vector()) / len(amostra)
            nota = {o: sum(longe(p, linha) for p in amostra) / len(amostra) for o, linha in eixos.items()}
            nota["cabeca"] = 0.0 if meio.y < -.225 and abs(meio.x) < .05 and .28 < meio.z < .56 else 9.0
            dono = min(nota, key=nota.get)
            if nota[dono] > .06:
                dono = None
        achadas[dono or "tronco"] = achadas.get(dono or "tronco", 0) + len(vs)
        if dono is None:
            for i in vs:
                a = macio(pts[i].y, -.062, -.012)
                peso[i] = {"abdome": a, "corpo": 1.0 - a}
        elif dono in membros:
            j = membros[dono]
            n1, n2 = meio_da_dobra(*j[:3]), meio_da_dobra(*j[1:])
            for i in vs:
                b, c = (macio((pts[i] - o).dot(n), -FAIXA_TEC, FAIXA_TEC) for o, n in ((j[1], n1), (j[2], n2)))
                peso[i] = {dono + "_a": 1.0 - b, dono + "_b": b * (1.0 - c), dono + "_c": b * c}
        else:
            for i in vs:
                peso[i] = {dono: 1.0}
    falta = [o for o in [*eixos, "cabeca", "tronco"] if o not in achadas]
    print("PESOS tecelao:", len(ilhas), "ilhas;", {o: achadas[o] for o in sorted(achadas)}, "SEM MALHA:", falta)
    m.vertex_groups.clear()
    grupos = {b.name: m.vertex_groups.new(name=b.name) for b in arm.data.bones}
    for i in range(len(m.data.vertices)):
        for o, w in peso.get(de[i], {"abdome": 1.0}).items():
            if w > 1e-4:
                grupos[o].add([i], w, 'REPLACE')


CRIATURAS["col_tecelao"]["rig"] = rig_tecelao_novo
CRIATURAS["col_tecelao"]["pesos"] = pesos_tecelao
