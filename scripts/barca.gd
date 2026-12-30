## A barca: o casco, a prancha que levanta, o piso em que se anda, o barqueiro com a vara e o rastro na água. Serve à travessia
## (travessia.gd, uma em cada braço de mar) e à caravana do Tobias (caravana.gd). Aqui não há regra nenhuma: quem manda na
## barca é o dono dela, que muda a posição e chama `passo`.
## Medidas no espaço da barca, em metros: proa em -Z, y = 0 na linha d'água (as peças saem assim de tools/barca_do_tripo.py).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const PoseOficio = preload("res://scripts/pose_oficio.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const Lanternas = preload("res://scripts/lanternas.gd")

const CONVES_Y := 0.408
const SOLEIRA := Vector3(0.108, 0.81, 5.025)  # a dobradiça da prancha
const PRANCHA_COMP := 2.64
## Onde o meio do corpo de quem está a bordo pode ficar (x, z): o convés, dentro da amurada, e a passagem da popa.
const CONVES := Rect2(-1.2, -2.9, 2.75, 7.2)
const PASSAGEM := Rect2(-0.6, 4.1, 1.42, 3.9)
## O casco inteiro visto de cima (meia largura, até a proa, até a popa).
const CASCO := Vector3(2.7, -7.5, 5.7)
const BARQUEIRO := Vector3(1.4, 0.72, -4.25)
const BARQUEIRO_ALTURA := 1.8
## Segundos para a prancha levantar ou descer, e o ângulo dela de pé.
const PRANCHA_DUR := 0.9
const PRANCHA_PE := 1.25
## O lampião da proa: o meio da base e a chama. O da popa é uma cópia dele, em cima do mourão ao lado da prancha.
const LAMPIAO := Vector3(-0.47, 2.52, -6.77)
const CHAMA := Vector3(-0.47, 2.95, -6.75)
const LAMPIAO_POPA := Vector3(-1.66, 2.58, 5.4)
const LAMPIAO_POPA_TAM := 0.8

var main
var quebrada := false
## 1 = prancha deitada no cais, 0 = levantada.
var prancha := 0.0
var quer_prancha := false
## O barqueiro empurra a barca com a vara.
var remando := false
var _t := randf() * 20.0
var _inteira: Node3D
var _furada: Node3D
var _prancha: Node3D
var _piso: StaticBody3D
var _ponte: CollisionShape3D
var _gente: Node3D
var _pose
var _batidas := 0
var _antes := Vector3.INF
var _rastro := 0.0
var _veu: CPUParticles3D


static func criar(dono, com_piso := true) -> Node3D:
	var b: Node3D = (load("res://scripts/barca.gd") as GDScript).new()
	b.main = dono
	b.set_meta("relevo", true)
	b.add_to_group("barcas")
	dono.add_child(b)
	b._montar(com_piso)
	return b


func _montar(com_piso: bool) -> void:
	_inteira = Node3D.new()
	add_child(_inteira)
	_peca(_inteira, "trv_barca")
	_prancha = Node3D.new()
	_prancha.position = SOLEIRA
	_inteira.add_child(_prancha)
	_peca(_prancha, "trv_barca_prancha")
	_furada = Node3D.new()
	_furada.visible = false
	add_child(_furada)
	Modelos.tingir(_peca(_furada, "trv_barca_quebrada"), Color(0.72, 0.7, 0.68))
	# encalhada: meio de lado, com a popa afundada
	_furada.rotation = Vector3(0.05, 0.0, 0.13)
	_furada.position.y = -0.18
	# a chama do lampião da proa
	Fx.fogo(_inteira, CHAMA, 0.18)
	_lampiao_da_popa()
	# a luz delas, só à noite (lanternas.gd)
	Lanternas.marcar(_inteira, CHAMA)
	Lanternas.marcar(_inteira, LAMPIAO_POPA + (CHAMA - LAMPIAO) * LAMPIAO_POPA_TAM)
	_barqueiro()
	if com_piso:
		_montar_piso()
	_mover_prancha()


## A peça já vem em metros e no lugar: fica onde o arquivo diz, sem o ajuste de tamanho de Tripo.objeto.
func _peca(pai: Node3D, arquivo: String) -> Node3D:
	var n := Tripo.objeto(pai, arquivo, Vector3(0, 0, 1))
	n.transform = Transform3D.IDENTITY
	return n


static var _lampiao: ArrayMesh


