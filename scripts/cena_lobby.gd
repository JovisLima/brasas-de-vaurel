## O lobby: a tela onde o jogo abre e para onde se volta depois de cada partida. Aqui se escolhem a classe, o
## personagem e a partida, se chama gente e se começa: `jogar` manda tudo para Rede.iniciar, que troca de cena.
## Estende o main.gd porque a loja, as conquistas, as opções e a árvore foram escritas para ele: ficam as mesmas
## funções e variáveis, sem o mundo. `player` e `remotos` são os bonecos do palco.
## Quem está na sala: sala.gd. O cenário e os personagens: palco_lobby.gd. Os botões: tela_lobby.gd.
extends "res://scripts/main.gd"

const PalcoLobby = preload("res://scripts/palco_lobby.gd")
const TelaLobby = preload("res://scripts/tela_lobby.gd")
const Vizinhos = preload("res://scripts/vizinhos.gd")

const PUBLICAR_S := 0.15
## Segundos com a mesma partida escolhida até começar a preparar o mapa dela (preparo_mapa.gd).
const PREPARAR_S := 1.0
const TIPOS := ["continuar", "nova", "desafio"]
## O cenário de cada tipo de partida (palco_lobby.CENARIOS).
const CENARIO := {"nova": "entardecer", "continuar": "noite", "desafio": "rachadura"}

## A partida que o JOGAR começa.
var tipo := "nova"
## Bagagem: ids de Game.ITENS_INICIAIS.
var itens: Array = []
## A temporada salva (vazia = não há).
var salva := {}
## Convidado: já avisou que está pronto.
var pronto := false
## Partes do meu cartão mudadas só nesta tela, enquanto se experimenta uma classe ou uma roupa.
var previa := {}
var palco: Node3D
var tela: CanvasLayer
## Salas e jogadores na mesma rede de casa.
var vizinhos: Node
var comecando := false
## Convite (IPs) que está sendo tentado e o que ainda resta tentar.
var _tentativas: Array = []
var _tentando_s := 0.0
var _entrando := false
var _publicar_s := 0.0
## O mapa da próxima temporada nova, sorteado já aqui para o jogo ir preparando ele enquanto se escolhe o resto.
var semente_nova := randi_range(1, 0x7FFFFFFF)
var _preparo_s := PREPARAR_S
## Os testes usam outra porta, para não esbarrar num jogo aberto.
var porta: int = Rede.PORTA


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)
	get_tree().paused = false
	Rede.main = self
	Game.main_ref = self
	Fx.world = self
	Game.partida = {}
	ProgressaoScript.fechar_partida()
	carregando = CarregandoScript.abrir(self)
	ArteFosca.aplicar_globais()
	ArteFosca.limpar_mapa()
	_carregou(0.25, "Arrumando a vila...")
	_montar_luz()
	palco = PalcoLobby.new()
	palco.main = self
	palco.env = env
	add_child(palco)
	palco.montar()
	camera = palco.camera
	_carregou(0.6, "Chamando os viajantes...")
	_montar_conta()
	_carregar_escolhas()
	tela = TelaLobby.new()
	tela.cena = self
	add_child(tela)
	hud = tela
	_ligar_rede()
	publicar()
	_mostrar_sala()
	tela.montar()
	palco.usar_cenario(_cenario(), true)
	Qualidade.aplicar(self)
	Game.diagnostico.estado_do_jogo = _estado_para_relatorio
	Game.diagnostico.avisar = _aviso_do_relatorio
	var movimento := MovimentoScript.new()
	movimento.name = "MovimentoMenus"
	add_child(movimento)
	movimento.ligar()
	montando = false
	if carregando != null:
		carregando.concluir()
	_primeiro_passo()


## Um céu sem mundo: a cor de fundo só aparece por trás da pintura.
func _montar_luz() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.1, 0.13)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


## As partes da conta que o main também monta: loja, títulos, mascotes, menus...
func _montar_conta() -> void:
	desafio = _parte(DesafioScript)
	lobby = _parte(LobbyScript)
	mascotes = _parte(MascotesScript)
	diario = _parte(DiarioScript)
	progressao = _parte(ProgressaoScript)
	conquistas = _parte(ConquistasScript)
	loja = _parte(LojaScript)
	bestiario = _parte(BestiarioScript)
	menu = MenuScript.new()
	add_child(menu)
	cenas = _parte(CenasScript)
	vizinhos = _parte(Vizinhos)
	if Save.account.get("usou_coop", false):
		vizinhos.ligar()


