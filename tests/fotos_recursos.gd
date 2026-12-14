## Tour de fotos dos recursos novos (PRs 20 em diante). Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_recursos.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["memorias"] = 75
	Save.account["tutorial"] = true
	for k in ["casa", "bau_pessoal", "resgatados", "bestiario", "recorde_sem_fim"]:
		Save.account.erase(k)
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
	# Desafio da Semana (placar de exemplo só na memória)
	var sem: String = main.DesafioScript.semana_atual()
	Save.account["desafios"] = {sem: [
		{"pontos": 6400, "noites": 20, "colossos": 5, "venceu": true, "jogadores": 3, "quando": "04/12", "regras": []},
		{"pontos": 1700, "noites": 12, "colossos": 1, "venceu": false, "jogadores": 1, "quando": "03/12", "regras": []},
	]}
	main._open_desafio(main._open_title)
	await espera(0.3)
	await foto("pr31_desafio_da_semana")
	main.menu.close()
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	# Renome: quadro e vila enfeitada (nível 5 só para a foto)
	main._enfeitar_vila(5)
	await ir(Vector3(-2.5, 0, 12.5), 6.5)
	await foto("pr26_renome_vila_enfeitada")
	main._open_memories(Callable())
	await espera(0.3)
	await foto("pr26_renome_quadro")
	main.menu.close()
	# Dificuldade, no sino
	main._open_start()
	await espera(0.3)
	await foto("pr27_dificuldade")
	main.menu.close()
	main.begin_season()
	await espera(6.5)
	main.phase_left = 9999.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 40)
	# esquiva e golpe carregado (num canto aberto, fora da muralha)
	var canto := Vector3(10, 0, 27)
	await ir(canto, 1.5)
	p.dash_cd = 0.0
	p.rolar(Vector3(1, 0, 0))
	await espera(0.12)
	await foto("pr20_esquiva_rolamento")
	await espera(0.8)
	var saco = main._make_enemy("bruto", p.global_position + Vector3(0, -0.7, -1.8))
	saco.set_physics_process(false)
	p.facing = Vector3(0, 0, -1)
	p.visual.rotation.y = Util.yaw_for(p.facing)
	p._carga_pronta(true)
	await espera(1.0)
	await foto("pr20_golpe_carregado_pronto")
	p._carga_pronta(false)
	# combo entre ofícios: armadilha prende, Fundidor bate
	saco.max_health = 1e6
	saco.health = 1e6
	saco.stun(3.0, "armadilha")
	saco.take_hit(20.0, p)
	await espera(0.35)
	await foto("pr22_combo_esmagar")
	saco.queue_free()
	main._combos_pipa()
	await espera(0.3)
	await foto("pr22_combos_pipa")
	main.menu.close()
	# Bênção do Sino (votação)
	main.votacao.abrir()
	await espera(0.3)
	await foto("pr23_bencao_votacao")
	main.votacao.votar(1, 0)
	main.menu.close()
	# Caravana do Sal com escolta
	main.day = 2
	main.caravana.dia_iniciado = -1
	main.caravana.iniciar()
	await ir(main.tobias.global_position + Vector3(3, 0, 3), 2.0)
	await foto("pr25_caravana_escolta")
	main.caravana.parar()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not e.is_guard:
			e.queue_free()
	main.day = 1
	# pets e montarias
	var bichos: Array = get_tree().get_nodes_in_group("bichos")
	var bra = bichos.filter(func(x): return x.especie == "brasalisco")[0]
	var cog = bichos.filter(func(x): return x.especie == "cogumelo")[0]
	bra.global_position = canto + Vector3(2, 0, 0)
	bra.casa = bra.global_position
	await ir(canto, 0.8)
	main.interact(p)
	await espera(0.3)
	await foto("pr28_montaria_domar")
	main.menu.close()
	main.montarias.domar(p, bra)
	main.montarias.domar(p, cog)
	main.montarias.montar(p)
	cog.global_position = p.global_position + Vector3(-2.0, -1.0, 1.0)
	p.visual.rotation.y = -PI / 2.0
	await espera(1.5)
	await foto("pr28_montaria_montado")
	main.montarias.desmontar(p)
	# masmorra na névoa
	main.masmorra.abrir()
	await ir(main.masmorra.entrada_pos + (Vector3.ZERO - main.masmorra.entrada_pos).normalized() * 4.0, 1.5)
	await foto("pr29_fenda_entrada")
	main.masmorra.entrar(p)
	for e in main.masmorra.inimigos:
		e.set_physics_process(false)
	await espera(2.0)
	await ir(main.masmorra.CENTRO + Vector3(0, 0, 4.0) - Vector3(0, 1, 0) + Vector3(0, 0.5, 0), 1.5)
	await foto("pr29_fenda_caverna_guardiao")
	for e in main.masmorra.inimigos:
		e.take_hit(99999.0, p)
	await espera(0.5)
	await ir(main.masmorra.bau.global_position + Vector3(0, -0.5, 3.0), 1.2)
	main.interact(p)
	await espera(0.6)
	await foto("pr29_fenda_bau_raro_arma")
	main.masmorra.fechar()
	await espera(0.3)
	# pesca e culinária
	var pes = main.pesca
	await ir(pes.pontos[0].global_position, 1.5)
	pes.comecar(pes.pontos[0])
	pes._t = 0.3
	await espera(0.5)
	await foto("pr30_pesca_fisgou")
	pes.parar()
	Game.add("peixe", 4)
	Game.add("enguia", 1)
	await ir(pes.fogueira.global_position + Vector3(0, 0, 1.6), 1.5)
	main.interact(p)
	await espera(0.3)
	await foto("pr30_fogueira_receitas")
	main.menu.close()
	pes.cozinhar("torta")
	await espera(0.4)
	await foto("pr30_banquete")
	# emotes e marcas no mapa
	await ir(canto, 1.2)
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_emote(2)
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(canto + Vector3(6, 0, -3))
	var en_pg = main._make_enemy("enfumado", canto + Vector3(-7, 0.3, -2))
	en_pg.set_physics_process(false)
	main.comunicacao._espera = 0.0
	main.comunicacao.pedir_ping(canto + Vector3(-7, 0, -2))
	await espera(0.4)
	await foto("pr32_emote_e_marcas")
	en_pg.queue_free()
	# colosso em fase 2 com ponto fraco nas costas (de dia, para enxergar)
	await espera(2.5)
	main.day = 4
	main._spawn_boss("carapacu")
	var b = main.colossus
	b.global_position = p.global_position + Vector3(8, 0.3, 2)
	b.set_physics_process(false)
	b.visual.rotation.y = 0.5
	b._enfurecer()
	await espera(1.0)
	await foto("pr21_colosso_fase2_ponto_fraco")
	b.queue_free()
	# casas com móveis (PR 33)
	if main.casas.ATIVO:
		for k in ["madeira", "pedra", "sal", "brasa"]:
			Game.add(k, 80)
		var cs = main.casas
		var casa_pos := Vector3(-6, 0, 27)
		cs.executar(1, "casa", ["cabana", casa_pos, 0.3])
		cs.executar(1, "movel", ["cama", casa_pos + Vector3(3.5, 0, 1.5), 0.0])
		cs.executar(1, "movel", ["fogareiro", casa_pos + Vector3(-3.5, 0, 2.5), 0.0])
		cs.executar(1, "movel", ["estandarte", casa_pos + Vector3(4.5, 0, -2.0), 0.0])
		cs.executar(1, "movel", ["bancada", casa_pos + Vector3(-4.0, 0, -1.5), 0.6])
		cs.executar(1, "movel", ["barril", casa_pos + Vector3(2.0, 0, 4.0), 0.0])
		await ir(casa_pos + Vector3(0, 0, 6.5), 1.2)
		await foto("pr33_casa_com_moveis")
		cs.mover_bau("madeira", 12)
		await espera(0.3)
		await foto("pr33_bau_pessoal")
		main.menu.close()
	# árvore de talentos (PR 34)
	for i in 4:
		main.dar_ponto_talento()
	main._aprender_talento(p, "b")
	main._aprender_talento(p, "b")
	main.menu.close()
	await ir(main.altar.global_position + Vector3(0, 0, 2.0), 0.6)
	main._open_altar(p)
	await espera(0.3)
	await foto("pr34_altar_com_talentos")
	main._open_talentos(p)
	await espera(0.3)
	await foto("pr34_arvore_de_talentos")
	main.menu.close()
	# perdidos na névoa (PR 35)
	var rg = main.resgates
	rg.aparecer("fia", 0)
	await ir(rg.perdido_pos + Vector3(0, 0, 7.0), 1.5)
	await foto("pr35_perdida_na_nevoa")
	for g in rg.guardas:
		if is_instance_valid(g):
			g.queue_free()
	rg.resgatar()
	for id in ["quim", "tito", "bia"]:
		rg.aparecer(id, 1, false)
		rg.resgatar()
	await ir(Vector3(0, 0, 0.5), 1.0)
	main.hud.message.text = ""
	Game.settings["placas_sempre"] = true  # só para a foto: todos os nomes visíveis
	await espera(0.2)
	await foto("pr35_moradores_na_vila")
	Game.settings["placas_sempre"] = false
	rg._falar("fia")
	await espera(0.3)
	await foto("pr35_banca_da_dona_fia")
	main.menu.close()
	# bestiário (PR 37)
	for k in ["enfumado", "rastejante", "cuspidor", "bruto", "pavio", "carapacu", "mae_lodo"]:
		for i in (9 if k in ["enfumado", "cuspidor"] else 2):
			main.bestiario.registrar(k)
	main.bestiario.abrir()
	await espera(0.3)
	await foto("pr37_bestiario")
	main.bestiario.abrir_pagina("cuspidor")
	await espera(0.3)
	await foto("pr37_pagina_cuspidor")
	main.menu.close()
	# interface nova (PR 38): HUD enxuto de dia, controles com H e um menu
	main.is_night = false
	main.phase_left = 100.0
	await ir(Vector3(0, 0, 6), 1.0)
	main.hud.message.text = ""
	await foto("pr38_hud_enxuto")
	main.hud.help.visible = true
	await espera(0.2)
	await foto("pr38_controles_com_h")
	main.hud.help.visible = false
	main._open_forge(p, "arma")
	await espera(0.3)
	await foto("pr38_menu_novo")
	main.menu.close()
	# Modo Sem Fim (PR 36)
	main.state = "won"
	main._oferecer_sem_fim()
	await espera(0.3)
	await foto("pr36_vitoria_oferece_sem_fim")
	main.menu.close()
	main.day = 20
	main.continuar_sem_fim()
	main.hud.message.text = ""
	main.phase_left = 0.01
	await espera(1.5)
	main.hud.message.text = ""
	await espera(0.3)
	await foto("pr36_noite_sem_fim")
	# névoa que sobe
	main.is_night = false
	var fora: Dictionary = main.plateaus[1]
	main.avancar_nevoa(Util.flat_dist(fora["centro"], Vector3.ZERO) + 6.0)
	await ir(fora["centro"], 4.0)
	await foto("pr24_nevoa_que_sobe")
	get_tree().quit()
