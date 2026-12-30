## Teste da munição das torres-brasa (scripts/municao.gd): forja do Ivo, tela da torre, tiros, fraquezas, chuva, avisos e
## salvamento (inclusive o de antes da munição).
## Uso: godot --headless --path . res://tests/municao_teste.tscn   (termina com "MUNICAO OK" ou a lista de falhas)
extends Node

const Municao = preload("res://scripts/municao.gd")
const Elementos = preload("res://scripts/elementos.gd")

var main
var p
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://municao_teste_temporada.json"
	Save.account_path = "user://municao_teste_conta.json"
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
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(s, true, false, true).timeout


func apertar(trecho: String) -> bool:
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo")).contains(trecho) and not b.disabled:
			b.pressed.emit()
			return true
	return false


func opcao(trecho: String) -> Dictionary:
	for b in main.menu.list.get_children():
		if b is Button and String(b.get_meta("rotulo")).contains(trecho):
			return b.get_meta("opt")
	return {}


func alvo(torre, el: String) -> Node3D:
	var e = main._make_enemy("enfumado", torre.global_position + Vector3(0, 0, 6.0))
	e.set_physics_process(false)
	e.elemento = el
	e.max_health = 5000.0
	e.health = 5000.0
	return e


## Vida que um tiro da torre tira de um alvo com o elemento `el`.
func tiro(torre, tipo: String, el: String) -> float:
	var e := alvo(torre, el)
	torre.definir_municao(tipo, 10)
	torre.fire_cd = 0.0
	torre._physics_process(0.1)
	await espera(0.35)
	var d: float = e.max_health - e.health
	queimou = e.queima_left
	e.free()
	return d

var queimou := 0.0


