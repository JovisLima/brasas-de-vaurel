## Tela de conversa com os NPCs (lojas e falas).
## Em cima: retrato pequeno na moldura redonda, a fala do NPC e, separada dela, a regra da oficina.
## Embaixo: as opções (nome inteiro, custo com ícones, o que está fora de alcance fica apagado)
## e a ficha da opção escolhida: prévia 3D girando, atributos comparados com o que você usa,
## passiva, habilidades e o que falta para comprar.
## O mundo atrás fica desfocado e escuro, e as placas do mundo somem enquanto ela está aberta.
##
## Campos opcionais de cada opção (além de label/enabled/action/cor/icone):
##   "nome": nome curto do botão · "custo": Dictionary do estoque · "estado": etiqueta curta
##   "ficha": {"titulo", "tipo", "stats": [[rótulo, novo, atual (ou null), menor_melhor, sufixo]],
##             "texto": [[rótulo, texto]], "visual": {...} (prévia 3D), "aviso", "nota"}
extends Control

const Tema = preload("res://scripts/tema.gd")
const Previa3D = preload("res://scripts/previa_3d.gd")
const Encaixe = preload("res://scripts/encaixe.gd")

const MASCARA := "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= 1.0 - smoothstep(0.475, 0.5, distance(UV, vec2(0.5)));\n\tCOLOR = c;\n}\n"
## Na moldura (550 x 584): círculo do retrato e a placa do nome, em frações.
const M_RETRATO := Rect2(31.0 / 550.0, 29.0 / 584.0, 482.0 / 550.0, 482.0 / 584.0)
const M_PLACA := Rect2(110.0 / 550.0, 503.0 / 584.0, 330.0 / 550.0, 66.0 / 584.0)
## Menor tela em que dá para ler uma conversa (com a ficha ao lado e só com a lista). Numa menor, com o texto ampliado
## nas Opções, ela encolhe só o que falta: assim ainda sobram várias opções e a ficha à vista.
const MINIMO := Vector2(1280, 720)
const MINIMO_COMPACTA := Vector2(1000, 560)
const VERDE := Color(0.55, 0.92, 0.5)
const VERMELHO := Color(1.0, 0.45, 0.38)

var menu  # o menu.gd dono desta tela
var fundo: ColorRect
var janela: PanelContainer
var med_foto: TextureRect
var med_fundo: TextureRect
var med_3d: SubViewportContainer
var med_nome: Label
var nome: Label
var sub: Label
var fala: Label
var regra_caixa: PanelContainer
var regra: Label
var fechar: TextureButton
var col_opcoes: ScrollContainer
var lista: VBoxContainer
var ficha: PanelContainer
var f_previa: SubViewportContainer
var f_titulo: Label
var f_tipo: Label
var f_stats: GridContainer
var f_custo: HBoxContainer
var f_custo_rot: Label
var f_texto: RichTextLabel
var f_aviso: Label
var f_nota: Label
var dica: Label
var compacta := false


func _init(dono) -> void:
	menu = dono
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo = ColorRect.new()
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.color = Color(0.03, 0.02, 0.03, 0.7)
	var sh := load("res://scripts/desfoque.gdshader") as Shader
	if sh != null:
		var m := ShaderMaterial.new()
		m.shader = sh
		fundo.material = m
	add_child(fundo)
	janela = PanelContainer.new()
	add_child(janela)
	var margem := MarginContainer.new()
	for lado in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + lado, 6)
	janela.add_child(margem)
	var corpo := VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 12)
	margem.add_child(corpo)
	_montar_topo(corpo)
	corpo.add_child(_filete())
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 16)
	baixo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(baixo)
	col_opcoes = ScrollContainer.new()
	col_opcoes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_opcoes.follow_focus = true
	col_opcoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_opcoes.size_flags_stretch_ratio = 1.1
	baixo.add_child(col_opcoes)
	lista = VBoxContainer.new()
	lista.add_theme_constant_override("separation", 6)
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_opcoes.add_child(lista)
	_montar_ficha(baixo)
	dica = Label.new()
	dica.add_theme_font_size_override("font_size", 13)
	dica.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	corpo.add_child(dica)
	visible = false


