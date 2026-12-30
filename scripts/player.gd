## Jogador: anda, ataca/coleta, constrói, usa a habilidade do ofício e o equipamento da forja.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const SaltCircle = preload("res://scripts/salt_circle.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const ArmasElementais = preload("res://scripts/armas_elementais.gd")
const Combate = preload("res://scripts/combate.gd")
const Combos = preload("res://scripts/combos.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes.gd")
const VfxHabilidades = preload("res://scripts/vfx_habilidades.gd")
const SonsGolpes = preload("res://scripts/sons_golpes.gd")
const MiraDisparo = preload("res://scripts/mira_disparo.gd")
const Detalhe = preload("res://scripts/detalhe_hud.gd")
const Progressao = preload("res://scripts/progressao.gd")
const Costas = preload("res://scripts/costas.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Escudo = preload("res://scripts/escudo.gd")
const Visuais = preload("res://scripts/visuais.gd")
const Baluarte = preload("res://scripts/baluarte.gd")
const Bardo = preload("res://scripts/bardo.gd")
const Tiro = preload("res://scripts/tiro.gd")
const Mago = preload("res://scripts/mago.gd")
const Elementos = preload("res://scripts/elementos.gd")
const EstadosElementais = preload("res://scripts/estados_elementais.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const ALTURA := 1.85
const PaisagemSonora = preload("res://scripts/paisagem_sonora.gd")

const SPEED := 5.0
const GRAVITY := 22.0
const RESPAWN_TIME := 8.0
## No coop quem cai espera mais para voltar no Sino, mas um aliado pode levantá-lo antes:
## segurando F perto do caído por REVIVER_TEMPO segundos, ele levanta ali mesmo com metade da vida.
const RESPAWN_COOP := 15.0
const REVIVER_TEMPO := 2.0
const REVIVER_RAIO := 2.4
const REVIVER_VIDA := 0.5
const REERGUE_DIST := 0.72
const SHOCK_RADIUS := 4.5
const SHOCK_DAMAGE := 30.0
const SHOCK_STUN := 2.0
const SLING_RANGE := 15.0
const SLING_DAMAGE := 25.0
## Leques da funda (E) e da Chuva de Pedras (R): cosseno do meio ângulo, e quantos a chuva acerta.
const SLING_COS := 0.6
const CHUVA_COS := 0.3
const CHUVA_ALVOS := 5
const COR_FUNDA := Color(0.82, 0.86, 0.72)
const MARK_TIME := 5.0
const SALT_RADIUS := 4.0
const SALT_TIME := 6.0
const MIST_TIME := 3.0
const BELL_RADIUS := 9.0
const BELL_BUFF := 1.4
const BELL_TIME := 8.0
## Bardo: a Canção de Vaurel segue o bardo e embala quem está em volta.
const CANCAO_RAIO := 9.0
const CANCAO_TEMPO := 10.0
const CANCAO_VEL := 1.15
const CANCAO_DEFESA := 0.15
const CANCAO_CURA := 3.0
## Bardo: quem anda perto bate mais forte (passiva).
const TOADA_RAIO := 9.0
const TOADA_DANO := 1.1
## Caçador: laços armados ao mesmo tempo.
const LACOS_MAX := 3
## Árvore: escudo dado a aliados (Escudo do Grupo, Pele de Sal), Segundo Fôlego e Fúria de Vaurel.
const ESCUDO_ALIADO := 0.2
const FOLEGO_LIMITE := 0.3
const FOLEGO_RECARGA := 90.0
const ABATES_MAX := 5
const ABATES_TEMPO := 8.0
const POUSO_TEMPO := 4.0
## Esquiva: rolamento curto em que o jogador não leva dano.
## Altura da sela do Brasalisco (metros) e onde fica o quadril do personagem sentado nela.
const SELA_ALTURA := 0.86
## Estamina (pedido de 10/12): segurar o Rolar (Shift) depois do rolamento corre; encostar numa rocha ou numa
## encosta íngreme e andar contra ela escala. Escalar gasta o dobro de correr. Sem estamina, não corre e, na
## parede, fica pendurado até recuperar o fôlego.
const ESTAMINA_MAX := 100.0
const CORRIDA_GASTO := 16.0
const ESCALADA_GASTO := CORRIDA_GASTO * 2.0
const ESTAMINA_VOLTA := 24.0
## Segundos sem gastar antes de a estamina começar a voltar.
const ESTAMINA_PAUSA := 0.8
const CORRIDA_VEL := 1.4
const ESCALADA_SUBIDA := 2.6
## Pausa (s) antes de recuperar o fôlego pendurado na parede.
const ESTAMINA_PAUSA_PAREDE := 0.25
## Tempo (s) empurrando sem sair do lugar até começar a escalar: numa parede e num canto do terreno com pedras.
const EMPACOU := 0.08
const EMPACOU_CANTO := 0.25
## De quanto para fora e para o lado (m) procura a face livre da parede, do mais perto ao mais longe.
const ESCALA_FORA := [0.12, 0.35, 0.7, 1.1, 1.6, 2.2, 3.0, 4.0, 5.5]
const ESCALA_LADOS := [0.0, 1.0, -1.0, 2.0, -2.0]
## No pé da parede, quanto acima do chão (m) procura lugar para o corpo.
const ESCALA_PE := [0.15, 0.3, 0.45]
## Quanto a parede pode virar em relação a para onde o jogador empurra.
const ESCALA_ABRE := deg_to_rad(50.0)
## Terreno que sobe menos que isto (m) logo à frente é só um degrau: passa por cima com este impulso (m/s).
const DEGRAU := 0.7
const DEGRAU_SUBIDA := 2.6
var estamina := ESTAMINA_MAX
var correndo := false
var escalando := false
## Escalando, mas parado na parede (sem direção ou recuperando o fôlego).
var pendurado := false
var _escala_n := Vector3.BACK
var _escala_de := 0.0
var _escala_ult := Vector3.ZERO
var _escala_sem := 0.0  # há quanto tempo não acha lugar na parede
var _escala_forma: CapsuleShape3D = null
var _saiu_por := ""  # "topo" ou "queda"
var _empacado := 0.0
var _no_degrau := false
var _estamina_pausa := 0.0
## Depois de esgotar, só volta a correr com 25% de estamina.
var _esgotado := false
const ROLL_TIME := 0.4
## Salto do Andarilho: 7 m para a frente num arco (antes era um teletransporte).
const SALTO_DUR := 0.6
const SALTO_ALTURA := 1.4
var _salto_t := 0.0
var _salto_de := Vector3.ZERO
var _salto_para := Vector3.ZERO
## Movimentos com clipe próprio, contados para o coop ("salto:<n>", "topo:<n>", "queda:<n>").
var _mov_nome := ""
var _mov_n := 0
var _rede_acao := ""
var _rede_mov := ""
const ROLL_CD := 0.9
## Vezes SPEED: 9 m/s. Com a freada no fim, o rolamento anda uns 4 m (andava 8,6: o usuário achou longe
## demais em 22/12) e acaba junto com a animação (Corpo.CLIPE_ROLA_DUR). Medir: tests/pes_calcamento.tscn.
const ROLL_SPEED := 1.8
## Com a mochila no peso máximo, o rolamento vai esta fração menos longe.
const PESO_ROLA_DIST := 0.15
## Golpe carregado: segure o ataque; ao soltar depois de CARGA_MIN segundos sai um golpe largo e forte.
const CARGA_MIN := 0.75
const CARGA_DANO := Combos.CARGA_DANO
const CARGA_ALCANCE := Combos.CARGA_ALCANCE
## Toque dado um pouco antes de o golpe poder sair fica guardado por este tempo (s).
const COMBO_BUFFER := 0.28
## No controle só há um botão de ataque: segurar por este tempo passa do combo para o ataque pesado.
const A_VIRA_PESADO := 0.26
## Recarga do ataque pesado (s): depois de um toque, e depois de um golpe carregado até o fim.
const PESADO_RECARGA := 3.0
const CARREGADO_RECARGA := 6.0
## Montado no Brasalisco, o jogador corre mais rápido (ver montarias.gd).
const VEL_MONTADO := 1.5
## Retorno de emergência (tecla Y): fica parado RETORNO_CANAL s e aparece na vila. Recarga longa.
const RETORNO_CANAL := 3.0
const RETORNO_RECARGA := 300.0

var main
var oficio := "fundidor":
	set(v):
		if v == oficio:
			return
		oficio = v
		baluarte.parar()
		bardo.parar()
		mago.parar()
		# cada ofício tem o seu personagem do Tripo
		if is_node_ready():
			_montar_modelo()
## Personagem criado na tela de criação (código de visual_jogador.gd: "sexo;cabelo;cor;pele"). Vazio = o
## modelo do ofício. Vai pela rede para os outros verem o mesmo corpo e cabelo.
var personagem := "":
	set(v):
		if v == personagem:
			return
		personagem = v
		if is_node_ready():
			_montar_modelo()
var weapon_id := "maos"
## Arma do cinto ("" = nenhuma): o Tab troca com a da mão. Cada uma guarda a própria recarga e a própria fúria.
var arma_b := ""
var arma_b_cd := 0.0
var furia_b := 0
var suprema_b_cd := 0.0
var armor_id := "nenhuma"
var max_health := 100.0
var health := 100.0
var defense := 0.0
var gather := 2
var hit_radius := 0.5
var dead := false
var respawn_left := 0.0
## Levantar aliado: quem está sendo levantado e há quanto tempo o E está seguro.
var reviver_alvo = null
var reviver_t := 0.0
## Quantas vezes este jogador foi levantado (vai na fotografia: o convidado levanta onde caiu, sem voltar ao Sino).
var revivido_n := 0
## O que este jogador fez nesta temporada (o anfitrião anota; ver diario.gd).
var diario := {"dano": 0, "abates": 0, "coleta": 0, "obras": 0, "salvos": 0, "quedas": 0}
var spawn_point := Vector3(0, 1, 6)
## Retorno de emergência: segundos que faltam para chegar (0 = parado) e para poder usar de novo.
var retorno_left := 0.0
var retorno_cd := 0.0
var _retorno_vida := 0.0
var _retorno_pos := Vector3.ZERO
var _retorno_fx: Node3D
var facing := Vector3(0, 0, -1)
var attack_cd := 0.0
var skill_cd := 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var sash: MeshInstance3D
var weapon: Node3D
## Baluarte: o escudo no corpo (null nas outras classes) e as regras da classe (baluarte.gd).
var escudo_no: Node3D
var baluarte := Baluarte.new(self)
## Bardo: os acordes da harpa e as Harmonias que este jogador recebeu (bardo.gd).
var bardo := Bardo.new(self)
## Mago: a Roda dos Elementos e os poderes (mago.gd).
var mago := Mago.new(self)
var armor_parts: Array = []
## Golpes que acertaram (o Badalo do Arauto badala a cada 5).
var hit_count := 0
## Bastão do Andarilho: quanto ainda dura a pressa de quem acabou de acertar.
var estrada_left := 0.0
var base_color := Color(0.22, 0.45, 0.72)
var walk_time := 0.0
var modelo: Node3D
## Corpo feito por código (passada, golpes por arma, duas mãos, cambalhota); null no boneco da Kenney.
var corpo = null
## Cambalhota: quanto falta (o corpo vira para a frente em volta do quadril).
var _rola_t := 0.0
## Quanto dura a cambalhota de agora e quanto da velocidade normal ela tem (o peso da mochila muda as duas).
var _rola_dur := ROLL_TIME
var _rola_vel := 1.0
## Último golpe/cambalhota de outro jogador que chegou pela rede (para não repetir).
var _rede_golpe := ""
var _rede_rola := ""
var _rola_n := 0
var acao_left := 0.0
var speed_mult := 1.0
var buff_left := 0.0
## Embalado pela canção de um bardo (corre mais, apanha menos, se cura).
var cancao_left := 0.0
## Bardo cantando: quanto falta da canção.
var cantando_left := 0.0
var _cancao_tick := 0.0
var mist_left := 0.0
var confused_left := 0.0
var slow_left := 0.0
## A Irmã Calada pôs o dedo nos lábios: enquanto dura, nenhuma habilidade sai (ordem.gd). Só na máquina de quem joga.
var calado_left := 0.0
## Empurrão de fora, em m/s (a maré e o redemoinho dos colossos elementais; cada máquina cuida do próprio jogador).
var empurrao := Vector3.ZERO
## Males dos ataques elementais dos colossos: elemento → segundos que faltam (estados_elementais.gd). O anfitrião conta.
var males := {}
var queima := 0.0    # vida por segundo do fogo
var queima_t := 0.0
var _empurrado := Vector2.ZERO  # o que entrou na velocidade do passo anterior
## Armadura de Eco: espera até poder deixar tonto de novo.
var eco_cd := 0.0
var dash_cd := 0.0
var dash_left := 0.0
var dash_dir := Vector3.FORWARD
## Velocidade do avanço em m/s (0 = a do rolamento).
var dash_vel := 0.0
## Tempo restante sem levar dano (rolamento).
var esquiva_left := 0.0
var _tela_aberta := false  # havia uma tela aberta (menu, inventário, foto, doma) no último passo de física
var _aviso_esquiva := 0.0
## Mira: o mouse mexeu há pouco (golpe vai para o cursor); senão a mira ajuda a achar o inimigo da frente.
var _mouse_t := -99.0
var _mouse_ult := Vector2.ZERO
var _clique_t := -99.0  # o último clique, para as armas de tiro
## Mira das habilidades de disparo: segurar a tecla mira, soltar dispara. `mira_acao` = tecla segurada ("" = não mira).
var mira_acao := ""
var _mira_no: MiraDisparo
## O último aparelho mexido foi o mouse (a mira segue o cursor) e não o controle.
var _mira_mouse := false
var _mira_aviso := false
## Depois de disparar, o corpo fica virado para o disparo por este tempo (s), mesmo andando para outro lado.
var _trava_t := 0.0
## Golpe já começou (braço subindo) e o dano sai daqui a pouco.
var _golpe_pendente := false
## Aceleração do andar (m/s²) e velocidade de giro do corpo (rad/s).
const ACEL := 55.0
const FREIO := 70.0
const GIRO_VEL := 16.0
## No golpe e no rolamento o corpo vira quase na hora (meia volta em 0,08 s), sem pular de um quadro para o outro.
const GIRO_GOLPE := 40.0
## Dano do golpe comum nos alvos além do primeiro.
const DANO_EXTRA := 0.65
## Arma de tiro (arco, cajado): até onde ela também colhe árvore e pedra, em metros.
const TIRO_COLHE := 2.4
## Quanto tempo o ataque pesado está sendo segurado (-1 = não está preparando).
var carga := -1.0
## Toques guardados (s que ainda valem), há quanto tempo o botão do combo está apertado e o "solte primeiro".
var _quer_combo := 0.0
var _quer_pesado := 0.0
var _a_t := 0.0
var _espera_soltar := false
## Habilidade pedida no meio de um golpe: sai quando ele acertar, se for logo. O convidado manda a dele um pouco antes,
## para o efeito do anfitrião chegar junto com o gesto.
const HAB_BUFFER := 0.45
const HAB_ADIANTA_REDE := 0.06
var _quer_hab := ""
var _quer_hab_t := 0.0
## Bardo: a habilidade apertada enquanto um C ainda espera a recarga. Sai logo depois dele, na ordem em que foi tocada.
var _depois_hab := ""
## Número do golpe em andamento: rolar soma um e o dano que estava para sair não sai mais.
var _golpe_id := 0
## Troca de arma: o gesto dura TROCA_DUR e a arma muda no meio dele, com a mão nas costas.
const TROCA_DUR := 0.42
const TROCA_MEIO := 0.2
var _troca_t := -1.0
var _quer_troca := 0.0
## Convidado: por este tempo a arma que ele acabou de trocar vale mais que a foto do anfitrião, que ainda é de antes.
var troca_rede := 0.0
var _nas_costas: Node3D = null
## Banquete da Fogueira da Vila (ver pesca.gd): receita e segundos restantes.
var refeicao := ""
var refeicao_left := 0.0
## Traje de clima vestido ("" = nenhum) e os que já foram forjados (dá para trocar no Ivo).
var traje := ""
## o que está vestido no corpo agora (armor_id ou o traje) e quando conferir de novo
var _veste := ""
var _veste_t := 0.0
var trajes: Array = []
## Nível do ofício e nós aprendidos na árvore de habilidades (ver progressao.gd). Vêm da conta de quem joga:
## no convidado, da própria conta; no anfitrião, o convidado manda.
var nivel := 1
var arvore: Array = []
## Segunda habilidade do ofício (R), liberada no 3º nó do galho do Ofício.
var skill2_cd := 0.0
## No convidado, quanto tempo a fotografia do anfitrião ainda pode trazer a E pronta, de antes de ele saber que ela saiu.
var skill_rede := 0.0
var arma_rede := 0.0  # o mesmo para a Especial e a Suprema da arma
var skill2_rede := 0.0  # e para a R
## Quanto falta para o ataque pesado poder sair de novo. É do braço, não da arma: trocar com o Tab não zera.
var pesado_cd := 0.0
## Efeitos dos nós 6 a 10 da árvore, em segundos que faltam (quem conta é o anfitrião ou o jogo solo).
var revide_left := 0.0
var folego_cd := 0.0
var abates_seguidos := 0
var abates_left := 0.0
var pele_left := 0.0
var pouso_left := 0.0
var escudo_left := 0.0
var refrao_guerra_left := 0.0
var hino_left := 0.0
var cancao_cura := CANCAO_CURA
## Áreas de cura em que está (Círculo de Sal, fonte, Companheiro): id -> [segundos, vida por segundo].
var areas := {}
## Vida por segundo que o Sino-Brasa devolve de dia a quem está perto.
const SINO_CURA := 8.0
## Dia em que o Milagre da Maré já salvou a Curandeira.
var milagre_dia := -1
var _talentos := {}
var _talentos_de := 0
## Frasco de Brasa: cargas de cura rápida. Enche de novo perto do Sino-Brasa; cada nível do Sino dá +1 carga.
var frasco := 3
var frasco_cd := 0.0
## Em cima da montaria (o anfitrião decide; no convidado chega pela rede).
var montado := false
## Outro jogador a bordo de uma barca (travessia.gd): qual ("" = em terra) e onde, no espaço dela.
var bordo := ""
var bordo_pos := Vector3.ZERO
## Dia em que a Voz do Poço abençoou (vale até o amanhecer seguinte).
var blessing_day := -1
## Coop: personagem de outro jogador (no anfitrião, um convidado; no convidado, os demais).
## Ele não lê o teclado: a posição chega pela rede.
var remoto := false
var peer_id := 1
## Nome no coop.
var nome_lobby := "Viajante"
## Título da conta (conquistas), mostrado no lobby e em cima do personagem.
var titulo := ""
## Cosméticos da conta (Game.CAPAS; Game.PINTURAS ou Visuais.ARMAS; Visuais.CONJUNTOS): só enfeite.
var capa := ""
var pintura := ""
var conjunto := ""
var capa_parts: Array = []
## Armas lendárias: recarga da Especial (1), golpes juntados para a Suprema (2) e a recarga dela, que corre junto.
var arma_cd := 0.0
var furia := 0
var suprema_cd := 0.0
## Golpes da Maça da Fonte Morna (a cada 4 brota uma fonte) e a fonte dela que ainda está viva.
var golpes_fonte := 0
var minha_fonte: Node3D = null
## Proteção (Casco Partilhado, Nascente): leva `protecao` a menos de dano enquanto durar.
var protecao := 0.0
var protecao_left := 0.0
var pronto_lobby := false
## Mascote de colosso que acompanha este jogador ("" se nenhum).
var mascote := ""
## Quanto ele já cresceu com as essências (mascotes.fase).
var mascote_fase := 0
var alvo_pos := Vector3.ZERO
var anim_rede := "idle"
var pele := "adventurer"
var cor := ""
var nome_placa: Label3D


## Encostado numa rocha ou numa encosta íngreme demais para andar (corpo com meta "escalavel") e andando contra
## ela: sobe rente à face de fora, gastando estamina. Sem direção, ou sem fôlego, fica pendurado e recupera a
## estamina (assim nenhum paredão é alto demais); andar para longe ou rolar solta. Devolve true quando este
## passo já moveu o jogador (sem move_and_slide).
func _escalar(dir: Vector3, delta: float) -> bool:
	var antes := escalando
	escalando = false
	pendurado = false
	_saiu_por = ""
	if montado or dash_left > 0.0 or main == null:
		return false
	if _trava_t > 0.0 or mira_acao != "" or carga > 0.25:
		if antes:
			_saiu_por = "queda"  # mirar, disparar ou carregar o golpe solta da parede
		return false
	var anda := dir.length() > 0.01
	if not antes:
		var n := _empacou(dir, delta) if anda and not _esgotado and estamina > 0.0 else Vector3.ZERO
		if n == Vector3.ZERO:
			return false
		_escala_n = n
		_escala_de = global_position.y
		_escala_sem = 0.0
		_empacado = 0.0
	var nh := Vector3(_escala_n.x, 0, _escala_n.z).normalized()
	var contra := -dir.dot(nh)
	if anda and contra < -0.3:
		_saiu_por = "queda"
		return false
	pendurado = not anda or _esgotado
	var cima := (Vector3.UP - _escala_n * _escala_n.y).normalized()
	var passo := Vector3.ZERO
	if not pendurado:
		var lado := dir + nh * contra
		passo = (Vector3.UP * cima.y * clampf(contra * 1.4, 0.0, 1.0) + lado * 0.6) * ESCALADA_SUBIDA * delta
		estamina = maxf(0.0, estamina - ESCALADA_GASTO * (1.0 - talento("estamina")) * delta)
		_estamina_pausa = ESTAMINA_PAUSA_PAREDE
	var face := _face(global_position + passo, nh)
	if face.is_empty():
		# sem espaço em volta (ou uma cerca em cima): espera um pouco e solta
		_escala_sem += delta
		if _escala_sem > 0.6:
			_saiu_por = "queda"
			return false
		escalando = true
		velocity = Vector3.ZERO
		return true
	_escala_sem = 0.0
	if passo.y > 0.0 and (face["n"] as Vector3).y > cos(floor_max_angle) and _segue_acima(nh):
		face = {"p": global_position + passo, "n": _escala_n}  # só uma saliência: continua sem parar em cima dela
	if face["n"] == Vector3.ZERO or (face["n"] as Vector3).y > cos(floor_max_angle) + 0.06:
		# acabou a parede: dali dá para andar
		if not antes:
			_no_degrau = true  # mal passa do pé (meio-fio, laje baixa): um passo mais alto, sem escalar
		elif passo.y > 0.0 or face["n"] != Vector3.ZERO:
			_saiu_por = "topo"
			velocity = -nh * SPEED * 0.5 + Vector3.UP * 0.5
		return false
	var novo: Vector3 = face["p"]
	var fora := novo - (global_position + passo)
	if fora.length() > ESCALADA_SUBIDA * delta * 1.5:
		# rocha saindo da parede: primeiro contorna, depois sobe
		novo = global_position + fora.limit_length(ESCALADA_SUBIDA * 1.3 * delta)
	velocity = (novo - global_position) / delta
	global_position = novo
	escalando = true
	facing = -nh
	# a direção da parede acompanha a pedra, mas sem passar muito de onde o jogador empurra
	var n: Vector3 = _escala_n.lerp(face["n"], 1.0 - exp(-delta * 9.0)).normalized()
	if anda:
		var h := Vector3(n.x, 0, n.z).normalized()
		var ang := (-dir).signed_angle_to(h, Vector3.UP)
		if absf(ang) > ESCALA_ABRE:
			n = n.rotated(Vector3.UP, signf(ang) * ESCALA_ABRE - ang)
	_escala_n = n
	return true


## O jogador está empurrando algo que não dá para subir andando? Devolve a normal da parede (ZERO = não).
func _empacou(dir: Vector3, delta: float) -> Vector3:
	var limite := cos(floor_max_angle)
	var melhor := Vector3.ZERO
	var melhor_p := 0.3
	var so_chao := true
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		for k in c.get_collision_count():
			var o = c.get_collider(k)
			var n := c.get_normal(k)
			var p := -dir.dot(Vector3(n.x, 0, n.z).normalized())
			if n.y >= limite or n.y < -0.5 or p <= 0.3:
				continue
			if not _da_para_escalar(o):
				return Vector3.ZERO  # cerca, muro, portão: não passa por cima
			so_chao = so_chao and o.name == "Chao"
			if o.has_meta("escalavel") and p > melhor_p:
				melhor = n
				melhor_p = p
	var andou := (global_position - _escala_ult).dot(dir.normalized())
	_escala_ult = global_position
	if andou > SPEED * delta * 0.35:
		_empacado = 0.0
		return Vector3.ZERO
	_empacado += delta
	var sobe: float = main.altura(global_position + dir.normalized() * 1.6) - global_position.y
	if melhor != Vector3.ZERO:
		if so_chao and sobe < DEGRAU:
			_no_degrau = true  # só um degrau do terreno: passa por cima
			return Vector3.ZERO
		return melhor if _empacado > EMPACOU else Vector3.ZERO
	# preso num canto entre o chão e as pedras, com a encosta subindo logo à frente
	return -dir.normalized() if _empacado > EMPACOU_CANTO and sobe > DEGRAU and is_on_floor() else Vector3.ZERO


## A parede continua logo acima, sem um patamar em que valha a pena ficar de pé?
func _segue_acima(nh: Vector3) -> bool:
	var p := global_position + Vector3.UP * 0.6
	var f := _face(p, nh)
	return not f.is_empty() and f["n"] != Vector3.ZERO and (f["n"] as Vector3).y < cos(floor_max_angle) \
		and absf(((f["p"] as Vector3) - p).dot(nh)) < 0.5


func _da_para_escalar(o: Object) -> bool:
	return o != null and (o.has_meta("escalavel") or (o is Node and (o.name == "Cenario" or o.is_in_group("recursos"))))


## Onde o corpo encosta na face de fora da parede, vindo de fora para dentro na altura de `p`: {"p", "n"}.
## "n" ZERO = não há mais parede ali. Vazio = não cabe em lugar nenhum. Vir de fora é o que faz contornar as
## rochas salientes em vez de parar embaixo delas.
func _face(p: Vector3, nh: Vector3) -> Dictionary:
	var esp := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = _capsula_escala()
	q.collision_mask = collision_mask & ~32  # os Enfumados não atrapalham
	q.exclude = [get_rid()]
	var lado := nh.cross(Vector3.UP)
	var no_pe: bool = p.y < main.altura(p) + 0.5
	for s in ESCALA_LADOS:
		for fora in ESCALA_FORA:
			var de: Vector3 = p + nh * fora + lado * s
			if (fora > 0.6 or s != 0.0) and (main.relevo.no_mar(de) or de.y < main.altura(de)):
				continue
			if fora > 0.6 and _terra_no_meio(p, de):
				break  # o chão sobe atrás dele (o fundo de uma vala): por ali só atravessando a terra
			q.transform = Transform3D(Basis.IDENTITY, de + Vector3(0, 0.87, 0))
			if not esp.intersect_shape(q, 1).is_empty():
				if not no_pe or s != 0.0 or fora > 0.6:
					continue
				# no pé da parede quem não deixa caber é o chão em volta: um pouco mais alto cabe
				var sobe := 0.0
				for alto in ESCALA_PE:
					q.transform.origin.y = de.y + 0.87 + alto
					if esp.intersect_shape(q, 1).is_empty():
						sobe = alto
						break
				if sobe == 0.0:
					continue
				de.y += sobe
			var vai: Vector3 = -nh * (fora + 0.6)
			q.motion = vai
			var f := esp.cast_motion(q)
			q.motion = Vector3.ZERO
			if f[1] >= 1.0:
				return {"p": de, "n": Vector3.ZERO}
			q.transform.origin += vai * f[1]
			q.margin = 0.03
			var toque := esp.get_rest_info(q)
			q.margin = 0.0
			if toque.is_empty():
				return {"p": de + vai * f[0], "n": _escala_n}
			if not _da_para_escalar(instance_from_id(toque["collider_id"])):
				return {}
			var n: Vector3 = toque["normal"]
			if n.dot(nh) < 0.05:
				n = _escala_n
			return {"p": de + vai * f[0], "n": n}
	return {}


## Há terra acima dos pés no caminho reto de `a` até `b`?
func _terra_no_meio(a: Vector3, b: Vector3) -> bool:
	var n := ceili(a.distance_to(b) / 0.5)
	for k in range(1, n):
		var q := a.lerp(b, float(k) / n)
		if q.y < main.altura(q) - 0.1:
			return true
	return false


## Um tantinho menor que a do corpo, para não prender na própria parede.
func _capsula_escala() -> CapsuleShape3D:
	if _escala_forma == null:
		_escala_forma = CapsuleShape3D.new()
		_escala_forma.radius = 0.38
		_escala_forma.height = 1.66
	return _escala_forma


## Parou de escalar: chegou no alto (o corpo termina de subir) ou soltou no meio (a queda é do queda_corpo.gd).
func _sair_da_escalada() -> void:
	if _saiu_por == "topo" and global_position.y - _escala_de > 0.9 and _escala_n.y < 0.55:
		_mov("topo")


func _tempo_estamina(delta: float) -> void:
	if correndo and Vector2(velocity.x, velocity.z).length() > 1.0:
		estamina = maxf(0.0, estamina - CORRIDA_GASTO * (1.0 - talento("estamina")) * delta)
		_estamina_pausa = ESTAMINA_PAUSA
	elif not escalando or pendurado:
		_estamina_pausa -= delta
		if _estamina_pausa <= 0.0:
			estamina = minf(ESTAMINA_MAX, estamina + ESTAMINA_VOLTA * (EstadosElementais.JOGADOR_ESTAMINA if males.has("agua") else 1.0) * delta)
	if estamina <= 0.0:
		_esgotado = true
	elif _esgotado and estamina >= ESTAMINA_MAX * 0.25:
		_esgotado = false


## A luz fraca que anda com o jogador: de noite ela cresce e deixa o chão em volta dele um pouco mais claro.
const LAMPADA_DIA := 0.8
const LAMPADA_NOITE := 2.0
const LAMPADA_CONVES := 3.4  # as tábuas da barca são escuras: a luz de terra não chegava a separar ninguém delas
var _lampada: OmniLight3D
## Luz de contorno (personagem_borda.gdshaderinc), nas marcas que Util.silhueta deixou no modelo.
const BORDA_DIA := 0.12
const BORDA_NOITE := 1.3
var _marcas: Array[ShaderMaterial] = []
var _borda := 0.0


## `noite` 0–1; `na_barca`, em pé no convés; `k`, quanto a lâmpada anda neste quadro até a força nova.
func clarear(noite: float, na_barca: bool, k: float) -> void:
	var quer := lerpf(LAMPADA_DIA, LAMPADA_CONVES if na_barca else LAMPADA_NOITE, noite)
	_lampada.light_energy = lerpf(_lampada.light_energy, quer, k)
	var b := lerpf(BORDA_DIA, BORDA_NOITE, noite)
	if not is_equal_approx(b, _borda):
		_borda = b
		_acender_borda()


func _acender_borda() -> void:
	for m in _marcas:
		m.set_shader_parameter("borda", _borda)


func _ready() -> void:
	add_to_group("players")
	if remoto:
		collision_layer = 0
	collision_mask = 1 | 16 | 32 | 64 | 256  # chão, construções, corrimão, Enfumados, cenário e pedras (pedras.gd)
	wall_min_slide_angle = deg_to_rad(4.0)  # de frente para um tronco, poste ou braseiro escorrega para o lado (de fábrica, 15°: parava)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))

	visual = Node3D.new()
	add_child(visual)
	_montar_modelo(false)

	_lampada = OmniLight3D.new()
	# alta e menos laranja: colada na cabeça, ela deixava a pele e a calça vermelhas
	_lampada.light_color = Color(1.0, 0.92, 0.8)
	_lampada.omni_range = 7.5
	_lampada.light_energy = LAMPADA_DIA
	_lampada.position = Vector3(0, 3.4, 0)
	add_child(_lampada)
	apply_loadout(true)


## Personagem do ofício (modelo do Tripo, "ofc_<ofício>"); sem o arquivo, o da Kenney com a pele escolhida.
## Na troca de ofício refaz o modelo e põe de volta lenço, arma, armadura, capa e tom.
func _montar_modelo(refazer: bool = true) -> void:
	var anim := "idle"
	if modelo != null:
		anim = anim_atual()
		visual.remove_child(modelo)
		modelo.queue_free()
	armor_parts = []
	capa_parts = []
	var arq := "ofc_" + String(Game.OFICIOS[oficio].get("modelo", oficio))
	var criado := VisualJogador.de_codigo(personagem) if personagem != "" else {}
	if VisualJogador.disponivel(criado):
		modelo = VisualJogador.montar(visual, criado, ALTURA, true)
		arq = VisualJogador.arquivo(criado)
	elif ResourceLoader.exists(Tripo.RAIZ + "tripo/" + arq + ".glb"):
		modelo = Tripo.personagem(visual, arq, ALTURA)
	else:
		modelo = Modelos.personagem(visual, "character-medium", "adventurer", ALTURA)
	modelo.set_meta("arquivo", arq)
	body_mesh = Modelos.malha(modelo)
	# lenço no pescoço com a cor do ofício (preso ao peito, acompanha a animação)
	sash = Util.mesh(Equipamento.anexo(modelo, "UpperChest"), Util.cyl(0.2, 0.25, 0.09, 10), Color(0.95, 0.85, 0.6), Vector3(0, 0.15, 0.02))
	# no personagem criado o lenço ficava como uma gola dura sobre os ombros: a classe aparece na arma e no HUD
	sash.visible = not modelo.has_meta("personagem")
	# a arma fica na mão direita
	weapon = Equipamento.punho(modelo)
	corpo = Corpo.montar(modelo, self, weapon)
	if refazer:
		(sash.material_override as StandardMaterial3D).albedo_color = Game.OFICIOS[oficio]["cor"]
		_build_weapon()
		_build_armor()
		capa_parts = Equipamento.capa(modelo, capa)
		if main != null:
			vestir(pele, cor)
	Modelos.tocar(modelo, anim, 0.0)
	_realcar_modelo.call_deferred()


## Barba e adornos com a malha cheia, para o modo foto, ou de volta com a leve da partida.
func adornos_de_perto(sim: bool) -> void:
	if modelo != null and modelo.has_meta("personagem"):
		VisualJogador.por_adornos(modelo, VisualJogador.de_codigo(personagem), not sim)


## Contorno escuro e silhueta clara quando algo fica entre a câmera e o jogador.
func _realcar_modelo() -> void:
	if modelo == null or not is_instance_valid(modelo):
		return
	var cor_x: Color = Game.OFICIOS[oficio]["cor"] if Game.OFICIOS.has(oficio) else Color(1, 0.6, 0.25)
	cor_x.a = 0.42
	# o rosto do personagem criado tem mais detalhe: contorno grosso aparece dentro dos olhos
	# sem contorno escuro (estilo pictórico); só a silhueta quando algo tampa o personagem
	_marcas = Util.silhueta(modelo, cor_x, [weapon, corpo.punho_esq if corpo != null else null])
	_acender_borda()


## O personagem é do Tripo (textura própria, sem troca de pele).
func modelo_tripo() -> bool:
	return modelo != null and modelo.get_node_or_null("Root/Skeleton3D") == null


## Recalcula vida, dano e visual a partir do ofício, arma e armadura.
func apply_loadout(full_heal: bool = false) -> void:
	var ratio := 1.0 if full_heal or max_health <= 0.0 else health / max_health
	var armor: Dictionary = Game.ARMORS[armor_id]
	var of: Dictionary = Game.OFICIOS[oficio]
	max_health = float(armor["vida"]) * float(of["vida"])
	if main != null and main.tem_bencao("vigor"):
		max_health *= 1.2
	if refeicao == "torta":
		max_health *= 1.25
	if main != null and main.casas != null:
		max_health *= 1.0 + main.casas.bonus_vida(peer_id if remoto else Rede.meu_id())
	speed_mult = float(of["vel"]) * (1.0 + talento("vel") + main.resgates.bonus_vel() + (0.1 if refeicao == "refresco" else 0.0))
	defense = float(armor["defesa"]) + talento("defesa")
	max_health *= 1.0 + talento("vida") + main.resgates.bonus_vida()
	health = max_health * ratio
	gather = ArmasDeClasse.coleta(weapon_id) + int(talento("coleta"))

	var sash_mat := sash.material_override as StandardMaterial3D
	sash_mat.albedo_color = of["cor"]
	_build_weapon()
	_build_armor()
	# arma, armadura, capa e cabelo também recebem o realce das luzes de fogo
	load("res://scripts/iluminacao.gd").marcar_personagem(visual)


## A arma da classe: a primária, que ninguém tira (armas_de_classe.gd).
func arma_da_classe() -> String:
	return ArmasDeClasse.de(oficio)


## A outra arma, esteja na mão ou no cinto; "" enquanto só há a da classe.
func secundaria() -> String:
	var classe := arma_da_classe()
	for id in [weapon_id, arma_b]:
		if not id in ["", "maos", classe]:
			return id
	return ""


## Arma nova: vai sempre para a secundária, e a que estava lá fica com o Ivo, de graça. Entra no mesmo lugar em que a
## antiga estava (mão ou cinto); se nenhuma havia, no cinto. Pedir uma das duas que já se tem é trocar de mão. Quem decide
## é o anfitrião: o convidado recebe pela foto do mundo.
func equipar(id: String) -> void:
	if id == weapon_id or not Game.WEAPONS.has(id):
		return
	firmar_arma_da_classe()
	if id == weapon_id or id == "maos" or (ArmasDeClasse.eh(id) and id != arma_b):
		return
	if id == arma_b:
		_trocar_armas()
		return
	if secundaria() != "":
		Game.unlocks["arma:" + secundaria()] = true
	if weapon_id == arma_da_classe():
		arma_b = id
		arma_b_cd = 0.0
		furia_b = 0
		suprema_b_cd = 0.0
	else:
		weapon_id = id
		arma_cd = 0.0
		furia = 0
		suprema_cd = 0.0
	vestir_arma()


## Arma ganha sem escolher (a do chefe): só toma o lugar de uma secundária mais fraca.
func receber_arma(id: String) -> void:
	if cabe_arma(id):
		equipar(id)


## Há lugar para a arma, ou a secundária é mais fraca que ela?
func cabe_arma(id: String) -> bool:
	var outra := secundaria()
	return id != outra and not ArmasDeClasse.eh(id) and (outra == "" or _forca_da_arma(outra) < _forca_da_arma(id))


## Põe a arma da classe num dos dois lugares e tira a que for de outra classe. Uma só arma comum continua onde está (mão
## ou cinto) como secundária; se havia duas (temporada salva antes desta regra), a do cinto fica com o Ivo. Não refaz o
## visual: devolve true se algo mudou.
func firmar_arma_da_classe() -> bool:
	var classe := arma_da_classe()
	var outra := secundaria()
	if ArmasDeClasse.eh(outra):
		outra = arma_b if weapon_id == outra and not ArmasDeClasse.eh(arma_b) else ""
	var certo := [outra, classe] if outra != "" and weapon_id == outra else [classe, outra]
	if certo == [weapon_id, arma_b]:
		return false
	if not arma_b in ["", "maos"] and not arma_b in certo and not ArmasDeClasse.eh(arma_b):
		Game.unlocks["arma:" + arma_b] = true
	if weapon_id != certo[0]:
		weapon_id = certo[0]
		arma_cd = 0.0
		furia = 0
		suprema_cd = 0.0
	if arma_b != certo[1]:
		arma_b = certo[1]
		arma_b_cd = 0.0
		furia_b = 0
		suprema_b_cd = 0.0
	return true


static func _forca_da_arma(id: String) -> float:
	var w: Dictionary = Game.WEAPONS[id]
	return float(["comum", "raro", "lendario"].find(String(w.get("raridade", "comum")))) * 1000.0 + ArmasDeClasse.dano(id)


## A troca em si: mão e cinto trocam de lugar, com a recarga e a fúria de cada uma.
func _trocar_armas() -> void:
	if arma_b == "":
		return
	var a := [weapon_id, arma_cd, furia, suprema_cd]
	weapon_id = arma_b
	arma_cd = arma_b_cd
	furia = furia_b
	suprema_cd = suprema_b_cd
	arma_b = "" if a[0] == "maos" else String(a[0])
	arma_b_cd = float(a[1])
	furia_b = int(a[2])
	suprema_b_cd = float(a[3])
	vestir_arma()
	if Rede.cliente() and not remoto:
		troca_rede = 0.6


## Só a arma mudou: refaz o que está na mão e nas costas, sem mexer na armadura nem na vida.
func vestir_arma() -> void:
	gather = ArmasDeClasse.coleta(weapon_id) + int(talento("coleta"))
	_build_weapon()
	load("res://scripts/iluminacao.gd").marcar_personagem(visual)


## Cada arma tem seu modelo, preso na mão direita. A do cinto aparece nas costas.
func _build_weapon() -> void:
	Equipamento.arma(weapon, weapon_id)
	Equipamento.pintar(weapon, pintura)
	if is_instance_valid(_nas_costas):
		_nas_costas.queue_free()
	_nas_costas = Equipamento.nas_costas(corpo, arma_b, pintura) if corpo != null and arma_b != "" else null
	if corpo != null:
		corpo.set_arma(weapon_id)
		corpo.cor_rastro = Combate.cor_da_arma(Game.WEAPONS[weapon_id], false)
	escudo_no = Escudo.vestir(modelo, corpo, oficio, weapon_id, pintura, arma_b)
	if corpo != null and corpo.harpa != null:
		corpo.harpa.vestir(oficio == "bardo", pintura)
	_realcar_modelo.call_deferred()


## Veste a capa, a pintura da arma e o conjunto visual escolhidos no lobby.
func enfeitar(nova_capa: String, nova_pintura: String, novo_conjunto: String = "") -> void:
	conjunto = novo_conjunto if Visuais.CONJUNTOS.has(novo_conjunto) else ""
	var refaz_arma := nova_pintura != pintura
	capa = nova_capa if Game.CAPAS.has(nova_capa) else ""
	pintura = nova_pintura if Game.PINTURAS.has(nova_pintura) or Visuais.ARMAS.has(nova_pintura) else ""
	for n in capa_parts:
		if is_instance_valid(n):
			n.queue_free()
	capa_parts = Equipamento.capa(modelo, capa)
	_reassentar()
	if refaz_arma and weapon != null:
		_build_weapon()
	if modelo != null and _veste_agora() != _veste:
		_build_armor()
	_realcar_modelo.call_deferred()


## O que ele leva nas costas encosta na roupa, na armadura ou na capa de agora.
func _reassentar() -> void:
	if corpo == null or not is_instance_valid(_nas_costas):
		return
	(_nas_costas.get_parent() as Costas).reassentar()
	Escudo.assentar(escudo_no, corpo)
	if corpo.harpa != null:
		corpo.harpa.assentar()


## Cada armadura tem suas peças (peitoral, ombreiras, capa, elmo...), presas aos ossos.
func _build_armor() -> void:
	for n in armor_parts:
		if is_instance_valid(n):
			n.queue_free()
	_veste = _veste_agora()
	armor_parts = Equipamento.armadura(modelo, _veste)
	_reassentar()
	sash.visible = _veste in ["nenhuma", "couraca_pedra"] and not modelo.has_meta("personagem")
	_realcar_modelo.call_deferred()


## O que aparece no corpo: o conjunto visual da conta, se houver um; senão o traje de Geada/Brasa por cima de tudo
## enquanto se está no frio/calor que ele protege; fora de lá, a armadura.
func _veste_agora() -> String:
	if conjunto != "":
		return conjunto
	if traje != "" and main != null and Game.TRAJES.has(traje) \
			and main.clima_em(global_position) == Game.TRAJES[traje]["protege"]:
		return traje
	return armor_id


## De tempos em tempos confere se é hora de trocar a armadura pelo traje (ou o contrário).
func _conferir_traje(delta: float) -> void:
	_veste_t -= delta
	if _veste_t > 0.0 or modelo == null:
		return
	_veste_t = 0.5
	if _veste_agora() != _veste:
		_build_armor()


## O clique que acabou de chegar foi num ícone da tela: não ataca, não desmonta e não mexe na mira.
func ignorar_toque() -> void:
	_tela_aberta = true
	_espera_soltar = true


## Sozinho, a tela para o jogo e o _physics_process não chega a vê-la aberta: a tecla que a fechou também não age no mundo.
func _notification(what: int) -> void:
	if what == NOTIFICATION_UNPAUSED:
		_tela_aberta = true


func _physics_process(delta: float) -> void:
	_conferir_traje(delta)
	if remoto:
		_processo_remoto(delta)
		return
	_acima_do_chao()
	if dead:
		_corpo_cai(delta)
		# no convidado é só a conta que aparece no aviso: quem decide a volta é o anfitrião (chega na fotografia)
		respawn_left -= delta
		if respawn_left <= 0.0 and not Rede.cliente():
			_respawn()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var tela: bool = main.menu != null and main.menu.is_open or main.camera_cena or main.camera_foto \
		or main.inventario != null and main.inventario.aberto or main.doma.ativa()
	# no passo em que uma tela fecha, a tecla que a fechou não age no mundo (o B do controle também monta armadilha)
	var livre := not tela and not _tela_aberta
	_tela_aberta = tela
	retorno_cd -= delta
	if retorno_left > 0.0:
		_canalizar_retorno(delta, input)
	if not livre or reerguendo() or main.espiada.prende():
		input = Vector2.ZERO
	confused_left -= delta
	slow_left -= delta
	eco_cd -= delta
	dash_cd -= delta
	if confused_left > 0.0:
		input = -input  # sino desafinado do Arauto
	var dir := Vector3(input.x, 0, input.y)
	var domando: bool = main.doma.bicho != null
	if domando:
		dir = main.doma.rumo()  # quem manda é o bicho (doma.gd)
	_trava_t -= delta
	var mirando := _passo_da_mira(delta, livre, dir)
	if dir.length() > 0.01 and not _golpe_pendente and not mirando and _trava_t <= 0.0 and not escalando:
		facing = dir.normalized()
	_virar_corpo(delta)
	var spd := SPEED * speed_mult * (1.4 if mist_left > 0.0 else 1.0) * (vel_lento() if slow_left > 0.0 and armor_id != "capa_charco" else 1.0) * (CANCAO_VEL if cancao_left > 0.0 else 1.0) * (ArmasDeClasse.ESTRADA_VEL if estrada_left > 0.0 else 1.0)
	if main != null and main.evento == "vento":
		spd *= 1.2
	if main != null and main.tempo != null:
		spd *= main.tempo.vel()
	if main != null and main.tem_bencao("passo_leve"):
		spd *= 1.1
	if montado:
		spd *= main.montarias.dado_da_montaria(peer_id, "vel", VEL_MONTADO) if main != null else VEL_MONTADO
	else:
		spd *= 1.0 - Game.PESO_LENTO * Game.fator_peso(self)  # mochila pesada; montado, quem carrega é o bicho
	if domando:
		spd = main.doma.velocidade()
	# correr: segura o Rolar depois do rolamento (só a pé, andando, com estamina)
	correndo = livre and not montado and dir.length() > 0.01 and Input.is_action_pressed("dash") and dash_left <= 0.0 \
		and not _esgotado and estamina > 0.0 and carga < 0.25 and not mirando
	if correndo:
		spd *= CORRIDA_VEL
	if refeicao == "torta":
		spd *= 1.15
	spd *= _passo_no_golpe()
	if mirando:
		spd *= 0.55  # antes de acelerar: na velocidade já reduzida, o desconto somava a cada quadro e sobravam 22%
	# acelera e freia em vez de parar na hora (o rolamento continua seco)
	var quer := Vector2(dir.x, dir.z) * spd
	if corpo != null and corpo.acao in ["obra", "reergue_puxa", "pesca_puxa", "pesca_enguia", "pesca_recolhe"] and quer.length() > 0.1:
		corpo.parar_acao()  # andar corta o gesto na hora: quem manda é o jogador
	if reerguendo():
		var falta: Vector3 = (lado_de(reviver_alvo) - global_position) * 7.0
		quer = Vector2(falta.x, falta.z).limit_length(3.2) if reviver_t < 0.7 else Vector2.ZERO
	var atual := Vector2(velocity.x, velocity.z) - (Vector2.ZERO if is_on_wall() else _empurrado)
	atual = atual.move_toward(quer, (ACEL if quer.length() > 0.01 else FREIO) * delta)
	velocity.x = atual.x
	velocity.z = atual.y
	# esquiva com rolamento (Shift); o gancho do Tecelão deixa o rolamento mais longo e frequente
	esquiva_left -= delta
	if _segura_montar >= 0.0 or livre and Input.is_action_just_pressed("montar"):
		_tecla_de_montar(livre, delta)
	elif livre and montado and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("ataque_pesado") or Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("skill")
			or (Input.is_action_just_pressed("skill2") and (tem_q2() or bardo.eh()))
			or (bardo.eh() and Input.is_action_just_pressed("acorde"))
			or ((Input.is_action_just_pressed("arma_especial") or Input.is_action_just_pressed("arma_suprema")) and Game.WEAPONS[weapon_id].has("especial"))
			or Input.is_action_just_pressed("build_wall") or Input.is_action_just_pressed("build_tower") or Input.is_action_just_pressed("build_trap")):
		# lutar, rolar ou construir: desce da montaria primeiro
		_pedir_montaria("desmontar")
	if livre and Input.is_action_just_pressed("dash") and dash_cd <= 0.0:
		rolar(dir if dir.length() > 0.01 else facing)
	if dash_left > 0.0:
		dash_left -= delta
		var rs: float = dash_vel if dash_vel > 0.0 else SPEED * ROLL_SPEED * (1.3 if Game.unlocks.has("gancho") else 1.0) * _rola_vel
		velocity.x = dash_dir.x * rs
		velocity.z = dash_dir.z * rs
	baluarte.passo()
	_empurrado = Vector2.ZERO
	if empurrao != Vector3.ZERO:
		if esquiva_left <= 0.0 and not escalando:
			_empurrado = Vector2(empurrao.x, empurrao.z)
			velocity.x += empurrao.x
			velocity.z += empurrao.z
		empurrao = empurrao.move_toward(Vector3.ZERO, 26.0 * delta)
	# balanço ao andar
	acao_left -= delta
	if acao_left <= 0.0 and corpo == null:
		Modelos.tocar(modelo, "run" if dir.length() > 0.01 and not montado else "idle")
	if corpo != null:
		_sela_no_corpo()
		corpo.carga = clampf((carga - 0.2) / (CARGA_MIN - 0.2), 0.0, 1.0) if carga > 0.0 and not corpo.tem_combo() else 0.0
		corpo.mira = mirando
		corpo.guarda = baluarte.guarda()
		corpo.passo_livre = mirando or _trava_t > 0.0
	_cambalhota(delta)
	var subia := escalando
	var embaixo: bool = main.masmorra.dentro(global_position)
	if mist_left > 0.0 or _salto_t > 0.0:
		escalando = false  # a névoa e o salto largam a parede (quem solta dela é o _escalar, que agora não roda)
		pendurado = false
		_saiu_por = ""
	if mist_left > 0.0 and embaixo:
		mist_left -= delta
		velocity.y = -0.5 if is_on_floor() else velocity.y - GRAVITY * delta
	elif mist_left > 0.0:
		# Andarilho: corre sobre a névoa, sem cair
		mist_left -= delta
		velocity.y = (main.altura(global_position) + 0.05 - global_position.y) * 10.0
	elif _salto_t > 0.0:
		pass
	elif _escalar(dir, delta):
		pass
	elif _no_degrau:
		_no_degrau = false
		velocity.y = maxf(velocity.y, DEGRAU_SUBIDA)
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if _salto_t > 0.0:
		_no_salto(delta)
	elif not escalando:  # escalando, o _escalar já moveu
		move_and_slide()
	_tempo_estamina(delta)
	if subia and not escalando:
		_sair_da_escalada()
	if corpo != null:
		corpo.escalando = escalando
	_passos()
	if not Rede.cliente():
		_tempo_de_status(delta)
	attack_cd -= delta
	calado_left -= delta
	var recarga: float = delta * _vel_recarga()  # no círculo do Abafador as habilidades demoram mais
	skill_cd -= recarga
	skill2_cd -= recarga
	skill_rede -= recarga
	skill2_rede -= recarga
	arma_rede -= recarga
	pesado_cd -= recarga
	bardo.passo(delta, recarga)
	frasco_cd -= delta

	_passo_da_troca(delta)
	_passo_da_habilidade(delta, livre and not mirando)
	_passo_dos_golpes(delta, livre and not mirando)
	_levantar_aliado(delta, livre)
	if livre and not mirando:
		for acao in ["skill", "skill2", "arma_especial", "arma_suprema"]:
			if Input.is_action_just_pressed(acao) and dados_da_mira(acao).is_empty():
				usar_habilidade(acao)
		if bardo.eh() and Input.is_action_just_pressed("acorde"):
			usar_habilidade("acorde")
		if Input.is_action_just_pressed("frasco"):
			usar_frasco()
		if Input.is_action_just_pressed("trocar_arma"):
			_quer_troca = 0.45
		if Input.is_action_just_pressed("arvore") and main.progressao != null:
			main.progressao.abrir_arvore()
		if Input.is_action_just_pressed("interact") and reviver_alvo == null:
			_interagir()
		if Input.is_action_just_pressed("melhorar"):
			_melhorar()
		if Input.is_action_just_pressed("inventario") and not main.inventario.acabou_de_fechar():
			main.abrir_inventario()
		if Input.is_action_just_pressed("retorno"):
			pedir_retorno()
		var ahead := global_position + facing * 2.0
		if Input.is_action_just_pressed("build_wall"):
			_construir("muro", ahead)
		if Input.is_action_just_pressed("build_tower"):
			_construir("torre", ahead)
		if Input.is_action_just_pressed("build_trap"):
			if oficio == "armadilheiro":
				_construir("armadilha", ahead)
			elif not (bardo.eh() and Input.is_action_just_pressed("acorde")):  # no controle, o B do Bardo é o acorde
				main.hud.toast("Só o Armadilheiro monta armadilhas.")

	# caiu da beira do mapa na névoa
	if global_position.y < main.altura(global_position) - 10.0 and not main.masmorra.dentro(global_position):
		global_position = spawn_point
		velocity = Vector3.ZERO
		if Rede.cliente():
			Rede.acao.rpc_id(1, "cair", [])
		else:
			take_damage(25.0)


## Cura do ofício e do Sino-Brasa e contadores de efeitos (quem calcula é o anfitrião ou o jogo solo).
func _tempo_de_status(delta: float) -> void:
	buff_left -= delta
	cancao_left -= delta
	estrada_left -= delta
	_cantar(delta)
	var recarga: float = delta * _vel_recarga()
	arma_cd -= recarga
	arma_b_cd -= recarga
	suprema_cd -= recarga
	suprema_b_cd -= recarga
	protecao_left -= delta
	if protecao_left <= 0.0:
		protecao = 0.0
	_tempo_da_arvore(delta)
	for id in areas.keys():
		areas[id][0] -= delta
		if areas[id][0] <= 0.0:
			areas.erase(id)
	# no frio/calor sem o traje certo ninguém se cura
	var antes := health
	if refeicao != "":
		refeicao_left -= delta
		var cura_comida: float = float(main.pesca.RECEITAS.get(refeicao, {}).get("cura", 0.0))
		if cura_comida > 0.0:
			health = minf(max_health, health + cura_comida * delta)
		if refeicao_left <= 0.0:
			comer("", 0.0)
	if oficio == "curandeira":
		health = minf(max_health, health + 1.5 * delta)
	if cancao_left > 0.0:
		health = minf(max_health, health + cancao_cura * delta)
	# perto do Sino-Brasa o Frasco de Brasa volta a encher
	if is_instance_valid(main.bell) and frasco < frasco_max() and Util.flat_dist(global_position, main.bell.global_position) < 9.5:
		frasco = frasco_max()
		if not remoto:
			main.hud.toast("Frasco de Brasa cheio (%d cargas)." % frasco)
	# o Sino-Brasa cura durante o dia
	if not main.is_night and is_instance_valid(main.bell):
		if Util.flat_dist(global_position, main.bell.global_position) < 9.5:
			health = minf(max_health, health + SINO_CURA * delta)
	if health > antes:
		if main.sem_cura_clima(self):
			health = antes
		elif males.has("sombra"):
			health = lerpf(antes, health, EstadosElementais.JOGADOR_CURA)
	EstadosElementais.passo_jogador(self, delta)


## No círculo do Abafador as habilidades demoram mais para voltar (ordem.gd). As cenas de teste menores não têm a Ordem.
func _vel_recarga() -> float:
	var ordem = main.get("ordem")
	return ordem.recarga(self) if ordem != null else 1.0


## Fica sem habilidades por `tempo` s.
func calar(tempo: float) -> void:
	calado_left = maxf(calado_left, tempo)
	Fx.float_text(global_position + Vector3(0, 2.1, 0), "Calado!", Color(0.78, 0.84, 1.0))


## Uma área de cura avisa, a cada passo, que este jogador está dentro dela (só para mostrar no HUD).
func na_area(id: String, cura: float) -> void:
	areas[id] = [0.3, cura]


## Anfitrião: contadores que só existem aqui, para o HUD do convidado dono deste personagem ([] = nenhum ativo).
func foto_efeitos() -> Array:
	var intocavel := esquiva_left if esquiva_left > ROLL_TIME + 0.05 else 0.0
	if areas.is_empty() and maxf(maxf(maxf(protecao_left, revide_left), maxf(abates_left, pele_left)),
			maxf(maxf(pouso_left, escudo_left), maxf(maxf(refrao_guerra_left, hino_left), maxf(intocavel, cancao_left)))) <= 0.0 \
			and not baluarte.ativo() and not bardo.ativo() and males.is_empty() and not mago.ativo():
		return []
	return [protecao, protecao_left, revide_left, abates_left, abates_seguidos, pele_left, pouso_left, escudo_left,
		refrao_guerra_left, hino_left, intocavel, cancao_cura, areas, baluarte.foto(), males, bardo.foto(), mago.foto()]


## Convidado: recebe foto_efeitos() do próprio personagem.
func aplicar_efeitos(f: Array) -> void:
	var tem := f.size() >= 13
	protecao = float(f[0]) if tem else 0.0
	protecao_left = float(f[1]) if tem else 0.0
	revide_left = float(f[2]) if tem else 0.0
	abates_left = float(f[3]) if tem else 0.0
	abates_seguidos = int(f[4]) if tem else 0
	pele_left = float(f[5]) if tem else 0.0
	pouso_left = float(f[6]) if tem else 0.0
	escudo_left = float(f[7]) if tem else 0.0
	refrao_guerra_left = float(f[8]) if tem else 0.0
	hino_left = float(f[9]) if tem else 0.0
	if tem and float(f[10]) > 0.0:
		esquiva_left = maxf(esquiva_left, float(f[10]))
	cancao_cura = float(f[11]) if tem else CANCAO_CURA
	areas = Dictionary(f[12]).duplicate(true) if tem else {}
	baluarte.aplicar(f[13] if f.size() > 13 else [])
	males = Dictionary(f[14]).duplicate() if f.size() > 14 else {}
	bardo.aplicar(f[15] if f.size() > 15 else [])
	mago.aplicar(f[16] if f.size() > 16 else [])


## Personagem de outro jogador: segue a posição que chega pela rede.
func _processo_remoto(delta: float) -> void:
	if Rede.host():
		attack_cd -= delta
		var recarga: float = delta * _vel_recarga()
		skill_cd -= recarga
		skill2_cd -= recarga
		pesado_cd -= recarga
		bardo.passo(delta, recarga)
		esquiva_left -= delta
		confused_left -= delta
		slow_left -= delta
		eco_cd -= delta
		mist_left -= delta
		_passo_da_troca(delta)
		if dead:
			respawn_left -= delta
			if respawn_left <= 0.0:
				_respawn()
				return
		else:
			_tempo_de_status(delta)
	if dead:
		global_position = global_position.lerp(alvo_pos, clampf(delta * 12.0, 0.0, 1.0))  # caiu no ar: desce até o chão
		return
	global_position = global_position.lerp(alvo_pos, clampf(delta * 12.0, 0.0, 1.0))
	if global_position.distance_to(alvo_pos) > 6.0:
		global_position = alvo_pos
	_passos()
	acao_left -= delta
	_anim_da_rede()
	_cambalhota(delta)
	if acao_left <= 0.0 and corpo == null:
		Modelos.tocar(modelo, anim_rede)


## O corpo sabe se está sentado na sela, e em que bicho.
func _sela_no_corpo() -> void:
	corpo.montado = montado
	if montado and main != null:
		corpo.pernas_sela = main.montarias.pernas_na_sela(peer_id)
		corpo.rolo_sela = main.montarias.rolo_da_sela(peer_id)


## Passos: um a cada ~1,7 m andados no chão. O som depende do chão (neve, areia, folhas, madeira... ver paisagem_sonora.gd).
## O próprio jogador ouve baixinho; os outros, pela posição no mundo.
var _passo_ultimo := Vector3.INF
func _passos() -> void:
	if montado or mist_left > 0.0 or main == null or (corpo != null and corpo.caindo()):
		return
	var p := global_position
	if _passo_ultimo == Vector3.INF:
		_passo_ultimo = p
		return
	var d := Vector2(p.x - _passo_ultimo.x, p.z - _passo_ultimo.z).length()
	if d > 6.0:
		_passo_ultimo = p
		return
	if d < (1.7 if dash_left <= 0.0 else 0.9):
		return
	_passo_ultimo = p
	PaisagemSonora.passo(main, p, remoto)


## Golpes e cambalhotas de outro jogador chegam como texto na animação ("golpe:<nome>:<n>", "rola:<n>").
func _anim_da_rede() -> void:
	if corpo == null:
		return
	var partes := anim_rede.split(":")
	if partes[0] == "carga" and partes.size() >= 3:
		if anim_rede != _rede_golpe:
			_rede_golpe = anim_rede
			corpo.preparar(partes[1])
	elif partes[0] == "golpe" and partes.size() >= 3 and anim_rede != _rede_golpe:
		_rede_golpe = anim_rede
		corpo.golpear(false, false, partes[1], maxf(corpo.preparo, 0.0))
		if partes[1] == "giro":
			_girar_modelo()
	elif partes[0] == "rola" and anim_rede != _rede_rola:
		_rede_rola = anim_rede
		_comecar_cambalhota()
	elif partes[0] in ["salto", "topo", "queda"] and anim_rede != _rede_mov:
		_rede_mov = anim_rede
		_tocar_mov(partes[0])
	_sela_no_corpo()
	corpo.escalando = anim_rede == "climbing_up_wall"
	corpo.mira = anim_rede == "mira"
	corpo.guarda = partes[1] if partes[0] == "guarda" else ""
	corpo.passo_livre = corpo.mira or partes[0] in ["golpe", "carga"]
	if partes[0] != "carga":
		corpo.preparo = -1.0  # largou o botão (o golpe já pegou o tempo dele) ou desistiu
	if anim_rede != _rede_acao:
		_rede_acao = anim_rede
		if partes[0] != "acao":
			# os gestos com fim terminam sozinhos; os que esperam alguém parar, param aqui
			if corpo.acao != "" and float(corpo.acoes.ACOES[corpo.acao]["dur"]) <= 0.0:
				corpo.parar_acao()
		elif partes.size() >= 3 and partes[1] != corpo.acao:
			corpo.agir(partes[1], _ponto_do_gesto(partes[1]))


## Para onde vai o gesto de outro jogador: a água na frente dele ou o aliado caído perto.
func _ponto_do_gesto(nome: String) -> Vector3:
	if nome.begins_with("pesca"):
		return main.pesca.alvo_de(global_position)
	if nome.begins_with("reergue"):
		var caido = aliado_caido_perto()
		return peito_de(caido) if caido != null else global_position + facing
	return global_position


func anim_atual() -> String:
	if corpo != null:
		if _rola_t > 0.0:
			return "rola:%d" % _rola_n
		if corpo.em_golpe():
			return "golpe:%s:%d" % [corpo.golpe, corpo.golpe_n]
		if corpo.preparo >= 0.0:
			return "carga:%s:%d" % [corpo.preparo_nome, corpo.golpe_n]
		if corpo.em_movimento() and _mov_nome != "":
			return "%s:%d" % [_mov_nome, _mov_n]
		if corpo.mira:
			return "mira"
		if corpo.guarda != "":
			return "guarda:" + corpo.guarda
		if corpo.acao != "":
			return "acao:%s:%d" % [corpo.acao, corpo.acao_n]
	var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
	return String(ap.current_animation) if ap != null and ap.current_animation != "" else "idle"


## Aparência (pele e tom da roupa).
func vestir(nova_pele: String, nova_cor: String) -> void:
	pele = nova_pele if Game.PELES.has(nova_pele) else "adventurer"
	cor = nova_cor
	var m := body_mesh.material_override as StandardMaterial3D
	if modelo != null and modelo.has_meta("personagem"):
		# personagem criado: a pele escolhida já está na textura (o tom não tinge, senão muda a pele)
		m.albedo_color = Color.WHITE
		return
	if modelo_tripo():
		# o Tripo já vem pintado: o tom da roupa só puxa um pouco a cor
		m.albedo_color = Color.WHITE.lerp(main.tinta_de(cor), 0.35) if cor != "" else Color.WHITE
		return
	m.albedo_color = main.tinta_de(cor)
	m.albedo_texture = Modelos._pele(pele)


## Nome sobre a cabeça dos outros jogadores no coop.
func mostrar_nome(texto: String) -> void:
	if nome_placa == null:
		nome_placa = Util.sign_label(self, texto, Vector3(0, 2.3, 0))
		nome_placa.remove_from_group("placas")
		nome_placa.pixel_size = 0.008
		nome_placa.modulate = Color(0.75, 0.95, 1.0)
	nome_placa.text = texto if titulo == "" else "%s\n«%s»" % [texto, titulo]


func _interagir() -> void:
	# a pesca roda aqui mesmo (no convidado também)
	if main.pesca.quer_interagir(self):
		return
	if main.casas.quer_interagir(self):
		return
	if Rede.cliente():
		if not main.menu.just_closed():
			Rede.acao.rpc_id(1, "interagir", [global_position])
		return
	main.interact(self)


## Tecla V: melhora a torre, o portão, o vigia, a oficina ou o sino mais perto (só ele).
func _melhorar() -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, "melhorar", [global_position])
	else:
		main.melhorar(self)