func _run() -> void:
	await espera(1.0)
	main.menu.close()
	p = main.player
	main._choose_oficio(p, "fundidor", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.tempo.definir("")
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(false)
	p.set_physics_process(false)
	Game.stock.clear()
	Game.mochila(p).clear()

	# ---------- forja do Ivo
	main._open_forge(p, "arma")
	check(opcao("Munição de fogo").get("forma", "") == "quadro" and not opcao("Munição de fogo")["enabled"], "o Ivo mostra a munição, e sem material ela não sai")
	check(main.menu.list.get_children().filter(func(b): return b.has_meta("opt") and String(b.get_meta("opt").get("grupo", "")) == "Munição das torres").size() == 6 and opcao("Munição comum").is_empty(), "seis munições na forja, sem a comum")
	await espera(0.2)
	check(String(get_viewport().gui_get_focus_owner().get_meta("opt").get("imagem", "")).begins_with("arma_"), "a loja abre com o cursor nas armas")
	for t in Municao.TIPOS:
		for k in Municao.LOTES[t]["custo"]:
			Game.mochila(p)[k] = 10
		for k in Municao.LOTES[t]["custo"]:
			check(k in ["madeira", "pedra", "brasa", "gelo"] or Game.MATERIAIS_BIOMA.has(k), "%s: %s existe no mapa" % [t, k])
	main._open_forge(p, "arma")
	check(apertar("Munição de gelo"), "fabricar munição de gelo")
	check(int(Game.stock.get("mun_gelo", 0)) == 20 and Game.total("gelo") == 8 and Game.total("brasa") == 9, "20 tiros de gelo vão para o Baú da Vila")
	await espera(0.2)
	check(main.menu.is_open and String(get_viewport().gui_get_focus_owner().get_meta("opt").get("imagem", "")) == "mun_gelo", "a loja continua aberta na mesma munição")
	main.menu.close()

	# ---------- a torre
	for k in Game.COSTS["torre"]:
		Game.add(k, 30)
	check(main.try_build("torre", Vector3(-30, 0, 30), Vector3.FORWARD, p), "erguer uma torre")
	var torre = get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre").back()
	torre.set_physics_process(false)
	check(torre.municao == 0 and torre.mun_tipo == "comum", "torre nova vem com a comum")
	p.global_position = torre.global_position + Vector3(0, 0.4, 1.6)
	check(main._nearest_station(p) == torre, "o F pega a torre inteira")
	await espera(0.1)
	main.interact(p)
	check(main.menu.is_open and main.menu.title_label.text == "Torre-brasa", "F abre a tela da torre (%s, %s)" % [main.menu.title_label.text if main.menu.is_open else "fechada", main._nearest_station(p)])
	check(not opcao("Munição de raio")["enabled"] and String(opcao("Munição de raio")["ficha"]["aviso"]).contains("âmbar"), "a que falta diz o que o Ivo precisa")
	check(opcao("Consertar").is_empty(), "torre inteira não oferece conserto")
	check(not opcao("Munição comum")["enabled"] and opcao("Munição comum").get("selo", "") == "uso", "a comum aparece como a que está em uso")
	check(apertar("Carregar: Munição de gelo"), "carregar a de gelo")
	check(torre.mun_tipo == "gelo" and torre.municao == 20 and Game.total("mun_gelo") == 0, "os 20 tiros entram na torre")
	Game.stock["mun_gelo"] = 70
	await espera(0.1)
	main.interact(p)
	check(apertar("Carregar: Munição de gelo") and torre.municao == 60 and Game.total("mun_gelo") == 30, "entra só o que cabe (60)")
	await espera(0.1)
	main.interact(p)
	check(apertar("Usar: Munição comum"), "voltar à comum")
	check(torre.mun_tipo == "comum" and torre.municao == 0 and Game.total("mun_gelo") == 90 and Game.total("mun_comum") == 0, "voltar à comum devolve os tiros de gelo ao baú")
	for k in main.custo_conserto_torre(torre):
		Game.add(k, 20)
	torre.health = torre.max_health * 0.5
	await espera(0.1)
	main.interact(p)
	check(apertar("Consertar a torre") and torre.health == torre.max_health, "a tela da torre conserta")
	main.menu.close()

	# ---------- tiros e fraquezas
	var dif: String = main.dificuldade
	var danos := {}
	for d in ["chama_firme", "noite_sem_fim"]:
		main.dificuldade = d
		danos[d] = [1, 2, 3].map(func(n): torre.nivel_torre = n; return roundi(torre.dano_do_tiro() / main.resgates.mult_torre()))
	main.dificuldade = dif
	torre.nivel_torre = 1
	check(danos["chama_firme"] == [14, 22, 32] and danos["noite_sem_fim"] == [18, 27, 38], "dano por nível, e o da Noite sem Fim: %s" % danos)
	var base: float = torre.dano_do_tiro()
	quase(await tiro(torre, "comum", ""), base, "comum: dano da torre")
	check(torre.municao == 0 and torre.mun_tipo == "comum", "a comum não gasta")
	check(queimou > 1.0, "a comum deixa queimando")
	quase(await tiro(torre, "comum", "gelo"), base, "comum: igual em alvo com elemento")
	for el in Elementos.ORDEM:
		var fraco: String = Elementos.DADOS[el]["forte"][0]
		quase(await tiro(torre, el, fraco), base * 1.75, "%s bate forte em %s" % [el, fraco])
	quase(await tiro(torre, "gelo", "gelo"), base * 0.75, "gelo em alvo de gelo rende menos")
	check(torre.municao == 9, "cada tiro de elemento gasta um")
	check(queimou <= 0.0, "a de gelo não queima")
	quase(await tiro(torre, "gelo", ""), base, "gelo em alvo sem elemento: dano normal")
	await tiro(torre, "fogo", "")
	check(queimou > 3.0, "a de fogo queima o dobro")
	torre.brasa_fria = true
	quase(await tiro(torre, "fogo", ""), base * 0.6, "na chuva a de fogo perde força")
	quase(await tiro(torre, "raio", ""), base, "na chuva a de raio bate inteira")
	torre.brasa_fria = false

	# ---------- a de elemento acaba e a torre continua
	var e := alvo(torre, "agua")
	torre.definir_municao("gelo", 1)
	for i in 3:
		torre.fire_cd = 0.0
		torre._physics_process(0.1)
		await espera(0.25)
	check(torre.municao == 0 and torre.mun_tipo == "comum", "acabou a de gelo: volta sozinha para a comum")
	quase(e.max_health - e.health, base * 1.75 + base * 2.0, "um tiro de gelo e dois da comum")
	e.free()
	main.avisos_obras.atualizar()
	check(not main.avisos_obras.lista.any(func(a): return a["no"] == torre), "torre com a comum não pede nada")

	# ---------- salvamento
	torre.definir_municao("sombra", 17)
	Save.save_season(main)
	var salvo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Save.season_path))
	var c: Dictionary = salvo["construcoes"].filter(func(x): return x["tipo"] == "torre")[0]
	check(c["municao"] == "sombra" and int(c["tiros"]) == 17, "a munição da torre vai no salvamento")
	# do tempo em que a comum acabava: 50 tiros no baú, 20 na mochila e 10 na bolsa do convidado viram 6 de madeira e 8 de pedra
	var velho := salvo.duplicate(true)
	for x in velho["construcoes"]:
		x["municao"] = "comum"
		x["tiros"] = 0
	velho["estoque"] = {"madeira": 1, "mun_comum": 50, "mun_raio": 5}
	velho["mochila"] = {"mun_comum": 20}
	velho["convidados"] = {"x": {"mochila": {"sal": 2}, "alforje": {"mun_comum": 10}}}
	# de antes de haver munição
	var primeiro := salvo.duplicate(true)
	for x in primeiro["construcoes"]:
		x.erase("municao")
		x.erase("tiros")
	for caso in [[salvo, "sombra", 17, ""], [velho, "comum", 0, "6 de madeira e 8 de pedra"], [primeiro, "comum", 0, "nunca param"]]:
		for s in get_tree().get_nodes_in_group("structures"):
			s.free()
		Game.stock.clear()
		main._apply_save(caso[0])
		var t = get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre")[0]
		check(t.mun_tipo == caso[1] and t.municao == caso[2], "continuar: %s, %d tiros" % [t.mun_tipo, t.municao])
		if caso[0] == velho:
			check(Game.stock == {"madeira": 7, "pedra": 8, "mun_raio": 5} and Game.mochila(main.player).is_empty() and main.convidados_guardados["x"]["alforje"].is_empty(), "a comum guardada vira material: %s" % Game.stock)
		main.hud.toast("")
		main._retomada(false)
		check((main.hud.toast_label.text == "") if caso[3] == "" else main.hud.toast_label.text.contains(caso[3]), "aviso ao voltar: '%s'" % main.hud.toast_label.text)
	check(main.municao.novidade == "", "e conta uma vez só")

	print("MUNICAO OK" if falhas.is_empty() else "MUNICAO: %d falha(s)\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)
