## Interface durante o jogo, enxuta: só o essencial fica sempre na tela.
## - canto de cima, à esquerda: dia/noite e tempo, sua vida, o Sino-Brasa e os fragmentos;
##   logo abaixo, etiquetas pequenas só do que está acontecendo agora (evento, Fenda, banquete...);
## - canto de cima, à direita: lugar e minimapa;
## - embaixo, à esquerda: habilidade (Q) e ofício; embaixo, à direita: estoque da vila;
## - no meio, embaixo: o que o E faz aqui e os avisos curtos.
## A lista de controles fica escondida (H mostra e esconde).
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")

## [id, nome, cor, ícone]
const RECURSOS := [
	["madeira", "Madeira", Color(0.72, 0.5, 0.3), "madeira"],
	["pedra", "Pedra", Color(0.65, 0.67, 0.72), "pedra"],
	["sal", "Sal", Color(0.95, 0.85, 0.92), "sal"],
	["brasa", "Brasa", Color(1.0, 0.55, 0.2), "brasa"],
	["peixe", "Peixe", Color(0.55, 0.8, 0.95), "peixe"],
	["enguia", "Enguia", Color(0.5, 0.95, 0.75), "peixe"],
	["escama", "Escama", Color(0.6, 0.85, 1.0), "escama"],
	["fio", "Fio de brasa", Color(1.0, 0.45, 0.2), "fio"],
	["cinza", "Cinza-viva", Color(0.75, 0.6, 0.95), "brasa"],
	["gelo", "Gelo", Color(0.7, 0.9, 1.0), "sal"],
	["carne", "Carne", Color(0.85, 0.4, 0.35), "peixe"],
	["la", "Lã", Color(0.95, 0.93, 0.85), "fio"],
	["ambar", "Âmbar", Color(1.0, 0.7, 0.2), "brasa"],
	["couro", "Couro", Color(0.6, 0.4, 0.25), "madeira"],
	["cristal_eco", "Cristal de eco", Color(0.8, 0.6, 1.0), "sal"],
	["ferro", "Ferro", Color(0.55, 0.5, 0.5), "pedra"],
	["obsidiana", "Obsidiana", Color(0.3, 0.25, 0.35), "pedra"],
	["enxofre", "Enxofre", Color(0.95, 0.9, 0.3), "sal"],
	["cristal_sal", "Cristal de sal", Color(0.85, 0.95, 1.0), "sal"],
	["pele_neve", "Pele da neve", Color(0.9, 0.95, 1.0), "escama"],
	["junco", "Junco", Color(0.55, 0.65, 0.35), "madeira"],
	["seiva_lodo", "Seiva de lodo", Color(0.45, 0.4, 0.2), "sal"],
]

var raiz: Control
var fase_label: Label
var emblema: TextureRect
var tempo_label: Label
var vida_barra: ProgressBar
var sino_barra: ProgressBar
var frag_box: HBoxContainer
var chips: HFlowContainer
var skill_label: Label
var oficio_label: Label
var stock_box: HBoxContainer
var stock_itens := {}
var boss_label: Label
var boss_box: PanelContainer
## Quadro do lobby (coop, na preparação).
var lobby_box: PanelContainer
var lobby_label: Label
var help: Label
var help_dica: Label
var message: Label
var message_box: PanelContainer
var toast_label: Label
var toast_box: PanelContainer
var prompt_label: Label
var prompt_box: PanelContainer
var area_label: Label
## Objetivo do tutorial (vazio = escondido).
var objetivo: Label
var minimapa: Control
## Coop: avisos de uma ação de convidado vão para a tela dele (ver main.acao_remota).
var desvio: Callable
var message_left := 0.0
var toast_left := 0.0
var _chips_txt := ""


