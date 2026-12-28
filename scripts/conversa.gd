## Tela de conversa com os NPCs e as obras da vila (lojas, melhorias e falas), em forma de vitrine.
## Em cima: retrato na moldura redonda, a fala, a regra da casa e o que o jogador carrega do que ali se gasta.
## Embaixo: as opções em quadros (vitrine_quadro.gd, arrumados por vitrine_grade.gd) e a ficha da escolhida: prévia 3D
## girando, atributos comparados com o que você usa, passiva, habilidades, o custo e o botão de fazer.
## O mundo atrás fica desfocado e escuro, e as placas do mundo somem enquanto ela está aberta.
##
## Escolher e fazer são duas coisas: o mouse em cima mostra a ficha, um clique escolhe e o botão da ficha (ou dois cliques)
## faz; no teclado e no controle, as setas escolhem e Enter ou A faz.
##
## Campos opcionais de cada opção (além de label/enabled/action/cor/icone). Os que o convidado do coop precisa receber
## estão em `NA_REDE`:
##   "nome": nome curto · "custo": Dictionary do estoque · "estado": etiqueta curta · "verbo": texto do botão da ficha
##   "forma": "quadro", "troca", "degrau" ou "obra"; sem forma = resposta · "niveis": [tem, total], em bolinhas
##   "foco": o cursor começa nesta
##   "recebe": Dictionary do que entra no estoque ao fazer (trocas e pedidos)
##   "grupo": título em cima do primeiro de cada grupo, com "grupo_nota" à direita · "imagem": foto da vitrine
##   "elemento": id de elementos.gd · "selo": diz que já é do jogador (na mão, no cinto, grátis), então não apaga
##   "ficha": {"titulo", "tipo", "stats": [[rótulo, novo, atual (ou null), menor_melhor, sufixo, máximo da barra]],
##             "compara": nome do que está em uso, "elemento": id (em quem bate mais e menos), "forte": quanto bate mais, "texto": [[rótulo, texto]],
##             "visual": {...} (prévia 3D do personagem; {"vigia": nível}, {"obras": [modelos]} e {"bicho": espécie} mostram o resto), "aviso", "nota"}
extends Control

const Tema = preload("res://scripts/tema.gd")
const Previa3D = preload("res://scripts/previa_3d.gd")
const Encaixe = preload("res://scripts/encaixe.gd")
const Grade = preload("res://scripts/vitrine_grade.gd")
const Quadro = preload("res://scripts/vitrine_quadro.gd")
const Elementos = preload("res://scripts/elementos.gd")

const NA_REDE := ["nome", "custo", "estado", "verbo", "forma", "recebe", "niveis", "grupo", "grupo_nota", "imagem", "elemento", "selo", "foco", "ficha"]

const MASCARA := "shader_type canvas_item;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV);\n\tc.a *= 1.0 - smoothstep(0.475, 0.5, distance(UV, vec2(0.5)));\n\tCOLOR = c;\n}\n"
## Na moldura (550 x 584): círculo do retrato e a placa do nome, em frações.
const M_RETRATO := Rect2(31.0 / 550.0, 29.0 / 584.0, 482.0 / 550.0, 482.0 / 584.0)
const M_PLACA := Rect2(110.0 / 550.0, 503.0 / 584.0, 330.0 / 550.0, 66.0 / 584.0)
## Menor tela em que dá para ler uma conversa (com a ficha ao lado e só com a lista). Numa menor, com o texto ampliado
## nas Opções, ela encolhe só o que falta: assim ainda sobram várias opções e a ficha à vista.
const MINIMO := Vector2(1280, 720)
const MINIMO_COMPACTA := Vector2(1000, 560)
const VERDE := Quadro.VERDE
const VERMELHO := Quadro.VERMELHO
## Quanto o mouse precisa parar num quadro para a ficha mostrar o item (s): passar por cima não troca a prévia a cada um.
const PARADA := 0.09
## Quanto a ficha rola por segundo com a tecla apertada (px).
const ROLA_POR_S := 700.0
## Altura do palco da ficha, e até onde ele cede para um texto comprido (com os elementos embaixo do nome, cede menos).
const PALCO_ALTO := 226.0
const PALCO_MINIMO := 150.0
const PALCO_MINIMO_ELEMENTO := 174.0
## Altura do que não muda na janela: molduras, risco, folgas e o pé.
const SOBRA := 152.0
const LETRAS_POR_LINHA := 68.0
## Materiais que cabem na bolsa do alto.
const BOLSA_MAX := 9

