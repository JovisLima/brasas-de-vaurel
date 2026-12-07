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
const Tripo = preload("res://scripts/tripo.gd")
## Triângulos de cada casa e banca do Tripo (os originais têm ~24 mil).
const TRIS_CASA := 7000
const TRIS_BANCA := 4000

const PRACA_RAIO := 9.5
## Portão principal: o do Bosque Alto (índice 0 em AREAS, 45°), o que fica de frente para a câmera.
const PORTAO_PRINCIPAL := 0
## Estrada calçada do portão principal: até onde vai, a partir do centro.
const ESTRADA_FIM := 56.0
const ESTRADA_LARGURA := 4.8
## Tinta que tira o tom pêssego do kit de castelo e deixa a pedra cinza-quente da arte.
const TINTA_PEDRA := Color(0.58, 0.68, 0.86)
const MADEIRA := Color(0.34, 0.22, 0.13)

## Onde podem ficar as casas: [ângulo em graus, distância do centro, tipo]. Ficam nos quatro setores
## entre os portões (que estão nas diagonais); as que caem em cima de algo são puladas.
const LUGARES := [
	[268, 15.5, "dupla"], [290, 14.8, "pequena"], [248, 14.8, "pequena"],
	[8, 15.5, "dupla"], [345, 15.5, "pequena"],
	[172, 16.5, "comprida"],
	[104, 16.3, "pequena"],
]
## Medidas da casa do Tripo (vil_casa_<tipo>.glb): largura e fundo da planta, altura do telhado.
const TIPOS := {
	"pequena": {"largura": 4.4, "fundo": 4.0, "altura": 3.65},
	"dupla": {"largura": 4.8, "fundo": 4.55, "altura": 4.35},
	"comprida": {"largura": 6.2, "fundo": 3.6, "altura": 2.85},
}
## Bancas de feira, na beira da praça.
const BANCAS := [[200, 11.0], [340, 11.2], [120, 11.0], [20, 11.4]]

var main
var casas: Array = []  # [{"pos", "giro", "tipo"}]
## Moinho e barracas do sítio fora da muralha (pontos que o cenário evita).
var extras: Array = []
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
	_sitio()
	_nevoa_do_portao()


## Pontos que o resto do cenário (e os moradores) deve evitar: o meio e os cantos de cada casa e banca.
func pontos_ocupados() -> Array:
	var r: Array = extras.duplicate()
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
	# praça do Tripo (vil_praca.glb: dois degraus de laje com o sol de brasa no meio), achatada e meio
	# enterrada: só o degrau de cima aparece, uns 10 cm acima do chão, para ninguém tropeçar
	var praca := Node3D.new()
	praca.name = "Praca"
	add_child(praca)
	var modelo := Tripo.objeto(praca, "vil_praca", Vector3((PRACA_RAIO + 0.6) * 2.0, 0.32, (PRACA_RAIO + 0.6) * 2.0))
	praca.position.y = -0.22
	var mp := Modelos.malha(modelo)
	if mp != null:
		mp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


## Uma casa do Tripo (vil_casa_pequena/dupla/comprida), com a porta no +Z local virada para o sino,
## colisão do tamanho da planta e um barril ou caixote do lado da porta.
func _casa(pos: Vector3, giro: float, tipo: String, i: int) -> void:
	var t: Dictionary = TIPOS[tipo]
	var w := float(t["largura"])
	var d := float(t["fundo"])
	var topo := float(t["altura"])
	var casa := StaticBody3D.new()
	casa.name = "CasaVila%d" % i
	casa.collision_layer = 64
	add_child(casa)
	casa.position = pos
	casa.rotation.y = giro
	var forma := BoxShape3D.new()
	forma.size = Vector3(w * 0.88, topo, d * 0.88)
	Util.collider(casa, forma, Vector3(0, topo / 2.0, 0))
	Tripo.objeto(casa, "vil_casa_" + tipo, Vector3(w, 0, d), 0.0, TRIS_CASA)
	# barril ou caixote do lado da porta
	if i % 2 == 0:
		Modelos.add(casa, "sobrevivencia/barrel", 2.6, Vector3(w / 2.0 + 0.45, 0, d / 2.0 - 0.3), float(i))
	else:
		Modelos.add(casa, "sobrevivencia/box-large", 2.4, Vector3(-w / 2.0 - 0.5, 0, d / 2.0 - 0.4), float(i))