func _ready() -> void:
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.criar()
	add_child(raiz)
	_montar_canto()
	_montar_baixo()

	boss_box = PanelContainer.new()
	boss_box.add_theme_stylebox_override("panel", Tema.caixa(Color(0.12, 0.04, 0.03, 0.8), Color(0.95, 0.35, 0.2, 0.8), 1, 10, Vector2(18, 6)))
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	boss_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_box.offset_top = 16.0
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(boss_box)
	boss_label = _label(20, boss_box, 4)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.5))
	boss_box.visible = false

	lobby_box = PanelContainer.new()
	lobby_box.add_theme_stylebox_override("panel", Tema.painel_hud())
	lobby_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_MINSIZE)
	lobby_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	lobby_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	lobby_box.offset_right = -16.0
	lobby_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(lobby_box)
	lobby_label = _label(15, lobby_box, 4)
	lobby_box.visible = false

	# mensagem grande: numa faixa escura no alto do centro, só quando há texto
	message_box = PanelContainer.new()
	message_box.add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.04, 0.06, 0.62), Color(Tema.BORDA, 0.5), 1, 12, Vector2(28, 14)))
	message_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	message_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	message_box.offset_top = 150.0
	message_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(message_box)
	message = _label(28, message_box)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_box.visible = false

	toast_box = _pilula(Color(0.1, 0.08, 0.06, 0.78), Tema.BRASA)
	toast_box.offset_bottom = -118.0
	toast_label = _label(18, toast_box)
	toast_label.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	toast_box.visible = false

	prompt_box = _pilula(Color(0.05, 0.08, 0.1, 0.8), Tema.NEVOA)
	prompt_box.offset_bottom = -64.0
	prompt_label = _label(19, prompt_box)
	prompt_label.add_theme_color_override("font_color", Color(0.82, 0.95, 1.0))
	prompt_box.visible = false

	area_label = _label(20, raiz)
	area_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	area_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	area_label.add_theme_color_override("font_color", Color(0.92, 0.9, 0.78))
	area_label.offset_top = 14.0

	minimapa = preload("res://scripts/minimapa.gd").new()
	minimapa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_KEEP_SIZE, 16)
	minimapa.offset_top = 48.0
	minimapa.offset_left = -216.0
	minimapa.offset_right = -16.0
	minimapa.offset_bottom = 248.0
	raiz.add_child(minimapa)

	help = _label(15, raiz)
	atualizar_ajuda()
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.offset_bottom = -160.0
	help.visible = false

	Game.stock_changed.connect(_refresh_stock)
	_refresh_stock()


func _montar_canto() -> void:
	var coluna := VBoxContainer.new()
	coluna.position = Vector2(16, 14)
	coluna.add_theme_constant_override("separation", 8)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(coluna)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Tema.painel_hud())
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(card)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	vb.add_child(linha)
	emblema = TextureRect.new()
	emblema.texture = Tema.tex("emblema_dia")
	emblema.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblema.custom_minimum_size = Vector2(30, 30)
	emblema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblema.visible = emblema.texture != null
	linha.add_child(emblema)
	fase_label = _label(20, linha, 4)
	fase_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tempo_label = _label(16, linha, 4)
	tempo_label.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	tempo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tempo_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frag_box = HBoxContainer.new()
	frag_box.add_theme_constant_override("separation", 4)
	frag_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frag_box.tooltip_text = "Fragmentos do Sino"
	linha.add_child(frag_box)
	for i in 4:
		var f := Panel.new()
		f.custom_minimum_size = Vector2(10, 10)
		frag_box.add_child(f)
	vida_barra = _linha_barra("vida", "Vida", Tema.VIDA, vb)
	sino_barra = _linha_barra("sino", "Sino", Tema.SINO, vb)
	chips = HFlowContainer.new()
	chips.add_theme_constant_override("h_separation", 6)
	chips.add_theme_constant_override("v_separation", 6)
	chips.custom_minimum_size = Vector2(300, 0)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(chips)
	objetivo = _label(18, coluna)
	objetivo.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	objetivo.visible = false


## Barra pintada (coração ou sino); sem a arte, a barra simples com o nome ao lado.
func _linha_barra(tipo: String, nome: String, cor: Color, pai: Node) -> ProgressBar:
	var par: Array = Tema.barra_arte(tipo, cor)
	if par[0] != par[1]:
		pai.add_child(par[0])
		return par[1]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var l := _label(14, h, 3)
	l.text = nome
	l.custom_minimum_size = Vector2(36, 0)
	l.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	var b: ProgressBar = par[1]
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(b)
	pai.add_child(h)
	return b


