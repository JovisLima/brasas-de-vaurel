# Esqueletos e animações das 28 criaturas dos kits do usuário (dezembro): trios de gelo, brasa e
# musgo (javali, lobo, cervo, besouro, ente, fungo e o Gigante-Vulcão), bichos da água e da névoa,
# três montarias e dois companheiros. As peças vêm de tools/separar_kits_criaturas.py.
#
# Fica por cima de rig_criaturas.py e anim_criaturas.py (carregado depois deles por construir.py):
# mesmos nomes de ossos e de animações, para o jogo tratar igual aos outros.
#
# Rodar sem abrir o Blender (pip install bpy):
#   python3 tools/blender/kit_criaturas.py <pasta com os .glb sem esqueleto> assets/modelos/tripo [nomes...]
import math
import os
import sys

if __name__ == "__main__":
    _aqui = os.path.dirname(os.path.abspath(__file__))
    for _f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py"):
        exec(open(os.path.join(_aqui, _f), encoding="utf-8").read(), globals())


# ---------------------------------------------------------------- bípedes
BIPEDES_KIT = {
    "kit_ente_gelo": dict(quadril_z=0.42, peito_z=0.58, pescoco_z=0.72, topo_z=0.95, perna_x=0.08, joelho_x=0.15, joelho_z=0.24,
                          tornozelo_z=0.06, pe_x=0.19, ombro=(0.19, 0.64), cotovelo=(0.28, 0.47), pulso=(0.34, 0.31), mao=(0.37, 0.2)),
    "kit_ente_brasa": dict(quadril_z=0.42, peito_z=0.57, pescoco_z=0.68, topo_z=0.92, perna_x=0.08, joelho_x=0.15, joelho_z=0.25,
                           tornozelo_z=0.06, pe_x=0.21, ombro=(0.17, 0.61), cotovelo=(0.25, 0.46), pulso=(0.31, 0.33), mao=(0.34, 0.24)),
    "kit_ente_musgo": dict(quadril_z=0.42, peito_z=0.6, pescoco_z=0.7, topo_z=0.93, perna_x=0.09, joelho_x=0.15, joelho_z=0.23,
                           tornozelo_z=0.06, pe_x=0.19, ombro=(0.2, 0.65), cotovelo=(0.29, 0.5), pulso=(0.35, 0.37), mao=(0.39, 0.28)),
    "kit_vulcao": dict(quadril_z=0.3, peito_z=0.52, pescoco_z=0.72, topo_z=0.96, perna_x=0.12, joelho_x=0.13, joelho_z=0.17,
                       tornozelo_z=0.05, pe_x=0.15, ombro=(0.24, 0.65), cotovelo=(0.33, 0.45), pulso=(0.35, 0.29), mao=(0.36, 0.18)),
    "kit_fungo_gelo": dict(quadril_z=0.38, peito_z=0.55, pescoco_z=0.7, topo_z=0.98, perna_x=0.08, joelho_x=0.13, joelho_z=0.23,
                           tornozelo_z=0.06, pe_x=0.17, ombro=(0.19, 0.62), cotovelo=(0.28, 0.45), pulso=(0.34, 0.31), mao=(0.37, 0.2)),
    "kit_fungo_musgo": dict(quadril_z=0.38, peito_z=0.55, pescoco_z=0.68, topo_z=0.97, perna_x=0.08, joelho_x=0.13, joelho_z=0.23,
                            tornozelo_z=0.06, pe_x=0.17, ombro=(0.19, 0.6), cotovelo=(0.3, 0.45), pulso=(0.36, 0.31), mao=(0.38, 0.2)),
    "kit_peixe_homem": dict(quadril_z=0.42, peito_z=0.58, pescoco_z=0.74, topo_z=0.92, perna_x=0.09, joelho_x=0.21, joelho_z=0.32,
                            tornozelo_z=0.1, pe_x=0.23, ombro=(0.18, 0.64), cotovelo=(0.28, 0.5), pulso=(0.37, 0.36), mao=(0.42, 0.26)),
}


def rig_kit_bipede(nome):
    def f(m, g):
        L = dict(BIPEDES_KIT[nome])
        extras = []
        if nome in ("kit_vulcao", "kit_peixe_homem"):
            # cabeça projetada para a frente do peito: o osso vai da nuca até o focinho
            vs = [v.co for v in m.data.vertices]
            f_ = min((v for v in vs if abs(v.x) < 0.12 and v.z > 0.45), key=lambda v: v.y)
            extras.append({"nome": "focinho", "cabeca": Vector((0, f_.y * 0.45, f_.z + 0.02)),
                           "cauda": Vector((0, f_.y, f_.z)), "pai": "peito" if nome == "kit_vulcao" else "cabeca"})
        return rig_bipede(m, L, extras)
    return f


