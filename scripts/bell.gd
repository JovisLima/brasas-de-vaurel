## Sino-Brasa: o coração da vila. Se a vida dele chegar a zero, a partida acaba.
extends StaticBody3D

signal destroyed

const Util = preload("res://scripts/util.gd")

var max_health := 600.0
var health := 600.0
var hit_radius := 2.2
var body_mesh: MeshInstance3D
var base_color := Color(0.9, 0.48, 0.16)
var glow: OmniLight3D


func _ready() -> void:
	add_to_group("village")
	var shape := CylinderShape3D.new()
	shape.radius = 1.9
	shape.height = 4.5
	Util.collider(self, shape, Vector3(0, 2.25, 0))

	var stone := Color(0.36, 0.34, 0.31)
	Util.mesh(self, Util.cyl(2.4, 2.7, 0.6), stone, Vector3(0, 0.3, 0))
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4.0
		Util.mesh(self, Util.box(Vector3(0.3, 4.2, 0.3)), Color(0.32, 0.22, 0.14), Vector3(cos(a) * 1.9, 2.4, sin(a) * 1.9))
	Util.mesh(self, Util.box(Vector3(4.2, 0.3, 4.2)), Color(0.32, 0.22, 0.14), Vector3(0, 4.5, 0))
	body_mesh = Util.mesh(self, Util.cyl(0.7, 1.5, 2.0), base_color, Vector3(0, 3.2, 0), 1.6)
	# rachadura escura no sino
	Util.mesh(self, Util.box(Vector3(0.12, 1.6, 0.05)), Color(0.1, 0.05, 0.02), Vector3(0.3, 3.1, -1.12))

	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.omni_range = 14.0
	glow.light_energy = 2.2
	glow.position = Vector3(0, 3.0, 0)
	add_child(glow)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	Util.flash(body_mesh, base_color)
	glow.light_energy = 0.6 + 1.6 * health / max_health
	if health <= 0.0:
		destroyed.emit()


func heal(amount: float) -> void:
	health = minf(max_health, health + amount)
	glow.light_energy = 0.6 + 1.6 * health / max_health
