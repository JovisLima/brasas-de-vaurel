## Interface: dia/noite, vida, estoque, avisos e ajuda de controles.
extends CanvasLayer

var status: Label
var stock_label: Label
var boss_label: Label
var help: Label
var message: Label
var toast_label: Label
var prompt_label: Label
var area_label: Label
## Objetivo do tutorial (vazio = escondido).
var objetivo: Label
var minimapa: Control
## Coop: avisos de uma ação de convidado vão para a tela dele (ver main.acao_remota).
var desvio: Callable
var message_left := 0.0
var toast_left := 0.0


func _ready() -> void:
	status = _label(22)
	status.position = Vector2(16, 12)
	stock_label = _label(20)
	stock_label.position = Vector2(16, 128)
	boss_label = _label(24)
	boss_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 16)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.7, 0.45))
	boss_label.offset_top = 170.0

	help = _label(16)
	help.text = "WASD mover  ·  Espaço ou clique: atacar (segure: golpe carregado)  ·  Shift: rolar  ·  Q: habilidade  ·  E: falar e interagir  ·  F: montar  ·  1-4: emotes  ·  V: marcar no mapa\nB: muro (%s)  ·  T: torre-brasa (%s)  ·  G: armadilha (%s, só Armadilheiro)  ·  Esc: pausa" % [Game.cost_text("muro"), Game.cost_text("torre"), Game.cost_text("armadilha")]
	help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.modulate = Color(1, 1, 1, 0.85)

	message = _label(34)
	message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message.offset_bottom = -180.0

	toast_label = _label(20)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	toast_label.offset_bottom = -60.0
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.6))

	prompt_label = _label(22)
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prompt_label.offset_bottom = -110.0
	prompt_label.add_theme_color_override("font_color", Color(0.75, 0.95, 1.0))

	objetivo = _label(21)
	objetivo.position = Vector2(16, 168)
	objetivo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	objetivo.visible = false

	area_label = _label(22)
	area_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	area_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	area_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.75))

	minimapa = preload("res://scripts/minimapa.gd").new()
	minimapa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	minimapa.offset_top = 52.0
	minimapa.offset_left = -216.0
	minimapa.offset_right = -16.0
	minimapa.offset_bottom = 252.0
	add_child(minimapa)
	Game.stock_changed.connect(_refresh_stock)
	_refresh_stock()


func _label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _process(delta: float) -> void:
	if message_left > 0.0:
		message_left -= delta
		if message_left <= 0.0:
			message.text = ""
	if toast_left > 0.0:
		toast_left -= delta
		if toast_left <= 0.0:
			toast_label.text = ""


func _refresh_stock() -> void:
	stock_label.text = "Madeira %d    Pedra %d    Sal-cristal %d    Brasa %d" % [Game.stock["madeira"], Game.stock["pedra"], Game.stock["sal"], Game.stock["brasa"]]
	var peixes := int(Game.stock.get("peixe", 0)) + int(Game.stock.get("enguia", 0))
	if peixes > 0:
		stock_label.text += "    Peixe %d    Enguia %d" % [int(Game.stock.get("peixe", 0)), int(Game.stock.get("enguia", 0))]


func set_status(text: String) -> void:
	status.text = text


func set_prompt(text: String) -> void:
	prompt_label.text = text


func set_objetivo(text: String) -> void:
	objetivo.text = text
	objetivo.visible = text != ""


func set_area(text: String) -> void:
	area_label.text = text


func set_boss(text: String) -> void:
	boss_label.text = text


## Mensagem grande no centro. duration <= 0 deixa fixa.
func show_message(text: String, duration: float = 4.0) -> void:
	if desvio.is_valid():
		desvio.call(text, true, duration)
		return
	message.text = text
	message_left = duration


func toast(text: String) -> void:
	if desvio.is_valid():
		desvio.call(text, false, 0.0)
		return
	toast_label.text = text
	toast_left = 2.0
