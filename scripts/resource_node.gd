## Árvore (madeira) ou rocha (pedra). Cada golpe rende material; depois de esgotada, volta a crescer.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")

const YIELD_PER_HIT := 2
const REGROW_TIME := 40.0

var kind := "madeira"
var max_hits := 4
var hits_left := 4
var hit_radius := 0.7
var regrow_left := 0.0
var visual: Node3D
var shape_node: CollisionShape3D
var main_mesh: MeshInstance3D
var base_color := Color.WHITE


func _ready() -> void:
	add_to_group("hittable")
	visual = Node3D.new()
	add_child(visual)
	if kind == "madeira":
		var trunk_h := randf_range(1.2, 2.0)
		Util.mesh(visual, Util.cyl(0.2, 0.3, trunk_h), Color(0.4, 0.28, 0.18), Vector3(0, trunk_h / 2.0, 0))
		base_color = Color(0.18, randf_range(0.4, 0.55), 0.26)
		main_mesh = Util.mesh(visual, Util.cyl(0.0, 1.2, 2.6, 8), base_color, Vector3(0, trunk_h + 1.1, 0))
		var shape := CylinderShape3D.new()
		shape.radius = 0.35
		shape.height = 3.0
		shape_node = Util.collider(self, shape, Vector3(0, 1.5, 0))
		max_hits = 4
		hit_radius = 0.6
	else:
		base_color = Color(0.5, 0.5, 0.53)
		main_mesh = Util.mesh(visual, Util.sphere(0.9), base_color, Vector3(0, 0.45, 0))
		main_mesh.scale = Vector3(1.2, 0.8, 1.0)
		var shape := SphereShape3D.new()
		shape.radius = 0.9
		shape_node = Util.collider(self, shape, Vector3(0, 0.4, 0))
		max_hits = 5
		hit_radius = 1.0
	hits_left = max_hits
	visual.rotation.y = randf() * TAU


func take_hit(_amount: float, from: Node3D) -> void:
	if hits_left <= 0:
		return
	hits_left -= 1
	var amount := YIELD_PER_HIT
	if from != null and "gather" in from:
		amount = int(from.gather)
	Game.add(kind, amount)
	Util.flash(main_mesh, base_color)
	var t := visual.create_tween()
	t.tween_property(visual, "scale", Vector3(1.12, 0.9, 1.12), 0.05)
	t.tween_property(visual, "scale", Vector3.ONE, 0.1)
	if hits_left <= 0:
		visual.visible = false
		shape_node.set_deferred("disabled", true)
		remove_from_group("hittable")
		regrow_left = REGROW_TIME


func _process(delta: float) -> void:
	if hits_left > 0:
		return
	regrow_left -= delta
	if regrow_left <= 0.0:
		hits_left = max_hits
		visual.visible = true
		shape_node.set_deferred("disabled", false)
		add_to_group("hittable")
