## Capa de tecido que se mexe ao vivo: vento, corrida, virada, parada, pulo, rolamento, golpes e montaria.
##
## O molde e a pose de descanso vêm do Blender (tools/blender/capa_tecido.py, modificador Cloth), em
## assets/modelos/capa/capa_molde.json. O movimento é calculado a cada quadro na placa de vídeo com o mesmo tipo de
## conta (scripts/capa_viva.glsl): por isso serve para qualquer animação, sem gravar nada por clipe. O processador
## só manda onde estão as costas e as cápsulas do corpo; a malha lê as posições de volta por textura.
##
## É só visual: cada jogador simula na própria tela, nada passa pela rede.
## Sem placa que calcule (testes sem tela, modo de compatibilidade), a capa fica na pose vestida no Blender, presa às costas.
extends MeshInstance3D

const Equipamento = preload("res://scripts/equipamento.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const PASTA := "res://assets/modelos/capa/"
const COLUNAS := 29  # as mesmas de capa_viva.glsl
const LINHAS := 31
const CAPSULAS := 16
const LARG := COLUNAS * 2 - 1  # malha desenhada
const ALT := LINHAS * 2 - 1
const GROSSURA := 0.003  # metade da grossura do pano (m)
## Folga (m) de cada linha até a pose das costas, a partir da gola: o alto da capa acompanha o corpo, o resto é livre.
const FOLGAS := [0.0, 0.012, 0.03, 0.055, 0.09, 0.14, 0.2, 0.28]
## Jeito do tecido (lã encorpada) e de como o corpo o carrega.
static var jeito := {
	"peso": 11.0,
	"arrasto": 0.3,  # vento de frente (1/m): correndo a 5 m/s a capa sobe uns 30 graus; a 7, uns 45
	"parado": 0.5,  # ar parado (1/s): o balanço acaba sozinho
	"junto": 1.2,  # quanto o corpo leva o pano com ele (1/s): sem isto, o arranque joga a capa por cima da cabeça
	"alisa": 0.05,  # quanto os vizinhos se puxam por subpasso
	"enviesado": 0.15,
	"dobra": 6.0,
	"atrito": 0.5,
	"inercia": 0.55,  # quanto do arranque e da freada o pano sente (o jogo arranca quase na hora)
	"inercia_giro": 0.5,
	"suave": 0.06,  # s: amacia a velocidade do corpo
	"turbulencia": 0.16,
	"vento": 1.5,
}
const VEL_MAX := 14.0
const SUBPASSO := 1.0 / 600.0
const ACEL_MAX := 45.0
const GIRO_MAX := 12.0
const GROSSO := 0.012  # distância do pano às cápsulas (m)
const COURO := 0.02  # a mais nas cápsulas do tronco com armadura (m)
const PULO := 2.0  # andou mais que isso num quadro (teleporte): recomeça vestida
const TAMANHO := (4 * 3 + 8 + CAPSULAS * 6) * 4  # floats do buffer Quadro
const LONGE := 45.0  # da câmera (m): dali em diante não se vê o pano mexer

## Corpo em que o pano esbarra, para um boneco de 1,85 m: osso e deslocamento de cada ponta (m, eixos do modelo), os
## dois raios, a meia largura (0 = cápsula; senão uma placa de cantos redondos, como as costas) e se a armadura engrossa.
## Medido nas malhas do corpo, da saia da túnica e das armaduras. O tronco fica por último: é quem manda.
const CORPO := [
	["LeftArm", Vector3(0, -0.02, -0.02), "LeftForeArm", Vector3(0, 0, 0), 0.09, 0.062, 0.0, false],
	["RightArm", Vector3(0, -0.02, -0.02), "RightForeArm", Vector3(0, 0, 0), 0.09, 0.062, 0.0, false],
	["LeftForeArm", Vector3(0, 0, 0), "LeftHand", Vector3(0, 0, 0), 0.062, 0.055, 0.0, false],
	["RightForeArm", Vector3(0, 0, 0), "RightHand", Vector3(0, 0, 0), 0.062, 0.055, 0.0, false],
	["LeftHand", Vector3(0, 0, 0), "LeftHand", Vector3(0.06, -0.09, 0.03), 0.055, 0.06, 0.0, false],
	["RightHand", Vector3(0, 0, 0), "RightHand", Vector3(-0.06, -0.09, 0.03), 0.055, 0.06, 0.0, false],
	["Head", Vector3(0, 0.08, 0.01), "Head", Vector3(0, 0.12, 0.01), 0.13, 0.14, 0.0, false],
	["LeftLeg", Vector3(0, 0, 0), "LeftFoot", Vector3(0, 0, 0), 0.092, 0.08, 0.0, false],
	["RightLeg", Vector3(0, 0, 0), "RightFoot", Vector3(0, 0, 0), 0.092, 0.08, 0.0, false],
	["LeftUpLeg", Vector3(0, -0.15, -0.005), "LeftLeg", Vector3(0, 0, 0), 0.12, 0.09, 0.0, false],
	["RightUpLeg", Vector3(0, -0.15, -0.005), "RightLeg", Vector3(0, 0, 0), 0.12, 0.09, 0.0, false],
	["LeftUpLeg", Vector3(-0.03, 0, -0.01), "LeftUpLeg", Vector3(0, -0.17, -0.015), 0.16, 0.2, 0.0, false],
	["RightUpLeg", Vector3(0.03, 0, -0.01), "RightUpLeg", Vector3(0, -0.17, -0.015), 0.16, 0.2, 0.0, false],
	["Hips", Vector3(0, 0.0, -0.03), "Spine2", Vector3(0, -0.1, -0.02), 0.135, 0.13, 0.08, true],
	["Spine2", Vector3(0, -0.1, -0.035), "Spine2", Vector3(0, 0.1, -0.035), 0.13, 0.13, 0.085, true],
]

static var _moldes := {}
static var _malhas := {}
static var _programa := {}  # shader e pipeline, um só para todas as capas

var viva := false
var _cor := Color.WHITE
var _brilho := 0.0
var _sk: Skeleton3D
var _sk_local: Transform3D
var _costas := -1
var _pecas: Transform3D
var _pontas: Array = []  # [osso, ponto no espaço do osso, raio] de duas em duas
var _larguras: Array = []  # [osso, meia largura no espaço do osso, engrossa] por cápsula
var _joelhos: Array = []
var _couro := 0.0
var _corpo := "m"
var _gpu: Dictionary = {}
var _dt := 0.0
var _quer := false
var _comecou := false
var _antes := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _giro := Vector3.ZERO
var _peito_antes := Transform3D.IDENTITY
var _caps_antes := PackedVector3Array()
var _fase := Vector2.ZERO
var _tempo := 0.0
var _dados := PackedFloat32Array()


static func molde() -> Dictionary:
	if _moldes.is_empty() and ResourceLoader.exists(PASTA + "capa_molde.json"):
		_moldes = (load(PASTA + "capa_molde.json") as JSON).data
	return _moldes


## Veste a capa em `modelo` (personagem com ossos "mixamorig"). Devolve o nó, ou null se faltar arquivo ou osso.
static func vestir(modelo: Node3D, cor: Color, brilho: float) -> MeshInstance3D:
	var d := molde()
	var costas := Equipamento.anexo(modelo, "UpperChest")
	if d.is_empty() or costas == null:
		return null
	var c: MeshInstance3D = (load("res://scripts/capa_viva.gd") as GDScript).new()
	c.name = "Capa"
	c._corpo = "f" if String(modelo.get_meta("corpo", "")).ends_with("feminino") else "m"
	c._cor = cor
	c._brilho = brilho
	c.mesh = _malha_do_pano(c._corpo)
	c._pintar()
	c.add_to_group("sem_realce")  # a silhueta dela precisa andar com o pano
	c._sk = costas.get_parent().get_parent() as Skeleton3D
	c.viva = RenderingServer.get_rendering_device() != null and c._medir_corpo(modelo, costas)
	if c.viva:
		# no modelo, desfazendo a escala: dentro, 1 unidade = 1 metro
		modelo.add_child(c)
		c.scale = Vector3.ONE / modelo.scale.x
		c.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.9), Vector3(3.2, 3.6, 3.6))
		c._ligar()
	else:
		costas.add_child(c)
	return c


