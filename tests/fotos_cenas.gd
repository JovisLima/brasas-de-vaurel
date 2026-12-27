## Fotos da história de abertura, da badalada e do final (uma por tomada). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_cenas.tscn -- <pasta de saída> [so=final] [por_tomada=4]
## O final começa com O Silêncio caindo perto do sino, como no fim da temporada.
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var so := ""
var por_tomada := 1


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
	for a in args:
		if a.begins_with("so="):
			so = a.substr(3)
		elif a.begins_with("por_tomada="):
			por_tomada = int(a.substr(11))
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _cena(qual: String) -> void:
	if so != "" and so != qual:
		return
	main.cenas.forcar = true
	if qual == "final":
		# como no fim da temporada: ele cai de noite, perto do sino, e o jogo começa a cena sozinho
		main.is_night = true
		for i in 4:
			main._update_lighting(3.0)
			await espera(0.05)
		main._spawn_boss("silencio", 0)
		var sil = main.colossus
		sil.global_position = Vector3(9.0, main.altura(Vector3(9, 0, 15)) + 0.3, 15.0)
		main._update_camera(5.0)
		await espera(0.6)
		sil.shield = 0
		sil.fase = 3
		sil.take_hit(sil.health + 10.0, null)
	else:
		main.cenas.tocar(qual)
	var cine = main.cenas.cinematica
	if cine.ativo:
		# as pinturas têm fotos próprias (tests/video_cinematica.tscn): aqui só a passagem para a vila
		cine._i = cine.CENAS.size() - 1
		cine._entrar(cine._montar(cine._i))
		cine._t = float(cine.CENAS[cine._i]["dura"]) - 1.5
		while cine.ativo and cine._t < float(cine.CENAS[cine._i]["dura"]) - 0.7:
			await get_tree().process_frame
		await foto("cena_%s_queima" % qual)
		while cine.ativo:
			await get_tree().process_frame
	var n: int = main.cenas._tomadas.size()
	for i in n:
		# uma foto só: o meio da tomada, com a frase já aparecendo
		for k in por_tomada:
			var quando := 0.55 if por_tomada == 1 else (k + 0.5) / por_tomada
			while main.cenas.ativo and main.cenas._i == i and main.cenas._t < float(main.cenas._tomadas[i][4]) * quando:
				await get_tree().process_frame
			if not main.cenas.ativo:
				break
			await foto("cena_%s_%d" % [qual, i + 1] + ("" if por_tomada == 1 else "_%d" % (k + 1)))
		while main.cenas.ativo and main.cenas._i == i:
			await get_tree().process_frame
	main.cenas.pular()


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.preparo = false
	main.phase_left = main.duracao_dia() * 0.9
	for i in 4:
		main._update_lighting(3.0)
		await espera(0.05)
	await _cena("abertura")
	await _cena("badalada")
	main.phase_left = main.duracao_dia() * 0.25
	for i in 4:
		main._update_lighting(3.0)
		await espera(0.05)
	await _cena("final")
	get_tree().quit()