func _parte(script) -> Node:
	var n: Node = script.new()
	n.main = self
	add_child(n)
	return n


## Volta com o que estava escolhido da última vez.
func _carregar_escolhas() -> void:
	var dados = Save.load_season() if Save.has_season() else null
	salva = dados if dados is Dictionary else {}
	tipo = "nova" if salva.is_empty() else "continuar"
	dificuldade = String(Save.account.get("dificuldade", Game.DIFICULDADE_PADRAO))
	if not Game.DIFICULDADES.has(dificuldade) or not dificuldade_liberada(dificuldade):
		dificuldade = Game.DIFICULDADE_PADRAO
	itens = Array(Save.account.get("bagagem", [])).filter(item_liberado).slice(0, itens_permitidos())


## Conta nova: a história de Vaurel e a criação do personagem vêm antes do lobby.
func _primeiro_passo() -> void:
	if VisualJogadorScript.tem_personagem():
		if Game.recado_lobby != "":
			tela.show_message(Game.recado_lobby)
			Game.recado_lobby = ""
		if not Game.fim_no_lobby.is_empty():
			diario.mostrar_no_lobby.call_deferred()
		return
	tela.criar_personagem()
	if not bool(Save.account.get("viu_abertura", false)):
		cenas.tocar("abertura", func():
			Save.account["viu_abertura"] = true
			Save.save_account())


## Pedida na Carreira: passa mesmo com as cenas desligadas nas Opções.
func rever_abertura() -> void:
	cenas.forcar = true
	cenas.tocar("abertura")
	cenas.forcar = false


func no_lobby() -> bool:
	return true


func faixa_desejada() -> String:
	return "" if cenas.em_historia() else "vila"


func _process(delta: float) -> void:
	Musica.querer(faixa_desejada())
	for k in mascotes.nos:
		mascotes.nos[k].visible = palco.mascotes_a_vista and (palco.perto == "" or k == -1)  # -1 = o meu
	_publicar_s -= delta
	if _publicar_s <= 0.0:
		_publicar_s = PUBLICAR_S
		publicar()
	_preparar_mapa(delta)
	_tentar(delta)


## Adianta o mapa da partida escolhida. O convidado prepara o do anfitrião, que vem na escolha dele.
func _preparar_mapa(delta: float) -> void:
	var s := _semente_escolhida() if mando() else int(Rede.sala.escolha.get("semente", 0))
	var p := PreparoMapa.atual()
	if comecando or s == 0 or (p != null and p.semente == s):
		_preparo_s = PREPARAR_S
		return
	_preparo_s -= delta
	if _preparo_s <= 0.0:
		PreparoMapa.pedir(s)


## A semente do mapa que o JOGAR vai montar.
func _semente_escolhida() -> int:
	match tipo:
		"continuar":
			return int(salva.get("semente", 0))
		"desafio":
			return DesafioScript.semente_de(DesafioScript.semana_atual())
	return semente_nova


## Os atalhos do lobby ficam na tela (tela_lobby.gd); os da partida não valem aqui.
func _unhandled_input(_event: InputEvent) -> void:
	pass


# ---------------------------------------------------------------- o que a tela pergunta

## Quem manda na partida: o anfitrião, ou quem está sozinho.
func mando() -> bool:
	return not Rede.cliente()


## O que vai ser jogado, para todos verem: o meu, ou o que o anfitrião mandou.
func escolha() -> Dictionary:
	if not mando():
		return Rede.sala.escolha
	return {
		"tipo": tipo, "dia": int(salva.get("dia", 1)), "semana": DesafioScript.semana_atual(),
		"dificuldade": String(salva.get("dificuldade", dificuldade)) if tipo == "continuar" else (Game.DIFICULDADE_PADRAO if tipo == "desafio" else dificuldade),
		"itens": itens if tipo == "nova" else [],
		"partida": String(salva.get("partida", "")) if tipo == "continuar" else "", "semente": _semente_escolhida(),
		"atrasado": ProgressaoScript.nivel_atrasado(int(Dictionary(salva.get("progresso", {})).get("xp", 0))) if tipo == "continuar" else 1,
	}


