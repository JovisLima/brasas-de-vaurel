## O Silêncio: os outros acendem, ele apaga. Antes de cada golpe a luz e o som somem em volta dele; o golpe é tinta preta com um
## fio frio no meio, e o que resta sobe e se desfaz. Garras que deixam quatro riscos no ar, a saia de sombra que abre rodando,
## mãos que sobem do chão, a cúpula muda, as lágrimas, o sopro e a noite aberta como cortina. (docs/vfx/colossos/conceito.md)
extends "res://scripts/vfx_golpes/base.gd"

## Voz e braço de cada golpe: [tom da voz do esforço, tom do vento do braço, chance da voz]; 0 = calado. Ver Cena.esforco.
const ESFORCO := {"garras": [1.1, 0.0], "garras_2": [0.0, 0.0], "manto": [0.95, 0.0, 0.9], "maos": [0.85, 0.0, 0.8], "onda_muda": [0.0, 0.0], "lagrimas": [1.2, 0.0, 1.0], "sopro": [0.0, 0.0],
	"invocar": [0.0, 0.0], "ato": [0.0, 0.0]}
## Cada passo dele no chão: [som, volume, tom, tom da pancada surda, força do tremor]. Ver passo().
const PASSO := ["sombra", -30.0, 0.6, 1.0, 0.0]  # flutua: não pisa

const Tinta = preload("res://scripts/vfx_tinta.gd")

const GOLES := 3  # mãos por jogador


static func prepara(x: Cena) -> void:
	match x.golpe:
		"garras", "garras_2":
			x.avisos()
			_ergue_a_garra(x)
		"manto":
			x.avisos()
			_fecha_o_manto(x)
		"maos":
			x.avisos({"beirada": 0.6})
			_mergulha_as_maos(x)
		"onda_muda":
			x.avisos({"forcas": [1.0]})
			_puxa_o_som(x)
		"lagrimas":
			x.avisos()
			_chora(x)
		"sopro":
			x.avisos({"forcas": [1.0, 0.0]})
			_enche_o_vazio(x)
		"invocar":
			_finca_no_ar(x)
		"ato":
			_desaba(x)
		_:
			x.avisos()


static func acerta(x: Cena) -> void:
	match x.golpe:
		"garras", "garras_2":
			_garras(x)
		"manto":
			_manto(x)
		"maos":
			_maos(x)
		"onda_muda":
			_onda_muda(x)
		"lagrimas":
			_lagrimas(x)
		"sopro":
			_sopro(x)
		"invocar":
			_invocar(x)
		"ato":
			_ato(x)
		_:
			Malhas.impacto(x.mundo, x.ponto(), x.raio(), x.pal)


## Rachadura fria: preta, com um resto de luz roxa no fundo; nunca chega ao branco.
static func _fria(x: Cena, op: Dictionary) -> Dictionary:
	return Malhas._com({"cor_miolo": (x.pal["aviso"] as Color).lightened(0.25), "cor_luz": (x.pal["aviso"] as Color).darkened(0.25), "cor_borda": x.pal["tinta_a"], "brilho": 0.5}, op)


## Tinta que escorre de uma parte dele por `por` s.
static func _pinga(x: Cena, osso: String, por: float, op: Dictionary = {}) -> void:
	x.po(osso, por, Malhas._com({"cor": x.pal.get("tinta_a", Color.BLACK), "tam": 1.5, "qtd": 16, "vida": 0.8, "raio": 0.45, "cai": 1.2, "alfa": 0.75}, op))


# ---------------------------------------------------------------- garras

static func _ergue_a_garra(x: Cena) -> void:
	var p := x.onde()
	x.som("sombra", p + Vector3(0, 8, 0), -6.0, 0.7)
	Tinta.escuro(x.mundo, x.no_chao(p + x.rumo() * 3.0), 8.5, x.pal, {"sobe": x.tempo * 0.9, "fica": 0.12, "some": 0.3, "forca": 0.4, "tira": 1.2})
	_pinga(x, x.de_lado("dedos"), x.tempo)


