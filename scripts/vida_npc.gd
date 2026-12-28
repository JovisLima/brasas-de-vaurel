## O que deixa a gente da vila viva por cima dos clipes que vêm no modelo (tools/blender/npcs.py):
## - passo certo: o ritmo do andar e do correr sai da velocidade real, então o pé não patina;
## - gestos: parado, de tempos em tempos cruza os braços, acena com a cabeça, mostra a banca...;
## - olhar: a cabeça (e um pouco do peito) acompanha o jogador que chega perto;
## - conversa: fala com as mãos enquanto a tela de conversa está aberta, mesmo com o jogo pausado;
## - volta à calma sozinho quando um golpe termina, sem estalo entre um clipe e outro.
## Só visual: roda igual em cada PC do coop, sem mandar nada pela rede.
extends SkeletonModifier3D

## Velocidade em que o pé não escorrega, em alturas do corpo por segundo (linha PASSO de tools/blender/npcs.py).
const PASSO := {
	"npc_barqueiro": {"walk": 0.487, "run": 1.662},
	"npc_bento": {"walk": 0.462, "run": 1.628, "carregar": 0.259},
	"npc_bia": {"walk": 0.52, "run": 1.837},
	"npc_fia": {"walk": 0.478, "run": 1.655},
	"npc_ilda": {"walk": 0.502, "run": 1.748},
	"npc_ivo": {"walk": 0.5, "run": 1.763},
	"npc_joca": {"walk": 0.394, "run": 1.305, "carregar": 0.225},
	"npc_lia": {"walk": 0.425, "run": 1.46, "carregar": 0.243},
	"npc_nena": {"walk": 0.577, "run": 2.014},
	"npc_odete": {"walk": 0.446, "run": 1.542, "carregar": 0.263},
	"npc_pipa": {"walk": 0.393, "run": 1.291},
	"npc_quim": {"walk": 0.516, "run": 1.792},
	"npc_rosa": {"walk": 0.465, "run": 1.671, "carregar": 0.279},
	"npc_tito": {"walk": 0.451, "run": 1.503},
	"npc_tobias": {"walk": 0.491, "run": 1.732},
	"npc_vigia_guarda_sino": {"walk": 0.47, "run": 1.637},
	"npc_vigia_recruta": {"walk": 0.496, "run": 1.706},
	"npc_vigia_veterano": {"walk": 0.435, "run": 1.555},
	"npc_voz_crianca": {"walk": 0.527, "run": 1.805},
	"npc_zeca": {"walk": 0.406, "run": 1.402, "carregar": 0.237},
}
const LACOS := ["idle", "walk", "run", "falar", "bracos", "nao", "sentar", "sentar_falar", "dancar", "carregar", "rachar", "consertar"]
## Gestos de quem está parado: [clipe, segundos (0 = o clipe inteiro)].
const GESTOS := [["bracos", 7.0], ["sim", 0.0], ["mexer_mesa", 0.0], ["falar", 4.0]]
## Com ferramenta na mão não cruza os braços (o cabo atravessaria o peito).
const GESTOS_ARMADO := [["sim", 0.0], ["falar", 3.0]]
const ENTRE_GESTOS := Vector2(6.0, 15.0)
## Mistura (s) entre um clipe e outro.
const MISTURA := 0.32
const TROTE := 1.9  # acima disto (vezes o passo normal) deixa de andar e trota
const VE := 5.5  # distância (m) em que nota o jogador
const GIRO_MAX := deg_to_rad(62.0)
const DESISTE := deg_to_rad(105.0)  # além disso está de costas: não torce o pescoço

var ap: AnimationPlayer
var modelo: Node3D
var arquivo := ""
var altura := 1.7
var armado := false
## Quantas vezes mais devagar sai o golpe (vigia molhado da chuva).
var golpe_lento := 1.0
var _espera := 0.0
var _gesto_left := 0.0
var _antes := Vector3.INF
var _vel := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _cadeia: Array = []  # [osso, quanto do giro]
var _retrato := false
var _jogador: Node3D
var _main: Node
var _procura := 0.0


