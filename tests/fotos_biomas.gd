## Cara própria de cada bioma: Poço de Névoa (o anel de rochas), ruínas, círculos de pedras em pé,
## encostas e a trilha, na câmera do jogo e um pouco mais aberta. Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_biomas.tscn -- <pasta>
## BIOMA=gelo|charco|cinzas|canion|... (vírgulas) e PARTE=poco|ruina|circulo|encosta|trilha|canto|ponta|marco|mata|praia|destaque
## filtram; vazio = tudo.
extends "res://tests/fotos_estilo2.gd"


func _bioma_quer(b: String) -> bool:
	var e := OS.get_environment("BIOMA")
	return e == "" or b in e.split(",")


## Encosta íngreme mais perto do centro da região (onde nascem os rochedos do bioma).
func _encosta(r: Dictionary) -> Vector3:
	for raio in range(24, 100, 4):
		for k in 24:
			var a := TAU * k / 24.0
			var p: Vector3 = r["centro"] + Vector3(cos(a), 0, sin(a)) * raio
			var pl = main.plateau_at(p)
			if pl != null and pl["bioma"] == r["bioma"] and main.relevo.inclinacao(p) > 0.45 and not main.em_lago(p, 3.0):
				return p
	return Vector3.INF


## A mata mais fechada da região (relevo.tufo), fora de lago, encosta e trilha.
func _mata(r: Dictionary) -> Vector3:
	var melhor := Vector3.INF
	var nota := -1.0
	for raio in range(30, 110, 6):
		for k in 24:
			var a := TAU * k / 24.0
			var p: Vector3 = r["centro"] + Vector3(cos(a), 0, sin(a)) * raio
			var pl = main.plateau_at(p)
			if pl == null or pl["bioma"] != r["bioma"] or main.em_lago(p, 6.0) or main.relevo.inclinacao(p) > 0.25 or main.dist_trilha(p) < 9.0:
				continue
			if main.relevo.tufo(p) > nota:
				nota = main.relevo.tufo(p)
				melhor = p
	return melhor


## Um ponto de praia (areia de lado a lado), o primeiro que a grade achar.
func _praia() -> Vector3:
	for raio in range(120, 600, 8):
		for k in 90:
			var a := TAU * k / 90.0
			var p := Vector3(cos(a), 0, sin(a)) * raio
			if main.plateau_at(p) != null and main.relevo.areia(p) > 0.6 and main.dist_trilha(p) > 8.0 and main.relevo.areia(p + Vector3(5, 0, 0)) > 0.4 and main.relevo.areia(p - Vector3(5, 0, 0)) > 0.4:
				return p
	return Vector3.INF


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
	main.phase_left = main.duracao_dia() * 0.5
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	if _quer("praia"):
		var pr := _praia()
		if pr != Vector3.INF:
			await _jogo_em(_no_chao(pr), "praia", 1.2)
	if _quer("destaque"):
		# uma foto de cada peça de Cantos.DESTAQUES
		var vistos := {}
		for d in main.cantos.destaques:
			if _bioma_quer(d[1]) and not vistos.has(d[2]):
				vistos[d[2]] = true
				await _jogo_em(_no_chao(d[0]) + Vector3(0, 0, 3.5), "destaque_%s" % d[2], 0.95)
		print("DESTAQUES ", main.cantos.destaques.size(), " ", vistos.keys())
	for r in main.regioes:
		var b := String(r["bioma"])
		if not _bioma_quer(b):
			continue
		var c: Vector3 = _no_chao(r["centro"])
		if _quer("poco"):
			p.global_position = c + Vector3(3, 0.3, 12)
			await espera(1.4)
			cam(c + Vector3(0, 17.0, 21.0), c + Vector3(0, 1.0, 1.0), 50.0)
			await espera(0.9)
			await foto("%s_1_poco" % b)
		if _quer("ruina") and main.ruinas.ruinas.has(b):
			await _jogo_em(_no_chao(main.ruinas.centro_de(b)), "%s_2_ruina" % b, 1.15)
		if _quer("circulo") and main.exploracao != null:
			for id in main.exploracao.terras:
				for ac in main.exploracao.terras[id].get("acampamentos", []):
					if String(ac.get("tipo", "")) == "circulo" and id == b:
						await _jogo_em(_no_chao(ac["pos"]), "%s_3_circulo" % b, 1.15)
						break
		if _quer("mata"):
			var ma := _mata(r)
			if ma != Vector3.INF:
				await _jogo_em(_no_chao(ma), "%s_6_mata" % b, 1.35)
				print("PESO %s desenhos=%d triangulos=%d" % [b, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		if _quer("encosta"):
			var e := _encosta(r)
			if e != Vector3.INF:
				await _jogo_em(_no_chao(e), "%s_4_encosta" % b, 1.5)
		if _quer("canto") and main.cantos != null:
			# o canto mais perto do centro da região, na câmera do jogo, e um geral de cima
			var melhor = null
			for ct in main.cantos.cantos:
				if ct[2] == b and (melhor == null or c.distance_to(ct[0]) < c.distance_to(melhor[0])):
					melhor = ct
			if melhor != null:
				await _jogo_em(_no_chao(melhor[0]) + Vector3(0, 0, 3.0), "%s_6_canto" % b)
				cam(_no_chao(melhor[0]) + Vector3(0, 38, 34), _no_chao(melhor[0]), 50.0)
				await espera(0.9)
				await foto("%s_6_canto_alto" % b)
		if _quer("ponta"):
			for t in main.relevo._trilhas:
				if t.get("ramal", false) and main.plateau_at(t["ate"]) != null and main.plateau_at(t["ate"])["bioma"] == b:
					var q: Array = main.relevo.ponto_trilha(t, float(t["comp"]) - 9.0)
					await _jogo_em(_no_chao(q[0]), "%s_7_ponta" % b, 1.3)
					break
		if _quer("marco") and main.marcos != null and main.marcos.marcos.has(b):
			var mp: Vector3 = main.marcos.marcos[b]["pos"]
			var fr: Vector3 = (main.marcos.marcos[b]["no"] as Node3D).global_transform.basis.z
			var alto: float = main.marcos.MARCOS[b]["altura"]
			p.global_position = _no_chao(mp + fr * (float(main.marcos.MARCOS[b]["raio"]) + 4.0)) + Vector3(0, 0.3, 0)
			await espera(1.4)
			var olho := _no_chao(mp + fr * alto * 2.0) + Vector3(0, alto * 0.75, 0)
			cam(olho, mp + Vector3(0, alto * 0.42, 0), 50.0)
			await espera(0.9)
			await foto("%s_8_marco" % b)
		if _quer("trilha"):
			for t in main.relevo._trilhas:
				var pts: PackedVector2Array = t.get("pts", PackedVector2Array())
				var achou := false
				for f in [0.8, 0.7, 0.9, 0.6, 0.5, 0.3]:
					if pts.size() < 4:
						break
					var q := Vector3(pts[int(pts.size() * f)].x, 0, pts[int(pts.size() * f)].y)
					var pl = main.plateau_at(q)
					if pl != null and pl["bioma"] == b and not main.relevo.no_mar(q, 6.0):
						await _jogo_em(_no_chao(q), "%s_5_trilha" % b, 1.3)
						achou = true
						break
				if achou:
					break
	get_tree().quit()
