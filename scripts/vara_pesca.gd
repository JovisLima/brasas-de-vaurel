## Vara, linha, boia e peixe de quem pesca, no jogador local e nos do coop (quem manda é a camada_acoes.gd).
## A vara enverga com o puxão da linha e com o próprio balanço; a linha sai no meio do arremesso, a boia voa em arco e
## sempre cai em `alvo`, que o pesca.gd escolhe dentro da água. Só visual: a hora de fisgar é do pesca.gd.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const SOLTA := 0.5
const VOO := 0.55
const ARCO := 0.45
const VOLTA := 0.45
## Peixe na linha: sai da água neste segundo do puxão e chega à mão neste.
const PEIXE_SAI := 0.2
const PEIXE_CHEGA := 0.76
const COMPRIDA := 2.1
const ATRAS := 0.24
const PARTES := 8
const LADOS := 6
const PENDE := 0.5
const MADEIRA := Color(0.42, 0.27, 0.15)
const LINHA := Color(0.93, 0.93, 0.88)

var corpo
var cabo: Node3D  # +Y corre pela vara, da mão para a ponta
var alvo := Vector3.ZERO
var boia: Node3D
var ponta := Vector3.ZERO
var no_ar := false
var _peixe: Node3D
var _peixe_nome := ""
var _malha: ImmediateMesh
var _mi: MeshInstance3D
var _mat_vara: StandardMaterial3D
var _mat_linha: StandardMaterial3D
var _modo := ""
var _t := 0.0  # desde que o gesto mudou
var _voo := 0.0  # desde o começo do arremesso
var _de := Vector3.ZERO
var _solta_em := Vector3.ZERO
var _vel := Vector3.ZERO  # da boia pendurada
var _enverga := Vector3.ZERO
var _env_vel := Vector3.ZERO
var _folga := 0.0
var _ponta_ant := Vector3.INF
var _na_agua := false


func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	boia = Node3D.new()
	add_child(boia)
	Util.mesh(boia, Util.sphere(0.075), Color(0.95, 0.27, 0.16), Vector3.ZERO, 0.35)
	Util.mesh(boia, Util.cyl(0.055, 0.07, 0.05, 12), Color(0.95, 0.93, 0.86), Vector3(0, 0.055, 0))
	Util.mesh(boia, Util.cyl(0.012, 0.012, 0.13, 6), Color(0.3, 0.2, 0.12), Vector3(0, 0.12, 0))
	_mat_vara = StandardMaterial3D.new()
	_mat_vara.albedo_color = MADEIRA
	_mat_vara.roughness = 0.8
	_mat_linha = StandardMaterial3D.new()
	_mat_linha.albedo_color = LINHA
	_mat_linha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat_linha.cull_mode = BaseMaterial3D.CULL_DISABLED
	_malha = ImmediateMesh.new()
	_mi = MeshInstance3D.new()
	_mi.mesh = _malha
	add_child(_mi)
	if cabo != null:
		Util.mesh(cabo, Util.cyl(0.035, 0.035, 0.06, 12), Color(0.55, 0.4, 0.22), Vector3(0.05, 0.1, 0)).rotation.x = PI / 2.0
	visible = false
	if corpo != null:
		# depois da pose do quadro: a linha sai da ponta de agora, não da do quadro anterior
		corpo._sk.skeleton_updated.connect(_quadro)


## O gesto de quem pesca (nome em CamadaAcoes.ACOES) ou "" para guardar tudo.
func modo(nome: String) -> void:
	var antes := _modo
	_modo = nome
	_t = 0.0
	visible = nome != ""
	if boia == null or nome == "":
		no_ar = false
		_ponta_ant = Vector3.INF
		return
	_de = boia.global_position
	match nome:
		"pesca_lanca":
			_na_agua = false
			no_ar = false
			_voo = 0.0
			boia.visible = true
			_ponta_ant = Vector3.INF
			_por_peixe("")
		"pesca_espera", "pesca_fisgou":
			# já começou esperando (entrou na partida no meio da pescaria)
			if antes not in ["pesca_lanca", "pesca_espera"]:
				_na_agua = true
				_voo = SOLTA + VOO
				boia.visible = true
				boia.global_position = alvo
				_por_peixe("")
		"pesca_puxa":
			_por_peixe("bic_sardela")
		"pesca_enguia":
			_por_peixe("bic_enguia")


