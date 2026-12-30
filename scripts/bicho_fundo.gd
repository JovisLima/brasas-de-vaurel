## Inimigos e chefes das Fendas Profundas: o que cada um faz além de andar e bater (o resto é do enemy.gd). A lógica roda no
## anfitrião; os desenhos saem por fendas_profundas.gd (`mostrar`) e o que muda a figura dele vai em `modo`.
##   Sineiro        viu alguém, acorda o bando da plataforma
##   Arrasta        gancho em linha reta que puxa (saia da faixa)
##   Isca-Pálida    fica escondida atrás de uma luz que parece orbe, até alguém chegar perto
##   Porteiro       a frente é porta: quase não sente; as costas são o ponto fraco, e ele vira devagar
##   Cicatriz       ao cair, racha em duas menores
##   Coro           fica longe e canta: quem ouve bate mais forte e se cura. Bater forte ou atordoar corta o canto
##   Vaza-Bronze    joga metal derretido, que fica no chão queimando
##   Sineta         foge para longe e toca: o andar inteiro ouve. Derrube antes
##   Enguia         mora embaixo da beira: sobe perto de você, luta e mergulha
##   Carcereiro     algema de longe: quem for pego anda devagar
##   Vidreiro       sopra bolhas de vidro em volta dos outros, que seguram o dano até quebrar; de longe cospe vidro derretido
## Os chefes dos andares 1 a 4 são os grandes deles; o do 5 é o da terra onde a Fenda abriu.
extends "res://scripts/enemy.gd"

const Planta = preload("res://scripts/fundo_planta.gd")
const Orbe = preload("res://scripts/orbe_vfx.gd")

## `modo`: 0 à vista, 1 escondido.
const ESCONDIDO := 1
## Quem começa a luta escondido.
const ESCONDEM := ["isca_palida", "enguia"]
## A frente deles segura quase tudo; as costas levam mais.
const PORTAS := ["porteiro_bronze", "porteiro_rei"]
const PORTA_SEGURA := 0.25
const PORTA_COSTAS := 1.4
const CHEFES := {"sineiro_mor": "O Sineiro-Mor", "isca_mae": "A Mãe das Iscas", "porteiro_rei": "O Porteiro-Rei", "cicatriz_velha": "A Cicatriz Velha",
	"guardiao": "O Guardião da Fenda", "besouro_raiz": "O Besouro-Raiz", "escoria": "A Escória Viva", "escorpiao_sal": "O Escorpião de Sal-Gema",
	"sapo_badalo": "O Sapo-Badalo"}
## Rapidez com que os pesados viram (rad/s): dá para chegar nas costas.
const GIRO := {"porteiro_bronze": 1.5, "porteiro_rei": 1.2, "vaza_bronze": 2.2}
## Até onde (m, do lugar dele) persegue; e até onde enxerga quem está na mesma plataforma.
const CORDA := 34.0
const VE_NA_SALA := 17.0
const ALERTA := 10.0
## Segundos entre um golpe especial e outro.
const ESPECIAL := {"arrasta_corrente": [6.0, 9.0], "porteiro_bronze": [8.0, 11.0], "vaza_bronze": [5.0, 7.0], "sineta": [12.0, 15.0], "coro_fundo": [8.0, 11.0],
	"vidreiro": [9.0, 12.0], "carcereiro": [6.5, 9.0], "enguia": [6.0, 8.0], "sineiro_mor": [6.0, 8.0], "isca_mae": [8.0, 11.0],
	"porteiro_rei": [6.5, 8.5], "cicatriz_velha": [7.0, 9.0]}
const GANCHO := 9.5
const GANCHO_MEIA := 0.75
const CANTO_RAIO := 11.0
const VIDRO := 0.35
const VIDRO_DURA := 9.0
const ISCA_PERTO := 4.4

var sala := -1
var alerta_left := 0.0
var vidro := 0.0
var _vidro_left := 0.0
var _especial_cd := 0.0
var _gesto := ""       # golpe especial em preparo ("" = nenhum)
var _gesto_left := 0.0
var _gesto_faz := Callable()
var _recuo := 0.0
var _recuo_cd := 0.0
var _rumo_cd := 0.0
var _passo_seguinte := Vector3.INF
var _embaixo := 0.0
var _metades := 0
var _fechado := 0.0
var _luz: Node3D


