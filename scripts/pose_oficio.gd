## O que os moradores fazem com as mãos (varrer, martelar, rachar lenha, mexer a panela, sentar, dançar...).
## Os modelos só trazem as animações de andar e ficar parado, então a pose é feita aqui, por cima delas:
## cada ação diz onde ficam as mãos, os pés e a ferramenta, e os ossos são levados até lá.
## Espaço das contas: o do morador (olha para -Z, metros), com medidas em frações da altura dele.
extends SkeletonModifier3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const BALDE_ALTO := 0.36

const OSSOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
## Ações que só mexem nos braços: as pernas continuam na animação de andar.
const SO_BRACOS := ["carregar", "medo", "chuva", "tocha", "arco_leva", "balde_vazio", "balde_cheio"]
## Ações de uma vez só: começam do início, para casar com o que acontece no jogo (brigada.gd).
const UMA_VEZ := ["encher", "jogar", "acender"]
## Ferramenta de cada ação.
const FERRAMENTA := {"varrer": "vassoura", "martelar": "martelo", "consertar": "martelo", "rachar": "machado", "mexer": "colher", "milho": "tigela", "carregar": "lenha",
	"balde_vazio": "balde", "encher": "balde", "balde_cheio": "balde", "jogar": "balde", "tocha": "tocha", "acender": "tocha"}

var quem: Node3D
var altura := 1.7
var acao := ""
var t := 0.0
## Batidas dadas (martelo, machado): quem cuida do som olha este número mudar.
var batidas := 0
var _feita := ""
var _u_ant := 0.0
var _o := {}
var _rp := {}  # posição de descanso no espaço do morador
var _rb := {}  # giro de descanso
var _a := Transform3D.IDENTITY
var _esc := 1.0
var _ok := false
## Altura do ombro contra a de um adulto (até 1): em criança e gente curvada, a mão desce para não tapar o rosto.
var _ombro := 1.0
var _lado := 1.0  # +1 se a direita do corpo é +X
var _ferramentas := {}


static func criar(modelo: Node3D, dono: Node3D, alt: float) -> SkeletonModifier3D:
	var sk: Skeleton3D = null
	for s in modelo.find_children("*", "Skeleton3D", true, false):
		sk = s
		break
	if sk == null:
		return null
	var m: SkeletonModifier3D = new()
	m.quem = dono
	m.altura = alt
	m.influence = 0.0
	sk.add_child(m)
	return m


func _preparar(sk: Skeleton3D) -> bool:
	for i in sk.get_bone_count():
		var nome := sk.get_bone_name(i)
		for o in OSSOS:
			if nome == o or nome.ends_with(":" + o) or nome.ends_with("_" + o):
				_o[o] = i
	for o in OSSOS:
		if not _o.has(o):
			return false
	# nos modelos do Meshy a coluna vem com os nomes trocados (Spine2 embaixo): vale a ordem dos ossos
	var coluna := [_o["Spine"], _o["Spine1"], _o["Spine2"]]
	coluna.sort()
	for i in 3:
		_o[["Spine", "Spine1", "Spine2"][i]] = coluna[i]
	_a = quem.global_transform.affine_inverse() * sk.global_transform
	_esc = _a.basis.get_scale().x
	for o in OSSOS:
		var g := _a * sk.get_bone_global_rest(_o[o])
		_rp[o] = g.origin
		_rb[o] = g.basis.orthonormalized()
	_lado = signf((_rp["RightArm"] as Vector3).x)
	_ombro = clampf((_rp["RightArm"] as Vector3).y / (altura * 0.8), 0.6, 1.0)
	return true


## Troca a ação ("" = nenhuma). A pose entra e sai aos poucos.
func fazer(nome: String) -> void:
	if nome == acao:
		return
	acao = nome
	if nome != "":
		_feita = nome
		t = 0.0 if nome in UMA_VEZ else randf() * 3.0
		_u_ant = 0.0


