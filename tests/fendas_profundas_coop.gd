## As Fendas Profundas com dois jogadores: o convidado vê o mesmo andar, os mesmos inimigos e os golpes; o empate na votação
## desce e a maioria sai; a bolsa de quem morre fica no chão, o aliado carrega e ela volta para o dono na saída.
## Os dois lados são esta cena; ver tests/fendas_profundas_coop.sh.
extends "res://tests/ordem_coop.gd"

const Profundas = preload("res://scripts/fendas_profundas.gd")
const Util = preload("res://scripts/util.gd")

var f


func _ready() -> void:
	Profundas.forcar = true
	super()


func _fim() -> void:
	print("FUNDO COOP OK" if falhas == 0 else "FUNDO COOP FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## Aperta o botão do menu aberto cujo texto começa com `texto`.
func _aperta(texto: String) -> bool:
	for b in main.menu.list.find_children("*", "Button", true, false):
		if b.text.begins_with(texto) or b.find_children("*", "Label", true, false).any(func(l): return l.text.begins_with(texto)):
			b.pressed.emit()
			return true
	return false


func _vence_o_chefe() -> void:
	f.chefe._fechado = 0.0
	while is_instance_valid(f.chefe) and f.chefe.health > 0.0:
		f.chefe.modo = 0
		f.chefe.vidro = 0.0
		f.chefe.take_hit(999999.0, null)
		await wait(0.1)
	await wait(0.6)


func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 9999.0
	check(await ate(func(): return main.remotos.size() == 1, 200.0) >= 0.0, "convidado entrou")
	await wait(4.0)
	f = main.masmorra.profundas
	var eu = main.player
	var amigo = main.remotos.values()[0]
	Game.fragments = 1
	main.masmorra.abrir()
	for e in main.masmorra.inimigos:
		e.queue_free()
	main.masmorra.inimigos = []
	await ate(func(): return main.masmorra.estado == "vencida", 3.0)
	f.abrir_porta()
	main.masmorra.entrar(eu)
	main.masmorra._teleportar(amigo, f.porta.global_position + Vector3(0, 0.2, 2.0))
	# o convidado aperta F na porta e desce primeiro
	check(await ate(func(): return f.andar == 1 and f.dentro(amigo.global_position), 30.0) >= 0.0, "o convidado abre a descida")
	check(f.gente == 2, "o andar é montado para os dois que estavam na Fenda")
	check(not f.dentro(eu.global_position) and main.masmorra.ritmo() == 1.0, "quem ficou lá em cima mantém o tempo normal")
	f.entrar(eu)
	await wait(1.0)
	check(f.dentro(eu.global_position) and main.masmorra.ritmo() == 0.5, "com todos embaixo, o tempo cai pela metade")
	# um de cada, perto do convidado, para os golpes desenharem lá
	for e in f.inimigos.filter(func(x): return x != f.chefe):
		e.queue_free()
	f.inimigos = [f.chefe]
	f._teleportar(amigo, f._entrada())
	for k in ["arrasta_corrente", "isca_palida", "porteiro_bronze", "coro_fundo", "vaza_bronze", "carcereiro", "enguia"]:
		var e = f.nascer(k, f.CENTRO + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), 0)
		_duro(e)
		e.damage = 1.0
		e._especial_cd = 1.0
	await wait(14.0)
	for e in f.inimigos.filter(func(x): return is_instance_valid(x) and x != f.chefe):
		e._remove()
	var meio: Vector3 = f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"]
	f._teleportar(eu, meio + Vector3(-5, 0.2, 0))
	f._teleportar(amigo, meio + Vector3(5, 0.2, 0))
	await wait(1.5)
	await _vence_o_chefe()
	check(f.estado == "vencido", "chefe vencido")
	# empate: continua
	f._abrir_votacao(eu)
	await wait(0.5)
	check(main.menu.is_open and main.menu.title_label.text.begins_with("Votação"), "a votação abre para o anfitrião")
	check(_aperta("Descer"), "ele vota em descer")
	check(await ate(func(): return f.andar == 2 and f._mudando <= 0.0, 20.0) >= 0.0, "um voto para cada lado: desce")
	await wait(1.5)
	check(f.dentro(eu.global_position) and f.dentro(amigo.global_position), "os dois estão no andar 2")
	# o convidado morre com a bolsa cheia
	for e in f.inimigos.filter(func(x): return is_instance_valid(x) and x != f.chefe):
		e._remove()
	main.teste_dev.imortal = false
	Game.mochila(amigo).clear()
	Game.mochila(amigo)["pedra"] = 9
	amigo.esquiva_left = 0.0
	amigo.take_damage(99999.0, null)
	check(await ate(func(): return f.bolsas.size() == 1, 5.0) >= 0.0 and Game.mochila(amigo).is_empty(), "a bolsa do convidado cai")
	main.teste_dev.imortal = true
	await wait(2.0)
	f._pegar_bolsa(eu, int(f.bolsas[0]["id"]))
	check(int(f.bolsas[0]["com"]) == 1, "o anfitrião leva a bolsa dele")
	check(await ate(func(): return not amigo.dead, 60.0) >= 0.0, "o convidado renasce na vila")
	await wait(1.0)
	check(not f.dentro(amigo.global_position) and f.caidos.has(amigo.peer_id) and f.em_uso(), "e não volta a descer nesta vez")
	check(main.masmorra.ritmo() == 1.0, "com ele defendendo a vila, o tempo volta ao normal")
	f._teleportar(eu, f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(-5, 0.2, 0))
	await wait(0.5)
	await _vence_o_chefe()
	f.sair_todos()
	await wait(1.0)
	check(int(Game.mochila(amigo).get("pedra", 0)) == 9, "na saída a bolsa volta para o dono")
	check(f.estado == "fechada" and not f.dentro(eu.global_position), "e a porta se fecha")
	# segunda descida: os dois querem sair
	f.abrir_porta()
	main.masmorra._teleportar(amigo, f.porta.global_position + Vector3(0, 0.2, 2.0))
	await wait(0.3)
	f.entrar(eu)
	await ate(func(): return f.andar == 1 and f._mudando <= 0.0, 5.0)
	f.entrar(amigo)
	await wait(1.0)
	f._teleportar(eu, f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(-5, 0.2, 0))
	await _vence_o_chefe()
	f._abrir_votacao(eu)
	await wait(0.5)
	_aperta("Sair")
	check(await ate(func(): return f.estado == "fechada", 30.0) >= 0.0, "os dois votam em sair e a porta se fecha")
	await wait(1.0)
	check(not f.dentro(eu.global_position) and not f.dentro(amigo.global_position), "todos voltam para a saída da Fenda")
	# o fim: direto ao quinto andar
	main.cenas.forcar = true
	Save.account["pedacos_sino"] = []
	f.abrir_porta()
	f.entrar(eu)
	await ate(func(): return f.andar == 1 and f._mudando <= 0.0, 5.0)
	f.entrar(amigo)
	await wait(0.5)
	f._ir_para_o_andar(5, [eu, amigo])
	await ate(func(): return f.andar == 5 and f._mudando <= 0.0, 5.0)
	await wait(2.0)
	f._teleportar(eu, f.CENTRO + f.planta["salas"][f.planta["chefe"]]["meio"] + Vector3(-5, 0.2, 0))
	f._teleportar(amigo, f.fim.to_global(Vector3(-1.5, 0.2, 6.0)))
	await wait(0.5)
	await _vence_o_chefe()
	check(await ate(func(): return main.cenas.ativo, 6.0) >= 0.0, "a cena da porta começa para o anfitrião")
	main.cenas.pular()
	await wait(9.0)
	check(not main.menu.is_open, "a conversa do convidado não abre na tela dele")
	f._abrir_bau(eu, f.baus.size() - 1)
	await wait(5.0)
	check(main.pistas.meus_pedacos().size() == 1, "o anfitrião guarda o pedaço")
	f.sair_todos()
	await wait(1.0)
	check(f.fim == null and not main.cenas.ativo, "a porta some com o andar")
	await ate(func(): return Rede.convidados().is_empty(), 60.0)
	_fim()


