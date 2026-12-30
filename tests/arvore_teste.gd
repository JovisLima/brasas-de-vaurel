## Teste dos nós 6 a 10 da árvore de habilidades (os 50 da expansão): cada um muda o que promete.
## Os 20 do Baluarte (galhos Lâmina e Muralha) estão em tests/classes_teste.tscn; aqui só as regras gerais deles.
## Uso: godot --headless --path . res://tests/arvore_teste.tscn   (termina com "ARVORE OK" ou a lista de falhas)
extends Node

var main
var p
var P
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://arvore_teste_temporada.json"
	Save.account_path = "user://arvore_teste_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	P = load("res://scripts/progressao.gd")
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func quase(a: float, b: float, nome: String, tol: float = 0.02) -> void:
	check(absf(a - b) <= maxf(absf(b) * tol, 0.01), "%s (%.3f, esperado %.3f)" % [nome, a, b])


func espera(s: float) -> void:
	# o primeiro quadro depois de muita conta vem com um delta enorme: ele não vale como espera
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(s, true, false, true).timeout


## O jogador vira `of` com só estes nós, parado longe da vila.
func com(of: String, nos: Array) -> void:
	for t in get_tree().get_nodes_in_group("traps"):
		t.free()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	p.oficio = of
	p.nivel = 30
	p.arvore = nos
	p.weapon_id = "maos"
	p.apply_loadout(true)
	for k in ["skill_cd", "skill2_cd", "folego_cd", "buff_left", "protecao_left", "revide_left", "abates_left", "pouso_left",
			"escudo_left", "refrao_guerra_left", "hino_left", "pele_left", "cancao_left", "cantando_left", "mist_left", "esquiva_left"]:
		p.set(k, 0.0)
	p.abates_seguidos = 0
	p.global_position = Vector3(-30, 1, 30)
	p.facing = Vector3(0, 0, 1)
	p.velocity = Vector3.ZERO


func alvo(dist: float, kind: String = "enfumado", vida: float = 5000.0) -> Node3D:
	var e = main._make_enemy(kind, p.global_position + p.facing * dist)
	e.set_physics_process(false)
	e.max_health = vida
	e.health = vida
	return e


## Vida perdida, sem o bônus do bestiário (os abates deste teste vão completando as páginas). O bônus é só
## dos jogadores: para armadilha e torre, `obra` = true.
func perdeu(e, obra: bool = false) -> float:
	return (e.max_health - e.health) / (1.0 if obra else main.bestiario.bonus_dano(e.kind))