func passar(delta: float) -> void:
	t += delta
	influence = move_toward(influence, 1.0 if acao != "" else 0.0, delta * 3.5)
	active = influence > 0.001
	var f: String = FERRAMENTA.get(_feita, "") if influence > 0.35 else ""
	for k in _ferramentas:
		_ferramentas[k].visible = k == f
	if f != "" and not _ferramentas.has(f):
		_ferramentas[f] = _criar_ferramenta(f)
	if f == "balde":
		# cheio depois do mergulho no poço, vazio depois de jogar
		_ferramentas[f].get_node("Agua").visible = _feita == "balde_cheio" or (_feita == "encher" and t > 1.2) or (_feita == "jogar" and t < 0.6)


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or quem == null or _feita == "":
		return
	if not _ok:
		if not quem.is_inside_tree() or not _preparar(sk):
			return
		_ok = true
	_a = quem.global_transform.affine_inverse() * sk.global_transform
	_posar(sk, _pose())


# ---------------------------------------------------------------- as ações

func _v(x: float, y: float, frente: float) -> Vector3:
	return Vector3(x * _lado, y, -frente) * altura


func _batida(u: float, em: float) -> void:
	if _u_ant < em and u >= em:
		batidas += 1
	_u_ant = u


## Mãos (d/e), quadril (deslocamento), giro e inclinação do tronco, cabeça, pés e a linha da ferramenta
## [ponta de cima, ponta de baixo].
func _pose() -> Dictionary:
	match _feita:
		"varrer":
			var c := sin(t * 2.7)
			var cima := _v(0.05 - 0.09 * c, 0.8 * _ombro, 0.17 + 0.25 * (1.0 - _ombro))
			var baixo := _v(0.3 * c, 0.015, 0.4)
			return {"d": cima.lerp(baixo, 0.12), "e": cima.lerp(baixo, 0.42), "giro": -0.28 * c, "incl": 0.2, "cabeca": 0.3, "quadril": _v(0.02 * c, -0.015, 0.0), "linha": [cima, baixo]}
		"martelar", "consertar":
			var alto := 0.16 if _feita == "consertar" else 0.0
			var u := fmod(t / 0.95, 1.0)
			_batida(u, 0.66)
			var k := smoothstep(0.0, 0.5, u) - smoothstep(0.55, 0.66, u)
			var mao := _v(0.15, 0.56 + alto, 0.33).lerp(_v(0.21, 0.9 + alto * 0.5, 0.1), k)
			var dir := (_v(-0.03, -0.05, 0.2)).lerp(_v(0.02, 0.18, -0.1), k).normalized()
			return {"d": mao, "e": _v(-0.13, 0.54 + alto, 0.32), "giro": 0.22 * k - 0.05, "incl": 0.2 - 0.12 * k, "cabeca": 0.3 - alto, "quadril": Vector3.ZERO, "linha": [mao - dir * 0.05, mao + dir * 0.2 * altura]}
		"rachar":
			var u := fmod(t / 2.1, 1.0)
			_batida(u, 0.62)
			var k := smoothstep(0.08, 0.45, u) - smoothstep(0.53, 0.62, u)
			var mao := _v(0.03, 0.47, 0.3).lerp(_v(0.07, 1.02, 0.06), k)
			var dir := _v(0.0, -0.09, 0.3).lerp(_v(0.0, 0.2, -0.22), k).normalized()
			return {"d": mao + dir * 0.1 * altura, "e": mao, "giro": 0.1 * k, "incl": 0.42 - 0.5 * k, "cabeca": 0.25 - 0.15 * k, "quadril": _v(0.0, -0.05 * (1.0 - k), -0.04 * (1.0 - k)), "linha": [mao - dir * 0.04, mao + dir * 0.36 * altura]}
		"mexer":
			var r := Vector3(cos(t * 2.4), 0, sin(t * 2.4)) * 0.055 * altura
			var mao := _v(0.09, 0.62, 0.3) + r
			return {"d": mao, "e": _v(-0.18, 0.56, 0.03), "giro": -0.05 + 0.05 * sin(t * 2.4), "incl": 0.16, "cabeca": 0.3, "quadril": Vector3.ZERO, "linha": [mao + _v(0.01, 0.05, -0.02), _v(0.02, 0.32, 0.38) + r * 0.7]}
		"milho":
			var u := fmod(t / 1.7, 1.0)
			var k := smoothstep(0.0, 0.3, u) - smoothstep(0.55, 0.95, u)
			var alto := 0.4 + 0.6 * _ombro
			var tigela := _v(-0.08, 0.57 * alto, 0.2)
			return {"d": (tigela + _v(0.04, 0.05, 0.0)).lerp(_v(0.24, 0.6 * alto, 0.34), k), "e": tigela, "giro": 0.25 * k - 0.1, "incl": 0.14, "cabeca": 0.32, "quadril": Vector3.ZERO, "linha": [tigela + Vector3(0, 0.05, 0), tigela]}
		"sentar":
			var aquece := smoothstep(0.1, 0.5, sin(t * 0.32))
			var b := sin(t * 1.1) * 0.006
			var assento: float = 0.46 - _rp["Hips"].y
			var pes := 0.27
			return {"d": _v(0.1, 0.36, 0.2).lerp(_v(0.07, 0.42 + b, 0.33), aquece), "e": _v(-0.1, 0.36, 0.2).lerp(_v(-0.07, 0.42 - b, 0.33), aquece), "giro": sin(t * 0.4) * 0.08, "incl": 0.1 + 0.12 * aquece,
				"cabeca": 0.12, "quadril": Vector3(0, assento, 0.04), "pes": [_v(0.07, 0.0, pes), _v(-0.07, 0.0, pes)]}
		"dancar":
			var pulo := absf(sin(t * 5.2))
			var c := sin(t * 2.6)
			var ergue := maxf(sin(t * 5.2), 0.0)
			var ergue2 := maxf(-sin(t * 5.2), 0.0)
			return {"d": _v(0.2, 0.98 + 0.07 * sin(t * 5.2), 0.08), "e": _v(-0.2, 0.98 - 0.07 * sin(t * 5.2), 0.08), "giro": 0.4 * c, "incl": -0.05, "cabeca": -0.12, "quadril": _v(0.03 * c, 0.02 * pulo - 0.02, 0.0),
				"pes": [_v(0.06, 0.1 * ergue, 0.05 * ergue), _v(-0.06, 0.1 * ergue2, 0.05 * ergue2)]}
		"palmas":
			var k := absf(sin(t * 6.0))
			return {"d": _v(0.015 + 0.1 * k, 0.74 * _ombro, 0.24), "e": _v(-0.015 - 0.1 * k, 0.74 * _ombro, 0.24), "giro": 0.1 * sin(t * 1.5), "incl": 0.02, "cabeca": -0.06, "quadril": _v(0.02 * sin(t * 3.0), -0.008 * k, 0.0)}
		"olhar":
			return {"d": _v(0.06, 0.95, 0.09), "e": _v(-0.17, 0.55, 0.03), "giro": 0.35 * sin(t * 0.5), "incl": 0.03, "cabeca": -0.05, "quadril": Vector3.ZERO}
		"carregar":
			var s := sin(t * 7.0) * 0.008
			return {"d": _v(0.13, 0.58 + s, 0.2), "e": _v(-0.13, 0.58 + s, 0.2), "linha": [_v(0.2, 0.62 + s, 0.21), _v(-0.2, 0.62 + s, 0.21)]}
		"balde_vazio":
			# numa mão só, balançando ao lado do corpo; a outra segue a corrida
			var mao := _v(0.19, 0.45 * _ombro, 0.06 + 0.05 * sin(t * 9.0))
			return {"d": mao, "linha": [mao, mao + _v(0.02, -0.2, -0.05 * sin(t * 9.0))]}
		"balde_cheio":
			# pesado: as duas mãos na alça, na frente do corpo
			var s := sin(t * 9.0) * 0.012
			var alca := _v(0.03, 0.52 * _ombro + s, 0.24)
			return {"d": alca + _v(0.045, 0.0, 0.0), "e": alca - _v(0.045, 0.0, 0.0), "linha": [alca, alca + _v(0.0, -0.2, 0.02 + s)]}
		"encher":
			# debruça na mureta, mergulha o balde e puxa cheio
			var k := smoothstep(0.3, 0.9, t) - smoothstep(1.25, 2.0, t)
			var alca := _v(0.02, 0.68, 0.33).lerp(_v(0.02, 0.5, 0.43), k)
			return {"d": alca + _v(0.045, 0.0, 0.0), "e": alca - _v(0.045, 0.0, 0.0), "giro": 0.05 * k, "incl": 0.18 + 0.5 * k, "cabeca": 0.25, "quadril": _v(0.0, -0.01 * k, -0.05 * k), "linha": [alca, alca + _v(0.0, -0.2, 0.0)]}
		"jogar":
			# leva o balde para trás e joga para a frente, de baixo para cima
			var tras := smoothstep(0.0, 0.38, t) - smoothstep(0.4, 0.62, t)
			var sobe := smoothstep(0.4, 0.66, t) - 0.7 * smoothstep(0.8, 1.1, t)
			var mao := _v(0.03, 0.5, 0.24) + _v(0.14, -0.05, -0.12) * tras + _v(0.0, 0.2, 0.14) * sobe
			var fundo := _v(0.0, -0.2, 0.0).lerp(_v(0.05, -0.17, -0.12), tras).lerp(_v(0.0, 0.02, -0.2), sobe)
			return {"d": mao + _v(0.05, 0.0, 0.0), "e": mao + _v(-0.05, -0.02, 0.02), "giro": -0.45 * tras + 0.15 * sobe, "incl": 0.2 + 0.1 * tras - 0.08 * sobe, "cabeca": 0.05, "quadril": _v(0.0, -0.03 * tras, 0.03 * sobe), "linha": [mao, mao + fundo]}
		"medo", "chuva":
			# as mãos na cabeça: de susto, ou para se cobrir da chuva
			var s := sin(t * 11.0) * 0.012
			return {"d": _v(0.11, 0.97 + s, 0.05), "e": _v(-0.11, 0.97 - s, 0.05)}
		"tocha":
			var mao := _v(0.17, 0.66 * _ombro + 0.006 * sin(t * 6.0), 0.22)
			return {"d": mao, "linha": [mao + _v(0.02, 0.2, 0.05), mao]}
		"acender":
			# debruça e encosta a tocha no pé do fogo
			var k := smoothstep(0.0, 0.5, t)
			var mao := _v(0.17, 0.66 * _ombro, 0.22).lerp(_v(0.09, 0.47, 0.32), k)
			return {"d": mao, "e": _v(-0.17, 0.42, 0.12), "giro": 0.12 * k, "incl": 0.38 * k, "cabeca": 0.2 * k, "quadril": _v(0.0, -0.05 * k, -0.04 * k),
				"linha": [mao + _v(0.02, 0.2, 0.05).lerp(_v(-0.03, -0.06, 0.2), k), mao]}
	return {}


