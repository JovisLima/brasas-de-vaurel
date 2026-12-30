## Teste do alcance das torres por nível: Cuspidores andam até os quatro portões, param e atiram de onde param no jogo;
## a torre de nível 1 não chega neles, a de nível 2 chega (das duas bases de cada portão).
## Uso: godot --headless --path . --fixed-fps 60 res://tests/alcance_torres.tscn   (termina com "ALCANCE OK" ou as falhas)
## Com "-- noite": uma noite inteira só com as torres, para comparar o balanceamento (só imprime). Com "-- noite acaba", cada
## torre para nos tiros que couberem nela, como era quando a munição comum acabava. A noite sai sem evento; "semente=N" muda
## o sorteio, "n3" vai para o dia 9 com torres de nível 3 ("dia=N" e "n1" escolhem outros) e "torres=4" deixa só uma por portão.
## "vigias" deixa os vigias na vila, e "jogador" põe alguém que corre atrás do monstro mais perto (Pavio primeiro) e bate.
extends Node

const Util = preload("res://scripts/util.gd")

var main
var falhas := 0


func _ready() -> void:
	Save.season_path = "user://teste_alcance_temporada.json"
	Save.account_path = "user://teste_alcance_conta.json"
	Save.delete_season()
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func ver(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas += 1


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func monstros() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return not e.is_queued_for_deletion())


func torres() -> Array:
	return get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre")


## Tiros de cada torre desde que se começou a contar: a espera dela volta a TOWER_INTERVAL quando ela atira.
var tiros := {}
var _espera := {}
func contar_tiros() -> void:
	for t in torres():
		if t.fire_cd > float(_espera.get(t, 0.0)) and t.fire_cd > t.OLHAR:
			tiros[t] = int(tiros.get(t, 0)) + 1
		_espera[t] = t.fire_cd


