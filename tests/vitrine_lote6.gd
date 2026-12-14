## Vitrine dos modelos do lote 6 do Tripo (árvores, pedras e cristais), lado a lado com o nome.
## Uso (precisa de tela ou xvfb): godot --path . res://tests/vitrine_lote6.tscn -- <pasta>
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const GRUPOS := {
	"arvores": [["nat_carvalho_bosque", 8.0], ["nat_arvore_ambar", 7.0], ["nat_arvore_campina", 6.0], ["nat_macieira", 4.5],
		["nat_zimbro_canion", 4.0], ["nat_acacia_canion", 6.0], ["nat_pinheiro_pedreira", 7.0], ["nat_arvore_sal", 5.0],
		["nat_salgueiro_charco", 6.0], ["nat_mangue", 6.0], ["nat_arvore_escura", 6.0], ["nat_arvore_brasa", 6.0],
		["nat_arvore_gelo", 5.0], ["nat_arvore_vila", 4.0], ["nat_cacto", 2.0], ["nat_arbusto_sal", 1.0]],
	"pedras_cristais": [["rec_veio_ferro", 1.8], ["rec_rocha_canion", 2.0], ["rec_rocha_musgo", 1.6], ["rec_obsidiana", 1.9],
		["nat_pedra_lava", 1.2], ["rec_bloco_gelo", 1.8], ["pai_rocha_salinas", 4.0], ["pai_mesa_canion", 4.0],
		["nat_laje_sal", 0.3], ["pr_drop_minerio", 0.5], ["rec_cristal_eco", 2.0], ["rec_sal_rosa", 2.2], ["rec_enxofre", 1.2],
		["rec_cristal_brasa", 1.0], ["nat_cristais_pequenos", 0.8], ["nat_geodo", 1.0], ["pr_drop_cristal", 0.5]],
}


func _ready() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.6, 0.66)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.85)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -35, 0)
	sol.light_energy = 1.3
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	chao.mesh = pm
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color(0.42, 0.45, 0.35)
	chao.material_override = cm
	add_child(chao)
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[args.size() - 1] if args.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(pasta)
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 40
	for g in GRUPOS:
		var raiz := Node3D.new()
		add_child(raiz)
		var lista: Array = GRUPOS[g]
		var cols := 6
		var passo := 10.0 if g == "arvores" else 6.0
		for i in lista.size():
			var item: Array = lista[i]
			var arq: String = item[0]
			if not ResourceLoader.exists("res://assets/modelos/tripo/" + arq + ".glb"):
				continue
			var no := Node3D.new()
			raiz.add_child(no)
			no.position = Vector3((i % cols - (cols - 1) / 2.0) * passo, 0, (i / cols) * passo * 1.1)
			Tripo.objeto(no, arq, Vector3(0, float(item[1]), 0), 0.4)
			var l := Label3D.new()
			l.text = arq
			l.font_size = 64 if g == "arvores" else 48
			l.pixel_size = 0.01
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.outline_size = 12
			l.position = Vector3(0, 0.3, passo * 0.38)
			no.add_child(l)
		var linhas := ceili(lista.size() / float(cols))
		var meio := Vector3(0, 0, (linhas - 1) * passo * 1.1 / 2.0)
		cam.position = meio + Vector3(0, passo * 2.2, passo * (3.6 + linhas * 0.5))
		cam.look_at(meio + Vector3(0, 1.0, 0))
		await get_tree().create_timer(1.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("lote6_" + g + ".png"))
		print("foto: ", g)
		raiz.queue_free()
		await get_tree().process_frame
	get_tree().quit()
