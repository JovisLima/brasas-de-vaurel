## Prints dos desfiladeiros (penhascos modulares em lajes.gd), das pontes dos portões (muros, arco e
## colunas em ruína, vila_arte.gd) e do calçamento (shaders/cobble_paving_painterly.gdshader).
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_desfiladeiro.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://fotos_desfiladeiro_temporada.json"
	Save.account_path = "user://fotos_desfiladeiro_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func foto(nome: String) -> void:
	main.hud.show_message("", 0.01)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func olhar(jogador: Vector3, cam: Vector3, alvo: Vector3) -> void:
	jogador.y = main.altura(jogador) + 0.2
	main.player.global_position = jogador
	main.player.velocity = Vector3.ZERO
	await espera(2.0)
	main.camera.global_position = cam
	main.camera.look_at(alvo)
	await espera(0.8)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(3.0)
	main.menu.close()
	if main.tela_principal:
		main.tela_principal.esconder()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 9999.0
	main.player.set_physics_process(false)
	main.camera_foto = true
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var dir: Vector3 = main.vila_arte.dir_principal()
	var lado := Vector3(-dir.z, 0, dir.x)
	# 1) ponte principal na câmera do jogo; 2) de cima, mais perto; 3) o paredão debaixo dela, de lado
	var p: Vector3 = dir * 47.0
	await olhar(p, p - dir * 9.0 + lado * 7.0 + Vector3(0, 15.0, 0), p + dir * 3.0)
	await foto("1_ponte_jogo")
	await olhar(p, p - dir * 5.0 - lado * 5.0 + Vector3(0, 7.5, 0), p + dir * 6.0)
	await foto("2_ponte_perto")
	await olhar(p, p + lado * 26.0 + dir * 4.0 + Vector3(0, 2.0, 0), dir * 46.0 + Vector3(0, -7.0, 0))
	await foto("3_ponte_desfiladeiro")
	# 4) outra ponte, de cima
	var a := deg_to_rad(float(main.AREAS[2]["angulo"]))
	var d2 := Vector3(cos(a), 0, sin(a))
	var l2 := Vector3(-d2.z, 0, d2.x)
	var p2: Vector3 = d2 * 46.0
	await olhar(p2, p2 - d2 * 10.0 + l2 * 8.0 + Vector3(0, 16.0, 0), p2 + d2 * 2.0)
	await foto("4_ponte_outra")
	# 5) chão da vila: praça e rua
	await olhar(Vector3(4, 0, 4), Vector3(13, 11, 13), Vector3(2, 0, 2))
	await foto("5_vila_chao")
	await olhar(dir * 15.0, dir * 15.0 + lado * 5.0 + Vector3(0, 6.0, 0) - dir * 4.0, dir * 20.0)
	await foto("6_vila_rua")
	# 7) beira da chapada da vila e 8–9) os desníveis mais altos do mapa
	var pontos: Array = main.paredoes.pontos.filter(func(q): return main.altura(q[0] - q[1] * (4.0 + float(q[2]) * 0.8)) > main.relevo.MAR_NIVEL + 1.5)
	print("paredões: %d pilhas, %d peças" % [main.paredoes.pontos.size(), main.paredoes.contagem])
	var escolhidos: Array = []
	var vila: Array = pontos.filter(func(q): return Vector2(q[0].x, q[0].z).length() > main.PLATEAU_RADIUS and float(q[2]) > 2.5)
	vila.sort_custom(func(x, y): return Vector2(x[0].x, x[0].z).length() < Vector2(y[0].x, y[0].z).length())
	if not vila.is_empty():
		escolhidos.append(vila[0])
	var altos: Array = pontos.filter(func(q): return Vector2(q[0].x, q[0].z).length() < main.MAPA_RAIO * 0.7)
	altos.sort_custom(func(x, y): return float(x[2]) > float(y[2]))
	for q in altos:
		if escolhidos.size() >= 3:
			break
		var longe := true
		for e in escolhidos:
			if (q[0] as Vector3).distance_to(e[0]) < 90.0:
				longe = false
		if longe:
			escolhidos.append(q)
	var i := 7
	for q in escolhidos:
		var alto: Vector3 = q[0]
		var sobe: Vector3 = q[1]
		var pe := alto - sobe * (4.0 + float(q[2]) * 0.8)
		pe.y = main.altura(pe)
		var alvo := alto.lerp(pe, 0.4)
		alvo.y = lerpf(main.altura(alto), pe.y, 0.5)
		print("paredão %d em %s, desnível %.1f m" % [i, alto, q[2]])
		await olhar(pe, pe - sobe * 15.0 + Vector3(0, 18.0, 0), alvo)
		await foto("%d_paredao_jogo" % i)
		await olhar(pe, pe - sobe * 9.0 + Vector3(0, 4.0, 0), alvo)
		await foto("%d_paredao_perto" % i)
		i += 1
	print("triângulos na tela: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
