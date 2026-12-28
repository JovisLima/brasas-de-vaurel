## Mãe-Lodo: tudo nela é grosso, mole e demora a parar. O lodo sobe em coroa, corre em onda que dobra a crista, esguicha de
## baixo dos pés e fica no chão borbulhando; a brasa só aparece por dentro, nas dobras, e morre logo. Nada de poeira seca nem
## de rocha (são do Eco), nada que voe em linha reta. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"tapa": [1.0, 0.9], "abraco": [0.95, 0.8], "barrigada": [0.9, 0.0, 1.0], "cuspe": [1.12, 0.0], "geiser": [0.0, 0.0], "onda": [0.88, 0.8, 1.0], "dividir": [0.0, 0.0],
	"furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["mae_lodo_corpo", -19.0, 0.9, 0.9, 0.24]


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
		"furia":
			_ferve_tudo(x)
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
		"furia":
			_furia(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)
	# as poças do golpe, no mesmo lugar e na mesma hora da lentidão (boss.ao_bater)
	for q in Golpes.pocas(Golpes.kit("mae_lodo").get(x.golpe, {}), x.zonas):
		Malhas.poca(x.mundo, x.no_chao(q["pos"]), q["raio"], x.pal, {"vida": q["vida"], "atraso": q["t"] + 0.05, "bolhas": 0.5})


## Névoa de lodo no ar: a cor do corpo dela, mais apagada.
static func _bruma(x: Cena) -> Color:
	return (x.pal["energia"] as Color).lerp(x.pal["fumaca"], 0.5).darkened(0.22)


static func _pingos(x: Cena, p: Vector3, raio: float, op: Dictionary = {}) -> void:
	x.lascas(p, raio, x.pal, Malhas._com({"forma": "gota", "qtd": 16, "tam": 0.42, "vel": 7.0, "g_sobe": 19.0, "g_cai": 17.0, "vida": 1.5}, op))


## Lodo que escorre das mãos no fim do preparo.
static func _pinga(x: Cena, ossos: Array, antes: float) -> void:
	x.depois(maxf(0.0, x.tempo - antes), func() -> void:
		for o in ossos:
			x.po(o, antes, {"cor": _bruma(x), "tam": 0.9, "qtd": 14, "vida": 0.5, "raio": 0.7, "cai": 12.0, "alfa": 0.85}))


## Onde ela cospe: entre os dentes, com o corpo em descanso (espaço do esqueleto). Vai com o osso da cabeça.
const BOCA := Vector3(0.0, 0.318, 0.405)


static func _boca(x: Cena) -> Vector3:
	var esq := x.esqueleto()
	var i := esq.find_bone("cabeca") if esq != null else -1
	return x.osso("cabeca") * (esq.get_bone_global_rest(i).affine_inverse() * BOCA) if i >= 0 else x.onde() + x.frente() * 6.0 + Vector3(0, 5, 0)


## As três bolsas de seiva das costas, com as crias dentro: o osso, a altura dela no arquivo e o raio (m). O osso cresce quando
## ela incha.
const BOLSAS := [["bolsa_1", 0.106, 0.95], ["bolsa_2", 0.072, 0.6], ["bolsa_3", 0.076, 0.6]]


## A seiva que está dentro delas, acesa; na Mãe-Lodo elemental vale a cor do elemento.
const SEIVA := {"cor_a": Color(0.27, 0.085, 0.012), "cor_b": Color(0.7, 0.33, 0.045), "cor_c": Color(1.0, 0.7, 0.24), "calor": 1.0}


static func _seiva(x: Cena, op: Dictionary) -> Dictionary:
	return op if ":" in x.kind_fx else Malhas._com(SEIVA, op)


## O alto da bolsa `i` (k = 1) ou o meio dela (0,5).
static func _bolsa(x: Cena, i: int, k: float = 1.0) -> Vector3:
	var o := x.osso(BOLSAS[i][0])
	return o.origin + o.basis.y * float(BOLSAS[i][1]) * k


