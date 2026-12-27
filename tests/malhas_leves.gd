## Escolher o limite de triângulos de uma peça sem perder a leitura dela na tela: compara a malha cheia com versões
## mais leves (Modelos.leve), na câmera, na luz e no acabamento do jogo.
## Sem tela lista os níveis de detalhe de cada arquivo:
##   godot --headless --path . res://tests/malhas_leves.tscn
## Com tela (ou xvfb) tira um recorte de cada versão, no meio da tela:
##   godot --path . --resolution 1920x1080 res://tests/malhas_leves.tscn -- <pasta>
## PECAS="vil_muro_n1:2.8,2.1,0.9 pen_laje#0:7,5,5" (arquivo:largura,altura,fundo em metros; 0 = proporcional),
## TETOS="0,6000,lev,lev/600" (0 = malha cheia; número = nível de detalhe do arquivo; lev = o arquivo lev_<peça>.glb de
## tools/pedras_leves.py, com /600 para um nível dele), ZOOM=1.0 (2.5 põe a câmera a uns 45 m, para ver de longe).
extends Node3D

const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Lajes = preload("res://scripts/lajes.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")

const PADRAO := "vil_muro_n1:2.8,2.1,0.9 vil_muro_n2:2.8,2.5,1.0 vil_muro_n3:2.8,2.7,1.0"
const CAMERA := Vector3(0, 14.5, 11.0)

var camera: Camera3D


func _env(nome: String, padrao: String) -> String:
	return OS.get_environment(nome) if OS.has_environment(nome) else padrao


func _ready() -> void:
	ArteFosca.aplicar_globais()
	var pecas := {}
	for p in _env("PECAS", PADRAO).split(" ", false):
		var t := (p.get_slice(":", 1) if ":" in p else "0,2,0").split_floats(",")
		pecas[p.get_slice(":", 0)] = Vector3(t[0], t[1], t[2])
	if DisplayServer.get_name() == "headless":
		for nome in pecas:
			_niveis(nome)
		get_tree().quit()
		return
	var pasta: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(pasta)
	_cenario()
	var zoom := float(_env("ZOOM", "1.0"))
	for nome in pecas:
		for teto in _env("TETOS", "0,6000,3000,1500").split(","):
			var pe := Node3D.new()
			pe.position = Vector3(40, 0, 0)  # todas no mesmo lugar: o tom das plantas muda com a posição
			add_child(pe)
			var tris := _por(pe, nome, pecas[nome], teto)
			var chao := MeshInstance3D.new()
			chao.mesh = PlaneMesh.new()
			chao.mesh.size = Vector2(40, 40)
			chao.material_override = StandardMaterial3D.new()
			chao.material_override.albedo_color = Color(0.33, 0.36, 0.25)
			chao.material_override.roughness = 1.0
			pe.add_child(chao)
			camera.position = pe.position + CAMERA * zoom + Vector3(0, 0.8, 0)
			camera.look_at(camera.position - CAMERA)
			for i in 4:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/%s_%s_%05d.png" % [pasta, nome.replace("#", "-"), teto.replace("/", "-"), tris])
			print("FOTO ", nome, " teto ", teto, " = ", tris, " triângulos")
			pe.queue_free()
			await get_tree().process_frame
	get_tree().quit()


func _cenario() -> void:
	camera = Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	camera.current = true
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Iluminacao.giro_do_sol(float(_env("HORA", "0.3")))
	sol.light_color = Color(1.0, 0.93, 0.82)
	sol.shadow_enabled = true
	sol.light_angular_distance = 0.6
	sol.shadow_bias = 0.05
	sol.shadow_normal_bias = 1.5
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 33.0
	add_child(sol)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.72, 0.74, 0.82)
	we.environment.ambient_light_energy = 0.62
	we.environment.ssao_enabled = true
	add_child(we)


