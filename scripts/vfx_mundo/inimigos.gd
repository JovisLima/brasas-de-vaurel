## Os monstros comuns e quem atira neles, no estilo dos portais, das orbes e dos golpes. SÓ VISUAL: roda em cada máquina, nos
## lugares em que o jogo já desenhava. Os tempos são os de quem chama: o voo do cuspe e do tiro da torre leva o dano em
## `ao_cair` / `ao_chegar`, com ou sem tela.
##   nasce     a terra escurece em roda, a névoa corre rente ao chão para dentro e sobe em parafuso com o corpo
##   morre     o corpo se desfaz: cinza e fagulhas que sobem, cacos dele que caem e a mancha no chão
##   cai       bicho sem brasa: pó do chão e pelo
##   prepara, garra, acertou    o golpe dele: a luz se junta, os três riscos no ar e o que fica em quem levou
##   cuspe     da boca ao estouro, em arco; pisca: o Vulto se dobra num ponto e abre em outro; tonto: estrelas em roda
##   tiro_torre, torre_apaga, flecha_sai, flecha_bate, golpe_amigo    quem defende a vila
##   espinhos_sobem, laco_aperta                                      as armadilhas
##   marca_queda, bate_queda                                          a estrela da Chuva de Brasas
##   colosso_chega     o colosso sobe da névoa; nevoa_do_corpo, brasas_de_chefe: o que eles soltam o tempo todo
## Cada monstro tem a cor dele (`paleta`): a do elemento da terra dele, ou brasa com fumaça roxa nos Enfumados da noite.
## Numa noite de 60: nada sai fora da câmera nem a mais de LONGE m (vfx_basico.gd), só LOTE por JANELA saem inteiros, e
## nenhum acende lâmpada de verdade.
extends RefCounted

const B = preload("res://scripts/vfx_basico.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Elementos = preload("res://scripts/elementos.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")
const VfxElementos = preload("res://scripts/vfx_elementos.gd")

const CIMA := Vector3.UP
const LOTE := 4
const JANELA := 140  # ms

## Enfumado da noite: brasa por dentro, a fumaça roxa dele por fora.
const NEVOA := {"nucleo": Color(1.0, 0.88, 0.64), "energia": Color(1.0, 0.42, 0.12), "borda": Color(0.2, 0.07, 0.09), "fumaca": Color(0.17, 0.15, 0.22),
	"acento": Color(0.6, 0.42, 0.85), "queimado": Color(0.05, 0.04, 0.07), "materia": "sombra"}
const LODO := {"nucleo": Color(0.94, 1.0, 0.7), "energia": Color(0.62, 0.72, 0.2), "borda": Color(0.13, 0.14, 0.05), "fumaca": Color(0.32, 0.3, 0.21),
	"acento": Color(0.82, 0.92, 0.42), "queimado": Color(0.07, 0.06, 0.03), "materia": "lodo", "materia_a": Color(0.08, 0.07, 0.03), "materia_b": Color(0.36, 0.33, 0.15)}
const ACO := {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.7, 0.8, 0.95), "borda": Color(0.14, 0.17, 0.24), "fumaca": Color(0.5, 0.48, 0.45),
	"acento": Color(0.92, 0.95, 1.0), "queimado": Color(0.08, 0.07, 0.07), "materia": "bronze", "materia_a": Color(0.16, 0.16, 0.18), "materia_b": Color(0.62, 0.63, 0.67)}
const CORDA := {"nucleo": Color(1.0, 0.94, 0.76), "energia": Color(0.86, 0.7, 0.42), "borda": Color(0.24, 0.17, 0.09), "fumaca": Color(0.6, 0.52, 0.4),
	"acento": Color(1.0, 0.85, 0.5), "materia": "fio"}

## O que fica no chão quando ele cai. Quem não está aqui sai pelo elemento.
const RESTO := {"sapinho": "lodo", "sapo_badalo": "lodo", "lodinho": "lodo", "jacare_lodo": "lodo", "mosquito": "lodo", "planta_boca": "lodo", "fungo_musgo": "lodo",
	"aranha_musgo": "lodo", "ferrao_sal": "cristal", "escorpiao_sal": "cristal", "marujo_sal": "cristal", "serpente_sal": "cristal",
	"caranguejo": "pedra", "lagosta": "pedra", "casco_coral": "pedra", "armadura_oca": "pedra", "capitao": "pedra"}
const RESTO_DO_ELEMENTO := {"fogo": "brasa", "gelo": "cristal", "agua": "agua", "terra": "pedra", "sombra": "cinza"}
## Quem bate com o punho, a cabeça ou o casco, em vez de garra e dente.
const PUNHO := ["bruto", "bruto_elite", "bruto_pedra", "ente_gelo", "ente_brasa", "ente_musgo", "vulcao", "escoria", "escorinha", "besouro_raiz", "besouro_gelo",
	"besouro_brasa", "besouro_musgo", "casco_coral", "tatu_rocha", "golem_minerio", "sapo_badalo", "guardiao", "ieti", "javali", "javali_gelo", "javali_brasa",
	"javali_musgo", "capitao", "armadura_oca"]

static var _pals := {}
static var _lotes := {}
static var _cache := {}


# ---------------------------------------------------------------- nascer e morrer

## Sai da névoa em `pos`. `tam`: 1 o comum, 2 o chefinho.
static func nasce(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 2.4 * tam):
		return
	var pal := paleta(kind)
	var piso := _piso(raiz, pos)
	var inteiro := _cabe("nasce") or tam > 1.5
	M.clarao(raiz, piso, 0.95 * tam, _escura(pal), {"dura": 0.8, "escurece": 0.95, "tinge": 1.0, "brilho": 0.5, "luz": 0.0})
	_fecha(raiz, piso + CIMA * 0.3 * tam, 1.8 * tam, pal["fumaca"], 15 if inteiro else 8, 0.62)
	if not inteiro:
		return
	var j := K.junta(raiz, Vector3.ZERO, 1.7 * tam, 0.5, pal, {"qtd": 11, "bola": false, "largo": 0.04 * sqrt(tam), "viagem": 0.32})
	if j != null:
		j.global_position = piso + CIMA * 0.85 * tam
	C.depois(raiz, 0.5, func() -> void:
		# ele está de pé: a névoa que sobrou se abre no pé e solta as fagulhas
		M.poeira(raiz, piso, 0.8 * tam, pal, {"qtd": 8, "alfa": 0.55, "sobe": 0.35, "dura": 0.8, "calor": 0.5, "cor": (pal["fumaca"] as Color).lightened(0.08)})
		B.fagulhas(raiz, piso + CIMA * 0.7 * tam, pal["energia"], int(9 * tam), 2.4, 0.085 * sqrt(tam), 0.75, 1.6, 50.0))


