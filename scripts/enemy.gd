## Enfumado: sobe da névoa à noite e ataca jogadores, construções e o Sino-Brasa.
## Com is_colossus = true vira Carapaçu, o primeiro colosso: lento, enorme e com pancada em área.
extends CharacterBody3D

signal died(enemy)

const Util = preload("res://scripts/util.gd")

const GRAVITY := 22.0

var main
var is_colossus := false
var max_health := 60.0
var health := 60.0
var speed := 3.4
var damage := 8.0
var reach := 1.2
var hit_radius := 0.6
var attack_interval := 1.1
var windup_time := 0.25
var aggro_range := 8.0

var attack_cd := 0.0
var windup_left := 0.0
var retarget_cd := 0.0
var target: Node3D
var knockback := Vector3.ZERO
var stuck_time := 0.0
var sidestep_left := 0.0
var sidestep_sign := 1.0
var stun_left := 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var base_color := Color(0.2, 0.18, 0.23)


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("hittable")
	var s := 1.0
	if is_colossus:
		s = 3.0
		max_health = 1500.0
		speed = 1.7
		damage = 45.0
		reach = 2.2
		hit_radius = 2.0
		attack_interval = 2.6
		windup_time = 0.8
		aggro_range = 5.0
		base_color = Color(0.33, 0.27, 0.2)
	else:
		speed = randf_range(3.0, 3.8)
	health = max_health

	var shape := CapsuleShape3D.new()
	shape.radius = 0.45 * s
	shape.height = 1.6 * s
	Util.collider(self, shape, Vector3(0, 0.8 * s, 0))

	visual = Node3D.new()
	add_child(visual)
	body_mesh = Util.mesh(visual, Util.capsule(0.45 * s, 1.6 * s), base_color, Vector3(0, 0.8 * s, 0))
	var ember := Color(1.0, 0.42, 0.1)
	Util.mesh(visual, Util.sphere(0.08 * s), ember, Vector3(-0.15 * s, 1.25 * s, -0.38 * s), 5.0)
	Util.mesh(visual, Util.sphere(0.08 * s), ember, Vector3(0.15 * s, 1.25 * s, -0.38 * s), 5.0)
	if is_colossus:
		# carapaça de pedra nas costas
		var shell := Util.mesh(visual, Util.sphere(1.7), Color(0.42, 0.36, 0.28), Vector3(0, 3.0, 0.5))
		shell.scale = Vector3(1.2, 0.75, 1.3)
		for i in 5:
			var x := -1.2 + 0.6 * i
			Util.mesh(visual, Util.cyl(0.0, 0.25, 0.9, 6), Color(0.55, 0.3, 0.15), Vector3(x, 4.2, 0.5), 1.5)
	else:
		# fiapos de fumaça
		var wisp := Util.mesh(visual, Util.sphere(0.3), Color(0.35, 0.35, 0.4), Vector3(0, 1.7, 0.15))
		wisp.scale = Vector3(1.0, 0.6, 1.0)


func _physics_process(delta: float) -> void:
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta

	if stun_left > 0.0:
		stun_left -= delta
		visual.rotation.z = sin(stun_left * 30.0) * 0.12
		velocity.x = knockback.x
		velocity.z = knockback.z
		knockback = knockback.move_toward(Vector3.ZERO, 25.0 * delta)
		move_and_slide()
		if stun_left <= 0.0:
			visual.rotation.z = 0.0
		return

	retarget_cd -= delta
	if retarget_cd <= 0.0 or not _alive(target):
		retarget_cd = 0.5
		target = _pick_target()

	attack_cd -= delta
	var move := Vector3.ZERO

	if windup_left > 0.0:
		windup_left -= delta
		if windup_left <= 0.0:
			_strike()
	elif _alive(target):
		var to := target.global_position - global_position
		to.y = 0.0
		var dist := to.length()
		var target_radius: float = target.hit_radius
		if dist > reach + target_radius:
			move = to.normalized() * speed
		elif attack_cd <= 0.0:
			attack_cd = attack_interval
			windup_left = windup_time
			_telegraph()
		if dist > 0.05:
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(to.normalized()), 10.0 * delta)

	if sidestep_left > 0.0:
		sidestep_left -= delta
		move = move.rotated(Vector3.UP, sidestep_sign * 1.2)

	velocity.x = move.x + knockback.x
	velocity.z = move.z + knockback.z
	knockback = knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	move_and_slide()

	# desvia de árvores e pedras quando fica preso
	var real := get_real_velocity()
	real.y = 0.0
	if move.length() > 0.1 and real.length() < speed * 0.25 and sidestep_left <= 0.0:
		stuck_time += delta
		if stuck_time > 0.4:
			stuck_time = 0.0
			sidestep_left = 0.7
			sidestep_sign = 1.0 if randf() < 0.5 else -1.0
	else:
		stuck_time = 0.0

	if global_position.y < -14.0:
		queue_free()


