## Os portões e a ronda dos vigias pelos olhos do convidado: portões se abrindo de manhã, o nível 2 na ponte, a escalada
## de uma rocha e a volta com os portões fechados à noite. Os dois lados são esta cena; ver tests/patrulha_coop.sh.
extends Node

const RecursoScript = preload("res://scripts/resource_node.gd")
const PORTA := 24694

var main
var falhas := 0
var convidado := OS.get_environment("PAPEL") == "convidado"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_ronda_temporada_%s.json" % ("c" if convidado else "h")
	Save.account_path = "user://teste_ronda_conta_%s.json" % ("c" if convidado else "h")
	Save.delete_season()
	Save.account["personagem"] = {"sexo": "f" if convidado else "m", "nome": "Teste"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	get_tree().create_timer(400.0, true, false, true).timeout.connect(func():
		print("RONDA FALHOU: tempo esgotado")
		get_tree().quit(2))
	if convidado and Rede.semente == 0:
		while is_inside_tree() and Rede.semente == 0:
			if Rede.modo != "cliente":
				Rede.entrar("127.0.0.1", PORTA)
			await get_tree().create_timer(3.0, true, false, true).timeout
		return  # a semente chegou: o jogo recarrega esta cena
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	if convidado:
		_convidado.call_deferred()
	else:
		_anfitriao.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", "[%s] " % ("convidado" if convidado else "anfitrião"), o_que)
	if not cond:
		falhas += 1


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


## Espera `cond` por até `limite` s. Devolve quanto esperou, ou -1.
func ate(cond: Callable, limite: float) -> float:
	var t0 := Time.get_ticks_msec()
	while not cond.call():
		if Time.get_ticks_msec() - t0 > limite * 1000.0:
			return -1.0
		await get_tree().process_frame
	return (Time.get_ticks_msec() - t0) / 1000.0


func _fim() -> void:
	print("RONDA OK" if falhas == 0 else "RONDA FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _vigias() -> Array:
	return get_tree().get_nodes_in_group("vigias")


func _portoes() -> Array:
	return get_tree().get_nodes_in_group("portoes")


func raio(n: Node3D) -> float:
	return Vector2(n.global_position.x, n.global_position.z).length()


func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 999.0
	for g in _portoes():
		g.definir_aberto(false)
	print("HOST pronto")
	check(await ate(func(): return main.remotos.size() == 1, 300.0) >= 0.0, "convidado entrou")
	await wait(8.0)
	main.tempo.definir("")
	main.caravana.parar()
	var v = _vigias()[0]
	for o in _vigias():
		o.set_nivel(2)
	# rochas de um lado ao outro da estrada do primeiro: ele só chega à ponte por cima
	var dir: Vector3 = _portoes()[0].dir
	for k in 14:
		var n = RecursoScript.new()
		n.kind = "pedra"
		n.bioma = "vila"
		n.position = dir * 32.0 + dir.cross(Vector3.UP) * (k - 6.5)
		main.add_child(n)
		n.global_position.y = main.altura(n.position)
	for g in _portoes():
		g.definir_aberto(true)
	check(await ate(func(): return v.clipe == "escalar", 60.0) >= 0.0, "o vigia escala a rocha")
	check(await ate(func(): return raio(_vigias()[1]) > 50.0, 60.0) >= 0.0, "outro chega ao fim da ponte")
	await wait(3.0)
	main.phase_left = 1.0
	await ate(func(): return main.is_night, 10.0)
	main.levas.clear()
	main.spawn_queue = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
	check(await ate(func(): return _portoes().all(func(g): return not g.aberto), 60.0) >= 0.0, "os portões se fecham")
	await ate(func(): return Rede.convidados().is_empty(), 60.0)
	_fim()


func _convidado() -> void:
	main.menu.close()
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 60.0) >= 0.0, "entra na partida")
	var t: float = await ate(func(): return _portoes().all(func(g): return g.aberto), 60.0)
	check(t >= 0.0, "vê os quatro portões abertos")
	t = await ate(func(): return _vigias().any(func(v): return v.clipe == "escalar" and v._pose_escalada != null and v._pose_escalada.influence > 0.5), 80.0)
	check(t >= 0.0, "vê o vigia escalando, com a pose dele")
	var v = _vigias()[1]
	t = await ate(func(): return raio(v) > 49.0, 80.0)
	check(t >= 0.0, "vê o vigia no fim da ponte (a %.0f m do sino)" % raio(v))
	t = await ate(func(): return main.is_night and _portoes().all(func(g): return not g.aberto), 90.0)
	check(t >= 0.0, "de noite vê os portões fechados")
	check(_vigias().all(func(o): return raio(o) < main.MURO_RAIO), "e todos os vigias do lado de dentro")
	_fim()
