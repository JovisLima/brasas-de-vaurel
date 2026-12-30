# Mascotes de dois pés: Ecozinho (golem de arenito), Badalinho (cavaleiro de bronze) e Cogumelo-Lanterna (ente de
# raiz). Carregado por kit_mascotes.py. Pedra e metal: cada peça num osso só. Raiz: a casca cede de leve.


def bracos_para_tras(giros):
    """Modelo que veio com os braços à frente: {osso: ângulo} leva para o lado do corpo e grava no repouso. Sem isso, o
    braço que balança na passada subia até a horizontal."""
    def f(m, arm):
        P = Pose()
        for osso, a in giros.items():
            P.gira(osso, X, a)
        gravar_repouso(m, arm, Esqueleto(arm).pose(P))
    return f


def pesos_eco(m, arm):
    sementes = {
        "torso": dos_dois([(0.05, -0.2, 0.62), (0.1, -0.18, 0.7), (0.1, -0.17, 0.56), (0.12, 0.17, 0.66), (0.05, 0.19, 0.72), (0.08, 0.13, 0.52), (0.05, 0.1, 0.82),
                           (0.04, -0.13, 0.47), (0.14, 0.1, 0.55), (0.14, -0.12, 0.5), (0.07, -0.06, 0.78)]) + [(0.0, 0.17, 0.6), (0.0, 0.1, 0.8), (0.0, -0.2, 0.55)],
        "bacia": dos_dois([(0.05, 0.1, 0.42), (0.1, 0.1, 0.43), (0.03, 0.08, 0.36)]) + [(0.0, -0.09, 0.34), (0.0, 0.08, 0.33), (0.0, -0.1, 0.38)],
        "cabeca": [(0.0, -0.18, 0.82), (0.03, -0.17, 0.77), (-0.03, -0.17, 0.77), (0.0, -0.1, 0.86), (0.04, -0.12, 0.82), (-0.04, -0.12, 0.82)],
    }
    regras = {"torso": rigido("peito"), "bacia": rigido("quadril"), "cabeca": rigido("cabeca")}
    for l, sg in LADOS:
        sementes["braco_" + l] = [(sg * x, y, z) for x, y, z in [(0.27, 0.0, 0.85), (0.33, 0.0, 0.73), (0.22, 0.06, 0.88), (0.27, -0.1, 0.72), (0.29, 0.1, 0.72), (0.3, 0.0, 0.63), (0.28, 0.0, 0.56),
                                                                  (0.25, 0.05, 0.55), (0.2, -0.08, 0.8)]]
        sementes["antebraco_" + l] = [(sg * x, y, z) for x, y, z in [(0.41, -0.02, 0.52), (0.46, -0.05, 0.42), (0.33, -0.08, 0.42), (0.42, 0.04, 0.5), (0.35, 0.05, 0.42), (0.44, -0.12, 0.4)]]
        sementes["mao_" + l] = [(sg * x, y, z) for x, y, z in [(0.4, -0.14, 0.22), (0.36, -0.15, 0.18), (0.27, -0.1, 0.28), (0.42, -0.08, 0.22), (0.35, -0.03, 0.2)]]
        sementes["coxa_" + l] = [(sg * x, y, z) for x, y, z in [(0.12, -0.08, 0.38), (0.17, 0.0, 0.36), (0.12, 0.07, 0.33), (0.08, -0.03, 0.33)]]
        sementes["canela_" + l] = [(sg * x, y, z) for x, y, z in [(0.17, -0.05, 0.16), (0.15, 0.07, 0.18), (0.21, 0.03, 0.2), (0.15, -0.1, 0.24), (0.1, 0.0, 0.18), (0.16, -0.09, 0.2)]]
        sementes["pe_" + l] = [(sg * x, y, z) for x, y, z in [(0.18, -0.14, 0.04), (0.22, 0.0, 0.04), (0.15, 0.08, 0.04), (0.1, -0.06, 0.04), (0.26, -0.1, 0.03), (0.24, 0.05, 0.05)]]
        regras["braco_" + l] = rigido(f"braco_{l}_a")
        regras["antebraco_" + l] = rigido(f"braco_{l}_b")
        regras["mao_" + l] = rigido(f"mao_{l}")
        regras["coxa_" + l] = rigido(f"perna_{l}_a")
        regras["canela_" + l] = rigido(f"perna_{l}_b")
        regras["pe_" + l] = rigido(f"pe_{l}")
    pesar_pecas(m, arm, sementes, regras)


