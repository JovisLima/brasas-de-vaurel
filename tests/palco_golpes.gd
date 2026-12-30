## Palco dos golpes do jogador: o corpo de verdade faz cada golpe ou habilidade com o efeito dele, sem o mapa, e o teste
## fotografa os instantes que importam. É o jeito rápido de conferir animação + efeito juntos.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 640x480 \
##     res://tests/palco_golpes.tscn -- <pasta> [dia|noite] [cam=jogo|jogo_costas|lado|frente|tras|perto|cima|corpo|corpo_tras|corpo_esq|corpo_dir] [zoom=0.56] \
##     [chao=vila|areia|neve|...] [qualidade=alta] [segura=0.9] [depois=0.0,0.08,...] <arma>:<golpe>[,<golpe>...] ...
## `golpe` é um nome de combos.gd ou de movimentos_hab.gd; "combo", "pesado", "carregado", "todos", "habilidades" (as da
## arma) e "classes" valem no lugar dele, e "=tipo/raio/duração" solta só um efeito de HabArma.visual, sem gesto.
## `segura` prende o ataque pesado por tantos segundos antes de soltar (a luz do carregado); `depois` negativo pega o preparo.
## classe=bardo veste a harpa (a arma dele, harpa_bardo, já vem com ela na mão); cinto=<arma> e capa=<id> enchem as costas; pintura=<id> e conjunto=<id> põem os visuais (visuais.gd); anda=<m/s> faz o golpe andando;
## guarda=muralha prende o Baluarte atrás do escudo.
## bordas=1 confere em cada foto se algum efeito de chão sai cortado em linha reta (bordas_vfx.gd).
## filme=1 grava todos os quadros. Junta as fotos numa folha: python3 tools/folha_fotos.py <pasta>
extends Node3D

