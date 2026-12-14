## Vila no estilo da arte conceitual (arte-mapa/conceito_vila.png), só com peças CC0 do jogo e formas
## simples: praça calçada em volta do patamar do Sino-Brasa, ruas de pedra dos portões até a praça,
## casas de pedra e reboco com telhado de terracota em volta da praça, torres de pedra com braseiro na
## muralha e, no portão principal, uma estrada calçada com mureta, tochas e névoa rasteira.
## É tudo cenário: não muda regra nenhuma. As casas desviam sozinhas de tudo o que já tem lugar
## (forja, altar, mercadores, moradores resgatados, Sala dos Ofícios, bases de torre...).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Visual = preload("res://scripts/visual.gd")

const PRACA_RAIO := 9.5
## Portão principal: o do Bosque Alto (índice 0 em AREAS, 45°), o que fica de frente para a câmera.
const PORTAO_PRINCIPAL := 0
## Estrada calçada do portão principal: até onde vai, a partir do centro.
const ESTRADA_FIM := 56.0
const ESTRADA_LARGURA := 4.8
## Tinta que tira o tom pêssego do kit de castelo e deixa a pedra cinza-quente da arte.
const TINTA_PEDRA := Color(0.58, 0.68, 0.86)
const PEDRA := Color(0.58, 0.55, 0.5)
const MADEIRA := Color(0.34, 0.22, 0.13)
const REBOCO := [Color(0.9, 0.82, 0.66), Color(0.86, 0.75, 0.58), Color(0.93, 0.87, 0.75)]
const TELHA := [Color(0.72, 0.31, 0.16), Color(0.64, 0.26, 0.14), Color(0.78, 0.41, 0.2)]
const JANELA := Color(1.0, 0.72, 0.38)

## Onde podem ficar as casas: [ângulo em graus, distância do centro, tipo]. Ficam nos quatro setores
## entre os portões (que estão nas diagonais); as que caem em cima de algo são puladas.
const LUGARES := [
	[268, 15.5, "dupla"], [290, 14.8, "pequena"], [248, 14.8, "pequena"],
	[8, 15.5, "dupla"], [345, 15.5, "pequena"],
	[172, 16.5, "comprida"],
	[104, 16.3, "pequena"],
]
const TIPOS := {
	"pequena": {"largura": 3.6, "fundo": 3.4, "andares": 1},
	"dupla": {"largura": 4.2, "fundo": 3.8, "andares": 2},
	"comprida": {"largura": 5.8, "fundo": 3.4, "andares": 1},
}
## Bancas de feira com toldo listrado, na beira da praça.
const BANCAS := [[200, 11.0], [340, 11.2], [120, 11.0], [20, 11.4]]

var main
var casas: Array = []  # [{"pos", "giro", "tipo"}]
var _nevoa: Array = []  # [{"no", "base", "fase", "alfa"}]
var _mat_nevoa: StandardMaterial3D
var _t := 0.0
static var _mat_calcada: StandardMaterial3D


func dir_principal() -> Vector3:
	var a := deg_to_rad(float(main.AREAS[PORTAO_PRINCIPAL]["angulo"]))
	return Vector3(cos(a), 0, sin(a))


## Monta tudo. Chamado depois da muralha e antes dos recursos e do cenário (que desviam das casas).
func montar() -> void:
	_calcamento()
	_escolher_casas()
	for c in casas:
		_casa(c["pos"], c["giro"], c["tipo"], casas.find(c))
	_bancas()
	_torres_da_muralha()
	for ar in main.AREAS:
		var g := deg_to_rad(float(ar["angulo"]))
		_estrada(Vector3(cos(g), 0, sin(g)))
	_nevoa_do_portao()


## Pontos que o resto do cenário (e os moradores) deve evitar: o meio e os cantos de cada casa e banca.
func pontos_ocupados() -> Array:
	var r: Array = []
	for c in casas:
		var p: Vector3 = c["pos"]
		r.append(p)
		if c["tipo"] != "banca":
			var t: Dictionary = TIPOS[c["tipo"]]
			var b := Basis(Vector3.UP, float(c["giro"]))
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					r.append(p + b * Vector3(sx * float(t["largura"]) * 0.32, 0, sz * float(t["fundo"]) * 0.32))
	return r


