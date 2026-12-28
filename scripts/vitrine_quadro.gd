## As peças da vitrine dos NPCs (scripts/conversa.gd), arrumadas por vitrine_grade.gd:
## - "quadro": um item à venda, só a imagem dele, com a cor da raridade no fundo; embaixo, o que importa saber de longe
##   (na mão, grátis, nível 2...). Apagado = falta material; com cadeado = ainda não se faz.
## - "troca": o que se entrega → o que se recebe.
## - "obra": melhoria ou serviço, numa linha inteira, com nome, custo e os níveis em bolinhas.
## - "titulo": o nome de cada grupo.
extends RefCounted

const Tema = preload("res://scripts/tema.gd")
const Elementos = preload("res://scripts/elementos.gd")

const VERDE := Color(0.55, 0.92, 0.5)
const VERMELHO := Color(1.0, 0.45, 0.38)

static var _luz_t: Texture2D
static var _filete_t: Texture2D


## Imagem grande de um item: a foto da vitrine (tests/assar_vitrine.tscn) ou, sem ela, o ícone.
static func imagem(nome: String) -> Texture2D:
	if nome == "":
		return null
	var t := Tema.tex("vitrine/" + nome)
	return t if t != null else Tema.icone(nome)


## Luz redonda que se apaga na borda, para o fundo dos itens.
static func luz() -> Texture2D:
	if _luz_t == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.9))
		g.add_point(0.45, Color(1, 1, 1, 0.38))
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_luz_t = t
	return _luz_t


## Risco de brasa que se apaga para a direita.
static func filete() -> Texture2D:
	if _filete_t == null:
		var g := Gradient.new()
		g.set_color(0, Color(Tema.BRASA, 0.7))
		g.set_color(1, Color(Tema.BRASA, 0.0))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.width = 256
		t.height = 2
		_filete_t = t
	return _filete_t


## Cor da luz atrás do item: a da raridade ou, nos comuns, uma brasa fraca.
static func cor_de_fundo(cor: Color) -> Color:
	return Color(0.62, 0.42, 0.28) if cor == Color.WHITE else cor


# ---------------------------------------------------------------- peças

static func titulo(texto: String, nota: String = "") -> Label:
	var l := Label.new()
	l.set_meta("forma", "titulo")
	l.set_meta("rotulo", texto)
	l.text = texto
	l.add_theme_font_override("font", Tema.fonte(true, 700))
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var risco := TextureRect.new()
	risco.texture = filete()
	risco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	risco.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	risco.offset_top = -1
	risco.offset_bottom = 1
	risco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(risco)
	if nota != "":
		var n := Label.new()
		n.text = nota
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.add_theme_font_size_override("font_size", 14)
		n.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_child(n)
	return l


## O botão vazio de qualquer peça, com a moldura do kit e o aro de brasa de quem está escolhido.
static func _moldura(opt: Dictionary, forma: String) -> Button:
	var b := Button.new()
	b.set_meta("forma", forma)
	b.disabled = not bool(opt.get("enabled", true))
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var arte := Vector2(24, 24)
	for est in [["normal", 0.95], ["hover", 1.35], ["pressed", 0.8], ["disabled", 0.68]]:
		var v := float(est[1])
		b.add_theme_stylebox_override(est[0], Tema.arte("painel_quadrado", arte, Vector2(8, 8), null, Color(v, v, v)))
	b.add_theme_stylebox_override("focus", aro())
	return b


static func aro() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Tema.BRASA_CLARA
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.shadow_color = Color(Tema.BRASA, 0.55)
	s.shadow_size = 7
	return s


## Uma imagem com `lado` px, sem receber o mouse.
static func figura(t: Texture2D, lado: float) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = t
	tr.custom_minimum_size = Vector2(lado, lado)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func _cheio(pai: Control, c: Control, folga: Vector4 = Vector4.ZERO) -> Control:
	pai.add_child(c)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = folga.x
	c.offset_top = folga.y
	c.offset_right = -folga.z
	c.offset_bottom = -folga.w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Um item à venda.
