## Círculo de sal da Curandeira: cura jogadores dentro e fere e empurra Enfumados que entram. Só no anfitrião: o desenho
## dele é o efeito "circulo_sal" (vfx_habilidades.gd), que vai para todos.
extends Node3D

const Util = preload("res://scripts/util.gd")

const HEAL_PER_SEC := 14.0
const DAMAGE_PER_SEC := 12.0
const PUSH := 6.0

var main
var radius := 4.0
var duration := 6.0
var left := 0.0


func _ready() -> void:
	left = duration


func _physics_process(delta: float) -> void:
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < radius:
			if p.receber_cura(HEAL_PER_SEC * delta):
				p.na_area("sal", HEAL_PER_SEC)
	for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		if to.length() < radius + float(e.hit_radius):
			e.no_sal_left = 0.3
			e.health -= DAMAGE_PER_SEC * delta
			if not e.is_colossus and to.length() > 0.01:
				e.knockback = to.normalized() * PUSH
			if e.health <= 0.0:
				e._die()
