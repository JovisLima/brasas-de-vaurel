## Arco da Sentinela (gelo): a única que atira. O que é só dele é a FLECHA: um cristal comprido que voa com uma fita de
## geada atrás, fica fincado e brota. O segundo tiro vai rente ao chão e deixa pingentes no caminho; o ataque pesado é uma
## lança que atravessa todo mundo. O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")
const Basico = preload("res://scripts/vfx_basico.gd")

const CIMA := Vector3.UP
const VISUAL := {"materia": "gelo", "satura": 1.15, "corte": {"pontas": "agulha", "grosso": 0.7, "some": 0.25}}
## Tem o desenho do próprio projétil: saida(), voo(), chegou() e fim() (vfx_tiro.gd).
const ATIRA := true
## Do +Y das malhas para o -Z do projétil.
const DEITA := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
## Estilhaço miúdo: na matéria "gelo" a quina branca (7,5 cm) cobre a peça inteira, e ela vira confete.
const LASCA := {"materia": "pedra", "cor_a": Color(0.24, 0.46, 0.62), "cor_b": Color(0.6, 0.83, 0.94)}

## Onde os pés estão na guarda deste arco: o golpe sai daí e volta para aí, senão eles escorregam nas duas pontas.
const GUARDA_E := [0.06, 0.23, 0.0, -17.0]
const GUARDA_D := [-0.015, -0.17, 0.0, -32.0]

static var _flecha: ArrayMesh


# ---------------------------------------------------------------- movimentos

