## Efeitos de cada golpe do jogador, na hora que o movimento pede. SÓ VISUAL: roda em cada máquina, a partir dos avisos
## da coreografia (player.evento_do_golpe), então o convidado vê o mesmo sem nada a mais na rede. As habilidades ficam em
## vfx_habilidades.gd. As peças vêm de vfx_cortes.gd (cortes e luz) e vfx_malhas.gd (pedras, estouros, poeira); os nomes
## dos golpes são os de combos.gd.
##   ARMAS   como é o corte de cada arma (cor, recorte, grossura)
##   _corte  a arma entrou na parte rápida: meia-lua no caminho dela, ou agulha nos golpes de ponta
##   _acerto a arma chegou: a receita de cada arma (_martelo, _lanca_sal...)
##   Carga   o ataque pesado sendo segurado: a arma acende e a luz se junta na ponta
extends RefCounted

const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Combos = preload("res://scripts/combos.gd")
const Coreografia = preload("res://scripts/coreografia.gd")
const SonsGolpes = preload("res://scripts/sons_golpes.gd")
const Fichas = preload("res://scripts/armas/fichas.gd")

const CIMA := Vector3.UP

## Sem elemento: o aço das espadas e o punho nu.
const ACO := {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.66, 0.8, 1.0), "borda": Color(0.13, 0.17, 0.26), "fumaca": Color(0.55, 0.53, 0.5),
	"acento": Color(0.9, 0.95, 1.0), "queimado": Color(0.08, 0.07, 0.07), "materia": "pedra"}
const PUNHO := {"nucleo": Color(1.0, 0.98, 0.9), "energia": Color(1.0, 0.8, 0.46), "borda": Color(0.3, 0.19, 0.1), "fumaca": Color(0.6, 0.54, 0.46),
	"acento": Color(1.0, 0.92, 0.7), "queimado": Color(0.09, 0.07, 0.05), "materia": "pedra"}

## "pal": paleta sem elemento. "puxa": [cor da paleta, quanto]: tinge a energia, para duas armas do mesmo elemento não
## ficarem iguais. "satura": a mesma cor, mais viva. "materia": a pedra que sai do chão. "corte": op das meias-luas (vfx_cortes.gd).
const ARMAS := {
	"maos": {"pal": PUNHO, "corte": {"pontas": "agulha", "dentes": 1.0, "grosso": 0.55, "fundo": 0.3, "corpo": 0.8, "estica": 1.35}},
	"machado_madeira": {"corte": {"pontas": "lasca", "dentes": 0.9, "grosso": 0.7, "fundo": 0.35, "corpo": 1.0, "brilho": 1.2}},
	"machado_pedra": {"puxa": ["borda", 0.12], "corte": {"pontas": "lasca", "dentes": 1.7, "grosso": 1.0, "fundo": 0.65, "corpo": 1.0, "inclina": 0.18}},
	"martelo_pedra": {"materia": "pedra", "corte": {"pontas": "lasca", "dentes": 1.3, "grosso": 0.95, "fundo": 0.5, "corpo": 1.0, "riscos": Vector2(1.1, 0.12)}},
	"lanca_sal": {"corte": {"pontas": "agulha", "dentes": 1.6, "grosso": 0.75, "fundo": 0.75, "corpo": 0.95}},
	"racha_nevoa": {"satura": 1.7, "corte": {"pontas": "agulha", "dentes": 1.2, "grosso": 0.7, "fundo": 0.55, "treme": 0.2, "corre": 3.2, "some": 0.24, "corpo": 1.0, "brilho": 1.4}},
	"lanca_mare": {"corte": {"pontas": "onda", "dentes": 2.2, "grosso": 0.85, "fundo": 0.6, "cai": 0.5, "corpo": 0.95, "riscos": Vector2(0.9, 0.1), "lambe": 0.25}},
	"lamina_sino": {"puxa": ["acento", 0.3], "corte": {"pontas": "chama", "dentes": 1.4, "grosso": 0.75, "fundo": 0.5, "lambe": 0.5, "dupla": 1.0, "corpo": 0.95}},
	"tenaz_carapacu": {"corte": {"garras": 3, "pontas": "agulha", "dentes": 0.8, "grosso": 0.4, "fundo": 0.3, "corpo": 1.0}},
	"malho_lodo": {"materia": "lodo", "puxa": ["borda", 0.66], "corte": {"pontas": "onda", "dentes": 2.0, "grosso": 1.0, "fundo": 0.75, "cai": 0.9, "corpo": 1.25,
		"brilho": 0.35, "some": 0.42, "riscos": Vector2(0.7, 0.1), "lambe": 0.7}},
	"fuso_cinza": {"puxa": ["acento", 0.6], "corte": {"pontas": "agulha", "dentes": 2.6, "grosso": 0.65, "fundo": 0.7, "dupla": 0.8, "corpo": 0.95}},
	"badalo_arauto": {"puxa": ["acento", 1.0], "corte": {"pontas": "onda", "dentes": 1.1, "grosso": 0.8, "fundo": 0.25, "dupla": 1.0, "corpo": 1.0}},
	"maca_fonte": {"puxa": ["acento", 0.6], "corte": {"pontas": "onda", "dentes": 1.7, "grosso": 0.8, "fundo": 0.55, "cai": 0.8, "corpo": 0.95, "lambe": 0.3}},
	"cetro_brasa_negra": {"corte": {"pontas": "chama", "dentes": 1.9, "grosso": 1.0, "fundo": 0.75, "lambe": 0.8, "corpo": 1.0, "some": 0.36}},
	"cajado_aprendiz": {},
	"cajado_triade": {},
	"espada_vigia": {"pal": ACO, "corte": {"pontas": "agulha", "dentes": 0.8, "grosso": 0.6, "fundo": 0.3, "corpo": 0.9}},
	"espada_sal": {"corte": {"pontas": "agulha", "dentes": 1.2, "grosso": 0.62, "fundo": 0.45, "corpo": 0.95}},
}

## A linha da arma: desta tabela ou do arquivo dela (scripts/armas).
static func visual(arma: String) -> Dictionary:
	return ARMAS[arma] if ARMAS.has(arma) else Fichas.dado(arma, "VISUAL", {})


## Golpes de ponta: agulha de luz no lugar da meia-lua -> meia largura (m).
const PONTA := {"jab": 0.2, "cruzado": 0.24, "sal_estocada": 0.24, "sal_alta": 0.24, "sal_cravo": 0.3, "sal_cravo_forte": 0.34, "mare_estocada": 0.42,
	"sino_ponta": 0.36, "fuso_pica": 0.18, "fuso_pica_alto": 0.18, "fuso_broca": 0.36, "cetro_estocada": 0.4, "vigia_estocada": 0.22}
## Chão que acende: pinta em vez de somar luz, senão de dia vira mancha branca na grama.
const CHAO := {"tinge": 0.8, "brilho": 0.6, "escurece": 0.35}
## Água e lodo: riscos largos (os finos dos outros materiais viram pelo).
const LISO := {"liso": 1.0, "riscos": Vector2(1.6, 0.25), "pontas": "onda", "petalas": 1.0}
## O corpo das peças 3D [fundo, claro]: mais fechado que o padrão, porque de dia o claro vira mancha branca na grama. A
## pedra é a do lugar (com_chao).
const CORPOS := {"gelo": [Color(0.03, 0.13, 0.26), Color(0.2, 0.47, 0.66)], "lodo": [Color(0.06, 0.04, 0.022), Color(0.3, 0.21, 0.12)]}
## Pó de sal e de gelo: mais claro que isto vira algodão no sol.
const PO_SAL := Color(0.62, 0.76, 0.87)
## Socos dados com a mão esquerda.
const CANHOTOS := ["jab", "gancho"]
## Quem bate não é a ponta da arma: o pé do cetro no chão, a face do escudo. A meia-lua dela sobraria solta no ar.
const SEM_CORTE := ["cetro_batida", "vigia_escudada"]


