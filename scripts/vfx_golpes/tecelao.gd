## Tecelão de Cinza: fio, brasa e agulha. Quatro fusos, oito braços e um tear nas costas: tudo o que ele faz é costura.
## Chicote que se desenrola no chão, quatro agulhas que alinhavam a terra e puxam, a roda de fios esticados, a rede que
## cai do alto, três fusos que amarram um triângulo. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"chicote": [1.0, 1.3], "chicote_2": [0.0, 1.3], "costura": [1.05, 0.0], "varrer": [0.92, 1.2], "teia": [0.86, 0.0, 0.9], "fusos": [1.0, 1.1],
	"invocar": [0.0, 0.0], "furia": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["madeira", -16.0, 0.55, 1.25, 0.18]

const Fios = preload("res://scripts/vfx_fios.gd")

## Pontas de cada garra a partir do punho, na escala do modelo: a agulha e a articulação.
const PONTA := {"braco1": [0.241, 0.0], "braco2": [0.225, 0.0]}
## Ordem em que as quatro garras espetam na costura, com o quadro de cada uma (golpes_tecelao.py).
const AGULHAS := ["braco1_d", "braco2_e", "braco2_d", "braco1_e"]
const PONTOS := 4
## Aviso de onde uma agulha se crava.
const FURO := {"desenho": 9}
const PUXAO := 4  # a zona do puxão, depois das quatro agulhas


