# Lodinha: fera do charco de quatro patas, com galhada de raízes, musgo pendurado e cauda comprida. Carregado por
# kit_mascotes.py. Os nomes dos ossos são os de rig_kit_quatro (kit_criaturas.py), para usar a passada dos bichos da caça.

# Meio de cada pata no chão e a junta de cima, medidos na malha: {pata: (x, y do tornozelo, y dos dedos, y da junta)}
PATAS_LODINHA = {"1_d": (0.12, -0.285, -0.35, -0.27), "1_e": (-0.165, -0.285, -0.355, -0.27), "2_d": (0.12, 0.03, -0.05, -0.03), "2_e": (-0.165, 0.03, -0.045, -0.03)}


def rig_lodinha(m):
    vs = [v.co for v in m.data.vertices]
    c = Vector((-0.025, 0.0, 0.0))  # o corpo veio um pouco para o lado
    anca, ombro = Vector((c.x + 0.01, 0.02, 0.2)), Vector((c.x, -0.25, 0.23))
    meio, base, nuca = (anca + ombro) / 2, Vector((c.x, -0.3, 0.245)), Vector((c.x + 0.005, -0.375, 0.265))
    ossos = [
        {"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False},
        {"nome": "quadril", "cabeca": anca, "cauda": meio, "pai": "raiz"},
        {"nome": "peito", "cabeca": meio, "cauda": base, "pai": "quadril", "liga": True},
        {"nome": "pescoco", "cabeca": base, "cauda": nuca, "pai": "peito", "liga": True},
        {"nome": "cabeca", "cabeca": nuca, "cauda": Vector((0.01, -0.495, 0.235)), "pai": "pescoco", "liga": True},
    ]
    ossos += cadeia("rabo", [Vector(p) for p in [(-0.01, 0.08, 0.2), (0.0, 0.17, 0.175), (0.025, 0.26, 0.15), (0.08, 0.34, 0.125), (0.14, 0.41, 0.1), (0.2, 0.49, 0.08)]], "quadril")
    for fl, (x, y, dedo, alto) in PATAS_LODINHA.items():
        sg = 1 if fl[-1] == "d" else -1
        topo = Vector((c.x + sg * 0.09, alto, 0.19))
        pts = [topo]
        for k in (0.14, 0.085):
            fat = [v for v in vs if abs(v.z - k) < 0.02 and (v.x - x) ** 2 + (v.y - y) ** 2 < 0.075 ** 2]
            pts.append(Vector((sum(v.x for v in fat) / len(fat), sum(v.y for v in fat) / len(fat), k)) if fat else Vector((x, y, k)))
        tornozelo = Vector((x, y, 0.045))
        pts.append(tornozelo)
        ossos += cadeia(f"pata{fl}", pts, "peito" if fl[0] == "1" else "quadril")
        ossos.append({"nome": f"pe{fl}", "cabeca": tornozelo, "cauda": Vector((x, dedo, 0.012)), "pai": f"pata{fl}_c", "liga": True})
    return criar_armadura(ossos)


def pesos_lodinha(m, arm):
    corpo = ["quadril", "peito", "pescoco", "cabeca", "rabo_a", "rabo_b", "rabo_c", "rabo_d", "rabo_e"] + [f"pata{fl}_a" for fl in PATAS_LODINHA]
    sementes = {
        "cabeca": [(0.0, -0.46, 0.27), (0.03, -0.45, 0.23), (-0.03, -0.45, 0.23), (-0.12, -0.38, 0.34), (0.07, -0.36, 0.34), (-0.1, -0.36, 0.38), (0.0, -0.42, 0.31), (0.08, -0.33, 0.33)],
        "corpo": [(-0.02, -0.2, 0.33), (-0.02, 0.0, 0.31), (-0.02, -0.12, 0.13), (0.06, -0.12, 0.2), (-0.12, -0.12, 0.2), (0.0, 0.2, 0.22), (0.1, 0.38, 0.13), (0.2, 0.48, 0.08), (0.0, 0.15, 0.12), (-0.02, -0.3, 0.33),
                  (0.08, -0.28, 0.27), (-0.14, -0.28, 0.27)],
    }
    regras = {"cabeca": ["cabeca", "pescoco"], "corpo": corpo}
    for fl, (x, y, dedo, alto) in PATAS_LODINHA.items():
        sementes["pata" + fl] = [(x, y, 0.1), (x, y, 0.05), (x, dedo + 0.02, 0.02), (x, y + 0.04, 0.03), (x, y, 0.13)]
        regras["pata" + fl] = [f"pata{fl}_a", f"pata{fl}_b", f"pata{fl}_c", f"pe{fl}", "peito" if fl[0] == "1" else "quadril"]
    pesar(m, arm, Grafo(m, voxel=0.008))
    pesar_por_peca(m, sementes, regras, 5.0, 4)


def anim_lodinha(arm):
    """Passo pesado de fera, cabeça baixa que balança; a cauda comprida vem atrás em ondas."""
    def cauda(P, acao, t):
        # a mola cuida do atraso; aqui só a onda de lado que nasce no quadril
        n, k = {"andar": (1, 0.1), "correr": (1, 0.12), "parado": (2, 0.12)}.get(acao, (0, 0.0))
        for i, s_ in enumerate("bcde"):
            P.gira(f"rabo_{s_}", Z, k * onda(t, n, 0.18 - 0.13 * i) if n else 0.0)
        if acao == "correr":
            P.gira("rabo_a", X, -0.08)
    molas = [Mola([f"rabo_{s_}" for s_ in "abcde"], 1.7, 0.4, 0.9), Mola(["cabeca"], 2.8, 0.45, 0.6)]
    anim_quatro_fluida("masc_lodinha", Marcha(26, 0.64, 0.085, 0.045, FASES_PASSO), Marcha(16, 0.44, 0.115, 0.06, FASES_TROTE), "mordida", False, 0.9, molas, cauda, 0.45, ("farejar", "uivar"))(arm)


MASCOTES["masc_lodinha"] = {"rig": rig_lodinha, "pesos": pesos_lodinha, "anim": anim_lodinha}
