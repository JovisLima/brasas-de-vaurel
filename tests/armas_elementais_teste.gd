## Regras das seis armas elementais (scripts/armas_elementais.gd): passivas, Especiais e Supremas no mundo de verdade.
##   godot --headless --path . res://tests/armas_elementais_teste.tscn        (só isto, ~1 min)
## O smoke_test.gd chama `conferir` com o jogador dele, então o GitHub também confere.
extends Node

const Armas = preload("res://scripts/armas_elementais.gd")
const Combos = preload("res://scripts/combos.gd")
const Tiro = preload("res://scripts/tiro.gd")
const VIDA := 1e7

var main
var falhas := 0


func _ready() -> void:
	seed(27)
	Save.season_path = "user://teste_armas_el_temporada.json"
	Save.account_path = "user://teste_armas_el_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await get_tree().physics_frame
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.set_process(false)
	await get_tree().physics_frame
	await conferir(main, main.player, func(cond: bool, o_que: String) -> void:
		print(("  ok   " if cond else "  FALHA ") + o_que)
		if not cond:
			falhas += 1)
	_reliquias()
	print("ARMAS ELEMENTAIS OK" if falhas == 0 else "ARMAS ELEMENTAIS FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## Toda arma de chefe chega a quem o vence: as das Arenas são soltas de verdade, com a forja no nível 3.
func _reliquias() -> void:
	var ex = main.exploracao
	main.oficinas["ivo"] = 3
	for t in main.TERRAS:
		var id := String(t["id"])
		ex._acordar(id)
		var e = ex.chefes[id]
		e.health = 0.0
		ex._chefe_caiu(e, id)
		e.queue_free()
		var arma: String = main.arma_do_chefe(String(t["chefe"]))
		var no_chao: bool = get_tree().get_nodes_in_group("armas_caidas").any(func(a): return a.arma == arma)
		var ok: bool = arma != "" and Game.unlocks.has("arma:" + arma) and no_chao
		print(("  ok   " if ok else "  FALHA ") + "%s: quem vence a Arena leva %s" % [t["nome"], Game.WEAPONS[arma]["nome"] if arma != "" else "nada"])
		if not ok:
			falhas += 1


## `check(cond, texto)`. Deixa o jogador onde estava, com a arma que tinha.
static func conferir(mundo, p, check: Callable) -> void:
	var antes := {"arma": p.weapon_id, "pos": p.global_position, "escala": Engine.time_scale, "vida": p.health}
	Engine.time_scale = 1.0
	var campo := _campo(mundo, p)
	var chao := Vector3(campo.x, mundo.altura(campo) + 1.0, campo.z)
	for id in ["montante_caldeira", "punhos_rocha", "foice_nevoa", "ancora_mare", "presas_eco", "arco_sentinela"]:
		var linha: Dictionary = Combos.ARMAS.get(id, {})
		check.call(Combos.ARMAS.has(id) and linha["combo"].size() >= 3 and Combos.GOLPES.has(linha["pesado"]) and Combos.GOLPES.has(linha["carregado"]),
			"%s tem combo, pesado e carregado próprios" % Game.WEAPONS[id]["nome"])

	# Montante: o terceiro acerto transborda em quem está ao lado e deixa os dois queimando
	await _arma(mundo, p, "montante_caldeira", chao)
	var alvo = _bruto(mundo, p, Vector3(0, 0, -2.0))
	var lado = _bruto(mundo, p, Vector3(0, 0, -4.2))  # fora do alcance do golpe, dentro da lava
	for i in 2:
		_bate(p)
	var intacto: bool = lado.health == VIDA
	_bate(p)
	check.call(intacto and lado.health < VIDA and alvo.estados != null and alvo.estados.ativos.has("fogo"),
		"Caldeira: no terceiro acerto a lava fere em volta e deixa queimando")
	await _limpa(mundo, [alvo, lado])

	# Punhos: a proteção chega no quarto soco
	await _arma(mundo, p, "punhos_rocha", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -1.6))
	p.protecao = 0.0
	p.protecao_left = 0.0
	for i in 3:
		_bate(p)
	var sem: bool = p.protecao_left <= 0.0
	_bate(p)
	check.call(sem and is_equal_approx(p.protecao, Armas.CASCA_PROTEGE) and p.protecao_left > 3.0, "Casca de Pedra: 30% a menos de dano por 4 s no quarto soco")
	p.protecao_left = 0.0
	p.protecao = 0.0
	await _limpa(mundo, [alvo])

	# Foice: +50% em quem está no fim, e quem cai devolve vida
	await _arma(mundo, p, "foice_nevoa", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -2.4))
	_bate(p)
	var cheio: float = VIDA - alvo.health
	alvo.health = VIDA * 0.2
	_bate(p)
	var fim: float = VIDA * 0.2 - alvo.health
	check.call(absf(fim / maxf(cheio, 1.0) - Armas.CEIFA_DANO) < 0.12, "Ceifa: ×%.2f em quem está com menos de 35%% da vida" % (fim / maxf(cheio, 1.0)))
	alvo.health = 1.0
	p.health = p.max_health * 0.5
	_bate(p)
	check.call(p.health >= p.max_health * 0.5 + Armas.CEIFA_CURA - 0.01, "Ceifa: quem cai pela foice devolve vida")
	await _limpa(mundo, [alvo])

	# Âncora: puxa no quarto acerto; o Arrastão traz de volta; a Maré Funda junta e quebra
	await _arma(mundo, p, "ancora_mare", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -2.0))
	var longe = _bruto(mundo, p, Vector3(0, 0, 4.6), true)
	for i in 4:
		_bate(p)
	await _espera(mundo, 0.9)
	var d_peso := _dist(longe, p)
	check.call(d_peso < 3.6 and longe.lento_left > 0.0, "Peso da Maré: quem estava a 4,6 m veio para %.1f m, mais lento" % d_peso)
	await _limpa(mundo, [alvo, longe])
	longe = _bruto(mundo, p, Vector3(0, 0, -9.0), true)
	p.arma_cd = 0.0
	p.usar_arma(false)
	check.call(longe.health == VIDA and p.arma_cd > 10.0, "Arrastão: a âncora ainda está no ar e a recarga começou")
	await _espera(mundo, 1.5)
	var d_arr := _dist(longe, p)
	check.call(longe.health < VIDA and d_arr < 4.0, "Arrastão: pegou a 9 m e trouxe para %.1f m" % d_arr)
	await _limpa(mundo, [longe])
	longe = _bruto(mundo, p, Vector3(5.5, 0, 0), true)
	await _suprema(p)
	await _espera(mundo, 1.3)
	var no_meio: float = VIDA - longe.health
	await _espera(mundo, 1.6)
	var todo: float = (VIDA - longe.health) / _dano(p)
	check.call(no_meio > 0.0 and todo > 3.6 and todo < 5.6 and _dist(longe, p) < 4.0, "Maré Funda: prende, puxa para %.1f m e quebra com ×%.1f ao todo" % [_dist(longe, p), todo])
	await _limpa(mundo, [longe])

	# Presas: o eco pula para os vizinhos; o Passo atravessa e repete; o Coro bate seis vezes
	await _arma(mundo, p, "presas_eco", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -1.8))
	lado = _bruto(mundo, p, Vector3(0, 0, -5.0))
	_bate(p)
	check.call(lado.health < VIDA and (VIDA - lado.health) < (VIDA - alvo.health), "Eco: o golpe ecoa em quem está perto, mais fraco")
	alvo.health = 1.0
	lado.health = VIDA
	_bate(p)
	check.call(alvo.health <= 0.0 and lado.health < VIDA, "Eco: o golpe que derruba também ecoa")
	await _limpa(mundo, [alvo, lado])
	alvo = _bruto(mundo, p, Vector3(0.3, 0, -4.0))
	var saiu: Vector3 = p.global_position
	p.arma_cd = 0.0
	p.usar_arma(false)
	await _espera(mundo, 0.32)
	var primeiro: float = VIDA - alvo.health
	var andou: float = Vector2(p.global_position.x - saiu.x, p.global_position.z - saiu.z).length()
	await _espera(mundo, 0.7)
	var segundo: float = VIDA - alvo.health - primeiro
	check.call(andou > 6.0 and andou < 8.2, "Passo do Eco: atravessou %.1f m" % andou)
	check.call(primeiro > 0.0 and segundo > primeiro * 0.3 and segundo < primeiro * 0.75, "Passo do Eco: o eco repete o corte com metade (%.0f e %.0f)" % [primeiro, segundo])
	await _limpa(mundo, [alvo])
	# uma parede no meio do caminho: ele para nela, e nem o corte nem o eco passam
	await _arma(mundo, p, "presas_eco", chao)
	var parede := _parede(mundo, p.global_position + Vector3(0, 0, -3.0))
	alvo = _bruto(mundo, p, Vector3(0, 0, -6.0))
	saiu = p.global_position
	p.arma_cd = 0.0
	p.usar_arma(false)
	await _espera(mundo, 1.1)
	andou = Vector2(p.global_position.x - saiu.x, p.global_position.z - saiu.z).length()
	check.call(andou < 3.0 and alvo.health == VIDA, "Passo do Eco: para na parede (%.1f m) e não fere quem está atrás dela" % andou)
	parede.queue_free()
	await _limpa(mundo, [alvo])
	# o convidado anda na máquina dele, mas é o anfitrião quem decide se o golpe pega
	var visita = load("res://scripts/player.gd").new()
	visita.main = mundo
	visita.remoto = true
	visita.peer_id = 77
	mundo.add_child(visita)
	visita.global_position = chao + Vector3(6, 0, 0)
	visita.alvo_pos = visita.global_position
	visita.weapon_id = "presas_eco"
	visita.apply_loadout()
	Armas.usar(visita, false, 1.0)
	check.call(visita.esquiva_left > float(Armas.PASSO["alcance"]) / float(Armas.PASSO["vel"]), "Passo do Eco: o convidado também não leva golpe enquanto atravessa")
	await _espera(mundo, 0.8)
	visita.queue_free()
	await _arma(mundo, p, "presas_eco", chao)
	alvo = _bruto(mundo, p, Vector3(4.0, 0, -3.0))
	await _suprema(p)
	await _espera(mundo, 1.7)
	todo = (VIDA - alvo.health) / _dano(p)
	check.call(todo > 4.2 and todo < 6.0, "Coro de Trovões: ×%.1f ao todo" % todo)
	await _limpa(mundo, [alvo])

	# Arco: a flecha voa de verdade, o leque solta três e a lança atravessa a fila
	await _arma(mundo, p, "arco_sentinela", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -10.5))
	p.attack_cd = 0.0
	p._attack()
	var na_hora: bool = alvo.health == VIDA
	await _espera(mundo, 0.6)
	check.call(na_hora and alvo.health < VIDA, "Arco: a flecha leva um instante para chegar e acerta a 10,5 m")
	lado = _bruto(mundo, p, Vector3(1.55, 0, -8.8))
	alvo.health = VIDA
	p.attack_cd = 0.0
	p._attack(false, false, "arco_leque")
	await _espera(mundo, 0.6)
	check.call(lado.health < VIDA, "Arco: o terceiro tiro abre em leque e pega quem está ao lado")
	lado.global_position = p.global_position + Vector3(0, 0, -5.0)
	alvo.health = VIDA
	lado.health = VIDA
	p.attack_cd = 0.0
	p._attack(true, false, "arco_perfura")
	await _espera(mundo, 0.6)
	check.call(lado.health < VIDA and alvo.health < VIDA, "Arco: a lança de gelo atravessa o primeiro e acerta o segundo")
	# troca de arma com a flecha no ar: ela fere com o gelo do arco, sem contar para a arma nova
	lado.global_position = p.global_position + Vector3(6, 0, 0)
	alvo.health = VIDA
	alvo.estados = null
	p.attack_cd = 0.0
	p._attack()
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	p.furia = 0
	p.hit_count = 0
	await _espera(mundo, 0.6)
	check.call(alvo.health < VIDA and p.furia == 0 and p.hit_count == 0 and alvo.estados != null and (alvo.estados._enche.has("gelo") or alvo.estados.ativos.has("gelo")),
		"Arco: a flecha que chega depois da troca de arma continua sendo do arco")
	await _limpa(mundo, [alvo, lado])
	# mais forte de longe; a Flecha atravessa e estoura; a Chuva cai em quem está na mira
	await _arma(mundo, p, "arco_sentinela", chao)
	alvo = _bruto(mundo, p, Vector3(0, 0, -12.0))
	lado = _bruto(mundo, p, Vector3(0, 0, -2.0))
	check.call(is_equal_approx(Armas.antes(p, lado, 100.0), 100.0) and Armas.antes(p, alvo, 100.0) > 138.0 and alvo.lento_left > 0.0, "Vigília: a flecha fere até 40% a mais de longe e deixa lento")
	p.arma_cd = 0.0
	p.usar_arma(false)
	await _espera(mundo, 1.0)
	check.call(alvo.health < VIDA and lado.health < VIDA and alvo.stun_left > 0.0, "Flecha da Sentinela: atravessa os dois e congela")
	await _limpa(mundo, [alvo, lado])
	alvo = _bruto(mundo, p, Vector3(1.0, 0, -10.0))
	await _suprema(p)
	await _espera(mundo, 3.4)
	todo = (VIDA - alvo.health) / _dano(p)
	check.call(todo > 3.8 and todo < 5.6, "Chuva de Vigília: cai em quem está na mira, ×%.1f ao todo" % todo)
	await _limpa(mundo, [alvo])
	var vale := Vale.new()
	var t = Tiro.new()
	t.main = vale
	t.dir = Vector3(0, 0, -1)
	t.alcance = 14.0
	t._medir_chao()
	var reto: bool = range(15).all(func(d): return is_zero_approx(t._chao_do_voo(d)))
	vale.ladeira = true
	t._piso.clear()
	t._medir_chao()
	check.call(reto and absf(t._chao_do_voo(10.0) + 5.0) < 0.01, "Arco: a flecha passa por cima do desfiladeiro e acompanha a ladeira")
	t.free()
	vale.free()

	Engine.time_scale = float(antes["escala"])
	p.weapon_id = antes["arma"]
	p.apply_loadout()
	p.global_position = antes["pos"]
	p.health = antes["vida"]