func _ready() -> void:
	super()
	_especial_cd = 0.0 if kind == "sineta" else randf_range(1.5, 4.0)
	if main == null or fundo() == null:
		return
	if kind in ESCONDEM and not Rede.cliente():
		modo = ESCONDIDO
	if modo == ESCONDIDO:
		visual.visible = false
		collision_layer = 0
		_acender_isca()


## O nó que cuida da descida (null nas cenas de foto e no jogo base).
func fundo():
	return main.masmorra.profundas if main != null and main.get("masmorra") != null and main.masmorra != null else null


func eh_chefe() -> bool:
	return CHEFES.has(kind) or super()


func boss_info() -> Dictionary:
	return {"nome": CHEFES.get(kind, ""), "kind": kind, "elemento": elemento, "variante": "", "vida": health, "max": max_health,
		"fase": 2 if health < max_health * 0.5 else 1, "fases": 2, "concha": false, "extra": ""}


# ---------------------------------------------------------------- por onde anda e quem persegue

## Viu, ouviu ou apanhou: por um tempo persegue de longe.
func despertar(alvo: Node3D = null) -> void:
	alerta_left = maxf(alerta_left, ALERTA)
	retarget_cd = 0.0
	if alvo != null and not _alive(target):
		target = alvo


func _pick_target() -> Node3D:
	var f = fundo()
	if f == null:
		return super()
	var melhor: Node3D = null
	var melhor_d := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or not f.dentro(p.global_position):
			continue
		var d := Util.flat_dist(p.global_position, global_position)
		var ve := aggro_range
		if alerta_left > 0.0:
			ve = 70.0
		elif Util.flat_dist(p.global_position, home) > CORDA:
			continue
		elif f.sala_de(p.global_position) == sala:
			ve = maxf(ve, 40.0 if eh_chefe() else VE_NA_SALA)
		if d < ve and d < melhor_d:
			melhor = p
			melhor_d = d
	if melhor != null and not _alive(target):
		_viu(melhor)
	return melhor


func _viu(alvo: Node3D) -> void:
	if kind == "sineiro_afundado" and alerta_left <= 0.0:
		fundo().chamar(global_position, sala, alvo)
	alerta_left = maxf(alerta_left, 3.0)


## O caminho até `dest` pelas plataformas e pontes; os que lutam de longe trocam o destino antes.
func _subida(dest: Vector3) -> Vector3:
	var f = fundo()
	if f == null or f.planta.is_empty():
		return super(dest)
	return _por_onde(_quer_ir(dest), dest)


func _para_casa() -> Vector3:
	var f = fundo()
	if f == null or f.planta.is_empty() or Util.flat_dist(global_position, home) < 3.0:
		return home
	var q := _por_onde(home, home)
	var d := q - global_position
	d.y = 0.0
	return q if d.length() > 1.6 else global_position + d.normalized() * 2.0


func _por_onde(quer: Vector3, dest: Vector3) -> Vector3:
	var f = fundo()
	var o: Vector3 = f.CENTRO
	if Planta.zona(f.planta, global_position - o) == Planta.zona(f.planta, quer - o):
		_rumo_cd = 0.0
		return quer
	if _rumo_cd <= 0.0 or _passo_seguinte == Vector3.INF:
		_rumo_cd = 0.25
		_passo_seguinte = Planta.proximo(f.planta, global_position - o, quer - o)
	if Util.flat_dist(_passo_seguinte + o, quer) < 0.05:
		return dest if quer == dest else quer
	return _passo_seguinte + o


## Para onde ele quer ir, dado onde está o alvo.
func _quer_ir(dest: Vector3) -> Vector3:
	if kind == "sineta" and _especial_cd <= 0.0:
		return _longe_de(dest)
	if kind in ["coro_fundo", "vidreiro"]:
		if _recuo <= 0.0 and _recuo_cd <= 0.0 and Util.flat_dist(dest, global_position) < 4.5:
			_recuo = 1.5
			_recuo_cd = 5.0
		if _recuo > 0.0:
			return _longe_de(dest)
	return dest


## O lado da plataforma dele mais longe de `de`.
func _longe_de(de: Vector3) -> Vector3:
	var f = fundo()
	var s: Dictionary = f.planta["salas"][maxi(0, f.sala_de(global_position))]
	var meio: Vector3 = f.CENTRO + s["meio"]
	var d := meio - de
	d.y = 0.0
	if d.length() < 0.5:
		d = global_position - de
		d.y = 0.0
	return meio + d.normalized() * (float(s["raio"]) - 3.0)


