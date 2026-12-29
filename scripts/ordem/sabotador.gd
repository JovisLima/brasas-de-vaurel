## Sabotador da Ordem: chega quase invisível com a segunda leva, sobe o muro ao lado de um portão fechado e arranca a
## tranca por dentro. As torres e os vigias não o veem enquanto ele não é descoberto; um golpe na subida o derruba do muro e
## um golpe no trabalho o interrompe. Depois de abrir um portão, luta como os outros. Tudo no anfitrião; a figura vai pelo
## `modo` (enemy.mudar_modo).
extends "res://scripts/enemy.gd"

const Vfx = preload("res://scripts/ordem/vfx.gd")

enum {ESCONDIDO, A_VISTA, SUBINDO, TRABALHANDO}
## Um jogador a esta distância o descobre; longe disto por SOME s ele torna a se esconder.
const VER := 7.0
const SOME := 4.0
const TRABALHO := 6.0
## Por quanto tempo o portão não tranca depois dele.
const TRANCA := 40.0
## A que distância do portão ele larga a estrada e vai para o muro, e o ângulo (rad) do lugar onde sobe.
const LARGA := 13.0
const LADO := 0.3
const SUBIDA := 1.5
const DESCIDA := 0.45
const MURO := 2.5
## Onde ele trabalha: no meio do vão, a esta distância da porta.
const JUNTO := 1.5
const RAIVA := 4.0

var feito := false
var portao: Node3D
var _visto := 0.0
var _raiva := 0.0
var _trabalho := 0.0
var _pe := Vector3.ZERO
var _dentro := Vector3.ZERO
var _sobe_t := 0.0
var _alavanca := 0.0
var _indo := false  # largou a estrada: vai direto ao pé do muro


func _ready() -> void:
	super()
	mostrar_modo(-1)


## Os vigias olham para fora: só o veem depois que alguém o descobre. No muro e na tranca ele conta com isso.
func escondido() -> bool:
	return modo != A_VISTA


func _process(delta: float) -> void:
	super(delta)
	if modo == TRABALHANDO and health > 0.0:
		_alavanca -= delta
		if _alavanca <= 0.0:
			_alavanca = 0.95
			Vfx.alavanca(main, global_position + Vector3(0, 1.1, -0.7).rotated(Vector3.UP, visual.rotation.y))


func _physics_process(delta: float) -> void:
	_visto -= delta
	if _raiva > 0.0:
		_raiva -= delta
		if _raiva <= 0.0 and not feito:
			target = _pick_target()  # passou a raiva: larga quem o atrapalhou e volta para a tranca
	if modo == SUBINDO:
		_passo_do_muro(delta)
		return
	if stun_left > 0.0:
		_largar()
	if modo == TRABALHANDO:
		_passo_do_trabalho(delta)
		return
	if not feito and stun_left <= 0.0 and _raiva <= 0.0 and windup_left <= 0.0:
		portao = _portao_fechado()
		if portao != null:
			var longe := Util.flat_dist(portao.ponto_de_ataque(global_position), global_position)
			if _dentro_da_vila(global_position):
				if longe < 3.0:
					if _caminhar(portao.global_position - portao.dir * JUNTO, delta):
						_comecar()
					else:
						_ver_se_veem()
					return
			elif longe < LARGA and main.relevo.no_alto(global_position):
				if not _indo:
					_para_o_muro()
				if _caminhar(_pe, delta):
					_sobe_t = 0.0
					mudar_modo(SUBINDO)
				else:
					_ver_se_veem()
				return
	_indo = false
	super(delta)
	_ver_se_veem()


func _ver_se_veem() -> void:
	if modo > A_VISTA:
		return
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < VER and absf(p.global_position.y - global_position.y) < Util.ANDAR:
			_visto = maxf(_visto, SOME)
	mudar_modo(A_VISTA if _visto > 0.0 or feito else ESCONDIDO)


## O portão fechado mais perto (nulo se todos já estão abertos ou caídos: aí não há o que sabotar).
func _portao_fechado() -> Node3D:
	var melhor: Node3D = null
	var melhor_d := INF
	for g in get_tree().get_nodes_in_group("portoes"):
		var d := Util.flat_dist(g.global_position, global_position)
		if not g.caido() and not g.aberto and d < melhor_d:
			melhor_d = d
			melhor = g
	return melhor


func _pick_target() -> Node3D:
	if not feito and _raiva <= 0.0:
		var g := _portao_fechado()
		if g != null:
			return g
	return super()


# ---------------------------------------------------------------- por cima do muro