# ---------------------------------------------------------------- patas em volta do corpo
# Pés (x, y) de cada lado, da frente para trás, lidos na vista de cima (y negativo = frente).
PES = {
    "kit_besouro_gelo": {"d": [(0.29, -0.29), (0.37, 0.0), (0.28, 0.3)], "e": [(-0.27, -0.3), (-0.37, 0.0), (-0.28, 0.28)]},
    "kit_besouro_brasa": {"d": [(0.3, -0.27), (0.38, 0.0), (0.3, 0.33)], "e": [(-0.3, -0.27), (-0.38, 0.0), (-0.3, 0.33)]},
    "kit_besouro_musgo": {"d": [(0.31, -0.33), (0.38, -0.03), (0.28, 0.4)], "e": [(-0.33, -0.23), (-0.36, -0.02), (-0.34, 0.38)]},
    # a malha só tem duas patas do lado esquerdo: a do meio não existe
    "kit_casco_coral": {"d": [(0.3, -0.32), (0.4, -0.02), (0.22, 0.38)], "e": [(-0.33, -0.3), (-0.32, 0.0), (-0.34, 0.33)]},
    "kit_caranguejo": {"d": [(0.49, 0.02), (0.44, 0.2), (0.25, 0.37)], "e": [(-0.46, 0.0), (-0.48, 0.22), (-0.36, 0.38)]},
    # quadril e joelho medidos na malha: as três de cada lado saem juntas da frente da barriga
    "kit_lagosta": {"d": [(0.247, -0.142, (0.105, -0.124, 0.212), (0.22, -0.145, 0.192)), (0.269, -0.02, (0.11, -0.063, 0.235), (0.24, -0.048, 0.193)),
                          (0.219, 0.145, (0.08, -0.01, 0.236), (0.211, 0.06, 0.22))],
                    "e": [(-0.272, -0.2, (-0.155, -0.171, 0.241), (-0.243, -0.184, 0.207)), (-0.282, -0.032, (-0.105, -0.068, 0.247), (-0.243, -0.068, 0.205)),
                          (-0.214, 0.14, (-0.075, -0.013, 0.242), (-0.205, 0.052, 0.236))]},
    "kit_eremita": {"d": [(0.25, -0.38), (0.34, -0.25), (0.3, 0.0)], "e": [(-0.31, -0.25), (-0.34, -0.07), (-0.24, 0.1)]},
}
# Garras: da ponta (x, y, z) até o ombro (x, y, z); None = bicho sem garras.
GARRAS = {
    "kit_caranguejo": {"d": [(0.22, -0.18, 0.4), (0.36, -0.26, 0.3), (0.3, -0.33, 0.18), (0.18, -0.33, 0.1)],
                       "e": [(-0.22, -0.18, 0.4), (-0.36, -0.28, 0.27), (-0.24, -0.37, 0.15), (-0.05, -0.38, 0.05)]},
    "kit_lagosta": {"d": [(0.1, -0.2, 0.22), (0.24, -0.24, 0.24), (0.25, -0.36, 0.14), (0.17, -0.44, 0.03)],
                    "e": [(-0.1, -0.2, 0.22), (-0.24, -0.24, 0.24), (-0.25, -0.36, 0.14), (-0.18, -0.44, 0.03)]},
    "kit_eremita": {"d": [(0.1, -0.22, 0.2), (0.17, -0.32, 0.18), (0.12, -0.42, 0.13), (0.0, -0.47, 0.05)],
                    "e": [(-0.14, -0.22, 0.2), (-0.24, -0.32, 0.16), (-0.24, -0.41, 0.1), (-0.17, -0.47, 0.04)]},
}


def rig_kit_patas(nome):
    def f(m, g):
        mn, mx = limites(m)
        z = {"kit_caranguejo": 0.45, "kit_lagosta": 0.32, "kit_eremita": 0.22}.get(nome, mx.z * 0.45)
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "corpo", "cabeca": (0, 0.12, z), "cauda": (0, -0.08, z), "pai": "raiz"},
        ]
        for lado, lista in PES[nome].items():
            for i, (x, y, *juntas) in enumerate(lista):
                p = g.co[min(range(len(g.co)), key=lambda k: (g.co[k].x - x) ** 2 + (g.co[k].y - y) ** 2 + 0.6 * g.co[k].z ** 2)]
                # coxa sai da borda do casco, joelho mais alto que a ponta
                topo = Vector((p.x * 0.5, p.y * 0.72, z * 0.72))
                joelho = topo.lerp(p, 0.55)
                joelho.z = max(joelho.z, topo.z * 0.8)
                if juntas:
                    topo, joelho = map(Vector, juntas)
                ossos += cadeia(f"pata{i + 1}_{lado}", [topo, joelho, p], "corpo")
        if nome in GARRAS:
            for lado, pts in GARRAS[nome].items():
                ossos += cadeia(f"pinca_{lado}", [Vector(p) for p in pts], "corpo")
        else:
            # besouros: cabeça com o chifre, que ergue e chifra
            vs = [v.co for v in m.data.vertices]
            chifre = min(vs, key=lambda v: v.y)
            ossos += cadeia("chifre", [Vector((0, -0.24, z * 0.85)), Vector((0, -0.36, z * 0.8)), Vector(chifre)], "corpo")
        if nome == "kit_lagosta":
            ossos += cadeia("cauda", [Vector((0, 0.05, 0.35)), Vector((0, 0.18, 0.36)), Vector((0, 0.32, 0.34)), Vector((0, 0.49, 0.24))], "corpo")
            for lado, sg in (("d", 1), ("e", -1)):
                ossos += cadeia(f"antena_{lado}", [Vector((sg * 0.05, -0.33, 0.3)), Vector((sg * 0.1, -0.24, 0.5)), Vector((sg * 0.15, 0.0, 0.59))], "corpo")
        return criar_armadura(ossos)
    return f


# ---------------------------------------------------------------- espíritos de névoa
ESPIRITOS = {
    # cauda: da cintura até a ponta; braço: ombro, cotovelo, mão (x, z) de cada lado
    "kit_brumeiro": dict(cintura=(-0.02, 0.45), peito=(-0.03, 0.58), nuca=(-0.06, 0.68), topo=(-0.02, 0.97),
                         cauda=[(-0.02, 0.45), (-0.06, 0.32), (0.03, 0.2), (0.02, 0.02)],
                         d=[(0.12, 0.62), (0.26, 0.55), (0.3, 0.4), (0.3, 0.22)], e=[(-0.14, 0.6), (-0.3, 0.52), (-0.32, 0.42), (-0.35, 0.25)]),
    "kit_fiapo": dict(cintura=(0.0, 0.34), peito=(-0.02, 0.44), nuca=(-0.03, 0.54), topo=(0.04, 0.95),
                      cauda=[(0.0, 0.34), (0.04, 0.17), (0.24, 0.13), (0.35, 0.22), (0.34, 0.04)],
                      d=[(0.1, 0.44), (0.2, 0.45), (0.3, 0.5), (0.4, 0.53)], e=[(-0.12, 0.42), (-0.22, 0.4), (-0.3, 0.42), (-0.4, 0.48)]),
}


