## Pés que pisam de verdade (os colossos de duas pernas). O pé pousado fica cravado no lugar do mundo em que pisou, girando no
## máximo em volta da bola dele, enquanto o corpo passa por cima, vira para o alvo ou se joga num golpe; quando o corpo se
## afasta demais, o pé dá um passo próprio, e nunca os dois saem do chão juntos. Na ladeira o corpo continua em pé: o quadril
## desce, os joelhos dobram e cada pé se deita no chão dele.
## Parte da pose do clipe e muda só o que falta, como patas_vivas.gd (de onde vêm o chão, a distância e o sinal `pisou`).
## Ossos: quadril, perna_<l>_a, perna_<l>_b e pe_<l>, com l = d e e.
extends "res://scripts/patas_vivas.gd"

## Até quanto o corpo sai de cima do pé (m) ou vira por cima dele (rad) antes do passo próprio.
const FOLGA_PE := 0.6
const GIRA_PE := 0.55
## No meio de um golpe ele aguenta bem mais: os pés ficam onde estão até o clipe tirar cada um do chão.
const FOLGA_GOLPE := 2.4
const GIRA_GOLPE := 0.8
## Quanto a sola entra no chão (m).
const CRAVA_PE := 0.04
## Perna no fim (fração dela esticada): primeiro o calcanhar sobe, até ROLA rad; se não bastar, o quadril desce, até DESCE m.
const RETA := 0.995
const ROLA := 0.5
const DESCE := 0.9
## Perna no outro fim (agachado numa ladeira, a do pé de cima): dobrada até esta fração dela, o quadril sobe, até onde a outra
## alcança. Quando é o clipe que a dobra mais que isto, vale o clipe.
const FECHA := 0.32
## Se ainda assim ela não alcança (ele vira e avança com o outro pé no ar), o corpo espera por cima dela, até estes metros.
const ESPERA := 1.4
## No passo próprio o quadril vai para cima da perna que segura: esta fração do caminho, até estes metros.
const APOIA := 0.35
const APOIA_MAX := 0.6
## O chão em que um pé pisa, medido do chão do corpo (m): mais fundo ou mais alto que isto, ele pisa mais perto do corpo.
const FUNDO := 1.8
const ALTO := 1.6
const DEITA_MAX := deg_to_rad(20.0)
## Meia passada (m): até onde na frente e atrás do corpo os pés pisam quando ele anda.
const PASSADA := 1.6

class Pe:
	var a := -1
	var b := -1
	var c := -1
	var pai := -1                 # o osso de onde a perna sai
	var par := 0                  # em `pes`: o do outro lado
	var bola := Vector3.ZERO      # no espaço do osso do pé: o ponto em volta do qual ele rola
	var salto := Vector3.ZERO     # o calcanhar, idem
	var eixo := Vector3.RIGHT     # a dobradiça do joelho na última pose, no espaço do esqueleto
	var chato := Basis.IDENTITY   # o pé em descanso, apontado para a frente
	# a pose do clipe, no espaço do esqueleto, e a altura da bola e do ponto mais baixo da sola (m)
	var pa: Transform3D
	var pb: Transform3D
	var pc: Transform3D
	var sobe := 0.0
	var solto := 0.0
	var cai := 0.0                # a que velocidade o clipe está trazendo ele para o chão (m/s)
	# no mundo
	var ideal := Vector3.ZERO     # onde o clipe quer a bola (só x e z) e para onde ele aponta o pé
	var ideal_rumo := 0.0
	var vel := Vector3.ZERO       # a que velocidade esse lugar anda
	var corre := 0.0              # idem, só neste quadro (m/s)
	var puxa := 0.0               # quanto ele foi trazido para perto do corpo (beira de barranco)
	var aqui := Vector3.ZERO      # onde ela está
	var rumo := 0.0
	var alto := 0.0
	var sobra := Vector3.ZERO     # quanto falta devolver ao clipe enquanto ele leva o pé pelo ar
	var sobra_rumo := 0.0
	var no_clipe := false         # no ar por conta do clipe
	var passo := -1.0             # 0 a 1 no passo próprio; -1 = nenhum
	var dura := 0.5
	var de := Vector3.ZERO
	var de_rumo := 0.0
	var ergue := 0.0              # a altura desse passo é pelo menos esta (m)
	var torta := 0.0              # há quanto tempo está parado fora do lugar
	var falta := 0.0              # quanto precisa de um passo (1 = já)
	var raiz := Vector3.ZERO      # de onde a perna sai, com o corpo antes de descer, e o comprimento dela (m)
	var toda := 1.0
	var esticada := 0.0           # 1 = a perna toda reta
	var do_clipe := 1.0           # quanto do jeito do pé vem do clipe; 0 = chato no chão
	var rola := 0.0               # calcanhar levantado por conta própria (rad)
	var de_rola := 0.0
	var chao := 0.0
	var normal := Vector3.UP

