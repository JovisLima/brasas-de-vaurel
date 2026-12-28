# Esqueletos e animações dos mascotes (scripts/mascotes.gd): as versões pequenas dos colossos, a Ruininha (a mesma malha
# da Ruína Andante), e os companheiros Cogumelo-Lanterna e Fiapo.
#
# Cada malha é separada nas peças que o olho vê (pesos_regioes.py): casco, torre, sino, pedra e metal ficam num osso só e
# não entortam; a dobra acontece na junta. As passadas prendem o pé no chão (anim_fluida.py) e a velocidade de cada uma sai
# impressa como PASSO, para "marcha" em scripts/inimigo_tripo.gd.
#
# Rodar sem abrir o Blender (pip install bpy):
#   python3 tools/blender/kit_mascotes.py <pasta com os .glb sem esqueleto> assets/modelos/tripo [nomes...]
import math
import os
import sys

_eh_mascotes = __name__ == "__main__"
if _eh_mascotes:
    _aqui = os.path.dirname(os.path.abspath(__file__))
    __name__ = "kit_mascotes"  # os arquivos carregados aqui também têm uma parte de linha de comando
    for _f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py", "pesos_regioes.py",
               "kit_inimigos.py"):
        exec(open(os.path.join(_aqui, _f), encoding="utf-8").read(), globals())

MASCOTES = {}


def dos_dois(pts):
    """Os mesmos pontos espelhados em x."""
    return [(sg * x, y, z) for x, y, z in pts for sg in (1, -1)]


def degrau(v, de, ate):
    """0 em `de`, 1 em `ate`, macio no meio."""
    return suave((v - de) / (ate - de))


def rigido(osso):
    return lambda p: {osso: 1.0}


def pesar_pecas(m, arm, sementes, regras, vinco=14.0, alisa=2, soltar=None):
    """Pesos só pelas peças (sem o calor dos ossos): regras {peça: ponto -> {osso: peso}}."""
    for g in list(m.vertex_groups):
        m.vertex_groups.remove(g)
    peca = pesar_por_peca(m, sementes, regras, vinco, alisa, soltar)
    m.parent = arm
    for md in list(m.modifiers):
        if md.type == 'ARMATURE':
            m.modifiers.remove(md)
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return peca


def construir_mascote(nome, origem, destino):
    M = MASCOTES[nome]
    m = importar(os.path.join(origem, M.get("arquivo", nome) + ".glb"))
    arm = M["rig"](m)
    M["pesos"](m, arm)
    if "ajuste" in M:
        M["ajuste"](m, arm)
    M["anim"](arm)
    exportar(arm, m, os.path.join(destino, nome + ".glb"))
    print("MASCOTE", nome, "ossos", len(arm.data.bones), "acoes", [t.name for t in arm.animation_data.nla_tracks])


# ================================================================ Ruininha e Ruína Andante
# Casinha de pedra que anda: a casa inteira é um bloco, as pernas são pilhas de pedra com um toco de madeira no joelho, o
# sino rachado do peito balança solto na argola e os punhos de pedra vão atrás dos braços de tora.
def rig_ruina(m):
    sino = [{"nome": "sino", "cabeca": Vector((0.0, -0.135, 0.605)), "cauda": Vector((0.0, -0.16, 0.42)), "pai": "peito"}]
    L = dict(quadril_z=0.285, peito_z=0.45, pescoco_z=0.66, topo_z=0.9, perna_x=0.1, joelho_x=0.105, joelho_z=0.172,
             tornozelo_z=0.09, pe_x=0.125, pe_frente=-0.075, ombro=(0.205, 0.575), cotovelo=(0.245, 0.5), pulso=(0.275, 0.43), mao=(0.3, 0.33))
    return rig_bipede(m, L, sino)


