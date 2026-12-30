## O mosaico da Irmã Calada: uma página de quadrinhos em que cada quadro entra na sua vez, com as falas dele, antes da
## noite em que ela vem. Conta quem ela é e por que luta para quem chegou até ali sem saber. No último quadro entram os
## jogadores de verdade, com o corpo, a armadura e a arma de agora, filmados em 3D e passados a pincel (cine_quadro.gdshader).
## No fim a página inteira queima e mostra o mundo. Quem decide quando tocar é scripts/ordem/cena_da_irma.gd.
## Pinturas em assets/cinematica (i1 a i4) e trilha em irma.ogg, já no tempo daqui (tools/cinematica/trilha_irma.py):
## mudou um tempo de QUADROS? Gere a trilha de novo.
extends Control

signal acabou
## A página inteira já passou (ou foi pulada). Com `espera_grupo`, ela fica na tela até alguém chamar soltar().
signal viu

const Cinematica = preload("res://scripts/cinematica.gd")
const Tema = preload("res://scripts/tema.gd")
const Boneco = preload("res://scripts/boneco.gd")
const PASTA := "res://assets/cinematica/"
const TRILHA := PASTA + "irma.ogg"
const SOMBREADOR := preload("res://scripts/cine_quadro.gdshader")

## Quando a página inteira aparece, quando começa a queimar e quanto a queima dura (s).
const INTEIRA := 26.8
const QUEIMA_EM := 28.4
const QUEIMA_S := 1.4
## Antes disso (s) um toque ainda é do golpe que estava em curso quando a página abriu.
const CARENCIA := 1.0
## Quanto a câmera chega perto do quadro da vez, e quanto demora para ir de um ao outro (s).
const PERTO := 1.14
const VIAGEM := 1.1
const TINTA := 0.0085
## Pontos da filmagem dos jogadores por ponto da tela: a pincelada fica fina sem perder o desenho deles.
const NITIDEZ := 1.6

