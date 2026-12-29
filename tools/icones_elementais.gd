## Ícones das seis armas elementais e das armas de classe, no aro pintado das outras (o mesmo de tools/blender/icones_3d.py),
## com o brilho do elemento por trás.
## xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/icones_elementais.gd -- <pasta> [gravar] [id...]
## Sem "gravar" só os deixa em <pasta>, para conferir; com ele, grava assets/interface/icones/arma_<id>.png e os grandes de
## arte-interface/icones-armas. Sem ids, faz todos.
extends "res://tools/gerar_cetro.gd"

const MODELO := "res://assets/modelos/tripo/arm_%s.glb"
const ICONES := "res://assets/interface/icones/arma_%s.png"
const GRANDES := "/mnt/project-files/arte-interface/icones-armas/grande_arma_%s.png"
const FOLHA := "res://assets/interface/originais/icones.png"
## Por arma: elemento e as cópias do modelo [giro em graus (em volta da peça, para a câmera, na folha), tamanho na moldura
## (a folha vai de -1 a 1), meio, espelha].
const QUAIS := {
	"montante_caldeira": ["fogo", [[Vector3(0, 12, -45), 1.78, Vector3(0.0, 0.0, 0), false]]],
	"punhos_rocha": ["terra", [[Vector3(-24, 22, 24), 1.02, Vector3(-0.3, 0.16, -1.0), true], [Vector3(24, 22, -16), 1.18, Vector3(0.2, -0.12, 0.4), false]]],
	"foice_nevoa": ["sombra", [[Vector3(0, 8, -40), 1.74, Vector3(-0.05, -0.06, 0), false]]],
	"ancora_mare": ["agua", [[Vector3(0, 12, -45), 1.66, Vector3(0, 0, 0), false]]],
	"presas_eco": ["raio", [[Vector3(0, 10, 44), 1.7, Vector3(-0.02, 0.03, -0.6), true], [Vector3(0, 10, -44), 1.7, Vector3(0.02, 0.03, 0.4), false]]],
	"arco_sentinela": ["gelo", [[Vector3(0, 0, 45), 1.74, Vector3(0.06, 0.06, 0), false]]],
	"marreta_fornalha": ["fogo", [[Vector3(0, 12, -45), 1.62, Vector3(-0.02, -0.02, 0), false]]],
	"funda_batedor": ["terra", [[Vector3(24, 10, -24), 1.5, Vector3(0, 0, 0), false]]],
	"cetro_sal": ["gelo", [[Vector3(0, 10, -45), 1.64, Vector3(0, 0, 0), false]]],
	"bastao_andarilho": ["agua", [[Vector3(0, 10, -45), 1.64, Vector3(0, 0, 0), false]]],
	"maca_sino": ["raio", [[Vector3(0, 12, -45), 1.7, Vector3(0, 0, 0), false]]],
	"machado_gancho": ["terra", [[Vector3(0, 12, -45), 1.62, Vector3(-0.02, -0.02, 0), false]]],
	"harpa_bardo": ["raio", [[Vector3(-37, 8, -14), 1.46, Vector3(0, 0, 0), false]]],
	"arco_caca": ["terra", [[Vector3(0, 0, 45), 1.74, Vector3(0.06, 0.06, 0), false]]],
}
## Quem tem o modelo com outro nome (a funda na mão é viva: funda_viva.gd).
const EMPRESTA := {"funda_batedor": "funda"}
## Quanto cada peça engrossa, para ler em 64 pixels.
const GROSSA := {"montante_caldeira": 1.2, "foice_nevoa": 1.3, "ancora_mare": 1.15, "presas_eco": 1.25, "cetro_sal": 1.5, "bastao_andarilho": 1.6,
	"maca_sino": 1.3, "machado_gancho": 1.15, "marreta_fornalha": 1.1, "arco_caca": 1.25}
