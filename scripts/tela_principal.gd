## Tela principal: a primeira coisa que aparece. O personagem fica no centro, em 3D, com o mascote,
## e a câmera gira devagar em volta dele. À esquerda, os modos de jogo; à direita, a conta;
## embaixo, as abas (mascote, loja, aparência, conquistas, bestiário, diário, renome, opções).
## O personagem (ofício, com nível e árvore de habilidades) se escolhe aqui, antes da temporada.
## Hospedando, os jogadores que entram aparecem em 3D ao lado e na lista da sala.
## As abas usam os menus que já existem; ao fechar, a tela volta.
extends CanvasLayer

const Tema = preload("res://scripts/tema.gd")
const Util = preload("res://scripts/util.gd")
const CriacaoScript = preload("res://scripts/criacao_personagem.gd")
const VJ = preload("res://scripts/visual_jogador.gd")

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
var dica: Label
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
	# vinheta nas bordas para o texto ler bem sobre o mundo
	# degradê que se apaga para a direita (antes: uma faixa escura reta cobrindo meia cena)
	var sombra := TextureRect.new()
	var gs := Gradient.new()
	gs.set_color(0, Color(0.04, 0.03, 0.05, 0.72))
	gs.set_color(1, Color(0.04, 0.03, 0.05, 0.0))
	gs.add_point(0.55, Color(0.04, 0.03, 0.05, 0.5))
	var gt := GradientTexture2D.new()
	gt.gradient = gs
	gt.width = 256
	gt.height = 4
	sombra.texture = gt
	sombra.stretch_mode = TextureRect.STRETCH_SCALE
	sombra.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sombra.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	sombra.custom_minimum_size = Vector2(520, 0)
	sombra.offset_right = 520.0
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(sombra)
	# título
	var titulo := Label.new()
	titulo.text = "Brasas de Vaurel"
	titulo.add_theme_font_size_override("font_size", 54)
	titulo.add_theme_color_override("font_color", Tema.BRASA_CLARA)
	titulo.add_theme_color_override("font_shadow_color", Color(0.5, 0.15, 0.03, 0.8))
	titulo.add_theme_constant_override("shadow_offset_y", 3)
	titulo.position = Vector2(36, 26)
	raiz.add_child(titulo)
	var sub := Label.new()
	sub.text = "Proteja o Sino-Brasa por 20 noites."
	sub.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	sub.position = Vector2(40, 96)
	raiz.add_child(sub)
	# modos (coluna da esquerda)
	modos = VBoxContainer.new()
	modos.position = Vector2(36, 140)
	modos.custom_minimum_size = Vector2(350, 0)
	modos.add_theme_constant_override("separation", 8)
	raiz.add_child(modos)
	# conta (canto de cima à direita)
	var painel_conta := PanelContainer.new()
	painel_conta.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	painel_conta.position = Vector2(-360, 24)
	painel_conta.custom_minimum_size = Vector2(330, 0)
	painel_conta.add_theme_stylebox_override("panel", Tema.caixa(Tema.FUNDO_HUD, Tema.BORDA, 2, 10, Vector2(16, 12)))
	raiz.add_child(painel_conta)
	conta = Label.new()
	conta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	painel_conta.add_child(conta)
	# sala do coop (embaixo da conta, só hospedando)
	sala_painel = PanelContainer.new()
	sala_painel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sala_painel.position = Vector2(-360, 250)
	sala_painel.custom_minimum_size = Vector2(330, 0)
	sala_painel.add_theme_stylebox_override("panel", Tema.caixa(Tema.FUNDO_HUD, Tema.BRASA, 2, 10, Vector2(16, 12)))
	raiz.add_child(sala_painel)
	sala = Label.new()
	sala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sala_painel.add_child(sala)
	# abas (faixa de baixo)
	var abas := HBoxContainer.new()
	abas.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	abas.position = Vector2(-540, -78)
	abas.custom_minimum_size = Vector2(1080, 52)
	abas.alignment = BoxContainer.ALIGNMENT_CENTER
	abas.add_theme_constant_override("separation", 6)
	raiz.add_child(abas)
	for a in [["Mascote", "mascote"], ["Loja", "loja"], ["Aparência", "aparencia"], ["Conquistas", "conquistas"], ["Bestiário", "bestiario"], ["Diário", "diario"], ["Renome", "memorias"], ["Opções", "opcoes"]]:
		var b := Button.new()
		b.text = a[0]
		b.custom_minimum_size = Vector2(122, 46)
		b.pressed.connect(_aba.bind(a[1]))
		abas.add_child(b)
	dica = Label.new()
	dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	dica.position = Vector2(-300, -22)
	dica.custom_minimum_size = Vector2(600, 0)
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_color_override("font_color", Tema.TEXTO_APAGADO)
	dica.add_theme_font_size_override("font_size", 14)
	dica.text = "Setas ou mouse para escolher  ·  Enter confirma"
	raiz.add_child(dica)
	visible = false
	criacao = CriacaoScript.new()
	criacao.main = main
	criacao.tela = self
	add_child(criacao)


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
	visible = true
	if not Rede.cliente():
		main.player.oficio = main.ProgressaoScript.oficio_escolhido()
		main.progressao.carregar(main.player)
	_posar()
	_montar_modos()
	atualizar()


