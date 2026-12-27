## Arco da Sentinela (gelo): a única que atira. O que é só dele é a FLECHA: um cristal comprido que voa com uma fita de
## geada atrás, fica fincado e brota. O segundo tiro vai rente ao chão e deixa pingentes no caminho; o ataque pesado é uma
## lança que atravessa todo mundo. O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
const VISUAL := {"materia": "gelo", "satura": 1.15, "corte": {"pontas": "agulha", "grosso": 0.7, "some": 0.25}}
const SEM_CORTE := ["arco_tiro", "arco_segundo", "arco_leque", "arco_perfura", "arco_perfura_forte"]


# ---------------------------------------------------------------- movimentos

## Todo tiro tem quatro tempos: a mão pega a corda, puxa até o queixo com o corpo de lado, solta (a mão corre para trás)
## e o arco cai para a frente. O arco vai um pouco deitado, senão a câmera do alto só vê um risco.
static func movimentos(mov: Callable, g: Dictionary) -> void:
	var ga := _com(g["g1"], {"qg": -20.0, "tg": -30.0, "cg": 4.0, "m": [-52.0, -44.0, 0.42], "e": [0.3, -0.24, 0.34], "b": [-70.0, 48.0], "br": 0.0, "corda": 0.0,
			"pe": [0.03, 0.12, 0.0, 10.0], "pd": [-0.04, -0.12, 0.0, -38.0]})
	# em pé: puxada curta e seca
	mov.call("arco_tiro", {"acerto": 0.23, "prox": 0.47, "volta": 0.46, "dur": 0.9, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.06, {"tg": -44.0, "e": [0.42, -0.06, 0.32], "m": [2.0, -14.0, 0.46], "corda": 0.0, "b": [-88.0, 56.0]}],
		[0.09, {"corda": 1.0}],
		[0.18, {"q": [-0.01, -0.07, -0.04], "qg": -44.0, "tg": -70.0, "ti": -3.0, "tl": -3.0, "cg": -2.0, "e": [0.52, 0.03, 0.22], "m": [-38.0, 42.0, 0.2],
			"corda": 1.0, "b": [-90.0, 62.0], "pe": [0.02, 0.2, 0.0, 14.0], "pd": [-0.05, -0.18, 0.0, -60.0]}],
		[0.225, {"m": [-46.0, 40.0, 0.21], "corda": 1.0}],
		[0.235, {"corda": 0.0}],
		[0.29, {"q": [0.0, -0.06, 0.02], "tg": -76.0, "ti": 2.0, "m": [-118.0, 14.0, 0.44], "e": [0.55, 0.0, 0.2], "b": [-90.0, 46.0]}],
		[0.46, {"tg": -66.0, "m": [-108.0, -8.0, 0.44], "e": [0.5, -0.06, 0.24], "b": [-88.0, 40.0]}],
		[0.9, ga]])
	# o segundo sai de baixo: joelho dobrado, arco tombado para o outro lado, flecha rente ao chão
	mov.call("arco_segundo", {"acerto": 0.22, "prox": 0.45, "volta": 0.44, "dur": 0.88, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, _com(ga, {"tg": -66.0, "qg": -44.0, "m": [-108.0, -8.0, 0.44], "e": [0.5, -0.06, 0.24], "b": [-88.0, 40.0], "pe": [0.02, 0.2, 0.0, 14.0], "pd": [-0.05, -0.18, 0.0, -60.0]})],
		[0.06, {"q": [0.0, -0.18, 0.02], "tg": -48.0, "ti": 12.0, "e": [0.42, -0.22, 0.3], "m": [4.0, -30.0, 0.44], "corda": 0.0, "b": [-20.0, 84.0]}],
		[0.09, {"corda": 1.0}],
		[0.17, {"q": [-0.02, -0.33, -0.02], "qg": -40.0, "qi": 6.0, "tg": -72.0, "ti": 8.0, "tl": 10.0, "cg": -2.0, "ci": 8.0, "e": [0.52, -0.12, 0.2],
			"m": [-42.0, 22.0, 0.22], "corda": 1.0, "b": [90.0, 42.0], "pe": [0.05, 0.36, 0.0, 10.0], "pd": [-0.06, -0.3, 0.12, -50.0]}],
		[0.215, {"m": [-50.0, 20.0, 0.23], "corda": 1.0}],
		[0.225, {"corda": 0.0}],
		[0.28, {"tg": -80.0, "ti": 10.0, "m": [-120.0, 0.0, 0.46], "e": [0.55, -0.14, 0.18], "b": [90.0, 30.0]}],
		[0.44, {"q": [-0.02, -0.28, -0.02], "tg": -70.0, "m": [-112.0, -14.0, 0.45], "b": [88.0, 28.0]}],
		[0.88, ga]])
	# três de uma vez: gira o arco deitado, sobe no pulo e abre o leque
	mov.call("arco_leque", {"acerto": 0.33, "prox": 0.62, "volta": 0.6, "dur": 1.1, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, _com(ga, {"q": [-0.02, -0.28, -0.02], "tg": -70.0, "qg": -40.0, "m": [-112.0, -14.0, 0.45], "e": [0.55, -0.14, 0.18], "b": [88.0, 28.0],
			"pe": [0.05, 0.36, 0.0, 10.0], "pd": [-0.06, -0.3, 0.12, -50.0]})],
		[0.1, {"q": [0.0, -0.2, 0.0], "qg": -20.0, "tg": -40.0, "ti": 14.0, "m": [0.0, -24.0, 0.44], "e": [0.4, -0.16, 0.34], "corda": 0.0, "b": [92.0, 12.0], "salto": 0.0}],
		[0.13, {"corda": 1.0}],
		[0.25, {"q": [0.0, 0.05, -0.04], "qg": -34.0, "tg": -64.0, "ti": -10.0, "tl": -2.0, "cg": -2.0, "ci": 8.0, "e": [0.52, 0.08, 0.24], "m": [-40.0, 40.0, 0.22],
			"corda": 1.0, "b": [90.0, 6.0], "salto": 0.26, "pe": [0.05, 0.14, 0.18, 6.0], "pd": [-0.05, -0.28, 0.3, -40.0]}],
		[0.325, {"m": [-48.0, 38.0, 0.23], "corda": 1.0, "salto": 0.24}],
		[0.335, {"corda": 0.0}],
		[0.39, {"tg": -78.0, "ti": -2.0, "m": [-122.0, 16.0, 0.48], "e": [0.56, 0.0, 0.18], "b": [90.0, 2.0], "salto": 0.12}],
		[0.48, {"q": [0.0, -0.2, 0.02], "ti": 12.0, "salto": 0.0, "pe": [0.05, 0.24, 0.0, 10.0], "pd": [-0.05, -0.24, 0.0, -56.0]}],
		[0.62, {"q": [0.0, -0.14, 0.02], "tg": -66.0, "m": [-108.0, -10.0, 0.45], "b": [90.0, 14.0]}],
		[1.1, ga]])
	for forte in [false, true]:
		# pesado: um joelho no chão, o arco em pé, a corda passa do queixo e treme até soltar
		mov.call("arco_perfura" + ("_forte" if forte else ""), {"acerto": 0.5, "segura": 0.34, "prox": 0.98, "volta": 0.9, "dur": 1.5, "anda": 0.0,
				"eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
			[0.0, ga],
			[0.1, {"q": [0.0, -0.2, 0.0], "tg": -40.0, "ti": 16.0, "ci": 6.0, "e": [0.38, -0.2, 0.3], "m": [4.0, -30.0, 0.42], "corda": 0.0, "b": [-80.0, 66.0]}],
			[0.14, {"corda": 1.0}],
			[0.34, {"q": [-0.02, -0.42, -0.08], "qg": -50.0, "qi": 0.0, "tg": -78.0, "ti": -6.0, "tl": -5.0, "cg": -4.0, "ci": 2.0, "e": [0.54, 0.08, 0.17], "m": [-52.0, 34.0, 0.26],
				"corda": 1.0, "b": [-90.0, 70.0], "pe": [0.06, 0.4, 0.0, 6.0], "pd": [-0.04, -0.34, 0.16, -56.0]}],
			[0.49, {"q": [-0.02, -0.44, -0.12], "tg": -81.0, "ti": -9.0, "m": [-60.0, 32.0, 0.28], "corda": 1.0}],
			[0.505, {"corda": 0.0}],
			[0.56, {"q": [0.0, -0.4, 0.06], "tg": -86.0, "ti": 6.0, "m": [-126.0, 10.0, 0.52], "e": [0.57, 0.02, 0.13], "b": [-90.0, 44.0]}],
			[0.68, {"q": [0.0, -0.38, 0.04], "tg": -80.0, "m": [-122.0, 0.0, 0.5], "b": [-90.0, 36.0]}],
			[0.9, {"q": [0.0, -0.34, 0.02], "tg": -72.0, "m": [-112.0, -14.0, 0.46], "e": [0.52, -0.06, 0.2], "b": [-88.0, 38.0]}],
			[1.5, ga]])
	# Especial: a flecha cresce no arco; ele a puxa com o corpo todo e é empurrado para trás quando ela sai
	mov.call("flecha_da_sentinela", {"acerto": 0.52, "prox": 1.02, "volta": 0.96, "dur": 1.5, "anda": 0.0, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.12, {"q": [0.02, -0.14, 0.06], "qg": 10.0, "tg": 6.0, "ti": 20.0, "ci": 4.0, "e": [0.06, -0.2, 0.5], "m": [-6.0, -40.0, 0.44], "corda": 0.0, "b": [-88.0, 20.0],
			"pe": [0.04, 0.26, 0.0, 6.0], "pd": [-0.05, -0.12, 0.0, -30.0]}],
		[0.17, {"corda": 1.0}],
		[0.4, {"q": [-0.02, -0.24, -0.16], "qg": -56.0, "tg": -84.0, "ti": -14.0, "tl": -8.0, "cg": -6.0, "ci": -4.0, "e": [0.56, 0.12, 0.08], "m": [-64.0, 34.0, 0.3], "corda": 1.0,
			"b": [-90.0, 74.0], "pe": [0.06, 0.34, 0.0, 8.0], "pd": [-0.06, -0.38, 0.0, -66.0]}],
		[0.51, {"q": [-0.02, -0.27, -0.2], "ti": -17.0, "m": [-68.0, 32.0, 0.32], "corda": 1.0}],
		[0.525, {"corda": 0.0}],
		[0.58, {"q": [0.0, -0.16, -0.1], "tg": -90.0, "ti": -4.0, "m": [-130.0, 16.0, 0.54], "e": [0.57, 0.1, 0.06], "b": [-90.0, 46.0]}],
		[0.74, {"q": [0.0, -0.22, -0.18], "tg": -84.0, "ti": -8.0, "m": [-126.0, 4.0, 0.52], "b": [-90.0, 40.0], "pd": [-0.06, -0.44, 0.0, -66.0]}],
		[0.96, {"q": [0.0, -0.16, -0.08], "tg": -70.0, "ti": 0.0, "m": [-112.0, -14.0, 0.46], "e": [0.52, -0.06, 0.2], "b": [-88.0, 38.0]}],
		[1.5, ga]])
	# Suprema: um joelho no chão, o arco virado para o céu
	mov.call("chuva_de_vigilia", {"acerto": 0.58, "prox": 1.1, "volta": 1.02, "dur": 1.6, "anda": 0.0, "eixo": Vector3.RIGHT, "eixo_b": Vector3.RIGHT}, [
		[0.0, ga],
		[0.14, {"q": [0.0, -0.26, 0.04], "tg": -20.0, "ti": 26.0, "ci": 14.0, "e": [0.22, -0.3, 0.34], "m": [2.0, -44.0, 0.42], "corda": 0.0, "b": [-88.0, 20.0]}],
		[0.2, {"corda": 1.0}],
		[0.42, {"q": [-0.02, -0.38, -0.08], "qg": -46.0, "tg": -70.0, "ti": -30.0, "tl": -16.0, "cg": -14.0, "ci": -44.0, "e": [0.4, 0.38, 0.12], "m": [-70.0, 6.0, 0.24], "corda": 1.0,
			"b": [-110.0, 44.0], "br": 0.0, "pe": [0.06, 0.38, 0.0, 8.0], "pd": [-0.04, -0.32, 0.16, -56.0]}],
		[0.57, {"q": [-0.02, -0.4, -0.1], "ti": -34.0, "m": [-74.0, 2.0, 0.27], "corda": 1.0}],
		[0.585, {"corda": 0.0}],
		[0.64, {"q": [0.0, -0.3, -0.04], "ti": -30.0, "m": [-116.0, -30.0, 0.5], "e": [0.4, 0.42, 0.1]}],
		[0.84, {"q": [0.0, -0.3, -0.04], "ti": -26.0, "ci": -40.0, "m": [-108.0, -34.0, 0.48]}],
		[1.02, {"q": [0.0, -0.2, 0.0], "ti": -8.0, "ci": -16.0, "m": [-92.0, -36.0, 0.45], "e": [0.42, 0.06, 0.26], "b": [-88.0, 40.0]}],
		[1.6, ga]])


static func golpe(_g) -> void:
	pass


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
