extends Node
var main
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()
func _run() -> void:
	await get_tree().create_timer(0.4).timeout
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await get_tree().create_timer(1.0).timeout
	main.hud.visible = false
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.4
	main.camera_foto = true
	main.camera_cena = true
	main.env.fog_enabled = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	var c: Camera3D = main.camera
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 780.0
	c.far = 3000.0
	c.global_position = Vector3(0, 800, 0.01)
	c.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	await get_tree().create_timer(2.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/topo.png")
	for r in main.regioes:
		var q: Vector2 = c.unproject_position(r["centro"] + Vector3(0, main.altura(r["centro"]), 0))
		print("LBL|%s|%d|%d" % [r["nome"], int(q.x), int(q.y)])
	var v: Vector2 = c.unproject_position(Vector3.ZERO)
	print("LBL|Vila do Sino-Brasa|%d|%d" % [int(v.x), int(v.y)])
	for id in main.exploracao.terras:
		var d: Dictionary = main.exploracao.terras[id]
		print("EXP|%s|pilares %d|pecas %d|portal %s|acamp %d" % [id, d["pilares"].size(), d["pecas"].size(), d.has("portal"), d["acampamentos"].size()])
		for n in d["pilares"] + d["pecas"]:
			var q: Vector2 = c.unproject_position(n.global_position)
			print("PT|%s|%d|%d" % [n.get_meta("explora"), int(q.x), int(q.y)])
		if d.has("portal"):
			var q2: Vector2 = c.unproject_position(d["portal"].global_position)
			print("PT|portal|%d|%d" % [int(q2.x), int(q2.y)])
		for cp in d["acampamentos"]:
			var q3: Vector2 = c.unproject_position(cp["pos"])
			print("PT|acamp_%s|%d|%d" % [cp["tamanho"], int(q3.x), int(q3.y)])
	get_tree().quit()
