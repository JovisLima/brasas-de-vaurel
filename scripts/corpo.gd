## Corpo do jogador feito por código (personagens do Tripo, esqueleto "mixamorig").
## Roda depois das animações (é um SkeletonModifier3D) e escreve a pose dos ossos:
## - passada com o pé preso no chão: o ritmo dos passos segue a velocidade de verdade, sem o pé deslizar;
##   corpo ereto, quadril que sobe e desce, tronco que gira contra o quadril e braços que balançam;
## - golpes por tipo de arma, alternando (machado: de lado, de volta e de cima; martelo: de cima e de lado;
##   lança: estocadas e varrida; lâmina: diagonal, subindo e estocada; maça: de cima e de lado);
## - armas de duas mãos (martelos, lanças e o fuso): a mão esquerda segura o cabo;
## - preparo do golpe carregado (arma atrás do ombro), giro do golpe carregado e o corpo encolhido na cambalhota.
## Tudo no espaço do modelo, em metros: +Z é a frente, +X a esquerda do personagem, +Y para cima, chão em y = 0.
extends SkeletonModifier3D

const RastroArma = preload("res://scripts/rastro_arma.gd")
const Combos = preload("res://scripts/combos.gd")

## Golpes capturados por cima do andar (camada_golpes.gd) e pés no terreno pelo IK
## da Godot (pes_no_chao.gd). false volta aos golpes de antes, para comparar.
static var golpes_novos := true

## Tipo de cada arma (o resto é "machado"). Os de duas mãos estão em DUAS_MAOS.
const TIPO_ARMA := {
	"martelo_pedra": "martelo", "malho_lodo": "martelo",
	"lanca_sal": "lanca", "lanca_mare": "lanca", "lanca_vigia": "lanca", "lanca_vigia_brasa": "lanca", "fuso_cinza": "lanca",
	"cetro_brasa_negra": "lanca",
	"lamina_sino": "lamina", "espada_vigia": "lamina", "espada_sal": "lamina",
	"maca_fonte": "maca", "badalo_arauto": "maca", "tenaz_carapacu": "maca",
	"cajado_aprendiz": "cajado", "cajado_triade": "cajado",
	"maos": "soco",
	"montante_caldeira": "montante", "foice_nevoa": "foice", "ancora_mare": "ancora",
	"punhos_rocha": "manopla", "presas_eco": "gemeas", "arco_sentinela": "arco",
	"marreta_fornalha": "martelo", "bastao_andarilho": "lanca", "cetro_sal": "maca", "maca_sino": "maca", "funda_batedor": "funda",
	"harpa_bardo": "harpa", "arco_caca": "arco",
}
## Tipos que param, andam e recuam como outro: os golpes de cada um são da coreografia, daqui sai só a pose de baixo.
const COMO := {"montante": "martelo", "ancora": "martelo", "foice": "lanca", "gemeas": "lamina", "manopla": "soco", "arco": "soco", "harpa": "soco", "funda": "soco"}
const DUAS_MAOS := ["martelo", "lanca", "montante", "foice", "ancora"]
## Os que levam alguma coisa na mão esquerda (uma lâmina em cada mão, luvas, o arco): o escudo vai para as costas.
const NAS_DUAS := ["gemeas", "manopla", "arco", "harpa"]
## Os que a mão direita não segura pelo cabo: o pulso fica reto no antebraço.
const PULSO_RETO := ["soco", "manopla", "arco", "harpa", "funda"]
## Onde a mão esquerda segura, medido ao longo do cabo a partir da mão direita (negativo = mais perto do pé do cabo).
const MAO_ESQ := {"martelo": -0.17, "lanca": 0.42, "montante": -0.19, "foice": 0.42, "ancora": -0.2}
## Lança parada no corpo do Meshy: direção do cabo e onde a mão esquerda segura (m à frente da direita).
const LANCA_DIR_GENTE := Vector3(-0.17, 0.96, 0.12)
const LANCA_MAO_ESQ_GENTE := 0.24
## As outras de duas mãos, paradas: onde a mão direita segura (m a partir do ombro direito) e para onde a arma aponta. Em pé
## diante do ombro e por fora dele: a pedra do Malho de Lodo é larga como um barril, a lâmina do espadão tem 31 cm e os
## braços da âncora, 60, e apoiada no ombro qualquer uma delas atravessava o peito ou a cabeça.
const GUARDA_DUAS := {
	"martelo": [Vector3(-0.04, -0.3, 0.24), Vector3(-0.36, 0.87, -0.2)],
	"montante": [Vector3(-0.03, -0.24, 0.27), Vector3(-0.2, 0.96, -0.12)],
	"ancora": [Vector3(-0.03, -0.24, 0.27), Vector3(-0.22, 0.93, -0.25)],
}
## Armas com frente: o fio, as unhas da âncora ou a barriga do arco para a frente do corpo. Nas outras a arma gira em volta
## do cabo até o pulso ficar reto; estas, largas, viravam a lâmina ou a unha para a cabeça de quem as leva.
const COM_FRENTE := ["montante", "ancora", "arco", "harpa"]
## Pulso de gente (ver _pulso_natural): torção máxima do antebraço e dobra máxima do pulso parado e no golpe.
const TORCAO_MAX := deg_to_rad(100.0)
const PULSO_PARADO := deg_to_rad(55.0)
const PULSO_GOLPE := deg_to_rad(70.0)
const PULSO_SOLTO := deg_to_rad(88.0)
## Sequência de golpes de cada tipo: o combo avança a cada golpe e volta ao começo depois de uma pausa.
const COMBOS := {
	"machado": ["lado", "volta", "cima"],
	"martelo": ["cima2", "lado2"],
	"lanca": ["estocada", "estocada_alta", "varrida"],
	"lamina": ["diagonal", "subida", "estocada_curta"],
	"maca": ["cima", "lado"],
	"cajado": ["estocada_curta", "estocada_curta", "lado"],
	## mãos nuas: dois socos retos e um de lado
	"soco": ["estocada_curta", "estocada_curta", "lado"],
}
## Duração (s) de cada golpe, até voltar à guarda.
const DURACAO := {"lado": 0.42, "volta": 0.42, "cima": 0.46, "cima2": 0.58, "lado2": 0.56, "estocada": 0.36, "estocada_alta": 0.36,
	"varrida": 0.5, "diagonal": 0.42, "subida": 0.42, "estocada_curta": 0.34, "giro": 0.62, "pancada": 0.55}
const COMBO_PAUSA := 0.9
## Raio da bola que o corpo vira na cambalhota (metros, para um personagem de 1,85 m).
const BOLA_RAIO := 0.42
## Altura do quadril do personagem sentado, medida do chão do visual (1,85 m de altura).
const QUADRIL_MONTADO := 0.6
## Pé de quem está montado, a partir da coxa: para fora, para baixo e para a frente (m).
const PERNAS_SELA := Vector3(0.34, 0.12, 0.05)
## Montado: a mão esquerda segura as rédeas aqui, a partir do quadril (para a esquerda, para cima, para a frente).
const REDEA := Vector3(0.05, 0.13, 0.32)

## Corpo com animações próprias (personagem do jogador animado no Meshy, ver Tripo._clipes_proprios):
## andar, correr, golpes, socos e esquiva vêm das animações; o código só faz o personagem parado, montado,
## o preparo do golpe carregado e o giro dele, e mistura uma coisa na outra (influence do modificador).
## Cada golpe toca um pedaço de um combo: [início, fim, instante do acerto] em segundos do clipe.
const CLIPE_GOLPES := {
	"arma1": {"clipe": "Weapon_Combo_1", "partes": [[0.35, 1.0, 0.8], [1.0, 2.0, 1.5], [2.1, 2.85, 2.48]]},
	"arma2": {"clipe": "Weapon_Combo_2", "partes": [[0.55, 1.4, 1.12], [1.45, 2.35, 2.0], [2.45, 3.3, 3.03], [3.3, 4.25, 3.75]]},
	"soco": {"clipe": "Punch_Combo", "partes": [[0.3, 0.95, 0.65], [0.85, 1.6, 1.27]]},
}
## Combo de cada tipo de arma (duas mãos no combo 2).
const CLIPE_TIPO := {"machado": "arma1", "lamina": "arma1", "maca": "arma1", "cajado": "arma1", "martelo": "arma2", "lanca": "arma2", "soco": "soco"}
## Os golpes tocados pelo clipe duram um pouco mais que os do corpo por código (o clipe tem mais movimento).
const CLIPE_DURACAO := 1.3
## Esquiva rolante: pedaço do clipe e quanto dura (o deslocamento é do player.gd, ROLL_TIME).
const CLIPE_ROLA := [0.12, 1.12]
const CLIPE_ROLA_DUR := 0.5
## Velocidade do pé apoiado (m/s) em cada clipe tocado no ritmo normal (medida nos clipes): tocando no ritmo da
## velocidade de verdade, o pé fica preso no chão. Passa a correr em CLIPE_CORRE e volta a andar em CLIPE_ANDA.
const CLIPE_VEL := {"walk": 1.55, "run": 4.8}
const CLIPE_CORRE := 3.1
const CLIPE_ANDA := 2.8
const CLIPE_RITMO := [0.6, 1.9]
## Batendo ou mirando (rumo_livre) ele vai a uns 3 m/s: a corrida do clipe, devagar assim, ficava em câmera lenta com os dois
## pés no ar (0,27 s por passo) e o personagem flutuava. Aí ele continua no andar até [volta a andar, passa a correr], com
## a passada mais comprida (até PASSADA_MAX) em vez de miudinha.
const CLIPE_LIVRE := [4.3, 4.6]
const PASSADA_DE := 2.6
const PASSADA_MAX := 1.25
const CLIPE_RITMO_LIVRE := 2.4
## Pedaços da corrida (fração do clipe) com os dois pés no ar. Só o pé no chão acompanha o ritmo de quem corre devagar: no ar
## quem manda é o peso, e o clipe nunca passa mais lento que o normal.
const CLIPE_VOO := [[0.05, 0.29], [0.51, 0.77]]
## Fase do clipe em que a ponta de cada pé passa debaixo do quadril: por ela o passo começa, ou muda de sentido, no ponto
## em que as pernas já estão (_fase_do_passo).
const CLIPE_MEIO := {"walk": {"Left": 0.55, "Right": 0.055}, "run": {"Left": 0.4, "Right": 0.92}}
## Fase do clipe em que o pé direito pisa (o balanço do tronco e dos braços por código segue os pés do clipe).
const CLIPE_PE_D := 0.79
## Segundos em que o passo ainda segue o rumo depois que o corpo se solta: é o tempo de ele se virar para onde anda.
const RUMO_SOBRA := 0.35
## Mistura (s) ao trocar de andar para correr ou parar. O ritmo só muda depois dela: mudar no meio corta a mistura.
const CLIPE_MISTURA := 0.18
## Pedaços dos clipes de movimento: [clipe, início, fim, duração no jogo (s)].
## Salto do Andarilho: do impulso até levantar da aterrissagem (o arco é do player.gd, SALTO_DUR).
const CLIPE_SALTO := ["Run_and_Jump", 0.45, 2.0, 0.83]
## Chegou no alto da rocha: o fim do "subir a escada" (o quadril vem de baixo e de trás, Tripo.RELATIVO).
const CLIPE_TOPO := ["Ladder_Climb_Finish", 1.5, 4.0, 1.0]
## Derrubado da sela: sai sentado, de braços para cima (a queda do clipe de tentar escalar).
const CLIPE_QUEDA := ["Climb_Attempt_and_Fall", 0.9, 1.35, 0.5]
## Quadro (s) de climbing_up_wall com o peito virado para a parede.
const CLIPE_ESCALA_POSE := 0.7
## Cair morto: de onde o clipe começa (s). Até 0,4 s ele está parado em pé.
const CLIPE_MORTE := 0.44
## Levantar do chão (um aliado reergueu): a queda tocada de trás para a frente, em segundos.
const LEVANTA_DUR := 1.0

