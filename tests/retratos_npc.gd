## Renders de referência dos NPCs para os retratos da tela de conversa (busto, de frente, fundo transparente).
## Servem de referência de aparência para gerar a arte pintada. Precisa de tela ou xvfb:
## godot --path . res://tests/retratos_npc.tscn -- <pasta de saída>
extends Control

const Previa3D = preload("res://scripts/previa_3d.gd")
const KINDS := ["nena", "tobias", "ilda", "pipa", "voz", "vigias", "fia", "quim", "tito", "bia", "ivo"]

var pasta := "user://"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func _run() -> void:
	var previa := Previa3D.new()
	previa.size = Vector2(1024, 1024)
	add_child(previa)
	previa.vp.size = Vector2i(1024, 1024)
	previa.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for kind in KINDS:
		previa.mostrar_npc(kind)
		previa.giro = 0.0
		for i in 8:
			await RenderingServer.frame_post_draw
		previa.vp.get_texture().get_image().save_png(pasta.path_join("ref_%s.png" % kind))
		print("ref: ", kind)
	get_tree().quit()
