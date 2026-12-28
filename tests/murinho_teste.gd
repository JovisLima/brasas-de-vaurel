## Os muros baixos das quatro estradas, no mapa de verdade: em cada portão e dos dois lados, o jogador passa andando pelo vão
## entre a torre e a ponta do muro, e escala o muro para fora e de volta (no gramado, em cima do desfiladeiro e na frente dos
## braseiros). Os Enfumados atrás de quem passou para o outro lado dão a volta pelo vão.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/murinho_teste.tscn -- [portões "0,1,2,3"] [de quantos em quantos metros]
##        (SEMENTE=n repete o mapa de uma rodada; SO="muro a 46.6;braseiro" roda só os trechos com esse texto no nome)
## Vídeo: xvfb-run godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 60
##        res://tests/murinho_teste.tscn -- <portões> <passo> <pasta>   (um lado só: o vão, dois lugares do muro e um braseiro)
extends Node

const VilaArte = preload("res://scripts/vila_arte.gd")

var main
var pl
var pasta := ""
var cam: Camera3D
var quadro := 0
var falhas: PackedStringArray = []
var feitos := 0
var dir := Vector3.ZERO
var lado := Vector3.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://murinho_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://murinho_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	var quais := (a[0] if a.size() > 0 else "0,1,2,3").split(",")
	var passo := float(a[1]) if a.size() > 1 else 2.5
	pasta = a[2] if a.size() > 2 else ""
	if pasta != "":
		Game.settings["qualidade"] = "baixa"
	if OS.has_environment("SEMENTE"):
		Game.partida["semente"] = int(OS.get_environment("SEMENTE"))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	print("semente do mapa: ", main.semente)
	for k in 3:
		await get_tree().physics_frame
	pl = main.player
	main.menu.close()
	main._choose_oficio(pl, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await get_tree().physics_frame
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	main.teste_dev.imortal = true
	main.caravana.parar()
	if pasta != "":
		DirAccess.make_dir_recursive_absolute(pasta)
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		cam = Camera3D.new()
		add_child(cam)
		cam.far = 90.0
		main.hud.visible = false
		cam.make_current()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var ini: float = main.MURO_RAIO + 0.6 + VilaArte.VAO_DO_PORTAO
	for q in quais:
		var i := int(q)
		var g := deg_to_rad(float(main.AREAS[i]["angulo"]))
		dir = Vector3(cos(g), 0, sin(g))
		lado = Vector3(-dir.z, 0, dir.x)
		for s in [1.0, -1.0]:
			var nome := "portão %d, lado %+d" % [i, int(s)]
			if pasta != "" and s < 0.0:
				break  # o vídeo mostra um lado só
			await _vao(s, nome)
			var lugares: Array = [31.5, 50.0]
			if pasta == "":
				lugares = []
				var r := ini + 0.8
				while r < VilaArte.ESTRADA_FIM - 1.0:
					lugares.append(r)
					r += passo
			for r in lugares:
				if _coluna(i, s, r):
					print("  --    %s, muro a %.1f m: do outro lado há colunas caídas" % [nome, r])
				else:
					await _muro(s, r, "%s, muro a %.1f m" % [nome, r])
			for p in main.vila_arte.get_node("Ponte_%d/Tochas" % i).get_children():
				var x: float = p.position.dot(dir) + 0.05  # no centro exato do braseiro o empurrão não tem para que lado escorregar
				if p.position.dot(lado) * s > 0.0 and not _coluna(i, s, x):
					await _muro(s, x, "%s, braseiro a %.1f m" % [nome, x])
					if pasta != "":
						break
			if pasta == "":
				await _enfumado(s, nome)
	print("MURINHO ", "OK" if falhas.is_empty() else "FALHOU", ": %d passagens, %d falhas" % [feitos, falhas.size()])
	for f in falhas:
		print("   ", f)
	get_tree().quit(0 if falhas.is_empty() else 1)


## Colunas caídas do lado de fora do muro, na altura `x` da estrada: ali não se desce.
func _coluna(i: int, s: float, x: float) -> bool:
	for c in main.vila_arte.get_node("Ponte_%d/Colisao" % i).get_children():
		if c.shape is BoxShape3D and c.position.dot(lado) * s > 0.0 and absf(c.position.dot(dir) - x) < c.shape.size.z * 0.5 + 1.0:
			return true
	return false


func _lugar(x: float, y: float) -> Vector3:
	return dir * x + lado * y


func _poe(p: Vector3) -> void:
	_andar(Vector3.ZERO)
	pl.global_position = Vector3(p.x, main.altura(p) + 0.2, p.z)
	pl.velocity = Vector3.ZERO
	pl.health = pl.max_health
	pl.estamina = pl.ESTAMINA_MAX
	pl.set("_esgotado", false)
	for k in 12:
		await get_tree().physics_frame


## Anda para `rumo` até `chegou` valer. Devolve [segundos (-1 = não chegou), quanto escalou (s), altura máxima].
func _ate(rumo: Vector3, chegou: Callable, limite: float) -> Array:
	var t := 0.0
	var escalou := 0.0
	var alto: float = pl.global_position.y
	_andar(rumo)
	while t < limite:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if pl.escalando:
			escalou += 1.0 / Engine.physics_ticks_per_second
		alto = maxf(alto, pl.global_position.y)
		if pasta != "":
			await _filmar()
		if chegou.call():
			_andar(Vector3.ZERO)
			return [t, escalou, alto]
	_andar(Vector3.ZERO)
	return [-1.0, escalou, alto]


## No que o corpo está encostado (para achar o que prendeu).
func _presilha(q) -> void:
	for i in q.get_slide_collision_count():
		var c = q.get_slide_collision(i)
		print("        preso em ", c.get_collider().get_path(), " normal ", c.get_normal().snapped(Vector3.ONE * 0.01), ", altura do toque ",
			snappedf(c.get_position().y - q.global_position.y, 0.01), " m")


func _y() -> float:
	return pl.global_position.dot(lado)


func _conta(ok: bool, o_que: String) -> void:
	feitos += 1
	print("  ok    " if ok else "  FALHA ", o_que)
	if not ok:
		falhas.append(o_que)
		_presilha(pl)


func _vao(s: float, nome: String) -> void:
	await _poe(_lugar(26.9, s * 1.2))
	var r: Array = await _ate(lado * s, func(): return _y() * s > 4.6, 4.0)
	_conta(r[0] > 0.0 and r[1] == 0.0, "%s, vão para fora: %.1f s, escalou %.1f s, parou em %.1f" % [nome, r[0], r[1], _y() * s])
	await _poe(_lugar(26.9, s * 5.0))
	r = await _ate(-lado * s, func(): return _y() * s < 1.4, 4.0)
	_conta(r[0] > 0.0 and r[1] == 0.0, "%s, vão para dentro: %.1f s, escalou %.1f s, parou em %.1f" % [nome, r[0], r[1], _y() * s])


func _muro(s: float, x: float, nome: String) -> void:
	if OS.has_environment("SO") and not Array(OS.get_environment("SO").split(";")).any(func(x): return x in nome):
		return
	await _poe(_lugar(x, s * 1.0))
	var r: Array = await _ate(lado * s, func(): return _y() * s > 3.7 and not pl.escalando, 5.0)
	_conta(r[0] > 0.0, "%s, para fora: %.1f s, escalou %.1f s, subiu %.1f m, parou em %.1f" % [nome, r[0], r[1], r[2], _y() * s])
	# cai do outro lado e fica de pé
	var t := 0.0
	while t < 4.0 and not (pl.is_on_floor() and pl.velocity.length() < 1.0):
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		if pasta != "":
			await _filmar()
	var h: float = main.altura(pl.global_position)
	if pl.global_position.y < h - 0.5 or t >= 4.0:
		_conta(false, "%s: não assentou do outro lado (y %.1f, chão %.1f)" % [nome, pl.global_position.y, h])
	var fundo: float = pl.global_position.y
	# preso debaixo de uma pedra do desfiladeiro, faz como o jogador: anda um pouco para o lado e tenta de novo
	var total := 0.0
	var desvios := 0
	var volta := func(): return _y() * s < 1.7 and not pl.escalando and pl.global_position.y > -0.5
	r = await _ate(-lado * s, volta, 9.0)
	while r[0] < 0.0 and desvios < 6:
		total += 9.0
		desvios += 1
		await _ate(dir * (1.0 if desvios % 2 == 1 else -1.0), func(): return false, 0.8 * desvios)
		r = await _ate(-lado * s, volta, 9.0)
	_conta(r[0] > 0.0, "%s, de volta: %.1f s, %d desvios, do fundo a %.1f m, parou em (%.1f; %.1f), y %.1f" % [nome, total + r[0], desvios, fundo,
		pl.global_position.dot(dir), _y() * s, pl.global_position.y])


## Um Enfumado na estrada e o jogador no gramado do lado de fora do muro, e ao contrário: ele chega pelo vão.
func _enfumado(s: float, nome: String) -> void:
	for caso in [[_lugar(33.0, 0.0), _lugar(34.0, s * 6.5), "para fora"], [_lugar(33.0, s * 6.5), _lugar(34.0, 0.0), "para dentro"]]:
		await _poe(caso[1])
		var p: Vector3 = caso[0]
		var e = main._make_enemy("enfumado", Vector3(p.x, main.altura(p) + 0.3, p.z))
		var t := 0.0
		while t < 25.0 and is_instance_valid(e) and Vector2(e.global_position.x - pl.global_position.x, e.global_position.z - pl.global_position.z).length() > 2.2:
			await get_tree().physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			e.target = pl
			e.retarget_cd = 1.0
		_conta(t < 25.0, "%s, Enfumado %s: %.1f s, em (%.1f; %.1f)" % [nome, caso[2], t, e.global_position.dot(dir), e.global_position.dot(lado) * s])
		if t >= 25.0:
			_presilha(e)
		e.queue_free()
		await get_tree().physics_frame


func _andar(rumo: Vector3) -> void:
	for x in [["move_left", -rumo.x], ["move_right", rumo.x], ["move_up", -rumo.z], ["move_down", rumo.z]]:
		if x[1] > 0.0:
			Input.action_press(x[0], x[1])
		else:
			Input.action_release(x[0])


func _filmar() -> void:
	quadro += 1
	RenderingServer.render_loop_enabled = false  # só desenha os quadros que grava
	if quadro % 5 != 0:
		return
	cam.make_current()
	var p: Vector3 = pl.global_position + Vector3(0, 0.7, 0)
	cam.global_position = p + dir * 4.2 + Vector3(0, 1.9, 0)
	cam.look_at(p)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q%05d.jpg" % (quadro / 5)), 0.9)
