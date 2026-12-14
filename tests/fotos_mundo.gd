## Fotos do mundo vivo: moradores pela vila e a luz de manhã, meio-dia e entardecer. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_mundo.tscn -- <pasta de saída>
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


func ir(pos: Vector3, s: float = 1.2) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _hora(fracao: float) -> void:
	main.phase_left = main.duracao_dia() * (1.0 - fracao)
	for i in 4:
		main._update_lighting(3.0)
		await espera(0.05)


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
	main.camera.fov = 48.0
	var n := 1
	for f in [0.05, 0.45, 0.82]:
		await _hora(f)
		var g: Dictionary = main.moradores.gente[n % main.moradores.gente.size()]
		await espera(0.3)
		await ir(g["no"].global_position + Vector3(1.5, 0, 2.0), 0.6)
		for m in main.moradores.gente:
			m["fala_cd"] = 0.0
		await _hora(f)
		await espera(0.6)
		main.hud.show_message("", 0.01)
		await foto("mundo_%02d_%s" % [n, ["manha", "meio_dia", "entardecer"][n - 1]])
		n += 1
	get_tree().quit(0)