# ---------------------------------------------------------------- tapa: a coroa

static func _tapa(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	Malhas.coroa(x.mundo, p, r * 1.05, x.pal, {"alto": 3.1, "vida": 1.05})
	Malhas.coroa(x.mundo, p, r * 0.5, x.pal, {"atraso": 0.1, "alto": 1.9, "vida": 0.85, "curva": Vector2(0.05, 0.4), "sombra": false})
	_pingos(x, p, r * 0.8, {"qtd": 34, "alto": 1.35})
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.22, "escurece": 0.3})
	Malhas.poeira(x.mundo, p, r * 0.9, x.pal, {"qtd": 8, "cor": _bruma(x), "alfa": 0.45, "dura": 0.8})
	x.treme(p, 0.5)
	x.som("lodo", p, 5.0, 0.6)
	x.som("mae_lodo_corpo", p, 7.0)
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
	Malhas.vagalhao(x.mundo, c, f, x.pal, {"arco": z[Golpes.B] * 1.12, "de": 3.0, "ate": z[Golpes.A] - 0.4, "vel": 0.0, "abre": 0.42, "alto": 3.6, 
			"curva": Vector2(0.25, 1.0), "cauda": 1.0, "recua": 0.9, "sobe": 0.12, "cai": 0.42, "vida": 1.0})
	Malhas.clarao(x.mundo, c + f * 4.5, 2.6, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.2, "escurece": 0.3})
	for i in 3:
		var q := x.no_chao(c + f.rotated(Vector3.UP, 0.36 * (i - 1)) * 6.8)
		_pingos(x, q, 1.1, {"qtd": 9, "dir": f * 0.9, "atraso": 0.22 + 0.04 * i})
	Malhas.poeira(x.mundo, c + f * 4.0, 2.2, x.pal, {"qtd": 8, "cor": _bruma(x), "alfa": 0.45, "rumo": f, "arco": 0.7, "anda": 4.0, "dura": 0.9})
	x.treme(c + f * 4.5, 0.5)
	x.som("mae_lodo_corpo", c + f * 4.0, 5.0, 1.15)
	x.som("mg_mare_lodo", c + f * 5.0, 2.0, 1.1)
	x.som("lodo", c + f * 4.0, 4.0, 0.7)


# ---------------------------------------------------------------- barrigada: o anel que abre e volta

static func _salta(x: Cena) -> void:
	x.depois(x.quadro(25.0), func() -> void:
		var p := x.no_chao(x.onde())
		_pingos(x, p, 1.6, {"qtd": 10, "alto": 0.8})
		x.som("lodo", p, 0.0, 0.55))


