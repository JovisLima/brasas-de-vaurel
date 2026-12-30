# Esqueletos e animações dos mascotes (scripts/mascotes.gd): as versões pequenas dos colossos e os companheiros
# Cogumelo-Lanterna e Fiapo. A Ruininha é a mesma malha da Ruína Andante: padrao.py.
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


if _eh_mascotes:
    # um arquivo por família: patas.py (Carapacinho e Tecelãozinho), dragao.py (Silencinho), serpente.py (Fiapo)
    _pasta = os.path.join(_aqui, "mascotes")
    for _f in sorted(os.listdir(_pasta)) if os.path.isdir(_pasta) else []:
        if _f.endswith(".py"):
            exec(open(os.path.join(_pasta, _f), encoding="utf-8").read(), globals())
    for _n in sys.argv[3:] or list(MASCOTES):
        construir_mascote(_n, sys.argv[1], sys.argv[2])