var menu  # o menu.gd dono desta tela
var fundo: ColorRect
var janela: PanelContainer
var topo: HBoxContainer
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
var bolsa: HBoxContainer
var col_opcoes: ScrollContainer
var lista: Container
var ficha: PanelContainer
var f_palco: PanelContainer
var f_luz: TextureRect
var f_previa: SubViewportContainer
var f_figura: TextureRect
var f_titulo: Label
var f_tipo: Label
var f_niveis: HBoxContainer
var f_elemento: VBoxContainer
var f_rol: ScrollContainer
var f_info: VBoxContainer
var f_compara: Label
var f_stats: GridContainer
var f_recebe: HBoxContainer
var f_custo: HBoxContainer
var f_texto: RichTextLabel
var f_aviso: Label
var f_nota: Label
var f_fazer: Button
var adeus: Button
var dica: Label
var compacta := false
## Só há uma coisa a ver ou fazer aqui: a ficha dela ocupa a janela toda, sem a coluna dos quadros.
var sozinha := false
## Altura que a mais comprida das fichas desta tela pede (ver _medir_fichas).
var _alto_ficha := 0.0
## A opção escolhida (um clique, ou o foco do teclado) e a que o mouse está olhando.
var escolhida := {}
var _olhando := {}
## O tamanho da janela e o do palco dependem do conteúdo, e um mexe no outro: acertam no quadro seguinte, uma vez só.
var _arrumar_janela := false
var _arrumar_palco := false
var _parou := 0.0
## A ficha não coube inteira (texto ampliado nas Opções): sem o mouse, ela rola pelo teclado ou pelo analógico direito.
var _ficha_rola := false
var _rolado := 0.0
## Depois de fazer uma coisa a tela costuma reabrir: volta no mesmo item. [kind, nome, rolagem, quando (ms)]
var _volta_em: Array = []
var _kind := ""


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
		margem.add_theme_constant_override("margin_" + lado, 2)
	janela.add_child(margem)
	var corpo := VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 10)
	margem.add_child(corpo)
	_montar_topo(corpo)
	corpo.add_child(_filete())
	var baixo := HBoxContainer.new()
	baixo.add_theme_constant_override("separation", 18)
	baixo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo.add_child(baixo)
	col_opcoes = ScrollContainer.new()
	col_opcoes.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_opcoes.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE  # a largura não muda quando a barra aparece
	col_opcoes.follow_focus = true
	col_opcoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_opcoes.size_flags_stretch_ratio = 1.12
	baixo.add_child(col_opcoes)
	# folga em volta dos quadros: o aro aceso do escolhido passa da beira deles
	var folga := MarginContainer.new()
	folga.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for lado in [["left", 6], ["right", 12], ["top", 4], ["bottom", 6]]:
		folga.add_theme_constant_override("margin_" + lado[0], lado[1])
	col_opcoes.add_child(folga)
	lista = Grade.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folga.add_child(lista)
	# a altura certa só se sabe depois que os textos quebram linha e os quadros se arrumam
	for c in [topo, lista]:
		c.minimum_size_changed.connect(func(): _arrumar_janela = true)
	_montar_ficha(baixo)
	var pe := HBoxContainer.new()
	corpo.add_child(pe)
	adeus = Button.new()
	adeus.add_theme_font_size_override("font_size", 17)
	adeus.custom_minimum_size = Vector2(190, 38)
	for estado in [["normal", "normal"], ["hover", "hover"], ["pressed", "pressionado"], ["focus", "hover"]]:
		adeus.add_theme_stylebox_override(estado[0], Tema.botao(estado[1], true))
	adeus.pressed.connect(func(): menu._on_pick(adeus.get_meta("opt")))
	pe.add_child(adeus)
	dica = Label.new()
	dica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dica.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dica.add_theme_font_size_override("font_size", 14)
	dica.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pe.add_child(dica)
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
	topo = HBoxContainer.new()
	topo.add_theme_constant_override("separation", 18)
	corpo.add_child(topo)
	# medalhão: retrato (arte ou busto 3D) por baixo da moldura de cobre, nome na plaquinha
	var med := Control.new()
	med.custom_minimum_size = Vector2(120, 127)
	med.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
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
	med_nome.add_theme_font_size_override("font_size", 12)
	med_nome.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	med_nome.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	med_nome.add_theme_constant_override("outline_size", 4)
	med_nome.clip_text = true
	# nome, fala (balão) e a regra da oficina, separada
	var direita := VBoxContainer.new()
	direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	direita.add_theme_constant_override("separation", 6)
	topo.add_child(direita)
	var linha_nome := HBoxContainer.new()
	linha_nome.add_theme_constant_override("separation", 12)
	direita.add_child(linha_nome)
	nome = Label.new()
	nome.add_theme_font_override("font", Tema.fonte(true, 700))
	nome.add_theme_font_size_override("font_size", 27)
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
	bolsa = HBoxContainer.new()
	bolsa.add_theme_constant_override("separation", 6)
	bolsa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha_nome.add_child(bolsa)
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
	var est := Tema.caixa(Color(0.13, 0.105, 0.1, 0.92), Color(0.42, 0.26, 0.15, 0.8), 1, 8, Vector2(14, 7))
	balao.add_theme_stylebox_override("panel", est)
	direita.add_child(balao)
	fala = Label.new()
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fala.add_theme_font_size_override("font_size", 19)
	fala.add_theme_color_override("font_color", Tema.TEXTO)
	fala.add_theme_constant_override("line_spacing", 2)
	balao.add_child(fala)
	regra_caixa = PanelContainer.new()
	var er := Tema.caixa(Color(0.2, 0.12, 0.07, 0.75), Color(Tema.BRASA, 0.55), 0, 6, Vector2(12, 4))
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
	ficha.add_theme_stylebox_override("panel", Tema.caixa(Color(0.07, 0.06, 0.065, 0.92), Color(0.38, 0.24, 0.14, 0.9), 1, 10, Vector2(14, 12)))
	baixo.add_child(ficha)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	ficha.add_child(vb)
	# palco: à esquerda o nome e o elemento; à direita, na luz da raridade, a prévia 3D do item vestido (arrasta para
	# girar) ou a figura do que não se veste
	f_palco = PanelContainer.new()
	f_palco.add_theme_stylebox_override("panel", Tema.caixa(Color(0.03, 0.025, 0.03, 0.85), Color(0.3, 0.19, 0.12, 0.8), 1, 8, Vector2(1, 1)))
	f_palco.custom_minimum_size.y = PALCO_ALTO
	f_palco.clip_contents = true
	vb.add_child(f_palco)
	var fundo_palco := Control.new()
	fundo_palco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f_palco.add_child(fundo_palco)
	f_luz = _em(fundo_palco, TextureRect.new(), Rect2(0.36, -0.2, 0.72, 1.4))
	f_luz.texture = Quadro.luz()
	f_luz.stretch_mode = TextureRect.STRETCH_SCALE
	f_previa = _em(fundo_palco, Previa3D.new(), Rect2(0.46, 0, 0.54, 1))
	f_previa.recuo = 0.85  # o palco é baixo: as armas compridas passavam do alto dele
	f_previa.permitir_arrastar()
	f_previa.tooltip_text = "Arraste para girar"
	f_figura = _em(fundo_palco, TextureRect.new(), Rect2(0.52, 0.1, 0.42, 0.8))
	f_figura.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var placa := VBoxContainer.new()
	_em(fundo_palco, placa, Rect2(0, 0, 0.5, 1))
	placa.offset_left = 14
	placa.offset_top = 10
	placa.offset_bottom = -10
	placa.add_theme_constant_override("separation", 4)
	f_titulo = Label.new()
	f_titulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_titulo.add_theme_font_override("font", Tema.fonte(true, 700))
	f_titulo.add_theme_font_size_override("font_size", 23)
	f_titulo.add_theme_constant_override("line_spacing", -2)
	placa.add_child(f_titulo)
	f_tipo = Label.new()
	f_tipo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_tipo.add_theme_font_size_override("font_size", 16)
	f_tipo.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	placa.add_child(f_tipo)
	f_niveis = HBoxContainer.new()
	placa.add_child(f_niveis)
	var folga := Control.new()
	folga.size_flags_vertical = Control.SIZE_EXPAND_FILL
	folga.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(folga)
	f_elemento = VBoxContainer.new()
	f_elemento.add_theme_constant_override("separation", 3)
	placa.add_child(f_elemento)
	# atributos e textos: rolam se um dia não couberem
	f_rol = ScrollContainer.new()
	f_rol.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	f_rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	f_rol.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(f_rol)
	f_info = VBoxContainer.new()
	var info := f_info
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 7)
	f_rol.add_child(info)
	info.minimum_size_changed.connect(func(): _arrumar_palco = true)
	f_rol.resized.connect(func(): _arrumar_palco = true)
	f_compara = Label.new()
	f_compara.add_theme_font_size_override("font_size", 14)
	f_compara.add_theme_color_override("font_color", Tema.TEXTO_APAGADO.lightened(0.2))
	info.add_child(f_compara)
	f_stats = GridContainer.new()
	f_stats.columns = 4
	f_stats.add_theme_constant_override("h_separation", 12)
	f_stats.add_theme_constant_override("v_separation", 1)
	info.add_child(f_stats)
	f_recebe = HBoxContainer.new()
	f_recebe.add_theme_constant_override("separation", 12)
	info.add_child(f_recebe)
	f_texto = RichTextLabel.new()
	f_texto.bbcode_enabled = true
	f_texto.fit_content = true
	f_texto.scroll_active = false
	f_texto.mouse_filter = Control.MOUSE_FILTER_PASS
	f_texto.add_theme_font_size_override("normal_font_size", 16)
	f_texto.add_theme_font_size_override("bold_font_size", 16)
	f_texto.add_theme_font_override("bold_font", Tema.fonte(false, 700))
	f_texto.add_theme_color_override("default_color", Tema.TEXTO)
	f_texto.add_theme_constant_override("line_separation", 1)
	info.add_child(f_texto)
	f_nota = Label.new()
	f_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_nota.add_theme_font_size_override("font_size", 15)
	f_nota.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	info.add_child(f_nota)
	# o pé da ficha não rola: quanto custa, o que falta e o botão de fazer
	f_aviso = Label.new()
	f_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	f_aviso.add_theme_font_size_override("font_size", 16)
	f_aviso.add_theme_color_override("font_color", VERMELHO)
	vb.add_child(f_aviso)
	var pe := HBoxContainer.new()
	pe.add_theme_constant_override("separation", 14)
	pe.custom_minimum_size.y = 52
	vb.add_child(pe)
	f_custo = HBoxContainer.new()
	f_custo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(f_custo)
	f_fazer = Button.new()
	f_fazer.focus_mode = Control.FOCUS_NONE  # no teclado e no controle, quem faz é o próprio quadro
	f_fazer.custom_minimum_size = Vector2(196, 50)
	f_fazer.add_theme_font_override("font", Tema.fonte(true, 700))
	f_fazer.add_theme_font_size_override("font_size", 19)
	f_fazer.add_theme_color_override("font_color", Color.WHITE)
	for estado in [["normal", "pressionado"], ["hover", "hover"], ["pressed", "pressionado"], ["disabled", "desativado"]]:
		f_fazer.add_theme_stylebox_override(estado[0], Tema.botao(estado[1]))
	f_fazer.pressed.connect(func(): _fazer(escolhida))
	pe.add_child(f_fazer)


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


