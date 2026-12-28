## A fera de quatro patas (Mãe-Lodo) pisando de verdade: cada pata pousada fica cravada no lugar do mundo em que pisou e se deita
## no chão dela, como em pes_vivos.gd; o corpo se deita com a ladeira, como o do Carapaçu (patas_vivas.gd). São dois pares, e ela
## troca as patas em diagonal. As duas de um par só saem do chão juntas quando o golpe manda (ela empina) ou quando o corpo vira
## depressa demais para passos: aí a frente inteira gira no ar, apoiada nas patas de trás, que trocam sem parar, e pousa de frente
## para o alvo.
## Ossos: quadril; na frente clavicula_<l>, braco_<l>_a, braco_<l>_b e mao_<l>; atrás perna_<l>_a, perna_<l>_b e pe_<l>.
## Em `pes`: 0 e 1 na frente (d, e), 2 e 3 atrás.
extends "res://scripts/pes_vivos.gd"

## No meio de um golpe, até onde uma pata fica longe do lugar dela (m): a da frente quase não tem sobra de perna.
const FOLGA_FERA := 1.15
## Quantas podem estar no ar ao mesmo tempo num passo próprio, contando as que o clipe levanta.
const NO_AR_MAX := 2
## A partir daqui (fração do passo da outra) a próxima dupla já pode sair.
const SOLTA := 0.8
## Corpo virando depressa (rad/s): entra e sai do giro com as patas da frente no ar. Quanto o peito sobe nele (rad) e elas (m).
const RODA := Vector2(1.7, 1.1)
const EMPINA := 0.1
const ERGUE := 0.9
## Entre estas alturas (m) a pata que o clipe levanta larga o chão e passa a ser do corpo: na ladeira, ele está inclinado.
const ALTO_LIVRE := Vector2(0.5, 1.8)
## Com a perna mais longe do chão que isto (vezes ela toda reta) a pata não crava: ia ser arrastada pelo corpo.
const SEM_CHAO := 1.04
## No fim de uma patada rente ao chão ela ainda raspa: só crava quando corre menos que isto (m/s).
const RASPA := 5.0

var _roda := false
var _empina := 0.0


## Prende no esqueleto. `solas`: [[bola, calcanhar] da pata da frente, idem da de trás], do lado "d", como em prender_pes.
static func prender_fera(esq: Skeleton3D, solas: Array) -> SkeletonModifier3D:
	var m: SkeletonModifier3D = load("res://scripts/quatro_patas.gd").new()
	m.name = "QuatroPatas"
	m._corpo = esq.find_bone("quadril")
	if m._corpo < 0 or not m._par(esq, ["braco_%s_a", "braco_%s_b", "mao_%s"], solas[0][0], solas[0][1]) \
			or not m._par(esq, ["perna_%s_a", "perna_%s_b", "pe_%s"], solas[1][0], solas[1][1]):
		m.free()
		return null
	m._cola = 5.0
	m._rente = 0.0
	m._raio = esq.get_bone_global_rest(m.pes[0].c).origin.length() * 14.0
	esq.add_child(m)
	return m


func _process_modification_with_delta(delta: float) -> void:
	var esq := get_skeleton()
	if esq == null:
		return
	var g := esq.global_transform
	_pe = g.origin
	_ver(delta, _pe)
	_peso = maxf(0.0, _peso - _some * delta)
	if not _perto:
		_novo = true
		_deita = Basis.IDENTITY
		postura = Transform3D.IDENTITY
		return
	_escala = g.basis.get_scale().y
	var yaw := g.basis.orthonormalized().get_euler().y
	_giro = 0.0 if _novo or delta <= 0.0 else lerpf(_giro, angle_difference(_yaw, yaw) / delta, minf(1.0, delta * 20.0))
	_yaw = yaw
	_roda = absf(_giro) > (RODA.y if _roda else RODA.x)
	_medir_corpo(delta)
	var corpo := esq.get_bone_global_pose(_corpo)
	for p in pes:
		_ler(esq, p, g, delta)
	_andar(delta)
	_assentar(delta, g)
	# o corpo: a pose do clipe, deitada com a ladeira (morta, ela continua deitada na encosta)
	var pai := esq.get_bone_parent(_corpo)
	var novo := postura * corpo
	var local := (esq.get_bone_global_pose(pai).affine_inverse() * novo) if pai >= 0 else novo
	esq.set_bone_pose_position(_corpo, local.origin)
	esq.set_bone_pose_rotation(_corpo, local.basis.get_rotation_quaternion())
	if _peso <= 0.0:
		return
	var ate := g.affine_inverse()
	var reto := g.basis.orthonormalized().inverse()
	for p in pes:
		var base := _base(p)
		var alvo := ate * _tornozelo(p, base)
		base = reto * base
		p.pa = postura * p.pa
		p.pb = postura * p.pb
		p.pc = postura * p.pc
		var solta := smoothstep(ALTO_LIVRE.x, ALTO_LIVRE.y, p.alto) if p.no_clipe else 0.0
		if solta > 0.0:
			alvo = alvo.lerp(p.pc.origin, solta)
			base = base.slerp(p.pc.basis.orthonormalized(), solta)
		_dobrar_perna(esq, p, esq.get_bone_global_pose(p.pai).basis, Vector3.ZERO, alvo, base)


# ---------------------------------------------------------------- a vez de cada pata

func _pode_sair(p: Pe) -> bool:
	if _roda and p.pai == _corpo:  # as de trás só trocam por conta própria, uma de cada vez
		return false
	if not golpe:
		return super(p)
	# nem o golpe tira a última do chão enquanto outra está no meio do passo dela, a não ser que o corpo já a arraste
	var no_ar := 0
	var andando := false
	for q in pes:
		if q != p and (q.no_clipe or q.passo >= 0.0):
			no_ar += 1
			andando = andando or q.passo >= 0.0
	return no_ar < 3 or not andando or p.esticada > SEM_CHAO


