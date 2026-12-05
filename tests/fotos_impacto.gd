## Fotos da sensação de impacto: faíscas, números de dano e reação dos monstros. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_impacto.tscn -- <pasta de saída>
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


func _inimigos(centro: Vector3, n: int) -> Array:
	var r: Array = []
	for i in n:
		var a := TAU * i / n
		var e = main._make_enemy("enfumado", centro + Vector3(cos(a), 0, sin(a)) * 3.5 + Vector3(0, 0.3, 0))
		e.set_physics_process(false)
		e.max_health = 1e6
		e.health = 1e6
		r.append(e)
	return r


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
	main.phase_left = 999.0
	main.camera.fov = 24.0
	var centro := Vector3(30, 0, 34)
	await ir(centro, 1.0)
	var es := _inimigos(centro, 5)
	p.facing = Vector3(1, 0, 0)
	p.global_position = centro + Vector3(-2.6, 1, 0)
	for e in es:
		e.global_position = centro + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-1.2, 1.2))
	await espera(0.3)
	p.attack_cd = 0.0
	p._attack()
	await espera(0.09)
	await foto("impacto_01_golpe")
	await espera(0.5)
	p.carga = 1.0
	p.attack_cd = 0.0
	p._attack(true)
	await espera(0.1)
	await foto("impacto_02_golpe_carregado")
	get_tree().quit(0)
