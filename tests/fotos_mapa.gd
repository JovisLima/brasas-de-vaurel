## Fotos do mapa contínuo: vista do alto e um passeio por cada bioma. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_mapa.tscn -- <pasta de saída>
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


func ir(pos: Vector3, s: float = 1.5) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


## Câmera solta, olhando de cima (o jogo para de mexer nela enquanto isso).
func do_alto(alvo: Vector3, altura: float, recuo: float) -> void:
	main.set_process(false)
	main.camera.global_position = alvo + Vector3(0, altura, recuo)
	main.camera.look_at(alvo)
	main.camera.far = 2000.0
	main.camera.near = 2.0
	await espera(0.6)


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
	main.hud.show_message("", 0.01)
	var fog: float = main.env.fog_density
	main.env.fog_density = 0.0004
	main.mist_node.visible = false
	var fog_alt: float = main.env.fog_height_density
	main.env.fog_height_density = 0.0
	main.sun.shadow_enabled = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	main.env.fog_enabled = false
	await do_alto(Vector3.ZERO, 560.0, 40.0)
	await foto("mapa_01_visao_geral")
	main.env.fog_enabled = true
	await do_alto(Vector3(0, 0, 10), 70.0, 55.0)
	await foto("mapa_02_vila_e_trilhas")
	main.set_process(true)
	main.env.fog_density = fog
	main.mist_node.visible = true
	main.env.fog_height_density = fog_alt
	main.sun.shadow_enabled = true
	main.nevoa_parede.visible = true
	main.nevoa_tampa.visible = true
	for i in main.regioes.size():
		var r: Dictionary = main.regioes[i]
		var dir: Vector3 = r["dir"]
		var lado := Vector3(-dir.z, 0, dir.x)
		var pos: Vector3 = r["centro"] - dir * 14.0 + lado * 8.0
		for k in 8:
			if not main.em_lago(pos, 2.0):
				break
			pos += lado * 4.0
		await ir(pos, 2.0)
		await foto("mapa_%02d_%s" % [i + 3, String(r["bioma"])])
	# pesca no lago da vila
	await ir(main.pesca.pontos[0].global_position, 1.5)
	await foto("mapa_11_lago_e_pesca")
	get_tree().quit()