func _por_peixe(nome: String) -> void:
	if nome != _peixe_nome:
		if _peixe != null:
			_peixe.queue_free()
			_peixe = null
		_peixe_nome = nome
		if nome != "":
			_peixe = Node3D.new()
			add_child(_peixe)
			# no arquivo a cabeça fica em -X: aqui ela vai para cima, presa pela boca
			var giro := Node3D.new()
			giro.rotation.z = -PI / 2.0
			_peixe.add_child(giro)
			Tripo.objeto(giro, nome, Vector3(0.46 if nome == "bic_sardela" else 0.55, 0, 0))
	if _peixe != null:
		_peixe.visible = false


func _quadro() -> void:
	if not visible or _modo == "" or not is_inside_tree():
		return
	var dt := get_process_delta_time()
	_t += dt
	_voo += dt
	var x := cabo.global_transform.orthonormalized()
	var eixo := x.basis.y
	var reta := x.origin + eixo * COMPRIDA
	var v := (reta - _ponta_ant) / maxf(dt, 0.001) if _ponta_ant != Vector3.INF else Vector3.ZERO
	if _ponta_ant == Vector3.INF:
		boia.global_position = reta - Vector3(0, PENDE, 0) if _modo == "pesca_lanca" else boia.global_position
		_enverga = Vector3.ZERO
		_vel = Vector3.ZERO
		ponta = reta
	_ponta_ant = reta
	var puxa := _mover_boia(dt)
	# vara: mola puxada pela linha e atrasada em relação à mão
	var quer := (boia.global_position - reta).normalized() * puxa - v.limit_length(16.0) * 0.022
	quer -= eixo * quer.dot(eixo)
	for i in 2:
		_env_vel += ((quer - _enverga) * 260.0 - _env_vel * 17.0) * dt * 0.5
		_enverga += _env_vel * dt * 0.5
	_enverga = _enverga.limit_length(0.85)
	_desenhar(x.origin, eixo)


## Leva a boia (e o peixe) para onde o momento pede. Devolve o quanto a linha puxa a ponta da vara (m).
func _mover_boia(dt: float) -> float:
	var quer_folga := 0.0
	var puxa := 0.03
	var lancando := _modo in ["pesca_lanca", "pesca_espera", "pesca_fisgou"] and not _na_agua
	if lancando and _voo < SOLTA:
		_pendurar(dt)
	elif lancando:
		if not no_ar:
			no_ar = true
			_solta_em = boia.global_position
			if corpo == null or corpo.dono == null or corpo.dono.get("remoto") != true:
				Fx.play("golpe", -8.0)
		var u := clampf((_voo - SOLTA) / VOO, 0.0, 1.0)
		boia.global_position = _solta_em.lerp(alvo, u) + Vector3(0, ARCO * 4.0 * u * (1.0 - u), 0)
		quer_folga = 0.5
		if u >= 1.0:
			no_ar = false
			_na_agua = true
			_respingo(0.35)
	elif _modo == "pesca_espera":
		boia.global_position = alvo + Vector3(0, sin(_voo * 3.3) * 0.03 + 0.05 * exp(-(_voo - SOLTA - VOO) * 3.0) * sin(_voo * 14.0), 0)
		quer_folga = 0.34
	elif _modo == "pesca_fisgou":
		# o peixe leva a boia para baixo e de um lado para o outro
		boia.global_position = alvo + Vector3(sin(_t * 9.0) * 0.16, -0.1 + sin(_t * 25.0) * 0.05, cos(_t * 7.0) * 0.16)
		puxa = 0.55 + 0.08 * sin(_t * 31.0)
	elif _modo in ["pesca_puxa", "pesca_enguia"]:
		puxa = _trazer_peixe(dt)
	elif _modo == "pesca_recolhe":
		var u := smoothstep(0.0, VOLTA, _t)
		boia.global_position = _de.lerp(ponta - Vector3(0, PENDE, 0), u) + Vector3(0, 0.5 * sin(PI * u), 0)
		puxa = 0.12 * (1.0 - u)
	_folga = lerpf(_folga, quer_folga, clampf(dt * 7.0, 0.0, 1.0))
	return puxa


## Boia pendurada na ponta: balança com o movimento da vara.
func _pendurar(dt: float) -> void:
	var p := boia.global_position
	_vel += Vector3(0, -9.8, 0) * dt
	_vel *= exp(-2.5 * dt)
	var novo := p + _vel * dt
	var de_ponta := novo - ponta
	if de_ponta.length() > PENDE:
		novo = ponta + de_ponta.normalized() * PENDE
	_vel = ((novo - p) / maxf(dt, 0.001)).limit_length(14.0)
	boia.global_position = novo


