## Fotos dos portões: monstros batem só neles; quando um cai, os mercadores lutam. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_portoes.tscn -- <pasta de saída>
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


func _inimigos(centro: Vector3, n: int, andar: bool) -> Array:
	var r: Array = []
	for i in n:
		var a := TAU * i / n
		var e = main._make_enemy("enfumado", centro + Vector3(cos(a), 0, sin(a)) * 2.5 + Vector3(0, 0.3, 0))
		e.set_physics_process(andar)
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
	main.camera.fov = 34.0
	var g = get_tree().get_nodes_in_group("portoes")[0]
	var dir: Vector3 = g.dir
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(false)
	# 1) portão abre para quem é da vila
	await ir(dir * main.MURO_RAIO + Vector3(0, 0, 0), 2.0)
	await foto("portoes_01_abre_para_a_vila")
	# 2) Enfumados batem no portão, não no muro
	await ir(dir * (main.MURO_RAIO - 6.0), 0.5)
	var es := _inimigos(dir * (main.MURO_RAIO + 8.0), 5, true)
	await espera(4.0)
	await foto("portoes_02_enfumados_no_portao")
	# 3) o portão cai: Ivo e Nena pegam as armas
	for e in es:
		e.take_hit(1e7, null)
	g.take_damage(99999.0)
	main.hud.show_message("", 0.01)
	var ivo_pos: Vector3 = main.ivo.global_position
	var inv := _inimigos(ivo_pos + Vector3(4.5, 0, 0.5), 3, false)
	for e in inv:
		e.stun(60.0)
	await ir(ivo_pos + Vector3(2.5, 0, 3.0), 2.2)
	await foto("portoes_03_ivo_luta")
	# 4) o menu da muralha mostra os portões
	main._open_muralha()
	await espera(0.6)
	await foto("portoes_04_menu_muralha")
	get_tree().quit(0)
