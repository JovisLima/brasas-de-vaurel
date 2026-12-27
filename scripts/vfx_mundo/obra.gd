## Obra e vila: o que se vê quando uma construção nasce, melhora, é consertada, apanha e cai, e tudo o que o Sino-Brasa faz
## (badalada, nível, cura, bênção, onda de proteção). Só visual, montado com as peças de vfx_malhas.gd (M), vfx_cortes.gd (K) e
## vfx_camadas.gd (C). `raiz`: main ou um nó dele. O que é da vila brilha no âmbar do sino; madeira e pedra soltam a própria
## matéria. Cada momento tem a sua silhueta: a planta de luz que sobe (nasce), a cinta que veste a torre (melhora), as rachas que
## se fecham (conserto), as toras que tombam (queda), os cascos de sino que se abrem (badalada).
## Palco: tests/palco_mundo.tscn, com os nomes de `MOSTRA`.
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

## Luz do Sino-Brasa.
const SINO := {"nucleo": Color(1.0, 0.93, 0.74), "energia": Color(1.0, 0.6, 0.2), "borda": Color(0.36, 0.13, 0.03),
	"fumaca": Color(0.36, 0.3, 0.25), "acento": Color(1.0, 0.78, 0.36), "materia": "pedra"}
## Matéria das obras: a luz é a mesma, o corpo é o da coisa (escuro, claro e quina).
const CORPOS := {
	"madeira": {"materia": "pedra", "materia_a": Color(0.15, 0.085, 0.045), "materia_b": Color(0.5, 0.33, 0.19), "materia_c": Color(0.74, 0.55, 0.34),
		"fumaca": Color(0.42, 0.34, 0.26)},
	"pedra": {"materia": "pedra", "materia_a": Color(0.17, 0.16, 0.15), "materia_b": Color(0.54, 0.5, 0.45), "materia_c": Color(0.72, 0.68, 0.6),
		"fumaca": Color(0.44, 0.41, 0.37)},
	"ferro": {"materia": "bronze", "materia_a": Color(0.12, 0.12, 0.13), "materia_b": Color(0.42, 0.42, 0.45), "materia_c": Color(0.75, 0.75, 0.8)},
	"bronze": {"materia": "bronze"},
}
const PO_MADEIRA := Color(0.72, 0.58, 0.42)
const PO_PEDRA := Color(0.72, 0.68, 0.61)

const MOSTRA := ["ergue", "ergue_muro", "ergue_serraria", "arma", "melhora", "conserta", "apanha", "apanha_pedra", "cai", "cai_muro",
	"portaria", "badalada", "badalada_fraca", "nivel", "reforja", "cura", "bencao", "pulso", "apanha_sino", "promove", "levanta",
	"levanta_aliado", "armadilha", "apaga", "golpe_npc", "muralha_volta"]

## Golpes na vila: um por alvo a cada `ESPERA` ms e no máximo `JUNTOS` em 120 ms, porque a horda bate em vários muros ao mesmo tempo.
const ESPERA := 240
const JUNTOS := 4
const LONGE := 75.0  # m da câmera: daí em diante a lasca não se vê
static var _ultimo := {}
static var _janela := Vector2i.ZERO  # início (ms) e quantos já saíram nela


# ---------------------------------------------------------------- obra

## Construção que nasce: a planta se risca no chão em luz, uma cinta de luz sobe por ela levando as peças, três marteladas e a
## poeira do assento. `meio`: metade da planta (x, z), m; `giro`: o dela; `materia`: "madeira" ou "pedra".
static func ergue(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0, materia: String = "madeira") -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var po: Color = PO_PEDRA if materia == "pedra" else PO_MADEIRA
	var raio := maxf(meio.x, meio.y)
	var b := Basis(Vector3.UP, giro)
	var fora := meio + Vector2.ONE * 0.22
	K.linhas(raiz, pos, [_planta(fora, giro)], SINO, {"largo": 0.075, "risca": 0.18, "segura": 0.55, "some": 0.45, "afina": 0.0, "segue": true, "ordem": -1.0})
	# a cinta que levanta as paredes
	K.linhas(raiz, pos, [_planta(fora, giro, 0.16)], SINO, {"largo": 0.17, "fita": 1.0, "risca": 0.12, "segura": 0.42, "some": 0.26, "afina": 0.0, "sobe": altura * 1.02, "atraso": 0.08})
	var cantos: Array = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]:
		var p := b * Vector3(c.x * fora.x, 0.02, c.y * fora.y)
		cantos.append([p, p + Vector3(0, altura * 0.5, 0), p + Vector3(0, altura * 1.04, 0)])
	K.linhas(raiz, pos, cantos, SINO, {"largo": 0.035, "risca": 0.42, "segura": 0.12, "some": 0.3, "afina": 0.1, "intervalo": 0.04, "atraso": 0.1})
	M.clarao(raiz, pos, raio * 2.0, SINO, {"dura": 0.75, "tinge": 0.55, "escurece": 0.35, "luz": 2.0, "altura": altura * 0.5})
	M.poeira(raiz, pos, raio * 1.5, pal, {"qtd": 12, "tam": 0.5 + raio * 0.28, "de": raio * 1.15, "anda": 0.7 + raio * 0.4, "sobe": 0.45, "dura": 0.85, "alfa": 0.5, "cor": po, "calor": 0.5})
	# as peças vêm do chão em volta e encostam na obra; onde encostam, martela
	var lista: Array = []
	var qtd := C.n(clampi(int((meio.x + meio.y) * 1.6 + altura), 6, 11))
	var g := randf() * TAU
	for i in qtd:
		var a := g + TAU * (i + randf_range(-0.2, 0.2)) / qtd
		var d := Vector3(sin(a), 0, cos(a))
		var parede := minf(meio.x / maxf(absf(d.x), 0.01), meio.y / maxf(absf(d.z), 0.01))
		var alto := altura * lerpf(0.08, 0.82, fposmod(i * 0.618, 1.0))
		var rumo := b * d
		var quando := 0.07 + 0.46 * alto / maxf(altura, 0.1)
		var p := _peca_de_obra(materia, i, raio)
		p.merge({"pos": pos + rumo * (parede + 0.1), "acima": alto, "giro": _de_frente(rumo) + float(p.get("giro", 0.0)), "vem": rumo * randf_range(1.7, 2.6) + Vector3(0, randf_range(0.5, 1.5) - alto * 0.55, 0),
				"entra": 0.2, "fica": 0.16, "fim": "some", "cai": 0.12, "atraso": quando}, true)
		lista.append(p)
		if i % maxi(1, qtd / 3) == 0:
			_martela(raiz, pos + rumo * (parede + 0.25) + Vector3(0, alto + 0.1, 0), rumo, 0.8 + raio * 0.2, quando + 0.17)
	M.pecas(raiz, lista, pal, {"calor": 0.55, "esfria": 0.9})
	# assenta: o baque empurra o pó rente ao chão e a luz da cinta estala no alto
	M.onda(raiz, pos, Vector3.RIGHT, raio * 0.9, raio * 2.1 + 0.8, PI, pal, {"vel": 5.5 + raio, "altura": 0.42 + raio * 0.12, "fio": 0.35, "corpo": 0.7, "cor": po, "atraso": 0.62})
	_brilha(raiz, pos + Vector3(0, altura * 1.02, 0), 0.65 + raio * 0.25, {"dura": 0.34, "atraso": 0.6})
	M.faiscas(raiz, pos + Vector3(0, altura, 0), 0.8, SINO, {"qtd": 9, "vel": 4.2, "alto": 0.8, "vida": 0.6, "largo": 0.035, "gravidade": 11.0, "atraso": 0.6})


