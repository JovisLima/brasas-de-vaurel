## Só o mapa de cima (ortográfico), com os acampamentos marcados no console. Uso: -- <pasta>
extends "res://tests/fotos_terras.gd"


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
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	main.env.fog_enabled = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	var c: Camera3D = main.camera
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = main.MAPA_RAIO * 2.17
	c.far = 3000.0
	c.global_position = Vector3(0, 900, 0.01)
	c.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	await espera(3.0)
	await foto("mapa_de_cima")
	# um acampamento de cada tipo, de perto, com a câmera inclinada
	c.projection = Camera3D.PROJECTION_PERSPECTIVE
	main.env.fog_enabled = true
	var vistos := {}
	for id in main.exploracao.terras:
		for camp in main.exploracao.terras[id]["acampamentos"]:
			var tipo: String = camp["tipo"]
			if vistos.has(tipo):
				continue
			vistos[tipo] = true
			var pos: Vector3 = camp["pos"]
			pos.y = main.altura(pos)
			var de := pos + Vector3(14.0, 11.0, 14.0)
			de.y = maxf(de.y, main.altura(de) + 6.0)
			main.player.global_position = pos + Vector3(30, 0, 30)
			cam(de, pos + Vector3(0, 1.0, 0), 55.0)
			await espera(2.0)
			cam(de, pos + Vector3(0, 1.0, 0), 55.0)
			await foto("acampamento_%s" % tipo)
	# uma praia vista da areia
	var fotos_praia := 0
	var ultima := -1000
	for k in 720:
		if fotos_praia >= 2:
			break
		if k - ultima < 200:
			continue
		var a := TAU * k / 720.0
		for d in range(170, int(main.MAPA_RAIO) - 30, 4):
			var q := Vector3(cos(a), 0, sin(a)) * d
			if main.relevo.areia(q) > 0.8 and absf(main.altura(q) - main.RelevoScript.MAR_NIVEL) < 1.0:
				var dir := Vector3(cos(a), 0, sin(a))
				var de2 := q - dir * 22.0
				de2.y = main.altura(de2) + 5.0
				main.player.global_position = q - dir * 10.0 + Vector3(0, main.altura(q - dir * 10.0) + 0.2, 0)
				cam(de2, q + dir * 20.0 + Vector3(0, main.RelevoScript.MAR_NIVEL, 0), 60.0)
				await espera(2.0)
				cam(de2, q + dir * 20.0 + Vector3(0, main.RelevoScript.MAR_NIVEL, 0), 60.0)
				await foto("praia_%d" % k)
				fotos_praia += 1
				ultima = k
				break
	get_tree().quit()
