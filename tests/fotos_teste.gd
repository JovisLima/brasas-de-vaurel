## Fotos do menu de teste (F1): o menu e o colosso chamado por ele. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_teste.tscn -- <pasta de saída>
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


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	p.global_position = Vector3(2.5, 1, 5.5)
	await espera(1.5)
	var td = main.teste_dev
	td.abrir()
	await espera(0.4)
	await foto("teste_1_menu")
	main.menu.close()
	td._menu_colossos()
	await espera(0.3)
	await foto("teste_2_colossos")
	main.menu.close()
	td.alvo = 4
	td._ir_para_noite()
	main.hud.show_message("", 0.01)
	td.imortal = true
	await espera(1.0)
	var c: Vector3 = main.colossus.global_position
	td._ir(c + (Vector3.ZERO - c).normalized() * 12.0)
	await espera(2.0)
	await foto("teste_3_noite4_carapacu")
	get_tree().quit()
