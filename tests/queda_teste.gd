## A quebra do Sino-Brasa no jogo de verdade (scripts/queda_sino.gd): do lobby à partida, o sino cai e todos voltam ao lobby com
## o resumo da temporada aberto. Sem tela, a vila não se parte (é só visual): isso se vê em tests/palco_queda.
## Uso: godot --headless --path . res://tests/queda_teste.tscn   (sozinho; uns 2 min, joga duas quedas: inteira e pulada)
##      tests/queda_coop.sh <godot>   (anfitrião e convidado, este com as Cenas desligadas)
extends "res://tests/lobby_teste.gd"

const PORTA := 24697

var papel := OS.get_environment("PAPEL")


func _ready() -> void:
	if _piloto:
		return
	var p: Node = get_script().new()
	p._piloto = true
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().root.add_child.call_deferred(p)
	p._rodar.call_deferred()


func _rodar() -> void:
	var quem := papel if papel != "" else "solo"
	Save.account_path = "user://conta_teste_queda_%s.json" % quem
	Save.season_path = "user://temporada_teste_queda_%s.json" % quem
	Save.delete_season()
	Save.account.merge({"nome": quem, "oficio": "baluarte", "usou_coop": false, "viu_abertura": true, "tutorial": true, "guiada_feita": true,
		"personagem": {"sexo": "f", "cabelo": "cabelo_08", "cor": "ruivo", "pele": "pele2"}}, true)
	Game.settings["cenas"] = papel != "convidado"
	get_tree().create_timer(420.0, true, false, true).timeout.connect(func():
		print("QUEDA FALHOU: tempo esgotado")
		get_tree().quit(2))
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	check(await ate(no_lobby, 60.0), "abre no lobby")
	match papel:
		"anfitriao": await _anfitriao()
		"convidado": await _convidado()
		_: await _solo()
	Rede.sair()
	for f in [Save.account_path, Save.season_path]:
		DirAccess.remove_absolute(f)
	print("QUEDA OK" if falhas.is_empty() else "QUEDA FALHOU: %s" % ", ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


func _solo() -> void:
	Rede.main.jogar()
	if not await _comecou("partida"):
		return
	var m = Rede.main
	m.cenas.pular()
	m.menu.close()
	m.phase_left = 999.0
	await _rachaduras(m)
	# o colosso cai com o sino: a votação de bênção não pode ficar por cima do fim
	m.votacao.abrir()
	check(m.menu.is_open, "a votação de bênção estava aberta")
	m.bell.take_damage(1e9)
	m.votacao.abrir.call_deferred()
	await _cair(m)
	check(not m.votacao.ativa() and not m.menu.is_open, "a votação fecha e outra não abre")
	check(not m.cenas.sem_pular, "sozinho, dá para pular")
	await _de_volta()
	# outra partida, agora pulando a cena
	Rede.main.diario.tela._acao_voltar()
	await espera(0.5)
	check(not Rede.main.diario.tela.aberta, "Continuar fecha o resumo e deixa no lobby")
	Rede.main.tipo = "nova"
	Rede.main.jogar()
	if not await _comecou("outra partida"):
		return
	m = Rede.main
	m.cenas.pular()
	m.menu.close()
	m.bell.take_damage(1e9)
	await _cair(m)
	var t0 := Time.get_ticks_msec()
	m.cenas.pular()
	await _de_volta(m.player)
	check(Time.get_ticks_msec() - t0 < 20000, "pular vai direto ao clarão")


## O bronze racha conforme a vida cai e se fecha quando ela volta.
func _rachaduras(m) -> void:
	var antes := 0.0
	for f in [0.65, 0.35, 0.15]:
		m.bell.health = m.bell.max_health * f
		await espera(1.6)
		check(m.bell._quanto > antes, "com %d%% de vida o sino racha mais (%.2f)" % [int(f * 100), m.bell._quanto])
		antes = m.bell._quanto
	m.bell.health = m.bell.max_health
	check(await ate(func(): return m.bell._quanto <= 0.0, 5.0), "curado, as rachaduras se fecham")


func _cair(m) -> void:
	check(await ate(func(): return m.queda.ativa, 5.0), "o sino caiu: a quebra começa")
	await espera(0.5)
	check(not get_tree().paused and not m.diario.tela.aberta, "o resumo não abre por cima da quebra")


func _de_volta(p = null) -> void:
	var m = Rede.main
	if p == null:
		check(await ate(func(): return m.queda.quebrou, 15.0), "o sino estoura")
		check(await ate(func(): return not is_instance_valid(m) or m.player.dead, 6.0), "a onda derruba o jogador")
	check(await ate(no_lobby, 60.0), "e volta ao lobby")
	check(await ate(func(): return Rede.main.diario.tela.aberta, 10.0), "com o resumo da temporada aberto")
	var pacote: Dictionary = Rede.main.diario.ultimo
	check(pacote.has("meu") and Game.fim_no_lobby.is_empty(), "com os números deste jogador, uma vez só")
	check(int(Dictionary(pacote.get("meu", {})).get("xp_fim", -1)) >= 0, "e o XP (%s)" % str(pacote.get("meu", {})).left(160))
	check(Save.account.has("ultimo_diario"), "guardado na conta")
	check(not Rede.main.menu.is_open, "sem menu por cima")


# ---------------------------------------------------------------- coop

func _anfitriao() -> void:
	Rede.main.porta = PORTA
	check(Rede.main.abrir_sala(), "abre a sala")
	check(await ate(func(): return Rede.sala.quantos() == 2, 90.0), "o convidado entra")
	await espera(0.5)
	Rede.main._comecar()
	if not await _comecou("partida"):
		return
	var m = Rede.main
	m.menu.close()
	m.phase_left = 999.0
	check(await ate(func(): return m.remotos.size() == 1, 120.0), "os dois na partida")
	m.cenas.pular()
	await espera(4.0)
	m.bell.health = m.bell.max_health * 0.15
	await espera(4.0)
	m.bell.take_damage(1e9)
	await _cair(m)
	check(m.cenas.sem_pular, "em grupo ninguém pula")
	await _de_volta()
	check(Rede.host() and Rede.sala.quantos() == 2, "a sala continua com os dois")
	check(await ate(func(): return Rede.conectados().is_empty(), 60.0), "o convidado conferiu o lado dele")


func _convidado() -> void:
	Rede.main.porta = PORTA
	for i in 20:
		Rede.main.aceitar(["127.0.0.1"])
		if await ate(func(): return Rede.sala.membros.has(Rede.meu_id()) and Rede.cliente(), 4.0):
			break
	check(Rede.cliente(), "entra na sala")
	if not await _comecou("partida"):
		return
	var m = Rede.main
	m.menu.close()
	check(await ate(func(): return m.bell._quanto > 0.5, 60.0), "vejo o sino rachar (%.2f)" % m.bell._quanto)
	check(await ate(func(): return m.queda.ativa, 30.0), "e a quebra começa aqui também")
	check(not m.cenas.ativo, "com as Cenas desligadas a câmera fica comigo")
	await _de_volta()
	check(Rede.cliente() and Rede.sala.quantos() == 2, "ainda na sala")
	await espera(3.0)
