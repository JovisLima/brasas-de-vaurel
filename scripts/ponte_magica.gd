## Ponte de magia que o colosso conjura quando chega na beira do mar (pedido de 10/12): antes ele andava
## pelo fundo do mar. A ponte cresce da margem até a outra terra, o colosso atravessa por cima e, quando
## ele chega do outro lado, ela se desfaz. Jogadores também podem andar nela enquanto existe.
## Cada máquina monta a sua pela posição do colosso (anfitrião e convidados veem a mesma).
extends StaticBody3D

const LARGURA := 10.0
const ESPESSURA := 0.7

var de := Vector3.ZERO
var ate := Vector3.ZERO
var cor := Color(1.0, 0.5, 0.2)
var _mat: StandardMaterial3D
var _runas: StandardMaterial3D
var _sumindo := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var eixo := ate - de
	var comp := eixo.length()
	global_position = (de + ate) * 0.5
	look_at_from_position(global_position, ate, Vector3.UP)
	# tabuleiro de energia: um pouco transparente, aceso por dentro
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(cor.r, cor.g, cor.b, 0.0)
	_mat.emission_enabled = true
	_mat.emission = cor
	_mat.emission_energy_multiplier = 1.6
	_mat.roughness = 1.0
	var tab := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(LARGURA, ESPESSURA, comp)
	tab.mesh = bm
	tab.material_override = _mat
	tab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(tab)
	# runas em fila no meio, mais acesas
	_runas = StandardMaterial3D.new()
	_runas.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_runas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_runas.albedo_color = Color(1.0, 0.9, 0.6, 0.0)
	var n := int(comp / 3.0)
	for i in n:
		var r := MeshInstance3D.new()
		var q := BoxMesh.new()
		q.size = Vector3(1.2, 0.05, 1.2)
		r.mesh = q
		r.material_override = _runas
		r.position = Vector3(0, ESPESSURA * 0.5 + 0.03, -comp * 0.5 + (i + 0.5) * comp / n)
		r.rotation.y = PI / 4.0
		add_child(r)
	var forma := BoxShape3D.new()
	forma.size = Vector3(LARGURA, ESPESSURA, comp)
	var cs := CollisionShape3D.new()
	cs.shape = forma
	add_child(cs)
	# cresce da margem para a frente
	scale = Vector3(1, 1, 0.02)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "scale:z", 1.0, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_mat, "albedo_color:a", 0.55, 0.8)
	tw.tween_property(_runas, "albedo_color:a", 0.95, 1.2)
	Fx.burst(de + Vector3(0, 1.0, 0), cor, 24, 6.0, 0.25, 1.0)
	Fx.play_em("sino_gongo", de, -6.0, 0.3, 0.6)


## O colosso passou: a ponte apaga e some.
func desfazer() -> void:
	if _sumindo:
		return
	_sumindo = true
	for c in get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", true)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_mat, "albedo_color:a", 0.0, 1.2)
	tw.tween_property(_mat, "emission_energy_multiplier", 0.0, 1.2)
	tw.tween_property(_runas, "albedo_color:a", 0.0, 0.8)
	tw.chain().tween_callback(queue_free)
	Fx.burst(global_position + Vector3(0, 1.0, 0), cor, 30, 8.0, 0.25, 1.2)