def pesos_ruina(m, arm):
    sementes = {
        "casa": dos_dois([(0.0, -0.1, 0.76), (0.12, -0.11, 0.6), (0.17, -0.11, 0.48), (0.1, 0.12, 0.5), (0.03, 0.12, 0.7), (0.0, 0.0, 0.9), (0.12, -0.13, 0.35),
                          (0.06, -0.12, 0.33), (0.13, 0.12, 0.34), (0.15, 0.0, 0.72), (0.2, -0.1, 0.68), (0.2, 0.1, 0.68), (0.0, -0.1, 0.35), (0.08, -0.11, 0.6), (0.18, 0.1, 0.45),
                          (0.19, 0.0, 0.655), (0.19, 0.09, 0.64), (0.19, -0.08, 0.64)])
        + [(0.15, 0.05, 0.9), (0.0, 0.0, 0.3)],
        "sino": [(0.0, -0.21, 0.45), (0.0, -0.18, 0.52), (0.05, -0.16, 0.45), (-0.05, -0.16, 0.45), (0.0, -0.16, 0.4), (0.0, -0.15, 0.59)],
    }
    regras = {"casa": rigido("peito"), "sino": rigido("sino")}
    for l, sg in LADOS:
        sementes["braco_" + l] = [(sg * 0.23, 0.04, 0.6), (sg * 0.27, 0.0, 0.52), (sg * 0.25, 0.05, 0.46)]
        sementes["punho_" + l] = [(sg * 0.32, 0.0, 0.38), (sg * 0.27, 0.05, 0.33), (sg * 0.24, -0.02, 0.36), (sg * 0.3, 0.1, 0.38)]
        sementes["perna_" + l] = [(sg * 0.11, 0.02, 0.23), (sg * 0.1, 0.0, 0.2), (sg * 0.11, 0.04, 0.17), (sg * 0.1, 0.03, 0.27)]
        sementes["bota_" + l] = [(sg * 0.12, -0.04, 0.12), (sg * 0.14, -0.08, 0.04), (sg * 0.12, 0.1, 0.05), (sg * 0.18, 0.02, 0.04), (sg * 0.07, 0.02, 0.05), (sg * 0.13, 0.08, 0.12),
                                (sg * 0.18, 0.0, 0.13), (sg * 0.08, 0.0, 0.13), (sg * 0.17, 0.08, 0.13)]
        regras["braco_" + l] = lambda p, l=l: {f"braco_{l}_a": degrau(p.z, 0.47, 0.52), f"braco_{l}_b": 1.0 - degrau(p.z, 0.47, 0.52) + 1e-4}
        regras["punho_" + l] = rigido("mao_" + l)
        regras["perna_" + l] = lambda p, l=l: {f"perna_{l}_a": degrau(p.z, 0.15, 0.19) + 1e-4, f"perna_{l}_b": 1.0 - degrau(p.z, 0.15, 0.19)}
        regras["bota_" + l] = rigido("pe_" + l)
    return pesar_pecas(m, arm, sementes, regras)


def anim_ruina(arm):
    """Passo de quem carrega uma casa: devagar, a sola inteira no chão, a casa tomba para a perna de apoio."""
    molas = [Mola(["sino"], 1.35, 0.1, 1.5)] + [Mola([f"mao_{l}"], 2.4, 0.35, 0.7) for l in "de"]

    def sacudir(t):  # parada, balança a casa de um lado para o outro e o sino toca
        P = Pose()
        k = pulso(t, 0.5, 0.42)
        P.gira("quadril", Y, 0.11 * k * onda(t, 5))
        P.gira("quadril", Z, 0.08 * k * onda(t, 5, 0.2))
        P.move("quadril", (0.02 * k * onda(t, 5), 0, -0.012 * k))
        for l, sg in LADOS:
            braco(P, l, sg, abre=0.12 + 0.3 * k, cotovelo=0.25 * k, frente=0.1 * k * onda(t, 5, 0.25))
            perna(P, l, joelho=0.12 * k, sg=sg)
        return P
    anim_dois_fluida("masc_ruininha", (30, 0.62, 0.075, 0.045), (16, 0.24, 0.13, 0.08), golpe_marreta, 1.0, 0.03, 0.22, molas=molas, pedra=True, salto=0.032,
                     especiais={"gesto": (72, sacudir)})(arm)


MASCOTES["and_ruina"] = {"rig": rig_ruina, "pesos": pesos_ruina, "anim": anim_ruina}


if _eh_mascotes:
    # um arquivo por família: patas.py (Carapacinho e Tecelãozinho), dragao.py (Silencinho), serpente.py (Fiapo)
    _pasta = os.path.join(_aqui, "mascotes")
    for _f in sorted(os.listdir(_pasta)) if os.path.isdir(_pasta) else []:
        if _f.endswith(".py"):
            exec(open(os.path.join(_pasta, _f), encoding="utf-8").read(), globals())
    for _n in sys.argv[3:] or list(MASCOTES):
        construir_mascote(_n, sys.argv[1], sys.argv[2])
