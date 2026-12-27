## Fotos da história de abertura, da badalada e do final (uma por tomada). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_cenas.tscn -- <pasta de saída>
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


func _cena(qual: String) -> void:
	main.cenas.forcar = true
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
		# espera o meio de cada tomada, com a frase já aparecendo
		while main.cenas.ativo and main.cenas._i == i and main.cenas._t < float(main.cenas._tomadas[i][4]) * 0.55:
			await get_tree().process_frame
		if not main.cenas.ativo:
			break
		await foto("cena_%s_%d" % [qual, i + 1])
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