## Aviso da coreografia: ev = [segundo, nome, ...].
static func evento(p, nome: String, ev: Array) -> void:
	if not Combos.GOLPES.has(nome) or not C.ok(p.main) or p.corpo == null or not visivel():
		return
	if Combos.eh_tiro(nome) and String(ev[1]) != "prepara":
		return  # quem se vê é o projétil (vfx_tiro.gd)
	match String(ev[1]):
		"prepara":
			_prepara(p)
		"corte":
			_corte(Golpe.new(p, nome, com_chao(paleta(String(p.weapon_id)), p.main, p.global_position)))
		"acerto":
			_acerto(Golpe.new(p, nome, com_chao(paleta(String(p.weapon_id)), p.main, p.global_position)))


## Sem tela não há o que desenhar; os testes que contam nós ligam com VFX_SEM_TELA.
static func visivel() -> bool:
	return DisplayServer.get_name() != "headless" or OS.has_environment("VFX_SEM_TELA")


## Paleta da arma: a do elemento, puxada para o tom dela. `el`: elemento de quem a segura, se não for o dela (Mago).
static func paleta(arma: String, el: String = "") -> Dictionary:
	if el != "" and el != Elementos.da_arma(arma):
		return Elementos.paleta(el).duplicate()
	var e: Dictionary = visual(arma)
	var pal: Dictionary = (e["pal"] if e.has("pal") else Elementos.paleta(Elementos.da_arma(arma))).duplicate()
	if e.has("puxa"):
		pal["energia"] = (pal["energia"] as Color).lerp(pal[e["puxa"][0]], float(e["puxa"][1]))
	if e.has("satura"):
		var c: Color = pal["energia"]
		pal["energia"] = Color.from_hsv(c.h, minf(1.0, c.s * float(e["satura"])), c.v)
	if e.has("materia"):
		pal["materia"] = e["materia"]
	if e.get("materia", "") == "lodo":
		pal["nucleo"] = (pal["energia"] as Color).lerp(pal["nucleo"], 0.35)  # barro molhado: o claro é só o brilho dele
		return M.na_luz(pal)
	return pal


## A paleta com o corpo das peças 3D: a pedra que sai do chão é a do lugar, só que escura (clara, some na grama de dia).
static func com_chao(pal: Dictionary, raiz: Node, pos: Vector3) -> Dictionary:
	var r := pal.duplicate()
	var feita := M.materia_de(r)
	if feita == "pedra":
		var chao := M.cor_chao(raiz, pos)
		r["materia_a"] = chao.darkened(0.85).lerp(Color(0.07, 0.06, 0.05), 0.5)
		r["materia_b"] = chao.darkened(0.3).lerp(Color(0.24, 0.21, 0.18), 0.6)
	elif CORPOS.has(feita):
		r["materia_a"] = CORPOS[feita][0]
		r["materia_b"] = CORPOS[feita][1]
	return r


## Tudo o que as receitas perguntam sobre o golpe em andamento.
class Golpe extends RefCounted:
	var raiz: Node
	var p
	var nome := ""
	var arma := ""
	var nivel := 0           # 0 combo, 1 pesado, 2 carregado
	var pe := Vector3.ZERO   # chão embaixo do jogador
	var frente := Vector3.FORWARD
	var lado := Vector3.RIGHT  # esquerda do personagem
	var base := Transform3D.IDENTITY  # +Z para a frente, no pé
	var alcance := 2.6
	var pal := {}

	func _init(quem, golpe: String, cores: Dictionary) -> void:
		p = quem
		pal = cores
		raiz = quem.main
		nome = golpe
		arma = String(quem.weapon_id)
		nivel = Combos.nivel(golpe)
		frente = quem.facing
		frente.y = 0.0
		frente = frente.normalized() if frente.length() > 0.01 else Vector3.FORWARD
		lado = CIMA.cross(frente)
		pe = quem.global_position
		base = Transform3D(Basis(lado, CIMA, frente), pe)
		alcance = float(Game.WEAPONS.get(arma, {}).get("alcance", 2.6)) + float(Combos.golpe(golpe)["alcance"])

	func forte() -> bool:
		return nivel == 2

	## Da mão até a ponta (m). O punho nu termina nele mesmo.
	func comprimento() -> float:
		return 0.06 if arma == "maos" else float(p.corpo.comprimento)

	## Mão e ponta da arma no instante do acerto, no mundo (a da esquerda se é ela quem bate; `qual` = "dir" ou "esq" pede
	## uma). No soco: o ombro e a mão.
	func arma_no_acerto(mais: float = 0.0, qual: String = "") -> Array:
		var t := float(Coreografia.feito(nome)["acerto"]) + mais
		var a: Array = Coreografia.arma_em(nome, t, comprimento(), qual)
		if p.corpo.tipo == "manopla":
			return [base * Vector3(0, 1.3, 0.1), base * (a[1] as Vector3)]
		if arma == "maos":
			return [base * Vector3(0, 1.3, 0.1), base * (Coreografia.livre_em(nome, t) if nome in CANHOTOS else a[0])]
		return [base * (a[0] as Vector3), base * (a[1] as Vector3)]

	## Chão embaixo da ponta da arma no acerto, nunca em cima do próprio jogador.
	func cai(mais: float = 0.0, minimo: float = 1.25) -> Vector3:
		var q: Vector3 = (arma_no_acerto(mais)[1] as Vector3) - pe
		return adiante(maxf(minimo, q.dot(frente)), q.dot(lado))

	## Ponto no chão a `d` metros para a frente (e `l` para o lado).
	func adiante(d: float, l: float = 0.0) -> Vector3:
		return no_chao(pe + frente * d + lado * l)

	func no_chao(v: Vector3) -> Vector3:
		var t := Efeitos._terreno(raiz)
		return Vector3(v.x, Efeitos.altura_chao(t, v) if t != null and M._segue(raiz, pe) else pe.y, v.z)

	func ritmo() -> float:
		return p.corpo.coreo.ritmo if p.corpo.coreo != null else 1.0


# ---------------------------------------------------------------- a arma cortando

static func _corte(g: Golpe) -> void:
	var op: Dictionary = (visual(g.arma).get("corte", {}) as Dictionary).duplicate()
	op["ritmo"] = g.ritmo()
	op["segura"] = 0.09
	op["some"] = maxf(0.42, float(op.get("some", 0.0))) if g.nivel > 0 else float(op.get("some", 0.34))
	op.merge(Fichas.dado(g.arma, "CORTES", {}).get(g.nome, {}), true)  # o que é só deste golpe
	var ponta := float(PONTA.get(g.nome, Fichas.dado(g.arma, "PONTA", {}).get(g.nome, 0.0)))
	if ponta > 0.0:
		_estocada(g, ponta, op)
	elif not g.nome in SEM_CORTE and not g.nome in Fichas.dado(g.arma, "SEM_CORTE", []):
		if g.nome.begins_with("cetro_foice"):
			op["raio"] = g.alcance  # a foice tem o tamanho todo do golpe
		op["esquerda"] = g.nome in CANHOTOS
		K.do_golpe(g.raiz, g.base, g.nome, g.comprimento(), g.alcance, g.pal, op)
		if String(Coreografia.feito(g.nome).get("mao", "")) == "duas":
			K.do_golpe(g.raiz, g.base, g.nome, g.comprimento(), g.alcance, g.pal, M._com(op, {"lado": "esq"}))
	_acende(g, g.adiante(g.alcance * 0.45), 1.0 if g.nivel == 0 else 1.4, M._com({"dura": 0.26, "luz": 0.0}, visual(g.arma).get("chao", {})))


