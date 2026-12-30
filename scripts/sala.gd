## A sala do lobby (nó Rede/Sala, no mesmo lugar em todos os computadores): quem está nela, com que cara e se já
## está pronto. O anfitrião é o dono da lista e a manda para todos a cada mudança; cada convidado só manda o próprio
## cartão. Continua valendo durante a partida: quem chega no meio entra por aqui, e na volta ao lobby todos estão nela.
## A tela (tela_lobby.gd) e o palco (palco_lobby.gd) desenham o que está aqui e não falam com a rede.
extends Node

const Classes = preload("res://scripts/classes.gd")
const Progressao = preload("res://scripts/progressao.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Visuais = preload("res://scripts/visuais.gd")

## Muda quando os recados entre os computadores mudam: versões diferentes do jogo não se entendem.
const PROTOCOLO := 18
const NOME_PADRAO := "Viajante"
const MAX_NOME := 18
const MAX_FALA := 120

## Entrou, saiu ou trocou alguma coisa: quem desenha refaz o que precisar.
signal mudou
## Linha para o mural do lobby. `tipo`: "entrou", "saiu", "pronto", "fala" ou "aviso".
signal recado(texto: String, tipo: String)
signal acenou(id: int, qual: int)
## O anfitrião não deixou entrar ou tirou este jogador da sala.
signal recusado(motivo: String)

## id de rede -> cartão (ver `limpar`). O anfitrião, e quem está sozinho, é o 1.
var membros := {}
## O que vai ser jogado, para todos verem: {"tipo", "dia", "dificuldade", "itens", "semana", "semente"}.
var escolha := {}
var _enviado := {}


## Este computador acabou de conectar: diz ao anfitrião quem é.
func chegar() -> void:
	membros = {}
	escolha = {}
	_enviado = {}
	entrar.rpc_id(1, PROTOCOLO, cartao_da_conta())


func esvaziar() -> void:
	membros = {}
	escolha = {}
	_enviado = {}


## Como este jogador chega: a classe, o personagem e os enfeites da conta, com a arma de começo da classe.
func cartao_da_conta() -> Dictionary:
	var c: Dictionary = Save.account
	var of := Progressao.oficio_escolhido()
	var cena = Rede.main if Rede.main != null and is_instance_valid(Rede.main) else null
	return limpar({
		"nome": c.get("nome", ""),
		"titulo": cena.conquistas.titulo_ativo() if cena != null and cena.conquistas != null else "",
		"renome": Save.renome(),
		"oficio": of,
		"personagem": VisualJogador.codigo_da_conta(),
		"pele": c.get("pele", "adventurer"),
		"cor": c.get("cor", ""),
		"capa": c.get("capa", ""),
		"pintura": c.get("pintura", ""),
		"conjunto": Visuais.da_conta(of),
		"mascote": cena.mascotes.ativo() if cena != null and cena.mascotes != null else "",
		"mascote_fase": cena.mascotes.fase(cena.mascotes.ativo()) if cena != null and cena.mascotes != null else 0,
		"arma": Game.OFICIOS[of].get("arma", "maos"),
	})


func quantos() -> int:
	return maxi(1, membros.size())


func cheia() -> bool:
	return quantos() >= Rede.MAX_CONVIDADOS + 1


func nome(id: int) -> String:
	return String(Dictionary(membros.get(id, {})).get("nome", NOME_PADRAO))


## "Ana, Beto e Caio"
func nomes(ids: Array) -> String:
	var lista := PackedStringArray()
	for id in ids:
		lista.append(nome(id))
	if lista.size() < 2:
		return "".join(lista)
	var ultimo := lista[-1]
	lista.remove_at(lista.size() - 1)
	return tr("%s e %s") % [", ".join(lista), ultimo]


## De volta ao lobby: ninguém está pronto para a próxima partida ainda.
func despreparar() -> void:
	for id in membros:
		membros[id]["pronto"] = false


## Convidados que ainda não disseram que estão prontos.
func faltam() -> Array:
	return membros.keys().filter(func(id): return id != 1 and not bool(membros[id].get("pronto", false)))


## O cartão deste jogador mudou (classe, roupa, pronto...) ou o anfitrião trocou a partida: atualiza a sala.
func publicar(cartao: Dictionary, partida: Dictionary = {}) -> void:
	if Rede.cliente():
		# enquanto o anfitrião não aceitou, não há com quem falar: ele recebe o primeiro cartão na chegada
		if membros.has(Rede.meu_id()) and cartao != _enviado:
			_enviado = cartao.duplicate(true)
			trocar.rpc_id(1, cartao)
		return
	var antes := membros.duplicate(true)
	if membros.get(1, {}) == limpar(cartao) and escolha == partida:
		return
	membros[1] = limpar(cartao)
	escolha = partida.duplicate(true)
	_espalhar(antes)


## Só o que a tela usa, com tamanho e tipos conferidos: o cartão vem de outro computador.
static func limpar(c: Dictionary) -> Dictionary:
	var oficio := String(c.get("oficio", ""))
	var arma := String(c.get("arma", "maos"))
	var armadura := String(c.get("armadura", "nenhuma"))
	var nome_ok := String(c.get("nome", "")).strip_edges().substr(0, MAX_NOME)
	return {
		"nome": nome_ok if nome_ok != "" else NOME_PADRAO,
		"titulo": String(c.get("titulo", "")).substr(0, 32),
		"renome": clampi(int(c.get("renome", 0)), 0, 999),
		"oficio": oficio if Game.OFICIOS.has(oficio) else Classes.PADRAO,
		"personagem": String(c.get("personagem", "")).substr(0, 200),
		"pele": String(c.get("pele", "adventurer")).substr(0, 32),
		"cor": String(c.get("cor", "")).substr(0, 32),
		"capa": String(c.get("capa", "")).substr(0, 32),
		"pintura": String(c.get("pintura", "")).substr(0, 32),
		"conjunto": String(c.get("conjunto", "")).substr(0, 32),
		"mascote": String(c.get("mascote", "")).substr(0, 32),
		"mascote_fase": clampi(int(c.get("mascote_fase", 0)), 0, 2),
		"arma": arma if Game.WEAPONS.has(arma) else "maos",
		"armadura": armadura if Game.ARMORS.has(armadura) else "nenhuma",
		"pronto": bool(c.get("pronto", false)),
	}


# ---------------------------------------------------------------- anfitrião

## Manda a lista inteira para quem está no lobby e mostra aqui também.
func _espalhar(antes: Dictionary) -> void:
	if Rede.host():
		for id in membros:
			if id != 1 and multiplayer.get_peers().has(id):
				estado.rpc_id(id, membros, escolha)
	_contar(antes)
	mudou.emit()


## Quem estava na sala e saiu (fechou o jogo ou caiu).
func saiu(id: int) -> void:
	if not membros.has(id):
		return
	var antes := membros.duplicate(true)
	membros.erase(id)
	_espalhar(antes)


## O anfitrião tira alguém da sala.
func remover(id: int) -> void:
	if not Rede.host() or id == 1 or not membros.has(id):
		return
	negar.rpc_id(id, "O anfitrião tirou você da sala.")
	saiu(id)
	_desligar(id)


## Desliga só depois de o recado chegar.
func _desligar(id: int) -> void:
	await get_tree().create_timer(0.6, true, false, true).timeout
	if Rede.host() and multiplayer.get_peers().has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)


