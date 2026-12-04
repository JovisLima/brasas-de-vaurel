## Jogador: anda, ataca/coleta, constrói, usa a habilidade do ofício e o equipamento da forja.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")

const SPEED := 7.5
const GRAVITY := 22.0
const RESPAWN_TIME := 8.0
const SHOCK_RADIUS := 4.5
const SHOCK_DAMAGE := 30.0
const SHOCK_STUN := 2.0

var main
var oficio := "fundidor"
var weapon_id := "machado_madeira"
var armor_id := "nenhuma"
var max_health := 100.0
var health := 100.0
var defense := 0.0
var gather := 2
var hit_radius := 0.5
var dead := false
var respawn_left := 0.0
var spawn_point := Vector3(0, 1, 6)
var facing := Vector3(0, 0, -1)
var attack_cd := 0.0
var skill_cd := 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var sash: MeshInstance3D
var armor_mesh: MeshInstance3D
var weapon: Node3D
var base_color := Color(0.22, 0.45, 0.72)
var walk_time := 0.0


func _ready() -> void:
	add_to_group("players")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))

	visual = Node3D.new()
	add_child(visual)
	body_mesh = Util.mesh(visual, Util.capsule(0.4, 1.7), base_color, Vector3(0, 0.85, 0))
	# faixa na frente: mostra para onde o personagem olha e tem a cor do ofício
	sash = Util.mesh(visual, Util.box(Vector3(0.5, 0.14, 0.2)), Color(0.95, 0.85, 0.6), Vector3(0, 1.4, -0.33))
	armor_mesh = Util.mesh(visual, Util.cyl(0.47, 0.5, 0.7), Color(0.5, 0.36, 0.22), Vector3(0, 0.95, 0))
	weapon = Node3D.new()
	weapon.position = Vector3(0.45, 1.0, 0)
	visual.add_child(weapon)

	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.75, 0.4)
	lamp.omni_range = 7.0
	lamp.light_energy = 0.9
	lamp.position = Vector3(0, 2.2, 0)
	add_child(lamp)
	apply_loadout(true)


## Recalcula vida, dano e visual a partir do ofício, arma e armadura.
func apply_loadout(full_heal: bool = false) -> void:
	var ratio := 1.0 if full_heal or max_health <= 0.0 else health / max_health
	var armor: Dictionary = Game.ARMORS[armor_id]
	var of: Dictionary = Game.OFICIOS[oficio]
	max_health = float(armor["vida"]) * float(of["vida"])
	defense = float(armor["defesa"])
	health = max_health * ratio
	gather = int(Game.WEAPONS[weapon_id]["coleta"])

	var sash_mat := sash.material_override as StandardMaterial3D
	sash_mat.albedo_color = of["cor"]
	armor_mesh.visible = armor_id != "nenhuma"
	var armor_mat := armor_mesh.material_override as StandardMaterial3D
	armor_mat.albedo_color = Color(0.5, 0.36, 0.22) if armor_id == "gibao_casca" else Color(0.55, 0.56, 0.6)
	_build_weapon()


func _build_weapon() -> void:
	for c in weapon.get_children():
		c.queue_free()
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var size := float(w["tamanho"])
	var head_color: Color = w["cor"]
	Util.mesh(weapon, Util.box(Vector3(0.1, 0.1, 1.1 * size)), Color(0.5, 0.36, 0.22), Vector3(0, 0, -0.55 * size))
	if weapon_id == "martelo_pedra":
		Util.mesh(weapon, Util.box(Vector3(0.5, 0.4, 0.4)), head_color, Vector3(0, 0, -1.05 * size), 1.2)
	else:
		Util.mesh(weapon, Util.box(Vector3(0.42 * size, 0.3 * size, 0.1)), head_color, Vector3(0.12, 0, -1.02 * size))


