## Arma lendária que um colosso deixou cair: gira num facho de luz até alguém pegar (E).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

var arma := ""
var hit_radius := 0.8


func _ready() -> void:
	add_to_group("armas_caidas")
	var gira := Node3D.new()
	gira.position = Vector3(0, 1.0, 0)
	add_child(gira)
	var p := Node3D.new()
	p.rotation.z = PI / 2.0
	p.position = Vector3(0.5, 0, 0)
	gira.add_child(p)
	Equipamento.arma(p, arma)
	var tw := gira.create_tween().set_loops()
	tw.tween_property(gira, "rotation:y", TAU, 3.0).from(0.0)
	var cor: Color = Equipamento.COR_RARIDADE["lendario"]
	var facho := Util.mesh(self, Util.cyl(0.35, 0.6, 8.0, 12), cor, Vector3(0, 4.0, 0), 1.5)
	var fm := facho.material_override as StandardMaterial3D
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color.a = 0.25
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Util.sign_label(self, "%s  (E)" % Game.WEAPONS[arma]["nome"], Vector3(0, 2.4, 0)).modulate = cor