# ---------------------------------------------------------------- ossos

func _pos(sk: Skeleton3D, nome: String) -> Vector3:
	return _a * sk.get_bone_global_pose(_o[nome]).origin


func _base(sk: Skeleton3D, nome: String) -> Basis:
	return (_a.basis * sk.get_bone_global_pose(_o[nome]).basis).orthonormalized()


func _por(sk: Skeleton3D, nome: String, b: Basis, pos = null) -> void:
	var i: int = _o[nome]
	var ai := _a.basis.orthonormalized().inverse()
	var g := ai * b
	var pai := sk.get_bone_parent(i)
	var local := g
	if pai >= 0:
		local = sk.get_bone_global_pose(pai).basis.orthonormalized().inverse() * g
	sk.set_bone_pose_rotation(i, local.orthonormalized().get_rotation_quaternion())
	if pos != null:
		var ps: Vector3 = _a.affine_inverse() * (pos as Vector3)
		if pai >= 0:
			ps = sk.get_bone_global_pose(pai).affine_inverse() * ps
		sk.set_bone_pose_position(i, ps)


static func _quadro(d: Vector3, r: Vector3) -> Basis:
	var y := d.normalized()
	var z := r - y * r.dot(y)
	if z.length() < 0.001:
		z = Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)
		z -= y * z.dot(y)
	z = z.normalized()
	return Basis(y.cross(z), y, z)


