## Menu simples (forja, altar, sino, escolha de ofício). Pausa o jogo enquanto está aberto.
extends CanvasLayer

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


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 28)
	vb.add_child(title_label)
	info = Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	vb.add_child(info)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	vb.add_child(list)
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 14)
	hint.modulate = Color(1, 1, 1, 0.7)
	vb.add_child(hint)
	visible = false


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
	hint.text = "Setas ou mouse para escolher  ·  Enter confirma" + ("  ·  Esc ou E fecha" if closable else "")
	var first: Button = null
	for opt in options:
		var b := Button.new()
		b.text = String(opt["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.disabled = not bool(opt.get("enabled", true))
		b.add_theme_font_size_override("font_size", 18)
		var cor: Color = opt.get("cor", Color.WHITE)
		if cor != Color.WHITE:
			b.add_theme_color_override("font_color", cor)
			b.add_theme_color_override("font_focus_color", cor.lightened(0.3))
			b.add_theme_color_override("font_hover_color", cor.lightened(0.3))
		b.pressed.connect(_on_pick.bind(opt))
		list.add_child(b)
		if first == null and not b.disabled:
			first = b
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
