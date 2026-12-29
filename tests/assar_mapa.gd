## Fotografa os modelos do jogo que viram desenho no mapa (scripts/minimapa.gd): as árvores e pedras de cada terra, os marcos e
## a barca, vistos um pouco de cima e com fundo transparente. As fotos cruas vão para <pasta>; quem recorta, contorna e grava em
## assets/interface/mapa/ é tools/desenhos_do_mapa.py. Precisa de tela:
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tests/assar_mapa.tscn -- <pasta> [nome...]
## Desenho novo: uma linha em MODELOS (o nome da foto e o modelo) e outra na lista de tools/desenhos_do_mapa.py.
extends Node

const Tripo = preload("res://scripts/tripo.gd")
const MarcosScript = preload("res://scripts/marcos.gd")
const FOTO := 512
## nome da foto -> [modelo, giro em graus, inclinação da câmera, luz]
const MODELOS := {
	"bosque_0": ["nat_carvalho_bosque"], "bosque_1": ["nat_arvore_mata_figueira"], "bosque_2": ["nat_arvore_mata_fina"], "bosque_3": ["rec_rocha_musgo"],
	"campina_0": ["nat_arvore_campina"], "campina_1": ["nat_arvore_folha_outono"], "campina_2": ["nat_arvore_betula"], "campina_3": ["nat_rocha_kit_redonda"],
	"pedreira_0": ["pai_rocha_penhasco"], "pedreira_1": ["nat_rocha_kit_monte"], "pedreira_2": ["nat_pinheiro_pedreira"], "pedreira_3": ["nat_rocha_kit_pilha"],
	"salinas_0": ["pai_rocha_salinas"], "salinas_1": ["rec_sal"], "salinas_2": ["nat_arvore_sal"], "salinas_3": ["nat_arvore_seca_espinho"],
	"canion_0": ["pai_mesa_canion"], "canion_1": ["pai_agulha_canion"], "canion_2": ["nat_acacia_canion"], "canion_3": ["nat_cacto"],
	"cinzas_0": ["pai_pico_vulcanico"], "cinzas_1": ["nat_arvore_queimada"], "cinzas_2": ["nat_rocha_kit_lava_escura"], "cinzas_3": ["nat_arvore_cinza_torta"],
	"gelo_0": ["nat_rocha_kit_neve"], "gelo_1": ["nat_pinheiro_neve"], "gelo_2": ["nat_arvore_gelo"], "gelo_3": ["pai_penhasco_gelo"],
	"charco_0": ["nat_salgueiro_charco"], "charco_1": ["nat_mangue"], "charco_2": ["nat_cogumelos"], "charco_3": ["nat_arvore_brejo_cipreste"],
	"vulcao": ["pai_vulcao"], "barca": ["trv_barca", 42.0, 40.0],
}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0]
	var so := args.slice(1)
	DirAccess.make_dir_recursive_absolute(pasta)
	var todos := MODELOS.duplicate()
	for b in MarcosScript.MARCOS:
		var m: Dictionary = MarcosScript.MARCOS[b]
		todos["marco_" + b] = [m["modelo"], rad_to_deg(float(m.get("giro", 0.0))), 18.0, m.get("tom", [])]
	for nome in todos:
		if so.is_empty() or nome in so:
			await _foto(nome, todos[nome], pasta)
	get_tree().quit()


func _foto(nome: String, m: Array, pasta: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FOTO, FOTO)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.72, 0.82)
	env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.7
	cam.position = Vector3(0, 0, 8)
	vp.add_child(cam)
	for l in [[Color(1.0, 0.95, 0.85), 2.2, Vector3(-40, -45, 0)], [Color(0.75, 0.82, 1.0), 0.7, Vector3(-10, 120, 0)]]:
		var sol := DirectionalLight3D.new()
		sol.light_color = l[0]
		sol.light_energy = l[1]
		sol.rotation_degrees = l[2]
		vp.add_child(sol)
	var folha := Node3D.new()
	vp.add_child(folha)
	var peca := Node3D.new()
	folha.add_child(peca)
	Tripo.peca(peca, String(m[0]), 1.0, Vector3.ZERO, 0.0, 60000)
	# no jogo, o que fica perto da câmera some em pontinhos: aqui não
	for mi in peca.find_children("*", "MeshInstance3D", true, false):
		if mi.material_override is BaseMaterial3D:
			mi.material_override.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED
	if m.size() > 3 and not (m[3] as Array).is_empty():
		Tripo.tom(peca, float(m[3][0]), m[3][1])
	folha.basis = Basis(Vector3.RIGHT, deg_to_rad(m[2] if m.size() > 2 else 26.0)) * Basis(Vector3.UP, deg_to_rad(m[1] if m.size() > 1 else 25.0))
	var cx := _caixa(peca, Transform3D(folha.basis) * peca.transform)
	var s := 2.5 / maxf(cx.size.x, cx.size.y)
	folha.scale = Vector3.ONE * s
	folha.position = -cx.get_center() * s
	folha.position.z = 0.0
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)
	vp.queue_free()
	await get_tree().process_frame


func _caixa(n: Node3D, t: Transform3D) -> AABB:
	var cx := AABB()
	var tem := false
	if n is MeshInstance3D and n.mesh != null:
		cx = t * n.get_aabb()
		tem = true
	for f in n.get_children():
		if f is Node3D:
			var c := _caixa(f, t * f.transform)
			if c.size == Vector3.ZERO:
				continue
			cx = cx.merge(c) if tem else c
			tem = true
	return cx
