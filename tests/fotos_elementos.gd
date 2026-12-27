## Fotos dos elementos: aviso do amanhecer, fraquezas do colosso no HUD, números de dano, ficha da arma e bestiário.
## Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 20 --resolution 1280x720 res://tests/fotos_elementos.tscn -- <pasta>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"
var n := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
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
	await get_tree().create_timer(s, true, false, true).timeout


## Entre uma foto e outra o 3D fica desligado: no processador cada quadro custa quase um segundo.
func foto(nome: String) -> void:
	print("foto: %02d_%s" % [n, nome])
	if DisplayServer.get_name() != "headless":
		get_viewport().disable_3d = false
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("%02d_%s.png" % [n, nome]))
		get_viewport().disable_3d = true
	n += 1


func _limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	await espera(0.2)


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	get_viewport().disable_3d = true
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	await _limpar()

	# amanhecer do dia do colosso, com chuva: aviso de quem vem e do que funciona
	main.day = main.BOSS_NIGHTS.keys()[0]
	main.tempo.definir("chuva")
	main.hud.show_message("%s\n%s\nEsta noite vem algo grande. %s" % [main.texto_dia(), main.tempo.texto(), main.previsao_do_colosso()], 8.0)
	await espera(1.0)
	await foto("amanhecer_com_aviso")
	main.hud.show_message("", 0.01)

	# colosso perto: barra com fraquezas, arma com o selo do elemento
	p.weapon_id = "racha_nevoa"
	p.apply_loadout()
	main._spawn_boss("carapacu", 0)
	await espera(0.5)
	var c = main.colossus
	c.set_physics_process(false)
	var onde := Vector3(-30, 0, -60)
	onde.y = main.altura(onde) + 1.0
	p.global_position = onde
	p.velocity = Vector3.ZERO
	c.global_position = Vector3(-30, main.altura(Vector3(-30, 0, -70)) + 0.3, -70)
	await espera(1.5)
	main.hud.show_message("", 0.01)
	c.shell_hp = 0.0
	c.take_hit(64.0, p)
	await espera(0.15)
	await foto("colosso_fraco_contra")
	await _limpar()

	# bichos: eficaz, normal e resistiu
	var i := 0
	for k in ["caranguejo", "rastejante", "golem_minerio"]:
		var e = main._make_enemy(k, onde + Vector3(-4.0 + 4.0 * i, 0, -6.0))
		e.set_physics_process(false)
		i += 1
	await espera(1.2)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.take_hit(12.0, p)
	await espera(0.12)
	await foto("numeros_por_elemento")
	await _limpar()
	get_tree().quit()
