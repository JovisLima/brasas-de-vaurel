## Barrinha de vida 3D sobre portões, Sino-Brasa e moradores da vila (pedido de 10/12).
## Lê `health` e `max_health` do pai a cada quadro e só aparece quando ele está ferido.
extends MeshInstance3D

const SHADER = preload("res://scripts/barra_vida.gdshader")

var cor := Color(0.86, 0.22, 0.16)
var largura := 1.2
## Mostra mesmo com a vida cheia (o Sino, que é o objetivo da partida, fica sempre à vista quando ferido).
var sempre := false
var _mat: ShaderMaterial


static func criar(pai: Node3D, altura: float, largura_m: float, cor_barra: Color) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var b = load("res://scripts/barra_mundo.gd").new()
	b.cor = cor_barra
	b.largura = largura_m
	b.position = Vector3(0, altura, 0)
	pai.add_child(b)
	return b


func _ready() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(largura, maxf(0.12, largura * 0.09))
	mesh = q
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("cor_cheia", cor)
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func _process(_delta: float) -> void:
	var p := get_parent()
	if p == null:
		return
	var h = p.get("health")
	var m = p.get("max_health")
	if h == null or m == null or float(m) <= 1.0:
		visible = false
		return
	var k := clampf(float(h) / float(m), 0.0, 1.0)
	visible = k < 0.999 or sempre
	if visible:
		_mat.set_shader_parameter("cheio", k)