var modelo: Node3D
var dono: Node3D
var punho: Node3D
## Pegada de fábrica do punho.
var punho_base := Basis.IDENTITY
## Mão com dedos (corpo do Meshy): o punho fica na palma e o pulso dobra como o de gente (_pulso_natural).
var _pulso_gente := false
## Onde o cabo passa na mão esquerda fechada, nos eixos do osso da mão (m). Sem dedos: 7 cm à frente do pulso.
var _palma_esq := Vector3(0, 0.07, 0)
## Empunhadura da mão esquerda e a pegada de fábrica dela (null: a arma não usa a mão esquerda).
var punho_esq: Node3D
var punho_esq_base := Basis.IDENTITY
var ap: AnimationPlayer
var arma_id := ""
var tipo := "machado"
var comprimento := 0.8
var cor_rastro := Color(1, 1, 1, 0.6)

## Estado de fora (quem manda é o player.gd).
var montado := false
## Montado: onde ficam os pés (cada montaria tem a sua largura, ver bicho.ESPECIES).
var pernas_sela := PERNAS_SELA
## A carga atrás da sela, em que a capa esbarra (bicho.ESPECIES "rolo"; zero = nenhuma).
var rolo_sela := Vector4.ZERO
var morto := false
## 0..1: quanto o golpe carregado já encheu (puxa a arma para trás do ombro).
var carga := 0.0
## Mirando uma habilidade de disparo: arma recuada, mão esquerda apontando para o alvo.
var mira := false
## Escudo no braço esquerdo (Baluarte): o modificador que leva o braço (braco_escudo.gd, null sem escudo) e a guarda
## pedida pelo player.gd: "" (comum), "investida" ou "muralha".
var braco_escudo = null
var guarda := ""
## O corpo está preso numa direção (mirando ou disparando) e as pernas andam para o lado ou de costas.
var passo_livre := false
## As pernas andam para trás: é o mesmo clipe tocado ao contrário (pernas_no_rumo.gd).
var de_costas := false
var _livre_t := 0.0
## Para onde as pernas vão no espaço do modelo (x = lado, y = frente); (0, 1) no andar comum. Só no corpo por código.
var _rumo := Vector2(0, 1)
var _vel_plano := Vector3.ZERO  # no mundo, suave como `vel`
var _angulo := 0.0
var _vel_crua := 0.0
var _atraso := 0.0  # m que o corpo andou e as pernas ainda não
## Quantas vezes mais comprido que o do clipe é o passo de andar (PASSADA_MAX).
var passada := 1.0
var _parado_t := 0.0
## Tempo que falta da cambalhota (o corpo encolhe).
var rolando := 0.0
## Quantas vezes mais lenta que o normal é a esquiva de agora (mochila pesada; quem diz é o player.gd).
var rola_lento := 1.0

## Golpe atual.
var golpe := ""
var golpe_t := 0.0
var golpe_dur := 0.4
var golpe_n := 0
var _combo_i := 0
var _desde_golpe := 99.0
var _rastro: Node3D

var _sk: Skeleton3D
var _a := Basis.IDENTITY  # esqueleto -> modelo (rotação)
var _a_inv := Basis.IDENTITY
var _k := 1.0  # unidade do esqueleto -> metros
var _o := {}  # nome do osso (sem prefixo) -> índice
var _rest := {}  # nome -> Transform3D global de descanso no espaço do modelo (metros)
var _len := {}
var _pos_ant := Vector3.INF
var vel := 0.0
var _fase := 0.0
var _passo_mov := 0.0  # 0 parado .. 1 andando (suave)
var _rolar_p := 0.0

## Corpo com animações próprias (ver CLIPE_GOLPES).
var clipes := false
## O jogador está subindo numa rocha (player._escalar): toca a escalada do arquivo.
var escalando := false
var _golpe_clipe := false  # o golpe atual vem do clipe
## Camada dos golpes capturados (null: corpo sem animações próprias ou golpes_novos desligada) e se o golpe atual é dela.
var camada = null
var golpe_na_camada := false
## Coreografia (coreografia.gd): o movimento próprio de cada golpe das armas do jogador (combos.gd) e das habilidades.
var coreo = null
var golpe_na_coreo := false
## Harpa do Bardo (camada_harpa.gd, null sem os clipes dela) e se o golpe atual é um toque nela.
var harpa = null
var golpe_na_harpa := false
## Segundos do movimento que já tinham passado quando o golpe saiu (o preparo do ataque pesado).
var golpe_ini := 0.0
## Segurando o ataque pesado: segundos (-1 = não está) e o golpe que ele prepara.
var preparo := -1.0
var preparo_nome := ""
## Os dois pés fora do chão no meio de um golpe com salto (pes_no_chao.gd solta os pés).
var no_ar := false
var _golpe_acerto := 0.36  # fração do golpe em que a arma chega
var _rola_clipe := 0.0
var _rolando_ant := 0.0
## Movimento com clipe próprio em andamento (salto, chegada no alto, queda da rocha): tempo que falta.
var _mov_clipe := 0.0
var mov_n := 0
var _levantando := false
var _desde_troca := 99.0
var _fase_sela := 0.0
var _acao_ant := ""
## Gesto em andamento (camada_acoes.gd): beber, obra, reergue, pesca_*...; ponto no mundo para onde ele vai.
var acoes = null
var acao := ""
var acao_t := 0.0
var acao_n := 0
var acao_ponto := Vector3.ZERO
var suaviza = null  # passagem entre as ações (suaviza_corpo.gd)
var no_rumo = null  # pernas para onde ele anda (pernas_no_rumo.gd)
var queda = null  # cair de uma pedra ou de um muro e pousar (queda_corpo.gd)
var pes = null  # pés firmes no chão (pes_no_chao.gd)

const OSSOS := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]


## Prende o corpo ao modelo do Tripo. Devolve null se o modelo não tem o esqueleto esperado.
static func montar(modelo_no: Node3D, quem: Node3D, punho_no: Node3D) -> Node:
	var achados := modelo_no.find_children("*", "Skeleton3D", true, false)
	if achados.is_empty():
		return null
	var sk: Skeleton3D = achados[0]
	var c = load("res://scripts/corpo.gd").new()
	c.name = "Corpo"
	c.modelo = modelo_no
	c.dono = quem
	c.punho = punho_no
	if punho_no != null:
		c.punho_base = punho_no.basis
	if not c._preparar(sk):
		c.free()
		return null
	sk.add_child(c)
	if golpes_novos:
		c.no_rumo = load("res://scripts/pernas_no_rumo.gd").prender(c, sk)
		c.camada = load("res://scripts/camada_golpes.gd").prender(c, sk)
		c.queda = load("res://scripts/queda_corpo.gd").prender(c, sk)
	load("res://scripts/porte_arma.gd").prender(c, sk)
	if c.camada != null:
		c.coreo = load("res://scripts/coreografia.gd").prender(c, sk)
		c.acoes = load("res://scripts/camada_acoes.gd").prender(c, sk)
		c.harpa = load("res://scripts/camada_harpa.gd").prender(c, sk)
		c.suaviza = load("res://scripts/suaviza_corpo.gd").prender(c, sk)
		c.pes = load("res://scripts/pes_no_chao.gd").prender(c, sk)
		load("res://scripts/contato_escalada.gd").prender(c, sk)
	return c


