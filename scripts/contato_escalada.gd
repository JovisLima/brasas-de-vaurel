## Escalada com contato: mãos e pés do jogador presos na superfície que se vê (encosta do terreno ou pedra).
## O tronco fica paralelo à parede e a uma distância fixa dela; cada mão e cada pé segura um ponto parado no
## mundo enquanto o corpo sobe e, quando fica para trás, passa para o próximo apoio (em diagonal: mão esquerda
## com pé direito). O passo anda com a distância escalada, então a cadência acompanha a velocidade de verdade.
## Tudo é medido aqui, no corpo de cada tela: no coop não vai nada a mais pela rede.
## Fica no fim da pilha de poses (depois de pes_no_chao.gd).
extends SkeletonModifier3D

## Chão, construções, cenário e pedras (como no player.gd, sem os Enfumados).
const MASCARA := 1 | 16 | 64 | 256
const VOLTA := 1.0  # metros escalados por volta completa (cada mão e cada pé dá um passo)
const APOIO := 0.64  # fração da volta em que a mão ou o pé fica preso
const FORA := 0.36  # do quadril até a parede (m)
const PALMA := 0.055  # do pulso até a parede
const SOLA := 0.07
const PONTA_PE := 0.13  # do tornozelo até a ponta que encosta
const ERGUE := 0.1  # quanto a mão desencosta ao trocar de apoio
const INCLINA := [deg_to_rad(-20.0), deg_to_rad(55.0)]  # o tronco acompanha a parede entre estes ângulos
const COSTAS := Vector3(0, 0.02, -0.17)  # meio da arma guardada, a partir do osso do peito (m)
const RAIO := 2.4  # pedras até aqui entram na conta

## [osso, lado (x do modelo: + é a esquerda do corpo), altura no corpo a partir do quadril, começo do passo na volta]
const MEMBROS := {
	"LeftHand": [0.29, 0.6, 0.0], "RightHand": [-0.29, 0.6, 0.5],
	"LeftFoot": [0.16, -0.5, 0.56], "RightFoot": [-0.16, -0.5, 0.06]}

var corpo
var _peso := 0.0
var _fase := 0.0
var _ant := Vector3.INF
var _rumo := Vector3.UP
var _chega := 0.0
var _cima := Vector3.UP  # ao longo da parede, para cima
var _ponto := Vector3.ZERO  # ponto da parede na altura do quadril, relativo ao jogador
var _apoio := {}  # membro -> {"p", "n", "de", "de_n", "solto"}
var _guardada := false  # a arma está nas costas
var _arma_guardada := ""  # qual delas está lá (dá para trocar no meio da escalada)
var _nas_costas: Node3D = null
var _pedras: Array = []  # [TriangleMesh, Transform3D da pedra, inversa]
var _corpos_pedra: Array[RID] = []
var _busca := 0.0
## Para os testes: membro -> quanto (m) ele ficou longe do lugar que devia tocar.
var final := {}
var _mao := {}  # lado -> rotação do modelo que põe os dedos em +Y e a palma em +Z, desfeita
static var _tri := {}  # Mesh -> TriangleMesh


static func prender(quem, sk: Skeleton3D) -> Node:
	var c = load("res://scripts/contato_escalada.gd").new()
	c.name = "ContatoEscalada"
	c.corpo = quem
	var mf = load("res://scripts/mao_fechada.gd")
	var pre := sk.get_bone_name(quem._o["Hips"]).trim_suffix("Hips")
	for lado in ["Left", "Right"]:
		var dedos := Vector3.DOWN
		var palma := Vector3.RIGHT if lado == "Right" else Vector3.LEFT
		if sk.find_bone(pre + lado + "HandMiddle1") >= 0:
			dedos = quem._a * (mf.em(sk, pre, lado + "HandMiddle1") - mf.em(sk, pre, lado + "Hand"))
			palma = quem._a * mf.palma(sk, pre, lado)
		c._mao[lado] = quem._quadro(dedos, palma).inverse()
	sk.add_child(c)
	return c


