## Um trecho da muralha que cerca a vila. Os trechos sobem de nível juntos (paliçada → pedra → pedra-brasa)
## e podem ser consertados; trechos derrubados voltam no conserto.
## Os portões são à parte: cada um sobe de nível sozinho (tecla V perto dele) e fica fechado até alguém
## abrir (F abre, F de novo fecha). Fechado, ninguém atravessa: nem jogador, nem monstro (que bate nele).
## Os vigias os abrem de manhã e fecham ao anoitecer (patrulha.gd). Quem anda pela vila e acha um fechado:
## `abrir_para(quem)` antes de passar e `passou(quem)` depois; ele se fecha atrás do último.
## Aberto, passa quem quiser, Enfumados também. O colosso tira 15% da vida máxima do portão a cada golpe.
## Quando a vida do portão acaba, seja quem for que bateu, a portaria inteira desaba: os pedaços caem, o muro
## dos dois lados tomba junto e fica uma ruína com o meio livre (LIVRE) até alguém consertar.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const BarraMundo = preload("res://scripts/barra_mundo.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")

## Vida de cada trecho por nível (índice 0 = nível 1).
const VIDA := [200.0, 420.0, 700.0]
## Vida de cada portão por nível: é só neles (e nas torres) que os monstros batem.
const VIDA_PORTAO := [480.0, 850.0, 1300.0]
const LARGURA := 2.6
## Meia largura do vão do portão (igual ao PORTAO_MEIO do main).
const PORTAO_MEIO := 3.4
## Camada que só os Enfumados enxergam: o portão segura os monstros e deixa os moradores passarem.
const CAMADA_PORTAO := 128
## Trecho da muralha por nível (assets/modelos/tripo/vil_muro_n1..n3.glb): largura, altura e fundo em metros.
## Nível 1 paliçada sobre pedras, nível 2 pedra com passarela, nível 3 pedra com ameias e estandartes.
const MURO_TAM := [Vector3(LARGURA + 0.2, 2.1, 0.9), Vector3(LARGURA + 0.2, 2.5, 1.0), Vector3(LARGURA + 0.2, 2.7, 1.0)]
## Portaria do Tripo (vil_portao.glb): duas torres com braseiro e um arco no meio.
const PORTAO_TAM := Vector3(11.0, 5.594, 2.6)
## Leito de brasas dos dois braseiros da portaria (medido na malha vil_portao.glb: as torres não são simétricas).
const BRASEIROS := [Vector3(-3.34, 5.51, 0.04), Vector3(2.97, 5.51, 0.0)]
## Meia largura e altura do arco da portaria, onde ficam as folhas.
## (o arco do arquivo tem 0,22 de largura e 0,3 de altura, um pouco fora do centro)
const ARCO_MEIO := 1.2
const ARCO_ALTO := 2.8
const ARCO_X := -0.25

var main
var level := 1
var max_health := 200.0
var health := 200.0
var hit_radius := 1.0
var kind := "muralha"
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var visual: Node3D
var shape_node: CollisionShape3D
## Portão: segura os monstros, abre as folhas quando alguém da vila chega perto.
var portao := false
var nome := ""
## Direção do portão a partir do centro da vila (para fora).
var dir := Vector3.FORWARD
var folhas: Array = []
var _folhas_giradas := false  # já estão no ângulo de `_abre`
## Portão: torres e arco do Tripo, com as laterais sólidas (ficam de pé quando as folhas caem).
var portaria: Node3D
## Mantido por compatibilidade com a vila (vila_arte marcava trechos com braseiro); o muro do Tripo já traz os seus.
var braseiro := false
var _abre := 0.0
## Portão aberto (E alterna). Fechado segura todo mundo.
var aberto := false
## Um Sabotador arrancou a tranca (arrombar): segundos até ele voltar a fechar. Só no anfitrião.
var sem_tranca := 0.0
## Quem pediu para passar pelo portão fechado (abrir_para): com o último que passa, ele se fecha de novo.
var _passando: Array = []
## Tranca do vão: corpo na camada das construções, que segura os jogadores quando o portão está fechado.
var tranca: StaticBody3D
var tranca_forma: CollisionShape3D
## Parte da vida máxima que cada golpe de colosso tira do portão.
const DANO_COLOSSO := 0.15
## Portaria quebrada em pedaços: a animação da queda e a ruína (tools/fraturar_portao.py).
const QUEDA := "res://assets/modelos/tripo/vil_portao_queda.glb"
## Meia largura (m) que fica livre no meio da ruína: cabe o colosso mais largo.
const LIVRE := 5.0
## Quanto os monstros esperam o entulho cair antes de passar.
const ESPERA_QUEDA := 2.6
## Quem está a menos disto (m) do portão quando ele desaba é jogado para trás (RECUO, m/s) e espera.
const PERTO_QUEDA := 9.0
const RECUO := 11.0
## Monstro a menos disto não deixa reerguer a portaria em volta dele; o colosso, maior, conta de mais longe.
const ESCOMBROS := 7.0
const PERTO_COLOSSO := 14.0
## A portaria desabou: a vida do portão acabou.
var desabado := false
## Trecho de muro que tombou junto com a portaria do lado.
var tombado := false
var ruina: Node3D
var _tombo: Tween
var _barra: Node3D
var _lados: Array[CollisionShape3D] = []


