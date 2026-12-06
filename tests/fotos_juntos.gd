## Fotos da pilha junta (Tripo + relevo + progressão + HUD), na câmera do jogo.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/fotos_juntos.tscn -- <pasta> (vale o último argumento)
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _ir(pos: Vector3) -> void:
	pos.y = main.altura(pos) + 1.0
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	await _esperar(1.0)
	main.hud.show_message("", 0.01)
	await _esperar(1.0)
	_ir(Vector3(0, 0, 13))
	await _esperar(1.5)
	await _foto("juntos_01_vila_sino")
	_ir(Vector3(-14, 0, 22))
	await _esperar(1.5)
	await _foto("juntos_02_vila_muralha_portao")
	for il in main.relevo.ilhas:
		_ir(il["centro"])
		await _esperar(2.0)
		await _foto("juntos_03_ilha_" + String(il["bioma"]))
	for r in main.regioes.slice(0, 2):
		_ir(r["centro"])
		await _esperar(2.0)
		await _foto("juntos_04_regiao_" + String(r["bioma"]))
	# colosso a caminho, visto de perto
	main._start_night()
	main.spawn_queue = 0
	if main.colossus == null or not is_instance_valid(main.colossus):
		main._spawn_boss("carapacu")
	var c = main.colossus
	c.speed = 0.0
	_ir(c.global_position + Vector3(0, 0, 7))
	await _esperar(1.0)
	main.hud.show_message("", 0.01)
	await _esperar(1.5)
	await _foto("juntos_05_colosso")
	print("FOTOS JUNTOS OK")
	get_tree().quit()
