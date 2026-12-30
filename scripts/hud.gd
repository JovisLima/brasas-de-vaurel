## Interface durante o jogo, arrumada por cantos (leitura rápida, arte de Vaurel: pedra escura e cobre):
## - em cima, à esquerda: minimapa redondo com o lugar e o estoque da vila ao lado; embaixo dele,
##   o objetivo da vez e etiquetas pequenas do que está acontecendo agora (evento, Fenda, banquete...);
## - em cima, no meio: o colosso (retrato, fase, nome, vida e onde está), só quando há um;
## - em cima, à direita: dia da temporada, tempo, o Sino-Brasa (vida, nível, fragmentos) e o
##   mostrador do ciclo dia/noite;
## - embaixo, no meio: você (retrato do ofício, nome, nível, XP e vida); à esquerda, a arma e as
##   habilidades (E, R e o Frasco); à direita, o que está vestindo/comendo e a árvore (K);
## - logo acima do cartão: os ícones do que ajuda ou atrapalha o personagem (scripts/faixa_efeitos.gd);
## - acima deles: o que o E faz aqui e os avisos curtos. A lista de controles fica escondida (H).
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Ganhos = preload("res://scripts/ganhos.gd")
const FaixaEfeitos = preload("res://scripts/faixa_efeitos.gd")
const JanelaIcones = preload("res://scripts/janela_icones.gd")
const Detalhe = preload("res://scripts/detalhe_hud.gd")
const Elementos = preload("res://scripts/elementos.gd")
const ArvoreTela = preload("res://scripts/arvore_tela.gd")
const Bardo = preload("res://scripts/bardo.gd")
const Encaixe = preload("res://scripts/encaixe.gd")
const Perigo = preload("res://scripts/perigo.gd")
const TelaLimpa = preload("res://scripts/tela_limpa.gd")

## [id, nome, cor]. O ícone de cada um é assets/interface/icones/<id>.png.
const RECURSOS := [
	["madeira", "Madeira", Color(0.72, 0.5, 0.3)],
	["pedra", "Pedra", Color(0.65, 0.67, 0.72)],
	["sal", "Sal", Color(0.95, 0.85, 0.92)],
	["brasa", "Brasa", Color(1.0, 0.55, 0.2)],
	["peixe", "Peixe", Color(0.55, 0.8, 0.95)],
	["enguia", "Enguia", Color(0.5, 0.95, 0.75)],
	["escama", "Escama", Color(0.6, 0.85, 1.0)],
	["fio", "Fio de brasa", Color(1.0, 0.45, 0.2)],
	["cinza", "Cinza-viva", Color(0.75, 0.6, 0.95)],
	["gelo", "Gelo", Color(0.7, 0.9, 1.0)],
	["carne", "Carne", Color(0.85, 0.4, 0.35)],
	["la", "Lã", Color(0.95, 0.93, 0.85)],
	["ambar", "Âmbar", Color(1.0, 0.7, 0.2)],
	["couro", "Couro", Color(0.6, 0.4, 0.25)],
	["cristal_eco", "Cristal de eco", Color(0.8, 0.6, 1.0)],
	["ferro", "Ferro", Color(0.55, 0.5, 0.5)],
	["obsidiana", "Obsidiana", Color(0.3, 0.25, 0.35)],
	["enxofre", "Enxofre", Color(0.95, 0.9, 0.3)],
	["cristal_sal", "Cristal de sal", Color(0.85, 0.95, 1.0)],
	["pele_neve", "Pele da neve", Color(0.9, 0.95, 1.0)],
	["junco", "Junco", Color(0.55, 0.65, 0.35)],
	["seiva_lodo", "Seiva de lodo", Color(0.45, 0.4, 0.2)],
	["mun_fogo", "Munição de fogo", Color(1.0, 0.45, 0.15)],
	["mun_gelo", "Munição de gelo", Color(0.6, 0.85, 1.0)],
	["mun_agua", "Munição de água", Color(0.25, 0.6, 0.9)],
	["mun_raio", "Munição de raio", Color(0.75, 0.7, 1.0)],
	["mun_terra", "Munição de terra", Color(0.75, 0.55, 0.3)],
	["mun_sombra", "Munição de sombra", Color(0.6, 0.35, 0.85)],
]

## Cor de cada colosso no retrato do topo.
const COR_COLOSSO := {
	"carapacu": Color(0.35, 0.7, 0.78), "mae_lodo": Color(0.5, 0.55, 0.3), "tecelao": Color(0.95, 0.4, 0.22),
	"arauto": Color(0.72, 0.42, 0.25), "silencio": Color(0.7, 0.66, 0.9), "eco": Color(0.6, 0.6, 0.58),
}

const COBRE := Color(0.78, 0.45, 0.22)
const COBRE_ESCURO := Color(0.36, 0.19, 0.1)
const PEDRA := Color(0.1, 0.09, 0.1, 0.86)
## Largura da barra de vida do colosso; o texto embaixo dela quebra de linha aí.
const LARGURA_COLOSSO := 370.0
## Largura com que os blocos do alto (mapa e estoque, colosso, dia) e os de baixo (espaços e cartão) cabem lado a lado.
## Numa tela mais estreita (texto maior nas Opções) cada parte encolhe só o que falta.
const LARGURA_CIMA := 1430.0
const LARGURA_BAIXO := 1120.0
## Lado de cada espaço embaixo, e onde acabam os da arma e das habilidades (encostados no cartão do jogador).
const LADO_ESPACO := 64.0
const FIM_ESPACOS := 388.0
## Onde acabam o minimapa e o bloco do dia, de cima para baixo, e quanto este ocupa na largura.
const FIM_DO_MAPA := 196.0
const FIM_DO_DIA := 150.0
const LARGURA_DIA := 440.0
## Lugar, no cartão do dia, para "Noite 34  ·  Sem Fim" e o tempo que falta.
const LARGURA_FASE := 218.0
## Altura, a partir do pé da tela, em que acabam os espaços e, acima deles, os avisos (de ação e curto).
const ALTO_ESPACOS := 94.0
const ALTO_AVISOS := 276.0
## A mensagem do alto quebra de linha aqui.
const LARGURA_MENSAGEM := 520.0

var raiz: Control
## As duas partes da tela, cada uma na sua escala (_caber).
var cima: Control
var baixo: Control
var fase_label: Label
var emblema: TextureRect
var tempo_label: Label
var vida_barra: ProgressBar
## Estamina (correr e escalar): fininha embaixo da vida, some quando está cheia.
var estamina_barra: ProgressBar
var sino_barra: ProgressBar
var frag_box: HBoxContainer
var mostrador: Mostrador
var stock_box: GridContainer
var stock_itens := {}
var area_label: Label
## O perigo do lugar, ao lado do nome (perigo.gd).
var _caveiras: HBoxContainer
var mochila_label: Label
## Aro do minimapa: a seta na borda aponta de que lado vem o colosso (sem posição exata).
var aro_mapa: Anel
var minimapa: Control
## Lado do minimapa e quanto ele cresce, no máximo, ao mostrar o mundo inteiro (tecla M).
const MAPA_LADO := 184.0
const MAPA_AMPLIADO := 3.0
## Mensagens grandes guardadas à espera da vez; passando disso, as mais velhas saem.
const FILA_MAX := 4
var _mapa_aro: Anel
## Estoque e objetivo, que dão lugar ao mapa ampliado.
var _estoque: PanelContainer
var _coluna: VBoxContainer
var _legenda_box: PanelContainer
var _legenda: GridContainer
var _legenda_de := ""
## Com o mapa aberto, de onde até onde os avisos podem ir para não cair em cima da legenda (x e y = esquerda e direita).
var _vao_avisos := Vector2.ZERO
## Objetivo: `objetivo` é o texto pedido (tutorial e afins); sem ele, vale o objetivo da vez.
var objetivo_box: PanelContainer
var objetivo_titulo: Label
var objetivo: Label
var objetivo_padrao: Label
var _objetivo_titulo_pedido := ""
## O texto pedido como veio, com as marcas de tecla.
var _objetivo_pedido := ""
# colosso
var boss_box: Control
var boss_card: PanelContainer
var boss_retrato: Anel
var boss_nome: Label
var boss_fase: Label
var boss_barra: ProgressBar
var boss_extra: Label
var boss_fraco: HBoxContainer
## Texto antigo do colosso (ainda usado como reserva e pelos testes).
var boss_label: Label
# você
var retrato: Anel
var nome_label: Label
var nivel_label: Label
var xp_barra: ProgressBar
var espacos: HBoxContainer
var slot_pesado: Slot
var slot_arma: Slot
var slot_suprema: Slot
var slot_q: Slot
var slot_r: Slot
var slot_frasco: Slot
## Bardo: o espaço do botão do meio e as três Harmonias em cima dos espaços (escondidos nas outras classes).
var slot_acorde: Slot
var harmonias: Harmonias
var slot_armadura: Slot
var slot_traje: Slot
var slot_comida: Slot
var slot_arvore: Slot
## Ícones de buffs e debuffs.
var faixa_efeitos: FaixaEfeitos
## O que já dá para melhorar ou habilitar (embaixo do objetivo) e o que está acontecendo (embaixo do relógio).
var janela_melhorias: JanelaIcones
var janela_eventos: JanelaIcones
## Ofício e arma em texto (dica ao passar o mouse e testes).
var oficio_label: Label
var skill_label: Label
var help: Ajuda
var help_dica: Label
## `message` guarda o texto inteiro, como veio; na tela vão a primeira linha (título) e o resto, cada um no seu tamanho.
var message: Label
var message_titulo: Label
var message_corpo: Label
var message_box: PanelContainer
## Decide o que aparece a cada momento (tela_limpa.gd).
var limpa: TelaLimpa
var toast_label: Label
var toast_box: PanelContainer
var prompt_label: Label
var prompt_box: PanelContainer
## Quadro da doma, quando há (doma.gd).
var doma_box: PanelContainer
## Coop: avisos de uma ação de convidado vão para a tela dele (ver main.acao_remota).
var desvio: Callable
var message_left := 0.0
var toast_left := 0.0
## Mensagens grandes esperando a vez ([texto, duração]) e há quanto tempo a de agora está na tela.
var _fila: Array = []
var _message_ha := 0.0
var _mensagem_espera := false
## Primeira temporada: espaços que ainda não servem para nada ficam escondidos (mostrar_aos_poucos).
var aos_poucos := false
var _ja_vistos := {}
## Cartões de item ganho (scripts/ganhos.gd).
var ganhos


