## Fotografa o rosto dos chefes, com fundo transparente. Quem pinta, põe no aro de cobre, faz os rostos dos colossos vestidos com o
## tempo do dia e grava em assets/interface/icones/chefe_<tipo>.png é tools/icones_chefes.py. Precisa de tela:
## VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan \
##   res://tests/assar_chefes.tscn -- <pasta> [tipo...]
## Chefe novo: uma linha em ROSTOS, outra em Elementos.CHEFES e outra em CHEFES do icones_chefes.py; e rodar os dois. Corpo novo de
## um chefe: rodar os dois com o nome dele.
extends Node

const EnemyScript = preload("res://scripts/enemy.gd")
const FOTO := 1024
## Por chefe: giro e inclinação do corpo (graus), o ponto do corpo que fica no meio da foto e o lado dela (em alturas do corpo),
## e em que ponto do "parado" ele está (0 a 1).
const ROSTOS := {
	"carapacu": {"giro": -14.0, "inclina": 0.0, "meio": Vector2(0.0, 0.42), "lado": 0.6, "tempo": 0.0},
	"tecelao": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.06, 0.475), "lado": 0.35, "tempo": 0.0},
	"mae_lodo": {"giro": 20.0, "inclina": 0.0, "meio": Vector2(0.15, 0.475), "lado": 0.42, "tempo": 0.0},
	"eco": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.04, 0.755), "lado": 0.3, "tempo": 0.0},
	"sentinela": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.0, 0.9), "lado": 0.3, "tempo": 0.0},
	"arauto": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.0, 0.865), "lado": 0.29, "tempo": 0.0},
	"silencio": {"giro": 38.0, "inclina": 0.0, "meio": Vector2(0.105, 0.825), "lado": 0.35, "tempo": 0.0},
	"irma_calada": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.0, 0.775), "lado": 0.25, "tempo": 0.0},
	"bruto_elite": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.02, 0.885), "lado": 0.3, "tempo": 0.0},
	"guardiao": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.035, 0.755), "lado": 0.42, "tempo": 0.0},
	"besouro_raiz": {"giro": 48.0, "inclina": 0.0, "meio": Vector2(0.24, 0.42), "lado": 0.48, "tempo": 0.0},
	"escoria": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.04, 0.82), "lado": 0.32, "tempo": 0.0},
	"escorpiao_sal": {"giro": 14.0, "inclina": 8.0, "meio": Vector2(0.07, 0.24), "lado": 0.37, "tempo": 0.0},
	"sapo_badalo": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.08, 0.7), "lado": 0.7, "tempo": 0.0},
	"capitao": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.02, 0.885), "lado": 0.27, "tempo": 0.8},
	"sineiro_mor": {"giro": 12.0, "inclina": -4.0, "meio": Vector2(0.0, 0.875), "lado": 0.27, "tempo": 0.6},
	"isca_mae": {"giro": 34.0, "inclina": 4.0, "meio": Vector2(0.135, 0.755), "lado": 0.38, "tempo": 0.0},
	"porteiro_rei": {"giro": 14.0, "inclina": 0.0, "meio": Vector2(0.036, 0.805), "lado": 0.32, "tempo": 0.6},
	"cicatriz_velha": {"giro": 32.0, "inclina": 0.0, "meio": Vector2(0.42, 0.555), "lado": 0.58, "tempo": 0.0},
}


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0]
	var so := args.slice(1)
	DirAccess.make_dir_recursive_absolute(pasta)
	for kind in ROSTOS:
		if so.is_empty() or kind in so:
			await _foto(kind, ROSTOS[kind], pasta)
	OS.delay_msec(1500)
	get_tree().quit()


func _foto(kind: String, r: Dictionary, pasta: String) -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(FOTO, FOTO)
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.62, 0.74)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	# a luz da frente, quente, de cima; e a brasa por trás, que solta o contorno do fundo escuro
	for l in [[Color(1.0, 0.92, 0.8), 1.15, Vector3(-42, -48, 0), true], [Color(1.0, 0.5, 0.2), 1.6, Vector3(-8, 140, 0), false]]:
		var sol := DirectionalLight3D.new()
		sol.light_color = l[0]
		sol.light_energy = l[1]
		sol.rotation_degrees = l[2]
		sol.shadow_enabled = l[3]
		vp.add_child(sol)
	# o inimigo do jogo, sem o mapa: parado no lugar
	var e = EnemyScript.new()
	e.kind = kind
	vp.add_child(e)
	e.set_physics_process(false)
	# sempre no mesmo ponto do "parado": em cada um a cabeça vai para um lado
	var ap: AnimationPlayer = e.modelo._ap
	e.modelo.set_process(false)
	ap.play("parado")
	ap.seek(ap.current_animation_length * float(r["tempo"]), true)
	ap.pause()
	var alt: float = e.modelo.altura
	e.visual.rotation.y = PI + deg_to_rad(r["giro"])
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = alt * float(r["lado"])
	cam.near = 0.05
	cam.far = alt * 12.0
	var alvo := Vector3(r["meio"].x, r["meio"].y, 0.0) * alt
	vp.add_child(cam)
	cam.position = alvo + Vector3(0, 0, alt * 5.0).rotated(Vector3.RIGHT, -deg_to_rad(r["inclina"]))
	cam.look_at(alvo)
	cam.make_current()
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(pasta.path_join(kind + ".png"))
	print("ROSTO %s altura=%.2f" % [kind, alt])
	vp.queue_free()
	await get_tree().process_frame
