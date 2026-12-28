## Punhos de Rocha-Viva (terra): luvas de pedra nas duas mãos. O que é só deles é a pedra que OBEDECE ao punho: a lasca que
## sai do soco, a laje que quebra na cara, o chão que sobe com o gancho e as duas mãos gigantes que batem palma no alvo.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const VISUAL := {"materia": "pedra", "puxa": ["borda", 0.14],
	# a meia-lua é do cruzado e do gancho: pó de pedra colado no punho (larga e longe dele, virava uma presa de luz solta no
	# ar). O atraso é para ela seguir a luva: sem ele a ponta chegava no alto com o punho ainda na barriga
	"corte": {"pontas": "lasca", "dentes": 1.2, "grosso": 0.75, "fundo": 0.55, "corpo": 0.6, "brilho": 0.1, "estica": 1.14, "dentro": 0.5, "abre": 0.2, "cresce": 0.12, "some": 0.2, "atraso": 0.045,
		"cor_luz": Color(0.6, 0.5, 0.37), "cor_miolo": Color(0.66, 0.56, 0.43), "cor_borda": Color(0.27, 0.2, 0.13)},
	# soco no ar não acende o chão: quem quebra o chão (marreta e palmas) acende o dele, na hora do acerto
	"chao": {"tinge": 0.0, "brilho": 0.0, "escurece": 0.0, "dura": 0.05}}