## O chão acende debaixo do golpe, no dobro de `raio`.
static func _acende(g: Golpe, pos: Vector3, raio: float, op: Dictionary = {}) -> void:
	M.clarao(g.raiz, pos, minf(raio, 3.2), g.pal, M._com(CHAO, op))


## O estouro inteiro (vfx_malhas.impacto) com o chão deste arquivo.
static func _impacto(g: Golpe, pos: Vector3, raio: float, op: Dictionary = {}) -> void:
	M.impacto(g.raiz, pos, raio, g.pal, M._com({"clarao": CHAO}, op))


## Coroa de água ou lodo que espirra do chão.
static func _coroa(g: Golpe, pos: Vector3, raio: float, altura: float, op: Dictionary = {}) -> void:
	var claro: Color = (g.pal["energia"] as Color).lerp(g.pal["nucleo"], 0.6)
	M.petalas(g.raiz, pos, raio, altura, g.pal, M._com(M._com(LISO, {"cor_miolo": claro, "boca": 0.55, "curva": 1.25, "sobe": 0.55, "dura": 0.5, "corpo": 0.95, "dupla": false}), op))


## Golpe de ponta: a agulha sai da mão e fura até o fim do alcance, com a arma.
static func _estocada(g: Golpe, largura: float, op: Dictionary) -> void:
	var a := g.arma_no_acerto()
	var mao: Vector3 = a[0]
	var dir: Vector3 = ((a[1] as Vector3) - mao).normalized()
	var ate := mao + dir * maxf(mao.distance_to(a[1]) + 0.25, g.alcance - Vector2(mao.x - g.pe.x, mao.z - g.pe.z).length())
	if g.p.corpo.pulso_reto():
		mao = mao.lerp(a[1], 0.6)
	var o2 := op.duplicate()
	for k in ["grosso", "dentes", "garras", "cai", "lambe"]:
		o2.erase(k)
	var j := Coreografia.janela(g.nome)
	o2["tempo"] = clampf((float(Coreografia.feito(g.nome)["acerto"]) - float(j[0])) * 0.8 / g.ritmo(), 0.02, 0.1)
	o2["some"] = 0.27 if g.nivel == 0 else 0.36
	K.estocada(g.raiz, mao - dir * 0.25, ate, largura, g.pal, o2)


# ---------------------------------------------------------------- a arma chegando

static func _acerto(g: Golpe) -> void:
	match g.arma:
		"maos":
			_maos(g)
		"machado_madeira":
			_machado_madeira(g)
		"machado_pedra":
			_machado_pedra(g)
		"martelo_pedra":
			_martelo(g)
		"lanca_sal":
			_lanca_sal(g)
		"racha_nevoa":
			_racha_nevoa(g)
		"lanca_mare":
			_lanca_mare(g)
		"lamina_sino":
			_lamina_sino(g)
		"tenaz_carapacu":
			_tenaz(g)
		"malho_lodo":
			_malho_lodo(g)
		"fuso_cinza":
			_fuso(g)
		"badalo_arauto":
			_badalo(g)
		"maca_fonte":
			_maca_fonte(g)
		"cetro_brasa_negra":
			_cetro(g)
		"espada_vigia", "espada_sal":
			_espada(g)
		_:
			var ficha := Fichas.de(g.arma)
			if ficha != null:
				ficha.call("golpe", g)


## Anel pequeno atravessado no caminho de um golpe de ponta.
static func _aro_de_ponta(g: Golpe, k: float, raio: float, op: Dictionary = {}) -> void:
	var a := g.arma_no_acerto()
	var dir: Vector3 = ((a[1] as Vector3) - (a[0] as Vector3)).normalized()
	K.aro(g.raiz, K.de_frente((a[1] as Vector3) + dir * k, dir), raio * 0.25, raio, g.pal, M._com({"pontas": "agulha", "some": 0.2, "largura": raio * 0.4}, op))


static func _estrela_na_ponta(g: Golpe, tam: float, dura: float = 0.2) -> void:
	K.estrela(g.raiz, Vector3.ZERO, tam, g.pal, {"dura": dura, "giro": randf() * 0.6}).global_position = g.arma_no_acerto()[1]


## Lascas e respingos que saltam na frente, na altura do peito.
static func _pedacos(g: Golpe, qtd: int, tam: float, op: Dictionary = {}) -> void:
	M.estilhacos(g.raiz, g.pe + g.frente * g.alcance * 0.62 + CIMA * 0.9, 0.4, g.pal, M._com({"qtd": qtd, "tam": tam, "vel": 3.6, "dir": g.frente, "vida": 1.0}, op))


static func _maos(g: Golpe) -> void:
	match g.nome:
		"jab", "cruzado":
			_aro_de_ponta(g, 0.15, 0.5 if g.nome == "jab" else 0.7)
			if g.nome == "cruzado":
				_estrela_na_ponta(g, 0.4, 0.12)
		"gancho":
			_estrela_na_ponta(g, 0.5, 0.14)
			_aro_de_ponta(g, 0.1, 0.5)
		"uppercut":
			_estrela_na_ponta(g, 0.75)
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.arma_no_acerto()[1]), 0.15, 0.75, g.pal, {"pontas": "agulha", "largura": 0.3, "some": 0.22})
			M.poeira(g.raiz, g.adiante(0.8), 0.9, g.pal, {"qtd": 7, "tam": 0.5, "alfa": 0.45})
		_:
			var o := g.cai(0.0, 0.95)
			var r := 2.1 if g.forte() else 1.45
			_impacto(g, o, r, {"peso": 0.8 + 0.5 * g.nivel, "petalas": {"pontas": "lasca", "corpo": 0.85}, "lajes": true, "cratera": {"vida": 2.0}})
			if g.forte():
				M.flor(g.raiz, o, r * 1.05, g.pal, {"qtd": 11, "altura": 0.7, "vazio": 0.72, "aneis": 1, "onda": 0.14, "vida": 0.8, "brilho": 0.4})


