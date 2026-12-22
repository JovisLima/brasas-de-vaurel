## Tempo do dia: às vezes o dia amanhece com nevasca, chuva de cinzas, chuva ou neblina densa, que vale até o
## próximo amanhecer. Dentro da muralha da vila fica todo mundo abrigado.
## O anfitrião sorteia; os convidados recebem o tempo pela foto do mundo.
extends Node

const Util = preload("res://scripts/util.gd")
const Qualidade = preload("res://scripts/qualidade.gd")

const TIPOS := {
	"nevasca": {"nome": "Nevasca", "desde": 3, "clima": "frio",
		"desc": "Fora da muralha faz frio (sem o Traje de Geada, perde vida) e todos andam 15% mais devagar. A neve cobre o mapa e os lagos congelam: dá para andar em cima.",
		"particula": Color(0.95, 0.97, 1.0, 0.9), "queda": -4.0, "neblina": 2.2, "ceu": Color(0.8, 0.84, 0.9)},
	"chuva_cinzas": {"nome": "Chuva de Cinzas", "desde": 6, "clima": "calor",
		"desc": "Cai cinza quente: fora da muralha, sem o Traje de Brasa, perde vida. Cada Enfumado deixa +1 brasa. Os lagos secam e o fogo pega no mato e na vila: apague com E.",
		"particula": Color(0.3, 0.27, 0.27, 0.9), "queda": -2.0, "neblina": 1.8, "ceu": Color(0.75, 0.55, 0.45)},
	"chuva": {"nome": "Chuva", "desde": 2, "clima": "",
		"desc": "O chão molha e junta poças. Não faz mal a ninguém e apaga as queimadas.",
		"particula": Color(0.72, 0.8, 0.86, 0.5), "queda": -14.0, "neblina": 1.6, "ceu": Color(0.68, 0.73, 0.8)},
	"neblina": {"nome": "Neblina Densa", "desde": 2, "clima": "",
		"desc": "Quase não se vê nada, mas os Enfumados também enxergam pouco: dá para passar perto sem ser notado.",
		"particula": Color(0, 0, 0, 0), "queda": 0.0, "neblina": 5.0, "ceu": Color(0.78, 0.8, 0.84)},
}
const CHANCE := 0.4
## Vida por segundo que a nevasca e a chuva de cinzas tiram fora da muralha, sem o traje certo.
const DANO := 1.5
const VEL_NEVASCA := 0.85
const AGGRO_NEBLINA := 0.55

var main
var atual := ""
var _ultimo := ""
var _t := 0.0
var _particulas: CPUParticles3D
var _malha_floco: QuadMesh
var _malha_pingo: QuadMesh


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
	_malha_floco = q
	# pingo: risco fino, em pé, virado para a câmera
	_malha_pingo = QuadMesh.new()
	_malha_pingo.size = Vector2(0.025, 0.75)
	var mp := m.duplicate() as StandardMaterial3D
	mp.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_malha_pingo.material = mp
	# floco macio e redondo (depois da cópia: o pingo não usa a textura)
	m.albedo_texture = _floco()
	q.size = Vector2(0.16, 0.16)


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
	return String(TIPOS[atual]["nome"]) if TIPOS.has(atual) else ""


func texto() -> String:
	return "Tempo: %s. %s" % [TIPOS[atual]["nome"], TIPOS[atual]["desc"]] if TIPOS.has(atual) else ""


## Anfitrião: sorteia o tempo do dia que começa (nunca o mesmo duas vezes seguidas).
func sortear(dia: int, rng: RandomNumberGenerator) -> void:
	if rng.randf() >= CHANCE:
		definir("")
		return
	var ops: Array = []
	for id in TIPOS:
		if dia >= int(TIPOS[id]["desde"]) and id != _ultimo:
			ops.append(id)
	definir(ops[rng.randi() % ops.size()] if not ops.is_empty() else "")


func definir(id: String) -> void:
	if id != "" and not TIPOS.has(id):
		id = ""
	atual = id
	if id != "":
		_ultimo = id
	var t: Dictionary = TIPOS.get(id, {})
	var cor: Color = t.get("particula", Color(0, 0, 0, 0))
	# chuva: riscos rápidos e muitos; neve e cinza: flocos que descem devagar
	var pinga := id == "chuva"
	_particulas.mesh = _malha_pingo if pinga else _malha_floco
	_particulas.amount = int((620 if pinga else 420) * float(Qualidade.DADOS[Qualidade.atual()]["particulas"]))
	_particulas.lifetime = 0.75 if pinga else 4.0
	_particulas.direction = Vector3(0.08, -1, 0.03) if pinga else Vector3(0.3, -1, 0.1)
	_particulas.spread = 1.0 if pinga else 15.0
	_particulas.initial_velocity_min = 12.0 if pinga else 2.0
	_particulas.initial_velocity_max = 15.0 if pinga else 3.5
	_particulas.emitting = cor.a > 0.0
	_particulas.color = cor
	_particulas.gravity = Vector3(0, float(t.get("queda", -4.0)), 0)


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
	_particulas.global_position = main.player.global_position + Vector3(0, 9, -2)
	# a noite e a Fenda escondem a nevasca/cinza (a Fenda é coberta)
	_particulas.visible = not main.masmorra.dentro(main.player.global_position)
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
