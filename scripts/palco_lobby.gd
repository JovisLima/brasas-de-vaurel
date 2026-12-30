## O palco 3D do lobby: um terraço de pedra com vista para a vila, um pedestal por jogador, as luzes e a câmera.
## Não sabe de rede nem de conta: recebe os cartões da sala (sala.gd) em `mostrar` e monta um boneco para cada um.
## O jogador deste computador fica sempre no meio; os convidados entram dos dois lados e a câmera se afasta.
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const Util = preload("res://scripts/util.gd")
const VilaArte = preload("res://scripts/vila_arte.gd")
const BonecoLobby = preload("res://scripts/boneco_lobby.gd")
const PosturaLobby = preload("res://scripts/postura_lobby.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")

const MAX_JOGADORES := 6
## Pedestais, na ordem em que enchem (o meu é o primeiro), e quanto cada um vira para o meio (rad).
const LUGARES := [Vector3(0, 0, 0), Vector3(1.48, 0, -1.05), Vector3(-1.48, 0, -1.05), Vector3(2.8, 0, -2.2), Vector3(-2.8, 0, -2.2), Vector3(4.05, 0, -3.4)]
const GIROS := [-0.12, -0.16, 0.12, -0.26, 0.22, -0.34]
const PEDESTAL := 0.16
## O mascote de cada lugar: no terraço, à frente dos pedestais e sem encostar em nenhum, virado para o meio (rad).
const MASCOTES := [Vector3(-1.3, 0, 0.3), Vector3(1.3, 0, 0.3), Vector3(-2.7, 0, -0.55), Vector3(2.7, 0, -0.55), Vector3(-3.95, 0, -1.7), Vector3(3.95, 0, -1.7)]
const MASCOTE_GIRO := 0.55
## Quem voa paira atrás das pessoas, cada um num vão.
const MASCOTES_NO_AR := [Vector3(-0.95, 1.38, -1.6), Vector3(0.74, 1.38, -1.35), Vector3(-2.14, 1.38, -2.4), Vector3(2.14, 1.38, -2.4), Vector3(-3.9, 1.38, -3.0), Vector3(3.42, 1.38, -3.6)]
## Raio do terraço.
const RAIO := 7.4
## Câmera do lobby por número de jogadores: [centro x, altura, distância, altura para onde olha]. Com a sala enchendo,
## o grupo escorrega para a esquerda (à direita ficam o cartão da partida e o JOGAR) e ela recua até os mascotes das
## pontas caberem na tela.
const CAMERA := {
	1: [0.0, 1.78, 6.2, 1.16],
	2: [0.3, 1.82, 7.0, 1.2],
	3: [0.0, 1.86, 7.8, 1.25],
	4: [0.85, 1.96, 9.3, 1.39],
	5: [0.75, 2.02, 10.3, 1.46],
	6: [1.35, 2.15, 12.1, 1.58],
}
const CAMPO := 28.0
## Quadros de perto (telas Classes e Personagem): [desvio x, altura, distância, altura para onde olha].
const PERTO := {
	"inteiro": [0.0, 1.5, 5.6, 1.12],
	"mascote": [-0.6, 1.5, 5.6, 1.12],
	"rosto": [0.0, 1.76, 2.3, 1.72],
	"orelha": [0.0, 1.76, 2.3, 1.72],
	"pescoco": [0.0, 1.66, 2.3, 1.58],
	"costas": [0.0, 1.6, 5.2, 1.16],
}
## Neles o personagem fica quieto, para se ver bem o que está sendo escolhido.
const DE_PERTO := ["rosto", "orelha", "pescoco"]
## Os quadros em que o personagem não fica de frente (rad).
const GIRO_PERTO := {"costas": PI - 0.35, "orelha": 0.85}
## O cenário de cada tipo de partida: pintura (assets/cinematica), névoa e luzes que combinam com ela.
## O sol do entardecer é bem quente de propósito: as texturas de pele (peles/calmas) contam com a luz quente do jogo,
## e com uma luz mais branca a pele clara vira porcelana.
const CENARIOS := {
	"entardecer": {"arte": "08_viajante_fundo", "nevoa": Color(0.83, 0.68, 0.66), "sol": Color(1.0, 0.75, 0.57), "forca": 0.97,
		"contra": Color(1.0, 0.52, 0.28), "contra_forca": 1.2, "ambiente": Color(0.68, 0.57, 0.61), "ambiente_forca": 0.55},
	"noite": {"arte": "07_silencio_fundo", "nevoa": Color(0.42, 0.5, 0.66), "sol": Color(0.72, 0.82, 1.0), "forca": 0.8,
		"contra": Color(0.55, 0.7, 1.0), "contra_forca": 1.2, "ambiente": Color(0.42, 0.48, 0.68), "ambiente_forca": 0.6},
	"rachadura": {"arte": "02_rachadura_fundo", "nevoa": Color(0.62, 0.4, 0.38), "sol": Color(1.0, 0.72, 0.55), "forca": 0.9,
		"contra": Color(1.0, 0.38, 0.2), "contra_forca": 1.3, "ambiente": Color(0.58, 0.46, 0.54), "ambiente_forca": 0.58},
}
const TROCA_S := 1.4
## A pintura: distância da câmera (m), quanto ela passa da altura da tela, para onde escorrega (frações da tela,
## + direita, + cima) e quanto acompanha a câmera.
const LONGE := 90.0
const SOBRA := 1.24
const PINTURA := Vector2(0.03, -0.1)
const PARALAXE := 0.012
const ASPECTO_ARTE := 1.7778
## Luz que vira branco puro na tela: pele clara e cabelo loiro ficam abaixo disso (ver lobby_tom.gdshaderinc).
const BRANCO := 1.7
const SOMBRA_DO_PE := Color(0.13, 0.12, 0.14)