static func _machado_madeira(g: Golpe) -> void:
	var lenha := M._com(g.pal, {"materia_a": Color(0.2, 0.12, 0.06), "materia_b": Color(0.72, 0.5, 0.28)})
	match g.nome:
		"lenha_dir", "lenha_esq":
			M.estilhacos(g.raiz, g.pe + g.frente * g.alcance * 0.62 + CIMA * 0.9, 0.35, lenha, {"qtd": 5, "tam": 0.09, "vel": 3.4, "dir": g.frente, "vida": 1.0})
		"lenha_cima":
			var o := g.cai()
			M.fenda(g.raiz, o - g.frente * 0.5, o + g.frente * 0.8, 0.45, g.pal, {"abre": 0.06, "vida": 1.2, "abertura": 0.6})
			M.poeira(g.raiz, o, 0.9, g.pal, {"qtd": 7, "tam": 0.5, "alfa": 0.5})
			M.estilhacos(g.raiz, o, 0.5, lenha, {"qtd": 8, "tam": 0.11, "vel": 4.2, "dir": g.frente})
		_:
			# o chão abre como uma tora: racha no meio e as duas beiradas tombam para os lados
			var o := g.cai()
			var fim := g.adiante(g.alcance)
			var n := 7 if g.forte() else 5
			M.fenda(g.raiz, o - g.frente * 0.5, fim + g.frente * 0.3, 1.25 if g.forte() else 0.95, g.pal, {"abre": 0.05 * n, "vida": 2.3})
			_impacto(g, o, 1.35 if g.forte() else 1.05, {"peso": 0.7, "lajes": false, "cratera": false, "petalas": {"pontas": "lasca"}, "rumo": g.frente * 0.4})
			var l: Array = []
			for i in n:
				var k := float(i) / (n - 1)
				for s in [-1.0, 1.0]:
					var h := lerpf(0.4, 1.0 if g.forte() else 0.75, k) * randf_range(0.85, 1.15)
					l.append({"pos": o.lerp(fim, k) + g.lado * s * (0.3 + 0.14 * k), "altura": h, "largura": h * 0.95, "pende": g.lado * s * randf_range(0.95, 1.3) + g.frente * 0.2,
							"atraso": 0.045 * i})
			M.espinhos(g.raiz, l, g.pal, {"vida": 1.1, "brilho": 0.5, "esfria": 0.35})
			M.estilhacos(g.raiz, o.lerp(fim, 0.5), 1.0, lenha, {"qtd": 14 if g.forte() else 9, "tam": 0.15, "vel": 5.0, "dir": g.frente, "atraso": 0.06})


static func _machado_pedra(g: Golpe) -> void:
	match g.nome:
		"talho_largo", "talho_reves":
			M.poeira(g.raiz, g.adiante(0.6), g.alcance * 0.5, g.pal, {"qtd": 7, "arco": 1.3, "rumo": g.frente, "alfa": 0.4, "tam": 0.65, "anda": 1.5, "sobe": 0.5})
		"talho_salto":
			_impacto(g, g.cai(), 1.45, {"peso": 0.9, "petalas": {"pontas": "lasca", "corpo": 0.85}, "lajes": true, "cratera": {"vida": 1.8}, "rumo": g.frente * 0.25})
		_:
			var r := g.alcance
			for i in (3 if g.forte() else 2):
				K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * (0.35 + 0.45 * i)), r * 0.45, r * (1.0 - 0.1 * i), g.pal,
						{"pontas": "lasca", "dentes": 1.0, "some": 0.4, "atraso": 0.05 * i, "largura": r * 0.32, "abaula": 0.25, "corpo": 0.7})
			_acende(g, g.pe, r * 1.1, {"luz": 2.0})
			M.poeira(g.raiz, g.pe, r * 0.75, g.pal, {"qtd": 18, "tam": 0.95, "anda": 1.7, "sobe": 1.0})
			M.estilhacos(g.raiz, g.pe, r * 0.5, g.pal, {"qtd": 14 if g.forte() else 9, "tam": 0.16, "vel": 5.5})
			if g.forte():
				M.lajes(g.raiz, g.pe, r * 0.95, g.pal, {"brilho": 0.4})
				M.flor(g.raiz, g.pe, r, g.pal, {"qtd": 13, "altura": 0.95, "vazio": 0.8, "aneis": 1, "onda": 0.1, "pende": 0.9, "brilho": 0.4, "vida": 0.9})


static func _martelo(g: Golpe) -> void:
	match g.nome:
		"marreta_dir", "marreta_esq":
			M.poeira(g.raiz, g.adiante(0.7), g.alcance * 0.45, g.pal, {"qtd": 6, "arco": 1.2, "rumo": g.frente, "alfa": 0.35, "tam": 0.6, "anda": 1.4, "sobe": 0.5})
			M.faiscas(g.raiz, g.pe + g.frente * g.alcance * 0.7 + CIMA * 0.9, 0.6, g.pal, {"qtd": 9, "dir": g.frente})
		"marretada":
			var o := g.cai()
			_impacto(g, o, 1.25, {"peso": 0.8, "lajes": true, "cratera": {"vida": 1.9}, "rumo": g.frente * 0.3})
			M.flor(g.raiz, o, 0.95, g.pal, {"qtd": 6, "altura": 0.62, "vazio": 0.7, "aneis": 1, "centro": false, "brilho": 0.45, "vida": 0.8})
		_:
			# clarão, terra para cima e a fila de rochas em ponta que corre para a frente, cada uma maior que a outra
			var o := g.cai()
			var forte := g.forte()
			var qtd := 8 if forte else 7
			var maior := 2.3 if forte else 1.75
			_impacto(g, o, 1.75 if forte else 1.25, {"peso": 1.5 if forte else 1.0, "cratera": forte, "lajes": forte, "coluna": {"dura": 0.5} if forte else false,
					"rumo": g.frente * 0.25})
			var cabe := g.alcance - Vector2(o.x - g.pe.x, o.z - g.pe.z).length()
			M.linha_espinhos(g.raiz, o + g.frente * 0.45, g.frente, g.pal, {"qtd": qtd, "passo": maxf(0.35, (cabe - 0.3) / qtd), "de_altura": 0.55, "ate_altura": maior,
					"intervalo": 0.065, "leque": 3 if forte else 1, "abre": 0.36, "pende": 0.62, "brilho": 0.5, "esfria": 0.45, "vida": 1.35})


static func _lanca_sal(g: Golpe) -> void:
	match g.nome:
		"sal_estocada", "sal_alta":
			_aro_de_ponta(g, 0.5, 0.6)
			_pedacos(g, 5, 0.08)
		"sal_varrida":
			# a varrida deixa sal em pé no caminho
			var l: Array = []
			for i in 9:
				var a := lerpf(-1.05, 1.05, i / 8.0)
				var d := g.frente.rotated(CIMA, a)
				l.append({"pos": g.no_chao(g.pe + d * g.alcance * randf_range(0.8, 0.92)), "altura": randf_range(0.3, 0.6), "pende": d * 0.6, "atraso": 0.012 * i})
			M.espinhos(g.raiz, l, g.pal, {"vida": 0.7, "some": 0.35, "brilho": 0.7, "esfria": 0.3})
		"sal_cravo":
			var o := g.cai()
			var cabe := g.alcance - Vector2(o.x - g.pe.x, o.z - g.pe.z).length()
			_acende(g, o, 1.6)
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.15), 0.3, 1.5, g.pal, {"pontas": "agulha", "largura": 0.5})
			M.linha_espinhos(g.raiz, o, g.frente, g.pal, {"qtd": 7, "passo": maxf(0.3, cabe / 7.0), "de_altura": 0.4, "ate_altura": 1.45, "intervalo": 0.045, "pende": 0.95,
					"torto": 0.1, "pares": false, "fenda": false, "brilho": 0.75, "vida": 1.0})
			_estrela_na_ponta(g, 0.8)
		_:
			_acende(g, g.pe, g.alcance * 1.05)
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.2), 0.6, g.alcance, g.pal, {"pontas": "agulha", "largura": 1.2, "some": 0.45})
			M.flor(g.raiz, g.pe, g.alcance, g.pal, {"qtd": 22, "altura": 1.55, "vazio": 0.5, "aneis": 2, "onda": 0.2, "pende": 0.8, "brilho": 0.75})
			M.poeira(g.raiz, g.pe, g.alcance * 0.7, g.pal, {"qtd": 18, "cor": PO_SAL, "alfa": 0.45, "atraso": 0.05, "tam": 1.0})
			_estrela_na_ponta(g, 1.1, 0.26)