func _process_modification_with_delta(delta: float) -> void:
	if corpo == null or corpo.dono == null or not corpo.dono.is_inside_tree() or not corpo.clipes:
		return
	var sobe: bool = corpo.escalando and not corpo.morto and not corpo.em_golpe()
	if sobe != _guardada or (sobe and corpo.arma_id != _arma_guardada):
		_guardar_arma(sobe)
	if _peso <= 0.0 and not sobe:
		return
	if sobe and corpo.punho != null and corpo.tipo != "manopla":
		corpo.mostrar_armas(false, false)
	var sk := get_skeleton()
	# espaço do modelo (metros, chão em y = 0) para o mundo
	var mundo := sk.global_transform * Transform3D(corpo._a_inv, Vector3.ZERO).scaled_local(Vector3.ONE / corpo._k)
	mundo.basis = mundo.basis.orthonormalized()
	var p0: Vector3 = corpo.dono.global_position
	var frente := mundo.basis.z
	frente = Vector3(frente.x, 0, frente.z).normalized()
	var comecou := _peso <= 0.0
	_peso = move_toward(_peso, 1.0 if sobe else 0.0, delta * (7.0 if sobe else 5.0))
	if comecou:
		_apoio.clear()
		final.clear()
		_chega = 0.0
		_busca = 0.0
		_ant = p0
	_busca -= delta
	if _busca <= 0.0:
		_busca = 0.2
		_juntar_pedras(p0)
	if sobe:
		_achar_parede(p0, frente, 1.0 if comecou else 1.0 - exp(-delta * 12.0))
	var nor := _cima.cross(Vector3.UP.cross(frente)).normalized()
	if nor.dot(frente) > 0.0:
		nor = -nor
	var meio := p0 + _ponto
	var andou := p0 - _ant
	_ant = p0
	andou -= nor * andou.dot(nor)
	if andou.length() < 1.5 and sobe:
		_fase = fposmod(_fase + andou.length() / VOLTA, 1.0)
		if andou.length() > 0.002:
			_rumo = _rumo.lerp(andou.normalized(), 0.2).normalized()
	var lateral := _cima.cross(-nor)  # +X do modelo
	# tronco: paralelo à parede, balançando de leve para o lado da mão que segura
	var para_modelo := mundo.basis.inverse()
	var giro := Basis(para_modelo * lateral, para_modelo * _cima, para_modelo * -nor).orthonormalized()
	var balanco := sin(_fase * TAU)
	giro = giro * Basis(Vector3.BACK, balanco * 0.05) * Basis(Vector3.UP, balanco * 0.1)
	# parede com um vão na frente: o corpo chega mais perto até as mãos e os pés alcançarem
	var falta := 0.0
	for m in final:
		if _apoio.has(m) and not _apoio[m]["solto"]:
			falta = maxf(falta, final[m])
	_chega = move_toward(_chega, 0.22 if falta > 0.05 else 0.0, delta * (0.9 if falta > 0.05 else 0.15))
	var quadril := mundo.affine_inverse() * (meio + nor * (FORA - _chega) + lateral * balanco * 0.035)
	var antes := {}
	for m in MEMBROS:
		antes[m] = [corpo._pos(m), corpo._base(m)]
	var b0: Basis = corpo._base("Hips")
	var b1 := giro * b0
	corpo._por_base("Hips", Basis(b0.get_rotation_quaternion().slerp(b1.get_rotation_quaternion(), _peso)), (corpo._pos("Hips") as Vector3).lerp(quadril, _peso))
	for m in MEMBROS:
		var a := _passo(m, meio, lateral, nor)
		var pe: bool = m.ends_with("Foot")
		var lado: String = m.trim_suffix("Foot").trim_suffix("Hand")
		var x: float = signf(MEMBROS[m][0])
		var n: Vector3 = para_modelo * (a["n"] as Vector3)
		var cima := (giro.y - n * giro.y.dot(n)).normalized()
		var b: Basis
		var alvo: Vector3 = mundo.affine_inverse() * (a["p"] as Vector3)
		if pe:
			# a ponta do pé entra na parede; na encosta deitada a sola desce até ela
			var bico := (-n * 0.75 + cima * 0.55 + giro.x * x * 0.2).normalized()
			var sola := (cima - bico * cima.dot(bico)).normalized()
			b = Basis(sola.cross(bico), sola, bico) * corpo._b(m)
			alvo += n * (SOLA + PONTA_PE * maxf(0.0, -bico.dot(n)))
		else:
			b = corpo._quadro((cima - giro.x * x * 0.25).normalized(), -n) * _mao[lado] * corpo._b(m)
			alvo += n * PALMA
		alvo = (antes[m][0] as Vector3).lerp(alvo, _peso)
		b = Basis((antes[m][1] as Basis).get_rotation_quaternion().slerp(b.get_rotation_quaternion(), _peso))
		if pe:
			corpo._perna(lado, alvo, giro * Vector3(x * 0.75, 0.35, 0.55), b)
		else:
			corpo._braco(lado, alvo, giro * Vector3(x * 0.8, -0.6, -0.25), b)
		final[m] = (corpo._pos(m) as Vector3).distance_to(alvo)