static func quadro(opt: Dictionary) -> Button:
	var b := _moldura(opt, "quadro")
	var trancado: bool = b.disabled and (opt.get("custo", {}) as Dictionary).is_empty() and String(opt.get("selo", "")) == ""
	var cor: Color = opt.get("cor", Color.WHITE)
	var halo := _cheio(b, figura(luz(), 0), Vector4(5, 5, 5, 5)) as TextureRect
	halo.stretch_mode = TextureRect.STRETCH_SCALE
	halo.modulate = Color(cor_de_fundo(cor), 0.7 if cor != Color.WHITE else 0.5)
	var estado := String(opt.get("estado", ""))
	var fig := _cheio(b, figura(imagem(String(opt.get("imagem", opt.get("icone", "")))), 0), Vector4(11, 9, 11, 21 if estado != "" else 11)) as TextureRect
	if trancado:
		fig.modulate = Color(0.42, 0.42, 0.48, 0.9)
		halo.modulate.a *= 0.35
	elif b.disabled and String(opt.get("selo", "")) == "":
		fig.modulate = Color(0.62, 0.6, 0.6, 0.95)
		halo.modulate.a *= 0.55
	if estado != "":
		var e := Label.new()
		e.text = estado
		b.add_child(e)
		e.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		e.offset_left = 5
		e.offset_right = -5
		e.offset_top = -25
		e.offset_bottom = -6
		e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		e.clip_text = true
		e.add_theme_font_size_override("font_size", 14)
		e.add_theme_color_override("font_color", VERDE if String(opt.get("selo", "")) != "" else Tema.TEXTO_SUAVE)
		e.add_theme_stylebox_override("normal", Tema.caixa(Color(0.03, 0.025, 0.03, 0.72), Color.TRANSPARENT, 0, 3, Vector2.ZERO))
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var el := Elementos.icone(String(opt.get("elemento", "")))
	if el != "":
		var ie := figura(Tema.icone(el), 24)
		b.add_child(ie)
		ie.position = Vector2(5, 5)
		ie.size = Vector2(24, 24)
		if trancado:
			ie.modulate = Color(0.7, 0.7, 0.75, 0.8)
	if trancado:
		var c := Cadeado.new()
		b.add_child(c)
		c.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		c.offset_left = -26
		c.offset_right = -8
		c.offset_top = 7
		c.offset_bottom = 28
	return b


## O que se entrega → o que se recebe.
static func troca(opt: Dictionary) -> Button:
	var b := _moldura(opt, "troca")
	var cx := VBoxContainer.new()
	cx.alignment = BoxContainer.ALIGNMENT_CENTER
	cx.add_theme_constant_override("separation", 2)
	_cheio(b, cx, Vector4(10, 8, 10, 8))
	var linha := HBoxContainer.new()
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 6)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cx.add_child(linha)
	_monte(linha, opt.get("custo", {}), true)
	var seta := Label.new()
	seta.text = "→"
	seta.add_theme_font_size_override("font_size", 26)
	seta.add_theme_color_override("font_color", Tema.BRASA)
	seta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(seta)
	_monte(linha, opt.get("recebe", {}), false)
	b.custom_minimum_size.y = 92
	if b.disabled:
		cx.modulate = Color(1, 1, 1, 0.62)
	return b


static func _monte(linha: HBoxContainer, o_que: Dictionary, paga: bool) -> void:
	for k in o_que:
		var par := VBoxContainer.new()
		par.add_theme_constant_override("separation", -2)
		par.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(par)
		par.add_child(figura(imagem(k), 42))
		var l := Label.new()
		l.text = str(int(o_que[k]))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 18)
		l.add_theme_color_override("font_color", Tema.TEXTO if not paga else (VERMELHO if Game.total(k) < int(o_que[k]) else Tema.TEXTO))
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		par.add_child(l)


