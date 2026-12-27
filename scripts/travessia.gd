## Travessia para as ilhas (Geleira do Vento e Campo de Cinzas, do outro lado do mar):
## - Balsa: um cais de cada lado da água. Na primeira vez é preciso consertar a balsa (madeira e
##   pedra, vale para o grupo todo e para a temporada); depois é só atravessar, montado: a balsa é pesada e
##   quem puxa a corda é o bicho domado (ver montarias.gd).
## - Pedra-Portal: na ilha há uma pedra apagada. Acesa com brasa, ela passa a ligar a ilha à pedra
##   gêmea na vila (ida e volta num instante).
## O estado fica em Game.unlocks ("balsa:<bioma>", "portal:<bioma>"), que já vai no salvamento e na rede.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")
## Quanto a Pedra-Portal pode virar para os lados (radianos): a câmera olha do sul e o portal tem de aparecer.
const PORTAL_GIRO := 0.55

const CUSTO_BALSA := {"madeira": 25, "pedra": 10}
const CUSTO_PORTAL := {"brasa": 8}
## Bote das ilhotas (um cais na ilhota e outro na terra mais perto).
const CUSTO_BOTE := {"madeira": 12}
const MADEIRA := Color(0.42, 0.3, 0.2)

var main
## Por ilha (bioma): {"nome", "cais_c", "cais_i", "portal_ilha", "portal_vila", "barcos": [Node3D, Node3D]}
var ilhas := {}
var _estado := ""
var _t := 0.0


class Ponto extends Node3D:
	var hit_radius := 1.6


func montar() -> void:
	for il in main.relevo.ilhas:
		if il["trilha"] == null:
			continue
		var id := String(il["bioma"])
		var de: Vector3 = il["trilha"][0]
		var ate: Vector3 = il["trilha"][1]
		var dir := (ate - de)
		dir.y = 0.0
		var comp := dir.length()
		dir = dir / comp
		var lado := Vector3(-dir.z, 0, dir.x)
		# onde a trilha entra e sai da água
		var entra := -1.0
		var sai := -1.0
		var k := 0.0
		while k < comp:
			if main.relevo.no_mar(de + dir * k):
				if entra < 0.0:
					entra = k
				sai = k
			k += 1.0
		if entra < 0.0:
			continue
		var c := {"nome": il["nome"], "barcos": []}
		# os cais ficam na beira do vau (a descida suave da trilha até a água), ao lado do caminho
		var p_c := _beira(de + lado * 3.6, dir, entra + 6.0, -1.0)
		var p_i := _beira(de + lado * 3.6, dir, sai - 6.0, 1.0)
		c["cais_c"] = _cais(id, "cais_c", p_c, dir, c)
		c["cais_i"] = _cais(id, "cais_i", p_i, -dir, c)
		var centro: Vector3 = il["centro"]
		var para_vila := (Vector3.ZERO - centro).normalized()
		var lado_i := Vector3(-para_vila.z, 0, para_vila.x)
		c["portal_ilha"] = _portal(id, "portal_ilha", centro + para_vila * 17.0 - lado_i * 9.0, "Pedra-Portal")
		var na_vila := Vector3(centro.x, 0, centro.z).normalized() * 29.0
		c["portal_vila"] = _portal(id, "portal_vila", na_vila, "Portal para %s" % il["nome"])
		ilhas[id] = c
	_montar_ilhotas()
	_atualizar()