## O veio quente da rocha viva: âmbar, mais aceso que o tom de terra do elemento.
const AMBAR := {"energia": Color(0.95, 0.56, 0.16), "nucleo": Color(1.0, 0.86, 0.52)}
const SEM_CORTE := ["rocha_direto", "rocha_marreta", "rocha_palmas", "rocha_palmas_forte"]


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: punhos pesados na frente do queixo, base larga, joelhos moles. Os pés ficam onde a pose parada os deixa, e quem
	# precisa mudar de lugar levanta (altura no "pe"/"pd"): rente ao chão, escorregava
	var ge := _com(g["g1"], {"q": [0.0, -0.09, 0.0], "qg": -16.0, "tg": -24.0, "ti": 11.0, "m": [-36.0, 0.0, 0.32], "a": [10.0, 60.0], "e": [-0.02, -0.02, 0.32],
		"pe": [0.05, 0.21, 0.0, 6.0], "pd": [-0.05, -0.17, 0.03, -36.0]})
	# direto curto: o quadril gira primeiro e o punho sai da costela
	mov.call("rocha_direto", {"acerto": 0.14, "prox": 0.31, "volta": 0.3, "dur": 0.62}, [
		[0.0, ge],
		[0.06, {"q": [-0.04, -0.13, -0.06], "qg": -32.0, "tg": -50.0, "ti": 10.0, "tl": -4.0, "cg": 6.0, "m": [-74.0, -20.0, 0.33], "a": [0.0, 0.0], "e": [0.02, 0.0, 0.36], "pd": [-0.07, -0.18, 0.02, -44.0]}],
		[0.14, {"q": [0.03, -0.15, 0.13], "qg": 26.0, "tg": 32.0, "ti": 17.0, "tl": 5.0, "cg": -4.0, "m": [1.0, -4.0, 0.72], "a": [0.0, -2.0], "e": [0.05, -0.1, 0.28], "pe": [0.06, 0.24, 0.0, 10.0], "pd": [-0.08, -0.18, 0.07, 6.0]}],
		[0.19, {"q": [0.04, -0.16, 0.14], "tg": 40.0, "m": [5.0, -6.0, 0.71], "a": [6.0, -4.0]}],
		[0.31, {"q": [0.05, -0.12, 0.05], "qg": 28.0, "tg": 42.0, "ti": 12.0, "tl": 7.0, "m": [-16.0, 0.0, 0.44], "a": [10.0, 40.0], "e": [0.16, -0.08, 0.2]}],
		[0.62, ge]])
	# cruzado de esquerda: o cotovelo sobe, o punho dá a volta por fora e atravessa na altura do rosto
	mov.call("rocha_cruzado", {"acerto": 0.16, "prox": 0.32, "volta": 0.31, "dur": 0.66, "mao": "esq"}, [
		[0.0, _com(ge, {"q": [0.05, -0.12, 0.05], "qg": 28.0, "tg": 42.0, "ti": 12.0, "tl": 7.0, "cg": -4.0, "m": [-16.0, 0.0, 0.44], "a": [10.0, 40.0], "e": [0.16, -0.08, 0.2], "pe": [0.06, 0.24, 0.0, 10.0],
			"pd": [-0.08, -0.18, 0.07, 6.0]})],
		[0.07, {"q": [0.08, -0.17, 0.0], "qg": 38.0, "tg": 58.0, "ti": 13.0, "tl": 11.0, "cg": -8.0, "m": [-28.0, -16.0, 0.42], "e": [0.3, -0.1, 0.06], "pe": [0.08, 0.2, 0.0, 34.0], "pd": [-0.08, -0.18, 0.05, -10.0]}],
		[0.12, {"e": [0.38, 0.1, 0.3]}],
		[0.16, {"q": [-0.03, -0.1, 0.08], "qg": -24.0, "tg": -28.0, "ti": 9.0, "tl": -7.0, "cg": 2.0, "m": [-46.0, -18.0, 0.38], "a": [10.0, 60.0], "e": [0.18, 0.17, 0.46], "pe": [0.08, 0.2, 0.09, -26.0], "pd": [-0.09, -0.18, 0.0, -30.0]}],
		[0.21, {"q": [-0.05, -0.11, 0.08], "qg": -36.0, "tg": -56.0, "tl": -10.0, "cg": 8.0, "e": [0.08, 0.13, 0.42]}],
		[0.32, {"q": [-0.06, -0.17, 0.03], "qg": -36.0, "tg": -56.0, "ti": 15.0, "tl": -10.0, "m": [-60.0, -34.0, 0.36], "a": [-20.0, -10.0], "e": [-0.02, 0.0, 0.37], "pe": [0.08, 0.2, 0.04, -16.0]}],
		[0.66, ge]])
	# gancho: afunda do lado direito e sobe pela barriga, o corpo inteiro abrindo para cima
	mov.call("rocha_gancho", {"acerto": 0.19, "prox": 0.38, "volta": 0.36, "dur": 0.8}, [
		[0.0, _com(ge, {"q": [-0.06, -0.17, 0.03], "qg": -36.0, "tg": -56.0, "ti": 15.0, "tl": -10.0, "cg": 8.0, "m": [-60.0, -34.0, 0.36], "a": [-20.0, -10.0], "e": [-0.02, 0.0, 0.37], "pe": [0.08, 0.2, 0.04, -16.0],
			"pd": [-0.09, -0.18, 0.0, -30.0]})],
		[0.1, {"q": [-0.1, -0.34, -0.03], "qg": -40.0, "tg": -62.0, "ti": 30.0, "tl": -15.0, "cg": 14.0, "ci": -6.0, "m": [-84.0, -58.0, 0.56], "a": [-60.0, -50.0], "e": [0.02, 0.06, 0.4], "salto": 0.0, "pe": [0.09, 0.22, 0.0, 2.0], "pd": [-0.1, -0.17, 0.0, -44.0]}],
		[0.19, {"q": [0.02, -0.17, 0.13], "qg": 18.0, "tg": 16.0, "ti": 10.0, "tl": 4.0, "cg": 0.0, "m": [-4.0, -30.0, 0.66], "a": [4.0, 24.0], "e": [0.1, 0.02, 0.36], "pd": [-0.1, -0.16, 0.1, -2.0]}],
		[0.26, {"q": [0.04, 0.0, 0.12], "qg": 34.0, "tg": 42.0, "ti": -10.0, "tl": 9.0, "ci": -10.0, "m": [10.0, 54.0, 0.68], "a": [12.0, 84.0], "salto": 0.04, "e": [0.16, -0.14, 0.14], "pd": [-0.1, -0.13, 0.14, 8.0]}],
		[0.38, {"q": [0.02, -0.02, 0.05], "qg": 18.0, "tg": 20.0, "ti": -8.0, "tl": 4.0, "m": [-8.0, 60.0, 0.64], "a": [4.0, 88.0], "salto": 0.0, "e": [0.06, 0.02, 0.36]}],
		[0.8, ge]])
	# marreta: o punho que subiu espera o outro, os dois se juntam no alto e o peso todo cai na frente dos pés
	mov.call("rocha_marreta", {"acerto": 0.29, "prox": 0.52, "volta": 0.5, "dur": 1.0, "mao": "duas", "crava": 0.12}, [
		[0.0, _com(ge, {"q": [0.02, -0.02, 0.05], "qg": 18.0, "tg": 20.0, "ti": -8.0, "tl": 4.0, "ci": -10.0, "m": [-8.0, 60.0, 0.64], "a": [4.0, 88.0], "e": [0.06, 0.02, 0.36], "pd": [-0.1, -0.13, 0.14, 8.0]})],
		[0.08, {"q": [0.0, -0.08, -0.03], "qg": 4.0, "tg": 4.0, "ti": -10.0, "tl": 0.0, "m": [-24.0, 70.0, 0.6], "a": [0.0, 90.0], "salto": 0.0, "e": [0.0, 0.5, 0.2], "pe": [0.09, 0.2, 0.03, 6.0], "pd": [-0.1, -0.12, 0.08, -8.0]}],
		[0.17, {"e": [0.0, 0.62, 0.0]}],
		[0.19, {"q": [0.0, 0.06, -0.08], "qi": -8.0, "qg": 0.0, "tg": 0.0, "ti": -26.0, "ci": -4.0, "m": [-50.0, 78.0, 0.64], "a": [0.0, 120.0], "salto": 0.16, "pe": [0.08, 0.06, 0.16, 6.0], "pd": [-0.1, -0.16, 0.2, -8.0]}],
		[0.22, {"e": [-0.02, 0.4, 0.46]}],
		[0.24, {"m": [-17.0, 42.0, 0.67], "ti": 8.0}],
		[0.27, {"e": [-0.01, -0.54, 0.36]}],
		[0.29, {"q": [0.0, -0.44, 0.13], "qi": 24.0, "ti": 58.0, "ci": 10.0, "m": [-22.0, -60.0, 0.69], "a": [0.0, -40.0], "salto": 0.0, "pe": [0.13, 0.26, 0.0, 16.0], "pd": [-0.11, -0.22, 0.07, -16.0]}],
		[0.35, {"q": [0.0, -0.5, 0.14], "ti": 64.0}],
		[0.52, {"q": [0.0, -0.46, 0.11], "ti": 56.0, "ci": -6.0, "e": [0.04, -0.4, 0.35], "pe": [0.13, 0.26, 0.0, 16.0], "pd": [-0.11, -0.22, 0.07, -16.0]}],
		[1.0, ge]])
	for forte in [false, true]:
		# palmas: planta os pés, abre os braços até atrás do corpo, pisa na frente e as duas palmas de pedra se fecham;
		# a carregada bate a palma no ar e desce os dois punhos no chão
		var qs: Array = [
			[0.0, ge],
			[0.12, {"q": [0.0, -0.2, 0.03], "qg": 0.0, "tg": 0.0, "ti": 24.0, "ci": 6.0, "m": [-32.0, -30.0, 0.38], "a": [0.0, 20.0], "e": [0.02, -0.22, 0.3], "salto": 0.0, "pe": [0.06, 0.2, 0.0, 8.0], "pd": [-0.06, -0.17, 0.0, -40.0]}],
			[0.33, {"q": [0.0, -0.12, -0.13], "qi": -8.0, "ti": -26.0, "ci": -4.0, "m": [-116.0, 12.0, 0.76], "a": [-116.0, 12.0], "e": [0.5, 0.12, -0.28], "pe": [0.06, 0.2, 0.0, 8.0], "pd": [-0.06, -0.17, 0.0, -44.0]}],
			[0.385, {"q": [0.0, -0.17, 0.02], "qi": 0.0, "ti": -8.0, "m": [-98.0, 4.0, 0.78], "a": [-98.0, 4.0], "e": [0.54, 0.02, -0.04], "pe": [0.1, 0.36, 0.1, 12.0]}]]
		if not forte:
			qs.append_array([
				[0.435, {"e": [0.16, -0.05, 0.54]}],
				[0.45, {"q": [0.0, -0.24, 0.15], "qi": 6.0, "ti": 18.0, "ci": 4.0, "m": [-30.0, -5.0, 0.74], "a": [-10.0, 0.0], "pe": [0.12, 0.44, 0.0, 12.0], "pd": [-0.12, -0.17, 0.06, -24.0]}],
				[0.475, {"e": [0.0, -0.08, 0.6]}],
				[0.49, {"q": [0.0, -0.29, 0.2], "qi": 9.0, "ti": 30.0, "m": [-17.0, -7.0, 0.69], "a": [0.0, 0.0]}],
				[0.65, {"q": [0.0, -0.33, 0.22], "qi": 12.0, "ti": 36.0, "m": [-16.0, -12.0, 0.7], "e": [0.05, -0.12, 0.6], "pe": [0.12, 0.44, 0.0, 12.0], "pd": [-0.12, -0.17, 0.06, -24.0]}],
				[0.76, {"q": [0.0, -0.24, 0.09], "qi": 4.0, "ti": 24.0, "pe": [0.09, 0.33, 0.11, 9.0]}],
				[0.8, {"m": [-28.0, -8.0, 0.64], "e": [0.16, -0.08, 0.54]}],
				[0.87, {"q": [0.0, -0.17, 0.02], "qi": 0.0, "ti": 16.0, "pe": [0.05, 0.21, 0.0, 6.0], "pd": [-0.06, -0.17, 0.03, -34.0]}],
				[0.94, {"m": [-26.0, -10.0, 0.61], "e": [0.14, -0.1, 0.52]}],
				[1.45, ge]])
			mov.call("rocha_palmas", {"acerto": 0.46, "segura": 0.33, "prox": 0.94, "volta": 0.88, "dur": 1.45, "anda": 0.0, "mao": "duas"}, qs)
		else:
			qs.append_array([
				[0.44, {"e": [0.0, 0.16, 0.56]}],
				[0.46, {"q": [0.0, -0.1, 0.1], "qi": 2.0, "ti": 4.0, "ci": 0.0, "m": [-17.0, 14.0, 0.67], "a": [0.0, 20.0], "salto": 0.08, "pe": [0.12, 0.36, 0.14, 12.0], "pd": [-0.15, -0.3, 0.16, -20.0]}],
				[0.5, {"e": [0.0, 0.52, 0.26]}],
				[0.52, {"q": [0.0, 0.0, 0.03], "ti": -12.0, "m": [-26.0, 62.0, 0.63], "a": [0.0, 60.0], "salto": 0.22}],
				[0.555, {"e": [0.0, 0.2, 0.54]}],
				[0.575, {"m": [-17.0, 18.0, 0.68], "ti": 16.0}],
				[0.605, {"e": [-0.01, -0.55, 0.36]}],
				[0.62, {"q": [0.0, -0.5, 0.16], "qi": 28.0, "ti": 62.0, "ci": 12.0, "m": [-22.0, -62.0, 0.69], "a": [0.0, -50.0], "salto": 0.0, "pe": [0.13, 0.31, 0.0, 16.0], "pd": [-0.12, -0.24, 0.07, -20.0]}],
				[0.68, {"q": [0.0, -0.56, 0.17], "ti": 68.0}],
				[1.02, {"q": [0.0, -0.52, 0.15], "ti": 60.0, "ci": -10.0, "e": [0.05, -0.35, 0.35], "pe": [0.13, 0.31, 0.0, 16.0], "pd": [-0.12, -0.24, 0.07, -20.0]}],
				[1.6, ge]])
			mov.call("rocha_palmas_forte", {"acerto": 0.62, "segura": 0.33, "prox": 1.05, "volta": 1.0, "dur": 1.6, "anda": 0.0, "mao": "duas", "crava": 0.12}, qs)


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	var pal := _viva(g.pal)
	match g.nome:
		"rocha_direto":
			_lasca_do_punho(g, pal)
		"rocha_cruzado":
			_estilha_de_lado(g, pal)
		"rocha_gancho":
			_placas_do_gancho(g, pal)
		"rocha_marreta":
			_lajes_que_pulam(g, pal)
		"rocha_palmas":
			_palmas(g, pal)
		_:
			_pilares(g, pal)