## Bancas de feira do Tripo (vil_banca) onde sobrar lugar na beira da praça.
func _bancas() -> void:
	var proibidos := _proibidos()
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
		forma.size = Vector3(2.2, 1.2, 1.4)
		Util.collider(n, forma, Vector3(0, 0.6, 0))
		# toldo, balcão e mercadoria; a frente do modelo é o -Z
		Tripo.objeto(n, "vil_banca", Vector3(0, 2.6, 0), PI, TRIS_BANCA)
		casas.append({"pos": pos, "giro": n.rotation.y, "tipo": "banca"})


# ---------------------------------------------------------------- muralha e estrada

## Torretas de pedra (Tripo) com braseiro em cima, no meio de cada trecho de muralha entre dois portões.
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
		# torreta do Tripo (o mesmo estilo da muralha e dos portões), com o braseiro aceso no alto
		var torre := Tripo.objeto(t, "vil_torreta", Vector3(3.2, 0, 0), 0.0, TRIS_CASA)
		var alto := float(torre.get_meta("altura", 6.0))
		braseiro(t, Vector3(0, alto - 0.1, 0), 1.0, true)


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
	var fim: float = ESTRADA_FIM
	_faixa(dir * ini, dir * fim, ESTRADA_LARGURA, 0.05)
	# meio-fio
	for s in [-1.0, 1.0]:
		var mf := Util.mesh(self, Util.box(Vector3(fim - ini, 0.14, 0.3)), Color(0.42, 0.39, 0.35), dir * (ini + fim) / 2.0 + lado * s * (ESTRADA_LARGURA / 2.0 + 0.1) + Vector3(0, 0.07, 0))
		mf.rotation.y = atan2(-dir.z, dir.x)
	# mureta em trechos, com pilaretes; tocha a cada dois pilaretes
	var k := ini + 3.0
	var n := 0
	while k < fim - 2.0:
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
			if k + 5.5 < fim - 2.0:
				var mureta := Modelos.add(self, "castelo/wall-half", Vector3(0.35, 0.62, 5.0), base + dir * 2.85, Util.yaw_for(dir))
				Modelos.tingir(mureta, TINTA_PEDRA * 0.9)
		k += 5.7
		n += 1


## Sítio fora da muralha, entre duas estradas: o moinho e duas barracas de lona do Tripo.
func _sitio() -> void:
	var a0 := deg_to_rad(float(main.AREAS[PORTAO_PRINCIPAL]["angulo"]) + 45.0)
	var pecas := [["vil_moinho", 0.0, 29.0, Vector3(0, 8.0, 0), 2.2], ["vil_barraca", -0.2, 27.5, Vector3(0, 2.6, 0), 1.6], ["vil_barraca", 0.2, 27.0, Vector3(0, 2.6, 0), 1.6]]
	for pc in pecas:
		var a: float = a0 + float(pc[1])
		var pos := Vector3(cos(a), 0, sin(a)) * float(pc[2])
		var n := StaticBody3D.new()
		n.collision_layer = 64
		add_child(n)
		n.position = pos
		var forma := CylinderShape3D.new()
		forma.radius = float(pc[4])
		forma.height = 3.0
		Util.collider(n, forma, Vector3(0, 1.5, 0))
		Tripo.objeto(n, String(pc[0]), pc[3], atan2(-pos.x, -pos.z), TRIS_CASA)
		extras.append(pos)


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
