## Passagem suave entre as ações do corpo do jogador (corpo.gd): esquiva, golpe carregado, habilidade,
## salto, montar, levantar e cada golpe do combo. Fica no fim da pilha de poses, antes dos pés no terreno.
## Quando a ação muda, guarda quanto a pose nova está longe da que estava na tela e desfaz essa diferença aos
## poucos: o corpo parte sempre de onde estava. Por isso o Corpo e a camada de golpes trocam de uma vez nessas
## mudanças (duas misturas somadas davam pernas cruzando). Andar, correr e a volta do golpe à guarda têm a mistura deles.
## Também faz o tranco do tronco quando o jogador leva dano (susto), por cima de qualquer ação.
extends SkeletonModifier3D

## Quanto dura a passagem (s) ao entrar em cada ação; o que não está aqui usa PADRAO.
const DURA := {"rola": 0.13, "golpe": 0.18, "carga": 0.16, "mira": 0.16, "mov": 0.16, "sela": 0.28, "morto": 0.12,
	"beber": 0.16, "obra": 0.26, "reergue": 0.34, "reergue_puxa": 0.2, "levanta": 0.2, "pesca_lanca": 0.24, "pesca_espera": 0.3,
	"pesca_fisgou": 0.12, "pesca_puxa": 0.14, "pesca_enguia": 0.14, "harpa": 0.12, "harpa_mao": 0.22, "harpa_guarda": 0.14}
## Ao sair destas para qualquer outra a passagem dura pelo menos isto: levantar do joelho leva tempo.
const SAIDA := {"obra": 0.36, "reergue": 0.36, "pesca_espera": 0.3}
const PADRAO := 0.22
const SUSTO_DUR := 0.38
const SUSTO_ANG := deg_to_rad(24.0)

## Braços e pernas, do pai para o filho: [osso, para onde ele aponta]. Aqui a passagem é pela direção do osso no
## corpo e pelo giro em volta dele, separados: pela rotação pura, as pernas davam a volta por cima ao montar.
const MEMBROS := [["LeftUpLeg", "LeftLeg"], ["LeftLeg", "LeftFoot"], ["LeftFoot", "LeftToeBase"],
	["RightUpLeg", "RightLeg"], ["RightLeg", "RightFoot"], ["RightFoot", "RightToeBase"],
	["LeftArm", "LeftForeArm"], ["LeftForeArm", "LeftHand"], ["LeftHand", ""],
	["RightArm", "RightForeArm"], ["RightForeArm", "RightHand"], ["RightHand", ""]]

var corpo
## osso -> direção no espaço dele; osso -> rotação que estava na tela; osso -> [desvio da direção, giro em volta dela]
var _aponta := {}
var _saida_membro := {}
var _dif_membro := {}
var _acao := ""
var _antes := ""
var _saida: Array[Quaternion] = []
var _saida_quadril := Vector3.ZERO
var _dif: Array[Quaternion] = []
var _dif_quadril := Vector3.ZERO
var _medir_dif := 0
var _t := 1.0
var _dur := 1.0
var _susto_t := 0.0
var _susto_eixo := Vector3.RIGHT
var _susto_forca := 0.0


static func prender(quem, sk: Skeleton3D) -> Node:
	var c = load("res://scripts/suaviza_corpo.gd").new()
	c.name = "SuavizaCorpo"
	c.corpo = quem
	for m in MEMBROS:
		var d := Vector3.UP
		if m[1] != "":
			d = (quem._b(m[0]) as Basis).inverse() * ((quem._p(m[1]) as Vector3) - (quem._p(m[0]) as Vector3)).normalized()
		c._aponta[m[0]] = d
	sk.add_child(c)
	return c


## Levou dano: `para` é para onde o golpe empurra, no espaço do modelo (+Z é a frente do corpo).
func susto(para: Vector3, forca: float) -> void:
	if _susto_t > SUSTO_DUR * 0.6:
		return  # vários golpes juntos não fazem o corpo tremer
	var eixo := Vector3.UP.cross(para)
	_susto_eixo = eixo.normalized() if eixo.length() > 0.01 else Vector3.LEFT
	_susto_forca = forca
	_susto_t = SUSTO_DUR


## Esquece a pose anterior (o jogador voltou em outro lugar).
func cortar() -> void:
	_saida.clear()
	_t = _dur


