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
## A névoa é cinza-arroxeada e escura; o fio é branco frio, e é a única coisa que brilha.
const NEVOA := Color(0.13, 0.09, 0.2)
const FIO := Color(0.74, 0.78, 0.98)
## "chao" sem largura: quem pinta o chão é a névoa, no tamanho da área que fere.
const VISUAL := {"puxa": ["borda", 0.52], "satura": 0.56, "chao": {"raio2": 0.0}, "corte": {"pontas": "onda", "dentes": 1.3, "dentro": 0.5, "grosso": 0.6,
	"fundo": 0.85, "corpo": 0.85, "brilho": 0.2, "some": 0.28, "segura": 0.04, "cresce": -0.35, "cai": 0.15, "riscos": Vector2(0.22, 0.12),
	"cor_luz": Color(0.26, 0.21, 0.38), "cor_borda": Color(0.07, 0.05, 0.11), "cor_miolo": Color(0.62, 0.65, 0.86)}}
## "raio" é a beira da área que fere; "ritmo" abaixo de 1 atrasa o desenho para a cabeça do corte andar com a lâmina.
const CORTES := {
	"foice_ceifa": {"raio": 3.45, "ritmo": 0.42, "segura": 0.04, "cai": 0.3},
	"foice_volta": {"raio": 3.4, "ritmo": 0.42, "segura": 0.04},
	"foice_giro": {"raio": 2.95, "ritmo": 0.53, "segura": 0.02, "some": 0.2},
	"foice_guilhotina": {"raio": 2.5, "ritmo": 0.72, "segura": 0.03, "some": 0.26},
}
const SEM_CORTE := ["foice_guilhotina_forte"]


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a foice em pé à frente do corpo, a mão esquerda no alto do cabo. Para cortar ela corre para o fim do cabo, e a
	# foice ganha o alcance todo.
	var gf := _com(g["gl"], {"m": [-44.0, -36.0, 0.36], "a": [14.0, 56.0], "cabo": 0.42, "tg": -26.0, "qg": -12.0})
	# onde a arma está de verdade na guarda parada: quem começa por aqui sai pelo lado direito, sem cruzar o pescoço
	var em_pe := {"a": [-55.0, 78.0], "cabo": 0.26}
	# Depois do "prox" a foice roda meia-volta na mão (r) e a esquerda sobe: a volta à guarda passa pela frente do rosto, e o
	# golpe seguinte já começa com a lâmina virada para o lado dele.
	# ceifada baixa da direita: o corpo agacha e gira junto, como quem corta trigo
	mov.call("foice_ceifa", {"acerto": 0.2, "prox": 0.41, "volta": 0.4, "dur": 0.85, "rastro": [0.12, 0.3], "eixo": Vector3(0, 1, 0)}, [
		[0.0, _com(_com(gf, em_pe), {"r": -49.0})],
		[0.05, {"tg": -48.0, "m": [-54.0, -4.0, 0.47], "a": [-98.0, 58.0], "r": -11.0, "cabo": 0.1, "solta": 1.0, "e": [-0.01, -0.25, 0.39]}],
		[0.11, {"q": [-0.06, -0.15, -0.06], "qg": -38.0, "tg": -70.0, "ti": 12.0, "tl": -8.0, "cg": 14.0, "m": [-67.0, -8.0, 0.51], "a": [-140.0, 18.0], "r": 0.0, "cabo": -0.23, "solta": 0.0,
			"pe": [0.06, 0.18, 0.04, 0.0], "pd": [-0.1, -0.2, 0.0, -48.0]}],
		[0.15, {"tg": -34.0, "qg": -4.0, "ti": 20.0, "m": [-48.0, -15.0, 0.6], "a": [-87.0, 5.0], "cabo": -0.3}],
		[0.2, {"q": [0.04, -0.3, 0.08], "qg": 28.0, "tg": 20.0, "ti": 28.0, "tl": 5.0, "m": [-5.0, -28.0, 0.66], "a": [-15.0, -18.0], "cabo": -0.27, "pe": [0.08, 0.3, 0.0, 10.0], "pd": [-0.1, -0.26, 0.07, -20.0]}],
		[0.27, {"tg": 62.0, "qg": 44.0, "m": [38.0, -16.0, 0.67], "a": [58.0, 3.0], "cabo": -0.21}],
		[0.35, {"q": [0.08, -0.26, 0.05], "qg": 52.0, "tg": 82.0, "ti": 18.0, "tl": 9.0, "cg": -12.0, "m": [62.0, -19.0, 0.54], "a": [109.0, 21.0], "r": 0.0, "cabo": -0.26, "pd": [-0.1, -0.24, 0.12, 10.0]}],
		[0.42, {"tg": 80.0, "m": [85.0, -21.0, 0.53], "a": [113.0, 1.0], "cabo": -0.32, "solta": 0.0}],
		[0.5, {"r": 170.0, "solta": 1.0, "cabo": 0.26, "e": [0.12, -0.3, 0.3]}],
		[0.85, gf]])
	# de volta por cima: sai de trás da esquerda, passa na altura do pescoço com o corpo se erguendo e o pé trocado
	mov.call("foice_volta", {"acerto": 0.2, "prox": 0.41, "volta": 0.4, "dur": 0.85, "rastro": [0.12, 0.3], "eixo": Vector3(0, -1, 0)}, [
		[0.0, _com(gf, {"q": [0.08, -0.26, 0.05], "qg": 50.0, "tg": 80.0, "ti": 16.0, "tl": 9.0, "cg": -12.0, "m": [82.0, -17.0, 0.6], "a": [122.0, 13.0], "r": -83.0, "cabo": -0.35,
			"pe": [0.08, 0.28, 0.0, 14.0], "pd": [-0.1, -0.24, 0.1, 8.0]})],
		[0.1, {"q": [0.1, -0.28, -0.02], "qg": 54.0, "tg": 86.0, "ti": 14.0, "tl": 11.0, "m": [75.0, -14.0, 0.56], "a": [142.0, 13.0], "r": 0.0, "cabo": -0.32, "pe": [0.1, 0.2, 0.0, 36.0], "pd": [-0.1, -0.12, 0.07, -2.0]}],
		[0.15, {"qg": 14.0, "tg": 44.0, "ti": 10.0, "m": [33.0, -24.0, 0.62], "a": [92.0, 13.0], "cabo": -0.27}],
		[0.2, {"q": [-0.02, -0.12, 0.09], "qg": -20.0, "tg": -8.0, "ti": 4.0, "tl": -4.0, "m": [-5.0, -16.0, 0.62], "a": [9.0, 17.0], "cabo": -0.19, "pd": [-0.1, 0.26, 0.0, -8.0], "pe": [0.1, -0.2, 0.06, 26.0]}],
		[0.27, {"qg": -36.0, "tg": -50.0, "ti": -4.0, "m": [-33.0, -15.0, 0.57], "a": [-68.0, 25.0], "cabo": -0.31}],
		[0.36, {"q": [-0.07, -0.04, 0.02], "qg": -42.0, "tg": -72.0, "ti": -9.0, "tl": -9.0, "cg": 12.0, "m": [-79.0, -1.0, 0.6], "a": [-125.0, 45.0], "r": 0.0, "cabo": -0.29}],
		[0.42, {"m": [-75.0, 18.0, 0.51], "a": [-117.0, 44.0], "cabo": -0.25, "solta": 0.0}],
		[0.5, {"r": -141.0, "solta": 1.0, "cabo": 0.26, "e": [0.08, -0.26, 0.3]}],
		[0.85, gf]])
	# a volta inteira: o corpo pega carona no peso da lâmina, solto, com o braço esquerdo aberto para equilibrar
	mov.call("foice_giro", {"acerto": 0.28, "prox": 0.54, "volta": 0.52, "dur": 1.05, "rastro": [0.13, 0.38], "eixo": Vector3(0, 1, 0)}, [
		[0.0, _com(gf, {"q": [-0.07, -0.04, 0.02], "qg": -42.0, "tg": -72.0, "ti": -9.0, "tl": -9.0, "cg": 12.0, "m": [-57.0, 9.0, 0.57], "a": [-99.0, 44.0], "r": 159.0, "cabo": -0.29,
			"pd": [-0.1, 0.22, 0.0, -8.0], "pe": [0.1, -0.18, 0.05, 26.0]})],
		[0.11, {"q": [-0.05, -0.2, -0.03], "qg": -48.0, "tg": -84.0, "ti": 8.0, "tl": -4.0, "m": [-85.0, -7.0, 0.6], "a": [-144.0, 10.0], "r": 0.0, "solta": 1.0, "e": [0.06, -0.1, 0.33], "giro": 0.0, "salto": 0.0,
			"pe": [-0.04, 0.1, 0.0, 10.0], "pd": [-0.08, -0.06, 0.05, -40.0]}],
		[0.28, {"giro": 215.0, "q": [0.0, -0.24, 0.03], "qg": -6.0, "tg": -12.0, "ti": 12.0, "tl": -6.0, "cg": 24.0, "m": [-96.0, -11.0, 0.6], "a": [-109.0, -6.0], "e": [0.38, 0.08, -0.02], "salto": 0.05,
			"pe": [-0.08, 0.05, 0.05, 0.0], "pd": [-0.06, -0.04, 0.1, -20.0]}],
		[0.4, {"giro": 345.0, "tg": 0.0, "salto": 0.0, "m": [-54.0, -14.0, 0.68], "a": [-84.0, -4.0]}],
		[0.47, {"giro": 360.0, "q": [0.04, -0.22, 0.05], "qg": 16.0, "tg": 28.0, "cg": 0.0, "tl": 4.0, "m": [-18.0, -3.0, 0.58], "a": [-4.0, -20.0], "e": [0.33, -0.06, 0.0], "pe": [0.1, 0.24, 0.0, 12.0], "pd": [-0.1, -0.24, 0.07, -16.0]}],
		[0.54, {"tg": 44.0, "m": [16.0, -38.0, 0.37], "a": [59.0, 17.0], "r": 0.0}],
		[0.63, {"tg": 56.0, "qg": 26.0, "m": [80.0, -18.0, 0.45], "a": [119.0, 6.0], "e": [0.16, -0.2, 0.24]}],
		[0.74, {"r": 206.0, "cabo": 0.26}],
		[1.05, _com(gf, {"giro": 360.0})]])
	for forte in [false, true]:
		# pesado: a foice sobe por cima da cabeça com a lâmina pendurada à frente; cai longe, engancha e o corpo todo a puxa
		var quadros := [
			[0.0, _com(_com(gf, em_pe), {"r": -14.0})],
			[0.1, {"q": [0.0, -0.12, 0.0], "tg": -22.0, "ti": 10.0, "m": [-77.0, 4.0, 0.38], "a": [-23.0, 75.0], "r": -6.0, "cabo": 0.23}],
			[0.2, {"q": [0.0, -0.05, -0.04], "qg": -14.0, "tg": -22.0, "ti": -4.0, "m": [-59.0, 42.0, 0.42], "a": [6.0, 79.0], "r": 0.0, "cabo": 0.24}],
			[0.32, {"q": [0.0, 0.02, -0.12], "qg": -18.0, "tg": -26.0, "ti": -18.0, "ci": 6.0, "m": [-70.0, 55.0, 0.53], "a": [29.0, 24.0], "cabo": 0.34, "salto": 0.0, "giro": 0.0,
				"pe": [0.07, 0.18, 0.05, 4.0], "pd": [-0.11, -0.26, 0.0, -42.0]}]]
		if not forte:
			# daqui em diante "cabo" fica onde o braço esquerdo alcança: além de 0,34 ele arrasta a arma inteira de um quadro para o outro
			quadros.append_array([
				[0.42, {"q": [0.0, 0.0, 0.04], "ti": 4.0, "tg": -18.0, "m": [-56.0, 38.0, 0.51], "a": [-7.0, 10.0], "cabo": 0.32, "salto": 0.06, "pe": [0.09, 0.34, 0.18, 6.0]}],
				[0.5, {"q": [0.0, -0.34, 0.16], "qi": 14.0, "qg": -8.0, "tg": -23.0, "ti": 38.0, "ci": 10.0, "m": [-61.0, -25.0, 0.29], "a": [5.0, -6.0], "cabo": 0.27, "salto": 0.0, "pe": [0.1, 0.44, 0.0, 8.0], "pd": [-0.12, -0.34, 0.1, -14.0]}],
				[0.55, {"q": [0.0, -0.37, 0.15], "ti": 44.0, "m": [-49.0, -21.0, 0.34], "a": [-7.0, -5.0]}],
				# o puxão: o peso vai para o pé de trás e o cabo vem para o quadril
				[0.7, {"q": [0.0, -0.4, 0.13], "tg": -29.0, "ti": 46.0, "m": [-61.0, -41.0, 0.33], "a": [5.0, -14.0], "cabo": 0.29}],
				[0.86, {"q": [-0.04, -0.3, -0.18], "qi": 0.0, "qg": -24.0, "tg": -44.0, "ti": 2.0, "tl": -4.0, "ci": 12.0, "m": [-104.0, -55.0, 0.45], "a": [0.0, -6.0], "cabo": 0.41, "pd": [-0.12, -0.34, 0.0, -36.0]}],
				[1.0, {"q": [-0.04, -0.27, -0.17], "tg": -42.0, "ti": 5.0, "m": [-97.0, -45.0, 0.44], "a": [0.0, -6.0], "r": 0.0, "cabo": 0.4}],
				# levanta à frente do corpo, para o cabo não cruzar a coxa
				[1.14, {"m": [-34.0, -26.0, 0.55], "a": [5.0, 90.0], "r": -39.0, "cabo": 0.35}],
				[1.55, gf]])
			mov.call("foice_guilhotina", {"acerto": 0.5, "segura": 0.32, "prox": 1.05, "volta": 1.0, "dur": 1.55, "anda": 0.0, "eixo": Vector3(1, 0, 0)}, quadros)
		else:
			quadros.append_array([
				[0.38, {"giro": 60.0, "q": [0.0, -0.06, 0.0], "ti": 0.0, "tg": -26.0, "m": [-66.0, 42.0, 0.43], "a": [6.0, 32.0], "cabo": 0.37, "salto": 0.1, "pe": [-0.04, 0.08, 0.1, 0.0], "pd": [-0.04, -0.06, 0.12, -10.0]}],
				[0.47, {"giro": 290.0, "tg": -16.0, "ti": -8.0, "q": [0.0, 0.0, 0.0], "m": [-94.0, 50.0, 0.57], "a": [-18.0, 36.0], "cabo": 0.34, "salto": 0.42}],
				[0.56, {"giro": 360.0, "q": [0.0, -0.46, 0.1], "qi": 18.0, "qg": -8.0, "tg": -19.0, "ti": 44.0, "ci": 14.0, "m": [-64.0, -25.0, 0.27], "a": [4.0, -3.0], "cabo": 0.24, "salto": 0.0,
					"pe": [0.12, 0.36, 0.0, 10.0], "pd": [-0.13, -0.34, 0.12, -12.0]}],
				[0.62, {"q": [0.0, -0.5, 0.1], "ti": 52.0, "m": [-53.0, -41.0, 0.33], "a": [-2.0, -6.0]}],
				[0.96, {"q": [0.0, -0.46, 0.08], "ti": 46.0, "tg": -17.0, "ci": -6.0, "m": [-72.0, -37.0, 0.32], "a": [-4.0, -6.0], "r": 0.0, "cabo": 0.2}],
				[1.14, {"m": [-19.0, 19.0, 0.37], "a": [3.0, 65.0], "r": -14.0, "cabo": 0.29}],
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


## Ceifada: a névoa deita atrás da lâmina, no leque que ela corta, e corre de volta para os pés de quem ceifou.
static func _puxada(g) -> void:
	_nevoa(g.raiz, g.pe, g.frente, g.alcance, g.pal, {"arco": 1.66, "vazio": 0.7, "varre": Vector3(0.0, 1.75, 0.055), "puxa": 0.6, "puxa_em": 0.08, "puxa_dura": 0.3,
			"volta": 0.5, "segura": 0.05, "some": 0.36, "veu": Vector2(0.4, 0.24), "denso": 0.6})
	M.poeira(g.raiz, g.pe + g.frente * 0.3, g.alcance * 0.8, g.pal, {"qtd": 6, "de": g.alcance * 0.75, "anda": -g.alcance * 0.5, "arco": 1.15, "rumo": g.frente, "cor": NEVOA, "alfa": 0.4,
			"tam": 0.9, "sobe": 0.15, "dura": 0.5, "calor": 0.3})


## Volta pelo pescoço: o corte fica no alto e um véu de névoa escorre dele, descendo para dentro.
static func _escorre(g) -> void:
	_veu(g)
	M.poeira(g.raiz, g.pe + g.frente * 0.3, g.alcance * 0.6, g.pal, {"qtd": 6, "de": g.alcance * 0.62, "anda": -0.7, "arco": 1.2, "rumo": g.frente, "cor": NEVOA, "alfa": 0.4, "tam": 0.85,
			"sobe": 0.1, "dura": 0.5, "calor": 0.3, "atraso": 0.1})


## Volta inteira: a névoa roda atrás da foice, em espiral, e some debaixo do corpo.
static func _vortice(g) -> void:
	_nevoa(g.raiz, g.pe, g.frente, g.alcance, g.pal, {"vazio": 0.5, "varre": Vector3(1.85, 2.4, 0.045), "puxa": 0.65, "puxa_em": 0.06, "puxa_dura": 0.34,
			"volta": 1.6, "segura": 0.05, "some": 0.36, "veu": Vector2(0.42, 0.25), "denso": 0.6})
	M.poeira(g.raiz, g.pe, g.alcance * 0.8, g.pal, {"qtd": 9, "de": g.alcance * 0.8, "anda": -g.alcance * 0.5, "cor": NEVOA, "alfa": 0.45, "tam": 0.95, "sobe": 0.15, "dura": 0.5, "calor": 0.3})


## Pesado: lâminas de foice caem do alto em fila, a última a maior, cravam de ponta com o golpe e o puxão as arrasta para perto.
static func _guilhotina(g) -> void:
	var n := 5
	var l: Array = []
	# cada uma vira um pouco para um lado; a maior, para o lado em que a câmera vê a curva dela
	var olho := _para_a_camera(g.raiz)
	var vira := 1.0 if absf((-g.frente).rotated(CIMA, 0.4).cross(olho).y) > absf((-g.frente).rotated(CIMA, -0.4).cross(olho).y) else -1.0
	for i in n:
		var k := float(i) / (n - 1)
		var tam := lerpf(0.95, 1.9, k * k * 0.6 + k * 0.4)
		var lado := vira if (n - 1 - i) % 2 == 0 else -vira
		# "atraso" negativo: na hora do acerto a primeira já está quase no chão
		l.append({"pos": g.adiante(lerpf(1.95, g.alcance - 0.05, k)), "olha": (-g.frente).rotated(CIMA, lado * 0.62), "tam": tam, "atraso": -0.03 + 0.014 * i, "vem": 1.4, "entra": 0.05,
				"arrasta": -g.frente * lerpf(0.35, 1.0, k), "tomba": 0.34 * lado})
	Laminas.soltar(g.raiz, l, _tinta(Laminas.TINTA, g.pal), {"puxa_em": 0.23, "puxa_dura": 0.18, "some_em": 0.36, "some": 0.26})
	_nevoa(g.raiz, g.pe, g.frente, g.alcance, g.pal, {"meia": 1.0, "puxa": 0.5, "puxa_em": 0.2, "puxa_dura": 0.22, "segura": 0.2, "some": 0.35, "veu": Vector2(0.5, 0.5), "denso": 0.7})
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	var fim: Vector3 = g.adiante(g.alcance - 0.05)
	C.depois(raiz, 0.07, func() -> void:
		M.poeira(raiz, fim, 0.6, pal, {"qtd": 6, "cor": NEVOA, "alfa": 0.45, "tam": 0.65, "dura": 0.5, "sobe": 0.4, "anda": 0.2, "calor": 0.3})
		M.estilhacos(raiz, fim, 0.5, pal, {"qtd": 6, "tam": 0.08, "vel": 3.0}))


## Carregado: a escuridão se fecha sobre o chão em volta e uma roda de lâminas sobe da beira dela, gira e se fecha.
static func _eclipse(g) -> void:
	var r: float = g.alcance
	_nevoa(g.raiz, g.pe, g.frente, r, g.pal, {"puxa": 0.6, "puxa_em": 0.18, "puxa_dura": 0.34, "volta": 0.9, "segura": 0.18, "some": 0.38, "fecha": 0.1, "veu": Vector2(0.7, 0.62),
			"denso": 0.7, "fio": 0.42})
	var n := 9
	var l: Array = []
	for i in n:
		var d: Vector3 = g.frente.rotated(CIMA, TAU * (i + 0.5) / n)
		l.append({"pos": g.no_chao(g.pe + d * r * 0.8), "olha": -d, "tam": 1.55, "atraso": 0.006 * i - 0.01, "entra": 0.08, "nasce": true})
	Laminas.soltar(g.raiz, l, _tinta(Laminas.TINTA, g.pal), {"meio": g.pe, "fecha": 0.5, "volta": 0.9, "puxa_em": 0.18, "puxa_dura": 0.3, "some_em": 0.36, "some": 0.24})
	M.poeira(g.raiz, g.pe, r * 0.8, g.pal, {"qtd": 12, "de": r * 0.9, "anda": -r * 0.55, "cor": NEVOA, "alfa": 0.5, "tam": 1.1, "sobe": 0.3, "dura": 0.5, "calor": 0.3, "atraso": 0.16})
	M.impacto(g.raiz, g.cai(0.05), 1.0, g.pal, {"clarao": false, "petalas": false, "peso": 0.6, "lajes": false, "cratera": false, "faiscas": false, "poeira": {"cor": NEVOA, "alfa": 0.5}})


# ---------------------------------------------------------------- passiva

## Ceifa: uma lua de foice em pé, virada para quem olha, atravessa de cima a baixo quem está no fim.
static func _ceifa(e) -> void:
	var olho := _para_a_camera(e.main)
	# o plano do corte (XZ) fica em pé: a frente dele aponta para o chão e a normal para a câmera
	var y := (olho + CIMA * 0.35).normalized()
	var z := (Vector3.DOWN - y * Vector3.DOWN.dot(y)).normalized().rotated(y, 0.7 if randf() < 0.5 else -0.7)
	K.arco(e.main, Transform3D(Basis(y.cross(z), y, z), e.pos + CIMA * 1.05 - z * 1.0), 1.3, -1.2, 1.1, e.pal, M._com(VISUAL["corte"], {"tempo": 0.05, "segura": 0.08, "some": 0.24,
			"grosso": 0.75, "corpo": 1.0, "brilho": 0.4, "dentes": 0.9, "fundo": 0.5, "cresce": -0.25, "cai": 0.0, "folhas": 1, "ordem": 0.9}))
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
	_fiapos(e.main, e.pos, fios, pal, {"largo": 0.18, "risca": 0.62, "rabo": 0.75, "segura": 0.0, "some": 0.14, "intervalo": 0.04})
	var pai: Node = alvo if alvo != null else e.main
	var onde := ate + CIMA * 1.1
	C.depois(pai, 0.42, func() -> void:
		var o := (alvo.global_position + CIMA * 1.1) if alvo != null and is_instance_valid(alvo) else onde
		K.estrela(pai, Vector3.ZERO, 0.5, pal, {"dura": 0.2, "brilho": 0.4}).global_position = o
		_fiapos(pai, o - CIMA * 1.0, [K.helice(0.75, 0.3, 1.1, 0.9)], pal, {"largo": 0.13, "risca": 0.32, "rabo": 0.8, "segura": 0.0, "some": 0.12}))


# ---------------------------------------------------------------- peças só desta arma

## Direção deitada de quem é olhado para a câmera.
static func _para_a_camera(raiz: Node) -> Vector3:
	var cam: Camera3D = raiz.get_viewport().get_camera_3d() if raiz.is_inside_tree() else null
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


static func _shader(codigo: String) -> Shader:
	if not _shaders.has(codigo):
		var s := Shader.new()
		s.code = codigo
		_shaders[codigo] = s
	return _shaders[codigo]


## Material de um shader deste arquivo com as cores da arma. `op`: os outros parâmetros, pelo nome.
static func _tinta(codigo: String, pal: Dictionary, op: Dictionary = {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(codigo)
	m.set_shader_parameter("t", 0.0)
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("cor_fio", FIO)
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	for k in op:
		m.set_shader_parameter(k, op[k])
	return m


static var _shaders := {}
const COMUM := """shader_type spatial;
#include "res://scripts/vfx/comum.gdshaderinc"
uniform float semente = 0.0;
uniform vec3 cor_fio : source_color = vec3(1.0);
uniform vec3 cor_luz : source_color = vec3(0.4, 0.2, 0.8);
uniform vec3 cor_borda : source_color = vec3(0.07, 0.03, 0.13);

// Em Compatibility a mistura é em sRGB, e o mesmo alfa sai quase preto.
float cobre(float a) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return 1.0 - pow(1.0 - a, 0.6);
#else
	return a;
#endif
}
"""

## Névoa rente ao chão, do tamanho exato da área que fere: um véu que escurece sem tapar e, na beira dele, um banco de
## fumaça que roda. O desenho todo encolhe para os pés de quem puxa.
const NEVOEIRO := COMUM + """render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float raio = 4.0;         // m: raio da roda, ou comprimento da faixa
uniform float meia = 0.0;         // m: meia largura da faixa para a frente (0 = roda)
uniform float arco = 4.0;         // roda: só até este ângulo da frente (rad)
uniform float vazio = 0.0;        // m sem névoa em volta dos pés
uniform vec3 varre = vec3(0.0);   // nasce com a lâmina: onde ela está (rad), quanto falta varrer (rad), s por rad
uniform float puxa = 0.6;         // fração do caminho que ela volta para os pés
uniform float puxa_em = 0.18;
uniform float puxa_dura = 0.34;
uniform float volta = 0.0;        // rad que ela roda, para o lado em que a foice gira
uniform float fecha = 0.0;        // s para a escuridão ir da beira até o meio
uniform float abre = 0.04;
uniform float segura = 0.18;
uniform float some = 0.38;
uniform vec2 veu = vec2(0.6, 0.5);  // opacidade do véu na beira e no meio
uniform float denso = 0.7;        // opacidade da fumaça
uniform float fio = 0.0;          // luz fria na beira da frente
varying vec2 v_p;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_p = meia > 0.0 ? vec2(VERTEX.x * (meia + 0.5), (VERTEX.z * 0.5 + 0.5) * (raio + 0.5)) : VERTEX.xz * (raio + 0.5);
	vec2 m = (MODEL_MATRIX * vec4(v_p.x, 0.0, v_p.y, 1.0)).xz;
	VERTEX = vec3(v_p.x, chao_em(m, no.y) - no.y + 0.07, v_p.y);
}

float nuvem(vec2 q) {
	return texture(ruidos, q * 0.15 + vec2(1.0, 2.0) * semente).b * 0.62 + texture(ruidos, q * 0.435 + vec2(-semente, t * 0.12)).b * 0.38;
}

void fragment() {
	float r = length(v_p);
	float ang = atan(v_p.x, v_p.y);
	float atras = mod(ang - varre.x, 6.28318);
	bool falta = atras < varre.y;
	float idade = t - (falta ? atras * varre.z : 0.0);
	float k = smoothstep(0.0, 1.0, (t - puxa_em) / puxa_dura);
	float s = 1.0 - puxa * k;
	float d;     // m até a beira, para dentro
	float pes;   // m até quem puxa
	float fios;
	vec2 q;      // de onde este pedaço de névoa veio
	if (meia > 0.0) {
		q = vec2(v_p.x / (1.0 - 0.45 * puxa * k), v_p.y / s);
		d = min(min(raio - q.y, meia - abs(q.x)), (q.y - 0.35) * 0.9);
		pes = q.y;
		q.y += t * 0.8;
		fios = texture(ruidos, vec2(q.x * 0.2 + q.y * 0.04 + semente, q.y * 0.12 + semente * 3.0)).g;
	} else {
		pes = r / s;
		float a = ang - volta * (1.2 * t + k) - 0.9 * (1.0 - pes / raio);
		q = vec2(sin(a), cos(a)) * pes;
		d = min(raio - pes, (arco - abs(ang)) * pes);
		a /= 6.28318;
		fios = em_volta(vec2(pes * 0.15 + a + semente, a * 2.0 + semente * 2.0), pes, fwidth(pes), vec2(2.0, 0.15)).g;
	}
	float n = nuvem(q);
	float luz = clamp(0.5 + (n - nuvem(q + vec2(0.2, 0.25))) * 2.0, 0.0, 1.0);
	float fumo = mix(n, fios, meia > 0.0 ? 0.35 : 0.5);
	float beira = smoothstep(0.0, 1.0, d + 0.62 + (fumo - 0.62) * 1.3) * smoothstep(-0.5, 0.05, d) * smoothstep(vazio - 0.01, vazio + 1.0, pes);
	if (varre.y > 0.0 && !falta) {
		beira *= smoothstep(0.0, 0.7, atras - varre.y);
	}
	if (fecha > 0.0) {
		float f = raio * (1.0 - t / fecha);
		beira *= smoothstep(f - 1.2, f, r);
	}
	float banco = meia > 0.0 ? 1.0 : 1.0 - smoothstep(0.2, 2.1, d);
	float corte = mix(-0.45, 1.0, clamp((idade - segura) / some, 0.0, 1.0));
	float a = beira * smoothstep(corte - 0.05, corte + 0.45, fumo * 0.7 + banco * 0.3) * smoothstep(0.0, abre, idade);
	float escuro = mix(veu.y, veu.x, banco) * a;
	float fumaca = denso * mix(0.2, 1.0, banco) * smoothstep(0.28, 0.7, fumo + 0.08 * banco) * a;
	vec3 cor = mix(cor_borda, cor_luz, 0.05 + 0.7 * luz * smoothstep(0.3, 0.75, fumo));
	ALBEDO = cor_borda * escuro * (1.0 - fumaca) + cor * fumaca;
	ALPHA = cobre(1.0 - (1.0 - escuro) * (1.0 - fumaca));
	if (fio > 0.0) {
		float lado = pow(max(cos(ang), 0.0), 1.5);
		float f = d - 0.05 + (n - 0.5) * 0.05;
		float risca = exp(-pow(f / max(0.035 * lado, fwidth(r) * 0.8), 2.0)) + 0.1 * exp(-abs(f) / 0.15);
		ALBEDO += cor_fio * fio * lado * risca * exp(-max(idade - 0.05, 0.0) / 0.05) * smoothstep(0.0, 0.02, idade);
	}
}"""


## `rumo`: a frente do golpe. `op`: os parâmetros do shader acima.
static func _nevoa(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, pal: Dictionary, op: Dictionary) -> void:
	if not C.ok(raiz):
		return
	var m := _tinta(NEVOEIRO, pal, op)
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "Nevoa", M._grade(Vector2(raio, raio)), m, pos, atan2(rumo.x, rumo.z))
	var r := raio + 0.6
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	mi.sorting_offset = -5.0  # por baixo do aviso dos ataques no chão (-4, vfx_malhas.aviso)
	var varre: Vector3 = op.get("varre", Vector3.ZERO)
	M._relogio(mi, m, 0.05 + float(op["segura"]) + float(op["some"]) + varre.y * varre.z, {})


## Véu de névoa pendurado no corte: cada pedaço nasce quando a lâmina passa, cai e entra para os pés de quem ceifou.
## UV.x caminho · UV.y do corte (0) à barra (1) · UV2: segundo em que nasce, metros de caminho.
const VEU := COMUM + """render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float vida = 0.5;
varying float v_idade;
varying float v_m;

void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	v_idade = t - UV2.x;
	v_m = UV2.y;
	float solta = 0.78 + 0.22 * sin(v_m * 1.1 + semente * 20.0) * sin(v_m * 2.3 + semente * 9.0);
	float cai = sai(v_idade / (vida * 0.75)) * solta * UV.y;
	VERTEX.xz *= 1.0 - 0.45 * cai - 0.09 * sai(v_idade / vida);
	vec2 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y = mix(VERTEX.y, chao_em(m, no.y) - no.y + 0.05, 0.97 * pow(cai, 1.25));
}

void fragment() {
	float idade = clamp(v_idade / vida, 0.0, 1.0);
	vec2 q = vec2(v_m * 0.13 - semente, UV.y * 0.32 - t * 0.5 + semente);
	float n = texture(ruidos, q).b;
	float fios = texture(ruidos, vec2(v_m * 0.16 + semente, UV.y * 0.3 - t * 0.55 + semente * 2.0)).g;
	float fumo = mix(n, fios, 0.25);
	float luz = clamp(0.5 + (n - texture(ruidos, q + vec2(0.03, 0.05)).b) * 2.0, 0.0, 1.0);
	float corte = mix(-0.33, 1.12, pow(idade, 1.3));
	float a = smoothstep(corte, corte + 0.5, fumo * 0.7 + 0.45 * (1.0 - UV.y));
	a *= smoothstep(0.0, 0.14, UV.x) * (1.0 - smoothstep(0.82, 1.0, UV.x)) * smoothstep(0.0, 0.04, v_idade);
	a *= smoothstep(0.0, 0.1, UV.y) * (1.0 - smoothstep(0.45, 1.0, UV.y + (n - 0.5) * 0.8));
	a *= 0.85;
	ALBEDO = mix(cor_borda, cor_luz, (0.08 + 0.6 * luz * smoothstep(0.3, 0.75, fumo)) * (1.0 - 0.5 * UV.y)) * a;
	ALPHA = cobre(a);
}"""


static func _veu(g) -> void:
	if not C.ok(g.raiz):
		return
	var caminho: Array = K._caminho(g.nome, g.comprimento(), false)
	var janela: Array = G.Coreografia.janela(g.nome)
	var acerto := float(G.Coreografia.feito(g.nome)["acerto"])
	var alturas := 7
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var metros := 0.0
	for i in caminho.size():
		var p: Vector3 = g.base.basis * (K.CENTRO + ((caminho[i][1] as Vector3) - K.CENTRO).normalized() * g.alcance * 0.88)
		metros += p.distance_to(v[-1]) if i > 0 else 0.0
		var nasce := maxf(0.0, (lerpf(janela[0], janela[1], caminho[i][2]) - acerto) / g.ritmo())
		for j in alturas + 1:
			v.append(p)
			uv.append(Vector2(float(i) / (caminho.size() - 1), float(j) / alturas))
			uv2.append(Vector2(nasce, metros))
			if i > 0 and j > 0:
				var k := v.size() - 1
				ix.append_array([k, k - 1, k - alturas - 1, k - 1, k - alturas - 2, k - alturas - 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_TEX_UV2] = uv2
	a[Mesh.ARRAY_INDEX] = ix
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var m := _tinta(VEU, g.pal)
	m.set_shader_parameter("segue", 1.0 if M._segue(g.raiz, g.pe) else 0.0)
	var mi := M._peca(g.raiz, "Veu", malha, m, g.pe, 0.0)
	var r: float = g.alcance
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0, r * 2.0))
	M._relogio(mi, m, 0.5 + 0.12, {})


## Fiapo de névoa que corre por um caminho: cabeça em ponta, com um fio de luz dentro, e um rabo que ondula e se desmancha.
const FIAPO := COMUM + """render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float largo = 0.18;   // m, metade da largura
uniform float risca = 0.6;    // s até o fim do rabo chegar
uniform float rabo = 0.75;    // fração do caminho
uniform float some = 0.14;
varying float v_idade;
varying vec2 v_s;             // metros de caminho, sorteio

void vertex() {
	v_idade = t - UV2.y;
	v_s = vec2(UV2.x, semente + UV2.y * 7.0);
	float atras = clamp((v_idade / risca * (1.0 + rabo) - UV.x) / rabo, 0.0, 1.0);
	vec3 p = VERTEX + (textureLod(ruidos, vec2(v_s.x * 0.09, t * 0.35) + v_s.y, 3.0).rgb - 0.5) * 0.5 * atras;
	vec3 m = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 lado = cross(mat3(MODEL_MATRIX) * NORMAL, CAMERA_POSITION_WORLD - m);
	m += lado / max(length(lado), 1e-4) * (UV.y * 2.0 - 1.0) * largo;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}

void fragment() {
	float atras = (v_idade / risca * (1.0 + rabo) - UV.x) / rabo;  // 0 na cabeça, 1 no fim do rabo
	float x = abs(UV.y * 2.0 - 1.0);
	vec2 q = vec2(v_s.x * 0.32 - t * 0.7, UV.y * 0.22) + v_s.y;
	float n = texture(ruidos, q).b;
	float fumo = n * 0.55 + texture(ruidos, vec2(UV.y * 0.55, v_s.x * 0.2 - t * 0.9) + v_s.y).g * 0.45;
	float luz = clamp(0.5 + (n - texture(ruidos, q + vec2(0.04, 0.05)).b) * 2.5, 0.0, 1.0);
	float larg = smoothstep(0.0, 0.4, atras) * (1.0 - 0.75 * smoothstep(0.3, 1.05, atras)) * smoothstep(0.0, 0.1, UV.x);
	float vivo = step(0.0, atras) * (1.0 - clamp((v_idade - risca) / some, 0.0, 1.0));
	float corte = mix(-0.4, 1.0, pow(clamp(atras, 0.0, 1.0), 1.4));
	float a = smoothstep(0.0, 0.55, larg - x + (fumo - 0.5) * smoothstep(0.0, 0.25, atras)) * smoothstep(corte, corte + 0.45, fumo) * vivo * 0.85;
	float fio = exp(-pow(x / 0.13, 2.0)) * smoothstep(0.0, 0.08, atras) * exp(-max(atras, 0.0) / 0.3) * 0.5 * vivo;
	ALBEDO = mix(cor_borda, cor_luz, 0.12 + 0.65 * luz * smoothstep(0.3, 0.75, fumo)) * a + cor_fio * fio;
	ALPHA = cobre(min(a + fio * 0.3, 1.0));
}"""


## A malha e o relógio são os de vfx_cortes.linhas (e as opções também); só o desenho é o de cima.
static func _fiapos(raiz: Node, pos: Vector3, lista: Array, pal: Dictionary, op: Dictionary) -> void:
	var no := K.linhas(raiz, pos, lista, pal, op) as MeshInstance3D
	if no == null:
		return
	var m := no.material_override as ShaderMaterial
	m.shader = _shader(FIAPO)
	m.set_shader_parameter("cor_fio", FIO)


## Lâminas de foice feitas de névoa, uma malha só para todas. Caem do alto (ou nascem do chão), cravam, são puxadas e se
## desmancham. `lista`: "pos" (ponta, no chão), "olha" (para onde o gume se curva), "tam" (m), "atraso", "entra" (s),
## "vem" (m de altura de onde cai), "nasce" (true: sobe do chão), "arrasta" (m no puxão), "tomba" (rad para o lado).
## op: "puxa_em", "puxa_dura", "some_em", "some" (s); com "meio" elas rodam "volta" rad em volta dele e chegam a "fecha"
## (fração) da distância.
class Laminas extends Node3D:
	const TINTA := COMUM + """render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
varying vec3 v_face;
varying float v_gume;  // m até o gume
varying vec3 v_i;      // sorteio, quanto já sumiu, quanto falta cair

void vertex() {
	v_face = (VIEW_MATRIX * MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_gume = UV.y * UV2.x * length(MODEL_MATRIX[0].xyz);
	v_i = INSTANCE_CUSTOM.xyz;
}

void fragment() {
	float risco = texture(ruidos, vec2(UV.y * 0.9 + v_i.x, UV.x * 0.55 - t * 0.5 + v_i.x * 2.0)).r;
	float n = texture(ruidos, vec2(UV.x * 0.55 + v_i.x, UV.y * 0.35 - t * 0.45 + v_i.x * 3.0)).b;
	// o gume é lâmina; para o dorso e para o talão ela vira fumaça
	float a = mix(0.35, 0.95, 1.0 - smoothstep(0.35, 1.05, UV.y + (n - 0.5) * 0.8)) * smoothstep(0.0, 0.16, UV.x + (n - 0.5) * 0.12);
	float corte = v_i.y * 1.25 - 0.3;
	a *= smoothstep(corte, corte + 0.35, n * 0.55 + risco * 0.15 + (1.0 - UV.y) * 0.3 + 0.05) * (1.0 - smoothstep(0.8, 1.0, v_i.y)) * (1.0 - 0.8 * v_i.z);
	float luz = 0.5 + 0.5 * dot(normalize(v_face), vec3(-0.45, 0.75, 0.48));
	float claro = 0.06 + 0.5 * luz * luz * (0.45 + 0.9 * risco) * (1.0 - 0.55 * UV.y) + 0.3 * exp(-v_gume / 0.07) * (1.0 - v_i.y);
	float fio = exp(-pow(v_gume / max(0.018, fwidth(v_gume)), 2.0)) * smoothstep(0.0, 0.1, UV.x) * pow(1.0 - v_i.y, 1.5) * (0.55 + 0.45 * risco);
	ALBEDO = mix(cor_borda, cor_luz, min(claro, 1.0)) * a + cor_fio * fio * 0.8;
	ALPHA = cobre(min(a + fio * 0.4, 1.0));
}"""
	static var _forma: Mesh
	var lista: Array = []
	var op := {}
	var mm: MultiMesh
	var m: ShaderMaterial
	var _t := 0.0

	static func soltar(raiz: Node, l: Array, tinta: ShaderMaterial, opcoes: Dictionary) -> void:
		if not C.ok(raiz) or l.is_empty():
			return
		var no := Laminas.new()
		no.name = "LaminasDeSombra"
		no.lista = l
		no.op = opcoes
		no.m = tinta
		no.mm = M._multi(forma(), l.size())
		raiz.add_child(no)
		no.global_transform = Transform3D(Basis.IDENTITY, l[0]["pos"])
		M._no_multi(no, no.mm, no.m, AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0))
		no._por()

	func _process(delta: float) -> void:
		_t += delta
		m.set_shader_parameter("t", _t)
		if _t >= float(op["some_em"]) + float(op["some"]) + 0.006 * lista.size():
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
				peca = Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(tam, tam * s, tam)), Vector3(-1.0, 1.02 * s, 0.0) * tam)
			else:
				# caindo, ela estica para cima
				pos.y += float(l["vem"]) * (1.0 - k * k) - 0.16 * tam
				peca = Transform3D(Basis(Vector3.RIGHT, float(l.get("tomba", 0.0))) * Basis.from_scale(Vector3(tam, tam * (1.0 + 0.9 * (1.0 - k)), tam)), Vector3.ZERO)
			if k <= 0.0:
				peca.basis = Basis.from_scale(Vector3.ONE * 0.0001)
			mm.set_instance_transform(i, Transform3D(b, pos - global_position) * peca)
			mm.set_instance_custom_data(i, Color(fposmod(0.11 + 0.37 * i, 1.0), clampf((_t - float(op["some_em"]) - 0.006 * i) / float(op["some"]), 0.0, 1.0), 0.0 if op.has("meio") else 1.0 - k))

	## Lâmina de altura ~1,1 em pé no plano XY: a ponta na origem, virada para baixo, e o gume (o lado de dentro) para +X.
	## UV do talão à ponta e do gume ao dorso; UV2.x a largura ali (m).
	static func forma() -> Mesh:
		if _forma != null:
			return _forma
		var n := 18
		var aneis: Array = []
		var raio := Vector2(0.64, 1.0)
		var a0 := deg_to_rad(50.0)
		var a1 := deg_to_rad(198.0)
		var c := -Vector2(cos(a1) * raio.x, sin(a1) * raio.y)
		for i in n + 1:
			var k := float(i) / n
			var a := lerpf(a0, a1, k)
			var q := Vector3(c.x + cos(a) * raio.x, c.y + sin(a) * raio.y, 0.0)
			var f := Vector3(cos(a) * raio.y, sin(a) * raio.x, 0.0).normalized()
			var w := 0.36 * sin(PI * pow(k * 0.95 + 0.05, 0.62))
			var g := Vector3(0, 0, w * 0.15 + 0.004)
			aneis.append({"k": k, "w": w, "p": [q + f * w * 0.45, q + f * w * 0.1 + g, q - f * w * 0.55, q + f * w * 0.1 - g]})
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in n:
			for j in 4:
				var q := [[i, j], [i, (j + 1) % 4], [i + 1, (j + 1) % 4], [i + 1, j]]
				var p := q.map(func(x): return aneis[x[0]]["p"][x[1]])
				var normal: Vector3 = (p[2] - p[0]).cross(p[3] - p[1]).normalized()
				var fora: Vector3 = (p[0] + p[1] + p[2] + p[3]) * 0.25 - (aneis[i]["p"][0] + aneis[i]["p"][2] + aneis[i + 1]["p"][0] + aneis[i + 1]["p"][2]) * 0.25
				# a face da frente é a que se vê em sentido horário
				var ordem := [0, 1, 2, 0, 2, 3]
				if normal.dot(fora) > 0.0:
					ordem = [0, 2, 1, 0, 3, 2]
				else:
					normal = -normal
				for v in ordem:
					var anel: Dictionary = aneis[q[v][0]]
					st.set_normal(normal)
					st.set_uv(Vector2(anel["k"], [1.0, 0.65, 0.0, 0.65][q[v][1]]))
					st.set_uv2(Vector2(anel["w"], 0.0))
					st.add_vertex(p[v])
		_forma = st.commit()
		return _forma


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
