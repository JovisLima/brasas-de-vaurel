## Teste do que os pets fazem pelo dono (scripts/pets.gd): a ordem Buscar e a utilidade de cada mascote e companheiro.
## Uso: godot --headless --path . res://tests/pets_teste.tscn [-- buscar calor luz setas peso companheiros levas]
## Termina com "PETS OK" ou a lista de falhas.
extends Node

const Pets = preload("res://scripts/pets.gd")
const Util = preload("res://scripts/util.gd")

var main
var p
var pets
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://pets_teste_temporada.json"
	Save.account_path = "user://pets_teste_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	get_tree().create_timer(400.0, true, false, true).timeout.connect(func():
		print("PETS TRAVOU")
		get_tree().quit(2))
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func espera(s: float) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().create_timer(s, true, false, true).timeout


func mascote(id: String) -> void:
	Save.account["mascotes"] = main.mascotes.MASCOTES.keys()
	main.mascotes.escolher(id)
	await espera(0.2)


## O companheiro da espécie `esp` ao lado do jogador, ou nenhum ("").
func companheiro(esp: String):
	var antes = main.montarias.de(p.peer_id, false)
	if antes != null:
		main.montarias.soltar(antes, false)
		antes.queue_free()
	if esp == "":
		return null
	var b = main.montarias.criar(esp, p.global_position + Vector3(1.5, 0, 0))
	b.dono = p.peer_id
	await espera(0.1)
	return b


## Leva o jogador para `pos`, no chão.
func ir(pos: Vector3) -> void:
	p.global_position = Vector3(pos.x, main.altura(pos) + 0.2, pos.z)
	p.velocity = Vector3.ZERO
	# sem monstros em volta: eles tirariam vida e empurrariam o jogador no meio da conferência
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, pos) < 60.0:
			e.free()
	await espera(0.2)


## Um lugar onde o clima da terra é `clima`.
func terra(clima: String) -> Vector3:
	for r in main.regioes:
		if main.clima_em(r["centro"]) == clima:
			return r["centro"]
	return Vector3.INF


func _run() -> void:
	await espera(1.0)
	main.menu.close()
	p = main.player
	pets = main.pets
	main._choose_oficio(p, "fundidor", true)
	main.begin_season()
	await espera(0.3)
	main.cenas.pular()
	main.menu.close()
	main.tempo.definir("")
	main.phase_left = 9999.0
	Save.account["mascotes"] = []
	var partes := {"buscar": _buscar, "calor": _calor, "luz": _luz_e_lama, "setas": _setas, "peso": _peso, "companheiros": _companheiros, "levas": _levas}
	var so := OS.get_cmdline_user_args()
	for nome in partes:
		if so.is_empty() or so.has(nome):
			await partes[nome].call()
	print("PETS OK" if falhas.is_empty() else "PETS COM %d FALHAS: %s" % [falhas.size(), falhas])
	get_tree().quit(0 if falhas.is_empty() else 1)


