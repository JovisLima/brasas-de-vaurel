## Patas que pisam de verdade no mapa (Carapaçu). Cada ponta fica cravada no lugar do mundo em que pisou enquanto o corpo
## passa por cima, vira para o alvo ou se joga num golpe; quando ele se afasta demais, ela dá um passo próprio, nunca mais
## de três ao mesmo tempo. A ponta acompanha a altura do chão e o corpo inteiro se deita com a ladeira, com pinças e tudo.
## Parte da pose do clipe e muda só o que falta: no plano, andando no ritmo certo, não muda nada. Só desenho: cada máquina
## faz a sua conta. Os ossos de cada pata são <nome>_a, _b e _c, e a ponta é onde o último encosta no chão em descanso.
extends SkeletonModifier3D

const Efeitos = preload("res://scripts/efeitos.gd")

## Uma pata encostou no chão (rastros.gd: marca, poeira e som).
signal pisou(onde: Vector3, qual: int)

## Um golpe de corpo inteiro está tocando (inimigo_tripo.gd). Só pes_vivos.gd usa.
var golpe := false

## Altura da ponta no clipe (m): acima da primeira é ele quem está levando a pata; abaixo da segunda ela pousou.
const NO_AR := 0.17
const POUSOU := 0.08
## Quanto a ponta entra no chão (m).
const CRAVA := 0.08
## Folga entre a pata e o lugar dela no corpo antes do passo próprio (m), mais isto por m/s de giro.
const FOLGA := 0.55
const FOLGA_VEL := 0.07
## Corpo virando depressa (rad/s): entra e sai do trote, em que um trio pousa e o outro sai, sem esperar pelo clipe.
const TROTA := Vector2(1.0, 0.55)
const LADEIRA_MAX := deg_to_rad(24.0)
## De quantos metros em volta do corpo sai a inclinação dele.
const APOIO := 4.4
## Onde uma pata pisa fora do plano em que o corpo está deitado: até estes metros abaixo dele e acima da raiz da perna, nunca
## com ela mais esticada que isto (fração dela inteira) nem mais encolhida que o joelho dobra.
const ABAIXO := 1.6
const ACIMA := 3.0
const ESTICA := 0.88
## O joelho não fecha além disto (vezes a diferença entre os dois ossos).
const DOBRA := 1.06
## Mais longe que isto da câmera, fica só o clipe (as marcas no chão vão até aí).
const LONGE := 130.0

class Pata:
	var a := -1
	var b := -1
	var c := -1
	var ponta := Vector3.ZERO     # no espaço do último osso
	var grupo := 0                # as três que pisam juntas
	var fila := 0                 # 0 = da frente
	var vizinhas := PackedInt32Array()  # em `patas`: a do outro lado e as de antes e depois, nunca no ar com ela
	var ideal := Vector3.ZERO     # onde o clipe a quer (mundo, só x e z)
	var vel := Vector3.ZERO       # a que velocidade esse lugar anda
	var nasce := Vector3.ZERO     # onde a perna sai do corpo em descanso, no espaço do esqueleto
	var perna := 0.0              # o comprimento dela inteira, idem
	var dobrada := 0.0            # com o joelho todo fechado, quanto dela sobra (fração)
	var raiz := Vector3.ZERO      # `nasce` no mundo, com o corpo deitado na ladeira
	var perto := 0.0              # o menos e o mais longe da raiz que a ponta pisa (m, ao quadrado)
	var longe := 0.0
	var aqui := Vector3.ZERO      # onde ela está
	var sobra := Vector3.ZERO     # quanto falta devolver ao clipe enquanto ele a leva pelo ar
	var alto := 0.0
	var no_clipe := false         # no ar por conta do clipe
	var passo := -1.0             # 0 a 1 no passo próprio; -1 = nenhum
	var dura := 0.2
	var de := Vector3.ZERO
	var torta := 0.0              # há quanto tempo está parada fora do lugar
	var esticada := 0.0           # 1 = a perna toda reta
	var longe_do_chao := false    # o corpo se ergueu tanto que ela não alcança o chão no lugar dela
	var falta := 0.0              # quanto precisa de um passo (1 = já)
	var chao := 0.0
	var chao_em := Vector3.INF
	# pose do clipe, no espaço do esqueleto
	var pa: Transform3D
	var pb: Transform3D
	var pt := Vector3.ZERO

