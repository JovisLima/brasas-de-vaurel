## Raio-x do peso da vila: reproduz a noite 8 dentro da muralha (Tecelão vivo, Enfumados atacando, neblina) e
## diz o que pesa. Dois modos:
##  - com tela (ou xvfb): chamadas de desenho e triângulos por passe (tela e sombra), tempo de desenho, luzes acesas,
##    censo de "quem" são os triângulos, e o ganho de desligar cada suspeito (TESTES).
##    godot --path . --resolution 1600x900 res://tests/peso_vila.tscn -- [saida.txt] [fotos/]
##  - sem tela: tempo de script e de física por quadro, e a lista das funções mais caras (precisa de -d).
##    godot --headless -d --fixed-fps 60 --path . res://tests/peso_vila.tscn -- [saida.txt] < /dev/null
## Variáveis: VOLTAS=6 (sem tela, quantas vezes alterna os testes), QUALIDADE=alta|media|baixa, MOMENTO=dia,noite,ataque, TESTES=nome,nome (vazio = todos; "nao" = nenhum),
## CENSO=nao, INIMIGOS=60, QUADROS=600 (sem tela), POLARIS=nao (liga o MSAA, que a RX 580 não usa), ZOOM=1.4,
## LEVE=sim (tela e sombra minúsculas: mede só o processador preparando o desenho), AMOSTRA=3 (quadros por medida)
extends Node

const Qualidade = preload("res://scripts/qualidade.gd")
const Util = preload("res://scripts/util.gd")
const Vista = preload("res://scripts/vista.gd")

var main
var linhas: PackedStringArray = []
var pasta := ""
var sem_tela := DisplayServer.get_name() == "headless"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	seed(8)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func diz(t: String) -> void:
	print("PESO ", t)
	linhas.append(t)


func _env(nome: String, padrao: String) -> String:
	return OS.get_environment(nome) if OS.has_environment(nome) else padrao


func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var saida: String = args[0] if args.size() > 0 else "user://peso_vila.txt"
	pasta = args[1] if args.size() > 1 else ""
	if pasta != "":
		DirAccess.make_dir_recursive_absolute(pasta)
	get_viewport().disable_3d = true
	await quadros(2)
	main.menu.close()
	main._choose_oficio(main.player, "armadilheiro", true)
	main.menu.close()
	await quadros(2)
	main.begin_season()
	if main.cenas.has_method("pular"):
		main.cenas.pular()
	main.menu.close()
	await quadros(2)
	main.hud.show_message("", 0.01)
	Game.settings["qualidade"] = _env("QUALIDADE", "alta")
	Game.settings["zoom"] = float(_env("ZOOM", "1.4"))
	Qualidade.aplicar(main)
	if _env("LEVE", "nao") == "sim":
		# só o processador interessa: tela e mapas de sombra minúsculos, para a placa de mentira não disputar os núcleos
		get_viewport().scaling_3d_scale = 0.2
		RenderingServer.directional_shadow_atlas_set_size(256, true)
		get_viewport().positional_shadow_atlas_size = 256
	if _env("POLARIS", "sim") == "sim":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
	main.teste_dev.imortal = true
	_vila_melhorada()
	for m in _env("MOMENTO", "dia,noite,ataque").split(","):
		await _momento(m)
	var f := FileAccess.open(saida, FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(linhas) + "\n")
	print("PESO FIM")
	get_tree().quit()


## A vila de quem chegou à noite 8: sino nível 3, portões nível 2 e uma torre-brasa em cada base.
func _vila_melhorada() -> void:
	main.bell.level = 3
	main.bell.max_health = 99999.0
	main.bell.health = 99999.0
	for g in get_tree().get_nodes_in_group("portoes"):
		g.set_level(2, true)
	for b in get_tree().get_nodes_in_group("bases_torre").slice(0, 4):
		var s = main.StructureScript.new()
		s.kind = "torre"
		s.main = main
		main.add_child(s)
		s.global_position = b.global_position


