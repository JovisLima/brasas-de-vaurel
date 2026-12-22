## Fotos do impacto das armas comuns e raras (vfx_impacto.gd): golpe normal em bicho mole e forte em couraçado. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_impacto_armas.tscn -- <pasta de saída> [prefixo]
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var prefixo := ""

const ARMAS := ["machado_madeira", "martelo_pedra", "lanca_sal", "racha_nevoa", "lanca_mare", "maos"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	if args.size() > 1:
		prefixo = args[1]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(prefixo + nome + ".png"))
	print("foto: ", prefixo + nome)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	main.phase_left = 9999.0
	var centro := Vector3(0, 0, 100)
	centro.y = main.altura(centro)
	p.global_position = centro + Vector3(0, 1, 0)
	p.velocity = Vector3.ZERO
	Game.settings["zoom"] = main.ZOOM_MIN
	await espera(7.0)
	var n := 1
	for arma in ARMAS:
		for forte in [false, true]:
			var tipo_ini := "bruto" if forte else "enfumado"
			p.weapon_id = arma
			p.apply_loadout()
			p.global_position = Vector3(centro.x, p.global_position.y, centro.z)
			p.facing = Vector3(0, 0, -1)
			var e = main._make_enemy(tipo_ini, centro + Vector3(0.4, 0.3, -2.2))
			e.set_physics_process(false)
			e.max_health = 1e7
			e.health = 1e7
			await espera(0.6)
			# câmera lenta só na hora da foto: o software GL anda em quadros longos e o lampejo dura 0,24 s
			Engine.time_scale = 0.2
			e.reagir(60.0 if forte else 20.0, p.global_position, forte)
			await espera(0.016)
			await foto("%02d_%s_%s" % [n, arma, "forte_couracado" if forte else "normal"])
			Engine.time_scale = 1.0
			n += 1
			await espera(1.0)
			e.queue_free()
			await espera(0.6)
	get_tree().quit(0)
