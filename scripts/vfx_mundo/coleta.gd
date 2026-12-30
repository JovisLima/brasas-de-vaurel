## Coleta no estilo novo: o que salta de cada matéria na batida, quando ela quebra, quando volta e quando é apanhada do chão.
## SÓ VISUAL: roda na máquina em que a batida já é desenhada, não mexe em recurso nem em vida. Acontece o tempo todo, então
## cada batida fica em até 24 peças, e nada nasce sem tela ou a mais de LONGE m da câmera.
##
## `modelo` é o arquivo do enfeite ("tripo/rec_veio_ferro", "nat_arvore_betula"): dele saem a matéria (MATERIAS) e a copa
## (COPAS). `tipo` é o recurso ("madeira", "pedra", "sal") e vale quando o nome não diz nada. `pe` é a base, no chão.
##   golpe / acaba / renasce(dono, raiz, pe, modelo, tipo, op, poe)   o momento inteiro: a matéria e o corpo do enfeite
##   batida(raiz, pe, modelo, tipo, op)    só a matéria de um golpe. op: "de" (Vector3 de quem bateu), "raio" (do eixo à
##                                         casca), "altura" e "copa" (altura e meia largura da peça, m), "alto" (onde pegou),
##                                         "forca" (0,55 soco · 1 golpe · 1,3 pesado), "quem" (para quem corre o ganho)
##   quebra(raiz, pe, modelo, tipo, op)    acabou: pedaços grandes, anel de poeira, chão marcado
##   volta(raiz, pe, modelo, tipo, op)     brotou de novo
##   apanha(raiz, pos, modelo, tipo, quem) pego do chão com a mão
##   balanca / tomba / brota               só o corpo: sente a batida, cai para longe de quem bateu, sai do chão
##   folhas / tufos / centelhas / ganho    peças soltas
##   martelada / vapor                     martelo de quem constrói e panela no fogo
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const FOLHA = preload("res://scripts/vfx/folha.gdshader")

const LONGE := 45.0
## Batidas inteiras por JANELA (ms): numa roda de gente colhendo, as que passam disso saem sem folha nem pó.
const LOTE := 4
const JANELA := 120

## A cara de cada matéria. "a" casca ou lado escuro, "b" miolo ou lado claro, "po" cor da poeira, "luz" cor da faísca, do
## veio ou do cristal, "orbe" a cor do ganho (OrbeVfx). O resto liga peças a mais: "faiscas", "gotas", "neve", "musgo",
## "brasas" (0–1), "nuvem" (pó grosso).
const MATERIAS := {
	"madeira": {"tipo": "madeira", "a": Color("4a3120"), "b": Color("cfa06c"), "po": Color("c9a578"), "orbe": "madeira"},
	"betula": {"tipo": "madeira", "a": Color("5b5349"), "b": Color("e6d3ab"), "po": Color("dccbaa"), "orbe": "madeira"},
	"seca": {"tipo": "madeira", "a": Color("4f4634"), "b": Color("c4ac80"), "po": Color("bba884"), "orbe": "madeira"},
	"molhada": {"tipo": "madeira", "a": Color("2c281a"), "b": Color("8f7849"), "po": Color("6d6547"), "gotas": Color(0.4, 0.47, 0.17), "orbe": "madeira"},
	"queimada": {"tipo": "madeira", "a": Color("0e0c0c"), "b": Color("40362f"), "po": Color("403d3b"), "brasas": 0.4, "luz": Color(1.0, 0.4, 0.08), "orbe": "madeira"},
	"brasa": {"tipo": "madeira", "a": Color("16100e"), "b": Color("4e4038"), "po": Color("453d39"), "brasas": 1.0, "luz": Color(1.0, 0.38, 0.05), "orbe": "brasa"},
	"ambar": {"tipo": "madeira", "a": Color("3a2a17"), "b": Color("c2924c"), "po": Color("c9a25c"), "gotas": Color(1.0, 0.6, 0.12), "luz": Color(1.0, 0.62, 0.1), "orbe": "ambar"},
	"gelada": {"tipo": "madeira", "a": Color("3d3029"), "b": Color("bd9d78"), "po": Color("c9b79f"), "neve": true, "orbe": "madeira"},
	"salgada": {"tipo": "madeira", "a": Color("5d5a5d"), "b": Color("ebe3da"), "po": Color("e2dbd4"), "orbe": "madeira"},
	"pedra": {"tipo": "pedra", "a": Color("4e4841"), "b": Color("b4aea2"), "po": Color("a59d8f"), "faiscas": 5, "orbe": "pedra"},
	"musgo": {"tipo": "pedra", "a": Color("46473a"), "b": Color("a3a18a"), "po": Color("8d8a70"), "faiscas": 4, "musgo": true, "orbe": "pedra"},
	"areia": {"tipo": "pedra", "a": Color("5a5040"), "b": Color("cdb68d"), "po": Color("ccb48b"), "faiscas": 2, "nuvem": true, "orbe": "pedra"},
	"canion": {"tipo": "pedra", "a": Color("56392a"), "b": Color("c08f68"), "po": Color("bd9470"), "faiscas": 4, "nuvem": true, "orbe": "pedra"},
	"basalto": {"tipo": "pedra", "a": Color("2a2c2e"), "b": Color("7a7e80"), "po": Color("74777a"), "faiscas": 6, "orbe": "pedra"},
	"lava": {"tipo": "pedra", "a": Color("1e1b1b"), "b": Color("5e534f"), "po": Color("4c4441"), "faiscas": 4, "brasas": 0.5, "luz": Color(1.0, 0.36, 0.06), "orbe": "pedra"},
	"nevada": {"tipo": "pedra", "a": Color("3c3f45"), "b": Color("bcc3c9"), "po": Color("dfe5ea"), "faiscas": 3, "neve": true, "orbe": "pedra"},
	"ferro": {"tipo": "pedra", "a": Color("16110f"), "b": Color("6e5a4b"), "po": Color("5f4d40"), "faiscas": 12, "luz": Color(1.0, 0.56, 0.16), "orbe": "ferro"},
	"enxofre": {"tipo": "pedra", "a": Color("574f1d"), "b": Color("e2c41e"), "po": Color("dcc22c"), "faiscas": 2, "nuvem": true, "luz": Color(0.98, 0.82, 0.05), "orbe": "enxofre"},
	"obsidiana": {"tipo": "cristal", "forma": "caco", "materia": "pedra", "a": Color("08060b"), "b": Color("4a3d57"), "po": Color("37303f"), "luz": Color(0.5, 0.26, 0.95), "orbe": "obsidiana"},
	"gelo": {"tipo": "cristal", "a": Color("22405d"), "b": Color("c5e4fb"), "po": Color("bcd6e8"), "luz": Color(0.45, 0.72, 1.0), "neve": true, "orbe": "gelo"},
	"cristal_eco": {"tipo": "cristal", "a": Color("34244f"), "b": Color("b18be2"), "po": Color("9c86b0"), "luz": Color(0.66, 0.42, 1.0), "orbe": "cristal_eco"},
	"cristal_brasa": {"tipo": "cristal", "a": Color("4c0c07"), "b": Color("f0562c"), "po": Color("7c4a3e"), "luz": Color(1.0, 0.3, 0.08), "orbe": "brasa"},
	"cristal_sal": {"tipo": "cristal", "a": Color("8a4a52"), "b": Color("f3d8d6"), "po": Color("e3c2c2"), "luz": Color(1.0, 0.6, 0.62), "orbe": "cristal_sal"},
	"sal": {"tipo": "cristal", "a": Color("8f3b34"), "b": Color("f3b6b4"), "po": Color("e3bfbb"), "luz": Color(1.0, 0.58, 0.56), "orbe": "cristal_sal"},
}
## O estalo do machado na madeira: luz creme, sem fogo.
const ESTALO := {"nucleo": Color(1.0, 0.96, 0.84), "energia": Color(1.0, 0.76, 0.44), "borda": Color(0.3, 0.17, 0.08), "fumaca": Color(0.6, 0.48, 0.34), "acento": Color(1.0, 0.86, 0.6)}
const DO_TIPO := {"madeira": "madeira", "pedra": "pedra", "sal": "sal"}
## Pedaço do nome do modelo → matéria (vale o primeiro que casar).
const POR_NOME := [["veio_ferro", "ferro"], ["enxofre", "enxofre"], ["obsidiana", "obsidiana"], ["bloco_gelo", "gelo"], ["cristal_eco", "cristal_eco"],
	["cristal_brasa", "cristal_brasa"], ["sal_rosa", "cristal_sal"], ["rec_sal", "sal"], ["arvore_sal", "salgada"], ["basalto", "basalto"], ["musgo", "musgo"],
	["bosque", "musgo"], ["areia", "areia"], ["praia", "areia"], ["canion", "canion"], ["coluna", "canion"], ["lava", "lava"], ["vulcanica", "lava"], ["neve", "nevada"]]