var pes: Array[Pe] = []
var _apoio := Vector3.ZERO
var _desce := 0.0
var _ergue := 0.0
var _espera := Vector3.ZERO
var _escala := 1.0
## Quanto o corpo está andando e virando (m/s no pé, que fica a `_raio` m do meio) e para onde ele olha.
var _corre := 0.0
var _raio := 1.4
## Quanto o pé no ar segue mais de perto o chão embaixo dele quando corre (por m/s).
var _cola := 0.0
## E quanto a mais (por segundo) quando está quase pousando.
var _rente := 45.0
## A inclinação do corpo na ladeira (só quatro_patas.gd inclina).
var _deita := Basis.IDENTITY
var _assentado := false
var _frente := Vector3.FORWARD
var _onde_estava := Vector3.INF


## Prende no esqueleto. `bola` e `salto`: a bola do pé e o calcanhar do lado "d", no chão, no corpo em descanso (espaço do
## esqueleto). Nulo se faltar osso.
static func prender_pes(esq: Skeleton3D, bola_d: Vector3, salto_d: Vector3) -> SkeletonModifier3D:
	var m: SkeletonModifier3D = load("res://scripts/pes_vivos.gd").new()
	m.name = "PesVivos"
	m._corpo = esq.find_bone("quadril")
	if m._corpo < 0 or not m._par(esq, ["perna_%s_a", "perna_%s_b", "pe_%s"], bola_d, salto_d):
		m.free()
		return null
	esq.add_child(m)
	return m


## Mais um par de pés: `ossos` com %s no lugar do lado; `bola_d` e `salto_d` como em prender_pes. false se faltar osso.
func _par(esq: Skeleton3D, ossos: Array, bola_d: Vector3, salto_d: Vector3) -> bool:
	for l: String in ["d", "e"]:
		var p := Pe.new()
		p.a = esq.find_bone(ossos[0] % l)
		p.b = esq.find_bone(ossos[1] % l)
		p.c = esq.find_bone(ossos[2] % l)
		if p.a < 0 or p.b < 0 or p.c < 0:
			return false
		p.pai = esq.get_bone_parent(p.a)
		p.par = pes.size() ^ 1
		var espelho := Vector3(1.0 if l == "d" else -1.0, 1.0, 1.0)
		var ra := esq.get_bone_global_rest(p.a)
		var rb := esq.get_bone_global_rest(p.b)
		var rc := esq.get_bone_global_rest(p.c)
		p.bola = rc.affine_inverse() * (bola_d * espelho)
		p.salto = rc.affine_inverse() * (salto_d * espelho)
		var f := (bola_d - salto_d) * espelho
		p.chato = Basis(Vector3.UP, -atan2(f.x, f.z)) * rc.basis.orthonormalized()
		var n := (rb.origin - ra.origin).cross(rc.origin - rb.origin)
		if n.length() > 1e-5:
			p.eixo = n.normalized()
		pes.append(p)
	return true