## A classe e o nível com que este jogador entra na partida escolhida. Quem já esteve na temporada salva volta como
## estava nela ("volta"), sem poder trocar.
func entrada() -> Dictionary:
	var e := escolha()
	if String(e.get("tipo", "nova")) != "continuar":
		return {"oficio": ProgressaoScript.oficio_escolhido(), "nivel": 1, "volta": false}
	if mando():
		return {"oficio": String(salva.get("oficio", Save.Classes.PADRAO)), "nivel": ProgressaoScript.nivel_salvo(salva), "volta": true}
	var antes := ProgressaoScript.guardado(String(e.get("partida", "")))
	if antes.is_empty():
		return {"oficio": ProgressaoScript.oficio_escolhido(), "nivel": int(e.get("atrasado", 1)), "volta": false}
	return antes.merged({"volta": true})


func _cenario() -> String:
	return CENARIO.get(String(escolha().get("tipo", "nova")), "entardecer")


func tipos() -> Array:
	return TIPOS.filter(func(t): return t != "continuar" or not salva.is_empty())


## Meu cartão na sala: a conta, a classe e o que a partida escolhida me põe nas mãos e no corpo.
func meu_cartao() -> Dictionary:
	var c: Dictionary = Rede.sala.cartao_da_conta()
	var como := entrada()
	if como["volta"]:
		c["oficio"] = como["oficio"]
		c["arma"] = Game.OFICIOS[como["oficio"]].get("arma", "maos")
	if mando() and tipo == "continuar":
		c.merge({"arma": salva.get("arma", "maos"), "armadura": salva.get("armadura", "nenhuma")}, true)
	elif mando() and tipo == "nova":
		for id in itens:
			if Game.ITENS_INICIAIS[id].has("armadura"):
				c["armadura"] = Game.ITENS_INICIAIS[id]["armadura"]  # a arma da bagagem é a secundária: na mão fica a da classe
	c["pronto"] = pronto and not mando()
	return Rede.sala.limpar(c)


## Classes ganhas por objetivo que o jogador ainda não abriu na aba Classes.
func classes_novas() -> Array:
	var vistas: Array = Save.account.get("classes_vistas", [])
	return Save.Classes.OBJETIVOS.keys().filter(func(id): return Save.is_unlocked(id) and not id in vistas)


func ver_classe(id: String) -> void:
	if not classes_novas().has(id):
		return
	var vistas: Array = Save.account.get("classes_vistas", [])
	vistas.append(id)
	Save.account["classes_vistas"] = vistas
	Save.save_account()


func item_liberado(id) -> bool:
	return Game.ITENS_INICIAIS.has(id) and Save.renome() >= int(Game.ITENS_INICIAIS[id]["renome"])


# ---------------------------------------------------------------- o que os botões fazem

func escolher_tipo(t: String) -> void:
	if not mando() or not tipos().has(t):
		return
	tipo = t
	publicar()


func escolher_dificuldade(id: String) -> void:
	if not mando() or not dificuldade_liberada(id):
		return
	dificuldade = id
	Save.account["dificuldade"] = id
	Save.save_account()
	publicar()


## Põe ou tira um item da bagagem. Com ela cheia, o mais antigo sai.
func trocar_item(id: String) -> void:
	if itens.has(id):
		itens.erase(id)
	elif item_liberado(id):
		itens.append(id)
		if itens.size() > itens_permitidos():
			itens.pop_front()
	Save.account["bagagem"] = itens
	Save.save_account()
	publicar()


func escolher_classe(id: String) -> void:
	if not Save.is_unlocked(id):
		return
	Save.account["oficio"] = id
	Save.save_account()
	if mando() and tipo == "continuar":
		tipo = "nova"  # a temporada salva é da classe com que ela começou
	publicar()


func ver_arvore(id: String, voltar: Callable) -> void:
	menu.open("Árvore de habilidades", "É assim que ela começa em toda partida. Cada nível dá um ponto para gastar aqui.", [], true)
	var t: Array = progressao.ArvoreTela.criar(ProgressaoScript, id, [], 1, 0, func(_no): pass, Callable(), false, voltar, voltar)
	menu.list.add_child(t[0])
	(t[1] as Control).call_deferred("grab_focus")
	menu.call_deferred("_ajustar_altura", 1.0)


