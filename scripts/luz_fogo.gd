## Luz de fogo que tremula: a energia oscila em volta da de partida, cada uma num ritmo.
extends OmniLight3D

var _base := 1.4
var _t := 0.0


func _ready() -> void:
	_base = light_energy
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	light_energy = _base * (0.86 + 0.1 * sin(_t * 7.3) + 0.06 * sin(_t * 13.1 + 1.7))
