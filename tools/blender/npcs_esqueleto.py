"""Esqueleto "mixamorig:" (com dedos) e pesos para um NPC do Tripo que veio sem rig.

As juntas são marcadas à mão em JUNTAS (altura do corpo = 1, de frente para +X, esquerda dele em +Y) e centradas na
seção da malha. As mãos copiam os dedos de um NPC já com rig (`modelo`). Os pesos saem do "bone heat" do Blender
numa cópia fechada (remesh por voxel), porque na malha original, cheia de peças soltas, ele falha.

Uso: python npcs_esqueleto.py <pasta dos .fbx> <modelo já com rig> nome [nome...]   (reescreve <nome>.fbx com o esqueleto)
"""
import os
import sys

import bpy
from mathutils import Matrix, Vector

M = "mixamorig:"
# lado esquerdo e o meio. O direito é espelhado; com "direita" ele é centrado na própria malha, a partir das juntas dadas ali
# (também com Y positivo) ou das do esquerdo: para quem o gerador fez com um pé ou braço mais à frente.
JUNTAS = {
    "quim": {"Hips": (0, 0, .47), "Spine": (-.005, 0, .53), "Spine1": (-.01, 0, .60), "Spine2": (-.015, 0, .68), "Neck": (-.02, 0, .785), "Head": (0, 0, .835), "HeadTop_End": (0, 0, 1.0),
             "Shoulder": (-.02, .03, .755), "Arm": (-.02, .115, .745), "ForeArm": (-.015, .245, .715), "Hand": (.015, .375, .71), "meio": (.02, .435, .713), "polegar": (.02, .41, .755),
             "UpLeg": (0, .055, .45), "Leg": (.005, .10, .26), "Foot": (-.01, .125, .065), "ToeBase": (.07, .155, .018), "Toe_End": (.12, .175, .018)},
    "fia": {"Hips": (0, 0, .43), "Spine": (-.005, 0, .485), "Spine1": (-.01, 0, .545), "Spine2": (-.015, 0, .61), "Neck": (-.015, 0, .71), "Head": (.01, 0, .755), "HeadTop_End": (0, 0, 1.0),
            "Shoulder": (-.02, .04, .67), "Arm": (-.02, .15, .64), "ForeArm": (0, .235, .585), "Hand": (.045, .32, .525), "meio": (.06, .39, .485), "polegar": (.07, .385, .55),
            "UpLeg": (0, .07, .40), "Leg": (.005, .125, .225), "Foot": (-.01, .155, .065), "ToeBase": (.07, .195, .018), "Toe_End": (.12, .22, .018)},
    "ilda": {"Hips": (0, 0, .46), "Spine": (-.01, 0, .525), "Spine1": (-.02, 0, .595), "Spine2": (-.03, 0, .67), "Neck": (0, 0, .765), "Head": (.03, 0, .80), "HeadTop_End": (.03, 0, .97),
             "Shoulder": (-.035, .05, .745), "Arm": (-.03, .185, .73), "ForeArm": (-.02, .30, .675), "Hand": (0, .405, .60), "meio": (.01, .45, .535), "polegar": (.05, .40, .55),
             "UpLeg": (-.01, .08, .42), "Leg": (.0, .165, .25), "Foot": (-.02, .195, .075), "ToeBase": (.065, .235, .02), "Toe_End": (.115, .26, .02)},
    "tito": {"Hips": (-.04, 0, .42), "Spine": (-.04, 0, .48), "Spine1": (-.045, 0, .55), "Spine2": (-.05, 0, .63), "Neck": (-.04, 0, .755), "Head": (-.01, 0, .80), "HeadTop_End": (0, 0, 1.0),
             "Shoulder": (-.06, .06, .72), "Arm": (-.06, .19, .68), "ForeArm": (-.055, .285, .57), "Hand": (-.04, .335, .485), "meio": (-.03, .38, .415), "polegar": (-.01, .295, .425),
             "UpLeg": (-.05, .09, .38), "Leg": (-.05, .14, .24), "Foot": (-.05, .16, .09), "ToeBase": (.05, .195, .025), "Toe_End": (.11, .22, .025)},
    "bia": {"Hips": (0, 0, .52), "Spine": (0, 0, .57), "Spine1": (0, 0, .63), "Spine2": (0, 0, .68), "Neck": (0, 0, .755), "Head": (.015, 0, .80), "HeadTop_End": (0, 0, 1.0),
            "Shoulder": (-.01, .03, .72), "Arm": (-.01, .10, .71), "ForeArm": (-.02, .165, .572), "Hand": (-.033, .252, .485), "meio": (-.04, .298, .435), "polegar": (-.01, .318, .475),
            "UpLeg": (-.01, .055, .46), "Leg": (-.02, .07, .26), "Foot": (-.07, .065, .08), "ToeBase": (0, .10, .02), "Toe_End": (.04, .115, .02),
            "direita": {"Hand": (.018, .249, .495), "meio": (.017, .308, .45), "polegar": (.035, .318, .493), "ForeArm": (.005, .165, .57), "UpLeg": (0, .06, .46), "Leg": (0, .10, .26), "Foot": (-.01, .135, .08), "ToeBase": (.05, .19, .02), "Toe_End": (.08, .23, .02)}},
    "pipa": {"Hips": (.04, 0, .36), "Spine": (.04, 0, .41), "Spine1": (.03, 0, .46), "Spine2": (.025, 0, .51), "Neck": (.03, 0, .585), "Head": (.05, 0, .625), "HeadTop_End": (.03, 0, .95),
             "Shoulder": (.01, .04, .555), "Arm": (.02, .125, .52), "ForeArm": (.03, .2, .43), "Hand": (.05, .258, .36), "meio": (.105, .34, .275), "polegar": (.158, .355, .37),
             "UpLeg": (.03, .05, .33), "Leg": (.07, .10, .21), "Foot": (.06, .14, .085), "ToeBase": (.13, .17, .025), "Toe_End": (.17, .19, .025),
             "direita": {"Shoulder": (0, .04, .555), "Arm": (-.02, .125, .52), "ForeArm": (-.05, .2, .43), "Hand": (-.07, .254, .365), "meio": (-.07, .33, .285), "polegar": (-.003, .36, .378),
                         "UpLeg": (.01, .05, .33), "Leg": (.01, .08, .21), "Foot": (-.03, .11, .085), "ToeBase": (.02, .15, .025), "Toe_End": (.05, .18, .025)}},
    "vigia_recruta": {"Hips": (-.01, 0, .46), "Spine": (-.01, 0, .52), "Spine1": (-.01, 0, .59), "Spine2": (-.01, 0, .67), "Neck": (-.01, 0, .785), "Head": (.01, 0, .825), "HeadTop_End": (0, 0, 1.0),
                      "Shoulder": (-.02, .05, .75), "Arm": (-.02, .15, .70), "ForeArm": (-.01, .225, .585), "Hand": (.013, .29, .475), "meio": (.027, .34, .397), "polegar": (.085, .382, .455),
                      "UpLeg": (-.02, .065, .42), "Leg": (-.02, .13, .25), "Foot": (-.04, .17, .10), "ToeBase": (.04, .24, .03), "Toe_End": (.10, .31, .03), "direita": {"Hand": (-.027, .293, .48), "meio": (.007, .36, .407), "polegar": (.06, .367, .475)}},
    "vigia_veterano": {"Hips": (-.02, 0, .35), "Spine": (-.02, 0, .41), "Spine1": (-.03, 0, .48), "Spine2": (-.04, 0, .56), "Neck": (-.01, 0, .68), "Head": (.02, 0, .715), "HeadTop_End": (.02, 0, .90),
                       "Shoulder": (-.05, .08, .655), "Arm": (-.05, .20, .61), "ForeArm": (-.03, .325, .49), "Hand": (-.01, .40, .385), "meio": (.02, .46, .31), "polegar": (.05, .355, .31),
                       "UpLeg": (0, .09, .31), "Leg": (.035, .185, .19), "Foot": (-.02, .18, .075), "ToeBase": (.05, .225, .025), "Toe_End": (.09, .26, .025)},
    "vigia_guarda_sino": {"Hips": (.05, 0, .43), "Spine": (.05, 0, .49), "Spine1": (.045, 0, .56), "Spine2": (.03, 0, .64), "Neck": (.01, 0, .755), "Head": (.03, 0, .80), "HeadTop_End": (.02, 0, .95),
                          "Shoulder": (-.01, .06, .73), "Arm": (-.01, .18, .69), "ForeArm": (0, .265, .565), "Hand": (.05, .34, .437), "meio": (.073, .383, .382), "polegar": (.12, .413, .446),
                          "UpLeg": (.05, .07, .40), "Leg": (.05, .115, .22), "Foot": (.015, .125, .075), "ToeBase": (.07, .16, .02), "Toe_End": (.11, .19, .02),
                          "direita": {"Hand": (.023, .34, .445), "meio": (.05, .387, .387), "polegar": (.097, .413, .435)}},
    "odete": {"Hips": (-.02, 0, .43), "Spine": (-.01, 0, .49), "Spine1": (0, 0, .56), "Spine2": (0, 0, .64), "Neck": (.03, 0, .735), "Head": (.06, 0, .775), "HeadTop_End": (.06, 0, 1.0),
              "Shoulder": (0, .07, .70), "Arm": (.01, .20, .66), "ForeArm": (-.02, .295, .585), "Hand": (-.01, .36, .53), "meio": (.01, .45, .48), "polegar": (.075, .417, .53),
              "UpLeg": (-.03, .09, .38), "Leg": (-.03, .135, .23), "Foot": (-.04, .14, .085), "ToeBase": (.04, .19, .02), "Toe_End": (.08, .23, .02),
              "direita": {"Hand": (.09, .36, .505), "meio": (.11, .443, .455), "polegar": (.175, .4, .495), "ForeArm": (.04, .295, .575)}},
    "bento": {"Hips": (-.03, 0, .39), "Spine": (-.03, 0, .45), "Spine1": (-.04, 0, .53), "Spine2": (-.045, 0, .61), "Neck": (-.04, 0, .74), "Head": (0, 0, .785), "HeadTop_End": (0, 0, 1.0),
              "Shoulder": (-.05, .06, .70), "Arm": (-.05, .18, .645), "ForeArm": (-.04, .275, .53), "Hand": (-.047, .33, .44), "meio": (-.02, .43, .345), "polegar": (.107, .31, .35),
              "UpLeg": (-.03, .08, .36), "Leg": (-.03, .165, .21), "Foot": (-.05, .165, .10), "ToeBase": (.04, .22, .03), "Toe_End": (.10, .27, .03),
              "direita": {"Hand": (-.033, .337, .44), "meio": (-.007, .443, .355), "polegar": (.107, .307, .345)}},
    "lia": {"Hips": (.02, 0, .37), "Spine": (.02, 0, .42), "Spine1": (.02, 0, .48), "Spine2": (0, 0, .54), "Neck": (0, 0, .645), "Head": (.01, 0, .685), "HeadTop_End": (.01, 0, .91),
            "Shoulder": (-.02, .04, .60), "Arm": (-.02, .13, .58), "ForeArm": (-.02, .235, .545), "Hand": (-.015, .323, .525), "meio": (-.01, .41, .505), "polegar": (0, .403, .553),
            "UpLeg": (.01, .08, .33), "Leg": (.02, .155, .20), "Foot": (0, .165, .085), "ToeBase": (.08, .215, .025), "Toe_End": (.13, .26, .025),
            "direita": {"Hand": (-.037, .323, .527), "meio": (-.017, .417, .505), "polegar": (0, .403, .556)}},
    "zeca": {"Hips": (.02, 0, .38), "Spine": (.01, 0, .44), "Spine1": (-.01, 0, .52), "Spine2": (-.03, 0, .61), "Neck": (.03, 0, .745), "Head": (.08, 0, .785), "HeadTop_End": (.07, 0, .96),
             "Shoulder": (-.06, .08, .72), "Arm": (-.05, .22, .69), "ForeArm": (-.01, .34, .55), "Hand": (.035, .39, .43), "meio": (.045, .457, .335), "polegar": (.11, .303, .345),
             "UpLeg": (.02, .08, .34), "Leg": (.05, .155, .215), "Foot": (.03, .165, .095), "ToeBase": (.12, .21, .025), "Toe_End": (.17, .26, .025),
             "direita": {"Hand": (-.073, .39, .43), "meio": (-.027, .458, .335), "polegar": (.04, .305, .35), "UpLeg": (0, .08, .34), "Leg": (0, .145, .215), "Foot": (-.04, .16, .095), "ToeBase": (.05, .20, .025), "Toe_End": (.09, .25, .025)}},
    "rosa": {"Hips": (.03, 0, .44), "Spine": (.03, 0, .51), "Spine1": (.03, 0, .58), "Spine2": (.02, 0, .66), "Neck": (.01, 0, .765), "Head": (.03, 0, .81), "HeadTop_End": (.02, 0, 1.0),
             "Shoulder": (0, .04, .725), "Arm": (0, .12, .705), "ForeArm": (.01, .22, .605), "Hand": (.033, .305, .53), "meio": (.04, .365, .51), "polegar": (.085, .32, .48),
             "UpLeg": (.02, .08, .40), "Leg": (.02, .155, .23), "Foot": (-.01, .185, .09), "ToeBase": (.07, .225, .025), "Toe_End": (.11, .26, .025), "direita": {"Hand": (.017, .312, .53), "meio": (.017, .37, .51), "polegar": (.075, .335, .49)}},
    "voz_crianca": {"Hips": (.01, 0, .52), "Spine": (.01, 0, .57), "Spine1": (.01, 0, .61), "Spine2": (.01, 0, .66), "Neck": (.01, 0, .725), "Head": (.03, 0, .765), "HeadTop_End": (.02, 0, 1.0),
                    "Shoulder": (0, .03, .695), "Arm": (0, .095, .675), "ForeArm": (-.01, .19, .60), "Hand": (-.01, .275, .535), "meio": (0, .315, .52), "polegar": (.02, .29, .515),
                    "UpLeg": (.01, .045, .46), "Leg": (.02, .08, .24), "Foot": (0, .115, .07), "ToeBase": (.04, .145, .02), "Toe_End": (.07, .165, .02),
                    "direita": {"UpLeg": (0, .045, .46), "Leg": (-.01, .06, .24), "Foot": (-.035, .055, .07), "ToeBase": (.02, .07, .02), "Toe_End": (.05, .08, .02)}},
    "joca": {"Hips": (.04, 0, .38), "Spine": (.04, 0, .43), "Spine1": (.03, 0, .49), "Spine2": (.02, 0, .54), "Neck": (0, 0, .615), "Head": (.03, 0, .65), "HeadTop_End": (0, 0, .97),
             "Shoulder": (0, .04, .575), "Arm": (0, .115, .55), "ForeArm": (.02, .21, .49), "Hand": (.035, .267, .455), "meio": (.052, .347, .415), "polegar": (.062, .32, .49),
             "UpLeg": (.05, .06, .34), "Leg": (.05, .11, .22), "Foot": (.02, .125, .085), "ToeBase": (.10, .17, .025), "Toe_End": (.14, .20, .025),
             "direita": {"Hand": (.022, .265, .455), "meio": (.045, .345, .42), "polegar": (.07, .329, .49)}},
    "barqueiro": {"Hips": (.010, 0, .438), "Spine": (.010, 0, .497), "Spine1": (0, 0, .565), "Spine2": (-.010, 0, .643), "Neck": (-.010, 0, .779), "Head": (.019, 0, .823), "HeadTop_End": (.019, 0, .974), "Shoulder": (-.029, .049, .765), "Arm": (-.034, .136, .755), "ForeArm": (-.019, .243, .757), "Hand": (.010, .364, .762), "meio": (.035, .442, .760), "polegar": (.066, .419, .781), "UpLeg": (0, .073, .409), "Leg": (0, .122, .243), "Foot": (-.029, .146, .078), "ToeBase": (.058, .180, .024), "Toe_End": (.107, .195, .024), "direita": {"Hand": (.012, .353, .760), "meio": (.033, .436, .760), "polegar": (.072, .419, .779)}},
}
# peças que seguem um osso só (nome -> [(osso, (ponto, cor RGB) -> é da peça?)]): a carga das costas que passa rente à
# cabeça vai com o peito; as abas do elmo do veterano vão com a cabeça e as ombreiras, meio a meio com ombro e braço
def ombreira(y, z):
    return y > .14 and (z > .60 or (z > .565 and .18 < y < .31))