## Um lugar plano e sem nada no caminho (na frente, atrás e dos lados), longe das torres da vila, que ferem os alvos e estragariam a conta. O mapa é sorteado:
## num ponto fixo, de vez em quando uma pedra ou uma ladeira segurava o Arrastão e o Passo do Eco.
static func _campo(mundo, p) -> Vector3:
	var melhor := Vector3(0, 0, 100)
	var menor := INF
	for r in [100.0, 90.0, 110.0, 80.0, 120.0]:
		for k in 24:
			var c := Vector3(sin(TAU * k / 24.0), 0, cos(TAU * k / 24.0)) * float(r)
			var torto: float = mundo.relevo.desnivel(c, 10.0)
			if torto >= menor or mundo.em_lago(c, 12.0):
				continue
			var de := Transform3D(Basis.IDENTITY, Vector3(c.x, mundo.altura(c) + 0.6, c.z))
			if [Vector3(0, 0, -10), Vector3(0, 0, 5.5), Vector3(6.5, 0, 0), Vector3(-6.5, 0, 0)].any(func(v): return p.test_move(de, v)):
				continue
			melhor = c
			menor = torto
			if menor < 0.5:
				return melhor
	return melhor


static func _arma(mundo, p, id: String, onde: Vector3) -> void:
	p.weapon_id = id
	p.apply_loadout()
	p.global_position = onde
	p.velocity = Vector3.ZERO
	p.facing = Vector3(0, 0, -1)
	p.hit_count = 0
	await _espera(mundo, 0.15)


