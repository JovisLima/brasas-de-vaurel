## Presas do Eco (raio, lendária): uma lâmina curta e curva em cada mão. O que é só delas é o ECO: todo corte se repete um
## instante depois, mais fino e mais fundo na cor, e nas habilidades quem repete é a silhueta do próprio jogador.
## A mão direita usa "m"/"a"/"r"; a esquerda usa "b"/"br" e, aqui, "me": a mão esquerda vista do peito, igual ao "m" da
## direita (movimentos() troca pelo "e" da coreografia). O que cada função recebe está em fichas.gd.
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Coreografia = preload("res://scripts/coreografia.gd")
const Util = preload("res://scripts/util.gd")

const CIMA := Vector3.UP
## De que altura o raio cai (m): perto da altura da câmera, para a ponta de cima nunca aparecer na tela.
const ALTO := 14.0
## Em quantos lances ele cai: numa reta só, a quebra fica tão aberta que ele parece um tubo.
const LANCES := 5
## Azul-elétrico com violeta fundo; o branco azulado fica só no miolo do raio.
const RAIO := {"nucleo": Color(0.84, 0.93, 1.0), "energia": Color(0.14, 0.4, 1.0), "borda": Color(0.13, 0.03, 0.4), "fumaca": Color(0.2, 0.18, 0.34),
	"acento": Color(0.5, 0.28, 1.0), "queimado": Color(0.04, 0.03, 0.09), "materia": "raio"}
## O eco: o mesmo golpe, um instante atrasado, no violeta.
const ECO := {"nucleo": Color(0.5, 0.66, 1.0), "energia": Color(0.32, 0.2, 1.0), "borda": Color(0.09, 0.015, 0.3), "fumaca": Color(0.16, 0.13, 0.3),
	"acento": Color(0.14, 0.4, 1.0), "queimado": Color(0.04, 0.03, 0.09), "materia": "raio"}
## A beira do chão queimado: violeta escuro no lugar do preto, que parecia fuligem.
const ROXO := Color(0.4, 0.14, 1.0)
## "grosso": a meia-lua vai do fim do alcance até a ponta da lâmina (1,4 m do peito); mais fina, ela ficava solta no ar.
const VISUAL := {"pal": RAIO, "corte": {"pontas": "lasca", "dentes": 1.3, "inclina": 0.35, "grosso": 0.9, "fundo": 0.85, "dupla": 1.5, "corpo": 0.8, "brilho": 1.2,
	"cor_borda": Color(0.3, 0.1, 0.9), "corre": 2.6, "estica": 1.9, "some": 0.22, "riscos": Vector2(2.4, 0.09), "cresce": 0.12},
	"chao": {"tinge": 0.14, "brilho": 0.08, "escurece": 0.2, "dura": 0.18}}
## A meia-lua do eco: um fio.
const FINA := {"pontas": "agulha", "dentes": 0.5, "inclina": 0.1, "grosso": 0.26, "fundo": 0.35, "dupla": 0.0, "corpo": 1.0, "brilho": 0.7, "estica": 1.9, "some": 0.2,
	"segura": 0.05, "cresce": 0.2}
## O chão aceso onde o raio bate. O escuro dura mais que a luz: forte, sobrava no gramado como mancha cinza.
const CHAO := {"tinge": 0.8, "brilho": 0.6, "escurece": 0.4, "cor_borda": ROXO}


