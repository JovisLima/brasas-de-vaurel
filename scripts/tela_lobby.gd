## A tela do lobby, por cima do palco: a barra de abas, as páginas (aba_*.gd), os nomes em cima das cabeças e os avisos.
## As telas emprestadas da partida (opções, conquistas, bestiário...) a usam como `hud`: toast, show_message e visible.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Pecas = preload("res://scripts/pecas_lobby.gd")
const Movimento = preload("res://scripts/movimento.gd")
const Gestos = preload("res://scripts/gestos_lobby.gd")

## As abas, na ordem da barra: id -> [nome, página].
const ABAS := {
	"lobby": ["Lobby", preload("res://scripts/aba_lobby.gd")],
	"classes": ["Classes", preload("res://scripts/aba_classes.gd")],
	"personagem": ["Personagem", preload("res://scripts/aba_personagem.gd")],
	"loja": ["Loja", preload("res://scripts/aba_loja.gd")],
	"carreira": ["Carreira", preload("res://scripts/aba_carreira.gd")],
}
const BARRA := 74.0
## Menor tela em que tudo cabe; numa menor (ou com a interface ampliada nas Opções) o lobby encolhe inteiro.
const MINIMO := Vector2(1440, 810)
const MURAL_MAX := 30
## Com tantos personagens, os painéis encolhem e os nomes ficam menores, para tudo caber.
const CHEIO := 4
## Até onde vai o painel da classe (px).
const ESQUERDA := 390.0
const AVISOS_MAX := 3

var cena
var aba := ""
var paginas := {}
var raiz: Control
## Conta nova: só a criação do personagem fica à mão até ele existir.
var criando := false
## Últimas linhas da sala (quem entrou, saiu e o que disseram), para a aba Lobby: [texto, tipo].
var mural: Array = []
var _barra: CanvasLayer
var _topo: Control
var _botoes := {}
var _linha_abas: HBoxContainer
var _lascas: Label
var _gente: Button
var _nomes: Control
var _placas := {}
var _vagas: Array = []
var _avisos: VBoxContainer
var _preto: ColorRect
var _arrasto := 0.0
## Desenhos das teclas que trocam de aba: [tecla, nome no teclado, nome no controle].
var _dicas: Array = []
var _no_controle := false
## Último botão com o foco nesta tela, onde ele estava e há quantos quadros ninguém tem o foco (ver _cuidar_do_foco).
var _em_foco: Control
var _onde := Vector2.INF
var _sem_foco := 0
var _com_teclas := false


func _init() -> void:
	layer = 5


func montar() -> void:
	raiz = Control.new()
	raiz.theme = Tema.criar()
	raiz.gui_input.connect(_mexer_no_palco)
	add_child(raiz)
	_nomes = Control.new()
	_nomes.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_nomes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_nomes)
	_montar_barra()
	get_viewport().size_changed.connect(_caber)
	_caber()
	Rede.sala.recado.connect(_anotar)
	Rede.codigos_prontos.connect(atualizar)
	ir_para("lobby")
	atualizar()


func _caber() -> void:
	var tam := get_viewport().get_visible_rect().size
	var f := minf(1.0, minf(tam.x / MINIMO.x, tam.y / MINIMO.y))
	for c in [raiz, _topo]:
		c.scale = Vector2(f, f)
		c.size = tam / f
	# os menus emprestados seguem o mesmo tamanho e ficam no meio do que sobra embaixo da barra
	cena.menu.scale = Vector2(f, f)
	cena.menu.raiz.size = tam / f
	cena.menu.centro.offset_top = BARRA


# ---------------------------------------------------------------- barra de cima