var patas: Array[Pata] = []
## O que o corpo inteiro saiu do lugar por causa da ladeira, no espaço do esqueleto (para quem lê ossos de fora daqui).
var postura := Transform3D.IDENTITY
var _corpo := -1
var _terreno: Node
var _relevo: Object
var _segue := false
var _perto := true
var _olha := 0.0
var _novo := true
var _pe := Vector3.ZERO
var _normal := Vector3.UP
var _sobe := 0.0
var _peso := 1.0
var _some := 0.0
var _yaw := 0.0
var _giro := 0.0
var _trote := false


## Prende no esqueleto. `nomes`: uma lista por grupo ([["pata1_d", ...], ["pata1_e", ...]]). Nulo se faltar osso.
static func prender(esq: Skeleton3D, corpo: String, nomes: Array) -> SkeletonModifier3D:
	var m: SkeletonModifier3D = load("res://scripts/patas_vivas.gd").new()
	m.name = "PatasVivas"
	m._corpo = esq.find_bone(corpo)
	for g in nomes.size():
		for nome: String in nomes[g]:
			var p := Pata.new()
			p.a = esq.find_bone(nome + "_a")
			p.b = esq.find_bone(nome + "_b")
			p.c = esq.find_bone(nome + "_c")
			p.grupo = g
			p.fila = m.patas.size() % nomes[g].size()
			if m._corpo < 0 or p.a < 0 or p.b < 0 or p.c < 0:
				m.free()
				return null
			var r := esq.get_bone_global_rest(p.c)
			p.ponta = Vector3(0, -r.origin.y / minf(-0.05, r.basis.y.y), 0)
			p.nasce = esq.get_bone_global_rest(p.a).origin
			var joelho := esq.get_bone_global_rest(p.b).origin
			var coxa := p.nasce.distance_to(joelho)
			var canela := joelho.distance_to(r * p.ponta)
			p.perna = coxa + canela
			p.dobrada = absf(coxa - canela) / p.perna * DOBRA
			m.patas.append(p)
	for p: Pata in m.patas:
		for i: int in m.patas.size():
			if m.patas[i].grupo != p.grupo and absi(m.patas[i].fila - p.fila) <= 1:
				p.vizinhas.append(i)
	esq.add_child(m)
	return m


## O corpo caiu: em `em` s as patas voltam a ser só do clipe.
func soltar(em: float) -> void:
	_some = 1.0 / maxf(0.01, em)