## Armadilha ou laço posto no chão: a volta se risca e aperta, uma martelada na estaca e a poeira.
static func arma(raiz: Node, pos: Vector3, raio: float, ferro: bool = true) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo("ferro" if ferro else "madeira")
	K.linhas(raiz, pos, [_volta(raio * 1.7, 0.06)], SINO, {"largo": 0.06, "risca": 0.22, "segura": 0.3, "some": 0.3, "afina": 0.0, "fecha": raio * 0.75, "segue": true})
	M.poeira(raiz, pos, raio, pal, {"qtd": 9, "tam": 0.5, "de": raio * 0.9, "anda": raio * 0.7, "sobe": 0.35, "dura": 0.7, "alfa": 0.5})
	M.clarao(raiz, pos, raio * 1.7, SINO, {"dura": 0.5, "tinge": 0.6, "luz": 1.4})
	for i in 2:
		var a := randf() * TAU
		var d := Vector3(sin(a), 0, cos(a))
		_martela(raiz, pos + d * raio * 0.75 + Vector3(0, 0.18, 0), d, 0.75, 0.16 + 0.17 * i)
	M.estilhacos(raiz, pos, raio * 0.6, pal, {"qtd": 5, "tam": 0.09, "vel": 3.4, "forma": "lasca" if ferro else "espinho", "vida": 0.9, "atraso": 0.16})


## Construção que sobe de nível: uma cinta de luz larga veste a obra do pé ao alto, duas fitas correm em volta e o topo abre em coroa.
static func melhora(raiz: Node, pos: Vector3, raio: float, altura: float) -> void:
	if not _pode(raiz):
		return
	var g := randf() * TAU
	var topo := pos + Vector3(0, altura, 0)
	K.circulo(raiz, pos, raio * 1.75, "sol", SINO, {"partes": 12, "abre": 0.2, "segura": 0.5, "some": 0.45, "enche": 0.22})
	M.clarao(raiz, pos, raio * 2.6, SINO, {"dura": 0.8, "tinge": 0.6, "luz": 2.4, "altura": altura * 0.6})
	K.linhas(raiz, pos, [_volta(raio * 1.22, 0.3)], SINO, {"largo": 0.3, "fita": 1.0, "risca": 0.1, "segura": 0.46, "some": 0.24, "afina": 0.0, "sobe": altura - 0.2, "gira": 0.3, "corpo": 0.8})
	K.linhas(raiz, pos, [_volta(raio * 1.3, 0.05)], SINO, {"largo": 0.05, "risca": 0.1, "segura": 0.4, "some": 0.22, "afina": 0.0, "sobe": altura * 1.04, "atraso": 0.12})
	K.linhas(raiz, pos, [K.helice(raio * 1.4, raio * 0.95, altura * 1.12, 1.15, g), K.helice(raio * 1.4, raio * 0.95, altura * 1.12, 1.15, g + PI)], SINO,
			{"largo": 0.075, "risca": 0.62, "rabo": 0.38, "segura": 0.0, "some": 0.16, "atraso": 0.04})
	M.poeira(raiz, pos, raio * 1.3, _corpo("pedra"), {"qtd": 10, "tam": raio * 0.6, "de": raio * 1.1, "anda": raio * 0.8, "sobe": 0.4, "dura": 0.8, "alfa": 0.42, "calor": 0.8})
	M.faiscas(raiz, pos + Vector3(0, altura * 0.5, 0), raio, SINO, {"qtd": 12, "vel": 3.0, "alto": 1.5, "vida": 0.6, "largo": 0.04, "de": raio * 1.1, "atraso": 0.2})
	# a coroa, quando a cinta chega em cima
	K.aro(raiz, Transform3D(Basis.IDENTITY, topo + Vector3(0, 0.05, 0)), raio * 0.7, raio * 1.75, SINO, {"largura": raio * 0.55, "pontas": 12.0, "segura": 0.08, "some": 0.42, "abaula": 0.5, "atraso": 0.5})
	_brilha(raiz, topo + Vector3(0, 0.35, 0), 0.9 + raio * 0.45, {"dura": 0.42, "atraso": 0.5, "comprida": 1.3})
	M.faiscas(raiz, topo, raio, SINO, {"qtd": 14, "vel": 4.6, "alto": 0.7, "vida": 0.85, "largo": 0.045, "gravidade": 10.0, "de": raio * 0.5, "atraso": 0.52})


## Conserto: três marteladas em lados trocados; em cada uma a racha acende do pé ao alto e se fecha, e as lascas voltam para o lugar.
static func conserta(raiz: Node, pos: Vector3, raio: float, altura: float, materia: String = "madeira") -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var g := randf() * TAU
	var rachas: Array = []
	var lista: Array = []
	for i in 3:
		var a := g + i * 2.2
		var d := Vector3(sin(a), 0, cos(a))
		var lado := Vector3(d.z, 0, -d.x)
		var quando := 0.06 + 0.2 * i
		var alto: float = altura * [0.34, 0.66, 0.5][i]
		var pontos: Array = []
		for j in 8:
			var y := lerpf(0.06, 0.9, j / 7.0)
			pontos.append(d * raio * 1.03 + lado * raio * (0.24 * (1.0 if j % 2 == 0 else -1.0) * randf_range(0.5, 1.1) + 0.12 * sin(i * 2.0 + y * 4.0)) + Vector3(0, altura * y, 0))
		rachas.append(pontos)
		_martela(raiz, pos + d * raio * 1.12 + Vector3(0, alto, 0), d, 1.15, quando)
		M.estilhacos(raiz, pos + d * raio + Vector3(0, alto, 0), 0.4, pal, {"qtd": 4, "tam": 0.13, "vel": 3.2, "dir": d * 0.8, "alto": 0.7, "vida": 0.9, "chao": pos.y,
				"forma": "espinho" if materia == "madeira" else "lasca", "atraso": quando})
		for k in 2:
			var p := _peca_de_obra(materia, i * 2 + k, raio * 0.8)
			p.merge({"pos": pos + d * raio * 1.04 + lado * raio * randf_range(-0.4, 0.4), "acima": alto * [0.5, 1.1][k], "giro": _de_frente(d) + float(p.get("giro", 0.0)),
					"vem": d * 1.3 + lado * randf_range(-0.8, 0.8) + Vector3(0, -alto * 0.4, 0), "entra": 0.16, "fica": 0.1, "fim": "some", "cai": 0.1, "atraso": maxf(0.0, quando - 0.13)}, true)
			lista.append(p)
	M.pecas(raiz, lista, pal, {"calor": 0.8, "esfria": 0.6})
	K.linhas(raiz, pos, rachas, SINO, {"largo": 0.06, "risca": 0.24, "segura": 0.14, "some": 0.42, "afina": 0.35, "intervalo": 0.2, "atraso": 0.06, "brilho": 1.3})
	M.clarao(raiz, pos, raio * 1.9, SINO, {"dura": 0.7, "tinge": 0.5, "luz": 1.8, "altura": altura * 0.4})
	M.poeira(raiz, pos, raio * 1.2, pal, {"qtd": 8, "tam": raio * 0.6, "de": raio, "anda": raio * 0.6, "sobe": 0.4, "dura": 0.8, "alfa": 0.4, "cor": PO_PEDRA if materia == "pedra" else PO_MADEIRA})
	_brilha(raiz, pos + Vector3(0, altura * 0.95, 0), 0.7 + raio * 0.2, {"dura": 0.3, "atraso": 0.66})