func _ready() -> void:
	add_to_group("muralha")
	add_to_group("village")
	var shape := BoxShape3D.new()
	shape.size = Vector3(LARGURA, 2.2, 0.7)
	if portao:
		kind = "portao"
		add_to_group("portoes")
		hit_radius = 0.4
		shape.size = Vector3(PORTAO_MEIO * 2.0, 2.6, 0.7)
		collision_layer = CAMADA_PORTAO
		collision_mask = 0
	shape_node = Util.collider(self, shape, Vector3(0, shape.size.y * 0.5, 0))
	if portao:
		# a tranca segura os jogadores (camada das construções, que o jogador e os moradores enxergam)
		tranca = StaticBody3D.new()
		tranca.collision_layer = 16
		tranca.collision_mask = 0
		add_child(tranca)
		var ts := BoxShape3D.new()
		ts.size = Vector3(ARCO_MEIO * 2.0 + 0.4, 3.0, 0.6)
		tranca_forma = Util.collider(tranca, ts, Vector3(ARCO_X, 1.5, 0))
	visual = Node3D.new()
	add_child(visual)
	set_level(level, true)
	if portao:
		# barra de vida do portão: aparece quando ele leva dano e só enche de novo no conserto
		_barra = BarraMundo.criar(self, PORTAO_TAM.y + 1.3, 3.0, Color(0.95, 0.55, 0.2))


func set_level(n: int, curar: bool) -> void:
	var subiu := n > level
	level = n
	for c in visual.get_children():
		c.queue_free()
	if portao:
		_montar_portao()
		# no convidado a vida nova chega antes do nível: sem o limite, passaria da máxima
		var frac := minf(health / max_health, 1.0) if max_health > 0.0 and not curar else 1.0
		max_health = VIDA_PORTAO[level - 1]
		if subiu and Obra.em_jogo(main):
			Obra.melhora(main, global_position, _planta(), PORTAO_TAM.y, global_rotation.y)
		if curar:
			reerguer()
		elif health > 0.0:
			health = max_health * frac
		return
	# a frente do modelo (+Z no arquivo) olha para fora da vila (-Z local do trecho)
	var muro := Tripo.objeto(visual, "vil_muro_n%d" % level, MURO_TAM[level - 1], PI)
	muro.set_meta("arquivo", "vil_muro_n%d" % level)
	body_mesh = Modelos.malha(muro)
	max_health = VIDA[level - 1]
	if curar:
		reerguer(subiu)


