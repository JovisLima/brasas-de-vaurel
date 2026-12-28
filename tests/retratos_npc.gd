## Renders dos NPCs para os retratos da tela de conversa (busto, de frente, fundo transparente, 1024x1024).
## Precisa de tela ou xvfb:
## godot --path . res://tests/retratos_npc.tscn -- <pasta de saída> [passes [kind ...]]
## Sem "passes": um render só, com a luz da prévia (referência de aparência para gerar arte).
## Com "passes": dois renders por NPC, para tools/pintar_retratos.py montar o retrato pintado:
##   cor_<kind>.png = cor da textura sem luz;  luz_<kind>.png = só a luz (modelo branco), na mesma pose.
extends Control

const Previa3D = preload("res://scripts/previa_3d.gd")
const KINDS := ["nena", "tobias", "ilda", "pipa", "voz", "vigias", "fia", "quim", "tito", "bia", "ivo",
	"ofc_andarilho", "ofc_curandeira", "ofc_bardo", "ofc_cacador", "ofc_batedor"]
## Quem sairia pequeno no quadro do busto: [quanto a lente fecha, quanto o olhar desce (m)].
const DE_PERTO := {"ofc_andarilho": [0.7, 0.07], "ofc_curandeira": [0.9, 0.06], "ofc_bardo": [0.8, 0.07], "ofc_cacador": [0.68, 0.07], "ofc_batedor": [0.68, 0.06]}

var pasta := "user://"
var passes := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	passes = args.size() > 1 and args[1] == "passes"
	_run.call_deferred()


func _salvar(previa, nome: String) -> void:
	for i in 6:
		await RenderingServer.frame_post_draw
	previa.vp.get_texture().get_image().save_png(pasta.path_join(nome))


func _run() -> void:
	var previa := Previa3D.new()
	previa.size = Vector2(1024, 1024)
	add_child(previa)
	previa.vp.size = Vector2i(1024, 1024)
	previa.vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var quais := OS.get_cmdline_user_args().slice(2)
	for kind in (KINDS if quais.is_empty() else Array(quais)):
		previa.mostrar_npc(kind)
		previa.giro = 0.0
		for i in 5:  # a prévia ainda acerta a câmera nos primeiros quadros
			await get_tree().process_frame
		var perto: Array = DE_PERTO.get(kind, [1.0, 0.0])
		previa.camera.fov *= perto[0]
		previa.camera.v_offset = -perto[1]
		if not passes:
			await _salvar(previa, "ref_%s.png" % kind)
			print("ref: ", kind)
			continue
		# a pose parada no mesmo quadro da animação nos dois passes
		for ap in previa.pivo.find_children("*", "AnimationPlayer", true, false):
			ap.seek(0.4, true)
			ap.pause()
		for tw in previa.get_tree().get_processed_tweens():
			tw.pause()
		var malhas: Array = previa.pivo.find_children("*", "MeshInstance3D", true, false)
		var originais := {}
		for mi in malhas:
			originais[mi] = mi.material_override
			var m = mi.material_override if mi.material_override != null else mi.get_active_material(0)
			if m is BaseMaterial3D:
				var u := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				u.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				u.rim_enabled = false
				u.emission_enabled = false
				mi.material_override = u
		await _salvar(previa, "cor_%s.png" % kind)
		var branco := StandardMaterial3D.new()
		branco.albedo_color = Color(0.8, 0.8, 0.8)
		branco.roughness = 1.0
		branco.metallic_specular = 0.0
		branco.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
		for mi in malhas:
			mi.material_override = branco
		await _salvar(previa, "luz_%s.png" % kind)
		for mi in malhas:
			mi.material_override = originais[mi]
		print("passes: ", kind)
	get_tree().quit()
