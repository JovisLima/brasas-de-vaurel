## Baluarte, a classe de espada e escudo. Aqui ficam o estado e as regras dela; o player.gd guarda um destes em
## `baluarte` e só chama nos momentos certos:
##   tem_escudo()    o escudo está no braço (arma de uma mão)
##   aparar()        passiva: golpe que vem da frente machuca menos (player.take_damage)
##   investir()      primeira habilidade, Investida de Escudo
##   erguer()        segunda habilidade, Muralha Viva
##   forca()/acertou() galho Lâmina: Contragolpe, Dança de Aço, Sede de Luta (player._attack e damage_mult)
## Quem decide dano, atordoar, provocar e proteção é o anfitrião (ou o jogo solo). O convidado só anda a própria
## investida; o resto chega para ele pela fotografia (foto/aplicar) e pelos visuais de HabArma.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const Escudo = preload("res://scripts/escudo.gd")
const VfxBaluarte = preload("res://scripts/vfx_baluarte.gd")

## Aparar: quanto o escudo tira do dano e o cosseno do meio-ângulo da frente (0,5 = 120° no total).
const APARO := 0.2
const FRENTE := 0.5
## Investida de Escudo: distância (m), velocidade (m/s), meia largura do atropelo, dano (vezes o da arma), tontura.
const INVESTIDA_DIST := 5.5
const INVESTIDA_VEL := 15.0
const INVESTIDA_RAIO := 1.3
const INVESTIDA_DANO := 1.2
const INVESTIDA_TONTO := 1.2
## Muralha Viva: duração, alcance da proteção, quanto protege e até onde os Enfumados são provocados; no fim, a
## pancada: raio, dano (vezes o da arma) e tontura.
const MURALHA_TEMPO := 5.0
const MURALHA_RAIO := 6.0
const MURALHA_PROTECAO := 0.35
const MURALHA_CHAMA := 10.0
const PANCADA_RAIO := 4.0
const PANCADA_DANO := 1.5
const PANCADA_TONTO := 1.2
## Contragolpe e Dança de Aço: segundos para aproveitar e quantas vezes a dança soma.
const CONTRA_TEMPO := 3.0
const DANCA_TEMPO := 3.0
const DANCA_MAX := 8
## Camada de colisão dos Enfumados: a investida passa por eles.
const CAMADA_INIMIGO := 32

var p  # player.gd
var muralha_left := 0.0
var contra_left := 0.0
var danca_left := 0.0
var danca := 0
var _tique := 0.0
var _faisca_ms := -1000
## Investida em andamento, neste computador (movimento) e no anfitrião (atropelo).
var investindo := false
var _mascara := 0
var _inv_de := Vector3.ZERO
var _inv_dist := 0.0
var _inv_vel := INVESTIDA_VEL
var _inv_preso := 0.0
var _varre_t := -1.0
var _varre_de := Vector3.ZERO
var _varre_dir := Vector3.FORWARD
var _varre_dist := 0.0
var _varridos: Array = []


func _init(quem) -> void:
	p = quem


func tem_escudo() -> bool:
	return Escudo.no_braco(p.oficio, p.weapon_id)


func cor() -> Color:
	return Game.OFICIOS[Escudo.CLASSE]["cor"]


# ---------------------------------------------------------------- aparar

## Parte do dano que o escudo segura pela frente.
func aparo() -> float:
	return APARO + p.talento("bloqueio")


## Devolve quanto do `dano` passa pelo escudo. `de` é quem bateu (null = névoa, frio, queda: não dá para aparar).
func aparar(dano: float, de) -> float:
	if dano <= 0.0 or de == null or not is_instance_valid(de) or not tem_escudo() or p.montado or p.escalando:
		return dano
	var para: Vector3 = (de.global_position - p.global_position) * Vector3(1, 0, 1)
	if para.length() > 0.2 and p.facing.dot(para.normalized()) < FRENTE:
		return dano
	if p.talento("contragolpe") > 0.0:
		contra_left = CONTRA_TEMPO
	var agora := Time.get_ticks_msec()
	if agora - _faisca_ms > 250:
		_faisca_ms = agora
		HabArma.visual(p.main, ["aparo", p.global_position, 1.0, cor(), 0.0, p.facing], true)
	if p.talento("espinhos") > 0.0 and de.is_in_group("enemies") and para.length() - float(de.hit_radius) < 3.5:
		de.take_hit(p.talento("espinhos"), p)
	return dano * (1.0 - aparo())


