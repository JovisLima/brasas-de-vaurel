## Pés firmes no terreno, com o IK da Godot 4.6 (TwoBoneIK3D). Três modificadores em sequência no esqueleto:
## 1. este script (antes): acha o chão debaixo de cada pé, abaixa o quadril até o pé mais baixo alcançar o chão e
##    põe os alvos (tornozelo e joelho) do IK;
## 2. TwoBoneIK3D: dobra as pernas até os alvos;
## 3. este script (depois = true): devolve ao pé a rotação da animação, inclinada com o chão.
## No plano os alvos caem no lugar da animação e nada muda.
extends SkeletonModifier3D

## Chão, construções e cenário (como no player.gd, sem os Enfumados).
const MASCARA := 1 | 16 | 64
const SOBE := 0.4  # o maior degrau (m) que o pé acompanha, para cima e para baixo
const DESCE_QUADRIL := 0.3
const INCLINA_MAX := deg_to_rad(28.0)
const SUAVE := 14.0  # 1/s

var corpo
var depois := false
var _antes_no: SkeletonModifier3D  # no de depois: quem guardou a rotação dos pés
var _alvos := {}  # lado -> Marker3D
var _joelhos := {}
var _dif := {"Left": 0.0, "Right": 0.0}
var _normal := {"Left": Vector3.UP, "Right": Vector3.UP}
var _pe := {}  # lado -> rotação do pé no espaço do modelo
var _quadril := 0.0
var _peso := 0.0


static func prender(quem, sk: Skeleton3D) -> Node:
	var script = load("res://scripts/pes_no_chao.gd")
	var a = script.new()
	a.name = "PesAntes"
	a.corpo = quem
	sk.add_child(a)
	var ik := TwoBoneIK3D.new()
	ik.name = "PesIK"
	sk.add_child(ik)
	ik.setting_count = 2
	var i := 0
	for lado in ["Left", "Right"]:
		for par in [[a._alvos, "Alvo"], [a._joelhos, "Joelho"]]:
			var m := Marker3D.new()
			m.name = String(par[1]) + lado
			m.top_level = true
			a.add_child(m)
			par[0][lado] = m
		ik.set_root_bone(i, quem._o[lado + "UpLeg"])
		ik.set_middle_bone(i, quem._o[lado + "Leg"])
		ik.set_end_bone(i, quem._o[lado + "Foot"])
		ik.set_target_node(i, ik.get_path_to(a._alvos[lado]))
		ik.set_pole_node(i, ik.get_path_to(a._joelhos[lado]))
		i += 1
	var d = script.new()
	d.name = "PesDepois"
	d.corpo = quem
	d.depois = true
	d._antes_no = a
	sk.add_child(d)
	return a


func _ligado() -> bool:
	return corpo.tipo == "lamina" and corpo.dono != null and not corpo.montado and not corpo.morto and not corpo.escalando \
		and corpo.rolando <= 0.0 and not corpo.em_movimento() and not corpo.esquivando()


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null or not corpo.dono.is_inside_tree():
		return
	if depois:
		_por_pes()
		return
	var ik := sk.get_node_or_null("PesIK") as SkeletonModifier3D
	_peso = move_toward(_peso, 1.0 if _ligado() else 0.0, delta * 8.0)
	ik.active = _peso > 0.0
	_pe.clear()
	if _peso <= 0.0:
		return
	# espaço do modelo (metros, chão em y = 0) para o mundo
	var mundo := sk.global_transform * Transform3D(corpo._a_inv, Vector3.ZERO).scaled_local(Vector3.ONE / corpo._k)
	var chao_y: float = corpo.dono.global_position.y
	var esp := sk.get_world_3d().direct_space_state
	var fora: Array[RID] = []
	for p in get_tree().get_nodes_in_group("players"):
		if p is CollisionObject3D:
			fora.append((p as CollisionObject3D).get_rid())
	if corpo.dono is CollisionObject3D:
		fora.append((corpo.dono as CollisionObject3D).get_rid())
	var k := 1.0 - exp(-delta * SUAVE)
	var menor := 0.0
	for lado in ["Left", "Right"]:
		var p: Vector3 = mundo * (corpo._pos(lado + "Foot") as Vector3)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, chao_y + SOBE + 0.1, p.z), Vector3(p.x, chao_y - SOBE - 0.1, p.z), MASCARA, fora)
		var r := esp.intersect_ray(q)
		var d := 0.0
		var n := Vector3.UP
		if not r.is_empty():
			d = clampf(float((r["position"] as Vector3).y) - chao_y, -SOBE, SOBE)
			n = r["normal"]
			if n.y < 0.6:
				n = Vector3.UP
		_dif[lado] = lerpf(_dif[lado], d, k)
		_normal[lado] = (_normal[lado] as Vector3).lerp(n, k).normalized()
		menor = minf(menor, _dif[lado])
	_quadril = maxf(menor, -DESCE_QUADRIL) * _peso
	# joelhos e tornozelos da animação, antes de baixar o quadril
	var pes := {}
	var joelhos := {}
	for lado in ["Left", "Right"]:
		pes[lado] = corpo._pos(lado + "Foot")
		joelhos[lado] = corpo._pos(lado + "Leg")
		_pe[lado] = corpo._base(lado + "Foot")
	var hip: int = corpo._o["Hips"]
	sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) + corpo._a_inv * Vector3(0, _quadril, 0) / corpo._k)
	for lado in ["Left", "Right"]:
		var sobe := Vector3(0, float(_dif[lado]) * _peso, 0)
		(_alvos[lado] as Node3D).global_position = mundo * ((pes[lado] as Vector3) + sobe)
		# o joelho continua dobrando para onde a animação dobra (e um pouco para a frente, na perna esticada)
		(_joelhos[lado] as Node3D).global_position = mundo * ((joelhos[lado] as Vector3) + sobe * 0.5 + _frente_do_joelho(lado))


func _frente_do_joelho(lado: String) -> Vector3:
	var a: Vector3 = corpo._pos(lado + "UpLeg")
	var b: Vector3 = corpo._pos(lado + "Leg")
	var c: Vector3 = corpo._pos(lado + "Foot")
	var reta := (c - a).normalized()
	var fora := (b - a) - reta * (b - a).dot(reta)
	return (fora.normalized() * 0.5 if fora.length() > 0.02 else Vector3.ZERO) + (_pe[lado] as Basis) * (corpo._b(lado + "Foot") as Basis).inverse() * Vector3(0, 0, 0.15)


func _por_pes() -> void:
	var a = _antes_no
	if a._pe.is_empty():
		return
	var giro: Basis = (corpo._a * get_skeleton().global_basis.orthonormalized().inverse())
	for lado in a._pe:
		var n: Vector3 = giro * (a._normal[lado] as Vector3)
		var ang := minf(Vector3.UP.angle_to(n), INCLINA_MAX) * float(a._peso)
		var eixo := Vector3.UP.cross(n)
		var b: Basis = a._pe[lado]
		if eixo.length() > 0.001:
			b = Basis(eixo.normalized(), ang) * b
		corpo._por_base(lado + "Foot", b)
