## Fotos da variedade nova: Eco-de-Pedra, Vulto, Asa-Fuligem e Chuva de Brasas. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_variedade.tscn -- <pasta de saída>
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
	var td = main.teste_dev
	td.imortal = true
	td.sino_imortal = true
	# 1) Eco-de-Pedra no cânion, arremessando pedregulhos
	td.alvo = 10
	td._ir_para_noite()
	main.hud.show_message("", 0.01)
	await espera(0.5)
	var b = main.colossus
	b.rota = []
	b.aggro_range = 0.0
	b.set_physics_process(false)
	var bp: Vector3 = main.regioes[main.AREAS.size()]["centro"]
	b.global_position = bp + Vector3(0, 0.3, 0)
	b.visual.rotation.y = PI * 0.85
	if is_instance_valid(b.marco):
		b.marco.queue_free()
	# luz de fim de tarde só para a foto (a noite real é escura demais para ver o colosso)
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.12
	main.raio_nevoa = main.NEVOA_INICIO
	main._ajustar_nevoa_visual()
	p.global_position = bp + Vector3(1.0, 1, 6.0)
	p.facing = Vector3(0, 0, -1)
	await espera(5.0)
	b.set_physics_process(true)
	main.impactos.cair(p.global_position + Vector3(-4.5, 0, 2.5), 2.8, 3.0, "pedra", 0.0, 0.0, b)
	main.impactos.cair(p.global_position + Vector3(5.0, 0, 1.5), 2.8, 3.0, "pedra", 0.0, 0.0, b)
	b.pedra_cd = 99.0
	b.eco_cd = 99.0
	await espera(1.6)
	await foto("variedade_1_eco_pedregulhos")
	# 2) Rugido-Eco carregando (anel no chão)
	await espera(2.0)
	b.eco_carga_left = b.ECO_CARGA * 0.9
	await espera(1.2)
	await foto("variedade_2_eco_rugido")
	b.eco_carga_left = 0.0
	# 3) bestiário do Eco-de-Pedra
	main.bestiario.contagem()["eco"] = 2
	main.bestiario.abrir_pagina("eco")
	await espera(0.4)
	await foto("variedade_3_bestiario")
	main.menu.close()
	td._limpar_noite()
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.5
	await espera(3.0)
	# 4) Asa-Fuligem passando por cima da muralha e Vulto atrás do jogador
	p.global_position = Vector3(0, 1, -16)
	p.facing = Vector3(0, 0, 1)
	for i in 4:
		var a = main._make_enemy("asa", Vector3(-4 + 2.5 * i, 2.2, -26 - (i % 2) * 2.0))
		a.max_health = 9999.0
		a.health = 9999.0
	var v = main._make_enemy("vulto", Vector3(3, 0.5, -24))
	v.max_health = 9999.0
	v.health = 9999.0
	await espera(1.1)
	await foto("variedade_4_asas_e_vulto")
	td._limpar_noite()
	# 5) Chuva de Brasas
	main.definir_evento("chuva_brasa")
	main.is_night = true
	main.phase_left = 80.0
	p.global_position = Vector3(4, 1, 30)
	await espera(4.0)
	for i in 6:
		var e = main._make_enemy("enfumado", Vector3(-4 + 2.0 * i, 0.5, 38))
		e.max_health = 9999.0
		e.health = 9999.0
	for k in 3:
		main.impactos.cair(p.global_position + Vector3(randf_range(-9, 9), 0, randf_range(-4, 6)), 3.2, 0.2, "estrela", 0.0, 0.0)
	await espera(0.6)
	for k in 3:
		main.impactos.cair(p.global_position + Vector3(randf_range(-10, 10), 0, randf_range(-6, 8)), 3.2, 2.5, "estrela", 0.0, 0.0)
	await espera(1.4)
	await foto("variedade_5_chuva_de_brasas")
	get_tree().quit()
