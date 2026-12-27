## A aba Lobby: a classe e o que falta para as próximas (esquerda), os amigos (direita, em cima), a partida com o botão
## JOGAR (direita, embaixo), a conversa da sala e os gestos (embaixo).
extends "res://scripts/aba.gd"

const BotaoJogar = preload("res://scripts/botao_jogar.gd")
const EscolhaPartida = preload("res://scripts/escolha_partida.gd")
const Gestos = preload("res://scripts/gestos_lobby.gd")
const ProgressaoScript = preload("res://scripts/progressao.gd")

const LARGURA := 340.0
const LARGURA_JOGAR := 380.0
const LINHAS_MURAL := 6
const COR_MURAL := {"entrou": Color(0.6, 1.0, 0.6), "saiu": Color(0.95, 0.6, 0.5), "pronto": Color(0.75, 0.95, 0.75), "fala": Tema.TEXTO, "aviso": Tema.BRASA_CLARA}

var _classe: VBoxContainer
var _sala: VBoxContainer
var _partida: VBoxContainer
var _jogar: Button
var _situacao: Label
var _mural: VBoxContainer
var _fala: LineEdit
var _conversa: VBoxContainer
var _convite: PanelContainer
var _escolher: Control


func montar() -> void:
	_classe = canto(0.0, 0.0, LARGURA, 10)[1]
	_sala = canto(1.0, 0.0, LARGURA, 8)[1]
	var baixo := Pecas.coluna(8)
	prender(baixo, 1.0, 1.0, LARGURA_JOGAR)
	add_child(baixo)
	var p := Pecas.painel(Vector2(14, 12), 8)
	_partida = p[1]
	baixo.add_child(p[0])
	_jogar = BotaoJogar.new()
	_jogar.pressed.connect(_apertou_jogar)
	baixo.add_child(_jogar)
	_situacao = Pecas.texto("", 16, Tema.TEXTO_SUAVE)
	_situacao.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_situacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_situacao.custom_minimum_size.y = 24
	Pecas.soltar(_situacao)
	baixo.add_child(_situacao)
	_montar_conversa()
	_montar_gestos()
	_escolher = EscolhaPartida.new()
	_escolher.cena = cena
	_escolher.visible = false
	add_child(_escolher)
	cena.vizinhos.mudou.connect(func(): if visible: _mostrar_sala())
	cena.vizinhos.convidado.connect(_convidado_por)


func abrir() -> void:
	cena.palco.focar("")
	atualizar()
	mostrar_mural()
	_jogar.grab_focus.call_deferred()
	_ver_area_de_transferencia()


func fechar() -> void:
	_escolher.visible = false


func atualizar() -> void:
	_mostrar_classe()
	_mostrar_sala()
	_mostrar_partida()
	_mostrar_jogar()
	_conversa.get_parent().visible = not Rede.solo()
	if not Rede.solo() and is_instance_valid(_convite):
		_convite.queue_free()  # já está numa sala: o convite que sobrou na tela não vale mais
	if _escolher.visible:
		_escolher.mostrar()


func tecla(ev: InputEvent) -> bool:
	if _escolher.visible:
		if ev.is_action_pressed("ui_cancel"):
			_escolher.visible = false
			_jogar.grab_focus()
			return true
		return false
	if ev is InputEventKey:
		if ev.keycode >= KEY_1 and ev.keycode < KEY_1 + Gestos.LISTA.size():
			_acenar(ev.keycode - KEY_1)
			return true
		if ev.keycode == KEY_T and not Rede.solo():
			_fala.grab_focus()
			return true
	return false


## Só refaz um painel quando o que ele mostra mudou: refazer tira o foco e o destaque do mouse.
var _antes := {}

func _igual(qual: String, estado: Array) -> bool:
	var c := var_to_str(estado)
	if _antes.get(qual, "") == c:
		return true
	_antes[qual] = c
	return false


# ---------------------------------------------------------------- a classe e as próximas

