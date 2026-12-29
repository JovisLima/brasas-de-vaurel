## O que há no fundo da névoa: as vilas antigas que ela engoliu, inteiras, e as janelas que se acendem uma a uma. Só existe
## durante a cena do final "calar o sino" (cenas.gd, "final_calar"). Fica muito acima do mapa: lá embaixo a neblina de altura
## do mundo taparia tudo, e a câmera da cena nunca mostra o caminho.
extends Node3D

const Tripo = preload("res://scripts/tripo.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

const ONDE := Vector3(0, 520, 0)
## Vilas: [centro, casas, raio da roda]. A primeira, a do sino, é a que a câmera visita.
const VILAS := [[Vector3.ZERO, 9, 13.0], [Vector3(-46, 0, -38), 6, 9.0], [Vector3(44, 0, -52), 7, 10.0], [Vector3(4, 0, -88), 6, 9.0]]
const CASAS := [["vil_casa_pequena", 4.6], ["vil_casa_dupla", 5.2], ["vil_casa_comprida", 4.8], ["vil_casa_pequena", 4.2]]
const JANELA := Color(1.0, 0.72, 0.38)

var _luzes: Array = []


func _ready() -> void:
	name = "FundoDaNevoa"
	position = ONDE
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var chao := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 260.0
	disco.bottom_radius = 260.0
	disco.height = 1.0
	disco.radial_segments = 48
	chao.mesh = disco
	var m := StandardMaterial3D.new()
	m.albedo_texture = _campo()
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.018
	m.roughness = 1.0
	# o luar não chega aqui: o campo tem um resto de luz própria, para as vilas pisarem em alguma coisa
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.42
	chao.material_override = m
	chao.position.y = -0.5
	add_child(chao)
	for v in VILAS:
		_vila(v[0], int(v[1]), float(v[2]), rng)
	# o sino delas: menor que o Sino-Brasa, apagado, e a luz que alguém acende debaixo dele
	Tripo.peca(self, "vil_sino_n1", 5.2)
	for i in 26:
		var a := rng.randf() * TAU
		var d := 18.0 + rng.randf() * 90.0
		var p := Inimigos.nevoa_do_corpo(Color(0.42, 0.48, 0.58), 6.0, 9.0, 5, 0.34, 0.02)
		p.lifetime = 7.0
		p.preprocess = 7.0
		p.position = Vector3(cos(a) * d, 1.4, sin(a) * d - 20.0)
		add_child(p)


## Campo velho visto pela névoa: manchas de capim apagado e de cinza clara.
static func _campo() -> Texture2D:
	var ruido := FastNoiseLite.new()
	ruido.seed = 19
	ruido.frequency = 0.02
	ruido.fractal_octaves = 6
	var cores := Gradient.new()
	cores.set_color(0, Color(0.13, 0.19, 0.19))
	cores.set_color(1, Color(0.33, 0.39, 0.42))
	cores.add_point(0.5, Color(0.2, 0.27, 0.26))
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = ruido
	t.color_ramp = cores
	return t


func _vila(centro: Vector3, casas: int, raio: float, rng: RandomNumberGenerator) -> void:
	for i in casas:
		var a := TAU * (float(i) + rng.randf() * 0.35) / casas
		var r := raio * rng.randf_range(0.92, 1.25)
		var onde := centro + Vector3(sin(a) * r, 0, cos(a) * r)
		var c: Array = CASAS[rng.randi() % CASAS.size()]
		Tripo.peca(self, String(c[0]), float(c[1]), onde, atan2(centro.x - onde.x, centro.z - onde.z))
		var dentro := (centro - onde).normalized()
		_luz(onde + dentro * 2.9 + Vector3(0, 1.7, 0), 7.5, 2.6)
	if centro == Vector3.ZERO:
		for g in [0.6, 2.4, 4.1]:
			var onde := Vector3(sin(g), 0, cos(g)) * 6.5
			Tripo.peca(self, "est_poste_lanterna", 2.6, onde, g)
			_luz(onde + Vector3(0, 2.1, 0), 6.0, 1.8)


func _luz(onde: Vector3, alcance: float, forca: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = JANELA
	l.omni_range = alcance
	l.light_energy = 0.0
	l.shadow_enabled = false
	l.position = onde
	add_child(l)
	var brilho := Sprite3D.new()
	brilho.texture = load("res://scripts/efeitos.gd").tex("brilho")
	brilho.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	brilho.pixel_size = 1.5 / maxf(1.0, float(brilho.texture.get_width()) if brilho.texture != null else 1.0)
	brilho.modulate = Color(JANELA, 0.0)
	brilho.position = onde
	add_child(brilho)
	_luzes.append([l, forca, brilho])


## As janelas se acendem uma a uma, das mais longe para as de perto, em `tempo` s.
func acender(tempo: float) -> void:
	var ordem := _luzes.duplicate()
	ordem.sort_custom(func(a, b) -> bool: return a[0].position.length() > b[0].position.length())
	for i in ordem.size():
		var tw := create_tween()
		tw.tween_interval(tempo * float(i) / ordem.size())
		tw.tween_property(ordem[i][0], "light_energy", ordem[i][1], 0.5)
		tw.parallel().tween_property(ordem[i][2], "modulate:a", 0.85, 0.5)
