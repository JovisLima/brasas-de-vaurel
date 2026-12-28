# Esqueletos e animações dos 16 inimigos dos kits do Tripo de dezembro (tools/separar_kit_inimigos.py): dois
# por bioma. Aproveita as passadas de anim_fluida.py (pés presos ao chão) e as poses de kit_criaturas.py;
# aqui ficam as medidas de cada um e os corpos que faltavam: quem voa, a serpente e a planta.
#
# Rodar sem abrir o Blender (pip install bpy):
#   python3 tools/blender/kit_inimigos.py <pasta com os .glb sem esqueleto> assets/modelos/tripo [nomes...]
import os
import sys

_aqui = os.path.dirname(os.path.abspath(__file__))
_eh_principal, __name__ = __name__ == "__main__", "kit_inimigos"
for _f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py"):
    exec(open(os.path.join(_aqui, _f), encoding="utf-8").read(), globals())
if _eh_principal:
    __name__ = "__main__"

# ---------------------------------------------------------------- medidas
BIPEDES_NOVOS = {
    "kit_espantalho": dict(quadril_z=0.42, peito_z=0.6, pescoco_z=0.76, topo_z=0.95, perna_x=0.09, joelho_x=0.14, joelho_z=0.24,
                           tornozelo_z=0.08, pe_x=0.17, ombro=(0.13, 0.67), cotovelo=(0.28, 0.61), pulso=(0.39, 0.54), mao=(0.45, 0.42)),
    "kit_golem_minerio": dict(quadril_z=0.36, peito_z=0.54, pescoco_z=0.7, topo_z=0.86, perna_x=0.12, joelho_x=0.17, joelho_z=0.21,
                              tornozelo_z=0.07, pe_x=0.2, ombro=(0.25, 0.7), cotovelo=(0.36, 0.56), pulso=(0.42, 0.41), mao=(0.41, 0.25)),
    # a clava de sal é a mão do lado x < 0
    "kit_marujo_sal": dict(quadril_z=0.46, peito_z=0.62, pescoco_z=0.78, topo_z=0.93, perna_x=0.08, joelho_x=0.15, joelho_z=0.27,
                           tornozelo_z=0.08, pe_x=0.21, ombro=(0.17, 0.74), cotovelo=(0.3, 0.65), pulso=(0.4, 0.53), mao=(0.46, 0.42),
                           so_e=dict(ombro=(0.17, 0.72), cotovelo=(0.29, 0.62), pulso=(0.36, 0.47), mao=(0.38, 0.22))),
    "kit_ieti": dict(quadril_z=0.36, peito_z=0.52, pescoco_z=0.68, topo_z=0.88, perna_x=0.11, joelho_x=0.18, joelho_z=0.2,
                     tornozelo_z=0.06, pe_x=0.21, ombro=(0.25, 0.68), cotovelo=(0.37, 0.49), pulso=(0.41, 0.33), mao=(0.4, 0.2)),
}
BIPEDES_KIT.update(BIPEDES_NOVOS)
BASE_BIPEDE.update({
    "kit_espantalho": (golpe_garras, 0.2, 0.08, 0.34, (20, 0.6, 0.12, 0.07), (15, 0.4, 0.16, 0.1)),
    "kit_golem_minerio": (golpe_marreta, 1.0, 0.07, 0.16, (28, 0.62, 0.1, 0.04), None),
    "kit_marujo_sal": (golpe_soco("e"), 0.6, 0.06, 0.24, (22, 0.6, 0.12, 0.06), (17, 0.42, 0.15, 0.08)),
    "kit_ieti": (golpe_garras, 0.9, 0.1, 0.3, (24, 0.6, 0.11, 0.05), (17, 0.44, 0.14, 0.08)),
})
VOXEL.update({"kit_aranha_musgo": 0.012, "kit_ieti": 0.012, "kit_jacare_lodo": 0.012, "kit_espantalho": 0.008})
# lim, dentro e junta: até onde (y) um vértice no chão é pé, a barriga que arrasta e o ombro das pernas abertas;
# torto: veio com um pé mais alto que o outro (apoiar_patas nivela); dobra: quadril, joelho e tornozelo (y, z) da perna encolhida
QUATRO_NOVOS = {
    "kit_lagarto_gola": dict(corpo=(0.22, 0.22), nuca=(-0.35, 0.37), focinho=(-0.49, 0.38), rabo=[(0.07, 0.24), (0.27, 0.16), (0.5, 0.1)], lim=0.2, junta=0.55, torto=True,
                             dobra={"2_e": [(0.003, 0.205), (-0.052, 0.16), (0.032, 0.088)], "2_d": [(-0.005, 0.195), (-0.062, 0.135), (0.038, 0.062)]}),
    "kit_tatu_rocha": dict(corpo=(0.2, 0.2), nuca=(-0.33, 0.24), focinho=(-0.49, 0.17), rabo=[(0.17, 0.17), (0.33, 0.1), (0.5, 0.05)], lim=0.25, junta=0.7),
    "kit_salamandra": dict(corpo=(0.17, 0.17), nuca=(-0.35, 0.21), focinho=(-0.49, 0.21), rabo=[(0.05, 0.17), (0.26, 0.09), (0.5, 0.03)], lim=0.12, junta=0.55, torto=True,
                           dobra={"2_e": [(-0.02, 0.165), (-0.072, 0.105), (0.003, 0.042)], "2_d": [(-0.025, 0.16), (-0.078, 0.103), (0.003, 0.037)]}),
    "kit_tigre_gelo": dict(corpo=(0.27, 0.27), nuca=(-0.36, 0.31), focinho=(-0.49, 0.24), rabo=[(0.22, 0.3), (0.33, 0.15), (0.5, 0.11)]),
    "kit_jacare_lodo": dict(corpo=(0.13, 0.13), nuca=(-0.24, 0.14), focinho=(-0.49, 0.12), rabo=[(0.22, 0.13), (0.35, 0.08), (0.49, 0.04)], lim=0.24, dentro=0.14, junta=0.5),
}
QUATRO.update(QUATRO_NOVOS)
TORNOZELO.update({"lagarto": 0.045, "tatu": 0.045, "salamandra": 0.04, "tigre": 0.055, "jacare": 0.03})
MARCHA_QUATRO.update({
    "lagarto": ("mordida", 0.2, 0.3, (18, 0.6, 0.09, 0.05), (13, 0.36, 0.14, 0.07), FASES_TROTE),
    "tatu": ("cabecada", 0.8, 0.4, (18, 0.62, 0.08, 0.045), (13, 0.42, 0.12, 0.06), FASES_GALOPE),
    "salamandra": ("mordida", 0.5, 0.25, (20, 0.6, 0.08, 0.045), (14, 0.45, 0.11, 0.055), FASES_TROTE),
    "tigre": ("bote", 0.4, 0.7, (20, 0.62, 0.12, 0.05), (17, 0.31, 0.19, 0.09), FASES_GALOPE),
    "jacare": ("mordida", 0.8, 0.1, (20, 0.62, 0.045, 0.03), (13, 0.5, 0.05, 0.035), FASES_TROTE),
})
GESTOS_QUATRO["tigre"] = ("farejar",)


