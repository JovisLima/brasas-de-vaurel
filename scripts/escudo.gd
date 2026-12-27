## Escudo do Baluarte: põe o modelo no antebraço esquerdo quando a arma é de uma mão e nas costas quando é de duas.
## Usado pelo jogador (player._build_weapon), pela prévia 3D e pelo lobby. Quem leva o braço para a posição certa é
## o braco_escudo.gd, que esta parte prende no esqueleto.
extends RefCounted

const Equipamento = preload("res://scripts/equipamento.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const BracoEscudo = preload("res://scripts/braco_escudo.gd")

## Classe que luta de escudo e os dois modelos (assets/modelos/tripo): o de ferro, com um sino no meio, e o de âmbar,
## de quem já leva uma arma rara ou lendária.
const CLASSE := "baluarte"
const MODELO := "arm_escudo_vigia"
const MODELO_RARO := "arm_escudo_ambar"
## Altura do escudo na mão (m), quanto ele fica para fora do antebraço e em que parte do antebraço fica o meio dele.
const ALTURA := 0.8
const FOLGA := 0.09
const MEIO := 0.62
## Nas costas (armas de duas mãos), nos eixos do tronco: atrás da capa, um pouco caído para o lado e com a ponta de
## baixo para fora, onde o pano abre.
const COSTAS := Vector3(0.06, -0.1, -0.27)
const COSTAS_GIRO := 0.35
const COSTAS_INCLINA := -0.16
## Com uma arma no ombro direito, ele vai por cima dela, a esta distância do cabo, e mais alto: de frente, a beira dele
## aparece num ombro e o cabo da espada no outro. Com a arma no esquerdo, o espelho disto.
const SOBRE_A_ARMA := Vector3(0.12, -0.05, -0.1)


## A classe carrega escudo? (no braço ou nas costas)
static func usa(oficio: String) -> bool:
	return oficio == CLASSE and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + MODELO + ".glb")


## O escudo está no braço, pronto para aparar? Com arma de duas mãos ele fica nas costas.
static func no_braco(oficio: String, arma: String) -> bool:
	return oficio == CLASSE and not String(Corpo.TIPO_ARMA.get(arma, "machado")) in Corpo.DUAS_MAOS


## O escudo de quem leva estas armas (a da mão e a do cinto: trocar de uma para a outra não troca o escudo).
static func modelo_com(armas: Array) -> String:
	for a in armas:
		if String(Game.WEAPONS.get(a, {}).get("raridade", "comum")) != "comum":
			return MODELO_RARO
	return MODELO


## Veste (ou tira) o escudo de `modelo`. `corpo` é o Corpo dele (null: o escudo vai nas costas) e `cinto`, a segunda
## arma. `guardado`: nas costas com qualquer arma, como no lobby. Devolve o nó do escudo ou null.
static func vestir(modelo: Node3D, corpo, oficio: String, arma: String, pintura: String = "", cinto: String = "", guardado: bool = false) -> Node3D:
	tirar(modelo)
	var braco: bool = corpo != null and usa(oficio) and no_braco(oficio, arma) and not guardado
	if corpo != null:
		_mao(corpo, braco)
	if not usa(oficio):
		return null
	var osso := Equipamento.anexo(modelo, "LeftForeArm" if braco else "UpperChest")
	if osso == null:
		return null
	var no := Node3D.new()
	no.name = "Escudo"
	osso.add_child(no)
	# objeto() centra a peça: a chapa fica em z = 0, com a alça e as beiras curvas para trás
	Tripo.objeto(no, modelo_com([arma, cinto]), Vector3(0, ALTURA, 0)).position.y -= ALTURA * 0.5
	if braco:
		no.transform = _encaixe(corpo)
	else:
		no.transform = _nas_costas(corpo)
	Equipamento.pintar(no, pintura)
	return no


static func tirar(modelo: Node3D) -> void:
	for e in modelo.find_children("Escudo", "Node3D", true, false):
		e.get_parent().remove_child(e)
		e.queue_free()


## Lugar do escudo nas costas: por cima da arma que já estiver ali (equipamento.nas_costas) e para o lado oposto ao
## dela, menos com um martelo na mão, que descansa no ombro direito.
static func _nas_costas(corpo) -> Transform3D:
	var giro := Basis(Vector3.UP, PI)
	if corpo != null:
		for c in corpo._sk.get_children():
			if c.has_meta("recuo") and not c.is_queued_for_deletion():
				var lado: float = 1.0 if corpo.tipo == "martelo" else c.get_meta("lado")
				return Transform3D(giro * Basis(Vector3.BACK, COSTAS_GIRO * lado), SOBRE_A_ARMA * Vector3(lado, 1, 1) - Vector3(0, 0, c.get_meta("recuo")))
	return Transform3D(giro * Basis(Vector3.RIGHT, COSTAS_INCLINA) * Basis(Vector3.BACK, COSTAS_GIRO), COSTAS)


## Do osso do antebraço para o escudo: a frente dele olha para fora do braço e o topo acompanha quem segura com o
## antebraço na horizontal (em pé quando o braço está na frente do corpo).
static func _encaixe(corpo) -> Transform3D:
	var cotovelo: Vector3 = corpo._p("LeftForeArm")
	var ao_longo: Vector3 = (corpo._p("LeftHand") - cotovelo).normalized()
	var fora := BracoEscudo.fora_do_braco(ao_longo, Vector3(0, 0, -1))
	var osso_inv: Basis = (corpo._b("LeftForeArm") as Basis).inverse()
	var giro := osso_inv * Basis(-ao_longo, ao_longo.cross(fora), fora)
	return Transform3D(giro, osso_inv * (ao_longo * float(corpo._len["LeftAntebraco"]) * MEIO + fora * FOLGA))


## Liga o braço do escudo e fecha a mão esquerda na alça.
static func _mao(corpo, sim: bool) -> void:
	var sk: Skeleton3D = corpo._sk
	var b := sk.get_node_or_null("BracoEscudo")
	if b == null and sim:
		b = BracoEscudo.new()
		b.name = "BracoEscudo"
		b.corpo = corpo
		sk.add_child(b)
	if b != null:
		b.active = sim
	corpo.braco_escudo = b if sim else null
	var mf := sk.get_node_or_null("MaoFechada")
	if mf != null:
		mf.esquerda = sim