## A construção leva um golpe: lascas do que ela é feita saltam de volta para quem bateu. `raio`: do pé dela até a parede.
static func apanha(raiz: Node, no: Node3D, de: Vector3, materia: String, raio: float = 0.8, alto: float = 1.0) -> void:
	if no == null or not is_instance_valid(no) or not _pode(raiz) or not _cabe(no):
		return
	var pos := no.global_position
	var d := _plano(de - pos)
	var p := pos + d * raio + Vector3(0, alto, 0)
	var pal := _corpo(materia)
	var pau := materia == "madeira"
	M.estilhacos(raiz, p, 0.45, pal, {"qtd": 7, "tam": 0.2 if pau else 0.15, "vel": 3.8, "dir": d * 0.9, "alto": 0.75, "vida": 1.1, "chao": pos.y, "forma": "espinho" if pau else "lasca"})
	M.poeira(raiz, p - Vector3(0, 0.35, 0), 0.6, pal, {"qtd": 5, "tam": 0.42, "de": 0.12, "anda": 0.75, "sobe": 0.25, "dura": 0.55, "alfa": 0.6, "cor": PO_MADEIRA if pau else PO_PEDRA, "arco": 1.2, "rumo": d, "calor": 0.15})
	# o corte que ficou: um V curto que aponta para dentro da parede
	K.aro(raiz, K.de_frente(p + d * 0.06, d), 0.1, 0.52, pal, {"largura": 0.22, "pontas": 5.0, "segura": 0.03, "some": 0.16, "brilho": 0.5, "corpo": 0.8})
	if not pau:
		M.faiscas(raiz, p, 0.4, SINO, {"qtd": 5, "vel": 4.0, "dir": d, "vida": 0.28, "largo": 0.028})


## A construção cai. As peças grandes tombam para os lados, o resto desaba no lugar e a cortina de pó cobre o buraco que ficou.
## `brasas`: tinha fogo no alto (torre).
static func cai(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0, materia: String = "madeira", brasas: bool = false) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var pau := materia == "madeira"
	var po: Color = PO_MADEIRA if pau else PO_PEDRA
	var raio := maxf(meio.x, meio.y)
	var b := Basis(Vector3.UP, giro)
	var lista: Array = []
	# os quatro cantos: esteios que cedem um depois do outro
	var i := 0
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var d := (b * Vector3(c.x, 0, c.y)).normalized()
		var at := b * Vector3(c.x * meio.x * 0.82, 0, c.y * meio.y * 0.82)
		lista.append({"malha": "tambor", "pos": pos + at, "esc": Vector3(0.24, altura * randf_range(0.55, 0.8), 0.24) if pau else Vector3(0.42, altura * randf_range(0.35, 0.55), 0.42),
				"giro": randf() * TAU, "vem": Vector3.ZERO, "entra": 0.01, "fica": 0.02 + 0.07 * i, "balanca": d * 0.12, "fim": "tomba", "rumo": (d + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))).normalized(), "cai": 0.42 + altura * 0.03})
		i += 1
	# o que estava entre eles despenca girando
	var qtd := C.n(clampi(int(raio * 4.0 + altura), 7, 13))
	for j in qtd:
		var a := TAU * (j + randf_range(-0.3, 0.3)) / qtd
		var d := Vector3(sin(a), 0, cos(a))
		var parede := minf(meio.x / maxf(absf(d.x), 0.01), meio.y / maxf(absf(d.z), 0.01))
		var rumo := b * d
		var alto := altura * lerpf(0.15, 0.95, fposmod(j * 0.618 + 0.2, 1.0))
		var p := _peca_de_obra(materia, j, raio * 1.15)
		p.merge({"pos": pos + rumo * parede * 0.85, "acima": alto, "giro": _de_frente(rumo) + float(p.get("giro", 0.0)), "vem": Vector3.ZERO, "entra": 0.01, "fica": 0.03 + 0.14 * (1.0 - alto / altura),
				"fim": "solta", "vel": rumo * randf_range(1.6, 3.6) + Vector3(0, randf_range(0.2, 2.2), 0)}, true)
		lista.append(p)
	M.pecas(raiz, lista, pal, {"calor": 0.35 if brasas else 0.0, "esfria": 1.4})
	# o pó: estoura no pé, corre rente ao chão e fica um rolo grande por cima
	M.jato(raiz, pos, raio * 1.7, altura * 0.42, pal, {"cor": po, "pontas": "chama", "curva": 1.1, "abre": 0.22, "dura": 0.95, "cai": 0.45, "calor": 0.25 if brasas else 0.05, "alfa": 0.85, "atraso": 0.12})
	M.poeira(raiz, pos, raio * 2.0, pal, {"qtd": 18, "tam": raio * 1.05, "de": raio * 0.8, "anda": raio * 1.7, "sobe": altura * 0.28, "dura": 1.5, "alfa": 0.7, "cor": po, "calor": 0.2, "atraso": 0.1})
	M.onda(raiz, pos, Vector3.RIGHT, raio * 0.8, raio * 3.0 + 1.0, PI, pal, {"vel": 7.0 + raio, "altura": 0.55 + raio * 0.2, "fio": 0.2, "cor": po, "atraso": 0.42})
	M.estilhacos(raiz, pos + Vector3(0, altura * 0.35, 0), raio, pal, {"qtd": 16, "tam": 0.26 if pau else 0.24, "vel": 5.2, "vida": 1.7, "chao": pos.y, "forma": "espinho" if pau else "caco", "atraso": 0.06})
	if brasas:
		_brasas_no_chao(raiz, pos, raio, altura)


## O braseiro da torre que veio abaixo: as brasas saltam, quicam e apagam no chão.
static func _brasas_no_chao(raiz: Node, pos: Vector3, raio: float, altura: float) -> void:
	var alto := pos + Vector3(0, altura * 0.85, 0)
	M.estilhacos(raiz, alto, raio * 0.6, _com(SINO, {"materia": "magma"}), {"qtd": 12, "tam": 0.17, "vel": 5.0, "vida": 1.9, "chao": pos.y, "forma": "lasca"})
	M.faiscas(raiz, alto, raio, SINO, {"qtd": 20, "vel": 5.5, "alto": 0.7, "vida": 0.9, "largo": 0.05, "gravidade": 10.0})
	M.petalas(raiz, alto, raio * 1.3, altura * 0.3, SINO, {"pontas": "chama", "curva": 1.2, "dura": 0.42, "corpo": 0.8})
	M.clarao(raiz, pos, raio * 2.6, SINO, {"dura": 1.1, "tinge": 0.7, "luz": 3.0, "altura": altura * 0.4, "atraso": 0.3})
	var no := C.temporario(raiz, pos, "FumacaDaTorre", 3.4)
	C.depois(no, 0.45, func() -> void: C.fumaca(no, Vector3(0, 0.5, 0), raio * 0.7, 9, 1.9, [Color(0.16, 0.13, 0.12, 0.7), Color(0.3, 0.26, 0.23, 0.55)], [2.0, 1.0]))


