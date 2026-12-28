## Montante da Caldeira (fogo): espadão de duas mãos com um canal de lava no meio da lâmina. O que é só dele é a LAVA: onde
## ele bate, o chão vira crosta de basalto quebrada, com a lava viva só dentro das rachaduras. O corte pinga, a queda abre um
## leque curto, o ataque pesado racha uma brecha que cospe jorros em fila e o carregado abre o leque inteiro.
## O que cada função recebe está em fichas.gd.
extends RefCounted

const G = preload("res://scripts/vfx_golpes.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")

const CIMA := Vector3.UP
## Fogo de lava: o mais quente é amarelo, nunca branco.
const MAGMA := {"nucleo": Color(1.0, 0.5, 0.12), "energia": Color(1.0, 0.36, 0.07), "borda": Color(0.42, 0.08, 0.02), "fumaca": Color(0.2, 0.16, 0.15),
	"acento": Color(1.0, 0.72, 0.25), "aviso": Color(1.0, 0.36, 0.1), "queimado": Color(0.07, 0.03, 0.02), "detrito": "brasa",
	"detrito_cor": Color(0.42, 0.24, 0.16), "materia": "magma"}
const VISUAL := {"pal": MAGMA, "materia": "magma", "corte": {"pontas": "onda", "dentes": 1.5, "grosso": 1.15, "fundo": 0.55, "corpo": 1.15, "cai": 0.45,
	"some": 0.4, "riscos": Vector2(0.8, 0.12), "lambe": 0.35, "brilho": 0.5},
	"chao": {"tinge": 0.07, "brilho": 0.1, "escurece": 0.05, "dura": 0.16}}
## Golpe que crava: o corte tem o tamanho da lâmina e acaba com ela no chão.
const DESCE := {"raio": 0.0, "cresce": 0.06, "segura": 0.02, "some": 0.2, "abre": 0.2, "cai": 0.15}
const CORTES := {"caldeira_queda": DESCE, "caldeira_brecha": DESCE, "caldeira_brecha_forte": DESCE}
## Lava que ainda escorre, nos pingos (a "magma" das peças é a crosta já fria).
const LIQUIDA := {"materia_a": Color(0.34, 0.045, 0.01), "materia_b": Color(0.95, 0.3, 0.05), "materia_c": Color(1.0, 0.72, 0.28)}
const BASALTO := {"cor_a": Color(0.06, 0.048, 0.046), "cor_b": Color(0.29, 0.237, 0.212), "cor_chao": Color(0.16, 0.122, 0.1)}


# ---------------------------------------------------------------- movimentos