## O mergulho fura, não varre: as presas de luz dele saem em _mergulho.
const SEM_CORTE := ["presas_mergulho", "presas_mergulho_forte"]


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda de assassino: corpo baixo, um pé na frente, a esquerda alta cruzando o peito e a direita baixa pronta
	var gp := _com(g["g1"], {"q": [0.0, -0.16, 0.0], "qg": -16.0, "qi": 6.0, "tg": -22.0, "ti": 16.0, "ci": -6.0, "m": [-50.0, -30.0, 0.44], "a": [-24.0, 14.0],
		"me": [4.0, -16.0, 0.42], "b": [-26.0, 50.0], "br": 0.0, "pe": [0.05, 0.2, 0.0, 4.0], "pd": [-0.07, -0.2, 0.05, -38.0]})
	# onde os pés caem quando ele volta à guarda trocando a perna da frente
	var volta_pes := {"salto": 0.0, "pe": [0.0, 0.32, 0.0, 6.0], "pd": [-0.05, -0.13, 0.0, -28.0]}
	# direita em diagonal descendo: o pé direito passa à frente e a lâmina cai do ombro até o quadril do outro lado
	# (o "salto" pequeno tira os pés do chão enquanto trocam de lugar, na ida e na volta: sem ele, deslizavam)
	var fim_dir := {"q": [0.065, -0.265, 0.07], "qg": 33.0, "tg": 48.0, "ti": 26.0, "tl": 6.0, "m": [44.0, -46.0, 0.48], "a": [104.0, -36.0], "me": [98.0, -36.0, 0.5], "b": [118.0, -8.0],
		"pe": [0.07, -0.18, 0.07, 26.0], "pd": [-0.05, 0.26, 0.0, -2.0]}
	mov.call("presas_dir", {"acerto": 0.13, "prox": 0.27, "volta": 0.26, "dur": 0.5}, _esq([
		[0.0, gp],
		[0.03, {"salto": 0.04}],
		[0.065, {"q": [-0.05, -0.12, -0.05], "qg": -30.0, "tg": -56.0, "ti": 6.0, "tl": -8.0, "cg": 10.0, "m": [-108.0, 40.0, 0.5], "a": [-146.0, 60.0], "me": [2.0, -10.0, 0.42], "b": [-44.0, 44.0], "salto": 0.06,
			"pe": [0.06, 0.2, 0.0, 10.0], "pd": [-0.08, -0.02, 0.1, -20.0]}],
		[0.13, {"q": [0.03, -0.24, 0.12], "qg": 14.0, "tg": 16.0, "ti": 24.0, "tl": 2.0, "cg": 0.0, "m": [-8.0, -8.0, 0.64], "a": [10.0, -8.0], "me": [70.0, -30.0, 0.46], "b": [84.0, 16.0], "salto": 0.0,
			"pe": [0.07, -0.16, 0.05, 22.0], "pd": [-0.05, 0.28, 0.0, -4.0]}],
		[0.18, _com(fim_dir, {"q": [0.05, -0.25, 0.095], "qg": 27.0, "tg": 42.0, "m": [34.0, -40.0, 0.54], "a": [82.0, -34.0]})],
		[0.27, _com(fim_dir, {"salto": 0.0})],
		[0.36, {"salto": 0.11, "pe": [0.0, 0.32, 0.1, 6.0], "pd": [-0.05, -0.13, 0.1, -28.0]}],
		[0.46, volta_pes],
		[0.5, gp]]))
	# esquerda subindo, emendada: sai do quadril esquerdo e termina no alto do outro lado, com o outro pé na frente
	var fim_esq := {"q": [-0.055, -0.095, 0.06], "qg": -29.0, "tg": -50.0, "ti": 0.0, "tl": -8.0, "cg": 8.0, "m": [-104.0, -26.0, 0.48], "a": [-128.0, 6.0], "me": [-40.0, 46.0, 0.5], "b": [-92.0, 56.0],
		"pe": [0.05, 0.28, 0.0, 6.0], "pd": [-0.08, -0.18, 0.06, -34.0]}
	mov.call("presas_esq", {"acerto": 0.13, "prox": 0.27, "volta": 0.26, "dur": 0.5, "mao": "esq"}, _esq([
		[0.0, _com(gp, fim_dir)],
		[0.055, {"q": [0.07, -0.28, 0.0], "qg": 38.0, "tg": 56.0, "ti": 28.0, "tl": 8.0, "cg": -8.0, "m": [20.0, -44.0, 0.42], "a": [76.0, -30.0], "me": [106.0, -44.0, 0.54], "b": [150.0, -30.0], "salto": 0.03,
			"pe": [0.07, 0.04, 0.1, 16.0], "pd": [-0.06, 0.2, 0.0, 0.0]}],
		[0.09, {"salto": 0.05}],
		[0.13, {"q": [0.0, -0.18, 0.12], "salto": 0.0, "qg": -10.0, "tg": -8.0, "ti": 14.0, "tl": 0.0, "cg": 0.0, "m": [-70.0, -34.0, 0.46], "a": [-70.0, 0.0], "me": [8.0, -4.0, 0.64], "b": [-4.0, 6.0],
			"pe": [0.05, 0.3, 0.0, 4.0], "pd": [-0.07, -0.16, 0.05, -26.0]}],
		[0.18, _com(fim_esq, {"q": [-0.04, -0.12, 0.085], "qg": -23.0, "tg": -42.0, "me": [-28.0, 34.0, 0.56], "b": [-70.0, 42.0]})],
		[0.27, fim_esq],
		[0.5, gp]]))
	# tesoura: abre os braços como asas, o corpo se lança e as duas descem cruzando em X na frente
	var fim_tes := {"q": [0.0, -0.31, 0.135], "qg": 0.0, "tg": 2.0, "ti": 34.0, "ci": -8.0, "m": [24.0, -38.0, 0.48], "a": [62.0, -36.0], "me": [-22.0, -28.0, 0.5], "b": [-60.0, -30.0],
		"pe": [0.08, 0.34, 0.0, 6.0], "pd": [-0.1, -0.26, 0.1, -20.0]}
	mov.call("presas_tesoura", {"acerto": 0.17, "prox": 0.34, "volta": 0.33, "dur": 0.62, "mao": "duas", "rastro": [0.122, 0.232]}, _esq([
		[0.0, _com(gp, fim_esq)],
		[0.085, {"q": [0.0, -0.05, -0.06], "qg": -4.0, "tg": -4.0, "ti": -14.0, "tl": 0.0, "cg": 0.0, "ci": 2.0, "m": [-84.0, 44.0, 0.6], "a": [-92.0, 66.0], "me": [84.0, 44.0, 0.6], "b": [92.0, 66.0],
			"pe": [0.06, 0.22, 0.12, 4.0], "pd": [-0.08, -0.2, 0.0, -30.0]}],
		[0.17, {"q": [0.0, -0.26, 0.16], "qi": 10.0, "tg": 0.0, "ti": 28.0, "m": [-14.0, -2.0, 0.64], "a": [4.0, 6.0], "me": [14.0, 8.0, 0.64], "b": [-4.0, 12.0],
			"pe": [0.08, 0.38, 0.0, 6.0], "pd": [-0.1, -0.28, 0.1, -20.0]}],
		[0.22, _com(fim_tes, {"q": [0.0, -0.285, 0.155], "m": [16.0, -28.0, 0.56], "a": [44.0, -34.0], "me": [-14.0, -18.0, 0.58], "b": [-42.0, -28.0]})],
		[0.34, fim_tes],
		[0.62, gp]]))
	# giro: encolhe com os braços cruzados e dá a volta inteira baixo, as duas lâminas abertas uma de cada lado; no acerto a
	# esquerda cruza a frente e a direita as costas (o "rastro" é só esse trecho: duas meias-luas, e não um anel fechado)
	# (o "r" vira a direita: o braço abre para um lado e o corpo roda para o outro, e sem ele a lâmina iria de costas)
	mov.call("presas_giro", {"acerto": 0.19, "prox": 0.48, "volta": 0.46, "dur": 0.86, "mao": "duas", "rastro": [0.152, 0.23]}, _esq([
		[0.0, _com(gp, fim_tes)],
		[0.07, {"q": [0.0, -0.3, 0.04], "qg": -22.0, "qi": 4.0, "tg": -34.0, "ti": 24.0, "ci": 0.0, "m": [6.0, -30.0, 0.42], "a": [44.0, -14.0], "r": 180.0, "me": [-26.0, -14.0, 0.44], "b": [-70.0, -6.0], "giro": 8.0, "salto": 0.0,
			"pe": [0.06, 0.16, 0.0, 0.0], "pd": [-0.1, -0.16, 0.06, -20.0]}],
		[0.13, {"giro": 115.0, "tg": -14.0, "m": [-76.0, -18.0, 0.6], "a": [-82.0, -14.0], "me": [76.0, -14.0, 0.6], "b": [80.0, -10.0], "q": [0.0, -0.36, 0.02], "salto": 0.07}],
		[0.19, {"giro": 252.0, "q": [0.0, -0.4, 0.0], "qg": 0.0, "tg": 0.0, "ti": 20.0, "tl": 0.0, "m": [-84.0, -14.0, 0.66], "a": [-84.0, -12.0], "me": [96.0, -12.0, 0.66], "b": [108.0, -10.0], "salto": 0.09,
			"pe": [0.1, 0.06, 0.0, 10.0], "pd": [-0.22, -0.04, 0.05, -30.0]}],
		[0.25, {"giro": 326.0}],
		[0.32, {"giro": 360.0, "q": [0.0, -0.34, 0.05], "qg": 14.0, "tg": 24.0, "ti": 20.0, "m": [-64.0, -20.0, 0.6], "a": [-58.0, -8.0], "me": [100.0, -16.0, 0.6], "b": [116.0, -6.0], "salto": 0.0,
			"pe": [0.1, 0.2, 0.0, 8.0], "pd": [-0.14, -0.18, 0.06, -30.0]}],
		[0.48, {"q": [0.0, -0.28, 0.05], "tg": 22.0, "m": [-62.0, -24.0, 0.54], "a": [-52.0, 2.0], "me": [92.0, -22.0, 0.54], "b": [104.0, 6.0]}],
		[0.86, _com(gp, {"giro": 360.0})]]))
	for forte in [false, true]:
		# pesado: agachado com as duas lâminas para trás como asas; pula e desce com as duas de ponta no alvo
		mov.call("presas_mergulho" + ("_forte" if forte else ""), {"acerto": 0.54 if forte else 0.51, "segura": 0.3, "prox": 0.94, "volta": 0.88, "dur": 1.4, "anda": 0.0, "crava": 0.24, "mao": "duas"}, _esq([
			[0.0, gp],
			[0.14, {"q": [0.0, -0.26, 0.0], "qg": -6.0, "qi": 12.0, "tg": -8.0, "ti": 30.0, "ci": -14.0, "m": [-84.0, -30.0, 0.5], "a": [-108.0, 6.0], "me": [84.0, -30.0, 0.5], "b": [108.0, 6.0],
				"pe": [0.1, 0.26, 0.0, 6.0], "pd": [-0.12, -0.26, 0.08, -26.0]}],
			[0.3, {"q": [0.0, -0.44, -0.04], "qg": 0.0, "qi": 22.0, "tg": 0.0, "ti": 50.0, "ci": -26.0, "m": [-122.0, 0.0, 0.6], "a": [-134.0, 34.0], "me": [122.0, 0.0, 0.6], "b": [134.0, 34.0], "salto": 0.0,
				"pe": [0.12, 0.3, 0.0, 6.0], "pd": [-0.13, -0.34, 0.12, -22.0]}],
			[0.4, {"q": [0.0, 0.08, 0.02], "qi": 0.0, "ti": 2.0, "ci": 0.0, "m": [-62.0, 58.0, 0.6], "a": [-86.0, 84.0], "me": [62.0, 58.0, 0.6], "b": [86.0, 84.0], "salto": 0.62 if forte else 0.3,
				"pe": [0.08, 0.02, 0.26, 6.0], "pd": [-0.08, -0.26, 0.32, -10.0]}],
			[0.46 if forte else 0.44, {"q": [0.0, 0.06, 0.05], "qi": 6.0, "ti": 6.0, "ci": 14.0, "m": [-22.0, 66.0, 0.58], "a": [-14.0, 70.0], "me": [22.0, 66.0, 0.58], "b": [14.0, 70.0], "salto": 0.66 if forte else 0.26}],
			[0.5 if forte else 0.475, {"m": [-37.0, 22.0, 0.62], "a": [4.0, 14.0], "me": [37.0, 22.0, 0.62], "b": [-4.0, 14.0]}],
			[0.54 if forte else 0.51, {"q": [0.0, -0.4, 0.17], "qi": 20.0, "ti": 52.0, "ci": 4.0, "m": [-13.0, -30.0, 0.6], "a": [3.0, -46.0], "me": [13.0, -30.0, 0.6], "b": [-3.0, -46.0], "salto": 0.0,
				"pe": [0.12, 0.4, 0.0, 8.0], "pd": [-0.14, -0.34, 0.14, -14.0]}],
			[0.6, {"q": [0.0, -0.46, 0.19], "ti": 58.0, "m": [-12.0, -40.0, 0.58], "a": [3.0, -54.0], "me": [12.0, -40.0, 0.58], "b": [-3.0, -54.0]}],
			[0.88, {"q": [0.0, -0.44, 0.17], "ti": 54.0, "ci": -14.0}],
			[1.4, gp]]))
	# Passo do Eco: encolhe, dispara deitado para a frente com as lâminas atrás e corta no fim da corrida (0,25 s depois)
	# (no fim a direita já volta um pouco: parada atrás do ombro, no golpe seguinte ela passava pela cabeça)
	var fim_passo := {"q": [0.04, -0.36, 0.12], "tg": 60.0, "ti": 28.0, "m": [48.0, -22.0, 0.46], "a": [100.0, 16.0], "me": [130.0, 26.0, 0.58], "b": [140.0, 64.0]}
	mov.call("passo_do_eco", {"acerto": 0.2, "prox": 0.86, "volta": 0.8, "dur": 1.3, "anda": 0.0, "rastro": [0.43, 0.56]}, _esq([
		[0.0, gp],
		[0.13, {"q": [0.0, -0.38, -0.1], "qg": -18.0, "qi": 18.0, "tg": -30.0, "ti": 40.0, "ci": -22.0, "m": [-118.0, -26.0, 0.56], "a": [-150.0, 2.0], "me": [96.0, -34.0, 0.5], "b": [160.0, 0.0],
			"pe": [0.06, 0.3, 0.0, 4.0], "pd": [-0.08, -0.3, 0.12, -20.0]}],
		[0.22, {"q": [0.0, -0.3, 0.2], "qg": -6.0, "qi": 30.0, "tg": -14.0, "ti": 58.0, "ci": -34.0, "m": [-130.0, 4.0, 0.62], "a": [-166.0, 14.0], "me": [128.0, 4.0, 0.62], "b": [166.0, 14.0],
			"pe": [0.04, 0.44, 0.1, 0.0], "pd": [-0.05, -0.5, 0.3, -8.0]}],
		[0.42, {"q": [0.0, -0.32, 0.22], "tg": -34.0, "qg": -20.0, "ti": 54.0, "m": [-126.0, -6.0, 0.62], "a": [-172.0, 6.0], "pe": [0.05, 0.1, 0.12, 0.0], "pd": [-0.05, 0.1, 0.16, -10.0]}],
		[0.5, {"q": [0.02, -0.36, 0.18], "qg": 14.0, "qi": 16.0, "tg": 16.0, "ti": 34.0, "tl": 6.0, "ci": -10.0, "m": [-8.0, -14.0, 0.66], "a": [0.0, -6.0], "me": [118.0, 6.0, 0.6], "b": [140.0, 30.0],
			"pe": [0.1, -0.3, 0.12, 30.0], "pd": [-0.08, 0.42, 0.0, -4.0]}],
		[0.57, {"q": [0.04, -0.4, 0.14], "qg": 34.0, "tg": 58.0, "tl": 10.0, "m": [58.0, -18.0, 0.52], "a": [112.0, -4.0], "me": [130.0, 24.0, 0.6], "b": [140.0, 60.0]}],
		[0.8, fim_passo],
		# em 0,86 o próximo golpe já pode sair; sem ele, volta à guarda num pulinho, trocando os pés de lugar no ar
		[0.86, _com(fim_passo, {"salto": 0.0, "pe": [0.1, -0.3, 0.12, 30.0], "pd": [-0.08, 0.42, 0.0, -4.0]})],
		[0.92, {"salto": 0.09, "pe": [0.1, -0.22, 0.13, 26.0], "pd": [-0.08, 0.34, 0.08, -8.0]}],
		[1.0, {"salto": 0.1, "pe": [0.0, 0.31, 0.08, 6.0], "pd": [-0.05, -0.12, 0.08, -28.0]}],
		[1.1, volta_pes],
		[1.3, gp]]))
	# Coro de Trovões: encolhe, cruza as lâminas por cima da cabeça, elas acendem, e abre os braços: os ecos obedecem
	mov.call("coro_de_trovoes", {"acerto": 0.62, "prox": 1.3, "volta": 1.24, "dur": 1.85, "anda": 0.0, "mao": "duas"}, _esq([
		[0.0, gp],
		# vindo de outro golpe, a direita passa por fora do peito antes de encolher
		[0.09, {"m": [-26.0, -34.0, 0.6], "a": [0.0, -36.0]}],
		[0.17, {"q": [0.0, -0.36, 0.0], "qg": 0.0, "qi": 12.0, "tg": 0.0, "ti": 34.0, "ci": 6.0, "m": [6.0, -52.0, 0.42], "a": [48.0, -30.0], "me": [-4.0, -44.0, 0.46], "b": [-48.0, -24.0],
			"pe": [0.08, 0.1, 0.0, 14.0], "pd": [-0.1, -0.1, 0.0, -22.0]}],
		[0.38, {"q": [0.0, 0.02, 0.0], "qi": -4.0, "ti": -14.0, "ci": -20.0, "m": [-14.0, 72.0, 0.5], "a": [58.0, 62.0], "me": [14.0, 74.0, 0.58], "b": [-58.0, 62.0], "pe": [0.06, 0.08, 0.08, 10.0], "pd": [-0.08, -0.08, 0.08, -16.0]}],
		[0.53, {"q": [0.0, 0.05, -0.02], "ti": -18.0, "ci": -24.0, "m": [-12.0, 76.0, 0.52], "a": [52.0, 66.0], "me": [12.0, 80.0, 0.56], "b": [-52.0, 66.0]}],
		[0.62, {"q": [0.0, -0.22, 0.05], "qi": 4.0, "ti": -6.0, "ci": -6.0, "m": [-78.0, 6.0, 0.67], "a": [-74.0, 12.0], "me": [78.0, 6.0, 0.67], "b": [74.0, 12.0],
			"pe": [0.18, 0.14, 0.0, 16.0], "pd": [-0.2, -0.14, 0.0, -24.0]}],
		[0.7, {"q": [0.0, -0.26, 0.05], "ti": -10.0, "m": [-92.0, 2.0, 0.67], "a": [-104.0, 10.0], "me": [92.0, 2.0, 0.67], "b": [104.0, 10.0]}],
		[1.24, {"q": [0.0, -0.18, 0.03], "ti": -14.0, "ci": -12.0, "m": [-90.0, 18.0, 0.66], "a": [-98.0, 34.0], "me": [90.0, 18.0, 0.66], "b": [98.0, 34.0]}],
		[1.85, gp]]))