## Direto: a rocha rebenta dos nós dos dedos em leque, do tamanho do que o soco fere, e se parte no alvo.
static func _lasca_do_punho(g, pal: Dictionary) -> void:
	var punho: Vector3 = g.arma_no_acerto()[1]
	var chao: Vector3 = g.no_chao(punho)
	var comp: float = maxf(0.7, g.alcance + 0.1 - (punho - g.pe).dot(g.frente))
	var l: Array = []
	# [para o lado (rad), para cima (rad), comprimento, grossura]
	for v in [[0.0, 0.03, 1.0, 0.56], [0.36, 0.3, 0.7, 0.42], [-0.38, 0.1, 0.64, 0.42], [0.86, 0.16, 0.46, 0.34], [-0.78, 0.4, 0.42, 0.34]]:
		var d: Vector3 = g.frente.rotated(CIMA, v[0] + randf_range(-0.05, 0.05))
		# a malha do espinho tem um terço de raiz para trás do pé: sem descontar, ela atravessa o peito de quem bate
		var alto: float = comp * v[2] / 1.34
		l.append({"malha": "espinho_%d" % (1 + l.size() % 3), "pos": chao + d * 0.35 * alto * cos(v[1]), "acima": punho.y - chao.y + 0.35 * alto * sin(v[1]), "esc": Vector3(v[3], alto, v[3]),
				"pende": d / tan(v[1]), "giro": randf() * TAU, "vem": Vector3.ZERO, "entra": 0.01, "fica": 0.075, "fim": "some", "cai": 0.04})
	_brota(M.pecas(g.raiz, l, pal, {"calor": 0.9, "esfria": 0.22, "sombra": false}), g.p.corpo.punho, g.frente * 0.1, punho, 0.045, 0.14)
	# parte-se antes de o punho voltar: pedra parada no ar, longe da luva, seria de ninguém
	M.estilhacos(g.raiz, punho + g.frente * comp * 0.6, 0.32, pal, {"qtd": 14, "tam": 0.14, "vel": 3.6, "dir": g.frente * 1.3, "alto": 0.5, "vida": 0.8, "atraso": 0.075, "chao": g.pe.y})
	M.faiscas(g.raiz, punho + g.frente * 0.3, 0.4, pal, {"qtd": 7, "dir": g.frente, "vida": 0.3})


