## Jogador: anda, ataca/coleta, constrói, usa a habilidade do ofício e o equipamento da forja.
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const SaltCircle = preload("res://scripts/salt_circle.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const Combate = preload("res://scripts/combate.gd")
const MiraDisparo = preload("res://scripts/mira_disparo.gd")
const Progressao = preload("res://scripts/progressao.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Corpo = preload("res://scripts/corpo.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const ALTURA := 1.85
const PaisagemSonora = preload("res://scripts/paisagem_sonora.gd")

const SPEED := 5.0
const GRAVITY := 22.0
const RESPAWN_TIME := 8.0
## No coop quem cai espera mais para voltar no Sino, mas um aliado pode levantá-lo antes:
## segurando E perto do caído por REVIVER_TEMPO segundos, ele levanta ali mesmo com metade da vida.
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
## Leques da funda (Q) e da Chuva de Pedras (R): cosseno do meio ângulo, e quantos a chuva acerta.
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
## Esquiva: rolamento curto em que o jogador não leva dano.
## Altura da sela do Brasalisco (metros) e onde fica o quadril do personagem sentado nela.
const SELA_ALTURA := 0.86
## Estamina (pedido de 10/12): segurar o Rolar (Shift) depois do rolamento corre; encostar numa rocha
## e andar contra ela escala. Escalar gasta o dobro de correr. Sem estamina, não corre e solta da rocha.
const ESTAMINA_MAX := 100.0
const CORRIDA_GASTO := 16.0
const ESCALADA_GASTO := CORRIDA_GASTO * 2.0
const ESTAMINA_VOLTA := 24.0
## Segundos sem gastar antes de a estamina começar a voltar.
const ESTAMINA_PAUSA := 0.8
const CORRIDA_VEL := 1.4
const ESCALADA_SUBIDA := 3.4
var estamina := ESTAMINA_MAX
var correndo := false
var escalando := false
var _estamina_pausa := 0.0
## Depois de esgotar, só volta a correr com 25% de estamina.
var _esgotado := false
const ROLL_TIME := 0.32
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
## Vezes SPEED: 19,5 m/s, o alcance do rolamento que os avisos dos colossos pedem.
const ROLL_SPEED := 3.9
## Golpe carregado: segure o ataque; ao soltar depois de CARGA_MIN segundos sai um golpe largo e forte.
const CARGA_MIN := 0.75
const CARGA_DANO := 2.5
const CARGA_ALCANCE := 0.8
## Montado no Brasalisco, o jogador corre mais rápido (ver montarias.gd).
const VEL_MONTADO := 2.0
## Retorno de emergência (tecla Y): fica parado RETORNO_CANAL s e aparece na vila. Recarga longa.
const RETORNO_CANAL := 3.0
const RETORNO_RECARGA := 300.0

var main
var oficio := "fundidor":
	set(v):
		if v == oficio:
			return
		oficio = v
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
var armor_parts: Array = []
## Golpes que acertaram (o Badalo do Arauto badala a cada 5).
var hit_count := 0
var base_color := Color(0.22, 0.45, 0.72)
var walk_time := 0.0
var modelo: Node3D
## Corpo feito por código (passada, golpes por arma, duas mãos, cambalhota); null no boneco da Kenney.
var corpo = null
## Cambalhota: quanto falta (o corpo vira para a frente em volta do quadril).
var _rola_t := 0.0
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
var _notas: CPUParticles3D
var mist_left := 0.0
var mist_trail: CPUParticles3D
var confused_left := 0.0
var slow_left := 0.0
## Armadura de Eco: espera até poder deixar tonto de novo.
var eco_cd := 0.0
var dash_cd := 0.0
var dash_left := 0.0
var dash_dir := Vector3.FORWARD
## Tempo restante sem levar dano (rolamento).
var esquiva_left := 0.0
var _aviso_esquiva := 0.0
## Mira: o mouse mexeu há pouco (golpe vai para o cursor); senão a mira ajuda a achar o inimigo da frente.
var _mouse_t := -99.0
var _mouse_ult := Vector2.ZERO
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
## Arco do golpe normal (cosseno do meio-ângulo: 0,38 ≈ 68° para cada lado) e dano nos alvos além do primeiro.
const ARCO_DOT := 0.38
const DANO_EXTRA := 0.65
## Quanto tempo o ataque está sendo segurado (-1 = não está carregando).
var carga := -1.0
var carga_fx: CPUParticles3D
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
## Frasco de Brasa: cargas de cura rápida. Enche de novo perto do Sino-Brasa; cada nível do Sino dá +1 carga.
var frasco := 3
var frasco_cd := 0.0
## Em cima da montaria (o anfitrião decide; no convidado chega pela rede).
var montado := false
## Dia em que a Voz do Poço abençoou (vale até o amanhecer seguinte).
var blessing_day := -1
## Coop: personagem de outro jogador (no anfitrião, um convidado; no convidado, os demais).
## Ele não lê o teclado: a posição chega pela rede.
var remoto := false
var peer_id := 1
## Nome no lobby e se o convidado marcou "pronto" na preparação.
var nome_lobby := "Viajante"
## Título da conta (conquistas), mostrado no lobby e em cima do personagem.
var titulo := ""
## Cosméticos da conta (Game.CAPAS / Game.PINTURAS): só enfeite.
var capa := ""
var pintura := ""
var capa_parts: Array = []
## Armas lendárias: recarga da Especial (C) e golpes juntados para a Suprema (Tab).
var arma_cd := 0.0
var furia := 0
## Golpes da Maça da Fonte Morna (a cada 4 brota uma fonte) e a fonte dela que ainda está viva.
var golpes_fonte := 0
var minha_fonte: Node3D = null
## Proteção (Casco Partilhado, Nascente): leva `protecao` a menos de dano enquanto durar.
var protecao := 0.0
var protecao_left := 0.0
var pronto_lobby := false
## Mascote de colosso que acompanha este jogador ("" se nenhum).
var mascote := ""
var alvo_pos := Vector3.ZERO
var anim_rede := "idle"
var pele := "adventurer"
var cor := ""
var nome_placa: Label3D


## Encostado numa rocha escalável (cenário com meta "escalavel") e andando contra ela: sobe gastando
## estamina. Devolve true enquanto está escalando.
func _escalar(dir: Vector3, delta: float) -> bool:
	escalando = false
	if montado or dir.length() < 0.01 or estamina <= 0.0 or _esgotado or not is_on_wall():
		return false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var o = c.get_collider()
		if o == null or not o.has_meta("escalavel"):
			continue
		var n := c.get_normal()
		if absf(n.y) > 0.7 or dir.dot(Vector3(n.x, 0, n.z).normalized()) > -0.3:
			continue
		escalando = true
		velocity.y = ESCALADA_SUBIDA
		# encosta na rocha enquanto sobe (sem isso o personagem quica para trás)
		velocity.x = dir.x * SPEED * 0.6
		velocity.z = dir.z * SPEED * 0.6
		estamina = maxf(0.0, estamina - ESCALADA_GASTO * delta)
		_estamina_pausa = ESTAMINA_PAUSA
		return true
	return false


func _tempo_estamina(delta: float) -> void:
	if correndo and Vector2(velocity.x, velocity.z).length() > 1.0:
		estamina = maxf(0.0, estamina - CORRIDA_GASTO * delta)
		_estamina_pausa = ESTAMINA_PAUSA
	elif not escalando:
		_estamina_pausa -= delta
		if _estamina_pausa <= 0.0:
			estamina = minf(ESTAMINA_MAX, estamina + ESTAMINA_VOLTA * delta)
	if estamina <= 0.0:
		_esgotado = true
	elif _esgotado and estamina >= ESTAMINA_MAX * 0.25:
		_esgotado = false


func _ready() -> void:
	add_to_group("players")
	if remoto:
		collision_layer = 0
	collision_mask = 1 | 16 | 32 | 64 | 256  # chão, construções, corrimão, Enfumados, cenário e pedras (pedras.gd)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))

	visual = Node3D.new()
	add_child(visual)
	_montar_modelo(false)

	var lamp := OmniLight3D.new()
	# alta e menos laranja: colada na cabeça, ela deixava a pele e a calça vermelhas
	lamp.light_color = Color(1.0, 0.92, 0.8)
	lamp.omni_range = 7.5
	lamp.light_energy = 0.8
	lamp.position = Vector3(0, 3.4, 0)
	add_child(lamp)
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
	var arq := "ofc_" + oficio
	var criado := VisualJogador.de_codigo(personagem) if personagem != "" else {}
	if VisualJogador.disponivel(criado):
		modelo = VisualJogador.montar(visual, criado, ALTURA)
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


## Contorno escuro e silhueta clara quando algo fica entre a câmera e o jogador.
func _realcar_modelo() -> void:
	if modelo == null or not is_instance_valid(modelo):
		return
	var cor_x: Color = Game.OFICIOS[oficio]["cor"] if Game.OFICIOS.has(oficio) else Color(1, 0.6, 0.25)
	cor_x.a = 0.42
	# o rosto do personagem criado tem mais detalhe: contorno grosso aparece dentro dos olhos
	# sem contorno escuro (estilo pictórico); só a silhueta quando algo tampa o personagem
	Util.realcar(modelo, Color(0, 0, 0, 0), 0.0, cor_x)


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
	gather = int(Game.WEAPONS[weapon_id]["coleta"]) + int(talento("coleta"))

	var sash_mat := sash.material_override as StandardMaterial3D
	sash_mat.albedo_color = of["cor"]
	_build_weapon()
	_build_armor()
	# arma, armadura, capa e cabelo também recebem o realce das luzes de fogo
	load("res://scripts/iluminacao.gd").marcar_personagem(visual)


## Cada arma tem seu modelo, preso na mão direita.
func _build_weapon() -> void:
	Equipamento.arma(weapon, weapon_id)
	Equipamento.pintar(weapon, pintura)
	if corpo != null:
		corpo.set_arma(weapon_id)
		corpo.cor_rastro = Combate.cor_da_arma(Game.WEAPONS[weapon_id], false)
	_realcar_modelo.call_deferred()


## Veste a capa e a pintura da arma escolhidas na loja.
func enfeitar(nova_capa: String, nova_pintura: String) -> void:
	var refaz_arma := nova_pintura != pintura
	capa = nova_capa if Game.CAPAS.has(nova_capa) else ""
	pintura = nova_pintura if Game.PINTURAS.has(nova_pintura) else ""
	for n in capa_parts:
		if is_instance_valid(n):
			n.queue_free()
	capa_parts = Equipamento.capa(modelo, capa)
	if refaz_arma and weapon != null:
		_build_weapon()
	_realcar_modelo.call_deferred()


## Cada armadura tem suas peças (peitoral, ombreiras, capa, elmo...), presas aos ossos.
func _build_armor() -> void:
	for n in armor_parts:
		if is_instance_valid(n):
			n.queue_free()
	_veste = _veste_agora()
	armor_parts = Equipamento.armadura(modelo, _veste)
	sash.visible = _veste in ["nenhuma", "couraca_pedra"] and not modelo.has_meta("personagem")
	_realcar_modelo.call_deferred()


## O que aparece no corpo: o traje de Geada/Brasa por cima de tudo enquanto se está no frio/calor
## que ele protege; fora de lá, a armadura.
func _veste_agora() -> String:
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


func _physics_process(delta: float) -> void:
	_conferir_traje(delta)
	if remoto:
		_processo_remoto(delta)
		return
	_acima_do_chao()
	if dead:
		# no convidado quem decide a volta é o anfitrião (chega na fotografia)
		if not Rede.cliente():
			respawn_left -= delta
			if respawn_left <= 0.0:
				_respawn()
		return

	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var livre: bool = (main.menu == null or not main.menu.is_open) and not main.camera_palco and not main.camera_cena and not main.camera_foto \
		and (main.inventario == null or not main.inventario.aberto)
	retorno_cd -= delta
	if retorno_left > 0.0:
		_canalizar_retorno(delta, input)
	if not livre or reerguendo():
		input = Vector2.ZERO
	confused_left -= delta
	slow_left -= delta
	eco_cd -= delta
	dash_cd -= delta
	if confused_left > 0.0:
		input = -input  # sino desafinado do Arauto
	var dir := Vector3(input.x, 0, input.y)
	_trava_t -= delta
	var mirando := _passo_da_mira(delta, livre, dir)
	if dir.length() > 0.01 and not _golpe_pendente and not mirando and _trava_t <= 0.0:
		facing = dir.normalized()
	_virar_corpo(delta)
	var spd := SPEED * speed_mult * (1.4 if mist_left > 0.0 else 1.0) * (0.5 if slow_left > 0.0 and armor_id != "capa_charco" else 1.0) * (CANCAO_VEL if cancao_left > 0.0 else 1.0)
	if main != null and main.evento == "vento":
		spd *= 1.2
	if main != null and main.tempo != null:
		spd *= main.tempo.vel()
	if main != null and main.tem_bencao("passo_leve"):
		spd *= 1.1
	if montado:
		spd *= main.montarias.dado_da_montaria(peer_id, "vel", VEL_MONTADO) if main != null else VEL_MONTADO
	# correr: segura o Rolar depois do rolamento (só a pé, andando, com estamina)
	correndo = livre and not montado and dir.length() > 0.01 and Input.is_action_pressed("dash") and dash_left <= 0.0 \
		and not _esgotado and estamina > 0.0 and carga < 0.25 and not mirando
	if correndo:
		spd *= CORRIDA_VEL
	if refeicao == "torta":
		spd *= 1.15
	# acelera e freia em vez de parar na hora (o rolamento continua seco)
	var quer := Vector2(dir.x, dir.z) * spd
	if corpo != null and corpo.acao in ["obra", "reergue_puxa", "pesca_puxa", "pesca_enguia", "pesca_recolhe"] and quer.length() > 0.1:
		corpo.parar_acao()  # andar corta o gesto na hora: quem manda é o jogador
	if reerguendo():
		var falta: Vector3 = (lado_de(reviver_alvo) - global_position) * 7.0
		quer = Vector2(falta.x, falta.z).limit_length(3.2) if reviver_t < 0.7 else Vector2.ZERO
	var atual := Vector2(velocity.x, velocity.z)
	atual = atual.move_toward(quer, (ACEL if quer.length() > 0.01 else FREIO) * delta)
	velocity.x = atual.x
	velocity.z = atual.y
	if carga > 0.25 or mirando:
		velocity.x *= 0.55
		velocity.z *= 0.55
	# esquiva com rolamento (Shift); o gancho do Tecelão deixa o rolamento mais longo e frequente
	esquiva_left -= delta
	if livre and Input.is_action_just_pressed("montar"):
		_pedir_montaria("montar")
	elif livre and montado and (Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("skill")
			or Input.is_action_just_pressed("build_wall") or Input.is_action_just_pressed("build_tower") or Input.is_action_just_pressed("build_trap")
			or Input.is_action_just_pressed("build_serraria") or Input.is_action_just_pressed("build_pedreira")):
		# lutar, rolar ou construir: desce da montaria primeiro
		_pedir_montaria("desmontar")
	if livre and Input.is_action_just_pressed("dash") and dash_cd <= 0.0:
		rolar(dir if dir.length() > 0.01 else facing)
	if dash_left > 0.0:
		dash_left -= delta
		var rs := SPEED * ROLL_SPEED * (1.3 if Game.unlocks.has("gancho") else 1.0)
		velocity.x = dash_dir.x * rs
		velocity.z = dash_dir.z * rs
	# balanço ao andar
	acao_left -= delta
	if acao_left <= 0.0 and corpo == null:
		Modelos.tocar(modelo, "run" if dir.length() > 0.01 and not montado else "idle")
	if corpo != null:
		corpo.montado = montado
		corpo.carga = clampf((carga - 0.2) / (CARGA_MIN - 0.2), 0.0, 1.0) if carga > 0.0 else 0.0
		corpo.mira = mirando
		corpo.passo_livre = mirando or _trava_t > 0.0
	_cambalhota(delta)
	var subia := escalando
	if mist_left > 0.0:
		# Andarilho: corre sobre a névoa, sem cair
		mist_left -= delta
		velocity.y = (main.altura(global_position) + 0.05 - global_position.y) * 10.0
		if mist_left <= 0.0 and is_instance_valid(mist_trail):
			mist_trail.emitting = false
	elif _salto_t > 0.0:
		pass
	elif _escalar(dir, delta):
		pass
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if _salto_t > 0.0:
		_no_salto(delta)
	else:
		move_and_slide()
	_tempo_estamina(delta)
	if subia and not escalando:
		# parou de subir: ainda encostado na rocha = soltou (cai); senão chegou no alto
		_mov("queda" if is_on_wall() or _esgotado else "topo")
	if corpo != null:
		corpo.escalando = escalando
	_passos()
	if not Rede.cliente():
		_tempo_de_status(delta)
	attack_cd -= delta
	skill_cd -= delta
	skill2_cd -= delta
	frasco_cd -= delta

	if livre:
		# apertar começa a carregar; soltar logo dá o golpe normal, soltar depois de encher dá o carregado
		if Input.is_action_just_pressed("attack"):
			carga = 0.0
		elif Input.is_action_pressed("attack") and carga >= 0.0:
			var antes := carga
			carga += delta
			if antes < CARGA_MIN and carga >= CARGA_MIN:
				_carga_pronta(true)
		if Input.is_action_just_released("attack") and carga >= 0.0:
			if carga >= CARGA_MIN:
				golpear(true)
			elif attack_cd <= 0.0:
				golpear(false)
			_carga_pronta(false)
			carga = -1.0
	elif carga >= 0.0:
		_carga_pronta(false)
		carga = -1.0
	_levantar_aliado(delta, livre)
	if livre and not mirando:
		if Input.is_action_just_pressed("skill") and dados_da_mira("skill").is_empty():
			_use_skill()
		if Input.is_action_just_pressed("skill2") and dados_da_mira("skill2").is_empty():
			_use_skill2()
		if Input.is_action_just_pressed("frasco"):
			usar_frasco()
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
		if Input.is_action_just_pressed("arma_especial") and dados_da_mira("arma_especial").is_empty():
			usar_arma(false)
		if Input.is_action_just_pressed("arma_suprema") and dados_da_mira("arma_suprema").is_empty():
			usar_arma(true)
		var ahead := global_position + facing * 2.0
		if Input.is_action_just_pressed("build_wall"):
			_construir("muro", ahead)
		if Input.is_action_just_pressed("build_tower"):
			_construir("torre", ahead)
		if Input.is_action_just_pressed("build_serraria"):
			_construir("serraria", global_position + facing * 3.2)
		if Input.is_action_just_pressed("build_pedreira"):
			_construir("pedreira", global_position + facing * 3.2)
		if Input.is_action_just_pressed("build_trap"):
			if oficio == "armadilheiro":
				_construir("armadilha", ahead)
			else:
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
	_cantar(delta)
	arma_cd -= delta
	protecao_left -= delta
	if protecao_left <= 0.0:
		protecao = 0.0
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
		health = minf(max_health, health + CANCAO_CURA * delta)
	# perto do Sino-Brasa o Frasco de Brasa volta a encher
	if is_instance_valid(main.bell) and frasco < frasco_max() and Util.flat_dist(global_position, main.bell.global_position) < 9.5:
		frasco = frasco_max()
		if not remoto:
			main.hud.toast("Frasco de Brasa cheio (%d cargas)." % frasco)
	# o Sino-Brasa cura durante o dia
	if not main.is_night and is_instance_valid(main.bell):
		if Util.flat_dist(global_position, main.bell.global_position) < 9.5:
			health = minf(max_health, health + 8.0 * delta)
	if health > antes and main.sem_cura_clima(self):
		health = antes


## Personagem de outro jogador: segue a posição que chega pela rede.
func _processo_remoto(delta: float) -> void:
	if Rede.host():
		attack_cd -= delta
		skill_cd -= delta
		skill2_cd -= delta
		esquiva_left -= delta
		confused_left -= delta
		slow_left -= delta
		eco_cd -= delta
		mist_left -= delta
		if dead:
			respawn_left -= delta
			if respawn_left <= 0.0:
				_respawn()
			return
		_tempo_de_status(delta)
	if dead:
		return
	var destino: Vector3 = get_meta("palco") if has_meta("palco") and main.camera_palco else alvo_pos
	global_position = global_position.lerp(destino, clampf(delta * 12.0, 0.0, 1.0))
	if global_position.distance_to(destino) > 6.0:
		global_position = destino
	if has_meta("palco") and main.camera_palco:
		visual.rotation.y = Util.yaw_for(Vector3(0, 0, 1))
	_passos()
	acao_left -= delta
	_anim_da_rede()
	_cambalhota(delta)
	if acao_left <= 0.0 and corpo == null:
		Modelos.tocar(modelo, anim_rede)


## Passos: um a cada ~1,7 m andados no chão. O som depende do chão (neve, areia, folhas, madeira... ver paisagem_sonora.gd).
## O próprio jogador ouve baixinho; os outros, pela posição no mundo.
var _passo_ultimo := Vector3.INF
func _passos() -> void:
	if montado or mist_left > 0.0 or main == null:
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
	if partes[0] == "golpe" and partes.size() >= 3 and anim_rede != _rede_golpe:
		_rede_golpe = anim_rede
		corpo.golpear(false, false, partes[1])
		if partes[1] == "giro":
			_girar_modelo()
	elif partes[0] == "rola" and anim_rede != _rede_rola:
		_rede_rola = anim_rede
		_comecar_cambalhota()
	elif partes[0] in ["salto", "topo", "queda"] and anim_rede != _rede_mov:
		_rede_mov = anim_rede
		_tocar_mov(partes[0])
	corpo.escalando = anim_rede == "climbing_up_wall"
	corpo.mira = anim_rede == "mira"
	corpo.passo_livre = corpo.mira or (partes[0] == "golpe" and partes.size() > 1 and Corpo.CONJURAR.has(partes[1]))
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
		if corpo.em_movimento() and _mov_nome != "":
			return "%s:%d" % [_mov_nome, _mov_n]
		if corpo.mira:
			return "mira"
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
		# o Espelho d'Água é da conta de cada um: abre aqui mesmo
		if main.preparo and is_instance_valid(main.espelho) and Util.flat_dist(global_position, main.espelho.global_position) < 2.6 + 1.2:
			if not main.menu.just_closed():
				main._open_espelho()
			return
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
	if _retorno_fx == null or not is_instance_valid(_retorno_fx):
		_retorno_fx = Fx.embers(self, Vector3(0, 0.4, 0), 0.9, 40)
	Util.ring(main, global_position, Color(1.0, 0.6, 0.25), 1.6)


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
	Fx.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.3), 24, 5.0, 0.14, 0.6)
	var destino: Vector3 = spawn_point
	destino.y = main.altura(destino) + 0.5
	global_position = destino
	velocity = Vector3.ZERO
	main.camera.global_position = global_position + main.CAMERA_OFFSET
	Fx.play("sino", -2.0, 0.0)
	Fx.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.7, 0.3), 30, 5.0, 0.14, 0.7)
	main.hud.toast("De volta à vila. Próximo retorno em %d min." % int(RETORNO_RECARGA / 60.0))