# ---------------------------------------------------------------- Investida de Escudo

func distancia() -> float:
	return INVESTIDA_DIST + p.talento("investida_longe")


## O avanço, no computador de quem joga: reto para onde olha, atravessando os Enfumados. Quem encerra é a distância
## (passo), porque ladeira atrasa o avanço; o tempo tem folga.
## O Passo do Eco (armas_elementais.gd) anda do mesmo jeito, com a distância e a velocidade dele.
func investir(dist: float = 0.0, vel: float = INVESTIDA_VEL) -> void:
	_inv_de = p.global_position
	_inv_dist = dist if dist > 0.0 else distancia()
	_inv_vel = vel
	_inv_preso = 0.0
	var dur := _inv_dist / vel
	p.dash_dir = p.facing
	p.dash_left = dur * 1.7
	p.dash_vel = vel
	p.dash_cd = maxf(p.dash_cd, dur)
	if not investindo:
		_mascara = p.collision_mask
	investindo = true
	p.collision_mask = _mascara & ~CAMADA_INIMIGO


## Anfitrião ou solo: o atropelo corre junto pela mesma linha e pega cada inimigo uma vez.
func atropelar() -> void:
	_varre_t = 0.0
	_varre_de = p.global_position
	_varre_dir = p.facing
	_varre_dist = distancia()
	_varridos.clear()
	HabArma.visual(p.main, ["investida", p.global_position, _varre_dist, cor(), _varre_dist / INVESTIDA_VEL, p.facing], true)


func _varrer(delta: float) -> void:
	_varre_t += delta
	var andou := minf(_varre_t * INVESTIDA_VEL, _varre_dist)
	var fim: bool = _varre_t * INVESTIDA_VEL >= _varre_dist
	if not p.remoto:
		# neste computador o atropelo vai onde ele estiver e para com ele (parede, ladeira)
		andou = clampf((p.global_position - _varre_de).dot(_varre_dir), 0.0, _varre_dist) + 0.6
		fim = not investindo
	var ate := _varre_de + _varre_dir * andou
	var dano: float = ArmasDeClasse.dano(p.weapon_id) * p.damage_mult() * INVESTIDA_DANO * (1.0 + p.talento("investida_dano"))
	for e in Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")):
		if e in _varridos or Util.dist_linha(e.global_position, _varre_de, ate) > INVESTIDA_RAIO + float(e.hit_radius):
			continue
		_varridos.append(e)
		HabArma.visual(p.main, ["escudada", e.global_position, 1.0, cor(), 0.0], true)
		e.take_hit(dano, p)
		if not is_instance_valid(e) or e.health <= 0.0:
			continue
		e.stun(INVESTIDA_TONTO, Escudo.CLASSE)
		if not e.is_colossus:
			# para a frente e para o lado, saindo do caminho
			var lado: Vector3 = (e.global_position - _varre_de) * Vector3(1, 0, 1)
			lado -= _varre_dir * lado.dot(_varre_dir)
			e.knockback = (_varre_dir + lado.normalized() * 0.8).normalized() * 9.0
			if p.talento("investida_provoca") > 0.0:
				_provocar(e, p.talento("investida_provoca"))
	if fim:
		_varre_t = -1.0
		if not _varridos.is_empty() and not p.remoto:
			Fx.shake(0.3)


func _provocar(e, tempo: float) -> void:
	e.target = p
	e.retarget_cd = tempo


# ---------------------------------------------------------------- Muralha Viva

func alcance() -> float:
	return MURALHA_RAIO + p.talento("muralha_raio")


## Anfitrião ou solo: começa a Muralha Viva.
func erguer() -> void:
	muralha_left = MURALHA_TEMPO + p.talento("muralha_tempo")
	_tique = 0.0
	HabArma.visual(p.main, ["muralha_viva", p.global_position, alcance(), cor(), muralha_left], true)