func _process_modification_with_delta(delta: float) -> void:
	var esq := get_skeleton()
	if esq == null:
		return
	var g := esq.global_transform
	_pe = g.origin
	_ver(delta, _pe)
	_peso = maxf(0.0, _peso - _some * delta)
	if not _perto or _peso <= 0.0:
		_novo = true
		postura = Transform3D.IDENTITY
		return
	_escala = g.basis.get_scale().y
	var yaw := g.basis.orthonormalized().get_euler().y
	_giro = 0.0 if _novo or delta <= 0.0 else lerpf(_giro, angle_difference(_yaw, yaw) / delta, minf(1.0, delta * 20.0))
	_yaw = yaw
	_medir_corpo(delta)
	var corpo := esq.get_bone_global_pose(_corpo)
	for p in pes:
		_ler(esq, p, g, delta)
	_andar(delta)
	_assentar(delta, g)
	# o quadril: a pose do clipe, mais baixa e mais para cima da perna que segura
	var desl := postura.origin
	var pai := esq.get_bone_parent(_corpo)
	var onde := corpo.origin + desl
	esq.set_bone_pose_position(_corpo, esq.get_bone_global_pose(pai).affine_inverse() * onde if pai >= 0 else onde)
	var ate := g.affine_inverse()
	var reto := g.basis.orthonormalized().inverse()
	for p in pes:
		var base := _base(p)
		_dobrar_perna(esq, p, corpo.basis, desl, ate * _tornozelo(p, base), reto * base)


## Para onde o pé `qual` aponta no chão (rastros.gd).
func aponta(qual: int) -> Vector3:
	return Vector3(sin(pes[qual].rumo), 0.0, cos(pes[qual].rumo))


# ---------------------------------------------------------------- onde cada pé pisa

func _medir_corpo(delta: float) -> void:
	_frente = Vector3(sin(_yaw), 0.0, cos(_yaw))
	var v := 0.0
	if not _novo and delta > 0.0 and _onde_estava != Vector3.INF:
		v = minf(Vector2(_pe.x - _onde_estava.x, _pe.z - _onde_estava.z).length() / delta, 6.0)
	_onde_estava = _pe
	_corre = lerpf(_corre, v + absf(_giro) * _raio, 1.0 - exp(-10.0 * delta)) if not _novo else 0.0


func _ler(esq: Skeleton3D, p: Pe, g: Transform3D, delta: float) -> void:
	p.pa = esq.get_bone_global_pose(p.pai) * esq.get_bone_pose(p.a)
	p.pb = p.pa * esq.get_bone_pose(p.b)
	p.pc = p.pb * esq.get_bone_pose(p.c)
	var bola := p.pc * p.bola
	var salto := p.pc * p.salto
	p.sobe = maxf(0.0, bola.y * _escala)
	var solto := maxf(0.0, minf(bola.y, salto.y) * _escala)
	p.cai = maxf(0.0, p.solto - solto) / maxf(delta, 0.001)
	p.solto = solto
	p.ideal_rumo = _yaw + atan2(bola.x - salto.x, bola.z - salto.z)
	var onde := g * (_deita * Vector3(bola.x, 0.0, bola.z))
	onde.y = g.origin.y
	if _segue:
		var quer := 0.0
		while quer < 0.95 and not _serve(onde.lerp(_pe, quer)):
			quer += 0.3
		p.puxa = quer if _novo else lerpf(p.puxa, quer, 1.0 - exp(-8.0 * delta))
		onde = onde.lerp(_pe, p.puxa)
	p.corre = onde.distance_to(p.ideal) / maxf(delta, 0.001)
	if _novo or delta <= 0.0 or onde.distance_squared_to(p.ideal) > 9.0:
		p.vel = Vector3.ZERO
	else:
		p.vel = p.vel.lerp((onde - p.ideal) / delta, minf(1.0, delta * 14.0))
		p.vel.y = 0.0
	p.ideal = onde


func _serve(onde: Vector3) -> bool:
	var h := _piso(onde) - _pe.y
	return h > -FUNDO and h < ALTO


