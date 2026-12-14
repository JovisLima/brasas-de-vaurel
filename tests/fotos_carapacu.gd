## Fotos do Carapaçu (colosso) antes/depois do modelo do Tripo. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_carapacu.tscn -- <pasta de saída>
## Tira: na câmera do jogo, andando, preparo/golpe, de perto, de costas (brasa), concha rachada e fase 2.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Combate = preload("res://scripts/combate.gd")
const BossScript = preload("res://scripts/boss.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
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


func _colosso(ofs: Vector3):
	var e = BossScript.new()
	e.main = main
	e.kind = "carapacu"
	main.add_child(e)
	var p: Vector3 = main.player.global_position + ofs
	p.y = main.altura(p) + 0.3
	e.global_position = p
	e.speed = 0.0
	e.retarget_cd = 999.0
	e.target = null
	e.attack_cd = 999.0
	e.acao_left = 999.0
	var para: Vector3 = main.player.global_position - e.global_position
	para.y = 0.0
	e.visual.rotation.y = Util.yaw_for(para.normalized())
	return e


func _camera(e, giro: float, longe: float, alt: float) -> void:
	main.camera_foto = true
	var alvo: Vector3 = e.global_position + Vector3(0, 2.6, 0)
	var yaw: float = e.visual.rotation.y + giro
	# o modelo olha para -Z do visual
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	main.camera.global_position = alvo + frente * longe + Vector3(0, alt, 0)
	main.camera.look_at(alvo)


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
	var onde := Vector3(-30, 0, -60)  # campina aberta, sem árvore na frente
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

	var e = _colosso(Vector3(0, 0, -9.0))
	Modelos.tocar_monstro(e.modelo, "parado")
	await _esperar(1.0)
	await _foto("01_jogo_parado")
	Modelos.tocar_monstro(e.modelo, "andar")
	await _esperar(0.8)
	await _foto("02_jogo_andando")
	# de perto: frente, lado e costas (ponto fraco)
	Modelos.tocar_monstro(e.modelo, "andar")
	_camera(e, 0.5, 15.0, 3.5)
	await _esperar(0.3)
	await _foto("03_perto_frente")
	await _esperar(0.2)
	await _foto("04_perto_frente_passo")
	_camera(e, PI / 2.0, 15.0, 3.0)
	await _esperar(0.2)
	await _foto("05_perto_lado")
	_camera(e, PI + 0.4, 15.0, 3.5)
	await _esperar(0.2)
	await _foto("06_perto_costas")
	main.camera_foto = false
	Modelos.tocar_monstro(e.modelo, "parado")
	await _esperar(0.5)
	# golpe de verdade: prepara, crava (o jogador está imortal) e volta
	e._telegraph()
	e.windup_left = e.windup_time
	await _esperar(e.windup_time * 0.8)
	await _foto("07_jogo_preparo")
	await _esperar(e.windup_time * 0.2 + 0.08)
	await _foto("08_jogo_golpe")
	await _esperar(1.5)
	# concha rachada
	e.shell_hp = 0.0
	e._crack_shell()
	_camera(e, 0.6, 15.0, 4.0)
	await _esperar(0.5)
	await _foto("09_concha_rachada")
	# fase 2 (enfurecido): nova concha e mais brilho
	e.health = e.max_health * 0.45
	e._enfurecer()
	await _esperar(0.6)
	await _foto("10_fase2_frente")
	_camera(e, PI + 0.4, 15.0, 3.5)
	await _esperar(0.2)
	await _foto("11_fase2_costas")
	print("FOTOS CARAPACU OK")
	get_tree().quit()
