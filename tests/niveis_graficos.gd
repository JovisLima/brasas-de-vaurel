## Compara os níveis de Qualidade (alta, media, baixa) na mesma cena: memória de vídeo (texturas, malhas e as maiores
## texturas), desenhos, triângulos e uma foto. Um nível por vez, porque as texturas só trocam ao abrir o jogo.
##   QUALIDADE=baixa godot --path . --resolution 1920x1080 res://tests/niveis_graficos.tscn -- [pasta das fotos]
## Variáveis: LUGAR=vila,noite,ataque,gelo (vazio = vila,noite), MAIORES=25, FSR=desligado|qualidade|... (Qualidade.FSR),
## ZOOM=1.4, MSAA=sim (a Alta usa nas placas que não são Polaris; na nuvem fica desligado porque pesa demais)
## Sem placa de vídeo, a memória, os desenhos e os triângulos valem; o tempo por quadro não.
extends Node

const Qualidade = preload("res://scripts/qualidade.gd")

var main


func _env(nome: String, padrao: String) -> String:
	return OS.get_environment(nome) if OS.has_environment(nome) else padrao


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	Game.settings["qualidade"] = _env("QUALIDADE", "alta")
	Game.settings["fsr"] = _env("FSR", "auto")
	Game.settings["zoom"] = float(_env("ZOOM", "1.4"))
	Qualidade.TexturasLeves.ligar(int(Qualidade.DADOS[Game.settings["qualidade"]]["textura"]))
	seed(8)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else ""
	if pasta != "":
		DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true
	await _quadros(2)
	main.menu.close()
	main._choose_oficio(main.player, "armadilheiro", true)
	main.menu.close()
	await _quadros(2)
	main.begin_season()
	main.cenas.pular()
	main.menu.close()
	await _quadros(2)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	Qualidade.aplicar(main)
	if _env("MSAA", "nao") != "sim":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	for lugar in _env("LUGAR", "vila,noite").split(","):
		await _lugar(lugar, pasta)
	print("NIVEIS FIM")
	get_tree().quit()


func _lugar(lugar: String, pasta: String) -> void:
	var p := Vector3(-11.0, 0, 10.5)
	if lugar == "gelo":
		for r in main.regioes:
			if String(r["bioma"]) == "gelo":
				p = r["centro"]
	p.y = main.altura(p) + 0.3
	main.player.global_position = p
	main.player.velocity = Vector3.ZERO
	main.day = 8
	if lugar in ["noite", "ataque"] and not main.is_night:
		main._start_night()
		main.levas.clear()
		main.spawn_queue = 0
		main.phase_left = 9999.0
		if lugar == "ataque":
			for i in 40:
				main._spawn_enemy(false)
	for i in 400:
		main._update_lighting(0.1)
	get_viewport().disable_3d = false
	if DisplayServer.get_name() == "headless":
		_malhas()
		return
	await _quadros(8)
	await RenderingServer.frame_post_draw
	var vp := get_viewport().get_viewport_rid()
	var q := Qualidade.atual()
	print("NIVEIS %-6s %-7s texturas %5.0f MB | malhas %4.0f MB | total %5.0f MB | tela %4d desenhos %5.2f mi tri | sombra %4d desenhos %5.2f mi tri" % [q, lugar,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6,
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
		RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME) / 1e6])
	if pasta != "":
		get_viewport().get_texture().get_image().save_png(pasta.path_join("%s_%s.png" % [lugar, q]))
	_maiores()
	_malhas()


