## Conferência dos bigodes e adornos: folhas com vários personagens, cada um em algumas vistas, só a cabeça.
## LISTA="cabelo=cabelo_03,bigode=bigode_01;cabeca=cabeca_01,cabelo=*" (um grupo por ponto e vírgula; "*" = todos os
## daquele campo) SEXO=m,f VISTAS=f,q,l,c FOCO=rosto|cabeca|pescoco|corpo COLUNAS=2 LINHAS=4 LADO=260
## De perto: ALVO=x,y,z (m, contado do osso da cabeça; x = esquerda do personagem, z = frente) QUADRO=0.12
## Na LISTA também valem armadura=couraca_ferro, capa=capa_la (ou *), clipe=run@0.3+attack@0.2 e leve=0+1 (1 = as malhas
## da partida). Como na partida, com o zoom todo: INCLINA=53 FOCO=corpo LADO=210 (o tamanho em pixels numa tela de 1080).
## Em Forward+, como no PC: em OpenGL a transparência e a sombra do cabelo são outras. Sem placa de vídeo: /opt/lavapipe.
## godot --path . --rendering-driver vulkan --resolution 1600x1000 res://tests/fotos_adornos.tscn -- <pasta> <nome>
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Adornos = preload("res://scripts/adornos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")

const VISTAS := {"f": 0.0, "q": 0.7, "d": -0.7, "l": PI * 0.5, "e": -PI * 0.5, "t": 2.4, "c": PI}
## Foco -> [altura do meio, contada do osso da cabeça (no corpo inteiro, do chão), tamanho do quadro (m)].
const FOCOS := {"rosto": [0.07, 0.30], "cabeca": [0.10, 0.44], "pescoco": [-0.05, 0.44], "corpo": [1.0, 2.1]}


var _janela: SubViewport
var _cam: Camera3D


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	_janela = SubViewport.new()
	_janela.own_world_3d = true
	_janela.msaa_3d = Viewport.MSAA_4X
	_janela.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_janela)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.39, 0.44)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.36
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	_janela.add_child(env)
	var l := DirectionalLight3D.new()
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 6.0
	l.light_energy = 0.42
	l.light_color = Color(1.0, 0.95, 0.87)
	_janela.add_child(l)
	l.rotation_degrees = Vector3(-38, 150, 0)
	_cam = Camera3D.new()
	_janela.add_child(_cam)
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.rotation = Vector3(0, PI, 0)
	_run.call_deferred()


func _grupos() -> Array:
	var r := []
	for g in _amb("LISTA", "").split(";", false):
		var lista := [{"cor": "castanho", "pele": "pele2", "cabelo": ""}]
		for par in g.split(",", false):
			var c := par.get_slice("=", 0)
			var v := par.get_slice("=", 1)
			var tabela: Dictionary = {"cabelo": VJ.CABELOS, "barba": VJ.BARBAS, "pele": VJ.PELES, "cor": VJ.CORES_CABELO, "armadura": Game.ARMORS, "capa": Game.CAPAS}.get(c, Adornos.CAMPOS.get(c, {}))
			var vals: Array = tabela.keys().filter(func(x): return x != "") if v == "*" else Array(v.split("+"))
			var nova := []
			for d in lista:
				for x in vals:
					var d2: Dictionary = d.duplicate()
					d2[c] = x
					nova.append(d2)
			lista = nova
		r.append_array(lista)
	return r


## Uma foto por personagem e vista, coladas em folhas de COLUNAS x LINHAS personagens.
func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta: String = args[0] if args.size() > 0 else "user://"
	var nome: String = args[1] if args.size() > 1 else "adornos"
	var vistas := _amb("VISTAS", "f,q,l").split(",")
	var foco: Array = FOCOS[_amb("FOCO", "cabeca")]
	var perto := _amb("ALVO", "").split(",", false)
	if _amb("QUADRO", "") != "":
		foco = [foco[0], float(_amb("QUADRO", ""))]
	var colunas := int(_amb("COLUNAS", "2"))
	var linhas := int(_amb("LINHAS", "4"))
	var lado := int(_amb("LADO", "260"))
	var alto := lado * (2 if foco[1] > 1.0 else 1)
	var grupos := _grupos()
	_janela.size = Vector2i(lado, alto)
	_cam.size = foco[1]
	_cam.rotation = Vector3(-deg_to_rad(float(_amb("INCLINA", "0"))), PI, 0)
	for sexo in _amb("SEXO", "m,f").split(","):
		var folha: Image = null
		for i in grupos.size():
			var vez := i % (colunas * linhas)
			if vez == 0:
				var usadas := mini(linhas, ceili(float(grupos.size() - i) / colunas))
				folha = Image.create(colunas * vistas.size() * lado, usadas * alto, false, Image.FORMAT_RGB8)
			var d: Dictionary = grupos[i].duplicate()
			d["sexo"] = sexo
			var p := Node3D.new()
			_janela.add_child(p)
			var n := VJ.montar(p, VJ.normalizar(d), 1.85, String(d.get("leve", "0")) == "1")
			if grupos[i].has("armadura"):
				Equipamento.armadura(n, grupos[i]["armadura"])
			if grupos[i].has("capa"):
				Equipamento.capa(n, grupos[i]["capa"])
			var ap = n.get_node_or_null("Anim")
			var clipe := String(grupos[i].get("clipe", "idle@0"))
			if ap != null:
				ap.play(clipe.get_slice("@", 0))
				ap.seek(float(clipe.get_slice("@", 1)), true)
				ap.pause()
			var sk: Skeleton3D = VJ.corpo_na_pele(n)["skel"]
			var cabeca := -1
			for b in sk.get_bone_count():
				if sk.get_bone_name(b).to_lower().ends_with("head"):
					cabeca = b
			for a in vistas.size():
				p.rotation.y = VISTAS[vistas[a]]
				# a câmera segue a cabeça, que sai do lugar conforme a animação e o corpo
				var alvo := sk.global_transform * sk.get_bone_global_pose(cabeca).origin if foco[1] < 1.0 else Vector3(0, foco[0], 0)
				if not perto.is_empty():  # do espaço do corpo (x = esquerda dele, z = frente) para o do modelo
					alvo += p.global_basis * Vector3(-float(perto[0]), float(perto[1]), -float(perto[2])) - Vector3(0, foco[0], 0)
				else:
					alvo += p.global_basis * Vector3(0, 0, -float(foco[1]) * 0.12)
				_cam.position = alvo + Vector3(0, float(foco[0]) if foco[1] < 1.0 else 0.0, 0) + _cam.basis.z * 6.0
				for q in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := _janela.get_texture().get_image()
				img.convert(Image.FORMAT_RGB8)
				folha.blit_rect(img, Rect2i(0, 0, lado, alto), Vector2i(((vez % colunas) * vistas.size() + a) * lado, vez / colunas * alto))
			p.free()
			if vez == colunas * linhas - 1 or i == grupos.size() - 1:
				folha.save_png(pasta.path_join("%s_%s%s.png" % [nome, sexo, "" if grupos.size() <= colunas * linhas else "_%d" % (i / (colunas * linhas))]))
	get_tree().quit()


func _amb(nome: String, padrao: String) -> String:
	var v := OS.get_environment(nome)
	return v if v != "" else padrao
