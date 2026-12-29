## Pés firmes no terreno, com o IK da Godot 4.6 (TwoBoneIK3D). Três modificadores em sequência no esqueleto:
## 1. este script (antes): acha o chão debaixo de cada pé, abaixa o quadril até o pé mais baixo alcançar o chão e
##    põe os alvos (tornozelo e joelho) do IK;
## 2. TwoBoneIK3D: dobra as pernas até os alvos;
## 3. este script (depois = true): devolve ao pé a rotação da animação, inclinada com o chão.
## No plano os alvos caem no lugar da animação e nada muda.
## Com as pernas no rumo (pernas_no_rumo.gd) ele também segura o pé: o que pisou fica onde pisou, mesmo que o corpo vire ou
## mude de rumo no meio do passo, e ao parar cada pé dá um passinho até a guarda, um de cada vez (_segurar_pes).
extends SkeletonModifier3D

## Chão, construções, cenário e pedras (como no player.gd, sem os Enfumados).
const MASCARA := 1 | 16 | 64 | 256
const SOBE := 0.4  # o maior degrau (m) que o pé acompanha, para cima e para baixo
const DESCE_QUADRIL := 0.3
const INCLINA_MAX := deg_to_rad(28.0)
const SUAVE := 14.0  # 1/s
const AFUNDA := 0.05  # até quanto (m) o pé que a pose põe dentro do chão sobe de volta
## O pé que pisou só desiste e vai junto quando a perna não alcança mais o chão, nem com o calcanhar no ar e o quadril até
## AGACHA (m) mais baixo; VEL_AGACHA é a que velocidade (m/s) ele baixa.
const AGACHA := 0.07
const VEL_AGACHA := 0.9
## Em quanto tempo o pé solto chega à pose: por metro que falta, no mínimo e no máximo (s).
const EMENDA := [0.5, 0.14, 0.26]
## Andando, a altura muda mais depressa (s): o pé que vai dar o passo sai logo do chão em vez de correr rente a ele.
const SOBE_PE := 0.08
## Ao parar: quanto dura cada passinho (s), quando o segundo pé sai (parte do primeiro) e a altura (por metro andado, m no máximo).
const PASSINHO := 0.17
const SEGUNDO_PE := 0.7
const PASSINHO_ALTO := [0.28, 0.08]

var corpo
var depois := false
var _antes_no: SkeletonModifier3D  # no de depois: quem guardou a rotação dos pés
var _alvos := {}  # lado -> Marker3D
var _joelhos := {}
var _dif := {"Left": 0.0, "Right": 0.0}
var _degrau := {"Left": 0.0, "Right": 0.0}  # o que falta de um degrau para o pé chegar à altura do chão
var _piso := {}  # lado -> [onde o pé estava no quadro anterior, altura e inclinação do chão ali]
var _baixa := 0.0  # quanto o quadril desce para o pé mais baixo alcançar o chão
var _ergue := {"Left": 0.0, "Right": 0.0}  # ver AFUNDA
var _normal := {"Left": Vector3.UP, "Right": Vector3.UP}
var _pe := {}  # lado -> rotação do pé no espaço do modelo
var _quadril := 0.0
var _peso := 0.0
## Quanto o pé preso segura: ao largar o chão (queda, rolamento) ele vai devagar para a pose, senão a perna pulava no fim.
var _prende := 1.0
## lado -> como o pé ficou na tela, no mundo: "ponta" (posição) e "q" (rotação); o que falta dali até a pose ("falta",
## "vira"), em quanto tempo ("dura"), há quanto ele se soltou ("t") e o passo mudou ("tv"). No passinho, "de" e "de_q" são
## de onde ele saiu.
var _tela := {}
enum { NADA, ANDANDO, SOLTO, PARANDO }
var _fase := NADA
var _parou := 0.0
var _primeiro := "Left"
var _trocas := 0
var _onde := Vector3.ZERO
var _agacha := 0.0
var _sola := {}  # lado -> do tornozelo à ponta do pé, no espaço do osso
var _dedo := {}  # lado -> a ponta do pé que fica no chão quando o calcanhar sobe (espaço do modelo)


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
		a._sola[lado] = (quem._b(lado + "Foot") as Basis).inverse() * ((quem._p(lado + "ToeBase") as Vector3) - (quem._p(lado + "Foot") as Vector3))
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
	return corpo.dono != null and not corpo.montado and not corpo.morto and not corpo.escalando \
		and corpo.rolando <= 0.0 and not corpo.em_movimento() and not corpo.esquivando() and not corpo.no_ar and not corpo.caindo()