def rig_kit_espirito(nome):
    def f(m, g):
        L = ESPIRITOS[nome]
        q = lambda p: ponto(m, p[0], p[1], 0.05)
        ci, pe, nu, to = q(L["cintura"]), q(L["peito"]), q(L["nuca"]), q(L["topo"])
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "coluna", "cabeca": ci, "cauda": pe, "pai": "raiz"},
            {"nome": "peito", "cabeca": pe, "cauda": nu, "pai": "coluna", "liga": True},
            {"nome": "cabeca", "cabeca": nu, "cauda": to, "pai": "peito", "liga": True},
        ]
        ossos += cadeia("cauda", [q(p) for p in L["cauda"]], "raiz")
        if nome == "kit_brumeiro":  # farrapos soltos do lado da cintura: sem osso próprio, iam com a mão
            ossos.append({"nome": "farrapo", "cabeca": q((-0.13, 0.36)), "cauda": q((-0.22, 0.18)), "pai": "cauda_a"})
        for lado in ("d", "e"):
            p = [q(x) for x in L[lado]]
            ossos += [{"nome": f"braco_{lado}_a", "cabeca": p[0], "cauda": p[1], "pai": "peito"},
                      {"nome": f"braco_{lado}_b", "cabeca": p[1], "cauda": p[2], "pai": f"braco_{lado}_a", "liga": True},
                      {"nome": f"mao_{lado}", "cabeca": p[2], "cauda": p[3], "pai": f"braco_{lado}_b", "liga": True}]
        return criar_armadura(ossos)
    return f


# ---------------------------------------------------------------- quatro patas
# pés (x, y) d/e da frente e de trás; corpo: z do meio do tronco no ombro e na anca;
# nuca e focinho (y, z); rabo: pontos (y, z)
QUATRO = {
    "kit_javali_gelo": dict(f=0.1, t=-0.33, corpo=(0.36, 0.36), nuca=(-0.24, 0.36), focinho=(-0.46, 0.27), rabo=[(0.3, 0.46), (0.38, 0.4), (0.48, 0.26)]),
    "kit_javali_brasa": dict(f=0.12, t=-0.3, corpo=(0.34, 0.36), nuca=(-0.22, 0.34), focinho=(-0.47, 0.22), rabo=[(0.31, 0.47), (0.39, 0.4), (0.48, 0.26)]),
    "kit_javali_musgo": dict(f=0.14, t=-0.28, corpo=(0.37, 0.38), nuca=(-0.24, 0.36), focinho=(-0.46, 0.24), rabo=[(0.31, 0.46), (0.4, 0.38), (0.49, 0.25)]),
    "kit_lobo_gelo": dict(corpo=(0.34, 0.34), nuca=(-0.28, 0.42), focinho=(-0.49, 0.32), rabo=[(0.18, 0.38), (0.28, 0.24), (0.48, 0.14)]),
    "kit_lobo_brasa": dict(corpo=(0.33, 0.36), nuca=(-0.27, 0.42), focinho=(-0.49, 0.33), rabo=[(0.24, 0.42), (0.34, 0.28), (0.48, 0.28)]),
    "kit_lobo_musgo": dict(corpo=(0.34, 0.36), nuca=(-0.26, 0.41), focinho=(-0.48, 0.28), rabo=[(0.23, 0.41), (0.33, 0.27), (0.48, 0.25)]),
    "kit_cervo_gelo": dict(corpo=(0.42, 0.4), nuca=(-0.29, 0.66), focinho=(-0.43, 0.61), rabo=[(0.28, 0.44), (0.35, 0.4), (0.43, 0.34)]),
    "kit_cervo_brasa": dict(corpo=(0.4, 0.4), nuca=(-0.31, 0.66), focinho=(-0.44, 0.61), rabo=[(0.31, 0.44), (0.37, 0.4), (0.44, 0.35)]),
    "kit_cervo_musgo": dict(corpo=(0.42, 0.4), nuca=(-0.29, 0.62), focinho=(-0.43, 0.56), rabo=[(0.28, 0.46), (0.36, 0.42), (0.43, 0.36)]),
    "kit_tartaruga": dict(corpo=(0.24, 0.24), nuca=(-0.33, 0.24), focinho=(-0.49, 0.3), rabo=[(0.28, 0.13), (0.38, 0.11), (0.49, 0.08)]),
    "kit_corcel": dict(corpo=(0.38, 0.4), nuca=(-0.33, 0.56), focinho=(-0.49, 0.47), rabo=[(0.2, 0.42), (0.32, 0.38), (0.48, 0.26)]),
    "kit_draco": dict(corpo=(0.18, 0.18), nuca=(-0.33, 0.36), focinho=(-0.49, 0.36), rabo=[(0.12, 0.16), (0.26, 0.08), (0.4, 0.07), (0.49, 0.25)]),
}


OMBRO_LOBO = -0.24
# altura do tornozelo no arquivo
TORNOZELO = {"javali": 0.06, "lobo": 0.055, "cervo": 0.075, "tartaruga": 0.045, "corcel": 0.07, "draco": 0.045}
# estas vieram com uma pata da frente dobrada no ar, encostando só a ponta dos dedos
PATA_NO_AR = {"kit_lobo_gelo": "1_e", "kit_lobo_brasa": "1_d", "kit_lobo_musgo": "1_d", "kit_javali_musgo": "1_d", "kit_cervo_musgo": "1_e"}