## Portaria do Tripo (assets/modelos/tripo/vil_portao.glb) com duas folhas que giram para abrir no arco.
## Nível 1: madeira. Nível 2: cintas de ferro, pontas e braseiros maiores. Nível 3: ferro com veios
## de brasa e a pedra da portaria acesa por dentro.
func _montar_portao() -> void:
	folhas.clear()
	_folhas_giradas = false
	var madeira := Color(0.45, 0.3, 0.18) if level < 3 else Color(0.3, 0.28, 0.3)
	var cinta := Color(0.35, 0.35, 0.38) if level < 3 else Color(0.85, 0.35, 0.1)
	# a portaria (torres e arco) fica de pé mesmo quando o portão cai: só as folhas quebram
	if portaria == null:
		portaria = Node3D.new()
		add_child(portaria)
		# o modelo olha para +Z; o -Z local do portão aponta para fora da vila, então gira meia volta
		var casa := Tripo.objeto(portaria, "vil_portao", PORTAO_TAM, PI)
		casa.set_meta("arquivo", "vil_portao")
		# fogo aceso nos braseiros das duas torres da portaria
		for onde in BRASEIROS:
			Fx.fogo(portaria, onde, 0.95)
		body_mesh = Modelos.malha(casa)
		# laterais de pedra da portaria: ninguém atravessa (o vão do arco fica com as folhas)
		var lados := StaticBody3D.new()
		portaria.add_child(lados)
		for lado in [-1.0, 1.0]:
			var caixa := BoxShape3D.new()
			# um pouco mais de folga que o arco, para ninguém enroscar na quina
			var dentro := ARCO_MEIO + 0.3
			var larg := PORTAO_TAM.x * 0.5 - dentro
			caixa.size = Vector3(larg, 3.0, PORTAO_TAM.z * 0.8)
			_lados.append(Util.collider(lados, caixa, Vector3(ARCO_X + lado * (dentro + larg * 0.5), 1.5, 0)))
	var mat := body_mesh.material_override as StandardMaterial3D
	if mat != null:
		mat.emission_enabled = level >= 3
		mat.emission = Color(1.0, 0.45, 0.15)
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 0.1 if level >= 3 else 0.0
		mat.set_meta("brilho_base", 0.1 if level >= 3 else 0.0)
		mat.set_meta("cor_brilho", mat.emission)
	if level >= 2:
		# chama maior nos braseiros das duas torres da portaria
		for onde in BRASEIROS:
			var b := Node3D.new()
			visual.add_child(b)
			b.position = onde + Vector3(0, 0.2, 0)
			# o braseiro já vem no modelo: o nível acrescenta brasas soltas e luz
			Fx.embers(b, Vector3(0, 0.25, 0), 0.25, 8 if level < 3 else 14)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.55, 0.2)
			l.omni_range = 5.0 if level < 3 else 7.0
			b.add_child(l)
	for lado in [-1.0, 1.0]:
		# folha presa no pilar, gira para dentro da vila
		var eixo := Node3D.new()
		eixo.position = Vector3(ARCO_X + lado * (ARCO_MEIO - 0.05), 0, 0)
		visual.add_child(eixo)
		var largura := ARCO_MEIO - 0.08
		Util.mesh(eixo, Util.box(Vector3(largura, ARCO_ALTO - 0.4, 0.22)), madeira, Vector3(-lado * largura * 0.5, (ARCO_ALTO - 0.4) * 0.5, 0))
		for h in [0.5, 1.4, 2.4]:
			Util.mesh(eixo, Util.box(Vector3(largura, 0.14, 0.26)), cinta, Vector3(-lado * largura * 0.5, h, 0), 0.8 if level >= 3 else 0.0)
		if level >= 2:
			for i in 3:
				Util.mesh(eixo, Util.cyl(0.0, 0.09, 0.35, 6), Color(0.55, 0.55, 0.58), Vector3(-lado * (0.25 + 0.4 * i), ARCO_ALTO - 0.25, 0))
		folhas.append([eixo, lado])
	if nome != "" and portaria.get_node_or_null("Placa") == null:
		var placa := Util.sign_label(portaria, nome, Vector3(0, PORTAO_TAM.y + 1.0, 0))
		placa.pixel_size = 0.008
		placa.modulate = Color(0.95, 0.85, 0.65, 0.85)
		placa.name = "Placa"


