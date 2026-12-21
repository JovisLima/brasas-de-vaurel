## Fio-âncora do Tecelão de Cinza: enquanto existir, o Tecelão não pode ser ferido.
## tipo "mudo": Sino Mudo do Silêncio (ato 2 do chefe final): um sino negro cravado no chão; enquanto
## existir, o Silêncio leva pouco dano e se refaz (boss.gd).
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")

var max_health := 150.0
var health := 150.0
var hit_radius := 0.8
var body_mesh: MeshInstance3D
var base_color := Color(0.8, 0.8, 0.88)
## "" = fio-âncora do Tecelão; "mudo" = Sino Mudo do Silêncio. Definir antes de entrar na árvore.
var tipo := ""


func _ready() -> void:
	add_to_group("hittable")
	add_to_group("anchors")
	var shape := CylinderShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	Util.collider(self, shape, Vector3(0, 1.0, 0))
	if tipo == "mudo":
		_montar_sino_mudo()
		return
	# cristal do Tripo enrolado nos fios lilases do Tecelão, cravado no chão
	var n := Tripo.objeto(self, "col_ancora", Vector3(0, 2.6, 0), randf() * TAU)
	body_mesh = Tripo._malha(n)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.75, 0.5, 1.0)
	luz.omni_range = 4.0
	luz.light_energy = 0.8
	luz.position = Vector3(0, 1.4, 0)
	add_child(luz)
	Util.sign_label(self, "Fio-âncora", Vector3(0, 3.2, 0)).remove_from_group("placas")


## Sino negro de boca para baixo num poste torto, com um aro lilás apagado e fumaça.
func _montar_sino_mudo() -> void:
	max_health = 260.0
	health = max_health
	base_color = Color(0.16, 0.13, 0.22)
	hit_radius = 1.0
	var poste := Util.mesh(self, Util.box(Vector3(0.22, 3.4, 0.22)), Color(0.12, 0.1, 0.12), Vector3(0, 1.7, 0))
	poste.rotation.z = 0.08
	body_mesh = Util.mesh(self, Util.cyl(0.35, 1.05, 1.5, 14), base_color, Vector3(0, 2.2, 0))
	var aro := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = 0.95
	toro.outer_radius = 1.12
	aro.mesh = toro
	aro.material_override = Util.mat(Color(0.6, 0.45, 0.95), 1.6)
	aro.position = Vector3(0, 1.48, 0)
	aro.scale = Vector3(1.0, 0.4, 1.0)
	add_child(aro)
	var luz := OmniLight3D.new()
	luz.light_color = Color(0.55, 0.4, 0.95)
	luz.omni_range = 5.0
	luz.light_energy = 1.0
	luz.position = Vector3(0, 1.6, 0)
	add_child(luz)
	Util.sign_label(self, "Sino Mudo", Vector3(0, 3.8, 0)).remove_from_group("placas")


func take_hit(amount: float, _from: Node3D) -> void:
	if health <= 0.0:
		return
	health -= amount
	Util.flash(body_mesh, base_color)
	Fx.play("sal")
	if health <= 0.0:
		Fx.burst(global_position + Vector3(0, 1.0, 0), base_color, 20, 5.0, 0.12, 0.6)
		remove_from_group("hittable")
		queue_free()
