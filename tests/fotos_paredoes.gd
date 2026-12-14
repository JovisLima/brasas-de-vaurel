## Prints dos paredões de pedra nos desníveis (lajes.gd): a beira da chapada da vila e os desníveis
## mais altos do mapa, na câmera do jogo e de perto. Imprime quantas pedras e triângulos há.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_paredoes.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://fotos_paredoes_temporada.json"
	Save.account_path = "user://fotos_paredoes_conta.json"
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


## Põe o jogador ao pé do paredão e a câmera olhando para ele: alta e longe como a do jogo, ou
## baixa e de frente (`perto`).
func ir(ponto: Array, perto: bool) -> void:
	var alto: Vector3 = ponto[0]
	var sobe: Vector3 = ponto[1]
	var pe := _pe(ponto)
	pe.y = main.altura(pe) + 1.0
	main.player.global_position = pe
	main.player.velocity = Vector3.ZERO
	await espera(2.5)
	var alvo := alto.lerp(pe, 0.4)
	alvo.y = lerpf(main.altura(alto), pe.y, 0.5)
	if perto:
		main.camera.global_position = pe - sobe * 9.0 + Vector3(0, 5.0, 0)
	else:
		main.camera.global_position = pe - sobe * 15.0 + Vector3(0, 20.0, 0)
	main.camera.look_at(alvo)
	await espera(0.6)


func _pe(ponto: Array) -> Vector3:
	return (ponto[0] as Vector3) - (ponto[1] as Vector3) * (4.0 + float(ponto[2]) * 0.8)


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
	# sem a neblina da manhã, para ver as pedras (igual no antes e no depois)
	main.env.fog_enabled = false
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	# só paredões em terra firme (o pé acima do mar)
	var pontos: Array = main.paredoes.pontos.filter(func(p): return main.altura(_pe(p)) > main.relevo.MAR_NIVEL + 1.5)
	print("paredões: %d pilhas, %d pedras" % [main.paredoes.pontos.size(), main.paredoes.contagem])
	# 1) a beira da chapada mais perto da vila; 2) os desníveis mais altos, longe uns dos outros
	var escolhidos: Array = []
	var vila: Array = pontos.duplicate()
	vila.sort_custom(func(a, b): return Vector2(a[0].x, a[0].z).length() < Vector2(b[0].x, b[0].z).length())
	for p in vila:
		if float(p[2]) > 2.5 and Vector2(p[0].x, p[0].z).length() > main.PLATEAU_RADIUS:
			escolhidos.append(p)
			break
	var altos: Array = pontos.filter(func(p): return Vector2(p[0].x, p[0].z).length() < main.MAPA_RAIO * 0.7)
	altos.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	for p in altos:
		if escolhidos.size() >= 5:
			break
		var longe := true
		for q in escolhidos:
			if (p[0] as Vector3).distance_to(q[0]) < 90.0:
				longe = false
		if longe:
			escolhidos.append(p)
	var i := 1
	for p in escolhidos:
		print("paredão %d em %s, desnível %.1f m" % [i, p[0], p[2]])
		await ir(p, false)
		await foto("%d_paredao_jogo" % i)
		await ir(p, true)
		await foto("%d_paredao_perto" % i)
		i += 1
	print("triângulos na tela: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