## cv = [kind do NPC, nome na placa] ou, nas obras da vila, [kind, nome, figura do medalhão]. Devolve o botão em que o cursor começa.
func abrir(cv: Array, title: String, text: String, options: Array) -> Button:
	_esvaziar(lista)
	_kind = String(cv[0])
	med_nome.text = String(cv[1])
	var foto := Quadro.imagem(String(cv[2])) if cv.size() > 2 else Tema.tex("retrato_" + _kind)
	med_foto.texture = foto
	med_foto.visible = foto != null
	med_3d.visible = foto == null
	if foto == null:
		med_3d.mostrar_npc(_kind)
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
	# sem ficha nem detalhe em nenhuma opção: só as respostas, mais larga
	compacta = true
	for opt in options:
		if opt.has("ficha") or opt.has("forma") or _detalhe(opt) != "":
			compacta = false
	ficha.visible = not compacta
	_alto_ficha = 0.0 if compacta else _medir_fichas(options)
	_encher_bolsa(options)
	adeus.visible = false
	var grupo := ""
	var primeiro: Button = null
	var voltar: Button = null
	var lembra: bool = not _volta_em.is_empty() and _volta_em[0] == _kind and Time.get_ticks_msec() - int(_volta_em[3]) < 2500
	for opt in options:
		# na vitrine, a despedida (ou o "Voltar") não é um item: vai para o pé da tela
		if not compacta and not opt.has("forma") and bool(opt.get("enabled", true)) and (opt == menu._volta or not (opt["action"] as Callable).is_valid()):
			adeus.text = nome_de(opt)
			adeus.set_meta("opt", opt)
			adeus.visible = true
			continue
		var g := String(opt.get("grupo", grupo))
		if g != grupo:
			grupo = g
			lista.add_child(Quadro.titulo(g, Game.com_teclas(String(opt.get("grupo_nota", "")))))
		var b := _botao(opt)
		lista.add_child(b)
		# o cursor começa no primeiro item à venda (mesmo num que ainda não dá para comprar, para ler o custo)
		if primeiro == null or opt.has("foco") or (primeiro.get_meta("forma", "") == "obra" and b.get_meta("forma", "") in ["quadro", "troca"]):
			primeiro = b
		if lembra and nome_de(opt) == _volta_em[1]:
			voltar = b
	if voltar != null:
		primeiro = voltar
	sozinha = not compacta and lista.get_child_count() == 1
	col_opcoes.visible = not sozinha
	f_fazer.focus_mode = Control.FOCUS_ALL if sozinha else Control.FOCUS_NONE
	_posicionar()
	call_deferred("_posicionar")
	col_opcoes.scroll_vertical = int(_volta_em[2]) if voltar != null else 0
	_volta_em = []
	_olhando = {}
	escolhida = {}
	if primeiro != null:
		_escolher(primeiro.get_meta("opt"))
	visible = true
	if sozinha:
		return f_fazer if f_fazer.visible and not f_fazer.disabled else adeus
	return primeiro