## Desmancha onde caiu. O corpo tombando é de Combate.cadaver; aqui vai o que sai dele.
static func morre(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 2.0 * tam):
		return
	var pal := paleta(kind)
	var piso := _piso(raiz, pos)
	var peito := piso + CIMA * 0.8 * tam
	var inteiro := _cabe("morre") or tam > 1.5
	var corpo: Color = pal["corpo"]
	_sobe(raiz, piso + CIMA * 0.3 * tam, 0.5 * tam, pal["fumaca"], 9 if inteiro else 5, 1.25)
	B.cinzas(raiz, peito, corpo.lerp(pal["queimado"], 0.55), 16 if inteiro else 8, 0.42 * tam, 1.7)
	B.fagulhas(raiz, peito, pal["energia"], 14 if inteiro else 7, 2.3, 0.095 * sqrt(tam), 1.15, 3.2, 34.0)
	_resto(raiz, piso, pal, tam, inteiro)
	if inteiro:
		K.estrela(raiz, Vector3.ZERO, 0.95 * tam, pal, {"dura": 0.16, "giro": randf() * PI}).global_position = peito


## O que sobra dele no chão, pela matéria.
static func _resto(raiz: Node, piso: Vector3, pal: Dictionary, tam: float, inteiro: bool) -> void:
	var corpo: Color = pal["corpo"]
	var cacos := {"qtd": 8 if inteiro else 4, "tam": 0.13 * tam, "vel": 3.2 * sqrt(tam), "vida": 1.7, "chao": piso.y, "forma": "lasca",
		"cor_a": corpo.darkened(0.6), "cor_b": corpo.lightened(0.14)}
	match String(pal["resto"]):
		"cristal":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"forma": "cristal", "materia": "gelo"}))
			M.clarao(raiz, piso, 0.7 * tam, pal, {"dura": 1.1, "escurece": 0.35, "tinge": 0.9, "brilho": 0.5, "luz": 0.0})
		"pedra":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"materia": "pedra"}))
			M.poeira(raiz, piso, 0.75 * tam, pal, {"qtd": 7, "alfa": 0.5, "sobe": 0.4, "dura": 0.9, "calor": 0.2})
		"lodo":
			M.poca(raiz, piso, 0.85 * tam, LODO, {"vida": 2.6, "seca": 1.3, "bolhas": 0.4, "abre": 0.3})
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, LODO, M._com(cacos, {"forma": "gota", "materia": "lodo", "cor_a": corpo.darkened(0.65), "cor_b": corpo}))
		"agua":
			M.poca(raiz, piso, 0.8 * tam, pal, {"vida": 2.2, "seca": 1.2, "bolhas": 0.1, "abre": 0.3, "materia": "agua"})
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, {"forma": "gota", "materia": "agua", "qtd": 9 if inteiro else 5, "tam": 0.1 * tam, "vel": 3.6, "vida": 1.1})
		"brasa":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"materia": "magma"}))
			M.cratera(raiz, piso, 0.85 * tam, pal, {"vida": 2.3, "brilho": 0.8})
		_:
			# cinza: a mancha de onde ele se apagou
			M.clarao(raiz, piso, 0.75 * tam, _escura(pal), {"dura": 1.5, "escurece": 0.9, "tinge": 1.0, "brilho": 0.6, "luz": 0.0})


## Bicho da mata que caiu: o chão levanta e o pelo voa.
static func cai(raiz: Node, pos: Vector3, cor: Color, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 1.6 * tam):
		return
	var piso := _piso(raiz, pos)
	var pal := C.paleta(cor)
	M.poeira(raiz, piso, 0.95 * tam, pal, {"qtd": 10, "alfa": 0.55, "sobe": 0.45, "dura": 0.95, "calor": 0.0})
	pelo(raiz, piso + CIMA * 0.6 * tam, cor, 9)


## Tufo de pelo que uma mordida ou um tombo arranca.
static func pelo(raiz: Node, pos: Vector3, cor: Color, qtd: int = 7) -> void:
	if vale(raiz, pos):
		B.cinzas(raiz, pos, cor, qtd, 0.3, 0.95)


## Saiu da vista de todos sem morrer: a névoa o leva.
static func some(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 2.0 * tam):
		return
	var pal := paleta(kind)
	_fecha(raiz, _piso(raiz, pos) + CIMA * 0.5 * tam, 1.2 * tam, pal["fumaca"], 10, 0.5)


# ---------------------------------------------------------------- o golpe deles

## Vai bater (enemy.mostrar_preparo): a luz corre para a garra, o punho ou a boca, e chega nela na hora do golpe.
static func prepara(e, tempo: float) -> void:
	if tempo < 0.12 or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 30.0) or not _cabe("prepara", 3):
		return
	var s := _tam_de(e)
	var cospe: bool = e.kind == "cuspidor" or e.KINDS[e.kind].has("cuspe")
	var pal: Dictionary = B.viva_de(e.KINDS[e.kind].get("cuspe", Color(1.0, 0.45, 0.15))) if cospe else paleta(e.kind)
	var j := K.junta(e.visual, Vector3(0, 1.05 * s, -0.45 * s) if cospe else Vector3(0, 0.9 * s, -0.4 * s), (0.75 if cospe else 0.95) * sqrt(s), tempo, pal,
			{"qtd": 9 if cospe else 7, "largo": 0.03 * sqrt(s), "viagem": minf(0.26, tempo * 0.6), "bola": cospe})
	if j == null:
		return


