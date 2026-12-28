## Menu simples (forja, altar, sino, escolha de ofício). Pausa o jogo enquanto está aberto.
## Conversas com NPCs (título com o nome deles) abrem na tela de conversa (scripts/conversa.gd):
## retrato, fala, regra da oficina, opções com custo e a ficha do item com prévia 3D.
extends CanvasLayer

## Quem tem tela de conversa: início do título do menu → [NPC (kind do npc.gd), nome na placa]. A placa é pequena: até uns
## 14 caracteres, que o nome inteiro já está ao lado, em letra grande.
## O retrato é a arte assets/interface/retrato_<kind>.png; sem ela, o busto 3D do próprio NPC.
const CONVERSAS := {
	"Ivo Malho": ["ivo", "Ivo Malho"],
	"Nena Couraça": ["nena", "Nena Couraça"],
	"Tobias Quatro-Pés": ["tobias", "Tobias"],
	"Caravana do Sal": ["tobias", "Tobias"],
	"Mestra Ilda Ferroa": ["ilda", "Mestra Ilda"],
	"Pipa Faísca": ["pipa", "Pipa Faísca"],
	"A Voz do Poço": ["voz", "A Voz"],
	"Vigias da vila": ["vigias", "Vigias da vila"],
	"Dona Fia Balança": ["fia", "Dona Fia"],
	"Quim Roldana": ["quim", "Quim Roldana"],
	"Tito Sola": ["tito", "Tito Sola"],
	"Bia Erva-Doce": ["bia", "Bia Erva-Doce"],
	"Combos entre classes": ["pipa", "Pipa Faísca"],
	# quem anda pelas estradas (encontros.gd)
	"Caio Estrada": ["ofc_andarilho", "Caio Estrada"],
	"Mirta das Ervas": ["ofc_curandeira", "Mirta"],
	"Zé da Viola": ["ofc_bardo", "Zé da Viola"],
	"Jandir Rastro": ["ofc_cacador", "Jandir"],
	"Teca Atalho": ["ofc_batedor", "Teca Atalho"],
	# obras e lugares da vila: no medalhão vai a figura deles (o terceiro campo)
	"Sino-Brasa": ["sino", "Sino-Brasa", "sino"],
	"Muralha da vila": ["muralha", "Muralha", "arvore/vila_v9"],
	"Torre-brasa": ["torre", "Torre-brasa", "torre_1"],
	"Fogueira da Vila": ["fogueira", "Fogueira", "arvore/vila_v5"],
	"Pira de Oferenda": ["pira", "Pira", "brasa"],
	"Quadro de Pedidos": ["pedidos", "Pedidos", "mapa"],
	"Suas montarias": ["montarias", "Montarias", "montaria_brasalisco"],
}
const Conversa = preload("res://scripts/conversa.gd")

var title_label: Label
var info: Label
var list: Container
var hint: Label
var is_open := false
var can_close := true
## A opção "Voltar" da tela aberta ({} = ela não veio de outra): Esc, F, o B do controle e o X fazem o mesmo que ela.
var _volta := {}
## A linha de ajuda de baixo, ainda com as marcas de tecla.
var _rodape := ""
var closed_frame := -10
## Até quando (ms) a janela não aceita escolha (ver `abriu_sozinha`).
var _calma_ate := 0
## Coop: quando o anfitrião abre um menu para um convidado, o menu vai para a rede em vez da tela.
var desvio: Callable
var campo_texto: LineEdit