func _preparar(sk: Skeleton3D) -> bool:
	_sk = sk
	ap = modelo.get_node_or_null("Anim") as AnimationPlayer
	var prefixo := ""
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with("Hips"):
			prefixo = sk.get_bone_name(i).trim_suffix("Hips")
			break
	for nome in OSSOS:
		var i := sk.find_bone(prefixo + nome)
		if i < 0:
			return false
		_o[nome] = i
	# do esqueleto até o nó do modelo (sem a escala do próprio modelo) e a escala do modelo
	var t := Transform3D.IDENTITY
	var n: Node = sk
	while n != null and n != modelo:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	_k = modelo.scale.x * t.basis.get_scale().x
	_a = t.basis.orthonormalized()
	_a_inv = _a.inverse()
	for nome in OSSOS:
		var g := sk.get_bone_global_rest(_o[nome])
		_rest[nome] = Transform3D(_a * g.basis.orthonormalized(), _a * g.origin * _k)
	_pulso_gente = sk.find_bone(prefixo + "RightHandMiddle1") >= 0
	if sk.find_bone(prefixo + "LeftHandMiddle1") >= 0:
		# mesmo lugar da pegada da mão direita (Equipamento._punho_na_palma), do lado esquerdo
		var mf = load("res://scripts/mao_fechada.gd")
		var mao: Vector3 = mf.em(sk, prefixo, "LeftHand")
		var meio: Vector3 = mf.em(sk, prefixo, "LeftHandMiddle1")
		var eq = load("res://scripts/equipamento.gd")
		var c: Vector3 = mao.lerp(meio, eq.PEGADA_AO_LONGO) + mf.palma(sk, prefixo, "Left") * mao.distance_to(meio) * eq.PEGADA_FUNDO
		var g := sk.get_bone_global_rest(sk.find_bone(prefixo + "LeftHand")).basis.orthonormalized()
		_palma_esq = g.inverse() * (c - mao) * _k
	clipes = ap != null and ap.has_animation("Weapon_Combo_1")
	if clipes:
		modelo.set_meta("clipes", true)
	for lado in ["Left", "Right"]:
		_len[lado + "Coxa"] = _p(lado + "UpLeg").distance_to(_p(lado + "Leg"))
		_len[lado + "Canela"] = _p(lado + "Leg").distance_to(_p(lado + "Foot"))
		_len[lado + "Braco"] = _p(lado + "Arm").distance_to(_p(lado + "ForeArm"))
		_len[lado + "Antebraco"] = _p(lado + "ForeArm").distance_to(_p(lado + "Hand"))
	return true


func _p(nome: String) -> Vector3:
	return (_rest[nome] as Transform3D).origin


func _b(nome: String) -> Basis:
	return (_rest[nome] as Transform3D).basis


## Arma na mão: escolhe o tipo de golpe e mede o comprimento (para o rastro).
func set_arma(id: String) -> void:
	arma_id = id
	tipo = String(TIPO_ARMA.get(id, "machado"))
	_combo_i = 0
	comprimento = 0.8
	punho_esq = null
	if punho == null:
		return
	if tipo in NAS_DUAS:
		var achados := modelo.find_children("PunhoEsq", "Node3D", true, false)
		if not achados.is_empty():
			punho_esq = achados[0]
			if not punho_esq.has_meta("base"):
				punho_esq.set_meta("base", punho_esq.basis)
			punho_esq_base = punho_esq.get_meta("base")
			punho_esq.basis = punho_esq_base
			punho_esq.visible = punho.visible
		if tipo != "gemeas":
			comprimento = 0.16  # luva e flecha: a força sai da própria mão
			return
	if tipo == "funda":
		comprimento = 0.16  # as tiras são moles: quem bate é a pedra
		return
	var alto := 0.0
	for mi in punho.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var rel := _rel(m, punho)
		var cx := m.get_aabb()
		for i in 8:
			alto = maxf(alto, (rel * cx.get_endpoint(i)).y)
	if alto > 0.2:
		comprimento = alto


