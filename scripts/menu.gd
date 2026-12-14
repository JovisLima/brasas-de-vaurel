## Menu simples (forja, altar, sino, escolha de ofício). Pausa o jogo enquanto está aberto.
## Conversas com NPCs (título com o nome deles) abrem na tela de conversa: retrato, nome, fala
## e as opções na coluna da direita; o detalhe de cada opção aparece embaixo da fala.
extends CanvasLayer

## Quem tem tela de conversa: início do título do menu → [arte (ou "" = moldura vazia), nome na placa].
const CONVERSAS := {
	"Ivo Malho": ["conversa_ivo", "Ivo Malho"],
	"Nena Couraça": ["", "Nena Couraça"],
	"Tobias Quatro-Pés": ["", "Tobias Quatro-Pés"],
	"Caravana do Sal": ["", "Tobias Quatro-Pés"],
	"Mestra Ilda Ferroa": ["", "Mestra Ilda"],
	"Pipa Faísca": ["", "Pipa Faísca"],
	"A Voz do Poço": ["", "A Voz do Poço"],
	"Vigias da vila": ["", "Vigias da vila"],
	"Dona Fia Balança": ["", "Dona Fia"],
	"Quim Roldana": ["", "Quim Roldana"],
	"Tito Sola": ["", "Tito Sola"],
	"Bia Erva-Doce": ["", "Bia Erva-Doce"],
}
## Lugares na arte da conversa (frações da largura e da altura da imagem).
const C_NOME := Rect2(0.065, 0.855, 0.215, 0.115)
const C_RETRATO := Rect2(0.025, 0.04, 0.31, 0.78)
const C_FALA := Rect2(0.352, 0.21, 0.383, 0.6)
const C_OPCOES := Rect2(0.768, 0.18, 0.214, 0.655)

var title_label: Label
var info: Label
var list: VBoxContainer
var hint: Label
var is_open := false
var can_close := true
var closed_frame := -10
## Coop: quando o anfitrião abre um menu para um convidado, o menu vai para a rede em vez da tela.
var desvio: Callable
var campo_texto: LineEdit


const Tema = preload("res://scripts/tema.gd")