## Cada quadro: quando entra (s), de que lado vem, os cantos na página (do alto à esquerda, no sentido do relógio), a câmera
## no início e no fim (desvio x, desvio y, zoom), quanto a frente cresce e o ponto em que ela se prende ao fundo (como em
## cinematica.gd), a névoa e as falas: [texto, segundo, ponto da página, âncora da caixa nesse ponto, largura].
const QUADROS := [
	{"arte": "i1_ordem", "em": 0.5, "vem": Vector2(-1, 0),
		"cantos": [Vector2(0.018, 0.030), Vector2(0.395, 0.030), Vector2(0.355, 0.473), Vector2(0.018, 0.490)],
		"cam": [Vector3(0.0, 0.0, 1.03), Vector3(0.02, 0.0, 1.10)], "perto": Vector2(1.0, 1.07), "pivo": Vector2(0.3, 1.0),
		"nevoa": Color(0.45, 0.5, 0.68, 0.4), "calor": 0.5, "queima": Vector2(0.4, 0.4),
		"falas": [
			["A Ordem do Pavio Apagado passou a temporada apagando as suas torres.", 1.1, Vector2(0.030, 0.050), Vector2(0, 0), 420.0],
			["Esta noite, vem quem dá as ordens.", 4.6, Vector2(0.030, 0.468), Vector2(0, 1), 420.0]]},
	{"arte": "i2_alvorem", "em": 7.0, "vem": Vector2(0, -1),
		"cantos": [Vector2(0.407, 0.030), Vector2(0.982, 0.030), Vector2(0.982, 0.442), Vector2(0.367, 0.4725)],
		"cam": [Vector3(0.02, 0.01, 1.12), Vector3(-0.01, 0.0, 1.04)], "perto": Vector2(1.04, 1.0), "pivo": Vector2(0.75, 1.0),
		"nevoa": Color(0.66, 0.72, 0.82, 0.55), "calor": 0.4, "queima": Vector2(0.5, 0.6),
		"falas": [
			["A Irmã Calada tocava o sino de Alvorém.", 7.6, Vector2(0.418, 0.050), Vector2(0, 0), 250.0],
			["Na noite em que a névoa levou a vila, ela parou de tocar e nunca mais falou.", 10.2, Vector2(0.392, 0.450), Vector2(0, 1), 340.0]]},
	{"arte": "i3_gesto", "em": 14.6, "vem": Vector2(0, 1),
		"cantos": [Vector2(0.018, 0.510), Vector2(0.325, 0.4947), Vector2(0.365, 0.970), Vector2(0.018, 0.970)],
		"cam": [Vector3(0.0, 0.0, 1.02), Vector3(0.0, -0.01, 1.12)], "perto": Vector2(1.0, 1.08), "pivo": Vector2(0.5, 1.0),
		"nevoa": Color(0.3, 0.34, 0.48, 0.3), "calor": 0.55, "queima": Vector2(0.5, 0.5),
		"falas": [
			["Ela acredita que cada badalada fere alguma coisa lá embaixo.", 15.3, Vector2(0.030, 0.868), Vector2(0, 1), 270.0],
			["Veio calar o último sino.", 18.9, Vector2(0.352, 0.950), Vector2(1, 1), 320.0]]},
	{"arte": "i4_confronto", "em": 20.6, "vem": Vector2(1, 0), "vivos": true,
		"cantos": [Vector2(0.337, 0.494), Vector2(0.982, 0.462), Vector2(0.982, 0.970), Vector2(0.377, 0.970)],
		"cam": [Vector3(0.0, 0.0, 1.03), Vector3(0.015, 0.0, 1.10)], "perto": Vector2(1.0, 1.0), "pivo": Vector2(0.5, 1.0),
		"nevoa": Color(0.45, 0.5, 0.68, 0.35), "calor": 0.4, "queima": Vector2(0.55, 0.5),
		"falas": [
			["Sem o sino, a névoa leva Vaurel.", 21.3, Vector2(0.353, 0.512), Vector2(0, 0), 420.0],
			["Detenham a Irmã Calada, e talvez ela conte o que sabe.", 23.5, Vector2(0.972, 0.950), Vector2(1, 1), 340.0]]},
]
## Onde cada jogador fica no último quadro (x para a direita e z para a frente dele, m): o desta tela primeiro. Todos de
## costas, virados para ela.
const LUGARES := [Vector2(-0.55, 0.0), Vector2(-1.75, -0.4), Vector2(-2.85, -1.2), Vector2(2.0, -1.1), Vector2(3.0, -1.7), Vector2(-1.75, -2.5)]
const OLHO := Vector3(0.0, 1.55, 3.7)
const MIRA := Vector3(0.0, 1.3, -3.0)
const LENTE := 34.0
const ELA := Vector3(1.1, 0.0, -6.5)
## A entrada deles: o quadro abre com o grupo já andando para ela, cada um no seu passo; param e ficam imóveis, como o
## resto do desenho. De quão longe vêm (m), a velocidade (m/s), o atraso de cada um (s), quanto dura a freada e quanto o
## último leva para assentar os pés (s).
const LONGE := 2.6
const PASSO := 1.55
const ATRASO := [0.0, 0.35, 0.75, 0.5, 0.95, 0.2]
const FREADA := 0.5
const ASSENTA := 0.7

var ativo := false
## No coop, ninguém volta para o mundo antes dos outros.
var espera_grupo := false
var _t := 0.0
var _solta := false
var _avisou := false
var _so_espera := false
var _ruido: ImageTexture
var _folha: ColorRect
var _pagina: Control
var _quadros: Array = []
var _caixas: Array = []  # [caixa, segundo em que entra]
var _filme: SubViewport
var _gente: Array = []  # [pivô, lugar, rumo, segundo em que chega]
var _congelados := false
var _imoveis := 0.0
var _dica: Label
var _espera: Label
var _som: AudioStreamPlayer


## Existe tudo o que a cena precisa? Sem as pinturas ela não passa, e a noite começa como sempre.
static func pronta() -> bool:
	for q in QUADROS:
		if not ResourceLoader.exists(PASTA + String(q["arte"]) + "_fundo.webp"):
			return false
	return ResourceLoader.exists(TRILHA)


## Começa a ler as pinturas em segundo plano, para a página abrir sem engasgar.
static func adiantar() -> void:
	for q in QUADROS:
		for camada in ["_fundo.webp", "_frente.webp"]:
			var caminho: String = PASTA + String(q["arte"]) + camada
			if ResourceLoader.exists(caminho) and not ResourceLoader.has_cached(caminho):
				ResourceLoader.load_threaded_request(caminho)


