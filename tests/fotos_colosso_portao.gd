## Fotos no mapa, na câmera do jogo: jogador ao lado de cada colosso (tamanho), o colosso no portão, a portaria
## desabando, ele passando pelo vão e a ruína de dia. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-method gl_compatibility --resolution 960x540 res://tests/fotos_colosso_portao.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


func _ligar(sim: bool) -> void:
	get_viewport().disable_3d = not sim  # sem desenhar entre as fotos: muito mais rápido


func _clique(nome: String) -> void:
	_ligar(true)
	for i in 3:
		await get_tree().process_frame
	await foto(nome)
	_ligar(false)


func _run() -> void:
	_ligar(false)
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(1.0)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.45
	main.set_process(true)
	var g = get_tree().get_nodes_in_group("portoes")[0]
	var d: Vector3 = g.dir
	var lado := d.cross(Vector3.UP).normalized()
	for tipo in ["eco", "silencio"]:
		main._spawn_boss(tipo, 0)
		var c = main.colossus
		c.rota = [d * (main.MURO_RAIO - 4.0)]
		var onde: Vector3 = d * (main.MURO_RAIO + 11.0)
		c.global_position = Vector3(onde.x, main.altura(onde) + 0.2, onde.z)
		c.visual.rotation.y = Util.yaw_for(-d)
		var pj: Vector3 = d * (main.MURO_RAIO + 7.0) + lado * 6.0
		p.global_position = Vector3(pj.x, main.altura(pj) + 0.3, pj.z)
		main.phase_left = main.duracao_dia() * 0.45
		await espera(2.5)
		main.hud.show_message("", 0.01)
		await _clique("%s_1_ao_lado" % tipo)
		pj = d * (main.MURO_RAIO - 7.0) + lado * 5.0
		p.global_position = Vector3(pj.x, main.altura(pj) + 0.3, pj.z)
		var t := 0.0
		while not g.desabado and t < 60.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		print("%s derrubou em %.0f s" % [tipo, t])
		await espera(0.5)
		await _clique("%s_2_desabando" % tipo)
		await espera(1.2)
		await _clique("%s_3_caiu" % tipo)
		t = 0.0
		while Vector2(c.global_position.x, c.global_position.z).length() > main.MURO_RAIO and t < 30.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		await _clique("%s_4_passando" % tipo)
		c.queue_free()
		main.colossus = null
		await espera(1.5)
		await _clique("%s_5_ruina" % tipo)
		g.reerguer()
	get_tree().quit()
