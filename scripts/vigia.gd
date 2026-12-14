## Vigia da vila: fica no posto ao lado de um portão e enfrenta os Enfumados que chegam perto.
## Se cair, levanta no próximo amanhecer.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

const VIDA := 140.0
const DANO := 14.0
const ALCANCE := 1.8
const RECARGA := 1.0
const RAIO_POSTO := 10.0
const VELOCIDADE := 4.2
const GRAVITY := 22.0

var main
var post := Vector3.ZERO
var nome := "Vigia"
var pele := "criminal-masculine"
var max_health := VIDA
var health := VIDA
var hit_radius := 0.5
var dead := false
var visual: Node3D
var modelo: Node3D
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var lanca: Node3D
var alvo: Node3D
var ataque_cd := 0.0
var acao_left := 0.0
var procura_cd := 0.0


func _ready() -> void:
	add_to_group("vigias")
	add_to_group("village")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))
	collision_layer = 4  # não empurra o jogador
	visual = Node3D.new()
	add_child(visual)
	modelo = Modelos.personagem(visual, "character-medium", pele, 1.8, Color(0.85, 0.82, 0.78))
	body_mesh = Modelos.malha(modelo)
	# lança e escudo redondo
	lanca = Node3D.new()
	lanca.position = Vector3(0.4, 1.0, -0.1)
	visual.add_child(lanca)
	Util.mesh(lanca, Util.box(Vector3(0.07, 0.07, 2.0)), Color(0.45, 0.32, 0.2), Vector3(0, 0, -0.6))
	Util.mesh(lanca, Util.cyl(0.0, 0.1, 0.35, 6), Color(0.75, 0.75, 0.8), Vector3(0, 0, -1.7)).rotation.x = -PI / 2.0
	Util.mesh(visual, Util.cyl(0.38, 0.38, 0.08, 12), Color(0.55, 0.3, 0.15), Vector3(-0.42, 1.0, -0.1)).rotation.z = PI / 2.0
	var placa := Util.sign_label(self, nome, Vector3(0, 2.2, 0))
	placa.pixel_size = 0.007
	placa.modulate = Color(0.9, 0.9, 0.8, 0.8)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	ataque_cd -= delta
	acao_left -= delta
	procura_cd -= delta
	if procura_cd <= 0.0 or not _vivo(alvo):
		procura_cd = 0.4
		alvo = _procurar()
	var move := Vector3.ZERO
	if _vivo(alvo):
		var to: Vector3 = alvo.global_position - global_position
		to.y = 0.0
		var dist := to.length() - float(alvo.hit_radius)
		if dist > ALCANCE:
			move = to.normalized() * VELOCIDADE
		elif ataque_cd <= 0.0:
			_atacar()
		if to.length() > 0.05:
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(to.normalized()), 10.0 * delta)
	else:
		var back := post - global_position
		back.y = 0.0
		if back.length() > 0.8:
			move = back.normalized() * VELOCIDADE * 0.7
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(back.normalized()), 6.0 * delta)
		elif health < max_health:
			health = minf(max_health, health + 6.0 * delta)
	velocity.x = move.x
	velocity.z = move.z
	move_and_slide()
	if acao_left <= 0.0:
		Modelos.tocar(modelo, "run" if move.length() > 0.1 else "idle")


func _vivo(t) -> bool:
	return t != null and is_instance_valid(t) and float(t.health) > 0.0 and t.is_in_group("enemies")


## Inimigo mais próximo do posto (não vai longe da vila atrás de ninguém).
func _procurar() -> Node3D:
	var melhor: Node3D = null
	var melhor_d := RAIO_POSTO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.is_guard:
			continue
		var d := Util.flat_dist(e.global_position, post)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	return melhor


func _atacar() -> void:
	ataque_cd = RECARGA
	acao_left = 0.45
	Modelos.tocar(modelo, "attack", 0.05)
	var tw := lanca.create_tween()
	tw.tween_property(lanca, "position:z", -0.6, 0.1)
	tw.tween_property(lanca, "position:z", -0.1, 0.15)
	alvo.take_hit(DANO, self)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if dead:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		health = 0.0
		dead = true
		remove_from_group("village")
		Modelos.tocar(modelo, "death", 0.05)
		lanca.visible = false
		if main != null:
			main.hud.toast("%s caiu. Levanta ao amanhecer." % nome)


## Chamado ao amanhecer.
func levantar() -> void:
	health = max_health
	if dead:
		dead = false
		add_to_group("village")
		lanca.visible = true
		global_position = post + Vector3(0, 0.5, 0)
		Modelos.tocar(modelo, "idle", 0.0)