func _buscar() -> void:
	var m: Dictionary = Game.mochila(p)
	m.clear()
	await mascote("")
	await companheiro("")
	m["pedra"] = 30
	pets.mandar(p)
	check(pets.viagens.is_empty() and int(m["pedra"]) == 30, "sem pet, Buscar só explica como ter um")
	await mascote("eco")
	m.clear()
	pets.mandar(p)
	check(pets.viagens.is_empty(), "com a mochila vazia ele não sai")
	m["pedra"] = 40
	m["sal"] = 10
	var antes := int(Game.stock.get("pedra", 0))
	await ir(Vector3(0, 0, 60))
	var pesava: float = Game.peso(p)
	await get_tree().process_frame
	Input.action_press("buscar")
	await get_tree().process_frame
	Input.action_release("buscar")
	await espera(0.3)
	var no = main.mascotes.nos.get(-1)
	check(pets.viagens.has(1) and int(m["pedra"]) == 20 and is_equal_approx(pesava - Game.peso(p), Pets.BUSCAR_KG), "a tecla manda o pet com 30 kg do que mais pesa (%s)" % [m])
	check(pets.estado(1, "mascote") == "parte" and no.visible, "primeiro ele é visto correndo para a vila")
	check(not pets.tem(p, "eco"), "enquanto está fora, não ajuda")
	pets.mandar(p)
	check(int(m["pedra"]) == 20, "uma viagem por vez")
	await espera(1.8)
	check(not no.visible and int(Game.stock.get("pedra", 0)) == antes, "depois ele some, e a carga ainda não chegou")
	pets.viagens[1]["resta"] = 30.05
	await espera(0.3)
	check(int(Game.stock.get("pedra", 0)) == antes + 20, "na metade do tempo a carga entra no Baú da Vila")
	pets.viagens[1]["resta"] = 0.05
	await espera(0.4)
	check(pets.viagens.is_empty() and no.visible and Util.flat_dist(no.global_position, p.global_position) < 4.0 and pets.tem(p, "eco"), "ele volta para o lado do dono e torna a ajudar")
	# salvar no meio da viagem não perde a carga, e nada entra duas vezes
	pets.mandar(p)
	pets.entregar_tudo()
	pets.viagens[1]["resta"] = 1.0
	await espera(0.2)
	check(int(Game.stock.get("pedra", 0)) == antes + 40, "salvar no meio da viagem entrega a carga uma vez só (%d)" % int(Game.stock.get("pedra", 0)))
	pets.viagens.clear()
	# baú cheio de tipos: só vai o que já tem lugar lá
	var cofre: Dictionary = Game.stock.duplicate()
	Game.stock.clear()
	for i in Game.BAU_ESPACOS:
		Game.stock["tipo%d" % i] = 1
	m.clear()
	m["la"] = 5
	check(pets.carga_de(p).is_empty(), "com o Baú sem lugar, o que é novo não vai")
	Game.stock = cofre
	# companheiro também leva, e só o mascote vai quando há os dois
	await mascote("")
	var b = await companheiro("cogumelo")
	m.clear()
	m["madeira"] = 12
	pets.mandar(p)
	await espera(2.0)
	check(not b.visible and int(Game.mochila(p).get("madeira", 0)) == 0 and pets.estado(1, "bicho") == "fora", "o companheiro domado também busca")
	check(not main._nearest_station(p) == b, "fora, ninguém fala com ele")
	var tinha := int(Game.stock.get("madeira", 0))
	main.montarias.soltar(b, false)
	check(b.visible and pets.viagens.is_empty() and int(Game.stock.get("madeira", 0)) == tinha + 12, "soltar o companheiro no meio deixa a carga no Baú")
	b.queue_free()
	await espera(0.1)
	# botão do inventário
	await mascote("eco")
	m["madeira"] = 5
	main.inventario.abrir("inventario")
	check(main.inventario.bt_pet.visible and not main.inventario.bt_pet.disabled, "o inventário tem o botão do pet")
	main.inventario.bt_pet.pressed.emit()
	await espera(0.2)
	check(pets.viagens.has(1) and not main.inventario.aberto, "o botão manda o pet e fecha o inventário")
	var ativos: Array = preload("res://scripts/efeitos_ativos.gd").lista(main, p).filter(func(e): return e["id"] == "buscar")
	check(ativos.size() == 1 and float(ativos[0]["resta"]) > 50.0, "o HUD conta o tempo até ele voltar")
	pets.viagens.clear()
	m.clear()