func _cancelar_retorno(aviso: String) -> void:
	retorno_left = 0.0
	_apagar_retorno_fx()
	main.hud.toast(aviso)


func _apagar_retorno_fx() -> void:
	if _retorno_fx != null and is_instance_valid(_retorno_fx):
		_retorno_fx.emitting = false
		_retorno_fx.get_tree().create_timer(2.5).timeout.connect(_retorno_fx.queue_free)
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
func _pedir_montaria(acao: String) -> void:
	if Rede.cliente():
		Rede.acao.rpc_id(1, acao, [])
		if acao == "desmontar":
			set_montado(false)
	elif acao == "montar":
		main.montarias.alternar(self)
	else:
		main.montarias.desmontar(self)


## Quanto leva para subir na sela ou descer dela (s).
const SELA_DUR := 0.28
var _tw_sela: Tween
## Altura do visual agora (sobe e desce aos poucos); a montaria empinando soma por cima (bicho._levar).
var alto_sela := 0.0


## Sobe ou desce da montaria: o personagem fica sentado nas costas do Brasalisco.
func set_montado(sim: bool) -> void:
	var alto := altura_montado() if sim else 0.0
	if sim == montado:
		# o convidado recebe o estado de novo a cada fotografia
		if _tw_sela == null or not _tw_sela.is_running():
			alto_sela = alto
			visual.position = Vector3(0, alto, 0)
		return
	montado = sim
	visual.rotation.x = 0.0  # a montaria podia estar empinando
	if _tw_sela != null:
		_tw_sela.kill()
	if corpo == null or not corpo.clipes:
		alto_sela = alto
		visual.position = Vector3(0, alto, 0)
		return
	visual.position = Vector3(0, alto_sela, 0)
	_tw_sela = create_tween()
	_tw_sela.tween_property(self, "alto_sela", alto, SELA_DUR).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Quanto o visual sobe montado: o corpo novo senta (o quadril desce, ver corpo.gd) com o quadril