## Quanto pede, mais ou menos, a mais comprida das fichas, para a janela não mudar de tamanho ao passar de uma para outra.
## Se a conta errar por pouco, o palco cede (_folgar_ficha); se errar por muito, a ficha rola.
func _medir_fichas(options: Array) -> float:
	var maior := 0.0
	for opt in options:
		var f: Dictionary = opt.get("ficha", {})
		var alto: float = 27.0 * f.get("stats", []).size() + (26.0 if f.has("compara") else 0.0) + (30.0 if String(f.get("aviso", "")) != "" else 0.0)
		for t in f.get("texto", []) + [["", f.get("nota", "")]]:
			var letras := String(t[0]).length() + String(t[1]).length()
			alto += 24.0 * ceilf(letras / LETRAS_POR_LINHA)
		if _mostra_recebe(opt):
			alto += 72.0
		if not (opt.get("custo", {}) as Dictionary).is_empty():
			alto += 90.0  # custo, botão e "Falta: ..."
		elif bool(opt.get("enabled", true)):
			alto += 60.0
		maior = maxf(maior, alto)
	return PALCO_ALTO + 40.0 + maxf(maior, 90.0)


## Nas trocas os números do estoque já dizem o que entra: a fileira "Você recebe" fica para quem não os tem.
static func _mostra_recebe(opt: Dictionary) -> bool:
	return opt.has("recebe") and (String(opt.get("forma", "")) != "troca" or (opt.get("ficha", {}).get("stats", []) as Array).is_empty())