## O botão grande: começa a partida ou, no convidado, avisa que está pronto.
func jogar() -> void:
	if comecando:
		return
	if not mando():
		pronto = not pronto
		publicar()
		return
	var perguntas: Array = []
	if tipo == "nova" and not salva.is_empty():
		perguntas.append(["Começar do zero?", tr("Há uma temporada salva no dia %d, com %s. Ela será apagada quando o sino tocar na nova.") % [int(salva.get("dia", 1)), tr(Game.OFICIOS.get(salva.get("oficio", ""), {"nome": "?"})["nome"])], "Começar do zero"])
	var faltam: Array = Rede.sala.faltam()
	if not faltam.is_empty():
		perguntas.append(["Começar sem esperar?", tr("Ainda se preparando: %s.") % Rede.sala.nomes(faltam), "Começar assim mesmo"])
	_perguntar(perguntas)


func _perguntar(perguntas: Array) -> void:
	if perguntas.is_empty():
		_comecar()
		return
	var q: Array = perguntas.pop_front()
	menu.open(q[0], q[1], [_opt(q[2], true, _perguntar.bind(perguntas)), _opt("Voltar", true, Callable())])


func _comecar() -> void:
	comecando = true
	var p := {"tipo": tipo, "dificuldade": dificuldade, "itens": itens.duplicate(), "semente": semente_nova}
	if tipo == "continuar":
		p["dados"] = salva
	vizinhos.parar()
	Fx.play("sino", -4.0, 0.0, 0.9)
	await tela.apagar()
	Rede.iniciar(p)


# ---------------------------------------------------------------- sala

func _ligar_rede() -> void:
	Rede.sala.mudou.connect(_mostrar_sala)
	Rede.sala.acenou.connect(func(id: int, qual: int): palco.acenar(id, qual))
	Rede.sala.recusado.connect(_recusado)
	Rede.falhou.connect(_nao_conectou)


## Manda o meu cartão (e a partida escolhida, se sou eu quem manda) para a sala. Repetir não custa nada.
func publicar() -> void:
	Rede.sala.publicar(meu_cartao(), escolha() if mando() else {})


## Põe no palco quem está na sala, com a minha prévia por cima do meu cartão.
func _mostrar_sala() -> void:
	var lista: Dictionary = Rede.sala.membros.duplicate()
	var eu := Rede.meu_id()
	if not lista.has(eu):
		if not lista.is_empty() or Rede.cliente():
			return  # acabou de entrar: a lista do anfitrião ainda não chegou
		lista[eu] = meu_cartao()
	if _entrando and Rede.cliente():
		_entrando = false
		_tentativas = []
		menu.close()
	if not previa.is_empty():
		var meu: Dictionary = lista[eu].duplicate()
		meu.merge(previa, true)
		lista[eu] = meu
	palco.mostrar(lista, eu)
	player = palco.bonecos[eu]
	remotos = palco.bonecos.duplicate()
	remotos.erase(eu)
	palco.usar_cenario(_cenario())
	if tela != null:
		tela.atualizar()


func experimentar(partes: Dictionary) -> void:
	if partes == previa:
		return
	previa = partes
	_mostrar_sala()


## Abre a sala para convidados. Devolve false se a porta não pôde ser usada.
func abrir_sala() -> bool:
	if Rede.host():
		return true
	if Rede.cliente():
		return false
	var err := Rede.hospedar(porta)
	if err != OK:
		menu.open("Não deu para abrir a sala", tr("A porta %d já está em uso ou foi bloqueada (erro %d). Feche outra janela do jogo e tente de novo.") % [porta, err], [_opt("Voltar", true, Callable())])
		return false
	Rede.abrir_porta()
	pronto = false
	publicar()
	tela.atualizar()
	return true


## O que muda nas Opções (o Modo de teste, por exemplo) aparece na hora na aba aberta.
func _definir_opcao(valor, key: String) -> void:
	super(valor, key)
	if tela != null:
		tela.atualizar()


## A mensagem que vai para os amigos: quem copia e abre o jogo já vê o convite no lobby.
func texto_do_convite() -> String:
	var t := tr("Vem jogar Vaurel: The Last Bell comigo! Copie esta mensagem inteira e abra o jogo: o convite aparece no lobby.")
	if Rede.codigo_internet != "":
		t += "\n" + tr("Sala: %s") % Rede.codigo_internet
	if Rede.codigo_rede != "":
		t += "\n" + tr("Na mesma casa: %s") % Rede.codigo_rede
	return t