## Cruzado: o punho atravessa uma laje na altura do rosto; os cacos saem voando para o lado do golpe e o pó marca a volta.
static func _estilha_de_lado(g, pal: Dictionary) -> void:
	var punho: Vector3 = g.arma_no_acerto()[1]
	var alto: float = punho.y - g.pe.y
	_no_ar(_poeira(g.raiz, g.pe, 1.0, pal, {"qtd": 7, "tam": 0.55, "alfa": 0.55, "arco": 1.0, "rumo": g.frente, "de": g.alcance * 0.5, "anda": g.alcance * 0.4, "sobe": 0.2, "dura": 0.4}), alto - 0.3)
	var l: Array = []
	for i in 7:
		var k := i / 6.0
		var d: Vector3 = g.frente.rotated(CIMA, lerpf(0.75, -0.55, k))
		var foge: Vector3 = d.rotated(CIMA, -PI * 0.5)
		var t := lerpf(0.2, 0.36, sin(PI * k)) * randf_range(0.75, 1.2)
		l.append({"malha": "caco_%d" % (i % 3), "pos": g.no_chao(g.pe + d * g.alcance * randf_range(0.5, 0.72)), "acima": alto - 0.3 + randf_range(-0.14, 0.14), "esc": Vector3(t, t * 1.1, t * 0.9),
				"giro": atan2(d.x, d.z), "pende": foge * randf_range(0.3, 1.1), "vem": -foge * 0.35, "entra": 0.02, "atraso": 0.007 * i, "fica": 0.0, "fim": "solta",
				"vel": foge * randf_range(3.6, 7.0) + d * randf_range(0.6, 3.0) + CIMA * randf_range(0.0, 2.4)})
	_engole(M.pecas(g.raiz, l, pal, {"calor": 0.6, "esfria": 0.3, "sombra": false}), 0.75)


## Gancho: o chão sobe atrás do punho; as placas se levantam em meio-arco, da ponta para o meio, e tombam para fora.
static func _placas_do_gancho(g, pal: Dictionary) -> void:
	var l: Array = []
	var n := 5
	for i in n:
		var k := float(i) / (n - 1)
		var d: Vector3 = g.frente.rotated(CIMA, lerpf(-0.95, 0.95, k))
		var h := lerpf(0.5, 0.95, sin(PI * k)) * randf_range(0.92, 1.1)
		l.append({"malha": "caco_%d" % (i % 3), "pos": g.no_chao(g.pe + d * g.alcance * 0.8), "acima": -0.05, "esc": Vector3(h * 0.85, h, h * 0.8), "giro": atan2(d.x, d.z) + randf_range(-0.15, 0.15),
				"pende": d * randf_range(0.25, 0.42), "entra": 0.07, "atraso": 0.018 * absf(i - 2), "fica": randf_range(0.12, 0.2), "fim": "tomba", "rumo": d, "cai": 0.26})
	_engole(M.pecas(g.raiz, l, pal, {"calor": 0.9, "esfria": 0.45}), 0.62)
	M.sulco(g.raiz, g.pe, g.frente, g.alcance * 0.7, 1.05, -1.05, 0.5, pal, {"abre": 0.08, "vida": 1.1, "abertura": 0.7, "brilho": 0.45, "esfria": 0.35})
	M.estilhacos(g.raiz, g.adiante(g.alcance * 0.7), 0.5, pal, {"qtd": 9, "tam": 0.12, "vel": 4.4, "alto": 1.3, "vida": 1.0})
	_poeira(g.raiz, g.adiante(g.alcance * 0.55), 0.8, pal, {"qtd": 7, "arco": 1.2, "rumo": g.frente, "tam": 0.5, "alfa": 0.4, "sobe": 1.2})


## Marreta: os dois punhos no chão e as lajes em volta saltam deitadas, primeiro as de perto, depois as da beira.
static func _lajes_que_pulam(g, pal: Dictionary) -> void:
	var o: Vector3 = g.cai(0.03, 0.8)
	G._impacto(g, o, 1.0, {"peso": 0.5, "lajes": false, "cratera": false, "petalas": false, "poeira": false, "clarao": M._com(G.CHAO, {"luz": 1.0, "tinge": 0.5, "brilho": 0.3})})
	M.cratera(g.raiz, o, g.alcance * 0.8, pal, {"abre": 0.1, "vida": 1.5, "abertura": 0.45, "brilho": 0.6, "esfria": 0.4})
	var l: Array = []
	for anel in 2:
		var n: int = [6, 9][anel]
		for i in n:
			var d: Vector3 = g.frente.rotated(CIMA, TAU * (i + 0.5 * anel + randf_range(-0.16, 0.16)) / n)
			var t: float = [0.44, 0.56][anel] * randf_range(0.8, 1.2)
			l.append({"malha": "lasca_%d" % (i % 2), "pos": g.no_chao(g.pe + d * g.alcance * [0.46, 0.86][anel] * randf_range(0.94, 1.06)), "acima": 0.06, "esc": Vector3(t * 1.5, t * 0.36, t * 1.15),
					"pende": d * randf_range(-0.2, 0.3), "giro": atan2(d.x, d.z) + randf_range(-0.4, 0.4), "vem": Vector3(0, -0.2, 0), "entra": 0.04, "atraso": 0.075 * anel + randf() * 0.02, "fica": 0.01, "fim": "solta",
					"vel": CIMA * randf_range(4.6, 6.4) + d * randf_range(0.5, 1.4)})
	var lajes := M.pecas(g.raiz, l, pal, {"calor": 0.7, "esfria": 0.5})
	if lajes != null:
		for e: Dictionary in lajes.lista:
			e["roda"] *= 0.3  # pousam deitadas: girando solto, paravam de pé feito lápide
	_engole(lajes, 0.85)
	_poeira(g.raiz, g.pe, g.alcance * 0.8, pal, {"qtd": 14, "tam": 0.7, "alfa": 0.42, "atraso": 0.05})