## O golpe passa no ar, na frente dele: três garras para quem tem garra, um risco grosso para quem bate com o corpo.
static func garra(e) -> void:
	if e.kind == "cuspidor" or e.KINDS[e.kind].has("cuspe") or float(e.damage) <= 0.0 or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 34.0) or not _cabe("garra"):
		return
	var s := _tam_de(e)
	var pal := paleta(e.kind)
	var frente: Vector3 = -e.visual.global_basis.z * Vector3(1, 0, 1)
	if frente.length() < 0.05:
		return
	frente = frente.normalized()
	var punho: bool = e.kind in PUNHO
	var lado := -1.0 if randf() < 0.5 else 1.0
	var onde := K.de_frente(e.global_position + CIMA * 0.95 * s - frente * 0.15 * s, frente)
	# deitado e um pouco tombado: passa de um ombro para o quadril do outro lado
	var plano := Transform3D(Basis(frente.cross(CIMA) * -1.0, CIMA, frente).orthonormalized(), onde.origin)
	plano.basis = plano.basis * Basis(Vector3.FORWARD, lado * (0.5 if punho else 0.75))
	var raio := (float(e.reach) + float(e.hit_radius) * 0.6) * 0.95
	K.arco(e.main if e.main != null else e.get_parent(), plano, raio, -1.05 * lado, 1.05 * lado, pal,
			{"garras": 1 if punho else 3, "pontas": "lasca" if punho else "agulha", "dentes": 1.1 if punho else 0.7, "grosso": 0.7 if punho else 0.42, "fundo": 0.45 if punho else 0.3,
			"corpo": 1.0, "tempo": 0.07, "segura": 0.02, "some": 0.17, "brilho": 0.9})


## Pegou em alguém: `onde` é o ponto do corpo (ou da madeira) e `dir`, para onde foi o golpe.
static func acertou(raiz: Node, onde: Vector3, dir: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, onde, 0.5):
		return
	var pal := paleta(kind)
	dir = (dir * Vector3(1, 0, 1)).normalized() if (dir * Vector3(1, 0, 1)).length() > 0.02 else Vector3.FORWARD
	var s := sqrt(tam)
	M.faiscas(raiz, onde, 0.35 * s, pal, {"qtd": 7, "dir": dir * 0.9, "alto": 0.5, "vida": 0.34})
	if not _cabe("acertou"):
		return
	if kind in PUNHO:
		K.aro(raiz, K.de_frente(onde, dir), 0.12, 0.8 * s, pal, {"pontas": "lasca", "largura": 0.36 * s, "some": 0.22, "abaula": 0.15})
		K.estrela(raiz, Vector3.ZERO, 0.8 * s, pal, {"dura": 0.13, "giro": randf() * PI}).global_position = onde
		return
	var a := randf_range(0.5, 0.95) * (1.0 if randf() < 0.5 else -1.0)
	var lado := CIMA.cross(dir)
	var eixo := lado * cos(a) + CIMA * sin(a)
	var fora := CIMA * cos(a) - lado * sin(a)
	for i in 3:
		var o := onde + fora * (i - 1) * 0.17 * s - eixo * absf(i - 1.0) * 0.06
		K.estocada(raiz, o + eixo * 0.5 * s, o - eixo * 0.5 * s, 0.062 * s, pal, {"folhas": 2, "tempo": 0.05, "segura": 0.05, "some": 0.2, "atraso": 0.018 * i})


## Tonto: três estrelas dão a volta por cima da cabeça enquanto durar.
static func tonto(e, tempo: float) -> void:
	if tempo < 0.45 or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 34.0):
		return
	var velho = e.get_node_or_null("Tonto")
	if velho != null:
		if not _cabe("tonto", 3):
			return
		velho.name = "TontoVelho"
		velho.queue_free()
	var s := _tam_de(e)
	var no := Roda.new()
	no.name = "Tonto"
	no.resta = tempo
	e.add_child(no)
	no.position = Vector3(0, 1.95 * s, 0)
	var pal := B.viva_de(Color(1.0, 0.78, 0.25))
	for i in 3:
		var a := TAU * i / 3.0
		K.estrela(no, Vector3(cos(a), 0.12 * (i - 1), sin(a)) * 0.42 * sqrt(s), 0.24 * sqrt(s), pal, {"dura": tempo + 0.15, "abre": 0.1, "cheia": true, "giro": a})


## Gira e some no fim (as estrelas de quem está tonto).
class Roda extends Node3D:
	var resta := 1.0

	func _process(delta: float) -> void:
		resta -= delta
		rotation.y += delta * 5.2
		if resta <= 0.0:
			queue_free()


# ---------------------------------------------------------------- cuspe e piscada

## A bola em arco de `de` a `ate`, em 0,7 s (o tempo de sempre). `ao_cair`: o dano, só no anfitrião.
static func cuspe(raiz: Node, de: Vector3, ate: Vector3, cor: Color, ao_cair := Callable()) -> void:
	var no := Node3D.new()
	no.name = "Cuspe"
	raiz.add_child(no)
	no.global_position = de
	if vale(raiz, de.lerp(ate, 0.5), de.distance_to(ate) * 0.5 + 2.5):
		B.cauda(no, cor, 0.25)
		var pal := B.viva_de(cor)
		var rumo := (ate - de) * Vector3(1, 0, 1)
		K.estrela(raiz, Vector3.ZERO, 0.7, pal, {"dura": 0.14, "giro": randf() * PI}).global_position = de
		M.faiscas(raiz, de, 0.25, pal, {"qtd": 6, "dir": (rumo.normalized() + CIMA * 0.8) * 0.9, "vida": 0.3})
	# 0,35 s até o alto e 0,35 s até o chão, na curva de uma bola de verdade
	var alto := 3.0
	var tw := no.create_tween()
	tw.tween_method(func(k: float) -> void: no.global_position = de.lerp(ate, k) + CIMA * alto * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void: bate_cuspe(raiz, ate, cor))
	if ao_cair.is_valid():
		tw.tween_callback(ao_cair)
	tw.tween_callback(no.queue_free)


