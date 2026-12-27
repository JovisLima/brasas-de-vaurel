## Mãe-Lodo: tudo nela é grosso, mole e demora a parar. O lodo sobe em coroa, corre em onda que dobra a crista, esguicha de
## baixo dos pés e fica no chão borbulhando; a brasa só aparece por dentro, nas dobras, e morre logo. Nada de poeira seca nem
## de rocha (são do Eco), nada que voe em linha reta. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"


static func prepara(x: Cena) -> void:
	match x.golpe:
		"tapa":
			x.avisos()
			_pinga(x, [x.de_lado("mao")], 0.34)
		"abraco":
			x.avisos()
			_pinga(x, ["mao_d", "mao_e"], 0.4)
			_junta_o_lodo(x)
		"barrigada":
			x.avisos()
			_salta(x)
		"cuspe":
			x.avisos()
			_enche_a_boca(x)
		"geiser":
			x.avisos()
			_ferve(x)
		"onda":
			x.avisos()
			_ergue_o_lodo(x)
		"dividir":
			_incha(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"tapa":
			_tapa(x)
		"abraco":
			_abraco(x)
		"barrigada":
			_barrigada(x)
		"cuspe":
			_cuspe(x)
		"geiser":
			_geiser(x)
		"onda":
			_onda(x)
		"dividir":
			_dividir(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)
	# as poças do golpe, no mesmo lugar e na mesma hora da lentidão (boss.ao_bater)
	for q in Golpes.pocas(Golpes.kit("mae_lodo").get(x.golpe, {}), x.zonas):
		Malhas.poca(x.mundo, x.no_chao(q["pos"]), q["raio"], x.pal, {"vida": q["vida"], "atraso": q["t"] + 0.05, "bolhas": 0.5})


## Névoa de lodo no ar: a cor do corpo dela, mais apagada.
static func _bruma(x: Cena) -> Color:
	return (x.pal["energia"] as Color).lerp(x.pal["fumaca"], 0.5).darkened(0.22)


static func _pingos(x: Cena, p: Vector3, raio: float, op: Dictionary = {}) -> void:
	Malhas.estilhacos(x.mundo, p, raio, x.pal, Malhas._com({"forma": "gota", "qtd": 16, "tam": 0.3, "vel": 6.5, "g_sobe": 20.0, "g_cai": 17.0, "vida": 1.3,
			"cor_a": (x.pal.get("materia_b", x.pal["energia"]) as Color).darkened(0.55)}, op))


## Lodo que escorre das mãos no fim do preparo.
static func _pinga(x: Cena, ossos: Array, antes: float) -> void:
	x.depois(maxf(0.0, x.tempo - antes), func() -> void:
		for o in ossos:
			x.po(o, antes, {"cor": _bruma(x), "tam": 0.9, "qtd": 14, "vida": 0.5, "raio": 0.7, "cai": 12.0, "alfa": 0.85}))


## Onde ela cospe: a cara fica à frente do osso da cabeça.
static func _boca(x: Cena) -> Vector3:
	var c := x.osso("cabeca")
	var cima := c.basis.y.normalized()
	var frente: Vector3 = -(x.chefe.visual as Node3D).global_transform.basis.z.normalized()
	frente = (frente - cima * frente.dot(cima)).normalized()
	return c.origin + cima * 0.4 + frente * 2.3


# ---------------------------------------------------------------- tapa: a coroa

static func _tapa(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	Malhas.coroa(x.mundo, p, r * 1.05, x.pal, {"alto": 3.1, "n": 14, "vida": 1.05})
	Malhas.coroa(x.mundo, p, r * 0.5, x.pal, {"atraso": 0.1, "alto": 2.1, "n": 7, "vida": 0.85, "curva": Vector2(0.1, 0.5), "sombra": false})
	_pingos(x, p, r * 0.8, {"qtd": 22, "alto": 1.35})
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.22, "escurece": 0.3})
	Malhas.poeira(x.mundo, p, r * 0.9, x.pal, {"qtd": 8, "cor": _bruma(x), "alfa": 0.45, "dura": 0.8})
	x.treme(p, 0.5)
	x.som("lodo", p, 5.0, 0.6)
	x.som("bruto", p, 3.0, 0.62)
	x.som("mg_respingo", p, 3.0, 0.7)


