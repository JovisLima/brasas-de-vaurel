## Cinemática de abertura da temporada: oito cenas pintadas que contam a história de Vaurel, animadas com
## profundidade (fundo e frente separados), névoa, brasas, uma página em quadrinhos com três colossos e a
## narração em texto. A última cena queima como papel e mostra a vila de verdade (scripts/cenas.gd segue dali).
## Pinturas em assets/cinematica (<cena>_fundo e <cena>_frente) e trilha única em abertura.ogg, já no tempo
## das cenas (tools/cinematica/trilha.py). Mudou a duração de uma cena aqui? Gere a trilha de novo.
extends Control

signal acabou

const Tema = preload("res://scripts/tema.gd")
const PASTA := "res://assets/cinematica/"
const TRILHA := PASTA + "abertura.ogg"
const LOGO := "res://assets/marca/logo.png"
const SOMBREADOR := preload("res://scripts/cine_quadro.gdshader")
## Segundos em que uma cena queima e mostra a seguinte (dentro da duração dela).
const TROCA := 1.3
## Quanto tempo antes do fim a vila 3D volta a ser desenhada por baixo da última cena.
const VOLTA_3D := 2.4

## Cada cena: câmera do fundo no início e no fim ("de"/"ate" = desvio x, desvio y, zoom). A frente cresce mais que
## o fundo ("perto" = quantas vezes, no início e no fim) presa ao "pivo", o ponto da pintura em que as duas camadas
## se tocam (o pé do arco, a ponta da ponte); "anda" solta a frente desse ponto (desvio no início e no fim).
## "corte": em vez de queimar, anoitece e é cortada pelo clarão da cena seguinte ("clarao").
## "lado": onde fica a caixa de texto (-1 esquerda, 1 direita, 0 centro); "topo" põe a caixa no alto.
const CENAS := [
	{"arte": "01_sino_mae", "dura": 9.0, "lado": -1, "texto": "Houve um tempo em que o Sino-Mãe cantava sobre Vaurel, e a névoa dormia no fundo do mundo.",
		"de": Vector3(-0.03, 0.0, 1.10), "ate": Vector3(0.03, -0.02, 1.16), "perto": Vector2(1.0, 1.07), "pivo": Vector2(0.69, 0.66),
		"calor": 0.12, "brasas": 26, "corte": true},
	{"arte": "02_rachadura", "dura": 7.0, "lado": -1, "texto": "Numa noite sem vento, ele se partiu.", "clarao": true, "treme": 1.0,
		"de": Vector3(0.03, -0.02, 1.16), "ate": Vector3(0.0, 0.0, 1.05), "perto": Vector2(1.0, 1.14), "pivo": Vector2(0.69, 0.1),
		"calor": 0.45, "brasas": 90, "queima": Vector2(0.68, 0.35)},
	{"arte": "03_nevoa", "dura": 8.5, "lado": -1, "topo": true, "texto": "A névoa subiu. E dentro dela vieram os Enfumados, que só querem apagar o que ainda brilha.",
		"de": Vector3(0.0, -0.02, 1.06), "ate": Vector3(0.0, 0.0, 1.12), "perto": Vector2(1.02, 1.12), "pivo": Vector2(0.0, 1.0), "anda": [Vector2(0.0, -0.07), Vector2(0.0, 0.0)],
		"nevoa": Color(0.62, 0.67, 0.76, 0.6), "nevoa_topo": 0.25, "ondula": 0.005, "calor": 0.3, "brasas": 0, "queima": Vector2(0.5, 1.0)},
	{"pagina": ["04a_carapacu", "04b_tecelao", "04c_arauto"], "dura": 9.5, "lado": 0, "texto": "Atrás deles, os colossos."},
	{"arte": "05_estilhaco", "dura": 8.5, "lado": -1, "topo": true, "texto": "Mas um estilhaço do sino caiu numa chapada. E continuou aceso.",
		"de": Vector3(0.0, 0.0, 1.03), "ate": Vector3(0.015, 0.02, 1.14), "perto": Vector2(1.0, 1.08), "pivo": Vector2(0.65, 1.0),
		"nevoa": Color(0.42, 0.5, 0.66, 0.35), "nevoa_topo": 0.3, "calor": 0.5, "brasas": 40, "queima": Vector2(0.55, 0.5)},
	{"arte": "06_vila", "dura": 8.5, "lado": -1, "topo": true, "texto": "Em volta dele, os que sobraram ergueram uma vila e um novo sino: o Sino-Brasa.",
		"de": Vector3(0.0, 0.03, 1.14), "ate": Vector3(0.0, -0.025, 1.08), "perto": Vector2(1.0, 1.035), "pivo": Vector2(0.6, 0.3),
		"calor": 0.3, "brasas": 45, "queima": Vector2(0.6, 0.45)},
	{"arte": "07_silencio", "dura": 8.5, "lado": -1, "texto": "Só que toda noite, no fundo da névoa, algo sem voz escuta.",
		"de": Vector3(0.0, 0.0, 1.04), "ate": Vector3(0.0, 0.01, 1.10), "perto": Vector2(0.97, 1.07), "pivo": Vector2(0.62, 0.45), "anda": [Vector2(0.0, -0.05), Vector2(0.0, 0.0)],
		"nevoa": Color(0.3, 0.36, 0.48, 0.5), "nevoa_topo": 0.45, "ondula": 0.006, "calor": 0.5, "brasas": 0, "queima": Vector2(0.37, 0.4)},
	{"arte": "08_viajante", "dura": 14.0, "lado": 1, "texto": "O último sino ainda toca. E agora ele conta com você.", "logo": 7.0,
		"de": Vector3(-0.01, 0.0, 1.04), "ate": Vector3(0.02, -0.02, 1.16), "perto": Vector2(1.0, 1.10), "pivo": Vector2(0.6, 0.42),
		"nevoa": Color(0.62, 0.52, 0.55, 0.35), "nevoa_topo": 0.5, "ondula": 0.0016, "calor": 0.35, "brasas": 45, "queima": Vector2(0.6, 0.35)},
]
## Página dos colossos: quando cada quadro entra (s), de que lado vem, recorte na tela, nome, câmera (início e fim),
## pivô da frente e a névoa do bioma.
const QUADROS := [
	{"em": 0.35, "vem": -1.0, "de": -0.06, "ate": 0.355, "nome": "Carapaçu", "cam": [Vector3(0.0, 0.0, 1.04), Vector3(0.0, 0.0, 1.10)],
		"perto": Vector2(1.0, 1.09), "pivo": Vector2(0.5, 0.8), "nevoa": Color(0.86, 0.91, 0.97, 0.6)},
	{"em": 1.95, "vem": 1.0, "de": 0.365, "ate": 0.655, "nome": "O Tecelão de Cinza", "cam": [Vector3(0.0, -0.05, 1.12), Vector3(0.0, -0.07, 1.2)],
		"perto": Vector2(1.0, 1.1), "pivo": Vector2(0.5, 0.55), "nevoa": Color(0.3, 0.16, 0.12, 0.5)},
	{"em": 3.55, "vem": -1.0, "de": 0.665, "ate": 1.06, "nome": "Arauto de Ferrugem", "cam": [Vector3(0.04, 0.02, 1.3), Vector3(0.05, 0.02, 1.38)],
		"perto": Vector2(1.0, 1.1), "pivo": Vector2(0.6, 0.78), "nevoa": Color(0.72, 0.46, 0.3, 0.45)},
]
const INCLINA := 0.09

