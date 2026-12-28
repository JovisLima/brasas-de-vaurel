## Acha efeito de chão cortado em linha reta (o quadro é menor que o desenho): a cada foto do palco, desenha de cima e
## sozinho cada quadro deitado que está no ar e olha se ainda há cor encostada na beira dele. Precisa de tela e Forward+.
## Quem usa: palco_golpes.gd e palco_mago.gd com a opção `bordas=1`. Imprime "BORDA CORTADA ..." e guarda a imagem.
extends SubViewport

const LADO := 320
const CAMADA := 1 << 18
const VISIVEL := 0.05  # cor ou opacidade (0 a 1) que já se lê como linha
const PARTE := 1.5  # % da beira acesa; menos que isso é a ponta de uma rachadura

var pasta := ""
var piores := {}  # peça -> o pior valor já avisado
var _cam := Camera3D.new()


func _init() -> void:
	size = Vector2i(LADO, LADO)
	transparent_bg = true
	render_target_update_mode = UPDATE_DISABLED
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.cull_mask = CAMADA
	_cam.near = 0.05
	_cam.far = 60.0
	_cam.environment = Environment.new()
	_cam.environment.background_mode = Environment.BG_COLOR
	_cam.environment.background_color = Color(0, 0, 0, 0)
	add_child(_cam)


## O tempo do jogo para enquanto confere: as peças andam por Tween.
func conferir(raiz: Node, quando: String) -> void:
	world_3d = raiz.get_viewport().find_world_3d()
	var andava := Engine.time_scale
	Engine.time_scale = 0.0
	for n in _quadros(raiz):
		if is_instance_valid(n) and n.is_visible_in_tree():
			await _olhar(n, quando)
	Engine.time_scale = andava


func _quadros(raiz: Node) -> Array:
	var r: Array = []
	var fila: Array = [raiz]
	while not fila.is_empty():
		var n: Node = fila.pop_back()
		if n is MeshInstance3D and _deitado(n):
			r.append(n)
		fila.append_array(n.get_children())
	return r


## Quadro no plano do chão: a grade das peças (PlaneMesh) ou a malha que segue o relevo (Efeitos.malha_chao).
func _deitado(n: MeshInstance3D) -> bool:
	if n.mesh == null or n.global_transform.basis.y.normalized().y < 0.95:
		return false
	if n.mesh is PlaneMesh:
		return not n.mesh is QuadMesh and n.material_override is ShaderMaterial and "meio" in _nomes(n.material_override)
	if not n.mesh is ArrayMesh or n.mesh.get_surface_count() != 1 or n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return false
	var cx := n.mesh.get_aabb()
	if cx.size.y > 0.2 * minf(cx.size.x, cx.size.z):
		return false
	var cantos := 0  # quadro tem vértice nos quatro; anel, estrela e risco não
	for v in n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(absf(v.x - cx.get_center().x) - cx.size.x * 0.5) < 0.01 and absf(absf(v.z - cx.get_center().z) - cx.size.z * 0.5) < 0.01:
			cantos += 1
	return cantos == 4


func _nomes(m: ShaderMaterial) -> Array:
	return m.shader.get_shader_uniform_list().map(func(u): return u["name"]) if m.shader != null else []


func _olhar(n: MeshInstance3D, quando: String) -> void:
	var cx: AABB = n.custom_aabb if n.custom_aabb.size.length() > 0.01 else n.mesh.get_aabb()
	var esc := n.global_transform.basis.get_scale()
	var b := n.global_transform.basis.orthonormalized()
	var larg := maxf(cx.size.x * esc.x, cx.size.z * esc.z) * 1.1
	if larg < 0.3:
		return
	_cam.size = larg
	_cam.global_transform = Transform3D(Basis(b.x, -b.z, b.y), n.global_transform * cx.get_center() + b.y * 25.0)
	_cam.make_current()
	var era := n.layers
	n.layers = CAMADA
	render_target_update_mode = UPDATE_ONCE
	await RenderingServer.frame_post_draw
	var img := get_texture().get_image()
	if is_instance_valid(n):
		n.layers = era
	var mx := int(cx.size.x * esc.x / larg * LADO * 0.5) - 1
	var mz := int(cx.size.z * esc.z / larg * LADO * 0.5) - 1
	var alto := 0.0
	var acesos := 0
	for i in range(-mx, mx + 1):
		for z in [-mz, mz]:
			var f := _cor(img, i, z)
			alto = maxf(alto, f)
			acesos += 1 if f > VISIVEL else 0
	for i in range(-mz, mz + 1):
		for x in [-mx, mx]:
			var f := _cor(img, x, i)
			alto = maxf(alto, f)
			acesos += 1 if f > VISIVEL else 0
	var parte := 100.0 * acesos / float(4 * (mx + mz) + 4)
	if parte < PARTE:
		return
	var peca := "%s (%s)" % [String(n.name).lstrip("@").get_slice("@", 0).rstrip("0123456789"), _material(n)]
	if alto <= float(piores.get(peca, 0.0)) + 0.03:
		return
	piores[peca] = alto
	print("BORDA CORTADA %s: %.2f em %d%% da beira, quadro de %.1f x %.1f m, em %s" % [peca, alto, roundi(parte), cx.size.x * esc.x, cx.size.z * esc.z, quando])
	img.save_png(pasta.path_join("borda_%s_%s.png" % [quando, peca.validate_filename().replace(" ", "")]))


func _cor(img: Image, x: int, z: int) -> float:
	var c := img.get_pixel(clampi(LADO / 2 + x, 0, LADO - 1), clampi(LADO / 2 + z, 0, LADO - 1))
	return maxf(c.a, maxf(c.r, maxf(c.g, c.b)))


func _material(n: MeshInstance3D) -> String:
	var m := n.material_override if n.material_override != null else n.mesh.surface_get_material(0)
	if m is ShaderMaterial and m.shader != null:
		return m.shader.resource_path.get_file().get_basename()
	if m is BaseMaterial3D and m.albedo_texture != null:
		return m.albedo_texture.resource_path.get_file().get_basename()
	return "sem nome"