## Recorta o lampião da proa do casco (um arquivo só) e põe uma cópia dele na popa.
func _lampiao_da_popa() -> void:
	var casco := Modelos.malha(_inteira.get_child(0))
	if casco == null:
		return
	if _lampiao == null:
		var d := casco.mesh.surface_get_arrays(0)
		var pts: PackedVector3Array = d[Mesh.ARRAY_VERTEX]
		var era: PackedInt32Array = d[Mesh.ARRAY_INDEX]
		var fica := PackedInt32Array()
		for i in range(0, era.size(), 3):
			var dentro := true
			for k in 3:
				var v := pts[era[i + k]]
				dentro = dentro and v.y > LAMPIAO.y and absf(v.x - LAMPIAO.x) < 0.65 and absf(v.z - LAMPIAO.z) < 0.65
			if dentro:
				fica.append_array(era.slice(i, i + 3))
		d[Mesh.ARRAY_INDEX] = fica
		_lampiao = ArrayMesh.new()
		_lampiao.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	var mi := MeshInstance3D.new()
	mi.name = "LampiaoDaPopa"
	mi.mesh = _lampiao
	mi.material_override = casco.get_active_material(0)
	mi.scale = Vector3.ONE * LAMPIAO_POPA_TAM
	mi.position = LAMPIAO_POPA - LAMPIAO * LAMPIAO_POPA_TAM
	_inteira.add_child(mi)
	Fx.fogo(_inteira, LAMPIAO_POPA + (CHAMA - LAMPIAO) * LAMPIAO_POPA_TAM, 0.15)


func _barqueiro() -> void:
	_gente = Node3D.new()
	_gente.position = BARQUEIRO
	_inteira.add_child(_gente)
	var modelo := Tripo.personagem(_gente, "npc_barqueiro", BARQUEIRO_ALTURA)
	_pose = PoseOficio.criar(modelo, _gente, BARQUEIRO_ALTURA)


## O chão de verdade: o convés, a rampa até a soleira e a prancha deitada. Quem segura as pessoas dos lados é a travessia.
func _montar_piso() -> void:
	_piso = StaticBody3D.new()
	_piso.collision_layer = 1
	_piso.collision_mask = 0
	add_child(_piso)
	_caixa(Vector3(0.17, CONVES_Y, -3.9), Vector3(0.17, CONVES_Y, 4.35), 3.9)
	_caixa(Vector3(SOLEIRA.x, CONVES_Y, 4.05), Vector3(SOLEIRA.x, SOLEIRA.y, 4.95), 2.3)
	_ponte = _caixa(Vector3(SOLEIRA.x, SOLEIRA.y, 4.9), Vector3(SOLEIRA.x, SOLEIRA.y - 0.01, SOLEIRA.z + PRANCHA_COMP), 2.0)


## Laje cujo tampo vai de `a` até `b`.
func _caixa(a: Vector3, b: Vector3, larga: float) -> CollisionShape3D:
	var forma := BoxShape3D.new()
	var d := b - a
	forma.size = Vector3(larga, 0.3, d.length())
	var cs := CollisionShape3D.new()
	cs.shape = forma
	_piso.add_child(cs)
	cs.basis = Basis.looking_at(-d.normalized())
	cs.position = (a + b) * 0.5 - cs.basis.y * 0.15
	return cs


## Altura (no espaço da barca) de onde se pisa em `l`, ou -INF fora dela.
func piso(l: Vector3) -> float:
	if absf(l.x - 0.17) < 2.0 and l.z > -4.0 and l.z <= 4.05:
		return CONVES_Y
	if absf(l.x - SOLEIRA.x) < 1.1 and l.z > 4.05 and l.z < SOLEIRA.z + PRANCHA_COMP * prancha:
		return lerpf(CONVES_Y, SOLEIRA.y, clampf((l.z - 4.05) / 0.9, 0.0, 1.0))
	return -INF


func pronta() -> bool:
	return prancha > 0.92


## Leva o bicho do mar `b` até `alvo` contornando os `obstaculos` (travessia.obstaculos_no_mar): ele encosta na borda e
## escorrega por fora até o caminho dele ficar livre. `corpo`: metros do meio à ponta do bicho; `vel`: a do nado (m/s).
## Guarda em b["onde"] o lugar enquanto ele está desviado.
static func contornar(b: Dictionary, alvo: Vector3, obstaculos: Array, corpo: float, vel: float, delta: float) -> Vector3:
	if obstaculos.is_empty() and not b.has("onde"):
		return alvo
	var onde: Vector3 = b.get("onde", alvo)
	var antes := onde
	var falta := alvo - onde
	onde += falta.limit_length((vel * 2.0 + 1.0 + falta.length()) * delta)
	for volta in 2:  # sair de um pode ser entrar no outro
		for o in obstaculos:
			var t: Transform3D = o[0]
			var meio: Vector2 = o[1] + Vector2.ONE * corpo
			var l := t.affine_inverse() * onde
			var u := Vector2(l.x / meio.x, (l.z - o[2]) / meio.y)
			var k := u.length()
			if k >= 1.0:
				continue
			u = Vector2(1, 0) if k < 0.01 else u / k
			var fora := t * Vector3(u.x * meio.x, l.y, u.y * meio.y + o[2])
			onde = Vector3(fora.x, onde.y, fora.z)
	if b.has("onde"):  # apertado entre a barca e o cais, troca de lado nadando, sem pular
		onde = antes + (onde - antes).limit_length(maxf(vel * 2.0, 20.0) * delta)
	if obstaculos.is_empty() and onde.distance_squared_to(alvo) < 0.01:
		b.erase("onde")
		return alvo
	b["onde"] = onde
	return onde