static func prepara(x: Cena) -> void:
	match x.golpe:
		"chicote", "chicote_2":
			x.avisos()
			_solta_o_fio(x)
		"costura":
			x.avisos({"forcas": [1.0, 0.9, 0.9, 0.9, 0.6], "cada": [FURO, FURO, FURO, FURO, {"desenho": 10, "beirada": 0.0}]})
			_enfia_a_linha(x)
		"varrer":
			x.avisos()
			_estica_a_roda(x)
		"teia":
			x.avisos()
			_enrola_o_no(x)
		"fusos":
			x.avisos({"forcas": [0.8, 0.8, 0.8, 1.0], "cada": [FURO, FURO, FURO]})
			_esquenta_o_tear(x)
		"invocar":
			_pesca(x)
		"furia":
			_tece_a_fogueira(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"chicote", "chicote_2":
			_chicote(x)
		"costura":
			_costura(x)
		"varrer":
			_varrer(x)
		"teia":
			_teia(x)
		"fusos":
			_fusos(x)
		"invocar":
			_invocar(x)
		"furia":
			_furia(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)


## Ponta de uma garra no mundo. `braco`: "braco1_d"…; `cima`: a articulação.
static func _ponta(x: Cena, braco: String, cima: bool = false) -> Vector3:
	return x.osso(braco + "_c") * Vector3(0, PONTA[braco.get_slice("_", 0)][1 if cima else 0], 0)


static func _ponta_viva(x: Cena, braco: String, cima: bool = false) -> Callable:
	return func() -> Vector3: return _ponta(x, braco, cima)


## Espelha o braço na versão _e.
static func _braco(x: Cena, nome: String) -> String:
	return nome if x.lado > 0.0 else (nome.left(-1) + ("e" if nome.ends_with("d") else "d"))


static func _cinza(x: Cena) -> Color:
	return Color(x.pal["fumaca"]).lightened(0.18)


## Cinza que cai de um braço que passa depressa.
static func _poeira_do_braco(x: Cena, braco: String, daqui: float, por: float) -> void:
	x.depois(maxf(0.0, daqui), func() -> void:
		x.po(braco + "_c", por, {"cor": _cinza(x), "tam": 1.3, "qtd": 14, "vida": 0.6, "raio": 0.8, "cai": 1.2, "alfa": 0.45}))


# ---------------------------------------------------------------- chicote: um fio só, comprido, que estala na ponta

static func _solta_o_fio(x: Cena) -> void:
	var b := _braco(x, "braco1_d")
	# o fio desce do fuso assim que o braço sobe, pende atrás dele e esquenta até o estalo
	x.depois(maxf(0.0, x.tempo - 0.86 / x.ritmo), func() -> void:
		var c := Fios.corda(x.mundo, _ponta_viva(x, b), x.pal, {"comp": 9.5, "pe": x.onde().y, "sai": 0.4 / x.ritmo, "aceso": 0.15, "larg": 0.27})
		if c == null:
			return
		x.guarda("chicote", c)
		c.acende(1.0, 0.7 / x.ritmo)
		c.queimar(3.5)  # se ele for interrompido, o fio acaba sozinho
		x.ao_parar(c, func(n: Node) -> void:
			if float(n.get(&"_golpe")) < 0.0 and not n.has_meta("bateu"):
				n.call(&"queimar", 0.0, 0.35)))
	x.som("mg_fio", x.onde() + Vector3(0, 7, 0), -6.0, 0.7)
	_poeira_do_braco(x, b, x.tempo - 0.3, 0.32)


static func _chicote(x: Cena) -> void:
	var de := x.ponto()
	var f := x.rumo()
	var longe := x.raio()
	var vel: float = x.zonas[0][Golpes.VEL]
	var chega := longe / vel
	var c = x.guardado("chicote")
	if c == null:
		c = Fios.corda(x.mundo, _ponta_viva(x, _braco(x, "braco1_d")), x.pal, {"comp": 9.5, "pe": x.onde().y, "sai": 0.02, "aceso": 1.0, "larg": 0.27})
	if c != null:
		c.set_meta("bateu", true)
		c.bater(de, f, longe, vel, 0.34, 0.9 * x.lado)
		c.queimar(chega + 0.42, 0.5)
	# o risco abre embaixo da dobra que corre
	Malhas.fenda(x.mundo, de, de + f * longe, 0.6, x.pal, {"abre": chega, "esfria": 0.35, "vida": 2.2, "brilho": 0.75})
	for i in 4:
		var k := (i + 0.6) / 4.0
		var p := x.no_chao(de + f * longe * k)
		Malhas.jato(x.mundo, p, 0.95 + 0.2 * k, 1.1 + 0.7 * k, x.pal, {"atraso": chega * k, "dura": 0.5, "pende": f * 1.1, "cor": _cinza(x).darkened(0.25), "duplo": false, "calor": 0.7})
		if i % 2 == 1:
			Malhas.faiscas(x.mundo, p + Vector3(0, 0.2, 0), 1.0, x.pal, {"atraso": chega * k, "qtd": 10, "dir": f * 0.8, "vel": 7.0})
	x.som("mg_fio", x.onde() + Vector3(0, 6, 0), 2.0, 1.15)
	# o estalo: a ponta passa a barreira do som e o ar racha num anel fino
	var fim := x.no_chao(de + f * longe)
	x.depois(chega, func() -> void:
		_estalo(x, fim, f))
	x.treme(de, 0.16)


static func _estalo(x: Cena, p: Vector3, f: Vector3) -> void:
	Malhas.petalas(x.mundo, p + Vector3(0, 0.3, 0), 1.9, 1.7, x.pal, {"pontas": "agulha", "petalas": 3, "curva": 1.0, "dura": 0.32, "abre": 0.07, "pende": f * 0.8, "dupla": false, "corpo": 0.55})
	Malhas.onda(x.mundo, p, f, 0.4, 3.6, PI, x.pal, {"vel": 22.0, "altura": 0.7, "corpo": 0.5, "rabo": 1.0, "cor": _cinza(x)})
	Malhas.faiscas(x.mundo, p + Vector3(0, 0.4, 0), 1.6, x.pal, {"qtd": 20, "vel": 11.0, "dir": f * 0.7})
	Malhas.clarao(x.mundo, p, 1.8, x.pal, {"luz": 2.4, "dura": 0.25, "brilho": 0.8})
	x.som("tecelao_fio", p, 8.0, 1.1)
	x.som("mg_chama", p, -3.0, 1.5)
	x.treme(p, 0.3, 24.0)


# ---------------------------------------------------------------- costura: quatro agulhas, uma linha, um puxão

static func _enfia_a_linha(x: Cena) -> void:
	for i in PONTOS:
		_poeira_do_braco(x, _braco(x, AGULHAS[i]), x.tempo + x.atraso(i) - 0.22, 0.24)
	# as linhas correm do tear para as mãos: ele está armando o ponto
	var lista: Array = []
	for i in 4:
		lista.append({"de": func() -> Vector3: return x.osso("tear").origin, "ate": _ponta_viva(x, _braco(x, AGULHAS[i]), true), "atraso": 0.06 * i, "barriga": 0.8, "larg": 0.7})
	Fios.fios(x.preparo, lista, x.pal, {"dura": x.tempo, "aceso": 0.55, "tiro": 0.25, "vibra": 0.15, "queima": 0.2})
	# a primeira agulha já sai da mão para cravar na hora da pancada
	x.depois(maxf(0.0, x.tempo - 0.09), func() -> void:
		_crava(x, 0, 0.0, 1.35))


## A agulha `i` voa do fuso da vez e se crava; fica de pé até o puxão.
static func _crava(x: Cena, i: int, espera: float, dura: float) -> void:
	var b := _braco(x, AGULHAS[i])
	C.depois(x.mundo, espera, func() -> void:
		var p := x.ponto(i)
		var de := _ponta(x, b)
		var vem := (de - p).limit_length(9.0)
		var deita := Vector3(vem.x, 0, vem.z) / maxf(1.0, vem.y) * 0.5
		var esc := Vector3(1.9, 3.4, 1.9)
		Malhas.pecas(x.mundo, [{"malha": "fuso", "pos": p, "acima": -0.55, "esc": esc, "pende": deita.limit_length(0.55), "vem": vem, "entra": 0.09, "fica": dura, "fim": "solta",
				"vel": Vector3(randf_range(-2, 2), 6.0, randf_range(-2, 2)) - x.rumo(i) * 4.0}], x.pal, {"calor": 1.0, "esfria": 0.7}))


## Onde passa a linha: o furo no alto da agulha.
static func _furo(x: Cena, i: int) -> Vector3:
	return x.ponto(i) + Vector3(0, 2.4, 0) - x.rumo(i) * 0.8


static func _costura(x: Cena) -> void:
	var puxa := x.atraso(PUXAO)
	for i in PONTOS:
		var t := x.atraso(i)
		var p := x.ponto(i)
		if i > 0:
			_crava(x, i, maxf(0.0, t - 0.09), puxa - t)
		Malhas.jato(x.mundo, p, 1.25, 1.7, x.pal, {"atraso": t, "dura": 0.5, "cor": _cinza(x).darkened(0.3), "duplo": false, "calor": 0.6})
		Malhas.cratera(x.mundo, p, 1.25, x.pal, {"atraso": t, "vida": 1.6, "esfria": 0.8})
		x.lascas(p, 1.1, x.pal, {"atraso": t, "qtd": 6, "materia": "pedra"})
		x.depois(t, func() -> void:
			x.som("acerto", p, 0.0, 0.62)
			x.som("mg_fio", p, -4.0, 1.0 + 0.12 * i)
			x.treme(p, 0.16, 22.0))
	# a linha passa de agulha em agulha e volta para as mãos
	var lista: Array = []
	for i in range(1, PONTOS):
		lista.append({"de": _furo(x, i - 1), "ate": _furo(x, i), "atraso": x.atraso(i), "dura": puxa - x.atraso(i) - 0.1, "barriga": 0.35, "larg": 1.1})
	lista.append({"de": _ponta_viva(x, _braco(x, "braco1_d")), "ate": _furo(x, 0), "atraso": 0.0, "dura": puxa - 0.1, "barriga": 0.5})
	lista.append({"de": _ponta_viva(x, _braco(x, "braco1_e")), "ate": _furo(x, PONTOS - 1), "atraso": x.atraso(PONTOS - 1), "dura": puxa - x.atraso(PONTOS - 1) - 0.1, "barriga": 0.5})
	var no := Fios.fios(x.mundo, lista, x.pal, {"aceso": 0.45, "tiro": 0.08, "vibra": 0.35, "queima": 0.3})
	if no != null:
		C.depois(no, maxf(0.05, puxa - 0.3), func() -> void: no.acende(1.0, 0.25))
	# o puxão: a costura acende e a terra se abre no zigue-zague dela
	C.depois(x.mundo, puxa, func() -> void:
		_arrebenta(x))


static func _arrebenta(x: Cena) -> void:
	for i in range(1, PONTOS):
		var a := x.ponto(i - 1)
		var b := x.ponto(i)
		var d := (b - a).normalized()
		Malhas.fenda(x.mundo, a - d * 0.4, b + d * 0.4, 0.95, x.pal, {"abre": 0.12, "atraso": 0.05 * i, "esfria": 0.8, "vida": 2.2, "brilho": 1.2})
		var m := x.no_chao((a + b) * 0.5)
		Malhas.jato(x.mundo, m, 1.3, 1.9, x.pal, {"atraso": 0.05 * i, "dura": 0.5, "cor": _cinza(x).darkened(0.3), "duplo": false, "calor": 1.0, "pende": -x.rumo() * 0.7})
		Malhas.faiscas(x.mundo, m + Vector3(0, 0.3, 0), 1.4, x.pal, {"atraso": 0.05 * i, "qtd": 12, "dir": Vector3.UP * 0.8, "vel": 8.0})
	var c := x.ponto(1).lerp(x.ponto(2), 0.5)
	x.som("mg_chama", c, 0.0, 0.9)
	x.som("tecelao_fio", c, 6.0, 0.86)
	x.som("pedra", c, -3.0, 0.8)
	x.treme(c, 0.3, 26.0)


# ---------------------------------------------------------------- varrer: a roda de fios esticados

const RODA_DE := ["braco1_d", "braco1_e", "braco2_d", "braco2_e"]
const LEQUE := {"braco1": [-1.05, -0.36], "braco2": [0.36, 1.05]}


static func _estica_a_roda(x: Cena) -> void:
	var antes := 0.42 / x.ritmo
	x.depois(maxf(0.0, x.tempo - antes), func() -> void:
		var lista: Array = []
		for b: String in RODA_DE:
			for cima in ([false, true] if not C.baixa() else [false]):
				var de := _ponta_viva(x, b, cima)
				var ate := _raio_vivo(x, b, cima)
				lista.append({"de": de, "ate": ate, "barriga": _arrasto(x, de, ate), "atraso": 0.02 * lista.size(), "larg": 1.0 if not cima else 0.75})
		var no := Fios.fios(x.mundo, lista, x.pal, {"dura": antes + 0.32 / x.ritmo, "aceso": 0.5, "tiro": 0.14, "vibra": 0.12, "queima": 0.28, "larg": 0.17})
		if no == null:
			return
		no.acende(1.0, antes)
		x.ao_parar(no, func(n: Node) -> void:
			if not (is_instance_valid(x.chefe) and x.chefe.has_meta("vfx_roda")):
				n.call(&"queimar")))
	for b: String in RODA_DE:
		_poeira_do_braco(x, b, x.tempo - 0.3, 0.45)
	x.som("mg_tear", x.onde() + Vector3(0, 6, 0), 0.0, 0.8)


## Fim do fio que sai deste fuso: para fora, rente ao chão, na beira do golpe.
static func _raio_vivo(x: Cena, b: String, cima: bool) -> Callable:
	return func() -> Vector3:
		var p := _ponta(x, b, cima)
		var c := Golpes.centro(x.zonas[0])
		var d := Vector3(p.x - c.x, 0, p.z - c.z)
		d = d.normalized() if d.length() > 0.2 else x.rumo()
		# cada lado abre em leque: oito raios, e não quatro pares
		d = d.rotated(Vector3.UP, LEQUE[b.get_slice("_", 0)][1 if cima else 0] * (1.0 if b.ends_with("d") else -1.0))
		return x.no_chao(c + d * x.raio()) + Vector3(0, 0.55 if not cima else 0.95, 0)


## O fio fica para trás do giro, em arco: mais curvo quanto mais depressa a mão passa.
static func _arrasto(x: Cena, de: Callable, ate: Callable) -> Callable:
	var est := {"ang": INF, "vel": 0.0}
	return func() -> Vector3:
		var a: Vector3 = de.call()
		var b: Vector3 = ate.call()
		var c := Golpes.centro(x.zonas[0])
		var fora := Vector3(b.x - c.x, 0, b.z - c.z)
		var ang := atan2(fora.x, fora.z)
		var dt: float = x.mundo.get_process_delta_time()
		if est["ang"] != INF and dt > 0.0:
			est["vel"] = lerpf(est["vel"], angle_difference(est["ang"], ang) / dt, 0.4)
		est["ang"] = ang
		var tras := fora.normalized().cross(Vector3.UP) * signf(est["vel"]) * minf(3.4, absf(est["vel"]) * 0.75)
		return tras + Vector3(0, -0.12 * a.distance_to(b), 0)


static func _varrer(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	var f := x.rumo()
	x.chefe.set_meta("vfx_roda", true)
	C.depois(x.chefe, 0.6, func() -> void: x.chefe.remove_meta("vfx_roda"))
	# dois sulcos que abrem no sentido do giro e a cinza levantada atrás dos fios
	for i in 2:
		var a0 := (PI * i + 0.4) * x.lado
		Malhas.sulco(x.mundo, p, f, r * 0.86, a0, a0 + 2.5 * x.lado, 0.55, x.pal, {"abre": 0.26, "esfria": 0.7, "vida": 2.2, "brilho": 1.1})
	Malhas.poeira(x.mundo, p, r * 0.9, x.pal, {"qtd": 20, "de": r * 0.75, "anda": r * 0.4, "tam": 2.2, "cor": _cinza(x), "calor": 0.5, "alfa": 0.5})
	Malhas.jato(x.mundo, p, r * 0.98, 0.9, x.pal, {"boca": 0.86, "petalas": 6, "curva": 0.7, "dura": 0.5, "cor": _cinza(x).darkened(0.35), "duplo": false, "calor": 0.6, "alfa": 0.8})
	Malhas.faiscas(x.mundo, p + Vector3(0, 0.6, 0), r * 0.5, x.pal, {"qtd": 30, "de": r * 0.95, "vel": 9.0, "alto": 0.35})
	x.lascas(p, r * 0.8, x.pal, {"qtd": 12, "tam": 0.4, "materia": "pedra"})
	x.som("tecelao_fio", p, 5.0, 0.72)
	x.som("golpe", p, 2.0, 0.6)
	x.treme(p, 0.34)


# ---------------------------------------------------------------- teia: a rede que cai do alto

## O nó de fio entre as quatro mãos, acima da cabeça.
static func _no_alto(x: Cena) -> Vector3:
	var s := Vector3.ZERO
	for b: String in RODA_DE:
		s += _ponta(x, b, true)
	return s * 0.25 + Vector3(0, 1.4, 0)


static func _enrola_o_no(x: Cena) -> void:
	var meio := func() -> Vector3: return _no_alto(x)
	var lista: Array = []
	for i in 4:
		lista.append({"de": _ponta_viva(x, RODA_DE[i], true), "ate": meio, "atraso": 0.25 + 0.1 * i, "barriga": -0.3})
	Fios.fios(x.preparo, lista, x.pal, {"dura": x.tempo, "aceso": 0.7, "tiro": 0.18, "vibra": 0.12, "queima": 0.1, "da_ponta": false})
	var nos := x.nas_maos("cabeca", "", 0.0)
	nos.set_process(false)
	var bola := Malhas.solta(nos, "pedregulho", 0.2, x.pal, {"calor": 1.0, "materia": "fio"})
	var tw := nos.create_tween()
	tw.tween_method(func(k: float) -> void:
		if is_instance_valid(bola):
			nos.global_position = _no_alto(x)
			bola.scale = Vector3.ONE * (0.05 + 0.85 * k)
			bola.rotation = Vector3(k * 9.0, k * 14.0, 0), 0.0, 1.0, x.tempo)
	tw.tween_callback(nos.queue_free)
	x.ao_parar(nos, func(n: Node) -> void: n.queue_free())
	x.som("mg_tear", x.onde() + Vector3(0, 8, 0), 0.0, 1.0)


static func _teia(x: Cena) -> void:
	var p := x.ponto()
	var r := x.raio()
	var cai := x.atraso()
	var alto := 15.0
	var topo := p + Vector3(0, alto, 0)
	# o nó sobe puxando quatro fios e se abre em cima do lugar
	var de := _no_alto(x)
	Fios.fios(x.mundo, [{"de": de, "ate": topo}, {"de": de + Vector3(0.5, 0, 0), "ate": topo, "atraso": 0.03, "larg": 0.7}, {"de": de - Vector3(0.5, 0, 0), "ate": topo, "atraso": 0.05, "larg": 0.7}],
			x.pal, {"tiro": 0.2, "dura": 0.05, "queima": 0.3, "da_ponta": false, "larg": 0.2})
	Fios.teia(x.mundo, p, r, x.pal, {"atraso": 0.16, "alto": alto, "cai": cai - 0.16, "dura": 0.75, "queima": 0.7})
	x.som("mg_fio", de, 2.0, 0.7)
	C.depois(x.mundo, cai, func() -> void:
		Malhas.clarao(x.mundo, p, r * 0.6, x.pal, {"luz": 3.0, "dura": 0.35, "brilho": 0.55})
		Malhas.poeira(x.mundo, p, r * 0.95, x.pal, {"qtd": 18, "de": r * 0.85, "anda": r * 0.28, "tam": 1.9, "cor": _cinza(x), "calor": 0.4, "alfa": 0.45})
		Malhas.faiscas(x.mundo, p + Vector3(0, 0.3, 0), r * 0.4, x.pal, {"qtd": 22, "de": r * 0.8, "vel": 5.0, "alto": 0.8})
		x.som("golpe", p, 2.0, 0.5)
		x.som("mg_fio", p, 0.0, 1.3)
		x.treme(p, 0.3))
	# arde da beira para o meio e solta brasas
	C.depois(x.mundo, cai + 0.75, func() -> void:
		Malhas.faiscas(x.mundo, p + Vector3(0, 0.2, 0), r * 0.5, x.pal, {"qtd": 34, "de": r, "vel": 3.4, "alto": 1.6, "gravidade": -1.2, "vida": 1.0, "espalha": 0.6})
		x.som("mg_chama", p, -2.0, 0.8))


# ---------------------------------------------------------------- fusos: o triângulo amarrado que pega fogo

static func _esquenta_o_tear(x: Cena) -> void:
	var lista: Array = []
	for i in 4:
		lista.append({"de": func() -> Vector3: return x.osso("roda_tear").origin, "ate": _ponta_viva(x, RODA_DE[i]), "atraso": 0.08 * i, "larg": 0.8})
	Fios.fios(x.preparo, lista, x.pal, {"dura": x.tempo, "aceso": 0.8, "tiro": 0.2, "vibra": 0.2, "queima": 0.15})
	x.som("mg_tear", x.onde() + Vector3(0, 7, 0), 2.0, 1.25)


static func _fusos(x: Cena) -> void:
	var saida := x.osso("tear").origin + Vector3(0, 1.5, 0)
	var fogo := x.atraso(3)
	var linha: Array = []
	for i in 3:
		var p := x.ponto(i)
		var t := x.atraso(i)
		var sai := 0.06 * i
		Malhas.projetil(x.mundo, saida, p + Vector3(0, 1.0, 0), t - sai, x.pal, {"forma": "fuso", "tam": 3.6, "arco": 5.0 + i, "giro": 1.5, "calor": 0.8, "atraso": sai, "materia": "fio"})
		Malhas.pecas(x.mundo, [{"malha": "fuso", "pos": p, "acima": -0.7, "esc": Vector3(2.6, 4.4, 2.6), "pende": (saida - p).normalized() * 0.3, "vem": (saida - p).normalized() * 1.4, "atraso": t, "entra": 0.05,
				"fica": fogo - t + 0.25, "fim": "afunda"}], x.pal, {"calor": 1.0, "esfria": 1.2})
		Malhas.jato(x.mundo, p, 1.7, 2.6, x.pal, {"atraso": t, "dura": 0.55, "cor": _cinza(x).darkened(0.3), "calor": 0.8})
		Malhas.cratera(x.mundo, p, 1.8, x.pal, {"atraso": t, "vida": 2.2, "esfria": 1.0})
		x.lascas(p, 1.6, x.pal, {"atraso": t, "qtd": 8, "materia": "pedra"})
		C.depois(x.mundo, t, func() -> void:
			x.som("impacto_pesado", p, -1.0, 1.1)
			x.treme(p, 0.24, 24.0))
	x.som("mg_fio", saida, 2.0, 0.6)
	# assim que os três cravam, a linha fecha o triângulo, aperta e pega fogo no meio
	for i in 3:
		var a := x.ponto(i) + Vector3(0, 3.0, 0)
		var b := x.ponto((i + 1) % 3) + Vector3(0, 3.0, 0)
		var pronto := maxf(x.atraso(i), x.atraso((i + 1) % 3))
		linha.append({"de": a, "ate": b, "atraso": pronto, "dura": fogo - pronto - 0.12, "barriga": 0.25, "larg": 0.8})
		linha.append({"de": a - Vector3(0, 1.9, 0), "ate": b - Vector3(0, 1.9, 0), "atraso": pronto + 0.05, "dura": fogo - pronto - 0.17, "barriga": 0.15, "larg": 0.6})
	Fios.fios(x.mundo, linha, x.pal, {"tiro": 0.1, "aceso": 0.9, "vibra": 0.4, "queima": 0.3, "da_ponta": false})
	C.depois(x.mundo, fogo, func() -> void:
		_triangulo(x))


static func _triangulo(x: Cena) -> void:
	var c := x.ponto(3)
	var r := x.raio(3)
	for i in 3:
		var a := x.ponto(i)
		var b := x.ponto((i + 1) % 3)
		Malhas.fenda(x.mundo, a, b, 0.7, x.pal, {"abre": 0.14, "esfria": 0.9, "vida": 2.2, "brilho": 1.2})
	Malhas.clarao(x.mundo, c, r * 1.2, x.pal, {"luz": 4.0, "dura": 0.45, "brilho": 0.9})
	Malhas.petalas(x.mundo, c, r * 1.05, 4.6, x.pal, {"pontas": "chama", "petalas": 3, "curva": 2.0, "dura": 0.6, "torce": 0.9, "corpo": 0.8})
	Malhas.coluna(x.mundo, c, r * 0.6, 6.5, x.pal, {"dura": 0.5, "afina": 0.5})
	Malhas.faiscas(x.mundo, c + Vector3(0, 0.6, 0), r, x.pal, {"qtd": 30, "vel": 10.0, "alto": 1.5})
	Malhas.poeira(x.mundo, c, r * 1.1, x.pal, {"qtd": 12, "cor": _cinza(x), "calor": 1.0})
	x.som("tecelao_queima", c, 7.0, 1.15)
	x.som("mg_chama", c, 1.0, 0.7)
	x.treme(c, 0.4)


# ---------------------------------------------------------------- invocar: pesca os Enfumados na névoa

static func _pesca(x: Cena) -> void:
	var lista: Array = []
	for i in 4:
		lista.append({"de": func() -> Vector3: return x.osso("roda_tear").origin, "ate": _ponta_viva(x, RODA_DE[i], true), "atraso": 0.1 * i, "larg": 0.8})
	Fios.fios(x.preparo, lista, x.pal, {"dura": x.tempo, "aceso": 0.6, "tiro": 0.25, "vibra": 0.15, "queima": 0.15})
	x.som("mg_tear", x.onde() + Vector3(0, 8, 0), 0.0, 0.7)


## As linhas sobem das quatro mãos e somem no alto; lá onde cada uma cai, sobe um Enfumado (boss.ao_bater).
static func _invocar(x: Cena) -> void:
	var lista: Array = []
	var meio := x.onde()
	for i in 4:
		var b: String = RODA_DE[i]
		var p := _ponta(x, b, true)
		var fora := Vector3(p.x - meio.x, 0, p.z - meio.z).normalized()
		lista.append({"de": _ponta_viva(x, b, true), "ate": p + fora * 9.0 + Vector3(0, 26.0, 0), "atraso": 0.04 * i, "larg": 1.2})
	Fios.fios(x.mundo, lista, x.pal, {"tiro": 0.24, "dura": 0.45, "aceso": 1.0, "vibra": 0.6, "queima": 0.45, "da_ponta": false, "larg": 0.13, "esvai": 1.0})
	Malhas.poeira(x.mundo, meio, 4.0, x.pal, {"qtd": 12, "cor": _cinza(x), "calor": 0.4})
	x.som("mg_fio", meio + Vector3(0, 8, 0), 3.0, 0.65)
	x.voz("voz", 6.0, 0.8)
	x.som("sombra", meio, 0.0, 0.7)
	x.treme(meio, 0.18)


# ---------------------------------------------------------------- fúria: a teia inteira pega fogo e volta para ele

static func _tece_a_fogueira(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var lista: Array = []
	for i in 4:
		for cima in ([false, true] if not C.baixa() else [false]):
			var b: String = RODA_DE[i]
			# cada mão estica os fios para o lado dela
			var ang: float = {"braco1": 0.55, "braco2": 1.75}[b.get_slice("_", 0)] + (0.62 if cima else 0.0)
			var ate := x.em_volta(ang * (1.0 if b.ends_with("d") else -1.0), 10.6)
			lista.append({"de": _ponta_viva(x, b, cima), "ate": ate + Vector3(0, 0.1, 0), "atraso": x.quadro(6.0) + 0.05 * lista.size(), "dura": x.tempo + 0.25 - x.quadro(6.0) - 0.05 * lista.size(), "larg": 0.9})
	var no := Fios.fios(x.mundo, lista, x.pal, {"tiro": 0.18, "aceso": 0.12, "vibra": 0.25, "queima": 0.45, "da_ponta": true, "larg": 0.13})
	if no != null:
		x.guarda("fios", no)
		x.ao_parar(no, func(n: Node) -> void: n.call(&"queimar"))
	var cai := maxf(0.4, x.tempo - x.quadro(9.0))
	x.depois(x.quadro(9.0), func() -> void:
		var t := Fios.teia(x.mundo, c, 11.0, x.pal, {"alto": 8.5, "abre": 0.3, "cai": cai, "dura": 0.12, "queima": 0.85, "voltas": 8.0})
		if t != null:
			x.ao_parar(t, func(n: Node) -> void:
				if not n.has_meta("foi"):
					n.queue_free())
			x.guarda("teia", t))
	x.som("mg_tear", c + Vector3(0, 7, 0), 3.0, 0.75)
	x.som("mg_fio", c + Vector3(0, 7, 0), 0.0, 0.6)


static func _furia(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var alto := c + Vector3(0, 7.0, 0)
	var fios := x.guardado("fios")
	if fios != null:
		fios.call(&"acende", 1.0, 0.2)
	var t := x.guardado("teia")
	if t != null:
		t.set_meta("foi", true)
	x.voz("furia", 10.0)
	x.som("mg_chama", c, 3.0, 0.8)
	x.treme(c, 0.4, 40.0)
	# o fogo nasce nas pontas, corre para o meio e, quando chega nele, sobe
	for i in 8:
		var p := x.em_volta(TAU * (i + 0.5) / 8.0, 10.2)
		Malhas.faiscas(x.mundo, p, 0.8, x.pal, {"qtd": 5, "vel": 6.0, "alto": 1.6})
	Malhas.poeira(x.mundo, c, 9.0, x.pal, {"qtd": 18, "tam": 3.4, "dura": 1.5, "sobe": 1.6, "anda": -5.0, "de": 9.5, "cor": _cinza(x), "calor": 1.0, "alfa": 0.5})
	x.depois(0.78, func() -> void:
		var k := x.no_chao(x.onde())
		Malhas.clarao(x.mundo, k, 8.0, x.pal, {"luz": 5.0, "dura": 0.5, "brilho": 0.9})
		Malhas.petalas(x.mundo, k, 5.4, 9.0, x.pal, {"pontas": "chama", "petalas": 7, "curva": 1.3, "dura": 0.8, "torce": 0.7, "corpo": 0.8})
		Malhas.faiscas(x.mundo, k + Vector3(0, 2.0, 0), 4.0, x.pal, {"qtd": 46, "vel": 13.0, "alto": 2.0})
		Malhas.poeira(x.mundo, k, 5.0, x.pal, {"qtd": 12, "tam": 4.4, "dura": 2.2, "sobe": 4.5, "anda": 3.0, "cor": _cinza(x).darkened(0.25), "calor": 1.0, "alfa": 0.55})
		x.treme(k, 0.6, 44.0)
		x.som("tecelao_queima", k, 10.0, 0.86)
		x.som("mg_chama", k, 3.0, 0.55))


## Em fúria os fios soltos das mãos queimam enquanto ele anda.
static func em_furia(x: Cena) -> void:
	var lista: Array = []
	for i in 2:
		var b: String = RODA_DE[(randi() % 2) * 2 + i]
		var balanca := Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2))
		lista.append({"de": _ponta_viva(x, b), "ate": func() -> Vector3: return _ponta(x, b) + balanca - Vector3(0, 3.4, 0), "atraso": 0.1 * i, "barriga": 0.5, "larg": 0.8})
	Fios.fios(x.mundo, lista, x.pal, {"tiro": 0.22, "dura": 0.15, "aceso": 0.9, "vibra": 0.3, "queima": 0.5, "larg": 0.12})
	Malhas.faiscas(x.mundo, x.osso("abdome").origin, 1.6, x.pal, {"qtd": 7, "vel": 3.0, "alto": 1.6})
	x.po("abdome", 0.5, {"cor": _cinza(x), "tam": 1.4, "qtd": 9, "vida": 1.0, "raio": 1.4, "cai": -1.6, "alfa": 0.4})


# ---------------------------------------------------------------- morte: o boneco cujos fios arrebentam, e o fogo leva o pano

## Quadro em que cada fio que o segura arrebenta (mortes_colossos.py).
const ARREBENTA := {"braco2_e": 30.0, "braco1_d": 46.0, "braco1_e": 62.0, "braco2_d": 62.0}

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var lista: Array = []
	for b: String in ARREBENTA:
		var p := _ponta(x, b, true)
		var fora := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
		var fim := x.quadro(ARREBENTA[b])
		for l in 2:
			lista.append({"de": _ponta_viva(x, b, l == 0), "ate": p + fora * (2.0 + 2.5 * l) + Vector3(0, 30.0, 0), "atraso": 0.03 * lista.size(), "dura": fim - 0.03 * lista.size() - 0.16, "larg": 1.1 - 0.35 * l})
		x.depois(fim, func() -> void:
			var q := _ponta(x, b, true)
			Malhas.faiscas(x.mundo, q, 0.6, x.pal, {"qtd": 12, "vel": 9.0, "dir": Vector3.UP * 0.8})
			x.som("tecelao_fio", q, 6.0, 1.2 - 0.12 * float(b.ends_with("d")))
			x.som("mg_tear", q, -4.0, 0.6)
			x.treme(q, 0.16))
	Fios.fios(x.mundo, lista, x.pal, {"tiro": 0.16, "aceso": 0.4, "vibra": 0.5, "queima": 0.5, "da_ponta": false, "larg": 0.15, "esvai": 1.0})
	x.voz("morte", 9.0)
	x.depois(x.quadro(71), func() -> void:
		Malhas.poeira(x.mundo, c, 4.6, x.pal, {"qtd": 16, "tam": 3.2, "dura": 1.5, "sobe": 1.0, "anda": 4.0, "cor": _cinza(x), "calor": 0.3})
		x.treme(c, 0.35)
		x.som("colosso_passo", c, 8.0, 1.05)
		x.som("sombra", c, 0.0, 0.6))
	# o fogo entra pelas pontas das patas e fecha no casulo
	var arde := x.quadro(66)
	var dura := 4.1
	x.pele("come_modo", 1)
	x.pele("come_largo", 7.0)
	x.pele("come_alto", 10.0)  # o bastante para chegar ao meio do casulo e à ponta da coroa
	x.pele("come_cor", x.pal["energia"])
	x.pele("come_fio", x.pal["nucleo"])
	x.pele_vai("come", 0.0, 1.0, dura, arde)
	x.pele_vai("apaga", 0.0, 1.0, 0.8, x.quadro(62))
	x.depois(arde, func() -> void:
		x.some_o_resto()
		x.som("tecelao_queima", c, 8.0, 0.8)
		C.luz(x.mundo, c + Vector3(0, 3.5, 0), x.pal["energia"], 9.0, 20.0, dura)
		Malhas.clarao(x.mundo, c, 4.6, x.pal, {"luz": 0.0, "dura": dura * 0.72, "brilho": 0.55, "escurece": 0.7})
		if is_instance_valid(x.chefe):
			Malhas.linguas(x.chefe, 2.7, 3.4, x.pal, {"qtd": 12, "tam": 3.0, "dura": 2.3, "ritmo": 0.7}))
	x.depois(arde + 1.1, func() -> void:
		if is_instance_valid(x.chefe):
			Malhas.linguas(x.chefe, 1.3, 3.8, x.pal, {"qtd": 9, "tam": 3.0, "dura": 2.5, "ritmo": 0.75})
		# o que sobra: chão chamuscado
		var carvao := {"nucleo": Color(0.1, 0.09, 0.09), "energia": Color(0.055, 0.05, 0.05), "borda": Color(0.02, 0.02, 0.02), "fumaca": x.pal["fumaca"], "acento": x.pal["energia"]}
		Malhas.clarao(x.mundo, c, 2.6, carvao, {"tinge": 1.0, "luz": 0.0, "dura": 5.0, "escurece": 0.9, "sobe": 0.03})
		x.som("mg_chama", c, 1.0, 0.55))
	for i in 7:
		x.depois(arde + 0.3 + 0.54 * i, func() -> void:
			var alt := 0.6 + 0.85 * i
			var q := c + Vector3(randf_range(-1.8, 1.8), alt, randf_range(-1.8, 1.8))
			Malhas.faiscas(x.mundo, q, 1.8, x.pal, {"qtd": 9, "vel": 5.0, "alto": 2.4})
			Malhas.poeira(x.mundo, x.no_chao(q), 2.6, x.pal, {"qtd": 5, "tam": 2.6, "dura": 2.0, "sobe": 5.5 + alt, "anda": 1.4, "de": 1.4, "cor": _cinza(x).darkened(0.35), "calor": 0.8, "alfa": 0.42}))
	# os carretéis da coroa se soltam do casulo queimado e ficam no chão, em brasa
	x.depois(arde + dura * 0.72, func() -> void:
		var pecas: Array = []
		for i in range(1, 6):
			var p := x.osso("fuso_%d" % i).origin
			var chao := x.no_chao(p)
			var fora := Vector3(p.x - c.x, 0, p.z - c.z).normalized()
			pecas.append({"malha": "fuso", "pos": chao, "acima": maxf(0.3, p.y - chao.y - 1.2), "esc": Vector3(1.9, 3.4, 1.9), "pende": fora * 0.6, "vem": Vector3.ZERO, "atraso": 0.09 * pecas.size(), "fica": 0.02, "fim": "solta", "descansa": 2.4,
					"vel": fora * randf_range(1.2, 2.4) + Vector3.UP * 2.0})
		Malhas.pecas(x.mundo, pecas, x.pal, {"materia": "fio", "calor": 0.8, "esfria": 2.2}))
	C.depois(x.mundo, arde + dura + 0.8, x.chefe.queue_free)


## Um Enfumado puxado do chão por uma linha que desce do céu (em qualquer lugar do mapa).
static func puxado(main: Node, p: Vector3, pal: Dictionary) -> void:
	Fios.fios(main, [{"de": p + Vector3(0, 0.6, 0), "ate": p + Vector3(randf_range(-3, 3), 22.0, randf_range(-3, 3))}], pal, {"tiro": 0.1, "dura": 0.35, "queima": 0.4, "vibra": 0.5, "esvai": 1.0})
	Malhas.jato(main, p, 1.0, 1.9, pal, {"dura": 0.6, "cor": Color(pal["fumaca"]).darkened(0.1), "calor": 0.5})
