## O que se vê nos ataques elementais dos colossos (scripts/golpes_elementais.gd): aviso no chão, golpe e o que ele deixa.
## SÓ VISUAL: roda em cada máquina a partir da mesma mensagem (impactos.efeito "elemento"), não mexe em vida nem em dano.
## As medidas são as mesmas que o anfitrião usa na conta: o que está pintado no chão é o que acerta.
##
##   mostrar(main, pos, args)       args = [nome da peça, medidas...] (os nomes estão no match de `mostrar`)
##
## Peças próprias daqui (o resto vem da caixa comum, vfx_malhas.gd), todas servem para outros efeitos:
##   aviso(raiz, pos, el, tempo, op)      onde vai bater: roda, anel, leque ou faixa (reta ou curva), com desenho do elemento
##   raio(raiz, pos, pal, op)             raio em zigue-zague com ramos, do céu ou rente ao chão
##   onda(raiz, pos, pal, op)             parede de água que corre em roda, com vãos
##   poca / faixa(raiz, ...)              o que fica no chão: brasa, geada, água, redemoinho, faísca, terra, tinta
##   fitas(raiz, pos, lista, pal, op)     labaredas, jatos d'água, névoa, arcos e fiapos de tinta, cada um com a sua hora
##   garras(raiz, lista, pal, op)         tentáculos que saem do chão e fecham
##   estado(main, alvo, el, dura, r, h)   o corpo em chamas, congelado, encharcado... (estados_elementais.gd)
##   Cometa, Lanca, Orbe, Pedrao, Estado  nós que se movem (e se apagam sozinhos)
##
## Cores só por Elementos.paleta. Estilo e tempos: .claude/project-memory/VFX_ARCHITECTURE.md.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const V = preload("res://scripts/vfx_malhas.gd")
const SH_AVISO := preload("res://scripts/vfx/aviso_elemento.gdshader")
const SH_RAIO := preload("res://scripts/vfx/raio.gdshader")
const SH_ONDA := preload("res://scripts/vfx/onda_agua.gdshader")
const SH_POCA := preload("res://scripts/vfx/poca.gdshader")
const SH_TENTACULO := preload("res://scripts/vfx/tentaculo.gdshader")
const SH_ESFERA := preload("res://scripts/vfx/esfera.gdshader")
const SH_FITA := preload("res://scripts/vfx/colosso_fita.gdshader")
const SH_FITA_ACESA := preload("res://scripts/vfx/colosso_fita_acesa.gdshader")

## Jeitos das fitas (colosso_fita.gdshaderinc).
const CHAMA := 0
const AGUA := 1
const NEVOA := 2
const ARCO := 3
const TINTA := 4
const AREIA := 5
const JATO := 7
const RESPINGOS := 90  # gotas que pulam da crista da onda

## As classes de dentro não enxergam as funções daqui de fora: chamam por `load(EU)`.
const EU := "res://scripts/vfx_elementos.gd"

static var _cache := {}


# ---------------------------------------------------------------- entrada