var main
## peer_id -> boneco. O meu está sempre em `bonecos[eu]`.
var bonecos := {}
var eu := 1
var camera: Camera3D
var sol: DirectionalLight3D
var contra: DirectionalLight3D
var env: Environment
var fundo: ShaderMaterial
var cenario := ""
## Quadro da câmera: "" (o lobby inteiro) ou um dos de PERTO, com o personagem deslocado para o lado livre da tela.
var perto := ""
var desvio := 0.0
## De perto, o mascote tapa o que se quer ver: só aparece no lobby inteiro e no quadro dele.
var mascotes_a_vista := true
var _pedestais: Array = []
var _aneis: Array[MeshInstance3D] = []
var _lencois: Array[ShaderMaterial] = []
var _alvo_cam := Vector3(0, 1.75, 6.4)
var _alvo_olhar := Vector3(0, 1.08, 0)
var _olhar := Vector3(0, 1.08, 0)
var _troca: Tween
var _tela_fundo: MeshInstance3D
var _t := 0.0


func montar() -> void:
	camera = Camera3D.new()
	camera.fov = CAMPO
	camera.near = 0.1
	camera.far = LONGE + 20.0
	add_child(camera)
	if env != null:
		env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
		env.tonemap_white = BRANCO
	_montar_fundo()
	_montar_luzes()
	_montar_terraco()
	usar_cenario("entardecer", true)
	_mirar()
	camera.position = _alvo_cam
	_olhar = _alvo_olhar
	camera.look_at_from_position(_alvo_cam, _olhar)


# ---------------------------------------------------------------- cenário