func _rel(no: Node3D, ate: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = no
	while n != null and n != ate:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


## Pegada normal da arma na mão direita.
func pegada() -> Basis:
	return punho_base


func duas_maos() -> bool:
	return tipo in DUAS_MAOS


## O tipo de arma cuja pose parada, andando e recuada este usa.
func familia() -> String:
	return String(COMO.get(tipo, tipo))


## Bate com o pulso reto, sem cabo na mão direita (socos, luvas e a mão da corda do arco).
func pulso_reto() -> bool:
	return tipo in PULSO_RETO


## A mão esquerda segura uma arma pelo cabo (a segunda lâmina ou o arco).
func arma_na_esq() -> bool:
	return punho_esq != null and tipo in ["gemeas", "arco", "harpa"]


## Mostra ou esconde o que está em cada mão (gestos, escalada).
func mostrar_armas(direita: bool, esquerda: bool) -> void:
	if punho != null:
		punho.visible = direita
	if punho_esq != null:
		punho_esq.visible = esquerda


## Começa um golpe. `forte` = golpe carregado (giro); `especial` = pancada das habilidades.
## `nome` força um golpe (o que chegou pela rede). Devolve o nome do golpe.
## Cambalhota do visual do jogador no progresso u (0..1): [giro em X, deslocamento local].
## O corpo encolhido vira uma bola de raio ~0,45 m; o giro é em volta do centro dela, que fica a
## um raio do chão (rola no chão, sem subir como um salto mortal). Sem o corpo novo, o boneco gira mais alto.
static func giro_cambalhota(u: float, tem_corpo: bool) -> Array:
	var suave := u * u * (3.0 - 2.0 * u)
	var ang := -TAU * suave
	# o corpo dobrado fica para a frente do quadril: o meio da bola vai um pouco à frente (-Z)
	var centro := Vector3(0, BOLA_RAIO, -0.2) if tem_corpo else Vector3(0, 0.9, 0)
	# um pulinho só para a bola não raspar no chão no meio da volta
	var pulo := sin(PI * u) * (0.06 if tem_corpo else 0.42)
	if tem_corpo and suave > 0.55:
		# de costas para o chão o corpo dobrado é mais baixo que de cabeça para baixo: desce junto
		pulo -= sin(PI * clampf((suave - 0.55) / 0.43, 0.0, 1.0)) * 0.3
	var giro := Basis(Vector3.RIGHT, ang)
	return [ang, Vector3(0, pulo, 0) + centro - giro * centro]


## `nome` vazio escolhe o golpe da vez no combo da arma; `inicio` = quanto do preparo já foi feito (ataque pesado).
func golpear(forte: bool = false, especial: bool = false, nome: String = "", inicio: float = 0.0) -> String:
	if nome == "" and not especial and tem_combo():
		nome = Combos.nome(arma_dos_golpes(), 2) if forte else golpe_da_vez()
	if Combos.da_arma(arma_dos_golpes(), nome):
		# o pesado e o carregado recomeçam o combo
		_combo_i = (Combos.ARMAS[arma_dos_golpes()]["combo"] as Array).find(nome) + 1
	if nome == "":
		if forte:
			nome = "giro"
		elif especial:
			nome = "pancada"
		else:
			if _desde_golpe > COMBO_PAUSA:
				_combo_i = 0
			var lista: Array = COMBOS[familia()]
			nome = lista[_combo_i % lista.size()]
			_combo_i += 1
	parar_acao()
	preparo = -1.0
	golpe = nome
	golpe_t = 0.0
	golpe_dur = float(DURACAO.get(nome, 0.45))
	golpe_n += 1
	_desde_golpe = 0.0
	_golpe_clipe = false
	golpe_na_harpa = harpa != null and harpa.tem(nome)
	golpe_na_coreo = not golpe_na_harpa and coreo != null and coreo.tem(nome)
	golpe_na_camada = not golpe_na_harpa and not golpe_na_coreo and camada != null and camada.faz(familia(), nome)
	golpe_ini = 0.0
	_golpe_acerto = 0.36
	if harpa != null and not golpe_na_harpa:
		harpa.largar()
	if golpe_na_harpa:
		var toque := feito(nome)
		golpe_dur = float(toque["dur"])
		_golpe_acerto = float(toque["acerto"]) / golpe_dur
		harpa.tocar()
	elif golpe_na_coreo:
		# o movimento toca no ritmo que faz o ponto de emendar cair junto com o fim da recarga da arma
		var f: Dictionary = coreo.feito(nome)
		var segura := float(f.get("segura", 0.0))
		golpe_ini = clampf(inicio, 0.0, segura)
		coreo.ritmo = 1.0
		if Combos.da_arma(arma_dos_golpes(), nome):
			coreo.ritmo = clampf((float(f.get("prox", f["dur"])) - segura) / Combos.recarga(arma_dos_golpes(), nome), 0.9, 1.6)
		var ate := maxf(0.03, float(f["acerto"]) - golpe_ini)
		golpe_dur = (float(f["dur"]) - golpe_ini) / coreo.ritmo
		_golpe_acerto = (ate / coreo.ritmo) / golpe_dur
		coreo.comecar(nome, golpe_ini)
	elif golpe_na_camada:
		var r: Array = camada.golpear(familia(), golpe_n - 1 if familia() == "soco" else (COMBOS[familia()] as Array).find(nome))
		golpe_dur = r[0]
		_golpe_acerto = r[1]
	elif clipes and nome != "giro":
		_tocar_golpe(nome)
	return nome


## Os tempos do movimento `nome`: "acerto", "prox", "dur"... (toque da harpa ou coreografia).
func feito(nome: String) -> Dictionary:
	if harpa != null and harpa.tem(nome):
		return harpa.TOQUES[nome]
	return coreo.feito(nome)


## Toca o pedaço do combo do clipe que corresponde ao golpe `nome` (o mesmo no coop: vem do nome e do número).
func _tocar_golpe(nome: String) -> void:
	var grupo := "arma1" if nome == "pancada" else String(CLIPE_TIPO.get(familia(), "arma1"))
	var c: Dictionary = CLIPE_GOLPES[grupo]
	if not ap.has_animation(c["clipe"]):
		return
	var partes: Array = c["partes"]
	var i := 0
	if nome == "pancada":
		i = partes.size() - 1  # a pancada das habilidades é o último golpe do combo (o mais forte)
	elif familia() == "soco":
		i = (golpe_n - 1) % partes.size()
	else:
		i = maxi(0, (COMBOS[familia()] as Array).find(nome)) % partes.size()
	var pt: Array = partes[i]
	golpe_dur *= CLIPE_DURACAO
	var trecho := float(pt[1]) - float(pt[0])
	_golpe_clipe = true
	_golpe_acerto = (float(pt[2]) - float(pt[0])) / trecho
	ap.play_section(c["clipe"], float(pt[0]), float(pt[1]), 0.08, trecho / golpe_dur)


## Fração do golpe em que a arma chega no alvo (o dano sai nesse instante).
func fracao_acerto() -> float:
	return _golpe_acerto


func em_golpe() -> bool:
	return golpe != "" and golpe_t < golpe_dur


## A coreografia manda no corpo (golpe ou preparo do ataque pesado): as poses de baixo continuam como se o jogador
## estivesse parado ou andando, porque é para elas que o golpe volta.
func em_coreografia() -> bool:
	return coreo != null and ((em_golpe() and golpe_na_coreo) or (preparo >= 0.0 and preparo_nome != ""))


## A arma na mão tem golpes próprios (combos.gd) e este corpo sabe fazê-los.
func tem_combo() -> bool:
	return coreo != null and Combos.ARMAS.has(arma_dos_golpes())


## De que arma são os golpes: a da mão, a não ser que a classe use os de outra (player.arma_dos_golpes).
func arma_dos_golpes() -> String:
	return String(dono.arma_dos_golpes()) if dono != null and dono.has_method("arma_dos_golpes") else arma_id


## Próximo golpe do combo; depois de uma pausa ele volta ao primeiro.
func golpe_da_vez() -> String:
	if _desde_golpe > golpe_dur + COMBO_PAUSA:
		_combo_i = 0
	return Combos.nome(arma_dos_golpes(), 0, _combo_i)


## O botão do ataque pesado foi apertado: o corpo faz o começo do golpe `nome` e espera nele até soltar (golpear).
func preparar(nome: String) -> void:
	if coreo == null or not coreo.tem(nome):
		return
	parar_acao()
	if harpa != null:
		harpa.largar()
	golpe = ""
	preparo = 0.0
	preparo_nome = nome


## Rolar, montar ou desistir no meio do golpe: larga o movimento na hora.
func cancelar_golpe() -> void:
	if golpe_na_coreo or golpe_na_harpa:
		golpe = ""
	golpe_na_coreo = false
	golpe_na_harpa = false
	preparo = -1.0
	no_ar = false


func _process_modification() -> void:
	if _sk == null or morto:
		return
	var dt := get_process_delta_time() if is_inside_tree() else 0.016
	if ap != null:
		dt *= ap.speed_scale  # a pausa do acerto vale para o corpo também
	_medir(dt)
	_desde_golpe += dt
	if golpe != "":
		golpe_t += dt
		if golpe_t >= golpe_dur:
			golpe = ""
	if preparo >= 0.0:
		preparo += dt
	rolando -= dt
	if clipes:
		var valia := influence
		_clipes(dt)
		# o motor mistura este quadro com a influência que valia antes: no fim da descida a pose ainda conta
		if influence <= 0.001 and (valia <= 0.001 or valia > 0.5):
			_rastro_do_golpe(_golpe_estado())
			return
	_rolar_p = move_toward(_rolar_p, 1.0 if rolando > 0.0 else 0.0, dt * 22.0)  # encolhe logo no começo da volta
	_pose(dt)


## Corpo com animações próprias: escolhe o que toca (andar, correr, golpe, esquiva) e quanto o corpo por
## código entra por cima (influence: 1 parado, montado, preparando ou girando o golpe carregado).
func _clipes(dt: float) -> void:
	if rolando > 0.0 and _rolando_ant <= 0.0 and ap.has_animation("Roll_Dodge_1"):
		_rola_clipe = CLIPE_ROLA_DUR * rola_lento
		ap.play_section("Roll_Dodge_1", CLIPE_ROLA[0], CLIPE_ROLA[1], 0.06 if suaviza == null else 0.0, (CLIPE_ROLA[1] - CLIPE_ROLA[0]) / _rola_clipe)
	_rolando_ant = rolando
	_rola_clipe -= dt
	var codigo := montado or carga > 0.0 or mira or golpe == "giro"
	var clipe_golpe := em_golpe() and _golpe_clipe
	_mov_clipe = 0.0 if escalando else _mov_clipe - dt  # voltou à parede: larga o clipe de subir no alto
	if _levantando and (vel > 0.6 or _mov_clipe <= 0.0):
		_levantando = false  # já saiu andando
		_mov_clipe = 0.0
	var alvo := 1.0
	var estica := 1.0
	if _rola_clipe > 0.0 or clipe_golpe or _mov_clipe > 0.0:
		alvo = 0.0
	elif escalando and ap.has_animation("climbing_up_wall"):
		alvo = 0.0
		if ap.current_animation != "climbing_up_wall":
			# do arquivo só vem o jeito do tronco, da cabeça e dos dedos, quase parado: quem dá os passos, com as mãos
			# e os pés presos na parede, é o contato_escalada.gd
			ap.play("climbing_up_wall", 0.15, 0.05)
			ap.seek(CLIPE_ESCALA_POSE)
	elif vel > 0.4 and (not codigo or _pernas_do_clipe()):
		alvo = 1.0 if codigo else 0.0
		var troca: Array = CLIPE_LIVRE if rumo_livre() else [CLIPE_ANDA, CLIPE_CORRE]
		var nome := "run" if vel > float(troca[0 if ap.current_animation == "run" else 1]) else "walk"
		if rumo_livre() and nome == "walk":
			estica = clampf(vel / PASSADA_DE, 1.0, PASSADA_MAX)
		var vel_clipe := _ritmo_do_passo(nome)
		_desde_troca += dt
		if ap.current_animation != nome:
			ap.play(nome, CLIPE_MISTURA, vel_clipe)
			_desde_troca = 0.0
			if rumo_livre():
				ap.seek(_fase_do_passo(nome) * ap.current_animation_length)
		elif _desde_troca > CLIPE_MISTURA and absf(ap.get_playing_speed() - vel_clipe) > 0.05:
			ap.play(nome, -1, vel_clipe)
		if rumo_livre():
			_passo_pelo_chao(nome, dt)
	elif not em_golpe() and _rola_clipe <= 0.0 and _mov_clipe <= 0.0 and ap.current_animation != "idle":
		ap.play("idle", 0.2)
	passada = move_toward(passada, estica, dt * 2.0)
	var acao: String = suaviza.acao_agora() if suaviza != null else ""
	if acao != _acao_ant:
		# quem faz a passagem entre as ações é o suaviza_corpo.gd
		_acao_ant = acao
		influence = alvo
		return
	influence = move_toward(influence, alvo, dt * (10.0 if alvo < influence else 6.0))


## Toca um pedaço de clipe de movimento (CLIPE_SALTO, CLIPE_TOPO, CLIPE_QUEDA) por cima do andar.
## Sem o clipe no arquivo (corpo por código), não faz nada.
func movimento(c: Array) -> void:
	if not clipes or ap == null or not ap.has_animation(String(c[0])) or em_golpe():
		return
	_mov_clipe = float(c[3])
	mov_n += 1
	_levantando = false
	ap.play_section(String(c[0]), float(c[1]), float(c[2]), 0.1 if suaviza == null else 0.0, (float(c[2]) - float(c[1])) / float(c[3]))


## Morreu: os joelhos cedem na hora, a partir da pose em que ele estava.
func morrer() -> void:
	morto = true
	if ap == null or not ap.has_animation("death"):
		return
	if clipes:
		ap.play_section("death", CLIPE_MORTE, -1.0, 0.05 if suaviza == null else 0.0)
	else:
		ap.play("death", 0.05)


## Um aliado reergueu o jogador: sai do chão em vez de aparecer em pé.
func levantar() -> void:
	morto = false
	_mov_clipe = 0.0
	rolando = 0.0
	if agir("levanta"):
		return
	if not clipes or not ap.has_animation("death"):
		return
	var dura := ap.get_animation("death").length
	_mov_clipe = LEVANTA_DUR
	mov_n += 1
	_levantando = true
	influence = 0.0
	ap.play_section("death", 0.0, dura, 0.0, -dura / LEVANTA_DUR, true)


## Começa o gesto `nome` (CamadaAcoes.ACOES) voltado para `ponto` (no mundo). Devolve false se o corpo está ocupado.
func agir(nome: String, ponto := Vector3.ZERO) -> bool:
	if acoes == null or not acoes.ACOES.has(nome) or not pode_agir():
		return false
	if harpa != null:
		harpa.largar()
	acao = nome
	acao_t = 0.0
	acao_n += 1
	acao_ponto = ponto
	acoes.trocou()
	return true


## Lutar, rolar, montar, escalar e cair vêm antes de qualquer gesto.
func pode_agir() -> bool:
	return not (morto or montado or escalando or mira or carga > 0.0 or preparo >= 0.0 or em_golpe() or rolando > 0.0 or esquivando() or em_movimento() or caindo())


## Para o gesto (só se o nome começa com `prefixo`).
func parar_acao(prefixo: String = "") -> void:
	if acao == "" or not acao.begins_with(prefixo):
		return
	acao = ""
	if acoes != null:
		acoes.trocou()


## Levou dano: o tronco cede. `para` é para onde o golpe empurra, no mundo; `forca` de 0 a 1.
func susto(para: Vector3, forca: float) -> void:
	if suaviza == null or morto:
		return
	para.y = 0.0
	suaviza.susto(modelo.global_basis.orthonormalized().inverse() * para.normalized(), clampf(forca, 0.0, 1.0))


## A esquiva rolante ainda está tocando.
func esquivando() -> bool:
	return _rola_clipe > 0.0


func em_movimento() -> bool:
	return _mov_clipe > 0.0


## No ar, caindo de um lugar alto.
func caindo() -> bool:
	return queda != null and queda.caindo


func _medir(dt: float) -> void:
	if dono == null or dt <= 0.0:
		return
	var p := dono.global_position
	if _pos_ant != Vector3.INF:
		var d := Vector3(p.x - _pos_ant.x, 0, p.z - _pos_ant.z) / dt
		if d.length() > 30.0:
			d = Vector3.ZERO  # teletransporte
		# o rumo é medido na velocidade já suave: num monitor rápido há quadros em que a física não andou
		_vel_plano = _vel_plano.lerp(d, clampf(dt * 12.0, 0.0, 1.0))
		_vel_crua = d.length()
		vel = lerpf(vel, _vel_crua, clampf(dt * 12.0, 0.0, 1.0))
		_parado_t = _parado_t + dt if _vel_crua < 0.4 else 0.0
		if _parado_t > 0.034 and rumo_livre():
			vel = 0.0  # preso numa direção, parar é na hora: os pés assentam na guarda em vez de seguir andando no lugar
	_pos_ant = p
	_livre_t = RUMO_SOBRA if passo_livre else _livre_t - dt


## As pernas seguem o rumo de verdade, e não a frente do corpo.
func rumo_livre() -> bool:
	return passo_livre or _livre_t > 0.0


## Ângulo (rad) entre o rumo e a frente do corpo: + é para a esquerda, PI é de costas. Parado, vale o último.
func rumo() -> float:
	if _vel_plano.length() > 0.4:
		var v := modelo.global_basis.orthonormalized().inverse() * _vel_plano
		_angulo = atan2(v.x, v.z)
	return _angulo


## As pernas vêm do clipe de andar ou de correr (mesmo com o tronco e os braços por código, mirando).
func no_passo() -> bool:
	return clipes and vel > 0.4 and ap.current_animation in ["walk", "run"] and not (montado or morto or escalando or esquivando() or em_movimento() or caindo())


## Velocidade em que o clipe de andar ou correr toca para o pé acompanhar o chão (negativa andando de costas).
func _ritmo_do_passo(nome: String) -> float:
	var r := clampf(vel / vel_do_clipe(nome), CLIPE_RITMO[0], CLIPE_RITMO_LIVRE if rumo_livre() else CLIPE_RITMO[1])
	if _os_dois_no_ar(nome):
		r = maxf(r, 1.0)
	return r * (-1.0 if de_costas else 1.0)


## Quanto o clipe anda por segundo no ritmo normal, com a passada de agora.
func vel_do_clipe(nome: String) -> float:
	return float(CLIPE_VEL[nome]) * (passada if nome == "walk" else 1.0)


func _os_dois_no_ar(nome: String) -> bool:
	if nome != "run" or ap.current_animation != nome:
		return false
	var f := ap.current_animation_position / ap.current_animation_length
	for v in CLIPE_VOO:
		if f > float(v[0]) and f < float(v[1]):
			return true
	return false


## Preso numa direção, o clipe segue o chão percorrido e não só o relógio: o jogador sai e para quase de uma vez, e no
## ritmo da velocidade suave o pé que pisou ficava 25 cm para trás.
func _passo_pelo_chao(nome: String, dt: float) -> void:
	if _os_dois_no_ar(nome):
		return
	_atraso += (_vel_crua - absf(ap.get_playing_speed()) * vel_do_clipe(nome)) * dt
	var anda := _atraso * (1.0 - exp(-dt * 40.0))
	_atraso -= anda
	ap.seek(fposmod(ap.current_animation_position + anda / vel_do_clipe(nome) * (-1.0 if de_costas else 1.0), ap.current_animation_length))


## O passo muda de sentido (pernas_no_rumo.gd): o clipe segue ao contrário, do ponto em que as pernas estão.
func virar_passo(costas: bool) -> void:
	if costas == de_costas:
		return
	de_costas = costas
	if not no_passo():
		return
	var nome := ap.current_animation
	ap.play(nome, CLIPE_MISTURA, _ritmo_do_passo(nome))
	ap.seek(_fase_do_passo(nome) * ap.current_animation_length)
	_desde_troca = 0.0


## Em que fase do clipe as pernas já estão, pelo pé de apoio: ele continua onde está e o outro dá o passo.
func _fase_do_passo(nome: String) -> float:
	var para := _vel_plano.normalized()
	var apoio: Array = pes.apoio(para) if pes != null else []
	if apoio.is_empty():
		return 0.0
	return _fase_do_pe(nome, apoio[0], ((apoio[1] as Vector3) - modelo.global_position).dot(para) * (-1.0 if de_costas else 1.0))


## A fase em que o pé de `lado` está `longe` metros à frente do quadril.
func _fase_do_pe(nome: String, lado: String, longe: float) -> float:
	return fposmod(float(CLIPE_MEIO[nome][lado]) - clampf(longe, -0.36, 0.36) / (vel_do_clipe(nome) * ap.get_animation(nome).length), 1.0)


## Pousou de uma queda com o pé de `lado` na frente (`longe` metros): o passo segue dele em vez de trocar de perna.
func pousar(lado: String, longe: float) -> void:
	if no_passo():
		ap.seek(_fase_do_pe(ap.current_animation, lado, longe) * ap.current_animation_length)


## Mirando, o corpo por código faz só o tronco e os braços: as pernas são as do clipe, as mesmas de quem anda batendo.
func _pernas_do_clipe() -> bool:
	return clipes and mira and not montado and carga <= 0.0


# ------------------------------------------------------------------ pose

func _pose(dt: float) -> void:
	var anda := vel if not montado else 0.0
	var para := Vector2(0, 1).rotated(-rumo()) if rumo_livre() else Vector2(0, 1)
	_rumo = _rumo.lerp(para, clampf(dt * 12.0, 0.0, 1.0))
	_passo_mov = move_toward(_passo_mov, smoothstep(0.2, 1.0, anda), dt * 4.0)
	# ritmo: o ciclo (dois passos) fica mais curto quanto mais rápido; a passada no chão tem ~0,62 m
	var ciclo := clampf(0.98 - 0.075 * anda, 0.44, 0.98)
	var passada := 0.62
	var apoio := clampf(passada / maxf(anda * ciclo, 0.01), 0.24, 0.62)
	var so_tronco := _pernas_do_clipe()
	if so_tronco and no_passo():
		_fase = fposmod(ap.current_animation_position / ap.current_animation_length - CLIPE_PE_D, 1.0)
	elif anda > 0.05:
		_fase = fmod(_fase + dt / ciclo, 1.0)
	var corrida := smoothstep(2.0, 7.0, anda) * _passo_mov

	# golpe: progresso e peso (entra rápido, sai devagar)
	var g := _golpe_estado()
	var peso_g: float = g["peso"]

	# ---- quadril e tronco
	var pe_l := fmod(_fase + 0.5, 1.0)
	var pe_r := _fase
	var desce := 0.0
	for f in [pe_l, pe_r]:
		if f < apoio:
			desce = maxf(desce, sin(PI * f / apoio))
	var giro_passo := sin(TAU * _fase) * _passo_mov
	var quadril_y := -0.01 - 0.02 * corrida - (0.018 + 0.012 * corrida) * desce * _passo_mov + 0.012 * sin(Time.get_ticks_msec() * 0.003) * (1.0 - _passo_mov)
	var quadril_giro := deg_to_rad(9.0) * giro_passo
	var inclina := deg_to_rad(3.0 + 6.0 * corrida)
	var golpe_giro: float = g["giro"]
	var golpe_incl: float = g["incl"]
	if montado:
		# sentado na sela: o quadril desce e o tronco inclina um pouco para a frente
		# e o tronco amortece o trote; quem sobe e desce o corpo com a passada é a sela (bicho._sentar)
		var trote := minf(vel / 6.0, 1.0)
		_fase_sela = fmod(_fase_sela + dt * lerpf(1.2, 2.4, trote), 1.0)
		quadril_y = -0.36
		inclina = deg_to_rad(10.0 + 6.0 * trote + 4.0 * trote * sin(TAU * _fase_sela - 1.1))
	# cambalhota: encolhe tudo
	quadril_y = lerpf(quadril_y, -0.42, _rolar_p)
	# bem dobrado: a cabeça vai para perto dos joelhos e o corpo cabe numa bola
	inclina = lerpf(inclina, deg_to_rad(80.0), _rolar_p)

	var q_quadril := Basis(Vector3.UP, quadril_giro + golpe_giro * 0.35)
	if not so_tronco:
		_por_base("Hips", q_quadril * _b("Hips"), _p("Hips") + Vector3(0, quadril_y, 0))
	# tronco: cada parte da coluna leva a sua fração do giro (contra o quadril e para o lado do golpe) e da inclinação
	var tronco := [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35]]
	var acum := q_quadril
	var giro_alvo := -quadril_giro * 0.6 + golpe_giro
	var g_atual := quadril_giro + golpe_giro * 0.35
	var incl_atual := 0.0
	for par in tronco:
		var parte: float = par[1]
		g_atual = lerpf(g_atual, giro_alvo, parte / 0.65 if par[0] != "Spine" else 0.3)
		incl_atual += (inclina + golpe_incl) * parte
		acum = Basis(Vector3.UP, g_atual) * Basis(Vector3.RIGHT, incl_atual)
		_por_base(par[0], acum * _b(par[0]))
	# cabeça olha para a frente
	var cab := Basis(Vector3.UP, golpe_giro * 0.3) * Basis(Vector3.RIGHT, incl_atual * 0.15)
	_por_base("Neck", cab * _b("Neck"))
	_por_base("Head", cab * _b("Head"))
	for lado in ["Left", "Right"]:
		_por_base(lado + "Shoulder", acum * _b(lado + "Shoulder"))

	# ---- pernas
	for lado in ["Left", "Right"] if not so_tronco else []:
		var f: float = pe_l if lado == "Left" else pe_r
		var s := 1.0 if lado == "Left" else -1.0
		var base: Vector3 = _p(lado + "Foot")
		var largura := lerpf(1.0, 0.75, corrida)
		var alvo := Vector3(base.x * largura, base.y, base.z)
		var pe_incl := 0.0
		if _passo_mov > 0.0:
			var z := 0.0
			var y := 0.0
			if f < apoio:
				var u := f / apoio
				z = passada * (0.5 - u)
				pe_incl = deg_to_rad(-12.0) * smoothstep(0.65, 1.0, u)  # o calcanhar sobe no fim do apoio
			else:
				var u := (f - apoio) / (1.0 - apoio)
				var su := u * u * (3.0 - 2.0 * u)
				z = passada * (su - 0.5) - 0.12 * corrida * sin(PI * u) * (1.0 - u)
				y = (0.1 + 0.16 * corrida) * pow(sin(PI * u), 0.8)
				pe_incl = lerpf(deg_to_rad(28.0), deg_to_rad(-6.0), su)
			var giro_pe := Basis(Vector3.UP, quadril_giro * 0.5)
			var mov := Vector3(base.x * largura + z * _rumo.x * 0.7, base.y + y, base.z + z * _rumo.y + 0.06 * corrida)
			alvo = alvo.lerp(giro_pe * mov, _passo_mov)
			pe_incl *= _passo_mov
		# base de golpe: no golpe parado, abre a base (pé esquerdo à frente, direito atrás)
		if _passo_mov < 0.5:
			alvo += Vector3(0.03 * s, 0, 0.13 * s) * peso_g * (1.0 - _passo_mov * 2.0)
		if montado:
			# pernas abertas em volta do corpo do bicho, pés para baixo nos flancos
			alvo = _p(lado + "UpLeg") + Vector3(pernas_sela.x * s, quadril_y - pernas_sela.y, pernas_sela.z)
		alvo = alvo.lerp(_p(lado + "UpLeg") + Vector3(0.12 * s, quadril_y - 0.22, 0.3), _rolar_p)
		var joelho := Vector3(0.12 * s, 0, 1).normalized()
		if montado:
			joelho = Vector3(0.5 * s, 0, 1).normalized()
		_perna(lado, alvo, joelho, Basis(Vector3.RIGHT, pe_incl) * _b(lado + "Foot"))

	# ---- braços
	var balanco := sin(TAU * _fase) * _passo_mov  # braço esquerdo vai para a frente com a perna direita
	var ombro_r := _pos("RightArm")
	var ombro_l := _pos("LeftArm")
	# mão direita (com a arma), parada/andando
	var amp := lerpf(0.12, 0.26, corrida)
	# mão um pouco para fora do quadril, arma em pé na frente do corpo (antes ficava deitada na cintura)
	var r_alvo := ombro_r + Vector3(-0.15, -0.48 + 0.08 * corrida, 0.1 + 0.12 * corrida - amp * balanco * 0.6)
	var arma_dir := Vector3(-0.22, 0.78, 0.58).normalized()  # cabo para cima, um pouco à frente e para fora
	var fio := Vector3(0, -0.85, 0.55)
	var l_alvo := ombro_l + Vector3(0.15, -0.46 + 0.08 * corrida + 0.06 * maxf(balanco, 0.0), 0.06 + 0.1 * corrida + amp * balanco)
	if duas_maos():
		if familia() == "lanca":
			# lança na mão, ponta à frente e um pouco para cima
			# lança inclinada para cima, ao lado do corpo: o pé do cabo fica fora do tronco
			r_alvo = ombro_r + Vector3(-0.16, -0.4 + 0.06 * corrida, 0.12 - 0.06 * balanco)
			arma_dir = Vector3(-0.12, 0.62, 0.78).normalized()
			fio = Vector3(0, -1, 0)
			if _pulso_gente:
				# corpo do Meshy: em pé na frente do ombro direito, longe do rosto e ao alcance da mão esquerda
				r_alvo = ombro_r + Vector3(-0.05, -0.42 + 0.06 * corrida, 0.2 - 0.06 * balanco)
				arma_dir = LANCA_DIR_GENTE.normalized()
		else:
			r_alvo = ombro_r + GUARDA_DUAS[tipo][0]
			arma_dir = (GUARDA_DUAS[tipo][1] as Vector3).normalized()
			fio = Vector3(0, -0.6, -0.8) if tipo == "martelo" else Vector3(0, 0, 1)
	# preparo do golpe carregado: arma erguida por cima do ombro (deitada atrás da cabeça, ela ficava de ponta-cabeça);
	# a lança sobe menos, para a mão esquerda continuar no cabo
	var ca := smoothstep(0.0, 1.0, carga) * (1.0 - peso_g)
	if ca > 0.0:
		var alto := Vector3(-0.16, 0.1, 0.05) if familia() != "lanca" else Vector3(-0.12, -0.25, 0.26)
		var atras := Vector3(-0.2, 0.85, -0.5) if familia() != "lanca" else Vector3(-0.3, 0.9, -0.25)
		r_alvo = r_alvo.lerp(ombro_r + alto, ca)
		arma_dir = arma_dir.slerp(atras.normalized(), ca)
		fio = fio.lerp(Vector3(0, 0, -1), ca)
	# mirando: a arma recua ao lado do corpo e a mão esquerda aponta para onde o disparo vai
	if mira and peso_g < 1.0:
		var respira := 0.012 * sin(Time.get_ticks_msec() * 0.004)
		r_alvo = ombro_r + Vector3(-0.14, -0.16 + respira, 0.08)
		arma_dir = Vector3(-0.12, 0.8, 0.42).normalized()
		fio = Vector3(0, -0.6, 0.8)
		l_alvo = ombro_l + Vector3(-0.1, -0.06 - respira, 0.46)
	var mao_redea = null
	if montado and not mira:
		# rédeas na mão esquerda, em cima do arção da sela (na direita vai a arma: porte_arma.gd)
		l_alvo = _pos("Hips") + REDEA + Vector3(0, 0.02 * sin(TAU * _fase_sela), 0)
		mao_redea = _mao_esq_base(Vector3(0.0, 0.75, 0.6))
	# golpe
	if peso_g > 0.0:
		r_alvo = r_alvo.lerp(g["mao"], peso_g)
		arma_dir = arma_dir.slerp((g["dir"] as Vector3).normalized(), peso_g)
		fio = fio.lerp(g["fio"], peso_g)
		if not duas_maos():
			l_alvo = l_alvo.lerp(ombro_l + g["esq"], peso_g)
	# cambalhota: mãos nos joelhos
	r_alvo = r_alvo.lerp(Vector3(-0.2, 0.45 + 0.42 + quadril_y, 0.35), _rolar_p)
	l_alvo = l_alvo.lerp(Vector3(0.2, 0.45 + 0.42 + quadril_y, 0.35), _rolar_p)
	var mao_r := _menos_torcido("Right", _base_da_mao(arma_dir, fio), (ca if tipo in COM_FRENTE else 1.0) - peso_g * 0.7)
	if tipo in NAS_DUAS and tipo != "gemeas":
		_braco("Right", r_alvo, Vector3(-0.4, -0.3, -1.0).normalized(), null)
	else:
		_braco("Right", _pulso(r_alvo, mao_r), Vector3(-0.4, -0.3, -1.0).normalized(), mao_r, lerpf(PULSO_PARADO, PULSO_GOLPE, peso_g))
	if duas_maos() and not mira and not montado and _rolar_p < 0.5:
		var parada := float(MAO_ESQ[tipo]) if not (_pulso_gente and familia() == "lanca") else LANCA_MAO_ESQ_GENTE
		var segura := r_alvo + arma_dir.normalized() * lerpf(parada, float(g["cabo"]), peso_g)
		var cot := Vector3(0.8, -0.6, -0.3).normalized()
		var mao_l := _mao_esq_base(arma_dir)
		_braco("Left", segura - mao_l * _palma_esq, cot, mao_l)
	else:
		_braco("Left", l_alvo, Vector3(0.4, -0.3, -1.0).normalized(), mao_redea)

	# o rastro acompanha a ponta da arma só na parte rápida do golpe
	_rastro_do_golpe(g)


