# Fotos rápidas de um modelo no Blender (Workbench, com a textura), para conferir rig e poses.
# Uso no Blender: exec(open(r".../vista.py").read()); fotos("C:/saida/nome", ["frente", "lado"])
import bpy, math, mathutils


def _limites():
    pts = []
    dg = bpy.context.evaluated_depsgraph_get()
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and not o.hide_render:
            oe = o.evaluated_get(dg)
            me = oe.to_mesh()
            mw = o.matrix_world
            pts += [mw @ v.co for v in me.vertices]
            oe.to_mesh_clear()
    mn = mathutils.Vector([min(p[i] for p in pts) for i in range(3)])
    mx = mathutils.Vector([max(p[i] for p in pts) for i in range(3)])
    return mn, mx


VISTAS = {
    # direção de onde a câmera olha (o modelo olha para -Y no Blender)
    "frente": mathutils.Vector((0, -1, 0.12)),
    "lado": mathutils.Vector((1, 0, 0.12)),
    "tras": mathutils.Vector((0, 1, 0.15)),
    "cima": mathutils.Vector((0.001, -0.001, 1)),
    "tres_quartos": mathutils.Vector((0.8, -1, 0.45)),
}


def marcar_ossos(arm, raio=0.008):
    """Varetas coloridas no lugar de cada osso (só para as fotos de conferência)."""
    import bmesh
    for o in list(bpy.data.objects):
        if o.name.startswith("_osso"):
            bpy.data.objects.remove(o)
    cores = {}
    for b in arm.pose.bones:
        h = arm.matrix_world @ b.head
        t = arm.matrix_world @ b.tail
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=raio * 1.6, radius2=raio * 0.5, depth=(t - h).length)
        me = bpy.data.meshes.new("_osso")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("_osso_" + b.name, me)
        bpy.context.scene.collection.objects.link(ob)
        d = (t - h).normalized()
        ob.matrix_world = mathutils.Matrix.Translation((h + t) / 2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
        ob.color = (1, 0.2, 0.1, 1) if "_e" in b.name or b.name.endswith("_e") else ((0.2, 0.6, 1, 1) if "_d" in b.name or b.name.endswith("_d") else (1, 0.9, 0.2, 1))
        ob.show_in_front = True


def fotos_ossos(arm, base, vistas=("frente", "lado", "cima"), res=600):
    marcar_ossos(arm)
    sc = bpy.context.scene
    sc.display.shading.color_type = 'OBJECT'
    sc.display.shading.show_xray = True
    sc.display.shading.xray_alpha = 0.35
    for o in bpy.context.scene.objects:
        if o.type == 'MESH' and not o.name.startswith("_osso"):
            o.color = (0.55, 0.6, 0.65, 1)
    out = fotos(base, vistas, res, _sem_cor=True)
    sc.display.shading.show_xray = False
    for o in list(bpy.data.objects):
        if o.name.startswith("_osso"):
            bpy.data.objects.remove(o)
    return out


def quadros(arm, acao, fracoes, base, vista="tres_quartos", res=400):
    """Fotos de uma animação em várias frações do tempo (para conferir a pose)."""
    act = bpy.data.actions[acao]
    for tr in arm.animation_data.nla_tracks:
        tr.mute = True
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and act.slots:
        arm.animation_data.action_slot = act.slots[0]
    ini, fim = act.frame_range
    sc = bpy.context.scene
    mn, mx = _limites()
    folga = (mx - mn) * 0.25
    lim = (mn - folga, mx + folga)
    out = []
    for f in fracoes:
        sc.frame_set(int(round(ini + (fim - ini) * f)))
        out += fotos(f"{base}_{acao}_{int(f * 100):02d}", [vista], res, limites=lim)
    arm.animation_data.action = None
    for tr in arm.animation_data.nla_tracks:
        tr.mute = False
    sc.frame_set(1)
    return out


def fotos(base, vistas=("frente", "lado", "tres_quartos"), res=512, limites=None, _sem_cor=False):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light = 'STUDIO'
    if not _sem_cor:
        sc.display.shading.color_type = 'TEXTURE'
        sc.display.shading.show_xray = False
    sc.render.resolution_x = res
    sc.render.resolution_y = res
    sc.render.film_transparent = False
    sc.display.shading.background_type = 'VIEWPORT' if hasattr(sc.display.shading, 'background_type') else None
    cam = bpy.data.objects.get("_cam")
    if cam is None:
        cam = bpy.data.objects.new("_cam", bpy.data.cameras.new("_cam"))
        sc.collection.objects.link(cam)
    cam.data.type = 'ORTHO'
    sc.camera = cam
    mn, mx = limites if limites else _limites()
    centro = (mn + mx) / 2
    tam = max(mx - mn) * 1.15
    cam.data.ortho_scale = tam
    saidas = []
    for v in vistas:
        d = VISTAS[v].normalized()
        cam.location = centro + d * tam * 3
        if v == "cima":
            cam.rotation_euler = (0, 0, 0)  # frente do bicho (-Y) embaixo na foto
        else:
            cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
        cam.data.clip_end = tam * 10
        sc.render.filepath = f"{base}_{v}.png"
        bpy.ops.render.render(write_still=True)
        saidas.append(sc.render.filepath)
    return saidas
