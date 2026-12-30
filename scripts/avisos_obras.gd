## Avisos em cima das construções da vila: a seta mostra que já há material para melhorar; o martelo, que a obra
## está estragada (aceso = dá para consertar agora, apagado = falta material); o caixote, que a torre está sem munição ou
## quase (aceso = há munição guardada para pôr nela). O minimapa usa a mesma lista.
## Só visual: cada PC calcula com o estoque e os níveis que já recebe da rede.
extends Node

const Util = preload("res://scripts/util.gd")
const ICONES := {"melhoria": preload("res://assets/interface/mapa/melhoria.png"), "conserto": preload("res://assets/interface/mapa/conserto.png"),
	"municao": preload("res://assets/interface/mapa/municao.png")}
## De quanto em quanto tempo a lista é refeita (segundos).
const INTERVALO := 0.4
## Abaixo desta fração da vida o portão, o muro ou a torre pede conserto.
const FERIDO := 0.9
## Trechos de muro estragados mais pertos que isto um do outro dividem o mesmo martelo.
const JUNTAR := 7.0
## Trecho a mais de uns 40° de todos os portões (cosseno do ângulo): está no meio, entre dois deles.
const MEIO_DO_VAO := 0.77
const LADO := 1.1
const LONGE := 60.0
const APAGADO := Color(0.62, 0.6, 0.6, 0.85)

var main
## [{"no": Node3D, "melhoria": bool, "conserto": bool, "pode": bool (há material para o conserto), "alto": float,
##   "municao": bool, "tem": bool (há munição guardada)}] (as duas últimas, só nas torres)
var lista: Array = []
var _tempo := 0.0
var _t := 0.0
var _placas: Array[Sprite3D] = []


func _process(delta: float) -> void:
	if main == null or main.bell == null or main.player == null:
		return
	_t += delta
	_tempo -= delta
	if _tempo <= 0.0:
		_tempo = INTERVALO
		atualizar()
	_mostrar()


## Refaz a lista de avisos.
func atualizar() -> void:
	lista.clear()
	if main.state != "playing" or main.preparo:
		return
	var pode: bool = Game.can_pay(main.custo_conserto())
	_por(main.bell, 3.6)
	_por(main.forge, 4.6)
	_por(main.nena, 3.2)
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre":
			_por(s, float(s.topo) + 1.6, main.torre_ferida(s), Game.can_pay(main.custo_conserto_torre(s)))
			if main.municao.pede(s):
				if lista.is_empty() or lista[-1]["no"] != s:
					lista.append({"no": s, "melhoria": false, "conserto": false, "pode": false, "alto": float(s.topo) + 1.6})
				lista[-1].merge({"municao": true, "tem": main.municao.ha_para(s)})
		elif Game.PRODUTORAS.has(s.kind):
			_por(s, 6.4)
	# terreno da Serraria ou da Pedreira parada: seta quando já há material para ativar
	for k in main.lotes:
		if main.lotes[k].visible and main.motivo_produtora(k) == "" and Game.can_pay(main.build_cost(k, main.player)):
			lista.append({"no": main.lotes[k], "melhoria": true, "conserto": false, "pode": pode, "alto": 6.4})
	for g in get_tree().get_nodes_in_group("portoes"):
		_por(g, 4.0 if g.caido() else 7.8, estragado(g), pode)
	_muros(pode)


func estragado(m) -> bool:
	return m.health < m.max_health * FERIDO


## Há material (e colossos vencidos) para o próximo nível desta obra?
func da_para_melhorar(no) -> bool:
	var prox: Dictionary = main.info_melhoria(no).get("prox", {})
	return not prox.is_empty() and main.colossos_para_oficina(prox) <= 0 and Game.can_pay(prox["custo"])


func _por(no, alto: float, ruim: bool = false, pode: bool = false) -> void:
	if no == null or not is_instance_valid(no) or not no.visible:
		return
	# portão no chão: primeiro o conserto
	var sobe: bool = not (no.is_in_group("portoes") and no.caido()) and da_para_melhorar(no)
	if sobe or ruim:
		lista.append({"no": no, "melhoria": sobe, "conserto": ruim, "pode": pode, "alto": alto})


## Muralha: um martelo por pedaço estragado e uma seta só (ela sobe inteira), no trecho entre portões mais perto.
func _muros(pode: bool) -> void:
	var portoes := get_tree().get_nodes_in_group("portoes")
	var postos: Array = []
	var inteiro = null
	var perto := INF
	for m in get_tree().get_nodes_in_group("muralha"):
		if m.portao:
			continue
		if estragado(m):
			if not postos.any(func(o): return Util.flat_dist(o.global_position, m.global_position) < JUNTAR):
				postos.append(m)
				lista.append({"no": m, "melhoria": false, "conserto": true, "pode": pode, "alto": 3.8})
			continue
		# só os trechos do meio do caminho entre dois portões, para a seta não correr atrás do jogador
		var d: Vector3 = m.global_position.normalized()
		if portoes.any(func(g): return d.dot(g.dir) > MEIO_DO_VAO):
			continue
		var dist := Util.flat_dist(m.global_position, main.player.global_position)
		if dist < perto:
			perto = dist
			inteiro = m
	if inteiro == null or main.muralha_nivel >= Game.MURALHA.size():
		return
	if Game.can_pay(main.custo_vila(Game.MURALHA[main.muralha_nivel]["custo"])):
		lista.append({"no": inteiro, "melhoria": true, "conserto": false, "pode": pode, "alto": 3.8})


func _mostrar() -> void:
	var n := 0
	if not (main.camera_cena or main.camera_foto):
		var foco: Vector3 = main.foco_da_camera()  # a câmera pode estar mostrando uma obra longe do personagem (espiada.gd)
		for a in lista:
			if not is_instance_valid(a["no"]) or Util.flat_dist(a["no"].global_position, foco) > LONGE:
				continue
			var tipos := ["municao", "melhoria", "conserto"].filter(func(t) -> bool: return a.get(t, false))
			for i in tipos.size():
				_placa(n, a, tipos[i], i - (tipos.size() - 1) * 0.5)
				n += 1
	for i in range(n, _placas.size()):
		_placas[i].visible = false


func _placa(i: int, a: Dictionary, tipo: String, lado: float) -> void:
	while _placas.size() <= i:
		var s := Sprite3D.new()
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.no_depth_test = true
		s.render_priority = 5
		add_child(s)
		_placas.append(s)
	var p := _placas[i]
	var tex: Texture2D = ICONES[tipo]
	p.texture = tex
	p.pixel_size = LADO / tex.get_height()
	p.offset = Vector2(lado * tex.get_width(), 0)
	var aceso: bool = tipo == "melhoria" or (a["tem"] if tipo == "municao" else a["pode"])
	p.modulate = Color.WHITE if aceso else APAGADO
	# aceso flutua; apagado fica parado
	p.global_position = a["no"].global_position + Vector3(0, a["alto"] + (0.18 * sin(_t * 3.0) if aceso else 0.0), 0)
	p.visible = true