func _ready() -> void:
	limpa = TelaLimpa.new(self)
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.theme = Tema.criar()
	add_child(raiz)
	cima = _parte()
	baixo = _parte()
	_montar_mapa()
	_montar_dia()
	_montar_colosso()
	_montar_voce()

	# mensagem grande: numa faixa escura no alto do centro, só quando há texto
	message_box = PanelContainer.new()
	message_box.add_theme_stylebox_override("panel", Tema.caixa(Color(0.05, 0.04, 0.06, 0.55), Color(Tema.BORDA, 0.4), 1, 12, Vector2(20, 7)))
	message_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	message_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	# no alto, entre o cartão do minimapa e o do dia: não cobre o objetivo nem o meio da tela
	message_box.offset_top = 22.0
	message_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cima.add_child(message_box)
	var linhas := VBoxContainer.new()
	linhas.add_theme_constant_override("separation", 0)
	linhas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_box.add_child(linhas)
	message = _label(16, linhas)
	message.visible = false
	message_titulo = _label(20, linhas, 5)
	message_titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	message_corpo = _label(16, linhas, 4)
	for l in [message_titulo, message_corpo]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # a frase inteira já foi traduzida (_por_a_mensagem)
	message_box.visible = false

	toast_box = _pilula(Color(0.1, 0.08, 0.06, 0.78), Tema.BRASA)
	toast_label = _label(18, toast_box)
	toast_label.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	toast_box.visible = false

	prompt_box = _pilula(Color(0.05, 0.08, 0.1, 0.8), Tema.NEVOA)
	prompt_label = _label(19, prompt_box)
	prompt_label.add_theme_color_override("font_color", Color(0.82, 0.95, 1.0))
	prompt_box.visible = false

	help = Ajuda.new()
	help.add_theme_stylebox_override("panel", faixa(Vector2(18, 12)))
	help.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	help.grow_vertical = Control.GROW_DIRECTION_BEGIN
	help.grow_horizontal = Control.GROW_DIRECTION_BOTH
	help.visible = false
	baixo.add_child(help)

	ganhos = Ganhos.new()
	add_child(ganhos)
	Game.stock_changed.connect(_refresh_stock)
	Game.teclas_mudaram.connect(_teclas_novas)
	_teclas_novas()
	get_viewport().size_changed.connect(_caber)
	_caber()


# ---------------------------------------------------------------- montagem

func _parte() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(c)
	return c


## A tela mudou de tamanho (janela, ou "Tamanho do texto e da interface" nas Opções): refaz as escalas e o que depende delas.
func _caber() -> void:
	var tela := raiz.get_viewport_rect().size
	for par in [[cima, LARGURA_CIMA], [baixo, LARGURA_BAIXO]]:
		var f := Encaixe.quanto(Vector2(par[1], 1.0), tela)
		par[0].scale = Vector2(f, f)
		par[0].size = tela / f
	_por_espacos()
	_legenda_de = ""
	_por_mapa()
	_por_ganhos()


## Os espaços da arma e das habilidades crescem para a esquerda, a partir do cartão (o Bardo com uma lendária na mão tem
## sete). Numa tela estreita eles diminuem para caber, e a dica dos controles, sem lugar ao lado deles, sobe.
func _por_espacos() -> void:
	var n := 0
	for s in espacos.get_children():
		n += int(s.visible)
	var largo := n * (LADO_ESPACO + 8.0) - 8.0
	var cabe := (baixo.size.x - LARGURA_BAIXO) / 2.0 + FIM_ESPACOS - 12.0
	var f := minf(1.0, cabe / maxf(largo, 1.0))
	espacos.scale = Vector2(f, f)
	var embaixo := -12.0 if cabe - largo * f > help_dica.get_combined_minimum_size().x + 12.0 else -134.0
	if not is_equal_approx(help_dica.offset_bottom, embaixo):
		help_dica.offset_bottom = embaixo


## Os cartões de item ganho ficam entre o canto da direita (dia e eventos) e a linha dos avisos.
func _por_ganhos() -> void:
	var tela := raiz.get_viewport_rect().size
	var alto := maxf((_fim_da_direita() + 8.0) * cima.scale.y, tela.y / 2.0 - 190.0)
	ganhos.coluna.offset_top = alto - tela.y / 2.0
	ganhos.coluna.pivot_offset.x = ganhos.LARGURA
	ganhos.coluna.scale = Vector2.ONE * minf(1.0, (tela.y - ALTO_AVISOS * baixo.scale.y - alto) / ganhos.ALTURA)


## Faixa escura de pedra com fio de cobre em cima e embaixo (fundo dos blocos do HUD).
static func faixa(margem: Vector2 = Vector2(14, 8)) -> StyleBoxFlat:
	var s := Tema.caixa(PEDRA, Color(COBRE, 0.85), 0, 6, margem)
	s.border_width_top = 2
	s.border_width_bottom = 2
	s.border_width_left = 1
	s.border_width_right = 1
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 5
	return s


## Canto de cima, à esquerda: minimapa redondo, lugar e estoque, e o objetivo logo abaixo.
func _montar_mapa() -> void:
	var bloco := Control.new()
	bloco.position = Vector2(14, 12)
	bloco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cima.add_child(bloco)
	# painel do estoque, atrás do mapa
	var est := PanelContainer.new()
	_estoque = est
	est.add_theme_stylebox_override("panel", faixa(Vector2(14, 8)))
	est.position = Vector2(150, 20)
	est.custom_minimum_size = Vector2(250, 0)
	est.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloco.add_child(est)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 4)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 46)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margem.add_child(ev)
	est.add_child(margem)
	var lugar := HBoxContainer.new()
	lugar.add_theme_constant_override("separation", 8)
	lugar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ev.add_child(lugar)
	area_label = _label(17, lugar, 4)
	area_label.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	_caveiras = HBoxContainer.new()
	_caveiras.add_theme_constant_override("separation", 0)
	_caveiras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lugar.add_child(_caveiras)
	for i in Perigo.CAVEIRAS_MAX:
		var cv := TextureRect.new()
		cv.texture = Tema.tex("mapa/caveira")
		cv.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		cv.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cv.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cv.custom_minimum_size = Vector2(20, 20)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.visible = false
		_caveiras.add_child(cv)
	stock_box = GridContainer.new()
	stock_box.columns = 3
	stock_box.add_theme_constant_override("h_separation", 14)
	stock_box.add_theme_constant_override("v_separation", 2)
	ev.add_child(stock_box)
	for r in RECURSOS:
		var item := HBoxContainer.new()
		item.add_theme_constant_override("separation", 4)
		item.tooltip_text = r[1]
		item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# sem ícone fica a cor do material: o desenho de outro faria dois materiais parecerem o mesmo
		var ic := Tema.icone(r[0])
		if ic != null:
			var tr := TextureRect.new()
			tr.texture = ic
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.custom_minimum_size = Vector2(26, 26)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			item.add_child(tr)
		else:
			var cor := ColorRect.new()
			cor.color = r[2]
			cor.custom_minimum_size = Vector2(10, 10)
			cor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			item.add_child(cor)
		var n := _label(17, item, 4)
		n.custom_minimum_size = Vector2(34, 0)
		stock_box.add_child(item)
		stock_itens[r[0]] = [item, n]
	mochila_label = _label(15, ev, 2)
	mochila_label.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	# minimapa redondo com aro de cobre, por cima do painel
	var aro := Anel.new()
	aro.raio = 92.0
	aro.position = Vector2(0, 0)
	aro.size = Vector2(MAPA_LADO, MAPA_LADO)
	bloco.add_child(aro)
	var recorte := Recorte.new()
	recorte.raio = 86.0
	recorte.position = Vector2(6, 6)
	recorte.size = Vector2(172, 172)
	recorte.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	recorte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aro.add_child(recorte)
	minimapa = preload("res://scripts/minimapa.gd").new()
	minimapa.scale = Vector2.ONE * (172.0 / minimapa.TAMANHO)
	recorte.add_child(minimapa)
	aro_mapa = Anel.new()
	aro_mapa.raio = 92.0
	aro_mapa.so_aro = true
	aro_mapa.size = aro.size
	aro.add_child(aro_mapa)
	_mapa_aro = aro
	minimapa.ampliou.connect(_ampliar_mapa)
	_legenda_box = PanelContainer.new()
	_legenda_box.add_theme_stylebox_override("panel", faixa(Vector2(12, 8)))
	_legenda_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda_box.visible = false
	cima.add_child(_legenda_box)
	_legenda = GridContainer.new()
	_legenda.add_theme_constant_override("h_separation", 16)
	_legenda.add_theme_constant_override("v_separation", 2)
	_legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_legenda_box.add_child(_legenda)
	# objetivo da vez e, embaixo dele, as melhorias
	var coluna := VBoxContainer.new()
	coluna.position = Vector2(0, 196)
	coluna.add_theme_constant_override("separation", 6)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloco.add_child(coluna)
	_coluna = coluna
	# com muitos materiais o estoque passa da altura do mapa: o objetivo desce junto, em vez de ficar por baixo dele
	est.resized.connect(func() -> void: coluna.position.y = maxf(196.0, est.position.y + est.size.y + 8.0))
	objetivo_box = PanelContainer.new()
	objetivo_box.add_theme_stylebox_override("panel", faixa(Vector2(12, 8)))
	objetivo_box.custom_minimum_size = Vector2(400, 0)
	objetivo_box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	objetivo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(objetivo_box)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 10)
	objetivo_box.add_child(oh)
	var marca := Losango.new()
	marca.custom_minimum_size = Vector2(34, 34)
	marca.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oh.add_child(marca)
	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 0)
	ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oh.add_child(ov)
	objetivo_titulo = _label(19, ov, 4)
	objetivo_titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	objetivo = _label(15, ov, 3)
	objetivo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objetivo.custom_minimum_size = Vector2(330, 0)
	objetivo.visible = false
	objetivo_padrao = _label(15, ov, 3)
	objetivo_padrao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objetivo_padrao.custom_minimum_size = Vector2(330, 0)
	objetivo_box.visible = false
	janela_melhorias = _janela(coluna, "Melhorias", "ver_melhorias", false)
	janela_melhorias.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## Janelinha de ícones. O quadro dos detalhes fica solto na tela, por cima do resto.
func _janela(pai: Control, nome: String, acao: String, na_direita: bool) -> JanelaIcones:
	var j := JanelaIcones.new()
	j.nome = nome
	j.acao = acao
	j.na_direita = na_direita
	j.add_theme_stylebox_override("panel", faixa(Vector2(10, 6)))
	j.caixa = Detalhe.new()
	cima.add_child(j.caixa)
	pai.add_child(j)
	return j


