## Calibração dos cabelos: os 13 (careca + 12) no corpo masculino e no feminino, de frente e de lado.
## godot --path . --rendering-driver opengl3 --resolution 1800x900 res://tests/fotos_cabelos.tscn -- <pasta>
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")

var pasta := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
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
	var cab: Array = VJ.CABELOS.keys()
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	for sexo in ["m", "f"]:
		var raiz := Node3D.new()
		add_child(raiz)
		for i in cab.size():
			var p := Node3D.new()
			raiz.add_child(p)
			p.position = Vector3((i % 7) * 0.38, -(i / 7) * 0.55, -(i / 7) * 0.6)
			var d := VJ.normalizar({"sexo": sexo, "cabelo": cab[i], "cor": ["castanho", "loiro", "preto", "ruivo"][i % 4], "pele": "pele%d" % (1 + i % 5)})
			var n := VJ.montar(p, d, 1.85)
			var ap = n.get_node_or_null("Anim")
			if ap != null:
				ap.stop()
		for lado in ["frente", "lado"]:
			for i in raiz.get_child_count():
				var p: Node3D = raiz.get_child(i)
				p.rotation.y = 0.0 if lado == "frente" else -PI * 0.5
			cam.size = 1.35
			cam.position = Vector3(1.14, 1.42, -6)
			cam.rotation = Vector3(0, PI, 0)
			# só as cabeças: duas filas de 7
			await get_tree().process_frame
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(pasta.path_join("cabelos_%s_%s.png" % [sexo, lado]))
			print("foto ", sexo, " ", lado)
		raiz.queue_free()
		await get_tree().process_frame
	get_tree().quit()
