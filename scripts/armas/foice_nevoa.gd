## Foice da Névoa (sombra): ceifador de cabo longo. O que é só dela é PUXAR: o corte é um fio fino e comprido que se fecha
## para dentro, a névoa escorre dele e volta para os pés de quem ceifou; o ataque pesado derruba uma fila de lâminas de foice
## e o carregado abre um eclipse no chão, com uma roda delas que se fecha.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const VISUAL := {"puxa": ["borda", 0.38], "corte": {"pontas": "onda", "dentes": 1.6, "grosso": 0.5, "fundo": 0.75, "corpo": 1.05, "brilho": 0.7,
	"some": 0.45, "cresce": -0.4, "cai": 0.35, "riscos": Vector2(1.7, 0.09), "lambe": 0.12}}
const SEM_CORTE := ["foice_guilhotina_forte"]
## A névoa da lâmina: quase preta, com um resto de roxo.
const NEVOA := Color(0.13, 0.09, 0.2)


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a foice em pé à frente do corpo, a mão esquerda no alto do cabo. Para cortar ela corre para o fim do cabo, e a
	# foice ganha o alcance todo.
	var gf := _com(g["gl"], {"m": [-44.0, -36.0, 0.36], "a": [14.0, 56.0], "cabo": 0.42, "tg": -26.0, "qg": -12.0})
	# ceifada baixa da direita: o corpo agacha e gira junto, como quem corta trigo
	mov.call("foice_ceifa", {"acerto": 0.2, "prox": 0.41, "volta": 0.4, "dur": 0.85, "rastro": [0.12, 0.3]}, [
		[0.0, gf],
		[0.05, {"tg": -48.0, "m": [-80.0, -24.0, 0.42], "a": [-70.0, 60.0], "cabo": 0.1, "solta": 1.0, "e": [-0.05, -0.16, 0.34]}],
		[0.11, {"q": [-0.06, -0.15, -0.06], "qg": -38.0, "tg": -74.0, "ti": 12.0, "tl": -8.0, "cg": 14.0, "m": [-118.0, -14.0, 0.46], "a": [-168.0, 10.0], "cabo": -0.34, "solta": 0.0,
			"pe": [0.06, 0.18, 0.04, 0.0], "pd": [-0.1, -0.2, 0.0, -48.0]}],
		[0.15, {"tg": -34.0, "qg": -4.0, "ti": 20.0, "m": [-78.0, -30.0, 0.54], "a": [-110.0, -8.0]}],
		[0.2, {"q": [0.04, -0.3, 0.08], "qg": 28.0, "tg": 20.0, "ti": 28.0, "tl": 5.0, "m": [-10.0, -42.0, 0.6], "a": [-4.0, -17.0], "pe": [0.08, 0.3, 0.0, 10.0], "pd": [-0.1, -0.26, 0.07, -20.0]}],
		[0.27, {"tg": 62.0, "qg": 44.0, "m": [44.0, -28.0, 0.54], "a": [80.0, -1.0]}],
		[0.35, {"q": [0.08, -0.26, 0.05], "qg": 52.0, "tg": 82.0, "ti": 18.0, "tl": 9.0, "cg": -12.0, "m": [68.0, -18.0, 0.44], "a": [136.0, 10.0], "cabo": -0.3, "pd": [-0.1, -0.24, 0.12, 10.0]}],
		[0.42, {"tg": 80.0, "a": [146.0, 14.0]}],
		[0.85, gf]])
	# de volta por cima: sai de trás da esquerda, passa na altura do pescoço com o corpo se erguendo e o pé trocado
	mov.call("foice_volta", {"acerto": 0.2, "prox": 0.41, "volta": 0.4, "dur": 0.85, "rastro": [0.12, 0.3]}, [
		[0.0, _com(gf, {"q": [0.08, -0.26, 0.05], "qg": 50.0, "tg": 80.0, "ti": 16.0, "tl": 9.0, "cg": -12.0, "m": [68.0, -18.0, 0.44], "a": [146.0, 14.0], "cabo": -0.3,
			"pe": [0.08, 0.28, 0.0, 14.0], "pd": [-0.1, -0.24, 0.1, 8.0]})],
		[0.1, {"q": [0.1, -0.28, -0.02], "qg": 54.0, "tg": 88.0, "ti": 14.0, "tl": 11.0, "m": [84.0, -18.0, 0.44], "a": [168.0, 2.0], "pe": [0.1, 0.2, 0.0, 36.0], "pd": [-0.1, -0.12, 0.07, -2.0]}],
		[0.15, {"qg": 14.0, "tg": 44.0, "ti": 10.0, "m": [44.0, -12.0, 0.54], "a": [104.0, 6.0]}],
		[0.2, {"q": [-0.02, -0.12, 0.09], "qg": -20.0, "tg": -8.0, "ti": 4.0, "tl": -4.0, "m": [-12.0, 0.0, 0.6], "a": [-2.0, 4.0], "pd": [-0.1, 0.26, 0.0, -8.0], "pe": [0.1, -0.2, 0.06, 26.0]}],
		[0.27, {"qg": -36.0, "tg": -50.0, "ti": -4.0, "m": [-62.0, 14.0, 0.56], "a": [-76.0, 11.0]}],
		[0.36, {"q": [-0.07, -0.04, 0.02], "qg": -42.0, "tg": -72.0, "ti": -9.0, "tl": -9.0, "cg": 12.0, "m": [-86.0, 30.0, 0.48], "a": [-124.0, 34.0]}],
		[0.42, {"a": [-130.0, 40.0]}],
		[0.85, gf]])
	# a volta inteira: o corpo pega carona no peso da lâmina, solto, com o braço esquerdo aberto para equilibrar
	mov.call("foice_giro", {"acerto": 0.28, "prox": 0.54, "volta": 0.52, "dur": 1.05, "rastro": [0.13, 0.38]}, [
		[0.0, _com(gf, {"q": [-0.07, -0.04, 0.02], "qg": -42.0, "tg": -72.0, "ti": -9.0, "tl": -9.0, "cg": 12.0, "m": [-86.0, 30.0, 0.48], "a": [-130.0, 40.0], "cabo": -0.3,
			"pd": [-0.1, 0.22, 0.0, -8.0], "pe": [0.1, -0.18, 0.05, 26.0]})],
		[0.11, {"q": [-0.05, -0.2, -0.03], "qg": -48.0, "tg": -84.0, "ti": 8.0, "tl": -4.0, "m": [-106.0, -4.0, 0.52], "a": [-146.0, 2.0], "solta": 1.0, "e": [0.06, -0.12, 0.36], "giro": 0.0, "salto": 0.0,
			"pe": [-0.04, 0.1, 0.0, 10.0], "pd": [-0.08, -0.06, 0.05, -40.0]}],
		[0.28, {"giro": 215.0, "q": [0.0, -0.24, 0.03], "qg": -6.0, "tg": -12.0, "ti": 12.0, "tl": -6.0, "cg": 24.0, "m": [-76.0, -4.0, 0.68], "a": [-84.0, -3.0], "e": [0.44, 0.04, -0.06], "salto": 0.05,
			"pe": [-0.08, 0.05, 0.05, 0.0], "pd": [-0.06, -0.04, 0.1, -20.0]}],
		[0.4, {"giro": 345.0, "tg": 0.0, "salto": 0.0, "m": [-52.0, -8.0, 0.66], "a": [-54.0, -4.0]}],
		[0.47, {"giro": 360.0, "q": [0.04, -0.22, 0.05], "qg": 16.0, "tg": 28.0, "cg": 0.0, "tl": 4.0, "m": [-14.0, -16.0, 0.58], "a": [4.0, -4.0], "e": [0.34, -0.1, -0.04], "pe": [0.1, 0.24, 0.0, 12.0], "pd": [-0.1, -0.24, 0.07, -16.0]}],
		[0.54, {"tg": 42.0, "m": [12.0, -20.0, 0.52], "a": [42.0, 2.0]}],
		[1.05, _com(gf, {"giro": 360.0})]])
	for forte in [false, true]:
		# pesado: a foice sobe por cima da cabeça com a lâmina pendurada à frente; cai longe, engancha e o corpo todo a puxa
		var quadros := [
			[0.0, gf],
			[0.1, {"q": [0.0, -0.12, 0.0], "tg": -22.0, "ti": 10.0, "m": [-58.0, -2.0, 0.38], "a": [8.0, 70.0]}],
			[0.2, {"q": [0.0, -0.05, -0.04], "qg": -14.0, "tg": -22.0, "ti": -4.0, "m": [-76.0, 44.0, 0.42], "a": [10.0, 58.0]}],
			[0.32, {"q": [0.0, 0.02, -0.12], "qg": -18.0, "tg": -26.0, "ti": -18.0, "ci": 6.0, "m": [-98.0, 66.0, 0.46], "a": [12.0, 24.0], "cabo": 0.4, "salto": 0.0, "giro": 0.0,
				"pe": [0.07, 0.18, 0.05, 4.0], "pd": [-0.11, -0.26, 0.0, -42.0]}]]
		if not forte:
			quadros.append_array([
				[0.42, {"q": [0.0, 0.0, 0.04], "ti": 4.0, "tg": -14.0, "m": [-52.0, 48.0, 0.48], "a": [6.0, 20.0], "salto": 0.06, "pe": [0.09, 0.34, 0.18, 6.0]}],
				[0.5, {"q": [0.0, -0.34, 0.16], "qi": 14.0, "qg": -4.0, "tg": -8.0, "ti": 38.0, "ci": 10.0, "m": [-30.0, -20.0, 0.44], "a": [0.0, -8.0], "cabo": 0.36, "salto": 0.0, "pe": [0.1, 0.44, 0.0, 8.0], "pd": [-0.12, -0.34, 0.1, -14.0]}],
				[0.55, {"q": [0.0, -0.37, 0.15], "ti": 44.0, "m": [-30.0, -25.0, 0.44], "a": [0.0, -11.0]}],
				# o puxão: o peso vai para o pé de trás e o cabo vem para o quadril
				[0.7, {"q": [0.0, -0.4, 0.13], "ti": 46.0, "m": [-32.0, -27.0, 0.43]}],
				[0.86, {"q": [-0.04, -0.3, -0.18], "qi": 0.0, "qg": -24.0, "tg": -44.0, "ti": 2.0, "tl": -4.0, "ci": 12.0, "m": [-112.0, -42.0, 0.4], "a": [4.0, -9.0], "cabo": 0.42, "pd": [-0.12, -0.34, 0.0, -36.0]}],
				[1.0, {"q": [-0.04, -0.27, -0.17], "tg": -42.0, "ti": 5.0, "a": [6.0, -7.0]}],
				[1.55, gf]])
			mov.call("foice_guilhotina", {"acerto": 0.5, "segura": 0.32, "prox": 1.05, "volta": 1.0, "dur": 1.55, "anda": 0.0, "eixo": Vector3(1, 0, 0)}, quadros)
		else:
			quadros.append_array([
				[0.38, {"giro": 60.0, "q": [0.0, -0.06, 0.0], "ti": 0.0, "tg": -26.0, "m": [-70.0, 34.0, 0.46], "a": [-30.0, 14.0], "salto": 0.1, "pe": [-0.04, 0.08, 0.1, 0.0], "pd": [-0.04, -0.06, 0.12, -10.0]}],
				[0.47, {"giro": 290.0, "tg": -14.0, "ti": -8.0, "q": [0.0, 0.0, 0.0], "m": [-70.0, 58.0, 0.47], "a": [2.0, 46.0], "salto": 0.42}],
				[0.56, {"giro": 360.0, "q": [0.0, -0.46, 0.1], "qi": 18.0, "qg": -4.0, "tg": -8.0, "ti": 44.0, "ci": 14.0, "m": [-28.0, -24.0, 0.42], "a": [0.0, -7.0], "cabo": 0.34, "salto": 0.0,
					"pe": [0.12, 0.36, 0.0, 10.0], "pd": [-0.13, -0.34, 0.12, -12.0]}],
				[0.62, {"q": [0.0, -0.5, 0.1], "ti": 52.0, "m": [-28.0, -32.0, 0.41], "a": [0.0, -11.0]}],
				[0.96, {"q": [0.0, -0.46, 0.08], "ti": 46.0, "ci": -6.0}],
				[1.55, _com(gf, {"giro": 360.0})]])
			mov.call("foice_guilhotina_forte", {"acerto": 0.56, "segura": 0.32, "prox": 1.02, "volta": 0.96, "dur": 1.55, "anda": 0.0, "eixo": Vector3(1, 0, 0)}, quadros)


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"foice_ceifa":
			_puxada(g)
		"foice_volta":
			_escorre(g)
		"foice_giro":
			_vortice(g)
		"foice_guilhotina":
			_guilhotina(g)
		_:
			_eclipse(g)