## em cima da sela do Brasalisco; o boneco antigo fica em pé nas costas dele.
func altura_montado() -> float:
	var sela: float = main.montarias.dado_da_montaria(peer_id, "sela", SELA_ALTURA) if main != null and main.montarias != null else SELA_ALTURA
	return sela - Corpo.QUADRIL_MONTADO if corpo != null else sela


## Rolamento: avança rápido na direção dada e fica sem levar dano por um instante.
func rolar(direcao: Vector3) -> void:
	if dead or dash_cd > 0.0:
		return
	dash_cd = ROLL_CD * (0.6 if Game.unlocks.has("gancho") else 1.0)
	dash_left = ROLL_TIME
	esquiva_left = ROLL_TIME + 0.05
	dash_dir = direcao.normalized()
	facing = dash_dir
	Fx.play("golpe", -4.0, 0.0)
	Fx.smoke(global_position + Vector3(0, 0.2, 0), 0.4)
	_comecar_cambalhota()
	if Rede.cliente():
		Rede.acao.rpc_id(1, "rolar", [])


## Cambalhota para a frente (a cabeça vai na direção do rolamento), girando em volta do quadril encolhido.
func _comecar_cambalhota() -> void:
	_rola_t = ROLL_TIME
	_rola_n += 1
	if corpo != null:
		corpo.rolando = ROLL_TIME


