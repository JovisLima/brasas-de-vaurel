## Âncora da Maré Funda (água, lendária): âncora de bronze usada como martelo, com corrente. O que é só dela é o PESO: a
## âncora sai atrasada, passa do ponto e leva quem segura junto. A água dela é funda e pesada (massa azul-esverdeada escura,
## translúcida, com renda de espuma só na crista e na beira), deixa o chão molhado e corre sempre para DENTRO: a arma puxa.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const E = preload("res://scripts/vfx_elementos.gd")

const CIMA := Vector3.UP
## Espuma: verde-água clara, para não virar algodão no sol.
const ESPUMA := Color(0.62, 0.81, 0.79)
## Água do fundo: mais verde e mais escura que a das outras armas de água.
const FUNDA := {"nucleo": ESPUMA, "energia": Color(0.03, 0.36, 0.385), "borda": Color(0.004, 0.08, 0.105), "fumaca": Color(0.5, 0.68, 0.7),
	"acento": Color(0.32, 0.86, 0.78), "queimado": Color(0.01, 0.06, 0.09), "materia": "agua",
	"materia_a": Color(0.08, 0.34, 0.37), "materia_b": Color(0.3, 0.6, 0.6), "materia_c": Color(0.8, 0.94, 0.92)}
const VISUAL := {"pal": FUNDA, "materia": "agua", "chao": {"brilho": 0.0, "tinge": 0.0, "escurece": 0.0, "dura": 0.05},
	"corte": {"pontas": "onda", "dentes": 1.4, "grosso": 0.95, "fundo": 0.55, "corpo": 0.85, "brilho": 0.22, "cai": 0.6, "some": 0.3,
	"riscos": Vector2(0.55, 0.08), "lambe": 0.4}}
## O corte fica no caminho da âncora; quem mostra o alcance é a água.
const CORTES := {
	"ancora_dir": {"segura": 0.04, "raio": 0.0, "dentro": 0.56, "some": 0.26},
	"ancora_giro": {"segura": 0.04, "raio": 0.0, "dentro": 0.56, "some": 0.26},
	"ancora_queda": {"segura": 0.03, "raio": 0.0, "dentro": 0.68, "abre": 0.14, "some": 0.22, "cresce": 0.1, "cai": 0.2}}
