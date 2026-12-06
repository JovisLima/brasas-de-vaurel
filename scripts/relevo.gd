## Relevo do mapa, no espírito da arte conceitual (arte-mapa/conceito_vila.png): a vila fica numa
## chapada alta com penhasco em volta; o portão principal sai por uma passarela de pedra sobre o vão;
## os outros portões descem por rampas; cada bioma tem sua altura (Salinas e Charco lá embaixo,
## Geleira subindo em montanhas, vulcão atrás do Campo de Cinzas, mesas no Cânion, degraus na Pedreira).
## A altura é calculada uma vez numa grade de PASSO metros e lida com interpolação.
extends RefCounted

const Util = preload("res://scripts/util.gd")

const PASSO := 2.0
## Raio médio onde começa o penhasco da vila e a largura da queda.
const VILA_BORDA := 39.0
const VILA_QUEDA := 6.0
## A passarela do portão principal segue no alto até esta distância do centro e depois desce.
const PASSARELA_ATE := 58.0
const PASSARELA_DESCE := 105.0
## As outras estradas da vila descem do alto da chapada até esta distância.
const RAMPA_DE := 34.0
const RAMPA_ATE := 80.0
## Ilhas: os ninhos destes biomas ficam do outro lado de um braço de mar (só de balsa ou pela
## Pedra-Portal). Os colossos atravessam a vau, pelo raso da trilha.
const ILHAS_BIOMAS := ["gelo", "cinzas"]
const ILHA_RAIO := 66.0
const MAR_LARGURA := 26.0
const MAR_NIVEL := -16.0
const MAR_FUNDO := -21.0

var main
var n := 0
var lado := 0
var alturas := PackedFloat32Array()
var pronto := false
var vulcao := Vector3.ZERO
## Rampas da vila, para os Enfumados acharem a subida: [{"dir", "topo", "pe"}].
var rampas: Array = []
## Trilhas com o perfil de altura: [{"de", "ate", "h_de", "h_ate", "meia", "borda", "vila", "principal"}].
var _trilhas: Array = []
## Lagos: [centro, raio, nível da água].
var _lagos: Array = []
var _regioes: Array = []  # [centro, raio, altura]
var _morros: FastNoiseLite
var _torcao: FastNoiseLite
var _mesas: FastNoiseLite
var _cristas: FastNoiseLite
var _borda: FastNoiseLite
var _tufos: FastNoiseLite
var _costa: FastNoiseLite
## Ilhas: [{"bioma", "centro", "nome", "trilha": [de, ate]}].
var ilhas: Array = []


func _init(m, semente: int) -> void:
	main = m
	_morros = FastNoiseLite.new()
	_morros.seed = semente
	_morros.frequency = 0.018
	_morros.fractal_octaves = 3
	_torcao = FastNoiseLite.new()
	_torcao.seed = semente + 11
	_torcao.frequency = 0.006
	_torcao.fractal_octaves = 2
	_mesas = FastNoiseLite.new()
	_mesas.seed = semente + 23
	_mesas.frequency = 0.022
	_mesas.fractal_octaves = 2
	_cristas = FastNoiseLite.new()
	_cristas.seed = semente + 37
	_cristas.frequency = 0.012
	_cristas.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_cristas.fractal_octaves = 4
	_borda = FastNoiseLite.new()
	_borda.seed = semente + 41
	_borda.frequency = 0.05
	_tufos = FastNoiseLite.new()
	_tufos.seed = semente + 53
	_tufos.frequency = 0.035
	_tufos.fractal_octaves = 2
	_costa = FastNoiseLite.new()
	_costa.seed = semente + 67
	_costa.frequency = 0.014
	_costa.fractal_octaves = 2


## Ponto torcido por ruído: as divisas dos biomas ficam com contorno natural, não em linha reta.
func torcer(p: Vector3) -> Vector3:
	return p + Vector3(_torcao.get_noise_2d(p.x, p.z), 0.0, _torcao.get_noise_2d(p.z + 517.0, p.x - 211.0)) * 34.0


## Manchas para agrupar o cenário: perto de 1 = bosque fechado / rochedo; perto de 0 = clareira.
func tufo(p: Vector3) -> float:
	return clampf(_tufos.get_noise_2d(p.x, p.z) * 1.6 + 0.5, 0.0, 1.0)


