## Fotos dos visuais (scripts/visuais.gd), sem o mapa.
## - "armas": todas as armas, o escudo e a harpa, uma linha por visual (a primeira é a arma como ela é);
## - "mini": as miniaturas da loja, de fundo transparente, em assets/interface/visuais/<id>.png. Refazer quando um visual
##   mudar ou entrar, e importar de novo.
## Os conjuntos no corpo: tests/fotos_adornos.tscn com LISTA="armadura=vigilia+silencio".
## Em Forward+, como no PC. Sem placa de vídeo: /opt/lavapipe. Menos de 1 min cada.
## SO=<id> refaz um só. xvfb-run -a godot --path . --rendering-driver vulkan --resolution 640x360 res://tests/fotos_visuais.tscn -- <pasta> armas|mini
extends "res://tests/fotos_adornos.gd"

const Visuais = preload("res://scripts/visuais.gd")
const Boneco = preload("res://scripts/boneco.gd")

const ESCUDOS := ["arm_escudo_vigia", "arm_escudo_sino", "arm_escudo_ambar"]
const POR_FOLHA := 12
## As classes que aparecem no corpo feminino, nas miniaturas dos trajes.
const DELAS := ["curandeira", "andarilho", "armadilheiro", "cacador"]


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "user://"
	_cam.rotation = Vector3(0, PI, 0)
	if args.size() > 1 and args[1] == "mini":
		await _miniaturas()
	else:
		await _armas(pasta)
	get_tree().quit()


func _foto() -> Image:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return _janela.get_texture().get_image()


func _armas(pasta: String) -> void:
	var lista: Array = Game.WEAPONS.keys().filter(func(w): return w != "maos") + ESCUDOS
	var so := OS.get_environment("SO")  # só um visual, maior
	var linhas: Array = [""] + Visuais.ARMAS.keys() if so == "" else [so]
	for f in ceili(float(lista.size()) / POR_FOLHA):
		var palco := Node3D.new()
		_janela.add_child(palco)
		for c in POR_FOLHA:
			if f * POR_FOLHA + c >= lista.size():
				break
			var id: String = lista[f * POR_FOLHA + c]
			var linha := 0
			for v in linhas:
				var p := Node3D.new()
				palco.add_child(p)
				if id in ESCUDOS:
					Equipamento.Tripo.objeto(p, id, Vector3(0, 0.9, 0))
				else:
					Equipamento.arma(p, id)
				Equipamento.pintar(p, v)
				p.rotation.y = PI * 0.5 + 0.35 if not id in ESCUDOS else 0.0
				var cx := Equipamento.caixa(p)
				p.scale = Vector3.ONE * 0.92 / maxf(cx.size.y, maxf(cx.size.x, cx.size.z))
				p.position = Vector3((POR_FOLHA * 0.5 - c - 0.5) * 0.7, (linhas.size() * 0.5 - 0.5 - linha), 0) - p.basis * cx.get_center()
				linha += 1
		_janela.size = Vector2i(int(POR_FOLHA * 0.7 * 190), linhas.size() * 190) * (1 if so == "" else 2)
		_cam.size = linhas.size()
		_cam.position = _cam.basis.z * 6.0
		(await _foto()).save_png(pasta.path_join("armas_%d.png" % f))
		palco.free()


func _miniaturas() -> void:
	var amb: Environment = (_janela.get_child(0) as WorldEnvironment).environment
	amb.background_mode = Environment.BG_CLEAR_COLOR
	amb.ambient_light_energy = 0.55
	(_janela.get_child(1) as DirectionalLight3D).light_energy = 1.2
	_janela.transparent_bg = true
	_janela.size = Vector2i(512, 512)
	var so := OS.get_environment("SO")  # começo do id: SO=roupa_ refaz só os trajes
	for id in (Visuais.CONJUNTOS.keys() + Visuais.ARMAS.keys()).filter(func(i): return i.begins_with(so)):
		var palco := Node3D.new()
		_janela.add_child(palco)
		if Visuais.CONJUNTOS.has(id):
			var pivo := Node3D.new()
			palco.add_child(pivo)
			var classe := String(Visuais.CONJUNTOS[id].get("classe", ""))
			var quem := {"sexo": "f" if classe in DELAS else "m", "pele": "pele2", "cabelo": "cabelo_03" if classe in DELAS else "cabelo_02"} if classe != "" else {"sexo": "m", "pele": "pele2"}
			Boneco.montar(pivo, {"personagem": VJ.codigo(VJ.normalizar(quem)), "oficio": "batedor", "arma": "maos", "conjunto": id})
			pivo.rotation.y = 0.45
			_cam.size = 1.42 if id == "rastreador" else 1.28
			_cam.position = Vector3(0, 1.58 if id == "rastreador" else 1.47, 0) + _cam.basis.z * 6.0
			if classe != "":  # o traje aparece inteiro, do chapéu à bota, numa miniatura em pé
				_janela.size = Vector2i(512, 716)
				_cam.size = 2.42 if classe == "mago" else 2.06
				_cam.position.y = _cam.size * 0.5 - 0.03
		else:
			var i := 0
			for w in ["espada_vigia", "machado_pedra"]:
				var p := Node3D.new()
				palco.add_child(p)
				Equipamento.arma(p, w)
				Equipamento.pintar(p, id)
				var cx := Equipamento.caixa(p)
				var lado := 1.0 if i == 0 else -1.0
				p.basis = Basis(Vector3.BACK, 0.72 * lado) * Basis(Vector3.UP, PI * 0.5 + 0.25 if i == 0 else -PI * 0.5 - 0.1) * Basis.from_scale(Vector3.ONE / cx.size.y)
				p.position = Vector3(0, 0, 0.14 * lado) - p.basis * cx.get_center()
				i += 1
			_cam.size = 1.02
			_cam.position = _cam.basis.z * 6.0
		await get_tree().create_timer(0.5).timeout  # a pose parada assenta
		var img := await _foto()
		if OS.get_environment("GRANDE") != "":  # uma pasta: guarda ali em tamanho grande, para um cartaz, sem mexer nas da loja
			img.save_png(OS.get_environment("GRANDE").path_join(id + ".png"))
			palco.free()
			_janela.size = Vector2i(512, 512)
			continue
		img.resize(256, 256 * img.get_height() / img.get_width(), Image.INTERPOLATE_LANCZOS)
		_janela.size = Vector2i(512, 512)
		img.save_png(ProjectSettings.globalize_path(Visuais.MINIATURAS + id + ".png"))
		palco.free()
