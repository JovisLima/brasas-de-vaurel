## Um jogador no palco do lobby: o personagem dele com a classe, a roupa, a arma (nas costas) e a capa que o cartão da
## sala diz (sala.gd), em cima do pedestal. Tem os mesmos nomes de variável do player.gd que os mascotes e as telas da conta
## leem (oficio, weapon_id, facing, mascote...), para elas servirem aqui sem saber que estão no lobby.
extends Node3D

const Boneco = preload("res://scripts/boneco.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Gestos = preload("res://scripts/gestos_lobby.gd")
const Postura = preload("res://scripts/postura_lobby.gd")

## O que muda o visual: só com uma destas diferente o personagem é montado de novo.
const VISUAL := ["oficio", "personagem", "pele", "cor", "capa", "pintura", "conjunto", "arma", "armadura", "escudo"]

var main
var peer_id := 1
var oficio := ""
var weapon_id := "maos"
var armor_id := "nenhuma"
var traje := ""
var pele := "adventurer"
var cor := ""
var capa := ""
var pintura := ""
var conjunto := ""
var personagem := ""
var com_escudo := true
var mascote := ""
var mascote_fase := 0
var titulo := ""
var nome_lobby := ""
var pronto_lobby := false
var facing := Vector3(0, 0, 1)
var nivel := 1
var arvore: Array = []

## Qual dos lugares do palco é o dele (palco_lobby.LUGARES).
var lugar := 0
## Giro pedido por quem arrasta o personagem (rad), somado à pose de frente.
var giro := 0.0
var visual: Node3D
var corpo: Node3D
var pose
var gestos
var postura
## Como ele espera em pé (postura_lobby.POSTURAS), escolhido pelo palco para ninguém ficar igual ao vizinho.
var jeito := "solta"
var espelha := false
var _chave := ""
var _chave_corpo := ""


## Atualiza com o cartão da sala. Devolve true quando o visual mudou (para o palco soltar as faíscas da troca).
func vestir(id: int, c: Dictionary) -> bool:
	peer_id = id
	nome_lobby = String(c.get("nome", ""))
	titulo = String(c.get("titulo", ""))
	mascote = String(c.get("mascote", ""))
	mascote_fase = int(c.get("mascote_fase", 0))
	pronto_lobby = bool(c.get("pronto", false))
	oficio = String(c.get("oficio", ""))
	personagem = String(c.get("personagem", ""))
	pele = String(c.get("pele", "adventurer"))
	cor = String(c.get("cor", ""))
	capa = String(c.get("capa", ""))
	pintura = String(c.get("pintura", ""))
	conjunto = String(c.get("conjunto", ""))
	weapon_id = String(c.get("arma", "maos"))
	armor_id = String(c.get("armadura", "nenhuma"))
	com_escudo = bool(c.get("escudo", true))
	var chave := ""
	var chave_corpo := ""
	for k in VISUAL:
		chave += "%s|" % c.get(k, "")
		chave_corpo += "%s|" % (VisualJogador.codigo_do_corpo(personagem) if k == "personagem" else c.get(k, ""))
	if chave == _chave:
		return false
	_chave = chave
	if chave_corpo == _chave_corpo and corpo != null and corpo.has_meta("personagem"):
		VisualJogador.por_adornos(corpo, VisualJogador.de_codigo(personagem))  # só a barba ou um adorno: troca na hora
		return true
	_chave_corpo = chave_corpo
	_montar()
	return true


func _montar() -> void:
	if visual != null:
		remove_child(visual)
		visual.queue_free()
	visual = Node3D.new()
	add_child(visual)
	var r := Boneco.montar(visual, {
		"oficio": oficio, "personagem": personagem, "pele": pele, "tinta": main.tinta_de(cor), "capa": capa,
		"pintura": pintura, "conjunto": conjunto, "arma": weapon_id, "armadura": armor_id, "escudo": com_escudo, "nas_costas": true,
	})
	corpo = r["corpo"]
	pose = r["pose"]
	postura = Postura.prender(pose, peer_id * 7 + lugar)
	gestos = Gestos.prender(pose)
	if postura != null:
		postura.gestos = gestos
	posar(jeito, espelha, false)


## `quieto`: olha para a câmera e só respira (o rosto visto de perto).
func posar(qual: String, espelhado: bool, quieto: bool) -> void:
	jeito = qual
	espelha = espelhado
	if postura != null:
		postura.qual = qual
		postura.espelha = espelhado
		postura.quieto = quieto


## Emote: o gesto da lista de gestos_lobby.gd.
func acenar(qual: int) -> void:
	if gestos != null:
		gestos.tocar(qual)


## Lugar da cabeça (m, no mundo), para o nome em cima.
func topo() -> Vector3:
	return global_position + Vector3(0, Boneco.ALTURA + 0.12, 0)


func _process(delta: float) -> void:
	if visual == null:
		return
	facing = Vector3(sin(rotation.y + giro), 0, cos(rotation.y + giro))
	# o modelo olha para -Z: meia volta para ficar de frente para a câmera
	visual.rotation.y = lerp_angle(visual.rotation.y, PI + giro, 1.0 - exp(-delta * 9.0))
	visual.position.y = gestos.pulo() if gestos != null else 0.0
