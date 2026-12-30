## Relevo do mapa, no espírito da arte conceitual (arte-mapa/conceito_vila.png): a vila fica numa
## chapada alta com penhasco em volta; os quatro portões saem por pontes de pedra (passarelas) sobre
## o vão, que só descem longe da vila; cada bioma tem sua altura (Salinas e Charco lá embaixo,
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
const PASSARELA_DESCE := 84.0
## As outras estradas da vila descem do alto da chapada até esta distância.
const RAMPA_DE := 34.0
const RAMPA_ATE := 70.0
## Terras: o mapa é um mar com cinco terras (main.TERRAS), cada uma com no máximo dois biomas.
## A Terra do Sino (vila e Campina) é a de partida; as outras são ilhas, só de balsa ou pela
## Pedra-Portal. Os colossos atravessam a vau, pelo raso das trilhas.
## Raio da Terra do Sino em volta da vila (as rampas e a passarela acabam antes da água).
const SINO_RAIO := 150.0
## Raio das ilhas: do lado da região de dentro e do lado do ninho.
const ILHA_RAIO_AREA := 105.0
const ILHA_RAIO_NINHO := 125.0
## Cada ilha ganha um braço de terra para o lado vazio do mar (no ângulo do ninho + ABA_GIRO, a
## ABA_DIST do centro): menos mar aberto e mais chão para explorar.
const ABA_GIRO := 25.0
const ABA_DIST := 400.0
const ABA_RAIO := 85.0
## Quanto o ruído mexe na linha da costa (metros): enseadas e penínsulas largas, mais um recorte miúdo.
## Perto de outra terra o litoral fica mais calmo, para o estreito não fechar (30 a 50 m de água).
const COSTA_RUIDO := 20.0
const RECORTE_RUIDO := 6.0
## Ilhotas no mar aberto entre as terras: de 4 a 6 por partida, sorteadas onde houver mar livre (longe
## das terras e umas das outras). Cada uma guarda um baú, um ninho ou um segredo.
const NOMES_ILHOTA := {"bau": "Ilhota do Náufrago", "ninho": "Ilhota do Ninho", "segredo": "Ilhota do Santuário"}
## Praias: trechos da costa (escolhidos por ruído) que descem suaves até a água, com areia.
const PRAIA_LARGURA := 34.0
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
## Fim de cada ramal (trilha estreita que sai de uma região e vai até o fundo da terra):
## [{"terra": id, "pos": Vector3}]. A exploração põe um objetivo (pilar ou portal) ali.
var ramais_fins: Array = []
## Lagos: [centro, raio, nível da água].
var _lagos: Array = []
var _regioes: Array = []  # [centro, raio, altura]
var _morros: FastNoiseLite
var _torcao: FastNoiseLite
var _torcao2: FastNoiseLite
var _mesas: FastNoiseLite
var _cristas: FastNoiseLite
var _borda: FastNoiseLite
var _tufos: FastNoiseLite
var _costa: FastNoiseLite
var _recorte: FastNoiseLite
var _praia: FastNoiseLite
## Quanto cada célula da grade é praia (0 a 1), para o chão pintar a areia.
var cache_praia := PackedFloat32Array()
## Terras: [{"id", "nome", "formas": [[a, b, raio_a, raio_b]], "regioes": [índices], "ilha": bool}].
var terras: Array = []
## Ilhas (as terras fora a do Sino): [{"id", "bioma", "centro", "nome", "trilha": [de, ate]}],
## onde a trilha é a que cruza o mar vindo do lado da vila (onde ficam os cais da balsa).
var ilhas: Array = []
## Ilhotas: [{"id": "ilhota<k>", "centro", "raio", "formas", "tipo" (bau, ninho, segredo), "nome"}]. Não são terras (não têm bioma próprio):
## o chão delas é o da terra mais perto.
var ilhotas: Array = []
## Guardados na passada da grade (o chão pintado reaproveita, em vez de calcular tudo de novo):
## distâncias de cada célula às regiões e quanto ela é mar.
var cache_dists := PackedFloat32Array()
var cache_mar := PackedFloat32Array()
## Quantos pontos da grade há entre cada célula de mar e a costa (0 em terra). Quem calcula é main._conta_do_mar.
var cache_costa := PackedFloat32Array()
var cache_passo := 0
var _celula := -1
## terras + ilhotas (montado uma vez: somar os dois arrays a cada ponto custa caro).
var _todas: Array = []
## O que a grade pergunta em cada um dos seus 400 mil pontos, já pronto para a conta: as formas de todas as terras em
## fila (as da terra i vão de _forma_ini[i] a _forma_ini[i + 1]), as regiões e as trilhas que passam perto de cada
## quadrado de TRILHA_CELULA m (em quase todo o mapa, nenhuma).
var _forma_ini := PackedInt32Array()
var _forma_a := PackedVector2Array()
var _forma_ab := PackedVector2Array()
var _forma_comp2 := PackedFloat64Array()
var _forma_r0 := PackedFloat64Array()
var _forma_r1 := PackedFloat64Array()
var _centros := PackedVector3Array()
var _biomas := PackedStringArray()
var _trilhas_perto := {}
const NENHUMA := []
## Última resposta de _beiras: a altura de um ponto pergunta duas vezes por ele.
var _beiras_p := Vector3(INF, 0, 0)
var _beiras_v := PackedVector2Array()
var _semente := 0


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
	_torcao2 = FastNoiseLite.new()
	_torcao2.seed = semente + 13
	_torcao2.frequency = 0.028
	_torcao2.fractal_octaves = 2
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
	_costa.frequency = 0.008
	_costa.fractal_octaves = 3
	_recorte = FastNoiseLite.new()
	_recorte.seed = semente + 71
	_recorte.frequency = 0.035
	_recorte.fractal_octaves = 2
	_praia = FastNoiseLite.new()
	_praia.seed = semente + 83
	_praia.frequency = 0.0055
	_praia.fractal_octaves = 2
	_semente = semente


