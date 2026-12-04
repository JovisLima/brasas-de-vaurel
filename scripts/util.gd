## Funções auxiliares para montar malhas e colisões provisórias por código.
extends RefCounted


static func mat(color: Color, emission: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func mesh(parent: Node3D, m: Mesh, color: Color, pos: Vector3 = Vector3.ZERO, emission: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = mat(color, emission)
	mi.position = pos
	parent.add_child(mi)
	return mi


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func cyl(top: float, bottom: float, height: float, sides: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = sides
	return c


static func sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


static func capsule(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


static func collider(parent: Node3D, shape: Shape3D, pos: Vector3 = Vector3.ZERO) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	c.shape = shape
	c.position = pos
	parent.add_child(c)
	return c


## Pisca a malha em branco para mostrar que levou dano.
static func flash(mi: MeshInstance3D, base: Color) -> void:
	if mi == null or not mi.is_inside_tree():
		return
	var m := mi.material_override as StandardMaterial3D
	if m == null:
		return
	m.albedo_color = Color(1, 1, 1)
	var t := mi.create_tween()
	t.tween_property(m, "albedo_color", base, 0.15)


## Distância no plano horizontal (ignora altura).
static func flat_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func yaw_for(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)
