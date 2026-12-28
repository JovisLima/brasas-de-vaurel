## O que os moradores fazem com as mãos (varrer, martelar, rachar lenha, mexer a panela, sentar, dançar...).
## Os modelos só trazem as animações de andar e ficar parado, então a pose é feita aqui, por cima delas:
## cada ação diz onde ficam o tronco, os pés e as mãos, e os ossos são levados até lá. A ferramenta vem por último: ela
## fica onde a mão chegou de verdade, com o tamanho de braço e de mão de cada morador.
## Espaço das contas: o do morador (olha para -Z, metros), com medidas em frações da altura dele.
extends SkeletonModifier3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const MaoFechada = preload("res://scripts/mao_fechada.gd")
const Vista = preload("res://scripts/vista.gd")
const Tora = preload("res://scripts/tora.gd")
## Balde (m): altura com a alça, do alto da alça ao meio do corpo dele, e a largura do corpo a partir do meio.
const BALDE_ALTO := 0.36
const BALDE_MEIO := 0.24
const BALDE_RAIO := 0.145
## Quanto o punho dobra (rad) segurando um cabo e com a palma aberta: passando disso, a mão para e o cabo é que vai junto.
const DOBRA_CABO := 0.87
const DOBRA_PALMA := 1.05
## Segundos para passar de uma ação a outra (correr com o balde, encher, voltar correndo, jogar).
const TROCA := 0.22
## Vara da barca: segundos de uma remada e o comprimento (m).
const VARA_CICLO := 2.5
const VARA_COMP := 5.0

const OSSOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]
## Ações que só mexem nos braços: as pernas continuam na animação de andar.
const SO_BRACOS := ["carregar", "medo", "chuva", "tocha", "arco_leva", "balde_vazio", "balde_cheio"]
## Onde começam (s) as de uma vez só, para casar com o que acontece no jogo (brigada.gd), e o machado, que já começa
## subindo, para não nascer dentro da tora. As outras começam em qualquer ponto.
const COMECA := {"encher": 0.0, "jogar": 0.0, "acender": 0.0, "rachar": 0.6}
## Ferramenta de cada ação.
const FERRAMENTA := {"varrer": "vassoura", "martelar": "martelo", "consertar": "martelo", "rachar": "machado", "mexer": "colher", "milho": "tigela", "carregar": "lenha",
	"balde_vazio": "balde", "encher": "balde", "balde_cheio": "balde", "jogar": "balde", "tocha": "tocha", "acender": "tocha", "remar": "vara"}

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
## O modelo, os dedos dele (mao_fechada.gd) e, por lado: a mão em repouso ("cabo": onde passa um cabo na mão fechada, com
## +Y do mindinho para o indicador; "dedos" e "palma": para onde apontam; "palmo": do pulso ao nó dos dedos), tudo no osso.
var _modelo: Node3D
var _fecha = null
var _mao := {}
## A ferramenta, a partir do osso da mão direita, e a altura da cabeça (do pescoço ao alto).
var _presa := Transform3D.IDENTITY
var _cranio := 0.3
## Troca de ação: quanto já passou (0 a 1), e os ossos e a ferramenta no último quadro da ação de antes.
var _muda := 1.0
var _ultimo := {}
var _vinha := {}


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
	m._modelo = modelo
	m._fecha = MaoFechada.prender(sk)
	sk.skeleton_updated.connect(m._levar_ferramenta)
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
	if _fecha != null:
		var pre := sk.get_bone_name(_o["RightHand"]).trim_suffix("RightHand")
		for l in ["Right", "Left"]:
			var no_osso: Basis = sk.get_bone_global_rest(_o[l + "Hand"]).basis.orthonormalized().inverse()
			var no := MaoFechada.em(sk, pre, l + "HandMiddle1") - MaoFechada.em(sk, pre, l + "Hand")
			_mao[l] = {"cabo": Equipamento._punho_na_palma(_modelo, sk, pre + l + "Hand"), "dedos": no_osso * no.normalized(),
				"palma": no_osso * MaoFechada.palma(sk, pre, l), "palmo": no.length() * _esc}
		var topo := sk.find_bone(pre + "HeadTop_End")
		_cranio = (altura if topo < 0 else (_a * sk.get_bone_global_rest(topo)).origin.y) - (_rp["Head"] as Vector3).y
	return true


## Troca a ação ("" = nenhuma). A pose entra e sai aos poucos.
func fazer(nome: String) -> void:
	if nome == acao:
		return
	acao = nome
	if nome != "":
		if influence > 0.0:
			_vinha = _ultimo.duplicate()
			_muda = 0.0
		_feita = nome
		t = COMECA.get(nome, randf() * 3.0)
		_u_ant = 0.0


