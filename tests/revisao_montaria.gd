## Jogador montado no Brasalisco: parado e correndo, de lado e de frente (quadros para GIF).
## godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/revisao_montaria.tscn -- <pasta>
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://revisao_temporada.json"
	Save.account_path = "user://revisao_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func quadros(nome: String, n: int, cada: int, lado: Vector3) -> void:
	for i in n:
		for j in cada:
			var a: Vector3 = main.player.global_position + Vector3(0, 1.0, 0)
			main.camera.global_position = a + lado
			main.camera.look_at(a)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%02d.png" % [nome, i]))
	print("quadros: ", nome)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	main.hud.visible = false
	main.env.fog_enabled = false
	main.camera_foto = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var t0: Dictionary = main.relevo._trilhas[0]
	var f0: Vector3 = (t0["ate"] - t0["de"])
	f0.y = 0.0
	var p0: Vector3 = f0.normalized() * 125.0
	p0.y = main.altura(p0) + 0.5
	var p = main.player
	p.global_position = p0
	var b = main.montarias.criar("brasalisco", p0 + Vector3(1, 0, 0))
	b.dono = p.peer_id
	await espera(1.5)
	await quadros("sem_montar", 1, 3, Vector3(0, 2.0, 6.0))
	var mi = b.modelo.malha if "malha" in b.modelo else null
	print("BICHO modelo=", b.modelo, " malha=", mi, " mat=", mi.material_override if mi else null)
	if mi and mi.material_override is ShaderMaterial:
		print("BICHO textura=", mi.material_override.get_shader_parameter("textura"), " olhos=", mi.material_override.get_shader_parameter("forca_olhos"))
	print("BICHO filhos=", b.modelo.get_children(), " ", b.visual.get_children())
	if OS.get_environment("DEBUG_BICHO") != "":
		for nome in ["mov", "est", "brilho", "preparo"]:
			print("BICHO ", nome, "=", mi.material_override.get_shader_parameter(nome))
		for nome in ["modo", "forca_olhos", "olhos", "clarear", "pata_y", "casco", "garra_z"]:
			print("BICHO u ", nome, "=", mi.material_override.get_shader_parameter(nome))
		mi.material_override.set_shader_parameter("forca_olhos", 0.0)
		await quadros("sem_emissao", 1, 3, Vector3(0, 2.0, 6.0))
		mi.material_override.set_shader_parameter("forca_olhos", 0.5)
		pass
		mi.material_override.set_shader_parameter("modo", 0)
		await quadros("modo0", 1, 3, Vector3(0, 2.0, 6.0))
		b.visual.visible = false
		await quadros("sem_visual", 1, 3, Vector3(0, 2.0, 6.0))
		b.visual.visible = true
		mi.material_override = null
		await quadros("sem_shader", 1, 3, Vector3(0, 2.0, 6.0))
		get_tree().quit()
		return
	main.montarias.montar(p)
	await espera(1.0)
	var lado := Vector3(-f0.z, 0, f0.x).normalized()
	await quadros("parado", 6, 3, lado * 6.0 + Vector3(0, 1.5, 0))
	Input.action_press("move_right")
	await espera(0.8)
	await quadros("correndo_lado", 16, 1, Vector3(0, 1.8, 6.5))
	Input.action_release("move_right")
	Input.action_press("move_down")
	await espera(0.6)
	await quadros("correndo_frente", 12, 1, Vector3(0, 2.4, 6.5))
	Input.action_release("move_down")
	print("REVISAO OK")
	get_tree().quit()
