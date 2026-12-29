## Fotos dos bichos de enfeite (scripts/fauna_viva.gd). Precisa de tela ou xvfb:
## godot --path . --resolution 1600x900 res://tests/fotos_fauna.tscn -- <pasta>
## PARTE=estudio  todas as espécies lado a lado, sem carregar o mapa (rápido): parada, andando e comendo.
## PARTE=voo  as aves que fogem voando, do chão ao alto e no pouso, sem carregar o mapa.
## PARTE=peso  chamadas de desenho e triângulos com e sem os bichos.
## PARTE=terra,lago,mar,ceu,noite  no mapa, com a câmera do jogo e de perto; SO=nome1,nome2 tira só essas.
extends "res://tests/fotos_mundo_vivo.gd"

const Fauna = preload("res://scripts/fauna_viva.gd")


func _ready() -> void:
	if not OS.get_environment("PARTE") in ["estudio", "voo"]:
		var q := OS.get_environment("QUALIDADE")
		Game.settings["qualidade"] = q if q != "" else "media"
		super._ready()
		return
	pasta = OS.get_cmdline_user_args()[0]
	_estudio.call_deferred()


func _estudio() -> void:
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.42, 0.47, 0.4)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 35, 0)
	add_child(sol)
	var c := Camera3D.new()
	add_child(c)
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 9.6
	c.position = Vector3(0, 12, 14)
	c.look_at(Vector3(0, 0, 0.2))
	c.make_current()
	var f = Fauna.new()
	add_child(f)
	f.set_process(false)
	f._carregar()
	if OS.get_environment("PARTE") == "voo":
		await _voo(f, c)
		return
	var nomes: Array = Fauna.ESPECIES.keys()
	for quadro in 6:
		f._limpar()
		for i in nomes.size():
			var d: Dictionary = Fauna.ESPECIES[nomes[i]]
			var ciclo := TAU * quadro / 6.0
			var mov := Color(1.0 if quadro < 5 else 0.0, 1.0 if quadro == 5 else 0.0, ciclo, 1.0 if int(d.get("modo", 0)) == 2 else 0.0)
			if d.has("mar"):
				mov = Color(1, 0, ciclo, 0)
			var p := Vector3((i % 9 - 4) * 1.85, 0.0, (i / 9 - 2) * 2.1)
			f._por(nomes[i], p, Basis(Vector3.UP, 0.9), 1.25 / float(d["tam"]), mov, d.get("tinta", Color(1, 1, 1, 0)))
		f._mostrar()
		await quadros(3)
		await foto("estudio_%d" % quadro)
	get_tree().quit()


## Uma linha por ave, uma coluna por instante: a fuga (0 a 1,6 s) e o fim do pouso. De lado e pela câmera do jogo.
func _voo(f, c: Camera3D) -> void:
	var aves := ["flamingo", "garca", "coruja", "pintarroxo", "urubu"]
	var tempos := [0.0, 0.15, 0.3, 0.5, 0.8, 1.2, 1.6, -3.3, -3.6, -3.79]
	for vista in 2:
		c.size = 9.8
		c.position = Vector3(0, 3, 20) if vista == 0 else Vector3(0, 14, 11)
		c.look_at(Vector3(0, 0.6, 0))
		f._limpar()
		for i in aves.size():
			var d: Dictionary = Fauna.ESPECIES[aves[i]]
			for k in tempos.size():
				var t: float = tempos[k]
				var pousa := t < 0.0
				var b := {"estado": "pousa" if pousa else "voa", "voo": 0.0, "tam": 1.45 / float(d["tam"]), "de": Vector3.ZERO, "pos": Vector3.ZERO, "rumo": PI * 0.5, "giro": -PI / 6.0 if pousa else 0.2,
					"dir": Vector3.RIGHT, "alto": 6.0, "ciclo": 0.0, "andar": 0.0, "atraso": 0.0, "t": 0.0}
				var passos := 30
				var tipo: String = d["voa"][0]
				var antes: int = f._desenho[tipo]["n"]
				for j in passos:
					f._desenho[tipo]["n"] = antes
					f._voar({"tipo": aves[i]}, b, d, absf(t) / passos)
				var mm: MultiMesh = f._desenho[tipo]["mm"]
				var tr := mm.get_instance_transform(antes)
				tr.origin = Vector3((k - 4.5) * 1.7, (2 - i) * 1.75 - 0.4 if vista == 0 else 0.0, 0.0 if vista == 0 else (i - 2) * 2.1)
				mm.set_instance_transform(antes, tr)
				f._desenho[tipo]["min"] = Vector3.ONE * -9.0
				f._desenho[tipo]["max"] = Vector3.ONE * 9.0
		f._mostrar()
		await quadros(3)
		await foto("voo_%s" % ["lado", "jogo"][vista])
	get_tree().quit()


func avancar(s: float) -> void:
	for i in int(s * 20.0):
		main.fauna_viva._process(0.05)


func chegar(pos: Vector3) -> void:
	main.fauna_viva._pos_ant.clear()
	jogador(pos)
	main.fauna_viva._t = 0.0
	main.fauna_viva._conta = 0.0
	main.fauna_viva._vazias.clear()
	main.fauna_viva.grupos.clear()


