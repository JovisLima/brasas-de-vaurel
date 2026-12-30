## Fotografa um colosso do jogo em pose, com fundo transparente, para virar a frente de uma pintura da cinemática
## (tools/cinematica/pintar_colosso.py dá as pinceladas). Precisa de tela, no modo gráfico do jogo:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##   res://tests/posar_colosso.tscn -- <poses.json> <pasta>
## Cada pose do .json (o nome é o do arquivo que sai): "tipo", "clipe" e "tempo" (0 a 1), "giro" (graus), "camera" e "alvo"
## (em alturas do corpo), "abre" (graus), "tamanho", "luzes" [[cor, força, [giro x, giro y], sombra]], "ambiente" [cor, força],
## "ossos" {osso: [x, y, z]} (graus a mais, nos eixos do mundo).
extends Node

const EnemyScript = preload("res://scripts/enemy.gd")


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	var args := OS.get_cmdline_user_args()
	var poses: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	DirAccess.make_dir_recursive_absolute(args[1])
	for nome in poses:
		await _foto(nome, poses[nome], args[1])
	OS.delay_msec(1500)
	get_tree().quit()


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


func _foto(nome: String, p: Dictionary, pasta: String) -> void:
	var vp := SubViewport.new()
	var tam: Array = p.get("tamanho", [2560, 1440])
	vp.size = Vector2i(tam[0], tam[1])
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var amb: Array = p.get("ambiente", ["#6d82b4", 0.35])
	env.ambient_light_color = Color(amb[0])
	env.ambient_light_energy = amb[1]
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	for l in p["luzes"]:
		var sol := DirectionalLight3D.new()
		sol.light_color = Color(l[0])
		sol.light_energy = l[1]
		sol.rotation_degrees = Vector3(l[2][0], l[2][1], 0)
		sol.shadow_enabled = l[3]
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		vp.add_child(sol)
	var e = EnemyScript.new()
	e.kind = p["tipo"]
	vp.add_child(e)
	e.set_physics_process(false)
	var ap: AnimationPlayer = e.modelo._ap
	e.modelo.set_process(false)
	ap.play(p["clipe"])
	ap.seek(ap.current_animation_length * float(p["tempo"]), true)
	ap.pause()
	e.visual.rotation.y = PI + deg_to_rad(p.get("giro", 0.0))
	var alt: float = e.modelo.altura
	var esq: Skeleton3D = e.modelo.find_children("*", "Skeleton3D", true, false)[0]
	for osso in p.get("ossos", {}):
		var i := esq.find_bone(osso)
		var g := _v(p["ossos"][osso])
		var mundo := (esq.global_transform * esq.get_bone_global_pose(i)).basis.get_rotation_quaternion()
		var gira := Quaternion(Vector3.BACK, deg_to_rad(g.z)) * Quaternion(Vector3.UP, deg_to_rad(g.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(g.x))
		esq.set_bone_pose_rotation(i, esq.get_bone_pose_rotation(i) * (mundo.inverse() * gira * mundo))
	# sem fumaça nem brasas soltas: na pintura quem faz a névoa é o pintar_colosso.py
	for solto in e.find_children("*", "GPUParticles3D", true, false) + e.find_children("*", "CPUParticles3D", true, false):
		solto.visible = false
	for l in vp.find_children("*", "DirectionalLight3D", true, false):
		l.directional_shadow_max_distance = alt * 14.0
	var cam := Camera3D.new()
	cam.fov = p.get("abre", 30.0)
	cam.near = 0.05
	cam.far = alt * 30.0
	vp.add_child(cam)
	cam.position = _v(p["camera"]) * alt
	cam.look_at(_v(p["alvo"]) * alt)
	cam.make_current()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("POSE %s altura=%.2f" % [nome, alt])
	vp.queue_free()
	await get_tree().process_frame