static func _racha_nevoa(g: Golpe) -> void:
	var peito := g.pe + CIMA * 1.05
	match g.nome:
		"raio_dir", "raio_esq":
			var l: Array = []
			for i in 3:
				var d := g.frente.rotated(CIMA, randf_range(-0.8, 0.8))
				l.append([peito + d * g.alcance * 0.7, g.no_chao(g.pe + d * g.alcance * randf_range(0.85, 1.1))])
			K.raios(g.raiz, l, g.pal, {"dura": 0.16, "largo": 0.06, "galhos": 1})
		"raio_giro":
			var l: Array = []
			for i in 7:
				var d := g.frente.rotated(CIMA, TAU * i / 7.0)
				l.append([peito + d * 0.9, g.no_chao(g.pe + d * g.alcance)])
			K.raios(g.raiz, l, g.pal, {"dura": 0.22, "largo": 0.08, "galhos": 1})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.2), 0.8, g.alcance, g.pal, {"pontas": "agulha", "treme": 0.2, "largura": 0.7})
		_:
			# a roda sai da machadada e serra o chão até o fim
			var forte := g.forte()
			var de := g.adiante(1.0)
			var tempo := 0.36 if forte else 0.32
			var raio := 1.2 if forte else 0.85
			var raiz := g.raiz
			var pal := g.pal
			var frente := g.frente
			var pinga := func(q: Vector3, _k: float) -> void:
				M.faiscas(raiz, q + CIMA * 0.1, 0.7, pal, {"qtd": 7, "dir": CIMA * 0.8 - frente * 0.4, "vel": 6.0})
				K.raios(raiz, [[q + CIMA * raio * 1.6, q + frente.rotated(CIMA, randf_range(1.0, 2.0) * (1 if randf() < 0.5 else -1)) * 0.9]], pal, {"dura": 0.15, "largo": 0.05})
			K.roda(raiz, de, frente, g.alcance - 1.0, tempo, raio, pal, {"treme": 0.12, "solta": pinga, "passo": 0.95})
			M.fenda(raiz, de, g.adiante(g.alcance), 0.75 if forte else 0.5, pal, {"abre": tempo, "vida": 1.6, "abertura": 0.6})
			_impacto(g, g.adiante(g.alcance), 1.5 if forte else 1.05, {"atraso": tempo, "peso": 0.8, "lajes": false, "cratera": {"vida": 1.5}, "petalas": {"pontas": "agulha"}})
			if forte:
				var l: Array = []
				for i in 4:
					var q := g.adiante(lerpf(1.6, g.alcance, i / 3.0), randf_range(-0.4, 0.4))
					l.append([q + Vector3(randf_range(-0.8, 0.8), 6.0, randf_range(-0.8, 0.8)), q])
				K.raios(raiz, l, pal, {"dura": 0.2, "largo": 0.14, "galhos": 2, "intervalo": 0.09, "torto": 0.15})


static func _lanca_mare(g: Golpe) -> void:
	match g.nome:
		"mare_rasteira":
			# a lança raspa o chão e a água vai na frente dela
			K.vaga(g.raiz, g.adiante(0.9), g.frente, g.alcance - 1.7, 0.3, 1.5, 0.62, g.pal)
			_pedacos(g, 6, 0.09, {"alto": 1.2})
		"mare_molinete":
			for i in 2:
				K.aro(g.raiz, K.de_frente(g.pe + g.frente * (0.8 + 0.5 * i) + CIMA * 1.1, g.frente), 0.4, 1.35 - 0.2 * i, g.pal,
						{"pontas": "onda", "largura": 0.55, "atraso": 0.05 * i, "some": 0.28, "cai": 0.3})
			_pedacos(g, 9, 0.1, {"alto": 1.3})
		"mare_estocada":
			for i in 2:
				_aro_de_ponta(g, 0.2 + 0.7 * i, 0.55 + 0.25 * i, {"pontas": "onda", "atraso": 0.03 * i})
			_pedacos(g, 7, 0.1)
		"mare_onda":
			_onda(g, g.adiante(0.9), g.frente, g.alcance - 1.5, 1.55, 1.45, 0.4)
		_:
			for s in [-1.0, 0.0, 1.0]:
				var r := g.frente.rotated(CIMA, s * 0.62)
				_onda(g, g.no_chao(g.pe + r * 1.0), r, g.alcance - 1.7, 1.5, 1.95 if s == 0.0 else 1.5, 0.44, 0.0 if s == 0.0 else 0.05)
			_acende(g, g.adiante(g.alcance * 0.5), 2.4, {"dura": 0.7})


## Onda de água ou lodo que rola, larga espuma pelos lados e arrebenta no fim.
static func _onda(g: Golpe, de: Vector3, rumo: Vector3, alcance: float, largura: float, altura: float, tempo: float, atraso: float = 0.0, op: Dictionary = {}) -> void:
	var raiz := g.raiz
	var pal := g.pal
	var lado := CIMA.cross(rumo)
	var espuma: Color = pal["fumaca"].lerp(pal["nucleo"], 0.6) if M.materia_de(pal) == "agua" else pal["borda"].lerp(pal["fumaca"], 0.4)
	var pinga := func(q: Vector3, k: float) -> void:
		for s in [-1.0, 1.0]:
			M.estilhacos(raiz, q + lado * s * largura * (0.35 + 0.35 * k), 0.25, pal, {"qtd": 3, "tam": 0.08, "vel": 3.0, "dir": lado * s, "vida": 0.8})
		M.poeira(raiz, q, largura * 0.6, pal, {"qtd": 4, "cor": espuma, "alfa": 0.4, "tam": 0.5, "anda": 0.5, "sobe": 0.35, "dura": 0.7})
	K.vaga(raiz, de, rumo, alcance, tempo, largura, altura, pal, M._com({"solta": pinga, "passo": 1.0, "atraso": atraso}, op))
	var fim := g.no_chao(de + rumo * alcance)
	var quando := tempo * 0.9 + atraso
	_coroa(g, fim, largura * 1.05, altura * 0.85, M._com({"atraso": quando, "arco": 0.55, "rumo": rumo, "pende": rumo * altura * 0.5}, op))
	M.estilhacos(raiz, fim, largura * 0.6, pal, {"qtd": 12, "tam": 0.12, "dir": rumo, "atraso": quando})
	M.poeira(raiz, fim, largura * 0.85, pal, {"qtd": 9, "cor": espuma, "alfa": 0.45, "atraso": quando, "arco": 1.6, "rumo": rumo})
	_acende(g, g.no_chao(de + rumo * alcance * 0.6), largura * 0.9, {"raio2": alcance * 0.55, "rumo": rumo, "dura": tempo + 0.3})