## Ponto torcido por ruído: as divisas dos biomas ficam com contorno natural, não em linha reta.
## Duas escalas: ondas grandes (a divisa faz curvas longas) e recortes menores (línguas de um bioma
## entrando no outro), senão a divisa entre duas regiões parecia uma reta no mapa.
func torcer(p: Vector3) -> Vector3:
	var grande := Vector3(_torcao.get_noise_2d(p.x, p.z), 0.0, _torcao.get_noise_2d(p.z + 517.0, p.x - 211.0)) * 52.0
	var miudo := Vector3(_torcao2.get_noise_2d(p.x, p.z), 0.0, _torcao2.get_noise_2d(p.z - 311.0, p.x + 97.0)) * 16.0
	return p + grande + miudo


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
	terras.clear()
	ilhas.clear()
	_centros.clear()
	_biomas.clear()
	for i in range(1, main.plateaus.size()):
		_centros.append(main.plateaus[i]["centro"])
		_biomas.append(String(main.plateaus[i]["bioma"]))
	_montar_terras()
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
		# as quatro estradas da vila saem por pontes de pedra no alto (passarela) e só descem longe
		var principal: bool = vila
		var t := {"de": de, "ate": ate, "h_de": 0.0 if vila else _sem_trilha(de), "h_ate": _sem_trilha(ate),
			"meia": main.LARGURA_TRILHA * 0.5 + (1.4 if principal else 0.6), "borda": 1.8 if principal else 6.5,
			"vila": vila, "principal": principal, "ramal": false, "indice": i}
		_curvar(t, i, lagos)
		_trilhas.append(t)
		if vila:
			var dir := (ate - de).normalized()
			var ate_r := PASSARELA_DESCE if principal else RAMPA_ATE
			rampas.append({"dir": dir, "topo": dir * (VILA_BORDA - 4.0), "pe": dir * (ate_r + 5.0)})
	# atalhos e ramais (trilhas estreitas de terra): caminhos alternativos para os objetivos
	_ramais(lagos)
	_trilhas_perto.clear()
	for t in _trilhas:
		_perfil_natural(t)
		for ch in t["grade"]:
			if not _trilhas_perto.has(ch):
				_trilhas_perto[ch] = []
			_trilhas_perto[ch].append(t)
	for l in lagos:
		_lagos.append([l[0], float(l[1]), _sem_lagos(l[0])])
	# ilhas (depois das trilhas: o mar corta a trilha, que vira um vau)
	_montar_ilhas()
	# grade
	n = int(ceil((main.MAPA_RAIO + 8.0) / PASSO))
	lado = 2 * n + 1
	alturas.resize(lado * lado)
	cache_passo = main.plateaus.size() - 1
	cache_dists.resize(lado * lado * cache_passo)
	cache_mar.resize(lado * lado)
	cache_praia.resize(lado * lado)
	cache_praia.fill(0.0)
	for iz in lado:
		if main.desistir:
			return
		main._andou(float(iz) / lado)
		for ix in lado:
			var p := Vector3((ix - n) * PASSO, 0.0, (iz - n) * PASSO)
			_celula = iz * lado + ix
			# os cantos da grade, fora do círculo do mapa, nunca são lidos (altura() para na beira)
			if Vector2(p.x, p.z).length() > main.MAPA_RAIO + 3.0 * PASSO + 8.0:
				alturas[_celula] = MAR_FUNDO
				cache_mar[_celula] = 1.0
				continue
			alturas[_celula] = _final(p)
	_celula = -1
	pronto = true


