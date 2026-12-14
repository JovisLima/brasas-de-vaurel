## Construções da vila: muro (bloqueia), torre-brasa (atira nos Enfumados) e as produtoras
## (Serraria e Pedreira), que rendem madeira ou pedra sozinhas para o estoque de todos.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

const TOWER_RANGE := 13.0
const TOWER_DAMAGE := 18.0
const TOWER_INTERVAL := 0.9
const TRAP_DAMAGE := 25.0
const TRAP_STUN := 1.0
const TRAP_RADIUS := 1.1
const TRAP_REARM := 1.2

var kind := "muro"
var main
var max_health := 220.0
var health := 220.0
var hit_radius := 1.0
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var fire_cd := 0.0
var charges := 4
## Sino do Sineiro: torres causam +40% de dano enquanto durar.
var buff_left := 0.0
## Ordem do Pavio Apagado: torre apagada não atira.
var extinguished_left := 0.0
var flame: MeshInstance3D
var flame_light: OmniLight3D
var spikes: Node3D
## Produtoras: segundos até a próxima leva.
var prod_t := 0.0


func _ready() -> void:
	if kind == "armadilha":
		_build_trap()
		return
	add_to_group("village")
	add_to_group("structures")
	if Game.PRODUTORAS.has(kind):
		_montar_produtora()
	elif kind == "muro":
		base_color = Color(0.52, 0.37, 0.22)
		# paliçada de troncos com pontas
		for i in 2:
			var cerca := Modelos.add(self, "sobrevivencia/fence-fortified", Vector3(2.4, 3.2, 4.0), Vector3(-0.6 + 1.2 * i, 0, 0))
			if i == 0:
				body_mesh = Modelos.malha(cerca)
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.4, 1.6, 0.5)
		Util.collider(self, shape, Vector3(0, 0.8, 0))
		hit_radius = 1.0
	else:
		max_health = 150.0
		base_color = Color(0.45, 0.44, 0.42)
		var base := Modelos.add(self, "castelo/tower-hexagon-base", Vector3(1.7, 1.6, 1.7))
		Modelos.add(self, "castelo/tower-hexagon-top", Vector3(1.7, 1.0, 1.7), Vector3(0, 2.1, 0))
		body_mesh = Modelos.malha(base)
		flame = Util.mesh(self, Util.sphere(0.42), Color(1.0, 0.5, 0.15), Vector3(0, 3.35, 0), 3.0)
		var light := OmniLight3D.new()
		flame_light = light
		light.light_color = Color(1.0, 0.55, 0.2)
		light.omni_range = 8.0
		light.position = Vector3(0, 3.4, 0)
		add_child(light)
		var shape := CylinderShape3D.new()
		shape.radius = 0.8
		shape.height = 3.0
		Util.collider(self, shape, Vector3(0, 1.5, 0))
		hit_radius = 0.8
	health = max_health
	scale = Vector3(0.2, 0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.2)


## Serraria (bancada, toras e tábuas) ou Pedreira (mó, pedras e picareta), com uma placa.
func _montar_produtora() -> void:
	var pd: Dictionary = Game.PRODUTORAS[kind]
	max_health = 260.0
	prod_t = float(pd["intervalo"])
	# chão de terra batida embaixo
	Util.mesh(self, Util.cyl(2.6, 2.6, 0.03, 20), Color(0.45, 0.35, 0.25), Vector3(0, 0.02, 0))
	if kind == "serraria":
		base_color = Color(0.55, 0.4, 0.25)
		var banca := Modelos.add(self, "sobrevivencia/workbench", 5.0)
		body_mesh = Modelos.malha(banca)
		Modelos.add(self, "sobrevivencia/tree-log", 4.6, Vector3(-1.7, 0, 0.9), 0.4)
		Modelos.add(self, "sobrevivencia/resource-planks", 4.4, Vector3(1.6, 0, 0.8), 1.2)
		Modelos.add(self, "sobrevivencia/resource-wood", 4.0, Vector3(1.3, 0, -1.2))
		Modelos.add(self, "sobrevivencia/tool-axe", 3.6, Vector3(0.2, 1.4, 0.0), 0.6)
	else:
		base_color = Color(0.55, 0.55, 0.58)
		var mo := Modelos.add(self, "sobrevivencia/workbench-grind", 5.0)
		body_mesh = Modelos.malha(mo)
		Modelos.add(self, "sobrevivencia/resource-stone-large", 4.6, Vector3(-1.7, 0, 0.9), 0.4)
		Modelos.add(self, "sobrevivencia/resource-stone", 4.4, Vector3(1.6, 0, 0.8), 1.2)
		Modelos.add(self, "sobrevivencia/rock-b", 3.8, Vector3(1.4, 0, -1.3))
		Modelos.add(self, "sobrevivencia/tool-pickaxe", 3.6, Vector3(0.2, 1.4, 0.0), 0.6)
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 2.0, 2.4)
	Util.collider(self, shape, Vector3(0, 1.0, 0))
	hit_radius = 1.5
	Util.sign_label(self, "%s  ·  +%d %s" % [pd["nome"], int(pd["qtd"]), pd["recurso"]], Vector3(0, 3.6, 0))