# ---------------------------------------------------------------- a cada passo (anfitrião)

func _physics_process(delta: float) -> void:
	var f = fundo()
	if f == null or f.planta.is_empty():
		super(delta)
		return
	alerta_left -= delta
	_rumo_cd -= delta
	_recuo -= delta
	_recuo_cd -= delta
	if modo == ESCONDIDO:
		_no_escuro(delta)
		return
	var olhava := visual.rotation.y
	super(delta)
	if health <= 0.0 or not is_inside_tree():
		return
	if global_position.y < f.CENTRO.y - 2.5:
		# empurrado para o abismo: volta para a beira (chefe não se derrota assim)
		global_position = f.chao_perto(global_position) + Vector3(0, 0.3, 0)
		velocity = Vector3.ZERO
	if vidro > 0.0:
		_vidro_left -= delta
		if _vidro_left <= 0.0:
			vidro = 0.0
	_fechado -= delta
	if GIRO.has(kind):
		visual.rotation.y = rotate_toward(olhava, visual.rotation.y, float(GIRO[kind]) * delta)
	if _gesto != "":
		if stun_left > 0.0:
			_cortar()
			return
		_gesto_left -= delta
		if _gesto_left <= 0.0:
			var faz := _gesto_faz
			_gesto = ""
			_gesto_faz = Callable()
			faz.call()
		return
	_especial_cd -= delta
	if _especial_cd <= 0.0 and ESPECIAL.has(kind) and stun_left <= 0.0 and windup_left <= 0.0 and parado_left <= 0.0 and bote_left <= 0.0 \
			and _alive(target) and target.is_in_group("players"):
		if _especial(f):
			var e: Array = ESPECIAL[kind]
			_especial_cd = randf_range(e[0], e[1])


## Planta os pés, toca o clipe `clipe` por `dura` s e, depois de `solta` s, chama `faz`.
func _preparar(nome: String, clipe: String, dura: float, solta: float, faz: Callable) -> void:
	_gesto = nome
	_gesto_left = solta
	_gesto_faz = faz
	parado_left = maxf(parado_left, dura)
	acao_left = maxf(acao_left, dura)
	attack_cd = maxf(attack_cd, dura + 0.3)
	main.ordem.gesto(self, clipe, dura)


func _cortar() -> void:
	_gesto = ""
	_gesto_faz = Callable()
	parado_left = 0.0
	acao_left = 0.0


func _especial(f) -> bool:
	var ate: Vector3 = target.global_position - global_position
	ate.y = 0.0
	var d := ate.length()
	match kind:
		"arrasta_corrente":
			if d < 3.2 or d > GANCHO or not Planta.caminho_reto(f.planta, global_position - f.CENTRO, target.global_position - f.CENTRO):
				return false
			var ponta := global_position + ate.normalized() * GANCHO
			f.mostrar("mira", global_position, [ponta, GANCHO_MEIA, 0.75])
			_preparar("gancho", "atacar", 1.15, 0.75, _gancho.bind(global_position, ponta))
		"porteiro_bronze":
			if d > 4.0:
				return false
			_fechado = 1.6
			_preparar("fechar", "fechar", 1.5, 0.45, func() -> void: _pancada(3.4, 1.0))
		"vaza_bronze":
			if d > 11.0:
				return false
			_preparar("concha", "atacar", 1.1, 0.55, _entornar)
		"sineta":
			# chegou longe o bastante, ou está sem saída: toca
			if d < 7.0 and Util.flat_dist(global_position, _longe_de(target.global_position)) > 2.0:
				return false
			_tocar(3)
		"coro_fundo":
			if d < 3.0 or f.aliados(global_position, CANTO_RAIO, self).is_empty():
				return false
			f.mostrar("canto", global_position, [CANTO_RAIO, 2.2])
			_preparar("canto", "cantar", 2.4, 2.1, _cantar)
		"vidreiro":
			if f.aliados(global_position, 12.0, self).is_empty():
				return false
			_preparar("vidro", "soprar", 2.2, 1.2, _dar_vidro)
		"carcereiro":
			if d < 2.4 or d > 9.0:
				return false
			var onde: Vector3 = target.global_position
			f.mostrar("cerco", onde, [1.7, 0.9])
			_preparar("algema", "prender", 1.2, 0.9, _prender.bind(onde))
		"enguia":
			_preparar("mergulho", "mergulhar", 0.8, 0.75, _mergulhar)
		"sineiro_mor":
			if health < max_health * (0.66 - 0.33 * _metades) and _metades < 2:
				_metades += 1
				_preparar("chamado", "atacar", 1.6, 0.9, func() -> void:
					f.mostrar("alarme", global_position, [14.0])
					f.reforco("sineiro_afundado", 2 + f.gente_embaixo(), sala))
				return true
			_preparar("badalada", "atacar", 1.6, 0.35, func() -> void:
				_pancada(4.8, 0.9)
				_pancada(8.6, 1.6, 4.8)
				_pancada(12.6, 2.3, 8.6))
		"isca_mae":
			_preparar("sumir", "atacar", 0.7, 0.6, _virar_iscas)
		"porteiro_rei":
			if d > 5.5:
				return false
			_fechado = 2.4
			_preparar("fechar", "fechar", 2.2, 0.5, func() -> void:
				_pancada(4.2, 0.9)
				_pancada(7.6, 1.6, 4.2))
		"cicatriz_velha":
			if health < max_health * (0.66 - 0.33 * _metades) and _metades < 2:
				_metades += 1
				_preparar("rachar", "atacar", 1.3, 0.7, func() -> void:
					f.mostrar("racha", global_position, [])
					for i in 2:
						f.nascer("cicatriz_filhote", global_position + Vector3(2.0 - 4.0 * i, 0, 0.5), sala).despertar(target))
				return true
			_preparar("ferida", "atacar", 1.2, 0.4, _abrir_ferida)
	return true