## M: o mapa do mundo inteiro cresce por cima do estoque e do objetivo, com a legenda dos ícones embaixo.
func _ampliar_mapa(sim: bool) -> void:
	_estoque.visible = not sim
	_legenda_box.visible = false
	_legenda_de = ""
	_por_mapa()


## Tamanho do mapa e lugar da legenda. Ela fica embaixo dele, ao lado da faixa de efeitos e acima dos espaços; se para isso
## o mapa tivesse de ficar com menos da metade da altura da tela, vai para baixo do dia, do outro lado.
func _por_mapa() -> void:
	var vezes := 1.0
	_vao_avisos = Vector2(0.0, baixo.size.x)
	if minimapa.inteiro():
		var canto: Vector2 = _mapa_aro.get_parent().position
		var escala := baixo.scale.y / cima.scale.y
		var linha_avisos := (baixo.size.y - ALTO_AVISOS) * escala
		var leg := Vector2.ZERO
		var embaixo := false
		for colunas in [3, 2] if _legenda_box.visible else []:
			_legenda.columns = colunas
			leg = _legenda_box.get_combined_minimum_size()
			vezes = minf(MAPA_AMPLIADO, ((baixo.size.y - ALTO_ESPACOS) * escala - canto.y - leg.y - 16.0) / MAPA_LADO)
			var efeitos_x := (baixo.size.x - LARGURA_BAIXO) / 2.0 + faixa_efeitos.position.x
			embaixo = canto.x + leg.x + 8.0 <= efeitos_x * escala and vezes * MAPA_LADO >= cima.size.y * 0.5
			if embaixo:
				_legenda_box.position = canto + Vector2(0, MAPA_LADO * vezes + 8.0)
				_vao_avisos.x = (canto.x + maxf(leg.x, MAPA_LADO * vezes)) / escala + 12.0
				break
		if not embaixo:
			vezes = minf(MAPA_AMPLIADO, (linha_avisos - canto.y) / MAPA_LADO)
			_legenda_box.position = Vector2(cima.size.x - 14.0 - leg.x, _fim_da_direita() + 8.0)
			if _legenda_box.position.y + leg.y > linha_avisos:
				_vao_avisos.y = _legenda_box.position.x / escala - 12.0
		_legenda_box.reset_size()
	_mapa_aro.scale = Vector2.ONE * vezes
	# ampliado, o aro engrossaria junto
	aro_mapa.fino = lerpf(1.0, 1.0 / vezes, 0.6)
	aro_mapa.queue_redraw()
	# em cima dos espaços (tela estreita), a dica dos controles também dá lugar ao mapa
	ver_dica()


func ver_dica() -> void:
	help_dica.visible = limpa.dica and (not minimapa.inteiro() or help_dica.offset_bottom > -ALTO_ESPACOS)


## Só os ícones que estão no mapa agora.
func _atualizar_legenda() -> void:
	if not minimapa.inteiro():
		return
	var nomes: Array = minimapa.na_legenda()
	var chave := ",".join(nomes)
	if chave == _legenda_de:
		return
	_legenda_de = chave
	for c in _legenda.get_children():
		_legenda.remove_child(c)
		c.queue_free()
	for n in nomes:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 6)
		linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
		linha.add_child(minimapa.medalha(n, 27.0))
		var l := _label(15, linha, 3)
		l.text = minimapa.ICONES[n]
		_legenda.add_child(linha)
	_legenda_box.visible = not nomes.is_empty()
	_por_mapa()


## Canto de cima, à direita: dia, tempo, Sino-Brasa e o mostrador do ciclo.
func _montar_dia() -> void:
	var bloco := Control.new()
	bloco.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bloco.offset_left = -LARGURA_DIA
	bloco.offset_right = -14.0
	bloco.offset_top = 12.0
	bloco.offset_bottom = FIM_DO_DIA
	bloco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cima.add_child(bloco)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", faixa(Vector2(14, 8)))
	card.position = Vector2(0, 16)
	card.size = Vector2(340, 0)
	card.custom_minimum_size = Vector2(340, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloco.add_child(card)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_right", 50)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margem)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margem.add_child(vb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	vb.add_child(linha)
	emblema = TextureRect.new()
	emblema.texture = Tema.tex("emblema_dia")
	emblema.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblema.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblema.custom_minimum_size = Vector2(28, 28)
	emblema.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emblema.visible = emblema.texture != null
	linha.add_child(emblema)
	fase_label = _label(22, linha, 4)
	fase_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tempo_label = _label(15, linha, 3)
	tempo_label.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	tempo_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tempo_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tempo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# Sino: ícone, barra e fragmentos
	var sl := HBoxContainer.new()
	sl.add_theme_constant_override("separation", 8)
	vb.add_child(sl)
	var sic := TextureRect.new()
	sic.texture = Tema.icone("sino")
	sic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sic.custom_minimum_size = Vector2(26, 26)
	sic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sl.add_child(sic)
	sino_barra = Tema.barra(Tema.SINO, 18.0)
	sino_barra.custom_minimum_size = Vector2(150, 18)
	sino_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sino_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.add_child(sino_barra)
	frag_box = HBoxContainer.new()
	frag_box.add_theme_constant_override("separation", 3)
	frag_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frag_box.tooltip_text = "Fragmentos do Sino"
	sl.add_child(frag_box)
	for i in 4:
		var f := Panel.new()
		f.custom_minimum_size = Vector2(9, 12)
		frag_box.add_child(f)
	mostrador = Mostrador.new()
	mostrador.position = Vector2(300, 0)
	mostrador.size = Vector2(124, 124)
	bloco.add_child(mostrador)
	janela_eventos = _janela(cima, "Eventos", "ver_eventos", true)
	janela_eventos.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	janela_eventos.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	janela_eventos.offset_right = -14.0
	janela_eventos.offset_top = FIM_DO_DIA
	janela_eventos.resized.connect(_por_a_direita)
	janela_eventos.visibility_changed.connect(_por_a_direita)


## Onde acaba o que há no canto da direita: o dia e, se houver, a janela de eventos.
func _fim_da_direita() -> float:
	return FIM_DO_DIA + (janela_eventos.size.y if janela_eventos.visible else 0.0)


## A janela de eventos cresceu, encolheu ou sumiu: o que fica embaixo dela acompanha.
func _por_a_direita() -> void:
	if ganhos == null or not is_inside_tree():
		return
	_por_ganhos()
	if minimapa.inteiro():
		_por_mapa()


## Topo, no meio: retrato, fase, nome e vida do colosso (só aparece quando há um).
func _montar_colosso() -> void:
	boss_box = Control.new()
	boss_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_box.offset_left = -250.0
	boss_box.offset_right = 250.0
	boss_box.offset_top = 12.0
	boss_box.offset_bottom = 110.0
	boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cima.add_child(boss_box)
	boss_card = PanelContainer.new()
	boss_card.add_theme_stylebox_override("panel", faixa(Vector2(12, 6)))
	boss_card.position = Vector2(48, 12)
	boss_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_box.add_child(boss_card)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 46)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_card.add_child(margem)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	margem.add_child(vb)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	vb.add_child(linha)
	boss_fase = _label(15, linha, 3)
	boss_fase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_fase.add_theme_color_override("font_color", Color(0.12, 0.08, 0.05))
	boss_fase.add_theme_constant_override("outline_size", 0)
	var fundo_fase := Tema.caixa(Tema.BRASA, Color.TRANSPARENT, 0, 3, Vector2(6, 0))
	boss_fase.add_theme_stylebox_override("normal", fundo_fase)
	boss_nome = _label(21, linha, 4)
	boss_nome.add_theme_color_override("font_color", Color(1.0, 0.86, 0.7))
	boss_barra = Tema.barra(Tema.VIDA, 22.0)
	boss_barra.custom_minimum_size = Vector2(LARGURA_COLOSSO, 22)
	(boss_barra.get_node("Texto") as Label).add_theme_font_size_override("font_size", 15)
	vb.add_child(boss_barra)
	# o estado dele e, ao lado, o que o machuca mais; sem lugar para os dois, a fraqueza desce para a linha de baixo
	var pe := HFlowContainer.new()
	pe.add_theme_constant_override("h_separation", 12)
	pe.add_theme_constant_override("v_separation", 0)
	pe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pe)
	boss_extra = _label(15, pe, 3)
	boss_extra.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	boss_extra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# o que funciona contra ele: os dois elementos que batem mais forte
	boss_fraco = HBoxContainer.new()
	boss_fraco.add_theme_constant_override("separation", 3)
	boss_fraco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pe.add_child(boss_fraco)
	_label(15, boss_fraco, 3).text = "Fraco contra"
	boss_retrato = Anel.new()
	boss_retrato.raio = 44.0
	boss_retrato.size = Vector2(88, 88)
	boss_retrato.position = Vector2(4, 0)
	boss_retrato.lado = 70.0
	boss_box.add_child(boss_retrato)
	boss_label = Label.new()
	boss_label.visible = false
	boss_box.add_child(boss_label)
	boss_box.visible = false