## Troca "me" (a mão esquerda vista do meio dos ombros, no espaço do personagem, como o "m") pelo "e" da coreografia
## (vista do ombro esquerdo e girando com o tronco).
static func _esq(quadros: Array) -> Array:
	var tg := 0.0
	var r: Array = []
	for q in quadros:
		var d: Dictionary = (q[1] as Dictionary).duplicate()
		tg = float(d.get("tg", tg))
		if d.has("me"):
			var v: Vector3 = Basis(CIMA, -deg_to_rad(tg)) * (Coreografia.esfera(d["me"][0], d["me"][1]) * float(d["me"][2])) - Vector3(0.17, 0.0, 0.0)
			d["e"] = [v.x, v.y, v.z]
			d.erase("me")
		r.append([q[0], d])
	return r


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	_guarda_pose(g.p, g.nome)
	match g.nome:
		"presas_dir", "presas_esq":
			# a lâmina deixa um fio de raio no ar por onde passou, e o eco repete o corte por fora dele
			var lado := "esq" if g.nome == "presas_esq" else "dir"
			_fio_no_corte(g, lado)
			_repete(g, [lado], 0.075)
			M.faiscas(g.raiz, g.arma_no_acerto(0.0, lado)[1], 0.45, g.pal, {"qtd": 7, "dir": g.frente * 0.8 + g.lado * (0.8 if lado == "dir" else -0.8), "vida": 0.32, "largo": 0.03})
		"presas_tesoura":
			# onde as duas se cruzam o ar estala: o X fica riscado e o eco o repete mais à frente
			var meio: Vector3 = g.pe + g.frente * (g.alcance * 0.88) + CIMA * 0.85
			var l: Array = []
			for s: float in [-1.0, 1.0]:
				for v: float in [-0.62, 0.62]:
					l.append([meio, meio + (g.lado * s + CIMA * v).normalized() * 1.15 + g.frente * 0.25])
			K.raios(g.raiz, l, g.pal, {"dura": 0.2, "largo": 0.05, "torto": 0.13, "corre": 0.3})
			_repete(g, ["dir", "esq"], 0.09, 0.45)
			M.faiscas(g.raiz, meio, 0.6, g.pal, {"qtd": 12, "dir": g.frente * 1.2, "vida": 0.38, "largo": 0.035})
		"presas_giro":
			_fio_no_corte(g, "dir")
			_fio_no_corte(g, "esq")
			_repete(g, ["dir", "esq"], 0.1)
			M.poeira(g.raiz, g.pe, g.alcance * 0.55, g.pal, {"qtd": 9, "tam": 0.55, "alfa": 0.4, "anda": 1.3, "sobe": 0.4, "calor": 0.3})
			M.faiscas(g.raiz, g.pe + CIMA * 0.6, 0.9, g.pal, {"qtd": 12, "vida": 0.4, "alto": 0.2, "de": g.alcance * 0.7, "largo": 0.035})
		_:
			_mergulho(g)


