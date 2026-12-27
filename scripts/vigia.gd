## Vigia da vila: fica no posto ao lado de um portão e enfrenta os Enfumados que chegam perto.
## Se cair, levanta no próximo amanhecer.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const VidaNpc = preload("res://scripts/vida_npc.gd")
const Tripo = preload("res://scripts/tripo.gd")
const PassoRelevo = preload("res://scripts/passo_relevo.gd")

const VIDA := 140.0
const DANO := 14.0
const ALCANCE := 1.8
const RECARGA := 1.0
const RAIO_POSTO := 10.0
const VELOCIDADE := 4.2
## Fração da velocidade na volta ao posto (andando, em passo firme).
const PASSO_POSTO := 0.45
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
var nivel := 1
var dano := DANO
var pecas: Array = []
var alvo: Node3D
var ataque_cd := 0.0
var acao_left := 0.0
var procura_cd := 0.0
var _com_alvo := false
## Caído: segundos até levantar sozinho (e ao amanhecer levanta de qualquer jeito).
const LEVANTAR := 40.0
var levantar_left := 0.0
var placa: Label3D
var _passo: PassoRelevo  # anda com o chão lido da grade (scripts/passo_relevo.gd)


func _ready() -> void:
	_passo = PassoRelevo.new(self)
	add_to_group("vigias")
	add_to_group("village")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))
	collision_layer = 4  # não empurra o jogador
	collision_mask = 1 | 16 | 32 | 64
	visual = Node3D.new()
	add_child(visual)
	# modelo do Tripo conforme o treino (recruta, veterano e Guarda do Sino) e lança na mão
	placa = Util.sign_label(self, nome, Vector3(0, 2.2, 0))
	placa.pixel_size = 0.007
	set_nivel(nivel)
	placa.modulate = Color(0.9, 0.9, 0.8, 0.8)


func _physics_process(delta: float) -> void:
	if _passo.pisando:
		velocity.y = 0.0
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	if dead:
		velocity.x = 0.0
		velocity.z = 0.0
		_passo.andar(main)
		if not Rede.cliente():
			levantar_left -= delta
			if levantar_left <= 0.0:
				levantar()
		return
	ataque_cd -= delta
	acao_left -= delta
	procura_cd -= delta
	if procura_cd <= 0.0 or (_com_alvo and not _vivo(alvo)):
		alvo = _procurar()
		_com_alvo = alvo != null
		procura_cd = 0.4 if _com_alvo else 0.15  # sem ninguém por perto, não varre os monstros do mapa a cada passo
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
			# volta ao posto em passo firme, sem correr
			move = back.normalized() * VELOCIDADE * PASSO_POSTO
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(back.normalized()), 6.0 * delta)
		elif health < max_health:
			health = minf(max_health, health + (12.0 if nivel >= 3 else 6.0) * delta)
	velocity.x = move.x
	velocity.z = move.z
	_passo.andar(main)
	if acao_left <= 0.0:
		var anim := "idle"
		if move.length() > VELOCIDADE * (PASSO_POSTO + 0.1):
			anim = "run"
		elif move.length() > 0.1:
			anim = "walk"
		Modelos.tocar(modelo, anim)
		var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
		if ap != null:
			ap.speed_scale = 1.15 if anim == "walk" else 1.0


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
	acao_left = 0.8 if modelo.has_meta("npc_clipes") else 0.45  # o golpe inteiro, sem cortar no meio
	Modelos.tocar(modelo, "attack", 0.05)
	alvo.take_hit(dano, self)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if dead:
		return
	if int(get_meta("dobre_ate", 0)) > Time.get_ticks_msec():
		amount *= 0.7
	health -= amount
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		health = 0.0
		dead = true
		levantar_left = LEVANTAR
		remove_from_group("village")
		Modelos.tocar(modelo, "death", 0.05)
		lanca.visible = false
		if main != null and not Rede.cliente():
			main.aviso_para_todos("%s caiu. Levanta em %d s." % [nome, int(LEVANTAR)], false)


## Chamado ao amanhecer e quando acaba o tempo caído: levanta ali mesmo, com a vida cheia.
func levantar() -> void:
	health = max_health
	if dead:
		dead = false
		levantar_left = 0.0
		add_to_group("village")
		lanca.visible = true
		var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
		if ap != null and ap.has_animation("levantar"):
			acao_left = ap.get_animation("levantar").length
			Modelos.tocar(modelo, "levantar", 0.2)
		else:
			Modelos.tocar(modelo, "idle", 0.2)
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.8, 0.45), 12, 3.0, 0.1, 0.5)


## Treino dos vigias (1 a 3): mais vida e dano, e equipamento novo à vista.
func set_nivel(n: int) -> void:
	var antes := max_health
	nivel = n
	var info: Dictionary = Game.TREINO_VIGIAS[n - 1]
	if placa != null:
		placa.text = "%s  ·  %s" % [nome, info["nome"]]
	var forca := 1.5 if main != null and main.tem_bencao("vigias_fortes") else 1.0
	max_health = float(info["vida"]) * forca
	dano = float(info["dano"]) * forca
	if not dead:
		health = minf(max_health, health + (max_health - antes))
	var arquivo: String = ["npc_vigia_recruta", "npc_vigia_veterano", "npc_vigia_guarda_sino"][clampi(n, 1, 3) - 1]
	if modelo == null or String(modelo.get_meta("arquivo", "")) != arquivo:
		if modelo != null:
			modelo.queue_free()
		modelo = Tripo.personagem(visual, arquivo, 1.8)
		modelo.set_meta("arquivo", arquivo)
		body_mesh = Modelos.malha(modelo)
		lanca = Equipamento.punho(modelo)
		VidaNpc.armar(modelo)
		if n >= 3:
			load("res://scripts/capa_viva.gd").vestir_guarda(modelo)  # capa de tecido que se mexe
	Equipamento.arma(lanca, "lanca_vigia_brasa" if n >= 3 else "lanca_vigia")
	# a roupa de cada nível já vem no modelo do Tripo: sem peças de armadura por cima
	for p in pecas:
		if is_instance_valid(p):
			p.queue_free()
	pecas = []
