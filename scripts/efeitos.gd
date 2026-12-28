## Efeitos visuais com as texturas pintadas (assets/efeitos/fx_*.png, geradas pelo usuário numa IA de imagem).
## As texturas brancas são "tingíveis": a cor vem de quem chama. As coloridas (fogo, lodo, fumaça, onda, rachadura,
## casco) já trazem a cor e recebem cor branca. Folhas "_4x4" têm 16 quadros, da esquerda para a direita e de cima para baixo.
## Tudo aqui é só visual: não mexe em vida nem em dano.
extends RefCounted

const DIR := "res://assets/efeitos/fx_"
const BRANCO := Color(1, 1, 1, 1)

static var _cache := {}


static func tex(nome: String) -> Texture2D:
	if not _cache.has(nome):
		var caminho := DIR + nome + ".png"
		_cache[nome] = load(caminho) if ResourceLoader.exists(caminho) else null
	return _cache[nome]


## Material sem luz, com transparência. `aditivo` soma a cor (brilhos); `bb` é o modo de billboard.
static func material(nome: String, cor: Color, aditivo: bool = false, bb: int = BaseMaterial3D.BILLBOARD_ENABLED) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.albedo_texture = tex(nome)
	m.albedo_color = cor
	m.billboard_mode = bb
	m.billboard_keep_scale = true
	if aditivo:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


static func _no(raiz: Node, mesh: Mesh, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	return mi


static func _quad(tam: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = tam
	return q


static func _ok(raiz) -> bool:
	return raiz != null and is_instance_valid(raiz) and raiz.is_inside_tree() and tex("brilho") != null


## Imagem solta que olha para a câmera: cresce de `de` até 1 e some.
static func imagem(raiz: Node, pos: Vector3, nome: String, tam: float, dur: float, cor: Color = BRANCO, aditivo: bool = false, de: float = 0.5) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	var m := material(nome, cor, aditivo)
	var mi := _no(raiz, _quad(Vector2(tam, tam)), m)
	mi.global_position = pos
	mi.scale = Vector3.ONE * de
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE, dur * 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.5).set_delay(dur * 0.5)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Folha de animação 4×4 tocada uma vez (ou em laço por `dur`, se `laco`).
static func folha(raiz: Node, pos: Vector3, nome: String, tam: float, dur: float, cor: Color = BRANCO, aditivo: bool = false, laco: bool = false, quadro_s: float = 0.0) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	var m := material(nome, cor, aditivo)
	m.uv1_scale = Vector3(0.25, 0.25, 1.0)
	var mi := _no(raiz, _quad(Vector2(tam, tam)), m)
	mi.global_position = pos
	# troca de quadro por chamadas no próprio material (sem lambda: nada fica preso se o nó sumir)
	var volta := quadro_s * 16.0 if quadro_s > 0.0 else (0.8 if laco else dur)
	var voltas := maxi(1, int(ceilf(dur / volta))) if laco else 1
	var tw := mi.create_tween().set_loops(voltas)
	for i in 16:
		tw.tween_callback(m.set.bind("uv1_offset", Vector3((i % 4) * 0.25, floori(i / 4.0) * 0.25, 0.0)))
		tw.tween_interval(volta / 16.0)
	var fim := mi.create_tween()
	if laco:
		fim.tween_interval(maxf(0.0, dur - 0.3))
		fim.tween_property(m, "albedo_color:a", 0.0, 0.3)
	else:
		fim.tween_interval(dur)
	fim.tween_callback(mi.queue_free)
	return mi


## Imagem deitada no chão (anéis, círculos, rachaduras): abre até `raio` e some. A malha acompanha o relevo,
## para não afundar nem flutuar nas encostas; o "abrir" é feito pela textura (UV), não pela escala.
static func chao(raiz: Node, pos: Vector3, nome: String, raio: float, dur: float, cor: Color = BRANCO, aditivo: bool = false, de: float = 0.2, _gira: float = 0.0, abre: float = 0.3) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	var m := material(nome, cor, aditivo, BaseMaterial3D.BILLBOARD_DISABLED)
	m.texture_repeat = false
	var mb: Array = malha_chao(raiz, pos, raio)
	var mi := _no(raiz, mb[0], m)
	mi.global_position = Vector3(pos.x, float(mb[1]), pos.z)
	# "abrir": a textura começa encolhida no meio (UV) e vai até o tamanho todo
	var e0 := 1.0 / maxf(0.05, de)
	m.uv1_scale = Vector3(e0, e0, 1.0)
	m.uv1_offset = Vector3(0.5 - 0.5 * e0, 0.5 - 0.5 * e0, 0.0)
	var t_abre := maxf(0.05, dur * abre)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(m, "uv1_scale", Vector3.ONE, t_abre).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "uv1_offset", Vector3.ZERO, t_abre).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.4).set_delay(dur * 0.6)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Quem sabe a altura do chão (main.altura), subindo a partir de `raiz`.