const MADEIRAS := [["queimad", "queimada"], ["cinza", "queimada"], ["arvore1", "queimada"], ["brasa", "brasa"], ["ambar", "ambar"], ["betula", "betula"], ["arvore_sal", "salgada"],
	["neve", "gelada"], ["arvore_gelo", "gelada"], ["arvore2", "gelada"], ["arvore4b", "madeira"], ["arvore4", "gelada"], ["pinheirinho4", "gelada"], ["arvore6", "gelada"],
	["brejo", "molhada"], ["charco", "molhada"], ["mangue", "molhada"], ["seca", "seca"], ["zimbro", "seca"], ["acacia", "seca"], ["arvore5", "seca"], ["oliveira", "seca"]]
## Copa: forma da folha, cor na sombra, cor na luz e quanta folha cai (1 = copa cheia).
const COPAS := [["flor_rosa", "petala", Color("a4696d"), Color("f0b6c0"), 1.4], ["macieira", "folha", Color("3a3d1d"), Color("8c9a4a"), 1.0],
	["queimad", "cinza", Color("1b1b1c"), Color("5a5552"), 0.8], ["cinza", "cinza", Color("2a2726"), Color("6a645e"), 0.8], ["arvore1", "cinza", Color("1b1b1c"), Color("5a5552"), 0.8],
	["brasa", "cinza", Color("1b1716"), Color("57504a"), 1.0], ["arvore_gelo", "petala", Color("6d9cc4"), Color("e6f4f7"), 1.0], ["arvore6", "", Color.WHITE, Color.WHITE, 0.0],
	["abeto", "agulha", Color("263a1c"), Color("66803f"), 1.0], ["pinh", "agulha", Color("263a1c"), Color("66803f"), 1.0], ["arvore2", "agulha", Color("333a33"), Color("6d7a6c"), 0.8],
	["arvore4", "agulha", Color("20301b"), Color("53683d"), 1.0], ["rec_arvore_a", "agulha", Color("26331a"), Color("5b6a35"), 1.0],
	["folha_outono", "folha", Color("7d3f1f"), Color("d98a35"), 1.3], ["outono", "folha", Color("8f4a20"), Color("ec9434"), 1.3], ["ambar", "folha", Color("3a4a1c"), Color("b59a35"), 1.0],
	["betula", "folha", Color("4f6a2c"), Color("b4c25a"), 1.2], ["acacia", "folha", Color("5c5a1e"), Color("b6c23a"), 0.7], ["zimbro", "agulha", Color("3a4426"), Color("878b6a"), 0.6],
	["seca", "folha", Color("5a4c30"), Color("a08a58"), 0.35], ["oliveira", "folha", Color("4c5a4a"), Color("93a690"), 0.9], ["arvore_sal", "petala", Color("a39da2"), Color("ece6e4"), 0.9],
	["palmeira", "agulha", Color("4a4c29"), Color("8a8d55"), 0.6], ["brejo", "folha", Color("3c492d"), Color("7f965f"), 1.0], ["salgueiro", "folha", Color("2f431d"), Color("86a53b"), 1.1],
	["mangue", "folha", Color("2f3614"), Color("7a8f2a"), 1.0], ["escura", "folha", Color("0e2c23"), Color("2f6b4c"), 1.0], ["campina", "folha", Color("4a5c22"), Color("c2cc62"), 1.1],
	["", "folha", Color("3d4d22"), Color("a3b552"), 1.1]]

static var _dados := {}
static var _cache := {}
static var _sem_tela := DisplayServer.get_name() == "headless" and not OS.has_environment("VFX_SEM_TELA")
static var _lote_em := 0
static var _lote := 0


# ---------------------------------------------------------------- do que é feito

static func materia_de(modelo: String, tipo: String) -> String:
	var n := modelo.get_file()
	for par in (MADEIRAS if tipo == "madeira" else POR_NOME):
		if n.contains(par[0]):
			return par[1]
	return DO_TIPO.get(tipo, "pedra")