## Base da mão direita no espaço do modelo para a arma apontar `dir` (cabo) com o fio (lado dos dedos) para `fio`.
func _base_da_mao(dir: Vector3, fio: Vector3) -> Basis:
	var y := dir.normalized()
	var f := fio - y * fio.dot(y)
	if f.length() < 0.01:
		f = Vector3(0, 0, 1) - y * y.z
		if f.length() < 0.01:
			f = Vector3(1, 0, 0)
	var x := f.normalized()
	var z := x.cross(y)
	var desejo := Basis(x, y, z)
	var pl := punho_base.orthonormalized() if punho != null else Basis.IDENTITY
	return desejo * pl.inverse()


## O mesmo para a mão esquerda, com a arma dela.
func _base_da_mao_esq(dir: Vector3, fio: Vector3) -> Basis:
	var y := dir.normalized()
	var f := fio - y * fio.dot(y)
	if f.length() < 0.01:
		f = Vector3(0, 0, 1) - y * y.z if absf(y.z) < 0.9 else Vector3(1, 0, 0) - y * y.x
	var x := f.normalized()
	return Basis(x, y, x.cross(y)) * punho_esq_base.orthonormalized().inverse()


## Base da mão esquerda segurando o cabo: dedos em volta do cabo, polegar na direção da ponta.
func _mao_esq_base(dir: Vector3) -> Basis:
	var cabo := dir.normalized()
	# os dedos da mão (eixo +Y do osso) cruzam o cabo, apontando para a direita do personagem
	var dedos := Vector3(-1, 0, 0) - cabo * -cabo.x
	if dedos.length() < 0.01:
		dedos = Vector3(0, -1, 0) - cabo * -cabo.y
	dedos = dedos.normalized()
	var r: Basis = _b("LeftHand")
	var d0 := r.y
	var c0 := Vector3(0, 0, 1) - d0 * d0.z  # referência de descanso (polegar para a frente)
	return _quadro(dedos, cabo) * _quadro(d0, c0).inverse() * r


