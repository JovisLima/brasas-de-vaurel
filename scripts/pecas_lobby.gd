## Peças que as abas do lobby repetem: textos, painéis, selos, barras, emblemas e símbolos, com a arte do tema.
extends RefCounted

const Tema = preload("res://scripts/tema.gd")
const ArvoreTela = preload("res://scripts/arvore_tela.gd")

const VERDE := Color(0.5, 0.95, 0.5)
const DOURADO := Color(1.0, 0.82, 0.42)


static func texto(t: String, tam: int = 18, cor: Color = Tema.TEXTO, titulo: bool = false, peso: int = 600) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if titulo:
		l.add_theme_font_override("font", Tema.fonte(true, peso))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Texto de várias linhas, que quebra na largura de quem o contém.
static func paragrafo(t: String, tam: int = 17, cor: Color = Tema.TEXTO_SUAVE, largura: float = 0.0) -> Label:
	var l := texto(t, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = largura
	l.add_theme_constant_override("line_spacing", 0)
	return l


## Título pequeno de uma seção, com um filete de brasa que se apaga.
static func secao(t: String) -> VBoxContainer:
	var v := coluna(3)
	v.add_child(texto(t, 15, Tema.BRASA, true, 700))
	var f := TextureRect.new()
	f.texture = _filete()
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_SCALE
	f.custom_minimum_size = Vector2(0, 1.5)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(f)
	return v


static var _filete_tex: GradientTexture2D

static func _filete() -> GradientTexture2D:
	if _filete_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(Tema.BRASA, 0.8))
		g.set_color(1, Color(Tema.BRASA, 0.0))
		_filete_tex = GradientTexture2D.new()
		_filete_tex.gradient = g
		_filete_tex.width = 128
		_filete_tex.height = 2
	return _filete_tex