func _montar_barra() -> void:
	_barra = CanvasLayer.new()
	_barra.layer = 12
	add_child(_barra)
	visibility_changed.connect(func(): _barra.visible = visible)
	_topo = Control.new()
	_topo.theme = Tema.criar()
	_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra.add_child(_topo)
	var fundo := PanelContainer.new()
	var s := Tema.caixa(Color(0.045, 0.036, 0.05, 0.94), Tema.BORDA, 0, 0, Vector2(20, 0))
	s.border_width_bottom = 2
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 12
	fundo.add_theme_stylebox_override("panel", s)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	fundo.custom_minimum_size.y = BARRA
	_topo.add_child(fundo)
	var h := Pecas.linha(8)
	fundo.add_child(h)
	var logo := Pecas.imagem(load("res://assets/marca/logo.png"), Vector2(92, BARRA - 6.0))
	h.add_child(logo)
	h.add_child(_espaco(10))
	h.add_child(_dica("Q", "LB"))
	_linha_abas = Pecas.linha(4)
	h.add_child(_linha_abas)
	for id in ABAS:
		var b := Button.new()
		b.text = ABAS[id][0]
		b.custom_minimum_size = Vector2(118, BARRA - 22.0)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", Tema.fonte(true, 700))
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(ir_para.bind(id))
		_linha_abas.add_child(b)
		_botoes[id] = b
	h.add_child(_dica("E", "RB"))
	h.add_child(_espaco(0, true))
	var chip := Pecas.selo("0", Pecas.DOURADO, 18)
	chip.tooltip_text = "Lascas de Sino: a moeda da Loja, que toda partida rende"
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	_lascas = chip.get_node("Texto")
	h.add_child(chip)
	_gente = _botao_da_barra("gente", "Jogadores na sala", func():
		ir_para("lobby")
		paginas["lobby"].convidar())
	_gente.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_gente.custom_minimum_size.x = 88
	h.add_child(_gente)
	h.add_child(_botao_da_barra("engrenagem", "Opções", _abrir_opcoes))
	h.add_child(_botao_da_barra("sair", "Sair do jogo", _sair_do_jogo))
	_avisos = Pecas.coluna(6)
	_avisos.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_avisos.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_avisos.offset_top = BARRA + 12.0
	_topo.add_child(_avisos)


func _dica(teclado: String, controle: String) -> Control:
	var t := Pecas.tecla(teclado)
	_dicas.append([t.get_child(0), teclado, controle])
	return t


func _espaco(largura: float, estica := false) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = largura
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if estica:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


func _botao_da_barra(desenho: String, dica: String, acao: Callable) -> Button:
	var b := Pecas.botao_chato(Vector2(50, 44), acao)
	b.icon = Pecas.simbolo(desenho)
	b.add_theme_constant_override("icon_max_width", 24)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_color_override("icon_normal_color", Tema.TEXTO)
	b.add_theme_font_size_override("font_size", 18)
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


func _pintar_abas() -> void:
	for id in _botoes:
		var b: Button = _botoes[id]
		var atual: bool = id == aba
		b.disabled = criando and not atual
		b.add_theme_stylebox_override("normal", Tema.caixa(Color(Tema.BRASA, 0.95) if atual else Color(1, 1, 1, 0.05), Tema.BRASA_CLARA if atual else Color(1, 1, 1, 0.06), 1, 5, Vector2(16, 4)))
		b.add_theme_stylebox_override("hover", Tema.caixa(Color(Tema.BRASA, 1.0 if atual else 0.28), Tema.BRASA_CLARA if atual else Tema.BRASA, 1, 5, Vector2(16, 4)))
		b.add_theme_stylebox_override("pressed", Tema.caixa(Color(Tema.BRASA, 0.6), Tema.BRASA_CLARA, 1, 5, Vector2(16, 4)))
		b.add_theme_stylebox_override("disabled", Tema.caixa(Color(1, 1, 1, 0.02), Color(1, 1, 1, 0.04), 1, 5, Vector2(16, 4)))
		for cor in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(cor, Color(0.16, 0.06, 0.02) if atual else Tema.TEXTO)
	# classe liberada que ainda não foi vista: um ponto de brasa na aba
	var novas: bool = not cena.classes_novas().is_empty()
	var ponto := _botoes["classes"].get_node_or_null("Ponto") as Control
	if ponto == null:
		ponto = Panel.new()
		ponto.name = "Ponto"
		ponto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ponto.add_theme_stylebox_override("panel", Tema.caixa(Pecas.VERDE, Color(0.02, 0.1, 0.02), 2, 7, Vector2.ZERO))
		ponto.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		ponto.offset_left = -18.0
		ponto.offset_right = -4.0
		ponto.offset_top = 4.0
		ponto.offset_bottom = 18.0
		_botoes["classes"].add_child(ponto)
	ponto.visible = novas