func _process(delta: float) -> void:
	sem_tranca = maxf(0.0, sem_tranca - delta)
	if not portao or folhas.is_empty():
		return
	# só abre quando alguém abre (F); o som toca no começo do movimento
	var quer := 1.0 if aberto and health > 0.0 else 0.0
	if quer > 0.0 and _abre <= 0.0 or quer <= 0.0 and _abre >= 1.0:
		Fx.play_em("portao_abre", global_position + Vector3(0, 1.2, 0), -8.0, 0.1, 0.8 if quer > 0.0 else 0.7)
	if _abre == quer and _folhas_giradas:
		return  # parado: girar as folhas para o mesmo lugar ainda refazia as contas da malha todo quadro
	_abre = move_toward(_abre, quer, delta * 1.6)
	_folhas_giradas = true
	for f in folhas:
		# o -Z local aponta para fora da vila: as folhas abrem para dentro (+Z)
		f[0].rotation.y = float(f[1]) * _abre * 1.5


## E perto do portão: abre ou fecha. Devolve o aviso para quem apertou.
func alternar(_quem = null) -> String:
	if caido():
		return "%s está no chão. Conserte a muralha para reerguer." % nome
	if aberto and sem_tranca > 0.0:
		return "%s está sem tranca: fecha em %d s." % [nome, ceili(sem_tranca)]
	definir_aberto(not aberto)
	return "%s aberto. {interact} de novo fecha." % nome if aberto else "%s fechado." % nome


## Abre ou fecha, e fica assim (também usado pelo convidado com o que o anfitrião mandou).
func definir_aberto(sim: bool) -> void:
	aberto = sim
	_passando.clear()
	_atualizar_trancas()


## Anfitrião: arrancaram a tranca (ordem/sabotador.gd). Abre, e por `tempo` s ninguém o fecha.
func arrombar(tempo: float) -> void:
	if caido():
		return
	definir_aberto(true)
	sem_tranca = tempo


## Anfitrião: `quem` (um vigia, a Caravana) vai passar. O portão fechado se abre e continua aberto até todos os que pediram
## avisarem que passaram (passou); o que já estava aberto fica como está. Pode ser chamado a cada passo, enquanto a pessoa
## se aproxima. Se no meio disso um jogador abrir ou fechar, vale o que ele fez.
func abrir_para(quem: Node) -> void:
	if caido() or (aberto and _passando.is_empty()) or quem in _passando:
		return
	_passando.append(quem)
	aberto = true
	_atualizar_trancas()


## Anfitrião: `quem` já passou, ou desistiu. Se o portão só estava aberto para ele, fecha.
func passou(quem: Node) -> void:
	if _passando.is_empty():
		return
	_passando = _passando.filter(func(q) -> bool: return is_instance_valid(q) and q != quem)
	if _passando.is_empty():
		aberto = false
		_atualizar_trancas()


## Fechado e de pé: tranca jogadores (camada 16) e monstros (CAMADA_PORTAO). Aberto ou caído: passa todo mundo.
func _atualizar_trancas() -> void:
	if not portao:
		return
	var segura := health > 0.0 and not aberto
	if shape_node != null:
		shape_node.set_deferred("disabled", not segura)
	if tranca_forma != null:
		tranca_forma.set_deferred("disabled", not segura)


## Ponto do portão onde um monstro em `de` bate: o mais perto dele, ao longo do vão.
func ponto_de_ataque(de: Vector3) -> Vector3:
	var lado := dir.cross(Vector3.UP).normalized()
	var off := clampf((de - global_position).dot(lado), -PORTAO_MEIO * 0.8, PORTAO_MEIO * 0.8)
	return global_position + lado * off


## Conserta por completo; se o trecho tinha caído, ele volta. `novo`: acabou de subir de nível.
func reerguer(novo: bool = false) -> void:
	var no_chao := novo or desabado or tombado or health <= 0.0
	var falta := health < max_health * 0.98
	if desabado:
		_erguer_portaria()
	_destombar()
	health = max_health
	visual.visible = true
	shape_node.set_deferred("disabled", false)
	if not is_in_group("village"):
		add_to_group("village")
	_atualizar_trancas()
	if no_chao or falta:
		_mostrar_conserto(no_chao)


# ---- o que se vê (scripts/vfx_mundo/obra.gd); roda em cada computador

## Meias medidas da planta, em metros.
func _planta() -> Vector2:
	var t: Vector3 = PORTAO_TAM if portao else MURO_TAM[level - 1]
	return Vector2(t.x, t.z) * 0.5


