## Arauto de Ferrugem: sucata que canta. O som dele se vê: o pó do chão dança e para em desenhos, o beiço do sino salta e roda
## como moeda, chapas de ferro velho se arrancam da terra. Nada de rocha quente (é do Eco) nem de cantaria (é da Sentinela).
## (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"volteio": [1.0, 0.0], "pisao": [1.08, 0.0, 0.6], "dobre": [0.9, 0.0, 1.0], "pregao": [0.0, 0.0], "toll": [0.0, 0.0], "sinos": [0.95, 0.0, 1.0], "furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["arauto_martelo", -21.0, 1.2, 0.98, 0.28]

const DANCA := 11     # desenhos do aviso (scripts/vfx/aviso.gdshader)
const ELOS := 12
const CHAPA := 13


static func prepara(x: Cena) -> void:
	match x.golpe:
		"malho":
			x.avisos({"desenho": DANCA})
			_rasto_do_sino(x)
		"volteio":
			x.avisos({"desenho": ELOS, "varre": -1.0})
			_solta_a_corrente(x)
		"pisao":
			x.avisos({"desenho": CHAPA})
			_treme_a_sucata(x)
		"dobre":
			# as três rodas nascem do mesmo lugar: um aviso só, e cada toque se vê chegar
			var so: Array = x.zonas
			x.zonas = [so[0]]
			x.avisos({"desenho": DANCA})
			x.zonas = so
		"pregao":
			x.avisos({"desenho": DANCA})
			_enche_o_sino(x)
		"toll":
			pass
		"sinos":
			x.avisos({"desenho": DANCA})
			_ergue_o_sino(x)
		"furia":
			x.depois(x.quadro(22), func() -> void: _choque(x, 0.55))
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"malho":
			_malho(x)
		"volteio":
			_volteio(x)
		"pisao":
			_pisao(x)
		"dobre":
			_dobre(x)
		"pregao":
			_pregao(x)
		"toll":
			_toll(x)
		"sinos":
			_sinos(x)
		"furia":
			_furia(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal, _ferro())


## Ferro enferrujado, fosco: o corpo das chapas e dos cacos.
static func _ferro(op: Dictionary = {}) -> Dictionary:
	return Malhas._com({"materia": "pedra", "cor_a": Color(0.12, 0.085, 0.065), "cor_b": Color(0.5, 0.37, 0.26)}, op)


## Bronze velho do sino dele, mais escuro que o da Sentinela.
static func _bronze(op: Dictionary = {}) -> Dictionary:
	return Malhas._com({"materia": "bronze", "cor_a": Color(0.14, 0.09, 0.055), "cor_b": Color(0.47, 0.33, 0.2), "azinhavre": 0.22}, op)


## Pó de ferrugem.
static func _po(x: Cena, claro: float = 0.0) -> Color:
	return Color(0.46, 0.33, 0.2).lerp(x.pal["fumaca"], 0.35).lerp(Color(0.82, 0.73, 0.55), claro)


static func _de_frente(f: Vector3) -> float:
	return atan2(f.x, f.z)


## Lugar e eixo da boca do sino, agora: o osso "sino" é o gargalo e o +y dele vai do cabo para a boca.
static func _boca(x: Cena) -> Array:
	var s := x.osso("sino")
	var eixo := s.basis.y.normalized()
	return [s.origin + eixo * 2.2, eixo]


# ---------------------------------------------------------------- malho: o beiço do sino se solta

static func _rasto_do_sino(x: Cena) -> void:
	x.depois(maxf(0.0, x.tempo - 0.2), func() -> void:
		x.po("sino", 0.24, {"cor": _po(x), "tam": 1.5, "qtd": 18, "vida": 0.5, "raio": 1.0}))