var ativo := false
var _i := 0
var _t := 0.0  # tempo dentro da cena
var _atual: Array = []  # quadros (ColorRect) da cena na tela
var _seguinte: Array = []  # os da próxima, já por baixo enquanto a atual queima
var _nomes: Array = []
var _ruido: ImageTexture
var _palco: Control
var _brasas: CPUParticles2D
var _caixa: Panel
var _fala: Label
var _logo: TextureRect
var _dica: Label
var _som: AudioStreamPlayer
var _treme := 0.0


## Existe tudo o que a cinemática precisa? (sem as pinturas, a abertura antiga toca sozinha)
static func pronta() -> bool:
	return ResourceLoader.exists(PASTA + "01_sino_mae_fundo.webp") and ResourceLoader.exists(TRILHA)


static func duracao() -> float:
	return comeco(CENAS.size())


## Segundo da trilha em que a cena `n` começa.
static func comeco(n: int) -> float:
	var s := 0.0
	for k in n:
		s += float(CENAS[k]["dura"])
	return s


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	_palco = Control.new()
	_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_palco)
	_brasas = _criar_brasas()
	add_child(_brasas)
	_caixa = Panel.new()
	_caixa.add_theme_stylebox_override("panel", _papel())
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fala = Label.new()
	_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fala.add_theme_font_override("font", Tema.fonte(false, 600))
	_fala.add_theme_font_size_override("font_size", 31)
	_fala.add_theme_color_override("font_color", Color(0.17, 0.1, 0.06))
	_caixa.add_child(_fala)
	add_child(_caixa)
	_logo = TextureRect.new()
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_logo)
	_dica = Label.new()
	var por_dica := func(): _dica.text = Game.com_teclas("{avancar}: próxima cena  ·  {pause}: pular")
	por_dica.call()
	Game.teclas_mudaram.connect(por_dica)
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dica.add_theme_font_override("font", Tema.fonte())
	_dica.add_theme_font_size_override("font_size", 18)
	_dica.add_theme_color_override("font_color", Color(0.95, 0.9, 0.8, 0.75))
	_dica.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_dica.add_theme_constant_override("outline_size", 5)
	add_child(_dica)
	_som = AudioStreamPlayer.new()
	_som.bus = "Musica"
	_som.volume_db = -5.0
	add_child(_som)
	visible = false