func ir_para(id: String) -> void:
	if cena.comecando or (criando and id != "personagem"):
		return
	if cena.menu.is_open:
		cena.menu.close()
	if id == aba:
		return
	if aba != "":
		Fx.play("clique", -12.0, 0.06)
		paginas[aba].fechar()
		paginas[aba].visible = false
	aba = ""  # desfazer a prévia redesenha a aba atual, e agora não há nenhuma
	_em_foco = null
	_onde = Vector2.INF
	cena.experimentar({})
	aba = id
	if not paginas.has(id):
		var p: Control = ABAS[id][1].new()
		p.tela = self
		p.cena = cena
		raiz.add_child(p)
		paginas[id] = p
	paginas[id].visible = true
	paginas[id].abrir()
	Movimento.clarear(paginas[id])
	_nomes.visible = id == "lobby"
	_pintar_abas()


## Alguma coisa mudou na sala, na conta ou na partida escolhida.
func atualizar() -> void:
	if raiz == null or aba == "":
		return
	_lascas.text = tr("%d Lascas") % cena.loja.lascas()
	_gente.text = "%d/%d" % [Rede.sala.quantos(), Rede.MAX_CONVIDADOS + 1]
	_por_nomes()
	_pintar_abas()
	paginas[aba].atualizar()


# ---------------------------------------------------------------- nomes em cima das cabeças

func _por_nomes() -> void:
	Pecas.esvaziar(_nomes)
	_placas = {}
	_vagas = []
	var n: int = cena.palco.bonecos.size()
	for id in cena.palco.bonecos:
		var p := _placa(id, n)
		_nomes.add_child(p)
		_placas[id] = p
	if cena.mando() and not Rede.sala.cheia():
		for i in cena.palco.vagas().size():
			var b := Pecas.botao_solto(Vector2(62, 62), func(): paginas["lobby"].convidar())
			b.icon = Pecas.simbolo("mais")
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.tooltip_text = "Convidar amigos"
			b.focus_mode = Control.FOCUS_NONE
			_nomes.add_child(b)
			_vagas.append(b)


func _placa(id: int, quantos: int) -> Control:
	var c: Dictionary = Rede.sala.membros.get(id, {})
	var eu: bool = id == cena.palco.eu
	var cheio := quantos >= CHEIO
	var largura := 158.0 if cheio else 280.0
	var v := Pecas.coluna(0)
	v.custom_minimum_size.x = largura
	v.alignment = BoxContainer.ALIGNMENT_END
	var h := Pecas.linha(5)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	if id == 1 and not Rede.solo():
		var coroa := Pecas.imagem(Pecas.simbolo("coroa"), Vector2(17, 17))
		coroa.modulate = Pecas.DOURADO
		h.add_child(coroa)
	var nome := Pecas.texto(String(c.get("nome", "")), 17 if cheio else 22, Color(1.0, 0.87, 0.62) if eu else Color.WHITE, true, 700)
	nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	Pecas.soltar(nome)
	if nome.get_combined_minimum_size().x > largura - 24.0:
		nome.custom_minimum_size.x = largura - 24.0
		nome.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(nome)
	if String(c.get("titulo", "")) != "" and not cheio:
		var t := Pecas.texto(String(c["titulo"]), 16, Pecas.DOURADO)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		Pecas.soltar(t, 4)
		v.add_child(t)
	if not Rede.solo():
		var pronto := bool(c.get("pronto", false))
		v.add_child(Pecas.selo("ANFITRIÃO", Pecas.DOURADO, 13) if id == 1 else (Pecas.selo("PRONTO", Pecas.VERDE, 13) if pronto else Pecas.selo("SE PREPARANDO", Color(0.95, 0.55, 0.45), 13)))
	return v