## Embaixo, no meio: arma e habilidades | você | o que veste e come.
func _montar_voce() -> void:
	var bloco := Control.new()
	bloco.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bloco.offset_left = -LARGURA_BAIXO / 2.0
	bloco.offset_right = LARGURA_BAIXO / 2.0
	bloco.offset_top = -118.0
	bloco.offset_bottom = -10.0
	bloco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_child(bloco)
	# cartão do jogador
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", faixa(Vector2(12, 8)))
	card.position = Vector2(440, 4)
	card.custom_minimum_size = Vector2(330, 0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloco.add_child(card)
	var margem := MarginContainer.new()
	margem.add_theme_constant_override("margin_left", 54)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margem)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	margem.add_child(vb)
	var l1 := HBoxContainer.new()
	l1.add_theme_constant_override("separation", 8)
	vb.add_child(l1)
	nome_label = _label(18, l1, 4)
	oficio_label = _label(15, l1, 3)
	oficio_label.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	oficio_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oficio_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var l2 := HBoxContainer.new()
	l2.add_theme_constant_override("separation", 8)
	vb.add_child(l2)
	nivel_label = _label(15, l2, 3)
	nivel_label.add_theme_color_override("font_color", Tema.DIA)
	nivel_label.custom_minimum_size = Vector2(44, 0)
	xp_barra = Tema.barra(Tema.DIA, 9.0)
	xp_barra.custom_minimum_size = Vector2(160, 9)
	xp_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	xp_barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(xp_barra.get_node("Texto") as Label).visible = false
	l2.add_child(xp_barra)
	vida_barra = Tema.barra(Tema.VIDA, 24.0)
	vida_barra.custom_minimum_size = Vector2(250, 24)
	(vida_barra.get_node("Texto") as Label).add_theme_font_size_override("font_size", 15)
	vb.add_child(vida_barra)
	estamina_barra = Tema.barra(Color(0.95, 0.82, 0.35), 8.0)
	estamina_barra.custom_minimum_size = Vector2(250, 8)
	(estamina_barra.get_node("Texto") as Label).visible = false
	estamina_barra.max_value = 100.0
	estamina_barra.value = 100.0
	estamina_barra.modulate.a = 0.0
	vb.add_child(estamina_barra)
	retrato = Anel.new()
	retrato.raio = 48.0
	retrato.lado = 78.0  # o emblema da classe já é redondo: enche o miolo
	retrato.size = Vector2(96, 96)
	retrato.position = Vector2(396, 6)
	bloco.add_child(retrato)
	# arma e habilidades, à esquerda
	var esq := HBoxContainer.new()
	esq.add_theme_constant_override("separation", 8)
	esq.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# largura dos 7 espaços, encostados no cartão: com um escondido não fica buraco
	esq.size = Vector2(7 * LADO_ESPACO + 6 * 8, LADO_ESPACO)
	esq.position = Vector2(FIM_ESPACOS - esq.size.x, 34)
	esq.pivot_offset = esq.size
	esq.alignment = BoxContainer.ALIGNMENT_END
	bloco.add_child(esq)
	espacos = esq
	slot_pesado = _slot(esq, "espada", "ataque_pesado")
	_habilidade(slot_pesado, ArvoreTela.icone("combate_c4"))
	slot_pesado.dica = "Ataque pesado"
	slot_arma = _slot(esq, "machado", "arma_especial")
	# só com uma lendária na mão
	slot_suprema = _slot(esq, "brasa", "arma_suprema")
	_habilidade(slot_suprema, ArvoreTela.icone("combate_c10"))
	slot_suprema.visible = false
	# só o Bardo: o acorde do botão do meio e, em cima dos espaços, as Harmonias que os acordes fecham
	slot_acorde = _slot(esq, "sino", "acorde")
	_habilidade(slot_acorde, ArvoreTela.icone("bardo_o10"))
	slot_acorde.visible = false
	harmonias = Harmonias.new()
	harmonias.position = Vector2(36, -12)
	harmonias.size = Vector2(5 * 64 + 4 * 8, 30)
	harmonias.visible = false
	bloco.add_child(harmonias)
	slot_q = _slot(esq, "brasa", "skill")
	slot_r = _slot(esq, "fio", "skill2")
	slot_frasco = _slot(esq, "pocao", "frasco")
	skill_label = Label.new()
	skill_label.visible = false
	bloco.add_child(skill_label)
	# o que veste e come, à direita
	var dir := HBoxContainer.new()
	dir.add_theme_constant_override("separation", 8)
	dir.position = Vector2(786, 34)
	dir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bloco.add_child(dir)
	slot_armadura = _slot(dir, "armadura", "")
	slot_traje = _slot(dir, "escama", "")
	slot_comida = _slot(dir, "peixe", "")
	slot_arvore = _slot(dir, "sino", "arvore")
	faixa_efeitos = FaixaEfeitos.new()
	faixa_efeitos.position = Vector2(396, -56)
	faixa_efeitos.size = Vector2(FaixaEfeitos.POR_LINHA * (FaixaEfeitos.LADO + FaixaEfeitos.VAO), FaixaEfeitos.LADO)
	bloco.add_child(faixa_efeitos)
	# dica dos controles, no canto, com um fundo leve: em cima da grama e da neve o texto sozinho sumia
	help_dica = _label(16, baixo, 4)
	help_dica.add_theme_color_override("font_color", Tema.TEXTO.lerp(Tema.TEXTO_APAGADO, 0.25))
	help_dica.add_theme_stylebox_override("normal", Tema.caixa(Color(PEDRA, 0.6), Color.TRANSPARENT, 0, 6, Vector2(8, 2)))
	help_dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
	help_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _slot(pai: Node, icone: String, acao: String) -> Slot:
	var s := Slot.new()
	s.custom_minimum_size = Vector2(64, 64)
	s.icone = Tema.icone(icone)
	s.acao = acao
	pai.add_child(s)
	return s


## Põe no espaço o desenho da habilidade da classe. Ele não tem aro, então ocupa o espaço quase todo.
func _habilidade(s: Slot, ic: Texture2D) -> void:
	if ic != null:
		s.icone = ic
		s.margem = 4.0


func _pilula(fundo: Color, borda: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(fundo, Color(borda, 0.55), 1, 16, Vector2(18, 6)))
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	baixo.add_child(p)
	return p


func _label(size: int, pai: Node, contorno: int = 6) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


## Põe o texto no rótulo, em quantas linhas precisar para não passar de `largura` (até lá, ele fica do tamanho do texto).
func _escrever(l: Label, texto: String, largura: float, por_igual := false) -> void:
	if l.text == texto and float(l.get_meta("largura", 0.0)) == largura:
		return
	l.set_meta("largura", largura)
	l.text = texto
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = 0.0
	if l.get_minimum_size().x > largura:
		var inteiro := l.get_minimum_size().x
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# linhas de tamanho parecido, em vez de uma palavra sozinha na última
		l.custom_minimum_size.x = minf(largura, inteiro / ceilf(inteiro / largura) * 1.15) if por_igual else largura


## Põe no rótulo só os pedaços do começo ("classe  ·  arma  ·  traje") que cabem em `largura`, em vez de cortar no meio.
func _ate_onde_cabe(l: Label, texto: String, largura: float) -> void:
	if l.get_meta("de", "") == texto and float(l.get_meta("largura", 0.0)) == largura:
		return
	l.set_meta("de", texto)
	l.set_meta("largura", largura)
	var partes := texto.split("  ·  ")
	l.text = texto
	while not partes.is_empty() and l.get_minimum_size().x > largura:
		partes.remove_at(partes.size() - 1)
		l.text = "  ·  ".join(partes)


# ---------------------------------------------------------------- atualização

func _process(delta: float) -> void:
	limpa.relogio += delta
	if not _mensagem_espera:
		_message_ha += delta
	if message_left > 0.0 and not _mensagem_espera:
		message_left -= delta
		if message_left <= 0.0:
			message.text = ""
		if not _fila.is_empty() and (message_left <= 0.0 or _message_ha >= _tempo_de_leitura(message.text)):
			var prox: Array = _fila.pop_front()
			_por_mensagem(prox[0], prox[1])
	message_box.visible = message.text != ""
	if message_box.visible:
		_por_a_mensagem()
	if toast_left > 0.0:
		toast_left -= delta
		if toast_left <= 0.0:
			toast_label.text = ""
	toast_box.visible = toast_label.text != ""
	prompt_box.visible = prompt_label.text != ""
	_empilhar_avisos()
	_atualizar_legenda()


## Os avisos ficam acima da faixa de efeitos, um em cima do outro: a doma (doma.gd), o aviso de ação, o curto e a lista de
## controles. Com o mapa aberto, vão para o lado o que for preciso para não cair em cima da legenda.
func _empilhar_avisos() -> void:
	var y := -130.0 - faixa_efeitos.altura()
	if doma_box != null and doma_box.visible:
		doma_box.offset_bottom = y
		y -= doma_box.size.y + 8.0
	prompt_box.offset_bottom = y
	# o aviso de ação tem duas linhas perto de quem vende e melhora: o curto sobe para não cair em cima dele
	toast_box.offset_bottom = y - maxf(48.0, prompt_box.size.y + 8.0 if prompt_box.visible else 0.0)
	help.offset_bottom = y
	for aviso in [prompt_box, toast_box]:
		if aviso.visible:
			help.offset_bottom = aviso.offset_bottom - aviso.size.y - 8.0
		var meia: float = aviso.size.x / 2.0
		aviso.offset_left = minf(maxf(baixo.size.x / 2.0, _vao_avisos.x + meia), maxf(_vao_avisos.y - meia, meia)) - baixo.size.x / 2.0
		aviso.offset_right = aviso.offset_left
	# numa tela baixa (texto maior) a lista de controles não cabe em cima dos avisos: fica no lugar deles, e o objetivo, se
	# ela chegar até ele, sai enquanto ela está aberta
	var teto := maxf(FIM_DO_MAPA, message_box.get_rect().end.y if message_box.visible else 0.0) * cima.scale.y / baixo.scale.y
	if help.visible and baixo.size.y + help.offset_bottom - help.size.y < teto + 8.0:
		prompt_box.visible = false
		toast_box.visible = false
		help.offset_bottom = y
	# nem assim: a mensagem do alto espera a lista fechar, e o tempo dela não corre
	_mensagem_espera = message_box.visible and help.visible and help.get_global_rect().intersects(message_box.get_global_rect())
	if _mensagem_espera:
		message_box.visible = false
	janela_eventos.modulate.a = 0.0 if help.visible and help.get_global_rect().intersects(janela_eventos.get_global_rect()) else 1.0
	_coluna.visible = not minimapa.inteiro() and not (help.visible and help.get_global_rect().intersects(_coluna.get_global_rect()))


## A mensagem grande ocupa o vão entre o estoque (ou o mapa aberto) e o dia, no meio da tela sempre que dá, e embaixo da
## barra do colosso.
func _por_a_mensagem() -> void:
	var esq: float = _estoque.get_parent().position.x + (_estoque.get_rect().end.x if _estoque.visible else MAPA_LADO * _mapa_aro.scale.x) + 12.0
	var dir := cima.size.x - LARGURA_DIA - 12.0
	var texto := tr(message.text)
	var quebra := texto.find("\n")
	var largura := minf(LARGURA_MENSAGEM, dir - esq - 40.0)
	message_titulo.visible = quebra > 0
	_escrever(message_titulo, texto.left(quebra) if quebra > 0 else "", largura)
	_escrever(message_corpo, texto.substr(quebra + 1) if quebra > 0 else texto, largura, true)
	var meia := message_box.get_combined_minimum_size().x / 2.0
	message_box.offset_left = clampf(cima.size.x / 2.0, esq + meia, maxf(esq + meia, dir - meia)) - cima.size.x / 2.0
	message_box.offset_right = message_box.offset_left
	message_box.offset_top = boss_box.offset_top + boss_card.get_rect().end.y + 8.0 if boss_box.visible else 22.0
	message_box.offset_bottom = message_box.offset_top  # encolhe junto com o texto