def sola_no_pe(m, arm):
    """Abaixo do tornozelo tudo é do pé: calcanhar, esporão e dedo presos na canela furavam o chão quando ela inclinava."""
    for canela, pe in [(f"pata{p}_c", f"pe{p}") for p in FASES_PASSO] + [(f"perna_{l}_b", f"pe_{l}") for l in "de"]:
        if pe not in m.vertex_groups:
            continue
        canela, pe = m.vertex_groups[canela].index, m.vertex_groups[pe]
        alto = arm.data.bones[pe.name].head_local.z
        meus = [(v, g.weight) for v in m.data.vertices for g in v.groups if g.group == canela and g.weight > 0.01]
        chao = min(v.co.z for v, _ in meus)
        for v, w in meus:
            passa = w * suave((alto - v.co.z) / (0.5 * (alto - chao)))
            if passa > 0.01:
                m.vertex_groups[canela].add([v.index], w - passa, 'REPLACE')
                pe.add([v.index], passa, 'ADD')


def apoiar_patas(m, arm, no_ar=None):
    """Põe os quatro pés no chão e grava isso na malha e no repouso do esqueleto (as animações partem
    daí). A pata que veio dobrada no ar (`no_ar`) também se desdobra: o pé deita igual ao do par. A perna que a foto
    encurtou e nem esticada chega ao chão cresce por igual até pisar."""
    sola_no_pe(m, arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for b in arm.data.edit_bones:
        if b.name.startswith(("pata", "pe1_", "pe2_")):
            b.use_connect = False  # solto, o osso pode andar para esticar a perna
    bpy.ops.object.mode_set(mode='OBJECT')
    esq = Esqueleto(arm)
    po = esq.pose({})
    grupos = {g.index: g.name for g in m.vertex_groups}
    dono = {}
    for v in m.data.vertices:
        g = max(v.groups, key=lambda g: g.weight)
        dono.setdefault(grupos[g.group], []).append((v.co, [(grupos[x.group], x.weight) for x in v.groups]))
    for pata in FASES_PASSO:
        pe = f"pe{pata}"
        ossos = [f"pata{pata}_{s_}" for s_ in "abc"]
        alvo = esq.rep[pe].translation.copy()
        inclina = 0.0
        tam = lambda p_: sum(esq.comp[f"pata{p_}_{s_}"] for s_ in "abc")

        def esticar(quanto):  # cada junta anda um pouco ao longo do osso de cima
            for pai, filho in zip(ossos, ossos[1:] + [pe]):
                v = esq.rep[pai].to_quaternion() @ Vector((0, esq.comp[pai] * quanto, 0))
                po[filho][1] = po[filho][1] + esq.rep[filho].to_quaternion().inverted() @ v
        if pata == no_ar:
            par = f"pe{pata[:2]}" + ("d" if pata[2] == "e" else "e")
            alvo.z = esq.rep[par].translation.z
            # dobrada, a perna saiu mais curta que a do par: estica até o mesmo tamanho
            esticar(max(0.0, min(1.45, tam(par[2:]) / tam(pata)) - 1.0))
            d = esq_ponta_repouso(esq, pe) - esq.rep[pe].translation
            dp = esq_ponta_repouso(esq, par) - esq.rep[par].translation
            inclina = math.atan2(dp.z, dp.y) - math.atan2(d.z, d.y)  # em volta de X: não torce para dentro
        for volta in range(20):
            M = esq.fk(po)
            esq.alcancar(po, M, ossos, alvo, {o: (X,) for o in ossos}, 60)
            M[pe] = esq.matriz(po, pe, M)
            quer = Quaternion(X, inclina) @ esq.rep[pe].to_quaternion()
            esq.gira_mundo(po, M, pe, quer @ M[pe].to_quaternion().inverted())
            M = esq.fk(po)
            T = {n: M[n] @ esq.rep[n].inverted() for n in M}
            pontos, canela = ([sum(((T[n] @ c) * w for n, w in ws), Vector()) / sum(w for _, w in ws) for c, ws in dono.get(o, [])] for o in (pe, ossos[-1]))
            sobra = sum(sorted(q.z for q in pontos + canela)[:3]) / 3  # o calcanhar às vezes é da canela
            if pata == no_ar and volta < 5:
                # deita a sola: a frente e o fundo do pé na mesma altura
                ys = sorted(q.y for q in pontos)
                a, b = ys[0] + (ys[-1] - ys[0]) * 0.3, ys[0] + (ys[-1] - ys[0]) * 0.7
                fr = min((q for q in pontos if q.y < a), key=lambda q: q.z)
                tr = min((q for q in pontos if q.y > b), key=lambda q: q.z)
                inclina += 0.8 * math.atan2(fr.z - tr.z, tr.y - fr.y)
            alvo.z = max(0.02, alvo.z - sobra)
            if sobra > 0.004:  # a perna não alcança tão à frente: traz o pé para debaixo do ombro
                alvo.y += 0.3 * (esq.rep[ossos[0]].translation.y - alvo.y)
                if volta > 9:  # nem assim: cresce o que falta e um dedo mais, para o joelho não ficar duro
                    esticar((sobra + 0.008) / tam(pata))
    gravar_repouso(m, arm, po)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='EDIT')
    for pata in FASES_PASSO:  # os ossos têm o tamanho da perna esticada: é por eles que os clipes acham o tornozelo
        for pai, filho in zip("abc", ("b", "c", None)):
            o = arm.data.edit_bones[f"pata{pata}_{pai}"]
            o.length = (arm.data.edit_bones[f"pata{pata}_{filho}" if filho else f"pe{pata}"].head - o.head).length
    bpy.ops.object.mode_set(mode='OBJECT')


def gravar_repouso(m, arm, po):
    """A pose `po` vira a malha e o repouso do esqueleto."""
    for pb in arm.pose.bones:
        pb.rotation_quaternion = po[pb.name][0]
        pb.location = po[pb.name][1]
    bpy.context.view_layer.update()
    bpy.ops.object.select_all(action='DESELECT')
    m.select_set(True)
    bpy.context.view_layer.objects.active = m
    bpy.ops.object.modifier_apply(modifier="Armature")
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    m.modifiers.new("Armature", 'ARMATURE').object = arm


