## Fotos da Ordem do Pavio Apagado no mapa: o Sabotador escondido, no muro e na tranca; o círculo do Abafador e a bênção do
## Portador; os golpes da Irmã Calada, a proposta e a cena de calar o sino. Precisa de xvfb e Forward+ (11 a 14 GB de
## memória: nada pesado ao lado):
## xvfb-run -a godot --path . --rendering-driver vulkan --rendering-method forward_plus --fixed-fps 20 --resolution 1280x720 \
##   res://tests/fotos_ordem.tscn -- <pasta> [mosaico] [sabotador] [circulo] [irma] [golpes] [proposta] [final]
## (uma parte por vez: a memória cresce a cada foto)
extends Node

var main
var p
var cam: Camera3D
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
	Save.season_path = "user://fotos_ordem_temporada.json"
	Save.account_path = "user://fotos_ordem_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Game.settings["qualidade"] = "alta"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, true, false).timeout


func ate(quando: Callable, limite: float) -> void:
	var fim := limite
	while fim > 0.0 and not quando.call():
		await get_tree().physics_frame
		fim -= 1.0 / 60.0


## Entre uma foto e outra o 3D fica desligado: no processador cada quadro custa quase um segundo.
func foto(nome: String, hud := true) -> void:
	if not main.cenas.ativo:
		main.hud.visible = hud
	for l in main.find_children("*", "Label3D", true, false):
		l.layers = 1 << 19  # a câmera de perto não vê as placas
	get_viewport().disable_3d = false
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	get_viewport().disable_3d = true
	if not main.cenas.ativo:
		main.hud.visible = true
	print("foto: ", nome)


func limpar() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	cam.current = false
	main.camera.current = true


## Um lugar plano da campina, longe da vila e das placas dela.
func campo() -> void:
	var c: Vector3 = main.regioes.filter(func(r): return r["bioma"] == "campina")[0]["centro"]
	for i in 200:
		var a := i * 2.39996
		var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * (6.0 + 0.5 * i)
		if i > 70 and q.length() > 60.0 and not main.em_lago(q, 9.0) and not main.relevo.no_mar(q, 9.0) and main.relevo.inclinacao(q) < 0.12:
			ir(q)
			break
	main.hud.show_message("", 0.01)