## Põe a peça em `pe`, com o acabamento que o jogo dá a ela, e devolve quantos triângulos ela tem.
func _por(pe: Node3D, nome: String, tam: Vector3, teto: String) -> int:
	var assada := not teto.get_slice("/", 0).is_valid_int()
	var arquivo := (teto.get_slice("/", 0) + "_" if assada else "") + nome
	var max_tris := (int(teto.get_slice("/", 1)) if "/" in teto else 0) if assada else int(teto)
	if not Lajes.PECAS.has(nome) and not nome.begins_with("nat_"):
		return Modelos._tris(Modelos.malha(Tripo.objeto(pe, arquivo, tam, 0.6, max_tris)).mesh)
	var malha := _malha_do_arquivo(arquivo)
	if max_tris > 0:
		malha = Modelos.leve(malha, max_tris)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	var mmi := MultiMeshInstance3D.new()
	if Lajes.PECAS.has(nome):
		# paredão: o material da peça, com as texturas desta malha
		var cores: Array = Lajes.CORES["vila"]
		mm.mesh = malha
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, PI).scaled(tam), Vector3.ZERO) * (Lajes._malha(nome)[2] as Transform3D))
		mm.set_instance_color(0, Color(cores[0].r, cores[0].g, cores[0].b, cores[2]))
		mm.set_instance_custom_data(0, Color(cores[1].r, cores[1].g, cores[1].b, 1.0))
		var mat := Lajes.material_de(nome).duplicate() as ShaderMaterial
		var base := malha.surface_get_material(0) as BaseMaterial3D
		mat.set_shader_parameter("textura", base.albedo_texture)
		mat.set_shader_parameter("relevo", base.normal_texture)
		mat.set_shader_parameter("tem_relevo", base.normal_texture != null)
		mmi.material_override = mat
	else:
		# planta: como Modelos.multi põe no mapa
		var caixa := malha.get_aabb()
		var esc := tam.y / caixa.size.y
		mm.use_colors = false
		mm.use_custom_data = false
		mm.mesh = Modelos._acabada(malha, "tripo/" + nome, Color.WHITE, caixa, 0.0)
		mm.instance_count = 1
		mm.set_instance_transform(0, Transform3D(Basis(Vector3.UP, 0.6).scaled(Vector3.ONE * esc), Vector3(0, -caixa.position.y * esc, 0)))
	mmi.multimesh = mm
	pe.add_child(mmi)
	return Modelos._tris(malha)


func _malha_do_arquivo(nome: String) -> Mesh:
	var lista := Modelos._malhas_de("tripo/" + nome.get_slice("#", 0))
	return lista[clampi(int(nome.get_slice("#", 1)) if "#" in nome else 0, 0, lista.size() - 1)][0]


func _niveis(nome: String) -> void:
	var caminho := "tripo/" + nome.get_slice("#", 0)
	if not ResourceLoader.exists(Modelos.RAIZ + caminho + ".glb"):
		print("NIVEIS ", nome, ": não achei")
		return
	var lista := Modelos._malhas_de(caminho)
	for k in lista.size():
		if "#" in nome and k != int(nome.get_slice("#", 1)):
			continue
		var malha: Mesh = lista[k][0]
		for s in malha.get_surface_count():
			var sup := RenderingServer.mesh_get_surface(malha.get_rid(), s)
			var por_indice := 2 if int(sup["vertex_count"]) <= 65535 else 4
			var lods: Array = []
			for l in sup.get("lods", []):
				lods.append("%d (erro %.4f)" % [l["index_data"].size() / por_indice / 3, l["edge_length"]])
			var mat := malha.surface_get_material(s) as BaseMaterial3D
			print("NIVEIS %s malha %d sup %d: %d tri, %d vért, normal=%s, caixa %s | %s" % [nome, k, s, int(sup["index_count"]) / 3, int(sup["vertex_count"]),
				mat != null and mat.normal_enabled and mat.normal_texture != null, malha.get_aabb().size.snappedf(0.01), ", ".join(lods)])