## Solta as pinturas que foram pedidas e a página não chegou a usar: sem isso ficam na memória até o jogo fechar.
static func largar() -> void:
	for q in QUADROS:
		for camada in ["_fundo.webp", "_frente.webp"]:
			var caminho: String = PASTA + String(q["arte"]) + camada
			if ResourceLoader.load_threaded_get_status(caminho) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_get(caminho)


static func duracao() -> float:
	return QUEIMA_EM + QUEIMA_S


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_folha = ColorRect.new()
	_folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_folha)
	_pagina = Control.new()
	_pagina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_pagina)
	_dica = _letreiro(18, HORIZONTAL_ALIGNMENT_RIGHT)
	var por_dica := func(): _dica.text = Game.com_teclas("{avancar}: próximo quadro  ·  {pause}: pular")
	por_dica.call()
	Game.teclas_mudaram.connect(por_dica)
	_espera = _letreiro(24, HORIZONTAL_ALIGNMENT_CENTER)
	_som = AudioStreamPlayer.new()
	_som.bus = "Musica"
	_som.volume_db = -5.0
	add_child(_som)
	visible = false


func _letreiro(tam: int, lado: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = lado
	l.add_theme_font_override("font", Tema.fonte())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.85))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


## Começa a página. `visuais`: um Dictionary de main._visual_de por jogador, o desta tela primeiro.
func tocar(visuais: Array) -> void:
	_abrir()
	if _ruido == null:
		_ruido = Cinematica._fazer_ruido()
	_folha.color = Color(0.045, 0.035, 0.04)
	get_viewport().disable_3d = true
	_filmar(visuais)
	for q in QUADROS:
		_montar(q)
	_som.stream = load(TRILHA)
	_som.play()
	_desenhar()


## Quem não vê cenas (Opções) espera os outros com a tela escura e um aviso.
func so_esperar() -> void:
	_abrir()
	_so_espera = true
	_folha.color = Color(0.03, 0.025, 0.03, 0.78)
	_t = QUEIMA_EM
	_desenhar()


func _abrir() -> void:
	ativo = true
	visible = true
	_t = 0.0
	_solta = false
	_avisou = false
	_so_espera = false


## Um mundo só dos jogadores, de costas e iluminados pelo sino, para o último quadro.
func _filmar(visuais: Array) -> void:
	_filme = SubViewport.new()
	_filme.own_world_3d = true
	_filme.transparent_bg = true
	_filme.msaa_3d = Viewport.MSAA_4X
	_filme.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_congelados = false
	_imoveis = 0.0
	_gente = []
	add_child(_filme)
	var amb := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.34, 0.4, 0.62)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment = e
	_filme.add_child(amb)
	# o clarão da vila bate nas costas deles; a lua desenha o contorno do lado de lá
	for luz in [[Color(1.0, 0.6, 0.32), 0.8, Vector3(-16, -38, 0)], [Color(0.55, 0.68, 1.0), 1.1, Vector3(-24, 152, 0)]]:
		var l := DirectionalLight3D.new()
		l.light_color = luz[0]
		l.light_energy = luz[1]
		l.rotation_degrees = luz[2]
		_filme.add_child(l)
	var cam := Camera3D.new()
	cam.fov = LENTE
	_filme.add_child(cam)
	cam.look_at_from_position(OLHO, MIRA)
	for i in mini(visuais.size(), LUGARES.size()):
		var pivo := Node3D.new()
		var lugar := Vector3(LUGARES[i].x, 0, LUGARES[i].y)
		pivo.position = lugar
		_filme.add_child(pivo)
		var feito: Dictionary = Boneco.montar(pivo, visuais[i])
		var para := (ELA - lugar).normalized()
		pivo.rotation.y = atan2(-para.x, -para.z) + (0.0 if feito["tripo"] else PI)
		if feito["pose"] != null:
			feito["pose"].guarda = ""
			_gente.append([pivo, lugar, para, _comeco_dos_vivos() + float(ATRASO[i]) + LONGE / PASSO])
	_dirigir(0.0)


