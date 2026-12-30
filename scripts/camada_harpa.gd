## A harpa do Bardo no corpo do jogador (corpo.gd): os acordes, a Canção, o Refrão, andar com ela na mão e guardá-la.
## É um SkeletonModifier3D depois dos gestos (camada_acoes.gd) e antes do suaviza_corpo.gd, que faz as passagens. Os
## movimentos são os clipes do usuário, cortados e assentados no chão por tools/blender/anim_usuario.py (golpes/bardo.glb).
## A harpa mora nas costas. Tocar a traz para a mão esquerda e manda a arma para as costas; ela fica na mão FICA segundos
## depois do último acorde e volta com o gesto de guardar. Atacar, montar, escalar ou beber devolvem a arma na hora.
## Desde que ela é a arma do Bardo (armas_de_classe.gd) há dois jeitos. Com a harpa na mão (sou_arma), ela fica na esquerda
## o tempo todo, dentro da empunhadura (PunhoEsq): parado e andando valem os clipes daqui, os golpes são da coreografia
## (armas/harpa_bardo.gd) e só montado ou escalando ela vai para as costas. Com a secundária na mão, vale o parágrafo de cima.
## Só visual: quem conta acordes e bônus é o bardo.gd. No coop os toques chegam como golpe ("golpe:acorde_c:n").
extends SkeletonModifier3D

const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Costas = preload("res://scripts/costas.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")

const MODELO := "arm_harpa_bardo"
const ALTURA := 0.62
## No arquivo as cordas estão na diagonal: este giro as põe no eixo X (o pilar do lado -X, os sinos do lado +X).
const GIRO := -0.639
## Onde a mão segura o pilar (fração da altura) e, na espera, para onde a harpa aponta e abre (espaço do modelo).
const PEGA := Vector3(-0.24, 0.47, 0.0)
const EM_PE := Vector3(0.12, 0.98, -0.1)
const ABRE := Vector3(-0.8, 0.0, 0.6)
## Nas costas, nos eixos do tronco: onde fica o meio da harpa e quanto ela tomba. Com armas guardadas, vai por cima
## delas, a esta distância do cabo.
const MEIO := Vector3(0.147, 0.02, 0.0)
const COSTAS := Vector3(-0.02, -0.07, -0.24)
const COSTAS_GIRO := 0.5
const SOBRE_A_ARMA := Vector3(0.06, -0.07, -0.13)

## Um toque por habilidade, em segundos: "acerto" (o efeito sai), "prox" (já dá para emendar outro golpe), "dur";
## "anda" = quanto o jogador anda enquanto toca (coreografia.gd usa os mesmos nomes).
const TOQUES := {
	"acorde_c": {"clipe": "harpa_acorde_c", "acerto": 0.22, "prox": 0.42, "dur": 0.62, "anda": 1.0},
	"acorde_d": {"clipe": "harpa_acorde_d", "acerto": 0.2, "prox": 0.46, "dur": 0.7, "anda": 1.0},
	"acorde_e": {"clipe": "harpa_acorde_e", "acerto": 0.5, "prox": 0.68, "dur": 0.86, "anda": 0.0},
	"cancao": {"clipe": "harpa_toca", "acerto": 0.34, "prox": 0.7, "dur": 1.6, "anda": 1.0},
	"refrao": {"clipe": "harpa_refrao", "acerto": 0.56, "prox": 0.94, "dur": 1.35, "anda": 0.0},
}
const ESPERA := "harpa_espera"
const GUARDA := "harpa_guarda"
## Segundos com a harpa na mão depois do último toque; gesto de guardar e o instante em que ela chega às costas.
const FICA := 3.5
const GUARDA_DUR := 0.62
const GUARDA_TROCA := 0.3
const VEL_ANDA := 0.4
## Andando, o peito não vira mais que isto para o lado: as pernas seguem para a frente.
const GIRO_ANDANDO := deg_to_rad(42.0)

enum {COSTAS_, MAO, GUARDANDO}

var corpo
## Este corpo é de um Bardo?
var usa := false
var estado := COSTAS_
var estado_n := 0
var pintura := ""
var _t := 0.0
var _fica := 0.0
var _parado := 1.0
var _harpa_mao: Node3D
var _harpa_costas: Node3D
var _arma_costas: Node3D
var _arma_de := ""
## Como a empunhadura esquerda era antes de a harpa a virar para si (null: não virou).
var _punho_antes = null


static func prender(quem, sk: Skeleton3D) -> Node:
	if quem.camada == null or not ResourceLoader.exists(Tripo.RAIZ + "tripo/" + MODELO + ".glb"):
		return null
	for nome in TOQUES:
		if not quem.camada._clipes.has(TOQUES[nome]["clipe"]):
			return null
	var c = load("res://scripts/camada_harpa.gd").new()
	c.name = "CamadaHarpa"
	c.corpo = quem
	sk.add_child(c)
	return c