func _process_modification_with_delta(delta: float) -> void:
	var esq := get_skeleton()
	if esq == null:
		return
	var g := esq.global_transform
	_pe = g.origin
	_ver(delta, _pe)
	if not _perto:
		_novo = true
		postura = Transform3D.IDENTITY
		return
	_peso = maxf(0.0, _peso - _some * delta)
	var yaw := atan2(g.basis.x.z, g.basis.x.x)
	if _novo or delta <= 0.0:
		_giro = 0.0
	else:
		_giro = lerpf(_giro, angle_difference(_yaw, yaw) / delta, minf(1.0, delta * 20.0))
	_yaw = yaw
	_trote = absf(_giro) > (TROTA.y if _trote else TROTA.x)
	var escala := g.basis.get_scale().y
	var corpo := esq.get_bone_global_pose(_corpo)
	for p in patas:
		p.pa = corpo * esq.get_bone_pose(p.a)
		p.pb = p.pa * esq.get_bone_pose(p.b)
		p.pt = p.pb * (esq.get_bone_pose(p.c) * p.ponta)
		var reta := p.pa.origin.distance_to(p.pb.origin) + p.pb.origin.distance_to(p.pt)
		p.longe_do_chao = p.pa.origin.distance_to(Vector3(p.pt.x, 0.0, p.pt.z)) > reta * 0.96
		var onde := g * (postura * Vector3(p.pt.x, 0.0, p.pt.z))
		onde.y = g.origin.y  # tonto, o corpo balança; o lugar das patas no chão, não
		p.raiz = g * (postura * p.nasce)
		p.perto = pow((p.dobrada + 0.08) * p.perna * escala, 2.0)
		p.longe = pow(ESTICA * p.perna * escala, 2.0)
		onde = _na_beira(p, onde)
		if _novo or delta <= 0.0 or onde.distance_squared_to(p.ideal) > 9.0:
			p.vel = Vector3.ZERO
		else:
			p.vel = p.vel.lerp((onde - p.ideal) / delta, minf(1.0, delta * 18.0))
			p.vel.y = 0.0
		p.ideal = onde
	_pisar(delta, escala)
	_deitar(delta, g)
	# o corpo: a pose do clipe, deitada com a ladeira
	var pai := esq.get_bone_parent(_corpo)
	var novo := postura * corpo
	var local := (esq.get_bone_global_pose(pai).affine_inverse() * novo) if pai >= 0 else novo
	esq.set_bone_pose_position(_corpo, local.origin)
	esq.set_bone_pose_rotation(_corpo, local.basis.get_rotation_quaternion())
	var ate := g.affine_inverse()
	for p in patas:
		var t := postura * p.pt
		if _peso > 0.0:
			var y := (_chao(p) if _segue else g.origin.y) + p.alto - CRAVA
			t = t.lerp(ate * Vector3(p.aqui.x, y, p.aqui.z), _peso)
		_dobrar(esq, p, novo.basis, t)


# ---------------------------------------------------------------- onde cada pata pisa

func _pisar(delta: float, escala: float) -> void:
	if _novo:
		_novo = false
		for p in patas:
			p.aqui = p.ideal
			p.alto = maxf(0.0, p.pt.y * escala)
			p.no_clipe = p.alto > NO_AR
			p.passo = -1.0
			p.sobra = Vector3.ZERO
			p.chao_em = Vector3.INF
	_escolher(delta)
	for i in patas.size():
		var p := patas[i]
		var alto := maxf(0.0, p.pt.y * escala)
		var antes := p.aqui
		if _trote and not p.longe_do_chao:
			if p.no_clipe:  # o clipe a levava: termina o passo por conta própria, de onde está
				p.no_clipe = false
				p.passo = 0.4
				p.dura = 0.17
				p.de = (p.aqui - _mira(p, 0.4) * 0.352) / 0.648
			alto = 0.0
		elif alto > NO_AR and not p.no_clipe and _vizinha_no_passo(p) and not p.longe_do_chao:
			alto = 0.0  # espera a vez: a vizinha ainda está no passo dela
		if alto > (POUSOU if p.no_clipe else NO_AR):
			if not p.no_clipe:
				p.no_clipe = true
				p.passo = -1.0
				p.sobra = p.aqui - p.ideal
			p.sobra *= exp(-9.0 * delta)
			p.aqui = p.ideal + p.sobra
		elif p.no_clipe:
			p.no_clipe = false
			_pousou(p, i)
		elif p.passo >= 0.0:
			p.dura = minf(p.dura, _duracao(p))  # o corpo acelerou: ela também
			p.passo += delta / p.dura
			var k := minf(p.passo, 1.0)
			var ate := _mira(p, k)
			p.aqui = p.de.lerp(ate, k * k * (3.0 - 2.0 * k))
			alto += sin(PI * pow(k, 0.8)) * clampf(0.28 + 0.15 * p.de.distance_to(ate), 0.3, 0.95)
			if p.passo >= 1.0:
				p.passo = -1.0
				_pousou(p, i)
		p.alto = clampf(alto, p.alto - 9.0 * delta, p.alto + 14.0 * delta)
		if absf(antes.x - p.aqui.x) + absf(antes.z - p.aqui.z) > 0.001:
			p.chao_em = Vector3.INF


