## Fotos do relevo do mapa (antes e depois): vista geral inclinada, a vila no ângulo da arte
## conceitual e cada bioma de lado. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_relevo.tscn -- <pasta> [antes|depois]
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"
var pre := "depois"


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
	if args.has("antes"):
		pre = "antes"
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%s.png" % [pre, nome]))
	print("foto: ", nome)


func chao(p: Vector3) -> float:
	return main.altura(p) if main.has_method("altura") else 0.0


func cam(de: Vector3, olha: Vector3, fov := 50.0) -> void:
	main.camera.fov = fov
	main.camera.far = 2500.0
	main.camera.global_position = de
	main.camera.look_at(olha)


func ir(pos: Vector3) -> void:
	main.player.global_position = Vector3(pos.x, chao(pos) + 1.0, pos.z)
	main.player.velocity = Vector3.ZERO


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(1.0)
	main.hud.show_message("", 0.01)
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.35
	main.camera_foto = true
	main.camera_cena = true
	var raio: float = main.MAPA_RAIO
	# 1. visão geral inclinada (sem neblina de distância, para ver o relevo)
	var fog_on: bool = main.env.fog_enabled
	main.env.fog_enabled = false
	cam(Vector3(0, raio * 0.62, raio * 1.12), Vector3(0, -10, -raio * 0.12), 55.0)
	await espera(2.0)
	await foto("01_visao_geral")
	main.env.fog_enabled = fog_on
	# 2. a vila no ângulo da arte conceitual (portão do Bosque Alto, fim de tarde)
	var a := deg_to_rad(45.0)
	var dir := Vector3(cos(a), 0, sin(a))
	var lado := Vector3(-dir.z, 0, dir.x)
	main.phase_left = main.duracao_dia() * 0.07
	cam(dir * 78.0 + lado * 14.0 + Vector3(0, 40, 0), dir * 6.0 + Vector3(0, -2, 0), 50.0)
	await espera(2.0)
	await foto("02_vila_angulo_da_arte")
	cam(dir * 62.0 - lado * 30.0 + Vector3(0, 14, 0), dir * 4.0 + Vector3(0, 0, 0), 55.0)
	await espera(1.0)
	await foto("03_vila_de_baixo")
	main.phase_left = main.duracao_dia() * 0.35
	# 3. cada região, de lado e um pouco do alto
	for i in main.regioes.size():
		var r: Dictionary = main.regioes[i]
		var c: Vector3 = r["centro"]
		var d: Vector3 = r["dir"]
		var l := Vector3(-d.z, 0, d.x)
		var alvo := c + Vector3(0, chao(c), 0)
		ir(c - d * 12.0)
		cam(alvo - d * 46.0 + l * 22.0 + Vector3(0, 30, 0), alvo + d * 10.0, 58.0)
		await espera(1.6)
		await foto("%02d_%s" % [i + 4, String(r["bioma"])])
	# 4. câmera do jogo saindo pelo portão do Bosque Alto
	main.camera_foto = false
	main.camera_cena = false
	ir(dir * 30.0)
	await espera(1.5)
	await foto("12_camera_do_jogo_portao")
	ir(dir * 60.0)
	await espera(1.5)
	await foto("13_camera_do_jogo_trilha")
	get_tree().quit()