## Todo tiro tem quatro tempos: a mão pega a corda, puxa até o queixo com o corpo de lado, solta (a mão corre para trás)
## e o arco cai para a frente. O arco vai um pouco deitado, senão a câmera do alto só vê um risco.
static func movimentos(mov: Callable, g: Dictionary) -> void:
	var ga := _com(g["g1"], {"qg": -20.0, "tg": -30.0, "cg": 4.0, "m": [-52.0, -44.0, 0.42], "e": [0.3, -0.24, 0.34], "b": [-70.0, 48.0], "br": 0.0, "corda": 0.0,
			"pe": GUARDA_E, "pd": GUARDA_D})
	# em pé: puxada curta e seca
	mov.call("arco_tiro", {"acerto": 0.23, "prox": 0.47, "volta": 0.46, "dur": 0.9, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.06, {"tg": -44.0, "e": [0.3, -0.14, 0.32], "m": [20.0, -26.0, 0.42], "corda": 0.0, "b": [-88.0, 56.0]}],
		[0.09, {"corda": 1.0}],
		[0.18, {"q": [-0.01, -0.07, -0.04], "qg": -44.0, "tg": -70.0, "ti": -3.0, "tl": -3.0, "cg": -2.0, "e": [0.52, 0.03, 0.22], "m": [-38.0, 42.0, 0.2],
			"corda": 1.0, "b": [-90.0, 62.0], "pe": [0.06, 0.23, 0.0, -8.0], "pd": [-0.03, -0.18, 0.0, -56.0]}],
		[0.225, {"m": [-46.0, 40.0, 0.21], "corda": 1.0}],
		[0.235, {"corda": 0.0}],
		[0.29, {"q": [0.0, -0.06, 0.02], "tg": -76.0, "ti": 2.0, "m": [-118.0, 14.0, 0.44], "e": [0.55, 0.0, 0.2], "b": [-90.0, 46.0]}],
		[0.46, {"tg": -66.0, "m": [-108.0, -8.0, 0.44], "e": [0.5, -0.06, 0.24], "b": [-88.0, 40.0]}],
		[0.9, ga]])
	# o segundo sai de baixo: joelho dobrado, arco tombado para o outro lado, flecha rente ao chão
	mov.call("arco_segundo", {"acerto": 0.22, "prox": 0.45, "volta": 0.44, "dur": 0.88, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, _com(ga, {"tg": -66.0, "qg": -44.0, "m": [-108.0, -8.0, 0.44], "e": [0.5, -0.06, 0.24], "b": [-88.0, 40.0], "pe": [0.06, 0.23, 0.0, -8.0], "pd": [-0.03, -0.18, 0.0, -56.0]})],
		[0.06, {"q": [0.0, -0.18, 0.02], "tg": -48.0, "ti": 12.0, "e": [0.3, -0.26, 0.3], "m": [22.0, -36.0, 0.42], "corda": 0.0, "b": [-20.0, 84.0],
			"pe": [0.055, 0.3, 0.1, 0.0]}],
		[0.09, {"corda": 1.0, "pd": [-0.045, -0.24, 0.1, -54.0]}],
		[0.17, {"q": [-0.02, -0.33, -0.02], "qg": -40.0, "qi": 6.0, "tg": -72.0, "ti": 8.0, "tl": 10.0, "cg": -2.0, "ci": 8.0, "e": [0.52, -0.12, 0.2],
			"m": [-40.0, 8.0, 0.22], "corda": 1.0, "b": [68.0, 42.0], "pe": [0.05, 0.37, 0.0, 8.0], "pd": [-0.06, -0.3, 0.06, -50.0]}],
		[0.215, {"m": [-48.0, 6.0, 0.23], "corda": 1.0, "b": [68.0, 42.0]}],
		[0.225, {"corda": 0.0}],
		[0.28, {"tg": -80.0, "ti": 10.0, "m": [-120.0, 0.0, 0.46], "e": [0.55, -0.14, 0.18], "b": [74.0, 36.0]}],
		[0.44, {"q": [-0.02, -0.28, -0.02], "tg": -70.0, "m": [-112.0, -14.0, 0.45], "b": [80.0, 34.0]}],
		# o arco volta em pé pela frente: deitado, a lâmina de baixo atravessava a coxa
		[0.51, {"b": [10.0, 74.0]}],
		[0.6, {"b": [-86.0, 44.0]}]] + _passos(0.44, 0.14, [0.05, 0.37, 0.0, 8.0], [-0.06, -0.3, 0.06, -50.0], {"q": [-0.02, -0.26, -0.02], "qg": -29.0, "qi": 4.0,
			"tg": -66.0, "ti": 8.0, "tl": 6.0, "cg": 0.0, "ci": 5.0, "m": [-107.0, -18.0, 0.45], "e": [0.5, -0.16, 0.24], "b": [-86.0, 44.0]}) + [[0.88, ga]])
	# três de uma vez: gira o arco deitado, sobe no pulo e abre o leque
	mov.call("arco_leque", {"acerto": 0.33, "prox": 0.62, "volta": 0.6, "dur": 1.1, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, _com(ga, {"q": [-0.02, -0.28, -0.02], "tg": -70.0, "qg": -40.0, "m": [-112.0, -14.0, 0.45], "e": [0.55, -0.14, 0.18], "b": [80.0, 34.0],
			"pe": [0.05, 0.37, 0.0, 8.0], "pd": [-0.06, -0.3, 0.06, -50.0]})],
		[0.1, {"q": [0.0, -0.2, 0.0], "qg": -20.0, "tg": -40.0, "ti": 14.0, "m": [18.0, -30.0, 0.42], "e": [0.24, -0.2, 0.32], "corda": 0.0, "b": [92.0, 12.0], "salto": 0.0}],
		[0.13, {"corda": 1.0}],
		[0.25, {"q": [0.0, 0.05, -0.04], "qg": -34.0, "tg": -64.0, "ti": -10.0, "tl": -2.0, "cg": -2.0, "ci": 8.0, "e": [0.51, 0.2, 0.22], "m": [-36.0, 26.0, 0.2],
			"corda": 1.0, "b": [90.0, 6.0], "salto": 0.26, "pe": [0.05, 0.14, 0.18, 6.0], "pd": [-0.05, -0.28, 0.3, -40.0]}],
		[0.325, {"m": [-44.0, 24.0, 0.21], "corda": 1.0, "salto": 0.24}],
		[0.335, {"corda": 0.0}],
		[0.39, {"tg": -78.0, "ti": -2.0, "m": [-122.0, 16.0, 0.48], "e": [0.56, 0.0, 0.18], "b": [90.0, 2.0], "salto": 0.12}],
		[0.48, {"q": [0.0, -0.2, 0.02], "ti": 12.0, "salto": 0.0, "pe": [0.06, 0.24, 0.0, -8.0], "pd": [-0.025, -0.18, 0.0, -48.0]}],
		[0.62, {"q": [0.0, -0.14, 0.02], "tg": -66.0, "m": [-108.0, -10.0, 0.45], "b": [88.0, 14.0]}],
		[0.71, {"b": [14.0, 72.0]}],
		[0.82, {"b": [-86.0, 44.0]}],
		[0.94, _com(ga, {"q": [0.0, -0.12, 0.02], "qg": -27.0, "tg": -62.0, "ti": 10.0, "ci": 5.0, "m": [-103.0, -14.0, 0.45], "e": [0.48, -0.15, 0.24], "b": [-86.0, 44.0]})],
		[1.1, ga]])
	for forte in [false, true]:
		# pesado: um joelho no chão, o arco em pé, a corda passa do queixo e treme até soltar
		mov.call("arco_perfura" + ("_forte" if forte else ""), {"acerto": 0.5, "segura": 0.34, "prox": 0.98, "volta": 0.9, "dur": 1.5, "anda": 0.0,
				"eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
			[0.0, ga],
			[0.1, {"q": [0.0, -0.2, 0.0], "tg": -40.0, "ti": 16.0, "ci": 6.0, "e": [0.27, -0.23, 0.31], "m": [14.0, -31.0, 0.41], "corda": 0.0, "b": [-80.0, 66.0],
				"pe": [0.06, 0.32, 0.08, -6.0], "pd": [-0.02, -0.17, 0.0, -36.0]}],
			[0.14, {"corda": 1.0}],
			[0.2, {"pe": [0.06, 0.4, 0.0, 6.0], "pd": [-0.03, -0.23, 0.12, -44.0]}],
			[0.22, {"m": [14.0, -8.0, 0.32], "corda": 1.0}],
			[0.34, {"q": [-0.02, -0.42, -0.08], "qg": -50.0, "qi": 0.0, "tg": -78.0, "ti": -6.0, "tl": -5.0, "cg": -4.0, "ci": 2.0, "e": [0.54, 0.08, 0.17], "m": [-52.0, 34.0, 0.26],
				"corda": 1.0, "b": [-90.0, 70.0], "pe": [0.06, 0.4, 0.0, 6.0], "pd": [-0.04, -0.34, 0.07, -56.0]}],
			[0.49, {"q": [-0.02, -0.44, -0.12], "tg": -81.0, "ti": -9.0, "m": [-60.0, 32.0, 0.28], "corda": 1.0}],
			[0.505, {"corda": 0.0}],
			[0.56, {"q": [0.0, -0.4, 0.06], "tg": -86.0, "ti": 6.0, "m": [-126.0, 10.0, 0.52], "e": [0.57, 0.02, 0.13], "b": [-90.0, 44.0]}],
			[0.68, {"q": [0.0, -0.38, 0.04], "tg": -80.0, "m": [-122.0, 0.0, 0.5], "b": [-90.0, 36.0]}],
			[0.9, {"q": [0.0, -0.34, 0.02], "tg": -72.0, "m": [-112.0, -14.0, 0.46], "e": [0.52, -0.06, 0.2], "b": [-88.0, 38.0]}]]
			+ _passos(0.9, 0.18, [0.06, 0.4, 0.0, 6.0], [-0.04, -0.34, 0.07, -56.0], {"q": [0.0, -0.32, 0.02], "qg": -34.0, "qi": 1.0, "tg": -69.0, "ti": 5.0, "tl": -2.0,
				"cg": 0.0, "ci": 2.0, "m": [-108.0, -17.0, 0.45], "e": [0.51, -0.07, 0.21], "b": [-87.0, 39.0]}) + [[1.5, ga]])
	# Especial: a flecha cresce no arco; ele a puxa com o corpo todo e é empurrado para trás quando ela sai
	mov.call("flecha_da_sentinela", {"acerto": 0.52, "prox": 1.02, "volta": 0.96, "dur": 1.5, "anda": 0.0, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.06, {"pe": [0.06, 0.28, 0.1, -4.0]}],
		[0.12, {"q": [0.02, -0.14, 0.06], "qg": 10.0, "tg": 6.0, "ti": 20.0, "ci": 4.0, "e": [-0.04, -0.2, 0.44], "m": [22.0, -30.0, 0.38], "corda": 0.0, "b": [-88.0, 20.0],
			"pe": [0.06, 0.34, 0.0, 8.0], "pd": [-0.02, -0.17, 0.0, -32.0]}],
		[0.17, {"corda": 1.0}],
		[0.26, {"m": [12.0, 3.0, 0.22], "pd": [-0.04, -0.27, 0.12, -50.0]}],
		[0.4, {"q": [-0.02, -0.24, -0.16], "qg": -56.0, "tg": -84.0, "ti": -14.0, "tl": -8.0, "cg": -6.0, "ci": -4.0, "e": [0.56, 0.12, 0.08], "m": [-64.0, 34.0, 0.3], "corda": 1.0,
			"b": [-90.0, 74.0], "pe": [0.06, 0.34, 0.0, 8.0], "pd": [-0.06, -0.38, 0.0, -66.0]}],
		[0.51, {"q": [-0.02, -0.27, -0.2], "ti": -17.0, "m": [-68.0, 32.0, 0.32], "corda": 1.0}],
		[0.525, {"corda": 0.0, "pd": [-0.06, -0.38, 0.0, -66.0]}],
		[0.58, {"q": [0.0, -0.16, -0.1], "tg": -90.0, "ti": -4.0, "m": [-130.0, 16.0, 0.54], "e": [0.57, 0.1, 0.06], "b": [-90.0, 46.0]}],
		[0.64, {"pd": [-0.06, -0.45, 0.0, -66.0]}],
		[0.74, {"q": [0.0, -0.22, -0.18], "tg": -84.0, "ti": -8.0, "m": [-126.0, 4.0, 0.52], "b": [-90.0, 40.0]}],
		[0.96, {"q": [0.0, -0.16, -0.08], "tg": -70.0, "ti": 0.0, "m": [-112.0, -14.0, 0.46], "e": [0.52, -0.06, 0.2], "b": [-88.0, 38.0]}]]
		+ _passos(0.96, 0.17, [0.06, 0.34, 0.0, 8.0], [-0.06, -0.45, 0.0, -66.0], {"q": [0.0, -0.15, -0.07], "qg": -35.0, "qi": 2.0, "tg": -66.0, "ti": 1.0, "tl": -3.0,
			"cg": 0.0, "ci": 0.0, "m": [-107.0, -17.0, 0.45], "e": [0.51, -0.08, 0.22], "b": [-87.0, 38.0]}) + [[1.5, ga]])
	# Suprema: um joelho no chão, o arco virado para o céu
	mov.call("chuva_de_vigilia", {"acerto": 0.58, "prox": 1.1, "volta": 1.02, "dur": 1.6, "anda": 0.0, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.14, {"q": [0.0, -0.26, 0.04], "tg": -20.0, "ti": 26.0, "ci": 14.0, "e": [0.12, -0.3, 0.32], "m": [16.0, -40.0, 0.38], "corda": 0.0, "b": [-88.0, 20.0],
			"pe": [0.06, 0.32, 0.11, -4.0], "pd": [-0.02, -0.17, 0.0, -36.0]}],
		[0.2, {"corda": 1.0}],
		[0.25, {"pe": [0.06, 0.38, 0.0, 8.0], "pd": [-0.03, -0.21, 0.11, -44.0]}],
		[0.42, {"q": [-0.02, -0.38, -0.08], "qg": -46.0, "tg": -70.0, "ti": -30.0, "tl": -16.0, "cg": -14.0, "ci": -44.0, "e": [0.4, 0.38, 0.22], "m": [-66.0, 2.0, 0.24], "corda": 1.0,
			"b": [-132.0, 36.0], "br": 0.0, "pe": [0.06, 0.38, 0.0, 8.0], "pd": [-0.04, -0.32, 0.07, -56.0]}],
		[0.57, {"q": [-0.02, -0.4, -0.1], "ti": -34.0, "m": [-70.0, -2.0, 0.27], "corda": 1.0}],
		[0.585, {"corda": 0.0}],
		[0.64, {"q": [0.0, -0.3, -0.04], "ti": -30.0, "m": [-116.0, -30.0, 0.5], "e": [0.4, 0.42, 0.1]}],
		[0.84, {"q": [0.0, -0.3, -0.04], "ti": -26.0, "ci": -40.0, "m": [-108.0, -34.0, 0.48]}],
		[1.02, {"q": [0.0, -0.2, 0.0], "ti": -8.0, "ci": -16.0, "m": [-92.0, -36.0, 0.45], "e": [0.42, 0.06, 0.26], "b": [-88.0, 40.0]}]]
		+ _passos(1.02, 0.18, [0.06, 0.38, 0.0, 8.0], [-0.04, -0.32, 0.07, -56.0], {"q": [0.0, -0.18, 0.0], "qg": -31.0, "qi": 2.0, "tg": -47.0, "ti": -6.0, "tl": -7.0,
			"cg": -4.0, "ci": -13.0, "m": [-88.0, -37.0, 0.45], "e": [0.42, 0.03, 0.27], "b": [-86.0, 40.0]}) + [[1.6, ga]])


