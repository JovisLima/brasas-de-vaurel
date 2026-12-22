## Tema visual de Vaurel para menus e HUD: pedra escura, bordas de cobre e brasa, texto cor de pergaminho.
## Painéis, botões e barras usam a arte pintada em assets/interface (9-slice); se faltar uma peça,
## volta para a caixa desenhada em código (StyleBoxFlat).
extends RefCounted

const ARTE := "res://assets/interface/"

const FUNDO := Color(0.085, 0.075, 0.09, 0.94)
const FUNDO_HUD := Color(0.07, 0.06, 0.08, 0.72)
const BORDA := Color(0.55, 0.3, 0.15)
const BRASA := Color(1.0, 0.58, 0.22)
const BRASA_CLARA := Color(1.0, 0.78, 0.45)
const TEXTO := Color(0.96, 0.91, 0.83)
const TEXTO_SUAVE := Color(0.76, 0.71, 0.66)
const TEXTO_APAGADO := Color(0.5, 0.46, 0.43)
const VIDA := Color(0.86, 0.26, 0.22)
const SINO := Color(1.0, 0.6, 0.2)
const NOITE := Color(0.55, 0.68, 1.0)
const DIA := Color(1.0, 0.85, 0.45)
const NEVOA := Color(0.7, 0.85, 0.95)

static var _tema: Theme
static var _fontes := {}


## Fontes do estilo pictórico (OFL, assets/fontes): Alegreya no texto, Cinzel nos títulos e nomes.
## `peso` 400 normal, 600 seminegrito, 700 negrito.
static func fonte(titulo: bool = false, peso: int = 500) -> Font:
	var chave := "%s:%d" % [titulo, peso]
	if not _fontes.has(chave):
		var base: FontFile = load("res://assets/fontes/Cinzel.ttf" if titulo else "res://assets/fontes/Alegreya.ttf")
		var v := FontVariation.new()
		v.base_font = base
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
		_fontes[chave] = v
	return _fontes[chave]


## Texto 3D no mundo (nomes, placas, números): fonte do jogo, tinta de pergaminho e borda castanha.
static func vestir_label3d(l: Label3D, titulo: bool = true) -> void:
	l.font = fonte(titulo, 700 if titulo else 600)
	l.outline_modulate = Color(0.14, 0.08, 0.04, 0.92)
	if l.modulate == Color.WHITE:
		l.modulate = Color(0.97, 0.91, 0.78)
static var _texturas := {}