def de_costas(P, acao, t):
    """Corpo largo e chato: de lado ficava em pé na borda, então termina de barriga para cima."""
    if acao == "morrer":
        P.gira("raiz", Y, 1.3 * curva(t, [(0, 0), (0.3, 0), (0.7, 1), (1, 1)]))


EXTRA_QUATRO["jacare"] = de_costas
ABERTAS.add("jacare")

# quem voa: corpo (fim do rabo, cintura, peito, nuca, focinho); asas, cada uma (lado d, lado e) da base para a
# ponta; pernas: ponta de cada uma, traçada na malha até o corpo. rabo_z: quanto virar o abdome para trás.
VOADORES = {
    "kit_vespa": dict(corpo=[(0.24, 0.2, 0.03), (0.05, 0.07, 0.32), (0.02, -0.02, 0.4), (0.02, -0.12, 0.41), (0.02, -0.22, 0.36)],
                      asas=[([(0.09, 0.03, 0.44), (0.28, 0.09, 0.55), (0.49, 0.15, 0.65)], [(-0.06, 0.03, 0.44), (-0.27, 0.07, 0.51), (-0.49, 0.11, 0.57)]),
                            ([(0.09, 0.05, 0.41), (0.28, 0.1, 0.43), (0.48, 0.12, 0.43)], [(-0.06, 0.05, 0.41), (-0.24, 0.07, 0.38), (-0.42, 0.08, 0.35)])],
                      pernas=dict(d=[(0.18, -0.28, 0.09), (0.33, -0.09, 0.04)], e=[(-0.18, -0.18, 0.1), (-0.19, 0.04, 0.02), (-0.03, 0.28, 0.02)]),
                      inseto=True, ferrao=True, rabo_z=0.65),
    "kit_mosquito": dict(corpo=[(0.06, 0.34, 0.1), (-0.01, 0.1, 0.36), (-0.03, -0.02, 0.45), (-0.03, -0.14, 0.45), (-0.02, -0.35, 0.27)],
                         asas=[([(0.03, 0.0, 0.52), (0.22, 0.07, 0.64), (0.41, 0.14, 0.76)], [(-0.1, 0.0, 0.52), (-0.33, 0.06, 0.55), (-0.57, 0.11, 0.56)]),
                               ([(0.03, 0.02, 0.5), (0.2, 0.12, 0.47), (0.38, 0.23, 0.43)], [(-0.1, 0.02, 0.49), (-0.31, 0.07, 0.4), (-0.52, 0.11, 0.31)])],
                         pernas=dict(d=[(0.33, -0.16, 0.1), (0.38, 0.22, 0.13)], e=[(-0.27, -0.22, 0.01), (-0.42, 0.01, 0.01), (-0.23, 0.34, 0.02)]), inseto=True),
    "kit_abutre": dict(corpo=[(0.0, 0.36, 0.12), (-0.01, 0.08, 0.25), (-0.02, -0.06, 0.34), (-0.02, -0.17, 0.33), (-0.03, -0.37, 0.28)],
                       asas=[([(0.08, -0.03, 0.4), (0.27, 0.0, 0.55), (0.48, 0.08, 0.7)], [(-0.12, -0.03, 0.42), (-0.3, 0.0, 0.61), (-0.48, 0.08, 0.77)])],
                       pernas=dict(d=[(0.03, -0.02, 0.01)], e=[(-0.13, 0.04, 0.05)])),
    "kit_morcego_cinza": dict(corpo=[(0.02, 0.26, 0.09), (0.0, 0.04, 0.12), (0.0, -0.08, 0.21), (0.0, -0.16, 0.24), (0.0, -0.27, 0.21)],
                              asas=[([(0.07, -0.07, 0.26), (0.2, -0.07, 0.41), (0.34, -0.05, 0.42), (0.49, -0.01, 0.42)],
                                     [(-0.07, -0.07, 0.26), (-0.2, -0.07, 0.41), (-0.34, -0.06, 0.42), (-0.49, -0.04, 0.42)])],
                              pernas=dict(d=[(0.05, 0.04, 0.01)], e=[(-0.04, 0.04, 0.01)])),
}
# corpo: do chão até a nuca; voltas: o rolo no chão, do pescoço até a ponta do rabo
SERPENTES = {
    "kit_serpente_sal": dict(corpo=[(-0.02, -0.27, 0.1), (-0.03, -0.28, 0.28), (0.0, -0.18, 0.43), (0.0, -0.17, 0.57), (-0.01, -0.29, 0.64)], focinho=(-0.04, -0.5, 0.6),
                             voltas=[[(0.05, -0.27, 0.08), (0.28, -0.2, 0.08), (0.36, 0.08, 0.08), (0.24, 0.36, 0.08), (0.0, 0.43, 0.08), (-0.25, 0.32, 0.08), (-0.32, 0.08, 0.08), (-0.2, -0.08, 0.08)],
                                     [(-0.14, -0.1, 0.07), (0.05, -0.05, 0.06), (0.12, 0.12, 0.05), (0.02, 0.27, 0.04), (-0.12, 0.29, 0.03)]]),
}
PLANTAS_KIT = {
    "kit_planta_boca": dict(caule=[(0.0, -0.05, 0.08), (-0.01, -0.02, 0.27), (0.0, 0.08, 0.42), (0.02, 0.15, 0.56), (0.0, 0.05, 0.73)], cima=(-0.02, -0.27, 0.9), baixo=(-0.02, -0.26, 0.61),
                            folhas=[[(-0.08, -0.05, 0.14), (-0.3, -0.08, 0.31), (-0.48, -0.08, 0.14)], [(0.06, 0.02, 0.14), (0.24, 0.08, 0.28), (0.24, 0.16, 0.14)],
                                    [(0.0, 0.1, 0.14), (0.04, 0.24, 0.27), (0.06, 0.36, 0.14)], [(-0.02, -0.14, 0.12), (-0.12, -0.24, 0.21), (-0.2, -0.42, 0.07)]]),
}
# pontas das oito patas da aranha, da frente para trás
PATAS_ARANHA = {"d": [(0.32, -0.47, 0.07), (0.49, -0.23, 0.04), (0.48, 0.13, 0.01), (0.38, 0.37, 0.03)],
                "e": [(-0.25, -0.44, 0.06), (-0.44, -0.19, 0.03), (-0.49, 0.12, 0.05), (-0.39, 0.33, 0.04)]}


