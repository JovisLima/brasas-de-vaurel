## Um trecho da muralha que cerca a vila. A muralha inteira sobe de nível junto
## (paliçada → pedra → pedra-brasa) e pode ser consertada; trechos derrubados voltam no conserto.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Vida de cada trecho por nível (índice 0 = nível 1).
const VIDA := [200.0, 420.0, 700.0]
const LARGURA := 2.6

var main
var level := 1
var max_health := 200.0
var health := 200.0
var hit_radius := 1.0
var kind := "muralha"
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var visual: Node3D
var shape_node: CollisionShape3D


func _ready() -> void:
	add_to_group("muralha")
	add_to_group("village")
	var shape := BoxShape3D.new()
	shape.size = Vector3(LARGURA, 2.2, 0.7)
	shape_node = Util.collider(self, shape, Vector3(0, 1.1, 0))
	visual = Node3D.new()
	add_child(visual)
	set_level(level, true)


func set_level(n: int, curar: bool) -> void:
	level = n
	for c in visual.get_children():
		c.queue_free()
	match level:
		1:
			for i in 2:
				var cerca := Modelos.add(visual, "sobrevivencia/fence-fortified", Vector3(2.6, 3.6, 4.0), Vector3(-0.65 + 1.3 * i, 0, 0))
				if i == 0:
					body_mesh = Modelos.malha(cerca)
		2:
			var muro := Modelos.add(visual, "castelo/wall", Vector3(LARGURA, 1.7, 1.0))
			body_mesh = Modelos.malha(muro)
		_:
			var muro := Modelos.add(visual, "castelo/wall", Vector3(LARGURA, 2.0, 1.1))
			Modelos.tingir(muro, Color(0.75, 0.7, 0.68))
			body_mesh = Modelos.malha(muro)
			# veios de brasa na pedra
			Util.mesh(visual, Util.box(Vector3(LARGURA * 0.9, 0.08, 0.05)), Color(1.0, 0.45, 0.12), Vector3(0, 1.2, -0.52), 2.5)
	max_health = VIDA[level - 1]
	if curar:
		reerguer()


## Conserta por completo; se o trecho tinha caído, ele volta.
func reerguer() -> void:
	health = max_health
	visual.visible = true
	shape_node.set_deferred("disabled", false)
	if not is_in_group("village"):
		add_to_group("village")


func caido() -> bool:
	return health <= 0.0


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	health -= amount * (0.85 if level >= 3 else 1.0)
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		health = 0.0
		visual.visible = false
		shape_node.set_deferred("disabled", true)
		remove_from_group("village")
		Fx.play("estrondo", -6.0)
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.55, 0.42, 0.3), 16, 5.0, 0.15, 0.6)
		if main != null:
			main.hud.toast("Um trecho da muralha caiu!")


## Coop (convidado): vida que o anfitrião mandou; mostra ou esconde o trecho caído.
func aplicar_vida(h: float) -> void:
	if h < health and h > 0.0:
		Util.flash(body_mesh, base_color)
	health = h
	var de_pe := h > 0.0
	if visual.visible != de_pe:
		visual.visible = de_pe
		shape_node.set_deferred("disabled", not de_pe)