func _pode_pousar(p: Pe) -> bool:
	return p.corre < RASPA + absf(_giro) * _raio * 1.3 and (p.esticada < SEM_CHAO or p.corre < 0.3)


## A pata pousa no máximo onde a perna alcança o chão com o corpo como está (esparramada na ladeira, ele não chega lá).
func _pousou_pe(p: Pe, i: int) -> void:
	if p.esticada > 1.0:
		var t := _tornozelo(p, _base(p))
		var ate := Vector3(p.raiz.x - t.x, 0.0, p.raiz.z - t.z)
		var alto := p.raiz.y - _desce - t.y
		var cabe := sqrt(maxf(0.0, p.toda * p.toda * 0.98 - alto * alto))
		p.aqui += ate.normalized() * clampf(ate.length() - cabe, 0.0, 1.2)
	super(p, i)


func _tempo_do_passo() -> float:
	return clampf(0.52 - 0.04 * _corre, 0.17, 0.52) * (0.85 if _roda else 1.0)


## Quem dá o próximo passo: a pata mais longe do lugar dela; a da diagonal da que está saindo passa na frente das outras.
func _escolher_pe(delta: float) -> void:
	var no_ar := 0
	var sai := -1
	for i in 4:
		var p := pes[i]
		if _roda and i > 1 and p.no_clipe:  # o clipe a levava: ela termina o passo sozinha, de onde está
			p.no_clipe = false
			p.dura = _tempo_do_passo()
			p.ergue = p.alto
			_no_meio(p)
		_medir_falta(p, delta, FOLGA_FERA * (0.55 if _roda else 1.0))
		if p.no_clipe or p.passo >= 0.0 and p.passo < SOLTA:
			no_ar += 1
			if p.passo >= 0.0:
				sai = i
	# girando, a perna chegou ao fim e o corpo já ia arrastar a pata: ela sai assim que a outra do par passou do começo do passo
	if _roda:
		for p in pes:
			if p.passo < 0.0 and not p.no_clipe and p.esticada > SEM_CHAO and pes[p.par].passo > 0.3:
				_sair(p)
				p.falta = 0.0
				no_ar += 1
	var limite := NO_AR_MAX + (1 if golpe or _roda else 0)
	while no_ar < limite:
		var vai := -1
		var pior := 1.0
		for i in 4:
			var p := pes[i]
			var outro := pes[p.par]
			var quer := p.falta * (1.35 if sai == 3 - i else 1.0)
			# as duas de um par: a frente girando no ar, ou o corpo se jogou e a que segura já não alcança o chão
			var juntas := _roda and i < 2 or golpe and p.esticada > SEM_CHAO
			if quer > pior and (p.solto <= NO_AR or _roda) and (juntas or not outro.no_clipe and (outro.passo < 0.0 or outro.passo >= SOLTA)):
				vai = i
				pior = quer
		if vai < 0:
			return
		_sair(pes[vai])
		pes[vai].falta = 0.0
		sai = vai
		no_ar += 1


## Girando depressa, a pata da frente que saiu do chão fica no ar, no lugar dela embaixo do ombro, até o corpo frear.
func _dar_passo(p: Pe, i: int, delta: float) -> void:
	if golpe and p.passo > 0.8 and p.esticada > SEM_CHAO:  # o corpo subiu com o golpe: ela vai com ele em vez de pousar
		_levar(p)
		return
	if not _roda or i > 1 or p.passo < 0.4:
		super(p, i, delta)
		return
	var k := 1.0 - exp(-14.0 * delta)
	p.aqui = p.aqui.lerp(p.ideal + (p.vel * 0.15).limit_length(1.6), k)
	p.rumo = lerp_angle(p.rumo, p.ideal_rumo, k)
	p.rola = lerpf(p.rola, 0.0, k)
	p.ergue = move_toward(p.ergue, ERGUE, 4.0 * delta)
	p.alto = maxf(p.alto, p.ergue)
	_no_meio(p)


## Põe a pata que está no ar no meio de um passo próprio: o resto dele sai de onde ela está, sem pulo.
func _no_meio(p: Pe) -> void:
	var chega := p.dura * 0.5 + 0.1
	p.passo = 0.5
	p.de = p.aqui * 2.0 - (p.ideal + (p.vel * chega).limit_length(1.6))
	p.de_rumo = p.ideal_rumo + angle_difference(p.ideal_rumo, p.rumo) * 2.0 - clampf(_giro * chega, -0.6, 0.6)
	p.de_rola = 0.0


# ---------------------------------------------------------------- o corpo por cima delas

## Deitado com a ladeira, e mais baixo o que for preciso para toda pata pousada alcançar o chão dela.
func _assentar(delta: float, g: Transform3D) -> void:
	_deitar(delta if _assentado else 10.0, g)
	_assentado = true
	var no_ar := func(p: Pe) -> bool: return p.no_clipe or p.passo >= 0.0
	_empina = lerpf(_empina, EMPINA if _roda and not golpe and no_ar.call(pes[0]) and no_ar.call(pes[1]) else 0.0, 1.0 - exp(-7.0 * delta))
	postura.basis = postura.basis * Basis(Vector3.RIGHT, -_empina)
	_deita = postura.basis
	var falta := 0.0
	for p in pes:
		falta = maxf(falta, _quanto_desce(p, g * (postura * p.pa.origin), delta))
	_desce = clampf(falta, _desce - 1.5 * delta, _desce + 5.0 * delta)
	postura.origin -= g.basis.inverse() * Vector3(0.0, _desce * _peso, 0.0)
