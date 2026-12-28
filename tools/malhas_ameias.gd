## Grava os pedaços da muralha do Carapaçu (tools/blender/chefes/ameias_carapacu.py) como assets/efeitos/malhas/ameia_*.res.
##   godot --headless --path . -s tools/malhas_ameias.gd -- pedacos.json
extends SceneTree


func _initialize() -> void:
	for p: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0])):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in p["pos"].size():
			# a Godot desenha a face pelo outro lado
			var k: int = i - i % 3 + [0, 2, 1][i % 3]
			st.set_color(Color(p["quebra"][k], 0.0, 0.0))
			st.set_normal(Vector3(p["normal"][k][0], p["normal"][k][1], p["normal"][k][2]))
			st.set_uv(Vector2(p["uv"][k][0], p["uv"][k][1]))
			st.add_vertex(Vector3(p["pos"][k][0], p["pos"][k][1], p["pos"][k][2]))
		st.index()
		st.generate_tangents()
		var m := st.commit()
		print(p["nome"], " ", m.surface_get_array_index_len(0) / 3, " triângulos ", m.get_aabb(), " ", error_string(ResourceSaver.save(m, "res://assets/efeitos/malhas/%s.res" % p["nome"], ResourceSaver.FLAG_COMPRESS)))
	quit()
