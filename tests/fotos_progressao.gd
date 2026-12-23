## Fotos da progressão única (nível do personagem, árvore, Frasco de Brasa, drops no chão, sistemas ligados).
## Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_progressao.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var P


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	P = load("res://scripts/progressao.gd")
	# uma conta de exemplo: Fundidor nível 9, Batedor 4, Curandeira 3
	Save.account["progresso"] = {
		"fundidor": {"xp": P.xp_total(9) + 260, "arvore": ["c1", "c2", "o1", "o2", "o3"]},
		"batedor": {"xp": P.xp_total(4) + 80, "arvore": []},
		"curandeira": {"xp": P.xp_total(3), "arvore": []},
	}
	Save.account["oficio"] = "fundidor"
	for k in ["casa", "bau_pessoal", "bestiario", "recorde_sem_fim"]:
		Save.account.erase(k)
	Save.account["resgatados"] = ["fia"]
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


## Põe o foco no botão do menu com esse trecho (o detalhe dele aparece embaixo).
func focar(trecho: String) -> void:
	await espera(0.4)
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo", b.text)).contains(trecho):
			b.grab_focus()
			return


func menu_foto(nome: String) -> void:
	await espera(0.4)
	await foto(nome)
	main.menu.close()


func _run() -> void:
	var p = main.player
	await espera(1.0)
	# tela principal: personagem com nível e árvore, antes da temporada
	main._open_title()
	await espera(1.5)
	await foto("01_tela_principal_personagem")
	main.tela_principal.esconder()
	main.progressao.abrir_escolha(Callable())
	await menu_foto("02_escolha_do_personagem")
	main.progressao.abrir_arvore(Callable())
	await menu_foto("03_arvore_de_habilidades")
	main._open_memories(Callable())
	await menu_foto("04_renome_e_personagens")
	main.tela_principal.sair()
	main.hud.visible = true
	main._new_season()
	main.menu.close()
	await espera(0.5)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(6.0)
	main.phase_left = 9999.0
	for k in ["madeira", "pedra", "sal", "brasa", "peixe"]:
		Game.add(k, 40)
	# HUD: nível, segunda habilidade (R) e Frasco de Brasa
	p.health = p.max_health * 0.45
	p.frasco = 2
	await ir(Vector3(4, 0, 14), 1.0)
	p.health = p.max_health * 0.45
	await espera(0.3)
	await foto("05_hud_nivel_R_e_frasco")
	# segunda habilidade do Fundidor (Pele de Bigorna)
	p.skill2_cd = 0.0
	p._use_skill2()
	await espera(0.15)
	await foto("06_segunda_habilidade_pele_de_bigorna")
	# drops no chão: brasa e orbes de XP depois de uma luta fora da muralha
	var lugar := Vector3(6, 0, 30)
	await ir(lugar + Vector3(0, 0, 9), 0.5)
	for i in 5:
		var e = main._make_enemy("enfumado" if i % 2 == 0 else "rastejante", lugar + Vector3(i * 1.6 - 3.2, 0.3, -1.0 + (i % 2) * 1.6))
		await espera(0.05)
		e.take_hit(99999.0, null)
	main.drops.largar("gelo", 2, lugar + Vector3(2.2, 0, 3.0))
	main.drops.largar("enxofre", 2, lugar + Vector3(-2.2, 0, 3.0))
	await espera(0.6)
	main.camera_foto = true
	main.camera.global_position = lugar + Vector3(0, 5.0, 7.5)
	main.camera.look_at(lugar + Vector3(0, 0.4, 0.5))
	await espera(0.2)
	await foto("07_drops_brasa_xp_gelo_enxofre")
	main.camera_foto = false
	# ímã: passar perto pega
	await ir(lugar + Vector3(0, 0, 1.0), 1.2)
	await foto("08_pegou_os_drops")
	# subir de nível
	main.progressao.ganhar(P.xp_total(10) - P.xp_de("fundidor"))
	await espera(0.4)
	await foto("09_subiu_de_nivel")
	main.hud.show_message("", 0.01)
	# Sino pede cinza-viva (Fenda), Fogueira com a comida que cura e protege do clima
	await ir(Vector3(0, 0, 7), 0.5)
	main._open_bell()
	await menu_foto("10_sino_pede_cinza_viva")
	main.pesca.abrir_cozinha(p)
	await menu_foto("11_fogueira_comida_cura_e_clima")
	# Ivo: rara pede a receita da Caravana
	main.oficinas["ivo"] = 2
	main._open_forge(p, "arma")
	await focar("Racha")
	await menu_foto("12_ivo_rara_pede_receita")
	# Caravana: receita à venda e carroça devagar sem bicho
	main.caravana._chegar()
	main.hud.show_message("", 0.01)
	main._open_caravan(false)
	await focar("Receita")
	await menu_foto("13_caravana_vende_receita")
	# balsa pede montaria
	var trv = main.travessia
	if trv.ilhas.has("gelo"):
		Game.unlocks["balsa:gelo"] = true
		p.set_montado(false)
		await ir(trv.ilhas["gelo"]["cais_c"].global_position + Vector3(0, 0, 0), 0.6)
		trv.interagir(p, trv.ilhas["gelo"]["cais_c"])
		await menu_foto("14_balsa_pede_montaria")
	# produtora parada sem morador
	main.bell.level = 2
	main.resgates.na_vila = []
	Game.add("madeira", 80)
	main.ativar_produtora(p, "serraria")
	var serr = main.get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "serraria")
	if not serr.is_empty():
		serr[0].prod_t = 0.01
		main.hud.show_message("", 0.01)
		await ir(main.PlantaVila.PRODUTORAS["serraria"] + Vector3(0, 0, -3.0), 1.0)
		main.hud.show_message("", 0.01)
		await espera(0.2)
		await foto("15_serraria_parada_sem_morador")
	get_tree().quit()
