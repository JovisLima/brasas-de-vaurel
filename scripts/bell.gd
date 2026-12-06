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
var level := 1
var pulse_cd := 0.0
var level_label: Label3D
## Peças que mostram o nível do sino (braseiros, estandartes, coroa de brasa).
var enfeites: Node3D
var _nivel_visual := 1

const PULSE_INTERVAL := 3.0
const PULSE_RADIUS := 7.0
const PULSE_DAMAGE := 20.0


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

	enfeites = Node3D.new()
	add_child(enfeites)

	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.omni_range = 14.0
	glow.light_energy = 2.2
	glow.position = Vector3(0, 3.0, 0)
	add_child(glow)
	level_label = Util.sign_label(self, "", Vector3(0, 5.6, 0))
	Fx.embers(self, Vector3(0, 3.4, 0), 0.8, 16)
	_refresh_label()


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


func _refresh_label() -> void:
	var forged := "  ·  reforjado" if Game.fragments >= 4 else ""
	level_label.text = "Sino-Brasa  nível %d%s  (E)" % [level, forged]


## Com os 4 fragmentos o sino é reforjado: mais vida e uma luz mais forte.
func reforge() -> void:
	max_health += 400.0
	health = max_health
	glow.light_energy = 3.2
	glow.omni_range = 18.0
	_refresh_label()


## Sobe o sino de nível, se houver material. Retorna true se deu certo.
func upgrade() -> bool:
	if level >= Game.BELL_LEVELS.size():
		return false
	var next: Dictionary = Game.BELL_LEVELS[level]
	if not Game.pay_cost(next["custo"]):
		return false
	level += 1
	max_health = float(next["vida"])
	health = max_health
	glow.light_energy = 2.2
	_refresh_label()
	var tw := create_tween()
	tw.tween_property(body_mesh, "scale", Vector3(1.25, 1.25, 1.25), 0.15)
	tw.tween_property(body_mesh, "scale", Vector3.ONE, 0.25)
	mostrar_nivel()
	return true


## Cada nível do sino aparece nele: o nível 2 ganha dois braseiros na frente, o nível 3 ganha
## estandartes de Vaurel nos lados e uma coroa de brasas girando sobre o telhado.
func mostrar_nivel() -> void:
	if level < _nivel_visual:
		for c in enfeites.get_children():
			c.queue_free()
		_nivel_visual = 1
	while _nivel_visual < level:
		_nivel_visual += 1
		match _nivel_visual:
			2:
				for x in [-1.0, 1.0]:
					var b := Node3D.new()
					enfeites.add_child(b)
					b.position = Vector3(x * 2.0, 0, 3.0)
					Util.mesh(b, Util.cyl(0.16, 0.24, 1.0, 8), Color(0.36, 0.34, 0.31), Vector3(0, 0.5, 0))
					Util.mesh(b, Util.cyl(0.42, 0.22, 0.3, 8), Color(0.22, 0.2, 0.2), Vector3(0, 1.1, 0))
					Util.mesh(b, Util.sphere(0.26), Color(1.0, 0.55, 0.15), Vector3(0, 1.3, 0), 3.0)
					Fx.embers(b, Vector3(0, 1.35, 0), 0.2, 8)
					var l := OmniLight3D.new()
					l.light_color = Color(1.0, 0.55, 0.2)
					l.omni_range = 5.0
					l.position = Vector3(0, 1.6, 0)
					b.add_child(l)
			3:
				for x in [-1.0, 1.0]:
					var e := Node3D.new()
					enfeites.add_child(e)
					e.position = Vector3(x * 2.25, 2.6, 0.0)
					e.rotation.y = x * PI / 2.0
					Util.mesh(e, Util.box(Vector3(0.8, 1.9, 0.05)), Color(0.62, 0.16, 0.1), Vector3.ZERO)
					Util.mesh(e, Util.box(Vector3(0.85, 0.12, 0.08)), Color(1.0, 0.7, 0.25), Vector3(0, 0.95, 0), 1.5)
					Util.mesh(e, Util.box(Vector3(0.3, 0.3, 0.06)), Color(1.0, 0.55, 0.15), Vector3(0, 0.1, 0.03), 2.5).rotation.z = PI / 4.0
				var coroa := Node3D.new()
				enfeites.add_child(coroa)
				coroa.position = Vector3(0, 5.35, 0)
				for i in 6:
					var a := TAU * i / 6.0
					Util.mesh(coroa, Util.sphere(0.22), Color(1.0, 0.6, 0.2), Vector3(cos(a) * 1.3, 0, sin(a) * 1.3), 4.0)
				var tw := coroa.create_tween().set_loops()
				tw.tween_property(coroa, "rotation:y", TAU, 6.0).from(0.0)


func _physics_process(delta: float) -> void:
	if level < 3 or health <= 0.0:
		return
	pulse_cd -= delta
	if pulse_cd > 0.0:
		return
	var targets: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, global_position) < PULSE_RADIUS:
			targets.append(e)
	if targets.is_empty():
		return
	pulse_cd = PULSE_INTERVAL
	Util.ring(get_parent(), global_position, Color(1.0, 0.55, 0.2), PULSE_RADIUS)
	for e in targets:
		e.burn(2.0)
		e.take_hit(PULSE_DAMAGE, null)