func _cambalhota(delta: float) -> void:
	var base_y := altura_montado() if montado else 0.0
	if corpo != null and corpo.clipes:
		# corpo com animações próprias: a esquiva rolante já vem na animação, o visual não gira
		_rola_t -= delta
		if visual.rotation.x == 0.0:  # inclinado, quem põe a altura é a montaria
			visual.position.y = alto_sela
		return
	if _rola_t <= 0.0:
		if visual.rotation.x != 0.0 and not montado:  # montado, quem inclina é a montaria (bicho.gd)
			visual.rotation.x = 0.0
			visual.position = Vector3(0, base_y, 0)
		return
	_rola_t -= delta
	var u := clampf(1.0 - _rola_t / ROLL_TIME, 0.0, 1.0)
	# o modelo olha para -Z do visual: girar em X no sentido negativo leva a cabeça para a frente
	# gira em volta do corpo encolhido como uma bola, rente ao chão (Corpo.giro_cambalhota)
	var giro: Array = Corpo.giro_cambalhota(u, corpo != null)
	visual.rotation.x = giro[0]
	visual.position = Vector3(0, base_y, 0) + Basis(Vector3.UP, visual.rotation.y) * (giro[1] as Vector3)
	if _rola_t <= 0.0:
		visual.rotation.x = 0.0
		visual.position = Vector3(0, base_y, 0)


## Animação do golpe: o corpo novo escolhe o golpe pelo tipo de arma (alternando); o boneco da Kenney toca "attack".
func _anim_golpe(forte: bool, especial: bool = false) -> void:
	if corpo == null:
		Modelos.tocar(modelo, "attack", 0.05)
		acao_left = 0.4
		return
	var nome: String = corpo.golpear(forte, especial)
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
	if pronta:
		if not is_instance_valid(carga_fx):
			carga_fx = Fx.embers(self, Vector3(0, 1.1, 0), 0.5, 18)
		carga_fx.emitting = true
		Fx.play("bau", -4.0, 0.0)
	elif is_instance_valid(carga_fx):
		carga_fx.emitting = false


## Golpe do jogador pelo controle: mira, começa o movimento do braço e o dano sai quando a arma chega
## (no meio do arco), não no clique. _attack() continua dando o golpe inteiro de uma vez (rede e testes).
func golpear(forte: bool = false) -> void:
	if dead or _golpe_pendente:
		return
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var reach_max := float(w["alcance"]) + (CARGA_ALCANCE if forte else 0.0)
	_mirar(reach_max)
	attack_cd = _recarga_golpe(forte)
	_anim_golpe(forte)
	Fx.play("golpe", -6.0 if not forte else -1.0, 0.15)
	var espera := tempo_do_acerto(forte)
	_golpe_pendente = true
	await get_tree().create_timer(espera, false).timeout
	_golpe_pendente = false
	if dead or not is_inside_tree():
		return
	_attack(forte, true)


## Quanto o braço leva até a arma chegar no alvo (o ponto rápido do arco do corpo.gd).
func tempo_do_acerto(forte: bool) -> float:
	if corpo != null and corpo.em_golpe():
		return corpo.golpe_dur * corpo.fracao_acerto()
	return 0.22 if forte else 0.13


func _recarga_golpe(forte: bool) -> float:
	var w: Dictionary = Game.WEAPONS[weapon_id]
	return float(w["recarga"]) * (1.5 if forte else 1.0) * (0.9 if weapon_id == "machado_madeira" else 1.0)


## Para onde vai o golpe: o cursor do mouse (se mexeu há pouco), o analógico direito do controle,
## ou o inimigo mais perto na frente (ajuda de mira, até 70° para cada lado).
func _mirar(reach_max: float) -> void:
	if remoto:
		return
	var joy := Input.get_vector("mira_esq", "mira_dir", "mira_cima", "mira_baixo") if InputMap.has_action("mira_esq") else Vector2.ZERO
	if joy.length() > 0.3:
		facing = Vector3(joy.x, 0, joy.y).normalized()
		return
	if Time.get_ticks_msec() / 1000.0 - _mouse_t < 3.0 and main != null and main.camera != null:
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
		if facing.dot(to.normalized()) < 0.34:
			continue
		if dist < melhor_d:
			melhor_d = dist
			melhor = to
	if melhor != null:
		facing = melhor.normalized()


## Inimigos que este jogo enxerga. No convidado eles são só o visual que chega do anfitrião e ficam fora do grupo.
func inimigos() -> Array:
	if Rede.cliente():
		return main.inimigos_rede.values().filter(func(e): return is_instance_valid(e))
	return get_tree().get_nodes_in_group("enemies")


