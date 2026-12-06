## Árvore (madeira) ou rocha (pedra). Cada golpe rende material; depois de esgotada, volta a crescer.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

## Modelos do Tripo (assets/modelos/tripo/): pinheiro e árvore copada, rocha redonda e rocha em pilha.
const ARVORES := ["rec_arvore_a", "rec_arvore_b"]
const ROCHAS := ["rec_rocha_a", "rec_rocha_b"]
## Árvore de cada bioma (o resto usa a árvore copada).
const ARVORE_BIOMA := {"gelo": "nat_pinheiro_neve", "cinzas": "nat_arvore_queimada"}

const YIELD_PER_HIT := 2
const REGROW_TIME := 40.0

var kind := "madeira"
## Bioma onde nasceu: muda a árvore (pinheiro com neve na Geleira, árvore queimada nas Cinzas).
var bioma := ""
## Tamanho desta árvore/rocha (1 = normal). Vem de main.porte_de(), sorteado pela posição.
var porte := 1.0
var max_hits := 4
var hits_left := 4
var hit_radius := 0.7
var regrow_left := 0.0
var visual: Node3D
var shape_node: CollisionShape3D
var main_mesh: MeshInstance3D
var base_color := Color.WHITE


func _ready() -> void:
	collision_layer = 64  # cenário: segura jogadores e Enfumados; os colossos passam por cima
	add_to_group("recursos")
	add_to_group("hittable")
	visual = Node3D.new()
	add_child(visual)
	if kind == "madeira":
		base_color = Color(0.4, 0.28, 0.18)
		var arvore := Tripo.objeto(visual, ARVORE_BIOMA.get(bioma, ARVORES[1]), Vector3(0, 5.4 * porte, 0), 0.0, 3000)
		main_mesh = Modelos.malha(arvore)
		var shape := CylinderShape3D.new()
		shape.radius = 0.35 * clampf(porte, 0.7, 1.3)
		shape.height = 3.0
		shape_node = Util.collider(self, shape, Vector3(0, 1.5, 0))
		max_hits = 4
		hit_radius = 0.6 * clampf(porte, 0.8, 1.3)
	elif kind == "sal":
		base_color = Color(0.95, 0.82, 0.9)
		# sal-cristal do Tripo (rec_sal.glb)
		main_mesh = Modelos.malha(Tripo.objeto(visual, "rec_sal", Vector3(0, randf_range(1.8, 2.1), 0), 0.0, 1500))
		var shape := CylinderShape3D.new()
		shape.radius = 0.5
		shape.height = 1.8
		shape_node = Util.collider(self, shape, Vector3(0, 0.9, 0))
		max_hits = 4
		hit_radius = 0.7
	else:
		base_color = Color(0.5, 0.5, 0.53)
		var nome: String = ROCHAS[randi() % ROCHAS.size()]
		# rocha redonda com ~2,3 m de largura ou rocha em pilha com ~2,4 m de altura
		var rocha := Tripo.objeto(visual, nome, Vector3(2.3 * porte, 0, 0) if nome == "rec_rocha_a" else Vector3(0, 2.4 * porte, 0), 0.0, 1500)
		main_mesh = Modelos.malha(rocha)
		var shape := SphereShape3D.new()
		shape.radius = 0.9 * porte
		shape_node = Util.collider(self, shape, Vector3(0, 0.4 * porte, 0))
		max_hits = 5
		hit_radius = 1.0 * porte
	hits_left = max_hits
	visual.rotation.y = randf() * TAU


func take_hit(_amount: float, from: Node3D) -> void:
	if hits_left <= 0:
		return
	var amount := YIELD_PER_HIT
	if from != null and "gather" in from:
		amount = int(from.gather)
		if amount < int(Game.MIN_GATHER[kind]):
			if from.main != null:
				from.main.hud.toast("O sal-cristal só quebra com ferramenta de pedra ou melhor.")
			return
	if from != null and "main" in from and from.main != null:
		if from.main.evento == "colheita":
			amount *= 2
		if from.main.tem_bencao("coleta_rapida"):
			amount += 1
		if from.main.desafio.tem("colheita_magra"):
			amount = maxi(1, amount / 2)
	hits_left -= 1
	var chip := Color(0.55, 0.38, 0.2) if kind == "madeira" else base_color
	Fx.play(kind)
	Fx.burst(global_position + Vector3(0, 1.0, 0), chip, 8, 4.0, 0.12, 0.6)
	Fx.float_text(global_position, "+%d %s" % [amount, kind], Color(0.9, 0.95, 0.8))
	Game.add(kind, amount)
	_material_do_bioma(from)
	if from != null and "main" in from and from.main != null and from.main.diario != null:
		from.main.diario.anotar(from, "coleta", amount)
	Util.flash(main_mesh, base_color)
	var t := visual.create_tween()
	t.tween_property(visual, "scale", Vector3(1.12, 0.9, 1.12), 0.05)
	t.tween_property(visual, "scale", Vector3.ONE, 0.1)
	if hits_left <= 0:
		visual.visible = false
		shape_node.set_deferred("disabled", true)
		remove_from_group("hittable")
		regrow_left = REGROW_TIME


## Colhido num bioma com material próprio (âmbar no Bosque, ferro na Pedreira...), às vezes solta um.
func _material_do_bioma(from) -> void:
	if from == null or not ("main" in from) or from.main == null:
		return
	var pl = from.main.plateau_at(global_position)
	if pl == null:
		return
	var mat := Game.material_do_bioma(String(pl["bioma"]), kind)
	if mat == "" or randf() > Game.CHANCE_MATERIAL:
		return
	Game.add(mat, 1)
	Fx.float_text(global_position + Vector3(0, 0.6, 0), "+1 %s" % Game.NOMES_ESTOQUE[mat], Color(1.0, 0.85, 0.5))


## A Névoa que Sobe engoliu este recurso: some e não volta mais nesta temporada.
var engolido := false


func engolir() -> void:
	engolido = true
	hits_left = 0
	visual.visible = false
	shape_node.set_deferred("disabled", true)
	remove_from_group("hittable")


func _process(delta: float) -> void:
	if hits_left > 0 or engolido:
		return
	regrow_left -= delta
	if regrow_left <= 0.0:
		hits_left = max_hits
		visual.visible = true
		shape_node.set_deferred("disabled", false)
		add_to_group("hittable")


## Coop (convidado): o anfitrião diz quantos golpes ainda restam.
func aplicar_rede(restantes: int) -> void:
	if restantes == hits_left:
		return
	if restantes < hits_left and restantes >= 0:
		Fx.burst(global_position + Vector3(0, 1.0, 0), Color(0.55, 0.38, 0.2) if kind == "madeira" else base_color, 8, 4.0, 0.12, 0.6)
	hits_left = restantes
	var de_pe := hits_left > 0
	visual.visible = de_pe
	shape_node.set_deferred("disabled", not de_pe)
	regrow_left = 9999.0