func _unhandled_input(event: InputEvent) -> void:
	if visible and Game.usando_controle:
		for par in [["efeitos", faixa_efeitos], ["ver_melhorias", janela_melhorias], ["ver_eventos", janela_eventos]]:
			if event.is_action_pressed(par[0]):
				for outra in [faixa_efeitos, janela_melhorias, janela_eventos]:
					if outra != par[1]:
						outra.largar()
				if par[1] != faixa_efeitos and not _estado.is_empty():
					# pode estar guardada agora: volta enquanto os detalhes ficam abertos
					limpa.acordar(par[0], Detalhe.CONTROLE_S)
					limpa.passo(_estado)
				par[1].proximo()
	if visible and event.is_action_pressed("ajuda"):
		help.visible = not help.visible
		atualizar_ajuda()


## Trocou de teclado para controle, ou de tecla nas Opções: o que já está na tela acompanha.
func _teclas_novas() -> void:
	atualizar_ajuda()
	_refresh_stock()
	set_objetivo(_objetivo_pedido, _objetivo_titulo_pedido)


var _avisou_peso := false
## O último estado recebido (set_estado).
var _estado := {}


## Canto de cima: o que este jogador leva, na mochila e na montaria, e quanto pesa (o baú da vila se vê no próprio baú e no inventário).
func _refresh_stock() -> void:
	var moch: Dictionary = Game.carregado(null)
	limpa.mudou("estoque", moch.hash(), TelaLimpa.ESTOQUE_S)
	if mochila_label != null:
		var pesado := Game.fator_peso(null)
		mochila_label.text = "Mochila %d/%d  ·  %d kg  ·  %s: inventário" % [Game.espacos_usados(null), Game.MOCHILA_ESPACOS, roundi(Game.peso(null)), Game.tecla("inventario")]
		mochila_label.modulate = Color.WHITE.lerp(Color(1.0, 0.5, 0.35), minf(1.0, pesado * 2.0)) if pesado > 0.0 else Color.WHITE
		if pesado > 0.0 and not _avisou_peso and visible:
			_avisou_peso = true
			toast("Mochila pesada: você anda e rola mais devagar. Guarde no Baú da Vila, passe para a montaria ou mande o seu pet levar ({buscar}).", 5.0)
	for r in RECURSOS:
		var n := int(moch.get(r[0], 0))
		var it: Array = stock_itens[r[0]]
		if n > int(it[1].text) and it[1].text != "":
			_pulsar(it[1])
		it[1].text = str(n)
		# peixe, enguia e os materiais dos colossos só aparecem quando há
		var basico: bool = r[0] in ["madeira", "pedra", "sal", "brasa"]
		if n > 0:
			_ja_vistos[r[0]] = true
		it[0].visible = n > 0 or basico and (not aos_poucos or r[0] in ["madeira", "pedra"] or _ja_vistos.has(r[0]))


