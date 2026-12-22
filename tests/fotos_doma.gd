## Fotos do minigame de domar: equilíbrio, puxão e empinada, com o painel na tela.
## godot --path . --rendering-driver opengl3 --fixed-fps 30 res://tests/fotos_doma.tscn -- <pasta> [especie ...]
extends "res://tests/revisao_montaria.gd"

const PilotoDoma = preload("res://tests/piloto_doma.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var especies: Array = Array(args.slice(1)) if args.size() > 1 else ["corcel", "brasalisco"]
	DirAccess.make_dir_recursive_absolute(pasta)
	await espera(0.5)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	main.hud.show_message("")
	for esp in especies:
		var b = main.montarias.lista().filter(func(x): return x.especie == esp and x.selvagem())[0]
		var p = main.player
		p.global_position = b.global_position + Vector3(1.2, 0.5, 0)
		b.petiscos[1] = true
		await espera(1.5)
		p.global_position = b.global_position + Vector3(1.2, 0.5, 0)
		main.montarias.domar(p, b)
		PilotoDoma.jogar(main, b)
		var fez := {}
		while main.doma.bicho == b and fez.size() < 3:
			await get_tree().process_frame
			var d = main.doma
			if not fez.has("puxa") and d.lado != 0.0 and absf(d.equilibrio) > 0.2 and p.alto_sela > 0.1:
				fez["puxa"] = true
				await _foto(esp + "_puxa")
			elif not fez.has("empina") and d.altura_empinada() > 0.6:
				fez["empina"] = true
				await _foto(esp + "_empina")
			elif not fez.has("quase") and d.confianca > 0.7:
				fez["quase"] = true
				await _foto(esp + "_quase")
		while main.doma.ativa():
			await get_tree().process_frame
		await espera(0.4)
		await _foto(esp + "_fim")
		print("DOMA ", esp, " dono=", b.dono)
	print("FOTOS DOMA OK")
	get_tree().quit()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)
