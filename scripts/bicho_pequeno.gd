## Corpo de um bicho pequeno (galinha, galo, cachorro, gato, corvo): carrega o modelo, liga o shader
## bicho_vila.gdshader e guarda o que ele está fazendo (andar, bicar, abanar o rabo, voar). Só visual:
## quem decide aonde ele vai é o bichos_vila.gd.
extends Node3D

const SHADER := preload("res://scripts/bicho_vila.gdshader")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const PASTA := "res://assets/modelos/tripo/"

## tam = maior medida em metros; os outros números são do shader, em unidades do arquivo.
const TIPOS := {
	"galinha": {"arquivo": "bic_galinha", "tam": 0.55, "modo": 1, "pata_y": 0.27, "pescoco": Vector2(0.6, 0.2), "passo": 0.09},
	"galo": {"arquivo": "bic_galo", "tam": 0.68, "modo": 1, "pata_y": 0.25, "pescoco": Vector2(0.56, 0.24), "passo": 0.09},
	"cachorro": {"arquivo": "bic_cachorro", "tam": 0.95, "modo": 0, "pata_y": 0.34, "pescoco": Vector2(0.5, 0.16), "cabeca": Vector4(0.58, 0.81, -0.05, 0.15), "passo": 0.12},
	"gato": {"arquivo": "bic_gato", "tam": 0.68, "modo": 0, "pata_y": 0.27, "pescoco": Vector2(0.42, 0.22), "cabeca": Vector4(0.94, 0.34, -0.08, 0.09), "passo": 0.09},
	"gato_sentado": {"arquivo": "bic_gato_sentado", "tam": 0.5, "modo": 3, "pata_y": 0.1, "pescoco": Vector2(0.6, 0.0), "passo": 0.0},
	"corvo": {"arquivo": "bic_corvo", "tam": 0.52, "modo": 1, "pata_y": 0.24, "pescoco": Vector2(0.56, 0.2), "passo": 0.07},
	"corvo_voando": {"arquivo": "bic_corvo_voando", "tam": 0.95, "modo": 2, "pata_y": 0.0, "pescoco": Vector2(0.3, 0.2), "passo": 0.0},
}

var tipo := "galinha"
var tam := 0.5
## 0–1: o quanto está andando, com a cabeça no chão e abanando o rabo (ou de asas abertas).
var andar := 0.0
var abaixar := 0.0
var agitar := 0.0
var _mov := Vector4.ZERO
var _mat: ShaderMaterial
var _passo_m := 0.1


static func criar(parent: Node3D, t: String, escala: float = 1.0, tinta: Color = Color(1, 1, 1, 0)) -> Node3D:
	var n: Node3D = new()
	n.tipo = t
	parent.add_child(n)
	n._montar(escala, tinta)
	return n


func _montar(escala: float, tinta: Color) -> void:
	var d: Dictionary = TIPOS[tipo]
	tam = float(d["tam"]) * escala
	var m: Node3D = load(PASTA + String(d["arquivo"]) + ".glb").instantiate()
	add_child(m)
	m.rotation.y = PI  # o arquivo olha para +Z; o jogo usa -Z
	m.scale = Vector3.ONE * tam
	Iluminacao.marcar_personagem(m)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		var base := (mi as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if base != null:
			_mat.set_shader_parameter("textura", base.albedo_texture)
		mi.material_override = _mat
		# some de longe: são miúdos demais para aparecer
		mi.visibility_range_end = 70.0
		mi.extra_cull_margin = 0.6
	for p in ["modo", "pata_y", "pescoco", "passo", "cabeca"]:
		if d.has(p):
			_mat.set_shader_parameter(p, d[p])
	_mat.set_shader_parameter("tinta", tinta)
	_mat.set_shader_parameter("fase", randf() * 40.0)
	_passo_m = maxf(float(d["passo"]) * tam * 4.0, 0.05)


## Chamado a cada quadro com a velocidade de verdade (m/s): o ciclo dos passos segue o chão.
func mexer(delta: float, vel: float) -> void:
	var modo := int(TIPOS[tipo]["modo"])
	_mov.x = move_toward(_mov.x, 1.0 if vel > 0.08 else 0.0, delta * 6.0)
	_mov.y = move_toward(_mov.y, abaixar, delta * 4.5)
	_mov.w = move_toward(_mov.w, agitar, delta * 5.0)
	if modo == 2:
		_mov.z = fmod(_mov.z + delta * lerpf(9.0, 17.0, _mov.w), TAU * 8.0)
	else:
		# passos muito miúdos em bicho pequeno viram tremor: limita o ritmo
		_mov.z = fmod(_mov.z + delta * minf(vel / _passo_m * TAU, 24.0), TAU * 8.0)
	_mat.set_shader_parameter("mov", _mov)


func definir_ciclo(v: float) -> void:
	_mov.z = v