## As malhas em uso ou guardadas, somadas por quem as fez: vértices, memória e quantas cópias.
func _malhas() -> void:
	var vistas := {}
	var instancias := 0
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		if n is MeshInstance3D:
			m = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh != null:
			m = n.multimesh.mesh
			instancias += n.multimesh.buffer.size() * 4
		if m != null and not vistas.has(m):
			vistas[m] = "arvore " + String(m.resource_path.get_file() if m.resource_path != "" else (n.get_parent().name + "/" + n.name)).rstrip("0123456789").left(40)
	for m in main.Modelos._leves.values():
		if not vistas.has(m):
			vistas[m] = "leve guardada"
	for k in main.Modelos._cenas:
		var ps = main.Modelos._cenas[k]
		if ps is PackedScene:
			var st: SceneState = ps.get_state()
			for i in st.get_node_count():
				for j in st.get_node_property_count(i):
					var v = st.get_node_property_value(i, j)
					if v is Mesh and not vistas.has(v):
						vistas[v] = "cena guardada"
	var grupos := {}
	var total := 0
	for m in vistas:
		if not m is ArrayMesh:
			continue
		var b := 0
		var nv := 0
		var usados := 0
		for s in m.get_surface_count():
			var f: int = m.surface_get_format(s)
			var v: int = m.surface_get_array_len(s)
			var por := RenderingServer.mesh_surface_get_format_vertex_stride(f, v) + RenderingServer.mesh_surface_get_format_normal_tangent_stride(f, v) + RenderingServer.mesh_surface_get_format_attribute_stride(f, v) + RenderingServer.mesh_surface_get_format_skin_stride(f, v)
			b += v * por + m.surface_get_array_index_len(s) * (2 if v <= 65535 else 4)
			nv += v
			usados += mini(v, m.surface_get_array_index_len(s))
		total += b
		var g: Array = grupos.get(vistas[m], [0, 0, 0, 0])
		grupos[vistas[m]] = [g[0] + b, g[1] + 1, g[2] + nv, g[3] + usados]
	var codigo := {}
	for par in [["desbotada", main.Modelos._desbotadas], ["limpa", main.TripoScript._limpas if main.get("TripoScript") != null else {}]]:
		for k in par[1]:
			var t: Texture2D = par[1][k]
			if t is ImageTexture and t.get_image() != null:
				codigo["%s %s %dx%d" % [par[0], k, t.get_width(), t.get_height()]] = t.get_image().get_data_size()
	print("NIVEIS    texturas refeitas em código: %.0f MB em %d" % [codigo.values().reduce(func(a, b): return a + b, 0) / 1048576.0, codigo.size()])
	for k in codigo:
		print("NIVEIS      %5.1f MB %s" % [codigo[k] / 1048576.0, k])
	print("NIVEIS    malhas somadas: %.0f MB em %d, instâncias %.0f MB" % [total / 1048576.0, vistas.size(), instancias / 1048576.0])
	var chaves := grupos.keys()
	chaves.sort_custom(func(a, b): return grupos[a][0] > grupos[b][0])
	for g in chaves.slice(0, 40):
		print("NIVEIS    malha %6.1f MB  %3d x  %8d vértices (usa no máximo %8d)  %s" % [grupos[g][0] / 1048576.0, grupos[g][1], grupos[g][2], grupos[g][3], g])


## As texturas de arquivo carregadas agora, somadas por família e tamanho. O que falta para o total é feito em código.
func _maiores() -> void:
	var grupos := {}
	var soma := 0
	for t in _arquivos("res://assets"):
		if not ResourceLoader.has_cached(t):
			continue
		var tex := load(t) as Texture2D
		if tex == null:
			continue
		var img := tex.get_image()
		if img == null:
			continue
		soma += img.get_data_size()
		var g := "%s %dx%d %s" % [t.get_file().get_slice("_", 0), img.get_width(), img.get_height(), "comprimida" if img.is_compressed() else "SOLTA"]
		var v: Array = grupos.get(g, [0, 0])
		grupos[g] = [v[0] + img.get_data_size(), v[1] + 1]
	print("NIVEIS    de arquivo: %.0f MB" % (soma / 1048576.0))
	var chaves := grupos.keys()
	chaves.sort_custom(func(a, b): return grupos[a][0] > grupos[b][0])
	for g in chaves.slice(0, int(_env("MAIORES", "25"))):
		print("NIVEIS    %6.1f MB  %3d x  %s" % [grupos[g][0] / 1048576.0, grupos[g][1], g])


func _arquivos(pasta: String) -> Array:
	var r: Array = []
	for f in DirAccess.get_files_at(pasta):
		if f.get_extension() in ["jpg", "png", "webp"]:
			r.append(pasta.path_join(f))
	for d in DirAccess.get_directories_at(pasta):
		r.append_array(_arquivos(pasta.path_join(d)))
	return r