## O grupo chega andando e para diante dela. As pernas seguem o chão que o pivô anda (corpo.gd).
func _dirigir(delta: float) -> void:
	if _filme == null or _congelados:
		return
	var no_lugar := _t > _comeco_dos_vivos()
	for g in _gente:
		# anda no mesmo passo e só freia no fim: a freada gasta metade do chão no mesmo tempo
		var falta: float = float(g[3]) + FREADA * 0.5 - _t
		var resta := PASSO * (falta - FREADA * 0.5) if falta > FREADA else PASSO * 0.5 * maxf(falta, 0.0) * maxf(falta, 0.0) / FREADA
		g[0].position = g[1] - g[2] * minf(resta, LONGE + 2.0)
		no_lugar = no_lugar and falta <= 0.0
	_filme.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _t > _comeco_dos_vivos() - 0.1 else SubViewport.UPDATE_DISABLED
	_imoveis = _imoveis + delta if no_lugar else 0.0
	if _imoveis > ASSENTA:
		_congelados = true
		_filme.process_mode = Node.PROCESS_MODE_DISABLED
		_filme.render_target_update_mode = SubViewport.UPDATE_ONCE


func _montar(d: Dictionary) -> void:
	# o lugar vazio, que mostra desde o começo quantos quadros a página tem
	var vaga := Polygon2D.new()
	vaga.color = Color(0.085, 0.07, 0.078)
	_pagina.add_child(vaga)
	_pagina.move_child(vaga, 0)
	var q := ColorRect.new()
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = SOMBREADOR
	var fundo := Cinematica._textura(PASTA + String(d["arte"]) + "_fundo.webp")
	var frente := Cinematica._textura(PASTA + String(d["arte"]) + "_frente.webp")
	m.set_shader_parameter("ruido", _ruido)
	m.set_shader_parameter("fundo", fundo)
	m.set_shader_parameter("frente", frente)
	m.set_shader_parameter("tem_frente", frente != null)
	m.set_shader_parameter("aspecto_arte", float(fundo.get_width()) / fundo.get_height())
	m.set_shader_parameter("nevoa", d["nevoa"])
	m.set_shader_parameter("nevoa_topo", 0.45)
	m.set_shader_parameter("calor", d["calor"])
	m.set_shader_parameter("queima_centro", d["queima"])
	m.set_shader_parameter("quadro", true)
	m.set_shader_parameter("tinta", TINTA * 2.0)
	if d.has("vivos") and _filme != null:
		m.set_shader_parameter("tem_vivos", true)
		m.set_shader_parameter("vivos", _filme.get_texture())
	q.material = m
	_pagina.add_child(q)
	_quadros.append([q, vaga])
	for f in d["falas"]:
		var caixa := Panel.new()
		caixa.add_theme_stylebox_override("panel", Cinematica._papel())
		caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Label.new()
		l.text = String(f[0])
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_override("font", Tema.fonte(false, 600))
		l.add_theme_font_size_override("font_size", 24)
		l.add_theme_color_override("font_color", Color(0.17, 0.1, 0.06))
		caixa.add_child(l)
		add_child(caixa)
		_caixas.append([caixa, l, f])


func _process(delta: float) -> void:
	if not ativo:
		return
	_t += delta
	if _t >= QUEIMA_EM and not _avisou:
		_avisou = true
		viu.emit()
	if espera_grupo and not _solta:
		_t = minf(_t, QUEIMA_EM)
	if _som.playing and absf(_som.get_playback_position() - _t) > 0.35 and _t < QUEIMA_EM:
		_som.seek(_t)
	if vila_a_vista():
		get_viewport().disable_3d = false
	_dirigir(delta)
	if _t >= duracao() or (_so_espera and _solta):
		terminar()
		return
	_desenhar()


static func _comeco_dos_vivos() -> float:
	return float(QUADROS[-1]["em"])


## A página já vai queimar e o mundo aparece por trás?
func vila_a_vista() -> bool:
	return ativo and _t > QUEIMA_EM + 0.05