# ---------------------------------------------------------------- montagem

## Malha desenhada: duas faces (fora e forro) e a beirada, com o dobro de pontos do molde. Nos vértices vai a pose
## vestida no Blender; CUSTOM0 = ponto na textura das posições e o lado.
static func _malha_do_pano(corpo: String) -> ArrayMesh:
	if _malhas.has(corpo):
		return _malhas[corpo]
	var p: Array = molde()[corpo]
	var gr: Array = []
	for j in LINHAS:
		var l := PackedVector3Array()
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 3
			l.append(Vector3(p[k], p[k + 1], p[k + 2]))
		gr.append(_alisar(l))
	var pts: Array = []  # [linha][coluna] já com o dobro
	for j in ALT:
		var l := PackedVector3Array()
		l.resize(LARG)
		pts.append(l)
	for i in LARG:
		var col := PackedVector3Array()
		for j in LINHAS:
			col.append(gr[j][i])
		col = _alisar(col)
		for j in ALT:
			pts[j][i] = col[j]
	var n := LARG * ALT
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var cus := PackedFloat32Array()
	for lado in [1.0, -1.0]:
		for j in ALT:
			for i in LARG:
				var dx: Vector3 = pts[j][mini(i + 1, LARG - 1)] - pts[j][maxi(i - 1, 0)]
				var dy: Vector3 = pts[mini(j + 1, ALT - 1)][i] - pts[maxi(j - 1, 0)][i]
				var nn := dx.cross(dy).normalized()
				v.append(pts[j][i] + nn * GROSSURA * lado)
				nor.append(nn * lado)
				var tg := dx.normalized()
				tan.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, lado]))
				uv.append(Vector2(float(i) / (LARG - 1), float(j) / (ALT - 1)))
				cus.append_array(PackedFloat32Array([float(i), float(j), lado, 0.0]))
	# na Godot a face da frente é a de volta horária
	var ix := PackedInt32Array()
	for j in ALT - 1:
		for i in LARG - 1:
			var a := j * LARG + i
			ix.append_array(PackedInt32Array([a, a + LARG, a + 1, a + 1, a + LARG, a + LARG + 1]))
			ix.append_array(PackedInt32Array([n + a, n + a + 1, n + a + LARG, n + a + 1, n + a + LARG + 1, n + a + LARG]))
	for i in LARG - 1:  # beira da gola e da barra
		var b := (ALT - 1) * LARG + i
		ix.append_array(PackedInt32Array([i, i + 1, n + i, i + 1, n + i + 1, n + i, b, n + b, b + 1, b + 1, n + b, n + b + 1]))
	for j in ALT - 1:  # beiras do lado
		var a := j * LARG
		var b := a + LARG - 1
		ix.append_array(PackedInt32Array([a, n + a, a + LARG, n + a, n + a + LARG, a + LARG, b, b + LARG, n + b, n + b, b + LARG, n + b + LARG]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = cus
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_malhas[corpo] = m
	return m


## Curva macia (B-spline) por uma fileira de pontos, com o dobro deles: a mesma da saída de capa_viva.glsl.
static func _alisar(l: PackedVector3Array) -> PackedVector3Array:
	var n := l.size()
	var r := PackedVector3Array()
	for o in n * 2 - 1:
		var b := mini(o / 2, n - 2)
		var f := o * 0.5 - b
		var a := l[b - 1] if b > 0 else l[0] * 2.0 - l[1]
		var d := l[b + 2] if b + 2 < n else l[n - 1] * 2.0 - l[n - 2]
		r.append((a * pow(1.0 - f, 3.0) + l[b] * (4.0 - 6.0 * f * f + 3.0 * f * f * f)
				+ l[b + 1] * (1.0 + 3.0 * f + 3.0 * f * f - 3.0 * f * f * f) + d * f * f * f) / 6.0)
	return r


## A gola de cobre com o broche, dura, presa às costas. É a mesma da capa antiga, cortada no Blender.
func gola(costas: Node3D) -> void:
	if not ResourceLoader.exists(PASTA + "capa_gola.glb"):
		return
	var g: Node3D = load(PASTA + "capa_gola.glb").instantiate()
	g.name = "Gola"
	costas.add_child(g)
	var mi := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := mi.get_active_material(0).duplicate() as StandardMaterial3D
	ArteFosca.foscar(m, true)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.75
	m.albedo_color = _cor
	if _brilho > 0.0:
		m.emission_enabled = true
		m.emission = _cor
		m.emission_energy_multiplier = _brilho * 0.35
		m.set_meta("brilho_base", _brilho * 0.35)
	mi.material_override = m


func _pintar() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/capa_viva.gdshader")
	if ResourceLoader.exists(PASTA + "capa_pano_cor.jpg"):
		m.set_shader_parameter("pintura", load(PASTA + "capa_pano_cor.jpg"))
	m.set_shader_parameter("cor", _cor)
	m.set_shader_parameter("brilho", _brilho)
	var a = ArteFosca.atual()
	m.set_shader_parameter("rugosidade", a.rugosidade_personagens)
	m.set_shader_parameter("especular", a.especular_personagens)
	material_override = m


## Prende as cápsulas nos ossos pela pose de descanso. Falso se o esqueleto não for do tipo esperado.
func _medir_corpo(modelo: Node3D, costas: Node3D) -> bool:
	var pre := Equipamento._prefixo_tripo(_sk)
	_costas = _sk.find_bone(pre + "Spine2")
	if _costas < 0:
		return false
	_pecas = costas.transform
	# esqueleto -> modelo em metros (nada entre os dois se mexe)
	var t := Transform3D.IDENTITY
	var n: Node = _sk
	while n != null and n != modelo:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	_sk_local = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * modelo.scale.x), Vector3.ZERO) * t
	var alto := 0.95 if _corpo == "f" else 1.0
	for c in CORPO:
		for p in 2:
			var osso := _sk.find_bone(pre + String(c[p * 2]))
			if osso < 0:
				return false
			var rep := _sk_local * _sk.get_bone_global_rest(osso)
			var ponto: Vector3 = rep.origin + (c[p * 2 + 1] as Vector3) * alto
			_pontas.append([osso, rep.affine_inverse() * ponto, float(c[4 + p]) * alto])
			if p == 0:
				_larguras.append([osso, rep.basis.inverse() * Vector3(float(c[6]) * alto, 0, 0), c[7]])
	for nome in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "Hips"]:
		_joelhos.append(_sk.find_bone(pre + nome))
	return true


