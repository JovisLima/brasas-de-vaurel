## Salvar no meio da temporada e "Continuar": monta o mapa, mexe no dia, salva, monta outro mapa a partir do arquivo e
## compara. Uns 2 min. godot --headless --path . res://tests/salvar_teste.tscn
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas := 0


func _ready() -> void:
	seed(77)
	Save.season_path = "user://teste_salvar_temporada.json"
	Save.account_path = "user://teste_salvar_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


func montar(partida: Dictionary) -> void:
	if main != null:
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	Game.partida = partida
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for i in 400:
		await get_tree().physics_frame
		if not main.montando:
			break
	for i in 5:
		await get_tree().physics_frame
	# "Continuar" só repõe o salvamento quando o sino toca, uns quadros depois de o mapa ficar pronto
	for i in 300:
		if partida.is_empty() or not main.preparo:
			break
		await get_tree().process_frame


func continuar(nome: String) -> void:
	main._salvar_meio_se_der()
	var d: Dictionary = Save.load_season()
	check(not d.is_empty(), "%s: a temporada foi salva" % nome)
	await montar({"tipo": "continuar", "semente": int(d["semente"]), "dados": d})


func _run() -> void:
	_gravacao_segura()
	await montar({})
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await get_tree().physics_frame

	# --- dia 6: caravana já chegou, contrato feito, baús e um relicário abertos, Fenda aberta, alguém perdido
	main.day = 6
	main._update_caravan()
	check(main.caravana.a_caminho(), "dia par: a Caravana sai")
	main.caravana._chegar()
	main.contract_done = true
	var ofertas: Array = main.caravana.ofertas.duplicate(true)
	for c in main.chests:
		c.set_aberto(true)
	var rid: String = main.ruinas.ruinas.keys()[0]
	main.ruinas.ruinas[rid]["estado"] = "vencida"
	main.ruinas.abrir_relicario(rid)
	main.masmorra.abrir()
	var fenda: Array = main.masmorra.foto()
	main.resgates.aparecer("quim")
	main.ruina_andante.surgir()
	main.ruina_andante.tocaram = [1]
	main.player.health = 5.0
	main.masmorra.entrar(main.player)
	Game.fragments = 4
	Game.unlocks["arena:sino"] = true
	main.bell.level = 2
	main.bell.max_health = main.bell.vida_maxima()
	main.bell.health = 777.0
	var sino_max: float = main.bell.max_health
	check(is_equal_approx(sino_max, (float(Game.BELL_LEVELS[1]["vida"]) + 400.0) * 1.25), "sino: nível 2, reforjado e com a Sentinela (%d)" % int(sino_max))
	await continuar("dia")
	check(main.caravana.estado == "chegou" and main.contract_done and main.tobias.visible, "a Caravana continua na vila, com o contrato feito")
	check(main.caravana.ofertas == ofertas, "as mesmas ofertas")
	check(main.chests.all(func(c): return c.opened), "os baús abertos continuam vazios")
	check(main.ruinas.ruinas[rid]["estado"] == "saqueada", "o relicário saqueado continua vazio")
	check(main.masmorra.estado == "aberta" and main.masmorra.entrada_pos.is_equal_approx(fenda[1]) and main.masmorra.inimigos.size() == 5, "a Fenda de hoje continua aberta no mesmo lugar, com os guardas")
	check(main.resgates.perdido == "quim", "a pessoa perdida continua no mapa")
	check(main.ruina_andante.ativa and main.ruina_andante.tocaram == [1], "a Ruína Andante segue caminho, e o sino dela já foi tocado")
	check(main.player.health < 12.0, "a vida não enche ao continuar (%.0f)" % main.player.health)
	check(Util.flat_dist(main.player.global_position, fenda[1]) < 6.0, "quem salvou dentro da Fenda volta na boca dela")
	check(Game.unlocks.has("arma:arco_sentinela"), "temporada salva antes de a Sentinela deixar o Arco: a relíquia chega ao continuar")
	check(is_equal_approx(main.bell.max_health, sino_max) and absf(main.bell.health - 777.0) < 1.0, "a vida do sino é a mesma (%d de %d)" % [int(main.bell.health), int(main.bell.max_health)])
	main.bell.level = 3
	check(main.bell.vida_maxima() > sino_max, "sino no nível 3 ganha vida sem perder os bônus")

	# --- noite, com cada colosso no meio da luta
	Game.fragments = 0
	Game.unlocks.erase("arena:sino")
	main.masmorra.fechar()
	for caso in [["mae_lodo", 0.2], ["tecelao", 0.4], ["carapacu", 0.3], ["silencio", 0.2]]:
		main.is_night = true
		main._spawn_boss(caso[0])
		var b = main.colossus
		await get_tree().physics_frame
		await get_tree().physics_frame
		b.dry_left = 99.0
		b.splits_done = 3
		b.health = b.max_health * float(caso[1])
		b._soltar_sinos_mudos()
		if caso[0] == "silencio":
			b.fase = 2
		b._enfurecer()
		if caso[0] == "carapacu":
			b.shell_hp = 0.0
		if caso[0] == "tecelao":
			b.anchors[0].queue_free()
		if caso[0] == "silencio":
			b.shield = 1
		await get_tree().physics_frame
		var antes := {"fase": b.fase, "ancoras": b._anchors_alive(), "dano": b.damage, "escudo": b.shield}
		await continuar("noite, " + caso[0])
		b = main.colossus
		check(main.is_night and is_instance_valid(b) and b.kind == caso[0], "%s: volta à noite, com ele vivo" % caso[0])
		check(main.caravana.estado == "longe" and not main.tobias.visible, "%s: nada de Caravana no escuro" % caso[0])
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(b.fase == antes["fase"] and b._anchors_alive() == antes["ancoras"] and is_equal_approx(b.damage, antes["dano"]) and b.shield == antes["escudo"],
			"%s: fase %d, %d âncoras, dano %.1f, escudo %d (antes: %s)" % [caso[0], b.fase, b._anchors_alive(), b.damage, b.shield, antes])
		var vivos := get_tree().get_nodes_in_group("enemies").size()
		b.shield = 0
		b._soltar_sinos_mudos()
		b.take_hit(1.0, main.player)
		await get_tree().physics_frame
		check(b.fase == antes["fase"] and b._anchors_alive() == 0 and not b.divide_falta and get_tree().get_nodes_in_group("enemies").size() == vivos, "%s: o primeiro golpe não refaz a fúria nem as divisões" % caso[0])
		if caso[0] == "carapacu":
			check(b.shell_hp <= 0.0, "carapacu: a concha rachada continua rachada")
		b.health = 0.0
		b.queue_free()
		main.colossus = null
		await get_tree().physics_frame

	# --- coop: a bagagem de quem caiu volta para ele
	var p = main.PlayerScript.new()
	p.main = main
	p.remoto = true
	p.peer_id = 55
	main.add_child(p)
	main.remotos[55] = p
	main.progressao.receber_progresso(p, "fundidor", 3, [], "conta-de-teste")
	p.weapon_id = "espada_sal"
	p.armor_id = "manto_sal"
	Game.mochila(p)["pedra"] = 7
	main.remover_remoto(55)
	check(not Game.mochilas.has(55) and main.convidados_guardados.has("conta-de-teste"), "convidado saiu: a bagagem ficou guardada")
	main.is_night = false
	await continuar("convidado")
	var q = main.PlayerScript.new()
	q.main = main
	q.remoto = true
	q.peer_id = 56
	main.add_child(q)
	main.remotos[56] = q
	main.progressao.receber_progresso(q, "fundidor", 3, [], "conta-de-teste")
	check(q.weapon_id == "espada_sal" and q.armor_id == "manto_sal" and int(Game.mochila(q).get("pedra", 0)) == 7, "voltou com outro número: arma, armadura e mochila de antes")
	Save.delete_season()
	print("SALVAR falhas=%d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


## Um arquivo cortado no meio não pode zerar a conta: vale a cópia anterior.
func _gravacao_segura() -> void:
	Save._write_json(Save.season_path, {"n": 1})
	Save._write_json(Save.season_path, {"n": 2})
	check(int(Save.load_season()["n"]) == 2, "grava e lê")
	var f := FileAccess.open(Save.season_path, FileAccess.WRITE)
	f.store_string('{"n": 3, "metade": [1, 2')
	f.close()
	check(int(Save.load_season()["n"]) == 1, "arquivo cortado: lê a cópia anterior")
	Save._write_json(Save.season_path, {"n": 4})
	var g := FileAccess.open(Save.season_path, FileAccess.WRITE)
	g.close()
	check(int(Save.load_season()["n"]) == 1, "o arquivo cortado não virou a cópia de segurança")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Save.season_path))
	check(Save.has_season(), "caiu entre as duas trocas de nome: a temporada ainda existe")
	Save.delete_season()
	check(not Save.has_season(), "temporada terminada: a cópia também some")
