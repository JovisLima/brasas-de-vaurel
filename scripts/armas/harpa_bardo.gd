## Harpa de Vaurel (raio), a arma do Bardo. O que é só dela é a NOTA: ele não bate, toca. Cada golpe pega as cordas de um
## jeito, a nota sai desenhada, voa com a pauta ondulando atrás e soa em quem acerta; o pesado é o acorde inteiro.
## A harpa fica na mão esquerda o tempo todo (camada_harpa.gd); a direita está livre. Nos quadros, "b" é para onde o pilar
## aponta e "br" para que lado as cordas abrem (0 = frente, -90 = direita).
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")

const CIMA := Vector3.UP
const PAL := {"nucleo": Color(1.0, 0.95, 1.0), "energia": Color(0.74, 0.46, 1.0), "borda": Color(0.2, 0.07, 0.34), "fumaca": Color(0.52, 0.44, 0.62),
	"acento": Color(1.0, 0.8, 0.42), "queimado": Color(0.07, 0.03, 0.1), "materia": "sombra"}
const OURO := {"energia": Color(1.0, 0.72, 0.28), "borda": Color(0.36, 0.17, 0.05), "nucleo": Color(1.0, 0.97, 0.86)}
const CURA := {"energia": Color(0.46, 0.92, 0.5), "borda": Color(0.06, 0.26, 0.11), "nucleo": Color(1.0, 1.0, 0.86)}
const VISUAL := {"pal": PAL, "corte": {"pontas": "onda", "grosso": 0.5, "some": 0.26}}
const ATIRA := true