## Ceifada: a névoa rente ao chão, do outro lado de quem levou o golpe, corre de volta para os pés de quem ceifou.
static func _puxada(g) -> void:
	var fios: Array = []
	for i in 5:
		fios.append(_para_dentro(g, lerpf(-1.5, 0.35, i / 4.0), g.alcance * (0.96 if i % 2 == 0 else 0.8), 0.8, 1.35, 0.12))
	K.linhas(g.raiz, g.pe, fios, _fumo(g.pal), {"largo": 0.19, "brilho": 0.0, "corpo": 0.85, "risca": 0.32, "rabo": 0.7, "segura": 0.0, "some": 0.16, "afina": 0.5, "ondula": 0.05, "intervalo": 0.012})
	M.poeira(g.raiz, g.pe + g.frente * 0.3, g.alcance * 0.8, g.pal, {"qtd": 9, "de": g.alcance * 0.78, "anda": -g.alcance * 0.5, "arco": 1.15, "rumo": g.frente, "cor": NEVOA, "alfa": 0.5,
			"tam": 1.1, "sobe": 0.15, "dura": 0.55, "calor": 0.4})


## Volta pelo pescoço: o corte fica no alto e um véu de névoa escorre dele, descendo para dentro.
static func _escorre(g) -> void:
	_veu(g.raiz, g.pe, g.frente, g.alcance * 0.86, -1.95, 1.6, 1.4, g.pal)
	M.poeira(g.raiz, g.pe + g.frente * 0.3, g.alcance * 0.6, g.pal, {"qtd": 8, "de": g.alcance * 0.62, "anda": -0.7, "arco": 1.2, "rumo": g.frente, "cor": NEVOA, "alfa": 0.5, "tam": 0.95,
			"sobe": 0.1, "dura": 0.6, "calor": 0.4, "atraso": 0.08})