# ---------------------------------------------------------------- a cada quadro

func _ligar() -> void:
	_sk.skeleton_updated.connect(_pose_pronta)
	# a armadura (malhas "Pele_*" do kit) engrossa o tronco
	_sk.child_order_changed.connect(_ver_armadura)
	_ver_armadura()
	_criar_na_placa()


func _ver_armadura() -> void:
	_couro = 0.0
	if is_instance_valid(_sk):
		for c in _sk.get_children():
			if String(c.name).begins_with("Pele_"):
				_couro = COURO


func _process(delta: float) -> void:
	if not viva:
		return
	_dt += delta
	_quer = true
	# a pose final só existe depois dos ajustes do esqueleto (skeleton_updated); se ele não avisar (boneco parado), anda
	# do mesmo jeito no fim do quadro
	_fim_do_quadro.call_deferred(2)


func _fim_do_quadro(falta: int) -> void:
	if falta > 0:
		_fim_do_quadro.call_deferred(falta - 1)
	elif _quer:
		_passo()


func _pose_pronta() -> void:
	if _quer:
		_passo()


func _a_vista() -> bool:
	if not is_visible_in_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p := global_position + Vector3(0, 1, 0)
	if cam.projection == Camera3D.PROJECTION_PERSPECTIVE and cam.global_position.distance_to(p) > LONGE:
		return false
	return cam.is_position_in_frustum(p) or cam.is_position_in_frustum(p + Vector3(0, 1.2, 0)) or cam.is_position_in_frustum(p - Vector3(0, 1.2, 0)) \
			or cam.is_position_in_frustum(p + cam.global_basis.x * 1.4) or cam.is_position_in_frustum(p - cam.global_basis.x * 1.4)