# ---------------------------------------------------------------- abraço: a parede empurrada

static func _junta_o_lodo(x: Cena) -> void:
	# as duas mãos vêm de fora para o meio, rente ao chão, e varrem o lodo na frente delas
	var quadros := 6.0
	x.depois(maxf(0.0, x.tempo - quadros / 30.0 / x.ritmo), func() -> void:
		var z: PackedFloat32Array = x.zonas[0]
		var c := x.no_chao(Golpes.centro(z))
		var cor := _bruma(x).darkened(0.15)
		for l in [1.0, -1.0]:
			Malhas.crescente(x.mundo, c, Golpes.rumo(z), 5.6, 1.75 * l, 0.12 * l, x.pal, {"dentro": 3.4, "alto": Vector2(1.0, 0.5), "curva": 0.6,
					"dura": quadros / 30.0 / x.ritmo, "vida": 0.4, "cor": cor}))


static func _abraco(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var c := x.no_chao(Golpes.centro(z))
	var f := x.rumo()
	Malhas.vagalhao(x.mundo, c, f, x.pal, {"arco": z[Golpes.B] * 1.12, "de": 3.0, "ate": z[Golpes.A] - 0.4, "vel": 0.0, "abre": 0.42, "alto": 3.6, "grosso": 0.75,
			"curva": Vector2(0.35, 1.9), "dedos": 0.4, "n": 9, "cauda": 0.7, "recua": 0.9, "sobe": 0.12, "cai": 0.42, "vida": 1.0})
	Malhas.clarao(x.mundo, c + f * 4.5, 2.6, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.2, "escurece": 0.3})
	for i in 3:
		var q := x.no_chao(c + f.rotated(Vector3.UP, 0.36 * (i - 1)) * 6.8)
		_pingos(x, q, 1.1, {"qtd": 9, "dir": f * 0.9, "atraso": 0.22 + 0.04 * i})
	Malhas.poeira(x.mundo, c + f * 4.0, 2.2, x.pal, {"qtd": 8, "cor": _bruma(x), "alfa": 0.45, "rumo": f, "arco": 0.7, "anda": 4.0, "dura": 0.9})
	x.treme(c + f * 4.5, 0.5)
	x.som("golpe", c + f * 4.0, 5.0, 0.5)
	x.som("mg_mare_lodo", c + f * 5.0, 2.0, 1.1)
	x.som("lodo", c + f * 4.0, 4.0, 0.7)


# ---------------------------------------------------------------- barrigada: o anel que abre e volta

static func _salta(x: Cena) -> void:
	x.depois(x.quadro(25.0), func() -> void:
		var p := x.no_chao(x.chefe.global_position)
		_pingos(x, p, 1.6, {"qtd": 10, "alto": 0.8})
		x.som("lodo", p, 0.0, 0.55))