## Caixa de narração: papel de quadrinho com contorno de tinta.
static func _papel() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.93, 0.86, 0.72, 0.96)
	s.border_color = Color(0.1, 0.06, 0.04)
	s.set_border_width_all(3)
	s.skew = Vector2(0.06, 0.0)
	s.shadow_color = Color(0, 0, 0, 0.45)
	s.shadow_size = 8
	s.shadow_offset = Vector2(3, 5)
	return s


func _criar_brasas() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = load("res://assets/efeitos/fx_brasa.png")
	p.material = CanvasItemMaterial.new()
	(p.material as CanvasItemMaterial).blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.direction = Vector2(0.35, -1)
	p.spread = 30.0
	p.gravity = Vector2(8, -14)
	p.initial_velocity_min = 30.0
	p.initial_velocity_max = 120.0
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.lifetime = 6.0
	p.preprocess = 5.0
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0))
	curva.add_point(Vector2(0.2, 1))
	curva.add_point(Vector2(1, 0))
	p.scale_amount_curve = curva
	p.color = Color(1.0, 0.72, 0.4, 0.9)
	p.emitting = false
	return p


## A última cena já está queimando e dá para ver o mundo 3D por trás?
func vila_a_vista() -> bool:
	return ativo and _i == CENAS.size() - 1 and _t > float(CENAS[_i]["dura"]) - VOLTA_3D


## O ruído da névoa e da borda que queima (o mosaico.gd usa o mesmo).
static func _fazer_ruido() -> ImageTexture:
	var fn := FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	return ImageTexture.create_from_image(fn.get_seamless_image(256, 256))


func tocar() -> void:
	if _ruido == null:
		_ruido = _fazer_ruido()
		_logo.texture = load(LOGO)
	ativo = true
	visible = true
	get_viewport().disable_3d = true
	_som.stream = load(TRILHA)
	_som.play()
	_i = 0
	_entrar(_montar(0))


## Texturas da cena `n`, uma por camada.
func _artes(n: int) -> Array:
	var c: Dictionary = CENAS[n]
	return c["pagina"] if c.has("pagina") else [c["arte"]]


## Pede as pinturas da cena ao carregador em segundo plano, para a troca não engasgar.
func _adiantar(n: int) -> void:
	if n >= CENAS.size():
		return
	for a in _artes(n):
		for parte in ["_fundo", "_frente"]:
			var caminho: String = PASTA + String(a) + parte + ".webp"
			if ResourceLoader.exists(caminho) and ResourceLoader.load_threaded_get_status(caminho) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				ResourceLoader.load_threaded_request(caminho)


static func _textura(caminho: String) -> Texture2D:
	if not ResourceLoader.exists(caminho):
		return null
	if ResourceLoader.load_threaded_get_status(caminho) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(caminho)
	return load(caminho)