## A travessia mais curta da ilhota até uma terra: [direção, onde começa a água, onde volta a terra].
## Com `exigente`, só chega em chão firme e pouco inclinado.
func _rota_do_bote(centro: Vector3, raio: float, exigente: bool) -> Array:
	var relevo = main.relevo
	var melhor := INF
	var escolha := []
	for k in 72:
		var a := TAU * k / 72.0
		var dir := Vector3(cos(a), 0, sin(a))
		var agua := -1.0
		var terra := -1.0
		var t := 2.0
		while t < raio + 260.0:
			var p := centro + dir * t
			if Vector2(p.x, p.z).length() > main.MAPA_RAIO - 6.0:
				break
			if relevo.no_mar(p):
				if agua < 0.0:
					agua = t
			elif agua > 0.0 and relevo.dist_terra(p, relevo.terra_de(p)) < 0.0:
				# chegou numa das cinco terras (outra ilhota no caminho não conta)
				terra = t
				break
			t += 1.0
		if agua < 0.0 or terra < 0.0:
			continue
		var chega := centro + dir * (terra + 4.0)
		if exigente and (main.altura(chega) < RelevoScript.MAR_NIVEL + 1.0 or relevo.inclinacao(chega) > 0.3):
			continue
		if terra - agua < melhor:
			melhor = terra - agua
			escolha = [dir, agua, terra]
	return escolha


## Ilhotas: o bote sai da beira de terra mais perto (a travessia mais curta) até a ilhota.
func _montar_ilhotas() -> void:
	var relevo = main.relevo
	for il in relevo.ilhotas:
		var centro: Vector3 = il["centro"]
		var raio: float = il["raio"]
		var escolha := _rota_do_bote(centro, raio, true)
		if escolha.is_empty():
			escolha = _rota_do_bote(centro, raio, false)
		if escolha.is_empty():
			continue
		var id := String(il["id"])
		var dir: Vector3 = escolha[0]
		var c := {"nome": il["nome"], "barcos": [], "bote": true}
		c["cais_i"] = _cais(id, "cais_i", centro + dir * (float(escolha[1]) - 3.0), dir, c)
		c["cais_c"] = _cais(id, "cais_c", centro + dir * (float(escolha[2]) + 3.0), -dir, c)
		ilhas[id] = c


## Anda pela trilha a partir de `k` (para trás se sentido < 0) até achar chão seco logo acima da água.
func _beira(origem: Vector3, dir: Vector3, k: float, sentido: float) -> Vector3:
	var p := origem + dir * k
	for i in 80:
		if main.altura(p) > RelevoScript.MAR_NIVEL + 0.5:
			return p
		p += dir * sentido * 0.5
	return p


## Lugares que o cenário e os recursos não podem cobrir.
func pontos_ocupados() -> Array:
	var r: Array = []
	for id in ilhas:
		for k in ["cais_c", "cais_i", "portal_ilha", "portal_vila"]:
			if ilhas[id].has(k):
				r.append(ilhas[id][k].global_position)
	return r


func estacoes() -> Array:
	var r: Array = []
	for id in ilhas:
		for k in ["cais_c", "cais_i", "portal_ilha", "portal_vila"]:
			if ilhas[id].has(k):
				r.append(ilhas[id][k])
	return r


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("travessia")


func balsa_pronta(id: String) -> bool:
	return Game.unlocks.has("balsa:" + id)


func portal_aceso(id: String) -> bool:
	return Game.unlocks.has("portal:" + id)


func custo(id: String) -> Dictionary:
	return CUSTO_BOTE if ilhas[id].get("bote", false) else CUSTO_BALSA


func texto_prompt(n) -> String:
	var id := String(n.get_meta("ilha"))
	var nome: String = ilhas[id]["nome"]
	if ilhas[id].get("bote", false):
		if not balsa_pronta(id):
			return "F: consertar o bote (%s)" % Game.cost_str(CUSTO_BOTE)
		return "F: remar até %s" % nome if String(n.get_meta("travessia")) == "cais_c" else "F: remar de volta"
	match String(n.get_meta("travessia")):
		"cais_c":
			return "F: atravessar de balsa para %s" % nome if balsa_pronta(id) else "F: consertar a balsa (%s)" % Game.cost_str(CUSTO_BALSA)
		"cais_i":
			return "F: voltar de balsa" if balsa_pronta(id) else "F: consertar a balsa (%s)" % Game.cost_str(CUSTO_BALSA)
		"portal_ilha":
			return "F: voltar à vila pela Pedra-Portal" if portal_aceso(id) else "F: acender a Pedra-Portal (%s)" % Game.cost_str(CUSTO_PORTAL)
		"portal_vila":
			return "F: ir para %s pelo portal" % nome if portal_aceso(id) else "Portal apagado: acenda a pedra gêmea em %s" % nome
	return ""


