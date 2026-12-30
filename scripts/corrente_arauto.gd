## A corrente do Arauto de Ferrugem. O sino da maça é uma peça solta do .glb (osso "sino"): no volteio e no dobre
## o clipe o tira do cabo (osso "maca"), e estes são os elos que aparecem entre os dois. Encaixado, nada é
## desenhado. SÓ VISUAL: lê os ossos em cada máquina, então o convidado vê igual sem mensagem nenhuma pela rede.
extends MultiMeshInstance3D

const ELOS := 30
const PASSO := 0.34      # m entre o começo de um elo e o do próximo
const CABO := 0.168      # da mão ao gargalo, na escala do arquivo (MACA_GARGALO em tools/blender/chefes/juntas_arauto.py)

static var _elo: Mesh = null
static var _ferro: Material = null

var esq: Skeleton3D
var _cabo := -1
var _sino := -1
var _ant := Vector3.ZERO
var _vel := Vector3.ZERO


## Prende a corrente ao esqueleto. Devolve null se ele não tem as duas peças.
static func prender(pai: Node3D, esqueleto: Skeleton3D) -> Node3D:
	if esqueleto == null or esqueleto.find_bone("maca") < 0 or esqueleto.find_bone("sino") < 0:
		return null
	var no: MultiMeshInstance3D = load("res://scripts/corrente_arauto.gd").new()
	no.name = "Corrente"
	no.esq = esqueleto
	pai.add_child(no)
	return no


func _ready() -> void:
	_cabo = esq.find_bone("maca")
	_sino = esq.find_bone("sino")
	top_level = true
	global_transform = Transform3D.IDENTITY
	if _elo == null:
		var t := TorusMesh.new()
		t.inner_radius = 0.075
		t.outer_radius = 0.155
		t.rings = 10
		t.ring_segments = 5
		_elo = t
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.18, 0.16, 0.125)
		m.roughness = 0.92
		m.metallic = 0.25
		m.metallic_specular = 0.25
		_ferro = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _elo
	multimesh.instance_count = ELOS
	multimesh.visible_instance_count = 0
	material_override = _ferro
	custom_aabb = AABB(Vector3.ONE * -5000.0, Vector3.ONE * 10000.0)
	visible = false
	# depois do clipe e do giro do tronco: é a pose que a malha vai usar neste quadro
	esq.skeleton_updated.connect(_esticar)


## Onde estão, agora, a ponta do cabo e o gargalo do sino.
func pontas() -> PackedVector3Array:
	var g := esq.global_transform
	return PackedVector3Array([g * (esq.get_bone_global_pose(_cabo) * Vector3(0, CABO, 0)), g * esq.get_bone_global_pose(_sino).origin])


func _esticar() -> void:
	if not is_inside_tree() or not esq.is_inside_tree():
		return
	var delta := get_process_delta_time()
	var p := pontas()
	var a := p[0]
	var b := p[1]
	var d := a.distance_to(b)
	if delta > 0.0:
		_vel = _vel.lerp((b - _ant) / delta, minf(1.0, delta * 18.0))
	_ant = b
	visible = d > 0.3 and esq.is_visible_in_tree()
	if not visible:
		return
	# solta, ela pende; girando depressa, estica e fica para trás da curva
	var pressa := clampf(_vel.length() / 28.0, 0.0, 1.0)
	var barriga := Vector3.DOWN * d * lerpf(0.2, 0.02, pressa) - _vel.limit_length(40.0) * 0.012 * minf(1.0, d / 3.0)
	var n := mini(ELOS, maxi(2, int(round(d * lerpf(1.1, 1.0, pressa) / PASSO)) + 1))
	multimesh.visible_instance_count = n
	var ant := a
	var piso := minf(a.y, b.y) - d * 0.12 - 0.1
	for i in n:
		var k := (i + 0.5) / n
		var q := a.lerp(b, k) + barriga * 4.0 * k * (1.0 - k)
		q.y = maxf(q.y, piso)
		var k2 := (i + 1.0) / n
		var fim := a.lerp(b, k2) + barriga * 4.0 * k2 * (1.0 - k2)
		fim.y = maxf(fim.y, piso)
		var rumo := fim - ant
		var x := rumo.normalized() if rumo.length() > 0.001 else Vector3.FORWARD
		var y := x.cross(Vector3.UP if absf(x.y) < 0.95 else Vector3.RIGHT).normalized()
		if i % 2 == 1:  # um elo deitado, um em pé
			y = x.cross(y).normalized()
		multimesh.set_instance_transform(i, Transform3D(Basis(x * maxf(1.0, rumo.length() / 0.21), y, x.cross(y)), q))
		ant = fim

