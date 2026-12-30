## Quando o mosaico da Irmã Calada passa (mosaico.gd): no fim do dia em que ela vem, antes de anoitecer, com o mundo parado.
## A noite, a escolta e ela só chegam quando a página queima, então ninguém apanha enquanto lê. No coop a página abre na
## tela de todos ao mesmo tempo; quem termina, pula ou não vê cenas (Opções) espera os outros, e o anfitrião manda queimar
## quando o último avisa que viu (ou no limite de tempo, se alguém sumir).
extends Node

const Mosaico = preload("res://scripts/mosaico.gd")

## Quanto o anfitrião espera além da duração da página (s).
const FOLGA := 10.0
## Quanto o convidado espera a mais que o anfitrião antes de seguir sozinho, se o anfitrião sumir sem avisar (s).
const SOZINHO := 5.0
## Quanto antes do anoitecer as pinturas começam a ser lidas (s).
const ANTES := 25.0

var main
var correndo := false
## Uma vez por temporada, nesta partida.
var passou := false
var _adiantou := false
var _vendo := {}  # quem ainda não terminou (anfitrião no coop)
var _resta := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	if _adiantou:
		Mosaico.largar()


## Anfitrião: o dia acabou (main._anoitecer). Verdadeiro enquanto a noite tem de esperar a cena.
func segura_a_noite() -> bool:
	if correndo:
		return true
	if passou or not main.ordem.noite_da_irma():
		return false
	if _tela_ocupada():
		return true
	passou = true
	if Rede.solo():
		if main.cenas.passa("irma"):
			abrir()
		elif _adiantou:
			Mosaico.largar()
		return correndo
	_vendo = {Rede.meu_id(): true}
	for id in Rede.convidados():
		_vendo[id] = true
	_resta = Mosaico.duracao() + FOLGA
	main.ordem.mostrar("cena", Vector3.ZERO, [true])
	return true


## Outra cena no ar, ou a votação e a troca de andar das Fendas Profundas: a noite espera uns segundos por elas.
func _tela_ocupada() -> bool:
	var fundo = main.masmorra.profundas
	return main.cenas.ativo or (fundo != null and (fundo._voto_resta > 0.0 or is_instance_valid(fundo._cortina)))


## Em cada tela: o mundo para e a página abre.
func abrir() -> void:
	correndo = true
	passou = true
	if Rede.cliente():
		_resta = Mosaico.duracao() + FOLGA + SOZINHO
	main.modo_foto.fechar()  # antes da pausa: fechar também solta o mundo
	main.fechar_telas()
	get_tree().paused = true
	Musica.querer("")
	if not main.cenas.mosaico.viu.is_connected(_eu_vi):
		main.cenas.mosaico.viu.connect(_eu_vi)
	main.cenas.tocar("irma", _fechou, not Rede.solo())


## Em cada tela: o grupo todo viu, a página queima.
func soltar() -> void:
	if correndo:
		main.cenas.mosaico.soltar()


func _fechou() -> void:
	correndo = false
	get_tree().paused = false


func _eu_vi() -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, "viu_cena", [])
	else:
		viu(Rede.meu_id())


## Anfitrião: `id` terminou de ver.
func viu(id: int) -> void:
	_vendo.erase(id)


func _process(delta: float) -> void:
	if not correndo:
		if not (_adiantou or passou or main.is_night) and main.state == "playing" and main.phase_left < ANTES and main.ordem.noite_da_irma():
			_adiantou = true
			if main.cenas.passa("irma"):
				Mosaico.adiantar()
		return
	# uma janela que se feche por baixo da página não solta o mundo
	get_tree().paused = true
	if Rede.cliente():
		_resta -= delta
		if _resta <= 0.0:
			soltar()
		return
	if _vendo.is_empty() and _resta <= 0.0:
		return
	_resta -= delta
	for id in _vendo.keys():
		if id != Rede.meu_id() and not id in Rede.convidados():
			_vendo.erase(id)
	if _vendo.is_empty() or _resta <= 0.0:
		_vendo = {}
		_resta = 0.0
		main.ordem.mostrar("cena", Vector3.ZERO, [false])