func _montar_terras() -> void:
	var rs: Array = main.regioes
	for t in main.TERRAS:
		var formas: Array = []
		var idx: Array = t["regioes"]
		if t["id"] == "sino":
			formas.append([Vector3.ZERO, Vector3.ZERO, SINO_RAIO, SINO_RAIO])
			for i in idx:
				formas.append([Vector3.ZERO, rs[i]["centro"], 95.0, 90.0])
		elif idx.size() == 1:
			# ilha de um bioma só: um pouco maior e afastada da vila
			var c1: Vector3 = rs[idx[0]]["centro"] + (rs[idx[0]]["dir"] as Vector3) * 14.0
			formas.append([c1, c1, ILHA_RAIO_NINHO + 4.0, ILHA_RAIO_NINHO + 4.0])
			formas.append([c1, _aba(rs[idx[0]]["dir"]), ILHA_RAIO_NINHO, ABA_RAIO])
		else:
			formas.append([rs[idx[0]]["centro"], rs[idx[1]]["centro"], ILHA_RAIO_AREA, ILHA_RAIO_NINHO])
			formas.append([rs[idx[1]]["centro"], _aba(rs[idx[1]]["dir"]), ILHA_RAIO_NINHO, ABA_RAIO])
		var terra := {"id": t["id"], "nome": t["nome"], "formas": formas, "regioes": idx, "ilha": t["id"] != "sino"}
		terras.append(terra)
	# ilhotas: de 4 a 6 dos lugares, sorteados pela semente (_todas é refeito no fim)
	ilhotas.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:ilhotas" % _semente)
	var quantas := rng.randi_range(4, 6)
	# um de cada tipo garantido; o resto sorteado
	var tipos: Array = ["bau", "ninho", "segredo"]
	while tipos.size() < quantas:
		tipos.append(["bau", "ninho", "segredo"][rng.randi() % 3])
	for i in range(tipos.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = tipos[i]
		tipos[i] = tipos[j]
		tipos[j] = tmp
	var k := 0
	for tentativa in 3000:
		if k >= quantas:
			break
		var a := rng.randf() * TAU
		var c := Vector3(cos(a), 0, sin(a)) * rng.randf_range(main.OUTER_DIST, main.MAPA_RAIO - 45.0)
		var r := rng.randf_range(17.0, 23.0)
		var livre := true
		for t in terras:
			if _dist_raio(c, t).x < r + 55.0:
				livre = false
				break
		for il in ilhotas:
			if Util.flat_dist(c, il["centro"]) < 110.0:
				livre = false
		if not livre:
			continue
		ilhotas.append({"id": "ilhota%d" % k, "centro": c, "raio": r, "formas": [[c, c, r, r]], "tipo": tipos[k], "nome": NOMES_ILHOTA[tipos[k]]})
		k += 1

	_todas = terras + ilhotas
	_forma_ini = PackedInt32Array([0])
	_forma_a.clear()
	_forma_ab.clear()
	_forma_comp2.clear()
	_forma_r0.clear()
	_forma_r1.clear()
	for t in _todas:
		for f in t["formas"]:
			var a := Vector2(f[0].x, f[0].z)
			var ab := Vector2(f[1].x, f[1].z) - a
			_forma_a.append(a)
			_forma_ab.append(ab)
			_forma_comp2.append(ab.length_squared())
			_forma_r0.append(float(f[2]))
			_forma_r1.append(float(f[3]))
		_forma_ini.append(_forma_a.size())
	_beiras_p = Vector3(INF, 0, 0)


## Ponta do braço de terra de uma ilha (girado a partir da direção do ninho).
func _aba(dir: Vector3) -> Vector3:
	return dir.rotated(Vector3.UP, -deg_to_rad(ABA_GIRO)) * ABA_DIST


func _montar_ilhas() -> void:
	var rs: Array = main.regioes
	for terra in terras:
		if not terra["ilha"]:
			continue
		# a região da ilha mais perto da vila e a trilha que chega nela vinda de outra terra
		var perto: Dictionary = rs[terra["regioes"][0]]
		var trilha = null
		for tr in _trilhas:
			if Util.flat_dist(tr["ate"], perto["centro"]) < 14.0 and terra_de(tr["de"]) != terra:
				trilha = [tr["de"], tr["ate"]]
		ilhas.append({"id": terra["id"], "bioma": terra["id"], "centro": rs[terra["regioes"][-1]]["centro"], "nome": terra["nome"], "trilha": trilha})


## Distância até a costa de uma terra (negativa dentro dela), com o ruído do litoral.
func dist_terra(p: Vector3, terra: Dictionary) -> float:
	return _dist_formas(p, terra) + _ruido_costa(p)


## Ruído do litoral num ponto: enseadas e penínsulas, menor nas ilhotas e quase nada de frente para
## outra terra (o estreito fica aberto).
func _ruido_costa(p: Vector3) -> float:
	return _costa_info(p).y


## (distância até a terra mais perto, ruído do litoral ali).
func _costa_info(p: Vector3) -> Vector2:
	var d1 := INF
	var d2 := INF
	var r1 := 60.0
	for dr in _beiras(p):
		if dr.x < d1:
			d2 = d1
			d1 = dr.x
			r1 = dr.y
		elif dr.x < d2:
			d2 = dr.x
	var amp := smoothstep(16.0, 70.0, d2) * clampf(r1 / 70.0, 0.22, 1.0)
	if amp <= 0.0:
		return Vector2(d1, 0.0)
	return Vector2(d1, amp * (COSTA_RUIDO * _costa.get_noise_2d(p.x, p.z) + RECORTE_RUIDO * _recorte.get_noise_2d(p.x, p.z)))


func _dist_formas(p: Vector3, terra: Dictionary) -> float:
	return _dist_raio(p, terra).x


## (distância até a beira das formas, raio da forma mais perto).
func _dist_raio(p: Vector3, terra: Dictionary) -> Vector2:
	var q := Vector2(p.x, p.z)
	var d := INF
	var raio := 0.0
	for f in terra["formas"]:
		var a := Vector2(f[0].x, f[0].z)
		var b := Vector2(f[1].x, f[1].z)
		var ab := b - a
		var u := 0.0
		if ab.length_squared() > 0.01:
			u = clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var r := lerpf(float(f[2]), float(f[3]), u)
		var di := q.distance_to(a + ab * u) - r
		if di < d:
			d = di
			raio = r
	return Vector2(d, raio)


## _dist_raio de todas as terras e ilhotas de uma vez, na ordem de _todas.
func _beiras(p: Vector3) -> PackedVector2Array:
	if p.x == _beiras_p.x and p.z == _beiras_p.z:
		return _beiras_v
	var q := Vector2(p.x, p.z)
	var v := PackedVector2Array()
	v.resize(_todas.size())
	for i in v.size():
		var d := INF
		var raio := 0.0
		for k in range(_forma_ini[i], _forma_ini[i + 1]):
			var a := _forma_a[k]
			var ab := _forma_ab[k]
			var u := 0.0
			if _forma_comp2[k] > 0.01:
				u = clampf((q - a).dot(ab) / _forma_comp2[k], 0.0, 1.0)
			var r := lerpf(_forma_r0[k], _forma_r1[k], u)
			var di := q.distance_to(a + ab * u) - r
			if di < d:
				d = di
				raio = r
		v[i] = Vector2(d, raio)
	_beiras_p = p
	_beiras_v = v
	return v


## A terra mais perto do ponto (a do lado do mar em que ele está).
func terra_de(p: Vector3) -> Dictionary:
	var melhor := {}
	var dmin := INF
	var beiras := _beiras(p)
	for i in terras.size():
		var d := beiras[i].x
		if d < dmin:
			dmin = d
			melhor = terras[i]
	return melhor


## Distância (com a divisa torcida) de um ponto a cada região (plateaus[1..]); as regiões de outra
## terra ficam bem longe, para cada terra mostrar só os seus biomas.
func dists_biomas(p: Vector3) -> Array:
	var pw := torcer(p)
	var permitidas: Array = terra_de(p).get("regioes", []) if not terras.is_empty() else []
	var r: Array = []
	for i in _centros.size():
		var c := _centros[i]
		var d := Vector2(pw.x - c.x, pw.z - c.z).length()
		if not permitidas.is_empty() and not permitidas.has(i):
			d += 400.0
		r.append(d)
	return r


## Distância até a costa mais perto (negativa em terra).
func dist_costa(p: Vector3) -> float:
	var c := _costa_info(p)
	return c.x + c.y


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


## Altura da malha desenhada do chão (dois triângulos por quadrado, como em main._montar_chao). A `altura`
## suaviza o quadrado inteiro e foge alguns centímetros dela: o que é desenhado rente ao chão usa esta.
func altura_malha(p: Vector3) -> float:
	if not pronto:
		return 0.0
	var x := p.x / PASSO + n
	var z := p.z / PASSO + n
	var x0 := clampi(floori(x), 0, lado - 2)
	var z0 := clampi(floori(z), 0, lado - 2)
	var fx := clampf(x - x0, 0.0, 1.0)
	var fz := clampf(z - z0, 0.0, 1.0)
	var i := z0 * lado + x0
	var b := alturas[i + 1]
	var c := alturas[i + lado]
	if fx + fz <= 1.0:
		return alturas[i] + (b - alturas[i]) * fx + (c - alturas[i]) * fz
	var d := alturas[i + lado + 1]
	return d + (c - d) * (1.0 - fx) + (b - d) * (1.0 - fz)


## Desnível máximo entre dois pontos vizinhos da grade (PASSO m) para o chão contar como manso: uns 37°.
const MANSO := 1.5
var _mansos := {}  # margem -> um byte por quadrado: 0 = ainda não visto, 1 = manso, 2 = íngreme


## O chão é manso no quadrado de `p` e em `margem` quadrados em volta? Aí quem anda pode ler a altura da grade em vez de
## esbarrar no colisor do relevo (passo_relevo.gd). Cada quadrado é medido uma vez só: a grade não muda na partida.
func manso(p: Vector3, margem: int = 1) -> bool:
	if not pronto:
		return false
	var x := floori(p.x / PASSO) + n
	var z := floori(p.z / PASSO) + n
	if x < margem or z < margem or x >= lado - 1 - margem or z >= lado - 1 - margem:
		return false
	if not _mansos.has(margem):
		var vazio := PackedByteArray()
		vazio.resize(lado * lado)
		_mansos[margem] = vazio
	var i := z * lado + x
	if _mansos[margem][i] == 0:
		var r := 1
		for iz in range(z - margem, z + margem + 2):
			for ix in range(x - margem, x + margem + 2):
				var h := alturas[iz * lado + ix]
				if (ix <= x + margem and absf(alturas[iz * lado + ix + 1] - h) > MANSO) or (iz <= z + margem and absf(alturas[(iz + 1) * lado + ix] - h) > MANSO):
					r = 2
		_mansos[margem][i] = r
	return _mansos[margem][i] == 1


## Inclinação do chão (0 = plano, 1 = parede).
func inclinacao(p: Vector3) -> float:
	var nrm := normal(p)
	return 1.0 - nrm.y


func normal(p: Vector3) -> Vector3:
	var hx := altura(p + Vector3(PASSO, 0, 0)) - altura(p - Vector3(PASSO, 0, 0))
	var hz := altura(p + Vector3(0, 0, PASSO)) - altura(p - Vector3(0, 0, PASSO))
	return Vector3(-hx, 2.0 * PASSO, -hz).normalized()


## Inclina a peça chata (pele, esteira) como o chão debaixo dela: de nível, um lado enterrava e o outro ficava no ar.
func deitar(no: Node3D) -> void:
	no.global_basis = Basis(Quaternion(Vector3.UP, normal(no.global_position))) * no.global_basis


## Quanto o chão sobe e desce num círculo de `raio` m em volta de `p`.
func desnivel(p: Vector3, raio: float) -> float:
	var h := altura(p)
	var baixo := h
	var alto := h
	for f in [0.5, 1.0]:
		for k in 8:
			h = altura(p + Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0)) * raio * f)
			baixo = minf(baixo, h)
			alto = maxf(alto, h)
	return alto - baixo