## Quatro riscos paralelos no caminho da garra: do alto, do lado do braço, até rente ao chão do outro lado. Ficam um instante
## parados no ar, e então estalam.
static func _garras(x: Cena) -> void:
	var f := x.rumo()
	var l := Vector3(-f.z, 0, f.x) * -x.lado  # o lado de onde vem a garra
	var pe := x.ponto()
	var lista: Array = []
	for i in 4:
		var k := float(i) - 1.5
		var de := pe + l * (4.6 - 0.5 * i) + f * (2.4 + 1.05 * i) + Vector3(0, 9.4 - 0.75 * i, 0)
		var por := pe + l * (1.6 - 0.3 * i) + f * (6.6 + 1.0 * k) + Vector3(0, 5.6 - 0.5 * i, 0)
		var ate := pe - l * (4.5 - 0.25 * absf(k)) + f * (3.5 + 0.95 * i) + Vector3(0, 0.5, 0)
		lista.append({"de": de, "por": por, "ate": ate, "larg": 0.62 - 0.07 * absf(k), "atraso": 0.022 * i, "torce": 0.5})
		if i % 2 == 0:
			lista.append({"de": de + Vector3(0, 0.5, 0), "por": por + Vector3(0, 0.7, 0) + f * 0.4, "ate": ate - l * 0.8, "larg": 0.05, "claro": 1.0, "atraso": 0.03 + 0.03 * i})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.09, "espera": 0.2, "vida": 0.55, "estala": 0.13})
	x.treme(pe, 0.16)
	x.som("silencio_corte", pe + f * 4.0 + Vector3(0, 4, 0), 8.0)
	C.depois(x.mundo, 0.13, func() -> void:
		x.som("silencio_corte", pe + f * 4.0, 2.0, 1.25)
		x.treme(pe, 0.3)
		# as quatro unhas raspam o chão em arco, do lado do braço para o outro
		for i in 4:
			var meio := 0.62 - 0.05 * absf(i - 1.5)
			Malhas.sulco(x.mundo, pe, f, 4.2 + 0.85 * i, -meio * x.lado, (meio + 0.08) * x.lado, 0.42, x.pal, _fria(x, {"abre": 0.09, "vida": 1.8, "atraso": 0.02 * i}))
		x.lascas(x.no_chao(pe + f * 5.0 - l * 2.0) + Vector3(0, 0.6, 0), 2.4, x.pal, {"forma": "gota", "qtd": 14, "tam": 0.26, "vel": 9.0, "dir": -l * 1.2, "vida": 1.0}))


# ---------------------------------------------------------------- manto

static func _fecha_o_manto(x: Cena) -> void:
	var p := x.no_chao(x.onde())
	x.som("sombra", p + Vector3(0, 5, 0), -4.0, 0.55)
	Tinta.escuro(x.mundo, p, 9.0, x.pal, {"sobe": x.tempo * 0.85, "fica": 0.2, "some": 0.4, "forca": 0.2, "tira": 1.4})
	# o pano se enrola nele: fios que vêm da beira do aviso e dão a volta no corpo
	var lista: Array = []
	var r: float = x.raio()
	var fecha := x.quadro(26)
	for i in 9:
		var a := TAU * i / 9.0 + randf() * 0.3
		var de := p + Vector3(cos(a), 0, sin(a)) * r * 0.95 + Vector3(0, 0.4, 0)
		var por := p + Vector3(cos(a + 1.1), 0, sin(a + 1.1)) * r * 0.75 + Vector3(0, 1.2, 0)
		var ate := p + Vector3(cos(a + 2.1), 0, sin(a + 2.1)) * 1.4 + Vector3(0, 2.4 + 2.6 * (i % 3), 0)
		lista.append({"de": de, "por": por, "ate": ate, "larg": 0.34 if i % 3 else 0.07, "atraso": fecha * 0.055 * i, "claro": 0.0 if i % 3 else 1.0})
	Tinta.pinceladas(x.preparo, lista, x.pal, {"dura": fecha * 0.45, "espera": 0.05, "vida": 0.3, "fio": 0.7, "sobe": 0.4})


## A saia abre rodando: duas camadas de pinceladas saem da cintura, em leque, no mesmo giro do corpo.
static func _manto(x: Cena) -> void:
	var p := x.onde()
	var r: float = x.raio()
	var b: float = x.zonas[0][Golpes.B]
	var lista: Array = []
	var giro := randf() * TAU
	for camada in 2:
		var n := C.n(20 if camada == 0 else 14)
		for i in n:
			var k := float(i) / n
			var a := giro - TAU * k + camada * 0.17
			var volta := -0.95 - 0.25 * camada  # o corpo gira para a direita dele
			var alto := 4.6 if camada == 0 else 2.9
			var longe := r * (1.0 if camada == 0 else 0.86) * randf_range(0.95, 1.04)
			var ponta := p + Vector3(cos(a + volta), 0, sin(a + volta)) * longe
			ponta.y = x.no_chao(ponta).y + (0.35 if camada == 0 else 1.1)
			lista.append({"de": p + Vector3(cos(a), 0, sin(a)) * 1.7 + Vector3(0, alto, 0),
				"por": p + Vector3(cos(a + volta * 0.35), 0, sin(a + volta * 0.35)) * longe * 0.72 + Vector3(0, alto * 0.95, 0), "ate": ponta,
				"larg": (1.15 if camada == 0 else 0.8) * randf_range(0.85, 1.15), "atraso": 0.1 * k + 0.03 * camada, "torce": 0.7, "vida": randf_range(0.8, 1.2)})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.14, "espera": 0.06, "vida": 0.5, "estala": 0.12, "fio": 0.75, "sobe": 1.3})
	var chao := x.no_chao(p)
	Malhas.onda(x.mundo, chao, Vector3.ZERO, b, r + 1.0, PI, x.pal, {"cor": (x.pal["tinta_b"] as Color).lightened(0.12), "altura": 1.3, "vel": 22.0, "fio": 0.0, "corpo": 0.55})
	# riscos curvos no chão, onde a barra do manto passou
	for i in 5:
		var a := giro + TAU * i / 5.0
		var u := Vector3(cos(a), 0, sin(a))
		var v := Vector3(cos(a - 0.6), 0, sin(a - 0.6))
		Malhas.fenda(x.mundo, x.no_chao(p + u * (b + 0.6)), x.no_chao(p + v * (r - 0.4)), 0.5, x.pal, _fria(x, {"vida": 1.5, "abre": 0.12, "atraso": 0.04 * i}))
	x.som("sombra", p + Vector3(0, 3, 0), 4.0, 0.8)
	x.som("silencio_corte", p, 8.0, 0.72)
	x.treme(p, 0.4)