static func coluna(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func linha(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


## Painel de pedra escura, meio transparente para a paisagem aparecer. Devolve [painel, coluna de dentro].
static func painel(margem: Vector2 = Vector2(18, 14), sep: int = 8) -> Array:
	var p := PanelContainer.new()
	var s := Tema.caixa(Color(0.055, 0.045, 0.06, 0.8), Color(Tema.BORDA, 0.75), 1, 10, margem)
	s.shadow_color = Color(0, 0, 0, 0.4)
	s.shadow_size = 10
	p.add_theme_stylebox_override("panel", s)
	var v := coluna(sep)
	p.add_child(v)
	return [p, v]


static func imagem(t: Texture2D, tam: Vector2, apagada: bool = false) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = tam
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if apagada:
		r.modulate = Color(0.45, 0.43, 0.48)
	return r


## Emblema redondo da classe; apagado quando ela ainda está trancada.
static func emblema(oficio: String, tam: float, apagado: bool = false) -> TextureRect:
	return imagem(ArvoreTela.emblema(oficio), Vector2(tam, tam), apagado)


## Selo pequeno: "PRONTO", "ANFITRIÃO", um custo...
static func selo(t: String, cor: Color, tam: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.chip(cor))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := texto(t, tam, cor.lerp(Color.WHITE, 0.45), true, 700)
	l.name = "Texto"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## Tecla desenhada: "Q", "1", "Enter".
static func tecla(t: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := Tema.caixa(Color(0.09, 0.08, 0.09, 0.9), Color(0.62, 0.55, 0.47, 0.85), 1, 5, Vector2(7, 0))
	s.border_width_bottom = 3
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := texto(t, 14, Tema.TEXTO)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


static func barra(valor: float, meta: float, cor: Color, alto: float = 8.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(0, alto)
	b.max_value = maxf(meta, 1.0)
	b.value = valor
	b.add_theme_stylebox_override("background", Tema.caixa(Color(0, 0, 0, 0.6), Color(1, 1, 1, 0.1), 1, 4, Vector2.ZERO))
	b.add_theme_stylebox_override("fill", Tema.caixa(cor, Color(cor.lightened(0.4), 0.7), 1, 4, Vector2.ZERO))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


static func botao(t: String, acao: Callable, minimo: Vector2 = Vector2(0, 42), tam: int = 18) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = minimo
	b.add_theme_font_size_override("font_size", tam)
	b.pressed.connect(acao)
	return b


## Botão chato, sem a moldura do kit: linhas que se clicam dentro de um painel.
static func botao_chato(minimo: Vector2, acao: Callable, escolhido: bool = false, cor: Color = Tema.BRASA) -> Button:
	var b := Button.new()
	b.custom_minimum_size = minimo
	vestir_chato(b, escolhido, cor)
	b.pressed.connect(acao)
	return b


static func vestir_chato(b: Button, escolhido: bool, cor: Color = Tema.BRASA) -> void:
	var fundo := Color(cor.darkened(0.7), 0.75) if escolhido else Color(1, 1, 1, 0.045)
	var borda := Color(cor, 0.95) if escolhido else Color(1, 1, 1, 0.1)
	b.add_theme_stylebox_override("normal", Tema.caixa(fundo, borda, 2 if escolhido else 1, 8, Vector2(10, 6)))
	b.add_theme_stylebox_override("hover", Tema.caixa(fundo.lerp(Color(cor, 0.5), 0.35), Color(cor, 0.9), 2 if escolhido else 1, 8, Vector2(10, 6)))
	b.add_theme_stylebox_override("focus", Tema.caixa(Color(0, 0, 0, 0), Tema.BRASA_CLARA, 2, 8, Vector2(10, 6)))
	b.add_theme_stylebox_override("pressed", Tema.caixa(Color(cor.darkened(0.55), 0.9), cor, 2, 8, Vector2(10, 6)))
	b.add_theme_stylebox_override("disabled", Tema.caixa(Color(0, 0, 0, 0.25), Color(1, 1, 1, 0.05), 1, 8, Vector2(10, 6)))


## Amostra de cor para escolher (pele, cabelo, tom da roupa...). `trancada` mostra o cadeado.
static func amostra(cor: Color, escolhida: bool, acao: Callable, dica: String = "", lado: float = 44.0, trancada: bool = false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(lado, lado)
	b.tooltip_text = dica
	var c := Color(minf(cor.r, 1.0), minf(cor.g, 1.0), minf(cor.b, 1.0))
	for estado in ["normal", "hover", "focus", "pressed", "disabled"]:
		var acesa: bool = escolhida or estado in ["hover", "focus", "pressed"]
		var s := Tema.caixa(c.darkened(0.55) if trancada else c, Tema.BRASA_CLARA if acesa else Color(0.08, 0.06, 0.06), 3 if acesa else 2, 9, Vector2(3, 3))
		if escolhida:
			s.shadow_color = Color(Tema.BRASA, 0.55)
			s.shadow_size = 5
		b.add_theme_stylebox_override(estado, s)
	if trancada:
		b.icon = simbolo("cadeado")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.expand_icon = true
	b.pressed.connect(acao)
	return b


## Desenhos pequenos que a arte da interface não tem, em SVG (24x24).
const SIMBOLOS := {
	"cadeado": '<path d="M7.5 11V8a4.5 4.5 0 0 1 9 0v3" fill="none" stroke="#fff" stroke-width="2.4"/><rect x="4.5" y="10.5" width="15" height="11" rx="2.2" fill="#fff"/>',
	"gente": '<circle cx="9" cy="7.6" r="3.7" fill="#fff"/><path d="M1.8 20c0-4.4 3-7 7.2-7s7.2 2.6 7.2 7z" fill="#fff"/><circle cx="17.2" cy="8.6" r="2.7" fill="#fff"/><path d="M17.9 20h4.4c0-3.9-2.1-6.3-5.6-6.4 1 1.5 1.3 3.7 1.2 6.4z" fill="#fff"/>',
	"engrenagem": '<circle cx="12" cy="12" r="5.6" fill="none" stroke="#fff" stroke-width="3.4"/><path d="M12 1.6v4M12 18.4v4M1.6 12h4M18.4 12h4M4.65 4.65l2.8 2.8M16.55 16.55l2.8 2.8M4.65 19.35l2.8-2.8M16.55 7.45l2.8-2.8" stroke="#fff" stroke-width="3.3"/>',
	"sair": '<path d="M7.2 5.8a8 8 0 1 0 9.6 0" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/><path d="M12 2.4v8.8" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/>',
	"mais": '<path d="M12 4v16M4 12h16" stroke="#fff" stroke-width="3" stroke-linecap="round"/>',
	"coroa": '<path d="M3 18.5L2 7l5.6 4.4L12 4l4.4 7.4L22 7l-1 11.5z" fill="#fff"/>',
	"certo": '<path d="M4.5 12.8l5 5L19.8 6.8" fill="none" stroke="#fff" stroke-width="3.4" stroke-linecap="round" stroke-linejoin="round"/>',
	"trocar": '<path d="M4 8.5h14M14 4l4.5 4.5L14 13M20 16H6M10 11.5L5.5 16l4.5 4.5" fill="none" stroke="#fff" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>',
	"copiar": '<rect x="8.5" y="8" width="12" height="13" rx="2" fill="#fff"/><path d="M15.5 5.5V5a2 2 0 0 0-2-2H5.5a2 2 0 0 0-2 2v9.5a2 2 0 0 0 2 2H6" fill="none" stroke="#fff" stroke-width="2.2"/>',
}
static var _simbolos := {}


## Um dos SIMBOLOS como textura branca (a cor vem do `modulate` ou da cor de ícone de quem usa).
static func simbolo(qual: String) -> Texture2D:
	if not _simbolos.has(qual):
		var im := Image.new()
		var svg: String = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">%s</svg>' % SIMBOLOS[qual]
		if im.load_svg_from_string(svg, 3.0) != OK:
			return null
		im.generate_mipmaps()
		_simbolos[qual] = ImageTexture.create_from_image(im)
	return _simbolos[qual]


## Letras direto sobre a paisagem: sombra macia e um contorno fino, para lerem em qualquer fundo.
static func soltar(l: Label, forca: int = 5) -> void:
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.025, 0.03, 0.85))
	l.add_theme_constant_override("outline_size", forca)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", forca + 3)


## Botão chato que fica direto sobre a paisagem, sem painel atrás.
static func botao_solto(minimo: Vector2, acao: Callable, cor: Color = Tema.BRASA) -> Button:
	var b := botao_chato(minimo, acao, false, cor)
	b.add_theme_stylebox_override("normal", Tema.caixa(Color(0.055, 0.045, 0.06, 0.74), Color(Tema.BORDA, 0.8), 1, 8, Vector2(10, 6)))
	b.add_theme_stylebox_override("hover", Tema.caixa(Color(0.055, 0.045, 0.06, 0.74).lerp(cor, 0.3), Color(cor, 0.95), 1, 8, Vector2(10, 6)))
	return b


## Prende uma marca num canto de um cartão (PRESET_TOP_RIGHT, PRESET_BOTTOM_LEFT...), `folga` px para dentro.
static func pendurar(pai: Control, c: Control, canto: int, folga: float) -> void:
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if canto in [Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END
	c.grow_vertical = Control.GROW_DIRECTION_BEGIN if canto in [Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT] else Control.GROW_DIRECTION_END
	c.size_flags_horizontal = Control.SIZE_FILL
	c.size_flags_vertical = Control.SIZE_FILL
	pai.add_child(c)
	c.set_anchors_and_offsets_preset(canto, Control.PRESET_MODE_MINSIZE, int(folga))


## Reduz a letra até o texto caber em `largura` px.
static func encolher(l: Label, largura: float, minimo: int = 12) -> void:
	var tam := l.get_theme_font_size("font_size")
	var fonte := l.get_theme_font("font")
	while tam > minimo and fonte.get_string_size(l.tr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > largura:
		tam -= 1
	l.add_theme_font_size_override("font_size", tam)


static func esvaziar(no: Node) -> void:
	for c in no.get_children():
		no.remove_child(c)
		c.queue_free()