## Está no alto da chapada da vila (ou numa estrada já perto do alto)?
func no_alto(p: Vector3) -> bool:
	return altura(p) > -2.5 and Vector2(p.x, p.z).length() < PASSARELA_ATE + 6.0


# ---------------------------------------------------------------- cálculo

## Quanto um ponto é mar (0 = terra, 1 = mar aberto), com litoral torcido.
func mar(p: Vector3) -> float:
	if terras.is_empty():
		return 0.0
	return smoothstep(-8.0, 4.0, dist_costa(p))


## Quanto a costa perto de um ponto é praia (0 a 1). Longe da vila e das ilhotas, e nunca no vau.
func praia(p: Vector3, dc: float = INF) -> float:
	if terras.is_empty():
		return 0.0
	if dc == INF:
		dc = dist_costa(p)
	if dc < -PRAIA_LARGURA or dc > 20.0:
		return 0.0
	if Vector2(p.x, p.z).length() < SINO_RAIO * 0.6:
		return 0.0
	return smoothstep(0.02, 0.22, _praia.get_noise_2d(p.x, p.z))


## Quanto o chão num ponto é areia de praia (lido da grade).
func areia(p: Vector3) -> float:
	if not pronto or cache_praia.is_empty():
		return 0.0
	var ix := clampi(roundi(p.x / PASSO) + n, 0, lado - 1)
	var iz := clampi(roundi(p.z / PASSO) + n, 0, lado - 1)
	return cache_praia[iz * lado + ix]


