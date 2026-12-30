## A Irmã Calada, líder da Ordem do Pavio Apagado: um duelo na véspera do Silêncio. Ela não faz som nenhum, e perto dela o
## mundo fica mudo (ordem.gd): cada golpe se lê só com os olhos. Varre em meia-lua; desaparece e volta ao lado de alguém
## (e atravessa os portões assim); põe o dedo nos lábios e cala as habilidades de quem ficar no círculo; na metade da vida
## os ecos de cinza dela varrem junto. Vencida, não morre: se ajoelha e fala por sinais (ordem.gd, a proposta).
## `modo`: 0 luta, 1 sumida, 2 ajoelhada.
extends "res://scripts/enemy.gd"

const Vfx = preload("res://scripts/ordem/vfx.gd")

enum {LUTA, SUMIDA, AJOELHADA}
const VARRIDA := 3.7
const VARRIDA_MEIO := 1.75  # rad para cada lado
const PASSO_CD := Vector2(6.0, 8.5)
const PASSO_VAI := 0.45
const PASSO_VOLTA := 0.3
const PASSO_LONGE_M := 22.0
const CALA_CD := Vector2(11.0, 14.0)
const CALA_GESTO := 1.6
const CALA_CAI := 1.45
const CALA_RAIO := 2.4
const CALA_DANO := 0.6  # do dano dela
const ECOS_CD := Vector2(9.0, 12.0)
const ECOS_TEMPO := 1.15
const ECOS_DANO := 0.7
## Ombro a ombro no coop: vida a mais por jogador (main.fator_coop).
const COOP := Vector2(0.6, 0.45)

var _passo_cd := 4.0
var _cala_cd := 7.0
var _ecos_cd := 0.0
var _some := 0.0
var _volta_em := Vector3.ZERO
var _metade := false


func _ready() -> void:
	super()
	if modo == AJOELHADA:
		mostrar_modo(-1)


## Ela não fala, não ruge e não desafia.
func rugir() -> void:
	pass


func _desafiar() -> bool:
	return false


func boss_info() -> Dictionary:
	return {"nome": "A Irmã Calada", "kind": kind, "elemento": elemento, "variante": "", "vida": health, "max": max_health,
		"fase": 2 if _metade else 1, "fases": 2, "concha": false, "extra": "  ·  ecos de cinza" if _metade else ""}


## Convidado: a fase chega na foto do anfitrião, como a dos colossos (main.aplicar_foto_rapida).
func aplicar_rede(info: Dictionary) -> void:
	_metade = int(info.get("fase", 1)) > 1


func _physics_process(delta: float) -> void:
	if modo == AJOELHADA:
		return
	if modo == SUMIDA:
		_some -= delta
		if _some <= 0.0:
			_reaparecer()
		return
	_passo_cd -= delta
	_cala_cd -= delta
	_ecos_cd -= delta
	if not _metade and health <= max_health * 0.5:
		_metade = true
		_ecos_cd = 0.0
		main.aviso_para_todos("A Irmã Calada se parte em ecos de cinza. Cada eco varre uma vez: saia do desenho no chão.", false)
	if stun_left <= 0.0 and windup_left <= 0.0 and parado_left <= 0.0 and golpe_fim_left <= 0.0 and _alive(target):
		if _pensar():
			return
	super(delta)


## Escolhe o próximo truque. true: já começou um.
func _pensar() -> bool:
	if not target.is_in_group("players"):
		# o portão fechado não a segura
		if "portao" in target and target.portao and Util.flat_dist(target.global_position, global_position) < 9.0:
			var dentro := _dentro_da_vila(global_position)
			_sumir(target.dir * (main.MURO_RAIO + (4.0 if dentro else -5.0)))
			return true
		return false
	var d := Util.flat_dist(target.global_position, global_position)
	if _cala_cd <= 0.0 and d < 16.0:
		_calar()
		return false
	if _metade and _ecos_cd <= 0.0 and d < 18.0:
		_ecos()
		return false
	if _passo_cd <= 0.0 and d > 2.5 and d < PASSO_LONGE_M:
		var lado := Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
		if "facing" in target and randf() < 0.6 and target.facing.length() > 0.1:
			lado = -target.facing.normalized()
		var onde: Vector3 = target.global_position + lado * 2.3
		if _dentro_da_vila(onde) == _dentro_da_vila(global_position) and not main.em_lago(onde, 0.6):
			_sumir(onde)
			return true
	return false


