## Fotos das 6 ideias, do lobby e dos mascotes. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_ideias.tscn -- <pasta de saída>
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


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	# lobby da preparação: Sala dos Ofícios e boneco de treino
	var lb = main.lobby
	main.hud.show_message("", 0.01)
	await ir(lb.ALTAR + Vector3(0.5, 0, 0.5), 2.0)
	p.facing = Vector3(-1, 0, 0)
	await foto("lobby_01_sala_dos_oficios")
	lb.abrir(p, lb.manequins[2])
	await espera(0.4)
	await foto("lobby_02_manequim_do_oficio")
	main.menu.close()
	await ir(lb.BONECO_POS + Vector3(0, 0, 2.2), 0.6)
	p.facing = Vector3(0, 0, -1)
	for i in 3:
		p._attack(false)
		await espera(0.45)
	await foto("lobby_03_boneco_de_treino")
	# mascote (dado na mão para a foto; no jogo a chance é de 3%)
	main.mascotes.ganhar("carapacu")
	await espera(2.0)
	main.hud.show_message("", 0.01)
	await ir(Vector3(2, 0, 4), 2.0)
	await foto("mascote_01_carapacinho_acompanha")
	main.mascotes.ganhar("silencio")
	main._open_mascotes(func(): main.menu.close())
	await espera(0.4)
	await foto("mascote_02_menu_mascotes")
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.begin_season()
	await espera(6.5)
	main.phase_left = 9999.0
	p.max_health = 9999.0
	p.health = 9999.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 400)
	# tempo do dia
	var fora := Vector3(0, 0, 60)
	for t in ["nevasca", "chuva_cinzas", "neblina"]:
		main.tempo.definir(t)
		await ir(fora, 3.5)
		await foto("tempo_%s" % t)
	main.tempo.definir("")
	# Quadro de Pedidos
	main.missoes.sortear(5, main.rng)
	main.missoes.atual = {"tipo": "entregar", "quem": "Nena Couraça", "alvo": "madeira", "qtd": 36, "prog": 0, "feita": false, "brasa": 8, "extra": "sal", "extra_qtd": 5}
	await ir(main.missoes.QUADRO_POS + Vector3(-2.0, 0, 0.6), 1.0)
	await foto("pedidos_01_quadro_na_vila")
	main.missoes.abrir(p)
	await espera(0.4)
	await foto("pedidos_02_pedido_do_dia")
	main.menu.close()
	# obras que evoluem
	main.bell.level = 3
	Game.fragments = 3
	await ir(Vector3(-20, 0, -26), 0.5)
	main.try_build("torre", Vector3(-24, 0, -30), Vector3.BACK, p)
	main.try_build("muro", Vector3(-19, 0, -30), Vector3.BACK, p)
	main.try_build("serraria", Vector3(-14, 0, -31), Vector3.BACK, p)
	main._set_muralha(3)
	main.set_torres(3)
	main.set_produtoras(2)
	await espera(1.0)
	await foto("obras_01_torre_muro_serraria_no_maximo")
	main._open_muralha()
	await espera(0.4)
	await foto("obras_02_menu_da_muralha")
	main.menu.close()
	Game.fragments = 0
	# ruínas (com os trajes, para não sofrer o clima)
	main._material_do_chefe("carapacu")
	main._forjar_traje(p, "traje_geada")
	main.menu.close()
	var ru = main.ruinas
	var cg: Vector3 = ru.ruinas["gelo"]["centro"]
	await ir(cg + Vector3(0, 0, 9), 2.5)
	await foto("ruinas_01_santuario_de_gelo")
	for i in 3:
		ru.acender("gelo", i)
	await espera(1.5)
	await foto("ruinas_02_lumes_acesos_e_guardioes")
	for e in ru.ruinas["gelo"]["guardas"]:
		if is_instance_valid(e):
			e.take_hit(1e6, null)
	await espera(0.5)
	ru._process(0.1)
	await espera(1.0)
	await foto("ruinas_03_relicario_aberto")
	main._material_do_chefe("tecelao")
	main._forjar_traje(p, "traje_brasa")
	main.menu.close()
	await ir(ru.ruinas["cinzas"]["centro"] + Vector3(0, 0, 9), 2.5)
	await foto("ruinas_04_forja_soterrada")
	# noite em levas com o Bruto Brasa-Negra
	main.day = 5
	main.is_night = true
	main.spawn_queue = 18
	main.phase_left = main.NIGHT_LENGTH
	main._montar_levas()
	main.phase_left = 1.0
	main._chegar_levas()
	await ir(Vector3(0, 0, 28), 0.5)
	var elite = null
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.kind == "bruto_elite":
			elite = e
	if elite != null:
		elite.set_physics_process(false)
		await ir(elite.global_position + Vector3(0, 0, 6), 3.0)
	await foto("noite_01_bruto_brasa_negra")
	get_tree().quit()
