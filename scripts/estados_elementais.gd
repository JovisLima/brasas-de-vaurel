## O que cada elemento faz em quem leva o golpe, como os males de Path of Exile 2. Só regra, só no anfitrião (ou solo).
##
## No inimigo (golpes dos jogadores): o dano de um elemento enche a medida dele; cheia, o efeito dispara.
##   fogo    em chamas: perde vida por uns segundos
##   gelo    congelado; o colosso não congela, fica mais lento
##   água    encharcado: mais lento, e raio e gelo enchem o dobro
##   raio    eletrocutado: leva mais dano, e a descarga pula para quem está perto
##   terra   abalado: tonto; o colosso demora mais a bater de novo
##   sombra  enfraquecido: machuca menos os jogadores
## Quem é do mesmo elemento não sofre o efeito. Um objeto destes por inimigo, criado no primeiro golpe (enemy.estados).
##
## No jogador (só os ataques dos colossos elementais; player.males, elemento → segundos que faltam):
##   fogo em chamas (rolar apaga) · gelo lentidão · água estamina volta devagar · raio leva mais dano ·
##   terra causa menos dano · sombra se cura pela metade
##
## O desenho vai para todas as máquinas por impactos.efeito("elemento", pos, ["estado"/"estado_j", quem, el, dura]).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Elementos = preload("res://scripts/elementos.gd")

## Dano de um elemento que enche a medida: MEDIDA × vida máxima^CURVA (≈40% da vida de um Enfumado, 11% da de um colosso),
## vezes PEDE. Os efeitos que prendem pedem CRESCE vezes mais a cada disparo no mesmo inimigo.
const MEDIDA := 1.1
const CURVA := 0.72
const PEDE := {"gelo": 1.35, "terra": 1.35, "agua": 0.8}
const CRESCE := {"gelo": 1.5, "terra": 1.5}
const ESVAZIA := 0.06  # da medida, por segundo
const MEDIDA_BONECO := 90.0

const DURA := {"fogo": 4.0, "gelo": 1.4, "agua": 6.0, "raio": 5.0, "terra": 0.9, "sombra": 5.0}
const DURA_COLOSSO := {"fogo": 4.0, "gelo": 4.0, "agua": 6.0, "raio": 5.0, "terra": 1.2, "sombra": 5.0}
const QUEIMA := 0.28          # dano total do fogo, fração da medida
const QUEIMA_COLOSSO := 0.15
const GELO_COLOSSO := 0.7     # velocidade do colosso resfriado
const AGUA_VEL := 0.85
const RAIO_LEVA := 1.15
const RAIO_PULA := 4.5        # m
const RAIO_PULO_DANO := 0.35  # da medida, em até dois vizinhos
const TERRA_ATRASA := 1.2     # s a mais até o próximo golpe do colosso
const SOMBRA_MACHUCA := 0.8

## No jogador: segundos de cada um, e quanto vale.
const NO_JOGADOR := {"fogo": 3.0, "gelo": 1.3, "agua": 5.0, "raio": 4.0, "terra": 4.0, "sombra": 5.0}
const JOGADOR_QUEIMA := 0.24  # do dano do golpe, repartido em 3 s
const JOGADOR_ESTAMINA := 0.5
const JOGADOR_LEVA := 1.2
const JOGADOR_CAUSA := 0.8
const JOGADOR_CURA := 0.5
## Os trajes de clima também seguram o elemento deles: dano e duração.
const TRAJE := {"gelo": "frio", "fogo": "calor"}
const TRAJE_DANO := 0.75
const TRAJE_DURA := 0.5

const NOMES := {
	"fogo": "Em chamas!", "gelo": "Congelado!", "agua": "Encharcado!", "raio": "Eletrocutado!", "terra": "Abalado!",
	"sombra": "Enfraquecido!",
}

var dono
var ativos := {}   # elemento → segundos que faltam
var _enche := {}   # elemento → 0 a 1
var _vezes := {}   # elemento → quanto a medida já cresceu
var _cheia := ""   # medida que o golpe de um poder acabou de encher (por)
var _queima := 0.0 # vida por segundo
var _tique := 0.0
var _de = null     # quem pôs fogo (WeakRef)


# ---------------------------------------------------------------- inimigo