static func _terreno(raiz: Node) -> Node:
	var n := raiz
	while n != null:
		if n.has_method("altura") and "relevo" in n:
			return n
		n = n.get_parent()
	return null


## A ponte do colosso que está de pé (ponte_magica.gd se põe aqui): em cima dela, o chão dos efeitos e dos avisos é o tampo.
static var ponte: Node3D


## Altura do chão para desenhar em `p`: o relevo ou, se for mais alto, o tampo da ponte.
static func altura_chao(terreno: Node, p: Vector3) -> float:
	var h := float(terreno.altura(p))
	return h if ponte == null else maxf(h, ponte.altura_em(p))


## O mesmo sem mergulhar: no mar e nos lagos, a superfície da água.
static func superficie(terreno: Node, p: Vector3) -> float:
	p.y = altura_chao(terreno, p)
	var natureza = terreno.get("natureza")
	return p.y if natureza == null else maxf(p.y, natureza.nivel_da_agua(p))


## Grade quadrada de lado 2·raio que segue o chão. Devolve [malha, altura da base]; a malha fica em
## coordenadas relativas a (pos.x, base, pos.z). Fora do relevo (ou em cima de construção) fica plana.
static func malha_chao(raiz: Node, pos: Vector3, raio: float) -> Array:
	var t := _terreno(raiz)
	var base := pos.y
	var segue := false
	if t != null:
		var h0 := altura_chao(t, pos)
		segue = absf(pos.y - h0) < 1.2
		if segue:
			base = h0
	var n := clampi(int(raio * 1.5), 3, 20) if segue else 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var u := float(i) / n
			var v := float(j) / n
			var x := (u - 0.5) * 2.0 * raio
			var z := (v - 0.5) * 2.0 * raio
			var y := 0.12
			if segue:
				y += altura_chao(t, Vector3(pos.x + x, 0, pos.z + z)) - base
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(x, y, z))
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			st.add_index(k)
			st.add_index(k + 1)
			st.add_index(k + n + 1)
			st.add_index(k + 1)
			st.add_index(k + n + 2)
			st.add_index(k + n + 1)
	return [st.commit(), base]


## Partículas com textura, que olham para a câmera.
static func particulas(raiz: Node, pos: Vector3, nome: String, cor: Color, n: int, vel: float, tam: float, vida: float, grav: float = -9.0, aditivo: bool = false, raio: float = 0.0, espalha: float = 70.0) -> CPUParticles3D:
	if not _ok(raiz):
		return null
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = maxi(1, n)
	p.lifetime = vida
	p.explosiveness = 0.92
	p.direction = Vector3.UP
	p.spread = espalha
	p.initial_velocity_min = vel * 0.45
	p.initial_velocity_max = vel
	p.gravity = Vector3(0, grav, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	if raio > 0.0:
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = raio
	var m := material(nome, BRANCO, aditivo, BaseMaterial3D.BILLBOARD_PARTICLES)
	m.vertex_color_use_as_albedo = true
	var q := _quad(Vector2(tam, tam))
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, cor)
	ramp.add_point(0.6, cor)
	ramp.set_color(ramp.get_point_count() - 1, Color(cor, 0.0))
	p.color_ramp = ramp
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	p.get_tree().create_timer(vida + 0.6).timeout.connect(p.queue_free)
	return p


## Faixa deitada que corre de `pos` na direção `dir` por `dist` (corte do sino, onda de sal, rastro).
static func faixa(raiz: Node, pos: Vector3, dir: Vector3, dist: float, nome: String, larg: float, compr: float, dur: float, cor: Color = BRANCO, aditivo: bool = false, altura: float = 1.0) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3.FORWARD
	dir = dir.normalized()
	var m := material(nome, cor, aditivo, BaseMaterial3D.BILLBOARD_DISABLED)
	var p := PlaneMesh.new()
	p.size = Vector2(compr, larg)
	var mi := _no(raiz, p, m)
	mi.global_position = pos + Vector3(0, altura, 0)
	# o eixo X do plano aponta para onde a faixa vai
	mi.rotation.y = atan2(-dir.z, dir.x)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "global_position", pos + dir * dist + Vector3(0, altura, 0), dur)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.35).set_delay(dur * 0.65)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Fio de luz esticado entre dois pontos (Fuso de Cinza).