static func _bruto(mundo, p, onde: Vector3, anda: bool = false):
	var e = mundo._make_enemy("bruto", p.global_position + onde + Vector3(0, 0.3, 0))
	e.max_health = VIDA
	e.health = VIDA
	e.set_physics_process(anda)
	if anda:
		e.stun_left = 6.0  # parado, mas o puxão ainda mexe nele
	return e


static func _parede(mundo, onde: Vector3) -> StaticBody3D:
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 16  # construções
	var forma := CollisionShape3D.new()
	forma.shape = BoxShape3D.new()
	(forma.shape as BoxShape3D).size = Vector3(6, 6, 0.6)
	corpo.add_child(forma)
	mundo.add_child(corpo)
	corpo.global_position = onde
	return corpo


## Terreno de mentira para o voo da flecha: um desfiladeiro de 12 m de fundo atravessado no caminho ou uma ladeira que desce.
class Vale extends Node:
	var ladeira := false

	func altura(q: Vector3) -> float:
		if ladeira:
			return q.z * 0.5
		return -12.0 if q.z < -3.0 and q.z > -9.0 else 0.0


static func _bate(p) -> void:
	p.attack_cd = 0.0
	p._attack()


static func _suprema(p) -> void:
	p.furia = Game.SUPREMA_GOLPES
	p.suprema_cd = 0.0
	p.usar_arma(true)


static func _dano(p) -> float:
	return float(Game.WEAPONS[p.weapon_id]["dano"]) * p.damage_mult()


static func _dist(e, p) -> float:
	return Vector2(e.global_position.x - p.global_position.x, e.global_position.z - p.global_position.z).length()


static func _limpa(mundo, quem: Array) -> void:
	for e in quem:
		if is_instance_valid(e):
			e.queue_free()
	await _espera(mundo, 0.1)


## Conta o tempo da física, onde andam o puxão e a investida: num quadro demorado (a primeira vez de um efeito) a física dá no
## máximo 8 passos, e o relógio dos quadros acabava antes de o alvo chegar.
static func _espera(mundo, s: float) -> void:
	await mundo.get_tree().create_timer(s, true, true, false).timeout