# ---------------------------------------------------------------- mãos

static func _mergulha_as_maos(x: Cena) -> void:
	var p := x.onde()
	x.som("sombra", p + Vector3(0, 6, 0), -4.0, 0.6)
	var toca := x.quadro(24)
	x.depois(toca, func() -> void:
		var poca := x.no_chao((x.osso("mao_d").origin + x.osso("mao_e").origin) * 0.5)
		Malhas.poca(x.mundo, poca, 3.4, x.pal, {"vida": x.tempo + 1.6, "abre": 0.3, "seca": 0.8, "bolhas": 0.0, "calor": 0.0})
		Malhas.coroa(x.mundo, poca, 2.2, x.pal, {"alto": 1.5, "abre": 0.25, "vida": 0.6, "calor": 0.0, "linguas": 0.9, "largura": 0.5})
		x.som("lodo", poca, -2.0, 0.6)
		x.treme(poca, 0.2))
	for i in x.zonas.size():
		var onde := x.ponto(i)
		var bate := x.tempo + x.atraso(i)
		var sobe := maxf(0.05, bate - 0.62)
		C.depois(x.mundo_do_aviso(), sobe, func() -> void:
			Tinta.escuro(x.mundo, onde, x.raio(i) * 1.7, x.pal, {"sobe": 0.3, "fica": 0.35, "some": 0.4, "forca": 0.7, "tira": 0.9, "altura": 1.5})
			Tinta.mao(x.mundo_do_aviso(), onde, x.raio(i) * 0.98, x.pal, {"fecha": bate - sobe - 0.05, "sobe": 0.34, "rumo": x.rumo(i).rotated(Vector3.UP, 0.6 * (i % 3 - 1))})
			x.som("sombra", onde, -6.0, 1.3))


static func _maos(x: Cena) -> void:
	for i in x.zonas.size():
		var onde := x.ponto(i)
		C.depois(x.mundo, x.atraso(i), func() -> void:
			var r := x.raio(i)
			x.lascas(onde + Vector3(0, 1.0, 0), r, x.pal, {"forma": "gota", "qtd": 10, "tam": 0.24, "vel": 7.0, "vida": 0.9})
			var lista: Array = []
			for j in 5:
				var a := TAU * j / 5.0 + randf()
				var u := Vector3(cos(a), 0, sin(a))
				lista.append({"de": onde + u * r * 0.5 + Vector3(0, 2.6, 0), "por": onde + u * r * 1.5 + Vector3(0, 3.6, 0), "ate": onde + u * r * 1.9 + Vector3(0, 0.6, 0), "larg": 0.28})
			Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.1, "espera": 0.03, "vida": 0.4})
			x.som("silencio_baque", onde, 3.0, 1.3)
			x.som("sombra", onde, 1.0, 0.9)
			x.treme(onde, 0.32, 16.0))


# ---------------------------------------------------------------- onda muda