# ---------------------------------------------------------------- quem voa
def rig_voador(nome):
    def f(m, g):
        L = VOADORES[nome]
        q = [Vector(p) for p in L["corpo"]]  # fim do rabo/abdome, cintura, peito, nuca, focinho
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "corpo", "cabeca": q[1], "cauda": q[2], "pai": "raiz"},
            {"nome": "peito", "cabeca": q[2], "cauda": q[3], "pai": "corpo", "liga": True},
            {"nome": "cabeca", "cabeca": q[3], "cauda": q[4], "pai": "peito", "liga": True},
        ]
        ossos += cadeia("rabo", [q[1], q[1].lerp(q[0], 0.5), q[0]], "corpo")
        for k, asa in enumerate(L["asas"]):
            for lado, pts in zip("de", asa):
                ossos += cadeia(f"asa{k + 1}_{lado}", [Vector(p) for p in pts], "peito")
        for lado, pontas in L["pernas"].items():
            for k, p in enumerate(pontas):
                ossos += cadeia(f"perna{k + 1}_{lado}", membro(g, p, 0.42 if L.get("inseto") else 0.12, 2), "corpo")
        return criar_armadura(ossos)
    return f


def anim_voador(nome):
    """inseto: asas batem depressa e curto e o corpo paira; ave e morcego: remada larga, o corpo sobe na descida
    da asa. O golpe é um mergulho com o bico, o ferrão ou as garras à frente."""
    L = VOADORES[nome]
    inseto = L.get("inseto", False)

    def fn(arm):
        ossos = {b.name for b in arm.data.bones}
        n_asas = len(L["asas"])
        pernas_dele = [(j, lado, 1 if lado == "d" else -1) for lado in "de" for j in range(len(L["pernas"][lado]))]

        def asas(P, t, n, amp, base=0.0, fecha=0.0):
            for k in range(n_asas):
                for lado, sg in LADOS:
                    f = n * t - 0.08 * k
                    P.gira(f"asa{k + 1}_{lado}_a", Y, sg * (amp * math.sin(TAU * f) + base))
                    P.gira(f"asa{k + 1}_{lado}_a", Z, sg * fecha)
                    if f"asa{k + 1}_{lado}_b" in ossos:
                        P.gira(f"asa{k + 1}_{lado}_b", Y, sg * (0.6 if not inseto else 0.12) * amp * math.sin(TAU * f - 1.0))
                    if f"asa{k + 1}_{lado}_c" in ossos:
                        P.gira(f"asa{k + 1}_{lado}_c", Y, sg * 0.45 * amp * math.sin(TAU * f - 1.7))

        def pernas_(P, t, frente=0.0, k=1.0):
            for j, lado, sg in pernas_dele:
                P.gira(f"perna{j + 1}_{lado}_a", X, 0.06 * k * onda(t, 1, 0.2 * j + 0.1 * sg) - frente)
                P.gira(f"perna{j + 1}_{lado}_b", X, 0.1 * k * onda(t, 1, 0.2 * j + 0.3) - 0.5 * frente)

        def corpo(P, t, k=1.0, n=1):
            P.gira("cabeca", Z, 0.12 * k * onda(t, 1, 0.3))
            for i, s_ in enumerate("ab"):
                P.gira(f"rabo_{s_}", X, 0.07 * k * onda(t, n, -0.15 * i))
                P.gira(f"rabo_{s_}", Z, 0.05 * k * onda(t, 1, 0.2 - 0.1 * i))

        rapido, lento_ = (16, 0.55) if inseto else (3, 0.55)

        def parado(t):
            P = Pose()
            asas(P, t, rapido, lento_)
            corpo(P, t, 1.0, 1 if inseto else rapido)
            pernas_(P, t)
            P.move("raiz", (0.03 * onda(t, 1) if inseto else 0, 0, 0.025 * onda(t, 2) if inseto else -0.035 * math.cos(TAU * rapido * t + 0.5)))
            P.gira("raiz", Y, 0.04 * onda(t, 1, 0.25))
            return P

        def andar(t):
            P = Pose()
            asas(P, t, 9 if inseto else 1, 0.6)
            corpo(P, t, 0.7)
            pernas_(P, t, -0.5)
            P.gira("raiz", X, 0.28 if inseto else 0.14)
            P.move("raiz", (0, 0, 0.02 * onda(t, 1) if inseto else -0.045 * math.cos(TAU * t + 0.5)))
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.4, 1), (0.5, 1.05), (GOLPE + 0.04, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (GOLPE + 0.04, 1), (0.75, 0.85), (1, 0)])
            asas(P, t, 14 if inseto else 2, 0.5 * (1 - 0.8 * max(prep, vai)) if not inseto else 0.5, -0.75 * prep + 0.25 * vai if not inseto else -0.2 * prep, 0.35 * vai)
            pernas_(P, t, 0.9 * vai - 0.2 * prep)
            if L.get("ferrao"):  # o abdome curva por baixo e o ferrão vem à frente
                P.gira("raiz", X, 0.1 * prep - 0.55 * vai)
                P.gira("rabo_a", X, 0.25 * prep - 0.55 * vai)
                P.gira("rabo_b", X, 0.2 * prep - 0.5 * vai)
            else:
                P.gira("raiz", X, -0.4 * prep + 0.45 * vai)
                P.gira("cabeca", X, -0.25 * prep + 0.3 * vai)
            P.move("raiz", (0, 0.1 * prep - 0.2 * vai, 0.09 * prep - 0.1 * vai))
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.2, 1), (0.6, -0.15), (1, 0)])
            asas(P, t, 6 if inseto else 1, 0.35, -0.3 * k)
            pernas_(P, t, -0.3 * k)
            P.gira("raiz", X, -0.4 * k)
            P.gira("raiz", Y, 0.25 * k)
            P.move("raiz", (0, 0.07 * k, 0.02 * k))
            return P

        def morrer(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.55, 1), (1, 1)])
            asas(P, t, 7 if inseto else 2, 0.4 * (1 - k), 1.0 * k, (0.5 if inseto else 0.2) * k)
            pernas_(P, t, (0.8 if inseto else -1.1) * k)
            # inseto acaba de costas; ave e morcego, de bruços com as asas abertas no chão
            P.gira("raiz", Y, 2.9 * k if inseto else 0.25 * k + 0.7 * pulso(t, 0.28, 0.2))
            P.gira("raiz", X, 0.0 if inseto else 0.4 * k)
            P.gira("raiz", Z, 1.4 * k)
            P.move("raiz", (0, 0, 0.06 * pulso(t, 0.12, 0.12)))
            return P

        esq = Esqueleto(arm)
        molas = [Mola(["rabo_a", "rabo_b"], 2.6, 0.35)] + [Mola([f"perna{j + 1}_{l}_a", f"perna{j + 1}_{l}_b"], 3.0, 0.35) for j, l, _ in pernas_dele]
        for acao, quadros, pose, laco in (("parado", 60, parado, True), ("andar", 30 if inseto else 24, andar, True), ("correr", 28 if inseto else 16, andar, True),
                                          ("atacar", 36, atacar, False), ("dano", 16, dano, False), ("morrer", 40, morrer, False)):
            amostrar_fluido(arm, acao, quadros, pose, laco, molas=molas, esq=esq)
    return fn


