## Prévia 3D num quadro da interface: um mundo só dela, com luz de estúdio, girando devagar.
## Mostra o personagem vestido com o item (e a arma sozinha ao lado) ou o busto de um NPC.
extends SubViewportContainer

const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Util = preload("res://scripts/util.gd")
const NpcScript = preload("res://scripts/npc.gd")
const Tripo = preload("res://scripts/tripo.gd")
const CorpoScript = preload("res://scripts/corpo.gd")
const EnfumadoVisual = preload("res://scripts/enfumado_visual.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Escudo = preload("res://scripts/escudo.gd")

## Velocidade do giro (rad/s). 0 = parado.
var giro := 0.45
## Afasta a câmera da vista "personagem + arma" (m), para quadros mais altos que largos.
var recuo := 0.0
var vp: SubViewport
var camera: Camera3D
var palco: Node3D
var pivo: Node3D
var pivo_item: Node3D
var _chave := ""
var _busto := 0  # quadros em que ainda acerta a câmera do busto


var ambiente: Environment
var sol: DirectionalLight3D
var _silhueta: ShaderMaterial


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	vp = SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(vp)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	ambiente = e
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.68, 0.62)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	vp.add_child(env)
	# luz principal quente e um contorno frio por trás
	sol = DirectionalLight3D.new()
	sol.light_color = Color(1.0, 0.86, 0.7)
	sol.light_energy = 1.3
	sol.rotation_degrees = Vector3(-35, 35, 0)
	vp.add_child(sol)
	var contra := DirectionalLight3D.new()
	contra.light_color = Color(0.6, 0.75, 1.0)
	contra.light_energy = 0.8
	contra.rotation_degrees = Vector3(-20, 200, 0)
	vp.add_child(contra)
	camera = Camera3D.new()
	camera.fov = 30.0
	vp.add_child(camera)
	palco = Node3D.new()
	vp.add_child(palco)


## Arrastar com o mouse (ou os botões ⟲ ⟳ da ficha) gira o modelo; o giro sozinho para por um tempo.
var _parado := 0.0
var _arrastando := false


func girar(rad: float) -> void:
	if pivo != null:
		pivo.rotation.y += rad
	_parado = 4.0


func permitir_arrastar() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_arrastando = ev.pressed
		accept_event()
	elif ev is InputEventMouseMotion and _arrastando:
		girar(ev.relative.x * 0.012)
		accept_event()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _busto > 0 and pivo != null:
		_busto -= 1
		_enquadrar_busto()
	_parado -= delta
	if pivo != null and _parado <= 0.0:
		pivo.rotation.y += giro * delta
	if pivo_item != null:
		pivo_item.rotation.y -= giro * 1.3 * delta


func limpar() -> void:
	material = null
	_luz_de_criatura(false)
	_busto = 0
	_chave = ""
	pivo = null
	pivo_item = null
	for c in palco.get_children():
		palco.remove_child(c)
		c.queue_free()