## Pedra da portaria que bate no chão: chamado a cada baque da queda. `dir`: para fora da vila; `meia`: metade da largura; `forca` 0–1.
static func portaria(raiz: Node, pos: Vector3, dir: Vector3, meia: float = 5.5, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo("pedra")
	var d := _plano(dir)
	var lado := Vector3(d.z, 0, -d.x)
	for k: float in ([-0.72, 0.72, 0.0] if forca > 0.7 else [-0.85, 0.85]):
		var p := pos + lado * meia * k
		var r := (2.6 if k != 0.0 else 1.9) * lerpf(0.7, 1.0, forca)
		M.jato(raiz, p, r * 1.15, r * 1.25, pal, {"cor": PO_PEDRA, "pontas": "chama", "curva": 1.25, "abre": 0.2, "dura": 1.15, "cai": 0.5, "calor": 0.06, "alfa": 0.9, "atraso": absf(k) * 0.07})
		M.poeira(raiz, p, r * 1.6, pal, {"qtd": 12, "tam": r * 0.95, "de": r * 0.6, "anda": r * 1.7, "sobe": 1.7, "dura": 2.0, "alfa": 0.72, "cor": PO_PEDRA, "calor": 0.1, "atraso": absf(k) * 0.07})
		M.estilhacos(raiz, p + Vector3(0, 1.0, 0), r * 0.8, pal, {"qtd": 9, "tam": 0.42, "vel": 7.0, "dir": d * 0.35, "vida": 2.0, "chao": pos.y, "forma": "caco" if k == 0.0 else "lasca"})
	# o rolo de pó sai para os dois lados da passagem
	for s: float in [1.0, -1.0]:
		M.onda(raiz, pos - d * s * meia * 0.5, d * s, meia * 0.8, meia * (1.7 + 0.6 * forca), 0.85, pal, {"vel": 11.0, "altura": 1.5 + forca, "dentes": 0.8, "fio": 0.1, "cor": PO_PEDRA, "atraso": 0.08})
	M.clarao(raiz, pos, meia * 0.8, pal, {"raio2": meia * 1.25, "rumo": lado, "dura": 0.7, "tinge": 0.35, "escurece": 0.7, "luz": 0.0, "brilho": 0.4})
	if forca > 0.7:
		for k: float in [-0.6, 0.55]:
			_brasas_da_portaria(raiz, pos + lado * meia * k, d)


static func _brasas_da_portaria(raiz: Node, p: Vector3, d: Vector3) -> void:
	M.faiscas(raiz, p + Vector3(0, 3.4, 0), 1.2, SINO, {"qtd": 12, "vel": 5.5, "dir": d * 0.4, "alto": 0.5, "vida": 1.0, "largo": 0.06, "gravidade": 9.0})
	M.estilhacos(raiz, p + Vector3(0, 3.4, 0), 0.7, _com(SINO, {"materia": "magma"}), {"qtd": 7, "tam": 0.24, "vel": 4.5, "vida": 1.8, "chao": p.y, "forma": "lasca"})


## A muralha inteira melhora ou é consertada: uma luz corre a volta toda por cima dos muros, nos dois sentidos, a partir de `de`
## (ângulo). Um nó só, para os cinquenta trechos.
static func volta_na_muralha(raiz: Node, centro: Vector3, raio: float, altura: float, de: float = 0.0, conserto: bool = false) -> void:
	if not _pode(raiz):
		return
	var t := K.Efeitos._terreno(raiz)
	var pontos := [[], []]
	for s in 2:
		for i in 49:
			var a := de + PI * i / 48.0 * (1.0 if s == 0 else -1.0)
			var p := centro + Vector3(cos(a), 0, sin(a)) * raio
			pontos[s].append(M._no_chao(t, p) - centro + Vector3(0, altura + 0.25, 0))
	K.linhas(raiz, centro, pontos, SINO, {"largo": 0.34, "fita": 1.0, "risca": 1.5, "rabo": 0.24, "segura": 0.0, "some": 0.3, "afina": 0.02, "corpo": 0.85})
	K.linhas(raiz, centro, pontos, SINO, {"largo": 0.07, "risca": 1.5, "segura": 0.15 if conserto else 0.5, "some": 0.7, "afina": 0.0})
	for i in C.n(10):
		var k := (i + 0.5) / C.n(10)
		for s in 2:
			if (i + s) % 2 == 1:
				continue
			var p: Vector3 = centro + (pontos[s][int(k * 48.0)] as Vector3)
			_martela(raiz, p, (p - centro).normalized() * Vector3(1, 0, 1), 1.3, k * 1.45)


# ---------------------------------------------------------------- Sino-Brasa

## A badalada: três cascos do sino se soltam do bronze e se abrem no ar, argolas de som correm da boca, e as letras gravadas no
## chão acendem quando a onda passa por elas. `boca` e `alto`: do bronze, em m acima de `pos`; `forca` 1 (toque) ou menos (o eco).
static func badalada(raiz: Node, pos: Vector3, boca: float, alto: float, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var cheio := forca > 0.5
	var bronze := alto - boca
	var p := pos + Vector3(0, boca, 0)
	for i in (3 if cheio else 1):
		_casca(raiz, p, bronze * 0.9, 1.18 + 0.02 * i, lerpf(1.5, 2.3, i / 2.0) if cheio else 1.45, 0.75, 0.15 * i, lerpf(0.42, 0.2, i / 2.0))
	var aneis: Array = []
	for i in (3 if cheio else 1):
		aneis.append({"pos": p + Vector3(0, 0.1, 0), "de": 1.0, "ate": lerpf(9.5, 5.5, i / 2.0) * lerpf(0.55, 1.0, forca), "vida": 0.95 - 0.1 * i, "atraso": 0.13 * i})
	M.aneis(raiz, aneis, SINO, {"cinta": 1.15, "corpo": 0.62, "vel": -0.7, "cor": Color(1.0, 0.8, 0.5)})
	var longe := 15.0 * forca + 3.0
	M.friso(raiz, pos, longe, SINO, {"vel": 15.0, "dura": 1.7 if cheio else 0.9, "letra": 0.95, "faixas": Vector3(0.44, 0.7, 0.95)})
	M.onda(raiz, pos, Vector3.RIGHT, 4.6, longe, PI, SINO, {"vel": 15.0, "altura": 0.8 * forca + 0.35, "dentes": 0.2, "faixas": 3.0, "corpo": 0.5, "fio": 1.0})
	M.clarao(raiz, pos + Vector3(0, 0.95 if not M._segue(raiz, pos) else 0.0, 0), 7.0 * forca + 2.0, SINO, {"dura": 1.0, "tinge": 0.6, "luz": 3.0 * forca, "altura": boca + 0.6})
	_brilha(raiz, p + Vector3(0, 0.1, 0), 1.6 * forca + 0.5, {"dura": 0.4, "comprida": 1.5})
	if cheio:
		M.vibra(raiz, pos, 10.0, SINO, {"vel": 15.0, "dura": 1.6, "figura": randi() % 4, "luz": 0.7, "corpo": 0.7})
		M.faiscas(raiz, p, 1.6, SINO, {"qtd": 26, "vel": 7.5, "alto": 0.35, "vida": 0.9, "largo": 0.06, "gravidade": 5.0, "de": 1.2})


## O som com a forma do sino: um casco de luz que sai do bronze, abre de `de` a `ate` vezes o tamanho e se desfaz.
static func _casca(raiz: Node, boca: Vector3, altura: float, de: float, ate: float, dura: float, atraso: float = 0.0, corpo: float = 0.35) -> void:
	C.depois(raiz, atraso, func() -> void:
		var no := K.sino(raiz, _local(raiz, boca), altura, SINO, {"nasce": 0.05, "segura": 0.0, "some": dura, "corpo": corpo, "brilho": 0.9})
		if no == null:
			return
		var pe := _local(raiz, boca)
		var tw := no.create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(k: float) -> void:
			no.scale = Vector3.ONE * k
			# cresce a partir do meio do bronze, não da coroa
			no.position = pe + Vector3(0, altura * (0.5 + 0.62 * k), 0), de, ate, dura))


## O sino sobe de nível: a coluna de luz enche a praça, o círculo do sino e as letras se acendem no chão e um sino de luz nasce por
## cima do bronze e bate três vezes. `reforjado`: o dos 4 fragmentos, com as quatro partes que chegam e se fundem.
static func nivel_sino(raiz: Node, pos: Vector3, boca: float, alto: float, reforjado: bool = false) -> void:
	if not _pode(raiz):
		return
	var g := randf() * TAU
	var bronze := alto - boca
	var meio := pos + Vector3(0, (boca + alto) * 0.5, 0)
	var t0 := 0.0
	if reforjado:
		t0 = 0.55
		var lista: Array = []
		for i in 4:
			var a := g + TAU * i / 4.0
			var d := Vector3(sin(a), 0, cos(a))
			lista.append({"malha": "caco_%d" % (i % 3), "pos": pos + d * 1.2, "acima": boca + bronze * 0.3, "esc": Vector3(1.0, 1.5, 1.2), "giro": _de_frente(d), "vem": d * 7.0 + Vector3(0, 3.5, 0),
					"entra": 0.5, "queda": true, "fica": 0.06, "fim": "some", "cai": 0.1, "atraso": 0.05 * i})
		M.pecas(raiz, lista, _corpo("bronze"), {"calor": 1.0, "esfria": 3.0})
		K.junta(raiz, _local(raiz, meio), 6.0, 0.55, SINO, {"qtd": 26, "viagem": 0.36, "largo": 0.07})
	K.circulo(raiz, pos, 8.6 if reforjado else 7.4, "sino", SINO, {"partes": 8, "traco": 0.075, "abre": 0.45, "segura": 1.5, "some": 0.9, "gira": 0.04, "enche": 0.2, "atraso": t0 * 0.4})
	M.friso(raiz, pos, 13.0 if reforjado else 11.0, SINO, {"vel": 11.0, "dura": 2.4, "letra": 0.95, "faixas": Vector3(0.8, 0.94, 2.0), "atraso": t0})
	M.coluna(raiz, pos, 3.0, alto * 2.1, SINO, {"dura": 1.15, "afina": 0.72, "corpo": 0.5, "riscos": Vector2(4.0, 0.12), "abre": 0.2, "atraso": t0})
	M.coluna(raiz, pos, 1.7, alto * 2.7, SINO, {"dura": 0.85, "afina": 0.6, "corpo": 0.35, "abre": 0.14, "atraso": t0 + 0.08})
	K.linhas(raiz, pos, [K.helice(3.4, 1.5, alto * 1.35, 1.5, g), K.helice(3.4, 1.5, alto * 1.35, 1.5, g + TAU / 3.0), K.helice(3.4, 1.5, alto * 1.35, 1.5, g + TAU * 2.0 / 3.0)], SINO,
			{"largo": 0.24, "fita": 1.0, "risca": 1.2, "rabo": 0.42, "segura": 0.0, "some": 0.3, "corpo": 0.8, "atraso": t0})
	M.clarao(raiz, pos, 11.0, SINO, {"dura": 1.6, "tinge": 0.7, "luz": 4.0, "altura": boca + 1.0, "atraso": t0})
	K.gotas(raiz, pos, 5.0, 5.5, SINO, {"qtd": 34, "dura": 1.3, "queda": 0.7, "comprida": 0.8, "largo": 0.03, "sobe": true, "atraso": t0})
	C.depois(raiz, t0 + 0.1, func() -> void:
		K.sino(raiz, _local(raiz, pos + Vector3(0, alto + 0.7, 0)), 2.6 if reforjado else 2.0, SINO, {"nasce": 0.3, "segura": 1.2, "some": 0.6, "corpo": 0.5, "balanca": 0.34, "toques": 3}))
	_brilha(raiz, pos + Vector3(0, alto + 1.7, 0), 3.0, {"dura": 0.55, "comprida": 1.5, "atraso": t0 + 0.22})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.05, 0)), 3.0, 12.0, SINO, {"largura": 2.0, "pontas": 24.0, "segura": 0.06, "some": 0.55, "atraso": t0 + 0.05})
	M.faiscas(raiz, meio, 2.0, SINO, {"qtd": 26, "vel": 8.0, "alto": 0.9, "vida": 1.0, "largo": 0.07, "atraso": t0 + 0.05})
	if reforjado:
		M.aneis(raiz, [{"pos": meio, "de": 1.2, "ate": 8.0, "vida": 0.9}, {"pos": meio, "de": 1.0, "ate": 5.5, "vida": 0.9, "atraso": 0.14}], SINO, {"cinta": 1.4, "corpo": 0.7, "cor": Color(1.0, 0.82, 0.52), "atraso": t0})
		M.poeira(raiz, pos, 6.0, _corpo("pedra"), {"qtd": 18, "tam": 2.0, "de": 4.4, "anda": 4.0, "sobe": 0.9, "dura": 1.3, "alfa": 0.5, "calor": 1.0, "atraso": t0})


