## Prints dos paredões de rocha (lajes.gd) e das estradas e trilhas (relevo.gd, estrada.gd), sempre nos
## mesmos lugares (escolhidos só pelo relevo, não pelas peças), para comparar antes e depois.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_rochas.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://fotos_rochas_temporada.json"
	Save.account_path = "user://fotos_rochas_conta.json"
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


func _grad(p: Vector3) -> Vector2:
	var hx: float = main.altura(p + Vector3(1.2, 0, 0)) - main.altura(p - Vector3(1.2, 0, 0))
	var hz: float = main.altura(p + Vector3(0, 0, 1.2)) - main.altura(p - Vector3(0, 0, 1.2))
	return Vector2(hx, hz) / 2.4


## Paredões: os desníveis mais altos do mapa, longe uns dos outros, e um na beira da vila.
func _paredoes() -> Array:
	var lista: Array = []
	var lim: float = main.MAPA_RAIO * 0.8
	var x := -lim
	while x <= lim:
		var z := -lim
		while z <= lim:
			var p := Vector3(x, 0, z)
			z += 5.0
			var r := Vector2(p.x, p.z).length()
			if r > lim or r < main.PLATEAU_RADIUS + 4.0:
				continue
			var g := _grad(p)
			if g.length() < 0.8:
				continue
			var sobe := Vector3(g.x, 0, g.y).normalized()
			var alto := p
			var baixo := p
			for k in 20:
				if _grad(alto + sobe * 0.8).length() < 0.4:
					break
				alto += sobe * 0.8
			for k in 20:
				if _grad(baixo - sobe * 0.8).length() < 0.4:
					break
				baixo -= sobe * 0.8
			var des: float = main.altura(alto) - main.altura(baixo)
			if des > 3.0 and main.altura(baixo) > main.relevo.MAR_NIVEL + 1.5:
				lista.append([alto, sobe, des, r])
		x += 5.0
	var escolhidos: Array = []
	var vila: Array = lista.filter(func(q): return float(q[3]) < 75.0)
	vila.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	if not vila.is_empty():
		escolhidos.append(vila[0])
	lista.sort_custom(func(a, b): return float(a[2]) > float(b[2]))
	for q in lista:
		if escolhidos.size() >= 4:
			break
		var longe := true
		for e in escolhidos:
			if (q[0] as Vector3).distance_to(e[0]) < 120.0:
				longe = false
		if longe:
			escolhidos.append(q)
	return escolhidos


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
	if main.paredoes:
		print("paredões: %d peças" % main.paredoes.contagem)
	var i := 1
	for q in _paredoes():
		var alto: Vector3 = q[0]
		var sobe: Vector3 = q[1]
		var pe := alto - sobe * (4.0 + float(q[2]) * 0.8)
		pe.y = main.altura(pe)
		var alvo := alto.lerp(pe, 0.4)
		alvo.y = lerpf(main.altura(alto), pe.y, 0.5)
		print("paredão %d em %s, desnível %.1f m" % [i, alto, q[2]])
		await olhar(pe, pe - sobe * 15.0 + Vector3(0, 18.0, 0), alvo)
		await foto("paredao_%d_jogo" % i)
		var lado := Vector3(-sobe.z, 0, sobe.x)
		await olhar(pe, pe - sobe * 10.0 + lado * 6.0 + Vector3(0, 3.5, 0), alvo)
		await foto("paredao_%d_perto" % i)
		i += 1
	# estradas: as quatro da vila (depois das pontes) e uma dos ninhos, na câmera do jogo e de cima
	var trilhas: Array = main.relevo._trilhas
	var quais := [0, 1, 2, 3, 4]
	for k in quais:
		if k >= trilhas.size():
			continue
		var t: Dictionary = trilhas[k]
		var d: float = float(t["comp"]) * (0.62 if t["vila"] else 0.45)
		var em: Array = main.relevo.ponto_trilha(t, d)
		var p: Vector3 = em[0]
		var f: Vector3 = em[1]
		var lado := Vector3(-f.z, 0, f.x)
		await olhar(p, p - f * 13.0 + lado * 4.0 + Vector3(0, 11.0, 0), p + f * 8.0)
		await foto("estrada_%d_jogo" % k)
		await olhar(p, p + Vector3(0, 70.0, 0) - f * 30.0, p + f * 10.0)
		await foto("estrada_%d_alto" % k)
	# vista de cima de cada terra de fora (o traçado das trilhas e dos atalhos)
	for r in [0, 1, 2]:
		var c: Vector3 = main.regioes[r]["centro"]
		var dir: Vector3 = main.regioes[r]["dir"]
		await olhar(c, c + Vector3(0, 120.0, 0) - dir * 60.0, c + dir * 40.0)
		await foto("mapa_%d" % r)
	get_tree().quit()