## O que o corpo está fazendo. O número separa duas ações iguais em seguida.
func acao_agora() -> String:
	if corpo.morto:
		return "morto"
	if corpo.montado:
		return "sela"
	if corpo.esquivando():
		return "rola"
	if corpo.em_movimento():
		return "mov:%d" % corpo.mov_n
	if corpo.escalando:
		return "escala"
	if corpo.em_golpe():
		if corpo.golpe_na_harpa:
			return "harpa:%d" % corpo.golpe_n
		if corpo.golpe_na_coreo:
			return "coreo:%d" % corpo.golpe_n
		return "%s:%d" % ["combo" if corpo.golpe_na_camada else "golpe", corpo.golpe_n]
	if corpo.carga > 0.0 or corpo.preparo >= 0.0:
		return "carga"
	if corpo.mira:
		return "mira"
	if corpo.acao != "":
		return "%s:%d" % [corpo.acao, corpo.acao_n]
	if corpo.harpa != null and corpo.harpa.estado != 0:
		return "harpa_mao" if corpo.harpa.na_mao() else "harpa_guarda"
	return ""


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null:
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)  # a pausa do acerto vale aqui também
	var hip: int = corpo._o["Hips"]
	var n := sk.get_bone_count()
	var acao := acao_agora()
	if acao != _acao:
		_antes = _acao
		_acao = acao
		_medir_dif = 2
		if corpo.em_coreografia():
			# a coreografia já sai sozinha da pose que estava na tela
			_medir_dif = 0
			_t = _dur
	if _medir_dif > 0:
		# mede em dois quadros: o clipe que começou agora só aparece na pose do quadro seguinte
		_medir_dif -= 1
		if _saida.size() == n:
			_dif.resize(n)
			for i in n:
				_dif[i] = (_saida[i] * sk.get_bone_pose_rotation(i).inverse()).normalized()
			for m in MEMBROS:
				_dif_membro[m[0]] = _desvio(corpo._base(m[0]), _saida_membro[m[0]], _aponta[m[0]])
			_dif_quadril = _saida_quadril - sk.get_bone_pose_position(hip)
			_t = 0.0
			_dur = float(DURA.get(acao.get_slice(":", 0), PADRAO))
			if acao == "":
				_dur = maxf(_dur, float(SAIDA.get(_antes.get_slice(":", 0), 0.0)))
			if acao.begins_with("combo"):
				_dur = corpo.camada.mistura_golpe
	if _t < _dur:
		if _medir_dif == 0:
			_t += dt
		var falta := 1.0 - smoothstep(0.0, 1.0, _t / _dur)
		var novos := {}
		for m in MEMBROS:
			novos[m[0]] = corpo._base(m[0])
		for i in n:
			sk.set_bone_pose_rotation(i, Quaternion.IDENTITY.slerp(_dif[i], falta) * sk.get_bone_pose_rotation(i))
		sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) + _dif_quadril * falta)
		for m in MEMBROS:
			var volta := Quaternion.IDENTITY.slerp(_dif_membro[m[0]][0], falta)
			var b: Basis = Basis(volta) * (novos[m[0]] as Basis)
			corpo._por_base(m[0], Basis((b * (_aponta[m[0]] as Vector3)).normalized(), float(_dif_membro[m[0]][1]) * falta) * b)
	_saida.resize(n)
	for i in n:
		_saida[i] = sk.get_bone_pose_rotation(i)
	for m in MEMBROS:
		_saida_membro[m[0]] = corpo._base(m[0])
	_saida_quadril = sk.get_bone_pose_position(hip)
	if _susto_t > 0.0:
		_susto_t -= dt
		if not corpo.morto and not corpo.esquivando():
			_dobrar_tronco()


## Do osso na pose nova `para` a pose que estava na tela `de`: quanto a direção desvia e quanto ele gira nela.
static func _desvio(para: Basis, de: Basis, aponta: Vector3) -> Array:
	var d0 := (de * aponta).normalized()
	var volta := Quaternion((para * aponta).normalized(), d0)
	var resto := (de * (Basis(volta) * para).inverse()).get_rotation_quaternion()
	return [volta, wrapf(2.0 * atan2(Vector3(resto.x, resto.y, resto.z).dot(d0), resto.w), -PI, PI)]


## O tronco cede para o lado do golpe e volta; a cabeça compensa um pouco.
func _dobrar_tronco() -> void:
	var u := clampf(1.0 - _susto_t / SUSTO_DUR, 0.0, 1.0)
	var quanto := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.25, 1.0, u)) * _susto_forca
	var ang := SUSTO_ANG * quanto * (0.5 if corpo.em_golpe() else 1.0)
	for par in [["Spine", 0.45], ["Spine2", 0.55], ["Head", -0.4]]:
		corpo._por_base(par[0], Basis(_susto_eixo, ang * float(par[1])) * (corpo._base(par[0]) as Basis))
