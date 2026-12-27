## Regras das armas elementais (uma por elemento, cada uma de um tipo que as outras não têm): a passiva de cada uma e a
## Especial e a Suprema das lendárias. Só no anfitrião (ou solo); quem chama é o player.gd (antes/depois do golpe) e o
## hab_arma.gd (usar). O que elas parecem (movimento, corte, efeito) fica em scripts/armas/<id>.gd (ver fichas.gd).
##   montante_caldeira  Caldeira: a lava transborda a cada 3 acertos
##   punhos_rocha       Casca de Pedra: proteção a cada 4 acertos
##   foice_nevoa        Ceifa: fere mais quem está no fim e colhe vida de quem cai
##   ancora_mare        Peso da Maré: puxa quem está em volta · Arrastão · Maré Funda
##   presas_eco         Eco: o golpe pula para os vizinhos · Passo do Eco · Coro de Trovões
##   arco_sentinela     Vigília: mais forte de longe · Flecha da Sentinela · Chuva de Vigília
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Combate = preload("res://scripts/combate.gd")
const Elementos = preload("res://scripts/elementos.gd")
const EstadosElementais = preload("res://scripts/estados_elementais.gd")

const CALDEIRA_CADA := 3
const CALDEIRA_RAIO := 2.4
const CALDEIRA_DANO := 0.6
const CASCA_CADA := 4
const CASCA_PROTEGE := 0.3
const CASCA_TEMPO := 4.0
const CEIFA_VIDA := 0.35
const CEIFA_DANO := 1.5
const CEIFA_CURA := 6.0
const PESO_CADA := 4
const PESO_RAIO := 5.0
const ECO_RAIO := 4.0
const ECO_DANO := 0.35
const ECO_SOZINHO := 0.2
const VIGILIA_MAIS := 0.4
const VIGILIA_LONGE := 12.0

## Arrastão: até onde a âncora vai, velocidade dela, meia largura, dano (vezes o da arma) e quanto demora a volta.
const ARRASTAO := {"alcance": 10.0, "vel": 24.0, "meia": 1.2, "dano": 1.8, "tonto": 1.0, "volta": 0.45}
## Maré Funda: raio, duração do redemoinho, batidas nele, dano de cada uma e da onda que quebra no fim.
const MARE_FUNDA := {"raio": 8.0, "dura": 2.5, "vezes": 5, "dano": 0.4, "fim": 2.5, "tonto": 1.5}
## Passo do Eco: distância, velocidade, meia largura, dano, e quando e com quanto o eco repete.
const PASSO := {"alcance": 7.0, "vel": 28.0, "meia": 1.2, "dano": 2.0, "eco": 0.45, "eco_dano": 1.0}
const CORO := {"raio": 7.0, "vezes": 6, "cada": 0.22, "dano": 5.0}
## Flecha da Sentinela: atravessa, congela (estados_elementais.gd) e estoura no fim (raio).
const FLECHA := {"alcance": 16.0, "vel": 26.0, "meia": 1.0, "dano": 2.2, "raio": 3.0}
const CHUVA := {"raio": 6.0, "dura": 3.0, "vezes": 6, "dano": 4.5, "longe": 14.0, "adiante": 6.0}


# ---------------------------------------------------------------- passivas

## Mexe no dano do golpe em cada alvo, antes de ele levar.
static func antes(p, alvo: Node3D, dmg: float) -> float:
	match String(p.weapon_id):
		"foice_nevoa":
			if float(alvo.health) < float(alvo.max_health) * CEIFA_VIDA:
				_visual(p, "ceifa", alvo.global_position, 1.0)
				return dmg * CEIFA_DANO
		"arco_sentinela":
			var longe := clampf((Util.flat_dist(alvo.global_position, p.global_position) - 2.0) / (VIGILIA_LONGE - 2.0), 0.0, 1.0)
			alvo.lentidao(1.0, 0.7)
			if longe > 0.6:
				_visual(p, "vigilia", alvo.global_position, longe)
			return dmg * (1.0 + VIGILIA_MAIS * longe)
	return dmg


