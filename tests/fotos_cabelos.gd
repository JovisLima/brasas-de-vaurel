## Calibração dos cabelos: os 12 no corpo masculino e no feminino, de frente, meio de lado, de lado e de costas
## (uma foto por cabelo; CABELOS=cabelo_07,cabelo_08 fotografa só esses).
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
	cab.erase("")
	var so := OS.get_environment("CABELOS").split(",", false)
	if not so.is_empty():
		cab = cab.filter(func(c): return c in so)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.62
	cam.position = Vector3(-0.72, 1.66, -8)
	cam.rotation = Vector3(0, PI, 0)
	for sexo in ["m", "f"]:
		for c in cab:
			# uma faixa por cabelo: frente, meio de lado, lado, costas
			var raiz := Node3D.new()
			add_child(raiz)
			for a in 4:
				var p := Node3D.new()
				raiz.add_child(p)
				var n := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": c, "cor": "castanho", "pele": "pele2"}), 1.85)
				var ap = n.get_node_or_null("Anim")
				if ap != null:
					ap.play("idle")
				p.position = Vector3(-a * 0.48, 0.0 if sexo == "m" else 0.04, 0)
				p.rotation.y = [0.0, 0.7, PI * 0.5, PI][a]
			for q in 12:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%s.png" % [sexo, c]))
			raiz.queue_free()
			await get_tree().process_frame
		print("foto ", sexo)
	get_tree().quit()