func _calor() -> void:
	var quente := terra("calor")
	check(quente != Vector3.INF, "há terra quente no mapa")
	await mascote("")
	await ir(quente)
	p.traje = ""
	check(main.sem_cura_clima(p) and not pets.segura(p, "calor"), "sem o Carapacinho o calor pega")
	await mascote("carapacu")
	check(pets.segura(p, "calor") and not main.sem_cura_clima(p) and not pets.segura(p, "frio"), "o Carapacinho segura o calor, e só o calor")
	await espera(1.0)
	var f: float = pets.folego(p)
	check(f < Pets.FOLEGO - 0.8 and f > Pets.FOLEGO - 3.0, "o fôlego dele vai gastando (%.1f)" % f)
	p.health = p.max_health

	main._clima_t = 0.0
	await espera(0.3)
	check(p.health >= p.max_health - 0.01, "enquanto dura, a terra quente não tira vida")
	pets.folegos[1] = 0.0
	check(main.sem_cura_clima(p), "sem fôlego, o calor volta a pegar")
	main._clima_t = 0.0
	await espera(0.3)
	check(p.health < p.max_health, "e a terra quente tira vida (%.0f de %.0f)" % [p.health, p.max_health])
	await ir(Vector3(0, 0, 14))
	await espera(1.0)
	check(pets.folego(p) > 0.3 and pets.folego(p) < 1.5, "fora do calor o fôlego volta aos poucos (%.1f)" % pets.folego(p))
	pets.folegos.clear()
	p.health = p.max_health


func _luz_e_lama() -> void:
	await mascote("tecelao")
	var no = main.mascotes.nos[-1]
	main.is_night = true
	await espera(2.4)
	check(no._luz.omni_range > 8.0 and no._luz.light_energy > 1.2, "o Tecelãozinho clareia a noite do dono (%.1f m, %.1f)" % [no._luz.omni_range, no._luz.light_energy])
	await mascote("carapacu")
	no = main.mascotes.nos[-1]
	await espera(2.0)
	check(no._luz.omni_range < 4.0 and no._luz.light_energy < 0.6, "os outros mascotes seguem com a luz fraca")
	main.is_night = false
	await mascote("")
	check(is_equal_approx(p.vel_lento(), 0.5), "sem a Lodinha, lento é metade da velocidade")
	var lodo = preload("res://scripts/mud.gd").new()
	main.add_child(lodo)
	lodo.global_position = p.global_position
	p.slow_left = 0.0
	await espera(0.2)
	check(p.slow_left > 0.0, "o lodo segura quem não tem a Lodinha")
	await mascote("mae_lodo")
	p.slow_left = 0.0
	await espera(0.2)
	check(p.slow_left <= 0.0 and is_equal_approx(p.vel_lento(), 0.75), "com ela o lodo não segura, e a lentidão pesa metade")
	lodo.queue_free()


func _setas() -> void:
	# Ecozinho: um minério de verdade no mapa
	await mascote("eco")
	var alvo = null
	for n in pets._acha("eco"):
		if n[0].global_position.y > -60.0 and not main.na_nevoa(n[0].global_position):
			alvo = n[0]
			break
	check(alvo != null, "há minério ou cristal no mapa")
	await ir(alvo.global_position + Vector3(8, 0, 0))
	await espera(0.6)
	var l: Array = pets.alvos("eco")
	check(l.size() >= 1 and l.size() <= 2 and l[0][0] < 9.0 and pets._setas["eco"][0].visible, "o Ecozinho aponta o minério mais perto (%s)" % [l.map(func(a): return snappedf(a[0], 0.1))])
	main.is_night = true
	await espera(0.7)
	check(not pets._setas["eco"][0].visible, "de noite as setas somem")
	main.is_night = false
	await mascote("silencio")
	var bau = main.chests.filter(func(c): return not c.opened and not main.na_nevoa(c.global_position))[0]
	await ir(bau.global_position + Vector3(10, 0, 0))
	await espera(0.6)
	check(not pets._setas["eco"][0].visible and pets.alvos("silencio").any(func(a): return a[1] == bau) and pets._setas["silencio"][0].visible, "o Silencinho mostra o baú fechado")
	bau.opened = true
	check(not pets.alvos("silencio").any(func(a): return a[1] == bau), "baú aberto deixa de ser apontado")
	bau.opened = false
	check(pets._acha("silencio").size() > main.chests.size(), "e também sabe dos segredos (%d coisas)" % pets._acha("silencio").size())
	await mascote("")
	await espera(0.6)
	check(not pets._setas["silencio"][0].visible, "sem ele, nada é apontado")