## Do que é feito: a paliçada é de madeira, a portaria e os muros seguintes, de pedra.
func _materia() -> String:
	return "madeira" if level == 1 and not portao else "pedra"


func _mostrar_conserto(no_chao: bool) -> void:
	if Obra.em_jogo(main):
		Obra.trecho_refeito(main, self, _planta(), PORTAO_TAM.y if portao else MURO_TAM[level - 1].y, _materia(), no_chao)


## Levou um golpe de `de` (null no convidado, que só vê a vida cair). No portão, batem nas folhas: de madeira até o nível 2.
func _mostrar_golpe(de: Node3D = null) -> void:
	Util.flash(body_mesh, base_color)
	if not Obra.em_jogo(main):
		return
	var forca := 1.0
	var onde := Vector3.INF
	if de != null and is_instance_valid(de):
		onde = de.global_position
		forca = 1.8 if de.get("is_colossus") == true else 1.0
	else:
		onde = Obra.quem_bate(self, global_position)
	if portao:
		Obra.apanha(main, self, onde, "madeira" if level < 3 else "ferro", 0.35, 1.5, ponto_de_ataque(onde), forca)
	else:
		Obra.apanha(main, self, onde, _materia(), 0.5, 1.1, global_position, forca)


## O trecho veio abaixo (a portaria tem a queda dela: _poeira).
func _mostrar_queda(de: Node3D = null) -> void:
	if not portao and Obra.em_jogo(main):
		Obra.cai(main, global_position, _planta(), MURO_TAM[level - 1].y, global_rotation.y, _materia(), false, de.global_position if de != null and is_instance_valid(de) else Obra.quem_bate(self, global_position))


func caido() -> bool:
	return health <= 0.0


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	if portao and _from != null and is_instance_valid(_from) and _from.get("is_colossus") == true:
		# cada golpe do colosso tira 15% da vida máxima do portão, qualquer que seja o nível
		health -= max_health * DANO_COLOSSO
	else:
		# Pedra-Eco (recompensa do Eco-de-Pedra): portões e muralha levam 30% menos dano
		health -= amount * (0.85 if level >= 3 else 1.0) * (0.7 if Game.unlocks.has("pedra_eco") else 1.0) * (main.protecao_da_obra(self) if main != null else 1.0)
	_mostrar_golpe(_from)
	if portao:
		Fx.play_em("portao_golpe", global_position + Vector3(0, 1.2, 0), -4.0, 0.15)
		_adiantar_queda()
	if health <= 0.0:
		health = 0.0
		visual.visible = false
		shape_node.set_deferred("disabled", true)
		if tranca_forma != null:
			tranca_forma.set_deferred("disabled", true)
		remove_from_group("village")
		Fx.play("estrondo", -6.0)
		_mostrar_queda(_from)
		if portao:
			_derrubar()
		if main != null:
			if portao:
				main.portao_caiu(self)
			else:
				main.hud.toast("Um trecho da muralha caiu!")


## Coop (convidado): vida que o anfitrião mandou; mostra ou esconde o trecho caído. `ja`: acabou de entrar na
## partida, e o que está no chão caiu antes disso.
func aplicar_vida(h: float, ja: bool = false) -> void:
	var ruiu := h < 0.0  # -1: a portaria desabou, ou este trecho tombou com ela (vida_rede)
	h = maxf(h, 0.0)
	var antes := health
	var no_chao := desabado or tombado or antes <= 0.0
	if portao and desabado and not ruiu:
		_erguer_portaria()
	elif portao and ruiu and not desabado:
		desabar(ja)
	if not portao and ruiu != tombado:
		if ruiu:
			tombar(ja)
		else:
			_destombar()
	if h > 0.0 and h < health - main.incendios.perda_por_foto(self):
		_mostrar_golpe()
	if portao and health > 0.0 and h <= 0.0 and not ja:
		Fx.play("estrondo", -6.0)  # o aviso vem do anfitrião
	health = h
	_atualizar_trancas()  # desabar() acima ainda viu a vida antiga
	_adiantar_queda()
	var de_pe := h > 0.0
	if visual.visible != (de_pe or tombado):
		visual.visible = de_pe or tombado
		shape_node.set_deferred("disabled", not de_pe)
		_atualizar_trancas()
	if ja:
		return
	if antes > 0.0 and h <= 0.0 and not ruiu:
		_mostrar_queda()
	elif h > 0.0 and (no_chao or (h - antes > max_health * 0.02 and absf(h - max_health) < 0.5)):
		_mostrar_conserto(no_chao)


