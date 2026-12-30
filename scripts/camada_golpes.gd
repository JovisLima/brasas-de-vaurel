## Golpes capturados (Universal Animation Library, CC0) por cima do corpo do jogador (corpo.gd), para todas as armas.
## É um SkeletonModifier3D que roda logo depois do Corpo e mistura, osso por osso, o clipe na pose que já está lá:
## - parado: o corpo inteiro vem do clipe (guarda, golpe, volta à guarda);
## - andando ou correndo: só do tronco para cima; as pernas e o quadril continuam no andar;
## - cada troca (guarda, golpe, volta) sai da pose em que o corpo estava, sem estalo;
## - armas de duas mãos: a mão esquerda segura o cabo o golpe todo (_duas_maos) e a lança estoca reto (_estocada).
## O nome e o número do golpe continuam sendo os do Corpo (COMBOS), então nada muda na rede.
extends SkeletonModifier3D

const Tripo = preload("res://scripts/tripo.gd")
const PASTA := "res://assets/modelos/personagens/golpes/"
const PARADO := "Sword_Idle"
const PARADO_LIVRE := "Idle"  # mãos nuas
const PARADO_MURALHA := "escudo_firme"  # Baluarte na Muralha Viva: de lado, bem baixo, inteiro atrás do escudo
const PARADOS := [PARADO, PARADO_LIVRE, PARADO_MURALHA]
## A guarda da biblioteca é muito agachada para quem passa o dia na vila: ela entra só em parte sobre a pose em que
## os golpes terminam, mais ereta (GUARDA: clipe e instante). O movimento de respirar continua. CABECA: quanto a
## cabeça levanta para olhar à frente.
const GUARDA := ["Sword_Regular_A_Rec", 0.93]
const GUARDA_AGACHA := 0.35
const CABECA := 0.6
## Golpes de cada tipo de arma, na mesma ordem de Corpo.COMBOS. Tempos em segundos do clipe: "t" = [início, fim,
## instante do acerto] (num clipe em laço o fim pode passar da duração); "volta" = [clipe, início] até a guarda (sem
## ela, vai direto para a guarda); o golpe não leva o personagem para a frente;
## "ritmo" = velocidade do clipe; "estoca" = a lança vai reta à frente (altura a mais da ponta, m);
## "base" = quanto as pernas afundam na base aberta (BASE_ABERTA) até o acerto.
const GOLPES := {
	"lamina": [
		{"clipe": "Sword_Regular_A", "t": [0.05, 0.43, 0.235], "volta": ["Sword_Regular_A_Rec", 0.0]},
		{"clipe": "Sword_Regular_B", "t": [0.03, 0.5, 0.25], "volta": ["Sword_Regular_B_Rec", 0.25]},
		{"clipe": "Sword_Regular_C", "t": [0.36, 0.86, 0.625], "volta": ["Sword_Regular_C", 0.86]},
	],
	"machado": [
		{"clipe": "Sword_Attack", "t": [0.2, 0.58, 0.42], "volta": ["Sword_Attack", 0.58]},
		{"clipe": "Sword_Regular_B", "t": [0.03, 0.5, 0.25], "volta": ["Sword_Regular_B_Rec", 0.25]},
		{"clipe": "TreeChopping", "t": [0.86, 1.3, 1.1]},
	],
	"maca": [
		{"clipe": "Sword_Regular_C", "t": [0.36, 0.86, 0.625], "volta": ["Sword_Regular_C", 0.86]},
		{"clipe": "Sword_Attack", "t": [0.2, 0.58, 0.42], "volta": ["Sword_Attack", 0.58]},
	],
	"martelo": [
		{"clipe": "Sword_Regular_C", "t": [0.36, 0.95, 0.625], "volta": ["Sword_Regular_C", 0.95], "ritmo": 0.8},
		{"clipe": "Sword_Attack", "t": [0.16, 0.62, 0.42], "volta": ["Sword_Attack", 0.62], "ritmo": 0.8},
	],
	"lanca": [
		{"clipe": "Punch_Cross", "t": [0.08, 0.42, 0.24], "estoca": 0.0, "base": 0.8},
		{"clipe": "Punch_Cross", "t": [0.08, 0.42, 0.24], "estoca": 0.14, "base": 0.65},
		{"clipe": "Sword_Regular_B", "t": [0.03, 0.5, 0.25], "volta": ["Sword_Regular_B_Rec", 0.25]},
	],
	"soco": [
		{"clipe": "Punch_Jab", "t": [0.07, 0.36, 0.19]},
		{"clipe": "Punch_Cross", "t": [0.08, 0.42, 0.24]},
		{"clipe": "Melee_Hook", "t": [0.05, 0.46, 0.29]},
	],
}
const BASE_ABERTA := ["Sword_Attack", 0.47]
## Parado com arma de duas mãos os braços continuam os do corpo.gd (seguram o cabo); da guarda vêm só as pernas.
const BRACOS_DO_CORPO := ["martelo", "lanca"]
## Quanto dura a mistura (s) ao trocar de clipe: entrar no golpe, voltar e assentar na guarda.
const MISTURA_GOLPE := 0.14
## O golpe tem de sair da mistura antes de acertar: ela usa no máximo esta parte do tempo até o acerto.
const MISTURA_ATE_ACERTO := 0.65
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

