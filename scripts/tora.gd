## A tora do toco do Zeca: fica em pé e se abre em duas no golpe do machado (moradores.gd diz quando). As mesmas metades
## são a lenha que ele leva nos braços (pose_oficio.gd). Casca, anéis e madeira aberta vêm da textura da borda da estrada
## (est_borda_toras), sem arquivo novo.
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const TEXTURA := "res://assets/modelos/tripo/est_borda_toras_0.jpg"
## Onde ficam na textura: o meio e o raio dos anéis, e um pedaço só de casca.
const ANEIS := Vector2(0.176, 0.378)
const ANEIS_RAIO := 0.04
const CASCA := Rect2(0.306, 0.655, 0.046, 0.1)
## A textura é escura na casca e clara nos anéis: a tora inteira clareia, e a madeira volta ao tom da pilha de lenha.
const MADEIRA := Color(0.62, 0.58, 0.54)
## Raio de cada canto da meia volta: um pouco torto, para não parecer um cano.
const CANTOS := [1.0, 0.93, 1.04, 0.95, 1.05, 0.94, 1.0]
const RAIO := 0.1
const ALTO := 0.32
## Segundos: as metades caindo, no chão, sumindo, e a tora nova crescendo no toco antes do golpe seguinte.
const CAI := 0.36
const FICA := 0.8
const TROCA := 0.16

static var _malha: ArrayMesh
static var _mat: StandardMaterial3D
var _metades: Array[Node3D] = []
var _passo: Tween


## Em pé no alto do toco (`y`), com a rachadura no sentido do golpe (Z do nó).
static func em_pe(pai: Node3D, y: float, giro: float) -> Node3D:
	var t: Node3D = load("res://scripts/tora.gd").new()
	t.position.y = y
	t.rotation.y = giro
	pai.add_child(t)
	for lado in [1.0, -1.0]:
		t._metades.append(metade(t, RAIO, ALTO, Vector3.ZERO, lado * PI / 2.0))
	return t


## Meia tora de raio e comprimento dados, em pé a partir de `pos`: casca para +Z e a madeira aberta para -Z.
static func metade(pai: Node3D, raio: float, comp: float, pos: Vector3, giro: float) -> Node3D:
	if _malha == null:
		_malha = _fazer_malha()
		_mat = StandardMaterial3D.new()
		_mat.albedo_texture = load(TEXTURA)
		_mat.albedo_color = Color(1.4, 1.35, 1.3)
		_mat.vertex_color_use_as_albedo = true
		Tripo.ArteFosca.foscar(_mat)
	var mi := MeshInstance3D.new()
	mi.mesh = _malha
	mi.material_override = _mat
	mi.scale = Vector3(raio, comp, raio)
	mi.rotation.y = giro
	mi.position = pos
	pai.add_child(mi)
	return mi


## O golpe: cada metade tomba para um lado do toco; depois elas somem e outra tora aparece em pé.
func rachar() -> void:
	if _passo != null:
		_passo.kill()
	_passo = create_tween()
	_passo.tween_method(_por.bind(1.0), 0.0, 1.0, CAI)
	_passo.tween_interval(FICA)
	_passo.tween_method(func(tam: float): _por(1.0, tam), 1.0, 0.0, TROCA)
	_passo.tween_method(func(tam: float): _por(0.0, tam), 0.0, 1.0, TROCA)


## `cai`: de 0 (em pé, fechada) a 1 (as metades deitadas dos lados do toco, com a madeira aberta para cima).
func _por(cai: float, tam: float) -> void:
	var medida := Basis.from_scale(Vector3(RAIO, ALTO, RAIO) * maxf(tam, 0.01))
	var chao := RAIO + 0.02 - position.y
	for i in 2:
		var lado := 1.0 if i == 0 else -1.0
		var giro := Basis(Vector3.UP, 0.3 * cai) * Basis(Vector3.BACK, -lado * 1.62 * cai) * Basis(Vector3.UP, lado * PI / 2.0)
		_metades[i].transform = Transform3D(giro * medida, Vector3(lado * 0.27 * cai, chao * cai * cai + 0.3 * cai * (1.0 - cai), 0.05 * lado * cai))


## Meia volta de casca, as duas pontas com anéis e a face aberta, onde os anéis viram veios em pé. Raio e altura 1.
static func _fazer_malha() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# cada face é um leque de cantos [lugar, normal, uv]; a ordem sai da normal
	var face := func(cantos: Array, cor: Color) -> void:
		for i in range(1, cantos.size() - 1):
			var tri := [cantos[0], cantos[i], cantos[i + 1]]
			if (tri[1][0] - tri[0][0]).cross(tri[2][0] - tri[0][0]).dot(tri[0][1]) > 0.0:
				tri.reverse()
			for c in tri:
				st.set_color(cor)
				st.set_normal(c[1])
				st.set_uv(c[2])
				st.add_vertex(c[0])
	var n := CANTOS.size() - 1
	var volta: Array = []
	for i in n + 1:
		volta.append(Vector3(cos(PI * i / n), 0, sin(PI * i / n)))
	for i in n:
		var quina := []
		for par in [[i, 0.0], [i + 1, 0.0], [i + 1, 1.0], [i, 1.0]]:
			var d: Vector3 = volta[par[0]]
			quina.append([d * float(CANTOS[par[0]]) + Vector3.UP * float(par[1]), d, CASCA.position + CASCA.size * Vector2(float(par[0]) / n, par[1])])
		face.call(quina, Color.WHITE)
	for y in [0.0, 1.0]:
		var ponta := [[Vector3.UP * y, Vector3.UP * (y * 2.0 - 1.0), ANEIS]]
		for i in n + 1:
			var d: Vector3 = volta[i] * float(CANTOS[i])
			ponta.append([d + Vector3.UP * y, Vector3.UP * (y * 2.0 - 1.0), ANEIS + Vector2(d.x, d.z) * ANEIS_RAIO * 0.95])
		face.call(ponta, MADEIRA)
	var aberta := []
	for q in [Vector2(1, 0), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, 1)]:
		aberta.append([Vector3(q.x, q.y, 0), Vector3.FORWARD, ANEIS + Vector2(q.x * ANEIS_RAIO, (q.y - 0.5) * 0.01)])
	face.call(aberta, MADEIRA)
	return st.commit()
