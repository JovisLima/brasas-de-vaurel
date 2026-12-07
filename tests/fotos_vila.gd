## Fotos da vila (casas, bancas e praça): visão do alto, praça, fileira de casas e bancas. Uso: -- <pasta>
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
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	p.visible = false
	cam(Vector3(26, 30, 26), Vector3(0, 0, 0), 50.0)
	await espera(1.5)
	await foto("vila_01_do_alto")
	cam(Vector3(0, 7, 13), Vector3(0, 0.5, 0), 55.0)
	await espera(1.0)
	await foto("vila_02_praca")
	var casas: Array = main.vila_arte.casas
	var k := 0
	for c in casas:
		var pos: Vector3 = c["pos"]
		var fora := Vector3(-pos.x, 0, -pos.z).normalized()
		cam(pos + fora * 9.0 + Vector3(0, 4.5, 0) + Vector3(-fora.z, 0, fora.x) * 3.0, pos + Vector3(0, 1.5, 0), 55.0)
		await espera(0.6)
		await foto("vila_03_%s_%d" % [String(c["tipo"]), k])
		k += 1
	get_tree().quit()