func _jogadores(raio: float) -> Array:
	return Util.no_andar(global_position, get_tree().get_nodes_in_group("players")).filter(func(p) -> bool:
		return not p.dead and Util.flat_dist(p.global_position, global_position) < raio)


# ---------------------------------------------------------------- o passo calado

func _sumir(para: Vector3) -> void:
	_passo_cd = randf_range(PASSO_CD.x, PASSO_CD.y)
	_volta_em = para
	_some = PASSO_VAI + PASSO_VOLTA
	velocity = Vector3.ZERO
	knockback = Vector3.ZERO
	mudar_modo(SUMIDA)


func _reaparecer() -> void:
	var de := global_position
	_volta_em.y = main.altura(_volta_em) + 0.1
	global_position = _volta_em
	main.ordem.mostrar("passo", de, [_volta_em])
	mudar_modo(LUTA)
	target = _pick_target()  # do outro lado do portão o alvo é outro
	retarget_cd = 0.5
	attack_cd = minf(attack_cd, 0.25)
	if _alive(target):
		var para := (target.global_position - global_position) * Vector3(1, 0, 1)
		if para.length() > 0.1:
			visual.rotation.y = Util.yaw_for(para.normalized())


# ---------------------------------------------------------------- os golpes

func _frente() -> Vector3:
	return Vector3(0, 0, -1).rotated(Vector3.UP, visual.rotation.y)


## Também no convidado (main._aplicar_inimigos): o desenho no chão é o aviso, porque som não há.
func mostrar_preparo() -> void:
	modelo.acao("atacar")
	Combate.brilho_preparo(body_mesh, windup_time, 0.3, Color(0.8, 0.84, 1.0))
	var rumo := _frente()
	if _alive(target):  # ela ainda está virando: o desenho já nasce para onde o golpe vai
		var para := (target.global_position - global_position) * Vector3(1, 0, 1)
		if para.length() > 0.1:
			rumo = para.normalized()
			visual.rotation.y = Util.yaw_for(rumo)
	Vfx.aviso_varrida(main, global_position, rumo, VARRIDA, VARRIDA_MEIO, windup_time)


func _strike() -> void:
	Combate.apagar_preparo(body_mesh)
	main.ordem.mostrar("varrida", global_position, [_frente(), VARRIDA, VARRIDA_MEIO])
	_varrer(global_position, _frente(), damage)


func _varrer(onde: Vector3, rumo: Vector3, dano: float) -> void:
	for grupo in ["players", "village"]:
		for n in Util.no_andar(onde, get_tree().get_nodes_in_group(grupo)):
			if float(n.health) <= 0.0 or _so_muro(n):
				continue
			var ate: Vector3 = (n.global_position - onde) * Vector3(1, 0, 1)
			if ate.length() - float(n.hit_radius) > VARRIDA:
				continue
			if ate.length() < 0.6 or absf(rumo.angle_to(ate.normalized())) < VARRIDA_MEIO + 0.12:
				n.take_damage(dano, self)