## Veste (ou tira) a harpa deste corpo. Chamado sempre que as armas dele são refeitas.
func vestir(sim: bool, com_pintura: String = "") -> void:
	if com_pintura != pintura and is_instance_valid(_harpa_costas):
		_harpa_costas.queue_free()  # nasce outra, com a pintura nova
		_harpa_costas = null
	pintura = com_pintura
	# as armas foram refeitas: a harpa da mão muda de lugar (dentro da empunhadura, ou direto no osso) ou já foi embora com elas
	if is_instance_valid(_harpa_mao):
		_harpa_mao.queue_free()
	_harpa_mao = null
	if not sim or not sou_arma():
		if _punho_antes != null:
			estado = COSTAS_  # ela era a arma e a troca a guardou
		_devolver_punho()
	var escondida: bool = _arma_costas != null and _arma_costas.visible  # tocava: a arma de antes estava fora da mão
	if _arma_costas != null:
		_arma_costas.queue_free()
		_arma_costas = null
	if not sim:
		if usa:
			_por(COSTAS_)  # trocou de classe com ela na mão: a arma volta antes de a harpa sumir
		usa = false
		for n in [_harpa_mao, _harpa_costas]:
			if n != null:
				n.queue_free()
		_harpa_mao = null
		_harpa_costas = null
		_dedos("")
		return
	usa = true
	_por((COSTAS_ if _ocupada() else MAO) if sou_arma() else estado)
	if escondida and sou_arma():
		corpo.mostrar_armas(_mao_livre(), _mao_livre())


## A harpa é a arma que está na mão (e não a guardada, que só vem para tocar)?
func sou_arma() -> bool:
	return corpo != null and corpo.tipo == "harpa" and corpo.punho_esq != null


## Como arma, ela só sai da mão para a sela, a parede, o frasco e as ferramentas.
func _ocupada() -> bool:
	return corpo.montado or corpo.escalando or corpo.acao == "beber" or not (corpo.morto or _mao_livre())


## A empunhadura esquerda vira o eixo da harpa: +Y sobe pelo pilar e +X abre para as cordas. É por ela que os golpes a
## apontam ("b" e "br" em movimentos.gd).
func _virar_punho() -> void:
	var e: Node3D = corpo.punho_esq
	if _punho_antes == null:
		_punho_antes = [e, e.transform, e.get_meta("base")]
	var t := _pegada()
	e.transform = t
	e.set_meta("base", t.basis)
	corpo.punho_esq_base = t.basis


## Outra arma na mão: a empunhadura volta a ser a das outras.
func _devolver_punho() -> void:
	if _punho_antes == null:
		return
	var e = _punho_antes[0]
	if is_instance_valid(e):
		e.transform = _punho_antes[1]
		e.set_meta("base", _punho_antes[2])
		if corpo.punho_esq == e:
			corpo.punho_esq_base = _punho_antes[2]
	_punho_antes = null


## Os dedos: a esquerda segura o pilar e a direita fica aberta para as cordas.
func _dedos(gesto: String) -> void:
	var mf = get_skeleton().get_node_or_null("MaoFechada") if get_skeleton() != null else null
	if mf != null and (gesto != "" or mf.gesto == "harpa"):
		mf.gesto = gesto


## A harpa guardada vai para o lugar dela, por cima das armas que estiverem nas costas agora.
func assentar() -> void:
	if usa:
		_harpa_costas = nas_costas(corpo, _harpa_costas, pintura)


## O mesmo para quem não tem esta camada (o personagem do lobby): põe a harpa nas costas de `quem` (corpo.gd) ou, se ela
## já existe, só a assenta.
static func nas_costas(quem, no: Node3D = null, com_pintura: String = "") -> Node3D:
	if no == null:
		no = _harpa(Costas.de(quem))
		Equipamento.pintar(no, com_pintura)
	no.transform = Equipamento.sobre_a_arma(quem, SOBRE_A_ARMA, COSTAS_GIRO,
			Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, COSTAS_GIRO), COSTAS)).translated_local(-MEIO)
	return no


static func _harpa(osso: Node3D) -> Node3D:
	var no := Node3D.new()
	no.name = "Harpa"
	osso.add_child(no)
	Tripo.peca(no, MODELO, ALTURA, -PEGA * ALTURA, GIRO, 3000)
	Iluminacao.marcar_personagem(no)
	return no


## Fora de um corpo (vitrine, chão): em pé, com a mão no pilar na origem de `p`.
static func sozinha(p: Node3D) -> void:
	Tripo.peca(p, MODELO, ALTURA, -PEGA * ALTURA, GIRO, 3000)


func tem(golpe: String) -> bool:
	return usa and TOQUES.has(golpe)