## Tecla Y: volta para a vila em emergência. Fica parado RETORNO_CANAL s (andar ou levar dano cancela)
## e aparece ao lado do Sino. Recarga de RETORNO_RECARGA s. Não funciona dentro da Fenda nem da vila.
func pedir_retorno() -> void:
	if dead or main.state != "playing" or main.preparo:
		return
	if retorno_left > 0.0:
		return
	if retorno_cd > 0.0:
		main.hud.toast("Retorno à vila pronto em %d:%02d." % [int(ceil(retorno_cd)) / 60, int(ceil(retorno_cd)) % 60])
		return
	if main.masmorra.dentro(global_position) or global_position.y < -100.0:
		main.hud.toast("Daqui de baixo não dá para voltar. Saia da Fenda primeiro.")
		return
	if Util.flat_dist(global_position, Vector3.ZERO) < main.MURO_RAIO:
		main.hud.toast("Você já está na vila.")
		return
	if montado:
		_pedir_montaria("desmontar")
	retorno_left = RETORNO_CANAL
	_retorno_vida = health
	_retorno_pos = global_position
	velocity = Vector3.ZERO
	Fx.play("sino", -6.0, 0.0, 1.4)
	main.hud.toast("Voltando para a vila... fique parado.")
	_retorno_fx = main.portais.partida(global_position, RETORNO_CANAL)