func _peso() -> void:
	var m: Dictionary = Game.mochila(p)
	m.clear()
	m["pedra"] = 60
	m["ferro"] = 20
	var sem: float = Game.fator_peso(p)
	await mascote("ruina")
	check(sem > 0.15 and is_equal_approx(sem - Game.fator_peso(p), 25.0 / 160.0) and is_equal_approx(Game.peso_leve(p), 125.0), "a Ruininha leva 25 kg da mochila")
	m.clear()


func _companheiros() -> void:
	await mascote("")
	await ir(Vector3(0, 0, 60))
	var b = await companheiro("fiapo")
	var tinha := int(Game.mochila(p).get("sal", 0))
	main.drops.limpar()
	main.drops.largar("sal", 3, p.global_position + Vector3(7, 0, 0))
	main.drops.largar("sal", 3, p.global_position + Vector3(-16, 0, 0))
	await espera(3.0)
	check(int(Game.mochila(p).get("sal", 0)) == tinha + 3 and main.drops.drops.size() == 1, "o Fiapo recolhe o que caiu perto, e só perto")
	check(b != null and Util.flat_dist(b.global_position, p.global_position) < 5.0, "e volta para o lado do dono")
	main.drops.limpar()
	await companheiro("eremita")
	var ponto: Node3D = main.pesca.pontos[0]
	await ir(ponto.global_position + (Vector3.ZERO - ponto.global_position).normalized() * 12.0)
	await espera(0.6)
	check(pets.alvos("eremita").size() == 1 and pets._setas["eremita"][0].visible and main.pesca._casquinha(), "a Casquinha mostra o ponto de pesca mais perto")
	await companheiro("")
	check(not main.pesca._casquinha(), "sem ela, a pesca é a de sempre")


func _levas() -> void:
	await ir(Vector3(0, 0, 14))
	await mascote("arauto")
	main.is_night = true
	main.phase_left = 90.0
	main.spawn_queue = 30
	main.colossus = null
	pets._avisados.clear()
	main._montar_levas()
	var fila: Array = main._fila_rampas.duplicate()
	check(fila.size() == 14 and fila == main.rampas_da_leva(1, 14), "a primeira leva já tem lado (%s)" % [fila])
	check(not pets.leva.is_empty(), "o Badalinho avisa a primeira ao anoitecer")
	pets.leva = {}
	main.spawn_queue = 0
	main._fila_rampas.clear()
	main.phase_left = float(main.levas[0][0]) + Pets.AVISO_LEVA + 5.0
	await espera(0.2)
	check(pets.leva.is_empty(), "longe da próxima leva ele fica quieto")
	main.phase_left = float(main.levas[0][0]) + Pets.AVISO_LEVA - 1.0
	var n := int(main.levas[0][1])
	await espera(0.2)
	check(not pets.leva.is_empty() and main.hud.toast_label.text.begins_with("Badalinho:"), "12 s antes da próxima ele avisa: %s" % main.hud.toast_label.text)
	var pe: Vector3 = pets.leva.get("pos", Vector3.ZERO)
	var conta := {}
	for r in main.rampas_da_leva(2, n):
		conta[r] = int(conta.get(r, 0)) + 1
	var maior: int = conta.values().max()
	check(conta.keys().any(func(r): return conta[r] == maior and main.relevo.rampas[r]["pe"].is_equal_approx(pe)), "o lado que ele diz é o de onde vem mais gente (%s)" % [conta])
	# a leva chega e sobe pelas rampas anunciadas
	main.phase_left = float(main.levas[0][0])
	var antes: Array = get_tree().get_nodes_in_group("enemies")
	var fora := main.rampas_da_leva(2, n) as Array
	main._chegar_levas()
	check(main._fila_rampas == fora, "os Enfumados sobem por onde ele disse")
	main.spawn_timer = 0.0
	await espera(0.5)
	check(get_tree().get_nodes_in_group("enemies").size() > antes.size() and main._fila_rampas.size() < n, "e a fila anda com eles")
