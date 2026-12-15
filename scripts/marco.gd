## Ponto do caminho de um colosso (ele mira aqui enquanto atravessa o mapa até o Sino-Brasa).
extends Node3D

var health := 1.0
var max_health := 1.0
var hit_radius := 0.0
var kind := "marco"


func take_hit(_amount: float, _from: Node3D = null) -> void:
	pass


func take_damage(_amount: float, _from: Node3D = null) -> void:
	pass
