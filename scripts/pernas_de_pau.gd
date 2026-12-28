## O Tobias anda mesmo nas pernas de pau: cada uma pisa, fica presa no chão enquanto ele passa por cima dela e
## levanta para o passo seguinte; o quadril sobe e desce com a passada e os joelhos dobram para acompanhar (IK de
## pose_oficio.gd). Parado, ele se equilibra de leve. Só visual: tudo sai da velocidade real do nó.
extends "res://scripts/pose_oficio.gd"

const ModelosNo = preload("res://scripts/modelos.gd")
const ALTO := 2.2  # tamanho das pernas de pau
const ESTRIBO := 0.79 * ALTO  # altura da tábua onde vai o pé
const ABRE := 0.155 * ALTO  # distância da vara ao meio do corpo
const DENTRO := 0.085 * ALTO  # da vara até o meio da tábua, para dentro
const CICLO := 1.7  # metros andados a cada dois passos
const CICLO_A_PE := 1.25
const APOIO := 0.6  # parte do ciclo com a vara no chão
const LEVANTA := 0.26

## Desceu delas (1): anda com os próprios pés e leva as varas no ombro. Entre 0 e 1, descendo.
var desce := 0.0
var corpo: Node3D
var _varas := {}
var _fase := 0.0
var _anda := 0.0
var _antes := Vector3.INF
var _vel := 0.0
var _altura_quadril := 0.0


## Monta as duas varas em `visual` e prende o passo no `modelo` (o corpo do Tobias).
static func montar(visual: Node3D, modelo: Node3D, alt: float) -> SkeletonModifier3D:
	var sk := Tripo._esqueleto(modelo)
	if sk == null:
		return null
	var p: SkeletonModifier3D = load("res://scripts/pernas_de_pau.gd").new()
	p.name = "PernasDePau"
	p.quem = visual
	p.altura = alt
	p.corpo = modelo
	var cena: Node = load("res://assets/modelos/tripo/npc_tobias_pernas.glb").instantiate()
	for par in [["Left", "PernaE"], ["Right", "PernaD"]]:
		var mi := cena.find_child(par[1], true, false) as MeshInstance3D
		var vara := Node3D.new()
		vara.name = par[1]
		visual.add_child(vara)
		var m := MeshInstance3D.new()
		m.mesh = mi.mesh
		var base := mi.get_active_material(0) as StandardMaterial3D
		if base != null:
			var mat := base.duplicate() as StandardMaterial3D
			Tripo.ArteFosca.foscar(mat, true)
			m.material_override = mat
		# o arquivo olha para +Z; o NPC, para -Z
		m.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * ALTO), Vector3.ZERO)
		vara.add_child(m)
		p._varas[par[0]] = vara
	cena.free()
	sk.add_child(p)
	p._modelo = modelo
	p._fecha = MaoFechada.prender(sk)
	return p


func _process(delta: float) -> void:
	if quem == null or not quem.is_inside_tree() or delta <= 0.0:
		return
	t += delta
	var pos := quem.global_position
	var alvo := 0.0
	if _antes != Vector3.INF:
		var d := Vector2(pos.x - _antes.x, pos.z - _antes.z).length()
		if d < 1.0:
			alvo = d / delta
			_fase = fposmod(_fase + d / lerpf(CICLO, CICLO_A_PE, desce), 1.0)
	_antes = pos
	_vel = lerpf(_vel, alvo, 1.0 - exp(-delta * 8.0))
	_anda = move_toward(_anda, 1.0 if _vel > 0.15 else 0.0, delta * 2.6)
	# os braços balançam no mesmo passo: a vara esquerda pisa na fase 0, como no clipe
	var ap := corpo.get_node_or_null("Anim") as AnimationPlayer
	if ap == null:
		return
	if _anda > 0.05:
		ModelosNo.tocar(corpo, "walk", 0.3)
		if ap.current_animation == "walk":
			ap.seek(_fase * ap.current_animation_length)
	elif ap.current_animation == "walk":
		ModelosNo.tocar(corpo, "idle", 0.4)


