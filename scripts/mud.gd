## Poça de lodo da Mãe-Lodo: atrasa quem pisa nela. Só no anfitrião (a lentidão do convidado vai na fotografia do jogador);
## o desenho é vfx_malhas.poca, que cada máquina põe no mesmo lugar (boss._por_poca e vfx_golpes/mae_lodo.gd).
extends Node3D

const Util = preload("res://scripts/util.gd")

var radius := 2.6
var left := 14.0
var espera := 0.0  # s até o lodo cair ali


func _physics_process(delta: float) -> void:
	if espera > 0.0:
		espera -= delta
		return
	left -= delta
	if left <= 0.0:
		queue_free()
		return
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if Util.flat_dist(p.global_position, global_position) < radius:
			if not p.main.pets.tem(p, "mae_lodo"):  # com a Lodinha a lama não segura
				p.slow_left = maxf(p.slow_left, 0.2)