func _passo() -> void:
	_quer = false
	var dt := minf(_dt, 0.05)
	_dt = 0.0
	if dt <= 0.0 or not is_inside_tree() or _gpu.is_empty():
		return
	if not _a_vista():
		_comecou = false
		return
	var t := global_transform
	var base := t.basis.orthonormalized()
	var volta := base.transposed()
	var recomeca := not _comecou or t.origin.distance_to(_antes.origin) > PULO
	var peito := _sk_local * _sk.get_bone_global_pose(_costas) * _pecas
	var caps := PackedVector3Array()
	for i in _larguras.size():
		var a: Array = _pontas[i * 2]
		var b: Array = _pontas[i * 2 + 1]
		var pose := _sk.get_bone_global_pose(a[0])
		caps.append(_sk_local * (pose * (a[1] as Vector3)))
		caps.append(_sk_local * (_sk.get_bone_global_pose(b[0]) * (b[1] as Vector3)))
		caps.append(_sk_local.basis * (pose.basis * (_larguras[i][1] as Vector3)))
	# o vão entre as pernas: sem isto a barra entra no meio delas
	var j: Array[Vector3] = []
	for o in _joelhos:
		j.append(_sk_local * _sk.get_bone_global_pose(o).origin)
	caps.append(j[4] + Vector3(0, -0.1, 0))
	caps.append((j[0] + j[1] + (j[2] + j[3]) * 0.6) / 3.2)
	caps.append(Vector3.ZERO)
	if recomeca:
		_antes = t
		_peito_antes = peito
		_caps_antes = caps
		_vel = Vector3.ZERO
		_giro = Vector3.ZERO
	# velocidade e giro do corpo, amaciados
	var quero := (t.origin - _antes.origin) / dt
	var macio: float = 1.0 - exp(-dt / float(jeito["suave"]))
	_vel += ((quero - _vel) * macio).limit_length(ACEL_MAX * dt)
	var q := (volta * _antes.basis.orthonormalized()).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var w := q.get_axis() * q.get_angle() / dt if q.get_angle() > 1e-5 else Vector3.ZERO
	_giro += (w.limit_length(GIRO_MAX) - _giro) * macio
	var n := clampi(ceili(dt / SUBPASSO), 4, 16)
	var h := dt / n
	var vl := volta * _vel
	var inercia: float = jeito["inercia"]
	var g := _giro * float(jeito["inercia_giro"]) * h
	var gira := Basis(g.normalized(), g.length()) if g.length() > 1e-7 else Basis.IDENTITY
	_tempo += dt
	# o mesmo vento das árvores (fosco_corpo.gdshaderinc)
	var sopro := 0.6 + 0.4 * sin(_tempo * 0.35 + t.origin.x * 0.02 + t.origin.z * 0.015)
	var vento := volta * (Vector3(0.8, 0.0, 0.6) * float(jeito["vento"]) * sopro)
	var corre := (vento - vl).length()
	vento -= vl * (1.0 - inercia)  # o vento da corrida vem inteiro, mesmo com a inércia pela metade
	_fase += Vector2(1.4 + 1.5 * corre, 2.1 + 2.4 * corre) * dt
	var d := _dados
	d.clear()
	_mat(d, _peito_antes)
	_mat(d, peito)
	var ds := vl * inercia * h
	d.append_array([gira.x.x, gira.x.y, gira.x.z, 0.0, gira.y.x, gira.y.y, gira.y.z, 0.0, gira.z.x, gira.z.y, gira.z.z, 0.0, ds.x, ds.y, ds.z, h])
	var peso := volta * Vector3(0, -float(jeito["peso"]), 0)
	d.append_array([peso.x, peso.y, peso.z, float(n)])
	d.append_array([vento.x, vento.y, vento.z, 0.2 + float(jeito["turbulencia"]) * corre])
	d.append_array([jeito["arrasto"], jeito["parado"], jeito["alisa"], 1.0 if recomeca else 0.0])
	d.append_array([vl.x * inercia, vl.y * inercia, vl.z * inercia, jeito["junto"]])
	d.append_array([_fase.x, _fase.y, float(caps.size() / 3), 1.0])
	var cima := volta * Vector3.UP
	d.append_array([cima.x, cima.y, cima.z, 0.0])
	d.append_array([0.0, jeito["enviesado"], jeito["dobra"], jeito["atrito"]])
	d.append_array([VEL_MAX, 0.0, GROSSO, 0.0])
	for c in caps.size() / 3:
		var ra := 0.055
		var rb := 0.05
		if c < _larguras.size():
			var mais: float = _couro if _larguras[c][2] else 0.0
			ra = float(_pontas[c * 2][2]) + mais
			rb = float(_pontas[c * 2 + 1][2]) + mais
		for lista in [_caps_antes, caps]:
			var a: Vector3 = lista[c * 3]
			var b: Vector3 = lista[c * 3 + 1]
			var l: Vector3 = lista[c * 3 + 2]
			d.append_array([a.x, a.y, a.z, ra, b.x, b.y, b.z, rb, l.x, l.y, l.z, 0.0])
	d.resize(TAMANHO)
	RenderingServer.call_on_render_thread(_despachar.bind(_gpu, d.to_byte_array()))
	_antes = t
	_peito_antes = peito
	_caps_antes = caps
	_comecou = true


