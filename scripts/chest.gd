## Baú perdido nas chapadas. Abre com E e dá materiais; volta a se encher a cada amanhecer.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")

## Faixas de loot [mínimo, máximo] por material.
var loot := {"madeira": Vector2i(4, 10), "pedra": Vector2i(3, 8), "brasa": Vector2i(2, 5)}
var hit_radius := 0.8
var opened := false
var lid: Node3D
var glow: OmniLight3D


func _ready() -> void:
	add_to_group("chests")
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 0.8, 0.8)
	Util.collider(self, shape, Vector3(0, 0.4, 0))
	var wood := Color(0.45, 0.3, 0.17)
	Util.mesh(self, Util.box(Vector3(1.2, 0.6, 0.8)), wood, Vector3(0, 0.3, 0))
	Util.mesh(self, Util.box(Vector3(1.25, 0.08, 0.85)), Color(0.6, 0.55, 0.4), Vector3(0, 0.45, 0))
	lid = Node3D.new()
	lid.position = Vector3(0, 0.6, 0.4)
	add_child(lid)
	Util.mesh(lid, Util.box(Vector3(1.2, 0.2, 0.8)), wood.darkened(0.15), Vector3(0, 0.1, -0.4))
	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.4)
	glow.omni_range = 3.0
	glow.light_energy = 0.8
	glow.position = Vector3(0, 1.0, 0)
	add_child(glow)


## Abre e devolve o texto do que foi encontrado (vazio se já estava aberto).
func open_chest() -> String:
	if opened:
		return ""
	opened = true
	glow.visible = false
	create_tween().tween_property(lid, "rotation:x", -1.9, 0.3)
	var parts: PackedStringArray = []
	for k in loot:
		var r: Vector2i = loot[k]
		var n := randi_range(r.x, r.y)
		if n > 0:
			Game.add(k, n)
			parts.append("%d %s" % [n, k])
	return ", ".join(parts)


func refill() -> void:
	opened = false
	glow.visible = true
	lid.rotation.x = 0.0
