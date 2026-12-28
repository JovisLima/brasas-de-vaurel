## Miniaturas dos bigodes, barbas e adornos para a aba Personagem: cada peça no rosto careca de cada corpo, de fundo
## transparente, em assets/modelos/tripo/adornos/mini/. Refazer quando uma peça mudar ou entrar. [PECAS=bigode,cabeca_03]
## Em Forward+, como no PC (em OpenGL a sombra mancha a pele em volta da boca). Sem placa de vídeo: /opt/lavapipe.
## xvfb-run -a godot --path . --rendering-driver vulkan --resolution 128x128 res://tests/miniaturas_adornos.tscn [-- <pasta da folha>]
extends "res://tests/fotos_adornos.gd"

const LADO := 128
## Campo -> [giro do personagem, ponto olhado a partir do osso da cabeça (x = esquerda dele, y, z = frente), quadro (m)].
const QUADROS := {
	"bigode": [0.0, Vector3(0, 0.05, 0.08), 0.20],
	"barba": [0.45, Vector3(0, -0.004, 0.07), 0.32],
	"marca": [0.0, Vector3(0, 0.085, 0.05), 0.24],
	"rosto": [0.0, Vector3(0, 0.09, 0.05), 0.26],
	"cabeca": [-0.5, Vector3(0, 0.155, 0.02), 0.35],
	"olhos": [0.0, Vector3(0, 0.105, 0.05), 0.24],
	"orelhas": [1.15, Vector3(-0.09, 0.075, 0.0), 0.17],
	"pescoco": [0.0, Vector3(0, -0.095, 0.0), 0.31],
}


func _run() -> void:
	var amb: Environment = (_janela.get_child(0) as WorldEnvironment).environment
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_energy = 0.5
	(_janela.get_child(1) as DirectionalLight3D).light_energy = 1.5
	_janela.transparent_bg = true
	_janela.size = Vector2i(LADO, LADO) * 2
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Adornos.MINIATURAS))
	var so := OS.get_environment("PECAS").split(",", false)
	var folha := Image.create(10 * LADO, 12 * LADO, false, Image.FORMAT_RGBA8)
	folha.fill(Color(0.13, 0.11, 0.12))
	var i := 0
	for sexo in VJ.SEXOS:
		for campo in QUADROS:
			var tabela: Dictionary = VJ.BARBAS if campo == "barba" else Adornos.CAMPOS[campo]
			for id in tabela:
				if not so.is_empty() and not Array(so).any(func(x): return (campo if id == "" else id).begins_with(x)):
					continue
				var img := await _miniatura(sexo, campo, id)
				var t := PortableCompressedTexture2D.new()
				t.keep_compressed_buffer = true  # senão a imagem se perde antes de gravar
				t.create_from_image(img, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, 0.85)
				ResourceSaver.save(t, Adornos.MINIATURAS + "%s_%s.res" % [sexo, campo if id == "" else id])
				folha.blend_rect(img, Rect2i(0, 0, LADO, LADO), Vector2i(i % 10, i / 10) * LADO)
				i += 1
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		folha.crop(10 * LADO, ceili(i / 10.0) * LADO)
		folha.save_png(args[0].path_join("miniaturas.png"))
	get_tree().quit()


func _miniatura(sexo: String, campo: String, id: String) -> Image:
	var q: Array = QUADROS[campo]
	var p := Node3D.new()
	_janela.add_child(p)
	var n := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": "", "cor": "castanho", "pele": "pele2", campo: id}), 1.85)
	var ap = n.get_node_or_null("Anim")
	if ap != null:
		ap.play("idle")
		ap.seek(0.0, true)
		ap.pause()
	p.rotation.y = q[0]
	_cam.size = q[2]
	var sk: Skeleton3D = VJ.corpo_na_pele(n)["skel"]
	await get_tree().process_frame
	for b in sk.get_bone_count():
		if sk.get_bone_name(b).to_lower().ends_with("head"):
			var o: Vector3 = q[1]
			_cam.position = sk.global_transform * sk.get_bone_global_pose(b).origin + p.global_basis * Vector3(-o.x, o.y, -o.z)
	_cam.position.z = -6
	for k in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _janela.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	img.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	p.free()
	return img