## Onde o passo próprio vai pousar: o lugar da pata quando ele acabar, e um pouco além, porque o corpo continua virando.
func _mira(p: Pata, k: float) -> Vector3:
	return _na_beira(p, p.ideal + (p.vel * (p.dura * (1.0 - k) + 0.07)).limit_length(1.5))


func _duracao(p: Pata) -> float:
	return clampf(0.3 - 0.011 * p.vel.length(), 0.15, 0.3)


## Alguma vizinha está no meio de um passo próprio?
func _vizinha_no_passo(p: Pata) -> bool:
	for i in p.vizinhas:
		if patas[i].passo >= 0.0 and patas[i].passo < 0.88:
			return true
	return false


## Quem dá o próximo passo: a pata mais longe do lugar dela (ou mais esticada), com as do mesmo trio que também precisem.
## Nunca com uma vizinha no ar, a não ser que já esteja longe demais.
func _escolher(delta: float) -> void:
	var no_ar := 0
	var vai: Pata = null
	for p in patas:
		p.falta = 0.0
		if p.no_clipe or p.passo >= 0.0:
			no_ar += 1 if p.no_clipe or p.passo < 0.88 else 0
			p.torta = 0.0
			continue
		var d := p.aqui.distance_to(p.ideal)
		if d > 6.0:  # apareceu em outro lugar
			p.aqui = p.ideal
			p.chao_em = Vector3.INF
			continue
		p.torta = p.torta + delta if d > 0.22 and p.vel.length_squared() < 0.6 else 0.0
		p.falta = d / _folga(p)
		if d > 0.2 and (p.torta > 0.35 or p.esticada > 0.965 or p.esticada < p.dobrada + 0.03):
			# já parou tudo: endireita; perna no fim ou joelho todo fechado: solta
			p.falta = maxf(p.falta, 1.01) + maxf(0.0, p.esticada - 0.965) * 20.0
		if p.falta > 1.0 and (vai == null or p.falta > vai.falta) and _pode(p):
			vai = p
	if vai == null or no_ar >= 4:
		return
	for p in patas:
		if p == vai or p.grupo == vai.grupo and p.falta > 0.35 and p.aqui.distance_to(p.ideal) > 0.2 and _pode(p):
			p.passo = 0.0
			p.de = p.aqui
			p.dura = _duracao(p) * randf_range(0.94, 1.1)


func _pode(p: Pata) -> bool:
	if p.falta > 2.2 or p.esticada > 1.0:  # não alcança mais o lugar em que pisou: dá o passo em vez de escorregar
		return true
	for i in p.vizinhas:
		var o := patas[i]
		if o.no_clipe or o.passo >= 0.0 and o.passo < (0.88 if _trote else 0.7):
			return false
	return true


func _folga(p: Pata) -> float:
	return FOLGA + minf(p.vel.length() * FOLGA_VEL, 1.0)


func _pousou(p: Pata, i: int) -> void:
	p.torta = 0.0
	if _peso >= 1.0:
		pisou.emit(Vector3(p.aqui.x, _chao(p) if _segue else p.aqui.y, p.aqui.z), i)


# ---------------------------------------------------------------- o chão

## Altura, em `onde`, do plano em que o corpo está deitado: a das patas em descanso.
func _plano(onde: Vector3) -> float:
	return _pe.y + _sobe - (_normal.x * (onde.x - _pe.x) + _normal.z * (onde.z - _pe.z)) / _normal.y


## Quanto o chão em `onde` está fora do que a perna alcança: negativo, fundo demais; positivo, alto demais; 0, ela pisa ali.
func _fora(p: Pata, onde: Vector3) -> float:
	var h := _piso(onde)
	var plano := _plano(onde)
	var d := h - plano
	if d > -0.35 and d < 0.5:
		return 0.0
	var l := Vector2(onde.x - p.raiz.x, onde.z - p.raiz.z).length_squared()
	if d < 0.0:
		return minf(0.0, h - maxf(plano - ABAIXO, p.raiz.y - sqrt(maxf(0.0, p.longe - l))))
	return maxf(0.0, h - p.raiz.y - (minf(ACIMA, sqrt(maxf(0.0, p.longe - l))) if l > p.perto else -sqrt(p.perto - l)))


