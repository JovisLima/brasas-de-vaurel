## Fotos da revisão do combate. Uso (precisa de tela ou xvfb):
## godot --path . res://tests/fotos_combate.tscn -- <pasta de saída> (vale o último argumento)
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Põe um monstro parado na frente do jogador (sem andar até o golpe).
func _monstro(kind: String, dist: float, lado: float = 0.0):
	var p: Vector3 = main.player.global_position
	var e = main._make_enemy(kind, p + Vector3(lado, 0, -dist))
	e.speed = 0.0
	e.retarget_cd = 999.0
	e.target = main.player
	e.attack_cd = 999.0
	e.max_health = 5000.0
	e.health = 5000.0
	return e


func _limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_guard:
			e._remove()
			e.queue_free()
	await _esperar(0.3)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	# campo aberto ao sul da vila
	var onde := Vector3(0, 0, 100)
	onde.y = main.altura(onde) + 1.0
	main.player.global_position = onde
	main.player.facing = Vector3(0, 0, -1)
	main.player.visual.rotation.y = 0.0
	main.player.weapon_id = "lamina_sino"
	main.player.apply_loadout()
	main.hud.show_message("", 0.01)
	await _esperar(7.0)

	# 1. golpe comum: rastro do golpe e passinho para a frente
	var e = _monstro("enfumado", 1.8)
	await _esperar(0.6)
	main.player._attack(false)
	await _esperar(0.06)
	await _foto("combate_01_rastro_do_golpe")
	await _esperar(0.6)

	# 2. golpe carregado: varre em volta
	_monstro("rastejante", 1.6, 1.4)
	_monstro("rastejante", 1.6, -1.4)
	await _esperar(0.5)
	main.player._attack(true)
	await _esperar(0.07)
	await _foto("combate_02_golpe_carregado")
	await _esperar(0.8)
	await _limpar()

	# 3. bruto preparando o golpe: o corpo esquenta (hora de rolar)
	var b = _monstro("bruto", 2.4)
	await _esperar(0.6)
	b.windup_time = 1.2
	b.windup_left = 99.0
	b._telegraph()
	await _esperar(0.9)
	await _foto("combate_03_bruto_prepara_o_golpe")
	b.windup_left = 0.0
	await _limpar()

	# 4. golpe interrompe o Enfumado que preparava o ataque
	var e2 = _monstro("enfumado", 1.6)
	await _esperar(0.6)
	e2.windup_time = 0.8
	e2.windup_left = 99.0
	e2._telegraph()
	await _esperar(0.4)
	main.player._attack(false)
	await _esperar(0.25)
	await _foto("combate_04_golpe_interrompido")
	await _limpar()

	# 5. o corpo tomba e afunda
	var e3 = _monstro("bruto", 2.0)
	e3.health = 10.0
	await _esperar(0.6)
	e3.take_hit(9999.0, main.player)
	await _esperar(0.3)
	await _foto("combate_05_corpo_tomba")
	await _esperar(1.5)

	# 6. círculo no chão do golpe do colosso
	main._spawn_boss("carapacu")
	var c = main.colossus
	c.global_position = main.player.global_position + Vector3(0, 0, -5.5)
	c.speed = 0.0
	c.rota = []
	c.target = main.player
	c.retarget_cd = 999.0
	c.attack_cd = 999.0
	await _esperar(0.8)
	await _foto("combate_06a_colosso_parado")
	c.windup_left = 99.0
	c._telegraph()
	await _esperar(0.55)
	main.player.global_position += Vector3(0, 0, 1.5)
	await _esperar(0.05)
	await _foto("combate_06_colosso_marca_o_chao")
	c.windup_left = 0.0
	await _esperar(0.8)

	# 7. borda vermelha ao apanhar
	main.teste_dev.imortal = false
	main.player.health = main.player.max_health
	main.player.take_damage(35.0, c)
	await _esperar(0.05)
	await _foto("combate_07_borda_ao_apanhar")
	print("FOTOS COMBATE OK")
	get_tree().quit()
