## Golpes de espada capturados (Universal Animation Library, CC0) por cima do corpo do jogador (corpo.gd).
## É um SkeletonModifier3D que roda logo depois do Corpo e mistura, osso por osso, o clipe na pose que já está lá:
## - parado: o corpo inteiro vem do clipe (guarda de espada, golpe com passo à frente, volta à guarda);
## - andando ou correndo: só do tronco para cima; as pernas e o quadril continuam no andar;
## - cada troca (guarda, golpe 1, 2, 3, volta) sai da pose em que o corpo estava, sem estalo.
## O nome e o número do golpe continuam sendo os do Corpo (COMBOS), então nada muda na rede.
extends SkeletonModifier3D

const Tripo = preload("res://scripts/tripo.gd")
const PASTA := "res://assets/modelos/personagens/espada/"
const PARADO := "Sword_Idle"
## A guarda da biblioteca é muito agachada para quem passa o dia na vila: ela entra só em parte sobre a pose em que
## os golpes terminam, mais ereta (GUARDA: clipe e instante). O movimento de respirar continua. CABECA: quanto a
## cabeça levanta para olhar à frente.
const GUARDA := ["Sword_Regular_A_Rec", 0.93]
const GUARDA_AGACHA := 0.35
const CABECA := 0.6
## Um golpe para cada nome do combo da lâmina (Corpo.COMBOS["lamina"], na mesma ordem). Tempos em segundos do clipe:
## [início, fim, instante do acerto]; "volta" é a volta à guarda [clipe, início]; "passo" é quanto o quadril vai à
## frente (m), somado ao passinho do player.gd (ESTOCADA_VEL).
const GOLPES := [
	{"clipe": "Sword_Regular_A", "t": [0.05, 0.43, 0.235], "volta": ["Sword_Regular_A_Rec", 0.0], "passo": 0.3},
	{"clipe": "Sword_Regular_B", "t": [0.03, 0.5, 0.25], "volta": ["Sword_Regular_B_Rec", 0.25], "passo": 0.2},
	{"clipe": "Sword_Regular_C", "t": [0.36, 0.86, 0.625], "volta": ["Sword_Regular_C", 0.86], "passo": 0.35},
]
## Quanto dura a mistura (s) ao trocar de clipe: entrar no golpe, voltar e assentar na guarda.
const MISTURA_GOLPE := 0.07
const MISTURA_VOLTA := 0.12
const MISTURA_PARADO := 0.25
## Rapidez (1/s) com que o tronco e as pernas passam do andar para o clipe e do clipe para o andar.
const ENTRA := 16.0
const SAI := 6.0
const VEL_ANDA := 0.4

## Nomes dos ossos nas duas partes da biblioteca (chave: nome da Kenney, como em Tripo.OSSOS).
const NOMES_2 := {"Hips": "pelvis", "Spine": "spine_01", "Chest": "spine_02", "UpperChest": "spine_03", "Neck": "neck_01", "Head": "Head"}
const LADO_2 := {"Shoulder": "clavicle", "Arm": "upperarm", "ForeArm": "lowerarm", "Hand": "hand", "HandIndex1": "index_01",
	"UpLeg": "thigh", "Leg": "calf", "Foot": "foot", "Toes": "ball"}
const NOMES_1 := {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Chest": "DEF-spine.002", "UpperChest": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head"}
const LADO_1 := {"Shoulder": "DEF-shoulder", "Arm": "DEF-upper_arm", "ForeArm": "DEF-forearm", "Hand": "DEF-hand", "HandIndex1": "DEF-f_index.01",
	"UpLeg": "DEF-thigh", "Leg": "DEF-shin", "Foot": "DEF-foot", "Toes": "DEF-toe"}