func _run() -> void:
	await espera(3.0)
	main.menu.close()
	p = main.player
	main._choose_oficio(p, "fundidor", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	# regras: 10 classes, 10 nós por galho, 23 pontos, todo efeito é usado em algum lugar
	var codigo := ""
	for a in ["player", "enemy", "structure", "main", "baluarte", "mago"]:
		codigo += FileAccess.get_file_as_string("res://scripts/%s.gd" % a)
	for of in P.OFICIO:
		var gs: Dictionary = P.galhos(of)
		for g in gs:
			check(gs[g].size() == 10 and P.gastos(gs[g].map(func(n): return n["id"])) == 23, "%s/%s: 10 nós, 23 pontos" % [of, g])
			for n in gs[g]:
				for k in n["mods"]:
					if not codigo.contains("\"%s\"" % k):
						check(false, "efeito %s de %s não é usado" % [k, n["nome"]])
	# em inglês, nenhum nó fica em português
	var idioma = load("res://scripts/idioma.gd")
	idioma.aplicar("en")
	for of in P.OFICIO:
		for l in P.galhos(of).values():
			for n in l:
				if idioma.t(n["nome"]) == n["nome"] or idioma.t(n["desc"]) == n["desc"]:
					check(false, "sem tradução: %s" % n["nome"])
	var quadro: Dictionary = P.ArvoreTela._texto_dica(P, "fundidor", "combate", P.no("fundidor", "c6"), [], 1, "trancado")
	check(quadro["desc"] == "Charged attacks deal 20% more damage.", "o quadro do nó sai em inglês (%s)" % quadro["desc"])
	idioma.aplicar("pt")
	var cheio: Array = P.limpar("fundidor", P.COMBATE.map(func(n): return n["id"]), 24)
	check(cheio.size() == 10, "nível 24 completa um galho")
	check(P.limpar("fundidor", cheio, 23).size() == 9, "no nível 23 ainda falta o nó final")

	# ---------- Combate
	com("batedor", [])
	var base: float = p.damage_mult()
	var e = alvo(1.0)
	p._attack(true)
	var forte0 := perdeu(e)
	com("batedor", ["c6"])
	e = alvo(1.0)
	p._attack(true)
	quase(perdeu(e), forte0 * 1.2, "Fio Quente")
	com("batedor", ["c7"])
	e = alvo(2.0)
	p.esquiva_left = 0.3
	p.take_damage(10.0, e)
	quase(p.damage_mult(), base * 1.25, "Rolar e Revidar")
	com("batedor", ["c8"])
	var ch = alvo(3.0, "guardiao")
	ch.take_hit(100.0, p)
	quase(perdeu(ch), 112.0, "Caçador de Colossos no chefe")
	e = alvo(3.0)
	e.take_hit(100.0, p)
	quase(perdeu(e), 100.0, "Caçador de Colossos não vale no comum")
	com("batedor", ["c9"])
	p.health = p.max_health * 0.35
	p.take_damage(p.max_health * 0.1)
	check(p.health > p.max_health * 0.45 and p.folego_cd > 80.0, "Segundo Fôlego")
	p.health = p.max_health * 0.2
	p.take_damage(1.0)
	check(p.health < p.max_health * 0.25, "Segundo Fôlego espera a recarga")
	com("batedor", ["c10"])
	for i in 7:
		alvo(3.0).take_hit(99999.0, p)
	quase(p.damage_mult(), base * 1.3, "Fúria de Vaurel para em 5")
	p._tempo_da_arvore(9.0)
	quase(p.damage_mult(), base, "Fúria de Vaurel acaba")

	# ---------- Vila
	com("batedor", ["v6"])
	p.estamina = 100.0
	p.correndo = true
	p.velocity = Vector3(5, 0, 0)
	p._tempo_estamina(1.0)
	quase(p.estamina, 100.0 - p.CORRIDA_GASTO * 0.75, "Fôlego de Estrada")
	p.correndo = false
	p.velocity = Vector3.ZERO
	com("batedor", ["v7"])
	check(main.try_build("muro", Vector3(-34, 0, 30), Vector3.FORWARD, p, true), "ergue o muro")
	var muro = get_tree().get_nodes_in_group("structures").back()
	quase(muro.max_health, 220.0 * float(Game.VIDA_MURO_NIVEL[muro.nivel() - 1]) * 1.25, "Mão de Pedreiro")
	muro.aplicar_nivel()
	quase(muro.health, muro.max_health, "Mão de Pedreiro continua depois de mudar de nível")
	com("batedor", [])
	var cargas: int = p.frasco_max()
	com("batedor", ["v8"])
	p.frasco = p.frasco_max()
	p.health = p.max_health * 0.1
	p.beber_frasco()
	check(p.frasco == cargas and absf(p.health / p.max_health - 0.6) < 0.01, "Frasco Fundo")
	com("batedor", ["v9"])
	quase(p.damage_mult(), base, "Defensor da Vila não vale fora")
	p.global_position = Vector3(0, 1, 10)
	quase(p.damage_mult(), base * 1.12, "Defensor da Vila bate mais dentro da muralha")
	p.take_damage(10.0)
	quase(p.max_health - p.health, 8.8 * (1.0 - p.defense), "Defensor da Vila leva menos")
	com("batedor", ["v10"])
	var vm: float = muro.health
	muro.take_damage(20.0)
	quase(vm - muro.health, 17.0, "Coração da Vila protege o muro")
	p.dead = true
	vm = muro.health
	muro.take_damage(20.0)
	quase(vm - muro.health, 20.0, "Coração da Vila para se quem tem caiu")
	p.dead = false

	# ---------- Fundidor
	com("fundidor", ["o6"])
	e = alvo(6.2)
	p._use_skill()
	check(perdeu(e) > 0.0, "Onda Larga")
	com("fundidor", ["o8"])
	e = alvo(2.0)
	p._use_skill()
	quase(perdeu(e), 45.0, "Metal Quente fere")
	quase(e.stun_left, 3.0, "Metal Quente atordoa")
	com("fundidor", ["o3", "o7"])
	p._use_skill2()
	e = alvo(1.5)
	p.take_damage(5.0, e)
	quase(perdeu(e), 15.0, "Pele em Brasa")
	com("fundidor", ["o3", "o10"])
	p._use_skill2()
	quase(p.protecao_left, 9.0, "Colosso de Ferro dura 9 s")
	e = alvo(2.0)
	p._tempo_da_arvore(9.1)
	quase(perdeu(e), 30.0, "Colosso de Ferro acaba com a onda")

	# ---------- Batedor
	com("batedor", ["o6", "o8"])
	e = alvo(4.0)
	var e2 = alvo(8.0)
	p._use_skill()
	await espera(0.5)
	check(perdeu(e) > 0.0 and perdeu(e2) > 0.0, "Pedra Dupla acerta dois")
	quase(perdeu(e2) * 2.0, perdeu(e), "Pedra Dupla: metade do dano")
	check(e.mark_left > 6.0, "Marca Funda")
	com("batedor", ["o3", "o7", "o9"])
	var bando: Array = []
	for i in 10:
		bando.append(alvo(3.0 + i))
	p._use_skill2()
	await espera(0.3)  # as pedras levam um instante para cair
	check(bando.filter(func(b): return perdeu(b) > 0.0).size() == 8, "Chuva Grossa acerta 8")
	check(int(p.dados_da_mira("skill2")["max"]) == 8, "a mira mostra os 8 alvos da Chuva Grossa")
	check(bando[0].lento_left > 2.5, "Pedras Pesadas")
	com("batedor", ["o10"])
	e = alvo(3.0)
	e.mark(5.0)
	e.take_hit(100.0, p)
	quase(perdeu(e), 187.5, "Presa Marcada fere mais")
	p.skill_cd = 4.0
	e.take_hit(99999.0, p)
	check(p.skill_cd <= 0.0, "Presa Marcada devolve a funda")

	# ---------- Curandeira
	com("curandeira", ["o6", "o8"])
	p._use_skill()
	var circ = main.get_children().filter(func(c): return c.get("radius") != null and c.get("duration") != null).back()
	check(is_equal_approx(circ.radius, 5.5) and is_equal_approx(circ.duration, 9.0), "Círculo Largo e Sal Demorado")
	circ.free()
	com("curandeira", ["o3", "o9", "o7"])
	p._use_skill2()
	quase(p.escudo_left, 5.0, "Pele de Sal")
	p.health = p.max_health
	p.take_damage(10.0)
	quase(p.max_health - p.health, 8.0 * (1.0 - p.defense), "Pele de Sal protege")
	com("curandeira", ["o10"])
	p.milagre_dia = -1
	p.take_damage(9999.0)
	check(not p.dead and absf(p.health / p.max_health - 0.35) < 0.01, "Milagre da Maré segura uma queda")

	# ---------- Andarilho
	com("andarilho", ["o6", "o8"])
	p._use_skill()
	quase(p.mist_left, 5.0, "Névoa Longa", 0.05)
	p.take_damage(10.0)
	quase(p.max_health - p.health, 6.0 * (1.0 - p.defense), "Manto de Bruma")
	com("andarilho", ["o3", "o7", "o9", "o10"])
	var b0: float = p.damage_mult()
	e = alvo(11.5)
	e2 = alvo(1.0)
	p._use_skill2()
	await espera(0.9)
	check(perdeu(e) > 0.0 and perdeu(e2) == 0.0, "Queda Pesada: o golpe é onde ele cai (%.0f, %.0f)" % [perdeu(e), perdeu(e2)])
	quase(p.damage_mult(), b0 * 1.25, "Pouso Firme")
	check(e.stun_left > 0.0, "o pouso atordoa")
	var h0 := perdeu(e)
	e.take_hit(100.0, p)
	quase(perdeu(e) - h0, 130.0, "Sombra da Névoa fere mais os tontos")
	e.take_hit(99999.0, p)
	check(p.skill2_cd <= 0.0, "Sombra da Névoa devolve o salto")

	# ---------- Sineiro
	com("sineiro", ["o6", "o8"])
	muro.global_position = p.global_position + Vector3(12, 0, 0)
	muro.buff_left = 0.0
	p._use_skill()
	quase(p.buff_left, 12.0, "Toque Demorado")
	check(muro.buff_left > 0.0, "Eco Longe")
	com("sineiro", ["o3", "o7", "o9"])
	muro.global_position = p.global_position + Vector3(5, 0, 0)
	muro.health = muro.max_health * 0.2
	p._use_skill2()
	quase(muro.health, muro.max_health * 0.65, "Bronze Reforçado")
	vm = muro.health
	muro.take_damage(10.0)
	quase(vm - muro.health, 7.0, "Dobre Protetor")
	muro.remove_meta("dobre_ate")
	com("sineiro", ["o10"])
	e = alvo(8.0)
	p.health = p.max_health * 0.5
	p._use_skill()
	quase(perdeu(e), 25.0, "Grande Badalada fere")
	quase(e.stun_left, 2.0, "Grande Badalada atordoa")
	quase(p.health, p.max_health * 0.65, "Grande Badalada cura")

	# ---------- Armadilheiro
	com("armadilheiro", ["o6", "o8", "o9", "o10"])
	p._use_skill()
	var arm := get_tree().get_nodes_in_group("traps")
	check(arm.size() == 2, "Armadilha Dupla (%d)" % arm.size())
	if not arm.is_empty():
		arm[0].set_physics_process(false)
		e = main._make_enemy("enfumado", arm[0].global_position)
		e2 = main._make_enemy("enfumado", arm[0].global_position + Vector3(2.8, 0, 0))
		for x in [e, e2]:
			x.set_physics_process(false)
			x.max_health = 5000.0
			x.health = 5000.0
		arm[0]._trap_process(1.0)
		quase(perdeu(e, true), 35.0, "Espinhos Longos")
		quase(e.stun_left, 2.0, "Mola Travada")
		check(perdeu(e2) > 0.0, "Mestre das Engenhocas: espinhos em volta")
	com("armadilheiro", ["o3", "o7", "o10"])
	p._use_skill2()
	var torre = get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre").back()
	check(torre != null and torre.de_bolso, "Torre de Bolso")
	quase(torre.max_health, 150.0 * float(Game.TORRES[torre.nivel() - 1]["vida"]) * 0.75, "Torre Reforçada: vida")
	quase(p.skill2_cd, 300.0, "a Torre de Bolso leva 5 minutos para voltar")
	torre.set_physics_process(false)
	e = alvo(6.0)
	e2 = alvo(7.0)
	var e3 = alvo(8.0)
	torre.fire_cd = 0.0
	torre._physics_process(0.1)
	await espera(0.5)
	check(perdeu(e) > 0.0 and perdeu(e2) > 0.0 and perdeu(e3) == 0.0, "Mestre das Engenhocas: torre em dois alvos")
	quase(perdeu(e, true), torre.TOWER_DAMAGE * float(Game.TORRES[torre.nivel() - 1]["dano"]) * 1.25 * main.resgates.mult_torre(), "Torre Reforçada: dano")
	# salvar e retomar guarda o que a árvore deu às construções
	Save.save_season(main)
	var salvo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.season_path))
	check(salvo["construcoes"].any(func(c): return c["tipo"] == "torre" and c["bolso"] and float(c["bonus"]["bolso_dano"]) > 0.2), "a Torre Reforçada vai no salvamento")
	check(float(salvo["r_falta"]) > 280.0 and salvo["construcoes"].any(func(c): return c["bolso"] and c["conta"] == Save.account["id_conta"]), "e também a recarga que falta e de quem a torre é")
	# uma por vez: a nova toma o lugar da outra, com o nível e a munição dela
	com("armadilheiro", ["o3"])
	torre.set_nivel_torre(2)
	torre.definir_municao("gelo", 9)
	torre.dono = null  # como depois de Continuar: quem diz de quem ela é passa a ser a conta
	p.skill2_cd = 40.0
	p._use_skill2()
	check(main.torres_de_bolso(p) == [torre], "na recarga não sobe outra")
	p.skill2_cd = 0.0
	p._use_skill2()  # no mesmo lugar da antiga
	var minhas: Array = main.torres_de_bolso(p)
	check(minhas.size() == 1 and minhas[0] != torre and not torre.is_in_group("structures"), "só uma Torre de Bolso por vez: a anterior sai")
	torre = minhas[0]
	check(torre.nivel() == 2 and torre.mun_tipo == "gelo" and torre.municao == 9, "a nova fica com o nível e a munição da anterior")
	var comum = main.StructureScript.new()
	comum.kind = "torre"
	comum.main = main
	comum.nivel_torre = 2
	main.add_child(comum)
	quase(torre.max_health, comum.max_health * 0.5, "a Torre de Bolso tem metade da vida da comum")
	comum.free()
	torre.conta_dono = "outra"
	torre.dono = null
	check(main.torres_de_bolso(p).is_empty(), "a de outro Armadilheiro não conta")
	com("armadilheiro", ["o3", "o5"])
	quase(p.recarga_q2(), 210.0, "Engenho Fino: 3 min 30 s")
	torre.free()

	# ---------- Bardo
	com("bardo", ["o6", "o8", "o10"])
	b0 = p.damage_mult()
	e = alvo(11.0)
	p._use_skill()
	p._cantar(0.1)
	quase(p.cancao_cura, 5.0, "Canção de Cura")
	quase(p.damage_mult(), b0 * 1.2, "Hino de Vaurel: dano")
	check(e.lento_left > 0.0, "Voz que Alcança e Hino de Vaurel: lentidão a 11 m")
	com("bardo", ["o3", "o7", "o9"])
	p._use_skill2()
	quase(p.protecao_left, 9.0, "Refrão Longo")
	quase(p.damage_mult(), b0 * 1.15, "Refrão de Guerra")

	# ---------- Caçador
	com("cacador", ["o6", "o8"])
	for i in 6:
		p.skill_cd = 0.0
		p.global_position = Vector3(-30 + i * 3.0, 1, 30)
		p._use_skill()
	var lacos := get_tree().get_nodes_in_group("traps")
	check(lacos.size() == 5, "Laços de Sobra (%d)" % lacos.size())
	if not lacos.is_empty():
		e = main._make_enemy("enfumado", lacos[0].global_position)
		e.set_physics_process(false)
		lacos[0]._laco_process()
		quase(e.stun_left, 4.5, "Nó Firme")
	com("cacador", ["o3", "o7", "o9"])
	e = alvo(9.5)
	p._use_skill2()
	check(perdeu(e) >= 30.0, "Rede Larga e Rede de Espinhos")
	com("cacador", ["o10"])
	e = alvo(3.0)
	e.stun(5.0)
	e.take_hit(100.0, p)
	quase(perdeu(e), 160.0, "Rei da Caçada fere mais")
	p.skill2_cd = 10.0
	e.take_hit(99999.0, p)
	quase(p.skill2_cd, 7.0, "Rei da Caçada adianta a rede")

	# ---------- coop: um segundo jogador perto
	var q = load("res://scripts/player.gd").new()
	q.main = main
	q.remoto = true
	q.peer_id = 77
	main.add_child(q)
	q.apply_loadout(true)
	com("fundidor", ["o3", "o9"])
	q.global_position = p.global_position + Vector3(4, 0, 0)
	q.escudo_left = 0.0
	p._use_skill2()
	check(q.escudo_left > 5.0 and p.escudo_left <= 0.0, "Escudo do Grupo protege o aliado")
	com("curandeira", ["o3", "o7", "o10"])
	q.global_position = p.global_position + Vector3(12, 0, 0)
	q.health = 0.0
	q.cair_morto()
	var n0: int = q.revivido_n
	p._use_skill2()
	check(not q.dead and q.revivido_n == n0 + 1 and absf(q.health / q.max_health - 0.5) < 0.01, "Milagre da Maré levanta a 12 m (Socorro Distante)")
	q.queue_free()

	if falhas.is_empty():
		print("ARVORE OK")
	else:
		print("ARVORE FALHOU: ", falhas)
	get_tree().quit(0 if falhas.is_empty() else 1)