PRESOS = {
    "zeca": [("Spine2", lambda p, c: p.z > .81 and (p.x < .01 or (abs(p.y) > .085 and p.z > .875 and p.x < .11) or abs(p.y) > .118))],
    "lia": [("Spine2", lambda p, c: p.z > .62 and p.x < -.015 and (p.y < -.14 or (p.y < -.045 and c[0] > c[2] * 1.15 and c[1] > c[0] * .6)))],
    "vigia_veterano": [("Head", lambda p, c: p.z > .70 and abs(p.y) < .122),
                       ("LeftShoulder LeftArm", lambda p, c: ombreira(p.y, p.z)), ("RightShoulder RightArm", lambda p, c: ombreira(-p.y, p.z))],
}
# nestes o pulso é centrado sozinho; nos outros a mão foi marcada dos dois lados numa vista com grade
MAO_CENTRADA = ("quim", "fia", "ilda", "tito", "vigia_veterano", "voz_crianca")
CENTRAR = {"ForeArm": .05, "Hand": .035, "Leg": .09, "Foot": .06}


def abrir(caminho):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=caminho)
    malha = next(o for o in bpy.data.objects if o.type == "MESH")
    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    return malha, arm


def modelo_da_mao(arm):
    """Ossos da mão esquerda do modelo no quadro (eixo da mão, lado do polegar, resto), na unidade punho -> base do dedo médio."""
    h = {b.name[len(M):]: arm.matrix_world @ b.head_local for b in arm.data.bones}
    q, t = quadro(h["LeftHand"], h["LeftHandMiddle1"], h["LeftHandThumb2"])
    return {n[4:]: q.transposed() @ (p - h["LeftHand"]) / t for n, p in h.items() if n.startswith("LeftHand") and n != "LeftHand"}