# ---------------------------------------------------------------- serpente
def rig_serpente(nome):
    def f(m, g):
        L = SERPENTES[nome]
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "rolo", "cabeca": Vector((0, 0.15, 0.06)), "cauda": Vector((0, -0.05, 0.06)), "pai": "raiz", "deforma": False},
        ]
        ossos += cadeia("corpo", [Vector(p) for p in L["corpo"]], "rolo")
        ult = ossos[-1]["nome"]
        ossos.append({"nome": "cabeca", "cabeca": Vector(L["corpo"][-1]), "cauda": Vector(L["focinho"]), "pai": ult, "liga": True})
        for k, volta in enumerate(L.get("voltas", [])):
            ossos += cadeia(f"volta{k + 1}", [Vector(p) for p in volta], "rolo")
        return criar_armadura(ossos)
    return f


def anim_serpente(nome):
    """O rolo do corpo desliza ondulando no chão; a frente erguida balança e dá o bote."""
    def fn(arm):
        segs = [b.name for b in arm.data.bones if b.name.startswith("corpo_")]
        voltas = [b.name for b in arm.data.bones if b.name.startswith("volta")]

        def ergue(P, t, k=1.0, n=1, inclina=0.0):
            for i, s_ in enumerate(segs):
                P.gira(s_, Z, 0.09 * k * math.sin(TAU * (n * t - 0.14 * i)))
                P.gira(s_, Y, 0.07 * k * math.sin(TAU * (n * t - 0.14 * i)))
                P.gira(s_, X, inclina / len(segs))
            P.gira("cabeca", X, -0.7 * inclina)
            P.gira("cabeca", Z, -0.12 * k * onda(t, n, -0.3))

        def rasteja(P, t, k, n=1):
            P.move("raiz", (0.02 * k * onda(t, n), 0, 0))
            P.gira("rolo", Z, 0.14 * k * onda(t, n, 0.25))
            for i, v in enumerate(voltas):
                P.gira(v, Z, 0.16 * k * onda(t, n, -0.17 * i))

        def parado(t):
            P = Pose()
            ergue(P, t, 0.9)
            rasteja(P, t, 0.15)
            return P

        def andar(t):
            P = Pose()
            ergue(P, t, 1.1, 1, 0.3)
            rasteja(P, t, 1.0)
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.4, 1), (0.5, 1.08), (GOLPE + 0.03, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (GOLPE + 0.03, 1), (0.68, 0.9), (1, 0)])
            ergue(P, t, 0.4, 1, -0.75 * prep + 1.35 * vai)
            P.gira("cabeca", X, 0.45 * prep - 0.35 * vai)
            P.move("raiz", (0, 0.05 * prep - 0.14 * vai, 0))
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.2, 1), (0.6, -0.2), (1, 0)])
            ergue(P, t, 0.4, 1, -0.6 * k)
            return P

        def morrer(t):
            """Estremece, recua e a frente erguida despenca para a frente: pescoço, capelo e cabeça terminam deitados no chão."""
            P = Pose()
            # giro de cada elo até deitar e a curva para o lado (graus), da base do pescoço à cabeça
            for i, (s_, deita, lado, atraso) in enumerate(zip(segs + ["cabeca"], (101, 27, -36, -85, -1), (14, -16, -18, 10, 22), (0, 0.015, 0, -0.015, 0))):
                u = t - atraso
                k = curva(u, [(0, 0), (0.22, -0.12)]) if u < 0.22 else -0.12 + 1.12 * ((u - 0.22) / 0.38) ** 2 if u < 0.6 else curva(u, [(0.6, 1), (0.69, 0.93), (0.78, 1), (1, 1)])
                P.gira(s_, Z, 0.12 * (1 - min(1, t / 0.3)) * onda(t, 3, -0.15 * i))
                P.gira(s_, X, math.radians(deita) * k)
                # com o pescoço deitado, o eixo da frente do descanso é que aponta para cima
                P.gira(s_, Z if i == 0 else Y, math.radians(lado if i == 0 else -lado) * max(0, k))
            return P

        esq = Esqueleto(arm)
        molas = [Mola(["cabeca"], 3.0, 0.45, 0.6)]
        for acao, quadros, pose, laco in (("parado", 80, parado, True), ("andar", 32, andar, True), ("correr", 20, andar, True), ("atacar", 36, atacar, False),
                                          ("dano", 16, dano, False), ("morrer", 46, morrer, False)):
            amostrar_fluido(arm, acao, quadros, pose, laco, molas=molas, esq=esq)
    return fn


