## Quem está no lobby de Vaurel na mesma rede (casa, lan house ou rede virtual). Cada lobby diz que existe por UDP a
## cada 2 s e ouve os outros: dá para entrar na sala de um deles ou mandar um convite, que aparece na tela dele.
## Só liga para quem joga em grupo: abrir a porta faz o Windows perguntar se o jogo pode usar a rede.
extends Node

const Sala = preload("res://scripts/sala.gd")
const PORTA := 24681
## Duas janelas do jogo no mesmo computador usam portas vizinhas.
const PORTAS := 3
const AVISO_S := 2.0
## Sem notícias por este tempo, o vizinho sai da lista.
const SOME_S := 6.5
const MARCA := "vaurel-lobby"
const ABERTA := 1
const CHEIA := 2

signal mudou
signal convidado(nome: String, ip: String)

var main
## id do vizinho -> {"nome", "ip", "porta", "sala" (0 sozinho, ABERTA ou CHEIA), "quantos", "ate"}
var vistos := {}
## Para onde o aviso vai (o teste usa só este computador).
var destino := "255.255.255.255"
var _udp: PacketPeerUDP
var _eu := "%08x" % randi()
var _aviso := 0.0


func ligado() -> bool:
	return _udp != null


func ligar() -> void:
	if _udp != null:
		return
	var u := PacketPeerUDP.new()
	for i in PORTAS:
		if u.bind(PORTA + i) == OK:
			u.set_broadcast_enabled(true)
			_udp = u
			_aviso = 0.0
			return


func parar() -> void:
	if _udp != null:
		_udp.close()
	_udp = null
	vistos = {}


func _exit_tree() -> void:
	parar()


## Salas em que dá para entrar e jogadores sozinhos que dá para chamar: [[id, vizinho], ...].
func lista(com_sala: bool) -> Array:
	var r: Array = []
	for id in vistos:
		if (int(vistos[id]["sala"]) == ABERTA) if com_sala else (int(vistos[id]["sala"]) == 0):
			r.append([id, vistos[id]])
	return r


## Chama o vizinho para a minha sala.
func convidar(id: String) -> void:
	if _udp != null and vistos.has(id):
		_udp.set_dest_address(vistos[id]["ip"], int(vistos[id]["porta"]))
		_udp.put_packet(_pacote("convite"))


func _pacote(tipo: String) -> PackedByteArray:
	var sala := 0
	if Rede.host():
		sala = CHEIA if Rede.sala.cheia() else ABERTA
	elif Rede.cliente():
		sala = CHEIA  # quem está na sala de outro não tem como receber ninguém
	return JSON.stringify({"m": MARCA, "p": Sala.PROTOCOLO, "t": tipo, "id": _eu, "nome": main.lobby.nome_da_conta(), "sala": sala, "n": Rede.sala.quantos()}).to_utf8_buffer()


func _process(delta: float) -> void:
	if _udp == null:
		return
	_aviso -= delta
	if _aviso <= 0.0:
		_aviso = AVISO_S
		for i in PORTAS:
			_udp.set_dest_address(destino, PORTA + i)
			_udp.put_packet(_pacote("aqui"))
	var novo := false
	while _udp.get_available_packet_count() > 0:
		var dados := _udp.get_packet()
		novo = _ler(dados, _udp.get_packet_ip(), _udp.get_packet_port()) or novo
	var agora := Time.get_ticks_msec()
	for id in vistos.keys():
		if agora > int(vistos[id]["ate"]):
			vistos.erase(id)
			novo = true
	if novo:
		mudou.emit()


## Um aviso de fora. Só vale o que tem a cara certa: qualquer programa da rede pode escrever nesta porta.
func _ler(dados: PackedByteArray, ip: String, porta: int) -> bool:
	if dados.size() > 512:
		return false
	var d = JSON.parse_string(dados.get_string_from_utf8())
	if not d is Dictionary or String(d.get("m", "")) != MARCA or int(d.get("p", 0)) != Sala.PROTOCOLO:
		return false
	var id := String(d.get("id", "")).substr(0, 8)
	if id == "" or id == _eu:
		return false
	var nome := String(d.get("nome", "")).strip_edges().substr(0, Sala.MAX_NOME)
	if String(d.get("t", "")) == "convite":
		convidado.emit(nome, ip)
		return false
	var v := {"nome": nome if nome != "" else Sala.NOME_PADRAO, "ip": ip, "porta": porta, "sala": clampi(int(d.get("sala", 0)), 0, CHEIA), "quantos": clampi(int(d.get("n", 1)), 1, 6)}
	var antes: Dictionary = vistos.get(id, {}).duplicate()
	antes.erase("ate")
	var mudanca := antes != v
	v["ate"] = Time.get_ticks_msec() + int(SOME_S * 1000.0)
	vistos[id] = v
	return mudanca
