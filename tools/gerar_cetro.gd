## Gera o Cetro de Brasa Negra por código (sem Blender): malha, textura-paleta, .glb e ícones.
## xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 --script tools/gerar_cetro.gd [-- refazer] [previa=<pasta>]
## Saídas (arquivos novos; só regrava se receber "refazer"):
##   assets/modelos/tripo/arm_cetro_brasa_negra.glb  (1 malha, 1 material com textura, Y para cima, ~1,59 m; o jogo escala pela altura)
##   assets/interface/icones/arma_cetro_brasa_negra.png  (64×64)
##   /mnt/project-files/arte-interface/icones-armas/grande_arma_cetro_brasa_negra.png  (512×512)
## A malha é uma superfície só com uma textura-paleta 128² (madeira, ferro, couro, cristal), porque
## Tripo.objeto usa a primeira malha e o primeiro material e equipamento.gd espera albedo_texture.
extends SceneTree

const GLB := "res://assets/modelos/tripo/arm_cetro_brasa_negra.glb"
const ICONE := "res://assets/interface/icones/arma_cetro_brasa_negra.png"
const GRANDE := "/mnt/project-files/arte-interface/icones-armas/grande_arma_cetro_brasa_negra.png"
const COMP := 1.45

# regiões da paleta (px): [x0, y0] de blocos 64×64
const R_MADEIRA := Vector2i(0, 0)
const R_FERRO := Vector2i(64, 0)
const R_COURO := Vector2i(0, 64)
const R_CRISTAL := Vector2i(64, 64)

var st := SurfaceTool.new()
var tex_alb: ImageTexture


func _initialize() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	var refazer := args.has("refazer")
	var previa := ""
	for a in args:
		if a.begins_with("previa="):
			previa = a.substr(7)
	_paleta()
	var mesh := _malha()
	print("cetro: triangulos=", _tris(mesh), " aabb=", mesh.get_aabb())
	var mat := StandardMaterial3D.new()
	mat.resource_name = "cetro_brasa_negra"
	mat.albedo_texture = tex_alb
	mat.roughness = 0.85
	mat.metallic = 0.15
	# sem emission_texture: equipamento.gd já põe a própria albedo como emissão fraca na mão, e no
	# OpenGL por software uma emission_texture gerada em código sai branca. O brilho do núcleo vai na albedo.
	mesh.surface_set_material(0, mat)
	if _pode(GLB, refazer):
		_exportar(mesh)
	if _pode(ICONE, refazer) or _pode(GRANDE, refazer) or previa != "":
		await _icone(mesh, refazer, previa)
	quit()


func _pode(caminho: String, refazer: bool) -> bool:
	var g := ProjectSettings.globalize_path(caminho)
	if FileAccess.file_exists(g) and not refazer:
		print("já existe, não regravo: ", caminho)
		return false
	return true


# ------------------------------------------------------------------ textura

func _paleta() -> void:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var madeira := Color("2a1e1a")
	var ferro := Color("1c1a20")
	var couro := Color("3b2a22")
	for y in 64:
		for x in 64:
			# madeira: veios ao longo do comprimento (v), variam com u
			var veio := 0.5 + 0.5 * sin(x * 0.9 + sin(y * 0.15 + x * 0.3) * 1.5)
			var c := madeira.lightened(0.10 * veio + rng.randf() * 0.04).darkened(0.12 * (1.0 - veio))
			img.set_pixel(R_MADEIRA.x + x, R_MADEIRA.y + y, c)
			# ferro: ruído fino e borda mais clara (bordas de anéis e garras pegam luz)
			var borda := 1.0 - clampf(minf(y, 63 - y) / 10.0, 0.0, 1.0)
			c = ferro.lightened(0.06 + rng.randf() * 0.05 + 0.18 * borda)
			img.set_pixel(R_FERRO.x + x, R_FERRO.y + y, c)
			# couro: tiras em diagonal (o enrolado) com sulco escuro
			var tira := fposmod(x * 0.5 + y, 10.0) / 10.0
			c = couro.lightened(0.06 + rng.randf() * 0.04)
			if tira < 0.18:
				c = couro.darkened(0.45)
			elif tira > 0.75:
				c = c.lightened(0.08)
			img.set_pixel(R_COURO.x + x, R_COURO.y + y, c)
			# cristal: de negro-violeta (x=0) a roxo vivo (x=63)
			var k := x / 63.0
			var cc := Color("140c1c").lerp(Color("4a1c7a"), smoothstep(0.0, 0.55, k)).lerp(Color("9a4be0"), smoothstep(0.55, 0.92, k))
			cc = cc.lerp(Color("d9c4ff"), smoothstep(0.93, 1.0, k) * 0.4)
			img.set_pixel(R_CRISTAL.x + x, R_CRISTAL.y + y, cc)
	img.generate_mipmaps()
	tex_alb = ImageTexture.create_from_image(img)