# ---------------------------------------------------------------- planta
def rig_planta(nome):
    def f(m, g):
        L = PLANTAS_KIT[nome]
        ossos = [
            {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
            {"nome": "base", "cabeca": (0, 0.0, 0.01), "cauda": (0, 0.0, 0.1), "pai": "raiz"},
        ]
        ossos += cadeia("caule", [Vector(p) for p in L["caule"]], "base")
        ult = ossos[-1]["nome"]
        ossos.append({"nome": "cabeca", "cabeca": Vector(L["caule"][-1]), "cauda": Vector(L["cima"]), "pai": ult})
        ossos.append({"nome": "queixo", "cabeca": Vector(L["caule"][-1]), "cauda": Vector(L["baixo"]), "pai": ult})
        for k, fo in enumerate(L.get("folhas", [])):
            ossos += cadeia(f"folha{k + 1}", [Vector(p) for p in fo], "base")
        return criar_armadura(ossos)
    return f


def anim_planta(nome):
    """Raízes paradas; o caule balança, a boca abre e fecha, recolhe para trás e cospe."""
    def fn(arm):
        caule = [b.name for b in arm.data.bones if b.name.startswith("caule_")]
        folhas = sorted({b.name[:-2] for b in arm.data.bones if b.name.startswith("folha")})

        def haste(P, t, k=1.0, inclina=0.0, n=1):
            for i, s_ in enumerate(caule):
                P.gira(s_, Y, 0.07 * k * math.sin(TAU * (n * t - 0.12 * i)))
                P.gira(s_, X, 0.04 * k * math.sin(TAU * (2 * n * t - 0.12 * i)) + inclina / len(caule))
            P.gira("cabeca", X, -0.5 * inclina)
            P.gira("queixo", X, -0.5 * inclina)
            for j, fo in enumerate(folhas):
                P.gira(fo + "_a", X, 0.05 * k * onda(t, 1, 0.13 * j))
                P.gira(fo + "_a", Y, 0.05 * k * onda(t, 1, 0.3 + 0.13 * j))

        def boca(P, k):
            P.gira("cabeca", X, -0.35 * k)
            P.gira("queixo", X, 0.45 * k)

        def parado(t):
            P = Pose()
            haste(P, t)
            boca(P, -0.25 * (0.5 + 0.5 * onda(t, 2)) - 0.5 * pulso(t, 0.7, 0.04))
            return P

        def atacar(t):
            P = Pose()
            prep = curva(t, [(0, 0), (0.4, 1), (0.5, 1.08), (GOLPE + 0.02, 0), (1, 0)])
            vai = curva(t, [(0, 0), (0.5, 0), (GOLPE + 0.02, 1), (0.68, 0.85), (1, 0)])
            haste(P, t, 0.3, -0.65 * prep + 0.75 * vai)
            boca(P, -0.9 * prep + 0.8 * vai)
            return P

        def dano(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.18, 1), (0.5, -0.35), (0.75, 0.12), (1, 0)])
            haste(P, t, 0.3, -0.5 * k)
            return P

        def morrer(t):
            P = Pose()
            k = curva(t, [(0, 0), (0.2, -0.15), (0.75, 1), (0.85, 0.93), (1, 1)])
            for s_ in caule:
                P.gira(s_, X, 1.5 * k / len(caule))
                P.gira(s_, Y, 0.5 * k / len(caule))
            for fo in folhas:
                P.gira(fo + "_a", X, 0.15 * k)
            boca(P, 0.5 * k)
            return P

        esq = Esqueleto(arm)
        molas = [Mola([fo + "_" + s_ for fo in folhas for s_ in "ab" if fo + "_" + s_ in arm.pose.bones], 2.2, 0.3)]
        for acao, quadros, pose, laco in (("parado", 90, parado, True), ("andar", 60, parado, True), ("atacar", 36, atacar, False),
                                          ("dano", 18, dano, False), ("morrer", 44, morrer, False)):
            amostrar_fluido(arm, acao, quadros, pose, laco, molas=molas, esq=esq, cai=False)
    return fn