static func _malho(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var r := x.raio()
	Malhas.aro(x.mundo, p, r * 1.25, x.pal, _bronze({"de": r * 0.45, "grosso": 0.62, "abre": 0.32, "pula": 1.3, "inclina": 0.6, "voltas": 1.5, "quebra": 0.78, "vida": 2.1, "calor": 0.6}))
	Malhas.vibra(x.mundo, p, r * 1.9, x.pal, {"figura": 0.0, "passo": 0.3, "dura": 1.3, "vel": 22.0})
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 2.0, "dura": 0.26, "brilho": 0.45, "escurece": 0.8})
	Malhas.jato(x.mundo, p, r * 1.05, 2.4, x.pal, _ferro({"cor": _po(x), "calor": 0.06, "duplo": false}))
	x.lascas(p, r * 0.6, x.pal, _ferro({"qtd": 20, "tam": 0.24, "alto": 1.5, "dir": f * 0.25}))
	Malhas.faiscas(x.mundo, p + Vector3(0, 0.3, 0), r, x.pal, {"qtd": 16, "vel": 11.0})
	Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 12, "cor": _po(x, 0.2), "atraso": 0.04})
	x.treme(p, 0.55)
	x.som("arauto_martelo", p, 7.0, 0.86)
	x.som("arauto_sino", p, 6.0)
	x.depois(0.78 / 1.0, func() -> void:
		x.som("pedra", p, -1.0, 1.7)
		x.treme(p, 0.12, 16.0))


# ---------------------------------------------------------------- volteio: a pincelada atrás do sino

static func _solta_a_corrente(x: Cena) -> void:
	# o sino sai do cabo e a corrente corre: ferro raspando e faísca no chão atrás dele
	x.depois(x.quadro(12.0), func() -> void: x.som("mg_afundar", x.osso("sino").origin, -4.0, 1.5))
	for k in 3:
		x.depois(maxf(0.0, x.tempo - 0.2 + 0.05 * k), func() -> void:
			var p := x.no_chao(x.osso("sino").origin)
			Malhas.faiscas(x.mundo, p, 0.8, x.pal, {"qtd": 8, "vel": 9.0})
			Malhas.poeira(x.mundo, p, 1.0, x.pal, {"qtd": 5, "cor": _po(x), "dura": 0.6}))
	# a volta começa antes da pancada (o meio do cone é o quadro da batida): 27 graus por quadro
	var quadros := 3.6
	x.depois(maxf(0.0, x.tempo - quadros / 30.0 / x.ritmo), func() -> void:
		var z: PackedFloat32Array = x.zonas[0]
		var c := x.no_chao(Golpes.centro(z))
		Malhas.crescente(x.mundo, c, Golpes.rumo(z), z[Golpes.A], 1.62, -1.35, x.pal, {"dentro": 4.2, "alto": Vector2(1.9, 0.75), "curva": 0.5,
				"dura": 6.8 / 30.0 / x.ritmo, "vida": 0.5, "cor": _po(x)}))