func _momento(m: String) -> void:
	main.day = 8
	main.player.global_position = Vector3(-11.0, main.altura(Vector3(-11, 0, 10.5)) + 0.3, 10.5)
	main.player.velocity = Vector3.ZERO
	if m == "dia":
		main.is_night = false
		main.phase_left = main.duracao_dia() * 0.6
	else:
		main.tempo.definir("neblina")
		main._start_night()
		main.levas.clear()
		main.spawn_queue = 0
		main.phase_left = 9999.0
		if m == "noite":
			if is_instance_valid(main.colossus):
				main.colossus.set_physics_process(false)
		else:
			_atacar(int(_env("INIMIGOS", "60")))
	# a luz da noite vai chegando aos poucos: adianta
	for i in 400:
		main._update_lighting(0.1)
	get_viewport().disable_3d = false
	if sem_tela:
		await _medir_cpu(m)
		return
	await quadros(4)
	await _linha_de_base(m)
	if pasta != "":
		await foto(m)
	if _env("CENSO", "sim") == "sim":
		_censos(m)
	await _testes(m)


## Enfumados chegando: metade nos portões, metade a caminho pelas rampas.
func _atacar(n: int) -> void:
	var portoes := get_tree().get_nodes_in_group("portoes")
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	for i in n:
		var g = portoes[i % portoes.size()]
		var fora: Vector3 = g.dir
		var lado := Vector3(-fora.z, 0, fora.x)
		var d := rng.randf_range(2.0, 6.0) if i % 2 == 0 else rng.randf_range(6.0, 22.0)
		var p: Vector3 = g.global_position + fora * d + lado * rng.randf_range(-2.2, 2.2)
		p.y = main.altura(p) + 0.3
		main._make_enemy(main._wave_kind(), p)


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.9)


# ---------------------------------------------------------------- com tela

