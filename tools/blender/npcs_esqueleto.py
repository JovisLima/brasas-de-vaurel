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
# lado esquerdo (o direito é espelhado) e o meio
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
}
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


def centrar(j, vs):
    r = dict(j)
    for n, raio in CENTRAR.items():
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
    j = {n: Vector(p) for n, p in centrar({n: Vector(p) for n, p in JUNTAS[nome].items()}, vs).items()}
    q, t = quadro(j["Hand"], j["meio"], j["polegar"])
    print("JUNTAS", nome, {n: tuple(round(x, 3) for x in j[n]) for n in CENTRAR})
    esq = {n: j[n] for n in ("Shoulder", "Arm", "ForeArm", "Hand", "UpLeg", "Leg", "Foot", "ToeBase", "Toe_End")}
    for n, p in dedos.items():
        esq[n] = j["Hand"] + q @ (p * t)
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
        osso["Right" + n] = (Vector((esq[n].x, -esq[n].y, esq[n].z)), p.replace("Left", "Right"))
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
