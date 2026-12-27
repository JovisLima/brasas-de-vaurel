## Partículas que nunca param: brasas de tocha, fumaça de chaminé, folhas ao vento, neve, vaga-lumes. A Godot refaz a conta
## de todas elas a cada quadro, mesmo das que a câmera não vê; só as escondidas param. Esta peça esconde as que estão fora
## da tela e mostra de novo antes de a câmera chegar.
extends Node

const Vista := preload("res://scripts/vista.gd")
const GRUPO := "particulas_fixas"
## Quantas confere por quadro: a volta inteira leva menos de meio segundo.
const POR_QUADRO := 8

var _fila: Array = []


func _process(_delta: float) -> void:
	if _fila.is_empty():
		_fila = get_tree().get_nodes_in_group(GRUPO)
	for i in mini(POR_QUADRO, _fila.size()):
		var p = _fila.pop_back()
		if not is_instance_valid(p) or not p.is_inside_tree():
			continue
		var ve := Vista.ve(p, alcance(p))
		# só mexe nas que ela mesma escondeu: quem foi apagado por outro motivo continua apagado
		if ve and p.has_meta("fora_da_tela"):
			p.remove_meta("fora_da_tela")
			p.visible = true
		elif not ve and p.visible:
			p.set_meta("fora_da_tela", true)
			p.visible = false


## Até onde os grãos chegam a partir do centro, em metros.
static func alcance(p: CPUParticles3D) -> float:
	var r := 3.0 + minf(p.initial_velocity_max * p.lifetime, 30.0)
	match p.emission_shape:
		CPUParticles3D.EMISSION_SHAPE_SPHERE, CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE:
			r += p.emission_sphere_radius
		CPUParticles3D.EMISSION_SHAPE_BOX:
			r += p.emission_box_extents.length()
	return r
