## Adianta a partida enquanto a pessoa ainda está no lobby, em duas linhas de execução de fundo:
## - a CONTA do mapa que vai ser jogado (relevo, malhas do chão e do mar, rotas das barcas, lugares das rochas dos paredões):
##   depende só da semente, então o lobby já sorteia o próximo mapa ao abrir (cena_lobby.semente_nova);
## - a LEITURA dos modelos e pinturas que todo mapa usa (preparo_lista.gd): a mesma para qualquer semente.
## Ao apertar JOGAR, main._build_world pede `pegar(semente)`: recebe a conta pronta, espera só o que falta ou, se ninguém
## preparou aquela semente, faz tudo ali. A conta é a mesma função nos três casos (main.planejar), então o mapa também é.
##
## A conta roda num main.gd de ensaio, fora da árvore: nela não entra nada que crie nó, leia a cena, a partida (Game, Rede) ou
## guarde em `static var` que o lobby também use. O nó fica na raiz, para sobreviver à troca do lobby pela partida.
extends Node

const NOME := "PreparoMapa"
const Lista = preload("res://scripts/preparo_lista.gd")

## Quantos arquivos são lidos ao mesmo tempo: no lobby, poucos (e um só enquanto a conta roda), para sobrar computador para
## a tela; com a pessoa já esperando na tela de carregamento, mais.
const LENDO_LOBBY := 2
const LENDO_ESPERA := 4
## Os testes ligam para medir a montagem sem nada adiantado.
static var desligado := false

var semente := 0
var _ensaio: Node
var _conta: Thread
## Contas largadas no meio, [linha, ensaio], até elas notarem o aviso e pararem: esperar por elas travaria o lobby.
var _largadas: Array = []
## A leitura vai pela fila de fundo da Godot (load_threaded_request), e não por uma linha nossa com load(): arquivo com
## animação só termina de ler com a ajuda da linha principal, e enquanto ela espera em `pegar` ficaria tudo parado.
var _pedidos: Array[String] = []
var _proximo := 0
## Segura os modelos lidos até o mapa montado passar a usá-los.
var _seguros: Array = []


## O preparo em andamento, ou null.
static func atual() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null(NOME)


## O lobby vai jogar este mapa: começa (ou recomeça, se era outro). Repetir o pedido não custa nada.
static func pedir(s: int) -> void:
	if s == 0 or desligado:
		return
	var p := atual()
	if p == null:
		p = load("res://scripts/preparo_mapa.gd").new()
		p.name = NOME
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		(Engine.get_main_loop() as SceneTree).root.add_child(p)
	p._comecar(s)


## O main de ensaio com a conta de `s` pronta, ou null se ela não foi pedida. Se ainda falta um pedaço, espera por ele e vai
## chamando `andou` (0 a 1). Quem recebe é dono dele: tira o que quer e o apaga com free().
static func pegar(s: int, andou: Callable) -> Node:
	var p := atual()
	if p == null or p._ensaio == null:
		return null
	if p.semente != s:
		p._desistir()
		return null
	while p._conta.is_alive():
		andou.call(p._ensaio.andamento)
		p._ler(LENDO_ESPERA)
		_respirar(10)
	p._conta.wait_to_finish()
	p._conta = null
	var e: Node = p._ensaio
	p._ensaio = null
	return e


## A montagem prende a linha principal: de vez em quando ela passa por aqui, para a leitura do que falta não parar.
static func seguir() -> void:
	var p := atual()
	if p != null:
		p._ler(LENDO_ESPERA)


## O mapa está de pé: larga os modelos (quem é usado continua na memória pelo próprio mapa).
static func soltar() -> void:
	var p := atual()
	if p != null:
		p.name = NOME + "Velho"  # o próximo lobby já pode criar o dele
		p.queue_free()


func _comecar(s: int) -> void:
	if semente == s and _ensaio != null:
		return
	_desistir()
	semente = s
	_ensaio = load("res://scripts/main.gd").new()
	_ensaio.semente = s
	_ensaio.ensaiando = true
	# lido aqui: na outra linha, duas leituras ao mesmo tempo poderiam se atropelar
	_ensaio.ArteFosca.atual()
	_conta = Thread.new()
	_conta.start(_ensaio.planejar, Thread.PRIORITY_LOW)


## Larga a conta em andamento (trocou de mapa ou o jogo está fechando).
func _desistir() -> void:
	if _ensaio != null:
		_ensaio.desistir = true
		_largadas.append([_conta, _ensaio])
	_conta = null
	_ensaio = null
	semente = 0
	_varrer()


## Apaga as contas largadas que já pararam.
func _varrer() -> void:
	for i in range(_largadas.size() - 1, -1, -1):
		var linha: Thread = _largadas[i][0]
		if not linha.is_alive():
			linha.wait_to_finish()
			_largadas[i][1].descartar_plano()
			_largadas[i][1].free()
			_largadas.remove_at(i)


func _process(_delta: float) -> void:
	_varrer()
	_ler(1 if _conta != null and _conta.is_alive() else LENDO_LOBBY)


## Guarda o que já foi lido e pede os próximos da lista.
func _ler(juntos: int) -> void:
	for i in range(_pedidos.size() - 1, -1, -1):
		if ResourceLoader.load_threaded_get_status(_pedidos[i]) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			_seguros.append(ResourceLoader.load_threaded_get(_pedidos[i]))
			_pedidos.remove_at(i)
	while _pedidos.size() < juntos and _proximo < Lista.ARQUIVOS.size():
		var c := Lista.ARQUIVOS[_proximo]
		_proximo += 1
		if ResourceLoader.exists(c) and ResourceLoader.load_threaded_request(c) == OK:
			_pedidos.append(c)


## Quanto da leitura já foi (0 a 1), para os testes.
func lido() -> float:
	return float(_proximo - _pedidos.size()) / Lista.ARQUIVOS.size()


## Pronta a conta e a leitura?
func acabou() -> bool:
	return (_conta == null or not _conta.is_alive()) and lido() >= 1.0


func _exit_tree() -> void:
	_desistir()
	while not _largadas.is_empty():
		_respirar(1)
		_varrer()
	for c in _pedidos:
		ResourceLoader.load_threaded_get(c)  # pedido sem dono fica preso na memória
	_pedidos.clear()
	_seguros.clear()


## Espera sem travar a outra linha: ler uma malha de volta da placa, de fora da linha principal, só anda quando esta atende.
static func _respirar(ms: int) -> void:
	RenderingServer.force_sync()
	OS.delay_msec(ms)