def anim_eco_mascote(arm):
    """Gigante de bolso: passos largos de pedra, punhos que chegam atrasados; de vez em quando bate no peito."""
    molas = [Mola([f"mao_{l}"], 2.2, 0.35, 0.8) for l in "de"] + [Mola(["cabeca"], 2.6, 0.45, 0.6)]

    def bater_no_peito(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.16, 1), (0.8, 1), (1, 0)])
        tronco(P, frente=-0.16 * k + 0.05 * onda(t, 5) * k, giro=0.1 * k * onda(t, 2.5), cabeca=-0.18 * k)
        for l, sg in LADOS:
            soco = max(0.0, onda(t, 5, 0.0 if sg > 0 else 0.5)) * k
            braco(P, l, sg, frente=0.42 * k + 0.12 * soco, abre=0.2 * k - 0.16 * soco, cotovelo=1.3 * k + 0.3 * soco, gira=-0.35 * k - 0.45 * soco)
            perna(P, l, joelho=0.12 * k, sg=sg)
        P.move("quadril", (0, 0, -0.01 * k))
        return P
    anim_dois_fluida("masc_ecozinho", (30, 0.62, 0.095, 0.05), (17, 0.24, 0.15, 0.08), golpe_marreta, 1.0, 0.05, 0.26, molas=molas, pedra=True, salto=0.034,
                     especiais={"gesto": (84, bater_no_peito)})(arm)


MASCOTES["masc_ecozinho"] = {
    "rig": lambda m: rig_bipede(m, dict(quadril_z=0.36, peito_z=0.5, pescoco_z=0.74, topo_z=0.86, perna_x=0.12, joelho_x=0.145, joelho_z=0.25, tornozelo_z=0.09, pe_x=0.17,
                                        pe_frente=-0.17, ombro=(0.24, 0.76), cotovelo=(0.32, 0.545), pulso=(0.385, 0.32), mao=(0.38, 0.2))),
    "pesos": pesos_eco, "ajuste": bracos_para_tras({"braco_d_a": 0.16, "braco_e_a": 0.16, "braco_d_b": 0.1, "braco_e_b": 0.1}), "anim": anim_eco_mascote}


# ---------------------------------------------------------------- Badalinho
# O corpo é um sino de bronze: tronco num bloco só. Capa, saiotes e os dois sininhos do cinto balançam atrás.
def rig_badalinho(m):
    soltos = [
        {"nome": "sino_d", "cabeca": Vector((0.13, -0.1, 0.46)), "cauda": Vector((0.13, -0.1, 0.35)), "pai": "peito"},
        {"nome": "sino_e", "cabeca": Vector((-0.165, -0.1, 0.46)), "cauda": Vector((-0.165, -0.1, 0.35)), "pai": "peito"},
        {"nome": "saia_f_a", "cabeca": Vector((0.01, -0.08, 0.46)), "cauda": Vector((0.01, -0.09, 0.35)), "pai": "quadril"},
        {"nome": "saia_f_b", "cabeca": Vector((0.01, -0.09, 0.35)), "cauda": Vector((0.0, -0.09, 0.22)), "pai": "saia_f_a", "liga": True},
        {"nome": "saia_t_a", "cabeca": Vector((0.0, 0.07, 0.46)), "cauda": Vector((0.0, 0.11, 0.35)), "pai": "quadril"},
        {"nome": "saia_t_b", "cabeca": Vector((0.0, 0.11, 0.35)), "cauda": Vector((0.0, 0.13, 0.22)), "pai": "saia_t_a", "liga": True},
        {"nome": "capa_a", "cabeca": Vector((0.0, 0.1, 0.8)), "cauda": Vector((0.0, 0.14, 0.7)), "pai": "peito"},
        {"nome": "capa_b", "cabeca": Vector((0.0, 0.14, 0.7)), "cauda": Vector((0.0, 0.15, 0.58)), "pai": "capa_a", "liga": True},
    ]
    return rig_bipede(m, dict(quadril_z=0.45, peito_z=0.56, pescoco_z=0.81, topo_z=0.95, perna_x=0.085, joelho_x=0.12, joelho_z=0.265, tornozelo_z=0.095, pe_x=0.16,
                              pe_frente=-0.11, ombro=(0.185, 0.7), cotovelo=(0.215, 0.575), pulso=(0.275, 0.43), mao=(0.275, 0.33)), soltos)