## O bronze se refaz: fios de luz saem da praça, sobem pela armação e se fecham no sino, que acende uma vez.
static func cura_sino(raiz: Node, pos: Vector3, boca: float, alto: float) -> void:
	if not _pode(raiz):
		return
	var g := randf() * TAU
	var fios: Array = []
	for i in C.n(6):
		fios.append(K.helice(3.6, 1.15, (boca + alto) * 0.55, 0.7, g + TAU * i / C.n(6), 0.98))
	K.linhas(raiz, pos, fios, SINO, {"largo": 0.07, "risca": 0.75, "rabo": 0.6, "segura": 0.05, "some": 0.4, "afina": 0.3, "intervalo": 0.05})
	K.linhas(raiz, pos, [_volta(3.7, 1.0)], SINO, {"largo": 0.09, "risca": 0.25, "segura": 0.4, "some": 0.4, "afina": 0.0, "fecha": 2.2, "sobe": boca - 0.9})
	K.gotas(raiz, pos + Vector3(0, 0.9, 0), 3.2, alto * 0.75, SINO, {"qtd": 20, "dura": 0.8, "queda": 0.6, "comprida": 0.6, "largo": 0.026, "sobe": true})
	M.clarao(raiz, pos, 6.0, SINO, {"dura": 1.0, "tinge": 0.6, "luz": 2.2, "altura": boca})
	_casca(raiz, pos + Vector3(0, boca, 0), (alto - boca) * 0.9, 1.32, 1.12, 0.6, 0.7, 0.5)
	_brilha(raiz, pos + Vector3(0, lerpf(boca, alto, 0.55), 0), 1.7, {"dura": 0.4, "atraso": 0.78})