static func prender(no: Node3D, player: AnimationPlayer, sk: Skeleton3D, arq: String, alt: float) -> SkeletonModifier3D:
	var v: SkeletonModifier3D = new()
	v.name = "Vida"
	v.ap = player
	v.modelo = no
	v.arquivo = arq
	v.altura = alt
	sk.add_child(v)
	return v


## Avisa que a pessoa segura uma ferramenta ou arma (muda os gestos dela).
static func armar(no: Node3D) -> void:
	for v in no.find_children("Vida", "SkeletonModifier3D", true, false):
		v.armado = true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sk := get_skeleton()
	for par in [["Spine2", 0.18], ["Neck", 0.32], ["Head", 0.5]]:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).ends_with(par[0]):
				_cadeia.append([i, par[1]])
				break
	# palco à parte (retrato da conversa): sem olhar para ninguém nem gesticular
	_retrato = get_viewport() != get_tree().root
	_espera = randf_range(1.5, ENTRE_GESTOS.y)
	if ap.has_animation("idle"):
		# cada um respira no seu tempo
		ap.seek(randf() * ap.get_animation("idle").length, true)


func _process(delta: float) -> void:
	if modelo == null or not modelo.is_inside_tree() or delta <= 0.0 or not modelo.is_visible_in_tree():
		_antes = Vector3.INF
		return
	var pausado := get_tree().paused
	var conversando := not _retrato and _em_conversa()
	ap.process_mode = Node.PROCESS_MODE_ALWAYS if conversando else Node.PROCESS_MODE_INHERIT
	if pausado and not conversando:
		return
	_medir(delta)
	_ritmo()
	if not _retrato:
		_gesticular(delta, conversando)
		_olhar(delta)


func _medir(delta: float) -> void:
	var p := modelo.global_position
	if _antes != Vector3.INF:
		var d := Vector2(p.x - _antes.x, p.z - _antes.z).length() / delta
		if d < 12.0:  # teletransporte não conta
			_vel = lerpf(_vel, d, clampf(delta * 9.0, 0.0, 1.0))
	_antes = p


func _ritmo() -> void:
	var clipe := String(ap.current_animation)
	if clipe in ["walk", "run", "carregar"]:
		var tab: Dictionary = PASSO.get(arquivo, {})
		var base := float(tab.get(clipe, 0.0)) * altura
		if clipe != "carregar":
			clipe = _trotar(clipe, tab)
			base = float(tab.get(clipe, 0.0)) * altura
		if base > 0.0:
			ap.speed_scale = clampf(_vel / base, 0.45, 2.1)
	elif not PASSO.get(arquivo, {}).is_empty():
		ap.speed_scale = 1.0 / golpe_lento if clipe == "attack" else 1.0


## Rápido demais para andar (criança, susto, pressa para casa): passa ao trote, e volta a andar quando desacelera.
## Modelos.tocar respeita a marca "trote", então quem mandou "walk" não precisa saber disso.
func _trotar(clipe: String, tab: Dictionary) -> String:
	var anda := float(tab.get("walk", 0.0)) * altura
	if anda <= 0.0 or not ap.has_animation("run"):
		return clipe
	if clipe == "walk" and _vel > anda * TROTE:
		ap.set_meta("trote", true)
		ap.play("run", MISTURA)
		return "run"
	if clipe == "run" and ap.has_meta("trote") and _vel < anda * TROTE * 0.8:
		ap.remove_meta("trote")
		ap.play("walk", MISTURA)
		return "walk"
	return clipe