const PERNAS := ["LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
const TRONCO := ["Spine1", "Spine2", "Neck", "Head", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand",
	"RightShoulder", "RightArm", "RightForeArm", "RightHand"]

## arquivo do corpo -> {clipe: {"dur", "rot": {osso: trilha}, "pos": trilha, "anim": Animation}}
static var _guardados := {}

var corpo
var _clipes := {}
var _clipe := ""
var _t := 0.0
var _fim := 0.0
var _volta: Array = []
var _passo_alvo := 0.0
var _passo := 0.0
var _peso_tronco := 0.0
var _peso_pernas := 0.0
## Pose de saída (osso -> rotação; "" -> quadril em metros) e a pose de onde a mistura começou.
var _ult := {}
var _de := {}
var _mist := 0.0
var _cabeca := 0.0
var _mist_dur := 0.1


## Prende a camada no esqueleto do `quem` (Corpo). Devolve null se o corpo não tem animações próprias.
static func prender(quem, sk: Skeleton3D) -> Node:
	if not quem.clipes or not ResourceLoader.exists(PASTA + "golpes.glb"):
		return null
	var c = load("res://scripts/camada_espada.gd").new()
	c.name = "CamadaEspada"
	c.corpo = quem
	c._clipes = _carregar(quem.modelo, sk)
	if not c._clipes.has(PARADO) or not c._clipes.has(String(GOLPES[0]["clipe"])):
		c.free()
		return null
	sk.add_child(c)
	return c


static func _nomes(meio: Dictionary, lados: Dictionary, esq: String, dir: String) -> Dictionary:
	var r := meio.duplicate()
	for n in lados:
		r["Left" + n] = String(lados[n]) + esq
		r["Right" + n] = String(lados[n]) + dir
	return r


## Converte os clipes para o esqueleto do jogador (uma vez por corpo).
static func _carregar(modelo: Node3D, sk: Skeleton3D) -> Dictionary:
	var chave := modelo.scene_file_path
	if _guardados.has(chave):
		return _guardados[chave]
	var r := {}
	for par in [["golpes", _nomes(NOMES_2, LADO_2, "_l", "_r")], ["parado", _nomes(NOMES_1, LADO_1, ".L", ".R")]]:
		var tmp: Node = load(PASTA + String(par[0]) + ".glb").instantiate()
		var ap := tmp.get_node_or_null("AnimationPlayer") as AnimationPlayer
		var novos := Tripo.converter_de(tmp, ap, modelo, sk, par[1])
		for nome in novos:
			var a: Animation = novos[nome]
			var d := {"anim": a, "dur": a.length, "rot": {}, "pos": -1}
			for t in a.get_track_count():
				if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
					d["pos"] = t
				else:
					d["rot"][sk.find_bone(String(a.track_get_path(t).get_concatenated_subnames()))] = t
			r[nome] = d
		tmp.free()
	_guardados[chave] = r
	return r


static func golpe(i: int) -> Dictionary:
	return GOLPES[posmod(i, GOLPES.size())]


## A camada cuida deste golpe? (só o combo da lâmina; giro carregado e habilidades continuam no corpo.gd)
func faz(tipo: String, nome: String) -> bool:
	return tipo == "lamina" and nome in corpo.COMBOS["lamina"]


## Começa o golpe `i` do combo. Devolve [duração, fração em que a arma acerta].
func golpear(i: int) -> Array:
	var g := golpe(i)
	var t: Array = g["t"]
	_trocar(String(g["clipe"]), float(t[0]), float(t[1]), MISTURA_GOLPE)
	_volta = g["volta"]
	_passo_alvo = float(g["passo"])
	var dur := float(t[1]) - float(t[0])
	return [dur, (float(t[2]) - float(t[0])) / dur]


func _trocar(clipe: String, ini: float, fim: float, mistura: float) -> void:
	_clipe = clipe
	_t = ini
	_fim = fim
	_de = _ult.duplicate()
	_mist = 0.0
	_mist_dur = mistura


func _ativa() -> bool:
	return corpo.tipo == "lamina" and not corpo.montado and not corpo.morto and not corpo.escalando and corpo.carga <= 0.0 \
		and corpo.rolando <= 0.0 and not corpo.em_movimento() and not corpo.esquivando() \
		and (not corpo.em_golpe() or corpo.golpe_na_camada)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null:
		return
	var dt := delta
	if corpo.ap != null:
		dt *= corpo.ap.speed_scale  # a pausa do acerto vale para o golpe também
	var ativa := _ativa()
	if not ativa and _peso_tronco <= 0.0:
		_clipe = ""
		_ult.clear()
		_passo = 0.0
		return
	var andando: bool = corpo.vel > VEL_ANDA
	_andar_clipe(dt)
	var golpeando: bool = corpo.em_golpe() and corpo.golpe_na_camada
	# pernas do clipe só parado; o tronco também durante o golpe andando e no começo da volta
	var quer_t := 1.0 if ativa and (golpeando or not andando) else 0.0
	var quer_p := 1.0 if ativa and not andando else 0.0
	_peso_tronco = move_toward(_peso_tronco, quer_t, dt * (ENTRA if quer_t > _peso_tronco else (SAI if ativa else ENTRA)))
	_peso_pernas = move_toward(_peso_pernas, quer_p, dt * (ENTRA if golpeando or not ativa else SAI))
	_passo = lerpf(_passo, _passo_alvo, 1.0 - exp(-dt * (18.0 if golpeando else 5.0)))
	_mist += dt
	_misturar(sk)


## Avança o clipe; no fim do golpe vai para a volta à guarda e, no fim dela, para a guarda.
func _andar_clipe(dt: float) -> void:
	if _clipe == "":
		_trocar(PARADO, 0.0, 0.0, 0.0)
		return
	_t += dt
	if _clipe == PARADO:
		_t = fmod(_t, float(_clipes[PARADO]["dur"]))
		return
	if _t < _fim:
		return
	_passo_alvo = 0.0
	if _volta.is_empty():
		_trocar(PARADO, 0.0, 0.0, MISTURA_PARADO)
	else:
		var v := _volta
		_volta = []
		var mesmo: bool = String(v[0]) == _clipe
		_trocar(String(v[0]), float(v[1]), float(_clipes[v[0]]["dur"]) - 0.1, 0.0 if mesmo else MISTURA_VOLTA)


func _misturar(sk: Skeleton3D) -> void:
	var c: Dictionary = _clipes[_clipe]
	var a: Animation = c["anim"]
	var rot: Dictionary = c["rot"]
	var u := 1.0
	if _mist < _mist_dur and not _de.is_empty():
		u = smoothstep(0.0, 1.0, _mist / _mist_dur)
	# pose do clipe neste instante, já misturada com a de onde veio
	var parado := _clipe == PARADO
	var g: Dictionary = _clipes[GUARDA[0]]
	for i in rot:
		var q := a.rotation_track_interpolate(rot[i], _t)
		if parado and g["rot"].has(i):
			q = (g["anim"] as Animation).rotation_track_interpolate(g["rot"][i], GUARDA[1]).slerp(q, GUARDA_AGACHA)
		if u < 1.0 and _de.has(i):
			q = (_de[i] as Quaternion).slerp(q, u)
		_ult[i] = q
	var o: Dictionary = corpo._o
	var hip: int = o["Hips"]
	var descanso: Vector3 = corpo._p("Hips")
	if int(c["pos"]) >= 0:
		var ps := a.position_track_interpolate(int(c["pos"]), _t)
		if parado:
			ps = (g["anim"] as Animation).position_track_interpolate(int(g["pos"]), GUARDA[1]).lerp(ps, GUARDA_AGACHA)
		var p: Vector3 = corpo._a * ps * corpo._k
		# quem anda é o jogador: do quadril do clipe fica só a altura; à frente vai o passo do golpe
		p = Vector3(descanso.x, p.y, descanso.z)
		if u < 1.0 and _de.has(""):
			p = (_de[""] as Vector3).lerp(p, u)
		_ult[""] = p

	# o tronco sai da direção do clipe no mundo, não da relativa ao quadril: assim o giro do golpe aparece inteiro
	# mesmo com o quadril no ritmo da corrida
	var q_hip_clipe: Quaternion = _ult[hip]
	var q_hip := sk.get_bone_pose_rotation(hip).slerp(q_hip_clipe, _peso_pernas)
	var esp: int = o["Spine"]
	var q_esp := (q_hip.inverse() * q_hip_clipe * (_ult[esp] as Quaternion)).normalized()
	if _peso_pernas > 0.0:
		sk.set_bone_pose_rotation(hip, q_hip)
		var alvo: Vector3 = _ult.get("", descanso) + Vector3(0, 0, _passo)
		sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip).lerp(corpo._a_inv * alvo / corpo._k, _peso_pernas))
		for nome in PERNAS:
			_osso(sk, o[nome], _peso_pernas)
	sk.set_bone_pose_rotation(esp, sk.get_bone_pose_rotation(esp).slerp(q_esp, _peso_tronco))
	for nome in TRONCO:
		_osso(sk, o[nome], _peso_tronco)
	_cabeca = move_toward(_cabeca, CABECA if parado else 0.0, get_process_delta_time() * 3.0)
	if _cabeca > 0.0 and _peso_tronco > 0.0:
		var b: Basis = corpo._base("Head")
		corpo._por_base("Head", b.slerp(corpo._b("Head"), _cabeca * _peso_tronco))


func _osso(sk: Skeleton3D, i: int, peso: float) -> void:
	if _ult.has(i):
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(_ult[i], peso))