## Onde o cuspe cai: labareda, cristal, coroa de lodo ou sombra, pela cor dele. Pega 1,2 m, como a conta do anfitrião.
static func bate_cuspe(raiz: Node, onde: Vector3, cor: Color) -> void:
	if not vale(raiz, onde, 2.0):
		return
	var pal := B.viva_de(cor)
	var piso := _piso(raiz, onde)
	var inteiro := _cabe("cuspe")
	M.clarao(raiz, piso, 1.0, pal, {"dura": 0.5, "tinge": 0.85, "escurece": 0.55, "brilho": 0.7, "luz": 0.0})
	match B._elemento_da_cor(cor):
		"gelo":
			pal["materia"] = "gelo"
			M.petalas(raiz, piso, 1.15, 0.7, pal, {"pontas": "agulha", "dura": 0.34, "dupla": false, "corpo": 0.6})
			M.estilhacos(raiz, piso + CIMA * 0.2, 0.4, pal, {"forma": "cristal", "qtd": 7, "tam": 0.1, "vel": 3.4, "vida": 1.0, "chao": piso.y})
			if inteiro:
				M.flor(raiz, piso, 0.8, pal, {"qtd": 8, "altura": 0.6, "vazio": 0.3, "vida": 1.0})
				M.poeira(raiz, piso, 0.8, pal, {"qtd": 7, "alfa": 0.45, "sobe": 0.3, "cor": Color(0.6, 0.74, 0.86)})
		"agua", "terra":
			var lama := M._com(LODO, {"energia": cor, "materia_a": cor.darkened(0.78), "materia_b": cor.darkened(0.25)})
			M.coroa(raiz, piso, 1.0, lama, {"alto": 0.85, "sombra": false})
			M.estilhacos(raiz, piso + CIMA * 0.25, 0.4, lama, {"forma": "gota", "qtd": 8, "tam": 0.09, "vel": 3.8, "vida": 0.9, "chao": piso.y})
			if inteiro:
				M.poca(raiz, piso, 1.05, lama, {"vida": 2.8, "seca": 1.3, "bolhas": 0.6, "abre": 0.25})
		_:
			M.petalas(raiz, piso, 1.2, 1.1, pal, {"pontas": "chama", "dura": 0.44, "corpo": 0.95})
			M.estilhacos(raiz, piso + CIMA * 0.2, 0.35, pal, {"materia": "magma", "qtd": 6, "tam": 0.09, "vel": 3.4, "vida": 1.0, "chao": piso.y})
			B.nuvem(raiz, piso + CIMA * 0.5, NEVOA["fumaca"], 5, 1.2, 0.3, 0.8, 1.2, 0.7)
			if inteiro:
				M.cratera(raiz, piso, 0.95, pal, {"vida": 2.0, "brilho": 0.8})
	B.fagulhas(raiz, piso + CIMA * 0.3, cor, 8 if inteiro else 5, 3.0, 0.08, 0.55, -2.0, 62.0)


## O Vulto se dobra num ponto em `de`, risca o ar e abre em `ate`.
static func pisca(raiz: Node, de: Vector3, ate: Vector3) -> void:
	var pal := paleta("vulto")
	var a := vale(raiz, de)
	var b := vale(raiz, ate)
	if a:
		var p := _piso(raiz, de + CIMA * 0.4)
		_fecha(raiz, p + CIMA * 0.7, 1.25, pal["fumaca"], 12, 0.36)
		var j := K.junta(raiz, Vector3.ZERO, 1.2, 0.26, pal, {"qtd": 10, "largo": 0.045, "viagem": 0.2, "bola": true})
		if j != null:
			j.global_position = p + CIMA * 1.0
		M.clarao(raiz, p, 0.8, _escura(pal), {"dura": 0.6, "escurece": 0.9, "tinge": 1.0, "brilho": 0.5, "luz": 0.0})
	if a or b:
		K.estocada(raiz, de + CIMA * 1.0, ate + CIMA * 1.0, 0.2, pal, {"folhas": 2, "tempo": 0.1, "segura": 0.02, "some": 0.26, "brilho": 0.8})
	if b:
		var q := _piso(raiz, ate + CIMA * 0.4)
		M.petalas(raiz, q, 0.95, 1.7, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.5, "curva": 1.1, "sobe": 1.0, "dura": 0.46, "corpo": 0.95})
		B.nuvem(raiz, q + CIMA * 0.9, pal["fumaca"], 8, 1.9, 0.34, 0.8, 0.8, 0.85)
		B.fagulhas(raiz, q + CIMA * 0.9, pal["energia"], 10, 3.0, 0.09, 0.7, 0.6, 80.0)
		M.poeira(raiz, q, 0.8, pal, {"qtd": 7, "alfa": 0.6, "sobe": 0.35, "cor": (pal["fumaca"] as Color).lightened(0.06)})


# ---------------------------------------------------------------- quem defende a vila

## A torre atira: clarão na boca, o risco e a bola de fogo (ou a pedra, com a brasa fria), e o que ela faz onde bate. O voo
## leva 0,18 s, como sempre; `ao_chegar`: o dano, só no anfitrião.
static func tiro_torre(raiz: Node, de: Vector3, ate: Vector3, fria: bool, ao_chegar := Callable()) -> void:
	var no := Node3D.new()
	no.name = "TiroTorre"
	raiz.add_child(no)
	no.global_position = de
	var vai := ate - de
	var dir := vai.normalized() if vai.length() > 0.05 else Vector3.FORWARD
	no.look_at_from_position(de, de + dir, CIMA if absf(dir.y) < 0.98 else Vector3.RIGHT)
	var pal := Elementos.paleta("fogo")
	var ve := vale(raiz, de.lerp(ate, 0.5), vai.length() * 0.5 + 2.0)
	if ve and fria:
		M.solta(no, "pedregulho", 0.24, pal, {"materia": "pedra"})
		K.estocada(raiz, de, ate, 0.05, ACO, {"folhas": 2, "tempo": 0.17, "segura": 0.0, "some": 0.14, "brilho": 0.45})
		B.nuvem(raiz, de, pal["fumaca"], 3, 0.9, 0.22, 0.6, 0.8, 0.6)
	elif ve:
		var cauda := minf(2.6, vai.length() * 0.6)
		var d := VfxTiro.dardo(no, "fogo", 0.23, cauda, {"bola": 0.55, "ritmo": 1.4, "brilho": 1.15})
		var mat := d.material_override as ShaderMaterial
		no.create_tween().tween_method(func(k: float) -> void: mat.set_shader_parameter("cauda", minf(cauda, vai.length() * k)), 0.02, 1.0, 0.18)
		K.estocada(raiz, de, ate, 0.075, pal, {"folhas": 2, "tempo": 0.17, "segura": 0.0, "some": 0.2, "brilho": 0.75})
		if _cabe("torre", 6):
			K.estrela(raiz, Vector3.ZERO, 1.0, pal, {"dura": 0.14, "giro": randf() * PI}).global_position = de + dir * 0.35
			M.faiscas(raiz, de + dir * 0.3, 0.3, pal, {"qtd": 8, "dir": dir * 1.2, "alto": 0.4, "vida": 0.35})
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", ate, 0.18)
	if ao_chegar.is_valid():
		tw.tween_callback(ao_chegar)
	tw.tween_callback(func() -> void:
		if ve and vale(raiz, ate):
			_bate_tiro(raiz, ate, dir, fria)
		no.queue_free())