func interagir(who, n) -> void:
	var id := String(n.get_meta("ilha"))
	var c: Dictionary = ilhas[id]
	var nome: String = c["nome"]
	match String(n.get_meta("travessia")):
		"cais_c", "cais_i":
			var ida := String(n.get_meta("travessia")) == "cais_c"
			var bote: bool = c.get("bote", false)
			if not balsa_pronta(id):
				var txt := ("Um bote velho, com o fundo rachado, aponta para %s.\nConsertar custa %s e vale para todo o grupo nesta temporada." if bote else "A balsa para %s está furada e com a corda podre.\nConsertar custa %s e vale para todo o grupo nesta temporada.") % [nome, Game.cost_str(custo(id))]
				main.menu.open("Cais do bote" if bote else "Cais da balsa", txt, [
					main._opt("Consertar o bote" if bote else "Consertar a balsa", Game.can_pay(custo(id)), consertar.bind(id), Color(1.0, 0.85, 0.55)),
					main._opt("Agora não", true, Callable()),
				])
				return
			if not bote and not who.montado:
				main.menu.open("Cais da balsa", "A balsa é pesada demais para ir no remo. Venha montado num bicho domado (%s) que ele puxa a corda até o outro lado." % Game.tecla("montar"), [main._opt("Entendi", true, Callable())])
				return
			main.menu.open("Cais do bote" if bote else "Cais da balsa", "Atravessar o braço de mar %s?" % ("até %s" % nome if ida else "de volta"), [
				main._opt("Atravessar", true, atravessar.bind(who, id, ida), Color(0.7, 0.85, 1.0)),
				main._opt("Ficar", true, Callable()),
			])
		"portal_ilha":
			if not portal_aceso(id):
				main.menu.open("Pedra-Portal", "Uma pedra antiga, gêmea de outra na vila. Com brasa ela acende de novo e liga %s à vila.\nCusta %s." % [nome, Game.cost_str(CUSTO_PORTAL)], [
					main._opt("Acender a pedra", Game.can_pay(CUSTO_PORTAL), acender.bind(id), Color(1.0, 0.6, 0.3)),
					main._opt("Agora não", true, Callable()),
				])
				return
			main.menu.open("Pedra-Portal", "Voltar para a vila?", [
				main._opt("Voltar à vila", true, teleportar_portal.bind(who, id, false), Color(1.0, 0.7, 0.4)),
				main._opt("Ficar", true, Callable()),
			])
		"portal_vila":
			if not portal_aceso(id):
				main.menu.open("Portal apagado", "Este portal só acende quando alguém acender a Pedra-Portal gêmea, lá em %s.\nAté lá, o jeito é ir de balsa." % nome, [main._opt("Entendi", true, Callable())])
				return
			main.menu.open("Portal", "Ir para %s?" % nome, [
				main._opt("Atravessar o portal", true, teleportar_portal.bind(who, id, true), Color(1.0, 0.7, 0.4)),
				main._opt("Ficar", true, Callable()),
			])


func consertar(id: String) -> void:
	if balsa_pronta(id) or not Game.pay_cost(custo(id)):
		return
	Game.unlocks["balsa:" + id] = true
	Fx.play("construir")
	main.aviso_para_todos(("O bote para %s está pronto!" if ilhas[id].get("bote", false) else "A balsa para %s está pronta!") % ilhas[id]["nome"], true)
	_atualizar()