static func movimentos(mov: Callable, g: Dictionary) -> void:
	# guarda: a lâmina deitada para trás por cima do ombro direito, as duas mãos no cabo comprido (é a do corpo, corpo.gd)
	var ge := _com(g["gm"], {"m": [-40.0, -30.0, 0.4], "a": [10.0, 119.0], "cabo": -0.19, "tg": -26.0, "qg": -12.0})
	# varrida larga da direita: a lâmina fica para trás e chega por último, puxando o corpo
	mov.call("caldeira_dir", {"acerto": 0.25, "prox": 0.52, "volta": 0.55, "dur": 1.1}, [
		[0.0, _com(ge, {"a": [-170.0, 61.0]})],
		[0.13, {"q": [-0.08, -0.12, -0.08], "qg": -40.0, "tg": -72.0, "ti": 8.0, "tl": -9.0, "cg": 12.0, "m": [-120.0, -10.0, 0.46], "a": [-186.0, 8.0], "pe": [0.06, 0.18, 0.04, 0.0], "pd": [-0.1, -0.2, 0.0, -50.0]}],
		[0.19, {"q": [-0.02, -0.16, 0.02], "qg": -8.0, "tg": -38.0, "ti": 14.0, "m": [-82.0, -14.0, 0.53], "a": [-128.0, 0.0]}],
		[0.25, {"q": [0.06, -0.19, 0.09], "qg": 26.0, "tg": 18.0, "ti": 18.0, "tl": 6.0, "m": [-12.0, -18.0, 0.6], "a": [-6.0, -7.0], "pe": [0.08, 0.28, 0.0, 10.0], "pd": [-0.1, -0.24, 0.05, -18.0]}],
		[0.32, {"qg": 42.0, "tg": 66.0, "ti": 16.0, "m": [34.0, -4.0, 0.52], "a": [86.0, -5.0]}],
		[0.42, {"q": [0.08, -0.16, 0.05], "qg": 48.0, "tg": 66.0, "ti": 9.0, "tl": 9.0, "cg": -10.0, "m": [65.0, -3.0, 0.43], "a": [146.0, -6.0], "pd": [-0.1, -0.22, 0.1, 6.0]}],
		[0.5, {"tg": 62.0, "m": [65.0, -1.0, 0.42], "a": [156.0, -10.0], "pe": [0.08, 0.28, 0.0, 10.0], "pd": [-0.1, -0.22, 0.06, 4.0]}],
		# volta: a lâmina sobe pela frente do corpo e só então deita no ombro (pelo caminho curto ela atravessava o peito)
		[0.61, {"qg": 30.0, "tg": 46.0, "m": [46.0, -13.0, 0.41], "a": [119.0, 31.0], "pe": [0.07, 0.22, 0.09, 10.0], "pd": [-0.1, -0.22, 0.05, -6.0]}],
		[0.71, {"qg": 13.0, "tg": 26.0, "m": [17.0, -14.0, 0.44], "a": [58.0, 72.0], "pe": [0.06, 0.13, 0.06, 9.0]}],
		[0.8, {"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.08, -0.18, 0.13, -20.0]}],
		[0.82, {"qg": 0.0, "tg": 16.0, "m": [-25.0, -21.0, 0.51], "a": [23.0, 114.0]}],
		[0.95, {"pd": [-0.06, -0.14, 0.0, -30.0]}],
		[1.1, ge]])
	# de volta, subindo: sai rente ao chão do lado esquerdo e termina por cima do ombro direito, com o pé trocado num pulinho
	mov.call("caldeira_esq", {"acerto": 0.25, "prox": 0.52, "volta": 0.55, "dur": 1.1}, [
		[0.0, _com(ge, {"qg": 44.0, "tg": 62.0, "m": [65.0, -1.0, 0.42], "a": [156.0, -10.0], "pe": [0.08, 0.26, 0.0, 12.0], "pd": [-0.1, -0.22, 0.06, 0.0]})],
		[0.12, {"q": [0.09, -0.2, -0.02], "qg": 48.0, "tg": 75.0, "ti": 18.0, "tl": 10.0, "cg": -10.0, "m": [76.0, -20.0, 0.39], "a": [154.0, -25.0], "pe": [0.1, 0.22, 0.03, 30.0], "pd": [-0.1, -0.18, 0.06, -4.0]}],
		[0.15, {"pe": [0.1, 0.15, 0.08, 30.0], "pd": [-0.1, -0.07, 0.1, -5.0]}],
		[0.19, {"qg": 10.0, "tg": 37.0, "ti": 22.0, "m": [43.0, -45.0, 0.41], "a": [77.0, -24.0], "pe": [0.1, 0.0, 0.09, 28.0], "pd": [-0.1, 0.12, 0.11, -7.0]}],
		[0.235, {"pe": [0.1, -0.12, 0.03, 26.0], "pd": [-0.1, 0.24, 0.03, -8.0]}],
		[0.25, {"q": [-0.02, -0.17, 0.09], "qg": -22.0, "tg": -17.0, "ti": 12.0, "tl": -4.0, "m": [-11.0, -29.0, 0.57], "a": [-6.0, -8.0], "pe": [0.1, -0.13, 0.0, 26.0], "pd": [-0.1, 0.25, 0.0, -8.0]}],
		[0.32, {"q": [-0.05, -0.08, 0.07], "qg": -38.0, "tg": -48.0, "ti": -2.0, "m": [-65.0, 14.0, 0.63], "a": [-64.0, 34.0]}],
		[0.42, {"q": [-0.07, -0.04, 0.02], "qg": -44.0, "tg": -63.0, "ti": -10.0, "tl": -9.0, "cg": 12.0, "m": [-53.0, 4.0, 0.51], "a": [-151.0, 50.0]}],
		[0.52, {"tg": -61.0, "m": [-53.0, 5.0, 0.49], "a": [-165.0, 54.0], "pe": [0.1, -0.13, 0.02, 26.0], "pd": [-0.1, 0.25, 0.0, -8.0]}],
		# volta: um pé de cada vez
		[0.66, {"qg": -37.0, "tg": -32.0, "ti": 0.0, "m": [-48.0, -3.0, 0.43], "a": [-172.0, 76.0], "pe": [0.1, -0.12, 0.05, 26.0], "pd": [-0.1, 0.06, 0.12, -18.0]}],
		[0.8, {"qg": -23.0, "tg": -37.0, "m": [-52.0, -9.0, 0.38], "a": [-158.0, 56.0], "pe": [0.09, 0.02, 0.17, 16.0], "pd": [-0.07, -0.14, 0.0, -29.0]}],
		[0.95, {"pe": [0.05, 0.14, 0.03, 8.0]}],
		[1.0, {"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.06, -0.14, 0.0, -30.0]}],
		[1.1, _com(ge, {"a": [-170.0, 61.0]})]])
	# a queda: os pés se juntam, a lâmina pende nas costas, o corpo salta com ela e o peso todo cai na frente
	mov.call("caldeira_queda", {"acerto": 0.38, "prox": 0.76, "volta": 0.72, "dur": 1.25, "crava": 0.12}, [
		[0.0, _com(ge, {"q": [-0.07, -0.04, 0.02], "qg": -44.0, "tg": -61.0, "ti": -10.0, "tl": -9.0, "cg": 12.0, "m": [-53.0, 5.0, 0.49], "a": [15.0, 126.0], "pe": [0.08, -0.02, 0.05, 18.0], "pd": [-0.09, 0.08, 0.04, -12.0]})],
		[0.12, {"q": [0.0, -0.2, -0.02], "qg": -23.0, "tg": -41.0, "ti": 10.0, "tl": 0.0, "cg": 0.0, "m": [-49.0, 29.0, 0.39], "a": [18.0, 147.0], "salto": 0.0, "pe": [0.08, 0.02, 0.0, 14.0], "pd": [-0.09, 0.03, 0.0, -16.0]}],
		[0.17, {"pe": [0.08, 0.03, 0.03, 12.0], "pd": [-0.09, 0.02, 0.03, -16.0]}],
		[0.25, {"q": [0.0, 0.07, -0.04], "qi": -6.0, "qg": -14.0, "tg": -23.0, "ti": -17.0, "ci": -6.0, "m": [-56.0, 59.0, 0.48], "a": [18.0, 203.0], "salto": 0.3, "pe": [0.08, 0.14, 0.24, 6.0], "pd": [-0.09, -0.08, 0.28, -16.0]}],
		[0.32, {"q": [0.0, 0.03, 0.03], "tg": -16.0, "ti": -2.0, "m": [-20.0, 47.0, 0.54], "a": [3.0, 120.0], "salto": 0.2, "pe": [0.1, 0.35, 0.13, 8.0], "pd": [-0.11, -0.26, 0.19, -18.0]}],
		[0.38, {"q": [0.0, -0.36, 0.13], "qi": 18.0, "qg": 3.0, "tg": 4.0, "ti": 50.0, "ci": 14.0, "m": [-3.0, -36.0, 0.68], "a": [0.0, -15.0], "salto": 0.0, "pe": [0.1, 0.38, 0.0, 8.0], "pd": [-0.11, -0.32, 0.1, -18.0]}],
		[0.43, {"q": [0.0, -0.43, 0.14], "tg": -2.0, "ti": 58.0, "m": [-16.0, -58.0, 0.53], "a": [0.0, -22.0]}],
		[0.72, {"q": [0.0, -0.39, 0.12], "tg": -2.0, "ti": 53.0, "ci": -4.0, "m": [-16.0, -58.0, 0.51], "a": [0.0, -21.0], "pe": [0.1, 0.38, 0.0, 8.0], "pd": [-0.11, -0.32, 0.09, -18.0]}],
		[0.86, {"pe": [0.08, 0.28, 0.1, 8.0], "pd": [-0.1, -0.3, 0.06, -22.0]}],
		[0.97, {"pe": [0.06, 0.15, 0.03, 8.0], "pd": [-0.08, -0.24, 0.12, -26.0]}],
		[1.1, {"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.06, -0.14, 0.0, -30.0]}],
		[1.25, ge]])
	for forte in [false, true]:
		# pesado: a lâmina cai para trás, arrasta o corpo e para no alto, atrás do ombro direito; desce cravando e a alavanca abre o chão
		mov.call("caldeira_brecha" + ("_forte" if forte else ""), {"acerto": 0.54, "segura": 0.34, "prox": 1.06, "volta": 1.0, "dur": 1.6, "anda": 0.0, "crava": 0.34}, [
			[0.0, ge],
			[0.1, {"q": [-0.03, -0.1, 0.02], "qg": -19.0, "tg": -35.0, "ti": 16.0, "m": [-58.0, 6.0, 0.4], "a": [17.0, 152.0], "pe": [0.07, 0.13, 0.04, 7.0], "pd": [-0.09, -0.21, 0.05, -37.0]}],
			[0.2, {"q": [-0.06, -0.18, -0.06], "qg": -26.0, "tg": -44.0, "ti": 5.0, "tl": -10.0, "m": [-80.0, -16.0, 0.46], "a": [18.0, 194.0], "pe": [0.08, 0.14, 0.0, 6.0], "pd": [-0.11, -0.27, 0.0, -42.0]}],
			[0.34, {"q": [0.0, 0.05, -0.15], "qg": -16.0, "tg": -27.0, "ti": -27.0, "tl": 0.0, "ci": -8.0, "m": [-68.0, 57.0, 0.5], "a": [6.0, 212.0], "salto": 0.0, "pe": [0.08, 0.2, 0.16, 4.0], "pd": [-0.11, -0.27, 0.0, -40.0]}],
			[0.45, {"q": [0.0, 0.04, 0.02], "tg": -11.0, "ti": -13.0, "m": [-22.0, 46.0, 0.5], "a": [0.0, 124.0], "salto": 0.46 if forte else 0.08, "pe": [0.09, 0.36, 0.17, 6.0], "pd": [-0.12, -0.28, 0.02, -34.0]}],
			[0.54, {"q": [0.0, -0.44, 0.17], "qi": 22.0, "qg": 3.0, "tg": -1.0, "ti": 56.0, "ci": 16.0, "m": [4.0, -36.0, 0.64], "a": [0.0, -30.0], "r": 0.0, "salto": 0.0, "pe": [0.11, 0.48, 0.0, 8.0], "pd": [-0.13, -0.3, 0.13, -14.0]}],
			[0.6, {"q": [0.0, -0.5, 0.18], "tg": 0.0, "ti": 62.0, "m": [-18.0, -61.0, 0.52], "a": [0.0, -38.0]}],
			[0.74, {"q": [0.02, -0.46, 0.2], "tg": 5.0, "ti": 58.0, "tl": 8.0, "m": [-6.0, -40.0, 0.5], "a": [0.0, -35.0], "r": 34.0}],
			[1.0, {"q": [0.02, -0.44, 0.17], "ti": 54.0, "tl": 6.0, "ci": -10.0, "m": [-6.0, -40.0, 0.48], "a": [0.0, -35.0], "r": 30.0, "pe": [0.11, 0.48, 0.0, 8.0], "pd": [-0.13, -0.3, 0.12, -12.0]}],
			[1.16, {"pe": [0.09, 0.36, 0.11, 8.0], "pd": [-0.12, -0.3, 0.06, -18.0]}],
			[1.28, {"pe": [0.06, 0.16, 0.05, 8.0], "pd": [-0.1, -0.24, 0.13, -24.0]}],
			[1.42, {"pe": [0.05, 0.12, 0.0, 8.0], "pd": [-0.06, -0.14, 0.0, -30.0]}],
			[1.6, ge]])


# ---------------------------------------------------------------- golpes

static func golpe(g) -> void:
	match g.nome:
		"caldeira_dir", "caldeira_esq":
			# a beira da lâmina risca um sulco aceso e a lava que ela soltou cai em volta
			var s := -1.0 if g.nome == "caldeira_dir" else 1.0
			_sob(M.sulco(g.raiz, g.pe, g.frente, g.alcance * 0.86, 0.75 * -s, 0.75 * s, 0.42, g.pal, {"abre": 0.1, "vida": 1.3, "abertura": 0.7, "brilho": 0.55}), RACHA)
			_pingos(g.raiz, g.pe + g.frente * g.alcance * 0.7 + CIMA * 1.1, g.pal, 7, g.frente + g.lado * -s * 0.8)
		"caldeira_queda":
			var o: Vector3 = g.cai(0.05)
			_crosta(g.raiz, g.pe, g.frente, o, g.pal, {"raio": g.alcance, "arco": _abertura(g), "roda": g.alcance * 1.25, "vida": 0.7, "some": 0.5, "abre": 0.12, "abertura": 0.7, "viva": 0.58})
			_crava(g, o, 0.95, 0.55, 10, 8)
			var linhas: Array = []
			for a in [-0.9, 0.0, 0.9]:
				linhas.append([o, o + g.frente.rotated(CIMA, a) * 1.3, 1, 0.04])
			_jorros(g, linhas, Vector2(0.9, 1.25), 2)
		"caldeira_brecha":
			var o: Vector3 = g.cai(0.05)
			var fim: Vector3 = g.no_chao(g.pe + g.frente * g.alcance)
			_crosta(g.raiz, g.pe + g.frente * 0.7, g.frente, o, g.pal, {"raio": g.alcance - 0.7, "largo": 1.2, "roda": 4.6, "vida": 1.05, "some": 0.7, "abre": 0.2, "abertura": 0.75, "viva": 0.58})
			_racha(g, o - g.frente * 0.8, fim + g.frente * 0.3, 1.15, 0.2, 1.7)
			_crava(g, o, 0.95, 0.9, 10, 8)
			_jorros(g, [[o, fim, 5, 0.2]], Vector2(1.2, 2.3), 3)
		_:
			var o: Vector3 = g.cai(0.05)
			var meia := _abertura(g)
			var no := _crosta(g.raiz, g.pe, g.frente, o, g.pal, {"raio": g.alcance, "arco": meia, "roda": g.alcance * 1.2, "vida": 1.15, "some": 0.75, "abre": 0.2, "abertura": 0.62})
			_crava(g, o, 1.35, 1.0, 10, 6)
			var linhas: Array = []
			for i in 5:
				var a := meia * (i - 2) * 0.44
				var fim: Vector3 = g.no_chao(g.pe + g.frente.rotated(CIMA, a) * g.alcance * 0.98)
				_racha(g, o, fim, 1.15 if i == 2 else 0.95, 0.2, 1.9)
				linhas.append([o, fim, 2, 0.2])
			_jorros(g, linhas, Vector2(1.2, 2.1), 2)
			C.depois(no, 0.08, func() -> void:
				C.luz(no, Vector3(1.0, 1.0, 0.0), g.pal["energia"], 2.6, 6.0, 0.26))


## Meia abertura (rad) do leque que a regra fere.
static func _abertura(g) -> float:
	return acos(clampf(float(G.Combos.golpe(g.nome)["arco"]), -1.0, 1.0))


## A espada crava: placas de basalto que saltam, pedaços de crosta, a lâmpada curta e um pouco de fumaça. `vida`: s das placas.
static func _crava(g, o: Vector3, raio: float, vida: float, qtd: int, faiscas: int) -> void:
	var no := M.lajes(g.raiz, o, raio, g.pal, _com(BASALTO, {"ergue": raio * 0.26, "inclina": 0.75, "vida": vida, "some": 0.45, "rumo": g.frente, "brilho": 0.6}))
	var cor: Color = g.pal["energia"]
	C.depois(no, 0.04, func() -> void:
		C.luz(no, CIMA * 0.7, cor, 2.6, raio * 4.0, 0.26))
	var pedras := M.estilhacos(g.raiz, o, raio * 0.6, g.pal, {"qtd": qtd, "tam": 0.17, "vel": 6.0, "dir": g.frente * 0.5, "vida": 0.7, "brilho": 0.6})
	M.param(pedras, "esfria", 0.9)
	M.faiscas(g.raiz, o + CIMA * 0.15, raio, g.pal, {"qtd": faiscas, "dir": g.frente * 0.5, "largo": 0.06, "vida": 0.5})
	M.poeira(g.raiz, o, raio * 1.1, g.pal, {"qtd": 6, "cor": g.pal["fumaca"], "alfa": 0.34, "calor": 0.5, "atraso": 0.05})


static func _racha(g, de: Vector3, ate: Vector3, largura: float, corre: float, vida: float) -> void:
	_sob(M.fenda(g.raiz, de, ate, largura, g.pal, {"abre": corre, "vida": vida, "esfria": 0.85, "brilho": 0.72, "abertura": 1.3}), RACHA)


## Jorros em fila ao longo das fendas, cada um maior. `linhas`: [de, até, quantos, s para a fenda correr]; `alto`: m do primeiro
## e do último; `fios`: por jorro, fora duas gotas.
static func _jorros(g, linhas: Array, alto: Vector2, fios: int) -> void:
	var lista: Array = []
	for l in linhas:
		for i in int(l[2]):
			var k := (i + 0.7) / float(l[2])
			_jorro(lista, (l[0] as Vector3).lerp(l[1], k) - g.pe, lerpf(alto.x, alto.y, k), float(l[3]) * k, fios, 2)
	_cuspe(g.raiz, g.pe, lista, g.pal)


## Gotas de lava que se soltam da lâmina e quicam no chão, com as faíscas delas.
static func _pingos(raiz: Node, pos: Vector3, pal: Dictionary, qtd: int, rumo: Vector3) -> void:
	M.estilhacos(raiz, pos, 0.4, _com(pal, LIQUIDA), {"forma": "gota", "qtd": qtd, "tam": 0.1, "vel": 3.2, "dir": rumo, "vida": 1.1, "alto": 0.6, "chao": pos.y - 1.1})
	M.faiscas(raiz, pos, 0.5, pal, {"qtd": qtd, "dir": rumo, "vida": 0.55})


# ---------------------------------------------------------------- crosta de lava

## Ordem do que é colado no chão, tudo por baixo do aviso dos ataques (-4, vfx_malhas.aviso). Conta como metros de distância:
## a folga cobre a diferença entre o meio de uma peça e o da outra.
const CHAPA := -12.0
const RACHA := -8.0

static func _sob(no: Node3D, ordem: float) -> void:
	if no is GeometryInstance3D:
		(no as GeometryInstance3D).sorting_offset = ordem


## O desenho das rachaduras é o da cratera (vfx_cratera.png, lido como em fenda.gdshader). A crosta recebe a luz e a sombra da
## cena; só a lava tem luz própria.
const CROSTA := """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, diffuse_burley, specular_disabled;
#include "res://scripts/vfx/comum.gdshaderinc"
#include "res://scripts/vfx/lodo.gdshaderinc"
uniform sampler2D desenho : filter_linear_mipmap, repeat_disable;
uniform vec2 meio = vec2(2.0);   // meio-tamanho da malha (m); +x é o rumo do golpe
uniform vec2 crava = vec2(0.0);  // de onde as rachaduras saem (m)
uniform float roda = 3.0;        // m que o desenho delas alcança
uniform float giro = 0.0;
uniform vec3 leque = vec3(0.0, 2.0, 7.0);  // x do bico (m), raio (m), rad de cada lado do rumo
uniform vec2 faixa = vec2(0.0);  // meio comprimento e meia largura (m); 0 = é leque
uniform float abre = 0.16;       // s para chegar à beira
uniform float vida = 1.0;        // s inteira
uniform float some = 0.6;
uniform float esfria = 0.55;
uniform float alfa = 0.94;
uniform float abertura = 1.0;
uniform float rude = 0.75;       // m que a beira entra e sai
uniform float viva = 0.0;        // abre as rachaduras perto do golpe (na faixa, perto do eixo), seja qual for o sorteio
varying vec2 v_p;
varying vec3 v_m;
void vertex() {
	vec3 no = MODEL_MATRIX[3].xyz;
	VERTEX = vec3(VERTEX.x * meio.x, 0.0, VERTEX.z * meio.y);
	v_p = VERTEX.xz;
	v_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y = chao_em(v_m.xz, no.y) - no.y + 0.06;
}
vec3 ler(vec2 p) {
	vec2 d = (p - crava) / roda;
	d = vec2(d.x * cos(giro) - d.y * sin(giro), d.x * sin(giro) + d.y * cos(giro));
	return texture(desenho, clamp(d * 0.5 + 0.5, vec2(0.002), vec2(0.998))).rgb;
}
// m ate a beira do que o golpe fere (negativo = fora)
float ate_a_beira(vec2 p) {
	if (faixa.y > 0.0) {
		vec2 q = abs(p) - faixa + faixa.y * 0.5;
		return faixa.y * 0.5 - length(max(q, 0.0)) - min(max(q.x, q.y), 0.0);
	}
	vec2 l = p - vec2(leque.x, 0.0);
	float r = length(l);
	float d = leque.y - r;
	return leque.z > 3.1 ? d : min(d, r * sin(clamp(leque.z - abs(atan(l.y, l.x)), -1.5, 1.5)));
}
void fragment() {
	float grao = texture(ruidos, v_m.xz * 0.37).b;
	float fino = texture(ruidos, v_m.xz * 1.3).b;
	float nuvem = texture(ruidos, v_m.xz * 0.1 + giro).b;
	// beirada roida: o desenho treme alguns centimetros
	vec2 p = v_p + (vec2(fino, grao) - 0.5) * 0.13;
	vec3 a = ler(p);
	float longe = length(v_p - crava) / roda;
	float ir = clamp((t - vida) / some, 0.0, 1.0);
	// a quebra corre aos trancos, cada ramo no seu tempo
	float ja = smoothstep(0.0, 0.12, t / abre * 1.2 - longe - (a.b - 0.5) * 0.2);
	float beira = ate_a_beira(v_p) + 0.06 + rude * ((grao - 0.5) * 0.7 + (fino - 0.5) * 0.3 + (a.b - 0.5) * 0.35);
	// esfarela aos pedacos, a beira antes
	float resta = 1.0 - smoothstep(-0.12, 0.12, ir * 1.5 - 0.3 - a.b * 0.45 - fino * 0.35 - clamp(beira, 0.0, 1.5) * 0.12);
	float casca = smoothstep(0.0, 0.1, beira) * ja * resta;
	float fuligem = smoothstep(-0.55, 0.15, beira) * ja * (1.0 - ir);
	float calor = exp(-max(t - longe * abre - 0.18, 0.0) / esfria);
	nuvem = max(nuvem, viva - 0.45 * (faixa.y > 0.0 ? abs(v_p.y) / faixa.y : longe));
	float boca = abertura * mix(0.3, 1.3, smoothstep(0.3, 0.68, nuvem)) * mix(0.8, 1.15, a.b) * mix(0.55, 1.0, smoothstep(0.05, 0.3, longe)) * ja * (1.0 - 0.4 * smoothstep(0.3, 1.0, longe)) * (1.0 - 0.7 * ir);
	float q = 1.0 / max(a.r, 0.004) - 1.0;
	float aa = max(fwidth(q), 0.02);
	float buraco = (1.0 - smoothstep(boca - aa, boca + aa, q)) * step(0.02, boca);
	// a lava fica embaixo da crosta: a mesma rachadura, deslocada pelo olhar
	vec3 olho = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec2 des = olho.xz / max(olho.y, 0.35) * 0.05;
	des = (vec4(des.x, 0.0, des.y, 0.0) * MODEL_MATRIX).xz;
	float q2 = 1.0 / max(ler(p - des).r, 0.004) - 1.0;
	float fundo = 1.0 - smoothstep(boca * 0.35, boca * 1.1, q2);
	// a lava tem pele: manchas ja mais frias que andam devagar
	float pele = smoothstep(0.25, 0.65, texture(ruidos, v_m.xz * 0.6 + vec2(t * 0.05, -t * 0.09)).b);
	float quente = calor * mix(0.55, 1.1, pele);
	vec3 lava = mix(cor_luz, cor_miolo, smoothstep(0.35, 1.0, quente * fundo)) * (0.1 + 2.4 * quente) * brilho;
	// placas: altas no meio, tombadas para as rachaduras e chamuscadas na beira delas, com trincas finas por cima
	float dorso = smoothstep(0.98, 0.66, a.g);
	float trinca = smoothstep(0.66, 0.95, texture(ruidos, v_m.xz * 0.42 + 0.31).a);
	vec3 pedra = mix(cor_a, cor_b, clamp(0.1 + 0.9 * fino + 0.6 * (grao - 0.5), 0.0, 1.0)) * mix(0.35, 1.0, dorso) * (1.0 - 0.65 * trinca);
	NORMAL = dobra(normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), VERTEX, dorso + fino * 0.2 - trinca * 0.2, 0.13);
	float lume = smoothstep(0.72, 1.0, a.g) * calor * calor * (0.3 + 0.9 * trinca);
	float aberta = buraco * max(casca, smoothstep(-0.3, 0.0, beira) * ja * resta);
	ALBEDO = mix(cor_a * 0.5, pedra, casca) * (1.0 - aberta);
	EMISSION = mix(cor_luz * lume * brilho * casca, mix(cor_luz * 0.3 * calor * brilho, lava, fundo), aberta);
	ROUGHNESS = 1.0;
	ALPHA = clamp(max(max(casca * alfa, aberta), fuligem * 0.45), 0.0, 1.0);
}"""
static var _basalto: Shader


## Crosta quebrada no chão, na área exata do golpe a partir de `pos`: leque ("arco": rad de cada lado de `rumo`), faixa ("largo":
## m de cada lado) ou roda, até "raio" m. As rachaduras saem de `crava` e alcançam "roda" m. op: "abre", "vida", "some",
## "esfria" (s), "alfa", "abertura" (largura das rachaduras), "viva" (0 a 0,7: o miolo sempre aceso), "brilho", "atraso".
static func _crosta(raiz: Node, pos: Vector3, rumo: Vector3, crava: Vector3, pal: Dictionary, op: Dictionary) -> Node3D:
	if not C.ok(raiz):
		return null
	if _basalto == null:
		_basalto = Shader.new()
		_basalto.code = CROSTA
	var raio := float(op["raio"])
	var arco := float(op.get("arco", 7.0))
	var largo := float(op.get("largo", 0.0))
	var meio := Vector2(raio, raio)
	var adiante := 0.0  # do pé do golpe ao meio da malha
	if largo > 0.0:
		meio = Vector2(raio * 0.5, largo)
		adiante = raio * 0.5
	elif arco < PI:
		var atras := minf(0.0, raio * cos(arco))
		meio = Vector2((raio - atras) * 0.5, raio * sin(minf(arco, PI * 0.5)))
		adiante = (raio + atras) * 0.5
	var folga := meio + Vector2.ONE * 0.6
	var giro := -M._angulo(rumo)
	var centro := pos + rumo * adiante
	var l := (crava - centro).rotated(CIMA, -giro)
	var m := ShaderMaterial.new()
	m.shader = _basalto
	var dados := {"t": 0.0, "ruidos": M._tex("vfx_ruidos"), "desenho": M._tex("vfx_cratera"), "cor_luz": pal["energia"], "cor_miolo": pal["nucleo"],
			"cor_a": BASALTO["cor_a"], "cor_b": BASALTO["cor_b"], "brilho": 0.55, "meio": folga, "crava": Vector2(l.x, l.z), "giro": randf() * TAU,
			"leque": Vector3(-adiante, raio, arco), "faixa": meio if largo > 0.0 else Vector2.ZERO, "rude": 0.5 if largo > 0.0 else 0.75,
			"segue": 1.0 if M._segue(raiz, pos) else 0.0}
	for k in ["roda", "abre", "vida", "some", "esfria", "alfa", "abertura", "brilho", "viva"]:
		if op.has(k):
			dados[k] = float(op[k])
	for k in dados:
		m.set_shader_parameter(k, dados[k])
	var mi := M._peca(raiz, "Crosta", M._grade(folga), m, centro, giro)
	mi.custom_aabb = AABB(Vector3(-folga.x, -4.0, -folga.y), Vector3(folga.x * 2.0, 8.0, folga.y * 2.0))
	_sob(mi, CHAPA)
	M._relogio(mi, m, float(op.get("vida", 1.0)) + float(op.get("some", 0.6)), op)
	return mi


# ---------------------------------------------------------------- lava cuspida

## Puxa a lava cuspida de volta (m/s²): o dobro do real, para ela pesar sem demorar no ar.
const PESO := 22.0

## Cada fio sobe da fenda, dobra com o peso e se desfaz na descida; a gota cai inteira.
const CUSPE := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, world_vertex_coords;
#include "res://scripts/vfx/comum.gdshaderinc"
uniform vec3 cor_miolo : source_color;
uniform vec3 cor_luz : source_color;
uniform vec3 cor_borda : source_color;
uniform float peso = 22.0;
varying vec2 v_uv;
varying vec4 v_fio;  // sorteio, comprimento (m), quanto já voou (0 a 1), 1 = gota
void vertex() {
	// CUSTOM0: velocidade (m/s) e atraso (s); CUSTOM1: sorteio, meia largura (m), s entre a ponta e a cauda, 1 = gota
	float voo = 2.0 * CUSTOM0.y / peso;
	float idade = t - CUSTOM0.w;
	float q = clamp(idade - UV.y * CUSTOM1.z, 0.0, voo);
	vec3 c = vec3(VERTEX.x, chao_em(VERTEX.xz, VERTEX.y), VERTEX.z) + CUSTOM0.xyz * q - vec3(0.0, 0.5 * peso * q * q, 0.0);
	vec3 lado = cross(CUSTOM0.xyz - vec3(0.0, peso * q, 0.0), CAMERA_POSITION_WORLD - c);
	VERTEX = c + normalize(lado + vec3(0.0001, 0.0, 0.0)) * UV.x * CUSTOM1.y;
	v_uv = UV;
	v_fio = vec4(CUSTOM1.x, length(CUSTOM0.xyz) * CUSTOM1.z, clamp(idade / voo, 0.0, 1.0), CUSTOM1.w);
}
void fragment() {
	float come = smoothstep(0.5, 1.0, v_fio.z) * (1.0 - v_fio.w);
	float n = texture(ruidos, vec2(v_uv.x * 0.06 + v_fio.x * 7.3, v_uv.y * v_fio.y * 0.6 + v_fio.x * 3.1)).b;
	float corpo = pow(sin(3.1416 * clamp(v_uv.y * 0.94 + 0.05, 0.0, 1.0)), 0.75);
	float d = 1.0 - abs(v_uv.x) / max(corpo, 0.02) + (n - 0.5) * (0.9 + 1.8 * come) - 1.1 * come;
	float a = smoothstep(0.0, 0.2, d);
	// sai quente até a beira; é na descida que a casca escurece
	float frio = smoothstep(0.35, 0.85, v_fio.z);
	float quente = smoothstep(0.15, 0.8, d) * (1.0 - 0.75 * v_fio.z);
	vec3 cor = mix(cor_luz * (1.0 - 0.45 * frio), cor_borda, (1.0 - smoothstep(0.0, 0.35, d)) * frio);
	ALBEDO = mix(cor, cor_miolo, quente) * (0.55 + 1.35 * quente) * a;
	ALPHA = a;
}"""
static var _cuspida: Shader


## Soma em `lista` um jorro que sai de `p` (m a partir da peça) `at` s depois: `fios` em leque, até `alto` m, e `gotas`.
static func _jorro(lista: Array, p: Vector3, alto: float, at: float, fios: int, gotas: int) -> void:
	var n := C.n(fios)
	var volta := randf() * TAU
	for i in n + C.n(gotas):
		var gota := i >= n
		var sobe := sqrt(2.0 * PESO * alto * (randf_range(0.5, 1.2) if gota else randf_range(0.5, 1.0)))
		var rumo := Vector3.RIGHT.rotated(CIMA, volta + TAU * (i + randf_range(-0.25, 0.25)) / n)
		lista.append({"p": p + rumo * 0.06, "v": rumo * randf_range(0.75, 1.15) * PESO / (2.0 * sobe) + CIMA * sobe, "at": at + randf() * 0.05, "gota": gota,
				"w": randf_range(0.034, 0.045) if gota else randf_range(0.05, 0.075), "cauda": 0.045 if gota else randf_range(0.2, 0.28)})


## Todos os fios de `lista` (_jorro) numa malha só.
static func _cuspe(raiz: Node, pos: Vector3, lista: Array, pal: Dictionary) -> void:
	if lista.is_empty() or not C.ok(raiz):
		return
	if _cuspida == null:
		_cuspida = Shader.new()
		_cuspida.code = CUSPE
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var a := PackedFloat32Array()
	var b := PackedFloat32Array()
	var ix := PackedInt32Array()
	var caixa := AABB(lista[0]["p"], Vector3.ZERO)
	var fim := 0.0
	for f in lista:
		var vel: Vector3 = f["v"]
		var de := v.size()
		var s := randf()
		var segs := 3 if f["gota"] else 10
		for i in segs + 1:
			for x in [-1.0, 1.0]:
				v.append(f["p"])
				u.append(Vector2(x, float(i) / segs))
				a.append_array(PackedFloat32Array([vel.x, vel.y, vel.z, f["at"]]))
				b.append_array(PackedFloat32Array([s, f["w"], f["cauda"], 1.0 if f["gota"] else 0.0]))
		for i in segs:
			var k := de + i * 2
			ix.append_array(PackedInt32Array([k, k + 2, k + 1, k + 1, k + 2, k + 3]))
		fim = maxf(fim, f["at"] + 2.0 * vel.y / PESO + f["cauda"])
		caixa = caixa.expand(f["p"])
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = u
	arr[Mesh.ARRAY_CUSTOM0] = a
	arr[Mesh.ARRAY_CUSTOM1] = b
	arr[Mesh.ARRAY_INDEX] = ix
	var malha := ArrayMesh.new()
	malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {},
			(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	var m := ShaderMaterial.new()
	m.shader = _cuspida
	var dados := {"t": 0.0, "peso": PESO, "ruidos": M._tex("vfx_ruidos"), "cor_miolo": pal["nucleo"], "cor_luz": pal["energia"], "cor_borda": pal["borda"],
			"segue": 1.0 if M._segue(raiz, pos) else 0.0}
	for k in dados:
		m.set_shader_parameter(k, dados[k])
	var mi := M._peca(raiz, "Cuspe", malha, m, pos, 0.0)
	mi.custom_aabb = caixa.grow(3.0)
	M._relogio(mi, m, fim, {})


# ---------------------------------------------------------------- passiva

## Caldeira: a lava transborda de quem levou o golpe, abre a crosta em roda e respinga.
static func _transborda(e) -> void:
	var no := _crosta(e.main, e.pos, Vector3.RIGHT.rotated(CIMA, randf() * TAU), e.pos, e.pal, {"raio": e.raio, "roda": e.raio * 1.15, "abre": 0.14, "vida": 0.6, "some": 0.6,
			"esfria": 0.4, "alfa": 0.86, "abertura": 1.0, "viva": 0.66})
	if no == null:
		return
	C.luz(no, CIMA * 0.7, e.pal["energia"], 2.0, e.raio * 1.8, 0.26)
	var lista: Array = []
	for i in 5:
		_jorro(lista, Vector3.RIGHT.rotated(CIMA, TAU * (i + randf() * 0.5) / 5.0) * e.raio * randf_range(0.3, 0.6), randf_range(0.5, 0.8), 0.03 * i, 2, 2)
	_cuspe(e.main, e.pos, lista, e.pal)


static func _com(a: Dictionary, b: Dictionary) -> Dictionary:
	var r := a.duplicate()
	r.merge(b, true)
	return r