func _apontar(sk: Skeleton3D, nome: String, filho: String, d: Vector3, ref: Vector3, ref0: Vector3) -> void:
	var d0: Vector3 = _rp[filho] - _rp[nome]
	_por(sk, nome, _quadro(d, ref) * _quadro(d0, ref0).inverse() * _rb[nome])


## Dois ossos até o alvo: devolve [junta, ponta].
static func _ik(raiz: Vector3, alvo: Vector3, l1: float, l2: float, polo: Vector3) -> Array:
	var para := alvo - raiz
	var d := clampf(para.length(), 0.05, (l1 + l2) * 0.995)
	var dir := para.normalized() if para.length() > 0.001 else Vector3.DOWN
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var lado := polo - dir * polo.dot(dir)
	if lado.length() < 0.001:
		lado = Vector3.BACK - dir * dir.z
	return [raiz + dir * a + lado.normalized() * h, raiz + dir * d]


func _posar(sk: Skeleton3D, p: Dictionary) -> void:
	if p.is_empty():
		return
	if not (_feita in SO_BRACOS):
		var giro := float(p.get("giro", 0.0)) * _lado
		var incl := float(p.get("incl", 0.0))
		var q: Vector3 = p.get("quadril", Vector3.ZERO)
		_por(sk, "Hips", Basis(Vector3.UP, giro * 0.3) * _rb["Hips"], _rp["Hips"] + q)
		# a coluna leva o giro e a inclinação aos poucos (inclinar para a frente = girar em -X)
		for par in [["Spine", 0.5, 0.35], ["Spine1", 0.75, 0.7], ["Spine2", 1.0, 1.0]]:
			_por(sk, par[0], Basis(Vector3.UP, giro * float(par[1])) * Basis(Vector3.RIGHT, -incl * float(par[2])) * _rb[par[0]])
		# "rosto": a cabeça olha para lá mesmo com o tronco virado (mirar o arco)
		var olha := float(p["rosto"]) * _lado if p.has("rosto") else giro * 0.5
		var cab := Basis(Vector3.UP, olha) * Basis(Vector3.RIGHT, -incl * 0.5 - float(p.get("cabeca", 0.0)))
		_por(sk, "Neck", Basis(Vector3.UP, giro * 0.7 if not p.has("rosto") else lerpf(giro, olha, 0.55)) * Basis(Vector3.RIGHT, -incl * 0.7 - float(p.get("cabeca", 0.0)) * 0.5) * _rb["Neck"])
		_por(sk, "Head", cab * _rb["Head"])
		# pés: no lugar do descanso ou onde a ação pede (sentar, dançar)
		var pes: Array = p.get("pes", [])
		for k in 2:
			var l: String = ["Right", "Left"][k]
			var pe: Vector3 = _rp[l + "Foot"]
			if not pes.is_empty():
				pe = Vector3(pes[k].x, pe.y + pes[k].y, pe.z + pes[k].z)
			var frente := Vector3(0.12 * signf(pe.x), 0.0, -1.0)
			var coxa: float = (_rp[l + "Leg"] - _rp[l + "UpLeg"]).length()
			var canela: float = (_rp[l + "Foot"] - _rp[l + "Leg"]).length()
			var raiz := _pos(sk, l + "UpLeg")
			var j := _ik(raiz, pe, coxa, canela, frente)
			_apontar(sk, l + "UpLeg", l + "Leg", j[0] - raiz, frente, Vector3.FORWARD)
			_apontar(sk, l + "Leg", l + "Foot", j[1] - j[0], frente, Vector3.FORWARD)
			_por(sk, l + "Foot", _rb[l + "Foot"])
			_por(sk, l + "ToeBase", _rb[l + "ToeBase"])
	for k in 2:
		var l: String = ["Right", "Left"][k]
		if not p.has(["d", "e"][k]):
			continue
		var mao: Vector3 = p["d"] if k == 0 else p["e"]
		var fora := _lado if k == 0 else -_lado
		var polo := Vector3(fora * 0.6, -0.8, 0.45)
		if mao.y > altura * 0.85:
			polo = Vector3(fora, -0.3, 0.2)
		var br: float = (_rp[l + "ForeArm"] - _rp[l + "Arm"]).length()
		var ab: float = (_rp[l + "Hand"] - _rp[l + "ForeArm"]).length()
		var raiz := _pos(sk, l + "Arm")
		var j := _ik(raiz, mao, br, ab, polo)
		_apontar(sk, l + "Arm", l + "ForeArm", j[0] - raiz, polo, Vector3.BACK)
		_apontar(sk, l + "ForeArm", l + "Hand", j[1] - j[0], polo, Vector3.BACK)
		_por(sk, l + "Hand", _base(sk, l + "ForeArm") * _rb[l + "ForeArm"].inverse() * _rb[l + "Hand"])
	var f: String = FERRAMENTA.get(_feita, "")
	if f != "" and p.has("linha") and _ferramentas.has(f):
		var cima: Vector3 = p["linha"][0]
		var baixo: Vector3 = p["linha"][1]
		var y := (cima - baixo).normalized()
		var x := y.cross(Vector3.FORWARD) if absf(y.z) < 0.95 else y.cross(Vector3.UP)
		if f == "tigela":
			y = Vector3.UP
			x = Vector3.RIGHT
		x = x.normalized()
		_ferramentas[f].transform = Transform3D(Basis(x, y, x.cross(y)), cima)


