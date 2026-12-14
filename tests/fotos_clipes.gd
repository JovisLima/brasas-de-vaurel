## Folha de quadros de uma animação do corpo do jogador (para achar os golpes e conferir as armaduras).
## godot --path . --rendering-driver opengl3 --resolution 1800x500 res://tests/fotos_clipes.tscn -- <pasta> <m|f> <clipe> [quadros] [armadura] [arma]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

var pasta := "user://"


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
	pasta = a[0] if a.size() > 0 else "user://"
	var sexo := a[1] if a.size() > 1 else "m"
	var clipe := a[2] if a.size() > 2 else "Weapon_Combo_1"
	var n := int(a[3]) if a.size() > 3 else 10
	var armadura := a[4] if a.size() > 4 else ""
	var arma := a[5] if a.size() > 5 else ""
	# ARMADURAS=a,b,c: uma armadura por boneco (galeria); CABELO=cabelo_03 (padrão careca)
	var lista := OS.get_environment("ARMADURAS").split(",", false)
	if not lista.is_empty():
		n = lista.size()
	var cabelo := OS.get_environment("CABELO")
	# BARBAS=barba_01,...: uma barba por boneco (galeria, com ROSTO=1 fica só a cabeça)
	var barbas := OS.get_environment("BARBAS").split(",", false)
	if not barbas.is_empty():
		n = barbas.size()
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var largura := 1.6 if OS.get_environment("ROSTO") == "" else 0.62
	var dur := 1.0
	for i in n:
		var p := Node3D.new()
		add_child(p)
		p.position = Vector3(i * largura, 0, 0)
		p.rotation.y = deg_to_rad(float(OS.get_environment("GIRO")) if OS.get_environment("GIRO") != "" else -35.0)
		var m := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": cabelo, "cor": "castanho", "pele": "pele2", "barba": barbas[i] if not barbas.is_empty() else ""}), 1.85)
		if not lista.is_empty():
			Equipamento.armadura(m, lista[i])
		elif armadura != "":
			Equipamento.armadura(m, armadura)
		if arma != "":
			Equipamento.arma(Equipamento.punho(m), arma)
		var ap: AnimationPlayer = m.get_node("Anim")
		if clipe != "descanso" and not ap.has_animation(clipe):
			print("sem clipe ", clipe, " ", ap.get_animation_list())
			get_tree().quit()
			return
		dur = ap.get_animation(clipe).length if clipe != "descanso" else 1.0
		if clipe == "descanso":
			ap.stop()
			for sk in m.find_children("*", "Skeleton3D", true, false):
				(sk as Skeleton3D).reset_bone_poses()
			p.rotation.y = deg_to_rad([150.0, 90.0, -30.0, -90.0][i % 4] if lista.is_empty() else 160.0)
		else:
			ap.play(clipe)
			ap.seek(dur * i / maxf(n - 1, 1), true)
			ap.pause()
		if clipe == "descanso":
			continue
		var lb := Label3D.new()
		lb.text = "%.2f" % (dur * i / maxf(n - 1, 1))
		lb.position = Vector3(0, -0.15, 0)
		lb.pixel_size = 0.004
		p.add_child(lb)
	# 3/4 de frente, um pouco de cima (o personagem olha para -Z)
	cam.size = 2.6
	cam.rotation = Vector3(-0.2, 0, 0)
	var meio := Vector3((n - 1) * largura * 0.5, 0.95, 0)
	cam.size = n * largura * float(get_viewport().get_visible_rect().size.y) / float(get_viewport().get_visible_rect().size.x)
	if OS.get_environment("ROSTO") != "":
		meio.y = 1.68
		cam.rotation = Vector3(-0.05, 0, 0)
	cam.position = meio + cam.global_transform.basis.z * 10.0
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var nome := "clipe_%s_%s%s.png" % [sexo, clipe, ("_" + armadura) if armadura != "" else ("_galeria" if not lista.is_empty() else ("_barbas" if not barbas.is_empty() else ""))]
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome))
	print("foto ", nome)
	get_tree().quit()