const Elementos = preload("res://scripts/elementos.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combos = preload("res://scripts/combos.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const Harpa = preload("res://scripts/camada_harpa.gd")
const Escudo = preload("res://scripts/escudo.gd")
const TiroCena = preload("res://scripts/tiro.gd")
const Util = preload("res://scripts/util.gd")

## O efeito que o jogo solta no acerto de cada habilidade: [tipo, raio, duração, extra...] (hab_arma.gd e player.gd).
## "frente", "alvo", "longe" e "alvos" viram a direção, o primeiro inimigo, o último e a lista deles.
const EFEITOS := {
	"corte_do_sino": ["corte", 8.0, 0.0, "frente"], "sino_rachado": ["explosao", 6.0, 0.0],
	"casco_partilhado": ["escudo", 7.0, 1.2], "muralha_carapaca": ["muralha", 8.0, 3.0],
	"afundar": ["afundar", 4.5, 0.0], "mare_de_lodo": ["mare_lodo", 8.0, 2.0],
	"fio_curador": ["fio_curador", 8.0, 0.0], "tear_da_vida": ["tear", 9.0, 0.0],
	"toque_de_coragem": ["coragem", 9.0, 0.0], "dobre_do_arauto": ["dobre", 10.0, 3.0],
	"chuva_morna": ["chuva", 9.0, 1.2], "nascente": ["fonte", 7.0, 10.0],
	"onda_de_choque": ["onda_choque", 4.5, 2.0], "pele_de_bigorna": ["pele_bigorna", 1.8, 6.0],
	"funda": ["funda", 1.0, 0.15, "alvo"], "chuva_de_pedras": ["chuva_pedras", 1.0, 0.19, "alvos", "frente"],
	"circulo_de_sal": ["circulo_sal", 4.0, 6.0], "socorro_da_mare": ["socorro", 9.0, 0.0],
	"passo_de_nevoa": ["nevoa", 1.0, 3.0], "badalada": ["badalada_classe", 9.0, 8.0],
	"dobre_protetor": ["reparo", 10.0, 0.0, "alvos"], "armar": ["armar", 1.0, 0.0], "erguer_torre": ["torre", 2.0, 0.0],
	"acorde_c": ["acorde_c", 1.0, 0.2, "frente", "longe", true], "acorde_d": ["acorde_d", 7.0, 0.0, "frente"], "acorde_e": ["acorde_e", 6.5, 0.0, "frente"],
	"cancao": ["cancao", 9.0, 10.0], "refrao": ["refrao", 9.0, 6.0], "laco": ["laco", 1.0, 0.0], "rede": ["rede", 7.0, 2.0],
	"investida_escudo": ["investida", 5.5, 0.37, "frente"], "muralha_viva": ["muralha_viva", 6.0, 3.0],
	"arrastao": ["arrastao", 10.0, 0.87, "frente", 0.42], "mare_funda": ["mare_funda", 8.0, 2.5],
	"passo_do_eco": ["passo_eco", 7.0, 0.25, "frente"], "coro_de_trovoes": ["coro_trovoes", 7.0, 1.32, 6],
	"flecha_da_sentinela": ["flecha_sentinela", 16.0, 0.62, "frente"], "chuva_de_vigilia": ["chuva_vigilia", 6.0, 3.0],
}
## Estes saem na frente do jogador, a tantos metros.
const ADIANTE := {"armar": 1.8, "torre": 2.6, "laco": 1.8}
## As passivas que caem em cima do inimigo.
const NO_ALVO := ["alvo", "chama", "chama_profana", "tonto", "gelo", "sal", "critico", "impacto", "estilhacos", "respingo", "escudada", "transborda", "ceifa", "vigilia", "eco", "primeira_flecha", "fornalha", "estacas", "ricochete"]

## Chão claro, onde efeito escuro ou transparente se perde: a areia da praia e a neve da Geleira.
const LISOS := {"areia": Color(0.91, 0.8, 0.58), "neve": Color(0.86, 0.9, 0.95)}

## Efeitos que correm para longe: o quadro do jogo anda junto (m).
const LONGE := {"flecha_da_sentinela": 5.0, "chuva_de_vigilia": 3.0}
## Segundos a partir do acerto.
var instantes := [-0.12, -0.02, 0.03, 0.09, 0.2, 0.45, 0.9]
var zoom := 0.56


class Palco extends Node3D:
	var state := "playing"
	var player: Node3D
	var colossus = null
	var coleta = null
	var fauna_viva = null
	var camera: Camera3D
	var relevo = null  # com altura(): é por estes dois que as lascas acham o chão (Efeitos._terreno)

	var cor := Color(0.42, 0.4, 0.34)

	func altura(_p) -> float:
		return 0.0

	func cor_do_chao(_p) -> Color:
		return cor

	func jogador_por_peer(_id: int) -> Node3D:
		return player


## O que os efeitos precisam saber do jogador (player.gd de verdade tem o mesmo).
class Dono extends CharacterBody3D:
	var main: Node3D
	var corpo
	var modelo: Node3D
	var visual: Node3D
	var weapon: Node3D
	var weapon_id := "martelo_pedra"
	var class_id := ""
	var facing := Vector3(0, 0, -1)
	var remoto := false
	var dead := false
	var peer_id := 1

	func inimigos() -> Array:
		return get_tree().get_nodes_in_group("enemies")

	func elemento_da_mao() -> String:
		return Elementos.da_arma(weapon_id)

	func _sentir_golpe(_forte: bool) -> void:
		pass

	func evento_do_golpe(nome: String, ev: Array) -> void:
		VfxGolpes.evento(self, nome, ev)


class Alvo extends Node3D:
	var hit_radius := 0.5
	var dead := false
	var is_colossus := false


var pasta := "/tmp/palco"
var noite := false
var camera_de := "jogo"
var chao_tex := "vila"
var filme := false
var qualidade := "alta"
var sexo := "m"
var classe := ""  # "bardo" veste a harpa
var cinto := ""
var capa := ""
var pintura := ""
var conjunto := ""
var guarda := ""  # guarda do escudo (corpo.guarda)
var anda := 0.0  # m/s: o jogador anda para a frente enquanto faz o golpe
var com_alvo := true
var segura := 0.0
var palco: Palco
var p: Dono
var alvo: Alvo
var cam := Camera3D.new()
var bordas = null
var _q := 0
var _ligado := true
var _adiante := 0.0


func _ready() -> void:
	var pedidos: Array = []
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		var a := String(args[i])
		if i == 0:
			pasta = a
		elif a in ["dia", "noite"]:
			noite = a == "noite"
		elif a.begins_with("cam="):
			camera_de = a.substr(4)
		elif a.begins_with("zoom="):
			zoom = float(a.substr(5))
		elif a.begins_with("chao="):
			chao_tex = a.substr(5)
		elif a.begins_with("qualidade="):
			qualidade = a.substr(10)
		elif a.begins_with("sexo="):
			sexo = a.substr(5)
		elif a.begins_with("classe="):
			classe = a.substr(7)
		elif a.begins_with("cinto="):
			cinto = a.substr(6)
		elif a.begins_with("capa="):
			capa = a.substr(5)
		elif a.begins_with("pintura="):
			pintura = a.substr(8)
		elif a.begins_with("conjunto="):
			conjunto = a.substr(9)
		elif a.begins_with("anda="):
			anda = float(a.substr(5))
		elif a.begins_with("guarda="):
			guarda = a.substr(7)
		elif a.begins_with("alvo="):
			com_alvo = a.substr(5) == "1"
		elif a.begins_with("segura="):
			segura = float(a.substr(7))
		elif a.begins_with("filme="):
			filme = a.substr(6) == "1"
		elif a == "bordas=1":
			bordas = load("res://tests/bordas_vfx.gd").new()
		elif a.begins_with("depois="):
			instantes = Array(a.substr(7).split(",")).map(func(x): return float(x))
		else:
			pedidos.append(a)
	DirAccess.make_dir_recursive_absolute(pasta)
	Game.settings["tremor"] = false
	Game.settings["qualidade"] = qualidade
	_ambiente()
	palco = Palco.new()
	palco.cor = LISOS.get(chao_tex, palco.cor)
	add_child(palco)
	palco.camera = cam
	Fx.world = palco
	add_child(cam)
	cam.fov = 50.0
	cam.make_current()
	if bordas != null:
		bordas.pasta = pasta
		add_child(bordas)
	_rodar.call_deferred(pedidos)


## A mesma luz do jogo (main._build_environment e _update_lighting): noite de lua ou meio-dia.
func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.14, 0.24) if noite else Color(0.64, 0.7, 0.76)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.66, 0.72, 0.95) if noite else Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.24 if noite else 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.92 if noite else 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.82 if noite else 0.97
	env.adjustment_contrast = 1.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.9
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-46.0, 62.0, 0.0) if noite else Vector3(-52.0, -100.0, 0.0)
	luz.light_color = Color(0.6, 0.7, 1.0) if noite else Color(1.0, 0.93, 0.82)
	luz.light_energy = 0.62 if noite else 1.0
	luz.shadow_enabled = true
	luz.directional_shadow_max_distance = 30.0
	add_child(luz)
	var chao := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(120, 120)
	chao.mesh = plano
	# a grama do mapa sai mais fosca que a textura (shader fosco do terreno): aqui, um resumo dele
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode specular_disabled;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap;
uniform vec3 liso : source_color = vec3(0.0);
varying vec2 v_xz;
void vertex() { v_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; }
void fragment() {
	vec3 c = texture(tex, v_xz * 0.111).rgb;
	c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.6);
	ALBEDO = liso.r > 0.0 ? liso * (0.5 + 0.6 * c.g) : mix(vec3(0.2, 0.225, 0.1), c * 0.8, 0.4);
	ROUGHNESS = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", load("res://assets/texturas/chao/%s.jpg" % ("salinas" if chao_tex in LISOS else chao_tex)))
	if chao_tex in LISOS:
		m.set_shader_parameter("liso", LISOS[chao_tex])
	chao.material_override = m
	add_child(chao)