static func _barrigada(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	var f := x.rumo()
	Malhas.vagalhao(x.mundo, p, f, x.pal, {"arco": PI, "de": 2.6, "ate": r - 0.5, "vel": 0.0, "abre": 0.6, "alto": 3.4, "grosso": 0.85, "curva": Vector2(0.4, 2.3), "dedos": 0.4, "n": 24,
			"cauda": 0.8, "sobe": 0.13, "cai": 0.5, "vida": 1.1, "calor": 0.7})
	Malhas.coroa(x.mundo, p, 4.6, x.pal, {"de": 3.0, "alto": 4.6, "n": 19, "grosso": 0.28, "vida": 1.15, "cai": 0.3, "curva": Vector2(0.35, 0.9)})
	# bateu na beira e volta, baixo, dobrando para dentro
	Malhas.vagalhao(x.mundo, p, f, x.pal, {"atraso": 0.85, "arco": PI, "de": r * 0.92, "ate": 3.2, "vel": 0.0, "abre": 0.9, "alto": 1.5, "grosso": 0.5, "curva": Vector2(-0.4, -1.9), "dedos": 0.25, "n": 18,
			"cauda": -0.6, "sobe": 0.3, "cai": 0.45, "vida": 1.0, "calor": 0.0, "sombra": false})
	_pingos(x, p, r * 0.7, {"qtd": 34, "tam": 0.27, "alto": 1.5})
	Malhas.clarao(x.mundo, p, r * 0.8, x.pal, {"luz": 2.0, "dura": 0.3, "brilho": 0.25, "escurece": 0.3})
	Malhas.poeira(x.mundo, p, r * 0.8, x.pal, {"qtd": 14, "cor": _bruma(x), "alfa": 0.5, "dura": 1.1})
	x.treme(p, 0.95)
	x.som("impacto_pesado", p, 5.0, 0.6)
	x.som("mg_mare_lodo", p, 4.0, 0.75)
	x.som("lodo", p, 6.0, 0.45)
	x.depois(0.3, func() -> void:  # a barriga quica
		x.treme(p, 0.3)
		x.som("lodo", p, 2.0, 0.7))
	x.depois(0.95, func() -> void: x.som("mg_respingo", p, 1.0, 0.6))


# ---------------------------------------------------------------- cuspe: três bolas em arco

static func _enche_a_boca(x: Cena) -> void:
	x.depois(x.quadro(11.0), func() -> void:
		var no := x.nas_maos("cabeca", "", 0.0)
		no.global_position = _boca(x)
		var falta := x.tempo - x.quadro(11.0)
		var b := Malhas.bolha(no, _boca(x), 1.15, x.pal, {"sobe": falta * 0.95, "estoura": falta + 1.0, "treme": 0.1, "calor": 0.9, "pingos": false})
		x.guarda("bochecha", no)
		# acompanha a boca, e não o osso
		var tw := no.create_tween()
		tw.tween_method(func(_k: float) -> void:
			if is_instance_valid(b) and is_instance_valid(x.chefe):
				b.global_position = _boca(x), 0.0, 1.0, falta + 0.9)
		x.som("mg_afundar", _boca(x), -2.0, 1.4))


static func _cuspe(x: Cena) -> void:
	var g := x.guardado("bochecha")
	if g != null:
		g.queue_free()
	for i in x.zonas.size():
		var sai := [0.0, 10.0, 20.0][mini(i, 2)] / 30.0 / x.ritmo as float
		x.depois(sai, func() -> void: _uma_bola(x, i, x.atraso(i) - sai))


static func _uma_bola(x: Cena, i: int, voo: float) -> void:
	if not is_instance_valid(x.chefe) or x.chefe.health <= 0.0:
		return
	var de := _boca(x)
	var p := x.ponto(i)
	var r := x.raio(i)
	Malhas.bola(x.mundo, de, p + Vector3(0, 0.4, 0), voo, x.pal, {"raio": 0.95, "arco": 3.4})
	_pingos(x, de, 0.6, {"qtd": 7, "dir": (p - de).normalized() * 0.8, "tam": 0.17, "alto": 0.4})
	x.som("lodo", de, 2.0, 0.85 + 0.08 * i)
	Malhas.coroa(x.mundo, p, r * 0.95, x.pal, {"atraso": voo, "alto": 2.4, "n": 10, "vida": 0.95})
	x.depois(voo, func() -> void:
		_pingos(x, p, r * 0.7, {"qtd": 12, "tam": 0.17})
		Malhas.clarao(x.mundo, p, r * 0.9, x.pal, {"luz": 0.8, "dura": 0.18, "brilho": 0.18, "escurece": 0.3})
		x.treme(p, 0.25, 18.0)
		x.som("mg_respingo", p, 4.0, 0.8 + 0.07 * i)
		x.som("lodo", p, 1.0, 0.75))


# ---------------------------------------------------------------- gêiser: esguicha de baixo dos pés

## Cada lugar ferve antes de esguichar: uma bolha grande e duas miúdas.
static func _ferve(x: Cena) -> void:
	for i in x.zonas.size():
		var quando := maxf(0.0, x.tempo + x.atraso(i) - 0.8)
		var p := x.ponto(i)
		var r := x.raio(i)
		var falta := x.tempo + x.atraso(i) - quando
		Malhas.bolha(x.mundo, p, r * 0.5, x.pal, {"atraso": quando, "sobe": falta * 0.95, "estoura": falta, "treme": 0.12, "calor": 0.9, "pingos": false})
		for k in 2:
			var a := randf() * TAU
			var q := x.no_chao(p + Vector3(cos(a), 0, sin(a)) * r * 0.68)
			Malhas.bolha(x.mundo, q, r * 0.2, x.pal, {"atraso": quando + 0.12 + 0.2 * k, "sobe": 0.3, "estoura": 0.42, "calor": 0.7, "pingos": false})


static func _geiser(x: Cena) -> void:
	for l in ["mao_d", "mao_e"]:
		var m := x.no_chao(x.osso(l).origin)
		Malhas.coroa(x.mundo, m, 1.5, x.pal, {"alto": 1.7, "n": 9, "vida": 0.8})
		_pingos(x, m, 0.8, {"qtd": 8, "tam": 0.17})
	x.treme(x.chefe.global_position, 0.4)
	x.som("bruto", x.chefe.global_position, 3.0, 0.6)
	# as três bombeadas do clipe, uma roda de lodo em volta dos braços a cada uma
	for k in [1, 2]:
		x.depois(k * 24.0 / 30.0 / x.ritmo, func() -> void:
			if not is_instance_valid(x.chefe) or x.chefe.health <= 0.0:
				return
			for l in ["mao_d", "mao_e"]:
				Malhas.coroa(x.mundo, x.no_chao(x.osso(l).origin), 1.3, x.pal, {"alto": 1.0, "n": 8, "vida": 0.7, "sombra": false})
			x.treme(x.chefe.global_position, 0.25)
			x.som("mg_afundar", x.chefe.global_position, 0.0, 0.9))
	for i in x.zonas.size():
		x.depois(x.atraso(i), func() -> void: _um_jorro(x, i))


static func _um_jorro(x: Cena, i: int) -> void:
	var p := x.ponto(i)
	var r := x.raio(i)
	var alto := randf_range(7.0, 8.4)
	Malhas.jorro(x.mundo, p, r * 0.42, x.pal, {"alto": alto, "sobe": 0.18, "cai": 0.42, "vida": 1.15, "calor": 0.9})
	Malhas.coroa(x.mundo, p, r, x.pal, {"alto": 1.6, "n": 12, "vida": 0.8, "curva": Vector2(0.5, 1.4)})
	Malhas.coroa(x.mundo, p, r * 1.1, x.pal, {"atraso": 0.92, "de": r * 0.3, "alto": 1.5, "n": 10, "vida": 0.75, "sombra": false})  # o que subiu cai de volta
	_pingos(x, p, r * 0.5, {"qtd": 12, "alto": 2.0, "tam": 0.2, "vida": 1.6})
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.25, "escurece": 0.3})
	x.treme(p, 0.3, 20.0)
	x.som("mg_respingo", p, 4.0, randf_range(0.6, 0.75))
	x.som("lodo", p, 2.0, randf_range(0.8, 0.95))