static func _lamina_sino(g: Golpe) -> void:
	match g.nome:
		"sino_corte", "sino_sobe":
			M.faiscas(g.raiz, g.pe + g.frente * g.alcance * 0.75 + CIMA, 0.6, g.pal, {"qtd": 10, "dir": g.frente * 0.6, "vida": 0.6, "gravidade": -1.5})
		"sino_giro":
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.7), g.alcance * 0.5, g.alcance, g.pal, {"lambe": 0.5, "dupla": 1.0, "largura": 0.8, "dentes": 2.0})
			M.faiscas(g.raiz, g.pe + CIMA * 0.8, g.alcance * 0.7, g.pal, {"qtd": 14, "vida": 0.6, "gravidade": -1.5, "de": g.alcance * 0.6})
		"sino_ponta":
			_estrela_na_ponta(g, 0.85)
			for i in 2:
				_aro_de_ponta(g, 0.15 + 0.55 * i, 0.7 - 0.15 * i, {"pontas": "chama", "lambe": 0.5, "atraso": 0.03 * i})
			M.faiscas(g.raiz, g.arma_no_acerto()[1], 0.6, g.pal, {"qtd": 12, "dir": g.frente * 1.4, "alto": 0.3, "gravidade": -1.0})
		_:
			var forte := g.forte()
			var raio := 2.0 if forte else 1.55
			var tempo := 0.34 if forte else 0.3
			var raiz := g.raiz
			var pal := g.pal
			var pinga := func(q: Vector3, k: float) -> void:
				M.faiscas(raiz, q + CIMA * 0.4, raio * 0.6, pal, {"qtd": 5, "vida": 0.7, "gravidade": -2.0, "vel": 2.6})
				if k > 0.1:
					M.clarao(raiz, q, raio * 0.8, pal, {"luz": 0.0, "dura": 0.35, "brilho": 0.7, "escurece": 0.25})
			for t in ([-0.55, 0.55] if forte else [0.12]):
				K.voa(raiz, g.adiante(1.0), g.frente, g.alcance - 0.6, tempo, raio, pal, {"pontas": "chama", "lambe": 0.55, "dupla": 1.0, "dentes": 1.6, "tomba": t, "altura": 0.95,
						"solta": pinga if t >= 0.0 else Callable(), "passo": 1.1})
			M.fenda(raiz, g.adiante(1.0), g.adiante(g.alcance + 0.2), 0.8 if forte else 0.5, pal, {"abre": tempo, "vida": 1.8, "abertura": 0.55})
			_estrela_na_ponta(g, 1.2 if forte else 0.9, 0.22)


static func _tenaz(g: Golpe) -> void:
	match g.nome:
		"tenaz_gancho", "tenaz_volta":
			_pedacos(g, 6, 0.09)
		"tenaz_esmaga":
			var o := g.cai()
			_acende(g, o, 1.4)
			M.flor(g.raiz, o, 1.05, g.pal, {"qtd": 9, "altura": 0.85, "pende": 1.0, "brilho": 0.7, "vida": 0.8})
			M.poeira(g.raiz, o, 1.0, g.pal, {"qtd": 8, "cor": PO_SAL, "alfa": 0.45})
		_:
			# a boca de gelo fecha: dentes dos dois lados tombados para o meio
			var t := 1.55 if g.forte() else 1.1
			var o := g.adiante(g.alcance * 0.62)
			var l: Array = []
			var n := 6 if g.forte() else 5
			for s in [-1.0, 1.0]:
				for i in n:
					var u := lerpf(-1.0, 1.0, float(i) / (n - 1))
					var h := (1.5 - 0.65 * absf(u)) * t * randf_range(0.9, 1.1)
					l.append({"pos": g.no_chao(o + (g.frente * u * 1.0 + g.lado * s * (1.05 - 0.4 * u * u)) * t), "altura": h, "largura": h * 0.36, "pende": -g.lado * s * 0.95 - g.frente * u * 0.3,
							"atraso": 0.012 * i})
			M.espinhos(g.raiz, l, g.pal, {"sobe": 0.09, "vida": 0.95, "some": 0.45, "brilho": 0.75, "esfria": 0.4})
			_acende(g, o, 1.9 * t)
			M.estilhacos(g.raiz, o + CIMA * 0.5 * t, 0.7 * t, g.pal, {"qtd": 12, "tam": 0.13 * t, "vel": 5.0, "atraso": 0.08})
			K.estrela(g.raiz, Vector3.ZERO, 0.95 * t, g.pal, {"dura": 0.22, "atraso": 0.07}).global_position = o + CIMA * 0.95 * t
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.2), 0.4, 1.8 * t, g.pal, {"pontas": "agulha", "atraso": 0.07, "largura": 0.6 * t})
			M.poeira(g.raiz, o, 1.2 * t, g.pal, {"qtd": 10, "cor": PO_SAL, "alfa": 0.45, "atraso": 0.06})


static func _malho_lodo(g: Golpe) -> void:
	var lama := {"corpo": 1.1, "brilho": 0.35, "espuma": 0.25}
	match g.nome:
		"lodo_pendulo", "lodo_volta":
			_pedacos(g, 10, 0.13, {"alto": 1.1, "vel": 4.2})
			_coroa(g, g.adiante(g.alcance * 0.62), 0.85, 0.55, M._com(lama, {"dura": 0.4}))
		"lodo_queda":
			var o := g.cai(0.0, 1.5)
			_coroa(g, o, 1.65, 1.35, M._com(lama, {"dura": 0.62, "dupla": true}))
			M.cratera(g.raiz, o, 1.8, g.pal, {"vida": 2.0, "brilho": 0.3})
			M.estilhacos(g.raiz, o, 0.9, g.pal, {"qtd": 15, "tam": 0.18, "vel": 5.4})
			M.poeira(g.raiz, o, 1.2, g.pal, {"qtd": 8, "cor": (g.pal["borda"] as Color).lightened(0.15), "alfa": 0.5, "sobe": 0.4})
		_:
			if g.forte():
				# a pancada empurra o charco inteiro para fora: seis ondas em roda, e o chão que sobra sai em placas
				for i in 6:
					var r := g.frente.rotated(CIMA, TAU * i / 6.0)
					K.vaga(g.raiz, g.no_chao(g.pe + r * 0.7), r, g.alcance - 1.3, 0.5, 1.75, 1.35, g.pal, M._com(lama, {"arco": 0.7}))
				M.cratera(g.raiz, g.pe, g.alcance * 0.8, g.pal, {"vida": 2.4, "brilho": 0.3})
				M.lajes(g.raiz, g.pe, g.alcance * 0.75, g.pal, {"brilho": 0.3})
				M.estilhacos(g.raiz, g.pe, g.alcance * 0.6, g.pal, {"qtd": 20, "tam": 0.2, "vel": 6.5})
				M.flor(g.raiz, g.pe, g.alcance, g.pal, {"qtd": 12, "altura": 1.1, "vazio": 0.7, "aneis": 1, "onda": 0.1, "atraso": 0.22, "brilho": 0.3})
				_acende(g, g.pe, 2.4, {"escurece": 0.7, "tinge": 0.2})
			else:
				var o := g.cai()
				_onda(g, o, g.frente, g.alcance - 1.8, 1.7, 1.25, 0.46, 0.0, lama)
				M.fenda(g.raiz, o, g.adiante(g.alcance), 1.3, g.pal, {"abre": 0.35, "vida": 2.4, "brilho": 0.3})