def quadro(punho, meio, polegar):
    y = (meio - punho).normalized()
    z = polegar - punho
    z = (z - y * z.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed(), (meio - punho).length


def centrar(j, vs, mao):
    r = dict(j)
    for n, raio in CENTRAR.items():
        if n == "Hand" and not mao:
            continue
        ant = Vector(j[{"ForeArm": "Arm", "Hand": "ForeArm", "Leg": "UpLeg", "Foot": "Leg"}[n]])
        p = Vector(j[n])
        e = (p - ant).normalized()
        for _ in range(4):
            perto = [v for v in vs if abs((v - p).dot(e)) < .012 and ((v - p) - e * (v - p).dot(e)).length < raio]
            if len(perto) < 8:
                break
            c = Vector([(min(v[i] for v in perto) + max(v[i] for v in perto)) / 2 for i in range(3)])
            p += (c - p) - e * (c - p).dot(e)
        r[n] = p
    return r


def lado(nome, marcas, vs, dedos):
    """Juntas centradas na malha e as do braço, da mão com dedos e da perna de um lado (Y positivo)."""
    j = {n: Vector(p) for n, p in centrar({n: Vector(p) for n, p in marcas.items()}, vs, nome in MAO_CENTRADA).items()}
    q, t = quadro(j["Hand"], j["meio"], j["polegar"])
    print("JUNTAS", nome, {n: tuple(round(x, 3) for x in j[n]) for n in CENTRAR})
    r = {n: j[n] for n in ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")}
    for n, p in dedos.items():
        r[n] = j["Hand"] + q @ (p * t)
    return j, r


def tirar_mecha(malha):
    """Tira a mecha branca que o gerador pendurou atrás das pernas da Ilda e fecha o buraco com a cor da calça.
    Só depois dos pesos: malha aberta estraga a cópia fechada."""
    import bmesh
    import numpy as np
    im = next(i for i in bpy.data.images if i.size[0] > 0)
    larg, alt = im.size
    px = np.empty(larg * alt * 4, dtype=np.float32)
    im.pixels.foreach_get(px)
    px = px.reshape(alt, larg, 4)
    bm = bmesh.new()
    bm.from_mesh(malha.data)
    uv = bm.loops.layers.uv.active
    bmesh.ops.remove_doubles(bm, verts=[v for v in bm.verts if v.co.x < -.05 and .13 < v.co.z < .5 and abs(v.co.y) < .1], dist=1e-4)

    def cor(f):
        u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
        return px[int(u.y * alt) % alt, int(u.x * larg) % larg, :3]

    perto = [f for f in bm.faces if f.calc_center_median().x < -.09 and .15 < f.calc_center_median().z < .47 and abs(f.calc_center_median().y) < .06]
    # mecha = tudo o que passa de trás da calça, mais o branco que encosta nela
    fora = [f for f in perto if f.calc_center_median().x < -.14 or (min(cor(f)) > .3 and max(cor(f)) - min(cor(f)) < .16)]
    calca = next(f for f in bm.faces if .3 < f.calc_center_median().z < .4 and f.calc_center_median().x < -.09 and f not in fora and cor(f)[2] > cor(f)[0] * 1.6)
    ponto = calca.loops[0][uv].uv.copy()
    bmesh.ops.delete(bm, geom=fora, context="FACES")
    # migalhas soltas na região
    vistos, soltos = set(), []
    for v in bm.verts:
        if v in vistos:
            continue
        ilha, fila = [], [v]
        vistos.add(v)
        while fila:
            a = fila.pop()
            ilha.append(a)
            for e in a.link_edges:
                b = e.other_vert(a)
                if b not in vistos:
                    vistos.add(b)
                    fila.append(b)
        if len(ilha) < 60 and all(w.co.x < -.08 and w.co.z < .48 for w in ilha):
            soltos += ilha
    bmesh.ops.delete(bm, geom=soltos, context="VERTS")
    beira = [e for e in bm.edges if e.is_boundary and e.verts[0].co.x < -.07 and .14 < e.verts[0].co.z < .49 and abs(e.verts[0].co.y) < .08]
    novas = bmesh.ops.holes_fill(bm, edges=beira, sides=0)["faces"]
    novas = bmesh.ops.triangulate(bm, faces=novas)["faces"]
    # sobra clara em volta do remendo: cor da calça
    novas += [f for f in bm.faces if f not in novas and f.calc_center_median().x < -.03 and .17 < f.calc_center_median().z < .42 and abs(f.calc_center_median().y) < .05 and cor(f)[2] < cor(f)[0] * 1.3]
    for f in novas:
        f.smooth = True
        for l in f.loops:
            l[uv].uv = ponto
    print("MECHA", len(fora), "faces fora,", len(novas), "de remendo")
    bm.to_mesh(malha.data)
    bm.free()


def cores(malha):
    """Cor da textura em cada vértice."""
    im = next(i for i in bpy.data.images if i.size[0] > 0)
    larg, alt = im.size
    px = im.pixels[:]
    uv = malha.data.uv_layers.active.data
    cor = {}
    for l in malha.data.loops:
        u = uv[l.index].uv
        k = (int(u.y * alt) % alt * larg + int(u.x * larg) % larg) * 4
        cor[l.vertex_index] = px[k:k + 3]
    return cor


def prender(malha, regras):
    cor = cores(malha)
    for osso, eh in regras:
        fica = [v.index for v in malha.data.vertices if v.index in cor and eh(v.co, cor[v.index])]
        for g in malha.vertex_groups:
            g.remove(fica)
        for o in osso.split():
            malha.vertex_groups[M + o].add(fica, 1.0 / len(osso.split()), "REPLACE")
        print("PRESO", osso, len(fica), "vértices")


def capa(malha):
    """Capa do guarda do Sino: do ombro ao quadril segue a coluna (os braços não a puxam); da coxa para baixo, as pernas a levam."""
    niveis = [(.43, "Hips"), (.49, "Spine"), (.56, "Spine1"), (.66, "Spine2")]
    cor = cores(malha)
    n = 0
    for v in malha.data.vertices:
        c, z = cor.get(v.index), v.co.z
        if c is None or not (z < .80 and v.co.x < .02 and c[0] > c[1] * 1.6 and c[2] > c[1] * .95):
            continue
        if z < .43 and v.co.x > -.05 and abs(v.co.y) < .19:
            continue  # perna e bota escuras
        if z >= .43 and abs(v.co.y) > .15 + (.70 - z) * .25:
            continue  # manga escura
        n += 1
        w = {}
        if z < .43:
            perna = .75 * min((.43 - z) / .2, 1.0)
            canela = .65 * min(max((.30 - z) / .16, 0.0), 1.0)  # a barra acompanha a bota que sobe atrás
            esq = min(max(v.co.y / .20 + .5, 0.0), 1.0)
            w = {M + "Hips": 1 - perna}
            for l, x in (("Left", esq), ("Right", 1 - esq)):
                w[M + l + "UpLeg"] = perna * x * (1 - canela)
                w[M + l + "Leg"] = perna * x * canela
        elif z >= .66:
            w = {M + "Spine2": 1.0}
        else:
            for (z0, a), (z1, b) in zip(niveis, niveis[1:]):
                if z0 <= z < z1:
                    w = {M + a: (z1 - z) / (z1 - z0), M + b: (z - z0) / (z1 - z0)}
        # junto da manga os pesos antigos voltam aos poucos, para a capa não rasgar ali
        f = 1.0 if z < .43 else min(max((.15 + (.70 - z) * .25 - abs(v.co.y)) / .07, 0.0), 1.0)
        w = {g: x * f for g, x in w.items()}
        for gn, x in [(malha.vertex_groups[g.group].name, g.weight) for g in v.groups]:
            w[gn] = w.get(gn, 0.0) + x * (1 - f)
            malha.vertex_groups[gn].remove([v.index])
        for g, x in w.items():
            malha.vertex_groups[g].add([v.index], x, "REPLACE")
    print("CAPA", n, "vértices")


def fazer(nome, pasta, dedos):
    caminho = os.path.join(pasta, nome + ".fbx")
    malha, arm = abrir(caminho)
    if arm is not None:
        print(nome, "já tem esqueleto")
        return
    bpy.context.view_layer.objects.active = malha
    malha.data.transform(malha.matrix_world)
    malha.matrix_world = Matrix()
    vs = [v.co.copy() for v in malha.data.vertices]
    marcas = dict(JUNTAS[nome])
    outra = marcas.pop("direita", None)
    j, esq = lado(nome, marcas, vs, dedos)
    dir_ = esq
    if outra is not None:
        dir_ = lado(nome, {**marcas, **outra}, [Vector((v.x, -v.y, v.z)) for v in vs], dedos)[1]
    pais = {"Shoulder": "Spine2", "Arm": "LeftShoulder", "ForeArm": "LeftArm", "Hand": "LeftForeArm", "UpLeg": "Hips", "Leg": "LeftUpLeg", "Foot": "LeftLeg", "ToeBase": "LeftFoot", "Toe_End": "LeftToeBase"}
    for n in dedos:
        k = int(n[-1])
        pais[n] = "LeftHand" if k == 1 else "Left" + n[:-1] + str(k - 1)
    osso = {}
    for n, p in (("Hips", None), ("Spine", "Hips"), ("Spine1", "Spine"), ("Spine2", "Spine1"), ("Neck", "Spine2"), ("Head", "Neck"), ("HeadTop_End", "Head")):
        osso[n] = (j[n], p)
    for n in sorted(esq, key=lambda n: (n not in ("Shoulder",), n)):
        p = pais[n]
        osso["Left" + n] = (esq[n], p)
        osso["Right" + n] = (Vector((dir_[n].x, -dir_[n].y, dir_[n].z)), p.replace("Left", "Right"))
    dados = bpy.data.armatures.new("Armature")
    arm = bpy.data.objects.new("Armature", dados)
    bpy.context.scene.collection.objects.link(arm)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    filho = {}
    for n, (p, pai) in osso.items():
        if pai and (pai not in filho or n.endswith(("Middle1", "Spine", "Spine1", "Spine2", "Neck"))):
            filho[pai] = n
    for n, (p, pai) in osso.items():
        b = dados.edit_bones.new(M + n)
        b.head = p
        b.tail = osso[filho[n]][0] if n in filho else p + (p - osso[pai][0]).normalized() * .02
        b.use_deform = not n.endswith(("_End", "4"))
    for n, (p, pai) in osso.items():
        if pai:
            dados.edit_bones[M + n].parent = dados.edit_bones[M + pai]
    bpy.ops.object.mode_set(mode="OBJECT")
    # cópia fechada para o bone heat
    casca = malha.copy()
    casca.data = malha.data.copy()
    bpy.context.scene.collection.objects.link(casca)
    casca.data.materials.clear()
    rm = casca.modifiers.new("r", "REMESH")
    rm.mode, rm.voxel_size = "VOXEL", .0065
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = casca
    casca.select_set(True)
    bpy.ops.object.modifier_apply(modifier="r")
    # um pedaço solto sem osso derruba a conta toda: fica só o maior; e a conta falha em corpo pequeno (1 m), então x100
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.separate(type="LOOSE")
    bpy.ops.object.mode_set(mode="OBJECT")
    partes = sorted(bpy.context.selected_objects, key=lambda o: -len(o.data.vertices))
    for o in partes[1:]:
        bpy.data.objects.remove(o)
    casca = partes[0]
    print("CASCA", nome, len(partes), "pedaços")
    grande = Matrix.Scale(100, 4)
    casca.data.transform(grande)
    arm.data.transform(grande)
    bpy.ops.object.select_all(action="DESELECT")
    casca.select_set(True)
    arm.select_set(True)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    cheios = sum(1 for v in casca.data.vertices if v.groups)
    casca.parent = None
    casca.data.transform(grande.inverted())
    arm.data.transform(grande.inverted())
    print("PESOS", nome, "%d de %d vértices da casca" % (cheios, len(casca.data.vertices)))
    for b in dados.bones:
        if b.use_deform:
            malha.vertex_groups.new(name=b.name)
    dt = malha.modifiers.new("dt", "DATA_TRANSFER")
    dt.object = casca
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src, dt.layers_vgroup_select_dst = "ALL", "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = malha
    malha.select_set(True)
    bpy.ops.object.modifier_apply(modifier="dt")
    bpy.data.objects.remove(casca)
    if nome == "ilda":
        tirar_mecha(malha)
    if nome in PRESOS:
        prender(malha, PRESOS[nome])
    if nome == "vigia_guarda_sino":
        capa(malha)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = malha
    malha.select_set(True)
    bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    md = malha.modifiers.new("Armature", "ARMATURE")
    md.object = arm
    malha.parent = arm
    os.replace(caminho, os.path.join(pasta, nome + "_sem_rig.fbx"))
    bpy.ops.export_scene.fbx(filepath=caminho, path_mode="COPY", embed_textures=True, add_leaf_bones=False, bake_anim=False, use_armature_deform_only=False)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    _, a = abrir(os.path.join(args[0], args[1] + ".fbx"))
    mao = modelo_da_mao(a)
    for nome in args[2:]:
        fazer(nome, args[0], mao)