## A câmera do jogo em cima deste ponto.
func do_jogo(nome: String, alvo: Vector3, n := 6) -> void:
	var a := _no_chao(alvo)
	cam(a + main.CAMERA_OFFSET, a + Vector3(0, 0.6, 0), 50.0)
	await quadros(n)
	await foto(nome)


func _run() -> void:
	await espera(0.4)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	_hora_fixa = 0.35
	var f = main.fauna_viva
	f.set_process(false)
	if _quer("terra"):
		var feitos := {}
		for r in main.regioes:
			var b := String(r["bioma"])
			if feitos.has(b) or (OS.get_environment("SO") != "" and not b in OS.get_environment("SO").split(",")):
				continue
			feitos[b] = true
			var c: Vector3 = r["centro"]
			chegar(c + Vector3(26, 0, 14))
			f._process(0.05)
			f._pos_ant.clear()
			# o grupo mais perto: o jogador fica à vista dele, sem espantar
			var perto_g: Dictionary = {}
			for g in f.grupos.values():
				if perto_g.is_empty() or Util2.flat_dist(g["pos"], main.player.global_position) - 2.0 * g["aves"].size() < Util2.flat_dist(perto_g["pos"], main.player.global_position) - 2.0 * perto_g["aves"].size():
					perto_g = g
			if perto_g.is_empty():
				print("sem bichos em ", b)
				continue
			var g_pos: Vector3 = perto_g["pos"]
			jogador(g_pos + Vector3(12.0, 0, 3.0))
			avancar(0.05)
			avancar(3.0)
			cam(_no_chao(g_pos + Vector3(3, 0, 1)) + main.CAMERA_OFFSET, _no_chao(g_pos + Vector3(3, 0, 1)), 50.0)
			avancar(0.1)
			await do_jogo("terra_%s_jogo" % b, g_pos + Vector3(3, 0, 1), 3)
			await perto("terra_%s_perto_%s" % [b, perto_g["tipo"]], g_pos, Vector3(0.3, 0, 1), 5.0, 2.4, 0.3, 3)
			jogador(g_pos + Vector3(1.0, 0, 0.6))
			avancar(1.3)
			if b in ["bosque", "canion", "salinas"]:
				await do_jogo("terra_%s_susto" % b, g_pos + Vector3(1, 0, 0), 3)
	if OS.get_environment("PARTE") == "peso":
		# chamadas de desenho e triângulos com e sem os bichos, na câmera do jogo
		for r in main.regioes:
			chegar(r["centro"] + Vector3(14, 0, 8))
			cam(main.player.global_position + main.CAMERA_OFFSET, main.player.global_position, 50.0)
			avancar(1.0)
			var m := []
			for liga in [true, false]:
				f.visible = liga
				await quadros(2)
				await RenderingServer.frame_post_draw
				m.append([Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
			print("PESO %s: desenho %d -> %d, triângulos %d -> %d" % [r["bioma"], m[1][0], m[0][0], m[1][1], m[0][1]])
		get_tree().quit()
		return
	if _quer("lago"):
		var l: Dictionary = f.lagos[0]
		jogador(l["centro"] + Vector3(l["raio"] + 7.0, 0, 0))
		avancar(6.0)
		await do_jogo("lago_jogo", l["centro"])
		await perto("lago_perto", l["centro"], Vector3(0.3, 0, 1), 6.0, 3.6, 0.0, 3)
	if _quer("mar"):
		var praia := Vector3.INF
		for i in 9000:
			var a := randf() * TAU
			var q := Vector3(cos(a), 0, sin(a)) * randf_range(120.0, main.MAPA_RAIO - 60.0)
			var dc: float = main.relevo.dist_costa(q)
			if dc > -5.0 and dc < -2.5 and main.relevo.areia(q) > 0.6:
				praia = q
				break
		chegar(praia)
		avancar(40.0)
		await do_jogo("mar_praia", praia)
		for c in f.mares:
			if c["centro"] == Vector3.INF or Util2.flat_dist(c["centro"], praia) > 46.0:
				print("ausente: ", c["tipo"])
				continue
			if c["tipo"] == "baleia":
				c["t"] = (0.28 - float(c["aves"][0]["fase"]) + 1.0) * 16.0
			elif c["tipo"] == "golfinho":
				c["t"] = (0.13 - float(c["aves"][0]["fase"]) * 0.35 + 1.0) * 5.2
			f._process(0.05)
			var meio: Vector3 = c["centro"] + Vector3(0, main.relevo.MAR_NIVEL, 0)
			cam(meio + main.CAMERA_OFFSET * 0.9, meio, 50.0)
			await quadros(4)
			await foto("mar_%s" % c["tipo"])
	if _quer("ceu"):
		var c: Vector3 = main.regioes[3]["centro"]
		jogador(c + Vector3(12, 0, 8))
		f._t_ceu = 0.0
		avancar(4.0)
		await do_jogo("ceu_bando", main.player.global_position)
	if _quer("noite"):
		_hora_fixa = -1.0
		var c: Vector3 = main.regioes[0]["centro"]
		chegar(c + Vector3(20, 0, 14))
		main.is_night = true
		main.phase_left = main.NIGHT_LENGTH * 0.6
		await quadros(20)
		main.phase_left = main.NIGHT_LENGTH * 0.6
		avancar(12.0)
		await do_jogo("noite_vagalumes", main.player.global_position, 4)
	get_tree().quit()