## Boneco dos clipes do usuário (bardo.glb e escudo.glb).
const NOMES_B := {"Hips": "cadera", "Spine": "columna", "Chest": "columna2", "UpperChest": "pecho", "Neck": "cuello", "Head": "cabeza"}
const LADO_B := {"Shoulder": "clavicula", "Arm": "brazo", "ForeArm": "antebrazo", "Hand": "mano", "HandIndex1": "indice1",
	"UpLeg": "muslo", "Leg": "pierna", "Foot": "pie", "Toes": "dedos_pie"}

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
var _peso_tronco := 0.0
var _peso_pernas := 0.0
## Pose de saída (osso -> rotação; "" -> quadril em metros) e a pose de onde a mistura começou.
var _ult := {}
var _de := {}
var _mist := 0.0
var _cabeca := 0.0
var _ritmo := 1.0
var _golpe := {}  # o golpe em andamento ou o que acabou de sair (GOLPES)
var _peso_estoca := 0.0
var _peso_base := 0.0
var _mira_estoca := Vector3(0, 0, 1)
var _mist_dur := 0.1
var mistura_golpe := MISTURA_GOLPE
var _ativa_ant := false
var _mira_ant := false
var _golpe_ant := 0


## Prende a camada no esqueleto do `quem` (Corpo). Devolve null se o corpo não tem animações próprias.
static func prender(quem, sk: Skeleton3D) -> Node:
	if not quem.clipes or not ResourceLoader.exists(PASTA + "ual2.glb"):
		return null
	var c = load("res://scripts/camada_golpes.gd").new()
	c.name = "CamadaGolpes"
	c.corpo = quem
	c._clipes = _carregar(quem.modelo, sk)
	if not c._clipes.has(PARADO) or not c._clipes.has("Sword_Regular_A"):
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
	for par in [["ual2", _nomes(NOMES_2, LADO_2, "_l", "_r")], ["ual1", _nomes(NOMES_1, LADO_1, ".L", ".R")],
			["acoes2", _nomes(NOMES_2, LADO_2, "_l", "_r")], ["acoes1", _nomes(NOMES_1, LADO_1, ".L", ".R")],
			["bardo", _nomes(NOMES_B, LADO_B, ".L", ".R")], ["escudo", _nomes(NOMES_B, LADO_B, ".L", ".R")]]:
		if not ResourceLoader.exists(PASTA + String(par[0]) + ".glb"):
			continue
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


## A camada cuida deste golpe? (os combos antigos; o resto continua no corpo.gd)
func faz(tipo: String, nome: String) -> bool:
	return GOLPES.has(tipo) and nome in corpo.COMBOS[tipo]


## Começa o golpe `i` do combo do `tipo`. Devolve [duração, fração em que a arma acerta].
func golpear(tipo: String, i: int) -> Array:
	var lista: Array = GOLPES[tipo]
	_golpe = lista[posmod(i, lista.size())]
	var t: Array = _golpe["t"]
	var ritmo := float(_golpe.get("ritmo", 1.0))
	mistura_golpe = minf(MISTURA_GOLPE, (float(t[2]) - float(t[0])) / ritmo * MISTURA_ATE_ACERTO)
	# com o suaviza_corpo.gd, é ele que leva a pose anterior até o começo do golpe
	_trocar(String(_golpe["clipe"]), float(t[0]), float(t[1]), mistura_golpe if corpo.suaviza == null else 0.0)
	_ritmo = ritmo
	_volta = _golpe.get("volta", [])
	var dur := float(t[1]) - float(t[0])
	return [dur / _ritmo, (float(t[2]) - float(t[0])) / dur]


