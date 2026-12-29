## Ninguém flutua batendo: cada arma faz o combo inteiro duas vezes, emendado o mais rápido que o jogo deixa, nos dois corpos,
## parada e vindo de uma corrida, e o teste mede quadro a quadro a que altura do chão está a sola mais baixa. Falha quando:
## - as duas botas ficam no ar sem o golpe ter pedido um pulo (a chave "salto" de movimentos.gd ou de scripts/armas/);
## - o pulo pedido dura mais do que um pulo de verdade daquela altura (ficaria pairando);
## - andando, os dois pés ficam no ar por mais tempo do que numa passada de corrida.
## Arma nova entra sozinha: a lista vem de Combos.ARMAS. O armas_na_mao.gd roda este teste no fim, e com isso o GitHub também.
##   godot --headless --path . --fixed-fps 60 res://tests/pes_combo.tscn -- [arma,arma...] [m|f] [parado|anda] [pesado] [ladeira=15] [ver]
## Sem dizer nada: os dois corpos parados e um andando por arma. `anda`: todos os rumos e velocidades. `pesado`: o pesado e o
## carregado no lugar do combo. `ladeira`: chão que sobe tantos graus para a frente. `ver`: mostra também o que passou.
extends Node3D

signal acabou(falhas: int)

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combos = preload("res://scripts/combos.gd")
const Coreografia = preload("res://scripts/coreografia.gd")

const FOLGA := 0.03  # m: acima disto a sola está no ar
const TOLERA := 0.07  # s no ar que não se percebem
const PASSADA := 0.2  # s no ar de uma passada de corrida
## [nome, rumo em graus, velocidade sem bater (m/s)]: a comum, a de quem segura correr e a do Andarilho com o bônus dele.
const PARADO := ["parado", 0.0, 0.0]
const ANDANDO := [["frente", 0.0, 5.0], ["lado", 90.0, 7.0], ["costas", 180.0, 5.6]]
const EMBALO := 0.4  # s correndo antes do primeiro golpe
const ACEL := 55.0  # a do player.gd

## Falso quando outro teste o chama: em vez de sair do jogo, só avisa (acabou).
var sozinho := true
var _pesado := false
var _ver := false
var _sobe := 0.0  # inclinação do chão (tangente)
var _todos: Array = []  # um dicionário por boneco


func _ready() -> void:
	var armas: Array = Combos.ARMAS.keys()
	var sexos := ["m", "f"]
	var modo := ""
	for a in (OS.get_cmdline_user_args() if sozinho else PackedStringArray()):
		if a in ["m", "f"]:
			sexos = [a]
		elif a in ["parado", "anda"]:
			modo = a
		elif a == "pesado":
			_pesado = true
		elif a == "ver":
			_ver = true
		elif a.begins_with("ladeira="):
			_sobe = tan(deg_to_rad(float(a.trim_prefix("ladeira="))))
		else:
			armas = Array(a.split(","))
	var piso := StaticBody3D.new()
	piso.rotation.x = -atan(_sobe)
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new()
	piso.add_child(forma)
	add_child(piso)
	for sexo in sexos:
		for i in armas.size():
			var jeitos: Array = ANDANDO if modo == "anda" else [PARADO]
			if modo == "" and (i % 2 == 0) == (sexo == "m"):
				jeitos = [PARADO, ANDANDO[i % ANDANDO.size()]]
			for j in jeitos:
				_boneco(sexo, armas[i], j)
	for i in 30:
		await get_tree().process_frame
	for b in _todos:
		b["comeca"] = true
	while _todos.any(func(b): return not b["fim"]):
		await get_tree().process_frame
	var falhas := _contar()
	for b in _todos:
		(b["raiz"] as Node3D).queue_free()
	acabou.emit(falhas)
	if sozinho:
		get_tree().quit(mini(falhas, 1))


func _boneco(sexo: String, arma: String, jeito: Array) -> void:
	var raiz := CharacterBody3D.new()
	raiz.position = Vector3((_todos.size() % 12) * 60.0, 0, (_todos.size() / 12) * 60.0)
	raiz.position.y = _chao(raiz.position)
	add_child(raiz)
	var visual := Node3D.new()
	raiz.add_child(visual)
	var modelo := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(modelo)
	Equipamento.arma(punho, arma)
	var c = Corpo.montar(modelo, raiz, punho)
	c.set_arma(arma)
	var a: Dictionary = Combos.ARMAS[arma]
	var golpes: Array = [a["pesado"], a["carregado"]] if _pesado else a["combo"] + a["combo"]
	var b := {"c": c, "raiz": raiz, "arma": arma, "sexo": sexo, "jeito": jeito, "golpes": golpes, "i": -1, "espera": 0.0 if jeito == PARADO else EMBALO, "vel": 0.0,
		"comeca": false, "fim": false, "voo": 0.0, "piores": {}}
	_todos.append(b)
	c._sk.skeleton_updated.connect(_medir.bind(b))


