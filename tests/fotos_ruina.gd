## Fotos da Ruína Andante (a andarilha rara) e do mascote dela. Precisa de tela ou xvfb:
## godot --path . res://tests/fotos_ruina.tscn -- <pasta de saída>
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


## Entre as fotos o 3D fica desligado (sem placa de vídeo, cada quadro leva segundos).
func _esperar(s: float) -> void:
	get_viewport().disable_3d = true
	await get_tree().create_timer(s, true, false, true).timeout
	get_viewport().disable_3d = false


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	await _esperar(0.5)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	var p = main.player
	p.set_physics_process(false)
	var ra = main.ruina_andante
	ra.surgir()
	# um pouco adiante na estrada, longe da ponta
	for i in 160:
		ra._caminhar(0.25)
	main.camera_foto = true
	for v in [["frente", 0.0, 13.0, 5.0], ["lado", 1.5, 13.0, 5.0], ["costas", 3.14, 13.0, 6.0], ["tres_quartos", 0.7, 12.0, 4.0]]:
		_por_jogador(ra, p)
		_camera(ra, float(v[1]), float(v[2]), float(v[3]))
		await _esperar(0.6)
		_por_jogador(ra, p)
		_camera(ra, float(v[1]), float(v[2]), float(v[3]))
		await _foto("ruina_" + String(v[0]))
	# passada em quatro momentos, de lado
	for k in 4:
		_camera(ra, 1.2, 12.0, 4.0)
		await _foto("passo_%d" % k)
		await _esperar(0.35)
	# na câmera do jogo, com a tela normal
	main.hud.visible = true
	main.hud.show_message("", 0.01)
	_por_jogador(ra, p)
	main.camera_foto = false
	await _esperar(1.5)
	_por_jogador(ra, p)
	await _esperar(0.3)
	await _foto("jogo")
	main.hud.show_message("", 0.01)
	main.interact(p)
	await _esperar(0.25)
	await _foto("jogo_sino")
	# mascote
	main.hud.visible = false
	ra.partir(false)
	main.mascotes.ganhar("ruina")
	main.hud.show_message("", 0.01)
	await _esperar(1.0)
	main.camera_foto = true
	var n: Node3D = main.mascotes.nos[-1]
	main.camera.global_position = n.global_position - n.global_basis.z * 2.6 + Vector3(0.7, 0.9, 0)
	main.camera.look_at(n.global_position + Vector3(0, 0.4, 0))
	await _esperar(0.3)
	await _foto("mascote")
	print("FOTOS RUINA OK")
	get_tree().quit()


func _por_jogador(ra, p) -> void:
	var pos: Vector3 = ra.global_position - ra.global_basis.z * 3.2 + ra.global_basis.x * 1.8
	pos.y = main.altura(pos)
	p.global_position = pos


func _camera(ra, ang: float, dist: float, alt: float) -> void:
	var frente: Vector3 = (-ra.global_basis.z).rotated(Vector3.UP, ang)
	var c: Vector3 = ra.global_position + frente * dist
	c.y = maxf(main.altura(c) + 1.5, ra.global_position.y + alt)
	main.camera.global_position = c
	main.camera.look_at(ra.global_position + Vector3(0, 3.4, 0))
