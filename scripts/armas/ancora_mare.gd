## Âncora da Maré Funda (água, lendária): âncora de bronze usada como martelo, com corrente. O que é só dela é o PESO: a
## âncora sai atrasada, passa do ponto e leva quem segura junto; a água dela é funda (azul-esverdeada escura, espuma só na
## crista) e se levanta em paredes que rodam, colunas que desabam e ondas que correm para DENTRO.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const E = preload("res://scripts/vfx_elementos.gd")

const CIMA := Vector3.UP
## Água do fundo: mais verde e mais escura que a das outras armas de água.
const FUNDA := {"nucleo": Color(0.78, 0.97, 0.94), "energia": Color(0.04, 0.44, 0.47), "borda": Color(0.006, 0.11, 0.14), "fumaca": Color(0.5, 0.68, 0.7),
	"acento": Color(0.32, 0.86, 0.78), "queimado": Color(0.01, 0.06, 0.09), "materia": "agua",
	"materia_a": Color(0.01, 0.08, 0.11), "materia_b": Color(0.05, 0.34, 0.4), "materia_c": Color(0.62, 0.86, 0.86)}
const VISUAL := {"pal": FUNDA, "materia": "agua", "corte": {"pontas": "onda", "dentes": 1.7, "grosso": 1.15, "fundo": 0.6, "corpo": 1.1, "brilho": 0.6,
	"cai": 0.75, "some": 0.42, "riscos": Vector2(0.8, 0.12), "lambe": 0.45}}
