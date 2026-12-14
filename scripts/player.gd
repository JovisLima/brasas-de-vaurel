## Jogador: anda, ataca/coleta, constrói, usa a habilidade do ofício e o equipamento da forja.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const SaltCircle = preload("res://scripts/salt_circle.gd")
const Modelos = preload("res://scripts/modelos.gd")

const SPEED := 7.5
const GRAVITY := 22.0
const RESPAWN_TIME := 8.0
const SHOCK_RADIUS := 4.5
const SHOCK_DAMAGE := 30.0
const SHOCK_STUN := 2.0
const SLING_RANGE := 15.0
const SLING_DAMAGE := 25.0
const MARK_TIME := 5.0
const SALT_RADIUS := 4.0
const SALT_TIME := 6.0
const MIST_TIME := 3.0
const BELL_RADIUS := 9.0
const BELL_BUFF := 1.4
const BELL_TIME := 8.0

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
var modelo: Node3D
var acao_left := 0.0
var speed_mult := 1.0
var buff_left := 0.0
var mist_left := 0.0
var mist_trail: CPUParticles3D
var confused_left := 0.0
var slow_left := 0.0
var dash_cd := 0.0
var dash_left := 0.0
## Dia em que a Voz do Poço abençoou (vale até o amanhecer seguinte).
var blessing_day := -1


func _ready() -> void:
	add_to_group("players")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))

	visual = Node3D.new()
	add_child(visual)
	modelo = Modelos.personagem(visual, "character-medium", "adventurer", 1.85)
	body_mesh = Modelos.malha(modelo)
	# lenço no pescoço com a cor do ofício
	sash = Util.mesh(visual, Util.box(Vector3(0.42, 0.1, 0.3)), Color(0.95, 0.85, 0.6), Vector3(0, 1.32, 0))
	# armadura: ombreiras
	armor_mesh = Util.mesh(visual, Util.cyl(0.26, 0.4, 0.18, 8), Color(0.5, 0.36, 0.22), Vector3(0, 1.24, 0))
	weapon = Node3D.new()
	weapon.position = Vector3(0.42, 0.95, -0.1)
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
	speed_mult = float(of["vel"])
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
	confused_left -= delta
	slow_left -= delta
	dash_cd -= delta
	if confused_left > 0.0:
		input = -input  # sino desafinado do Arauto
	var dir := Vector3(input.x, 0, input.y)
	if dir.length() > 0.01:
		facing = dir.normalized()
		visual.rotation.y = Util.yaw_for(facing)
	var spd := SPEED * speed_mult * (1.4 if mist_left > 0.0 else 1.0) * (0.5 if slow_left > 0.0 else 1.0)
	velocity.x = dir.x * spd
	velocity.z = dir.z * spd
	# gancho de escalada (recompensa do Tecelão): avanço curto com Shift
	if Input.is_action_just_pressed("dash") and Game.unlocks.has("gancho") and dash_cd <= 0.0:
		dash_cd = 2.5
		dash_left = 0.18
		Fx.play("golpe", 0.0, 0.0)
	if dash_left > 0.0:
		dash_left -= delta
		velocity.x = facing.x * SPEED * 4.0
		velocity.z = facing.z * SPEED * 4.0
	# balanço ao andar
	acao_left -= delta
	if acao_left <= 0.0:
		Modelos.tocar(modelo, "run" if dir.length() > 0.01 else "idle")
	if mist_left > 0.0:
		# Andarilho: corre sobre a névoa, sem cair
		mist_left -= delta
		velocity.y = (0.05 - global_position.y) * 10.0
		if mist_left <= 0.0 and is_instance_valid(mist_trail):
			mist_trail.emitting = false
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	buff_left -= delta
	if oficio == "curandeira":
		health = minf(max_health, health + 1.5 * delta)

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
	Modelos.tocar(modelo, "attack", 0.05)
	acao_left = 0.4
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
			if weapon_id == "martelo_pedra":
				t.burn(3.0)
		t.take_hit(float(w["dano"]) * damage_mult(), self)
	if hit_enemy:
		Fx.play("impacto")
		Fx.shake(0.15)


## Multiplicador de dano (o sino do Sineiro aumenta).
func damage_mult() -> float:
	var m := BELL_BUFF if buff_left > 0.0 else 1.0
	if blessing_day == main.day:
		m *= 1.25
	return m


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
	elif oficio == "batedor":
		_sling()
	elif oficio == "curandeira":
		skill_cd = float(Game.OFICIOS[oficio]["recarga"])
		var circle = SaltCircle.new()
		circle.main = main
		circle.radius = SALT_RADIUS
		circle.duration = SALT_TIME
		main.add_child(circle)
		circle.global_position = Vector3(global_position.x, 0.02, global_position.z)
		Fx.play("sal")
	elif oficio == "andarilho":
		skill_cd = float(Game.OFICIOS[oficio]["recarga"])
		mist_left = MIST_TIME
		if not is_instance_valid(mist_trail):
			mist_trail = Fx.embers(self, Vector3(0, 0.1, 0), 0.4, 20)
		mist_trail.emitting = true
		Fx.play("golpe", 0.0, 0.0)
	elif oficio == "sineiro":
		skill_cd = float(Game.OFICIOS[oficio]["recarga"])
		Fx.play("sino", 0.0, 0.05)
		Util.ring(main, global_position, Color(1.0, 0.75, 0.3), BELL_RADIUS)
		for p in get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, global_position) < BELL_RADIUS:
				p.buff_left = BELL_TIME
		for s in get_tree().get_nodes_in_group("structures"):
			if Util.flat_dist(s.global_position, global_position) < BELL_RADIUS and "buff_left" in s:
				s.buff_left = BELL_TIME
		for e in get_tree().get_nodes_in_group("enemies"):
			if Util.flat_dist(e.global_position, global_position) < 5.0:
				e.stun(0.8)


## Batedor: funda no Enfumado mais perto dentro de um cone à frente.
func _sling() -> void:
	var best: Node3D = null
	var best_d := SLING_RANGE
	for e in get_tree().get_nodes_in_group("enemies"):
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d < best_d and d > 0.01 and facing.dot(to / d) > 0.6:
			best_d = d
			best = e
	if best == null:
		main.hud.toast("Nenhum Enfumado na sua frente.")
		return
	skill_cd = float(Game.OFICIOS[oficio]["recarga"])
	Fx.play("golpe", 0.0, 0.0)
	var stone := Util.mesh(main, Util.sphere(0.15), Color(0.6, 0.6, 0.62), Vector3.ZERO)
	stone.global_position = global_position + Vector3(0, 1.3, 0)
	var tw := stone.create_tween()
	tw.tween_property(stone, "global_position", best.global_position + Vector3(0, 1.0, 0), 0.15)
	tw.tween_callback(_sling_hit.bind(stone, best))


func _sling_hit(stone, target) -> void:
	if is_instance_valid(stone):
		stone.queue_free()
	if is_instance_valid(target):
		target.mark(MARK_TIME)
		target.take_hit(SLING_DAMAGE * damage_mult(), self)
		Fx.play("impacto")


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
		Modelos.tocar(modelo, "death", 0.05)
		weapon.visible = false
		collision_layer = 0
		main.hud.toast("Você caiu! Volta em %d segundos." % int(RESPAWN_TIME))


func _respawn() -> void:
	dead = false
	health = max_health
	visual.visible = true
	weapon.visible = true
	Modelos.tocar(modelo, "idle", 0.0)
	collision_layer = 1
	mist_left = 0.0
	global_position = spawn_point
	velocity = Vector3.ZERO
