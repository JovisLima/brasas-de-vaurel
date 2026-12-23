## Círculo de sal da Curandeira: cura jogadores dentro e fere e empurra Enfumados que entram.
extends Node3D

const Util = preload("res://scripts/util.gd")

const HEAL_PER_SEC := 14.0
const DAMAGE_PER_SEC := 12.0
const PUSH := 6.0

var main
var radius := 4.0
var duration := 6.0
var left := 0.0
var ring_mesh: MeshInstance3D


func _ready() -> void:
	left = duration
	ring_mesh = Util.mesh(self, Util.cyl(radius, radius, 0.04, 32), Color(0.95, 0.92, 1.0, 0.35), Vector3.ZERO, 0.8)
	var m := ring_mesh.material_override as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Fx.embers(self, Vector3(0, 0.2, 0), radius * 0.8, 24)


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < radius:
			p.health = minf(p.max_health, p.health + HEAL_PER_SEC * delta)
			p.na_area("sal", HEAL_PER_SEC)
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() < radius + float(e.hit_radius):
			e.no_sal_left = 0.3
			e.health -= DAMAGE_PER_SEC * delta
			if not e.is_colossus and to.length() > 0.01:
				e.knockback = to.normalized() * PUSH
			if e.health <= 0.0:
				e._die()