## Matéria, paleta das peças, paleta das faíscas e copa de um modelo (em cache).
static func dados(modelo: String, tipo: String) -> Dictionary:
	var k := modelo + "|" + tipo
	if _dados.has(k):
		return _dados[k]
	var nome := materia_de(modelo, tipo)
	var d: Dictionary = MATERIAS[nome].duplicate()
	d["nome"] = nome
	var luz: Color = d.get("luz", Color(1.0, 0.6, 0.22))
	var cristal: bool = d["tipo"] == "cristal"
	d["pal"] = C.paleta(luz, {"fumaca": d["po"], "queimado": (d["a"] as Color).darkened(0.35), "materia": d.get("materia", "gelo" if cristal else "pedra"),
			"materia_a": d["a"], "materia_b": d["b"]})
	d["faisca"] = C.paleta(luz)
	if d["tipo"] == "madeira":
		_malha_farpa()
	d["forma"] = d.get("forma", "farpa" if d["tipo"] == "madeira" else ("cristal" if cristal else "lasca"))
	var arq := modelo.get_file()
	if d["tipo"] == "madeira" and not (arq.contains("toco") or arq.contains("tronco") or arq == "galho" or arq == ""):
		for c in COPAS:
			if c[0] == "" or arq.contains(c[0]):  # ("abc".contains("") é falso)
				if c[1] != "":
					d["copa"] = c
				break
	_dados[k] = d
	return d


## Altura e copa (meia largura) da peça para `op`, pela caixa dela em metros do mundo.
static func medidas(caixa: AABB, op: Dictionary) -> Dictionary:
	op["altura"] = caixa.size.y
	op["copa"] = (caixa.size.x + caixa.size.z) * 0.25
	return op


## Vale a pena desenhar em `pos`?
static func ve(raiz, pos: Vector3) -> bool:
	if _sem_tela or not C.ok(raiz):
		return false
	var cam: Camera3D = (raiz as Node).get_viewport().get_camera_3d()
	return cam == null or cam.global_position.distance_to(pos) < LONGE


static func _cabe() -> bool:
	var agora := Time.get_ticks_msec()
	if agora - _lote_em > JANELA:
		_lote_em = agora
		_lote = 0
	_lote += 1
	return _lote <= LOTE


## Do enfeite para quem bateu, no plano do chão (um lado qualquer se ninguém souber quem foi).
static func _para(pe: Vector3, op: Dictionary) -> Vector3:
	if op.has("para"):
		return op["para"]
	var de = op.get("de")
	if de is Vector3:
		var r := ((de as Vector3) - pe) * Vector3(1, 0, 1)
		if r.length() > 0.05:
			return r.normalized()
	return Vector3.BACK.rotated(Vector3.UP, randf_range(-1.2, 1.2))


## Convidado do coop: a rede só diz que bateram; foi o jogador mais perto, se houver um a esse alcance.
static func quem_bateu(raiz: Node, pe: Vector3, alcance: float = 5.0) -> Node3D:
	var perto: Node3D = null
	for p in raiz.get_tree().get_nodes_in_group("players"):
		var d := ((p as Node3D).global_position - pe).length()
		if d < alcance:
			alcance = d
			perto = p
	return perto


# ---------------------------------------------------------------- o momento inteiro
# `dono`: nó em que o movimento vive. `poe`: Callable(Transform3D em volta do pé, em eixos do mundo) que mexe o corpo.
# Devolvem o Tween do corpo: quem chama mata o anterior antes do próximo.

static func golpe(dono: Node, raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary, poe: Callable) -> Tween:
	if not ve(raiz, pe):
		return null
	op["para"] = _para(pe, op)
	batida(raiz, pe, modelo, tipo, op)
	return balanca(dono, op["para"], tipo, float(op.get("forca", 1.0)), poe)


## Acabou: árvore em pé tomba; toco, pedra e cristal se partem na hora. `fim` esconde o corpo (e é chamado já, se ninguém vê).
static func acaba(dono: Node, raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary, poe: Callable, fim: Callable) -> Tween:
	if not ve(raiz, pe):
		fim.call()
		return null
	var altura := float(op.get("altura", 1.8))
	var arq := modelo.get_file()
	if tipo == "madeira" and altura > 1.6 and not arq.contains("toco") and not arq.contains("tronco"):
		return tomba(dono, raiz, pe, _para(pe, op), altura, float(op.get("copa", altura * 0.3)), modelo, poe, fim)
	quebra(raiz, pe, modelo, tipo, op)
	fim.call()
	return null


static func renasce(dono: Node, raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary, poe: Callable) -> Tween:
	if not ve(raiz, pe):
		return null
	volta(raiz, pe, modelo, tipo, op)
	return brota(dono, poe)


# ---------------------------------------------------------------- só a matéria

static func batida(raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary = {}) -> void:
	if not ve(raiz, pe):
		return
	var d := dados(modelo, tipo)
	var pal: Dictionary = d["pal"]
	var forca := float(op.get("forca", 1.0))
	var altura := float(op.get("altura", 5.0 if d["tipo"] == "madeira" else 1.8))
	var para := _para(pe, op)
	# em árvore e pedra alta a ferramenta pega na altura do peito; em coisa baixa, no meio dela
	var alto := float(op.get("alto", clampf(altura * 0.55, 0.3, 1.05)))
	# o ponto fica entre quem bateu e a peça: dentro dela (ou debaixo da copa) a câmera do alto não vê nada
	var fora := float(op.get("raio", 0.35)) + 0.25
	if d["tipo"] != "madeira":
		fora = maxf(fora, float(op.get("copa", 0.0)) * 0.85)
	if op.get("de") is Vector3:
		fora = clampf(Vector2(op["de"].x - pe.x, op["de"].z - pe.z).length() - 0.7, 0.35, fora)
	var onde := pe + para * fora + Vector3(0, alto, 0)
	var lado := para.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var sai := (para * 0.75 + lado * 0.55).normalized()
	var cheia := _cabe()
	var chao := {"chao": pe.y, "dir": sai, "raio": 0.1}
	match String(d["tipo"]):
		"madeira":
			_farpas(raiz, onde, pal, d, forca, chao)
			_faisca(raiz, onde, ESTALO, sai, 0, 0.7 * forca)
			if cheia:
				tufos(raiz, onde, d["po"], {"qtd": 4, "tam": 1.3 * sqrt(forca), "dir": sai, "vel": 1.8, "cai": 0.6, "alfa": 0.75})
				_cai_da_copa(raiz, pe, altura, d, 0.6 * forca, float(op.get("copa", altura * 0.3)))
		"cristal":
			_cacos(raiz, onde, pal, d, forca, chao)
			_faisca(raiz, onde, d["pal"], sai, 5, 0.85 * forca)
			if cheia:
				centelhas(raiz, onde, d["luz"], 4, sai)
				tufos(raiz, onde, d["po"], {"qtd": 3, "tam": 1.1, "dir": sai, "vel": 1.5, "cai": 0.4, "alfa": 0.6})
		_:
			_cacos(raiz, onde, pal, d, forca, chao)
			_faisca(raiz, onde, d["faisca"], sai, int(d.get("faiscas", 4)), (1.2 if d["nome"] == "ferro" else 0.75) * forca)
			if cheia:
				var grosso: bool = d.get("nuvem", false)
				tufos(raiz, onde, d["po"], {"qtd": 6 if grosso else 3, "tam": (1.7 if grosso else 1.3) * sqrt(forca), "dir": sai, "vel": 2.8 if grosso else 1.7, "cai": 0.4, "alfa": 0.85 if grosso else 0.75})
				if d.get("neve", false):
					_neve(raiz, pe, altura, 0.5, float(op.get("raio", 0.7)))
				if d.get("musgo", false):
					folhas(raiz, onde, "folha", Color("3f4c22"), Color("8a9a45"), {"qtd": 3, "tam": 0.1, "dir": sai, "chao": pe.y, "vida": 1.6})
	if cheia and d.has("brasas"):
		_brasas(raiz, onde, d, sai, int(ceilf(7.0 * float(d["brasas"]) * forca)))
	if op.get("quem") != null:
		ganho(raiz, onde, d["orbe"], op["quem"], 3)