func _physics_process(delta: float) -> void:
	if dead:
		respawn_left -= delta
		if respawn_left <= 0.0:
			_respawn()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir := Vector3(input.x, 0, input.y)
	if dir.length() > 0.01:
		facing = dir.normalized()
		visual.rotation.y = Util.yaw_for(facing)
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	# balanço ao andar
	if dir.length() > 0.01:
		walk_time += delta * 12.0
		visual.position.y = absf(sin(walk_time)) * 0.12
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 10.0 * delta)
	if is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()

	attack_cd -= delta
	skill_cd -= delta
	if Input.is_action_pressed("attack") and attack_cd <= 0.0:
		_attack()
	if Input.is_action_just_pressed("skill"):
		_use_skill()
	if Input.is_action_just_pressed("interact"):
		main.interact(self)
	var ahead := global_position + facing * 2.0
	if Input.is_action_just_pressed("build_wall"):
		main.try_build("muro", ahead, facing, self)
	if Input.is_action_just_pressed("build_tower"):
		main.try_build("torre", ahead, facing, self)
	if Input.is_action_just_pressed("build_trap"):
		if oficio == "armadilheiro":
			main.try_build("armadilha", ahead, facing, self)
		else:
			main.hud.toast("Só o Armadilheiro monta armadilhas.")

	# caiu da chapada na névoa
	if global_position.y < -10.0:
		global_position = spawn_point
		velocity = Vector3.ZERO
		take_damage(25.0)

	# o Sino-Brasa cura durante o dia
	if not main.is_night and is_instance_valid(main.bell):
		if Util.flat_dist(global_position, main.bell.global_position) < 8.0:
			health = minf(max_health, health + 8.0 * delta)


func _attack() -> void:
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var reach_max := float(w["alcance"])
	attack_cd = float(w["recarga"])
	var tw := weapon.create_tween()
	weapon.rotation.y = 1.3
	tw.tween_property(weapon, "rotation:y", -1.3, 0.12)
	tw.tween_property(weapon, "rotation:y", 0.0, 0.15)
	Fx.play("golpe", -6.0, 0.15)

	var hit_enemy := false
	for t in get_tree().get_nodes_in_group("hittable"):
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		var reach: float = to.length() - float(t.hit_radius)
		if reach > reach_max:
			continue
		if to.length() > 0.3 and facing.dot(to.normalized()) < 0.2:
			continue
		if t.is_in_group("enemies"):
			hit_enemy = true
		t.take_hit(float(w["dano"]), self)
	if hit_enemy:
		Fx.play("impacto")
		Fx.shake(0.15)


func skill_ready() -> bool:
	return skill_cd <= 0.0


func _use_skill() -> void:
	if skill_cd > 0.0:
		main.hud.toast("Habilidade recarregando: %ds." % int(ceil(skill_cd)))
		return
	if oficio == "fundidor":
		skill_cd = float(Game.OFICIOS[oficio]["recarga"])
		Util.ring(main, global_position, Color(1.0, 0.6, 0.25), SHOCK_RADIUS)
		Fx.play("habilidade")
		Fx.shake(0.4)
		Fx.burst(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.6, 0.25), 24, 7.0, 0.12, 0.5)
		for e in get_tree().get_nodes_in_group("enemies"):
			var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
			if d < SHOCK_RADIUS:
				e.take_hit(SHOCK_DAMAGE, self)
				e.stun(SHOCK_STUN)
	elif oficio == "armadilheiro":
		if main.try_build("armadilha", global_position + facing * 1.8, facing, self, true):
			skill_cd = float(Game.OFICIOS[oficio]["recarga"])


func take_damage(amount: float, _from: Node3D = null) -> void:
	if dead:
		return
	health -= amount * (1.0 - defense)
	Util.flash(body_mesh, base_color)
	Fx.play("dano", -3.0)
	Fx.shake(0.25)
	if health <= 0.0:
		health = 0.0
		dead = true
		respawn_left = RESPAWN_TIME
		visual.visible = false
		collision_layer = 0
		main.hud.toast("Você caiu! Volta em %d segundos." % int(RESPAWN_TIME))


func _respawn() -> void:
	dead = false
	health = max_health
	visual.visible = true
	collision_layer = 1
	global_position = spawn_point
	velocity = Vector3.ZERO