func passar(delta: float) -> void:
	t += delta
	_muda = minf(1.0, _muda + delta / TROCA)
	influence = move_toward(influence, 1.0 if acao != "" else 0.0, delta * 3.5)
	active = influence > 0.001
	var f: String = FERRAMENTA.get(_feita, "") if influence > 0.35 else ""
	for k in _ferramentas:
		_ferramentas[k].visible = k == f
	if f != "" and not _ferramentas.has(f):
		_ferramentas[f] = _criar_ferramenta(f)
	if _fecha != null and acao == "":
		_fecha.oficio = []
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
	# as batidas contam sempre (são elas que fazem o som); fora da tela, só isso
	var p := _pose()
	if Vista.ve(quem):
		_posar(sk, p)


# ---------------------------------------------------------------- as ações

func _v(x: float, y: float, frente: float) -> Vector3:
	return Vector3(x * _lado, y, -frente) * altura


func _batida(u: float, em: float) -> void:
	if _u_ant < em and u >= em:
		batidas += 1
	_u_ant = u


## Quadril (deslocamento), giro e inclinação do tronco, cabeça e pés; "d" e "e" levam os pulsos direito e esquerdo direto
## a um ponto; "maos" arruma as mãos depois do corpo e devolve onde fica a ferramenta; "dedos" é quanto cada mão fecha.
func _pose() -> Dictionary:
	match _feita:
		"varrer":
			var c := sin(t * 2.7)
			return {"giro": -0.28 * c, "incl": 0.2, "cabeca": 0.3, "quadril": _v(0.02 * c, -0.015, 0.0), "dedos": [1.0, 1.0], "maos": _varrer.bind(_v(0.3 * c, 0.015, 0.42))}
		"martelar", "consertar":
			var u := fmod(t / 0.95, 1.0)
			_batida(u, 0.66)
			var k := smoothstep(0.0, 0.5, u) - smoothstep(0.55, 0.66, u)
			var na_bigorna := _feita == "martelar"
			return {"giro": 0.22 * k - 0.05, "incl": 0.2 - 0.12 * k, "cabeca": 0.3 if na_bigorna else 0.14, "dedos": [1.0, 0.6 if na_bigorna else 0.3], "maos": (_martelar if na_bigorna else _consertar).bind(k)}
		"rachar":
			var u := fmod(t / 2.1, 1.0)
			_batida(u, 0.605)
			var k := smoothstep(0.08, 0.45, u) - smoothstep(0.53, 0.62, u)
			return {"giro": lerpf(0.3, 0.1, k), "incl": lerpf(0.62, -0.1, k), "cabeca": 0.12, "quadril": _v(0.0, -0.055, -0.07) * (1.0 - k), "dedos": [1.0, 1.0], "maos": _rachar.bind(k)}
		"mexer":
			return {"giro": -0.05 + 0.05 * sin(t * 2.4), "incl": 0.16, "cabeca": 0.3, "dedos": [1.0, 0.7], "maos": _mexer}
		"milho":
			var u := fmod(t / 1.7, 1.0)
			var k := smoothstep(0.0, 0.3, u) - smoothstep(0.55, 0.95, u)
			return {"giro": 0.25 * k - 0.1, "incl": 0.14, "cabeca": 0.32, "dedos": [0.7 - 0.6 * k, 0.0], "maos": _milho.bind(k)}
		"sentar":
			var aquece := smoothstep(0.1, 0.5, sin(t * 0.32))
			var assento: float = 0.46 - _rp["Hips"].y
			var pes := 0.27
			return {"giro": sin(t * 0.4) * 0.08, "incl": 0.1 + 0.12 * aquece, "cabeca": 0.12, "quadril": Vector3(0, assento, 0.04), "pes": [_v(0.07, 0.0, pes), _v(-0.07, 0.0, pes)],
				"dedos": [0.15, 0.15], "maos": _sentar.bind(aquece)}
		"dancar":
			var pulo := absf(sin(t * 5.2))
			var c := sin(t * 2.6)
			var ergue := maxf(sin(t * 5.2), 0.0)
			var ergue2 := maxf(-sin(t * 5.2), 0.0)
			return {"d": _v(0.2, 0.98 + 0.07 * sin(t * 5.2), 0.08), "e": _v(-0.2, 0.98 - 0.07 * sin(t * 5.2), 0.08), "giro": 0.4 * c, "incl": -0.05, "cabeca": -0.12, "quadril": _v(0.03 * c, 0.02 * pulo - 0.02, 0.0),
				"pes": [_v(0.06, 0.1 * ergue, 0.05 * ergue), _v(-0.06, 0.1 * ergue2, 0.05 * ergue2)]}
		"palmas":
			var k := absf(sin(t * 6.0))
			return {"giro": 0.1 * sin(t * 1.5), "incl": 0.02, "cabeca": -0.06, "quadril": _v(0.02 * sin(t * 3.0), -0.008 * k, 0.0), "dedos": [0.0, 0.0], "maos": _bater_palmas.bind(k)}
		"olhar":
			return {"d": _v(0.06, 0.95, 0.09), "e": _v(-0.17, 0.55, 0.03), "giro": 0.35 * sin(t * 0.5), "incl": 0.03, "cabeca": -0.05, "quadril": Vector3.ZERO}
		"carregar":
			return {"dedos": [0.0, 0.0], "maos": _carregar.bind(sin(t * 7.0) * 0.008)}
		"balde_vazio":
			# numa mão só, balançando ao lado do corpo; a outra segue a corrida
			return {"dedos": [1.0, -1.0], "maos": _balde_na_mao.bind(sin(t * 9.0))}
		"balde_cheio":
			# pesado: abraçado na frente do corpo, com uma palma de cada lado
			return {"dedos": [0.25, 0.25], "maos": _levar_balde.bind(sin(t * 9.0) * 0.012)}
		"encher":
			# debruça, apoia o balde na mureta (poco_vila.gd) e o traz de volta cheio; criança segura na altura do peito
			var k := smoothstep(0.3, 0.9, t) - smoothstep(1.25, 2.0, t)
			var na_mureta := Vector3(0, minf(1.08, _rp["RightArm"].y + 0.1), -0.6)
			return {"incl": 0.12 + 0.4 * k, "cabeca": 0.2, "quadril": _v(0.0, -0.01 * k, 0.02 * k), "dedos": [0.25, 0.25], "maos": _abracar_balde.bind(_v(0.0, 0.5 * _ombro, 0.27).lerp(na_mureta, k), Vector3.DOWN)}
		"jogar":
			# leva o balde para trás e joga para a frente, de baixo para cima
			var tras := smoothstep(0.0, 0.38, t) - smoothstep(0.4, 0.62, t)
			var sobe := smoothstep(0.4, 0.66, t) - 0.7 * smoothstep(0.8, 1.1, t)
			var meio := _v(0.0, 0.47 * _ombro, 0.27) + _v(0.08, -0.03, -0.03) * tras + _v(0.0, 0.14, 0.1) * sobe
			var fundo := _v(0.0, -0.2, 0.0).lerp(_v(0.03, -0.17, -0.1), tras).lerp(_v(0.0, 0.02, -0.2), sobe)
			return {"giro": -0.45 * tras + 0.15 * sobe, "incl": 0.2 + 0.1 * tras - 0.08 * sobe, "cabeca": 0.05, "quadril": _v(0.0, -0.03 * tras, 0.03 * sobe), "dedos": [0.25, 0.25], "maos": _abracar_balde.bind(meio, fundo)}
		"medo", "chuva":
			# as mãos na cabeça: de susto, ou para se cobrir da chuva
			return {"dedos": [0.1, 0.1], "maos": _maos_na_cabeca.bind(sin(t * 11.0) * 0.012)}
		"tocha":
			return {"dedos": [1.0, -1.0], "maos": _tocha.bind(0.0)}
		"acender":
			# agacha e encosta a chama no fogo
			var k := smoothstep(0.0, 0.5, t)
			return {"e": _v(-0.17, 0.42, 0.12), "giro": 0.1 * k, "incl": 0.5 * k, "cabeca": 0.1 * k, "quadril": _v(0.0, -0.09 * k, -0.05 * k), "dedos": [1.0, -1.0], "maos": _tocha.bind(k)}
		"remar":
			# finca a vara na frente, empurra o fundo para trás com o peso do corpo e a traz de volta por cima da água
			var u := fmod(t / VARA_CICLO, 1.0)
			_batida(u, 0.04)
			var k := smoothstep(0.0, 0.6, u) - smoothstep(0.7, 0.98, u)
			var ergue := smoothstep(0.6, 0.74, u) - smoothstep(0.86, 1.0, u)
			return {"giro": -0.3 - 0.2 * k, "incl": 0.06 + 0.2 * sin(PI * k), "cabeca": 0.06, "quadril": _v(0.02, -0.03 * sin(PI * k), 0.05 - 0.09 * k), "dedos": [1.0, 1.0], "maos": _remar.bind(k, ergue)}
	return {}