## O último golpe. Árvore em pé não passa por aqui: quem cai é `tomba`. A nuvem de pó cobre o instante em que o corpo some.
static func quebra(raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary = {}) -> void:
	if not ve(raiz, pe):
		return
	var d := dados(modelo, tipo)
	var pal: Dictionary = d["pal"]
	var altura := float(op.get("altura", 1.8))
	var raio := clampf(float(op.get("copa", op.get("raio", 0.8))), 0.45, 2.4)
	var cristal: bool = d["tipo"] == "cristal"
	var forma: String = d["forma"]
	var luz := 1.0 if cristal else 0.0
	var grande := (0.95 if forma == "farpa" else 0.62) * sqrt(raio)
	var baixo := pe + Vector3(0, minf(altura * 0.25, 0.8), 0)
	var cima := pe + Vector3(0, minf(altura * 0.6, 1.6), 0)
	# o corpo se parte: pedaços grandes de baixo, médios de cima, miudeza em volta
	M.estilhacos(raiz, baixo, raio * 1.1, pal, {"forma": forma, "qtd": 6, "tam": grande, "vel": 3.2, "alto": 1.0, "vida": 1.5, "chao": pe.y, "brilho": luz})
	M.estilhacos(raiz, cima, raio * 0.8, pal, {"forma": forma, "qtd": 7, "tam": grande * 0.6, "vel": 4.4, "alto": 0.8, "vida": 1.3, "chao": pe.y, "brilho": luz})
	M.estilhacos(raiz, baixo, raio, pal, {"forma": "lasca" if forma == "farpa" else forma, "qtd": 10, "tam": 0.17 * sqrt(raio), "vel": 5.8, "vida": 1.0, "chao": pe.y, "brilho": luz})
	# cristal quase não levanta pó: vira estilhaço
	tufos(raiz, baixo + Vector3(0, 0.2, 0), d["po"], {"qtd": 4 if cristal else 7, "tam": minf(raio, 1.5) * 2.2, "vel": 1.3, "cai": -0.2, "vida": 0.95, "alfa": 0.45 if cristal else 0.85, "raio": raio * 0.6})
	M.poeira(raiz, pe, raio, pal, {"qtd": 12, "tam": minf(raio, 1.4) * 0.85, "de": raio * 0.7, "anda": minf(raio, 1.4) * 1.1, "cor": d["po"], "alfa": 0.5 if cristal else 0.8, "calor": 0.0, "sobe": 0.6, "dura": 1.1})
	# o buraco que ela deixa: terra remexida, da cor do lugar
	var terra := M.cor_chao(raiz, pe)
	M.cratera(raiz, pe, minf(raio, 1.5) * 1.2, M._com(pal, {"queimado": terra.darkened(0.48)}), {"vida": 1.9, "brilho": 0.25 if cristal else 0.0, "esfria": 0.35, "abertura": 0.26, "fundura": raio * 0.03})
	if cristal:
		_faisca(raiz, cima, pal, Vector3.UP, 10, 1.5 * sqrt(raio))
		centelhas(raiz, cima, d["luz"], 10, Vector3.UP, 1.3)
		M.clarao(raiz, pe, raio * 0.95, pal, {"tinge": 0.45, "brilho": 0.7, "luz": 1.2, "dura": 0.32, "escurece": 0.3})
	elif d["tipo"] == "pedra":
		_faisca(raiz, cima, d["faisca"], Vector3.UP, int(d.get("faiscas", 4)) + 3, 1.0)
	if d.get("neve", false):
		_neve(raiz, pe, altura, 1.0, raio)
	if d.has("brasas"):
		_brasas(raiz, baixo, d, Vector3.UP, 12)


## Voltou a crescer. O corpo sobe com `brota`; aqui é a terra que se abre e a luz na cor dele.
static func volta(raiz: Node, pe: Vector3, modelo: String, tipo: String, op: Dictionary = {}) -> void:
	if not ve(raiz, pe):
		return
	var d := dados(modelo, tipo)
	var raio := clampf(float(op.get("raio", 0.8)), 0.6, 1.8)
	if d["tipo"] != "madeira":
		raio = clampf(float(op.get("copa", raio)) * 0.95, 0.6, 1.8)
	var terra := M.cor_chao(raiz, pe)
	M.poeira(raiz, pe, raio, d["pal"], {"qtd": 11, "tam": raio * 0.95, "de": raio * 0.6, "anda": raio * 0.8, "cor": terra.lerp(Color(0.66, 0.53, 0.38), 0.75), "alfa": 0.85, "calor": 0.0, "sobe": 0.6, "dura": 1.0})
	M.estilhacos(raiz, pe, raio, d["pal"], {"qtd": 10, "tam": 0.2, "vel": 4.2, "alto": 1.1, "vida": 0.9, "cor_a": terra.lerp(Color(0.2, 0.13, 0.08), 0.7), "cor_b": terra.lerp(Color(0.52, 0.38, 0.25), 0.7), "brilho": 0.0})
	if d.has("copa"):
		var altura := float(op.get("altura", 5.0))
		var c: Array = d["copa"]
		folhas(raiz, pe + Vector3(0, altura * 0.6, 0), c[1], c[2], c[3], {"qtd": 11, "casca": Vector3.ONE * float(op.get("copa", altura * 0.3)), "vel": 2.0, "chao": pe.y, "vida": 2.0, "atraso": 0.22})
	else:
		centelhas(raiz, pe + Vector3(0, 0.5, 0), OrbeVfx.cor_de(d["orbe"]), 6, Vector3.UP, 1.1)