## Depois que o golpe feriu todo mundo. `dmg` é o dano dele num alvo comum.
static func depois(p, acertos: Array, dmg: float) -> void:
	var vivos := acertos.filter(_vivo)
	match String(p.weapon_id):
		"montante_caldeira":
			p.hit_count += 1
			if p.hit_count % CALDEIRA_CADA == 0 and is_instance_valid(acertos[0]):
				var onde: Vector3 = acertos[0].global_position
				_visual(p, "transborda", onde, CALDEIRA_RAIO)
				for e in _em_volta(p, onde, CALDEIRA_RAIO):
					if e != acertos[0]:
						e.take_hit(dmg * CALDEIRA_DANO, p)
					_mal(e, "fogo", p)
		"punhos_rocha":
			p.hit_count += 1
			if p.hit_count % CASCA_CADA == 0 and (p.protecao_left <= 0.0 or p.protecao <= CASCA_PROTEGE):
				p.protecao = CASCA_PROTEGE
				p.protecao_left = maxf(p.protecao_left, CASCA_TEMPO)
				_visual(p, "casca_pedra", p.global_position, 1.0, CASCA_TEMPO)
		"foice_nevoa":
			for e in acertos:
				if is_instance_valid(e) and float(e.health) <= 0.0:
					if p.receber_cura(CEIFA_CURA):
						_visual(p, "colheita", e.global_position, 1.0, 0.0, [p.global_position])
		"ancora_mare":
			p.hit_count += 1
			if p.hit_count % PESO_CADA == 0:
				_visual(p, "peso_mare", p.global_position, PESO_RAIO)
				for e in _em_volta(p, p.global_position, PESO_RAIO):
					e.lentidao(2.0, 0.6)
					puxar(e, p.global_position, 1.7)
		"presas_eco":
			var centro = vivos[0] if not vivos.is_empty() else acertos[0]
			if not is_instance_valid(centro):
				return
			var de: Vector3 = centro.global_position
			var perto := _em_volta(p, de, ECO_RAIO).filter(func(e): return not e in acertos)
			perto.sort_custom(func(a, b): return Util.flat_dist(a.global_position, de) < Util.flat_dist(b.global_position, de))
			perto = perto.slice(0, 2)
			var ate: Array = perto.map(func(e): return e.global_position)
			_visual(p, "eco", de, 1.0, 0.0, [p.global_position, ate])
			if perto.is_empty() and acertos.size() == 1 and not vivos.is_empty():
				centro.take_hit(dmg * ECO_SOZINHO, p)
			for e in perto:
				e.take_hit(dmg * ECO_DANO, p)


# ---------------------------------------------------------------- Especial e Suprema

## Devolve false se a arma não é daqui. `dmg` já vem com os bônus do jogador.
static func usar(p, forte: bool, dmg: float) -> bool:
	match String(p.weapon_id):
		"ancora_mare":
			if forte:
				_mare_funda(p, dmg)
			else:
				_arrastao(p, dmg)
		"presas_eco":
			if forte:
				_coro(p, dmg)
			else:
				_passo_do_eco(p, dmg)
		"arco_sentinela":
			if forte:
				_chuva(p, dmg)
			else:
				_flecha(p, dmg)
		_:
			return false
	return true


## O que a mira desenha antes de soltar (mira_disparo.gd); vazio = não é disparo.
static func mira_de(arma: String, forte: bool) -> Dictionary:
	if forte:
		return {}
	var c: Dictionary = {"ancora_mare": ARRASTAO, "presas_eco": PASSO, "arco_sentinela": FLECHA}.get(arma, {})
	if c.is_empty():
		return {}
	var d := {"forma": "faixa", "alcance": c["alcance"], "meia": c["meia"], "cor": Game.WEAPONS[arma]["cor"]}
	if c.has("raio"):
		d["estoura"] = c["raio"]
	return d