func _trocar(clipe: String, ini: float, fim: float, mistura: float) -> void:
	_clipe = clipe
	_t = ini
	_fim = fim
	_de = _ult.duplicate()
	_mist = 0.0
	_mist_dur = mistura
	_ritmo = 1.0


func _ativa() -> bool:
	return GOLPES.has(corpo.familia()) and not corpo.montado and not corpo.morto and not corpo.escalando \
		and corpo.rolando <= 0.0 and not corpo.em_movimento() and not corpo.esquivando() \
		and (corpo.em_coreografia() or (corpo.carga <= 0.0 and (not corpo.em_golpe() or corpo.golpe_na_camada)))


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null:
		return
	var dt := delta
	if corpo.ap != null:
		dt *= corpo.ap.speed_scale  # a pausa do acerto vale para o golpe também
	var ativa := _ativa()
	if not ativa and (corpo.suaviza != null or (_peso_tronco <= 0.0 and _peso_pernas <= 0.0)):
		_ativa_ant = false
		_peso_tronco = 0.0
		_peso_pernas = 0.0
		_clipe = ""
		_ult.clear()
		return
	var andando: bool = corpo.vel > VEL_ANDA
	_andar_clipe(dt)
	var golpeando: bool = corpo.em_golpe() and corpo.golpe_na_camada
	# pernas do clipe só parado; o tronco também durante o golpe andando e no começo da volta. Mirando parado, da guarda vêm
	# só as pernas: o tronco e os braços ficam na pose de mira do corpo.gd
	var parado := _clipe in PARADOS
	var quer_t := 1.0 if ativa and (golpeando or (not andando and not corpo.mira and not (parado and corpo.familia() in BRACOS_DO_CORPO))) else 0.0
	var quer_p := 1.0 if ativa and not andando else 0.0
	_peso_tronco = move_toward(_peso_tronco, quer_t, dt * (ENTRA if quer_t > _peso_tronco else (SAI if ativa else ENTRA)))
	_peso_pernas = move_toward(_peso_pernas, quer_p, dt * (ENTRA if golpeando or not ativa else SAI))
	var comecou: bool = corpo.suaviza != null and golpeando and corpo.golpe_n != _golpe_ant
	_golpe_ant = corpo.golpe_n
	if corpo.suaviza != null and (ativa != _ativa_ant or comecou or corpo.mira != _mira_ant):
		# mudou de ação: quem faz a passagem é o suaviza_corpo.gd
		_peso_tronco = quer_t
		_peso_pernas = quer_p
	_ativa_ant = ativa
	_mira_ant = corpo.mira
	_mist += dt
	_misturar(sk, dt)


## Avança o clipe; no fim do golpe vai para a volta à guarda e, no fim dela, para a guarda.
func _andar_clipe(dt: float) -> void:
	var guarda := PARADO_LIVRE if corpo.familia() == "soco" else PARADO
	if corpo.guarda == "muralha" and _clipes.has(PARADO_MURALHA):
		guarda = PARADO_MURALHA
	if _clipe == "":
		_trocar(guarda, 0.0, 0.0, 0.0)
		return
	_t += dt * _ritmo
	if _clipe in PARADOS:
		if _clipe != guarda:
			_trocar(guarda, 0.0, 0.0, MISTURA_PARADO)  # trocou de arma, ou ergueu e baixou o escudo
		_t = fmod(_t, float(_clipes[_clipe]["dur"]))
		return
	if _t < _fim:
		return
	if _volta.is_empty():
		_trocar(guarda, 0.0, 0.0, MISTURA_PARADO)
	else:
		var v := _volta
		_volta = []
		var mesmo: bool = String(v[0]) == _clipe
		_trocar(String(v[0]), float(v[1]), float(_clipes[v[0]]["dur"]) - 0.1, 0.0 if mesmo else MISTURA_VOLTA)


