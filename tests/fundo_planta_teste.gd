## Plantas sorteadas das Fendas Profundas: todas dão caminho até o chefe, até os baús e o poço? A mesma semente repete a planta?
## Sementes diferentes dão plantas diferentes? Os inimigos têm chão, e quem anda pelo `proximo` chega ao outro lado?
## Uso: godot --headless --path . res://tests/fundo_planta_teste.tscn [-- <quantas sementes> [mapa]]
extends Node

const Planta = preload("res://scripts/fundo_planta.gd")

var falhas := 0


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var quantas := int(a[0]) if a.size() > 0 else 200
	var vistas := {}
	var maior := 0.0
	var salas := {}
	var t0 := Time.get_ticks_usec()
	for andar in range(1, Planta.ANDARES + 1):
		for s in quantas:
			var p := Planta.sortear(s * 7919 + 13, andar, 1 + s % 6)
			if p.is_empty():
				_falha("sem planta", s, andar)
				continue
			salas[p["salas"].size()] = int(salas.get(p["salas"].size(), 0)) + 1
			var cara := _cara(p)
			if vistas.has(cara):
				_falha("planta repetida", s, andar)
			vistas[cara] = true
			for v in p["dono"]:
				maior = maxf(maior, Planta.lugar(v).length())
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (quantas * Planta.ANDARES)
	for andar in range(1, Planta.ANDARES + 1):
		for s in mini(quantas, 60):
			_conferir(Planta.sortear(s * 7919 + 13, andar, 1 + s % 6), s, andar)
	if a.has("mapa"):
		for andar in [1, 3, 5]:
			print(_mapa(Planta.sortear(randi(), andar)))
	print("plantas: %d diferentes, %.2f ms cada, a laje mais longe a %.0f m; plataformas %s" % [vistas.size(), ms, maior, salas])
	print("FUNDO_PLANTA ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _falha(texto: String, s: int, andar: int) -> void:
	falhas += 1
	if falhas <= 10:
		print("FALHA: %s (semente %d, andar %d)" % [texto, s, andar])


func _cara(p: Dictionary) -> String:
	var l: Array = p["dono"].keys()
	l.sort()
	return str(l)


func _conferir(p: Dictionary, s: int, andar: int) -> void:
	if var_to_str(p) != var_to_str(Planta.sortear(s * 7919 + 13, andar, 1 + s % 6)):
		_falha("a mesma semente deu outra planta", s, andar)
	var campo := Planta._campo(p, Vector2i(p["salas"][0]["lajes"][0]))
	if campo.size() != p["dono"].size():
		_falha("laje sem caminho", s, andar)
	var tipos: Array = p["salas"].map(func(x): return x["tipo"])
	if tipos.count("chefe") != 1 or tipos.count("entrada") != 1 or p["baus"].is_empty():
		_falha("falta sala: %s" % [tipos], s, andar)
	if p["pontes"].filter(func(t): return t["a"] == p["chefe"] or t["b"] == p["chefe"]).size() != 1:
		_falha("a sala do chefe tem de ter uma entrada só", s, andar)
	for e in p["inimigos"]:
		if not Planta.tem_chao(p, e["pos"]):
			_falha("inimigo sem chão", s, andar)
	for o in p["pecas"] + p["baus"]:
		if not Planta.tem_chao(p, o["pos"]):
			_falha("peça sem chão", s, andar)
	# anda da entrada ao chefe como um inimigo andaria, 0,5 m por passo
	var pos := Planta.lugar(p["salas"][0]["lajes"][0])
	var fim: Vector3 = p["salas"][p["chefe"]]["meio"]
	var passos := 0
	while pos.distance_to(fim) > 0.6 and passos < 1500:
		pos = pos.move_toward(Planta.proximo(p, pos, fim), 0.5)
		passos += 1
		if not Planta.tem_chao(p, pos, 2.0):
			_falha("o caminho passou pelo abismo", s, andar)
			return
	if passos >= 1500:
		_falha("não chegou ao chefe", s, andar)


## Desenho em letras: E entrada, c combate, L elite, T tesouro, d descanso, X chefe, + ponte, B baú, P poço.
func _mapa(p: Dictionary) -> String:
	var lo := Vector2i(999, 999)
	var hi := -lo
	for v in p["dono"]:
		lo = lo.min(v)
		hi = hi.max(v)
	var letra := {"entrada": "E", "combate": "c", "elite": "L", "tesouro": "T", "descanso": "d", "chefe": "X"}
	var baus: Array = p["baus"].map(func(b): return Planta.laje_de(b["pos"]))
	var t := "andar %d, semente %d, %d inimigos\n" % [p["andar"], p["semente"], p["inimigos"].size()]
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			var v := Vector2i(x, y)
			var dono: int = p["dono"].get(v, -99)
			t += " ." if dono == -99 else (" +" if dono < 0 else (" B" if baus.has(v) else " " + letra[p["salas"][dono]["tipo"]]))
		t += "\n"
	return t