## Roda no chão que avisa e bate; `ri` > 0 faz um anel (dentro dele não pega).
func _pancada(raio: float, tempo: float, ri: float = 0.0) -> void:
	main.golpes_terra.bater(self, global_position, "terra", ["badalada", [ri, raio, tempo]], raio, tempo, damage * 1.1, ri, "fundo")


func _gancho(de: Vector3, ponta: Vector3) -> void:
	var f = fundo()
	var pego = null
	var perto := INF
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.esquiva_left > 0.0 or absf(p.global_position.y - de.y) > Util.ANDAR:
			continue
		var d := Util.flat_dist(p.global_position, de)
		if d < perto and Util.dist_linha(p.global_position, de, ponta) < GANCHO_MEIA + float(p.hit_radius):
			perto = d
			pego = p
	f.mostrar("gancho", de, [pego.global_position if pego != null else ponta, pego.peer_id if pego != null else 0])
	if pego != null:
		pego.take_damage(damage * 0.6, self)
		attack_cd = 0.7


func _entornar() -> void:
	if not _alive(target):
		return
	var f = fundo()
	var onde: Vector3 = target.global_position + Vector3(target.velocity.x, 0, target.velocity.z) * 0.35
	if not Planta.tem_chao(f.planta, onde - f.CENTRO):
		onde = target.global_position
	var de := global_position + Vector3(0, 1.8, 0)
	var cor := Color(1.0, 0.55, 0.16)
	var dano := damage
	desenhar_cuspe(main, de, onde + Vector3(0, 0.1, 0), cor, func() -> void:
		f.poca(onde, 2.2, 7.0, dano * 0.3)
		for p in f.vivos():
			if Util.flat_dist(p.global_position, onde) < 2.2 + float(p.hit_radius):
				EstadosElementais.ferir_jogador(p, "fogo", dano * 0.7, null))
	if Rede.host():
		Rede.a_todos(&"efeito", ["cuspe", de, [onde + Vector3(0, 0.1, 0), cor]])


## A Sineta bate o sino `vezes`; no fim o andar inteiro sabe onde você está.
func _tocar(vezes: int) -> void:
	fundo().mostrar("toque", global_position, [])
	_preparar("alarme", "alarme", 0.75, 0.7, func() -> void:
		if vezes > 1:
			_tocar(vezes - 1)
			return
		fundo().mostrar("alarme", global_position, [20.0])
		fundo().alarme(self))


func _cantar() -> void:
	var f = fundo()
	var onde: Array = []
	for e in f.aliados(global_position, CANTO_RAIO, self):
		e.health = minf(e.max_health, e.health + e.max_health * (0.03 if CHEFES.has(e.kind) else 0.12))
		main.ordem.fortalecer(e)
		onde.append(e.global_position)
	f.mostrar("ouviu", global_position, [onde])