func _ready() -> void:
	get_viewport().size_changed.connect(func():
		if visible:
			_posicionar())


func _filete() -> TextureRect:
	var filete := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(Tema.BRASA, 0.0))
	grad.add_point(0.5, Color(Tema.BRASA, 0.85))
	grad.set_color(grad.get_point_count() - 1, Color(Tema.BRASA, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.width = 256
	gt.height = 2
	filete.texture = gt
	filete.stretch_mode = TextureRect.STRETCH_SCALE
	filete.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	filete.custom_minimum_size = Vector2(0, 2)
	return filete


func _montar_topo(corpo: VBoxContainer) -> void:
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 18)
	corpo.add_child(topo)
	# medalhão: retrato (arte ou busto 3D) por baixo da moldura de cobre, nome na plaquinha
	var med := Control.new()
	med.custom_minimum_size = Vector2(168, 178)
	med.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(med)
	var mascara := ShaderMaterial.new()
	mascara.shader = Shader.new()
	mascara.shader.code = MASCARA
	med_fundo = _em(med, TextureRect.new(), M_RETRATO)
	med_fundo.texture = Tema.tex("retrato_fundo")
	med_fundo.material = mascara
	med_3d = _em(med, Previa3D.new(), M_RETRATO)
	med_3d.material = mascara
	med_foto = _em(med, TextureRect.new(), M_RETRATO)
	med_foto.material = mascara
	var anel: TextureRect = _em(med, TextureRect.new(), Rect2(0, 0, 1, 1))
	anel.texture = Tema.tex("moldura_retrato")
	med_nome = _em(med, Label.new(), M_PLACA)
	med_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	med_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	med_nome.add_theme_font_size_override("font_size", 13)
	med_nome.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	med_nome.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	med_nome.add_theme_constant_override("outline_size", 4)
	med_nome.clip_text = true
	# nome, fala (balão) e a regra da oficina, separada
	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.add_theme_constant_override("separation", 8)
	topo.add_child(direita)
	var linha_nome := HBoxContainer.new()
	linha_nome.add_theme_constant_override("separation", 12)
	direita.add_child(linha_nome)
	nome = Label.new()
	nome.add_theme_font_size_override("font_size", 28)
	nome.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	nome.add_theme_color_override("font_shadow_color", Color(0.6, 0.2, 0.05, 0.6))
	nome.add_theme_constant_override("shadow_offset_y", 2)
	linha_nome.add_child(nome)
	sub = Label.new()
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.size_flags_vertical = Control.SIZE_SHRINK_END
	linha_nome.add_child(sub)
	fechar = TextureButton.new()
	fechar.texture_normal = Tema.tex("fechar_normal")
	fechar.texture_hover = Tema.tex("fechar_hover")
	fechar.texture_pressed = Tema.tex("fechar_pressionado")
	fechar.focus_mode = Control.FOCUS_NONE
	fechar.tooltip_text = "Fechar (Esc)"
	fechar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	fechar.pressed.connect(menu.sair)
	linha_nome.add_child(fechar)
	var balao := PanelContainer.new()
	var est := Tema.caixa(Color(0.13, 0.105, 0.1, 0.92), Color(0.42, 0.26, 0.15, 0.8), 1, 10, Vector2(16, 10))
	balao.add_theme_stylebox_override("panel", est)
	direita.add_child(balao)
	fala = Label.new()
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.add_theme_font_size_override("font_size", 19)
	fala.add_theme_color_override("font_color", Tema.TEXTO)
	fala.add_theme_constant_override("line_spacing", 4)
	balao.add_child(fala)
	regra_caixa = PanelContainer.new()
	var er := Tema.caixa(Color(0.2, 0.12, 0.07, 0.75), Color(Tema.BRASA, 0.55), 0, 6, Vector2(12, 6))
	er.border_width_left = 3
	regra_caixa.add_theme_stylebox_override("panel", er)
	direita.add_child(regra_caixa)
	regra = Label.new()
	regra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	regra.add_theme_font_size_override("font_size", 15)
	regra.add_theme_color_override("font_color", Tema.BRASA_CLARA.lerp(Tema.TEXTO_SUAVE, 0.4))
	regra_caixa.add_child(regra)


func _montar_ficha(baixo: HBoxContainer) -> void:
	ficha = PanelContainer.new()
	ficha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ficha.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.06, 0.065, 0.92), Color(0.38, 0.24, 0.14, 0.9), 1, 10, Vector2(16, 12)))
	baixo.add_child(ficha)
	var rol := ScrollContainer.new()
	rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ficha.add_child(rol)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	rol.add_child(vb)
	var alto := HBoxContainer.new()
	alto.add_theme_constant_override("separation", 14)
	vb.add_child(alto)
	# prévia 3D do item vestido: arrasta para girar, ou usa os botões embaixo
	var col_previa := VBoxContainer.new()
	col_previa.add_theme_constant_override("separation", 4)
	alto.add_child(col_previa)
	f_previa = Previa3D.new()
	f_previa.custom_minimum_size = Vector2(250, 270)
	f_previa.permitir_arrastar()
	col_previa.add_child(f_previa)
	var giros := HBoxContainer.new()
	giros.add_theme_constant_override("separation", 6)
	giros.alignment = BoxContainer.ALIGNMENT_CENTER
	col_previa.add_child(giros)
	for g in [["⟲", -0.6], ["⟳", 0.6]]:
		var bg := Button.new()
		bg.text = g[0]
		bg.tooltip_text = "Girar o personagem (ou arraste a imagem)"
		bg.custom_minimum_size = Vector2(56, 30)
		bg.focus_mode = Control.FOCUS_NONE
		bg.pressed.connect(func(): f_previa.girar(float(g[1])))
		giros.add_child(bg)
	f_previa.visibility_changed.connect(func(): giros.visible = f_previa.visible)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	alto.add_child(info)
	f_titulo = Label.new()
	f_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_titulo.add_theme_font_size_override("font_size", 22)
	info.add_child(f_titulo)
	f_tipo = Label.new()
	f_tipo.add_theme_font_size_override("font_size", 14)
	f_tipo.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	info.add_child(f_tipo)
	f_stats = GridContainer.new()
	f_stats.columns = 3
	f_stats.add_theme_constant_override("h_separation", 14)
	f_stats.add_theme_constant_override("v_separation", 3)
	info.add_child(f_stats)
	f_custo_rot = Label.new()
	f_custo_rot.text = "Custo (você tem / precisa)"
	f_custo_rot.add_theme_font_size_override("font_size", 13)
	f_custo_rot.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	info.add_child(f_custo_rot)
	f_custo = HBoxContainer.new()
	f_custo.add_theme_constant_override("separation", 12)
	info.add_child(f_custo)
	f_aviso = Label.new()
	f_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_aviso.add_theme_font_size_override("font_size", 15)
	f_aviso.add_theme_color_override("font_color", VERMELHO)
	info.add_child(f_aviso)
	f_texto = RichTextLabel.new()
	f_texto.bbcode_enabled = true
	f_texto.fit_content = true
	f_texto.scroll_active = false
	f_texto.add_theme_font_size_override("normal_font_size", 16)
	f_texto.add_theme_font_size_override("bold_font_size", 16)
	f_texto.add_theme_color_override("default_color", Tema.TEXTO)
	f_texto.add_theme_constant_override("line_separation", 3)
	vb.add_child(f_texto)
	f_nota = Label.new()
	f_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_nota.add_theme_font_size_override("font_size", 14)
	f_nota.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	vb.add_child(f_nota)