## A volta à guarda: a partir de `t`, primeiro o pé da frente e depois o de trás, cada um erguido por `passo` s, enquanto o
## resto do corpo assenta em `fica`. Sem isto os dois voltavam arrastados no chão ao mesmo tempo.
static func _passos(t: float, passo: float, pe: Array, pd: Array, fica: Dictionary) -> Array:
	return [
		[t + 0.001, {"pe": pe}],
		[t + passo * 0.5, {"pe": [0.06, (float(pe[1]) + float(GUARDA_E[1])) * 0.5, 0.12, -5.0]}],
		[t + passo, {"pe": GUARDA_E, "pd": pd}],
		[t + passo * 1.55, {"pd": [-0.035, (float(pd[1]) + float(GUARDA_D[1])) * 0.5, 0.34, -44.0]}],
		[t + passo * 2.2, _com(fica, {"pe": GUARDA_E, "pd": GUARDA_D})]]


# ---------------------------------------------------------------- a flecha

## Um cristal de ponta comprida, com a haste fina e três penas de gelo. Aponta para +Y e tem 1 m, com o meio na origem.
static func _malha() -> Mesh:
	if _flecha == null:
		var s := SurfaceTool.new()
		s.append_from(M._malha("fuso"), 0, Transform3D(Basis.from_scale(Vector3(0.13, 0.8, 0.13)), Vector3(0, -0.46, 0)))
		s.append_from(M._malha("cristal_1"), 0, Transform3D(Basis.from_scale(Vector3(0.3, 0.3, 0.3)), Vector3(0, 0.2, 0)))
		var pena := _pena()
		for k in 3:
			s.append_from(pena, 0, Transform3D(Basis(Vector3.UP, TAU * k / 3.0), Vector3.ZERO))
		_flecha = s.commit()
	return _flecha


