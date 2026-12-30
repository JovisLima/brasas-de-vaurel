## Portador de Cinza da Ordem: fica atrás dos irmãos e, de tempos em tempos, balança o turíbulo. A cinza cura quem é da
## Ordem por perto e deixa o golpe deles mais forte por um tempo. Sozinho, atira cinza de longe. Atordoar ou bater forte
## no meio do gesto estraga a bênção.
extends "res://scripts/enemy.gd"

const RAIO := 8.0
const CADA := 5.5
const GESTO := 1.7
const SAI := 0.95  # s do gesto até a cinza sair
const CURA := 0.12
const CURA_IRMA := 0.02
const SEGUE := 30.0

var _bencao_cd := 2.5
var _gesto := 0.0


func _physics_process(delta: float) -> void:
	super(delta)
	if health <= 0.0:
		return
	_bencao_cd -= delta
	if stun_left > 0.0:
		_gesto = 0.0
		return
	if _gesto > 0.0:
		_gesto -= delta
		if _gesto <= 0.0:
			_abencoar()
	elif _bencao_cd <= 0.0 and windup_left <= 0.0 and parado_left <= 0.0 and not _vale_a_pena():
		_bencao_cd = 0.3  # olha em volta de novo daqui a pouco, e não a cada passo
	elif _bencao_cd <= 0.0 and windup_left <= 0.0 and parado_left <= 0.0:
		_bencao_cd = CADA
		_gesto = SAI
		parado_left = GESTO
		acao_left = maxf(acao_left, GESTO)
		attack_cd = maxf(attack_cd, GESTO + 0.3)
		main.ordem.gesto(self, "bencao", GESTO)


func _irmaos(raio: float) -> Array:
	# primeiro a distância: são centenas de criaturas no mapa e só umas poucas estão aqui
	var p := global_position
	return get_tree().get_nodes_in_group("enemies").filter(func(e) -> bool:
		return absf(e.global_position.x - p.x) < raio and absf(e.global_position.z - p.z) < raio and absf(e.global_position.y - p.y) < Util.ANDAR \
			and Util.flat_dist(e.global_position, p) < raio and float(e.health) > 0.0 and main.ordem.eh_da_ordem(e))


## Há alguém ferido, ou irmãos por perto e a luta já começou.
func _vale_a_pena() -> bool:
	var l := _irmaos(RAIO)
	if l.any(func(e) -> bool: return e.health < e.max_health * 0.98):
		return true
	return l.size() > 1 and target != null and is_instance_valid(target) and target.is_in_group("players")


func _abencoar() -> void:
	var onde: Array = []
	for e in _irmaos(RAIO):
		e.health = minf(e.max_health, e.health + e.max_health * (CURA_IRMA if e.kind == "irma_calada" else CURA))
		main.ordem.fortalecer(e)
		onde.append(e.global_position)
	main.ordem.mostrar("bencao", global_position, [RAIO, onde])


func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	super(amount, from, el)
	if health > 0.0 and _gesto > 0.0 and amount >= max_health * 0.25:
		_gesto = 0.0
		modelo.acao("dano")
		Fx.float_text(global_position + Vector3(0, 1.9, 0), "Interrompido!", Color(0.75, 0.9, 1.0))


## Sem jogador por perto anda atrás de um irmão (nunca do Sabotador, que vai por cima do muro).
func _pick_target() -> Node3D:
	var t := super()
	if is_guard or (t != null and t.is_in_group("players")):
		return t
	var melhor: Node3D = null
	var melhor_d := SEGUE
	for e in _irmaos(SEGUE):
		if e == self or e.kind in ["portador_cinza", "sabotador"]:
			continue
		var d := Util.flat_dist(e.global_position, global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = e
	if melhor == null:
		return t
	attack_cd = maxf(attack_cd, 1.0)  # anda com ele, não atira nele
	return melhor