## Medidas da mira da habilidade ligada a `acao`; vazio = não é disparo (sai na hora, como sempre).
func dados_da_mira(acao: String) -> Dictionary:
	match acao:
		"arma_especial", "arma_suprema":
			return HabArma.mira_de(weapon_id, acao == "arma_suprema")
		"skill":
			if oficio == "batedor":
				return {"forma": "leque", "alcance": SLING_RANGE, "cos": SLING_COS, "max": 1, "cor": COR_FUNDA}
		"skill2":
			if oficio == "batedor" and tem_q2():
				return _dados_da_chuva()
	return {}


func _dados_da_chuva() -> Dictionary:
	return {"forma": "leque", "alcance": SLING_RANGE * 1.2, "cos": CHUVA_COS, "max": CHUVA_ALVOS, "cor": COR_FUNDA}


func _disparo_pronto(acao: String) -> bool:
	match acao:
		"arma_especial":
			return arma_cd <= 0.0
		"arma_suprema":
			return furia >= Game.SUPREMA_GOLPES
		"skill":
			return skill_cd <= 0.0
	return skill2_cd <= 0.0


## Segurar a tecla de uma habilidade de disparo mostra a mira; soltar dispara (um toque rápido já sai mirado).
## Botão direito, Rolar, Atacar ou B no controle cancelam sem gastar a recarga. Devolve true enquanto mira.
func _passo_da_mira(delta: float, livre: bool, andar: Vector3) -> bool:
	if not livre or dead or escalando or _salto_t > 0.0:
		_fim_da_mira(false)
		return false
	for acao in ["arma_especial", "arma_suprema", "skill", "skill2"]:
		if not Input.is_action_just_pressed(acao) or dados_da_mira(acao).is_empty() or acao == mira_acao:
			continue
		if _golpe_pendente or dash_left > 0.0 or not _disparo_pronto(acao):
			if not _disparo_pronto(acao):
				_disparar(acao)  # ainda recarregando: só o aviso de quanto falta
			continue
		_fim_da_mira(false)
		mira_acao = acao
	if mira_acao == "":
		return false
	var dados := dados_da_mira(mira_acao)
	if dados.is_empty() or Input.is_action_just_pressed("dash") or Input.is_action_just_pressed("attack") \
			or Input.is_action_just_pressed("build_trap") or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_fim_da_mira(false)
		# B no controle também monta armadilha: neste quadro ele só cancela
		return Input.is_action_just_pressed("build_trap")
	facing = _direcao_da_mira(dados, andar, delta)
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
		main.hud.toast("Solte para disparar. Botão direito ou Rolar cancela.")
	return true


func _fim_da_mira(disparou: bool) -> void:
	mira_acao = ""
	if is_instance_valid(_mira_no):
		_mira_no.sair(disparou)
	_mira_no = null


func _disparar(acao: String) -> void:
	match acao:
		"arma_especial", "arma_suprema":
			usar_arma(acao == "arma_suprema")
		"skill":
			_use_skill()
		"skill2":
			_use_skill2()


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
		var para := _para_o_cursor()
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


## O analógico direito já apontou nesta mira.
var _mira_no_analogico := false


func _girar_para(alvo: Vector3, passo: float) -> Vector3:
	return facing.rotated(Vector3.UP, clampf(facing.signed_angle_to(alvo, Vector3.UP), -passo, passo))


## Direção do jogador ao ponto do chão embaixo do cursor (zero se o cursor está em cima dele).
func _para_o_cursor() -> Vector3:
	if main == null or main.camera == null:
		return Vector3.ZERO
	var cam: Camera3D = main.camera
	var mp := get_viewport().get_mouse_position()
	var o := cam.project_ray_origin(mp)
	var d := cam.project_ray_normal(mp)
	if absf(d.y) <= 0.01:
		return Vector3.ZERO
	var para := (o + d * ((global_position.y + 0.8 - o.y) / d.y) - global_position) * Vector3(1, 0, 1)
	return para.normalized() if para.length() > 0.3 else Vector3.ZERO


func _input(event: InputEvent) -> void:
	if remoto:
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.4):
		_mira_mouse = false
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		_mira_mouse = true
	if event is InputEventMouseMotion and event.position.distance_to(_mouse_ult) > 2.0:
		_mouse_ult = event.position
		_mouse_t = Time.get_ticks_msec() / 1000.0


## Gira o corpo em direção a `facing` sem estalar (no golpe e no rolamento vira na hora).
func _virar_corpo(delta: float) -> void:
	var alvo := Util.yaw_for(facing)
	var vel_giro := GIRO_GOLPE if _golpe_pendente or dash_left > 0.0 else GIRO_VEL
	visual.rotation.y = rotate_toward(visual.rotation.y, alvo, vel_giro * delta)


func _attack(forte: bool = false, so_dano: bool = false) -> void:
	var w: Dictionary = Game.WEAPONS[weapon_id]
	var reach_max := float(w["alcance"]) + (CARGA_ALCANCE if forte else 0.0)
	if not so_dano:
		attack_cd = _recarga_golpe(forte)
		# o convidado manda o golpe que fez pela rede (anim_atual); no anfitrião não precisa repetir
		if not remoto or corpo == null:
			_anim_golpe(forte)
		Fx.play("golpe", -6.0 if not forte else -1.0, 0.15)
	if corpo == null:
		Combate.rastro(self, facing, reach_max, Combate.cor_da_arma(w, forte), forte)
	if forte:
		Util.ring(main, global_position, Color(1.0, 0.6, 0.25), reach_max)
	if Rede.cliente():
		# o golpe é calculado pelo anfitrião; aqui só a animação, o som e a sensação do acerto
		Rede.acao.rpc_id(1, "atacar", [facing, forte])
		var alvos_cli := _alvos_no_arco(reach_max, forte)
		if not alvos_cli.is_empty():
			_sentir_golpe(forte)
			PaisagemSonora.acerto(alvos_cli, forte, global_position, false)
		return

	var hit_enemy := false
	var dmg := float(w["dano"]) * damage_mult() * (CARGA_DANO if forte else 1.0)
	var acertos: Array = []
	var coleta0 := gather
	var colheu := false
	if forte:
		gather *= 2
	for t in get_tree().get_nodes_in_group("hittable"):
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		var reach: float = to.length() - float(t.hit_radius)
		if reach > reach_max:
			continue
		# o golpe carregado varre quase tudo em volta
		if to.length() > 0.3 and facing.dot(to.normalized()) < (-0.3 if forte else ARCO_DOT):
			continue
		var golpe := dmg
		# o golpe normal pega cheio no primeiro inimigo e mais fraco nos outros do arco
		if not forte and t.is_in_group("enemies") and not acertos.is_empty():
			golpe *= DANO_EXTRA
		if t.is_in_group("enemies"):
			hit_enemy = true
			if weapon_id == "martelo_pedra":
				t.burn(3.0)
				HabArma.visual(main, ["chama", t.global_position, 1.0, Color(1.0, 0.5, 0.18), 3.0], true)
			elif weapon_id == "machado_pedra" and randf() < 0.12:
				t.stun(0.4)
				HabArma.visual(main, ["tonto", t.global_position, 1.0, Color(0.8, 0.8, 0.85), 0.6], true)
			elif weapon_id == "cetro_brasa_negra":
				t.burn(2.0)
				HabArma.visual(main, ["chama_profana", t.global_position, 1.0, Game.WEAPONS[weapon_id]["cor"], 2.0], true)
			elif weapon_id == "lanca_sal":
				t.lentidao(1.5, 0.7)
				HabArma.visual(main, ["sal", t.global_position, 1.0, Color(0.95, 0.8, 0.88), 0.0], true)
			golpe = _habilidade_antes(t, golpe)
			acertos.append(t)
		if t.is_in_group("recursos"):
			colheu = true
		t.take_hit(golpe, self)
		if forte and is_instance_valid(t) and t.is_in_group("enemies"):
			t.stun(0.6)
	# árvores, pedras e sal do cenário (enfeites do mapa) também dão o recurso
	if not colheu and not hit_enemy and main != null and main.coleta != null:
		main.coleta.golpe(self, reach_max, forte)
	gather = coleta0
	if hit_enemy:
		if remoto:
			Fx.play_em("impacto", global_position, 0.0)
		else:
			Fx.play("impacto", 3.0 if forte else 0.0)
		PaisagemSonora.acerto(acertos, forte, global_position, remoto)
		if not remoto:
			_sentir_golpe(forte)
		_habilidade_depois(acertos, dmg)
		if Game.WEAPONS[weapon_id].has("suprema"):
			furia = mini(Game.SUPREMA_GOLPES, furia + (2 if forte else 1))


