## Galeria dos modelos (assets/modelos/tripo): folhas de 8x4 com o material do jogo, luz neutra.
## godot --path . --resolution 1600x900 res://tests/galeria_modelos.tscn -- <pasta>
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const COLS := 8
const LINHAS := 4
var pasta := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.42, 0.43, 0.45)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -40, 0)
	sol.light_energy = 1.3
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = LINHAS * 2.2 + 0.6
	cam.position = Vector3(COLS * 1.1, 6.0, LINHAS * 1.1 + 9.0)
	cam.look_at(Vector3(COLS * 1.1, 0.4, LINHAS * 1.1 - 0.6))
	add_child(cam)
	_rodar.call_deferred()


func _rodar() -> void:
	var nomes: Array = []
	for f in DirAccess.get_files_at("res://assets/modelos/tripo"):
		var g := String(f).replace(".remap", "").replace(".import", "")
		if g.ends_with(".glb") and not nomes.has(g.get_basename()):
			nomes.append(g.get_basename())
	nomes.sort()
	var por := COLS * LINHAS
	var folha := 0
	var i := 0
	while i < nomes.size():
		var grupo := Node3D.new()
		add_child(grupo)
		for k in por:
			if i + k >= nomes.size():
				break
			var nome: String = nomes[i + k]
			var c := k % COLS
			var l := k / COLS
			var cel := Node3D.new()
			cel.position = Vector3(c * 2.2 + 1.1, 0, l * 2.2)
			grupo.add_child(cel)
			var n := Tripo.objeto(cel, nome, Vector3(0, 1.6, 0))
			var aabb_l: float = maxf(n.scale.x, n.scale.z)
			# não deixa passar da célula na largura
			var mi := n.find_children("*", "MeshInstance3D", true, false)
			if mi.size() > 0:
				var bx: AABB = (mi[0] as MeshInstance3D).get_aabb()
				var larg := maxf(bx.size.x, bx.size.z) * aabb_l
				if larg > 1.9:
					cel.scale = Vector3.ONE * (1.9 / larg)
			var lb := Label3D.new()
			lb.text = nome
			lb.font_size = 26
			lb.pixel_size = 0.006
			lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lb.position = Vector3(0, -0.15, 0.9)
			lb.modulate = Color.WHITE
			lb.outline_size = 6
			cel.add_child(lb)
		for t in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("galeria_%02d.png" % folha))
		print("folha ", folha)
		folha += 1
		i += por
		grupo.queue_free()
		await get_tree().process_frame
	get_tree().quit()