func _physics_process(delta: float) -> void:
	for b in _todos:
		if not b["comeca"] or b["fim"]:
			continue
		var c = b["c"]
		b["espera"] -= delta
		if b["espera"] <= 0.0:
			if b["i"] + 1 < b["golpes"].size():
				b["i"] += 1
				var g: String = b["golpes"][b["i"]]
				c.golpear(_pesado, _pesado, g)
				b["espera"] = Combos.recarga(b["arma"], g, false) if not _pesado else c.golpe_dur + 0.1
			elif not c.em_golpe():
				b["fim"] = true
				continue
		c.passo_livre = b["jeito"] == PARADO or b["i"] >= 0
		b["vel"] = move_toward(b["vel"], float(b["jeito"][2]) * (c.coreo.anda() if c.em_golpe() else 1.0), ACEL * delta)
		var raiz: Node3D = b["raiz"]
		raiz.position += c.modelo.global_basis.orthonormalized() * Basis(Vector3.UP, deg_to_rad(b["jeito"][1])) * Vector3(0, 0, float(b["vel"]) * delta)
		raiz.position.y = _chao(raiz.position)


func _chao(p: Vector3) -> float:
	return p.z * _sobe


## A que altura (m) está a sola do pé: 0 com a ponta ou o calcanhar no lugar do descanso.
func _sola(c, lado: String) -> float:
	var r := INF
	var mundo: Transform3D = c._sk.global_transform * Transform3D(c._a_inv, Vector3.ZERO).scaled_local(Vector3.ONE / c._k)
	for osso in [lado + "Foot", lado + "ToeBase"]:
		var p: Vector3 = mundo * (c._pos(osso) as Vector3)
		r = minf(r, p.y - _chao(p) - (c._p(osso) as Vector3).y)
	return r


func _medir(b: Dictionary) -> void:
	var c = b["c"]
	if not b["comeca"] or b["fim"] or c.golpe == "" or b["i"] < 0:
		return
	var t: float = c.golpe_t * c.coreo.ritmo + float(c.golpe_ini)
	var alto := minf(_sola(c, "Left"), _sola(c, "Right"))
	if alto <= FOLGA:
		b["voo"] = 0.0
		return
	if b["voo"] <= 0.0:
		b["de"] = "%d %s" % [b["i"], c.golpe]
		b["t"] = t
		b["alto"] = 0.0
		b["pulou"] = false
	b["voo"] += get_process_delta_time()
	b["alto"] = maxf(b["alto"], alto)
	b["pulou"] = b["pulou"] or (b["jeito"] == PARADO and Coreografia._valor(Coreografia.feito(c.golpe)["curvas"][Coreografia.SALTO], t) > 0.01)
	var pode := TOLERA
	if b["pulou"]:
		pode += 2.0 * sqrt(2.0 * float(b["alto"]) / 9.8)
	elif b["jeito"] != PARADO:
		pode = PASSADA
	var p: Dictionary = b["piores"].get(b["de"], {"passou": -INF})
	if b["voo"] - pode > p["passou"]:
		b["piores"][b["de"]] = {"passou": b["voo"] - pode, "voo": b["voo"], "alto": b["alto"], "t": b["t"], "pulou": b["pulou"]}


func _contar() -> int:
	var falhas := 0
	for b in _todos:
		for k in b["piores"]:
			var p: Dictionary = b["piores"][k]
			var ruim: bool = p["passou"] > 0.0
			falhas += int(ruim)
			if ruim or _ver:
				print("%s %-18s %s %-7s %-24s %.2f s sem pé no chão desde %.2f s, até %4.1f cm%s" % ["FALHA:" if ruim else "ok    ", b["arma"], b["sexo"], b["jeito"][0], k,
					p["voo"], p["t"], p["alto"] * 100.0, " (pulo do golpe)" if p["pulou"] else ""])
	print("PÉS NO COMBO OK" if falhas == 0 else "PÉS NO COMBO: %d falhas" % falhas)
	return falhas