## Rege: os fios de som saem da beira do círculo e sobem até as mãos dele; o mundo vai ficando abafado e escuro.
static func _puxa_o_som(x: Cena) -> void:
	var p := x.no_chao(x.onde())
	var r: float = x.raio()
	x.som("silencio_vazio", p + Vector3(0, 6, 0), 10.0, 2.05 / maxf(0.5, x.tempo))  # suga até o instante em que ele solta
	Tinta.escuro(x.mundo, p, r * 1.15, x.pal, {"sobe": x.tempo * 0.95, "fica": 0.25, "some": 0.9, "forca": 0.5, "tira": 1.0, "altura": 7.0})
	Fx.abafar(p, x.tempo * 0.92, 0.45, 1.1)
	var topo := p + Vector3(0, x.altura() * 1.16, 0)
	var lista: Array = []
	var ate_quando := x.quadro(54)
	var n := C.n(22)
	for i in n:
		var a := TAU * i * 0.381966  # de volta em volta, nunca dois vizinhos juntos
		var u := Vector3(cos(a), 0, sin(a))
		var de := x.no_chao(p + u * r * randf_range(0.8, 1.0)) + Vector3(0, 0.3, 0)
		var lado := Vector3(-u.z, 0, u.x)
		lista.append({"de": de, "por": p + u * r * 0.45 + lado * 3.0 + Vector3(0, 1.5, 0), "ate": topo + Vector3(randf_range(-0.6, 0.6), randf_range(-0.5, 0.5), randf_range(-0.6, 0.6)),
			"larg": 0.075 if i % 3 else 0.32, "claro": 1.0 if i % 3 else 0.0, "atraso": x.quadro(12) + (ate_quando - x.quadro(12)) * i / n, "torce": 1.0})
	Tinta.pinceladas(x.preparo, lista, x.pal, {"dura": 0.5, "espera": 0.0, "vida": 0.3, "sobe": 0.0, "fio": 0.8, "seca": 0.5})
	# o som que ele segura entre as mãos: uma bola de noite que cresce
	var bola := MeshInstance3D.new()
	bola.mesh = Malhas._roda(28, 14)
	var m := Tinta._mat("cupula", x.pal, {})
	m.set_shader_parameter("vida", 90.0)
	m.set_shader_parameter("raio", 1.0)
	m.set_shader_parameter("alto", 1.0)
	m.set_shader_parameter("t", 0.4)
	bola.material_override = m
	bola.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var par := Node3D.new()
	x.preparo.add_child(par)
	par.add_child(bola)
	var baixo := bola.duplicate() as MeshInstance3D
	baixo.rotation.x = PI
	par.add_child(baixo)
	par.scale = Vector3.ONE * 0.01
	var id := par.get_instance_id()
	var acerta_o_lugar := func(k: float) -> void:
		var no := instance_from_id(id) as Node3D
		if no != null and is_instance_valid(x.chefe):
			no.global_position = (x.osso("dedos_d").origin + x.osso("dedos_e").origin) * 0.5 + Vector3(0, 1.2, 0)
			no.scale = Vector3.ONE * maxf(0.01, k)
	var tw := par.create_tween()
	tw.tween_interval(x.quadro(22))
	tw.tween_method(acerta_o_lugar, 0.05, 1.7, maxf(0.05, x.tempo - x.quadro(27))).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	tw.tween_method(acerta_o_lugar, 1.7, 0.1, x.quadro(5)).set_ease(Tween.EASE_IN)


static func _onda_muda(x: Cena) -> void:
	var p := x.no_chao(x.onde())
	var r: float = x.raio()
	Tinta.cupula(x.mundo, p, r, x.pal)
	# na beira a tinta se solta em línguas que se deitam para fora
	C.depois(x.mundo, 0.17, func() -> void:
		var lista: Array = []
		var n := C.n(20)
		for i in n:
			var a := TAU * (i + randf_range(-0.42, 0.42)) / n
			var u := Vector3(cos(a), 0, sin(a))
			var volta := Vector3(-u.z, 0, u.x)
			var pe := x.no_chao(p + u * r * 0.95)
			var tam := lerpf(0.5, 2.1, pow(randf(), 1.8))
			lista.append({"de": pe + Vector3(0, 0.1, 0), "por": pe + u * 0.8 * tam + volta * 0.7 * tam + Vector3(0, 2.7 * tam, 0), "ate": pe + u * 2.9 * tam + volta * 2.6 * tam + Vector3(0, 0.6 * tam, 0),
				"larg": 0.6 * tam, "atraso": randf() * 0.09, "torce": randf_range(-0.8, 0.8), "vida": randf_range(0.7, 1.2)})
		Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.18, "espera": 0.02, "vida": 0.6, "fio": 0.7, "sobe": 1.6}))
	x.treme(p, 0.75, 34.0)
	# só o baque no peito de quem está perto; quando o som volta, um sino longe
	x.som("silencio_baque", p, 13.0, 0.8)
	C.depois(x.mundo, 0.75, func() -> void: x.som("sino_gongo", p + Vector3(0, 6, 0), -6.0, 0.5))


# ---------------------------------------------------------------- lágrimas

static func _chora(x: Cena) -> void:
	var p := x.onde()
	x.som("sombra", p + Vector3(0, 9, 0), -5.0, 0.85)
	_pinga(x, "cabeca", x.quadro(30), {"tex": "gota", "tam": 0.5, "qtd": 14, "cai": 11.0, "vida": 0.9, "raio": 0.5, "alfa": 0.95} if ResourceLoader.exists("res://assets/efeitos/gota.png") else {"cai": 9.0, "tam": 0.8})
	Tinta.escuro(x.mundo, x.no_chao(p), 8.0, x.pal, {"sobe": x.tempo * 0.8, "fica": 0.3, "some": 0.6, "forca": 0.4, "tira": 1.0})