# ---------------------------------------------------------------- as mãos de cada ação

## `pe`: onde a vassoura toca o chão. As duas mãos no cabo, a direita em cima.
func _varrer(sk: Skeleton3D, pe: Vector3) -> Transform3D:
	var topo := _v(-0.01, 0.8 * _ombro, 0.12 + 0.25 * (1.0 - _ombro))
	var d := (pe - topo).normalized()
	var alta := _segurar(sk, "Right", topo + d * 0.06 * altura, -d, Vector3(_lado, -0.5, 0.4)).origin
	d = (pe - alta).normalized()
	_segurar(sk, "Left", alta + d * 0.095 * altura, -d, Vector3(-_lado, -0.5, 0.4))
	return _ao_longo(alta - d * 0.07 * altura, pe, Vector3.FORWARD, 0.86)


## Na bancada, com a bigorna à esquerda dele (moradores.gd): a outra mão segura a peça.
func _martelar(sk: Skeleton3D, k: float) -> Transform3D:
	var m := _segurar(sk, "Right", _v(0.03, 0.51, 0.27).lerp(_v(0.24, 0.72, 0.15), k), _v(-0.24, -0.02, 0.07).lerp(_v(0.02, 0.25, -0.04), k), Vector3(_lado * 0.4, -0.8, 0.5))
	_braco(sk, "Left", _v(-0.2, 0.5, 0.16), Vector3(-_lado, -0.4, 0.4))
	return _na_ponta(m, Vector3.DOWN.lerp(Vector3.FORWARD, k))


