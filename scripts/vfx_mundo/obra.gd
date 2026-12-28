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
const B = preload("res://scripts/vfx_basico.gd")

## Luz do Sino-Brasa.
const SINO := {"nucleo": Color(1.0, 0.93, 0.74), "energia": Color(1.0, 0.6, 0.2), "borda": Color(0.36, 0.13, 0.03),
	"fumaca": Color(0.36, 0.3, 0.25), "acento": Color(1.0, 0.78, 0.36), "materia": "pedra"}
## Matéria das obras: a luz é a mesma, o corpo é o da coisa (escuro, claro e quina).
const CORPOS := {
	"madeira": {"materia": "pedra", "materia_a": Color(0.18, 0.13, 0.09), "materia_b": Color(0.52, 0.4, 0.285), "materia_c": Color(0.76, 0.63, 0.46),
		"fumaca": Color(0.42, 0.34, 0.26)},
	"pedra": {"materia": "pedra", "materia_a": Color(0.29, 0.275, 0.26), "materia_b": Color(0.68, 0.645, 0.585), "materia_c": Color(0.86, 0.82, 0.75),
		"fumaca": Color(0.44, 0.41, 0.37)},
	"ferro": {"materia": "bronze", "materia_a": Color(0.12, 0.12, 0.13), "materia_b": Color(0.42, 0.42, 0.45), "materia_c": Color(0.75, 0.75, 0.8)},
	"bronze": {"materia": "bronze"},
}
const PO_MADEIRA := Color(0.72, 0.58, 0.42)
const PO_PEDRA := Color(0.72, 0.68, 0.61)

const MOSTRA := ["ergue", "ergue_muro", "ergue_serraria", "ergue_portaria", "arma", "melhora", "melhora_portaria", "conserta", "conserta_muro", "apanha",
	"apanha_pedra", "cai", "cai_muro", "portaria", "muralha_volta", "badalada", "badalada_fraca", "nivel", "reforja", "cura", "bencao", "pulso",
	"apanha_sino", "racha", "quebra", "levanta"]

## Golpes na vila: um por alvo a cada `ESPERA` ms e no máximo `JUNTOS` em 120 ms, porque a horda bate em vários muros ao mesmo tempo.
const ESPERA := 300
const JUNTOS := 3
const LONGE := 60.0  # m da câmera: daí em diante a lasca não se vê
static var _ultimo := {}
static var _janela := Vector2i.ZERO  # início (ms) e quantos já saíram nela


## A partida está correndo e a tela de carregar já saiu? O salvamento e o convidado que chega (`esperando_vila`) montam a vila
## inteira de uma vez, e nada daquilo é obra nova.
static func em_jogo(main) -> bool:
	return main != null and is_instance_valid(main) and main.is_inside_tree() and main.get("state") == "playing" \
		and not is_instance_valid(main.get("carregando")) and main.get("esperando_vila") != true


# ---------------------------------------------------------------- obra

## Construção que nasce: a planta se risca no chão em luz, uma cortina de luz sobe por ela levando as peças, marteladas e a poeira
## do assento. `meio`: metade da planta (x, z), m; `giro`: o dela; `materia`: "madeira" ou "pedra".
static func ergue(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0, materia: String = "madeira") -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var po := _po(materia)
	var raio := maxf(meio.x, meio.y)
	var b := Basis(Vector3.UP, giro)
	var fora := meio + Vector2.ONE * 0.26
	var cinta := clampf(altura * 0.075, 0.2, 0.4)
	K.linhas(raiz, pos, [_planta(fora, giro)], SINO, {"largo": 0.09, "risca": 0.18, "segura": 0.55, "some": 0.45, "afina": 0.0, "segue": true, "ordem": -1.0})
	# a cortina que levanta as paredes
	K.linhas(raiz, pos, [_planta(fora, giro, cinta)], SINO, {"largo": cinta, "fita": 1.0, "risca": 0.12, "segura": 0.36, "some": 0.3, "afina": 0.0, "sobe": maxf(0.3, altura * 0.86 - cinta), "atraso": 0.06})
	var cantos: Array = []
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1)]:
		var p := b * Vector3(c.x * fora.x, 0.02, c.y * fora.y)
		cantos.append([p, p + Vector3(0, altura * 0.5, 0), p + Vector3(0, altura * 0.98, 0)])
	K.linhas(raiz, pos, cantos, SINO, {"largo": 0.05, "risca": 0.42, "segura": 0.08, "some": 0.3, "afina": 0.1, "intervalo": 0.04, "atraso": 0.08})
	_chao_da_obra(raiz, pos, meio, giro, 1.9, 0.7, 1.8, altura * 0.5)
	var partes := _partes(meio, giro)
	for q: Array in partes:
		var r: float = q[1]
		M.poeira(raiz, pos + q[0], r * 1.5, pal, {"qtd": 14 / partes.size() + 2, "tam": 0.85 + r * 0.35, "de": r * 1.15, "anda": 0.8 + r * 0.5, "sobe": 0.55, "dura": 0.95, "alfa": 0.85, "cor": po, "calor": 0.35})
	# as peças vêm do chão em volta e encostam na obra; onde encostam, martela
	var lista: Array = []
	var qtd := C.n(clampi(int((meio.x + meio.y) * 1.8 + altura), 7, 16))
	var g := randf() * TAU
	for i in qtd:
		var onde := _parede(meio, giro, g + TAU * (i + randf_range(-0.2, 0.2)) / qtd)
		var rumo: Vector3 = onde[1]
		var alto := altura * lerpf(0.08, 0.78, fposmod(i * 0.618, 1.0))
		var quando := 0.05 + 0.44 * alto / maxf(altura, 0.1)
		var p := _peca_de_obra(materia, i, minf(raio, 2.4) * 1.25)
		p.merge({"pos": pos + onde[0] + rumo * 0.12, "acima": alto, "giro": _de_frente(rumo) + float(p.get("giro", 0.0)),
				"vem": rumo.rotated(Vector3.UP, randf_range(-0.5, 0.5)) * randf_range(1.7, 2.7) + Vector3(0, randf_range(0.4, 1.5) - alto * 0.55, 0), "entra": 0.2, "fica": 0.18, "fim": "some", "cai": 0.12, "atraso": quando}, true)
		lista.append(p)
		if i % maxi(1, qtd / 4) == 0:
			_martela(raiz, pos + onde[0] + rumo * 0.3 + Vector3(0, alto + 0.15, 0), rumo, 1.2 + minf(raio, 3.0) * 0.2, quando + 0.17)
	M.pecas(raiz, lista, pal, {"calor": 0.5, "esfria": 0.8})
	# assenta: o baque empurra o pó rente ao chão e a cortina estala no alto
	for q: Array in partes:
		var r: float = q[1]
		M.poeira(raiz, pos + q[0], r * 1.6, pal, {"qtd": 14 / partes.size() + 3, "tam": 0.7 + r * 0.4, "de": r * 1.2, "anda": 1.0 + r * 0.9, "sobe": 0.3, "dura": 0.9, "alfa": 0.9, "cor": po, "calor": 0.0, "atraso": 0.58})
	var topo := pos + Vector3(0, altura * 0.95, 0)
	_brilha(raiz, topo, 1.0 + raio * 0.35, {"dura": 0.34, "atraso": 0.58})
	_fagulhas(raiz, topo, 11, 3.6, 0.09, 0.8, 0.58)


## Armadilha ou laço posto no chão: a volta se risca e aperta, uma martelada na estaca e a poeira.
static func arma(raiz: Node, pos: Vector3, raio: float, ferro: bool = true) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo("ferro" if ferro else "madeira")
	K.linhas(raiz, pos, [_volta(raio * 1.8, 0.06)], SINO, {"largo": 0.085, "risca": 0.2, "segura": 0.3, "some": 0.3, "afina": 0.0, "fecha": raio * 0.8, "segue": true})
	M.poeira(raiz, pos, raio, pal, {"qtd": 11, "tam": 0.75, "de": raio * 0.9, "anda": raio * 0.8, "sobe": 0.4, "dura": 0.8, "alfa": 0.85, "calor": 0.2, "atraso": 0.12})
	_chao_aceso(raiz, pos, raio * 1.6, 0.5, 1.2, 0.5)
	for i in 2:
		var a := randf() * TAU
		var d := Vector3(sin(a), 0, cos(a))
		_martela(raiz, pos + d * raio * 0.75 + Vector3(0, 0.25, 0), d, 1.2, 0.16 + 0.17 * i)
	M.estilhacos(raiz, pos, raio * 0.6, pal, {"qtd": 7, "tam": 0.2, "vel": 4.0, "forma": "lasca" if ferro else "espinho", "vida": 0.9, "atraso": 0.16})


