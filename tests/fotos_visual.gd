## Fotos do visual do jogo (vila, bosque, luta, pôr do sol, noite) para comparar antes e depois. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_visual.tscn -- <pasta> [antes|depois] -- <pasta de saída>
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



func cam(de: Vector3, olha: Vector3) -> void:
	main.camera.global_position = de
	main.camera.look_at(olha)


func _run() -> void:
	var pre := "antes" if OS.get_cmdline_user_args().has("antes") else "depois"
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.6
	main.camera_foto = true
	# 1. vila de dia, na câmera do jogo
	p.global_position = Vector3(3, 1, 7)
	main.camera_cena = true
	cam(p.global_position + main.CAMERA_OFFSET, p.global_position)
	await espera(1.5)
	await foto("%s_1_vila_dia" % pre)
	# 2. personagem de perto
	main.camera_cena = true
	cam(p.global_position + Vector3(2.2, 2.0, 4.0), p.global_position + Vector3(0, 0.9, 0))
	await espera(0.6)
	await foto("%s_2_personagem" % pre)
	# 3. bosque
	var bosque: Vector3 = main.regioes[0]["centro"]
	p.global_position = bosque + Vector3(0, 1, 6)
	cam(p.global_position + main.CAMERA_OFFSET, p.global_position)
	await espera(1.5)
	await foto("%s_3_bosque" % pre)
	# 4. luta com Enfumados
	for i in 5:
		var e = main._make_enemy(["enfumado", "bruto", "cuspidor", "enfumado", "rastejante"][i], p.global_position + Vector3(-4 + 2.0 * i, 0.5, -4 - (i % 2)))
		e.max_health = 9999.0
		e.health = 9999.0
	p._attack()
	await espera(0.5)
	cam(p.global_position + main.CAMERA_OFFSET * 0.7, p.global_position + Vector3(0, 0, -2))
	await espera(0.4)
	await foto("%s_4_luta" % pre)
	main.teste_dev._limpar_noite()
	# 5. vila no fim da tarde
	main.phase_left = main.duracao_dia() * 0.06
	p.global_position = Vector3(3, 1, 7)
	main.camera_cena = true
	cam(Vector3(18, 14, 26), Vector3(0, 2, 0))
	await espera(1.5)
	await foto("%s_5_fim_da_tarde" % pre)
	# 6. noite com as brasas acesas e torres
	main.try_build("torre", Vector3(-6, 0, 9), Vector3.FORWARD, null, true)
	main.try_build("torre", Vector3(6, 0, 9), Vector3.FORWARD, null, true)
	main.bell.level = 3
	if main.bell.has_method("mostrar_nivel"):
		main.bell.mostrar_nivel()
	main.teste_dev.alvo = 2
	main.teste_dev._ir_para_noite()
	await espera(0.3)
	main.menu.close()
	main.teste_dev._limpar_noite()
	main.hud.visible = false
	main.hud.show_message("", 0.01)
	main.camera_cena = true
	cam(Vector3(10, 11, 20), Vector3(0, 2, 0))
	await espera(2.0)
	await foto("%s_6_noite" % pre)
	get_tree().quit()
