## Fio-âncora do Tecelão de Cinza: enquanto existir, o Tecelão não pode ser ferido.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")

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
	# cristal do Tripo enrolado nos fios lilases do Tecelão, cravado no chão
	var n := Tripo.objeto(self, "col_ancora", Vector3(0, 2.6, 0), randf() * TAU)
	body_mesh = Tripo._malha(n)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.75, 0.5, 1.0)
	luz.omni_range = 4.0
	luz.light_energy = 0.8
	luz.position = Vector3(0, 1.4, 0)
	add_child(luz)
	Util.sign_label(self, "Fio-âncora", Vector3(0, 3.2, 0)).remove_from_group("placas")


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