def pesos_badalinho(m, arm):
    sementes = {
        "corpo": dos_dois([(0.08, -0.13, 0.65), (0.1, -0.14, 0.52), (0.15, -0.05, 0.5), (0.12, 0.08, 0.5), (0.06, -0.12, 0.74), (0.1, 0.1, 0.55), (0.14, -0.03, 0.62)]) + [(0.0, -0.15, 0.6), (0.0, 0.11, 0.52), (0.0, -0.06, 0.8), (0.05, 0.0, 0.82), (-0.05, 0.0, 0.82)],
        "cabeca": [(0.0, -0.05, 0.86), (0.0, 0.03, 0.9), (0.0, 0.0, 0.98), (0.07, 0.0, 0.94), (-0.07, 0.0, 0.94), (0.09, 0.0, 0.88), (-0.09, 0.0, 0.88), (0.04, -0.02, 0.86), (-0.04, -0.02, 0.86)],
        "capa": [(0.0, 0.14, 0.7), (0.08, 0.14, 0.65), (-0.08, 0.14, 0.65), (0.0, 0.12, 0.8), (0.1, 0.1, 0.78), (-0.1, 0.1, 0.78), (0.0, 0.15, 0.6), (0.05, 0.14, 0.6), (-0.05, 0.14, 0.6)],
        "sino_d": [(0.13, -0.1, 0.4), (0.13, -0.1, 0.36), (0.13, -0.1, 0.44)],
        "sino_e": [(-0.165, -0.1, 0.4), (-0.165, -0.1, 0.36), (-0.165, -0.1, 0.44)],
        "saia_f": [(0.0, -0.09, 0.4), (0.03, -0.09, 0.35), (-0.03, -0.09, 0.35), (-0.01, -0.09, 0.27), (0.0, -0.09, 0.45)],
        "saia_t": [(0.0, 0.1, 0.4), (0.07, 0.1, 0.36), (-0.07, 0.1, 0.36), (0.0, 0.13, 0.3), (0.1, 0.09, 0.33), (-0.1, 0.09, 0.33), (0.0, 0.07, 0.45)],
    }

    def pano(nome, topo, meio, fim, pai):
        def f(p):
            b = degrau(-p.z, -meio - 0.03, -fim)
            a = degrau(-p.z, -topo, -meio) * (1.0 - b)
            return {pai: max(0.0, 1.0 - a - b) + 1e-4, nome + "_a": a, nome + "_b": b}
        return f
    regras = {"corpo": rigido("peito"), "cabeca": rigido("cabeca"), "sino_d": rigido("sino_d"), "sino_e": rigido("sino_e"), "capa": pano("capa", 0.82, 0.7, 0.58, "peito"),
              "saia_f": pano("saia_f", 0.47, 0.37, 0.24, "peito"), "saia_t": pano("saia_t", 0.47, 0.37, 0.24, "peito")}
    for l, sg in LADOS:
        s = lambda pts: [(sg * x, y, z) for x, y, z in pts]
        # a ombreira de pano pousa no ombro: em cima vai com o corpo, na barra acompanha um pouco o braço
        sementes["ombreira_" + l] = s([(0.15, 0.0, 0.8), (0.2, 0.0, 0.76), (0.17, -0.07, 0.74), (0.22, 0.02, 0.71), (0.18, 0.09, 0.74), (0.13, -0.08, 0.68)])
        sementes["braco_" + l] = s([(0.2, 0.02, 0.65), (0.19, -0.03, 0.64), (0.2, 0.05, 0.62)])
        sementes["cotovelo_" + l] = s([(0.21, 0.02, 0.585), (0.2, -0.02, 0.575)])
        sementes["antebraco_" + l] = s([(0.27, 0.0, 0.52), (0.25, -0.05, 0.5), (0.29, 0.0, 0.46), (0.27, 0.03, 0.55), (0.24, 0.0, 0.47)])
        sementes["mao_" + l] = s([(0.3, -0.05, 0.4), (0.27, -0.06, 0.33), (0.24, -0.06, 0.38), (0.29, -0.03, 0.34)])
        sementes["coxa_" + l] = s([(0.1, 0.0, 0.4), (0.09, -0.04, 0.38), (0.11, 0.05, 0.36), (0.1, 0.02, 0.33)])
        sementes["joelho_" + l] = s([(0.12, -0.05, 0.28), (0.13, 0.02, 0.27), (0.08, 0.02, 0.26), (0.13, -0.05, 0.23)])
        sementes["canela_" + l] = s([(0.15, -0.02, 0.16), (0.14, 0.04, 0.2), (0.15, 0.03, 0.14), (0.13, -0.04, 0.18)])
        sementes["pe_" + l] = s([(0.17, -0.09, 0.03), (0.17, 0.05, 0.03), (0.2, 0.0, 0.03), (0.13, 0.0, 0.03), (0.16, -0.04, 0.07), (0.17, 0.05, 0.08)])
        regras["ombreira_" + l] = lambda p, l=l, sg=sg: {"peito": 1.0 - 0.6 * degrau(sg * p.x, 0.14, 0.22), f"braco_{l}_a": 0.6 * degrau(sg * p.x, 0.14, 0.22) + 1e-4}
        regras["braco_" + l] = rigido(f"braco_{l}_a")
        regras["cotovelo_" + l] = rigido(f"braco_{l}_b")
        regras["antebraco_" + l] = rigido(f"braco_{l}_b")
        regras["mao_" + l] = rigido(f"mao_{l}")
        regras["coxa_" + l] = rigido(f"perna_{l}_a")
        regras["joelho_" + l] = rigido(f"perna_{l}_b")
        regras["canela_" + l] = rigido(f"perna_{l}_b")
        regras["pe_" + l] = rigido(f"pe_{l}")
    pesar_pecas(m, arm, sementes, regras, alisa=1)


