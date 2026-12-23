## O destaque do que abre portais e locais, na câmera do jogo, de dia e de noite. Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_destaques.tscn -- <pasta>
## PARTE=pilar|peca|portal|ruina|cais|pedra|santuario|fenda|longe|aceso (vírgulas); HORA=dia|noite; SEM=1 = sem destaque.
extends "res://tests/fotos_estilo2.gd"


func _tira(alvo: Node3D, nome: String, afasta := Vector3(-2.6, 0, 1.6), perto := 0.8) -> void:
	var p = main.player
	p.global_position = _no_chao(alvo.global_position + afasta) + Vector3(0, 0.3, 0)
	await espera(2.2)
	var c: Vector3 = alvo.global_position
	cam(c + main.CAMERA_OFFSET * perto, c + Vector3(0, 0.6, 0), 50.0)
	main._atualizar_placas()
	await espera(0.8)
	await foto(nome)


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
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	if OS.get_environment("SEM") != "":
		main.destaques.itens.clear()
	var ex = main.exploracao
	var horas := OS.get_environment("HORA").split(",") if OS.get_environment("HORA") != "" else PackedStringArray(["dia", "noite"])
	for h in horas:
		main.is_night = h == "noite"
		main.phase_left = (main.NIGHT_LENGTH if h == "noite" else main.duracao_dia()) * 0.5
		await espera(2.0)
		for id in ex.terras:
			var d: Dictionary = ex.terras[id]
			if _quer("pilar"):
				await _tira(d["pilares"][0], "pilar_%s_%s" % [id, h])
			if _quer("longe"):
				await _tira(d["pilares"][1], "longe_%s_%s" % [id, h], Vector3(-9, 0, 5), 1.35)
			if _quer("peca"):
				await _tira(d["pecas"][1], "peca_%s_%s" % [id, h])
			if _quer("portal"):
				await _tira(d["portal"], "portal_%s_%s" % [id, h], Vector3(-6, 0, 5), 1.2)
		if _quer("ruina"):
			for id in main.ruinas.ruinas:
				await _tira(main.ruinas.ruinas[id]["relicario"], "ruina_%s_%s" % [id, h], Vector3(-3, 0, 4), 1.15)
		if _quer("cais") or _quer("pedra"):
			for id in main.travessia.ilhas:
				var il: Dictionary = main.travessia.ilhas[id]
				if _quer("cais"):
					await _tira(il["cais_c"], "cais_%s_%s" % [id, h], il["cais_c"].get_meta("terra") * 4.0, 1.1)
				if _quer("pedra") and il.has("portal_ilha"):
					await _tira(il["portal_ilha"], "pedra_%s_%s" % [id, h], Vector3(-3.4, 0, 2.4), 0.9)
		if _quer("santuario"):
			for i in ex.ilhotas:
				if i["no"] != null:
					await _tira(i["no"], "santuario_%s" % h, Vector3(-3.6, 0, 2.4), 0.95)
					break
		if _quer("fenda"):
			if not main.masmorra.aberta():
				main.masmorra.abrir()
			await _tira(main.masmorra.entrada, "fenda_%s" % h, Vector3(-4, 0, 3), 1.0)
	if _quer("jogo"):
		# como o jogador vê: câmera e HUD do jogo, com o nome aparecendo de longe
		main.camera_foto = false
		main.camera_cena = false
		main.hud.visible = true
		for d in [3.4, 7.5]:
			p.global_position = _no_chao(ex.terras["bosque"]["pilares"][0].global_position + Vector3(-d, 0, 1.5)) + Vector3(0, 0.3, 0)
			await espera(3.0)
			await foto("jogo_%d" % int(d))
		main.camera_foto = true
		main.camera_cena = true
		main.hud.visible = false
	if _quer("aceso"):
		Game.unlocks["pilar:sino:0"] = true
		Game.unlocks["peca:sino:0"] = true
		await _tira(ex.terras["sino"]["pilares"][0], "aceso_pilar")
		await _tira(ex.terras["sino"]["portal"], "aceso_portal", Vector3(-6, 0, 5), 1.2)
	get_tree().quit()
