## Fotos do HUD: de dia, de noite e com o colosso a caminho (para comparar antes e depois).
## Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_hud.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	var P = load("res://scripts/progressao.gd")
	Save.account["classes"] = ["fundidor"]
	Save.account["oficio"] = "fundidor"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	P.definir("fundidor", P.xp_total(6) + 120, ["c1", "o1", "o2", "o3"])
	main.progressao.carregar(main.player)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func ir(pos: Vector3, s: float = 1.2) -> void:
	var y: float = main.altura(pos) if main.has_method("altura") else 0.0
	main.player.global_position = Vector3(pos.x, y + 1.0, pos.z)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _run() -> void:
	var p = main.player
	await espera(1.0)
	main.hud.visible = true
	main._new_season()
	main.menu.close()
	await espera(0.5)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(5.0)
	main.hud.show_message("", 0.01)
	main.phase_left = 150.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 35)
	Game.add("escama", 2)
	# de dia, na vila, com o Q recarregando e o frasco gasto
	await ir(Vector3(4, 0, 14), 1.0)
	p.health = p.max_health * 0.7
	p.frasco = 2
	p.skill_cd = 6.0
	main.phase_left = 150.0
	await espera(0.4)
	main.hud.show_message("", 0.01)
	await foto("1_dia")
	# de noite, com Enfumados chegando
	main.day = 2
	main._start_night()
	await espera(0.3)
	main.hud.show_message("", 0.01)
	main.phase_left = 55.0
	await ir(Vector3(0, 0, 24), 2.5)
	main.hud.show_message("", 0.01)
	await espera(0.2)
	await foto("2_noite")
	# colosso a caminho (longe: só a direção)
	for e in main.get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await espera(0.2)
	main._spawn_boss("carapacu", 0)
	await espera(1.0)
	main.hud.show_message("", 0.01)
	if is_instance_valid(main.colossus):
		main.colossus.health = main.colossus.max_health * 0.62
	await ir(Vector3(0, 0, 14), 1.0)
	main.hud.show_message("", 0.01)
	await espera(0.2)
	await foto("3_colosso_a_caminho")
	# perto do colosso, lutando
	if is_instance_valid(main.colossus):
		var c: Vector3 = main.colossus.global_position
		var dir := (Vector3.ZERO - c)
		dir.y = 0.0
		await ir(c + dir.normalized() * 9.0, 0.6)
		main.hud.show_message("", 0.01)
		await espera(0.2)
		await foto("4_colosso_perto")
	get_tree().quit()