## O que o jogador tem do que se gasta nesta tela. Os quatro de base primeiro; dos outros, só o que ele carrega.
func _encher_bolsa(options: Array) -> void:
	_esvaziar(bolsa)
	var gastos := {}
	for opt in options:
		gastos.merge(opt.get("custo", {}))
	var mostra: Array = ["madeira", "pedra", "sal", "brasa"].filter(func(k): return gastos.has(k))
	mostra += gastos.keys().filter(func(k): return not k in mostra and Game.total(k) > 0)
	for k in mostra.slice(0, BOLSA_MAX):
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override("panel", Tema.caixa(Color(0.03, 0.025, 0.03, 0.6), Color(Tema.BORDA, 0.5), 1, 12, Vector2(7, 1)))
		chip.tooltip_text = Game.nome_material(k)
		var par := HBoxContainer.new()
		par.add_theme_constant_override("separation", 4)
		par.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(par)
		var ic := Tema.icone(k)
		if ic != null:
			par.add_child(Quadro.figura(ic, 24))
		var l := Label.new()
		l.text = str(Game.total(k))
		l.add_theme_font_size_override("font_size", 17)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		par.add_child(l)
		bolsa.add_child(chip)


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
	Encaixe.encolher(menu, menu.raiz, Encaixe.quanto(MINIMO if not compacta and not sozinha else MINIMO_COMPACTA, get_viewport_rect().size))
	var tela: Vector2 = menu.raiz.size
	var largura := minf(tela.x - 60.0, 1380.0)
	var altura := minf(tela.y - 40.0, 860.0)
	if compacta:
		largura = minf(largura, 980.0)
		altura = minf(altura, topo.get_combined_minimum_size().y + lista.get_combined_minimum_size().y + SOBRA)
	else:
		# com poucos itens a janela é mais baixa, mas sempre cabe a maior das fichas
		altura = minf(altura, topo.get_combined_minimum_size().y + SOBRA + maxf(0.0 if sozinha else lista.get_combined_minimum_size().y, _alto_ficha))
		if sozinha:
			largura = minf(largura, 860.0)
	# por âncoras e margens: se o mínimo do conteúdo crescer por um instante (texto ainda sem largura),
	# a janela volta ao tamanho certo quando ele assentar
	var x := (tela.x - largura) / 2.0
	var y := (tela.y - altura) / 2.0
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
	dica.text = Game.com_teclas(texto + ("  ·  {rolar}: resto da ficha" if _ficha_rola and texto != "" else ""))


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
	var b: Button
	match String(opt.get("forma", "")):
		"quadro":
			b = Quadro.quadro(opt)
		"troca":
			b = Quadro.troca(opt)
		"degrau":
			b = Quadro.degrau(opt, nome_de(opt))
		"obra":
			var custo: Dictionary = opt.get("custo", {})
			b = Quadro.obra(opt, nome_de(opt), _custos(custo, false) if not custo.is_empty() else null)
		_:
			b = _resposta(opt)
	b.set_meta("opt", opt)
	b.set_meta("rotulo", String(opt["label"]))
	b.mouse_entered.connect(func():
		_olhando = opt
		_parou = 0.0)
	b.mouse_exited.connect(func():
		if _olhando == opt:
			_olhando = {}
			_mostrar_ficha(escolhida))
	b.focus_entered.connect(_escolher.bind(opt))
	b.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			# o clique do mouse só escolhe: quem faz é o botão da ficha, ou o clique duplo
			b.set_meta("so_escolhe", opt.has("forma") and not ev.double_click))
	b.button_up.connect(func(): b.set_meta("so_escolhe", false))
	b.pressed.connect(func():
		if b.get_meta("so_escolhe", false):
			Fx.play("clique", -14.0, 0.05)
		else:
			_fazer(opt))
	return b