func _misturar(sk: Skeleton3D, dt: float) -> void:
	var c: Dictionary = _clipes[_clipe]
	var a: Animation = c["anim"]
	var rot: Dictionary = c["rot"]
	var u := 1.0
	if _mist < _mist_dur and not _de.is_empty():
		u = smoothstep(0.0, 1.0, _mist / _mist_dur)
	# pose do clipe neste instante, já misturada com a de onde veio
	var parado := _clipe == PARADO
	# clipe em laço (TreeChopping; a Godot tira o "_Loop" do nome): o golpe atravessa a emenda
	var t := fmod(_t, float(c["dur"])) if _t > float(c["dur"]) else _t
	var g: Dictionary = _clipes[GUARDA[0]]
	for i in rot:
		var q := a.rotation_track_interpolate(rot[i], t)
		if parado and g["rot"].has(i):
			q = (g["anim"] as Animation).rotation_track_interpolate(g["rot"][i], GUARDA[1]).slerp(q, GUARDA_AGACHA)
		if u < 1.0 and _de.has(i):
			q = (_de[i] as Quaternion).slerp(q, u)
		_ult[i] = q
	var o: Dictionary = corpo._o
	var hip: int = o["Hips"]
	var golpe_agora: bool = not _golpe.is_empty() and _clipe == String(_golpe["clipe"])
	var quer_base := float(_golpe.get("base", 0.0)) if golpe_agora and corpo.em_golpe() else 0.0
	_peso_base = move_toward(_peso_base, quer_base, dt * (7.0 if quer_base > 0.0 else 3.5))
	var descanso: Vector3 = corpo._p("Hips")
	if int(c["pos"]) >= 0:
		var ps := a.position_track_interpolate(int(c["pos"]), t)
		if parado:
			ps = (g["anim"] as Animation).position_track_interpolate(int(g["pos"]), GUARDA[1]).lerp(ps, GUARDA_AGACHA)
		var p: Vector3 = corpo._a * ps * corpo._k
		# quem anda é o jogador: do quadril do clipe fica só a altura
		p = Vector3(descanso.x, p.y, descanso.z)
		if u < 1.0 and _de.has(""):
			p = (_de[""] as Vector3).lerp(p, u)
		_ult[""] = p

	# base aberta da estocada: só quadril e pernas (o tronco usa a direção do quadril do clipe, guardada antes)
	var pernas := _ult
	if _peso_base > 0.0:
		pernas = _ult.duplicate()
		var b: Dictionary = _clipes[BASE_ABERTA[0]]
		var ba: Animation = b["anim"]
		for nome in PERNAS + ["Hips"]:
			var i: int = o[nome]
			if pernas.has(i) and b["rot"].has(i):
				pernas[i] = (pernas[i] as Quaternion).slerp(ba.rotation_track_interpolate(b["rot"][i], BASE_ABERTA[1]), _peso_base)
		var by: Vector3 = corpo._a * ba.position_track_interpolate(int(b["pos"]), BASE_ABERTA[1]) * corpo._k
		pernas[""] = (_ult.get("", descanso) as Vector3).lerp(Vector3(descanso.x, by.y, descanso.z), _peso_base)
	# o tronco sai da direção do clipe no mundo, não da relativa ao quadril: assim o giro do golpe aparece inteiro
	# mesmo com o quadril no ritmo da corrida
	var q_hip_clipe: Quaternion = _ult[hip]
	var q_hip_antes := sk.get_bone_pose_rotation(hip)
	var q_hip := q_hip_antes.slerp(pernas[hip], _peso_pernas)
	var esp: int = o["Spine"]
	var q_esp := (q_hip.inverse() * q_hip_clipe * (_ult[esp] as Quaternion)).normalized()
	if _peso_pernas > 0.0:
		sk.set_bone_pose_rotation(hip, q_hip)
		var alvo: Vector3 = pernas.get("", descanso)
		sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip).lerp(corpo._a_inv * alvo / corpo._k, _peso_pernas))
		for nome in PERNAS:
			_osso(sk, o[nome], _peso_pernas, pernas)
	# o tronco que já estava lá também não gira junto com o quadril novo
	var q_esp_antes := (q_hip.inverse() * q_hip_antes * sk.get_bone_pose_rotation(esp)).normalized()
	sk.set_bone_pose_rotation(esp, q_esp_antes.slerp(q_esp, _peso_tronco))
	for nome in TRONCO:
		_osso(sk, o[nome], _peso_tronco)
	_cabeca = move_toward(_cabeca, CABECA if parado or _clipe == PARADO_MURALHA else 0.0, dt * 3.0)
	if _cabeca > 0.0 and _peso_tronco > 0.0:
		var b: Basis = corpo._base("Head")
		corpo._por_base("Head", b.slerp(corpo._b("Head"), _cabeca * _peso_tronco))
	if corpo.duas_maos() and corpo.punho != null and _peso_tronco > 0.0:
		_estocada(dt)
		_duas_maos()