## Onde a câmera da página está em `t`: [centro (fração da página), zoom]. Anda do quadro anterior para o da vez.
static func _olhar(t: float) -> Array:
	var pontos := [[0.0, Vector2(0.5, 0.5), 1.0]]
	for q in QUADROS:
		pontos.append([float(q["em"]), _meio(q["cantos"]), PERTO])
	pontos.append([INTEIRA, Vector2(0.5, 0.5), 1.0])
	var onde: Vector2 = pontos[0][1]
	var zoom: float = pontos[0][2]
	for p in pontos:
		var k := smoothstep(0.0, 1.0, clampf((t - float(p[0]) + 0.15) / VIAGEM, 0.0, 1.0))
		onde = onde.lerp(p[1], k)
		zoom = lerpf(zoom, p[2], k)
	return [onde, zoom]


static func _meio(cantos: Array) -> Vector2:
	return (cantos[0] + cantos[1] + cantos[2] + cantos[3]) / 4.0


## Põe a página no lugar para o instante atual.
func _desenhar() -> void:
	var tela := get_viewport().get_visible_rect().size
	size = tela
	_folha.size = tela
	_dica.size = Vector2(560, 24)
	_dica.position = Vector2(tela.x - 584, tela.y - 30)
	_dica.visible = not _so_espera and _t < QUEIMA_EM
	_espera.visible = espera_grupo and not _solta and _t >= QUEIMA_EM
	_espera.text = "Esperando o grupo terminar de ver a cena"
	_espera.size = Vector2(tela.x, 34)
	_espera.position = Vector2(0, tela.y * 0.5 - 17 if _so_espera else tela.y - 40)
	if _so_espera:
		return
	var queima := clampf((_t - QUEIMA_EM) / QUEIMA_S, 0.0, 1.0)
	_folha.color.a = 1.0 - smoothstep(0.3, 0.75, queima)
	var olhar := _olhar(_t)
	var zoom: float = olhar[1]
	# a página nunca mostra o lado de fora dela
	var folga := (zoom - 1.0) * 0.5 / zoom
	var centro: Vector2 = (olhar[0] as Vector2).clamp(Vector2(0.5 - folga, 0.5 - folga), Vector2(0.5 + folga, 0.5 + folga))
	_pagina.size = tela
	_pagina.scale = Vector2(zoom, zoom)
	_pagina.position = tela * 0.5 - centro * tela * zoom
	for i in QUADROS.size():
		_por_quadro(QUADROS[i], _quadros[i], tela, queima, i)
	for c in _caixas:
		_por_fala(c, tela, queima)


func _por_quadro(d: Dictionary, nos: Array, tela: Vector2, queima: float, i: int) -> void:
	var cantos: Array = d["cantos"]
	var de := Vector2(minf(cantos[0].x, cantos[3].x), minf(cantos[0].y, cantos[1].y))
	var ate := Vector2(maxf(cantos[1].x, cantos[2].x), maxf(cantos[2].y, cantos[3].y))
	var vaga: Polygon2D = nos[1]
	vaga.polygon = PackedVector2Array(cantos.map(func(c: Vector2) -> Vector2: return c * tela))
	vaga.color.a = clampf(_t / 0.5, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.3, queima))
	var q: ColorRect = nos[0]
	var t := _t - float(d["em"])
	q.visible = t >= 0.0
	if not q.visible:
		return
	# chega de fora, bate no lugar e treme um instante
	var e := clampf(t / 0.32, 0.0, 1.0)
	var entrou := 1.0 - pow(1.0 - e, 3.0)
	var baque := maxf(t - 0.27, 0.0)
	var pulo := sin(baque * 55.0) * 7.0 * exp(-baque * 9.0) if e >= 0.85 else 0.0
	var vem: Vector2 = d["vem"]
	q.size = (ate - de) * tela
	q.position = de * tela + vem * tela * 0.75 * (1.0 - entrou) + vem.abs() * pulo
	var m: ShaderMaterial = q.material
	var forma := PackedVector2Array(cantos.map(func(c: Vector2) -> Vector2: return (c - de) / (ate - de)))
	m.set_shader_parameter("cantos", forma)
	m.set_shader_parameter("aspecto_tela", q.size.x / q.size.y)
	m.set_shader_parameter("tempo", _t + 10.0 + i * 7.0)
	var s := clampf(t / 9.0, 0.0, 1.0)
	s = lerpf(s, s * s * (3.0 - 2.0 * s), 0.5)
	Cinematica._mover(m, (d["cam"][0] as Vector3).lerp(d["cam"][1], s), d, s)
	m.set_shader_parameter("clarao", clampf(1.0 - baque / 0.25, 0.0, 1.0) * 0.4 * float(e >= 0.85))
	m.set_shader_parameter("queima", queima)
	if d.has("vivos") and _filme != null:
		var pontos := Vector2i((q.size * NITIDEZ * get_viewport().get_final_transform().get_scale()).max(Vector2(64, 64)))
		if (_filme.size - pontos).length() > 2.0:
			_filme.size = pontos
			if _congelados:
				_filme.render_target_update_mode = SubViewport.UPDATE_ONCE
		# pregados na pintura: andam e crescem junto com ela
		var de_: Vector3 = d["cam"][0]
		var cam := de_.lerp(d["cam"][1], s)
		var corte: float = minf(1.0, m.get_shader_parameter("aspecto_tela") / m.get_shader_parameter("aspecto_arte"))
		m.set_shader_parameter("cam_vivos", Vector3((cam.x - de_.x) * de_.z / corte, (cam.y - de_.y) * de_.z, cam.z / de_.z))