## Um golpe com elemento acertou `e` (chamado por enemy.take_hit depois de descontar a vida).
static func bateu(e, el: String, dano: float, de) -> void:
	if not Elementos.existe(el) or el == e.elemento or e.health <= 0.0 or dano <= 0.0:
		return
	if de == null or not is_instance_valid(de) or not de.is_in_group("players"):
		return
	_de_quem(e)._somar(el, dano * (float(de.forca_elemental(el)) if de.has_method("forca_elemental") else 1.0), de)


## De onde vem o golpe que está ferindo agora. O Mago avisa antes de ferir (mago.ferir) e volta para COMUM no fim.
enum {COMUM, AREA, AREA_COM_EFEITO}
static var golpe := COMUM


## Põe o efeito de `el` em `e` agora, sem encher a medida (os poderes do Mago). `mais`: segundos além do normal. O raio
## posto assim só pula se o dano do mesmo golpe encheu a medida: quem lançou já escolheu os alvos.
static func por(e, el: String, de = null, mais: float = 0.0) -> void:
	if Elementos.existe(el) and el != e.elemento and e.health > 0.0:
		var s = _de_quem(e)
		s.disparar(el, de, mais, s._cheia == el)
		s._cheia = ""


static func _de_quem(e):
	if e.estados == null:
		e.estados = load("res://scripts/estados_elementais.gd").new()
		e.estados.dono = e
	return e.estados


func _medida(el: String) -> float:
	if dono.kind == "boneco":
		return MEDIDA_BONECO
	return MEDIDA * pow(float(dono.max_health), CURVA) * float(PEDE.get(el, 1.0)) * float(_vezes.get(el, 1.0))


func _somar(el: String, dano: float, de) -> void:
	var v := dano / _medida(el)
	if ativos.has("agua") and el in ["raio", "gelo"]:
		v *= 2.0
	# enquanto o efeito dura, a medida dele só chega à metade: volta logo, mas nunca emenda
	_enche[el] = minf(float(_enche.get(el, 0.0)) + v, 0.5 if ativos.has(el) else 1.0)
	if _enche[el] >= 1.0:
		_enche[el] = 0.0
		if golpe == AREA_COM_EFEITO:
			_cheia = el  # o poder põe o efeito logo depois (por): sai um só, não dois no mesmo instante
		else:
			disparar(el, de)


## Põe o efeito agora (os testes e o palco também chamam por aqui). `mais`: segundos além do normal.
func disparar(el: String, de = null, mais: float = 0.0, pula: bool = true) -> void:
	var medida := _medida(el)
	var chefe: bool = dono.is_colossus
	var dura := float((DURA_COLOSSO if chefe else DURA)[el]) + mais
	ativos[el] = dura
	_vezes[el] = float(_vezes.get(el, 1.0)) * float(CRESCE.get(el, 1.0))
	match el:
		"fogo":
			_queima = medida * (QUEIMA_COLOSSO if chefe else QUEIMA) / dura
			_tique = 1.0
			_de = weakref(de) if de != null else null
		"gelo":
			if chefe:
				dono.lentidao(dura, GELO_COLOSSO)
			else:
				dono.stun(dura, "gelo")
		"agua":
			dono.lentidao(dura, AGUA_VEL)
		"raio":
			if pula:
				_pular(medida * RAIO_PULO_DANO)
		"terra":
			if chefe:
				dono.attack_cd = maxf(dono.attack_cd, 0.0) + TERRA_ATRASA
			else:
				dono.stun(dura, "terra")
	var alto: float = 3.4 if chefe else 1.9
	if golpe == COMUM or _nome_livre(el):
		Fx.float_text(dono.global_position + Vector3(0, alto, 0), "Resfriado!" if el == "gelo" and chefe else String(NOMES[el]), Elementos.cor(el))
	_mostrar(dono.main, dono.global_position, ["estado", dono.get_instance_id(), el, dura])


## Um poder em área põe o efeito em muitos de uma vez: o nome dele aparece em um só. Conta em passos da física, que andam
## junto com o jogo também nos vídeos gravados quadro a quadro.
const NOME_ESPERA := 30  # meio segundo
static var _nome_em := {}


static func _nome_livre(el: String) -> bool:
	var agora := Engine.get_physics_frames()
	if agora - int(_nome_em.get(el, -NOME_ESPERA)) < NOME_ESPERA:
		return false
	_nome_em[el] = agora
	return true