## Batendo num prego do portão, à frente do peito; a outra mão firma a madeira.
func _consertar(sk: Skeleton3D, k: float) -> Transform3D:
	var m := _segurar(sk, "Right", _v(0.13, 0.55, 0.3).lerp(_v(0.22, 0.72, 0.1), k), _v(-0.03, 0.24, 0.1).lerp(_v(0.02, 0.22, -0.14), k), Vector3(_lado * 0.5, -0.8, 0.3))
	_braco(sk, "Left", _v(-0.15, 0.6, 0.3), Vector3(-_lado * 0.6, -0.8, 0.3))
	return _na_ponta(m, Vector3.FORWARD)


## O machado sobe por cima da cabeça (k = 1) e desce no toco, sempre com o fio para o lado do golpe.
func _rachar(sk: Skeleton3D, k: float) -> Transform3D:
	var a := lerpf(-0.3, 2.6, k)
	var d := Vector3(0, sin(a), -cos(a))
	var baixa := _segurar(sk, "Left", _v(-0.01, 0.37, 0.2).lerp(_v(0.0, 1.0, 0.13), k) + _v(0.0, 0.0, 0.12 * sin(PI * k)), d, Vector3(-_lado, -0.4, 0.3)).origin
	var alta := _segurar(sk, "Right", baixa + d * 0.115 * altura, d, Vector3(_lado, -0.4, 0.3)).origin
	d = (alta - baixa).normalized()
	return _ao_longo(baixa - d * 0.05 * altura, alta, Vector3(0, -cos(a), -sin(a)))


## A colher vai da mão até dentro da sopa (o caldeirão fica a 0,72 m, com a sopa a 0,58 do chão: moradores.gd).
func _mexer(sk: Skeleton3D) -> Transform3D:
	var r := Vector3(cos(t * 2.4), 0, sin(t * 2.4)) * 0.055 * altura
	var fundo := Vector3(0, 0.5, -0.72) + r * 1.3
	var topo := _v(0.09, 0.63, 0.27) + r
	var d := (fundo - topo).normalized()
	var mao := _segurar(sk, "Right", topo + d * 0.04 * altura, -d, Vector3(_lado * 0.7, -0.7, 0.4)).origin
	_braco(sk, "Left", _v(-0.2, 0.53, 0.02), Vector3(-_lado, -0.2, 0.3))
	return _ao_longo(mao - (fundo - mao).normalized() * 0.05 * altura, fundo, Vector3.FORWARD, 0.33)


## A tigela na palma esquerda; a direita pega o milho e espalha.
func _milho(sk: Skeleton3D, k: float) -> Transform3D:
	var alto := 0.4 + 0.6 * _ombro
	var tigela := _espalmar(sk, "Left", _v(-0.08, 0.57 * alto, 0.22) + Vector3(0, -0.07, 0), Vector3.UP, Vector3(_lado * 0.3, 0, -1), Vector3(-_lado * 0.6, -0.8, 0.4)) + Vector3(0, 0.08, 0)
	_braco(sk, "Right", (tigela + _v(0.05, 0.055, -0.03)).lerp(_v(0.24, 0.6 * alto, 0.34), k), Vector3(_lado * 0.6, -0.8, 0.45))
	return Transform3D(Basis.IDENTITY, tigela)


