## A câmera do jogo só desenha até o chão mais fundo que aparece (scripts/alcance_camera.gd). Aqui se confere, sem tela,
## que nada visível fica de fora: em pontos espalhados pelo mapa e na beira dos desníveis, com a câmera onde o jogo a
## põe, cada raio da tela é seguido passo a passo até bater no chão, e a batida mais funda tem de caber no alcance. Depois
## o mesmo andando depressa (12 m/s) com o jogo a 17 e a 60 quadros por segundo.
## godot --headless --path . res://tests/alcance_camera.tscn < /dev/null       PONTOS=300 ANDADAS=12
extends Node

const AlcanceScript = preload("res://scripts/alcance_camera.gd")

var main
var falhas := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	seed(8)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _env(nome: String, padrao: String) -> String:
	return OS.get_environment(nome) if OS.has_environment(nome) else padrao


func _run() -> void:
	await get_tree().process_frame
	main.set_process(false)
	_rng.seed = 41
	_parado(int(_env("PONTOS", "300")))
	_andando(int(_env("ANDADAS", "12")))
	_cavernas()
	await _cenas()
	print("ALCANCE ", "FALHOU: %d" % falhas if falhas > 0 else "OK")
	get_tree().quit(1 if falhas > 0 else 0)


func _confere(certo: bool, texto: String) -> void:
	if not certo:
		falhas += 1
		if falhas <= 20:
			print("ALCANCE FALHA ", texto)


## Um ponto em terra; `beira` = perto de um desnível, onde a vista muda de repente.
func _ponto(beira: bool) -> Vector3:
	for i in 4000:
		var a := _rng.randf() * TAU
		var p: Vector3 = Vector3(cos(a), 0, sin(a)) * sqrt(_rng.randf()) * (main.MAPA_RAIO - 10.0)
		p.y = main.relevo.altura(p)
		if p.y < main.relevo.MAR_NIVEL + 0.5:
			continue
		if not beira:
			return p
		var alto := -INF
		var baixo := INF
		for k in 8:
			var y: float = main.relevo.altura(p + Vector3.FORWARD.rotated(Vector3.UP, k * TAU / 8.0) * 9.0)
			alto = maxf(alto, y)
			baixo = minf(baixo, y)
		if alto - baixo > 7.0:
			return p
	return Vector3.ZERO


func _por_camera(p: Vector3, zoom: float) -> void:
	var off: Vector3 = main.CAMERA_OFFSET * zoom
	main.player.global_position = p
	main.camera.global_position = p + off + Vector3(0, 0.8, 0)
	main.camera.look_at(p + Vector3(0, 0.8, 0))


## A batida mais funda (m de profundidade) entre os raios da tela, seguidos de `passo` em `passo`.
func _mais_fundo(colunas: int, linhas: int, passo: float) -> float:
	var cam: Camera3D = main.camera
	var c := cam.global_position
	var b := cam.global_basis
	var tela := cam.get_viewport().get_visible_rect().size
	var ty := tan(deg_to_rad(cam.fov * 0.5))
	var tx := ty * tela.x / tela.y
	var relevo = main.relevo
	var fim: float = main.MAPA_RAIO + 4.0
	var nevoa: float = main.MAR_Y
	var maior := 0.0
	for iy in linhas:
		var v := ty * (1.0 - 2.0 * iy / (linhas - 1))
		for ix in colunas:
			# 1 m de profundidade por unidade de t
			var d := -b.z + b.y * v + b.x * tx * (2.0 * ix / (colunas - 1) - 1.0)
			var dt := passo / d.length()
			var t := dt
			var fora: bool = c.y > relevo.altura(c)
			while t < 400.0:
				var p := c + d * t
				var y := nevoa
				if p.x * p.x + p.z * p.z < fim * fim:
					y = relevo.altura(p)
				if p.y > y:
					fora = true
				elif fora or p.y < nevoa:
					break
				t += dt
			maior = maxf(maior, t)
	return maior


func _parado(quantos: int) -> void:
	var folga := []
	var custo := 0
	for i in quantos:
		var p := _ponto(i % 2 == 0)
		var zoom: float = [0.65, 1.0, 1.4, main.ZOOM_COLOSSO][i % 4]
		_por_camera(p, zoom)
		var medida := AlcanceScript.new()
		medida.main = main
		var t0 := Time.get_ticks_usec()
		var ate: float = medida.medir(main.camera, p, 0.016)
		custo += Time.get_ticks_usec() - t0
		var visto := _mais_fundo(33, 19, 0.7)
		folga.append(ate / visto)
		_confere(ate >= visto, "parado em %s, zoom %.2f: alcance %.1f m, chão visível a %.1f m" % [p, zoom, ate, visto])
	folga.sort()
	print("ALCANCE parado: %d pontos; alcance sobre o chão mais fundo: menor %.2f, do meio %.2f, maior %.2f; leque inteiro em %.2f ms" % [quantos, folga[0], folga[quantos / 2], folga[-1], custo / 1000.0 / quantos])


func _andando(quantas: int) -> void:
	var menor := INF
	var n := 0
	for i in quantas:
		var p := _ponto(true)
		var dir := Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU)
		var delta: float = [1.0 / 17.0, 1.0 / 60.0][i % 2]
		var zoom: float = [1.0, 1.4, 0.65][i % 3]
		var medida := AlcanceScript.new()
		medida.main = main
		for q in 40:
			p += dir * 12.0 * delta
			p.y = main.relevo.altura(p)
			_por_camera(p, zoom)
			var ate: float = medida.medir(main.camera, p, delta)
			var visto := _mais_fundo(17, 9, 0.7)
			menor = minf(menor, ate / visto)
			n += 1
			_confere(ate >= visto, "andando em %s a %.0f quadros/s, zoom %.2f: alcance %.1f m, chão visível a %.1f m" % [p, 1.0 / delta, zoom, ate, visto])
	print("ALCANCE andando: %d quadros; alcance sobre o chão mais fundo: menor %.2f" % [n, menor])


## Na Fenda e nas arenas não há relevo: o alcance passa do chão e do corpo de pedra embaixo dele.
func _cavernas() -> void:
	for p: Vector3 in [main.masmorra.CENTRO, Vector3(-240.0, -150.0, 140.0)]:
		_por_camera(p, 1.4)
		var medida := AlcanceScript.new()
		medida.main = main
		var ate: float = medida.medir(main.camera, p, 0.016)
		var fundo: float = (main.camera.global_position.y + 180.0) * 1.9
		_confere(ate >= fundo, "caverna em %s: alcance %.1f m, precisa de %.1f m" % [p, ate, fundo])


## Cena, modo foto e tela principal soltam o alcance no mesmo quadro em que tomam a câmera.
func _cenas() -> void:
	for modo in ["camera_cena", "camera_foto", "camera_palco"]:
		for outro in ["camera_cena", "camera_foto", "camera_palco"]:
			main.set(outro, false)
		_por_camera(Vector3(0, main.relevo.altura(Vector3(0, 0, 12)), 12), 1.0)
		main._focar_vista(0.016)
		_confere(main.camera.far < 100.0, "no jogo o alcance é curto (%.0f m)" % main.camera.far)
		main.set(modo, true)
		_confere(main.camera.far >= AlcanceScript.LIVRE, "%s solta o alcance (%.0f m)" % [modo, main.camera.far])
		main.set(modo, false)
	await get_tree().process_frame
