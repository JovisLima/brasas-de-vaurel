## Jogador: anda, ataca/coleta com o machado e constrói muros e torres.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")

const SPEED := 7.5
const GRAVITY := 22.0
const ATTACK_RANGE := 2.4
const ATTACK_COOLDOWN := 0.4
const ATTACK_DAMAGE := 20.0
const RESPAWN_TIME := 8.0

var main
var max_health := 100.0
var health := 100.0
var hit_radius := 0.5
var dead := false
var respawn_left := 0.0
var spawn_point := Vector3(0, 1, 6)
var facing := Vector3(0, 0, -1)
var attack_cd := 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var weapon: Node3D
var base_color := Color(0.22, 0.45, 0.72)


func _ready() -> void:
	add_to_group("players")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))

	visual = Node3D.new()
	add_child(visual)
	body_mesh = Util.mesh(visual, Util.capsule(0.4, 1.7), base_color, Vector3(0, 0.85, 0))
	# faixa clara na frente, para mostrar para onde o personagem olha
	Util.mesh(visual, Util.box(Vector3(0.5, 0.14, 0.2)), Color(0.95, 0.85, 0.6), Vector3(0, 1.4, -0.33))
	weapon = Node3D.new()
	weapon.position = Vector3(0.45, 1.0, 0)
	visual.add_child(weapon)
	Util.mesh(weapon, Util.box(Vector3(0.1, 0.1, 1.1)), Color(0.5, 0.36, 0.22), Vector3(0, 0, -0.55))
	Util.mesh(weapon, Util.box(Vector3(0.42, 0.3, 0.1)), Color(0.65, 0.66, 0.7), Vector3(0.12, 0, -1.02))

	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.75, 0.4)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.9
	lamp.position = Vector3(0, 2.2, 0)
	add_child(lamp)


func _physics_process(delta: float) -> void:
	if dead:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(input.x, 0, input.y)
	if dir.length() > 0.01:
		facing = dir.normalized()
		visual.rotation.y = Util.yaw_for(facing)
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	attack_cd -= delta
	if Input.is_action_pressed("attack") and attack_cd <= 0.0:
		_attack()
	if Input.is_action_just_pressed("build_wall"):
		main.try_build("muro", global_position + facing * 2.0, facing)
	if Input.is_action_just_pressed("build_tower"):
		main.try_build("torre", global_position + facing * 2.0, facing)

	# caiu da chapada na névoa
	if global_position.y < -10.0:
		global_position = spawn_point
		velocity = Vector3.ZERO
		take_damage(25.0)

	# o Sino-Brasa cura durante o dia
	if not main.is_night and is_instance_valid(main.bell):
		if Util.flat_dist(global_position, main.bell.global_position) < 8.0:
			health = minf(max_health, health + 8.0 * delta)


func _attack() -> void:
	attack_cd = ATTACK_COOLDOWN
	var tw := weapon.create_tween()
	weapon.rotation.y = 1.3
	tw.tween_property(weapon, "rotation:y", -1.3, 0.12)
	tw.tween_property(weapon, "rotation:y", 0.0, 0.15)

	for t in get_tree().get_nodes_in_group("hittable"):
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		var reach: float = to.length() - float(t.hit_radius)
		if reach > ATTACK_RANGE:
			continue
		if to.length() > 0.3 and facing.dot(to.normalized()) < 0.2:
			continue
		t.take_hit(ATTACK_DAMAGE, self)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if dead:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		health = 0.0
		dead = true
		respawn_left = RESPAWN_TIME
		visual.visible = false
		collision_layer = 0
		main.hud.toast("Você caiu! Volta em %d segundos." % int(RESPAWN_TIME))


func _respawn() -> void:
	dead = false
	health = max_health
	visual.visible = true
	collision_layer = 1
	global_position = spawn_point
	velocity = Vector3.ZERO