## Os raios daqui não batem em nenhum jogador.
func _jogadores() -> Array[RID]:
	var fora: Array[RID] = []
	for p in get_tree().get_nodes_in_group("players"):
		if p is CollisionObject3D:
			fora.append((p as CollisionObject3D).get_rid())
	if corpo.dono is CollisionObject3D:
		fora.append((corpo.dono as CollisionObject3D).get_rid())
	return fora


## A que distância (m) está o chão debaixo do corpo, até `procura`.
func chao_abaixo(procura: float) -> float:
	var p: Vector3 = corpo.dono.global_position
	var r := (corpo.dono as Node3D).get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.3, 0), p - Vector3(0, procura, 0), MASCARA, _jogadores()))
	return procura if r.is_empty() else maxf(0.0, p.y - (r["position"] as Vector3).y)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null or not corpo.dono.is_inside_tree():
		return
	if depois:
		_por_pes()
		return
	var ik := sk.get_node_or_null("PesIK") as SkeletonModifier3D
	var liga := 1.0 if _ligado() else 0.0
	_peso = move_toward(_peso, liga, delta * 8.0)
	_prende = move_toward(_prende, liga, delta * 8.0)
	ik.active = _peso > 0.0
	_pe.clear()
	_dedo.clear()
	if _peso <= 0.0:
		_agacha = 0.0
		_piso.clear()
		_tela.clear()
		_fase = NADA
		_prende = 1.0
		return
	# espaço do modelo (metros, chão em y = 0) para o mundo
	var mundo := sk.global_transform * Transform3D(corpo._a_inv, Vector3.ZERO).scaled_local(Vector3.ONE / corpo._k)
	var chao_y: float = corpo.dono.global_position.y
	var esp := sk.get_world_3d().direct_space_state
	var fora := _jogadores()
	var k := 1.0 - exp(-delta * SUAVE)
	var menor := 0.0
	# joelhos e tornozelos da animação, antes de baixar o quadril
	var pes := {}
	var joelhos := {}
	for lado in ["Left", "Right"]:
		pes[lado] = corpo._pos(lado + "Foot")
		joelhos[lado] = corpo._pos(lado + "Leg")
		_pe[lado] = corpo._base(lado + "Foot")
		# na guarda das armas a mistura dos clipes deixa as duas botas 3 cm dentro do chão
		var fundo: float = (corpo._p(lado + "ToeBase") as Vector3).y - ((pes[lado] as Vector3) + (_pe[lado] as Basis) * (_sola[lado] as Vector3)).y
		_ergue[lado] = lerpf(_ergue[lado], clampf(fundo, 0.0, AFUNDA), k)
		pes[lado].y += float(_ergue[lado]) * _peso
	if corpo.no_rumo != null:
		_segurar_pes(mundo, pes, joelhos, delta)
	for lado in ["Left", "Right"]:
		var p: Vector3 = mundo * (pes[lado] as Vector3)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, chao_y + SOBE + 0.1, p.z), Vector3(p.x, chao_y - SOBE - 0.1, p.z), MASCARA, fora)
		var r := esp.intersect_ray(q)
		var d := 0.0
		var n := Vector3.UP
		if not r.is_empty():
			d = clampf(float((r["position"] as Vector3).y) - chao_y, -SOBE, SOBE)
			n = r["normal"]
			if n.y < 0.6:
				n = Vector3.UP
		# na ladeira a altura muda sem parar: só o que não é a própria subida (degrau, pedra) entra aos poucos. Suavizando
		# tudo, quem subia andava com os pés uns 5 cm acima do chão
		var reto := chao_y + d
		if _piso.has(lado) and (_piso[lado][0] as Vector3).distance_to(p) < 1.0:
			var a: Array = _piso[lado]
			reto = float(a[1]) - ((a[2] as Vector3).x * (p.x - (a[0] as Vector3).x) + (a[2] as Vector3).z * (p.z - (a[0] as Vector3).z)) / (a[2] as Vector3).y
		_degrau[lado] = clampf(float(_degrau[lado]) + reto - chao_y - d, -SOBE, SOBE) * (1.0 - k)
		_piso[lado] = [p, chao_y + d, n]
		_dif[lado] = d + float(_degrau[lado])
		_normal[lado] = (_normal[lado] as Vector3).lerp(n, k).normalized()
		menor = minf(menor, _dif[lado])
	_baixa = lerpf(_baixa, menor, k)
	_quadril = (maxf(_baixa, -DESCE_QUADRIL) - _agacha) * _peso - (corpo.queda.descida() if corpo.queda != null else 0.0)
	var hip: int = corpo._o["Hips"]
	sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) + corpo._a_inv * Vector3(0, _quadril, 0) / corpo._k)
	for lado in ["Left", "Right"]:
		var sobe := Vector3(0, float(_dif[lado]) * _peso, 0)
		var tornozelo: Vector3 = (pes[lado] as Vector3) + sobe
		if _fase != NADA:
			tornozelo = _na_ponta_do_pe(lado, tornozelo)
		(_alvos[lado] as Node3D).global_position = mundo * tornozelo
		# o joelho continua dobrando para onde a animação dobra (e um pouco para a frente, na perna esticada)
		(_joelhos[lado] as Node3D).global_position = mundo * ((joelhos[lado] as Vector3) + sobe * 0.5 + _frente_do_joelho(lado))


