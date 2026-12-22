## Teste da vila (muralha, poço, casas, corredores dos portões) e das partidas salvas na vila menor.
## godot --headless --path . res://tests/vila_teste.tscn
extends Node

const Util = preload("res://scripts/util.gd")
const Ajuste = preload("res://scripts/ajuste_vila.gd")

var main
var falhas := 0


func _ready() -> void:
	seed(77)
	Save.season_path = "user://teste_vila_temporada.json"
	Save.account_path = "user://teste_vila_conta.json"
	Save.delete_season()
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print(("  ok   " if cond else "  FALHA ") + o_que)
	if not cond:
		falhas += 1


## Distância até o eixo do portão mais perto (só do lado dele).
func do_eixo(p: Vector3) -> float:
	var m := INF
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]))
		var dir := Vector3(cos(a), 0, sin(a))
		if dir.dot(p) > 0.0:
			m = minf(m, absf(dir.cross(p).y))
	return m


func _run() -> void:
	for i in 5:
		await get_tree().physics_frame
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await get_tree().physics_frame
	var va = main.vila_arte
	var casas: int = va.casas.filter(func(c): return c["tipo"] != "banca").size()
	check(casas == va.LUGARES.size() and va.casas.size() - casas == va.BANCAS.size(), "todas as casas e bancas couberam (%d casas, %d bancas)" % [casas, va.casas.size() - casas])
	check(va.casas.all(func(c): return do_eixo(c["pos"]) - va.raio_de(c) > 6.5), "casas e bancas fora do corredor dos portões")
	check(do_eixo(va.poco.position) - va.poco.RAIO > 7.0, "poço fora do corredor dos portões")
	var bases := get_tree().get_nodes_in_group("bases_torre")
	check(bases.size() == 8 and bases.all(func(b): return do_eixo(b.global_position) > 8.4), "bases de torre a 8,5 m do eixo")
	# muralha fechada: nenhum vão maior que o trecho fora dos portões
	var angs: Array = []
	for m in get_tree().get_nodes_in_group("muralha"):
		if not m.portao:
			angs.append(atan2(m.global_position.z, m.global_position.x))
	angs.sort()
	var vao := 0.0
	for i in angs.size():
		var meio: float = angs[i] + angle_difference(angs[i], angs[(i + 1) % angs.size()]) * 0.5
		var d: float = absf(angle_difference(angs[i], angs[(i + 1) % angs.size()])) * main.MURO_RAIO - 2.6
		if do_eixo(Vector3(cos(meio), 0, sin(meio)) * main.MURO_RAIO) > 5.0:
			vao = maxf(vao, d)
	check(vao < 0.1, "a muralha fecha a volta (maior vão %.2f m)" % vao)
	for nome in ["lenha", "bancada", "panela", "galinhas"]:
		check(not (main.moradores.postos.get(nome, []) as Array).is_empty(), "posto de trabalho: %s" % nome)

	# partida salva na vila de 20 m
	var a0 := deg_to_rad(float(main.AREAS[0]["angulo"]))
	var dir := Vector3(cos(a0), 0, sin(a0))
	var lado := dir.cross(Vector3.UP)
	var obras: Array = []
	var por := func(tipo: String, p: Vector3): obras.append({"tipo": tipo, "x": p.x, "z": p.z, "rot": 0.5, "vida": 50.0, "nivel": 1, "bonus": {}, "bolso": false})
	por.call("torre", dir * 17.2 + lado * 5.0)
	por.call("torre", dir * 17.2 - lado * 5.0)
	por.call("torre", main.vila_arte.poco.position + Vector3(0.3, 0, 0))
	por.call("muro", dir * 23.0 + lado * 1.5)
	por.call("muro", dir * 23.0 - lado * 0.2)
	por.call("muro", Vector3(5.0, 0, 5.5))
	por.call("serraria", va.casas[0]["pos"])
	por.call("muro", Vector3(24.8, 0, 0.5))
	por.call("muro", Vector3(120, 0, 40))
	Save.save_season(main, true)
	var data: Dictionary = Save.load_season()
	check(is_equal_approx(float(data["vila_raio"]), main.MURO_RAIO), "o salvamento guarda o raio da vila")
	data["construcoes"] = obras
	data["pos"] = [0.0, 19.5]
	var igual: Dictionary = data.duplicate(true)
	Ajuste.converter(main, igual)
	check(igual["construcoes"][0]["x"] == obras[0]["x"], "partida nova não é mexida")
	data.erase("vila_raio")
	main._apply_save(data)
	for i in 5:
		await get_tree().physics_frame
	var st := get_tree().get_nodes_in_group("structures")
	check(st.size() == obras.size(), "todas as construções voltaram (%d de %d)" % [st.size(), obras.size()])
	var perto := func(p: Vector3) -> float:
		var m := INF
		for s in st:
			m = minf(m, Util.flat_dist(s.global_position, p))
		return m
	check(perto.call(main.lugar_base_torre(dir, 1.0)) < 0.01 and perto.call(main.lugar_base_torre(dir, -1.0)) < 0.01, "torres das bases antigas estão nas novas")
	main._refresh_bases()
	check(bases.filter(func(b): return not b.visible).size() == 2, "as duas bases contam como ocupadas")
	check(perto.call(Vector3(5.0, 0, 5.5)) < 0.01 and perto.call(Vector3(120, 0, 40)) < 0.01, "o miolo da vila e o resto do mapa não mudam")
	for s in st:
		var p: Vector3 = s.global_position
		check(Util.flat_dist(p, va.poco.position) > 2.0 and absf(Util.flat_dist(p, Vector3.ZERO) - main.MURO_RAIO) > 1.0
			and va.casas.all(func(c): return Util.flat_dist(p, c["pos"]) > va.raio_de(c)), "%s livre em (%.1f, %.1f)" % [s.kind, p.x, p.z])
	var pj: float = Util.flat_dist(main.player.global_position, Vector3.ZERO)
	check(pj < main.MURO_RAIO - 1.0, "o jogador volta do lado de dentro (%.1f m)" % pj)
	print("VILA OK" if falhas == 0 else "VILA FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)
