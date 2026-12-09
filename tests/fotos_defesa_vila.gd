## Fotos de antes e depois do pedido "inventário, baú compartilhado e defesa da vila":
## forja do Ivo com o personagem como ele está, inventário (I), baú da vila, portão fechado e aberto,
## torre com o aviso do V, mercador lutando e caído, colosso no portão e no Sino, noite e fogo.
## Roda também na versão antiga (o que não existe lá é pulado).
## godot --path . --resolution 1600x900 res://tests/fotos_defesa_vila.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	super._ready()


func _noite(sim: bool) -> void:
	main.is_night = sim
	for i in 40:
		main._update_lighting(0.25)


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(6.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	for k in ["madeira", "pedra", "sal", "brasa", "cinza"]:
		Game.add(k, 120)
	if Game.has_method("coletar"):
		Game.coletar(p, "madeira", 34)
		Game.coletar(p, "pedra", 21)
		Game.coletar(p, "brasa", 9)
		Game.coletar(p, "sal", 5)
	# personagem criado na tela de criação (quando o jogo já tem a criação)
	if "personagem" in p:
		p.personagem = "f;cabelo_05;ruivo;pele3"
		await espera(0.5)
	# 1) forja do Ivo: a prévia mostra o personagem
	p.global_position = main.forge.global_position + Vector3(-1.5, 0.4, 1.5)
	await espera(0.6)
	main._open_forge(p, "arma")
	await espera(1.0)
	await foto("01_forja_ivo")
	main.menu.close()
	await espera(0.3)
	# 2) inventário e baú (só na versão nova)
	if main.has_method("abrir_inventario"):
		main.abrir_inventario()
		await espera(1.0)
		await foto("02_inventario")
		main.fechar_telas()
		await espera(0.3)
	if main.get("bau_vila") != null:
		p.global_position = main.bau_vila.global_position + Vector3(0, 0.4, 1.8)
		await espera(0.4)
		main.abrir_bau_vila(p)
		await espera(1.0)
		await foto("03_bau_da_vila")
		main.fechar_telas()
		await espera(0.3)
	# 3) portão: fechado e aberto, com o jogador perto, visto de dentro da vila
	var g = get_tree().get_nodes_in_group("portoes")[0]
	var dentro: Vector3 = g.global_position - g.dir * 4.0
	p.global_position = dentro + Vector3(0, 0.4, 0)
	p.facing = g.dir
	await espera(2.0)
	await foto("04_portao_perto_jogo")
	if g.has_method("alternar"):
		g.alternar(p)
		await espera(1.5)
		await foto("05_portao_aberto_jogo")
		g.alternar(p)
		await espera(0.5)
	# 4) torre ao lado do portão, com o aviso do V
	var base = null
	for b in get_tree().get_nodes_in_group("bases_torre"):
		if base == null or b.global_position.distance_to(g.global_position) < base.global_position.distance_to(g.global_position):
			base = b
	main._build_on_base(p, base)
	await espera(0.6)
	p.global_position = base.global_position - g.dir * 2.2 + Vector3(0, 0.4, 0)
	await espera(1.2)
	await foto("06_torre_aviso_melhorar")
	if main.has_method("melhorar"):
		main.melhorar(p)
		await espera(1.0)
		await foto("07_torre_melhorada_so_ela")
	# 5) noite na vila (visão do jogo) e fogo
	p.global_position = Vector3(6, 0.4, 8)
	_noite(true)
	await espera(1.5)
	await foto("08_noite_vila_jogo")
	p.global_position = g.global_position * 1.6 + Vector3(0, 0.4, 0)
	await espera(1.5)
	await foto("09_noite_fora_da_vila_jogo")
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	cam(main.forge.global_position + Vector3(5.5, 4.0, 6.5), main.forge.global_position + Vector3(0, 1.4, 0), 45.0)
	await espera(1.0)
	await foto("10_noite_forja_fogo")
	olhar(g, 13.0, 6.0, 3.0)
	await espera(1.0)
	await foto("11_noite_portao_fogo")
	var torre = null
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre":
			torre = s
	if torre != null:
		cam(torre.global_position + Vector3(4.0, 5.5, 4.0), torre.global_position + Vector3(0, 3.5, 0), 45.0)
		await espera(1.0)
		await foto("12_noite_torre_fogo")
	# 6) serrilhado: a mesma cena de dia, bem de perto (recorte ampliado no relatório)
	_noite(false)
	cam(Vector3(-14, 9, 14), Vector3(0, 2, 0), 40.0)
	await espera(1.0)
	await foto("13_dia_vila_serrilhado")
	main.hud.visible = true
	main.camera_foto = false
	main.camera_cena = false
	# 7) mercador lutando com um Enfumado dentro da vila, e caído
	var ivo = main.ivo
	p.global_position = ivo.global_position + Vector3(4, 0.4, 4)
	var e = main._make_enemy("enfumado", ivo.global_position + Vector3(2.5, 0, 1.0))
	e.max_health = 5000.0
	e.health = 5000.0
	e.stun(60.0)
	await espera(2.0)
	p.global_position = e.global_position + Vector3(3.0, 0.4, 3.0)
	await espera(0.6)
	await foto("14_ivo_luta")
	if ivo.has_method("cair"):
		ivo.take_damage(9999.0, null)
		await espera(1.5)
		await foto("15_ivo_caido")
	if is_instance_valid(e):
		e.take_hit(9999.0, p)
	# 8) colosso batendo no portão e no Sino
	if main.has_method("dano_de_colosso"):
		var vida_antes: float = g.health
		var cb = main._make_enemy("enfumado", g.global_position + g.dir * 3.0)
		cb.is_colossus = true
		g.take_damage(10.0, cb)
		print("portão: ", vida_antes, " -> ", g.health, " de ", g.max_health)
		var sb: float = main.bell.health
		main.bell.take_damage(10.0, cb)
		print("sino: ", sb, " -> ", main.bell.health, " de ", main.bell.max_health)
		cb.queue_free()
	# 9) retorno de emergência
	if p.has_method("pedir_retorno"):
		p.global_position = Vector3(120, 0.4, 60)
		await espera(1.0)
		p.pedir_retorno()
		await espera(1.0)
		await foto("16_retorno_canalizando")
		await espera(3.5)
		await foto("17_retorno_chegou")
	get_tree().quit()