## Vida para a rede: -1 quando a portaria desabou (ou este trecho tombou junto com ela).
func vida_rede() -> float:
	return -1.0 if desabado or tombado else health


# ---------------------------------------------------------------- a portaria desaba

## Anfitrião: a vida acabou e a portaria desaba. Leva junto o muro dos dois lados; os monstros que estavam
## na frente dela são jogados para trás e esperam o entulho assentar. `ja`: já estava no chão (salvamento).
func _derrubar(ja: bool = false) -> void:
	desabar(ja)
	for m in _vizinhos():
		m.health = 0.0
		m.remove_from_group("village")
		m.tombar(ja)
	if ja:
		return
	for e in _monstros_perto(PERTO_QUEDA):
		if not e.is_colossus and e.voo <= 0.0:
			e.knockback = dir * (RECUO if (e.global_position - global_position).dot(dir) >= 0.0 else -RECUO)
		e.esperar_queda(ESPERA_QUEDA)


## Salvamento: o portão volta com a vida que tinha (fração da máxima) ou, em -1, já desabado.
func restaurar(fracao: float) -> void:
	reerguer()
	if fracao >= 0.0:
		health = max_health * clampf(fracao, 0.01, 1.0)
		return
	health = 0.0
	remove_from_group("village")
	_derrubar(true)


## Monstros vivos a menos de `raio` do portão (o colosso conta de mais longe). Os animais não entram.
func _monstros_perto(raio: float) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e) -> bool:
		return e.bicho == "" and e.health > 0.0 \
			and Util.flat_dist(e.global_position, global_position) < (PERTO_COLOSSO if e.is_colossus else raio))


## Monstro em cima do entulho, que não deixa reerguer a portaria em volta dele (null = ninguém).
func em_cima() -> Node3D:
	var l := _monstros_perto(ESCOMBROS) if desabado else []
	return l[0] if not l.is_empty() else null


## Trechos de muro que ficam dentro do vão da ruína.
func _vizinhos() -> Array:
	var r: Array = []
	var lado := dir.cross(Vector3.UP).normalized()
	for m in get_tree().get_nodes_in_group("muralha"):
		if m.portao:
			continue
		var d: Vector3 = m.global_position - global_position
		if absf(d.dot(dir)) < 4.0 and absf(d.dot(lado)) - LARGURA * 0.5 < LIVRE:
			r.append(m)
	return r


## Portão pela metade: a ruína já vai carregando em segundo plano, para a tela não travar na hora da queda.
func _adiantar_queda() -> void:
	if portao and health > 0.0 and health < max_health * 0.5 \
			and ResourceLoader.load_threaded_get_status(QUEDA) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(QUEDA)


func _cena_da_queda() -> Node3D:
	if ResourceLoader.load_threaded_get_status(QUEDA) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		return ResourceLoader.load_threaded_get(QUEDA).instantiate()
	return load(QUEDA).instantiate()