## A âncora crava de cima para baixo: não corta o ar.
const SEM_CORTE := ["ancora_cravo", "ancora_cravo_forte"]


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a âncora apoiada no ombro direito, as unhas para trás, as duas mãos na haste
	var ge := _com(g["gm"], {"m": [-40.0, -26.0, 0.4], "a": [-156.0, 56.0], "cabo": -0.2, "tg": -20.0})
	# arremesso de quadril: o corpo gira primeiro, a âncora vem baixa e atrasada, passa do ponto e puxa para a ponta dos pés
	mov.call("ancora_dir", {"acerto": 0.27, "prox": 0.55, "volta": 0.7, "dur": 1.05, "rastro": [0.19, 0.36]}, [
		[0.0, ge],
		[0.14, {"q": [-0.09, -0.2, -0.08], "qg": -40.0, "tg": -72.0, "ti": 14.0, "tl": -11.0, "cg": 14.0, "m": [-122.0, -32.0, 0.48], "a": [-178.0, -6.0], "pe": [0.06, 0.14, 0.05, 0.0], "pd": [-0.1, -0.2, 0.0, -50.0]}],
		[0.21, {"q": [-0.01, -0.22, 0.02], "qg": 4.0, "tg": -28.0, "ti": 22.0, "tl": -4.0, "m": [-80.0, -44.0, 0.55], "a": [-134.0, -8.0]}],
		[0.27, {"q": [0.05, -0.22, 0.1], "qg": 30.0, "tg": 22.0, "ti": 22.0, "tl": 5.0, "cg": 0.0, "m": [-6.0, -40.0, 0.62], "a": [-18.0, -11.0], "pe": [0.09, 0.28, 0.0, 12.0], "pd": [-0.1, -0.22, 0.06, -16.0]}],
		[0.34, {"q": [0.09, -0.03, 0.12], "qg": 46.0, "tg": 58.0, "ti": 0.0, "tl": 10.0, "m": [38.0, -4.0, 0.6], "a": [58.0, 18.0], "pd": [-0.08, -0.14, 0.14, 8.0]}],
		[0.44, {"q": [0.14, 0.08, 0.12], "qg": 54.0, "tg": 82.0, "ti": -14.0, "tl": 20.0, "cg": 4.0, "m": [64.0, 30.0, 0.58], "a": [108.0, 52.0], "pe": [0.09, 0.27, 0.12, 22.0], "pd": [-0.04, -0.06, 0.19, 16.0]}],
		[0.55, {"q": [0.1, 0.0, 0.08], "tg": 84.0, "ti": -8.0, "m": [68.0, 26.0, 0.54], "a": [126.0, 54.0], "pe": [0.09, 0.26, 0.04, 22.0]}],
		[0.78, {"q": [0.04, -0.03, 0.03], "qg": 16.0, "tg": 18.0, "ti": 0.0, "m": [6.0, -6.0, 0.7], "a": [4.0, 72.0]}],
		[1.05, ge]])
	# o embalo não para: ela cai do alto da esquerda, o corpo foge dela numa volta inteira e ela vem rasando atrás
	mov.call("ancora_giro", {"acerto": 0.31, "prox": 0.6, "volta": 0.75, "dur": 1.1, "rastro": [0.13, 0.47]}, [
		[0.0, _com(ge, {"q": [0.1, 0.0, 0.08], "qg": 50.0, "tg": 82.0, "ti": -8.0, "tl": 12.0, "m": [66.0, 26.0, 0.54], "a": [126.0, 54.0], "pe": [0.09, 0.22, 0.02, 22.0], "pd": [-0.05, -0.1, 0.1, 10.0], "giro": 0.0})],
		[0.1, {"q": [0.05, -0.16, -0.02], "qg": 40.0, "tg": 66.0, "ti": 10.0, "tl": 0.0, "m": [62.0, -14.0, 0.52], "a": [112.0, 8.0], "giro": 56.0, "pe": [0.06, 0.1, 0.0, 30.0], "pd": [-0.06, 0.04, 0.12, 0.0]}],
		[0.2, {"q": [0.0, -0.24, -0.07], "qg": 6.0, "tg": 16.0, "ti": 4.0, "tl": 0.0, "m": [8.0, -34.0, 0.6], "a": [46.0, -14.0], "giro": 160.0, "pe": [0.1, -0.02, 0.07, 10.0], "pd": [-0.1, 0.06, 0.0, -14.0]}],
		[0.31, {"q": [-0.02, -0.26, -0.1], "qg": -8.0, "tg": -6.0, "ti": -4.0, "cg": 6.0, "m": [-24.0, -30.0, 0.7], "a": [20.0, -17.0], "giro": 274.0, "pe": [0.12, 0.12, 0.0, 6.0], "pd": [-0.12, -0.14, 0.08, -26.0]}],
		[0.41, {"q": [0.03, -0.22, -0.02], "qg": 8.0, "tg": 24.0, "ti": 8.0, "m": [6.0, -28.0, 0.68], "a": [38.0, -12.0], "giro": 348.0, "pe": [0.12, 0.2, 0.0, 10.0], "pd": [-0.12, -0.2, 0.0, -30.0]}],
		[0.49, {"q": [0.08, -0.18, 0.05], "qg": 24.0, "tg": 52.0, "ti": 12.0, "tl": 8.0, "cg": -6.0, "m": [44.0, -22.0, 0.6], "a": [62.0, 0.0], "giro": 360.0, "pd": [-0.1, -0.22, 0.1, -10.0]}],
		[0.6, {"tg": 58.0, "m": [50.0, -14.0, 0.56], "a": [76.0, 10.0]}],
		[0.83, {"q": [0.03, -0.08, 0.02], "qg": 10.0, "tg": 18.0, "ti": 2.0, "m": [8.0, -2.0, 0.66], "a": [10.0, 84.0]}],
		[1.1, _com(ge, {"giro": 360.0})]])
	# o embalo sobe por trás e por cima; ela cai de unhas na frente e o corpo vai atrás, com o pé de trás no ar
	mov.call("ancora_queda", {"acerto": 0.4, "prox": 0.7, "volta": 0.84, "dur": 1.25, "crava": 0.1, "rastro": [0.366, 0.42]}, [
		[0.0, _com(ge, {"q": [0.08, -0.16, 0.05], "qg": 24.0, "tg": 56.0, "ti": 12.0, "tl": 8.0, "m": [50.0, -14.0, 0.56], "a": [-104.0, 170.0], "pe": [0.12, 0.2, 0.0, 10.0], "pd": [-0.1, -0.2, 0.06, -10.0]})],
		[0.13, {"q": [0.07, -0.08, 0.0], "qg": 26.0, "tg": 44.0, "ti": -4.0, "tl": 12.0, "m": [62.0, 26.0, 0.52], "a": [-64.0, 124.0], "pe": [0.12, 0.16, 0.0, 14.0], "pd": [-0.1, -0.16, 0.04, -20.0], "salto": 0.0}],
		[0.26, {"q": [0.0, 0.07, -0.09], "qi": -6.0, "qg": -4.0, "tg": -2.0, "ti": -30.0, "tl": 0.0, "ci": -10.0, "m": [-6.0, 82.0, 0.55], "a": [-8.0, 196.0], "salto": 0.05, "pe": [0.1, 0.2, 0.2, 6.0], "pd": [-0.1, -0.2, 0.08, -26.0]}],
		[0.34, {"q": [0.0, 0.02, 0.05], "ti": -6.0, "m": [-5.0, 68.0, 0.6], "a": [-3.0, 152.0], "salto": 0.06}],
		[0.4, {"q": [0.0, -0.32, 0.2], "qi": 24.0, "qg": 3.0, "tg": 5.0, "ti": 54.0, "ci": 12.0, "m": [-3.0, -26.0, 0.66], "a": [0.0, -17.0], "salto": 0.0, "pe": [0.12, 0.4, 0.0, 8.0], "pd": [-0.11, -0.4, 0.26, -8.0]}],
		[0.46, {"q": [0.0, -0.38, 0.24], "ti": 62.0, "m": [-2.0, -45.0, 0.64], "a": [0.0, -25.0], "pd": [-0.11, -0.36, 0.3, -6.0]}],
		[0.58, {"q": [0.0, -0.4, 0.2], "ti": 58.0, "ci": 0.0, "pd": [-0.13, -0.3, 0.06, -14.0]}],
		[0.68, {"q": [0.0, -0.38, 0.17], "ti": 55.0, "m": [-2.0, -46.0, 0.62], "a": [0.0, -24.0]}],
		[0.9, {"q": [0.0, -0.22, 0.08], "ti": 26.0, "m": [-10.0, -22.0, 0.62], "a": [-24.0, 46.0]}],
		[1.25, ge]])
	for forte in [false, true]:
		# pesado: a âncora sobe inteira, de braços esticados e o corpo arqueado para trás; solta e ela crava de pé no chão
		mov.call("ancora_cravo" + ("_forte" if forte else ""), {"acerto": 0.52, "segura": 0.34, "prox": 1.02, "volta": 1.18, "dur": 1.6, "anda": 0.0, "crava": 0.28}, [
			[0.0, _com(ge, {"a": [24.0, 124.0]})],
			[0.13, {"q": [0.0, -0.3, -0.02], "qi": 6.0, "qg": -8.0, "tg": -14.0, "ti": 24.0, "ci": 4.0, "m": [-26.0, -30.0, 0.42], "a": [10.0, 146.0], "salto": 0.0, "pe": [0.1, 0.14, 0.0, 10.0], "pd": [-0.12, -0.16, 0.0, -30.0]}],
			[0.34, {"q": [0.0, 0.08, -0.13], "qi": -10.0, "qg": -2.0, "tg": -3.0, "ti": -34.0, "ci": -16.0, "m": [-6.0, 84.0, 0.68], "a": [-2.0, 136.0], "pe": [0.12, 0.2, 0.07, 10.0], "pd": [-0.14, -0.2, 0.1, -26.0]}],
			[0.43, {"q": [0.0, 0.06, -0.02], "qi": -4.0, "ti": -14.0, "ci": 4.0, "m": [-5.0, 72.0, 0.68], "a": [-1.0, 122.0], "salto": 0.42 if forte else 0.06, "pe": [0.12, 0.2, 0.18, 8.0], "pd": [-0.14, -0.2, 0.22, -16.0]}],
			[0.52, {"q": [0.0, -0.4, 0.14], "qi": 16.0, "qg": 2.0, "tg": 2.0, "ti": 40.0, "ci": 20.0, "m": [-3.0, -12.0, 0.74], "a": [0.0, -70.0], "salto": 0.0, "pe": [0.2, 0.3, 0.0, 20.0], "pd": [-0.22, -0.22, 0.06, -28.0]}],
			[0.58, {"q": [0.0, -0.48, 0.15], "ti": 48.0, "ci": 10.0, "m": [-3.0, -19.0, 0.74], "a": [0.0, -74.0], "pd": [-0.22, -0.22, 0.0, -28.0]}],
			[0.76, {"q": [0.0, -0.42, 0.13], "ti": 40.0, "ci": -6.0, "m": [-3.0, -20.0, 0.73]}],
			[0.98, {"q": [0.0, -0.4, 0.12], "ti": 38.0, "ci": -10.0}],
			[1.27, {"q": [0.0, -0.14, 0.04], "qi": 4.0, "ti": 8.0, "ci": 0.0, "m": [-12.0, -6.0, 0.66], "a": [-20.0, 78.0]}],
			[1.6, ge]])
	# Arrastão: uma volta da âncora por cima da cabeça, na corrente, e o arremesso; ela vai e volta sozinha (ver Arremesso),
	# e quem segura a corrente espera esticado e puxa com o corpo inteiro para trás
	mov.call("arrastao", {"acerto": 0.56, "prox": 1.44, "volta": 1.7, "dur": 2.05, "anda": 0.0}, [
		[0.0, ge],
		[0.14, {"q": [-0.05, -0.1, -0.03], "qg": -14.0, "tg": -30.0, "ti": 4.0, "tl": -8.0, "ci": -6.0, "m": [-52.0, 40.0, 0.6], "a": [-90.0, 30.0], "pe": [0.08, 0.14, 0.0, 6.0], "pd": [-0.1, -0.18, 0.0, -36.0]}],
		[0.26, {"q": [0.05, -0.08, 0.02], "qg": 8.0, "tg": 10.0, "ti": -8.0, "tl": 9.0, "m": [-22.0, 72.0, 0.56], "a": [40.0, 16.0]}],
		[0.38, {"q": [0.02, -0.12, -0.1], "qg": -18.0, "tg": -34.0, "ti": -16.0, "tl": -4.0, "m": [-40.0, 64.0, 0.56], "a": [176.0, 14.0], "pe": [0.08, 0.2, 0.1, 4.0]}],
		[0.48, {"q": [-0.02, -0.16, 0.0], "qg": -8.0, "tg": -26.0, "ti": 0.0, "m": [-46.0, 34.0, 0.62], "a": [282.0, 12.0], "pe": [0.08, 0.34, 0.06, 2.0]}],
		[0.56, {"q": [0.04, -0.26, 0.18], "qi": 8.0, "qg": 22.0, "tg": 34.0, "ti": 26.0, "tl": 4.0, "ci": 0.0, "m": [-4.0, 2.0, 0.7], "a": [360.0, 2.0], "pe": [0.1, 0.46, 0.0, 4.0], "pd": [-0.1, -0.34, 0.12, -14.0]}],
		[0.66, {"q": [0.04, -0.3, 0.2], "tg": 40.0, "ti": 30.0, "m": [-2.0, -4.0, 0.68]}],
		[0.94, {"q": [0.03, -0.26, 0.14], "tg": 20.0, "ti": 20.0, "tl": 0.0, "m": [-6.0, -8.0, 0.6], "a": [360.0, -4.0]}],
		[1.08, {"q": [0.0, -0.34, -0.18], "qi": -10.0, "qg": -16.0, "tg": -30.0, "ti": -22.0, "tl": -6.0, "ci": 6.0, "m": [-34.0, -18.0, 0.36], "a": [360.0, -6.0], "pe": [0.12, 0.42, 0.0, 6.0], "pd": [-0.14, -0.36, 0.0, -44.0]}],
		[1.34, {"q": [-0.03, -0.38, -0.24], "qi": -12.0, "tg": -44.0, "ti": -28.0, "m": [-52.0, -22.0, 0.34], "a": [360.0, -4.0]}],
		[1.43, {"q": [-0.05, -0.28, -0.2], "qi": -4.0, "tg": -56.0, "ti": -14.0, "m": [-52.0, 2.0, 0.62], "a": [346.0, 4.0]}],
		[1.5, {"q": [-0.05, -0.2, -0.14], "tg": -58.0, "ti": -4.0, "m": [-50.0, 0.0, 0.62], "a": [330.0, 26.0]}],
		[1.76, {"q": [-0.03, -0.08, -0.05], "tg": -30.0, "ti": -2.0, "m": [-34.0, 0.0, 0.64], "a": [300.0, 80.0]}],
		[2.05, _com(ge, {"a": [204.0, 56.0]})]])
	# Maré Funda: crava a âncora e segura firme de cabeça baixa enquanto o mar roda; no fim arranca e a onda quebra
	mov.call("mare_funda", {"acerto": 0.62, "prox": 1.9, "volta": 3.32, "dur": 3.9, "anda": 0.01, "crava": 0.3, "rastro": [0.44, 0.66]}, [
		[0.0, _com(ge, {"a": [24.0, 124.0]})],
		[0.18, {"q": [0.0, -0.34, -0.02], "qi": 8.0, "qg": -6.0, "tg": -12.0, "ti": 30.0, "ci": 8.0, "m": [-26.0, -40.0, 0.44], "a": [8.0, 150.0], "salto": 0.0, "pe": [0.12, 0.1, 0.0, 14.0], "pd": [-0.14, -0.12, 0.0, -28.0]}],
		[0.42, {"q": [0.0, 0.1, -0.06], "qi": -10.0, "tg": -2.0, "ti": -30.0, "ci": -14.0, "m": [-6.0, 78.0, 0.68], "a": [-2.0, 134.0], "salto": 0.5, "pe": [0.08, -0.06, 0.3, 8.0], "pd": [-0.1, -0.2, 0.36, -14.0]}],
		[0.53, {"ti": -10.0, "qi": 0.0, "m": [-5.0, 66.0, 0.68], "a": [-1.0, 112.0], "salto": 0.4}],
		[0.62, {"q": [0.0, -0.44, 0.06], "qi": 14.0, "ti": 36.0, "ci": 22.0, "m": [-3.0, -3.0, 0.7], "a": [0.0, -86.0], "salto": 0.0, "pe": [0.26, 0.22, 0.0, 28.0], "pd": [-0.28, -0.2, 0.0, -34.0]}],
		[0.7, {"q": [0.0, -0.52, 0.02], "ti": 40.0, "ci": 24.0, "m": [-3.0, -12.0, 0.72], "a": [0.0, -90.0]}],
		[1.0, {"q": [0.02, -0.46, 0.04], "ti": 34.0, "tl": 2.0, "ci": 14.0, "tg": 3.0}],
		[1.6, {"q": [-0.03, -0.48, 0.05], "ti": 37.0, "tl": -4.0, "ci": 20.0, "tg": -4.0}],
		[2.2, {"q": [0.03, -0.46, 0.03], "ti": 33.0, "tl": 4.0, "ci": 12.0, "tg": 4.0}],
		[2.8, {"q": [0.0, -0.54, 0.05], "qi": 16.0, "ti": 44.0, "tl": 0.0, "ci": 20.0, "tg": 0.0, "m": [-3.0, -12.0, 0.72], "a": [0.0, -90.0]}],
		[2.98, {"q": [0.0, -0.56, 0.02], "ti": 46.0, "m": [-3.0, -14.0, 0.7], "a": [0.0, -86.0], "salto": 0.0}],
		[3.05, {"q": [0.0, -0.2, -0.06], "ti": 4.0, "ci": 0.0, "m": [-28.0, -2.0, 0.7], "a": [24.0, -10.0]}],
		[3.12, {"q": [0.0, 0.04, -0.06], "qi": -8.0, "ti": -22.0, "ci": -14.0, "m": [-22.0, 22.0, 0.7], "a": [14.0, 58.0], "salto": 0.06, "pe": [0.2, 0.14, 0.04, 20.0], "pd": [-0.22, -0.16, 0.06, -28.0]}],
		[3.32, {"q": [0.0, 0.02, -0.06], "ti": -18.0, "m": [-8.0, 44.0, 0.62], "a": [-4.0, 100.0], "salto": 0.0}],
		[3.9, ge]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"ancora_dir":
			# a água vem no rastro dela: parede que nasce baixa na direita e termina alta na esquerda
			_parede(g.raiz, g.pe, g.frente, -0.9, 1.35, g.alcance * 0.58, g.alcance * 0.84, Vector2(0.25, 1.15), g.pal, {"tempo": 0.24, "some": 0.36, "abre": 1.12, "gira": 0.45})
			_pingos(g.raiz, g.pe + g.frente * g.alcance * 0.55 + g.lado * 1.1 + CIMA * 1.0, g.pal, 9, g.lado * 0.8 + g.frente * 0.4)
		"ancora_giro":
			# o anel rente ao chão, aberto em caracol porque ela roda enquanto ele sai
			_parede(g.raiz, g.pe, g.frente, -PI * 0.2, PI * 1.9, 1.25, 1.9, Vector2(0.55, 0.75), g.pal, {"tempo": 0.3, "some": 0.34, "abre": g.alcance / 1.9, "gira": 1.5})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.1), 0.9, g.alcance, g.pal, {"pontas": "onda", "fundo": 0.5, "largura": 0.9, "some": 0.4, "corpo": 1.0, "brilho": 0.4})
			_pingos(g.raiz, g.pe + CIMA * 0.4, g.pal, 12, Vector3.ZERO, g.alcance * 0.75)
		"ancora_queda":
			var o: Vector3 = g.cai(0.05)
			_coroa(g.raiz, o, 1.0, 1.5, g.pal)
			_molha(g.raiz, o, 1.6, 0.8, g.pal)
			_pingos(g.raiz, o, g.pal, 14, g.frente * 0.3, 0.7, {"chao": o.y, "vel": 5.2})
			_quebra(g.raiz, o, 0.95, g.pal)
		_:
			_cravo(g)


