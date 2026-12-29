## Funções auxiliares para montar malhas e colisões provisórias por código.
extends RefCounted


const Visual = preload("res://scripts/visual.gd")


static func mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		# brasa pintada: manchas de calor em vez de cor lisa, e brilho mais contido (não vira neon)
		m.emission_energy_multiplier = minf(emission, 2.2)
		m.emission_texture = _calor()
		m.albedo_texture = _calor()
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 1.6
	Visual.estilizar(m)
	return m


static var _calor_tex: Texture2D


## Textura de calor (brasa): manchas claras e escuras, multiplica a cor da brasa.
static func _calor() -> Texture2D:
	if _calor_tex == null:
		var r := FastNoiseLite.new()
		r.noise_type = FastNoiseLite.TYPE_CELLULAR
		r.frequency = 0.06
		r.fractal_type = FastNoiseLite.FRACTAL_FBM
		r.fractal_octaves = 2
		var t := NoiseTexture2D.new()
		t.width = 128
		t.height = 128
		t.seamless = true
		t.noise = r
		var g := Gradient.new()
		g.set_color(0, Color(0.45, 0.4, 0.38))
		g.set_color(1, Color(1.0, 1.0, 1.0))
		t.color_ramp = g
		_calor_tex = t
	return _calor_tex