static func _barrigada(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	var f := x.rumo()
	Malhas.vagalhao(x.mundo, p, f, x.pal, {"arco": PI, "de": 2.6, "ate": r - 0.5, "vel": 0.0, "abre": 0.6, "alto": 3.4, "curva": Vector2(0.3, 1.05), "cauda": 0.9, "sobe": 0.13, "cai": 0.5, "vida": 1.1, "calor": 0.7})
	Malhas.coroa(x.mundo, p, 4.6, x.pal, {"de": 3.0, "alto": 4.6, "vida": 1.15, "cai": 0.3, "curva": Vector2(0.25, 0.7)})
	# bateu na beira e volta, baixo, dobrando para dentro
	Malhas.vagalhao(x.mundo, p, f, x.pal, {"atraso": 0.85, "arco": PI, "de": r * 0.92, "ate": 3.2, "vel": 0.0, "abre": 0.9, "alto": 1.5, "curva": Vector2(-0.3, -1.0), "cauda": 0.9, "sobe": 0.3, "cai": 0.45, "vida": 1.0, "calor": 0.0, "sombra": false})
	_pingos(x, p, r * 0.7, {"qtd": 40, "tam": 0.6, "vel": 9.0, "alto": 1.5})
	Malhas.clarao(x.mundo, p, r * 0.8, x.pal, {"luz": 2.0, "dura": 0.3, "brilho": 0.25, "escurece": 0.3})
	Malhas.poeira(x.mundo, p, r * 0.8, x.pal, {"qtd": 14, "cor": _bruma(x), "alfa": 0.5, "dura": 1.1})
	x.treme(p, 0.95)
	x.som("mae_lodo_corpo", p, 8.0, 0.74)
	x.som("colosso_passo", p, 7.0, 0.8)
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
		var b := Malhas.bolha(no, _boca(x), 0.95, x.pal, {"sobe": falta * 0.95, "estoura": falta + 1.0, "treme": 0.1, "calor": 0.9, "pingos": false})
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
	_pingos(x, de, 0.6, {"qtd": 7, "dir": (p - de).normalized() * 0.8, "tam": 0.32, "alto": 0.4})
	x.som("lodo", de, 2.0, 0.85 + 0.08 * i)
	Malhas.coroa(x.mundo, p, r * 0.85, x.pal, {"atraso": voo, "alto": 2.2, "vida": 0.95})
	x.depois(voo, func() -> void:
		_pingos(x, p, r * 0.7, {"qtd": 12, "tam": 0.32})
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
		Malhas.coroa(x.mundo, m, 1.5, x.pal, {"alto": 1.7, "vida": 0.8})
		_pingos(x, m, 0.8, {"qtd": 8, "tam": 0.32})
	x.treme(x.onde(), 0.4)
	x.voz("voz", 6.0, 0.88)
	# as três bombeadas do clipe, uma roda de lodo em volta dos braços a cada uma
	for k in [1, 2]:
		x.depois(k * 24.0 / 30.0 / x.ritmo, func() -> void:
			if not is_instance_valid(x.chefe) or x.chefe.health <= 0.0:
				return
			for l in ["mao_d", "mao_e"]:
				Malhas.coroa(x.mundo, x.no_chao(x.osso(l).origin), 1.3, x.pal, {"alto": 1.0, "vida": 0.7, "sombra": false})
			x.treme(x.onde(), 0.25)
			x.som("mg_afundar", x.onde(), 0.0, 0.9))
	for i in x.zonas.size():
		x.depois(x.atraso(i), func() -> void: _um_jorro(x, i))


static func _um_jorro(x: Cena, i: int) -> void:
	var p := x.ponto(i)
	var r := x.raio(i)
	var alto := randf_range(7.0, 8.4)
	Malhas.jorro(x.mundo, p, r * 0.48, x.pal, {"alto": alto, "sobe": 0.18, "cai": 0.42, "vida": 1.15, "calor": 0.9})
	Malhas.coroa(x.mundo, p, r, x.pal, {"alto": 1.6, "vida": 0.8, "curva": Vector2(0.5, 1.0)})
	Malhas.coroa(x.mundo, p, r * 1.1, x.pal, {"atraso": 0.92, "de": r * 0.3, "alto": 1.5, "vida": 0.75, "sombra": false})  # o que subiu cai de volta
	_pingos(x, p, r * 0.5, {"qtd": 12, "alto": 2.0, "tam": 0.45, "vida": 1.6})
	Malhas.clarao(x.mundo, p, r, x.pal, {"luz": 1.2, "dura": 0.22, "brilho": 0.25, "escurece": 0.3})
	x.treme(p, 0.3, 20.0)
	x.som("mae_lodo_jorro", p, 5.0, randf_range(0.94, 1.12))
	x.som("lodo", p, 0.0, randf_range(0.8, 0.95))


# ---------------------------------------------------------------- onda: o vagalhão

static func _ergue_o_lodo(x: Cena) -> void:
	var c := x.no_chao(Golpes.centro(x.zonas[0]))
	var f := x.rumo()
	x.depois(x.quadro(16.0), func() -> void:
		for l in ["mao_d", "mao_e"]:
			Malhas.coroa(x.mundo, x.no_chao(x.osso(l).origin), 1.4, x.pal, {"alto": 1.3, "vida": 0.8})
		x.som("mg_afundar", c, 1.0, 0.8))
	# o lodo sobe atrás das mãos, inclinado para ela, e fica pendurado até o golpe
	x.depois(x.quadro(27.0), func() -> void:
		var falta := x.tempo - x.quadro(27.0)
		Malhas.vagalhao(x.mundo, c, f, x.pal, {"de": 0.3, "ate": 0.3, "vel": 0.0, "largo": Vector2(3.0, 4.0), "abre": falta, "alto": 5.0, "curva": Vector2(-0.6, -0.1), "cauda": 0.6, "recua": 0.6, "sobe": falta * 1.1, "cai": falta, "vida": falta + 0.22, "calor": 0.5})
		x.som("mg_mare_lodo", c, -1.0, 0.7))


static func _onda(x: Cena) -> void:
	var z: PackedFloat32Array = x.zonas[0]
	var c := x.no_chao(Golpes.centro(z))
	var f := x.rumo()
	var vel := z[Golpes.VEL]
	# a frente do golpe é o meio da onda: a crista dobra um pouco à frente dela
	Malhas.vagalhao(x.mundo, c, f, x.pal, {"de": -0.9, "ate": z[Golpes.A] - 0.9, "vel": vel, "largo": Vector2(z[Golpes.B], z[Golpes.CC]), "alto": 6.2, "curva": Vector2(0.2, 1.1), "cauda": 1.4, "recua": 1.8, "sobe": 0.3, "cai": z[Golpes.A] / vel - 0.25, "vida": z[Golpes.A] / vel + 0.55, "calor": 0.6})
	x.treme(c, 0.7)
	x.som("mae_lodo_jorro", c, 7.0, 0.7)
	x.som("mg_mare_lodo", c + f * 5.0, 6.0, 0.8)
	for k in 4:
		var d := 3.0 + 3.4 * k
		x.depois(d / vel, func() -> void:
			var q := x.no_chao(c + f * d)
			for l in [-0.55, 0.5]:
				_pingos(x, q + Vector3(-f.z, 0, f.x) * l * z[Golpes.B] * 1.2, 1.2, {"qtd": 8, "dir": f * 1.1, "alto": 1.3, "tam": 0.5})
			x.treme(q, 0.35)
			x.som("lodo", q, 2.0, 0.55 + 0.05 * k))


# ---------------------------------------------------------------- dividir: as bolsas incham, estouram e as crias saltam

## Quem incha é a própria bolsa (o clipe); daqui saem a luz que cresce nela, o que escorre e o som.
static func _incha(x: Cena) -> void:
	for i in mini(3, x.zonas.size()):
		var falta := x.tempo - x.quadro(7.0 + 5.0 * i)
		x.depois(x.quadro(7.0 + 5.0 * i), func() -> void:
			x.po(BOLSAS[i][0], falta, {"cor": _seiva(x, {}).get("cor_b", x.pal["nucleo"]), "tam": 0.5, "qtd": 16, "vida": 0.7, "raio": float(BOLSAS[i][2]) * 1.15, "casca": true,
					"ao_longo": float(BOLSAS[i][1]) * 0.5, "cai": 11.0, "alfa": 0.9})
			x.som("mg_afundar", _bolsa(x, i), -3.0, 1.2 + 0.15 * i))
	# as três tremem cada vez mais depressa
	for k: float in [16.0, 23.0, 28.0, 31.5, 34.0]:
		x.depois(x.quadro(k), func() -> void:
			var i := randi() % 3
			_pingos(x, _bolsa(x, i), float(BOLSAS[i][2]) * 0.8, _seiva(x, {"qtd": 5, "tam": 0.26, "vel": 3.5, "alto": 0.7}))
			x.som("lodo", _bolsa(x, i), -6.0 + 0.3 * k * 0.5, 0.9 + 0.012 * k))


static func _dividir(x: Cena) -> void:
	x.som("lodo", x.osso("coluna").origin, 5.0, 0.55)
	x.som("mae_lodo_jorro", x.osso("coluna").origin, 6.0, 0.82)
	x.treme(x.onde(), 0.35)
	for i in mini(3, x.zonas.size()):
		var de := _bolsa(x, i)
		var p := x.ponto(i)
		var voo := x.atraso(i)
		_pingos(x, de, float(BOLSAS[i][2]), _seiva(x, {"qtd": 14, "dir": (p - de).normalized() * 0.35, "alto": 1.1, "tam": 0.4}))
		Malhas.bola(x.mundo, de, p + Vector3(0, 0.5, 0), voo, x.pal, _seiva(x, {"raio": 1.0 if i == 0 else 0.85, "arco": 3.0}))
		Malhas.coroa(x.mundo, p, 1.7, x.pal, {"atraso": voo, "alto": 2.1, "vida": 0.9, "calor": 1.0})
		Malhas.poca(x.mundo, p, 1.5, x.pal, {"atraso": voo + 0.05, "vida": 2.2, "seca": 1.0})
		x.depois(voo, func() -> void:
			_pingos(x, p, 1.2, {"qtd": 10})
			x.som("mg_respingo", p, 2.0, 0.85))


# ---------------------------------------------------------------- fúria: o chão inteiro ferve com ela e estoura de dentro para fora

static func _ferve_tudo(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	Malhas.poca(x.mundo, c, 11.0, x.pal, {"vida": x.tempo + 5.0, "abre": x.tempo * 0.85, "seca": 2.6, "bolhas": 1.0, "calor": 0.7})
	var n := 17 if not C.baixa() else 9
	for i in n:
		var k := (i + 0.6) / n
		var a := TAU * i * 0.382
		var p := x.em_volta(a, lerpf(3.6, 9.6, sqrt(k)))
		var nasce := x.quadro(6.0) + randf_range(0.0, 0.35) + 0.25 * k
		# a última a estourar é a de fora: a onda passa por elas
		var fim := x.tempo + 0.05 + 0.3 * k
		var b := Malhas.bolha(x.mundo, p + Vector3(0, 0.1, 0), randf_range(0.9, 1.9), x.pal, {"atraso": nasce, "sobe": maxf(0.3, (fim - nasce) * 0.9), "estoura": fim - nasce, "treme": 0.14, "oca": 0.35, "calor": 0.9})
		if b != null:
			x.ao_parar(b, func(no: Node) -> void: no.queue_free())
	for i in 4:
		x.depois(x.quadro(8.0 + 10.0 * i), func() -> void:
			x.som("lodo", c, -2.0 + 1.6 * i, 0.55 + 0.09 * i)
			x.treme(c, 0.08 + 0.05 * i))


static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	Malhas.coroa(x.mundo, c, 5.6, x.pal, {"alto": 5.4, "de": 3.0, "abre": 0.4, "calor": 0.9, "vida": 1.1})
	Malhas.vagalhao(x.mundo, c, x.frente(), x.pal, {"arco": PI, "de": 3.0, "ate": 11.5, "vel": 15.0, "alto": 2.4, "linguas": 0.6, "calor": 0.5})
	_pingos(x, c + Vector3(0, 5.0, 0), 3.0, {"qtd": 30, "tam": 0.6, "vel": 13.0, "alto": 1.2})
	Malhas.clarao(x.mundo, c, 6.0, x.pal, {"luz": 4.0, "dura": 0.5, "brilho": 0.7})
	for i in 5:
		var p := x.em_volta(TAU * (i + 0.3) / 5.0, 7.4)
		Malhas.jorro(x.mundo, p, 0.7, x.pal, {"alto": randf_range(4.0, 6.4), "atraso": 0.16 + 0.05 * i, "jatos": 1, "calor": 0.8})
		_pingos(x, p + Vector3(0, 2.0, 0), 1.0, {"qtd": 6, "atraso": 0.3 + 0.05 * i})
	x.treme(c, 0.85, 46.0)
	x.voz("furia", 9.0)
	x.som("mg_mare_lodo", c, 4.0, 0.7)
	x.som("mae_lodo_jorro", c, 6.0, 0.75)
	x.depois(0.3, func() -> void: x.som("mg_respingo", c, 4.0, 0.7))


## Em fúria ela ferve: o lodo escorre dos braços e borbulha onde ela pisa.
static func em_furia(x: Cena) -> void:
	var osso: String = ["braco_d_b", "braco_e_b", "peito", "coluna"].pick_random()
	x.lascas(x.na_pele(osso, 1.7), 1.3, x.pal, {"forma": "gota", "qtd": 10, "tam": 0.42, "vel": 2.6, "alto": 0.4})
	x.po(osso, 0.6, {"cor": _bruma(x), "tam": 0.9, "qtd": 14, "vida": 0.6, "raio": 1.7, "casca": true, "cai": 12.0, "alfa": 0.85})
	Malhas.poca(x.mundo, x.no_chao(x.onde() - x.frente()), randf_range(2.8, 3.4), x.pal, {"vida": 3.4, "abre": 0.4, "seca": 1.6, "bolhas": 0.8, "calor": 0.25})
	var a := randf_range(-1.2, 1.2)
	for i in 3:
		Malhas.bolha(x.mundo, x.no_chao(x.em_volta(a + 0.35 * i, randf_range(2.6, 4.0))), randf_range(0.45, 0.9), x.pal, {"sobe": 0.45, "estoura": randf_range(0.7, 1.0), "calor": 0.6, "oca": 0.8, "atraso": 0.22 * i})


# ---------------------------------------------------------------- seca: o fogo faz dela barro

## O fogo pegou: o lodo de fora ferve, solta vapor e cai em cascas de barro seco.
static func acontece(x: Cena) -> void:
	var barro := {"materia": "pedra", "cor_a": Color(0.2, 0.15, 0.1), "cor_b": Color(0.56, 0.45, 0.32)}
	x.som("tecelao_queima", x.osso("cabeca").origin, 3.0, 1.3)
	for i in 4:
		var osso: String = ["peito", "braco_d_b", "coluna", "braco_e_b"][i]
		x.depois(0.12 * i, func() -> void:
			x.lascas(x.na_pele(osso, 1.8), 1.5, x.pal, Malhas._com(barro, {"qtd": 12, "tam": 0.85, "vel": 4.0, "alto": 0.5}))
			x.po(osso, 0.9, {"cor": Color(0.8, 0.77, 0.72), "tam": 2.3, "qtd": 20, "vida": 1.4, "raio": 1.9, "casca": true, "cai": -4.5, "alfa": 0.55}))


# ---------------------------------------------------------------- morte: empina, desaba de peito e volta a ser poça

## O clipe: uiva empinada (8 a 30), bate de peito no chão (44), tenta erguer a cabeça uma vez e ela tomba (68).
static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	x.voz("morte", 9.0)
	# a pele amolece: fica molhada e escorre, com bolhas estourando nela
	x.pele("toma_cor", (x.pal["energia"] as Color).darkened(0.18))
	x.pele("toma_cor2", (x.pal["borda"] as Color).darkened(0.2))
	x.pele("toma_liso", 0.6)
	x.pele_vai("toma", 0.0, 1.0, 2.2, x.quadro(30))
	x.pele_vai("apaga", 0.0, 1.0, 1.4, x.quadro(48))
	var ossos := ["braco_d_a", "coluna", "bolsa_2", "braco_e_a", "bolsa_1", "peito", "bolsa_3"]
	for i in ossos.size():
		x.depois(x.quadro(10.0 + 7.0 * i), func() -> void:
			var p := x.na_pele(ossos[i], 1.5 if not "bolsa" in ossos[i] else 0.4)
			Malhas.bolha(x.mundo, p, randf_range(0.6, 1.0), x.pal, {"sobe": 0.4, "estoura": 0.5, "calor": 0.8, "oca": 0.4})
			x.som("lodo", p, -2.0, 0.8 + 0.06 * i))
	x.po("coluna", 2.2, {"cor": _bruma(x), "tam": 1.1, "qtd": 34, "vida": 0.7, "raio": 2.2, "cai": 12.0, "alfa": 0.85})
	x.depois(x.quadro(44), func() -> void:  # o peito bate: o lodo do charco pula em volta dela
		var p := x.em_volta(0.0, 1.8)
		Malhas.coroa(x.mundo, p, 5.4, x.pal, {"alto": 3.2, "de": 3.4, "abre": 0.45, "calor": 0.35})
		_pingos(x, p + Vector3(0, 1.0, 0), 3.4, {"qtd": 26, "tam": 0.5, "vel": 7.0})
		Malhas.poeira(x.mundo, p, 4.2, x.pal, {"qtd": 12, "cor": _bruma(x), "alfa": 0.5, "dura": 1.1})
		x.treme(p, 0.8)
		x.som("mae_lodo_corpo", p, 9.0, 0.7)
		x.som("colosso_passo", p, 7.0, 0.75)
		x.som("mg_respingo", p, 4.0, 0.6))
	x.depois(x.quadro(68), func() -> void:  # e a cabeça tomba
		var p := x.no_chao(_boca(x))
		Malhas.coroa(x.mundo, p, 2.2, x.pal, {"alto": 1.3, "de": 1.2, "abre": 0.4, "calor": 0.3})
		_pingos(x, p + Vector3(0, 0.6, 0), 1.4, {"qtd": 10, "tam": 0.4, "vel": 4.0})
		x.treme(p, 0.35)
		x.som("mae_lodo_corpo", p, 4.0, 0.95))
	var t0 := x.quadro(74)
	x.pele_vai("derrete", 0.0, 1.0, 3.0, t0)
	x.pele_vai("contraluz", 0.35, 0.0, 1.6, t0)
	var meio := x.em_volta(0.0, 1.2)
	x.depois(t0, func() -> void:
		x.some_o_resto()
		Malhas.poca(x.mundo, meio, 10.5, x.pal, {"vida": 8.4, "abre": 2.6, "seca": 2.6, "bolhas": 0.9, "calor": 0.5})
		x.som("mg_afundar", c, 3.0, 0.7))
	x.depois(t0 + 1.6, func() -> void: x.som("mg_mare_lodo", c, 0.0, 0.5))
	# a última bolha sobe devagar do meio da poça, meio enterrada e do mesmo lodo escuro: clara, virava uma bola solta em cima dela
	# (a Mãe-Lodo elemental usa a paleta do elemento, que não traz as cores do lodo: lá a bolha fica com as da poça)
	var lama := {}
	if x.pal.has("materia_a"):
		lama = {"cor_a": (x.pal["materia_a"] as Color).darkened(0.45), "cor_b": (x.pal["materia_b"] as Color).darkened(0.4), "cor_c": x.pal["materia_b"]}
	x.depois(t0 + 3.2, func() -> void:
		Malhas.bolha(x.mundo, meio - Vector3(0, 0.55, 0), 2.1, x.pal, Malhas._com(lama, {"sobe": 1.1, "estoura": 1.5, "treme": 0.13, "oca": 0.3, "calor": 0.45}))
		x.som("lodo", meio, 1.0, 0.45))
	x.depois(t0 + 4.7, func() -> void:
		Malhas.coroa(x.mundo, meio, 2.6, x.pal, {"alto": 1.6, "calor": 0.4})
		x.som("mg_respingo", meio, 5.0, 0.8))
	C.depois(x.mundo, t0 + 3.05, func() -> void:
		if is_instance_valid(x.chefe):
			x.chefe.visual.visible = false)
	C.depois(x.mundo, t0 + 5.2, x.chefe.queue_free)
