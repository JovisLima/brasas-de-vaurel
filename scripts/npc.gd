## Personagens do roteiro que ficam na vila ou visitam: Mestra Ilda Ferroa (Sineiros),
## Tobias Quatro-Pés (Caravana do Sal) e a Voz do Poço (Ecos).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

var kind := "ilda"
var hit_radius := 0.8
var visual: Node3D
var placa: Label3D
var extras: Node3D
## Só o Tobias pode ser ferido (durante a escolta da Caravana).
var health := 1.0
var max_health := 1.0


func take_damage(amount: float, _from: Node3D = null) -> void:
	if kind == "tobias" and get_parent().caravana != null:
		get_parent().caravana.ferir(amount)


func _ready() -> void:
	add_to_group("npcs")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.45
	shape.height = 1.8
	Util.collider(self, shape, Vector3(0, 0.9, 0))
	visual = Node3D.new()
	add_child(visual)
	match kind:
		"ilda":
			Modelos.personagem(visual, "character-medium", "adventurer", 1.75, Color(0.75, 0.72, 0.85))
			Util.mesh(visual, Util.box(Vector3(0.12, 0.12, 0.8)), Color(0.4, 0.4, 0.42), Vector3(0.42, 0.9, 0))  # martelo
			Util.sign_label(self, "Mestra Ilda  (E)", Vector3(0, 2.4, 0))
		"tobias":
			# pernas-de-pau gigantes da Caravana
			for side in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(0.12, 3.0, 0.12)), Color(0.5, 0.36, 0.2), Vector3(0.25 * side, 1.5, 0))
			var corpo := Modelos.personagem(visual, "character-medium", "criminal-masculine", 1.9)
			corpo.position.y = 2.2
			Util.mesh(visual, Util.cyl(0.0, 0.6, 0.4, 10), Color(0.8, 0.3, 0.2), Vector3(0, 4.25, 0))  # chapéu
			Util.mesh(visual, Util.box(Vector3(0.9, 0.6, 0.5)), Color(0.9, 0.88, 0.85), Vector3(0, 3.2, 0.4))  # sacos de sal
			Util.sign_label(self, "Tobias Quatro-Pés  (E)", Vector3(0, 5.2, 0))
			hit_radius = 1.0
		"ivo":
			Modelos.personagem(visual, "character-medium", "criminal-masculine", 1.95, Color(0.85, 0.7, 0.6))
			Util.mesh(visual, Util.box(Vector3(0.55, 0.7, 0.12)), Color(0.3, 0.22, 0.15), Vector3(0, 1.05, -0.22))  # avental de couro
			Util.mesh(visual, Util.box(Vector3(0.1, 0.1, 0.6)), Color(0.35, 0.35, 0.38), Vector3(0.42, 0.95, -0.1))  # malho
			placa = Util.sign_label(self, "Ivo Malho, ferreiro  (E)", Vector3(0, 2.5, 0))
		"nena":
			Modelos.personagem(visual, "character-medium", "skater-feminine", 1.75, Color(0.8, 0.75, 0.65))
			Modelos.add(visual, "sobrevivencia/bedroll-packed", 3.0, Vector3(0.9, 0, 0.3))
			Modelos.add(visual, "sobrevivencia/box-large", 3.0, Vector3(-1.0, 0, 0.2))
			placa = Util.sign_label(self, "Nena Couraça, curtidora  (E)", Vector3(0, 2.4, 0))
		"quadro":
			# quadro de madeira com os títulos de renome
			for side in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(0.12, 2.0, 0.12)), Color(0.45, 0.32, 0.2), Vector3(0.75 * side, 1.0, 0))
			Util.mesh(visual, Util.box(Vector3(1.7, 1.1, 0.08)), Color(0.55, 0.4, 0.25), Vector3(0, 1.4, 0))
			for i in 3:
				Util.mesh(visual, Util.box(Vector3(0.35, 0.45, 0.02)), Color(0.95, 0.9, 0.78), Vector3(-0.5 + 0.5 * i, 1.4, 0.05))
			Util.sign_label(self, "Quadro de Renome  (E)", Vector3(0, 2.4, 0))
		"fia":
			Modelos.personagem(visual, "character-medium", "adventurer", 1.65, Color(0.95, 0.8, 0.85))
			Modelos.add(visual, "sobrevivencia/box-large-open", 3.0, Vector3(1.0, 0, 0.2))  # banca
			Util.mesh(visual, Util.cyl(0.03, 0.03, 1.2, 6), Color(0.45, 0.32, 0.2), Vector3(-0.8, 0.6, 0.2))  # balança
			Util.mesh(visual, Util.box(Vector3(0.7, 0.04, 0.04)), Color(0.75, 0.6, 0.3), Vector3(-0.8, 1.2, 0.2))
			for lado in [-1.0, 1.0]:
				Util.mesh(visual, Util.cyl(0.16, 0.12, 0.06, 10), Color(0.8, 0.65, 0.3), Vector3(-0.8 + 0.33 * lado, 0.95, 0.2))
			placa = Util.sign_label(self, "Dona Fia  (E)", Vector3(0, 2.3, 0))
		"quim":
			Modelos.personagem(visual, "character-medium", "skater-masculine", 1.85, Color(0.7, 0.75, 0.85))
			Util.mesh(visual, Util.cyl(0.25, 0.25, 0.12, 12), Color(0.45, 0.45, 0.5), Vector3(0.6, 1.0, 0), 0.0).rotation.z = PI / 2.0  # roldana
			Util.mesh(visual, Util.box(Vector3(0.08, 0.08, 0.7)), Color(0.55, 0.4, 0.25), Vector3(-0.42, 0.9, 0))  # chave
			placa = Util.sign_label(self, "Quim  (E)", Vector3(0, 2.4, 0))
		"tito":
			Modelos.personagem(visual, "character-medium", "criminal-masculine", 1.6, Color(0.85, 0.75, 0.6))
			Util.mesh(visual, Util.box(Vector3(0.8, 0.5, 0.5)), Color(0.4, 0.28, 0.18), Vector3(0.95, 0.25, 0))  # banco
			for i in 2:
				Util.mesh(visual, Util.box(Vector3(0.14, 0.12, 0.3)), Color(0.3, 0.2, 0.12), Vector3(0.8 + 0.3 * i, 0.56, 0))  # botas
			placa = Util.sign_label(self, "Tito  (E)", Vector3(0, 2.2, 0))
		"bia":
			Modelos.personagem(visual, "character-medium", "cyborg-feminine", 1.7, Color(0.75, 0.95, 0.75))
			Modelos.add(visual, "natureza/plant_bush", 2.0, Vector3(0.9, 0, 0.3))
			Util.mesh(visual, Util.cyl(0.18, 0.14, 0.3, 10), Color(0.55, 0.4, 0.3), Vector3(-0.8, 0.15, 0.2))  # chaleira
			Util.mesh(visual, Util.sphere(0.12), Color(0.5, 0.85, 0.5), Vector3(-0.8, 0.4, 0.2), 1.2)
			placa = Util.sign_label(self, "Bia  (E)", Vector3(0, 2.3, 0))
		"pipa":
			Modelos.personagem(visual, "character-medium", "skater-feminine", 1.45, Color(0.95, 0.6, 0.3))
			Util.mesh(visual, Util.cyl(0.04, 0.04, 0.9, 6), Color(0.45, 0.32, 0.2), Vector3(0.38, 0.75, 0))  # vara com lanterna
			Util.mesh(visual, Util.box(Vector3(0.18, 0.22, 0.18)), Color(1.0, 0.7, 0.3), Vector3(0.38, 1.25, 0), 1.5)
			Util.sign_label(self, "Pipa Faísca, aprendiz  (E)", Vector3(0, 2.1, 0))
		"voz":
			# um poço de pedra com um brilho frio
			Util.mesh(visual, Util.cyl(1.0, 1.1, 0.9, 16), Color(0.5, 0.5, 0.52), Vector3(0, 0.45, 0))
			for i in 6:
				var a := TAU * i / 6.0
				Modelos.add(visual, "natureza/stone_smallA" if i % 2 == 0 else "natureza/stone_smallC", 1.6, Vector3(cos(a) * 1.3, 0, sin(a) * 1.3), a)
			Util.mesh(visual, Util.cyl(0.8, 0.8, 0.05, 16), Color(0.5, 0.7, 1.0), Vector3(0, 0.88, 0), 2.0)
			var light := OmniLight3D.new()
			light.light_color = Color(0.5, 0.7, 1.0)
			light.omni_range = 5.0
			light.position = Vector3(0, 1.2, 0)
			add_child(light)
			Util.sign_label(self, "A Voz do Poço  (E)", Vector3(0, 2.0, 0))
			hit_radius = 1.1


