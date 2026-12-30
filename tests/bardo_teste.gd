## Teste do Bardo: a harpa vai para a mão e volta, os acordes C, D e E (botão do meio, R e E) fazem o que prometem e três
## na ordem certa dão a Harmonia ao grupo. No fim, os outros clipes do usuário: o chefe que ruge e a Muralha Viva.
## Uso: godot --headless --path . res://tests/bardo_teste.tscn   (termina com "BARDO OK" ou a lista de falhas)
extends Node

const Util = preload("res://scripts/util.gd")
const Harpa = preload("res://scripts/camada_harpa.gd")

var main
var p
var b
var falhas: Array = []
var _cursor := Vector2.ZERO


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://bardo_teste_temporada.json"
	Save.account_path = "user://bardo_teste_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["personagem"] = {"nome": "Teste", "sexo": "m"}
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func quase(a: float, c: float, nome: String, tol: float = 0.02) -> void:
	check(absf(a - c) <= maxf(absf(c) * tol, 0.01), "%s (%.3f, esperado %.3f)" % [nome, a, c])


func espera(s: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(s, true, false, true).timeout


func passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## Bardo com só estes nós, parado longe da vila, sem ninguém em volta e com tudo pronto.
func com(nos: Array, classe: String = "bardo", na_harpa: bool = false) -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	p.oficio = classe
	p.nivel = 30
	p.arvore = nos
	p.weapon_id = "harpa_bardo" if na_harpa else "lamina_sino"
	p.arma_b = "lamina_sino" if na_harpa else p.arma_da_classe()
	p.apply_loadout(true)
	for k in ["skill_cd", "skill2_cd", "attack_cd", "buff_left", "protecao_left", "esquiva_left", "cancao_left", "cantando_left", "refrao_guerra_left", "hino_left", "_trava_t"]:
		p.set(k, 0.0)
	p._golpe_pendente = false
	b.parar()
	for l in b.cd:
		b.cd[l] = 0.0
	p.global_position = Vector3(-30, main.altura(Vector3(-30, 0, 30)) + 0.2, 30)
	p.facing = Vector3(0, 0, 1)
	p.velocity = Vector3.ZERO


func alvo(dist: float, lado: Vector3 = Vector3.ZERO, vida: float = 5000.0) -> Node3D:
	var e = main._make_enemy("enfumado", p.global_position + (p.facing if lado == Vector3.ZERO else lado) * dist)
	e.set_physics_process(false)
	e.max_health = vida
	e.health = vida
	return e


func perdeu(e) -> float:
	return (e.max_health - e.health) / main.bestiario.bonus_dano(e.kind)


func leva() -> float:
	p.health = p.max_health
	p.take_damage(20.0)
	var foi: float = p.max_health - p.health
	p.health = p.max_health
	return foi


func botao(indice: int, aperta: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = indice
	ev.pressed = aperta
	ev.position = _cursor
	ev.global_position = _cursor
	Input.parse_input_event(ev)


## Leva o cursor a um ponto do mapa e faz de conta que o mouse está parado ali há tempos.
func cursor_em(onde: Vector3) -> void:
	_cursor = get_viewport().get_screen_transform() * main.camera.unproject_position(onde + Vector3(0, 1.0, 0))
	var ev := InputEventMouseMotion.new()
	ev.position = _cursor
	ev.global_position = _cursor
	Input.parse_input_event(ev)
	await passos(2)
	p._mouse_t = -99.0


## Um toque de verdade no botão do meio.
func clique_do_meio() -> void:
	botao(MOUSE_BUTTON_MIDDLE, true)
	await passos(2)
	botao(MOUSE_BUTTON_MIDDLE, false)
	await passos(1)


## Toca `acao` como o jogador toca e espera o acorde soar.
func toca(acao: String) -> void:
	var antes: Array = [b.tocados, b.fechou_n]
	p.usar_habilidade(acao)
	var t := 0
	while [b.tocados, b.fechou_n] == antes and t < 240:
		await get_tree().physics_frame
		t += 1


## Com a harpa na primária e na mão: ela fica na esquerda o tempo todo e os golpes são notas (armas/harpa_bardo.gd).
func _a_harpa_e_a_arma() -> void:
	com([])
	await passos(4)
	var h = p.corpo.harpa
	var antes: bool = h.sou_arma()
	p.trocar_arma()
	while p._troca_t >= 0.0:
		await passos(1)
	await passos(6)
	check(not antes and p.weapon_id == "harpa_bardo" and h.sou_arma() and h.na_mao() and p.corpo.punho_esq.is_visible_in_tree(), "Tab: a harpa vem para a mão esquerda")
	await espera(Harpa.FICA + Harpa.GUARDA_DUR + 0.6)
	check(h.na_mao(), "e fica nela, mesmo sem tocar")

	com([], "bardo", true)
	var e1 = alvo(6.0)
	await passos(2)
	p.golpear()
	check(p.corpo.golpe == "nota_dedo" and p.corpo.golpe_na_coreo, "o golpe dela é a nota dedilhada")
	await espera(0.9)
	check(perdeu(e1) > 0.0, "e a nota fere quem está a 6 m")
	b.parar()
	await toca("acorde")
	check(p.corpo.golpe == "acorde_c" and p.corpo.golpe_na_harpa and h.na_mao(), "os acordes saem com ela na mão")
	await espera(0.5)
	check(b.tocados == "c", "e entram na pauta")

	main.montarias.carregar_salvos(["brasalisco"], p)
	main.montarias.alternar(p)
	await espera(0.6)
	check(p.montado and not h.na_mao(), "na sela a harpa vai para as costas")
	main.montarias.alternar(p)
	await espera(0.6)
	check(not p.montado and h.na_mao(), "desceu: ela volta para a mão")
	p.corpo.acao = "beber"
	await passos(4)
	var bebendo: bool = not h.na_mao()
	p.corpo.acao = ""
	await passos(4)
	check(bebendo and h.na_mao(), "para beber ela sai da mão e volta")

	p.trocar_arma()
	while p._troca_t >= 0.0:
		await passos(1)
	await passos(6)
	check(p.weapon_id == "lamina_sino" and not h.na_mao() and p.corpo.punho.visible and not is_instance_valid(h._harpa_mao) and h._harpa_costas.visible, "Tab de novo: a espada na mão, a harpa nas costas e a mão esquerda vazia")

	com([], "bardo", true)
	p.cair_morto()
	await passos(20)
	p._respawn()
	await passos(6)
	check(h.na_mao() and not p.corpo.em_golpe(), "caiu e voltou: a harpa está na mão")

	# a passiva: a cada 5 notas que acertam, quem está perto recupera vida
	com([], "bardo", true)
	p.health = p.max_health * 0.5
	p.hit_count = 0
	e1 = alvo(4.0)
	for i in 5:
		p.attack_cd = 0.0
		p._attack(false, false, "nota_dedo")
		await espera(0.35)
		if i == 3:
			check(p.health < p.max_health * 0.515, "quatro notas ainda não curam")
	check(p.health > p.max_health * 0.525, "Nota viva: a quinta cura quem está perto (%.0f de %.0f)" % [p.health, p.max_health])


func _run() -> void:
	await espera(2.0)
	main.menu.close()
	p = main.player
	b = p.bardo
	main._choose_oficio(p, "bardo", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	com([])

	# ---------- as sequências
	var fechadas := {}
	for l1 in "cde":
		for l2 in "cde":
			for l3 in "cde":
				b.parar()
				var antes: int = b.fechou_n
				for l in [l1, l2, l3]:
					b.somar(l)
				if b.fechou_n > antes:
					fechadas[l1 + l2 + l3] = b.fechou
	check(fechadas == {"ccd": "cura", "cce": "ataque", "cde": "defesa"}, "só C C E, C C D e C D E fecham, na ordem (%s)" % fechadas)
	b.parar()
	for l in "eccce":
		b.somar(l)
	check(b.fechou == "ataque" and b.tocados == "", "acorde a mais antes não atrapalha: valem os três últimos")
	b.parar()
	b.somar("c")
	b.somar("d")
	check(b.tocados == "cd" and b.seguintes() == {"defesa": "e"}, "depois de C D só falta o E da defesa")
	b.somar("d")
	check(b.tocados == "", "C D D não leva a nada: a pauta limpa")
	b.somar("c")
	b.passo(b.LEMBRA + 0.1, 0.0)
	check(b.tocados == "", "depois de %d s sem tocar a sequência se perde" % int(b.LEMBRA))

	# ---------- botão do meio: acorde C e nenhuma marca no mapa
	com([])
	var e1 = alvo(6.0)
	var marcas: int = main.comunicacao.pings.size()
	await passos(30)  # a câmera chega
	await cursor_em(e1.global_position)
	await clique_do_meio()
	check(p.corpo != null and p.corpo.golpe == "acorde_c" and p.corpo.golpe_na_harpa, "o botão do meio toca o acorde C")
	check(p.corpo.harpa.na_mao() and not p.corpo.punho.visible, "a harpa vem para a mão e a arma vai para as costas")
	await espera(0.7)
	check(b.tocados == "c", "o C entra na pauta")
	var dano: float = float(Game.WEAPONS["lamina_sino"]["dano"]) * p.damage_mult()
	quase(perdeu(e1), dano * b.NOTA_DANO, "a nota fere o inimigo da mira", 0.05)
	check(main.comunicacao.pings.size() == marcas, "o botão do meio do Bardo não marca o mapa")
	com([])
	e1 = alvo(6.0, Vector3(1, 0, -0.4).normalized())
	var na_frente = alvo(3.0)
	await cursor_em(e1.global_position)
	await clique_do_meio()
	await espera(0.7)
	check(perdeu(e1) > 0.0 and perdeu(na_frente) == 0.0, "a nota vai para o cursor, mesmo com ele de lado e o mouse parado")
	com([])
	e1 = alvo(6.0, Vector3(0, 0, -1))
	b._nota()
	await espera(0.35)
	quase(perdeu(e1), 0.0, "quem está atrás não leva a nota")
	com([])
	e1 = alvo(4.0)
	e1.global_position.y -= 150.0
	b._nota()
	b._onda()
	await espera(0.35)
	quase(perdeu(e1), 0.0, "quem está na Fenda, embaixo do mapa, não leva nada")

	# ---------- montado: o botão do meio desce da sela e o acorde sai
	com([])
	main.montarias.carregar_salvos(["brasalisco"], p)
	main.montarias.alternar(p)
	await espera(0.6)
	var na_sela: bool = p.montado
	await clique_do_meio()
	await espera(1.0)
	check(na_sela and not p.montado and b.tocados == "c", "montado, o botão do meio desce da sela e toca")

	# ---------- outra classe: o botão do meio continua marcando
	com([], "batedor")
	await espera(0.3)
	main.comunicacao._espera = 0.0
	marcas = main.comunicacao.pings.size()
	await clique_do_meio()
	check(main.comunicacao.pings.size() == marcas + 1 and b.tocados == "", "nas outras classes o botão do meio marca no mapa")
	check(not p.corpo.harpa.usa, "e não há harpa nas costas")

	# ---------- E e R: a habilidade grande leva o acorde junto; sem ela, sai só o acorde
	com([])
	await toca("skill")
	check(p.cantando_left > 0.0 and b.tocados == "", "E com a Canção pronta: canta (e o E sozinho não começa Harmonia)")
	com([])
	b.somar("c")
	b.somar("c")
	await toca("skill")
	check(p.cantando_left > 0.0 and b.fechou == "ataque" and b.ataque_left > 0.0, "a Canção também soa o E: C C + Canção fecha a Harmonia de Ataque")
	com([])
	p.skill_cd = 10.0
	b.somar("c")
	b.somar("c")
	e1 = alvo(4.0)
	var e2 = alvo(4.0, Vector3(0, 0, -1))
	dano = float(Game.WEAPONS["lamina_sino"]["dano"]) * p.damage_mult()
	await toca("skill")
	check(p.cantando_left <= 0.0 and b.ataque_left > 0.0, "E com a Canção recarregando toca só o acorde")
	quase(perdeu(e1), dano * b.ONDA_DANO, "a onda do E fere quem está na frente", 0.05)
	check(perdeu(e2) == 0.0 and e1.lento_left > 0.0 and e2.lento_left <= 0.0, "a onda atrasa quem pega e não pega quem está atrás")
	check(b.cd["e"] > 0.0 and b.golpe("skill", false) == "" and b.golpe("skill", true) == "cancao", "o E descansa %d s" % int(b.RECARGA["e"]))
	com([])
	p.health = p.max_health * 0.5
	await toca("skill2")
	check(p.health > p.max_health * 0.53, "R antes de aprender o Refrão já toca o D, que cura (%.0f de %.0f)" % [p.health, p.max_health])
	com(["o1", "o2", "o3"])
	b.somar("c")
	b.somar("c")
	p.health = p.max_health * 0.5
	await toca("skill2")
	check(p.protecao_left > 0.0 and b.fechou == "cura", "com o Refrão aprendido, R solta o Refrão e soa o D")

	# ---------- o que cada Harmonia dá
	com([])
	var antes_mult: float = p.damage_mult()
	b._harmonia("ataque")
	quase(p.damage_mult() / antes_mult, 1.0 + b.ATAQUE, "Harmonia de Ataque: dano a mais")
	com([])
	var normal := leva()
	b._harmonia("defesa")
	quase(leva() / normal, 1.0 - b.DEFESA, "Harmonia de Defesa: dano a menos")
	com([])
	p.health = p.max_health * 0.4
	b._harmonia("cura")
	quase(p.health / p.max_health, 0.4 + b.CURA, "Harmonia de Cura: vida na hora", 0.03)
	b._harmonia("ataque")
	b._harmonia("defesa")
	var ids: Array = main.EfeitosAtivos.lista(main, p).map(func(x): return String(x["id"]))
	check("harmonia_ataque" in ids and "harmonia_defesa" in ids, "a faixa mostra as duas Harmonias")
	var f: Array = p.foto_efeitos()
	b.parar()
	check(p.foto_efeitos().is_empty(), "sem bônus a fotografia volta a ficar vazia")
	p.aplicar_efeitos(f)
	check(b.ataque_left > 0.0 and b.defesa_left > 0.0, "o convidado recebe as Harmonias pela fotografia")
	b.contar(b.DURA + 0.1)
	check(not b.ativo(), "as Harmonias acabam depois de %d s" % int(b.DURA))

	# ---------- na tela
	com([])
	b.somar("c")
	await passos(12)
	main._update_hud()
	check(main.hud.slot_acorde.visible and main.hud.harmonias.visible and String(main.hud.harmonias.estado["tocados"]) == "c", "o Bardo vê o espaço do acorde e as três Harmonias")
	com([], "batedor")
	main._update_hud()
	check(not main.hud.slot_acorde.visible and not main.hud.harmonias.visible and main.hud.slot_q.nota == "", "as outras classes não veem")

	# ---------- a harpa volta para as costas
	com([])
	await toca("acorde")
	check(p.corpo.harpa.na_mao(), "toca: harpa na mão")
	await espera(0.5)
	p._anim_golpe(false)
	check(not p.corpo.harpa.na_mao() and p.corpo.punho.visible, "atacou: a arma volta para a mão na hora")
	com([])
	await toca("acorde")
	await espera(Harpa.FICA + Harpa.GUARDA_DUR + 1.2)
	check(p.corpo.harpa.estado == Harpa.COSTAS_ and p.corpo.punho.visible, "parou de tocar: guarda a harpa sozinho")

	# ---------- C C E depressa: o segundo C espera a vez dele e o E sai depois, na ordem
	com([])
	p.usar_habilidade("acorde")
	await passos(18)
	p.usar_habilidade("acorde")
	await passos(8)
	p.usar_habilidade("skill")
	await espera(2.2)
	check(b.fechou == "ataque" and b.ataque_left > 0.0, "C C E apertados depressa fecham a Harmonia")
	com([])
	await espera(1.2)
	b.cd["d"] = 3.0
	p.usar_habilidade("skill2")
	check(p._quer_hab == "" and not p.corpo.em_golpe(), "com o D longe de voltar, o R não toca nada nem entra na fila")

	# ---------- caiu no meio do toque
	com([])
	p.usar_habilidade("acorde")
	await passos(5)
	p._quer_hab = "acorde"
	p.respawn_left = 8.0
	var qualidade = Game.settings["qualidade"]
	Game.settings["qualidade"] = "alta"  # na Baixa a luz no corpo não existe; e sem tela os efeitos não saem sozinhos
	const Vfx = preload("res://scripts/vfx_habilidades.gd")
	Vfx.aura(p, "harmonia_ataque", Vfx._pal(Vfx.RECEITAS["harmonia_ataque"]), 12.0, 0.26)
	Game.settings["qualidade"] = qualidade
	await passos(2)
	var brilhava: bool = p.visual.has_node("Aura_harmonia_ataque")
	p.cair_morto()
	await passos(6)
	check(not p.corpo.em_golpe() and p.corpo.harpa.estado == Harpa.COSTAS_ and p._quer_hab == "", "caiu tocando: larga a harpa e o que estava na fila")
	await passos(20)
	check(brilhava, "a Harmonia acende o corpo de quem a recebe")
	check(not p.visual.has_node("Aura_harmonia_ataque"), "quem cai perde a luz dela junto com o bônus")
	p._respawn()
	await passos(6)
	check(p.corpo.punho.visible and b.tocados == "", "volta com a arma na mão e a pauta limpa")
	p.usar_habilidade("acorde")
	await passos(20)
	com([], "batedor")
	await passos(4)
	check(p.corpo.punho.visible and p.corpo._sk.get_node("MaoFechada").gesto != "harpa", "trocar de classe com a harpa na mão devolve a arma")

	await _a_harpa_e_a_arma()

	# ---------- tecla já usada por quem jogava antes de o acorde existir; e a explicação em inglês
	Game.settings["teclas"] = {"frasco": -MOUSE_BUTTON_MIDDLE}
	Game._aplicar_teclas()
	check(Game.tecla_principal("frasco") == -MOUSE_BUTTON_MIDDLE and Game.tecla_principal("acorde") == KEY_CTRL, "quem pôs o frasco no botão do meio fica com ele, e o acorde vai para a tecla que sobrou")
	Game.restaurar_teclas()
	check(Game.tecla_principal("acorde") == -MOUSE_BUTTON_MIDDLE, "o padrão do acorde é o botão do meio")
	Game.remapear("dash", KEY_SPACE, false)
	check(InputMap.action_get_events("ping").any(func(ev): return Game._codigo(ev) == -MOUSE_BUTTON_MIDDLE), "trocar outra tecla não tira a marca no mapa do botão do meio")
	Game.settings["teclas"] = {}
	Game._aplicar_teclas()
	Game.restaurar_teclas()
	const Idioma = preload("res://scripts/idioma.gd")
	Idioma.aplicar("en")
	var ing: String = b.explica()
	Idioma.aplicar("pt")
	check(ing.begins_with("Middle click plays"), "a explicação dos acordes sai toda em inglês (%s)" % ing.left(60))

	# ---------- o rugido dos chefes humanoides
	for tipo in ["bruto_elite", "capitao", "guardiao", "escoria", "besouro_raiz"]:
		com([])
		var ch = main._make_enemy(tipo, p.global_position + p.facing * 7.0)
		var rugiu := false
		for i in 60:
			await get_tree().physics_frame
			rugiu = rugiu or ch.modelo._acao_rig == "rugido"
			if rugiu:
				break
		var de: Vector3 = ch.global_position
		await passos(40)
		check(rugiu and ch.modelo._acao_rig == "rugido" and ch.windup_left <= 0.0 and Util.flat_dist(de, ch.global_position) < 0.5, "%s vê o jogador, planta os pés e ruge" % tipo)
		await passos(90)
		check(ch.modelo._acao_rig != "rugido" and Util.flat_dist(de, ch.global_position) > 0.8, "e depois vem para cima")
	com([])
	var perto = main._make_enemy("capitao", p.global_position + p.facing * 2.5)
	await passos(20)
	check(perto.modelo._acao_rig != "rugido", "com o jogador já em cima, ele não para para rugir")
	com([])
	var longe = main._make_enemy("capitao", p.global_position + p.facing * 13.0)
	await passos(40)
	check(longe.modelo._acao_rig != "rugido", "de longe o Capitão ainda não viu ninguém")
	longe.take_hit(5.0, p)
	await passos(6)
	check(longe.modelo._acao_rig == "rugido", "acertado de longe, ele ruge na hora")
	longe.stun(0.3)
	check(longe.modelo._acao_rig != "rugido" and longe.parado_left <= 0.0, "a tontura corta o rugido")
	await passos(30)
	check(longe.modelo._acao_rig != "rugido", "e ele não ruge de novo no meio da luta")

	# ---------- a Muralha Viva: parado, o corpo inteiro atrás do escudo; andando, o ombro na frente
	com([], "baluarte")
	p.weapon_id = "espada_vigia"
	p.apply_loadout(true)
	await espera(0.6)
	var alto: float = p.corpo.camada._ult[""].y
	p.baluarte.muralha_left = 5.0
	await espera(0.8)
	check(p.corpo.guarda == "muralha" and p.corpo.camada._clipe == "escudo_firme" and p.corpo.camada._ult[""].y < alto - 0.15, "Muralha Viva: agachado atrás do escudo (quadril de %.2f a %.2f m)" % [alto, p.corpo.camada._ult[""].y])
	p.baluarte.parar()
	await espera(0.8)
	check(p.corpo.camada._clipe != "escudo_firme" and p.corpo.camada._ult[""].y > alto - 0.05, "acabou: volta a ficar em pé")

	print("BARDO OK" if falhas.is_empty() else "BARDO FALHOU:\n  " + "\n  ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)
