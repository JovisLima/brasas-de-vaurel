## Fonte Morna: área de cura que a Maça da Fonte Morna conjura (passiva) ou a Nascente (suprema).
## Cura os jogadores dentro; a grande também diminui o dano que eles levam. No convidado é só o visual.
extends Node3D

const Util = preload("res://scripts/util.gd")
const VfxHabilidades = preload("res://scripts/vfx_habilidades.gd")

## De quanto em quanto tempo ela jorra.
const JORRO := 1.7

var main
var raio := 4.5
var duracao := 5.0
var cura := 7.0
## 0..1: quanto do dano os jogadores dentro deixam de levar.
var protecao := 0.0
## true no convidado: só aparece, quem cura é o anfitrião.
var so_visual := false
var _resta := 0.0
var _jorro_cd := JORRO


func _ready() -> void:
	_resta = duracao
	add_to_group("fontes")
	# quem cria põe a posição logo depois de add_child
	VfxHabilidades.fonte.call_deferred(self, raio, duracao)


func _physics_process(delta: float) -> void:
	_resta -= delta
	_jorro_cd -= delta
	if _jorro_cd <= 0.0 and _resta > 1.0:
		_jorro_cd = JORRO
		VfxHabilidades.pulso(self, raio)
	if _resta <= 0.0:
		queue_free()
		return
	if so_visual:
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or Util.flat_dist(p.global_position, global_position) > raio:
			continue
		if p.receber_cura(cura * delta):
			p.na_area("fonte", cura)
		if protecao > 0.0:
			p.protecao_left = maxf(p.protecao_left, 0.3)
			p.protecao = maxf(p.protecao, protecao)