func _para_o_muro() -> void:
	var lado: Vector3 = portao.dir.cross(Vector3.UP).normalized()
	var s := signf((global_position - portao.global_position).dot(lado))
	var d: Vector3 = portao.dir.rotated(Vector3.UP, -LADO * (s if s != 0.0 else 1.0))
	_pe = d * (main.MURO_RAIO + 1.5)
	_dentro = d * (main.MURO_RAIO - 1.9)
	_pe.y = main.altura(_pe)
	_dentro.y = main.altura(_dentro)
	_indo = true


## Reto até `ate`, sem desviar de nada (é um trecho curto, junto do portão). true: chegou.
func _caminhar(ate: Vector3, delta: float) -> bool:
	var falta := (ate - global_position) * Vector3(1, 0, 1)
	velocity = Vector3.ZERO
	_anda = Vector3.ZERO
	if falta.length() < 0.1:
		return true
	var p := global_position + falta.limit_length(speed * delta)
	p.y = main.altura(p)
	global_position = p
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(falta.normalized()), 10.0 * delta)
	Modelos.tocar_monstro(modelo, "andar")
	return false


func _passo_do_muro(delta: float) -> void:
	_sobe_t += delta
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for((_dentro - _pe).normalized()), 12.0 * delta)
	var alto := maxf(_pe.y, _dentro.y) + MURO
	if _sobe_t < SUBIDA:
		var f := _sobe_t / SUBIDA
		var p := _pe.lerp(_dentro, 0.22 * smoothstep(0.0, 0.3, f) + 0.2 * smoothstep(0.8, 1.0, f))
		p.y = lerpf(_pe.y, alto, f)
		global_position = p
		return
	var q := clampf((_sobe_t - SUBIDA) / DESCIDA, 0.0, 1.0)
	var r := _pe.lerp(_dentro, lerpf(0.42, 1.0, q))
	r.y = lerpf(alto, _dentro.y, q * q)
	global_position = r
	if q >= 1.0:
		retarget_cd = 0.0
		mudar_modo(A_VISTA if _visto > 0.0 else ESCONDIDO)


## Apanhou em cima do muro: cai para o lado de fora e fica tonto.
func _cair_do_muro() -> void:
	global_position = Vector3(_pe.x, main.altura(_pe) + 0.05, _pe.z)
	mudar_modo(A_VISTA)
	stun(1.6)


# ---------------------------------------------------------------- a tranca

func _comecar() -> void:
	_trabalho = TRABALHO
	velocity = Vector3.ZERO
	mudar_modo(TRABALHANDO)
	main.aviso_para_todos("Um Sabotador está arrancando a tranca do %s por dentro! Um golpe o interrompe." % portao.nome, false)


func _passo_do_trabalho(delta: float) -> void:
	if portao == null or portao.caido() or portao.aberto:
		_largar()
		return
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(portao.dir), 8.0 * delta)
	_trabalho -= delta
	if _trabalho > 0.0:
		return
	feito = true
	portao.arrombar(TRANCA)
	main.ordem.mostrar("tranca", portao.global_position, [])
	main.aviso_para_todos("O Sabotador arrancou a tranca do %s! Ele só volta a fechar em %d s." % [portao.nome, int(TRANCA)], false)
	_largar()


func _largar() -> void:
	if modo == TRABALHANDO:
		_visto = SOME
		retarget_cd = 0.0
		mudar_modo(A_VISTA)


func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	var antes = target
	super(amount, from, el)
	if health <= 0.0:
		return
	if from == null or not is_instance_valid(from) or not (from.is_in_group("players") or from.is_in_group("vigias")):
		target = antes if is_instance_valid(antes) else null  # o tiro da torre não o tira do trabalho
		return
	_visto = SOME
	if modo == SUBINDO:
		_cair_do_muro()
	_raiva = RAIVA
	if modo == TRABALHANDO:
		Fx.float_text(global_position + Vector3(0, 1.9, 0), "Interrompido!", Color(0.75, 0.9, 1.0))
		_largar()
	elif modo == ESCONDIDO:
		mudar_modo(A_VISTA)


func mostrar_modo(antes: int) -> void:
	if modelo == null:
		return
	Vfx.transparente(visual, 0.84 if modo == ESCONDIDO else 0.0)
	if antes == ESCONDIDO and modo == A_VISTA:
		Fx.play_em("sombra", global_position, -9.0, 0.1, 1.3)
	modelo.laco({SUBINDO: "escalar", TRABALHANDO: "trabalhar"}.get(modo, ""))