## Troca a portaria pelos pedaços dela e toca a queda; no fim, uma malha só com tudo onde parou.
## Roda em cada computador (o convidado, por aplicar_vida). `ja`: sem queda, só a ruína.
func desabar(ja: bool = false) -> void:
	if desabado:
		return
	desabado = true
	definir_aberto(false)
	if _barra != null:
		_barra.process_mode = Node.PROCESS_MODE_DISABLED  # nada de barra vazia no ar por cima da ruína
		_barra.visible = false
	visual.visible = false
	portaria.visible = false
	for f in _lados:
		f.set_deferred("disabled", true)
	_atualizar_trancas()
	ruina = Node3D.new()
	ruina.rotation.y = PI  # como a portaria: a frente do arquivo (+Z) olha para fora
	add_child(ruina)
	var cena := _cena_da_queda()
	ruina.add_child(cena)
	var pecas := cena.get_node("cacos") as Node3D
	var resto := cena.get_node("ruina") as MeshInstance3D
	# mesmo material fosco da portaria de pé
	var mat := body_mesh.material_override
	resto.material_override = mat
	for m in pecas.find_children("*", "MeshInstance3D", true, false):
		m.material_override = mat
	resto.visible = ja
	var ap := cena.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	if ja:
		pecas.queue_free()
		ap.queue_free()
	else:
		ap.play("cair")
		ap.animation_finished.connect(func(_n) -> void:
			resto.visible = true
			pecas.queue_free()
			ap.queue_free())
	# os montes seguram quem anda; o colosso (que não enxerga a camada 64) passa pelo meio
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 64
	corpo.collision_mask = 0
	ruina.add_child(corpo)
	for l in [-1.0, 1.0]:
		var c := BoxShape3D.new()
		c.size = Vector3(2.8, 1.6, 5.0)
		Util.collider(corpo, c, Vector3(l * (LIVRE + 1.9), 0.8, -0.6))
	if not ja:
		_poeira()


func _poeira() -> void:
	Fx.play_em("estrondo", global_position, 4.0, 0.05, 0.75)
	_tremer(0.7)
	Obra.portaria(main, global_position, dir, PORTAO_TAM.x * 0.5)
	# os blocos batem no chão um instante depois
	get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
		if not is_instance_valid(self) or not desabado:
			return
		Fx.play_em("estrondo", global_position, 0.0, 0.1, 1.1)
		_tremer(0.35)
		Obra.portaria(main, global_position - dir * 1.0, dir, PORTAO_TAM.x * 0.6, 0.6))


## Treme a tela, menos para quem está longe do portão.
func _tremer(forca: float) -> void:
	var longe := 0.0
	if main != null and is_instance_valid(main.player):
		longe = Util.flat_dist(main.player.global_position, global_position)
	var f := clampf(1.0 - (longe - 20.0) / 60.0, 0.0, 1.0)
	if f > 0.0:
		Fx.shake(forca * f)


func _erguer_portaria() -> void:
	desabado = false
	if _barra != null:
		_barra.process_mode = Node.PROCESS_MODE_INHERIT
	if is_instance_valid(ruina):
		ruina.queue_free()
	ruina = null
	portaria.visible = true
	for f in _lados:
		f.set_deferred("disabled", false)
	# o muro que caiu junto volta com ela
	for m in _vizinhos():
		if m.tombado and not Rede.cliente():
			m.reerguer()


## Este trecho cai para fora do vão e fica deitado ao lado da ruína (`ja`: já estava caído).
func tombar(ja: bool = false) -> void:
	tombado = true
	visual.visible = true
	shape_node.set_deferred("disabled", true)
	var g = null
	for p in get_tree().get_nodes_in_group("portoes"):
		if g == null or p.global_position.distance_to(global_position) < g.global_position.distance_to(global_position):
			g = p
	var lado: Vector3 = g.dir.cross(Vector3.UP).normalized()
	var d: float = (global_position - g.global_position).dot(lado)
	# encostado no lado de fora do monte, sem nada dentro do vão
	var onde: Vector3 = g.global_position + lado * signf(d) * maxf(absf(d), LIVRE + LARGURA * 0.5 + 0.3) + g.dir * (1.2 + 0.5 * absf(sin(d * 7.0)))
	var fim := to_local(Vector3(onde.x, main.altura(onde) if main != null else onde.y, onde.z)) + Vector3(0, 0.35, 0)
	var deitado := Vector3(-1.4, 0.35 * sin(d * 5.0), 0.12 * cos(d * 3.0))
	if ja:
		visual.position = fim
		visual.rotation = deitado
		return
	_tombo = visual.create_tween().set_parallel()
	_tombo.tween_property(visual, "position", fim, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tombo.tween_property(visual, "rotation", deitado, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _destombar() -> void:
	if not tombado:
		return
	tombado = false
	if _tombo != null:
		_tombo.kill()
	visual.transform = Transform3D.IDENTITY