## Andar (tecla) ou levar dano cancela. Escorregar numa encosta ou ser empurrado para fora de uma rocha
## não: o personagem pode mexer um pouco sem querer (até 4 m).
func _canalizar_retorno(delta: float, input: Vector2) -> void:
	if dead or input.length() > 0.2 or health < _retorno_vida - 0.5 or Util.flat_dist(global_position, _retorno_pos) > 4.0:
		_cancelar_retorno("O retorno foi interrompido.")
		return
	retorno_left -= delta
	if retorno_left > 0.0:
		return
	retorno_left = 0.0
	retorno_cd = RETORNO_RECARGA
	_apagar_retorno_fx()
	var destino: Vector3 = spawn_point
	destino.y = main.altura(destino) + 0.5
	ir_para(destino)
	main.camera.global_position = global_position + main.CAMERA_OFFSET
	main.portais.chegada(destino)
	Fx.play("sino", -2.0, 0.0)
	main.hud.toast("De volta à vila. Próximo retorno em %d min." % int(RETORNO_RECARGA / 60.0))


func _cancelar_retorno(aviso: String) -> void:
	retorno_left = 0.0
	_apagar_retorno_fx()
	main.hud.toast(aviso)


func _apagar_retorno_fx() -> void:
	main.portais.encerrar(_retorno_fx)
	_retorno_fx = null