func _em(pai: Control, c: Control, r: Rect2) -> Control:
	c.anchor_left = r.position.x
	c.anchor_top = r.position.y
	c.anchor_right = r.end.x
	c.anchor_bottom = r.end.y
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if c is TextureRect:
		c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pai.add_child(c)
	return c


## cv = [kind do NPC, nome na placa]. Devolve o primeiro botão que dá para escolher.
func abrir(cv: Array, title: String, text: String, options: Array) -> Button:
	for c in lista.get_children():
		lista.remove_child(c)
		c.queue_free()
	var kind := String(cv[0])
	med_nome.text = String(cv[1])
	var foto := Tema.tex("retrato_" + kind)
	med_foto.texture = foto
	med_foto.visible = foto != null
	med_3d.visible = foto == null
	if foto == null:
		med_3d.mostrar_npc(kind)
	var partes := title.split(", ", true, 1)
	nome.text = partes[0]
	sub.text = partes[1] if partes.size() > 1 else ""
	var fr := _separar_fala(Game.com_teclas(text))
	fala.text = fr[0]
	fala.get_parent().visible = fr[0] != ""
	regra.text = fr[1]
	regra_caixa.visible = fr[1] != ""
	fechar.visible = menu.tem_saida() and fechar.texture_normal != null
	mostrar_rodape(menu._rodape)
	# sem ficha nem detalhe em nenhuma opção: só a lista, mais larga
	compacta = true
	for opt in options:
		if opt.has("ficha") or _detalhe(opt) != "":
			compacta = false
	ficha.visible = not compacta
	# o cursor começa no alto da lista (mesmo num item que ainda não dá para comprar, para ler o custo),
	# e não no "Até mais" lá embaixo
	var primeiro: Button = null
	for opt in options:
		var b := _botao(opt)
		lista.add_child(b)
		if primeiro == null:
			primeiro = b
	_posicionar()
	call_deferred("_posicionar")
	col_opcoes.scroll_vertical = 0
	if not compacta and not options.is_empty():
		_mostrar_ficha(options[0] if primeiro == null else primeiro.get_meta("opt"))
	visible = true
	return primeiro