## O número do estoque acende e cresce por um instante quando entra material.
func _pulsar(n: Control) -> void:
	if not visible or not Movimento.ligado():
		return
	n.pivot_offset = Vector2(8, n.size.y / 2.0)
	n.scale = Vector2.ONE * 1.35
	n.modulate = Color(1.0, 0.72, 0.3)
	var t := Movimento.tween(n).set_parallel()
	t.tween_property(n, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(n, "modulate", Color.WHITE, 0.6)


## Estado do HUD. d: fase ("Dia"/"Noite"), dia, total (0 = Modo Sem Fim), tempo,
## vida, vida_max, sino, sino_max, sino_nivel, frag, skill, skill_pronto, oficio.
## Opcionais: ciclo (0–1: dia na metade de cima do mostrador, noite na de baixo), skill2, frasco,
## pesado (recarga do ataque pesado), suprema_cd (< 0 = a arma não tem) e suprema (o nome dela),
## arma, arma_icone, armadura_icone, arma_elemento, arma_cd, furia, nome, oficio_id, nivel, xp (Vector2i dentro do nível),
## efeitos (de efeitos_ativos.gd), melhorias (de melhorias_prontas.gd), eventos (de eventos_ativos.gd),
## perigo (luta de dia), na_vila e jogando (para tela_limpa.gd, que também recebe os eventos),
## armadura, traje, refeicao ([nome, segundos]), refeicao_icone, pontos (da árvore) e objetivo (o da vez).
func set_estado(d: Dictionary) -> void:
	var noite: bool = d["fase"] == "Noite"
	tempo_label.text = String(d["tempo"])
	_ate_onde_cabe(fase_label, ("%s %d de %d" % [d["fase"], d["dia"], d["total"]]) if int(d["total"]) > 0 else "%s %d  ·  Sem Fim" % [d["fase"], d["dia"]], LARGURA_FASE - tempo_label.get_minimum_size().x)
	fase_label.add_theme_color_override("font_color", Tema.NOITE if noite else Tema.DIA)
	emblema.modulate = Color(0.55, 0.65, 1.0) if noite else Color.WHITE
	mostrador.noite = noite
	mostrador.ciclo = float(d.get("ciclo", 0.75 if noite else 0.25))
	mostrador.queue_redraw()
	_barra(vida_barra, float(d["vida"]), float(d["vida_max"]), "%d / %d")
	if d.has("estamina") and estamina_barra != null:
		estamina_barra.value = float(d["estamina"])
		var quer := 0.0 if float(d["estamina"]) >= 99.9 else 1.0
		estamina_barra.modulate.a = move_toward(estamina_barra.modulate.a, quer, 0.24)  # umas 20 vezes por segundo
	_barra(sino_barra, float(d["sino"]), float(d["sino_max"]), "%d / %d" + "  ·  nível %d" % int(d["sino_nivel"]))
	for i in 4:
		var f: Panel = frag_box.get_child(i)
		var cheio := i < int(d["frag"])
		f.add_theme_stylebox_override("panel", Tema.caixa(Tema.BRASA if cheio else Color(0, 0, 0, 0.4), Tema.BRASA_CLARA if cheio else Color(Tema.BORDA, 0.8), 1, 2, Vector2.ZERO))
	faixa_efeitos.atualizar(d.get("efeitos", []))
	janela_melhorias.atualizar(d.get("melhorias", []))
	# você
	var of_id := String(d.get("oficio_id", ""))
	nome_label.text = String(d.get("nome", ""))
	nome_label.visible = nome_label.text != ""
	# o que não couber já está à vista: a arma e o traje nos espaços, a classe no retrato
	_ate_onde_cabe(oficio_label, String(d["oficio"]), vida_barra.size.x - (nome_label.get_minimum_size().x + 8.0 if nome_label.visible else 0.0))
	nivel_label.text = "Nv %d" % int(d.get("nivel", 1))
	var xp: Vector2i = d.get("xp", Vector2i.ZERO)
	xp_barra.max_value = maxf(float(xp.y), 1.0)
	xp_barra.value = float(xp.x) if xp.y > 0 else xp_barra.max_value
	retrato.icone = ArvoreTela.emblema(of_id)
	retrato.cor = Tema.BRASA
	retrato.texto = ""
	retrato.queue_redraw()
	# arma e habilidades
	var arma_cd := float(d.get("arma_cd", -1.0))
	slot_arma.icone = Tema.icone(String(d.get("arma_icone", "machado")))
	var primaria := bool(d.get("na_primaria", false))
	slot_arma.dica = "%s: %s" % ["Primária" if primaria else "Secundária", d.get("arma", "")]
	var arma_el := String(d.get("arma_elemento", ""))
	slot_arma.selo = Tema.icone(Elementos.icone(arma_el))
	slot_arma.reserva = Tema.icone(String(d.get("arma_b_icone", ""))) if String(d.get("arma_b", "")) != "" else null
	if arma_el != "":
		slot_arma.dica += "\n%s · %s" % [Elementos.nome(arma_el), Elementos.texto_arma(arma_el)]
	if String(d.get("arma_b", "")) != "":
		slot_arma.dica += "\n%s: %s (%s troca)" % ["Secundária" if primaria else "Primária", d["arma_b"], Game.tecla("trocar_arma")]
	slot_arma.acao = "arma_especial" if arma_cd >= 0.0 else ""
	slot_arma.atualizar(maxf(arma_cd, 0.0))
	var suprema_cd := float(d.get("suprema_cd", -1.0))
	var enchida := float(d.get("furia", -1.0))
	slot_suprema.dica = String(d.get("suprema", ""))
	slot_suprema.travado = enchida < 1.0
	slot_suprema.destaque = enchida >= 1.0 and suprema_cd <= 0.0
	slot_suprema.atualizar(maxf(suprema_cd, 0.0), "", enchida)
	var pesado_cd := float(d.get("pesado", 0.0))
	slot_pesado.atualizar(maxf(pesado_cd, 0.0))
	_habilidade(slot_q, ArvoreTela.icone_habilidade(of_id, false, String(d.get("skill_vez", ""))))
	_habilidade(slot_r, ArvoreTela.icone_habilidade(of_id, true))
	slot_q.atualizar(0.0 if d["skill_pronto"] else float(d["skill"]))
	var s2 := float(d.get("skill2", -1.0))
	slot_r.travado = s2 < 0.0
	slot_r.atualizar(maxf(s2, 0.0))
	_acordes(d.get("bardo", {}))
	if d.has("frasco"):
		var fr: Vector2i = d["frasco"]
		slot_frasco.travado = fr.x <= 0
		slot_frasco.atualizar(0.0, "%d/%d" % [fr.x, fr.y])
	skill_label.text = "%s  ·  %s" % [Game.tecla("skill"), "pronto" if d["skill_pronto"] else "%ds" % int(d["skill"])]
	# o que veste e come
	slot_armadura.dica = String(d.get("armadura", ""))
	slot_armadura.icone = Tema.icone(String(d.get("armadura_icone", "armadura")))
	slot_armadura.travado = slot_armadura.dica == ""
	slot_armadura.atualizar(0.0)
	var traje := String(d.get("traje", ""))
	slot_traje.dica = traje
	slot_traje.travado = traje == ""
	slot_traje.icone = Tema.icone("fio" if "Brasa" in traje else "escama")
	slot_traje.atualizar(0.0)
	var ref: Array = d.get("refeicao", [])
	slot_comida.dica = String(ref[0]) if ref.size() > 0 else ""
	slot_comida.icone = Tema.icone(String(d.get("refeicao_icone", "peixe")))
	slot_comida.travado = ref.is_empty()
	slot_comida.atualizar(0.0, ("%ds" % int(ref[1])) if ref.size() > 1 else "")
	var pts := int(d.get("pontos", 0))
	slot_arvore.dica = "Árvore de habilidades"
	slot_arvore.destaque = pts > 0
	slot_arvore.atualizar(0.0, "+%d" % pts if pts > 0 else "")
	mostrar_aos_poucos(bool(d.get("aos_poucos", false)), {
		slot_pesado: pesado_cd > 0.0,
		slot_r: s2 >= 0.0 or slot_acorde.visible, slot_armadura: slot_armadura.dica != "", slot_traje: traje != "", slot_comida: not ref.is_empty(),
		slot_arvore: pts > 0 or int(d.get("nivel", 1)) > 1, frag_box: int(d["frag"]) > 0 or int(d["dia"]) >= 4,
	})
	slot_suprema.visible = suprema_cd >= 0.0
	_por_espacos()
	# objetivo da vez (quando nenhum texto foi pedido)
	var padrao: Array = d.get("objetivo", [])
	objetivo_padrao.text = Game.com_teclas(String(padrao[1])) if padrao.size() > 1 else ""
	_atualizar_objetivo(String(padrao[0]) if padrao.size() > 0 else "")
	_estado = d
	limpa.passo(d)


## Acordes do Bardo (bardo.gd): {"tocados", "soa", "fechou", "fechou_n"}; vazio nas outras classes.
func _acordes(b: Dictionary) -> void:
	var eh := not b.is_empty()
	slot_acorde.visible = eh
	harmonias.visible = eh
	for par in [[slot_acorde, "c"], [slot_r, "d"], [slot_q, "e"]]:
		par[0].nota = par[1] if eh else ""
		par[0].nota_pronta = eh and bool(b["soa"][par[1]])
		par[0].queue_redraw()
	if not eh:
		return
	slot_r.travado = false  # sem o Refrão, a tecla ainda soa o acorde
	slot_acorde.dica = "Acorde C da harpa"
	slot_acorde.atualizar(0.0)
	harmonias.mostrar(b)


## Quem está aprendendo só vê cada espaço da HUD quando ele passa a servir para algo; o que já apareceu fica.
## `serve`: {espaço: já serve?}. Com `sim` falso aparece tudo.
func mostrar_aos_poucos(sim: bool, serve: Dictionary) -> void:
	if sim != aos_poucos:
		aos_poucos = sim
		_refresh_stock()
	for n in serve:
		if serve[n]:
			_ja_vistos[n] = true
		var quer: bool = (not sim or _ja_vistos.has(n)) and not limpa.fora.has(n)
		if quer and not n.visible:
			n.visible = true
			if sim or n.get_parent() == slot_arvore.get_parent():
				_pulsar(n)
		elif not quer:
			n.visible = false


func _barra(b: ProgressBar, valor: float, maximo: float, fmt: String) -> void:
	b.max_value = maxf(maximo, 1.0)
	b.value = clampf(valor, 0.0, b.max_value)
	(b.get_node("Texto") as Label).text = fmt % [mini(int(ceil(valor)), int(round(maximo))), int(round(maximo))]


func _atualizar_objetivo(titulo_padrao: String = "") -> void:
	var pedido := objetivo.text != ""
	objetivo.visible = pedido
	objetivo_padrao.visible = not pedido and objetivo_padrao.text != "" and _explica
	if pedido:
		objetivo_titulo.text = _objetivo_titulo_pedido if _objetivo_titulo_pedido != "" else "Objetivo"
	elif titulo_padrao != "":
		objetivo_titulo.text = titulo_padrao
	objetivo_box.visible = pedido or objetivo_padrao.text != ""
	# só com o título, a placa fica do tamanho dele
	objetivo_box.custom_minimum_size.x = 400.0 if pedido or _explica else 0.0


## O objetivo da vez com a explicação embaixo, ou só o título.
var _explica := true
func explicar_objetivo(sim: bool) -> void:
	if sim != _explica:
		_explica = sim
		_atualizar_objetivo()


func set_prompt(text: String) -> void:
	# escritos com o F e o V de fábrica: sai a tecla de verdade, ou o botão do controle
	if text != "":
		text = Game.com_teclas(text.replace("F:", "{interact}:").replace("Segure F", "Segure {interact}").replace("V:", "{melhorar}:"))
	_escrever(prompt_label, text, baixo.size.x - 60.0)


## Lista de controles (H), com as teclas atuais ou os botões do controle.
func atualizar_ajuda() -> void:
	help_dica.text = ("%s: esconder controles" if help.visible else "%s: controles") % Game.tecla("ajuda")
	help_dica.text += "  ·  %s: ver tudo" % Game.tecla("ver_tudo")
	var t := func(a: String) -> String: return Game.tecla(a)
	var mover := "Analógico esquerdo" if Game.usando_controle else "%s%s%s%s" % [t.call("move_up"), t.call("move_left"), t.call("move_down"), t.call("move_right")]
	help.text = "%s: mover  ·  %s: combo da arma  ·  %s: ataque pesado (segure: golpe carregado)  ·  %s: trocar de arma  ·  %s: rolar (segure: correr; contra uma rocha: escalar)\n%s: habilidade  ·  %s: 2ª habilidade (as de disparo: segure para mirar, solte para disparar)  ·  %s: Frasco de Brasa  ·  %s: árvore  ·  %s: falar, abrir e fechar\n%s: melhorar (torre, portão, vigia, Ivo, Nena, Sino)  ·  %s: inventário  ·  %s: voltar para a vila (emergência)\n%s: montar (segure: trocar de montaria)  ·  %s: mandar o pet ao Baú  ·  %s: emotes  ·  %s: marcar no mapa  ·  %s: mapa (perto, longe, inteiro)  ·  %s: bestiário  ·  %s: modo foto  ·  %s: pausa\n%s: muro (%s)  ·  %s: torre-brasa (%s)  ·  %s: armadilha (%s, só Armadilheiro)" % [
		mover, t.call("attack"), t.call("ataque_pesado"), t.call("trocar_arma"), t.call("dash"), t.call("skill"), t.call("skill2"), t.call("frasco"), t.call("arvore"), t.call("interact"),
		t.call("melhorar"), t.call("inventario"), t.call("retorno"),
		t.call("montar"), t.call("buscar"), Game.teclas_dos_emotes(), t.call("ping"), t.call("mapa"), t.call("bestiario"), t.call("modo_foto"), t.call("pause"),
		t.call("build_wall"), Game.cost_text("muro"), t.call("build_tower"), Game.cost_text("torre"), t.call("build_trap"), Game.cost_text("armadilha")]
	help.text += "\n%s e %s: Especial e Suprema da arma lendária" % [t.call("arma_especial"), t.call("arma_suprema")]
	if slot_acorde != null and slot_acorde.visible:
		help.text += "\n" + Bardo.explica()
	if Game.usando_controle:
		help.text += "\n%s: ver o que está ajudando ou atrapalhando você\nAnalógico direito: mirar" % t.call("efeitos")
		help.text += "\n%s: ver o que já dá para melhorar\n%s: ver os eventos de agora" % [t.call("ver_melhorias"), t.call("ver_eventos")]
		help.text += "\n%s e %s: aproximar e afastar a câmera" % [t.call("zoom_mais"), t.call("zoom_menos")]
	else:
		help.text += "\nRoda do mouse: aproximar e afastar a câmera"
	help.text += "\n%s (segure): ver tudo na tela" % t.call("ver_tudo")


## Objetivo pedido (tutorial e afins). Texto vazio volta para o objetivo da vez.
func set_objetivo(text: String, titulo: String = "") -> void:
	_objetivo_pedido = text
	objetivo.text = Game.com_teclas(text)
	_objetivo_titulo_pedido = titulo
	_atualizar_objetivo()


func set_area(text: String, perigo: int = 0) -> void:
	area_label.text = text
	for i in _caveiras.get_child_count():
		_caveiras.get_child(i).visible = i < perigo


## Colosso no topo. info: nome, kind, vida, max, fase, extra (estado), onde (distância e rumo).
## Vazio esconde.
func set_colosso(info: Dictionary) -> void:
	if info.is_empty():
		set_boss("")
		return
	boss_label.text = "%s  %d / %d" % [info["nome"], int(info["vida"]), int(info["max"])]
	boss_nome.text = String(info["nome"])
	# o Silêncio (chefe final) luta em três atos
	boss_fase.text = ("ATO %d/3" if int(info.get("fases", 2)) == 3 else "FASE %d") % int(info.get("fase", 1))
	boss_fase.add_theme_stylebox_override("normal", Tema.caixa(Color(1.0, 0.3, 0.2) if int(info.get("fase", 1)) >= 2 else Tema.BRASA, Color.TRANSPARENT, 0, 3, Vector2(6, 0)))
	_barra(boss_barra, float(info["vida"]), float(info["max"]), "%d / %d")
	var extra := String(info.get("extra", "")).trim_prefix("  ·  ")
	var onde := String(info.get("onde", ""))
	aro_mapa.seta = float(info.get("angulo", NAN))
	aro_mapa.queue_redraw()
	var partes := PackedStringArray()
	for t in [extra, onde]:
		if t != "":
			partes.append(t)
	_escrever(boss_extra, "  ·  ".join(partes), LARGURA_COLOSSO)
	var kind := String(info.get("kind", ""))
	var el := String(info.get("elemento", ""))
	_mostrar_fraquezas(el)
	(boss_extra.get_parent() as Control).visible = boss_extra.text != "" or el != ""
	boss_retrato.cor = COR_COLOSSO.get(kind, Color(0.8, 0.4, 0.3)) if String(info.get("variante", "")) == "" else Elementos.cor(el)
	boss_retrato.icone = Tema.icone(Elementos.icone_da_vida(kind, el, String(info.get("variante", ""))))
	boss_retrato.selo = Tema.icone(Elementos.selo_da_vida(kind, el))
	boss_retrato.texto = boss_nome.text.trim_prefix("O ").substr(0, 1) if boss_retrato.icone == null else ""
	boss_retrato.queue_redraw()
	boss_box.visible = true


## Os dois elementos que batem mais forte em `el`, com ícone e nome, no pé da barra do colosso.
var _fraco_de := "?"
func _mostrar_fraquezas(el: String) -> void:
	boss_fraco.visible = el != ""
	if el == _fraco_de:
		return
	_fraco_de = el
	for c in boss_fraco.get_children().slice(1):
		c.queue_free()
	for f in Elementos.fraquezas(el):
		var ic := TextureRect.new()
		ic.texture = Tema.icone(Elementos.icone(f))
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.custom_minimum_size = Vector2(22, 22)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_fraco.add_child(ic)
		var l := _label(15, boss_fraco, 3)
		l.text = Elementos.nome(f)
		l.add_theme_color_override("font_color", Elementos.cor(f).lightened(0.2))


## Reserva em texto (sem os dados do colosso): mostra só o nome e o estado.
func set_boss(text: String) -> void:
	boss_label.text = text
	if text == "":
		boss_box.visible = false
		if not is_nan(aro_mapa.seta):
			aro_mapa.seta = NAN
			aro_mapa.queue_redraw()
		return
	if not boss_box.visible:
		boss_nome.text = text
		(boss_extra.get_parent() as Control).visible = false
		boss_box.visible = true


## Mensagem grande no centro. duration <= 0 deixa fixa; texto vazio limpa tudo.
## Mensagens que chegam juntas (o amanhecer anuncia o dia, a Fenda, a Caravana...) esperam a vez, para nenhuma
## sumir sem ser lida. `na_frente`: aparece já, e a que estava na tela volta para o começo da fila.
func show_message(text: String, duration: float = 4.0, na_frente: bool = false) -> void:
	if desvio.is_valid():
		desvio.call(text, true, duration)
		return
	text = Game.com_teclas(text)
	if text == "" or duration <= 0.0:
		_fila.clear()
	elif message.text != "" and message_left > 0.0 and _message_ha < _tempo_de_leitura(message.text):
		if text == message.text or _fila.any(func(m): return m[0] == text):
			return
		if not na_frente:
			_fila.append([text, duration])
			if _fila.size() > FILA_MAX:
				_fila.pop_front()
			return
		_fila.push_front([message.text, message_left])
	elif not _fila.is_empty() and not na_frente:
		_fila.append([text, duration])
		return
	_por_mensagem(text, duration)


## Quanto uma mensagem fica na tela, no mínimo, quando há outra esperando.
static func _tempo_de_leitura(text: String) -> float:
	return clampf(text.length() / 28.0, 2.0, 5.0)


func _por_mensagem(text: String, duration: float) -> void:
	message.text = text
	message_left = duration
	_message_ha = 0.0
	if text != "" and not message_box.visible:
		Movimento.entrar(message_box, 0.92)
	message_box.visible = text != ""


func toast(text: String, duration: float = 2.5) -> void:
	if desvio.is_valid():
		desvio.call(text, false, 0.0)
		return
	_escrever(toast_label, Game.com_teclas(text), baixo.size.x - 60.0)
	toast_left = duration
	if text != "" and not toast_box.visible:
		Movimento.entrar(toast_box, 0.92)
	toast_box.visible = text != ""


# ---------------------------------------------------------------- peças desenhadas

## Lista de controles (H), numa placa como as outras: cada "tecla: ação" de `text` começa uma linha, com a tecla em
## destaque, e as linhas se dividem em colunas. A frase que não é de uma tecla só (os acordes do Bardo) vai inteira embaixo.
class Ajuda extends PanelContainer:
	const COLUNAS := 4
	const LARGURA := 1060.0
	const VAO := 20
	const LETRA := 15

	var text := "":
		set(valor):
			text = valor
			_montar()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _montar() -> void:
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var coluna := (LARGURA - VAO * (COLUNAS - 1)) / COLUNAS
		var fonte := get_theme_font("normal_font", "RichTextLabel")
		var itens := []  # [texto, quantas linhas ocupa]
		var frases := PackedStringArray()
		var total := 0
		for linha in tr(text).split("\n"):
			for p in linha.split("  ·  "):
				var i := p.find(": ")
				if i > 0 and i < 40:
					var ocupa := ceili(fonte.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, LETRA).x / coluna)
					itens.append(["[color=#%s]%s[/color]  %s" % [Tema.BRASA_CLARA.to_html(false), p.left(i), p.substr(i + 2)], ocupa])
					total += ocupa
				else:
					frases.append(p)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		add_child(vb)
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", VAO)
		vb.add_child(fila)
		# colunas da mesma altura: passa para a próxima quando a da vez enche
		var alto := ceili(total / float(COLUNAS))
		while not itens.is_empty():
			var linhas := PackedStringArray()
			var n := 0
			while not itens.is_empty() and (n + int(itens[0][1]) <= alto or linhas.is_empty() or fila.get_child_count() == COLUNAS - 1):
				n += int(itens[0][1])
				linhas.append(itens.pop_front()[0])
			_texto(fila, "\n".join(linhas), coluna)
		for f in frases:
			_texto(vb, f, LARGURA)

	func _texto(pai: Node, txt: String, largura: float) -> void:
		var r := RichTextLabel.new()
		r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # já veio traduzido
		r.bbcode_enabled = true
		r.fit_content = true
		r.scroll_active = false
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.custom_minimum_size.x = largura
		r.add_theme_font_size_override("normal_font_size", LETRA)
		r.add_theme_color_override("default_color", Tema.TEXTO)
		r.text = txt
		pai.add_child(r)


