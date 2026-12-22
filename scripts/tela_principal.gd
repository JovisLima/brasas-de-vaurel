## Tela principal: a primeira coisa que aparece. O personagem fica no centro, em 3D, com o mascote,
## e a câmera gira devagar em volta dele. À esquerda, o logotipo e quatro caminhos: Jogar, Personagem,
## Coop e Opções. Cada um abre a sua página na mesma coluna (Esc ou "Voltar" retorna). À direita, um
## cartão curto da conta e, hospedando, quem está na sala (que também aparece em 3D ao lado).
## As telas de dentro (loja, conquistas, bestiário...) são os menus que já existem; ao fechar, a
## tela volta na mesma página e no mesmo botão.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Util = preload("res://scripts/util.gd")
const CriacaoScript = preload("res://scripts/criacao_personagem.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Movimento = preload("res://scripts/movimento.gd")
const LARGURA := 380.0

## Onde o personagem posa (em frente ao Sino-Brasa, de frente para a câmera).
const PALCO := Vector3(0, 0, 8.5)
const LADOS := [Vector3(-1.9, 0, 0.6), Vector3(1.9, 0, 0.6), Vector3(-3.6, 0, 1.5), Vector3(3.6, 0, 1.5), Vector3(0, 0, -1.6)]

var _codigo_label: Label
var main
## A tela está valendo (antes de começar uma temporada). Some enquanto um menu está aberto.
var ativo := false
var raiz: Control
var modos: VBoxContainer
var conta: Label
var sala: Label
var sala_painel: PanelContainer
var logo: TextureRect
var dica: Label
## Página aberta: "" (os quatro caminhos), "jogar", "personagem" ou "coop".
var pagina := ""
var _botoes: Array[Button] = []
## Botão que estava com o foco em cada página, para voltar a ele.
var _foco := {}
var botao_dif: Button
var _giro := 0.0
## Tela de criação de personagem (aparece no lugar desta quando a conta ainda não tem personagem).
var criacao


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	raiz = Control.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.theme = Tema.criar()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	# degradê que se apaga para a direita, para a coluna ler bem sobre o mundo
	var sombra := TextureRect.new()
	var gs := Gradient.new()
	gs.set_color(0, Color(0.04, 0.03, 0.05, 0.82))
	gs.set_color(1, Color(0.04, 0.03, 0.05, 0.0))
	gs.add_point(0.55, Color(0.04, 0.03, 0.05, 0.58))
	var gt := GradientTexture2D.new()
	gt.gradient = gs
	gt.width = 256
	gt.height = 4
	sombra.texture = gt
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	sombra.offset_right = 600.0
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(sombra)
	# coluna da esquerda: logotipo e a página aberta
	var coluna := VBoxContainer.new()
	coluna.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	coluna.offset_left = 44.0
	coluna.offset_right = 44.0 + LARGURA
	coluna.offset_top = 22.0
	coluna.offset_bottom = -16.0
	coluna.add_theme_constant_override("separation", 12)
	coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(coluna)
	logo = TextureRect.new()
	logo.texture = load("res://assets/marca/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coluna.add_child(logo)
	modos = VBoxContainer.new()
	modos.add_theme_constant_override("separation", 7)
	coluna.add_child(modos)
	raiz.resized.connect(_ajustar_logo)
	_ajustar_logo()
	# conta e sala do coop (canto de cima à direita)
	var direita := VBoxContainer.new()
	direita.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	direita.offset_left = -330.0
	direita.offset_right = -28.0
	direita.offset_top = 24.0
	direita.add_theme_constant_override("separation", 12)
	direita.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(direita)
	conta = _cartao(direita, Tema.BORDA)
	sala = _cartao(direita, Tema.BRASA)
	sala_painel = sala.get_parent()
	dica = Label.new()
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dica.offset_top = -30.0
	dica.offset_bottom = -8.0
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	dica.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	dica.add_theme_constant_override("outline_size", 4)
	dica.add_theme_font_size_override("font_size", 14)
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(dica)
	visible = false
	criacao = CriacaoScript.new()
	criacao.main = main
	criacao.tela = self
	add_child(criacao)


func _cartao(pai: Control, borda: Color) -> Label:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Tema.caixa(Tema.FUNDO_HUD, borda, 2, 10, Vector2(16, 12)))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(p)
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	return l


## O logotipo encolhe em telas baixas (ou com o texto grande nas Opções) para a página caber.
func _ajustar_logo() -> void:
	logo.custom_minimum_size = Vector2(LARGURA, clampf(raiz.size.y * 0.32, 96.0, 300.0))


# ---------------------------------------------------------------- abrir e fechar

func mostrar() -> void:
	ativo = true
	main.hud.visible = false
	main.camera_palco = true
	# sem personagem ainda: primeiro a criação (o convidado conectado já passou por aqui)
	if not VJ.tem_personagem() and not Rede.cliente():
		visible = false
		criacao.abrir(false)
		return
	if not visible:
		Movimento.clarear(raiz)
	visible = true
	if not Rede.cliente():
		main.player.oficio = main.ProgressaoScript.oficio_escolhido()
		main.progressao.carregar(main.player)
	_posar()
	_montar_modos()
	atualizar()


func esconder() -> void:
	_guardar_foco()
	visible = false


## Saiu da tela principal de vez (a temporada vai começar).
func sair() -> void:
	ativo = false
	visible = false
	criacao.fechar()
	main.camera_palco = false
	for r in main.remotos.values():
		if is_instance_valid(r):
			r.remove_meta("palco")
			if r.nome_placa != null:
				r.nome_placa.visible = true


func _posar() -> void:
	var p = main.player
	p.global_position = PALCO + Vector3(0, 0.3, 0)
	p.velocity = Vector3.ZERO
	p.facing = Vector3(0, 0, 1)
	p.visual.rotation.y = Util.yaw_for(p.facing)


## Botão da coluna. `lado` é um texto curto e apagado na ponta direita (nível, quantos já tem...).
func _botao(texto: String, acao: Callable, destaque := false, lado := "", pai: Control = null) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(0, 58 if destaque else 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if destaque:
		b.add_theme_font_override("font", Tema.fonte(true, 700))
		b.add_theme_font_size_override("font_size", 23)
	if lado != "":
		var l := Label.new()
		l.text = lado
		l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		l.offset_right = -28.0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(l)
	b.pressed.connect(func():
		Fx.play("clique", -10.0, 0.05)
		acao.call())
	(modos if pai == null else pai).add_child(b)
	_botoes.append(b)
	return b


func _rotulo(texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Tema.fonte(true, 700))
	l.add_theme_color_override("font_color", Tema.BRASA)
	l.add_theme_font_size_override("font_size", 16)
	modos.add_child(l)


func _guardar_foco() -> void:
	for i in _botoes.size():
		if is_instance_valid(_botoes[i]) and _botoes[i].has_focus():
			_foco[pagina] = i


## Troca a página da coluna ("" volta aos quatro caminhos).
func abrir_pagina(qual: String) -> void:
	_guardar_foco()
	pagina = qual
	_montar_modos()
	atualizar()
	Movimento.clarear(modos, 0.0, 0.16)


func _montar_modos() -> void:
	for c in modos.get_children():
		modos.remove_child(c)
		c.queue_free()
	_botoes.clear()
	botao_dif = null
	_codigo_label = null
	match pagina:
		"jogar":
			_pagina_jogar()
		"personagem":
			_pagina_personagem()
		"coop":
			_pagina_coop()
		_:
			_pagina_inicio()
	if pagina != "":
		_botao("‹  Voltar", abrir_pagina.bind(""))
	dica.text = "Setas ou mouse para escolher  ·  Enter confirma" + ("  ·  Esc volta" if pagina != "" else "")
	var i := int(_foco.get(pagina, 0))
	if i < _botoes.size() and not _botoes[i].disabled:
		_botoes[i].call_deferred("grab_focus")
	else:
		_botoes[0].call_deferred("grab_focus")


func _pagina_inicio() -> void:
	var of_id: String = main.ProgressaoScript.oficio_escolhido()
	var salvo = Save.load_season() if Save.has_season() and not Rede.host() else null
	_botao("Jogar", abrir_pagina.bind("jogar"), true, ("continuar o dia %d" % int(salvo.get("dia", 1))) if salvo is Dictionary else "")
	_botao("Personagem", abrir_pagina.bind("personagem"), true, "%s  ·  nível %d" % [Game.OFICIOS[of_id]["nome"], main.ProgressaoScript.nivel(of_id)])
	_botao("Coop", abrir_pagina.bind("coop"), true, "sala aberta" if Rede.host() else "até 6 jogadores")
	_botao("Opções", _aba.bind("opcoes"), true)
	_botao("Sair do jogo", get_tree().quit)


func _pagina_jogar() -> void:
	_rotulo("JOGAR")
	if Rede.host():
		_botoes_da_sala()
		return
	if Save.has_season():
		var data = Save.load_season()
		if data is Dictionary:
			var of_name: String = Game.OFICIOS.get(data.get("oficio", ""), {"nome": "?"})["nome"]
			var quando := ""
			if bool(data.get("meio", false)):
				quando = ", noite" if bool(data.get("noite", false)) else ", de onde parou"
			_botao("Continuar", _sair_e.bind(main._apply_save.bind(data)), true, "dia %d%s  ·  %s" % [int(data.get("dia", 1)), quando, of_name])
	_botao("Nova temporada", _sair_e.bind(main._new_season), _botoes.is_empty())
	botao_dif = _botao("", _ciclar_dificuldade)
	_botao("Desafio da Semana", _menu.bind(main._open_desafio.bind(main._open_title)), false, main.DesafioScript.semana_atual())


func _pagina_personagem() -> void:
	_rotulo("PERSONAGEM")
	var of_id: String = main.ProgressaoScript.oficio_escolhido()
	var nivel: int = main.ProgressaoScript.nivel(of_id)
	var xp: Vector2i = main.ProgressaoScript.barra(main.ProgressaoScript.xp_de(of_id))
	_botao(Game.OFICIOS[of_id]["nome"], _menu.bind(main.progressao.abrir_escolha.bind(main._open_title)), true, "nível %d%s  ›" % [nivel, ("  (%d/%d XP)" % [xp.x, xp.y]) if xp.y > 0 else ""])
	var livres: int = main.ProgressaoScript.pontos_do_nivel(nivel) - main.ProgressaoScript.gastos(main.ProgressaoScript.arvore_de(of_id))
	_botao("Árvore de habilidades", _menu.bind(main.progressao.abrir_arvore.bind(main._open_title)), false, ("%d ponto%s livre%s" % [livres, "" if livres == 1 else "s", "" if livres == 1 else "s"]) if livres > 0 else "")
	_botao("Editar corpo, cabelo e classe", abrir_criacao)
	_botao("Roupa, capa e pintura", _aba.bind("aparencia"))
	_rotulo("SUA CONTA")
	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 7)
	grade.add_theme_constant_override("v_separation", 7)
	modos.add_child(grade)
	_botao("Mascotes", _aba.bind("mascote"), false, "%d/%d" % [main.mascotes.donos().size(), main.mascotes.MASCOTES.size()], grade)
	_botao("Loja", _aba.bind("loja"), false, "", grade)
	_botao("Conquistas", _aba.bind("conquistas"), false, "%d/%d" % [main.conquistas.ganhas().size(), main.conquistas.LISTA.size()], grade)
	_botao("Bestiário", _aba.bind("bestiario"), false, "%d/%d" % [main.bestiario.liberadas(), main.bestiario.PAGINAS.size()], grade)
	_botao("Renome", _aba.bind("memorias"), false, str(Save.renome()), grade)
	var diario := _botao("Diário", _aba.bind("diario"), false, "", grade)
	diario.disabled = not main.diario.tem_ultimo()
	diario.tooltip_text = "Ainda não há diário: termine uma temporada." if diario.disabled else ""


func _pagina_coop() -> void:
	if Rede.host():
		_rotulo("SALA ABERTA")
		_codigo_label = Label.new()
		_codigo_label.text = Rede.texto_codigos()
		_codigo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		modos.add_child(_codigo_label)
		_botoes_da_sala()
		_botao("Fechar a sala", func():
			Rede.sair()
			mostrar())
		return
	_rotulo("COOP")
	_botao("Hospedar uma sala", _hospedar, true)
	_botao("Entrar numa sala", _menu.bind(main._pedir_ip), true)
	_botao("Seu nome", _menu.bind(main._pedir_nome), false, main.lobby.nome_da_conta())


func _botoes_da_sala() -> void:
	_botao("Começar com a sala", _sair_e.bind(main._new_season), true)
	_botao("Começar o Desafio da Semana", _sair_e.bind(main._comecar_desafio))


func _texto_dificuldade() -> String:
	var d: Dictionary = Game.DIFICULDADES[main.dificuldade]
	return "Dificuldade: %s  ›" % d["nome"]


func _ciclar_dificuldade() -> void:
	var ids: Array = Game.DIFICULDADES.keys()
	var i := ids.find(main.dificuldade)
	for k in ids.size():
		i = (i + 1) % ids.size()
		if main.dificuldade_liberada(ids[i]):
			break
	main.dificuldade = ids[i]
	Save.account["dificuldade"] = main.dificuldade
	Save.save_account()
	atualizar()


func _hospedar() -> void:
	var err := Rede.hospedar()
	if err != OK:
		_menu(func(): main.menu.open("Não deu para hospedar", "A porta %d já está em uso ou foi bloqueada (erro %d)." % [Rede.PORTA, err], [main._opt("Voltar", true, main._open_title)], false))
		return
	Rede.abrir_porta()
	if not Rede.codigos_prontos.is_connected(_codigos_prontos):
		Rede.codigos_prontos.connect(_codigos_prontos)
	pagina = "coop"
	_foco.erase("coop")
	mostrar()


## O roteador respondeu: mostra o código da internet na sala aberta.
func _codigos_prontos() -> void:
	if is_instance_valid(_codigo_label):
		_codigo_label.text = Rede.texto_codigos()


func _sair_e(acao: Callable) -> void:
	sair()
	main.hud.visible = true
	acao.call()


func abrir_criacao() -> void:
	visible = false
	criacao.abrir(true)


## Abre um menu que já existe por cima; quando ele fecha, a tela volta (ver _process).
func _menu(acao: Callable) -> void:
	esconder()
	acao.call()


func _aba(qual: String) -> void:
	match qual:
		"mascote":
			_menu(main._open_mascotes.bind(main._open_title))
		"loja":
			_menu(main.loja.abrir.bind(main._open_title))
		"aparencia":
			_menu(main._open_espelho)
		"conquistas":
			_menu(main.conquistas.abrir.bind(main._open_title))
		"bestiario":
			_menu(main.bestiario.abrir.bind(main._open_title))
		"diario":
			_menu(main.diario.abrir.bind(main._open_title))
		"memorias":
			_menu(main._open_memories.bind(main._open_title))
		"opcoes":
			_menu(main._open_options.bind(main._open_title))


# ---------------------------------------------------------------- textos

func atualizar() -> void:
	if botao_dif != null and is_instance_valid(botao_dif):
		botao_dif.text = _texto_dificuldade()
	var titulo: String = main.conquistas.titulo_ativo()
	var nome: String = main.lobby.nome_da_conta()
	var linhas: Array = [
		"%s%s" % [nome, ("  «%s»" % titulo) if titulo != "" else ""],
		"%s  ·  renome %d" % [Save.titulo_renome(), Save.renome()],
		"Lascas de Sino: %d" % main.loja.lascas(),
	]
	conta.text = "\n".join(linhas)
	sala_painel.visible = Rede.host()
	if Rede.host():
		var nomes: Array = ["%s (você)" % nome]
		for r in main.remotos.values():
			if is_instance_valid(r):
				nomes.append(String(r.nome_lobby) if String(r.nome_lobby) != "" else "Convidado")
		sala.text = "Sala (%d de 6)\n%s\n\n%s" % [nomes.size(), "\n".join(nomes.map(func(n): return "• " + n)), main._texto_ips()]


func _process(delta: float) -> void:
	if not ativo:
		return
	if criacao.visible:
		return
	# um menu por cima (loja, conquistas...) fechou: a tela volta
	if not visible and not main.menu.is_open:
		mostrar()
		return
	if not visible:
		return
	_giro += delta
	# o logotipo respira como uma brasa
	var brilho := 1.0 + 0.05 * sin(_giro * 1.7)
	logo.self_modulate = Color(brilho, brilho, brilho)
	if fmod(_giro, 1.0) < delta:
		atualizar()
	# quem entrou na sala posa ao lado
	var i := 0
	for r in main.remotos.values():
		if not is_instance_valid(r):
			continue
		r.set_meta("palco", PALCO + LADOS[i % LADOS.size()])
		if r.nome_placa != null:
			r.nome_placa.visible = false
		i += 1


func _unhandled_input(event: InputEvent) -> void:
	if ativo and visible and pagina != "" and event.is_action_pressed("ui_cancel") and not main.menu.just_closed():
		get_viewport().set_input_as_handled()
		Fx.play("clique", -12.0, 0.05)
		abrir_pagina("")
