## Autoload "Fx": sons sintetizados por código, partículas, tremor de câmera e textos flutuantes.
## Tudo é provisório e gerado na hora, sem arquivos de áudio ou textura.
extends Node

const RATE := 22050
const VOICES := 12

var sounds := {}
var players: Array[AudioStreamPlayer] = []
var next_voice := 0
var trauma := 0.0
var shake_time := 0.0
## Nó 3D onde as partículas são criadas (a cena principal se registra aqui).
var world: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)
	_build_sounds()


# ---------------------------------------------------------------- síntese

func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


## Ruído filtrado com envelope: golpes, madeira, passos, fumaça.
func _noise(length: float, cutoff: float, attack: float, decay: float, gain: float = 0.8) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var a := clampf(cutoff / RATE * TAU, 0.0, 1.0)
	for i in n:
		var t := float(i) / RATE
		lp += (randf_range(-1.0, 1.0) - lp) * a
		var env := minf(t / maxf(attack, 0.0001), 1.0) * exp(-t / decay)
		out[i] = lp * env * gain * 3.0
	return out


## Tom com queda de afinação: impactos graves, estrondo, cliques.
func _tone(length: float, f0: float, f1: float, decay: float, gain: float = 0.7, square: bool = false) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var f := lerpf(f0, f1, minf(t / length, 1.0))
		phase += f / RATE
		var v := sin(phase * TAU)
		if square:
			v = signf(v) * 0.6
		out[i] = v * exp(-t / decay) * gain
	return out


## Sino: parciais inarmônicos com decaimento longo.
func _bell(length: float, base: float, gain: float = 0.5) -> PackedFloat32Array:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var partials := [[1.0, 1.0, 1.0], [2.0, 0.6, 0.7], [2.76, 0.45, 0.5], [5.4, 0.25, 0.3], [0.5, 0.5, 1.4]]
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for p in partials:
			v += sin(TAU * base * float(p[0]) * t) * float(p[1]) * exp(-t / (length * 0.35 * float(p[2])))
		out[i] = v * gain * minf(t / 0.005, 1.0)
	return out


func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var n := maxi(a.size(), b.size())
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		out[i] = (a[i] if i < a.size() else 0.0) + (b[i] if i < b.size() else 0.0)
	return out


func _build_sounds() -> void:
	sounds["golpe"] = _to_stream(_noise(0.15, 2500.0, 0.03, 0.05, 0.35))
	sounds["impacto"] = _to_stream(_mix(_tone(0.18, 180.0, 60.0, 0.06, 0.8), _noise(0.1, 3000.0, 0.001, 0.03, 0.5)))
	sounds["madeira"] = _to_stream(_mix(_tone(0.15, 420.0, 300.0, 0.04, 0.5, true), _noise(0.12, 1800.0, 0.001, 0.04, 0.5)))
	sounds["pedra"] = _to_stream(_mix(_tone(0.2, 1400.0, 1200.0, 0.05, 0.35), _noise(0.12, 6000.0, 0.001, 0.02, 0.5)))
	sounds["sal"] = _to_stream(_mix(_tone(0.4, 2100.0, 2050.0, 0.12, 0.3), _tone(0.4, 3150.0, 3100.0, 0.08, 0.2)))
	sounds["morte"] = _to_stream(_noise(0.6, 700.0, 0.02, 0.2, 0.7))
	sounds["dano"] = _to_stream(_mix(_tone(0.25, 140.0, 80.0, 0.08, 0.9, true), _noise(0.15, 1200.0, 0.001, 0.05, 0.4)))
	sounds["estrondo"] = _to_stream(_mix(_tone(0.9, 70.0, 30.0, 0.3, 1.0), _noise(0.8, 400.0, 0.005, 0.25, 0.9)))
	sounds["construir"] = _to_stream(_mix(_tone(0.12, 300.0, 250.0, 0.04, 0.5, true), _tone(0.3, 300.0, 250.0, 0.05, 0.0)))
	sounds["forja"] = _to_stream(_mix(_tone(0.8, 1650.0, 1640.0, 0.25, 0.35), _noise(0.2, 5000.0, 0.001, 0.03, 0.4)))
	sounds["bau"] = _to_stream(_mix(_tone(0.35, 600.0, 900.0, 0.15, 0.3), _tone(0.35, 900.0, 1350.0, 0.12, 0.2)))
	sounds["sino"] = _to_stream(_bell(3.0, 220.0, 0.35))
	sounds["noite"] = _to_stream(_mix(_tone(2.2, 82.0, 78.0, 1.0, 0.6), _noise(2.2, 300.0, 0.6, 0.8, 0.4)))
	sounds["cuspe"] = _to_stream(_noise(0.25, 1500.0, 0.01, 0.07, 0.5))
	sounds["habilidade"] = _to_stream(_mix(_tone(0.6, 120.0, 40.0, 0.2, 0.9), _bell(0.6, 440.0, 0.15)))


# ---------------------------------------------------------------- som

## Toca um som pelo nome. pitch_var dá uma variação leve para não soar repetitivo.
func play(sound_name: String, volume_db: float = 0.0, pitch_var: float = 0.08) -> void:
	if not sounds.has(sound_name):
		return
	var p := players[next_voice]
	next_voice = (next_voice + 1) % VOICES
	p.stream = sounds[sound_name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


# ---------------------------------------------------------------- partículas

func _scene() -> Node:
	if is_instance_valid(world):
		return world
	return get_tree().current_scene


## Explosão rápida de partículas (lascas, faíscas, fumaça).
func burst(pos: Vector3, color: Color, amount: int = 12, speed: float = 4.0, size: float = 0.12, life: float = 0.5, gravity: float = -12.0) -> void:
	var root := _scene()
	if root == null or not root is Node3D:
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = life
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, gravity, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, size, size)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)


func smoke(pos: Vector3, scale_factor: float = 1.0) -> void:
	burst(pos, Color(0.25, 0.23, 0.28, 0.9), int(16 * scale_factor), 2.5 * scale_factor, 0.35 * scale_factor, 0.9, 1.5)
	burst(pos, Color(1.0, 0.5, 0.15), int(6 * scale_factor), 4.0, 0.1, 0.6, -6.0)


## Brasas subindo sem parar (para o sino e a forja).
func embers(parent: Node3D, offset: Vector3, radius: float = 0.6, amount: int = 14) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.3, 0)
	var mesh := SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.55, 0.15)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.5, 0.1)
	m.emission_energy_multiplier = 4.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	mesh.material = m
	p.mesh = mesh
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.position = offset
	parent.add_child(p)
	return p


## Texto que sobe e some (material coletado, brasa ganha).
func float_text(pos: Vector3, text: String, color: Color = Color(1, 0.9, 0.6)) -> void:
	if Rede.host() and not Rede.convidados().is_empty():
		Rede.texto_flutuante.rpc(pos, text, color)
	var root := _scene()
	if root == null or not root is Node3D:
		return
	var l := Label3D.new()
	l.text = text
	l.modulate = color
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = 40
	l.outline_size = 10
	l.pixel_size = 0.01
	root.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 1.8, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.4, 0), 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- câmera

## Tremor de câmera: 0.2 leve, 0.5 forte, 1.0 máximo.
func shake(amount: float) -> void:
	if not bool(Game.settings["tremor"]):
		return
	trauma = minf(1.0, trauma + amount)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	trauma = maxf(0.0, trauma - delta * 1.8)
	shake_time += delta * 40.0
	var power := trauma * trauma
	cam.h_offset = sin(shake_time * 1.3) * 0.5 * power
	cam.v_offset = cos(shake_time * 1.7) * 0.5 * power