## Troca os tornozelos (`pes`), os joelhos e a rotação dos pés da pose pelos do pé preso no mundo. A conta é na ponta do pé.
func _segurar_pes(mundo: Transform3D, pes: Dictionary, joelhos: Dictionary, delta: float) -> void:
	var rumo = corpo.no_rumo
	var giro := mundo.basis.orthonormalized()
	if _onde.distance_to(mundo.origin) > 1.0:
		_tela.clear()  # teletransporte: os pés não ficaram para trás
		_fase = NADA
	for lado in _tela:
		_tela[lado]["ponta"].y += mundo.origin.y - _onde.y  # a altura do pé acompanha o corpo, que no fim da queda ainda desce
	_onde = mundo.origin
	var pontas := {}
	var qs := {}
	for lado in ["Left", "Right"]:
		pontas[lado] = mundo * ((pes[lado] as Vector3) + (_pe[lado] as Basis) * (_sola[lado] as Vector3))
		qs[lado] = (giro * (_pe[lado] as Basis)).get_rotation_quaternion()
		if not _tela.has(lado):
			_tela[lado] = {"ponta": pontas[lado], "q": qs[lado], "falta": Vector3.ZERO, "vira": Quaternion.IDENTITY, "dura": EMENDA[1], "t": 1.0, "tv": 1.0}
	var mudou: bool = rumo.trocas != _trocas
	_trocas = rumo.trocas
	_parou += delta
	if rumo.andando:
		mudou = mudou or _fase != ANDANDO
		_fase = ANDANDO
	elif _fase == ANDANDO or (_fase == PARANDO and corpo.vel > 0.4):
		mudou = true
		_fase = SOLTO
		if corpo.vel <= 0.4 and _ligado():
			# parou: sai primeiro o pé que estava no ar ou, com os dois no chão, o que ficou mais longe do corpo
			_fase = PARANDO
			_parou = 0.0
			_primeiro = "Left" if _longe("Left", mundo.origin) > _longe("Right", mundo.origin) else "Right"
			for lado in _tela:
				_tela[lado]["de"] = _tela[lado]["ponta"]
				_tela[lado]["de_q"] = _tela[lado]["q"]
	elif (_fase == PARANDO and _parou > PASSINHO * (1.0 + SEGUNDO_PE)) or (_fase == SOLTO and minf(_tela["Left"]["tv"], _tela["Right"]["tv"]) > EMENDA[2]):
		_fase = NADA
	var cai: float = corpo.queda.nas_pernas() if corpo.queda != null else 0.0
	var agacha := 0.0
	for lado in ["Left", "Right"]:
		var e: Dictionary = _tela[lado]
		var ponta: Vector3 = pontas[lado]
		var q: Quaternion = qs[lado]
		var passo := lerpf(rumo.alto[lado], ponta.y - mundo.origin.y, cai)  # a altura do pé no passo; ao pousar de uma queda, a da pose
		if _fase == PARANDO:
			var u := clampf(_parou / PASSINHO - (0.0 if lado == _primeiro else SEGUNDO_PE), 0.0, 1.0)
			var de: Vector3 = e["de"]
			de.y = lerpf(de.y, ponta.y, smoothstep(0.0, 1.0, _parou / PASSINHO))  # o pé que espera já desce para o chão
			e["ponta"] = de.lerp(ponta, smoothstep(0.0, 1.0, u)) + Vector3(0, _arco(de - ponta, u), 0)
			e["q"] = (e["de_q"] as Quaternion).slerp(q, smoothstep(0.0, 1.0, u))
		elif _fase != NADA:
			if rumo.andando:
				ponta.y = mundo.origin.y + passo  # na saída a pose ainda é quase a da guarda e o pé ia rente ao chão
			if mudou:
				e["falta"] = (e["ponta"] as Vector3) - ponta
				e["alto"] = (e["ponta"] as Vector3).y - mundo.origin.y
				e["vira"] = ((e["q"] as Quaternion) * q.inverse()).normalized()
				e["t"] = 0.0
				e["tv"] = 0.0
			var falta: Vector3 = e["falta"]
			var longe := (e["ponta"] as Vector3) - mundo * (corpo._pos(lado + "UpLeg") as Vector3)
			if rumo.andando and rumo.pisa[lado] and _sem_perna(lado, longe) < AGACHA:
				falta = Vector3((e["ponta"] as Vector3).x - ponta.x, falta.y, (e["ponta"] as Vector3).z - ponta.z)
				e["falta"] = falta
				e["t"] = 0.0
			else:
				e["t"] = float(e["t"]) + delta
			if float(e["t"]) <= delta:
				e["dura"] = clampf(falta.length() * EMENDA[0], EMENDA[1], EMENDA[2])
			e["tv"] = float(e["tv"]) + delta
			var h := 1.0 - smoothstep(0.0, 1.0, float(e["t"]) / float(e["dura"]))
			var v := 1.0 - smoothstep(0.0, 1.0, float(e["tv"]) / float(e["dura"]))
			e["ponta"] = ponta + Vector3(falta.x * h, falta.y * v, falta.z * h)
			if rumo.andando:
				var alto := lerpf(e["alto"], passo, smoothstep(0.0, 1.0, float(e["tv"]) / SOBE_PE))
				e["ponta"].y = mundo.origin.y + maxf(alto, (corpo._p(lado + "ToeBase") as Vector3).y)
			e["q"] = Quaternion.IDENTITY.slerp(e["vira"], v) * q
		else:
			e["ponta"] = ponta
			e["q"] = q
			continue
		_pe[lado] = giro.inverse() * Basis(q.slerp(e["q"], _prende))
		var antes: Vector3 = pes[lado]
		pes[lado] = antes.lerp(mundo.affine_inverse() * (e["ponta"] as Vector3) - (_pe[lado] as Basis) * (_sola[lado] as Vector3), _prende)
		joelhos[lado] = (joelhos[lado] as Vector3) + ((pes[lado] as Vector3) - antes) * 0.5
		if rumo.andando and rumo.pisa[lado]:
			agacha = clampf(_sem_perna(lado, (e["ponta"] as Vector3) - mundo * (corpo._pos(lado + "UpLeg") as Vector3)), agacha, AGACHA)
	_agacha = move_toward(_agacha, agacha, delta * VEL_AGACHA)


