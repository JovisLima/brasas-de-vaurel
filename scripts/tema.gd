## Tema visual de Vaurel para menus e HUD: carvão quente, bordas de brasa e texto cor de pergaminho.
## Tudo é feito em código (StyleBoxFlat), sem imagens, para ficar leve e fácil de ajustar.
extends RefCounted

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


static func painel_hud() -> StyleBoxFlat:
	var s := caixa(FUNDO_HUD, Color(BORDA, 0.6), 1, 10, Vector2(14, 10))
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 6
	return s


static func chip(cor: Color) -> StyleBoxFlat:
	return caixa(Color(cor.darkened(0.75), 0.82), Color(cor, 0.75), 1, 11, Vector2(10, 3))


static func criar() -> Theme:
	if _tema != null:
		return _tema
	var t := Theme.new()
	t.default_font_size = 18
	# painel dos menus
	var painel := caixa(FUNDO, BORDA, 2, 12, Vector2(4, 4))
	painel.shadow_color = Color(0, 0, 0, 0.55)
	painel.shadow_size = 18
	painel.border_blend = true
	t.set_stylebox("panel", "PanelContainer", painel)
	# botões
	t.set_stylebox("normal", "Button", caixa(Color(0.15, 0.125, 0.125, 0.96), Color(0.33, 0.25, 0.2), 1, 7, Vector2(16, 9)))
	t.set_stylebox("hover", "Button", caixa(Color(0.25, 0.15, 0.1, 0.98), BRASA, 1, 7, Vector2(16, 9)))
	t.set_stylebox("pressed", "Button", caixa(Color(0.4, 0.2, 0.1, 1.0), BRASA_CLARA, 1, 7, Vector2(16, 9)))
	t.set_stylebox("disabled", "Button", caixa(Color(0.11, 0.1, 0.1, 0.75), Color(0.2, 0.18, 0.17), 1, 7, Vector2(16, 9)))
	var foco := caixa(Color(0.28, 0.16, 0.1, 0.35), BRASA, 2, 7, Vector2(16, 9))
	foco.draw_center = true
	t.set_stylebox("focus", "Button", foco)
	t.set_color("font_color", "Button", TEXTO)
	t.set_color("font_hover_color", "Button", BRASA_CLARA)
	t.set_color("font_focus_color", "Button", BRASA_CLARA)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", TEXTO_APAGADO)
	t.set_constant("outline_size", "Button", 0)
	# textos
	t.set_color("font_color", "Label", TEXTO)
	# campo de texto (IP)
	t.set_stylebox("normal", "LineEdit", caixa(Color(0.05, 0.045, 0.05, 0.95), Color(0.4, 0.3, 0.22), 1, 7, Vector2(12, 8)))
	t.set_stylebox("focus", "LineEdit", caixa(Color(0, 0, 0, 0), BRASA, 2, 7, Vector2(12, 8)))
	t.set_color("font_color", "LineEdit", TEXTO)
	t.set_color("caret_color", "LineEdit", BRASA_CLARA)
	t.set_color("selection_color", "LineEdit", Color(BRASA, 0.35))
	# barra de rolagem fininha
	t.set_stylebox("scroll", "VScrollBar", caixa(Color(0, 0, 0, 0.25), Color.TRANSPARENT, 0, 4, Vector2(3, 3)))
	t.set_stylebox("grabber", "VScrollBar", caixa(Color(BORDA, 0.9), Color.TRANSPARENT, 0, 4, Vector2(3, 3)))
	t.set_stylebox("grabber_highlight", "VScrollBar", caixa(BRASA, Color.TRANSPARENT, 0, 4, Vector2(3, 3)))
	t.set_stylebox("grabber_pressed", "VScrollBar", caixa(BRASA_CLARA, Color.TRANSPARENT, 0, 4, Vector2(3, 3)))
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
