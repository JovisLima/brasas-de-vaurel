## Pistas da história que vem depois do jogo ("Sob a Névoa"): há um sino tocando no fundo da névoa, e não é o nosso.
## - De noite, uma vez a cada três noites, ele se ouve ao longe, para os lados do mar (cada computador faz a mesma conta com
##   a semente da partida: no coop todos ouvem na mesma noite, sem nada pela rede);
## - o barqueiro fala dele, uma frase por viagem (travessia.gd pede com `do_barqueiro`);
## - o Tobias vende um pedaço de bronze de uma vila que ninguém conhece: o primeiro de cinco pedaços daquele sino. Não serve
##   para nada ainda. Um basta para o grupo, e ele fica na conta de cada um (Save.account["pedacos_sino"]);
## - os outros quatro (e este, para quem não o comprou) estão no último baú das Fendas Profundas, um por terra. A porta do fundo
##   tem uma vaga para cada (fim_do_fundo.gd).
## Textos em dialogos.gd. Som e figura feitos por tools/pistas_dlc.py.
extends Node

const Dialogos = preload("res://scripts/dialogos.gd")

## O pedaço do Tobias na conta, e a compra desta temporada em Game.unlocks (vai no salvamento e na rede).
const PEDACO := "alvorem"
const CHAVE := "pedaco_sino:" + PEDACO
## Terra (main.TERRAS) -> o pedaço dela.
const PEDACOS := {"sino": PEDACO, "bosque": "bosque", "cinzas": "cinzas", "gelo": "gelo", "charco": "charco"}
const CUSTO := {"pedra": 8, "sal": 2}

## Uma noite em cada tantas; e entre quantos segundos depois do anoitecer (a noite dura 3 min).
const NOITES := 3
const HORA := Vector2(50.0, 120.0)
## Metros da câmera, na direção do mar: perto o bastante para soar inteiro e só dizer de que lado vem.
const LADO := 24.0
const VOLUME := -5.0

var main
## Viagens de barca que já tiveram frase, nesta partida.
var prosa := 0
## Para os testes: quantas vezes o sino do fundo tocou.
var toques := 0
var _na_noite := -1.0
var _tocou := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	for id in PEDACOS.values():
		if Game.unlocks.has("pedaco_sino:" + id) and not na_conta(id):
			_guardar(id)
	_sino(delta)


# ---------------------------------------------------------------- o sino do fundo

## O sino se ouve na noite `n`? Uma, sorteada, de cada grupo de NOITES, fora as dos colossos.
func noite_de_sino(n: int) -> bool:
	var grupo := floori((n - 1) / float(NOITES))
	var livres := range(grupo * NOITES + 1, (grupo + 1) * NOITES + 1).filter(func(d): return not main.BOSS_NIGHTS.has(d))
	return not livres.is_empty() and livres[posmod(hash([int(main.semente), grupo, "sino"]), livres.size())] == n


func hora(n: int) -> float:
	return lerpf(HORA.x, HORA.y, posmod(hash([int(main.semente), n, "hora"]), 1000) / 1000.0)


func _sino(delta: float) -> void:
	if not main.is_night or main.state != "playing" or main.preparo:
		_na_noite = 0.0
		_tocou = false
		return
	_na_noite += delta
	# com um colosso vivo ninguém ouviria: espera ele cair
	if _tocou or _na_noite < hora(main.day) or not noite_de_sino(main.day) or main.colosso_da_vez() != null:
		return
	_tocou = true
	tocar()


func tocar() -> void:
	toques += 1
	var cam := get_viewport().get_camera_3d()
	var ouvido: Vector3 = cam.global_position if cam != null else main.player.global_position
	Fx.play_colosso("sino_fundo", ouvido + _para_o_mar() * LADO, VOLUME, 0.0)
	if toques == 1:
		main.hud.toast("Um sino tocou, longe, para os lados do mar. Não era o nosso.")