## Monta a grade. `trilhas` são pares [de, ate] (as 4 da vila primeiro, depois as dos ninhos);
## `lagos` são [centro, raio].
func montar(trilhas: Array, lagos: Array) -> void:
	pronto = false
	var cinzas = null
	for r in main.regioes:
		if r["bioma"] == "cinzas":
			cinzas = r
	if cinzas != null:
		vulcao = (cinzas["dir"] as Vector3) * (main.MAPA_RAIO - 34.0)
	# altura de cada região no meio (o acampamento e o baú ficam num chão plano)
	_regioes.clear()
	_trilhas.clear()
	_lagos.clear()
	for r in main.regioes:
		_regioes.append([r["centro"], float(r["raio"]), _bruta(r["centro"])])
	# trilhas: as da vila saem do alto (0) e descem até a região; as dos ninhos ligam duas regiões
	rampas.clear()
	for i in trilhas.size():
		var de: Vector3 = trilhas[i][0]
		var ate: Vector3 = trilhas[i][1]
		var vila: bool = de.length() < main.PLATEAU_RADIUS
		var principal: bool = vila and i == 0
		var t := {"de": de, "ate": ate, "h_de": 0.0 if vila else _sem_trilha(de), "h_ate": _sem_trilha(ate),
			"meia": main.LARGURA_TRILHA * 0.5 + (1.4 if principal else 0.6), "borda": 1.8 if principal else 6.5,
			"vila": vila, "principal": principal}
		_trilhas.append(t)
		if vila:
			var dir := (ate - de).normalized()
			var ate_r := PASSARELA_DESCE if principal else RAMPA_ATE
			rampas.append({"dir": dir, "topo": dir * (VILA_BORDA - 4.0), "pe": dir * (ate_r + 5.0)})
	for l in lagos:
		_lagos.append([l[0], float(l[1]), _sem_lagos(l[0])])
	# ilhas (depois das trilhas: o mar corta a trilha, que vira um vau)
	ilhas.clear()
	for r in main.regioes:
		if r.has("ninho") and ILHAS_BIOMAS.has(String(r["bioma"])):
			var trilha = null
			for t in _trilhas:
				if Util.flat_dist(t["ate"], r["centro"]) < 12.0:
					trilha = [t["de"], t["ate"]]
			ilhas.append({"bioma": r["bioma"], "centro": r["centro"], "nome": r["nome"], "trilha": trilha})
	# grade
	n = int(ceil((main.MAPA_RAIO + 8.0) / PASSO))
	lado = 2 * n + 1
	alturas.resize(lado * lado)
	for iz in lado:
		for ix in lado:
			var p := Vector3((ix - n) * PASSO, 0.0, (iz - n) * PASSO)
			alturas[iz * lado + ix] = _final(p)
	pronto = true


## Nível da água de cada lago (a superfície).
func nivel_lago(i: int) -> float:
	return float(_lagos[i][2]) - 0.12 if i < _lagos.size() else 0.0


## Altura do chão em um ponto (fora do mapa, a da beira).
func altura(p: Vector3) -> float:
	if not pronto:
		return 0.0
	var x := p.x / PASSO + n
	var z := p.z / PASSO + n
	var r := Vector2(p.x, p.z).length()
	var lim: float = (main.MAPA_RAIO + 6.0) / PASSO
	if r / PASSO > lim:
		var k := lim / (r / PASSO)
		x = (x - n) * k + n
		z = (z - n) * k + n
	var x0 := clampi(floori(x), 0, lado - 2)
	var z0 := clampi(floori(z), 0, lado - 2)
	var fx := clampf(x - x0, 0.0, 1.0)
	var fz := clampf(z - z0, 0.0, 1.0)
	var i := z0 * lado + x0
	var a := lerpf(alturas[i], alturas[i + 1], fx)
	var b := lerpf(alturas[i + lado], alturas[i + lado + 1], fx)
	return lerpf(a, b, fz)


## Inclinação do chão (0 = plano, 1 = parede).
func inclinacao(p: Vector3) -> float:
	var nrm := normal(p)
	return 1.0 - nrm.y