## Se o ponto está numa das ruas de pedra que vão dos portões até a praça.
func na_rua(pos: Vector3, folga: float) -> bool:
	for ar in main.AREAS:
		var g := deg_to_rad(float(ar["angulo"]))
		var dg := Vector3(cos(g), 0, sin(g))
		if dg.dot(pos) > 0.0 and absf(dg.cross(pos).y) < folga:
			return true
	return false


# ---------------------------------------------------------------- chão

## Textura de calçamento: pedras (células) com rejunte escuro, feita aqui mesmo.
static func material_calcada() -> StandardMaterial3D:
	if _mat_calcada != null:
		return _mat_calcada
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR
	ruido.frequency = 0.032
	ruido.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	ruido.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	ruido.cellular_jitter = 0.85
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = ruido
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(0.2, 0.18, 0.17))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(0.72, 0.7, 0.68))
	g.add_point(0.12, Color(0.3, 0.28, 0.26))
	g.add_point(0.24, Color(0.56, 0.54, 0.52))
	t.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.albedo_color = Color(0.95, 0.93, 0.92)
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.24
	Visual.estilizar(m)
	_mat_calcada = m
	return m


func _calcamento() -> void:
	# praça: meio-fio de pedra mais escura e o calçamento por cima
	var meio_fio := Util.mesh(self, Util.cyl(PRACA_RAIO + 0.45, PRACA_RAIO + 0.55, 0.08, 48), Color(0.42, 0.39, 0.35), Vector3(0, 0.04, 0))
	meio_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var praca := MeshInstance3D.new()
	praca.mesh = Util.cyl(PRACA_RAIO, PRACA_RAIO, 0.1, 48)
	praca.material_override = material_calcada()
	praca.position = Vector3(0, 0.05, 0)
	praca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(praca)
	# ruas de pedra de cada portão até a praça
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]))
		var dir := Vector3(cos(a), 0, sin(a))
		_faixa(dir * (PRACA_RAIO - 0.5), dir * (main.MURO_RAIO + 0.6), 3.4, 0.045)


## Faixa calçada reta entre dois pontos.
func _faixa(de: Vector3, ate: Vector3, largura: float, altura: float) -> MeshInstance3D:
	var d := ate - de
	d.y = 0.0
	var mi := MeshInstance3D.new()
	mi.mesh = Util.box(Vector3(d.length(), altura * 2.0, largura))
	mi.material_override = material_calcada()
	mi.position = (de + ate) / 2.0
	mi.rotation.y = atan2(-d.z, d.x)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------- casas

## Lugares fixos que as casas não podem cobrir: [posição, folga].
func _proibidos() -> Array:
	var r: Array = []
	for n in [main.forge, main.altar, main.ivo, main.nena, main.ilda, main.pipa, main.quadro, main.bau_partida, main.espelho]:
		r.append([n.global_position, 4.6])
	r.append([main.missoes.QUADRO_POS if main.missoes != null else Vector3(10.5, 0, 3.0), 4.0])
	r.append([main.pesca.FOGUEIRA_POS if main.pesca != null else Vector3(7.5, 0, 6.5), 4.0])
	r.append([main.casas.PRANCHETA_POS if main.casas != null else Vector3(5.0, 0, 13.0), 3.8])
	r.append([main.lobby.BONECO_POS, 4.0])
	for p in main.lobby.pontos_ocupados():
		r.append([p, 3.6])
	for k in main.resgates.PESSOAS:
		r.append([main.resgates.PESSOAS[k]["pos"], 4.2])
	for b in get_tree().get_nodes_in_group("bases_torre"):
		r.append([b.global_position, 4.0])
	for v in get_tree().get_nodes_in_group("vigias"):
		r.append([v.post, 3.6])
	r.append([main.player.spawn_point if main.player != null else Vector3(0, 0, 6), 3.5])
	return r


