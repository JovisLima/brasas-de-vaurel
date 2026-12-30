## O Carapaçu (ou tipo=tecelao, que nasce no ninho 1) anda a rota inteira do ninho até o portão no relevo de verdade, sem o resto do mapa, e cada pata plantada é medida
## contra o chão que se vê. Uns 15 s por rota; sai com erro se as patas largarem o chão.
##   godot --headless --path . --fixed-fps 60 res://tests/patas_rota.tscn -- [tipo=tecelao] [ninho=2] [semente=7]
## O Carapaçu só nasce no ninho 2 (Geleira do Vento); os outros servem para procurar encostas difíceis.
extends Node3D

const P = preload("res://tests/palco_colossos.gd")
const Main = preload("res://scripts/main.gd")
const Relevo = preload("res://scripts/relevo.gd")
const Efeitos = preload("res://scripts/efeitos.gd")

## A ponta de uma pata plantada fica até isto acima e abaixo do chão (m), a até isto do lugar em que pisou.
const ACIMA := 0.3
const ABAIXO := 0.35
const LADO := 0.3
## Quanto das medidas pode sair disso, e o pior vão aceito (m).
const PODE := 0.001
const PIOR := 1.0


## O que o relevo lê do mapa, com o mesmo traçado de `_build_world` (main.gd): regiões, trilhas e lagos.
class Tracado extends RefCounted:
	const MAPA_RAIO := Main.MAPA_RAIO
	const PLATEAU_RADIUS := Main.PLATEAU_RADIUS
	const LARGURA_TRILHA := Main.LARGURA_TRILHA
	const OUTER_DIST := Main.OUTER_DIST
	const TERRAS := Main.TERRAS
	var regioes: Array = []
	var plateaus: Array = [{"centro": Vector3.ZERO, "raio": Main.PLATEAU_RADIUS, "nome": "Vila do Sino-Brasa", "bioma": "vila"}]
	var trilhas: Array = []
	var lagos: Array = [[Vector3(0, 0, 58.0), 6.0, false]]

	func _init(rng: RandomNumberGenerator) -> void:
		for area: Dictionary in Main.AREAS:
			_regiao(area, float(area["angulo"]), Main.OUTER_DIST, Main.OUTER_RADIUS)
		for ninho: Dictionary in Main.NINHOS:
			_regiao(ninho, float(Main.AREAS[ninho["de"]]["angulo"]) + float(ninho["giro"]), Main.NINHO_DIST, Main.NINHO_RAIO)
			regioes[-1]["ninho"] = true
		for r: Dictionary in regioes:
			var centro: Vector3 = r["centro"]
			var dir: Vector3 = r["dir"]
			if r.has("ninho"):
				var origem: Vector3 = regioes[r["de"]]["centro"]
				var ida := (origem - centro).normalized()
				trilhas.append([origem + ida * 5.0, centro + ida * 7.0])
			else:
				trilhas.append([dir * (Main.MURO_RAIO + 0.5), centro - dir * 5.0])
				var do_sino := regioes.find(r) == 3
				lagos.append([centro + Vector3(-dir.z, 0, dir.x) * 30.0 - dir * 6.0,
					(6.5 if r["bioma"] != "salinas" else 5.0) + (1.5 if do_sino else 0.0), do_sino, do_sino])
			if r["bioma"] == "charco":
				var a0 := 0.0
				for k in 3:
					var s := rng.randf()
					if k == 0:
						a0 = s * TAU
					var a := a0 + TAU / 3.0 * k + (0.0 if k == 0 else lerpf(-0.4, 0.4, s))
					lagos.append([centro + Vector3(cos(a), 0, sin(a)) * rng.randf_range(20.0, 30.0), rng.randf_range(3.5, 5.0), true])

	func _regiao(de: Dictionary, graus: float, dist: float, raio: float) -> void:
		var r := de.duplicate()
		var a := deg_to_rad(graus)
		r["dir"] = Vector3(cos(a), 0, sin(a))
		r["centro"] = r["dir"] * dist
		r["raio"] = raio
		regioes.append(r)
		plateaus.append({"centro": r["centro"], "raio": raio, "nome": r["nome"], "bioma": r["bioma"], "clima": r.get("clima", "")})

	func _andou(_k: float) -> void:
		pass

	## Como `rota_do_ninho` (main.gd).
	func rota(i: int) -> Array:
		var ninho: Dictionary = regioes[Main.AREAS.size() + i]
		var area: Dictionary = regioes[ninho["de"]]
		var cn: Vector3 = ninho["centro"]
		var ca: Vector3 = area["centro"]
		var ida := (ca - cn).normalized()
		var dir: Vector3 = area["dir"]
		return [cn, cn + ida * (Main.NINHO_RAIO - 3.0), ca - ida * (Main.OUTER_RADIUS - 3.0), ca, ca - dir * (Main.OUTER_RADIUS - 3.0),
			dir * (Main.PLATEAU_RADIUS - 3.0), dir * (Main.MURO_RAIO - 4.0)]