var rolagem: ScrollContainer
var painel: PanelContainer
var fechar: TextureButton
var lista_menu: VBoxContainer
var dim: ColorRect
var centro: CenterContainer
# tela de conversa
var conversa: Control
var c_fundo: TextureRect
var c_letra: Label
var c_nome: Label
var c_fala: Label
var c_detalhe: Label
var c_rolagem: ScrollContainer
var c_lista: VBoxContainer
var em_conversa := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var raiz := Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Tema.criar()
	add_child(raiz)
	dim = ColorRect.new()
	dim.color = Color(0.02, 0.015, 0.03, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(dim)
	centro = CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(centro)
	painel = PanelContainer.new()
	painel.custom_minimum_size = Vector2(680, 0)
	centro.add_child(painel)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	painel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	var topo := HBoxContainer.new()
	vb.add_child(topo)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	title_label.add_theme_color_override("font_shadow_color", Color(0.6, 0.2, 0.05, 0.6))
	title_label.add_theme_constant_override("shadow_offset_y", 2)
	topo.add_child(title_label)
	fechar = TextureButton.new()
	fechar.texture_normal = Tema.tex("fechar_normal")
	fechar.texture_hover = Tema.tex("fechar_hover")
	fechar.texture_pressed = Tema.tex("fechar_pressionado")
	fechar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fechar.focus_mode = Control.FOCUS_NONE
	fechar.tooltip_text = "Fechar (Esc)"
	fechar.pressed.connect(func(): if can_close: close())
	fechar.visible = fechar.texture_normal != null
	topo.add_child(fechar)
	# filete de brasa sob o título, que se apaga nas pontas
	var filete := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(Tema.BRASA, 0.9))
	grad.set_color(1, Color(Tema.BRASA, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 2
	filete.texture = gt
	filete.stretch_mode = TextureRect.STRETCH_SCALE
	filete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	filete.custom_minimum_size = Vector2(0, 2)
	vb.add_child(filete)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	info.add_theme_constant_override("line_spacing", 3)
	vb.add_child(info)
	rolagem = ScrollContainer.new()
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rolagem.follow_focus = true
	vb.add_child(rolagem)
	lista_menu = VBoxContainer.new()
	lista_menu.add_theme_constant_override("separation", 6)
	lista_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista_menu)
	list = lista_menu
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(hint)
	_montar_conversa(raiz)
	visible = false


func _montar_conversa(raiz: Control) -> void:
	conversa = Control.new()
	conversa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(conversa)
	c_fundo = TextureRect.new()
	c_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c_fundo.stretch_mode = TextureRect.STRETCH_SCALE
	conversa.add_child(c_fundo)
	# inicial grande no lugar do retrato, até a arte do NPC chegar
	c_letra = _no_lugar(Label.new(), C_RETRATO)
	c_letra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_letra.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_letra.add_theme_font_size_override("font_size", 150)
	c_letra.add_theme_color_override("font_color", Color(0.78, 0.47, 0.24, 0.85))
	c_letra.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.04, 0.9))
	c_letra.add_theme_constant_override("outline_size", 10)
	c_nome = _no_lugar(Label.new(), C_NOME)
	c_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_nome.add_theme_font_size_override("font_size", 20)
	c_nome.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	c_nome.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	c_nome.add_theme_constant_override("outline_size", 5)
	var fala_box: VBoxContainer = _no_lugar(VBoxContainer.new(), C_FALA)
	fala_box.add_theme_constant_override("separation", 12)
	c_fala = Label.new()
	c_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_fala.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_fala.add_theme_font_size_override("font_size", 19)
	c_fala.add_theme_color_override("font_color", Tema.TEXTO)
	c_fala.add_theme_constant_override("line_spacing", 4)
	fala_box.add_child(c_fala)
	c_detalhe = Label.new()
	c_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c_detalhe.add_theme_font_size_override("font_size", 15)
	c_detalhe.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	fala_box.add_child(c_detalhe)
	# fundo liso por trás da coluna de opções (a arte tem 4 botões fixos; a lista pode ter mais e rola)
	var coluna_fundo: Panel = _no_lugar(Panel.new(), C_OPCOES.grow(0.004))
	coluna_fundo.add_theme_stylebox_override("panel", Tema.caixa(Color(0.16, 0.135, 0.125), Color(0.32, 0.2, 0.12), 1, 6, Vector2.ZERO))
	coluna_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_rolagem = _no_lugar(ScrollContainer.new(), C_OPCOES)
	c_rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c_rolagem.follow_focus = true
	c_lista = VBoxContainer.new()
	c_lista.add_theme_constant_override("separation", 8)
	c_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_rolagem.add_child(c_lista)
	conversa.visible = false


func _no_lugar(c: Control, r: Rect2) -> Control:
	c.anchor_left = r.position.x
	c.anchor_top = r.position.y
	c.anchor_right = r.end.x
	c.anchor_bottom = r.end.y
	conversa.add_child(c)
	return c


## Tela de conversa: larga, embaixo e no meio, na proporção da arte.
func _posicionar_conversa() -> void:
	var tela := get_viewport().get_visible_rect().size
	var t := c_fundo.texture
	var proporcao: float = t.get_size().y / t.get_size().x if t != null else 0.38
	var largura := minf(tela.x - 32.0, 1480.0)
	var altura := largura * proporcao
	conversa.position = Vector2((tela.x - largura) / 2.0, tela.y - altura - 18.0)
	conversa.size = Vector2(largura, altura)


func _conversa_de(title: String) -> Array:
	for k in CONVERSAS:
		if title.begins_with(k):
			return CONVERSAS[k]
	return []


## A lista rola quando não cabe na tela.
func _ajustar_altura() -> void:
	var alto := list.get_combined_minimum_size().y
	var maximo := get_viewport().get_visible_rect().size.y * 0.62
	rolagem.custom_minimum_size.y = minf(alto, maximo)