## Uma pena de flecha: lâmina rente à haste, fina na beira e varrida para trás. Os cristais inteiros que faziam as vezes dela
## abriam uma forquilha na traseira. COLOR como nas malhas prontas: distância até a quina, sorteio, altura, peça.
static func _pena() -> Mesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var cor := PackedColorArray()
	for lado: float in [1.0, -1.0]:
		var raiz_a := Vector3(0.008, -0.17, 0.009 * lado)
		var raiz_b := Vector3(0.008, -0.45, 0.009 * lado)
		var beira := [Vector3(0.056, -0.3, 0.0), Vector3(0.08, -0.42, 0.0), Vector3(0.077, -0.53, 0.0)]
		for tri: Array in [[raiz_a, beira[0], raiz_b], [beira[0], beira[1], raiz_b], [beira[1], beira[2], raiz_b]]:
			if lado < 0.0:
				tri.reverse()
			var normal := ((tri[2] - tri[0]) as Vector3).cross(tri[1] - tri[0]).normalized()
			for p: Vector3 in tri:
				v.append(p)
				n.append(normal)
				cor.append(Color(0.0 if p.z == 0.0 else 0.1, 0.6 + 0.2 * lado, 0.55, 0.4))
	var tg := PackedFloat32Array()
	var uv := PackedVector2Array()
	var ordem := PackedInt32Array()  # sem índice, a pena entra na malha da flecha e não aparece
	for i in v.size():
		tg.append_array([0.0, 1.0, 0.0, 1.0])
		uv.append(Vector2(v[i].x, v[i].y))
		ordem.append(i)
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TANGENT] = tg
	a[Mesh.ARRAY_COLOR] = cor
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ordem
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Uma flecha pendurada em `pai`, com a ponta para o -Z dele. `tam` em metros, `grossa` engorda sem alongar.
static func _nova(pai: Node, tam: float, grossa: float, pal: Dictionary, brilho: float = 1.0) -> MeshInstance3D:
	var mi := M.solta(pai, "fuso", tam, pal, {"calor": 0.85, "brilho": brilho})
	mi.mesh = _malha()
	mi.basis = DEITA * Basis.from_scale(Vector3(tam * grossa, tam, tam * grossa))
	return mi


## Meio do arco, na mão esquerda: é de lá que ela sai (vfx_tiro.gd).
static func saida(p) -> Vector3:
	var e: Node3D = p.corpo.punho_esq
	var frente: Vector3 = p.facing
	return (e.global_position if e != null and e.is_inside_tree() else p.global_position + Vector3(0, 1.4, 0) + frente * 0.5) + frente * 0.35


## O tiro saiu (t = tiro.gd): cada golpe tem a sua flecha.
static func voo(t, pal: Dictionary) -> void:
	var main: Node = t.main
	var boca: Vector3 = t.global_position
	var tempo := float(t.alcance) / float(t.g["vel"])
	match String(t.nome):
		"arco_segundo":
			var f := _nova(t, 1.15, 1.0, pal)
			f.create_tween().tween_property(f, "position:y", -0.62, 0.09).set_ease(Tween.EASE_OUT)
			_fita(main, f, 0.1, pal, 0.15)
			_espirro(main, boca, t.dir, 5, 36.0, 0.55, pal)
		"arco_leque":
			var f := _nova(t, 1.0, 1.1, pal)
			_cai_no_fim(f, tempo)
			_fita(main, f, 0.08, pal, 0.12)
			if t.leva.get("leque", 0) == 0:
				# um leque de agulhas finas espirra da boca do arco junto com as três
				t.leva["leque"] = 1
				var meio: Vector3 = t.dir if int(t.g["quantos"]) < 2 else (t.dir as Vector3).rotated(CIMA, deg_to_rad(float(t.g["abre"]) * (int(t.g["quantos"]) - 1) * 0.5))
				var rumos: Array = []
				for i in 9:
					rumos.append(meio.rotated(CIMA, deg_to_rad(-28.0 + 7.0 * i)) * (1.7 if i % 2 == 1 else 0.95))
				_agulhas(main, boca, rumos, pal)
		"arco_perfura", "arco_perfura_forte":
			_lanca(t, pal, tempo)
		_:
			var f := _nova(t, 1.15, 1.0, pal)
			_cai_no_fim(f, tempo)
			_fita(main, f, 0.1, pal, 0.15)
			_espirro(main, boca, t.dir, 6, 32.0, 0.6, pal)


## Encostou em `alvo` (null: acabou o alcance).
static func chegou(t, alvo, pal: Dictionary) -> void:
	var main: Node = t.main
	var o: Vector3 = t.global_position
	var dir: Vector3 = t.dir
	VfxTiro.som("gelo", o)
	if alvo == null:
		if String(t.nome).begins_with("arco_perfura"):
			M.estilhacos(main, o, 0.4, pal, _com(LASCA, {"qtd": 9, "tam": 0.13, "vel": 4.0, "dir": dir * 1.2, "vida": 0.9, "chao": o.y - 1.0}))
			_espirro(main, o, dir, 8, 58.0, 1.0, pal)
		else:
			# caiu: fica fincada no chão por um instante
			_finca(main, o + Vector3(0, -0.72 if t.nome != "arco_segundo" else -0.85, 0) + dir * 0.2, (dir + Vector3(0, -0.75, 0)).normalized(), pal)
		return
	var grande: bool = String(t.nome).begins_with("arco_perfura")
	M.estilhacos(main, o, 0.3, pal, _com(LASCA, {"qtd": 10 if grande else 5, "tam": 0.12 if grande else 0.09, "vel": 4.4 if grande else 3.4, "dir": dir * 1.1, "vida": 0.8, "chao": o.y - 1.0}))
	if grande:
		# a lança sai do outro lado: a geada acompanha
		K.estocada(main, o, o + dir * 2.4, 0.26, pal, {"folhas": 3, "tempo": 0.05, "segura": 0.05, "some": 0.28})
	else:
		var fundo := 0.72
		_finca(alvo, o + dir * (fundo - 0.62) + Vector3(0, -0.6 if t.nome == "arco_segundo" else 0.0, 0), dir, pal)