func _andar(delta: float) -> void:
	if _novo:
		_novo = false
		_apoio = Vector3.ZERO
		_desce = 0.0
		_ergue = 0.0
		_espera = Vector3.ZERO
		_assentado = false
		for p in pes:
			_por(p)
			p.alto = p.sobe
			p.no_clipe = p.solto > NO_AR
			p.passo = -1.0
			p.sobra = Vector3.ZERO
			p.sobra_rumo = 0.0
			p.chao = _piso(p.aqui) if _segue else _pe.y
			_olhar_o_chao(p, 10.0)  # já nasce deitado na ladeira
	_escolher_pe(delta)
	for i in pes.size():
		var p := pes[i]
		if not p.no_clipe and p.solto > NO_AR and _pode_sair(p):
			_levar(p)  # se o outro está no passo dele, espera a vez
		var chato := false
		if p.no_clipe:
			var volta := exp(-7.0 * delta)
			p.sobra *= volta
			p.sobra_rumo *= volta
			p.aqui = p.ideal + Vector3(p.sobra.x, 0.0, p.sobra.z)
			p.rumo = p.ideal_rumo + p.sobra_rumo
			p.alto = maxf(0.0, p.sobe + p.sobra.y)
			if p.solto < POUSOU and _pode_pousar(p):
				p.no_clipe = false
				_pousou_pe(p, i)
		elif p.passo >= 0.0:
			chato = true
			_dar_passo(p, i, delta)
		else:
			chato = p.solto > NO_AR
			p.alto = move_toward(p.alto, 0.0 if chato else p.sobe, 4.0 * delta)
			# o corpo virou muito por cima dele: gira na bola, sem sair do lugar
			var torto := angle_difference(p.ideal_rumo, p.rumo)
			p.rumo = p.ideal_rumo + clampf(torto, -GIRA_PE * 1.6, GIRA_PE * 1.6)
		p.do_clipe = move_toward(p.do_clipe, 0.0 if chato else 1.0, 6.0 * delta)
		_olhar_o_chao(p, delta)


func _pode_sair(p: Pe) -> bool:
	var outro := pes[p.par]
	return not outro.no_clipe and (outro.passo < 0.0 or outro.passo > 0.9)


func _pode_pousar(_p: Pe) -> bool:
	return true


## O clipe levanta este pé, de onde ele está.
func _levar(p: Pe) -> void:
	p.no_clipe = true
	p.passo = -1.0
	p.sobra = Vector3(p.aqui.x - p.ideal.x, p.alto - p.sobe, p.aqui.z - p.ideal.z)
	p.sobra_rumo = angle_difference(p.ideal_rumo, p.rumo)


func _por(p: Pe) -> void:
	p.aqui = p.ideal
	p.rumo = p.ideal_rumo


## Passo próprio: o calcanhar sai primeiro, o pé passa por cima e pousa onde o corpo vai estar.
func _dar_passo(p: Pe, i: int, delta: float) -> void:
	p.dura = minf(p.dura, _tempo_do_passo())  # o corpo acelerou: ele também
	p.passo += delta / p.dura
	var k := minf(p.passo, 1.0)
	var s := k * k * (3.0 - 2.0 * k)
	var chega := p.dura * (1.0 - k) + 0.1
	var ate := p.ideal + (p.vel * chega).limit_length(1.6)
	p.aqui = p.de.lerp(ate, s)
	p.rumo = lerp_angle(p.de_rumo, p.ideal_rumo + clampf(_giro * chega, -0.6, 0.6), s)
	# sobe devagar e desce caindo: é uma pedra de toneladas
	var alto := smoothstep(0.0, 0.45, k) if k < 0.45 else 1.0 - pow((k - 0.45) / 0.55, 2.0)
	p.alto = alto * maxf(p.ergue, clampf(0.35 + 0.16 * p.de.distance_to(ate), 0.4, 1.0))
	p.rola = p.de_rola * pow(1.0 - k, 4.0) + sin(TAU * k) * (0.3 if k < 0.5 else 0.12)
	if p.passo >= 1.0:
		p.passo = -1.0
		_pousou_pe(p, i)


func _tempo_do_passo() -> float:
	return clampf(0.58 - 0.075 * _corre, 0.32, 0.58)


## Quem dá o próximo passo: o pé mais longe do lugar dele, se o outro estiver no chão.
func _escolher_pe(delta: float) -> void:
	var vai: Pe = null
	for p in pes:
		var outro := pes[p.par]
		_medir_falta(p, delta, FOLGA_GOLPE)
		# no pisão o corpo cai em cima do pé que desce: o de trás, com a perna no fim, já vai saindo
		var livre := not outro.no_clipe or golpe and outro.solto < outro.cai * 0.12 and p.esticada > 1.04
		if p.falta > 1.0 and p.solto <= NO_AR and (vai == null or p.falta > vai.falta) and livre and (outro.passo < 0.0 or outro.passo > 0.9):
			vai = p
	if vai != null:
		_sair(vai)