## Volta inteira: três braços de névoa entram rodando atrás da foice e somem debaixo do corpo.
static func _vortice(g) -> void:
	var fios: Array = []
	for i in 6:
		fios.append(_para_dentro(g, TAU * i / 6.0, g.alcance * (0.98 if i % 2 == 0 else 0.8), 0.7, 1.7, 0.16))
	K.linhas(g.raiz, g.pe, fios, _fumo(g.pal), {"largo": 0.2, "brilho": 0.0, "corpo": 0.85, "risca": 0.34, "rabo": 0.7, "segura": 0.0, "some": 0.18, "afina": 0.55, "ondula": 0.05})
	M.poeira(g.raiz, g.pe, g.alcance * 0.8, g.pal, {"qtd": 14, "de": g.alcance * 0.85, "anda": -g.alcance * 0.5, "cor": NEVOA, "alfa": 0.6, "tam": 1.15, "sobe": 0.15, "dura": 0.55, "calor": 0.4})


## Pesado: lâminas de foice caem do alto em fila, a última a maior, cravam de ponta e o puxão arrasta todas para perto.
static func _guilhotina(g) -> void:
	var n := 5
	var l: Array = []
	for i in n:
		var k := float(i) / (n - 1)
		var tam := lerpf(0.95, 1.9, k * k * 0.6 + k * 0.4)
		var q: Vector3 = g.adiante(lerpf(1.95, g.alcance - 0.05, k))
		var quando := 0.03 * i
		# cada uma vira um pouco para um lado: de qualquer direção se vê a curva de alguma delas
		var lado := -1.0 if i % 2 == 0 else 1.0
		if i == n - 1:
			lado *= 0.6
		var olha: Vector3 = (-g.frente).rotated(CIMA, lado * 0.62)
		l.append({"pos": q, "olha": olha, "tam": tam, "atraso": quando, "vem": 3.4 + tam, "entra": 0.085, "arrasta": -g.frente * lerpf(0.35, 1.0, k), "tomba": 0.34 * lado})
		M.fenda(g.raiz, q + g.frente * 0.2, q - g.frente * 0.95, 0.42 + 0.22 * k, g.pal, {"atraso": quando + 0.07, "abre": 0.3, "vida": 1.6, "abertura": 0.6, "brilho": 0.5, "cor_miolo": g.pal["energia"]})
	Laminas.soltar(g.raiz, l, g.pal, {"puxa_em": 0.23, "puxa_dura": 0.18, "some_em": 0.44, "some": 0.36})
	M.clarao(g.raiz, g.adiante(g.alcance * 0.55), 0.8, g.pal, M._com(G.CHAO, {"raio2": g.alcance * 0.5, "rumo": g.frente, "escurece": 0.6, "tinge": 0.4, "dura": 0.7, "luz": 1.2, "cor_miolo": g.pal["energia"]}))
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	var fim: Vector3 = g.adiante(g.alcance - 0.05)
	C.depois(raiz, 0.03 * (n - 1) + 0.085, func() -> void:
		M.poeira(raiz, fim, 1.0, pal, {"qtd": 9, "cor": NEVOA, "alfa": 0.6, "tam": 0.9, "dura": 0.7, "sobe": 0.5})
		M.estilhacos(raiz, fim, 0.7, pal, {"qtd": 9, "tam": 0.12, "vel": 4.0}))