static func _bate_tiro(raiz: Node, onde: Vector3, dir: Vector3, fria: bool) -> void:
	var pal := Elementos.paleta("fogo")
	var o := onde - dir * 0.3
	if fria:
		M.estilhacos(raiz, o, 0.3, pal, {"materia": "pedra", "qtd": 7, "tam": 0.09, "vel": 3.6, "dir": dir * -0.4, "vida": 0.9, "chao": onde.y - 1.0})
		B.nuvem(raiz, o, Color(0.5, 0.46, 0.4), 4, 1.3, 0.26, 0.6, 0.5, 0.6)
		return
	K.aro(raiz, K.de_frente(o, dir), 0.1, 0.95, pal, {"pontas": "chama", "largura": 0.5, "some": 0.27, "abaula": 0.3, "lambe": 0.8})
	M.faiscas(raiz, o, 0.4, pal, {"qtd": 9, "dir": dir * 0.8, "vida": 0.4})
	if _cabe("bate_torre"):
		B.nuvem(raiz, o + CIMA * 0.2, pal["fumaca"], 4, 1.1, 0.28, 0.8, 1.3, 0.7)
		M.estilhacos(raiz, o, 0.25, pal, {"materia": "magma", "qtd": 5, "tam": 0.08, "vel": 3.2, "dir": dir * -0.3, "vida": 0.9, "chao": onde.y - 1.0})


## O Pavio abafou a chama da torre: ela engasga, solta o último rolo e as brasas caem.
static func torre_apaga(raiz: Node, pos: Vector3) -> void:
	if not vale(raiz, pos):
		return
	var pal := Elementos.paleta("fogo")
	_fecha(raiz, pos, 1.0, NEVOA["fumaca"], 9, 0.4)
	C.depois(raiz, 0.28, func() -> void:
		B.nuvem(raiz, pos + CIMA * 0.2, Color(0.3, 0.28, 0.32), 9, 1.1, 0.42, 1.4, 1.5, 0.85)
		B.fagulhas(raiz, pos, pal["energia"], 11, 2.4, 0.08, 0.9, -7.0, 70.0)
		B.cinzas(raiz, pos, Color(0.1, 0.09, 0.1), 8, 0.35, 1.3))


## A corda solta a flecha de fogo: a chama do pano estica para a frente e deixa um anel no ar.
static func flecha_sai(raiz: Node, onde: Vector3, dir: Vector3) -> void:
	if not vale(raiz, onde):
		return
	var pal := Elementos.paleta("fogo")
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	K.estrela(raiz, Vector3.ZERO, 0.6, pal, {"dura": 0.12, "giro": randf() * PI}).global_position = onde
	K.aro(raiz, K.de_frente(onde + dir * 0.25, dir), 0.05, 0.42, pal, {"pontas": "chama", "largura": 0.2, "some": 0.2, "lambe": 0.6})
	M.faiscas(raiz, onde, 0.2, pal, {"qtd": 7, "dir": dir * 1.3, "alto": 0.3, "vida": 0.35})


## A flecha de fogo crava: o fogo se abre, voa lasca da haste e a brasa cai.
static func flecha_bate(raiz: Node, onde: Vector3, dir: Vector3) -> void:
	if not vale(raiz, onde):
		return
	var pal := Elementos.paleta("fogo")
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.DOWN
	K.estrela(raiz, Vector3.ZERO, 0.85, pal, {"dura": 0.16, "giro": randf() * PI}).global_position = onde
	M.petalas(raiz, onde - CIMA * 0.1, 0.6, 0.95, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.45, "sobe": 1.0, "dura": 0.45, "corpo": 0.95})
	M.faiscas(raiz, onde, 0.4, pal, {"qtd": 11, "dir": -dir * 0.5 + CIMA * 0.6, "vida": 0.5})
	M.estilhacos(raiz, onde, 0.2, pal, {"materia": "pedra", "forma": "lasca", "qtd": 5, "tam": 0.07, "vel": 3.0, "vida": 0.9, "chao": onde.y - 0.9,
			"cor_a": Color(0.17, 0.11, 0.06), "cor_b": Color(0.52, 0.38, 0.23)})


## Mercador da vila que acerta o monstro com o que tem na mão.
static func golpe_amigo(raiz: Node, onde: Vector3, de: Vector3) -> void:
	if not vale(raiz, onde) or not _cabe("amigo"):
		return
	var pal := B.viva_de(Color(1.0, 0.72, 0.36))
	var dir := (onde - de) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.02 else Vector3.FORWARD
	var a := randf_range(-0.7, 0.7)
	var eixo := (CIMA.cross(dir) * cos(a) + CIMA * sin(a)) * (0.7 if randf() < 0.5 else -0.7)
	var o := onde - dir * 0.3
	K.estocada(raiz, o - eixo, o + eixo, 0.075, pal, {"folhas": 2, "tempo": 0.03, "segura": 0.03, "some": 0.17})
	M.faiscas(raiz, o, 0.3, pal, {"qtd": 6, "dir": dir, "vida": 0.32})


# ---------------------------------------------------------------- armadilhas