static func _fuso(g: Golpe) -> void:
	match g.nome:
		"fuso_pica", "fuso_pica_alto":
			_aro_de_ponta(g, 0.35, 0.42, {"dentes": 1.0})
		"fuso_roda":
			for i in 2:
				K.aro(g.raiz, K.de_frente(g.pe + g.frente * (0.9 + 0.55 * i) + CIMA * 1.1, g.frente), 0.5, 1.45 - 0.25 * i, g.pal,
						{"pontas": "agulha", "largura": 0.7, "atraso": 0.05 * i, "some": 0.3, "dupla": 0.8, "dentes": 2.0, "corre": 4.0})
		"fuso_broca":
			# broca: anéis que crescem no caminho, um atrás do outro
			for i in 5:
				_aro_de_ponta(g, -0.5 + 0.42 * i, 0.32 + 0.1 * i, {"atraso": 0.028 * i, "dentes": 2.0, "some": 0.24})
			_estrela_na_ponta(g, 0.6)
			_pedacos(g, 6, 0.09)
		_:
			# a trama: fios ligam os pontos de uma roda, apertam, e a sombra sobe em farpas
			var forte := g.forte()
			var n := 9 if forte else 7
			var r := g.alcance
			var pontos: Array = []
			for i in n:
				pontos.append(g.no_chao(g.pe + g.frente.rotated(CIMA, TAU * i / n) * r) + CIMA * 0.18)
			var l: Array = []
			for i in n:
				l.append([pontos[i], pontos[(i + 3) % n]])
				l.append([pontos[i], pontos[(i + 1) % n]])
			K.raios(g.raiz, l, g.pal, {"calmo": 1.0, "largo": 0.05, "torto": 0.03, "dura": 0.75, "corre": 0.22})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.15), r * 0.35, r, g.pal, {"pontas": "agulha", "dentes": 3.0, "largura": r * 0.25, "some": 0.4})
			_acende(g, g.pe, r * 1.05, {"escurece": 0.8, "dura": 0.6})
			M.flor(g.raiz, g.pe, r * 0.96, g.pal, {"qtd": 15 if forte else 10, "altura": 1.4 if forte else 0.85, "vazio": 0.7, "aneis": 1, "pende": -0.55, "onda": 0.05, "atraso": 0.1, "vida": 0.9})


static func _badalo(g: Golpe) -> void:
	match g.nome:
		"badalo_dir", "badalo_esq":
			# cada golpe é uma badalada: o som abre em roda na cabeça da arma
			var ponta: Vector3 = g.arma_no_acerto()[1]
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, ponta), 0.2, 1.35, g.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.3, "some": 0.3, "dupla": 1.0})
			K.aro(g.raiz, K.de_frente(ponta, g.frente), 0.2, 0.95, g.pal, {"pontas": "onda", "fundo": 0.2, "largura": 0.24, "some": 0.26})
		"badalo_cima":
			var o := g.cai()
			_acende(g, o, 1.8)
			for i in 2:
				K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.2), 0.3, 1.9 - 0.35 * i, g.pal, {"pontas": "onda", "fundo": 0.25, "largura": 0.34, "atraso": 0.07 * i, "dupla": 1.0})
			M.faiscas(g.raiz, o, 1.0, g.pal, {"qtd": 12})
			M.poeira(g.raiz, o, 1.0, g.pal, {"qtd": 8, "alfa": 0.5})
		_:
			var forte := g.forte()
			var o := g.cai()
			for i in (4 if forte else 3):
				K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * (0.25 + 0.1 * i)), 0.4, g.alcance * (1.0 - 0.06 * i), g.pal,
						{"pontas": "onda", "fundo": 0.2, "largura": 0.42, "atraso": 0.09 * i, "some": 0.45, "dupla": 1.0, "abaula": 0.2})
			_acende(g, o, g.alcance * 0.75, {"dura": 0.6})
			M.lajes(g.raiz, o, 1.6 if forte else 1.1, g.pal, {"brilho": 0.6})
			M.poeira(g.raiz, o, g.alcance * 0.6, g.pal, {"qtd": 14, "atraso": 0.05})
			_estrela_na_ponta(g, 1.4 if forte else 1.0, 0.25)
			var l: Array = []
			for i in (8 if forte else 5):
				var q := g.no_chao(o + g.frente.rotated(CIMA, TAU * i / (8.0 if forte else 5.0) + 0.3) * g.alcance * randf_range(0.6, 0.9))
				l.append([q + CIMA * 5.0 + Vector3(randf_range(-0.7, 0.7), 0, randf_range(-0.7, 0.7)), q] if forte else [o + CIMA * 0.5, q])
			K.raios(g.raiz, l, M._com(g.pal, {"energia": Elementos.paleta("raio")["energia"]}), {"dura": 0.24, "largo": 0.12 if forte else 0.08, "galhos": 1, "intervalo": 0.03, "torto": 0.16})


static func _maca_fonte(g: Golpe) -> void:
	match g.nome:
		"fonte_onda", "fonte_sobe":
			_pedacos(g, 8, 0.08, {"alto": 1.3})
			_coroa(g, g.adiante(g.alcance * 0.6), 0.85, 0.6, {"dura": 0.4})
		"fonte_cai":
			var o := g.cai(0.0, 1.5)
			_coroa(g, o, 1.45, 1.35, {"dura": 0.55, "dupla": true})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.12), 0.3, 1.8, g.pal, {"pontas": "onda", "fundo": 0.3, "largura": 0.45})
			M.estilhacos(g.raiz, o, 0.8, g.pal, {"qtd": 12, "tam": 0.1, "vel": 5.0})
			_acende(g, o, 1.5)
		_:
			# jorros em roda, um depois do outro, e o do meio no carregado
			var forte := g.forte()
			var n := 8 if forte else 6
			var r := g.alcance * 0.74
			for i in n:
				var q := g.no_chao(g.pe + g.frente.rotated(CIMA, TAU * i / n) * r)
				var at := 0.022 * i
				M.coluna(g.raiz, q, 0.3 if forte else 0.25, 2.3 if forte else 1.7, g.pal, {"dura": 0.6, "atraso": at, "corpo": 0.8})
				_coroa(g, q, 0.75, 0.55, {"atraso": at})
			if forte:
				M.coluna(g.raiz, g.adiante(0.0), 0.55, 4.0, g.pal, {"dura": 0.75, "corpo": 0.8, "atraso": 0.1})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, g.pe + CIMA * 0.15), 0.6, g.alcance, g.pal, {"pontas": "onda", "fundo": 0.35, "largura": 0.7, "some": 0.45})
			_acende(g, g.pe, g.alcance * 1.1, {"dura": 0.6})
			M.estilhacos(g.raiz, g.pe, g.alcance * 0.75, g.pal, {"qtd": 16, "tam": 0.1, "vel": 5.5, "atraso": 0.05})