## A bênção da noite escolhida: uma estrela sobe do sino, um sino de luz enorme se abre por cima da vila, toca e a luz desce em chuva fina.
static func bencao(raiz: Node, pos: Vector3, alto: float) -> void:
	if not _pode(raiz):
		return
	var ceu := pos + Vector3(0, alto + 5.4, 0)
	K.linhas(raiz, pos, [[Vector3(0, alto * 0.6, 0), Vector3(0, alto + 2.6, 0), Vector3(0, alto + 5.6, 0)]], SINO, {"largo": 0.26, "risca": 0.34, "rabo": 0.5, "segura": 0.0, "some": 0.2, "afina": 0.4})
	_brilha(raiz, pos + Vector3(0, alto * 0.75, 0), 1.6, {"dura": 0.3})
	C.depois(raiz, 0.3, func() -> void:
		K.sino(raiz, _local(raiz, ceu - Vector3(0, 1.9, 0)), 4.2, SINO, {"nasce": 0.28, "segura": 1.5, "some": 0.8, "corpo": 0.42, "balanca": 0.26, "toques": 3}))
	_brilha(raiz, ceu, 4.0, {"dura": 0.6, "comprida": 1.6, "atraso": 0.3})
	var aneis: Array = []
	for i in 3:
		aneis.append({"pos": ceu - Vector3(0, 1.8, 0), "de": 2.2, "ate": 11.0 - i, "vida": 1.1, "atraso": 0.42 + 0.62 * i})
	M.aneis(raiz, aneis, SINO, {"cinta": 1.5, "corpo": 0.5, "vel": -2.6, "cor": Color(1.0, 0.82, 0.55)})
	K.gotas(raiz, pos, 12.0, alto + 4.0, SINO, {"qtd": 60, "dura": 1.9, "queda": 0.85, "comprida": 0.8, "largo": 0.034, "atraso": 0.55})
	K.circulo(raiz, pos, 10.5, "lua", SINO, {"partes": 8, "traco": 0.08, "abre": 0.5, "segura": 1.3, "some": 0.9, "gira": 0.03, "atraso": 0.75})
	M.clarao(raiz, pos, 13.0, SINO, {"dura": 1.8, "tinge": 0.6, "luz": 2.6, "altura": alto, "atraso": 0.4})


## Onda de brasa do sino no nível 3 (sai a cada 3 s com inimigo perto): fogo baixo que corre da base até `raio` e apaga. Barata de propósito.
static func pulso(raiz: Node, pos: Vector3, raio: float) -> void:
	if not _pode(raiz):
		return
	M.petalas(raiz, pos, raio, 0.95, SINO, {"pontas": "chama", "boca": 0.5, "curva": 0.9, "petalas": 3.0, "abre": 0.26, "dura": 0.6, "corpo": 0.75, "dupla": false})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.12, 0)), raio * 0.5, raio, SINO, {"largura": raio * 0.16, "pontas": 22.0, "segura": 0.05, "some": 0.36})
	M.clarao(raiz, pos, raio * 0.85, SINO, {"dura": 0.6, "tinge": 0.7, "escurece": 0.6, "luz": 1.6})
	M.faiscas(raiz, pos + Vector3(0, 0.3, 0), raio * 0.7, SINO, {"qtd": 12, "vel": 5.0, "alto": 0.6, "vida": 0.6, "largo": 0.05, "de": raio * 0.6})


## Golpe no Sino-Brasa: o bronze geme. Um anel torto sai do ponto da pancada, com faísca e lasca de bronze.
static func apanha_sino(raiz: Node, no: Node3D, de: Vector3, forca: float = 1.0) -> void:
	if no == null or not is_instance_valid(no) or not _pode(raiz) or not _cabe(no, 200):
		return
	var pos := no.global_position
	var d := _plano(de - pos)
	var p := pos + d * 1.75 + Vector3(0, 2.3, 0)
	var peso := clampf(forca, 0.6, 2.2)
	M.aneis(raiz, [{"pos": p, "eixo": d + Vector3(0, 0.25, 0), "de": 0.25, "ate": 1.5 * peso, "vida": 0.42}], SINO, {"torto": 0.6, "cinta": 0.5, "vel": 2.2, "corpo": 0.7, "cor": Color(0.9, 0.62, 0.32)})
	_brilha(raiz, p, 0.75 * peso, {"dura": 0.16, "giro": randf() * PI})
	M.faiscas(raiz, p, 0.6 * peso, SINO, {"qtd": int(9 * peso), "vel": 5.5, "dir": d * 0.9, "vida": 0.42, "largo": 0.04})
	M.estilhacos(raiz, p, 0.5 * peso, _corpo("bronze"), {"qtd": 5, "tam": 0.13 * peso, "vel": 4.0, "dir": d * 0.8, "vida": 1.2, "chao": pos.y, "calor": 0.8})


# ---------------------------------------------------------------- gente da vila

## Vigia treinado: um escudo de luz se ergue na frente dele, a cinta sobe pelo corpo e as fagulhas saem da ponta da arma.
static func promove(raiz: Node, alvo: Node3D) -> void:
	if alvo == null or not is_instance_valid(alvo) or not _pode(raiz):
		return
	var frente := _plano(-alvo.global_basis.z)
	var pos := alvo.global_position
	K.escudo(raiz, Transform3D(Basis(Vector3.UP, _de_frente(frente)), _local(raiz, pos + frente * 0.35)), 1.7, SINO, {"sobe": 0.18, "nasce": 0.12, "segura": 0.35, "some": 0.45, "corpo": 0.5})
	K.linhas(raiz, pos, [_volta(0.72, 0.12)], SINO, {"largo": 0.13, "fita": 1.0, "risca": 0.08, "segura": 0.36, "some": 0.24, "afina": 0.0, "sobe": 1.9})
	K.circulo(raiz, pos, 1.5, "casco", SINO, {"abre": 0.16, "segura": 0.35, "some": 0.35})
	K.contorno(alvo, SINO, 0.45, 0.8)
	_brilha(raiz, pos + Vector3(0, 2.25, 0), 0.8, {"dura": 0.32, "atraso": 0.36})
	M.faiscas(raiz, pos + Vector3(0, 1.3, 0), 0.8, SINO, {"qtd": 12, "vel": 4.2, "alto": 1.0, "vida": 0.55, "largo": 0.035, "atraso": 0.3})


## O vigia que estava caído volta para o posto: poeira que sai de baixo dele e um arco de luz que o põe de pé.
static func levanta(raiz: Node, alvo: Node3D) -> void:
	if alvo == null or not is_instance_valid(alvo) or not _pode(raiz):
		return
	var pos := alvo.global_position
	M.poeira(raiz, pos, 0.9, SINO, {"qtd": 8, "tam": 0.5, "de": 0.4, "anda": 0.8, "sobe": 0.4, "dura": 0.7, "alfa": 0.5, "calor": 0.7})
	M.clarao(raiz, pos, 1.6, SINO, {"dura": 0.5, "tinge": 0.6, "luz": 1.4})
	K.linhas(raiz, pos, [K.helice(0.95, 0.5, 2.1, 0.75, randf() * TAU)], SINO, {"largo": 0.12, "fita": 1.0, "risca": 0.4, "rabo": 0.6, "segura": 0.05, "some": 0.2})
	M.faiscas(raiz, pos + Vector3(0, 1.0, 0), 0.6, SINO, {"qtd": 9, "vel": 3.4, "alto": 1.0, "vida": 0.5, "largo": 0.032, "atraso": 0.14})