def anim_badalinho(arm):
    """Marcha de guarda: joelho alto, corpo a prumo; parado, bate continência com o punho no peito e o corpo badala."""
    molas = [Mola(["sino_d"], 1.7, 0.09, 1.6), Mola(["sino_e"], 1.55, 0.09, 1.6), Mola(["saia_f_a", "saia_f_b"], 1.9, 0.3, 1.1), Mola(["saia_t_a", "saia_t_b"], 1.7, 0.3, 1.2),
             Mola(["capa_a", "capa_b"], 1.6, 0.3, 1.1), Mola(["mao_d", "mao_e"], 3.0, 0.4, 0.6)]

    def saudar(t):
        P = Pose()
        k = curva(t, [(0, 0), (0.2, 1), (0.42, 1), (0.55, 0), (1, 0)])
        toque = pulso(t, 0.22, 0.05)
        b = curva(t, [(0, 0), (0.58, 0), (0.66, 1), (0.9, 0.6), (1, 0)])  # depois balança o corpo como um sino
        braco(P, "d", 1, frente=0.5 * k, abre=0.05 * k, cotovelo=1.6 * k, gira=-0.75 * k)
        braco(P, "e", -1, frente=-0.12 * k, abre=0.12 * k + 0.25 * b, cotovelo=0.15)
        braco(P, "d", 1, abre=0.25 * b)
        tronco(P, frente=0.1 * k + 0.04 * toque, lado=0.16 * b * onda(t, 6), giro=-0.1 * k, cabeca=0.16 * k)
        for l, sg in LADOS:
            perna(P, l, joelho=0.05, sg=sg)
        return P
    anim_dois_fluida("masc_badalinho", (28, 0.6, 0.09, 0.06), (16, 0.25, 0.18, 0.115), golpe_soco("d"), 0.75, 0.03, 0.3, molas=molas, pedra=True, salto=0.04,
                     especiais={"gesto": (96, saudar)})(arm)