## Personagem com o equipamento de `v` (Dictionary vindo da ficha do item):
## arma, armadura, pele, tinta (Color), pintura, capa e "item" ("arma" mostra a arma grande ao lado).
## `de_costas`: começa virado, para mostrar capas.
func mostrar_personagem(v: Dictionary, de_costas: bool = false) -> void:
	var chave := str(v)
	if chave == _chave:
		return
	limpar()
	_chave = chave
	pivo = Node3D.new()
	palco.add_child(pivo)
	# o mesmo modelo do jogo: o personagem do Tripo do ofício (ofc_<ofício>), como ele está agora;
	# sem o arquivo, o boneco da Kenney com a pele escolhida
	var oficio := String(v.get("oficio", ""))
	var arq := "ofc_" + (String(Game.OFICIOS[oficio].get("modelo", oficio)) if Game.OFICIOS.has(oficio) else oficio)
	var corpo: Node3D
	# personagem criado (corpo, pele e cabelo da tela de criação), como no jogo
	var criado: Dictionary = VisualJogador.de_codigo(String(v.get("personagem", ""))) if String(v.get("personagem", "")) != "" else {}
	var de_tripo := VisualJogador.disponivel(criado) or (oficio != "" and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + arq + ".glb"))
	if VisualJogador.disponivel(criado):
		# sem lenço, como no jogo
		corpo = VisualJogador.montar(pivo, criado, 1.85)
	elif oficio != "" and ResourceLoader.exists(Tripo.RAIZ + "tripo/" + arq + ".glb"):
		corpo = Tripo.personagem(pivo, arq, 1.85)
		var mt := Modelos.malha(corpo)
		if mt != null and mt.material_override is StandardMaterial3D:
			var tinta: Color = v.get("tinta", Color.WHITE)
			(mt.material_override as StandardMaterial3D).albedo_color = Color.WHITE.lerp(tinta, 0.35) if tinta != Color.WHITE else Color.WHITE
		# lenço no pescoço com a cor do ofício, como no jogo
		if Game.OFICIOS.has(oficio) and String(v.get("armadura", "nenhuma")) in ["nenhuma", "couraca_pedra"]:
			Util.mesh(Equipamento.anexo(corpo, "UpperChest"), Util.cyl(0.2, 0.25, 0.09, 10), Game.OFICIOS[oficio]["cor"], Vector3(0, 0.15, 0.02))
	else:
		corpo = Modelos.personagem(pivo, "character-medium", "adventurer", 1.85, v.get("tinta", Color.WHITE))
		var mi := Modelos.malha(corpo)
		if mi != null and mi.material_override is StandardMaterial3D:
			(mi.material_override as StandardMaterial3D).albedo_texture = Modelos._pele(String(v.get("pele", "adventurer")))
	var arma_id := String(v.get("arma", ""))
	if Game.WEAPONS.has(arma_id):
		var mao := Equipamento.punho(corpo)
		Equipamento.arma(mao, arma_id)
		Equipamento.pintar(mao, String(v.get("pintura", "")))
	var armadura := String(v.get("armadura", "nenhuma"))
	if Game.ARMORS.has(armadura):
		Equipamento.armadura(corpo, armadura)
	Equipamento.capa(corpo, String(v.get("capa", "")))
	if de_tripo:
		var pose = _de_pe(corpo, arma_id)
		Escudo.vestir(corpo, pose, oficio, arma_id, String(v.get("pintura", "")))
	# a lança em pé passa da cabeça: a câmera recua e sobe um pouco para ela caber no quadro
	var alta := 1.0 if CorpoScript.TIPO_ARMA.get(arma_id, "") == "lanca" else 0.0
	var com_arma := String(v.get("item", "")) == "arma" and Game.WEAPONS.has(arma_id)
	if com_arma:
		# personagem à esquerda, a arma grande girando à direita
		pivo.position = Vector3(-0.42, 0, 0)
		pivo_item = Node3D.new()
		pivo_item.position = Vector3(0.5, 1.0, 0.3)
		palco.add_child(pivo_item)
		var suporte := Node3D.new()
		suporte.rotation.z = -0.35
		pivo_item.add_child(suporte)
		var arma := Node3D.new()
		suporte.add_child(arma)
		Equipamento.arma(arma, arma_id)
		Equipamento.pintar(arma, String(v.get("pintura", "")))
		_centrar(arma, 1.25)
		camera.position = Vector3(0.05, 1.2, 4.4 + maxf(recuo, 0.6 * alta))
		camera.look_at(Vector3(0.05, 0.98 + 0.12 * alta, 0))
	else:
		camera.position = Vector3(0, 1.25, 3.7 + alta)
		camera.look_at(Vector3(0, 1.0 + 0.14 * alta, 0))
	# o personagem do Tripo vem de costas para a câmera do palco: meia volta para começar de frente
	pivo.rotation.y = 0.5 + (PI if de_tripo else 0.0) + (PI if de_costas else 0.0)


## A pose parada do jogo (corpo.gd): de pé, ereto e olhando para a frente. Só com o clipe "idle" da Kenney
## ele ficava de joelhos dobrados e cabeça baixa.
func _de_pe(corpo: Node3D, arma_id: String):
	var antes: bool = CorpoScript.golpes_novos
	CorpoScript.golpes_novos = false  # sem a camada de golpes nem o pé no chão, que precisam do mapa
	var c = CorpoScript.montar(corpo, pivo, Equipamento.punho(corpo))
	CorpoScript.golpes_novos = antes
	if c != null and Game.WEAPONS.has(arma_id):
		c.set_arma(arma_id)
	return c


## Criatura do bestiário no palco; `sombra`: só a silhueta (ainda não derrotada).
func mostrar_criatura(kind: String, sombra: bool) -> void:
	var chave := "bicho:%s:%s" % [kind, sombra]
	if chave == _chave:
		return
	limpar()
	_chave = chave
	pivo = Node3D.new()
	palco.add_child(pivo)
	var no := Node3D.new()
	pivo.add_child(no)
	if InimigoTripo.tem(kind):
		InimigoTripo.criar(no, kind, 1.0, 0.3)
	else:
		EnfumadoVisual.criar(no, 1.8)
	if sombra:
		# o fundo do quadro é transparente: uma cor só no que tem alfa deixa a silhueta
		if _silhueta == null:
			var sh := Shader.new()
			sh.code = "shader_type canvas_item;\nvoid fragment() { float a = texture(TEXTURE, UV).a; COLOR = vec4(mix(vec3(0.2, 0.15, 0.2), vec3(0.36, 0.25, 0.25), UV.y), a); }"
			_silhueta = ShaderMaterial.new()
			_silhueta.shader = sh
		material = _silhueta
	_luz_de_criatura(true)
	for p in no.find_children("*", "CPUParticles3D", true, false):
		p.queue_free()
	_enquadrar(no)
	# as criaturas do jogo olham para -Z: três quartos para a câmera
	pivo.position = Vector3(0, 1.0, 0)
	pivo.rotation.y = PI - 0.75
	camera.position = Vector3(0, 1.75, 4.4)
	camera.look_at(Vector3(0, 1.0, 0))