## Moldura redonda de cobre com miolo de pedra (retratos e o aro do minimapa).
## Com ícone, desenha o ícone no meio; com texto, a letra grande; `cor` tinge o miolo.
class Anel extends Control:
	var raio := 40.0
	var so_aro := false
	var cor := Color(0, 0, 0, 0)
	var icone: Texture2D
	## Tamanho do ícone (0 = pelo raio).
	var lado := 0.0
	var texto := ""
	## Ícone pequeno por cima do aro, embaixo à esquerda (o elemento do chefe).
	var selo: Texture2D
	## Ângulo (radianos, na tela) da seta do colosso no aro; NAN esconde.
	var seta := NAN
	## Quanto afinar o aro (o do mapa, quando ele cresce na tela).
	var fino := 1.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		if not is_nan(seta):
			queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		if not so_aro:
			draw_circle(c + Vector2(0, 3), raio, Color(0, 0, 0, 0.35))
			draw_circle(c, raio - 2.0, Color(0.09, 0.08, 0.09, 0.95))
			if cor.a > 0.0:
				draw_circle(c, raio - 8.0, cor.darkened(0.55))
				draw_circle(c + Vector2(0, -raio * 0.15), raio * 0.62, Color(cor.darkened(0.2), 0.75))
			if icone != null:
				var l := lado if lado > 0.0 else raio * 1.15
				draw_texture_rect(icone, Rect2(c - Vector2(l, l) / 2.0, Vector2(l, l)), false)
			if texto != "":
				var txt := tr(texto)
				var fonte := get_theme_default_font()
				var tam := int(raio * 1.05)
				var w := fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam)
				var pos := c + Vector2(-w.x / 2.0, tam * 0.36)
				draw_string_outline(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0, 0, 0, 0.8))
				draw_string(fonte, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1.0, 0.9, 0.75))
			# o aro vai por cima do miolo; com filhos (o minimapa), quem desenha o aro é o Anel de cima
			if get_child_count() == 0:
				_aro(c)
			if selo != null:
				var s := raio * 0.72
				var p := c + Vector2(-0.72, 0.72) * (raio - 5.0)
				draw_circle(p + Vector2(0, 1.5), s * 0.5 + 1.5, Color(0, 0, 0, 0.6))
				draw_texture_rect(selo, Rect2(p - Vector2(s, s) / 2.0, Vector2(s, s)), false)
			return
		_aro(c)

	func _aro(c: Vector2) -> void:
		var f := fino
		draw_arc(c, raio - 3.0 * f, 0.0, TAU, 128, COBRE_ESCURO, 6.0 * f, true)
		draw_arc(c, raio - 1.5 * f, 0.0, TAU, 128, COBRE, 2.0 * f, true)
		draw_arc(c, raio - 6.0 * f, 0.0, TAU, 128, Color(1.0, 0.7, 0.4, 0.55), 1.2 * f, true)
		for i in 4:
			var a := PI / 4.0 + i * PI / 2.0
			var p := c + Vector2(cos(a), sin(a)) * (raio - 3.0 * f)
			draw_circle(p, 3.6 * f, COBRE_ESCURO)
			draw_circle(p, 2.4 * f, Color(1.0, 0.72, 0.42))
		if not is_nan(seta):
			# brilho vermelho na borda e uma ponta de seta para fora, pulsando
			var pulso := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 160.0)
			draw_arc(c, raio - 3.0, seta - 0.45, seta + 0.45, 16, Color(1.0, 0.3, 0.15, 0.55 + 0.4 * pulso), 9.0, true)
			var d := Vector2(cos(seta), sin(seta))
			var n := Vector2(-d.y, d.x)
			var ponta := c + d * (raio + 24.0 + 4.0 * pulso)
			var base := c + d * (raio - 1.0)
			var tri := PackedVector2Array([ponta, base + n * 15.0, base - n * 15.0])
			draw_colored_polygon(tri, COBRE_ESCURO)
			var tri2 := PackedVector2Array([c + d * (raio + 18.0 + 4.0 * pulso), base + d * 3.0 + n * 10.0, base + d * 3.0 - n * 10.0])
			draw_colored_polygon(tri2, Color(1.0, 0.4 + 0.3 * pulso, 0.2))


## Recorte redondo (os filhos só aparecem dentro do círculo).
class Recorte extends Control:
	var raio := 80.0

	func _draw() -> void:
		draw_circle(size / 2.0, raio, Color.WHITE)


## Losango de cobre com a brasa acesa (marca do objetivo).
class Losango extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		var fora := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
		draw_colored_polygon(fora, COBRE_ESCURO)
		var meio := PackedVector2Array()
		for p in fora:
			meio.append(c + (p - c) * 0.78)
		draw_colored_polygon(meio, COBRE)
		var dentro := PackedVector2Array()
		for p in fora:
			dentro.append(c + (p - c) * 0.45)
		draw_colored_polygon(dentro, Color(1.0, 0.62, 0.25))
		draw_circle(c, r * 0.14, Color(1.0, 0.92, 0.7))