func _escolher_casas() -> void:
	casas.clear()
	var proibidos := _proibidos()
	for l in LUGARES:
		var a := deg_to_rad(float(l[0]))
		var pos := Vector3(cos(a), 0, sin(a)) * float(l[1])
		var t: Dictionary = TIPOS[l[2]]
		var raio := maxf(float(t["largura"]), float(t["fundo"])) * 0.5
		var ok := true
		for pr in proibidos:
			if Util.flat_dist(pos, pr[0]) < float(pr[1]) + raio - 1.6:
				ok = false
				break
		# nem em cima das ruas dos portões
		for ar in main.AREAS:
			var g := deg_to_rad(float(ar["angulo"]))
			var dg := Vector3(cos(g), 0, sin(g))
			if absf(dg.cross(pos).y) < 1.7 + raio and dg.dot(pos) > 0.0:
				ok = false
		for c in casas:
			if Util.flat_dist(pos, c["pos"]) < raio + 2.6:
				ok = false
		if ok:
			# porta virada para o sino
			casas.append({"pos": pos, "giro": atan2(-pos.x, -pos.z), "tipo": String(l[2])})


## Uma casa: térreo de pedra (kit de castelo), andar de reboco com vigas de madeira, telhado de
## terracota, janelas acesas e chaminé com fumaça. A porta fica no +Z local.
func _casa(pos: Vector3, giro: float, tipo: String, i: int) -> void:
	var t: Dictionary = TIPOS[tipo]
	var w := float(t["largura"])
	var d := float(t["fundo"])
	var andares := int(t["andares"])
	var casa := StaticBody3D.new()
	casa.name = "CasaVila%d" % i
	casa.collision_layer = 64
	add_child(casa)
	casa.position = pos
	casa.rotation.y = giro
	var forma := BoxShape3D.new()
	var base_h := 1.35
	var andar_h := 1.75
	var topo := base_h + andar_h * andares
	forma.size = Vector3(w, topo, d)
	Util.collider(casa, forma, Vector3(0, topo / 2.0, 0))
	# térreo de pedra
	var base := Modelos.add(casa, "castelo/tower-square-base", Vector3(w, base_h / 1.01, d))
	Modelos.tingir(base, TINTA_PEDRA * (0.92 + 0.08 * (i % 3)))
	# andares de reboco com vigas
	var reboco: Color = REBOCO[i % REBOCO.size()]
	for k in andares:
		var y := base_h + andar_h * k
		Util.mesh(casa, Util.box(Vector3(w - 0.12, andar_h, d - 0.12)), reboco, Vector3(0, y + andar_h / 2.0, 0))
		Util.mesh(casa, Util.box(Vector3(w + 0.06, 0.16, d + 0.06)), MADEIRA, Vector3(0, y + 0.06, 0))
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				Util.mesh(casa, Util.box(Vector3(0.18, andar_h, 0.18)), MADEIRA, Vector3(sx * (w / 2.0 - 0.04), y + andar_h / 2.0, sz * (d / 2.0 - 0.04)))
		# janelas: duas na frente, uma de cada lado
		var jy := y + andar_h * 0.55
		for jx in ([-w * 0.25, w * 0.25] if w > 4.0 else [0.0]):
			_janela(casa, Vector3(jx, jy, d / 2.0 - 0.02), 0.0)
		_janela(casa, Vector3(w / 2.0 - 0.02, jy, 0), PI / 2.0)
		_janela(casa, Vector3(-w / 2.0 + 0.02, jy, 0), -PI / 2.0)
		# cruz de vigas na frente (enxaimel)
		if w > 4.0 and k == andares - 1:
			var diag := Util.mesh(casa, Util.box(Vector3(0.12, andar_h * 1.1, 0.06)), MADEIRA, Vector3(0, y + andar_h / 2.0, d / 2.0 - 0.02))
			diag.rotation.z = 0.5
	# telhado de duas águas: cumeeira apontando para a praça (empena de frente, como na arte)
	var telha: Color = TELHA[(i + 1) % TELHA.size()]
	var alto := 1.5 + 0.15 * w
	var prisma := PrismMesh.new()
	if tipo == "comprida":
		prisma.size = Vector3(d + 0.7, alto * 0.85, w + 0.6)
		var r := Util.mesh(casa, prisma, telha, Vector3(0, topo + alto * 0.425, 0))
		r.rotation.y = PI / 2.0
	else:
		prisma.size = Vector3(w + 0.6, alto, d + 0.7)
		Util.mesh(casa, prisma, telha, Vector3(0, topo + alto / 2.0, 0))
	# porta de madeira com moldura de pedra
	Util.mesh(casa, Util.box(Vector3(1.15, 1.25, 0.08)), Color(0.4, 0.38, 0.35), Vector3(w * 0.18 if w > 4.0 else 0.0, 0.63, d / 2.0 + 0.02))
	Util.mesh(casa, Util.box(Vector3(0.9, 1.1, 0.08)), MADEIRA * 1.2, Vector3(w * 0.18 if w > 4.0 else 0.0, 0.56, d / 2.0 + 0.06))
	# chaminé com fumaça
	var cx := -w * 0.28
	var chamine := Util.mesh(casa, Util.box(Vector3(0.5, alto + 0.7, 0.5)), PEDRA * 0.9, Vector3(cx, topo + (alto + 0.7) / 2.0, -d * 0.18))
	chamine.name = "Chamine"
	_fumaca(casa, Vector3(cx, topo + alto + 0.8, -d * 0.18))
	# barril ou caixote do lado da porta
	if i % 2 == 0:
		Modelos.add(casa, "sobrevivencia/barrel", 2.6, Vector3(w / 2.0 + 0.55, 0, d / 2.0 - 0.3), float(i))
	else:
		Modelos.add(casa, "sobrevivencia/box-large", 2.4, Vector3(-w / 2.0 - 0.6, 0, d / 2.0 - 0.4), float(i))