## As mãos nos joelhos ou, para se aquecer, com as palmas para a fogueira.
func _sentar(sk: Skeleton3D, aquece: float) -> void:
	var b := sin(t * 1.1) * 0.006
	for l in ["Right", "Left"]:
		var q := _lado if l == "Right" else -_lado
		var joelho := _pos(sk, l + "UpLeg").lerp(_pos(sk, l + "Leg"), 0.72) + Vector3(0, 0.055 * altura, 0)
		_espalmar(sk, l, joelho.lerp(Vector3(q * 0.085, 0.43 + q * b, -0.3) * altura, aquece), Vector3.DOWN.lerp(Vector3(0, -0.25, -1), aquece),
			Vector3(-q * 0.2, 0, -1).lerp(Vector3(-q * 0.1, 1, -0.25), aquece), Vector3(q * 0.7, -0.7, 0.4))


func _bater_palmas(sk: Skeleton3D, k: float) -> void:
	for l in ["Right", "Left"]:
		var q := _lado if l == "Right" else -_lado
		_espalmar(sk, l, Vector3(q * (0.004 + 0.1 * k), 0.7 * _ombro, -0.25) * altura, Vector3(-q, 0, 0), Vector3(0, 0.5, -1), Vector3(q, -0.6, 0.3))


## Uma palma de cada lado da cabeça, na altura que o braço alcança.
func _maos_na_cabeca(sk: Skeleton3D, treme: float) -> void:
	var cabeca := _pos(sk, "Head")
	for l in ["Right", "Left"]:
		var q := _lado if l == "Right" else -_lado
		var ombro := _pos(sk, l + "Arm")
		var p := cabeca + Vector3(q * 0.62 * _cranio, 0.75 * _cranio + q * treme * altura, 0.02 * altura)
		var fora := Vector2(p.x - ombro.x, p.z - ombro.z).length()
		p.y = minf(p.y, ombro.y + sqrt(maxf(pow(_alcance(l) * 0.96, 2.0) - fora * fora, 0.0)))
		_espalmar(sk, l, p, Vector3(-q, -0.45, 0), Vector3.UP, Vector3(q, -0.2, 0.35))


## A lenha deitada nas duas palmas.
func _carregar(sk: Skeleton3D, s: float) -> Transform3D:
	var b := _balanco(sk)
	var d := _espalmar(sk, "Right", _v(0.13, 0.47 + s, 0.25) + b, Vector3.UP, Vector3.FORWARD, Vector3(_lado * 0.7, -0.8, 0.4))
	var e := _espalmar(sk, "Left", _v(-0.13, 0.47 + s, 0.25) + b, Vector3.UP, Vector3.FORWARD, Vector3(-_lado * 0.7, -0.8, 0.4))
	var meio := (d + e) * 0.5 + Vector3(0, 0.06, -0.02)
	return _ao_longo(meio + _v(0.2, 0.0, 0.0), meio - _v(0.2, 0.0, 0.0))


func _balde_na_mao(sk: Skeleton3D, s: float) -> Transform3D:
	var mao := _segurar(sk, "Right", _v(0.21, 0.47 * _ombro, 0.05 + 0.05 * s) + _balanco(sk), Vector3.FORWARD, Vector3(_lado * 0.6, -0.5, 0.6)).origin
	return _ao_longo(mao, mao + _v(0.0, -0.2, -0.05 * s))


func _levar_balde(sk: Skeleton3D, s: float) -> Transform3D:
	return _abracar_balde(sk, _v(0.0, 0.5 * _ombro + s, 0.27) + _balanco(sk), Vector3.DOWN)


## O balde preso entre as duas palmas: `meio` do corpo dele e para onde vai o `fundo`. De braço curto, ele vem para perto.
func _abracar_balde(sk: Skeleton3D, meio: Vector3, fundo: Vector3) -> Transform3D:
	var tam := _tam_balde()
	var y := -fundo.normalized()
	var x := (Vector3(_lado, 0, 0) - y * y.x * _lado).normalized()
	for i in 3:
		for q in [1.0, -1.0]:
			var falta: Vector3 = _pos(sk, "RightArm" if q > 0.0 else "LeftArm") - (meio + x * q * BALDE_RAIO * tam)
			meio += falta.normalized() * maxf(falta.length() - _alcance("Right" if q > 0.0 else "Left") * 0.98, 0.0)
	var dedos := y.cross(x) * _lado - y * 0.35
	var d := _espalmar(sk, "Right", meio + x * BALDE_RAIO * tam, -x, dedos, Vector3(_lado, -0.6, 0.4))
	var e := _espalmar(sk, "Left", meio - x * BALDE_RAIO * tam, x, dedos, Vector3(-_lado, -0.6, 0.4))
	var alca := (d + e) * 0.5 + y * BALDE_MEIO * tam
	return _ao_longo(alca, alca - y, x)


