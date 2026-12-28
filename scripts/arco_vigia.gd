## O arco dos vigias: pegar a flecha, acender o pano, puxar a corda, mirar e soltar (fogos_vila.gd diz em quê).
## A pose vai por cima das animações do modelo, como a dos ofícios (pose_oficio.gd): a mão esquerda se fecha no punho do
## arco e a direita na corda, a madeira dobra e a flecha passa por cima da mão. Só visual.
extends "res://scripts/pose_oficio.gd"

const Flecha = preload("res://scripts/flecha_fogo.gd")
## Momentos de cada flechada (s): pano aceso, corda solta e fim.
const ACENDE := 0.34
const SOLTA := 1.1
const CICLO := 1.6
## Atira de lado, com o ombro esquerdo para o alvo: quem manda no corpo (vigia.gd) o vira isto (rad) para a direita.
const DE_LADO := 0.8
## Medidas em alturas do corpo: da corda ao punho com o arco solto e puxado.
const FOLGADA := 0.1
const PUXADA := 0.31
## Quanto (em palmos da mão dele) a flecha passa acima do meio da mão que segura o arco.
const ACIMA := 0.45
## Pedaços de cada lâmina do arco e quanto cada um dobra (rad), solto e puxado.
const GOMOS := 4
const DOBRA := Vector2(0.075, 0.2)

## Para cima, quanto aponta (rad).
var mira := 0.3
var _arco: Node3D
var _aljava: Node3D
var _corda: Array = []
var _gomos: Array = []
var _flecha
var _soltou := false
## Da corda ao punho com o arco puxado (m), como ficou nos braços deste modelo.
var _puxada := 0.5
var _quando_solta := Callable()


## `costas`: do osso do peito até onde a aljava encosta na roupa (m), que muda em cada modelo.
static func dar(modelo: Node3D, dono: Node3D, alt: float, costas: float) -> SkeletonModifier3D:
	var sk := Tripo._esqueleto(modelo)
	if sk == null:
		return null
	var m: SkeletonModifier3D = load("res://scripts/arco_vigia.gd").new()
	m.name = "Arco"
	m.quem = dono
	m.altura = alt
	m.influence = 0.0
	sk.add_child(m)
	m._modelo = modelo
	m._fecha = MaoFechada.prender(sk)
	sk.skeleton_updated.connect(m._levar_ferramenta)
	m._montar_arco()
	m._montar_aljava(modelo, costas)
	return m


## Uma flechada; `quando_solta` recebe o lugar de onde a flecha sai.
func atirar(para_cima: float, quando_solta: Callable) -> void:
	mira = clampf(para_cima, -0.2, 1.15)
	fazer("arco_tiro")
	t = 0.0
	_soltou = false
	_quando_solta = quando_solta


## Leva o arco na mão, sem atirar (`sim`), ou guarda.
func levar(sim: bool) -> void:
	if acao != "arco_tiro" or not sim:
		fazer("arco_leva" if sim else "")
	if not sim:
		_quando_solta = Callable()


func atirando() -> bool:
	return acao == "arco_tiro"


func passar(delta: float) -> void:
	super(delta)
	_arco.visible = influence > 0.3
	_aljava.visible = _arco.visible
	if acao != "arco_tiro":
		_guardar_flecha()
		return
	if t > 0.24 and _flecha == null and not _soltou:
		_flecha = Flecha.new()
		_arco.add_child(_flecha)
	if t > ACENDE and _flecha != null:
		_flecha.acender()
	if t >= SOLTA and not _soltou:
		_soltou = true
		if _quando_solta.is_valid():
			_quando_solta.call(ponta())
		_quando_solta = Callable()
		_guardar_flecha()
	if t >= CICLO:
		fazer("arco_leva")


## De onde a flecha sai (a ponta dela, no mundo).
func ponta() -> Vector3:
	return quem.global_transform * (_punho(1.0) + _rumo() * 0.12)


func _guardar_flecha() -> void:
	if _flecha != null:
		_flecha.queue_free()
		_flecha = null


# ---------------------------------------------------------------- pose

func _rumo(sobe: float = 1.0) -> Vector3:
	var e := lerpf(-0.12, mira, sobe)
	return Vector3(-sin(DE_LADO) * _lado * cos(e), sin(e), -cos(DE_LADO) * cos(e))


## A mesma medida de _v(), mas com a frente virada para o alvo.
func _alvo(x: float, y: float, frente: float) -> Vector3:
	return _v(x, y, frente).rotated(Vector3.UP, DE_LADO * _lado)


func _sobe() -> float:
	return smoothstep(0.38, 0.8, t) - smoothstep(SOLTA + 0.16, CICLO, t) if _feita == "arco_tiro" else 0.0