## Construção que sobe de nível: uma cinta de luz larga veste a obra do pé ao alto e o topo abre em coroa. Torre: roda, com duas fitas que
## correm em volta e o sol no chão. Obra comprida (portaria, oficina): a cinta segue a planta e as estrelas acendem nas duas pontas.
static func melhora(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0) -> void:
	if not _pode(raiz):
		return
	var raio := maxf(meio.x, meio.y)
	var g := randf() * TAU
	var topo := pos + Vector3(0, altura, 0)
	var comprida := raio > minf(meio.x, meio.y) * 1.7
	var fora := meio + Vector2.ONE * 0.34
	var volta := _planta(fora, giro, 0.3) if comprida else _volta(raio * 1.22, 0.3)
	var cinta := clampf(altura * 0.055, 0.2, 0.42)
	_chao_da_obra(raiz, pos, meio, giro, 2.3, 0.8, 2.2, altura * 0.6)
	var partes := _partes(meio, giro)
	for q: Array in partes:
		var r: float = q[1]
		M.poeira(raiz, pos + q[0], r * 1.3, _corpo("pedra"), {"qtd": 12 / partes.size() + 2, "tam": minf(r, 2.4) * 0.75, "de": r * 1.15, "anda": minf(r, 2.4) * 0.8, "sobe": 0.4, "dura": 0.9, "alfa": 0.75, "calor": 0.7})
	var sobe := altura * 0.82 if comprida else altura
	K.linhas(raiz, pos, [volta], SINO, {"largo": cinta, "fita": 1.0, "risca": 0.1, "segura": 0.46, "some": 0.24, "afina": 0.0, "sobe": sobe - 0.2, "gira": 0.0 if comprida else 0.3, "corpo": 0.8})
	K.linhas(raiz, pos, [volta], SINO, {"largo": 0.055, "risca": 0.1, "segura": 0.4, "some": 0.22, "afina": 0.0, "sobe": sobe, "atraso": 0.12})
	if not comprida:
		K.circulo(raiz, pos, raio * 1.75, "sol", SINO, {"partes": 12, "abre": 0.2, "segura": 0.5, "some": 0.45, "enche": 0.22})
		K.linhas(raiz, pos, [K.helice(raio * 1.4, raio * 0.95, altura * 1.12, 1.15, g), K.helice(raio * 1.4, raio * 0.95, altura * 1.12, 1.15, g + PI)], SINO,
				{"largo": 0.085, "risca": 0.62, "rabo": 0.38, "segura": 0.0, "some": 0.16, "atraso": 0.04})
		# a coroa, quando a cinta chega em cima
		K.aro(raiz, Transform3D(Basis.IDENTITY, topo + Vector3(0, 0.05, 0)), raio * 0.7, raio * 1.75, SINO, {"largura": raio * 0.55, "pontas": "agulha", "dentes": 3.0, "segura": 0.08, "some": 0.42, "abaula": 0.5, "atraso": 0.5})
		_brilha(raiz, topo + Vector3(0, 0.35, 0), 0.9 + raio * 0.45, {"dura": 0.42, "atraso": 0.5, "comprida": 1.3})
		_fagulhas(raiz, topo, 20, 4.6, 0.1, 1.1, 0.5)
		return
	K.linhas(raiz, pos, [_planta(fora * 1.04, giro)], SINO, {"largo": 0.1, "risca": 0.24, "segura": 0.6, "some": 0.45, "afina": 0.0, "segue": true, "ordem": -1.0})
	var ao_lado := Basis(Vector3.UP, giro) * Vector3(meio.x * 0.6, 0, 0)
	for l: float in [-1.0, 1.0]:
		_brilha(raiz, topo + ao_lado * l, 1.2 + altura * 0.14, {"dura": 0.42, "atraso": 0.46 + 0.04 * l, "comprida": 1.3})
		_fagulhas(raiz, topo + ao_lado * l, 13, 4.4, 0.1, 1.1, 0.48 + 0.04 * l)


## Conserto: três marteladas em lados trocados; em cada uma a racha acende do pé ao alto e se fecha, e as lascas voltam para o lugar.
static func conserta(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0, materia: String = "madeira") -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var pau := materia == "madeira"
	var raio := minf(maxf(meio.x, meio.y), 2.0)
	var g := randf() * TAU
	# torre: a racha para embaixo do telhado, que é mais estreito que a planta; na de madeira ela corre pelos esteios
	var torre := altura > 3.6 and raio < 1.6
	var topo := altura * (0.56 if torre else 0.92)
	var rachas: Array = []
	var galhos: Array = []
	var lista: Array = []
	for i in 3:
		# a primeira sempre do lado da câmera
		var a := (randf_range(-0.4, 0.4) - giro) if i == 0 else g + i * 2.2
		if torre and pau:
			a = PI * 0.25 + PI * 0.5 * roundf((a - PI * 0.25) / (PI * 0.5))
		var onde := _parede(meio * (0.86 if torre else 1.0), giro, a)
		var d: Vector3 = onde[1]
		var p0: Vector3 = onde[0] + d * (0.1 if torre else 0.12)
		var lado := Vector3(d.z, 0, -d.x)
		var quando := 0.06 + 0.2 * i
		var alto: float = topo * [0.36, 0.72, 0.54][i]
		var racha := _racha(p0, lado, altura * 0.05, topo, minf(0.24 * raio, 0.16 * altura) * (0.55 if torre and pau else 1.0))
		rachas.append(racha[0])
		galhos.append_array(racha.slice(1))
		_martela(raiz, pos + p0 + d * 0.15 + Vector3(0, alto, 0), d, 1.8, quando)
		M.estilhacos(raiz, pos + p0 + Vector3(0, alto, 0), 0.5, pal, {"qtd": 5, "tam": 0.3 if pau else 0.22, "vel": 4.0, "dir": d * 0.8, "alto": 0.7, "vida": 1.0, "chao": pos.y, "forma": "espinho" if pau else "lasca", "atraso": quando})
		for k in 2:
			var p := _peca_de_obra(materia, i * 2 + k, raio)
			p.merge({"pos": pos + p0 + lado * raio * randf_range(-0.4, 0.4), "acima": alto * [0.5, 1.1][k], "giro": _de_frente(d) + float(p.get("giro", 0.0)),
					"vem": d * 1.7 + lado * randf_range(-0.8, 0.8) + Vector3(0, -alto * 0.4, 0), "entra": 0.17, "fica": 0.12, "fim": "some", "cai": 0.1, "atraso": maxf(0.0, quando - 0.14)}, true)
			lista.append(p)
	M.pecas(raiz, lista, pal, {"calor": 0.7, "esfria": 0.5})
	K.linhas(raiz, pos, rachas, SINO, {"largo": 0.075, "risca": 0.24, "segura": 0.2, "some": 0.45, "afina": 0.3, "intervalo": 0.2, "atraso": 0.06, "brilho": 1.2})
	K.linhas(raiz, pos, galhos, SINO, {"largo": 0.045, "risca": 0.12, "segura": 0.16, "some": 0.35, "afina": 0.6, "intervalo": 0.1, "atraso": 0.16, "brilho": 1.1})
	_chao_aceso(raiz, pos, raio * 1.7, 0.8, 1.5, altura * 0.4)
	M.poeira(raiz, pos, raio * 1.3, pal, {"qtd": 10, "tam": raio * 0.8, "de": raio * 1.1, "anda": raio * 0.7, "sobe": 0.5, "dura": 1.0, "alfa": 0.8, "cor": _po(materia), "calor": 0.25})
	_brilha(raiz, pos + Vector3(0, altura * 0.95, 0), 1.0 + raio * 0.25, {"dura": 0.3, "atraso": 0.7})
	_fagulhas(raiz, pos + Vector3(0, altura * 0.95, 0), 9, 3.4, 0.09, 0.8, 0.7)