## Erguida ao lado do corpo (k = 0) ou baixa e à frente, com a chama no fogo (k = 1).
func _tocha(sk: Skeleton3D, k: float) -> Transform3D:
	var alta := _v(0.24, 0.6 * _ombro + 0.006 * sin(t * 6.0) * (1.0 - k), 0.2) + _balanco(sk) * (1.0 - k)
	var m := _segurar(sk, "Right", alta.lerp(_v(0.12, 0.33, 0.24), k), _v(0.05, 0.2, 0.06).lerp(_v(0.0, 0.07, 0.2), k), Vector3(_lado * 0.6, -0.8, 0.45))
	return _ao_longo(m.origin + m.basis.y * 0.19 * altura, m.origin)


## A vara da barca, do lado direito dele, até a água (k = 0 fincada na frente, 1 lá atrás). As duas mãos nela, a direita em cima.
func _remar(sk: Skeleton3D, k: float, ergue: float) -> Transform3D:
	var pe := Vector3(_lado * 2.1, -2.1 + 0.9 * ergue, lerpf(-1.9, 1.1, k))
	var topo := _v(0.17, 0.83 - 0.05 * k, 0.24 - 0.14 * k)
	var d := (pe - topo).normalized()
	var alta := _segurar(sk, "Right", topo, -d, Vector3(_lado, -0.5, 0.4)).origin
	d = (pe - alta).normalized()
	_segurar(sk, "Left", alta + d * 0.17 * altura, -d, Vector3(-_lado, -0.6, 0.4))
	return _ao_longo(alta - d * 1.5, pe)


## Balde do tamanho de quem carrega: o da criança é menor.
func _tam_balde() -> float:
	return minf(1.0, altura / 1.6)


# ---------------------------------------------------------------- mãos

## Quanto a animação (andar, correr) tirou os ombros do lugar: o que se carrega vai junto com o corpo.
func _balanco(sk: Skeleton3D) -> Vector3:
	return (_pos(sk, "RightArm") + _pos(sk, "LeftArm") - _rp["RightArm"] - _rp["LeftArm"]) * 0.5


## A mão se fecha num cabo que passa por `ponto` e vai para `eixo` (do mindinho para o polegar), com os dedos para `dedos`
## ou, sem ele, para o lado em que o braço vai. Devolve o cabo como ficou na mão: a origem é o meio dela e +Y a direção dele.
func _segurar(sk: Skeleton3D, l: String, ponto: Vector3, eixo: Vector3, polo: Vector3, dedos := Vector3.ZERO) -> Transform3D:
	var cabo: Transform3D = _mao[l]["cabo"]
	eixo = eixo.normalized()
	var fio := dedos if dedos != Vector3.ZERO else ponto - _pos(sk, l + "Arm")
	fio = (fio - eixo * fio.dot(eixo)).normalized()
	return _levar_mao(sk, l, ponto, cabo.origin, Basis(fio, eixo, fio.cross(eixo)) * cabo.basis.inverse(), DOBRA_CABO, polo) * cabo


## A palma aberta encosta em `ponto`, virada para `olha`, com os dedos para `dedos`. Devolve onde ela chegou.
func _espalmar(sk: Skeleton3D, l: String, ponto: Vector3, olha: Vector3, dedos: Vector3, polo: Vector3) -> Vector3:
	var m: Dictionary = _mao[l]
	var toque: Vector3 = (m["dedos"] * 0.85 + m["palma"] * 0.3) * float(m["palmo"])
	return _levar_mao(sk, l, ponto, toque, _quadro(olha, dedos) * _quadro(m["palma"], m["dedos"]).inverse(), DOBRA_PALMA, polo) * toque


## Leva o braço até a mão, virada como `b`, ficar com `no_osso` (um lugar dela) em `ponto`. O punho só dobra até `dobra`:
## passando disso, a mão cede para o lado do antebraço. Devolve a mão como ficou.
func _levar_mao(sk: Skeleton3D, l: String, ponto: Vector3, no_osso: Vector3, b: Basis, dobra: float, polo: Vector3) -> Transform3D:
	var br: float = (_rp[l + "ForeArm"] - _rp[l + "Arm"]).length()
	var ab: float = (_rp[l + "Hand"] - _rp[l + "ForeArm"]).length()
	var raiz := _pos(sk, l + "Arm")
	# do pulso ao ponto: muda quando a mão cede, e o braço muda junto. Vai chegando perto aos poucos, sem ficar pulando
	var folga := b * no_osso
	for i in 4:
		var j := _ik(raiz, ponto - folga, br, ab, polo)
		folga = folga.lerp(_ceder(l, b, (j[1] - j[0]).normalized(), dobra) * no_osso, 0.6)
	_braco(sk, l, ponto - folga, polo)
	var eixo := (_pos(sk, l + "Hand") - _pos(sk, l + "ForeArm")).normalized()
	b = _ceder(l, b, eixo, dobra)
	# a mão vira no antebraço, que torce junto até a metade
	var ante := _base(sk, l + "ForeArm")
	var q := (b * _base(sk, l + "Hand").inverse()).get_rotation_quaternion()
	var e := eixo * Vector3(q.x, q.y, q.z).dot(eixo)
	var torce := Quaternion(e.x, e.y, e.z, q.w).normalized()
	_por(sk, l + "ForeArm", Basis(Quaternion.IDENTITY.slerp(torce, 0.5)) * ante)
	_por(sk, l + "Hand", b)
	return Transform3D(b, _pos(sk, l + "Hand"))