## UV dentro de um bloco 64×64 da paleta (u, v em 0..1), com margem para o mipmap não vazar.
func _uv(r: Vector2i, u: float, v: float) -> Vector2:
	return Vector2((r.x + 4.0 + clampf(u, 0.0, 1.0) * 56.0) / 128.0, (r.y + 4.0 + clampf(v, 0.0, 1.0) * 56.0) / 128.0)


# ------------------------------------------------------------------ malha

## Desvio da haste (levemente torta).
func _eixo(y: float) -> Vector3:
	return Vector3(0.011 * sin(y * 2.4) + 0.004 * sin(y * 6.3), y, 0.007 * sin(y * 3.3 + 1.0))


func _malha() -> ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 10
	# ponteira de ferro
	_torno([Vector2(0.0, 0.0), Vector2(0.012, 0.022), Vector2(0.026, 0.045), Vector2(0.027, 0.062), Vector2(0.021, 0.074)], lados, R_FERRO, false)
	# haste de madeira, afinando para baixo
	var perfil: Array = []
	for i in 19:
		var y := lerpf(0.07, 1.13, i / 18.0)
		perfil.append(Vector2(lerpf(0.019, 0.023, i / 18.0), y))
	_torno(perfil, lados, R_MADEIRA, true)
	# anéis de ferro
	for y in [0.255, 0.49, 0.78, 1.0]:
		var r := lerpf(0.019, 0.023, (y - 0.07) / 1.06)
		_torno([Vector2(r - 0.001, y - 0.016), Vector2(r + 0.008, y - 0.010), Vector2(r + 0.009, y), Vector2(r + 0.008, y + 0.010), Vector2(r - 0.001, y + 0.016)], lados, R_FERRO, false)
	# empunhadura de couro: tiras em relevo (a mão segura em ~0,37 m)
	var couro: Array = []
	var n := 8
	for i in n * 2 + 1:
		var y := lerpf(0.27, 0.475, i / float(n * 2))
		var r := lerpf(0.019, 0.023, (y - 0.07) / 1.06)
		couro.append(Vector2(r + (0.008 if i % 2 == 1 else 0.0035), y))
	_torno(couro, lados, R_COURO, true)
	# colar que segura as garras
	_torno([Vector2(0.022, 1.10), Vector2(0.032, 1.11), Vector2(0.032, 1.13), Vector2(0.05, 1.16), Vector2(0.06, 1.18), Vector2(0.052, 1.19), Vector2(0.03, 1.195)], lados, R_FERRO, false)
	# cristal facetado
	_cristal()
	# 3 garras retorcidas e 2 lascas menores de cristal presas no colar
	for k in 3:
		_garra(k * TAU / 3.0 + 0.4)
	var b := _eixo(1.17)
	_lasca(b + Vector3(0.045, 0.0, 0.03), Vector3(0.55, 1.0, 0.35).normalized(), 0.13, 0.022)
	_lasca(b + Vector3(-0.04, 0.0, -0.035), Vector3(-0.5, 1.0, -0.45).normalized(), 0.10, 0.018)
	var m := st.commit()
	return m