## Quanto (m) falta de perna para a ponta do pé, a `longe` da junta do quadril, tocar o chão com o calcanhar todo no ar.
func _sem_perna(lado: String, longe: Vector3) -> float:
	var perna: float = (float(corpo._len[lado + "Coxa"]) + float(corpo._len[lado + "Canela"])) * 0.995 + (_sola[lado] as Vector3).length()
	return -longe.y - sqrt(maxf(0.0, perna * perna - longe.x * longe.x - longe.z * longe.z))


## O pé que fica de apoio para sair na direção `para` (no mundo) e onde está a ponta dele: o único que pisa ou, com os dois
## no chão, o que já está mais para lá.
func apoio(para: Vector3) -> Array:
	if _tela.is_empty():
		return []
	var lado := "Left" if ((_tela["Left"]["ponta"] as Vector3) - (_tela["Right"]["ponta"] as Vector3)).dot(para) > 0.0 else "Right"
	if _fase == ANDANDO and corpo.no_rumo.pisa["Left"] != corpo.no_rumo.pisa["Right"]:
		lado = "Left" if corpo.no_rumo.pisa["Left"] else "Right"
	return [lado, _tela[lado]["ponta"]]


## Para escolher quem dá o primeiro passinho: o pé no ar vale mais que o do chão, e depois o mais longe do corpo.
func _longe(lado: String, corpo_em: Vector3) -> float:
	var d := (_tela[lado]["ponta"] as Vector3) - corpo_em
	return Vector2(d.x, d.z).length() + d.y * 10.0


