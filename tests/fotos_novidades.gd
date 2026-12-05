## Fotos do frio/calor e das produtoras. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_novidades.tscn -- <pasta de saída>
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
	main.begin_season()
	await espera(6.5)
	main.phase_left = 9999.0
	p.max_health = 9999.0
	p.health = 9999.0
	for k in ["madeira", "pedra", "sal", "brasa"]:
		Game.add(k, 150)
	# frio sem traje, na Geleira
	var geleira: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	await ir(geleira + Vector3(12, 0, 6), 2.5)
	await foto("frio_01_geleira_sem_traje")
	# o Carapaçu de geada sobe da Geleira
	main._spawn_boss("carapacu")
	var cb = main.colossus
	cb.set_physics_process(false)
	await ir(cb.global_position + Vector3(0, 0, 9), 1.5)
	await foto("frio_02_carapacu_de_geada")
	main.colossus = null
	cb._remove()
	main.ninho_atual = -1
	# material e forja no Ivo
	main._material_do_chefe("carapacu")
	main._material_do_chefe("tecelao")
	await ir(main.forge.global_position + Vector3(0, 0, 2.0), 0.6)
	main._talk(main.ivo)
	await espera(0.4)
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo", b.text)).contains("Traje de Geada"):
			b.grab_focus()
	await espera(0.3)
	await foto("frio_03_ivo_forja_trajes")
	main.menu.close()
	main._forjar_traje(p, "traje_geada")
	main.menu.close()
	await ir(geleira + Vector3(12, 0, 6), 2.0)
	await foto("frio_04_geleira_protegido")
	var cinzas: Vector3 = main.regioes[main.AREAS.size() + 1]["centro"]
	await ir(cinzas + Vector3(12, 0, 6), 2.5)
	await foto("calor_05_campo_de_cinzas")
	# produtoras
	main.bell.level = 3
	await ir(Vector3(-20, 0, -26), 0.5)
	main.try_build("serraria", Vector3(-24, 0, -30), Vector3.BACK, p)
	main.try_build("pedreira", Vector3(-16, 0, -30), Vector3.BACK, p)
	await espera(0.5)
	for s in get_tree().get_nodes_in_group("structures"):
		if Game.PRODUTORAS.has(s.kind):
			s.prod_t = 0.6
	await espera(1.0)
	await foto("produtoras_06_serraria_e_pedreira")
	main._open_bell()
	await espera(0.3)
	await foto("produtoras_07_sino_libera")
	main.menu.close()
	get_tree().quit()