static func _lagrimas(x: Cena) -> void:
	x.som("sombra", x.onde() + Vector3(0, 11, 0), 0.0, 1.5)
	for i in x.zonas.size():
		var onde := x.ponto(i)
		var bate := x.atraso(i)
		Tinta.lagrima(x.mundo, onde, x.raio(i), x.pal, {"cai": minf(0.42, bate), "atraso": maxf(0.0, bate - 0.42)})
		C.depois(x.mundo, bate, func() -> void:
			x.som("mg_respingo", onde, 0.0, 0.7)
			x.treme(onde, 0.18, 14.0))


# ---------------------------------------------------------------- sopro

static func _enche_o_vazio(x: Cena) -> void:
	var p := x.onde()
	var f := x.rumo()
	x.som("silencio_vazio", p + Vector3(0, 9, 0), 8.0, 2.05 / maxf(0.5, x.tempo))
	Tinta.escuro(x.mundo, x.no_chao(p + f * 5.0), 10.0, x.pal, {"sobe": x.tempo * 0.9, "fica": 0.8, "some": 0.7, "forca": 0.5, "tira": 1.5})
	# o ar da faixa inteira é puxado para dentro do capuz
	var boca := x.osso("cabeca").origin + Vector3(0, 1.2, 0) + f * 0.8
	var lista: Array = []
	var puxa := x.quadro(36)
	for i in 12:
		var k := float(i) / 11.0
		var lado := Vector3(-f.z, 0, f.x) * (1.0 if i % 2 else -1.0)
		var de := x.no_chao(x.ponto() + f * lerpf(3.0, 15.0, fposmod(k * 2.6, 1.0)) + lado * randf_range(0.6, 2.4)) + Vector3(0, 0.4, 0)
		lista.append({"de": de, "por": de.lerp(boca, 0.4) + lado * 1.6 + Vector3(0, -1.0, 0), "ate": boca, "larg": 0.07 if i % 3 else 0.26, "claro": 1.0 if i % 3 else 0.0, "atraso": x.quadro(8) + (puxa - x.quadro(18)) * k})
	Tinta.pinceladas(x.preparo, lista, x.pal, {"dura": 0.4, "espera": 0.0, "vida": 0.2, "sobe": 0.0, "fio": 0.8})


static func _sopro(x: Cena) -> void:
	var f := x.rumo()
	var z: PackedFloat32Array = x.zonas[0]
	var pe := x.ponto()
	var comp: float = z[Golpes.A]
	var boca := x.osso("cabeca").origin + f * 1.2 + Vector3(0, 0.6, 0)
	var bate := x.no_chao(pe + f * 1.5)
	var fim := x.no_chao(pe + f * (comp + 0.6)) + Vector3(0, 0.8, 0)
	var corre := comp / maxf(1.0, z[Golpes.VEL])
	Tinta.sopro(x.mundo, boca, bate + Vector3(0, 0.2, 0), fim, x.pal, {"corre": corre, "dura": 0.85, "grosso": Vector2(0.65, 1.5)})
	Malhas.fenda(x.mundo, x.no_chao(pe + f * 0.5), x.no_chao(pe + f * comp), 1.3, x.pal, _fria(x, {"vida": 2.6, "abre": corre}))
	# o jato é um feixe: pinceladas compridas correm com ele, cada uma por um caminho, e respingos soltos saltam das beiras
	var ao_lado := Vector3(-f.z, 0, f.x)
	var lista: Array = []
	for i in 9:
		var k := randf_range(-1.0, 1.0)
		var longe := comp * randf_range(0.72, 1.06)
		lista.append({"de": boca + ao_lado * k * 0.4, "por": bate + ao_lado * k * randf_range(0.2, 1.8) + Vector3(0, randf_range(-0.6, 1.4), 0),
			"ate": x.no_chao(pe + f * longe + ao_lado * k * 2.6) + Vector3(0, randf_range(0.2, 1.3), 0), "larg": randf_range(0.35, 0.85), "torce": randf_range(-0.9, 0.9), "atraso": randf() * 0.12, "vida": randf_range(0.7, 1.2)})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": corre * 1.1, "espera": 0.42, "vida": 0.5, "fio": 0.7, "sobe": 1.2})
	lista = []
	for i in C.n(16):
		var k := randf_range(0.12, 1.0)
		var lado := ao_lado * (1.0 if randf() < 0.5 else -1.0)
		var de := x.no_chao(pe + f * comp * k) + lado * randf_range(0.4, 1.2) + Vector3(0, 0.3, 0)
		var tam := randf_range(0.35, 1.25)
		lista.append({"de": de, "por": de + lado * 1.1 * tam + f * 1.5 * tam + Vector3(0, 2.3 * tam, 0), "ate": de + lado * randf_range(1.2, 2.6) * tam + f * 3.6 * tam + Vector3(0, 0.4 * tam, 0),
			"larg": 0.42 * tam, "atraso": corre * k + randf() * 0.35, "torce": randf_range(-0.8, 0.8), "vida": randf_range(0.6, 1.1)})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.16, "espera": 0.03, "vida": 0.45, "fio": 0.5})
	C.depois(x.mundo, corre * 0.9, func() -> void:
		x.lascas(fim, 2.2, x.pal, {"forma": "gota", "qtd": 14, "tam": 0.34, "vel": 10.0, "dir": f * 1.4, "vida": 1.0}))
	x.som("mg_mare_lodo", pe + f * 4.0, 2.0, 0.6)
	x.voz("voz", 9.0, 0.7)
	x.som("silencio_baque", pe + f * 5.0, 7.0, 1.1)
	for i in 4:
		C.depois(x.mundo, 0.2 * i, func() -> void: x.treme(pe + f * 5.0, 0.34 - 0.05 * i))