static func _volteio(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var c := Golpes.centro(z)
	var f := x.rumo()
	var ang := z[Golpes.B]
	x.treme(c + f * 5.0, 0.4)
	x.som("colosso_vento", c + f * 5.0, 7.0, 1.1)
	x.som("arauto_sino", c + f * 5.0, -2.0, 1.25)
	# o que o sino arrasta: terra e ferrugem jogadas para a esquerda dele, em três lugares da volta
	for i in 4:
		var a := lerpf(ang * 0.75, -ang * 0.75, i / 3.0)
		var d := f.rotated(Vector3.UP, -a)
		var tang := f.rotated(Vector3.UP, -a + PI * 0.5)
		var q := x.no_chao(c + d * z[Golpes.A] * 0.84)
		var t := 0.045 * i
		Malhas.jato(x.mundo, q, 1.25, 1.3, x.pal, _ferro({"cor": _po(x, 0.15), "duplo": false, "pende": tang * 1.5, "atraso": t, "calor": 0.1}))
		Malhas.poeira(x.mundo, q, 1.9, x.pal, {"qtd": 7, "cor": _po(x, 0.25), "rumo": tang, "arco": 0.9, "anda": 3.4, "atraso": t, "alfa": 0.8, "dura": 1.1})
	x.lascas(x.no_chao(c + f * 6.0), 1.6, x.pal, _ferro({"qtd": 16, "tam": 0.2, "dir": f.rotated(Vector3.UP, PI * 0.5) * 0.9}))


# ---------------------------------------------------------------- pisão: a sucata enterrada se arranca

static func _treme_a_sucata(x: Cena) -> void:
	x.depois(maxf(0.0, x.tempo - 0.2), func() -> void:
		x.po(x.de_lado("pe"), 0.24, {"cor": _po(x), "tam": 1.4, "qtd": 14, "vida": 0.5, "raio": 0.8}))


static func _pisao(x: Cena) -> void:
	var p := x.ponto()
	var f := x.rumo()
	var r := x.raio()
	var lista: Array = []
	# duas voltas de chapas: a de dentro mais em pé, a de fora mais deitada; cada uma cai para fora na sua vez
	for volta in 2:
		var n: int = [5, 8][volta]
		for i in n:
			var a := _de_frente(f) + TAU * (i + 0.5 * volta + randf_range(-0.12, 0.12)) / n
			var d := Vector3(sin(a), 0, cos(a))
			var h: float = [3.3, 2.5][volta] * randf_range(0.85, 1.15)
			lista.append({"malha": "chapa", "pos": p + d * r * [0.5, 0.8][volta], "acima": -0.4, "esc": Vector3(randf_range(1.8, 2.3), h, 2.0), "giro": a,
					"pende": d * [0.35, 0.75][volta] + Vector3(randf_range(-0.12, 0.12), 0, randf_range(-0.12, 0.12)), "atraso": 0.035 * volta + randf_range(0.0, 0.03), "entra": 0.12,
					"fica": 0.26 + 0.05 * i + 0.1 * volta, "fim": "tomba", "rumo": d, "cai": 0.24})
	Malhas.pecas(x.mundo, lista, x.pal, _ferro({"calor": 0.35, "esfria": 0.45}))
	Malhas.jato(x.mundo, p, r * 0.95, 2.0, x.pal, _ferro({"cor": _po(x), "duplo": false, "calor": 0.15}))
	x.lascas(p, r * 0.5, x.pal, _ferro({"qtd": 14, "tam": 0.2, "alto": 1.3}))
	Malhas.faiscas(x.mundo, p + Vector3(0, 0.4, 0), r, x.pal, {"qtd": 14, "vel": 10.0})
	Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 12, "cor": _po(x, 0.15), "atraso": 0.03})
	x.treme(p, 0.6)
	x.som("arauto_martelo", p, 7.0)
	x.som("portao_golpe", p, 2.0, 0.8)
	for i in 3:
		x.depois(0.62 + 0.13 * i, func() -> void:
			var q := x.no_chao(p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * r * 0.8)
			Malhas.poeira(x.mundo, q, 1.3, x.pal, {"qtd": 5, "cor": _po(x, 0.2), "dura": 0.7})
			x.som("portao_golpe", q, -5.0, 1.35 + 0.18 * i))


# ---------------------------------------------------------------- dobre: cada toque redesenha o chão

static func _dobre(x: Cena) -> void:
	for i in x.zonas.size():
		x.depois(x.atraso(i), func() -> void: _um_toque(x, i))


static func _um_toque(x: Cena, i: int) -> void:
	if not is_instance_valid(x.chefe) or x.chefe.health <= 0.0:
		return
	var z: PackedFloat32Array = x.zonas[i]
	var c := x.no_chao(Golpes.centro(z))
	var vel := z[Golpes.VEL]
	var boca := _boca(x)
	# a frente rente ao chão: pó, sem parede (quem rola passa)
	Malhas.onda(x.mundo, c, Vector3.RIGHT, z[Golpes.B], z[Golpes.A], PI, x.pal, {"vel": vel, "altura": 1.15, "rabo": 2.2, "corpo": 0.8, "fio": 0.75, "tomba": 0.75, "cor": _po(x, 0.35)})
	Malhas.vibra(x.mundo, c, z[Golpes.A], x.pal, {"vel": vel, "figura": [4.0, 5.0, 7.0][i], "dura": 1.05, "linha": 0.32, "corpo": 0.95})
	Malhas.aneis(x.mundo, [{"pos": boca[0], "eixo": boca[1], "de": 1.2, "ate": 4.2, "vida": 0.55}, {"pos": boca[0], "eixo": boca[1], "de": 0.8, "ate": 2.8, "vida": 0.5, "atraso": 0.09}], x.pal, {"vel": 5.0, "cinta": 1.0, "cor": _po(x, 0.45)})
	x.treme(c, 0.34, 34.0)
	x.som("mg_dobre", boca[0], 4.0, [0.72, 0.8, 0.9][i])
	x.som("arauto_sino", boca[0], 4.0, [0.8, 0.9, 1.0][i])