## Onde fica o pulso para a mão segurar a arma no ponto `segura`.
func _pulso(segura: Vector3, mao: Basis) -> Vector3:
	if punho == null:
		return segura
	return segura - mao * punho.position


# ---------------------------------------------------------------- golpes

## Estado do golpe agora: peso (0..1), mão direita, direção do cabo, lado do fio, giro e inclinação do tronco,
## mão esquerda (uma mão) e onde ela segura o cabo (duas mãos).
func _golpe_estado() -> Dictionary:
	var r := {"peso": 0.0, "giro": 0.0, "incl": 0.0, "mao": Vector3.ZERO, "dir": Vector3.UP, "fio": Vector3.FORWARD,
		"esq": Vector3(0.1, -0.44, 0.1), "rapido": false, "cabo": float(MAO_ESQ.get(tipo, 0.0))}
	if not em_golpe():
		return r
	var u := golpe_t / golpe_dur
	r["peso"] = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.72, 1.0, u))
	# progresso do movimento: preparo (parado no começo do arco), golpe rápido, segue um pouco
	var prog := 0.0
	if u < 0.26:
		prog = 0.0
	elif u < 0.5:
		var v := (u - 0.26) / 0.24
		prog = 1.0 - pow(1.0 - v, 3.0)
	else:
		prog = 1.0 + 0.08 * smoothstep(0.5, 0.75, u)
	r["rapido"] = u > 0.24 and u < 0.56
	if golpe_na_coreo or golpe_na_harpa:
		r["peso"] = 0.0
		r["rapido"] = false  # golpes e habilidades têm a meia-lua deles (vfx_golpes.gd, vfx_habilidades.gd)
		return r
	if golpe_na_camada:
		# quem faz o golpe é a camada: daqui sai só o rastro
		r["peso"] = 0.0
		r["rapido"] = absf(golpe_t - _golpe_acerto * golpe_dur) < 0.075
		return r
	if _golpe_clipe:
		r["rapido"] = u > _golpe_acerto - 0.22 and u < _golpe_acerto + 0.1
	var ombro := Vector3(-0.2, 1.36, 0.0)
	var meio := Vector3(-0.02, 1.25, 0.12)
	match golpe:
		"lado", "lado2", "varrida":
			# da direita para a esquerda, na altura do peito (lado2: martelo; varrida: lança, mais baixa)
			var piv := ombro if golpe == "lado" else meio
			var altura := 0.0 if golpe != "varrida" else -0.18
			var eixo := Vector3(0, 1, -0.12).normalized()
			var ini := Vector3(-1, 0.1, -0.55).normalized()
			_arco(r, piv + Vector3(0, altura, 0), eixo, ini, deg_to_rad(-25.0), deg_to_rad(185.0), prog, 0.5)
			r["giro"] = lerpf(deg_to_rad(-55.0), deg_to_rad(50.0), clampf(prog, 0.0, 1.0))
			r["esq"] = Vector3(0.12, -0.38, lerpf(0.3, -0.1, prog))
			if golpe == "varrida":
				r["cabo"] = -0.32  # na varrida a mão esquerda vai para o pé da lança
		"volta":
			# de volta: da esquerda para a direita, com as costas da mão
			var eixo := Vector3(0, 1, 0.1).normalized()
			var ini := Vector3(1, 0.05, -0.15).normalized()
			_arco(r, ombro + Vector3(0.12, -0.05, 0.05), eixo, ini, deg_to_rad(20.0), deg_to_rad(-175.0), prog, 0.48)
			r["giro"] = lerpf(deg_to_rad(45.0), deg_to_rad(-50.0), clampf(prog, 0.0, 1.0))
			r["esq"] = Vector3(0.14, -0.4, lerpf(-0.12, 0.25, prog))
		"cima", "cima2", "pancada":
			# de cima para baixo, na frente (cima2/pancada: duas mãos, mais alto e mais fundo)
			var piv := ombro + Vector3(0.05, 0.0, 0.0) if golpe == "cima" else meio + Vector3(0, 0.1, 0)
			var eixo := Vector3(1, 0, 0)
			var ini := Vector3(-0.1, 0.45, -1.0).normalized()
			var fim := deg_to_rad(160.0) if golpe == "cima" else deg_to_rad(175.0)
			_arco(r, piv, eixo, ini, deg_to_rad(-15.0), fim, prog, 0.5)
			r["giro"] = deg_to_rad(-12.0) * (1.0 - clampf(prog, 0.0, 1.0))
			r["incl"] = lerpf(deg_to_rad(-12.0), deg_to_rad(22.0), clampf(prog, 0.0, 1.0))
			r["esq"] = Vector3(0.14, -0.3, lerpf(0.05, 0.3, prog))
		"diagonal":
			var eixo := Vector3(0.75, 0.66, -0.1).normalized()
			var ini := Vector3(-0.7, 0.7, -0.4).normalized()
			_arco(r, ombro, eixo, ini, deg_to_rad(-15.0), deg_to_rad(170.0), prog, 0.5)
			r["giro"] = lerpf(deg_to_rad(-45.0), deg_to_rad(40.0), clampf(prog, 0.0, 1.0))
			r["incl"] = lerpf(0.0, deg_to_rad(12.0), clampf(prog, 0.0, 1.0))
			r["esq"] = Vector3(0.12, -0.38, lerpf(0.28, -0.08, prog))
		"subida":
			var eixo := Vector3(0.75, 0.66, -0.1).normalized()
			var ini := Vector3(0.75, -0.55, -0.1).normalized()
			_arco(r, ombro + Vector3(0.1, -0.05, 0.05), eixo, ini, deg_to_rad(15.0), deg_to_rad(-165.0), prog, 0.5)
			r["giro"] = lerpf(deg_to_rad(40.0), deg_to_rad(-45.0), clampf(prog, 0.0, 1.0))
			r["esq"] = Vector3(0.14, -0.4, lerpf(-0.1, 0.25, prog))
		"estocada", "estocada_alta", "estocada_curta":
			# puxa para trás e empurra reto para a frente
			var alto := 0.12 if golpe == "estocada_alta" else 0.0
			var tras := Vector3(-0.22, 1.12 + alto, -0.18)
			var frente := Vector3(-0.08, 1.2 + alto, 0.5 if golpe != "estocada_curta" else 0.42)
			var p := clampf(prog, 0.0, 1.1)
			r["mao"] = tras.lerp(frente, p)
			var mira := Vector3(0.06, -0.08 + alto * 0.3, 1.0) if golpe != "estocada_curta" else Vector3(0.05, 0.0, 1.0)
			r["dir"] = mira.normalized()
			r["fio"] = Vector3(0, -1, 0) if golpe != "estocada_curta" else Vector3(-1, 0, 0)
			r["giro"] = lerpf(deg_to_rad(-35.0), deg_to_rad(15.0), p)
			r["incl"] = lerpf(deg_to_rad(-4.0), deg_to_rad(12.0), p)
			r["esq"] = Vector3(0.12, -0.38, lerpf(0.25, -0.12, p))
		"giro":
			# golpe carregado: a arma esticada para o lado; quem gira é o corpo todo (player.gd)
			var p := clampf(prog, 0.0, 1.0)
			r["mao"] = Vector3(-0.62, 1.12, 0.28).lerp(Vector3(-0.66, 1.1, 0.12), p)
			r["dir"] = Vector3(-1.0, 0.08, 0.3).normalized()
			r["fio"] = Vector3(0, 0, 1)
			r["giro"] = lerpf(deg_to_rad(-30.0), deg_to_rad(10.0), p)
			r["incl"] = deg_to_rad(8.0)
			r["esq"] = Vector3(0.3, -0.3, -0.05)
	return r