func acender(id: String) -> void:
	if portal_aceso(id) or not Game.pay_cost(CUSTO_PORTAL):
		return
	Game.unlocks["portal:" + id] = true
	Fx.play("forja")
	main.aviso_para_todos("A Pedra-Portal de %s acendeu: o portal da vila leva até lá." % ilhas[id]["nome"], true)
	_atualizar()


func atravessar(who, id: String, ida: bool) -> void:
	var c: Dictionary = ilhas[id]
	var destino: Node3D = c["cais_i"] if ida else c["cais_c"]
	Fx.play_em("agua", who.global_position, -6.0)
	_remada(c["cais_c"] if ida else c["cais_i"])
	_teleportar(who, destino.global_position + destino.get_meta("terra") * 3.0 + Vector3(0, 0.6, 0))
	# a câmera ainda está do outro lado: o respingo da chegada espera por ela
	get_tree().create_timer(0.15).timeout.connect(_remada.bind(destino))


## A balsa bate na água, ao lado do cais.
func _remada(cais: Node3D) -> void:
	if is_instance_valid(cais):
		var p := cais.to_global(Vector3(2.7, 0, -6.4))
		Agua.respingo(main, Vector3(p.x, RelevoScript.MAR_NIVEL, p.z), 2.0)


func teleportar_portal(who, id: String, ida: bool) -> void:
	var c: Dictionary = ilhas[id]
	var destino: Node3D = c["portal_ilha"] if ida else c["portal_vila"]
	var aqui := destino.global_position
	# sai pela frente da pedra, à vista da câmera; se ali for água ou barranco, para o lado da vila
	var chega := aqui + destino.global_transform.basis.z * 2.3
	if main.relevo.no_mar(chega, 1.0) or absf(main.altura(chega) - aqui.y) > 1.2:
		var frente := Vector3(-aqui.x, 0, -aqui.z)
		chega = aqui + (frente.normalized() if frente.length() > 0.1 else Vector3.FORWARD) * 2.5
	_teleportar(who, chega + Vector3(0, 0.6, 0))


func _teleportar(who, pos: Vector3) -> void:
	pos.y = maxf(pos.y, main.altura(pos) + 0.6)
	who.global_position = pos
	who.velocity = Vector3.ZERO
	if who.remoto:
		who.alvo_pos = pos
		Rede.teleportar.rpc_id(who.peer_id, pos)


func _process(delta: float) -> void:
	_t += delta
	# a balsa balança na água
	for id in ilhas:
		for b in ilhas[id]["barcos"]:
			b.rotation.z = sin(_t * 1.3 + b.position.x) * (0.05 if balsa_pronta(id) else 0.0)
			b.position.y = b.get_meta("y") + sin(_t * 1.7 + b.position.z) * 0.06
	# no convidado o conserto chega pela rede: confere de vez em quando
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_atualizar()


func _atualizar() -> void:
	var e := ""
	for id in ilhas:
		e += "%s%s%s" % [id, balsa_pronta(id), portal_aceso(id)]
	if e == _estado:
		return
	var primeira := _estado == ""
	_estado = e
	for id in ilhas:
		var c: Dictionary = ilhas[id]
		for b in c["barcos"]:
			var pronta := balsa_pronta(id)
			b.get_node("Inteira").visible = pronta
			b.get_node("Quebrada").visible = not pronta
		for k in ["portal_ilha", "portal_vila"]:
			if not c.has(k):
				continue
			c[k].get_node("Veu").abrir(portal_aceso(id), not primeira)


# ---------------------------------------------------------------- montagem

## Altura do tablado do cais do Tripo, em fração da altura do modelo (o resto são as estacas).
const CAIS_TABUA := 0.62