## Sólido de revolução em volta do eixo torto. perfil: Vector2(raio, y). Liso ou com quinas por segmento.
func _torno(perfil: Array, lados: int, reg: Vector2i, liso: bool) -> void:
	var nseg := perfil.size() - 1
	var nrm_seg: Array = []
	var comp_tot := 0.0
	for i in nseg:
		var a: Vector2 = perfil[i]
		var b: Vector2 = perfil[i + 1]
		var d := b - a
		nrm_seg.append(Vector2(d.y, -d.x).normalized())  # (radial, vertical)
		comp_tot += d.length()
	var acum := [0.0]
	for i in nseg:
		acum.append(float(acum[i]) + ((perfil[i + 1] as Vector2) - (perfil[i] as Vector2)).length())
	for i in nseg:
		var p0: Vector2 = perfil[i]
		var p1: Vector2 = perfil[i + 1]
		var n0: Vector2 = nrm_seg[i]
		var n1: Vector2 = nrm_seg[i]
		if liso:
			if i > 0:
				n0 = (n0 + nrm_seg[i - 1]).normalized()
			if i < nseg - 1:
				n1 = (n1 + nrm_seg[i + 1]).normalized()
		var c0 := _eixo(p0.y)
		var c1 := _eixo(p1.y)
		var v0 := float(acum[i]) / comp_tot
		var v1 := float(acum[i + 1]) / comp_tot
		for j in lados:
			var a0 := j * TAU / lados
			var a1 := (j + 1) * TAU / lados
			var q := [
				[c0 + Vector3(cos(a0), 0, sin(a0)) * p0.x, Vector3(cos(a0) * n0.x, n0.y, sin(a0) * n0.x), _uv(reg, j / float(lados), v0)],
				[c0 + Vector3(cos(a1), 0, sin(a1)) * p0.x, Vector3(cos(a1) * n0.x, n0.y, sin(a1) * n0.x), _uv(reg, (j + 1) / float(lados), v0)],
				[c1 + Vector3(cos(a1), 0, sin(a1)) * p1.x, Vector3(cos(a1) * n1.x, n1.y, sin(a1) * n1.x), _uv(reg, (j + 1) / float(lados), v1)],
				[c1 + Vector3(cos(a0), 0, sin(a0)) * p1.x, Vector3(cos(a0) * n1.x, n1.y, sin(a0) * n1.x), _uv(reg, j / float(lados), v1)],
			]
			if p0.x > 0.0001:
				_tri_auto(q[0], q[2], q[1])
			if p1.x > 0.0001:
				_tri_auto(q[0], q[3], q[2])


func _tri(a: Array, b: Array, c: Array) -> void:
	for v in [a, b, c]:
		st.set_normal(v[1])
		st.set_uv(v[2])
		st.add_vertex(v[0])


## Cristal: bipirâmide hexagonal alongada com raios irregulares; quinas duras, meio claro, pontas negras.
func _cristal() -> void:
	var lados := 6
	var base := _eixo(1.13)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var aneis := [[1.30, 0.072, 0.62], [1.38, 0.064, 0.95], [1.46, 0.040, 0.42]]
	var pts: Array = []
	for an in aneis:
		var anel: Array = []
		for j in lados:
			var a := j * TAU / lados + 0.25 + float(an[0]) * 0.8
			var r := float(an[1]) * rng.randf_range(0.82, 1.1)
			anel.append([Vector3(base.x + cos(a) * r, float(an[0]), base.z + sin(a) * r), float(an[2])])
		pts.append(anel)
	var fundo := [Vector3(base.x, 1.155, base.z), 0.05]
	var topo := [Vector3(base.x + 0.004, 1.585, base.z - 0.003), 0.08]
	for j in lados:
		var j1 := (j + 1) % lados
		_face(fundo, pts[0][j1], pts[0][j])
		for k in aneis.size() - 1:
			_face(pts[k][j], pts[k][j1], pts[k + 1][j1])
			_face(pts[k][j], pts[k + 1][j1], pts[k + 1][j])
		_face(pts[aneis.size() - 1][j], pts[aneis.size() - 1][j1], topo)


## Face plana do cristal (normal da face, para fora). Cada ponto é [posição, brilho 0..1].
func _face(a: Array, b: Array, c: Array, centro := Vector3.INF) -> void:
	if centro == Vector3.INF:
		centro = _eixo(1.37)
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	var nrm := (pb - pa).cross(pc - pa).normalized()
	if nrm.dot((pa + pb + pc) / 3.0 - centro) < 0.0:
		nrm = -nrm
	_tri_auto([pa, nrm, _uv(R_CRISTAL, float(a[1]), 0.5)], [pb, nrm, _uv(R_CRISTAL, float(b[1]), 0.5)], [pc, nrm, _uv(R_CRISTAL, float(c[1]), 0.5)])


