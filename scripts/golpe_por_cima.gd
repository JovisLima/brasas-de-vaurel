## Golpe por cima da passada: toca um clipe só da cintura para cima enquanto as pernas seguem no "andar".
## É assim que o colosso soca, varre, arremessa e sente os golpes sem parar de avançar (inimigo_tripo.gd, golpe_andando e "dano").
## Roda depois do AnimationPlayer (SkeletonModifier3D) e só mistura rotações, com entrada e saída suaves.
extends SkeletonModifier3D

const ENTRA := 0.14
const SAI := 0.3
## Ossos que ficam com a passada: quadril, corpo das criaturas de patas, pernas, patas, pés, voltas da serpente e manto.
const DE_BAIXO := ["quadril", "corpo", "raiz", "perna", "pata", "pe_", "pe1", "pe2", "volta", "manto"]
## O tronco vira até isto para o lado do alvo (rad): as pernas continuam no rumo do sino.
const GIRO_MAX := 0.9

## Quem não gira só na coluna: {osso: quanto do giro ele leva}. O de quatro patas se curva inteiro para o lado do alvo.
var curva := {}
## Outros ossos que ficam com a passada: no de quatro patas, o peito também anda (as pernas da frente saem dele).
var anda_com: Array = []
var _anim: Animation
## [trilha, osso] do clipe atual.
var _trilhas: Array = []
var _t := 0.0
var _vel := 1.0
var _giro := 0.0
var _ossos_giro: Array = []  # [osso, quanto do giro]
var _cache := {}
## Sem clipe próprio de varrida: o tronco vira de um lado ao outro durante o golpe.
var _varre := false
## Tronco virado por cima de um golpe de corpo inteiro (inimigo_tripo.golpe_inteiro): vai até `_torce_ate` em `_torce_em` s.
var _torcao := 0.0
var _torce_de := 0.0
var _torce_ate := 0.0
var _torce_em := 0.0
var _torce_t := 0.0
## Clipe cortado no meio (por outro, ou por parar): [clipe, trilhas, instante, peso, giro]. Some em ENTRA s, senão o tronco pula.
var _corte: Array = []
var _corte_left := 0.0


func tocando() -> bool:
	return _anim != null


## Toca `anim` na velocidade `vel`; `giro` vira o tronco (rad, positivo = para a esquerda do colosso).
## `sem`: lado que fica com a passada ("_d" ou "_e"), para um golpe de dois braços virar de um só.
func tocar(anim: Animation, vel: float, giro: float = 0.0, sem: String = "", varre: bool = false) -> void:
	_cortar()
	_anim = anim
	_trilhas = _de_cima(anim)
	if sem != "":
		var esq := get_skeleton()
		_trilhas = _trilhas.filter(func(tr): return not (esq.get_bone_name(tr[1]) + "_").contains(sem + "_"))
	_varre = varre
	_t = 0.0
	_vel = vel
	_giro = clampf(giro, -GIRO_MAX, GIRO_MAX)
	_acordar()


func parar() -> void:
	_cortar()
	_anim = null
	_acordar()


func _cortar() -> void:
	if _anim != null and _peso() > 0.01:
		_corte = [_anim, _trilhas, _t, _peso(), _giro_do_golpe() * _peso()]
		_corte_left = ENTRA


## Só trabalha enquanto tiver o que misturar.
func _acordar() -> void:
	active = _anim != null or _corte_left > 0.0 or _torcao != 0.0 or _torce_ate != 0.0
	set_process(active)


## Quanto o clipe manda agora: entra em ENTRA s e larga nos últimos SAI s.
func _peso() -> float:
	return smoothstep(0.0, ENTRA, _t / _vel) * smoothstep(0.0, SAI, (_anim.length - _t) / _vel)


func _giro_do_golpe() -> float:
	if _varre:
		return clampf(_giro, -0.3, 0.3) + lerpf(0.9, -0.9, smoothstep(0.42, 0.68, _t / _anim.length))
	return _giro


## Vira o tronco até `ate` (rad, positivo = esquerda do colosso) em `em` segundos, por cima do clipe que estiver tocando.
func torcer(ate: float, em: float) -> void:
	_torce_de = _torcao
	_torce_ate = clampf(ate, -GIRO_MAX, GIRO_MAX)
	_torce_em = maxf(0.05, em)
	_torce_t = 0.0
	if _trilhas.is_empty() and _ossos_giro.is_empty():
		_achar_osso_do_giro()
	_acordar()


func _de_cima(anim: Animation) -> Array:
	if _cache.has(anim):
		return _cache[anim]
	var esq := get_skeleton()
	var r: Array = []
	for i in anim.get_track_count():
		if anim.track_get_type(i) != Animation.TYPE_ROTATION_3D:
			continue
		var nome := String(anim.track_get_path(i).get_concatenated_subnames())
		var osso := esq.find_bone(nome)
		if osso < 0 or (DE_BAIXO + anda_com).any(func(p): return nome.begins_with(p)):
			continue
		r.append([i, osso])
	_achar_osso_do_giro()
	_cache[anim] = r
	return r


## Quem não tem cintura (o Carapaçu, um casco só) não vira o tronco: vira o corpo inteiro (`torce` 0 no kit).
func _achar_osso_do_giro() -> void:
	_ossos_giro.clear()
	var quem := curva if not curva.is_empty() else {"coluna": 1.0}
	for nome: String in quem:
		var osso := get_skeleton().find_bone(nome)
		if osso >= 0:
			_ossos_giro.append([osso, float(quem[nome])])


func _process(delta: float) -> void:
	if _torcao != _torce_ate:
		_torce_t += delta
		_torcao = _torce_ate if _torce_t >= _torce_em else lerpf(_torce_de, _torce_ate, smoothstep(0.0, 1.0, _torce_t / _torce_em))
		_acordar()
	if _corte_left > 0.0:
		_corte_left -= delta
		_acordar()
	if _anim == null:
		return
	_t += delta * _vel
	if _t >= _anim.length:
		parar()


func _process_modification() -> void:
	var esq := get_skeleton()
	if esq == null:
		return
	var giro := _torcao
	if _corte_left > 0.0:
		var some := _corte_left / ENTRA
		_misturar(esq, _corte[0], _corte[1], _corte[2], _corte[3] * some)
		giro += _corte[4] * some
	if _anim != null:
		_misturar(esq, _anim, _trilhas, _t, _peso())
		giro += _giro_do_golpe() * _peso()
	_virar(esq, giro)


func _misturar(esq: Skeleton3D, anim: Animation, trilhas: Array, t: float, k: float) -> void:
	for tr in trilhas:
		var alvo: Quaternion = anim.rotation_track_interpolate(tr[0], t)
		esq.set_bone_pose_rotation(tr[1], esq.get_bone_pose_rotation(tr[1]).slerp(alvo, k))


## Gira o tronco em volta da vertical do modelo, não do osso.
func _virar(esq: Skeleton3D, giro: float) -> void:
	if absf(giro) < 0.01:
		return
	for o in _ossos_giro:
		var pai := esq.get_bone_parent(o[0])
		var base := esq.get_bone_global_pose(pai).basis.orthonormalized() if pai >= 0 else Basis.IDENTITY
		var eixo := (base.inverse() * Vector3.UP).normalized()
		esq.set_bone_pose_rotation(o[0], Quaternion(eixo, giro * o[1]) * esq.get_bone_pose_rotation(o[0]))