## Galho e pedrinha pegos do chão: um punhado da matéria e o brilho que corre para a mão.
static func apanha(raiz: Node, pos: Vector3, modelo: String, tipo: String, quem: Node3D = null) -> void:
	if not ve(raiz, pos):
		return
	var d := dados(modelo, tipo)
	var onde := pos + Vector3(0, 0.18, 0)
	M.estilhacos(raiz, onde, 0.2, d["pal"], {"forma": d["forma"], "qtd": 4, "tam": 0.3 if d["forma"] == "farpa" else 0.11, "vel": 2.6, "vida": 0.7, "chao": pos.y, "brilho": 0.0})
	tufos(raiz, onde, M.cor_chao(raiz, pos).lerp(d["po"], 0.5), {"qtd": 3, "tam": 0.85, "vel": 0.9, "cai": 0.2, "alfa": 0.6})
	if d["tipo"] == "madeira":
		folhas(raiz, onde, "folha", Color("4a5c22"), Color("93a850"), {"qtd": 2, "tam": 0.13, "vel": 1.8, "chao": pos.y, "vida": 1.4})
	OrbeVfx.estourar(raiz, onde + Vector3(0, 0.12, 0), d["orbe"], 0.62, quem)


# ---------------------------------------------------------------- o corpo do enfeite
# `poe` recebe a transformação em volta do pé, em eixos do mundo: quem chama aplica no nó ou na cópia do MultiMesh.

## A árvore verga para longe da batida e volta tremendo; a pedra dá um tranco. Devolve o Tween (mate-o antes de esconder).
static func balanca(dono: Node, para: Vector3, tipo: String, forca: float, poe: Callable) -> Tween:
	var tw := dono.create_tween()
	if tipo == "madeira":
		var eixo := Vector3.UP.cross(-para).normalized()
		tw.tween_method(func(s: float) -> void:
			poe.call(Transform3D(Basis(eixo, 0.045 * forca * exp(-5.0 * s) * sin(s * 21.0)), Vector3.ZERO)), 0.0, 0.7, 0.7)
	else:
		tw.tween_method(func(s: float) -> void:
			var x := 0.05 * forca * exp(-16.0 * s) * cos(s * 52.0)
			poe.call(Transform3D(Basis.from_scale(Vector3(1.0 + x * 0.5, 1.0 - x, 1.0 + x * 0.5)), -para * maxf(0.0, x) * 0.8)), 0.0, 0.26, 0.26)
	tw.tween_callback(poe.bind(Transform3D.IDENTITY))
	return tw