func _construir(kind: String, ahead: Vector3) -> void:
	if Rede.cliente():
		# quem decide é o anfitrião; o gesto começa já, se há material
		if Game.can_pay(main.build_cost(kind, self)):
			gesto("obra")
		Rede.acao.rpc_id(1, "construir", [kind, ahead, facing])
	elif main.try_build(kind, ahead, facing, self):
		gesto("obra")


## Gesto do corpo (camada_acoes.gd) de quem está jogando aqui. Não muda nada nas regras.
func gesto(nome: String, ponto := Vector3.ZERO) -> bool:
	return corpo != null and corpo.agir(nome, ponto)


## Banquete: aplica a refeição (ou "" para acabar com ela).
func comer(id: String, tempo: float) -> void:
	refeicao = id
	refeicao_left = tempo * (1.0 + talento("refeicao"))
	apply_loadout()


## F: monta ou desmonta (no convidado, quem decide é o anfitrião).
## Segurar a tecla de montar por este tempo (s) abre a troca de montaria; um toque monta ou desmonta.
const SEGURA_MONTAR := 0.35
## Há quanto tempo a tecla está apertada (< 0 = não está).
var _segura_montar := -1.0


func _tecla_de_montar(livre: bool, delta: float) -> void:
	_segura_montar = maxf(_segura_montar, 0.0) + delta
	if not livre:
		_segura_montar = -1.0
	elif not Input.is_action_pressed("montar"):
		_segura_montar = -1.0
		_pedir_montaria("montar")
	elif _segura_montar >= SEGURA_MONTAR:
		_segura_montar = -1.0
		_pedir_montaria("trocar_montaria")


func _pedir_montaria(acao: String) -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, acao, [])
		if acao == "desmontar":
			set_montado(false)
	elif acao == "montar":
		main.montarias.alternar(self)
	elif acao == "trocar_montaria":
		main.montarias.pedir_troca(self)
	else:
		main.montarias.desmontar(self)


## Quanto leva para subir na sela ou descer dela (s).
const SELA_DUR := 0.28
var _tw_sela: Tween
## Altura do visual agora (sobe e desce aos poucos); o lugar exato na sela é do bicho (bicho._sentar).
var alto_sela := 0.0
## Em cima de um bicho que põe o visual no lugar a cada quadro (bicho._sentar): ninguém mais mexe na posição dele.
var levado := false