# ---------------------------------------------------------------- invocar

static func _finca_no_ar(x: Cena) -> void:
	var p := x.onde()
	x.som("sombra", p + Vector3(0, 8, 0), -2.0, 0.9)
	Tinta.escuro(x.mundo, x.no_chao(p), 9.0, x.pal, {"sobe": x.tempo * 0.9, "fica": 0.5, "some": 0.6, "forca": 0.45, "tira": 1.2})
	# o rasgo pequeno que as garras abrem entre elas, antes de puxar
	x.depois(x.quadro(14), func() -> void:
		var no := x.nas_maos("dedos_d", "dedos_e", -2.2)
		x.ao_parar(no, func(n: Node) -> void: n.queue_free())
		Tinta.rasgo(no, no.global_position, x.pal, {"tam": Vector2(2.4, 4.6), "abre": x.quadro(20), "dura": 9.0, "beira": false}))


static func _invocar(x: Cena) -> void:
	x.voz("voz", 7.0, 0.86)
	x.som("silencio_corte", x.onde() + Vector3(0, 6, 0), 5.0, 0.6)
	for i in x.zonas.size():
		var onde := x.ponto(i)
		var mao := x.osso("dedos_d" if i % 2 == 0 else "dedos_e").origin
		Tinta.rasgo(x.mundo, onde, x.pal, {"tam": Vector2(3.6, 8.4), "abre": 0.28, "dura": 1.5, "fecha": 0.45})
		Tinta.pinceladas(x.mundo, [{"de": mao, "por": mao.lerp(onde, 0.5) + Vector3(0, 3.0, 0), "ate": onde + Vector3(0, 3.4, 0), "larg": 0.5},
				{"de": mao, "por": mao.lerp(onde, 0.5) + Vector3(0, 1.0, 0), "ate": onde + Vector3(0, 1.4, 0), "larg": 0.3, "atraso": 0.03}], x.pal, {"dura": 0.12, "espera": 0.1, "vida": 0.4})
		Malhas.poca(x.mundo, onde, 2.0, x.pal, {"vida": 2.4, "abre": 0.3, "seca": 1.0, "bolhas": 0.0, "calor": 0.0})
		x.som("sombra", onde, 0.0, 1.35)
	x.treme(x.onde(), 0.35)


# ---------------------------------------------------------------- troca de ato

static func _desaba(x: Cena) -> void:
	var p := x.no_chao(x.onde())
	x.som("sombra", p, 2.0, 0.4)
	Fx.abafar(p, x.quadro(24), x.tempo - x.quadro(24), 0.5)
	Tinta.escuro(x.mundo, p, 17.0, x.pal, {"sobe": x.quadro(26), "fica": x.tempo - x.quadro(26), "some": 0.5, "forca": 0.9, "tira": 3.0, "altura": 7.0})
	x.depois(x.quadro(22), func() -> void:
		Malhas.poca(x.mundo, p, 6.0, x.pal, {"vida": 2.6, "abre": 0.45, "seca": 1.0, "bolhas": 0.0, "calor": 0.0})
		x.treme(p, 0.3))


## O manto se ergue de dentro da poça: pinceladas sobem em volta dele como uma flor preta e se deitam para fora.
static func _ato(x: Cena) -> void:
	var p := x.no_chao(x.onde())
	var lista: Array = []
	for camada in 3:
		var n := C.n([12, 16, 20][camada])
		for i in n:
			var a := TAU * (i + 0.5 * camada) / n + randf_range(-0.08, 0.08)
			var u := Vector3(cos(a), 0, sin(a))
			var longe: float = [5.0, 9.0, 13.5][camada] * randf_range(0.9, 1.12)
			var alto: float = [15.0, 10.0, 5.5][camada]
			var ponta := x.no_chao(p + u * longe)
			lista.append({"de": p + u * 1.6 + Vector3(0, 0.3, 0), "por": p + u * longe * 0.45 + Vector3(0, alto * 1.25, 0), "ate": ponta + Vector3(0, [6.0, 2.4, 0.3][camada], 0),
				"larg": [0.9, 0.85, 0.75][camada] * randf_range(0.8, 1.2), "atraso": 0.05 * camada + randf() * 0.04, "torce": randf_range(-0.9, 0.9), "vida": randf_range(0.8, 1.3)})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.22, "espera": 0.12, "vida": 0.8, "estala": 0.2, "sobe": 2.4})
	for i in 7:
		var a := TAU * i / 7.0 + randf_range(-0.2, 0.2)
		var u := Vector3(cos(a), 0, sin(a))
		Malhas.fenda(x.mundo, x.no_chao(p + u * 2.0), x.no_chao(p + u * randf_range(9.0, 14.0)), 0.9, x.pal, _fria(x, {"vida": 3.2, "abre": 0.25}))
	Malhas.onda(x.mundo, p, Vector3.ZERO, 3.0, 15.0, PI, x.pal, {"cor": (x.pal["tinta_b"] as Color).lightened(0.1), "altura": 2.2, "vel": 18.0, "fio": 0.0, "corpo": 0.6})
	x.som("silencio_baque", p, 14.0, 0.86)
	x.voz("furia", 10.0)
	x.som("sino_gongo", p + Vector3(0, 8, 0), 0.0, 0.6)
	x.treme(p, 0.9, 45.0)