## O voo acabou, por alvo ou por alcance.
static func fim(t, pal: Dictionary) -> void:
	if t.nome != "arco_segundo":
		return
	# o caminho congela atrás da flecha rasteira: pingentes que correm até onde ela chegou
	var de: Vector3 = t._de
	var dir: Vector3 = t.dir
	var longe := ((t.global_position as Vector3) - de).dot(dir)
	var lista: Array = []
	var lado := CIMA.cross(dir)
	var d := 1.6
	var i := 0
	while d < longe - 0.1:
		var k := d / maxf(longe, 1.0)
		var s := 1.0 if i % 2 == 0 else -1.0
		var alto := lerpf(0.42, 1.0, k) * randf_range(0.8, 1.15)
		lista.append({"pos": de + dir * d + lado * s * randf_range(0.04, 0.2), "altura": alto, "largura": alto * 0.3, "pende": dir * 0.55 + lado * s * 0.3, "atraso": 0.01 * i})
		d += 0.42
		i += 1
	if not lista.is_empty():
		M.espinhos(t.main, lista, pal, {"vida": 0.55, "some": 0.35, "sobe": 0.07})
		_geada(t.main, de + dir * 1.2, de + dir * (longe + 0.5), 0.45, pal, {"abre": 0.12, "vida": 1.2})


## A lança do pesado: fios de geada que giram em volta dela e, no carregado, agulhas que brotam dos dois lados.
static func _lanca(t, pal: Dictionary, tempo: float) -> void:
	var main: Node = t.main
	var forte: bool = t.nome == "arco_perfura_forte"
	var tam := 2.5 if forte else 1.9
	var f := _nova(t, tam, 0.9, pal, 1.3)
	_fita(main, f, 0.16, pal, 0.18)
	var de: Vector3 = t.global_position
	var dir: Vector3 = t.dir
	var vel := float(t.g["vel"])
	_parafuso(main, de, dir, float(t.alcance), vel, 0.34 if forte else 0.24, 3 if forte else 2, tam * 0.4 / vel, pal)
	_espirro(main, de, dir, 11 if forte else 8, 34.0, 1.6 if forte else 1.15, pal, {"largo": 0.05, "some": 0.2})
	_geada(main, t._de + dir * 1.1, t._de + dir * (float(t.alcance) + 0.4), 1.15 if forte else 0.8, pal, {"abre": tempo, "vida": 2.0 if forte else 1.5})
	if not forte:
		return
	var lado := CIMA.cross(dir)
	var lista: Array = []
	var passo := 1.05
	for i in int((float(t.alcance) - 1.8) / passo):
		var d := 1.9 + passo * i
		for s: float in [-1.0, 1.0]:
			var h := randf_range(0.8, 1.15) * lerpf(0.8, 1.55, d / float(t.alcance))
			lista.append({"pos": t._de + dir * (d + randf_range(-0.2, 0.2)) + lado * s * randf_range(0.55, 0.75), "altura": h, "largura": h * 0.3,
					"pende": lado * s * 0.4 + dir * 0.45, "atraso": d / vel + 0.03})
	M.espinhos(main, lista, pal, {"vida": 0.8, "some": 0.4, "sobe": 0.08})


## Agulhas de geada que espirram de `de`: cada rumo da lista é uma, com o tamanho dela.
static func _agulhas(main: Node, de: Vector3, rumos: Array, pal: Dictionary, op: Dictionary = {}) -> void:
	var lista: Array = rumos.map(func(r: Vector3) -> Array: return [de + r * 0.12, de + r * 0.35, de + r * 0.65, de + r])
	K.linhas(main, Vector3.ZERO, lista, pal, _com({"largo": 0.045, "risca": 0.05, "segura": 0.0, "some": 0.18, "afina": 0.7}, op))