## Os espinhos sobem: o aço risca o ar, a terra pula, e no Mestre das Engenhocas uma roda deles sai até onde pega.
static func espinhos_sobem(raiz: Node, pos: Vector3, alcance: float, mestre: bool) -> void:
	if not vale(raiz, pos, alcance):
		return
	var piso := pos
	K.aro(raiz, Transform3D(Basis.IDENTITY, piso + CIMA * 0.28), 0.25, alcance, ACO, {"pontas": "agulha", "dentes": 2.2, "largura": 0.55, "some": 0.26, "abaula": 0.2})
	M.poeira(raiz, piso, alcance * 0.8, ACO, {"qtd": 11, "alfa": 0.55, "sobe": 0.5, "dura": 0.8, "calor": 0.0})
	M.faiscas(raiz, piso + CIMA * 0.35, 0.5, ACO, {"qtd": 11, "dir": CIMA * 0.8, "vida": 0.4})
	var lista: Array = []
	var n := 9 if mestre else 5
	for i in n:
		var a := TAU * (i + randf() * 0.4) / n
		var d := Vector3(cos(a), 0, sin(a))
		lista.append({"pos": piso + d * (alcance * 0.78 if mestre else 0.45), "altura": randf_range(0.75, 1.05) if mestre else randf_range(0.6, 0.85), "largura": 0.16,
			"pende": d * (0.22 if mestre else 0.12), "atraso": 0.012 * i})
	M.espinhos(raiz, lista, ACO, {"vida": 0.55, "brilho": 0.5})


## O laço fecha no pé de quem pisou: a corda corre para o meio e o pó salta.
static func laco_aperta(raiz: Node, pos: Vector3, raio: float) -> void:
	if not vale(raiz, pos, raio):
		return
	var volta: Array = []
	var dobra: Array = []
	for i in 29:
		var a := TAU * i / 28.0
		volta.append(Vector3(cos(a), 0.0, sin(a)) * raio + CIMA * 0.12)
		dobra.append(Vector3(cos(a + 0.4), 0.0, sin(a + 0.4)) * raio * 0.8 + CIMA * (0.3 + 0.08 * sin(a * 3.0)))
	K.linhas(raiz, pos, [volta, dobra], CORDA, {"largo": 0.035, "corda": 1.0, "risca": 0.05, "segura": 0.2, "some": 0.3, "fecha": raio * 0.62, "gira": 0.6})
	M.poeira(raiz, pos, raio * 0.7, CORDA, {"qtd": 9, "alfa": 0.5, "sobe": 0.4, "dura": 0.8, "calor": 0.0})
	B.fagulhas(raiz, pos + CIMA * 0.35, CORDA["acento"], 7, 1.8, 0.07, 0.5, 0.4, 70.0)


# ---------------------------------------------------------------- a Chuva de Brasas

## O lugar marcado no chão, na medida exata de onde fere, e a estrela que desce em diagonal e bate em `atraso` s.
static func marca_queda(raiz: Node, pos: Vector3, tipo: String, raio: float, atraso: float) -> void:
	if not B.vale(raiz, pos, raio + 20.0):
		return
	VfxElementos.aviso(raiz, pos, "fogo" if tipo == "estrela" else "terra", atraso, {"re": raio})
	var pal := Elementos.paleta("fogo" if tipo == "estrela" else "terra")
	var cai := minf(0.95, atraso * 0.55)
	var de := pos + Vector3(randf_range(-12.0, -8.0), 27.0, randf_range(-8.0, 3.0))
	# a estrela acende no céu, treme e se solta
	var e := K.estrela(raiz, Vector3.ZERO, 3.4, B.viva_de(Color(1.0, 0.75, 0.3)), {"dura": atraso - cai + 0.15, "abre": (atraso - cai) * 0.7, "giro": 0.3})
	if e != null:
		e.global_position = de
	VfxElementos.Cometa.lancar(raiz, de, pos + CIMA * 0.2, atraso - cai, cai, raio * 0.26, pal)


static func bate_queda(raiz: Node, pos: Vector3, tipo: String, raio: float) -> void:
	if not B.vale(raiz, pos, raio):
		return
	var estrela := tipo == "estrela"
	var pal := Elementos.paleta("fogo" if estrela else "terra")
	M.impacto(raiz, pos, raio, pal, {"peso": 1.15, "clarao": {"luz": 0.0, "tinge": 0.8, "escurece": 0.5}, "petalas": {"altura": raio * 0.95, "pontas": "chama" if estrela else "lasca", "corpo": 0.95},
			"lajes": {"ergue": raio * 0.15, "vida": 1.3}, "estilhacos": {"qtd": 18, "tam": 0.22, "vel": 9.0, "alto": 1.3}, "poeira": {"qtd": 11}, "cratera": {"vida": 3.0}})
	K.estrela(raiz, Vector3.ZERO, raio * 0.75, pal, {"dura": 0.2, "giro": randf() * PI}).global_position = pos + CIMA * 0.8
	B.fagulhas(raiz, pos + CIMA * 0.6, pal["energia"], 24, 6.0, 0.13, 1.1, 1.0, 62.0)
	B.nuvem(raiz, pos + CIMA * 0.8, pal["fumaca"], 9, 2.2, 0.6, 1.2, 1.6, 0.8)


# ---------------------------------------------------------------- colosso

## O colosso sobe do poço de névoa (ou volta dele): a névoa de longe corre para o poço, o chão racha e ela estoura para fora.
static func colosso_chega(raiz: Node, pos: Vector3, pal: Dictionary, raio: float = 6.5) -> void:
	if not B.vale(raiz, pos, raio * 5.0):
		return
	var piso := _piso(raiz, pos)
	M.clarao(raiz, piso, raio * 0.95, _escura(pal), {"dura": 1.5, "escurece": 0.95, "tinge": 1.0, "brilho": 0.6, "luz": 0.0})
	_fecha(raiz, piso + CIMA * 1.0, raio * 1.9, NEVOA["fumaca"], 30, 0.95)
	var j := K.junta(raiz, Vector3.ZERO, raio * 1.5, 0.8, pal, {"qtd": 26, "largo": 0.12, "viagem": 0.45, "bola": false})
	if j != null:
		j.global_position = piso + CIMA * raio * 0.45
	C.depois(raiz, 0.8, func() -> void:
		M.onda(raiz, piso, Vector3.RIGHT, 1.0, raio * 1.7, PI, pal, {"vel": 15.0, "altura": raio * 0.34, "rabo": 2.0})
		M.jato(raiz, piso, raio * 0.62, raio * 0.75, pal, {"dura": 1.0})
		M.lajes(raiz, piso, raio * 0.8, pal, {"vida": 1.8, "ergue": raio * 0.13})
		M.cratera(raiz, piso, raio * 1.15, pal, {"vida": 3.4})
		M.poeira(raiz, piso, raio, pal, {"qtd": 18, "sobe": 1.6, "dura": 1.6})
		B.fagulhas(raiz, piso + CIMA * raio * 0.3, pal["energia"], 26, 7.0, 0.2, 1.4, 2.0, 55.0))