## Carregado: um eclipse abre no chão em volta e uma roda de lâminas sobe da beira dele, gira e se fecha.
static func _eclipse(g) -> void:
	var r: float = g.alcance
	_disco(g.raiz, g.pe, r, g.pal, atan2(g.frente.x, g.frente.z))
	var n := 9
	var l: Array = []
	for i in n:
		var d: Vector3 = g.frente.rotated(CIMA, TAU * (i + 0.5) / n)
		l.append({"pos": g.no_chao(g.pe + d * r * 0.8), "olha": -d, "tam": 1.55, "atraso": 0.03 + 0.012 * i, "entra": 0.13, "nasce": true})
	Laminas.soltar(g.raiz, l, g.pal, {"meio": g.pe, "fecha": 0.72, "volta": 0.9, "puxa_em": 0.2, "puxa_dura": 0.28, "some_em": 0.46, "some": 0.32})
	M.poeira(g.raiz, g.pe, r * 0.8, g.pal, {"qtd": 14, "de": r * 0.9, "anda": -r * 0.55, "cor": NEVOA, "alfa": 0.65, "tam": 1.2, "sobe": 0.3, "dura": 0.6, "calor": 0.5, "atraso": 0.2})
	M.impacto(g.raiz, g.cai(0.05), 1.0, g.pal, {"clarao": false, "petalas": false, "peso": 0.6, "lajes": false, "cratera": false, "faiscas": false, "poeira": {"cor": NEVOA, "alfa": 0.5}})