func _montar_fundo() -> void:
	fundo = ShaderMaterial.new()
	fundo.shader = preload("res://scripts/lobby_fundo.gdshader")
	var ruido := _ruido()
	fundo.set_shader_parameter("ruido", ruido)
	# a pintura anda com a câmera: cobre a tela em qualquer formato e só escorrega um pouco (profundidade)
	_tela_fundo = MeshInstance3D.new()
	_tela_fundo.mesh = QuadMesh.new()
	_tela_fundo.material_override = fundo
	_tela_fundo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(_tela_fundo)
	# lençóis de névoa entre o terraço e a pintura: [z, altura, largura, alto, desencontro, velocidade]
	for d in [[-34.0, -4.2, 52.0, 9.0, 0.0, 0.006], [-20.0, -2.6, 36.0, 5.6, 0.37, 0.009], [-9.5, -1.15, 24.0, 2.9, 0.71, 0.014]]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/lobby_nevoa.gdshader")
		mat.set_shader_parameter("ruido", ruido)
		mat.set_shader_parameter("passo", d[4])
		mat.set_shader_parameter("veloc", d[5])
		_lencois.append(mat)
		var mi := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(d[2], d[3])
		mi.mesh = qm
		mi.material_override = mat
		mi.position = Vector3(0, d[1], d[0])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


func _ruido() -> ImageTexture:
	var fn := FastNoiseLite.new()
	fn.seed = 7
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	var img := fn.get_seamless_image(256, 256)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _montar_luzes() -> void:
	# de frente e da esquerda, quente: é a que desenha o rosto e faz a sombra no chão
	sol = DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, -34, 0)
	# no renderizador de compatibilidade, a luz com sombra é somada por cima da imagem pronta e a pele clara estoura
	sol.shadow_enabled = RenderingServer.get_current_rendering_method() != "gl_compatibility"
	sol.directional_shadow_max_distance = 24.0
	sol.shadow_bias = 0.04
	sol.shadow_normal_bias = 1.2
	add_child(sol)
	# por trás, da cor do céu: recorta a silhueta contra a pintura
	contra = DirectionalLight3D.new()
	contra.rotation_degrees = Vector3(-22, 158, 0)
	contra.light_specular = 0.3
	add_child(contra)


func _montar_terraco() -> void:
	# o mesmo calçamento da praça da vila, com um degrau de pedra mais escura na beira
	var meio := Vector3(0.6, 0, -0.6)
	Util.mesh(self, Util.cyl(RAIO + 0.5, RAIO + 0.7, 0.5, 72), Color(0.3, 0.27, 0.26), meio + Vector3(0, -0.36, 0))
	var chao := MeshInstance3D.new()
	chao.mesh = Util.cyl(RAIO, RAIO + 0.05, 0.3, 72)
	var pedra: ShaderMaterial = VilaArte.material_calcada(2, RAIO).duplicate()
	# mais escura e fria que na vila, para os personagens se destacarem
	pedra.set_shader_parameter("tingir_pedra", 0.8)
	pedra.set_shader_parameter("cor_pedra", Color(0.27, 0.265, 0.3))
	pedra.set_shader_parameter("quant_terra", 0.35)
	chao.material_override = pedra
	chao.position = meio + Vector3(0, -0.15, 0)
	add_child(chao)
	for i in LUGARES.size():
		var p := Node3D.new()
		p.position = LUGARES[i]
		add_child(p)
		Tripo.objeto(p, "kit_disco_pedra", Vector3(1.35, PEDESTAL, 1.35), float(i) * 0.9)
		# o mesmo anel de letras de sino dos portais e dos locais do mapa (destaque_chao.gdshader), deitado na pedra
		var anel := MeshInstance3D.new()
		anel.mesh = QuadMesh.new()
		(anel.mesh as QuadMesh).size = Vector2.ONE * 1.3
		anel.rotation.x = -PI / 2.0
		anel.position.y = PEDESTAL + 0.012
		var m := ShaderMaterial.new()
		m.shader = preload("res://scripts/destaque_chao.gdshader")
		m.set_shader_parameter("ruidos", Malhas._tex("vfx_ruidos"))
		anel.material_override = m
		anel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(anel)
		_aneis.append(anel)
		_pedestais.append(p)
	# o que emoldura: braseiros, estandartes e pedras na beira do terraço
	for lado in [-1.0, 1.0]:
		var b := Tripo.peca(self, "est_braseiro", 1.545, Vector3(lado * 3.9 + 0.5, 0, -4.4), lado)
		Fx.fogo(b, Vector3(0, 1.53, 0), 0.75, true, 7.0)
		_miudas(Fx.embers(b, Vector3(0, 1.7, 0), 0.25, 10))
		Tripo.peca(self, "pr_estandarte", 3.3, Vector3(lado * 5.6 + 0.6, -0.1, -5.6), -lado * 0.25)
		Tripo.peca(self, "nat_rocha_kit_monte", 2.6, Vector3(lado * 8.6 + 0.6, -0.6, -6.2), lado * 1.4)
	# longe da câmera: de perto, uma brasa vira uma bola desfocada na frente de tudo
	var voam := Fx.embers(self, Vector3(0, 0.4, -6.5), 4.5, 34)
	if voam != null:
		voam.lifetime = 5.0
		voam.preprocess = 5.0
		voam.gravity = Vector3(0.14, 0.2, 0)
		_miudas(voam)