## Sobe ou desce da montaria: o personagem fica sentado nas costas do Brasalisco.
func set_montado(sim: bool) -> void:
	var alto := altura_montado() if sim else 0.0
	if sim == montado:
		# o convidado recebe o estado de novo a cada fotografia
		if _tw_sela == null or not _tw_sela.is_running():
			alto_sela = alto
			if not levado:
				visual.position = Vector3(0, alto, 0)
		return
	montado = sim
	levado = false
	visual.rotation.x = 0.0  # a montaria podia estar empinando
	visual.rotation.z = 0.0  # ou corcoveando
	if _tw_sela != null:
		_tw_sela.kill()
	if corpo == null or not corpo.clipes:
		alto_sela = alto
		visual.position = Vector3(0, alto, 0)
		return
	if dead:
		# morreu montado: escorrega da sela enquanto cai (a altura de quem está vivo é o _cambalhota que põe)
		alto_sela = alto
		_tw_sela = create_tween()
		_tw_sela.tween_property(visual, "position", Vector3(0, alto, 0), SELA_DUR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		return
	visual.position.y = alto_sela
	_tw_sela = create_tween()
	_tw_sela.tween_property(self, "alto_sela", alto, SELA_DUR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## O bicho que ele tentava domar o derrubou: sai de lado, sem dano.
func cair_da_sela() -> void:
	var de_lado := facing.cross(Vector3.UP).normalized() * (1.0 if randf() < 0.5 else -1.0)
	velocity = de_lado * 7.0 + Vector3(0, 3.0, 0)
	Festa.tombo(main, global_position, 1.5)
	_mov("queda")


## Quanto o visual sobe montado: o corpo novo senta (o quadril desce, ver corpo.gd) com o quadril
## em cima da sela; o boneco antigo fica em pé nas costas dele.
func altura_montado() -> float:
	var sela: float = main.montarias.dado_da_montaria(peer_id, "sela", SELA_ALTURA) if main != null and main.montarias != null else SELA_ALTURA
	return sela - Corpo.QUADRIL_MONTADO if corpo != null else sela


## Quanto o rolamento demora agora: com a mochila pesada ele sai mais lento (Game.PESO_*).
func tempo_do_rolamento() -> float:
	return ROLL_TIME * (1.0 + Game.PESO_ROLA_DUR * Game.fator_peso(self))


## Rolamento: avança rápido na direção dada e fica sem levar dano por um instante. O peso alonga o movimento, encurta
## um pouco a distância e demora mais a deixar rolar de novo; o tempo sem levar dano não muda.
func rolar(direcao: Vector3) -> void:
	if dead or dash_cd > 0.0:
		return
	var pesado := Game.fator_peso(self)
	dash_cd = ROLL_CD * (0.6 if Game.unlocks.has("gancho") else 1.0) * (1.0 + Game.PESO_ROLA_CD * pesado)
	dash_left = tempo_do_rolamento()
	_rola_vel = (1.0 - PESO_ROLA_DIST * pesado) * ROLL_TIME / dash_left
	dash_vel = 0.0
	esquiva_left = maxf(esquiva_left, ROLL_TIME + 0.05)
	dash_dir = direcao.normalized()
	facing = dash_dir
	_cancelar_golpe()
	Fx.play("golpe", -4.0, 0.0)
	Festa.rola(main, global_position, dash_dir)
	_comecar_cambalhota()
	if Rede.cliente():
		Rede.acao.rpc_id(1, "rolar", [])


## Cambalhota para a frente (a cabeça vai na direção do rolamento), girando em volta do quadril encolhido.
func _comecar_cambalhota() -> void:
	_rola_dur = tempo_do_rolamento()
	_rola_t = _rola_dur
	_rola_n += 1
	if corpo != null:
		corpo.rola_lento = _rola_dur / ROLL_TIME
		corpo.rolando = _rola_dur


func _cambalhota(delta: float) -> void:
	var base_y := altura_montado() if montado else 0.0
	if corpo != null and corpo.clipes:
		# corpo com animações próprias: a esquiva rolante já vem na animação, o visual não gira
		_rola_t -= delta
		if not levado:
			# acabou de descer: volta da sela para o meio do corpo
			visual.position = Vector3(move_toward(visual.position.x, 0.0, delta), alto_sela, move_toward(visual.position.z, 0.0, delta))
		return
	if _rola_t <= 0.0:
		if visual.rotation.x != 0.0 and not montado:  # montado, quem inclina é a montaria (bicho.gd)
			visual.rotation.x = 0.0
			visual.position = Vector3(0, base_y, 0)
		return
	_rola_t -= delta
	var u := clampf(1.0 - _rola_t / _rola_dur, 0.0, 1.0)
	# o modelo olha para -Z do visual: girar em X no sentido negativo leva a cabeça para a frente
	# gira em volta do corpo encolhido como uma bola, rente ao chão (Corpo.giro_cambalhota)
	var giro: Array = Corpo.giro_cambalhota(u, corpo != null)
	visual.rotation.x = giro[0]
	visual.position = Vector3(0, base_y, 0) + Basis(Vector3.UP, visual.rotation.y) * (giro[1] as Vector3)
	if _rola_t <= 0.0:
		visual.rotation.x = 0.0
		visual.position = Vector3(0, base_y, 0)


## Animação do golpe: o corpo novo escolhe o golpe pelo tipo de arma (alternando); o boneco da Kenney toca "attack".
func _anim_golpe(forte: bool, especial: bool = false, golpe_nome: String = "", segurado: float = 0.0) -> void:
	if corpo == null:
		Modelos.tocar(modelo, "attack", 0.05)
		acao_left = 0.4
		return
	var nome: String = corpo.golpear(forte, especial, golpe_nome, segurado)
	if nome == "giro":
		_girar_modelo()


## Golpe carregado: o corpo dá uma volta inteira com a arma esticada.
func _girar_modelo() -> void:
	if modelo == null:
		return
	var tw := modelo.create_tween()
	modelo.rotation.y = PI
	tw.tween_interval(0.14)
	tw.tween_property(modelo, "rotation:y", PI + TAU, 0.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): modelo.rotation.y = PI)


## Brilho de brasa na arma quando o golpe carregado está pronto.
func _carga_pronta(pronta: bool) -> void:
	if pronta:  # a luz na arma é do VfxGolpes (Carga), que o convidado também vê
		Fx.play("bau", -4.0, 0.0)


## Aviso da coreografia (coreografia.gd) na hora certa do movimento, em toda máquina que desenha este jogador.
func evento_do_golpe(nome: String, ev: Array) -> void:
	SonsGolpes.evento(self, nome, ev)
	if Combos.GOLPES.has(nome):
		VfxGolpes.evento(self, nome, ev)
	else:
		VfxHabilidades.gesto(self, nome, ev)


## Botões de ataque. O do combo (esquerdo) bate em sequência, e segurar repete. O do ataque pesado (direito) prepara
## enquanto está apertado e bate ao soltar; depois de CARGA_MIN segundos ele sai carregado. O pesado tem recarga
## (pesado_cd): apertado antes da hora, ele começa a preparar quando ela acaba, e o combo segue batendo enquanto isso.
func _passo_dos_golpes(delta: float, pode: bool) -> void:
	_quer_combo -= delta
	_quer_pesado -= delta
	var combo := Input.is_action_pressed("attack")
	var pesado := Input.is_action_pressed("ataque_pesado")
	if _espera_soltar and not combo and not pesado:
		_espera_soltar = false
	if not pode or _espera_soltar or montado or escalando:
		_largar_carga()
		_quer_combo = 0.0
		_quer_pesado = 0.0
		return
	if Input.is_action_just_pressed("attack"):
		_quer_combo = COMBO_BUFFER
		_a_t = 0.0
	elif combo:
		_a_t += delta
		if not Game.usando_controle or pesado_cd > 0.0:
			_quer_combo = maxf(_quer_combo, 0.02)
		elif _a_t >= A_VIRA_PESADO and carga < 0.0:
			_quer_pesado = maxf(_quer_pesado, 0.02)
	if Input.is_action_just_pressed("ataque_pesado"):
		_quer_pesado = COMBO_BUFFER
		if pesado_cd > COMBO_BUFFER:
			main.hud.toast("Ataque pesado: pronto em %d s." % int(ceil(pesado_cd)))
	elif pesado and pesado_cd > 0.0:
		_quer_pesado = maxf(_quer_pesado, 0.1)
	if carga >= 0.0:
		_preparar_pesado(delta, pesado or (Game.usando_controle and combo))
	elif attack_cd <= 0.0 and not _golpe_pendente and dash_left <= 0.0:
		if _quer_pesado > 0.0 and pesado_cd <= 0.0:
			_quer_pesado = 0.0
			_quer_combo = 0.0
			carga = 0.0
			if corpo != null:
				corpo.preparar(Combos.nome(arma_dos_golpes(), 1))
			_preparar_pesado(0.0, pesado or combo)
		elif _quer_combo > 0.0:
			_quer_combo = 0.0
			golpear()


## O ataque pesado está sendo preparado: segue a mira, avisa quando enche e bate quando o botão solta.
func _preparar_pesado(delta: float, segura: bool) -> void:
	_mirar(alcance_da_mao() + 1.0)
	_trava_t = maxf(_trava_t, 0.12)
	var antes := carga
	carga += delta
	if antes < CARGA_MIN and carga >= CARGA_MIN:
		_carga_pronta(true)
	if not segura:
		var t := carga
		_largar_carga()
		golpear(true, t >= CARGA_MIN, t)


func _largar_carga() -> void:
	if carga < 0.0:
		return
	carga = -1.0
	_carga_pronta(false)
	if corpo != null:
		corpo.preparo = -1.0


## Rolar no meio do golpe: o movimento para e o dano que ainda não saiu não sai mais.
func _cancelar_golpe() -> void:
	_golpe_id += 1
	_golpe_pendente = false
	_quer_combo = 0.0
	_quer_pesado = 0.0
	_quer_hab = ""
	_depois_hab = ""
	_quer_mira = ""
	_trava_t = 0.0
	_largar_carga()
	if corpo != null:
		corpo.cancelar_golpe()


## Tab: guarda a arma da mão nas costas e puxa a do cinto. O toque espera o golpe em andamento acertar.
func _passo_da_troca(delta: float) -> void:
	troca_rede -= delta
	_quer_troca -= delta
	if _troca_t >= 0.0:
		var antes := _troca_t
		_troca_t += delta
		if antes < TROCA_MEIO and _troca_t >= TROCA_MEIO:
			_trocar_armas()
		if _troca_t >= TROCA_DUR:
			_troca_t = -1.0
	elif _quer_troca > 0.0 and not _golpe_pendente and carga < 0.0 and dash_left <= 0.0:
		_quer_troca = 0.0
		trocar_arma()


func trocar_arma() -> void:
	if dead or _troca_t >= 0.0:
		return
	if arma_b == "":
		if not remoto:
			main.hud.toast("Você só tem a arma da sua classe. O Ivo Malho forja outra, que fica como secundária.")
		return
	if montado or escalando:
		_trocar_armas()
	else:
		_troca_t = 0.0
		if not remoto:
			attack_cd = maxf(attack_cd, TROCA_DUR - 0.06)
			_anim_golpe(false, false, "troca_arma")
	if not remoto:
		Fx.play("metal", -13.0, 0.08, 1.5)
	if Rede.cliente():
		Rede.acao.rpc_id(1, "trocar_arma", [])


## Quanto dá para andar enquanto prepara ou golpeia (1 = normal).
func _passo_no_golpe() -> float:
	if carga >= 0.0:
		return 0.5
	if _troca_t >= 0.0:
		return 1.0
	if corpo != null and corpo.em_golpe() and corpo.golpe_na_coreo and attack_cd > 0.0:
		return corpo.coreo.anda()
	if corpo != null and corpo.em_golpe() and corpo.golpe_na_harpa and attack_cd > 0.0:
		return float(corpo.feito(corpo.golpe)["anda"])
	return 1.0


## Golpe do jogador pelo controle: mira, começa o movimento e o dano sai quando a arma chega, não no clique.
## `forte` = ataque pesado, `carregado` = ficou apertado até encher, `segurado` = segundos de preparo já feitos.
## _attack() continua dando o golpe inteiro de uma vez (rede e testes).
func golpear(forte: bool = false, carregado: bool = false, segurado: float = 0.0) -> void:
	if dead or _golpe_pendente:
		return
	var nome := ""
	if corpo != null and corpo.tem_combo():
		nome = Combos.nome(arma_dos_golpes(), 2 if carregado else 1) if forte else corpo.golpe_da_vez()
	_mirar(alcance_da_mao() + float(Combos.golpe(nome, forte)["alcance"]))
	_anim_golpe(forte, false, nome, segurado)
	if nome == "":  # os golpes com nome assobiam na hora do corte (sons_golpes.gd)
		Fx.play("golpe", -6.0 if not forte else -1.0, 0.15)
	var espera := tempo_do_acerto(forte)
	attack_cd = _recarga_golpe(forte, nome)
	if forte and nome != "":
		attack_cd += corpo.coreo.falta_preparo()
	_trava_t = maxf(_trava_t, attack_cd)
	_golpe_pendente = true
	_golpe_id += 1
	var id := _golpe_id
	await get_tree().create_timer(espera, false).timeout
	if id != _golpe_id or not is_inside_tree():
		return
	_golpe_pendente = false
	if not dead:
		if forte:
			gastar_pesado(carregado)
		_attack(forte, true, nome)


## O ataque pesado saiu: conta a recarga dele. Só quando a arma chega, então rolar no meio não gasta.
func gastar_pesado(carregado: bool) -> void:
	pesado_cd = CARREGADO_RECARGA if carregado else PESADO_RECARGA


## Quanto o braço leva até a arma chegar no alvo (o ponto rápido do arco do corpo.gd).
func tempo_do_acerto(forte: bool) -> float:
	if corpo != null and corpo.em_golpe():
		return corpo.golpe_dur * corpo.fracao_acerto()
	return 0.22 if forte else 0.13


func _recarga_golpe(forte: bool, nome: String = "") -> float:
	return Combos.recarga(arma_dos_golpes(), nome, forte)


## Para onde vai o golpe: o cursor do mouse (se mexeu há pouco), o analógico direito do controle,
## ou o inimigo mais perto na frente (ajuda de mira, até 70° para cada lado). Com arma de tiro (ou `tiro`: a nota do acorde
## C do Bardo), quem ataca pelo mouse mira sempre no cursor, e a ajuda prefere quem está mais na linha: de longe, o mais
## perto pode estar bem de lado.
func _mirar(reach_max: float, tiro := false) -> void:
	if remoto:
		return
	var joy := Input.get_vector("mira_esq", "mira_dir", "mira_cima", "mira_baixo") if InputMap.has_action("mira_esq") else Vector2.ZERO
	if joy.length() > 0.3:
		facing = Vector3(joy.x, 0, joy.y).normalized()
		return
	tiro = tiro or Combos.de_tiro(arma_dos_golpes())
	var agora := Time.get_ticks_msec() / 1000.0
	if Input.get_mouse_button_mask() != 0:
		_clique_t = agora
	if (agora - _mouse_t < 3.0 or (tiro and agora - _clique_t < 3.0)) and main != null and main.camera != null:
		var para := _para_o_cursor()
		if para != Vector3.ZERO:
			facing = para
		return
	var melhor = null
	var melhor_d := INF
	for e in inimigos():
		if not is_instance_valid(e) or e.health <= 0.0 or String(e.get("bicho")) == "foge":
			continue
		var to: Vector3 = (e.global_position - global_position) * Vector3(1, 0, 1)
		var dist := to.length() - float(e.hit_radius)
		if dist > reach_max + 1.5 or to.length() < 0.05:
			continue
		var na_frente := facing.dot(to.normalized())
		if na_frente < 0.34:
			continue
		if tiro:
			dist *= 2.5 - 1.5 * na_frente
		if dist < melhor_d:
			melhor_d = dist
			melhor = to
	if melhor != null:
		facing = melhor.normalized()


## Inimigos que este jogo enxerga no andar em que o jogador está (Util.no_andar).
func inimigos() -> Array:
	return Util.no_andar(global_position, Util.inimigos_a_vista(main))


## Medidas da mira da habilidade ligada a `acao`; vazio = não é disparo (sai na hora, como sempre).
func dados_da_mira(acao: String) -> Dictionary:
	match acao:
		"arma_especial", "arma_suprema":
			return HabArma.mira_de(weapon_id, acao == "arma_suprema")
		"skill":
			if oficio == "batedor":
				return {"forma": "leque", "alcance": SLING_RANGE, "cos": SLING_COS, "max": 1, "cor": COR_FUNDA}
			if mago.eh():
				return mago.mira(acao)
		"skill2":
			if oficio == "batedor" and tem_q2():
				return _dados_da_chuva()
			if mago.eh() and tem_q2():
				return mago.mira(acao)
	return {}


func _dados_da_chuva() -> Dictionary:
	return {"forma": "leque", "alcance": SLING_RANGE * 1.2, "cos": CHUVA_COS, "max": CHUVA_ALVOS + int(talento("chuva_alvos")), "cor": COR_FUNDA}


func _disparo_pronto(acao: String) -> bool:
	match acao:
		"arma_especial":
			return arma_cd <= 0.0
		"arma_suprema":
			return furia >= Game.SUPREMA_GOLPES and suprema_cd <= 0.0
		"skill":
			return skill_cd <= 0.0
	return skill2_cd <= 0.0


## Segurar a tecla de uma habilidade de disparo mostra a mira; soltar dispara (um toque rápido já sai mirado).
## Os botões de ataque, Rolar ou B no controle cancelam sem gastar a recarga. Devolve true enquanto mira.
func _passo_da_mira(delta: float, livre: bool, andar: Vector3) -> bool:
	if not livre or dead or escalando or _salto_t > 0.0:
		_fim_da_mira(false)
		return false
	_quer_mira_t -= delta
	for acao in ["arma_especial", "arma_suprema", "skill", "skill2"]:
		var pediu := Input.is_action_just_pressed(acao)
		var espera: bool = _quer_mira == acao and (_quer_mira_t > 0.0 or Input.is_action_pressed(acao))
		if not (pediu or espera) or dados_da_mira(acao).is_empty() or acao == mira_acao:
			continue
		if not _disparo_pronto(acao):
			_quer_mira = ""
			if pediu:
				_disparar(acao)  # ainda recarregando: só o aviso de quanto falta
			continue
		if _golpe_pendente or dash_left > 0.0:
			# no meio de um golpe ou do rolamento o pedido espera, como nas habilidades sem mira
			if pediu:
				_quer_mira = acao
				_quer_mira_t = HAB_BUFFER
			continue
		_quer_mira = ""
		_fim_da_mira(false)
		mira_acao = acao
	if mira_acao == "":
		return false
	var dados := dados_da_mira(mira_acao)
	if dados.is_empty() or Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("attack") \
			or Input.is_action_just_pressed("ataque_pesado") or Input.is_action_just_pressed("build_trap"):
		_fim_da_mira(false)
		_espera_soltar = true  # este toque só cancela: o golpe vem no próximo
		# B no controle também monta armadilha: neste quadro ele só cancela
		return Input.is_action_just_pressed("build_trap")
	facing = _direcao_da_mira(dados, andar, delta)
	if String(dados["forma"]) == "alvo":
		mago.mira_dist = _distancia_da_mira(dados, delta)
		dados["dist"] = mago.mira_dist
	if not is_instance_valid(_mira_no):
		_mira_no = MiraDisparo.new()
		main.add_child(_mira_no)
	_mira_no.mostrar(self, facing, dados, delta)
	if not Input.is_action_pressed(mira_acao):
		var acao := mira_acao
		_fim_da_mira(true)
		_disparar(acao)
		return false
	if not _mira_aviso and _mira_no.aberta():
		_mira_aviso = true
		main.hud.toast("Solte para disparar. Atacar ou Rolar cancela.")
	return true


## Habilidade de mira pedida quando ainda não dava (golpe ou rolamento em andamento) e por quanto tempo ela espera.
var _quer_mira := ""
var _quer_mira_t := 0.0


func _fim_da_mira(disparou: bool) -> void:
	mira_acao = ""
	if is_instance_valid(_mira_no):
		_mira_no.sair(disparou)
	_mira_no = null


func _disparar(acao: String) -> void:
	usar_habilidade(acao)


## Habilidade pedida pelo controle: o corpo faz o movimento dela (movimentos_hab.gd) e o efeito sai quando a mão ou a
## arma chega. No meio de um golpe ela espera o dano dele sair; Rolar antes do efeito cancela sem gastar a recarga.
func usar_habilidade(acao: String) -> void:
	if dead:
		return
	if calado_left > 0.0:
		_quer_hab = ""
		main.hud.toast("Sua voz sumiu: habilidades em %d s." % ceili(calado_left))
		return
	if _quer_hab == "acorde" and acao in ["skill", "skill2"]:
		_depois_hab = acao  # C C E depressa: o segundo C ainda espera a vez dele, e o E sai em seguida
		return
	if _golpe_pendente or _troca_t >= 0.0 or carga >= 0.0:
		_quer_hab = acao
		_quer_hab_t = HAB_BUFFER
		return
	_quer_hab = ""
	var nome := Combos.habilidade(acao, weapon_id, oficio)
	var pronta := _habilidade_pronta(acao)
	if bardo.eh() and bardo.ACAO.has(acao):
		nome = bardo.golpe(acao, pronta)
		var falta := bardo.falta(acao)
		if nome == "" and falta > HAB_BUFFER and acao != "acorde":
			main.hud.toast("O acorde %s volta em %ds." % [String(bardo.ACAO[acao]).to_upper(), int(ceil(falta))])
			return
		if nome == "" or (montado and nome.begins_with("acorde_")):
			_quer_hab = acao  # recarga curta, ou ainda descendo da montaria: o acorde sai assim que puder
			if not montado or _quer_hab_t <= 0.0:
				_quer_hab_t = HAB_BUFFER
			return
		if escalando and nome.begins_with("acorde_"):
			return
		pronta = true
		if nome == "acorde_c":
			_mirar(bardo.NOTA_ALCANCE, true)
		elif nome == "acorde_e":
			_mirar(bardo.ONDA_ALCANCE)
	if nome == "" or not pronta or montado or escalando or corpo == null or corpo.coreo == null:
		_soltar_habilidade(acao, nome)  # sem movimento próprio; ou ainda não pode, e quem solta diz por quê
		return
	_anim_golpe(false, true, nome)
	var f: Dictionary = corpo.feito(nome)
	attack_cd = maxf(attack_cd, float(f["prox"]))
	_trava_t = maxf(_trava_t, float(f["acerto"]) + 0.1)
	if acao.begins_with("arma_") and weapon_id == HabArma.CETRO:
		_soltar_habilidade(acao)  # o orbe junta força pelo mesmo tempo do movimento (HabArma.PROFANO)
		return
	_golpe_pendente = true
	_golpe_id += 1
	var id := _golpe_id
	await get_tree().create_timer(float(f["acerto"]) - (HAB_ADIANTA_REDE if Rede.cliente() else 0.0), false).timeout
	if id != _golpe_id or not is_inside_tree():
		return
	_golpe_pendente = false
	if not dead:
		_soltar_habilidade(acao, nome)


## `nome` é o movimento que foi feito: o Bardo pode ter tocado só o acorde, sem a habilidade grande.
func _soltar_habilidade(acao: String, nome: String = "") -> void:
	if nome.begins_with("acorde_"):
		bardo.tocar(nome.right(1))
		return
	match acao:
		"arma_especial", "arma_suprema":
			usar_arma(acao == "arma_suprema")
		"skill":
			_use_skill()
		"skill2":
			_use_skill2()


func _habilidade_pronta(acao: String) -> bool:
	match acao:
		"arma_especial", "arma_suprema":
			return Game.WEAPONS[weapon_id].has("especial") and _disparo_pronto(acao)
		"skill":
			return skill_cd <= 0.0 and (oficio != "batedor" or not _alvos_da_funda().is_empty())
	return tem_q2() and skill2_cd <= 0.0


## A habilidade pedida no meio de um golpe sai assim que ele acerta.
func _passo_da_habilidade(delta: float, pode: bool) -> void:
	_quer_hab_t -= delta
	if _quer_hab_t <= 0.0 or not pode:
		_quer_hab = ""
		_depois_hab = ""
	elif _quer_hab != "" and not _golpe_pendente and _troca_t < 0.0 and carga < 0.0:
		usar_habilidade(_quer_hab)
		if _quer_hab == "" and _depois_hab != "":
			_quer_hab = _depois_hab
			_quer_hab_t = HAB_BUFFER
			_depois_hab = ""


## Para onde a mira aponta: analógico direito (parado, fica na última direção), cursor do mouse ou, no controle sem
## analógico, o inimigo mais alinhado; sem ninguém na frente, para onde se anda.
func _direcao_da_mira(dados: Dictionary, andar: Vector3, delta: float) -> Vector3:
	var joy := Input.get_vector("mira_esq", "mira_dir", "mira_cima", "mira_baixo") if InputMap.has_action("mira_esq") else Vector2.ZERO
	if joy.length() > 0.3:
		_mira_mouse = false
		_mira_no_analogico = true
		var para_joy := Vector3(joy.x, 0, joy.y).normalized()
		return _girar_para(para_joy, 18.0 * delta) if is_instance_valid(_mira_no) else para_joy
	if _mira_mouse:
		var para := _para_o_cursor(String(dados["forma"]) == "alvo")
		return para if para != Vector3.ZERO else facing
	if not is_instance_valid(_mira_no):
		_mira_no_analogico = false  # mira nova: a ajuda volta a valer
	if _mira_no_analogico:
		return facing
	var vivos: Array = inimigos().filter(func(e): return e.health > 0.0 and String(e.get("bicho")) != "foge")
	var frente := facing
	var perto := MiraDisparo.no_leque(vivos, global_position, frente, float(dados["alcance"]), 0.5, 1)
	if perto.is_empty() and andar.length() > 0.01:
		# só procura para onde se anda quando não há ninguém na mira: andar de lado não troca de alvo
		frente = andar.normalized()
		perto = MiraDisparo.no_leque(vivos, global_position, frente, float(dados["alcance"]), 0.5, 1)
	if not perto.is_empty():
		frente = ((perto[0].global_position - global_position) * Vector3(1, 0, 1)).normalized()
	return _girar_para(frente, 14.0 * delta) if is_instance_valid(_mira_no) else frente


## A que distância a mira de lugar ("alvo") cai: no cursor do mouse, no tanto que o analógico direito inclina (sem pular
## quando o dedo solta e ele volta ao meio) ou, no controle sem analógico, em cima do inimigo mais alinhado.
func _distancia_da_mira(dados: Dictionary, delta: float) -> float:
	var longe := float(dados["alcance"])
	var joy := Input.get_vector("mira_esq", "mira_dir", "mira_cima", "mira_baixo") if InputMap.has_action("mira_esq") else Vector2.ZERO
	if joy.length() > 0.3:
		var quer := clampf(joy.length(), 0.0, 1.0) * longe
		return move_toward(float(dados["dist"]), quer, 24.0 * delta) if is_instance_valid(_mira_no) else quer
	if _mira_mouse:
		return clampf(_ate_o_cursor(true).length(), 1.0, longe)
	if _mira_no_analogico:
		return float(dados["dist"])
	var vivos: Array = inimigos().filter(func(e): return e.health > 0.0 and String(e.get("bicho")) != "foge")
	var perto := MiraDisparo.no_leque(vivos, global_position, facing, longe + 2.0, 0.5, 1)
	return minf(Util.flat_dist(perto[0].global_position, global_position), longe) if not perto.is_empty() else Mago.R_PERTO


## O analógico direito já apontou nesta mira.
var _mira_no_analogico := false


func _girar_para(alvo: Vector3, passo: float) -> Vector3:
	return facing.rotated(Vector3.UP, clampf(facing.signed_angle_to(alvo, Vector3.UP), -passo, passo))


## Direção do jogador ao ponto do chão embaixo do cursor (zero se o cursor está em cima dele).
func _para_o_cursor(no_relevo: bool = false) -> Vector3:
	var para := _ate_o_cursor(no_relevo)
	return para.normalized() if para.length() > 0.3 else Vector3.ZERO


## Do jogador ao ponto embaixo do cursor, na altura do peito (assim o cursor em cima de um inimigo aponta para ele). Para a
## direção basta o plano dos pés de quem mira; `no_relevo` procura no chão de lá: na ladeira, a distância muda metros.
func _ate_o_cursor(no_relevo: bool = false) -> Vector3:
	if main == null or main.camera == null:
		return Vector3.ZERO
	var cam: Camera3D = main.camera
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) <= 0.01:
		return Vector3.ZERO
	var q := o + d * ((global_position.y + 0.8 - o.y) / d.y)
	if no_relevo and absf(global_position.y - main.altura(global_position)) < 1.2:
		for i in 3:
			q = o + d * ((main.altura(q) + 0.8 - o.y) / d.y)
	return (q - global_position) * Vector3(1, 0, 1)