func mostrar(inteira: bool) -> void:
	quebrada = not inteira
	_inteira.visible = inteira
	_furada.visible = not inteira


func passo(delta: float) -> void:
	_t += delta
	var quer := 1.0 if quer_prancha and not quebrada else 0.0
	if prancha != quer:
		var era := prancha
		prancha = move_toward(prancha, quer, delta / PRANCHA_DUR)
		_mover_prancha()
		if prancha == 1.0 and era < 1.0:
			Fx.play_em("madeira_2", _prancha.global_position, -9.0, 0.05, 0.8)
	if not is_visible_in_tree():
		_antes = Vector3.INF
		return
	# balanço: o convés vai junto, porque o piso é filho dela
	_inteira.rotation = Vector3(sin(_t * 0.9) * 0.008, 0.0, sin(_t * 1.25) * 0.014)
	if quebrada or _pose == null:
		return
	_pose.fazer("remar" if remando else "")
	_pose.passar(delta)
	# parado, olha para quem está no convés; no caminho, para a frente
	_gente.rotation.y = lerp_angle(_gente.rotation.y, 0.0 if remando else PI, 1.0 - exp(-delta * 4.0))
	if _pose.batidas != _batidas:
		_batidas = _pose.batidas
		if remando:
			var p := to_global(BARQUEIRO + Vector3(1.9, 0, -1.3))
			p.y = RelevoScript.MAR_NIVEL
			Agua.respingo(main, p, 0.55)
			Fx.play_perto("agua", p, -14.0, 0.12, 1.1)
	_na_agua(delta)


## A espuma da proa e os anéis que ficam para trás.
func _na_agua(delta: float) -> void:
	var p := global_position
	var v := (p - _antes) / maxf(delta, 0.001) if _antes != Vector3.INF else Vector3.ZERO
	_antes = p
	v.y = 0.0
	var anda := v.length()
	if anda < 0.6 or anda > 30.0:
		return
	_rastro -= delta * anda
	if _rastro > 0.0:
		return
	_rastro = 2.2
	var frente := -global_basis.z
	# de ré, quem corta a água é a popa
	var ponta := CASCO.y + 0.9 if v.dot(frente) >= 0.0 else CASCO.z
	for q in [-1.0, 1.0]:
		var o := to_global(Vector3(q * (0.9 if ponta < 0.0 else 2.2), 0, ponta))
		o.y = RelevoScript.MAR_NIVEL
		Agua.passo(main, o)
	var tras := to_global(Vector3(randf_range(-1.6, 1.6), 0, -ponta * 0.8))
	tras.y = RelevoScript.MAR_NIVEL
	Agua.aneis(main, tras, 1.5 + minf(anda, 6.0) * 0.18, 1)


func _mover_prancha() -> void:
	var k := smoothstep(0.0, 1.0, prancha)
	_prancha.rotation.x = -PRANCHA_PE * (1.0 - k)
	if _ponte != null:
		_ponte.disabled = prancha < 0.6


## A névoa que fecha em volta da barca no meio do caminho (visual).
func enevoar(sim: bool) -> void:
	if sim and _veu == null:
		_veu = C.emissor(self, "fumaca", false, 8.0, C.n(46), 6.0)
		# rolos macios e deitados sobre a água: de pé, ela os cortava em linha reta
		var malha: QuadMesh = _veu.mesh.duplicate()
		var mat: BaseMaterial3D = malha.material.duplicate()
		mat.proximity_fade_enabled = true
		mat.proximity_fade_distance = 2.2
		mat.render_priority = 1
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		malha.orientation = PlaneMesh.FACE_Y
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		mat.albedo_texture = tex
		malha.material = mat
		_veu.mesh = malha
		_veu.preprocess = 1.5
		_veu.one_shot = false
		_veu.explosiveness = 0.0
		_veu.color_ramp = C.rampa(0.75, true)
		_veu.position = Vector3(0, 1.7, 0)
		_veu.local_coords = false
		_veu.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		_veu.emission_ring_axis = Vector3.UP
		_veu.emission_ring_radius = 14.0
		_veu.emission_ring_inner_radius = 6.0
		_veu.emission_ring_height = 1.2
		_veu.direction = Vector3(1, 0.1, 0.3)
		_veu.spread = 40.0
		_veu.gravity = Vector3.ZERO
		_veu.initial_velocity_min = 0.3
		_veu.initial_velocity_max = 0.9
		_veu.color = Color(0.8, 0.85, 0.88, 0.75)
	if _veu != null:
		_veu.emitting = sim


## Onde o barqueiro está, para falar com ele.
func lugar_do_barqueiro() -> Vector3:
	return to_global(BARQUEIRO)