func _puxa() -> float:
	return smoothstep(0.5, 0.92, t) if _feita == "arco_tiro" and t < SOLTA else 0.0


## Onde a flecha cruza o arco. Puxada, a corda para ao lado do rosto, sem a mão entrar nele.
func _punho(sobe: float) -> Vector3:
	return _v(-0.11, 0.57, 0.28).lerp(_alvo(0.1, 0.78, 0.12) + _rumo() * PUXADA * altura, sobe)


func _pose() -> Dictionary:
	if _feita != "arco_tiro":
		return {"dedos": [0.2, 1.0], "maos": _andar_com_ele}
	var sobe := _sobe()
	return {"giro": lerpf(0.0, -0.6, sobe), "incl": -0.15 * mira * sobe, "cabeca": -0.5 * maxf(mira, 0.0) * sobe, "rosto": lerpf(0.3, DE_LADO, smoothstep(0.1, 0.5, t)),
		"quadril": _v(0.0, -0.012 * sobe, 0.0), "pes": [_v(0.09, 0.0, -0.05), _v(-0.09, 0.0, 0.07)], "dedos": [smoothstep(0.08, 0.26, t) - 0.75 * smoothstep(SOLTA, SOLTA + 0.05, t), 1.0], "maos": _puxar.bind(sobe)}


## O arco na mão esquerda, quase em pé e com o pé dele para fora: deitado, ele atravessava a capa e as pernas.
func _andar_com_ele(sk: Skeleton3D) -> void:
	_segurar(sk, "Left", _v(-0.2, 0.56, 0.2) + _balanco(sk), Vector3(0.2 * _lado, 0.95, -0.2), Vector3(-_lado * 0.6, -0.8, 0.45))


## A esquerda no punho do arco e a direita na corda, com os dedos para o alvo e o cotovelo atrás da flecha.
func _puxar(sk: Skeleton3D, sobe: float) -> void:
	var rumo := _rumo(sobe)
	var cima := (Vector3.UP - rumo * rumo.y).normalized().rotated(rumo, 0.2 * _lado)  # um pouco deitado para a direita
	var acima := cima * ACIMA * float(_mao["Left"]["palmo"])
	var punho := _segurar(sk, "Left", _punho(sobe) - acima, cima, Vector3(-_lado * 0.8, -0.6, 0.3)).origin + acima
	var mao := _v(0.15, 0.52, -0.1).lerp(punho - rumo * lerpf(FOLGADA, PUXADA, _puxa()) * altura, smoothstep(0.08, 0.26, t))
	if t > SOLTA:
		# solta e a mão escorrega para trás
		var solta := punho - rumo * (PUXADA + 0.06 * smoothstep(SOLTA, SOLTA + 0.12, t)) * altura
		mao = solta.lerp(_v(0.15, 0.55, 0.05), smoothstep(SOLTA + 0.2, CICLO, t))
	_segurar(sk, "Right", mao, cima, Vector3(_lado * 0.6, -0.8, 0.45).lerp(Vector3(0, -0.15, 0) - rumo, sobe), rumo)


## O arco fica onde a mão esquerda se fechou, e a corda puxada onde a direita chegou.
func _levar_ferramenta() -> void:
	if not _ok or not _arco.visible or not Vista.ve(quem):
		return
	var sk := get_skeleton()
	var esq := _cabo(sk, "Left")
	var cima := esq.basis.y
	var punho := esq.origin + cima * ACIMA * float(_mao["Left"]["palmo"])
	var rumo := _rumo(_sobe())
	rumo = (rumo - cima * rumo.dot(cima)).normalized()
	# com a direita na corda, a flecha vai na linha entre as duas mãos; solta, o arco volta aos poucos ao da esquerda
	var linha := smoothstep(0.5, 0.92, t) - smoothstep(SOLTA, SOLTA + 0.2, t) if _feita == "arco_tiro" else 0.0
	if linha > 0.0:
		var fio := punho - _cabo(sk, "Right").origin
		rumo = rumo.slerp(fio.normalized(), linha)
		_puxada = fio.length()
		cima = (cima - rumo * cima.dot(rumo)).normalized()
	_arco.transform = Transform3D(Basis(cima.cross(-rumo), cima, -rumo), punho)
	_dobrar(_puxa())


## Por onde passa um cabo na mão fechada, como ela está agora.
func _cabo(sk: Skeleton3D, l: String) -> Transform3D:
	return Transform3D(_base(sk, l + "Hand"), _pos(sk, l + "Hand")) * (_mao[l]["cabo"] as Transform3D)


# ---------------------------------------------------------------- arco e aljava