static func mesh(parent: Node3D, m: Mesh, color: Color, pos: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Buraco/mancha escura no chão que se desfaz na borda (sem o disco liso de borda dura): um quadrado
## deitado com um degradê redondo, fosco. `raio` = até onde a mancha some.
static var _mats_buraco := {}


static func buraco(parent: Node3D, raio: float, cor: Color, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var chave := cor.to_html()
	if not _mats_buraco.has(chave):
		var g := Gradient.new()
		g.set_color(0, Color(cor, 1.0))
		g.set_color(1, Color(cor.lightened(0.15), 0.0))
		g.add_point(0.45, Color(cor, 0.95))
		g.add_point(0.75, Color(cor.lightened(0.08), 0.5))
		var tex := GradientTexture2D.new()
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.gradient = g
		var m := StandardMaterial3D.new()
		m.albedo_texture = tex
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		m.roughness = 1.0
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mats_buraco[chave] = m
	var q := PlaneMesh.new()
	q.size = Vector2.ONE * raio * 2.0
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mats_buraco[chave]
	mi.position = pos
	mi.rotation.y = randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Molda ao relevo uma mancha do buraco() que já está no lugar: reta, na ladeira ela entrava na terra de um lado e
## flutuava do outro. `altura` = main.relevo.altura_malha (a do chão que se vê).
static func moldar(mi: MeshInstance3D, altura: Callable, folga := 0.03) -> void:
	var q := PlaneMesh.new()
	q.size = (mi.mesh as PlaneMesh).size
	q.subdivide_width = ceili(q.size.x / 0.35)
	q.subdivide_depth = q.subdivide_width
	var a := q.get_mesh_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var t := mi.global_transform
	var volta := t.affine_inverse()
	for i in v.size():
		var p := t * v[i]
		p.y = float(altura.call(p)) + folga
		v[i] = volta * p
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mi.mesh = m


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cyl(top: float, bottom: float, height: float, sides: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c


static func sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	# o padrão da Godot (64 × 32) dá 4 mil triângulos até numa bolinha de 4 cm. Aqui a borda erra no máximo 4 mm,
	# um quarto de pixel no zoom mais perto: a mesma bola, com uma fração do peso
	s.radial_segments = clampi(ceili(PI / acos(1.0 - 0.004 / maxf(r, 0.008))), 8, 64)
	s.rings = maxi(s.radial_segments / 2, 4)
	return s


static func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


static func collider(parent: Node3D, shape: Shape3D, pos: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position = pos
	parent.add_child(c)
	return c


## Pisca a malha em branco para mostrar que levou dano.
static func flash(mi: MeshInstance3D, base: Color) -> void:
	if mi == null or not mi.is_inside_tree():
		return
	if mi.material_override is ShaderMaterial:
		# modelos com shader próprio (inimigos do Tripo, cada um com a sua cópia) piscam pelo "brilho". Só clareia: o
		# contorno na cor do elemento já diz que acertou, e com três no golpe o branco cheio apagava o efeito
		var sm := mi.material_override as ShaderMaterial
		var ts := mi.create_tween()
		ts.tween_method(func(v: float): sm.set_shader_parameter("brilho", v), 0.45, 0.0, 0.15)
		return
	var m := mi.material_override as StandardMaterial3D
	if m == null:
		return
	var t := mi.create_tween()
	if m.albedo_texture != null:
		# modelo com textura: pisca com brilho em vez de trocar a cor, e volta ao brilho que tinha
		# (o nível 3 da torre, por exemplo, tem veios de brasa acesos)
		guardar_brilho(m)
		var antes: float = m.get_meta("brilho_base")
		var cor: Color = m.get_meta("cor_brilho")
		m.emission_enabled = true
		m.emission = Color(1, 0.95, 0.88)
		m.emission_energy_multiplier = 0.32
		t.tween_property(m, "emission_energy_multiplier", antes, 0.15)
		t.tween_callback(func(): m.emission = cor)
		return
	m.albedo_color = base.lerp(Color(1, 1, 1), 0.55)
	t.tween_property(m, "albedo_color", base, 0.15)


## Anota no material o brilho próprio dele, para a pisca e o preparo do golpe (combate.gd) voltarem ao que era. Muitos
## arquivos do Tripo trazem a emissão ligada e preta: contada como brilho 1, a pisca subia até o branco cheio.
static func guardar_brilho(m: StandardMaterial3D) -> void:
	var aceso := m.emission_enabled and (m.emission_texture != null or m.emission.get_luminance() > 0.001)
	if not m.has_meta("brilho_base"):
		m.set_meta("brilho_base", m.emission_energy_multiplier if aceso else 0.0)
	if not m.has_meta("cor_brilho"):
		m.set_meta("cor_brilho", m.emission if m.emission_enabled else Color.WHITE)


const SILHUETA = preload("res://scripts/silhueta.gdshader")
const MARCA = preload("res://scripts/silhueta_marca.gdshader")
const CONTORNO = preload("res://scripts/contorno.gdshader")


## Destaca um personagem: contorno escuro (casco invertido) e, se `xray` tiver alfa, uma silhueta
## da cor `xray` que aparece só onde árvore, rocha ou telhado está na frente dele.
## Usa material_overlay, então não briga com o material_override (pisca de dano, tinta).
static func realcar(no: Node, contorno: Color, espessura: float, xray: Color = Color(0, 0, 0, 0)) -> ShaderMaterial:
	if no == null:
		return null
	var c: ShaderMaterial = null
	var sobre: Material = null
	if xray.a > 0.0:
		var x := ShaderMaterial.new()
		x.shader = SILHUETA
		x.set_shader_parameter("cor", xray)
		x.render_priority = 1
		sobre = marca()
		sobre.next_pass = x
	if contorno.a > 0.0:
		c = ShaderMaterial.new()
		c.shader = CONTORNO
		c.set_shader_parameter("cor", contorno)
		c.set_shader_parameter("espessura", espessura)
		if sobre == null:
			sobre = c
		else:
			sobre.next_pass.next_pass = c
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if mi.is_in_group("sem_realce") or (mi as MeshInstance3D).mesh == null:
			continue
		if mi.has_method("silhueta"):
			mi.silhueta(xray)  # a capa de tecido tem a sua, que anda com o pano
			continue
		(mi as MeshInstance3D).material_overlay = sobre
	return c


## Onde esta peça aparece, a silhueta não sai: é do próprio personagem e não conta como tampa (silhueta_marca.gdshader).
static func marca() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = MARCA
	return m


## A silhueta do jogador na cor `cor`, quando algo o tampa. O que ele leva nas `maos` fica fora dela: no golpe a arma passa por
## trás e por dentro do inimigo (ou do tronco) e piscava por cima dele. Leva só a marca: comprida, ela passa a mais de 1 m da
## perna, e a silhueta da perna saía pintada no cabo.
## Devolve as marcas do corpo: é nelas que vai a luz de contorno (`borda`, personagem_borda.gdshaderinc). As das mãos ficam de
## fora: a lâmina é chapada e acendia inteira.
static func silhueta(modelo: Node, cor: Color, maos: Array) -> Array[ShaderMaterial]:
	realcar(modelo, Color(0, 0, 0, 0), 0.0, cor)
	var m := marca()
	for mao in maos:
		if mao != null:
			for mi in mao.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_overlay = m
	var marcas: Array[ShaderMaterial] = []
	for mi in modelo.find_children("*", "MeshInstance3D", true, false):
		var s := (mi as MeshInstance3D).material_overlay as ShaderMaterial
		if s != null and s != m and not s in marcas:
			marcas.append(s)
	return marcas


## Distância no plano horizontal (ignora altura).
## Só quem está no mesmo andar que `onde`: a Fenda e as Arenas ficam 150 m embaixo do mapa, e `flat_dist` não olha a
## altura. Quem procura alvo ou fere em volta de um ponto passa a lista por aqui, senão o golpe atravessa o chão.
const ANDAR := 60.0
## Inimigos que esta máquina vê: no convidado eles são só o desenho que chega do anfitrião e ficam fora do grupo.
static func inimigos_a_vista(main) -> Array:
	if Rede.cliente() and main.get("inimigos_rede") != null:
		return main.inimigos_rede.values().filter(func(e): return is_instance_valid(e))
	return main.get_tree().get_nodes_in_group("enemies")


static func no_andar(onde: Vector3, lista: Array) -> Array:
	return lista.filter(func(n): return absf(n.global_position.y - onde.y) < ANDAR)


static func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Distância no plano de `x` até o segmento a–b.
static func dist_linha(x: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ax := Vector2(x.x - a.x, x.z - a.z)
	var t := clampf(ax.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (ax - ab * t).length()


## Em cima do que o jogador pisa: chão, construções, cenário e pedras.
const PISOS := 1 | 16 | 64 | 256

## Altura do que há para pisar em `pos`, procurando de `de` para baixo até `ate` (-INF = nada). Vê o que o relevo não sabe:
## ponte, muralha, telhado, pedra, chão da Fenda. `fora` = corpos que não contam.
static func piso(no: Node3D, pos: Vector3, de: float, ate: float, fora: Array[RID] = []) -> float:
	if de <= ate:
		return -INF
	var q := PhysicsRayQueryParameters3D.create(Vector3(pos.x, de, pos.z), Vector3(pos.x, ate, pos.z), PISOS, fora)
	var r := no.get_world_3d().direct_space_state.intersect_ray(q)
	return (r["position"] as Vector3).y if not r.is_empty() else -INF


static func yaw_for(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


## Onda que corre pelo chão até `radius` (onda de choque, pulso do sino): vfx_basico.gd.
static func ring(parent: Node3D, pos: Vector3, color: Color, radius: float) -> void:
	load("res://scripts/vfx_basico.gd").anel(parent, pos, color, radius)


## Placa de texto flutuante que sempre olha para a câmera.
static func sign_label(parent: Node3D, text: String, pos: Vector3) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.font_size = 48
	l.pixel_size = 0.0095
	l.outline_size = 12
	l.position = pos
	l.no_depth_test = true
	l.add_to_group("placas")  # some de longe (main._atualizar_placas)
	l.font_size = 44
	l.outline_size = 10
	load("res://scripts/tema.gd").vestir_label3d(l, true)
	parent.add_child(l)
	return l