func _produzir(delta: float) -> void:
	if main == null or main.state != "playing" or main.preparo:
		return
	prod_t -= delta
	if prod_t > 0.0:
		return
	var pd: Dictionary = Game.PRODUTORAS[kind]
	prod_t = float(pd["intervalo"])
	Game.add(String(pd["recurso"]), int(pd["qtd"]))
	Fx.float_text(global_position + Vector3(0, 3.0, 0), "+%d %s" % [int(pd["qtd"]), pd["recurso"]], Color(0.85, 0.65, 0.4) if kind == "serraria" else Color(0.8, 0.82, 0.88))


## Armadilha de espinhos: não bloqueia nem é alvo; fere e atordoa quem pisa. Tem poucos usos.
func _build_trap() -> void:
	add_to_group("traps")
	max_health = 1.0
	health = 1.0
	hit_radius = TRAP_RADIUS
	base_color = Color(0.4, 0.32, 0.22)
	body_mesh = Util.mesh(self, Util.cyl(1.0, 1.1, 0.12, 16), base_color, Vector3(0, 0.06, 0))
	spikes = Node3D.new()
	add_child(spikes)
	for i in 7:
		var a := TAU * i / 7.0
		var r := 0.0 if i == 0 else 0.6
		Util.mesh(spikes, Util.cyl(0.0, 0.1, 0.5, 6), Color(0.75, 0.75, 0.78), Vector3(cos(a) * r, 0.3, sin(a) * r))
	spikes.position.y = -0.3


func _trap_process(delta: float) -> void:
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	var hit := false
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
		if d < TRAP_RADIUS - 0.4:
			e.take_hit(TRAP_DAMAGE, null)
			e.stun(TRAP_STUN, "armadilha")
			hit = true
	if not hit:
		return
	charges -= 1
	fire_cd = TRAP_REARM
	var tw := spikes.create_tween()
	tw.tween_property(spikes, "position:y", 0.0, 0.05)
	tw.tween_property(spikes, "position:y", -0.3, 0.4)
	if charges <= 0:
		tw.tween_callback(queue_free)


func _physics_process(delta: float) -> void:
	if kind == "armadilha":
		_trap_process(delta)
		return
	if Game.PRODUTORAS.has(kind):
		_produzir(delta)
		return
	if kind != "torre":
		return
	buff_left -= delta
	if extinguished_left > 0.0:
		extinguished_left -= delta
		if extinguished_left <= 0.0:
			flame.visible = true
			flame_light.visible = true
		return
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	var best: Node3D = null
	var best_d := TOWER_RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		# Os Pavios andam encobertos de cinza: as torres não os enxergam.
		if e.kind == "pavio":
			continue
		var d := Util.flat_dist(global_position, e.global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		fire_cd = TOWER_INTERVAL
		_shoot(best)


func _shoot(target: Node3D) -> void:
	var bolt := Util.mesh(main, Util.sphere(0.2), Color(1.0, 0.55, 0.2), Vector3.ZERO, 4.0)
	bolt.global_position = global_position + Vector3(0, 3.35, 0)
	var tw := bolt.create_tween()
	tw.tween_property(bolt, "global_position", target.global_position + Vector3(0, 1.0, 0), 0.18)
	tw.tween_callback(_bolt_hit.bind(bolt, target))


func _bolt_hit(bolt, target) -> void:
	if is_instance_valid(target):
		var dmg: float = TOWER_DAMAGE * (1.4 if buff_left > 0.0 else 1.0) * (1.5 if Game.unlocks.has("resina") else 1.0) * (1.3 if main != null and main.tem_bencao("torres_ardentes") else 1.0) * (main.resgates.mult_torre() if main != null else 1.0)
		target.burn(2.0)
		target.take_hit(dmg, self)
	if is_instance_valid(bolt):
		bolt.queue_free()


func extinguish(seconds: float) -> void:
	extinguished_left = seconds
	flame.visible = false
	flame_light.visible = false
	Fx.smoke(global_position + Vector3(0, 3.3, 0), 0.6)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		remove_from_group("village")
		remove_from_group("structures")
		queue_free()
