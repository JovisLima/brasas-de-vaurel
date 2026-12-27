## Os mascotes e os companheiros no mapa de verdade, com a luz do jogo: cada um segue o jogador, que para, anda e corre de
## volta. Filma (--write-movie) ou fotografa. Precisa de tela ou xvfb.
##   xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 15 \
##     --resolution 960x540 [--write-movie saida.avi] res://tests/filme_mascotes.tscn -- <pasta> [noite] [jogo] \
##     [hora=0.4] [lugar=x,z] [carapacu eco fiapo ...]
## `jogo` usa a câmera do jogo no zoom mais perto; sem ela, a câmera fica baixa, ao lado do mascote. Não grava na conta.
extends Node

const Mascotes = preload("res://scripts/mascotes.gd")

var main
var p
var pasta := "/tmp/mascotes"
var hora := 0.4
var lugar := Vector3(-75, 0, 90)  # campo aberto e plano, sem árvore por perto
var filme := OS.has_feature("movie")
var perto := true
var _alvo: Node3D
var _giro := 0.5
var _olha := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000  # depois da câmera do jogo
	seed(7)
	get_viewport().disable_3d = true
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	Save.account["mascotes"] = Mascotes.MASCOTES.keys()
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}
	# sem isto o jogo vê que a placa é software e escolhe a Baixa
	Game.settings["qualidade"] = "alta"
	var quais: Array = []
	var noite := false
	var args := Array(OS.get_cmdline_user_args())
	if not args.is_empty():
		pasta = args.pop_front()
	DirAccess.make_dir_recursive_absolute(pasta)
	for a in args:
		var v := String(a).get_slice("=", 1)
		if a == "noite":
			noite = true
		elif a == "jogo":
			perto = false
		elif a.begins_with("hora="):
			hora = float(v)
		elif a.begins_with("lugar="):
			lugar = Vector3(float(v.get_slice(",", 0)), 0, float(v.get_slice(",", 1)))
		else:
			quais.append(a)
	if quais.is_empty():
		quais = Mascotes.MASCOTES.keys() + ["cogumelo", "fiapo"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_rodar.call_deferred(quais, noite)


## Câmera baixa que acompanha o mascote de lado, girando devagar.
func _process(delta: float) -> void:
	if not perto or _alvo == null or not is_instance_valid(_alvo):
		return
	_giro += delta * 0.25
	var c := _alvo.global_position + Vector3(0, 0.55, 0)
	_olha = c if _olha.distance_to(c) > 4.0 else _olha.lerp(c, 1.0 - exp(-delta * 7.0))
	main.camera.global_position = _olha + Vector3(sin(_giro) * 3.3, 1.15, cos(_giro) * 3.3)
	main.camera.look_at(_olha)
	main.camera.fov = 42.0


func espera(s: float) -> void:
	while s > 0.001:
		await get_tree().process_frame
		s -= get_process_delta_time()


func _imagem(nome: String) -> void:
	get_viewport().disable_3d = false
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.93)
	get_viewport().disable_3d = not filme


func _rodar(quais: Array, noite: bool) -> void:
	p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	await espera(0.4)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	Game.settings["tremor"] = false
	Game.settings["zoom"] = main.ZOOM_MIN
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), true)
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.is_night = noite
	lugar.y = main.altura(lugar)
	var bicho: Node3D = null
	for id in quais:
		main.phase_left = main.duracao_dia() * (1.0 - hora)
		p.global_position = lugar + Vector3(0, 0.5, 0)
		p.velocity = Vector3.ZERO
		if is_instance_valid(bicho):
			bicho.queue_free()
		if Mascotes.MASCOTES.has(id):
			Save.account["mascote"] = id
			await espera(0.3)
			_alvo = main.mascotes.nos.values()[0]
		else:
			Save.account["mascote"] = ""
			bicho = main.montarias.criar(id, lugar + Vector3(-2.0, 0, 0.6))
			bicho.dono = p.peer_id
			_alvo = bicho
		_giro = 0.5
		await espera(3.0 if id == quais[0] else 0.8)
		var de := Engine.get_process_frames()
		get_viewport().disable_3d = not filme
		await espera(1.2)
		await _imagem(id + "_parado")
		for passo in [["move_right", 2.6], ["move_left", 1.8]] if perto else [["move_up", 1.6], ["move_right", 1.4], ["move_down", 1.6]]:
			Input.action_press(passo[0])
			await espera(float(passo[1]) * 0.6)
			await _imagem(id + "_" + String(passo[0]))
			await espera(float(passo[1]) * 0.4)
			Input.action_release(passo[0])
		await espera(1.0)
		get_viewport().disable_3d = true
		print("FILME ", id, " ", de, " ", Engine.get_process_frames())
	print("FILME FIM")
	get_tree().quit()
