## O que fica solto no peito da Sentinela do Sino Velho (tools/blender/chefes/rig_sentinela.py): as duas folhas da porta (ossos
## "porta_d" e "porta_e") e o sino velho que pende atrás delas ("sino"). Antes da fúria quem as move é só o clipe. Na fúria ele as
## arranca, e dali em diante elas não fecham mais: este nó as segura escancaradas por cima de qualquer clipe, balançando com o corpo,
## e o sino pende a prumo e oscila com os passos. SÓ VISUAL: cada máquina faz a conta com o corpo que está vendo.
extends SkeletonModifier3D

const ABERTAS := 1.78   # rad; ESCANCARADAS em tools/blender/golpes_sentinela.py
## Folha: comprimento (m), mola (1/s²) e freio (1/s) da dobradiça velha, e até onde ela vai em volta do lugar (rad).
const FOLHA := 0.77
const MOLA := 46.0
const FREIO := 3.2
const SOLTA := Vector2(-0.55, 0.2)
## Sino: do gancho à boca (m), freio, e quanto cabe na câmara: para trás, para a frente com as portas abertas, e para os lados (rad).
const PENDE := 1.3
const FREIO_SINO := 0.55
const CABE := Vector3(0.07, 0.6, 0.28)

var _furia := 0.0
var _peito := -1
var _sino := -1
var _folhas: Array = []             # [osso, lado (+1 = d), dobradiça no espaço do osso do peito]
var _gancho := Vector3.ZERO
var _direito := Basis.IDENTITY      # desfaz a posição de descanso do peito
var _x := PackedFloat32Array([0, 0])
var _v := PackedFloat32Array([0, 0])
var _pend := Vector2.ZERO           # o sino: para a frente e para o lado "d" (rad)
var _pend_v := Vector2.ZERO
var _antes: Array = []              # onde cada ponto (duas dobradiças e o gancho) estava no mundo
var _vel: Array = []


## Prende ao esqueleto. Devolve null se ele não tem as portas.
static func prender(esq: Skeleton3D) -> SkeletonModifier3D:
	if esq == null or esq.find_bone("porta_d") < 0 or esq.find_bone("sino") < 0:
		return null
	var no: SkeletonModifier3D = load("res://scripts/portas_sentinela.gd").new()
	no.name = "Portas"
	no.active = false
	esq.add_child(no)
	return no


func _ready() -> void:
	var esq := get_skeleton()
	_peito = esq.find_bone("peito")
	_sino = esq.find_bone("sino")
	var volta := esq.get_bone_global_rest(_peito).affine_inverse()
	_direito = volta.basis.orthonormalized()
	for q: Array in [["porta_d", 1.0], ["porta_e", -1.0]]:
		var osso := esq.find_bone(q[0])
		_folhas.append([osso, q[1], volta * esq.get_bone_global_rest(osso).origin])
	_gancho = volta * esq.get_bone_global_rest(_sino).origin


## Colosso: de 0 (portas só no clipe) a 1 (arrancadas).
func abrir(furia: float) -> void:
	_furia = furia
	active = furia > 0.0


## Na morte o clipe leva as folhas e o sino até o chão, como peças soltas.
func largar() -> void:
	active = false


