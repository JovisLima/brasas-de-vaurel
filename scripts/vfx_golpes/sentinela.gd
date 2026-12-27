## Sentinela do Sino Velho: cantaria e bronze. O chão responde como arquitetura: blocos lavrados, lajes e pilares que
## sobem retos, em ordem, e caem em ordem; o bronze só aparece quando ele soa. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"dois_punhos": [0.92, 0.9], "marcha": [1.0, 0.0, 0.5], "marcha_2": [0.0, 0.0], "marcha_3": [0.0, 0.0], "badalada": [0.0, 1.1],
	"muralha": [0.86, 0.0, 1.0], "blocos": [1.0, 0.0, 0.8], "furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["sentinela_laje", -22.0, 0.9, 0.94, 0.3]
## A onda que sai do sino é de bronze: escura o bastante para se ler na laje clara da Arena, onde ela sempre luta.
const BRONZE := {"cor": Color(0.6, 0.4, 0.15), "escura": Color(0.13, 0.07, 0.03)}


static func prepara(x: Cena) -> void:
	match x.golpe:
		"gancho":
			x.avisos()
			_raspa(x)
		"dois_punhos":
			x.avisos()
			_po_do_braco(x, "mao_d")
			_po_do_braco(x, "mao_e")
		"marcha", "marcha_2", "marcha_3":
			x.avisos()
			_po_do_braco(x, x.de_lado("pe"))
		"badalada":
			_enche_o_sino(x)
		"muralha":
			_forca_o_chao(x)
		"blocos":
			_pega_o_bloco(x)
		"furia":
			_abre_o_peito(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"gancho":
			_gancho(x)
		"dois_punhos":
			_dois_punhos(x)
		"marcha", "marcha_2", "marcha_3":
			_marcha(x)
		"badalada":
			_badalada(x)
		"muralha":
			_muralha(x)
		"blocos":
			_blocos(x)
		"furia":
			_furia(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal, {"materia": "pedra"})


## Pedra lavrada da Ruína: cinza esverdeada, sem brasa.
static func _pedra(op: Dictionary = {}) -> Dictionary:
	return Malhas._com({"materia": "pedra", "cor_a": Color(0.2, 0.21, 0.2), "cor_b": Color(0.68, 0.7, 0.64)}, op)


static func _po(x: Cena) -> Color:
	return Color(x.pal["fumaca"]).lerp(Color(0.62, 0.62, 0.56), 0.5)


## Giro que põe a frente (+z) da peça virada para `f`.
static func _de_frente(f: Vector3) -> float:
	return atan2(f.x, f.z)


static func _po_do_braco(x: Cena, osso: String, por: float = 0.24) -> void:
	x.depois(maxf(0.0, x.tempo - 0.22), func() -> void:
		x.po(osso, por, {"cor": _po(x), "tam": 2.0, "qtd": 24, "vida": 0.5, "raio": 1.1, "alfa": 0.5}))


# ---------------------------------------------------------------- gancho: a coluna que brota, balança e desaba

## O punho vem raspando o chão: faíscas de bronze na pedra.
static func _raspa(x: Cena) -> void:
	_po_do_braco(x, x.de_lado("mao"), 0.3)
	for k in 3:
		x.depois(maxf(0.0, x.tempo - 0.17 + 0.055 * k), func() -> void:
			var p := x.no_chao(x.osso(x.de_lado("mao")).origin)
			Malhas.faiscas(x.mundo, p, 0.7, x.pal, {"qtd": 7, "dir": x.rumo() + Vector3.UP * 0.4, "vel": 9.0}))


static func _gancho(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var r := x.raio()
	var lista: Array = []
	var alto := 0.0
	var tomba := (f * 0.9 + direita * randf_range(-0.6, 0.6)).normalized()
	for i in 5:
		var l: float = [2.15, 1.95, 1.8, 1.6, 1.45][i]
		var h: float = [1.25, 1.15, 1.1, 1.05, 0.95][i]
		lista.append({"malha": "bloco", "pos": p, "acima": alto, "esc": Vector3(l, h, l), "giro": _de_frente(f) + randf_range(-0.22, 0.22), "fica": 0.55, "entra": 0.15,
				"balanca": tomba * 0.42, "fim": "solta", "vel": tomba * (0.8 + 0.7 * i) + Vector3(randf_range(-1, 1), randf_range(0.0, 1.5), randf_range(-1, 1)), "vem": Vector3(0, -6.0, 0)})
		alto += h
	# a base: blocos menores que o chão cospe em volta, em cruz
	for i in 6:
		var a := _de_frente(f) + TAU * (i + 0.5) / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		var h := randf_range(0.8, 1.5)
		lista.append({"malha": "bloco", "pos": p + d * r * randf_range(0.6, 0.8), "acima": -0.25, "esc": Vector3(randf_range(0.8, 1.1), h, randf_range(0.8, 1.1)), "giro": a, "pende": d * randf_range(0.2, 0.5),
				"atraso": 0.03 + 0.02 * (i % 3), "fica": randf_range(0.5, 0.8)})
	Malhas.pecas(x.mundo, lista, x.pal, _pedra({"calor": 0.25, "esfria": 0.5}))
	Malhas.cratera(x.mundo, p, r * 1.5, x.pal, {"esfria": 0.5, "abre": 0.12, "brilho": 0.7})
	Malhas.jato(x.mundo, p, r * 1.35, 3.8, x.pal, _pedra({"cor": _po(x), "calor": 0.2}))
	x.lascas(p, r * 0.6, x.pal, _pedra({"qtd": 18, "tam": 0.34, "alto": 1.7, "dir": f * 0.3}))
	Malhas.poeira(x.mundo, p, r * 1.1, x.pal, {"qtd": 12, "atraso": 0.04, "cor": _po(x)})
	x.treme(p, 0.5)
	x.som("sentinela_laje", p, 6.0)
	x.som("mg_muralha", p, 0.0, 1.15)
	x.depois(1.05, func() -> void:
		var q := x.no_chao(p + tomba * 2.6)
		Malhas.poeira(x.mundo, q, r, x.pal, {"qtd": 12, "sobe": 1.4, "cor": _po(x)})
		x.treme(q, 0.25)
		x.som("pedra", q, 3.0, 0.75))


# ---------------------------------------------------------------- dois punhos: a calçada se ergue em fila e tomba

static func _dois_punhos(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var direita := Vector3(-f.z, 0, f.x)
	var z: PackedFloat32Array = x.zonas[0]
	var comp := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var meia := z[Golpes.B]
	Malhas.clarao(x.mundo, p, 2.0, x.pal, {"luz": 2.0, "dura": 0.3, "brilho": 0.5})
	Malhas.lajes(x.mundo, p, 2.3, x.pal, _pedra({"ergue": 0.7, "inclina": 0.8, "vida": 1.6, "esfria": 0.4}))
	Malhas.jato(x.mundo, p, 2.8, 2.6, x.pal, _pedra({"cor": _po(x), "calor": 0.25}))
	x.lascas(p, 1.4, x.pal, _pedra({"qtd": 14, "tam": 0.3, "dir": f * 0.5}))
	var lista: Array = []
	var filas := 6
	for i in filas:
		var k := float(i) / (filas - 1)
		var d := lerpf(0.9, comp - 0.5, k)
		var h := lerpf(1.6, 2.7, k)
		var larga := (meia + 0.25 + 0.25 * k) * 2.0
		# amarração de pedreiro: uma fila com duas lajes, a seguinte com três
		var n := 2 + i % 2
		for j in n:
			var lg := larga / n
			var ao_lado := (j + 0.5) * lg - larga * 0.5
			lista.append({"malha": "placa", "pos": p + f * d + direita * ao_lado, "acima": -0.12, "esc": Vector3(lg / 1.28, h * randf_range(0.9, 1.08), 1.7), "giro": _de_frente(f) + randf_range(-0.05, 0.05),
					"pende": f * randf_range(-0.06, 0.02), "atraso": d / vel + randf_range(0.0, 0.02), "fica": 0.4, "fim": "tomba", "rumo": f, "cai": 0.42})
	Malhas.pecas(x.mundo, lista, x.pal, _pedra({"calor": 0.2, "esfria": 0.5}))
	for i in 3:
		var d := comp * (0.25 + 0.33 * i)
		var q := x.no_chao(p + f * d)
		Malhas.jato(x.mundo, q, 1.9, 1.6 + 0.3 * i, x.pal, _pedra({"cor": _po(x), "duplo": false, "pende": f * 0.8, "atraso": d / vel, "calor": 0.1}))
		Malhas.poeira(x.mundo, q, 1.9, x.pal, {"qtd": 7, "atraso": d / vel + 0.92, "cor": _po(x), "anda": 2.6})
		x.depois(d / vel, func() -> void: x.som("mg_muralha", q, -4.0, 1.2 + 0.12 * i))
		x.depois(d / vel + 0.93, func() -> void:
			x.treme(q, 0.2, 18.0)
			x.som("sentinela_laje", q, -3.0, 1.12 + 0.07 * i))
	x.treme(p, 0.55)
	x.som("sentinela_laje", p, 7.0, 0.84)


# ---------------------------------------------------------------- marcha: cada pisada é um carimbo de bronze

static func _marcha(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var r := x.raio()
	var ultima := x.golpe == "marcha_3"
	Malhas.friso(x.mundo, p, r, x.pal, {"vel": 15.0, "dura": 0.9, "faixas": Vector3(0.0, 0.44, 0.85), "letra": 0.62})
	Malhas.onda(x.mundo, p, f, 0.8, r + 0.3, PI, x.pal, Malhas._com({"vel": 15.0, "altura": 1.7 if ultima else 1.25, "dentes": 0.3, "faixas": 2.0, "corpo": 0.95, "fio": 0.7}, BRONZE))
	# as pedras da calçada pulam em volta do pé, em quadrado
	var lista: Array = []
	var n := 12 if ultima else 8
	for i in n:
		var a := _de_frente(f) + TAU * (i + 0.5) / n
		var d := Vector3(sin(a), 0, cos(a))
		var quadrado := 1.0 / maxf(absf(sin(a - _de_frente(f))), absf(cos(a - _de_frente(f))))
		var h := randf_range(0.55, 0.95) * (1.35 if ultima else 1.0)
		lista.append({"malha": "bloco", "pos": p + d * r * 0.5 * quadrado, "acima": -0.2, "esc": Vector3(1.0, h, 1.0), "giro": _de_frente(f), "pende": d * 0.18, "atraso": 0.05, "entra": 0.09, "fica": 0.14})
	Malhas.pecas(x.mundo, lista, x.pal, _pedra({"calor": 0.2, "esfria": 0.4}))
	Malhas.poeira(x.mundo, p, r * 0.75, x.pal, {"qtd": 10, "cor": _po(x), "sobe": 0.6})
	x.lascas(p, r * 0.4, x.pal, _pedra({"qtd": 9, "tam": 0.2, "alto": 0.8}))
	x.treme(p, 0.5 if ultima else 0.36)
	x.som("sentinela_laje", p, 5.0 if ultima else 3.0, 0.8 if ultima else 0.95)
	x.som("sino_gongo", p, -9.0, [1.0, 1.12, 0.84][["marcha", "marcha_2", "marcha_3"].find(x.golpe)])


# ---------------------------------------------------------------- badalada: o peito é o sino

static func _enche_o_sino(x: Cena) -> void:
	x.avisos()
	var c := x.ponto()
	# o cascalho em volta já vibra antes da pancada
	var no := Malhas.suspensas(x.mundo, c, 3.0, x.raio() * 0.9, x.pal, _pedra({"qtd": 22, "tam": 0.34, "alto": 0.7, "sobe": x.tempo * 0.7}))
	x.guarda("cascalho", no)
	x.ao_parar(no, func(n: Node) -> void: n.call(&"cair"))
	x.voz("voz", 1.0, 0.9)


static func _badalada(x: Cena) -> void:
	var c := x.ponto()
	var f := x.rumo()
	var z: PackedFloat32Array = x.zonas[0]
	var r := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var ab := z[Golpes.B]
	var peito := x.osso("peito").origin + f * 1.6
	var cascalho := x.guardado("cascalho")
	if cascalho != null:
		cascalho.explodir(9.0)
	Malhas.faiscas(x.mundo, peito, 1.6, x.pal, {"qtd": 26, "vel": 12.0, "dir": f * 0.6})
	C.luz(x.mundo, peito + f * 0.6, x.pal["energia"], 5.0, 13.0, 0.3)
	Malhas.friso(x.mundo, c, r, x.pal, {"vel": vel, "dura": 1.5, "rumo": f, "meio_ang": ab})
	for i in 3:
		Malhas.onda(x.mundo, c, f, 1.2, r + 0.4 - 0.5 * i, ab, x.pal, Malhas._com({"vel": vel * (1.0 - 0.1 * i), "altura": 3.6 - 0.7 * i, "tomba": 0.35, "dentes": 0.12, "faixas": 4.0,
				"corpo": 0.96 - 0.08 * i, "fio": 0.9, "rabo": 0.6, "atraso": 0.17 * i}, BRONZE))
	for i in 7:
		var a := lerpf(-ab * 0.9, ab * 0.9, i / 6.0)
		var d := f.rotated(Vector3.UP, a)
		Malhas.poeira(x.mundo, x.no_chao(c + d * r * 0.62), 2.0, x.pal, {"qtd": 4, "atraso": r * 0.62 / vel, "rumo": d, "arco": 0.8, "anda": 3.6, "cor": _po(x)})
	x.treme(c, 0.8, 36.0)
	x.som("sentinela_sino", peito, 10.0)
	x.som("mg_badalada", peito, 1.0, 0.7)
	x.som("sentinela_laje", peito, 1.0, 0.8)


# ---------------------------------------------------------------- muralha: pilares do meio para as pontas

static func _forca_o_chao(x: Cena) -> void:
	x.avisos()
	var c := x.ponto()
	x.depois(x.quadro(13), func() -> void:
		var maos := x.no_chao(x.osso("mao_d").origin.lerp(x.osso("mao_e").origin, 0.5))
		Malhas.poeira(x.mundo, maos, 1.8, x.pal, {"qtd": 8, "cor": _po(x)})
		Malhas.lajes(x.mundo, maos, 2.0, x.pal, _pedra({"ergue": 0.3, "inclina": 0.6, "falta": 0.4, "esfria": 0.3, "vida": 1.8}))
		x.treme(maos, 0.22)
		x.som("pedra", maos, 1.0, 0.7))
	# as pedrinhas pulam ao longo da linha onde ela vai nascer
	var d := x.rumo(0)
	for i in 5:
		var q := x.no_chao(c + d * (i - 2) * 2.7)
		x.depois(x.quadro(16 + i * 3), func() -> void:
			x.lascas(q, 0.7, x.pal, _pedra({"qtd": 4, "tam": 0.14, "alto": 0.9, "vel": 2.0}))
			Malhas.poeira(x.mundo, q, 1.0, x.pal, {"qtd": 3, "cor": _po(x), "alfa": 0.4}))


static func _muralha(x: Cena) -> void:
	var c := x.ponto()
	var d := x.rumo(0)
	var z: PackedFloat32Array = x.zonas[0]
	var meia := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var fora := (c - x.onde())
	fora.y = 0.0
	fora = fora.normalized()
	var lista: Array = []
	var n := 9
	for i in n:
		var s := lerpf(-meia + 0.6, meia - 0.6, float(i) / (n - 1))
		var k := absf(s) / meia
		var alt := lerpf(4.9, 3.3, k) * randf_range(0.93, 1.05)
		var gr := randf_range(1.25, 1.4)
		var at := absf(s) / vel
		var p := c + d * s + fora * randf_range(-0.12, 0.12)
		var g := randf() * TAU
		var fica := 0.62 + 0.35 * k + randf_range(0.0, 0.08)
		var cai := (fora * (1.0 if randf() < 0.7 else -1.0) + d * randf_range(-0.5, 0.5)).normalized()
		var comum := {"pos": p, "atraso": at, "vem": Vector3(0, -alt * 1.15, 0), "entra": 0.16}
		lista.append(Malhas._com(comum, {"malha": "tambor", "acima": -0.2, "esc": Vector3(gr, alt * 0.42, gr), "giro": g, "fica": fica + 0.35}))
		lista.append(Malhas._com(comum, {"malha": "tambor", "acima": alt * 0.42 - 0.2, "esc": Vector3(gr * 0.94, alt * 0.44, gr * 0.94), "giro": g + 0.4, "fica": fica, "balanca": cai * 0.12, "fim": "solta",
				"vel": cai * randf_range(1.5, 2.6) + Vector3.UP * 0.6}))
		lista.append(Malhas._com(comum, {"malha": "bloco", "acima": alt * 0.86 - 0.2, "esc": Vector3(gr * 1.25, alt * 0.14, gr * 1.25), "giro": _de_frente(fora), "fica": fica, "balanca": cai * 0.12, "fim": "solta",
				"vel": cai * randf_range(2.2, 3.6) + Vector3.UP * randf_range(1.0, 2.2)}))
		if i % 2 == 0:
			Malhas.jato(x.mundo, x.no_chao(p), 1.9, 2.0, x.pal, _pedra({"cor": _po(x), "duplo": false, "atraso": at, "calor": 0.1}))
			Malhas.poeira(x.mundo, x.no_chao(p), 1.8, x.pal, {"qtd": 6, "atraso": at + fica + 0.5, "cor": _po(x), "sobe": 1.3})
		if i % 4 == 0:
			x.lascas(x.no_chao(p), 0.9, x.pal, _pedra({"qtd": 7, "tam": 0.26, "atraso": at}))
	Malhas.pecas(x.mundo, lista, x.pal, _pedra({"calor": 0.2, "esfria": 0.5}))
	Malhas.fenda(x.mundo, x.no_chao(c - d * meia), x.no_chao(c + d * meia), 1.9, x.pal, {"abre": 0.05, "abertura": 0.7, "vida": 2.2, "esfria": 0.6, "brilho": 0.6})
	x.treme(c, 0.6)
	x.som("mg_muralha", c, 5.0, 0.75)
	x.som("sentinela_laje", c, 4.0, 0.75)
	x.depois(1.25, func() -> void:
		x.treme(c, 0.3)
		x.som("pedra", c, 4.0, 0.65))


# ---------------------------------------------------------------- blocos: um que vira três no ar

const BLOCO := 2.0

## O bloco sai do chão sozinho e vem para a palma.
static func _pega_o_bloco(x: Cena) -> void:
	x.avisos()
	x.depois(x.quadro(5), func() -> void:
		var mao := x.de_lado("mao")
		var no := x.nas_maos(mao, "", 0.0)
		var chao := x.no_chao(no.global_position)
		no.acima = chao.y - no.global_position.y - BLOCO * 0.6
		var bloco := Malhas.solta(no, "bloco", BLOCO, x.pal, _pedra())
		bloco.rotation = Vector3(0.2, 0.5, -0.15)
		x.guarda("bloco", no)
		var tw := no.create_tween().set_parallel()
		tw.tween_property(no, "acima", BLOCO * 0.62, x.quadro(14)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(bloco, "rotation", Vector3(-0.1, 2.1, 0.12), x.quadro(26)).set_trans(Tween.TRANS_SINE)
		Malhas.lajes(x.mundo, chao, 1.9, x.pal, _pedra({"ergue": 0.4, "inclina": 0.9, "falta": 0.45, "esfria": 0.3, "vida": 1.8}))
		Malhas.poeira(x.mundo, chao, 1.6, x.pal, {"qtd": 7, "cor": _po(x)})
		x.som("pedra", chao, 0.0, 0.8))
	if is_instance_valid(x.preparo):
		# golpe interrompido: o bloco cai da mão. Adiado, porque na hora em que o preparo sai o mundo não aceita peça nova
		var cai := func() -> void:
			var no := x.guardado("bloco") as Node3D
			if no != null:
				var p := no.global_position
				no.queue_free()
				Malhas.rolantes(x.mundo, [{"pos": p, "tam": BLOCO, "vel": Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))}], x.pal, _pedra({"forma": "bloco"}))
		x.preparo.tree_exiting.connect(cai, CONNECT_DEFERRED)


static func _blocos(x: Cena) -> void:
	var no := x.guardado("bloco") as Node3D
	var de := no.global_position if no != null else x.osso(x.de_lado("mao")).origin + Vector3(0, 1, 0)
	if no != null:
		no.queue_free()
	var alvo := x.ponto(0)
	# parte-se a 40% do caminho; dali cada pedaço vai para a sua roda
	var parte := x.atraso(0) * 0.42
	var meio := de.lerp(alvo, 0.42) + Vector3(0, maxf(1.6, de.distance_to(alvo) * 0.09), 0)
	Malhas.projetil(x.mundo, de, meio, parte, x.pal, _pedra({"forma": "bloco", "tam": BLOCO, "arco": 0.5, "giro": 0.45, "calor": 0.0}))
	x.som("colosso_vento", de, 6.0, 0.95)
	x.depois(parte, func() -> void:
		x.lascas(meio, 0.9, x.pal, _pedra({"qtd": 14, "tam": 0.26, "vel": 6.0}))
		Malhas.poeira(x.mundo, meio, 1.1, x.pal, {"qtd": 7, "cor": _po(x), "sobe": 0.2})
		x.som("pedra", meio, 2.0, 1.1))
	for i in x.zonas.size():
		var q := x.ponto(i)
		var voo := x.atraso(i) - parte
		Malhas.projetil(x.mundo, meio, q + Vector3(0, 0.5, 0), voo, x.pal, _pedra({"forma": "bloco", "tam": BLOCO * 0.68, "arco": 0.9, "giro": 0.8, "calor": 0.0, "atraso": parte}))
		x.depois(x.atraso(i), func() -> void: _cai_bloco(x, q, x.raio(i)))


static func _cai_bloco(x: Cena, p: Vector3, r: float) -> void:
	# o bloco fica cravado, torto; em volta, as lajes do lugar saltam
	Malhas.pecas(x.mundo, [{"malha": "bloco", "pos": p, "acima": -0.45, "esc": Vector3.ONE * BLOCO * 0.72, "giro": randf() * TAU, "pende": Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), "entra": 0.02, "vem": Vector3(0, 0.6, 0), "fica": 0.8}],
			x.pal, _pedra())
	Malhas.lajes(x.mundo, p, r * 1.1, x.pal, _pedra({"ergue": 0.8, "inclina": 0.8, "vida": 1.1, "esfria": 0.4}))
	Malhas.jato(x.mundo, p, r * 1.25, 2.7, x.pal, _pedra({"cor": _po(x), "calor": 0.15}))
	x.lascas(p, r * 0.5, x.pal, _pedra({"qtd": 12, "tam": 0.28, "alto": 1.3}))
	Malhas.poeira(x.mundo, p, r * 0.9, x.pal, {"qtd": 8, "cor": _po(x)})
	x.treme(p, 0.35)
	x.som("sentinela_laje", p, 4.0)
	x.som("pedra", p, -1.0, 0.8)


# ---------------------------------------------------------------- fúria: ele abre o próprio peito e o templo se ergue em volta

const FORCA := [20.0, 27.0, 34.0, 41.0]  # quadros em que a rachadura do peito cede mais um pouco

static func _abre_o_peito(x: Cena) -> void:
	x.depois(maxf(0.0, x.quadro(FORCA[0]) - 0.1), func() -> void: x.som("sentinela_furia", x.osso("peito").origin, 4.0))
	for i in FORCA.size():
		x.depois(maxf(0.0, x.quadro(FORCA[i])), func() -> void:
			var f := x.frente()
			var p := x.osso("peito").origin + f * 1.7
			x.lascas(p, 0.7, x.pal, _pedra({"qtd": 5 + 2 * i, "tam": 0.22 + 0.04 * i, "vel": 3.0 + i, "dir": f, "alto": 0.4}))
			Malhas.aneis(x.mundo, [{"pos": p, "eixo": f, "de": 0.5, "ate": 1.8 + 0.7 * i, "vida": 0.34}], x.pal, {"vel": 5.0, "cinta": 0.6, "cor": _po(x)})
			x.po("peito", 0.25, {"cor": _po(x), "tam": 1.3, "qtd": 10, "vida": 0.6, "raio": 0.9})
			x.treme(p, 0.1 + 0.05 * i)
			x.som("pedra", p, -2.0 + 1.5 * i, 0.9 - 0.08 * i)
			x.som("sino", p, -10.0 + 2.5 * i, 0.55))


static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var f := x.frente()
	var peito := x.osso("peito").origin + f * 1.5
	C.luz(x.mundo, peito + f * 1.5, x.pal["energia"], 6.0, 16.0, 0.35)
	Malhas.faiscas(x.mundo, peito, 1.6, x.pal, {"qtd": 26, "vel": 13.0, "dir": f * 0.8})
	x.lascas(peito, 1.6, x.pal, _pedra({"qtd": 16, "tam": 0.5, "vel": 9.0, "dir": f * 1.4, "alto": 0.5}))
	var voltas: Array = []
	for i in 3:
		voltas.append({"pos": peito, "eixo": f + Vector3.UP * 0.25, "de": 1.0, "ate": 5.0 + 1.5 * i, "vida": 0.55, "atraso": 0.13 * i})
	Malhas.aneis(x.mundo, voltas, x.pal, {"vel": 9.0, "cinta": 1.3, "cor": _po(x)})
	Malhas.friso(x.mundo, c, 13.0, x.pal, {"vel": 24.0, "dura": 1.8})
	# o templo de que ele era guarda: oito colunas com vergas, que sobem da frente para trás e caem para fora, uma empurrando a outra
	var lista: Array = []
	var raio := 9.6
	var gr := 1.3
	var alt := 5.4
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var lado := absf(wrapf(a, -PI, PI)) / PI
		var p := x.em_volta(a, raio)
		var fora := (p - c)
		fora.y = 0.0
		fora = fora.normalized()
		var at := 0.1 + 0.32 * lado
		var fica := 1.0 + 0.5 * lado
		var comum := {"pos": p, "atraso": at, "vem": Vector3(0, -alt * 1.3, 0), "entra": 0.2, "fica": fica, "fim": "tomba", "rumo": fora, "cai": 0.62}
		var g := randf() * TAU
		lista.append(Malhas._com(comum, {"malha": "tambor", "acima": -0.2, "esc": Vector3(gr, alt * 0.45, gr), "giro": g}))
		lista.append(Malhas._com(comum, {"malha": "tambor", "acima": alt * 0.45 - 0.2, "esc": Vector3(gr * 0.94, alt * 0.45, gr * 0.94), "giro": g + 0.5}))
		lista.append(Malhas._com(comum, {"malha": "bloco", "acima": alt * 0.9 - 0.2, "esc": Vector3(gr * 1.4, alt * 0.12, gr * 1.4), "giro": _de_frente(fora)}))
		if i % 2 == 0:
			# a verga entre esta coluna e a próxima; quebra e cai antes delas
			var q := x.em_volta(a + TAU / 16.0, raio * 0.925)
			lista.append({"malha": "bloco", "pos": q, "acima": alt * 1.02 - 0.2, "esc": Vector3(7.6, 0.95, 1.25), "giro": _de_frente((q - c).normalized()), "atraso": at + 0.05, "vem": Vector3(0, -alt * 1.3, 0),
					"entra": 0.2, "fica": fica - 0.2, "fim": "solta", "vel": (q - c).normalized() * 3.0 + Vector3.UP * 1.5})
		Malhas.jato(x.mundo, p, 1.9, 2.6, x.pal, _pedra({"cor": _po(x), "duplo": false, "atraso": at, "calor": 0.1}))
		var cai := x.no_chao(p + fora * alt * 0.7)
		Malhas.poeira(x.mundo, cai, 2.6, x.pal, {"qtd": 7, "atraso": at + fica + 0.62, "cor": _po(x), "sobe": 1.2})
		x.depois(at + fica + 0.62, func() -> void:
			x.treme(cai, 0.3)
			x.som("pedra", cai, 3.0, randf_range(0.6, 0.75)))
	Malhas.pecas(x.mundo, lista, x.pal, _pedra({"calor": 0.3, "esfria": 0.9}))
	Malhas.poeira(x.mundo, c, 6.0, x.pal, {"qtd": 16, "cor": _po(x), "sobe": 1.0})
	x.treme(c, 0.9, 46.0)
	x.som("sentinela_sino", peito, 10.0, 0.82)
	x.voz("voz", 7.0, 0.78)
	x.depois(0.12, func() -> void: x.som("mg_muralha", c, 5.0, 0.7))


## Em fúria o sino do peito aberto não para de zumbir.
static func em_furia(x: Cena) -> void:
	var f := x.frente()
	var p := x.osso("peito").origin + f * 1.4
	Malhas.aneis(x.mundo, [{"pos": p, "eixo": f, "de": 0.6, "ate": 2.7, "vida": 0.6}, {"pos": p, "eixo": f, "de": 0.4, "ate": 2.0, "vida": 0.5, "atraso": 0.16}], x.pal, {"vel": 4.0, "cinta": 0.5, "corpo": 0.5, "cor": _po(x)})
	x.lascas(p, 0.6, x.pal, _pedra({"qtd": 2, "tam": 0.22, "vel": 2.0, "alto": 0.2}))
	x.po("peito", 0.35, {"cor": _po(x), "tam": 0.9, "qtd": 7, "vida": 0.9, "raio": 0.8, "cai": 3.5, "alfa": 0.4})


# ---------------------------------------------------------------- morte: a última badalada, e a estátua vira ruína

const MORRE := 92.0  # quadro em que ele já não se mexe

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	x.voz("voz", 4.0, 0.8)
	# ajoelha, tenta se erguer e cai de novo
	for q: Array in [[30.0, 0.5, 0.75], [70.0, 0.7, 0.6]]:
		x.depois(x.quadro(q[0]), func() -> void:
			var p := x.em_volta(0.0, 1.9)
			Malhas.lajes(x.mundo, p, 2.8, x.pal, _pedra({"ergue": 0.8, "inclina": 0.5, "vida": 2.0, "calor": 0.0}))
			Malhas.jato(x.mundo, p, 2.6, 2.0, x.pal, _pedra({"cor": _po(x), "duplo": false, "calor": 0.0}))
			Malhas.poeira(x.mundo, p, 3.2, x.pal, {"qtd": 11, "cor": _po(x)})
			x.treme(p, q[1])
			x.som("sentinela_laje", p, 6.0, q[2])
			x.som("pedra", p, 1.0, 0.6))
	# o sino toca sozinho pela última vez; é o som que o racha
	x.depois(x.quadro(MORRE), func() -> void:
		var f := x.frente()
		var peito := x.osso("peito").origin + f * 1.2
		var voltas: Array = []
		for i in 4:
			voltas.append({"pos": peito, "eixo": Vector3.UP, "de": 1.0, "ate": 7.0 + 1.5 * i, "vida": 1.1, "atraso": 0.2 * i})
		Malhas.aneis(x.mundo, voltas, x.pal, {"vel": 0.6, "cinta": 1.2, "corpo": 0.6, "cor": _po(x)})
		Malhas.friso(x.mundo, c, 11.0, x.pal, {"vel": 9.0, "dura": 2.2})
		C.luz(x.mundo, peito, x.pal["energia"], 3.0, 14.0, 0.8)
		x.treme(c, 0.35, 40.0)
		x.som("sentinela_sino", peito, 9.0, 0.72)
		x.som("mg_dobre", peito, 2.0, 0.7))
	x.pele_vai("apaga", 0.0, 1.0, 1.0, x.quadro(MORRE) + 0.4)
	x.quebra(x.quadro(MORRE) + 0.35, 2.2, {"de": Vector3(0, 7.5, 0) + x.frente() * 1.5, "corre": 13.0, "racha": 1.15, "acaso": 0.14, "vai": Vector3(1.3, 0.5, 1.5), "tomba": x.frente() * 0.42, "some": 5.2,
			"calor": 0.55, "esfria": 0.9, "cor": x.pal["energia"], "dentro": Color(0.24, 0.25, 0.23), "miolo": _pedra()})
	var cai := x.quadro(MORRE) + 0.35 + 1.5
	x.depois(cai, func() -> void:
		var p := x.em_volta(0.0, 3.4)
		Malhas.poeira(x.mundo, p, 5.0, x.pal, {"qtd": 12, "tam": 5.4, "dura": 3.0, "sobe": 4.0, "anda": 3.0, "de": 3.0, "alfa": 0.7, "calor": 0.0, "cor": _po(x)})
		x.voz("morte", 9.0)
		x.som("estrondo", p, 1.0, 0.7)
		x.treme(p, 0.8, 46.0))
	x.depois(cai + 0.4, func() -> void:
		var p := x.em_volta(0.0, 4.0)
		Malhas.poeira(x.mundo, p, 6.0, x.pal, {"qtd": 20, "tam": 4.4, "dura": 2.2, "sobe": 0.7, "anda": 6.0, "de": 5.5, "alfa": 0.6, "calor": 0.0, "cor": _po(x)})
		x.som("pedra", p, 3.0, 0.55)
		x.treme(p, 0.4, 40.0))
	# o sino de bronze cai do peito, bate duas vezes e para
	x.depois(x.quadro(MORRE) + 1.55, func() -> void:
		var f := x.frente()
		var peito := x.osso("peito").origin
		var p := x.no_chao(peito + f * 1.8)
		Malhas.pecas(x.mundo, [{"malha": "sino", "pos": p, "acima": peito.y - p.y - 1.0, "esc": Vector3(2.6, 3.0, 2.6), "vem": Vector3.ZERO, "fica": 0.05, "fim": "solta", "vel": f * 4.2 + Vector3.UP * 2.0}], x.pal,
				{"materia": "bronze", "calor": 0.5, "esfria": 1.5})
		for q: Array in [[0.85, 6.0, 0.72], [1.35, 0.0, 0.76], [1.65, -6.0, 0.78]]:
			x.depois(q[0], func() -> void: x.som("sino", p + f * 4.0, q[1], q[2])))
	C.depois(x.mundo, x.quadro(MORRE) + 8.4, x.chefe.queue_free)
