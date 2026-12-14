## Fotos dos pedidos de 10 a 12/12: acampamento-santuário da Geleira e estrada de gelo, acampamento do
## Campo de Cinzas (kit acampss), lago da Ruína do Sino Velho (kit lagoa), vulcão, árvores e pedras novas,
## grama 3D, rampa do vau e a vitrine dos ofícios na criação de personagem.
## godot --path . --rendering-driver vulkan --resolution 1600x900 res://tests/fotos_pedidos.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


func _acampamento(terra: String, tipos: Array) -> Dictionary:
	for c in main.exploracao.terras[terra]["acampamentos"]:
		if c["tipo"] in tipos:
			return c
	return {}


func _sem_guardas(pos: Vector3) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, pos) < 40.0:
			e.process_mode = Node.PROCESS_MODE_DISABLED
			e.global_position.y -= 200.0


func _de_cima(pos: Vector3, nome: String, dist := 22.0, alto := 18.0, giro := 0.6) -> void:
	pos.y = main.altura(pos)
	var p = main.player
	p.global_position = pos + Vector3(30, 0, 0)
	p.global_position.y = main.altura(p.global_position) + 0.3
	_sem_guardas(pos)
	await espera(2.0)
	_sem_guardas(pos)
	cam(pos + Vector3(cos(giro), 0, sin(giro)) * dist + Vector3(0, alto, 0), pos + Vector3(0, 1.0, 0), 50.0)
	await espera(1.5)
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
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	# 1. santuário da Geleira
	var c := _acampamento("gelo", ["gelo"])
	if not c.is_empty():
		await _de_cima(c["pos"], "1_santuario_geleira")
	# 2. acampamento do Campo de Cinzas
	c = _acampamento("cinzas", ["forte"])
	if c.is_empty():
		c = _acampamento("cinzas", ["saqueadores"])
	if not c.is_empty():
		await _de_cima(c["pos"], "2_acampamento_cinzas", 24.0, 20.0)
		await _de_cima(c["pos"], "2b_acampamento_cinzas_perto", 12.0, 6.0, 2.2)
	# 3. lago da Ruína do Sino Velho
	var lagoa := main.find_child("LagoaSino", true, false) as Node3D
	if lagoa != null:
		var centro: Vector3 = main.lagos[0][0]
		for l in main.lagos:
			var d := 1e9
			for k in lagoa.get_children():
				d = minf(d, Util.flat_dist(k.global_position, l[0]))
			if d < float(l[1]) + 1.0:
				centro = l[0]
		await _de_cima(centro, "3_lago_sino_velho", 16.0, 13.0)
	# 4. vulcão do Campo de Cinzas, de longe
	var v: Vector3 = main.relevo.vulcao
	if v != Vector3.ZERO:
		var fora := -Vector3(v.x, 0, v.z).normalized()
		p.global_position = v + fora * 110.0
		p.global_position.y = main.altura(p.global_position) + 0.3
		await espera(2.5)
		cam(v + fora * 150.0 + Vector3(0, 45, 0), v + Vector3(0, 20, 0), 55.0)
		await espera(1.5)
		await foto("4_vulcao")
	# 5. árvores e pedras de cada terra: um ponto no meio de cada região
	var k := 0
	for r in main.regioes:
		if r.has("ninho"):
			continue
		var bio := String(r["bioma"])
		if bio in ["campina", "gelo", "cinzas", "salinas", "canion", "pedreira"]:
			var pc: Vector3 = r["centro"] + Vector3(14, 0, 9)
			await _de_cima(pc, "5_%d_%s" % [k, bio], 26.0, 12.0, 1.2)
			k += 1
	# 6. grama 3D na campina, rente ao chão com o jogador
	main.camera_foto = false
	main.camera_cena = false
	for r in main.regioes:
		if String(r["bioma"]) == "campina" and not r.has("ninho"):
			p.global_position = r["centro"] + Vector3(-8, 0, 12)
			p.global_position.y = main.altura(p.global_position) + 0.3
			await espera(3.0)
			await foto("6_grama_campina")
			break
	# 7. rampa do vau (onde a trilha entra no mar) e estrada de gelo
	main.camera_foto = true
	main.camera_cena = true
	for t in main.relevo._trilhas:
		var comp: float = t["comp"]
		var d := 0.0
		while d < comp:
			var q: Vector3 = main.relevo.ponto_trilha(t, d)[0]
			if main.relevo.no_mar(q, 0.0):
				var antes: Vector3 = main.relevo.ponto_trilha(t, maxf(0.0, d - 18.0))[0]
				p.global_position = antes + Vector3(0, main.altura(antes) + 0.3, 0)
				await espera(2.0)
				var lado := (q - antes).cross(Vector3.UP).normalized()
				cam(q + lado * 16.0 + Vector3(0, main.altura(antes) + 8.0, 0), (q + antes) * 0.5 + Vector3(0, main.altura(antes) - 2.0, 0), 50.0)
				await espera(1.2)
				await foto("7_rampa_vau")
				d = comp
				break
			d += 2.0
		if d >= comp:
			break
	print("FOTOS OK")
	get_tree().quit()