## Os endereços de um convite: a mensagem inteira, só o código ou, quando a pessoa digitou, também um IP. O da rede
## de casa vem antes quando este computador está na mesma; na internet, o roteador nem sempre deixa voltar para dentro.
func enderecos_de(t: String, digitado: bool = false) -> Array:
	var perto: Array = []
	var longe: Array = []
	var meu := Rede.ip_local()
	t = t.strip_edges()
	if digitado or t.length() <= 9 or t.contains("Vaurel"):
		var busca := RegEx.create_from_string("[2-9A-HJ-NP-Za-hj-np-z]{4}-?[2-9A-HJ-NP-Za-hj-np-z]{4}")
		for achado in busca.search_all(t):
			var ip := Rede.CodigoSala.decodificar(achado.get_string())
			if ip == "" or ip == meu or ip == Rede.ip_internet or ip in perto or ip in longe:
				continue
			if ip.rsplit(".", true, 1)[0] == meu.rsplit(".", true, 1)[0]:
				perto.append(ip)
			else:
				longe.append(ip)
	if digitado and perto.is_empty() and longe.is_empty() and Rede.endereco_de(t) != "":
		longe.append(Rede.endereco_de(t))
	return perto + longe


## Entra na sala de um convite: tenta cada endereço, na ordem.
func aceitar(enderecos: Array) -> void:
	if enderecos.is_empty():
		return
	if not Rede.solo():
		Rede.sair()
	_tentativas = enderecos.duplicate()
	pronto = false
	_entrando = true
	_proxima_tentativa()


func _proxima_tentativa() -> void:
	var ip := String(_tentativas.pop_front())
	_tentando_s = 0.0
	if Rede.entrar(ip, porta) != OK:
		_nao_conectou("")
		return
	var cancela := _opt("Cancelar", true, sair_da_sala)
	cancela["volta"] = true  # Esc desiste
	menu.open("Entrando na sala...", "Procurando o anfitrião.", [cancela], false)


## Um endereço que não responde passa a vez ao próximo; o último espera a resposta da rede por mais tempo.
func _tentar(delta: float) -> void:
	if not Rede.cliente() or not Rede.sala.membros.is_empty():
		_tentando_s = 0.0
		return
	_tentando_s += delta
	if _tentando_s > (5.0 if not _tentativas.is_empty() else 14.0):
		_nao_conectou("")


func _nao_conectou(motivo: String) -> void:
	Rede.sair()
	if not _tentativas.is_empty():
		_proxima_tentativa()
		return
	_voltar_a_ficar_so()
	menu.open("Não deu para entrar na sala", (tr(motivo) + "\n" if motivo != "" else "") + tr("Confira se o anfitrião está com a sala aberta e se o convite é o mais novo dele."), [_opt("Voltar", true, Callable())])


func _recusado(motivo: String) -> void:
	_tentativas = []
	Rede.sair()
	_voltar_a_ficar_so()
	menu.open("Você não está mais na sala", tr(motivo), [_opt("Voltar", true, Callable())])


## Sai da sala (convidado) ou a fecha (anfitrião).
func sair_da_sala() -> void:
	_tentativas = []
	Rede.sair()
	_voltar_a_ficar_so()


func _voltar_a_ficar_so() -> void:
	pronto = false
	_entrando = false
	publicar()
	_mostrar_sala()


func anfitriao_saiu() -> void:
	sair_da_sala()
	tela.show_message(tr("O anfitrião fechou a sala."))


# ---------------------------------------------------------------- o que muda em relação à partida

## Enfeite ou roupa nova na conta: o boneco se veste de novo.
func _apply_cosmetic() -> void:
	publicar()
	_mostrar_sala()


func _open_title() -> void:
	menu.close()
	tela.ir_para("lobby")


func criar_remoto(_id: int, _pele: String = "", _cor: String = ""):
	return null


func remover_remoto(_id: int) -> void:
	pass


func _salvar_meio_se_der() -> bool:
	return false


func _estado_para_relatorio() -> String:
	return "Tela: lobby, aba %s · %d na sala" % [tela.aba if tela != null else "?", Rede.sala.quantos()]
