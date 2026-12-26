## A vila reagindo à chuva, na câmera do jogo: as chamas se apagam, os moradores correm para casa, as janelas
## acendem, o vigia molhado luta sozinho e, quando ela passa, reacende tudo com flechas de fogo.
## Precisa de tela ou xvfb: godot --path . --fixed-fps 20 --resolution 1600x900 res://tests/fotos_chuva_vila.tscn -- <pasta>
## PARTE=antes,apaga,porta,dentro,vigia,flechas,depois escolhe as cenas; QUALIDADE=alta|media|baixa;
## VIDEO=60 grava tantos quadros seguidos em cada cena. Só a vila é desenhada (MAPA=1 desenha tudo): sem placa de
## vídeo, os 300 milhões de triângulos do mapa inteiro levam minutos por quadro.
extends "res://tests/fotos_clima.gd"

const Util2 = preload("res://scripts/util.gd")
## Norte da vila, com a fogueira e duas casas de frente para a câmera; e o portão do nordeste por dentro.
const FOGO := Vector3(0.0, 0, -14.0)


## Deixa passar `seg` segundos de jogo sem desenhar o mapa.
func passar(seg: float) -> void:
	get_viewport().disable_3d = true
	var t := 0.0
	while t < seg:
		await get_tree().process_frame
		t += get_process_delta_time()
	get_viewport().disable_3d = false
	await quadros(2)


## Esconde o que não chega perto da vila.
func _so_a_vila() -> void:
	for g in main.find_children("*", "GeometryInstance3D", true, false):
		var bb: AABB = g.global_transform * g.get_aabb()
		var perto := Vector2(clampf(0.0, bb.position.x, bb.end.x), clampf(0.0, bb.position.z, bb.end.z))
		if perto.length() > 42.0:
			g.visible = false


func de_jogo(alvo: Vector3, perto: float = 1.0) -> void:
	cam(alvo + main.CAMERA_OFFSET * perto, alvo + Vector3(0, 0.6, 0), 50.0)


func cena(nome: String) -> void:
	if not _quer(nome.get_slice("_", 1)):
		return
	await quadros(2)
	await foto(nome)
	await _filmar(nome)


func _run() -> void:
	var p = main.player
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
	main.phase_left = main.duracao_dia() * 0.7
	Game.add("madeira", 400)
	Game.add("pedra", 400)
	Game.add("brasa", 100)
	var portao = get_tree().get_nodes_in_group("portoes")[3]
	var rua: Vector3 = portao.dir * (main.MURO_RAIO - 8.0)
	var bases := get_tree().get_nodes_in_group("bases_torre")
	bases.sort_custom(func(a, b): return Util2.flat_dist(a.global_position, rua) < Util2.flat_dist(b.global_position, rua))
	main._build_on_base(p, bases[0])
	if OS.get_environment("MAPA") == "":
		_so_a_vila()
	p.global_position = Vector3(-3.0, 0.3, -7.5)
	de_jogo(FOGO, 0.85)
	await passar(2.0)
	await cena("1_antes")
	main.tempo.definir("chuva")
	await passar(7.5)
	await cena("2_apaga")
	await passar(4.0)
	de_jogo(Vector3(0.0, 0, -17.0), 0.55)
	await cena("3_porta")
	await passar(20.0)
	de_jogo(FOGO, 0.85)
	await cena("4_dentro")
	var vigia = null
	for v in get_tree().get_nodes_in_group("vigias"):
		if vigia == null or Util2.flat_dist(v.post, rua) < Util2.flat_dist(vigia.post, rua):
			vigia = v
	p.global_position = rua * 0.62 + Vector3(0, 0.3, 0)
	de_jogo(rua, 0.8)
	if _quer("vigia"):
		for k in 3:
			var e = main._make_enemy("enfumado", vigia.post - portao.dir * (1.5 + k) + Vector3(0, 0.4, 0))
			e.max_health = 4000.0
			e.health = 4000.0
		await passar(2.6)
		await cena("5_vigia")
		for e in get_tree().get_nodes_in_group("enemies"):
			if Util2.flat_dist(e.global_position, rua) < 14.0:
				e._remove()
	if _quer("flechas") or _quer("depois"):
		main.tempo.definir("")
		# até ele puxar a corda da primeira flecha
		get_viewport().disable_3d = true
		var t := 0.0
		while t < 40.0 and (vigia.arco == null or not vigia.arco.atirando() or vigia.arco.t < 0.9):
			await get_tree().process_frame
			t += get_process_delta_time()
		get_viewport().disable_3d = false
		de_jogo(rua, 0.62)
		await cena("6_flechas_puxa")
		await quadros(6)
		await cena("6_flechas_voa")
		await quadros(14)
		await cena("6_flechas_pega")
		await passar(26.0)
		de_jogo(rua, 0.8)
		await cena("7_depois")
	get_tree().quit()
