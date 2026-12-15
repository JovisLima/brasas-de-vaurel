## Fotos do pacote: levantar aliado, diário, conquistas, loja e acessibilidade. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_pacote.tscn -- <pasta de saída>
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
	main.menu.close()
	main.hud.show_message("", 0.01)
	Save.account["lascas"] = 400
	Save.account["memorias"] = 200
	# loja e cosméticos
	main.loja.comprar("capa_brasa")
	main.loja.comprar("pintura_gelo")
	await ir(Vector3(12, 0, 9), 1.5)
	# de costas para a câmera, para ver a capa; câmera de perto só para a foto
	p.facing = Vector3(0, 0, -1)
	p.visual.rotation.y = 0.0
	var fov0: float = main.camera.fov
	main.camera.fov = 14.0
	await espera(0.6)
	await foto("loja_01_capa_brasa_e_pintura_gelo")
	p.visual.rotation.y = PI
	await espera(0.3)
	await foto("loja_01b_arma_pintada_de_frente")
	main.camera.fov = fov0
	main.loja.abrir(main._open_title)
	await espera(0.4)
	await foto("loja_02_loja_de_vaurel")
	main.menu.close()
	main._open_espelho("pintura")
	await espera(0.4)
	await foto("loja_03_espelho_pinturas")
	main.menu.close()
	# levantar aliado (um aliado de mentira caído ao lado)
	Rede.modo = "host"
	var q = main.PlayerScript.new()
	q.main = main
	q.remoto = true
	q.peer_id = 2
	main.add_child(q)
	await ir(Vector3(8, 0, 13), 1.0)
	q.global_position = p.global_position + Vector3(1.4, 0, 0)
	q.alvo_pos = q.global_position
	q.vestir("skater-feminine", "anil")
	q.nome_lobby = "Bia"
	q.titulo = "Anjo do Sino"
	q.mostrar_nome("Bia")
	await espera(0.5)
	q.take_damage(99999.0)
	q.respawn_left = 999.0
	await espera(1.0)
	Input.action_press("interact")
	await espera(1.1)
	await foto("aliado_01_levantando")
	Input.action_release("interact")
	await espera(0.3)
	q.queue_free()
	Rede.modo = "solo"
	# diário da temporada
	main.diario.receber({"venceu": true, "noites": 20, "colossos": 5, "dia": 20, "jogadores": [
		{"nome": "Jovanildo", "oficio": "fundidor", "peer": 1, "est": {"dano": 18450, "abates": 162, "coleta": 410, "obras": 18, "salvos": 2, "quedas": 1}},
		{"nome": "Bia", "oficio": "curandeira", "peer": 2, "est": {"dano": 6200, "abates": 71, "coleta": 655, "obras": 7, "salvos": 6, "quedas": 0}},
		{"nome": "Rui", "oficio": "batedor", "peer": 3, "est": {"dano": 12100, "abates": 120, "coleta": 230, "obras": 27, "salvos": 1, "quedas": 3}}]})
	main.hud.toast("")
	main.diario.abrir()
	await espera(0.5)
	await foto("diario_01_fim_da_temporada")
	main.menu.close()
	# conquistas e títulos
	main.conquistas.escolher_titulo("vitoria")
	main.conquistas.abrir(main._open_title)
	await espera(0.4)
	await foto("conquistas_01_menu")
	main.menu.close()
	# acessibilidade
	main._open_controles(main._open_title)
	await espera(0.4)
	await foto("acess_01_controles_e_teclas")
	main.menu.close()
	Game.remapear("interact", KEY_F, false)
	Game.settings["texto"] = 130
	Game.apply_settings()
	await ir(main.forge.global_position + Vector3(0, 0, 2.2), 1.2)
	main.hud.help.visible = true
	main.hud.atualizar_ajuda()
	await espera(0.5)
	await foto("acess_02_texto_130_e_tecla_trocada")
	Game.settings["texto"] = 100
	Game.restaurar_teclas()
	Game.apply_settings()
	get_tree().quit()
