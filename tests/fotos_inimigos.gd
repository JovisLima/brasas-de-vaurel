## Fotos dos inimigos do Tripo na câmera do jogo (antes/depois da troca de modelos). Uso (precisa de tela ou xvfb):
## godot --path . res://tests/fotos_inimigos.tscn -- <pasta de saída> (vale o último argumento)
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Combate = preload("res://scripts/combate.gd")

const TIPOS := ["rastejante", "vulto", "asa", "bruto", "bruto_elite", "pavio", "guardiao"]

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)  # mesmo mapa nas fotos de antes e de depois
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


## Põe um monstro parado num ponto em volta do jogador, virado para ele.
func _monstro(kind: String, ofs: Vector3, acao: String = "parado"):
	var p: Vector3 = main.player.global_position + ofs
	var e = main._make_enemy(kind, p)
	e.speed = 0.0
	e.retarget_cd = 999.0
	e.target = null
	e.attack_cd = 999.0
	e.max_health = 5000.0
	e.health = 5000.0
	e.acao_left = 999.0
	var para: Vector3 = main.player.global_position - e.global_position
	para.y = 0.0
	e.visual.rotation.y = Util.yaw_for(para.normalized())
	Modelos.tocar_monstro(e.modelo, acao)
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
	if OS.has_environment("LUGARES"):
		for c in [Vector3(0, 0, 60), Vector3(45, 0, 45), Vector3(-50, 0, 30), Vector3(60, 0, -20), Vector3(-30, 0, -60), Vector3(30, 0, 70), Vector3(0, 0, 40), Vector3(40, 0, 0), Vector3(-40, 0, 0)]:
			c.y = main.altura(c) + 1.0
			main.player.global_position = c
			await _esperar(2.0)
			await _foto("lugar_%d_%d" % [int(c.x), int(c.z)])
		get_tree().quit()
		return
	if OS.has_environment("ONDE"):
		var xz := OS.get_environment("ONDE").split(",")
		onde = Vector3(float(xz[0]), 0, float(xz[1]))
	onde.y = main.altura(onde) + 1.0
	main.player.global_position = onde
	main.player.facing = Vector3(0, 0, -1)
	main.player.visual.rotation.y = 0.0
	main.hud.show_message("", 0.01)
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()
	await _esperar(7.0)

	# 1. todos juntos, em fila na frente do jogador
	var i := 0
	for k in TIPOS:
		var x := (i - 3) * 2.3
		_monstro(k, Vector3(x, 0, -4.5 - absf(x) * 0.15), "parado")
		i += 1
	await _esperar(1.2)
	await _foto("00_todos")
	await _limpar()

	# 2. cada um de perto: parado, andando e preparando o golpe
	for k in TIPOS:
		var dist := 3.4 if not k in ["bruto_elite", "guardiao", "bruto"] else 4.6
		var e = _monstro(k, Vector3(0, 0, -dist), "andar")
		await _esperar(0.9)
		await _foto("%s_1_andando" % k)
		await _esperar(0.17)
		await _foto("%s_2_andando" % k)
		e.windup_time = 0.6
		e.windup_left = 99.0
		e._telegraph()
		await _esperar(0.5)
		await _foto("%s_3_preparo" % k)
		await _esperar(0.17)
		await _foto("%s_4_golpe" % k)
		e.windup_left = 0.0
		Combate.apagar_preparo(e.body_mesh)
		if "_golpe" in e.modelo:
			if e.modelo._tw != null:
				e.modelo._tw.kill()
			e.modelo._golpe = 0.0
		e.visual.scale = Vector3.ONE
		# de perto (câmera livre do modo foto), andando
		Modelos.tocar_monstro(e.modelo, "andar")
		await _esperar(0.6)
		main.camera_foto = true
		# mesma distância antes e depois: pela altura do tipo no jogo
		var alt: float = float(e.MODELOS[k][2]) * float(e.KINDS[k]["escala"])
		var alvo: Vector3 = e.global_position + Vector3(0, alt * 0.5, 0)
		var longe: float = maxf(3.2, alt * 2.4)
		main.camera.global_position = alvo + Vector3(longe * 0.45, longe * 0.45, longe * 0.8)
		main.camera.look_at(alvo)
		await _esperar(0.1)
		await _foto("%s_5_perto" % k)
		await _esperar(0.15)
		await _foto("%s_6_perto" % k)
		# de perto, golpeando
		e._telegraph()
		await _esperar(0.45)
		await _foto("%s_7_perto_preparo" % k)
		await _esperar(0.17)
		await _foto("%s_8_perto_golpe" % k)
		e.windup_left = 0.0
		Combate.apagar_preparo(e.body_mesh)
		main.camera_foto = false
		await _limpar()
	print("FOTOS INIMIGOS OK")
	get_tree().quit()