## Os nomes seguem as cabeças e os "+" os pedestais vazios.
func _process(_delta: float) -> void:
	if raiz == null:
		return
	_cuidar_do_foco()
	if _no_controle != Game.usando_controle:
		_no_controle = Game.usando_controle
		for d in _dicas:
			d[0].text = d[2] if _no_controle else d[1]
	if not _nomes.visible:
		return
	for id in _placas:
		if cena.palco.bonecos.has(id):
			var p: Control = _placas[id]
			_por_em(p, cena.palco.bonecos[id].topo(), Vector2(0.5, 1.0))
	var vagas: Array = cena.palco.vagas()
	for i in mini(vagas.size(), _vagas.size()):
		_por_em(_vagas[i], vagas[i], Vector2(0.5, 0.5))
		# o painel da classe cobre o pedestal mais à esquerda
		if _placas.size() < CHEIO and _vagas[i].position.x < ESQUERDA:
			_vagas[i].visible = false


func _por_em(c: Control, ponto: Vector3, ancora: Vector2) -> void:
	var onde: Vector2 = cena.palco.na_tela(ponto)
	c.visible = onde != Vector2.INF
	if c.visible:
		var tam := c.get_combined_minimum_size()
		c.size = tam
		c.position = (onde / raiz.scale - tam * ancora).round()


# ---------------------------------------------------------------- mouse no palco

## Arrastar gira o meu personagem. Um clique sem arrastar, na aba Lobby, abre o que é de quem foi clicado.
func _mexer_no_palco(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_arrasto += absf(ev.relative.x)
		cena.palco.girar(ev.relative.x * 0.011)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_arrasto = 0.0
			get_viewport().gui_release_focus()
		elif _arrasto < 6.0 and aba == "lobby":
			var id: int = cena.palco.quem(ev.position * raiz.scale)
			if id == cena.palco.eu:
				ir_para("personagem")
			elif id > 0 and Rede.host():
				_menu_de(id)


func _menu_de(id: int) -> void:
	cena.menu.open(Rede.sala.nome(id), tr("%s, renome %d.") % [tr(Game.OFICIOS[Rede.sala.membros[id]["oficio"]]["nome"]), int(Rede.sala.membros[id]["renome"])], [
		cena._opt("Tirar da sala", true, func(): Rede.sala.remover(id)),
		cena._opt("Voltar", true, Callable()),
	])


# ---------------------------------------------------------------- teclado e controle

func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		_com_teclas = false
	elif ev is InputEventKey or ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.5):
		_com_teclas = true


## Quem navega por teclado ou controle nunca fica sem um botão aceso: refazer uma página apaga o botão, e trocar de
## aba ou fechar um menu tira o foco dele. Volta para o mesmo botão ou, se ele sumiu, para o mais perto dali.
func _cuidar_do_foco() -> void:
	var dono := get_viewport().gui_get_focus_owner()
	if dono != null:
		_sem_foco = 0
		if raiz.is_ancestor_of(dono) and dono.is_visible_in_tree():
			_em_foco = dono
			_onde = dono.get_global_rect().get_center()
		return
	_sem_foco += 1
	# dois quadros de folga: uma página refeita ainda está se arrumando
	if _sem_foco < 3 or not _com_teclas or not visible or aba == "" or cena.menu.is_open or cena.comecando:
		return
	var melhor: Control = _em_foco if is_instance_valid(_em_foco) and _pega_foco(_em_foco) else null
	if melhor == null:
		for c in paginas[aba].find_children("*", "Control", true, false):
			if _pega_foco(c) and (melhor == null or _longe(c) < _longe(melhor)):
				melhor = c
	if melhor != null:
		melhor.grab_focus()


static func _pega_foco(c: Control) -> bool:
	return (c is LineEdit or (c is BaseButton and not c.disabled)) and c.is_inside_tree() and c.is_visible_in_tree() \
		and c.get_focus_mode_with_override() == Control.FOCUS_ALL


func _longe(c: Control) -> float:
	return 0.0 if _onde == Vector2.INF else c.get_global_rect().get_center().distance_to(_onde)