## A luz quente dos personagens deixava as criaturas claras e rosadas.
func _luz_de_criatura(sim: bool) -> void:
	sol.light_color = Color(1.0, 0.95, 0.87) if sim else Color(1.0, 0.86, 0.7)
	sol.light_energy = 0.85 if sim else 1.3
	ambiente.ambient_light_color = Color(0.7, 0.7, 0.74) if sim else Color(0.75, 0.68, 0.62)
	ambiente.ambient_light_energy = 0.45 if sim else 0.7


## Criatura inteira no quadro pela altura do jogo e pelas proporções da malha (a caixa das malhas com
## esqueleto vem folgada demais).
func _enquadrar(no: Node3D) -> void:
	var alto: float = no.get_child(0).altura
	var maior := Vector3.ZERO
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var t: Vector3 = (mi as MeshInstance3D).mesh.get_aabb().size
		if t.length() > maior.length():
			maior = t
	var largo := alto * maxf(maior.x, maior.z) / maxf(maior.y, 0.01)
	var s := minf(1.9 / alto, 1.7 / maxf(largo, 0.01))
	no.scale = Vector3.ONE * s
	no.position.y = -alto * s * 0.5


## Põe o centro da malha de `n` no pivô e ajusta a escala para a maior medida virar `alvo` metros.
func _centrar(n: Node3D, alvo: float) -> void:
	var caixa := _caixa(n, Transform3D.IDENTITY)
	if caixa.size == Vector3.ZERO:
		return
	var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
	var s := alvo / maxf(maior, 0.01)
	n.scale = Vector3.ONE * s
	n.position = -caixa.get_center() * s


func _caixa(n: Node, t: Transform3D) -> AABB:
	var total := AABB()
	var primeiro := true
	var tn := t
	if n is Node3D:
		tn = t * (n as Node3D).transform
	if n is VisualInstance3D and not (n is GPUParticles3D or n is CPUParticles3D or n is Light3D):
		var a := tn * (n as VisualInstance3D).get_aabb()
		total = a
		primeiro = false
	for c in n.get_children():
		var b := _caixa(c, tn)
		if b.size == Vector3.ZERO:
			continue
		if primeiro:
			total = b
			primeiro = false
		else:
			total = total.merge(b)
	return total


## Busto de um NPC da vila (o mesmo modelo do jogo, num palco só dele).
func mostrar_npc(kind: String) -> void:
	var chave := "npc:" + kind
	if chave == _chave:
		return
	limpar()
	_chave = chave
	giro = 0.0
	pivo = Node3D.new()
	palco.add_child(pivo)
	if kind == "vigias":
		# o mesmo modelo que os vigias usam na vila (veterano, nível 2)
		Tripo.personagem(pivo, "npc_vigia_veterano", 1.8)
	else:
		var npc := StaticBody3D.new()
		npc.set_script(NpcScript)
		npc.kind = kind
		pivo.add_child(npc)
		# fora dos grupos do jogo (senão a vila acharia um NPC a mais) e sem as placas com o nome
		for n in [npc] + npc.find_children("*", "", true, false):
			for g in n.get_groups():
				if not String(g).begins_with("_"):
					n.remove_from_group(g)
		# as placas com o nome não entram no retrato
		for c in npc.find_children("*", "Label3D", true, false):
			c.queue_free()
		# só a pessoa: banca, curtume e outros objetos atrás dela ficariam entre a câmera e o rosto
		# (na Nena o varal de couro tampava tudo de laranja)
		# (Tobias e a Voz do Poço são dois modelos: pernas + corpo, poço + criança de névoa)
		if kind != "tobias" and kind != "voz" and "visual" in npc and npc.visual != null:
			var kids: Array = npc.visual.get_children()
			for i in range(1, kids.size()):
				if kids[i] is Node3D:
					kids[i].visible = false
	# os NPCs olham para -Z no próprio nó: meia-volta para ficarem de frente para a câmera
	pivo.rotation.y = PI - 0.35
	_enquadrar_busto()
	_busto = 3  # as pernas de pau do Tobias só erguem o corpo no quadro seguinte


func _enquadrar_busto() -> void:
	camera.fov = 32.0
	var alvo := Vector3(0, 1.55, 0)
	var dist := 1.9
	# busto pela medida do próprio corpo (quadril à cabeça): serve para criança, chapéu alto e pernas de pau
	for sk: Skeleton3D in pivo.find_children("*", "Skeleton3D", true, false):
		var cabeca := Vector3.INF
		var quadril := Vector3.INF
		for i in sk.get_bone_count():
			var p := sk.global_transform * sk.get_bone_global_rest(i).origin
			if sk.get_bone_name(i).ends_with("Head"):
				cabeca = p
			elif sk.get_bone_name(i).ends_with("Hips"):
				quadril = p
		if cabeca != Vector3.INF and quadril != Vector3.INF:
			var tronco := cabeca.y - quadril.y
			alvo = cabeca + Vector3(0, tronco * 0.2, 0)
			dist = tronco * 4.6
			break
	camera.position = alvo + Vector3(0, dist * 0.06, dist)
	camera.look_at(alvo)