## Abre no barranco a subida de um cais em `p`, para o lado `para_terra`: corta o que passa da ladeira, em 7 m de largura, e
## seca as poças do caminho. Só antes de o chão ser montado (main._conta_do_chao lê a grade depois).
func abrir_saida(p: Vector3, para_terra: Vector3) -> void:
	const LADEIRA := 0.42
	const ATE := 22.0
	var lado_x := Vector3(-para_terra.z, 0, para_terra.x)
	var meio := p + para_terra * ATE * 0.5
	for iz in range(floori((meio.z - ATE) / PASSO) + n, ceili((meio.z + ATE) / PASSO) + n + 1):
		for ix in range(floori((meio.x - ATE) / PASSO) + n, ceili((meio.x + ATE) / PASSO) + n + 1):
			if ix < 0 or iz < 0 or ix >= lado or iz >= lado:
				continue
			var d := Vector3((ix - n) * PASSO, 0, (iz - n) * PASSO) - p
			var z := d.x * para_terra.x + d.z * para_terra.z
			var x := absf(d.x * lado_x.x + d.z * lado_x.z)
			if z < -7.0 or z > ATE or x > 7.5:
				continue
			var i := iz * lado + ix
			var h := alturas[i]
			# debaixo do cais (z < -1) só tira o barranco que sobrar; a água fica como está
			var certo := clampf(h, MAR_NIVEL + 0.55, MAR_NIVEL + 0.75 + LADEIRA * maxf(z, 0.0)) if z >= -1.0 else minf(h, MAR_NIVEL + 0.6)
			alturas[i] = lerpf(h, certo, 1.0 - smoothstep(3.6, 7.5, x))


## Está na água do mar (com folga em metros para fora da linha da costa)?
func no_mar(p: Vector3, folga: float = 0.0) -> bool:
	if terras.is_empty():
		return false
	# terra adentro a grade já responde (mar 0,02 = uns 7 m da costa); medir a costa de verdade custa caro
	if pronto and folga <= 3.0:
		var x := floori(p.x / PASSO) + n
		var z := floori(p.z / PASSO) + n
		if x >= 0 and z >= 0 and x < lado - 1 and z < lado - 1:
			var i := z * lado + x
			if cache_mar[i] < 0.02 and cache_mar[i + 1] < 0.02 and cache_mar[i + lado] < 0.02 and cache_mar[i + lado + 1] < 0.02:
				return false
	return dist_costa(p) > -1.0 - folga


## Ilha de que lado do mar fica o ponto (ou null se é a Terra do Sino).
func ilha_de(p: Vector3):
	var t := terra_de(p)
	for il in ilhas:
		if il["id"] == t.get("id", ""):
			return il
	return null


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
	var r := Vector2(p.x, p.z).length()
	var dists: Array = dists_biomas(p)
	if _celula >= 0:
		for i in dists.size():
			cache_dists[_celula * cache_passo + i] = dists[i]
	var dmin := INF
	for d in dists:
		dmin = minf(dmin, d)
	var h := 0.0
	var total := 0.0
	for i in dists.size():
		var w := exp(-(float(dists[i]) - dmin) / 14.0)
		if w < 0.02:
			continue
		h += _do_bioma(_biomas[i], p, r) * w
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
		var c: Vector3 = rg[0]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		var raio: float = rg[1]
		if d < raio * 0.75:
			h = lerpf(h, float(rg[2]), 1.0 - smoothstep(raio * 0.35, raio * 0.75, d))
	return h


## Com as trilhas cortando o terreno (rampa, passarela e caminhos dos ninhos).
func _sem_lagos(p: Vector3) -> float:
	var h := _sem_trilha(p)
	var q := Vector2(p.x, p.z)
	for t in trilhas_perto(q):
		var pr := proj_trilha(t, q)
		var s := pr.y
		var meia: float = t["meia"]
		var borda: float = t["borda"]
		if s > meia + borda:
			continue
		var ht := _perfil(t, pr.x, float(t["comp"]))
		var k := 1.0 - smoothstep(meia, meia + borda, s)
		h = lerpf(h, ht, k)
	return h


## ---- Traçado das trilhas em curva ----
## Cada trilha vira uma linha de pontos a cada TRILHA_PASSO metros que serpenteia entre as pontas:
## desvia de lado por ondas sorteadas pela semente (mais fortes no meio, zero nas pontas), fica reta
## na passarela da vila e perto do mar (onde ficam o vau e os cais) e se afasta dos lagos.
## "pts" (xz), "acum" (metros andados até cada ponto), "comp" e uma grade de 16 m com os segmentos
## de cada célula, para achar o ponto mais perto rápido.
const TRILHA_PASSO := 3.0
const TRILHA_CELULA := 16.0