## A árvore cai para longe de quem bateu: estala, acelera, bate, quica de leve e afunda no chão. `fim` esconde de vez.
static func tomba(dono: Node, raiz: Node, pe: Vector3, para: Vector3, altura: float, copa: float, modelo: String, poe: Callable, fim: Callable) -> Tween:
	var rumo := -para
	var eixo := Vector3.UP.cross(rumo).normalized()
	var d := dados(modelo, "madeira")
	# deita no chão que existe daquele lado; a copa larga segura o tronco no ar
	var cai := PI * 0.5 - clampf(0.42 * copa / altura, 0.0, 0.3)
	var terreno := Efeitos._terreno(raiz)
	if terreno != null:
		var la := pe + rumo * altura * 0.7
		cai -= clampf(atan2(float(terreno.altura(la)) - pe.y, altura * 0.7), -0.45, 0.7)
	var tempo := 0.62 + 0.075 * altura
	var tw := dono.create_tween()
	tw.tween_method(func(k: float) -> void:
		poe.call(Transform3D(Basis(eixo, cai * (0.05 * k + 0.95 * pow(k, 3.1))), Vector3.ZERO)), 0.0, 1.0, tempo)
	tw.tween_callback(_caiu.bind(raiz, pe, rumo, altura, copa, d))
	tw.tween_method(func(s: float) -> void:
		poe.call(Transform3D(Basis(eixo, cai - 0.075 * absf(sin(s * PI * 2.0)) * (1.0 - s)), Vector3.ZERO)), 0.0, 1.0, 0.42)
	tw.tween_interval(0.35)
	tw.tween_method(func(k: float) -> void:
		poe.call(Transform3D(Basis(eixo, cai).scaled(Vector3.ONE * (1.0 - 0.3 * k)), Vector3(0, -k * (copa * 1.5 + 0.4), 0))), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(fim)
	return tw


## A copa bate no chão: poeira que sai de baixo dela e do tronco, folha para todo lado, lascas e o baque.
static func _caiu(raiz: Node, pe: Vector3, rumo: Vector3, altura: float, copa: float, d: Dictionary) -> void:
	if not ve(raiz, pe):
		return
	var terreno := Efeitos._terreno(raiz)
	var meio := pe + rumo * altura * 0.68
	var tronco := pe + rumo * altura * 0.25
	if terreno != null:
		meio.y = float(terreno.altura(meio))
		tronco.y = float(terreno.altura(tronco))
	var terra := M.cor_chao(raiz, meio).lerp(Color(0.84, 0.76, 0.62), 0.5)
	copa = clampf(copa, 0.6, 2.4)
	M.poeira(raiz, meio, copa, d["pal"], {"qtd": 14, "tam": copa * 0.85, "de": copa * 0.75, "anda": copa * 1.1, "cor": terra, "alfa": 0.85, "calor": 0.0, "sobe": 0.9, "dura": 1.2})
	M.poeira(raiz, tronco, 0.6, d["pal"], {"qtd": 6, "tam": 0.8, "anda": 0.9, "cor": terra, "alfa": 0.8, "calor": 0.0, "sobe": 0.5, "dura": 0.9})
	M.estilhacos(raiz, tronco + Vector3(0, 0.3, 0), 0.5, d["pal"], {"forma": "farpa", "qtd": 8, "tam": 0.5, "vel": 4.4, "vida": 1.2, "brilho": 0.0, "chao": tronco.y,
			"cor_a": (d["b"] as Color).darkened(0.42), "cor_b": (d["b"] as Color).lightened(0.12)})
	if d.get("neve", false):
		tufos(raiz, meio + Vector3(0, 0.6, 0), Color(0.88, 0.93, 1.0), {"qtd": 8, "tam": copa * 1.1, "vel": 3.0, "cai": 1.2, "vida": 1.2, "alfa": 0.85, "raio": copa * 0.7})
	if d.has("copa"):
		var c: Array = d["copa"]
		folhas(raiz, meio + Vector3(0, copa * 0.5, 0), c[1], c[2], c[3], {"qtd": int(20 * minf(1.2, float(c[4]))), "casca": Vector3(copa, copa * 0.6, copa), "vel": 3.2, "chao": meio.y, "vida": 2.4, "acesa": float(d.get("brasas", 0.0))})
	if d.has("brasas"):
		_brasas(raiz, meio + Vector3(0, 0.3, 0), d, Vector3.UP, 12)
	Fx.play_em("impacto_pesado", meio, -4.0, 0.1, 0.8)


## Sai do chão: cresce, passa um pouco do tamanho e assenta.
static func brota(dono: Node, poe: Callable, dura: float = 0.55) -> Tween:
	var cresce := func(k: float) -> void:
		poe.call(Transform3D(Basis.from_scale(Vector3(lerpf(0.45, 1.0, k), k, lerpf(0.45, 1.0, k)).max(Vector3.ONE * 0.01)), Vector3.ZERO))
	cresce.call(0.04)
	var tw := dono.create_tween()
	tw.tween_method(cresce, 0.04, 1.0, dura).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(poe.bind(Transform3D.IDENTITY))
	return tw


# ---------------------------------------------------------------- peças

## Lascas compridas de madeira clara e um pouco de casca escura.
static func _farpas(raiz: Node, onde: Vector3, pal: Dictionary, d: Dictionary, forca: float, chao: Dictionary) -> void:
	var sai: Vector3 = chao["dir"]
	var miolo: Color = d["b"]
	M.estilhacos(raiz, onde, 0.16, pal, {"forma": "farpa", "qtd": int(ceilf(8.0 * forca)), "tam": 0.6 * sqrt(forca), "vel": 4.5 * sqrt(forca), "alto": 0.85, "dir": sai * 0.8,
			"vida": 0.95, "chao": chao["chao"], "cor_a": miolo.darkened(0.42), "cor_b": miolo.lightened(0.12), "brilho": 0.0})
	M.estilhacos(raiz, onde, 0.14, pal, {"qtd": int(ceilf(4.0 * forca)), "tam": 0.17, "vel": 3.6, "alto": 0.8, "dir": sai * 0.75, "vida": 0.8, "chao": chao["chao"],
			"cor_a": (d["a"] as Color).darkened(0.3), "cor_b": (d["a"] as Color).lightened(0.12), "brilho": 0.0})
	if d.has("gotas"):
		var g: Color = d["gotas"]
		M.estilhacos(raiz, onde, 0.14, C.paleta(g, {"materia": "lodo", "materia_a": g.darkened(0.55), "materia_b": g, "fumaca": g.darkened(0.3)}), {"forma": "gota", "qtd": 5, "tam": 0.2, "vel": 3.6,
				"dir": sai * 0.6, "vida": 0.6, "chao": chao["chao"], "brilho": 0.8 if d.has("luz") else 0.0})
		if d.has("luz"):
			centelhas(raiz, onde, d["luz"], 3, sai)


static func _cacos(raiz: Node, onde: Vector3, pal: Dictionary, d: Dictionary, forca: float, chao: Dictionary) -> void:
	var cristal: bool = d["tipo"] == "cristal"
	var sai: Vector3 = chao["dir"]
	M.estilhacos(raiz, onde, 0.2, pal, {"forma": d["forma"], "qtd": int(ceilf(6.0 * forca)), "tam": (0.36 if d["forma"] == "cristal" else 0.27) * sqrt(forca), "vel": 4.3 * sqrt(forca), "alto": 0.85,
			"dir": sai * 0.8, "vida": 1.0, "chao": chao["chao"], "brilho": 1.0 if cristal else 0.0})
	M.estilhacos(raiz, onde, 0.18, pal, {"forma": d["forma"], "qtd": int(ceilf(6.0 * forca)), "tam": 0.13, "vel": 5.2, "alto": 0.85, "dir": sai * 0.7, "vida": 0.7, "chao": chao["chao"],
			"brilho": 1.0 if cristal else 0.0})


## O tinido da ferramenta: estrela curta e riscos.
static func _faisca(raiz: Node, onde: Vector3, pal: Dictionary, sai: Vector3, qtd: int, tam: float) -> void:
	var e := K.estrela(raiz, Vector3.ZERO, tam, pal, {"dura": 0.13, "giro": randf() * PI})
	if e != null:
		e.global_position = onde + sai * 0.08
	if qtd > 0:
		M.faiscas(raiz, onde, 0.3, pal, {"qtd": qtd, "dir": sai * 0.9, "alto": 0.8, "vida": 0.4, "vel": 5.2 + 1.8 * tam, "largo": 0.045})


## Brasas soltas que sobem e apagam (madeira queimada, pedra de lava).
static func _brasas(raiz: Node, onde: Vector3, d: Dictionary, sai: Vector3, qtd: int) -> void:
	var no := C.temporario(raiz, onde, "Brasas", 1.9)
	var p := C.residuos(no, Vector3.ZERO, 0.22, 0.13, C.n(qtd), 1.2, [d["luz"], Color(1.0, 0.72, 0.3)], [0.8, 0.2], "brasa", 0.9, 2.4)
	p.direction = (sai * 0.8 + Vector3.UP).normalized()


## Neve que se solta do alto.
static func _neve(raiz: Node, pe: Vector3, altura: float, quanta: float, copa: float) -> void:
	tufos(raiz, pe + Vector3(0, altura * 0.55, 0), Color(0.88, 0.93, 1.0), {"qtd": int(ceilf(7.0 * quanta)), "tam": clampf(altura * 0.2, 0.5, 1.2), "vel": 0.7, "cai": 3.6, "vida": 0.95, "alfa": 0.8,
			"raio": copa * 0.9, "dir": Vector3.DOWN})


## O tranco no tronco solta folhas (ou neve, ou cinza) da casca da copa: por dentro, a câmera do alto não as veria.
static func _cai_da_copa(raiz: Node, pe: Vector3, altura: float, d: Dictionary, quanta: float, copa: float) -> void:
	if altura < 2.2:
		return
	if d.get("neve", false):
		_neve(raiz, pe, altura, quanta, copa)
	if not d.has("copa"):
		return
	var c: Array = d["copa"]
	var qtd := int(round(16.0 * quanta * float(c[4])))
	if qtd > 0:
		folhas(raiz, pe + Vector3(0, altura * 0.66, 0), c[1], c[2], c[3], {"qtd": qtd, "casca": Vector3(copa, altura * 0.24, copa), "vel": 1.3, "chao": pe.y, "vida": 1.9, "acesa": float(d.get("brasas", 0.0))})


## Folhas soltas que descem balançando e pousam. `forma`: folha, agulha, petala ou cinza.
## op: "qtd" (6), "tam" (m; 0,34), "raio" (0,2: de onde saem) ou "casca" (Vector3: a superfície de uma copa com esses raios),
## "vel" (1,6 m/s para fora e para cima), "dir", "vida" (s até sumir), "chao" (y do chão; sem isso, o de `pos`), "atraso",
## "acesa" (0–1: beira em brasa).
static func folhas(raiz: Node, pos: Vector3, forma: String, na_sombra: Color, na_luz: Color, op: Dictionary = {}) -> Node3D:
	if not ve(raiz, pos):
		return null
	var qtd := C.n(int(op.get("qtd", 6)))
	var jeito: Array = JEITO[forma]
	var tam := float(op.get("tam", jeito[1]))
	var raio := float(op.get("raio", 0.2))
	var casca: Vector3 = op.get("casca", Vector3.ZERO)
	var vel := float(op.get("vel", 1.6))
	var dir: Vector3 = op.get("dir", Vector3.ZERO)
	var piso := float(op.get("chao", pos.y))
	var vida := float(op.get("vida", (pos.y - piso) / float(jeito[2]) + 1.6))
	var m := ShaderMaterial.new()
	m.shader = FOLHA
	m.set_shader_parameter("t", 0.0)
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
	m.set_shader_parameter("forma", jeito[0])
	m.set_shader_parameter("cai", jeito[2])
	m.set_shader_parameter("balanca", jeito[3])
	m.set_shader_parameter("vida", vida)
	m.set_shader_parameter("cor_a", na_sombra)
	m.set_shader_parameter("cor_b", na_luz)
	m.set_shader_parameter("acesa", float(op.get("acesa", 0.0)))
	m.set_shader_parameter("piso", piso)
	if not _cache.has("folha"):
		var g := PlaneMesh.new()
		g.size = Vector2.ONE
		g.subdivide_width = 1
		g.subdivide_depth = 3
		_cache["folha"] = g
	var mm := M._multi(_cache["folha"], qtd)
	for i in qtd:
		var a := TAU * (i + randf()) / qtd
		var fora := Vector3(cos(a), 0, sin(a))
		var p := fora * raio * sqrt(randf()) + Vector3(0, raio * randf_range(-0.5, 0.5), 0)
		if casca != Vector3.ZERO:
			var y := randf_range(-0.35, 0.8)
			p = (fora * sqrt(1.0 - y * y) + Vector3(0, y, 0)) * casca
		var v0 := (fora * randf_range(0.3, 1.0) + dir * randf_range(0.4, 1.1) + Vector3(0, randf_range(0.1, 1.1), 0)) * vel
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * tam * randf_range(0.7, 1.35)), p))
		mm.set_instance_custom_data(i, Color(v0.x, v0.y, v0.z, randf()))
	var no := M._peca(raiz, "Folhas", null, m, pos, 0.0)
	var r := maxf(raio, casca.x) + vel + 0.8
	var fundo := pos.y - piso + 1.0
	M._no_multi(no, mm, m, AABB(Vector3(-r, -fundo, -r), Vector3(r * 2.0, fundo + r + casca.y, r * 2.0)))
	M._relogio(no, m, vida + 0.1, op)
	return no


