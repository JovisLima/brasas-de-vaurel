## A barca, o cais e o barqueiro para olhar: encalhada, consertada, com gente e montaria a bordo, no meio da viagem, os
## acasos do caminho e a noite. Precisa de tela ou xvfb:
## godot --path . --fixed-fps 20 --resolution 1600x900 res://tests/fotos_barca.tscn -- <pasta>
## PARTE=quebrada,pronta,bordo,viagem,peixes,monstros,bau,nevoa,noite escolhe as cenas; ILHA=gelo; QUALIDADE=alta|media|baixa;
## VIDEO=60 grava tantos quadros em cada cena. Só o que fica perto da travessia é desenhado (MAPA=1 desenha tudo).
extends "res://tests/fotos_chuva_vila.gd"

const Barca = preload("res://scripts/barca.gd")

var tr
var id := "gelo"
var c: Dictionary
var p


func _so_perto(meio: Vector3, raio: float) -> void:
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if c["barca"].is_ancestor_of(g) or p.is_ancestor_of(g):
			continue
		var bb: AABB = g.global_transform * g.get_aabb()
		var perto := Vector2(clampf(meio.x, bb.position.x, bb.end.x), clampf(meio.z, bb.position.z, bb.end.z))
		if perto.distance_to(Vector2(meio.x, meio.z)) > raio:
			g.visible = false


func _limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
	await quadros(2)


## Barca do lado `lado`, com o jogador no convés; `t` > 0 = no meio da viagem.
func por(lado: int, acaso := "") -> void:
	await _limpar()
	Game.unlocks["balsa:" + id] = true
	Game.unlocks["barca:" + id] = true
	c.merge({"lado": lado, "viaja": false, "t": 0.0, "vazia": false, "conta": -1.0, "chamada": -1, "folga": 0.0, "acaso": "", "fez": false, "luta": 0.0}, true)
	tr._atualizar()
	await passar(1.2)
	p.ir_para(c["barca"].to_global(Vector3(0.2, Barca.CONVES_Y, 0.8)))
	await passar(0.5)
	if acaso != "":
		tr.zarpar(id)
		c["acaso"] = acaso if acaso != "nada" else ""


func perto(alvo: Vector3, longe := 1.0) -> void:
	de_jogo(alvo, longe)
	await quadros(2)


func _run() -> void:
	p = main.player
	tr = main.travessia
	if OS.get_environment("ILHA") != "":
		id = OS.get_environment("ILHA")
	c = tr.ilhas[id]
	DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true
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
	main.day = 3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	main.tempo.definir("")
	main.phase_left = main.duracao_dia() * 0.7
	var cais: Node3D = c["cais_c"]
	var meio: Vector3 = (cais.global_position + c["cais_i"].global_position) * 0.5
	if OS.get_environment("MAPA") == "":
		_so_perto(meio, 25.0 + 0.5 * Util2.flat_dist(cais.global_position, c["cais_i"].global_position))
	var terra: Vector3 = cais.get_meta("terra")
	var ld := Vector3(-terra.z, 0, terra.x)
	var b: Node3D = c["barca"]
	p.ir_para(tr.entrada(cais))
	await passar(1.0)
	get_viewport().disable_3d = false
	if _quer("quebrada"):
		await perto(cais.to_global(Vector3(0, 0, -6)))
		await cena("barca_quebrada")
		cam(b.global_position + ld * 15.0 + Vector3(0, 6, 0), b.global_position, 50.0)
		await cena("barca_quebrada_lado")
	if _quer("pronta"):
		await por(0)
		p.ir_para(cais.to_global(Vector3(0.3, 1.0, -1.5)))
		await passar(0.6)
		await perto(cais.to_global(Vector3(0, 0, -7)))
		await cena("barca_pronta")
		cam(cais.global_position + ld * 13.0 + terra * 3.0 + Vector3(0, 5, 0), cais.to_global(Vector3(0, 0, -7)), 50.0)
		await cena("barca_pronta_lado")
		cam(cais.to_global(Vector3(3.2, 3.4, 3.5)), cais.to_global(Vector3(-0.8, 1.6, -3.5)), 55.0)
		await cena("barca_pronta_sino")
		# a subida aberta no barranco, do lado da terra
		await perto(cais.to_global(Vector3(0, 0, 6)), 1.3)
		await cena("barca_pronta_subida")
	if _quer("bordo"):
		await por(0)
		await perto(b.global_position)
		await cena("barca_bordo")
		cam(b.to_global(Vector3(3.8, 3.0, 2.0)), b.to_global(Vector3(0.2, 1.2, -3.5)), 55.0)
		await cena("barca_bordo_barqueiro")
	if _quer("viagem"):
		var mont = main.montarias.criar("brasalisco", p.global_position)
		mont.dono = p.peer_id
		await por(0, "nada")
		for t in [1.5, 4.5, 7.5, 10.5, 13.0]:
			await passar_ate(func(): return float(c["t"]) >= t or not c["viaja"], 10.0, 1)
			await perto(b.global_position)
			await cena("barca_viagem_%02d" % int(t))
			if t == 4.5:
				cam(b.to_global(Vector3(7.0, 3.5, -9.0)), b.to_global(Vector3(0.0, 1.2, -1.0)), 55.0)
				await cena("barca_viagem_perto")
				cam(b.to_global(Vector3(3.6, 2.4, -6.0)), b.to_global(Vector3(0.6, 1.4, -4.2)), 50.0)
				await cena("barca_viagem_remo")
		mont.queue_free()
	if _quer("peixes"):
		# um bando de cada no caminho da barca: eles passam por fora do casco
		await por(0, "nada")
		await passar_ate(func(): return float(c["t"]) >= 9.0 or not c["viaja"], 10.0, 1)
		for m in main.fauna_viva.mares:
			if m["tipo"] != "baleia":
				m["centro"] = b.to_global(Vector3(0, 0, -9.0)) * Vector3(1, 0, 1)
				m["some"] = 0.0
		for i in 4:
			await passar(0.7)
			cam(b.to_global(Vector3(0.5, 24.0, 5.0)), b.to_global(Vector3(0, 0, -2.0)), 55.0)
			await cena("barca_peixes_%d" % i)
	for acaso in ["monstros", "bau", "nevoa"]:
		if _quer(acaso):
			await por(0, acaso)
			await passar_ate(func(): return c["fez"], 10.0, 1)
			await passar(1.3)
			await perto(b.global_position)
			await cena("barca_" + acaso)
			await passar_ate(func(): return not c["viaja"] or float(c["luta"]) > 0.0, 20.0, 1)
	if _quer("noite"):
		main.is_night = true
		await por(0, "nada")
		await passar(4.0)
		await perto(b.global_position)
		await cena("barca_noite")
	get_tree().quit()
