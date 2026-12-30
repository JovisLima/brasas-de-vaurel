## O que se vê do Mago (scripts/mago.gd): o orbe na ponta do cajado e os poderes. SÓ VISUAL, chamado pelos tipos de
## HabArma.visual em toda máquina; quem decide dano e efeito é o mago.gd, com as mesmas medidas.
##   orbe(arma, id)     a luz presa na coroa do cajado (equipamento.gd): a cor é a do elemento de quem o segura e, no
##                      Mago, os outros dois da Roda giram em volta, pequenos
##   gesto(p, nome, ev) o corpo conjurando (avisos da coreografia): a energia se junta na ponta do cajado
##   tocar(main, a)     Fileira de Gelo, Relâmpago em Cadeia, Conjunção, Chão em Chamas, estouro e centelha
## A Bola de Fogo e os dardos são projéteis: vfx_tiro.gd. Peças de vfx_malhas.gd (M), vfx_cortes.gd (K) e
## vfx_elementos.gd (E).
extends RefCounted

const Elementos = preload("res://scripts/elementos.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const E = preload("res://scripts/vfx_elementos.gd")
const G = preload("res://scripts/vfx_golpes.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")
const Coreografia = preload("res://scripts/coreografia.gd")

const CIMA := Vector3.UP
const RODA := ["fogo", "gelo", "raio"]
## O vão da ponta de cada cajado, a partir da mão (m; +X é o lado dos dedos, para onde o gancho do Aprendiz se dobra), e
## o tamanho do orbe que cabe nele.
const COROA := {"cajado_aprendiz": [Vector3(0.166, 0.695, 0.0), 0.075], "cajado_triade": [Vector3(0.0, 0.555, 0.0), 0.09]}


# ---------------------------------------------------------------- orbe

static func orbe(arma: Node3D, id: String) -> void:
	if not COROA.has(id) or not G.visivel():
		return
	var o := Orbe.new()
	o.name = "Orbe"
	o.id = id
	arma.add_child(o)
	o.position = COROA[id][0]


class Orbe extends Node3D:
	const GIRO := 1.6
	var id := ""
	var el := ""
	var dono = null     # o jogador que segura (null na prévia e no armário)
	var _luz: MeshInstance3D
	var _outros: Array = []
	var _t := randf() * TAU
	var _acha := 0.0

	func _ready() -> void:
		_procurar()
		_vestir(_da_vez())

	## Quem segura: sobe pela árvore até um jogador.
	func _procurar() -> void:
		dono = null
		var n := get_parent()
		while n != null:
			if n.has_method("elemento_da_mao"):
				dono = n
				return
			n = n.get_parent()

	func _da_vez() -> String:
		return String(dono.elemento_da_mao()) if dono != null and is_instance_valid(dono) and String(dono.weapon_id) == id else Elementos.da_arma(id)

	func _vestir(novo: String) -> void:
		var trocou := el != ""
		el = novo
		var r: float = COROA[id][1]
		if _luz != null:
			_luz.queue_free()
		_luz = VfxTiro.dardo(self, el, r, r * {"gelo": 2.2, "raio": 1.2}.get(el, 3.0), {"ritmo": 0.32, "brilho": 0.95})
		_luz.rotation.x = -PI * 0.5  # a cauda para cima: a chama sobe
		if el == "gelo":
			_luz.rotation.x = PI * 0.5  # a ponta do cristal para cima
		for o in _outros:
			o.queue_free()
		_outros.clear()
		if dono != null and is_instance_valid(dono) and dono.mago.atira():
			for outro in RODA:
				if outro != el:
					_outros.append(VfxTiro.dardo(self, outro, 0.03, 0.1, {"ritmo": 0.6, "brilho": 0.85}))
		if trocou:
			K.estrela(self, Vector3.ZERO, 0.5, Elementos.paleta(el), {"dura": 0.22})
			scale = Vector3.ONE * 1.9
			create_tween().tween_property(self, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		_acha -= delta
		if _acha <= 0.0:
			_acha = 0.5
			_procurar()
			var devia: bool = dono != null and dono.mago.atira()
			if devia != not _outros.is_empty():
				el = ""
		var agora := _da_vez()
		if agora != el:
			_vestir(agora)
		# a coroa gira com a mão: a chama continua para cima e os dois pequenos rodam na horizontal
		for i in _outros.size():
			var a := _t * GIRO + PI * i
			var d := Vector3(cos(a), 0.12 * sin(_t * 2.3 + i), sin(a))
			var no: Node3D = _outros[i]
			no.global_position = global_position + d * 0.2
			no.look_at(no.global_position + d.cross(CIMA), CIMA)  # a cauda fica para trás na volta


# ---------------------------------------------------------------- gesto

static func gesto(p, nome: String, ev: Array) -> void:
	var punho: Node3D = p.corpo.punho
	if punho == null or not punho.is_inside_tree():
		return
	var pal := Elementos.paleta(p.mago.elemento())
	var ponta := VfxTiro.ponta(p.corpo)
	match String(ev[1]):
		"comeca":
			var acerto := float(Coreografia.feito(nome)["acerto"])
			if nome == "conjuncao":
				for el in RODA:
					K.junta(punho, ponta, 1.3, acerto * 0.92, Elementos.paleta(el), {"qtd": 8, "bola": el == "raio"})
			else:
				K.junta(punho, ponta, 0.85, acerto * 0.9, pal, {"qtd": 14})
		"acerto":
			K.estrela(punho, ponta, 1.1 if nome == "conjuncao" else 0.8, pal, {"dura": 0.2})
			if nome == "conjuncao" and C.ok(p.main):
				# o pé do cajado bate no chão
				var o: Vector3 = p.global_position + p.facing * 0.35
				K.aro(p.main, Transform3D(Basis.IDENTITY, o + CIMA * 0.12), 0.2, 1.8, Elementos.paleta("raio"), {"pontas": "onda", "largura": 0.4, "some": 0.35})
				M.poeira(p.main, o, 1.0, G.com_chao(pal, p.main, o), {"qtd": 7, "sobe": 0.4, "alfa": 0.4})


# ---------------------------------------------------------------- poderes

static func tocar(main, a: Array) -> void:
	var pos: Vector3 = a[1]
	var r := float(a[2])
	if String(a[0]) == "mago_vez":
		_vez(main, int(a[5]), int(a[6]))
		return
	if not C.ok(main) or not G.visivel():
		return
	match String(a[0]):
		"mago_fileira":
			fileira(main, pos, a[5], r, float(a[6]), float(a[4]))
		"mago_cadeia":
			var quem = main.jogador_por_peer(int(a[6])) if main.has_method("jogador_por_peer") else null
			cadeia(main, VfxTiro.saida(quem, "") if quem != null and is_instance_valid(quem) else pos + CIMA * 1.4 + (a[5] as Vector3) * 0.6, a[7])
		"mago_conjuncao":
			conjuncao(main, pos, r, a[5], a[6], bool(a[7]))
		"mago_chao":
			E._fogo_no_chao(main, pos, r, 0.0, float(a[4]), Elementos.paleta("fogo"))
		"mago_estouro":
			VfxTiro.estoura(main, String(a[5]), pos, r)
		"centelha":
			centelha(main, pos + CIMA, (a[5] as Vector3) + CIMA, String(a[6]))


## A Roda de um Mago virou no anfitrião: nas outras máquinas o cajado dele muda de cor. A dele já virou sozinha.
static func _vez(main, peer: int, proximo: int) -> void:
	if not Rede.cliente() or peer == Rede.meu_id():
		return
	var quem = main.jogador_por_peer(peer)
	if quem != null and is_instance_valid(quem):
		quem.mago.proximo = proximo


## Cristais de gelo que rebentam em fila larga, dos pés do Mago até `comp` m, em `tempo` s, com geada por baixo.
static func fileira(main: Node, pos: Vector3, dir: Vector3, comp: float, meia: float, tempo: float) -> void:
	var pal: Dictionary = E._gelo()
	var terreno := Efeitos._terreno(main)
	var lado := Vector3(-dir.z, 0, dir.x)
	var lista: Array = []
	var u := 1.1
	var i := 0
	while u < comp:
		var k := u / comp
		# no meio, um grande a cada passo; dos lados, menores que abrem para fora
		var alto := lerpf(0.75, 1.7, k) * randf_range(0.85, 1.15) * (1.2 if u + 0.66 >= comp else 1.0)
		lista.append({"pos": M._no_chao(terreno, pos + dir * u + lado * randf_range(-0.22, 0.22) * meia), "altura": alto, "largura": alto * 0.42,
			"pende": dir * randf_range(0.45, 0.7) + lado * randf_range(-0.2, 0.2), "atraso": tempo * k})
		if not C.baixa() or i % 2 == 0:
			for s in [-1.0, 1.0]:
				var h := alto * randf_range(0.42, 0.68)
				lista.append({"pos": M._no_chao(terreno, pos + dir * (u + randf_range(-0.2, 0.25)) + lado * s * meia * randf_range(0.5, 0.92)), "altura": h, "largura": h * 0.46,
					"pende": dir * 0.35 + lado * s * randf_range(0.4, 0.75), "atraso": tempo * k + 0.03})
		u += 0.62
		i += 1
	M.espinhos(main, lista, pal, {"vida": 1.25, "some": 0.45, "sobe": 0.09})
	E.faixa(main, pos + dir * 0.5, pos + dir * (comp + 0.3), meia, "gelo", {"nasce": tempo, "vida": tempo + 1.5, "some": 0.8, "afunila": true})
	var fim: Vector3 = M._no_chao(terreno, pos + dir * (comp - 0.4))
	M.clarao(main, M._no_chao(terreno, pos + dir * comp * 0.5), meia, pal, M._com(G.CHAO, {"raio2": comp * 0.55, "rumo": dir, "dura": 0.6, "luz": 1.6}))
	for j in 3:
		var q: Vector3 = M._no_chao(terreno, pos + dir * comp * (0.3 + 0.3 * j))
		M.estilhacos(main, q, 0.5, pal, {"qtd": 6, "tam": 0.12, "vel": 4.4, "dir": dir * 0.5, "atraso": tempo * (0.3 + 0.3 * j)})
	M.poeira(main, fim, 1.1, pal, {"qtd": 9, "atraso": tempo, "cor": E.PO_FRIO, "alfa": 0.32, "rumo": dir, "arco": 1.6})
	M.petalas(main, fim, meia * 1.05, 1.5, pal, {"atraso": tempo, "pontas": "agulha", "petalas": 1.0, "boca": 0.5, "dura": 0.32, "dupla": false, "pende": dir * 0.6})
	E._ao_bater(main, pos + dir * comp * 0.5, 0.02, "gelo_brota", 5.5, 0.2, true)
	C.depois(main, 1.25, func() -> void: Fx.play_perto("gelo_brota", pos + dir * comp * 0.5, -3.0, 0.1, 1.5))


## O raio sai da ponta do cajado e pula de um em um; cada salto é um risco grosso com ramos, que pisca duas vezes.
static func cadeia(main: Node, de: Vector3, pontos: Array) -> void:
	var pal := Elementos.paleta("raio")
	var peito := CIMA * 1.05
	var elos: Array = []
	var antes := de
	for i in pontos.size():
		var q: Vector3 = (pontos[i] as Vector3) + (peito if pontos.size() > 1 or i > 0 else CIMA * 0.6)
		elos.append([antes, q])
		antes = q
	var passo := 0.055
	K.raios(main, elos, pal, {"largo": 0.2, "torto": 0.11, "dura": 0.3, "intervalo": passo, "galhos": 2, "corre": 0.12})
	K.raios(main, elos, pal, {"largo": 0.1, "torto": 0.17, "dura": 0.22, "intervalo": passo, "atraso": 0.17, "brilho": 0.8})
	for i in pontos.size():
		var q: Vector3 = elos[i][1]
		var at := passo * i + 0.03
		var e := K.estrela(main, Vector3.ZERO, 1.5 if i == 0 else 1.0, pal, {"dura": 0.2, "atraso": at, "giro": randf() * PI})
		if e != null:
			e.global_position = q
		M.faiscas(main, q, 0.8, pal, {"qtd": 12 if i == 0 else 8, "atraso": at, "vida": 0.4, "cor_luz": pal["acento"]})
		if i < 3:
			M.clarao(main, pontos[i], 1.5 if i == 0 else 1.1, pal, M._com(G.CHAO, {"dura": 0.32, "atraso": at, "luz": 2.4 if i == 0 else 0.0}))
		if i == 0:
			M.cratera(main, pontos[i], 1.5, pal, {"atraso": at, "abre": 0.08, "vida": 0.9, "esfria": 0.4})
	Fx.play_perto("raio_cai", pontos[0], -1.5, 0.08, 1.25)


## Uma fagulha do elemento salta de um inimigo para outro (passiva do Cajado da Tríade).
static func centelha(main: Node, de: Vector3, ate: Vector3, el: String) -> void:
	if el == "raio":
		K.raios(main, [[de, ate]], Elementos.paleta(el), {"largo": 0.1, "torto": 0.16, "dura": 0.24, "galhos": 1, "corre": 0.2})
		VfxTiro.toque(main, el, ate, (ate - de).normalized())
		return
	var no := Node3D.new()
	no.name = "Centelha"
	main.add_child(no)
	no.global_position = de
	if de.distance_to(ate) > 0.1:
		no.look_at(ate, CIMA if absf((ate - de).normalized().y) < 0.95 else Vector3.RIGHT)
	VfxTiro.dardo(no, el, 0.13, 0.9)
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", ate, maxf(0.08, de.distance_to(ate) / 26.0))
	tw.tween_callback(func() -> void:
		VfxTiro.toque(main, el, ate, (ate - de).normalized())
		no.queue_free())


## Conjunção: três sinais giram sobre o lugar e caem um por um. O meteoro abre o chão; o gelo cobre tudo em cristais que
## se fecham para o meio; os raios quebram o gelo. `tempos` = quando cada um bate; `puxa` = o vento arrasta antes do gelo.
static func conjuncao(main: Node, pos: Vector3, r: float, de_quem: Vector3, tempos: Array, puxa: bool) -> void:
	var fogo := Elementos.paleta("fogo")
	var gelo: Dictionary = E._gelo()
	var raio := Elementos.paleta("raio")
	var t0 := float(tempos[0])
	var t1 := float(tempos[1])
	var t2 := float(tempos[2])
	# o lugar marcado: três riscos de cor que giram na beira até o fim
	var riscos: Array = []
	for i in RODA.size():
		var l: Array = []
		for j in 15:
			var a := TAU * i / 3.0 + j / 14.0 * TAU * 0.27
			l.append(Vector3(sin(a) * r, 0.14, cos(a) * r))
		riscos.append(l)
	var pals := [fogo, gelo, raio]
	for i in 3:
		K.linhas(main, pos, [riscos[i]], pals[i], {"largo": 0.09, "risca": 0.22, "segura": t2 - 0.2, "some": 0.3, "gira": 0.34, "afina": 0.3, "segue": true})
	# --- fogo: cai de trás de quem conjurou, para se ver a queda inteira
	var vem := (de_quem - pos) * Vector3(1, 0, 1)
	vem = vem.normalized() if vem.length() > 0.5 else Vector3(-0.6, 0, 0.8)
	var cai := minf(0.5, t0 * 0.92)
	E.Cometa.lancar(main, pos + vem.rotated(CIMA, 0.9) * 7.0 + CIMA * 17.0, pos, t0 - cai, cai, r * 0.42, fogo)
	M.impacto(main, pos, r * 0.92, G.com_chao(fogo, main, pos), {"atraso": t0, "peso": 1.2, "clarao": G.CHAO, "petalas": {"pontas": "chama", "altura": r * 0.8, "corpo": 0.95},
		"lajes": {"ergue": r * 0.14, "vida": t1 - t0 + 0.2}, "cratera": {"vida": t1 - t0 + 0.5}, "poeira": {"qtd": 8, "cor": fogo["fumaca"]}})
	E._fogo_no_chao(main, pos, r * 0.8, t0, maxf(0.1, t1 - t0 - 0.1), fogo)
	E._ao_bater(main, pos, t0, "fogo_brota", -3.0, 0.5, true)
	# --- vento que arrasta para o meio
	if puxa:
		K.redemoinho(main, pos, r, gelo, {"atraso": t1 - 0.42, "abre": 0.12, "segura": 0.25, "some": 0.2, "voltas": 1.4})
	# --- gelo: da beira para o meio
	var terreno := Efeitos._terreno(main)
	var lista: Array = []
	var giro := randf() * TAU
	for anel in 3:
		var ra: float = r * [0.9, 0.58, 0.24][anel]
		var qtd: int = [15, 9, 4][anel]
		if C.baixa():
			qtd = int(qtd * 0.6)
		for i in qtd:
			var a := giro + TAU * (i + 0.5 * (anel % 2) + randf_range(-0.16, 0.16)) / qtd
			var d := Vector3(cos(a), 0, sin(a))
			var h: float = [1.5, 2.1, 2.9][anel] * randf_range(0.8, 1.2)
			lista.append({"pos": M._no_chao(terreno, pos + d * ra * randf_range(0.93, 1.05)), "altura": h, "largura": h * 0.36, "pende": d * -[0.7, 0.45, 0.2][anel], "atraso": 0.05 * anel + randf() * 0.03})
	M.espinhos(main, lista, gelo, {"atraso": t1 - 0.04, "vida": t2 - t1 - 0.02, "some": 0.25, "sobe": 0.12})
	E.poca(main, pos, r, "gelo", {"atraso": t1 - 0.05, "nasce": 0.2, "vida": t2 - t1 + 0.8, "some": 0.8})
	M.clarao(main, pos, r * 0.7, gelo, M._com(G.CHAO, {"atraso": t1, "dura": 0.4, "luz": 0.0}))
	M.poeira(main, pos, r * 0.85, gelo, {"atraso": t1, "qtd": 12, "cor": E.PO_FRIO, "alfa": 0.3})
	E._ao_bater(main, pos, t1, "gelo_brota", 1.0, 0.35, true)
	# --- raio: três de uma vez, em volta e no meio
	for i in 3:
		var onde: Vector3 = pos if i == 0 else M._no_chao(terreno, pos + Vector3(sin(giro + PI * i), 0, cos(giro + PI * i)) * r * 0.55)
		E.raio(main, onde, raio, {"atraso": t2 + 0.05 * i, "de": Vector3(randf_range(-3.0, 3.0), 18.0, randf_range(-4.0, 1.0)), "largo": 0.62 if i == 0 else 0.42, "torto": 1.1, "ramos": 5 if i == 0 else 3})
	M.petalas(main, pos, r * 1.05, r * 0.55, raio, {"atraso": t2, "pontas": "agulha", "petalas": 1.0, "dura": 0.32, "abre": 0.05, "curva": 0.8})
	M.clarao(main, pos, r * 0.8, raio, M._com(G.CHAO, {"atraso": t2, "luz": 4.0, "dura": 0.35}))
	K.aro(main, Transform3D(Basis.IDENTITY, pos + CIMA * 0.2), 0.6, r * 1.08, raio, {"atraso": t2, "pontas": "agulha", "largura": r * 0.3, "some": 0.35})
	M.estilhacos(main, pos, r * 0.75, gelo, {"atraso": t2 + 0.02, "qtd": 26, "tam": 0.22, "vel": 7.5, "alto": 0.8})
	M.faiscas(main, pos + CIMA * 0.5, r * 0.7, raio, {"atraso": t2, "qtd": 20, "cor_luz": raio["acento"]})
	E._ao_bater(main, pos, t2, "raio_cai", -2.0, 0.6, true)