static func mostrar(main: Node, pos: Vector3, a: Array) -> void:
	if not C.ok(main) or a.is_empty():
		return
	pos = _chao(main, pos)
	match String(a[0]):
		"fendas": fendas(main, pos, a[1], float(a[2]), float(a[3]), float(a[4]), float(a[5]), float(a[6]))
		"meteoro": meteoro(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"erupcao": erupcao(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"convergir": convergir(main, pos, _chao(main, a[1]), float(a[2]), float(a[3]), float(a[4]), float(a[5]), float(a[6]))
		"lanca": lanca(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"coroa": coroa(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"mare": mare(main, pos, float(a[1]), float(a[2]), float(a[3]), a[4], float(a[5]), float(a[6]))
		"geiser": geiser(main, pos, float(a[1]), float(a[2]))
		"redemoinho": redemoinho(main, pos, float(a[1]), float(a[2]), float(a[3]), float(a[4]), float(a[5]))
		"raio": raio_cai(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"rachas": rachas(main, pos, a[1], float(a[2]), float(a[3]), float(a[4]))
		"orbes": orbes(main, pos, int(a[1]), a[2], float(a[3]), float(a[4]), float(a[5]), float(a[6]), float(a[7]))
		"leque": leque(main, pos, a[1], float(a[2]), float(a[3]), float(a[4]), float(a[5]))
		"pancada": pancada(main, pos, float(a[1]), float(a[2]), float(a[3]))
		"rochedo": rochedo(main, pos, _chao(main, a[1]), float(a[2]), float(a[3]), float(a[4]))
		"rastro": rastro(main, pos, _chao(main, a[1]), float(a[2]), float(a[3]))
		"garras": garras_fecham(main, pos, float(a[1]), float(a[2]))
		"eclipse": eclipse(main, pos, float(a[1]), a[2], float(a[3]), float(a[4]))
		"almas": almas(main, pos, int(a[1]), int(a[2]), int(a[3]), float(a[4]), float(a[5]), float(a[6]))
		"fim_orbe": fim_orbe(main, pos, int(a[1]), String(a[2]))
		"estado": estado_no_inimigo(main, int(a[1]), String(a[2]), float(a[3]))
		"estado_j": estado(main, jogador(main, int(a[1])), String(a[2]), float(a[3]), 0.42, 1.8)
		"descarga": descarga(main, pos, a[1])


## Abre malhas, texturas e shaders já de manhã (main._preparar_colosso), desenhando uma vez num canto escondido: no meio
## da luta o primeiro ataque pararia o jogo por uns 60 ms.
static func aquecer(main: Node, el: String) -> void:
	if not C.ok(main) or not Elementos.existe(el):
		return
	var no := Node3D.new()
	no.visible = false
	main.add_child(no)
	var pal := Elementos.paleta(el)
	V.impacto(no, Vector3.ZERO, 2.0, pal)
	aviso(no, Vector3.ZERO, el, 1.0, {"raio": 2.0})
	poca(no, Vector3.ZERO, 2.0, el)
	match el:
		"gelo", "terra": V.espinhos(no, [{"pos": Vector3.ZERO, "altura": 1.0, "largura": 0.5}], pal)
		"raio": raio(no, Vector3.ZERO, pal)
		"agua": _malha_onda()
		"sombra": _malha_tentaculo()
	no.queue_free()


# ---------------------------------------------------------------- fogo

## Fissuras de lava que correm dos pés dele em vários rumos e ficam queimando.
static func fendas(main: Node, pos: Vector3, rumos: Array, comp: float, meia: float, tempo: float, corre: float, queima: float) -> void:
	var pal := Elementos.paleta("fogo")
	var r0 := 2.4
	var chamas: Array = []
	for g in rumos:
		var d := _dir(g)
		var lado := Vector3(-d.z, 0, d.x)
		var de := pos + d * r0
		var ate := pos + d * (r0 + comp)
		aviso(main, de, "fogo", tempo, {"ate": ate, "meia": meia})
		faixa(main, de, ate, meia * 0.95, "fogo", {"atraso": tempo, "nasce": corre, "vida": corre + queima, "some": 0.7})
		V.fenda(main, de, ate, meia * 1.9, pal, {"atraso": tempo, "abre": corre, "vida": corre + queima + 1.2, "esfria": queima * 0.75, "abertura": 1.25})
		var n := C.n(int(comp * 1.5))
		for i in n:
			var k := (i + randf()) / n
			var p := d * (r0 + comp * k) + lado * randf_range(-0.45, 0.45) * meia
			var alto := randf_range(2.2, 3.4) * (0.75 + 0.5 * sin(k * PI))
			chamas.append({"p": p, "L": alto, "w": alto * 0.2, "at": tempo + corre * k, "du": randf_range(0.55, 0.85), "n": d * 0.5 + Vector3.UP})
			if i % 2 == 0:
				var p2 := d * (r0 + comp * k) + lado * randf_range(-0.7, 0.7) * meia
				var baixo := randf_range(0.8, 1.5)
				chamas.append({"p": p2, "L": baixo, "w": baixo * 0.26, "at": tempo + corre * k + 0.25, "du": queima * randf_range(0.65, 1.0)})
		V.estilhacos(main, de.lerp(ate, 0.35), 1.6, pal, {"atraso": tempo + corre * 0.35, "qtd": 7, "tam": 0.32, "vel": 8.0, "dir": d})
		# a ponta da fenda estoura
		for i in C.n(5):
			var alto := randf_range(2.8, 4.4)
			var q := _dir(TAU * i / 5.0)
			chamas.append({"p": d * (r0 + comp) + q * 0.7, "L": alto, "w": alto * 0.17, "at": tempo + corre + randf() * 0.05, "du": randf_range(0.5, 0.75), "n": d * 0.7 + q * 0.5 + Vector3.UP})
		V.faiscas(main, ate + Vector3(0, 0.4, 0), 2.2, pal, {"atraso": tempo + corre, "qtd": 9, "dir": d})
	fitas(main, pos, chamas, pal)
	V.impacto(main, pos, 3.4, pal, {"atraso": tempo, "peso": 1.2, "petalas": {"altura": 2.4}})
	_ao_bater(main, pos, tempo, "fogo_brota", 2.0, 0.55)


## Estrela de fogo que cai em diagonal, com cauda, e deixa brasa.
static func meteoro(main: Node, pos: Vector3, raio: float, tempo: float, queima: float) -> void:
	var pal := Elementos.paleta("fogo")
	aviso(main, pos, "fogo", tempo, {"re": raio})
	var cai := minf(0.7, tempo * 0.7)
	Cometa.lancar(main, pos + Vector3(randf_range(-10.0, -6.0), 22.0, randf_range(-7.0, 2.0)), pos, tempo - cai, cai, raio * 0.7, pal)
	V.impacto(main, pos, raio, pal, {"atraso": tempo, "petalas": {"altura": raio * 0.95}, "lajes": {"ergue": raio * 0.16, "vida": 1.2}, "poeira": {"qtd": 8}})
	_fogo_no_chao(main, pos, raio * 0.85, tempo, queima, pal)
	_ao_bater(main, pos, tempo, "fogo_brota", -3.0, 0.3)


## O chão ferve e estoura numa coluna de fogo com pedaços de lava.
static func erupcao(main: Node, pos: Vector3, raio: float, tempo: float, queima: float) -> void:
	var pal := Elementos.paleta("fogo")
	aviso(main, pos, "fogo", tempo, {"re": raio})
	V.cratera(main, pos, raio * 1.1, pal, {"atraso": tempo * 0.45, "abre": tempo * 0.5, "vida": tempo + 1.8, "esfria": 1.6})
	var chamas: Array = []
	for i in C.n(16):
		var a := TAU * (i + randf() * 0.7) / 16.0
		var d := Vector3(cos(a), 0, sin(a))
		var fora := 0.25 + 0.55 * randf()
		var alto := lerpf(11.0, 3.8, fora) * randf_range(0.85, 1.15)
		chamas.append({"p": d * raio * fora, "n": d * 0.4 + Vector3.UP, "L": alto, "w": alto * 0.12 + 0.2, "at": tempo + fora * 0.08, "du": randf_range(0.7, 1.0)})
	fitas(main, pos, chamas, pal)
	V.flor(main, pos, raio * 0.9, pal, {"atraso": tempo, "qtd": 11, "altura": raio * 0.62, "pende": 0.95, "vazio": 0.55, "aneis": 1, "centro": false, "vida": 1.5})
	V.impacto(main, pos, raio, pal, {"atraso": tempo, "peso": 1.4, "cratera": false, "lajes": false, "petalas": {"altura": raio * 1.3, "dura": 0.6},
			"coluna": {"altura": 9.0, "dura": 0.6}, "estilhacos": {"qtd": 22, "vel": 11.0, "alto": 1.5, "tam": 0.36}})
	_fogo_no_chao(main, pos, raio * 0.8, tempo + 0.3, queima, pal)
	_ao_bater(main, pos, tempo, "fogo_brota", 1.0, 0.45)


static func _fogo_no_chao(main: Node, pos: Vector3, raio: float, atraso: float, dura: float, pal: Dictionary) -> void:
	if dura <= 0.0:
		return
	poca(main, pos, raio, "fogo", {"atraso": atraso, "nasce": 0.15, "vida": dura, "some": 0.7})
	var chamas: Array = []
	for i in C.n(int(3 + raio * 2.2)):
		var a := randf() * TAU
		var alto := randf_range(0.8, 1.6)
		chamas.append({"p": Vector3(cos(a), 0, sin(a)) * raio * sqrt(randf()) * 0.85, "L": alto, "w": alto * 0.26, "at": atraso + randf() * 0.2, "du": dura * randf_range(0.7, 1.05)})
	fitas(main, pos, chamas, pal)


# ---------------------------------------------------------------- gelo

## Cristal azul fundo (o claro fica nas quinas) e pó de neve que não vira algodão.
const GELO_FUNDO := {"materia_a": Color(0.02, 0.12, 0.27), "materia_b": Color(0.3, 0.62, 0.86)}
const PO_FRIO := Color(0.6, 0.74, 0.86)


static func _gelo() -> Dictionary:
	var p := Elementos.paleta("gelo").duplicate()
	p.merge(GELO_FUNDO)
	return p


## Duas fileiras de cristais que saem dos lados dele, abrem em curva e se encontram no alvo, onde nasce o maciço.
static func convergir(main: Node, pos: Vector3, alvo: Vector3, raio: float, tempo: float, corre: float, curva: float, meia: float) -> void:
	var pal := _gelo()
	var reta := alvo - pos
	reta.y = 0.0
	var d := reta.normalized()
	var lado := Vector3(-d.z, 0, d.x)
	var comp := reta.length()
	var n := maxi(5, int(comp / 0.95))
	var lista: Array = []
	for l in [-1.0, 1.0]:
		aviso(main, pos, "gelo", tempo, {"ate": alvo, "meia": meia, "curva": curva * l})
		faixa(main, pos, alvo, meia * 1.15, "gelo", {"curva": curva * l, "atraso": tempo, "nasce": corre, "vida": corre + 2.2, "some": 0.8})
		for i in n:
			var u := (i + 0.6) / n
			var p: Vector3 = pos + reta * u + lado * curva * l * 4.0 * u * (1.0 - u)
			var tang: Vector3 = (reta + lado * curva * l * 4.0 * (1.0 - 2.0 * u)).normalized()
			var alt := lerpf(0.9, 2.5, pow(u, 1.2)) * randf_range(0.85, 1.15)
			lista.append({"pos": p + lado * randf_range(-0.25, 0.25) * meia, "altura": alt, "largura": alt * 0.36, "pende": tang * randf_range(0.5, 0.8), "atraso": corre * u})
			if not C.baixa():
				for q in [-1.0, 1.0]:
					var b := alt * randf_range(0.35, 0.6)
					var ld: Vector3 = Vector3(-tang.z, 0, tang.x) * q
					lista.append({"pos": p + ld * meia * randf_range(0.45, 0.8), "altura": b, "largura": b * 0.4, "pende": tang * 0.35 + ld * 0.6, "atraso": corre * u + 0.03})
	V.espinhos(main, lista, pal, {"atraso": tempo, "vida": 1.5, "some": 0.5})
	# o maciço: cristais grandes caídos na diagonal, no sentido em que as fileiras vinham
	var bate := tempo + corre
	aviso(main, alvo, "gelo", bate, {"re": raio})
	var grandes: Array = [{"pos": alvo, "altura": raio * 1.45, "largura": raio * 0.42, "pende": d * 0.35}]
	for i in 8:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / 8.0
		var v := Vector3(cos(a), 0, sin(a))
		var alt := raio * randf_range(0.7, 1.15) * (1.15 if v.dot(d) > 0.2 else 0.85)
		grandes.append({"pos": alvo + v * raio * randf_range(0.28, 0.6), "altura": alt, "largura": alt * 0.36, "pende": v * 0.65 + d * 0.35, "atraso": 0.02 + randf() * 0.05})
	V.espinhos(main, grandes, pal, {"atraso": bate, "vida": 1.7, "some": 0.4})
	_estouro_de_gelo(main, alvo, raio, bate, pal, 1.3)
	_quebra_o_gelo(main, alvo, raio, bate + 1.75, pal)
	_ao_bater(main, pos, tempo, "gelo_brota", -4.0, 0.2)
	_ao_bater(main, alvo, bate, "gelo_brota", 1.0, 0.5)


## Lança de gelo que cai de pé, crava no chão e estilhaça depois de `fica` s.
static func lanca(main: Node, pos: Vector3, raio: float, tempo: float, fica: float) -> void:
	var pal := _gelo()
	aviso(main, pos, "gelo", tempo, {"re": raio})
	Lanca.cair(main, pos, tempo, fica, raio * 2.0, pal)
	poca(main, pos, raio * 1.05, "gelo", {"atraso": tempo, "nasce": 0.12, "vida": fica + 0.5, "some": 0.7})
	V.petalas(main, pos, raio * 1.1, raio * 0.85, pal, {"atraso": tempo, "pontas": "lasca", "dura": 0.4, "dupla": false})
	V.flor(main, pos, raio * 0.75, pal, {"atraso": tempo, "qtd": 6, "aneis": 1, "vazio": 0.5, "centro": false, "altura": raio * 0.5, "pende": 0.9, "vida": fica - 0.2})
	V.poeira(main, pos, raio * 0.9, pal, {"atraso": tempo, "qtd": 6, "cor": PO_FRIO, "alfa": 0.32})
	V.estilhacos(main, pos, raio * 0.6, pal, {"atraso": tempo + fica, "qtd": 9, "tam": 0.26, "vel": 6.5})
	_ao_bater(main, pos, tempo, "gelo_brota", -8.0, 0.14)
	C.depois(main, tempo + fica, func() -> void: Fx.play_em("gelo_brota", pos, -12.0, 0.1, 1.5))


## Flor de cristais gigantes em volta dele. Quem está colado nos pés (dentro de `ri`) escapa.
static func coroa(main: Node, pos: Vector3, ri: float, re: float, tempo: float) -> void:
	var pal := _gelo()
	aviso(main, pos, "gelo", tempo, {"ri": ri, "re": re})
	var lista: Array = []
	var g := randf() * TAU
	for anel in 3:
		var r: float = [ri + 1.0, lerpf(ri, re, 0.55), re - 1.4][anel]
		var qtd: int = [9, 13, 17][anel]
		var alt: float = [3.0, 4.7, 3.6][anel]
		if C.baixa() and anel == 0:
			continue
		for i in qtd:
			var a := g + TAU * (i + 0.5 * (anel % 2) + randf_range(-0.12, 0.12)) / qtd
			var d := Vector3(cos(a), 0, sin(a))
			var h := alt * randf_range(0.8, 1.2)
			lista.append({"pos": pos + d * r * randf_range(0.95, 1.05), "altura": h, "largura": h * randf_range(0.3, 0.4), "pende": d * [0.35, 0.6, 0.95][anel] * randf_range(0.85, 1.15), "atraso": 0.07 * anel + randf() * 0.03})
	V.espinhos(main, lista, pal, {"atraso": tempo, "vida": 1.7, "some": 0.5, "sobe": 0.15})
	poca(main, pos, re * 1.05, "gelo", {"atraso": tempo, "nasce": 0.22, "vida": 2.0, "some": 0.9})
	V.petalas(main, pos, re * 1.05, 3.4, pal, {"atraso": tempo, "pontas": "lasca", "petalas": 3.0, "boca": ri / re, "dura": 0.5, "curva": 1.2})
	V.clarao(main, pos, re * 0.75, pal, {"atraso": tempo, "luz": 4.0})
	var nevoa: Array = []
	for i in C.n(14):
		var a := TAU * (i + randf()) / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		nevoa.append({"p": d * randf_range(ri + 1.0, re) + Vector3.UP * randf_range(1.6, 2.8), "n": d, "L": 2.4, "w": 0.9, "j": NEVOA, "at": tempo + 0.1, "du": 2.0})
	fitas(main, pos, nevoa, pal)
	V.estilhacos(main, pos + _dir(randf() * TAU) * (ri + 2.0), re * 0.4, pal, {"atraso": tempo, "qtd": 16, "tam": 0.34, "vel": 11.0})
	V.poeira(main, pos, re * 0.8, pal, {"atraso": tempo + 0.05, "qtd": 18, "cor": PO_FRIO, "alfa": 0.3, "de": re * 0.75, "tam": 2.6})
	_quebra_o_gelo(main, pos, re * 0.75, tempo + 1.85, pal, 26)
	_ao_bater(main, pos, tempo, "gelo_brota", 4.0, 0.6)


static func _estouro_de_gelo(main: Node, pos: Vector3, raio: float, atraso: float, pal: Dictionary, peso: float) -> void:
	V.impacto(main, pos, raio, pal, {"atraso": atraso, "peso": peso, "lajes": false, "cratera": {"vida": 2.0},
			"petalas": {"pontas": "lasca", "petalas": 3.0, "altura": raio * 0.8}, "poeira": {"cor": PO_FRIO, "alfa": 0.32}})
	poca(main, pos, raio * 1.15, "gelo", {"atraso": atraso, "nasce": 0.15, "vida": 2.0, "some": 0.8})


static func _quebra_o_gelo(main: Node, pos: Vector3, raio: float, atraso: float, pal: Dictionary, qtd: int = 18) -> void:
	V.estilhacos(main, pos, raio * 0.8, pal, {"atraso": atraso, "qtd": qtd, "tam": raio * 0.085, "vel": 6.0, "alto": 0.8})
	C.depois(main, atraso, func() -> void: Fx.play_em("gelo_brota", pos, -7.0, 0.08, 1.35))


# ---------------------------------------------------------------- água

## Parede de água que corre para fora em volta dele, com vãos por onde passar.
static func mare(main: Node, pos: Vector3, alcance: float, vel: float, tempo: float, vaos: Array, meia: float, alto: float) -> void:
	var pal := Elementos.paleta("agua")
	aviso(main, pos, "agua", tempo, {"ri": 2.0, "re": alcance, "vaos": vaos, "meia_vao": meia, "some": alcance / vel * 0.6})
	# a água se junta nos pés dele antes de sair
	poca(main, pos, 4.6, "agua", {"nasce": tempo * 0.8, "vida": tempo + 0.7, "some": 0.7, "gira": true})
	onda(main, pos, pal, {"atraso": tempo, "r0": 2.6, "vel": vel, "alcance": alcance, "altura": alto, "vaos": vaos, "meia": meia})
	V.petalas(main, pos, 5.2, 2.4, pal, {"atraso": tempo, "pontas": "onda", "dura": 0.5, "dupla": false})
	V.estilhacos(main, pos, 3.2, pal, {"atraso": tempo, "qtd": 16, "tam": 0.26, "vel": 9.0})
	poca(main, pos, alcance * 0.96, "agua", {"atraso": tempo, "nasce": alcance / vel, "vida": alcance / vel + 0.5, "some": 1.2, "forca": 0.55})
	_ao_bater(main, pos, tempo - 0.25, "agua_onda", 4.0, 0.0)
	_ao_bater(main, pos, tempo, "agua_jorro", 0.0, 0.45)


## Jato que estoura do chão.
static func geiser(main: Node, pos: Vector3, raio: float, tempo: float) -> void:
	var pal := Elementos.paleta("agua")
	aviso(main, pos, "agua", tempo, {"re": raio})
	_jorro(main, pos, raio, 6.5, tempo, pal, 12)
	poca(main, pos, raio * 1.2, "agua", {"atraso": tempo, "nasce": 0.15, "vida": 1.1, "some": 0.9})
	_ao_bater(main, pos, tempo, "agua_jorro", -3.0, 0.25)


## Coluna de água: jatos altos no meio, chafariz em volta, gotas e a beira que salta.
static func _jorro(main: Node, pos: Vector3, raio: float, alto: float, atraso: float, pal: Dictionary, qtd: int) -> void:
	var jatos: Array = []
	for i in C.n(qtd):
		var a := TAU * (i + randf() * 0.6) / qtd
		var d := Vector3(cos(a), 0, sin(a))
		var fora := 0.12 if i % 3 == 0 else randf_range(0.35, 0.75)
		var h := alto * (1.0 if fora < 0.2 else lerpf(0.75, 0.4, fora)) * randf_range(0.85, 1.15)
		jatos.append({"p": d * raio * fora * 0.5, "n": d * (0.12 + fora * 0.5) + Vector3.UP * 0.5, "L": h, "w": 0.36 + raio * 0.11, "j": JATO, "at": atraso + fora * 0.06, "du": randf_range(0.65, 0.95)})
	fitas(main, pos, jatos, pal)
	V.petalas(main, pos, raio * 1.1, raio * 0.75, pal, {"atraso": atraso, "pontas": "onda", "dura": 0.45, "dupla": false})
	V.estilhacos(main, pos, raio * 0.6, pal, {"atraso": atraso, "qtd": 14, "tam": 0.2 + raio * 0.03, "vel": 6.0 + alto * 0.6, "alto": 1.4})
	V.clarao(main, pos, raio * 0.9, pal, {"atraso": atraso, "luz": 1.5, "escurece": 0.35})


## Redemoinho que puxa para o miolo e, no fim, fecha num jorro.
static func redemoinho(main: Node, pos: Vector3, raio: float, miolo: float, tempo: float, dura: float, estoura: float) -> void:
	var pal := Elementos.paleta("agua")
	aviso(main, pos, "agua", tempo, {"re": raio})
	poca(main, pos, raio, "agua", {"atraso": tempo * 0.6, "nasce": tempo * 0.5, "vida": tempo * 0.4 + dura, "some": 0.45, "gira": true})
	var voltas: Array = []
	for i in C.n(10):
		var k := (i + 0.5) / 10.0
		voltas.append({"p": Vector3(0, 0.12 + 0.22 * k, 0), "L": lerpf(miolo * 0.6, raio * 0.92, k), "w": lerpf(0.35, 0.75, k), "j": 6, "at": tempo * 0.75 + randf() * 0.2, "du": dura + tempo * 0.4})
	fitas(main, pos, voltas, pal)
	aviso(main, pos, "agua", tempo + dura, {"re": estoura, "atraso_beira": tempo})
	_jorro(main, pos, estoura, 9.5, tempo + dura, pal, 18)
	V.poeira(main, pos, estoura, pal, {"atraso": tempo + dura, "qtd": 14, "cor": pal["fumaca"], "alfa": 0.5})
	_ao_bater(main, pos, tempo * 0.7, "agua_onda", 0.0, 0.0)
	_ao_bater(main, pos, tempo + dura, "agua_jorro", 3.0, 0.5)


# ---------------------------------------------------------------- raio

## Raio que cai do céu; o chão fica dando choque por `fica` s.
static func raio_cai(main: Node, pos: Vector3, raio_m: float, tempo: float, fica: float) -> void:
	var pal := Elementos.paleta("raio")
	aviso(main, pos, "raio", tempo, {"re": raio_m})
	raio(main, pos, pal, {"atraso": tempo, "de": Vector3(randf_range(-5.0, 5.0), 19.0, randf_range(-5.0, 3.0)), "largo": 0.95, "torto": 1.5})
	_estrela(main, pos, raio_m, tempo, pal)
	V.cratera(main, pos, raio_m * 1.25, pal, {"atraso": tempo, "abre": 0.1, "vida": 0.9 + fica, "esfria": 0.45})
	V.estilhacos(main, pos, raio_m * 0.6, pal, {"atraso": tempo, "qtd": 10, "tam": 0.2, "vel": 8.0})
	V.faiscas(main, pos + Vector3(0, 0.3, 0), raio_m, pal, {"atraso": tempo, "qtd": 18, "cor_luz": pal["acento"]})
	V.poeira(main, pos, raio_m * 0.8, pal, {"atraso": tempo + 0.05, "qtd": 7})
	if fica > 0.0:
		_choque_no_chao(main, pos, raio_m, tempo, fica, pal)
	_ao_bater(main, pos, tempo, "raio_cai", -1.0, 0.35)


## Pétalas em agulha com um ponto muito claro: o acerto do raio.
static func _estrela(main: Node, pos: Vector3, raio_m: float, atraso: float, pal: Dictionary) -> void:
	V.petalas(main, pos, raio_m * 1.35, raio_m * 0.75, pal, {"atraso": atraso, "pontas": "agulha", "petalas": 1.0, "dura": 0.3, "abre": 0.05, "curva": 0.8})
	V.clarao(main, pos, raio_m, pal, {"atraso": atraso, "luz": 4.0, "dura": 0.3})


static func _choque_no_chao(main: Node, pos: Vector3, raio_m: float, atraso: float, fica: float, pal: Dictionary) -> void:
	poca(main, pos, raio_m, "raio", {"atraso": atraso, "nasce": 0.08, "vida": fica, "some": 0.3})
	var arcos: Array = []
	for i in C.n(7):
		var a := randf() * TAU
		var b := a + randf_range(1.3, 2.6)
		var p := Vector3(cos(a), 0, sin(a)) * raio_m * randf_range(0.5, 0.95)
		var q := Vector3(cos(b), 0, sin(b)) * raio_m * randf_range(0.3, 0.9)
		arcos.append({"p": p + Vector3.UP * 0.15, "ate": q + Vector3.UP * randf_range(0.2, 0.9), "L": 0.7, "w": 0.32, "j": ARCO, "at": atraso + 0.1, "du": fica})
	fitas(main, pos, arcos, pal)


## Rachas elétricas em roda. Vêm em dois tempos: o segundo acende onde o primeiro não passou.
static func rachas(main: Node, pos: Vector3, rumos: Array, comp: float, meia: float, tempo: float) -> void:
	var pal := Elementos.paleta("raio")
	var r0 := 2.2
	for g in rumos:
		var d := _dir(g)
		var de := pos + d * r0
		var ate := pos + d * (r0 + comp)
		aviso(main, de, "raio", tempo, {"ate": ate, "meia": meia})
		V.fenda(main, de, ate, meia * 1.8, pal, {"atraso": tempo, "abre": 0.08, "vida": 1.5, "esfria": 0.3, "brilho": 0.7, "cor_miolo": pal["energia"]})
		faixa(main, de, ate, meia, "raio", {"atraso": tempo, "nasce": 0.06, "vida": 0.45, "some": 0.3, "forca": 0.75})
		for v in 1 if C.baixa() else 2:
			raio(main, ate + Vector3(0, 0.35, 0), pal, {"atraso": tempo + 0.05 * v, "de": de - ate + Vector3(0, 0.9 + v * 0.8, 0), "largo": 0.8 - 0.25 * v, "torto": meia * 0.75, "dura": 0.4, "ramos": 4})
		_estrela(main, ate, meia * 1.5, tempo + 0.03, pal)
		V.estilhacos(main, de.lerp(ate, 0.6), 1.4, pal, {"atraso": tempo, "qtd": 6, "tam": 0.2, "vel": 6.0})
	V.clarao(main, pos, 5.0, pal, {"atraso": tempo, "luz": 5.0, "dura": 0.35})
	_ao_bater(main, pos, tempo, "raio_cai", 2.0, 0.45)


## Orbes que saem devagar em espiral, numerados a partir de `id0`. `rumos` são os de partida; todos giram `giro` rad/s e
## andam `vel` m/s.
static func orbes(main: Node, pos: Vector3, id0: int, rumos: Array, r0: float, vel: float, giro: float, dura: float, raio_m: float) -> void:
	for i in rumos.size():
		Orbe.espiral(main, pos, id0 + i, float(rumos[i]), r0, vel, giro, dura, raio_m)
	V.clarao(main, pos, 5.0, Elementos.paleta("raio"), {"luz": 3.0})
	Fx.play_em("raio_cai", pos, -6.0, 0.05, 0.7)


# ---------------------------------------------------------------- terra

## Leque de fileiras de rocha que correm para a frente, cada pedra maior que a anterior.
static func leque(main: Node, pos: Vector3, rumos: Array, comp: float, meia: float, tempo: float, corre: float) -> void:
	var pal := Elementos.paleta("terra")
	var r0 := 2.4
	var qtd := 8
	for g in rumos:
		var d := _dir(g)
		var de := pos + d * r0
		aviso(main, de, "terra", tempo, {"ate": de + d * comp, "meia": meia})
		V.linha_espinhos(main, de, d, pal, {"atraso": tempo, "qtd": qtd, "passo": comp / (qtd + 0.2), "de_altura": 1.5, "ate_altura": 4.3, "intervalo": corre / qtd,
				"pende": 0.6, "vida": 1.6, "torto": 0.14})
		faixa(main, de, de + d * comp, meia * 1.05, "terra", {"atraso": tempo, "nasce": corre, "vida": corre + 1.8, "some": 0.9})
	V.lajes(main, pos, 3.6, pal, {"atraso": tempo, "ergue": 0.9})
	V.poeira(main, pos, 3.6, pal, {"atraso": tempo, "qtd": 14})
	_ao_bater(main, pos, tempo, "terra_brota", 3.0, 0.6)


## Uma pancada em anel: o chão entre `ri` e `re` salta. Vêm três, cada uma mais longe que a outra.
static func pancada(main: Node, pos: Vector3, ri: float, re: float, tempo: float) -> void:
	var pal := Elementos.paleta("terra")
	aviso(main, pos, "terra", tempo, {"ri": ri, "re": re})
	var meio := (ri + re) * 0.5
	var lista: Array = []
	var qtd := C.n(int(clampf(meio * 5.6, 14.0, 72.0)))
	for i in qtd:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / qtd
		var d := Vector3(cos(a), 0, sin(a))
		var fila := 0.24 if i % 2 == 0 else 0.76
		var h := (re - ri) * randf_range(0.36, 0.66)
		lista.append({"pos": pos + d * lerpf(ri, re, fila + randf_range(-0.12, 0.12)), "altura": h, "largura": h * randf_range(0.7, 1.05), "pende": d * randf_range(0.25, 0.7), "atraso": 0.05 * fila + randf() * 0.02})
	V.espinhos(main, lista, pal, {"atraso": tempo, "vida": 0.55, "some": 0.45, "sobe": 0.11})
	V.poeira(main, pos, meio, pal, {"atraso": tempo, "qtd": int(10 + meio * 1.1), "de": meio, "anda": (re - ri) * 0.7, "tam": (re - ri) * 0.5})
	V.petalas(main, pos, re, (re - ri) * 0.42, pal, {"atraso": tempo, "pontas": "lasca", "petalas": 4.0, "boca": maxf(0.15, ri / re), "dura": 0.4, "dupla": false})
	V.estilhacos(main, pos + _dir(randf() * TAU) * meio * 0.6, meio, pal, {"atraso": tempo, "qtd": 12, "tam": 0.3, "vel": 7.5})
	_ao_bater(main, pos, tempo, "terra_brota", 1.0, 0.5)


## Pedra enorme arrancada do chão ao lado dele, que flutua acesa e é atirada no alvo.
static func rochedo(main: Node, pos: Vector3, de: Vector3, raio_m: float, tempo: float, fica: float) -> void:
	var pal := Elementos.paleta("terra")
	aviso(main, pos, "terra", tempo, {"re": raio_m})
	Pedrao.arrancar(main, de, pos, tempo, fica, raio_m * 0.95, pal)
	V.lajes(main, de, 2.2, pal, {"ergue": 0.8, "vida": 1.6})
	V.poeira(main, de, 2.0, pal, {"qtd": 9})
	V.impacto(main, pos, raio_m, pal, {"atraso": tempo, "peso": 1.5, "petalas": {"pontas": "lasca", "altura": raio_m * 0.6}, "lajes": {"ergue": raio_m * 0.32},
			"flor": {"qtd": 9, "aneis": 1, "vazio": 0.75, "centro": false, "altura": raio_m * 0.5, "vida": fica}})
	Fx.play_em("terra_brota", de, -4.0, 0.06, 0.8)
	_ao_bater(main, pos, tempo, "terra_brota", 3.0, 0.6)


# ---------------------------------------------------------------- sombra

## Tinta que corre pelo chão de `pos` até `ate` em `tempo` s, com dedos saindo dela.
static func rastro(main: Node, pos: Vector3, ate: Vector3, meia: float, tempo: float) -> void:
	var pal := Elementos.paleta("sombra")
	faixa(main, pos, ate, meia, "sombra", {"nasce": tempo, "vida": tempo + 0.9, "some": 0.7})
	var reta := ate - pos
	reta.y = 0.0
	var d := reta.normalized()
	var lado := Vector3(-d.z, 0, d.x)
	var dedos: Array = []
	var fiapos: Array = []
	var n := C.n(maxi(4, int(reta.length() * 1.4)))
	for i in n:
		var u := (i + randf()) / n
		var q := 1.0 if i % 2 == 0 else -1.0
		dedos.append({"pos": pos + reta * u + lado * q * meia * randf_range(0.3, 0.9), "alt": randf_range(1.3, 2.6), "gros": 0.1, "rumo": (lado * q - d * 0.4).normalized(), "aperta": 0.8, "atraso": tempo * u})
		fiapos.append({"p": reta * u + lado * randf_range(-0.6, 0.6) * meia, "L": randf_range(1.5, 3.0), "w": 0.5, "j": TINTA, "at": tempo * u, "du": 0.9})
	garras(main, dedos, pal, {"vida": 0.55, "some": 0.35})
	fitas(main, pos, fiapos, pal)


## Garras que saem em roda e fecham no meio.
static func garras_fecham(main: Node, pos: Vector3, raio_m: float, tempo: float) -> void:
	var pal := Elementos.paleta("sombra")
	aviso(main, pos, "sombra", tempo, {"re": raio_m})
	poca(main, pos, raio_m * 1.05, "sombra", {"nasce": tempo, "vida": tempo + 1.2, "some": 0.7})
	var lista: Array = []
	var n := C.n(11)
	for i in n:
		var a := TAU * (i + randf_range(-0.2, 0.2)) / n
		var d := Vector3(cos(a), 0, sin(a))
		var alt := raio_m * randf_range(1.5, 2.2)
		lista.append({"pos": pos + d * raio_m * 0.86, "alt": alt, "gros": 0.13, "rumo": d, "aperta": randf_range(0.75, 1.0), "atraso": tempo - 0.16 + randf() * 0.05})
	for i in C.n(6):
		var a := TAU * (i + randf()) / 6.0
		var d := Vector3(cos(a), 0, sin(a))
		lista.append({"pos": pos + d * raio_m * 0.45, "alt": raio_m * randf_range(0.7, 1.0), "gros": 0.12, "rumo": d, "aperta": 0.9, "atraso": tempo - 0.05 + randf() * 0.06})
	garras(main, lista, pal, {"vida": 1.15, "some": 0.4, "espera": 0.02, "fecha": 0.12})
	var fiapos: Array = []
	for i in C.n(12):
		var a := randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		fiapos.append({"p": d * raio_m * sqrt(randf()), "n": d * 0.6 + Vector3.UP, "L": randf_range(2.2, 4.0), "w": 0.55, "j": TINTA, "at": tempo + randf() * 0.08, "du": randf_range(0.7, 1.1)})
	fitas(main, pos, fiapos, pal)
	_estouro_de_sombra(main, pos, raio_m, tempo, pal)
	_ao_bater(main, pos, tempo, "sombra_brota", 1.0, 0.4)


static func _estouro_de_sombra(main: Node, pos: Vector3, raio_m: float, atraso: float, pal: Dictionary) -> void:
	V.petalas(main, pos, raio_m * 1.1, raio_m * 1.0, pal, {"atraso": atraso, "pontas": "chama", "dura": 0.55, "corpo": 0.95, "cor_miolo": pal["acento"]})
	V.clarao(main, pos, raio_m, pal, {"atraso": atraso, "luz": 2.0, "escurece": 0.8, "dura": 0.5})
	V.estilhacos(main, pos, raio_m * 0.6, pal, {"atraso": atraso, "qtd": 12, "tam": 0.24, "vel": 8.0})


## Tudo em volta escurece menos nas rodas de luz: só nelas se escapa do estouro.
static func eclipse(main: Node, pos: Vector3, raio_m: float, luzes: Array, raio_luz: float, tempo: float) -> void:
	var pal := Elementos.paleta("sombra")
	var claro := {"nucleo": Color(1.0, 0.97, 0.86), "energia": Color(1.0, 0.86, 0.5), "borda": Color(0.3, 0.2, 0.06), "fumaca": Color(0.9, 0.85, 0.7), "aviso": Color(1.0, 0.88, 0.52)}
	aviso(main, pos, "sombra", tempo, {"re": raio_m})
	poca(main, pos, raio_m * 1.02, "sombra", {"nasce": tempo * 0.95, "vida": tempo + 0.35, "some": 0.8, "buracos": luzes, "raio_buraco": raio_luz})
	for l in luzes:
		var p := _chao(main, l)
		aviso(main, p, "seguro", tempo, {"re": raio_luz, "pal": claro, "some": 0.6})
		V.coluna(main, p, raio_luz * 0.92, 5.0, claro, {"dura": tempo + 0.4, "corpo": 0.12, "brilho": 0.55, "corre": 0.35, "abre": 0.5, "afina": 0.92})
	# chama negra por toda parte, menos nas rodas de luz
	var fiapos: Array = []
	var lista: Array = []
	for i in C.n(46):
		var a := randf() * TAU
		var p := pos + Vector3(cos(a), 0, sin(a)) * raio_m * sqrt(randf()) * 0.95
		if _na_luz(p, luzes, raio_luz + 0.6):
			continue
		var alto := randf_range(3.0, 6.0)
		fiapos.append({"p": p - pos, "L": alto, "w": alto * 0.17, "j": TINTA, "at": tempo + randf() * 0.12, "du": randf_range(0.7, 1.1)})
		if i % 3 == 0:
			lista.append({"pos": p, "alt": randf_range(1.8, 3.4), "gros": 0.11, "rumo": _dir(randf() * TAU), "aperta": 0.7, "atraso": tempo - 0.1 + randf() * 0.15})
	for i in C.n(20):
		var a := randf() * TAU
		var p := pos + Vector3(cos(a), 0, sin(a)) * raio_m * sqrt(randf()) * 0.9
		if not _na_luz(p, luzes, raio_luz + 0.4):
			fiapos.append({"p": p - pos, "L": randf_range(1.0, 2.0), "w": 0.4, "j": TINTA, "at": tempo * randf_range(0.2, 0.7), "du": 1.2})
	fitas(main, pos, fiapos, pal)
	garras(main, lista, pal, {"vida": 0.7, "some": 0.4})
	V.clarao(main, pos, raio_m * 0.55, pal, {"atraso": tempo, "luz": 5.0, "escurece": 0.6, "dura": 0.6})
	Fx.play_em("sombra_brota", pos, -4.0, 0.0, 0.55)
	_ao_bater(main, pos, tempo, "sombra_brota", 5.0, 0.7)


static func _na_luz(p: Vector3, luzes: Array, folga: float) -> bool:
	for l in luzes:
		if Util.flat_dist(p, l) < folga:
			return true
	return false


## `qtd` orbes que perseguem um jogador (`peer`), numerados a partir de `id0`. Quem diz quando acabam é o anfitrião
## (fim_orbe).
static func almas(main: Node, pos: Vector3, id0: int, qtd: int, peer: int, vel: float, dura: float, raio_m: float) -> void:
	for i in qtd:
		Orbe.perseguir(main, pos, id0 + i, TAU * i / qtd, peer, vel, dura, raio_m)
	V.clarao(main, pos, 4.5, Elementos.paleta("sombra"), {"luz": 2.0, "escurece": 0.8})
	Fx.play_em("sombra_brota", pos, -2.0, 0.05, 0.8)


## Um orbe acertou ou se apagou.
static func fim_orbe(main: Node, pos: Vector3, id: int, el: String) -> void:
	for o in main.get_tree().get_nodes_in_group("orbes_elementais"):
		if o.id == id:
			pos = o.global_position
			o.queue_free()
			break
	estouro_de_orbe(main, pos, el)


static func estouro_de_orbe(main: Node, pos: Vector3, el: String) -> void:
	var pal := Elementos.paleta(el)
	V.petalas(main, pos, 1.7, 1.0, pal, {"pontas": "agulha" if el == "raio" else "chama", "dura": 0.32, "curva": 0.9})
	V.faiscas(main, pos, 1.2, pal, {"qtd": 10})
	V.clarao(main, _chao(main, pos), 1.4, pal, {"luz": 2.0, "dura": 0.3})
	Fx.play_em("raio_cai" if el == "raio" else "sombra_brota", pos, -10.0, 0.1, 1.4)


# ================================================================ peças

## Onde o golpe vai cair. op: "re" (raio; roda), "ri" (raio livre no meio), "vaos" (rumos livres) + "meia_vao"; ou "ate"
## (Vector3; faixa) com "meia" (meia largura) e "curva" (barriga, m). "some" (s), "pal" (outra paleta), "atraso_beira".
static func aviso(raiz: Node, pos: Vector3, el: String, tempo: float, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var pal: Dictionary = op.get("pal", Elementos.paleta(el))
	var m := _mat(SH_AVISO, pal)
	m.set_shader_parameter("elemento", 6 if el == "seguro" else Elementos.ORDEM.find(el))
	m.set_shader_parameter("cor_aviso", pal.get("aviso", pal["energia"]))
	m.set_shader_parameter("tempo", tempo)
	m.set_shader_parameter("some", float(op.get("some", 0.14)))
	m.set_shader_parameter("semente", randf())
	var meio: Vector2
	var giro := 0.0
	if op.has("ate"):
		var r := _faixa(m, pos, op)
		meio = r[0]
		pos = r[1]
		giro = r[2]
	else:
		var re := float(op.get("re", 3.0))
		meio = Vector2.ONE * (re + 0.3)
		m.set_shader_parameter("forma", 0)
		m.set_shader_parameter("medida", Vector2(float(op.get("ri", 0.0)), re))
		_vaos(m, op.get("vaos", []), float(op.get("meia_vao", 0.4)))
	return _no_chao(raiz, "Aviso", m, meio, pos, giro, tempo + float(op.get("some", 0.14)) + 0.05, op, -1.0)


## O que fica no chão, em roda. op: "nasce", "vida", "some", "gira" (redemoinho), "forca", "buracos" + "raio_buraco".
static func poca(raiz: Node, pos: Vector3, raio_m: float, el: String, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat_poca(el, op)
	m.set_shader_parameter("forma", 0)
	m.set_shader_parameter("medida", Vector2(0.0, raio_m))
	var b: Array = op.get("buracos", [])
	for i in 4:
		m.set_shader_parameter("buraco_%d" % i, Vector3(b[i].x, b[i].z, float(op.get("raio_buraco", 2.0))) if i < b.size() else Vector3.ZERO)
	return _no_chao(raiz, "Poca", m, Vector2.ONE * (raio_m + _folga_da_beira(raio_m)), pos, 0.0, float(op.get("vida", 2.5)) + float(op.get("some", 0.6)), op, -2.5)


## O mesmo ao longo de uma faixa (reta ou curva), que nasce de `de` para `ate`. "afunila": começa estreita e acaba redonda.
static func faixa(raiz: Node, de: Vector3, ate: Vector3, meia: float, el: String, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat_poca(el, op)
	var r := _faixa(m, de, {"ate": ate, "meia": meia, "curva": op.get("curva", 0.0)})
	m.set_shader_parameter("afunila", bool(op.get("afunila", false)))
	r[0] += Vector2.ONE * _folga_da_beira(meia)
	return _no_chao(raiz, "Faixa", m, r[0], r[1], r[2], float(op.get("vida", 2.5)) + float(op.get("some", 0.6)), op, -2.5)


## O ruído do poca.gdshader empurra a beira para fora em até 0,34 da medida (contada até 4 m). O quadro precisa caber isso:
## apertado, a poça sai quadrada, cortada em linha reta.
static func _folga_da_beira(medida: float) -> float:
	return minf(medida, 4.0) * 0.34


static func _mat_poca(el: String, op: Dictionary) -> ShaderMaterial:
	var pal := Elementos.paleta(el)
	var m := _mat(SH_POCA, pal)
	m.set_shader_parameter("cor_fumaca", pal["fumaca"])
	m.set_shader_parameter("elemento", Elementos.ORDEM.find(el))
	m.set_shader_parameter("nasce", float(op.get("nasce", 0.2)))
	m.set_shader_parameter("vida", float(op.get("vida", 2.5)))
	m.set_shader_parameter("some", float(op.get("some", 0.6)))
	m.set_shader_parameter("gira_agua", bool(op.get("gira", false)))
	m.set_shader_parameter("forca", float(op.get("forca", 1.0)))
	m.set_shader_parameter("semente", randf())
	if el in ["gelo", "agua", "terra"]:  # matéria sem luz própria: na cor do dia, de noite a geada vira mancha branca
		m.set_shader_parameter("brilho", lerpf(0.6, 1.0, V.claridade()))
	return m


## Parâmetros de uma faixa no chão: devolve [meio-tamanho da malha, centro, giro].
static func _faixa(m: ShaderMaterial, de: Vector3, op: Dictionary) -> Array:
	var ate: Vector3 = op["ate"]
	var d := ate - de
	d.y = 0.0
	var comp := maxf(d.length(), 0.3)
	var meia := float(op.get("meia", 1.0))
	var curva := float(op.get("curva", 0.0))
	m.set_shader_parameter("forma", 1)
	m.set_shader_parameter("medida", Vector2(comp, meia))
	m.set_shader_parameter("curva", curva)
	return [Vector2(comp * 0.5 + 0.5, meia + absf(curva) + 0.3), (de + ate) * 0.5, -V._angulo(d)]


static func _vaos(m: ShaderMaterial, vaos: Array, meia: float) -> void:
	var q := Vector4(99, 99, 99, 99)
	for i in mini(4, vaos.size()):
		q[i] = float(vaos[i])
	m.set_shader_parameter("vaos", q)
	m.set_shader_parameter("meia_vao", meia)


static func _no_chao(raiz: Node, nome: String, m: ShaderMaterial, meio: Vector2, pos: Vector3, giro: float, dura: float, op: Dictionary, ordem: float) -> Node3D:
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("segue", 1.0 if V._segue(raiz, pos) else 0.0)
	var mi := V._peca(raiz, nome, V._grade(meio), m, pos, giro)
	mi.custom_aabb = AABB(Vector3(-meio.x, -4.0, -meio.y), Vector3(meio.x * 2.0, 8.0, meio.y * 2.0))
	mi.sorting_offset = ordem
	V._relogio(mi, m, dura, op)
	return mi


## Raio em zigue-zague que chega em `pos`. op: "de" (Vector3, de onde vem, a partir de `pos`), "largo" (m), "torto" (m),
## "dura" (s), "ramos" (5), "piscas" (por segundo).
static func raio(raiz: Node, pos: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat(SH_RAIO, pal)
	var de: Vector3 = op.get("de", Vector3(-3, 18, 2))
	var dura := float(op.get("dura", 0.36))
	m.set_shader_parameter("de", de)
	m.set_shader_parameter("largo", float(op.get("largo", 1.0)))
	m.set_shader_parameter("torto", float(op.get("torto", 1.5)))
	m.set_shader_parameter("dura", dura)
	m.set_shader_parameter("piscas", float(op.get("piscas", 20.0)))
	m.set_shader_parameter("semente", randf() * 60.0)
	var mi := V._peca(raiz, "Raio", _malha_raio(2 if C.baixa() else int(op.get("ramos", 5))), m, pos, 0.0)
	mi.custom_aabb = AABB(Vector3.ZERO, Vector3.ZERO).expand(de).grow(3.0)
	mi.sorting_offset = 1.0
	V._relogio(mi, m, dura, op)
	return mi


static func _malha_raio(ramos: int) -> Mesh:
	var k := "raio|%d" % ramos
	if _cache.has(k):
		return _cache[k]
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedFloat32Array()
	var ix := PackedInt32Array()
	for r in ramos + 1:
		var nos := 13 if r == 0 else 6
		var de := v.size()
		var sai := 0.0 if r == 0 else (r - 0.4) / ramos * 0.8
		for i in nos + 1:
			for x in [-1.0, 1.0]:
				v.append(Vector3.ZERO)
				u.append(Vector2(x, float(i) / nos))
				c.append_array(PackedFloat32Array([r, sai, fmod(r * 0.618, 1.0), nos]))
		for i in nos:
			var a := de + i * 2
			ix.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
	_cache[k] = _malha(v, u, c, ix)
	return _cache[k]


static func _malha(v: PackedVector3Array, u: PackedVector2Array, c: PackedFloat32Array, ix: PackedInt32Array, n := PackedVector3Array(), cor := PackedColorArray(),
		u2 := PackedVector2Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	if not n.is_empty():
		a[Mesh.ARRAY_NORMAL] = n
	if not cor.is_empty():
		a[Mesh.ARRAY_COLOR] = cor
	if not u2.is_empty():
		a[Mesh.ARRAY_TEX_UV2] = u2
	var formato := 0
	if not c.is_empty():
		a[Mesh.ARRAY_CUSTOM0] = c
		formato = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, formato)
	return m


## Parede de água em roda. op: "r0", "vel", "alcance", "altura", "vaos" (rumos livres) e "meia" (rad).
static func onda(raiz: Node, pos: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat(SH_ONDA, pal)
	var alcance := float(op.get("alcance", 18.0))
	var vel := float(op.get("vel", 9.0))
	var r0 := float(op.get("r0", 3.0))
	for p in ["r0", "vel", "alcance", "altura", "grossa"]:
		if op.has(p):
			m.set_shader_parameter(p, float(op[p]))
	_vaos(m, op.get("vaos", []), 0.0)
	m.set_shader_parameter("meia", float(op.get("meia", 0.4)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if V._segue(raiz, pos) else 0.0)
	var mi := V._peca(raiz, "Onda", _malha_onda(), m, pos, 0.0)
	mi.custom_aabb = AABB(Vector3(-alcance, -4, -alcance) * 1.15, Vector3(alcance * 2.0, 12.0, alcance * 2.0) * 1.15)
	V._relogio(mi, m, (alcance - r0) / vel + 0.3, op)
	return mi


static func _malha_onda() -> Mesh:
	if _cache.has("onda"):
		return _cache["onda"]
	var voltas := 144
	var perfil := 20
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in perfil + 1:
		for i in voltas + 1:
			v.append(Vector3.ZERO)
			u.append(Vector2(float(i) / voltas, float(j) / perfil))
	for j in perfil:
		for i in voltas:
			var k := j * (voltas + 1) + i
			ix.append_array(PackedInt32Array([k, k + 1, k + voltas + 1, k + 1, k + voltas + 2, k + voltas + 1]))
	# os respingos da crista: quadradinhos que o shader põe no lugar (UV.y 2 a 5 = canto; UV2 = sorteio)
	var u2 := PackedVector2Array()
	u2.resize(u.size())
	for i in RESPINGOS:
		var k := v.size()
		var s := Vector2(randf(), randf())
		for canto in 4:
			v.append(Vector3.ZERO)
			u.append(Vector2((i + 0.5) / RESPINGOS, 2.0 + canto))
			u2.append(s)
		ix.append_array(PackedInt32Array([k, k + 1, k + 2, k + 1, k + 3, k + 2]))
	_cache["onda"] = _malha(v, u, PackedFloat32Array(), ix, PackedVector3Array(), PackedColorArray(), u2)
	return _cache["onda"]


## Fitas soltas, cada uma com a sua hora. `lista`: {"p" (Vector3 a partir de `pos`), "n" (para onde sai; para cima),
## "L" (comprimento, m), "w" (meia largura, m), "j" (jeito; CHAMA), "at" (atraso, s), "du" (duração, s)}. ARCO vai de "p"
## até "ate". Tudo numa malha só (duas se misturar as que têm luz própria com as que não têm).
static func fitas(raiz: Node, pos: Vector3, lista: Array, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz) or lista.is_empty():
		return
	var terreno := Efeitos._terreno(raiz)
	for acesa in [true, false]:
		var d := _malha_fitas(lista, acesa, func(p: Vector3) -> Vector3:
			# as que saem do chão acompanham o relevo; as que já nascem no alto ficam onde estão
			return V._no_chao(terreno, pos + Vector3(p.x, 0, p.z)) - pos + Vector3(0, p.y, 0) if p.y < 1.2 else p)
		if d.is_empty():
			continue
		var m := _mat(SH_FITA_ACESA if acesa else SH_FITA, pal)
		m.set_shader_parameter("cor_fumaca", pal["fumaca"])
		m.set_shader_parameter("relogio", 1.0)
		var mi := MeshInstance3D.new()
		mi.name = "Fitas"
		mi.mesh = d["malha"]
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = d["caixa"]
		raiz.add_child(mi)
		mi.global_position = pos
		V._relogio(mi, m, float(d["fim"]) + 0.05, op)


## As fitas de `lista` que têm luz própria (`acesa`) ou as que não têm, numa malha: {"malha", "caixa", "fim"} ({} = nenhuma).
static func _malha_fitas(lista: Array, acesa: bool, onde := Callable()) -> Dictionary:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedFloat32Array()
	var cor := PackedColorArray()
	var ix := PackedInt32Array()
	var fim := 0.0
	var caixa := AABB(Vector3.ZERO, Vector3.ZERO)
	var maior := 0.0
	for f in lista:
		var j := int(f.get("j", CHAMA))
		if (j in [CHAMA, ARCO, TINTA]) != acesa:
			continue
		var p: Vector3 = onde.call(f["p"]) if onde.is_valid() else f["p"]
		var nn: Vector3 = f.get("n", Vector3.UP)
		nn = nn.normalized()
		var alvo: Vector3 = f.get("ate", p)
		if j == ARCO:
			nn = (alvo - p).normalized()
		var segs: int = {CHAMA: 6, AGUA: 6, NEVOA: 4, ARCO: 12, TINTA: 7, AREIA: 5, 6: 26, JATO: 11}.get(j, 6)
		var s := randf()
		var de := v.size()
		var at := float(f.get("at", 0.0))
		var du := float(f.get("du", 1.0))
		for i in segs + 1:
			var k := float(i) / segs
			for x in [-1.0, 1.0]:
				v.append(p.lerp(alvo, k) if j == ARCO else p)
				n.append(nn)
				u.append(Vector2(x, k))
				c.append_array(PackedFloat32Array([s, float(f["L"]), j, float(f["w"])]))
				cor.append(Color(minf(at / 8.0, 1.0), minf(du / 8.0, 1.0), 0.0))
		for i in segs:
			var a := de + i * 2
			ix.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))
		fim = maxf(fim, at + du)
		maior = maxf(maior, float(f["L"]))
		caixa = caixa.expand(p)
	if v.is_empty():
		return {}
	return {"malha": _malha(v, u, c, ix, n, cor), "caixa": caixa.grow(maior * 1.4), "fim": fim}


## Tentáculos: `lista` de {"pos", "alt" (m), "gros" (fração da altura), "rumo" (Vector3, para fora), "aperta" (0–1), "atraso"}.
## op: "vida", "some", "sobe", "espera", "fecha".
static func garras(raiz: Node, lista: Array, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz) or lista.is_empty():
		return null
	var m := _mat(SH_TENTACULO, pal)
	m.set_shader_parameter("cor_acento", pal["acento"])
	for p in ["vida", "some", "sobe", "espera", "fecha"]:
		if op.has(p):
			m.set_shader_parameter(p, float(op[p]))
	var terreno := Efeitos._terreno(raiz)
	var base: Vector3 = lista[0]["pos"]
	var no := Node3D.new()
	no.name = "Garras"
	raiz.add_child(no)
	no.global_position = base
	var mm := V._multi(_malha_tentaculo(), lista.size())
	var caixa := AABB(Vector3.ZERO, Vector3.ZERO)
	var ultimo := 0.0
	var maior := 0.0
	for i in lista.size():
		var g: Dictionary = lista[i]
		var alt := float(g["alt"])
		var p := V._no_chao(terreno, g["pos"]) - base
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -V._angulo(g["rumo"])).scaled(Vector3.ONE * alt), p + Vector3(0, -0.05, 0)))
		mm.set_instance_custom_data(i, Color(float(g.get("atraso", 0.0)), randf(), float(g.get("aperta", 1.0)), float(g.get("gros", 0.1))))
		caixa = caixa.expand(p)
		ultimo = maxf(ultimo, float(g.get("atraso", 0.0)))
		maior = maxf(maior, alt)
	var mi := V._no_multi(no, mm, m, caixa.grow(maior * 1.2))
	if maior > 1.5 and not C.baixa():
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	V._relogio(no, m, ultimo + float(op.get("vida", 1.1)) + float(op.get("some", 0.45)) + 0.05, op)
	return no


## Tubo em pé de 0 a 1, raio 1 (a grossura vem de INSTANCE_CUSTOM).
static func _malha_tentaculo() -> Mesh:
	if _cache.has("tentaculo"):
		return _cache["tentaculo"]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	var lados := 6
	var gomos := 12
	for j in gomos + 1:
		for i in lados + 1:
			var a := TAU * i / lados
			v.append(Vector3(cos(a), float(j) / gomos, sin(a)))
			n.append(Vector3(cos(a), 0, sin(a)))
			u.append(Vector2(float(i) / lados, float(j) / gomos))
	for j in gomos:
		for i in lados:
			var k := j * (lados + 1) + i
			ix.append_array(PackedInt32Array([k, k + 1, k + lados + 1, k + 1, k + lados + 2, k + lados + 1]))
	_cache["tentaculo"] = _malha(v, u, PackedFloat32Array(), ix, n)
	return _cache["tentaculo"]


# ---------------------------------------------------------------- males (estados_elementais.gd)

## Corpos com efeito ao mesmo tempo na tela (metade na Baixa); os outros ficam só com o nome subindo.
const ESTADOS_MAX := 12
const SOM_ESTADO := {
	"fogo": ["fogo_brota", -13.0], "gelo": ["gelo_brota", -9.0], "agua": ["agua_jorro", -14.0],
	"raio": ["raio_cai", -14.0], "terra": ["terra_brota", -12.0], "sombra": ["sombra_brota", -12.0],
}
static var _som_estado := 0


## O inimigo de número `id` (o do anfitrião; no convidado, a cópia dele) fica com o efeito de `el` por `dura` s.
static func estado_no_inimigo(main: Node, id: int, el: String, dura: float) -> void:
	var e = main.inimigos_rede.get(id) if Rede.cliente() else instance_from_id(id)
	if e == null or not is_instance_valid(e) or not e is Node3D:
		return
	if e.is_colossus:
		estado(main, e, el, dura, float(e.hit_radius) * 0.95, 9.5)
	else:
		estado(main, e, el, dura, maxf(float(e.hit_radius) * 0.85, 0.35), 1.7 * float(e.KINDS[e.kind]["escala"]))


## Fitas do elemento em volta de um corpo (raio `r`, altura `h`), que andam com ele. No gelo e na terra saem também
## cristais ou pedras dos pés.
static func estado(main: Node, alvo: Node3D, el: String, dura: float, r: float, h: float) -> void:
	if not C.ok(main) or alvo == null or not is_instance_valid(alvo):
		return
	var pos := alvo.global_position
	var agora := Time.get_ticks_msec()
	if agora - _som_estado > 90:
		_som_estado = agora
		Fx.play_em(SOM_ESTADO[el][0], pos, SOM_ESTADO[el][1], 0.1)
	var velho := alvo.get_node_or_null("Estado_" + el)
	if velho == null and main.get_tree().get_nodes_in_group("vfx_estado").size() >= C.n(ESTADOS_MAX):
		return
	if velho != null:
		velho.name = "Estado_velho"
		velho.queue_free()
	var pal := _gelo() if el == "gelo" else Elementos.paleta(el)
	var grande := h > 5.0
	match el:
		"gelo":
			var lista: Array = []
			for i in C.n(9 if grande else 6):
				var d := _dir(TAU * (i + randf() * 0.5) / (9.0 if grande else 6.0))
				var alt := h * (randf_range(0.16, 0.3) if grande else randf_range(0.5, 0.85))
				lista.append({"pos": pos + d * r * (1.0 if grande else 0.95), "altura": alt, "largura": alt * 0.42, "pende": d * randf_range(0.15, 0.45), "atraso": randf() * 0.08})
			V.espinhos(main, lista, pal, {"vida": maxf(dura - 0.25, 0.4) if not grande else 1.4, "some": 0.35, "sombra": false})
			V.poeira(main, pos, r * 1.5, pal, {"qtd": 6, "cor": PO_FRIO, "alfa": 0.3})
		"terra":
			V.impacto(main, pos, r * 1.6, pal, {"petalas": false, "lajes": {"ergue": r * 0.22, "vida": 0.9}, "poeira": {"qtd": 6}, "faiscas": false})
		"raio":
			V.faiscas(main, pos + Vector3(0, h * 0.55, 0), r * 1.6, pal, {"qtd": 12, "cor_luz": pal["acento"]})
	Estado.vestir(alvo, el, dura, _malha_estado(el, r, h), pal)


## A malha das fitas de cada elemento, guardada por tamanho (inimigos do mesmo porte usam a mesma).
static func _malha_estado(el: String, r: float, h: float) -> Dictionary:
	var k := "estado|%s|%d|%d" % [el, roundi(r * 5.0), roundi(h * 2.5)]
	if _cache.has(k):
		return _cache[k]
	var lista: Array = []
	var grande := h > 5.0
	var qtd := {"fogo": 11, "gelo": 6, "agua": 9, "raio": 8, "terra": 7, "sombra": 9}[el] as int
	for i in (qtd if not grande else qtd + 5):
		var d := _dir(i * 2.4)
		var y := (i + 0.5) / float(qtd + (5 if grande else 0))
		var f := {"n": d, "du": 1.0}
		match el:
			"fogo":
				f.merge({"p": d * r * (1.0 - 0.45 * y) + Vector3(0, h * 0.72 * y, 0), "L": h * lerpf(0.5, 0.75, fposmod(i * 0.37, 1.0)), "w": h * 0.085, "j": CHAMA})
			"gelo":
				f.merge({"p": d * r * 0.8 + Vector3(0, h * lerpf(0.45, 0.9, y), 0), "L": h * 0.6, "w": h * 0.13, "j": NEVOA})
			"agua":
				f.merge({"p": d * r * 0.75 + Vector3(0, h * lerpf(0.35, 0.95, y), 0), "L": h * 0.55, "w": h * 0.05, "j": AGUA})
			"raio":
				var q := _dir(i * 2.4 + 1.3)
				f.merge({"p": d * r * 0.95 + Vector3(0, h * y, 0), "ate": q * r * 0.95 + Vector3(0, h * fposmod(y + 0.35, 1.0), 0), "L": h * 0.16, "w": h * 0.026, "j": ARCO})
			"terra":
				f.merge({"p": d * r * 0.8 + Vector3(0, h * lerpf(0.4, 0.95, y), 0), "L": h * 0.5, "w": h * 0.05, "j": AREIA})
			"sombra":
				f.merge({"p": d * r * 0.8 + Vector3(0, h * 0.7 * y, 0), "L": h * 0.62, "w": h * 0.07, "j": TINTA})
		if grande:
			# no colosso as fitas são menores que ele: o golpe que ele prepara tem de continuar visível
			f["L"] *= 0.6
			f["w"] *= 0.7
		lista.append(f)
	_cache[k] = _malha_fitas(lista, el in ["fogo", "raio", "sombra"])
	return _cache[k]


## Fagulha que pula de um eletrocutado para os vizinhos.
static func descarga(main: Node, pos: Vector3, ate: Array) -> void:
	var pal := Elementos.paleta("raio")
	for q in ate:
		var alvo := _chao(main, q) + Vector3(0, 1.0, 0)
		raio(main, alvo, pal, {"de": pos + Vector3(0, 1.2, 0) - alvo, "largo": 0.32, "torto": 0.45, "ramos": 2, "dura": 0.3})
		V.faiscas(main, alvo, 0.7, pal, {"qtd": 7, "cor_luz": pal["acento"]})


# ---------------------------------------------------------------- ajudantes

static func _mat(sh: Shader, pal: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("ruidos", V._tex("vfx_ruidos"))
	m.set_shader_parameter("cor_miolo", pal["nucleo"])
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	m.set_shader_parameter("t", 0.0)
	if Efeitos.ponte != null:
		Efeitos.ponte.por_no_chao(m)
	return m


static func _dir(rumo: float) -> Vector3:
	return Vector3(cos(rumo), 0.0, sin(rumo))


## O anfitrião manda as posições sem altura: cada máquina põe no chão dela (fora da Fenda, que fica noutra altura).
static func _chao(main: Node, p: Vector3) -> Vector3:
	if main.has_method("altura") and not main.masmorra.dentro(p):
		p.y = Efeitos.altura_chao(main, p)
	return p


## Som e tremor na hora em que o golpe bate. `de_perto`: habilidade de um jogador (Fx.play_perto).
static func _ao_bater(main: Node, pos: Vector3, tempo: float, som: String, vol: float, treme: float, de_perto: bool = false) -> void:
	C.depois(main, tempo, func() -> void:
		if de_perto:
			Fx.play_perto(som, pos, vol)
		else:
			Fx.play_em(som, pos, vol)
		if treme > 0.0 and is_instance_valid(main.player):
			var longe := Util.flat_dist(main.player.global_position, pos)
			if longe < 22.0:
				Fx.shake(treme * (1.0 - longe / 26.0)))


## Jogador de número `peer` (o anfitrião é o 1), nesta máquina. Fora da rede, o único que há.
static func jogador(main: Node, peer: int) -> Node3D:
	for p in main.get_tree().get_nodes_in_group("players"):
		if "peer_id" in p and int(p.peer_id) == peer:
			return p
	return main.player if is_instance_valid(main.player) else null


# ---------------------------------------------------------------- coisas que voam (ou que andam com alguém)

## As fitas de um mal presas a um corpo: acendem, ficam e somem. O fogo do jogador apaga quando ele rola.
class Estado extends MeshInstance3D:
	var resta := 1.0
	var _forca := 0.0

	static func vestir(alvo: Node3D, el: String, dura: float, d: Dictionary, pal: Dictionary) -> void:
		if d.is_empty():
			return
		var no := Estado.new()
		no.name = "Estado_" + el
		no.resta = dura
		no.mesh = d["malha"]
		var acesa: bool = el in ["fogo", "raio", "sombra"]
		var m: ShaderMaterial = load(EU)._mat(SH_FITA_ACESA if acesa else SH_FITA, pal)
		m.set_shader_parameter("cor_fumaca", pal["fumaca"])
		m.set_shader_parameter("forca", 0.0)
		no.material_override = m
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.custom_aabb = d["caixa"]
		no.add_to_group("vfx_estado")
		no.add_to_group("sem_realce")
		alvo.add_child(no)

	func _process(delta: float) -> void:
		resta -= delta
		var alvo := get_parent()
		if name == "Estado_fogo" and "dash_left" in alvo and float(alvo.dash_left) > 0.0:
			resta = minf(resta, 0.12)
		if "health" in alvo and float(alvo.health) <= 0.0:
			resta = minf(resta, 0.25)
		_forca = move_toward(_forca, 1.0 if resta > 0.25 else 0.0, delta * (6.0 if resta > 0.25 else 4.5))
		material_override.set_shader_parameter("forca", _forca)
		if resta <= 0.0:
			queue_free()



## Pedra em brasa que vem do céu com cauda de fogo.
class Cometa extends Node3D:
	const APAGA := 0.16
	var de: Vector3
	var ate: Vector3
	var espera := 0.0
	var tempo := 0.6
	var peca: MeshInstance3D
	var fogo: MeshInstance3D
	var _t := 0.0
	var _eixo := Vector3.RIGHT

	static func lancar(raiz: Node, de_: Vector3, ate_: Vector3, espera_: float, tempo_: float, tam: float, pal: Dictionary) -> void:
		var no := Cometa.new()
		no.name = "Cometa"
		no.de = de_
		no.ate = ate_
		no.espera = espera_
		no.tempo = tempo_
		raiz.add_child(no)
		no.global_position = de_
		no.visible = false
		no.peca = V.solta(no, "pedregulho", tam, pal, {"calor": 1.0, "brilho": 1.3})
		no._eixo = (ate_ - de_).cross(Vector3.UP).normalized()
		no._acender(tam, pal)

	## As chamas nascem em volta da pedra e correm para trás dela; as do meio são as mais compridas, e a cauda afina.
	func _acender(tam: float, pal: Dictionary) -> void:
		var tras := (de - ate).normalized()
		var lista: Array = []
		var qtd := C.n(13)
		for i in qtd:
			var fora := sqrt((i + 0.5) / qtd)
			var d := Vector3(cos(i * 2.4), 0.0, sin(i * 2.4)) * fora
			var alto := tam * lerpf(3.6, 1.5, fora) * randf_range(0.85, 1.15)
			lista.append({"p": (d + tras * (0.35 - 0.75 * fora)) * tam * 0.5, "n": Vector3(tras.x, 0.0, tras.z), "L": alto, "w": tam * lerpf(0.34, 0.2, fora)})
		var d: Dictionary = load(EU)._malha_fitas(lista, true)
		var m: ShaderMaterial = load(EU)._mat(SH_FITA_ACESA, pal)
		m.set_shader_parameter("cor_fumaca", pal["fumaca"])
		fogo = MeshInstance3D.new()
		fogo.mesh = d["malha"]
		fogo.material_override = m
		fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fogo.custom_aabb = d["caixa"]
		add_child(fogo)

	func _process(delta: float) -> void:
		_t += delta
		if _t < espera:
			return
		visible = true
		var k := (_t - espera) / tempo
		global_position = de.lerp(ate, minf(k, 1.0))
		if k < 1.0:
			peca.rotate(_eixo, delta * 7.0)
			return
		# a pedra se parte na batida; a cauda ainda apaga por um instante
		peca.visible = false
		var resta := 1.0 - (k - 1.0) * tempo / APAGA
		fogo.material_override.set_shader_parameter("forca", maxf(resta, 0.0))
		if resta <= 0.0:
			queue_free()


## Cristal comprido que cai de pé, crava e fica até estilhaçar.
class Lanca extends Node3D:
	const CAI := 0.24
	var chega := 1.0
	var fica := 1.0
	var alto := 16.0
	var chao := Vector3.ZERO
	var _t := 0.0
	var _cauda = null
	var _pal: Dictionary

	static func cair(raiz: Node, pos: Vector3, chega_: float, fica_: float, comp: float, pal: Dictionary) -> void:
		var no := Lanca.new()
		no.name = "Lanca"
		no.chega = chega_
		no.fica = fica_
		no.chao = pos
		no._pal = pal
		raiz.add_child(no)
		no.global_position = pos + Vector3(0, no.alto, 0)
		no.visible = false
		var torto := Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
		# de ponta para baixo, com um cristal menor cruzado
		for i in 1 if C.baixa() else 2:
			var p := V.solta(no, "cristal_%d" % (i + randi() % 2), 1.0, pal, {"calor": 0.25})
			var h := comp * (1.0 if i == 0 else 0.6)
			p.basis = Basis(Vector3.RIGHT, PI + torto.x).rotated(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3(h * 0.42, h, h * 0.42))
			p.position = Vector3(0, h * 0.8, 0) + (Vector3.ZERO if i == 0 else Vector3(0.25, comp * 0.12, 0.1))

	func _process(delta: float) -> void:
		_t += delta
		var k := (_t - chega + CAI) / CAI
		if k < 0.0:
			return
		if not visible:
			visible = true
			_cauda = V.rastro(get_parent(), self, Vector3(-0.35, 1.6, 0), Vector3(0.35, 1.6, 0), _pal, {"dura": 0.2, "corpo": 0.5})
		if k < 1.0:
			global_position = chao + Vector3(0, alto * (1.0 - k), 0)
		else:
			global_position = chao + Vector3(randf_range(-0.05, 0.05), 0, 0) * maxf(0.0, 1.0 - (_t - chega) * 6.0)
			if _cauda != null and is_instance_valid(_cauda):
				_cauda.soltar()
				_cauda = null
			if _t >= chega + fica:
				queue_free()


## Pedra arrancada do chão: sobe acesa, espera no alto e é atirada. No fim racha e some.
class Pedrao extends Node3D:
	var de: Vector3
	var ate: Vector3
	var tempo := 1.4
	var fica := 1.0
	var peca: MeshInstance3D
	var raio_m := 2.0
	var _t := 0.0
	var _pal: Dictionary
	var _bateu := false

	static func arrancar(raiz: Node, de_: Vector3, ate_: Vector3, tempo_: float, fica_: float, tam: float, pal: Dictionary) -> void:
		var no := Pedrao.new()
		no.name = "Pedrao"
		no.de = de_
		no.ate = ate_
		no.tempo = tempo_
		no.fica = fica_
		no.raio_m = tam
		no._pal = pal
		raiz.add_child(no)
		no.global_position = de_ - Vector3(0, tam, 0)
		no.peca = V.solta(no, "pedregulho", tam * 1.7, pal, {"calor": 0.8})
		var soltos := C.n(6)
		for i in soltos:
			var a := TAU * i / soltos
			var q := V.solta(no, "lasca_%d" % (i % 3), tam * randf_range(0.2, 0.36), pal, {"calor": 0.7})
			q.position = Vector3(cos(a) * tam * 1.25, randf_range(-0.7, 0.5) * tam, sin(a) * tam * 1.25)
			q.rotation = Vector3(randf(), randf(), randf()) * TAU

	func _process(delta: float) -> void:
		_t += delta
		var sobe := tempo * 0.42
		var voa := tempo - 0.42
		var alto := de + Vector3(0, 6.5, 0)
		if _t < sobe:
			global_position = (de - Vector3(0, raio_m, 0)).lerp(alto, ease(_t / sobe, 0.4))
		elif _t < voa:
			global_position = alto + Vector3(0, sin((_t - sobe) * 5.0) * 0.18, 0)
		elif _t < tempo:
			var k := (_t - voa) / (tempo - voa)
			global_position = alto.lerp(ate + Vector3(0, raio_m * 0.35, 0), k) + Vector3(0, 2.6 * 4.0 * k * (1.0 - k), 0)
		elif not _bateu:
			_bateu = true
			global_position = ate + Vector3(0, raio_m * 0.35, 0)
			for f in get_children():
				if f != peca:
					f.queue_free()
			V.param(peca, "calor", 0.2)
		if not _bateu:
			rotate_y(delta * 1.4)
			if _t > voa:
				peca.rotate(Vector3(ate.z - de.z, 0, de.x - ate.x).normalized(), delta * 6.0)
		elif _t > tempo + fica:
			V.estilhacos(get_parent(), ate, raio_m, _pal, {"qtd": 14, "tam": raio_m * 0.3, "vel": 5.0})
			V.poeira(get_parent(), ate, raio_m, _pal, {"qtd": 9})
			queue_free()


## Bola de energia que anda sozinha: em espiral para fora (raio) ou atrás de um jogador (sombra).
class Orbe extends Node3D:
	var id := 0
	var el := "raio"
	var centro: Vector3
	var rumo := 0.0
	var r0 := 3.0
	var vel := 3.0
	var giro := 0.0
	var dura := 5.0
	var peer := 0
	var frente := Vector3.FORWARD
	var _t := 0.0
	var _m: ShaderMaterial
	var _sombra: Node3D

	static func _novo(main: Node, pos: Vector3, el_: String, raio_m: float, dura_: float) -> Orbe:
		var o := Orbe.new()
		o.name = "Orbe"
		o.el = el_
		o.centro = pos
		o.dura = dura_
		o.add_to_group("orbes_elementais")
		main.add_child(o)
		o.global_position = pos + Vector3(0, 1.2, 0)
		var pal := Elementos.paleta(el_)
		var q := MeshInstance3D.new()
		q.mesh = V._quadro()
		var eu = load(EU)
		o._m = eu._mat(SH_ESFERA, pal)
		o._m.set_shader_parameter("elemento", Elementos.ORDEM.find(el_))
		o._m.set_shader_parameter("cor_acento", pal["acento"])
		o._m.set_shader_parameter("semente", randf())
		q.material_override = o._m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.scale = Vector3.ONE * raio_m * (4.4 if el_ == "raio" else 3.6)
		o.add_child(q)
		# a roda no chão diz onde ele encosta
		o._sombra = eu.aviso(main, pos, el_, 1e6, {"re": raio_m})
		return o

	static func espiral(main: Node, pos: Vector3, id_: int, rumo_: float, r0_: float, vel_: float, giro_: float, dura_: float, raio_m: float) -> void:
		var o := _novo(main, pos, "raio", raio_m, dura_)
		o.id = id_
		o.rumo = rumo_
		o.r0 = r0_
		o.vel = vel_
		o.giro = giro_
		o._andar(0.0)

	static func perseguir(main: Node, pos: Vector3, id_: int, rumo_: float, peer_: int, vel_: float, dura_: float, raio_m: float) -> void:
		var o := _novo(main, pos, "sombra", raio_m, dura_)
		o.id = id_
		o.peer = peer_
		o.vel = vel_
		o.frente = load(EU)._dir(rumo_)
		if not C.baixa():
			V.rastro(main, o, Vector3(0, -0.45, 0), Vector3(0, 0.45, 0), Elementos.paleta("sombra"), {"dura": 0.55, "corpo": 0.95})

	func _process(delta: float) -> void:
		_t += delta
		if _t >= dura:
			queue_free()
			return
		_andar(delta)
		_m.set_shader_parameter("forca", smoothstep(0.0, 0.25, _t) * (1.0 - smoothstep(dura - 0.35, dura, _t)))

	func _andar(delta: float) -> void:
		var eu = load(EU)
		var p: Vector3
		if peer == 0:
			p = eu.lugar(centro, rumo, r0, vel, giro, _t)
		else:
			var alvo: Node3D = eu.jogador(get_parent(), peer)
			frente = eu.virar(frente, global_position, alvo.global_position if alvo != null else global_position + frente, delta)
			p = global_position + frente * vel * delta
		p = eu._chao(get_parent(), p)
		global_position = p + Vector3(0, 1.15 + 0.15 * sin(_t * 4.0 + id), 0)
		if is_instance_valid(_sombra):
			_sombra.global_position = p

	func _exit_tree() -> void:
		if is_instance_valid(_sombra):
			_sombra.queue_free()


## Onde está, em `t` s, um orbe em espiral. O anfitrião usa a mesma conta para o dano.
static func lugar(centro: Vector3, rumo: float, r0: float, vel: float, giro: float, t: float) -> Vector3:
	return centro + _dir(rumo + giro * t) * (r0 + vel * t)


## Quanto um orbe faminto consegue virar por segundo atrás do alvo (rad).
const VIRA := 1.7


static func virar(frente: Vector3, de: Vector3, alvo: Vector3, delta: float) -> Vector3:
	var quer := alvo - de
	quer.y = 0.0
	if quer.length() < 0.05:
		return frente
	var ang := wrapf(V._angulo(quer) - V._angulo(frente), -PI, PI)
	return _dir(V._angulo(frente) + clampf(ang, -VIRA * delta, VIRA * delta))
