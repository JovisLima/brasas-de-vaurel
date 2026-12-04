## Cena principal do protótipo: monta a chapada, controla dia/noite, ondas e o colosso.
extends Node3D

const Util = preload("res://scripts/util.gd")
const PlayerScript = preload("res://scripts/player.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ResourceScript = preload("res://scripts/resource_node.gd")
const BellScript = preload("res://scripts/bell.gd")
const StructureScript = preload("res://scripts/structure.gd")
const HudScript = preload("res://scripts/hud.gd")

const PLATEAU_RADIUS := 38.0
const DAY_LENGTH := 75.0
const NIGHT_LENGTH := 55.0
const FINAL_NIGHT := 3
const CAMERA_OFFSET := Vector3(0, 20, 15)

const DAY_SKY := Color(0.64, 0.7, 0.76)
const NIGHT_SKY := Color(0.07, 0.07, 0.13)
const DAY_MIST := Color(0.88, 0.9, 0.93, 0.9)
const NIGHT_MIST := Color(0.22, 0.2, 0.3, 0.9)

var rng := RandomNumberGenerator.new()
var player
var bell
var colossus
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var mist_mat: StandardMaterial3D
var hud
var is_night := false
var phase_left := DAY_LENGTH
var day := 1
var spawn_queue := 0
var spawn_timer := 0.0
var state := "playing"  # playing, lost, won


func _ready() -> void:
	rng.randomize()
	Game.reset()
	_build_environment()
	_build_plateau()

	bell = BellScript.new()
	add_child(bell)
	bell.destroyed.connect(_on_bell_destroyed)

	_scatter_resources()

	player = PlayerScript.new()
	player.main = self
	add_child(player)
	player.spawn_point = Vector3(0, 1, 6)
	player.global_position = player.spawn_point

	camera = Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.global_position = player.global_position + CAMERA_OFFSET
	camera.look_at(player.global_position)

	hud = HudScript.new()
	add_child(hud)
	hud.show_message("Dia 1\nColete madeira e pedra. Quando a névoa subir, proteja o Sino-Brasa.", 6.0)


# ---------------------------------------------------------------- mundo

func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DAY_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = DAY_SKY
	env.fog_density = 0.006
	env.fog_height = -2.0
	env.fog_height_density = 0.15
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.3
	sun.light_color = Color(1.0, 0.93, 0.82)
	add_child(sun)

	# o mar de névoa (Névoa Funda) abaixo das chapadas
	var mist := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(700, 700)
	mist.mesh = plane
	mist_mat = StandardMaterial3D.new()
	mist_mat.albedo_color = DAY_MIST
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.material_override = mist_mat
	mist.position = Vector3(0, -7, 0)
	add_child(mist)


func _build_plateau() -> void:
	var ground := StaticBody3D.new()
	add_child(ground)
	var shape := CylinderShape3D.new()
	shape.radius = PLATEAU_RADIUS
	shape.height = 30.0
	Util.collider(ground, shape, Vector3(0, -15, 0))
	Util.mesh(ground, Util.cyl(PLATEAU_RADIUS, PLATEAU_RADIUS * 0.7, 30.0, 48), Color(0.52, 0.42, 0.33), Vector3(0, -15.05, 0))
	Util.mesh(ground, Util.cyl(PLATEAU_RADIUS, PLATEAU_RADIUS, 0.1, 48), Color(0.36, 0.5, 0.3), Vector3(0, -0.05, 0))
	# terreiro de terra batida ao redor do sino
	Util.mesh(ground, Util.cyl(9.0, 9.0, 0.02, 32), Color(0.55, 0.45, 0.32), Vector3(0, 0.01, 0))

	# chapadas distantes, só cenário
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var dist := rng.randf_range(95.0, 170.0)
		var r := rng.randf_range(12.0, 30.0)
		var h := rng.randf_range(30.0, 50.0)
		var top := rng.randf_range(-6.0, 6.0)
		var deco := Node3D.new()
		add_child(deco)
		deco.position = Vector3(cos(a) * dist, top - h / 2.0, sin(a) * dist)
		Util.mesh(deco, Util.cyl(r, r * 0.65, h, 24), Color(0.5, 0.41, 0.34), Vector3.ZERO)
		Util.mesh(deco, Util.cyl(r, r, 0.2, 24), Color(0.38, 0.5, 0.32), Vector3(0, h / 2.0, 0))


func _scatter_resources() -> void:
	var placed: Array[Vector3] = []
	var counts := {"madeira": 32, "pedra": 16}
	for kind in counts:
		var n := 0
		var tries := 0
		while n < int(counts[kind]) and tries < 2000:
			tries += 1
			var a := rng.randf() * TAU
			var d := rng.randf_range(10.0, PLATEAU_RADIUS - 3.0)
			var pos := Vector3(cos(a) * d, 0, sin(a) * d)
			var ok := true
			for p in placed:
				if p.distance_to(pos) < 3.0:
					ok = false
					break
			if not ok:
				continue
			var node = ResourceScript.new()
			node.kind = kind
			add_child(node)
			node.global_position = pos
			placed.append(pos)
			n += 1


# ---------------------------------------------------------------- ciclo

func _process(delta: float) -> void:
	_update_camera(delta)
	_update_lighting(delta)
	if Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
		return
	if state != "playing":
		return

	phase_left -= delta
	if phase_left <= 0.0:
		if is_night:
			if day == FINAL_NIGHT and is_instance_valid(colossus):
				phase_left = 0.0  # a noite final só acaba quando o colosso cair
			else:
				_start_day()
		else:
			_start_night()

	if spawn_queue > 0:
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_timer = rng.randf_range(0.5, 1.5)
			spawn_queue -= 1
			_spawn_enemy(false)

	_update_hud()


func _start_night() -> void:
	is_night = true
	phase_left = NIGHT_LENGTH
	spawn_queue = 3 + day * 3
	spawn_timer = 2.0
	if day == FINAL_NIGHT:
		_spawn_enemy(true)
		hud.show_message("Noite %d\nCarapaçu emergiu da névoa!" % day, 5.0)
	else:
		hud.show_message("Noite %d\nOs Enfumados sobem da névoa!" % day, 4.0)


func _start_day() -> void:
	is_night = false
	day += 1
	phase_left = DAY_LENGTH
	bell.heal(120.0)
	var extra := "Amanhã à noite vem algo grande." if day == FINAL_NIGHT else "Reforce a vila."
	hud.show_message("Dia %d\n%s" % [day, extra], 4.0)


func _spawn_enemy(as_colossus: bool) -> void:
	var a := rng.randf() * TAU
	var r := PLATEAU_RADIUS - (4.0 if as_colossus else 1.5)
	var e = EnemyScript.new()
	e.main = self
	e.is_colossus = as_colossus
	add_child(e)
	e.global_position = Vector3(cos(a) * r, 0.3, sin(a) * r)
	e.died.connect(_on_enemy_died)
	if as_colossus:
		colossus = e


func _on_enemy_died(e) -> void:
	if e == colossus and state == "playing":
		state = "won"
		hud.set_boss("")
		hud.show_message("Carapaçu caiu! A vila sobreviveu.\nFim do protótipo. Aperte R para jogar de novo.", 0.0)


func _on_bell_destroyed() -> void:
	if state != "playing":
		return
	state = "lost"
	hud.show_message("O Sino-Brasa se apagou...\nAperte R para tentar de novo.", 0.0)


## Chamado pelo jogador para erguer um muro ou uma torre na frente dele.
func try_build(kind: String, pos: Vector3, facing: Vector3) -> void:
	if state != "playing":
		return
	pos.y = 0.0
	if Vector2(pos.x, pos.z).length() > PLATEAU_RADIUS - 1.5:
		hud.toast("Muito perto da borda.")
		return
	if Util.flat_dist(pos, bell.global_position) < 3.5:
		hud.toast("Muito perto do Sino-Brasa.")
		return
	for n in get_tree().get_nodes_in_group("structures"):
		if Util.flat_dist(pos, n.global_position) < 1.3:
			hud.toast("Já tem uma construção aqui.")
			return
	if not Game.pay(kind):
		hud.toast("Falta material: %s." % Game.cost_text(kind))
		return
	var s = StructureScript.new()
	s.kind = kind
	s.main = self
	add_child(s)
	s.global_position = pos
	s.rotation.y = Util.yaw_for(facing)


# ---------------------------------------------------------------- câmera, luz, HUD

func _update_camera(delta: float) -> void:
	if player == null:
		return
	var goal: Vector3 = player.global_position + CAMERA_OFFSET
	camera.global_position = camera.global_position.lerp(goal, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(camera.global_position - CAMERA_OFFSET)


func _update_lighting(delta: float) -> void:
	var k := clampf(delta * 0.7, 0.0, 1.0)
	var n := 1.0 if is_night else 0.0
	sun.light_energy = lerpf(sun.light_energy, lerpf(1.3, 0.12, n), k)
	sun.light_color = sun.light_color.lerp(Color(0.55, 0.6, 1.0) if is_night else Color(1.0, 0.93, 0.82), k)
	env.ambient_light_energy = lerpf(env.ambient_light_energy, lerpf(0.7, 0.2, n), k)
	env.background_color = env.background_color.lerp(NIGHT_SKY if is_night else DAY_SKY, k)
	env.fog_light_color = env.background_color
	mist_mat.albedo_color = mist_mat.albedo_color.lerp(NIGHT_MIST if is_night else DAY_MIST, k)


func _update_hud() -> void:
	var phase := "Noite" if is_night else "Dia"
	var left := "até o colosso cair" if (is_night and day == FINAL_NIGHT) else "%ds restantes" % int(ceil(phase_left))
	hud.set_status("%s %d  ·  %s\nVida %d/%d    Sino-Brasa %d/%d" % [
		phase, day, left,
		int(player.health), int(player.max_health),
		int(bell.health), int(bell.max_health),
	])
	if is_instance_valid(colossus):
		hud.set_boss("Carapaçu  %d / %d" % [int(colossus.health), int(colossus.max_health)])
	else:
		hud.set_boss("")