func _run() -> void:
	seed(7)
	await espera(0.3)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.caravana.parar()
	await espera(0.3)
	for e in monstros():
		e.queue_free()
	if not "vigias" in OS.get_cmdline_user_args():
		for v in get_tree().get_nodes_in_group("vigias"):
			v.queue_free()
	main.player.global_position = Vector3(0, main.altura(Vector3.ZERO) + 0.5, 6.0)
	var portoes := get_tree().get_nodes_in_group("portoes")
	var meia := "torres=4" in OS.get_cmdline_user_args()
	for g in portoes:
		for lado in ([-1.0] if meia else [-1.0, 1.0]):
			ver(main.try_build("torre", main.lugar_base_torre(g.dir, lado), g.dir, null, true), "torre na base")
	if "noite" in OS.get_cmdline_user_args():
		await _noite(portoes)
		return

	# ---- onde eles param de verdade: seis por portão, subindo a passarela
	main.is_night = true
	main.phase_left = 999.0
	main.spawn_queue = 0
	main.levas = []
	for t in torres():
		t.extinguished_left = 9999.0  # só para ver onde eles param
	var eles := []
	for g in portoes:
		g.max_health = 1e6
		g.health = 1e6
		for i in 6:
			var e = main._make_enemy(["cuspidor", "cuspidor_geada"][i % 2], g.dir * (44.0 + i * 1.5) + g.dir.cross(Vector3.UP) * (i % 3 - 1) * 2.0)
			eles.append([e, g])
	Engine.time_scale = 4.0
	var parou := {}
	for q in 60 * 60:
		await get_tree().physics_frame
		for par in eles:
			var e = par[0]
			if e.windup_left > 0.0 and e.target == par[1]:
				parou[e] = e.global_position
		if parou.size() == eles.size() and q > 60 * 25:
			break
	Engine.time_scale = 1.0
	# quem fica na fila, atrás dos outros, ainda não atira
	ver(parou.size() >= 16, "%d de %d Cuspidores chegaram e atiraram no portão" % [parou.size(), eles.size()])
	for par in eles:
		if not parou.has(par[0]):
			par[0].queue_free()
	eles = eles.filter(func(par): return parou.has(par[0]))
	var perto := 0.0  # da torre mais próxima
	var longe := 0.0  # da outra torre do mesmo portão
	for par in eles:
		var d: Array = [-1.0, 1.0].map(func(l): return Util.flat_dist(parou[par[0]], main.lugar_base_torre(par[1].dir, l)))
		perto = maxf(perto, d.min())
		longe = maxf(longe, d.max())
	print("  Cuspidores atirando a até %.1f m da torre mais próxima e %.1f m da outra" % [perto, longe])
	var alcances := []
	for n in [1, 2, 3]:
		torres()[0].nivel_torre = n
		alcances.append(torres()[0].alcance_do_tiro())
	print("  alcance por nível: ", alcances)
	ver(alcances[0] < alcances[1] and alcances[1] < alcances[2], "cada nível alcança mais")
	ver(alcances[1] > longe, "no nível 2 as duas torres do portão chegam em todos")

	# ---- e atirando
	for n in [1, 2]:
		for t in torres():
			t.set_nivel_torre(n)
			t.extinguished_left = 0.0
			t.fire_cd = 0.0
		for par in eles:
			par[0].max_health = 1e6
			par[0].health = 1e6
			par[0].stun(20.0)
			par[0].global_position = parou[par[0]]
		tiros.clear()
		for q in 150:
			await get_tree().physics_frame
			contar_tiros()
		var atiraram := tiros.size()
		print("  nível %d: %d de 8 torres atiraram" % [n, atiraram])
		if n == 2:
			ver(atiraram == 8, "nível 2: todas atiram nos Cuspidores")
	print("ALCANCE OK" if falhas == 0 else "ALCANCE FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _noite(portoes: Array) -> void:
	var pedido := OS.get_cmdline_user_args()
	var nivel := 3 if "n3" in pedido else 1 if "n1" in pedido else 2
	main.day = 9 if nivel == 3 else 6  # noites sem colosso
	for a in pedido:
		if a.begins_with("dia="):
			main.day = int(a.trim_prefix("dia="))
	for t in torres():
		t.set_nivel_torre(nivel)
	for g in portoes:
		g.set_level(2, true)
	_sem_evento()
	main._start_night()
	main.menu.close()
	Engine.time_scale = 4.0
	var nasceram := {}
	var pico := 0
	var sino: float = main.bell.health
	var acaba := "acaba" in OS.get_cmdline_user_args()
	var mortos := [0]
	var t := 0.0
	var leva: int = main.leva_atual
	var na_leva := []  # quantos ainda vivos quando chega cada leva
	var caiu := []  # em que segundo cada portão desabou
	var por_torre := [0]  # quantos caíram com tiro de torre (os outros: moradores, sino, queimadura longe dela)
	var tipos := {}  # tipo: [vieram, caíram]
	var apagadas := 0.0  # segundos somados de torre apagada
	while main.is_night and main.state == "playing" and t < main.NIGHT_LENGTH + 60.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		contar_tiros()
		if "jogador" in pedido:
			_defender(get_physics_process_delta_time())
		sino = minf(sino, main.bell.health)
		if main.leva_atual > leva:
			leva = main.leva_atual
			na_leva.append(nasceram.size() - mortos[0])
		if portoes.filter(func(g): return g.health <= 0.0).size() > caiu.size():
			caiu.append(roundi(t))
		for x in torres():
			if x.extinguished_left > 0.0:
				apagadas += get_physics_process_delta_time()
		if acaba:
			for x in torres():
				if int(tiros.get(x, 0)) >= x.mun_max():
					x.extinguished_left = 9999.0
		if main.menu.is_open:
			main.menu.close()
		for e in monstros():
			if e.is_colossus or e.is_guard or e.bicho != "" or nasceram.has(e.get_instance_id()):
				continue
			nasceram[e.get_instance_id()] = true
			var k := String(e.kind)
			tipos[k] = [int(tipos.get(k, [0, 0])[0]) + 1, int(tipos.get(k, [0, 0])[1])]
			e.died.connect(func(x = null, _b = null, _c = null):
				mortos[0] += 1
				tipos[k][1] += 1
				if x != null and torres().any(func(w): return Util.flat_dist(w.global_position, x.ultimo_golpe_de) < 0.5):
					por_torre[0] += 1)
		pico = maxi(pico, nasceram.size() - mortos[0])
	print("NOITE (%d s, %s) nível %d dia %d: nasceram %d, no máximo %d vivos, caíram %d (%d com tiro de torre), sobraram %d; vivos ao chegar cada leva %s; portões caídos aos %s s; tiros por torre %s; vida dos portões %s; torres de pé %d; Sino no mínimo %d/%d" % [t, main.state, nivel, main.day, nasceram.size(), pico, mortos[0], por_torre[0], main.atacantes().size(), na_leva, caiu,
		torres().map(func(x): return int(tiros.get(x, 0))), portoes.map(func(g): return int(100.0 * maxf(0.0, g.health) / g.max_health)), torres().size(), sino, main.bell.max_health])
	print("  torres apagadas por %d s somados; por tipo [vieram, caíram]: %s" % [apagadas, tipos])
	get_tree().quit()


## Um jogador mediano: 5,5 m/s, sem parede, um golpe de 30 a cada meio segundo em até dois monstros ao alcance.
var _golpe := 0.0
func _defender(dt: float) -> void:
	_golpe -= dt
	var p = main.player
	var perto: Array = monstros().filter(func(e): return not e.is_guard and e.bicho == "" and Util.flat_dist(e.global_position, Vector3.ZERO) < 45.0)
	if perto.is_empty():
		return
	var d := func(e): return Util.flat_dist(e.global_position, p.global_position) - (12.0 if e.kind == "pavio" else 0.0)
	perto.sort_custom(func(a, b): return d.call(a) < d.call(b))
	var ate: Vector3 = perto[0].global_position
	if Util.flat_dist(ate, p.global_position) > 1.8:
		var q: Vector3 = p.global_position.move_toward(Vector3(ate.x, p.global_position.y, ate.z), 5.5 * dt)
		p.global_position = Vector3(q.x, main.altura(q) + 0.1, q.z)
	if _golpe <= 0.0:
		var pega := perto.filter(func(e): return Util.flat_dist(e.global_position, p.global_position) < 2.5)
		if not pega.is_empty():
			_golpe = 0.5
			for e in pega.slice(0, 2):
				e.take_hit(30.0, p)


## Põe o sorteio da partida numa sequência em que a noite sai sem evento, para comparar noites iguais.
func _sem_evento() -> void:
	var n := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("semente="):
			n = int(a.trim_prefix("semente=")) * 100000
	while true:
		var r := RandomNumberGenerator.new()
		r.seed = n
		if range(4).all(func(_i): return r.randf() > Game.CHANCE_EVENTO_NOITE):
			break
		n += 1
	main.rng.seed = n
