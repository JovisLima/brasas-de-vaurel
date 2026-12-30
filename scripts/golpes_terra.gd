## O golpe de cada terra: veteranos e grandes (Capitão, entes, golens, Ieti) de longe da vila batem com o elemento de lá.
## Os grandes têm a versão completa; os veteranos, a curta. Tudo aparece antes no chão, do tamanho exato, e rolar atravessa:
##   bosque, pedreira (terra)   o chão salta em volta dele; o grande bate duas vezes, em anéis (entre onde já bateu)
##   canion (raio)              raios em você e dos lados
##   charco, salinas (agua)     jatos nos seus calcanhares, um atrás do outro (não pare)
##   gelo                       lanças que caem em volta e por último em você
##   cinzas (fogo)              erupções que correm dele até você e passam (saia para o lado)
##   campina (sombra)           garras que fecham em você; só depois do dia Perigo.VETERANO_SINO
##
## Filho do main, só no anfitrião (ou solo). O desenho é o dos colossos elementais (impactos.efeito "elemento" →
## vfx_elementos.gd) e vai para todas as máquinas com as mesmas medidas da conta. Um golpe que já apareceu no chão bate
## mesmo que quem o soltou tenha caído.
extends Node

const Util = preload("res://scripts/util.gd")
const Estados = preload("res://scripts/estados_elementais.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

## De quão longe ele usa (o de terra sai em volta do corpo: só de perto) e segundos até usar de novo.
const ALCANCE := 9.5
const ALCANCE_TERRA := 4.2
const DESCANSO := [9.0, 13.0]
## Num acampamento cheio eles se revezam: entre dois golpes a menos de BANDO metros passa pelo menos VEZ s.
const VEZ := 2.2
const BANDO := 26.0
## Pedaços do mesmo golpe que pegam quase juntos no mesmo jogador contam uma vez só.
const RESPIRO := 0.4
## Dano de cada pedaço, como fração do dano de quem bate.
const FORCA := {"terra": 1.1, "raio": 0.85, "agua": 0.8, "gelo": 0.8, "fogo": 0.85, "sombra": 1.0}

var main
var _t := 0.0
var _agenda: Array = []    # [quando, Callable]
var _ultimos: Array = []   # [quando, onde]: os golpes de há pouco, para o revezamento
var _levou := {}           # jogador -> quando apanhou por último


func _physics_process(delta: float) -> void:
	_t += delta
	var i := 0
	while i < _agenda.size():
		if _t >= float(_agenda[i][0]):
			var faz: Callable = _agenda[i][1]
			_agenda.remove_at(i)
			faz.call()
		else:
			i += 1


## `e` quer usar o golpe da terra dele em `alvo`. Devolve quantos segundos ele fica plantado (0 = agora não).
func usar(e, alvo) -> float:
	var el: String = e.golpe_terra
	var aqui: Vector3 = e.global_position
	var dist := Util.flat_dist(alvo.global_position, aqui)
	if dist > (ALCANCE_TERRA if el == "terra" else ALCANCE) or absf(alvo.global_position.y - aqui.y) > Util.ANDAR:
		return 0.0
	_ultimos = _ultimos.filter(func(u): return _t - float(u[0]) < VEZ)
	for u in _ultimos:
		if Util.flat_dist(u[1], aqui) < BANDO:
			return 0.0
	_ultimos.append([_t, aqui])
	var grande: bool = e.veterano == ""
	var dano: float = e.damage * float(FORCA[el])
	# a agenda guarda os dois por weakref: qualquer um pode sumir antes da hora
	var de: WeakRef = weakref(e)
	var em: WeakRef = weakref(alvo)
	match el:
		"terra":
			_bate(de, aqui, el, ["pancada", 0.0, 3.3, 1.0], 3.3, 1.0, dano)
			if grande:
				_bate(de, aqui, el, ["pancada", 3.3, 6.4, 1.7], 6.4, 1.7, dano, 3.3)
			return 1.8 if grande else 1.1
		"raio":
			var q := _lado(alvo, aqui)
			for k in [0.0, 2.9, -2.9] if grande else [0.0]:
				_bate(de, alvo.global_position + q * k, el, ["raio", 1.7, 0.95, 0.5], 1.7, 0.95, dano)
			if grande:
				_depois(0.7, func() -> void: _no_alvo(de, em, el, ["raio", 1.7, 0.85, 0.5], 1.7, 0.85, dano))
			return 1.4
		"agua":
			for k in 3 if grande else 1:
				_depois(0.55 * k, func() -> void: _no_alvo(de, em, el, ["geiser", 1.9, 0.9], 1.9, 0.9, dano))
			return 1.6 if grande else 1.0
		"gelo":
			var volta := randf() * TAU
			var n := 5 if grande else 2
			for k in n:
				var a := volta + TAU * k / n
				var p: Vector3 = alvo.global_position + Vector3(cos(a), 0, sin(a)) * (3.0 if grande else 2.4)
				_depois(0.09 * k, func() -> void: _bate(de, p, el, ["lanca", 1.5, 0.9, 0.8], 1.5, 0.9, dano))
			_depois(0.55, func() -> void: _no_alvo(de, em, el, ["lanca", 1.6, 0.9, 0.9], 1.6, 0.9, dano))
			return 1.5
		"fogo":
			var rumo: Vector3 = alvo.global_position - aqui
			rumo.y = 0.0
			rumo = rumo.normalized() if rumo.length() > 0.1 else Vector3.FORWARD
			var n := 4 if grande else 2
			# a segunda cai em você; a do grande continua para além
			for k in n:
				var p: Vector3 = aqui + rumo * (dist + 3.2 * (k - 1))
				if k == 0 and dist < 3.2:
					p = aqui
				_depois(0.28 * k, func() -> void: _bate(de, p, el, ["erupcao", 1.9, 0.95, 0.6], 1.9, 0.95, dano))
			return 1.5
		"sombra":
			for k in 2 if grande else 1:
				_depois(0.8 * k, func() -> void: _no_alvo(de, em, el, ["garras", 2.1, 0.9], 2.1, 0.9, dano))
			return 1.3
	return 0.0


## Para o lado de quem olha de `de` para o alvo.
func _lado(alvo, de: Vector3) -> Vector3:
	var d: Vector3 = alvo.global_position - de
	return Vector3(-d.z, 0, d.x).normalized() if Vector2(d.x, d.z).length() > 0.1 else Vector3.RIGHT


func _depois(quando: float, faz: Callable) -> void:
	if quando <= 0.0:
		faz.call()
	else:
		_agenda.append([_t + quando, faz])


## Nos pés do alvo, onde ele estiver agora. Quem já fugiu para longe, ou cujo atacante caiu, não é mais perseguido.
func _no_alvo(de: WeakRef, em: WeakRef, el: String, desenho: Array, raio: float, tempo: float, dano: float) -> void:
	var e = de.get_ref()
	var alvo = em.get_ref()
	if e != null and alvo != null and not alvo.dead and Util.flat_dist(alvo.global_position, e.global_position) < ALCANCE + 4.0:
		_bate(de, alvo.global_position, el, desenho, raio, tempo, dano)


## Um golpe avisado no chão para quem não usa o da terra (bicho_fundo.gd): os mesmos números do `_bate`.
func bater(e, onde: Vector3, el: String, desenho: Array, raio: float, tempo: float, dano: float, ri: float = 0.0, efeito := "elemento") -> void:
	_bate(weakref(e), onde, el, desenho, raio, tempo, dano, ri, efeito)


## Marca o chão agora e fere, daqui a `tempo`, quem estiver na roda (ou no anel, com `ri`).
func _bate(de: WeakRef, onde: Vector3, el: String, desenho: Array, raio: float, tempo: float, dano: float, ri: float = 0.0, efeito := "elemento") -> void:
	if not main.masmorra.no_fundo(onde) and (main.masmorra.dentro(onde) or main.relevo.no_mar(onde, 0.5)):
		return
	onde.y = main.altura(onde)
	main.impactos.efeito(efeito, onde, desenho)
	_depois(tempo, func() -> void:
		var quem = de.get_ref()
		for p in Util.no_andar(onde, get_tree().get_nodes_in_group("players")):
			var d := Util.flat_dist(p.global_position, onde)
			if p.dead or d > raio + float(p.hit_radius) or d < ri - float(p.hit_radius) * 0.5:
				continue
			if p.esquiva_left <= 0.0:
				if _t - float(_levou.get(p.get_instance_id(), -9.0)) < RESPIRO:
					continue
				_levou[p.get_instance_id()] = _t
			Estados.ferir_jogador(p, el, dano, quem))