## Altura das pontas de cada arco no modelo, até onde a corda foi puxada, em alturas do modelo (como em arco_jogador.gd), e
## as cores da corda, da haste e do brilho dela, e da ponta da flecha.
const CORDA := {
	"arco_sentinela": {"cima": Vector2(-0.058, 0.985), "baixo": Vector2(-0.058, 0.015), "puxa": Vector2(-0.36, 0.45),
		"cores": [Color(0.86, 0.97, 1.0), Color(0.55, 0.86, 1.0), Color(0.2, 0.55, 0.85), Color(0.86, 0.97, 1.0)]},
	"arco_caca": {"cima": Vector2(-0.11, 0.985), "baixo": Vector2(-0.11, 0.015), "puxa": Vector2(-0.38, 0.5),
		"cores": [Color(0.93, 0.86, 0.68), Color(0.62, 0.42, 0.24), Color(0.12, 0.07, 0.03), Color(0.82, 0.84, 0.88)]},
}


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	var tam := 512
	var quadro := _aro(tam)
	var so := Array(args).slice(1).filter(func(a): return a != "gravar")
	for id in QUAIS:
		if not so.is_empty() and not id in so:
			continue
		var no: Node = load(MODELO % EMPRESTA.get(id, id)).instantiate()
		var mi: MeshInstance3D = no.find_children("*", "MeshInstance3D", true, false)[0]
		var mat := (mi.get_active_material(0) as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.roughness = 0.85
		var arma := await _pose(tam, mi.mesh, mat, id)
		no.free()
		var cor: Color = load("res://scripts/elementos.gd").cor(QUAIS[id][0])
		var final := _compor(_luz(quadro, arma, cor), arma)
		final.save_png(String(args[0]).path_join(id + ".png"))
		if args.has("gravar"):
			final.save_png(GRANDES % id)
			final.resize(64, 64, Image.INTERPOLATE_LANCZOS)
			final.save_png(ProjectSettings.globalize_path(ICONES % id))
	quit()


## O aro de cobre pintado (o do ícone de sal, na folha original), com o vão limpo e escuro.
func _aro(tam: int) -> Image:
	var aro := Image.load_from_file(ProjectSettings.globalize_path(FOLHA)).get_region(Rect2i(945, 2, 260, 260))
	aro.convert(Image.FORMAT_RGBA8)
	aro.resize(tam, tam, Image.INTERPOLATE_LANCZOS)
	var meio := Vector2.ONE * (tam - 1) * 0.5
	for y in tam:
		for x in tam:
			var r := Vector2(x, y).distance_to(meio) / (tam * 0.5)
			var longe := minf(Vector2(x, y).distance_to(Vector2(0.46, 0.44) * tam) / (tam * 0.442), 1.0)
			var chao := Color8(44, 27, 18).lerp(Color8(12, 8, 7), longe)
			var c := chao.lerp(aro.get_pixel(x, y), smoothstep(0.807, 0.823, r))
			c.a = 1.0 - smoothstep(0.953, 0.969, r)
			aro.set_pixel(x, y, c)
	return aro


## A arma sozinha, na pose da tabela, com as luzes do ícone do cetro.
func _pose(tam: int, mesh: Mesh, mat: Material, id: String) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(tam, tam)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	root.add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.55, 0.58)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.0
	cam.position = Vector3(0, 0, 5)
	vp.add_child(cam)
	for l in [[Color(1.0, 0.9, 0.78), 2.1, Vector3(-35, -40, 0)], [load("res://scripts/elementos.gd").cor(QUAIS[id][0]), 1.3, Vector3(20, 140, 0)]]:
		var sol := DirectionalLight3D.new()
		sol.light_color = l[0]
		sol.light_energy = l[1]
		sol.rotation_degrees = l[2]
		vp.add_child(sol)
	var cx := mesh.get_aabb()
	var comp := maxf(cx.size.x, maxf(cx.size.y, cx.size.z))
	var gordo := float(GROSSA.get(id, 1.0))
	for q in QUAIS[id][1]:
		var g: Vector3 = q[0]
		var h := Node3D.new()
		vp.add_child(h)
		# em volta da peça, depois a inclinação para a câmera e por fim o giro na folha
		h.basis = (Basis(Vector3.BACK, deg_to_rad(g.z)) * Basis(Vector3.RIGHT, deg_to_rad(g.y)) * Basis(Vector3.UP, deg_to_rad(g.x))).scaled(Vector3.ONE * float(q[1]) / comp)
		h.position = q[2]
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		h.add_child(mi)
		mi.scale = Vector3(gordo * (-1.0 if q[3] else 1.0), 1.0, gordo)
		mi.position = -cx.get_center() * mi.scale
		if CORDA.has(id):
			_corda(h, -cx.get_center(), CORDA[id])
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	vp.queue_free()
	return img


## A moldura com a luz do elemento atrás da arma.
func _luz(quadro: Image, arma: Image, cor: Color) -> Image:
	var tam := quadro.get_width()
	var a := PackedFloat32Array()
	a.resize(tam * tam)
	for y in tam:
		for x in tam:
			a[y * tam + x] = arma.get_pixel(x, y).a
	var halo := _borrar(_borrar(_dilatar(a, tam, 10), tam, 20), tam, 16)
	var out := quadro.duplicate() as Image
	for y in tam:
		for x in tam:
			var c := out.get_pixel(x, y)
			if c.a > 0.0:
				var v := halo[y * tam + x] * 0.5
				out.set_pixel(x, y, Color(c.r + cor.r * v, c.g + cor.g * v, c.b + cor.b * v, c.a).clamp())
	return out


## A corda puxada e a flecha do arco: sem elas ele vira um risco em 64 pixels.
func _corda(h: Node3D, meio: Vector3, c: Dictionary) -> void:
	var cor := StandardMaterial3D.new()
	cor.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cor.albedo_color = c["cores"][0]
	var ferro := cor.duplicate() as StandardMaterial3D
	ferro.albedo_color = c["cores"][3]
	var no := _em3(c["puxa"]) + meio
	for k in ["cima", "baixo"]:
		_vara(h, no, _em3(c[k]) + meio, 0.008, 0.008, cor)
	var haste := StandardMaterial3D.new()
	haste.albedo_color = c["cores"][1]
	haste.emission_enabled = true
	haste.emission = c["cores"][2]
	var bico := no + Vector3(0.74, 0, 0)
	_vara(h, no, bico, 0.015, 0.015, haste)
	_vara(h, bico - Vector3(0.03, 0, 0), bico + Vector3(0.16, 0, 0), 0.055, 0.0, ferro)
	for v in [1.0, -1.0]:
		_vara(h, no + Vector3(0.17, 0, 0), no + Vector3(0.0, 0.06 * v, 0), 0.006, 0.022, cor)


func _em3(v: Vector2) -> Vector3:
	return Vector3(v.x, v.y, 0.0)


func _vara(pai: Node3D, de: Vector3, ate: Vector3, r0: float, r1: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = de.distance_to(ate)
	c.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = mat
	pai.add_child(mi)
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, (ate - de).normalized())), (de + ate) * 0.5)
