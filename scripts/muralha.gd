## Um trecho da muralha que cerca a vila. A muralha inteira sobe de nível junto
## (paliçada → pedra → pedra-brasa) e pode ser consertada; trechos derrubados voltam no conserto.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const VilaArte = preload("res://scripts/vila_arte.gd")

## Vida de cada trecho por nível (índice 0 = nível 1).
const VIDA := [200.0, 420.0, 700.0]
## Vida de cada portão por nível: é só neles (e nas torres) que os monstros batem.
const VIDA_PORTAO := [480.0, 850.0, 1300.0]
const LARGURA := 2.6
## Meia largura do vão do portão (igual ao PORTAO_MEIO do main).
const PORTAO_MEIO := 3.4
## Camada que só os Enfumados enxergam: o portão segura os monstros e deixa os moradores passarem.
const CAMADA_PORTAO := 128
## Tinta da pedra do kit de castelo (cinza-quente, como na arte da vila).
const TINTA_PEDRA := Color(0.58, 0.68, 0.86)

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
## Trecho com braseiro em cima (a muralha de pedra ganha um a cada tantos trechos).
var braseiro := false
## Partes do portão que ficam de pé mesmo com ele caído (as torres de pedra).
var fixo: Node3D
var _abre := 0.0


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
	visual = Node3D.new()
	add_child(visual)
	set_level(level, true)


func set_level(n: int, curar: bool) -> void:
	level = n
	for c in visual.get_children():
		c.queue_free()
	if fixo != null:
		for c in fixo.get_children():
			c.queue_free()
	if portao:
		_montar_portao()
		max_health = VIDA_PORTAO[level - 1]
		if curar:
			reerguer()
		return
	match level:
		1:
			# paliçada de troncos sobre um alicerce de pedra
			var alicerce := Modelos.add(visual, "castelo/tower-square-base", Vector3(LARGURA + 0.05, 0.5, 0.95))
			Modelos.tingir(alicerce, TINTA_PEDRA * 0.9)
			for i in 2:
				var cerca := Modelos.add(visual, "sobrevivencia/fence-fortified", Vector3(2.6, 3.4, 4.0), Vector3(-0.65 + 1.3 * i, 0.4, 0))
				if i == 0:
					body_mesh = Modelos.malha(cerca)
		2:
			var muro := Modelos.add(visual, "castelo/wall", Vector3(LARGURA, 2.1, 1.1))
			Modelos.tingir(muro, TINTA_PEDRA)
			body_mesh = Modelos.malha(muro)
		_:
			var muro := Modelos.add(visual, "castelo/wall", Vector3(LARGURA, 2.3, 1.2))
			Modelos.tingir(muro, TINTA_PEDRA * 0.86)
			body_mesh = Modelos.malha(muro)
			# veios de brasa na pedra, dos dois lados
			for face in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(LARGURA * 0.9, 0.08, 0.05)), Color(1.0, 0.45, 0.12), Vector3(0, 1.25, face * 0.6), 2.5)
	# braseiro no alto de alguns trechos de pedra (nível 2 em diante)
	if braseiro and level >= 2:
		VilaArte.braseiro(visual, Vector3(0, 2.75 if level == 2 else 3.0, 0), 0.8, level >= 3)
	max_health = VIDA[level - 1]
	if curar:
		reerguer()