func _dar_vidro() -> void:
	var f = fundo()
	var l: Array = f.aliados(global_position, 12.0, self)
	l.sort_custom(func(a, b) -> bool: return Util.flat_dist(a.global_position, global_position) < Util.flat_dist(b.global_position, global_position))
	var ids: Array = []
	for e in l.slice(0, 3):
		if e.get("vidro") == null:
			continue
		e.vidro = e.max_health * (0.06 if CHEFES.has(e.kind) else VIDRO)
		e._vidro_left = VIDRO_DURA
		ids.append(e.get_instance_id())
	f.mostrar("vidro", global_position, [ids, VIDRO_DURA])


func _prender(onde: Vector3) -> void:
	for p in fundo().vivos():
		if p.esquiva_left <= 0.0 and Util.flat_dist(p.global_position, onde) < 1.7 + float(p.hit_radius):
			p.take_damage(damage * 0.6, self)
			p.slow_left = maxf(p.slow_left, 2.6)
			fundo().mostrar("algema", p.global_position, [])


## A Ferida se abre em volta de todo mundo que está na plataforma.
func _abrir_ferida() -> void:
	for p in fundo().vivos():
		if Util.flat_dist(p.global_position, global_position) < 22.0:
			main.golpes_terra.bater(self, p.global_position, "fogo", ["erupcao", 2.2, 1.0, 0.6], 2.2, 1.0, damage * 0.85)
			var a := randf() * TAU
			main.golpes_terra.bater(self, p.global_position + Vector3(cos(a), 0, sin(a)) * 4.0, "fogo", ["erupcao", 2.2, 1.35, 0.6], 2.2, 1.35, damage * 0.85)


# ---------------------------------------------------------------- escondidos

func _no_escuro(delta: float) -> void:
	velocity = Vector3.ZERO
	_embaixo -= delta
	retarget_cd -= delta
	if retarget_cd > 0.0 or _embaixo > 0.0:
		return
	retarget_cd = 0.15
	var f = fundo()
	var perto = null
	var d := INF
	for p in f.vivos():
		var q := Util.flat_dist(p.global_position, global_position)
		if q < d:
			d = q
			perto = p
	if perto == null:
		return
	match kind:
		"isca_palida":
			if d < ISCA_PERTO:
				_aparecer(perto)
		"isca_mae":
			_aparecer(perto)
			_pancada(3.6, 0.55)
		"enguia":
			if f.sala_de(perto.global_position) == sala:
				global_position = _beira(perto.global_position)
				_aparecer(perto)


## Na beira da plataforma dela, do lado de `alvo`, longe das peças e das bocas das pontes.
func _beira(alvo: Vector3) -> Vector3:
	var f = fundo()
	var s: Dictionary = f.planta["salas"][sala]
	var meio: Vector3 = f.CENTRO + s["meio"]
	var a0 := atan2(alvo.z - meio.z, alvo.x - meio.x)
	for i in 16:
		var a := a0 + 0.2 * ceilf(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)
		var q := meio + Vector3(cos(a), 0, sin(a)) * (float(s["raio"]) - 1.9)
		if Util.flat_dist(q, alvo) > 1.6 and f.vago(q, 0.8):
			return q
	return home


func _aparecer(alvo: Node3D) -> void:
	velocity = Vector3.ZERO
	target = alvo
	retarget_cd = 0.6
	attack_cd = 0.75
	bote_cd = 0.0
	visual.rotation.y = Util.yaw_for((alvo.global_position - global_position).normalized())
	if kind == "enguia":
		parado_left = 0.9
		acao_left = 1.0
		attack_cd = 1.0
	mudar_modo(0)


func _sumir() -> void:
	windup_left = 0.0
	_fim_do_preparo()
	mudar_modo(ESCONDIDO)


func _mergulhar() -> void:
	_embaixo = randf_range(1.2, 2.2)
	_sumir()
	global_position.y -= 9.0  # debaixo da plataforma ninguém a acerta


## A Mãe das Iscas some e deixa três luzes; a de verdade treme. Ela sai por baixo dela.
func _virar_iscas() -> void:
	var f = fundo()
	var s: Dictionary = f.planta["salas"][sala]
	var volta := randf() * TAU
	var luzes: Array = []
	for i in 3:
		var a := volta + TAU * i / 3.0
		var perto: Vector3 = target.global_position if _alive(target) else global_position
		var q := perto + Vector3(cos(a), 0, sin(a)) * randf_range(3.0, 5.0)
		var meio: Vector3 = f.CENTRO + s["meio"]
		luzes.append(meio + (q - meio).limit_length(float(s["raio"]) - 3.0))
	_embaixo = 1.7
	_sumir()
	global_position = luzes[0] + Vector3(0, 0.1, 0)
	f.mostrar("iscas", global_position, [luzes, 1.7])