# ---------------------------------------------------------------- o que eles soltam o tempo todo

## Névoa que escorre do corpo e fica para trás quando ele anda. `raio` e `tam` (de um tufo) em metros. Quem chama põe na cena.
static func nevoa_do_corpo(cor: Color, raio: float, tam: float, qtd: int, alfa: float, sobe: float = 0.25) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Nevoa"
	p.amount = maxi(1, qtd)
	p.lifetime = 1.6
	p.lifetime_randomness = 0.25
	p.preprocess = p.lifetime  # já nasce com o ciclo cheio
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio
	p.direction = CIMA
	p.spread = 35.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, sobe, 0)
	p.tangential_accel_min = -0.5
	p.tangential_accel_max = 0.5
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25
	p.scale_amount_curve = C.curva(0.55, 1.5)
	p.mesh = M.tufo(snappedf(tam, 0.05))
	p.color_ramp = _rampa_nevoa(cor, alfa)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## O chefinho da noite: brasas que sobem em roda e a névoa quente que ele arrasta.
static func brasas_de_chefe(visual: Node3D, s: float) -> void:
	Fx.embers(visual, Vector3(0, 1.4 * s, 0), 0.7 * s, 18)
	var p := nevoa_do_corpo(Color(0.24, 0.1, 0.08), 0.45 * s, 0.85 * s, C.n(9), 0.7, 0.5)
	p.position = Vector3(0, 0.25 * s, 0)
	visual.add_child(p)


# ---------------------------------------------------------------- ajudantes

## Cores de cada monstro: as do elemento dele ou as do Enfumado, com "corpo" (a cor da pele) e "resto" (o que ele deixa).
static func paleta(kind: String) -> Dictionary:
	if not _pals.has(kind):
		var el := Elementos.do_inimigo(kind)
		var resto := String(RESTO.get(kind, RESTO_DO_ELEMENTO.get(el, "cinza")))
		var p: Dictionary = (LODO if resto == "lodo" else (NEVOA if el == "" else Elementos.paleta(el))).duplicate()
		var todos: Dictionary = load("res://scripts/enemy.gd").KINDS
		p["corpo"] = todos[kind]["cor"] if todos.has(kind) else p["borda"]
		p["resto"] = resto
		_pals[kind] = p
	return _pals[kind]


## Vale desenhar? Com tela, a menos de vfx_basico.LONGE m e dentro do que a câmera vê (com `raio` m de folga).
static func vale(raiz: Node, pos: Vector3, raio: float = 1.0) -> bool:
	if not B.vale(raiz, pos, raio):
		return false
	var cam := raiz.get_viewport().get_camera_3d()
	if cam == null:
		return true
	for plano in cam.get_frustum():
		if plano.distance_to(pos) > raio + 1.5:
			return false
	return true


## Ainda cabe um efeito inteiro de `qual` nesta janela?
static func _cabe(qual: String, lote: int = LOTE) -> bool:
	var agora := Time.get_ticks_msec()
	var l: Array = _lotes.get(qual, [0, 0])
	if agora - int(l[0]) > JANELA:
		l = [agora, 0]
	l[1] = int(l[1]) + 1
	_lotes[qual] = l
	return int(l[1]) <= lote


static func _longe_da_camera(no: Node3D, d: float) -> bool:
	var cam := no.get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(no.global_position) > d


## Escala do corpo dele (1 = o Enfumado, 1,6 m).
static func _tam_de(e) -> float:
	return clampf(float(e.KINDS[e.kind].get("escala", 1.0)), 0.55, 2.4)


static func _piso(raiz: Node, pos: Vector3) -> Vector3:
	return Vector3(pos.x, B._chao(raiz, pos + CIMA * 0.6), pos.z)


## Paleta de coisa apagada: a mancha no chão fica escura, com um fio de cor.
static func _escura(pal: Dictionary) -> Dictionary:
	var f: Color = pal["fumaca"]
	return M._com(pal, {"nucleo": (pal["energia"] as Color).darkened(0.2), "energia": f.darkened(0.35), "borda": f.darkened(0.7)})


## Tufos que nascem em roda e correm para o meio, em parafuso, subindo um pouco: a névoa se juntando.
static func _fecha(raiz: Node, pos: Vector3, raio: float, cor: Color, qtd: int, dura: float) -> void:
	var p := _tufos("NevoaFecha", raio * 0.62, qtd, dura)
	p.explosiveness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = CIMA
	p.emission_ring_height = raio * 0.12
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.72
	p.spread = 25.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	var puxa := 2.0 * raio / (dura * dura)
	p.radial_accel_min = -puxa * 1.05
	p.radial_accel_max = -puxa * 0.8
	p.tangential_accel_min = puxa * 0.35
	p.tangential_accel_max = puxa * 0.6
	p.gravity = Vector3(0, 0.9 * raio / dura, 0)
	p.scale_amount_curve = C.curva(1.05, 0.55)
	p.color_ramp = _rampa_nevoa(cor, 0.85)
	_solta(raiz, p, pos)


## Tufos que largam o corpo e sobem se abrindo: ele virando fumaça.
static func _sobe(raiz: Node, pos: Vector3, raio: float, cor: Color, qtd: int, dura: float) -> void:
	var p := _tufos("CinzaSobe", raio * 1.35, qtd, dura)
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio * 0.8
	p.spread = 30.0
	p.initial_velocity_min = raio * 1.6
	p.initial_velocity_max = raio * 4.2
	p.damping_min = raio * 1.0
	p.damping_max = raio * 2.4
	p.tangential_accel_min = -raio * 1.6
	p.tangential_accel_max = raio * 1.6
	p.gravity = Vector3(0, raio * 1.4, 0)
	p.scale_amount_curve = C.curva(0.7, 1.45)
	p.color_ramp = _rampa_nevoa(cor, 0.88)
	_solta(raiz, p, pos)


