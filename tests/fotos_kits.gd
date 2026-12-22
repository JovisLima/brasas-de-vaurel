## Fotos das criaturas dos kits no mapa: bandos nos seus biomas e as montarias com o jogador em cima.
## Precisa de tela ou xvfb: godot --path . res://tests/fotos_kits.tscn -- <pasta de saída> [vulcao corcel ...]
extends "res://tests/fotos_inimigos_bioma.gd"


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pedidos: Array = ["lobo_musgo", "vulcao", "ente_gelo", "peixe_homem", "caranguejo", "corcel", "tartaruga", "draco"]
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		pedidos = Array(args.slice(1))
	await _esperar(0.5)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.player.set_physics_process(false)
	var vistos := {}
	for id in main.exploracao.terras:
		for b in main.exploracao.terras[id]["bandos"]:
			if vistos.has(b["tipo"]) or not pedidos.has(b["tipo"]):
				continue
			vistos[b["tipo"]] = true
			await _bando(b)
	for esp in ["corcel", "tartaruga", "draco"]:
		if not pedidos.has(esp):
			continue
		await _montaria(esp)
	print("FOTOS KITS OK")
	get_tree().quit()


func _camera(c: Vector3, alto: float, longe: float) -> void:
	main.camera_foto = true
	main.camera.global_position = c + Vector3(longe * 0.4, alto, longe)
	main.camera.look_at(c + Vector3(0, 1.0, 0))


func _bando(b: Dictionary) -> void:
	_limpar_inimigos()
	var c: Vector3 = b["pos"]
	c.y = main.altura(c)
	main.player.global_position = c + Vector3(0, 0.3, 30)
	for j in int(b["n"]):
		var p := c + Vector3((j - (int(b["n"]) - 1) / 2.0) * 2.6, 0, (j % 2) * 1.2)
		p.y = main.altura(p) + 0.05
		var e = main._make_enemy(String(b["tipo"]), p)
		_parar(e)
		e.global_position = p
		e.visual.rotation.y = PI + 0.5 * (j - 1)
		Modelos.tocar_monstro(e.modelo, "parado")
	_camera(c, 3.4, 7.5)
	await _esperar(1.5)
	await _foto("bando_" + String(b["tipo"]))


func _montaria(esp: String) -> void:
	_limpar_inimigos()
	for x in main.montarias.lista():
		if x.dono == 1:
			main.montarias.soltar(x, false)
	var bicho = main.montarias.lista().filter(func(x): return x.especie == esp)[0]
	bicho.dono = 1
	main.player.global_position = bicho.global_position + Vector3(0.5, 0.1, 0)
	main.montarias.montar(main.player)
	# só com a física ligada o corpo senta na sela
	main.player.set_physics_process(true)
	bicho.visual.rotation.y = PI * 0.75
	main.player.visual.rotation.y = PI * 0.75
	_camera(main.player.global_position, 2.2, 5.0)
	if esp == "corcel":
		# empinando com o cavaleiro em cima: para a animação no alto
		for i in 300:
			await get_tree().process_frame
			if main.player.visual.rotation.x > 0.55:
				break
		bicho.modelo._ap.speed_scale = 0.0
		await _foto("montaria_corcel_empina")
		bicho.modelo._ap.speed_scale = 1.0
	await _esperar(1.5)
	await _foto("montaria_" + esp)
	main.montarias.desmontar(main.player)
	main.player.set_physics_process(false)
