# Monta esqueleto, pesos e animações de uma criatura e grava o .glb no jogo.
#
# No Blender (pelo console Python ou pelo addon MCP):
#   exec(open(r"<repo>/tools/blender/construir.py", encoding="utf-8").read())
#   construir("col_carapacu")
#
# O modelo de partida é o .glb sem esqueleto que veio do Tripo (ORIGINAIS); o resultado substitui
# assets/modelos/tripo/<arquivo>.glb, com a mesma malha, textura, escala e frente (+Z no glTF).
import os

AQUI = os.path.dirname(os.path.abspath(__file__)) if "__file__" in globals() else None


def _carregar(pasta):
    for f in ("rig_lib.py", "rig_criaturas.py", "anim_criaturas.py", "anim_fluida.py", "kit_criaturas.py", "vista.py"):
        exec(open(os.path.join(pasta, f), encoding="utf-8").read(), globals())


def construir(arquivo, pasta_tools, originais, destino, fotos_em=None, voxel=0.008):
    _carregar(pasta_tools)
    spec = CRIATURAS[arquivo]
    m = importar(os.path.join(originais, arquivo + ".glb"))
    g = Grafo(m, voxel=voxel)
    arm = spec["rig"](m, g)
    info = pesar(m, arm, g)
    spec["anim"](arm)
    saida = exportar(arm, m, os.path.join(destino, arquivo + ".glb"))
    out = {"arquivo": saida, "ossos": len(arm.data.bones), "acoes": [t.name for t in arm.animation_data.nla_tracks]}
    out.update(info)
    if fotos_em:
        os.makedirs(fotos_em, exist_ok=True)
        base = os.path.join(fotos_em, arquivo)
        fotos_ossos(arm, base + "_ossos", ("frente", "lado"))
        for acao, fr in spec.get("fotos", {"andar": [0, 0.25], "atacar": [0.4, GOLPE + 0.03]}).items():
            quadros(arm, acao, fr, base)
    return out