## Quanto o pé pousado precisa de um passo (`falta`: 1 = já). `folga`: até onde ele aguenta no meio de um golpe (m).
func _medir_falta(p: Pe, delta: float, folga: float) -> void:
	p.falta = 0.0
	if p.no_clipe or p.passo >= 0.0:
		p.torta = 0.0
		return
	var d := p.aqui.distance_to(p.ideal)
	if d > 8.0:  # apareceu em outro lugar
		_por(p)
		return
	var gira := absf(angle_difference(p.rumo, p.ideal_rumo))
	p.torta = p.torta + delta if (d > 0.25 or gira > 0.22) and p.vel.length_squared() < 0.3 and not golpe else 0.0
	p.falta = maxf(d / folga, gira / GIRA_GOLPE) if golpe else maxf(d / (FOLGA_PE + minf(p.vel.length() * FOLGA_VEL, 0.8)), gira / GIRA_PE)
	if p.torta > 0.4 or d > 0.25 and p.esticada > (1.05 if golpe else 1.0):  # já parou tudo: endireita; perna no fim: solta
		p.falta = maxf(p.falta, 1.01)


func _sair(p: Pe) -> void:
	p.passo = 0.0
	p.de = p.aqui
	p.de_rumo = p.rumo
	p.de_rola = p.rola
	p.ergue = 0.0
	p.dura = _tempo_do_passo()
	p.torta = 0.0


func _pousou_pe(p: Pe, i: int) -> void:
	p.torta = 0.0
	if _peso >= 1.0:
		var meia := p.bola.distance_to(p.salto) * _escala * 0.5
		pisou.emit(Vector3(p.aqui.x, p.chao, p.aqui.z) - Vector3(sin(p.rumo), 0.0, cos(p.rumo)) * meia, i)


## A altura e a inclinação do chão embaixo do pé.
func _olhar_o_chao(p: Pe, delta: float) -> void:
	if not _segue:
		p.chao = move_toward(p.chao, _pe.y, 6.0 * delta)
		p.normal = p.normal.lerp(Vector3.UP, 1.0 - exp(-10.0 * delta)).normalized()
		return
	var h := clampf(_piso(p.aqui), _pe.y - FUNDO, _pe.y + ALTO)
	var perto := _rente * clampf(1.0 - p.alto / 0.7, 0.0, 1.0)
	p.chao = lerpf(p.chao, h, 1.0 - exp(-(12.0 + _cola * p.corre + perto) * delta)) if p.no_clipe or p.passo >= 0.0 else move_toward(p.chao, h, 6.0 * delta)
	var r := p.bola.distance_to(p.salto) * _escala * 0.4
	var x := clampf(_piso(p.aqui + Vector3(r, 0, 0)) - h, -r, r) - clampf(_piso(p.aqui - Vector3(r, 0, 0)) - h, -r, r)
	var z := clampf(_piso(p.aqui + Vector3(0, 0, r)) - h, -r, r) - clampf(_piso(p.aqui - Vector3(0, 0, r)) - h, -r, r)
	var n := Vector3(-x, 2.0 * r, -z).normalized()
	var ang := Vector3.UP.angle_to(n)
	if ang > DEITA_MAX:
		n = Vector3.UP.slerp(n, DEITA_MAX / ang)
	p.normal = p.normal.lerp(n, 1.0 - exp(-(10.0 + 25.0 * clampf(1.0 - p.alto / 0.4, 0.0, 1.0)) * delta)).normalized()


# ---------------------------------------------------------------- o corpo por cima deles