func _process(delta: float) -> void:
	if anda > 0.0 and is_instance_valid(p):
		p.global_position += p.facing * anda * delta


func _enquadrar() -> void:
	var o := p.global_position + p.facing * (1.4 + _adiante)
	match camera_de:
		"jogo", "jogo_costas", "jogo_lado":
			# a do jogo (main._update_camera): 14,5 de alto por 11 de fundo, mais perto para ver o desenho
			var gira: float = {"jogo": PI * 0.82, "jogo_costas": 0.12, "jogo_lado": PI * 0.5}[camera_de]
			cam.global_position = o + (Vector3(0, 14.5, 11.0) * zoom).rotated(Vector3.UP, gira)
			cam.look_at(o + Vector3(0, 0.7, 0))
		"lado":
			cam.global_position = o + Vector3(-7.5, 2.2, 0.6)
			cam.look_at(o + Vector3(0, 1.1, 0))
		"frente":
			cam.global_position = o + Vector3(2.6, 2.2, -7.0)
			cam.look_at(o + Vector3(0, 1.0, 0.4))
		"tras":
			cam.global_position = o + Vector3(2.0, 3.2, 8.0)
			cam.look_at(o + Vector3(0, 0.9, 0))
		"perto":
			cam.global_position = o + Vector3(-3.4, 2.0, -3.6)
			cam.look_at(o + Vector3(0, 1.0, 0.8))
		"corpo", "corpo_tras", "corpo_esq", "corpo_dir":  # só o personagem, enchendo a foto
			var de: Vector3 = {"corpo": Vector3(0.9, 0.5, -3.0), "corpo_tras": Vector3(0.9, 0.7, 3.0), "corpo_esq": Vector3(-3.0, 0.5, -0.6), "corpo_dir": Vector3(3.0, 0.5, -0.6)}[camera_de]
			cam.global_position = p.global_position + Vector3(0, 1.0, 0) + de
			cam.look_at(p.global_position + Vector3(0, 0.95, 0))
		"cima":
			cam.global_position = o + Vector3(0, 13.0, 0.5)
			cam.look_at(o)


