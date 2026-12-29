## Os primeiros minutos de quem nunca jogou, com fotos: oferta da Pipa, aula dos controles, machado, defesa,
## primeira noite e amanhecer do dia 2. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/primeiros_minutos.tscn -- <pasta de saída>
## Conta nova e própria: não mexe na do jogador.
extends "res://tests/fotos_minimapa.gd"


func preparar_conta() -> void:
	Save.account["tutorial"] = false
	Save.account["guiada_feita"] = false
	Save.account["progresso"] = {}


func _run() -> void:
	preparar_conta()
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(2.5)
	await foto("1_dia_1_hud")
	main._oferecer_tutorial()
	await get_tree().create_timer(0.8, true).timeout
	await foto("2_oferta_da_pipa")
	main.menu.close()
	main.tutorial.comecar()
	await espera(1.5)
	await foto("3_aula_pegar")
	Game.coletar(p, "madeira", 1)
	await espera(0.6)
	await foto("4_aula_golpear")
	main.tutorial.concluir()
	await espera(5.0)
	await foto("5_machado")
	Game.coletar(p, "madeira", 5)
	Game.coletar(p, "pedra", 3)
	p.global_position = main.ivo.global_position + Vector3(2.0, 0.5, 3.5)
	await espera(1.5)
	await foto("6_falar_com_ivo")
	p.equipar("machado_madeira")  # vai para a secundária: a da classe fica na mão
	await espera(1.0)
	Game.coletar(p, "madeira", 20)
	Game.coletar(p, "pedra", 10)
	await espera(6.0)
	var g = get_tree().get_nodes_in_group("portoes")[0]
	p.global_position = g.global_position - g.dir * 6.0 + Vector3(0, 0.5, 0)
	await espera(1.5)
	await foto("7_defesa")
	Save.account["aula_troca"] = false
	main.tutorial._troca_vista = false
	p.equipar("martelo_pedra")
	await espera(1.0)
	await foto("7b_troca_de_arma")
	main.day = 2
	main.is_night = true
	main._start_day()
	await espera(1.0)
	await foto("8_dia_3")
	get_tree().quit()