## Onde o quadril fica (em `postura`): na altura do chão do pé mais baixo (andando, do lugar em que o próximo vai pisar), por
## cima da perna que segura e nunca mais longe de um pé pousado do que a perna alcança.
func _assentar(delta: float, g: Transform3D) -> void:
	var baixo := minf(pes[0].chao, pes[1].chao)
	if _segue:
		var passo := _frente * minf(_corre, 1.0) * PASSADA
		baixo = minf(baixo, minf(_piso(_pe + passo), _piso(_pe - passo)))
	baixo = clampf(baixo - g.origin.y, -FUNDO, 0.6)
	_sobe = lerpf(_sobe, baixo, 1.0 - exp(-4.0 * delta)) if _assentado else baixo
	_assentado = true
	var quer := Vector3.ZERO
	for p in pes:
		if p.passo >= 0.0 and p.passo < 0.85:
			quer = pes[p.par].aqui - g * ((pes[0].pa.origin + pes[1].pa.origin) * 0.5)
			quer.y = 0.0
			quer = (quer * APOIA).limit_length(APOIA_MAX)
	_apoio = _apoio.lerp(quer, 1.0 - exp(-7.0 * delta))
	var desl := _apoio + Vector3(0.0, _sobe, 0.0)
	var falta := 0.0
	for p in pes:
		falta = maxf(falta, _quanto_desce(p, g * p.pa.origin + desl, delta))
	_desce = clampf(falta, _desce - 1.5 * delta, _desce + 5.0 * delta)
	desl.y -= _desce
	var sobe := _quanto_sobe(g, desl)
	_ergue = minf(clampf(sobe.x, _ergue - 1.5 * delta, _ergue + 5.0 * delta), sobe.y)
	desl.y += _ergue
	quer = Vector3.ZERO
	for p in pes:
		quer += _quanto_espera(p, g * p.pa.origin + desl)
	quer = quer.limit_length(ESPERA)
	_espera = _espera.move_toward(quer, (9.0 if quer.length_squared() > _espera.length_squared() else 2.5) * delta)
	desl += _espera
	postura = Transform3D(Basis.IDENTITY, g.basis.inverse() * desl * _peso)


## Quanto o corpo precisa descer para o pé alcançar o chão dele, com a perna saindo de `raiz` (m). Antes disso, o calcanhar sobe.
func _quanto_desce(p: Pe, raiz: Vector3, delta: float) -> float:
	var toda := (p.pa.origin.distance_to(p.pb.origin) + p.pb.origin.distance_to(p.pc.origin)) * _escala
	var alcance := maxf(toda * RETA, p.pa.origin.distance_to(p.pc.origin) * _escala)
	var no_ar := p.no_clipe or p.passo >= 0.0
	if p.passo < 0.0:
		p.rola = move_toward(p.rola, 0.0, 2.5 * delta)
	if not no_ar and raiz.distance_to(_tornozelo(p, _base(p))) > alcance:
		# o calcanhar sobe o que for preciso, sem estalo
		var de := p.rola
		var ate := minf(ROLA, de + 6.5 * delta)
		for volta in 5:
			p.rola = (de + ate) * 0.5
			if raiz.distance_to(_tornozelo(p, _base(p))) > alcance:
				de = p.rola
			else:
				ate = p.rola
		p.rola = ate
	var t := _tornozelo(p, _base(p))
	p.raiz = raiz
	p.toda = toda
	p.esticada = raiz.distance_to(t) / toda
	var longe := Vector2(raiz.x - t.x, raiz.z - t.z).length_squared()
	var f := clampf(raiz.y - t.y - sqrt(maxf(0.0, alcance * alcance - longe)), 0.0, DESCE)
	return f * clampf(1.0 - p.alto / 0.6, 0.0, 1.0) if no_ar else f  # quem vem descendo já puxa o quadril


## Quanto o corpo precisa subir (m) para nenhuma perna de pé pousado dobrar além de FECHA (o joelho não fecha mais, e o pé entraria
## no chão), e quanto ele pode subir sem que uma perna chegue ao fim.
func _quanto_sobe(g: Transform3D, desl: Vector3) -> Vector2:
	var sobe := 0.0
	var pode := 9.0
	for p in pes:
		var r := g * p.pa.origin + desl
		var t := _tornozelo(p, _base(p))
		var longe := Vector2(r.x - t.x, r.z - t.z).length_squared()
		var curta := minf(p.toda * FECHA, p.pa.origin.distance_to(p.pc.origin) * _escala * 0.95)
		if longe < curta * curta and not p.no_clipe and p.passo < 0.0:
			sobe = maxf(sobe, t.y + sqrt(curta * curta - longe) - r.y)
		pode = minf(pode, t.y + sqrt(maxf(0.0, p.toda * p.toda * RETA * RETA - longe)) - r.y)
	return Vector2(sobe, maxf(0.0, pode))


