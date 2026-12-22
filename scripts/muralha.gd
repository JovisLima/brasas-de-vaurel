## Um trecho da muralha que cerca a vila. Os trechos sobem de nível juntos (paliçada → pedra → pedra-brasa)
## e podem ser consertados; trechos derrubados voltam no conserto.
## Os portões são à parte: cada um sobe de nível sozinho (tecla V perto dele) e fica fechado até alguém
## abrir (E abre, E de novo fecha). Fechado, ninguém atravessa: nem jogador, nem monstro (que bate nele).
## Aberto, passa quem quiser, Enfumados também. O colosso tira 15% da vida máxima do portão a cada golpe.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const BarraMundo = preload("res://scripts/barra_mundo.gd")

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
const PORTAO_TAM := Vector3(11.0, 6.0, 2.6)
## Fundo da bacia dos dois braseiros da portaria (medido na malha vil_portao.glb: as torres não são simétricas).
const BRASEIROS := [Vector3(-3.35, 5.55, 0.05), Vector3(2.95, 5.55, 0.05)]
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
## Portão: torres e arco do Tripo, com as laterais sólidas (ficam de pé quando as folhas caem).
var portaria: Node3D
## Mantido por compatibilidade com a vila (vila_arte marcava trechos com braseiro); o muro do Tripo já traz os seus.
var braseiro := false
var _abre := 0.0
## Portão aberto (E alterna). Fechado segura todo mundo.
var aberto := false
## Tranca do vão: corpo na camada das construções, que segura os jogadores quando o portão está fechado.
var tranca: StaticBody3D
var tranca_forma: CollisionShape3D
## Parte da vida máxima que cada golpe de colosso tira do portão.
const DANO_COLOSSO := 0.15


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
		BarraMundo.criar(self, PORTAO_TAM.y + 0.9, 3.0, Color(0.95, 0.55, 0.2))


func set_level(n: int, curar: bool) -> void:
	level = n
	for c in visual.get_children():
		c.queue_free()
	if portao:
		_montar_portao()
		var frac := health / max_health if max_health > 0.0 and not curar else 1.0
		max_health = VIDA_PORTAO[level - 1]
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
		reerguer()


## Portaria do Tripo (assets/modelos/tripo/vil_portao.glb) com duas folhas que giram para abrir no arco.
## Nível 1: madeira. Nível 2: cintas de ferro, pontas e braseiros maiores. Nível 3: ferro com veios
## de brasa e a pedra da portaria acesa por dentro.
func _montar_portao() -> void:
	folhas.clear()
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
			Util.collider(lados, caixa, Vector3(ARCO_X + lado * (dentro + larg * 0.5), 1.5, 0))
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
		var placa := Util.sign_label(portaria, nome, Vector3(0, PORTAO_TAM.y + 0.6, 0))
		placa.pixel_size = 0.008
		placa.modulate = Color(0.95, 0.85, 0.65, 0.85)
		placa.name = "Placa"


func _process(delta: float) -> void:
	if not portao or folhas.is_empty():
		return
	# só abre quando alguém abre (E); o som toca no começo do movimento
	var quer := 1.0 if aberto and health > 0.0 else 0.0
	if quer > 0.0 and _abre <= 0.0 or quer <= 0.0 and _abre >= 1.0:
		Fx.play_em("portao_abre", global_position + Vector3(0, 1.2, 0), -8.0, 0.1, 0.8 if quer > 0.0 else 0.7)
	_abre = move_toward(_abre, quer, delta * 1.6)
	for f in folhas:
		# o -Z local aponta para fora da vila: as folhas abrem para dentro (+Z)
		f[0].rotation.y = float(f[1]) * _abre * 1.5


## E perto do portão: abre ou fecha. Devolve o aviso para quem apertou.
func alternar(_quem = null) -> String:
	if caido():
		return "%s está no chão. Conserte a muralha para reerguer." % nome
	definir_aberto(not aberto)
	return "%s aberto. E de novo fecha." % nome if aberto else "%s fechado." % nome


## Abre ou fecha (também usado pelo convidado com o que o anfitrião mandou).
func definir_aberto(sim: bool) -> void:
	aberto = sim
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


## Conserta por completo; se o trecho tinha caído, ele volta.
func reerguer() -> void:
	health = max_health
	visual.visible = true
	shape_node.set_deferred("disabled", false)
	if not is_in_group("village"):
		add_to_group("village")
	_atualizar_trancas()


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
	Util.flash(body_mesh, base_color)
	if portao:
		Fx.play_em("portao_golpe", global_position + Vector3(0, 1.2, 0), -4.0, 0.15)
	if health <= 0.0:
		health = 0.0
		visual.visible = false
		shape_node.set_deferred("disabled", true)
		if tranca_forma != null:
			tranca_forma.set_deferred("disabled", true)
		remove_from_group("village")
		Fx.play("estrondo", -6.0)
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.55, 0.42, 0.3), 16 if not portao else 30, 5.0, 0.15, 0.6)
		if main != null:
			if portao:
				main.portao_caiu(self)
			else:
				main.hud.toast("Um trecho da muralha caiu!")


## Coop (convidado): vida que o anfitrião mandou; mostra ou esconde o trecho caído.
func aplicar_vida(h: float) -> void:
	if h < health and h > 0.0:
		Util.flash(body_mesh, base_color)
	if portao and health > 0.0 and h <= 0.0:
		Fx.play("estrondo", -6.0)  # o aviso vem do anfitrião
	health = h
	var de_pe := h > 0.0
	if visual.visible != de_pe:
		visual.visible = de_pe
		shape_node.set_deferred("disabled", not de_pe)
		_atualizar_trancas()
