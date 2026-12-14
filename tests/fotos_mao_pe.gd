## Closes da mão direita (com arma) e dos pés, de 4 lados, num quadro do clipe (para conferir pegada e botas).
## godot --path . --rendering-driver opengl3 --resolution 1600x800 res://tests/fotos_mao_pe.tscn -- <pasta> <m|f> <clipe> <tempo> [armadura] [arma]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.42, 0.45, 0.5)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.75)
	env.environment = e
	add_child(env)
	var l := DirectionalLight3D.new()
	add_child(l)
	l.rotation_degrees = Vector3(-35, 25, 0)
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta := a[0] if a.size() > 0 else "user://"
	var sexo := a[1] if a.size() > 1 else "m"
	var clipe := a[2] if a.size() > 2 else "idle"
	var tempo := float(a[3]) if a.size() > 3 else 0.0
	var armadura := a[4] if a.size() > 4 else ""
	var arma := a[5] if a.size() > 5 else ""
	var alvo := OS.get_environment("ALVO") if OS.get_environment("ALVO") != "" else "RightHand"
	var vp := get_viewport()
	var largura := 4
	var tam := Vector2i(int(vp.get_visible_rect().size.x) / largura, int(vp.get_visible_rect().size.y))
	var img := Image.create(tam.x * largura, tam.y, false, Image.FORMAT_RGBA8)
	var giros := [0.0, 90.0, 180.0, 270.0]
	var p := Node3D.new()
	add_child(p)
	var m := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": "", "cor": "castanho", "pele": "pele2"}), 1.85)
	if armadura != "":
		Equipamento.armadura(m, armadura)
	if arma != "":
		Equipamento.arma(Equipamento.punho(m), arma)
	var ap: AnimationPlayer = m.get_node("Anim")
	if OS.get_environment("CORPO") != "":
		# CORPO=1: corpo por código do jogo (parado, como no jogo); GOLPE=<segundos>: pega o golpe nesse ponto
		var c = load("res://scripts/corpo.gd").montar(m, p, Equipamento.punho(m))
		c.set_arma(arma if arma != "" else "maos")
		if ap.has_animation("idle"):
			ap.play("idle")
		await get_tree().create_timer(1.0).timeout
		if OS.get_environment("GOLPE") != "":
			c.golpear()
			await get_tree().create_timer(float(OS.get_environment("GOLPE"))).timeout
		Engine.time_scale = 0.0
		ap.pause()
	elif clipe == "descanso":
		ap.stop()
		for sk in m.find_children("*", "Skeleton3D", true, false):
			(sk as Skeleton3D).reset_bone_poses()
	else:
		ap.play(clipe)
		ap.seek(tempo, true)
		ap.pause()
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(OS.get_environment("ZOOM")) if OS.get_environment("ZOOM") != "" else 0.6
	for i in giros.size():
		p.rotation.y = deg_to_rad(giros[i])
		await get_tree().process_frame
		await get_tree().process_frame
		var ossos := alvo.split(",") if alvo != "punho" else PackedStringArray(["RightHand"])
		var c := Vector3.ZERO
		for o in ossos:
			c += (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_" + o))).origin
		c /= ossos.size()
		if alvo == "punho":
			c = Equipamento.punho(m).global_position
		cam.rotation = Vector3(-0.15, 0, 0)
		cam.position = c + cam.global_transform.basis.z * 5.0
		await RenderingServer.frame_post_draw
		var shot := vp.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		var x0 := (shot.get_width() - tam.x) / 2
		img.blit_rect(shot, Rect2i(x0, 0, tam.x, tam.y), Vector2i(i * tam.x, 0))
	var nome := "mao_pe_%s_%s_%s_%s_%s%s.png" % [sexo, clipe, alvo.replace(",", "-"), armadura if armadura != "" else "sem", arma if arma != "" else "nada", ("_g" + OS.get_environment("GOLPE")) if OS.get_environment("GOLPE") != "" else ""]
	img.save_png(pasta.path_join(nome))
	print("foto ", nome)
	get_tree().quit()
