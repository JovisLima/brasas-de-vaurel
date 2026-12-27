## Tempo do dia: às vezes o dia amanhece com nevasca, chuva de cinzas, chuva, neblina densa ou vendaval, que vale até o
## próximo amanhecer. Dentro da muralha da vila fica todo mundo abrigado.
## O anfitrião sorteia; os convidados recebem o tempo pela foto do mundo.
## O tempo do dia dá o elemento do colosso da noite (scripts/elementos.gd): por isso, em dia de colosso ele quase
## sempre vira. A trovoada é a chuva com raios: `atual` continua "chuva" (o mapa molha igual) e `trovoada` fica ligada.
extends Node

const Util = preload("res://scripts/util.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Camadas = preload("res://scripts/vfx_camadas.gd")

const TIPOS := {
	"nevasca": {"nome": "Nevasca", "desde": 3, "clima": "frio",
		"desc": "Fora da muralha faz frio (sem o Traje de Geada, perde vida) e todos andam 15% mais devagar. A neve cobre o mapa e os lagos congelam: dá para andar em cima.",
		"particula": Color(0.95, 0.97, 1.0, 0.9), "queda": -4.0, "neblina": 2.2, "ceu": Color(0.8, 0.84, 0.9)},
	"chuva_cinzas": {"nome": "Chuva de Cinzas", "desde": 6, "clima": "calor",
		"desc": "Cai cinza quente: fora da muralha, sem o Traje de Brasa, perde vida. Cada Enfumado deixa +1 brasa. Os lagos secam e o fogo pega no mato e na vila: apague com E.",
		"particula": Color(0.3, 0.27, 0.27, 0.9), "queda": -2.0, "neblina": 1.8, "ceu": Color(0.75, 0.55, 0.45)},
	"chuva": {"nome": "Chuva", "desde": 3, "clima": "",
		"desc": "Apaga as queimadas e também as chamas da vila: as torres atiram sem fogo, com menos dano. Os moradores vão para casa e os vigias, molhados, atacam mais devagar.",
		"particula": Color(0.72, 0.8, 0.86, 0.5), "queda": -14.0, "neblina": 1.6, "ceu": Color(0.68, 0.73, 0.8)},
	"neblina": {"nome": "Neblina Densa", "desde": 2, "clima": "",
		"desc": "Quase não se vê nada, mas os Enfumados também enxergam pouco: dá para passar perto sem ser notado.",
		"particula": Color(0, 0, 0, 0), "queda": 0.0, "neblina": 5.0, "ceu": Color(0.78, 0.8, 0.84)},
	"vendaval": {"nome": "Vendaval de Poeira", "desde": 4, "clima": "",
		"desc": "O vento levanta a terra seca e descobre os veios: cada golpe de ferramenta numa pedra rende +1.",
		"particula": Color(0.78, 0.63, 0.43, 0.75), "queda": -0.4, "neblina": 2.6, "ceu": Color(0.88, 0.74, 0.55)},
}
const TROVOADA := {"nome": "Trovoada",
	"desc": "Chuva com raios: apaga as queimadas e as chamas da vila, como qualquer chuva, mas o que sobe da névoa num dia assim vem carregado."}
const CHANCE := 0.4
const CHANCE_COLOSSO := 0.8
## Segundos entre um relâmpago e outro na trovoada.
const RELAMPAGOS := Vector2(8.0, 20.0)
## Vida por segundo que a nevasca e a chuva de cinzas tiram fora da muralha, sem o traje certo.
const DANO := 1.5
## Riscos de chuva na qualidade Alta (Média 75%, Baixa 50%).
const PINGOS := 3600
const VEL_NEVASCA := 0.85
## Para onde o vendaval sopra (m/s): leva os grãos e as nuvens de poeira.
const VENTO := Vector3(12.0, -0.3, 4.0)
const AGGRO_NEBLINA := 0.55

var main
var atual := ""
## Chuva com raios (só com `atual` == "chuva").
var trovoada := false
var _ultimo := ""
var _raio_em := 6.0
var _clarao: DirectionalLight3D
var _t := 0.0
var _particulas: CPUParticles3D
var _poeira: CPUParticles3D  # nuvens do vendaval
var _chuva: MultiMeshInstance3D


func _ready() -> void:
	_particulas = CPUParticles3D.new()
	_particulas.amount = 260
	_particulas.lifetime = 4.0
	_particulas.emitting = false
	_particulas.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_particulas.emission_box_extents = Vector3(22, 1, 18)
	_particulas.direction = Vector3(0.3, -1, 0.1)
	_particulas.spread = 15.0
	_particulas.initial_velocity_min = 2.0
	_particulas.initial_velocity_max = 3.5
	_particulas.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	q.material = m
	_particulas.mesh = q
	add_child(_particulas)
	_montar_chuva()
	_montar_poeira()
	# clarão dos relâmpagos: apagado (e fora da conta de luz) entre um e outro
	_clarao = DirectionalLight3D.new()
	_clarao.light_color = Color(0.72, 0.8, 1.0)
	_clarao.rotation_degrees = Vector3(-55.0, 130.0, 0)
	_clarao.shadow_enabled = false
	_clarao.visible = false
	add_child(_clarao)
	# floco macio e redondo
	m.albedo_texture = _floco()
	q.size = Vector2(0.16, 0.16)


## As nuvens de poeira do vendaval: poucas, grandes e fracas, a meia altura (perto do chão o corte delas apareceria).
func _montar_poeira() -> void:
	_poeira = Camadas.emissor(self, "fumaca", false, 6.5, 22, 3.4)
	_poeira.one_shot = false
	_poeira.explosiveness = 0.0
	_poeira.local_coords = false
	_poeira.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_poeira.emission_box_extents = Vector3(17, 1.2, 20)
	_poeira.direction = VENTO.normalized()
	_poeira.spread = 5.0
	_poeira.gravity = Vector3.ZERO
	_poeira.initial_velocity_min = VENTO.length() * 0.75
	_poeira.initial_velocity_max = VENTO.length() * 1.2
	_poeira.angular_velocity_min = -14.0
	_poeira.angular_velocity_max = 14.0
	_poeira.color_ramp = Camadas.rampa(1.0, true)
	_poeira.color = Color(0.62, 0.49, 0.33, 0.2)


## A chuva: PINGOS riscos num desenho só, movidos pelo shader (chuva.gdshader).
func _montar_chuva() -> void:
	var risco := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/chuva.gdshader")
	risco.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = risco
	mm.instance_count = PINGOS
	_chuva = MultiMeshInstance3D.new()
	_chuva.multimesh = mm
	_chuva.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o shader põe os pingos em volta do jogador: a caixa real não é a das cópias
	_chuva.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	_chuva.visible = false
	add_child(_chuva)


## A chuva acompanha o jogador e engrossa junto com o clima do mapa.
func _chover() -> void:
	var f: float = main.clima.chuva if main.clima != null else (1.0 if atual == "chuva" else 0.0)
	_chuva.visible = f > 0.01 and _particulas.visible
	if not _chuva.visible:
		return
	_chuva.multimesh.visible_instance_count = int(PINGOS * float(Qualidade.DADOS[Qualidade.atual()]["particulas"]))
	var mat := (_chuva.multimesh.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("centro", main.player.global_position + Vector3(0, 6.0, -1.0))
	mat.set_shader_parameter("forca", f)


## Trovoada: de vez em quando o céu clareia (dois pulsos curtos e fracos) e o trovão chega depois. Só visual e som,
## cada computador com o seu.
func _relampejar(delta: float) -> void:
	if not trovoada or not _chuva.visible or main.montando:
		return
	_raio_em -= delta
	if _raio_em > 0.0:
		return
	_raio_em = randf_range(RELAMPAGOS.x, RELAMPAGOS.y)
	_clarao.visible = true
	var tw := _clarao.create_tween()
	tw.tween_property(_clarao, "light_energy", 0.9, 0.05).from(0.0)
	tw.tween_property(_clarao, "light_energy", 0.25, 0.09)
	tw.tween_property(_clarao, "light_energy", 0.65, 0.05)
	tw.tween_property(_clarao, "light_energy", 0.0, 0.5)
	tw.tween_callback(_clarao.hide)
	get_tree().create_timer(randf_range(0.5, 2.0), false).timeout.connect(func(): Fx.play("trovao", -7.0, 0.12))


func _floco() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.add_point(0.55, Color(1, 1, 1, 0.9))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func nome() -> String:
	return String(_dados()["nome"]) if TIPOS.has(atual) else ""


func texto() -> String:
	return "Tempo: %s. %s" % [_dados()["nome"], _dados()["desc"]] if TIPOS.has(atual) else ""


func _dados() -> Dictionary:
	return TROVOADA if trovoada else TIPOS[atual]


## O tempo de agora como `definir` o entende (salvamento e coop): "trovoada" no lugar de "chuva" com raios.
func codigo() -> String:
	return "trovoada" if trovoada else atual


## Anfitrião: sorteia o tempo do dia que começa (nunca o mesmo duas vezes seguidas). Em dia de colosso valem todos,
## para o colosso da noite poder vir em qualquer elemento.
func sortear(dia: int, rng: RandomNumberGenerator) -> void:
	var de_colosso: bool = main != null and String(main.chefe_da_noite(dia)) in Elementos.NOME_VARIANTE
	if rng.randf() >= (CHANCE_COLOSSO if de_colosso else CHANCE):
		definir("")
		return
	var ops: Array = []
	for id in TIPOS:
		if (de_colosso or dia >= int(TIPOS[id]["desde"])) and id != _ultimo:
			ops.append(id)
			if id == "chuva":
				ops.append("trovoada")
	definir(ops[rng.randi() % ops.size()] if not ops.is_empty() else "")


## `id`: um de TIPOS, "trovoada" ou "" (tempo limpo).
func definir(id: String) -> void:
	trovoada = id == "trovoada"
	if trovoada:
		id = "chuva"
	if id != "" and not TIPOS.has(id):
		id = ""
	atual = id
	if id != "":
		_ultimo = id
	var t: Dictionary = TIPOS.get(id, {})
	var cor: Color = t.get("particula", Color(0, 0, 0, 0))
	# a neve e a cinza são flocos que descem devagar; a chuva tem o seu próprio desenho (_chuva)
	_particulas.amount = int(420 * float(Qualidade.DADOS[Qualidade.atual()]["particulas"]))
	_particulas.emitting = cor.a > 0.0 and id != "chuva"
	_particulas.color = cor
	_particulas.gravity = Vector3(0, float(t.get("queda", -4.0)), 0)
	# no vendaval os grãos correm de lado, em toda a altura; nos outros descem do alto
	var venta := id == "vendaval"
	_particulas.lifetime = 2.6 if venta else 4.0
	_particulas.direction = VENTO.normalized() if venta else Vector3(0.3, -1, 0.1)
	_particulas.spread = 6.0 if venta else 15.0
	_particulas.initial_velocity_min = VENTO.length() * 0.8 if venta else 2.0
	_particulas.initial_velocity_max = VENTO.length() * 1.5 if venta else 3.5
	_particulas.emission_box_extents = Vector3(24, 7, 22) if venta else Vector3(22, 1, 18)
	_poeira.amount = maxi(4, int(22 * float(Qualidade.DADOS[Qualidade.atual()]["particulas"])))
	_poeira.emitting = venta


## Quanto a neblina engrossa (1 = normal).
func neblina() -> float:
	return float(TIPOS[atual]["neblina"]) if TIPOS.has(atual) else 1.0


func ceu(base: Color) -> Color:
	return base * TIPOS[atual]["ceu"] if TIPOS.has(atual) else base


func vel() -> float:
	return VEL_NEVASCA if atual == "nevasca" else 1.0


func aggro() -> float:
	return AGGRO_NEBLINA if atual == "neblina" else 1.0


func brasa_extra() -> int:
	return 1 if atual == "chuva_cinzas" else 0


## Pedra a mais por golpe de ferramenta numa rocha.
func pedra_extra() -> int:
	return 1 if atual == "vendaval" else 0


## O clima (frio/calor) que o tempo traz para este ponto: só fora da muralha da vila.
func clima_em(pos: Vector3) -> String:
	if not TIPOS.has(atual):
		return ""
	if Util.flat_dist(pos, Vector3.ZERO) < main.MURO_RAIO + 1.0:
		return ""
	return String(TIPOS[atual]["clima"])


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var aqui: Vector3 = main.player.global_position
	_particulas.global_position = aqui + (Vector3(0, 9, -2) if atual != "vendaval" else Vector3(0, 7.5, 0) - VENTO * 1.2)
	_poeira.global_position = aqui + Vector3(0, 5.0, 0) - VENTO * 1.4
	# a noite e a Fenda escondem a nevasca/cinza (a Fenda é coberta)
	_particulas.visible = not main.masmorra.dentro(aqui)
	_poeira.visible = _particulas.visible
	_chover()
	_relampejar(delta)
	if Rede.cliente() or main.state != "playing" or main.preparo or atual == "":
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.mist_left > 0.0 or main.masmorra.dentro(p.global_position):
			continue
		var c := clima_em(p.global_position)
		if c == "" or main.protegido(p, c) or main.clima_em(p.global_position) != "":
			continue  # dentro de um bioma frio/quente, quem manda é o clima do bioma
		p.take_damage(DANO)
