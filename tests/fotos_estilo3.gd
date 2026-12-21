## Terceira auditoria do estilo pictórico (20/12): as câmeras da segunda (fotos_estilo2) só nos pontos
## que ainda destoavam: grama pontilhada, pinheiros em camadas e arbustos redondos, chão do Cânion,
## lanterna da praça, beira dos lagos e a faixa de névoa do horizonte à noite.
## godot --path . --resolution 1600x900 res://tests/fotos_estilo3.tscn -- <pasta>
## PARTE=vila|regioes|pesca|noite (vírgulas) tira só essas partes; vazio = todas.
extends "res://tests/fotos_estilo2.gd"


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
	await espera(1.5)
	var h0: float = main.altura(Vector3.ZERO)
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	if _quer("vila"):
		cam(Vector3(0, h0 + 62.0, 48.0), Vector3(0, h0, 4.0), 50.0)
		await espera(1.2)
		await foto("02_vila_alto")
		await _jogo_em(_no_chao(Vector3(cos(PI * 0.25), 0, sin(PI * 0.25)) * 21.0), "03_vila_canto_0")
		await _jogo_em(_no_chao(Vector3(cos(PI * 1.25), 0, sin(PI * 1.25)) * 21.0), "03_vila_canto_2")
		cam(Vector3(7.0, h0 + 4.0, 13.0), Vector3(0, h0 + 1.5, 0), 50.0)
		await espera(1.0)
		await foto("04_praca_perto")
	if _quer("regioes"):
		var feitos := {}
		for r in main.regioes:
			var b := String(r["bioma"])
			if feitos.has(b) or not (b in ["bosque", "campina", "canion", "pedreira"]):
				continue
			feitos[b] = true
			await _jogo_em(_no_chao(r["centro"]) + Vector3(12, 0, 8), "06_regiao_%s" % b, 1.15)
	if _quer("pesca") and main.pesca != null and not main.pesca.pontos.is_empty():
		var pp: Node3D = main.pesca.pontos[0]
		p.global_position = pp.global_position + Vector3(3, 0.3, 3)
		await espera(1.4)
		olhar(pp, 6.0, 3.0, 0.6)
		await espera(0.8)
		await foto("09_pesca")
	if _quer("noite"):
		p.global_position = Vector3(0, h0 + 0.5, 6)
		main.is_night = true
		await espera(7.0)
		cam(Vector3(0, h0 + 30.0, 70.0), Vector3(0, h0 + 10.0, -60.0), 55.0)
		await espera(1.0)
		await foto("11_noite_horizonte")
	get_tree().quit()