## Inimigos no alcance e na frente do golpe (o convidado usa para sentir o acerto na hora).
func _alvos_no_arco(reach_max: float, forte: bool) -> Array:
	var l: Array = []
	for t in inimigos():
		var to: Vector3 = t.global_position - global_position
		to.y = 0.0
		if to.length() - float(t.hit_radius) > reach_max:
			continue
		if to.length() > 0.3 and facing.dot(to.normalized()) < (-0.3 if forte else ARCO_DOT):
			continue
		l.append(t)
	return l


## Sensação do acerto para quem bateu: tremor, pausa curta na própria animação e um tranco na câmera.
func _sentir_golpe(forte: bool) -> void:
	Fx.shake(0.4 if forte else 0.15)
	Fx.pausa_acerto([modelo], 0.11 if forte else 0.06)
	if Rede.cliente():
		Fx.play("impacto", 3.0 if forte else 0.0)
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
			health = minf(max_health, health + dmg * 0.15)
			HabArma.visual(main, ["fio", alvo.global_position, 1.0, Color(0.7, 0.45, 1.0), 0.0, global_position], true)
	return dmg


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
				for e in get_tree().get_nodes_in_group("enemies"):
					if e != alvo and Util.flat_dist(e.global_position, centro) - float(e.hit_radius) < 2.8:
						e.take_hit(dmg * 0.5, self)
		"maca_fonte":
			golpes_fonte += 1
			if golpes_fonte >= 4 and not (minha_fonte != null and is_instance_valid(minha_fonte)):
				golpes_fonte = 0
				minha_fonte = HabArma.fonte(main, global_position, 4.5, 5.0, 7.0, 0.0, self)
		"badalo_arauto":
			hit_count += 1
			if hit_count % 5 == 0:
				HabArma.visual(main, ["badalada", global_position, 4.5, Color(1.0, 0.78, 0.3), 0.0], true)
				for e in get_tree().get_nodes_in_group("enemies"):
					if Util.flat_dist(e.global_position, global_position) - float(e.hit_radius) < 4.5:
						e.take_hit(30.0 * damage_mult(), self)
						if is_instance_valid(e):
							e.stun(1.5)
							HabArma.visual(main, ["tonto", e.global_position, 1.0, Color(1.0, 0.78, 0.3), 1.5], true)


## Lança Maré-de-Sal: uma onda corre 7 m para a frente e fere quem estiver na linha.
func _onda_de_sal(dmg: float, ja_feridos: Array) -> void:
	HabArma.visual(main, ["onda_sal", global_position, 7.0, Color(0.45, 0.8, 1.0), 0.0, facing], true)
	for e in get_tree().get_nodes_in_group("enemies"):
		if e in ja_feridos:
			continue
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var ao_longo := to.dot(facing)
		if ao_longo < 0.0 or ao_longo > 7.0 + float(e.hit_radius):
			continue
		if (to - facing * ao_longo).length() < 0.8 + float(e.hit_radius):
			e.take_hit(dmg, self)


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
	if perto_de_bardo():
		m *= TOADA_DANO
	return m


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
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < CANCAO_RAIO:
			p.cancao_left = maxf(p.cancao_left, 0.7)


## Notas lilases subindo em volta do bardo enquanto ele canta.
func mostrar_notas(ligar: bool) -> void:
	if not ligar:
		if is_instance_valid(_notas):
			_notas.emitting = false
			_notas.get_node("Roda").visible = false
		return
	if not is_instance_valid(_notas):
		_notas = Fx.embers(self, Vector3(0, 1.4, 0), 1.4, 30)
		var bolinha := SphereMesh.new()
		bolinha.radius = 0.09
		bolinha.height = 0.18
		var mn := StandardMaterial3D.new()
		mn.albedo_color = Color(0.85, 0.65, 1.0)
		mn.emission_enabled = true
		mn.emission = Color(0.75, 0.5, 1.0)
		mn.emission_energy_multiplier = 3.0
		mn.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mn.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mn.vertex_color_use_as_albedo = true
		bolinha.material = mn
		_notas.mesh = bolinha
		# o alcance da canção no chão
		var roda := MeshInstance3D.new()
		var disco := CylinderMesh.new()
		disco.top_radius = CANCAO_RAIO
		disco.bottom_radius = CANCAO_RAIO
		disco.height = 0.02
		disco.radial_segments = 48
		roda.mesh = disco
		var mr := StandardMaterial3D.new()
		mr.albedo_color = Color(0.75, 0.5, 1.0, 0.24)
		mr.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mr.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		roda.material_override = mr
		roda.position = Vector3(0, -1.35, 0)
		roda.name = "Roda"
		_notas.add_child(roda)
	_notas.emitting = true
	_notas.get_node("Roda").visible = true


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
	while meus.size() > LACOS_MAX:
		var velho = meus.pop_front()
		velho.remove_from_group("traps")
		velho.queue_free()
	Fx.play("pano", -2.0, 0.1)


## Soma de um efeito da árvore de habilidades do ofício atual.
func talento(chave: String) -> float:
	return Progressao.mod(oficio, arvore, chave)


func tem_q2() -> bool:
	return Progressao.tem_q2(oficio, arvore)


func recarga_q2() -> float:
	return float(Progressao.RECARGA_Q2.get(oficio, 20.0)) * maxf(0.3, 1.0 + talento("recarga2"))


func recarga_habilidade() -> float:
	return float(Game.OFICIOS[oficio]["recarga"]) * maxf(0.3, 1.0 + talento("recarga"))


## Especial (forte = false) ou Suprema (forte = true) da arma lendária na mão.
func usar_arma(forte: bool) -> void:
	var w: Dictionary = Game.WEAPONS.get(weapon_id, {})
	if not w.has("especial"):
		main.hud.toast("Só as armas lendárias têm Especial (%s) e Suprema (%s)." % [Game.tecla("arma_especial"), Game.tecla("arma_suprema")])
		return
	if forte and furia < Game.SUPREMA_GOLPES:
		main.hud.toast("%s: faltam %d golpes." % [w["suprema"]["nome"], Game.SUPREMA_GOLPES - furia])
		return
	if not forte and arma_cd > 0.0:
		main.hud.toast("%s: pronta em %d s." % [w["especial"]["nome"], int(ceil(arma_cd))])
		return
	if weapon_id == HabArma.CETRO:
		var acumulo := float(HabArma.PROFANO[1 if forte else 0]["acumulo"])
		_anim_conjurar(forte, acumulo)
		_trava_t = acumulo + 0.1
	else:
		_anim_golpe(false, true)
		_trava_t = 0.3
	if Rede.cliente():
		Rede.acao.rpc_id(1, "arma_hab", [forte, facing])
		return
	HabArma.usar(self, forte)