static func _arco(vai: Vector3, u: float) -> float:
	return sin(PI * u) * minf(Vector2(vai.x, vai.z).length() * float(PASSINHO_ALTO[0]), PASSINHO_ALTO[1])


## O corpo passou do pé que está no chão e a perna não alcança mais: o calcanhar sobe e a ponta do pé continua no lugar.
func _na_ponta_do_pe(lado: String, tornozelo: Vector3) -> Vector3:
	var junta: Vector3 = corpo._pos(lado + "UpLeg")
	var alcance: float = (float(corpo._len[lado + "Coxa"]) + float(corpo._len[lado + "Canela"])) * 0.995
	if junta.distance_to(tornozelo) <= alcance:
		return tornozelo
	var pe: Basis = _pe[lado]
	var sola: Vector3 = pe * (_sola[lado] as Vector3)
	var novo: Vector3 = corpo._ik(junta, tornozelo + sola, alcance, sola.length(), tornozelo - junta)
	_dedo[lado] = pe * (corpo._base(lado + "Foot") as Basis).inverse() * (corpo._base(lado + "ToeBase") as Basis)
	_pe[lado] = Basis(Quaternion(sola.normalized(), (tornozelo + sola - novo).normalized())) * pe
	return novo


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
		var inclina := Basis(eixo.normalized(), ang) if eixo.length() > 0.001 else Basis.IDENTITY
		corpo._por_base(lado + "Foot", inclina * (a._pe[lado] as Basis))
		if a._dedo.has(lado):
			corpo._por_base(lado + "ToeBase", inclina * (a._dedo[lado] as Basis))
