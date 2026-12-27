## Arma lendária que um colosso deixou cair: gira num facho de luz até alguém pegar (F).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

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
	var raridade := String(Game.WEAPONS[arma].get("raridade", "lendario"))
	var cor: Color = Equipamento.COR_RARIDADE.get(raridade, Equipamento.COR_RARIDADE["lendario"])
	# a posição no mapa vem logo depois de entrar na cena
	_acender.call_deferred(cor)
	Util.sign_label(self, "%s  (F)" % Game.WEAPONS[arma]["nome"], Vector3(0, 2.4, 0)).modulate = cor


func _acender(cor: Color) -> void:
	Festa.facho(self, cor)