## Lasca de cristal: bipirâmide de 5 lados a partir de `pe`, apontando para `dir`.
func _lasca(pe: Vector3, dir: Vector3, comp: float, raio: float) -> void:
	var n := dir.cross(Vector3.FORWARD).normalized()
	var b := dir.cross(n)
	var meio := pe + dir * comp * 0.35
	var anel: Array = []
	for j in 5:
		var a := j * TAU / 5.0
		anel.append([meio + (n * cos(a) + b * sin(a)) * raio, 0.8])
	var fundo := [pe, 0.1]
	var ponta := [pe + dir * comp, 0.55]
	var centro := pe + dir * comp * 0.4
	for j in 5:
		var j1 := (j + 1) % 5
		_face(fundo, anel[j1], anel[j], centro)
		_face(anel[j], anel[j1], ponta, centro)


## Garra de ferro: sobe do colar, abre e se curva por cima do cristal; seção achatada e torcida.
func _garra(ang: float) -> void:
	var base := _eixo(1.13)
	# (raio a partir do eixo, y, desvio lateral)
	var tr := [
		Vector3(0.040, 1.165, 0.0), Vector3(0.068, 1.215, 0.004), Vector3(0.088, 1.29, 0.012),
		Vector3(0.092, 1.37, 0.026), Vector3(0.078, 1.45, 0.040), Vector3(0.050, 1.51, 0.048), Vector3(0.020, 1.535, 0.040),
	]
	var esp := [0.024, 0.022, 0.019, 0.016, 0.013, 0.009, 0.0]
	var d := Vector3(cos(ang), 0, sin(ang))
	var e := Vector3(-sin(ang), 0, cos(ang))
	var caminho: Array = []
	for p in tr:
		caminho.append(base + d * p.x + Vector3(0, p.y - base.y, 0) + e * p.z)
	var lados := 5
	var aneis: Array = []
	for i in caminho.size():
		var t: Vector3 = (caminho[mini(i + 1, caminho.size() - 1)] - caminho[maxi(i - 1, 0)]).normalized()
		var n := (e - t * e.dot(t)).normalized()
		var b := t.cross(n)
		var giro := i * 0.32
		var anel: Array = []
		for j in lados + 1:
			var a := j * TAU / lados + giro
			var dir := n * cos(a) + b * sin(a) * 0.55
			anel.append([caminho[i] + dir * float(esp[i]), (n * cos(a) + b * sin(a) / 0.55).normalized(), _uv(R_FERRO, j / float(lados), i / float(caminho.size() - 1))])
		aneis.append(anel)
	for i in caminho.size() - 1:
		for j in lados:
			var q0: Array = aneis[i][j]
			var q1: Array = aneis[i][j + 1]
			var q2: Array = aneis[i + 1][j + 1]
			var q3: Array = aneis[i + 1][j]
			_tri_auto(q0, q1, q2)
			if float(esp[i + 1]) > 0.0:
				_tri_auto(q0, q2, q3)


## Triângulo com a ordem acertada pela normal dos vértices.
func _tri_auto(a: Array, b: Array, c: Array) -> void:
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var pc: Vector3 = c[0]
	var nf := (pb - pa).cross(pc - pa)
	var nv: Vector3 = a[1] + b[1] + c[1]
	if nf.dot(nv) > 0.0:
		_tri(a, c, b)
	else:
		_tri(a, b, c)