func _montar(n: int) -> Array:
	var c: Dictionary = CENAS[n]
	var lista: Array = []
	if c.has("pagina"):
		var folha := ColorRect.new()
		folha.color = Color(0.045, 0.035, 0.04)
		folha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		folha.set_meta("folha", true)
		_palco.add_child(folha)
		_palco.move_child(folha, 0)
		lista.append(folha)
	var base := lista.size()
	for a in _artes(n):
		var q := ColorRect.new()
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new()
		m.shader = SOMBREADOR
		var fundo := _textura(PASTA + String(a) + "_fundo.webp")
		var frente := _textura(PASTA + String(a) + "_frente.webp")
		m.set_shader_parameter("ruido", _ruido)
		m.set_shader_parameter("fundo", fundo)
		m.set_shader_parameter("frente", frente)
		m.set_shader_parameter("tem_frente", frente != null)
		if fundo != null:
			m.set_shader_parameter("aspecto_arte", float(fundo.get_width()) / fundo.get_height())
		m.set_shader_parameter("nevoa", c.get("nevoa", Color(0, 0, 0, 0)))
		m.set_shader_parameter("nevoa_topo", c.get("nevoa_topo", 0.5))
		m.set_shader_parameter("ondula", c.get("ondula", 0.0))
		m.set_shader_parameter("calor", c.get("calor", 0.2))
		m.set_shader_parameter("queima_centro", c.get("queima", Vector2(0.5, 0.5)))
		q.material = m
		_palco.add_child(q)
		_palco.move_child(q, lista.size())  # a cena nova nasce por baixo da que está queimando
		lista.append(q)
	if c.has("pagina"):
		for k in QUADROS.size():
			var l := Label.new()
			l.text = String(QUADROS[k]["nome"])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.add_theme_font_override("font", Tema.fonte(true, 700))
			l.add_theme_font_size_override("font_size", 30)
			l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.62))
			l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02))
			l.add_theme_constant_override("outline_size", 12)
			lista[base + k].add_child(l)
			_nomes.append(l)
	return lista


func _entrar(quadros: Array) -> void:
	for q in _atual:
		q.queue_free()
	_atual = quadros
	_seguinte = []
	_t = 0.0
	var c: Dictionary = CENAS[_i]
	if not c.has("pagina"):
		_nomes.clear()
	_fala.text = String(c["texto"])
	_treme = float(c.get("treme", 0.0))
	var n := int(c.get("brasas", 0))
	_brasas.emitting = n > 0
	if n > 0:
		_brasas.amount = n
	_adiantar(_i + 1)


func _process(delta: float) -> void:
	if not ativo:
		return
	_t += delta
	var dura := float(CENAS[_i]["dura"])
	var ultima := _i == CENAS.size() - 1
	# a trilha manda: se um engasgo atrasou a imagem, o som volta para o tempo dela
	if _som.playing and absf(_som.get_playback_position() - comeco(_i) - _t) > 0.35:
		_som.seek(comeco(_i) + _t)
	if ultima:
		if vila_a_vista():
			get_viewport().disable_3d = false
	elif _t > dura - TROCA and _seguinte.is_empty() and not CENAS[_i].has("corte"):
		_seguinte = _montar(_i + 1)
	if _t >= dura:
		if ultima:
			terminar()
			return
		_i += 1
		var sobra := _t - dura
		_entrar(_montar(_i) if _seguinte.is_empty() else _seguinte)
		_t = sobra
	_desenhar()


## Põe cada camada no lugar para o instante atual.
func _desenhar() -> void:
	var tela := get_viewport().get_visible_rect().size
	size = tela
	_palco.size = tela
	var c: Dictionary = CENAS[_i]
	var dura := float(c["dura"])
	var tremor := Vector2.ZERO
	if _treme > 0.0:
		var forca := exp(-_t * 1.6) * _treme
		tremor = Vector2(sin(_t * 61.0), cos(_t * 53.0)) * 14.0 * forca
	_palco.position = tremor
	var queima := 0.0 if c.has("corte") else clampf((_t - (dura - TROCA)) / TROCA, 0.0, 1.0)
	_compor(_atual, c, _t, tela, queima)
	if not _seguinte.is_empty():
		_compor(_seguinte, CENAS[_i + 1], _t - dura, tela, 0.0)
	_brasas.position = Vector2(tela.x * 0.5, tela.y * 0.9)
	_brasas.emission_rect_extents = Vector2(tela.x * 0.55, tela.y * 0.3)
	_brasas.scale_amount_min = 0.02 * tela.y / 900.0
	_brasas.scale_amount_max = 0.07 * tela.y / 900.0
	_posicionar_textos(c, tela, dura)