## No lugar da pata o chão ficou fundo ou alto demais (a beira da estrada alta dos portões, um barranco)? Ela se segura mais
## perto do corpo, na encosta que ainda alcança, em vez de ficar no ar por cima do vão ou enterrada no paredão.
func _na_beira(p: Pata, onde: Vector3) -> Vector3:
	if not _segue:
		return onde
	var pior := absf(_fora(p, onde))
	if pior == 0.0:
		return onde
	var raiz := Vector3(p.raiz.x, onde.y, p.raiz.z)
	var meio := Vector3(_pe.x, onde.y, _pe.z)
	var melhor := onde
	var q := onde
	for i in 7:
		var r := onde.lerp(raiz, 0.2 * (i + 1)) if i < 5 else raiz.lerp(meio, 0.5 * (i - 4))
		var e := absf(_fora(p, r))
		if e == 0.0:  # a beira está entre os dois
			for j in 4:
				var m := q.lerp(r, 0.5)
				if _fora(p, m) == 0.0:
					r = m
				else:
					q = m
			return r
		if e < pior:
			pior = e
			melhor = r
		q = r
	return melhor


func _ver(delta: float, pe: Vector3) -> void:
	_olha -= delta
	if _olha <= 0.0:
		_olha = 0.25
		var cam := get_viewport().get_camera_3d()
		_perto = cam == null or cam.global_position.distance_squared_to(pe) < LONGE * LONGE
		if _terreno == null or not is_instance_valid(_terreno):
			_terreno = Efeitos._terreno(self)
		_relevo = _terreno.relevo if _terreno != null else null
	if _perto:
		_segue = _terreno != null and _no_relevo(pe)


## O chão que se vê em `onde`: a malha do relevo ou, se for mais alto, o tampo da ponte.
func _piso(onde: Vector3) -> float:
	var h: float = _relevo.altura_malha(onde) if _relevo != null else float(_terreno.altura(onde))
	return h if Efeitos.ponte == null else maxf(h, Efeitos.ponte.altura_em(onde))


## Ele está em cima do relevo? Na Arena, numa construção ou fora do mapa, o chão das patas é o plano dos pés dele. Numa
## encosta o corpo se apoia pela borda, e o meio dele fica mais longe do chão quanto mais íngreme ela for.
func _no_relevo(pe: Vector3) -> bool:
	var vao := pe.y - _piso(pe) - (0.5 if _segue else 0.0)
	if absf(vao) < 1.6:
		return true
	if vao < 0.0 or vao > 6.0:
		return false
	var x := _piso(pe + Vector3(1.5, 0, 0)) - _piso(pe - Vector3(1.5, 0, 0))
	var z := _piso(pe + Vector3(0, 0, 1.5)) - _piso(pe - Vector3(0, 0, 1.5))
	return vao < 0.6 + 0.8 * Vector2(x, z).length()


func _chao(p: Pata) -> float:
	var plano := _plano(p.aqui)
	if p.chao_em != p.aqui or Efeitos.ponte != null:  # a ponte sobe e desce por baixo de quem está parado
		p.chao_em = p.aqui
		p.chao = _piso(p.aqui)
	return clampf(p.chao, plano - 3.0, p.raiz.y + ACIMA)


static func _volta(i: int) -> Vector3:
	return Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0))


## Quanto o chão sobe (m) nas oito direções, a APOIO metros do meio do corpo.
func _em_volta() -> PackedFloat32Array:
	var h := PackedFloat32Array()
	for i in 8:
		h.append(_piso(_pe + _volta(i) * APOIO) - _pe.y)
	return h


## Para onde e quanto o chão sobe por metro. São duas medidas, uma pelos eixos do mundo e outra pelas diagonais, e vale a
## maior: numa estrada estreita que não segue os eixos, uma delas cai fora da beira.
static func _rampa(h: PackedFloat32Array) -> Vector3:
	var a := (_volta(0) * _ladeira(-h[4], h[0]) + _volta(2) * _ladeira(-h[6], h[2])) / APOIO
	var b := (_volta(1) * _ladeira(-h[5], h[1]) + _volta(3) * _ladeira(-h[7], h[3])) / APOIO
	return a if a.length_squared() >= b.length_squared() else b


