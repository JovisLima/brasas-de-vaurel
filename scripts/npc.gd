## Personagens do roteiro que ficam na vila ou visitam: Mestra Ilda Ferroa (Sineiros),
## Tobias Quatro-Pés (Caravana do Sal) e a Voz do Poço (Ecos).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

var kind := "ilda"
var hit_radius := 0.8
var visual: Node3D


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
	return "A Voz do Poço"