## A harpa em repouso na mão, como no clipe da espera.
const EM_PE := {"e": [0.1, -0.2, 0.3], "b": [130.0, 82.0], "br": -53.0}


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	var gh := _com(_com(g["g1"], EM_PE), {"tg": -8.0, "m": [2.0, -10.0, 0.36], "corda": 0.0})
	var t := {"eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}
	# um dedo: pinça uma corda e a mão abre para fora, soltando a nota
	mov.call("nota_dedo", _com(t, {"acerto": 0.2, "prox": 0.42, "volta": 0.4, "dur": 0.84}), [
		[0.0, gh],
		[0.09, {"q": [0.02, -0.05, -0.03], "qg": 2.0, "tg": 6.0, "ti": 5.0, "m": [22.0, -4.0, 0.42], "e": [0.12, -0.18, 0.3], "ci": 6.0}],
		[0.135, {"m": [20.0, 0.0, 0.43]}],
		[0.2, {"q": [-0.02, -0.08, 0.05], "qg": -12.0, "tg": -24.0, "ti": 8.0, "m": [-26.0, 10.0, 0.6], "e": [0.1, -0.16, 0.36], "b": [120.0, 76.0], "ci": 0.0, "pe": [0.03, 0.22, 0.0, 0.0], "pd": [-0.05, -0.14, 0.04, -28.0]}],
		[0.27, {"tg": -30.0, "m": [-42.0, 16.0, 0.57]}],
		[0.4, {"tg": -24.0, "m": [-36.0, 0.0, 0.46]}],
		[0.84, gh]])
	# a volta da mão: as costas dos dedos varrem as cordas de fora para dentro, e a harpa abre para a esquerda
	mov.call("nota_volta", _com(t, {"acerto": 0.2, "prox": 0.42, "volta": 0.4, "dur": 0.84}), [
		[0.0, _com(gh, {"tg": -24.0, "m": [-36.0, 0.0, 0.46]})],
		[0.08, {"q": [-0.03, -0.05, -0.04], "qg": -16.0, "tg": -32.0, "ti": 2.0, "tl": -3.0, "m": [-54.0, 8.0, 0.5], "e": [0.02, -0.16, 0.36], "br": -66.0}],
		[0.2, {"q": [0.03, -0.09, 0.05], "qg": 12.0, "tg": 18.0, "ti": 9.0, "tl": 4.0, "m": [16.0, 2.0, 0.46], "e": [0.2, -0.16, 0.3], "br": -36.0, "b": [112.0, 74.0], "pd": [-0.03, 0.2, 0.0, -4.0], "pe": [0.03, -0.1, 0.05, 18.0]}],
		[0.27, {"tg": 30.0, "m": [44.0, 0.0, 0.42], "e": [0.25, -0.16, 0.24]}],
		[0.4, {"tg": 24.0, "m": [40.0, -10.0, 0.38]}],
		[0.84, gh]])
	# leque: ergue a harpa e a mão escorre das cordas finas às grossas; três notas saem abertas
	mov.call("nota_leque", _com(t, {"acerto": 0.34, "prox": 0.64, "volta": 0.62, "dur": 1.12}), [
		[0.0, _com(gh, {"tg": 18.0, "m": [34.0, -10.0, 0.38]})],
		[0.16, {"q": [0.0, 0.02, -0.07], "qg": 6.0, "tg": 10.0, "ti": -14.0, "tl": 3.0, "ci": -14.0, "m": [12.0, 58.0, 0.5], "e": [0.1, 0.14, 0.34], "b": [160.0, 70.0], "br": -60.0, "salto": 0.0, "pe": [0.04, 0.12, 0.05, 8.0], "pd": [-0.05, -0.14, 0.05, -20.0]}],
		[0.24, {"m": [14.0, 50.0, 0.5], "salto": 0.06}],
		[0.34, {"q": [0.0, -0.13, 0.07], "qg": -10.0, "tg": -16.0, "ti": 14.0, "tl": 0.0, "ci": 4.0, "m": [2.0, 0.0, 0.54], "e": [0.1, 0.02, 0.44], "b": [60.0, 72.0], "br": -50.0, "salto": 0.0, "pe": [0.05, 0.28, 0.0, 2.0], "pd": [-0.06, -0.2, 0.06, -28.0]}],
		[0.42, {"tg": -26.0, "ti": 18.0, "m": [-22.0, -30.0, 0.56]}],
		[0.62, {"q": [0.0, -0.1, 0.04], "tg": -24.0, "ti": 12.0, "m": [-32.0, -30.0, 0.48], "e": [0.1, -0.08, 0.38], "b": [100.0, 78.0]}],
		[1.12, gh]])
	for forte in [false, true]:
		# acorde cheio: recua com a harpa no ombro, a mão lá atrás, e empurra tudo para a frente batendo em todas as cordas
		mov.call("nota_cheia" + ("_forte" if forte else ""), _com(t, {"acerto": 0.54, "segura": 0.34, "prox": 0.96, "volta": 0.9, "dur": 1.42, "anda": 0.0}), [
			[0.0, gh],
			[0.15, {"q": [0.0, -0.1, 0.03], "tg": -10.0, "ti": 14.0, "ci": 10.0, "m": [10.0, -8.0, 0.4], "e": [0.1, -0.24, 0.3]}],
			[0.34, {"q": [0.03, -0.14, -0.12], "qg": 18.0, "tg": 30.0, "ti": -12.0, "tl": 7.0, "cg": -4.0, "ci": -4.0, "m": [-74.0, 32.0, 0.52], "e": [0.2, -0.02, 0.2], "b": [168.0, 66.0], "br": -40.0, "salto": 0.0,
				"pe": [0.06, 0.1, 0.0, 26.0], "pd": [-0.08, -0.26, 0.0, -16.0]}],
			[0.45, {"q": [0.02, -0.02 if forte else -0.12, -0.02], "tg": 16.0, "ti": -6.0, "m": [-44.0, 30.0, 0.56], "e": [0.14, 0.02 if forte else -0.06, 0.32], "salto": 0.3 if forte else 0.03}],
			[0.54, {"q": [0.0, -0.27, 0.15], "qg": -8.0, "qi": 8.0, "tg": -12.0, "ti": 20.0, "tl": 0.0, "cg": 0.0, "ci": 4.0, "m": [12.0, 0.0, 0.52], "e": [0.12, -0.06, 0.5], "b": [30.0, 66.0], "br": -60.0, "salto": 0.0,
				"pe": [0.08, 0.38, 0.0, 4.0], "pd": [-0.1, -0.28, 0.1, -24.0]}],
			[0.61, {"tg": -28.0, "ti": 22.0, "m": [-28.0, 4.0, 0.62]}],
			[0.74, {"tg": -36.0, "ti": 12.0, "m": [-58.0, 22.0, 0.6]}],
			[0.9, {"q": [0.0, -0.21, 0.1], "tg": -32.0, "ti": 9.0, "m": [-56.0, 14.0, 0.54], "e": [0.12, -0.1, 0.42], "b": [70.0, 76.0]}],
			[1.42, gh]])


# ---------------------------------------------------------------- a nota

## Do meio das cordas, à frente da mão que segura a harpa.
static func saida(p) -> Vector3:
	var e: Node3D = p.corpo.punho_esq
	var frente: Vector3 = p.facing
	return (e.global_position if e != null and e.is_inside_tree() else p.global_position + Vector3(0, 1.25, 0) + frente * 0.4) + frente * 0.4


static func voo(t, pal: Dictionary) -> void:
	var tempo := float(t.alcance) / float(t.g["vel"])
	var cheia: bool = String(t.nome).begins_with("nota_cheia")
	var forte: bool = String(t.nome).ends_with("_forte")
	var tam := (1.3 if forte else 1.05) if cheia else 0.8
	# a volta da mão toca em ouro; as outras, em lilás
	var cor := _com(pal, OURO) if t.nome == "nota_volta" else pal
	_nota(t, Vector3(-0.12, -0.35, 0.0) * tam, cor, 0.0, tam, {"largo": 0.14 * tam, "risca": 0.03, "segura": tempo + 0.2, "some": 0.1, "sobe": 0.0})
	# a pauta: linhas que ondulam atrás dela, presas no voo
	var n := 5 if cheia else 3
	var longe := 2.6 if cheia else 1.5
	var l: Array = []
	for i in n:
		var y := (float(i) / (n - 1) - 0.5) * (0.62 if cheia else 0.34) * (1.25 if forte else 1.0)
		var fio: Array = []
		for j in 13:
			var u := j / 12.0
			fio.append(Vector3(y * 0.55 * (1.0 - 0.6 * u), y * (1.0 - 0.6 * u) + 0.1 * sin(u * 8.0 + i * 0.5) * u, 0.1 + longe * u))
		l.append(fio)
	K.linhas(t, t.global_transform, l, cor, {"largo": 0.03 if cheia else 0.022, "risca": 0.12, "segura": tempo + 0.1, "some": 0.1, "afina": 0.5, "ondula": 0.05})
	var o: Vector3 = t.global_position
	K.aro(t.main, K.de_frente(o, t.dir), 0.1, 1.15 if cheia else 0.6, cor, {"pontas": "onda", "fundo": 0.2, "largura": 0.24 if cheia else 0.15, "dupla": 1.0, "some": 0.24})
	if cheia:
		K.estrela(t.main, Vector3.ZERO, 1.1, _com(pal, OURO), {"dura": 0.2, "giro": randf()}).global_position = o
		# anéis de som pelo caminho
		var vel := float(t.g["vel"])
		var d := 1.6
		while d < float(t.alcance) - 0.4:
			K.aro(t.main, K.de_frente(o + t.dir * d, t.dir), 0.2, 0.95 if forte else 0.75, cor, {"pontas": "onda", "fundo": 0.2, "largura": 0.18, "some": 0.26, "atraso": d / vel, "corpo": 0.7})
			d += 1.8


static func chegou(t, alvo, pal: Dictionary) -> void:
	var o: Vector3 = t.global_position
	var cor := _com(pal, OURO) if t.nome == "nota_volta" else pal
	if alvo == null:
		M.faiscas(t.main, o, 0.4, cor, {"qtd": 6, "dir": t.dir * 0.6, "vida": 0.35, "gravidade": 1.0})
		return
	K.estrela(t.main, Vector3.ZERO, 0.75, cor, {"dura": 0.16, "giro": randf() * PI}).global_position = o
	K.aro(t.main, K.de_frente(o, t.dir), 0.12, 0.85, cor, {"pontas": "onda", "fundo": 0.2, "largura": 0.22, "dupla": 1.0, "some": 0.28})
	for i in 2:
		_nota(t.main, _local(t.main, o) + Vector3(randf_range(-0.4, 0.4), 0.2 + 0.25 * i, randf_range(-0.4, 0.4)), cor, 0.05 * i, 0.3, {"segura": 0.2, "some": 0.3})
	M.faiscas(t.main, o, 0.4, cor, {"qtd": 7, "vida": 0.4, "gravidade": 1.5})


## O acorde cheio abre em roda: anéis de som, a pauta no chão e as notas que pulam para fora.
static func estouro(t, centro: Vector3, r: float, pal: Dictionary) -> void:
	var grande := r > 2.6
	var ouro := _com(pal, OURO)
	Fx.play_em("harpa_e", centro, -2.0, 0.04, 1.0)
	K.circulo(t.main, centro, r, "pauta", pal, {"partes": 11.0, "traco": 0.02, "enche": 0.07, "abre": 0.12, "segura": 0.45, "some": 0.45, "gira": 0.12})
	for i in 3:
		K.aro(t.main, Transform3D(Basis.IDENTITY, centro + CIMA * (0.25 + 0.4 * i)), 0.3, r * (1.0 - 0.14 * i), ouro if i == 1 else pal, {"pontas": "onda", "fundo": 0.22, "largura": r * 0.2, "dupla": 1.0, "some": 0.42, "atraso": 0.06 * i, "abaula": 0.15})
	K.estrela(t.main, Vector3.ZERO, r * 0.62, pal, {"dura": 0.22, "giro": randf()}).global_position = centro + CIMA * 0.9
	M.clarao(t.main, centro, r * 0.6, pal, G.CHAO)
	var n := 7 if grande else 5
	for i in n:
		var d := Vector3.FORWARD.rotated(CIMA, TAU * i / n + randf_range(-0.2, 0.2))
		_solta(t.main, centro + CIMA * 0.8 + d * 0.4, centro + d * r * 0.85 + CIMA * 0.7, 0.32, ouro if i % 2 == 0 else pal, 0.42)
	M.faiscas(t.main, centro + CIMA * 0.6, r * 0.5, ouro, {"qtd": 16, "vida": 0.6, "gravidade": 2.0})


static func fim(_t, _pal: Dictionary) -> void:
	pass


# ---------------------------------------------------------------- passiva

## Nota viva: a música que sobrou cura quem está perto, duas notas subindo em volta de cada um.
static func _nota_viva(e) -> void:
	var verde := _com(e.pal, CURA)
	K.aro(e.main, Transform3D(Basis.IDENTITY, e.pos + CIMA * 0.2), 0.5, 3.0, verde, {"pontas": "onda", "fundo": 0.2, "largura": 0.4, "dupla": 1.0, "some": 0.5, "corpo": 0.6})
	for q: Vector3 in e.extra[0]:
		K.linhas(e.main, q, [K.helice(0.7, 0.35, 1.9, 1.0), K.helice(0.7, 0.35, 1.9, 1.0, PI)], verde, {"largo": 0.04, "risca": 0.4, "segura": 0.05, "some": 0.35, "rabo": 0.5})
		for i in 2:
			var a := PI * i + randf()
			_nota(e.main, _local(e.main, q) + Vector3(cos(a) * 0.6, 0.9 + 0.3 * i, sin(a) * 0.6), verde if i == 0 else _com(e.pal, OURO), 0.08 * i, 0.4, {})


# ---------------------------------------------------------------- ajudantes

static func _nota(pai: Node, pos: Vector3, pal: Dictionary, atraso: float, tam: float, op: Dictionary) -> void:
	load("res://scripts/vfx_habilidades.gd").nota(pai, pos, pal, atraso, tam, op)


static func _solta(pai: Node, de: Vector3, ate: Vector3, dura: float, pal: Dictionary, tam: float) -> void:
	load("res://scripts/vfx_habilidades.gd").NotaVoa.solta(pai, de, ate, dura, pal, tam)


static func _local(pai: Node, pos: Vector3) -> Vector3:
	return (pai as Node3D).to_local(pos) if pai is Node3D else pos


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