func npc_name() -> String:
	match kind:
		"ilda":
			return "Mestra Ilda Ferroa"
		"tobias":
			return "Tobias Quatro-Pés"
		"ivo":
			return "Ivo Malho"
		"nena":
			return "Nena Couraça"
		"pipa":
			return "Pipa Faísca"
		"quadro":
			return "o Quadro de Renome"
		"fia", "quim", "tito", "bia":
			return String(get_parent().resgates.PESSOAS[kind]["nome"])
	return "A Voz do Poço"


## Ivo e Nena: a oficina sobe de nível e ganha peças novas em volta deles.
func set_oficina(n: int) -> void:
	if kind != "ivo" and kind != "nena":
		return
	if extras != null:
		extras.queue_free()
	extras = Node3D.new()
	visual.add_child(extras)
	if kind == "ivo":
		placa.text = "Ivo Malho, ferreiro  ·  forja nível %d  (E)" % n
		if n >= 3:
			Util.mesh(extras, Util.box(Vector3(0.2, 0.2, 0.25)), Color(1.0, 0.5, 0.15), Vector3(0.42, 0.95, -0.45), 3.0)  # malho em brasa
	else:
		placa.text = "Nena Couraça, curtidora  ·  curtume nível %d  (E)" % n
		if n >= 2:
			# varal com couros secando
			Modelos.add(extras, "sobrevivencia/fence", 3.0, Vector3(1.8, 0, -0.6), 1.3)
			for i in 2:
				Util.mesh(extras, Util.box(Vector3(0.6, 0.7, 0.04)), Color(0.55, 0.38, 0.22), Vector3(1.75, 0.9, -0.95 + 0.7 * i)).rotation.y = 1.3
		if n >= 3:
			# tear com fios de sal e brasa
			for side in [-1.0, 1.0]:
				Util.mesh(extras, Util.box(Vector3(0.1, 1.5, 0.1)), Color(0.45, 0.32, 0.2), Vector3(-1.9, 0.75, 0.3 * side - 0.8))
			for i in 5:
				Util.mesh(extras, Util.box(Vector3(0.03, 1.2, 0.03)), Color(1.0, 0.55, 0.2) if i % 2 == 0 else Color(0.95, 0.8, 0.88), Vector3(-1.9, 0.8, -1.05 + 0.12 * i), 2.0)
