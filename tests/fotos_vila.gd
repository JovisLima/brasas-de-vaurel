## Fotos da vila no ângulo da arte conceitual (conceito_vila.png), para comparar antes e depois.
## Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 --resolution 1920x1080 res://tests/fotos_vila.tscn -- <pasta> [antes|depois]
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


func cam(de: Vector3, olha: Vector3, fov := 50.0) -> void:
	main.camera.fov = fov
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
	main.camera_foto = true
	main.camera_cena = true
	p.global_position = Vector3(0, 1, 6)
	# portão principal: o do Bosque Alto (45°), virado para a câmera do jogo
	var a := deg_to_rad(45.0)
	var dir := Vector3(cos(a), 0, sin(a))
	var lado := Vector3(-dir.z, 0, dir.x)
	# 1. ângulo da arte, fim de tarde, vila no começo (nível 1)
	main.phase_left = main.duracao_dia() * 0.07
	cam(dir * 50.0 + lado * 8.0 + Vector3(0, 29, 0), dir * 1.0 + Vector3(0, 1.5, 0), 50.0)
	await espera(2.0)
	await foto("%s_1_angulo_da_arte_nivel1" % pre)
	# 2. mesmo ângulo com tudo no máximo (muralha, sino e torres nível 3)
	main._set_muralha(3)
	for b in get_tree().get_nodes_in_group("bases_torre"):
		main.try_build("torre", b.global_position, -b.global_position.normalized(), null, true)
	main.set_torres(3)
	main.bell.level = 3
	main.bell.mostrar_nivel()
	await espera(1.5)
	await foto("%s_2_angulo_da_arte_nivel3" % pre)
	# 3. câmera do jogo, na praça
	cam(p.global_position + main.CAMERA_OFFSET, p.global_position)
	await espera(1.0)
	await foto("%s_3_camera_do_jogo" % pre)
	# 4. o sino de perto
	cam(Vector3(7, 7, 14), Vector3(0, 3, 0))
	await espera(1.0)
	await foto("%s_4_sino" % pre)
	# 5. saída do portão principal
	cam(dir * 44.0 - lado * 6.0 + Vector3(0, 9, 0), dir * 20.0 + Vector3(0, 2, 0))
	await espera(1.0)
	await foto("%s_5_saida_do_portao" % pre)
	# 6. de noite, no ângulo da arte: braseiros e janelas acesos
	main.teste_dev.alvo = 2
	main.teste_dev._ir_para_noite()
	await espera(0.3)
	main.menu.close()
	main.teste_dev._limpar_noite()
	main.hud.visible = false
	main.hud.show_message("", 0.01)
	main.camera_cena = true
	cam(dir * 50.0 + lado * 8.0 + Vector3(0, 29, 0), dir * 1.0 + Vector3(0, 1.5, 0), 50.0)
	await espera(3.0)
	await foto("%s_6_noite" % pre)
	get_tree().quit()