func _mostrar_classe() -> void:
	var of: String = cena.meu_cartao()["oficio"]
	var renome := Save.renome()
	var cheio: bool = cena.palco.bonecos.size() >= tela.CHEIO
	var nv := int(cena.entrada()["nivel"])
	if _igual("classe", [of, renome, cheio, nv, Classes.feitos(), cena.classes_novas(), Game.settings.get("tudo_liberado", false)]):
		return
	Pecas.esvaziar(_classe)
	var d: Dictionary = Game.OFICIOS[of]
	var h := Pecas.linha(12)
	h.add_child(Pecas.emblema(of, 60 if cheio else 80))
	var v := Pecas.coluna(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(Pecas.texto(d["nome"], 23 if cheio else 25, Color(d["cor"]).lerp(Color.WHITE, 0.45), true, 700))
	if not cheio:
		v.add_child(Pecas.texto(d["papel"], 17, Tema.TEXTO_SUAVE))
	v.add_child(Pecas.texto(tr("Nível %d") % nv, 17, Tema.BRASA_CLARA))
	h.add_child(v)
	_classe.add_child(h)
	if cheio:
		# os personagens precisam deste lado da tela
		h.add_child(_botao_de_canto("trocar", "Trocar de classe", tela.ir_para.bind("classes")))
		return
	_classe.add_child(Pecas.botao("Trocar de classe", tela.ir_para.bind("classes"), Vector2(0, 40), 17))
	var b := ProgressaoScript.barra_renome()
	var r := Pecas.linha(8)
	r.add_child(Pecas.texto(tr("Renome %d") % renome, 18, Pecas.DOURADO, true, 700))
	var t := Pecas.texto(Save.titulo_renome(), 16, Tema.TEXTO_SUAVE)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(t)
	_classe.add_child(r)
	_classe.add_child(Pecas.barra(b.x, b.y, Pecas.DOURADO, 9.0))
	var faltam: Array = Classes.ordem().filter(func(id): return not Save.is_unlocked(id))
	if faltam.is_empty():
		return
	faltam.sort_custom(func(x, y): return _andamento(x) > _andamento(y))
	_classe.add_child(Pecas.secao("Próximas classes"))
	for id in faltam.slice(0, 3):
		_classe.add_child(_objetivo(id))


## Botão quadrado, só com o desenho, na ponta de uma linha.
func _botao_de_canto(desenho: String, dica: String, acao: Callable) -> Button:
	var b := Pecas.botao_chato(Vector2(42, 38), acao)
	b.icon = Pecas.simbolo(desenho)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_constant_override("icon_max_width", 20)
	b.tooltip_text = dica
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return b


static func _andamento(id: String) -> float:
	var p := Classes.progresso(id)
	return float(p.x) / maxf(1.0, p.y)


func _objetivo(id: String) -> Control:
	var h := Pecas.linha(10)
	h.add_child(Pecas.emblema(id, 46, true))
	var v := Pecas.coluna(1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var topo := Pecas.linha(6)
	topo.add_child(Pecas.texto(Game.OFICIOS[id]["nome"], 16, Tema.TEXTO, true, 600))
	var quanto := Pecas.texto("%d/%d" % [Classes.progresso(id).x, Classes.progresso(id).y], 15, Tema.BRASA_CLARA)
	quanto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quanto.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	topo.add_child(quanto)
	v.add_child(topo)
	v.add_child(Pecas.paragrafo(Classes.OBJETIVOS[id]["texto"], 15, Tema.TEXTO_SUAVE))
	v.add_child(Pecas.barra(Classes.progresso(id).x, Classes.progresso(id).y, Tema.BRASA, 6.0))
	h.add_child(v)
	return h


# ---------------------------------------------------------------- a sala

func _mostrar_sala() -> void:
	var salas: Array = cena.vizinhos.lista(true)
	var sozinhos: Array = cena.vizinhos.lista(false)
	var cheio: bool = Rede.sala.quantos() >= tela.CHEIO
	if _igual("sala", [Rede.modo, cheio, Rede.sala.cheia(), Rede.sala.nome(1), Rede.upnp_estado, Rede.codigo_internet, Rede.codigo_rede, _nomes_de(salas), _nomes_de(sozinhos)]):
		return
	Pecas.esvaziar(_sala)
	if Rede.cliente() and Rede.sala.membros.has(1):
		_sala.add_child(_titulo_da_sala(tr("Sala de %s") % Rede.sala.nome(1), "Sair da sala"))
		return
	if Rede.host():
		_sala_aberta(sozinhos, cheio)
		return
	_sala.add_child(Pecas.secao("Jogar com amigos"))
	_sala.add_child(Pecas.paragrafo("Até 6 pessoas na mesma vila.", 16))
	_sala.add_child(Pecas.botao("Convidar amigos", convidar, Vector2(0, 44), 18))
	_sala.add_child(Pecas.botao("Entrar com um convite", _digitar_convite, Vector2(0, 40), 17))
	for s in salas:
		_sala.add_child(_vizinho(tr("Sala de %s  ·  %d/6") % [s[1]["nome"], int(s[1]["quantos"])], "Entrar", cena.aceitar.bind([s[1]["ip"]])))


func _nomes_de(l: Array) -> Array:
	return l.map(func(v): return [v[0], v[1]["nome"], v[1]["quantos"]])


## "Sala aberta" (ou "Sala de Ana") com o botão de sair na ponta.
func _titulo_da_sala(t: String, sair: String) -> Control:
	var h := Pecas.linha(8)
	var s := Pecas.secao(t)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(s)
	h.add_child(_botao_de_canto("sair", sair, cena.sair_da_sala))
	return h


func _sala_aberta(sozinhos: Array, cheio: bool) -> void:
	var procurando := Rede.upnp_estado == "procurando"
	_sala.add_child(_titulo_da_sala("Sala aberta", "Fechar a sala"))
	if not procurando:
		var h := Pecas.linha(8)
		h.add_child(Pecas.texto(Rede.codigo_internet if Rede.codigo_internet != "" else Rede.codigo_rede, 27, Tema.BRASA_CLARA, true, 700))
		var onde := Pecas.texto("pela internet" if Rede.codigo_internet != "" else "só na mesma rede", 15, Tema.TEXTO_SUAVE)
		onde.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(onde)
		if cheio and not Rede.sala.cheia():
			h.add_child(_botao_de_canto("copiar", "Copiar o convite", copiar_convite))
		_sala.add_child(h)
	if cheio:
		return
	var copiar := Pecas.botao("Preparando o convite..." if procurando else "Copiar o convite", copiar_convite, Vector2(0, 44), 18)
	copiar.disabled = procurando
	_sala.add_child(copiar)
	if Rede.upnp_estado == "cgnat":
		_sala.add_child(Pecas.paragrafo("Pela internet não vai dar: a sua operadora divide o endereço com outras casas. Use uma rede virtual grátis de jogos em LAN.", 15))
	elif Rede.upnp_estado == "falhou":
		_sala.add_child(Pecas.paragrafo(tr("Para jogar pela internet, libere a porta %d UDP no roteador ou use uma rede virtual grátis de jogos em LAN.") % Rede.PORTA, 15))
	else:
		_sala.add_child(Pecas.paragrafo("Mande o convite para os amigos. Quando aceitarem, eles aparecem aqui do seu lado.", 15))
	for s in sozinhos:
		_sala.add_child(_vizinho(tr("%s está na sua rede") % s[1]["nome"], "Convidar", func():
			cena.vizinhos.convidar(s[0])
			tela.toast(tr("Convite enviado para %s.") % s[1]["nome"])))


func _vizinho(t: String, rotulo: String, acao: Callable) -> Control:
	var h := Pecas.linha(6)
	var l := Pecas.texto(t, 16)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size.x = 60
	h.add_child(l)
	h.add_child(Pecas.botao(rotulo, acao, Vector2(96, 34), 15))
	return h


## O "+" ao lado do personagem e o botão da barra: abre a sala e, com ela aberta, copia o convite.
func convidar() -> void:
	if Rede.cliente():
		tela.toast(tr("Quem convida é o anfitrião da sala."))
		return
	_ligar_vizinhos()
	if Rede.host():
		if Rede.upnp_estado != "procurando":
			copiar_convite()
		return
	cena.abrir_sala()


## Daqui em diante, o lobby já abre vendo quem está na mesma rede.
func _ligar_vizinhos() -> void:
	cena.vizinhos.ligar()
	if not Save.account.get("usou_coop", false):
		Save.account["usou_coop"] = true
		Save.save_account()


func copiar_convite() -> void:
	DisplayServer.clipboard_set(cena.texto_do_convite())
	tela.toast(tr("Convite copiado. Cole na conversa com os seus amigos."))


func _digitar_convite() -> void:
	_ligar_vizinhos()
	cena.menu.pedir_texto("Entrar com um convite", "Cole aqui o convite que você recebeu ou digite o código da sala (como K7PA-4XQM) ou o IP do anfitrião.", "", func(t: String):
		var onde: Array = cena.enderecos_de(t, true)
		if onde.is_empty():
			cena.menu.open("Convite não reconhecido", "O código tem 8 letras e números, como K7PA-4XQM. Confira se ele veio inteiro.", [cena._opt("Tentar de novo", true, _digitar_convite), cena._opt("Voltar", true, Callable())])
		else:
			cena.aceitar(onde), Callable())


# ---------------------------------------------------------------- convite recebido

func _notification(o_que: int) -> void:
	# voltou da conversa em que o amigo mandou o convite
	if o_que == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		_ver_area_de_transferencia()


## Vale enquanto o jogo estiver aberto: na volta de uma partida, o convite antigo não aparece de novo.
static var _convites_vistos := {}

## Um convite copiado vira um aviso com Aceitar e Recusar. Cada convite aparece uma vez só.
func _ver_area_de_transferencia() -> void:
	if not Rede.solo() or tela.criando or not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD) or not DisplayServer.clipboard_has():
		return
	var t := DisplayServer.clipboard_get()
	if t.length() > 1000 or _convites_vistos.has(t):
		return
	var onde: Array = cena.enderecos_de(t)
	if onde.is_empty():
		return
	_convites_vistos[t] = true
	tela.ir_para("lobby")
	_mostrar_convite("Você copiou um convite para uma sala.", onde)


func _convidado_por(nome: String, ip: String) -> void:
	if Rede.solo() and not cena.comecando and not tela.criando:
		tela.ir_para("lobby")
		Fx.play("sino", -8.0, 0.0, 1.5)
		_mostrar_convite(tr("%s chamou você para a sala.") % nome, [ip])


func _mostrar_convite(t: String, onde: Array) -> void:
	if is_instance_valid(_convite):
		_convite.queue_free()
	var p := Pecas.painel(Vector2(24, 16), 12)
	_convite = p[0]
	_convite.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_convite.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_convite.offset_top = TOPO + 54.0
	var l := Pecas.texto(t, 21, Tema.TEXTO, true, 600)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p[1].add_child(l)
	var h := Pecas.linha(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var sim := Pecas.botao("Aceitar", func():
		_convite.queue_free()
		cena.aceitar(onde), Vector2(170, 48), 20)
	sim.icon = Pecas.simbolo("certo")
	sim.add_theme_constant_override("icon_max_width", 20)
	h.add_child(sim)
	h.add_child(Pecas.botao("Recusar", func(): _convite.queue_free(), Vector2(150, 48), 18))
	p[1].add_child(h)
	add_child(_convite)
	Movimento.entrar(_convite)
	sim.grab_focus.call_deferred()


# ---------------------------------------------------------------- a partida e o JOGAR

func _mostrar_partida() -> void:
	var e: Dictionary = cena.escolha()
	if _igual("partida", [e, cena.mando(), cena.itens_permitidos(), Rede.sala.nome(1)]):
		return
	Pecas.esvaziar(_partida)
	var tipo := String(e.get("tipo", "nova"))
	var info: Dictionary = EscolhaPartida.TIPOS.get(tipo, EscolhaPartida.TIPOS["nova"])
	var b := Pecas.botao_chato(Vector2(0, 104), _abrir_escolha, true)
	b.tooltip_text = "Trocar o tipo de partida" if cena.mando() else ""
	b.disabled = not cena.mando()
	b.add_child(EscolhaPartida.pintura(info["arte"], 0.62))
	var v := Pecas.coluna(-2)
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	v.grow_vertical = Control.GROW_DIRECTION_BEGIN
	v.offset_left = 14.0
	v.offset_bottom = -8.0
	var titulo := Pecas.texto(info["nome"], 24, Color.WHITE, true, 700)
	Pecas.soltar(titulo)
	v.add_child(titulo)
	var sub := Pecas.texto(EscolhaPartida.resumo(e), 16, Tema.BRASA_CLARA)
	Pecas.soltar(sub)
	v.add_child(sub)
	b.add_child(v)
	if cena.mando():
		var ic := Pecas.imagem(Pecas.simbolo("trocar"), Vector2(24, 24))
		ic.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		ic.offset_left = -36.0
		ic.offset_right = -12.0
		ic.offset_top = 10.0
		ic.offset_bottom = 34.0
		b.add_child(ic)
	_partida.add_child(b)
	if not cena.mando():
		_partida.add_child(Pecas.texto(tr("%s escolhe a partida.") % Rede.sala.nome(1), 16, Tema.TEXTO_SUAVE))
	if tipo == "desafio":
		for r in EscolhaPartida.regras(String(e.get("semana", ""))):
			_partida.add_child(Pecas.paragrafo(r, 15))
		return
	_partida.add_child(_dificuldade(String(e.get("dificuldade", Game.DIFICULDADE_PADRAO)), cena.mando() and tipo == "nova"))
	if tipo == "nova":
		_partida.add_child(_bagagem(Array(e.get("itens", [])).filter(func(i): return Game.ITENS_INICIAIS.has(i))))


func _dificuldade(id: String, pode: bool) -> Control:
	var d: Dictionary = Game.DIFICULDADES.get(id, Game.DIFICULDADES[Game.DIFICULDADE_PADRAO])
	var h := Pecas.linha(6)
	h.tooltip_text = d["desc"]
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	var l := Pecas.texto("Dificuldade", 16, Tema.TEXTO_SUAVE)
	l.custom_minimum_size.x = 92
	h.add_child(l)
	var nome := Pecas.texto(d["nome"], 18, Tema.TEXTO, true, 600)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pode:
		h.add_child(_seta("‹", -1, id))
	h.add_child(nome)
	if pode:
		h.add_child(_seta("›", 1, id))
	return h


func _seta(t: String, passo: int, id: String) -> Button:
	var b := Pecas.botao_chato(Vector2(38, 34), func():
		var livres: Array = Game.DIFICULDADES.keys().filter(cena.dificuldade_liberada)
		cena.escolher_dificuldade(livres[posmod(livres.find(id) + passo, livres.size())]))
	b.text = t
	b.tooltip_text = "Outra dificuldade. As mais altas abrem com o renome."
	b.add_theme_font_size_override("font_size", 22)
	return b


func _bagagem(levando: Array) -> Control:
	var h := Pecas.linha(6)
	var l := Pecas.texto("Bagagem", 16, Tema.TEXTO_SUAVE)
	l.custom_minimum_size.x = 92
	h.add_child(l)
	for i in cena.itens_permitidos() if cena.mando() else levando.size():
		var id := String(levando[i]) if i < levando.size() else ""
		var b := Pecas.botao_chato(Vector2(46, 42), _abrir_bagagem, false)
		b.disabled = not cena.mando()
		b.icon = Tema.icone(EscolhaPartida.icone_item(id)) if id != "" else Pecas.simbolo("mais")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_constant_override("icon_max_width", 28 if id != "" else 16)
		b.tooltip_text = "%s: %s" % [tr(Game.ITENS_INICIAIS[id]["nome"]), tr(Game.ITENS_INICIAIS[id]["desc"])] if id != "" else "Escolher o que levar para a partida"
		h.add_child(b)
	return h


func _abrir_escolha() -> void:
	_escolher.pagina = "tipo"
	_escolher.mostrar()


func _abrir_bagagem() -> void:
	_escolher.pagina = "bagagem"
	_escolher.mostrar()


func _mostrar_jogar() -> void:
	if cena.mando():
		var e: Dictionary = cena.escolha()
		_jogar.definir("JOGAR", EscolhaPartida.resumo_do_botao(e, cena.meu_cartao()["oficio"]))
		var faltam: Array = Rede.sala.faltam()
		_situacao.text = "" if faltam.is_empty() else tr("Esperando %s.") % Rede.sala.nomes(faltam)
	else:
		_jogar.definir("PRONTO" if cena.pronto else "ESTOU PRONTO", "clique para cancelar" if cena.pronto else "avisa o anfitrião", cena.pronto)
		_situacao.text = tr("Esperando %s começar.") % Rede.sala.nome(1) if cena.pronto else ""


func _apertou_jogar() -> void:
	Fx.play("clique", -4.0, 0.0)
	cena.jogar()


# ---------------------------------------------------------------- conversa e gestos

func _montar_conversa() -> void:
	var p := canto(0.0, 1.0, LARGURA + 40.0, 6, Vector2(12, 10))
	_conversa = p[1]
	_mural = Pecas.coluna(1)
	_conversa.add_child(_mural)
	_fala = LineEdit.new()
	_fala.placeholder_text = "Falar com a sala (T)"
	_fala.max_length = Rede.sala.MAX_FALA
	_fala.custom_minimum_size.y = 40
	_fala.keep_editing_on_text_submit = false
	_fala.text_submitted.connect(func(t: String):
		if t.strip_edges() != "":
			Rede.sala.pedir_fala(t)
		_fala.clear()
		_jogar.grab_focus())
	_conversa.add_child(_fala)


func mostrar_mural() -> void:
	Pecas.esvaziar(_mural)
	var ultimas: Array = tela.mural.slice(-LINHAS_MURAL)
	for i in ultimas.size():
		var l := Pecas.paragrafo(ultimas[i][0], 16, COR_MURAL.get(ultimas[i][1], Tema.TEXTO), LARGURA)
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.modulate.a = lerpf(0.45, 1.0, float(i + 1) / ultimas.size())
		_mural.add_child(l)


func _montar_gestos() -> void:
	var h := Pecas.linha(8)
	h.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	h.grow_horizontal = Control.GROW_DIRECTION_BOTH
	h.grow_vertical = Control.GROW_DIRECTION_BEGIN
	h.offset_bottom = -MARGEM
	add_child(h)
	for i in Gestos.LISTA.size():
		var g: Dictionary = Gestos.LISTA[i]
		var b := Pecas.botao_solto(Vector2(126, 42), _acenar.bind(i), g["cor"])
		b.text = "%d  %s" % [i + 1, tr(g["nome"])]
		b.add_theme_font_size_override("font_size", 16)
		b.focus_mode = Control.FOCUS_NONE
		h.add_child(b)


var _espera_gesto := 0

func _acenar(i: int) -> void:
	# um por segundo já basta, e a sala agradece
	if Time.get_ticks_msec() < _espera_gesto:
		return
	_espera_gesto = Time.get_ticks_msec() + 900
	Rede.sala.pedir_aceno(i)