static func fio(raiz: Node, a: Vector3, b: Vector3, cor: Color, dur: float = 0.6) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	var d := b - a
	d.y = 0.0
	var dist := maxf(0.5, d.length())
	var m := material("fio", cor, true, BaseMaterial3D.BILLBOARD_DISABLED)
	var p := PlaneMesh.new()
	p.size = Vector2(dist, 1.1)
	var mi := _no(raiz, p, m)
	mi.global_position = (a + b) * 0.5 + Vector3(0, 1.2, 0)
	mi.rotation.y = atan2(-d.z, d.x)
	mi.rotation.x = -0.6  # inclina para a câmera alta ver o fio de frente
	var tw := mi.create_tween()
	tw.tween_property(m, "albedo_color:a", 0.0, dur).set_delay(dur * 0.4)
	tw.tween_callback(mi.queue_free)
	return mi


## Coluna de luz em pé (renascer, coragem).
static func feixe(raiz: Node, pos: Vector3, cor: Color, alt: float = 4.0, dur: float = 1.0) -> MeshInstance3D:
	if not _ok(raiz):
		return null
	var m := material("feixe_luz", cor, true, BaseMaterial3D.BILLBOARD_FIXED_Y)
	var mi := _no(raiz, _quad(Vector2(alt * 0.5, alt)), m)
	mi.global_position = pos + Vector3(0, alt * 0.5 - 0.1, 0)
	mi.scale = Vector3(0.3, 1.0, 1.0)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE, dur * 0.25)
	tw.tween_property(m, "albedo_color:a", 0.0, dur * 0.5).set_delay(dur * 0.5)
	tw.chain().tween_callback(mi.queue_free)
	return mi


## Imagem presa num personagem por `dur` (tontura girando, marca, chama). Some sozinha.
static func presa(alvo: Node3D, nome: String, altura: float, tam: float, dur: float, cor: Color = BRANCO, aditivo: bool = false, gira: float = 0.0, folha_4x4: bool = false, chave: String = "") -> MeshInstance3D:
	if not _ok(alvo):
		return null
	if chave != "" and alvo.has_meta(chave):
		var velho = alvo.get_meta(chave)
		if velho != null and is_instance_valid(velho):
			return velho
	var mi: MeshInstance3D
	if folha_4x4:
		mi = folha(alvo, alvo.global_position + Vector3(0, altura, 0), nome, tam, dur, cor, aditivo, true, 0.05)
	else:
		var bb := BaseMaterial3D.BILLBOARD_DISABLED if gira != 0.0 else BaseMaterial3D.BILLBOARD_ENABLED
		var m := material(nome, cor, aditivo, bb)
		var q: Mesh
		if gira != 0.0:
			var pm := PlaneMesh.new()
			pm.size = Vector2(tam, tam)
			q = pm
		else:
			q = _quad(Vector2(tam, tam))
		mi = _no(alvo, q, m)
		mi.position = Vector3(0, altura, 0)
		var tw := mi.create_tween().set_parallel(true)
		if gira != 0.0:
			tw.tween_property(mi, "rotation:y", TAU * gira * dur, dur)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.25).set_delay(maxf(0.0, dur - 0.25))
		tw.chain().tween_callback(mi.queue_free)
	if mi != null and chave != "":
		alvo.set_meta(chave, mi)
	return mi


## Bolha de casco em volta de um aliado (Tenaz do Carapaçu).
static func bolha_casco(alvo: Node3D, cor: Color, dur: float, raio: float = 1.15) -> MeshInstance3D:
	if not _ok(alvo):
		return null
	var m := material("casco", Color(cor.r * 0.55, cor.g * 0.55, cor.b * 0.55, 0.6), true, BaseMaterial3D.BILLBOARD_DISABLED)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.9, 0.9, 0.9)
	m.rim_enabled = false
	var s := SphereMesh.new()
	s.radius = raio
	s.height = raio * 2.0
	var mi := _no(alvo, s, m)
	mi.position = Vector3(0, 1.0, 0)
	mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween()
	tw.tween_property(mi, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(maxf(0.3, dur - 0.45))
	tw.tween_property(mi, "scale", Vector3.ONE * 0.1, 0.25)
	tw.tween_callback(mi.queue_free)
	return mi