# ---------------------------------------------------------------- passiva

## Ceifa: uma lua de foice em pé, virada para quem olha, atravessa de cima a baixo quem está no fim.
static func _ceifa(e) -> void:
	var olho := _para_a_camera(e.main)
	# o plano do corte (XZ) fica em pé: a frente dele aponta para o chão e a normal para a câmera
	var y := (olho + CIMA * 0.35).normalized()
	var z := (Vector3.DOWN - y * Vector3.DOWN.dot(y)).normalized().rotated(y, 0.7 if randf() < 0.5 else -0.7)
	K.arco(e.main, Transform3D(Basis(y.cross(z), y, z), e.pos + CIMA * 1.05 - z * 1.0), 1.3, -1.2, 1.1, e.pal, {"tempo": 0.05, "segura": 0.05, "some": 0.24, "grosso": 0.55, "pontas": "agulha",
			"dentes": 0.8, "fundo": 0.3, "corpo": 1.1, "brilho": 0.9, "cresce": -0.25, "folhas": 1, "ordem": 0.9})
	M.poeira(e.main, e.pos, 0.6, e.pal, {"qtd": 4, "cor": NEVOA, "alfa": 0.5, "tam": 0.55, "dura": 0.5, "sobe": 0.6})


## Colheita: a névoa de quem caiu se solta em fios, voa em curva e entra em quem ceifou.
static func _colheita(e) -> void:
	var ate: Vector3 = (e.extra[0] if e.extra.size() > 0 and e.extra[0] is Vector3 else e.pos) as Vector3
	var alvo := _quem_esta_em(e.main, ate)
	var v: Vector3 = ate + CIMA * 1.1 - e.pos
	var lado := CIMA.cross(Vector3(v.x, 0, v.z)).normalized() if Vector2(v.x, v.z).length() > 0.1 else Vector3.RIGHT
	var fios: Array = []
	for i in 3:
		var de := lado * (0.25 * (i - 1)) + CIMA * (0.45 + 0.4 * i)
		var meio := v * 0.35 + CIMA * (1.5 + 0.35 * i) + lado * (0.9 * (i - 1) + 0.35)
		var p: Array = []
		for j in 15:
			var k := j / 14.0
			p.append(de.lerp(meio, k).lerp(meio.lerp(v, k), k))
		fios.append(p)
	var pal: Dictionary = e.pal
	var luz := M._com(pal, {"nucleo": (pal["energia"] as Color).lerp(pal["nucleo"], 0.6)})
	# a névoa escura vai na frente; por dentro dela, um fio só de luz
	K.linhas(e.main, e.pos, fios, _fumo(pal), {"largo": 0.17, "brilho": 0.0, "risca": 0.7, "rabo": 0.75, "segura": 0.0, "some": 0.14, "afina": 0.6, "ondula": 0.08, "intervalo": 0.04, "corpo": 0.9})
	K.linhas(e.main, e.pos, [fios[1]], luz, {"largo": 0.045, "brilho": 0.3, "risca": 0.58, "rabo": 0.45, "segura": 0.0,
			"some": 0.14, "afina": 0.5, "ondula": 0.08, "atraso": 0.05, "ordem": 0.7})
	var pai: Node = alvo if alvo != null else e.main
	var onde := ate + CIMA * 1.1
	C.depois(pai, 0.42, func() -> void:
		var o := (alvo.global_position + CIMA * 1.1) if alvo != null and is_instance_valid(alvo) else onde
		K.estrela(pai, Vector3.ZERO, 0.6, pal, {"dura": 0.22, "brilho": 0.7}).global_position = o
		K.linhas(pai, o - CIMA * 1.0, [K.helice(0.75, 0.3, 1.1, 0.9)], luz, {"largo": 0.06, "brilho": 0.2, "risca": 0.16, "rabo": 0.7, "some": 0.15, "segura": 0.0, "afina": 0.5, "fecha": 0.2}))


# ---------------------------------------------------------------- peças só desta arma

## Fio que sai de `raio` m no ângulo `a` (rad para a esquerda da frente), rente ao chão, e entra dobrando até `fim` m.
static func _para_dentro(g, a: float, raio: float, fim: float, dobra: float, alto: float) -> Array:
	var p: Array = []
	for j in 13:
		var k := j / 12.0
		var d: Vector3 = g.frente.rotated(CIMA, a + dobra * k)
		p.append(g.no_chao(g.pe + d * lerpf(raio, fim, k * k * 0.5 + k * 0.5)) - g.pe + CIMA * (alto + 0.16 * sin(k * PI)))
	return p


