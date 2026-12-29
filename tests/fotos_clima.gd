## Fotos do clima mudando o mapa (clima_mapa.gd): neve, enxofre e chuva nos mesmos lugares e câmeras.
## Precisa de tela ou xvfb: godot --path . --resolution 1600x900 res://tests/fotos_clima.tscn -- <pasta>
## CLIMA=nevasca,chuva_cinzas,chuva,normal escolhe os tempos; PARTE=vila,lago,mar,campo,bosque,ceu escolhe os lugares
## (ceu = a vila com o céu do clima atrás, como no modo foto, de dia e de noite; céu sozinho: tests/fotos_ceu.tscn);
## QUALIDADE=alta|media|baixa.
extends "res://tests/fotos_estilo2.gd"


## Sem placa de vídeo cada quadro leva segundos: conta quadros, não tempo.
func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func foto(nome: String) -> void:
	await super.foto(nome)
	print("   aos %d s, %d desenhos, %d mil triângulos" % [Time.get_ticks_msec() / 1000,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])


func _run() -> void:
	var p = main.player
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true  # até a primeira foto não precisa desenhar o mapa
	await quadros(2)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await quadros(2)
	main.begin_season()
	main.menu.close()
	await quadros(2)
	main.hud.show_message("", 0.01)
	var q := OS.get_environment("QUALIDADE")
	Game.settings["qualidade"] = q if q != "" else "alta"
	load("res://scripts/qualidade.gd").aplicar(main)
	main.teste_dev.imortal = true
	main.is_night = false
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var tempos := OS.get_environment("CLIMA")
	for t in (tempos if tempos != "" else "normal,nevasca,chuva_cinzas,chuva").split(","):
		main.phase_left = main.duracao_dia() * 0.6
		main.tempo.definir("" if t == "normal" else t)
		main.clima.pular()
		await quadros(2)
		_fogo_no_auge()
		get_viewport().disable_3d = false
		await _lugares(t)
	get_tree().quit()


## VIDEO=60 grava tantos quadros seguidos (rodar com --fixed-fps 20 e montar com ffmpeg).
func _filmar(nome: String) -> void:
	for i in int(OS.get_environment("VIDEO")):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(pasta.path_join("v_%s_%03d.jpg" % [nome, i]), 0.92)


## O fogo da vila já crescido, sem esperar segundos de jogo.
func _fogo_no_auge() -> void:
	for q in main.incendios.vila:
		q["idade"] = 9.0


## Deixa o mundo andar sem desenhar o 3D: a fumaça sobe e a chuva e a cinza se espalham.
func _passar() -> void:
	get_viewport().disable_3d = true
	await quadros(int(OS.get_environment("PASSAR")) if OS.has_environment("PASSAR") else 40)
	get_viewport().disable_3d = false
	await quadros(2)


func _lugares(t: String) -> void:
	var p = main.player
	var h0: float = main.altura(Vector3.ZERO)
	if _quer("vila"):
		p.global_position = Vector3(0, h0 + 0.5, 6)
		cam(Vector3(0, h0 + 40.0, 34.0), Vector3(0, h0, 2.0), 50.0)
		await quadros(4)
		await foto(t + "_1_vila_alto")
		var alvo: Vector3 = Vector3(9, h0, 9)
		if not main.incendios.vila.is_empty():
			alvo = main.incendios.vila[-1]["pos"]
		cam(alvo + Vector3(0, 13, 15), alvo + Vector3(0, 2.5, 0), 50.0)
		await _passar()
		await foto(t + "_2_vila_perto")
		await _filmar(t + "_vila")
	if _quer("ceu"):
		p.global_position = Vector3(0, h0 + 0.5, 12)
		for noite in [false, true]:
			main.is_night = noite
			main.ceu_pintado.pular(main.tempo.codigo())
			main._update_lighting(3.0)
			cam(Vector3(4.0, h0 + 3.0, 30.0), Vector3(0, h0 + 9.0, 0), 60.0)
			await quadros(3)
			await foto(t + ("_6_ceu_noite" if noite else "_6_ceu_dia"))
		main.is_night = false
	if _quer("lago"):
		var l: Array = main.lagos[2]
		var c := Vector3(l[0].x, main.relevo.nivel_lago(2), l[0].z)
		var fora := c + Vector3(0, 0, float(l[1]) + 2.0)
		p.global_position = _no_chao(fora) + Vector3(0, 0.3, 0)
		cam(c + Vector3(0, 11.0, 10.5), c, 50.0)
		await quadros(3)
		await foto(t + "_3_lago")
	if _quer("mar"):
		# primeira praia achada andando do centro de uma região para fora
		for k in 72:
			var a := TAU * k / 72.0
			var d := 120.0
			while d < 420.0 and not main.relevo.no_mar(Vector3(cos(a), 0, sin(a)) * d, 1.0):
				d += 2.0
			var b := _no_chao(Vector3(cos(a), 0, sin(a)) * (d - 3.0))
			if d < 420.0 and main.relevo.inclinacao(b) < 0.4 and b.y > -16.5 and main.relevo.no_mar(b.normalized() * (d + 20.0)):
				p.global_position = b + Vector3(0, 0.4, 0)
				main.peixes._achar_mar(main.peixes.cardumes[-1], b)
				var m := Vector3(cos(a), 0, sin(a))
				cam(b - m * 5.0 + Vector3(0, 8.0, 0), b + m * 8.0, 50.0)
				await quadros(4)
				await foto(t + "_4_mar")
				# os peixes do mar de perto, já com o gelo fechado em volta
				var cd: Dictionary = main.peixes.cardumes[-1]
				cd["gelo"] = main.clima.gelo
				var pc := Vector3(cd["centro"].x, cd["nivel"], cd["centro"].z)
				cam(pc - m * 6.0 + Vector3(0, 8.0, 0), pc, 50.0)
				await quadros(4)
				await foto(t + "_4_mar_peixes")
				break
	for par in [["campo", "campina"], ["bosque", "bosque"], ["canion", "canion"]]:
		if not _quer(par[0]):
			continue
		for r in main.regioes:
			if String(r["bioma"]) == par[1]:
				var alvo := _no_chao(r["centro"] + Vector3(12, 0, 8))
				if t == "chuva_cinzas":
					for f in main.incendios.mato:
						if Util.flat_dist(f["pos"], r["centro"]) < 50.0:
							alvo = f["pos"] + Vector3(0, 0, 5)
							break
				p.global_position = alvo + Vector3(0, 0.3, 0)
				cam(alvo + main.CAMERA_OFFSET * 1.1, alvo + Vector3(0, 0.6, 0), 50.0)
				await quadros(3)
				await _passar()
				await foto(t + "_5_" + par[0])
				await _filmar(t + "_" + par[0])
				break