## Melhoria ou serviço: figura, nome, os níveis e o que falta. `custos` é a fileira de custo já pronta (ou null).
static func obra(opt: Dictionary, nome: String, custos: Control) -> Button:
	var b := _moldura(opt, "obra")
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	_cheio(b, linha, Vector4(16, 8, 18, 8))
	var t := imagem(String(opt.get("imagem", opt.get("icone", ""))))
	if t != null:
		linha.add_child(figura(t, 54))
	var meio := VBoxContainer.new()
	meio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meio.alignment = BoxContainer.ALIGNMENT_CENTER
	meio.add_theme_constant_override("separation", 1)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(meio)
	var n := Label.new()
	n.text = nome
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.add_theme_font_size_override("font_size", 19)
	var cor: Color = opt.get("cor", Color.WHITE)
	n.add_theme_color_override("font_color", Tema.TEXTO if cor == Color.WHITE else cor)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(n)
	var sob := HBoxContainer.new()
	sob.add_theme_constant_override("separation", 12)
	sob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meio.add_child(sob)
	var niv: Array = opt.get("niveis", [])
	if niv.size() == 2:
		sob.add_child(bolinhas(int(niv[0]), int(niv[1])))
	var estado := String(opt.get("estado", ""))
	if estado != "":
		var e := Label.new()
		e.text = estado
		e.add_theme_font_size_override("font_size", 15)
		e.add_theme_color_override("font_color", VERDE if String(opt.get("selo", "")) != "" else Tema.TEXTO_SUAVE)
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sob.add_child(e)
	sob.visible = sob.get_child_count() > 0
	if custos != null:
		linha.add_child(custos)
	if b.disabled and String(opt.get("selo", "")) == "":
		linha.modulate = Color(1, 1, 1, 0.62)
	b.custom_minimum_size.y = 72
	# o nome pode quebrar em duas linhas: o cartão cresce junto
	linha.minimum_size_changed.connect(func(): b.custom_minimum_size.y = maxf(72.0, linha.get_combined_minimum_size().y + 16.0))
	return b


## Níveis: cheias as que já tem, vazias as que faltam.
static func bolinhas(tem: int, total: int) -> Control:
	var p := Pontos.new()
	p.tem = tem
	p.total = total
	p.custom_minimum_size = Vector2(17.0 * total, 16)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


class Pontos extends Control:
	var tem := 0
	var total := 0

	func _draw() -> void:
		for i in total:
			var c := Vector2(8.0 + 17.0 * i, size.y / 2.0)
			if i < tem:
				draw_circle(c, 5.5, Tema.BRASA, true, -1.0, true)
				draw_circle(c - Vector2(1, 1), 2.4, Tema.BRASA_CLARA, true, -1.0, true)
			else:
				draw_circle(c, 5.0, Color(0.03, 0.025, 0.03, 0.9), true, -1.0, true)
				draw_circle(c, 5.0, Color(Tema.BORDA, 0.95), false, 1.5, true)


class Cadeado extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var cor := Color(0.86, 0.72, 0.52)
		var sombra := Color(0.02, 0.015, 0.02, 0.9)
		draw_arc(Vector2(w / 2.0, h * 0.42), w * 0.27, PI, TAU, 14, sombra, 5.0, true)
		draw_rect(Rect2(w * 0.08 - 1.5, h * 0.42 - 1.5, w * 0.84 + 3.0, h * 0.5 + 3.0), sombra)
		draw_arc(Vector2(w / 2.0, h * 0.42), w * 0.27, PI, TAU, 14, cor, 2.4, true)
		draw_rect(Rect2(w * 0.08, h * 0.42, w * 0.84, h * 0.5), cor)
		draw_circle(Vector2(w / 2.0, h * 0.62), 1.9, sombra)
		draw_rect(Rect2(w / 2.0 - 0.9, h * 0.62, 1.8, h * 0.17), sombra)


## Barra de um atributo: até onde vai o que você usa e, em verde ou vermelho, o que se ganha ou perde.
class Barra extends Control:
	var novo := 0.0
	var atual := -1.0  # -1 = sem comparação

	func _init(_novo: float, _atual: float) -> void:
		novo = clampf(_novo, 0.0, 1.0)
		atual = clampf(_atual, 0.0, 1.0) if _atual >= 0.0 else -1.0
		custom_minimum_size = Vector2(120, 10)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.015, 0.02, 0.85))
		var dentro := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var comum := minf(novo, atual) if atual >= 0.0 else novo
		draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * comum, dentro.size.y)), Color(0.86, 0.55, 0.28))
		draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * comum, dentro.size.y * 0.4)), Color(1.0, 0.75, 0.45, 0.45))
		if atual >= 0.0 and absf(novo - atual) > 0.004:
			var de := dentro.position.x + dentro.size.x * comum
			var ate := dentro.position.x + dentro.size.x * maxf(novo, atual)
			var cor := VERDE if novo > atual else Color(VERMELHO, 0.6)
			draw_rect(Rect2(de, dentro.position.y, ate - de, dentro.size.y), cor)
		draw_rect(Rect2(Vector2.ZERO, size), Color(Tema.BORDA, 0.55), false, 1.0)
