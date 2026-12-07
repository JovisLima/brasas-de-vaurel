## Fotos rápidas do mar: mapa de cima e vista da costa com a câmera do jogo. Uso: -- <pasta>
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
	# costa: anda do Sino para fora até achar água
	var dir := Vector3(1, 0, 0.35).normalized()
	var pos := Vector3.ZERO
	for i in 400:
		pos = dir * (60.0 + i)
		if main.altura(pos) < main.RelevoScript.MAR_NIVEL - 1.0:
			break
	var terra := pos - dir * 14.0
	p.global_position = Vector3(terra.x, main.altura(terra) + 0.2, terra.z)
	p.rotation.y = atan2(dir.x, dir.z)
	await espera(2.0)
	await foto("mar_camera_do_jogo")
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	cam(terra - dir * 10.0 + Vector3(0, 14, 0), pos + dir * 40.0, 60.0)
	await espera(1.0)
	await foto("mar_vista_da_costa")
	var pontes_v: Array = main.find_children("PonteVau", "", true, false)
	if not pontes_v.is_empty():
		var pv: Node3D = pontes_v[0]
		var f := -Vector3(pv.global_position.x, 0, pv.global_position.z).normalized()
		var l := Vector3(-f.z, 0, f.x)
		cam(pv.global_position + l * 22.0 - f * 6.0 + Vector3(0, 12.0, 0), pv.global_position + Vector3(0, 2.5, 0), 55.0)
		await espera(1.0)
		await foto("mar_ponte_do_vau")
	main.env.fog_enabled = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	var c: Camera3D = main.camera
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = main.MAPA_RAIO * 2.17
	c.far = 3000.0
	c.global_position = Vector3(0, 800, 0.01)
	c.look_at(Vector3.ZERO, Vector3(0, 0, -1))
	await espera(1.0)
	await foto("mar_mapa_de_cima")
	get_tree().quit()
