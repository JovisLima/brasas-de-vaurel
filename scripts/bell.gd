## Sino-Brasa: o coração da vila. Se a vida dele chegar a zero, a partida acaba.
extends StaticBody3D

signal destroyed

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const BarraMundo = preload("res://scripts/barra_mundo.gd")
## Um modelo do Tripo por nível (assets/modelos/tripo/vil_sino_n1..n3.glb), com a altura em metros.
const ALTURA_NIVEL := [5.0, 5.4, 5.8]

var max_health := 600.0
var health := 600.0
var hit_radius := 4.4
## Alcance do E: do pé da base (raio 4,5) até o alto dela. Menor que o raio de golpe, para não
## roubar a vez da forja e do Ivo, que ficam perto.
var raio_interacao := 3.2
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
const OLHAR := 0.1  # sem ninguém ao alcance, procura de novo depois disto (não a cada passo)
const PULSE_RADIUS := 8.5
## Base do sino (vil_praca do Tripo): diâmetro, altura do degrau de cima e raio do alto plano.
const BASE_DIAMETRO := 9.0
const BASE_ALTURA := 0.95
const BASE_TOPO_RAIO := 3.0
## (nomes antigos, usados por outros scripts)
const PATAMAR_RAIO := 4.5
const PATAMAR_ALTURA := BASE_ALTURA
## Onde o modelo do sino se apoia (no alto do patamar).
var suporte: Node3D
const PULSE_DAMAGE := 20.0


func _ready() -> void:
	add_to_group("village")
	# barra de vida 3D em cima do sino (só aparece quando ele está ferido)
	BarraMundo.criar(self, BASE_ALTURA + ALTURA_NIVEL[0] + 1.6, 3.2, Color(1.0, 0.62, 0.2))
	# base do sino do Tripo (vil_praca.glb: dois degraus de laje com o sol de brasa no meio). Dá para subir:
	# a colisão é um tronco de cone baixo (rampa suave por cima dos degraus), e o sino fica direto no alto
	var base := Tripo.objeto(self, "vil_praca", Vector3(BASE_DIAMETRO, 0, BASE_DIAMETRO))
	# as lajes laranja rachadas chamavam mais atenção que o próprio sino: um tom de pedra mais calmo
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null:
			m = m.duplicate()
			m.albedo_color = m.albedo_color * Color(0.8, 0.74, 0.72)
			(mi as MeshInstance3D).material_override = m
	var rampa := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector3(cos(a) * BASE_DIAMETRO * 0.5, 0.0, sin(a) * BASE_DIAMETRO * 0.5))
		pts.append(Vector3(cos(a) * BASE_TOPO_RAIO, BASE_ALTURA, sin(a) * BASE_TOPO_RAIO))
	rampa.points = pts
	Util.collider(self, rampa)
	# o sino (armação e bronze): só ele segura quem chega perto
	var corpo := CylinderShape3D.new()
	corpo.radius = 1.7
	corpo.height = 5.0
	Util.collider(self, corpo, Vector3(0, BASE_ALTURA + 2.5, 0))
	suporte = Node3D.new()
	suporte.position = Vector3(0, BASE_ALTURA - 0.04, 0)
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
	Iluminacao.fogo(glow, true)
	level_label = Util.sign_label(self, "", Vector3(0, PATAMAR_ALTURA + 6.4, 0))
	Fx.embers(self, Vector3(0, PATAMAR_ALTURA + 1.2, 0), 1.2, 18)
	_refresh_label()


## Com o cenário pronto: na sombra da luz do Sino ficam só ele e quem anda (o alcance é o do Sino reforjado).
func sombra_da_luz(cenario: Node) -> void:
	Iluminacao.so_quem_se_mexe(glow, cenario, 18.0, suporte)


## Parte da vida máxima que cada golpe de colosso tira do Sino (nos jogadores o dano do colosso é o normal).
const DANO_COLOSSO := 0.2


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	if _from != null and is_instance_valid(_from) and _from.get("is_colossus") == true:
		amount = max_health * DANO_COLOSSO
	elif int(get_meta("dobre_ate", 0)) > Time.get_ticks_msec():
		amount *= 0.7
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
## `custo`: o custo já ajustado ao número de jogadores (main.custo_vila); vazio = o da tabela.
func upgrade(custo: Dictionary = {}) -> bool:
	if level >= Game.BELL_LEVELS.size():
		return false
	var next: Dictionary = Game.BELL_LEVELS[level]
	if not Game.pay_cost(custo if not custo.is_empty() else next["custo"]):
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
		pulse_cd = OLHAR
		return
	pulse_cd = PULSE_INTERVAL
	Util.ring(get_parent(), global_position, Color(1.0, 0.55, 0.2), PULSE_RADIUS)
	for e in targets:
		e.burn(2.0)
		e.take_hit(PULSE_DAMAGE, null, "fogo")
