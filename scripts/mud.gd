## Poça de lama da Mãe-Lodo: atrasa jogadores que pisam nela. Some depois de um tempo.
extends Node3D

const Util = preload("res://scripts/util.gd")

var radius := 2.6
var left := 14.0


func _ready() -> void:
	var m := Util.mesh(self, Util.cyl(radius, radius, 0.05, 24), Color(0.28, 0.22, 0.12, 0.85), Vector3.ZERO)
	var mm := m.material_override as StandardMaterial3D
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	for p in get_tree().get_nodes_in_group("players"):
		if Util.flat_dist(p.global_position, global_position) < radius:
			p.slow_left = 0.2