func _abrir_opcoes() -> void:
	if not cena.comecando:
		cena._open_options(func(): pass)


func _unhandled_input(ev: InputEvent) -> void:
	if not visible or cena.comecando or cena.cenas.em_historia() or cena.menu.is_open or cena.menu.just_closed() or not ev.is_pressed() or ev.is_echo():
		return
	var passo := 0
	if ev is InputEventKey:
		passo = -1 if ev.keycode == KEY_Q else (1 if ev.keycode == KEY_E else 0)
	elif ev is InputEventJoypadButton:
		passo = -1 if ev.button_index == JOY_BUTTON_LEFT_SHOULDER else (1 if ev.button_index == JOY_BUTTON_RIGHT_SHOULDER else 0)
	if passo != 0:
		var ids: Array = ABAS.keys()
		ir_para(ids[posmod(ids.find(aba) + passo, ids.size())])
	elif paginas[aba].tecla(ev):
		pass
	elif ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_START:
		_abrir_opcoes()
	elif ev.is_action_pressed("ui_cancel"):
		if aba == "lobby" or criando:
			_sair_do_jogo()
		else:
			ir_para("lobby")
	else:
		return
	get_viewport().set_input_as_handled()


func _sair_do_jogo() -> void:
	if cena.comecando:
		return
	cena.menu.open("Sair do jogo?", "Tudo o que é da conta já está salvo.", [
		cena._opt("Ficar", true, Callable()),
		cena._opt("Sair do jogo", true, get_tree().quit),
	])


# ---------------------------------------------------------------- avisos

func toast(t: String) -> void:
	_avisar(t, 3.6)


func show_message(t: String, dur: float = 5.0) -> void:
	_avisar(t, maxf(dur, 5.0))


## A partida chama isto quando as teclas mudam; aqui não há ajuda na tela.
func atualizar_ajuda() -> void:
	pass


func _avisar(t: String, dur: float) -> void:
	if not is_inside_tree():
		return
	var p := PanelContainer.new()
	var s := Tema.caixa(Color(0.07, 0.055, 0.07, 0.95), Tema.BRASA, 0, 6, Vector2(18, 9))
	s.border_width_left = 5
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 8
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := Pecas.texto(t, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if l.get_combined_minimum_size().x > 640.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 640.0
	p.add_child(l)
	_avisos.add_child(p)
	if _avisos.get_child_count() > AVISOS_MAX:
		var velho := _avisos.get_child(0)
		_avisos.remove_child(velho)
		velho.queue_free()
	Movimento.entrar(p)
	await get_tree().create_timer(dur, true, false, true).timeout
	if is_instance_valid(p):
		Movimento.sair(p, p.queue_free, 0.35)


## Uma linha para o mural da sala. Nas outras abas, onde ele não aparece, ela vira aviso.
func _anotar(texto: String, tipo: String) -> void:
	mural.append([texto, tipo])
	if mural.size() > MURAL_MAX:
		mural.pop_front()
	if aba != "lobby" and tipo != "pronto":
		toast(texto)
	match tipo:
		"entrou":
			Fx.play("bau", -8.0, 0.0)
		"pronto":
			Fx.play("clique", -6.0, 0.0)
		"fala":
			Fx.play("clique", -14.0, 0.1)
	if paginas.has("lobby"):
		paginas["lobby"].mostrar_mural()


# ---------------------------------------------------------------- começo e criação

## Escurece a tela inteira antes da troca para a partida.
func apagar() -> void:
	_preto = ColorRect.new()
	_preto.color = Color.BLACK
	_preto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_barra.add_child(_preto)
	if not Movimento.ligado():
		return
	_preto.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_preto, "modulate:a", 1.0, 0.45)
	await t.finished


## Conta nova: cria o personagem, escolhe a classe e só então o lobby inteiro se abre.
func criar_personagem() -> void:
	criando = true
	ir_para("personagem")


func personagem_criado() -> void:
	criando = false
	ir_para("classes")
	show_message(tr("Boas-vindas a Vaurel, %s! Agora escolha a sua classe.") % cena.lobby.nome_da_conta())
