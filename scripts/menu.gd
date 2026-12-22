## Menu simples (forja, altar, sino, escolha de ofício). Pausa o jogo enquanto está aberto.
## Conversas com NPCs (título com o nome deles) abrem na tela de conversa (scripts/conversa.gd):
## retrato, fala, regra da oficina, opções com custo e a ficha do item com prévia 3D.
extends CanvasLayer

## Quem tem tela de conversa: início do título do menu → [NPC (kind do npc.gd), nome na placa].
## O retrato é a arte assets/interface/retrato_<kind>.png; sem ela, o busto 3D do próprio NPC.
const CONVERSAS := {
	"Ivo Malho": ["ivo", "Ivo Malho"],
	"Nena Couraça": ["nena", "Nena Couraça"],
	"Tobias Quatro-Pés": ["tobias", "Tobias Quatro-Pés"],
	"Caravana do Sal": ["tobias", "Tobias Quatro-Pés"],
	"Mestra Ilda Ferroa": ["ilda", "Mestra Ilda"],
	"Pipa Faísca": ["pipa", "Pipa Faísca"],
	"A Voz do Poço": ["voz", "A Voz do Poço"],
	"Vigias da vila": ["vigias", "Vigias da vila"],
	"Dona Fia Balança": ["fia", "Dona Fia"],
	"Quim Roldana": ["quim", "Quim Roldana"],
	"Tito Sola": ["tito", "Tito Sola"],
	"Bia Erva-Doce": ["bia", "Bia Erva-Doce"],
}
const Conversa = preload("res://scripts/conversa.gd")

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
const Previa3D = preload("res://scripts/previa_3d.gd")
const Movimento = preload("res://scripts/movimento.gd")

var raiz: Control
var rolagem: ScrollContainer
var painel: PanelContainer
var fechar: TextureButton
var lista_menu: VBoxContainer
## Quadro com o personagem em 3D ao lado da lista. Aparece quando alguma opção traz "previa" (o Dictionary de
## Previa3D.mostrar_personagem) e mostra a da opção em que o jogador está. "de_costas" vira o boneco (capas).
var vitrine: PanelContainer
var _previa
var dim: ColorRect
var centro: CenterContainer
# tela de conversa (scripts/conversa.gd)
var conversa
var em_conversa := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	raiz = Control.new()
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
	rolagem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var meio := HBoxContainer.new()
	meio.add_theme_constant_override("separation", 18)
	vb.add_child(meio)
	vitrine = PanelContainer.new()
	vitrine.custom_minimum_size = Vector2(330, 410)
	vitrine.visible = false
	meio.add_child(vitrine)
	meio.add_child(rolagem)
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
	conversa = Conversa.new(self)
	raiz.add_child(conversa)
	visible = false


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


func _abrir_vitrine(options: Array) -> void:
	var com := options.filter(func(o): return o.has("previa"))
	vitrine.visible = not com.is_empty()
	painel.custom_minimum_size.x = 1000.0 if vitrine.visible else 680.0
	if com.is_empty():
		if _previa != null:
			_previa.limpar()
		return
	if _previa == null:
		_previa = Previa3D.new()
		_previa.recuo = 1.1
		_previa.permitir_arrastar()
		vitrine.add_child(_previa)
	# começa no que o jogador já usa ou, sem nada em uso, no primeiro da lista
	var usa := com.filter(func(o): return o.get("em_uso", false))
	_mostrar_previa(usa[0] if not usa.is_empty() else com[0])


func _mostrar_previa(opt: Dictionary) -> void:
	_previa.mostrar_personagem(opt["previa"], bool(opt.get("de_costas", false)))


## options: Array de Dictionary com "label" (String), "enabled" (bool) e "action" (Callable). Opcionais: "cor",
## "icone", "imagem" (Texture2D), "previa", "de_costas" e "em_uso" (ver `vitrine`).
func open(title: String, text: String, options: Array, closable: bool = true) -> void:
	if desvio.is_valid():
		desvio.call(title, text, options, closable)
		return
	var ja_aberto := visible
	_acordar()
	campo_texto = null
	for c in lista_menu.get_children():
		lista_menu.remove_child(c)
		c.queue_free()
	title_label.text = title
	info.text = text
	info.visible = text != ""
	can_close = closable
	fechar.visible = closable and fechar.texture_normal != null
	var cv := _conversa_de(title)
	em_conversa = not cv.is_empty()
	painel.visible = not em_conversa
	dim.visible = not em_conversa
	conversa.visible = false
	list = conversa.lista if em_conversa else lista_menu
	hint.text = "Setas ou mouse para escolher  ·  Enter confirma" + ("  ·  Esc ou E fecha" if closable else "")
	if em_conversa:
		# as placas do mundo (nomes por cima das cabeças) atravessariam a tela de conversa
		get_tree().call_group("placas", "set", "visible", false)
		var primeiro: Button = conversa.abrir(cv, title, text, options, closable)
		visible = true
		is_open = true
		_entrar(ja_aberto)
		get_tree().paused = Rede.solo()
		if primeiro != null:
			primeiro.call_deferred("grab_focus")
		return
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
		elif opt.get("imagem") is Texture2D:
			b.icon = opt["imagem"]
		if opt.has("previa"):
			b.focus_entered.connect(_mostrar_previa.bind(opt))
			b.mouse_entered.connect(_mostrar_previa.bind(opt))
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
	_abrir_vitrine(options)
	_ajustar_altura()
	call_deferred("_ajustar_altura")
	rolagem.scroll_vertical = 0
	visible = true
	is_open = true
	_entrar(ja_aberto)
	# no coop o mundo não para enquanto alguém olha um menu
	get_tree().paused = Rede.solo()
	if first != null:
		first.call_deferred("grab_focus")


## Uma tela que vem de outra (submenus) só troca o conteúdo; a primeira entra inteira.
func _entrar(ja_aberto: bool) -> void:
	var miolo: Control = conversa if em_conversa else centro
	if ja_aberto:
		Movimento.clarear(miolo, 0.4, 0.14)
		return
	Movimento.clarear(raiz)
	if not em_conversa:
		Movimento.entrar(centro)


## Desfaz uma saída que ficou no meio e volta a aceitar mouse e teclado.
func _acordar() -> void:
	for c in [raiz, centro, conversa]:
		Movimento.firmar(c)
	raiz.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	raiz.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED


## Para o jogo, o menu fecha na hora; na tela, ele ainda leva um instante para se apagar.
func close() -> void:
	em_conversa = false
	is_open = false
	if visible:
		get_viewport().gui_release_focus()
		raiz.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
		raiz.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
		Movimento.sair(raiz, func():
			visible = false
			conversa.visible = false)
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
