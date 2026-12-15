extends SceneTree
# Ferramenta: imprime o tamanho (AABB) de cada modelo. Uso: godot --headless -s tests/medir.gd -- nome1 nome2
func _aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	var t := xf
	if n is Node3D:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D:
		var a: AABB = t * (n as MeshInstance3D).get_aabb()
		acc[0] = a if acc[0] == null else (acc[0] as AABB).merge(a)
	for c in n.get_children():
		_aabb(c, t, acc)

func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var s: PackedScene = load("res://assets/modelos/" + p + ".glb")
		var n := s.instantiate()
		var acc := [null]
		_aabb(n, Transform3D.IDENTITY, acc)
		var a: AABB = acc[0]
		print("%s pos=%s size=%s" % [p, a.position.snapped(Vector3.ONE*0.01), a.size.snapped(Vector3.ONE*0.01)])
		n.free()
	quit()