func _segurar_muralha(delta: float) -> void:
	muralha_left -= delta
	_tique -= delta
	if _tique <= 0.0:
		_tique = 0.4
		for q in HabArma.aliados(p, alcance()):
			q.protecao = maxf(q.protecao, MURALHA_PROTECAO) if q.protecao_left > 0.0 else MURALHA_PROTECAO
			q.protecao_left = maxf(q.protecao_left, 0.7)
		for e in Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")):
			if not e.is_colossus and String(e.get("bicho")) == "" and Util.flat_dist(e.global_position, p.global_position) < MURALHA_CHAMA:
				_provocar(e, 1.0)
	if muralha_left > 0.0:
		return
	muralha_left = 0.0
	HabArma.visual(p.main, ["pancada_escudo", p.global_position, PANCADA_RAIO, cor(), 0.0], true)
	if not p.remoto:
		Fx.shake(0.45)
	var dano: float = ArmasDeClasse.dano(p.weapon_id) * p.damage_mult() * PANCADA_DANO
	for e in Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")):
		if Util.flat_dist(e.global_position, p.global_position) - float(e.hit_radius) > PANCADA_RAIO:
			continue
		e.take_hit(dano, p)
		if is_instance_valid(e) and e.health > 0.0:
			e.stun(PANCADA_TONTO, Escudo.CLASSE)


# ---------------------------------------------------------------- galho Lâmina

## Quanto o dano do jogador sobe pela Dança de Aço (vale para tudo o que ele causa).
func forca() -> float:
	return 1.0 + p.talento("danca") * danca if danca_left > 0.0 else 1.0


## Contragolpe: o próximo golpe depois de aparar.
func contragolpe() -> float:
	return 1.0 + p.talento("contragolpe") if contra_left > 0.0 else 1.0


## Um golpe da arma acertou `alvos`, com `dano` em cada um.
func acertou(alvos: Array, dano: float) -> void:
	if contra_left > 0.0 and p.talento("contragolpe") > 0.0:
		contra_left = 0.0
		Fx.float_text(p.global_position + Vector3(0, 2.2, 0), "Contragolpe!", Color(1.0, 0.82, 0.45))
	if p.talento("danca") > 0.0:
		danca = mini(DANCA_MAX, danca + 1)
		danca_left = DANCA_TEMPO
	if p.talento("roubo") > 0.0 and not p.main.sem_cura_clima(p):
		p.receber_cura(dano * mini(alvos.size(), 3) * p.talento("roubo"))


# ---------------------------------------------------------------- a cada passo

## Movimento e pose, no computador de quem joga e nos personagens dos outros.
func passo() -> void:
	if not investindo:
		return
	# parede na frente: não fica correndo no lugar
	var vel: float = p.get_real_velocity().dot(p.dash_dir)
	_inv_preso = _inv_preso + p.get_physics_process_delta_time() if vel < _inv_vel * 0.2 else 0.0
	if (p.global_position - _inv_de).dot(p.dash_dir) >= _inv_dist - 0.2 or _inv_preso > 0.1:
		p.dash_left = 0.0
	if p.dash_left <= 0.0:
		investindo = false
		p.collision_mask = _mascara
		p.dash_vel = 0.0
		if _inv_vel > INVESTIDA_VEL:
			# o relâmpago do Passo do Eco para onde o corte acaba, sem escorregar mais 2 m
			p.velocity = Vector3(p.dash_dir.x * 4.0, p.velocity.y, p.dash_dir.z * 4.0)


## O que o corpo mostra ("" = guarda comum); os outros jogadores recebem isto pela animação (player.anim_atual).
func guarda() -> String:
	if p.dead or not tem_escudo():
		return ""
	if investindo:
		return "investida"
	return "muralha" if muralha_left > 0.0 else ""


## Contadores, no anfitrião (ou solo).
func contar(delta: float) -> void:
	contra_left -= delta
	danca_left -= delta
	if danca_left <= 0.0:
		danca = 0
	if _varre_t >= 0.0:
		_varrer(delta)
	if muralha_left > 0.0:
		_segurar_muralha(delta)


## Caiu, renasceu ou trocou de classe: nada continua.
func parar() -> void:
	muralha_left = 0.0
	contra_left = 0.0
	danca_left = 0.0
	danca = 0
	_varre_t = -1.0
	VfxBaluarte.soltar(p)
	if investindo:
		p.dash_left = 0.0
		passo()


# ---------------------------------------------------------------- coop

func ativo() -> bool:
	return maxf(muralha_left, maxf(contra_left, danca_left)) > 0.0


func foto() -> Array:
	return [muralha_left, contra_left, danca_left, danca]


func aplicar(f: Array) -> void:
	var tem := f.size() >= 4
	muralha_left = float(f[0]) if tem else 0.0
	contra_left = float(f[1]) if tem else 0.0
	danca_left = float(f[2]) if tem else 0.0
	danca = int(f[3]) if tem else 0
