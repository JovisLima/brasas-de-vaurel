## Closes dos pés com cada armadura (frente, lado, costas e de cima), uma linha por armadura.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 480x360 res://tests/fotos_botas.tscn -- <pasta> <m|f> [clipe] [tempo]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const TAM := Vector2i(480, 360)
## Giro do personagem e inclinação da câmera, em graus.
const VISTAS := [Vector2(0, -12), Vector2(90, -12), Vector2(180, -12), Vector2(0, -80)]


func _ready() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.45, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	we.environment = e
	add_child(we)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation_degrees = Vector3(-35, 25, 0)
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var sexo := a[1] if a.size() > 1 else "m"
	var clipe := a[2] if a.size() > 2 else ""
	var ids: Array = Game.ARMORS.keys() + Game.TRAJES.keys()
	ids.erase("nenhuma")
	var img := Image.create(TAM.x * VISTAS.size(), TAM.y * ids.size(), false, Image.FORMAT_RGBA8)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.62
	for n in ids.size():
		var p := Node3D.new()
		add_child(p)
		var m := VJ.montar(p, VJ.normalizar({"sexo": sexo}), 1.85)
		Equipamento.armadura(m, ids[n])
		var ap: AnimationPlayer = m.get_node("Anim")
		var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
		if clipe == "":
			ap.stop()
			sk.reset_bone_poses()
		else:
			ap.play(clipe)
			ap.seek(float(a[3]) if a.size() > 3 else 0.0, true)
			ap.pause()
		for i in VISTAS.size():
			p.rotation.y = deg_to_rad(VISTAS[i].x)
			await get_tree().process_frame
			await get_tree().process_frame
			var c := Vector3.ZERO
			for o in ["LeftFoot", "RightFoot"]:
				c += (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + o))).origin * 0.5
			cam.rotation = Vector3(deg_to_rad(VISTAS[i].y), 0, 0)
			cam.position = c + Vector3(0, 0.08, 0) + cam.global_transform.basis.z * 5.0
			await RenderingServer.frame_post_draw
			var foto := get_viewport().get_texture().get_image()
			foto.convert(Image.FORMAT_RGBA8)
			img.blit_rect(foto, Rect2i(Vector2i.ZERO, TAM), Vector2i(i * TAM.x, n * TAM.y))
		p.free()
	img.save_png(a[0].path_join("botas_%s_%s.png" % [sexo, clipe if clipe != "" else "descanso"]))
	print("ordem ", ids)
	get_tree().quit()