## As brasas do jogo, menores: aqui a câmera chega perto delas.
func _miudas(p: CPUParticles3D) -> void:
	if p != null:
		p.scale_amount_min = 0.3
		p.scale_amount_max = 0.75


## Troca a pintura e as luzes (o tipo de partida mudou). Aos poucos, menos na primeira vez.
func usar_cenario(qual: String, ja := false) -> void:
	if qual == cenario or not CENARIOS.has(qual):
		return
	cenario = qual
	var c: Dictionary = CENARIOS[qual]
	var arte := load("res://assets/cinematica/%s.webp" % c["arte"]) as Texture2D
	if _troca != null and _troca.is_valid():
		_troca.kill()
		fundo.set_shader_parameter("arte", fundo.get_shader_parameter("outra"))
	if ja:
		fundo.set_shader_parameter("arte", arte)
		fundo.set_shader_parameter("troca", 0.0)
		_luzes(c, 1.0)
		return
	fundo.set_shader_parameter("outra", arte)
	fundo.set_shader_parameter("troca", 0.0)
	_troca = create_tween()
	_troca.tween_method(func(v: float):
		fundo.set_shader_parameter("troca", v)
		_luzes(c, v * 0.12), 0.0, 1.0, TROCA_S)
	_troca.tween_callback(func():
		fundo.set_shader_parameter("arte", arte)
		fundo.set_shader_parameter("troca", 0.0)
		_luzes(c, 1.0))


## Leva as luzes e a névoa uma fração `f` do caminho até o cenário `c`.
func _luzes(c: Dictionary, f: float) -> void:
	sol.light_color = sol.light_color.lerp(c["sol"], f)
	sol.light_energy = lerpf(sol.light_energy, c["forca"], f)
	contra.light_color = contra.light_color.lerp(c["contra"], f)
	contra.light_energy = lerpf(contra.light_energy, c["contra_forca"], f)
	if env != null:
		env.ambient_light_color = env.ambient_light_color.lerp(c["ambiente"], f)
		env.ambient_light_energy = lerpf(env.ambient_light_energy, c["ambiente_forca"], f)
	var nv: Color = c["nevoa"]
	fundo.set_shader_parameter("nevoa", Color(nv, 0.45))
	for m in _lencois:
		m.set_shader_parameter("cor", Color(nv, 0.75))


# ---------------------------------------------------------------- jogadores

## Põe no palco quem está na sala. `meu` é o id deste computador.
func mostrar(membros: Dictionary, meu: int) -> void:
	eu = meu
	var ordem := _ordem(membros)
	for id in bonecos.keys():
		if not membros.has(id):
			var saindo: Node3D = bonecos[id]
			bonecos.erase(id)
			Festa.levado(self, saindo.global_position, 0.7)
			saindo.queue_free()
	for i in ordem.size():
		var id: int = ordem[i]
		var novo := not bonecos.has(id)
		if novo:
			var b := BonecoLobby.new()
			b.main = main
			add_child(b)
			Util.buraco(b, 0.46, SOMBRA_DO_PE, Vector3(0, 0.008, 0))
			bonecos[id] = b
		var bn = bonecos[id]
		bn.lugar = i
		bn.position = LUGARES[i] + Vector3(0, PEDESTAL, 0)
		bn.rotation.y = GIROS[i]
		var cor: Color = Game.OFICIOS.get(String(membros[id]["oficio"]), {"cor": Color.WHITE})["cor"]
		if bn.vestir(id, membros[id]):
			_chegou(bn, cor, novo)
		_acende_anel(i, _cor_do_anel(bn, cor, ordem.size()))
	_posar(ordem)
	for i in _pedestais.size():
		_pedestais[i].visible = i < ordem.size() + vagas_a_vista(ordem.size())
		if i >= ordem.size():
			_acende_anel(i, Color(0.42, 0.38, 0.36), 0.45)
	_ver_so_o_meu()
	_mirar()


