## Fotos do gesto de conjurar do Cetro de Brasa Negra (Especial "conjurar" e Suprema "conjurar_forte"), de lado e
## de cima: começo do acúmulo, meio, pico (o orbe sai) e recuperação. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/fotos_conjurar.tscn -- <pasta de saída>
## Não grava nada na conta do jogador (salvamentos próprios). Sem tremor de câmera.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var pasta := "user://"
var centro := Vector3.ZERO
var cam: Camera3D
var n := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(7)
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join("%02d_%s.png" % [n, nome]))
	print("foto: %02d_%s" % [n, nome])
	n += 1


func _camera(vista: String) -> void:
	var p = main.player
	var b: Vector3 = p.global_position
	if vista == "lado":
		# o jogador olha para +X; a mão da arma (direita) fica do lado +Z
		cam.global_position = b + Vector3(0.7, 1.25, 3.4)
		cam.look_at(b + Vector3(0.5, 1.15, 0), Vector3.UP)
	else:
		cam.global_position = b + Vector3(0.4, 4.6, 0.01)
		cam.look_at(b + Vector3(0.4, 1.0, 0), Vector3(1, 0, 0))
	cam.make_current()


func gesto(suprema: bool, vista: String) -> void:
	var p = main.player
	p.global_position = Vector3(centro.x, main.altura(centro) + 1.0, centro.z)
	p.velocity = Vector3.ZERO
	p.facing = Vector3(1, 0, 0)
	p.visual.rotation.y = Util.yaw_for(p.facing)
	await espera(1.2)
	_camera(vista)
	var nome := "conjurar_forte" if suprema else "conjurar"
	var c: Array = p.corpo.CONJURAR[nome]
	var pico: float = float(c[0]) + float(c[1])
	p.arma_cd = 0.0
	p.furia = Game.SUPREMA_GOLPES
	# tempo quase parado: o render por software é lento; cada foto põe o gesto no instante certo (golpe_t)
	Engine.time_scale = 0.001
	p.usar_arma(suprema)
	var rot := "suprema" if suprema else "especial"
	for par in [[0.08, "a_inicio"], [float(c[0]) * 0.6, "b_meio"], [pico, "c_pico"], [pico + float(c[2]) + float(c[3]) * 0.5, "d_recupera"]]:
		p.corpo.golpe_t = float(par[0])
		await get_tree().process_frame
		await get_tree().process_frame
		await foto("%s_%s_%s" % [rot, vista, par[1]])
	Engine.time_scale = 1.0
	await espera(2.5)


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	main.phase_left = 9999.0
	centro = Vector3(-8, 0, 104)
	centro.y = main.altura(centro)
	p.global_position = centro + Vector3(0, 1, 0)
	p.velocity = Vector3.ZERO
	p.weapon_id = "cetro_brasa_negra"
	p.apply_loadout()
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	await espera(6.0)
	print("corpo: ", p.corpo != null, " clipes: ", p.corpo.clipes if p.corpo != null else false)
	# argumento opcional depois da pasta: "especial", "suprema", "lado" ou "cima" para tirar só uma parte
	var so: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	for suprema in [false, true]:
		for vista in ["lado", "cima"]:
			if so != "" and not (so in [vista, "suprema" if suprema else "especial"]):
				continue
			await gesto(suprema, vista)
	get_tree().quit(0)