## O mergulho: as duas presas de luz se fecham em volta do alvo como uma mordida, um raio cai nele e as rachaduras correm
## em estrela.
static func _mergulho(g) -> void:
	var forte: bool = g.forte()
	var o: Vector3 = g.cai(0.05, 1.35)
	var raiz: Node = g.raiz
	# cada presa sai do lado do jogador, dá a volta por fora do alvo e fecha na frente dele, com os dentes para dentro
	var boca: Vector3 = g.no_chao(g.pe + g.frente * 1.95) + CIMA * 0.12
	for s: float in [-1.0, 1.0]:
		var fora: Vector3 = (g.lado * s * cos(0.5) + CIMA * sin(0.5)).normalized()
		K.arco(raiz, Transform3D(Basis(g.frente, fora.cross(g.frente), fora), boca), 1.8 if forte else 1.6, -1.35, 1.35, g.pal,
				_com(VISUAL["corte"], {"dentes": 1.8, "grosso": 0.65, "tempo": 0.035, "segura": 0.08, "some": 0.26, "cresce": -0.45}))
	_raio_do_ceu(raiz, o, g.pal, 0.24 if forte else 0.18)
	# a estrela enche a área do golpe: no pesado as pontas da frente vão até o fim do alcance
	var fins: Array = []
	var n := 9 if forte else 8
	for i in n:
		var a := TAU * (i + 0.5) / n + randf_range(-0.1, 0.1)
		var d: Vector3 = g.frente.rotated(CIMA, a)
		var ate: float = g.alcance * randf_range(0.86, 1.0)
		if not forte and cos(a) < 0.1:
			ate = 0.95  # atrás dele o golpe não fere
			fins.append(g.no_chao(o + d * ate))
			continue
		fins.append(g.no_chao(g.pe + d * ate))
	_estrela_no_chao(g, o, fins, 0.02)
	M.lajes(raiz, o, 0.85 if forte else 0.7, g.pal, {"brilho": 0.3, "vida": 1.1, "cor_a": Color(0.03, 0.03, 0.06), "cor_b": Color(0.1, 0.1, 0.2), "cor_c": Color(0.16, 0.2, 0.42)})
	M.clarao(raiz, o, 1.25 if forte else 1.05, g.pal, _com(CHAO, {"luz": 2.6, "dura": 0.34}))
	M.estilhacos(raiz, o, 0.5, g.pal, {"qtd": 12 if forte else 9, "tam": 0.1, "vel": 4.6, "vida": 0.9})
	M.faiscas(raiz, o + CIMA * 0.15, 1.0, g.pal, {"qtd": 18, "vida": 0.5, "vel": 6.5, "largo": 0.04})
	M.poeira(raiz, o, 0.9, g.pal, {"qtd": 8, "tam": 0.6, "alfa": 0.4, "calor": 0.3})
	if forte:
		_roda_de_raios(g)