## A âncora crava de cima para baixo: não corta o ar.
const SEM_CORTE := ["ancora_cravo", "ancora_cravo_forte"]


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a âncora apoiada no ombro direito, as unhas para trás, as duas mãos na haste
	var ge := _com(g["gm"], {"m": [-40.0, -26.0, 0.4], "a": [-156.0, 56.0], "cabo": -0.2, "tg": -20.0})
	# arremesso de quadril: o corpo gira primeiro, a âncora vem baixa e atrasada, passa do ponto e puxa para a ponta dos pés
	# (a volta é por cima do ombro direito, sem passar pelo rosto: em 0,55 a mesma direção é escrita de outro jeito)
	mov.call("ancora_dir", {"acerto": 0.27, "prox": 0.55, "volta": 0.74, "dur": 1.15, "rastro": [0.17, 0.305]}, [
		[0.0, _com(ge, {"a": [-95.0, -5.0], "r": 0.0})],
		[0.14, {"q": [-0.09, -0.2, -0.08], "qg": -40.0, "tg": -72.0, "ti": 14.0, "tl": -11.0, "cg": 14.0, "m": [-122.0, -32.0, 0.48], "a": [-178.0, -6.0], "pe": [0.06, 0.14, 0.05, 0.0], "pd": [-0.1, -0.2, 0.0, -50.0]}],
		[0.21, {"q": [-0.01, -0.22, 0.02], "qg": 4.0, "tg": -28.0, "ti": 22.0, "tl": -4.0, "m": [-80.0, -44.0, 0.55], "a": [-134.0, -8.0]}],
		[0.27, {"q": [0.05, -0.22, 0.1], "qg": 30.0, "tg": 22.0, "ti": 22.0, "tl": 5.0, "cg": 0.0, "m": [4.0, -33.0, 0.61], "a": [-23.0, -14.0], "pe": [0.09, 0.28, 0.0, 12.0], "pd": [-0.1, -0.22, 0.06, -16.0]}],
		[0.34, {"q": [0.09, -0.03, 0.12], "qg": 46.0, "tg": 58.0, "ti": 0.0, "tl": 10.0, "m": [58.0, -9.0, 0.66], "a": [35.0, 26.0], "pd": [-0.08, -0.14, 0.14, 8.0]}],
		[0.44, {"q": [0.14, 0.08, 0.12], "qg": 54.0, "tg": 82.0, "ti": -14.0, "tl": 20.0, "cg": 4.0, "m": [64.0, 30.0, 0.58], "a": [108.0, 52.0], "pe": [0.09, 0.27, 0.12, 22.0], "pd": [-0.04, -0.06, 0.19, 16.0]}],
		[0.55, {"q": [0.1, 0.0, 0.08], "tg": 84.0, "ti": -8.0, "m": [68.0, 26.0, 0.54], "a": [126.0, 54.0], "r": 0.0, "pe": [0.09, 0.26, 0.04, 22.0]}],
		[0.5501, {"a": [-54.0, 126.0]}],
		[0.72, {"q": [0.06, -0.02, 0.05], "qg": 30.0, "tg": 40.0, "ti": -2.0, "m": [26.0, 34.0, 0.6], "a": [-45.0, 93.0], "r": 71.0}],
		[0.9, {"q": [0.0, -0.05, 0.02], "qg": 2.0, "tg": -6.0, "ti": 3.0, "m": [-60.0, -8.0, 0.48], "a": [17.0, 100.0], "r": 135.0}],
		[1.15, ge]])
	# o embalo não para: ela cai do alto da esquerda, o corpo foge dela numa volta inteira e ela vem rasando atrás
	mov.call("ancora_giro", {"acerto": 0.34, "prox": 0.6, "volta": 0.8, "dur": 1.2, "rastro": [0.14, 0.36]}, [
		[0.0, _com(ge, {"q": [0.1, 0.0, 0.08], "qg": 50.0, "tg": 82.0, "ti": -8.0, "tl": 12.0, "m": [66.0, 26.0, 0.54], "a": [126.0, 54.0], "r": 0.0, "pe": [0.09, 0.22, 0.02, 22.0], "pd": [-0.05, -0.1, 0.1, 10.0], "giro": 0.0})],
		[0.1, {"q": [0.05, -0.16, -0.02], "qg": 40.0, "tg": 66.0, "ti": 10.0, "tl": 0.0, "m": [62.0, -14.0, 0.52], "a": [112.0, 8.0], "giro": 56.0, "pe": [0.06, 0.1, 0.0, 30.0], "pd": [-0.06, 0.04, 0.12, 0.0]}],
		[0.19, {"q": [0.0, -0.24, -0.07], "qg": 6.0, "tg": 16.0, "ti": 4.0, "tl": 0.0, "m": [8.0, -34.0, 0.6], "a": [46.0, -14.0], "giro": 160.0, "pe": [0.1, -0.02, 0.07, 10.0], "pd": [-0.1, 0.06, 0.0, -14.0]}],
		[0.28, {"q": [-0.02, -0.26, -0.1], "qg": -8.0, "tg": -6.0, "ti": -4.0, "cg": 6.0, "m": [-24.0, -30.0, 0.7], "a": [20.0, -17.0], "giro": 274.0, "pe": [0.12, 0.12, 0.0, 6.0], "pd": [-0.12, -0.14, 0.08, -26.0]}],
		[0.365, {"q": [0.03, -0.22, -0.02], "qg": 8.0, "tg": 24.0, "ti": 8.0, "m": [6.0, -28.0, 0.68], "a": [38.0, -12.0], "giro": 348.0, "pe": [0.12, 0.2, 0.0, 10.0], "pd": [-0.12, -0.2, 0.0, -30.0]}],
		[0.45, {"q": [0.08, -0.18, 0.05], "qg": 24.0, "tg": 52.0, "ti": 12.0, "tl": 8.0, "cg": -6.0, "m": [42.0, -21.0, 0.62], "a": [72.0, 0.0], "giro": 360.0, "pd": [-0.1, -0.22, 0.1, -10.0]}],
		[0.6, {"tg": 58.0, "m": [48.0, -14.0, 0.59], "a": [84.0, 10.0], "r": 0.0}],
		[0.6001, {"a": [-96.0, 170.0]}],
		[0.79, {"q": [0.05, -0.08, 0.03], "qg": 22.0, "tg": 36.0, "ti": 3.0, "tl": 2.0, "m": [36.0, 27.0, 0.66], "a": [-52.0, 128.0], "r": -79.0}],
		[0.97, {"q": [0.01, -0.06, 0.01], "qg": 2.0, "tg": -6.0, "ti": 3.0, "tl": 0.0, "cg": 0.0, "m": [-36.0, 8.0, 0.51], "a": [18.0, 108.0], "r": -124.0}],
		[1.2, _com(ge, {"giro": 360.0})]])
	# o embalo sobe por trás e por cima; ela cai de unhas na frente e o corpo vai atrás, com o pé de trás no ar
	mov.call("ancora_queda", {"acerto": 0.4, "prox": 0.7, "volta": 0.84, "dur": 1.25, "crava": 0.1, "rastro": [0.366, 0.42]}, [
		[0.0, _com(ge, {"q": [0.08, -0.16, 0.05], "qg": 24.0, "tg": 56.0, "ti": 12.0, "tl": 8.0, "m": [48.0, -14.0, 0.59], "a": [-96.0, 170.0], "r": -192.0, "pe": [0.12, 0.2, 0.0, 10.0], "pd": [-0.1, -0.2, 0.06, -10.0]})],
		[0.13, {"q": [0.07, -0.08, 0.0], "qg": 26.0, "tg": 44.0, "ti": -4.0, "tl": 12.0, "m": [62.0, 26.0, 0.52], "a": [-64.0, 124.0], "pe": [0.12, 0.16, 0.0, 14.0], "pd": [-0.1, -0.16, 0.04, -20.0], "salto": 0.0}],
		[0.26, {"q": [0.0, 0.07, -0.09], "qi": -6.0, "qg": -4.0, "tg": -2.0, "ti": -30.0, "tl": 0.0, "ci": -10.0, "m": [-6.0, 82.0, 0.55], "a": [-8.0, 196.0], "salto": 0.05, "pe": [0.1, 0.2, 0.2, 6.0], "pd": [-0.1, -0.2, 0.08, -26.0]}],
		[0.34, {"q": [0.0, 0.02, 0.05], "ti": -6.0, "m": [-5.0, 68.0, 0.6], "a": [-3.0, 152.0], "r": 0.0, "salto": 0.06}],
		[0.4, {"q": [0.0, -0.32, 0.2], "qi": 24.0, "qg": 3.0, "tg": 5.0, "ti": 54.0, "ci": 12.0, "m": [-11.0, -26.0, 0.66], "a": [6.0, -17.0], "salto": 0.0, "pe": [0.12, 0.4, 0.0, 8.0], "pd": [-0.11, -0.4, 0.26, -8.0]}],
		[0.46, {"q": [0.0, -0.38, 0.24], "ti": 62.0, "m": [-18.0, -45.0, 0.64], "a": [10.0, -25.0], "pd": [-0.11, -0.36, 0.3, -6.0]}],
		[0.58, {"q": [0.0, -0.4, 0.2], "ti": 58.0, "ci": 0.0, "pd": [-0.13, -0.3, 0.06, -14.0]}],
		[0.68, {"q": [0.0, -0.38, 0.17], "ti": 55.0, "m": [-18.0, -46.0, 0.62], "a": [10.0, -24.0]}],
		[0.9, {"q": [0.0, -0.22, 0.08], "ti": 26.0, "m": [-16.0, -22.0, 0.62], "a": [-24.0, 46.0]}],
		[1.25, ge]])
	for forte in [false, true]:
		# pesado: a âncora sobe inteira, de braços esticados e o corpo arqueado para trás; solta e ela crava no chão. Fica presa ali
		# (a haste tomba para o ombro direito: o rosto fica livre e as duas mãos alcançam o cabo) até o corpo recuar e arrancá-la
		mov.call("ancora_cravo" + ("_forte" if forte else ""), {"acerto": 0.52, "segura": 0.34, "prox": 1.02, "volta": 1.24, "dur": 1.72, "anda": 0.0, "crava": 0.28}, [
			[0.0, _com(ge, {"a": [24.0, 124.0]})],
			[0.13, {"q": [0.0, -0.3, -0.02], "qi": 6.0, "qg": -8.0, "tg": -14.0, "ti": 24.0, "ci": 4.0, "m": [-34.0, -24.0, 0.56], "a": [32.0, 151.0], "salto": 0.0, "pe": [0.1, 0.14, 0.0, 10.0], "pd": [-0.12, -0.16, 0.0, -30.0]}],
			[0.34, {"q": [0.0, 0.08, -0.13], "qi": -10.0, "qg": -2.0, "tg": -3.0, "ti": -34.0, "ci": -16.0, "m": [-6.0, 84.0, 0.68], "a": [-2.0, 136.0], "pe": [0.12, 0.2, 0.07, 10.0], "pd": [-0.14, -0.2, 0.1, -26.0]}],
			[0.43, {"q": [0.0, 0.06, -0.02], "qi": -4.0, "ti": -14.0, "ci": 4.0, "m": [-5.0, 72.0, 0.68], "a": [-1.0, 122.0], "salto": 0.42 if forte else 0.06, "pe": [0.12, 0.2, 0.18, 8.0], "pd": [-0.14, -0.2, 0.22, -16.0]}],
			[0.52, {"q": [0.0, -0.38, 0.15], "qi": 16.0, "qg": 2.0, "tg": 18.0, "ti": 44.0, "ci": 20.0, "m": [-20.4, -28.4, 0.7], "a": [19.4, -58.4], "cabo": -0.16, "salto": 0.0, "pe": [0.2, 0.3, 0.0, 20.0], "pd": [-0.22, -0.22, 0.06, -28.0]}],
			[0.58, {"q": [0.0, -0.46, 0.15], "qg": 4.0, "tg": 1.0, "ti": 50.0, "ci": 10.0, "m": [-21.5, -20.4, 0.84], "a": [20.6, -58.5], "cabo": -0.13, "pd": [-0.22, -0.22, 0.0, -28.0]}],
			[0.76, {"q": [0.0, -0.4, 0.12], "qi": 14.0, "qg": 2.0, "tg": 5.0, "ti": 45.0, "ci": -6.0, "m": [-24.7, -31.2, 0.81], "a": [14.4, -53.8], "cabo": -0.13}],
			[0.94, {"q": [-0.02, -0.36, 0.04], "qi": 10.0, "qg": -4.0, "tg": -4.0, "ti": 42.0, "ci": -10.0, "m": [-18.8, -31.0, 0.72], "a": [16.2, -53.5], "r": 0.0, "cabo": -0.18}],
			[1.09, {"q": [-0.04, -0.24, -0.03], "qi": 0.0, "qg": -8.0, "tg": -14.0, "ti": 18.0, "ci": -4.0, "m": [-38.0, -16.0, 0.64], "a": [2.0, 9.0], "r": 6.0, "cabo": -0.2}],
			[1.24, {"q": [-0.01, -0.12, 0.0], "qi": 2.0, "qg": -6.0, "ti": 4.0, "ci": 0.0, "m": [-15.0, -13.0, 0.58], "a": [-37.0, 68.0], "r": -10.0}],
			[1.72, ge]])
	# Arrastão: a âncora vai para trás da cabeça por cima do ombro esquerdo, dá a volta por trás e pela direita e sai no arremesso;
	# ela vai e volta sozinha (ver Arremesso), e quem segura espera esticado e puxa a corrente com as duas mãos e o corpo inteiro
	mov.call("arrastao", {"acerto": 0.56, "prox": 1.44, "volta": 1.7, "dur": 2.05, "anda": 0.0}, [
		[0.0, ge],
		[0.13, {"q": [0.03, -0.12, -0.02], "qg": -4.0, "tg": 0.0, "ti": 6.0, "tl": 6.0, "ci": -2.0, "m": [1.93, 43.5, 0.59], "a": [-189.9, 43.4], "r": 9.2, "pe": [0.08, 0.14, 0.0, 6.0], "pd": [-0.1, -0.18, 0.0, -36.0]}],
		[0.25, {"q": [0.06, -0.05, 0.0], "qg": 10.0, "tg": 18.0, "ti": -8.0, "tl": 11.0, "ci": -4.0, "m": [-3.5, 70.3, 0.59], "a": [-237.6, 14.1], "r": -2.22}],
		[0.36, {"q": [0.01, -0.13, -0.1], "qg": -16.0, "tg": -32.0, "ti": -14.0, "tl": -4.0, "m": [-51.7, 66.4, 0.56], "a": [-158.0, 14.7], "r": 3.6, "pe": [0.08, 0.2, 0.1, 4.0]}],
		[0.47, {"q": [-0.02, -0.18, 0.0], "qg": -8.0, "tg": -28.0, "ti": 0.0, "tl": 0.0, "m": [-37.9, 34.2, 0.59], "a": [-80.6, 2.3], "r": 7.5, "pe": [0.08, 0.34, 0.06, 2.0]}],
		[0.56, {"q": [0.04, -0.26, 0.18], "qi": 8.0, "qg": 22.0, "tg": 34.0, "ti": 26.0, "tl": 4.0, "ci": 0.0, "m": [5.8, 8.0, 0.74], "a": [-15.8, 8.2], "r": -23.6, "pe": [0.1, 0.46, 0.0, 4.0], "pd": [-0.1, -0.34, 0.12, -14.0]}],
		[0.66, {"q": [0.04, -0.3, 0.2], "tg": 40.0, "ti": 30.0, "m": [-5.5, -7.7, 0.53], "a": [4.8, -3.2], "r": -12.0, "cabo": 0.19}],
		[0.94, {"q": [0.03, -0.26, 0.14], "tg": 20.0, "ti": 20.0, "tl": 0.0, "m": [-13.6, -24.5, 0.45], "a": [4.4, -2.6], "r": 2.8, "cabo": 0.24}],
		[1.08, {"q": [0.0, -0.34, -0.18], "qi": -10.0, "qg": -16.0, "tg": -30.0, "ti": -22.0, "tl": -6.0, "ci": 6.0, "m": [-48.2, -9.1, 0.45], "a": [4.7, -1.9], "r": -4.4, "cabo": 0.21, "pe": [0.12, 0.42, 0.0, 6.0], "pd": [-0.14, -0.36, 0.0, -44.0]}],
		[1.34, {"q": [-0.03, -0.38, -0.24], "qi": -12.0, "tg": -44.0, "ti": -28.0, "m": [-49.4, -25.9, 0.34], "a": [4.0, -7.1], "r": 0.5, "cabo": 0.19}],
		[1.43, {"q": [-0.05, -0.28, -0.2], "qi": -4.0, "tg": -46.0, "ti": -14.0, "m": [-54.5, -19.7, 0.56], "a": [-22.4, 9.2], "r": -7.8, "cabo": -0.18}],
		[1.52, {"q": [-0.04, -0.2, -0.12], "qi": 0.0, "tg": -46.0, "ti": -4.0, "m": [-50.1, -1.4, 0.64], "a": [-31.5, 31.1], "r": 13.2, "cabo": -0.18}],
		[1.78, {"q": [-0.02, -0.08, -0.04], "tg": -28.0, "ti": 0.0, "ci": 2.0, "m": [-36.0, -17.0, 0.62], "a": [-72.5, 87.2], "r": -14.8, "cabo": -0.18}],
		[2.05, ge]])
	# Maré Funda: crava a âncora e segura firme enquanto o mar roda, agachado, com a haste em pé ao lado direito e as duas mãos
	# nela (o corpo cede para um lado e para o outro, a âncora não); no fim arranca e a onda quebra
	mov.call("mare_funda", {"acerto": 0.62, "prox": 1.9, "volta": 3.32, "dur": 3.9, "anda": 0.01, "crava": 0.3, "rastro": [0.44, 0.66]}, [
		[0.0, _com(ge, {"a": [24.0, 124.0]})],
		[0.18, {"q": [0.0, -0.34, -0.02], "qi": 8.0, "qg": -6.0, "tg": -14.0, "ti": 26.0, "ci": 4.0, "m": [-34.0, -24.0, 0.56], "a": [32.0, 151.0], "salto": 0.0, "pe": [0.12, 0.1, 0.0, 14.0], "pd": [-0.14, -0.12, 0.0, -28.0]}],
		[0.42, {"q": [0.0, 0.1, -0.06], "qi": -10.0, "tg": -2.0, "ti": -30.0, "ci": -14.0, "m": [-6.0, 78.0, 0.68], "a": [-2.0, 134.0], "salto": 0.5, "pe": [0.08, -0.06, 0.3, 8.0], "pd": [-0.1, -0.2, 0.36, -14.0]}],
		[0.53, {"qi": 0.0, "ti": -10.0, "m": [-5.0, 66.0, 0.68], "a": [-1.0, 112.0], "salto": 0.4}],
		[0.62, {"q": [0.02, -0.38, 0.05], "qi": 10.0, "qg": 1.0, "tg": 2.71, "ti": 7.1, "tl": 0.0, "ci": 16.0, "m": [-50.6, -25.8, 0.76], "a": [17.2, -62.1], "cabo": -0.25, "salto": 0.0, "pe": [0.26, 0.24, 0.0, 28.0], "pd": [-0.28, -0.22, 0.0, -34.0]}],
		[0.7, {"q": [0.02, -0.5, 0.03], "qi": 10.0, "qg": 1.0, "tg": 13.2, "ti": 3.4, "tl": 0.0, "ci": 16.0, "m": [-52.1, -16.2, 0.78], "a": [15.4, -58.4], "cabo": -0.22}],
		[1.0, {"q": [0.05, -0.44, 0.0], "qi": 8.0, "qg": 1.0, "tg": 19.0, "ti": 2.28, "tl": 4.0, "ci": 6.0, "m": [-52.2, -19.3, 0.78], "a": [13.9, -58.1], "cabo": -0.28}],
		[1.6, {"q": [-0.04, -0.47, 0.03], "qi": 8.0, "qg": 1.0, "tg": 11.3, "ti": 8.0, "tl": -4.0, "ci": 12.0, "m": [-47.1, -17.1, 0.78], "a": [20.6, -60.7], "cabo": -0.23}],
		[2.2, {"q": [0.05, -0.43, 0.0], "qi": 8.0, "qg": 1.0, "tg": 16.1, "ti": -0.17, "tl": 5.0, "ci": 4.0, "m": [-54.7, -20.2, 0.78], "a": [14.1, -58.1], "cabo": -0.23}],
		[2.8, {"q": [0.0, -0.53, 0.02], "qi": 10.0, "qg": 1.0, "tg": 4.5, "ti": 4.7, "tl": 0.0, "ci": 16.0, "m": [-48.6, -11.8, 0.78], "a": [17.2, -60.6], "cabo": -0.2}],
		[2.96, {"q": [0.0, -0.46, -0.08], "qi": 2.0, "qg": 1.0, "tg": 7.7, "ti": 0.66, "tl": 0.0, "ci": 0.0, "m": [-46.4, -14.2, 0.78], "a": [15.7, -57.4], "cabo": -0.26}],
		[3.05, {"q": [0.0, -0.26, -0.1], "qi": -2.0, "tg": 2.0, "ti": -8.0, "ci": -4.0, "m": [-27.4, -14.5, 0.61], "a": [19.4, -1.04], "cabo": -0.2}],
		[3.14, {"q": [0.0, 0.02, -0.07], "qi": -8.0, "tg": -4.0, "ti": -22.0, "ci": -14.0, "m": [-28.9, 28.8, 0.62], "a": [18.0, 53.0], "salto": 0.05, "pe": [0.2, 0.14, 0.04, 20.0], "pd": [-0.22, -0.16, 0.06, -28.0]}],
		[3.34, {"q": [0.0, 0.0, -0.06], "ti": -16.0, "m": [-3.6, 41.3, 0.73], "a": [6.5, 98.5], "salto": 0.0}],
		[3.62, {"q": [0.0, -0.05, -0.02], "qi": 0.0, "tg": -14.0, "ti": -1.0, "ci": 0.0, "m": [-35.1, 26.7, 0.57], "a": [-35.7, 86.8], "r": 9.7}],
		[3.9, ge]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"ancora_dir":
			# a água vem no rastro dela: parede que nasce baixa na direita e termina alta na esquerda
			_parede(g.raiz, g.pe, g.frente, -1.6, 1.45, g.alcance * 0.76, g.alcance * 0.98, Vector2(0.5, 1.2), g.pal,
					{"tempo": 0.2, "some": 0.34, "abre": 0.84, "gira": 0.4, "ponta": 0.24})
			_pingos(g.raiz, g.pe + g.frente * g.alcance * 0.5 + g.lado * 1.2 + CIMA * 0.9, g.pal, 10, g.lado * 0.8 + g.frente * 0.3)
		"ancora_giro":
			# nasce no alcance do golpe e fecha em caracol para os pés: é a volta da âncora que a arrasta
			_parede(g.raiz, g.pe, g.frente, -PI * 0.55, PI * 1.35, g.alcance * 0.8, g.alcance, Vector2(0.5, 1.0), g.pal,
					{"tempo": 0.24, "some": 0.34, "abre": 0.6, "gira": 1.7, "ponta": 0.3})
			_molha(g.raiz, g.pe, g.alcance, 0.22, g.pal, {"nasce": 0.16, "some": 0.42})
			_pingos(g.raiz, g.pe + CIMA * 0.4, g.pal, 12, Vector3.ZERO, g.alcance * 0.7)
		"ancora_queda":
			var o: Vector3 = g.cai(0.05)
			_coroa(g.raiz, o, 1.0, 1.35, g.pal, {"tempo": 0.17})
			_molha(g.raiz, o, 1.7, 0.6, g.pal, {"nasce": 0.1})
			_pingos(g.raiz, o, g.pal, 14, g.frente * 0.3, 0.7, {"chao": o.y, "vel": 5.2})
			_quebra(g.raiz, o, 0.95, g.pal)
		_:
			_cravo(g)


## A assinatura: a âncora crava e o mar vem. O anel nasce na beira do golpe na hora do dano, corre para a âncora e, quando
## fecha nela, sobe num pico e desaba.
static func _cravo(g) -> void:
	var forte: bool = g.forte()
	var o: Vector3 = g.cai(0.05)
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	var ate: float = g.alcance
	var fecha := 0.26 if forte else 0.22
	_coroa(raiz, o, 0.6 if forte else 0.5, 0.9, pal, {"tempo": 0.12, "some": 0.24})
	_quebra(raiz, o, 1.5 if forte else 1.15, pal)
	_molha(raiz, g.pe, ate, 0.62 if forte else 0.5, pal, {"nasce": fecha, "some": 0.6})
	# o centro anda dos pés de quem segura, que é onde o golpe fere, até a âncora
	var anel := _anel(raiz, g.pe, ate * 0.98, 0.7, fecha, 1.15 if forte else 0.8, pal, {"some": 0.1})
	if anel != null:
		anel.create_tween().tween_property(anel, "global_position", o, fecha + 0.06).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_pico(raiz, o, 0.95 if forte else 0.75, 3.3 if forte else 2.3, pal, {"tempo": 0.2 if forte else 0.17, "some": 0.32 if forte else 0.28, "atraso": fecha - 0.05})
	_pingos(raiz, o, pal, 18 if forte else 12, Vector3.ZERO, 0.6, {"chao": o.y, "vel": 7.5 if forte else 6.0, "alto": 1.3, "vida": 1.0, "atraso": fecha})


# ---------------------------------------------------------------- peças da água funda

## Parede de água em arco ou caracol, em volta de `pos`: vai do ângulo `de` ao `ate` (rad a partir de `rumo`; + = esquerda),
## com o pé de `r0` a `r1` m do centro e a altura de `alto.x` a `alto.y`. op: as de `_onda` e "ponta" (quanto do caminho cada
## ponta leva para subir, 0 a 0,5; 0,3).
static func _parede(raiz: Node, pos: Vector3, rumo: Vector3, de: float, ate: float, r0: float, r1: float, alto: Vector2, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var maior := maxf(alto.x, alto.y)
	var ponta := float(op.get("ponta", 0.3))
	var a := alto / maior
	var malha := _malha_onda("%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f" % [de, ate, r0, r1, a.x, a.y, ponta], clampi(int(absf(ate - de) * 14.0), 14, 96), func(k: float) -> Array:
		var g := lerpf(de, ate, k)
		return [Vector3(sin(g), 0, cos(g)) * lerpf(r0, r1, k), lerpf(a.x, a.y, k) * smoothstep(0.0, ponta, k) * smoothstep(1.0, 1.0 - ponta, k)])
	return _onda(raiz, malha, pos, maior, maxf(r0, r1), pal, _com({"giro": atan2(rumo.x, rumo.z), "metros": absf(ate - de) * (r0 + r1) * 0.5}, op))


## Onda em roda que corre de `de` a `ate` m. op: as de `_onda`.
static func _anel(raiz: Node, pos: Vector3, de: float, ate: float, tempo: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var malha := _malha_onda("anel", 96, func(k: float) -> Array: return [Vector3(sin(k * TAU), 0, cos(k * TAU)), 1.0])
	return _onda(raiz, malha, pos, alto, 1.0, pal, _com({"nasce": de, "abre": ate, "tempo": tempo, "metros": _volta(maxf(de, ate)), "inteira": true}, op))


## Metros de uma volta de raio `r`, no passo que faz o desenho fechar sem emenda.
static func _volta(r: float) -> float:
	return 4.0 * maxf(1.0, roundf(r * TAU / 4.0))


## Respingo em coroa: o que cai na água levanta uma folha rasgada em roda, que tomba para fora. op: as de `_folha`.
static func _coroa(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> void:
	_folha(raiz, pos, raio, alto, pal, _com({"pe": 1.25, "cintura": 0.95, "boca": 1.3, "labio": alto * 0.4, "rasga": 0.5, "torce": 0.5}, op))


## O pico: a água que correu em roda e fechou não tem para onde ir; sobe num jato, abre um chapéu e desaba nela mesma.
static func _pico(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> void:
	_folha(raiz, pos, raio, alto, pal, _com({"pico": 1.0, "pe": 1.15, "cintura": 0.46, "boca": 1.15, "rasga": 0.4, "torce": 1.4, "sobe": 0.15, "espuma": 1.45, "corpo": 0.92}, op))


## Material de uma das três águas desta arma (scripts/vfx/agua_funda_*.gdshader): "onda", "pe" ou "chao". op: "corpo" (cobertura, 1).
static func _mat_agua(qual: String, raiz: Node, pos: Vector3, pal: Dictionary, op: Dictionary) -> ShaderMaterial:
	var m := M._mat("agua_funda_" + qual, pal, {})
	m.set_shader_parameter("corpo", float(op.get("corpo", 1.0)))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("dia", lerpf(0.55, 1.0, M.claridade()))
	m.set_shader_parameter("leito", M.cor_chao(raiz, pos))
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	return m


## Põe no material os números de `op` que ele tem com o mesmo nome.
static func _passa(m: ShaderMaterial, op: Dictionary, nomes: Array) -> void:
	for k in nomes:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))


## Uma malha de `_malha_onda` em movimento: sobe num arranco, tomba para o lado em que corre e desaba em rasgos. op: "tempo" (s
## correndo, 0,3), "some" (0,3), "nasce" e "abre" (vezes o raio da malha no começo e no fim; 1 e 1), "gira" (rad que ela roda
## enquanto dura), "giro", "metros" (ao longo dela), "inteira" (volta fechada: sem pontas), "espuma" (1), "falha" (0–1: quanto a
## altura varia no caminho), "largo" (1: mais, a onda vira marola larga), "corpo", "ordem", "atraso".
static func _onda(raiz: Node, malha: Mesh, pos: Vector3, alto: float, raio: float, pal: Dictionary, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	var tempo := float(op.get("tempo", 0.3))
	var some := float(op.get("some", 0.3))
	var m := _mat_agua("onda", raiz, pos, pal, op)
	_passa(m, op, ["tempo", "some", "metros", "espuma", "falha", "largo"])
	m.set_shader_parameter("altura", alto)
	m.set_shader_parameter("pontas", 0.0 if bool(op.get("inteira", false)) else 1.0)
	var nasce := float(op.get("nasce", 1.0))
	var abre := float(op.get("abre", 1.0))
	m.set_shader_parameter("roda", Vector2(nasce, abre))
	var giro := float(op.get("giro", 0.0))
	var mi := M._peca(raiz, "AguaFunda", malha, m, pos, giro)
	var r := raio * maxf(nasce, abre) + alto * 2.0 * float(op.get("largo", 1.0))
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0 + alto * 1.4, r * 2.0))
	mi.sorting_offset = float(op.get("ordem", 0.4))
	if op.has("gira"):
		var tw := mi.create_tween()
		tw.tween_interval(maxf(0.001, float(op.get("atraso", 0.0))))
		tw.tween_property(mi, "rotation:y", giro + float(op["gira"]), tempo + some).from(giro)
	M._relogio(mi, m, tempo + some + 0.05, op)
	return mi


## Água torneada em pé: sobe num arranco, se rasga em línguas de cima para baixo e desaba tombando para fora. op: "tempo" (s
## de pé, 0,24), "some" (0,36), "sobe" (0,12), "pe", "cintura" e "boca" (vezes o raio embaixo, no meio e no alto), "labio" (m que
## a beira tomba), "rasga" (0–1: quanto as línguas entram nela), "torce" (rad, do pé ao alto), "pico"
## (1: fecha em cima, e "cintura" é a grossura do jato), "espuma" (1), "atraso".
static func _folha(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var m := _mat_agua("pe", raiz, pos, pal, op)
	_passa(m, op, ["tempo", "some", "sobe", "pe", "cintura", "boca", "labio", "rasga", "torce", "pico", "espuma"])
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("metros", _volta(raio))
	var mi := M._peca(raiz, "AguaEmPe", M._roda(80, 16), m, pos, randf() * TAU)
	var r := raio * 2.0 + alto + float(op.get("labio", 0.4)) * 2.0
	mi.custom_aabb = AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, alto * 1.6 + 6.0, r * 2.0))
	mi.sorting_offset = 0.5
	M._relogio(mi, m, float(op.get("tempo", 0.24)) + float(op.get("some", 0.36)) + 0.03, op)
	return mi


## Chão molhado: escurece o que está embaixo, com renda só na beira. A água chega da beira para o meio e, no fim, recolhe para o
## meio. Fica por baixo dos avisos dos inimigos. op: "nasce" (s, 0,2), "some" (0,5), "voltas" (por s: vira redemoinho),
## "bracos" (par), "torce", "atraso", "corpo".
static func _molha(raiz: Node, pos: Vector3, raio: float, vida: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var meio := Vector2.ONE * (raio + (1.1 if not op.has("voltas") else 2.3))  # até onde a beira treme: com menos, o quadro a corta reta
	var m := _mat_agua("chao", raiz, pos, pal, op)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("raio", raio)
	return _deita(raiz, pos, meio, 0.0, raio, vida, m, op)


## O mesmo, numa faixa de `de` a `ate`: recolhe de `ate` para `de`.
static func _molha_faixa(raiz: Node, de: Vector3, ate: Vector3, largo: float, vida: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	var d := Vector2(ate.x - de.x, ate.z - de.z)
	var meio := Vector2(d.length() * 0.5 + 1.3, largo + 1.1)
	var pos := de.lerp(ate, 0.5)
	var m := _mat_agua("chao", raiz, pos, pal, op)
	m.set_shader_parameter("meio", meio)
	m.set_shader_parameter("raio", largo)
	m.set_shader_parameter("faixa", d.length())
	return _deita(raiz, pos, meio, -atan2(d.y, d.x), d.length() * 0.5, vida, m, op)


static func _deita(raiz: Node, pos: Vector3, meio: Vector2, giro: float, longe: float, vida: float, m: ShaderMaterial, op: Dictionary) -> Node3D:
	var some := float(op.get("some", 0.5))
	_passa(m, op, ["nasce", "some", "voltas", "bracos", "torce"])
	m.set_shader_parameter("vida", vida)
	var mi := M._peca(raiz, "ChaoMolhado", M._grade(meio), m, pos, giro)
	mi.custom_aabb = AABB(Vector3(-meio.x, -4.0, -meio.y), Vector3(meio.x * 2.0, 8.0, meio.y * 2.0))
	# o aviso tem -4; o centro desta peça pode estar `longe` à frente dele
	mi.sorting_offset = -4.4 - longe * 0.65
	M._relogio(mi, m, vida + some, op)
	return mi


## O chão que a âncora quebra é o do lugar, molhado.
static func _quebra(raiz: Node, pos: Vector3, raio: float, pal: Dictionary) -> void:
	var chao := M.cor_chao(raiz, pos).darkened(0.35).lerp(pal["borda"], 0.22)
	M.lajes(raiz, pos, raio, _com(pal, {"materia": "pedra", "materia_a": chao.darkened(0.5), "materia_b": chao}), {"cor_chao": chao, "cor_c": chao.lightened(0.22), "brilho": 0.0, "vida": 1.1})


static func _pingos(raiz: Node, pos: Vector3, pal: Dictionary, qtd: int, rumo: Vector3, raio: float = 0.4, op: Dictionary = {}) -> void:
	M.estilhacos(raiz, pos, raio, pal, _com({"forma": "gota", "qtd": qtd, "tam": 0.075, "vel": 4.4, "dir": rumo, "vida": 0.8, "chao": pos.y - 1.0}, op))


static var _malhas := {}
## Corte da onda, do pé de trás ao pé da frente: [lugar no desenho (0,54 = crista), altura, avanço em alturas].
const CORTE := [[0.0, 0.0, -1.3], [0.15, 0.17, -0.85], [0.3, 0.52, -0.44], [0.43, 0.87, -0.1], [0.54, 1.0, 0.16], [0.63, 0.93, 0.38], [0.72, 0.68, 0.43], [0.85, 0.3, 0.29], [1.0, 0.0, 0.27]]
static var _corte_liso: Array = []


## CORTE com o dobro dos pontos, em curva, e a direção para fora da água em cada um: [lugar, altura, avanço, avanço e altura da normal].
static func _perfil() -> Array:
	if _corte_liso.is_empty():
		var p: Array = []
		for i in CORTE.size() - 1:
			for q in 2:
				var a := Vector3(CORTE[maxi(0, i - 1)][0], CORTE[maxi(0, i - 1)][1], CORTE[maxi(0, i - 1)][2])
				var b := Vector3(CORTE[i][0], CORTE[i][1], CORTE[i][2])
				var c := Vector3(CORTE[i + 1][0], CORTE[i + 1][1], CORTE[i + 1][2])
				var d: Array = CORTE[mini(CORTE.size() - 1, i + 2)]
				p.append(b.cubic_interpolate(c, a, Vector3(d[0], d[1], d[2]), q * 0.5) if q > 0 else b)
		p.append(Vector3(CORTE[-1][0], CORTE[-1][1], CORTE[-1][2]))
		for i in p.size():
			var t: Vector3 = p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
			_corte_liso.append([p[i].x, p[i].y, p[i].z, Vector2(-t.y, t.z).normalized()])
	return _corte_liso


## O corte da onda corrido num caminho: `onde(k)`, k de 0 a 1, devolve [lugar no chão, altura ali (0 a 1)].
static func _malha_onda(chave: String, n: int, onde: Callable) -> Mesh:
	if _malhas.has(chave):
		return _malhas[chave]
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var corte := _perfil()
	var q := corte.size()
	for i in n + 1:
		var o: Array = onde.call(float(i) / n)
		for p in corte:
			v.append(o[0])
			nr.append(Vector3(p[3].x, p[3].y, 0.0))
			uv.append(Vector2(float(i) / n, p[0]))
			uv2.append(Vector2(p[1], p[2]) * float(o[1]))
	# em faixas ao longo da onda: coluna por coluna, onde a crista cobre a frente a mistura sai pintada em pente
	for c in q - 1:
		for i in n:
			var a := i * q + c
			ix.append_array([a, a + 1, a + q, a + 1, a + q + 1, a + q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_malhas[chave] = m
	return m


# ---------------------------------------------------------------- Arrastão

static func _arrastao(e) -> void:
	var a := Arremesso.new()
	a.name = "Arrastao"
	a.main = e.main
	a.pal = e.pal
	a.de = e.pos
	a.rumo = e.rumo
	a.alcance = e.raio
	a.vai = float(e.extra[1]) if e.extra.size() > 1 else 0.42
	a.dur = maxf(e.dur, a.vai + 0.2)
	a.p = _dono(e.main, e.pos)
	e.main.add_child(a)
	# a faixa que ela fere fica molhada enquanto ela passa, e a água recolhe para quem puxa
	_molha_faixa(e.main, a.de + a.rumo * 0.8, a.no_chao(a.de + a.rumo * a.alcance), 1.2, a.dur, e.pal, {"nasce": a.vai, "some": 0.6})


## Quem usou a habilidade: o jogador com esta arma mais perto de onde ela saiu.
static func _dono(main: Node, pos: Vector3):
	var melhor = null
	var perto := 3.0
	for q in main.get_tree().get_nodes_in_group("players"):
		if q.get("corpo") != null and String(q.get("weapon_id")) == "ancora_mare" and (q as Node3D).global_position.distance_to(pos) < perto:
			perto = (q as Node3D).global_position.distance_to(pos)
			melhor = q
	return melhor


## A âncora de verdade voando na corrente: vai de cabeça, rolando, crava no fim e volta arrastada. A da mão some enquanto isso.
class Arremesso extends Node3D:
	const EU := "res://scripts/armas/ancora_mare.gd"
	const ELO := 0.2
	const TAM := 1.2
	## Do meio da empunhadura à argola (pé da haste) e à cabeça, no modelo.
	const ARGOLA := -0.57
	const CABECA := 0.9
	const PROA := 5.2
	var main: Node
	var p
	var pal := {}
	var de := Vector3.ZERO
	var rumo := Vector3.FORWARD
	var alcance := 10.0
	var vai := 0.42
	var dur := 0.87
	var _t := 0.0
	var _eu
	var _ancora: Node3D
	var _elos: MultiMesh
	var _terreno: Node
	var _proa
	var _bateu := false
	var _escondeu := false

	func _ready() -> void:
		_eu = load(EU)
		_terreno = _eu.E.Efeitos._terreno(main) if _eu.M._segue(main, de) else null
		_ancora = Node3D.new()
		add_child(_ancora)
		load("res://scripts/equipamento.gd").arma(_ancora, "ancora_mare")
		_elos = MultiMesh.new()
		_elos.transform_format = MultiMesh.TRANSFORM_3D
		_elos.mesh = _eu._elo()
		_elos.instance_count = int(alcance / ELO) + 12
		_elos.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = _elos
		mi.custom_aabb = AABB(Vector3.ONE * -alcance * 1.4, Vector3.ONE * alcance * 2.8)
		add_child(mi)
		global_position = de
		_esconde(true)
		_poe()

	func _exit_tree() -> void:
		_esconde(false)

	## A arma da mão some no arremesso e volta no fim; se o jogador trocou de arma ou começou outro gesto, quem manda é ele.
	func _esconde(sim: bool) -> void:
		if sim == _escondeu or p == null or not is_instance_valid(p) or p.corpo == null or not is_instance_valid(p.corpo):
			return
		_escondeu = sim
		if sim:
			p.corpo.mostrar_armas(false, false)
		elif not p.corpo.morto and String(p.corpo.acao) == "" and not p.corpo.escalando:
			p.corpo.mostrar_armas(true, true)

	func no_chao(v: Vector3) -> Vector3:
		return Vector3(v.x, _eu.E.Efeitos.superficie(_terreno, v) if _terreno != null else de.y, v.z)

	func _mao() -> Vector3:
		if p != null and is_instance_valid(p) and p.is_inside_tree() and p.corpo != null and p.corpo.punho != null:
			return p.corpo.punho.global_position
		return de + Vector3(0, 1.15, 0) + rumo * 0.4

	func _process(delta: float) -> void:
		_t += delta
		if _t >= dur:
			_eu._pingos(main, _mao(), pal, 7, -rumo * 0.5, 0.3)
			Fx.play_em("metal", _mao(), -13.0, 0.08, 0.85)
			queue_free()
			set_process(false)
			return
		if _escondeu and is_instance_valid(p) and String(p.weapon_id) != "ancora_mare":
			_esconde(false)
		_poe()

	func _poe() -> void:
		var mao := _mao()
		var fim := no_chao(de + rumo * alcance)
		var cabeca: Vector3
		var olha: Vector3
		var rola := 0.0
		if _t < vai:
			# vai: arco baixo, de cabeça, rolando em volta da haste
			var k := _t / vai
			cabeca = mao.lerp(fim, k)
			cabeca.y = lerpf(mao.y, fim.y + 0.1, k * k) + sin(k * PI) * 0.55
			olha = (rumo + Vector3(0, lerpf(0.35, -1.1, k * k), 0)).normalized()
			rola = k * TAU * 2.0
			if _proa == null:
				_proa = _eu._proa(main, de, rumo, PROA, 1.55, 1.25, vai, pal)
			_leva(_proa, cabeca, rumo, PROA * lerpf(0.3, 1.0, 1.0 - (1.0 - k) * (1.0 - k)))
		else:
			if not _bateu:
				_bateu = true
				_eu._crava(main, fim, rumo, pal)
				_proa = _eu._proa(main, fim, -rumo, PROA * 0.6, 1.0, 0.7, dur - vai, pal)
			# crava, a corrente estica, e volta aos trancos com as unhas riscando o chão
			var k := clampf((_t - vai - 0.09) / maxf(0.05, dur - vai - 0.09), 0.0, 1.0)
			var u := k * k * (1.6 - 0.6 * k)
			var chega := no_chao(mao) + rumo * 0.9
			cabeca = fim.lerp(chega, u)
			cabeca.y = lerpf(no_chao(cabeca).y + 0.12 + 0.16 * absf(sin(u * 14.0)), mao.y, smoothstep(0.72, 1.0, u))
			olha = (rumo + Vector3(0, lerpf(-1.1, -0.12, smoothstep(0.0, 0.25, k)), 0)).normalized()
			rola = sin(u * 9.0) * 0.5
			_leva(_proa, cabeca, -rumo, PROA * 0.6 * lerpf(0.3, 1.0, 1.0 - (1.0 - k) * (1.0 - k)))
		var x := olha.cross(Vector3.UP).normalized()
		var b := Basis(x, olha, x.cross(olha)).rotated(olha, rola + PI * 0.5)
		_ancora.global_transform = Transform3D(b.scaled(Vector3.ONE * TAM), cabeca - olha * CABECA * TAM * 0.8)
		_corrente(mao, _ancora.global_transform * Vector3(0, ARGOLA, 0))

	## A onda de proa anda com a cabeça da âncora: a ponta do U fica logo à frente dela.
	func _leva(onda, cabeca: Vector3, para: Vector3, longe: float) -> void:
		if onda != null and is_instance_valid(onda):
			onda.global_position = no_chao(cabeca + para * (0.45 - longe * 0.42))

	## Elos presos entre a mão e a argola: frouxa e ondulando na ida, reta e tremendo na volta.
	func _corrente(a: Vector3, b: Vector3) -> void:
		var d := b - a
		var comp := d.length()
		var n := clampi(int(comp / ELO), 0, _elos.instance_count)
		_elos.visible_instance_count = n
		if n < 2:
			return
		var lado := d.cross(Vector3.UP).normalized()
		var solta := 0.32 * (1.0 - smoothstep(vai * 0.7, vai * 1.1, _t)) + 0.025
		var pontos: Array = []
		for i in n + 1:
			var k := float(i) / n
			var bamba := sin(k * PI) * solta * minf(1.0, comp * 0.25)
			pontos.append(a + d * k + lado * sin(k * 11.0 - _t * 38.0) * bamba + Vector3.UP * (sin(k * 8.0 - _t * 30.0) * 0.6 - 0.7) * bamba)
		var inv := global_transform.affine_inverse()
		for i in n:
			var q: Vector3 = pontos[i]
			var y := ((pontos[i + 1] as Vector3) - q).normalized()
			var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
			var b2 := Basis(x, y, x.cross(y)).rotated(y, 0.35 + (PI * 0.5 if i % 2 == 1 else 0.0))
			_elos.set_instance_transform(i, inv * Transform3D(b2, q.lerp(pontos[i + 1], 0.5)))


## Elo de corrente de bronze: argola comprida, em pé no +Y.
static func _elo() -> Mesh:
	if not _malhas.has("elo"):
		var v := PackedVector3Array()
		var nr := PackedVector3Array()
		var ix := PackedInt32Array()
		var voltas := 12
		var lados := 5
		for i in voltas + 1:
			var a := TAU * i / voltas
			var c := Vector3(cos(a) * 0.072, sin(a) * 0.075 + 0.058 * signf(snappedf(sin(a), 0.001)), 0)
			var fora := Vector3(cos(a), sin(a), 0)
			for j in lados + 1:
				var b := TAU * j / lados
				var n := fora * cos(b) + Vector3(0, 0, 1) * sin(b)
				v.append(c + n * 0.03)
				nr.append(n)
		for i in voltas:
			for j in lados:
				var a := i * (lados + 1) + j
				ix.append_array([a, a + lados + 1, a + 1, a + 1, a + lados + 1, a + lados + 2])
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = nr
		arr[Mesh.ARRAY_INDEX] = ix
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.42, 0.56, 0.48)
		mat.metallic = 0.35
		mat.roughness = 0.45
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, mat)
		_malhas["elo"] = m
	return _malhas["elo"]


## Onda de proa: a âncora empurra a água em U, alta na frente e abrindo para trás. Quem a cria leva o nó junto.
static func _proa(raiz: Node, pos: Vector3, rumo: Vector3, longe: float, largo: float, alto: float, tempo: float, pal: Dictionary) -> Node3D:
	var malha := _malha_onda("proa|%.2f|%.2f" % [longe, largo], 56, func(k: float) -> Array:
		var s := absf(k * 2.0 - 1.0)
		# o centro da malha fica no meio do U: assim a frente tomba para a frente e os lados para fora
		return [Vector3(signf(k - 0.5) * largo * pow(s, 0.62), 0, longe * (0.42 - pow(s, 1.7))), lerpf(0.72, 1.0, smoothstep(0.0, 0.2, s)) * smoothstep(1.0, 0.3, s)])
	return _onda(raiz, malha, pos, alto, longe, pal, {"giro": atan2(rumo.x, rumo.z), "metros": longe * 2.1, "nasce": 0.3, "abre": 1.0, "tempo": tempo, "some": 0.3})


## Fim do arremesso: a âncora crava e a água estoura.
static func _crava(raiz: Node, fim: Vector3, rumo: Vector3, pal: Dictionary) -> void:
	_coroa(raiz, fim, 1.0, 1.6, pal)
	_pingos(raiz, fim, pal, 16, rumo * 0.3, 0.8, {"chao": fim.y, "vel": 5.8})
	_quebra(raiz, fim, 1.1, pal)
	Fx.play_em("metal", fim, 6.0, 0.08, 0.62)
	Fx.play_em("agua_onda", fim, 5.0, 0.08, 1.2)


# ---------------------------------------------------------------- Maré Funda

## O mar vem todo para debaixo da âncora: na abertura uma onda alta fecha da beira para o meio e o chão vira redemoinho; depois,
## braços baixos de água correm em caracol, um par de cada vez, e no fim o vagalhão fecha (quem o quebra é _mare_quebra).
static func _mare_funda(e) -> void:
	var main: Node = e.main
	var pos: Vector3 = e.pos
	var pal: Dictionary = e.pal
	var r: float = e.raio
	var dur := maxf(1.0, e.dur)
	_molha(main, pos, r, dur, pal, {"nasce": 0.32, "some": 0.36, "voltas": 0.36})
	_anel(main, pos, r, 2.4, 0.46, 1.5, pal, {"some": 0.3, "falha": 0.6})
	_coroa(main, pos, 1.3, 1.5, pal, {"tempo": 0.2})
	var n := 4
	for i in n:
		var quando := 0.45 + (dur - 1.4) * i / (n - 1)
		if i % 2 == 1:  # o mar roncando enquanto gira, até a onda quebrar
			C.depois(main, quando - 0.1, func() -> void: Fx.play_em("agua_jorro", pos, 3.0, 0.06, 0.78))
		for j in 2:
			var a := TAU * (0.31 * i + 0.5 * j)
			_parede(main, pos, Vector3(sin(a), 0, cos(a)), 0.0, 2.1, 0.7, 1.0, Vector2(0.28, 0.5), pal,
					{"tempo": 0.6, "some": 0.36, "nasce": r * 0.96, "abre": r * 0.4, "gira": 2.4, "atraso": quando + 0.1 * j, "metros": r * 1.8, "ponta": 0.36, "largo": 2.4, "espuma": 1.25, "corpo": 0.7})
	K.gotas(main, pos, r * 0.85, 2.6, pal, {"qtd": 36, "dura": dur, "queda": 0.55, "comprida": 0.4, "largo": 0.045, "sobe": true})
	# o vagalhão que fecha chega ao meio na hora em que a onda quebra
	_anel(main, pos, r * 1.02, 2.0, 0.4, 2.2, pal, {"atraso": maxf(0.1, dur - 0.4), "some": 0.14})


## A onda quebra: tudo o que fechou no meio sobe em volta de quem segurou a âncora e estoura até a beira, onde o golpe acaba; a água
## que sobra no chão volta para o meio.
static func _mare_quebra(e) -> void:
	var main: Node = e.main
	var pos: Vector3 = e.pos
	var pal: Dictionary = e.pal
	var r: float = e.raio
	_coroa(main, pos, 2.1, 3.3, pal, {"tempo": 0.22, "some": 0.46})
	_coroa(main, pos, 1.35, 4.2, pal, {"tempo": 0.2, "some": 0.4, "boca": 1.1, "rasga": 0.75})
	_anel(main, pos, 2.4, r, 0.3, 1.5, pal, {"some": 0.36, "falha": 0.55})
	_molha(main, pos, r, 0.75, pal, {"nasce": 0.12, "some": 0.8})
	_pingos(main, pos, pal, 34, Vector3.ZERO, 2.6, {"chao": pos.y, "vel": 9.0, "tam": 0.13, "vida": 1.2})


# ---------------------------------------------------------------- passiva

## Peso da Maré: um anel baixo de água que corre de fora para dentro até os pés de quem bateu.
static func _peso_mare(e) -> void:
	_anel(e.main, e.pos, e.raio, 0.8, 0.32, 0.65, e.pal, {"some": 0.2, "largo": 1.3})


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