class Mapa extends P.Palco:
	var corpo_chao: StaticBody3D

	func altura(p) -> float:
		return relevo.altura(p)


var tipo := "carapacu"
var palco := Mapa.new()
var c
var _medidas := 0
var _fora := 0
var _pior := 0.0
var _onde := ""
var _desvio := 0.0
var _passos := 0


func _ready() -> void:
	var op := {"ninho": 2, "semente": 7}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("tipo="):
			tipo = a.substr(5)
		elif op.has(a.get_slice("=", 0)):
			op[a.get_slice("=", 0)] = int(a.get_slice("=", 1))
	add_child(palco)
	Fx.world = palco
	var rng := RandomNumberGenerator.new()
	rng.seed = op["semente"]
	var tracado := Tracado.new(rng)
	var r = Relevo.new(tracado, op["semente"])
	r.montar(tracado.trilhas, tracado.lagos)
	palco.relevo = r
	_colisao(r)
	_rodar.call_deferred(tracado.rota(op["ninho"]), "ninho %d, semente %d" % [op["ninho"], op["semente"]])


func _colisao(r) -> void:
	var forma := HeightMapShape3D.new()
	forma.map_width = r.lado
	forma.map_depth = r.lado
	var h := PackedFloat32Array()
	h.resize(r.lado * r.lado)
	for i in h.size():
		h[i] = r.alturas[i] / r.PASSO
	forma.map_data = h
	var cs := CollisionShape3D.new()
	cs.shape = forma
	cs.scale = Vector3.ONE * r.PASSO
	palco.corpo_chao = StaticBody3D.new()
	palco.corpo_chao.add_child(cs)
	add_child(palco.corpo_chao)


func _rodar(rota: Array, nome: String) -> void:
	var longe := P.Boneco.new()  # o jogador fica na vila: ele anda a rota toda sem parar para bater
	longe.add_to_group("players")
	palco.add_child(longe)
	palco.player = longe
	palco.bell = P.Boneco.new()
	palco.add_child(palco.bell)
	palco.bell.global_position = Vector3(0, palco.altura(Vector3.ZERO), 0)
	c = P.Chefe.new()
	c.main = palco
	c.kind = tipo
	c.rota = rota.duplicate()
	palco.add_child(c)
	palco.colossus = c
	c.global_position = rota[0] + Vector3(0, palco.altura(rota[0]) + 0.3, 0)
	c.attack_cd = 1e9
	await get_tree().process_frame
	var esq: Skeleton3D = c.modelo.malha.get_node(c.modelo.malha.skeleton)
	esq.skeleton_updated.connect(_medir.bind(esq))
	c.modelo.patas.pisou.connect(func(_o: Vector3, _qual: int) -> void: _passos += 1)
	var t := 0.0
	while t < 900.0 and Vector2(c.global_position.x, c.global_position.z).length() > Main.MURO_RAIO + 2.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		c.attack_cd = 1e9
	var chegou := t < 900.0
	var ruim := not chegou or _medidas == 0 or _fora > _medidas * PODE or absf(_pior) > PIOR or _desvio > LADO
	print("%s %s: %s em %.0f s; pata fora do chão em %d de %d medidas, pior %.2f m%s; escorrega até %.2f m; %.1f passos por segundo" % [
		"RUIM" if ruim else "ok  ", nome, "chegou ao portão" if chegou else "NÃO chegou ao portão", t, _fora, _medidas, _pior, _onde, _desvio, _passos / t])
	OS.delay_msec(300)
	get_tree().quit(1 if ruim else 0)


func _medir(esq: Skeleton3D) -> void:
	for p in c.modelo.patas.patas:
		if p.no_clipe or p.passo >= 0.0 or p.alto > 0.1:
			continue
		_medidas += 1
		var ponta: Vector3 = esq.global_transform * (esq.get_bone_global_pose(p.c) * p.ponta)
		_desvio = maxf(_desvio, Vector2(ponta.x - p.aqui.x, ponta.z - p.aqui.z).length())
		# numa encosta forte, um palmo para o lado já muda a altura: vale a faixa em volta da ponta
		var baixo := INF
		var alto := -INF
		for v: Vector3 in [Vector3.ZERO, Vector3(0.25, 0, 0), Vector3(-0.25, 0, 0), Vector3(0, 0, 0.25), Vector3(0, 0, -0.25)]:
			var h: float = palco.relevo.altura_malha(ponta + v)
			if Efeitos.ponte != null:
				h = maxf(h, Efeitos.ponte.altura_em(ponta + v))
			baixo = minf(baixo, h)
			alto = maxf(alto, h)
		var d := maxf(0.0, ponta.y - alto) + minf(0.0, ponta.y - baixo)
		if absf(d) > absf(_pior):
			_pior = d
			_onde = " em (%.0f, %.0f)" % [ponta.x, ponta.z]
		if d > ACIMA or d < -ABAIXO:
			_fora += 1