## Um trecho da muralha (ou um portão) volta à vida cheia, ou se refaz ao subir de nível. São uns cinquenta de uma vez: só uns poucos,
## dos que estão na tela, se mostram; o resto fica com a luz que corre a volta toda (`volta_na_muralha`). `do_chao`: tinha caído.
static func trecho_refeito(raiz: Node, no: Node3D, meio: Vector2, altura: float, materia: String, do_chao: bool) -> void:
	if not _pode(raiz):
		return
	var pos := no.global_position
	var cam := no.get_viewport().get_camera_3d()
	if cam != null and meio.x < 3.0 and not cam.is_position_in_frustum(pos + Vector3(0, altura * 0.5, 0)):
		return
	if not _cabe(no, 0, 5):
		return
	if do_chao:
		ergue(raiz, pos, meio, altura, no.global_rotation.y, materia)
	else:
		conserta(raiz, pos, meio, altura, no.global_rotation.y, materia)


## A construção leva um golpe: lascas do que ela é feita saltam de volta para quem bateu, com um tapa de pó. `raio`: do meio dela à parede.
## `pos`: Vector3.INF = o próprio nó. `de`: Vector3.INF = o monstro mais perto (o convidado só sabe que a vida caiu). `forca`: 1 = garra de
## Enfumado, perto de 2 = colosso.
static func apanha(raiz: Node, no: Node3D, de: Vector3, materia: String, raio: float = 0.8, alto: float = 1.0, pos: Vector3 = Vector3.INF, forca: float = 1.0) -> void:
	if no == null or not is_instance_valid(no) or not _pode(raiz) or not _cabe(no):
		return
	if pos == Vector3.INF:
		pos = no.global_position
	var d := _plano((de if de != Vector3.INF else quem_bate(no, pos)) - pos)
	var p := pos + d * (raio + 0.15) + Vector3(0, alto * randf_range(0.8, 1.2), 0)
	var pal := _corpo(materia)
	var pau := materia == "madeira"
	var g := sqrt(forca)
	M.estilhacos(raiz, p, 0.5 * g, pal, {"qtd": int(10 * g), "tam": (0.62 if pau else 0.56) * g, "vel": 5.2 * g, "dir": d, "alto": 0.9, "vida": 1.3, "chao": pos.y, "forma": "espinho" if pau else ("lasca" if materia == "ferro" else "caco")})
	M.poeira(raiz, p - Vector3(0, 0.3, 0), 0.8 * g, pal, {"qtd": 7, "tam": 1.1 * g, "de": 0.15, "anda": 1.3 * g, "sobe": 0.4, "dura": 0.65, "alfa": 0.9, "cor": _po(materia), "arco": 1.3, "rumo": d, "calor": 0.0})
	# o estalo da pancada, da cor do pó
	K.estrela(raiz, _local(raiz, p + d * 0.2), 1.15 * g, _com(pal, {"energia": _po(materia), "nucleo": Color(1.0, 0.95, 0.85)}), {"dura": 0.15, "giro": randf() * PI})
	if not pau:
		M.faiscas(raiz, p, 0.6 * g, SINO, {"qtd": int(8 * g), "vel": 5.4 * g, "dir": d, "vida": 0.34, "largo": 0.055})


## A construção cai para longe de quem deu o último golpe (`de`; Vector3.INF = para um lado qualquer): os esteios cedem um depois do
## outro e tombam, o que estava no alto vai mais longe, e o pó levanta onde ela bate. `brasas`: tinha fogo no alto (torre).
static func cai(raiz: Node, pos: Vector3, meio: Vector2, altura: float, giro: float = 0.0, materia: String = "madeira", brasas: bool = false, de: Vector3 = Vector3.INF) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo(materia)
	var pau := materia == "madeira"
	var po := _po(materia)
	var raio := maxf(meio.x, meio.y)
	var b := Basis(Vector3.UP, giro)
	var para := _plano(pos - de) if de != Vector3.INF else Vector3.BACK.rotated(Vector3.UP, randf() * TAU)
	# muro comprido só tomba para a frente ou para trás
	if meio.x > meio.y * 1.6:
		var z := b * Vector3.BACK
		para = z * (1.0 if para.dot(z) >= 0.0 else -1.0)
	var bate := 0.34 + altura * 0.05  # s até o grosso chegar no chão
	var lista: Array = []
	for c: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var at := b * Vector3(c.x * meio.x * 0.82, 0, c.y * meio.y * 0.82)
		var d := at.normalized()
		lista.append({"malha": "tambor", "pos": pos + at, "esc": Vector3(0.27, altura * randf_range(0.5, 0.8), 0.27) if pau else Vector3(0.5, altura * randf_range(0.35, 0.6), 0.5),
				"giro": randf() * TAU, "vem": Vector3.ZERO, "entra": 0.01, "fica": 0.02 + 0.09 * (1.0 - d.dot(para)), "balanca": para * 0.15, "fim": "tomba",
				"rumo": (para + d * 0.55 + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25))).normalized(), "cai": bate + randf_range(0.0, 0.12)})
	var qtd := C.n(clampi(int(raio * 5.0 + altura), 8, 15))
	for j in qtd:
		var a := TAU * (j + randf_range(-0.3, 0.3)) / qtd
		var d := Vector3(sin(a), 0, cos(a))
		var parede := minf(meio.x / maxf(absf(d.x), 0.01), meio.y / maxf(absf(d.z), 0.01))
		var rumo := b * d
		var k := fposmod(j * 0.618 + 0.2, 1.0)
		var alto := altura * lerpf(0.15, 0.92, k)
		var p := _peca_de_obra(materia, j, raio * 1.35)
		p.merge({"pos": pos + rumo * parede * 0.85, "acima": alto, "giro": _de_frente(rumo) + float(p.get("giro", 0.0)), "vem": Vector3.ZERO, "entra": 0.01, "fica": 0.02 + 0.12 * (1.0 - k),
				"fim": "solta", "vel": para * (0.6 + 1.15 * altura * k) + rumo * randf_range(0.6, 2.0) + Vector3(0, randf_range(0.2, 2.0), 0)}, true)
		lista.append(p)
	M.pecas(raiz, lista, pal)
	# o pó: um tapa no pé quando ela cede, a cortina onde ela cai e o rolo que corre rente ao chão
	var longe := pos + para * altura * 0.42
	M.poeira(raiz, pos, raio * 1.6, pal, {"qtd": 14, "tam": raio * 1.2, "de": raio * 0.7, "anda": raio * 1.1, "sobe": 0.9, "dura": 1.3, "alfa": 0.9, "cor": po, "calor": 0.0})
	B.nuvem(raiz, pos + Vector3(0, altura * 0.42, 0), po, 12, 1.4, raio * 0.62, 1.2, -0.6, 0.8, Vector3(meio.x, altura * 0.3, meio.y))
	C.depois(raiz, bate * 0.85, func() -> void:
		B.nuvem(raiz, longe + Vector3(0, 0.5, 0), po, 18, 3.0, 0.5 + raio * 0.6, 1.7, 0.5, 0.88, Vector3(raio * 0.9, 0.3, raio * 0.9)))
	M.jato(raiz, longe, raio * 1.5, altura * 0.34, pal, {"cor": po, "pontas": "chama", "curva": 1.15, "abre": 0.18, "dura": 0.9, "cai": 0.5, "calor": 0.0, "alfa": 0.9, "atraso": bate * 0.85})
	M.poeira(raiz, longe, raio * 1.4, pal, {"qtd": 12, "tam": 0.8 + raio * 0.5, "de": raio * 0.8, "anda": raio * 1.6 + altura * 0.3, "sobe": 0.35, "dura": 1.1, "alfa": 0.85, "cor": po, "calor": 0.0, "arco": 1.9, "rumo": para, "atraso": bate * 0.9})
	M.estilhacos(raiz, pos + Vector3(0, altura * 0.35, 0), raio, pal, {"qtd": 16, "tam": 0.42 if pau else 0.32, "vel": 5.5, "dir": para * 0.7, "vida": 1.8, "chao": pos.y, "forma": "espinho" if pau else "caco", "atraso": 0.06})
	if brasas:
		_brasas_no_chao(raiz, pos, para, raio, altura, bate)