## `t` pode ser negativo: a cena seguinte já anda um pouco enquanto aparece por trás da queima.
func _compor(quadros: Array, c: Dictionary, t: float, tela: Vector2, queima: float) -> void:
	if c.has("pagina"):
		_compor_pagina(quadros, t, tela, queima)
		return
	var q: ColorRect = quadros[0]
	q.position = Vector2(-16, -16)
	q.size = tela + Vector2(32, 32)
	var m: ShaderMaterial = q.material
	var f := clampf((t + TROCA) / (float(c["dura"]) + TROCA), 0.0, 1.0)
	f = lerpf(f, f * f * (3.0 - 2.0 * f), 0.5)
	m.set_shader_parameter("aspecto_tela", q.size.x / q.size.y)
	m.set_shader_parameter("tempo", t + 10.0)
	_mover(m, (c["de"] as Vector3).lerp(c["ate"], f), c, f)
	m.set_shader_parameter("queima", queima)
	var clarao := 0.0
	if c.get("clarao", false):
		clarao = clampf(1.0 - t / 1.1, 0.0, 1.0) * 0.88
	if c.has("corte"):
		clarao = smoothstep(float(c["dura"]) - 0.12, float(c["dura"]), t) * 0.88
		m.set_shader_parameter("noite", smoothstep(float(c["dura"]) - 2.4, float(c["dura"]) - 0.7, t))
	m.set_shader_parameter("clarao", clarao)
	var escuro := 0.0
	if _i == 0 and quadros == _atual:
		escuro = clampf(1.0 - t / 1.8, 0.0, 1.0)  # abre do preto
	if c.has("logo"):
		escuro = maxf(escuro, 0.5 * smoothstep(float(c["logo"]) - 0.6, float(c["logo"]) + 0.8, t))
	m.set_shader_parameter("escuro", escuro)


## Câmera do fundo e a da frente, que cresce em volta do pivô para as duas pinturas não se soltarem.
static func _mover(m: ShaderMaterial, cam: Vector3, dados: Dictionary, f: float) -> void:
	var perto: Vector2 = dados["perto"]
	var zoom := cam.z * lerpf(perto.x, perto.y, f)
	var p: Vector2 = dados["pivo"] - Vector2(0.5, 0.5)
	var o := p - (p - Vector2(cam.x, cam.y)) * cam.z / zoom
	if dados.has("anda"):
		o += (dados["anda"][0] as Vector2).lerp(dados["anda"][1], f)
	m.set_shader_parameter("cam_fundo", cam)
	m.set_shader_parameter("cam_frente", Vector3(o.x, o.y, zoom))


func _compor_pagina(quadros: Array, t: float, tela: Vector2, queima: float) -> void:
	var folha: ColorRect = quadros[0]
	folha.position = Vector2(-20, -20)
	folha.size = tela + Vector2(40, 40)
	folha.color.a = 1.0 - smoothstep(0.35, 0.8, queima)
	for k in QUADROS.size():
		var d: Dictionary = QUADROS[k]
		var q: ColorRect = quadros[k + 1]
		var esq := (float(d["de"]) - INCLINA * 0.5) * tela.x
		var larg := (float(d["ate"]) - float(d["de"]) + INCLINA) * tela.x
		var e := clampf((t - float(d["em"])) / 0.28, 0.0, 1.0)
		var entrou := 1.0 - pow(1.0 - e, 3.0)
		# bate no lugar e treme um instante
		var baque := maxf(t - float(d["em"]) - 0.24, 0.0)
		var pulo := sin(baque * 55.0) * 9.0 * exp(-baque * 9.0) if e >= 0.85 else 0.0
		q.size = Vector2(larg, tela.y)
		q.position = Vector2(esq, float(d["vem"]) * tela.y * 1.05 * (1.0 - entrou) + pulo)
		q.visible = t >= float(d["em"])
		var m: ShaderMaterial = q.material
		var s := clampf((t - float(d["em"])) / 9.0, 0.0, 1.0)
		var inc := INCLINA * tela.x / larg
		m.set_shader_parameter("aspecto_tela", larg / tela.y)
		m.set_shader_parameter("tempo", t + 10.0 + k * 7.0)
		m.set_shader_parameter("recorte", Vector3(inc * 0.5, 1.0 - inc * 0.5, inc))
		m.set_shader_parameter("tinta", 0.011)
		m.set_shader_parameter("nevoa", d["nevoa"])
		_mover(m, (d["cam"][0] as Vector3).lerp(d["cam"][1], s), d, s)
		m.set_shader_parameter("clarao", clampf(1.0 - baque / 0.25, 0.0, 1.0) * 0.55 * float(e >= 0.85))
		m.set_shader_parameter("queima", queima)
		if k < _nomes.size() and is_instance_valid(_nomes[k]):
			var l: Label = _nomes[k]
			# no alto e no meio da parte do quadro que aparece na tela (os das pontas passam da borda)
			var meio := (maxf(float(d["de"]), 0.0) + minf(float(d["ate"]) + INCLINA * 0.4, 1.0)) * 0.5 + INCLINA * 0.2
			l.size = Vector2(460, 44)
			l.position = Vector2(minf(meio, 0.86) * tela.x - q.position.x - 230.0, tela.y * 0.055)
			l.modulate.a = clampf((baque - 0.1) / 0.5, 0.0, 1.0) * (1.0 - clampf(queima * 2.5, 0.0, 1.0))