func normal(p: Vector3) -> Vector3:
	var hx := altura(p + Vector3(PASSO, 0, 0)) - altura(p - Vector3(PASSO, 0, 0))
	var hz := altura(p + Vector3(0, 0, PASSO)) - altura(p - Vector3(0, 0, PASSO))
	return Vector3(-hx, 2.0 * PASSO, -hz).normalized()


## Está no alto da chapada da vila (ou numa estrada já perto do alto)?
func no_alto(p: Vector3) -> bool:
	return altura(p) > -2.5 and Vector2(p.x, p.z).length() < PASSARELA_ATE + 6.0


# ---------------------------------------------------------------- cálculo

## Quanto um ponto é mar (0 = terra, 1 = mar aberto), com litoral torcido.
func mar(p: Vector3) -> float:
	var k := 0.0
	for il in ilhas:
		var d := _dist_costa(p, il["centro"])
		if d < ILHA_RAIO - 10.0 or d > ILHA_RAIO + MAR_LARGURA + 10.0:
			continue
		k = maxf(k, smoothstep(ILHA_RAIO - 8.0, ILHA_RAIO + 4.0, d) * (1.0 - smoothstep(ILHA_RAIO + MAR_LARGURA - 4.0, ILHA_RAIO + MAR_LARGURA + 8.0, d)))
	return k


## Está na água do mar (com folga em metros para fora da linha da costa)?
func no_mar(p: Vector3, folga: float = 0.0) -> bool:
	for il in ilhas:
		var d := _dist_costa(p, il["centro"])
		if d > ILHA_RAIO - 1.0 - folga and d < ILHA_RAIO + MAR_LARGURA + 1.0 + folga:
			return true
	return false


## Ilha de que lado do mar fica o ponto (ou null se é o lado do continente).
func ilha_de(p: Vector3):
	for il in ilhas:
		if _dist_costa(p, il["centro"]) < ILHA_RAIO + MAR_LARGURA * 0.5:
			return il
	return null


func _dist_costa(p: Vector3, c: Vector3) -> float:
	return Util.flat_dist(p, c) + 17.0 * _costa.get_noise_2d(p.x, p.z)


## Altura de um bioma num ponto, antes de juntar com os vizinhos.
func _do_bioma(b: String, p: Vector3, r: float) -> float:
	var m := _morros.get_noise_2d(p.x, p.z)
	match b:
		"bosque":
			return -8.0 + 8.0 * m
		"pedreira":
			# degraus de pedra
			var v := -5.0 + 9.0 * (m * 0.5 + 0.5)
			var degrau := floorf(v / 3.0)
			var resto := v / 3.0 - degrau
			return (degrau + smoothstep(0.7, 0.95, resto)) * 3.0 - 2.0
		"salinas":
			return -12.0 + 0.8 * m
		"canion":
			var mesa := smoothstep(0.1, 0.24, _mesas.get_noise_2d(p.x, p.z))
			return -11.0 + 2.0 * m + 13.0 * mesa
		"cinzas":
			return -6.0 + 3.5 * absf(m)
		"gelo":
			var subida := smoothstep(150.0, main.MAPA_RAIO, r)
			return -5.0 + 3.0 * m + subida * (14.0 + 22.0 * (_cristas.get_noise_2d(p.x, p.z) * 0.5 + 0.5))
		"charco":
			return -13.0 + 1.2 * m
	# campina e vila
	return -7.0 + 5.0 * m