## O jogador vai junto com a habilidade? No computador de quem joga (o convidado anda sozinho e o anfitrião só confere).
static func levar(p, forte: bool) -> void:
	if p.weapon_id == "presas_eco" and not forte:
		p.baluarte.investir(float(PASSO["alcance"]), float(PASSO["vel"]))
		p.esquiva_left = maxf(p.esquiva_left, float(PASSO["alcance"]) / float(PASSO["vel"]))


## A âncora voa na corrente, fere quem pega e volta trazendo todos para perto.
static func _arrastao(p, dmg: float) -> void:
	var de: Vector3 = p.global_position
	var dir := _rumo(p)
	var vai := float(ARRASTAO["alcance"]) / float(ARRASTAO["vel"])
	_visual(p, "arrastao", de, float(ARRASTAO["alcance"]), vai + float(ARRASTAO["volta"]), [dir, vai])
	var pegos: Array = await _varrer(p, de, dir, ARRASTAO, func(e, el, quem):
		e.take_hit(dmg * float(ARRASTAO["dano"]), quem, el)
		if _vivo(e):
			e.stun(float(ARRASTAO["tonto"])))
	var ate: Vector3 = p.global_position if is_instance_valid(p) and p.is_inside_tree() else de
	if ate.distance_to(de) > float(ARRASTAO["alcance"]):
		ate = de  # foi levado para longe com a âncora no ar: ela puxa para onde ele estava
	for e in pegos:
		if _vivo(e):
			puxar(e, ate, 1.8, 1.0, 0.85)


## O redemoinho prende e puxa; no fim a onda quebra em cima de todos.
static func _mare_funda(p, dmg: float) -> void:
	var main = p.main
	var el := Elementos.da_arma(p.weapon_id)
	var pos: Vector3 = p.global_position
	var raio := float(MARE_FUNDA["raio"])
	var vezes := int(MARE_FUNDA["vezes"])
	_visual(p, "mare_funda", pos, raio, float(MARE_FUNDA["dura"]))
	for i in vezes:
		if not await _espera(main, float(MARE_FUNDA["dura"]) / vezes):
			return
		for e in _no_raio(main, pos, raio):
			e.take_hit(dmg * float(MARE_FUNDA["dano"]), _quem(p), el)
			if _vivo(e):
				e.lentidao(0.8, 0.5)
				puxar(e, pos, 1.2, 0.5)
	_visual_em(main, el, "mare_quebra", pos, raio)
	for e in _no_raio(main, pos, raio):
		e.take_hit(dmg * float(MARE_FUNDA["fim"]), _quem(p), el)
		if _vivo(e):
			e.stun(float(MARE_FUNDA["tonto"]))


## Atravessa num relâmpago; o eco refaz o caminho logo depois.
static func _passo_do_eco(p, dmg: float) -> void:
	var main = p.main
	var de: Vector3 = p.global_position
	var dir := _rumo(p)
	var dura := float(PASSO["alcance"]) / float(PASSO["vel"])
	if p.remoto:
		p.esquiva_left = maxf(p.esquiva_left, dura + 0.15)  # ele já anda na tela dele; a folga é a da rede, como ao rolar
	else:
		levar(p, false)
	_visual(p, "passo_eco", de, float(PASSO["alcance"]), dura, [dir])
	await _varrer(p, de, dir, PASSO, func(e, el, quem): e.take_hit(dmg * float(PASSO["dano"]), quem, el), null, true)
	var foi := _ate_onde_foi(p, de, dir, float(PASSO["alcance"]))
	if not await _espera(main, float(PASSO["eco"]) - dura):
		return
	var volta := PASSO.duplicate()
	volta["alcance"] = foi
	_visual_em(main, "raio", "passo_eco_volta", de, foi, dura, [dir])
	await _varrer(p if is_instance_valid(p) else null, de, dir, volta, func(e, _el, quem): e.take_hit(dmg * float(PASSO["eco_dano"]), quem, "raio"), main)