func _foto(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return  # sem tela só confere se nada dá erro
	_enquadrar()
	_mostrar(true)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join(nome + ".jpg"), 0.92)
	_mostrar(filme)
	if bordas != null:
		await bordas.conferir(palco, nome)


## Entre uma foto e outra não desenha nada: no processador cada quadro custa quase um segundo.
func _mostrar(sim: bool) -> void:
	if _ligado == sim:
		return
	_ligado = sim
	get_viewport().disable_3d = not sim


## As cenas que estendem o palco trocam quem golpeia e quem apanha.
func _dono() -> Dono:
	return Dono.new()


func _alvo() -> Alvo:
	return Alvo.new()


func _novo(arma: String) -> void:
	if p != null and is_instance_valid(p):
		for c in palco.get_children():  # o que sobrou do golpe anterior também
			c.queue_free()
	await get_tree().process_frame
	p = _dono()
	p.main = palco
	p.weapon_id = arma
	palco.add_child(p)
	palco.player = p
	p.add_to_group("players")
	var visual := Node3D.new()
	p.add_child(visual)
	p.visual = visual
	p.modelo = VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(p.modelo)
	Equipamento.arma(punho, arma)
	p.weapon = punho
	p.corpo = Corpo.montar(p.modelo, p, punho)
	p.corpo.set_arma(arma)
	p.corpo.guarda = guarda
	Equipamento.pintar(punho, pintura)
	if conjunto != "":
		Equipamento.armadura(p.modelo, conjunto)
	if arma.begins_with("espada_"):
		Escudo.vestir(p.modelo, p.corpo, "baluarte", arma, pintura)
	if cinto != "":
		Equipamento.nas_costas(p.corpo, cinto, pintura)
	if capa != "":
		Equipamento.capa(p.modelo, capa)
	if p.corpo.harpa != null:
		p.corpo.harpa.vestir(classe == "bardo" or arma == "harpa_bardo", pintura)
	# como no jogo (player._realcar_modelo): golpe que acende a silhueta em cima dele mesmo aparece aqui
	Util.silhueta(p.modelo, Color(Game.OFICIOS["fundidor"]["cor"], 0.42), [punho, p.corpo.punho_esq])
	alvo = _boneco("enemies", p.facing * 2.3 + Vector3(0.35, 0, 0))
	_enquadrar()