func _alive(t) -> bool:
	return t != null and is_instance_valid(t) and float(t.health) > 0.0


func _pick_target() -> Node3D:
	var best: Node3D = null
	var best_d := aggro_range
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		var d := Util.flat_dist(p.global_position, global_position)
		if d < best_d:
			best_d = d
			best = p
	if best != null:
		return best
	# construções no caminho (muros que bloqueiam a passagem)
	best_d = 2.5
	for s in get_tree().get_nodes_in_group("structures"):
		var d: float = Util.flat_dist(s.global_position, global_position) - float(s.hit_radius)
		if d < best_d:
			best_d = d
			best = s
	if best != null:
		return best
	if is_instance_valid(main.bell):
		return main.bell
	return null


func _telegraph() -> void:
	var tw := visual.create_tween()
	if is_colossus:
		tw.tween_property(visual, "position:y", 0.8, windup_time * 0.8)
	else:
		tw.tween_property(visual, "scale", Vector3(1.15, 0.85, 1.15), windup_time)


func _strike() -> void:
	var tw := visual.create_tween()
	if is_colossus:
		tw.tween_property(visual, "position:y", 0.0, 0.08)
		_shockwave()
		var radius := reach + 2.5
		for group in ["players", "village"]:
			for n in get_tree().get_nodes_in_group(group):
				var d: float = Util.flat_dist(n.global_position, global_position) - float(n.hit_radius)
				if d < radius and _alive(n):
					n.take_damage(damage, self)
	else:
		tw.tween_property(visual, "scale", Vector3.ONE, 0.08)
		var lunge := visual.position + Vector3(0, 0, -0.4).rotated(Vector3.UP, visual.rotation.y)
		tw.parallel().tween_property(visual, "position", lunge, 0.06)
		tw.tween_property(visual, "position", Vector3.ZERO, 0.12)
		if _alive(target):
			var d: float = Util.flat_dist(target.global_position, global_position) - float(target.hit_radius)
			if d < reach + 0.6:
				target.take_damage(damage, self)


func _shockwave() -> void:
	Util.ring(main, global_position, Color(1.0, 0.5, 0.2), reach + 2.5)


## Atordoa o Enfumado (o colosso sofre só metade do tempo).
func stun(seconds: float) -> void:
	if health <= 0.0:
		return
	var t := seconds * (0.5 if is_colossus else 1.0)
	stun_left = maxf(stun_left, t)
	windup_left = 0.0
	visual.position = Vector3.ZERO
	visual.scale = Vector3.ONE


func take_hit(amount: float, from: Node3D) -> void:
	if health <= 0.0:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	if from != null and is_instance_valid(from) and not is_colossus:
		var away := global_position - from.global_position
		away.y = 0.0
		if away.length() > 0.01:
			knockback = away.normalized() * 8.0
		if "health" in from:
			target = from
			retarget_cd = 1.5
	if health <= 0.0:
		_die()


func _die() -> void:
	remove_from_group("enemies")
	remove_from_group("hittable")
	Game.add("brasa", 12 if is_colossus else 1)
	died.emit(self)
	queue_free()
