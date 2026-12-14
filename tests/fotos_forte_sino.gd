## Fotos do acampamento-forte da Terra do Sino (Ruína do Sino Velho): visão do jogo com HUD, de cima,
## portal, forja, fogueira e à noite. Semente fixa, para comparar antes e depois.
## godot --path . --rendering-driver vulkan --resolution 1600x900 res://tests/fotos_forte_sino.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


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
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	var forte: Dictionary = {}
	var raiz: Node3D = null
	for id in main.exploracao.terras:
		for c in main.exploracao.terras[id]["acampamentos"]:
			print("acampamento ", id, " ", c["tamanho"], " ", c["tipo"], " ", c["pos"])
			if id == "sino" and c["tipo"] == "forte" and forte.is_empty():
				forte = c
	if forte.is_empty():
		print("sem forte na Terra do Sino nesta semente")
		get_tree().quit()
		return
	var pos: Vector3 = forte["pos"]
	pos.y = main.altura(pos)
	for n in main.get_children():
		if n is Node3D and n.has_meta("acampamento") and Util.flat_dist(n.global_position, pos) < 1.0:
			raiz = n
	var giro := raiz.rotation.y if raiz != null else 0.0
	# 1. como no jogo: jogador no meio do acampamento, câmera e HUD normais
	p.global_position = pos + Vector3(1.5, 0, 2.5).rotated(Vector3.UP, giro)
	p.global_position.y = main.altura(p.global_position) + 0.3
	await espera(2.5)
	await foto("1_jogo_com_hud")
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	# daqui em diante, sem os guardas (para ver o acampamento): param e somem do quadro
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, pos) < 30.0:
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.global_position.y -= 200.0
	var frente := Vector3(1, 0, 0).rotated(Vector3.UP, giro)  # direção do portal
	var lado := Vector3(0, 0, 1).rotated(Vector3.UP, giro)
	# 2. de cima, de dentro para o portal (como a arte de referência)
	var de := pos - frente * 26.0 + Vector3(0, 30, 0)
	cam(de, pos + frente * 2.0, 50.0)
	await espera(1.5)
	await foto("2_de_cima")
	# 3. portal visto de fora
	cam(pos + frente * 24.0 + lado * 6.0 + Vector3(0, 7, 0), pos + frente * 10.0 + Vector3(0, 2.5, 0), 50.0)
	await espera(1.0)
	await foto("3_portal_de_fora")
	# 4. forja e tendas, de dentro
	var af := Vector3(cos(1.65), 0, sin(1.65))
	var dir_forja := Vector3(af.x, 0, af.z).rotated(Vector3.UP, giro)
	cam(pos + Vector3(0, 6, 0) - dir_forja * 2.0, pos + dir_forja * 8.0 + Vector3(0, 0.8, 0), 55.0)
	await espera(1.0)
	await foto("4_forja")
	# 5. fogueira de perto (jogador e pet perto do portão, fora do quadro)
	p.global_position = pos + frente * 7.0
	p.global_position.y = main.altura(p.global_position) + 0.3
	await espera(1.5)
	cam(pos + frente * 5.0 + lado * 2.0 + Vector3(0, 3.2, 0), pos + Vector3(0, 0.6, 0), 50.0)
	await espera(1.0)
	await foto("5_fogueira")
	# 6. de cima, do outro lado (brecha dos fundos e ruínas de fora)
	cam(pos + frente * 30.0 + lado * 10.0 + Vector3(0, 26, 0), pos - frente * 3.0, 50.0)
	await espera(1.0)
	await foto("6_fundos_e_ruinas")
	# 7. à noite: braseiros, lanternas e fogueira
	main.is_night = true
	main.phase_left = main.NIGHT_LENGTH * 0.5
	await espera(3.0)
	cam(de, pos + frente * 2.0, 50.0)
	await espera(1.0)
	await foto("7_noite")
	get_tree().quit()