func _boneco(grupo: String, onde: Vector3) -> Alvo:
	var r := _alvo()
	r.visible = com_alvo
	r.add_to_group(grupo)
	palco.add_child(r)
	var mi := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.42
	c.height = 1.7
	mi.mesh = c
	mi.position.y = 0.85
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.26, 0.22) if grupo == "enemies" else Color(0.32, 0.4, 0.52)
	mi.material_override = m
	r.add_child(mi)
	r.global_position = onde
	return r


## Dois aliados e mais três inimigos em volta, para as habilidades de área.
func _roda_de_gente() -> void:
	for v in [Vector3(-3.2, 0, 1.2), Vector3(3.0, 0, 2.2)]:
		_boneco("players", v)
	for v in [Vector3(-2.6, 0, -3.4), Vector3(4.2, 0, -1.6), Vector3(-0.8, 0, -5.4)]:
		_boneco("enemies", v)


func _soltar(ef: Array) -> void:
	var inimigos := get_tree().get_nodes_in_group("enemies").map(func(e): return e.global_position)
	var extra: Array = ef.slice(3).map(func(x):
		match x:
			"frente":
				return p.facing
			"alvo":
				return alvo.global_position + Vector3(0, 1.0, 0)
			"longe":
				return inimigos[-1] + Vector3(0, 1.0, 0)
			"alvos":
				return inimigos
		return x)
	var onde := p.global_position + p.facing * float(ADIANTE.get(ef[0], 0.0)) + Vector3(0, 1.3 if ef[0] == "funda" else 0.0, 0)
	if ef[0] in NO_ALVO:
		onde = alvo.global_position
	match ef[0]:  # passivas pedidas com "=": o que o jogo manda a mais
		"eco":
			extra = [p.global_position, inimigos.slice(1, 3)]
		"colheita":
			onde = alvo.global_position
			extra = [p.global_position]
		"ricochete":
			extra = [inimigos.slice(1, 3)]
		"sal_que_cura", "nota_viva":
			extra = [get_tree().get_nodes_in_group("players").map(func(q): return q.global_position)]
		"passo_eco_volta":
			extra = [p.facing]
		"chuva_vigilia":
			extra = [p.global_position]
		"flecha_estoura":
			onde = p.global_position + p.facing * 5.0
	var cor: Color = Game.OFICIOS["baluarte"]["cor"] if p.weapon_id.begins_with("espada_") else Game.WEAPONS[p.weapon_id].get("cor", Color.WHITE)
	HabArma.visual(palco, [ef[0], onde, float(ef[1]), cor, float(ef[2])] + extra)


## O orbe do cetro: junta no começo do gesto, voa no acerto e estoura a 5 m (HabArma._orbe_profano sem dano).
func _orbe(forte: bool) -> void:
	var c: Dictionary = HabArma.PROFANO[1 if forte else 0]
	var cor: Color = Game.WEAPONS[p.weapon_id]["cor"]
	HabArma.visual(palco, ["profano_acumulo", p.global_position, float(c["escala"]), cor, float(c["acumulo"])])
	await get_tree().create_timer(float(c["acumulo"]), false).timeout
	var de := HabArma.ponta_cetro(p)
	var ate := p.global_position + p.facing * float(c["alcance"]) + Vector3(0, de.y, 0)
	HabArma.visual(palco, ["profano_orbe", de, float(c["escala"]), cor, 0.0, ate, float(c["vel"])])
	await get_tree().create_timer(5.0 / float(c["vel"]), false).timeout
	var la := p.global_position + p.facing * 5.0
	HabArma.visual(palco, ["profano_explosao", la, float(c["raio_fx"]), cor, 0.0, la + Vector3(0, de.y, 0), float(c["escala"]), 0.0])