func _info() -> Dictionary:
	var vp := get_viewport().get_viewport_rid()
	var r := {}
	for par in [["tela", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE], ["sombra", RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]]:
		r[par[0] + "_obj"] = RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_OBJECTS_IN_FRAME)
		r[par[0] + "_tri"] = RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		r[par[0] + "_dc"] = RenderingServer.viewport_get_render_info(vp, par[1], RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	r["gpu"] = RenderingServer.viewport_get_measured_render_time_gpu(vp)
	r["cpu"] = RenderingServer.viewport_get_measured_render_time_cpu(vp)
	r["arrumar"] = RenderingServer.get_frame_setup_time_cpu()
	return r


func _medir_quadros(n: int) -> Dictionary:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await quadros(3)
	var soma := {}
	for i in n:
		await get_tree().process_frame
		var r := _info()
		for k in r:
			soma[k] = float(soma.get(k, 0.0)) + float(r[k]) / n
	return soma


func _txt(r: Dictionary) -> String:
	return "tela %5d desenhos %6.2f mi tri | sombra %5d desenhos %6.2f mi tri | placa %7.0f ms | processador: arrumar %5.2f + mandar desenhar %5.2f ms" % [
		r["tela_dc"], r["tela_tri"] / 1e6, r["sombra_dc"], r["sombra_tri"] / 1e6, r["gpu"], r["arrumar"], r["cpu"]]


var _base := {}

func _linha_de_base(m: String) -> void:
	_base = await _medir_quadros(int(_env("AMOSTRA", "3")))
	diz("%-8s %-22s %s" % [m, "BASE", _txt(_base)])


## Cada teste desliga um suspeito, mede e religa.
func _testes(m: String) -> void:
	var quais := _env("TESTES", "")
	if quais == "nao":
		return
	var lista := {
		"lod_1px": _t_lod.bind(1.0), "lod_2px": _t_lod.bind(2.0),
		"sem_camada_fosca": _t_camada, "sem_realce": _t_realce,
		"sem_sombra_fogo": _t_sombra_fogo, "sem_luz_pontual": _t_luzes, "sombra_lua_off": _t_sombra_lua, "mapa_4096": _t_mapa,
		"sem_ssao": _t_env.bind("ssao_enabled"), "sem_glow": _t_env.bind("glow_enabled"), "sem_smaa": _t_smaa,
		"sem_inimigos": _t_grupo.bind("enemies"), "sem_npcs": _t_grupo.bind("npcs"), "sem_3d_nenhum": _t_mundo,
		"sem_particulas": func(): return _esconder(_todos("CPUParticles3D") + _todos("GPUParticles3D")),
		"sem_hud": func(): return _esconder([main.hud]), "sem_grama": func(): return _esconder(_todos("MultiMeshInstance3D")),
	}
	for nome in lista:
		if quais != "" and not nome in quais.split(","):
			continue
		var volta: Callable = lista[nome].call()
		var r: Dictionary = await _medir_quadros(int(_env("AMOSTRA", "3")))
		diz("%-8s %-22s %s" % [m, nome, _txt(r)])
		volta.call()
		await quadros(2)


func _todos(classe: String) -> Array:
	return get_tree().root.find_children("*", classe, true, false)


func _t_lod(px: float) -> Callable:
	var antes := get_viewport().mesh_lod_threshold
	get_viewport().mesh_lod_threshold = px
	return func(): get_viewport().mesh_lod_threshold = antes


func _t_camada() -> Callable:
	var tirados: Array = []
	for mi in _todos("GeometryInstance3D"):
		var mo: Material = mi.material_override
		if mo != null and mo.next_pass != null and not tirados.any(func(t): return t[0] == mo):
			tirados.append([mo, mo.next_pass])
			mo.next_pass = null
	return func():
		for t in tirados:
			t[0].next_pass = t[1]


func _esconder(lista: Array) -> Callable:
	var vis: Array = lista.filter(func(n): return n.visible)
	for n in vis:
		n.visible = false
	return func():
		for n in vis:
			if is_instance_valid(n):
				n.visible = true


func _t_realce() -> Callable:
	return _esconder(_todos("OmniLight3D").filter(func(l): return String(l.name).begins_with("RealcePersonagem")))


func _t_luzes() -> Callable:
	return _esconder(_todos("OmniLight3D") + _todos("SpotLight3D"))


func _t_sombra_fogo() -> Callable:
	var com: Array = (_todos("OmniLight3D") + _todos("SpotLight3D")).filter(func(l): return l.shadow_enabled)
	for l in com:
		l.shadow_enabled = false
	return func():
		for l in com:
			l.shadow_enabled = true


func _t_sombra_lua() -> Callable:
	# main religa a sombra e acerta o alcance dela a cada quadro: aqui ninguém mais entra no mapa
	for l in [main.lua, main.sun]:
		l.shadow_caster_mask = 0
	return func():
		for l in [main.lua, main.sun]:
			l.shadow_caster_mask = 0xFFFFFFFF


func _t_mapa() -> Callable:
	RenderingServer.directional_shadow_atlas_set_size(4096, true)
	return func(): RenderingServer.directional_shadow_atlas_set_size(int(Qualidade.DADOS[Qualidade.atual()]["mapa_sol"]), true)


func _t_env(prop: String) -> Callable:
	var antes: bool = main.env.get(prop)
	main.env.set(prop, false)
	return func(): main.env.set(prop, antes)


func _t_smaa() -> Callable:
	var antes := get_viewport().screen_space_aa
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	return func(): get_viewport().screen_space_aa = antes


func _t_grupo(g: String) -> Callable:
	return _esconder(get_tree().get_nodes_in_group(g))


func _t_mundo() -> Callable:
	return _esconder([main])


# ---------------------------------------------------------------- censo

## Quem são os triângulos: por passe (tela, cada faixa da sombra da lua ou do sol).
func _censos(m: String) -> void:
	var cam := get_viewport().get_camera_3d()
	var luz: DirectionalLight3D = main.lua if main.lua.visible and main.lua.shadow_enabled else main.sun
	var tela := _censo(cam.get_frustum(), false)
	_diz_censo(m, "tela", tela)
	var dist: float = luz.directional_shadow_max_distance
	var cortes := [0.0, luz.directional_shadow_split_1, luz.directional_shadow_split_2, luz.directional_shadow_split_3, 1.0]
	if luz.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS:
		cortes = [0.0, luz.directional_shadow_split_1, 1.0]
	elif luz.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL:
		cortes = [0.0, 1.0]
	var soma := {}
	for i in cortes.size() - 1:
		var de := maxf(cam.near, float(cortes[i]) * dist)
		if i > 0 and luz.directional_shadow_blend_splits:
			de = float(cortes[i - 1]) * dist
		var c := _censo(_planos_da_luz(cam, luz, maxf(cam.near, de), float(cortes[i + 1]) * dist), true)
		var t := 0
		var o := 0
		for k in c:
			t += c[k][0]
			o += c[k][1]
			if not soma.has(k):
				soma[k] = [0, 0, 0]
			for j in 3:
				soma[k][j] += c[k][j]
		diz("%-8s faixa %d (%.0f a %.0f m): %.2f mi tri em %d objetos" % [m, i + 1, float(cortes[i]) * dist, float(cortes[i + 1]) * dist, t / 1e6, o])
	_diz_censo(m, "sombra", soma)
	_diz_luzes(m, cam)


func _planos_da_luz(cam: Camera3D, luz: DirectionalLight3D, de: float, ate: float) -> Array[Plane]:
	var tam := get_viewport().get_visible_rect().size
	var pontos: Array[Vector3] = []
	for z in [de, ate]:
		for canto in [Vector2.ZERO, Vector2(tam.x, 0), Vector2(0, tam.y), tam]:
			pontos.append(cam.project_position(canto, z))
	var b := luz.global_basis.orthonormalized()
	var planos: Array[Plane] = []
	for eixo in [b.x, b.y]:
		var a := INF
		var c := -INF
		for p in pontos:
			a = minf(a, eixo.dot(p))
			c = maxf(c, eixo.dot(p))
		planos.append(Plane(eixo, c))
		planos.append(Plane(-eixo, -a))
	var zmin := INF
	for p in pontos:
		zmin = minf(zmin, b.z.dot(p))
	planos.append(Plane(-b.z, -zmin))
	planos.append(Plane(b.z, zmin + 5000.0))
	return planos


## {nome: [triângulos, objetos, superfícies]} de tudo o que cabe nos planos.
func _censo(planos: Array[Plane], sombra: bool) -> Dictionary:
	var r := {}
	var cam := get_viewport().get_camera_3d().global_position
	for id in RenderingServer.instances_cull_convex(planos, get_viewport().get_world_3d().scenario):
		var no := instance_from_id(id) as GeometryInstance3D
		if no == null or not no.is_visible_in_tree():
			continue
		if sombra and no.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		var centro: Vector3 = no.global_transform * no.get_aabb().get_center()
		var d := centro.distance_to(cam)
		if no.visibility_range_end > 0.0 and d > no.visibility_range_end + no.visibility_range_end_margin:
			continue
		if no.visibility_range_begin > 0.0 and d < no.visibility_range_begin - no.visibility_range_begin_margin:
			continue
		var malha: Mesh = null
		var copias := 1
		if no is MeshInstance3D:
			malha = no.mesh
		elif no is MultiMeshInstance3D and no.multimesh != null:
			malha = no.multimesh.mesh
			copias = no.multimesh.visible_instance_count if no.multimesh.visible_instance_count >= 0 else no.multimesh.instance_count
		elif no is CPUParticles3D:
			malha = no.mesh
			copias = no.amount
		if malha == null:
			continue
		var t := 0
		var passes := 1
		if not sombra:
			var mat: Material = no.material_override if no.material_override != null else (malha.surface_get_material(0) if malha.get_surface_count() > 0 else null)
			if mat != null and mat.next_pass != null:
				passes += 1
			if no.material_overlay != null:
				passes += 1
		t = _tris(malha) * copias * passes
		var nome := _nome(no, malha)
		if not r.has(nome):
			r[nome] = [0, 0, 0]
		r[nome][0] += t
		r[nome][1] += 1
		r[nome][2] += malha.get_surface_count() * passes
	return r


var _cache_tris := {}

func _tris(malha: Mesh) -> int:
	if not _cache_tris.has(malha):
		var n := 0
		for s in malha.get_surface_count():
			var a := malha.surface_get_arrays(s)
			var idx = a[Mesh.ARRAY_INDEX]
			n += (idx.size() if idx != null and idx.size() > 0 else a[Mesh.ARRAY_VERTEX].size()) / 3
		_cache_tris[malha] = n
	return _cache_tris[malha]


## De qual arquivo veio a malha (ou, se foi montada por código, a textura ou o pai com nome).
func _nome(no: Node, malha: Mesh) -> String:
	if malha.resource_path != "":
		return malha.resource_path.get_slice("::", 0).get_file()
	var mat: Material = no.material_override if no.material_override != null else (malha.surface_get_material(0) if malha.get_surface_count() > 0 else null)
	if mat is BaseMaterial3D and mat.albedo_texture != null and mat.albedo_texture.resource_path != "":
		return "~" + mat.albedo_texture.resource_path.get_file()
	if mat is ShaderMaterial and mat.shader != null:
		for p in ["textura", "albedo", "texture_albedo", "tex"]:
			var tx = mat.get_shader_parameter(p)
			if tx is Texture2D and tx.resource_path != "":
				return "~" + tx.resource_path.get_file()
	var n: Node = no
	while n != null and n != main:
		if n.scene_file_path != "":
			return n.scene_file_path.get_file()
		if n.has_meta("arquivo"):
			return String(n.get_meta("arquivo"))
		if n.get_script() != null:
			return "(%s) %s" % [n.get_script().resource_path.get_file(), malha.get_class()]
		n = n.get_parent()
	return "%s %s" % [no.name.rstrip("0123456789@"), malha.get_class()]


func _diz_censo(m: String, passe: String, c: Dictionary) -> void:
	var nomes: Array = c.keys()
	nomes.sort_custom(func(a, b): return c[a][0] > c[b][0])
	var t := 0
	var o := 0
	var s := 0
	for k in nomes:
		t += c[k][0]
		o += c[k][1]
		s += c[k][2]
	diz("%-8s CENSO %s: %.2f mi tri, %d objetos, %d superfícies (malha cheia)" % [m, passe, t / 1e6, o, s])
	for k in nomes.slice(0, int(_env("TOPO", "40"))):
		diz("%-8s   %-7s %7.3f mi  %4d obj  %4d sup  %s" % [m, passe, c[k][0] / 1e6, c[k][1], c[k][2], k])


func _diz_luzes(m: String, cam: Camera3D) -> void:
	var planos := cam.get_frustum()
	var cont := {}
	var total := [0, 0, 0]
	for l in _todos("OmniLight3D") + _todos("SpotLight3D"):
		if not l.is_visible_in_tree() or l.light_energy <= 0.0:
			continue
		total[0] += 1
		var r: float = l.omni_range if l is OmniLight3D else l.spot_range
		var p: Vector3 = l.global_position
		if planos.any(func(pl): return pl.distance_to(p) > r):
			continue
		if l.distance_fade_enabled and p.distance_to(cam.global_position) > l.distance_fade_begin + l.distance_fade_length:
			continue
		total[1] += 1
		if l.shadow_enabled:
			total[2] += 1
		var n: Node = l
		while n != null and n.get_script() == null:
			n = n.get_parent()
		var k := "%s%s%s" % [n.get_script().resource_path.get_file() if n != null else "?", " realce" if String(l.name).begins_with("Realce") else "", " SOMBRA" if l.shadow_enabled else ""]
		cont[k] = int(cont.get(k, 0)) + 1
	diz("%-8s LUZES: %d acesas no mapa, %d na tela, %d com sombra: %s" % [m, total[0], total[1], total[2], str(cont)])


# ---------------------------------------------------------------- sem tela

## Sem tela: desliga um suspeito por vez e mede só o processador. As opções se alternam em várias voltas curtas, para o
## andamento do ataque e a oscilação da máquina não enganarem.
func _testes_cpu(m: String, _n: int) -> void:
	var quais := _env("TESTES", "")
	if quais == "nao":
		return
	var lista := {
		"base": func(): return func(): pass,
		"sem_passo_da_fisica": func():
			PhysicsServer3D.set_active(false)
			return func(): PhysicsServer3D.set_active(true),
		"sem_areas": func(): return _c_prop(_todos("Area3D"), "monitoring", false),
		"sem_bravos": func(): return _c_modo(_inimigos(func(e): return not e.is_guard and not e.is_colossus)),
		"sem_guardas_e_bichos": func(): return _c_modo(_inimigos(func(e): return e.is_guard or e.bicho != "")),
		"sem_colosso": func(): return _c_modo(_inimigos(func(e): return e.is_colossus)),
		"sem_visual_inimigo": func(): return _c_modo(_inimigos(func(_e): return true).map(func(e): return e.visual)),
		"longe_por_inteiro": _c_longe,
		"sem_animacao": func(): return _c_prop(_todos("AnimationMixer"), "active", false),
		"sem_modificador_osso": func(): return _c_prop(_todos("SkeletonModifier3D"), "active", false),
		"sem_particulas_cpu": func(): return _c_modo(_todos("CPUParticles3D")),
		"sem_npcs": func(): return _c_modo(get_tree().get_nodes_in_group("npcs") + get_tree().get_nodes_in_group("vigias")),
		"sem_moradores": func(): return _c_modo([main.moradores]),
		"sem_jogador": func(): return _c_modo([main.player]),
		"sem_recursos": func(): return _c_modo(get_tree().get_nodes_in_group("resources")),
		"sem_hud": func(): return _c_modo([main.hud]),
		"hud_escondida": func(): return _esconder([main.hud]),
		"sem_main": func(): return _c_props_de_processo(main),
	}
	var soma := {}
	var voltas := int(_env("VOLTAS", "6"))
	var meio := {}  # o quadro do meio: uma engasgada da máquina não entra na conta
	for v in voltas:
		for nome in lista:
			if quais != "" and nome != "base" and not nome in quais.split(","):
				continue
			var volta: Callable = lista[nome].call()
			await quadros(3)
			var t0 := Time.get_ticks_usec()
			for q in 12:
				var tq := Time.get_ticks_usec()
				await get_tree().process_frame
				meio.get_or_add(nome, []).append((Time.get_ticks_usec() - tq) / 1000.0)
			soma[nome] = float(soma.get(nome, 0.0)) + (Time.get_ticks_usec() - t0) / 1000.0 / 12.0 / voltas
			volta.call()
			await quadros(1)
	for nome in soma:
		meio[nome].sort()
		meio[nome] = meio[nome][meio[nome].size() / 2]
	for nome in soma:
		diz("%-8s %-24s %6.2f ms por quadro (%+.2f) | quadro do meio %6.2f (%+.2f)" % [m, nome, soma[nome], soma[nome] - soma["base"], meio[nome], meio[nome] - meio["base"]])
	_diz_contagem(m)


## Como era antes de Vista.longe: quem está no fundo da tela anima em todo quadro.
func _c_longe() -> Callable:
	Vista.simplifica = false
	for i in get_tree().get_nodes_in_group("enemies"):
		if i.modelo != null and "_olhar_left" in i.modelo:
			i.modelo._olhar_left = 0.0
	return func():
		Vista.simplifica = true
		for i in get_tree().get_nodes_in_group("enemies"):
			if i.modelo != null and "_olhar_left" in i.modelo:
				i.modelo._olhar_left = 0.0


func _inimigos(filtro: Callable) -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(filtro)


func _c_props_de_processo(n: Node) -> Callable:
	n.set_process(false)
	n.set_physics_process(false)
	return func():
		n.set_process(true)
		n.set_physics_process(true)


## Quantos nós de cada tipo caro estão trabalhando, e onde (quem anima, quem solta partícula, quem processa).
func _diz_contagem(m: String) -> void:
	var anim := _todos("AnimationMixer")
	var eu: Vector3 = main.player.global_position
	for par in [["animação", anim.filter(func(a): return a.active and a.can_process() and (not a is AnimationPlayer or a.is_playing()))],
			["partícula", _todos("CPUParticles3D").filter(func(p): return p.emitting and p.can_process() and p.is_visible_in_tree())],
			["_process", _todos("Node").filter(func(n): return n.is_processing() and n.can_process())],
			["física", _todos("Node").filter(func(n): return n.is_physics_processing() and n.can_process())]]:
		var por := {}
		for a in par[1]:
			var dono: Node = a
			while dono != null and dono.get_script() == null:
				dono = dono.get_parent()
			var pai3: Node = a
			while pai3 != null and not pai3 is Node3D:
				pai3 = pai3.get_parent()
			var longe: bool = pai3 != null and Util.flat_dist((pai3 as Node3D).global_position, eu) > 45.0
			var nome: String = (dono.get_script() as Script).resource_path.get_file() if dono != null else "?"
			if not por.has(nome):
				por[nome] = [0, 0, 0]
			por[nome][0] += 1
			por[nome][1] += 1 if longe else 0
			por[nome][2] += a.amount if a is CPUParticles3D else 0
		var nomes := por.keys()
		nomes.sort_custom(func(x, y): return por[x][0] > por[y][0])
		var partes := PackedStringArray()
		for k in nomes.slice(0, 22):
			partes.append("%s %d (%d a mais de 45 m%s)" % [k, por[k][0], por[k][1], ", %d grãos" % por[k][2] if por[k][2] > 0 else ""])
		diz("%-8s quem usa %s: %d | %s" % [m, par[0], (par[1] as Array).size(), "; ".join(partes)])
	var cada := [0, 0, 0, 0]  # fora da tela, por inteiro, um quadro em dois, um em três
	for e in _inimigos(func(x): return x.modelo != null and "_cada" in x.modelo):
		cada[e.modelo._cada if e.modelo._na_tela else 0] += 1
	diz("%-8s monstros: %d fora da tela, %d por inteiro, %d um quadro em dois, %d um em três" % ([m] + cada))
	var part := _todos("CPUParticles3D")
	diz("%-8s conta: animações %d (tocando %d), esqueletos %d, partículas CPU %d (soltando %d, visíveis %d), GPU %d, áreas %d, corpos %d, nós com _process %d, com física %d" % [m,
		anim.size(), anim.filter(func(a): return a.active and (not a is AnimationPlayer or a.is_playing())).size(), _todos("Skeleton3D").size(),
		part.size(), part.filter(func(p): return p.emitting).size(), part.filter(func(p): return p.emitting and p.is_visible_in_tree()).size(), _todos("GPUParticles3D").size(),
		_todos("Area3D").size(), _todos("PhysicsBody3D").size(),
		_todos("Node").filter(func(n): return n.is_processing() and n.can_process()).size(), _todos("Node").filter(func(n): return n.is_physics_processing() and n.can_process()).size()])


func _c_prop(lista: Array, prop: String, valor) -> Callable:
	var antes: Array = []
	for e in lista:
		if is_instance_valid(e):
			antes.append([e, e.get(prop)])
			e.set(prop, valor)
	return func():
		for a in antes:
			if is_instance_valid(a[0]):
				a[0].set(prop, a[1])


func _c_modo(lista: Array) -> Callable:
	var antes: Array = []
	for e in lista:
		if is_instance_valid(e):
			antes.append([e, e.process_mode])
			e.process_mode = Node.PROCESS_MODE_DISABLED
	return func():
		for a in antes:
			if is_instance_valid(a[0]):
				a[0].process_mode = a[1]


func _medir_cpu(m: String) -> void:
	await quadros(60)
	var n := int(_env("QUADROS", "600"))
	var p := 0.0
	var f := 0.0
	var perfil := EngineDebugger.is_active()
	var t0 := Time.get_ticks_usec()
	for i in n:
		await get_tree().process_frame
		p += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0 / n
		f += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0 / n
	var total := (Time.get_ticks_usec() - t0) / 1000.0 / n
	diz("%-8s CPU por quadro: %.2f ms (processo %.2f, física %.2f) | nós %d, inimigos %d, corpos ativos %d" % [m, total, p, f,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), get_tree().get_nodes_in_group("enemies").size(),
		int(Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))])
	if _env("MICRO", "nao") == "sim":
		await _micro_andar(m)
	await _testes_cpu(m, n)
	if perfil:
		print("PERFIL INICIO ", m)
		EngineDebugger.profiler_enable("scripts", true)
		await quadros(n)
		EngineDebugger.profiler_enable("scripts", false)
		print("PERFIL FIM ", m)