func _escolher(opt: Dictionary) -> void:
	escolhida = opt
	_mostrar_ficha(opt)


## Faz o que a opção diz: compra, veste, troca, melhora...
func _fazer(opt: Dictionary) -> void:
	if opt.is_empty() or not bool(opt.get("enabled", true)):
		return
	# quem sobe um nível segue para o próximo; o resto volta no mesmo item
	_volta_em = [_kind, nome_de(opt), col_opcoes.scroll_vertical, Time.get_ticks_msec()] if String(opt.get("forma", "")) != "degrau" else []
	menu._on_pick(opt)


func _process(delta: float) -> void:
	if visible and _arrumar_janela:
		_arrumar_janela = false
		_posicionar()
	if visible and _arrumar_palco:
		_arrumar_palco = false
		_folgar_ficha()
	if visible and _ficha_rola:
		var rumo := Input.get_axis("ui_page_up", "ui_page_down") + Input.get_axis("mira_cima", "mira_baixo")
		_rolado += rumo * ROLA_POR_S * delta
		f_rol.scroll_vertical += int(_rolado)
		_rolado -= int(_rolado)
	# o mouse parou num quadro: a ficha mostra o item dele até o mouse sair
	if _olhando.is_empty() or _parou < 0.0 or not is_visible_in_tree():
		return
	_parou += delta
	if _parou >= PARADA:
		_parou = -1.0
		_mostrar_ficha(_olhando)


