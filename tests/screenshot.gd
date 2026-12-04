## Tira fotos do jogo para conferir o visual. Uso (precisa de tela ou xvfb):
## godot --path . --rendering-driver opengl3 res://tests/screenshot.tscn -- <pasta de saída>
extends Node

const Util = preload("res://scripts/util.gd")

var main


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _shot(out_dir: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("foto: ", name)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0] if args.size() > 0 else "user://"
	await get_tree().create_timer(0.3).timeout
	await _shot(out_dir, "0_menu_oficio")
	# Desafio da Semana com um placar de exemplo (só na memória, não é salvo)
	var sem: String = main.DesafioScript.semana_atual()
	var conta_antes: Dictionary = Save.account.duplicate(true)
	Save.account["desafios"] = {sem: [
		{"pontos": 6400, "noites": 20, "colossos": 5, "venceu": true, "jogadores": 3, "quando": "04/12", "regras": []},
		{"pontos": 1700, "noites": 12, "colossos": 1, "venceu": false, "jogadores": 1, "quando": "03/12", "regras": []},
	]}
	main._open_desafio(main._open_title)
	await get_tree().create_timer(0.2).timeout
	await _shot(out_dir, "0a_desafio")
	Save.account = conta_antes
	main.menu.close()
	main.menu.close()
	main._open_altar(main.player, true)
	await get_tree().create_timer(0.2).timeout
	await _shot(out_dir, "0b_altar")
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	await get_tree().create_timer(0.3).timeout
	if main.menu.is_open:
		await _shot(out_dir, "0c_pipa")
	main.menu.close()
	main.tutorial.comecar()
	await get_tree().create_timer(1.0).timeout
	await _shot(out_dir, "0c_preparo")
	main._open_espelho()
	await get_tree().create_timer(0.2).timeout
	await _shot(out_dir, "0d_espelho")
	main.menu.close()
	main.begin_season()
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "1_vila_dia")
	main.player.global_position = main.forge.global_position + Vector3(0, 1, 2.2)
	await get_tree().create_timer(1.0).timeout
	main.interact(main.player)
	await get_tree().create_timer(0.2).timeout
	await _shot(out_dir, "2_forja")
	main.menu.close()
	var a := deg_to_rad(225.0)
	main.player.global_position = Vector3(cos(a), 0, sin(a)) * 66.0 + Vector3(0, 1, 0)
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3_salinas")
	# defesas construídas ao sul do sino
	for x in [-3.6, -1.2, 1.2, 3.6]:
		main.try_build("muro", Vector3(x, 0, 11), Vector3.FORWARD, main.player, true)
	main.try_build("torre", Vector3(-6, 0, 9), Vector3.FORWARD, main.player, true)
	main.try_build("torre", Vector3(6, 0, 9), Vector3.FORWARD, main.player, true)
	main.player.global_position = Vector3(0, 1, 7)
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3b_defesas")
	var g := deg_to_rad(135.0)
	main.player.global_position = Vector3(cos(g), 0, sin(g)) * 15.0 + Vector3(0, 1, 0)
	await get_tree().create_timer(1.2).timeout
	await _shot(out_dir, "3c_portao")
	# pets e montarias: montado no Brasalisco, com o Cogumelo-Lanterna ao lado
	var bichos: Array = get_tree().get_nodes_in_group("bichos")
	var bra = bichos.filter(func(x): return x.especie == "brasalisco")[0]
	var cog = bichos.filter(func(x): return x.especie == "cogumelo")[0]
	main.player.global_position = bra.global_position + Vector3(2, 1, 0)
	await get_tree().create_timer(0.5).timeout
	bra.dono = 1
	cog.dono = 1
	cog.global_position = main.player.global_position + Vector3(-2.0, -1.0, 1.0)
	main.montarias.montar(main.player)
	main.player.visual.rotation.y = -PI / 2.0
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3d_montaria")
	main.montarias.desmontar(main.player)
	main.montarias.soltar(bra, false)
	main.montarias.soltar(cog, false)
	# masmorra na névoa: a entrada da Fenda e a caverna do Guardião
	main.masmorra.abrir()
	main.menu.close()
	main.player.global_position = main.masmorra.entrada_pos + (Vector3.ZERO - main.masmorra.entrada_pos).normalized() * 4.0 + Vector3(0, 1, 0)
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3e_fenda")
	main.masmorra.entrar(main.player)
	for e in main.masmorra.inimigos:
		e.set_physics_process(false)
	await get_tree().create_timer(2.5).timeout
	main.player.global_position = main.masmorra.CENTRO + Vector3(0, 0.5, 4.0)
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3f_caverna")
	for e in main.masmorra.inimigos:
		e.take_hit(99999.0, main.player)
	await get_tree().create_timer(0.5).timeout
	main.player.global_position = main.masmorra.bau.global_position + Vector3(0, 0.5, 3.0)
	await get_tree().create_timer(1.5).timeout
	await _shot(out_dir, "3g_bau_raro")
	main.masmorra.fechar()
	main.menu.close()
	# pesca na beira da vila e banquete na Fogueira
	var pes = main.pesca
	main.player.global_position = pes.pontos[0].global_position + Vector3(0, 1, 0)
	await get_tree().create_timer(1.5).timeout
	pes.comecar(pes.pontos[0])
	pes._t = 0.3
	await get_tree().create_timer(0.5).timeout
	await _shot(out_dir, "3h_pesca")
	pes.parar()
	Game.add("peixe", 4)
	Game.add("enguia", 1)
	Game.add("brasa", 2)
	main.player.global_position = pes.fogueira.global_position + Vector3(0, 1, 1.6)
	await get_tree().create_timer(1.5).timeout
	main.interact(main.player)
	await get_tree().create_timer(0.3).timeout
	await _shot(out_dir, "3i_fogueira")
	main.menu.close()
	# emotes e marcas no mapa
	main.player.global_position = Vector3(0, 1, 14)
	await get_tree().create_timer(1.2).timeout
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_emote(2)
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(Vector3(6, 1, 9))
	var en_pg = main._make_enemy("enfumado", Vector3(-7, 0.3, 10))
	en_pg.set_physics_process(false)
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(Vector3(-7, 1, 10))
	await get_tree().create_timer(0.4).timeout
	await _shot(out_dir, "3j_emote_ping")
	en_pg.queue_free()
	main.player.global_position = Vector3(0, 1, 6)
	main.phase_left = 0.01
	await get_tree().create_timer(9.0).timeout
	await _shot(out_dir, "4_noite")
	var e = main._make_enemy("bruto", main.player.global_position + Vector3(0, 0.3, -1.8))
	await get_tree().create_timer(0.2).timeout
	main.player.facing = Vector3(0, 0, -1)
	main.player.attack_cd = 0.0
	main.player._attack()
	main.player._use_skill()
	await get_tree().create_timer(0.08).timeout
	await _shot(out_dir, "5_combate")
	for en in get_tree().get_nodes_in_group("enemies"):
		en.queue_free()
	main.phase_left = 999.0
	for kind in ["carapacu", "mae_lodo", "tecelao", "arauto", "silencio"]:
		main.day = main.BOSS_NIGHTS.find_key(kind)
		main._spawn_boss(kind)
		var b = main.colossus
		b.global_position = main.player.global_position + Vector3(9, 0.3, 2)
		b.set_physics_process(false)
		b.visual.rotation.y = 0.5  # mostra as costas (ponto fraco) para a câmera
		await get_tree().create_timer(0.6).timeout
		await _shot(out_dir, "6_" + kind)
		if kind == "silencio":
			main._silence(false)
		b.queue_free()
		for anc in get_tree().get_nodes_in_group("anchors"):
			anc.queue_free()
	# Névoa que Sobe: uma chapada de fora pela metade engolida
	main.is_night = false
	var fora: Dictionary = main.plateaus[1]
	main.avancar_nevoa(Util.flat_dist(fora["centro"], Vector3.ZERO) + 6.0)
	main.player.global_position = fora["centro"] + Vector3(0, 1, 0)
	await get_tree().create_timer(4.0).timeout
	await _shot(out_dir, "7_nevoa")
	get_tree().quit()