# ---------------------------------------------------------------- pregão: o som corre reto

static func _enche_o_sino(x: Cena) -> void:
	# o ar entra pela boca do sino: o pó da frente é puxado para ele
	var no := x.nas_maos("sino", "", 0.0)
	x.preparo.tree_exiting.connect(no.queue_free)
	x.depois(maxf(0.0, x.tempo - 0.5), func() -> void:
		var boca := _boca(x)
		Malhas.aneis(x.mundo, [{"pos": boca[0] + boca[1] * 3.0, "eixo": -boca[1], "de": 2.6, "ate": 0.7, "vida": 0.42}, {"pos": boca[0] + boca[1] * 3.0, "eixo": -boca[1], "de": 2.2, "ate": 0.6, "vida": 0.36, "atraso": 0.12}], x.pal, {"vel": 6.5, "cinta": 0.7, "corpo": 0.5, "cor": _po(x, 0.4)})
		x.som("mg_tear", boca[0], -2.0, 0.6))


static func _pregao(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var c := x.no_chao(Golpes.centro(z))
	var f := Golpes.rumo(z)
	var direita := Vector3(-f.z, 0, f.x)
	var comp := z[Golpes.A]
	var vel := z[Golpes.VEL]
	var boca := _boca(x)
	Malhas.vibra(x.mundo, c, comp, x.pal, {"faixa": Vector2(z[Golpes.B], z[Golpes.CC]) * 1.15, "rumo": f, "vel": vel, "figura": 1.0, "passo": 0.28, "dura": 1.3, "linha": 0.16})
	# os anéis saem da boca do sino e descem até o fim da faixa
	var alvo := c + f * comp * 0.72 + Vector3(0, 1.0, 0)
	var rumo := (alvo - (boca[0] as Vector3))
	var lista: Array = []
	for i in 5:
		lista.append({"pos": boca[0], "eixo": rumo, "de": 0.9, "ate": 2.5 + 0.12 * i, "vida": rumo.length() / vel, "atraso": 0.085 * i})
	Malhas.aneis(x.mundo, lista, x.pal, {"vel": vel, "cinta": 1.25, "corpo": 0.85, "cor": _po(x, 0.5)})
	for i in 5:
		var k := (i + 0.6) / 5.0
		var meia := lerpf(z[Golpes.B], z[Golpes.CC], k)
		var t := comp * k / vel
		for lado: float in [-1.0, 1.0]:
			var q := x.no_chao(c + f * comp * k + direita * lado * meia)
			Malhas.jato(x.mundo, q, 0.75 + 0.35 * k, 0.8 + 0.5 * k, x.pal, _ferro({"cor": _po(x, 0.3), "duplo": false, "pende": (direita * lado * 0.8 + f) * 0.8, "atraso": t, "calor": 0.0}))
		Malhas.poeira(x.mundo, x.no_chao(c + f * comp * k), meia, x.pal, {"qtd": 4, "cor": _po(x, 0.35), "rumo": f, "arco": 1.2, "atraso": t + 0.03, "anda": 2.0})
	x.treme(c + f * 6.0, 0.45)
	x.som("arauto_sino", boca[0], 7.0, 0.72)
	x.som("mg_badalada", boca[0], 3.0, 0.5)


# ---------------------------------------------------------------- toll: o sino rachado, fora do compasso

static func _toll(x: Cena) -> void:
	if not is_instance_valid(x.chefe):
		return
	var c := x.no_chao(x.onde())
	var boca := _boca(x)
	Malhas.vibra(x.mundo, c, 11.0, x.pal, {"vel": 17.0, "figura": 5.0, "dura": 1.5, "torto": 1.0, "escala": 9.0, "linha": 0.26})
	var lista: Array = []
	for i in 7:
		var a := TAU * i * 0.39
		var fora := Vector3(cos(a), 0, sin(a))
		lista.append({"pos": (boca[0] as Vector3) + fora * 0.9 + Vector3(0, randf_range(-1.2, 0.6), 0), "eixo": Vector3.UP + fora * randf_range(0.25, 0.7), "de": 0.8, "ate": 5.0 + 1.1 * (i % 3), "vida": 0.95,
				"atraso": [0.0, 0.07, 0.24, 0.29, 0.5, 0.62, 0.68][i]})
	Malhas.aneis(x.mundo, lista, x.pal, {"torto": 1.0, "cinta": 1.2, "corpo": 0.75, "vel": -1.6, "cor": _po(x, 0.4)})
	x.treme(c, 0.3, 26.0)
	x.som("sino", boca[0], 6.0, 0.34)
	x.depois(0.27, func() -> void: x.som("sino", boca[0], 3.0, 0.41))
	x.depois(0.55, func() -> void: x.som("sino", boca[0], 1.0, 0.3))


# ---------------------------------------------------------------- sinos: um para cada um

static func _ergue_o_sino(x: Cena) -> void:
	x.depois(x.quadro(24.0), func() -> void:
		var boca := _boca(x)
		Malhas.aneis(x.mundo, [{"pos": boca[0], "eixo": Vector3.UP, "de": 0.7, "ate": 3.2, "vida": 0.6}], x.pal, {"vel": 7.0, "cinta": 0.8, "cor": _po(x, 0.45)})
		x.som("sino", boca[0], 2.0, 0.6))


static func _sinos(x: Cena) -> void:
	for i in x.zonas.size():
		var p := x.ponto(i)
		var r := x.raio(i)
		var cai := x.atraso(i)
		var alto := r * 1.45
		var toca := 0.42      # s que ele fica em pé, tocando, antes de rachar
		Malhas.pecas(x.mundo, [{"malha": "sino", "pos": p, "acima": -0.05, "esc": Vector3(r * 1.65, alto, r * 1.65), "giro": randf() * TAU, "pende": Vector3(randf_range(-0.09, 0.09), 0, randf_range(-0.09, 0.09)), "vem": Vector3(randf_range(-1.5, 1.5), 19.0, randf_range(-1.5, 1.5)),
				"queda": true, "atraso": maxf(0.0, cai - 0.62), "entra": minf(0.62, cai), "fica": toca, "balanca": Vector3(0.12, 0, 0.05), "fim": "some", "cai": 0.03}], x.pal, _bronze({"calor": 0.0}))
		x.depois(cai, func() -> void:
			Malhas.vibra(x.mundo, p, r * 1.7, x.pal, {"figura": 0.0, "passo": 0.21, "dura": 1.0, "vel": 15.0})
			Malhas.jato(x.mundo, p, r * 0.95, 1.7, x.pal, _ferro({"cor": _po(x), "duplo": false, "calor": 0.15}))
			Malhas.aneis(x.mundo, [{"pos": p + Vector3(0, 0.5, 0), "de": r * 0.6, "ate": r * 1.7, "vida": 0.42}, {"pos": p + Vector3(0, alto * 0.5, 0), "de": r * 0.45, "ate": r * 1.2, "vida": 0.42, "atraso": 0.07}], x.pal, {"cinta": 0.75, "cor": _po(x, 0.5)})
			Malhas.poeira(x.mundo, p, r, x.pal, {"qtd": 10, "cor": _po(x, 0.2)})
			x.treme(p, 0.4, 22.0)
			x.som("impacto_pesado", p, 1.0, 1.0)
			x.som("arauto_sino", p, 4.0, 1.15 + 0.09 * (i % 3)))
		x.depois(cai + toca, func() -> void:
			Malhas.aro(x.mundo, p, r * 0.95, x.pal, _bronze({"de": r * 0.66, "grosso": 0.3, "abre": 0.12, "pula": 0.7, "inclina": 0.4, "voltas": 2.0, "quebra": 0.34, "vida": 1.5}))
			# o corpo do sino abre em cacos: um andar de baixo, largo, e um de cima
			var cacos: Array = []
			for k in 11:
				var a := TAU * (k * 0.382 + randf_range(-0.05, 0.05))
				var d := Vector3(cos(a), 0, sin(a))
				var em_cima := k % 3 == 2
				var tam := randf_range(0.75, 1.15) * r * (0.42 if em_cima else 0.55)
				cacos.append({"malha": "caco_%d" % (k % 3), "pos": p + d * r * (0.28 if em_cima else 0.5), "acima": alto * (0.55 if em_cima else 0.12), "esc": Vector3(tam, tam * 1.25, tam * 0.7), "giro": _de_frente(d), "pende": d * -0.25,
						"entra": 0.01, "vem": Vector3.ZERO, "fica": 0.0, "fim": "solta", "vel": d * randf_range(2.5, 5.0) + Vector3(0, randf_range(2.0, 5.5), 0)})
			Malhas.pecas(x.mundo, cacos, x.pal, _bronze({"calor": 0.0}))
			Malhas.poeira(x.mundo, p, r * 0.7, x.pal, {"qtd": 7, "cor": _po(x, 0.1)})
			x.som("pedra", p, 1.0, 1.6))


# ---------------------------------------------------------------- fúria: o sino da mão contra o do peito, até soltar lasca

## Onde um sino encontra o outro.
static func _encontro(x: Cena) -> Vector3:
	return (_boca(x)[0] as Vector3).lerp(x.osso("peito").origin, 0.6)


static func _choque(x: Cena, forca: float) -> void:
	var p := _encontro(x)
	var f := x.frente()
	Malhas.faiscas(x.mundo, p, 1.4, x.pal, {"qtd": int(36 * forca), "vel": 13.0, "dir": f * 0.7})
	x.lascas(p, 1.0, x.pal, _ferro({"qtd": int(16 * forca), "tam": 0.26, "vel": 7.0, "dir": f, "alto": 0.6}))
	var voltas: Array = []
	for i in 3:
		voltas.append({"pos": p, "eixo": (f + Vector3(randf_range(-0.5, 0.5), 0.5 * i, randf_range(-0.5, 0.5))), "de": 0.8, "ate": (4.0 + 1.6 * i) * (0.6 + 0.6 * forca), "vida": 0.5, "atraso": 0.09 * i})
	Malhas.aneis(x.mundo, voltas, x.pal, {"vel": 6.0, "torto": 1.0, "cinta": 1.2, "cor": _po(x, 0.4)})
	C.luz(x.mundo, p + f, x.pal["energia"], 5.0 * forca, 12.0, 0.22)
	x.po("peito", 0.4, {"cor": _po(x), "tam": 1.5, "qtd": 18, "vida": 0.8, "raio": 1.4, "cai": 1.5})
	x.treme(p, 0.5 * forca, 44.0)
	# dois sinos rachados que não combinam: um quarto de tom de diferença
	x.som("arauto_sino", p, 8.0 * forca, 0.86)
	x.som("sino_gongo", p, 6.0 * forca, 0.92)


static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	_choque(x, 1.0)
	Malhas.friso(x.mundo, c, 12.5, x.pal, {"vel": 20.0, "dura": 1.6, "torto": 1.0})
	Malhas.vibra(x.mundo, c, 13.0, x.pal, {"figura": 9.0, "passo": 0.36, "dura": 1.7, "vel": 20.0, "torto": 1.0})
	Malhas.poeira(x.mundo, c, 7.0, x.pal, {"qtd": 20, "tam": 3.8, "dura": 1.7, "sobe": 1.6, "anda": 6.0, "de": 3.0, "cor": _po(x), "alfa": 0.55})
	# as chapas soltas saltam do corpo e ficam cravadas em volta
	var lista: Array = []
	var peito := x.osso("peito").origin
	for i in (18 if not C.baixa() else 10):
		var a := TAU * i * 0.382
		var d := x.em_volta(a, 1.0) - x.em_volta(a, 0.0)
		d.y = 0.0
		d = d.normalized()
		var tam := randf_range(0.9, 1.8)
		lista.append({"malha": "chapa", "pos": x.no_chao(peito + d * 1.8), "acima": peito.y - c.y + randf_range(-3.0, 1.6), "esc": Vector3(tam, tam * randf_range(1.0, 1.5), tam), "giro": _de_frente(d), "pende": d * randf_range(-0.2, 0.6),
				"vem": Vector3.ZERO, "entra": 0.02, "fica": 0.0, "fim": "solta", "vel": d * randf_range(6.0, 11.0) + Vector3.UP * randf_range(2.0, 7.0)})
	Malhas.pecas(x.mundo, lista, x.pal, _ferro({"calor": 0.35, "esfria": 1.2}))
	for i in 5:
		x.depois(0.75 + 0.13 * i, func() -> void: x.som("pedra", x.em_volta(randf() * TAU, 6.0), -1.0, randf_range(1.5, 2.0)))
	x.treme(c, 0.8, 46.0)
	x.voz("furia", 7.0)
	x.som("mg_dobre", peito, 0.0, 0.8)
	x.som("arauto_martelo", peito, 3.0, 0.8)


## Em fúria a armadura se arrebenta andando: as juntas raspam e cospem faísca, e a ferrugem escorre.
static func em_furia(x: Cena) -> void:
	var onde: String = ["peito", "braco_d_b", "braco_e_b", "braco_d_a", "braco_e_a"].pick_random()
	var p := x.na_pele(onde, 1.3)
	x.po(onde, 0.8, {"cor": _po(x).darkened(0.12), "tam": 2.2, "qtd": 24, "vida": 1.1, "raio": 1.7, "casca": true, "cai": 5.0, "alfa": 0.5})
	x.lascas(p, 1.2, x.pal, _ferro({"qtd": 7, "tam": 0.42, "vel": 3.5, "alto": 0.3}))
	Malhas.faiscas(x.mundo, p, 1.2, x.pal, {"qtd": 22, "vel": 6.5, "alto": 0.5, "largo": 0.09, "vida": 0.75, "gravidade": 16.0, "raio": 0.2})
	Malhas.clarao(x.mundo, p, 1.6, x.pal, {"dura": 0.16, "luz": 1.5, "brilho": 0.5})


# ---------------------------------------------------------------- afinado: o sino dele volta a soar certo

## Os jogadores afinaram o sino: enquanto ele está vulnerável (6 s), o som sai redondo e claro, as letras acendem inteiras
## no chão e a ferrugem se solta do bronze.
static func acontece(x: Cena) -> void:
	var ouro := C.paleta(Color(1.0, 0.76, 0.38))
	for i in 4:
		x.depois(1.45 * i, func() -> void:
			if not is_instance_valid(x.chefe) or x.chefe.is_queued_for_deletion():
				return
			var c := x.no_chao(x.onde())
			var boca := _boca(x)
			var forca: float = [1.0, 0.7, 0.55, 0.45][i]
			var lista: Array = []
			for k in 3:
				lista.append({"pos": boca[0], "eixo": boca[1], "de": 1.0, "ate": lerpf(2.5, 5.5, forca) - 0.6 * k, "vida": 0.75, "atraso": 0.13 * k})
			Malhas.aneis(x.mundo, lista, ouro, {"vel": 2.4, "cinta": 0.75, "corpo": 0.35 + 0.35 * forca, "cor": _po(x, 0.9)})
			Malhas.friso(x.mundo, c, 6.0 + 5.0 * forca, ouro, {"vel": 13.0, "dura": 1.3, "brilho": 0.5 + 0.4 * forca})
			x.lascas(boca[0], 1.6, x.pal, _ferro({"qtd": int(16 * forca), "tam": 0.34, "vel": 3.5, "alto": 0.3}))
			if i == 0:
				Malhas.clarao(x.mundo, c, 6.0, ouro, {"luz": 3.0, "dura": 0.7, "brilho": 0.5})
				x.treme(c, 0.3, 34.0)
			x.som("sino", boca[0], 6.0 * forca, 1.0)
			x.som("sino_gongo", boca[0], 3.0 * forca, 1.0))


# ---------------------------------------------------------------- morte: a ferrugem toma tudo e a armadura vazia cai aos pedaços

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	x.voz("voz", 5.0, 0.85)
	x.som("mg_dobre", c + Vector3(0, 6, 0), 0.0, 0.62)
	x.depois(x.quadro(42), func() -> void:
		var p := x.em_volta(0.0, 1.4)
		Malhas.poeira(x.mundo, p, 3.4, x.pal, {"qtd": 14, "cor": _po(x), "sobe": 1.0})
		x.lascas(p, 2.2, x.pal, _ferro({"qtd": 12, "tam": 0.3}))
		x.treme(p, 0.45)
		x.som("arauto_martelo", p, 6.0, 0.9)
		x.som("pedra", p, 1.0, 1.4))
	# o sino da mão bate no chão: o último toque, desafinado
	x.depois(x.quadro(62), func() -> void:
		var p := x.no_chao(_boca(x)[0])
		Malhas.vibra(x.mundo, p, 7.0, x.pal, {"figura": 4.0, "dura": 2.1, "vel": 12.0, "torto": 0.4, "linha": 0.22})
		Malhas.poeira(x.mundo, p, 2.2, x.pal, {"qtd": 9, "cor": _po(x)})
		x.treme(p, 0.3)
		x.som("arauto_sino", p, 8.0, 0.66)
		x.som("mg_badalada", p, 0.0, 0.64))
	x.pele("toma_cor", Color(0.6, 0.33, 0.15))
	x.pele("toma_cor2", Color(0.17, 0.08, 0.045))
	x.pele("toma_alto", 8.0)
	x.pele_vai("toma", 0.0, 1.0, 1.4, x.quadro(46))
	x.pele_vai("apaga", 0.0, 1.0, 0.9, x.quadro(60))
	var t0 := x.quadro(80)
	x.quebra(t0, 1.75, {"de": Vector3(0, 9.5, 0), "corre": 4.4, "racha": 0.3, "acaso": 0.4, "vai": Vector3(1.2, 0.4, 1.7), "some": 4.6, "grosso": 0.07, "calor": 0.0, "dentro": Color(0.25, 0.14, 0.085) if not ":" in x.kind_fx else Color(x.pal["borda"]).darkened(0.4)})
	# entre os pedaços do corpo, chapas inteiras que escorregam dele (na variante, na cor do elemento)
	var chapa := {"cor_a": Color(0.17, 0.08, 0.045), "cor_b": Color(0.6, 0.33, 0.15)}
	if ":" in x.kind_fx:
		chapa = {"cor_a": Color(x.pal["borda"]).darkened(0.6), "cor_b": Color(x.pal["energia"]).lerp(Color(0.3, 0.3, 0.32), 0.5).darkened(0.35)}
	x.depois(t0 + 0.4, func() -> void:
		x.voz("morte", 7.0)
		var lista: Array = []
		for i in (14 if not C.baixa() else 8):
			var a := TAU * i * 0.382
			var d := (x.em_volta(a, 1.0) - x.em_volta(a, 0.0)).normalized()
			var tam := randf_range(0.9, 1.5)
			lista.append({"malha": "chapa", "pos": x.no_chao(c + d * 1.5), "acima": lerpf(6.0, 1.5, i / 14.0), "esc": Vector3(tam, tam * randf_range(1.0, 1.5), tam), "giro": _de_frente(d), "pende": d * 0.5, "atraso": 0.11 * i,
					"vem": Vector3.ZERO, "entra": 0.02, "fica": 0.0, "fim": "solta", "vel": d * randf_range(1.5, 3.2) + Vector3.UP * 0.8})
		Malhas.pecas(x.mundo, lista, x.pal, _ferro(chapa)))
	for i in 9:
		x.depois(t0 + 0.75 + 0.2 * i, func() -> void:
			var q := x.em_volta(randf() * TAU, randf_range(1.0, 2.8))
			Malhas.poeira(x.mundo, q, 1.6, x.pal, {"qtd": 4, "tam": 1.9, "cor": _po(x), "sobe": 1.2})
			if i % 2 == 0:
				x.lascas(q + Vector3(0, 1.0, 0), 0.8, x.pal, _ferro({"qtd": 4, "tam": 0.24}))
			x.som("pedra", q, 1.0, randf_range(1.35, 1.95))
			x.treme(q, 0.1, 24.0))
	# o beiço do sino sai rodando como moeda e para
	x.depois(t0 + 1.7, func() -> void:
		Malhas.poeira(x.mundo, c, 4.6, x.pal, {"qtd": 14, "tam": 4.2, "dura": 2.4, "sobe": 3.0, "anda": 3.0, "cor": _po(x), "alfa": 0.6})
		Malhas.aro(x.mundo, x.em_volta(0.35, 4.6), 2.6, x.pal, _bronze({"de": 1.5, "grosso": 0.6, "abre": 0.25, "pula": 1.4, "inclina": 0.9, "voltas": 2.2, "quebra": 3.0, "vida": 3.6, "calor": 0.0}))
		x.som("sino", c, 2.0, 0.6))
	for i in 5:
		x.depois(t0 + 2.2 + 0.28 * i - 0.022 * i * i, func() -> void: x.som("sino", x.em_volta(0.35, 4.6), -8.0 - 2.0 * i, 0.9 + 0.05 * i))
	C.depois(x.mundo, t0 + 7.2, x.chefe.queue_free)