## A assinatura: a coluna sobe de onde a âncora cravou, para no alto e desaba num anel que corre até o fim do golpe.
static func _cravo(g) -> void:
	var forte: bool = g.forte()
	var o: Vector3 = g.cai(0.05)
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	var alto := 4.6 if forte else 3.3
	var cai := 0.34 if forte else 0.28
	_coluna(raiz, o, 0.62 if forte else 0.5, alto, pal, {"tempo": cai})
	_coroa(raiz, o + g.frente * 0.15, 0.85 if forte else 0.65, 1.0, pal, {"tempo": 0.2, "some": 0.3})
	_quebra(raiz, o, 1.5 if forte else 1.15, pal)
	_pingos(raiz, o, pal, 16 if forte else 12, Vector3.ZERO, 0.6, {"chao": o.y, "vel": 7.5 if forte else 6.0, "alto": 1.3, "vida": 1.1})
	# o anel sai em volta de quem segura, que é onde o golpe fere
	var meio: Vector3 = g.no_chao(g.pe.lerp(o, 0.45))
	var ate: float = g.alcance
	_roda(raiz, meio, 0.7, ate - 0.2, 0.42 if forte else 0.36, 1.05 if forte else 0.7, pal, {"atraso": cai})
	_molha(raiz, meio, ate * 0.95, 1.0, pal, {"atraso": cai, "nasce": 0.4})
	if forte:
		# a roda larga esguichos por onde passa
		for i in 6:
			var d: Vector3 = g.frente.rotated(CIMA, TAU * (i + 0.5) / 6.0)
			_coluna(raiz, g.no_chao(meio + d * ate * 0.74), 0.26, 1.9 if i % 2 == 0 else 1.5, pal, {"tempo": 0.2, "some": 0.34, "atraso": cai + 0.17 + 0.015 * i})