func _posicionar_textos(c: Dictionary, tela: Vector2, dura: float) -> void:
	var entra := 1.5 if c.get("clarao", false) or _i == 0 else (4.6 if c.has("pagina") else 0.7)
	var sai := float(c.get("logo", dura - TROCA * 0.8)) - 0.5
	var a := clampf(minf((_t - entra) / 0.5, (sai - _t) / 0.4), 0.0, 1.0)
	var fonte := _fala.get_theme_font("font")
	var tam := _fala.get_theme_font_size("font_size")
	var texto := tr(_fala.text)
	var largura := minf(minf(640.0, tela.x * 0.8), fonte.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x + 8.0)
	var altura := fonte.get_multiline_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, largura, tam).y + 4.0
	_fala.position = Vector2(34, 13)
	_fala.size = Vector2(largura, altura)
	_caixa.size = Vector2(largura + 68.0, altura + 28.0)
	var lado := int(c["lado"])
	var x := tela.x * 0.055
	if lado > 0:
		x = tela.x * 0.945 - _caixa.size.x
	elif lado == 0:
		x = (tela.x - _caixa.size.x) * 0.5
	var y := tela.y * 0.08 if c.get("topo", false) else tela.y * 0.9 - _caixa.size.y
	_caixa.position = Vector2(x + (1.0 - a) * 26.0 * (-1.0 if lado < 0 else 1.0), y)
	_caixa.modulate.a = a
	_caixa.visible = a > 0.0
	_logo.visible = c.has("logo") and _t > float(c["logo"])
	if _logo.visible:
		var tl := _t - float(c["logo"])
		var z := 1.12 - 0.12 * (1.0 - exp(-tl * 2.2)) + tl * 0.006
		_logo.size = Vector2(tela.x, tela.y * 0.62) * z
		_logo.position = (tela - _logo.size) * 0.5
		_logo.modulate = Color(1, 1, 1, clampf(minf(tl / 0.5, (dura - 0.9 - _t) / 0.6), 0.0, 1.0))
	_dica.size = Vector2(500, 24)
	_dica.position = Vector2(tela.x - 524, tela.y - 34)
	_dica.modulate.a = 1.0 if _t < dura - 1.0 or _i < CENAS.size() - 1 else 0.0


## Vai para a próxima cena (com a queima curta de sempre); na última, termina.
func avancar() -> void:
	if not ativo:
		return
	var dura := float(CENAS[_i]["dura"])
	if _i == CENAS.size() - 1:
		_t = maxf(_t, dura - VOLTA_3D)
	else:
		_t = maxf(_t, dura - TROCA)
	_som.seek(comeco(_i) + _t)


func terminar() -> void:
	if not ativo:
		return
	ativo = false
	visible = false
	_brasas.emitting = false
	_som.stop()
	_som.stream = null
	get_viewport().disable_3d = false
	for q in _atual + _seguinte:
		q.queue_free()
	_atual = []
	_seguinte = []
	_nomes.clear()
	acabou.emit()