## Cada um espera do jeito da classe dele, sem repetir o de outro, e quem está nas pontas se vira para o meio.
func _posar(ordem: Array) -> void:
	var em_uso := []
	for id in ordem:
		var b = bonecos[id]
		var qual := PosturaLobby.livre_para(b.oficio, em_uso)
		em_uso.append(qual)
		b.posar(qual, LUGARES[b.lugar].x < 0.0, perto in DE_PERTO)


func _acende_anel(i: int, cor: Color, nivel: float = 1.0) -> void:
	(_aneis[i].material_override as ShaderMaterial).set_shader_parameter("cor", cor)
	_aneis[i].set_instance_shader_parameter("nivel", nivel)


## Sozinho, a cor da classe. Com gente na sala, o anel diz quem já está pronto.
func _cor_do_anel(b: Node3D, cor: Color, quantos: int) -> Color:
	if quantos == 1:
		return cor
	if b.pronto_lobby:
		return Color(0.4, 0.95, 0.45)
	return Color(1.0, 0.7, 0.3) if b.peer_id == 1 else Color(0.8, 0.7, 0.64)


## Eu primeiro, o anfitrião em seguida e os outros pela ordem em que chegaram.
func _ordem(membros: Dictionary) -> Array:
	var r: Array = []
	for id in membros:
		if id != eu and id != 1:
			r.append(id)
	if eu != 1 and membros.has(1):
		r.push_front(1)
	r.push_front(eu)
	return r.slice(0, MAX_JOGADORES)


## Pedestais vazios à vista (com o "+" de convidar): dois, enquanto couber.
static func vagas_a_vista(n: int) -> int:
	return mini(2, MAX_JOGADORES - n)


## Onde ficam os "+": o meio do pedestal vazio, na altura do peito (e acima da cabeça de um mascote que esteja na frente).
func vagas() -> Array:
	var r: Array = []
	var n := bonecos.size()
	for i in range(n, n + vagas_a_vista(n)):
		r.append(LUGARES[i] + Vector3(0, PEDESTAL + 1.25, 0))
	return r


func lugar_do_mascote(b: Node3D, voa: bool) -> Vector3:
	return MASCOTES_NO_AR[b.lugar] if voa else MASCOTES[b.lugar]


func _chegou(b: Node3D, cor: Color, novo: bool) -> void:
	Festa.entra(b, cor, novo)
	if DisplayServer.get_name() == "headless":
		return
	b.scale = Vector3.ONE * (0.86 if novo else 0.95)
	b.create_tween().tween_property(b, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func acenar(id: int, qual: int) -> void:
	if bonecos.has(id):
		bonecos[id].acenar(qual)


# ---------------------------------------------------------------- câmera

## De perto no meu personagem (um dos quadros de PERTO) ou, com "", no lobby inteiro. `lado` empurra o
## personagem na tela: a fração da largura em que ele deve ficar, contada do meio.
func focar(qual: String, lado: float = 0.0) -> void:
	perto = qual
	desvio = lado
	mascotes_a_vista = qual in ["", "mascote"]
	if bonecos.has(eu):
		bonecos[eu].giro = GIRO_PERTO.get(qual, 0.0)
		bonecos[eu].posar(bonecos[eu].jeito, bonecos[eu].espelha, qual in DE_PERTO)
	_ver_so_o_meu()
	_mirar()


## De perto só aparece o meu personagem; os pedestais vazios também somem.
func _ver_so_o_meu() -> void:
	for id in bonecos:
		bonecos[id].visible = perto == "" or id == eu
	for i in _pedestais.size():
		if perto != "" and i > 0:
			_pedestais[i].visible = false
		elif perto == "":
			_pedestais[i].visible = i < bonecos.size() + vagas_a_vista(bonecos.size())


func girar(rad: float) -> void:
	if bonecos.has(eu):
		bonecos[eu].giro += rad


func _mirar() -> void:
	var c: Array = CAMERA[clampi(bonecos.size(), 1, MAX_JOGADORES)] if perto == "" else PERTO[perto]
	var x := float(c[0])
	if perto != "":
		# largura do que a câmera vê na distância do personagem
		var tela := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1600, 900)
		x -= desvio * 2.0 * float(c[2]) * tan(deg_to_rad(CAMPO) * 0.5) * tela.x / maxf(tela.y, 1.0)
	_alvo_cam = Vector3(x, float(c[1]), float(c[2]))
	_alvo_olhar = Vector3(x, float(c[3]), 0.0)


