## Palco das variantes elementais: o mesmo palco dos colossos, com o elemento no nome ("carapacu+fogo").
##   xvfb-run -a godot --path . --rendering-driver vulkan --fixed-fps 30 --resolution 960x540 \
##     res://tests/palco_elementos.tscn -- <pasta> [dia|noite] [cam=...] <colosso>[+<elemento>]:<golpe>[,...] ...
## Golpes do elemento: "el_0", "el_1" e "el_2" (scripts/golpes_elementais.gd). "parado" serve para ver a aparência.
extends "res://tests/palco_colossos.gd"


func _novo(kind: String) -> void:
	await super._novo(kind.get_slice("+", 0))
	if "+" in kind:
		c.variante = kind.get_slice("+", 1)
