## Fotos da interface (para comparar antes e depois). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_interface.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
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
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	await foto("ui_01_menu_oficio")
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(6.5)
	main.phase_left = 120.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 25)
	Game.add("peixe", 3)
	Game.add("escama", 2)
	await ir(Vector3(4, 0, 9), 1.0)
	await foto("ui_02_hud")
	await ir(main.forge.global_position + Vector3(0, 0, 2.0), 0.6)
	main._talk(main.ivo)
	await espera(0.4)
	await foto("ui_03_conversa_ivo")
	main.menu.close()
	await ir(main.nena.global_position + Vector3(0, 0, 2.0), 0.6)
	main._talk(main.nena)
	await espera(0.4)
	await foto("ui_04_conversa_nena")
	main.menu.close()
	main._open_altar(p)
	await espera(0.4)
	await foto("ui_05_altar")
	main.menu.close()
	main._open_pause()
	await espera(0.4)
	await foto("ui_06_pausa")
	main.menu.close()
	main.bestiario.abrir()
	await espera(0.4)
	await foto("ui_07_bestiario")
	main.menu.close()
	main.phase_left = 0.01
	await espera(2.5)
	await foto("ui_08_hud_noite")
	get_tree().quit()