## Ponto do palco na tela (px da interface), ou Vector2.INF se estiver atrás da câmera.
func na_tela(ponto: Vector3) -> Vector2:
	if camera == null or camera.is_position_behind(ponto):
		return Vector2.INF
	return camera.unproject_position(ponto)


## Quem está embaixo do ponto da tela (id na sala), ou 0.
func quem(pos: Vector2) -> int:
	for id in bonecos:
		var cabeca := na_tela(bonecos[id].topo())
		var pes := na_tela(bonecos[id].global_position)
		if not bonecos[id].visible or cabeca == Vector2.INF or pes == Vector2.INF:
			continue
		var alto := pes.y - cabeca.y
		if Rect2(pes.x - alto * 0.22, cabeca.y, alto * 0.44, alto).has_point(pos):
			return id
	return 0


func _process(delta: float) -> void:
	if camera == null:
		return
	_t += delta
	# a câmera respira e acompanha um pouco o mouse: a pintura fica para trás e dá a profundidade
	var mouse := Vector2.ZERO
	if DisplayServer.get_name() != "headless":
		var r := get_viewport().get_visible_rect().size
		mouse = ((get_viewport().get_mouse_position() / r) - Vector2(0.5, 0.5)).clampf(-0.5, 0.5)
	var solta := 1.0 if perto == "" else 0.35
	var balanco := Vector3(sin(_t * 0.21) * 0.1 + mouse.x * 0.42, sin(_t * 0.17) * 0.04 - mouse.y * 0.16, 0) * solta
	var f := 1.0 - exp(-delta * 4.2)
	camera.position = camera.position.lerp(_alvo_cam + balanco, f)
	_olhar = _olhar.lerp(_alvo_olhar + balanco * 0.25, f)
	camera.look_at(_olhar)
	_cobrir_a_tela()


## Mantém a pintura do tamanho da tela e um pouco atrasada em relação à câmera.
func _cobrir_a_tela() -> void:
	var tela := get_viewport().get_visible_rect().size
	var alto := 2.0 * LONGE * tan(deg_to_rad(CAMPO) * 0.5)
	var aspecto := tela.x / maxf(tela.y, 1.0)
	# em telas mais largas que a pintura ela cresce até cobrir os lados
	var h := alto * maxf(SOBRA, aspecto / ASPECTO_ARTE * 1.08)
	(_tela_fundo.mesh as QuadMesh).size = Vector2(h * ASPECTO_ARTE, h)
	var folga := Vector2(h * ASPECTO_ARTE - alto * aspecto, h - alto) * 0.5
	var foge := Vector2(-camera.position.x, _alvo_olhar.y - camera.position.y) * PARALAXE
	var d := Vector2(alto * aspecto * (PINTURA.x + foge.x), alto * (PINTURA.y + foge.y))
	_tela_fundo.position = Vector3(clampf(d.x, -folga.x, folga.x), clampf(d.y, -folga.y, folga.y), -LONGE)