func _convidado() -> void:
	main.menu.close()
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 60.0) >= 0.0, "entra na partida")
	f = main.masmorra.profundas
	var p = main.player
	check(await ate(func(): return f.porta.visible and Util.flat_dist(p.global_position, f.porta.global_position) < 3.0, 60.0) >= 0.0, "vê a porta aberta")
	await wait(1.0)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Fendas Profundas", 8.0) >= 0.0, "a porta fala com ele")
	check(_aperta("Descer"), "e ele desce")
	check(await ate(func(): return f.andar == 1 and is_instance_valid(f.cenario) and f.dentro(p.global_position), 20.0) >= 0.0, "o andar 1 é erguido para ele")
	await wait(1.5)
	check(absf(p.global_position.y - f.CENTRO.y) < 0.8, "está de pé no chão (%.2f)" % (p.global_position.y - f.CENTRO.y))
	check(main.nome_do_lugar(p.global_position) == "Fendas Profundas · Andar 1 de 5", "o painel dele diz o andar")
	check(String(f.objetivo()[1]).begins_with("O Sineiro-Mor"), "o objetivo dele diz quem é o chefe")
	check(await ate(func(): return _da_rede("isca_palida") != null and _da_rede("enguia") != null, 20.0) >= 0.0, "os bichos do andar chegam")
	var viu := {}
	await ate(func():
		var i = _da_rede("isca_palida")
		var g = _da_rede("enguia")
		if i != null:
			viu["isca %s" % ("escondida" if i.modo == 1 else "à vista")] = i.visual.visible == (i.modo == 0)
		if g != null:
			viu["enguia %s" % ("embaixo" if g.modo == 1 else "em cima")] = g.visual.visible == (g.modo == 0)
		return viu.size() >= 4, 13.0)
	check(viu.size() >= 3 and not false in viu.values(), "quem se esconde some e aparece para ele também %s" % [viu])
	check(await ate(func(): return _da_rede("sineiro_mor") != null, 40.0) >= 0.0, "o chefe chega pela rede quando ele está perto")
	check(await ate(func(): return f.estado == "vencido" and f.sino.visible and f.baus[-1].visible, 40.0) >= 0.0, "o sino e o baú do chefe aparecem para ele")
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text.begins_with("Votação"), 10.0) >= 0.0, "a votação chega")
	check(_aperta("Sair"), "ele vota em sair")
	check(await ate(func(): return f.andar == 2 and f.dentro(p.global_position), 25.0) >= 0.0, "o andar 2 é erguido para ele")
	check(await ate(func(): return p.dead, 20.0) >= 0.0, "morre lá embaixo")
	check(await ate(func(): return f.bolsas.size() == 1, 5.0) >= 0.0, "vê a própria bolsa no chão")
	check(await ate(func(): return f.bolsas.is_empty(), 10.0) >= 0.0, "e a vê ser levantada")
	check(await ate(func(): return not p.dead and not f.dentro(p.global_position), 60.0) >= 0.0, "renasce na vila")
	check(await ate(func(): return f.estado == "fechada" and f.cenario == null, 30.0) >= 0.0, "o fundo se fecha para ele")
	check(await ate(func(): return f.andar == 1 and f.dentro(p.global_position), 30.0) >= 0.0, "desce outra vez, do primeiro andar")
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text.begins_with("Votação"), 30.0) >= 0.0, "a segunda votação chega")
	_aperta("Sair")
	check(await ate(func(): return f.estado == "fechada" and not f.dentro(p.global_position), 20.0) >= 0.0, "e volta para a saída da Fenda")
	main.cenas.forcar = true
	Save.account["pedacos_sino"] = []
	Save.account["viu_porta_funda"] = false
	check(await ate(func(): return f.andar == 5 and is_instance_valid(f.fim) and f.dentro(p.global_position), 30.0) >= 0.0, "no quinto andar a porta é erguida para ele")
	check(not f.fim.barqueiro.visible, "o barqueiro ainda não está lá")
	check(await ate(func(): return main.cenas.ativo and main.cenas.tipo == "fundo", 30.0) >= 0.0 and f.fim.barqueiro.visible, "a cena da porta começa para ele também")
	main.cenas.pular()
	await wait(0.5)
	p.global_position = f.fim.barqueiro.global_position + f.fim.global_basis.z * 1.2 + Vector3(0, 0.1, 0)
	await wait(0.8)
	p._interagir()
	check(await ate(func(): return main.menu.is_open and main.menu.title_label.text == "Barqueiro", 5.0) >= 0.0, "o barqueiro fala com ele, na tela dele")
	check(_aperta("Como ela se abre") and _aperta("Até a próxima"), "e responde")
	check(await ate(func(): return main.pistas.meus_pedacos().size() == 1 and main.cenas.ativo, 20.0) >= 0.0, "o pedaço do sino entra na conta dele e a câmera mostra a vaga")
	check(await ate(func(): return f.estado == "fechada" and not main.cenas.ativo and f.fim == null, 20.0) >= 0.0, "e tudo se fecha")
	await wait(1.0)
	_fim()