## Escalar é com as duas mãos: a arma vai para as costas (uma cópia presa no peito) e volta à mão no fim.
func _guardar_arma(sim: bool) -> void:
	_guardada = sim
	_arma_guardada = corpo.arma_id
	var sk := get_skeleton()
	if is_instance_valid(_nas_costas):
		_nas_costas.queue_free()
	_nas_costas = null
	var mf = sk.get_node_or_null("MaoFechada")
	if mf != null and (sim or corpo.acao == ""):
		mf.gesto = "abertas" if sim else ""
	if corpo.punho == null:
		return
	var na_mao: bool = corpo.acoes == null or corpo.acao == "" or String(corpo.acoes.ACOES[corpo.acao].get("usa", "arma")) == "arma"
	if corpo.tipo == "manopla" and sim:
		return  # luvas: sobe com elas
	var aparece: bool = not sim and na_mao and not corpo.morto
	corpo.mostrar_armas(aparece, aparece and corpo.acao != "beber")
	if sim and corpo.arma_na_esq():
		_nas_costas = load("res://scripts/equipamento.gd").nas_costas(corpo, corpo.arma_id, String(corpo.dono.pintura) if "pintura" in corpo.dono else "")
		return
	if not sim or corpo.punho.get_child_count() == 0:
		return
	var ba := BoneAttachment3D.new()
	ba.name = "ArmaNasCostas"
	ba.bone_name = sk.get_bone_name(corpo._o["Spine2"])
	sk.add_child(ba)
	var c := (corpo.punho as Node3D).duplicate(0) as Node3D
	c.visible = true
	ba.add_child(c)
	# atravessada nas costas, do quadril direito ao ombro esquerdo, de chapa contra elas; o machado, com a lâmina para fora
	var y := Vector3(0.5, 0.86, 0.0).normalized()
	var z := Vector3(0, 0, 1 if corpo.tipo == "machado" else -1)
	var no_modelo := Transform3D(Basis(y.cross(z), y, z), (corpo._p("Spine2") as Vector3) + COSTAS - y * corpo.comprimento * 0.45)
	var osso := Transform3D(corpo._b("Spine2"), corpo._p("Spine2"))
	var t := osso.affine_inverse() * no_modelo
	# o osso está na unidade do esqueleto; o punho, em metros vezes a escala do modelo
	c.transform = Transform3D(t.basis * Basis.from_scale(corpo.punho.basis.get_scale()), t.origin / corpo._k)
	_nas_costas = ba


## Onde a mão ou o pé está agora: preso no apoio ou a caminho do próximo.
func _passo(m: String, meio: Vector3, lateral: Vector3, nor: Vector3) -> Dictionary:
	var c: Array = MEMBROS[m]
	var casa: Vector3 = meio + lateral * float(c[0]) + _cima * float(c[1])
	var f := fposmod(_fase - float(c[2]), 1.0)
	# meio apoio à frente do lugar de descanso: no fim do apoio terá ficado o mesmo tanto para trás
	var longe := VOLTA * APOIO * 0.5
	if not _apoio.has(m):
		var t := _tocar(casa + _rumo * (longe - VOLTA * minf(f, APOIO)), nor)
		_apoio[m] = {"p": t[0], "n": t[1], "de": t[0], "de_n": t[1], "solto": false, "seg": t[0], "seg_n": t[1]}
	var a: Dictionary = _apoio[m]
	var curto: bool = float(final.get(m, 0.0)) > 0.06 and not a["solto"] and (a["seg"] as Vector3).distance_to(casa) > 0.15
	if not a["solto"] and (curto or (a["seg"] as Vector3).distance_to(casa) > VOLTA * 0.62):
		# ficou para trás (escorregou ou a parede mudou) ou o braço não alcança: refaz o apoio mais perto
		var t := _tocar(casa, nor)
		a["seg"] = t[0]
		a["seg_n"] = t[1]
	if f < APOIO:
		if a["solto"]:
			a["solto"] = false
			var t := _tocar(casa + _rumo * (longe - VOLTA * f), nor)
			a["seg"] = t[0]
			a["seg_n"] = t[1]
		a["p"] = (a["p"] as Vector3).lerp(a["seg"], 0.5)
		a["n"] = (a["n"] as Vector3).lerp(a["seg_n"], 0.5).normalized()
		return a
	if not a["solto"]:
		a["solto"] = true
		a["de"] = a["p"]
		a["de_n"] = a["n"]
	var u := (f - APOIO) / (1.0 - APOIO)
	var s := u * u * (3.0 - 2.0 * u)
	var t := _tocar(casa + _rumo * (longe + VOLTA * (1.0 - f)), nor)
	a["p"] = (a["de"] as Vector3).lerp(t[0], s) + nor * sin(u * PI) * ERGUE
	a["n"] = (a["de_n"] as Vector3).lerp(t[1], s).normalized()
	return a