static func _cetro(g: Golpe) -> void:
	match g.nome:
		"cetro_estocada":
			for i in 2:
				_aro_de_ponta(g, 0.1 + 0.6 * i, 0.5 + 0.2 * i, {"pontas": "chama", "lambe": 0.8, "atraso": 0.03 * i})
		"cetro_varrida":
			M.poeira(g.raiz, g.adiante(0.8), g.alcance * 0.45, g.pal, {"qtd": 6, "arco": 1.4, "rumo": g.frente, "cor": g.pal["fumaca"], "alfa": 0.5, "tam": 0.7})
		"cetro_batida":
			# o pé do cetro crava: um risco desce com ele e o chão responde em roda
			var mao: Vector3 = g.arma_no_acerto()[0]
			var o := g.adiante(maxf(0.9, (mao - g.pe).dot(g.frente)), (mao - g.pe).dot(g.lado))
			K.estocada(g.raiz, o + CIMA * 2.7, o + CIMA * 0.05, 0.55, g.pal, {"tempo": 0.03, "segura": 0.06, "some": 0.24, "pontas": "chama"})
			_impacto(g, o, 1.45, {"peso": 0.7, "lajes": false, "petalas": {"pontas": "chama", "corpo": 0.95}, "cratera": {"vida": 1.7}, "poeira": {"cor": g.pal["fumaca"]}})
			K.aro(g.raiz, Transform3D(Basis.IDENTITY, o + CIMA * 0.12), 0.6, g.alcance, g.pal, {"pontas": "chama", "largura": 0.7, "some": 0.3, "atraso": 0.05})
		_:
			# a foice volta: um segundo corte escuro, maior, atrás do primeiro
			var op: Dictionary = (ARMAS[g.arma]["corte"] as Dictionary).duplicate()
			op.merge({"raio": g.alcance * 1.12, "some": 0.5, "brilho": 0.5, "dupla": 0.0, "ritmo": g.ritmo() * 2.0}, true)
			K.do_golpe(g.raiz, g.base, g.nome, g.p.corpo.comprimento, g.alcance, M._com(g.pal, {"energia": g.pal["acento"]}), op)
			M.poeira(g.raiz, g.adiante(0.5), g.alcance * 0.6, g.pal, {"qtd": 12, "arco": 1.7, "rumo": g.frente, "cor": g.pal["fumaca"], "alfa": 0.55})
			if g.forte():
				M.flor(g.raiz, g.adiante(0.6), g.alcance * 0.95, g.pal, {"qtd": 15, "altura": 1.25, "vazio": 0.72, "aneis": 1, "onda": 0.16, "pende": 0.7})
				_acende(g, g.adiante(0.6), g.alcance, {"escurece": 0.8, "dura": 0.6})


static func _espada(g: Golpe) -> void:
	match g.nome:
		"vigia_corte", "vigia_reves":
			M.faiscas(g.raiz, g.pe + g.frente * g.alcance * 0.75 + CIMA, 0.5, g.pal, {"qtd": 7, "dir": g.frente * 0.5, "vida": 0.35})
		"vigia_estocada":
			_aro_de_ponta(g, 0.3, 0.55)
		"vigia_escudada":
			# pancada do escudo: o ar abre em roda na frente dele
			var o := g.pe + g.frente * 0.95 + CIMA * 1.1
			for i in 2:
				K.aro(g.raiz, K.de_frente(o + g.frente * 0.35 * i, g.frente), 0.3, 1.25 - 0.3 * i, g.pal, {"pontas": "lasca", "largura": 0.5, "atraso": 0.04 * i, "some": 0.26, "abaula": 0.3})
			K.estrela(g.raiz, Vector3.ZERO, 0.8, g.pal, {"dura": 0.18}).global_position = o
			M.poeira(g.raiz, g.adiante(0.9), 0.9, g.pal, {"qtd": 7, "arco": 1.2, "rumo": g.frente, "alfa": 0.45, "tam": 0.55})
		_:
			var o := g.cai()
			M.fenda(g.raiz, o - g.frente * 0.6, g.adiante(g.alcance), 0.6, g.pal, {"abre": 0.12, "vida": 1.6, "abertura": 0.6})
			_impacto(g, o, 1.1, {"peso": 0.6, "lajes": false, "cratera": false, "petalas": {"pontas": "agulha"}, "rumo": g.frente * 0.4})
			if g.forte():
				K.voa(g.raiz, g.adiante(1.2), g.frente, g.alcance - 0.6, 0.3, 1.7, g.pal, {"pontas": "agulha", "tomba": PI * 0.5, "altura": 0.9, "dentes": 1.0, "fundo": 0.4})


# ---------------------------------------------------------------- ataque pesado sendo segurado

static func _prepara(p) -> void:
	var punho: Node3D = p.corpo.punho
	if punho == null or not punho.is_inside_tree() or punho.has_node("Carga"):
		return
	var c := Carga.new()
	c.name = "Carga"
	c.p = p
	c.corpo = p.corpo
	c.pal = paleta(String(p.weapon_id), p.elemento_da_mao())
	c.pal_chao = com_chao(c.pal, p.main, p.global_position)
	c.soco = p.corpo.pulso_reto()
	punho.add_child(c)
	c.position = Vector3(0, 0.05 if c.soco else p.corpo.comprimento * 0.86, 0)
	for no in [punho, p.corpo.punho_esq]:
		if no != null and no.get_child_count() > 0 and p.corpo.tipo != "soco":
			var luz := K.acesa(no, c.pal, {"brilho": 1.6})
			if luz != null:
				c.luzes.append(luz)
	c.som = SonsGolpes.preparo(p, c)


## A arma acende aos poucos, riscos de luz caem para a ponta dela e fios correm pelo chão para os pés do jogador; quando
## enche, uma estrela na ponta e um aro no chão avisam. Some sozinha quando o jogador solta, rola ou cai. Fica pendurada
## no punho e lê corpo.preparo, que a rede também acerta no convidado.
class Carga extends Node3D:
	const CHEIO := 0.75
	const PULSO := 0.26
	var p
	var corpo
	var pal := {}
	var pal_chao := {}
	var luzes: Array = []
	var som
	var soco := false
	var _t := 0.0
	var _prox := 0.0
	var _n := 0
	var _encheu := false

	func _process(delta: float) -> void:
		if corpo == null or not is_instance_valid(corpo) or float(corpo.preparo) < 0.0:
			for luz in luzes:
				if is_instance_valid(luz):
					luz.apagar(0.18)
			if som != null:
				create_tween().tween_property(som, "volume_db", -50.0, 0.12)
			set_process(false)
			name = "CargaFim"
			C.depois(self, 0.4, queue_free)
			return
		_t += delta
		var k := clampf(_t / CHEIO, 0.0, 1.0)
		for luz in luzes:
			if is_instance_valid(luz):
				luz.forca(k * k * 0.75 + (0.25 + 0.1 * sin(_t * 22.0) if _encheu else 0.0))
		_prox -= delta
		if _prox <= 0.0:
			_prox = PULSO
			_n += 1
			K.junta(self, Vector3.ZERO, lerpf(0.9, 0.6, k), 0.42, pal, {"qtd": 9, "bola": soco, "viagem": 0.34, "largo": 0.035})
			_fios(k)
		if not _encheu and _t >= CHEIO:
			_encheu = true
			K.estrela(self, Vector3.ZERO, 0.95, pal, {"dura": 0.3})
			if _tem_chao():
				K.aro(p.main, Transform3D(Basis.IDENTITY, p.global_position + CIMA * 0.12), 0.35, 1.7, pal, {"largura": 0.4, "some": 0.3, "pontas": "agulha", "dentes": 0.7})
				M.poeira(p.main, p.global_position, 1.3, pal_chao, {"qtd": 10, "sobe": 0.4, "alfa": 0.45})

	func _tem_chao() -> bool:
		return is_instance_valid(p) and p.is_inside_tree() and C.ok(p.main)

	## Três fios em espiral que correm da roda até os pés.
	func _fios(k: float) -> void:
		if not _tem_chao():
			return
		var lista: Array = []
		var de := lerpf(1.1, 1.65, k)
		for j in 3:
			var a := _n * 0.9 + TAU * j / 3.0
			var fio: Array = []
			for i in 11:
				var u := i / 10.0
				var ang := a + u * 1.7
				var r := lerpf(de, 0.38, u)
				fio.append(Vector3(sin(ang) * r, 0.1, cos(ang) * r))
			lista.append(fio)
		K.linhas(p.main, p.global_position, lista, pal, {"largo": lerpf(0.025, 0.05, k), "risca": 0.26, "segura": 0.0, "some": 0.16, "rabo": 0.55, "gira": 0.25,
			"brilho": lerpf(0.7, 1.15, k)})