static func _mat(d: PackedFloat32Array, t: Transform3D) -> void:
	d.append_array([t.basis.x.x, t.basis.x.y, t.basis.x.z, 0.0, t.basis.y.x, t.basis.y.y, t.basis.y.z, 0.0,
			t.basis.z.x, t.basis.z.y, t.basis.z.z, 0.0, t.origin.x, t.origin.y, t.origin.z, 1.0])


# ---------------------------------------------------------------- placa de vídeo

func _criar_na_placa() -> void:
	var tp := Texture2DRD.new()
	var tn := Texture2DRD.new()
	var m := material_override as ShaderMaterial
	m.set_shader_parameter("viva", true)
	m.set_shader_parameter("posicoes", tp)
	m.set_shader_parameter("normais", tn)
	_gpu = {"pronta": false, "tp": tp, "tn": tn}
	if not _programa.has("fecha"):
		_programa["fecha"] = true
		get_tree().root.tree_exiting.connect(func(): RenderingServer.call_on_render_thread(_fechar))
	RenderingServer.call_on_render_thread(_montar_na_placa.bind(_gpu, _dados_do_molde()))


## Repouso e molde num buffer só: vec4 repouso[], vec4 plano[] (ver capa_viva.glsl).
func _dados_do_molde() -> PackedByteArray:
	var m := molde()
	var p: Array = m[_corpo]
	var pl: Array = m["plano"]
	var passada := float(m["comprimento"]) / (LINHAS - 1)
	var a := PackedFloat32Array()
	for j in LINHAS:
		var folga: float = FOLGAS[j] if j < FOLGAS.size() else -1.0
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 3
			a.append_array([p[k], p[k + 1], p[k + 2], folga])
	for j in LINHAS:
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 2
			a.append_array([pl[k], pl[k + 1], 0.0 if j == 0 else 1.0, passada * j])
	return a.to_byte_array()