## Seis ecos do jogador golpeiam em volta, um depois do outro; cada um fere todos os que estiverem no raio.
static func _coro(p, dmg: float) -> void:
	var main = p.main
	var pos: Vector3 = p.global_position
	var vezes := int(CORO["vezes"])
	_visual(p, "coro_trovoes", pos, float(CORO["raio"]), vezes * float(CORO["cada"]), [vezes])
	for i in vezes:
		if not await _espera(main, float(CORO["cada"])):
			return
		for e in _no_raio(main, pos, float(CORO["raio"])):
			e.take_hit(dmg * float(CORO["dano"]) / vezes, _quem(p), "raio")


static func _flecha(p, dmg: float) -> void:
	var main = p.main
	var de: Vector3 = p.global_position
	var dir := _rumo(p)
	var dura := float(FLECHA["alcance"]) / float(FLECHA["vel"])
	_visual(p, "flecha_sentinela", de, float(FLECHA["alcance"]), dura, [dir])
	var feridos: Array = await _varrer(p, de, dir, FLECHA, func(e, el, quem):
		e.take_hit(dmg * float(FLECHA["dano"]), quem, el)
		_mal(e, "gelo", quem))
	if not is_instance_valid(main) or not main.is_inside_tree():
		return
	var fim := de + dir * float(FLECHA["alcance"])
	_visual_em(main, "gelo", "flecha_estoura", fim, float(FLECHA["raio"]))
	for e in _no_raio(main, fim, float(FLECHA["raio"])):
		if not e in feridos:
			e.take_hit(dmg * float(FLECHA["dano"]), _quem(p), "gelo")
			_mal(e, "gelo", _quem(p))


static func _chuva(p, dmg: float) -> void:
	var main = p.main
	var onde := _alvo_da_chuva(p)
	var vezes := int(CHUVA["vezes"])
	_visual(p, "chuva_vigilia", onde, float(CHUVA["raio"]), float(CHUVA["dura"]), [p.global_position])
	for i in vezes:
		if not await _espera(main, float(CHUVA["dura"]) / vezes):
			return
		for e in _no_raio(main, onde, float(CHUVA["raio"])):
			e.take_hit(dmg * float(CHUVA["dano"]) / vezes, _quem(p), "gelo")


## O inimigo mais perto da linha da mira; sem nenhum, um ponto adiante.
static func _alvo_da_chuva(p) -> Vector3:
	var dir := _rumo(p)
	var melhor: Vector3 = p.global_position + dir * float(CHUVA["adiante"])
	var nota := 0.6
	for e in Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")):
		var ate: Vector3 = (e.global_position - p.global_position) * Vector3(1, 0, 1)
		if not _vivo(e) or ate.length() > float(CHUVA["longe"]) + float(e.hit_radius) or ate.length() < 0.1:
			continue
		var n := ate.normalized().dot(dir) - ate.length() * 0.01
		if n > nota:
			nota = n
			melhor = e.global_position
	return melhor


# ---------------------------------------------------------------- peças

## Puxa o inimigo até `sobra` metros de `ate` (`quanto`: fração do caminho). O empurrão dele freia 25 m/s², então
## v = raiz de 2 × 25 × distância. Colosso não sai do lugar e os pesados vêm só um pedaço (`pesado`).
static func puxar(e, ate: Vector3, sobra: float, quanto: float = 1.0, pesado: float = 0.5) -> void:
	if e.is_colossus or String(e.kind) == "boneco":
		return
	var d: Vector3 = (ate - e.global_position) * Vector3(1, 0, 1)
	var anda := maxf(0.0, d.length() - sobra - float(e.hit_radius)) * quanto * (pesado if e.kind in Combate.PESADOS else 1.0)
	e.knockback = d.normalized() * sqrt(50.0 * anda) if anda > 0.05 else Vector3.ZERO