def rig_kit_quatro(nome):
    def f(m, g):
        L = QUATRO[nome]
        vs = [v.co for v in m.data.vertices]
        lim = L.get("lim", {"kit_draco": 0.17, "bic_brasalisco": 0.2}.get(nome, 0.36))  # atrás disso, no chão, é rabo
        dentro = L.get("dentro", 0.01)  # quem arrasta a barriga: mais perto do meio que isso não é pé
        baixos = [v for v in vs if v.z < (0.09 if L.get("torto") else 0.05) and v.y < lim and abs(v.x) > dentro]
        ys = sorted(v.y for v in baixos)
        ymeio = (ys[len(ys) // 20] + ys[-1 - len(ys) // 20]) / 2
        pes = {}
        for lado, sx in (("d", 1), ("e", -1)):
            for fr, sy in (("1", -1), ("2", 1)):
                q = [v for v in baixos if v.x * sx > dentro and (v.y - ymeio) * sy > 0]
                if not q:  # pata levantada (o cervo da floresta anda na foto)
                    q = [min((v for v in vs if v.x * sx > 0.03 and (v.y - ymeio) * sy > 0.05 and v.y < lim), key=lambda v: v.z)]
                c = sum(q, Vector()) / len(q)
                pes[(fr, lado)] = Vector((c.x, c.y, min(v.z for v in q)))
        yf = (pes[("1", "d")].y + pes[("1", "e")].y) / 2
        yt = (pes[("2", "d")].y + pes[("2", "e")].y) / 2
        ombro, anca = Vector((0, yf, L["corpo"][0])), Vector((0, yt, L["corpo"][1]))
        meio = (ombro + anca) / 2
        nuca = Vector((0, *L["nuca"]))
        base = Vector((0, min(yf - 0.02, nuca.y + 0.1), ombro.z + 0.03))
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "quadril", "cabeca": anca, "cauda": meio, "pai": "raiz"},
            {"nome": "peito", "cabeca": meio, "cauda": base, "pai": "quadril", "liga": True},
            {"nome": "pescoco", "cabeca": base, "cauda": nuca, "pai": "peito", "liga": True},
            {"nome": "cabeca", "cabeca": nuca, "cauda": Vector((0, *L["focinho"])), "pai": "pescoco", "liga": True},
        ]
        if "cervo" in nome:
            for lado, sg in (("d", 1), ("e", -1)):  # galhada: presa na cabeça
                ossos.append({"nome": f"galho_{lado}", "cabeca": nuca + Vector((sg * 0.04, 0.02, 0.06)),
                              "cauda": Vector((sg * 0.2, nuca.y + 0.12, 0.9)), "pai": "cabeca"})
        if "lobo" in nome or nome in ("kit_corcel", "fau_lhama"):  # orelhas: o ponto mais alto de cada lado da nuca
            for lado, sg in (("d", 1), ("e", -1)):
                perto = [v for v in vs if v.x * sg > 0.012 and abs(v.y - nuca.y) < 0.09 and abs(v.x) < 0.1]
                bico = max(perto, key=lambda v: v.z)
                ossos.append({"nome": f"orelha_{lado}", "cabeca": bico.lerp(nuca, 0.45), "cauda": Vector(bico), "pai": "cabeca"})
        ossos += cadeia("rabo", [Vector((0, *p)) for p in L["rabo"]], "quadril")
        for (fr, lado), p in pes.items():
            corpo_z = L["corpo"][0 if fr == "1" else 1]
            topo = Vector((p.x * L.get("junta", 0.8), p.y, corpo_z * 0.92))
            if f"{fr}_{lado}" in L.get("dobra", {}):  # perna encolhida na foto: com as juntas nas dobras da malha ela desdobra até o chão
                topo.yz = L["dobra"][f"{fr}_{lado}"][0]
                pts = [topo]
                for y, z_ in L["dobra"][f"{fr}_{lado}"][1:]:
                    xs = [v.x for v in vs if (v.y - y) ** 2 + (v.z - z_) ** 2 < 0.03 ** 2 and v.x * p.x > 0.03 * abs(p.x)]
                    pts.append(Vector(((min(xs) + max(xs)) / 2, y, z_)))
                pts.insert(2, pts[1].lerp(pts[2], 0.55))
                ossos += cadeia(f"pata{fr}_{lado}", pts, "peito" if fr == "1" else "quadril")
                ossos.append({"nome": f"pe{fr}_{lado}", "cabeca": pts[-1], "cauda": Vector((p.x, p.y - 0.06, p.z + 0.012)), "pai": f"pata{fr}_{lado}_c", "liga": True})
                continue
            if nome.startswith("kit_lobo") and fr == "1":
                topo.y = OMBRO_LOBO  # os lobos vieram com as patas da frente esticadas adiante do ombro
            # joelho no meio da perna de verdade (centro dos vértices dessa altura, perto do pé)
            pts = [topo]
            for k in (0.58, 0.26):
                z_ = p.z + (topo.z - p.z) * k
                fat = [v for v in vs if abs(v.z - z_) < 0.03 and (v.x - p.x) ** 2 + (v.y - p.y) ** 2 < 0.13 ** 2 and v.x * p.x > 0]
                c = sum(fat, Vector()) / len(fat) if fat else p
                pts.append(Vector((c.x, c.y, z_)))
            # tornozelo (na pata dobrada no ar é mais alto) e um osso só do pé, do tornozelo até a ponta dos dedos
            no_ar = PATA_NO_AR.get(nome) == f"{fr}_{lado}"
            alto = (p.z if L.get("torto") else 0.0) + TORNOZELO[nome.split("_")[1]] * ((1.15 if "cervo" in nome else 1.9) if no_ar else 1.0)
            perto = [v for v in vs if (v.x - p.x) ** 2 + (v.y - p.y) ** 2 < 0.1 ** 2 and v.x * p.x > 0 and v.z < alto + 0.02]
            fat = [v for v in perto if abs(v.z - alto) < 0.02]
            tornozelo = sum(fat, Vector()) / len(fat)
            tornozelo.z = alto
            if pts[-1].z < alto + 0.03:
                pts[-1] = pts[-2].lerp(tornozelo, 0.55)
            pts.append(tornozelo)
            if no_ar:
                dedo = Vector(min(perto, key=lambda v: v.z))
            else:
                dedo = Vector((p.x, min(v.y for v in perto if v.z < min(w.z for w in perto) + 0.03), p.z + 0.012))
            ossos += cadeia(f"pata{fr}_{lado}", pts, "peito" if fr == "1" else "quadril")
            ossos.append({"nome": f"pe{fr}_{lado}", "cabeca": tornozelo, "cauda": dedo, "pai": f"pata{fr}_{lado}_c", "liga": True})
        if nome == "kit_draco":
            for lado, sg in (("d", 1), ("e", -1)):
                ossos += cadeia(f"asa_{lado}", [Vector((sg * 0.09, -0.14, 0.27)), Vector((sg * 0.145, 0.0, 0.31)), Vector((sg * 0.12, 0.19, 0.42))], "peito")
        return criar_armadura(ossos)
    return f