## Uma fala do jogador, ou uma opção de texto: linha inteira, faz com um clique.
func _resposta(opt: Dictionary) -> Button:
	var b := Button.new()
	b.disabled = not bool(opt.get("enabled", true))
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 54)
	b.clip_contents = false
	for estado in [["normal", "normal"], ["hover", "hover"], ["pressed", "pressionado"], ["disabled", "desativado"], ["focus", "hover"]]:
		b.add_theme_stylebox_override(estado[0], Tema.botao(estado[1], true))
	var linha := HBoxContainer.new()
	linha.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	linha.offset_left = 26  # depois do enfeite de cobre das pontas
	linha.offset_right = -26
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
		var ic := Tema.icone(k)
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
	if compacta or opt.is_empty():
		return
	var f: Dictionary = opt.get("ficha", {})
	var cor: Color = opt.get("cor", Color.WHITE)
	f_titulo.text = String(f.get("titulo", nome_de(opt)))
	f_titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA if cor == Color.WHITE else cor)
	f_tipo.text = Game.com_teclas(String(f.get("tipo", "")))
	f_tipo.visible = f_tipo.text != ""
	f_luz.modulate = Color(Quadro.cor_de_fundo(cor), 0.5)
	_esvaziar(f_niveis)
	var niv: Array = opt.get("niveis", [])
	if niv.size() == 2:
		f_niveis.add_child(Quadro.bolinhas(int(niv[0]), int(niv[1])))
	f_niveis.visible = niv.size() == 2
	_mostrar_elemento(String(f.get("elemento", "")), float(f.get("forte", Elementos.FORTE)))
	_esvaziar(f_stats)
	var com_barra := false
	for s in f.get("stats", []):
		com_barra = com_barra or s.size() > 5
	f_stats.columns = 4 if com_barra else 3
	for s in f.get("stats", []):
		_linha_stat(s, com_barra)
	f_stats.visible = f_stats.get_child_count() > 0
	f_compara.text = tr("Comparado com o que você usa: %s") % tr(String(f.get("compara", "")))
	f_compara.visible = f.has("compara")
	_esvaziar(f_recebe)
	var recebe: Dictionary = opt.get("recebe", {})
	f_recebe.visible = _mostra_recebe(opt)
	if f_recebe.visible:
		var rot := Label.new()
		rot.text = "Você recebe"
		rot.add_theme_font_size_override("font_size", 17)
		rot.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		f_recebe.add_child(rot)
		Quadro.monte(f_recebe, recebe, false)
	_esvaziar(f_custo)
	var custo: Dictionary = opt.get("custo", {})
	if not custo.is_empty():
		f_custo.add_child(_custos(custo, true))
	var pode := bool(opt.get("enabled", true))
	var aviso := String(f.get("aviso", ""))
	if aviso == "" and not custo.is_empty() and not Game.can_pay(custo) and not pode:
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
		bb += "[color=#%s][b]%s[/b][/color]  %s" % [Tema.BRASA_CLARA.to_html(false), Game.com_teclas(t[0]), Game.com_teclas(t[1])]
	if f.is_empty():
		bb = _detalhe(opt)
	f_texto.text = bb
	f_texto.visible = bb != ""
	f_nota.text = Game.com_teclas(String(f.get("nota", "")))
	f_nota.visible = f_nota.text != ""
	f_rol.scroll_vertical = 0
	f_fazer.text = String(opt.get("verbo", "Confirmar"))
	f_fazer.disabled = not pode
	f_fazer.visible = pode or not custo.is_empty()
	(f_fazer.get_parent() as Control).visible = f_fazer.visible or not custo.is_empty()
	var vis: Dictionary = f.get("visual", {})
	f_previa.visible = not vis.is_empty()
	Quadro.pintar(f_figura, String(opt.get("imagem", opt.get("icone", ""))))
	# os ícones pequenos (os pratos da fogueira) não esticam até borrar
	var alto_figura := 0.8 if f_figura.texture == null or f_figura.texture.get_height() >= 100 else 0.62
	f_figura.anchor_top = 0.5 - alto_figura / 2.0
	f_figura.anchor_bottom = 0.5 + alto_figura / 2.0
	f_figura.visible = vis.is_empty()
	if not vis.is_empty():
		if vis.has("vigia"):
			f_previa.mostrar_vigia(int(vis["vigia"]))
		elif vis.has("obras"):
			f_previa.mostrar_obras(vis["obras"])
		elif vis.has("bicho"):
			f_previa.mostrar_criatura(String(vis["bicho"]), false)
			f_previa.camera.position = Vector3(0, 1.6, 3.6)  # o palco da ficha é baixo: mais perto que no bestiário
			f_previa.camera.look_at(Vector3(0, 1.0, 0))
		else:
			f_previa.mostrar_personagem(vis)
		f_previa.giro = 0.45