## Duas torres de pedra (com braseiro no alto) e duas folhas que giram para abrir. Madeira no nível 1,
## cintas de ferro e passarela de madeira entre as torres no 2, ferro com veios de brasa e estandartes no 3.
func _montar_portao() -> void:
	folhas.clear()
	if fixo == null:
		fixo = Node3D.new()
		add_child(fixo)
	var madeira := Color(0.45, 0.3, 0.18) if level < 3 else Color(0.3, 0.28, 0.3)
	var cinta := Color(0.35, 0.35, 0.38) if level < 3 else Color(1.0, 0.45, 0.12)
	var tx := PORTAO_MEIO + 0.75
	var alto := 4.4 + 0.5 * (level - 1)
	for lado in [-1.0, 1.0]:
		var base := Modelos.add(fixo, "castelo/tower-square-base", Vector3(1.7, 1.2, 1.7), Vector3(lado * tx, 0, 0))
		Modelos.tingir(base, TINTA_PEDRA * 0.92)
		var meio := Modelos.add(fixo, "castelo/tower-square-mid", Vector3(1.6, (alto - 1.3) / 1.01, 1.6), Vector3(lado * tx, 1.2, 0))
		Modelos.tingir(meio, TINTA_PEDRA)
		var coroa := Modelos.add(fixo, "castelo/tower-top", Vector3(1.85, 2.2, 1.85), Vector3(lado * tx, alto - 0.12, 0))
		Modelos.tingir(coroa, TINTA_PEDRA * 0.92)
		VilaArte.braseiro(fixo, Vector3(lado * tx, alto, 0), 0.8 + 0.25 * (level - 1), lado < 0)
		# folha presa na torre, gira para dentro da vila
		var eixo := Node3D.new()
		eixo.position = Vector3(lado * (PORTAO_MEIO - 0.1), 0, 0)
		visual.add_child(eixo)
		var largura := PORTAO_MEIO - 0.15
		var folha := Util.mesh(eixo, Util.box(Vector3(largura, 2.6, 0.22)), madeira, Vector3(-lado * largura * 0.5, 1.35, 0))
		if lado < 0:
			body_mesh = folha
		for h in [0.5, 1.35, 2.2]:
			Util.mesh(eixo, Util.box(Vector3(largura, 0.14, 0.26)), cinta, Vector3(-lado * largura * 0.5, h, 0), 2.0 if level >= 3 else 0.0)
		if level >= 2:
			for i in 3:
				Util.mesh(eixo, Util.cyl(0.0, 0.09, 0.35, 6), Color(0.55, 0.55, 0.58), Vector3(-lado * (0.5 + 1.0 * i), 2.75, 0))
		folhas.append([eixo, lado])
	# passarela de madeira coberta entre as torres
	if level >= 2:
		var y := alto - 0.9
		Util.mesh(fixo, Util.box(Vector3(PORTAO_MEIO * 2.0, 0.35, 1.3)), Color(0.36, 0.24, 0.14), Vector3(0, y, 0))
		for i in 7:
			Util.mesh(fixo, Util.box(Vector3(0.12, 0.7, 0.12)), Color(0.3, 0.2, 0.12), Vector3(-PORTAO_MEIO + 0.4 + i * (PORTAO_MEIO * 2.0 - 0.8) / 6.0, y + 0.5, -0.6))
		Util.mesh(fixo, Util.box(Vector3(PORTAO_MEIO * 2.0, 0.1, 0.1)), Color(0.3, 0.2, 0.12), Vector3(0, y + 0.85, -0.6))
	if level >= 3:
		for lado in [-1.0, 1.0]:
			for face in [-1.0, 1.0]:
				var e := Node3D.new()
				fixo.add_child(e)
				e.position = Vector3(lado * tx, 2.6, face * 0.84)
				Util.mesh(e, Util.box(Vector3(0.75, 1.9, 0.04)), Color(0.62, 0.16, 0.1), Vector3.ZERO)
				Util.mesh(e, Util.box(Vector3(0.8, 0.1, 0.06)), Color(1.0, 0.7, 0.25), Vector3(0, 0.95, 0), 1.5)
				Util.mesh(e, Util.box(Vector3(0.26, 0.26, 0.05)), Color(1.0, 0.55, 0.15), Vector3(0, 0.1, face * 0.03), 2.5).rotation.z = PI / 4.0
	if nome != "":
		var placa := Util.sign_label(fixo, nome, Vector3(0, 6.2, 0))
		placa.pixel_size = 0.008
		placa.modulate = Color(0.95, 0.85, 0.65, 0.85)


func _process(delta: float) -> void:
	if not portao or folhas.is_empty():
		return
	# abre quando alguém da vila está perto e nenhum monstro está colado nele
	var quer := 0.0
	if health > 0.0:
		for p in get_tree().get_nodes_in_group("players"):
			if Util.flat_dist(p.global_position, global_position) < 4.5:
				quer = 1.0
				break
		if quer > 0.0:
			for e in get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, global_position) < 6.0:
					quer = 0.0
					break
	if quer > 0.0 and _abre <= 0.0 or quer <= 0.0 and _abre >= 1.0:
		Fx.play_em("portao_abre", global_position + Vector3(0, 1.2, 0), -8.0, 0.1, 0.8 if quer > 0.0 else 0.7)
	_abre = move_toward(_abre, quer, delta * 1.6)
	for f in folhas:
		# o -Z local aponta para fora da vila: as folhas abrem para dentro (+Z)
		f[0].rotation.y = float(f[1]) * _abre * 1.5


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


func caido() -> bool:
	return health <= 0.0


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	# Pedra-Eco (recompensa do Eco-de-Pedra): portões e muralha levam 30% menos dano
	health -= amount * (0.85 if level >= 3 else 1.0) * (0.7 if Game.unlocks.has("pedra_eco") else 1.0)
	Util.flash(body_mesh, base_color)
	if portao:
		Fx.play_em("portao_golpe", global_position + Vector3(0, 1.2, 0), -4.0, 0.15)
	if health <= 0.0:
		health = 0.0
		visual.visible = false
		shape_node.set_deferred("disabled", true)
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