@rpc("any_peer", "reliable")
func entrar(protocolo: int, cartao: Dictionary) -> void:
	if not Rede.host():
		return
	var id := multiplayer.get_remote_sender_id()
	if protocolo != PROTOCOLO:
		negar.rpc_id(id, "Vocês estão com versões diferentes do jogo. Instalem a mesma e tentem de novo.")
		_desligar(id)
		return
	var antes := membros.duplicate(true)
	membros[id] = limpar(cartao)
	Rede.aparencias[id] = membros[id]
	_espalhar(antes)
	if Rede.no_mundo():
		# a partida já começou: ele monta o mesmo mundo e entra no meio
		Rede.chamar(id, Rede.main.semente, Progressao.partida_id)


@rpc("any_peer", "reliable")
func trocar(cartao: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not Rede.host() or not membros.has(id):
		return
	var antes := membros.duplicate(true)
	membros[id] = limpar(cartao)
	Rede.aparencias[id] = membros[id]
	_espalhar(antes)


@rpc("any_peer", "reliable")
func acenar(qual: int) -> void:
	if Rede.host():
		_acenar(multiplayer.get_remote_sender_id(), qual)


@rpc("any_peer", "reliable")
func falar(texto: String) -> void:
	if Rede.host():
		_falar(multiplayer.get_remote_sender_id(), texto)


func _acenar(id: int, qual: int) -> void:
	if not membros.has(id):
		return
	acenou.emit(id, qual)
	if Rede.host():
		aceno.rpc(id, qual)


func _falar(id: int, texto: String) -> void:
	texto = texto.strip_edges().replace("\n", " ").substr(0, MAX_FALA)
	if texto == "" or not membros.has(id):
		return
	if Rede.host():
		fala.rpc(id, texto)
	recado.emit("%s: %s" % [nome(id), texto], "fala")


# ---------------------------------------------------------------- todos

func pedir_aceno(qual: int) -> void:
	if Rede.cliente():
		acenar.rpc_id(1, qual)
	else:
		_acenar(1, qual)


func pedir_fala(texto: String) -> void:
	if Rede.cliente():
		falar.rpc_id(1, texto)
	else:
		_falar(1, texto)


@rpc("authority", "reliable")
func estado(lista: Dictionary, partida: Dictionary) -> void:
	var antes := membros
	membros = {}
	for id in lista:
		membros[int(id)] = limpar(Dictionary(lista[id]))
	escolha = partida
	_contar(antes)
	mudou.emit()


@rpc("authority", "reliable")
func aceno(id: int, qual: int) -> void:
	acenou.emit(id, qual)


@rpc("authority", "reliable")
func fala(id: int, texto: String) -> void:
	recado.emit("%s: %s" % [nome(id), texto.substr(0, MAX_FALA)], "fala")


@rpc("authority", "reliable")
func negar(motivo: String) -> void:
	recusado.emit(motivo)


## Diferença entre a sala de antes e a de agora, em frases para o mural.
func _contar(antes: Dictionary) -> void:
	var eu := Rede.meu_id()
	if antes.is_empty():
		if Rede.cliente() and membros.has(1):
			recado.emit(tr("Você entrou na sala de %s.") % nome(1), "entrou")
		return
	for id in membros:
		if not antes.has(id):
			recado.emit(tr("%s entrou na sala.") % nome(id), "entrou")
		elif id != eu and id != 1 and bool(membros[id]["pronto"]) != bool(antes[id].get("pronto", false)):
			recado.emit(tr("%s está pronto." if membros[id]["pronto"] else "%s ainda está se preparando.") % nome(id), "pronto")
	for id in antes:
		if not membros.has(id):
			recado.emit(tr("%s saiu da sala.") % String(antes[id].get("nome", NOME_PADRAO)), "saiu")
