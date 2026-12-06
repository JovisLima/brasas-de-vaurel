## Fotos dos modelos 3D novos (ponte, portão, torre de vigia, Sino-Brasa, casa dupla) e de cada nível. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_modelos.tscn -- <pasta> [antes|depois] -- <pasta de saída>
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



var prefixo := "depois"


func cam(de: Vector3, olha: Vector3) -> void:
	main.camera.global_position = de
	main.camera.look_at(olha)


func _run() -> void:
	if OS.get_cmdline_user_args().has("antes"):
		prefixo = "antes"
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.hud.visible = false
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.35
	main.camera_cena = true
	main.camera_foto = true
	# saída do portão com a ponte
	var r: Dictionary = main.regioes[0]
	var dir: Vector3 = r["dir"]
	var lado := Vector3(-dir.z, 0, dir.x)
	var meio: Vector3 = dir * (main.MURO_RAIO + 8.0)
	p.global_position = dir * (main.MURO_RAIO + 12.0) + Vector3(0, 1, 0)
	cam(meio + dir * 14.0 + lado * 9.0 + Vector3(0, 8.0, 0), meio + Vector3(0, 0.5, 0))
	await espera(1.0)
	await foto("%s_1_ponte" % prefixo)
	cam(Vector3(0, 70, 0) + dir * 45.0 + lado * 30.0, Vector3.ZERO)
	await espera(0.6)
	await foto("%s_2_vila_do_alto" % prefixo)
	# o mesmo portão com duas torres por dentro, nos três níveis
	var dentro: Vector3 = dir * (main.MURO_RAIO - 4.5)
	p.global_position = dir * (main.MURO_RAIO - 9.0) + Vector3(0, 1, 0)
	main.try_build("torre", dentro - lado * 6.5, -dir, null, true)
	main.try_build("torre", dentro + lado * 6.5, -dir, null, true)
	for n in [1, 2, 3]:
		main._set_muralha(n)
		main.set_torres(n)
		cam(dir * (main.MURO_RAIO - 15.0) + lado * 7.0 + Vector3(0, 8, 0), dir * main.MURO_RAIO + Vector3(0, 1.8, 0))
		await espera(0.8)
		await foto("%s_3_portao_torres_nivel%d" % [prefixo, n])
	cam(dir * (main.MURO_RAIO + 11.0) + lado * 6.0 + Vector3(0, 4, 0), dir * main.MURO_RAIO + Vector3(0, 2.2, 0))
	await espera(0.6)
	await foto("%s_4_portao_de_fora_nivel3" % prefixo)
	# Sino-Brasa nos níveis e reforjado
	var b = main.bell
	p.global_position = Vector3(3, 1, 7)
	for n in [1, 2, 3]:
		b.level = n
		if b.has_method("mostrar_nivel"):
			b.mostrar_nivel()
		cam(Vector3(5, 6, 11), Vector3(0, 2.4, 0))
		await espera(0.8)
		await foto("%s_5_sino_nivel%d" % [prefixo, n])
	Game.fragments = 4
	b.reforge()
	await espera(0.6)
	await foto("%s_6_sino_reforjado" % prefixo)
	# casa dupla no terreno das casas
	if main.casas.MODELOS.has("casa_dupla"):
		Game.add("madeira", 100)
		Game.add("pedra", 100)
		Game.add("sal", 20)
		var cp := Vector3(-9, 0, 25)
		main.casas.executar(1, "casa", ["casa_dupla", cp, 0.4])
		p.global_position = cp + Vector3(2, 1, 6)
		cam(cp + Vector3(6, 7, 11), cp + Vector3(0, 1.5, 0))
		await espera(0.8)
		await foto("%s_7_casa_dupla" % prefixo)
	# rochas de penhasco: no cânion, na pedreira e na beira do mapa
	var n_foto := 8
	for bioma in ["canion", "pedreira", "gelo"]:
		for rg in main.regioes:
			if rg["bioma"] == bioma:
				var c: Vector3 = rg["centro"]
				var fora: Vector3 = Vector3(c.x, 0, c.z).normalized()
				var ld := Vector3(-fora.z, 0, fora.x)
				p.global_position = c + fora * 30.0 + Vector3(0, 1, 0)
				cam(c + fora * 22.0 + ld * 10.0 + Vector3(0, 12, 0), c + fora * 45.0)
				await espera(1.0)
				await foto("%s_%d_rochas_%s" % [prefixo, n_foto, bioma])
				n_foto += 1
				break
	var borda: Vector3 = main.regioes[1]["dir"]
	p.global_position = borda * (main.MAPA_RAIO - 25.0) + Vector3(0, 1, 0)
	cam(borda * (main.MAPA_RAIO - 40.0) + Vector3(0, 14, 0), borda * main.MAPA_RAIO)
	await espera(1.0)
	await foto("%s_%d_rochas_beira_do_mapa" % [prefixo, n_foto])
	get_tree().quit()
