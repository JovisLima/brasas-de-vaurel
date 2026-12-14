## Fotos do começo sem recursos: galhos e pedrinhas no chão (com o aviso "E: pegar"), soco numa árvore
## (1/3, 2/3, +1 madeira) e a forja do Ivo com o Machado de Madeira (5 madeira e 3 pedra).
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_inicio.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


func _perto(tipo: String, de: Vector3) -> Node3D:
	var melhor: Node3D = null
	var md := INF
	for it in main.coleta_chao.itens:
		if it["tipo"] == tipo:
			var d: float = Util.flat_dist(it["no"].global_position, de)
			if d < md:
				md = d
				melhor = it["no"]
	return melhor


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(7.0)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	print("estoque no começo: ", Game.stock, " arma: ", p.weapon_id)
	# 1) no jogo, perto de um galho: o aviso para pegar
	var g := _perto("galho", Vector3(0, 0, 25))
	var gp := g.global_position
	var lado := gp.normalized()
	p.global_position = gp - lado * 1.2 + Vector3(0, 0.4, 0)
	p.facing = lado
	await espera(1.5)
	await foto("inicio_01_galho_no_chao_jogo")
	# 2) de perto: galhos e pedrinhas
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	var pd := _perto("pedrinha", gp)
	cam(gp + Vector3(2.4, 3.0, 2.4), gp + Vector3(0, 0.1, 0), 45.0)
	await espera(0.5)
	await foto("inicio_02_galho_de_perto")
	var pp := pd.global_position
	cam(pp + Vector3(2.0, 2.8, 2.0), pp + Vector3(0, 0.1, 0), 45.0)
	await espera(0.5)
	await foto("inicio_03_pedrinha_de_perto")
	main.hud.visible = true
	main.camera_foto = false
	main.camera_cena = false
	# 3) pegar os dois
	main.coleta_chao.interagir(p, g)
	main.coleta_chao.interagir(p, pd)
	await espera(0.4)
	await foto("inicio_04_pegou_galho_e_pedrinha")
	# 4) socos numa árvore
	var arv = null
	var md := INF
	for r in get_tree().get_nodes_in_group("hittable"):
		if r.is_in_group("recursos") and r.kind == "madeira" and r.hits_left > 0:
			var d: float = r.global_position.length()
			if d < md:
				md = d
				arv = r
	var dir: Vector3 = (arv.global_position * Vector3(1, 0, 1)).normalized()
	var lado_cam := Vector3(0.0, 0.0, 1.0)
	p.global_position = arv.global_position + lado_cam * 1.3 + Vector3(0, 0.4, 0)
	p.facing = -lado_cam
	await espera(1.0)
	for i in 3:
		p._attack(false)
		await espera(0.25 if i < 2 else 0.12)
		await foto("inicio_%02d_soco_%d" % [5 + i, i + 1])
		await espera(0.4)
	print("estoque depois dos socos: ", Game.stock)
	# 5) forja do Ivo: o machado custa 5 madeira e 3 pedra; mãos nuas não aparece
	Game.add("madeira", 5)
	Game.add("pedra", 3)
	p.global_position = main.forge.global_position + Vector3(-1.5, 0.4, 1.5)
	await espera(0.5)
	main._open_forge(p, "arma")
	await espera(0.6)
	await foto("inicio_08_forja_machado")
	main.menu.close()
	main._craft(p, "arma", "machado_madeira")
	await espera(0.6)
	await foto("inicio_09_machado_na_mao")
	print("arma: ", p.weapon_id, " estoque: ", Game.stock)
	get_tree().quit()