func _janela(pai: Node3D, pos: Vector3, giro: float) -> void:
	var j := Node3D.new()
	pai.add_child(j)
	j.position = pos
	j.rotation.y = giro
	Util.mesh(j, Util.box(Vector3(0.62, 0.62, 0.06)), MADEIRA, Vector3(0, 0, 0.02))
	Util.mesh(j, Util.box(Vector3(0.46, 0.46, 0.06)), JANELA, Vector3(0, 0, 0.04), 1.4)


## Fumaça mansa saindo da chaminé.
func _fumaca(pai: Node3D, pos: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 6
	p.lifetime = 4.0
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.25, 0.08, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.2
	var curva := Curve.new()
	curva.add_point(Vector2(0, 0.4))
	curva.add_point(Vector2(1, 1.6))
	p.scale_amount_curve = curva
	var esf := SphereMesh.new()
	esf.radius = 0.35
	esf.height = 0.7
	esf.radial_segments = 8
	esf.rings = 4
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.72, 0.7, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	esf.material = m
	p.mesh = esf
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.55))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.position = pos
	pai.add_child(p)


## Bancas de feira (toldo listrado) onde sobrar lugar na beira da praça.
func _bancas() -> void:
	var proibidos := _proibidos()
	var i := 0
	for b in BANCAS:
		var a := deg_to_rad(float(b[0]))
		var pos := Vector3(cos(a), 0, sin(a)) * float(b[1])
		var ok := true
		for pr in proibidos:
			if Util.flat_dist(pos, pr[0]) < float(pr[1]) - 0.6:
				ok = false
		for c in casas:
			if Util.flat_dist(pos, c["pos"]) < 4.5:
				ok = false
		if not ok:
			continue
		var n := StaticBody3D.new()
		n.collision_layer = 64
		add_child(n)
		n.position = pos
		n.rotation.y = atan2(-pos.x, -pos.z)
		var forma := BoxShape3D.new()
		forma.size = Vector3(2.4, 1.0, 1.2)
		Util.collider(n, forma, Vector3(0, 0.5, 0))
		Util.mesh(n, Util.box(Vector3(2.4, 0.9, 1.1)), MADEIRA * 1.3, Vector3(0, 0.45, 0))
		for sx in [-1.15, 1.15]:
			for sz in [-0.5, 0.5]:
				Util.mesh(n, Util.box(Vector3(0.1, 2.2, 0.1)), MADEIRA, Vector3(sx, 1.1, sz))
		var cores := [Color(0.75, 0.2, 0.12), Color(0.94, 0.86, 0.7)] if i % 2 == 0 else [Color(0.85, 0.5, 0.15), Color(0.94, 0.86, 0.7)]
		for k in 5:
			var faixa := Util.mesh(n, Util.box(Vector3(0.52, 0.06, 1.7)), cores[k % 2], Vector3(-1.04 + 0.52 * k, 2.3, 0.15))
			faixa.rotation.x = 0.25
		Modelos.add(n, "sobrevivencia/box-open", 1.6, Vector3(-0.6, 0.9, 0.0), 0.3)
		Modelos.add(n, "sobrevivencia/bottle-large", 1.4, Vector3(0.5, 0.9, 0.1))
		casas.append({"pos": pos, "giro": n.rotation.y, "tipo": "banca"})
		i += 1


