# Quando e onde cada pedra de um colosso bate no chão no clipe "morrer", para o pó, o som e o tremor da morte (CAI em
# scripts/vfx_golpes/eco.gd). Conta como batida a freada brusca de uma pedra que vinha caindo e já encosta no chão.
#
#   python tools/blender/impactos_morte.py assets/modelos/tripo/col_eco.glb [primeiro quadro=97] [metros por unidade=11.74]
#
# Escreve linhas [quadro, para o lado "d" (m), para a frente (m), raio do pó (m), tremor] e, no comentário, a pedra.
import sys

import bpy
import numpy as np

arquivo = sys.argv[1]
primeiro = int(sys.argv[2]) if len(sys.argv) > 2 else 97
metros = float(sys.argv[3]) if len(sys.argv) > 3 else 11.74

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
bpy.ops.import_scene.gltf(filepath=arquivo)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
malha = max((o for o in bpy.data.objects if o.type == 'MESH' and o.parent == arm), key=lambda o: len(o.data.polygons))
nomes = [g.name for g in malha.vertex_groups]
dono = np.array([max(v.groups, key=lambda g: g.weight).group for v in malha.data.vertices])
arm.animation_data_create()
for t in arm.animation_data.nla_tracks:
    t.mute = True
clipe = next(a for a in bpy.data.actions if a.name.startswith("morrer"))
arm.animation_data.action = clipe
if clipe.slots:
    arm.animation_data.action_slot = clipe.slots[0]

caminho, tamanho = {}, {}
giro = np.array(malha.matrix_world)[:3, :3].T
for q in range(int(clipe.frame_range[1] - clipe.frame_range[0]) + 1):
    bpy.context.scene.frame_set(int(clipe.frame_range[0]) + q)
    viva = malha.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    co = np.empty(len(viva.vertices) * 3, np.float32)
    viva.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3) @ giro * metros
    for i, nome in enumerate(nomes):
        p = co[dono == i]
        if len(p):
            caminho.setdefault(nome, []).append([*p.mean(0), p[:, 2].min()])
            if q == 0:
                tamanho[nome] = float(np.prod(p.max(0) - p.min(0)) ** (1 / 3))

linhas = []
for nome, c in caminho.items():
    c = np.array(c)
    v = np.gradient(c[:, 2]) * 30
    ultima = -9
    for q in range(primeiro, len(c) - 2):
        if v[q + 1] - v[q - 1] > 2.4 and v[q - 1] < -2.8 and c[q, 3] < 0.65 and q - ultima > 6:
            ultima = q
            t = tamanho[nome]
            linhas.append((q, c[q, 0], -c[q, 1], np.clip(0.8 * t, 0.7, 2.9), np.clip(t * -v[q - 1] / 60, 0.04, 0.6), nome, -v[q - 1]))
# batidas quase juntas, no mesmo lugar, são uma só: fica a mais forte
juntas = []
for b in sorted(linhas, key=lambda b: -b[4] * b[3]):
    for j in juntas:
        if abs(b[0] - j[0][0]) <= 4 and np.hypot(b[1] - j[0][1], b[2] - j[0][2]) < 2.4:
            j.append(b)
            break
    else:
        juntas.append([b])
for j in sorted(juntas, key=lambda j: j[0][0]):
    q, x, z, r, f, nome, vel = j[0]
    print("\t[%d, %.1f, %.1f, %.1f, %.2f],  # %s, %.0f m/s" % (q, x, z, min(2.9, r + 0.15 * (len(j) - 1)), f, " + ".join(b[5] for b in j), vel))