# ---------------------------------------------------------------- onda: o vagalhão

static func _ergue_o_lodo(x: Cena) -> void:
	var c := x.no_chao(Golpes.centro(x.zonas[0]))
	var f := x.rumo()
	x.depois(x.quadro(16.0), func() -> void:
		for l in ["mao_d", "mao_e"]:
			Malhas.coroa(x.mundo, x.no_chao(x.osso(l).origin), 1.4, x.pal, {"alto": 1.3, "n": 8, "vida": 0.8})
		x.som("mg_afundar", c, 1.0, 0.8))
	# o lodo sobe atrás das mãos, inclinado para ela, e fica pendurado até o golpe
	x.depois(x.quadro(27.0), func() -> void:
		var falta := x.tempo - x.quadro(27.0)
		Malhas.vagalhao(x.mundo, c, f, x.pal, {"de": 0.3, "ate": 0.3, "vel": 0.0, "largo": Vector2(3.0, 4.0), "abre": falta, "alto": 5.0, "grosso": 1.0, "curva": Vector2(-0.7, -0.15), "dedos": 0.45, "n": 9,
				"cauda": 0.5, "recua": 0.6, "sobe": falta * 1.1, "cai": falta, "vida": falta + 0.22, "calor": 0.5})
		x.som("mg_mare_lodo", c, -1.0, 0.7))


