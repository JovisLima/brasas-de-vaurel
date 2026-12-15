## Ferramenta: lista o que tem mais triângulos perto de um ponto (para achar o que pesa no desenho).
## Uso: godot --headless --path . res://tests/triangulos.tscn -- [x] [z] [raio]
extends Node

var main


func _ready() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _tri(m: Mesh) -> int:
	var t := 0
	if m == null:
		return 0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx != null and idx.size() > 0:
			t += idx.size() / 3
		else:
			t += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t


func _run() -> void:
	await get_tree().create_timer(1.0).timeout
	var a := OS.get_cmdline_user_args()
	var c := Vector3(float(a[0]) if a.size() > 0 else 0.0, 0, float(a[1]) if a.size() > 1 else 0.0)
	var raio := float(a[2]) if a.size() > 2 else 60.0
	var por := {}
	var cache := {}
	var total := 0
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree():
			continue
		var tris := 0
		var chave := ""
		if n is MeshInstance3D and n.mesh != null:
			var mid: int = n.mesh.get_instance_id()
			if not cache.has(mid):
				cache[mid] = _tri(n.mesh)
			if Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() > raio:
				continue
			tris = cache[mid]
			chave = (n.mesh.resource_path if n.mesh.resource_path != "" else String(n.get_parent().name) + "/" + String(n.name)).get_file()
			var dono: Node = n
			while dono != null and dono.scene_file_path == "":
				dono = dono.get_parent()
			if dono != null and dono != main:
				chave = dono.scene_file_path.get_file() + " :: " + chave
		elif n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var mm: MultiMesh = n.multimesh
			var mid2: int = mm.mesh.get_instance_id()
			if not cache.has(mid2):
				cache[mid2] = _tri(mm.mesh)
			var k := 0
			for i in mm.instance_count:
				var o: Vector3 = n.global_transform * mm.get_instance_transform(i).origin
				if Vector2(o.x - c.x, o.z - c.z).length() <= raio:
					k += 1
			tris = cache[mid2] * k
			if k == 0:
				continue
			chave = "multi " + (mm.mesh.resource_path.get_file() if mm.mesh.resource_path != "" else str(mid2))
		else:
			continue
		if OS.get_cmdline_user_args().size() > 3:
			tris = 1  # conta chamadas (nós) em vez de triângulos
		por[chave] = int(por.get(chave, 0)) + tris
		total += tris
	var lista := por.keys()
	lista.sort_custom(func(x, y): return por[x] > por[y])
	print("TRI total perto: ", total)
	for k in lista.slice(0, int(OS.get_environment("TOPN")) if OS.get_environment("TOPN") != "" else 40):
		print("TRI %9d  %s" % [por[k], k])
	get_tree().quit()