## De onde o Tobias vem: o mar aberto na frente do Cais do Sal.
func _para_o_mar() -> Vector3:
	var traco = main.caravana.traco
	var d := Vector3.RIGHT.rotated(Vector3.UP, posmod(int(main.semente), 628) / 100.0)
	if traco != null:
		d = (traco.entra.sample_baked(0.0) - main.player.global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 1.0 else Vector3.RIGHT


# ---------------------------------------------------------------- o barqueiro

## A frase desta viagem. Muda quando a barca sai, e não a cada vez que se abre a conversa.
func do_barqueiro() -> String:
	if tem_pedaco() and prosa % 3 == 1:
		return Dialogos.BARQUEIRO_BRONZE
	return Dialogos.BARQUEIRO[prosa % Dialogos.BARQUEIRO.size()]


# ---------------------------------------------------------------- o pedaço de bronze

func na_conta(id: String = PEDACO) -> bool:
	return id in meus_pedacos()


## Os que esta conta já achou, desta temporada ou de outra.
func meus_pedacos() -> Array:
	return Array(Save.account.get("pedacos_sino", []))


## O grupo já tem o pedaço? Sozinho vale o de outra temporada; no coop pode haver alguém que ainda não o tenha na conta.
func tem_pedaco() -> bool:
	return Game.unlocks.has(CHAVE) or (Rede.solo() and na_conta())


func _guardar(id: String) -> void:
	var l := meus_pedacos()
	l.append(id)
	Save.account["pedacos_sino"] = l
	Save.save_account()
	var fundo = main.masmorra.profundas
	if fundo != null and fundo.em_uso():
		fundo.achou_pedaco(id)
		var falta := PEDACOS.size() - l.size()
		main.hud.toast("Um pedaço do sino antigo: \"%s\". %s" % [Dialogos.PEDACOS[id][1], "Era o último dos cinco." if falta <= 0 else ("Falta 1." if falta == 1 else "Faltam %d." % falta)])


## O grupo achou o pedaço da terra `terra` (anfitrião): cada um guarda o seu quando a lista chega pela rede.
func achar(terra: String) -> void:
	Game.unlocks["pedaco_sino:" + String(PEDACOS.get(terra, PEDACO))] = true


## A frase gravada no sino, com o que esta conta já leu dela.
func frase() -> String:
	var l: PackedStringArray = []
	for id in Dialogos.PEDACOS:
		l.append(Dialogos.PEDACOS[id][1] if na_conta(id) else "(...)")
	return " ".join(l)


## A frase e onde está o resto dela.
func lista() -> String:
	var onde: PackedStringArray = []
	for id in Dialogos.PEDACOS:
		if not na_conta(id):
			onde.append(Dialogos.PEDACOS[id][0])
	var t := "Nos pedaços se lê: \"%s\"" % frase()
	if onde.is_empty():
		return t + "\nOs cinco estão no lugar."
	return t + "\nCada terra guarda um, no fundo das Fendas Profundas abertas nela. Falta: %s." % ", ".join(onde)


## O cartão dele na vitrine do Tobias.
func opcao() -> Dictionary:
	var nosso := tem_pedaco()
	var f := {"titulo": "Pedaço de bronze", "tipo": "Lembrança: fica na conta de todos do grupo", "texto": [["O que se vê", Dialogos.BRONZE_VISTO], ["O que o Tobias diz", Dialogos.BRONZE_TOBIAS]],
		"nota": "Ainda não serve para nada que se conheça."}
	var o: Dictionary = main._opt("Pedaço de bronze de Alvorém", not nosso and Game.can_pay(CUSTO), comprar, Color(0.85, 0.62, 0.35))
	o.merge({"nome": "Pedaço de bronze", "forma": "quadro", "imagem": "pedaco_bronze", "grupo": "Raridades desta visita", "estado": "já é seu" if nosso else "um só", "verbo": "Comprar", "ficha": f})
	if nosso:
		o["selo"] = "livre"
	else:
		o["custo"] = CUSTO
	return o


func comprar() -> void:
	if tem_pedaco():
		return
	if not Game.pay_cost(CUSTO):
		main.hud.toast("Falta material.")
		return
	Game.unlocks[CHAVE] = true
	Fx.play("sino_fundo", -10.0, 0.0, 1.5)
	main.aviso_para_todos("O pedaço de bronze de Alvorém agora é de vocês. Ele está frio e zumbe baixinho.", false)
	main._open_caravan(false)