# ================================================================ animações
def golpe_garras(t):
    """Entes e fungos: um braço varre depois do outro, com o tronco torcendo (duas garradas; a segunda acerta)."""
    P = Pose()
    um = curva(t, [(0, 0), (0.2, 1), (0.34, -0.7), (0.5, -0.2), (1, 0)])
    dois = curva(t, [(0, 0), (0.2, 0), (0.47, 1), (GOLPE, 1), (GOLPE + 0.07, -1), (0.85, -0.7), (1, 0)])
    for lado, sg, k in (("e", -1, um), ("d", 1, dois)):
        braco(P, lado, sg, frente=0.5 + 1.0 * max(0, -k) + 1.3 * max(0, k), abre=0.9 * max(0, k) + 0.1, cotovelo=0.9 * max(0, k) + 0.2)
        perna(P, lado, coxa=0.2 * max(0, -k), joelho=0.18 + 0.1 * max(0, -k), sg=sg)
    tronco(P, frente=0.12 + 0.2 * max(0, -dois), giro=0.45 * dois - 0.35 * um)
    return P


BASE_BIPEDE = {
    # ataque, peso, curvado, balanço dos braços, andar e correr (quadros, no chão, meio passo, altura do pé)
    "kit_ente_gelo": (golpe_garras, 0.9, 0.05, 0.3, (22, 0.6, 0.125, 0.06), None),
    "kit_ente_brasa": (golpe_garras, 0.8, 0.06, 0.32, (22, 0.6, 0.125, 0.06), None),
    "kit_ente_musgo": (golpe_garras, 0.9, 0.05, 0.3, (22, 0.6, 0.125, 0.06), None),
    "kit_vulcao": (golpe_marreta, 1.0, 0.08, 0.16, (28, 0.62, 0.1, 0.04), None),
    "kit_fungo_gelo": (golpe_garras, 0.5, 0.05, 0.3, (20, 0.6, 0.11, 0.06), (16, 0.42, 0.14, 0.09)),
    "kit_fungo_musgo": (golpe_garras, 0.5, 0.05, 0.3, (20, 0.6, 0.11, 0.06), (16, 0.42, 0.14, 0.09)),
    "kit_peixe_homem": (golpe_bote, 0.3, 0.08, 0.35, (20, 0.6, 0.13, 0.06), (15, 0.38, 0.18, 0.1)),
}


def anim_kit_bipede(nome):
    ataque, peso, curvado, bal, andar, correr = BASE_BIPEDE[nome]
    molas = [Mola([f"braco_{l}_b", f"mao_{l}"], 3.0, 0.45, 0.8) for l in "de"] + [Mola(["cabeca"], 3.2, 0.5, 0.6)]
    pedra = nome in ("kit_vulcao", "kit_golem_minerio")
    return anim_dois_fluida(nome, andar, correr, ataque, peso, curvado, bal, molas=() if pedra else molas, pedra=pedra)


# (quadros do ciclo, fração no chão, meio passo, altura do pé): andar e correr
MARCHA_PATAS = {
    "kit_caranguejo": ((18, 0.56, 0.085, 0.06), (11, 0.48, 0.115, 0.07)),
    "kit_lagosta": ((18, 0.56, 0.08, 0.05), (11, 0.48, 0.1, 0.06)),
    "kit_eremita": ((14, 0.55, 0.07, 0.05), (9, 0.46, 0.09, 0.05)),
}
MARCHA_BESOURO = ((20, 0.58, 0.08, 0.06), (13, 0.5, 0.115, 0.07))
# Várias patas vieram da foto no ar: o corpo desce e empina até todas alcançarem o chão, e pinça e chifre não entram nele.
POSTURA_PATAS = {
    "kit_caranguejo": dict(baixa=0.15, empina=0.14, chao={"pinca_d_a": 0.02, "pinca_e_a": 0.02}),
    "kit_lagosta": dict(baixa=0.1, empina=0.1, chao={"pinca_d_a": 0.02, "pinca_e_a": 0.02, "cauda_a": 0.0}),
    "kit_eremita": dict(baixa=0.02, empina=0.04, chao={"pinca_d_a": 0.005, "pinca_e_a": 0.005}),
    "kit_besouro_gelo": dict(baixa=0.025, chao={"chifre_a": 0.0}),
    "kit_besouro_brasa": dict(baixa=0.025, chao={"chifre_a": 0.0}),
    "kit_besouro_musgo": dict(baixa=0.03, chao={"chifre_a": 0.0}),
    "kit_casco_coral": dict(baixa=0.04, chao={"chifre_a": 0.0}),
}