## Palmas: duas mãos de rocha brotam dos lados do alvo e o apertam; o ar que sai varre o arco da frente.
static func _palmas(g, pal: Dictionary) -> void:
	var raiz: Node = g.raiz
	var presa := _presa(g)
	var o: Vector3 = presa[0]
	var lado: Vector3 = CIMA.cross(presa[1])
	Palmas.bater(raiz, o, presa[1], pal, 1.02, presa[2])
	M.fenda(raiz, o + lado * 1.7, o - lado * 1.7, 0.5, pal, {"abre": 0.05, "vida": 1.5, "abertura": 0.75, "brilho": 0.5, "esfria": 0.45})
	_poeira(raiz, g.pe, g.alcance, pal, {"qtd": 14, "arco": 1.3, "rumo": g.frente, "de": 1.1, "anda": g.alcance - 1.5, "tam": 0.7, "alfa": 0.55, "sobe": 0.3, "dura": 0.6, "atraso": Palmas.FECHA})
	C.depois(raiz, Palmas.FECHA, func() -> void:
		# o instante em que elas se encontram: pó, faíscas e lascas espirram pela fresta
		_poeira(raiz, o, 1.0, pal, {"qtd": 8, "tam": 0.6, "alfa": 0.45, "sobe": 1.3})
		M.faiscas(raiz, o + CIMA * 1.6, 0.7, pal, {"qtd": 12, "dir": CIMA * 0.6, "vida": 0.4})
		M.estilhacos(raiz, o + CIMA * 1.4, 0.45, pal, {"qtd": 11, "tam": 0.15, "vel": 4.6, "alto": 0.8, "vida": 1.0, "chao": o.y})
		M.clarao(raiz, o, 1.0, pal, M._com(G.CHAO, {"luz": 1.6, "dura": 0.22, "tinge": 0.3, "brilho": 0.12})))
	C.depois(raiz, Palmas.SEGURA, func() -> void:
		_poeira(raiz, o, 1.1, pal, {"qtd": 6, "tam": 0.65, "alfa": 0.45})
		M.estilhacos(raiz, o + CIMA * 1.3, 0.6, pal, {"qtd": 11, "tam": 0.2, "vel": 2.4, "alto": 0.6, "vida": 0.9, "chao": o.y}))


## Onde as palmas se fecham: em quem está mais à mão dentro do que o golpe fere, sem engolir o corpo dele; sem ninguém (ou
## num colosso, que não cabe entre elas), na frente. Devolve [ponto no chão, direção até ele, meia largura do que elas apertam].
static func _presa(g) -> Array:
	var longe: float = g.alcance * 0.65
	var r := [g.adiante(longe), g.frente, 0.0]
	var menos := INF
	for e in g.p.inimigos() if g.p.has_method("inimigos") else []:
		if not is_instance_valid(e) or e.get("dead") == true or e.get("hit_radius") == null:
			continue
		var d: Vector3 = (e as Node3D).global_position - g.pe
		d.y = 0.0
		var dist := d.length()
		var corpo := float(e.get("hit_radius"))
		if dist < 0.2 or dist - corpo > g.alcance or d.dot(g.frente) < dist * 0.4:
			continue
		var custo := absf(dist - longe) + 2.0 * (1.0 - d.dot(g.frente) / dist)
		if custo < menos:
			menos = custo
			if corpo > 1.1:
				r = [g.adiante(longe), g.frente, 0.6]
			else:
				r = [g.no_chao(g.pe + d / dist * clampf(dist, 1.3, g.alcance - 0.2)), d / dist, minf(corpo * 0.85, 0.65)]
	return r


