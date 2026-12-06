## Sino-Brasa: o coração da vila. Se a vida dele chegar a zero, a partida acaba.
extends StaticBody3D

signal destroyed

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
## Um modelo do Tripo por nível (assets/modelos/tripo/vil_sino_n1..n3.glb), com a altura em metros.
const ALTURA_NIVEL := [5.0, 5.4, 5.8]

var max_health := 600.0
var health := 600.0
var hit_radius := 3.6
var body_mesh: MeshInstance3D
var base_color := Color(0.9, 0.48, 0.16)
var glow: OmniLight3D
var level := 1
var pulse_cd := 0.0
var level_label: Label3D
var modelo: Node3D
## Peças que mostram o nível do sino (braseiros, estandartes, coroa de brasa).
var enfeites: Node3D
var _nivel_visual := 1

const PULSE_INTERVAL := 3.0
const PULSE_RADIUS := 8.5
## Patamar de pedra do sino (como na arte da vila): raio e altura. O modelo do Tripo fica em cima.
const PATAMAR_RAIO := 3.7
const PATAMAR_ALTURA := 1.1
## Onde o modelo do sino se apoia (no alto do patamar).
var suporte: Node3D
const PULSE_DAMAGE := 20.0


func _ready() -> void:
	add_to_group("village")
	# patamar de pedra (não dá para subir: a escada é só de enfeite) com o sino do Tripo no alto
	var shape := CylinderShape3D.new()
	shape.radius = PATAMAR_RAIO
	shape.height = 6.0
	Util.collider(self, shape, Vector3(0, 3.0, 0))
	var degraus := BoxShape3D.new()
	degraus.size = Vector3(2.8, 1.2, 1.9)
	Util.collider(self, degraus, Vector3(0, 0.6, PATAMAR_RAIO + 0.6))
	var stone := Color(0.56, 0.53, 0.48)
	Util.mesh(self, Util.cyl(PATAMAR_RAIO - 0.1, PATAMAR_RAIO + 0.2, PATAMAR_ALTURA, 8), stone, Vector3(0, PATAMAR_ALTURA / 2.0, 0))
	Util.mesh(self, Util.cyl(PATAMAR_RAIO + 0.05, PATAMAR_RAIO + 0.05, 0.16, 8), stone * 1.12, Vector3(0, PATAMAR_ALTURA + 0.02, 0))
	# escada de frente (+Z) com muretas dos lados
	for i in 4:
		var h := PATAMAR_ALTURA * float(i + 1) / 4.0
		Util.mesh(self, Util.box(Vector3(2.3, h, 0.5)), stone * (1.05 - 0.03 * i), Vector3(0, h / 2.0, PATAMAR_RAIO - 0.25 + 0.5 * (4 - i) - 0.25))
	for x in [-1.0, 1.0]:
		Util.mesh(self, Util.box(Vector3(0.35, PATAMAR_ALTURA + 0.3, 2.2)), stone * 0.9, Vector3(x * 1.3, (PATAMAR_ALTURA + 0.3) / 2.0, PATAMAR_RAIO + 0.55))
	suporte = Node3D.new()
	suporte.position = Vector3(0, PATAMAR_ALTURA + 0.1, 0)
	add_child(suporte)

	_montar_modelo()
	enfeites = Node3D.new()
	add_child(enfeites)

	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.omni_range = 14.0
	glow.light_energy = 2.2
	glow.position = Vector3(0, PATAMAR_ALTURA + 2.0, 1.2)
	add_child(glow)
	level_label = Util.sign_label(self, "", Vector3(0, PATAMAR_ALTURA + 6.4, 0))
	Fx.embers(self, Vector3(0, PATAMAR_ALTURA + 1.2, 0), 1.2, 18)
	_refresh_label()


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	piscar()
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
	_brilho_reforjado()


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
	mostrar_nivel()
	var tw := create_tween()
	var esc: Vector3 = modelo.scale
	tw.tween_property(modelo, "scale", esc * 1.06, 0.15)
	tw.tween_property(modelo, "scale", esc, 0.25)
	return true


## Cada nível do sino tem o seu modelo do Tripo: nível 1 é o sino velho de bronze na armação de
## madeira, nível 2 o sino de cobre sobre pedra, nível 3 a armação de pedra com coroa e anel de brasa.
## O reforjado (4 fragmentos) acende o metal do sino com brilho de brasa.
func mostrar_nivel() -> void:
	_nivel_visual = level
	if modelo == null or int(modelo.get_meta("nivel", 0)) != level:
		_montar_modelo()
	_brilho_reforjado()


func _montar_modelo() -> void:
	if modelo != null:
		modelo.queue_free()
	var n := clampi(level, 1, ALTURA_NIVEL.size())
	# a frente do sino fica virada para a câmera (+Z)
	modelo = Tripo.objeto(suporte, "vil_sino_n%d" % n, Vector3(0, ALTURA_NIVEL[n - 1], 0))
	modelo.set_meta("nivel", level)
	modelo.set_meta("arquivo", "vil_sino_n%d" % n)
	body_mesh = Modelos.malha(modelo)


## Pisca claro ao levar dano e volta ao brilho de sempre (com ou sem o reforjado).
func piscar() -> void:
	var mat := body_mesh.material_override as StandardMaterial3D
	if mat == null:
		return
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission = Color.WHITE
	var tw := create_tween()
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, 0.15).from(0.8)
	tw.tween_callback(_brilho_reforjado)


func _brilho_reforjado() -> void:
	var mat := body_mesh.material_override as StandardMaterial3D
	if mat == null:
		return
	if Game.fragments >= 4:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.55, 0.25)
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 0.12
	return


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