## options: Array de Dictionary com "label" (String), "enabled" (bool) e "action" (Callable).
func open(title: String, text: String, options: Array, closable: bool = true) -> void:
	if desvio.is_valid():
		desvio.call(title, text, options, closable)
		return
	campo_texto = null
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	title_label.text = title
	info.text = text
	info.visible = text != ""
	can_close = closable
	fechar.visible = closable and fechar.texture_normal != null
	var cv := _conversa_de(title)
	em_conversa = not cv.is_empty() and Tema.tex("conversa_vazia") != null
	for c in c_lista.get_children():
		c_lista.remove_child(c)
		c.queue_free()
	painel.visible = not em_conversa
	conversa.visible = em_conversa
	dim.color = Color(0.02, 0.015, 0.03, 0.35 if em_conversa else 0.62)
	list = c_lista if em_conversa else lista_menu
	if em_conversa:
		var arte := String(cv[0])
		c_fundo.texture = Tema.tex(arte if arte != "" else "conversa_vazia")
		c_letra.text = String(cv[1]).replace("A ", "").substr(0, 1) if arte == "" else ""
		c_nome.text = String(cv[1])
		c_fala.text = text if text != "" else title
		c_detalhe.text = ""
		_posicionar_conversa()
		# as placas do mundo (nomes por cima das cabeças) atravessariam a tela de conversa
		get_tree().call_group("placas", "set", "visible", false)
	hint.text = "Setas ou mouse para escolher  ·  Enter confirma" + ("  ·  Esc ou E fecha" if closable else "")
	var first: Button = null
	for opt in options:
		var b := Button.new()
		var rotulo := String(opt["label"])
		b.set_meta("rotulo", rotulo)
		b.text = rotulo
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not bool(opt.get("enabled", true))
		b.add_theme_font_size_override("font_size", 18)
		var ic := Tema.icone(String(opt.get("icone", "")))
		if ic != null:
			b.icon = ic
		if em_conversa:
			# na conversa, o botão mostra só o nome; o resto vai para baixo da fala ao passar ou focar
			b.text = rotulo.split("\n")[0].split("  ·  ")[0].strip_edges()
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.clip_text = true
			b.custom_minimum_size = Vector2(0, 46)
			b.add_theme_font_size_override("font_size", 16)
			for estado in [["normal", "normal"], ["hover", "hover"], ["pressed", "pressionado"], ["disabled", "desativado"], ["focus", "hover"]]:
				b.add_theme_stylebox_override(estado[0], Tema.botao(estado[1], true))
			var detalhe := rotulo.replace("\n      ", "\n")
			b.mouse_entered.connect(func(): c_detalhe.text = detalhe)
			b.focus_entered.connect(func(): c_detalhe.text = detalhe)
		b.focus_mode = Control.FOCUS_ALL
		var cor: Color = opt.get("cor", Color.WHITE)
		if cor != Color.WHITE:
			b.add_theme_color_override("font_color", cor)
			b.add_theme_color_override("font_focus_color", cor.lightened(0.3))
			b.add_theme_color_override("font_hover_color", cor.lightened(0.3))
		b.pressed.connect(_on_pick.bind(opt))
		list.add_child(b)
		if first == null and not b.disabled:
			first = b
	if not em_conversa:
		_ajustar_altura()
		call_deferred("_ajustar_altura")
	rolagem.scroll_vertical = 0
	c_rolagem.scroll_vertical = 0
	visible = true
	is_open = true
	# no coop o mundo não para enquanto alguém olha um menu
	get_tree().paused = Rede.solo()
	if first != null:
		first.call_deferred("grab_focus")


func close() -> void:
	visible = false
	is_open = false
	closed_frame = Engine.get_process_frames()
	get_tree().paused = false


func _on_pick(opt: Dictionary) -> void:
	Fx.play("clique", -10.0, 0.05)
	var action: Callable = opt["action"]
	close()
	if action.is_valid():
		action.call()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or not can_close:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
		close()
		get_viewport().set_input_as_handled()


## Evita que a mesma tecla que fechou o menu o abra de novo no mesmo instante.
func just_closed() -> bool:
	return Engine.get_process_frames() - closed_frame <= 2


## Pede um texto (por exemplo, o IP do anfitrião). `ao_confirmar` recebe o texto digitado.
func pedir_texto(title: String, text: String, padrao: String, ao_confirmar: Callable, voltar: Callable) -> void:
	open(title, text, [
		{"label": "Confirmar", "enabled": true, "action": func(): ao_confirmar.call(campo_texto_valor)},
		{"label": "Voltar", "enabled": true, "action": voltar},
	], false)
	campo_texto = LineEdit.new()
	campo_texto.text = padrao
	campo_texto.add_theme_font_size_override("font_size", 22)
	campo_texto.custom_minimum_size = Vector2(0, 44)
	list.add_child(campo_texto)
	list.move_child(campo_texto, 0)
	campo_texto.text_changed.connect(func(t): campo_texto_valor = t)
	campo_texto.text_submitted.connect(func(t):
		campo_texto_valor = t
		close()
		ao_confirmar.call(t))
	campo_texto_valor = padrao
	campo_texto.call_deferred("grab_focus")
	campo_texto.call_deferred("select_all")


var campo_texto_valor := ""
