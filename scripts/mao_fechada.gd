## Fecha os dedos em volta do cabo da arma (corpos com ossos de dedos, como os do Meshy). Roda depois das
## animações e do corpo por código (é um SkeletonModifier3D) e só escreve a rotação dos dedos: cada falange
## dobra para o lado da palma a partir da pose de descanso. A mão direita fecha quando há arma na mão; a
## esquerda fecha junto nas armas de duas mãos (quando o corpo por código diz que ela segura o cabo).
extends SkeletonModifier3D

## Graus de cada falange (1 = junto da palma, 3 = ponta). O polegar dobra menos e por cima dos dedos.
const DOBRA := {
	"Index": [72.0, 88.0, 55.0], "Middle": [76.0, 90.0, 55.0], "Ring": [80.0, 90.0, 55.0], "Pinky": [84.0, 88.0, 55.0],
	"Thumb": [40.0, 25.0, 30.0],
}
## Quanto tempo (s) leva para abrir ou fechar a mão.
const TEMPO := 0.12
## A mão livre no meio de um golpe fica meio fechada, não espalmada.
const SOLTA_NO_GOLPE := 0.3

var direita := false
var esquerda := false
## Gesto em andamento (camada_acoes.gd), que manda nas mãos no lugar da arma: "duas", "direita", "esquerda" (só o
## frasco: a direita segue com a arma), "harpa" (a esquerda segura, a direita toca), "abertas" ou "" (nenhum).
var gesto := ""
## Quanto cada mão fecha por ordem de uma pose de ofício (pose_oficio.gd): [direita, esquerda], de 0 (aberta) a 1. Negativo,
## ou lista vazia, é sem ordem: vale o que está acima.
var oficio := []
var _fecho := {"Right": 0.0, "Left": 0.0}
## lado -> lista de [osso, rotação de descanso, eixo local, graus]
var _dedos := {}


## Põe (uma vez) o modificador no esqueleto e devolve ele. Não faz nada se o esqueleto não tem dedos.
static func prender(sk: Skeleton3D) -> Node:
	var ja := sk.get_node_or_null("MaoFechada")
	if ja != null:
		return ja
	var pre := ""
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"):
			pre = sk.get_bone_name(i).trim_suffix("Hips")
			break
	if sk.find_bone(pre + "RightHandMiddle1") < 0:
		return null
	var m = load("res://scripts/mao_fechada.gd").new()
	m.name = "MaoFechada"
	m._medir(sk, pre)
	sk.add_child(m)
	return m


## Fecha ou abre a mão direita de quem tem este esqueleto (procura o modificador em volta do nó dado).
static func segurar(no: Node, sim: bool) -> void:
	var n := no
	while n != null and not (n is Skeleton3D):
		n = n.get_parent()
	if n == null:
		return
	var m = (n as Skeleton3D).get_node_or_null("MaoFechada")
	if m != null:
		m.direita = sim


## Para onde a palma da mão do `lado` olha no descanso (espaço do esqueleto): perpendicular à mão, para o lado
## do corpo (nos corpos de braços para baixo, a palma fica virada para a coxa).
static func palma(sk: Skeleton3D, pre: String, lado: String) -> Vector3:
	var em := func(o: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(pre + o)).origin
	var mao: Vector3 = em.call(lado + "Hand")
	var dedos: Vector3 = ((em.call(lado + "HandMiddle1") as Vector3) - mao).normalized()
	var trav: Vector3 = (em.call(lado + "HandIndex1") as Vector3) - (em.call(lado + "HandPinky1") as Vector3)
	var n := dedos.cross(trav).normalized()
	var dentro: Vector3 = (em.call("Hips") as Vector3) - mao
	dentro.y = 0.0
	return n if n.dot(dentro) >= 0.0 else -n


static func em(sk: Skeleton3D, pre: String, o: String) -> Vector3:
	return sk.get_bone_global_rest(sk.find_bone(pre + o)).origin


static func palmo(sk: Skeleton3D, pre: String, lado: String) -> float:
	return em(sk, pre, lado + "HandMiddle1").distance_to(em(sk, pre, lado + "Hand"))


func _medir(sk: Skeleton3D, pre: String) -> void:
	for lado in ["Right", "Left"]:
		var lista := []
		if sk.find_bone(pre + lado + "HandMiddle1") < 0:
			_dedos[lado] = lista
			continue
		var n := palma(sk, pre, lado)
		for dedo in DOBRA:
			for k in 3:
				var i := sk.find_bone("%s%sHand%s%d" % [pre, lado, dedo, k + 1])
				if i < 0:
					continue
				var g := sk.get_bone_global_rest(i).basis.orthonormalized()
				# girar em volta de (osso x palma) leva a ponta do osso para o lado da palma
				var eixo := g.y.cross(n)
				if dedo == "Thumb":
					# o polegar fecha por cima do cabo, em direção ao dedo médio do outro lado do cabo
					var o := sk.get_bone_global_rest(i).origin
					var alvo := em(sk, pre, lado + "HandMiddle2") + n * palmo(sk, pre, lado) * 0.25
					eixo = g.y.cross((alvo - o).normalized())
				if eixo.length() < 0.001:
					continue
				var local := (g.inverse() * eixo).normalized()
				lista.append([i, sk.get_bone_rest(i).basis.get_rotation_quaternion(), local, deg_to_rad(float(DOBRA[dedo][k]))])
		_dedos[lado] = lista


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var passo := delta / TEMPO
	var corpo := sk.get_node_or_null("Corpo")
	var quer_esq: bool = esquerda or (direita and corpo != null and corpo.has_method("duas_maos") and corpo.duas_maos())
	var coreo: bool = corpo != null and corpo.has_method("em_coreografia") and corpo.em_coreografia()
	var punhos: bool = corpo != null and corpo.get("camada") != null and corpo.tipo == "soco" and (coreo or corpo.camada.batendo())
	# uma arma em cada mão, luvas ou arco: as duas ficam fechadas
	var nas_duas: bool = corpo != null and corpo.get("punho_esq") != null
	if coreo:
		quer_esq = corpo.coreo.mao_esq
	if nas_duas or (corpo != null and corpo.get("montado") == true and not corpo.mira):
		quer_esq = true  # montado, a esquerda segura as rédeas
	var quer_dir := direita
	if corpo != null and corpo.tipo == "harpa":
		quer_dir = false  # a direita toca as cordas
	match gesto:
		"duas", "direita", "abertas":
			quer_dir = gesto != "abertas"
			quer_esq = gesto == "duas"
		"esquerda":
			quer_esq = true
		"harpa":
			quer_esq = true
			quer_dir = false
	for lado in _dedos:
		var alvo := 1.0 if (punhos and gesto == "") or (quer_dir if lado == "Right" else quer_esq) else 0.0
		if coreo and alvo == 0.0:
			alvo = SOLTA_NO_GOLPE
		var ordem := -1.0 if oficio.is_empty() else float(oficio[0 if lado == "Right" else 1])
		if ordem >= 0.0:
			alvo = ordem
		_fecho[lado] = move_toward(float(_fecho[lado]), alvo, passo)
		var f: float = _fecho[lado]
		if f <= 0.0 and ordem < 0.0:
			continue
		for d in _dedos[lado]:
			var q: Quaternion = (d[1] as Quaternion) * Quaternion(d[2] as Vector3, float(d[3]) * f)
			sk.set_bone_pose_rotation(int(d[0]), q)
