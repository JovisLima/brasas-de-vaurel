extends Node
## Compila cada .gdshader do jogo e aponta os que não passam ou caem numa armadilha conhecida. Só vale no Forward+, o modo em que se joga: sem tela a Godot
## não compila nada, e o modo de compatibilidade aceita coisas que o Forward+ recusa (o efeito some, sem quebrar o jogo).
##   godot --path . --rendering-method forward_plus res://tests/shaders_teste.tscn [-- <parte do nome>...]
## Numa máquina sem placa de vídeo: VK_ICD_FILENAMES=<Vulkan por software>.json xvfb-run -a godot [...] --rendering-driver vulkan

const Diagnostico := preload("res://scripts/diagnostico.gd")
const InimigoTripo := preload("res://scripts/inimigo_tripo.gd")
const PASTAS := ["res://scripts", "res://shaders", "res://assets"]
## O shader dos mascotes é montado em código, a partir do inimigo_tripo.gdshader.
const MASCOTES := "inimigo_tripo.shader_amigo()"


func _ready() -> void:
	var modo := "sem tela" if DisplayServer.get_name() == "headless" else RenderingServer.get_current_rendering_method()
	if modo != "forward_plus":
		print("SHADERS FALHOU: rode no Forward+ (aqui é %s)" % modo)
		get_tree().quit(1)
		return
	_rodar.call_deferred()


func _achar(pasta: String, lista: Array[String]) -> void:
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gdshader"):
			lista.append(pasta.path_join(f))
	for d in DirAccess.get_directories_at(pasta):
		_achar(pasta.path_join(d), lista)


func _rodar() -> void:
	var lista: Array[String] = []
	for p in PASTAS:
		_achar(p, lista)
	lista.append(MASCOTES)
	var so := OS.get_cmdline_user_args()
	if not so.is_empty():
		lista = lista.filter(func(s: String) -> bool: return Array(so).any(func(q: String) -> bool: return s.contains(q)))
	var ambiente := _montar_cena()
	var ruins := 0
	for s in lista:
		var escuta := Diagnostico.Escuta.new()
		OS.add_logger(escuta)
		var no := _usar(InimigoTripo.shader_amigo() if s == MASCOTES else load(s), ambiente)
		add_child(no)
		for i in 2:
			await RenderingServer.frame_post_draw
		OS.remove_logger(escuta)
		no.queue_free()
		var erros := escuta.erros.values().filter(func(e: Dictionary) -> bool: return e["tipo"] != 1)
		var avisos := (_resumo(erros).slice(0, 3) if not erros.is_empty() else []) + ([] if s == MASCOTES else _armadilhas(load(s).code))
		print("%s [shader] %s" % ["ok  " if avisos.is_empty() else "FALHA", s])
		if not avisos.is_empty():
			ruins += 1
			for linha in avisos:
				print("       ", linha)
	print("SHADERS %s: %d de %d passam" % ["OK" if ruins == 0 and not lista.is_empty() else "FALHOU", lista.size() - ruins, lista.size()])
	get_tree().quit(0 if ruins == 0 and not lista.is_empty() else 1)


## O que compila, mas sai errado na tela.
func _armadilhas(codigo: String) -> Array:
	var limpo := RegEx.create_from_string("//[^\n]*").sub(codigo, "", true)
	var l := []
	if limpo.contains("NODE_POSITION_WORLD") and (limpo.contains("INSTANCE_ID") or limpo.contains("INSTANCE_CUSTOM")):
		l.append("em partícula e em MultiMesh, NODE_POSITION_WORLD é o lugar de cada cópia, que anda: sorteie só pelo INSTANCE_ID")
	if limpo.replace("abs(PROJECTION_MATRIX[1][1])", "").contains("PROJECTION_MATRIX[1][1]"):
		l.append("PROJECTION_MATRIX[1][1] é negativo no Vulkan: use abs()")
	return l


## Só as linhas que dizem o que está errado: o compilador manda junto dezenas de avisos.
func _resumo(erros: Array) -> Array:
	var linhas := []
	for e in erros:
		linhas.append_array(Array(String(e["texto"]).split("\n")).filter(func(l: String) -> bool: return l.begins_with("ERROR: ")))
	return linhas if not linhas.is_empty() else erros.map(func(e: Dictionary) -> String: return String(e["texto"]).get_slice("\n", 0))


## Câmera, sol e lanterna com sombra: assim entram as variantes de luz e de sombra de cada shader.
func _montar_cena() -> Environment:
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 3)
	add_child(cam)
	for luz: Light3D in [DirectionalLight3D.new(), OmniLight3D.new()]:
		luz.shadow_enabled = true
		luz.position = Vector3(1, 1, 2)
		luz.rotation_degrees = Vector3(-30, 20, 0)
		add_child(luz)
	var mundo := WorldEnvironment.new()
	mundo.environment = Environment.new()
	add_child(mundo)
	return mundo.environment


## Um nó que desenha com o shader, conforme o tipo dele.
func _usar(shader: Shader, ambiente: Environment) -> Node:
	var m := ShaderMaterial.new()
	m.shader = shader
	match shader.get_mode():
		Shader.MODE_SPATIAL:
			var caixa := MeshInstance3D.new()
			caixa.mesh = BoxMesh.new()
			caixa.material_override = m
			return caixa
		Shader.MODE_CANVAS_ITEM:
			var quadro := ColorRect.new()
			quadro.size = Vector2(64, 64)
			quadro.material = m
			return quadro
		Shader.MODE_PARTICLES:
			var p := GPUParticles3D.new()
			p.process_material = m
			p.draw_pass_1 = QuadMesh.new()
			return p
		Shader.MODE_SKY:
			ambiente.sky = Sky.new()
			ambiente.sky.sky_material = m
			ambiente.background_mode = Environment.BG_SKY
	return Node.new()