func _tris(m: ArrayMesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var idx = arr[Mesh.ARRAY_INDEX]
		t += (idx.size() if idx != null and idx.size() > 0 else arr[Mesh.ARRAY_VERTEX].size()) / 3
	return t


# ------------------------------------------------------------------ exportação

func _exportar(mesh: ArrayMesh) -> void:
	var raiz := Node3D.new()
	raiz.name = "cetro_brasa_negra"
	var mi := MeshInstance3D.new()
	mi.name = "cetro"
	mi.mesh = mesh
	raiz.add_child(mi)
	mi.owner = raiz
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	var err := doc.append_from_scene(raiz, est)
	if err == OK:
		err = doc.write_to_filesystem(est, ProjectSettings.globalize_path(GLB))
	print("glb: ", GLB, " err=", err)
	raiz.free()


# ------------------------------------------------------------------ ícone

func _icone(mesh: ArrayMesh, refazer: bool, previa: String) -> void:
	var tam := 512
	var moldura := await _render(tam, mesh, true, false)
	var arma := await _render(tam, mesh, false, true)
	var final := _compor(moldura, arma)
	if previa != "":
		DirAccess.make_dir_recursive_absolute(previa)
		final.save_png(previa.path_join("icone_512.png"))
		(await _render(tam, mesh, false, false, true)).save_png(previa.path_join("lado.png"))
	if _pode(GRANDE, refazer):
		final.save_png(GRANDE)
		print("ícone grande: ", GRANDE)
	if _pode(ICONE, refazer):
		var p := final.duplicate() as Image
		p.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		p.save_png(ProjectSettings.globalize_path(ICONE))
		print("ícone: ", ICONE)


## Desenha a moldura (cobre com rebites e fundo escuro) ou só a arma na diagonal, fundo transparente.
func _render(tam: int, mesh: ArrayMesh, moldura: bool, arma: bool, lado := false) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(tam, tam)
	vp.transparent_bg = not lado
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR if lado else Environment.BG_CLEAR_COLOR
	env.background_color = Color(0.35, 0.35, 0.38)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.5)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(0, 0, 5)
	vp.add_child(cam)
	# luz quente lateral (de cima à esquerda) e um contra-luz frio fraco
	var sol := DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.88, 0.75)
	sol.light_energy = 1.7
	sol.rotation = Vector3(deg_to_rad(-35), deg_to_rad(-40), 0)
	vp.add_child(sol)
	var contra := DirectionalLight3D.new()
	contra.light_color = Color(0.6, 0.45, 1.0)
	contra.light_energy = 1.2
	contra.rotation = Vector3(deg_to_rad(20), deg_to_rad(140), 0)
	vp.add_child(contra)
	if moldura:
		_moldura(vp)
	if arma or lado:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		vp.add_child(mi)
		var cen := Vector3(0, COMP * 0.5, 0)
		if lado:
			# vista de lado da cabeça e do punho, para conferir a forma
			mi.position = Vector3(0, -1.0, 0)
			mi.rotation.y = 0.5
			cam.size = 1.2
		else:
			# diagonal: punho embaixo à esquerda, cristal em cima à direita; mais grossa que o real para ler pequeno
			var h := Node3D.new()
			vp.add_child(h)
			mi.reparent(h)
			mi.position = -cen
			mi.scale = Vector3(1.55, 1.0, 1.55)
			h.rotation = Vector3(0.25, 0.0, -PI / 4.0)
			h.scale = Vector3.ONE * 1.6 / COMP * 1.42
			h.position = Vector3(-0.07, -0.07, 0)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return img


func _moldura(vp: SubViewport) -> void:
	var fundo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.86
	disco.bottom_radius = 0.86
	disco.height = 0.02
	disco.radial_segments = 64
	fundo.mesh = disco
	fundo.rotation.x = PI / 2.0
	fundo.position.z = -0.3
	var mf := StandardMaterial3D.new()
	mf.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.42, 0.4)
	g.fill_to = Vector2(1.0, 0.95)
	var gr := Gradient.new()
	gr.set_color(0, Color("3a1f15"))
	gr.set_color(1, Color("140806"))
	g.gradient = gr
	mf.albedo_texture = g
	fundo.material_override = mf
	vp.add_child(fundo)
	var cobre := StandardMaterial3D.new()
	cobre.albedo_color = Color("8e5434")
	cobre.metallic = 0.45
	cobre.roughness = 0.6
	var anel := MeshInstance3D.new()
	var tor := TorusMesh.new()
	tor.inner_radius = 0.80
	tor.outer_radius = 0.97
	tor.rings = 64
	tor.ring_segments = 16
	anel.mesh = tor
	anel.rotation.x = PI / 2.0
	anel.scale = Vector3(1, 0.45, 1)
	anel.material_override = cobre
	vp.add_child(anel)
	var esc := StandardMaterial3D.new()
	esc.albedo_color = Color("5a2c18")
	esc.roughness = 0.8
	var borda := MeshInstance3D.new()
	var tb := TorusMesh.new()
	tb.inner_radius = 0.79
	tb.outer_radius = 0.815
	tb.rings = 64
	borda.mesh = tb
	borda.rotation.x = PI / 2.0
	borda.position.z = 0.02
	borda.material_override = esc
	vp.add_child(borda)
	for i in 12:
		var a := i * TAU / 12.0 + PI / 12.0
		var r := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.032
		s.height = 0.04
		r.mesh = s
		r.position = Vector3(cos(a) * 0.885, sin(a) * 0.885, 0.07)
		r.material_override = cobre
		vp.add_child(r)