## Cais de tábuas que entra na água, com postes e a balsa amarrada (inteira ou furada).
func _cais(id: String, tipo: String, pos: Vector3, para_agua: Vector3, c: Dictionary) -> Node3D:
	var n := Ponto.new()
	n.hit_radius = 2.6
	n.set_meta("travessia", tipo)
	n.set_meta("ilha", id)
	n.set_meta("terra", -para_agua)
	n.set_meta("relevo", true)
	main.add_child(n)
	pos.y = maxf(main.altura(pos), RelevoScript.MAR_NIVEL + 0.3)
	n.global_position = pos
	n.rotation.y = Util.yaw_for(para_agua)
	var nivel: float = RelevoScript.MAR_NIVEL - pos.y
	# tábuas: do chão até 7 m água adentro (no local, -Z é para a água)
	# cais do Tripo (a ponta com o lampião vai para a água); as estacas afundam no mar
	var cais := Tripo.objeto(n, "trv_cais", Vector3(0, 0, 8.4), 0.0, 4000)
	cais.position += Vector3(0, nivel + 0.78 - float(cais.get_meta("altura")) * CAIS_TABUA, -3.0)
	# balsa
	var barco := Node3D.new()
	n.add_child(barco)
	barco.position = Vector3(2.7, nivel + 0.15, -4.5)
	barco.set_meta("y", barco.position.y)
	var inteira := Node3D.new()
	inteira.name = "Inteira"
	barco.add_child(inteira)
	# modelos do Tripo: bote nas ilhotas, balsa nas terras (inteira ou furada, até ser consertada)
	var bote: bool = c.get("bote", false)
	Tripo.objeto(inteira, "trv_bote" if bote else "trv_balsa", Vector3(0, 0, 4.2) if bote else Vector3(0, 0, 4.6)).position.y -= 0.25
	var quebrada := Node3D.new()
	quebrada.name = "Quebrada"
	barco.add_child(quebrada)
	var casco := Tripo.objeto(quebrada, "trv_bote" if bote else "trv_balsa_furada", Vector3(0, 0, 4.2) if bote else Vector3(0, 0, 4.6))
	casco.position.y -= 0.35
	quebrada.rotation = Vector3(0.12, 0.3, 0.2)
	if bote:
		Modelos.tingir(casco, Color(0.55, 0.5, 0.48))
	c["barcos"].append(barco)
	var placa := Util.sign_label(n, "Cais do bote" if c.get("bote", false) else "Cais da balsa", Vector3(0, 2.4, 1.0))
	placa.modulate = Color(0.75, 0.88, 1.0)
	return n


## Pedra-Portal: o arco de pedra, o portal de brasa (quando acesa) e uma placa.
func _portal(id: String, tipo: String, pos: Vector3, texto: String) -> Node3D:
	var n := Ponto.new()
	n.hit_radius = 1.4
	n.set_meta("travessia", tipo)
	n.set_meta("ilha", id)
	n.set_meta("relevo", true)
	main.add_child(n)
	pos.y = main.altura(pos)
	n.global_position = pos
	n.rotation.y = clampf(wrapf(Util.yaw_for(Vector3(-pos.x, 0, -pos.z).normalized()), -PI, PI), -PORTAL_GIRO, PORTAL_GIRO)
	# Pedra-Portal do Tripo: arco de pedra com runas, com a fresta virada para a frente
	Tripo.objeto(n, "trv_pedra_portal", Vector3(0, 3.6, 0), -0.257)
	VilaArteScript.largo_no_relevo(n, 2.5, main.relevo.altura_malha)
	# acesa, o portal de brasa se abre na frente da fresta (portal_vfx.gd)
	PortalVfx.criar(n, {"forma": PortalVfx.SOLTO, "meio": Vector2(0.86, 1.3), "cor": Color(1.0, 0.5, 0.2), "pos": Vector3(0, 1.62, 0.62), "piso": -1.62})
	Util.sign_label(n, texto, Vector3(0, 3.4, 0)).modulate = Color(1.0, 0.8, 0.6)
	return n