const Tema = preload("res://scripts/tema.gd")
const Previa3D = preload("res://scripts/previa_3d.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Encaixe = preload("res://scripts/encaixe.gd")

var raiz: Control
var rolagem: ScrollContainer
## Mantém a janela dentro da tela, com qualquer tamanho de texto (encaixe.gd).
var encaixe: Encaixe
## Faixa de abas (Opções): preenchida por `abas` depois do `open`.
var faixa_abas: HBoxContainer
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
## A conversa é com uma pessoa (e não com o Sino, a muralha, a fogueira...): vida_npc.gd faz gestos em quem fala.
var com_gente := false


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
	fechar.pressed.connect(sair)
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
	faixa_abas = HBoxContainer.new()
	faixa_abas.add_theme_constant_override("separation", 8)
	faixa_abas.visible = false
	vb.add_child(faixa_abas)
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
	vitrine.custom_minimum_size.x = 330.0
	vitrine.visible = false
	meio.add_child(vitrine)
	meio.add_child(rolagem)
	lista_menu = VBoxContainer.new()
	lista_menu.add_theme_constant_override("separation", 6)
	lista_menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(lista_menu)
	list = lista_menu
	hint = Label.new()
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vb.add_child(hint)
	encaixe = Encaixe.new(self, raiz, painel, rolagem)
	encaixe.ao_lado = vitrine
	conversa = Conversa.new(self)
	Game.teclas_mudaram.connect(func():
		_por_rodape(_rodape)
		conversa.mostrar_rodape(_rodape))
	raiz.add_child(conversa)
	visible = false


func _conversa_de(title: String) -> Array:
	for k in CONVERSAS:
		if title.begins_with(k):
			return CONVERSAS[k]
	return []


## A lista rola quando não cabe na tela. `parte` = quanto da altura da tela ela pode ocupar.
func _ajustar_altura(parte: float = 0.62) -> void:
	encaixe.parte = parte
	encaixe.piso = ALTURA_ABAS if faixa_abas.visible else 0.0  # o painel não muda de tamanho ao trocar de aba
	encaixe.ajustar()


const ALTURA_ABAS := 400.0
var _abas: Array = []
var _aba_atual := 0


## Abas no alto da tela aberta. `lista`: [[nome, Callable que abre a aba], ...].
func abas(lista: Array, atual: int) -> void:
	if desvio.is_valid():
		return
	_abas = lista
	_aba_atual = atual
	for i in lista.size():
		var b := Button.new()
		b.text = String(lista[i][0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.focus_mode = Control.FOCUS_NONE  # teclado e controle trocam por Q/E e LB/RB
		for est in ["normal", "hover", "pressed"]:
			var qual: String = "pressionado" if i == atual else {"normal": "normal", "hover": "hover", "pressed": "pressionado"}[est]
			b.add_theme_stylebox_override(est, Tema.botao(qual, true))
		if i == atual:
			b.add_theme_color_override("font_color", Color.WHITE)
		b.pressed.connect(_ir_aba.bind(i))
		faixa_abas.add_child(b)
	faixa_abas.visible = true
	_por_rodape("{escolher} para escolher e ajustar  ·  {abas} trocam de aba  ·  {ui_cancel} ou {interact} volta")
	_ajustar_altura()


## O que fazer nesta tela, com as teclas do jogador ou os botões do controle; acompanha quem troca de um para o outro.
func _por_rodape(texto: String) -> void:
	_rodape = texto
	hint.text = Game.com_teclas(texto)


func _ir_aba(i: int) -> void:
	if i == _aba_atual or i < 0 or i >= _abas.size():
		return
	Fx.play("clique", -10.0, 0.05)
	(_abas[i][1] as Callable).call()


func _trocar_aba(ev: InputEvent) -> bool:
	if not faixa_abas.visible or not ev.is_pressed() or ev.is_echo():
		return false
	var passo := 0
	if ev is InputEventKey:
		passo = -1 if ev.keycode == KEY_Q else (1 if ev.keycode == KEY_E else 0)
	elif ev is InputEventJoypadButton:
		passo = -1 if ev.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if ev.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	if passo == 0:
		return false
	_ir_aba(posmod(_aba_atual + passo, _abas.size()))
	return true


# ---------------------------------------------------------------- linhas com controle (Opções)

const LARGURA_CONTROLE := 250.0


## Controle à direita da linha `b`, que muda o valor ali mesmo, sem reabrir a tela. `opt` traz "mudar"
## (Callable que recebe o valor novo) e um destes: "barra" ({valor, min, max, passo}, em %), "chave" (bool)
## ou "escolha" ({valor, lista: [[valor, nome], ...]}).
func _controle(b: Button, opt: Dictionary) -> void:
	var mudar: Callable = opt["mudar"]
	var caixa := HBoxContainer.new()
	caixa.add_theme_constant_override("separation", 10)
	caixa.alignment = BoxContainer.ALIGNMENT_END
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caixa.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	caixa.offset_left = -LARGURA_CONTROLE - 26.0
	caixa.offset_right = -26.0
	b.add_child(caixa)
	var andar: Callable  # recebe -1, +1 ou 0 (Enter)
	var valor := Label.new()
	valor.add_theme_font_size_override("font_size", 18)
	valor.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	valor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	valor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if opt.has("barra"):
		var d: Dictionary = opt["barra"]
		var s := HSlider.new()
		s.min_value = float(d["min"])
		s.max_value = float(d["max"])
		s.step = float(d["passo"])
		s.set_value_no_signal(float(d["valor"]))
		s.focus_mode = Control.FOCUS_NONE
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		s.custom_minimum_size.y = 26
		caixa.add_child(s)
		valor.custom_minimum_size.x = 56
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		valor.text = "%d%%" % int(s.value)
		caixa.add_child(valor)
		s.value_changed.connect(func(v: float):
			valor.text = "%d%%" % int(v)
			mudar.call(int(v)))
		s.drag_started.connect(b.grab_focus)
		andar = func(p: int):
			if p == 0:
				s.value = s.min_value if s.value >= s.max_value else s.value + s.step * 2.0
			else:
				s.value += s.step * p
	elif opt.has("chave"):
		var estado := [bool(opt["chave"])]
		var trilho := Panel.new()
		trilho.custom_minimum_size = Vector2(52, 24)
		trilho.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		trilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bola := Panel.new()
		bola.size = Vector2(18, 18)
		bola.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trilho.add_child(bola)
		caixa.add_child(valor)
		caixa.add_child(trilho)
		var pintar := func(anima: bool):
			var on: bool = estado[0]
			valor.text = "sim" if on else "não"
			trilho.add_theme_stylebox_override("panel", Tema.caixa(Color(Tema.BRASA, 0.75) if on else Color(0.05, 0.045, 0.05, 0.9), Tema.BRASA_CLARA if on else Tema.BORDA, 1, 12, Vector2.ZERO))
			bola.add_theme_stylebox_override("panel", Tema.caixa(Color(1.0, 0.93, 0.8) if on else Color(0.55, 0.5, 0.46), Color.TRANSPARENT, 0, 9, Vector2.ZERO))
			var alvo := Vector2(31 if on else 3, 3)
			if anima:
				bola.create_tween().tween_property(bola, "position", alvo, 0.1)
			else:
				bola.position = alvo
		pintar.call(false)
		andar = func(p: int):
			var novo: bool = not estado[0] if p == 0 else p > 0
			if novo == estado[0]:
				return
			estado[0] = novo
			pintar.call(true)
			mudar.call(novo)
	else:
		var d: Dictionary = opt["escolha"]
		var lista: Array = d["lista"]
		var i := [0]
		for k in lista.size():
			if lista[k][0] == d["valor"]:
				i[0] = k
		valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		valor.text = String(lista[i[0]][1])
		andar = func(p: int):
			i[0] = posmod(int(i[0]) + (1 if p >= 0 else -1), lista.size())
			valor.text = String(lista[i[0]][1])
			mudar.call(lista[i[0]][0])
		for lado in [-1, 1]:
			var seta := Button.new()
			seta.flat = true
			seta.text = "‹" if lado < 0 else "›"
			seta.focus_mode = Control.FOCUS_NONE
			seta.add_theme_font_size_override("font_size", 24)
			seta.add_theme_color_override("font_color", Tema.BRASA_CLARA)
			for est in ["normal", "hover", "pressed"]:
				seta.add_theme_stylebox_override(est, StyleBoxEmpty.new())
			seta.custom_minimum_size.x = 28
			seta.pressed.connect(func(): andar.call(lado))
			caixa.add_child(seta)
			if lado < 0:
				caixa.add_child(valor)
	b.pressed.connect(func():
		Fx.play("clique", -10.0, 0.05)
		andar.call(0))
	b.gui_input.connect(func(ev: InputEvent):
		var p := -1 if ev.is_action_pressed("ui_left", true) else (1 if ev.is_action_pressed("ui_right", true) else 0)
		if p != 0:
			b.accept_event()
			andar.call(p))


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
	if (opt["previa"] as Dictionary).has("criatura"):
		_previa.mostrar_criatura(String(opt["previa"]["criatura"]), bool(opt["previa"].get("sombra", false)))
		return
	_previa.mostrar_personagem(opt["previa"], bool(opt.get("de_costas", false)))


## Refaz o quadro do personagem sem reabrir o menu (as linhas passam a mostrar o visual novo).
func atualizar_previa(v: Dictionary) -> void:
	if vitrine.visible and _previa != null:
		_previa.mostrar_personagem(v)


## options: Array de Dictionary com "label" (String), "enabled" (bool) e "action" (Callable). Opcionais: "cor",
## "icone", "imagem" (Texture2D), "previa", "de_costas" e "em_uso" (ver `vitrine`); "mudar" com "barra", "chave" ou "escolha" (ver `_controle`);
## "parado" (a opção só mostra a prévia: Enter não faz nada); "volta" (a que leva para a tela anterior, se não se chama "Voltar").
func open(title: String, text: String, options: Array, closable: bool = true) -> void:
	if desvio.is_valid():
		desvio.call(title, text, options, closable)
		return
	var ja_aberto := visible
	_acordar()
	_calma_ate = 0
	campo_texto = null
	for c in lista_menu.get_children():
		lista_menu.remove_child(c)
		c.queue_free()
	for c in faixa_abas.get_children():
		faixa_abas.remove_child(c)
		c.queue_free()
	faixa_abas.visible = false
	title_label.text = title
	info.text = Game.com_teclas(text)
	info.visible = text != ""
	can_close = closable
	_volta = {}
	for opt in options:
		if opt.get("volta", String(opt["label"]) == "Voltar"):
			_volta = opt
	fechar.visible = tem_saida() and fechar.texture_normal != null
	var cv := _conversa_de(title)
	em_conversa = not cv.is_empty()
	com_gente = cv.size() == 2
	painel.visible = not em_conversa
	dim.visible = not em_conversa
	conversa.visible = false
	list = conversa.lista if em_conversa else lista_menu
	_por_rodape(dica() if tem_saida() or not options.is_empty() else "")
	if em_conversa:
		# as placas do mundo (nomes por cima das cabeças) atravessariam a tela de conversa
		get_tree().call_group("placas", "set", "visible", false)
		var primeiro: Button = conversa.abrir(cv, title, text, options)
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
		var rotulo := Game.com_teclas(String(opt["label"]))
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
		if opt.has("mudar"):
			_controle(b, opt)
		elif not opt.get("parado", false):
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


## Chamar depois de abrir uma janela que o jogador não pediu (a votação, no instante em que o colosso cai). No primeiro
## segundo o que ele aperta ainda é o golpe (o A, o Espaço, o clique), e escolheria uma opção sem ninguém ler.
func abriu_sozinha() -> void:
	_calma_ate = Time.get_ticks_msec() + 1000


func _input(event: InputEvent) -> void:
	if is_open and event.is_pressed() and Time.get_ticks_msec() < _calma_ate:
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open or event is InputEventMouse:
		return
	# as teclas param na janela: no coop o jogo não pausa, e o mapa (M) e os controles (H) mudavam atrás dela
	get_viewport().set_input_as_handled()
	if _trocar_aba(event):
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact") or event.is_action_pressed("pause"):
		sair()


func tem_saida() -> bool:
	return can_close or not _volta.is_empty()


## Volta para a tela de onde esta veio ou, na primeira, fecha.
func sair() -> void:
	if not _volta.is_empty():
		_on_pick(_volta)
	elif can_close:
		close()


## A linha de ajuda de baixo: como escolher, confirmar e sair, com as teclas do jogador ou os botões do controle.
func dica() -> String:
	return "{escolher} para escolher  ·  {ui_accept} confirma" + ("  ·  {ui_cancel} ou {interact} %s" % ("fecha" if _volta.is_empty() else "volta") if tem_saida() else "")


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
	campo_texto.gui_input.connect(func(ev: InputEvent):
		if ev.is_action_pressed("ui_cancel"):  # sem isto o primeiro Esc só tirava o cursor do campo
			campo_texto.accept_event()
			sair())
	campo_texto.text_submitted.connect(func(t):
		campo_texto_valor = t
		close()
		ao_confirmar.call(t))
	campo_texto_valor = padrao
	campo_texto.call_deferred("grab_focus")
	campo_texto.call_deferred("select_all")


var campo_texto_valor := ""