# ---------------------------------------------------------------- peças da água funda

## Parede de água em arco ou caracol, em volta de `pos`: vai do ângulo `de` ao `ate` (rad a partir de `rumo`; + = esquerda),
## com o pé de `r0` a `r1` m do centro e a altura de `alto.x` a `alto.y`. op: as de `_agua`.
static func _parede(raiz: Node, pos: Vector3, rumo: Vector3, de: float, ate: float, r0: float, r1: float, alto: Vector2, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var maior := maxf(alto.x, alto.y)
	return _agua(raiz, _caracol(de, ate, r0, r1, alto / maior), pos, maior, maxf(r0, r1), pal,
			_com({"giro": atan2(rumo.x, rumo.z), "metros": absf(ate - de) * (r0 + r1) * 0.5}, op))


## Respingo em coroa: o que cai na água levanta uma folha rasgada em roda, que tomba para fora. op: as de `_folha`.
static func _coroa(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> void:
	_folha(raiz, pos, raio, alto, pal, _com({"cintura": 0.92, "boca": 1.25, "labio": alto * 0.42, "rasga": 0.62, "fios": 3.0}, op))


## Coluna de água que sobe do chão, abre no alto e desaba para fora: o tronco grosso e, por dentro, um jato mais alto.
static func _coluna(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> void:
	_folha(raiz, pos, raio, alto * 0.8, pal, _com({"cintura": 0.72, "boca": 1.2, "labio": raio * 1.5, "rasga": 0.42, "fios": 2.0}, op))
	_folha(raiz, pos, raio * 0.62, alto, pal, _com({"cintura": 0.8, "boca": 0.75, "labio": raio * 0.8, "rasga": 0.5, "fios": 2.0}, op))


## Onda em roda que corre de `de` a `ate` m, com a crista se rasgando em respingos.
static func _roda(raiz: Node, pos: Vector3, de: float, ate: float, tempo: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> void:
	K.mare(raiz, pos, de, ate, tempo, alto, pal, _com({"some": 0.34, "espuma": 0.8}, op))
	var r := maxf(de, ate)
	_folha(raiz, pos, r, alto * 1.35, pal, _com({"corre": Vector2(de, ate) / r, "pe": 0.97, "cintura": 1.0, "boca": 1.0, "labio": alto * (0.7 if ate > de else -0.7), "rasga": 0.95,
			"fios": roundf(maxf(3.0, r * 1.6)), "tempo": tempo, "some": 0.34, "sobe": tempo * 0.4}, op))


## Folha de água torneada: sobe num arranco, se rasga em fios de cima para baixo e desaba tombando para fora. op: "tempo" (s de pé,
## 0,28), "some" (0,36), "sobe" (0,13), "pe", "cintura" e "boca" (vezes o raio embaixo, no meio e no alto; 1,45, 0,75 e 1,2),
## "labio" (m que a beira tomba), "rasga" (0–1: quanto dela já nasce em fios), "fios" (repetições do desenho na volta), "corre"
## (Vector2: vezes o raio no começo e no fim), "atraso".
static func _folha(raiz: Node, pos: Vector3, raio: float, alto: float, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	if not C.ok(raiz):
		return null
	if _agua_em_pe == null:
		_agua_em_pe = Shader.new()
		_agua_em_pe.code = AGUA_EM_PE
	var m := M._mat("vaga", pal, op)
	m.shader = _agua_em_pe
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	for c in [["cor_luz", "energia"], ["cor_miolo", "nucleo"], ["cor_borda", "borda"]]:
		m.set_shader_parameter(c[0], pal[c[1]])
	m.set_shader_parameter("raio", raio)
	m.set_shader_parameter("alto", alto)
	if op.has("corre"):
		m.set_shader_parameter("corre", op["corre"])
	for k in ["tempo", "some", "sobe", "pe", "cintura", "boca", "labio", "rasga", "fios"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	m.set_shader_parameter("dia", lerpf(0.9, 1.0, M.claridade()))
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var mi := M._peca(raiz, "AguaEmPe", M._roda(80, 16), m, pos, 0.0)
	var r := raio * 2.0 + alto + float(op.get("labio", 0.4)) * 2.0
	mi.custom_aabb = AABB(Vector3(-r, -3.0, -r), Vector3(r * 2.0, alto * 1.6 + 6.0, r * 2.0))
	mi.sorting_offset = 0.5
	M._relogio(mi, m, float(op.get("tempo", 0.28)) + float(op.get("some", 0.36)) + 0.03, op)
	return mi


static var _agua_em_pe: Shader = null
## Água em pé: a folha é lisa e funda no pé e se abre em fios brancos onde rasga. UV.x volta, UV.y pé → beira.
const AGUA_EM_PE := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"

uniform float raio = 0.6;
uniform float alto = 3.0;
uniform float pe = 1.45;
uniform float cintura = 0.75;
uniform float boca = 1.2;
uniform float labio = 0.8;
uniform float rasga = 0.5;
uniform float fios = 2.0;
uniform float sobe = 0.13;
uniform float tempo = 0.28;
uniform float some = 0.36;
uniform float semente = 0.0;
uniform float dia = 1.0;
uniform vec2 corre = vec2(1.0);  // a roda que anda: vezes o raio no começo e no fim
uniform vec3 cor_miolo : source_color = vec3(0.8, 1.0, 1.0);
uniform vec3 cor_luz : source_color = vec3(0.05, 0.4, 0.5);
uniform vec3 cor_borda : source_color = vec3(0.01, 0.1, 0.15);

varying float v_cai;
varying float v_gomo;

vec3 lugar(float u, float v) {
	// cada gomo tem a sua altura e a sua hora
	float g = textureLod(ruidos, vec2(u * 1.0 + semente, semente * 3.0), 4.0).b * 0.55 + textureLod(ruidos, vec2(u * 3.0 + semente * 2.0, 0.4), 3.5).b * 0.45;
	g = clamp((g - 0.5) * 2.6 + 0.5, 0.0, 1.0);
	float ti = max(0.0, t - 0.035 * (1.0 - g));
	float s = sai(ti / sobe);
	float q = clamp((ti - tempo) / some, 0.0, 1.0);
	float h = alto * mix(0.62, 1.12, g) * s;
	float y = h * (1.0 - pow(1.0 - v, 1.35)) * (1.0 - 0.45 * q * q) - h * 0.75 * v * v * q * q;
	float anda = clamp(t / tempo, 0.0, 1.0);
	float r = raio * mix(corre.x, corre.y, 1.0 - (1.0 - anda) * (1.0 - anda)) * (mix(pe, cintura, smoothstep(0.0, 0.32, v)) + (boca - cintura) * v * v);
	r += labio * pow(v, 2.6) * (0.35 + 0.5 * g) * (s * 0.55 + 1.7 * q);
	r *= mix(0.6, 1.0, s) + 0.25 * q;
	float a = u * 6.28318;
	return vec3(sin(a) * r, max(y, 0.02), cos(a) * r);
}

void vertex() {
	vec3 p = lugar(UV.x, UV.y);
	vec3 du = lugar(UV.x + 0.012, UV.y) - lugar(UV.x - 0.012, UV.y);
	vec3 dv = lugar(UV.x, min(UV.y + 0.05, 1.0)) - lugar(UV.x, max(UV.y - 0.05, 0.0));
	NORMAL = normalize(cross(du, dv) + vec3(0.0, 1e-4, 0.0));
	vec3 no = MODEL_MATRIX[3].xyz;
	p.y += chao_em((MODEL_MATRIX * vec4(p, 1.0)).xz, no.y) - no.y;
	VERTEX = p;
	v_cai = clamp((t - tempo) / some, 0.0, 1.0);
}

void fragment() {
	float v = UV.y;
	float escorre = v * 0.55 - t * mix(1.5, 0.5, v_cai);
	float fino = texture(ruidos, vec2(UV.x * fios * 2.0 + semente, escorre * 0.7)).r;
	float largo = texture(ruidos, vec2(UV.x * fios + semente * 2.0, escorre * 0.5)).g;
	float bolo = texture(ruidos, vec2(UV.x * fios + semente * 5.0, escorre * 1.1)).b;
	float miudo = texture(ruidos, vec2(UV.x * fios * 3.0 + semente, v * alto * 0.7 - t * 1.6)).b;
	float renda = texture(ruidos, vec2(UV.x * fios * 6.0 + semente * 4.0, v * alto * 1.3 - t * 1.9)).b;
	// no pé ela é inteira e riscada; no alto se quebra em pingos
	float alta = smoothstep(0.35, 0.9, v + v_cai * 0.4);
	float massa = largo * mix(0.38, 0.22, alta) + bolo * 0.32 + fino * mix(0.2, 0.08, alta) + miudo * mix(0.1, 0.38, alta);
	massa = clamp((massa - 0.5) * 1.7 + 0.5, 0.0, 1.0);
	// a folha se rasga do alto para o pé; no fim, inteira
	float corte = smoothstep(1.0 - rasga * 1.15, 1.04, v) * 0.86 + v_cai * mix(0.55, 1.05, v);
	float falta = massa - corte;
	float vivo = smoothstep(-0.03, 0.05, falta);
	// luz do alto à esquerda, com o relevo dos fios
	vec3 n = normalize(NORMAL);
	n = dot(n, VIEW) < 0.0 ? -n : n;
	vec3 nm = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz + vec3(largo - 0.5, 0.0, bolo - 0.5) * 1.2);
	float luz = clamp(dot(nm, normalize(vec3(-0.5, 0.75, -0.25))) * 0.5 + 0.42, 0.0, 1.0);
	float raso = 1.0 - abs(dot(n, VIEW));
	vec3 cor = mix(cor_borda, cor_luz, clamp(luz * 0.75 + (fino - 0.5) * 0.7 + (largo - 0.5) * 0.5 + 0.12, 0.0, 1.0));
	cor = mix(cor, mix(cor_luz, cor_miolo, 0.35), smoothstep(0.62, 0.9, luz * 0.7 + fino * 0.45) * 0.6);
	cor = mix(cor, mix(cor_luz, cor_miolo, 0.3), pow(raso, 3.0) * 0.5);
	// espuma: na beira de cada rasgo e solta no alto
	float beira = 1.0 - smoothstep(0.0, mix(0.14, 0.26, alta), falta);
	float espuma = beira * smoothstep(0.2, 0.7, v + v_cai * 0.35) * smoothstep(0.32, 0.62, renda + 0.08);
	espuma = max(espuma, smoothstep(0.6, 0.78, bolo * 0.4 + renda * 0.6) * smoothstep(0.3, 0.85, v) * 0.75);
	espuma = max(espuma, (1.0 - smoothstep(0.0, 0.1, v)) * smoothstep(0.42, 0.66, renda) * 0.7);
	cor = mix(cor, mix(mix(cor_luz, cor_miolo, 0.45), cor_miolo, smoothstep(0.35, 0.7, renda)) * mix(0.72, 1.0, luz), espuma);
	float a = vivo * mix(0.9, 1.0, espuma) * smoothstep(0.0, 0.05, v + 0.02);
	ALBEDO = cor * a * dia;
	ALPHA = a;
}
"""


## Uma malha de água (`_caracol`) com o desenho da onda de vfx_cortes.vaga: sobe, espuma na crista e desaba em
## rasgos. op: "tempo" (s de pé, 0,3), "some" (0,3), "nasce" e "abre" (quantas vezes o raio da malha no começo e no fim; 1 e 1),
## "gira" (rad que ela roda enquanto dura), "giro", "metros" (ao longo dela), "espuma", "corpo", "atraso".
static func _agua(raiz: Node, malha: Mesh, pos: Vector3, alto: float, raio: float, pal: Dictionary, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	var tempo := float(op.get("tempo", 0.3))
	var some := float(op.get("some", 0.3))
	var m := M._mat("vaga", pal, op)
	m.set_shader_parameter("altura", alto)
	m.set_shader_parameter("tempo", tempo)
	m.set_shader_parameter("some", some)
	for k in ["metros", "espuma", "corpo"]:
		if op.has(k):
			m.set_shader_parameter(k, float(op[k]))
	m.set_shader_parameter("semente", randf())
	var nasce := float(op.get("nasce", 1.0))
	var abre := float(op.get("abre", 1.0))
	m.set_shader_parameter("roda", Vector2(nasce, abre))
	m.set_shader_parameter("segue", 1.0 if M._segue(raiz, pos) else 0.0)
	var giro := float(op.get("giro", 0.0))
	var mi := M._peca(raiz, "AguaFunda", malha, m, pos, giro)
	var r := raio * maxf(nasce, abre) + alto * 2.0
	mi.custom_aabb = AABB(Vector3(-r, -4.0, -r), Vector3(r * 2.0, 8.0 + alto * 1.4, r * 2.0))
	mi.sorting_offset = float(op.get("ordem", 0.4))
	if op.has("gira"):
		var tw := mi.create_tween()
		tw.tween_interval(maxf(0.001, float(op.get("atraso", 0.0))))
		tw.tween_property(mi, "rotation:y", giro + float(op["gira"]), tempo + some).from(giro)
	M._relogio(mi, m, tempo + some + 0.05, op)
	return mi


static var _malhas := {}
## Corte da onda, do pé de trás ao pé da frente: [lugar no desenho (0,55 = crista), altura, avanço em alturas].
const CORTE := [[0.0, 0.0, -1.5], [0.17, 0.2, -0.95], [0.34, 0.62, -0.42], [0.46, 0.93, -0.05], [0.55, 1.0, 0.2], [0.64, 0.86, 0.46], [0.72, 0.6, 0.42], [0.85, 0.25, 0.22], [1.0, 0.0, 0.2]]


## O corte da onda corrido num arco de raio que muda, com a altura que muda no caminho.
static func _caracol(de: float, ate: float, r0: float, r1: float, alto: Vector2) -> Mesh:
	var chave := "%.2f|%.2f|%.2f|%.2f|%.2f|%.2f" % [de, ate, r0, r1, alto.x, alto.y]
	if not _malhas.has(chave):
		var n := clampi(int(absf(ate - de) * 14.0), 14, 96)
		_malhas[chave] = _varre(n, CORTE.size(), func(i: int, c: int) -> Array:
			var k := float(i) / n
			var a := lerpf(de, ate, k)
			var h := lerpf(alto.x, alto.y, k) * smoothstep(0.0, 0.16, k) * smoothstep(1.0, 0.84, k)
			var r := lerpf(r0, r1, k)
			return [Vector3(sin(a), 0, cos(a)) * r, CORTE[c][0], CORTE[c][1] * h, CORTE[c][2] / r * h])
	return _malhas[chave]


## Malha de `n` gomos × `q` pontos do corte; `ponto(i, c)` devolve [lugar, V do desenho, altura, avanço], os canais que o
## vaga.gdshader lê.
static func _varre(n: int, q: int, ponto: Callable) -> Mesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in n + 1:
		for c in q:
			var p: Array = ponto.call(i, c)
			v.append(p[0])
			uv.append(Vector2(float(i) / n, p[1]))
			uv2.append(Vector2(p[2], p[3]))
	for i in n:
		for c in q - 1:
			var a := i * q + c
			ix.append_array([a, a + 1, a + q, a + 1, a + q + 1, a + q])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Chão molhado que fica um instante e seca.
static func _molha(raiz: Node, pos: Vector3, raio: float, vida: float, pal: Dictionary, op: Dictionary = {}) -> void:
	var no := E.poca(raiz, pos, raio, "agua", _com({"nasce": 0.14, "vida": vida, "some": 0.7, "forca": 0.8}, op))
	_tinge(no, pal)
	if no is GeometryInstance3D and op.has("ordem"):
		(no as GeometryInstance3D).sorting_offset = op["ordem"]


## O chão que a âncora quebra é o do lugar, molhado.
static func _quebra(raiz: Node, pos: Vector3, raio: float, pal: Dictionary) -> void:
	var chao := M.cor_chao(raiz, pos)
	M.lajes(raiz, pos, raio, _com(pal, {"materia": "pedra", "materia_a": chao.darkened(0.88), "materia_b": chao.darkened(0.5).lerp(pal["borda"], 0.4)}), {"brilho": 0.0, "vida": 1.1})


## As peças do vfx_elementos vêm no azul da água comum: aqui ficam na cor do fundo.
static func _tinge(no: Node, pal: Dictionary) -> void:
	if no != null:
		for c in [["cor_luz", "energia"], ["cor_borda", "borda"], ["cor_miolo", "nucleo"]]:
			M.param(no, c[0], pal[c[1]])


static func _pingos(raiz: Node, pos: Vector3, pal: Dictionary, qtd: int, rumo: Vector3, raio: float = 0.4, op: Dictionary = {}) -> void:
	M.estilhacos(raiz, pos, raio, pal, _com({"forma": "gota", "qtd": qtd, "tam": 0.11, "vel": 4.4, "dir": rumo, "vida": 0.9, "chao": pos.y - 1.0}, op))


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
	# a faixa que ela fere fica molhada enquanto ela passa
	_tinge(E.faixa(e.main, a.de + a.rumo * 0.8, a.no_chao(a.de + a.rumo * a.alcance), 1.15, "agua", {"nasce": a.vai, "vida": a.dur, "some": 0.7, "forca": 0.8}), e.pal)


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
		return Vector3(v.x, float(_terreno.altura(v)) if _terreno != null else de.y, v.z)

	func _mao() -> Vector3:
		if p != null and is_instance_valid(p) and p.is_inside_tree() and p.corpo != null and p.corpo.punho != null:
			return p.corpo.punho.global_position
		return de + Vector3(0, 1.15, 0) + rumo * 0.4

	func _process(delta: float) -> void:
		_t += delta
		if _t >= dur:
			_eu._pingos(main, _mao(), pal, 7, -rumo * 0.5, 0.3)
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
				_eu._crava(main, fim, rumo, pal, dur - vai, de)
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
	var chave := "proa|%.2f|%.2f|%.2f" % [longe, largo, alto]
	if not _malhas.has(chave):
		var n := 56
		_malhas[chave] = _varre(n, CORTE.size(), func(i: int, c: int) -> Array:
			var k := 2.0 * i / n - 1.0
			var s := absf(k)
			# o centro da malha fica no meio do U: assim a frente tomba para a frente e os lados para fora
			var lugar := Vector3(signf(k) * largo * pow(s, 0.62), 0, longe * (0.42 - pow(s, 1.7)))
			var h := lerpf(0.72, 1.0, smoothstep(0.0, 0.2, s)) * smoothstep(1.0, 0.3, s)
			return [lugar, CORTE[c][0], CORTE[c][1] * h, CORTE[c][2] * h / maxf(0.5, lugar.length())])
	return _agua(raiz, _malhas[chave], pos, alto, longe, pal, {"giro": atan2(rumo.x, rumo.z), "metros": longe * 2.1, "nasce": 0.3, "abre": 1.0, "tempo": tempo, "some": 0.34})


## Fim do arremesso: a âncora crava, a água estoura, e o rastro volta puxando para quem segura a corrente.
static func _crava(raiz: Node, fim: Vector3, rumo: Vector3, pal: Dictionary, volta: float, de: Vector3) -> void:
	_coroa(raiz, fim, 1.0, 1.8, pal)
	_pingos(raiz, fim, pal, 16, rumo * 0.3, 0.8, {"chao": fim.y, "vel": 5.8})
	_quebra(raiz, fim, 1.1, pal)
	var lado := CIMA.cross(rumo)
	var fios: Array = []
	for i in 5:
		var l := (i - 2) / 2.0 + randf_range(-0.2, 0.2)
		var sai := randf() * 0.3
		var chega := randf_range(0.8, 1.0)
		var fio: Array = []
		for j in 13:
			var k := lerpf(sai, chega, j / 12.0)
			fio.append(fim.lerp(de + rumo * 1.1, k) - fim + lado * (l * lerpf(1.35, 0.25, k * k) + 0.14 * sin(k * 13.0 + i * 2.1)) + CIMA * (0.12 + 0.1 * sin(k * 9.0 + i)))
		fios.append(fio)
	K.linhas(raiz, fim, fios, _com(pal, {"nucleo": pal["energia"].lerp(pal["nucleo"], 0.45)}), {"largo": 0.075, "risca": volta, "segura": 0.0, "some": 0.2, "rabo": 0.5, "atraso": 0.06, "ondula": 0.2, "intervalo": 0.045, "brilho": 0.4})


# ---------------------------------------------------------------- Maré Funda

## O mar abre embaixo da âncora: o chão vira redemoinho, braços de água correm em caracol para o meio, um atrás do outro, e no
## fim o vagalhão fecha de uma vez (quem o quebra é _mare_quebra).
static func _mare_funda(e) -> void:
	var main: Node = e.main
	var pos: Vector3 = e.pos
	var pal: Dictionary = e.pal
	var r: float = e.raio
	var dur := maxf(1.0, e.dur)
	# mais claro no fundo e menos aceso em cima: água funda, sem faixa chapada nem buraco preto
	var fundo := _com(pal, {"energia": Color(0.03, 0.34, 0.38), "borda": Color(0.012, 0.21, 0.25), "nucleo": pal["energia"].lerp(pal["nucleo"], 0.45)})
	K.redemoinho(main, pos, r, fundo, {"abre": 0.35, "segura": dur - 0.35, "some": 0.45, "voltas": 0.7, "bracos": 4.0, "torce": 1.5, "corpo": 0.9})
	# no olho, água parada em vez de breu: é onde ele está de pé
	_molha(main, pos, r * 0.36, dur + 0.12, pal, {"nasce": 0.35, "some": 0.4, "forca": 1.0, "ordem": -1.3})
	_coroa(main, pos, 1.7, 1.2, pal, {"tempo": 0.22})
	var n := 5
	for i in n:
		var quando := 0.05 + (dur - 0.95) * i / (n - 1)
		for j in 2:
			var a := TAU * (0.31 * i + 0.5 * j)
			_parede(main, pos, Vector3(sin(a), 0, cos(a)), 0.0, 2.3, 0.62, 1.0, Vector2(0.55, 1.0), pal,
					{"tempo": 0.62, "some": 0.36, "nasce": r * 0.98, "abre": r * 0.42, "gira": 2.6, "atraso": quando + 0.1 * j, "metros": r * 1.9})
	K.gotas(main, pos, r * 0.85, 2.6, pal, {"qtd": 44, "dura": dur, "queda": 0.55, "comprida": 0.4, "largo": 0.045, "sobe": true})
	# o vagalhão que fecha chega ao meio na hora em que a onda quebra
	K.mare(main, pos, r * 1.02, 2.3, 0.4, 2.1, pal, {"atraso": maxf(0.1, dur - 0.38), "some": 0.16})


## A onda quebra: tudo o que fechou no meio sobe em coroa em volta de quem segurou a âncora e desaba até a beira.
static func _mare_quebra(e) -> void:
	var main: Node = e.main
	var pos: Vector3 = e.pos
	var pal: Dictionary = e.pal
	var r: float = e.raio
	_coroa(main, pos, 2.3, 3.4, pal, {"tempo": 0.24, "some": 0.46, "fios": 6.0})
	_coroa(main, pos, 1.6, 2.4, pal, {"tempo": 0.2, "some": 0.4, "atraso": 0.05, "fios": 4.0})
	K.mare(main, pos, 2.2, r, 0.5, 1.3, pal, {"atraso": 0.14, "some": 0.4})
	_molha(main, pos, r * 0.95, 1.3, pal, {"nasce": 0.3})
	_pingos(main, pos, pal, 34, Vector3.ZERO, 2.6, {"chao": pos.y, "vel": 9.0, "tam": 0.17, "vida": 1.3})
	M.poeira(main, pos, r * 0.55, pal, {"qtd": 18, "cor": ESPUMA, "alfa": 0.4, "tam": 1.3, "anda": 3.2, "sobe": 1.0, "atraso": 0.16})


## Espuma: verde-água clara, para não virar algodão no sol.
const ESPUMA := Color(0.6, 0.78, 0.78)


# ---------------------------------------------------------------- passiva

## Peso da Maré: um anel baixo de água que corre de fora para dentro até os pés de quem bateu.
static func _peso_mare(e) -> void:
	K.mare(e.main, e.pos, e.raio, 0.9, 0.34, 0.62, e.pal, {"some": 0.22})
	K.aro(e.main, Transform3D(Basis.IDENTITY, e.pos + CIMA * 0.08), e.raio * 1.02, 1.0, e.pal, {"pontas": "onda", "fundo": 0.6, "largura": 1.3, "some": 0.42, "corpo": 0.9, "brilho": 0.4})


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