func _osso(sk: Skeleton3D, i: int, peso: float, de: Dictionary = _ult) -> void:
	if de.has(i):
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(de[i], peso))


## Está num golpe ou voltando dele (mãos nuas: punhos fechados, mao_fechada.gd).
func batendo() -> bool:
	return _peso_tronco > 0.0 and _clipe != "" and not (_clipe in PARADOS)


## Lança: tronco e pernas vêm do soco cruzado do clipe; a mão direita empurra o cabo reto para a frente.
func _estocada(dt: float) -> void:
	var estoca: bool = _golpe.has("estoca") and _clipe == String(_golpe["clipe"])
	_peso_estoca = move_toward(_peso_estoca, 1.0 if estoca else 0.0, dt * 14.0)
	if _peso_estoca <= 0.0:
		return
	var p := 1.0
	var alto := float(_golpe.get("estoca", 0.0))
	if estoca:
		var t: Array = _golpe["t"]
		# puxa para trás e chega à frente no instante do acerto
		p = smoothstep(0.3, 1.0, (_t - float(t[0])) / (float(t[2]) - float(t[0])))
		_mira_estoca = Vector3(0.04, -0.06 + alto, 1.0).normalized()
	var peito: Vector3 = corpo._pos("Spine2")
	var mao := peito + Vector3(-0.2, -0.2 + alto * 0.6, -0.12).lerp(Vector3(-0.08, -0.06 + alto, 0.42), p)
	var base: Basis = corpo._menos_torcido("Right", corpo._base_da_mao(_mira_estoca, Vector3(0, -1, 0)), 1.0)
	var peso := _peso_estoca * _peso_tronco
	var pulso: Vector3 = corpo._pos("RightHand").lerp(corpo._pulso(mao, base), peso)
	corpo._braco("Right", pulso, Vector3(-0.5, -0.5, -0.8).normalized(), (corpo._base("RightHand") as Basis).slerp(base, peso))


## Armas de duas mãos: a esquerda segura o cabo. Quando o braço esquerdo não alcança, a arma vem inteira para
## perto do corpo (as duas mãos juntas), em vez de a mão soltar do cabo.
func _duas_maos() -> void:
	var base: Basis = corpo._base("RightHand")
	var cabo: Vector3 = (base * (corpo.punho as Node3D).transform.basis.y).normalized()
	var pulso_d: Vector3 = corpo._pos("RightHand")
	var parada: float = corpo.LANCA_MAO_ESQ_GENTE if corpo.familia() == "lanca" else float(corpo.MAO_ESQ[corpo.tipo])
	var mao_e: Basis = corpo._mao_esq_base(cabo)
	var pulso_e: Vector3 = pulso_d + base * (corpo.punho as Node3D).position + cabo * parada - mao_e * corpo._palma_esq
	var ombro: Vector3 = corpo._pos("LeftArm")
	var alcance: float = (float(corpo._len["LeftBraco"]) + float(corpo._len["LeftAntebraco"])) * 0.96
	var falta := pulso_e.distance_to(ombro) - alcance
	if falta > 0.0:
		var puxa := (ombro - pulso_e).normalized() * falta * _peso_tronco
		pulso_e += puxa
		pulso_d += puxa
		corpo._braco("Right", pulso_d, _cotovelo("Right"), base)
	pulso_e = corpo._pos("LeftHand").lerp(pulso_e, _peso_tronco)
	corpo._braco("Left", pulso_e, Vector3(0.7, -0.7, -0.2).normalized(), (corpo._base("LeftHand") as Basis).slerp(mao_e, _peso_tronco), corpo.PULSO_SOLTO)


## Para onde o cotovelo dobra na pose atual.
func _cotovelo(lado: String) -> Vector3:
	var a: Vector3 = corpo._pos(lado + "Arm")
	var b: Vector3 = corpo._pos(lado + "ForeArm")
	var c: Vector3 = corpo._pos(lado + "Hand")
	var reta := (c - a).normalized()
	var fora := (b - a) - reta * (b - a).dot(reta)
	return fora.normalized() if fora.length() > 0.02 else Vector3(0, -0.6, -0.8)