## Carregado: os raios caem um depois do outro em volta do jogador e a corrente fecha a roda entre eles.
static func _roda_de_raios(g) -> void:
	var n := 7
	var pontos: Array = []
	for i in n:
		pontos.append(g.no_chao(g.pe + g.frente.rotated(CIMA, TAU * i / n + 0.22) * g.alcance * 0.86))
	var caem: Array = []
	var liga: Array = []
	for i in n:
		var q: Vector3 = pontos[i]
		caem.append_array(_lances(q))
		liga.append([q + CIMA * 0.2, (pontos[(i + 1) % n] as Vector3) + CIMA * 0.2])
	_tronco(g.raiz, caem, g.pal, 0.13, 0.036, 0.05)
	K.raios(g.raiz, liga, ECO, {"dura": 0.36, "largo": 0.08, "torto": 0.12, "corre": 0.3, "intervalo": 0.036, "atraso": 0.09})
	var raiz: Node = g.raiz
	var pal: Dictionary = g.pal
	for i in n:
		var q: Vector3 = pontos[i]
		C.depois(raiz, 0.08 + 0.036 * i, func() -> void:
			M.clarao(raiz, q, 0.55, pal, _com(CHAO, {"luz": 0.0, "dura": 0.3, "escurece": 0.2}))
			M.faiscas(raiz, q + CIMA * 0.1, 0.5, pal, {"qtd": 3, "vida": 0.4, "largo": 0.035}))


# ---------------------------------------------------------------- peças do raio e do eco

## O raio que cai: um tronco violeta largo, o risco azul trançado nele e uns galhos no pé.
static func _raio_do_ceu(raiz: Node, o: Vector3, pal: Dictionary, largo: float, atraso: float = 0.0) -> void:
	var l := _lances(o)
	_tronco(raiz, l, pal, largo, 0.024, atraso)
	# galhos curtos e baixos, abertos em volta do pé
	var galhos: Array = []
	for i in 4:
		var de := o.lerp(l[-1][0], randf_range(0.35, 1.0))
		var a := TAU * (i + randf()) / 4.0
		galhos.append([de, de + Vector3(cos(a), randf_range(-1.1, -0.4), sin(a)) * randf_range(0.6, 1.1)])
	K.raios(raiz, galhos, pal, {"dura": 0.26, "largo": largo * 0.4, "torto": 0.14, "atraso": atraso + 0.02})


## O caminho de um raio que cai em `o`, do alto para o chão, em lances cada vez mais curtos que quebram para um lado e outro.
static func _lances(o: Vector3) -> Array:
	var r: Array = []
	var pende := Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0))
	var lado := 1.0 if randf() < 0.5 else -1.0
	var ate := o
	for i in LANCES:
		var k := (i + 1.0) / LANCES
		lado = -lado
		var de := o + CIMA * ALTO * pow(k, 1.35) + pende * k + Vector3(lado * randf_range(0.3, 0.7), 0.0, randf_range(-0.4, 0.4))
		r.push_front([de, ate])
		ate = de
	return r


## Desenha os lances: cada raio desce em `cada` segundos, e o seguinte (se houver) começa quando ele chega.
static func _tronco(raiz: Node, lances: Array, pal: Dictionary, largo: float, cada: float, atraso: float) -> void:
	var passo := cada / LANCES
	K.raios(raiz, lances, ECO, {"dura": 0.34, "largo": largo * 1.9, "torto": 0.07, "intervalo": passo, "atraso": atraso, "brilho": 0.4})
	K.raios(raiz, lances, pal, {"dura": 0.3, "largo": largo, "torto": 0.11, "intervalo": passo, "atraso": atraso, "galhos": 1})


## Rachaduras de luz que correm de `o` até cada ponto: a corrente vai na frente e a fenda fina fica acesa atrás dela.
static func _estrela_no_chao(g, o: Vector3, fins: Array, atraso: float) -> void:
	var l: Array = []
	for fim: Vector3 in fins:
		var v := fim - o
		var joelho: Vector3 = g.no_chao(o + v * 0.5 + CIMA.cross(v) * randf_range(-0.16, 0.16))
		l.append([o + CIMA * 0.12, joelho + CIMA * 0.12])
		l.append([joelho + CIMA * 0.12, fim + CIMA * 0.12])
		M.fenda(g.raiz, o, fim, clampf(v.length() * 0.16, 0.24, 0.5), g.pal, {"abre": 0.12, "vida": 1.5, "esfria": 0.6, "abertura": 0.6, "atraso": atraso, "brilho": 0.8})
	K.raios(g.raiz, l, g.pal, {"dura": 0.34, "largo": 0.09, "torto": 0.13, "corre": 0.3, "galhos": 1, "atraso": atraso})


## Fio de raio que fica no caminho que a ponta da lâmina fez, em gomos.
static func _fio_no_corte(g, lado: String, gomos: int = 6) -> void:
	var j: Array = Coreografia.janela(g.nome)
	var l: Array = []
	var antes := Vector3.INF
	for i in gomos + 1:
		var a: Array = Coreografia.arma_em(g.nome, lerpf(j[0], j[1], float(i) / gomos), g.comprimento(), lado)
		var d: Vector3 = ((a[1] as Vector3) - K.CENTRO).normalized()
		var q: Vector3 = g.base * (K.CENTRO + d * g.alcance * 0.9)
		q.y = maxf(q.y, g.pe.y + 0.15)
		if antes != Vector3.INF:
			l.append([antes, q])
		antes = q
	K.raios(g.raiz, l, g.pal, {"dura": 0.22, "largo": 0.08, "torto": 0.18, "intervalo": 0.012, "atraso": 0.02, "galhos": 1})