# ---------------------------------------------------------------- muralha e estrada

## Torres de pedra com braseiro em cima, no meio de cada trecho de muralha entre dois portões.
func _torres_da_muralha() -> void:
	for ar in main.AREAS:
		var a := deg_to_rad(float(ar["angulo"]) + 45.0)
		var dir := Vector3(cos(a), 0, sin(a))
		var t := StaticBody3D.new()
		t.collision_layer = 64
		add_child(t)
		t.position = dir * main.MURO_RAIO
		t.rotation.y = Util.yaw_for(dir)
		var forma := CylinderShape3D.new()
		forma.radius = 1.4
		forma.height = 5.0
		Util.collider(t, forma, Vector3(0, 2.5, 0))
		var corpo := Modelos.add(t, "castelo/tower-hexagon-base", Vector3(3.0, 3.6, 3.0))
		Modelos.tingir(corpo, TINTA_PEDRA)
		var coroa := Modelos.add(t, "castelo/tower-hexagon-top", Vector3(3.3, 3.0, 3.3), Vector3(0, 4.7, 0))
		Modelos.tingir(coroa, TINTA_PEDRA * 0.92)
		braseiro(t, Vector3(0, 4.75, 0), 1.2, true)
		# estandarte virado para fora
		var e := Node3D.new()
		t.add_child(e)
		e.position = Vector3(0, 2.9, -1.38)
		Util.mesh(e, Util.box(Vector3(0.75, 1.7, 0.04)), Color(0.62, 0.16, 0.1), Vector3.ZERO)
		Util.mesh(e, Util.box(Vector3(0.28, 0.28, 0.05)), Color(1.0, 0.55, 0.15), Vector3(0, 0.15, -0.02), 2.0).rotation.z = PI / 4.0


## Braseiro de ferro com fogo e brasas (usado nas torres, nos portões e nas tochas da estrada).
static func braseiro(pai: Node3D, pos: Vector3, tamanho: float = 1.0, com_luz: bool = false) -> Node3D:
	var b := Node3D.new()
	pai.add_child(b)
	b.position = pos
	Util.mesh(b, Util.cyl(0.34 * tamanho, 0.2 * tamanho, 0.3 * tamanho, 8), Color(0.2, 0.18, 0.18), Vector3(0, 0.15 * tamanho, 0))
	var fogo := Util.mesh(b, Util.cyl(0.0, 0.24 * tamanho, 0.55 * tamanho, 6), Color(1.0, 0.5, 0.12), Vector3(0, 0.5 * tamanho, 0), 3.5)
	fogo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tw := fogo.create_tween().set_loops()
	tw.tween_property(fogo, "scale", Vector3(1.1, 1.25, 1.1), 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(fogo, "scale", Vector3(0.95, 0.9, 0.95), 0.4).set_trans(Tween.TRANS_SINE)
	Fx.embers(b, Vector3(0, 0.5 * tamanho, 0), 0.2 * tamanho, 6)
	if com_luz:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.25)
		l.omni_range = 6.0 * tamanho
		l.light_energy = 1.1
		l.position = Vector3(0, 0.9 * tamanho, 0)
		b.add_child(l)
	return b