## [forma em folha.gdshader, tamanho em m, m/s caindo, balanço em m]
const JEITO := {"folha": [0, 0.36, 1.15, 0.4], "agulha": [3, 0.42, 1.7, 0.18], "petala": [2, 0.28, 0.85, 0.46], "cinza": [4, 0.24, 0.7, 0.34]}


## Baforada de pó no ar, que recebe a luz da cena. op: "qtd" (4), "tam" (0,5 m), "dir" (para onde vai), "vel" (1), "cai"
## (m/s²; negativo sobe), "vida" (0,8), "alfa" (0,55), "raio" (0,1: de onde sai), "atraso".
static func tufos(raiz: Node, pos: Vector3, cor: Color, op: Dictionary = {}) -> CPUParticles3D:
	if not ve(raiz, pos):
		return null
	var vida := float(op.get("vida", 0.8))
	var atraso := float(op.get("atraso", 0.0))
	var no := C.temporario(raiz, pos, "Po", vida * 1.3 + atraso + 0.2)
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = C.n(int(op.get("qtd", 4)))
	p.lifetime = vida
	p.lifetime_randomness = 0.35
	p.explosiveness = 0.9
	p.mesh = M.tufo(snappedf(float(op.get("tam", 0.5)), 0.05))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = float(op.get("raio", 0.1))
	var dir: Vector3 = op.get("dir", Vector3.UP)
	p.direction = dir if dir.length() > 0.01 else Vector3.UP
	p.spread = 55.0
	var vel := float(op.get("vel", 1.0))
	p.initial_velocity_min = vel * 0.4
	p.initial_velocity_max = vel * 1.3
	p.damping_min = vel * 0.7
	p.damping_max = vel * 1.2
	p.gravity = Vector3(0, -float(op.get("cai", 0.6)), 0)
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.2
	p.scale_amount_curve = C.curva(0.55, 1.6)
	p.color_ramp = C.rampa(float(op.get("alfa", 0.55)), true)
	p.color = cor.srgb_to_linear()  # o shader do pó lê a cor do vértice como veio
	no.add_child(p)
	C.depois(p, atraso, p.set.bind("emitting", true))
	return p


## Centelhas de quatro pontas na cor da matéria (as mesmas dos orbes). `para`: rumo em que saltam.
static func centelhas(raiz: Node, pos: Vector3, cor: Color, qtd: int, para: Vector3, escala: float = 0.8) -> void:
	if not ve(raiz, pos):
		return
	var no := C.temporario(raiz, pos, "Centelhas", 0.95)
	no.scale = Vector3.ONE * escala
	no.add_child(OrbeVfx._centelhas(cor, C.n(qtd), para.normalized() * 0.6))


## O que foi ganho corre para quem colheu, na cor do orbe daquele material.
static func ganho(raiz: Node, pos: Vector3, orbe: String, quem, qtd: int = 3) -> void:
	if quem == null or not is_instance_valid(quem) or not ve(raiz, pos):
		return
	var no := C.temporario(raiz, pos, "Ganho", 0.95)
	no.scale = Vector3.ONE * 0.7
	no.add_child(OrbeVfx._centelhas(OrbeVfx.cor_de(orbe), C.n(qtd), (quem as Node3D).global_position + Vector3(0, 1.0, 0) - pos))


# ---------------------------------------------------------------- ofício

## Martelo na obra (V, conserto, moradores): prego que tine, pó de madeira e uma farpa ou outra.
static func martelada(raiz: Node, pos: Vector3, forca: float = 1.0) -> void:
	if not ve(raiz, pos):
		return
	var d := dados("", "madeira")
	_faisca(raiz, pos, d["faisca"], Vector3.UP, 4, 0.34 * forca)
	M.estilhacos(raiz, pos, 0.1, d["pal"], {"forma": "farpa", "qtd": 4, "tam": 0.26, "vel": 2.6, "vida": 0.5, "chao": pos.y - 0.5, "brilho": 0.0,
			"cor_a": (d["b"] as Color).darkened(0.42), "cor_b": (d["b"] as Color).lightened(0.12)})
	tufos(raiz, pos, d["po"], {"qtd": 3, "tam": 0.75, "vel": 1.1, "cai": 0.3, "vida": 0.6, "alfa": 0.6})