func _por_fala(c: Array, tela: Vector2, queima: float) -> void:
	var caixa: Panel = c[0]
	var l: Label = c[1]
	var f: Array = c[2]
	var a := clampf((_t - float(f[1])) / 0.4, 0.0, 1.0) * (1.0 - clampf(queima * 4.0, 0.0, 1.0))
	caixa.visible = a > 0.0
	if a <= 0.0:
		return
	var fonte := l.get_theme_font("font")
	var tam := l.get_theme_font_size("font_size")
	var texto := tr(l.text)
	# a caixa fecha na linha mais comprida, em qualquer idioma
	var par := TextParagraph.new()
	par.width = float(f[4])
	par.add_string(texto, fonte, tam)
	var larg := 0.0
	for i in par.get_line_count():
		larg = maxf(larg, par.get_line_width(i))
	larg = ceilf(larg) + 4.0
	var alt := par.get_size().y + 2.0
	l.position = Vector2(20, 8)
	l.size = Vector2(larg, alt)
	caixa.size = Vector2(larg + 40.0, alt + 18.0)
	# a caixa acompanha a página, mas a letra não cresce com ela: continua nítida
	var ponto := _pagina.position + (f[2] as Vector2) * tela * _pagina.scale.x
	var ancora: Vector2 = f[3]
	var lado := 1.0 if ancora.x > 0.5 else -1.0
	caixa.position = ponto - ancora * caixa.size + Vector2(lado * 22.0 * (1.0 - a), 0)
	caixa.modulate.a = a


## Já está na tela há tempo bastante para um toque ser de quem lê?
func lida() -> bool:
	return _t >= CARENCIA


## Vai para o próximo quadro; depois do último, para o fim.
func avancar() -> void:
	if not ativo:
		return
	for q in QUADROS:
		if float(q["em"]) > _t:
			_ir(float(q["em"]))
			return
	_ir(QUEIMA_EM)


func pular() -> void:
	if ativo:
		_ir(QUEIMA_EM)


func _ir(t: float) -> void:
	if t <= _t:
		return
	_t = t
	if _som.playing:
		_som.seek(minf(t, QUEIMA_EM))


## O grupo todo viu: a página de quem esperava queima agora.
func soltar() -> void:
	_solta = true
	_t = maxf(_t, QUEIMA_EM)


## A partida acabou no meio da cena (o anfitrião saiu): o 3D não pode ficar desligado.
func _exit_tree() -> void:
	if ativo and get_viewport() != null:
		get_viewport().disable_3d = false


func terminar() -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	espera_grupo = false
	_som.stop()
	_som.stream = null
	get_viewport().disable_3d = false
	for n in _quadros:
		n[0].queue_free()
		n[1].queue_free()
	for c in _caixas:
		c[0].queue_free()
	_quadros = []
	_caixas = []
	if _filme != null:
		_filme.queue_free()
		_filme = null
		_gente = []
	acabou.emit()