func na_mao() -> bool:
	return estado == MAO


## O corpo começou um toque: a harpa vem para a mão.
func tocar() -> void:
	_fica = FICA
	_por(MAO)
	if corpo.dono != null and corpo.dono.has_method("evento_do_golpe"):
		corpo.dono.evento_do_golpe(corpo.golpe, [0.0, "comeca"])


## A mão precisa da arma já (ataque, sela, gesto): a harpa volta às costas sem gesto.
func largar() -> void:
	if sou_arma():
		return
	if estado != COSTAS_:
		_por(COSTAS_)


func _por(novo: int) -> void:
	if novo != estado:
		estado = novo
		estado_n += 1
		_t = 0.0
	if not usa:
		return
	var mao := estado == MAO or (estado == GUARDANDO and _t < GUARDA_TROCA)
	if sou_arma():
		if _harpa_mao == null:
			_virar_punho()
			_harpa_mao = _harpa(corpo.punho_esq)
			Equipamento.pintar(_harpa_mao, pintura)
		_harpa_mao.visible = mao
		assentar()
		_harpa_costas.visible = not mao
		return
	if mao and _harpa_mao == null:
		_harpa_mao = _harpa(Equipamento.anexo(corpo.modelo, "LeftHand"))
		Equipamento.pintar(_harpa_mao, pintura)
		_harpa_mao.transform = _pegada()
	if _harpa_mao != null:
		_harpa_mao.visible = mao
	_arma(estado != COSTAS_)
	assentar()
	_harpa_costas.visible = not mao


## Enquanto a harpa está na mão, a arma espera nas costas.
func _arma(guardada: bool) -> void:
	if corpo.punho == null:
		return
	if guardada and (_arma_costas == null or _arma_de != corpo.arma_id):
		if _arma_costas != null:
			_arma_costas.queue_free()
		_arma_de = corpo.arma_id
		_arma_costas = Equipamento.nas_costas(corpo, _arma_de, pintura, true)
		if _arma_costas != null:
			Iluminacao.marcar_personagem(_arma_costas)
	if _arma_costas != null:
		_arma_costas.visible = guardada
	var mostra := not guardada and _mao_livre()
	corpo.mostrar_armas(mostra, mostra)
	_dedos("harpa" if guardada else "")


## Pescando ou martelando, a mão está com a ferramenta (camada_acoes.gd): a arma só volta quando ela sair.
func _mao_livre() -> bool:
	return not corpo.morto and (corpo.acoes == null or corpo.acao == "" or String(corpo.acoes.ACOES[corpo.acao].get("usa", "arma")) == "arma")


## Do osso da mão esquerda para a harpa: em pé e aberta para a direita quando a mão está como na espera.
func _pegada() -> Transform3D:
	var c: Dictionary = corpo.camada._clipes[ESPERA]
	var mao: Basis = _global_no_clipe(c, 0.0, "LeftHand")
	var y := EM_PE.normalized()
	var x := (ABRE - y * ABRE.dot(y)).normalized()
	return Transform3D(mao.inverse() * Basis(x, y, x.cross(y)), corpo._palma_esq)


## Rotação do osso `nome` no espaço do modelo com o clipe no segundo t.
func _global_no_clipe(c: Dictionary, t: float, nome: String) -> Basis:
	var sk: Skeleton3D = corpo._sk
	var b := Basis.IDENTITY
	var i: int = corpo._o[nome]
	while i >= 0:
		var q := sk.get_bone_rest(i).basis.get_rotation_quaternion()
		if c["rot"].has(i):
			q = (c["anim"] as Animation).rotation_track_interpolate(c["rot"][i], t)
		b = Basis(q) * b
		i = sk.get_bone_parent(i)
	return (corpo._a as Basis) * b


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null or not usa:
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)
	if sou_arma():
		_como_arma(sk, dt)
		return
	if estado == COSTAS_:
		return
	var tocando: bool = corpo.em_golpe() and corpo.golpe_na_harpa and not corpo.morto and not corpo.montado
	if not tocando and (corpo.em_golpe() or corpo.montado or corpo.morto or corpo.escalando or corpo.mira or corpo.carga > 0.0
			or corpo.preparo >= 0.0 or corpo.acao != ""):
		largar()
		return
	var andando: bool = corpo.vel > VEL_ANDA
	_parado = move_toward(_parado, 0.0 if andando else 1.0, dt * (9.0 if andando else 6.0))
	if corpo.rolando > 0.0 or corpo.esquivando() or corpo.em_movimento():
		_parado = 0.0
		return
	var clipes: Dictionary = corpo.camada._clipes
	if tocando:
		var f: Dictionary = TOQUES[corpo.golpe]
		_escrever(sk, clipes[f["clipe"]], corpo.golpe_t, _parado if float(f["anda"]) > 0.0 else 1.0, 1.0)
		return
	_t += dt
	if estado == MAO:
		_fica -= dt
		if _fica > 0.0:
			var c: Dictionary = clipes[ESPERA]
			_escrever(sk, c, fmod(_t, float(c["dur"])), _parado, _parado)
			return
		_por(GUARDANDO)
	var antes := _t - dt
	if antes < GUARDA_TROCA and _t >= GUARDA_TROCA:
		_por(GUARDANDO)
	if _t >= GUARDA_DUR:
		_por(COSTAS_)
		return
	_escrever(sk, clipes[GUARDA], _t, _parado, _parado)