MASCOTES["masc_badalinho"] = {"rig": rig_badalinho, "pesos": pesos_badalinho, "ajuste": bracos_para_tras({"braco_d_b": 0.2, "braco_e_b": 0.2}),
                               "anim": anim_badalinho}


# ---------------------------------------------------------------- Cogumelo-Lanterna
# Ente de raiz: o chapéu é duro e vai com a cabeça; a lanterna balança no cinto; pernas e braços são de casca, que cede.
def rig_cogumelo_ente(m):
    soltos = [
        {"nome": "lanterna", "cabeca": Vector((-0.11, -0.15, 0.45)), "cauda": Vector((-0.11, -0.16, 0.32)), "pai": "quadril"},
        {"nome": "trapo_f_a", "cabeca": Vector((-0.01, -0.12, 0.42)), "cauda": Vector((-0.01, -0.14, 0.3)), "pai": "quadril"},
        {"nome": "trapo_f_b", "cabeca": Vector((-0.01, -0.14, 0.3)), "cauda": Vector((-0.02, -0.15, 0.14)), "pai": "trapo_f_a", "liga": True},
        {"nome": "trapo_t_a", "cabeca": Vector((0.0, 0.05, 0.42)), "cauda": Vector((0.0, 0.08, 0.3)), "pai": "quadril"},
        {"nome": "trapo_t_b", "cabeca": Vector((0.0, 0.08, 0.3)), "cauda": Vector((0.0, 0.1, 0.17)), "pai": "trapo_t_a", "liga": True},
    ]
    return rig_bipede(m, dict(quadril_z=0.4, peito_z=0.54, pescoco_z=0.77, topo_z=0.97, perna_x=0.1, joelho_x=0.125, joelho_z=0.25, tornozelo_z=0.09, pe_x=0.15, pe_frente=-0.17,
                              ombro=(0.17, 0.67), cotovelo=(0.255, 0.53), pulso=(0.305, 0.4), mao=(0.31, 0.3)), soltos)


