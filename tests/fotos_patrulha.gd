## Os portões e a ronda dos vigias, para olhar: portão aberto de manhã, nível 2 lutando na ponte, nível 3 rente ao muro,
## a corrida do entardecer, o portão fechado de noite, a saída contra um cuspidor e a escalada de uma rocha.
## Precisa de tela ou xvfb: godot --path . --fixed-fps 20 --resolution 1280x720 res://tests/fotos_patrulha.tscn -- <pasta>
## PARTE=manha,ponte,muro,corre,noite,cuspidor,rocha2,rocha3 escolhe as cenas; QUALIDADE=alta|media|baixa. Só a vila e as pontes
## são desenhadas (MAPA=1 desenha tudo).
extends "res://tests/fotos_chuva_vila.gd"

const RecursoScript = preload("res://scripts/resource_node.gd")

var portoes: Array
var vigias: Array


func _so_a_vila() -> void:
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		var bb: AABB = g.global_transform * g.get_aabb()
		var perto := Vector2(clampf(0.0, bb.position.x, bb.end.x), clampf(0.0, bb.position.z, bb.end.z))
		if perto.length() > 62.0:
			g.visible = false


func _novo_dia(nivel: int, falta := 240.0) -> void:
	await _limpar()
	main.is_night = true
	main._start_day()
	main.menu.close()
	main.tempo.definir("")
	main.caravana.parar()
	await _limpar()
	main.phase_left = falta
	for v in vigias:
		v.set_nivel(nivel)
		v.health = v.max_health
		v.global_position = v.post + Vector3(0, 0.2, 0)
		v.escala.parar()
		main.patrulha._rondas.erase(v)


func _limpar() -> void:
	main.levas.clear()
	main.spawn_queue = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await quadros(2)


func _monstro(kind: String, onde: Vector3):
	onde.y = main.altura(onde) + 0.3
	var e = main._make_enemy(kind, onde)
	e.max_health = 4000.0
	e.health = 4000.0
	e.is_guard = true
	e.home = onde
	return e


## Câmera a `longe` m de `alvo`, do lado `de` (direção no chão), `alto` m acima.
func mirar(alvo: Vector3, de: Vector3, longe: float, alto: float) -> void:
	cam(alvo + de.normalized() * longe + Vector3(0, alto, 0), alvo + Vector3(0, 1.2, 0), 45.0)


func raio(v) -> float:
	return Vector2(v.global_position.x, v.global_position.z).length()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	await quadros(2)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	await quadros(2)
	main.begin_season()
	main.menu.close()
	await quadros(2)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	main.player.global_position = Vector3(0, 0.3, 6.0)
	portoes = get_tree().get_nodes_in_group("portoes")
	vigias = get_tree().get_nodes_in_group("vigias")
	if OS.get_environment("MAPA") == "":
		_so_a_vila()
	var g = portoes[0]
	var v = vigias[0]
	var lado: Vector3 = g.dir.cross(Vector3.UP)
	if _quer("manha"):
		await _novo_dia(1)
		await passar(6.0)
		mirar(g.global_position, g.dir + lado * 0.35, 13.0, 6.0)
		await cena("1_manha")
	if _quer("ponte"):
		await _novo_dia(2)
		var e = _monstro("enfumado", g.dir * 41.0)
		await passar_ate(func(): return e.health < 3950.0, 60.0)
		mirar(v.global_position, lado + g.dir * 0.4, 8.0, 4.5)
		await cena("2_ponte")
	if _quer("muro"):
		await _novo_dia(3)
		await passar_ate(func(): return raio(v) > main.MURO_RAIO + 4.0 and main.patrulha.de(v).fase == "muro" and Util2.flat_dist(v.global_position, g.global_position) > 16.0, 60.0)
		mirar(v.global_position, Vector3(v.global_position.x, 0, v.global_position.z) + lado, 9.0, 4.5)
		await cena("3_muro")
	if _quer("corre"):
		await _novo_dia(3, 60.0)
		await passar_ate(func(): return v.clipe == "run" and raio(v) < main.MURO_RAIO + 7.0 and raio(v) > main.MURO_RAIO + 1.0 and Util2.flat_dist(v.global_position, g.global_position) < 8.0, 70.0)
		mirar(g.global_position, g.dir + lado * 0.5, 13.0, 6.0)
		await cena("4_corre")
	if _quer("noite"):
		await _novo_dia(3, 4.0)
		await passar_ate(func(): return main.is_night, 10.0)
		await _limpar()
		await passar(4.0)
		mirar(g.global_position, g.dir + lado * 0.35, 13.0, 6.0)
		await cena("5_noite")
	if _quer("cuspidor"):
		await _novo_dia(3, 4.0)
		await passar_ate(func(): return main.is_night, 10.0)
		await _limpar()
		main.phase_left = 200.0
		var e = _monstro("cuspidor", g.dir * 36.0)
		e.is_guard = false
		await passar_ate(func(): return e.health < 3950.0 and raio(v) > main.MURO_RAIO, 60.0)
		mirar(v.global_position, lado + g.dir * 0.5, 9.0, 5.0)
		await cena("6_cuspidor")
	if _quer("rocha2") or _quer("rocha3"):
		for nivel in [2, 3]:
			if not _quer("rocha%d" % nivel):
				continue
			await _novo_dia(nivel)
			# nível 2: rochas de um lado ao outro da estrada; nível 3: do muro para fora, no caminho da volta
			var pedras := []
			var raia: Vector3 = g.dir.rotated(Vector3.UP, 0.35)
			for k in 14:
				var n = RecursoScript.new()
				n.kind = "pedra"
				n.bioma = "vila"
				n.position = g.dir * 38.0 + lado * (k - 6.5) if nivel == 2 else raia * (main.MURO_RAIO + 0.8 + k)
				main.add_child(n)
				n.global_position.y = main.altura(n.position)
				pedras.append(n)
			await quadros(3)
			main.patrulha.fora.medir(true)
			if nivel == 3:
				await passar(1.0)
				v.global_position = raia.rotated(Vector3.UP, 0.12) * (main.MURO_RAIO + 4.6)
				v.global_position.y = main.altura(v.global_position) + 0.1
				main.patrulha.de(v).fase = "muro"
				main.patrulha.de(v).sentido = 1  # para o lado das rochas
			for parte in [["sobe", 0.5], ["alto", 1.0]]:
				await passar_ate(func(): return v.escala.ativa and v.global_position.y - main.altura(v.global_position) > parte[1], 60.0)
				mirar(v.global_position, (lado if nivel == 2 else raia) - v.escala._rumo * 0.9, 5.0, 2.2)
				await cena("7_rocha%d_%s" % [nivel, parte[0]])
			for n in pedras:
				n.queue_free()
			await quadros(3)
			main.patrulha.fora.medir(true)
	OS.delay_msec(1500)
	get_tree().quit()