## O texto dos NPCs vem como "fala entre aspas" + regra. Separa os dois.
func _separar_fala(text: String) -> Array:
	var t := text.strip_edges()
	if t.begins_with("\""):
		var fim := t.find("\"", 1)
		if fim > 0:
			return [t.substr(0, fim + 1), t.substr(fim + 1).strip_edges()]
	# sem fala entre aspas: é tudo regra (por exemplo, a situação dos vigias)
	return ["", t]


func _posicionar() -> void:
	Encaixe.encolher(menu, menu.raiz, Encaixe.quanto(MINIMO_COMPACTA if compacta else MINIMO, get_viewport_rect().size))
	var tela: Vector2 = menu.raiz.size
	var largura := minf(tela.x - 60.0, 1340.0)
	var altura := minf(tela.y - 60.0, 760.0)
	if compacta:
		largura = minf(largura, 980.0)
		altura = minf(altura, 300.0 + 62.0 * lista.get_child_count())
	else:
		altura = minf(altura, 300.0 + maxf(62.0 * lista.get_child_count(), 380.0))
	# por âncoras e margens: se o mínimo do conteúdo crescer por um instante (texto ainda sem largura),
	# a janela volta ao tamanho certo quando ele assentar
	var x := (tela.x - largura) / 2.0
	var y := (tela.y - altura) / 2.0 + 10.0
	janela.set_anchors_preset(Control.PRESET_TOP_LEFT)
	janela.offset_left = x
	janela.offset_top = y
	janela.offset_right = x + largura
	janela.offset_bottom = y + altura


## Nome do botão: o campo "nome", ou a primeira parte do rótulo.
static func nome_de(opt: Dictionary) -> String:
	if opt.has("nome"):
		return String(opt["nome"])
	return Game.com_teclas(String(opt["label"])).split("\n")[0].split("  ·  ")[0].strip_edges()


func mostrar_rodape(texto: String) -> void:
	dica.text = Game.com_teclas(texto)