def pesos_cogumelo_ente(m, arm):
    sementes = {
        "chapeu": dos_dois([(0.1, -0.2, 0.86), (0.2, 0.1, 0.87), (0.25, 0.0, 0.84), (0.1, 0.2, 0.87), (0.15, 0.0, 0.93), (0.15, -0.1, 0.82), (0.15, 0.1, 0.83)]) + [(0.0, 0.0, 0.99), (0.0, -0.25, 0.83), (0.0, 0.25, 0.83), (0.0, -0.27, 0.76)],
        "lanterna": [(-0.11, -0.17, 0.4), (-0.11, -0.17, 0.35), (-0.11, -0.17, 0.32), (-0.09, -0.16, 0.37), (-0.13, -0.16, 0.37), (-0.11, -0.13, 0.36), (-0.11, -0.15, 0.42)],
        "corpo": dos_dois([(0.06, -0.13, 0.65), (0.08, 0.08, 0.6), (0.1, -0.1, 0.5), (0.05, -0.1, 0.75), (0.1, 0.05, 0.5), (0.05, 0.1, 0.7)]) + [(0.0, -0.14, 0.55)],
        "trapo_f": [(-0.01, -0.15, 0.3), (-0.03, -0.15, 0.2), (0.01, -0.13, 0.25), (-0.01, -0.14, 0.36)],
        "trapo_t": [(0.0, 0.08, 0.33), (0.0, 0.1, 0.24), (0.03, 0.08, 0.36), (-0.03, 0.08, 0.36)],
    }
    meio = ["quadril", "coluna", "peito", "clavicula_d", "clavicula_e", "braco_d_a", "braco_e_a", "perna_d_a", "perna_e_a", "cabeca"]

    def trapo(n):
        return lambda p: {"quadril": 1.0 - degrau(-p.z, -0.42, -0.33) + 1e-4, n + "_a": degrau(-p.z, -0.42, -0.33) * (1 - degrau(-p.z, -0.32, -0.2)), n + "_b": degrau(-p.z, -0.32, -0.2)}
    regras = {"chapeu": rigido("cabeca"), "lanterna": rigido("lanterna"), "corpo": meio, "trapo_f": trapo("trapo_f"), "trapo_t": trapo("trapo_t")}
    for l, sg in LADOS:
        s = lambda pts: [(sg * x, y, z) for x, y, z in pts]
        sementes["braco_" + l] = s([(0.22, 0.05, 0.6), (0.25, 0.03, 0.53), (0.29, -0.02, 0.45), (0.31, -0.1, 0.33), (0.25, 0.08, 0.68), (0.3, -0.05, 0.37), (0.2, 0.1, 0.66)])
        sementes["perna_" + l] = s([(0.12, -0.05, 0.3), (0.13, -0.05, 0.2), (0.13, 0.05, 0.2), (0.15, -0.1, 0.04), (0.17, 0.05, 0.03), (0.22, -0.05, 0.03), (0.08, -0.08, 0.03)])
        regras["braco_" + l] = [f"braco_{l}_a", f"braco_{l}_b", f"mao_{l}", f"clavicula_{l}", "peito"]
        regras["perna_" + l] = [f"perna_{l}_a", f"perna_{l}_b", f"pe_{l}", "quadril"]
    g = Grafo(m, voxel=0.012)
    pesar(m, arm, g)
    m["sem"] = 0
    pesar_por_peca(m, sementes, regras, 6.0, 4)


def anim_cogumelo_ente(arm):
    """Velho andarilho: passo arrastado, chapéu que balança atrasado; parado, ergue a lanterna e olha em volta."""
    molas = [Mola(["lanterna"], 1.5, 0.1, 1.5), Mola(["cabeca"], 1.7, 0.3, 0.7), Mola(["trapo_f_a", "trapo_f_b"], 1.8, 0.3, 1.1), Mola(["trapo_t_a", "trapo_t_b"], 1.7, 0.3, 1.1),
             Mola(["mao_d", "mao_e"], 2.2, 0.35, 0.8)]

    def reverencia(t):  # curva-se devagar, o chapéu vem junto, e volta
        P = Pose()
        k = curva(t, [(0, 0), (0.3, 1), (0.55, 1), (0.85, -0.12), (1, 0)])
        tronco(P, frente=0.55 * k, cabeca=0.2 * k)
        braco(P, "d", 1, frente=0.75 * k, abre=0.05 * k, cotovelo=1.3 * k, gira=-0.5 * k)
        braco(P, "e", -1, frente=-0.25 * k, abre=0.45 * k, cotovelo=0.2)
        for l, sg in LADOS:
            perna(P, l, coxa=0.05 * k, joelho=0.1 + 0.12 * k, sg=sg)
        P.move("quadril", (0, 0.03 * k, -0.015 * k))
        return P
    anim_dois_fluida("bic_cogumelo", (32, 0.64, 0.08, 0.045), (17, 0.24, 0.16, 0.1), golpe_marreta, 0.7, 0.06, 0.26, molas=molas, salto=0.038, especiais={"gesto": (96, reverencia)})(arm)


MASCOTES["bic_cogumelo"] = {"rig": rig_cogumelo_ente, "pesos": pesos_cogumelo_ente, "ajuste": bracos_para_tras({"braco_e_a": 0.2, "braco_e_b": 0.4, "braco_d_a": 0.05, "braco_d_b": 0.25}),
                             "anim": anim_cogumelo_ente}