## Aliado que se levanta com a sua ajuda: o amanhecer nasce por baixo dele. Raios de sol deitados no chão, a luz que o ergue e a brasa no peito.
static func levanta_aliado(raiz: Node, alvo: Node3D) -> void:
	if alvo == null or not is_instance_valid(alvo) or not _pode(raiz):
		return
	var pos := alvo.global_position
	var g := randf() * TAU
	K.circulo(raiz, pos, 2.1, "sol", SINO, {"partes": 10, "abre": 0.2, "segura": 0.6, "some": 0.45, "enche": 0.24})
	M.petalas(raiz, pos, 1.9, 0.5, SINO, {"pontas": "agulha", "curva": 0.8, "abre": 0.16, "dura": 0.55, "corpo": 0.7, "dupla": false})
	M.coluna(raiz, pos, 0.85, 3.4, SINO, {"dura": 0.75, "abre": 0.14, "corpo": 0.45, "afina": 0.65})
	K.linhas(raiz, pos, [K.helice(1.1, 0.45, 2.4, 1.0, g), K.helice(1.1, 0.45, 2.4, 1.0, g + PI)], SINO, {"largo": 0.1, "fita": 1.0, "risca": 0.55, "rabo": 0.5, "segura": 0.0, "some": 0.25})
	M.clarao(raiz, pos, 2.8, SINO, {"dura": 0.8, "tinge": 0.6, "luz": 2.6})
	K.estrela(alvo, Vector3(0, 1.25, 0), 1.15, SINO, {"dura": 0.4, "atraso": 0.32, "comprida": 1.2})
	K.contorno(alvo, SINO, 0.7, 0.9)
	K.gotas(raiz, pos, 1.1, 2.6, SINO, {"qtd": 14, "dura": 0.7, "queda": 0.5, "comprida": 0.45, "largo": 0.022, "sobe": true, "atraso": 0.1})
	M.faiscas(raiz, pos + Vector3(0, 1.2, 0), 0.9, SINO, {"qtd": 12, "vel": 4.4, "alto": 0.8, "vida": 0.6, "largo": 0.036, "atraso": 0.34})


# ---------------------------------------------------------------- miudezas

## Armadilha melhorada que dispara e pega mais longe: as pontas de ferro saltam em roda e a terra pula com elas.
static func armadilha(raiz: Node, pos: Vector3, alcance: float) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo("ferro")
	var lista: Array = []
	var qtd := C.n(clampi(int(alcance * 5.0), 7, 14))
	for i in qtd:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / qtd
		var d := Vector3(sin(a), 0, cos(a))
		lista.append({"pos": pos + d * alcance * randf_range(0.72, 0.95), "altura": randf_range(0.45, 0.8), "largura": 0.13, "pende": d * 0.45, "atraso": 0.02 * (i % 3)})
	M.espinhos(raiz, lista, pal, {"vida": 0.4, "some": 0.25, "fim": "afunda", "sobe": 0.07, "brilho": 0.4})
	M.jato(raiz, pos, alcance * 1.05, 0.55, pal, {"curva": 0.9, "boca": 0.6, "abre": 0.1, "dura": 0.45, "calor": 0.1, "duplo": false})
	M.poeira(raiz, pos, alcance, pal, {"qtd": 8, "tam": 0.5, "de": alcance * 0.7, "anda": alcance * 0.5, "sobe": 0.3, "dura": 0.6, "alfa": 0.5})
	M.faiscas(raiz, pos + Vector3(0, 0.3, 0), alcance * 0.7, SINO, {"qtd": 8, "vel": 4.5, "vida": 0.3, "largo": 0.03, "de": alcance * 0.7})


## O braseiro se apaga (chuva, tentáculo, sopro): a chama encolhe num fio, cospe as últimas fagulhas e sobra fumaça escura.
static func apaga(raiz: Node, pos: Vector3, tam: float = 1.0) -> void:
	if not _pode(raiz):
		return
	M.petalas(raiz, pos - Vector3(0, 0.1, 0), 0.5 * tam, 0.7 * tam, SINO, {"pontas": "chama", "curva": 1.8, "dura": 0.26, "corpo": 0.8})
	M.faiscas(raiz, pos, 0.4 * tam, SINO, {"qtd": 8, "vel": 2.6, "alto": 1.2, "vida": 0.7, "largo": 0.03, "gravidade": 5.0})
	var no := C.temporario(raiz, pos, "FumacaDoBraseiro", 2.6)
	C.depois(no, 0.08, func() -> void: C.fumaca(no, Vector3.ZERO, 0.28 * tam, 8, 1.7, [Color(0.13, 0.11, 0.11, 0.75), Color(0.3, 0.28, 0.27, 0.55)], [2.0, 1.0]))


## Golpe de quem não é soldado (mercador, morador com a enxada): estalo pequeno e fagulha, na direção do golpe.
static func golpe_npc(raiz: Node, pos: Vector3, de: Vector3) -> void:
	if not _pode(raiz):
		return
	var d := _plano(pos - de)
	_brilha(raiz, pos - d * 0.25, 0.5, {"dura": 0.12, "giro": randf() * PI})
	M.faiscas(raiz, pos - d * 0.2, 0.4, SINO, {"qtd": 7, "vel": 4.4, "dir": d * 0.7, "vida": 0.28, "largo": 0.03})
	M.poeira(raiz, pos - Vector3(0, 0.3, 0), 0.4, SINO, {"qtd": 3, "tam": 0.35, "de": 0.1, "anda": 0.5, "sobe": 0.2, "dura": 0.4, "alfa": 0.45, "rumo": d, "arco": 0.8, "calor": 0.2})


# ---------------------------------------------------------------- por dentro

static func _pode(raiz) -> bool:
	return C.ok(raiz) and (DisplayServer.get_name() != "headless" or OS.has_environment("VFX_SEM_TELA"))


## Este golpe aparece? (ver `ESPERA`)
static func _cabe(no: Node3D, espera: int = ESPERA) -> bool:
	var agora := Time.get_ticks_msec()
	var id := no.get_instance_id()
	if agora - int(_ultimo.get(id, -100000)) < espera:
		return false
	var cam := no.get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_squared_to(no.global_position) > LONGE * LONGE:
		return false
	if agora - _janela.x > 120:
		_janela = Vector2i(agora, 0)
	if _janela.y >= JUNTOS:
		return false
	_janela.y += 1
	if _ultimo.size() > 200:
		_ultimo.clear()
	_ultimo[id] = agora
	return true


static func _corpo(materia: String) -> Dictionary:
	return _com(SINO, CORPOS.get(materia, CORPOS["pedra"]))


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r


static func _local(raiz: Node, p: Vector3) -> Vector3:
	return (raiz as Node3D).to_local(p) if raiz is Node3D else p