## Cetro de Brasa Negra: gesto de conjurar do corpo ("conjurar"/"conjurar_forte", Corpo.CONJURAR) com o pico da
## estocada no fim do acúmulo, quando o orbe sai (HabArma._orbe_profano). Sem corpo, o "attack" da Kenney no fim.
## Roda em quem controla o jogador; a animação chega aos outros pela rede (anim_atual: "golpe:conjurar:<n>").
func _anim_conjurar(forte: bool, acumulo: float) -> void:
	var nome := "conjurar_forte" if forte else "conjurar"
	var antes: float = corpo.tempo_pico(nome) if corpo != null else 0.13
	if acumulo > antes:
		await get_tree().create_timer(acumulo - antes, false).timeout
	if dead or not is_inside_tree() or weapon_id != HabArma.CETRO:
		return
	if corpo == null:
		_anim_golpe(false, true)
	else:
		corpo.golpear(false, true, nome)


func skill_ready() -> bool:
	return skill_cd <= 0.0


func _use_skill() -> void:
	if skill_cd > 0.0:
		main.hud.toast("Habilidade recarregando: %ds." % int(ceil(skill_cd)))
		return
	if Rede.cliente():
		# o efeito é do anfitrião; correr sobre a névoa é movimento, então acontece aqui também
		if oficio == "andarilho":
			mist_left = MIST_TIME
			if not is_instance_valid(mist_trail):
				mist_trail = Fx.embers(self, Vector3(0, 0.1, 0), 0.4, 20)
			mist_trail.emitting = true
		if oficio == "batedor":
			if _alvos_da_funda().is_empty():
				main.hud.toast("Nenhum Enfumado na sua frente.")
				return
			_arremesso()
		skill_cd = recarga_habilidade()
		Rede.acao.rpc_id(1, "habilidade", [facing])
		return
	if oficio == "fundidor":
		skill_cd = recarga_habilidade()
		Util.ring(main, global_position, Color(1.0, 0.6, 0.25), SHOCK_RADIUS)
		Fx.play("habilidade")
		Fx.shake(0.4)
		Fx.burst(global_position + Vector3(0, 0.3, 0), Color(1.0, 0.6, 0.25), 24, 7.0, 0.12, 0.5)
		for e in get_tree().get_nodes_in_group("enemies"):
			var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
			if d < SHOCK_RADIUS:
				e.take_hit(SHOCK_DAMAGE, self)
				e.stun(SHOCK_STUN, "fundidor")
	elif oficio == "armadilheiro":
		if main.try_build("armadilha", global_position + facing * 1.8, facing, self, true):
			skill_cd = recarga_habilidade()
	elif oficio == "cacador":
		_armar_laco()
	elif oficio == "bardo":
		skill_cd = recarga_habilidade()
		cantando_left = CANCAO_TEMPO
		_cancao_tick = 0.0
		Fx.play("sino", -6.0, 0.25)
		Util.ring(main, global_position, Color(0.8, 0.55, 1.0), CANCAO_RAIO)
		mostrar_notas(true)
	elif oficio == "batedor":
		_sling()
	elif oficio == "curandeira":
		skill_cd = recarga_habilidade()
		var circle = SaltCircle.new()
		circle.main = main
		circle.radius = SALT_RADIUS
		circle.duration = SALT_TIME
		main.add_child(circle)
		circle.global_position = Vector3(global_position.x, 0.02, global_position.z)
		Fx.play("sal")
	elif oficio == "andarilho":
		skill_cd = recarga_habilidade()
		mist_left = MIST_TIME
		if not is_instance_valid(mist_trail):
			mist_trail = Fx.embers(self, Vector3(0, 0.1, 0), 0.4, 20)
		mist_trail.emitting = true
		Fx.play("golpe", 0.0, 0.0)
	elif oficio == "sineiro":
		skill_cd = recarga_habilidade()
		Fx.play("sino", 0.0, 0.05)
		Util.ring(main, global_position, Color(1.0, 0.75, 0.3), BELL_RADIUS)
		for p in get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, global_position) < BELL_RADIUS:
				p.buff_left = BELL_TIME
		for s in get_tree().get_nodes_in_group("structures"):
			if Util.flat_dist(s.global_position, global_position) < BELL_RADIUS and "buff_left" in s:
				s.buff_left = BELL_TIME
		for e in get_tree().get_nodes_in_group("enemies"):
			if Util.flat_dist(e.global_position, global_position) < 5.0:
				e.stun(0.8, "sineiro")


func _alvos_da_funda() -> Array:
	return MiraDisparo.prever(inimigos(), global_position, facing, dados_da_mira("skill"))["alvos"]


## Batedor: gesto de arremessar por cima do ombro, com o corpo virado para o alvo.
func _arremesso() -> void:
	_trava_t = 0.3
	if remoto:
		return  # o gesto do convidado chega pela animação dele
	if corpo == null:
		_anim_golpe(false, true)
	else:
		corpo.golpear(false, false, "cima")


## Batedor: funda no Enfumado mais alinhado com a mira, dentro de um leque à frente.
func _sling() -> void:
	var alvos := _alvos_da_funda()
	if alvos.is_empty():
		if not remoto:
			main.hud.toast("Nenhum Enfumado na sua frente.")
		return
	var best: Node3D = alvos[0]
	_arremesso()
	skill_cd = recarga_habilidade()
	Fx.play("golpe", 0.0, 0.0)
	var stone := Util.mesh(main, Util.sphere(0.15), Color(0.6, 0.6, 0.62), Vector3.ZERO)
	stone.global_position = global_position + Vector3(0, 1.3, 0)
	var tw := stone.create_tween()
	tw.tween_property(stone, "global_position", best.global_position + Vector3(0, 1.0, 0), 0.15)
	tw.tween_callback(_sling_hit.bind(stone, best))


func _sling_hit(stone, target) -> void:
	if is_instance_valid(stone):
		stone.queue_free()
	if is_instance_valid(target):
		target.mark(MARK_TIME)
		target.take_hit(SLING_DAMAGE * damage_mult(), self)
		Fx.play("impacto")


const FRASCO_CURA := 0.4
const FRASCO_INTERVALO := 1.5


func frasco_max() -> int:
	var nv: int = main.bell.level if main != null and is_instance_valid(main.bell) else 1
	return 2 + nv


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
	frasco_cd = FRASCO_INTERVALO
	gesto("beber")
	if Rede.cliente():
		frasco -= 1
		Rede.acao.rpc_id(1, "frasco", [])
		Fx.play("sal", -4.0, 0.1)
		return
	beber_frasco()


## Anfitrião ou solo: a cura do frasco.
func beber_frasco() -> void:
	if frasco <= 0 or dead:
		return
	frasco -= 1
	var antes := health
	health = minf(max_health, health + max_health * FRASCO_CURA)
	if main.sem_cura_clima(self):
		health = antes
	if corpo != null and corpo.acao == "beber":
		# a cura vale já; o brilho sai no primeiro gole
		await get_tree().create_timer(0.42, false).timeout
		if dead or not is_inside_tree():
			return
	Fx.play("sal", -4.0, 0.1)
	Fx.burst(global_position + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.2), 14, 2.0, 0.08, 0.5)


## R: segunda habilidade do ofício (liberada na árvore de habilidades).
func _use_skill2() -> void:
	if not tem_q2():
		main.hud.toast("Segunda habilidade: aprenda %s na árvore (%s)." % [Progressao.NOME_Q2.get(oficio, "o 3º nó do galho do Ofício"), Game.tecla("arvore")])
		return
	if skill2_cd > 0.0:
		main.hud.toast("%s recarregando: %ds." % [Progressao.NOME_Q2.get(oficio, "R"), int(ceil(skill2_cd))])
		return
	if Rede.cliente():
		# o salto é movimento: acontece aqui; o efeito em volta é do anfitrião
		if oficio == "andarilho":
			_saltar()
		elif oficio == "batedor":
			_arremesso()
		skill2_cd = recarga_q2()
		Rede.acao.rpc_id(1, "habilidade2", [facing])
		return
	efeito_q2()