static func _montar_na_placa(g: Dictionary, dados: PackedByteArray) -> void:
	var rd := RenderingServer.get_rendering_device()
	if not _programa.has("pipeline"):
		var sh := rd.shader_create_from_spirv((load("res://scripts/capa_viva.glsl") as RDShaderFile).get_spirv())
		_programa["shader"] = sh
		_programa["pipeline"] = rd.compute_pipeline_create(sh)
	var n := COLUNAS * LINHAS
	g["molde"] = rd.storage_buffer_create(dados.size(), dados)
	var zero := PackedByteArray()
	zero.resize(n * 16 * 3)
	g["estado"] = rd.storage_buffer_create(zero.size(), zero)
	g["quadro"] = rd.storage_buffer_create(TAMANHO * 4)
	for t in [["pos", RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT], ["nor", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT]]:
		var f := RDTextureFormat.new()
		f.format = t[1]
		f.width = LARG
		f.height = ALT
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		g[t[0]] = rd.texture_create(f, RDTextureView.new())
	var us: Array[RDUniform] = []
	for i in 5:
		var u := RDUniform.new()
		u.binding = i
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER if i < 3 else RenderingDevice.UNIFORM_TYPE_IMAGE
		u.add_id(g[["molde", "estado", "quadro", "pos", "nor"][i]])
		us.append(u)
	g["conjunto"] = rd.uniform_set_create(us, _programa["shader"], 0)
	(g["tp"] as Texture2DRD).texture_rd_rid = g["pos"]
	(g["tn"] as Texture2DRD).texture_rd_rid = g["nor"]
	g["pronta"] = true


static func _despachar(g: Dictionary, dados: PackedByteArray) -> void:
	if not g.get("pronta", false):
		return
	var rd := RenderingServer.get_rendering_device()
	rd.buffer_update(g["quadro"], 0, dados.size(), dados)
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, _programa["pipeline"])
	rd.compute_list_bind_uniform_set(cl, g["conjunto"], 0)
	rd.compute_list_dispatch(cl, 1, 1, 1)
	rd.compute_list_end()


static func _soltar(g: Dictionary) -> void:
	if not g.get("pronta", false):
		return
	g["pronta"] = false
	(g["tp"] as Texture2DRD).texture_rd_rid = RID()
	(g["tn"] as Texture2DRD).texture_rd_rid = RID()
	var rd := RenderingServer.get_rendering_device()
	if rd.uniform_set_is_valid(g["conjunto"]):
		rd.free_rid(g["conjunto"])
	for k in ["molde", "estado", "quadro", "pos", "nor"]:
		rd.free_rid(g[k])


## Ao fechar o jogo.
static func _fechar() -> void:
	if _programa.has("pipeline"):
		RenderingServer.get_rendering_device().free_rid(_programa["shader"])  # leva junto o pipeline e os conjuntos
	_programa = {}


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE and not _gpu.is_empty():
		RenderingServer.call_on_render_thread(_soltar.bind(_gpu))