## Peça de arte da interface (null se não existir).
static func tex(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		var caminho := ARTE + nome + ".png"
		_texturas[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _texturas[nome]


static func icone(nome: String) -> Texture2D:
	return tex("icones/" + nome) if nome != "" else null


## Caixa 9-slice com uma peça da arte. `cantos` = margem da textura que não estica (px do arquivo).
static func arte(nome: String, cantos: Vector2, conteudo: Vector2, reserva: StyleBox = null, modulo: Color = Color.WHITE) -> StyleBox:
	var t := tex(nome)
	if t == null:
		return reserva if reserva != null else caixa(FUNDO, BORDA, 2, 8, conteudo)
	var s := StyleBoxTexture.new()
	s.texture = t
	s.texture_margin_left = cantos.x
	s.texture_margin_right = cantos.x
	s.texture_margin_top = cantos.y
	s.texture_margin_bottom = cantos.y
	s.content_margin_left = conteudo.x
	s.content_margin_right = conteudo.x
	s.content_margin_top = conteudo.y
	s.content_margin_bottom = conteudo.y
	s.modulate_color = modulo
	return s


## Botão com a arte do kit (grande ou pequeno). estado: normal, hover, pressionado, desativado.
static func botao(estado: String, pequeno: bool = false) -> StyleBox:
	var base := "botao_peq_" if pequeno else "botao_"
	var cantos := Vector2(18, 13) if pequeno else Vector2(20, 16)
	var conteudo := Vector2(20, 8) if pequeno else Vector2(24, 10)
	match estado:
		"hover":
			return arte(base + "hover", cantos, conteudo, caixa(Color(0.25, 0.15, 0.1, 0.98), BRASA, 1, 7, Vector2(16, 9)))
		"pressionado":
			return arte(base + "pressionado", cantos, conteudo, caixa(Color(0.4, 0.2, 0.1, 1.0), BRASA_CLARA, 1, 7, Vector2(16, 9)))
		"desativado":
			return arte(base + "normal", cantos, conteudo, caixa(Color(0.11, 0.1, 0.1, 0.75), Color(0.2, 0.18, 0.17), 1, 7, Vector2(16, 9)), Color(0.55, 0.55, 0.55, 0.85))
	return arte(base + "normal", cantos, conteudo, caixa(Color(0.15, 0.125, 0.125, 0.96), Color(0.33, 0.25, 0.2), 1, 7, Vector2(16, 9)))


static func caixa(fundo: Color, borda: Color = Color.TRANSPARENT, largura: int = 0, raio: int = 8, margem: Vector2 = Vector2(12, 8)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fundo
	s.border_color = borda
	s.set_border_width_all(largura)
	s.set_corner_radius_all(raio)
	s.content_margin_left = margem.x
	s.content_margin_right = margem.x
	s.content_margin_top = margem.y
	s.content_margin_bottom = margem.y
	s.anti_aliasing = true
	return s


static func painel_hud() -> StyleBox:
	var s := caixa(FUNDO_HUD, Color(BORDA, 0.6), 1, 10, Vector2(14, 10))
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	return arte("painel_quadrado", Vector2(24, 24), Vector2(18, 14), s)


static func chip(cor: Color) -> StyleBoxFlat:
	return caixa(Color(cor.darkened(0.75), 0.82), Color(cor, 0.75), 1, 11, Vector2(10, 3))


static func _puxador(aceso: bool) -> Texture2D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_LINEAR
	var claro := Color(1.0, 0.95, 0.84) if aceso else Color(0.94, 0.84, 0.68)
	g.offsets = PackedFloat32Array([0.0, 0.62, 0.7, 0.9, 1.0])
	g.colors = PackedColorArray([claro, claro, BRASA.darkened(0.45), BRASA.darkened(0.45), Color(BRASA.darkened(0.45), 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 22
	t.height = 22
	return t


static func criar() -> Theme:
	if _tema != null:
		return _tema
	var t := Theme.new()
	t.default_font = fonte(false, 500)
	t.default_font_size = 19
	# painel dos menus
	var painel := caixa(FUNDO, BORDA, 2, 12, Vector2(4, 4))
	painel.shadow_color = Color(0, 0, 0, 0.55)
	painel.shadow_size = 18
	painel.border_blend = true
	t.set_stylebox("panel", "PanelContainer", arte("painel", Vector2(34, 34), Vector2(30, 26), painel))
	# botões (arte do kit; o foco do teclado usa a mesma brasa acesa do passar do mouse)
	t.set_stylebox("normal", "Button", botao("normal"))
	t.set_stylebox("hover", "Button", botao("hover"))
	t.set_stylebox("pressed", "Button", botao("pressionado"))
	t.set_stylebox("disabled", "Button", botao("desativado"))
	t.set_stylebox("focus", "Button", botao("hover"))
	t.set_stylebox("hover_pressed", "Button", botao("pressionado"))
	t.set_constant("icon_max_width", "Button", 30)
	t.set_constant("h_separation", "Button", 10)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", BRASA_CLARA)
	t.set_color("font_focus_color", "Button", BRASA_CLARA)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", TEXTO_APAGADO)
	t.set_constant("outline_size", "Button", 0)
	# textos
	t.set_color("font_color", "Label", TEXTO)
	# campo de texto (IP)
	t.set_stylebox("normal", "LineEdit", botao("normal", true))
	t.set_stylebox("focus", "LineEdit", caixa(Color(0, 0, 0, 0), BRASA, 2, 7, Vector2(12, 8)))
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("caret_color", "LineEdit", BRASA_CLARA)
	t.set_color("selection_color", "LineEdit", Color(BRASA, 0.35))
	# barra de rolagem fininha
	t.set_stylebox("scroll", "VScrollBar", arte("rolagem_trilho", Vector2(0, 16), Vector2(7, 4), caixa(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 4, Vector2(3, 3))))
	t.set_stylebox("grabber", "VScrollBar", arte("rolagem_puxador", Vector2(0, 16), Vector2(7, 4), caixa(Color(BORDA, 0.9), Color.TRANSPARENT, 0, 4, Vector2(3, 3)), Color(0.85, 0.85, 0.85)))
	t.set_stylebox("grabber_highlight", "VScrollBar", arte("rolagem_puxador", Vector2(0, 16), Vector2(7, 4), caixa(BRASA, Color.TRANSPARENT, 0, 4, Vector2(3, 3))))
	t.set_stylebox("grabber_pressed", "VScrollBar", arte("rolagem_puxador", Vector2(0, 16), Vector2(7, 4), caixa(BRASA_CLARA, Color.TRANSPARENT, 0, 4, Vector2(3, 3)), Color(1.2, 1.1, 1.0)))
	# barra de arrastar das Opções: trilho escuro, brasa até o puxador redondo
	t.set_stylebox("slider", "HSlider", caixa(Color(0.03, 0.025, 0.03, 0.9), BORDA, 1, 5, Vector2(5, 5)))
	t.set_stylebox("grabber_area", "HSlider", caixa(BRASA, Color.TRANSPARENT, 0, 5, Vector2(5, 5)))
	t.set_stylebox("grabber_area_highlight", "HSlider", caixa(BRASA_CLARA, Color.TRANSPARENT, 0, 5, Vector2(5, 5)))
	for est in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(est, "HSlider", _puxador(est == "grabber_highlight"))
	# barras de vida
	t.set_stylebox("background", "ProgressBar", caixa(Color(0, 0, 0, 0.55), Color(1, 1, 1, 0.08), 1, 5, Vector2(0, 0)))
	t.set_stylebox("fill", "ProgressBar", caixa(VIDA, Color.TRANSPARENT, 0, 5, Vector2(0, 0)))
	_tema = t
	return t


## Barra de vida/sino com o número por cima.
static func barra(cor: Color, altura: float = 16.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(220, altura)
	b.add_theme_stylebox_override("fill", caixa(cor, Color(cor.lightened(0.35), 0.6), 1, 5, Vector2(0, 0)))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.name = "Texto"
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	b.add_child(l)
	return b


## Barra pintada do HUD (coração para a vida, sino para o Sino-Brasa), com a barra de verdade
## encaixada no sulco da arte. Devolve [moldura, ProgressBar]. Sem a arte, cai na barra simples.
static func barra_arte(tipo: String, cor: Color) -> Array:
	var t := tex("barra_" + tipo)
	if t == null:
		var simples := barra(cor)
		return [simples, simples]
	var moldura := Control.new()
	moldura.custom_minimum_size = t.get_size()
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var b := barra(cor, 10.0)
	b.custom_minimum_size = Vector2.ZERO
	b.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("fill", caixa(cor, Color(cor.lightened(0.35), 0.5), 1, 3, Vector2(0, 0)))
	# sulco da arte, em frações da largura e da altura
	var sulco: Rect2 = Rect2(0.245, 0.27, 0.66, 0.44) if tipo == "vida" else Rect2(0.245, 0.30, 0.655, 0.44)
	b.anchor_left = sulco.position.x
	b.anchor_top = sulco.position.y
	b.anchor_right = sulco.end.x
	b.anchor_bottom = sulco.end.y
	moldura.add_child(b)
	var arte_r := TextureRect.new()
	arte_r.texture = t
	arte_r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arte_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(arte_r)
	moldura.move_child(arte_r, 0)
	return [moldura, b]