static func _mostrar(main, pos: Vector3, a: Array) -> void:
	if main != null and is_instance_valid(main) and "impactos" in main and main.impactos != null:
		main.impactos.efeito("elemento", pos, a)


## A descarga pula para até dois inimigos por perto.
func _pular(dano: float) -> void:
	var perto: Array = []
	for e in Util.no_andar(dono.global_position, dono.get_tree().get_nodes_in_group("enemies")):
		if e != dono and float(e.health) > 0.0 and e.is_in_group("hittable"):
			var d: float = Util.flat_dist(e.global_position, dono.global_position) - float(e.hit_radius) - float(dono.hit_radius)
			if d < RAIO_PULA:
				perto.append([d, e])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	var ate: Array = []
	for par in perto.slice(0, 2):
		ate.append(par[1].global_position)
	if not ate.is_empty():
		_mostrar(dono.main, dono.global_position, ["descarga", ate])
	for par in perto.slice(0, 2):
		if is_instance_valid(par[1]):
			par[1].take_hit(dano, null, Elementos.NEUTRO)


## Quanto do dano recebido vale agora (raio).
func leva() -> float:
	return RAIO_LEVA if ativos.has("raio") else 1.0


## Quanto do dano que ele causa nos jogadores vale agora (sombra).
func machuca() -> float:
	return SOMBRA_MACHUCA if ativos.has("sombra") else 1.0


## Tempo (enemy._physics_process).
func passo(delta: float) -> void:
	for el in _enche:
		_enche[el] = maxf(0.0, float(_enche[el]) - ESVAZIA * delta)
	if ativos.is_empty():
		return
	for el in ativos.keys():
		ativos[el] = float(ativos[el]) - delta
		if ativos[el] <= 0.0:
			ativos.erase(el)
	if _queima > 0.0:
		_tique -= delta
		if _tique <= 0.0:
			_tique += 1.0
			# o golpe que derruba conta para quem pôs fogo
			var de = _de.get_ref() if _de != null else null
			var mata: bool = float(dono.health) <= _queima
			dono.take_hit(_queima, de if mata else null, Elementos.NEUTRO)
		if not ativos.has("fogo"):
			_queima = 0.0


# ---------------------------------------------------------------- jogador

## O jogador veste o traje que segura este elemento?
static func protegido(p, el: String) -> bool:
	return TRAJE.has(el) and p.main != null and p.main.has_method("protegido") and p.main.protegido(p, TRAJE[el])


## Ataque de um colosso elemental acertou o jogador: dano e o efeito do elemento (golpes_elementais._ferir).
static func ferir_jogador(p, el: String, dano: float, de) -> void:
	if not "males" in p or p.dead or p.esquiva_left > 0.0:
		p.take_damage(dano, de)  # rolando ou caído: a regra de sempre
		return
	var traje := protegido(p, el)
	if traje:
		dano *= TRAJE_DANO
	p.take_damage(dano, de)
	if p.dead or not NO_JOGADOR.has(el):
		return
	var dura := float(NO_JOGADOR[el]) * (TRAJE_DURA if traje else 1.0)
	var novo: bool = float(p.males.get(el, 0.0)) <= 0.3
	if el == "gelo":
		novo = p.slow_left <= 0.3
		p.slow_left = maxf(p.slow_left, dura)
	else:
		p.males[el] = maxf(float(p.males.get(el, 0.0)), dura)
	if el == "fogo":
		p.queima = maxf(p.queima if not novo else 0.0, dano * JOGADOR_QUEIMA / float(NO_JOGADOR["fogo"]))
	if novo:
		_mostrar(p.main, p.global_position, ["estado_j", p.peer_id, el, dura])


## Tempo dos males do jogador (player._tempo_de_status, no anfitrião ou solo).
static func passo_jogador(p, delta: float) -> void:
	if p.males.is_empty():
		return
	# rolar apaga o fogo; a corrida na névoa também
	if p.males.has("fogo") and (p.esquiva_left > 0.0 or p.mist_left > 0.0):
		p.males.erase("fogo")
	for el in p.males.keys():
		p.males[el] = float(p.males[el]) - delta
		if p.males[el] <= 0.0:
			p.males.erase(el)
	if not p.males.has("fogo"):
		p.queima_t = 0.0
		return
	p.queima_t += delta
	if p.queima_t >= 1.0:
		p.queima_t -= 1.0
		p.take_damage(p.queima)