func _process_modification_with_delta(delta: float) -> void:
	var esq := get_skeleton()
	if esq == null or _peito < 0:
		return
	delta = clampf(delta, 0.0, 0.05)
	var peito := esq.global_transform * esq.get_bone_global_pose(_peito)
	var vira := peito.basis.orthonormalized() * _direito   # do corpo em descanso para o mundo
	var pontos: Array = [peito * (_folhas[0][2] as Vector3), peito * (_folhas[1][2] as Vector3), peito * _gancho]
	var puxa: Array = [_puxao(0, pontos[0], delta), _puxao(1, pontos[1], delta), _puxao(2, pontos[2], delta)]
	_antes = pontos
	var abre := 0.0
	for i in 2:
		var osso: int = _folhas[i][0]
		var lado: float = _folhas[i][1]
		var ang := maxf(lado * _no_clipe(esq, osso, Vector3.UP), ABERTAS * smoothstep(0.0, 1.0, _furia))
		var n := vira * Vector3(lado * sin(ang + _x[i]), 0.0, cos(ang + _x[i]))   # para onde a ponta da folha vai quando ela abre
		_v[i] += (1.5 / FOLHA * n.dot(puxa[i]) - MOLA * _x[i] - FREIO * _v[i]) * delta
		_x[i] += _v[i] * delta
		if _x[i] < SOLTA.x or _x[i] > SOLTA.y:
			_x[i] = clampf(_x[i], SOLTA.x, SOLTA.y)
			_v[i] *= -0.3   # bateu na coluna
		_girar(esq, osso, Quaternion(Vector3.UP, lado * maxf(0.0, ang + _x[i] * _furia)))
		abre = maxf(abre, ang)
	# o sino: um pêndulo, no espaço do peito
	var g := vira.inverse() * (puxa[2] as Vector3)
	var forca := g.length() / PENDE
	var cai := Vector2(atan2(g.z, maxf(0.5, -g.y)), atan2(g.x, maxf(0.5, -g.y)))
	_pend_v += Vector2(sin(cai.x - _pend.x), sin(cai.y - _pend.y)) * forca * delta
	_pend_v *= exp(-FREIO_SINO * delta)
	_pend += _pend_v * delta
	var clipe := -_no_clipe(esq, _sino, Vector3.RIGHT)
	var frente := CABE.x + CABE.y * clampf(abre / ABERTAS, 0.0, 1.0)
	if _pend.x + clipe < -CABE.x or _pend.x + clipe > frente:
		_pend.x = clampf(_pend.x + clipe, -CABE.x, frente) - clipe
		_pend_v.x *= -0.35
	if absf(_pend.y) > CABE.z:
		_pend.y = clampf(_pend.y, -CABE.z, CABE.z)
		_pend_v.y *= -0.35
	_girar(esq, _sino, Quaternion(Vector3.BACK, _pend.y) * Quaternion(Vector3.RIGHT, -(_pend.x + clipe)))


## O peso que o que está pendurado em `p` sente (m/s²): a gravidade menos a aceleração do ponto.
func _puxao(i: int, p: Vector3, delta: float) -> Vector3:
	if _antes.size() <= i or delta <= 0.0 or p.distance_to(_antes[i]) > 3.0:
		if _vel.size() <= i:
			_vel.append(Vector3.ZERO)
		_vel[i] = Vector3.ZERO
		return Vector3.DOWN * 9.8
	var nova: Vector3 = (_vel[i] as Vector3).lerp((p - _antes[i]) / delta, 1.0 - exp(-16.0 * delta))
	var a: Vector3 = (nova - _vel[i]) / delta
	_vel[i] = nova
	return Vector3.DOWN * 9.8 - a.limit_length(45.0)


## Quanto o clipe gira o osso em volta de `eixo` (rad), com o corpo em descanso.
static func _no_clipe(esq: Skeleton3D, osso: int, eixo: Vector3) -> float:
	var r := esq.get_bone_global_rest(osso).basis.get_rotation_quaternion()
	var q := r * esq.get_bone_rest(osso).basis.get_rotation_quaternion().inverse() * esq.get_bone_pose_rotation(osso) * r.inverse()
	return wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(eixo), q.w), -PI, PI)


## Põe o osso em descanso, girado de `q` (nos eixos do corpo em descanso).
static func _girar(esq: Skeleton3D, osso: int, q: Quaternion) -> void:
	var r := esq.get_bone_global_rest(osso).basis.get_rotation_quaternion()
	esq.set_bone_pose_rotation(osso, esq.get_bone_rest(osso).basis.get_rotation_quaternion() * r.inverse() * q * r)
