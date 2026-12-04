## Estações da vila: a Forja (armas e armaduras) e o Altar dos Ofícios (trocar de ofício).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

var kind := "forja"
var hit_radius := 1.2


func _ready() -> void:
	add_to_group("stations")
	var shape := BoxShape3D.new()
	if kind == "forja":
		shape.size = Vector3(2.2, 1.2, 1.4)
		Util.collider(self, shape, Vector3(0, 0.6, 0))
		var stone := Color(0.4, 0.38, 0.36)
		Util.mesh(self, Util.box(Vector3(2.2, 1.0, 1.4)), stone, Vector3(0, 0.5, 0))
		Util.mesh(self, Util.box(Vector3(1.4, 0.2, 0.9)), Color(1.0, 0.45, 0.12), Vector3(-0.2, 1.05, 0), 3.0)
		# bigorna, bancada e lenha
		Modelos.add(self, "sobrevivencia/workbench-anvil", 3.0, Vector3(1.7, 0, 0.3))
		Modelos.add(self, "sobrevivencia/workbench", 3.2, Vector3(-1.9, 0, 0.6), 0.4)
		Modelos.add(self, "natureza/log_stack", 2.0, Vector3(0.2, 0, 1.3), 1.57)
		Modelos.add(self, "sobrevivencia/barrel", 3.0, Vector3(1.6, 0, -0.8))
		var fire := OmniLight3D.new()
		fire.light_color = Color(1.0, 0.5, 0.2)
		fire.omni_range = 6.0
		fire.light_energy = 1.5
		fire.position = Vector3(0, 1.6, 0)
		add_child(fire)
		Util.sign_label(self, "Forja  (E)", Vector3(0, 2.6, 0))
		Fx.embers(self, Vector3(-0.2, 1.2, 0), 0.5, 10)
	else:
		shape.size = Vector3(1.2, 2.4, 1.2)
		Util.collider(self, shape, Vector3(0, 1.2, 0))
		Util.mesh(self, Util.cyl(0.9, 1.1, 0.4), Color(0.45, 0.43, 0.4), Vector3(0, 0.2, 0))
		Modelos.add(self, "natureza/statue_obelisk", Vector3(2.4, 2.6, 2.4), Vector3(0, 0.35, 0))
		var i := 0
		for id in Game.OFICIOS:
			var c: Color = Game.OFICIOS[id]["cor"]
			Util.mesh(self, Util.box(Vector3(0.5, 0.9, 0.05)), c, Vector3(-0.2 + 0.4 * i, 1.6, -0.33))
			i += 1
		Util.sign_label(self, "Altar dos Ofícios  (E)", Vector3(0, 3.0, 0))