func esconder() -> void:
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


func _botao(texto: String, acao: Callable, destaque := false) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(350, 50 if destaque else 42)
	if destaque:
		b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(func():
		Fx.play("clique", -10.0, 0.05)
		acao.call())
	modos.add_child(b)
	return b


func _rotulo(texto: String) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", Tema.BRASA)
	l.add_theme_font_size_override("font_size", 15)
	modos.add_child(l)


func _montar_modos() -> void:
	for c in modos.get_children():
		c.queue_free()
	var primeiro: Button = null
	_rotulo("PERSONAGEM")
	var of_id: String = main.ProgressaoScript.oficio_escolhido()
	var b_xp: Vector2i = main.ProgressaoScript.barra(main.ProgressaoScript.xp_de(of_id))
	_botao("%s  ·  nível %d%s  ›" % [Game.OFICIOS[of_id]["nome"], main.ProgressaoScript.nivel(of_id), ("  (%d/%d XP)" % [b_xp.x, b_xp.y]) if b_xp.y > 0 else ""], _menu.bind(main.progressao.abrir_escolha.bind(main._open_title)))
	var livres: int = main.ProgressaoScript.pontos_do_nivel(main.ProgressaoScript.nivel(of_id)) - main.ProgressaoScript.gastos(main.ProgressaoScript.arvore_de(of_id))
	_botao("Editar personagem (corpo, cabelo, classe)", abrir_criacao)
	_botao("Árvore de habilidades%s" % ("  ·  %d ponto%s livre%s" % [livres, "" if livres == 1 else "s", "" if livres == 1 else "s"] if livres > 0 else ""), _menu.bind(main.progressao.abrir_arvore.bind(main._open_title)))
	if Rede.host():
		_rotulo("SALA ABERTA")
		_codigo_label = Label.new()
		_codigo_label.text = Rede.texto_codigos()
		_codigo_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_codigo_label.custom_minimum_size = Vector2(300, 0)
		_codigo_label.add_theme_font_size_override("font_size", 15)
		modos.add_child(_codigo_label)
		primeiro = _botao("Começar temporada com a sala", _sair_e.bind(main._new_season), true)
		_botao("Começar o Desafio da Semana", _sair_e.bind(main._comecar_desafio))
		_botao("Fechar a sala", func():
			Rede.sair()
			mostrar())
	else:
		_rotulo("JOGAR")
		if Save.has_season():
			var data = Save.load_season()
			if data is Dictionary:
				var of_name: String = Game.OFICIOS.get(data.get("oficio", ""), {"nome": "?"})["nome"]
				var quando := ""
				if bool(data.get("meio", false)):
					quando = ", noite" if bool(data.get("noite", false)) else ", de onde parou"
				primeiro = _botao("Continuar (dia %d%s, %s)" % [int(data.get("dia", 1)), quando, of_name], _sair_e.bind(main._apply_save.bind(data)), true)
		var nova := _botao("Nova temporada", _sair_e.bind(main._new_season), primeiro == null)
		if primeiro == null:
			primeiro = nova
		botao_dif = _botao("", _ciclar_dificuldade)
		_botao("Desafio da Semana (%s)" % main.DesafioScript.semana_atual(), _menu.bind(main._open_desafio.bind(main._open_title)))
		_rotulo("COOP")
		_botao("Hospedar uma sala", _hospedar)
		_botao("Entrar numa sala", _menu.bind(main._pedir_ip))
		_botao("Seu nome: %s" % main.lobby.nome_da_conta(), _menu.bind(main._pedir_nome))
	_botao("Sair do jogo", get_tree().quit)
	if primeiro != null:
		primeiro.call_deferred("grab_focus")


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
	Fx.play("clique", -10.0, 0.05)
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
			if main.diario.tem_ultimo():
				_menu(main.diario.abrir.bind(main._open_title))
			else:
				main.hud.toast("Ainda não há diário: termine uma temporada.")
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
	var masc: String = main.mascotes.ativo()
	var masc_nome: String = String(main.mascotes.MASCOTES[masc]["nome"]) if masc != "" else "nenhum"
	var linhas: Array = [
		"%s%s" % [nome, ("  «%s»" % titulo) if titulo != "" else ""],
		"Renome: %s" % Save.titulo_renome(),
		"Renome %d  ·  Lascas de Sino: %d" % [Save.renome(), main.loja.lascas()],
		"Conquistas: %d de %d" % [main.conquistas.ganhas().size(), main.conquistas.LISTA.size()],
		"Mascote: %s" % masc_nome,
		"Modo Sem Fim: recorde %d noites" % int(Save.account.get("recorde_sem_fim", 0)) if int(Save.account.get("recorde_sem_fim", 0)) > 0 else "Modo Sem Fim: abre depois de vencer",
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