func perto(alvo: Vector3, de: Vector3, fov := 45.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(alvo + de, alvo)
	cam.current = true


func duro(e) -> void:
	e.max_health = 9000.0
	e.health = 9000.0


func ir(onde: Vector3) -> void:
	p.global_position = Vector3(onde.x, main.altura(onde) + 0.2, onde.z)
	p.velocity = Vector3.ZERO


func noite(sim: bool) -> void:
	main.is_night = sim
	for i in 4:
		main._update_lighting(3.0)


func _run() -> void:
	p = main.player
	var args := OS.get_cmdline_user_args()
	pasta = args[0]
	Game.settings["tremor"] = false
	get_viewport().disable_3d = true
	cam = Camera3D.new()
	cam.far = 900.0
	cam.cull_mask &= ~(1 << 19)
	add_child(cam)
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	main.guards.clear()
	Save.account["aula_caveiras"] = true
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	main.hud.show_message("", 0.01)
	for v in get_tree().get_nodes_in_group("vigias"):
		v.process_mode = Node.PROCESS_MODE_DISABLED
	for parte in ["mosaico", "sabotador", "circulo", "irma", "golpes", "proposta", "final"]:
		if args.size() < 2 or parte in args:
			limpar()
			await call("_" + parte)
	print("FOTOS ORDEM OK")
	get_tree().quit()


## O mosaico no fim do dia 19: a página inteira, a queima com o mundo por trás e o começo da noite.
func _mosaico() -> void:
	var m = main.cenas.mosaico
	main.cenas.forcar = true
	main.day = 19
	ir(Vector3(4, 0, 6))
	main._update_camera(5.0)
	main.phase_left = 0.05
	await ate(func(): return m.ativo, 5.0)
	m._ir(20.0)
	await ate(func(): return m._t > 27.9, 12.0)
	await foto("mosaico_1_pagina")
	await ate(func(): return m._t > m.QUEIMA_EM + 0.6, 3.0)
	await foto("mosaico_2_queima")
	await ate(func(): return main.is_night, 5.0)
	await espera(1.0)
	await foto("mosaico_3_noite")


func _sabotador() -> void:
	main.day = 6
	noite(true)
	for g in get_tree().get_nodes_in_group("portoes"):
		g.definir_aberto(false)
	ir(Vector3(4, 0, 4))
	var e = main._make_enemy("sabotador", main._no_pe_da_rampa(main.relevo.rampas[0]))
	duro(e)
	await ate(func(): return e._indo, 40.0)
	await espera(0.3)
	perto(e.global_position + Vector3(0, 1.1, 0), Vector3(2.6, 1.6, 3.4))
	await foto("sabotador_escondido", false)
	await ate(func(): return e._sobe_t > 0.8, 10.0)
	perto(e.global_position + Vector3(0, 0.9, 0), (e._pe.normalized() * 5.0).rotated(Vector3.UP, 0.7) + Vector3(0, 1.6, 0))
	await foto("sabotador_muro", false)
	await ate(func(): return e.modo == e.TRABALHANDO, 20.0)
	ir(e.global_position * 0.72)
	await espera(1.6)
	perto(e.global_position + Vector3(0, 1.1, 0), (-e.global_position.normalized() * 4.2).rotated(Vector3.UP, 0.75) + Vector3(0, 1.5, 0))
	await foto("sabotador_tranca", false)
	e.free()


func _circulo() -> void:
	main.day = 9
	noite(true)
	campo()
	var c: Vector3 = p.global_position
	var a = main._make_enemy("abafador", c + Vector3(-1.5, 0.1, -4.2))
	var b = main._make_enemy("portador_cinza", c + Vector3(3.6, 0.1, -6.0))
	var d = main._make_enemy("pavio", c + Vector3(-5.0, 0.1, -2.0))
	for e in [a, b, d]:
		duro(e)
		e.speed = 0.0
		e.attack_cd = 99.0
	d.health = 3000.0
	main.hud.show_message("", 0.01)
	await espera(1.5)
	main._update_camera(5.0)
	await foto("abafador_jogo")
	perto(a.global_position + Vector3(0, 1.2, 0), Vector3(1.6, 1.0, 4.4))
	await foto("abafador_perto", false)
	a.attack_cd = 0.0
	await ate(func(): return a.windup_left > 0.0, 5.0)
	await espera(0.45)
	await foto("abafador_golpe", false)
	b._bencao_cd = 0.0
	await ate(func(): return b._gesto > 0.0, 5.0)
	perto(b.global_position + Vector3(0, 1.0, 0), Vector3(-1.0, 1.0, 4.0))
	await espera(0.55)
	await foto("portador_gesto", false)
	await ate(func(): return b._gesto <= 0.0, 3.0)
	main.camera.current = true
	await espera(0.1)
	await foto("portador_bencao")


func _nova_irma(onde: Vector3):
	var e = main._make_enemy("irma_calada", onde)
	duro(e)
	e._passo_cd = 99.0
	e._cala_cd = 99.0
	e.attack_cd = 99.0
	return e


func _irma() -> void:
	main.day = 19
	noite(true)
	campo()
	var c: Vector3 = p.global_position
	var e = _nova_irma(c + Vector3(1.0, 0.1, -3.0))
	e.speed = 0.0
	await espera(1.0)
	main._update_camera(5.0)
	perto(e.global_position + Vector3(0, 1.45, 0), Vector3(1.8, 0.5, 4.2))
	await foto("irma_perto", false)
	main.camera.current = true
	e.attack_cd = 0.0
	await ate(func(): return e.windup_left > 0.0, 5.0)
	await espera(0.45)
	await foto("irma_aviso")
	await ate(func(): return e.windup_left <= 0.0, 3.0)
	await espera(0.02)
	await foto("irma_varrida")
	e.attack_cd = 99.0


func _golpes() -> void:
	main.day = 19
	noite(true)
	campo()
	var e = _nova_irma(p.global_position + Vector3(1.0, 0.1, -3.0))
	e.speed = 0.0
	await espera(1.0)
	main._update_camera(5.0)
	e._cala_cd = 0.0
	await ate(func(): return e.parado_left > 0.0, 5.0)
	await espera(0.8)
	await foto("irma_cala")
	await espera(0.7)
	await foto("irma_calou")
	await espera(1.5)
	e._cala_cd = 99.0
	e._metade = true
	e._ecos_cd = 0.0
	await ate(func(): return e._ecos_cd > 0.0, 5.0)
	await espera(0.6)
	await foto("irma_ecos")
	perto(p.global_position + Vector3(0, 0.8, 0), Vector3(1.5, 5.5, 7.5))
	await foto("irma_ecos_perto", false)
	main.camera.current = true
	await espera(1.5)
	e._sumir(p.global_position + Vector3(-2.3, 0, 0))
	await espera(0.25)
	await foto("irma_some")


func _proposta() -> void:
	main.day = 19
	noite(true)
	ir(Vector3(2.5, 0, 9))
	var e = _nova_irma(p.global_position + Vector3(1.0, 0.1, -2.6))
	await espera(0.5)
	e.take_hit(99999.0, p)
	await espera(3.4)
	perto(e.global_position + Vector3(0, 0.9, 0), Vector3(1.2, 0.8, 3.6))
	await foto("irma_ajoelhada", false)
	main.camera.current = true
	main._update_camera(5.0)
	await ate(func(): return main.menu.is_open, 6.0)
	await espera(0.3)
	await foto("proposta")
	main.menu.close()


func _final() -> void:
	noite(true)
	main.cenas.forcar = true
	Game.unlocks[main.ordem.CALAR] = true
	main.cenas.tocar("final_calar", Callable())
	await get_tree().process_frame
	for i in main.cenas._tomadas.size():
		await ate(func(): return main.cenas._i == i and main.cenas._t > float(main.cenas._tomadas[i][4]) * (0.45 if i == 1 else 0.62), 12.0)
		await foto("final_%d" % (i + 1))
		if i == 1:
			await ate(func(): return main.cenas._t > float(main.cenas._tomadas[1][4]) - 0.5, 5.0)
			await foto("final_2_veu")
