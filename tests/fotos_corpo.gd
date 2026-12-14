## Fotos do corpo do jogador no jogo de verdade: corrida, golpes de cada tipo de arma, golpe carregado e cambalhota.
## Grava quadros seguidos (para montar GIFs). Precisa de tela ou xvfb e de --fixed-fps 30:
## godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/fotos_corpo.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"
var _n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	# PERSONAGEM=m ou f: usa o personagem criado (corpo novo) no lugar do modelo do ofício
	var sexo := OS.get_environment("PERSONAGEM")
	if sexo != "":
		Save.account["personagem"] = {"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}
	else:
		Save.account.erase("personagem")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func quadros(nome: String, n: int, cada: int = 2) -> void:
	for i in n:
		for j in cada:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%02d.png" % [nome, i]))
		# onde o jogador está na tela (para recortar os GIFs em volta dele)
		var sp: Vector2 = main.camera.unproject_position(main.player.global_position + Vector3(0, 0.9, 0))
		var f := FileAccess.open(pasta.path_join("%s_%02d.txt" % [nome, i]), FileAccess.WRITE)
		f.store_string("%d %d" % [int(sp.x), int(sp.y)])
	print("quadros: ", nome)


func _arma(id: String) -> void:
	main.player.weapon_id = id
	main.player.apply_loadout()
	await espera(0.3)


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
	main.camera.fov = 15.0
	main.hud.visible = false
	p.global_position = Vector3(0, main.altura(Vector3(0, 0, 100)) + 1.0, 100)
	await espera(1.0)
	# corrida para a direita da tela (de lado para a câmera)
	Input.action_press("move_right")
	await espera(0.8)
	await quadros("corrida", 16, 1)
	Input.action_release("move_right")
	Input.action_press("move_down")
	await espera(0.5)
	await quadros("corrida_frente", 12, 1)
	Input.action_release("move_down")
	await espera(0.6)
	# vira de lado para a câmera e golpeia
	p.facing = Vector3(1, 0, 0)
	p.visual.rotation.y = Util.yaw_for(p.facing)
	for id in ["machado_madeira", "martelo_pedra", "lanca_sal", "lamina_sino", "maca_fonte"]:
		await _arma(id)
		for i in 3:
			p.attack_cd = 0.0
			p._attack()
			await quadros("golpe_%s_%d" % [id, i], 7, 2)
			await espera(0.15)
		await espera(0.6)
	# golpe carregado com o martelo
	await _arma("martelo_pedra")
	p.attack_cd = 0.0
	p._attack(true)
	await quadros("carregado", 10, 2)
	await espera(0.6)
	# cambalhota
	await _arma("machado_madeira")
	p.dash_cd = 0.0
	p.rolar(Vector3(1, 0, 0))
	await quadros("cambalhota", 10, 1)
	get_tree().quit()
