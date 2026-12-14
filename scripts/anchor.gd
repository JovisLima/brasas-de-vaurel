## Fio-âncora do Tecelão de Cinza: enquanto existir, o Tecelão não pode ser ferido.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")

var max_health := 150.0
var health := 150.0
var hit_radius := 0.8
var body_mesh: MeshInstance3D
var base_color := Color(0.8, 0.8, 0.88)


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("anchors")
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	Util.collider(self, shape, Vector3(0, 1.0, 0))
	body_mesh = Util.mesh(self, Util.cyl(0.2, 0.6, 2.0, 8), base_color, Vector3(0, 1.0, 0), 1.2)
	Util.sign_label(self, "Fio-âncora", Vector3(0, 2.8, 0)).remove_from_group("placas")


func take_hit(amount: float, _from: Node3D) -> void:
	if health <= 0.0:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	Fx.play("sal")
	if health <= 0.0:
		Fx.burst(global_position + Vector3(0, 1.0, 0), base_color, 20, 5.0, 0.12, 0.6)
		remove_from_group("hittable")
		queue_free()
