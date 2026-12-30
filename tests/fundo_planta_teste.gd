## Plantas sorteadas das Fendas Profundas: todas dão caminho até o chefe, até os baús e o poço? A mesma semente repete a planta?
## Sementes diferentes dão plantas diferentes? Nada se atravessa? Os inimigos têm chão, e quem anda pelo `proximo` chega lá?
## Uso: godot --headless --path . res://tests/fundo_planta_teste.tscn [-- <quantas sementes>]
extends Node

const Planta = preload("res://scripts/fundo_planta.gd")

var falhas := 0
var tapados := 0  # desenhos a giz com peça, baú ou poço por cima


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
			var cara := str(p["salas"].map(func(x): return x["meio"].snapped(Vector3.ONE)))
			if vistas.has(cara):
				_falha("planta repetida", s, andar)
			vistas[cara] = true
			for x in p["salas"]:
				maior = maxf(maior, x["meio"].length() + x["raio"])
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / (quantas * Planta.ANDARES)
	for andar in range(1, Planta.ANDARES + 1):
		for s in mini(quantas, 40):
			_conferir(Planta.sortear(s * 7919 + 13, andar, 1 + s % 6), s, andar)
	print("plantas: %d diferentes, %.2f ms cada, a beira mais longe a %.0f m; plataformas %s" % [vistas.size(), ms, maior, salas])
	print("desenhos a giz tapados: %d" % tapados)
	if tapados > 0:
		falhas += 1
	print("FUNDO_PLANTA ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _falha(texto: String, s: int, andar: int) -> void:
	falhas += 1
	if falhas <= 10:
		print("FALHA: %s (semente %d, andar %d)" % [texto, s, andar])


func _conferir(p: Dictionary, s: int, andar: int) -> void:
	if var_to_str(p) != var_to_str(Planta.sortear(s * 7919 + 13, andar, 1 + s % 6)):
		_falha("a mesma semente deu outra planta", s, andar)
	if p["passos"][0].has(-1):
		_falha("plataforma sem caminho", s, andar)
	var tipos: Array = p["salas"].map(func(x): return x["tipo"])
	if tipos.count("chefe") != 1 or tipos.count("entrada") != 1 or p["baus"].is_empty():
		_falha("falta sala: %s" % [tipos], s, andar)
	if p["pontes"].filter(func(t): return t["a"] == p["chefe"] or t["b"] == p["chefe"]).size() != 1:
		_falha("a sala do chefe tem de ter uma entrada só", s, andar)
	# a porta que não abre só existe no último andar, de frente para a câmera e com o caminho até ela livre
	if p.has("porta") != (andar == Planta.ANDARES):
		_falha("a porta do fundo está no andar errado", s, andar)
	elif p.has("porta"):
		var c: Dictionary = p["salas"][p["chefe"]]
		if sin(p["porta"]["ang"]) > -0.3:
			_falha("a porta ficou de costas para a câmera (%.0f graus)" % rad_to_deg(p["porta"]["ang"]), s, andar)
		if p["pecas"].any(func(o): return o["sala"] == c["id"] and o["pos"].distance_to(p["porta"]["pos"]) < 5.0):
			_falha("enfeite dentro da porta", s, andar)
	# o desenho a giz fica na plataforma antes da do chefe, inteiro no chão e sem nada em cima
	var des: Dictionary = p["desenho"]
	var meio: float = Planta.DESENHO[andar - 1] / 2.0
	var sd: Dictionary = p["salas"][des["sala"]]
	if not p["pontes"].any(func(t): return [t["a"], t["b"]] in [[p["chefe"], des["sala"]], [des["sala"], p["chefe"]]]):
		_falha("o desenho não está antes do chefe", s, andar)
	if des["pos"].distance_to(sd["meio"]) + meio > sd["raio"] - 0.4:
		_falha("o desenho sai da plataforma", s, andar)
	for o in p["pecas"] + p["baus"] + ([p["poco"]] if p.has("poco") else []):
		var corpo: float = 2.1 if not o.has("giro") else float(o.get("corpo", 0.9))
		if o["sala"] == des["sala"] and o["pos"].distance_to(des["pos"]) < meio + corpo:
			tapados += 1
	for x in p["salas"]:
		for y in p["salas"]:
			if x["id"] < y["id"] and x["meio"].distance_to(y["meio"]) < x["raio"] + y["raio"] + Planta.FOLGA - 0.01:
				_falha("plataformas encostadas", s, andar)
	for i in p["pontes"].size():
		var t: Dictionary = p["pontes"][i]
		for u in p["pontes"].slice(i + 1):
			var perto := Geometry3D.get_closest_points_between_segments(t["de"], t["ate"], u["de"], u["ate"])
			if perto[0].distance_to(perto[1]) < Planta.PONTE_LARGURA:
				_falha("pontes se cruzam", s, andar)
	for e in p["inimigos"] + p["pecas"] + p["baus"]:
		if not Planta.tem_chao(p, e["pos"]):
			_falha("sem chão: %s" % [e], s, andar)
	# anda da entrada a cada plataforma, e do chefe à entrada, como um inimigo andaria, 0,5 m por passo
	for x in p["salas"]:
		_andar(p, Vector3(2, 0, 1), x["meio"], s, andar)
	_andar(p, p["salas"][p["chefe"]]["meio"], (p["pontes"][0]["de"] + p["pontes"][0]["ate"]) / 2.0, s, andar)


func _andar(p: Dictionary, pos: Vector3, fim: Vector3, s: int, andar: int) -> void:
	for passo in 1500:
		if pos.distance_to(fim) < 0.6:
			return
		pos = pos.move_toward(Planta.proximo(p, pos, fim), 0.5)
		if not Planta.tem_chao(p, pos, 2.0):
			_falha("o caminho passou pelo abismo", s, andar)
			return
	_falha("não chegou", s, andar)