## Mistura dos biomas vizinhos (com a divisa torcida) e o vulcão.
func _bruta(p: Vector3) -> float:
	var pw := torcer(p)
	var r := Vector2(p.x, p.z).length()
	var dists: Array = []
	var dmin := INF
	for i in range(1, main.plateaus.size()):
		var d := Util.flat_dist(pw, main.plateaus[i]["centro"])
		dists.append(d)
		dmin = minf(dmin, d)
	var h := 0.0
	var total := 0.0
	for i in dists.size():
		var w := exp(-(float(dists[i]) - dmin) / 14.0)
		if w < 0.02:
			continue
		h += _do_bioma(String(main.plateaus[i + 1]["bioma"]), p, r) * w
		total += w
	h /= maxf(total, 0.0001)
	# vulcão: cone largo, cratera no alto
	if vulcao != Vector3.ZERO:
		var dv := Util.flat_dist(p, vulcao)
		if dv < 70.0:
			var cone := 50.0 * pow(1.0 - dv / 70.0, 1.4)
			if dv < 9.0:
				cone -= 9.0 * (1.0 - dv / 9.0)
			h = maxf(h, h + cone)
	# em volta da vila o chão afunda (a chapada fica alta como na arte)
	h -= 7.0 * (1.0 - smoothstep(46.0, 100.0, r))
	# a chapada da vila, com beira irregular e penhasco
	var ang := atan2(p.z, p.x)
	var borda := VILA_BORDA + 2.5 * _borda.get_noise_2d(cos(ang) * 40.0, sin(ang) * 40.0)
	var k := smoothstep(borda + VILA_QUEDA, borda, r)
	h = lerpf(h, 0.0, k)
	return h


## Com as regiões aplainadas (acampamento, baú e poço num chão plano).
func _sem_trilha(p: Vector3) -> float:
	var h := _bruta(p)
	for rg in _regioes:
		var d := Util.flat_dist(p, rg[0])
		var raio: float = rg[1]
		if d < raio * 0.75:
			h = lerpf(h, float(rg[2]), 1.0 - smoothstep(raio * 0.35, raio * 0.75, d))
	return h


## Com as trilhas cortando o terreno (rampa, passarela e caminhos dos ninhos).
func _sem_lagos(p: Vector3) -> float:
	var h := _sem_trilha(p)
	var q := Vector2(p.x, p.z)
	for t in _trilhas:
		var a := Vector2(t["de"].x, t["de"].z)
		var b := Vector2(t["ate"].x, t["ate"].z)
		var ab := b - a
		var u := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var s := q.distance_to(a + ab * u)
		var meia: float = t["meia"]
		var borda: float = t["borda"]
		if s > meia + borda:
			continue
		var ht := _perfil(t, u, ab.length())
		var k := 1.0 - smoothstep(meia, meia + borda, s)
		h = lerpf(h, ht, k)
	return h


## Altura da trilha a uma fração `u` do caminho.
func _perfil(t: Dictionary, u: float, comp: float) -> float:
	var h0: float = t["h_de"]
	var h1: float = t["h_ate"]
	if not t["vila"]:
		return lerpf(h0, h1, smoothstep(0.0, 1.0, u))
	# da vila: segue no alto e depois desce (o raio do ponto é o do início mais o andado)
	var r: float = Vector2(t["de"].x, t["de"].z).length() + u * comp
	var de_r := PASSARELA_ATE if t["principal"] else RAMPA_DE
	var ate_r := PASSARELA_DESCE if t["principal"] else RAMPA_ATE
	return lerpf(h0, h1, smoothstep(de_r, ate_r, r))


func _final(p: Vector3) -> float:
	var h := _sem_lagos(p)
	var km := mar(p)
	if km > 0.0:
		# fundo do mar; no caminho dos colossos, um vau mais raso e com subida suave
		var fundo := MAR_FUNDO
		for il in ilhas:
			if il["trilha"] == null:
				continue
			var a := Vector2(il["trilha"][0].x, il["trilha"][0].z)
			var b := Vector2(il["trilha"][1].x, il["trilha"][1].z)
			var ab := b - a
			var q := Vector2(p.x, p.z)
			var u := clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			var s := q.distance_to(a + ab * u)
			fundo = lerpf(fundo, MAR_NIVEL - 1.6, 1.0 - smoothstep(main.LARGURA_TRILHA, main.LARGURA_TRILHA + 7.0, s))
		h = lerpf(h, minf(h, fundo), km)
	for l in _lagos:
		var d := Util.flat_dist(p, l[0])
		var raio: float = l[1]
		if d > raio + 7.0:
			continue
		var nivel: float = l[2]
		h = lerpf(h, nivel, 1.0 - smoothstep(raio + 1.0, raio + 7.0, d))
		if d < raio + 0.6:
			h = nivel - 1.1 * (1.0 - smoothstep(raio - 3.0, raio + 0.6, d))
	return h