static func _plano(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.BACK


## Giro que vira a frente (+Z) da peça para `d`.
static func _de_frente(d: Vector3) -> float:
	return atan2(d.x, d.z)


static func _brilha(raiz: Node, p: Vector3, tam: float, op: Dictionary = {}) -> void:
	K.estrela(raiz, _local(raiz, p), tam, SINO, op)


## Uma martelada: estalo curto e fagulhas que espirram para fora da parede.
static func _martela(raiz: Node, p: Vector3, fora: Vector3, tam: float, atraso: float) -> void:
	_brilha(raiz, p, 0.42 * tam, {"dura": 0.13, "giro": randf() * PI, "atraso": atraso})
	M.faiscas(raiz, p, 0.4 * tam, SINO, {"qtd": 7, "vel": 4.4 * sqrt(tam), "dir": fora * 0.8, "alto": 0.55, "vida": 0.36, "largo": 0.03 * tam, "atraso": atraso})


## A planta da obra em volta da origem: retângulo de meias medidas `meio`, girado, com `y` de altura. Fechado.
static func _planta(meio: Vector2, giro: float, y: float = 0.05) -> Array:
	var r: Array = []
	var b := Basis(Vector3.UP, giro)
	var cantos := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
	for i in 4:
		var de: Vector2 = cantos[i] * meio
		var ate: Vector2 = cantos[(i + 1) % 4] * meio
		for j in 6:
			var q := de.lerp(ate, j / 6.0)
			r.append(b * Vector3(q.x, y, q.y))
	r.append(r[0])
	return r


static func _volta(raio: float, y: float = 0.05) -> Array:
	var r: Array = []
	var n := clampi(int(raio * 14.0), 24, 64)
	for i in n + 1:
		var a := TAU * i / n
		r.append(Vector3(sin(a) * raio, y, cos(a) * raio))
	return r


## A `i`-ésima peça de uma obra: tábua deitada, ripa em pé ou toco (madeira); bloco lavrado, laje ou pedra bruta (pedra).
static func _peca_de_obra(materia: String, i: int, raio: float) -> Dictionary:
	var k := clampf(raio, 0.7, 1.6)
	if materia == "madeira":
		match i % 3:
			0:
				return {"malha": "placa", "esc": Vector3(1.0 * k, 0.24, 0.36), "pende": Vector3.ZERO}
			1:
				return {"malha": "tambor", "esc": Vector3(0.17, 1.15 * k, 0.17)}
			_:
				return {"malha": "placa", "esc": Vector3(0.2, 1.05 * k, 0.36)}
	match i % 3:
		0:
			return {"malha": "bloco", "esc": Vector3(0.62, 0.36, 0.34) * k}
		1:
			return {"malha": "bloco", "esc": Vector3(0.42, 0.42, 0.36) * k, "giro": 0.15}
		_:
			return {"malha": "placa", "esc": Vector3(0.52, 0.42, 1.1) * k}


# ---------------------------------------------------------------- palco

## Mostra um momento em `pos`, com a construção de verdade no lugar, para as fotos.
static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var bate := pos + Vector3(1.2, 0, 2.0)
	match nome:
		"ergue":
			_modelo(raiz, "vil_torre_n1", Vector3(2.3, 5.0, 2.3), pos, true)
			ergue(raiz, pos, Vector2(1.15, 1.15), 5.0, 0.0)
		"ergue_muro":
			_modelo(raiz, "vil_muro_n2", Vector3(2.4, 2.5, 1.0), pos, true)
			ergue(raiz, pos, Vector2(1.2, 0.5), 2.5, 0.0, "pedra")
		"ergue_serraria":
			_modelo(raiz, "vil_serraria", Vector3(4.4, 0, 0), pos, true)
			ergue(raiz, pos, Vector2(2.2, 1.5), 2.6, 0.0)
		"arma":
			arma(raiz, pos, 1.1)
		"melhora":
			_modelo(raiz, "vil_torre_n2", Vector3(2.7, 5.6, 2.7), pos)
			melhora(raiz, pos, 1.45, 5.6)
		"conserta":
			_modelo(raiz, "vil_torre_n1", Vector3(2.3, 5.0, 2.3), pos)
			conserta(raiz, pos, 1.15, 4.4)
		"apanha", "apanha_pedra":
			var pedra := nome == "apanha_pedra"
			apanha(raiz, _modelo(raiz, "vil_muro_n2" if pedra else "vil_muro_n1", Vector3(2.4, 2.5 if pedra else 2.1, 1.0), pos), bate, "pedra" if pedra else "madeira", 0.5, 1.1)
		"cai":
			cai(raiz, pos, Vector2(1.15, 1.15), 5.0, 0.0, "madeira", true)
		"cai_muro":
			cai(raiz, pos, Vector2(1.2, 0.5), 2.5, 0.0, "pedra")
		"portaria":
			portaria(raiz, pos, Vector3.BACK)
			C.depois(raiz, 0.9, portaria.bind(raiz, pos, Vector3.BACK, 6.5, 0.6))
		"badalada", "badalada_fraca", "nivel", "reforja", "cura", "bencao", "pulso", "apanha_sino":
			var n := 3 if nome in ["nivel", "reforja", "pulso"] else 1
			_modelo(raiz, "vil_praca", Vector3(9.0, 0, 9.0), pos)
			var sino := _modelo(raiz, "vil_sino_n%d" % n, Vector3(0, [5.0, 5.4, 5.8][n - 1], 0), pos + Vector3(0, 0.91, 0))
			match nome:
				"badalada":
					badalada(raiz, pos, 1.95, 4.85)
				"badalada_fraca":
					badalada(raiz, pos, 1.95, 4.85, 0.4)
				"nivel":
					nivel_sino(raiz, pos, 1.95, 4.95)
				"reforja":
					nivel_sino(raiz, pos, 1.95, 4.95, true)
				"cura":
					cura_sino(raiz, pos, 1.95, 4.85)
				"bencao":
					bencao(raiz, pos, 5.9)
				"pulso":
					pulso(raiz, pos, 8.5)
				"apanha_sino":
					sino.global_position.y = pos.y
					apanha_sino(raiz, sino, bate)
					sino.global_position.y = pos.y + 0.91
		"promove", "levanta", "levanta_aliado":
			var gente := _modelo(raiz, "jog_base_masculino", Vector3(0, 1.85, 0), pos)
			call_deferred_mostra(raiz, nome, gente)
		"armadilha":
			armadilha(raiz, pos, 1.8)
		"apaga":
			apaga(raiz, pos + Vector3(0, 1.6, 0))
		"golpe_npc":
			golpe_npc(raiz, pos + Vector3(0, 1.0, 0), pos + Vector3(-1.5, 1.0, 0.5))
		"muralha_volta":
			volta_na_muralha(raiz, pos, 9.0, 2.5, -PI * 0.5)


static func call_deferred_mostra(raiz: Node, nome: String, gente: Node3D) -> void:
	match nome:
		"promove":
			promove(raiz, gente)
		"levanta":
			levanta(raiz, gente)
		"levanta_aliado":
			levanta_aliado(raiz, gente)


## Modelo do Tripo parado no lugar, só para o palco. `nasce`: cresce como a obra de verdade.
static func _modelo(raiz: Node, arquivo: String, tam: Vector3, pos: Vector3, nasce: bool = false) -> Node3D:
	var no := Node3D.new()
	no.name = "Modelo"
	raiz.add_child(no)
	no.global_position = pos
	var Tripo: Script = load("res://scripts/tripo.gd")
	if arquivo.begins_with("jog_"):
		var corpo: Node3D = load("res://assets/modelos/tripo/%s.glb" % arquivo).instantiate()
		no.add_child(corpo)
	else:
		Tripo.call("objeto", no, arquivo, tam)
	if nasce:
		no.scale = Vector3.ONE * 0.2
		no.create_tween().tween_property(no, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return no