## O eco do golpe: a mesma meia-lua um instante depois, um fio violeta um pouco à frente da primeira.
static func _repete(g, lados: Array, atraso: float, adiante: float = 0.22) -> void:
	var raiz: Node = g.raiz
	var base: Transform3D = g.base
	base.origin += g.frente * (0.0 if g.nome == "presas_giro" else adiante) + CIMA * 0.1
	var nome: String = g.nome
	var comp: float = g.comprimento()
	var alcance: float = g.alcance
	# nasce quase inteiro (o ritmo é o de quem o desenha): crescendo, a cabeça dele aparecia cortada a prumo
	var op := _com(FINA, {"ritmo": g.ritmo() * 2.5})
	if g.nome == "presas_giro":
		op["raio"] = alcance + 0.12
	C.depois(raiz, atraso, func() -> void:
		for lado in lados:
			K.do_golpe(raiz, base, nome, comp, alcance, ECO, _com(op, {"lado": lado})))


## Meia-lua solta de um eco na frente de `onde`: `tomba` em rad (0 deitada), `sentido` 1 = da direita para a esquerda.
static func _corte_solto(raiz: Node, onde: Vector3, rumo: Vector3, raio: float, tomba: float, sentido: float, pal: Dictionary, op: Dictionary = {}) -> void:
	var t := Transform3D(K.virado(rumo) * Basis(Vector3.BACK, tomba), onde)
	K.arco(raiz, t, raio, -1.25 * sentido, 1.25 * sentido, pal, _com(_com(VISUAL["corte"], {"some": 0.24, "segura": 0.06, "tempo": 0.05}), op))


# ---------------------------------------------------------------- a silhueta do jogador

## Poses do jogador nos golpes (nome -> giros dos ossos), guardadas quando ele os faz: os ecos do Coro as repetem.
static var _poses := {}
static var _tinta: Shader

## Vulto de raio: miolo violeta, contorno azul aceso, fatias que escorregam para o lado e o corpo que se rasga ao sumir.
const VULTO := """shader_type spatial;
render_mode unshaded, blend_mix, depth_prepass_alpha, cull_back, shadows_disabled, fog_disabled;
uniform sampler2D ruidos : filter_linear_mipmap, repeat_enable;
uniform float t = 0.0;
uniform float segura = 0.1;
uniform float some = 0.3;
uniform vec3 lado = vec3(1.0, 0.0, 0.0);
uniform vec3 cor_miolo : source_color;
uniform vec3 cor_luz : source_color;
uniform vec3 cor_borda : source_color;
varying vec3 v_m;
varying float v_morre;
float acaso(float n) {
	return fract(sin(n * 91.345 + 47.853) * 43758.5453);
}
void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_m = m;
	v_morre = clamp((t - segura) / some, 0.0, 1.0);
	float vez = floor(t * 24.0);
	float fatia = floor(m.y * 6.0 + vez * 0.41);
	float pula = step(0.6 - 0.35 * v_morre, acaso(fatia * 3.1 + vez * 7.7)) * (acaso(fatia + vez * 17.0) - 0.5);
	m += lado * pula * (0.09 + 0.7 * v_morre);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float f = 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	vec4 r = texture(ruidos, vec2((v_m.x + v_m.z) * 0.5, v_m.y * 0.45 - t * 0.9));
	float luz = smoothstep(0.25, 0.85, f + 0.3 * (r.r - 0.4));
	float corte = v_morre * 1.2 - 0.12;
	float n = r.b * 0.65 + r.r * 0.35;
	float rasga = smoothstep(corte + 0.16, corte + 0.02, n) * step(0.001, v_morre);
	// a beira rasgada acende branca e morre azul: branca até o fim, sobrava um rabisco claro solto no chão
	float acesa = rasga * (1.0 - smoothstep(0.2, 0.6, v_morre));
	vec3 cor = mix(cor_borda, cor_luz, clamp(0.14 + luz + 0.5 * rasga, 0.0, 1.0));
	cor = mix(cor, cor_miolo, clamp(0.8 * smoothstep(0.88, 1.12, f + 0.2 * r.r) * (1.0 - v_morre) + acesa * 0.5, 0.0, 1.0));
	ALBEDO = cor * (1.0 + 0.45 * luz + 0.7 * acesa);
	ALPHA = step(corte, n) * (0.62 + 0.38 * luz) * (1.0 - smoothstep(0.8, 1.0, v_morre));
}"""


static func _guarda_pose(p, nome: String) -> void:
	var pose := _pose_de(p)
	if not pose.is_empty():
		_poses[nome] = pose


## A pose que está na tela, já com o golpe (suaviza_corpo.gd guarda a de cada quadro).
static func _pose_de(p) -> Dictionary:
	if p == null or p.corpo == null or p.corpo.suaviza == null or p.corpo.suaviza._saida.is_empty():
		return {}
	return {"giros": p.corpo.suaviza._saida.duplicate(), "quadril": p.corpo.suaviza._saida_quadril,
		"dir": (p.corpo.punho as Node3D).basis if p.corpo.punho != null else Basis.IDENTITY,
		"esq": (p.corpo.punho_esq as Node3D).basis if p.corpo.punho_esq != null else Basis.IDENTITY}


## O jogador das Presas mais perto de `pos` (quem fez a habilidade), ou null.
static func _dono(main, pos: Vector3):
	var melhor = null
	var ate := 14.0
	for q in main.get_tree().get_nodes_in_group("players"):
		var d: float = (q.global_position - pos).length()
		if d < ate and String(q.get("weapon_id")) == "presas_eco" and q.get("corpo") != null:
			ate = d
			melhor = q
	return melhor


static func _id(p) -> int:
	return (p as Object).get_instance_id() if p != null else 0


