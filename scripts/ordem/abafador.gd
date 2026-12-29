## Abafador da Ordem: anda devagar com um círculo onde nada soa. Dentro dele as habilidades demoram mais para voltar.
## Atordoá-lo quebra o círculo por um tempo; depois ele bate os punhos no chão e o ergue de novo.
## `modo` 0 = círculo de pé, 1 = quebrado (vale em toda máquina: cada uma confere se o seu jogador está dentro).
extends "res://scripts/enemy.gd"

const Vfx = preload("res://scripts/ordem/vfx.gd")

const RAIO := 9.0
const QUEBRADO := 6.0
const GESTO := 1.7

var _volta := 0.0
var _circulo: Node3D


func _ready() -> void:
	super()
	add_to_group("abafadores")


## `pos` está no círculo dele?
func cala(pos: Vector3) -> bool:
	return modo == 0 and health > 0.0 and Util.flat_dist(pos, global_position) < RAIO and absf(pos.y - global_position.y) < Util.ANDAR


func _process(delta: float) -> void:
	super(delta)
	var perto: bool = modo == 0 and health > 0.0 and main != null and main.player != null and is_inside_tree() \
		and main.player.global_position.distance_to(global_position) < 45.0
	if perto and not is_instance_valid(_circulo):
		_circulo = Vfx.silencio(main, global_position, RAIO)
	elif not perto and is_instance_valid(_circulo):
		_apagar()
	if is_instance_valid(_circulo):
		_circulo.global_position = global_position


func _apagar() -> void:
	Vfx.silencio_some(_circulo)
	_circulo = null


func _exit_tree() -> void:
	if is_instance_valid(_circulo):
		_circulo.queue_free()
	_circulo = null


func stun(seconds: float, origem: String = "") -> void:
	super(seconds, origem)
	if health > 0.0:
		_volta = maxf(_volta, seconds + QUEBRADO)
		mudar_modo(1)


func _physics_process(delta: float) -> void:
	super(delta)
	if modo != 1 or stun_left > 0.0 or health <= 0.0:
		return
	_volta -= delta
	if _volta <= 0.0 and windup_left <= 0.0 and golpe_fim_left <= 0.0:
		parado_left = maxf(parado_left, GESTO)
		attack_cd = maxf(attack_cd, GESTO + 0.2)
		acao_left = maxf(acao_left, GESTO)
		mudar_modo(0)


func mostrar_modo(antes: int) -> void:
	if antes != 1 or modo != 0 or modelo == null:
		return
	modelo.especial("abafar", GESTO)
	var tw := create_tween()
	tw.tween_interval(GESTO * 0.55)
	tw.tween_callback(func() -> void:
		Fx.play_em("silencio_baque", global_position, -6.0, 0.05, 1.1)
		Vfx.abafa(main, global_position, RAIO))