def extras_patas(nome):
    """Besouros chifram; caranguejo, lagosta e eremita batem com as garras."""
    def extras(P, t, prep, vai, acao):
        n = {"parado": 3, "andar": 1, "correr": 1}.get(acao, 1)
        if nome not in GARRAS:
            P.gira("chifre_a", X, 0.04 * onda(t, n) + 0.35 * prep - 0.6 * vai)
            P.gira("chifre_b", X, 0.03 * onda(t, n, 0.2) + 0.15 * prep - 0.25 * vai)
            return
        for lado, sg in LADOS:
            estala = pulso(t, 0.3 if sg > 0 else 0.36, 0.035) + pulso(t, 0.43 if sg > 0 else 0.8, 0.035) if acao == "parado" else 0.0
            # ergue e abre no preparo; fecha e crava no golpe
            P.gira(f"pinca_{lado}_a", X, -0.06 * onda(t, n, 0.25 * sg) - 0.75 * prep - 0.1 * vai)
            P.gira(f"pinca_{lado}_a", Z, sg * (0.3 * prep - 0.15 * vai + 0.06 * onda(t, n, 0.1)))
            P.gira(f"pinca_{lado}_b", X, -0.4 * prep)
            P.gira(f"pinca_{lado}_c", Z, sg * (0.24 * estala + 0.35 * prep - 0.1 * vai))
            if nome == "kit_lagosta":
                P.gira(f"antena_{lado}_a", X, 0.14 * onda(t, n, 0.2 * sg))
                P.gira(f"antena_{lado}_a", Y, 0.1 * onda(t, n, 0.3 * sg + 0.2))
        if nome == "kit_lagosta":
            for i, s_ in enumerate("abc"):
                P.gira(f"cauda_{s_}", X, 0.05 * onda(t, n, -0.12 * i) - 0.18 * prep + 0.12 * vai)
    return extras


def anim_kit_patas(nome):
    andar, correr = MARCHA_PATAS.get(nome, MARCHA_BESOURO)
    molas = [Mola([f"pinca_{l}_b", f"pinca_{l}_c"], 4.0, 0.5, 0.8) for l in "de"]
    molas += [Mola([f"antena_{l}_a", f"antena_{l}_b"], 1.8, 0.2, 1.3) for l in "de"] + [Mola(["cauda_a", "cauda_b", "cauda_c"], 2.4, 0.35)]
    return anim_volta_fluida(nome, andar, correr, extras_patas(nome), nome not in GARRAS, molas, **POSTURA_PATAS.get(nome, {}))


def anim_kit_espirito(nome):
    alegre = nome == "kit_fiapo"

    def fn(arm):
        def corpo(P, t, k=1.0, inclina=0.0, n=1):
            P.move("raiz", (0.015 * k * onda(t, 1, 0.25), 0, 0.025 * k * onda(t, n)))
            for i, s_ in enumerate("abcd"):
                f = n * t - 0.16 * i
                P.gira(f"cauda_{s_}", Y, 0.16 * k * math.sin(TAU * f) * (0.6 + 0.4 * i))
                P.gira(f"cauda_{s_}", X, 0.12 * k * math.cos(TAU * f) - inclina * 0.5)
            P.gira("coluna", X, inclina)
            P.gira("coluna", Y, 0.05 * k * onda(t, 1, 0.1))
            P.gira("cabeca", Y, 0.08 * k * onda(t, 1, 0.35))
            P.gira("cabeca", X, -inclina * 0.6)

        def maos(P, t, frente=0.2, abre=0.0, cot=0.2, k=1.0):
            for lado, sg in LADOS:
                f = 0.08 * k * onda(t, 1, 0.3 if sg > 0 else 0.55)
                braco(P, lado, sg, frente=frente + f, abre=abre + f, cotovelo=cot)

        def parado(t):
            P = Pose()
            corpo(P, t)
            maos(P, t)
            if alegre:  # acena com a mão direita de vez em quando
                a = pulso(t, 0.6, 0.25)
                P.gira("braco_d_a", Y, -0.7 * a)
                P.gira("mao_d", Y, 0.6 * a * onda(t, 7))
            return P

        def andar(t):
            P = Pose()
            corpo(P, t, 1.3, 0.32, 1)
            maos(P, t, frente=-0.35, abre=0.25, k=1.5)
            if alegre:
                P.gira("coluna", Z, 0.2 * onda(t))
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.45, 1), (GOLPE, 1), (GOLPE + 0.06, 0), (1, 0)])
            vai = curva(t, [(0, 0), (GOLPE, 0), (GOLPE + 0.06, 1), (0.8, 1), (1, 0)])
            corpo(P, t, 1.0, -0.35 * prep + 0.5 * vai, 2)
            maos(P, t, frente=0.6 * prep + 1.5 * vai, abre=1.0 * prep - 0.2 * vai, cot=0.6 * prep)
            P.move("raiz", (0, 0.05 * prep - 0.14 * vai, 0.05 * prep))
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.18, 1), (1, 0)])
            corpo(P, t, 1.0 + k, -0.4 * k, 2)
            maos(P, t, abre=0.6 * k)
            return P

        def morrer(t):
            P = Pose()
            k = curva(t, [(0, 0), (1, 1)])
            corpo(P, t, 2.0 * (1 - k), 0.9 * k, 3)
            maos(P, t, frente=0.6 * k, abre=0.3 * k)
            P.move("raiz", (0, 0, -0.35 * k))
            P.gira("raiz", Z, 2.5 * k)
            return P

        esq = Esqueleto(arm)
        molas = [Mola([f"cauda_{s_}" for s_ in "abcd"], 1.6, 0.3, 1.2), Mola(["farrapo"], 1.8, 0.3, 1.3), Mola(["cabeca"], 2.6, 0.4, 0.8)]
        molas += [Mola([f"braco_{l}_b", f"mao_{l}"], 2.2, 0.35) for l in "de"]
        for acao, quadros, pose, laco in (("parado", 80, parado, True), ("andar", 44, andar, True), ("atacar", 36, atacar, False),
                                          ("dano", 16, dano, False), ("morrer", 46, morrer, False)):
            amostrar_fluido(arm, acao, quadros, pose, laco, molas=molas, esq=esq, cai=False)
    return fn


