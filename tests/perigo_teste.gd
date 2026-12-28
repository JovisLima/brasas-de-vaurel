## Teste do perigo das terras (scripts/perigo.gd e golpes_terra.gd): força, prêmio e veteranos por terra e por dia, o golpe
## de cada terra, as caveiras do mapa, o aviso do barqueiro e a foto do coop. No fim imprime a tabela de força por terra.
## Uso: godot --headless --path . --fixed-fps 30 res://tests/perigo_teste.tscn   (termina com "PERIGO OK" ou as falhas)
extends Node

const Perigo = preload("res://scripts/perigo.gd")
const Util = preload("res://scripts/util.gd")

var main
var p
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(5)
	Save.season_path = "user://perigo_teste_temporada.json"
	Save.account_path = "user://perigo_teste_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func quase(a: float, b: float, nome: String) -> void:
	check(absf(a - b) <= maxf(absf(b) * 0.02, 0.01), "%s (%.2f, esperado %.2f)" % [nome, a, b])


func espera(s: float) -> void:
	await get_tree().create_timer(s, true, true, false).timeout


func regiao(bioma: String) -> Dictionary:
	return main.regioes.filter(func(r): return r["bioma"] == bioma)[0]


func sem_monstros() -> void:
	main.guards.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()


## Um ponto plano e seco da região, para as contas do chão não dependerem do relevo.
func lugar(bioma: String) -> Vector3:
	var c: Vector3 = regiao(bioma)["centro"]
	for i in 200:
		var a := i * 2.39996
		var q: Vector3 = c + Vector3(cos(a), 0, sin(a)) * (4.0 + 0.5 * i)
		if not main.em_lago(q, 9.0) and not main.relevo.no_mar(q, 9.0) and main.relevo.inclinacao(q) < 0.12:
			q.y = main.altura(q)
			return q
	return c


func por_jogador(onde: Vector3) -> void:
	p.global_position = Vector3(onde.x, main.altura(onde) + 0.2, onde.z)
	p.velocity = Vector3.ZERO
	p.males.clear()
	p.queima = 0.0
	p.max_health = 100000.0
	p.health = 100000.0