## O que o rótulo tem além do nome (para quem não tem ficha).
static func _detalhe(opt: Dictionary) -> String:
	if opt.has("nome"):
		return ""
	var rot := Game.com_teclas(String(opt["label"])).replace("\n      ", "\n")
	var primeira := rot.split("\n")[0]
	var resto := rot.substr(primeira.length()).strip_edges()
	var segs := primeira.split("  ·  ")
	segs.remove_at(0)
	var extra := "  ·  ".join(segs)
	if extra != "" and resto != "":
		return extra + "\n" + resto
	return extra + resto


func _botao(opt: Dictionary) -> Button:
	var b := Button.new()
	b.set_meta("opt", opt)
	b.set_meta("rotulo", String(opt["label"]))
	b.disabled = not bool(opt.get("enabled", true))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 54)
	b.clip_contents = false
	for estado in [["normal", "normal"], ["hover", "hover"], ["pressed", "pressionado"], ["disabled", "desativado"], ["focus", "hover"]]:
		b.add_theme_stylebox_override(estado[0], Tema.botao(estado[1], true))
	var linha := HBoxContainer.new()
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 16
	linha.offset_right = -16
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(linha)
	var ic := Tema.icone(String(opt.get("icone", "")))
	if ic != null:
		var tr := TextureRect.new()
		tr.texture = ic
		tr.custom_minimum_size = Vector2(30, 30)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(tr)
	var n := Label.new()
	n.text = nome_de(opt) if not compacta else Game.com_teclas(String(opt["label"])).split("\n")[0]
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.add_theme_font_size_override("font_size", 17)
	var cor: Color = opt.get("cor", Color.WHITE)
	n.add_theme_color_override("font_color", Tema.TEXTO if cor == Color.WHITE else cor)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(n)
	var estado := String(opt.get("estado", ""))
	if estado != "":
		var e := Label.new()
		e.text = estado
		e.add_theme_font_size_override("font_size", 13)
		e.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		e.add_theme_stylebox_override("normal", Tema.chip(Tema.BRASA if not b.disabled else Tema.TEXTO_APAGADO))
		e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(e)
	var custo: Dictionary = opt.get("custo", {})
	if not custo.is_empty():
		linha.add_child(_custos(custo, false))
	if b.disabled:
		linha.modulate = Color(1, 1, 1, 0.5)
	b.pressed.connect(menu._on_pick.bind(opt))
	b.mouse_entered.connect(func(): _mostrar_ficha(opt))
	b.focus_entered.connect(func(): _mostrar_ficha(opt))
	# o nome pode quebrar em duas linhas: o botão cresce junto
	linha.minimum_size_changed.connect(_ajustar_botao.bind(linha))
	return b


func _ajustar_botao(linha: Control) -> void:
	var b := linha.get_parent() as Control
	if b != null and not b.is_queued_for_deletion():
		b.custom_minimum_size.y = maxf(54.0, linha.get_combined_minimum_size().y + 14.0)


## Fileira de custos com ícones. Vermelho = falta. `com_estoque` mostra "tem/precisa".
func _custos(custo: Dictionary, com_estoque: bool) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8 if not com_estoque else 14)
	hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in custo:
		var tem := Game.total(k)
		var precisa := int(custo[k])
		var par := HBoxContainer.new()
		par.add_theme_constant_override("separation", 3)
		par.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(par)
		var nome_k: String = "peixe" if k == "enguia" else k
		var ic := Tema.icone(nome_k)
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.custom_minimum_size = Vector2(22, 22) if not com_estoque else Vector2(26, 26)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.tooltip_text = String(Game.NOMES_ESTOQUE.get(k, k))
			par.add_child(tr)
		var l := Label.new()
		var txt := str(precisa) if ic != null else "%d %s" % [precisa, Game.NOMES_ESTOQUE.get(k, k)]
		l.text = ("%d/%s" % [tem, txt]) if com_estoque else txt
		l.add_theme_font_size_override("font_size", 15 if not com_estoque else 16)
		l.add_theme_color_override("font_color", VERMELHO if tem < precisa else (VERDE if com_estoque else Tema.TEXTO))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		par.add_child(l)
	return hb