## Palmas carregada: o soco duplo no chão levanta duas mãos enormes com o jogador na palma: de cada lado quatro dedos de
## blocos e, atrás, o polegar baixo e grosso. Eles se fecham para dentro e afundam; perto dele o chão só estufa.
static func _pilares(g, pal: Dictionary) -> void:
	var o: Vector3 = g.cai(0.03, 0.8)
	G._impacto(g, o, 1.5, {"peso": 0.9, "lajes": false, "cratera": false, "petalas": false, "poeira": false, "estilhacos": {"qtd": 12}, "faiscas": {"qtd": 14},
			"clarao": M._com(G.CHAO, {"luz": 1.6, "tinge": 0.5, "brilho": 0.3})})
	M.cratera(g.raiz, g.pe, g.alcance * 0.62, pal, {"abre": 0.1, "vida": 1.2, "abertura": 0.32, "brilho": 0.5, "esfria": 0.5})
	var l: Array = []
	for i in 10:
		var dedo := i % 5
		var d: Vector3 = g.frente.rotated(CIMA, (1.0 if i < 5 else -1.0) * (float([0.42, 0.86, 1.3, 1.74, 2.6][dedo]) + randf_range(-0.04, 0.04)))
		var h: float = [0.92, 1.12, 1.06, 0.86, 0.72][dedo] * randf_range(0.95, 1.05)
		var gordo := 1.3 if dedo == 4 else 1.0
		var quando := 0.05 + 0.018 * dedo + randf() * 0.01
		var fica := randf_range(0.36, 0.44)
		# [largura, comprimento, altura do pé, quanto sai para fora, quanto pende para fora]
		for v in [[0.7, 0.84, -0.14, 0.0, 0.16], [0.6, 0.72, 0.6, 0.1, -0.02], [0.48, 0.62, 1.2, 0.0, -0.6]]:
			var b: float = v[0] * gordo * randf_range(0.93, 1.07)
			l.append({"malha": "bloco", "pos": g.no_chao(g.pe + d * g.alcance * 0.86) + d * float(v[3]) * h, "acima": v[2] * h, "esc": Vector3(b, v[1] * h, b * 0.9), "giro": atan2(d.x, d.z) + randf_range(-0.12, 0.12),
					"pende": d * float(v[4]) + d.cross(CIMA) * randf_range(-0.06, 0.06), "vem": Vector3(0, -2.3 * h, 0), "entra": 0.1, "atraso": quando, "fica": fica, "balanca": d * -0.5})
	for i in 7:
		var d: Vector3 = g.frente.rotated(CIMA, TAU * (i + randf_range(-0.2, 0.2)) / 7.0)
		var b := randf_range(0.32, 0.52)
		l.append({"malha": "bloco", "pos": g.no_chao(g.pe + d * g.alcance * randf_range(0.46, 0.6)), "acima": -b * 0.45, "esc": Vector3(b * 1.2, b, b), "giro": randf() * TAU, "pende": d * randf_range(0.2, 0.7), "entra": 0.07,
				"atraso": 0.01 + randf() * 0.03, "fica": randf_range(0.25, 0.4)})
	M.pecas(g.raiz, l, pal, {"calor": 0.55, "esfria": 0.45})
	_poeira(g.raiz, g.pe, g.alcance * 0.85, pal, {"qtd": 16, "tam": 0.95, "alfa": 0.45, "atraso": 0.1})
	M.estilhacos(g.raiz, g.pe, g.alcance * 0.7, pal, {"qtd": 12, "tam": 0.17, "vel": 5.5, "atraso": 0.1, "vida": 1.1})


## O grupo cresce de `de` (a frente da luva no acerto) em `tempo` s e anda com a mão, `nos` à frente dela, por `vida` s: a
## rocha sai do punho em vez de atravessar o corpo, e não sobra parada no ar quando ele volta.
static func _brota(no: Node3D, mao: Node3D, nos: Vector3, de: Vector3, tempo: float, vida: float) -> void:
	if no == null:
		return
	var fora := no.global_position - de
	var por := func(t: float) -> void:
		var k := 1.0 - 0.8 * pow(1.0 - minf(t / tempo, 1.0), 3.0)
		var onde := mao.global_position + nos if t > 0.0 and is_instance_valid(mao) else de
		no.global_transform = Transform3D(Basis.from_scale(Vector3.ONE * k), onde + fora * k)
	por.call(0.0)
	no.create_tween().tween_method(por, 0.0, vida, vida)