## Quanto o corpo precisa voltar (m, no chão) para a perna do pé pousado, que já desceu o que podia, alcançar o lugar dele.
func _quanto_espera(p: Pe, raiz: Vector3) -> Vector3:
	if p.no_clipe or p.passo >= 0.0 or p.toda <= 0.0:
		return Vector3.ZERO
	var t := _tornozelo(p, _base(p))
	var longe := Vector3(t.x - raiz.x, 0.0, t.z - raiz.z)
	var alcance := p.toda * RETA
	var sobra := longe.length() - sqrt(maxf(0.0, alcance * alcance - (raiz.y - t.y) * (raiz.y - t.y)))
	return longe.normalized() * sobra if sobra > 0.0 else Vector3.ZERO


## O giro do pé no mundo: o do clipe, no rumo em que ele pisou, deitado no chão e com o calcanhar levantado.
func _base(p: Pe) -> Basis:
	var b := Basis(Vector3.UP, _yaw) * p.pc.basis.orthonormalized()
	if p.do_clipe < 1.0:
		b = (Basis(Vector3.UP, p.ideal_rumo) * p.chato).slerp(b, p.do_clipe)
	b = Basis(Vector3.UP, p.rumo - p.ideal_rumo) * b
	if p.rola != 0.0:
		b = Basis(Vector3.UP.cross(Vector3(sin(p.rumo), 0.0, cos(p.rumo))), p.rola) * b
	return Basis(Quaternion(Vector3.UP, p.normal)) * b


## Onde fica o tornozelo com o pé girado assim e a bola no lugar dela.
func _tornozelo(p: Pe, base: Basis) -> Vector3:
	return Vector3(p.aqui.x, p.chao + p.alto - CRAVA_PE, p.aqui.z) - base * p.bola * _escala


## Leva o tornozelo até `alvo` (espaço do esqueleto) e põe o pé em `pe`. O joelho continua dobrando para onde o clipe o dobra,
## virado só até a metade do que o pé virou.
func _dobrar_perna(esq: Skeleton3D, p: Pe, corpo: Basis, desl: Vector3, alvo: Vector3, pe: Basis) -> void:
	var a := p.pa.origin + desl
	var v := p.pb.origin - p.pa.origin
	var w := p.pc.origin - p.pb.origin
	var l1 := v.length()
	var l2 := w.length()
	var n := v.cross(w)
	if n.length() > 0.03 * l1 * l2:  # perna reta não diz para que lado o joelho dobra: fica o de antes
		p.eixo = n.normalized()
	n = p.eixo
	var u := alvo - a
	var d := clampf(u.length(), absf(l1 - l2) * 1.05, (l1 + l2) * 0.9998)
	u = u.normalized()
	var m := Basis(Vector3.UP, angle_difference(p.ideal_rumo, p.rumo) * 0.5) * n
	m = (m - u * m.dot(u)).normalized()
	var ca := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var v2 := u * (l1 * ca) + u.cross(m) * (l1 * sqrt(1.0 - ca * ca))
	var w2 := u * d - v2
	var ba := _virar_osso(v, v2, n, m) * p.pa.basis.orthonormalized()
	var bb := _virar_osso(w, w2, n, m) * p.pb.basis.orthonormalized()
	_girar(esq, p.a, corpo.orthonormalized().inverse() * ba)
	_girar(esq, p.b, ba.inverse() * bb)
	_girar(esq, p.c, bb.inverse() * pe)


func _girar(esq: Skeleton3D, osso: int, local: Basis) -> void:
	var q := local.get_rotation_quaternion()
	esq.set_bone_pose_rotation(osso, q if _peso >= 1.0 else esq.get_bone_pose_rotation(osso).slerp(q, _peso))


## O giro que leva um osso de `de` para `para` com a dobradiça do joelho indo de `n` para `m`.
static func _virar_osso(de: Vector3, para: Vector3, n: Vector3, m: Vector3) -> Basis:
	var x := de.normalized()
	var y := (n - x * n.dot(x)).normalized()
	var x2 := para.normalized()
	var y2 := (m - x2 * m.dot(x2)).normalized()
	return Basis(x2, y2, x2.cross(y2)) * Basis(x, y, x.cross(y)).transposed()