## Dedo nos lábios: um círculo debaixo de cada jogador, e quem ficar nele perde a voz das habilidades por um tempo.
func _calar() -> void:
	_cala_cd = randf_range(CALA_CD.x, CALA_CD.y)
	parado_left = CALA_GESTO
	acao_left = maxf(acao_left, CALA_GESTO)
	attack_cd = maxf(attack_cd, CALA_GESTO + 0.3)
	main.ordem.gesto(self, "cala", CALA_GESTO)
	var onde: Array = _jogadores(20.0).map(func(p) -> Vector3: return p.global_position)
	main.ordem.mostrar("marcas", global_position, [onde, CALA_RAIO, CALA_CAI])
	get_tree().create_timer(CALA_CAI, false, true).timeout.connect(func() -> void:
		if is_inside_tree() and modo != AJOELHADA:
			main.ordem.calar_em(onde, CALA_RAIO, damage * CALA_DANO, self))


## Dois ecos para cada jogador por perto (no máximo seis), cada um de um lado, varrendo ao mesmo tempo.
func _ecos() -> void:
	_ecos_cd = randf_range(ECOS_CD.x, ECOS_CD.y)
	var lista: Array = []
	for p in _jogadores(20.0).slice(0, 3):
		var a := randf() * TAU
		for i in 2:
			var fora := Vector3(cos(a + i * 2.2), 0, sin(a + i * 2.2))
			var onde: Vector3 = p.global_position + fora * 2.8
			onde.y = main.altura(onde)
			lista.append([onde, -fora])
	if lista.is_empty():
		return
	main.ordem.mostrar("ecos", global_position, [lista, VARRIDA, ECOS_MEIO, ECOS_TEMPO])
	get_tree().create_timer(ECOS_TEMPO, false, true).timeout.connect(func() -> void:
		if is_inside_tree() and modo != AJOELHADA:
			for e in lista:
				_varrer_eco(e[0], e[1]))


const ECOS_MEIO := 0.8

func _varrer_eco(onde: Vector3, rumo: Vector3) -> void:
	for p in Util.no_andar(onde, get_tree().get_nodes_in_group("players")):
		var ate: Vector3 = (p.global_position - onde) * Vector3(1, 0, 1)
		if not p.dead and ate.length() - float(p.hit_radius) < VARRIDA and (ate.length() < 0.6 or rumo.angle_to(ate.normalized()) < ECOS_MEIO + 0.1):
			p.take_damage(damage * ECOS_DANO, self)


# ---------------------------------------------------------------- a queda que não é morte

func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	if modo != LUTA:
		return
	var antes = target
	super(amount, from, el)
	if from == null or not is_instance_valid(from) or not from.is_in_group("players"):
		target = antes if is_instance_valid(antes) else null  # torre e vigia não a tiram do duelo


func _die() -> void:
	if modo == AJOELHADA:
		return
	ajoelhar()
	main.ordem.vencida(self)


## Sai da luta e fica no lugar, falando por sinais.
func ajoelhar() -> void:
	health = maxf(1.0, max_health * 0.1)
	windup_left = 0.0
	velocity = Vector3.ZERO
	stun_left = 0.0
	visual.rotation.z = 0.0
	remove_from_group("enemies")
	remove_from_group("hittable")
	set_deferred("collision_layer", 0)
	Combate.apagar_preparo(body_mesh)
	if modo == SUMIDA:
		visual.visible = true
	mudar_modo(AJOELHADA)


func mostrar_modo(antes: int) -> void:
	if modelo == null:
		return
	match modo:
		SUMIDA:
			modelo.especial("some", PASSO_VAI)
			var tw := create_tween()
			tw.tween_method(func(v: float) -> void: Vfx.transparente(visual, v), 0.0, 1.0, PASSO_VAI)
			tw.tween_callback(func() -> void: visual.visible = modo != SUMIDA)
		LUTA:
			visual.visible = true
			Vfx.transparente(visual, 0.0)
			modelo.largar_gesto("some")
		AJOELHADA:
			visual.visible = true
			Vfx.transparente(visual, 0.0)
			if antes < 0:
				modelo.laco("sinais")
				return
			modelo.especial("ajoelhar", 1.6)
			var tw := create_tween()
			tw.tween_interval(1.55)
			tw.tween_callback(func() -> void: modelo.laco("sinais"))
