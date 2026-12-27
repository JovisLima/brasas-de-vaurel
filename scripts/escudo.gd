## Escudo do Baluarte: põe o modelo no antebraço esquerdo quando a arma é de uma mão e nas costas quando é de duas.
## Usado pelo jogador (player._build_weapon), pela prévia 3D e pelo lobby. Quem leva o braço para a posição certa é
## o braco_escudo.gd, que esta parte prende no esqueleto.
extends RefCounted

const Equipamento = preload("res://scripts/equipamento.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const BracoEscudo = preload("res://scripts/braco_escudo.gd")

## Classe que luta de escudo e o modelo (assets/modelos/tripo).
const CLASSE := "baluarte"
const MODELO := "arm_escudo_vigia"
## Altura do escudo na mão (m), quanto ele fica para fora do antebraço e em que parte do antebraço fica o meio dele.
const ALTURA := 0.8
const FOLGA := 0.055
const MEIO := 0.62
## Nas costas (armas de duas mãos), nos eixos do tronco: atrás da capa, um pouco caído para o lado.
const COSTAS := Vector3(0.03, -0.1, -0.2)
const COSTAS_GIRO := 0.35


## A classe carrega escudo? (no braço ou nas costas)
static func usa(oficio: String) -> bool:
	return oficio == CLASSE and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + MODELO + ".glb")


## O escudo está no braço, pronto para aparar? Com arma de duas mãos ele fica nas costas.
static func no_braco(oficio: String, arma: String) -> bool:
	return oficio == CLASSE and not String(Corpo.TIPO_ARMA.get(arma, "machado")) in Corpo.DUAS_MAOS


## Veste (ou tira) o escudo de `modelo`. `corpo` é o Corpo dele (null: o escudo vai nas costas). Devolve o nó do
## escudo ou null.
static func vestir(modelo: Node3D, corpo, oficio: String, arma: String, pintura: String = "") -> Node3D:
	tirar(modelo)
	var braco: bool = corpo != null and usa(oficio) and no_braco(oficio, arma)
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
	var o := Tripo.objeto(no, MODELO, Vector3(0, ALTURA, 0))
	# objeto() centra a peça: aqui o meio fica no meio do escudo e as costas dele em z = 0
	var fundo := 0.0
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		fundo = maxf(fundo, (mi as MeshInstance3D).get_aabb().size.z * o.scale.z)
	o.position += Vector3(0, -ALTURA * 0.5, fundo * 0.5)
	if braco:
		no.transform = _encaixe(corpo)
	else:
		no.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, COSTAS_GIRO), COSTAS)
	Equipamento.pintar(no, pintura)
	return no


static func tirar(modelo: Node3D) -> void:
	for e in modelo.find_children("Escudo", "Node3D", true, false):
		e.get_parent().remove_child(e)
		e.queue_free()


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
