## Luzes da mata à noite: no Bosque e no Charco, moitas de cogumelos acesos com vaga-lumes em volta, para as
## copas não deixarem o caminho preto. Um punhado de moitas acompanha o jogador, sempre em lugares fixos do
## mapa (sorteados pela célula), então ninguém vê uma nascer: elas trocam de lugar fora da tela.
## Só visual: cada jogador tem as suas, sem rede.
extends Node3D

const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

const QUANTAS := 9
const CELULA := 13.0
## Até onde uma moita pode estar do jogador (a câmera mostra uns 22 m).
const ALCANCE := 34.0
const CORES := {"bosque": Color(0.45, 0.95, 0.75), "charco": Color(0.65, 0.95, 0.4)}

var main
var _moitas: Array = []  # [{no, luz, mat, vaga, celula, forca}]
var _t := 0.0
var _conta := 0.0


func montar() -> void:
	name = "LuzesDaMata"
	for i in QUANTAS:
		var no := Node3D.new()
		add_child(no)
		var peca := Tripo.peca(no, "nat_cogumelos", 0.75, Vector3.ZERO, i * 1.3, 700)
		var mi: MeshInstance3D = Modelos.malha(peca)
		var mat := (mi.material_override as StandardMaterial3D).duplicate() as StandardMaterial3D
		mat.emission_enabled = true
		mat.emission_texture = mat.albedo_texture
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var luz := OmniLight3D.new()
		luz.omni_range = 7.5
		luz.omni_attenuation = 1.2
		luz.light_specular = 0.1
		luz.shadow_enabled = false
		luz.position = Vector3(0, 1.3, 0)
		no.add_child(luz)
		var vaga := _vaga_lumes()
		no.add_child(vaga)
		no.visible = false
		_moitas.append({"no": no, "luz": luz, "mat": mat, "vaga": vaga, "celula": null, "forca": 0.0, "fase": i * 1.7})


func _vaga_lumes() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 7
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 2.6
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.45
	p.gravity = Vector3.ZERO
	p.position = Vector3(0, 1.5, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.2, 0.2)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Fx._textura_macia()
	m.albedo_color = Color(2.2, 2.4, 1.0)
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.9), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_t += delta
	_conta -= delta
	var noite: float = main._noite_luz if main.is_night else 0.0
	if noite > 0.0 and _conta <= 0.0:
		_conta = 0.4
		_espalhar()
	for m in _moitas:
		var alvo: float = noite if m["celula"] != null else 0.0
		m["forca"] = move_toward(float(m["forca"]), alvo, delta * 0.8)
		var f: float = m["forca"]
		m["no"].visible = f > 0.01
		if f > 0.01:
			var pulso: float = f * (0.88 + 0.12 * sin(_t * 1.1 + float(m["fase"])))
			m["luz"].light_energy = 1.5 * pulso
			m["mat"].emission_energy_multiplier = 2.4 * pulso


## Põe as moitas nas células boas mais perto do jogador; quem já está numa delas fica onde está.
func _espalhar() -> void:
	var p: Vector3 = main.player.global_position
	var boas := []
	var n := int(ceil(ALCANCE / CELULA))
	var c0 := Vector2i(floori(p.x / CELULA), floori(p.z / CELULA))
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := c0 + Vector2i(dx, dz)
			var pos: Variant = _lugar(c)
			if pos == null:
				continue
			var d := Vector2(pos.x - p.x, pos.z - p.z).length()
			if d < ALCANCE:
				boas.append([d, c, pos])
	boas.sort_custom(func(a, b): return a[0] < b[0])
	boas = boas.slice(0, QUANTAS)
	var quer := {}
	for b in boas:
		quer[b[1]] = b
	var livres := []
	for m in _moitas:
		if m["celula"] != null and quer.has(m["celula"]):
			quer.erase(m["celula"])
		else:
			livres.append(m)
	for m in livres:
		if quer.is_empty():
			m["celula"] = null
			continue
		var b: Array = quer.values()[0]
		quer.erase(b[1])
		m["celula"] = b[1]
		m["forca"] = 0.0
		m["no"].global_position = b[2]
		var cor: Color = CORES[main.estradas.bioma(b[2])]
		m["luz"].light_color = cor
		m["mat"].emission = cor


var _lugares := {}


## O ponto da moita na célula, ou null (outro bioma, água, trilha ou algo grande no lugar).
func _lugar(c: Vector2i) -> Variant:
	if _lugares.has(c):
		return _lugares[c]
	var h := hash(c)
	var pos := Vector3((c.x + 0.2 + 0.6 * float(h % 101) / 100.0) * CELULA, 0, (c.y + 0.2 + 0.6 * float((h / 101) % 101) / 100.0) * CELULA)
	var r: Variant = null
	if main.plateau_at(pos) != null and CORES.has(main.estradas.bioma(pos)) and main.dist_trilha(pos) > 2.6 and not main.em_lago(pos, 1.0) and main._livre(pos, 1.6):
		pos.y = main.altura(pos)
		r = pos
	_lugares[c] = r
	return r