func _trazer_peixe(dt: float) -> float:
	var mao: Vector3 = ponta - Vector3(0, PENDE, 0)
	if corpo != null:
		var m: Node3D = corpo.modelo
		var b: Basis = corpo._base("LeftHand")
		mao = m.global_position + m.global_basis.orthonormalized() * (corpo._pos("LeftHand") + b * corpo._palma_esq)
	if _t < PEIXE_SAI:
		return 0.6
	if not _peixe.visible:
		_peixe.visible = true
		_respingo(1.0)
		Agua.pinga(_peixe, PEIXE_CHEGA - PEIXE_SAI)
		_na_agua = false
	var u := clampf((_t - PEIXE_SAI) / (PEIXE_CHEGA - PEIXE_SAI), 0.0, 1.0)
	var p := _de.lerp(mao, u) + Vector3(0, 1.1 * 4.0 * u * (1.0 - u), 0)
	# sacode no ar e, cada vez menos, na mão
	var sacode := sin(_t * 34.0) * (0.5 if u < 1.0 else 0.35 * exp(-(_t - PEIXE_CHEGA) * 2.5))
	# de cabeça para cima, pela boca
	_peixe.global_transform = Transform3D(Basis(Vector3.UP, _rumo()) * Basis(Vector3.BACK, sacode), p)
	_peixe.global_position -= _peixe.global_basis.y * 0.2
	if u < 1.0:
		boia.global_position = p + Vector3(0, 0.14, 0)
		return 0.25 * (1.0 - u)
	boia.visible = _t < PEIXE_CHEGA + 0.02
	return 0.0


func _rumo() -> float:
	return (corpo.modelo as Node3D).global_rotation.y if corpo != null else 0.0


func _respingo(forca: float) -> void:
	var p := Vector3(boia.global_position.x, alvo.y, boia.global_position.z)
	Agua.respingo(Fx.world, p, forca)
	if corpo == null or corpo.dono == null or corpo.dono.get("remoto") != true:
		Fx.play("passo_agua", 0.0, 0.2)


func _desenhar(o: Vector3, eixo: Vector3) -> void:
	_malha.clear_surfaces()
	# espinha da vara: reta na mão e cada vez mais curva para a ponta
	var pts: PackedVector3Array = []
	for i in PARTES + 1:
		var s := float(i) / PARTES
		pts.append(o + eixo * (lerpf(-ATRAS, COMPRIDA, s) - _enverga.length_squared() * 0.35 * s * s * s) + _enverga * s * s * s)
	ponta = pts[PARTES]
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _mat_vara)
	var lado := eixo.cross(Vector3.UP if absf(eixo.y) < 0.95 else Vector3.RIGHT).normalized()
	var outro := lado.cross(eixo).normalized()
	for i in PARTES:
		var r0 := lerpf(0.021, 0.005, float(i) / PARTES)
		var r1 := lerpf(0.021, 0.005, float(i + 1) / PARTES)
		for k in LADOS:
			var n0 := lado * cos(TAU * k / LADOS) + outro * sin(TAU * k / LADOS)
			var n1 := lado * cos(TAU * (k + 1) / LADOS) + outro * sin(TAU * (k + 1) / LADOS)
			for q in [[n0, pts[i], r0], [n1, pts[i + 1], r1], [n1, pts[i], r0], [n0, pts[i], r0], [n0, pts[i + 1], r1], [n1, pts[i + 1], r1]]:
				_malha.surface_set_normal(q[0])
				_malha.surface_add_vertex((q[1] as Vector3) + (q[0] as Vector3) * float(q[2]))
	_malha.surface_end()
	if not boia.visible:
		return
	# linha: fita fina virada para a câmera, com a barriga da folga; sobre a água ela boia
	var cam := get_viewport().get_camera_3d()
	var de := cam.global_position if cam != null else ponta + Vector3(0, 5, 5)
	var fim := boia.global_position + Vector3(0, 0.17, 0)
	var dir := (fim - ponta).normalized()
	var fino := clampf(de.distance_to(ponta) * 0.0011, 0.004, 0.02)
	var fita := dir.cross((de - ponta).normalized()).normalized() * fino
	var n := 14
	_malha.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _mat_linha)
	for i in n + 1:
		var u := float(i) / n
		var p := ponta.lerp(fim, u) - Vector3(0, _folga * 4.0 * u * (1.0 - u), 0)
		if _na_agua:
			p.y = maxf(p.y, minf(alvo.y, fim.y) + 0.01)
		_malha.surface_add_vertex(p - fita)
		_malha.surface_add_vertex(p + fita)
	_malha.surface_end()