## Do segundo ato em diante a tinta não para de subir da barra do manto, enrolada nele.
static func em_furia(x: Cena) -> void:
	var lista: Array = []
	var c := x.no_chao(x.onde())
	var a := randf() * TAU
	for i in 4:
		a += TAU / 4.0 + randf_range(-0.3, 0.3)
		var alto := randf_range(4.5, 7.5)
		var ponto := func(ang: float, r: float, y: float) -> Vector3: return c + Vector3(cos(ang) * r, y, sin(ang) * r)
		lista.append({"de": ponto.call(a, 3.2, 0.3), "por": ponto.call(a + 0.8, 5.0, alto * 0.4), "ate": ponto.call(a + 1.7, 2.8, alto), "larg": randf_range(0.28, 0.5), "torce": randf_range(-0.8, 0.8), "atraso": 0.14 * i})
	Tinta.pinceladas(x.mundo, lista, x.pal, {"dura": 0.55, "espera": 0.2, "vida": 1.2, "estala": 0.2, "sobe": 1.4})


# ---------------------------------------------------------------- o sino reforjado rasga o véu

## Cada toque do Sino-Brasa chega nele e arranca tiras do véu ("toque"); no último, o véu inteiro se rasga ("rompe").
static func acontece(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var luz := C.paleta(Color(1.0, 0.7, 0.3))
	var rompe := x.golpe == "rompe"
	_toque(x, c, luz, 2 if rompe else 0)
	x.voz("voz", 8.0 if rompe else 3.0, 0.9 if rompe else 1.1)
	var tiras: Array = []
	var n := C.n(14 if rompe else 7)
	for i in n:
		var a := TAU * i / n + randf_range(-0.2, 0.2)
		var u := Vector3(cos(a), 0, sin(a))
		var alto := randf_range(2.0, 8.5)
		var de := c + u * randf_range(1.6, 2.6) + Vector3(0, alto, 0)
		tiras.append({"de": de, "por": de + u * randf_range(1.4, 2.6) + Vector3(0, 1.2, 0), "ate": de + u.rotated(Vector3.UP, 0.7) * randf_range(3.0, 5.5) * (1.4 if rompe else 1.0) + Vector3(0, randf_range(-1.5, 2.5), 0),
				"larg": randf_range(0.4, 0.95), "torce": randf_range(-1.4, 1.4), "claro": 0.3 if i % 3 == 0 else 0.0, "atraso": randf_range(0.0, 0.12), "vida": randf_range(0.7, 1.2)})
	Tinta.pinceladas(x.mundo, tiras, Malhas._com(x.pal, {"aviso": luz["energia"], "nucleo": luz["nucleo"]}), {"dura": 0.16, "espera": 0.08, "vida": 0.9, "estala": 0.8, "sobe": -1.5})
	Malhas.faiscas(x.mundo, c + Vector3(0, 5.0, 0), 3.0, luz, {"qtd": 30 if rompe else 12, "vel": 9.0, "alto": 0.8, "largo": 0.1, "vida": 0.8})
	if rompe:
		x.som("silencio_corte", c + Vector3(0, 5, 0), 8.0, 0.75)
		Malhas.poeira(x.mundo, c, 6.0, x.pal, {"qtd": 16, "tam": 3.0, "dura": 1.5, "cor": Color(x.pal["tinta_b"]).darkened(0.3), "calor": 0.7, "alfa": 0.6})


# ---------------------------------------------------------------- morte: o sino volta a soar, e cada toque arranca um pedaço dele

## Quadros em que o sino toca. No último o manto já está vazio no chão.
const TOQUES := [14.0, 44.0, 74.0, 106.0]

static func morre(x: Cena) -> void:
	var c := x.no_chao(x.onde())
	var luz := C.paleta(Color(1.0, 0.7, 0.3))
	x.voz("morte", 11.0)
	x.som("sombra", c + Vector3(0, 6, 0), 1.0, 0.45)
	x.pele("come_modo", 2)
	x.pele("come_alto", 9.0)
	x.pele("come_cor", luz["energia"])
	x.pele("come_fio", luz["nucleo"])
	x.pele_vai("apaga", 0.0, 1.0, 1.0, x.quadro(40))
	for i in TOQUES.size():
		x.depois(x.quadro(TOQUES[i]), func() -> void: _toque(x, c, luz, i))
	# a claridade entra por cima e desce até a barra do manto
	var t0 := x.quadro(60)
	x.pele_vai("come", 0.0, 1.0, 3.1, t0)
	x.depois(t0, func() -> void: x.some_o_resto())
	# o preto se solta em pinceladas que sobem e viram luz
	for i in 13:
		x.depois(t0 + 0.2 * i, func() -> void:
			var lista: Array = []
			var alto := lerpf(6.5, 0.6, minf(1.0, i / 7.0))
			for k in (3 if not C.baixa() else 2):
				var a := randf() * TAU
				var u := Vector3(cos(a), 0, sin(a))
				var de := c + x.frente() * 0.8 + u * randf_range(0.4, 2.4) + Vector3(0, alto * randf_range(0.6, 1.1), 0)
				lista.append({"de": de, "por": de + u * randf_range(1.5, 3.0) + Vector3(0, 2.0, 0), "ate": de + u.rotated(Vector3.UP, 0.9) * randf_range(0.6, 2.2) + Vector3(0, randf_range(4.5, 8.0), 0),
						"larg": randf_range(0.35, 0.75), "torce": randf_range(-1.2, 1.2), "claro": 0.35 if k == 0 else 0.0, "atraso": 0.05 * k, "vida": randf_range(0.9, 1.4)})
			Tinta.pinceladas(x.mundo, lista, Malhas._com(x.pal, {"aviso": luz["energia"], "nucleo": luz["nucleo"]}), {"dura": 0.3, "espera": 0.1, "vida": 0.9, "estala": 0.7, "sobe": 4.0})
			if i % 2 == 0:
				Malhas.faiscas(x.mundo, c + x.frente() * 0.8 + Vector3(0, alto * 0.7, 0), 2.2, luz, {"qtd": 8, "vel": 3.5, "alto": 2.6}))
	C.depois(x.mundo, t0 + 3.6, x.chefe.queue_free)


static func _toque(x: Cena, c: Vector3, luz: Dictionary, i: int) -> void:
	var forca: float = [0.35, 0.55, 0.75, 1.0][i]
	var r: float = [7.0, 10.0, 14.0, 20.0][i]
	Malhas.friso(x.mundo, c, r, luz, {"vel": 13.0, "dura": 1.6 + 0.3 * i, "brilho": 0.6 + 0.5 * forca})
	Malhas.aneis(x.mundo, [{"pos": c + Vector3(0, 0.6, 0), "eixo": Vector3.UP, "de": 1.5, "ate": r * 0.9, "vida": 0.9}, {"pos": c + Vector3(0, 4.0, 0), "eixo": Vector3.UP, "de": 1.0, "ate": r * 0.6, "vida": 0.8, "atraso": 0.1}],
			luz, {"vel": 1.0, "cinta": 1.0, "corpo": 0.35 + 0.3 * forca})
	Malhas.clarao(x.mundo, c, r * 0.5, luz, {"luz": 3.0 + 3.0 * forca, "dura": 0.9, "brilho": 0.35 + 0.35 * forca, "escurece": 0.3})
	x.som("sino", c + Vector3(0, 5, 0), -4.0 + 9.0 * forca, 0.92)
	x.som("sino_gongo", c + Vector3(0, 5, 0), -8.0 + 12.0 * forca, 1.0)
	x.treme(c, 0.5 * forca, 50.0)
	if i == TOQUES.size() - 1:
		Malhas.vibra(x.mundo, c, 16.0, luz, {"figura": 4.0, "passo": 0.5, "dura": 2.6, "vel": 13.0})
		# a claridade escapa para o alto em riscos finos
		var riscos: Array = []
		for k in (18 if not C.baixa() else 9):
			var a := TAU * k * 0.382
			var de := c + x.frente() * 0.8 + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 3.2)
			riscos.append({"de": de, "por": de + Vector3(randf_range(-0.6, 0.6), 9.0, randf_range(-0.6, 0.6)), "ate": de + Vector3(randf_range(-0.4, 0.4), randf_range(15.0, 28.0), randf_range(-0.4, 0.4)),
					"larg": randf_range(0.14, 0.42), "claro": 1.0, "atraso": 0.05 * k, "vida": randf_range(0.8, 1.5)})
		Tinta.pinceladas(x.mundo, riscos, Malhas._com(x.pal, {"aviso": luz["energia"], "nucleo": luz["nucleo"]}), {"dura": 0.45, "espera": 0.25, "vida": 1.0, "estala": 1.2, "sobe": 5.0})