# ---------------------------------------------------------------- aranha
def rig_aranha(m, g):
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "corpo", "cabeca": (0, 0.05, 0.27), "cauda": (0, -0.2, 0.25), "pai": "raiz"},
        {"nome": "abdome", "cabeca": (0, 0.07, 0.28), "cauda": (0.02, 0.42, 0.22), "pai": "corpo"},
    ]
    for lado, pontas in PATAS_ARANHA.items():
        for i, p in enumerate(pontas):
            ossos += cadeia(f"pata{i + 1}_{lado}", membro(g, p, 0.5, 3), "corpo")
    return criar_armadura(ossos)


def extras_aranha(P, t, prep, vai, acao):
    n = {"parado": 3, "andar": 1, "correr": 1}.get(acao, 1)
    P.gira("abdome", X, 0.05 * onda(t, n, 0.2) + 0.3 * prep - 0.2 * vai)
    P.gira("abdome", Z, 0.05 * onda(t, 1, 0.4))


# ---------------------------------------------------------------- quem é o quê
INIMIGOS = []


def registrar(nome, rig, anim):
    CRIATURAS[nome] = {"rig": rig, "anim": anim}
    INIMIGOS.append(nome)


for _n in BIPEDES_NOVOS:
    registrar(_n, rig_kit_bipede(_n), anim_kit_bipede(_n))