func _run() -> void:
	p = main.player
	await espera(0.3)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	main.day = 1

	# ---------- caveiras
	var ordem := ["sino", "bosque", "charco", "gelo", "cinzas"]
	var cav: Array = ordem.map(func(t): return Perigo.caveiras_da_terra(main, t))
	check(cav == [0, 1, 2, 3, 4], "caveiras no dia 1, da terra mais segura à mais perigosa: %s" % [cav])
	main.day = 7
	cav = ordem.map(func(t): return Perigo.caveiras_da_terra(main, t))
	check(cav == [1, 2, 3, 4, 5], "e no dia 7: %s" % [cav])
	main.day = 1
	for r in main.regioes:
		check(Perigo.GRAU.has(r["bioma"]) and Perigo.ELEMENTO.has(r["bioma"]) and Perigo.TESOURO.has(r["bioma"]) and Game.NOMES_ESTOQUE.has(Perigo.TESOURO[r["bioma"]]), "%s tem grau, elemento e material" % r["nome"])

	# ---------- força por terra e por dia
	sem_monstros()
	await get_tree().physics_frame
	var perto = main.novo_guarda("enfumado", regiao("campina")["centro"])
	var longe = null
	while longe == null or longe.veterano != "":  # o comum; o veterano vem logo adiante
		longe = main.novo_guarda("enfumado", regiao("cinzas")["centro"])
	var noite = main._make_enemy("enfumado", regiao("cinzas")["centro"])
	quase(longe.max_health / perto.max_health, Perigo.VIDA[4], "vida nas Cinzas contra a da terra da vila")
	quase(longe.damage / perto.damage, Perigo.DANO[4], "dano nas Cinzas contra o da terra da vila")
	quase(noite.max_health, perto.max_health, "quem vem com a noite não ganha a força da terra")
	check(perto.is_guard and perto.home != Vector3.ZERO, "o morador guarda o lugar dele")
	main.guards.append({"area": "teste", "tipo": "enfumado", "no": perto})
	var v1: float = perto.max_health
	perto.health = v1 * 0.5
	main.day = 9
	main._populate_camps()
	quase(perto.max_health / v1, main.forca_da_noite() * (1.0 + Perigo.VIDA_DIA * 8), "quem sobrou do dia 1 endurece até o dia 9")
	quase(perto.health / perto.max_health, 0.5, "e a ferida dele continua do mesmo tamanho")
	var hoje = main.novo_guarda("enfumado", regiao("campina")["centro"])
	quase(perto.max_health, hoje.max_health / (Perigo.VETERANO_VIDA if hoje.veterano != "" else 1.0), "e fica igual a quem chega hoje")

	# ---------- veteranos
	main.day = 1
	var conta := {"campina": 0, "cinzas": 0}
	for b in conta:
		for i in 300:
			var e = main.novo_guarda("enfumado", regiao(b)["centro"])
			conta[b] += 1 if e.veterano != "" else 0
			e.free()
	check(conta["campina"] == 0 and conta["cinzas"] > 25 and conta["cinzas"] < 85, "veteranos em 300, no dia 1: %s" % [conta])
	check(not Perigo.pode_veterano(main.EnemyScript.KINDS["carneiro"]) and not Perigo.pode_veterano(main.EnemyScript.KINDS["capitao"]), "bicho manso e grande não viram veteranos")
	sem_monstros()

	# ---------- o golpe de cada terra: aparece antes, fere quem fica e não quem sai ou rola
	main.day = 7
	for b in Perigo.ELEMENTO:
		var onde := lugar(b)
		for grande in [false, true]:
			var e = main.novo_guarda("capitao" if grande else "enfumado", onde)
			if not grande:
				while e.veterano == "":
					e.free()
					e = main.novo_guarda("enfumado", onde)
			e.set_physics_process(false)
			check(e.golpe_terra == Perigo.ELEMENTO[b], "%s em %s sabe o golpe de %s" % ["grande" if grande else "veterano", b, e.golpe_terra])
			var alvo_em := onde + Vector3(2.6, 0, 0)
			p.traje = {"gelo": "traje_geada", "cinzas": "traje_brasa"}.get(b, "")  # senão o clima entra na conta
			for jeito in ["parado", "fora"] if grande else ["parado"]:
				main.golpes_terra._ultimos.clear()
				por_jogador(alvo_em)
				await get_tree().physics_frame
				var planta: float = main.golpes_terra.usar(e, p)
				check(planta > 0.8, "ele planta os pés (%.1f s)" % planta)
				var antes: float = p.health
				await espera(0.4)
				check(p.health == antes, "%s %s: nada fere antes da hora" % [b, jeito])
				if jeito == "fora":
					por_jogador(onde + Vector3(0, 0, 16.0))
					antes = p.health
				await espera(2.8)
				var levou := antes - float(p.health)
				if jeito == "fora":
					check(levou <= 0.0, "%s: quem sai a tempo não leva nada (%.0f)" % [b, levou])
				else:
					check(levou > 1.0, "%s: quem fica leva (%.0f, %.1f golpes dele)" % [b, levou, levou / e.damage])
			e.free()
	main.golpes_terra._ultimos.clear()
	var bravo = main.novo_guarda("capitao", lugar("gelo"))
	var outro = main.novo_guarda("capitao", bravo.global_position + Vector3(3, 0, 0))
	por_jogador(bravo.global_position + Vector3(2.5, 0, 0))
	await get_tree().physics_frame
	check(main.golpes_terra.usar(bravo, p) > 0.0 and main.golpes_terra.usar(outro, p) == 0.0, "no mesmo bando eles se revezam")
	outro.free()
	bravo.set_physics_process(true)
	bravo.golpe_terra = "gelo"
	bravo._golpe_cd = 0.0
	bravo._desafiou = true
	await espera(main.golpes_terra.VEZ + 1.5)
	check(bravo._golpe_cd > 4.0, "na luta de verdade ele usa sozinho (%.1f)" % bravo._golpe_cd)
	sem_monstros()

	# ---------- prêmios
	main.day = 1
	var bau_perto := Perigo.achados({"brasa": Vector2i(10, 20)}, 0)
	var bau_longe := Perigo.achados({"brasa": Vector2i(10, 20)}, 4)
	check(bau_perto["brasa"] == Vector2i(10, 20) and bau_longe["brasa"] == Vector2i(21, 42), "baú das Cinzas rende o dobro (%s)" % bau_longe["brasa"])
	check(Perigo.chance_material(main, regiao("cinzas")["centro"]) > Perigo.chance_material(main, regiao("campina")["centro"]), "mais material do bioma longe da vila")
	Game.fragments = 0
	var armas := func() -> int: return get_tree().get_nodes_in_group("armas_caidas").size()
	var c0: int = armas.call()
	for i in 200:
		var e = main.novo_guarda("capitao", regiao("cinzas")["centro"])
		Perigo.premio(main, e)
		e.free()
	check(armas.call() == c0, "nenhuma arma rara antes do primeiro colosso")
	Game.fragments = 1
	for i in 200:
		var e = main.novo_guarda("capitao", regiao("cinzas")["centro"])
		Perigo.premio(main, e)
		e.free()
	var caiu: int = armas.call() - c0
	check(caiu >= 3, "depois dele às vezes cai uma (%d em 200)" % caiu)
	check(Perigo.arma_rara(main) == "" or String(Game.WEAPONS[Perigo.arma_rara(main)]["raridade"]) == "raro", "e nunca uma lendária")
	check(main.drops.drops.values().any(func(d): return d["tipo"] == "obsidiana"), "os grandes largam o material da terra")
	var xp := {}
	for b in ["campina", "cinzas"]:
		sem_monstros()
		for id in main.drops.drops.keys():
			main.drops.drops[id]["no"].free()
		main.drops.drops.clear()
		main.novo_guarda("capitao", regiao(b)["centro"]).take_hit(99999.0, null)
		xp[b] = 0
		for d in main.drops.drops.values():
			xp[b] += int(d["qtd"]) if d["tipo"] == "xp" else 0
	check(xp["cinzas"] > xp["campina"] * 2.5, "XP de um Capitão: %s" % [xp])

	# ---------- telas
	por_jogador(lugar("cinzas"))
	main.hud.set_area("Campo de Cinzas", 4)
	check(main.hud._caveiras.get_children().filter(func(c): return c.visible).size() == 4, "quatro caveiras ao lado do nome do lugar")
	check(main.hud.minimapa.ICONES.has("caveira") and main.hud.minimapa.textura("caveira") != null, "a caveira está no mapa e na legenda")
	p.nivel = 1
	check(main.travessia._aviso(p, "bosque").contains("caveira"), "o barqueiro avisa quem está fraco")
	p.nivel = 3
	check(main.travessia._aviso(p, "bosque") == "", "e deixa em paz quem está pronto")
	main.day = 7
	check(main.travessia._aviso(p, "bosque") != "", "mas a terra endurece com os dias")
	main.travessia._falar(p, "charco")
	check(main.menu.is_open and main.menu.info.text.contains("3 de 5 caveiras"), "a conversa diz o perigo de hoje")
	main.menu.close()

	# ---------- coop: a foto leva o veterano e o convidado o vê
	sem_monstros()
	por_jogador(lugar("cinzas"))
	var vet = main.novo_guarda("enfumado", p.global_position + Vector3(4, 0, 0))
	while vet.veterano == "":
		vet.free()
		vet = main.novo_guarda("enfumado", p.global_position + Vector3(4, 0, 0))
	var linha: Array = main.foto_rapida()["ini"].filter(func(d): return int(d[0]) == vet.get_instance_id())[0] if main.foto_rapida().has("ini") else []
	check(linha.size() > 9 and linha[9] == "fogo", "a foto leva a marca do veterano (%s)" % [linha])
	main._aplicar_inimigos([linha])
	var copia = main.inimigos_rede.get(vet.get_instance_id())
	check(copia != null and copia.veterano == "fogo", "e o convidado monta a aura")
	main.impactos.efeito_local("gesto_terra", copia.global_position, [vet.get_instance_id(), 1.0])
	await espera(1.3)
	sem_monstros()

	_tabela()
	print("PERIGO OK" if falhas.is_empty() else "PERIGO: %d falha(s)\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)


## Vida e dano médios de quem mora em cada região (sem contar veteranos), hoje e antes do perigo.gd, com quantos segundos um
## jogador do dia leva para derrubar e quantos golpes aguenta. Dano por segundo, vida e defesa: o que se tem naquele dia.
func _tabela() -> void:
	var gente := {1: [45.0, 100.0, 0.0], 5: [110.0, 190.0, 0.2], 9: [160.0, 235.0, 0.3], 13: [200.0, 250.0, 0.33], 18: [240.0, 290.0, 0.4]}
	print("\nregião | dia | vida antes→agora | dano antes→agora | s para derrubar | golpes que aguenta | Capitão: vida, s")
	for r in main.regioes:
		var b := String(r["bioma"])
		var tipos: Array = main.exploracao.BANDOS[b].map(func(x): return x[0]) + r["guardas"]
		var vida := 0.0
		var dano := 0.0
		for k in tipos:
			vida += float(main.EnemyScript.KINDS[k]["vida"]) / tipos.size()
			dano += float(main.EnemyScript.KINDS[k]["dano"]) / tipos.size()
		for dia in gente:
			main.day = dia
			var g := Perigo.grau(b)
			var n: float = main.forca_da_noite()
			var d := Perigo._dos_dias(main)
			var v: float = vida * Perigo.VIDA[g] * d.x
			var f: float = dano * Perigo.DANO[g] * d.y
			var j: Array = gente[dia]
			var cap: float = 520.0 * Perigo.VIDA[g] * d.x
			print("%s | %d | %.0f→%.0f | %.0f→%.0f | %.1f | %.0f | %.0f, %.0f" % [r["nome"], dia, vida * n, v, dano * n, f, v / j[0], j[1] / (f * (1.0 - j[2])), cap, cap / j[0]])
