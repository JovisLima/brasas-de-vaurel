## Vitrine das 12 rochas do Meshy (pen_musgo, pen_ruina, pen_laje) de frente, para conferir a face
## trabalhada (+Z) e as proporções. Uso: godot --path . res://tests/vitrine_rochas.tscn -- <arquivo.png>
extends Node3D

const Lajes = preload("res://scripts/lajes.gd")


func _ready() -> void:
	var pecas := ["cliff_wall_tall", "cliff_corner", "cliff_low_ridge"]
	for k in ["pen_musgo", "pen_ruina", "pen_laje"]:
		for i in 4:
			pecas.append("%s#%d" % [k, i])
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		pecas = pecas.filter(func(n): return n.begins_with(args[1]))
	var x := 0.0
	var fila := 0
	for p in pecas:
		var m: Array = Lajes._malha(p)
		var mi := MeshInstance3D.new()
		mi.mesh = m[0]
		var prop: Vector2 = m[4]
		# cada peça com 2 m de altura, na proporção natural, a face trabalhada para a câmera (+Z)
		var esc := Vector3(prop.x * 2.0, 2.0, prop.y * 2.0)
		var t: Transform3D = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * Transform3D(Basis.from_scale(esc), Vector3.ZERO) * (m[3] as Transform3D)
		mi.transform = Transform3D(t.basis, t.origin + Vector3(x, 0, -fila * 7.0))
		add_child(mi)
		print(p, " proporção ", prop)
		x += prop.x * 2.0 + 0.8
		if x > 22.0:
			x = 0.0
			fila += 1
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(minf(x, 22.0) * 0.5, 5, 11)
	cam.look_at(Vector3(minf(x, 22.0) * 0.5, 1, -2.0 * fila))
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sol)
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.6, 0.7, 0.8)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.5, 0.5, 0.5)
	add_child(amb)
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0] if args.size() > 0 else "user://vitrine_rochas.png")
	get_tree().quit()