## O tiro sai do arco: um cone de `n` agulhas em volta dele, sempre para a frente (um anel em volta de quem atira lhe
## cortava o rosto). `abre` em graus, `longe` em m.
static func _espirro(main: Node, de: Vector3, dir: Vector3, n: int, abre: float, longe: float, pal: Dictionary, op: Dictionary = {}) -> void:
	var lado := dir.cross(CIMA if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
	var alto := lado.cross(dir)
	var rumos: Array = []
	for i in n:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / n
		rumos.append((dir + (lado * cos(a) + alto * sin(a)) * tan(deg_to_rad(abre)) * randf_range(0.8, 1.1)).normalized() * longe * (1.0 if i % 2 == 0 else 0.62))
	_agulhas(main, de, rumos, pal, op)


## Fios que se torcem em volta do caminho da lança, de `de` por `longe` m, no passo dela, `atraso` s atrás, e somem.
static func _parafuso(main: Node, de: Vector3, dir: Vector3, longe: float, vel: float, raio: float, n: int, atraso: float, pal: Dictionary) -> void:
	var lado := CIMA.cross(dir).normalized()
	var lista: Array = []
	for i in n:
		var fio: Array = []
		var d := 0.0
		while d <= longe:
			var a := TAU * (float(i) / n + d / 2.8)
			fio.append(de + dir * d + (lado * cos(a) + CIMA * sin(a)) * raio * smoothstep(0.0, 1.8, d))
			d += 0.14
		lista.append(fio)
	K.linhas(main, Vector3.ZERO, lista, pal, {"largo": 0.028, "risca": longe / vel * 1.4, "rabo": 0.4, "segura": 0.0, "some": 0.1, "afina": 0.12, "atraso": atraso,
			"brilho": 0.2, "cor_miolo": (pal["energia"] as Color).lerp(pal["nucleo"], 0.45)})


## Fita de rastro que nasce em ponta: sem isto o começo dela é um corte reto no ar.
static func _rabo(main: Node, no: Node3D, de: Vector3, ate: Vector3, pal: Dictionary, op: Dictionary) -> void:
	var r = M.rastro(main, no, de, de, pal, op)
	if r != null:
		r.create_tween().tween_property(r, "ponta", ate, 0.07)


## Fita de geada atrás da flecha, deitada (a que a câmera do alto vê) e em pé.
static func _fita(main: Node, f: Node3D, meia: float, pal: Dictionary, dura: float) -> void:
	var t: Node3D = f.get_parent()
	var q := Node3D.new()
	f.add_child(q)
	q.global_transform = Transform3D(t.global_basis, f.global_position)
	for x: float in [meia, -meia]:
		_rabo(main, q, Vector3.ZERO, Vector3(x, 0, 0), pal, {"dura": dura, "corpo": 0.95, "brilho": 0.85})


## No fim do alcance ela perde força e embica para o chão.
static func _cai_no_fim(f: Node3D, tempo: float) -> void:
	var tw := f.create_tween()
	tw.tween_interval(tempo * 0.62)
	tw.tween_property(f, "position:y", -0.7, tempo * 0.38).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(f, "rotation:x", f.rotation.x - 0.6, tempo * 0.38)


## Flecha cravada em `pai` (o inimigo ou o main), que treme, espera e se desfaz em pó.
static func _finca(pai: Node, onde: Vector3, dir: Vector3, pal: Dictionary, dura: float = 0.9) -> void:
	if pai == null or not is_instance_valid(pai) or not pai.is_inside_tree() or C.baixa():
		return
	var cravadas := pai.get_children().filter(func(c): return c.is_in_group("flecha_cravada"))
	if pai is Node3D and cravadas.size() >= (12 if pai.has_method("altura") else 4):
		cravadas[0].queue_free()
	var no := Node3D.new()
	no.name = "Cravada"
	no.add_to_group("flecha_cravada")
	no.add_to_group("sem_realce")
	pai.add_child(no)
	no.global_transform = Transform3D(Basis.looking_at(dir, CIMA if absf(dir.y) < 0.95 else Vector3.RIGHT), onde - dir * 0.3)
	var f := _nova(no, 0.95, 1.0, pal, 0.8)
	f.add_to_group("sem_realce")
	var tw := no.create_tween()
	for i in 3:
		tw.tween_property(no, "rotation:x", 0.09 * (1.0 if i % 2 == 0 else -1.0) / (i + 1), 0.035).as_relative()
	tw.tween_interval(dura)
	tw.tween_method(func(v: float) -> void: (f.material_override as ShaderMaterial).set_shader_parameter("sumiu", v), 0.0, 1.0, 0.35)
	tw.tween_callback(no.queue_free)


## Geada no chão: faixa de `de` a `ate` com `meia` m para cada lado, ou roda (de == ate) de raio `meia`. op: "abre" (s até
## chegar ao fim), "vida" (s), "some" (s finais em que derrete; 45% da vida), "corpo" (1), "atraso".
static func _geada(raiz: Node, de: Vector3, ate: Vector3, meia: float, pal: Dictionary, op: Dictionary = {}) -> void:
	if not C.ok(raiz):
		return
	var v := (ate - de) * Vector3(1, 0, 1)
	var faixa := v.length() > 0.1
	var meio := Vector2(v.length() * 0.5 if faixa else meia, meia)
	var onde := (de + ate) * 0.5
	var m := M._mat("geada", pal, op)
	m.set_shader_parameter("comprida", faixa)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("abre", float(op.get("abre", 0.25)))
	m.set_shader_parameter("vida", float(op.get("vida", 1.6)))
	m.set_shader_parameter("some", float(op.get("some", float(op.get("vida", 1.6)) * 0.45)))
	m.set_shader_parameter("corpo", float(op.get("corpo", 1.0)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, onde) else 0.0)
	var mi := M._peca(raiz, "Geada", M._grade(meio), m, onde, atan2(-v.z, v.x) if faixa else randf() * TAU)
	mi.custom_aabb = AABB(Vector3(-meio.x, -4.0, -meio.y) * 1.12, Vector3(meio.x * 2.0, 8.0, meio.y * 2.0) * 1.12)
	mi.sorting_offset = -5.0  # por baixo dos avisos de golpe
	M._relogio(mi, m, float(op.get("vida", 1.6)), op)


# ---------------------------------------------------------------- passiva e habilidades

## Vigília: a mira do Sentinela fecha em quem levou a flecha de longe (raio = 0,6 a 1: quanto mais longe, mais forte).
static func _vigilia(e) -> void:
	var o: Vector3 = e.pos + Vector3(0, 1.05, 0)
	var l: Array = []
	for i in 4:
		var a := PI * 0.25 + TAU * i / 4.0
		var d := Vector3(cos(a), 0.0, sin(a))
		l.append([o + d * 1.25 * e.raio, o + d * 0.55, o + d * 0.18])
	K.linhas(e.main, Vector3.ZERO, l, e.pal, {"largo": 0.05, "risca": 0.09, "segura": 0.02, "some": 0.14, "afina": 0.3})
	K.aro(e.main, Transform3D(Basis.IDENTITY, o), 1.15 * e.raio, 0.35, e.pal, {"pontas": "agulha", "largura": 0.14, "some": 0.2, "brilho": 0.8})


## Flecha da Sentinela: um arco de gelo do tamanho de uma torre se arma por cima do jogador e solta uma flecha de 3 metros,
## que mergulha para a altura do peito e congela o chão por onde passa.
static func _flecha_sentinela(e) -> void:
	var main: Node = e.main
	var dir: Vector3 = e.rumo
	var de: Vector3 = e.pos + Vector3(0, 1.15, 0)
	# acima da cabeça: na altura do peito o arco gigante atravessava quem atira
	const ALTO := 1.15
	_arco_espectral(main, de + CIMA * ALTO - dir * 0.15, dir, e.pal)
	var no := Node3D.new()
	no.name = "FlechaSentinela"
	main.add_child(no)
	no.global_transform = Transform3D(Basis.looking_at(dir, CIMA), de + dir * 1.2)
	# sai do arco lá em cima e mergulha
	var desce := Node3D.new()
	no.add_child(desce)
	desce.position.y = ALTO - 0.15
	desce.rotation.x = -0.3
	var td := desce.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	td.tween_property(desce, "position:y", 0.0, 0.25)
	td.tween_property(desce, "rotation:x", 0.0, 0.25)
	var f := _nova(desce, 3.3, 0.85, e.pal, 1.3)
	f.add_to_group("sem_realce")
	# as penas largas abrem quatro fitas; as de cima e de baixo dão corpo de lado
	for a in [0.0, PI, PI * 0.5, PI * 1.5]:
		var q := Node3D.new()
		q.position = Vector3(0, 0, 1.0)
		q.rotation.z = a
		desce.add_child(q)
		_rabo(main, q, Vector3(0.05, 0, 0), Vector3(0.46 if a in [0.0, PI] else 0.28, 0, 0), e.pal, {"dura": 0.26, "corpo": 0.9, "brilho": 0.8, "riscos": Vector2(0.8, 0.4)})
	if not C.baixa():
		Basico.esteira(desce, "gelo", 0.7, e.pal, 22)
	var ate: Vector3 = de + dir * (float(e.raio) - 0.6)
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", Vector3(ate.x, de.y, ate.z), e.dur)
	tw.tween_callback(func() -> void:
		var p := desce.get_node_or_null("Fagulhas")
		if p != null and C.ok(main):
			p.reparent(main)
			p.emitting = false
			C.depois(p, 0.7, p.queue_free)
		no.queue_free())
	_geada(main, e.pos + dir * 0.8, e.pos + dir * (e.raio + 0.6), 1.35, e.pal, {"abre": e.dur, "vida": 2.2})
	_espirro(main, de + CIMA * (ALTO - 0.1) + dir * 0.8, dir, 12, 30.0, 2.0, e.pal, {"largo": 0.06, "risca": 0.07, "some": 0.22})
	for i in 4:
		# o chão levanta em ondas atrás dela
		var d := 3.4 + 3.4 * i
		M.estilhacos(main, e.pos + dir * d, 0.9, e.pal, _com(LASCA, {"qtd": 7, "tam": 0.2, "vel": 4.4, "dir": dir * 0.7, "vida": 1.2, "atraso": d / e.raio * e.dur}))
	_parte_em(main, e.pos + dir * e.raio, e.dur, 11.0, 0.9)


## O arco gigante: a mesma arma, de gelo puro, que surge armada, solta a corda e se desfaz.
static func _arco_espectral(main: Node, pos: Vector3, dir: Vector3, pal: Dictionary) -> void:
	var onde := "res://assets/modelos/tripo/arm_arco_sentinela.glb"
	if not ResourceLoader.exists(onde):
		return
	var cena: Node = (load(onde) as PackedScene).instantiate()
	var peca: MeshInstance3D = cena.find_children("*", "MeshInstance3D", true, false)[0]
	var no := Node3D.new()
	no.name = "ArcoEspectral"
	main.add_child(no)
	const TAM := 4.4
	# quase deitado, para a câmera do alto ver o arco inteiro para onde quer que ele atire; +X do modelo é a frente dele
	no.global_transform = Transform3D(Basis(dir, CIMA, dir.cross(CIMA)) * Basis(Vector3.RIGHT, -deg_to_rad(74.0)), pos)
	var mi := M.solta(no, "fuso", 1.0, pal, {"calor": 0.55, "brilho": 1.1})
	mi.mesh = peca.mesh
	mi.scale = Vector3.ONE * TAM
	mi.position = Vector3(0, -0.44 * TAM, 0)
	mi.add_to_group("sem_realce")
	cena.free()
	var m := mi.material_override as ShaderMaterial
	m.set_shader_parameter("sumiu", 1.0)
	var pulo := func(v: float) -> void: m.set_shader_parameter("sumiu", v)
	var tw := no.create_tween()
	tw.tween_method(pulo, 0.7, 0.0, 0.07)
	tw.parallel().tween_property(no, "global_position", pos - dir * 0.7, 0.07)
	tw.tween_property(no, "global_position", pos + dir * 0.15, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.16)
	tw.tween_method(pulo, 0.0, 1.0, 0.42)
	tw.tween_callback(no.queue_free)
	# a corda: um fio de luz de ponta a ponta que estala
	var b := no.global_basis
	var cima := pos + b * Vector3(-0.2, 0.52 * TAM, 0)
	var baixo := pos + b * Vector3(-0.2, -0.4 * TAM, 0)
	K.linhas(main, Vector3.ZERO, [[cima, pos + b * Vector3(-1.0, 0, 0), baixo]], pal, {"largo": 0.035, "risca": 0.02, "segura": 0.06, "some": 0.12})
	K.linhas(main, Vector3.ZERO, [[cima, pos + b * Vector3(-0.25, 0, 0), baixo]], pal, {"largo": 0.035, "risca": 0.02, "segura": 0.12, "some": 0.25, "atraso": 0.08, "ondula": 0.08})


## O gelo que se parte daqui a `quando` segundos. O arquivo começa com um chiado e só estala aos 0,37 s: toca antes, para o
## estalo cair junto com a batida.
static func _parte_em(main: Node, onde: Vector3, quando: float, volume: float, tom: float) -> void:
	C.depois(main, maxf(0.0, quando - 0.37 / tom), func() -> void: Fx.play_em("mg_gelo", onde, volume, 0.0, tom))


## O fim da flecha gigante: o que ela trazia brota em roda, com a lasca maior tombada para a frente.
static func _flecha_estoura(e) -> void:
	var main: Node = e.main
	var r: float = e.raio
	_geada(main, e.pos, e.pos, r * 1.12, e.pal, {"abre": 0.16, "vida": 2.1})
	M.clarao(main, e.pos, r * 0.55, e.pal, M._com(G.CHAO, {"luz": 2.4, "dura": 0.4}))  # ele acende 2× o raio pedido
	M.petalas(main, e.pos, r * 0.95, r * 0.55, e.pal, {"pontas": "lasca", "boca": 0.3, "curva": 1.3, "dura": 0.34, "corpo": 0.95, "brilho": 0.5})
	M.flor(main, e.pos, r * 0.82, e.pal, {"qtd": 17, "altura": r * 0.72, "vida": 1.5, "pende": 0.62, "onda": 0.07, "aneis": 3})
	M.estilhacos(main, e.pos + Vector3(0, 0.6, 0), r * 0.4, e.pal, _com(LASCA, {"qtd": 22, "tam": 0.2, "vel": 7.5, "vida": 1.3}))
	M.poeira(main, e.pos, r * 0.9, e.pal, {"qtd": 9, "tam": 1.1, "cor": G.PO_SAL, "alfa": 0.32, "sobe": 0.4})


## Chuva de Vigília: a flecha que subiu volta em cinquenta. extra[0] = de onde ela saiu.
static func _chuva_vigilia(e) -> void:
	var main: Node = e.main
	var r: float = e.raio
	if not e.extra.is_empty() and e.extra[0] is Vector3:
		var de: Vector3 = (e.extra[0] as Vector3) + Vector3(0, 1.8, 0)
		var alto: Vector3 = de.lerp(e.pos, 0.25) + Vector3(0, 11.0, 0)
		K.estocada(main, de, alto, 0.3, e.pal, {"folhas": 3, "tempo": 0.14, "segura": 0.05, "some": 0.3})
		var sobe := (alto - de).normalized()
		_espirro(main, de + sobe * 0.3, sobe, 8, 40.0, 1.3, e.pal, {"largo": 0.055})
	K.circulo(main, e.pos, r, "mira", e.pal, {"partes": 12.0, "abre": 0.3, "segura": maxf(0.2, e.dur - 0.3), "some": 0.4, "traco": 0.035, "enche": 0.1, "gira": 0.02, "pulsa": 2.0})
	_geada(main, e.pos, e.pos, r * 1.02, e.pal, {"abre": e.dur * 0.85, "vida": e.dur + 0.6, "some": 0.9, "atraso": 0.35})
	var chuva := Chuva.new()
	chuva.name = "ChuvaDeFlechas"
	main.add_child(chuva)
	var terreno := M.Efeitos._terreno(main)
	var brota: Array = []
	# seis rajadas, no compasso do dano (ArmasElementais.CHUVA): cada flecha da rajada cai longe da outra
	const RAJADAS := 6
	var n := C.n(9)
	for k in RAJADAS:
		var bate: float = e.dur / RAJADAS * (k + 1)
		var solta := bate - Chuva.QUEDA - 0.05  # a rajada cai do meio para a beira, uma flecha a cada centésimo
		var riscos: Array = []
		for i in n:
			var a := (i + k * 0.37) * 2.39996
			var q: Vector3 = M._no_chao(terreno, e.pos + Vector3(cos(a), 0, sin(a)) * r * 0.95 * sqrt((i + 0.3 + randf() * 0.5) / n))
			var cai := Vector3(randf_range(-0.05, 0.05) + 0.3, -1.0, randf_range(-0.05, 0.05) - 0.12).normalized()
			chuva.flechas.append([q, cai, solta + 0.01 * i, randf_range(1.9, 2.4)])
			riscos.append([q - cai * 9.6, q - cai * 7.0, q - cai * 4.3, q - cai * 1.6])
			if i % 2 == 0:
				var h := randf_range(0.7, 1.15)
				for l in 2:
					brota.append({"pos": q + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), "altura": h * (1.0 - 0.35 * l), "largura": h * 0.36,
							"pende": Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7)), "atraso": bate + randf_range(0.0, 0.04)})
		# o risco corre colado na pena de cada uma (45 m/s)
		K.linhas(main, Vector3.ZERO, riscos, e.pal, {"largo": 0.035, "risca": 0.27, "segura": 0.0, "some": 0.1, "rabo": 0.5, "intervalo": 0.01, "atraso": maxf(0.0, solta + 0.024),
				"brilho": 0.25, "cor_miolo": (e.pal["energia"] as Color).lerp(e.pal["nucleo"], 0.5)})
		for i in 3:
			M.estilhacos(main, chuva.flechas[-1 - i * (n / 3)][0], 0.9, e.pal, _com(LASCA, {"qtd": 6, "tam": 0.17, "vel": 5.0, "vida": 0.9, "atraso": bate}))
		C.depois(main, bate - 0.06, func() -> void: Fx.play_em("gelo_brota", e.pos, 11.0, 0.12, 1.1))
		if k % 2 == 1:
			M.poeira(main, e.pos, r * 0.8, e.pal, {"qtd": 6, "tam": 1.2, "cor": G.PO_SAL, "alfa": 0.28, "sobe": 0.3, "atraso": bate})
	_parte_em(main, e.pos, e.dur, 10.0, 1.0)
	chuva.montar(e.pal, e.pos)
	M.espinhos(main, brota, e.pal, {"vida": 0.6, "some": 0.35, "sobe": 0.06, "sombra": false})