## A inclinação e a altura do corpo, do chão em volta dele. Mudam devagar: é um castelo.
func _deitar(delta: float, g: Transform3D) -> void:
	var n := Vector3.UP
	var sobe := 0.0
	if _segue:
		var h := _em_volta()
		var rampa := _rampa(h)
		n = Vector3(-rampa.x, 1.0, -rampa.z).normalized()
		var ang := Vector3.UP.angle_to(n)
		if ang > LADEIRA_MAX:
			n = Vector3.UP.slerp(n, LADEIRA_MAX / ang)
		# desce até meio caminho do chão embaixo dele e sobe ou desce mais um pouco numa vala ou numa lombada
		var meio := clampf(_piso(_pe) - _pe.y, -4.0, 0.5)
		for i in 8:
			sobe += clampf(h[i] - meio - rampa.dot(_volta(i)) * APOIO, -1.8, 1.8) / 8.0
		sobe = meio * 0.5 + clampf(sobe * 0.5, -0.45, 0.45)
	var k := 1.0 - exp(-2.6 * delta) if postura != Transform3D.IDENTITY or delta > 0.0 else 1.0
	_normal = _normal.lerp(n, k).normalized()
	_sobe = lerpf(_sobe, sobe, k)
	# a ladeira entra por cima do que o corpo já faz (o balanço de quem está tonto), sem desfazer
	var ate := g.basis.inverse()
	postura = Transform3D(Basis(Quaternion((ate * Vector3.UP).normalized(), (ate * _normal).normalized())), Vector3(0, _sobe / g.basis.get_scale().y, 0))


## Quanto o chão sobe em APOIO metros, dadas as duas metades. Beira, lombada e vala não inclinam o corpo: só ladeira.
static func _ladeira(a: float, b: float) -> float:
	return 0.0 if a * b <= 0.0 else (a if absf(a) < absf(b) else b)


# ---------------------------------------------------------------- dobra

## Leva a ponta da pata até `alvo` (espaço do esqueleto): abre ou fecha o joelho, gira a pata na raiz em volta da vertical
## e só então acerta a altura. O joelho continua dobrando para onde o clipe o dobra.
func _dobrar(esq: Skeleton3D, p: Pata, corpo: Basis, alvo: Vector3) -> void:
	var a := postura * p.pa.origin
	var b := postura * p.pb.origin
	var v := a - b
	var w := postura * p.pt - b
	var l1 := v.length()
	var l2 := w.length()
	var u := alvo - a
	p.esticada = u.length() / (l1 + l2)
	var d := clampf(u.length(), absf(l1 - l2) * DOBRA, (l1 + l2) * 0.99)
	var agora := v.angle_to(w)
	var quer := acos(clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0))
	var eixo := v.cross(w)
	var joelho := Basis(eixo.normalized(), quer - agora) if eixo.length_squared() > 1e-12 else Basis.IDENTITY
	var t := b + joelho * w - a
	var volta := Basis.IDENTITY
	var de := Vector3(t.x, 0, t.z)
	var para := Vector3(u.x, 0, u.z)
	if de.length_squared() > 1e-8 and para.length_squared() > 1e-8:
		volta = Basis(Vector3.UP, de.signed_angle_to(para, Vector3.UP))
	t = volta * t
	volta = Basis(Quaternion(t.normalized(), u.normalized())) * volta
	var ba := (volta * postura.basis * p.pa.basis).orthonormalized()
	var bb := (volta * joelho * postura.basis * p.pb.basis).orthonormalized()
	esq.set_bone_pose_rotation(p.a, (corpo.orthonormalized().inverse() * ba).get_rotation_quaternion())
	esq.set_bone_pose_rotation(p.b, (ba.inverse() * bb).get_rotation_quaternion())