# ---------------------------------------------------------------- ferramentas

## Origem na ponta de cima, com a ferramenta descendo pelo -Y.
func _criar_ferramenta(f: String) -> Node3D:
	var n := Node3D.new()
	quem.add_child(n)
	var mad := Color(0.42, 0.29, 0.18)
	match f:
		"vassoura":
			var c := altura * 0.86
			Util.mesh(n, Util.cyl(0.016, 0.018, c * 0.78, 7), mad, Vector3(0, -c * 0.39, 0))
			Util.mesh(n, Util.cyl(0.035, 0.05, 0.09, 8), Color(0.45, 0.2, 0.13), Vector3(0, -c * 0.78, 0))
			var p := Util.mesh(n, Util.cyl(0.045, 0.13, c * 0.24, 9), Color(0.68, 0.55, 0.3), Vector3(0, -c * 0.88, 0))
			p.scale.z = 0.5
		"martelo":
			Util.mesh(n, Util.cyl(0.017, 0.02, altura * 0.22, 7), mad, Vector3(0, -altura * 0.11, 0))
			var h := Util.mesh(n, Util.box(Vector3(0.06, 0.065, 0.16)), Color(0.36, 0.36, 0.38), Vector3(0, -altura * 0.21, 0))
			h.rotation.y = PI / 2.0
		"machado":
			var c := altura * 0.4
			Util.mesh(n, Util.cyl(0.018, 0.021, c, 7), mad, Vector3(0, -c * 0.5, 0))
			Util.mesh(n, Util.box(Vector3(0.05, 0.07, 0.07)), Color(0.34, 0.34, 0.36), Vector3(0, -c * 0.93, 0))
			# lâmina: abre do cabo para o fio
			var l := Util.mesh(n, Util.cyl(0.085, 0.04, 0.12, 4), Color(0.5, 0.5, 0.52), Vector3(0, -c * 0.93, -0.09))
			l.rotation = Vector3(-PI / 2.0, 0, 0)
			l.scale.x = 0.22
		"colher":
			var c := altura * 0.33
			Util.mesh(n, Util.cyl(0.013, 0.014, c, 6), mad, Vector3(0, -c * 0.5, 0))
			Util.mesh(n, Util.sphere(0.04), mad, Vector3(0, -c, 0)).scale.z = 0.5
		"tigela":
			Util.mesh(n, Util.cyl(0.12, 0.07, 0.08, 12), Color(0.5, 0.34, 0.22), Vector3(0, -0.03, 0))
			Util.mesh(n, Util.cyl(0.1, 0.1, 0.02, 12), Color(0.85, 0.68, 0.3), Vector3(0, 0.008, 0))
		"balde":
			# alça na mão, balde pendurado embaixo dela (o mesmo balde que fica ao lado do poço)
			Tripo.peca(n, "pr_balde", BALDE_ALTO, Vector3(0, -BALDE_ALTO, 0), 0.0, 900)
			var agua := Util.mesh(n, Util.cyl(0.13, 0.13, 0.02, 14), Color(0.42, 0.62, 0.72), Vector3(0, -BALDE_ALTO * 0.3, 0))
			agua.name = "Agua"
		"tocha":
			Util.mesh(n, Util.cyl(0.022, 0.017, altura * 0.24, 7), mad, Vector3(0, -altura * 0.12, 0))
			Util.mesh(n, Util.cyl(0.04, 0.03, 0.09, 8), Color(0.2, 0.13, 0.09), Vector3(0, -0.03, 0))
			Fx.fogo(n, Vector3(0, -0.02, 0), 0.32, true, 4.0)
		"lenha":
			var c := altura * 0.4
			for q in [[-0.05, 0.0], [0.05, 0.0], [0.0, 0.08], [0.1, 0.075], [-0.09, 0.07]]:
				var tora := Util.mesh(n, Util.cyl(0.042, 0.046, c * (0.9 + 0.8 * absf(float(q[0]))), 8), Color(0.4 + float(q[1]), 0.28 + float(q[1]) * 0.7, 0.18), Vector3(float(q[1]), -c * 0.5, float(q[0])))
				tora.rotation.y = float(q[0]) * 20.0
	return n