## Reta da parede na frente do corpo (do joelho à cabeça): inclinação e distância.
func _achar_parede(p0: Vector3, frente: Vector3, k: float) -> void:
	var pts: Array[Vector3] = []
	for y in [0.3, 0.7, 1.1, 1.5]:
		var t := _raio(p0 + Vector3(0, y, 0) - frente * 0.5, frente, 1.9)
		if not t.is_empty():
			pts.append(t[0])
	var cima := Vector3.UP
	var ponto := frente * 0.4 + Vector3(0, 0.8, 0)
	if pts.size() >= 2:
		# reta que melhor passa pelos pontos (distância à frente em função da altura)
		var my := 0.0
		var md := 0.0
		for p in pts:
			my += p.y / pts.size()
			md += (p - p0).dot(frente) / pts.size()
		var sy := 0.0
		var sd := 0.0
		for p in pts:
			sy += (p.y - my) * (p.y - my)
			sd += (p.y - my) * ((p - p0).dot(frente) - md)
		var ang := clampf(atan(sd / maxf(sy, 0.001)), INCLINA[0], INCLINA[1])
		cima = (Vector3.UP * cos(ang) + frente * sin(ang)).normalized()
		var base := p0 + frente * md + Vector3(0, my - p0.y, 0)
		ponto = base + cima * (p0 + Vector3(0, 0.8, 0) - base).dot(cima) - p0
	elif pts.size() == 1:
		ponto = frente * clampf((pts[0] - p0).dot(frente), 0.0, 1.0) + Vector3(0, 0.8, 0)
	_cima = _cima.lerp(cima, k).normalized()
	_ponto = _ponto.lerp(ponto, k)


## Ponto da superfície que se vê em frente a `p` e a normal dela. Sem nada ali, fica no plano da parede.
func _tocar(p: Vector3, nor: Vector3) -> Array:
	var t := _raio(p + nor * 0.7, -nor, 1.5)
	# passou do alto: segura na beirada, logo abaixo
	for k in 4:
		if not t.is_empty():
			break
		p -= _cima * 0.2
		t = _raio(p + nor * 0.7, -nor, 1.5)
	if t.is_empty():
		return [p + _cima * 0.8, nor]
	var n: Vector3 = t[1]
	return [t[0], (n if n.dot(nor) > 0.35 else nor.lerp(n, 0.3)).normalized()]


func _raio(de: Vector3, dir: Vector3, longe: float) -> Array:
	var melhor := []
	var d := longe
	var q := PhysicsRayQueryParameters3D.create(de, de + dir * longe, MASCARA, _corpos_pedra)
	var r := get_skeleton().get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty():
		d = de.distance_to(r["position"])
		melhor = [r["position"], r["normal"]]
	for x in _pedras:
		var inv: Transform3D = x[2]
		var h: Dictionary = (x[0] as TriangleMesh).intersect_ray(inv * de, (inv.basis * dir).normalized())
		if h.is_empty():
			continue
		var p: Vector3 = (x[1] as Transform3D) * (h["position"] as Vector3)
		var dist := de.distance_to(p)
		if dist < d:
			d = dist
			var n: Vector3 = (inv.basis.transposed() * (h["normal"] as Vector3)).normalized()
			melhor = [p, -n if n.dot(dir) > 0.0 else n]
	return melhor


## Pedras em volta: a malha de cada uma entra no lugar da colisão, que é só o contorno dela.
func _juntar_pedras(p0: Vector3) -> void:
	_pedras.clear()
	_corpos_pedra.clear()
	for p in get_tree().get_nodes_in_group("players"):
		if p is CollisionObject3D:
			_corpos_pedra.append((p as CollisionObject3D).get_rid())
	var bola := SphereShape3D.new()
	bola.radius = RAIO
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = bola
	q.transform.origin = p0 + Vector3(0, 0.9, 0)
	q.collision_mask = 64 | 256
	for r in get_skeleton().get_world_3d().direct_space_state.intersect_shape(q, 24):
		var o := r["collider"] as CollisionObject3D
		if o == null:
			continue
		var forma := o.shape_owner_get_owner(o.shape_find_owner(int(r["shape"])))
		if forma == null or not forma.has_meta("malha"):
			continue
		var malha: Mesh = forma.get_meta("malha")
		if not _tri.has(malha):
			_tri[malha] = malha.generate_triangle_mesh()
		var t: Transform3D = forma.get_meta("copia")
		_pedras.append([_tri[malha], t, t.affine_inverse()])
		if not _corpos_pedra.has(o.get_rid()):
			_corpos_pedra.append(o.get_rid())