## Um eco parado em `onde`, virado para `rumo`: cópia do corpo e das duas lâminas na `pose`, sem animação nem sombra (a
## malha é a mesma do jogador, então custa só o desenho). `quem`: id do jogador, que pode ter saído. op: "segura", "some" (s).
static func _vulto(main, quem: int, pose: Dictionary, onde: Vector3, rumo: Vector3, pal: Dictionary, op: Dictionary = {}) -> Node3D:
	var p = instance_from_id(quem) if is_instance_id_valid(quem) else null
	if p == null or not p.is_inside_tree() or not C.ok(main) or p.get("modelo") == null or p.corpo == null:
		return null
	var sk: Skeleton3D = p.corpo._sk
	if pose.is_empty() or (pose["giros"] as Array).size() != sk.get_bone_count():
		pose = _pose_de(p)
		if pose.is_empty() or (pose["giros"] as Array).size() != sk.get_bone_count():
			return null
	if _tinta == null:
		_tinta = Shader.new()
		_tinta.code = VULTO
	var m := ShaderMaterial.new()
	m.shader = _tinta
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("cor_luz", pal["energia"])
	m.set_shader_parameter("cor_miolo", pal["nucleo"])
	m.set_shader_parameter("cor_borda", pal["borda"])
	m.set_shader_parameter("lado", CIMA.cross(rumo).normalized())
	var segura := float(op.get("segura", 0.08))
	var some := float(op.get("some", 0.3))
	m.set_shader_parameter("segura", segura)
	m.set_shader_parameter("some", some)
	m.set_shader_parameter("t", 0.0)
	var no := Node3D.new()
	no.name = "Vulto"
	main.add_child(no)
	no.global_transform = Transform3D(K.virado(rumo), onde)
	var corpo: Node3D = p.modelo
	var frente := Transform3D(corpo.global_basis.orthonormalized(), p.global_position)
	var esq := Skeleton3D.new()
	no.add_child(esq)
	esq.transform = frente.affine_inverse() * sk.global_transform
	var hip: int = p.corpo._o["Hips"]
	for i in sk.get_bone_count():
		esq.add_bone(sk.get_bone_name(i))
		esq.set_bone_parent(i, sk.get_bone_parent(i))
		esq.set_bone_rest(i, sk.get_bone_rest(i))
		esq.set_bone_pose_position(i, pose["quadril"] if i == hip else sk.get_bone_pose_position(i))
		esq.set_bone_pose_rotation(i, pose["giros"][i])
		esq.set_bone_pose_scale(i, sk.get_bone_pose_scale(i))
	var presos := {}
	for x in corpo.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		# a capa tem malha que muda sozinha; o que está escondido ou já é efeito não se copia
		if mi.mesh == null or mi.get_script() != null or not mi.is_visible_in_tree() or K._de_efeito(mi):
			continue
		var copia := MeshInstance3D.new()
		copia.mesh = mi.mesh
		copia.material_override = m
		copia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.skin != null and mi.get_node_or_null(mi.skeleton) == sk:
			copia.skin = mi.skin
			esq.add_child(copia)
			copia.skeleton = NodePath("..")
			copia.transform = sk.global_transform.affine_inverse() * mi.global_transform
			continue
		# preso num osso (cabelo, lâminas): segue o mesmo osso da cópia
		var t := mi.transform
		var acima := mi.get_parent()
		while acima != null and acima != corpo and not acima is BoneAttachment3D:
			if acima is Node3D:
				var ta := (acima as Node3D).transform
				if acima == p.corpo.punho:
					ta.basis = pose["dir"]
				elif acima == p.corpo.punho_esq:
					ta.basis = pose["esq"]
				t = ta * t
			acima = acima.get_parent()
		if not acima is BoneAttachment3D:
			copia.free()
			continue
		var osso := String((acima as BoneAttachment3D).bone_name)
		if not presos.has(osso):
			var b := BoneAttachment3D.new()
			esq.add_child(b)
			b.bone_name = osso
			presos[osso] = b
		(presos[osso] as Node).add_child(copia)
		copia.transform = t
	M._relogio(no, m, segura + some + 0.02, op)
	return no


# ---------------------------------------------------------------- passiva

## Eco: a descarga pula do alvo para os vizinhos e um corte pequeno se repete em cada um; sozinho, repete nele mesmo.
static func _eco(e) -> void:
	var de: Vector3 = e.pos + CIMA * 1.0
	var quem: Vector3 = e.extra[0] if e.extra.size() > 0 else e.pos - e.rumo
	var vizinhos: Array = e.extra[1] if e.extra.size() > 1 else []
	var l: Array = []
	for q: Vector3 in vizinhos:
		l.append([de, q + CIMA * 1.0])
		_corte_solto(e.main, q + CIMA * 0.95 - K._plano(q - e.pos) * 0.6, K._plano(q - e.pos), 1.05, randf_range(0.25, 0.5), 1.0 if randf() < 0.5 else -1.0, ECO, _com(FINA, {"some": 0.14, "tempo": 0.03, "atraso": 0.05}))
	if vizinhos.is_empty():
		var d := K._plano(e.pos - quem)
		_corte_solto(e.main, de - d * 0.6, d, 1.05, randf_range(-0.5, -0.25), -1.0, ECO, _com(FINA, {"some": 0.14, "tempo": 0.03, "atraso": 0.05}))
	else:
		K.raios(e.main, l, e.pal, {"dura": 0.2, "largo": 0.09, "torto": 0.14, "corre": 0.25})


# ---------------------------------------------------------------- Especial: Passo do Eco

## Um relâmpago grosso e quebrado risca o caminho junto com o jogador; ele deixa três vultos parados e o ar cortado em X.
static func _passo_eco(e) -> void:
	var p = _dono(e.main, e.pos)
	if p != null:
		_guarda_pose(p, "passo")
	var pose: Dictionary = _poses.get("passo", {})
	_risco(e, 0.16, e.pal, 0.42, 1.0)
	var fim: Vector3 = _no_chao(e, e.pos + e.rumo * e.raio)
	M.fenda(e.main, e.pos + e.rumo * 0.4, fim, 0.55, e.pal, {"abre": e.dur, "vida": 1.5, "esfria": 0.7, "abertura": 0.7, "brilho": 0.8})
	M.clarao(e.main, _no_chao(e, e.pos + e.rumo * e.raio * 0.5), 0.6, ECO, _com(CHAO, {"raio2": e.raio * 0.32, "rumo": e.rumo, "sobe": e.dur, "dura": e.dur + 0.3, "luz": 0.0, "tinge": 0.5, "escurece": 0.0}))
	var main = e.main
	var pal: Dictionary = e.pal
	var rumo: Vector3 = e.rumo
	var quem := _id(p)
	for i in C.n(3):
		# do lado de lá do ziguezague: em cima dele o raio cobria os vultos
		var k: float = [0.14, 0.46, 0.78][i]
		var q := _no_chao(e, e.pos + rumo * e.raio * k + CIMA.cross(rumo) * 0.38)
		C.depois(main, e.dur * k, func() -> void:
			_vulto(main, quem, pose, q, rumo, pal if i > 0 else ECO, {"segura": 0.12 + 0.05 * i, "some": 0.34}))
	# os cortes: dois no caminho e o X do fim
	for c: Array in [[0.3, 0.55, 1.0, 1.35], [0.62, -0.55, -1.0, 1.45], [0.93, 0.4, 1.0, 1.95], [0.93, -0.4, -1.0, 1.95]]:
		_corte_do_passo(e, c, pal, {})
	C.depois(main, e.dur, func() -> void:
		M.clarao(main, fim, 0.9, pal, _com(CHAO, {"luz": 2.4, "dura": 0.32, "escurece": 0.12}))
		M.faiscas(main, fim + CIMA * 0.9, 0.9, pal, {"qtd": 18, "dir": rumo * 1.1, "vida": 0.45, "largo": 0.04}))


## O eco refaz o caminho sozinho: um vulto corre por ele, o risco é fino e fundo e os cortes vêm do outro lado.
static func _passo_eco_volta(e) -> void:
	var rumo: Vector3 = e.rumo
	var main = e.main
	_risco(e, 0.09, ECO, 0.34, -1.0)
	var no := _vulto(main, _id(_dono(main, e.pos + rumo * e.raio)), _poses.get("passo", {}), e.pos, rumo, ECO, {"segura": e.dur, "some": 0.26})
	if no != null:
		var tw := no.create_tween()
		tw.tween_property(no, "global_position", _no_chao(e, e.pos + rumo * e.raio), e.dur)
	for c: Array in [[0.45, 0.55, -1.0, 1.3], [0.93, 0.4, -1.0, 1.75], [0.93, -0.4, 1.0, 1.75]]:
		_corte_do_passo(e, c, ECO, FINA)