## Punho na origem, lâminas subindo e descendo por Y, a corda do lado +Z (o do arqueiro) e a flecha para -Z.
func _montar_arco() -> void:
	_arco = Node3D.new()
	quem.add_child(_arco)
	_arco.visible = false
	var mad := Color(0.36, 0.23, 0.14)
	# o couro do punho fica abaixo da flecha, onde a mão segura
	Util.mesh(_arco, Util.cyl(0.024, 0.024, 0.21, 8), Color(0.17, 0.11, 0.08), Vector3(0, -0.055, 0))
	for k in [-0.15, 0.04]:
		Util.mesh(_arco, Util.cyl(0.027, 0.027, 0.018, 8), Color(0.45, 0.33, 0.17), Vector3(0, k, 0))
	var g := altura * 0.4 / GOMOS
	for s in [1.0, -1.0]:
		var pai: Node3D = _arco
		var lista: Array = []
		for i in GOMOS:
			var junta := Node3D.new()
			pai.add_child(junta)
			junta.position = Vector3(0, (0.07 if i == 0 else g) * s, 0)
			var grosso := lerpf(0.022, 0.009, float(i) / GOMOS)
			var fino := lerpf(0.022, 0.009, float(i + 1) / GOMOS)
			var m := Util.mesh(junta, Util.cyl(fino, grosso, g * 1.06, 7), mad.lightened(0.05 * i), Vector3(0, g * 0.5 * s, 0))
			m.scale = Vector3(1.25, s, 0.8)
			lista.append(junta)
			pai = junta
		var bico := Util.mesh(pai, Util.cyl(0.006, 0.012, 0.05, 6), Color(0.72, 0.66, 0.54), Vector3(0, (g + 0.015) * s, 0))
		bico.scale.y = s
		_gomos.append(lista)
		_corda.append(Util.mesh(_arco, Util.cyl(0.0045, 0.0045, 1.0, 4), Color(0.8, 0.76, 0.66)))
	_dobrar(0.0)


## `puxa` de 0 (solto) a 1 (corda no queixo): dobra as lâminas e estica a corda até a mão.
func _dobrar(puxa: float) -> void:
	var q := lerpf(DOBRA.x, DOBRA.y, puxa)
	var g := altura * 0.4 / GOMOS
	var pontas: Array[Vector3] = []
	for k in 2:
		var s := 1.0 if k == 0 else -1.0
		var p := Vector3(0, 0.07 * s, 0)
		for i in GOMOS:
			(_gomos[k][i] as Node3D).rotation.x = q * s
			p += Vector3(0, cos(q * (i + 1)) * s, sin(q * (i + 1))) * g
		pontas.append(p)
	var meio := Vector3(0, 0, lerpf(pontas[0].z, _puxada, puxa))
	for k in 2:
		var d := pontas[k] - meio
		var y := d.normalized()
		(_corda[k] as MeshInstance3D).transform = Transform3D(Basis(Vector3.RIGHT, y * d.length(), Vector3.RIGHT.cross(y)), (pontas[k] + meio) * 0.5)
	if _flecha != null:
		_flecha.position = meio


## Aljava de couro nas costas, com as penas para fora. O nome avisa o manto do Guarda do Sino (capa_viva.gd), que fica
## preso por baixo dela; para ele, o lado que encosta nas costas é z = 0 e +Z olha para trás.
func _montar_aljava(modelo: Node3D, costas: float) -> void:
	_aljava = Node3D.new()
	_aljava.name = "Aljava"
	_aljava.visible = false
	Equipamento.anexo(modelo, "UpperChest").add_child(_aljava)
	_aljava.transform = Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.42)) * Basis(Vector3.UP, PI), Vector3(-0.05, 0.02, -costas))
	var couro := Color(0.24, 0.15, 0.1)
	var meio := Vector3(0, 0, 0.066)
	Util.mesh(_aljava, Util.cyl(0.066, 0.052, 0.46, 9), couro, meio)
	Util.mesh(_aljava, Util.cyl(0.071, 0.071, 0.035, 9), couro.lightened(0.18), meio + Vector3(0, 0.2, 0))
	for i in 5:
		var a := TAU * i / 5.0
		var h := meio + Vector3(cos(a) * 0.032, 0.3 + 0.02 * (i % 2), sin(a) * 0.032)
		Util.mesh(_aljava, Util.cyl(0.006, 0.006, 0.18, 5), Flecha.MADEIRA, h)
		for r in 2:
			var pena := Util.mesh(_aljava, Util.box(Vector3(0.003, 0.09, 0.034)), Color(0.66, 0.63, 0.58), h + Vector3(0, 0.05, 0))
			pena.rotation.y = a + r * PI * 0.5


func _exit_tree() -> void:
	# o modelo do vigia mudou de nível: as peças presas nele vão junto; o arco fica no corpo
	if _arco != null and is_instance_valid(_arco):
		_arco.queue_free()