## Uma lendária de texto comprido passa da ficha: o palco cede a altura que falta, para ninguém precisar rolar.
func _folgar_ficha() -> void:
	var tudo := f_palco.custom_minimum_size.y + f_rol.size.y
	var palco := clampf(tudo - f_info.get_combined_minimum_size().y, PALCO_MINIMO_ELEMENTO if f_elemento.visible else PALCO_MINIMO, PALCO_ALTO)
	if not is_equal_approx(palco, f_palco.custom_minimum_size.y):
		f_palco.custom_minimum_size.y = palco
	var rola := f_info.get_combined_minimum_size().y > tudo - palco + 1.0
	if rola != _ficha_rola:
		_ficha_rola = rola
		mostrar_rodape(menu._rodape)


static func _esvaziar(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


## Embaixo do nome, em quem a arma do elemento `el` bate mais e em quem rende menos, com os ícones de cada um.
func _mostrar_elemento(el: String, forte: float) -> void:
	_esvaziar(f_elemento)
	f_elemento.visible = el != ""
	if el == "":
		return
	for l in [["+%d%% contra" % roundi((forte - 1.0) * 100.0), Elementos.DADOS[el]["forte"], VERDE],
			["−%d%% contra" % roundi((1.0 - Elementos.FRACO) * 100.0), Elementos.resistem_a(el), VERMELHO]]:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 4)
		var t := Label.new()
		t.text = l[0]
		t.custom_minimum_size.x = 98
		t.add_theme_font_size_override("font_size", 16)
		t.add_theme_color_override("font_color", l[2])
		linha.add_child(t)
		for e in l[1]:
			var fig := Quadro.figura(Tema.icone(Elementos.icone(e)), 26)
			fig.tooltip_text = Elementos.nome(e)
			fig.mouse_filter = Control.MOUSE_FILTER_PASS
			linha.add_child(fig)
		f_elemento.add_child(linha)


## [rótulo, novo, atual (null = sem comparação), menor_é_melhor, sufixo, máximo da barra]
func _linha_stat(s: Array, com_barra: bool) -> void:
	var rot := Label.new()
	rot.text = String(s[0])
	rot.add_theme_font_size_override("font_size", 17)
	rot.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	f_stats.add_child(rot)
	var sufixo := String(s[4]) if s.size() > 4 else ""
	if com_barra:
		var topo := float(s[5]) if s.size() > 5 else 0.0
		if topo > 0.0:
			f_stats.add_child(Quadro.Barra.new(float(s[1]) / topo, float(s[2]) / topo if s[2] != null else -1.0))
		else:
			f_stats.add_child(Control.new())
	var val := Label.new()
	val.text = _num(float(s[1])) + sufixo if typeof(s[1]) != TYPE_STRING else String(s[1])
	val.add_theme_font_size_override("font_size", 18)
	val.add_theme_color_override("font_color", Tema.TEXTO)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	f_stats.add_child(val)
	var dif := Label.new()
	dif.add_theme_font_size_override("font_size", 16)
	dif.custom_minimum_size.x = 62
	if s[2] != null and typeof(s[1]) != TYPE_STRING:
		var d := float(s[1]) - float(s[2])
		var melhor := d < 0.0 if bool(s[3]) else d > 0.0
		if absf(d) < 0.001:
			dif.text = "igual"
			dif.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
		else:
			dif.text = "%s%s%s" % ["+" if d > 0.0 else "−", _num(absf(d)), sufixo if not sufixo.begins_with(" /") else ""]
			dif.add_theme_color_override("font_color", VERDE if melhor else VERMELHO)
	f_stats.add_child(dif)