## A mão `b` com o punho dobrando no máximo `dobra` em relação ao antebraço, que aponta para `f`.
func _ceder(l: String, b: Basis, f: Vector3, dobra: float) -> Basis:
	var dedos: Vector3 = b * (_mao[l]["dedos"] as Vector3)
	var passa := dedos.angle_to(f) - dobra
	return Basis(dedos.cross(f).normalized(), passa) * b if passa > 0.0 else b


## Até onde a palma vai com o braço esticado.
func _alcance(l: String) -> float:
	return (_rp[l + "ForeArm"] - _rp[l + "Arm"]).length() + (_rp[l + "Hand"] - _rp[l + "ForeArm"]).length() + float(_mao[l]["palmo"]) * 0.75


## Ferramenta de uma mão só, com a ponta para o lado do polegar.
func _na_ponta(m: Transform3D, bate: Vector3) -> Transform3D:
	return _ao_longo(m.origin - m.basis.y * 0.05 * altura, m.origin, bate)


## Onde fica uma ferramenta que começa em `cima` e desce para `baixo`, com o lado que bate (+Z dela) para `bate`. Com o
## tamanho em que foi feita (`comp`, em alturas), ela estica ou encolhe até acabar em `baixo`.
func _ao_longo(cima: Vector3, baixo: Vector3, bate := Vector3.FORWARD, comp := 0.0) -> Transform3D:
	var y := (cima - baixo).normalized()
	var x := y.cross(bate if absf(y.dot(bate.normalized())) < 0.95 else Vector3.UP).normalized()
	return Transform3D(Basis(x, y * (cima.distance_to(baixo) / (comp * altura) if comp > 0.0 else 1.0), x.cross(y)), cima)


## No fim do quadro, com o esqueleto pronto: a ferramenta vai com a mão, também enquanto a pose entra e sai.
func _levar_ferramenta() -> void:
	var f: String = FERRAMENTA.get(_feita, "")
	if not active or not _ferramentas.has(f):
		return
	var sk := get_skeleton()
	(_ferramentas[f] as Node3D).transform = Transform3D(_base(sk, "RightHand"), _pos(sk, "RightHand")) * _presa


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


## Leva os dois ossos do membro às posições `j` do _ik, com a torção da dobradiça do cotovelo ou do joelho (Corpo._dobradica).
func _por_membro(sk: Skeleton3D, ossos: Array, raiz: Vector3, j: Array, polo: Vector3, ref0: Vector3) -> void:
	var eixo := Corpo._dobradica(j[1] - raiz, polo)
	_apontar(sk, ossos[0], ossos[1], j[0] - raiz, eixo.cross(j[0] - raiz), ref0)
	_apontar(sk, ossos[1], ossos[2], j[1] - j[0], eixo.cross(j[1] - j[0]), ref0)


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
			_por_membro(sk, [l + "UpLeg", l + "Leg", l + "Foot"], raiz, j, frente, Vector3.FORWARD)
			_por(sk, l + "Foot", _rb[l + "Foot"])
			_por(sk, l + "ToeBase", _rb[l + "ToeBase"])
	for k in 2:
		if p.has(["d", "e"][k]):
			var mao: Vector3 = p["d"] if k == 0 else p["e"]
			var fora := _lado if k == 0 else -_lado
			# mão no alto: o cotovelo abre para o lado, aos poucos (trocado de uma vez, o braço dava um tranco na machadada)
			_braco(sk, ["Right", "Left"][k], mao, Vector3(fora * 0.6, -0.8, 0.45).lerp(Vector3(fora, -0.3, 0.2), smoothstep(0.7, 0.92, mao.y / altura)))
	if _fecha == null:
		return
	_fecha.oficio = p.get("dedos", [])
	if p.has("maos"):
		var onde = p["maos"].call(sk)
		if onde is Transform3D:
			_presa = Transform3D(_base(sk, "RightHand"), _pos(sk, "RightHand")).affine_inverse() * onde
	_passar_de_uma_a_outra(sk)