## Vapor que sai de uma panela no fogo, sem parar (presa em `pai`; dorme fora da tela).
static func vapor(pai: Node3D, onde: Vector3, tam: float = 1.1, qtd: int = 7, cor: Color = Color(0.86, 0.85, 0.82)) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Vapor"
	p.amount = qtd
	p.lifetime = 2.4
	p.lifetime_randomness = 0.3
	p.mesh = M.tufo(tam)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3.UP
	p.spread = 14.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.75
	p.gravity = Vector3(0.12, 0.05, 0.0)
	p.scale_amount_curve = C.curva(0.5, 1.7)
	p.color_ramp = C.rampa(0.55, true)
	p.color = cor.srgb_to_linear()
	p.position = onde
	p.add_to_group("particulas_fixas")
	pai.add_child(p)
	return p


# ---------------------------------------------------------------- malhas (feitas uma vez)

## Farpa de madeira: 1 m de comprido, chata, torta, com as pontas rasgadas. Entra na caixa de peças com o nome "farpa"
## (as cores do vértice são as que estilhaco.gdshader lê: r distância até a quina, g sorteio da face, b altura, a peça).
static func _malha_farpa() -> void:
	if M._cache.has("m|farpa"):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# três cortes ao longo do comprimento: largura, grossura, desvio
	var y := [-0.5, -0.18, 0.2, 0.5]
	var larg := [0.03, 0.085, 0.07, 0.012]
	var gros := [0.012, 0.035, 0.028, 0.006]
	var torto := [0.02, 0.0, 0.015, 0.05]
	var aneis: Array = []
	for i in 4:
		aneis.append([Vector3(torto[i] - larg[i], y[i] - (0.06 if i == 0 else 0.0), -gros[i]), Vector3(torto[i] + larg[i], y[i], -gros[i]),
				Vector3(torto[i] + larg[i], y[i] + (0.05 if i == 3 else 0.0), gros[i]), Vector3(torto[i] - larg[i], y[i], gros[i])])
	for i in 3:
		for j in 4:
			var a: Vector3 = aneis[i][j]
			var b: Vector3 = aneis[i][(j + 1) % 4]
			var c: Vector3 = aneis[i + 1][(j + 1) % 4]
			var e: Vector3 = aneis[i + 1][j]
			var n := (b - a).cross(e - a).normalized()
			var sorte := 0.35 + 0.45 * fposmod(sin(float(i * 7 + j * 3)) * 43.7, 1.0)
			for p in [a, c, b, a, e, c]:
				st.set_normal(n)
				st.set_color(Color(0.05, sorte, 0.7, 0.5))
				st.add_vertex(p)
	st.index()
	M._cache["m|farpa"] = st.commit()


# ---------------------------------------------------------------- palco (tests/palco_mundo.tscn)

const MOSTRA := ["madeira", "pinheiro", "pinheiro_neve", "betula", "flor", "brejo", "queimada", "ambar", "pedra", "musgo", "ferro", "obsidiana", "gelo", "sal", "cristal_eco", "enxofre",
	"pedra_quebra", "ferro_quebra", "gelo_quebra", "sal_quebra", "eco_quebra", "tomba", "tomba_neve", "tomba_flor", "volta_arvore", "volta_pedra", "galho", "pedrinha", "martelada", "vapor", "folhas"]
const AMOSTRA := {"madeira": ["rec_arvore_b", 5.4], "pinheiro": ["rec_arvore_a", 5.4], "pinheiro_neve": ["nat_pinheiro_neve", 5.4], "betula": ["nat_arvore_betula", 5.4], "flor": ["nat_arvore_flor_rosa", 5.0],
	"brejo": ["nat_arvore_brejo_chorao", 5.4], "queimada": ["nat_arvore_brasa", 5.0], "ambar": ["nat_arvore_ambar", 5.4], "pedra": ["rec_rocha_a", 1.5], "musgo": ["rec_rocha_musgo", 1.4],
	"ferro": ["rec_veio_ferro", 1.6], "obsidiana": ["rec_obsidiana", 2.1], "gelo": ["rec_bloco_gelo", 2.0], "sal": ["rec_sal", 1.95], "cristal_eco": ["rec_cristal_eco", 2.2], "enxofre": ["rec_enxofre", 1.3],
	"eco": ["rec_cristal_eco", 2.2], "tomba": ["rec_arvore_b", 5.4], "tomba_neve": ["nat_pinheiro_neve", 5.4], "tomba_flor": ["nat_arvore_flor_rosa", 5.0], "volta_arvore": ["nat_arvore_betula", 5.2], "volta_pedra": ["rec_rocha_a", 1.5]}


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var de := pos + Vector3(-1.1, 0, 1.3)
	match nome:
		"galho":
			apanha(raiz, pos, "galho", "madeira")
		"pedrinha":
			apanha(raiz, pos, "nat_pedrinha", "pedra")
		"martelada":
			martelada(raiz, pos + Vector3(0, 0.9, 0))
		"vapor":
			vapor(C.temporario(raiz, pos, "Panela", 5.0), Vector3(0, 0.8, 0)).preprocess = 2.0
		"folhas":  # uma forma ao lado da outra
			for c in [["folha", -1.6, "betula"], ["agulha", -0.8, "abeto"], ["petala", 0.0, "flor_rosa"], ["cinza", 0.8, "queimad"], ["folha", 1.6, "outono"]]:
				var copa: Array = COPAS[COPAS.find_custom(func(x): return x[0] == c[2])]
				folhas(raiz, pos + Vector3(c[1], 1.6, 0), c[0], copa[2], copa[3], {"qtd": 6, "raio": 0.3, "vel": 0.6, "chao": pos.y, "acesa": 1.0 if c[0] == "cinza" else 0.0})
		_:
			var base := nome.trim_suffix("_quebra")
			var am: Array = AMOSTRA[base]
			var tipo := "sal" if base in ["sal", "enxofre"] else ("madeira" if float(am[1]) > 4.0 else "pedra")
			var alt := float(am[1])
			var no := C.temporario(raiz, pos, "Amostra", 6.0)
			var visual := Node3D.new()
			no.add_child(visual)
			var obj: Node3D = (load("res://scripts/tripo.gd") as GDScript).objeto(visual, am[0], Vector3(0, alt, 0), 0.0, 4500)
			var malha := obj.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			var poe := func(t: Transform3D) -> void:
				if is_instance_valid(visual):
					visual.transform = t
			var op := medidas(malha.global_transform * malha.get_aabb(), {"de": de, "raio": 0.45 if tipo == "madeira" else 0.8})
			if nome.begins_with("volta"):
				renasce(no, raiz, pos, am[0], tipo, op, poe)
			elif nome.begins_with("tomba") or nome.ends_with("_quebra"):
				batida(raiz, pos, am[0], tipo, op)
				acaba(no, raiz, pos, am[0], tipo, op, poe, visual.hide)
			else:
				golpe(no, raiz, pos, am[0], tipo, op, poe)