## Mão num arco: gira `ini` em volta de `eixo` (no ponto `piv`) do ângulo a0 ao a1 conforme `prog`.
## O cabo aponta para fora do arco (um pouco à frente) e o fio vai na direção do movimento.
func _arco(r: Dictionary, piv: Vector3, eixo: Vector3, ini: Vector3, a0: float, a1: float, prog: float, raio: float) -> void:
	var ang := lerpf(a0, a1, prog)
	var radial := ini.rotated(eixo, ang).normalized()
	var sentido := signf(a1 - a0)
	var tang := eixo.cross(radial).normalized() * sentido
	r["mao"] = piv + radial * raio
	r["dir"] = (radial + tang * 0.15).normalized()
	r["fio"] = tang


func _rastro_do_golpe(g: Dictionary) -> void:
	var quer: bool = g["rapido"] and punho != null and not pulso_reto()
	if quer and not is_instance_valid(_rastro):
		_rastro = RastroArma.new()
		_rastro.fonte = punho
		_rastro.ponta = comprimento
		_rastro.base = comprimento * 0.4
		_rastro.cor = cor_rastro
		_rastro.pedacos = 8 if golpe_na_camada or golpe_na_coreo else 1
		var mundo := dono.get_parent() if dono != null else modelo
		mundo.add_child(_rastro)
	if is_instance_valid(_rastro):
		_rastro.gravando = quer
		if not quer:
			_rastro = null