## Um corte no caminho: `c` = [fração do caminho, tomba, sentido, raio]. Os dois do fim se atravessam em X.
static func _corte_do_passo(e, c: Array, pal: Dictionary, op: Dictionary) -> void:
	var rumo: Vector3 = e.rumo
	var vira := signf(c[1]) * (0.75 if float(c[0]) > 0.9 else 0.0)
	var onde: Vector3 = _no_chao(e, e.pos + rumo * (e.raio * float(c[0]) - 0.5)) + CIMA * 1.0 - CIMA.cross(rumo) * vira
	_corte_solto(e.main, onde, rumo.rotated(CIMA, vira), c[3], c[1], c[2], pal, _com(op, {"atraso": e.dur * float(c[0])}))


## Relâmpago em ziguezague de `e.pos` até o fim do caminho, no tempo de quem corre por ele. `vira`: para que lado quebra.
static func _risco(e, largo: float, pal: Dictionary, dura: float, vira: float) -> void:
	var lado := CIMA.cross(e.rumo) * vira
	var gomos := 6
	var pontos: Array = []
	for i in gomos + 1:
		var k := float(i) / gomos
		var fora := 0.0 if i == 0 or i == gomos else (0.42 if i % 2 == 0 else -0.42) * randf_range(0.7, 1.15)
		pontos.append(_no_chao(e, e.pos + e.rumo * e.raio * k) + lado * fora + CIMA * (0.45 + randf_range(-0.2, 0.2)))
	var l: Array = []
	for i in gomos:
		l.append([pontos[i], pontos[i + 1]])
	var passo: float = e.dur / gomos
	if largo > 0.12:
		K.raios(e.main, l, ECO, {"dura": dura + 0.08, "largo": largo * 1.9, "torto": 0.09, "intervalo": passo, "brilho": 0.4})
	K.raios(e.main, l, pal, {"dura": dura, "largo": largo, "torto": 0.09, "intervalo": passo, "galhos": 1})


# ---------------------------------------------------------------- Suprema: Coro de Trovões

## Seis ecos do jogador, um por batida, cada um ao lado de um inimigo: corta, e o raio cai ali. A corrente pula de um para
## o outro, e em volta uma cerca baixa de raio marca a área até o fim.
static func _coro_trovoes(e) -> void:
	var main = e.main
	var pos: Vector3 = e.pos
	var raio: float = e.raio
	var pal: Dictionary = e.pal
	var vezes := int(e.extra[0]) if e.extra.size() > 0 else 6
	var cada: float = e.dur / vezes
	var quem := _id(_dono(main, pos))
	var cerca: Array = []
	var n := 20
	for i in n:
		var a := e.rumo.rotated(CIMA, TAU * i / n) as Vector3
		var b := e.rumo.rotated(CIMA, TAU * (i + 1) / n) as Vector3
		cerca.append([_no_chao(e, pos + a * raio) + CIMA * 0.14, _no_chao(e, pos + b * raio) + CIMA * 0.14])
	K.raios(main, cerca, pal, {"dura": e.dur * 1.5, "largo": 0.1, "brilho": 0.75, "torto": 0.09, "corre": 0.08, "intervalo": 0.008})
	M.clarao(main, pos, raio * 0.52, ECO, {"luz": 0.0, "dura": e.dur, "sobe": 0.25, "tinge": 0.42, "brilho": 0.1, "escurece": 0.12, "cor_borda": ROXO})
	var gestos := ["presas_dir", "presas_esq", "presas_tesoura"].filter(func(x): return _poses.has(x))
	var antes := [pos + CIMA * 2.0]
	for i in vezes:
		var ultimo := i == vezes - 1
		var pose: Dictionary = _poses[gestos[i % gestos.size()]] if not gestos.is_empty() else {}
		var alvo := [pos]
		var de_onde := [Vector3.FORWARD]
		# o eco aparece um instante antes da batida, já com a lâmina no ar
		C.depois(main, cada * (i + 1) - 0.07, func() -> void:
			var alvos := _alvos(main, pos, raio)
			var o: Vector3 = alvos[(i * (1 if alvos.size() % 2 == 0 else 2)) % alvos.size()] if not alvos.is_empty() \
					else _no_chao(e, pos + e.rumo.rotated(CIMA, TAU * ((i * 2) % vezes) / vezes + 0.4) * raio * (0.55 if i % 2 == 0 else 0.78))
			alvo[0] = o
			var rumo: Vector3 = K._plano(o - pos).rotated(CIMA, 0.9 * (1 if i % 2 == 0 else -1) + randf_range(-0.3, 0.3))
			de_onde[0] = rumo
			_vulto(main, quem, pose, _no_chao(e, o - rumo * 1.5), rumo, pal, {"segura": 0.26, "some": 0.36}))
		C.depois(main, cada * (i + 1), func() -> void:
			var o: Vector3 = alvo[0]
			var rumo: Vector3 = de_onde[0]
			var s := 1.0 if i % 2 == 0 else -1.0
			Fx.play_em("raio_cai" if ultimo else "el_raio", o, -1.0 if ultimo else -8.0, 0.08, 1.15 if ultimo else 1.3)
			_corte_solto(main, o - rumo * 1.5 + CIMA * 1.1, rumo, 2.3, 0.45 * s, s, pal)
			_raio_do_ceu(main, o, pal, 0.26 if ultimo else 0.17)
			K.raios(main, [[antes[0], o + CIMA * 1.2]], ECO, {"dura": 0.24, "largo": 0.09, "torto": 0.13, "corre": 0.3})
			antes[0] = o + CIMA * 1.2
			M.clarao(main, o, 1.2 if ultimo else 0.85, pal, _com(CHAO, {"luz": 2.6 if i == 0 or ultimo else 0.0, "dura": 0.32}))
			M.cratera(main, o, 1.3 if ultimo else 0.95, pal, {"vida": 1.2, "abre": 0.08, "esfria": 0.5, "abertura": 0.6})
			M.faiscas(main, o + CIMA * 0.3, 0.9, pal, {"qtd": 11, "vida": 0.45, "vel": 6.0, "largo": 0.04}))


## Chão embaixo de cada inimigo na área agora (eles andam e caem enquanto o coro toca), até 8.
static func _alvos(main, pos: Vector3, raio: float) -> Array:
	var r: Array = []
	for q in Util.no_andar(pos, Util.inimigos_a_vista(main)):
		var d: Vector3 = (q.global_position - pos) * Vector3(1, 0, 1)
		if r.size() < 8 and d.length() - float(q.hit_radius) < raio and q.get("dead") != true:
			r.append(q.global_position)
	return r


static func _no_chao(e, v: Vector3) -> Vector3:
	return _hab()._chao(e, v)


## Só aqui, e não num preload: vfx_habilidades.gd já carrega as fichas.
static func _hab() -> GDScript:
	return load("res://scripts/vfx_habilidades.gd")


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