## Vale em toda máquina: some ou aparece (o convidado recebe o `modo` na foto).
func mostrar_modo(_antes: int) -> void:
	if has_meta("alvo"):
		global_position = get_meta("alvo")
	var some := modo == ESCONDIDO
	visual.visible = not some
	if not Rede.cliente():
		collision_layer = 0 if some else 32
	if is_instance_valid(_luz):
		_luz.queue_free()
		_luz = null
	if fundo() == null:
		return
	if kind == "enguia":
		if not some and modelo != null:
			modelo.especial("surgir", 0.9)
		fundo().desenhar("beira", global_position if not some else global_position + Vector3(0, 9.0 if not Rede.cliente() else 0.0, 0), [])
		return
	fundo().desenhar("sombra", global_position, [some])
	if not some:
		Fx.play_em(voz(), global_position + Vector3(0, 1, 0), 0.0, 0.08, 1.15)
	else:
		_acender_isca()


## A luz que a Isca-Pálida deixa no chão: quase igual a uma orbe de XP, um tom mais fria.
func _acender_isca() -> void:
	if kind == "isca_palida" and _luz == null:
		_luz = Orbe.criar(self, "xp", {"cor": Color(0.62, 0.95, 0.9)})
		_luz.position = Vector3(0, 0.45, 0)


# ---------------------------------------------------------------- apanhar, bater e cair

func _de_frente(de: Vector3) -> bool:
	var para := de - global_position
	para.y = 0.0
	return para.length() > 0.05 and absf(angle_difference(visual.rotation.y, Util.yaw_for(para.normalized()))) < 1.15


func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	if health <= 0.0:
		return
	if modo == ESCONDIDO:
		if kind != "isca_palida":
			return
		if from != null and is_instance_valid(from) and from.is_in_group("players"):
			_aparecer(from)
		else:
			mudar_modo(0)
	alerta_left = maxf(alerta_left, ALERTA)
	var de_quem: bool = from != null and is_instance_valid(from)
	if kind in PORTAS and de_quem and stun_left <= 0.0:
		if _de_frente(from.global_position):
			amount *= 0.0 if _fechado > 0.0 else PORTA_SEGURA
			if fundo() != null:
				fundo().mostrar("porta", global_position, [from.global_position])
			if amount <= 0.0:
				return
		else:
			amount *= PORTA_COSTAS
	if vidro > 0.0:
		var segura := minf(vidro, amount)
		vidro -= segura
		amount -= segura
		if vidro <= 0.0:
			fundo().mostrar("vidro_quebra", global_position, [get_instance_id()])
		if amount <= 0.0:
			Fx.float_text(global_position + Vector3(0, 2.2, 0), "Vidro", Color(0.7, 0.9, 1.0))
			return
	super(amount, from, el)
	if _gesto != "" and health > 0.0 and not CHEFES.has(kind) and amount >= max_health * (0.18 if kind in ["coro_fundo", "vidreiro", "sineta"] else 0.3):
		_cortar()
		if modelo != null:
			modelo.acao("dano")
		Fx.float_text(global_position + Vector3(0, 2.2, 0), "Interrompido!", Color(0.75, 0.9, 1.0))


func stun(seconds: float, origem: String = "") -> void:
	if modo != ESCONDIDO:
		super(seconds, origem)


func _strike() -> void:
	if kind == "coro_fundo" and fundo() != null and _alive(target) and Util.flat_dist(target.global_position, global_position) > 2.8:
		# de longe, a voz dele fecha em você
		Combate.apagar_preparo(body_mesh)
		main.golpes_terra.bater(self, target.global_position, "sombra", ["garras", 2.1, 0.9], 2.1, 0.9, damage)
		return
	super()


func _die() -> void:
	var f = fundo()
	if f != null and not Rede.cliente():
		if kind == "cicatriz":
			f.mostrar("racha", global_position, [])
			for i in 2:
				var filhote = f.nascer("cicatriz_filhote", f.chao_perto(global_position + Vector3(0.9 - 1.8 * i, 0, 0.3)), sala)
				filhote.despertar(target if _alive(target) else null)
		elif kind == "vaza_bronze":
			f.poca(global_position, 2.7, 8.0, damage * 0.3)
	super()