func _curvar(t: Dictionary, i: int, lagos: Array) -> void:
	var de := Vector2(t["de"].x, t["de"].z)
	var ate := Vector2(t["ate"].x, t["ate"].z)
	var ab := ate - de
	var comp := ab.length()
	var n := maxi(2, int(ceil(comp / TRILHA_PASSO)))
	var frente := ab / maxf(comp, 0.001)
	var lado := Vector2(-frente.y, frente.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente * 97 + i * 7919 + 5
	# serpenteia mais (a estrada reta parecia régua) e com uma terceira onda curta, de volta pequena
	var amp := clampf(comp * 0.1, 5.0, 30.0) * (1.0 if rng.randf() < 0.5 else -1.0)
	if t.get("ramal", false):
		# atalho: curva larga para o lado dado (o caminho de volta não repete o principal)
		amp = clampf(comp * float(t.get("curva", 0.12)), 6.0, 48.0) * float(t.get("sinal", 1.0))
	t["sinal"] = signf(amp)
	var f1 := rng.randf_range(0.55, 1.05)
	var f2 := rng.randf_range(1.6, 2.4)
	var f3 := rng.randf_range(3.6, 5.8)
	var p1 := rng.randf() * TAU
	var p2 := rng.randf() * TAU
	var p3 := rng.randf() * TAU
	if t.get("ramal", false):
		f1 = 0.5
	var desvio := PackedFloat32Array()
	desvio.resize(n + 1)
	for k in n + 1:
		var u := float(k) / n
		var base := de + ab * u
		var env := pow(sin(PI * u), 0.8)
		if t["vila"]:
			# a passarela e a rampa da vila seguem retas até descer
			var ate_r := PASSARELA_DESCE if t["principal"] else RAMPA_ATE
			env *= smoothstep(ate_r + 2.0, ate_r + 30.0, base.length())
		if not terras.is_empty():
			# reta perto do mar: o vau e os cais da balsa ficam onde a trilha cruza a água
			env *= 1.0 - smoothstep(-48.0, -16.0, dist_costa(Vector3(base.x, 0, base.y)))
		var onda := 0.62 * sin(TAU * f1 * u + p1) + 0.26 * sin(TAU * f2 * u + p2) + 0.12 * sin(TAU * f3 * u + p3)
		if t.get("ramal", false):
			# o atalho abre para um lado só (meia volta) e serpenteia pouco
			onda = 1.0 + 0.18 * sin(TAU * f2 * u + p2) + 0.1 * sin(TAU * f3 * u + p3)
		desvio[k] = env * amp * onda
	var pts := PackedVector2Array()
	pts.resize(n + 1)
	for k in n + 1:
		pts[k] = de + ab * (float(k) / n) + lado * desvio[k]
	# longe dos lagos: empurra para fora e alisa (algumas voltas)
	for volta in 4:
		for k in range(1, n):
			for l in lagos:
				var c := Vector2(l[0].x, l[0].z)
				var r: float = float(l[1]) + main.LARGURA_TRILHA + 4.0
				var d := pts[k].distance_to(c)
				if d < r:
					pts[k] = c + (pts[k] - c).normalized() * r if d > 0.01 else pts[k] + lado * r
		var liso := pts.duplicate()
		for k in range(1, n):
			liso[k] = pts[k] * 0.5 + (pts[k - 1] + pts[k + 1]) * 0.25
		pts = liso
	var acum := PackedFloat32Array()
	acum.resize(n + 1)
	for k in range(1, n + 1):
		acum[k] = acum[k - 1] + pts[k].distance_to(pts[k - 1])
	t["pts"] = pts
	t["acum"] = acum
	t["comp"] = acum[n]
	# grade: célula -> segmentos que passam a até (meia + borda + 8) m dela
	var folga: float = float(t["meia"]) + float(t["borda"]) + 8.0
	var grade := {}
	for k in n:
		var a := pts[k]
		var b := pts[k + 1]
		var x0 := int(floor((minf(a.x, b.x) - folga) / TRILHA_CELULA))
		var x1 := int(floor((maxf(a.x, b.x) + folga) / TRILHA_CELULA))
		var z0 := int(floor((minf(a.y, b.y) - folga) / TRILHA_CELULA))
		var z1 := int(floor((maxf(a.y, b.y) + folga) / TRILHA_CELULA))
		for cx in range(x0, x1 + 1):
			for cz in range(z0, z1 + 1):
				var ch := Vector2i(cx, cz)
				if not grade.has(ch):
					grade[ch] = PackedInt32Array()
				grade[ch].append(k)
	t["grade"] = grade


## Atalhos e ramais: trilhas estreitas de terra batida, sem calçamento nem postes.
## - Volta: entre a área e o ninho da mesma ilha, curvando para o lado contrário da trilha principal
##   (dois caminhos para o ninho, e o do meio fica entre eles).
## - Ramal: de cada região até um ponto no fundo da terra, longe das outras trilhas; a exploração
##   põe um objetivo no fim (exploracao.gd: pilar ou portal).
## Os colossos não usam trilhas (main.rota_do_ninho), então nada muda no caminho deles.
func _ramais(lagos: Array) -> void:
	ramais_fins.clear()
	var rs: Array = main.regioes
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:ramais" % _semente)
	var base := _trilhas.size()
	var novas: Array = []
	for terra in terras:
		var idx: Array = terra["regioes"]
		if idx.size() == 2:
			var a: Vector3 = rs[idx[0]]["centro"]
			var b: Vector3 = rs[idx[1]]["centro"]
			var principal = null
			for t in _trilhas:
				if Util.flat_dist(t["ate"], b) < 12.0:
					principal = t
			var sinal := -float(principal["sinal"]) if principal != null else 1.0
			var ida := (b - a).normalized()
			var lado := Vector3(-ida.z, 0, ida.x) * sinal
			novas.append({"de": a + ida * 4.0 + lado * 6.0, "ate": b - ida * 8.0 + lado * 6.0, "sinal": sinal, "curva": 0.2})
		for ri in idx:
			var c: Vector3 = rs[ri]["centro"]
			var raio: float = rs[ri]["raio"]
			var a0 := rng.randf() * TAU
			for k in 24:
				var ang := a0 + TAU * k / 24.0
				var dir := Vector3(cos(ang), 0, sin(ang))
				var fim := c + dir * rng.randf_range(80.0, 130.0)
				var meio := c.lerp(fim, 0.5)
				if dist_terra(fim, terra) > -28.0 or dist_terra(meio, terra) > -18.0:
					continue
				if Vector2(fim.x, fim.z).length() < 120.0 or Vector2(fim.x, fim.z).length() > main.MAPA_RAIO - 30.0:
					continue
				if vulcao != Vector3.ZERO and (Util.flat_dist(fim, vulcao) < 75.0 or Util.flat_dist(meio, vulcao) < 60.0):
					continue
				var livre := true
				for r2 in rs:
					if r2 != rs[ri] and Util.flat_dist(fim, r2["centro"]) < float(r2["raio"]) + 30.0:
						livre = false
				for t in _trilhas:
					for q in [fim, meio]:
						if proj_trilha(t, Vector2(q.x, q.z)).y < 40.0:
							livre = false
				for nv in novas:
					if Util.flat_dist(fim, nv["ate"]) < 60.0 or Util.flat_dist(meio, (nv["de"] as Vector3).lerp(nv["ate"], 0.5)) < 40.0:
						livre = false
				if not livre:
					continue
				novas.append({"de": c + dir * (raio * 0.45), "ate": fim, "sinal": 1.0 if rng.randf() < 0.5 else -1.0, "curva": 0.09, "fim": terra["id"]})
				break
	for i in novas.size():
		var nv: Dictionary = novas[i]
		var de: Vector3 = nv["de"]
		var ate: Vector3 = nv["ate"]
		var t := {"de": de, "ate": ate, "h_de": _sem_trilha(de), "h_ate": _sem_trilha(ate),
			"meia": main.LARGURA_TRILHA * 0.28 + 0.3, "borda": 3.5, "vila": false, "principal": false,
			"ramal": true, "sinal": nv["sinal"], "curva": nv["curva"], "indice": base + i}
		_curvar(t, base + i, lagos)
		_trilhas.append(t)
		if nv.has("fim"):
			ramais_fins.append({"terra": nv["fim"], "pos": ate})


## Largura da trilha de cada lado (fração da normal: x = esquerda, y = direita) a `andado` metros:
## alarga e estreita devagar e cada beira por conta própria (de 0,5 a 1,5), para não parecer régua.
static func largura_lados(t: Dictionary, andado: float) -> Vector2:
	var k := float(t.get("indice", 0))
	var e := 1.0 + 0.3 * sin(andado * 0.037 + k * 1.7) + 0.12 * sin(andado * 0.11 + k * 4.1) + 0.06 * sin(andado * 0.29 + k)
	var d := 1.0 + 0.3 * sin(andado * 0.043 + k * 2.9 + 1.0) + 0.12 * sin(andado * 0.097 + k * 0.7) + 0.06 * sin(andado * 0.31 + k * 2.0)
	return Vector2(e, d)


## Quanto a trilha está "viva" a `andado` metros (1 = batida; perto de 0,35 = quase sumindo no mato).
## Nos atalhos o caminho some e volta mais vezes; nas estradas só de leve.
static func trilha_viva(t: Dictionary, andado: float) -> float:
	var k := float(t.get("indice", 0))
	var g := 0.6 * sin(andado * 0.023 + k * 5.0) + 0.4 * sin(andado * 0.071 + k * 1.3)
	var corte := 0.45 if t.get("ramal", false) else 0.75
	return lerpf(1.0, 0.35 if t.get("ramal", false) else 0.6, smoothstep(corte, corte + 0.25, g))


## Pontas da trilha: 0 no fim (já virou chão), 1 daí a PONTA metros. O começo na vila é calçado e não some.
const PONTA := 16.0


static func trilha_ponta(t: Dictionary, andado: float) -> float:
	var ate_fim := float(t["comp"]) - andado
	var d := ate_fim if t["vila"] else minf(andado, ate_fim)
	return clampf(d / minf(PONTA, float(t["comp"]) * 0.3), 0.0, 1.0)


## Ponto da trilha mais perto de `q`: Vector3(u = fração andada, s = distância, metros andados).
## s = INF se a trilha não passa perto (fora da grade).
func proj_trilha(t: Dictionary, q: Vector2) -> Vector3:
	var ch := Vector2i(int(floor(q.x / TRILHA_CELULA)), int(floor(q.y / TRILHA_CELULA)))
	var grade: Dictionary = t["grade"]
	if not grade.has(ch):
		return Vector3(0.0, INF, 0.0)
	var pts: PackedVector2Array = t["pts"]
	var acum: PackedFloat32Array = t["acum"]
	var melhor := Vector3(0.0, INF, 0.0)
	for k in grade[ch]:
		var a := pts[k]
		var ab := pts[k + 1] - a
		var w := clampf((q - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		var s := q.distance_to(a + ab * w)
		if s < melhor.y:
			var andado := acum[k] + (acum[k + 1] - acum[k]) * w
			melhor = Vector3(andado / maxf(float(t["comp"]), 0.001), s, andado)
	return melhor


## As trilhas que passam perto de `q`, na ordem de _trilhas (das outras, proj_trilha só diz INF).
func trilhas_perto(q: Vector2) -> Array:
	return _trilhas_perto.get(Vector2i(floori(q.x / TRILHA_CELULA), floori(q.y / TRILHA_CELULA)), NENHUMA)


## Distância até a trilha mais perto (INF se nenhuma passa a menos de ~20 m).
func dist_trilhas(q: Vector2) -> float:
	var m := INF
	for t in trilhas_perto(q):
		m = minf(m, proj_trilha(t, q).y)
	return m


## Posição (xz, y = 0) e direção da trilha a `d` metros do começo.
func ponto_trilha(t: Dictionary, d: float) -> Array:
	var pts: PackedVector2Array = t["pts"]
	var acum: PackedFloat32Array = t["acum"]
	d = clampf(d, 0.0, float(t["comp"]))
	var k := clampi(int(d / TRILHA_PASSO), 0, pts.size() - 2)
	while k > 0 and acum[k] > d:
		k -= 1
	while k < pts.size() - 2 and acum[k + 1] < d:
		k += 1
	var w := (d - acum[k]) / maxf(acum[k + 1] - acum[k], 0.0001)
	var p := pts[k].lerp(pts[k + 1], w)
	# direção suavizada pelos vizinhos (curva sem quinas na malha)
	var ka := maxi(k - 1, 0)
	var kb := mini(k + 2, pts.size() - 1)
	var f := (pts[kb] - pts[ka]).normalized()
	return [Vector3(p.x, 0.0, p.y), Vector3(f.x, 0.0, f.y)]


## Altura da trilha em cada ponto: o chão natural alisado ao longo do caminho (a trilha acompanha
## o relevo em vez de cortar reto entre as pontas, que fazia aterros e valas dos lados).
func _perfil_natural(t: Dictionary) -> void:
	var pts: PackedVector2Array = t["pts"]
	var n := pts.size()
	var h := PackedFloat32Array()
	h.resize(n)
	for k in n:
		h[k] = _sem_trilha(Vector3(pts[k].x, 0, pts[k].y))
	for volta in 3:
		var liso := h.duplicate()
		for k in n:
			var soma := 0.0
			var q := 0
			for j in range(maxi(0, k - 4), mini(n, k + 5)):
				soma += h[j]
				q += 1
			liso[k] = soma / q
		h = liso
	# as pontas encostam no chão das regiões
	h[0] = float(t["h_de"])
	h[n - 1] = float(t["h_ate"])
	t["alt"] = h


## Altura da trilha a uma fração `u` do caminho.
func _perfil(t: Dictionary, u: float, comp: float) -> float:
	var h0: float = t["h_de"]
	var hn := h0
	if t.has("alt"):
		var alt: PackedFloat32Array = t["alt"]
		var x := u * (alt.size() - 1)
		var k := clampi(int(x), 0, alt.size() - 2)
		hn = lerpf(alt[k], alt[k + 1], x - k)
	else:
		hn = lerpf(h0, float(t["h_ate"]), smoothstep(0.0, 1.0, u))
	if not t["vila"]:
		return hn
	# da vila: segue no alto e depois desce (o raio do ponto é o do início mais o andado)
	var r: float = Vector2(t["de"].x, t["de"].z).length() + u * comp
	var de_r := PASSARELA_ATE if t["principal"] else RAMPA_DE
	var ate_r := PASSARELA_DESCE if t["principal"] else RAMPA_ATE
	return lerpf(h0, hn, smoothstep(de_r, ate_r, r))


## A trilha atravessa o mar (tem vau)? Guardado na própria trilha.
func _cruza_mar(t: Dictionary) -> bool:
	if not t.has("cruza_mar"):
		var sim := false
		var comp: float = t["comp"]
		var d := 4.0
		while d < comp - 4.0:
			var q: Vector3 = ponto_trilha(t, d)[0]
			if dist_costa(q) > 2.0:
				sim = true
				break
			d += 3.0
		t["cruza_mar"] = sim
	return t["cruza_mar"]


func _final(p: Vector3) -> float:
	var h := _sem_lagos(p)
	# ilhotas: um morrote baixo, sempre acima da água
	for il in ilhotas:
		var c: Vector3 = il["centro"]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		var r: float = il["raio"]
		if d < r + 30.0:
			var alvo := MAR_NIVEL + 3.5 + 4.0 * (1.0 - smoothstep(0.0, r, d)) + 1.5 * _morros.get_noise_2d(p.x, p.z)
			h = lerpf(h, alvo, 1.0 - smoothstep(r * 0.6, r + 24.0, d))
	var dc := dist_costa(p) if not terras.is_empty() else -INF
	var km := smoothstep(-8.0, 4.0, dc) if not terras.is_empty() else 0.0
	if _celula >= 0:
		cache_mar[_celula] = km
	# praia: o chão desce em rampa suave até a água (só abaixa, nunca levanta)
	var pr := praia(p, dc)
	if pr > 0.0 and dc < 6.0:
		var hb := MAR_NIVEL + 0.5 + maxf(-dc, 0.0) * 0.17
		var wb := pr * (1.0 - smoothstep(PRAIA_LARGURA - 10.0, PRAIA_LARGURA, -dc))
		h = lerpf(h, minf(h, hb), wb)
		if _celula >= 0:
			cache_praia[_celula] = pr * (1.0 - smoothstep(PRAIA_LARGURA - 14.0, PRAIA_LARGURA - 4.0, -dc)) * (1.0 - smoothstep(-0.5, 3.0, dc))
	if dc > -45.0 and dc < 6.0 and not _trilhas.is_empty():
		# vau: onde a trilha chega na água, o chão desce numa rampa de ~17° (antes era um barranco de 55°
		# onde o personagem escorregava e não conseguia voltar). Só abaixa: corta a rampa no barranco.
		var qv := Vector2(p.x, p.z)
		var hr := MAR_NIVEL + 0.4 + maxf(-dc, 0.0) * 0.3
		for t in trilhas_perto(qv):
			if not _cruza_mar(t):
				continue
			var sv := proj_trilha(t, qv).y
			if sv > main.LARGURA_TRILHA + 8.0:
				continue
			var wv := 1.0 - smoothstep(main.LARGURA_TRILHA + 1.0, main.LARGURA_TRILHA + 8.0, sv)
			h = lerpf(h, minf(h, hr), wv)
	if km > 0.0:
		# fundo do mar; no caminho dos colossos, um vau mais raso e com subida suave
		var fundo := MAR_FUNDO
		if pr > 0.0:
			# na praia o fundo também desce devagar (água rasa e clara)
			fundo = lerpf(fundo, maxf(MAR_FUNDO, MAR_NIVEL - 0.7 - maxf(dc, 0.0) * 0.32), pr)
		var q := Vector2(p.x, p.z)
		for t in trilhas_perto(q):
			var s := proj_trilha(t, q).y
			if s > main.LARGURA_TRILHA + 7.0:
				continue
			fundo = lerpf(fundo, MAR_NIVEL - 1.6, 1.0 - smoothstep(main.LARGURA_TRILHA, main.LARGURA_TRILHA + 7.0, s))
		h = lerpf(h, minf(h, fundo), km)
	for l in _lagos:
		var c: Vector3 = l[0]
		var d := Vector2(p.x - c.x, p.z - c.z).length()
		var raio: float = l[1]
		if d > raio + 7.0:
			continue
		var nivel: float = l[2]
		h = lerpf(h, nivel, 1.0 - smoothstep(raio + 1.0, raio + 7.0, d))
		if d < raio + 0.6:
			# a margem entra e sai (enseadas e pontas de até 2,2 m, só para dentro): o lago não é um círculo
			var ang := atan2(p.z - l[0].z, p.x - l[0].x)
			var fase: float = l[0].x * 0.13 + l[0].z * 0.07
			var onda := 0.5 + 0.3 * sin(ang * 2.0 + fase) + 0.2 * sin(ang * 5.0 - fase * 2.0)
			var beira := raio + 0.6 - minf(2.2, raio * 0.22) * onda
			h = nivel - 1.1 * (1.0 - smoothstep(beira - 2.6, beira, d))
	return h
