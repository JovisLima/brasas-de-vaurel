## Segunda auditoria do estilo pictórico: as mesmas câmeras antes e depois de cada ajuste (vila e praça,
## beiras das trilhas, regiões, acampamentos, pesca, arena e noite). Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_estilo2.tscn -- <pasta>
## PARTE=vila|trilhas|regioes|pontos|noite (vírgulas) tira só essas partes; vazio = todas.
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


func _no_chao(p: Vector3) -> Vector3:
	return Vector3(p.x, main.altura(p), p.z)


func _quer(parte: String) -> bool:
	var e := OS.get_environment("PARTE")
	return e == "" or parte in e.split(",")


func _jogo_em(alvo: Vector3, nome: String, perto := 1.0) -> void:
	var p = main.player
	p.global_position = alvo + Vector3(0, 0.3, 0)
	await espera(1.4)
	cam(alvo + main.CAMERA_OFFSET * perto, alvo + Vector3(0, 0.6, 0), 50.0)
	await espera(0.9)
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
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	await espera(1.5)
	var h0: float = main.altura(Vector3.ZERO)
	if _quer("vila"):
		# câmera do jogo com a HUD, como o jogador vê ao começar
		await foto("01_vila_hud")
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	if _quer("vila"):
		cam(Vector3(0, h0 + 62.0, 48.0), Vector3(0, h0, 4.0), 50.0)
		await espera(1.2)
		await foto("02_vila_alto")
		for i in 4:
			var a := PI * 0.25 + PI * 0.5 * i
			await _jogo_em(_no_chao(Vector3(cos(a), 0, sin(a)) * 21.0), "03_vila_canto_%d" % i)
		cam(Vector3(7.0, h0 + 4.0, 13.0), Vector3(0, h0 + 1.5, 0), 50.0)
		await espera(1.0)
		await foto("04_praca_perto")
	if _quer("trilhas") and main.relevo != null:
		# beiras das trilhas: as 4 estradas da vila e 3 ramais, no meio do caminho
		var k := 0
		var ramais := 0
		for t in main.relevo._trilhas:
			var pts: PackedVector2Array = t.get("pts", PackedVector2Array())
			if pts.size() < 4:
				continue
			if t.get("ramal", false):
				ramais += 1
				if ramais > 3:
					continue
			# primeiro ponto a partir do meio que esteja em terra firme (as estradas cruzam vaus)
			var alvo := Vector3.INF
			for f in [0.4, 0.3, 0.5, 0.25, 0.6, 0.7]:
				var q := pts[int(pts.size() * f)]
				var c := Vector3(q.x, 0, q.y)
				if not main.relevo.no_mar(c, 6.0) and not main.em_lago(c, 4.0) and Vector2(q.x, q.y).length() > 70.0:
					alvo = _no_chao(c)
					break
			if alvo == Vector3.INF:
				continue
			k += 1
			var bio: String = main.bioma_em(alvo) if main.has_method("bioma_em") else ""
			await _jogo_em(alvo, "05_trilha_%02d_%s%s" % [k, "ramal" if t.get("ramal", false) else "estrada", "_" + bio if bio != "" else ""])
	if _quer("regioes"):
		var feitos := {}
		for r in main.regioes:
			var b := String(r["bioma"])
			if feitos.has(b):
				continue
			feitos[b] = true
			await _jogo_em(_no_chao(r["centro"]) + Vector3(12, 0, 8), "06_regiao_%s" % b, 1.15)
	if _quer("pontos"):
		var n_acp := 0
		if main.exploracao != null:
			for id in main.exploracao.terras:
				for ac in main.exploracao.terras[id].get("acampamentos", []):
					if n_acp >= 3:
						break
					var pa := _no_chao(ac["pos"])
					p.global_position = pa + Vector3(14, 0.3, 0)
					await espera(1.4)
					cam(pa + Vector3(9.0, 7.0, 11.0), pa + Vector3(0, 0.8, 0), 50.0)
					await espera(0.9)
					n_acp += 1
					await foto("07_acampamento_%d_%s" % [n_acp, String(ac.get("tipo", ""))])
			for id in main.exploracao.terras:
				var d: Dictionary = main.exploracao.terras[id]
				if d.has("arena"):
					var ar: Vector3 = d["arena"]
					p.global_position = ar + Vector3(6, 0.5, 6)
					await espera(1.4)
					cam(ar + Vector3(16, 14, 18), ar, 50.0)
					await espera(0.9)
					await foto("08_arena_%s" % id)
					break
		if main.pesca != null and not main.pesca.pontos.is_empty():
			var pp: Node3D = main.pesca.pontos[0]
			p.global_position = pp.global_position + Vector3(3, 0.3, 3)
			await espera(1.4)
			olhar(pp, 6.0, 3.0, 0.6)
			await espera(0.8)
			await foto("09_pesca")
	if _quer("noite"):
		p.global_position = Vector3(0, h0 + 0.5, 6)
		main.is_night = true
		main.teste_dev._chamar("carapacu")
		await espera(2.0)
		for i in 5:
			main._spawn_enemy(false)
		await espera(6.0)
		cam(Vector3(0, h0, 6) + main.CAMERA_OFFSET, Vector3(0, h0 + 0.6, 6), 50.0)
		await espera(1.0)
		await foto("10_noite_vila")
		cam(Vector3(0, h0 + 30.0, 70.0), Vector3(0, h0 + 10.0, -60.0), 55.0)
		await espera(1.0)
		await foto("11_noite_horizonte")
	get_tree().quit()
