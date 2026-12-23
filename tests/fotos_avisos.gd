## Fotos do minimapa com ícones e dos avisos nas construções (seta de melhoria, martelo de conserto). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_avisos.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends "res://tests/fotos_minimapa.gd"


func encher(n: int) -> void:
	for k in Game.stock:
		Game.stock[k] = n


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.begin_season()
	if main.cenas != null and main.cenas.ativo:
		main.cenas.pular()
	main.menu.close()
	main.hud.show_message("", 0.01)
	var mm = main.hud.minimapa
	encher(0)
	var g = get_tree().get_nodes_in_group("portoes")[0]
	var base = null
	for b in get_tree().get_nodes_in_group("bases_torre"):
		if base == null or b.global_position.distance_to(g.global_position) < base.global_position.distance_to(g.global_position):
			base = b
	encher(60)
	main._build_on_base(p, base)
	encher(0)
	p.global_position = g.global_position - g.dir * 7.0 + Vector3(0, 0.4, 0)
	await espera(3.0)
	await foto("1_sem_material")
	encher(60)
	await espera(1.5)
	await foto("2_melhoria")
	g.health = g.max_health * 0.4
	await espera(1.0)
	await foto("3_melhoria_e_conserto")
	encher(0)
	await espera(1.0)
	await foto("4_conserto_sem_material")
	await recorte("5_minimapa_vila")
	encher(60)
	p.global_position = Vector3(2, 1, 8)
	await espera(1.5)
	await foto("6_centro_da_vila")
	# explora em volta para o mapa ter o que mostrar
	for ang in 24:
		for r in [70.0, 130.0, 190.0, 250.0, 310.0, 370.0, 430.0, 490.0]:
			if ang < 15:
				mm.revelar(Vector3(cos(TAU * ang / 24.0), 0, sin(TAU * ang / 24.0)) * r, 60.0)
	mm._revelar_grupo()
	var c0: Vector3 = Vector3(60, 0, 40)
	for id in main.exploracao.terras:
		for c in main.exploracao.terras[id]["acampamentos"]:
			if mm.visto(c["pos"]) and c["pos"].length() < 260.0:
				c0 = c["pos"]
	p.global_position = c0 + Vector3(25, 0, 0)
	p.global_position.y = main.altura(p.global_position) + 1.0
	await espera(1.5)
	await recorte("7_minimapa_mundo")
	mm.mudar_vista(1)
	await espera(1.0)
	await foto("8_mapa_inteiro")
	get_tree().quit()