## Anfitrião ou solo: o efeito da segunda habilidade (para um convidado, depois que ele saltou lá).
func efeito_q2() -> void:
	if oficio == "armadilheiro":
		if not main.try_build("torre", global_position + facing * 2.6, facing, self, true):
			return
	skill2_cd = recarga_q2()
	Fx.play("habilidade")
	match oficio:
		"fundidor":
			protecao = maxf(protecao, 0.4)
			protecao_left = 6.0
			buff_left = maxf(buff_left, 6.0)
			Util.ring(main, global_position, Color(1.0, 0.45, 0.2), 2.5)
			Fx.burst(global_position + Vector3(0, 1.0, 0), Color(1.0, 0.5, 0.2), 20, 3.0, 0.12, 0.6)
		"batedor":
			_arremesso()
			for e in MiraDisparo.prever(inimigos(), global_position, facing, _dados_da_chuva())["alvos"]:
				e.mark(MARK_TIME)
				e.take_hit(SLING_DAMAGE * 0.8 * damage_mult(), self)
				Fx.burst(e.global_position + Vector3(0, 1.0, 0), Color(0.75, 0.75, 0.8), 8, 2.0, 0.08, 0.3)
		"curandeira":
			Util.ring(main, global_position, Color(0.95, 0.95, 1.0), 9.0)
			for p in get_tree().get_nodes_in_group("players"):
				if not p.dead and Util.flat_dist(p.global_position, global_position) < 9.0:
					p.health = minf(p.max_health, p.health + p.max_health * 0.35)
					p.slow_left = 0.0
					p.confused_left = 0.0
		"andarilho":
			if not remoto:
				_saltar()
			Util.ring(main, global_position, Color(0.55, 0.75, 1.0), 3.5)
			for e in get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, global_position) < 3.5 + float(e.hit_radius):
					e.stun(1.5, "andarilho")
					e.take_hit(SHOCK_DAMAGE * damage_mult(), self)
		"sineiro":
			Fx.play("sino", 0.0, 0.1)
			Util.ring(main, global_position, Color(1.0, 0.8, 0.4), 10.0)
			for s in get_tree().get_nodes_in_group("village"):
				if not "max_health" in s or not "health" in s:
					continue
				if float(s.health) <= 0.0 or Util.flat_dist(s.global_position, global_position) > 10.0:
					continue
				s.health = minf(float(s.max_health), float(s.health) + float(s.max_health) * 0.3)
				Fx.burst(s.global_position + Vector3(0, 1.5, 0), Color(1.0, 0.8, 0.4), 8, 2.0, 0.08, 0.4)
		"armadilheiro":
			Fx.play("construir")
		"bardo":
			Util.ring(main, global_position, Color(0.8, 0.55, 1.0), 9.0)
			for p in get_tree().get_nodes_in_group("players"):
				if not p.dead and Util.flat_dist(p.global_position, global_position) < 9.0:
					p.protecao = maxf(p.protecao, 0.3)
					p.protecao_left = maxf(p.protecao_left, 6.0)
					p.slow_left = 0.0
					p.confused_left = 0.0
		"cacador":
			Util.ring(main, global_position, Color(0.6, 0.45, 0.25), 7.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, global_position) < 7.0 + float(e.hit_radius):
					e.stun(2.0, "cacador")
					e.mark(4.0)


## Andarilho: salta 7 m para a frente (para onde estiver olhando), num arco de SALTO_DUR segundos com a
## animação de correr e pular.
func _saltar() -> void:
	var destino := global_position + facing * 7.0
	destino.y = main.altura(destino) + 0.3
	Fx.burst(global_position + Vector3(0, 0.5, 0), Color(0.6, 0.75, 1.0), 14, 3.0, 0.1, 0.4)
	_salto_de = global_position
	_salto_para = destino
	_salto_t = SALTO_DUR
	velocity = Vector3.ZERO
	_mov("salto")


func _no_salto(delta: float) -> void:
	_salto_t = maxf(0.0, _salto_t - delta)
	var f := 1.0 - _salto_t / SALTO_DUR
	var p := _salto_de.lerp(_salto_para, f)
	p.y += sin(f * PI) * SALTO_ALTURA
	global_position = p
	velocity = Vector3.ZERO
	if _salto_t <= 0.0:
		Fx.burst(global_position + Vector3(0, 0.5, 0), Color(0.6, 0.75, 1.0), 14, 3.0, 0.1, 0.4)
		Fx.smoke(global_position + Vector3(0, 0.2, 0), 0.5)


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
			corpo.movimento(corpo.CLIPE_SALTO)
		"topo":
			corpo.movimento(corpo.CLIPE_TOPO)
		"queda":
			corpo.movimento(corpo.CLIPE_QUEDA)


func take_damage(amount: float, from: Node3D = null) -> void:
	if dead:
		return
	if esquiva_left > 0.0:
		if not remoto and amount > 0.0:
			var agora := Time.get_ticks_msec() / 1000.0
			if agora > _aviso_esquiva:
				_aviso_esquiva = agora + 0.8
				Fx.float_text(global_position + Vector3(0, 2.0, 0), "Esquivou!", Color(0.7, 0.95, 1.0))
		return
	if main != null and main.get("teste_dev") != null and main.teste_dev.imortal:
		return
	if protecao_left > 0.0:
		amount *= 1.0 - protecao
	# na montaria de casco (Cascudo), o casco segura parte do golpe
	if montado and main != null:
		amount *= main.montarias.dado_da_montaria(peer_id, "casco", 1.0)
	health -= amount * (1.0 - defense - (CANCAO_DEFESA if cancao_left > 0.0 else 0.0))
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
		respawn_left = tempo_de_volta()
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


## Segurando E num aliado caído: ajoelhado, não anda.
func reerguendo() -> bool:
	return reviver_alvo != null and reviver_t > 0.0


## Segurar E perto de um aliado caído enche a barra; cheia, ele levanta (quem decide é o anfitrião).
func _levantar_aliado(delta: float, livre: bool) -> void:
	var alvo = aliado_caido_perto() if livre else null
	if alvo != reviver_alvo:
		reviver_alvo = alvo
		reviver_t = 0.0
		if alvo == null and corpo != null and corpo.acao == "reergue":
			corpo.parar_acao()
	if alvo == null:
		return
	if not Input.is_action_pressed("interact"):
		reviver_t = 0.0
		if corpo != null and corpo.acao == "reergue":
			corpo.parar_acao()
		return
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
	weapon.visible = true
	if corpo != null and corpo.clipes:
		corpo.levantar()
	else:
		Modelos.tocar(modelo, "idle", 0.0)
		if corpo != null:
			corpo.morto = false
	collision_layer = 0 if remoto else 1
	velocity = Vector3.ZERO
	if not remoto:
		main.hud.toast("Um aliado te levantou!")


## Cai (no anfitrião pela vida; no convidado quando a fotografia diz que caiu).
func cair_morto() -> void:
	dead = true
	Modelos.tocar(modelo, "death", 0.05)
	if corpo != null:
		corpo.morto = true
	weapon.visible = false
	collision_layer = 0
	if not remoto:
		if Rede.solo():
			main.hud.toast("Você caiu! Volta em %d segundos." % int(tempo_de_volta()))
		else:
			main.hud.toast("Você caiu! Volta no Sino em %d s, ou um aliado te levanta (segurando E perto)." % int(tempo_de_volta()))


func _respawn() -> void:
	dead = false
	health = max_health
	visual.visible = true
	weapon.visible = true
	Modelos.tocar(modelo, "idle", 0.0)
	if corpo != null:
		corpo.morto = false
		if corpo.suaviza != null:
			corpo.suaviza.cortar()
	collision_layer = 0 if remoto else 1
	mist_left = 0.0
	global_position = spawn_point
	alvo_pos = spawn_point
	velocity = Vector3.ZERO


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