## Põe o mal do elemento na hora, se ele ainda não o tem.
static func _mal(e, el: String, p) -> void:
	if _vivo(e) and (e.estados == null or not e.estados.ativos.has(el)):
		EstadosElementais.por(e, el, p)


static func _vivo(e) -> bool:
	return is_instance_valid(e) and not e.is_queued_for_deletion() and float(e.health) > 0.0


static func _quem(p):
	return p if is_instance_valid(p) and p.is_inside_tree() else null


static func _rumo(p) -> Vector3:
	var d: Vector3 = p.facing * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.01 else Vector3.FORWARD


static func _em_volta(p, onde: Vector3, raio: float) -> Array:
	return _no_raio(p.main, onde, raio)


static func _no_raio(main, onde: Vector3, raio: float) -> Array:
	return Util.no_andar(onde, main.get_tree().get_nodes_in_group("enemies")).filter(func(e): return _vivo(e) and Util.flat_dist(e.global_position, onde) - float(e.hit_radius) < raio)


## Espera no tempo do jogo (pausa junto). Devolve false se o mundo acabou no meio.
static func _espera(main, segundos: float) -> bool:
	if not is_instance_valid(main) or not main.is_inside_tree():
		return false
	if segundos > 0.0:
		await main.get_tree().create_timer(segundos, false).timeout
	return is_instance_valid(main) and main.is_inside_tree()


## Quantos metros o corpo de `p` avançou de `de` na direção `dir`, com a folga do braço: numa parede ele para antes de `alcance`.
## O convidado anda na máquina dele e a posição chega atrasada: vale o avanço inteiro.
static func _ate_onde_foi(p, de: Vector3, dir: Vector3, alcance: float) -> float:
	if not is_instance_valid(p) or p.remoto:
		return alcance
	return minf(alcance, maxf(0.0, (p.global_position - de).dot(dir)) + 0.6)


## Corre de `de` na direção `dir` e chama `faz(inimigo, elemento, quem bateu)` uma vez em cada um que a frente alcança.
## `com_corpo`: a frente não passa de onde o jogador chegou. Devolve quem pegou.
static func _varrer(p, de: Vector3, dir: Vector3, c: Dictionary, faz: Callable, mundo = null, com_corpo := false) -> Array:
	var main = mundo if mundo != null else p.main
	var el := Elementos.da_arma(p.weapon_id) if p != null else ""
	var tree: SceneTree = main.get_tree()
	var pegos: Array = []
	var andou := 0.0
	while andou < float(c["alcance"]):
		await tree.physics_frame
		if not is_instance_valid(main) or not main.is_inside_tree():
			return pegos
		if tree.paused:
			continue
		andou = minf(float(c["alcance"]), andou + float(c["vel"]) * main.get_physics_process_delta_time())
		var ate := de + dir * (minf(andou, _ate_onde_foi(p, de, dir, andou)) if com_corpo else andou)
		for e in Util.no_andar(de, tree.get_nodes_in_group("enemies")):
			if not e in pegos and _vivo(e) and Util.dist_linha(e.global_position, de, ate) < float(c["meia"]) + float(e.hit_radius):
				pegos.append(e)
				faz.call(e, el, _quem(p))
	return pegos


static func _visual(p, tipo: String, onde: Vector3, raio: float, dura: float = 0.0, extra: Array = []) -> void:
	_hab().visual(p.main, [tipo, onde, raio, Game.WEAPONS[p.weapon_id]["cor"], dura] + extra, true)


static func _visual_em(main, el: String, tipo: String, onde: Vector3, raio: float, dura: float = 0.0, extra: Array = []) -> void:
	_hab().visual(main, [tipo, onde, raio, Elementos.cor(el), dura] + extra, true)


## Só aqui, e não num preload: hab_arma.gd já carrega este arquivo.
static func _hab() -> GDScript:
	return load("res://scripts/hab_arma.gd")