static func _onda(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var c := x.no_chao(Golpes.centro(z))
	var f := x.rumo()
	var vel := z[Golpes.VEL]
	# a frente do golpe é o meio da onda: a crista dobra um pouco à frente dela
	Malhas.vagalhao(x.mundo, c, f, x.pal, {"de": -0.9, "ate": z[Golpes.A] - 0.9, "vel": vel, "largo": Vector2(z[Golpes.B], z[Golpes.CC]), "alto": 6.2, "grosso": 1.1, "curva": Vector2(0.5, 2.5), "dedos": 0.3, "n": 10,
			"cauda": 0.9, "recua": 1.8, "sobe": 0.3, "cai": z[Golpes.A] / vel - 0.25, "vida": z[Golpes.A] / vel + 0.55, "calor": 0.6})
	x.treme(c, 0.7)
	x.som("bruto", c, 5.0, 0.55)
	x.som("mg_mare_lodo", c + f * 5.0, 6.0, 0.8)
	for k in 4:
		var d := 3.0 + 3.4 * k
		x.depois(d / vel, func() -> void:
			var q := x.no_chao(c + f * d)
			for l in [-0.55, 0.5]:
				_pingos(x, q + Vector3(-f.z, 0, f.x) * l * z[Golpes.B] * 1.2, 1.2, {"qtd": 8, "dir": f * 1.1, "alto": 1.3, "tam": 0.24})
			x.treme(q, 0.35)
			x.som("lodo", q, 2.0, 0.55 + 0.05 * k))


# ---------------------------------------------------------------- dividir: três bolhas saltam do corpo

const NASCE := [["braco_d_a", 1.3], ["braco_e_a", 1.3], ["coluna", 1.55]]


## Onde a bolha `i` sai do corpo: dos dois ombros e da barriga.
static func _saida(x: Cena, i: int) -> Vector3:
	var o := x.osso(NASCE[i][0])
	var v := (x.chefe.visual as Node3D).global_transform.basis
	var fora: Vector3 = [-v.x, v.x, -v.z][i]
	return o.origin + fora.normalized() * [1.2, 1.2, 2.3][i] + Vector3(0, [0.5, 0.5, 0.6][i], 0)


static func _incha(x: Cena) -> void:
	for i in mini(3, x.zonas.size()):
		x.depois(x.quadro(7.0 + 5.0 * i), func() -> void:
			var no := x.nas_maos(NASCE[i][0], "", 0.0)
			var falta := x.tempo - x.quadro(7.0 + 5.0 * i)
			var b := Malhas.bolha(no, _saida(x, i), NASCE[i][1], x.pal, {"sobe": falta, "estoura": falta + 1.0, "treme": 0.13, "calor": 1.0, "pingos": false})
			x.guarda("cria%d" % i, no)
			var tw := no.create_tween()
			tw.tween_method(func(_k: float) -> void:
				if is_instance_valid(b) and is_instance_valid(x.chefe):
					b.global_position = _saida(x, i), 0.0, 1.0, falta + 0.9)
			x.som("mg_afundar", _saida(x, i), -3.0, 1.2 + 0.15 * i))


static func _dividir(x: Cena) -> void:
	x.som("lodo", x.osso("coluna").origin, 5.0, 0.55)
	x.som("mg_respingo", x.osso("coluna").origin, 3.0, 0.6)
	x.treme(x.chefe.global_position, 0.35)
	for i in mini(3, x.zonas.size()):
		var g := x.guardado("cria%d" % i)
		if g != null:
			g.queue_free()
		var de := _saida(x, i)
		var p := x.ponto(i)
		var voo := x.atraso(i)
		_pingos(x, de, 0.9, {"qtd": 10, "dir": (p - de).normalized() * 0.5, "alto": 0.6})
		Malhas.bola(x.mundo, de, p + Vector3(0, 0.5, 0), voo, x.pal, {"raio": 1.15, "arco": 2.6, "calor": 0.9})
		Malhas.coroa(x.mundo, p, 1.7, x.pal, {"atraso": voo, "alto": 2.1, "n": 10, "vida": 0.9})
		Malhas.poca(x.mundo, p, 1.5, x.pal, {"atraso": voo + 0.05, "vida": 2.2, "seca": 1.0})
		x.depois(voo, func() -> void:
			_pingos(x, p, 1.2, {"qtd": 10})
			x.som("mg_respingo", p, 2.0, 0.85))