func _input(event: InputEvent) -> void:
	if remoto:
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_mira_mouse = false
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		_mira_mouse = true
		if event is InputEventMouseButton:
			_clique_t = Time.get_ticks_msec() / 1000.0
	if event is InputEventMouseMotion and event.position.distance_to(_mouse_ult) > 2.0:
		_mouse_ult = event.position
		_mouse_t = Time.get_ticks_msec() / 1000.0


## Gira o corpo em direção a `facing` sem estalar (no golpe e no rolamento vira na hora).
func _virar_corpo(delta: float) -> void:
	var alvo := Util.yaw_for(facing)
	var vel_giro := GIRO_GOLPE if _golpe_pendente or dash_left > 0.0 else GIRO_VEL
	visual.rotation.y = rotate_toward(visual.rotation.y, alvo, vel_giro * delta)


## O golpe chega: dano, efeitos da arma e coleta em quem está dentro dele. `nome` = golpe do combo da arma
## (combos.gd); vazio é o golpe de sempre, e `forte` sem nome é o carregado que varre em volta. Nas armas de tiro
## ("forma": "tiro") quem leva o golpe até o alvo é o projétil (tiro.gd), que chama _acertar quando chega.
func _attack(forte: bool = false, so_dano: bool = false, nome: String = "") -> void:
	if nome == "" and Combos.de_tiro(arma_dos_golpes()):
		nome = Combos.nome(arma_dos_golpes(), 2 if forte else 0)
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var g: Dictionary = dados_do_tiro(nome) if Combos.eh_tiro(nome) else Combos.golpe(nome, forte)
	var tiro: bool = String(g["forma"]) == "tiro"
	var reach_max := alcance_da_mao() + float(g["alcance"])
	if not so_dano:
		# o golpe do convidado chega pela rede um pouco antes ou depois da hora: a diferença fica para o próximo
		attack_cd = _recarga_golpe(forte, nome) + (maxf(attack_cd, 0.0) if remoto else 0.0)
		# o convidado manda o golpe que fez pela rede (anim_atual); no anfitrião não precisa repetir
		if not remoto or corpo == null:
			_anim_golpe(forte)
		if nome == "":
			Fx.play("golpe", -6.0 if not forte else -1.0, 0.15)
	if corpo == null and not tiro:
		Combate.rastro(self, facing, reach_max, Combate.cor_da_arma(w, forte), forte)
	if forte and nome == "":
		Util.ring(main, global_position, Color(1.0, 0.6, 0.25), reach_max)
	# os bichos de enfeite são de cada computador: quem bateu acerta os seus
	if not remoto and not tiro and main != null and main.fauna_viva != null:
		main.fauna_viva.golpear(self, func(para: Vector3, raio: float) -> bool: return Combos.acerta(g, facing, para, raio, reach_max))
	if Rede.cliente():
		# o golpe é calculado pelo anfitrião; aqui só a animação, o som e a sensação do acerto
		Rede.acao.rpc_id(1, "atacar", [facing, forte, nome])
		if tiro:
			Tiro.soltar(self, nome, g, reach_max, forte, 0.0)  # sem dano: só o desenho, na hora do clique
			return
		var alvos_cli := _alvos_no_arco(reach_max, g)
		if not alvos_cli.is_empty():
			_sentir_golpe(forte)
			PaisagemSonora.acerto(alvos_cli, forte, global_position, false)
		return

	var dmg: float = mago.dano_da_arma() * damage_mult() * float(g["dano"]) * baluarte.contragolpe()
	if forte and (nome == "" or Combos.nivel(nome) == 2):
		dmg *= 1.0 + talento("carregado")
	var coleta0 := gather
	if forte:
		gather *= 2
	if tiro:
		Tiro.soltar(self, nome, g, reach_max, forte, dmg)
		_colher_de_perto(minf(reach_max, TIRO_COLHE), forte)
		gather = coleta0
		return
	var alvos: Array = []
	for t in Util.no_andar(global_position, get_tree().get_nodes_in_group("hittable")):
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		if Combos.acerta(g, facing, to, float(t.hit_radius), reach_max):
			alvos.append(t)
	var colheu := alvos.any(func(t): return t.is_in_group("recursos"))
	var hit_enemy := _acertar(alvos, dmg, g, forte)
	# árvores, pedras e sal do cenário (enfeites do mapa) também dão o recurso
	if not colheu and not hit_enemy and main != null and main.coleta != null:
		main.coleta.golpe(self, reach_max, forte)
	gather = coleta0


## Um golpe da arma chegou nestes `alvos`: dano, passiva da arma, Suprema e a sensação do acerto. É o mesmo caminho para
## o corpo a corpo (_attack) e para o projétil (tiro.gd). Só no anfitrião ou solo. `el`: elemento, quando não é o da arma
## na mão. `op`, do projétil: "segue" = o mesmo golpe já acertou antes (não enche a Suprema outra vez), "quieto" = foi
## agora mesmo (sem outro tremor e outro som), "extra" = já atravessou alguém, "fracao" = parte do dano, "onde" = onde
## bateu. Devolve true se acertou algum inimigo.
func _acertar(alvos: Array, dmg: float, g: Dictionary, forte: bool, el: String = "", op: Dictionary = {}) -> bool:
	# a flecha chega depois de trocar de arma: vale o elemento da que atirou, sem a passiva da que está na mão
	var trocou: bool = op.has("arma") and String(op["arma"]) != weapon_id
	var na_mao := "" if trocou else weapon_id
	if trocou and el == "":
		el = Elementos.da_arma(String(op["arma"]))
	var acertos: Array = []
	for t in alvos:
		if not is_instance_valid(t):
			continue
		var golpe := dmg * float(op.get("fracao", 1.0))
		var inimigo: bool = t.is_in_group("enemies")
		# o golpe normal pega cheio no primeiro inimigo e mais fraco nos outros do arco
		if inimigo and not forte and talento("arco_cheio") <= 0.0 and (not acertos.is_empty() or bool(op.get("extra", false))):
			golpe *= DANO_EXTRA
		if inimigo:
			if na_mao == "martelo_pedra":
				t.burn(3.0, self)
				HabArma.visual(main, ["chama", t.global_position, 1.0, Color(1.0, 0.5, 0.18), 3.0], true)
			elif na_mao == "machado_pedra" and randf() < 0.12:
				t.stun(0.4)
				HabArma.visual(main, ["tonto", t.global_position, 1.0, Color(0.8, 0.8, 0.85), 0.6], true)
			elif na_mao == "cetro_brasa_negra":
				t.burn(2.0, self)
				HabArma.visual(main, ["chama_profana", t.global_position, 1.0, Game.WEAPONS[weapon_id]["cor"], 2.0], true)
			elif na_mao == "lanca_sal":
				t.lentidao(1.5, 0.7)
				HabArma.visual(main, ["sal", t.global_position, 1.0, Color(0.95, 0.8, 0.88), 0.0], true)
			golpe = (golpe if trocou else _habilidade_antes(t, golpe)) * _critico(t)
			acertos.append(t)
		if inimigo and el != "":
			t.take_hit(golpe, self, el)
		else:
			t.take_hit(golpe, self)
		if float(g["tonto"]) > 0.0 and is_instance_valid(t) and inimigo:
			t.stun(float(g["tonto"]))
	if acertos.is_empty():
		return false
	if not bool(op.get("quieto", false)):
		var onde: Vector3 = op.get("onde", global_position)
		if remoto:
			Fx.play_em("impacto", onde, 0.0)
		else:
			Fx.play("impacto", -3.0 if forte else -8.0)
		PaisagemSonora.acerto(acertos, forte, onde, remoto)
		if not remoto:
			_sentir_golpe(forte)
	var conta: bool = not trocou and not bool(op.get("segue", false))
	if conta:
		_habilidade_depois(acertos, dmg)
	baluarte.acertou(acertos, dmg)
	if conta and Game.WEAPONS[weapon_id].has("suprema"):
		furia = mini(Game.SUPREMA_GOLPES, furia + (2 if forte else 1))
	return true


## Arma de tiro também junta material: o que estiver a até `alcance` metros na frente leva um golpe comum.
func _colher_de_perto(alcance: float, forte: bool) -> void:
	for t in Util.no_andar(global_position, get_tree().get_nodes_in_group("recursos")):
		var to: Vector3 = (t.global_position - global_position) * Vector3(1, 0, 1)
		if t.is_in_group("hittable") and Combos.acerta(Combos.SEM_NOME, facing, to, float(t.hit_radius), alcance):
			t.take_hit(0.0, self)
			return
	if main != null and main.coleta != null:
		main.coleta.golpe(self, alcance, forte)


## De que arma são os golpes que o corpo faz: a da mão. Uma classe pode usar os de outra (o Mago com o cetro atira).
func arma_dos_golpes() -> String:
	return Mago.CETRO_COMO if weapon_id == Mago.CETRO and mago.eh() else weapon_id


## Até onde vai o golpe comum do que está na mão (m).
func alcance_da_mao() -> float:
	return float(Game.WEAPONS[arma_dos_golpes()]["alcance"])


## Elemento do que esta mão causa (Elementos.do_golpe): o da arma, ou o da vez para o Mago que atira.
func elemento_da_mao() -> String:
	return mago.elemento() if mago.atira() else Elementos.da_arma(weapon_id)


## Os números do golpe de tiro `nome` (combos.gd), já com o que a classe e a árvore mudam. É sempre uma cópia.
func dados_do_tiro(nome: String) -> Dictionary:
	var g: Dictionary = Combos.golpe(nome).duplicate()
	if mago.atira():
		mago.no_tiro(g, nome)
	return g


## Mago: fogo, gelo e raio dele fazem efeito mais depressa (estados_elementais.gd).
func forca_elemental(el: String) -> float:
	return mago.forca_elemental(el)


## Inimigos no alcance e na frente do golpe (o convidado usa para sentir o acerto na hora).
func _alvos_no_arco(reach_max: float, g: Dictionary) -> Array:
	var l: Array = []
	for t in Util.no_andar(global_position, inimigos()):
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		if Combos.acerta(g, facing, to, float(t.hit_radius), reach_max):
			l.append(t)
	return l


## Sensação do acerto para quem bateu: tremor, pausa curta na própria animação e um tranco na câmera.
func _sentir_golpe(forte: bool) -> void:
	if weapon_id == "bastao_andarilho":
		estrada_left = ArmasDeClasse.ESTRADA_TEMPO
	Fx.shake(0.4 if forte else 0.15)
	Fx.pausa_acerto([modelo], 0.11 if forte else 0.06)
	if Rede.cliente():
		Fx.play("impacto", -3.0 if forte else -8.0)
	if main != null and main.camera != null:
		var cam: Camera3D = main.camera
		var ativo = cam.get_meta("fov_tw") if cam.has_meta("fov_tw") else null
		if ativo != null and ativo is Tween and ativo.is_valid() and ativo.is_running():
			return
		var fov0: float = cam.fov
		var tw := cam.create_tween()
		cam.set_meta("fov_tw", tw)
		tw.tween_property(cam, "fov", fov0 - (2.5 if forte else 1.2), 0.04)
		tw.tween_property(cam, "fov", fov0, 0.16)


## Habilidades das armas raras e lendárias que mexem no golpe em cada alvo. Devolve o dano final.
func _habilidade_antes(alvo: Node3D, dmg: float) -> float:
	match weapon_id:
		"racha_nevoa":
			if randf() < 0.25:
				alvo.stun(1.2)
				HabArma.visual(main, ["gelo", alvo.global_position, 1.0, Color(0.55, 0.8, 1.0), 1.2], true)
		"tenaz_carapacu":
			alvo.mark(4.0)
		"lamina_sino":
			if randf() < 0.2:
				Fx.float_text(alvo.global_position, "Crítico!", Color(1.0, 0.7, 0.2))
				HabArma.visual(main, ["critico", alvo.global_position, 1.0, Color(1.0, 0.6, 0.2), 0.0], true)
				return dmg * 2.0
		"fuso_cinza":
			receber_cura(dmg * 0.15)
			HabArma.visual(main, ["fio", alvo.global_position, 1.0, Color(0.7, 0.45, 1.0), 0.0, global_position], true)
		_:
			return ArmasDeClasse.antes(self, alvo, dmg) if ArmasDeClasse.eh(weapon_id) else ArmasElementais.antes(self, alvo, dmg)
	return dmg


## Golpe crítico, com o dobro do dano: a chance da Espada de Vigia mais a da árvore. A Lâmina do Primeiro Sino
## sorteia a dela em _habilidade_antes.
func _critico(alvo: Node3D) -> float:
	var chance := (0.1 if weapon_id == "espada_vigia" else 0.0) + talento("critico")
	if chance <= 0.0 or randf() >= chance:
		return 1.0
	Fx.float_text(alvo.global_position, "Crítico!", Color(1.0, 0.7, 0.2))
	HabArma.visual(main, ["critico", alvo.global_position, 1.0, Color(1.0, 0.75, 0.4), 0.0], true)
	return 2.0


## Habilidades que agem depois do golpe (ondas, respingos, badaladas).
func _habilidade_depois(acertos: Array, dmg: float) -> void:
	match weapon_id:
		"lanca_mare":
			_onda_de_sal(dmg * 0.6, acertos)
		"malho_lodo":
			for alvo in acertos:
				if not is_instance_valid(alvo):
					continue
				var centro: Vector3 = alvo.global_position
				HabArma.visual(main, ["respingo", centro, 2.8, Color(0.6, 0.4, 0.2), 0.0], true)
				for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
					if e != alvo and Util.flat_dist(e.global_position, centro) - float(e.hit_radius) < 2.8:
						e.take_hit(dmg * 0.5, self)
		"espada_sal":
			hit_count += 1
			if hit_count % 4 == 0 and is_instance_valid(acertos[0]):
				var onde: Vector3 = acertos[0].global_position
				HabArma.visual(main, ["estilhacos", onde, 3.0, Color(0.8, 0.93, 1.0), 0.0], true)
				for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
					if Util.flat_dist(e.global_position, onde) - float(e.hit_radius) < 3.0:
						e.lentidao(2.0, 0.6)
						e.take_hit(dmg * 0.5, self)
		"cajado_triade":
			hit_count += 1
			if hit_count % TRIADE_GOLPES == 0 and is_instance_valid(acertos[0]):
				_centelha(acertos[0], acertos, dmg * TRIADE_DANO)
		"maca_fonte":
			golpes_fonte += 1
			if golpes_fonte >= 4 and not (minha_fonte != null and is_instance_valid(minha_fonte)):
				golpes_fonte = 0
				minha_fonte = HabArma.fonte(main, global_position, 4.5, 5.0, 7.0, 0.0, self)
		"badalo_arauto":
			hit_count += 1
			if hit_count % 5 == 0:
				HabArma.visual(main, ["badalada", global_position, 4.5, Color(1.0, 0.78, 0.3), 0.0], true)
				for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
					if Util.flat_dist(e.global_position, global_position) - float(e.hit_radius) < 4.5:
						e.take_hit(30.0 * damage_mult(), self)
						if is_instance_valid(e):
							e.stun(1.5)
							HabArma.visual(main, ["tonto", e.global_position, 1.0, Color(1.0, 0.78, 0.3), 1.5], true)
		_:
			if ArmasDeClasse.eh(weapon_id):
				ArmasDeClasse.depois(self, acertos, dmg)
			else:
				ArmasElementais.depois(self, acertos, dmg)


