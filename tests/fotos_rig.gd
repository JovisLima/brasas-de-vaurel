## Fotos das animações com esqueleto (tools/blender) de qualquer inimigo, colosso ou bicho do Tripo.
## godot --path . res://tests/fotos_rig.tscn -- <pasta de saída> <tipo> [<tipo> ...]
## Para cada tipo: parado, andando (2 quadros), preparo e golpe, dano, as especiais e a morte,
## de frente e de lado, num campo aberto com o jogador imortal.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Combate = preload("res://scripts/combate.gd")
const BossScript = preload("res://scripts/boss.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")

const ESPECIAIS := ["rugido", "arremessar", "badalar", "invocar", "dividir", "apagar", "tecer"]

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


func _criar(kind: String, ofs: Vector3):
	var e
	if kind in BossScript.NAMES:
		e = BossScript.new()
	else:
		e = EnemyScript.new()
	e.main = main
	e.kind = kind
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
	e.set_physics_process(false)
	return e


func _camera(e, giro: float, longe: float, alt: float, mira: float) -> void:
	main.camera_foto = true
	var alvo: Vector3 = e.global_position + Vector3(0, mira, 0)
	var yaw: float = e.visual.rotation.y + giro
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	main.camera.global_position = alvo + frente * longe + Vector3(0, alt, 0)
	main.camera.look_at(alvo)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	var tipos: Array = args.slice(1) if args.size() > 1 else ["carapacu"]
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	var onde := Vector3(-30, 0, -60)
	onde.y = main.altura(onde) + 1.0
	main.player.global_position = onde
	main.player.visible = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()
	await _esperar(5.0)
	for kind in tipos:
		var e = _criar(kind, Vector3(0, 0, -9.0))
		var m = e.modelo
		var alto: float = m.altura if "altura" in m else 2.0
		var longe := maxf(4.0, alto * 2.6)
		var mira := alto * 0.5
		print(kind, " animado: ", m.has_method("animado") and m.animado(), " altura: ", alto)
		Modelos.tocar_monstro(m, "parado")
		await _esperar(0.8)
		_camera(e, 0.6, longe, alto * 0.35, mira)
		await _foto(kind + "_01_parado")
		Modelos.tocar_monstro(m, "andar")
		await _esperar(0.6)
		await _foto(kind + "_02_andar_a")
		_camera(e, PI / 2.0, longe, alto * 0.2, mira)
		await _esperar(0.27)
		await _foto(kind + "_03_andar_lado")
		Modelos.tocar_monstro(m, "parado")
		_camera(e, 0.6, longe, alto * 0.35, mira)
		await _esperar(0.4)
		Modelos.tocar_monstro(m, "atacar")
		await _esperar(m.preparo * 0.8)
		await _foto(kind + "_04_preparo")
		await _esperar(m.preparo * 0.2 + 0.06)
		await _foto(kind + "_05_golpe")
		await _esperar(1.2)
		Modelos.tocar_monstro(m, "dano")
		await _esperar(0.12)
		await _foto(kind + "_06_dano")
		await _esperar(0.8)
		if m.has_method("especial"):
			for esp in ESPECIAIS:
				if m.especial(esp):
					await _esperar(0.5)
					await _foto(kind + "_07_" + esp)
					await _esperar(1.5)
		if m.has_method("morrer") and m.morrer() > 0.0:
			await _esperar(1.0)
			await _foto(kind + "_08_morrendo")
			await _esperar(1.5)
			await _foto(kind + "_09_morto")
		e._remove()
		e.queue_free()
		await _esperar(0.3)
	print("FOTOS RIG OK")
	get_tree().quit()