## A mesma paleta sem o miolo claro: a névoa é escura, só a lâmina tem fio de luz.
static func _fumo(pal: Dictionary) -> Dictionary:
	return M._com(pal, {"nucleo": (pal["energia"] as Color).lerp(pal["borda"], 0.25), "energia": (pal["energia"] as Color).lerp(pal["borda"], 0.7)})


## Direção deitada de quem é olhado para a câmera.
static func _para_a_camera(raiz: Node) -> Vector3:
	var cam := raiz.get_viewport().get_camera_3d()
	var v := cam.global_basis.z if cam != null else Vector3.BACK
	v.y = 0.0
	return v.normalized() if v.length() > 0.05 else Vector3.BACK


static func _quem_esta_em(raiz: Node, onde: Vector3) -> Node3D:
	var melhor: Node3D = null
	var perto := 1.2
	for q in raiz.get_tree().get_nodes_in_group("players"):
		if q is Node3D and (q as Node3D).global_position.distance_to(onde) < perto:
			perto = (q as Node3D).global_position.distance_to(onde)
			melhor = q
	return melhor


const VEU := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"
uniform float de_ang = -1.0;
uniform float ate_ang = 1.0;
uniform float dura = 0.1;
uniform float vida = 0.42;
uniform float raio = 3.0;
uniform float alto = 1.4;
uniform float semente = 0.0;
uniform vec3 cor_luz : source_color = vec3(0.4, 0.2, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.07, 0.03, 0.13);
varying float v_longe;
varying float v_passou;
void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	float a = mix(de_ang, ate_ang, UV.x);
	v_longe = a * raio;
	v_passou = t - UV.x * dura;
	// escorre do corte (UV.y 0) para baixo e para dentro, cada pedaco no seu passo
	float solta = 0.75 + 0.25 * sin(a * 3.7 + semente * 20.0) * sin(a * 6.1 + semente * 9.0);
	float cai = sai(v_passou / (vida * 0.8)) * solta * UV.y;
	float r = raio * (1.0 - 0.62 * cai) + 0.1 * sin(a * 9.0 + t * 7.0) * cai;
	VERTEX = vec3(cos(a) * r, 0.0, sin(a) * r);
	vec2 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y = chao_em(m, no.y) - no.y + alto * (1.0 - 0.92 * pow(cai, 1.5)) + 0.03;
}
void fragment() {
	float idade = clamp(v_passou / vida, 0.0, 1.0);
	float rolo = texture(ruidos, vec2(v_longe * 0.1 + semente, UV.y * 0.22 - t * 0.3)).b;
	float miudo = texture(ruidos, vec2(v_longe * 0.23 - semente, UV.y * 0.4 - t * 0.55 + semente)).b;
	float n = rolo * 0.65 + miudo * 0.35;
	float pontas = smoothstep(0.0, 0.3, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x));
	float cheio = (1.0 - UV.y) * 0.62 + 0.38 * pontas - idade * 0.75;
	float a = smoothstep(0.34, 0.82, cheio + n * 0.75) * pontas * smoothstep(0.0, 0.07, v_passou) * (1.0 - smoothstep(0.7, 1.0, idade));
	a *= 1.0 - smoothstep(0.75, 1.0, UV.y);
	vec3 cor = mix(cor_borda, cor_luz, 0.5 * smoothstep(0.4, 0.75, n) * (1.0 - UV.y));
	ALPHA = a * 0.82;
	ALBEDO = cor * ALPHA;
}"""
static var _sombra_veu: Shader


## Véu de névoa que escorre de um corte alto. Ângulos em rad para a direita de `rumo`, como em vfx_malhas.crescente.
static func _veu(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, de_ang: float, ate_ang: float, alto: float, pal: Dictionary) -> void:
	if not C.ok(raiz):
		return
	if _sombra_veu == null:
		_sombra_veu = Shader.new()
		_sombra_veu.code = VEU
	var m := ShaderMaterial.new()
	m.shader = _sombra_veu
	m.set_shader_parameter("t", 0.0)
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	m.set_shader_parameter("de_ang", de_ang)
	m.set_shader_parameter("ate_ang", ate_ang)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Veu", M._roda(), m, pos, -M._angulo(rumo))
	var r := raio * 1.05
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	M._relogio(mi, m, 0.1 + 0.42, {})


## Eclipse no chão: o disco de sombra abre inteiro, com o fio de luz e a coroa em volta, e vai embora como a lua: outro
## círculo entra por um lado e ele míngua até virar uma foice.
const DISCO := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"
uniform float raio = 4.0;
uniform float abre = 0.13;
uniform float segura = 0.3;
uniform float some = 0.42;
uniform float brilho = 1.0;
uniform float semente = 0.0;
uniform vec3 cor_miolo : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(0.4, 0.2, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.07, 0.03, 0.13);
const float FOLGA = 1.3;
void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x, 0.0, VERTEX.z) * raio * FOLGA;
	vec2 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y = chao_em(m, no.y) - no.y + 0.075;
}
void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * FOLGA;
	float r = length(p);
	float passo = fwidth(r);
	float volta = atan(p.y, p.x) / 6.28318;
	float cresce = sai(t / abre);
	float k = clamp((t - abre - segura) / some, 0.0, 1.0);
	// distancia ate a beira da sombra: o disco menos o circulo que entra
	float d = min(cresce - r, length(p - vec2(0.0, 2.12 * (1.0 - k * k))) - 1.08);
	float dentro = smoothstep(-passo, passo, d);
	float fio = exp(-pow(d / max(0.008, passo), 2.0));
	float halo = exp(-pow(d / 0.05, 2.0));
	float lingua = em_volta(vec2(volta * 6.0 + semente, r * 0.5 + t * 0.5), r, passo, vec2(6.0, 0.5)).g;
	float fora = max(-d, 0.0) / (0.1 + 0.16 * lingua);
	float coroa = (1.0 - dentro) * smoothstep(1.0, 0.0, fora) * smoothstep(0.2, 0.7, lingua + 0.35 * (1.0 - fora));
	float nevoa = em_volta(vec2(volta * 2.0 + r * 0.8 - t * 0.35, r * 0.7 - t * 0.5 + semente), r, passo, vec2(2.0, 1.2)).b;
	float vivo = (1.0 - smoothstep(0.86, 1.0, k)) * smoothstep(0.0, 0.03, t);
	vec3 cor = cor_borda * 0.8 + cor_luz * 0.42 * smoothstep(0.35, 0.9, nevoa) * smoothstep(0.0, 0.9, r);
	cor = mix(cor, mix(cor_borda, cor_luz, 0.75), clamp(coroa + halo * 0.8, 0.0, 1.0));
	cor = mix(cor, mix(cor_luz, cor_miolo, 0.55), fio * 0.85);
	float a = clamp(dentro * 0.9 + coroa * 0.7 + fio * 0.8, 0.0, 1.0) * vivo;
	ALBEDO = cor * (a + fio * brilho * 0.15 * vivo);
	ALPHA = a;
}"""
static var _sombra_disco: Shader