## As flechas da Suprema: caem, ficam cravadas e encolhem no chão. Uma malha só para todas.
class Chuva extends Node3D:
	const QUEDA := 0.2
	const FICA := 0.75
	var flechas: Array = []  # [onde cai, direção, quando, tamanho]
	var _mm: MultiMesh
	var _t := 0.0

	func montar(pal: Dictionary, meio: Vector3) -> void:
		var modelo := M.solta(self, "fuso", 1.0, pal, {"calor": 0.95, "brilho": 1.2})
		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.mesh = load("res://scripts/armas/arco_sentinela.gd")._malha()
		_mm.instance_count = flechas.size()
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _mm
		mi.material_override = modelo.material_override
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(meio - Vector3(9, 3, 9), Vector3(18, 18, 18))
		mi.add_to_group("sem_realce")
		add_child(mi)
		modelo.free()
		_por(0.0)

	func _process(delta: float) -> void:
		_t += delta
		_por(_t)
		if _t > float(flechas[-1][2]) + QUEDA + FICA + 0.3:
			queue_free()

	func _por(agora: float) -> void:
		for i in flechas.size():
			var f: Array = flechas[i]
			var k := (agora - float(f[2])) / QUEDA
			var passou := agora - float(f[2]) - QUEDA
			var tam := float(f[3]) * (1.0 - smoothstep(FICA, FICA + 0.25, passou))
			if k < 0.0 or tam <= 0.01:
				_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -50, 0)))
				continue
			var cai: Vector3 = f[1]
			var treme := sin(passou * 70.0) * 0.07 * exp(-passou * 9.0) if passou > 0.0 else 0.0
			var b := Basis(Quaternion(Vector3.UP, (cai + Vector3(treme, 0, 0)).normalized())).scaled_local(Vector3(tam * 1.15, tam, tam * 1.15))
			_mm.set_instance_transform(i, Transform3D(b, (f[0] as Vector3) - cai * (float(f[3]) * 0.3 + 9.0 * maxf(0.0, 1.0 - k))))


static func golpe(_g) -> void:
	pass  # quem se vê é a flecha: voo(), chegou() e fim()


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