## Moldura + arma com contorno escuro (alfa dilatado) e sombra suave deslocada.
func _compor(moldura: Image, arma: Image) -> Image:
	var tam := moldura.get_width()
	var out := moldura.duplicate() as Image
	var alfa := PackedFloat32Array()
	alfa.resize(tam * tam)
	for y in tam:
		for x in tam:
			alfa[y * tam + x] = arma.get_pixel(x, y).a
	# brilho violeta em volta do cristal (pixels roxos da arma), como o halo do ícone do Fuso
	var roxo := PackedFloat32Array()
	roxo.resize(tam * tam)
	for y in tam:
		for x in tam:
			var p := arma.get_pixel(x, y)
			# só a cabeça (canto de cima à direita): o contra-luz violeta também tinge a haste
			roxo[y * tam + x] = p.a if x - y > tam * 0.35 and p.b > 0.45 and p.b > p.g * 1.8 and p.r > p.g * 1.3 else 0.0
	var halo := _borrar(_borrar(_dilatar(roxo, tam, 6), tam, 14), tam, 10)
	var cont := _dilatar(alfa, tam, 5)
	var somb := _borrar(_dilatar(alfa, tam, 4), tam, 6)
	var desl := 9
	for y in tam:
		for x in tam:
			var c := out.get_pixel(x, y)
			var sx := x - desl
			var sy := y - desl
			if sx >= 0 and sy >= 0:
				var sa := somb[sy * tam + sx] * 0.6
				c = _sobre(c, Color(0.03, 0.01, 0.02, sa))
			var hv := minf(halo[y * tam + x] * 1.6, 1.0)
			if c.a > 0.0:
				c = Color(c.r + 0.55 * hv, c.g + 0.22 * hv, c.b + 0.95 * hv, c.a)
			else:
				c = Color(0.6, 0.3, 1.0, hv * 0.7)
			c = _sobre(c, Color(0.07, 0.03, 0.06, cont[y * tam + x]))
			var a := arma.get_pixel(x, y)
			c = _sobre(c, a)
			out.set_pixel(x, y, c)
	return out


func _sobre(baixo: Color, cima: Color) -> Color:
	var a := cima.a + baixo.a * (1.0 - cima.a)
	if a <= 0.0001:
		return Color(0, 0, 0, 0)
	var rgb := (Vector3(cima.r, cima.g, cima.b) * cima.a + Vector3(baixo.r, baixo.g, baixo.b) * baixo.a * (1.0 - cima.a)) / a
	return Color(rgb.x, rgb.y, rgb.z, a)


func _dilatar(src: PackedFloat32Array, tam: int, r: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(tam * tam)
	var out := PackedFloat32Array()
	out.resize(tam * tam)
	for y in tam:
		for x in tam:
			var m := 0.0
			for k in range(maxi(0, x - r), mini(tam, x + r + 1)):
				m = maxf(m, src[y * tam + k])
			tmp[y * tam + x] = m
	for y in tam:
		for x in tam:
			var m := 0.0
			for k in range(maxi(0, y - r), mini(tam, y + r + 1)):
				m = maxf(m, tmp[k * tam + x])
			out[y * tam + x] = m
	return out


func _borrar(src: PackedFloat32Array, tam: int, r: int) -> PackedFloat32Array:
	var tmp := PackedFloat32Array()
	tmp.resize(tam * tam)
	var out := PackedFloat32Array()
	out.resize(tam * tam)
	var n := float(2 * r + 1)
	for y in tam:
		for x in tam:
			var s := 0.0
			for k in range(x - r, x + r + 1):
				s += src[y * tam + clampi(k, 0, tam - 1)]
			tmp[y * tam + x] = s / n
	for y in tam:
		for x in tam:
			var s := 0.0
			for k in range(y - r, y + r + 1):
				s += tmp[clampi(k, 0, tam - 1) * tam + x]
			out[y * tam + x] = s / n
	return out
