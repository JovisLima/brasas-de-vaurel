## Filma, sem o mapa, a escalada em três superfícies lado a lado: parede reta, encosta de 52 graus e pedra do cenário.
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x640 --fixed-fps 30 res://tests/video_escalada.tscn -- <pasta> [m|f] [arma] [de lado: 1]
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Pedras = preload("res://scripts/pedras.gd")
const Util = preload("res://scripts/util.gd")
const VEL := 2.6
const SEGUNDOS := 3.0

var gente: Array = []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta: String = a[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	var sexo: String = a[1] if a.size() > 1 else "m"
	var arma: String = a[2] if a.size() > 2 else "machado_madeira"
	var de_lado := a.size() > 3 and a[3] == "1"
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.5, 0.56, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-45, 150 if de_lado else 215, 0)
	sol.shadow_enabled = true
	add_child(sol)
	# as três paredes, longe umas das outras; o jogador sobe olhando para +Z
	_bloco(Vector3(0, 6, 2.5), Vector3(5, 16, 4), 0.0)
	_bloco(Vector3(40, 0, 0), Vector3(6, 4, 40), 38.0)
	_pedra(Vector3(80, -1, 3.0))
	var vistas: Array = []
	var tela := HBoxContainer.new()
	tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	tela.add_theme_constant_override("separation", 2)
	add_child(tela)
	for i in 3:
		var c := SubViewportContainer.new()
		c.stretch = true
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tela.add_child(c)
		var v := SubViewport.new()
		c.add_child(v)
		var cam := Camera3D.new()
		cam.fov = 36
		v.add_child(cam)
		vistas.append(cam)
		gente.append(_boneco(sexo, arma, i * 40.0))
	get_viewport().disable_3d = true
	for k in 5:
		await get_tree().physics_frame
	var n := 0
	var soltos := 0
	var medidos := 0
	for k in int(SEGUNDOS * 30.0) + 10:
		for i in 3:
			var g: Array = gente[i]
			var parado := k < 10
			g[2].escalando = true
			if not parado:
				g[3] += VEL * (0.79 if i == 1 else 1.0) / 30.0
			(g[0] as Node3D).global_position = _encostado(i * 40.0, g[3])
			var alvo: Vector3 = (g[0] as Node3D).global_position + Vector3(0, 0.95, 0.1)
			(vistas[i] as Camera3D).global_position = alvo + (Vector3(-4.6, 0.5, -0.6) if de_lado else Vector3(-2.6, 1.3, -3.6))
			(vistas[i] as Camera3D).look_at(alvo)
			var ct = g[2]._sk.get_node("ContatoEscalada")
			for m in ct.final:
				if k > 15 and not ct._apoio[m]["solto"]:
					medidos += 1
					soltos += 1 if ct.final[m] > 0.05 else 0
		await RenderingServer.frame_post_draw
		if k >= 10:
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q_%04d.jpg" % n), 0.93)
			n += 1
		await get_tree().process_frame
	print("quadros %d, apoios soltos %d de %d" % [n, soltos, medidos])
	get_tree().quit()


func _encostado(x: float, y: float) -> Vector3:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.4
	c.height = 1.7
	q.shape = c
	q.transform.origin = Vector3(x, y + 0.85, -14.0)
	q.motion = Vector3(0, 0, 40.0)
	var f := get_world_3d().direct_space_state.cast_motion(q)
	return Vector3(x, y, -14.0 + 40.0 * f[0])


func _bloco(p: Vector3, tam: Vector3, inclina: float) -> void:
	var b := StaticBody3D.new()
	b.position = p
	b.rotation_degrees.x = -90.0 + (90.0 - inclina) if inclina > 0.0 else 0.0
	add_child(b)
	var cx := BoxShape3D.new()
	cx.size = tam
	Util.collider(b, cx)
	var m := BoxMesh.new()
	m.size = tam
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.5, 0.44)
	mat.uv1_triplanar = true
	var ruido := NoiseTexture2D.new()
	ruido.noise = FastNoiseLite.new()
	ruido.color_ramp = Gradient.new()
	ruido.color_ramp.set_color(0, Color(0.6, 0.6, 0.6))
	mat.albedo_texture = ruido
	m.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = m
	b.add_child(mi)


func _pedra(p: Vector3) -> void:
	var no := Tripo.objeto(self, "cliff_wall_tall", Vector3(9, 14, 7))
	no.position = p
	var mi: MeshInstance3D = Tripo._malha(no)
	var b := StaticBody3D.new()
	b.collision_layer = 256
	add_child(b)
	var t := mi.global_transform
	b.global_position = t.origin
	var c := {"malha": mi.mesh, "t": t, "modelo": "cliff_wall_tall"}
	Util.collider(b, Pedras._forma(c))
	Pedras._marcar(b.get_child(0), c)


func _boneco(sexo: String, arma: String, x: float) -> Array:
	var raiz := CharacterBody3D.new()
	raiz.position = Vector3(x, 0, -10)
	add_child(raiz)
	var visual := Node3D.new()
	visual.rotation.y = PI
	raiz.add_child(visual)
	var m := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(m)
	Equipamento.arma(punho, arma)
	var c = Corpo.montar(m, raiz, punho)
	c.set_arma(arma)
	return [raiz, visual, c, 1.0]
