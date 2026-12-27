## A vila na chuva pelos olhos do convidado: as chamas se apagam, os vendedores entram em casa, o vigia molhado luta,
## e depois da chuva as flechas de fogo do anfitrião reacendem tudo. Os dois lados são esta cena; ver tests/chuva_coop.sh.
extends Node

const Util = preload("res://scripts/util.gd")
const PORTA := 24693

var main
var falhas := 0
var convidado := OS.get_environment("PAPEL") == "convidado"
## Convidado: vezes em que duas pessoas ficaram uma dentro da outra, e chamas que viu receberem flecha.
var _um_no_outro := {}
var _flechas := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_chuva_temporada.json"
	Save.account_path = "user://teste_chuva_conta_%s.json" % ("c" if convidado else "h")
	Save.delete_season()
	Save.account["personagem"] = {"sexo": "f" if convidado else "m", "nome": "Teste"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	get_tree().create_timer(420.0, true, false, true).timeout.connect(func():
		print("CHUVA FALHOU: tempo esgotado")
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
	print("CHUVA OK" if falhas == 0 else "CHUVA FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


# ---------------------------------------------------------------- anfitrião

func _anfitriao() -> void:
	check(Rede.hospedar(PORTA) == OK, "abre a porta")
	await wait(0.3)
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.phase_left = 999.0
	print("HOST pronto")
	check(await ate(func(): return main.remotos.size() == 1, 300.0) >= 0.0, "convidado entrou")
	await wait(6.0)
	main.tempo.definir("chuva")
	await wait(16.0)
	# três Enfumados perto do posto de um vigia, já encharcado
	var v = get_tree().get_nodes_in_group("vigias")[0]
	for k in 3:
		var e = main._make_enemy("enfumado", v.post - v.post.normalized() * (2.0 + k) + Vector3(0, 0.4, 0))
		e.max_health = 4000.0
		e.health = 4000.0
	await wait(18.0)
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, Vector3.ZERO) < main.MURO_RAIO:
			e._remove()
	main.tempo.definir("")
	check(await ate(func(): return main.clima.chuva < 0.5, 15.0) >= 0.0, "a chuva passa")
	var t: float = await ate(func(): return not main.fogos.falta_acender(), 100.0)
	check(t >= 0.0, "todas as chamas de volta em %.0f s" % t)
	await ate(func(): return Rede.convidados().is_empty(), 60.0)
	_fim()


# ---------------------------------------------------------------- convidado

func _process(_delta: float) -> void:
	if not convidado or main == null or main.fogos == null or main.preparo:
		return
	for c in main.fogos.chamas:
		if c.na_mira:
			_flechas[c.id] = true
	var l: Array = []
	for g in main.moradores.gente:
		if g["no"].visible and not main.abrigo.dentro(g["no"]):
			l.append([String(g["nome"]), g["no"]])
	for n in main.defesa.lutadores():
		if n.visible and not main.abrigo.dentro(n):
			l.append([String(n.kind), n])
	for i in l.size():
		for j in range(i + 1, l.size()):
			if Util.flat_dist(l[i][1].global_position, l[j][1].global_position) < 0.45:
				var k := "%s + %s" % [l[i][0], l[j][0]]
				_um_no_outro[k] = int(_um_no_outro.get(k, 0)) + 1


func _convidado() -> void:
	main.menu.close()
	check(await ate(func(): return not main.preparo and not main.ultima_foto_lenta.is_empty(), 40.0) >= 0.0, "entra na partida")
	var casas := {}
	for n in main.defesa.lutadores():
		casas[n] = n.global_position
	check(await ate(func(): return main.fogos.chove(), 40.0) >= 0.0, "a chuva do anfitrião chega")
	var t: float = await ate(func(): return main.fogos.chamas.all(func(c): return not c.acesa and c.forca <= 0.0), 30.0)
	check(t >= 0.0, "as %d chamas se apagam em %.0f s" % [main.fogos.chamas.size(), t])
	t = await ate(func(): return main.defesa.lutadores().all(func(n): return main.abrigo.dentro(n)), 45.0)
	check(t >= 0.0, "os %d vendedores entram em casa (mais %.0f s)" % [casas.size(), t])
	t = await ate(func(): return main.moradores.gente.all(func(g): return main.abrigo.dentro(g["no"])), 45.0)
	check(t >= 0.0, "os moradores também")
	await wait(2.0)
	check(range(main.abrigo.casas.size()).all(func(i): return main.abrigo.luz_da_casa(i) > 0.9 or main.abrigo.casas[i].gente.is_empty()), "luz acesa em toda casa com gente")
	var v = get_tree().get_nodes_in_group("vigias")[0]
	check(v.ensopado() and not v.placa.text.is_empty() and v.placa.text.contains("molhado"), "vigia molhado: %s" % v.placa.text)
	var g0: int = v.golpes
	t = await ate(func(): return v.golpes >= g0 + 3, 30.0)
	check(t >= 0.0, "o vigia luta sozinho na tela do convidado (3 golpes em %.1f s)" % t)
	check(await ate(func(): return not main.fogos.chove(), 40.0) >= 0.0, "a chuva passa")
	t = await ate(func(): return v.arco != null and v.arco.atirando(), 40.0)
	check(t >= 0.0, "o vigia puxa o arco (%.0f s depois)" % t)
	t = await ate(func(): return not main.fogos.falta_acender(), 110.0)
	var altas: int = main.fogos.chamas.filter(func(c): return c.alta).size()
	check(t >= 0.0 and _flechas.size() >= altas * 0.8, "tudo aceso de novo; o convidado viu flecha em %d das %d chamas do alto" % [_flechas.size(), altas])
	t = await ate(func(): return casas.keys().all(func(n): return Util.flat_dist(n.global_position, casas[n]) < 0.3 and not main.abrigo.cuida(n)), 45.0)
	check(t >= 0.0, "os vendedores voltam ao lugar")
	check(get_tree().get_nodes_in_group("vigias").all(func(o): return o.lanca.visible), "os vigias estão com a lança de novo")
	print("  um dentro do outro (quadros): ", _um_no_outro)
	check(_um_no_outro.values().all(func(n): return n < 20), "ninguém passa por dentro de ninguém na tela do convidado")
	_fim()