func _montar_baixo() -> void:
	# habilidade e ofício (embaixo, à esquerda)
	var hab := PanelContainer.new()
	hab.add_theme_stylebox_override("panel", Tema.painel_hud())
	hab.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	hab.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(hab)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 0)
	hab.add_child(hv)
	skill_label = _label(18, hv, 3)
	oficio_label = _label(13, hv, 3)
	oficio_label.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	help_dica = _label(12, raiz, 3)
	help_dica.text = "%s: controles" % Game.tecla("ajuda")
	help_dica.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	help_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	help_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help_dica.offset_left = 20.0
	help_dica.offset_bottom = -82.0
	help_dica.offset_top = -100.0
	# estoque (embaixo, à direita)
	var est := PanelContainer.new()
	est.add_theme_stylebox_override("panel", Tema.painel_hud())
	est.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	est.grow_vertical = Control.GROW_DIRECTION_BEGIN
	est.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	est.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(est)
	stock_box = HBoxContainer.new()
	stock_box.add_theme_constant_override("separation", 14)
	est.add_child(stock_box)
	for r in RECURSOS:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 6)
		item.tooltip_text = r[1]
		var ic := Tema.icone(r[3])
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(30, 30)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if r[0] == "enguia":
				tr.modulate = Color(0.7, 1.0, 0.8)
			item.add_child(tr)
		else:
			var cor := ColorRect.new()
			cor.color = r[2]
			cor.custom_minimum_size = Vector2(10, 10)
			cor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			item.add_child(cor)
			var nome := _label(13, item, 3)
			nome.text = r[1]
			nome.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		var n := _label(18, item, 3)
		stock_box.add_child(item)
		stock_itens[r[0]] = [item, n]


func _pilula(fundo: Color, borda: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(fundo, Color(borda, 0.55), 1, 16, Vector2(18, 6)))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(p)
	return p


func _label(size: int, pai: Node, contorno: int = 6) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func _process(delta: float) -> void:
	if message_left > 0.0:
		message_left -= delta
		if message_left <= 0.0:
			message.text = ""
	message_box.visible = message.text != ""
	if toast_left > 0.0:
		toast_left -= delta
		if toast_left <= 0.0:
			toast_label.text = ""
	toast_box.visible = toast_label.text != ""
	prompt_box.visible = prompt_label.text != ""


func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ajuda"):
		help.visible = not help.visible
		atualizar_ajuda()
		help_dica.text = ("%s: esconder controles" if help.visible else "%s: controles") % Game.tecla("ajuda")


func _refresh_stock() -> void:
	for r in RECURSOS:
		var n := int(Game.stock.get(r[0], 0))
		var it: Array = stock_itens[r[0]]
		it[1].text = str(n)
		# peixe, enguia e os materiais dos colossos só aparecem quando há
		it[0].visible = n > 0 or r[0] in ["madeira", "pedra", "sal", "brasa"]


## Estado do canto de cima. d: fase ("Dia"/"Noite"), dia, total (0 = Modo Sem Fim), tempo,
## vida, vida_max, sino, sino_max, sino_nivel, frag, chips ([[texto, cor]]), skill, skill_pronto, oficio.
func set_estado(d: Dictionary) -> void:
	var noite: bool = d["fase"] == "Noite"
	fase_label.text = ("%s %d de %d" % [d["fase"], d["dia"], d["total"]]) if int(d["total"]) > 0 else "%s %d  ·  Sem Fim" % [d["fase"], d["dia"]]
	fase_label.add_theme_color_override("font_color", Tema.NOITE if noite else Tema.DIA)
	emblema.modulate = Color(0.55, 0.65, 1.0) if noite else Color.WHITE
	tempo_label.text = String(d["tempo"])
	_barra(vida_barra, float(d["vida"]), float(d["vida_max"]), "%d / %d")
	_barra(sino_barra, float(d["sino"]), float(d["sino_max"]), "%d / %d" + "  ·  nível %d" % int(d["sino_nivel"]))
	for i in 4:
		var f: Panel = frag_box.get_child(i)
		var cheio := i < int(d["frag"])
		f.add_theme_stylebox_override("panel", Tema.caixa(Tema.BRASA if cheio else Color(0, 0, 0, 0.4), Tema.BRASA_CLARA if cheio else Color(Tema.BORDA, 0.8), 1, 2, Vector2.ZERO))
	var chips_txt := str(d["chips"])
	if chips_txt != _chips_txt:
		_chips_txt = chips_txt
		for c in chips.get_children():
			c.queue_free()
		for ch in d["chips"]:
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", Tema.chip(ch[1]))
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var l := _label(14, p, 3)
			l.text = String(ch[0])
			l.add_theme_color_override("font_color", Color(ch[1]).lightened(0.35))
			chips.add_child(p)
	skill_label.text = "%s  ·  %s" % [Game.tecla("skill"), "pronto" if d["skill_pronto"] else "%ds" % int(d["skill"])]
	if float(d.get("skill2", -1.0)) >= 0.0:
		var s2 := float(d["skill2"])
		skill_label.text += "    %s  ·  %s" % [Game.tecla("skill2"), "pronto" if s2 <= 0.0 else "%ds" % int(s2)]
	if d.has("frasco"):
		skill_label.text += "    %s  ·  frasco %d/%d" % [Game.tecla("frasco"), int(d["frasco"].x), int(d["frasco"].y)]
	var extra := 0.0
	if String(d.get("arma", "")) != "":
		skill_label.text += "\n" + String(d["arma"])
		extra = 26.0
	# a dica dos controles sobe junto quando o cartão ganha a linha da arma lendária
	help_dica.offset_bottom = -82.0 - extra
	help_dica.offset_top = -100.0 - extra
	skill_label.add_theme_color_override("font_color", Tema.BRASA_CLARA if d["skill_pronto"] else Tema.TEXTO_APAGADO)
	oficio_label.text = String(d["oficio"])