## O braseiro da torre que veio abaixo: a chama se rasga lá em cima, as brasas voam com ele e se espalham onde bate, soltando fumaça.
static func _brasas_no_chao(raiz: Node, pos: Vector3, para: Vector3, raio: float, altura: float, bate: float) -> void:
	var alto := pos + Vector3(0, altura * 0.85, 0)
	var chao := pos + para * altura * 0.8
	M.petalas(raiz, alto, raio * 1.2, altura * 0.26, SINO, {"pontas": "chama", "curva": 1.2, "dura": 0.36, "corpo": 0.85})
	M.estilhacos(raiz, alto, raio * 0.5, _com(SINO, {"materia": "magma"}), {"qtd": 12, "tam": 0.26, "vel": 4.6, "dir": para * 1.3, "alto": 0.7, "vida": 1.9, "chao": pos.y, "forma": "lasca"})
	_fagulhas(raiz, alto, 10, 3.0, 0.09, 1.0)
	M.petalas(raiz, chao, raio * 1.2, 0.9, SINO, {"pontas": "chama", "curva": 1.0, "dura": 0.5, "corpo": 0.85, "atraso": bate})
	_fagulhas(raiz, chao + Vector3(0, 0.3, 0), 20, 4.8, 0.11, 1.3, bate)
	_chao_aceso(raiz, chao, raio * 1.9, 1.2, 2.6, 0.8, bate)
	C.depois(raiz, bate + 0.2, func() -> void:
		B.nuvem(raiz, chao + Vector3(0, 0.6, 0), Color(0.15, 0.13, 0.12), 9, 0.8, raio * 0.6, 2.0, 1.6, 0.85, Vector3(raio * 0.4, 0.3, raio * 0.4)))