## Cajado da Tríade: a cada tantos golpes, uma centelha pula do primeiro alvo para o vizinho mais perto.
const TRIADE_GOLPES := 3
const TRIADE_PULO := 6.0
const TRIADE_DANO := 0.6


func _centelha(de: Node3D, ja_feridos: Array, dmg: float) -> void:
	var melhor: Node3D = null
	var md := TRIADE_PULO
	for e in Util.no_andar(de.global_position, get_tree().get_nodes_in_group("enemies")):
		var d: float = Util.flat_dist(e.global_position, de.global_position) - float(e.hit_radius)
		if d < md and e.health > 0.0 and not e in ja_feridos:
			md = d
			melhor = e
	if melhor == null:
		return
	HabArma.visual(main, ["centelha", de.global_position, 1.0, Elementos.cor(elemento_da_mao()), 0.0, melhor.global_position, elemento_da_mao()], true)
	melhor.take_hit(dmg, self)


## Lança Maré-de-Sal: uma onda corre 7 m para a frente e fere quem estiver na linha.
func _onda_de_sal(dmg: float, ja_feridos: Array) -> void:
	HabArma.visual(main, ["onda_sal", global_position, 7.0, Color(0.45, 0.8, 1.0), 0.0, facing], true)
	for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
		if e in ja_feridos:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var ao_longo := to.dot(facing)
		if ao_longo < 0.0 or ao_longo > 7.0 + float(e.hit_radius):
			continue
		if (to - facing * ao_longo).length() < 0.8 + float(e.hit_radius):
			e.take_hit(dmg, self)


## O escudo do Baluarte está no braço (arma de uma mão)?
func tem_escudo() -> bool:
	return baluarte.tem_escudo()


## Multiplicador de dano (o sino do Sineiro aumenta).
func damage_mult() -> float:
	var m := BELL_BUFF if buff_left > 0.0 else 1.0
	if blessing_day == main.day:
		m *= 1.25
	if main.tem_bencao("lamina_benta"):
		m *= 1.15
	if refeicao == "espeto":
		m *= 1.2
	elif refeicao == "refresco":
		m *= 1.15
	m *= 1.0 + talento("dano")
	if revide_left > 0.0:
		m *= 1.0 + talento("revide")
	if abates_left > 0.0:
		m *= 1.0 + talento("furia_abate") * abates_seguidos
	if pouso_left > 0.0:
		m *= 1.0 + talento("pouso_dano")
	if refrao_guerra_left > 0.0:
		m *= 1.15
	if hino_left > 0.0:
		m *= 1.2
	m *= baluarte.forca() * bardo.forca()
	if talento("defensor") > 0.0 and dentro_da_vila():
		m *= 1.0 + talento("defensor")
	if perto_de_bardo():
		m *= TOADA_DANO
	return m


## Lento (lama, golpe que prende): quanto da velocidade sobra. A Lodinha corta a lentidão pela metade (pets.gd).
func vel_lento() -> float:
	return main.pets.vel_lento(self) if main != null and main.get("pets") != null else 0.5


## Bardo: algum bardo (outro jogador ou você mesmo) está perto?
func perto_de_bardo() -> bool:
	for p in get_tree().get_nodes_in_group("players"):
		if p.oficio == "bardo" and not p.dead and Util.flat_dist(p.global_position, global_position) < TOADA_RAIO:
			return true
	return false


## Bardo cantando: a cada pouco, embala quem está em volta (quem calcula é o anfitrião).
func _cantar(delta: float) -> void:
	if cantando_left <= 0.0:
		mostrar_notas(false)
		return
	cantando_left -= delta
	_cancao_tick -= delta
	if _cancao_tick > 0.0:
		return
	_cancao_tick = 0.4
	var cura := CANCAO_CURA + talento("cancao_cura")
	var hino := talento("hino") > 0.0
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < raio_cancao():
			p.cancao_cura = maxf(p.cancao_cura, cura) if p.cancao_left > 0.0 else cura
			p.cancao_left = maxf(p.cancao_left, 0.7)
			if hino:
				p.hino_left = 0.7
	if hino:
		for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
			if Util.flat_dist(e.global_position, global_position) - float(e.hit_radius) < raio_cancao():
				e.lentidao(0.7, 0.7)


func raio_cancao() -> float:
	return CANCAO_RAIO + talento("cancao_raio")


## Bardo: a pauta no chão e as notas enquanto ele canta. Cada máquina desenha a sua, pelo tempo que falta.
var _pauta_ate := 0


func mostrar_notas(ligar: bool) -> void:
	var agora := Time.get_ticks_msec()
	if ligar:
		var ate := agora + int(cantando_left * 1000.0)
		if ate > _pauta_ate + 1000:
			_pauta_ate = ate
			HabArma.visual(main, ["cancao", global_position, raio_cancao(), Color.WHITE, cantando_left])
	elif _pauta_ate > agora:
		_pauta_ate = 0
		VfxHabilidades.calar(self)


## Caçador: arma um laço na frente; com mais de LACOS_MAX, o mais velho se solta.
func _armar_laco() -> void:
	if not main.try_build("laco", global_position + facing * 1.8, facing, self, true):
		return
	skill_cd = recarga_habilidade()
	var meus: Array = []
	for t in get_tree().get_nodes_in_group("traps"):
		if t.kind != "laco":
			continue
		if not t.has_meta("dono"):
			t.set_meta("dono", peer_id)
			t.set_meta("quando", Time.get_ticks_msec())
		if int(t.get_meta("dono")) == peer_id:
			meus.append(t)
	meus.sort_custom(func(a, b): return int(a.get_meta("quando")) < int(b.get_meta("quando")))
	while meus.size() > LACOS_MAX + int(talento("lacos")):
		var velho = meus.pop_front()
		velho.remove_from_group("traps")
		velho.queue_free()
	_efeito("laco", global_position + facing * 1.8, 1.0)


## Soma de um efeito da árvore de habilidades do ofício atual.
func talento(chave: String) -> float:
	# somar a árvore a cada golpe sairia caro: a soma fica guardada até a árvore ou o ofício mudar
	var agora := hash([oficio, arvore])
	if agora != _talentos_de:
		_talentos_de = agora
		_talentos.clear()
	if not _talentos.has(chave):
		_talentos[chave] = Progressao.mod(oficio, arvore, chave)
	return _talentos[chave]


## Dentro da muralha (a Fenda fica fora do mapa e não conta).
func dentro_da_vila() -> bool:
	return main != null and Util.flat_dist(global_position, Vector3.ZERO) < main.MURO_RAIO and not main.masmorra.dentro(global_position)


## Contadores dos nós 6 a 10 da árvore.
func _tempo_da_arvore(delta: float) -> void:
	revide_left -= delta
	folego_cd -= delta
	abates_left -= delta
	if abates_left <= 0.0:
		abates_seguidos = 0
	pouso_left -= delta
	escudo_left -= delta
	refrao_guerra_left -= delta
	hino_left -= delta
	baluarte.contar(delta)
	bardo.contar(delta)
	mago.contar(delta)
	if pele_left > 0.0:
		pele_left -= delta
		if pele_left <= 0.0 and talento("pele_onda") > 0.0:
			_onda_de_choque()


## Dano a mais conforme o estado do inimigo (chamado por enemy.take_hit).
func bonus_no_alvo(e) -> float:
	var m := 1.0
	if e.eh_chefe():
		m *= 1.0 + talento("dano_chefe")
	if e.mark_left > 0.0:
		m *= 1.0 + talento("dano_marcado")
	if e.stun_left > 0.0:
		m *= 1.0 + talento("dano_tonto") + ((0.3 + talento("presa")) if oficio == "cacador" else 0.0)
	if males.has("terra"):
		m *= EstadosElementais.JOGADOR_CAUSA
	return m


## Este jogador derrubou um monstro com um golpe do elemento `el` (chamado por enemy.take_hit, antes de ele sumir).
func derrubou(e, el: String = "") -> void:
	if talento("furia_abate") > 0.0:
		abates_seguidos = mini(ABATES_MAX, abates_seguidos + 1)
		abates_left = ABATES_TEMPO
		Fx.float_text(global_position + Vector3(0, 2.2, 0), "Fúria x%d" % abates_seguidos, Color(1.0, 0.5, 0.25))
	if e.mark_left > 0.0 and talento("dano_marcado") > 0.0:
		skill_cd = 0.0
	if pouso_left > 0.0 and talento("salto_volta") > 0.0:
		adiantar_r(skill2_cd)
	if e.stun_left > 0.0:
		adiantar_r(talento("rede_adianta"))
	mago.derrubou(e, el)


func adiantar_r(s: float) -> void:
	if skill2_cd > 0.0:
		skill2_cd = maxf(0.0, skill2_cd - s)


func tem_q2() -> bool:
	return Progressao.tem_q2(oficio, arvore)


func recarga_q2() -> float:
	return float(Progressao.RECARGA_Q2.get(oficio, 20.0)) * maxf(0.3, 1.0 + talento("recarga2"))


func recarga_habilidade() -> float:
	return float(Game.OFICIOS[oficio]["recarga"]) * maxf(0.3, 1.0 + talento("recarga"))


## Recarga da Suprema (true) ou da Especial (false) da arma na mão.
func recarga_da_arma(forte: bool) -> float:
	return float(Game.WEAPONS[weapon_id]["suprema" if forte else "especial"]["recarga"])


## Especial (forte = false) ou Suprema (forte = true) da arma lendária na mão, na hora. Pelo controle ela vem com o
## movimento do corpo: usar_habilidade.
func usar_arma(forte: bool) -> void:
	var w: Dictionary = Game.WEAPONS.get(weapon_id, {})
	if not w.has("especial"):
		main.hud.toast("Só as armas lendárias têm Especial ({arma_especial}) e Suprema ({arma_suprema}).")
		return
	var falta := suprema_cd if forte else arma_cd
	if falta > 0.0:
		main.hud.toast("%s: pronta em %d s." % [w["suprema" if forte else "especial"]["nome"], int(ceil(falta))])
		return
	if forte and furia < Game.SUPREMA_GOLPES:
		main.hud.toast("%s: faltam %d golpes." % [w["suprema"]["nome"], Game.SUPREMA_GOLPES - furia])
		return
	if Rede.cliente():
		ArmasElementais.levar(self, forte)
		# a conta de verdade é a do anfitrião e chega na foto lenta: até lá não dá para apertar de novo
		if forte:
			furia = 0
			suprema_cd = recarga_da_arma(true)
		else:
			arma_cd = recarga_da_arma(false)
		arma_rede = 0.6
		Rede.acao.rpc_id(1, "arma_hab", [forte, facing])
		return
	HabArma.usar(self, forte)


func skill_ready() -> bool:
	return skill_cd <= 0.0


## O efeito de uma habilidade deste jogador em todas as máquinas (vfx_habilidades.gd). Só anfitrião ou solo.
func _efeito(tipo: String, onde: Vector3, raio: float, dur: float = 0.0, extra: Array = []) -> void:
	onde.y = main.altura(onde) if absf(onde.y - main.altura(onde)) < 0.6 else onde.y
	HabArma.visual(main, [tipo, onde, raio, Color.WHITE, dur] + extra, true)


func _use_skill() -> void:
	if skill_cd > 0.0:
		main.hud.toast("Habilidade recarregando: %ds." % int(ceil(skill_cd)))
		return
	if Rede.cliente():
		# o efeito é do anfitrião; correr sobre a névoa é movimento, então acontece aqui também
		if oficio == "andarilho":
			mist_left = MIST_TIME + talento("nevoa_tempo")
		if oficio == "batedor":
			if _alvos_da_funda().is_empty():
				main.hud.toast("Nenhum Enfumado na sua frente.")
				return
		if oficio == "baluarte":
			baluarte.investir()
		if mago.eh():
			mago.lancar()
		skill_cd = recarga_habilidade()
		skill_rede = 0.6
		Rede.acao.rpc_id(1, "habilidade", [facing])
		if bardo.eh():
			bardo.somar("e")
		return
	if oficio == "fundidor":
		skill_cd = recarga_habilidade()
		_onda_de_choque()
	elif oficio == "armadilheiro":
		var frente := global_position + facing * 1.8
		if talento("armadilha_dupla") > 0.0:
			var lado := Vector3(-facing.z, 0, facing.x) * 0.85
			for onde in [frente - lado, frente + lado]:
				if main.try_build("armadilha", onde, facing, self, true):
					skill_cd = recarga_habilidade()
					_efeito("armar", onde, 1.0)
		elif main.try_build("armadilha", frente, facing, self, true):
			skill_cd = recarga_habilidade()
			_efeito("armar", frente, 1.0)
	elif oficio == "cacador":
		_armar_laco()
	elif oficio == "bardo":
		skill_cd = recarga_habilidade()
		cantando_left = CANCAO_TEMPO
		_cancao_tick = 0.0
		mostrar_notas(true)
		bardo.somar("e")
	elif oficio == "batedor":
		_sling()
	elif oficio == "curandeira":
		skill_cd = recarga_habilidade()
		var circle = SaltCircle.new()
		circle.main = main
		circle.radius = SALT_RADIUS + talento("sal_raio")
		circle.duration = SALT_TIME + talento("sal_tempo")
		main.add_child(circle)
		circle.global_position = global_position  # no andar de quem o fez: na Fenda e nas Arenas ele também vale
		_efeito("circulo_sal", global_position, circle.radius, circle.duration)
	elif oficio == "andarilho":
		skill_cd = recarga_habilidade()
		mist_left = MIST_TIME + talento("nevoa_tempo")
		_efeito("nevoa", global_position, 1.0, mist_left)
	elif oficio == "sineiro":
		skill_cd = recarga_habilidade()
		var raio := BELL_RADIUS + talento("sino_raio")
		var tempo := BELL_TIME + talento("sino_tempo")
		var badalada := talento("badalada")
		_efeito("badalada_classe", global_position, raio, tempo, [raio if badalada > 0.0 else 5.0, 2.0 if badalada > 0.0 else 0.8])
		for p in get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, global_position) < raio:
				p.buff_left = tempo
				if badalada > 0.0 and not p.dead:
					p.curar(0.15)
		for s in get_tree().get_nodes_in_group("structures"):
			if Util.flat_dist(s.global_position, global_position) < raio and "buff_left" in s:
				s.buff_left = tempo
		for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
			if Util.flat_dist(e.global_position, global_position) < (raio if badalada > 0.0 else 5.0):
				e.stun(2.0 if badalada > 0.0 else 0.8, "sineiro")
				if badalada > 0.0:
					e.take_hit(badalada, self)
	elif oficio == "baluarte":
		skill_cd = recarga_habilidade()
		if not remoto:
			baluarte.investir()
		baluarte.atropelar()
	elif mago.eh():
		skill_cd = recarga_habilidade()
		mago.lancar()


## Fundidor: a onda de choque (Q, e o fim da Pele de Bigorna com Colosso de Ferro).
func _onda_de_choque() -> void:
	var raio := SHOCK_RADIUS + talento("onda_raio")
	_efeito("onda_choque", global_position, raio, SHOCK_STUN + talento("onda_tonto"))
	for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
		var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
		if d < raio:
			e.take_hit(SHOCK_DAMAGE * (1.0 + talento("onda_dano")), self)
			e.stun(SHOCK_STUN + talento("onda_tonto"), "fundidor")


## Cura uma fração da vida máxima na hora (no frio/calor sem traje ninguém se cura).
func curar(fracao: float) -> void:
	receber_cura(max_health * fracao)


## Toda cura passa por aqui: no frio ou no calor sem o traje nenhuma pega, e a sombra corta pela metade. Devolve se pegou.
func receber_cura(valor: float) -> bool:
	if dead or main.sem_cura_clima(self):
		return false
	if males.has("sombra"):
		valor *= EstadosElementais.JOGADOR_CURA
	health = minf(max_health, health + valor)
	return true


func _alvos_da_funda() -> Array:
	return MiraDisparo.prever(inimigos(), global_position, facing, dados_da_mira("skill"))["alvos"]


## Quanto a pedra da funda voa e quanto as da Chuva de Pedras demoram para cair (s).
const FUNDA_VOO := 0.15
const CHUVA_QUEDA := 0.19


## Batedor: funda no Enfumado mais alinhado com a mira, dentro de um leque à frente.
func _sling() -> void:
	var alvos := _alvos_da_funda()
	if alvos.is_empty():
		if not remoto:
			main.hud.toast("Nenhum Enfumado na sua frente.")
		return
	var best: Node3D = alvos[0]
	skill_cd = recarga_habilidade()
	_efeito("funda", global_position + Vector3(0, 1.3, 0), 1.0, FUNDA_VOO, [best.global_position + Vector3(0, 1.0, 0)])
	get_tree().create_timer(FUNDA_VOO, false).timeout.connect(_sling_hit.bind(best))


func _sling_hit(target) -> void:
	if is_instance_valid(target):
		var centro: Vector3 = target.global_position
		target.mark(MARK_TIME + talento("marca_tempo"))
		target.take_hit(SLING_DAMAGE * damage_mult(), self)
		Fx.play("impacto")
		if talento("funda_dupla") > 0.0:
			var outro: Node3D = null
			var perto := 5.0
			for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
				var d := Util.flat_dist(e.global_position, centro)
				if e != target and d < perto:
					perto = d
					outro = e
			if outro != null:
				outro.mark(MARK_TIME + talento("marca_tempo"))
				_efeito("funda", centro + Vector3(0, 1.0, 0), 1.0, 0.08, [outro.global_position + Vector3(0, 1.0, 0)])  # a pedra ricocheteia
				outro.take_hit(SLING_DAMAGE * 0.5 * damage_mult(), self)


const FRASCO_CURA := 0.4
const FRASCO_INTERVALO := 1.5


func frasco_max() -> int:
	var nv: int = main.bell.level if main != null and is_instance_valid(main.bell) else 1
	return 2 + nv + int(talento("frasco"))


## Bebe uma carga do Frasco de Brasa: cura 40% da vida na hora.
func usar_frasco() -> void:
	if dead:
		return
	if frasco <= 0:
		main.hud.toast("Frasco de Brasa vazio. Ele enche de novo perto do Sino-Brasa.")
		return
	if frasco_cd > 0.0:
		return
	if health >= max_health - 0.5:
		main.hud.toast("Você já está com a vida cheia.")
		return
	if main.sem_cura_clima(self):
		main.hud.toast("Sem o traje deste clima, o frasco não cura. Guarde a carga.")
		return
	frasco_cd = FRASCO_INTERVALO
	gesto("beber")
	if Rede.cliente():
		frasco -= 1
		Rede.acao.rpc_id(1, "frasco", [])
		return
	beber_frasco()


## Anfitrião ou solo: a cura do frasco.
func beber_frasco() -> void:
	if frasco <= 0 or dead or main.sem_cura_clima(self):
		return
	frasco -= 1
	health = minf(max_health, health + max_health * (FRASCO_CURA + talento("frasco_cura")))
	if corpo != null and corpo.acao == "beber":
		# a cura vale já; o brilho sai no primeiro gole
		await get_tree().create_timer(0.42, false).timeout
		if dead or not is_inside_tree():
			return
	_efeito("brilho_cura", global_position, 1.0)