## Quanto custa UM passo de cada Enfumado em pé perto da vila (µs): com a física completa, com cada peça a menos e do
## jeito do jogo (passo_relevo.gd). Todos partem sempre do mesmo lugar e as opções se alternam, para a oscilação da
## máquina não enganar.
func _micro_andar(m: String) -> void:
	var lista: Array = get_tree().get_nodes_in_group("enemies").filter(func(e): return e is CharacterBody3D and not e.is_colossus and e._perto_de_alguem and e.voo <= 0.0 and not e._dormindo)
	get_tree().paused = true  # ninguém morre nem anda no meio da medida
	for e in lista:
		e.max_health = 1e9
		e.health = 1e9  # o fogo das torres segue ardendo com o jogo em pausa
	var chao: StaticBody3D = main.corpo_chao
	var de: Array = lista.map(func(e): return e.global_position)
	var vel: Array = lista.map(func(e): return (Vector3(-e.global_position.x, 0, -e.global_position.z).normalized() * e.speed + Vector3(0, -0.5, 0)))
	var mansos: int = lista.filter(func(e): return main.relevo.manso(e.global_position)).size()
	diz("%-8s MICRO %d inimigos perto, %d em chão manso" % [m, lista.size(), mansos])
	var modos := ["fisica", "sem_chao", "sem_cenario64", "sem_128", "sem_32", "sem_16", "jogo", "jogo_slides3", "jogo_parado", "fisica_parado"]
	var soma := {}
	var fim := {}
	var reps := 24
	for r in reps:
		for modo in modos:
			await get_tree().physics_frame
			for i in lista.size():
				var e = lista[i]
				if e._passo._sem_chao:
					e._passo._sem_chao = false
					e.remove_collision_exception_with(chao)
				match modo:
					"sem_chao": e.add_collision_exception_with(chao)
					"sem_cenario64": e.collision_mask &= ~64
					"sem_128": e.collision_mask &= ~128
					"sem_32": e.collision_mask &= ~32
					"sem_16": e.collision_mask &= ~16
					"jogo_slides3": e.max_slides = 3
				e.global_position = de[i]
				e.velocity = vel[i] if not modo.ends_with("parado") else Vector3(0, -0.5, 0)
			var t0 := Time.get_ticks_usec()
			if modo.begins_with("jogo"):
				for e in lista:
					e._passo.andar(main)
			else:
				for e in lista:
					e.move_and_slide()
			var dt := Time.get_ticks_usec() - t0
			if r > 0:
				soma[modo] = float(soma.get(modo, 0.0)) + float(dt) / lista.size() / (reps - 1)
			fim[modo] = lista.map(func(e): return e.global_position)
			for i in lista.size():
				var e = lista[i]
				e.global_position = de[i]
				if modo == "sem_chao":
					e.remove_collision_exception_with(chao)
				e.collision_mask = 1 | 16 | 32 | 64 | 128
				e.max_slides = 6
	for modo in modos:
		diz("%-8s MICRO %-18s %7.1f us por inimigo" % [m, modo, soma[modo]])
	var dif_y := 0.0
	var dif_xz := 0.0
	for i in lista.size():
		dif_y = maxf(dif_y, absf(fim["jogo"][i].y - fim["fisica"][i].y))
		dif_xz = maxf(dif_xz, Util.flat_dist(fim["jogo"][i], fim["fisica"][i]))
	diz("%-8s MICRO diferença do passo do jogo para a física completa: até %.3f m na altura e %.3f m no plano" % [m, dif_y, dif_xz])
	get_tree().paused = false