## Pedra solta descansa pouco: em `quando` s o chão engole o grupo, para não tapar o aviso do próximo golpe do inimigo.
static func _engole(no: Node3D, quando: float) -> void:
	if no == null:
		return
	var tw := no.create_tween()
	tw.tween_interval(quando)
	tw.tween_property(no, "position:y", no.position.y - 0.8, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(no.queue_free)


## Poeira da cor da terra (a de vfx_malhas puxa para a cor do chão: na grama ficava verde-clara).
static func _poeira(raiz: Node, pos: Vector3, raio: float, pal: Dictionary, op: Dictionary) -> Node3D:
	return M.poeira(raiz, pos, raio, pal, M._com({"cor": (pal["fumaca"] as Color).darkened(0.08), "calor": 0.3}, op))


## A poeira nasce rente ao chão: esta fica a `alto` m dele, na altura do soco.
static func _no_ar(po: Node3D, alto: float) -> void:
	if po == null:
		return
	((po as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("segue", 0.0)
	po.position.y += alto


## Duas mãos de rocha (pulso, palma, quatro dedos e polegar) em volta de um ponto: saem do chão abertas, batem uma na
## outra (ou em quem ficou no meio, `vao` m para cada lado), apertam um instante e desabam bloco por bloco.
class Palmas extends Node3D:
	const FECHA := 0.06   # logo depois das luvas do jogador
	const SEGURA := 0.24  # não mais que isto: elas tapam quem apanhou
	const ACABA := 0.72
	var maos: Array = []
	var blocos: Array = []  # de cada mão, por bloco: [Transform3D em pé, velocidade, eixo, giro, atraso] da queda
	var m: ShaderMaterial
	var tam := 1.0
	var vao := 0.0
	var _t := 0.0

	static func bater(raiz: Node, pos: Vector3, frente: Vector3, pal: Dictionary, escala: float, meio: float = 0.0) -> void:
		if not C.ok(raiz):
			return
		var no := Palmas.new()
		no.name = "PalmasDePedra"
		no.tam = escala
		no.vao = meio / escala
		raiz.add_child(no)
		no.global_transform = Transform3D(Basis(CIMA.cross(frente), CIMA, frente), pos)
		no.m = M._mat("solto", pal, {})
		M._por_materia(no.m, pal, {}, raiz, pos)
		for s: float in [1.0, -1.0]:
			var pecas := _mao(s)
			var mm := M._multi(M._malha("bloco"), pecas.size())
			var cada: Array = []
			for i in pecas.size():
				mm.set_instance_transform(i, pecas[i])
				# desaba da ponta dos dedos para o pulso e para fora: quem apanhou reaparece logo
				cada.append([pecas[i], Vector3(s * randf_range(0.5, 1.9), randf_range(-0.3, 0.9), randf_range(-0.9, 0.9)), Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)).normalized(),
						randf_range(2.0, 7.0), maxf(0.0, 0.08 - 0.05 * pecas[i].origin.y) + randf() * 0.025])
			no.blocos.append(cada)
			var mi := M._no_multi(no, mm, no.m, AABB(Vector3(-2, -3, -2), Vector3(4, 7, 4)))
			if not C.baixa():
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			no.maos.append(mi)
		no._por()

	## Blocos de uma mão em pé: +X · `s` é o lado dela, a palma olha para o meio, os dedos para cima, o polegar para trás.
	static func _mao(s: float) -> Array:
		var r: Array = []
		var bota := func(pos: Vector3, esc: Vector3, dobra: float, abre: float) -> void:
			var b := Basis(Vector3.BACK, s * deg_to_rad(dobra + randf_range(-4.0, 4.0))) * Basis(Vector3.RIGHT, deg_to_rad(abre + randf_range(-3.0, 3.0))) * Basis(CIMA, randf_range(-0.07, 0.07))
			r.append(Transform3D(b * Basis.from_scale(esc * randf_range(0.95, 1.06)), Vector3(-s * pos.x, pos.y, pos.z)))
		bota.call(Vector3(-0.1, 0.12, 0.0), Vector3(0.5, 0.8, 0.72), 0.0, 0.0)
		bota.call(Vector3(-0.02, 0.8, 0.26), Vector3(0.4, 0.86, 0.54), 3.0, 3.0)
		bota.call(Vector3(0.0, 0.76, -0.26), Vector3(0.42, 0.8, 0.54), 3.0, -4.0)
		for i in 4:
			var z := -0.45 + 0.3 * i
			var h: float = [0.88, 1.0, 1.04, 0.86][i]
			var abre := z * 14.0
			bota.call(Vector3(0.02, 1.2 + 0.2 * h, z), Vector3(0.3, 0.5 * h, 0.25), 8.0, abre)
			bota.call(Vector3(0.14, 1.2 + 0.6 * h, z * 1.08), Vector3(0.25, 0.42 * h, 0.22), 34.0, abre)
		bota.call(Vector3(0.12, 0.92, -0.66), Vector3(0.28, 0.5, 0.28), 14.0, -38.0)
		bota.call(Vector3(0.2, 1.24, -0.84), Vector3(0.23, 0.36, 0.22), 22.0, -16.0)
		return r

	func _process(delta: float) -> void:
		_t += delta
		if _t > ACABA:
			queue_free()
			return
		_por()

	func _por() -> void:
		var sobe := clampf(_t / 0.05, 0.0, 1.0)
		sobe = 1.0 - (1.0 - sobe) * (1.0 - sobe)
		var fecha := clampf((_t - 0.015) / (FECHA - 0.015), 0.0, 1.0)
		fecha *= fecha
		var bate := maxf(0.0, _t - FECHA)
		var treme := sin(bate * 95.0) * exp(-bate * 16.0) * 0.05 if bate > 0.0 else 0.0
		for i in 2:
			var s := 1.0 - 2.0 * i
			var no: Node3D = maos[i]
			no.position = Vector3(s * (lerpf(1.55, 0.27 if vao <= 0.0 else 0.2 + vao, fecha) + treme), lerpf(-2.3, 0.0, sobe), 0.0) * tam
			no.rotation.z = -s * lerpf(0.42, -0.05 if vao <= 0.0 else 0.07, fecha)
			no.scale = Vector3.ONE * tam
			if _t > SEGURA:
				_desaba((maos[i] as MultiMeshInstance3D).multimesh, blocos[i])
		m.set_shader_parameter("calor", (0.2 if bate <= 0.0 else 0.12 + 0.7 * exp(-bate * 6.0)) * (1.0 - smoothstep(SEGURA, SEGURA + 0.12, _t)))

	## Cada bloco cai pelo próprio peso e o chão engole: não sobra entulho tapando a luta.
	func _desaba(mm: MultiMesh, cada: Array) -> void:
		for i in cada.size():
			var b: Array = cada[i]
			var tau := maxf(0.0, _t - SEGURA - float(b[4]))
			var x: Transform3D = b[0]
			mm.set_instance_transform(i, Transform3D(Basis(b[2], float(b[3]) * tau) * x.basis, x.origin + (b[1] as Vector3) * tau + Vector3(0, -11.0 * tau * tau, 0)))


# ---------------------------------------------------------------- passiva

## Casca de Pedra: placas saem do chão em volta do jogador, colam no corpo (ombros, peito, costas e coxas), ficam com
## um veio âmbar baixo enquanto a proteção dura e quebram no fim. Se a casca ainda está nele, só acende e dura mais.
static func _casca_pedra(e) -> void:
	var pal := _viva(e.pal)
	var q = load("res://scripts/vfx_habilidades.gd")._jogador(e)
	var dura: float = maxf(1.0, e.dur)
	_poeira(e.main, e.pos, 0.8, pal, {"qtd": 7, "tam": 0.45, "alfa": 0.4, "sobe": 0.7})
	if q == null:
		return
	var velha = (q as Node).get_node_or_null("CascaDePedra")
	if velha != null and not velha.is_queued_for_deletion():
		velha.renova(dura)
		return
	M.cratera(e.main, e.pos, 1.1, pal, {"abre": 0.1, "vida": 0.9, "abertura": 0.5, "brilho": 0.5})
	var c := Casca.new()
	c.name = "CascaDePedra"
	c.main = e.main
	c.q = q
	c.pal = pal
	c.dura = dura
	(q as Node).add_child(c)
	c.vestir()


class Casca extends Node:
	const VOA := 0.3
	var main
	var q
	var pal := {}
	var dura := 4.0
	var m: ShaderMaterial
	var placas: Array = []  # {no, onde (no osso), de (no chão, em volta do jogador), atraso, giro, colou}
	var presos: Array = []
	var _t := 0.0
	var _quente := 1.0
	var luz: K.Luz  # o veio âmbar baixo no corpo inteiro

	func renova(mais: float) -> void:
		dura = maxf(dura, _t + mais)
		_quente = 1.0

	func vestir() -> void:
		var corpo = q.get("corpo")
		if corpo == null or corpo.get("_sk") == null or corpo.punho == null:
			return
		m = M._mat("solto", pal, {"brilho": 1.5, "cor_miolo": Color(1.0, 0.68, 0.24)})
		M._por_materia(m, pal, {}, main, q.global_position)
		if not C.baixa() and q.get("visual") is Node:
			luz = K.acesa(q.get("visual"), pal, {"junto": true, "veios": 1.8, "beira": 2.4, "brilho": 0.9})
		var tronco: Vector3 = corpo._p("Spine2")
		_placa(corpo, "Spine2", tronco + Vector3(0.09, 0.0, 0.15), Vector3(0.25, 0.1, 1.0), CIMA, Vector3(0.26, 0.34, 0.14))
		_placa(corpo, "Spine2", tronco + Vector3(-0.1, -0.03, 0.15), Vector3(-0.3, 0.0, 1.0), Vector3(0.2, 1.0, 0.0), Vector3(0.24, 0.3, 0.14))
		_placa(corpo, "Spine2", tronco + Vector3(0.02, 0.0, -0.15), Vector3(0.0, 0.1, -1.0), Vector3(-0.15, 1.0, 0.0), Vector3(0.4, 0.44, 0.17))
		for s: float in [1.0, -1.0]:
			var nome := "Left" if s > 0.0 else "Right"
			var ombro: Vector3 = corpo._p(nome + "Arm")
			var ao_longo: Vector3 = ((corpo._p(nome + "ForeArm") as Vector3) - ombro).normalized()
			var fora := ao_longo.cross(Vector3(0, 0, -s)).normalized()
			_placa(corpo, nome + "Arm", ombro + ao_longo * 0.03 + fora * 0.085, fora - ao_longo * 0.45, -ao_longo, Vector3(0.36, 0.3, 0.18))
			if C.baixa():
				continue
			_placa(corpo, nome + "Arm", ombro + ao_longo * 0.17 + fora * 0.065, fora, -ao_longo, Vector3(0.25, 0.22, 0.13))
			var coxa: Vector3 = corpo._p(nome + "UpLeg")
			_placa(corpo, nome + "UpLeg", coxa + Vector3(0.075 * s, -0.17, 0.05), Vector3(s, 0.0, 0.5), CIMA, Vector3(0.21, 0.32, 0.12))

	## `pos`, `normal` e `cima` no espaço do modelo em descanso; `tam` em metros (largura, altura, grossura).
	func _placa(corpo, osso: String, pos: Vector3, normal: Vector3, cima: Vector3, tam: Vector3) -> void:
		var sk: Skeleton3D = corpo._sk
		var ba := BoneAttachment3D.new()
		ba.bone_name = sk.get_bone_name(corpo._o[osso])
		sk.add_child(ba)
		presos.append(ba)
		var z := normal.normalized()
		var x := cima.cross(z).normalized()
		var tr: Transform3D = Transform3D(corpo._b(osso), corpo._p(osso)).affine_inverse() * Transform3D(Basis(x, z.cross(x), z), pos)
		var esc: Vector3 = (corpo.punho as Node3D).basis.get_scale()
		var mi := MeshInstance3D.new()
		mi.mesh = M._malha("lasca_%d" % (placas.size() % 2))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		ba.add_child(mi)
		var a := TAU * placas.size() / 9.0 + randf() * 0.4
		placas.append({"no": mi, "onde": Transform3D(tr.basis * Basis.from_scale(esc * tam), tr.origin / corpo._k), "de": Vector3(cos(a), 0.0, sin(a)) * randf_range(0.95, 1.3),
				"atraso": 0.028 * placas.size(), "giro": randf_range(2.0, 4.0), "eixo": Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized(), "colou": false})

	func _process(delta: float) -> void:
		_t += delta
		_quente = maxf(0.0, _quente - delta / 0.7)
		if m != null:
			m.set_shader_parameter("calor", 0.2 + 0.05 * sin(_t * 3.0) + 0.3 * _quente)
		if is_instance_valid(luz):
			luz.forca(smoothstep(0.0, 0.3, _t) * (0.16 + 0.14 * _quente) * clampf((dura - _t) / 0.3, 0.0, 1.0))
		for p: Dictionary in placas:
			if p["colou"] or not is_instance_valid(p["no"]):
				continue
			var no: MeshInstance3D = p["no"]
			var k: float = clampf((_t - p["atraso"]) / VOA, 0.0, 1.0)
			no.visible = _t >= p["atraso"]
			if k >= 1.0:
				p["colou"] = true
				no.transform = p["onde"]
				continue
			# primeiro levanta do chão, depois corre para o corpo
			var alvo: Transform3D = (no.get_parent() as Node3D).global_transform * (p["onde"] as Transform3D)
			var chao: Vector3 = (q as Node3D).global_position + p["de"]
			var v := k * k * (3.0 - 2.0 * k)
			var pos := chao.lerp(alvo.origin, v * v) + CIMA * sin(PI * k) * 0.35
			no.global_transform = Transform3D(Basis(p["eixo"], (1.0 - v) * p["giro"]) * alvo.basis, pos)
		if _t >= dura:
			_quebra()

	func _quebra() -> void:
		var pe: Vector3 = (q as Node3D).global_position
		if C.ok(main) and not placas.is_empty():
			M.estilhacos(main, pe + CIMA * 1.05, 0.5, pal, {"qtd": 16, "tam": 0.12, "vel": 2.8, "alto": 0.7, "vida": 0.9, "chao": pe.y})
			M.poeira(main, pe + CIMA * 0.7, 0.5, pal, {"qtd": 5, "tam": 0.4, "alfa": 0.35, "cor": (pal["fumaca"] as Color).darkened(0.08), "calor": 0.3})
		name = "CascaFim"
		queue_free()

	func _exit_tree() -> void:
		if is_instance_valid(luz):
			luz.apagar()
		for ba in presos:
			if is_instance_valid(ba):
				ba.queue_free()


## A paleta do golpe com o veio âmbar e a pedra do lugar um tom mais clara: peças deste tamanho, escuras, viram silhueta.
static func _viva(pal: Dictionary) -> Dictionary:
	var r := _com(pal, AMBAR)
	r["materia_a"] = (pal["materia_a"] as Color).lerp(Color(0.36, 0.33, 0.3), 0.85)
	r["materia_b"] = (pal["materia_b"] as Color).lerp(Color(0.51, 0.47, 0.42), 0.8)
	r["queimado"] = Color(0.17, 0.125, 0.08)
	return r


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