## A harpa é a arma da mão: entre um golpe e outro valem a espera e os toques das habilidades; na volta de um golpe a pose
## da coreografia se desfaz na espera.
func _como_arma(sk: Skeleton3D, dt: float) -> void:
	if _ocupada() != (estado == COSTAS_):
		_por(COSTAS_ if _ocupada() else MAO)
	if estado == COSTAS_ or corpo.morto:
		return
	_t += dt
	var andando: bool = corpo.vel > VEL_ANDA
	_parado = move_toward(_parado, 0.0 if andando else 1.0, dt * (9.0 if andando else 6.0))
	var clipes: Dictionary = corpo.camada._clipes
	if corpo.em_golpe() and corpo.golpe_na_harpa:
		var f: Dictionary = TOQUES[corpo.golpe]
		_escrever(sk, clipes[f["clipe"]], corpo.golpe_t, _parado if float(f["anda"]) > 0.0 else 1.0, 1.0)
		return
	if corpo.rolando > 0.0 or corpo.esquivando() or corpo.em_movimento() or corpo.acao != "" or (corpo.em_golpe() and not corpo.golpe_na_coreo):
		_parado = 0.0
		return
	var c: Dictionary = clipes[ESPERA]
	var fica: float = 1.0 - corpo.coreo._peso if corpo.em_coreografia() else 1.0
	if fica > 0.0:
		_escrever(sk, c, fmod(_t, float(c["dur"])), _parado * fica, _parado * fica, fica)


## Escreve o clipe: o braço da harpa por `braco` (inteiro); quadril e pernas conforme `pernas` e tronco, cabeça e braço direito
## conforme `resto` (0 = os do andar).
func _escrever(sk: Skeleton3D, c: Dictionary, t: float, pernas: float, resto: float, braco: float = 1.0) -> void:
	var an: Animation = c["anim"]
	var rot: Dictionary = c["rot"]
	var o: Dictionary = corpo._o
	t = minf(t, float(c["dur"]))
	var hip: int = o["Hips"]
	var esp: int = o["Spine"]
	var q_hip_antes := sk.get_bone_pose_rotation(hip)
	var q_esp_antes := sk.get_bone_pose_rotation(esp)
	var q_hip_clipe := an.rotation_track_interpolate(rot[hip], t)
	if pernas > 0.0:
		sk.set_bone_pose_rotation(hip, q_hip_antes.slerp(q_hip_clipe, pernas))
		if int(c["pos"]) >= 0:
			sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip).lerp(an.position_track_interpolate(int(c["pos"]), t), pernas))
		for nome in corpo.camada.PERNAS:
			_osso(sk, o[nome], an, rot, t, pernas)
	var q_hip := sk.get_bone_pose_rotation(hip)
	# o tronco segue a direção do clipe no mundo, mesmo com o quadril no ritmo da corrida
	var q_esp := (q_hip.inverse() * q_hip_clipe * an.rotation_track_interpolate(rot[esp], t)).normalized()
	var q_volta := (q_hip.inverse() * q_hip_antes * q_esp_antes).normalized()
	sk.set_bone_pose_rotation(esp, q_volta.slerp(q_esp, resto))
	for nome: String in corpo.camada.TRONCO:
		_osso(sk, o[nome], an, rot, t, braco if nome.begins_with("Left") else resto)
	if pernas < 1.0 and resto > 0.0:
		var frente: Vector3 = (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse() * Vector3(0, 0, 1)
		var vira := atan2(frente.x, frente.z)
		var sobra := vira - clampf(vira, -GIRO_ANDANDO, GIRO_ANDANDO)
		if absf(sobra) > 0.01:
			corpo._por_base("Spine", Basis(Vector3.UP, -sobra * (1.0 - pernas)) * (corpo._base("Spine") as Basis))


func _osso(sk: Skeleton3D, i: int, an: Animation, rot: Dictionary, t: float, peso: float) -> void:
	if peso > 0.0 and rot.has(i):
		sk.set_bone_pose_rotation(i, sk.get_bone_pose_rotation(i).slerp(an.rotation_track_interpolate(rot[i], t), peso))