# ------------------------------------------------------------- ossos e IK

func _pos(nome: String) -> Vector3:
	return _a * _sk.get_bone_global_pose(_o[nome]).origin * _k


func _base(nome: String) -> Basis:
	return _a * _sk.get_bone_global_pose(_o[nome]).basis.orthonormalized()


## Onde o osso `nome` está no mundo.
func no_mundo(nome: String) -> Vector3:
	return modelo.global_position + modelo.global_basis.orthonormalized() * _pos(nome)


## Põe o osso com a rotação global `bm` (espaço do modelo); `pos` (opcional) só para o quadril.
func _por_base(nome: String, bm: Basis, pos = null) -> void:
	var i: int = _o[nome]
	var gs := _a_inv * bm
	var pai := _sk.get_bone_parent(i)
	var local := gs
	if pai >= 0:
		local = _sk.get_bone_global_pose(pai).basis.orthonormalized().inverse() * gs
	_sk.set_bone_pose_rotation(i, local.get_rotation_quaternion())
	if pos != null:
		var ps: Vector3 = _a_inv * (pos as Vector3) / _k
		if pai >= 0:
			ps = _sk.get_bone_global_pose(pai).affine_inverse() * ps
		_sk.set_bone_pose_position(i, ps)


static func _quadro(d: Vector3, r: Vector3) -> Basis:
	var y := d.normalized()
	var z := r - y * r.dot(y)
	if z.length() < 0.0001:
		z = Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)
		z = z - y * z.dot(y)
	z = z.normalized()
	var x := y.cross(z)
	return Basis(x, y, z)


## Aponta o osso `nome` (cujo filho é `filho`) na direção `d`, com o lado `ref` (cotovelo/joelho) sem torcer.
func _apontar(nome: String, filho: String, d: Vector3, ref: Vector3, ref0: Vector3) -> void:
	var d0 := _p(filho) - _p(nome)
	var nova := _quadro(d, ref) * _quadro(d0, ref0).inverse() * _b(nome)
	_por_base(nome, nova)


static func _ik(raiz: Vector3, alvo: Vector3, l1: float, l2: float, polo: Vector3) -> Vector3:
	var para := alvo - raiz
	var d := clampf(para.length(), 0.05, l1 + l2 - 0.002)
	var dir := para.normalized() if para.length() > 0.0001 else Vector3.DOWN
	var a := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var lado := polo - dir * polo.dot(dir)
	if lado.length() < 0.0001:
		lado = Vector3(0, 0, 1) - dir * dir.z
	return raiz + dir * a + lado.normalized() * h


## Eixo em que o joelho ou o cotovelo dobra, o mesmo para os dois ossos do membro. A direção do cotovelo sozinha não diz a
## torção: quando o osso passava por ela, o lado trocava de sinal e o braço virava 180 graus num quadro só (correndo com
## arma, duas vezes por passada).
static func _dobradica(para: Vector3, polo: Vector3) -> Vector3:
	var eixo := para.cross(polo)
	return eixo if eixo.length() > 0.0001 else para.cross(Vector3(0, 0, 1))


func _perna(lado: String, tornozelo: Vector3, joelho_dir: Vector3, pe: Basis) -> void:
	var quadril := _pos(lado + "UpLeg")
	var j := _ik(quadril, tornozelo, _len[lado + "Coxa"], _len[lado + "Canela"], joelho_dir)
	var fim := quadril + (tornozelo - quadril).normalized() * minf(quadril.distance_to(tornozelo), _len[lado + "Coxa"] + _len[lado + "Canela"])
	var eixo := _dobradica(tornozelo - quadril, joelho_dir)
	_apontar(lado + "UpLeg", lado + "Leg", j - quadril, eixo.cross(j - quadril), Vector3(0, 0, 1))
	_apontar(lado + "Leg", lado + "Foot", fim - j, eixo.cross(fim - j), Vector3(0, 0, 1))
	_por_base(lado + "Foot", pe)
	_por_base(lado + "ToeBase", pe * _b(lado + "Foot").inverse() * _b(lado + "ToeBase"))


func _braco(lado: String, pulso: Vector3, cotovelo_dir: Vector3, mao, limite: float = PI) -> void:
	var ombro := _pos(lado + "Arm")
	var c := _ik(ombro, pulso, _len[lado + "Braco"], _len[lado + "Antebraco"], cotovelo_dir)
	var fim := ombro + (pulso - ombro).normalized() * minf(ombro.distance_to(pulso), _len[lado + "Braco"] + _len[lado + "Antebraco"])
	var ref0 := Vector3(0, 0, -1)
	var eixo := _dobradica(pulso - ombro, cotovelo_dir)
	_apontar(lado + "Arm", lado + "ForeArm", c - ombro, eixo.cross(c - ombro), ref0)
	_apontar(lado + "ForeArm", lado + "Hand", fim - c, eixo.cross(fim - c), ref0)
	if mao != null:
		_por_base(lado + "Hand", _pulso_natural(lado, mao, limite))
	else:
		# punho reto: a mão segue o antebraço como no descanso
		_por_base(lado + "Hand", _base(lado + "ForeArm") * _b(lado + "ForeArm").inverse() * _b(lado + "Hand"))


## A mão pedida pela arma, mas com o pulso de gente: a torção em volta do antebraço passa para o antebraço
## (até TORCAO_MAX) e a dobra do pulso fica em até `limite` radianos. Sem isso a mão virava de lado no pulso
## para a arma apontar onde o golpe pede (mão "torta" e a munhequeira amassada).
func _pulso_natural(lado: String, mao: Basis, limite: float) -> Basis:
	if limite >= PI or not _pulso_gente:
		return mao
	var neutro := _base(lado + "ForeArm") * _b(lado + "ForeArm").inverse() * _b(lado + "Hand")
	var rel := (neutro.inverse() * mao.orthonormalized()).get_rotation_quaternion()
	if rel.w < 0.0:
		rel = -rel
	# rel = dobra * torção (torção em volta do eixo do osso da mão, +Y)
	var torcao := Quaternion(0.0, rel.y, 0.0, rel.w)
	if torcao.length() < 0.0001:
		torcao = Quaternion.IDENTITY
	torcao = torcao.normalized()
	var giro := clampf(2.0 * atan2(torcao.y, torcao.w), -TORCAO_MAX, TORCAO_MAX)
	var eixo := (neutro * Vector3.UP).normalized()
	var giro_b := Basis(eixo, giro)
	_por_base(lado + "ForeArm", giro_b * _base(lado + "ForeArm"))
	var neutro2 := giro_b * neutro
	var resto := (neutro2.inverse() * mao.orthonormalized()).get_rotation_quaternion()
	if resto.w < 0.0:
		resto = -resto
	var a := resto.get_angle()
	if a > limite:
		resto = Quaternion.IDENTITY.slerp(resto, limite / a)
	return neutro2 * Basis(resto)


## Gira a arma em volta do próprio cabo (sem mudar para onde ela aponta) até a mão ficar o mais perto possível
## da mão reta no antebraço. Só nas mãos com dedos: com o punho na palma, o lado do fio pedido pelos golpes
## às vezes obrigava o pulso a virar mais de 90°. `quanto` (0..1) é quanto desse giro vale (menos no golpe).
func _menos_torcido(lado: String, mao: Basis, quanto: float) -> Basis:
	var na_mao := punho if lado == "Right" else punho_esq
	if not _pulso_gente or na_mao == null or quanto <= 0.0:
		return mao
	var neutro := _base(lado + "ForeArm") * _b(lado + "ForeArm").inverse() * _b(lado + "Hand")
	var c := (mao * na_mao.transform.basis.orthonormalized().y).normalized()
	# conta exata: de 10 em 10 graus, a mão parada tremia de um degrau para o outro
	var q := (mao * neutro.inverse()).get_rotation_quaternion()
	var melhor := -wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(c), q.w), -PI, PI)
	return Basis(c, melhor * quanto) * mao