func _barra(b: ProgressBar, valor: float, maximo: float, fmt: String) -> void:
	b.max_value = maxf(maximo, 1.0)
	b.value = clampf(valor, 0.0, b.max_value)
	(b.get_node("Texto") as Label).text = fmt % [mini(int(ceil(valor)), int(round(maximo))), int(round(maximo))]


func set_prompt(text: String) -> void:
	# as teclas podem ter sido trocadas (ou o jogador está no controle): mostra a de verdade
	var e := Game.tecla("interact")
	if e != "E" and text != "":
		text = text.replace("E:", e + ":").replace("Segure E", "Segure " + e)
	prompt_label.text = text


## Lista de controles (H), com as teclas atuais ou os botões do controle.
func atualizar_ajuda() -> void:
	var t := func(a: String) -> String: return Game.tecla(a)
	var mover := "Analógico esquerdo" if Game.usando_controle else "%s%s%s%s" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right")]
	help.text = "%s: mover  ·  %s: atacar (segure: golpe carregado)  ·  %s: rolar  ·  %s: habilidade  ·  %s: 2ª habilidade  ·  %s: Frasco de Brasa  ·  %s: árvore  ·  %s: falar e interagir\n%s: montar  ·  %s/%s/%s/%s: emotes  ·  %s: marcar no mapa  ·  %s: bestiário  ·  %s: modo foto  ·  %s: pausa\n%s: muro (%s)  ·  %s: torre-brasa (%s)  ·  %s: armadilha (%s, só Armadilheiro)\n%s: serraria (%s, Sino nível 2)  ·  %s: pedreira (%s, Sino nível 3)" % [
		mover, t.call("attack"), t.call("dash"), t.call("skill"), t.call("skill2"), t.call("frasco"), t.call("arvore"), t.call("interact"),
		t.call("montar"), t.call("emote_1"), t.call("emote_2"), t.call("emote_3"), t.call("emote_4"), t.call("ping"), t.call("bestiario"), t.call("modo_foto"), "Start" if Game.usando_controle else "Esc",
		t.call("build_wall"), Game.cost_text("muro"), t.call("build_tower"), Game.cost_text("torre"), t.call("build_trap"), Game.cost_text("armadilha"),
		t.call("build_serraria"), Game.cost_text("serraria"), t.call("build_pedreira"), Game.cost_text("pedreira")]


func set_objetivo(text: String) -> void:
	objetivo.text = text
	objetivo.visible = text != ""


func set_area(text: String) -> void:
	area_label.text = text


func set_lobby(text: String) -> void:
	if lobby_label.text != text:
		lobby_label.text = text
	lobby_box.visible = text != ""


func set_boss(text: String) -> void:
	boss_label.text = text
	boss_box.visible = text != ""


## Mensagem grande no centro. duration <= 0 deixa fixa.
func show_message(text: String, duration: float = 4.0) -> void:
	if desvio.is_valid():
		desvio.call(text, true, duration)
		return
	message.text = text
	message_left = duration
	message_box.visible = text != ""


func toast(text: String) -> void:
	if desvio.is_valid():
		desvio.call(text, false, 0.0)
		return
	toast_label.text = text
	toast_left = 2.5
	toast_box.visible = text != ""
