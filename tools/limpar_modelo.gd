## Limpa um .glb gerado por IA de imagem para 3D (TRELLIS e parecidos), que costuma trazer o fundo
## da foto junto (chão, nuvens, placa atrás). Guarda só os triângulos dentro de uma caixa, tira o
## "metal" do material (que deixa o modelo quase preto no jogo) e grava um .glb novo.
## godot --headless --path . -s res://tools/limpar_modelo.gd -- <entrada.glb> <saida.glb> [xmin ymin zmin xmax ymax zmax] [--sem-ceu]
## Sem a caixa, só mostra o tamanho do modelo.
## --sem-ceu também tira os triângulos com cor de céu (lilás ou azulado), para o fundo que não é reto.
extends SceneTree


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	if doc.append_from_file(a[0], est) != OK:
		push_error("não abriu " + a[0])
		quit(1)
		return
	var cena: Node = doc.generate_scene(est)
	var malhas := cena.find_children("*", "MeshInstance3D", true, false)
	if a.size() < 8:
		for mi in malhas:
			_resumo(mi)
		quit()
		return
	var caixa := AABB(Vector3(float(a[2]), float(a[3]), float(a[4])), Vector3.ZERO)
	caixa = caixa.expand(Vector3(float(a[5]), float(a[6]), float(a[7])))
	var sem_ceu := a.has("--sem-ceu")
	for mi in malhas:
		_cortar(mi, caixa, sem_ceu)
	var saida := GLTFDocument.new()
	var est2 := GLTFState.new()
	saida.append_from_scene(cena, est2)
	var err := saida.write_to_filesystem(est2, a[1])
	print("gravado ", a[1], " ", err)
	cena.free()
	quit()


func _resumo(mi: MeshInstance3D) -> void:
	var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var c := AABB(v[0], Vector3.ZERO)
	for p in v:
		c = c.expand(p)
	print(mi.name, " vértices ", v.size(), " caixa ", c)


## Céu de fundo: lilás, com mais azul que verde (pedra é bege, bronze é verde, madeira e fogo são
## alaranjados: todos têm o verde acima do azul).
static func _cor_de_ceu(c: Color) -> bool:
	return c.b > c.g + 0.02 and c.v > 0.15


func _cortar(mi: MeshInstance3D, caixa: AABB, sem_ceu: bool) -> void:
	var nova := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var arr: Array = mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
		var fica := PackedInt32Array()
		var img: Image = null
		var mat0 = mi.mesh.surface_get_material(s)
		if sem_ceu and mat0 is StandardMaterial3D and mat0.albedo_texture != null:
			img = mat0.albedo_texture.get_image()
			if img.is_compressed():
				img.decompress()
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV] if arr[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		for t in range(0, idx.size(), 3):
			var ok := true
			var ceu := 0
			for k in 3:
				if not caixa.grow(0.0001).has_point(v[idx[t + k]]):
					ok = false
					break
				if img != null and not uv.is_empty():
					var q: Vector2 = uv[idx[t + k]]
					var px := Vector2i(clampi(int(fposmod(q.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(q.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
					if _cor_de_ceu(img.get_pixelv(px)):
						ceu += 1
			if ceu == 3:
				ok = false
			if ok:
				fica.append_array([idx[t], idx[t + 1], idx[t + 2]])
		print(mi.name, " superfície ", s, ": ", idx.size() / 3, " → ", fica.size() / 3, " triângulos")
		arr[Mesh.ARRAY_INDEX] = fica
		var mat = mi.mesh.surface_get_material(s)
		nova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if mat is StandardMaterial3D:
			mat = mat.duplicate()
			mat.metallic = 0.0
			mat.metallic_texture = null
			mat.roughness = 1.0
		nova.surface_set_material(s, mat)
	mi.mesh = nova