## R: segunda habilidade do ofício (liberada na árvore de habilidades).
func _use_skill2() -> void:
	if not tem_q2():
		main.hud.toast("Segunda habilidade: aprenda %s na árvore ({arvore})." % Progressao.NOME_Q2.get(oficio, "o 3º nó do galho da Classe"))
		return
	if skill2_cd > 0.0:
		main.hud.toast("%s recarregando: %s." % [Progressao.NOME_Q2.get(oficio, "R"), Detalhe.relogio(skill2_cd)])
		return
	if Rede.cliente():
		# o salto é movimento: acontece aqui; o efeito em volta é do anfitrião
		if oficio == "andarilho":
			_saltar()
		skill2_cd = recarga_q2()
		skill2_rede = 0.6
		Rede.acao.rpc_id(1, "habilidade2", [facing, mago.mira_dist] if mago.eh() else [facing])
		if bardo.eh():
			bardo.somar("d")
		return
	efeito_q2()


## Anfitrião ou solo: o efeito da segunda habilidade (para um convidado, depois que ele saltou lá).
func efeito_q2() -> void:
	if oficio == "armadilheiro":
		if not main.erguer_torre_de_bolso(self):
			return  # não coube: a recarga não corre (a do convidado volta com a próxima fotografia)
	skill2_cd = recarga_q2()
	match oficio:
		"fundidor":
			protecao = maxf(protecao, 0.4)
			pele_left = 6.0 + talento("pele_tempo")
			protecao_left = pele_left
			buff_left = maxf(buff_left, pele_left)
			if talento("escudo_grupo") > 0.0:
				for p in get_tree().get_nodes_in_group("players"):
					if p != self and not p.dead and Util.flat_dist(p.global_position, global_position) < 6.0:
						p.escudo_left = maxf(p.escudo_left, 6.0)
			_efeito("pele_bigorna", global_position, 6.0 if talento("escudo_grupo") > 0.0 else 1.8, pele_left)
		"batedor":
			var alvos: Array = MiraDisparo.prever(inimigos(), global_position, facing, _dados_da_chuva())["alvos"]
			_efeito("chuva_pedras", global_position, 1.0, CHUVA_QUEDA, [alvos.map(func(e): return e.global_position), facing])
			get_tree().create_timer(CHUVA_QUEDA, false).timeout.connect(_cai_a_chuva.bind(alvos))
		"curandeira":
			var alcance := 9.0 + talento("socorro_raio")
			_efeito("socorro", global_position, alcance)
			for p in get_tree().get_nodes_in_group("players"):
				if Util.flat_dist(p.global_position, global_position) >= alcance:
					continue
				if p.dead and p != self and talento("milagre") > 0.0:
					main.levantar_caido(self, p)
				elif not p.dead:
					p.escudo_left = maxf(p.escudo_left, talento("socorro_escudo"))
					p.receber_cura(p.max_health * 0.35)
					p.slow_left = 0.0
					p.confused_left = 0.0
		"andarilho":
			_efeito("salto", global_position, 1.0)
			var queda := global_position + facing * 7.0
			if not remoto:
				_saltar()
			# o golpe é onde ele cai, na hora em que cai
			get_tree().create_timer(SALTO_DUR, false).timeout.connect(_pousar.bind(queda))
		"sineiro":
			var feitos: Array = []
			for s in get_tree().get_nodes_in_group("village"):
				if not "max_health" in s or not "health" in s:
					continue
				if float(s.health) <= 0.0 or Util.flat_dist(s.global_position, global_position) > 10.0:
					continue
				s.health = minf(float(s.max_health), float(s.health) + float(s.max_health) * (0.3 + talento("reparo")))
				if talento("reparo_escudo") > 0.0:
					s.set_meta("dobre_ate", Time.get_ticks_msec() + int(talento("reparo_escudo") * 1000.0))
				feitos.append(s.global_position)
			_efeito("reparo", global_position, 10.0, 0.0, [feitos])
		"armadilheiro":
			_efeito("torre", global_position + facing * 2.6, 2.0)
		"bardo":
			_efeito("refrao", global_position, 9.0, 6.0 + talento("refrao_tempo"))
			for p in get_tree().get_nodes_in_group("players"):
				if not p.dead and Util.flat_dist(p.global_position, global_position) < 9.0:
					p.protecao = maxf(p.protecao, 0.3)
					p.protecao_left = maxf(p.protecao_left, 6.0 + talento("refrao_tempo"))
					if talento("refrao_dano") > 0.0:
						p.refrao_guerra_left = 6.0 + talento("refrao_tempo")
					p.slow_left = 0.0
					p.confused_left = 0.0
			bardo.somar("d")
		"cacador":
			var rede := 7.0 + talento("rede_raio")
			_efeito("rede", global_position, rede, 2.0)
			for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
				if Util.flat_dist(e.global_position, global_position) < rede + float(e.hit_radius):
					e.stun(2.0, "cacador")
					e.mark(4.0)
					if talento("rede_dano") > 0.0:
						e.take_hit(talento("rede_dano"), self)
		"baluarte":
			baluarte.erguer()
		"mago":
			mago.conjurar_r()


## Batedor: as pedras da chuva chegam ao chão.
func _cai_a_chuva(alvos: Array) -> void:
	for e in alvos:
		if not is_instance_valid(e) or e.health <= 0.0:
			continue
		e.mark(MARK_TIME + talento("marca_tempo"))
		if talento("chuva_lenta") > 0.0:
			e.lentidao(talento("chuva_lenta"), 0.7)
		e.take_hit(SLING_DAMAGE * 0.8 * damage_mult(), self)


## Andarilho: o pouso do Salto de Névoa fere e atordoa em volta.
func _pousar(onde: Vector3) -> void:
	if dead or not is_inside_tree():
		return
	onde = global_position if main.masmorra.dentro(global_position) else Vector3(onde.x, main.altura(onde), onde.z)
	pouso_left = POUSO_TEMPO
	var raio := 3.5 + talento("pouso_raio")
	_efeito("pouso", onde, raio, 1.5)
	for e in Util.no_andar(global_position, get_tree().get_nodes_in_group("enemies")):
		if Util.flat_dist(e.global_position, onde) < raio + float(e.hit_radius):
			e.stun(1.5, "andarilho")
			e.take_hit(SHOCK_DAMAGE * (1.0 + talento("pouso_fere")) * damage_mult(), self)


## Andarilho: salta 7 m para a frente (para onde estiver olhando), num arco de SALTO_DUR segundos com a
## animação de correr e pular.
func _saltar() -> void:
	_cancelar_golpe()  # o salto pedido no meio do combo não sai na pose do golpe
	var destino := _onde_pousa()
	_salto_de = global_position
	_salto_para = destino
	_salto_t = SALTO_DUR
	velocity = Vector3.ZERO
	_mov("salto")


## Onde o salto termina. Na Fenda e nas Arenas (embaixo do mapa) o chão é o da caverna e a parede segura.
func _onde_pousa() -> Vector3:
	var destino := global_position + facing * 7.0
	if not main.masmorra.dentro(global_position):
		destino.y = main.altura(destino) + 0.3
		return destino
	var bateu := KinematicCollision3D.new()
	if test_move(global_transform.translated(Vector3(0, 0.6, 0)), facing * 7.0, bateu):
		destino = global_position + facing * maxf(0.0, bateu.get_travel().length() - 0.3)
	return destino


## Posto de uma vez em outro lugar (Fenda, Arena, ilha, retorno, volta de quem caiu): o salto e a parede ficam para trás.
## Sem isso o Salto do Andarilho continuava e o levava de volta para dentro da Fenda que acabou de fechar.
func ir_para(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	_salto_t = 0.0
	escalando = false
	pendurado = false
	if remoto:
		alvo_pos = pos


func _no_salto(delta: float) -> void:
	_salto_t = maxf(0.0, _salto_t - delta)
	var f := 1.0 - _salto_t / SALTO_DUR
	var p := _salto_de.lerp(_salto_para, f)
	p.y += sin(f * PI) * SALTO_ALTURA
	global_position = p
	velocity = Vector3.ZERO


## Movimento com clipe próprio: toca no corpo e vai para os outros jogadores pela animação.
func _mov(nome: String) -> void:
	_mov_nome = nome
	_mov_n += 1
	_tocar_mov(nome)


func _tocar_mov(nome: String) -> void:
	if corpo == null:
		return
	match nome:
		"salto":
			corpo.cancelar_golpe()
			corpo.golpe = ""
			corpo.movimento(corpo.CLIPE_SALTO)
		"topo":
			corpo.movimento(corpo.CLIPE_TOPO)
		"queda":
			corpo.movimento(corpo.CLIPE_QUEDA)


func take_damage(amount: float, from: Node3D = null) -> void:
	if dead:
		return
	if esquiva_left > 0.0:
		if amount > 0.0 and from != null and talento("revide") > 0.0:
			revide_left = 3.0
		if not remoto and amount > 0.0:
			var agora := Time.get_ticks_msec() / 1000.0
			if agora > _aviso_esquiva:
				_aviso_esquiva = agora + 0.8
				Fx.float_text(global_position + Vector3(0, 2.0, 0), "Esquivou!", Color(0.7, 0.95, 1.0))
		return
	if main != null and main.get("teste_dev") != null and main.teste_dev.imortal:
		return
	if males.has("raio"):
		amount *= EstadosElementais.JOGADOR_LEVA
	if from != null and is_instance_valid(from) and from.get("estados") != null:
		amount *= from.estados.machuca()
	amount = baluarte.aparar(amount, from)
	var escudo := maxf(protecao if protecao_left > 0.0 else 0.0, ESCUDO_ALIADO if escudo_left > 0.0 else 0.0)
	amount *= (1.0 - escudo) * bardo.passa()
	if mist_left > 0.0:
		amount *= 1.0 - talento("manto")
	if talento("defensor") > 0.0 and dentro_da_vila():
		amount *= 1.0 - talento("defensor")
	# na montaria de casco (Cascudo), o casco segura parte do golpe
	if montado and main != null:
		amount *= main.montarias.dado_da_montaria(peer_id, "casco", 1.0)
	health -= amount * (1.0 - defense - (CANCAO_DEFESA if cancao_left > 0.0 else 0.0))
	if health <= 0.0 and talento("milagre") > 0.0 and milagre_dia != main.day:
		milagre_dia = main.day
		health = max_health * talento("milagre")
		Fx.float_text(global_position + Vector3(0, 2.2, 0), "Último de Pé!" if oficio == "baluarte" else "Milagre da Maré!", Color(0.8, 0.9, 1.0))
		_efeito("milagre", global_position, 1.0)
	elif health > 0.0 and health < max_health * FOLEGO_LIMITE and folego_cd <= 0.0 and talento("folego") > 0.0 and not main.sem_cura_clima(self):
		folego_cd = FOLEGO_RECARGA
		curar(talento("folego"))
		Fx.float_text(global_position + Vector3(0, 2.2, 0), "Segundo Fôlego!", Color(0.7, 1.0, 0.6))
	# Pele em Brasa (Fundidor): queima quem bate de perto enquanto a Pele de Bigorna dura
	if pele_left > 0.0 and talento("pele_fere") > 0.0 and from != null and is_instance_valid(from) and from.is_in_group("enemies"):
		if Util.flat_dist(from.global_position, global_position) - float(from.hit_radius) < 3.5:
			from.take_hit(talento("pele_fere"), self)
	# Couraça Brasa-Viva: queima quem bate de perto
	if armor_id == "couraca_brasa" and from != null and is_instance_valid(from) and from.is_in_group("enemies"):
		if Util.flat_dist(from.global_position, global_position) < 3.5:
			from.take_hit(8.0, null)
	# Armadura de Eco: quem bate de perto fica tonto
	if armor_id == "armadura_eco" and eco_cd <= 0.0 and from != null and is_instance_valid(from) and from.is_in_group("enemies") and not from.is_colossus:
		if Util.flat_dist(from.global_position, global_position) < 3.5:
			from.stun(1.0)
			eco_cd = 4.0
	Util.flash(body_mesh, base_color)
	if corpo != null and from != null and is_instance_valid(from):
		corpo.susto(global_position - from.global_position, 0.5 + amount / maxf(1.0, max_health) * 2.5)
	if not remoto:
		Fx.play("dano", -3.0)
		Fx.shake(0.25)
		Combate.borda_de_dano(self, amount / maxf(1.0, max_health))
	if health <= 0.0:
		health = 0.0
		if main != null and main.diario != null:
			main.diario.anotar(self, "quedas", 1)
		cair_morto()


## Segundos até voltar no Sino depois de cair.
func tempo_de_volta() -> float:
	return RESPAWN_TIME if Rede.solo() else RESPAWN_COOP


## Aliado caído mais perto, ao alcance para ser levantado (ou null).
func aliado_caido_perto():
	if dead or Rede.solo() or main == null:
		return null
	var melhor = null
	var md := REVIVER_RAIO
	for q in get_tree().get_nodes_in_group("players"):
		if q == self or not q.dead:
			continue
		var d := Util.flat_dist(q.global_position, global_position)
		if d < md:
			md = d
			melhor = q
	return melhor


## O peito de quem está caído, no mundo (o corpo cai para trás de onde estava em pé).
static func peito_de(quem) -> Vector3:
	if quem.corpo == null:
		return quem.global_position + Vector3(0, 0.25, 0)
	return quem.corpo.no_mundo("Spine2")


## Onde se ajoelhar para reerguer `quem`: do lado do peito, no lado em que já se está.
func lado_de(quem) -> Vector3:
	var peito := peito_de(quem)
	var eixo: Vector3 = peito - quem.global_position
	eixo.y = 0.0
	var para: Vector3 = global_position - peito
	para.y = 0.0
	var lado := para
	if eixo.length() > 0.15:
		eixo = eixo.normalized()
		lado = eixo.cross(Vector3.UP)
		if lado.dot(para) < 0.0:
			lado = -lado
	if lado.length() < 0.05:
		lado = -facing
	return peito + lado.normalized() * REERGUE_DIST


## Segurando F num aliado caído: ajoelhado, não anda.
func reerguendo() -> bool:
	return reviver_alvo != null and reviver_t > 0.0


## Encheu a barra e ainda não soltou a tecla.
var _puxou := false


## Segurar F perto de um aliado caído enche a barra; cheia, ele levanta (quem decide é o anfitrião).
func _levantar_aliado(delta: float, livre: bool) -> void:
	var alvo = aliado_caido_perto() if livre else null
	if alvo != reviver_alvo:
		reviver_alvo = alvo
		reviver_t = 0.0
		_puxou = false
		if alvo == null and corpo != null and corpo.acao == "reergue":
			corpo.parar_acao()
	if alvo == null:
		return
	if not Input.is_action_pressed("interact"):
		reviver_t = 0.0
		_puxou = false
		if corpo != null and corpo.acao == "reergue":
			corpo.parar_acao()
		return
	if _puxou:
		return  # já puxou: o aliado levanta quando o anfitrião responder
	reviver_t += delta
	var peito := peito_de(alvo)
	var para: Vector3 = peito - global_position
	para.y = 0.0
	if para.length() > 0.05:
		facing = para.normalized()
	# chega ao lado do aliado em dois passos e então ajoelha
	if corpo != null and corpo.acao != "reergue" and (reviver_t > 0.6 or Util.flat_dist(global_position, lado_de(alvo)) < 0.2):
		gesto("reergue", peito)
	if reviver_t < REVIVER_TEMPO:
		return
	reviver_t = 0.0
	_puxou = true
	gesto("reergue_puxa", peito_de(alvo))
	if Rede.cliente():
		Rede.acao.rpc_id(1, "reviver", [int(alvo.peer_id)])
	else:
		main.reviver(self, alvo)


## Levanta ali mesmo onde caiu, com metade da vida (o aliado segurou E).
func levantar() -> void:
	dead = false
	respawn_left = 0.0
	health = max_health * REVIVER_VIDA
	visual.visible = true
	_mostrar_armas(true)
	_mostrar_escudo(true)
	if corpo != null and corpo.clipes:
		corpo.levantar()
	else:
		Modelos.tocar(modelo, "idle", 0.0)
		if corpo != null:
			corpo.morto = false
	collision_layer = 0 if remoto else 1
	velocity = Vector3.ZERO
	Festa.levanta(main, self)
	if not remoto:
		main.hud.toast("Um aliado te levantou!")


## Cai (no anfitrião pela vida; no convidado quando a fotografia diz que caiu).
func cair_morto() -> void:
	dead = true
	respawn_left = tempo_de_volta()
	pele_left = 0.0
	abates_left = 0.0
	baluarte.parar()
	bardo.parar()
	mago.parar()
	# larga o que estava no meio: golpe, carga, mira e salto não podem continuar quando ele voltar
	_cancelar_golpe()
	_salto_t = 0.0
	escalando = false
	pendurado = false
	velocity = Vector3.ZERO
	if not remoto:
		_fim_da_mira(false)
	if corpo != null:
		corpo.escalando = false
		corpo.golpe = ""
		corpo.parar_acao()
		corpo.morrer()
	else:
		Modelos.tocar(modelo, "death", 0.05)
	Festa.caiu(main, self)
	_mostrar_armas(false)
	_mostrar_escudo(false)
	collision_layer = 0


## O Sino quebrou e a onda jogou o jogador no chão (queda_sino.gd): a partida acabou, então não é queda que conte nem que volte.
func derrubado() -> void:
	cair_morto()
	respawn_left = 1000.0


## Quem morre no ar (salto, escalada, montaria) vai até o chão em vez de ficar deitado na altura em que estava.
func _corpo_cai(delta: float) -> void:
	if not main.masmorra.dentro(global_position) and global_position.y < main.altura(global_position) - 10.0:
		return  # passou da beira do mapa: some na névoa até voltar
	velocity = Vector3(0, -0.5 if is_on_floor() else velocity.y - GRAVITY * delta, 0)
	move_and_slide()


## As duas mãos: o que está na esquerda (arco, segunda lâmina, luva) some e volta junto com a arma da direita.
func _mostrar_armas(sim: bool) -> void:
	weapon.visible = sim
	if corpo != null:
		corpo.mostrar_armas(sim, sim)


## O escudo some com a arma enquanto o jogador está caído.
func _mostrar_escudo(sim: bool) -> void:
	if is_instance_valid(escudo_no):
		escudo_no.visible = sim


func _respawn() -> void:
	dead = false
	health = max_health
	visual.visible = true
	_mostrar_armas(true)
	_mostrar_escudo(true)
	Modelos.tocar(modelo, "idle", 0.0)
	if corpo != null:
		corpo.morto = false
		if corpo.suaviza != null:
			corpo.suaviza.cortar()
	collision_layer = 0 if remoto else 1
	mist_left = 0.0
	males.clear()
	empurrao = Vector3.ZERO
	ir_para(spawn_point)
	Festa.chegada(main, spawn_point)


## Depois de um teleporte (renascer, voltar da Fenda, salvamento) o ponto pode ter ficado abaixo do
## relevo: sobe para cima do chão. Fora da beira do mapa não há chão, então não mexe.
func _acima_do_chao() -> void:
	if main == null or main.relevo == null or main.masmorra.dentro(global_position):
		return
	if Vector2(global_position.x, global_position.z).length() > main.MAPA_RAIO - 0.5:
		return
	var h: float = main.altura(global_position)
	if global_position.y < h - 0.4:
		global_position.y = h + 0.1
		velocity.y = 0.0