## Ponte de pedra de um portão: calçada no alto da passarela, com mureta dos dois lados e tochas.
## Os paredões de laje (lajes.gd) seguram os lados da passarela.
func _estrada(dir: Vector3) -> void:
	var lado := Vector3(-dir.z, 0, dir.x)
	var ini: float = main.MURO_RAIO + 0.6
	_faixa(dir * ini, dir * ESTRADA_FIM, ESTRADA_LARGURA, 0.05)
	# meio-fio
	for s in [-1.0, 1.0]:
		var mf := Util.mesh(self, Util.box(Vector3(ESTRADA_FIM - ini, 0.14, 0.3)), Color(0.42, 0.39, 0.35), dir * (ini + ESTRADA_FIM) / 2.0 + lado * s * (ESTRADA_LARGURA / 2.0 + 0.1) + Vector3(0, 0.07, 0))
		mf.rotation.y = atan2(-dir.z, dir.x)
	# mureta em trechos, com pilaretes; tocha a cada dois pilaretes
	var k := ini + 3.0
	var n := 0
	while k < ESTRADA_FIM - 2.0:
		for s in [-1.0, 1.0]:
			var base: Vector3 = dir * k + lado * s * (ESTRADA_LARGURA / 2.0 + 0.45)
			var pil := Modelos.add(self, "castelo/wall-pillar", Vector3(0.75, 0.95, 0.75), base, Util.yaw_for(dir))
			Modelos.tingir(pil, TINTA_PEDRA * 0.95)
			if n % 2 == 0:
				var poste := Node3D.new()
				add_child(poste)
				poste.position = base
				Util.mesh(poste, Util.cyl(0.07, 0.09, 1.3, 6), MADEIRA, Vector3(0, 1.25 + 0.65, 0))
				braseiro(poste, Vector3(0, 2.55, 0), 0.75, n % 4 == 0)
			if k + 5.5 < ESTRADA_FIM - 2.0:
				var mureta := Modelos.add(self, "castelo/wall-half", Vector3(0.35, 0.62, 5.0), base + dir * 2.85, Util.yaw_for(dir))
				Modelos.tingir(mureta, TINTA_PEDRA * 0.9)
		k += 5.7
		n += 1


# ---------------------------------------------------------------- névoa

## Manchas de névoa rasteira dos dois lados da estrada (e cobrindo a ponta dela), que se mexem devagar.
## A cor acompanha o mar de névoa (dia, entardecer, noite).
func _nevoa_do_portao() -> void:
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.45, Color(1, 1, 1, 0.6))
	tex.gradient = g
	_mat_nevoa = StandardMaterial3D.new()
	_mat_nevoa.albedo_texture = tex
	_mat_nevoa.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_nevoa.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_nevoa.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat_nevoa.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var dir := dir_principal()
	var lado := Vector3(-dir.z, 0, dir.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4517
	for i in 60:
		var ao_longo := rng.randf_range(main.MURO_RAIO + 4.0, ESTRADA_FIM + 22.0)
		var s := -1.0 if i % 2 == 0 else 1.0
		# perto do portão a névoa fica nos lados; mais longe cobre a estrada também
		var fora := rng.randf_range(ESTRADA_LARGURA * 0.5 + 1.5, 16.0)
		if ao_longo > ESTRADA_FIM - 8.0 and rng.randf() < 0.5:
			fora = rng.randf_range(-2.0, 6.0)
		var pos: Vector3 = dir * ao_longo + lado * s * fora
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		var tam := rng.randf_range(8.0, 14.0)
		var deitada := i % 3 != 0
		q.size = Vector2(tam, tam if deitada else tam * 0.45)
		mi.mesh = q
		mi.material_override = _mat_nevoa.duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if deitada:
			pos.y = rng.randf_range(0.25, 1.1)
			mi.rotation = Vector3(-PI / 2.0, rng.randf() * TAU, 0)
		else:
			pos.y = tam * 0.2
			mi.rotation.y = Util.yaw_for(dir) + rng.randf_range(-0.4, 0.4)
		mi.position = pos
		var alfa := rng.randf_range(0.6, 0.95) * (1.0 if ao_longo > main.MURO_RAIO + 9.0 else 0.7)
		_nevoa.append({"no": mi, "base": pos, "fase": rng.randf() * TAU, "alfa": alfa, })
	_pintar_nevoa()


func _pintar_nevoa() -> void:
	var cor := Color(0.92, 0.9, 0.9)
	if main.mist_mat != null:
		cor = main.mist_mat.albedo_color
	for n in _nevoa:
		var mi: MeshInstance3D = n["no"]
		(mi.material_override as StandardMaterial3D).albedo_color = Color(cor.r, cor.g, cor.b, float(n["alfa"]) * cor.a)


func _process(delta: float) -> void:
	if _nevoa.is_empty():
		return
	_t += delta
	var dir := dir_principal()
	for n in _nevoa:
		var mi: MeshInstance3D = n["no"]
		var f: float = n["fase"]
		mi.position = n["base"] + dir.cross(Vector3.UP) * sin(_t * 0.07 + f) * 2.2 + dir * cos(_t * 0.05 + f) * 1.5
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_pintar_nevoa()