## Ponta da vara no ciclo: [quanto está à frente (-1 a 1), quanto está levantada (0 a 1)].
static func _ponta(f: float) -> Vector2:
	if f < APOIO:
		return Vector2(1.0 - 2.0 * f / APOIO, 0.0)
	var u := (f - APOIO) / (1.0 - APOIO)
	return Vector2(-1.0 + 2.0 * smoothstep(0.0, 1.0, u), sin(u * PI))


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or quem == null or not quem.is_inside_tree():
		return
	if not _ok:
		if not _preparar(sk):
			return
		_ok = true
	_a = quem.global_transform.affine_inverse() * sk.global_transform
	if _fecha != null:
		_fecha.oficio = [1.0, 1.0] if desce >= 1.0 else []
	if desce >= 1.0:
		_altura_quadril = 0.0
		corpo.position = Vector3.ZERO
		for l in ["Left", "Right"]:
			(_varas[l] as Node3D).transform = _no_ombro(-_lado if l == "Left" else _lado)
			_mao_na_vara(sk, l, -_lado if l == "Left" else _lado)
		return
	var tornozelo: float = _rp["LeftFoot"].y - corpo.position.y
	var perna: float = (_rp["LeftLeg"] - _rp["LeftUpLeg"]).length() + (_rp["LeftFoot"] - _rp["LeftLeg"]).length()
	var raiz_y: float = _rp["LeftUpLeg"].y - corpo.position.y
	var meio := CICLO * APOIO * 0.5
	# o quadril fica o mais alto que a perna de apoio deixa
	var pontas := {}
	var teto := INF
	for l in ["Left", "Right"]:
		var s := -_lado if l == "Left" else _lado
		var q := _ponta(fposmod(_fase + (0.0 if l == "Left" else 0.5), 1.0))
		var ponta := Vector3(s * ABRE, q.y * LEVANTA * _anda, -q.x * meio * _anda)
		pontas[l] = [ponta, s]
		var braco := ESTRIBO + tornozelo + perna * 0.985
		teto = minf(teto, ponta.y + sqrt(maxf(braco * braco - ponta.z * ponta.z, 0.1)))
	var balanco := Vector3(sin(t * 0.9) * 0.035, 0, sin(t * 0.63 + 1.0) * 0.025) * (1.0 - _anda)
	balanco.x += sin(_fase * TAU) * -_lado * 0.06 * _anda
	var novo_y := teto - raiz_y
	_altura_quadril = novo_y if _altura_quadril == 0.0 else lerpf(_altura_quadril, novo_y, 0.35)
	# o corpo inteiro sobe para cima das varas; o quadril da animação continua valendo por cima disso
	var k := smoothstep(0.0, 1.0, desce)
	corpo.position.y = _altura_quadril * (1.0 - k)
	corpo.position.x = balanco.x
	corpo.position.z = balanco.z
	_a = quem.global_transform.affine_inverse() * sk.global_transform
	for l in ["Left", "Right"]:
		var ponta: Vector3 = pontas[l][0]
		var s: float = pontas[l][1]
		var raiz := _pos(sk, l + "UpLeg")
		# a vara aponta para o quadril: é uma extensão da perna
		var eixo := Vector3(raiz.x + s * (DENTRO * 0.6), raiz.y, raiz.z) - ponta
		eixo.x = clampf(eixo.x, -0.35, 0.35)
		eixo = eixo.normalized()
		var x := eixo.cross(Vector3.BACK).normalized()
		var b := Basis(x, eixo, x.cross(eixo))
		(_varas[l] as Node3D).transform = Transform3D(b, ponta).interpolate_with(_no_ombro(s), k)
		if k > 0.25:
			continue  # já pulou para o chão: as pernas são as da animação
		var pe := ponta + b * Vector3(-s * DENTRO, ESTRIBO + tornozelo, 0.03)
		var frente := Vector3(0.1 * s, 0, -1)
		var coxa: float = (_rp[l + "Leg"] - _rp[l + "UpLeg"]).length()
		var canela: float = (_rp[l + "Foot"] - _rp[l + "Leg"]).length()
		var j := _ik(raiz, pe, coxa, canela, frente)
		_por_membro(sk, [l + "UpLeg", l + "Leg", l + "Foot"], raiz, j, frente, Vector3.FORWARD)
		_por(sk, l + "Foot", b * _rb[l + "Foot"])
		_por(sk, l + "ToeBase", b * _rb[l + "ToeBase"])


## A vara deitada no ombro do lado `s`, com a ponta para trás e para cima.
func _no_ombro(s: float) -> Transform3D:
	var eixo := Vector3(s * 0.08, 0.42, 0.9).normalized()
	var x := (Vector3.RIGHT - eixo * eixo.x).normalized()
	return Transform3D(Basis(x, eixo, x.cross(eixo)), Vector3(s * 0.13 * altura, 0.83 * altura, 0) - eixo * ALTO * 0.5)


func _mao_na_vara(sk: Skeleton3D, l: String, s: float) -> void:
	if not _mao.has(l):
		return
	var t := _no_ombro(s)
	_segurar(sk, l, t * Vector3(0, ALTO * 0.5 - 0.42, 0), t.basis.y, Vector3(s * 0.5, -1.0, 0.0))