static func _disco(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, giro: float) -> void:
	if not C.ok(raiz):
		return
	if _sombra_disco == null:
		_sombra_disco = Shader.new()
		_sombra_disco.code = DISCO
	var m := ShaderMaterial.new()
	m.shader = _sombra_disco
	m.set_shader_parameter("t", 0.0)
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_miolo", pal["nucleo"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Eclipse", M._grade(Vector2(raio, raio)), m, pos, giro)
	var r := raio * 1.35
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	mi.sorting_offset = -5.0  # por baixo do aviso dos ataques no chão (-4, vfx_malhas.aviso)
	M._relogio(mi, m, 0.13 + 0.3 + 0.42, {})


## Lâminas de foice de sombra, uma malha só para todas. Caem do alto (ou nascem do chão), cravam, são puxadas e se
## desmancham em névoa. `lista`: "pos" (ponta, no chão), "olha" (para onde o gume se curva), "tam" (m), "atraso", "entra" (s),
## "vem" (m de altura de onde cai), "nasce" (true: sobe do chão), "arrasta" (m no puxão), "tomba" (rad para o lado).
## op: "puxa_em", "puxa_dura", "some_em", "some" (s); com "meio" elas rodam "volta" rad em volta dele e chegam a "fecha"
## (fração) da distância.
class Laminas extends Node3D:
	const ACESA := 3.3
	static var _forma: Mesh
	var lista: Array = []
	var op := {}
	var mm: MultiMesh
	var m: ShaderMaterial
	var _t := 0.0

	static func soltar(raiz: Node, l: Array, pal: Dictionary, opcoes: Dictionary) -> void:
		if not C.ok(raiz) or l.is_empty():
			return
		var no := Laminas.new()
		no.name = "LaminasDeSombra"
		no.lista = l
		no.op = opcoes
		no.m = M._mat("solto", pal, {"brilho": ACESA})
		M._por_materia(no.m, pal, {"materia": "sombra", "cor_a": Color(0.16, 0.085, 0.27)}, raiz, l[0]["pos"])
		no.m.set_shader_parameter("materia", 8)
		no.mm = MultiMesh.new()
		no.mm.transform_format = MultiMesh.TRANSFORM_3D
		no.mm.mesh = forma()
		no.mm.instance_count = l.size()
		raiz.add_child(no)
		no.global_transform = Transform3D(Basis.IDENTITY, l[0]["pos"])
		var mi := M._no_multi(no, no.mm, no.m, AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0))
		# quem cai do alto não faz sombra: ela apareceria longe, antes da lâmina
		if not C.baixa() and opcoes.has("meio"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		no._por()

	func _process(delta: float) -> void:
		_t += delta
		var some := clampf((_t - float(op["some_em"])) / float(op["some"]), 0.0, 1.0)
		m.set_shader_parameter("sumiu", some)
		m.set_shader_parameter("brilho", lerpf(ACESA, 0.5, minf(1.0, some * 4.0)))  # a beira que se desmancha não estoura
		if some >= 1.0:
			queue_free()
			return
		_por()

	func _por() -> void:
		var puxa := smoothstep(0.0, 1.0, clampf((_t - float(op["puxa_em"])) / float(op["puxa_dura"]), 0.0, 1.0))
		for i in lista.size():
			var l: Dictionary = lista[i]
			var k := clampf((_t - float(l["atraso"])) / float(l["entra"]), 0.0, 1.0)
			var pos: Vector3 = l["pos"]
			var olha: Vector3 = l["olha"]
			var tam: float = l["tam"]
			var tomba := 0.0  # para o lado do gume, no plano da lâmina
			if op.has("meio"):
				var meio: Vector3 = op["meio"]
				var v := (pos - meio) * lerpf(1.0, float(op["fecha"]), puxa)
				var gira := float(op["volta"]) * puxa
				pos = Vector3(meio.x, pos.y, meio.z) + Vector3(v.x, 0, v.z).rotated(Vector3.UP, gira)
				olha = olha.rotated(Vector3.UP, gira + 0.3 * puxa)
				tomba = lerpf(0.2, 1.4, puxa)
			else:
				pos += (l["arrasta"] as Vector3) * puxa
				tomba = 0.2 * puxa
			var x := olha.normalized()
			var b := Basis(x, Vector3.UP, x.cross(Vector3.UP)) * Basis(Vector3.BACK, -tomba)
			var peca: Transform3D
			if bool(l.get("nasce", false)):
				# de pé, com o talão no chão e a ponta para cima: sai passando um pouco do ponto e volta
				var s := maxf(0.001, 1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0))
				peca = Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(tam, tam * s, tam)), Vector3(-0.88, 1.12 * s, 0.0) * tam)
			else:
				pos.y += float(l["vem"]) * (1.0 - k * k) - 0.16 * tam
				peca = Transform3D(Basis(Vector3.RIGHT, float(l.get("tomba", 0.0))) * Basis.from_scale(Vector3(tam, tam * (1.0 + 0.35 * (1.0 - k)), tam)), Vector3.ZERO)
			if k <= 0.0:
				peca.basis = Basis.from_scale(Vector3.ONE * 0.0001)
			mm.set_instance_transform(i, Transform3D(b, pos - global_position) * peca)

	## Lâmina de altura ~1,2 em pé no plano XY: a ponta na origem, virada para baixo, e o gume (o lado de dentro) para +X.
	## Cor do vértice: R distância até o gume, que é onde ela acende.
	static func forma() -> Mesh:
		if _forma != null:
			return _forma
		var n := 18
		var aneis: Array = []
		var raio := Vector2(0.62, 1.0)
		var a0 := deg_to_rad(62.0)
		var a1 := deg_to_rad(198.0)
		var c := -Vector2(cos(a1) * raio.x, sin(a1) * raio.y)
		for i in n + 1:
			var k := float(i) / n
			var a := lerpf(a0, a1, k)
			var p := c + Vector2(cos(a) * raio.x, sin(a) * raio.y)
			var fora := Vector2(cos(a) * raio.y, sin(a) * raio.x).normalized()
			var w := 0.5 * sin(PI * pow(k * 0.93 + 0.07, 0.62))
			var g := w * 0.13 + 0.004
			var q := Vector3(p.x, p.y, 0.0)
			var f := Vector3(fora.x, fora.y, 0.0)
			aneis.append([[q + f * w * 0.4, 0.11], [q + f * w * 0.12 + Vector3(0, 0, g), 0.16 * w + 0.045], [q - f * w * 0.6, 0.0], [q + f * w * 0.12 - Vector3(0, 0, g), 0.16 * w + 0.045]])
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n:
			for j in 4:
				var q := [aneis[i][j], aneis[i][(j + 1) % 4], aneis[i + 1][(j + 1) % 4], aneis[i + 1][j]]
				for v in [0, 1, 2, 0, 2, 3]:
					st.set_color(Color(q[v][1], 0.5, (q[v][0] as Vector3).y, 0.3))
					st.set_normal(Vector3.BACK)
					st.add_vertex(q[v][0])
		_forma = st.commit()
		return _forma


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