static func _num(v: float) -> String:
	if is_equal_approx(v, roundf(v)):
		return str(int(roundf(v)))
	var t := "%.2f" % v
	t = t.rstrip("0").rstrip(".")
	return t.replace(".", ",")


func _mostrar_ficha(opt: Dictionary) -> void:
	if compacta:
		return
	var f: Dictionary = opt.get("ficha", {})
	var cor: Color = opt.get("cor", Color.WHITE)
	f_titulo.text = String(f.get("titulo", nome_de(opt)))
	f_titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA if cor == Color.WHITE else cor)
	f_tipo.text = Game.com_teclas(String(f.get("tipo", "")))
	f_tipo.visible = f_tipo.text != ""
	for c in f_stats.get_children():
		f_stats.remove_child(c)
		c.queue_free()
	for s in f.get("stats", []):
		_linha_stat(s)
	f_stats.visible = f_stats.get_child_count() > 0
	for c in f_custo.get_children():
		f_custo.remove_child(c)
		c.queue_free()
	var custo: Dictionary = opt.get("custo", {})
	if not custo.is_empty():
		f_custo.add_child(_custos(custo, true))
	f_custo.visible = not custo.is_empty()
	f_custo_rot.visible = f_custo.visible
	var aviso := String(f.get("aviso", ""))
	if aviso == "" and not custo.is_empty() and not Game.can_pay(custo) and bool(opt.get("enabled", true)) == false:
		var faltas: PackedStringArray = []
		for k in custo:
			var falta := int(custo[k]) - Game.total(k)
			if falta > 0:
				faltas.append("%d %s" % [falta, Game.NOMES_ESTOQUE.get(k, k)])
		aviso = "Falta: " + ", ".join(faltas)
	f_aviso.text = aviso
	f_aviso.visible = aviso != ""
	var bb := ""
	for t in f.get("texto", []):
		if bb != "":
			bb += "\n"
		bb += "[color=#%s][b]%s[/b][/color]  %s" % [Tema.BRASA_CLARA.to_html(false), t[0], Game.com_teclas(t[1])]
	if f.is_empty():
		bb = _detalhe(opt)
	f_texto.text = bb
	f_texto.visible = bb != ""
	f_nota.text = Game.com_teclas(String(f.get("nota", "")))
	f_nota.visible = f_nota.text != ""
	var vis: Dictionary = f.get("visual", {})
	f_previa.visible = not vis.is_empty()
	if not vis.is_empty():
		f_previa.giro = 0.45
		f_previa.mostrar_personagem(vis)


## [rótulo, novo, atual (null = sem comparação), menor_é_melhor, sufixo]
func _linha_stat(s: Array) -> void:
	var rot := Label.new()
	rot.text = String(s[0])
	rot.add_theme_font_size_override("font_size", 16)
	rot.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	f_stats.add_child(rot)
	var val := Label.new()
	var sufixo := String(s[4]) if s.size() > 4 else ""
	val.text = _num(float(s[1])) + sufixo if typeof(s[1]) != TYPE_STRING else String(s[1])
	val.add_theme_font_size_override("font_size", 17)
	val.add_theme_color_override("font_color", Tema.TEXTO)
	f_stats.add_child(val)
	var dif := Label.new()
	dif.add_theme_font_size_override("font_size", 15)
	if s[2] != null and typeof(s[1]) != TYPE_STRING:
		var d := float(s[1]) - float(s[2])
		var melhor := d < 0.0 if bool(s[3]) else d > 0.0
		if absf(d) < 0.001:
			dif.text = "igual"
			dif.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
		else:
			dif.text = "(%s%s%s)" % ["+" if d > 0.0 else "−", _num(absf(d)), sufixo]
			dif.add_theme_color_override("font_color", VERDE if melhor else VERMELHO)
	f_stats.add_child(dif)