static func _tufos(nome: String, tam: float, qtd: int, dura: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = nome
	p.mesh = M.tufo(snappedf(clampf(tam, 0.3, 8.0), 0.1))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.emitting = false
	p.amount = C.n(maxi(3, qtd))
	p.lifetime = dura
	p.lifetime_randomness = 0.25
	p.direction = CIMA
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.3
	return p


static func _solta(raiz: Node, p: CPUParticles3D, pos: Vector3) -> void:
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	B._solta_depois(p, p.lifetime * 2.0 + 0.2)


## Entra depressa, escurece e some.
static func _rampa_nevoa(cor: Color, a: float) -> Gradient:
	var k := "%s|%.2f" % [cor.to_html(false), a]
	if not _cache.has(k):
		var g := Gradient.new()
		g.set_color(0, Color(cor.lightened(0.1), 0.0))
		g.set_color(1, Color(cor.darkened(0.4), 0.0))
		g.add_point(0.2, Color(cor.lightened(0.06), a))
		g.add_point(0.68, Color(cor.darkened(0.15), a * 0.85))
		_cache[k] = g
	return _cache[k]


# ---------------------------------------------------------------- mostruário (tests/palco_mundo.tscn)

const MOSTRA := ["nasce", "nasce_gelo", "nasce_chefe", "morre", "morre_fogo", "morre_gelo", "morre_lodo", "morre_pedra", "morre_agua", "morre_sombra", "animal",
	"prepara", "garra", "punho", "acertou", "pancada", "cuspe_fogo", "cuspe_gelo", "cuspe_lodo", "pisca", "tonto", "torre", "torre_fria", "torre_apaga",
	"flecha_sai", "flecha_bate", "amigo", "armadilha", "armadilha_mestre", "laco", "estrela", "estrela_bate", "colosso", "corpo_enfumado", "corpo_vulto", "corpo_chefe"]


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var peito := pos + CIMA
	match nome:
		"nasce":
			_boneco(raiz, "enfumado", pos)
			nasce(raiz, pos, "enfumado")
		"nasce_gelo":
			_boneco(raiz, "cuspidor_geada", pos)
			nasce(raiz, pos, "cuspidor_geada")
		"nasce_chefe":
			_boneco(raiz, "bruto_elite", pos)
			nasce(raiz, pos, "bruto_elite", 1.9)
		"morre":
			morre(raiz, pos, "enfumado")
		"morre_fogo":
			morre(raiz, pos, "lobo_brasa")
		"morre_gelo":
			morre(raiz, pos, "lobo_gelo")
		"morre_lodo":
			morre(raiz, pos, "lodinho")
		"morre_pedra":
			morre(raiz, pos, "bruto_pedra", 1.4)
		"morre_agua":
			morre(raiz, pos, "peixe_homem")
		"morre_sombra":
			morre(raiz, pos, "vulto")
		"animal":
			cai(raiz, pos, Color(0.5, 0.36, 0.26))
		"prepara", "garra", "punho", "tonto":
			var e = _boneco(raiz, "bruto" if nome == "punho" else "rastejante" if nome == "garra" else "enfumado", pos)
			match nome:
				"prepara":
					prepara(e, 0.5)
				"tonto":
					tonto(e, 2.0)
				_:
					garra(e)
		"acertou":
			acertou(raiz, peito, Vector3(1, 0, 0.3), "enfumado")
		"pancada":
			acertou(raiz, peito, Vector3(1, 0, 0.3), "bruto_pedra", 1.5)
		"cuspe_fogo", "cuspe_gelo", "cuspe_lodo":
			var cor: Color = {"cuspe_fogo": Color(1.0, 0.45, 0.15), "cuspe_gelo": Color(0.6, 0.85, 1.0), "cuspe_lodo": Color(0.45, 0.6, 0.25)}[nome]
			cuspe(raiz, pos + Vector3(-4.0, 1.1, 0.5), pos + Vector3(0.6, 0.3, 0.0), cor)
		"pisca":
			pisca(raiz, pos + Vector3(-2.2, 0, 0.4), pos + Vector3(2.0, 0, -0.2))
		"torre", "torre_fria":
			tiro_torre(raiz, pos + Vector3(-5.0, 4.0, -1.0), peito, nome == "torre_fria")
		"torre_apaga":
			torre_apaga(raiz, pos + CIMA * 1.6)
		"flecha_sai":
			flecha_sai(raiz, peito + CIMA * 0.4, Vector3(1, 0.5, 0.2))
		"flecha_bate":
			flecha_bate(raiz, peito, Vector3(1, -0.6, 0.1))
		"amigo":
			golpe_amigo(raiz, peito, pos + Vector3(-1.5, 1, 0.3))
		"armadilha", "armadilha_mestre":
			espinhos_sobem(raiz, pos, 3.0 if nome == "armadilha_mestre" else 1.4, nome == "armadilha_mestre")
		"laco":
			laco_aperta(raiz, pos, 1.3)
		"estrela":
			marca_queda(raiz, pos, "estrela", 3.2, 1.8)
			C.depois(raiz, 1.8, func() -> void: bate_queda(raiz, pos, "estrela", 3.2))
		"estrela_bate":
			bate_queda(raiz, pos, "estrela", 3.2)
		"colosso":
			colosso_chega(raiz, pos, load("res://scripts/vfx_colossos.gd").paleta("eco"))
		"corpo_enfumado", "corpo_vulto", "corpo_chefe":
			_boneco(raiz, {"corpo_enfumado": "enfumado", "corpo_vulto": "vulto", "corpo_chefe": "bruto_elite"}[nome], pos)


## Um monstro de verdade parado no palco (sem pensar nem bater), para dar o tamanho.
static func _boneco(raiz: Node, kind: String, pos: Vector3):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = kind
	raiz.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.visual.rotation.y = -0.9
	return e