for _n in QUATRO_NOVOS:
    registrar(_n, rig_kit_quatro(_n), anim_kit_quatro(_n))
for _n in VOADORES:
    registrar(_n, rig_voador(_n), anim_voador(_n))
for _n in SERPENTES:
    registrar(_n, rig_serpente(_n), anim_serpente(_n))
for _n in PLANTAS_KIT:
    registrar(_n, rig_planta(_n), anim_planta(_n))
registrar("kit_aranha_musgo", rig_aranha, anim_volta_fluida("kit_aranha_musgo", (20, 0.58, 0.08, 0.06), (13, 0.5, 0.12, 0.07), extras_aranha, False, n=4, juntas=3,
                                                                   baixa=0.035, empina=-0.06))


def endireitar(nome):
    """Abdome que veio torto para um lado: vira para trás e grava no repouso."""
    def f(m, arm):
        P = Pose()
        P.gira("rabo_a", Z, VOADORES[nome]["rabo_z"])
        gravar_repouso(m, arm, Esqueleto(arm).pose(P))
    return f


CRIATURAS["kit_vespa"]["ajuste"] = endireitar("kit_vespa")


if _eh_principal:
    for _n in sys.argv[3:] or INIMIGOS:
        construir_kit(_n, sys.argv[1], sys.argv[2])