## Numa troca de ação, tudo sai de onde estava no quadro anterior em vez de pular para a pose nova.
func _passar_de_uma_a_outra(sk: Skeleton3D) -> void:
	var k := smoothstep(0.0, 1.0, _muda) if not _vinha.is_empty() else 1.0
	for o in OSSOS:
		var i: int = _o[o]
		var q := sk.get_bone_pose_rotation(i)
		if k < 1.0:
			q = (_vinha[i] as Quaternion).slerp(q, k)
			sk.set_bone_pose_rotation(i, q)
		_ultimo[i] = q
	var quadril := sk.get_bone_pose_position(_o["Hips"])
	if k < 1.0:
		quadril = (_vinha["quadril"] as Vector3).lerp(quadril, k)
		sk.set_bone_pose_position(_o["Hips"], quadril)
		_presa = (_vinha["presa"] as Transform3D).interpolate_with(_presa, k)
	_ultimo["quadril"] = quadril
	_ultimo["presa"] = _presa


## O braço até o pulso, com o cotovelo para o lado de `polo`; a mão segue o antebraço.
func _braco(sk: Skeleton3D, l: String, pulso: Vector3, polo: Vector3) -> void:
	var br: float = (_rp[l + "ForeArm"] - _rp[l + "Arm"]).length()
	var ab: float = (_rp[l + "Hand"] - _rp[l + "ForeArm"]).length()
	var raiz := _pos(sk, l + "Arm")
	var j := _ik(raiz, pulso, br, ab, polo)
	_por_membro(sk, [l + "Arm", l + "ForeArm", l + "Hand"], raiz, j, polo, Vector3.BACK)
	_por(sk, l + "Hand", _base(sk, l + "ForeArm") * _rb[l + "ForeArm"].inverse() * _rb[l + "Hand"])


# ---------------------------------------------------------------- ferramentas

## Origem na ponta de cima, com a ferramenta descendo pelo -Y e o lado que bate em +Z.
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
			var c := altura * 0.26
			Util.mesh(n, Util.cyl(0.017, 0.02, c, 7), mad, Vector3(0, -c * 0.5, 0))
			Util.mesh(n, Util.box(Vector3(0.06, 0.065, 0.16)), Color(0.36, 0.36, 0.38), Vector3(0, -c * 0.95, 0))
		"machado":
			var c := altura * 0.4
			Util.mesh(n, Util.cyl(0.018, 0.021, c, 7), mad, Vector3(0, -c * 0.5, 0))
			Util.mesh(n, Util.box(Vector3(0.05, 0.07, 0.07)), Color(0.34, 0.34, 0.36), Vector3(0, -c * 0.93, 0))
			# lâmina: abre do cabo para o fio
			var l := Util.mesh(n, Util.cyl(0.085, 0.04, 0.12, 4), Color(0.5, 0.5, 0.52), Vector3(0, -c * 0.93, 0.09))
			l.rotation = Vector3(PI / 2.0, 0, 0)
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
			var tam := _tam_balde()
			Tripo.peca(n, "pr_balde", BALDE_ALTO * tam, Vector3(0, -BALDE_ALTO * tam, 0), 0.0, 900)
			var agua := Util.mesh(n, Util.cyl(0.13 * tam, 0.13 * tam, 0.02, 14), Color(0.42, 0.62, 0.72), Vector3(0, -BALDE_ALTO * 0.3 * tam, 0))
			agua.name = "Agua"
		"tocha":
			Util.mesh(n, Util.cyl(0.022, 0.017, altura * 0.24, 7), mad, Vector3(0, -altura * 0.12, 0))
			Util.mesh(n, Util.cyl(0.04, 0.03, 0.09, 8), Color(0.2, 0.13, 0.09), Vector3(0, -0.03, 0))
			Fx.fogo(n, Vector3(0, -0.02, 0), 0.32, true, 4.0)
		"vara":
			Util.mesh(n, Util.cyl(0.028, 0.036, VARA_COMP, 8), mad, Vector3(0, -VARA_COMP * 0.5, 0))
			for y in [0.06, 1.42, 1.9, VARA_COMP - 0.12]:
				Util.mesh(n, Util.cyl(0.04, 0.04, 0.09, 8), Color(0.62, 0.52, 0.36), Vector3(0, -y, 0))
		"lenha":
			var c := altura * 0.4
			# para a frente, para cima e de que lado está a madeira aberta de cada acha
			for q in [[-0.06, 0.0, -1.5], [0.06, 0.0, -1.7], [0.0, 0.05, 1.3], [0.105, 0.055, -1.2], [-0.095, 0.06, -2.0]]:
				var comp: float = c * (0.9 + 0.8 * absf(q[0]))
				Tora.metade(n, 0.06, comp, Vector3(q[1], -c * 0.5 - comp * 0.5, q[0]), q[2])
	return n