## Mostrador do ciclo: metade de cima é o dia (dourado), a de baixo a noite (azul);
## o ponteiro anda conforme a hora. No meio, o emblema do sol ou a lua.
class Mostrador extends Control:
	var ciclo := 0.25
	var noite := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		tooltip_text = "Ciclo do dia e da noite"

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0 - 4.0
		draw_circle(c + Vector2(0, 3), r + 2.0, Color(0, 0, 0, 0.35))
		draw_circle(c, r, Color(0.09, 0.08, 0.09, 0.95))
		# dia: de 180° (esquerda) passando pelo topo até 360°; noite: a volta de baixo
		draw_arc(c, r - 10.0, PI, TAU, 40, Color(1.0, 0.78, 0.35, 0.9), 12.0, true)
		draw_arc(c, r - 10.0, 0.0, PI, 40, Color(0.35, 0.45, 0.85, 0.9), 12.0, true)
		# marcas a cada oitavo
		for i in 8:
			var a := i * TAU / 8.0
			draw_line(c + Vector2(cos(a), sin(a)) * (r - 17.0), c + Vector2(cos(a), sin(a)) * (r - 3.0), Color(0.09, 0.08, 0.09, 0.8), 2.0)
		# miolo
		draw_circle(c, r - 19.0, Color(0.13, 0.11, 0.12))
		if noite:
			draw_circle(c, r * 0.36, Color(0.78, 0.84, 1.0))
			draw_circle(c + Vector2(r * 0.16, -r * 0.1), r * 0.32, Color(0.13, 0.11, 0.12))
		else:
			var emb := Tema.tex("emblema_dia")
			if emb != null:
				var lado := (r - 19.0) * 1.7
				draw_texture_rect(emb, Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false)
			else:
				draw_circle(c, r * 0.3, Tema.DIA)
		# aro de cobre
		draw_arc(c, r, 0.0, TAU, 64, COBRE_ESCURO, 5.0, true)
		draw_arc(c, r + 1.0, 0.0, TAU, 64, COBRE, 2.0, true)
		# ponteiro: brasa que anda pela volta
		var ang := PI + clampf(ciclo, 0.0, 1.0) * TAU
		var p := c + Vector2(cos(ang), sin(ang)) * (r - 10.0)
		draw_line(c + Vector2(cos(ang), sin(ang)) * (r - 19.0), p, Color(1.0, 0.9, 0.7, 0.9), 2.0, true)
		draw_circle(p, 8.0, COBRE_ESCURO)
		draw_circle(p, 6.0, Color(1.0, 0.45, 0.18))
		draw_circle(p, 2.5, Color(1.0, 0.9, 0.6))


## Casa quadrada de pedra e cobre com ícone, tecla, recarga e um número no canto.
class Slot extends Control:
	var icone: Texture2D
	var acao := ""
	var dica := ""
	## Folga entre a borda do espaço e o desenho.
	var margem := 9.0
	var travado := false
	var destaque := false
	var cd := 0.0
	var cd_max := 1.0
	var canto := ""
	## Ícone pequeno no canto de cima (o elemento da arma).
	var selo: Texture2D
	## Arma do cinto, pequena no canto de baixo, com a tecla que troca as duas.
	var reserva: Texture2D
	## 0–1: barrinha embaixo (fúria da arma lendária); < 0 esconde.
	var barra := -1.0
	## Bardo: o acorde que esta tecla soa ("c", "d", "e") e se ele já pode soar.
	var nota := ""
	var nota_pronta := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func atualizar(recarga: float, txt: String = "", barrinha: float = -1.0) -> void:
		# a recarga máxima é a maior vista desde que a habilidade foi usada
		if recarga > cd + 0.5 or cd_max < recarga:
			cd_max = maxf(recarga, 1.0)
		cd = recarga
		canto = txt
		barra = barrinha
		tooltip_text = dica
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(Rect2(r.position + Vector2(0, 3), r.size), Color(0, 0, 0, 0.35))
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0.1, 0.09, 0.1, 0.9)
		fundo.border_color = Color(1.0, 0.62, 0.25) if destaque else COBRE
		fundo.set_border_width_all(2)
		fundo.set_corner_radius_all(6)
		fundo.anti_aliasing = true
		draw_style_box(fundo, r)
		draw_rect(r.grow(-5.0), Color(COBRE_ESCURO, 0.35), false, 1.0)
		if icone != null:
			var cor := Color(0.45, 0.45, 0.45, 0.55) if travado else Color.WHITE
			draw_texture_rect(icone, r.grow(-margem), false, cor)
		if cd > 0.0:
			var frac := clampf(cd / cd_max, 0.0, 1.0)
			var alt := (size.y - 4.0) * frac
			draw_rect(Rect2(Vector2(2, size.y - 2.0 - alt), Vector2(size.x - 4.0, alt)), Color(0.02, 0.02, 0.04, 0.68))
			var falta := int(ceil(cd))
			_texto("%d" % falta if falta < 60 else "%d:%02d" % [falta / 60, falta % 60], size / 2.0 + Vector2(0, 8), 22, Color(1, 1, 1))
		if barra >= 0.0:
			draw_rect(Rect2(Vector2(5, size.y - 8.0), Vector2(size.x - 10.0, 4.0)), Color(0, 0, 0, 0.7))
			draw_rect(Rect2(Vector2(5, size.y - 8.0), Vector2((size.x - 10.0) * clampf(barra, 0.0, 1.0), 4.0)), Color(1.0, 0.85, 0.3) if barra >= 1.0 else Color(1.0, 0.5, 0.2))
		if reserva != null:
			var rb := Rect2(Vector2(-7.0, size.y - 25.0), Vector2(30, 30))
			var fb := StyleBoxFlat.new()
			fb.bg_color = Color(0.13, 0.11, 0.11, 0.96)
			fb.border_color = COBRE
			fb.set_border_width_all(1)
			fb.set_corner_radius_all(5)
			draw_style_box(fb, rb)
			draw_texture_rect(reserva, rb.grow(-3.0), false, Color(1, 1, 1, 0.92))
			var troca := tr(Game.tecla_curta("trocar_arma"))
			_texto(troca, Vector2(8.0, size.y + 17.0), _letra(troca, 11), Color(0.96, 0.91, 0.83))
		if selo != null:
			draw_texture_rect(selo, Rect2(Vector2(size.x - 23.0, 1.0), Vector2(22, 22)), false)
		if canto != "":
			_texto(canto, Vector2(size.x - 4.0, size.y - 6.0), 14, Tema.BRASA_CLARA if destaque else Color(0.96, 0.91, 0.83), true)
		if nota != "":
			Harmonias.desenhar_nota(self, Vector2(size.x - 9.0, size.y - 9.0), 10.0, nota, 1.0 if nota_pronta else 0.0)
		if acao != "":
			var tecla := tr(Game.tecla_curta(acao))
			var fonte := get_theme_default_font()
			var tam := _letra(tecla, 12)
			var w := fonte.get_string_size(tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
			var caixa := Rect2(Vector2(size.x / 2.0 - w / 2.0 - 5.0, -9.0), Vector2(w + 10.0, 17.0))
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.16, 0.12, 0.1)
			sb.border_color = COBRE
			sb.set_border_width_all(1)
			sb.set_corner_radius_all(4)
			draw_style_box(sb, caixa)
			draw_string(fonte, Vector2(caixa.position.x + 5.0, 4.0), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(0.96, 0.91, 0.83))

	## Nome comprido de tecla (Select, Page Down) sai em letra menor, inteiro, em vez de cortado.
	func _letra(t: String, tam: int) -> int:
		while tam > 8 and get_theme_default_font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > size.x - 8.0:
			tam -= 1
		return tam

	func _texto(t: String, pos: Vector2, tam: int, cor: Color, direita: bool = false) -> void:
		t = tr(t)
		var fonte := get_theme_default_font()
		var w := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := pos - Vector2(w if direita else w / 2.0, 0)
		draw_string_outline(fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 5, Color(0, 0, 0, 0.9))
		draw_string(fonte, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, cor)


## As três Harmonias do Bardo, com os acordes de cada uma: os já soados acendem e as que não dá mais para fechar apagam.
class Harmonias extends Control:
	const ICONES := {"ataque": "espada", "cura": "coracao", "defesa": "escudo"}
	const RAIO := 9.0
	const PASSO := 21.0
	const LARGO := 3 * PASSO + 26.0
	const VAO := 14.0
	const BRILHO := 0.9
	var estado := {}
	var _n := 0
	var _brilho := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func mostrar(b: Dictionary) -> void:
		estado = b
		if int(b["fechou_n"]) != _n:
			_n = int(b["fechou_n"])
			_brilho = BRILHO
		queue_redraw()

	func _process(delta: float) -> void:
		if _brilho > 0.0:
			_brilho -= delta
			queue_redraw()

	func _draw() -> void:
		if estado.is_empty():
			return
		var tocados := String(estado["tocados"])
		var total := 3 * LARGO + 2 * VAO
		var fundo := StyleBoxFlat.new()
		fundo.bg_color = Color(0.07, 0.06, 0.07, 0.72)
		fundo.set_corner_radius_all(15)
		fundo.anti_aliasing = true
		draw_style_box(fundo, Rect2(Vector2(size.x - total - 20.0, 0.0), Vector2(total + 20.0, size.y)))
		var x := size.x - total - 10.0
		for nome in Bardo.HARMONIAS:
			var acordes := String(Bardo.HARMONIAS[nome])
			var serve := acordes.begins_with(tocados)
			var acesa: float = clampf(_brilho / BRILHO, 0.0, 1.0) if nome == String(estado["fechou"]) else 0.0
			var forte := 1.0 if serve or acesa > 0.0 else 0.3
			for i in acordes.length():
				var toca := 1.0 if acesa > 0.0 or (serve and i < tocados.length()) else 0.0
				desenhar_nota(self, Vector2(x + RAIO + 1.0 + i * PASSO, size.y / 2.0), RAIO + acesa * 1.5, acordes[i], toca, forte)
			var lado := 24.0 + acesa * 6.0
			var c := Vector2(x + 3 * PASSO + 12.0, size.y / 2.0)
			draw_texture_rect(Tema.icone(ICONES[nome]), Rect2(c - Vector2(lado, lado) / 2.0, Vector2(lado, lado)), false, Color(1.0, 1.0, 1.0, forte if tocados != "" or acesa > 0.0 else 0.8))
			x += LARGO + VAO

	## Bolinha com a letra do acorde: cheia e clara se já soou (ou está pronta), só o aro se não.
	static func desenhar_nota(em: Control, c: Vector2, raio: float, letra: String, cheia: float, forte: float = 1.0) -> void:
		var cor: Color = Bardo.CORES[letra]
		em.draw_circle(c, raio + 1.0, Color(0.05, 0.04, 0.05, 0.9 * forte), true, -1.0, true)
		em.draw_circle(c, raio - 1.0, Color(cor.lerp(Color(0.12, 0.1, 0.12), 0.0 if cheia > 0.5 else 0.72), forte), true, -1.0, true)
		em.draw_arc(c, raio - 0.5, 0.0, TAU, 24, Color(cor, forte), 1.5, true)
		var fonte := em.get_theme_default_font()
		var tam := int(raio * 1.45)
		var t := letra.to_upper()
		var w := fonte.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var tinta := Color(0.1, 0.07, 0.05) if cheia > 0.5 else cor.lightened(0.45)
		em.draw_string(fonte, c + Vector2(-w / 2.0, tam * 0.36), t, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(tinta, forte))
