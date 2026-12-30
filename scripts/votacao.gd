## Bênçãos do Sino: depois de cada colosso derrubado, o grupo vota numa de três bênçãos.
## A escolhida vale até o fim da temporada. Quem conta os votos é o anfitrião (ou o jogo solo):
## cada jogador recebe o mesmo menu; ganha a mais votada (empate: sorteio entre as empatadas).
extends Node

const TITULO := "Bênção do Sino"
## Segundos para votar; quem não votar fica de fora.
const TEMPO := 25.0

var main
var opcoes: Array = []
## Votos por jogador (1 = anfitrião ou solo; os outros são os ids dos convidados).
var votos := {}
## Convidados que receberam o menu desta votação.
var chamados: Array = []
## Segundos que faltam. No convidado é só a conta que aparece no menu dele (main.mostrar_menu_remoto).
var resta := 0.0


func ativa() -> bool:
	return not opcoes.is_empty()


## Sorteia três bênçãos que o grupo ainda não tem e abre o menu para todos.
func abrir() -> void:
	# o Sino pode ter caído no mesmo instante que o colosso: a bênção vale para o resto da temporada, e ela acabou
	if main.state != "playing":
		return
	var livres: Array = []
	for id in Game.BENCAOS:
		if not main.bencaos.has(id):
			livres.append(id)
	if livres.is_empty():
		return
	livres.shuffle()
	opcoes = livres.slice(0, mini(3, livres.size()))
	votos = {}
	resta = TEMPO
	_menu_local()
	chamados = main.remotos.keys()
	for peer in main.remotos:
		main._como(peer, _menu_de.bind(peer))


func _texto() -> String:
	var t := "O Sino-Brasa responde à queda do colosso. Escolha uma bênção para o resto da temporada."
	if not Rede.solo():
		t += "\nO grupo vota: vale a mais votada (%d s)." % ceili(maxf(resta, 0.0))
	return t


func _opcoes_para(peer: int) -> Array:
	var lista: Array = []
	for i in opcoes.size():
		var b: Dictionary = Game.BENCAOS[opcoes[i]]
		lista.append(main._opt("%s: %s" % [b["nome"], b["desc"]], true, votar.bind(peer, i), Color(1.0, 0.85, 0.45)))
	return lista


func _menu_local() -> void:
	main.fechar_telas()  # o inventário fica na frente dos menus
	main.menu.open(TITULO, _texto(), _opcoes_para(1), false)
	main.menu.abriu_sozinha()


func _menu_de(peer: int) -> void:
	main.menu.open(TITULO, _texto(), _opcoes_para(peer), false)


func votar(peer: int, i: int) -> void:
	if not ativa() or i < 0 or i >= opcoes.size():
		return
	votos[peer] = i
	var nome: String = Game.BENCAOS[opcoes[i]]["nome"]
	if peer == 1:
		main.hud.toast("Seu voto: %s." % nome)
	if votos.size() >= 1 + main.remotos.size():
		_fechar()


## O Sino caiu com a votação aberta: não há mais temporada para a bênção.
func cancelar() -> void:
	opcoes = []
	resta = 0.0


func _process(delta: float) -> void:
	if resta <= 0.0:
		return
	var antes := ceili(resta)
	resta -= delta
	if resta <= 0.0 and ativa():
		_fechar()
	elif ceili(resta) != antes and not Rede.solo() and main.menu.is_open and main.menu.title_label.text == TITULO:
		main.menu.info.text = _texto()


func _fechar() -> void:
	var contagem: Array = []
	contagem.resize(opcoes.size())
	contagem.fill(0)
	for peer in votos:
		contagem[int(votos[peer])] += 1
	var maior: int = contagem.max()
	var empatadas: Array = []
	for i in opcoes.size():
		if contagem[i] == maior:
			empatadas.append(i)
	var escolhida: String = opcoes[empatadas[randi() % empatadas.size()]]
	opcoes = []
	resta = 0.0
	if main.menu.is_open and main.menu.title_label.text == TITULO:
		main.menu.close()
	main.receber_bencao(escolhida, chamados.filter(func(peer): return not votos.has(peer)))