## Espera `s` segundos de jogo (quadro fixo), gravando se for filme.
func _passar(s: float) -> void:
	var t := 0.0
	while t < s - 0.001:
		await get_tree().process_frame
		if filme:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(pasta.path_join("f_%05d.jpg" % _q), 0.9)
			_q += 1
		t += get_process_delta_time()


func _golpes(arma: String, pedido: String) -> Array:
	var r: Array = []
	var a: Dictionary = Combos.ARMAS[arma]
	for g in pedido.split(","):
		match g:
			"combo":
				r.append_array(a["combo"])
			"pesado", "carregado":
				r.append(a[g])
			"todos":
				r.append_array(a["combo"])
				r.append_array([a["pesado"], a["carregado"]])
			"habilidades":
				r.append_array(Combos.LENDARIAS.get(arma, []))
			"classes":
				r.append_array(EFEITOS.keys().slice(12, 30))
			_:
				r.append(g)
	return r


## A Godot 4.6 trava ao fechar se ainda compila em segundo plano o shader de um efeito visto há pouco.
func _sair() -> void:
	print("PALCO FIM")
	OS.delay_msec(3000)
	get_tree().quit()


func _rodar(pedidos: Array) -> void:
	seed(7)
	_mostrar(filme)
	for pedido in pedidos:
		var arma := String(pedido).get_slice(":", 0)
		for g in _golpes(arma, String(pedido).get_slice(":", 1) if ":" in pedido else "todos"):
			var so_efeito := String(g).begins_with("=")
			if not so_efeito and not Movimentos.tem(g) and not g in Harpa.TOQUES:
				print("PALCO sem movimento: ", g)
				continue
			var tiro := not so_efeito and Combos.eh_tiro(g)
			_adiante = float(LONGE.get(g, 3.4 if tiro else 0.0))
			await _novo(arma)
			if _adiante > 0.0:
				alvo.global_position = p.global_position + p.facing * 6.0
				_boneco("enemies", p.facing * 8.6 + Vector3(-0.4, 0, 0))
			var ef: Array = Array(String(g).substr(1).split("/")) if so_efeito else EFEITOS.get(g, [])
			if not ef.is_empty() or g in ["orbe_profano", "eclipse_profano"]:
				_roda_de_gente()
			await _passar(0.35)
			var acerto := 0.1
			var preso := segura if Combos.nivel(g) > 0 else 0.0
			if preso > 0.0:
				p.corpo.preparar(Combos.nome(arma, 1))  # como no jogo: só ao soltar se sabe se encheu
				for k in 3:
					await _passar(preso / 3.0)
					await _foto("%s-%s_-%d" % [arma, g, 3 - k])
			if not so_efeito:
				p.corpo.golpear(false, false, g, preso)
				acerto = p.corpo.golpe_dur * p.corpo.fracao_acerto()
			if g in ["orbe_profano", "eclipse_profano"]:
				_orbe(g == "eclipse_profano")
			var agora := 0.0
			var i := 0
			for s in instantes:
				var t := maxf(0.0, acerto + float(s))
				if tiro and t >= acerto:
					await _passar(acerto - agora)
					agora = maxf(agora, acerto)
					tiro = false
					TiroCena.soltar(p, g, Combos.golpe(g).duplicate(), float(Game.WEAPONS[arma]["alcance"]) + float(Combos.golpe(g)["alcance"]), Combos.nivel(g) > 0, 0.0)
				if not ef.is_empty() and t >= acerto:
					await _passar(acerto - agora)
					agora = maxf(agora, acerto)
					_soltar(ef)
					ef = []
				await _passar(t - agora)
				agora = maxf(agora, t)
				await _foto("%s-%s_%02d" % [arma, String(g).replace("/", " "), i])
				i += 1
			await _passar(0.5)
			print("PALCO %s %s acerto=%.2f" % [arma, g, acerto])
	_sair()