func _gesticular(delta: float, conversando: bool) -> void:
	if not ap.has_animation("falar"):
		return
	var clipe := String(ap.current_animation)
	var gesto := String(ap.get_meta("gesto", ""))
	if clipe == "" and String(ap.assigned_animation) != "death":
		# golpe, tranco ou levantar que acabou
		ap.remove_meta("gesto")
		ap.play("idle", MISTURA)
		return
	if gesto != "" and clipe != gesto:
		# alguém mandou andar, lutar ou cair no meio do gesto
		ap.remove_meta("gesto")
		gesto = ""
	if conversando:
		if clipe == "idle" or gesto != "":
			if clipe != "falar":
				_comecar("falar")
			_gesto_left = 0.4
		return
	if gesto != "":
		_gesto_left -= delta
		if _gesto_left <= 0.0:
			ap.remove_meta("gesto")
			ap.play("idle", MISTURA)
			_espera = randf_range(ENTRE_GESTOS.x, ENTRE_GESTOS.y)
		return
	if clipe != "idle":
		return
	_espera -= delta
	if _espera <= 0.0:
		var lista: Array = GESTOS_ARMADO if armado else GESTOS
		var g: Array = lista[randi() % lista.size()]
		if ap.has_animation(g[0]):
			_comecar(g[0])
			_gesto_left = float(g[1]) if float(g[1]) > 0.0 else ap.get_animation(g[0]).length - MISTURA
		else:
			_espera = 3.0


func _comecar(clipe: String) -> void:
	ap.set_meta("gesto", clipe)
	ap.play(clipe, MISTURA)


## A tela de conversa está aberta e esta é a pessoa mais perto do jogador.
func _em_conversa() -> bool:
	if _main == null:
		# o mundo (main.gd) é o pai de quem tem tela de conversa
		_main = modelo.get_parent()
		while _main != null and not "menu" in _main:
			_main = _main.get_parent()
		if _main == null:
			return false
	var cena := _main
	if cena.menu == null or not cena.menu.is_open or not cena.menu.em_conversa or not cena.menu.com_gente:
		return false
	var j := cena.get("player") as Node3D
	if j == null:
		return false
	var meu := _plano(j.global_position)
	if meu > 4.5:
		return false
	for v in get_tree().get_nodes_in_group("vida_npc"):
		if v != self and v.modelo != null and v.modelo.is_visible_in_tree() and v._plano(j.global_position) < meu:
			return false
	return true


func _plano(p: Vector3) -> float:
	var d := p - modelo.global_position
	return Vector2(d.x, d.z).length()


func _enter_tree() -> void:
	add_to_group("vida_npc")


func _olhar(delta: float) -> void:
	_procura -= delta
	if _procura <= 0.0:
		_procura = 0.35
		_jogador = null
		var perto := VE
		for p in get_tree().get_nodes_in_group("players"):
			if p is Node3D and p.is_visible_in_tree() and _plano(p.global_position) < perto:
				perto = _plano(p.global_position)
				_jogador = p
	var y := 0.0
	var x := 0.0
	if _jogador != null and is_instance_valid(_jogador) and String(ap.current_animation) in ["idle", "walk", "bracos", "falar", "sim", "mexer_mesa", "sentar", "sentar_falar"]:
		var olho := modelo.global_position + Vector3(0, altura * 0.9, 0)
		var para := _jogador.global_position + Vector3(0, 1.6, 0) - olho
		# a frente do modelo é +Z
		var l := modelo.global_basis.orthonormalized().inverse() * para
		var a := atan2(l.x, l.z)
		if absf(a) < DESISTE:
			y = clampf(a, -GIRO_MAX, GIRO_MAX)
			x = clampf(atan2(l.y, Vector2(l.x, l.z).length()), deg_to_rad(-25.0), deg_to_rad(25.0))
	# chega aos poucos, sem parar de estalo
	var k := 1.0 - exp(-delta * 4.0)
	_yaw = lerpf(_yaw, y, k)
	_pitch = lerpf(_pitch, x, k)


func _process_modification() -> void:
	if absf(_yaw) + absf(_pitch) < 0.002:
		return
	var sk := get_skeleton()
	var inv := sk.global_basis.orthonormalized().inverse()
	var cima := (inv * Vector3.UP).normalized()
	var lado := (inv * modelo.global_basis.orthonormalized().x).normalized()
	for par in _cadeia:
		var i: int = par[0]
		var g := sk.get_bone_global_pose(i)
		var b := Basis(cima, _yaw * float(par[1])) * Basis(lado, -_pitch * float(par[1])) * g.basis
		var pai := sk.get_bone_parent(i)
		var local := b if pai < 0 else sk.get_bone_global_pose(pai).basis.inverse() * b
		sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())