## A portaria vem abaixo: chamado a cada baque da pedra no chão. Dois penachos de terra nos pés das torres, a cortina de pó em toda a
## passagem e o rolo que sai para dentro e para fora. `dir`: para fora da vila; `meia`: metade da largura; `forca` 0–1.
static func portaria(raiz: Node, pos: Vector3, dir: Vector3, meia: float = 5.5, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var pal := _corpo("pedra")
	var po := PO_PEDRA.darkened(0.12)
	var d := _plano(dir)
	var lado := Vector3(d.z, 0, -d.x)
	var cheio := forca > 0.7
	for k: float in [-0.66, 0.62]:
		var p := pos + lado * meia * k
		M.jato(raiz, p, 3.0 * forca, 4.4 * forca, pal, {"cor": po, "pontas": "chama", "curva": 1.35, "abre": 0.22, "dura": 1.3, "cai": 0.55, "calor": 0.0, "alfa": 0.92, "atraso": 0.08 if k > 0.0 else 0.0})
		M.estilhacos(raiz, p + Vector3(0, 1.2, 0), 2.0, pal, {"qtd": 12, "tam": 0.6, "vel": 8.0 * forca, "dir": d * 0.35, "vida": 2.2, "chao": pos.y, "forma": "caco"})
		M.poeira(raiz, p, 2.6, pal, {"qtd": 12, "tam": 3.2, "de": 1.6, "anda": 3.0, "sobe": 1.4, "dura": 2.3, "alfa": 0.9, "cor": po, "calor": 0.0})
	var caixa := Basis(lado, Vector3.UP, d)
	for i in (3 if cheio else 2):
		var k := (i - (1.0 if cheio else 0.5)) * meia * 0.62
		B.nuvem(raiz, pos + caixa * Vector3(k, 1.6, 0), po, 12, 2.4, 1.35, 2.2, 0.45, 0.9, Vector3(1.6, 1.2, 1.0))
	for s: float in [1.0, -1.0]:
		M.poeira(raiz, pos + d * s * 1.2, 3.0, pal, {"qtd": 14, "tam": 2.3 * forca, "de": 1.6, "anda": meia * (0.9 + 0.5 * forca), "sobe": 0.7, "dura": 1.7, "alfa": 0.85, "cor": po, "calor": 0.0, "arco": 1.15, "rumo": d * s, "atraso": 0.06})
	if cheio:
		for k: float in [-0.6, 0.55]:
			_brasas_da_portaria(raiz, pos + lado * meia * k, d)


static func _brasas_da_portaria(raiz: Node, p: Vector3, d: Vector3) -> void:
	var alto := p + Vector3(0, 4.4, 0)
	M.petalas(raiz, alto, 1.5, 1.3, SINO, {"pontas": "chama", "curva": 1.1, "dura": 0.4, "corpo": 0.85})
	_fagulhas(raiz, alto, 16, 5.0, 0.12, 1.3)
	M.estilhacos(raiz, alto, 0.7, _com(SINO, {"materia": "magma"}), {"qtd": 9, "tam": 0.34, "vel": 5.0, "dir": d * 0.5, "vida": 2.0, "chao": p.y, "forma": "lasca"})


## A muralha inteira melhora ou é consertada: duas luzes correm por cima dos muros, uma de cada lado, e se encontram em `ate` (ângulo do
## trecho mais perto do jogador), onde batem. Um nó só, para os cinquenta trechos.
static func volta_na_muralha(raiz: Node, centro: Vector3, raio: float, altura: float, ate: float = 0.0, conserto: bool = false) -> void:
	if not _pode(raiz):
		return
	var t := K.Efeitos._terreno(raiz)
	var pontos := [[], []]
	var corre := 1.3
	for s in 2:
		for i in 49:
			var a := ate + (PI - PI * i / 48.0) * (1.0 if s == 0 else -1.0)
			var p := centro + Vector3(cos(a), 0, sin(a)) * raio
			pontos[s].append(M._no_chao(t, p) - centro + Vector3(0, altura + 0.35, 0))
	K.linhas(raiz, centro, pontos, SINO, {"largo": 0.75, "fita": 1.0, "risca": corre, "rabo": 0.2, "segura": 0.0, "some": 0.3, "afina": 0.02, "corpo": 1.0})
	K.linhas(raiz, centro, pontos, SINO, {"largo": 0.24, "risca": corre, "rabo": 0.12, "segura": 0.0, "some": 0.2, "afina": 0.02, "brilho": 1.3})
	K.linhas(raiz, centro, pontos, SINO, {"largo": 0.11, "risca": corre, "segura": 0.25 if conserto else 0.6, "some": 0.8, "afina": 0.0})
	# as marteladas ficam no fim do caminho, que é o pedaço que o jogador vê
	var qtd := C.n(6)
	for i in qtd:
		var k := lerpf(0.72, 0.97, (i + 0.5) / qtd)
		for s in 2:
			var p: Vector3 = centro + (pontos[s][int(k * 48.0)] as Vector3)
			_martela(raiz, p, Vector3(p.x - centro.x, 0, p.z - centro.z).normalized(), 2.2, k * corre)
	var fim: Vector3 = centro + (pontos[0][48] as Vector3)
	_brilha(raiz, fim, 2.6, {"dura": 0.45, "comprida": 1.4, "atraso": corre - 0.05})
	_fagulhas(raiz, fim, 18, 5.0, 0.11, 1.1, corre - 0.05)
	_chao_aceso(raiz, fim - Vector3(0, altura + 0.35, 0), 3.2, 0.7, 1.8, altura, corre - 0.05)


# ---------------------------------------------------------------- Sino-Brasa

## A badalada: três cascos de sino se soltam do bronze e se abrem no ar, argolas de som correm da boca, e as letras gravadas no
## chão acendem quando a onda passa por elas. `boca` e `alto`: do bronze, em m acima de `pos`; `forca` 1 (toque) ou menos (o eco).
static func badalada(raiz: Node, pos: Vector3, boca: float, alto: float, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var cheio := forca > 0.5
	var bronze := alto - boca
	var p := pos + Vector3(0, boca, 0)
	for i in (3 if cheio else 1):
		_casca(raiz, p, bronze * 0.9, 1.1, [2.5, 3.5, 4.6][i] if cheio else 1.9, {"dura": 0.95 + 0.12 * i, "atraso": 0.13 * i, "corpo": [0.3, 0.16, 0.08][i], "centro": 0.16, "linhas": 4.0 + i})
	var aneis: Array = []
	for i in (3 if cheio else 1):
		aneis.append({"pos": p + Vector3(0, 0.1, 0), "de": 1.2, "ate": lerpf(10.5, 6.0, i / 2.0) * lerpf(0.55, 1.0, forca), "vida": 1.0 - 0.1 * i, "atraso": 0.05 + 0.15 * i})
	M.aneis(raiz, aneis, SINO, {"cinta": 1.2, "corpo": 0.6, "vel": -0.7, "cor": Color(1.0, 0.8, 0.5)})
	var longe := 15.0 * forca + 3.0
	M.friso(raiz, pos, longe, SINO, {"vel": 15.0, "dura": 1.9 if cheio else 0.9, "letra": 0.95, "faixas": Vector3(0.44, 0.7, 0.95)})
	M.onda(raiz, pos, Vector3.RIGHT, 4.6, longe, PI, SINO, {"vel": 15.0, "altura": 0.8 * forca + 0.35, "dentes": 0.2, "faixas": 3.0, "corpo": 0.5, "fio": 1.0})
	_chao_aceso(raiz, pos, 7.5 * forca + 2.0, 1.0, 2.8 * forca, boca + 0.6)
	_brilha(raiz, p + Vector3(0, 0.1, 0), 2.0 * forca + 0.5, {"dura": 0.4, "comprida": 1.5})
	if cheio:
		M.vibra(raiz, pos, 10.0, SINO, {"vel": 15.0, "dura": 1.6, "figura": randi() % 4, "luz": 0.7, "corpo": 0.75})
		_fagulhas(raiz, p + Vector3(0, 0.2, 0), 26, 7.0, 0.11, 1.4)


## O som com a forma do sino: um casco oco de luz com a boca em `boca`, que cresce de `de` a `ate` vezes `altura` e some inteiro.
## op: "dura" (0,9 s), "atraso", "corpo" (0,3), "linhas" (5), "resta" (0: fração da vida em que fica parado), "revela" (0: fração em que ele
##   desce da coroa à boca), "centro" (0,5: altura de onde cresce).
static func _casca(raiz: Node, boca: Vector3, altura: float, de: float, ate: float, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	var m := M._mat("casca", SINO, op)
	var dura := float(op.get("dura", 0.9))
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("de", de)
	m.set_shader_parameter("ate", ate)
	for k in ["corpo", "linhas", "resta", "revela", "centro"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var mi := M._peca(raiz, "CascaDeSom", K._malha_sino(), m, boca, 0.0)
	mi.scale = Vector3.ONE * altura
	mi.sorting_offset = float(op.get("ordem", 0.8))
	var r := maxf(de, ate)
	mi.custom_aabb = AABB(Vector3(-0.6, -0.7, -0.6) * r, Vector3(1.2, 2.2, 1.2) * r)
	M._relogio(mi, m, dura, op)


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
			lista.append({"malha": "caco_%d" % (i % 3), "pos": pos + d * 1.3, "acima": boca + bronze * 0.2, "esc": Vector3(1.5, 2.2, 1.8), "giro": _de_frente(d), "vem": d * 7.0 + Vector3(0, 3.0, 0),
					"entra": 0.52, "queda": true, "fica": 0.06, "fim": "some", "cai": 0.1, "atraso": 0.03 * i})
		M.pecas(raiz, lista, _corpo("bronze"), {"calor": 0.6, "esfria": 4.0})
		K.junta(raiz, _local(raiz, meio), 6.0, 0.55, SINO, {"qtd": 26, "viagem": 0.36, "largo": 0.07})
	K.circulo(raiz, pos, 8.6 if reforjado else 7.4, "sino", SINO, {"partes": 8, "traco": 0.075, "abre": 0.45, "segura": 1.5, "some": 0.9, "gira": 0.04, "enche": 0.2, "atraso": t0 * 0.4})
	M.friso(raiz, pos, 13.0 if reforjado else 11.0, SINO, {"vel": 11.0, "dura": 2.4, "letra": 0.95, "faixas": Vector3(0.8, 0.94, 2.0), "atraso": t0})
	M.coluna(raiz, pos, 3.0, alto * 2.1, SINO, {"dura": 1.15, "afina": 0.72, "corpo": 0.5, "brilho": 0.42, "riscos": Vector2(4.0, 0.12), "abre": 0.2, "atraso": t0})
	M.coluna(raiz, pos, 1.7, alto * 2.7, SINO, {"dura": 0.85, "afina": 0.6, "corpo": 0.28, "brilho": 0.35, "abre": 0.14, "atraso": t0 + 0.08})
	K.linhas(raiz, pos, [K.helice(3.4, 1.5, alto * 1.35, 1.5, g), K.helice(3.4, 1.5, alto * 1.35, 1.5, g + TAU / 3.0), K.helice(3.4, 1.5, alto * 1.35, 1.5, g + TAU * 2.0 / 3.0)], SINO,
			{"largo": 0.24, "fita": 1.0, "risca": 1.2, "rabo": 0.42, "segura": 0.0, "some": 0.3, "corpo": 0.8, "atraso": t0})
	_chao_aceso(raiz, pos, 10.0, 1.6, 3.6, boca + 1.0, t0)
	K.gotas(raiz, pos, 5.6, 5.5, SINO, {"qtd": 34, "dura": 1.5, "queda": 0.8, "comprida": 1.1, "largo": 0.06, "sobe": true, "atraso": t0})
	C.depois(raiz, t0 + 0.1, func() -> void:
		K.sino(raiz, _local(raiz, pos + Vector3(0, alto + 0.7, 0)), 2.6 if reforjado else 2.0, _com(SINO, {"nucleo": Color(1.0, 0.8, 0.44)}), {"nasce": 0.3, "segura": 1.2, "some": 0.6, "corpo": 0.5, "balanca": 0.34, "toques": 3}))
	_brilha(raiz, pos + Vector3(0, alto + 1.7, 0), 3.0, {"dura": 0.55, "comprida": 1.5, "atraso": t0 + 0.22})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.05, 0)), 3.0, 12.0, SINO, {"largura": 2.0, "pontas": "agulha", "dentes": 6.0, "segura": 0.06, "some": 0.55, "atraso": t0 + 0.05})
	_fagulhas(raiz, meio, 26, 8.0, 0.12, 1.5, t0 + 0.05)
	if reforjado:
		M.aneis(raiz, [{"pos": meio, "de": 1.2, "ate": 8.0, "vida": 0.9}, {"pos": meio, "de": 1.0, "ate": 5.5, "vida": 0.9, "atraso": 0.14}], SINO, {"cinta": 1.4, "corpo": 0.7, "cor": Color(1.0, 0.82, 0.52), "atraso": t0})
		M.poeira(raiz, pos, 6.0, _corpo("pedra"), {"qtd": 18, "tam": 2.0, "de": 4.4, "anda": 4.0, "sobe": 0.9, "dura": 1.3, "alfa": 0.5, "calor": 1.0, "atraso": t0})


## O bronze se refaz: fios de luz saem da praça e sobem trançando pela armação, e um casco de sino vem do ar e se fecha no bronze.
static func cura_sino(raiz: Node, pos: Vector3, boca: float, alto: float) -> void:
	if not _pode(raiz):
		return
	var g := randf() * TAU
	var fios: Array = []
	var qtd := C.n(6)
	for i in qtd:
		fios.append(K.helice(4.4, 1.35, lerpf(boca, alto, 0.4), 0.6, g + TAU * i / qtd, 0.98))
	K.linhas(raiz, pos, fios, SINO, {"largo": 0.13, "risca": 0.8, "rabo": 0.62, "segura": 0.05, "some": 0.4, "afina": 0.3, "intervalo": 0.05})
	K.linhas(raiz, pos, [_volta(4.7, 1.0)], SINO, {"largo": 0.13, "risca": 0.25, "segura": 0.45, "some": 0.4, "afina": 0.0, "fecha": 3.2, "sobe": boca - 0.9})
	K.gotas(raiz, pos + Vector3(0, 0.9, 0), 4.0, alto * 0.75, SINO, {"qtd": 24, "dura": 0.9, "queda": 0.65, "comprida": 0.9, "largo": 0.05, "sobe": true})
	_chao_aceso(raiz, pos, 6.5, 1.1, 2.2, boca)
	_casca(raiz, pos + Vector3(0, boca, 0), (alto - boca) * 0.9, 2.3, 1.08, {"dura": 0.95, "atraso": 0.4, "corpo": 0.36, "resta": 0.5, "linhas": 6.0, "centro": 0.3})
	_brilha(raiz, pos + Vector3(0, lerpf(boca, alto, 0.55), 0), 2.4, {"dura": 0.45, "atraso": 0.82})
	_fagulhas(raiz, pos + Vector3(0, lerpf(boca, alto, 0.5), 0), 16, 4.0, 0.1, 1.1, 0.84)


## A bênção da noite escolhida: uma estrela sobe do bronze, um sino de luz do tamanho da praça desce da coroa à boca e se fecha em volta
## dela, toca, e a luz cai em chuva fina com as luas acesas no chão.
static func bencao(raiz: Node, pos: Vector3, alto: float) -> void:
	if not _pode(raiz):
		return
	var cupula := alto * 1.62
	K.linhas(raiz, pos, [[Vector3(0, alto * 0.5, 0), Vector3(0, cupula * 0.75, 0), Vector3(0, cupula * 1.12, 0)]], SINO, {"largo": 0.3, "risca": 0.3, "rabo": 0.55, "segura": 0.0, "some": 0.2, "afina": 0.4})
	_brilha(raiz, pos + Vector3(0, alto * 0.6, 0), 1.8, {"dura": 0.3})
	_brilha(raiz, pos + Vector3(0, cupula * 1.12, 0), 4.0, {"dura": 0.6, "comprida": 1.6, "atraso": 0.24})
	_casca(raiz, pos, cupula, 1.12, 1.0, {"dura": 3.2, "atraso": 0.26, "corpo": 0.2, "revela": 0.24, "resta": 0.62, "linhas": 7.0, "centro": 0.0})
	var aneis: Array = []
	for i in 3:
		aneis.append({"pos": pos + Vector3(0, 0.7, 0), "de": cupula * 0.56, "ate": 15.0 - i * 1.5, "vida": 1.1, "atraso": 1.02 + 0.55 * i})
	M.aneis(raiz, aneis, SINO, {"cinta": 1.3, "corpo": 0.5, "cor": Color(1.0, 0.82, 0.55)})
	K.gotas(raiz, pos, 12.5, cupula, SINO, {"qtd": 70, "dura": 2.0, "queda": 1.1, "comprida": 1.3, "largo": 0.06, "atraso": 0.8})
	K.circulo(raiz, pos, 10.5, "lua", SINO, {"partes": 8, "traco": 0.085, "abre": 0.4, "segura": 1.5, "some": 0.9, "gira": 0.03, "atraso": 1.0})
	_chao_aceso(raiz, pos, 11.0, 1.4, 2.6, alto, 0.98)
	_fagulhas(raiz, pos + Vector3(0, cupula, 0), 20, 4.0, 0.12, 1.6, 0.3)


## Onda de brasa do sino no nível 3 (sai a cada 3 s com inimigo perto): fogo baixo que corre da base até `raio` e apaga. Barata de propósito.
static func pulso(raiz: Node, pos: Vector3, raio: float) -> void:
	if not _pode(raiz):
		return
	M.petalas(raiz, pos, raio, 0.8, SINO, {"pontas": "chama", "boca": 0.76, "curva": 0.9, "petalas": 1.6, "abre": 0.3, "dura": 0.62, "corpo": 0.55, "brilho": 0.8, "dupla": false})
	K.aro(raiz, Transform3D(Basis.IDENTITY, pos + Vector3(0, 0.12, 0)), raio * 0.5, raio, SINO, {"largura": raio * 0.16, "pontas": "chama", "dentes": 5.0, "segura": 0.06, "some": 0.4, "corpo": 0.8})
	_chao_aceso(raiz, pos, raio * 0.85, 0.6, 1.0, 1.2)
	_fagulhas(raiz, pos + Vector3(0, 0.6, 0), 14, 6.5, 0.1, 0.9)


## Golpe no Sino-Brasa: o bronze geme. Argolas de som tortas saem do ponto da pancada, com estalo, faísca e lasca de bronze.
static func apanha_sino(raiz: Node, no: Node3D, de: Vector3, forca: float = 1.0) -> void:
	if no == null or not is_instance_valid(no) or not _pode(raiz) or not _cabe(no, 200):
		return
	var pos := no.global_position
	var d := _plano((de if de != Vector3.INF else quem_bate(no, pos)) - pos)
	var p := pos + d * 1.9 + Vector3(0, 2.6, 0)
	var peso := clampf(forca, 0.6, 2.2)
	M.aneis(raiz, [{"pos": p, "eixo": d + Vector3(0, 0.35, 0), "de": 0.4, "ate": 2.6 * peso, "vida": 0.5}, {"pos": p, "eixo": d + Vector3(0, 0.35, 0), "de": 0.3, "ate": 1.6 * peso, "vida": 0.5, "atraso": 0.09}],
			SINO, {"torto": 0.7, "cinta": 1.0, "vel": 2.6, "corpo": 0.95, "cor": Color(0.98, 0.52, 0.16)})
	_brilha(raiz, p, 1.25 * peso, {"dura": 0.18, "giro": randf() * PI})
	M.faiscas(raiz, p, 0.8 * peso, SINO, {"qtd": int(10 * peso), "vel": 6.5, "dir": d * 0.9, "vida": 0.45, "largo": 0.06})
	M.estilhacos(raiz, p, 0.6 * peso, _corpo("bronze"), {"qtd": 6, "tam": 0.24 * peso, "vel": 4.6, "dir": d * 0.9, "vida": 1.3, "chao": pos.y})


## O bronze racha: um estalo seco do lado de cá, lascas que saltam, a brasa de dentro que escorre em fagulhas e o som torto. As
## rachaduras em si são do bell.gd (vfx/sino_rachado.gdshader). `forca`: 0,6 (primeira) a 1,6 (a última, na quebra).
static func racha_sino(raiz: Node, pos: Vector3, boca: float, alto: float, forca: float = 1.0) -> void:
	if not _pode(raiz):
		return
	var meio := pos + Vector3(0.35, lerpf(boca, alto, 0.4), 1.0)
	_brilha(raiz, meio, 1.5 * forca, {"dura": 0.2, "giro": randf() * PI, "comprida": 1.6})
	M.estilhacos(raiz, meio, 0.7 * forca, _corpo("bronze"), {"qtd": int(9 * forca), "tam": 0.22, "vel": 5.0 * forca, "dir": Vector3(0, 0.2, 0.9), "vida": 1.6, "chao": pos.y, "forma": "caco"})
	M.faiscas(raiz, meio, 0.9 * forca, SINO, {"qtd": int(12 * forca), "vel": 7.0, "dir": Vector3(0, 0.1, 0.8), "vida": 0.5, "largo": 0.05})
	M.aneis(raiz, [{"pos": pos + Vector3(0, boca, 0), "de": 0.9, "ate": 1.4 + 1.5 * forca, "vida": 0.45}], SINO, {"torto": 0.35, "cinta": 0.7, "vel": 2.0, "corpo": 0.5, "cor": Color(0.98, 0.52, 0.16)})
	_fagulhas(raiz, pos + Vector3(0, boca, 0), int(12 * forca), 2.6, 0.1, 1.2)
	_chao_aceso(raiz, pos, 4.0 + 2.0 * forca, 0.7, 1.4 * forca, boca)


## O silêncio antes da quebra: a luz da praça corre toda para dentro do bronze.
static func prende_sino(raiz: Node, pos: Vector3, boca: float, alto: float, dur: float) -> void:
	if not _pode(raiz):
		return
	K.junta(raiz, _local(raiz, pos + Vector3(0, (boca + alto) * 0.5, 0)), 7.5, dur, SINO, {"qtd": 34, "viagem": dur * 0.6, "largo": 0.07})


## O Sino-Brasa estoura: o miolo claro e curto, a praça que salta em placas, o anel de letras que corre e a parede de pó que vai até
## a muralha a `vel` m/s (é ela que derruba a vila, ver queda_sino.gd). O bronze partido é do desmonte.gd.
static func quebra_sino(raiz: Node, pos: Vector3, boca: float, alto: float, ate: float = 30.0, vel: float = 10.5) -> void:
	if not _pode(raiz):
		return
	var meio := pos + Vector3(0, (boca + alto) * 0.5, 0)
	_brilha(raiz, meio, 6.0, {"dura": 0.35, "comprida": 1.5})
	M.petalas(raiz, pos + Vector3(0, 0.8, 0), 7.0, 4.6, SINO, {"pontas": "chama", "curva": 1.1, "abre": 0.14, "dura": 0.6, "corpo": 0.9})
	M.lajes(raiz, pos, 7.5, _corpo("pedra"), {"ergue": 1.1, "vida": 6.5, "calor": 1.0, "cor_chao": Color(0.4, 0.32, 0.28), "cor_a": Color(0.13, 0.1, 0.09), "cor_b": Color(0.46, 0.38, 0.33)})
	M.onda(raiz, pos, Vector3.RIGHT, 3.0, ate, PI, _corpo("pedra"), {"vel": vel, "altura": 3.4, "tomba": 0.4, "rabo": 2.2, "corpo": 0.9, "fio": 0.25, "macia": 0.8, "cor": PO_PEDRA.darkened(0.12)})
	M.friso(raiz, pos, ate, SINO, {"vel": vel * 1.15, "dura": 3.0, "letra": 1.1, "faixas": Vector3(0.3, 0.6, 0.9)})
	M.aneis(raiz, [{"pos": meio, "de": 1.0, "ate": 13.0, "vida": 1.0}, {"pos": meio, "de": 0.8, "ate": 8.0, "vida": 1.0, "atraso": 0.12}], SINO, {"torto": 0.5, "cinta": 1.5, "corpo": 0.7, "cor": Color(1.0, 0.76, 0.44)})
	M.poeira(raiz, pos, 7.0, _corpo("pedra"), {"qtd": 20, "tam": 3.4, "de": 2.0, "anda": 7.0, "sobe": 2.0, "dura": 2.6, "alfa": 0.8, "calor": 1.2, "cor": PO_PEDRA.darkened(0.12)})
	M.estilhacos(raiz, meio, 2.0, _com(SINO, {"materia": "magma"}), {"qtd": 26, "tam": 0.34, "vel": 13.0, "vida": 2.4, "chao": pos.y, "forma": "lasca"})
	_fagulhas(raiz, meio, 40, 11.0, 0.14, 2.2)
	_chao_aceso(raiz, pos, 16.0, 1.6, 5.0, boca)
	# o que restou da brasa queima no buraco e cresce até virar o clarão
	M.coluna(raiz, pos, 1.6, 9.0, SINO, {"dura": 5.5, "abre": 0.3, "afina": 0.8, "corpo": 0.35, "brilho": 0.5, "riscos": Vector2(4.0, 0.1), "atraso": 0.5})
	_chao_aceso(raiz, pos, 13.0, 4.0, 2.4, 1.2, 1.4)


# ---------------------------------------------------------------- gente da vila

## O vigia que estava caído volta para o posto: poeira que sai de baixo dele e um arco de luz que o põe de pé.
static func levanta(raiz: Node, alvo: Node3D) -> void:
	if alvo == null or not is_instance_valid(alvo) or not _pode(raiz):
		return
	var pos := alvo.global_position
	M.poeira(raiz, pos, 0.9, _corpo("pedra"), {"qtd": 9, "tam": 0.7, "de": 0.5, "anda": 0.9, "sobe": 0.4, "dura": 0.8, "alfa": 0.85, "cor": PO_PEDRA, "calor": 0.3})
	_chao_aceso(raiz, pos, 1.25, 0.5, 0.9, 0.8)
	K.linhas(raiz, pos, [_volta(0.8, 0.12)], SINO, {"largo": 0.13, "fita": 1.0, "risca": 0.08, "segura": 0.4, "some": 0.2, "afina": 0.0, "sobe": 1.75, "gira": 0.5})
	K.linhas(raiz, pos, [K.helice(0.95, 0.75, 2.0, 1.0, randf() * TAU)], SINO, {"largo": 0.06, "risca": 0.42, "rabo": 0.5, "segura": 0.0, "some": 0.2})
	_brilha(raiz, pos + Vector3(0, 2.0, 0), 0.9, {"dura": 0.3, "atraso": 0.4})
	_fagulhas(raiz, pos + Vector3(0, 1.7, 0), 8, 2.6, 0.08, 0.7, 0.4)


# ---------------------------------------------------------------- por dentro

static func _pode(raiz) -> bool:
	return C.ok(raiz) and (DisplayServer.get_name() != "headless" or OS.has_environment("VFX_SEM_TELA"))


## Este golpe aparece? (ver `ESPERA`)
static func _cabe(no: Node3D, espera: int = ESPERA, juntos: int = JUNTOS) -> bool:
	var agora := Time.get_ticks_msec()
	var id := no.get_instance_id()
	if agora - int(_ultimo.get(id, -100000)) < espera:
		return false
	var cam := no.get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_squared_to(no.global_position) > LONGE * LONGE:
		return false
	if agora - _janela.x > 120:
		_janela = Vector2i(agora, 0)
	if _janela.y >= juntos:
		return false
	_janela.y += 1
	if _ultimo.size() > 200:
		_ultimo.clear()
	_ultimo[id] = agora
	return true


## O monstro mais perto de `pos` (até 9 m), ou um ponto para o lado da câmera. Os do convidado não ficam no grupo
## (main._aplicar_inimigos).
static func quem_bate(no: Node3D, pos: Vector3) -> Vector3:
	var melhor := pos + Vector3(randf_range(-0.6, 0.6), 0, 1.0)
	var perto := 81.0
	var lista: Array = Rede.main.inimigos_rede.values() if Rede.cliente() and is_instance_valid(Rede.main) else no.get_tree().get_nodes_in_group("enemies")
	for e in lista:
		if not is_instance_valid(e):
			continue
		var d: float = (e as Node3D).global_position.distance_squared_to(pos)
		if d < perto:
			perto = d
			melhor = (e as Node3D).global_position
	return melhor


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


static func _po(materia: String) -> Color:
	return PO_MADEIRA if materia == "madeira" else PO_PEDRA


## O chão pega a cor do sino, sem clarear a tela: mais tinta do que luz.
static func _chao_aceso(raiz: Node, pos: Vector3, raio: float, dura: float, luz: float, altura: float, atraso: float = 0.0) -> void:
	M.clarao(raiz, pos, raio, SINO, {"dura": dura, "tinge": 0.4, "escurece": 0.22, "brilho": 0.45, "luz": luz, "altura": altura, "atraso": atraso})


## Obra comprida (a portaria) vale por duas ou três em fila, senão o pó e a luz do chão fariam uma roda larga em volta dela: [centro, raio].
static func _partes(meio: Vector2, giro: float) -> Array:
	var maior := maxf(meio.x, meio.y)
	var menor := maxf(minf(meio.x, meio.y), 1.1)
	if maior < menor * 1.7:
		return [[Vector3.ZERO, maior]]
	var eixo := Basis(Vector3.UP, giro) * (Vector3.RIGHT if meio.x > meio.y else Vector3.BACK) * maior * 0.62
	return [[-eixo, menor * 1.2], [Vector3.ZERO, menor * 1.2], [eixo, menor * 1.2]]


static func _chao_da_obra(raiz: Node, pos: Vector3, meio: Vector2, giro: float, vezes: float, dura: float, luz: float, altura: float) -> void:
	var partes := _partes(meio, giro)
	for i in range(0, partes.size(), 2):
		_chao_aceso(raiz, pos + partes[i][0], float(partes[i][1]) * vezes, dura, luz / (1.0 + 0.3 * (partes.size() - 1)), altura)


## Fagulhas de quatro pontas, as mesmas dos portais.
static func _fagulhas(raiz: Node, p: Vector3, qtd: int, vel: float, tam: float, vida: float, atraso: float = 0.0) -> void:
	C.depois(raiz, atraso, func() -> void: B.fagulhas(raiz, p, SINO["energia"], qtd, vel, tam, vida, -6.0))


static func _brilha(raiz: Node, p: Vector3, tam: float, op: Dictionary = {}) -> void:
	K.estrela(raiz, _local(raiz, p), tam, SINO, op)


## Uma martelada: estalo curto e fagulhas que espirram para fora da parede.
static func _martela(raiz: Node, p: Vector3, fora: Vector3, tam: float, atraso: float) -> void:
	_brilha(raiz, p, 0.55 * tam, {"dura": 0.14, "giro": randf() * PI, "atraso": atraso})
	M.faiscas(raiz, p, 0.5 * tam, SINO, {"qtd": 8, "vel": 5.2 * sqrt(tam), "dir": fora * 0.8, "alto": 0.6, "vida": 0.38, "largo": 0.05 * sqrt(tam), "atraso": atraso})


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


## Onde a parede da obra passa no rumo `a` (rad, a partir da frente dela) e para onde ela olha ali: [ponto, normal].
static func _parede(meio: Vector2, giro: float, a: float) -> Array:
	var d := Vector2(sin(a), cos(a))
	var kx := meio.x / maxf(absf(d.x), 0.001)
	var kz := meio.y / maxf(absf(d.y), 0.001)
	var p := d * minf(kx, kz)
	var b := Basis(Vector3.UP, giro)
	return [b * Vector3(p.x, 0, p.y), b * (Vector3(signf(d.x), 0, 0) if kx < kz else Vector3(0, 0, signf(d.y)))]


## Uma racha na parede, do pé ao alto: passos desiguais, ora quase reta, ora numa quina, e um galho de cada lado. `abre`: quanto ela
## foge do prumo, m. Devolve [tronco, galho, galho].
static func _racha(p0: Vector3, lado: Vector3, de: float, ate: float, abre: float) -> Array:
	var tronco: Array = []
	var x := randf_range(-0.6, 0.6) * abre
	var y := de
	var vai := 1.0 if randf() < 0.5 else -1.0
	while y < ate:
		tronco.append(p0 + lado * x + Vector3(0, y, 0))
		var passo := randf_range(0.35, 1.0) * (ate - de) * 0.15
		y += passo
		x = clampf(x + vai * passo * randf_range(0.1, 0.85), -abre, abre)
		if randf() < 0.65:
			vai = -vai
	var saida := [tronco]
	for k in 2:
		var q: Vector3 = tronco[clampi(int(tronco.size() * [0.3, 0.62][k]), 0, tronco.size() - 1)]
		var foge := (1.0 if k == 0 else -1.0) * abre
		var galho := [q]
		for j in 3:
			q += lado * foge * randf_range(0.35, 0.8) + Vector3(0, abre * randf_range(0.1, 0.9), 0)
			galho.append(q)
		saida.append(galho)
	return saida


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
	_ultimo.clear()
	var bate := pos + Vector3(1.2, 0, 2.0)
	var torre := Vector2(1.15, 1.15)
	var muro := Vector2(1.3, 0.5)
	match nome:
		"ergue":
			_modelo(raiz, "vil_torre_n1", Vector3(2.3, 5.0, 2.3), pos, true)
			ergue(raiz, pos, torre, 5.0)
		"ergue_muro":
			_modelo(raiz, "vil_muro_n2", Vector3(2.4, 2.5, 1.0), pos, true)
			ergue(raiz, pos, muro, 2.5, 0.0, "pedra")
		"ergue_serraria":
			_modelo(raiz, "vil_serraria", Vector3(4.4, 0, 0), pos, true)
			ergue(raiz, pos, Vector2(2.2, 1.6), 3.0)
		"ergue_portaria":
			_modelo(raiz, "vil_portao", Vector3(11.0, 6.0, 2.6), pos)
			ergue(raiz, pos, Vector2(5.5, 1.3), 6.0, 0.0, "pedra")
		"arma":
			arma(raiz, pos, 1.1)
		"melhora":
			_modelo(raiz, "vil_torre_n2", Vector3(2.7, 5.6, 2.7), pos)
			melhora(raiz, pos, Vector2(1.45, 1.45), 5.6)
		"melhora_portaria":
			_modelo(raiz, "vil_portao", Vector3(11.0, 6.0, 2.6), pos)
			melhora(raiz, pos, Vector2(5.5, 1.3), 6.0)
		"conserta":
			_modelo(raiz, "vil_torre_n1", Vector3(2.3, 5.0, 2.3), pos)
			conserta(raiz, pos, torre, 4.6)
		"conserta_muro":
			_modelo(raiz, "vil_muro_n2", Vector3(2.4, 2.5, 1.0), pos)
			conserta(raiz, pos, muro, 2.5, 0.0, "pedra")
		"apanha":
			apanha(raiz, _modelo(raiz, "vil_muro_n1", Vector3(2.4, 2.1, 0.9), pos), bate, "madeira", 0.5, 1.1)
		"apanha_pedra":
			apanha(raiz, _modelo(raiz, "vil_muro_n2", Vector3(2.4, 2.5, 1.0), pos), bate, "pedra", 0.5, 1.1)
		"cai":
			cai(raiz, pos, torre, 5.0, 0.0, "madeira", true, pos - Vector3(3, 0, 1))
		"cai_muro":
			cai(raiz, pos, muro, 2.5, 0.0, "pedra", false, pos - Vector3(0, 0, 3))
		"portaria":
			portaria(raiz, pos, Vector3.BACK)
			C.depois(raiz, 0.9, portaria.bind(raiz, pos, Vector3.BACK, 6.5, 0.6))
		"muralha_volta":
			for i in 9:
				var a := PI * 0.5 + (i - 4) * 0.156
				_modelo(raiz, "vil_muro_n2", Vector3(2.8, 2.5, 1.0), pos + Vector3(cos(a), 0, sin(a)) * 17.0 - Vector3(0, 0, 17.0)).rotation.y = PI * 0.5 - a
			volta_na_muralha(raiz, pos - Vector3(0, 0, 17.0), 17.0, 2.5, PI * 0.5)
		"levanta":
			levanta(raiz, _modelo(raiz, "npc_vigia_recruta", Vector3(0, 1.85, 0), pos))
		_:
			var n := 3 if nome in ["nivel", "reforja", "pulso"] else 1
			_modelo(raiz, "vil_praca", Vector3(9.0, 0, 9.0), pos)
			_modelo(raiz, "vil_sino_n%d" % n, Vector3(0, [5.0, 5.4, 5.8][n - 1], 0), pos + Vector3(0, 0.91, 0))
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
				"racha":
					racha_sino(raiz, pos, 1.95, 4.85)
				"quebra":
					quebra_sino(raiz, pos, 1.95, 4.85)
				"apanha_sino":
					var alvo := Node3D.new()
					alvo.set_meta("cenario", true)
					raiz.add_child(alvo)
					alvo.global_position = pos
					apanha_sino(raiz, alvo, bate)


## Modelo do Tripo parado no lugar, só para o palco. `nasce`: cresce como a obra de verdade.
static func _modelo(raiz: Node, arquivo: String, tam: Vector3, pos: Vector3, nasce: bool = false) -> Node3D:
	var no := Node3D.new()
	no.name = "Modelo"
	no.set_meta("cenario", true)
	raiz.add_child(no)
	no.global_position = pos
	if arquivo.begins_with("npc_"):
		load("res://scripts/tripo.gd").personagem(no, arquivo, tam.y)
	else:
		load("res://scripts/tripo.gd").objeto(no, arquivo, tam)
	if nasce:
		no.scale = Vector3.ONE * 0.2
		no.create_tween().tween_property(no, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return no