# ataque, peso, quanto abaixa a cabeça parado, andar e correr (quadros, no chão, meio passo, altura do pé), corrida
MARCHA_QUATRO = {
    "javali": ("cabecada", 0.8, 0.7, (18, 0.62, 0.1, 0.05), (15, 0.36, 0.15, 0.08), FASES_GALOPE),
    "lobo": ("bote", 0.2, 0.8, (18, 0.62, 0.13, 0.06), (17, 0.31, 0.2, 0.1), FASES_GALOPE),
    "cervo": ("cabecada", 0.2, 0.8, (22, 0.62, 0.13, 0.08), (18, 0.32, 0.2, 0.13), FASES_GALOPE),
    "tartaruga": ("mordida", 1.0, 0.25, (24, 0.64, 0.085, 0.045), (14, 0.5, 0.11, 0.06), FASES_TROTE),
    "corcel": ("cabecada", 0.2, 0.8, (22, 0.62, 0.14, 0.07), (17, 0.29, 0.21, 0.11), FASES_GALOPE),
    "draco": ("mordida", 0.3, 0.3, (20, 0.6, 0.09, 0.05), (14, 0.34, 0.13, 0.07), FASES_GALOPE),
}


# gestos de descanso de cada bicho; o corcel empina quando o jogador monta
GESTOS_QUATRO = {"javali": ("fucar",), "lobo": ("farejar", "uivar"), "cervo": ("pastar",), "corcel": ("pastar", "empinar")}


def asas(P, acao, t):
    """Draco: as asas batem uma vez por salto, abrem no preparo do golpe e se ajeitam parado."""
    bate = {"andar": 0.2 + 0.12 * onda(t, 2), "correr": 0.7 + 0.65 * onda(t, 1, -0.4), "parado": 0.06 + 0.04 * onda(t, 4) + 0.5 * pulso(t, 0.7, 0.06),
            "atacar": curva(t, [(0, 0), (0.42, 1.2), (GOLPE + 0.06, 0.2), (0.7, 0.35), (1, 0)])}.get(acao, 0.4 * pulso(t, 0.25, 0.25))
    for lado, sg in LADOS:
        P.gira(f"asa_{lado}_a", Y, -sg * 0.8 * bate)
        P.gira(f"asa_{lado}_b", Y, -sg * 0.4 * bate)


# o que só alguns têm por cima das poses comuns
EXTRA_QUATRO = {"draco": asas}
# rente ao chão, de pernas para os lados
ABERTAS = set()


def anim_kit_quatro(nome):
    bicho = nome.split("_")[1]
    ataque, peso, pasta, andar, correr, fases = MARCHA_QUATRO[bicho]
    molas = [Mola([f"rabo_{s_}" for s_ in "abc"], 2.2, 0.4, 0.8 if bicho in ("javali", "draco") else 1.0), Mola(["orelha_d", "orelha_e"], 4.5, 0.25, 1.5),
             Mola(["cabeca"], 3.5, 0.5, 0.5), Mola(["asa_d_b", "asa_e_b"], 2.6, 0.35, 1.2)]
    return anim_quatro_fluida(nome, Marcha(*andar, FASES_PASSO), Marcha(*correr, fases), ataque, fases is FASES_GALOPE, peso,
                              molas, EXTRA_QUATRO.get(bicho), pasta, GESTOS_QUATRO.get(bicho, ()), bicho in ABERTAS)


for _n in BIPEDES_KIT:
    CRIATURAS[_n] = {"rig": rig_kit_bipede(_n), "anim": anim_kit_bipede(_n)}
for _n in PES:
    CRIATURAS[_n] = {"rig": rig_kit_patas(_n), "anim": anim_kit_patas(_n)}
for _n in ESPIRITOS:
    CRIATURAS[_n] = {"rig": rig_kit_espirito(_n), "anim": anim_kit_espirito(_n)}
for _n in QUATRO:
    CRIATURAS[_n] = {"rig": rig_kit_quatro(_n), "anim": anim_kit_quatro(_n)}


def pesar_soltos(m):
    """Vértice que sobrou sem peso (pontinha solta da malha) copia do vizinho mais perto que tem."""
    com = [v for v in m.data.vertices if len(v.groups)]
    for v in [v for v in m.data.vertices if not len(v.groups)]:
        viz = min(com, key=lambda o: (o.co - v.co).length_squared)
        for gr in viz.groups:
            m.vertex_groups[gr.group].add([v.index], gr.weight, 'REPLACE')


# quando o peso por calor falha com o voxel padrão (malha com fios soltos), outro tamanho costuma passar
VOXEL = {}


def construir_kit(nome, origem, destino, voxel=0.01):
    voxel = VOXEL.get(nome, voxel)
    m = importar(os.path.join(origem, nome + ".glb"))
    g = Grafo(m, voxel=voxel)
    arm = CRIATURAS[nome]["rig"](m, g)
    info = pesar(m, arm, g)
    pesar_soltos(m)
    soldar_pesos(m)  # antes de mexer no repouso: senão as emendas da textura já saem abertas daqui
    if nome in QUATRO:
        apoiar_patas(m, arm, PATA_NO_AR.get(nome))
    if "ajuste" in CRIATURAS[nome]:
        CRIATURAS[nome]["ajuste"](m, arm)
    CRIATURAS[nome]["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("KIT", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks], info)


if __name__ == "__main__":
    _nomes = sys.argv[3:] or (list(BIPEDES_KIT) + list(PES) + list(ESPIRITOS) + list(QUATRO))
    for _n in _nomes:
        construir_kit(_n, sys.argv[1], sys.argv[2])
