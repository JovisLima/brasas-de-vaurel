## A visita do Tobias para olhar: a barca chegando do mar, ele no Cais do Sal, na trilha, no portão, na banca, indo embora.
## Precisa de tela ou xvfb: godot --path . --fixed-fps 20 --resolution 1600x900 res://tests/fotos_caravana.tscn -- <pasta>
## PARTE=mar,cais,trilha,portao,banca,embora escolhe as cenas; QUALIDADE=alta|media|baixa.
extends "res://tests/fotos_barca.gd"

var car
var tob
var _escondidos: Array = []


## Só o que está perto de `meio` é desenhado, para a foto não levar um minuto.
func _janela(meio: Vector3, raio: float) -> void:
	for g in _escondidos:
		if is_instance_valid(g):
			g.visible = true
	_escondidos = []
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		if not g.visible or car.barca.is_ancestor_of(g) or p.is_ancestor_of(g) or tob.is_ancestor_of(g):
			continue
		var bb: AABB = g.global_transform * g.get_aabb()
		var dentro := Vector2(clampf(meio.x, bb.position.x, bb.end.x), clampf(meio.z, bb.position.z, bb.end.z))
		if dentro.distance_to(Vector2(meio.x, meio.z)) > raio:
			g.visible = false
			_escondidos.append(g)


func _ate(cond: Callable, limite := 120.0) -> void:
	get_viewport().disable_3d = true
	await passar_ate(func():
		for e in get_tree().get_nodes_in_group("enemies"):
			if e.emboscada:
				e.queue_free()
		return cond.call(), limite, 1)
	get_viewport().disable_3d = false


func _run() -> void:
	p = main.player
	tr = main.travessia
	car = main.caravana
	tob = main.tobias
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
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	main.tempo.definir("")
	await _limpar()
	main.is_night = false
	main.day = 4
	main.phase_left = main.duracao_dia() * 0.7
	car.dia_iniciado = -1
	var t = car.traco
	var ld := Vector3(-t.para_agua.z, 0, t.para_agua.x)
	p.ir_para(t.cais - t.para_agua * 3.0 + ld * 1.5)
	_janela(t.cais + t.para_agua * 10.0, 70.0)
	car.iniciar()
	if _quer("mar"):
		car.tempo_mar = 14.0
		await _ate(func(): return car.tempo_mar > 18.0)
		cam(t.cais - t.para_agua * 9.0 + ld * 4.0 + Vector3(0, 5.5, 0), car.barca.global_position + Vector3(0, 2, 0), 55.0)
		await cena("tobias_mar")
	else:
		car.tempo_mar = 26.0
	await _ate(func(): return car.estado == "caminho" and car.rota.size() <= 3)
	if _quer("cais"):
		await perto(tob.global_position)
		await cena("tobias_cais")
		cam(tob.global_position - t.para_agua * 5.0 + ld * 3.0 + Vector3(0, 2.2, 0), tob.global_position + Vector3(0, 1.0, 0), 50.0)
		await cena("tobias_cais_perto")
	await _ate(func(): return car.trecho == "terra" and Util2.flat_dist(tob.global_position, t.cais) > 18.0)
	if _quer("trilha"):
		_janela(tob.global_position, 45.0)
		p.ir_para(tob.global_position + ld * 2.5)
		await perto(tob.global_position)
		await cena("tobias_trilha")
	var portao = car._o_portao()
	portao.aberto = false
	portao._passando.clear()
	portao._atualizar_trancas()
	var fr: Vector3 = t.dir_portao
	var lp := Vector3(-fr.z, 0, fr.x)
	_janela(fr * main.MURO_RAIO * 0.6, 45.0)
	p.ir_para(fr * (main.MURO_RAIO - 6.0) + lp * 3.0 + Vector3(0, 0.5, 0))
	await _ate(func(): return Util2.flat_dist(tob.global_position, Vector3.ZERO) < main.MURO_RAIO + 7.0)
	if _quer("portao"):
		cam(fr * (main.MURO_RAIO + 15.0) + lp * 6.0 + Vector3(0, 6, 0) + Vector3(0, main.altura(fr * main.MURO_RAIO), 0), fr * (main.MURO_RAIO + 3.0) + Vector3(0, 1.6 + main.altura(fr * main.MURO_RAIO), 0), 55.0)
		await cena("tobias_portao")
	await _ate(func(): return car.trecho == "vila" and Util2.flat_dist(tob.global_position, Vector3.ZERO) < main.MURO_RAIO - 6.0)
	if _quer("portao"):
		await perto(tob.global_position)
		await cena("tobias_portao_vila")
	await _ate(func(): return car.estado == "chegou")
	await passar(2.0)
	if _quer("banca"):
		await perto(tob.global_position)
		await cena("tobias_banca")
	main.day = 5
	main.phase_left = main.duracao_dia() * 0.8
	main._update_caravan()
	await _ate(func(): return car.estado == "saindo" and car.trecho == "cais")
	_janela(t.cais + t.para_agua * 10.0, 70.0)
	p.ir_para(t.cais - t.para_agua * 3.0 + ld * 1.5)
	await _ate(func(): return car.estado == "mar" and car.tempo_mar > 5.0)
	if _quer("embora"):
		cam(t.cais - t.para_agua * 9.0 + ld * 4.0 + Vector3(0, 5.5, 0), car.barca.global_position + Vector3(0, 2, 0), 55.0)
		await cena("tobias_embora")
		await _ate(func(): return car.estado != "mar" or car.tempo_mar > 15.0)
		await cena("tobias_embora_longe")
	get_tree().quit()
