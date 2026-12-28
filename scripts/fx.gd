## Autoload "Fx": sons (arquivos CC0 em assets/sons, com sons sintetizados por código onde não há
## arquivo), partículas, tremor de câmera e textos flutuantes.
extends Node

const RATE := 22050
const VOICES := 12

## Sons gravados (quase todos CC0, ver assets/sons/CREDITOS.md): nome -> quantas variações há (nome_1.ogg, nome_2.ogg...).
const ARQUIVOS := {"acerto": 4, "agua": 1, "bruto": 3, "clique": 2, "colosso": 3, "estrondo": 1, "forja": 1, "golpe": 3,
	"lodo": 3, "madeira": 3, "metal": 1, "moedas": 1, "monstro": 5, "pano": 1, "passo_pedra": 6, "passo_terra": 6,
	"pedra": 3, "portao_abre": 1, "portao_golpe": 1, "sino_gongo": 1, "sombra": 2,
	"passo_neve": 6, "passo_areia": 5, "passo_folhas": 2, "passo_madeira": 3, "passo_cascalho": 1, "passo_lama": 1,
	"passo_agua": 2, "impacto_carne": 5, "impacto_pesado": 4,
	# bichos da vila e do caminho (bichos_vila.gd, enemy.gd) e o mato que mexe (natureza_viva.gd)
	"galinha": 2, "galinha_susto": 1, "corvo": 2, "asas": 1, "gato": 1, "cao": 2, "carneiro": 1, "mato": 1,
	# trovoada (tempo.gd)
	"trovao": 2,
	# ataques elementais dos colossos (vfx_elementos.gd)
	"raio_cai": 2, "gelo_brota": 2, "fogo_brota": 2, "agua_onda": 2, "agua_jorro": 2, "terra_brota": 2, "sombra_brota": 2,
	# chuva na vila: fogo que se apaga e que pega, o arco dos vigias (fogos_vila.gd, vigia.gd) e as portas (abrigo.gd)
	"chiado": 3, "acende": 3, "arco_puxa": 2, "arco_solta": 2, "flecha_fogo": 2, "porta_abre": 2, "porta_fecha": 2,
	"bate_porta": 2,
	# magias das armas (mg_*): Especiais, Supremas e passivas; tocadas por HabArma.visual (ver HabArma.SONS)
	"mg_corte_brasa": 1, "mg_explosao_brasa": 1, "mg_casco": 1, "mg_muralha": 1, "mg_afundar": 1, "mg_mare_lodo": 1,
	"mg_fio_curador": 1, "mg_tear": 1, "mg_coragem": 1, "mg_dobre": 1, "mg_chuva": 1, "mg_fonte": 1,
	"mg_profano_acumulo": 1, "mg_profano_orbe": 1, "mg_profano_explosao": 1, "mg_profano_morte": 1, "mg_chama_profana": 1,
	"mg_chama": 1, "mg_gelo": 1, "mg_sal": 3, "mg_critico": 1, "mg_fio": 1, "mg_respingo": 3, "mg_badalada": 1, "mg_onda_sal": 1,
	# orbes pegas (drops.gd) e portais (portal_vfx.gd, portais.gd); o sininho da XP e os tinidos do cristal estão no mesmo dó
	"orbe_xp": 1, "orbe_cristal": 3, "orbe_brasa": 3, "orbe_coisa": 3, "portal_abre": 2, "portal_fecha": 2, "portal_passa": 2, "portal_zumbido": 1,
	# golpes do jogador (sons_golpes.gd): o elemento da arma no ataque pesado e a energia subindo enquanto ele é segurado
	"el_terra": 1, "el_fogo": 1, "el_gelo": 1, "el_agua": 1, "el_raio": 1, "el_sombra": 1, "el_lodo": 1, "el_sino": 1, "carga": 1,
	# habilidades das classes (HabArma.SONS)
	"hab_onda_choque": 1, "hab_bigorna": 1, "hab_funda": 1, "hab_chuva_pedras": 1, "hab_circulo_sal": 1, "hab_socorro": 1, "hab_nevoa": 1,
	"hab_reparo": 1, "hab_laco": 1, "hab_rede": 1, "hab_cancao": 1, "hab_refrao": 1, "hab_armar": 1, "hab_muralha_viva": 1,
	# harpa do Bardo (bardo.gd): os três acordes e as três Harmonias, feitos por tools/gerar_sons_harpa.py
	"harpa_c": 2, "harpa_d": 2, "harpa_e": 2, "harpa_ataque": 1, "harpa_cura": 1, "harpa_defesa": 1,
	# colossos (vfx_golpes/<colosso>.gd): voz do esforço, fúria, morte e o que é só de cada um; o passo e o braço no ar são de todos
	"eco_voz": 3, "eco_furia": 1, "eco_morte": 1, "eco_puxa": 1, "eco_rocha": 2,
	"sentinela_voz": 2, "sentinela_furia": 1, "sentinela_morte": 1, "sentinela_sino": 1, "sentinela_laje": 2,
	"carapacu_voz": 3, "carapacu_furia": 1, "carapacu_morte": 1, "carapacu_gelo": 2, "carapacu_pinca": 1, "carapacu_desaba": 1,
	"tecelao_voz": 3, "tecelao_furia": 1, "tecelao_morte": 1, "tecelao_fio": 2, "tecelao_queima": 1,
	"arauto_voz": 4, "arauto_furia": 1, "arauto_morte": 1, "arauto_sino": 1, "arauto_martelo": 2,
	"mae_lodo_voz": 3, "mae_lodo_furia": 1, "mae_lodo_morte": 1, "mae_lodo_jorro": 2, "mae_lodo_corpo": 1,
	"silencio_voz": 3, "silencio_furia": 1, "silencio_morte": 1, "silencio_vazio": 1, "silencio_corte": 2, "silencio_baque": 1,
	"colosso_passo": 3, "colosso_vento": 3}
## Camadas: tocar um som também toca este outro junto (nome, volume relativo, afinação).
const CAMADAS := {"impacto": ["acerto", 0.0, 1.0], "sino": ["sino_gongo", -4.0, 0.5], "bau": ["moedas", -8.0, 1.0], "construir": ["madeira", -4.0, 0.8]}
const VOZES_3D := 10
## Colosso: vozes só dele (o combate em volta não corta o rugido no meio), que se ouvem de bem mais longe.
const VOZES_COLOSSO := 12

var sounds := {}
## nome -> Array de AudioStream (variações gravadas).
var gravados := {}
## nome -> a variação que tocou por último.
var _ultima := {}
var players: Array[AudioStreamPlayer] = []
var players_3d: Array[AudioStreamPlayer3D] = []
var next_3d := 0
var players_colosso: Array[AudioStreamPlayer3D] = []
var next_colosso := 0
var next_voice := 0
## Quadro em que o som de clique tocou por último (scripts/movimento.gd não repete o clique da tela).
var quadro_do_clique := -1
var trauma := 0.0
var shake_time := 0.0
var _tranco := Vector2.ZERO
var _lenta: Tween
## Nó 3D onde as partículas são criadas (a cena principal se registra aqui).
var world: Node3D
## Vibração do controle e cursor (scripts/entrada.gd).
var entrada = preload("res://scripts/entrada.gd").new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(entrada)
	# golpe, assobio, elemento e grito no mesmo instante passam do teto; sem isto o som sai rachado
	var teto := AudioEffectHardLimiter.new()
	teto.ceiling_db = -0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Master"), teto)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		players.append(p)
	_build_sounds()
	_carregar_gravados()


func _carregar_gravados() -> void:
	for nome in ARQUIVOS:
		var l: Array = []
		var n: int = ARQUIVOS[nome]
		for i in n:
			var caminho := "res://assets/sons/%s.ogg" % nome if n == 1 else "res://assets/sons/%s_%d.ogg" % [nome, i + 1]
			if ResourceLoader.exists(caminho):
				l.append(load(caminho))
		if not l.is_empty():
			gravados[nome] = l


func _stream(nome: String) -> AudioStream:
	if gravados.has(nome):
		var l: Array = gravados[nome]
		# a mesma gravação não sai duas vezes seguidas
		var i := randi() % l.size()
		if l.size() > 1 and i == int(_ultima.get(nome, -1)):
			i = (i + 1) % l.size()
		_ultima[nome] = i
		return l[i]
	return sounds.get(nome)


## O som gravado `nome` para tocar em laço (cópia: o original segue tocando uma vez só); null se não existe.
func em_laco(nome: String) -> AudioStream:
	if not gravados.has(nome):
		return null
	var st: AudioStream = gravados[nome][0].duplicate()
	if "loop" in st:
		st.loop = true
	return st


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


## Nós dos dedos na madeira, uma batida em cada tempo (s).
func _batidas(tempos: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for t in tempos:
		var toque := PackedFloat32Array()
		toque.resize(int(float(t) * RATE))
		toque.append_array(_mix(_tone(0.13, 260.0, 190.0, 0.03, 0.7), _noise(0.08, 2200.0, 0.001, 0.015, 0.4)))
		out = _mix(out, toque)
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
	# interface: passar por um botão e ganhar um item
	sounds["passar"] = _to_stream(_mix(_tone(0.07, 760.0, 620.0, 0.018, 0.4), _noise(0.05, 2600.0, 0.002, 0.012, 0.25)))
	sounds["ganhou"] = _to_stream(_mix(_bell(1.1, 660.0, 0.22), _tone(0.5, 990.0, 1320.0, 0.16, 0.2)))
	sounds["cuspe"] = _to_stream(_noise(0.25, 1500.0, 0.01, 0.07, 0.5))
	sounds["habilidade"] = _to_stream(_mix(_tone(0.6, 120.0, 40.0, 0.2, 0.9), _bell(0.6, 440.0, 0.15)))
	# chuva na vila: fogo que se apaga e que pega, portas das casas e o arco dos vigias
	sounds["chiado"] = _to_stream(_mix(_noise(1.5, 6500.0, 0.02, 0.38, 0.3), _noise(1.2, 1300.0, 0.05, 0.25, 0.35)))
	sounds["acende"] = _to_stream(_mix(_noise(1.0, 650.0, 0.07, 0.26, 0.9), _noise(0.5, 5000.0, 0.01, 0.09, 0.18)))
	sounds["flecha_fogo"] = _to_stream(_noise(0.8, 1500.0, 0.18, 0.2, 0.55))
	sounds["arco_puxa"] = _to_stream(_mix(_tone(0.4, 95.0, 170.0, 0.2, 0.16, true), _noise(0.4, 900.0, 0.15, 0.15, 0.2)))
	sounds["arco_solta"] = _to_stream(_mix(_tone(0.3, 190.0, 125.0, 0.06, 0.7), _noise(0.16, 3800.0, 0.002, 0.03, 0.45)))
	sounds["porta_abre"] = _to_stream(_mix(_tone(0.5, 150.0, 260.0, 0.2, 0.12, true), _noise(0.5, 700.0, 0.1, 0.2, 0.3)))
	sounds["porta_fecha"] = _to_stream(_mix(_tone(0.22, 130.0, 80.0, 0.05, 0.8), _noise(0.2, 1500.0, 0.001, 0.04, 0.5)))
	sounds["bate_porta"] = _to_stream(_batidas([0.0, 0.17, 0.34]))


# ---------------------------------------------------------------- som

## Toca um som pelo nome. pitch_var dá uma variação leve para não soar repetitivo.
func play(sound_name: String, volume_db: float = 0.0, pitch_var: float = 0.08, pitch: float = 1.0) -> void:
	if sound_name == "clique":
		quadro_do_clique = Engine.get_process_frames()
	var st := _stream(sound_name)
	if st == null:
		return
	# uma voz livre; só com todas ocupadas é que a da vez se cala: o som comprido de uma Suprema não some no meio do combo
	var p := players[next_voice]
	for i in VOICES:
		if not players[(next_voice + i) % VOICES].playing:
			p = players[(next_voice + i) % VOICES]
			break
	next_voice = (next_voice + 1) % VOICES
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
	p.play()
	if CAMADAS.has(sound_name):
		var c: Array = CAMADAS[sound_name]
		play(String(c[0]), volume_db + float(c[1]), pitch_var, float(c[2]))


## Som no mundo: soa mais baixo longe da câmera e vem do lado certo (passos dos outros, portões, monstros).
func play_em(sound_name: String, pos: Vector3, volume_db: float = 0.0, pitch_var: float = 0.08, pitch: float = 1.0) -> void:
	next_3d = (next_3d + 1) % VOZES_3D
	_tocar_em(players_3d, VOZES_3D, next_3d, 7.0, 55.0, sound_name, pos, volume_db, pitch_var, pitch)


## Som do que um jogador faz. A distância conta do personagem deste computador, e não da câmera, que fica a uns 18 m dele e
## tirava 8 dB e os agudos das habilidades: elas soavam mais fracas que um golpe comum. A mais de PERTO, soa no mundo.
const PERTO := 14.0
func play_perto(sound_name: String, pos: Vector3, volume_db: float = 0.0, pitch_var: float = 0.08, pitch: float = 1.0) -> void:
	var root := _scene()
	var eu = root.get("player") if root != null else null
	var d: float = eu.global_position.distance_to(pos) if is_instance_valid(eu) and eu is Node3D and eu.is_inside_tree() else 0.0
	if d > PERTO:
		play_em(sound_name, pos, volume_db + 5.0, pitch_var, pitch)  # na distância da câmera ele perde uns 8 dB
	else:
		play(sound_name, volume_db - linear_to_db(maxf(d, 7.0) / 7.0), pitch_var, pitch)


## Som de um colosso: o mesmo que play_em, com alcance de quem tem dez metros de altura (perto dele a câmera fica a uns 30 m).
func play_colosso(sound_name: String, pos: Vector3, volume_db: float = 0.0, pitch_var: float = 0.05, pitch: float = 1.0) -> void:
	next_colosso = (next_colosso + 1) % VOZES_COLOSSO
	_tocar_em(players_colosso, VOZES_COLOSSO, next_colosso, 26.0, 170.0, sound_name, pos, volume_db, pitch_var, pitch)


## Toca numa voz do grupo `vozes`, a partir da `qual`. `unidade`: distância (m) em que o som ainda está inteiro; `alcance`: onde ele some.
func _tocar_em(vozes: Array[AudioStreamPlayer3D], quantas: int, qual: int, unidade: float, alcance: float, sound_name: String, pos: Vector3, volume_db: float, pitch_var: float, pitch: float) -> void:
	var st := _stream(sound_name)
	var root := _scene()
	if st == null or root == null or not root is Node3D:
		return
	if vozes.is_empty() or not is_instance_valid(vozes[0]) or vozes[0].get_parent() != root:
		vozes.clear()
		for i in quantas:
			var a := AudioStreamPlayer3D.new()
			a.unit_size = unidade
			a.max_distance = alcance
			a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
			root.add_child(a)
			vozes.append(a)
	# uma voz livre; só com todas ocupadas é que uma (a da vez) se cala para esta tocar
	var p := vozes[qual]
	for i in quantas:
		if not vozes[(qual + i) % quantas].playing:
			p = vozes[(qual + i) % quantas]
			break
	p.global_position = pos
	p.stream = st
	p.volume_db = volume_db
	p.pitch_scale = pitch * (1.0 + randf_range(-pitch_var, pitch_var))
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
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	# brasa/faísca (cor viva e clara) vira ponto de luz macio; o resto é lasca de pedra ou madeira
	var acesa := maxf(color.r, maxf(color.g, color.b)) > 0.8
	if size >= 0.2:
		# fumaça: bolinhas macias viradas para a câmera (antes eram cubos, que pareciam pixels quebrados)
		var q := QuadMesh.new()
		q.size = Vector2(size, size) * 2.2
		m.albedo_texture = _textura_macia()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		q.material = m
		p.mesh = q
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.6
		p.angle_min = 0.0
		p.angle_max = 360.0
	elif acesa:
		var qb := QuadMesh.new()
		qb.size = Vector2.ONE * size * 2.6
		m.albedo_texture = _textura_macia()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.disable_fog = true
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		qb.material = m
		p.mesh = qb
		p.scale_amount_min = 0.4
		p.scale_amount_curve = _murchar()
	else:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		m.roughness = 1.0
		p.mesh = _lasca(size, m)
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.5
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = ramp
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	get_tree().create_timer(life + 0.5).timeout.connect(p.queue_free)


## Halo e rastro de gotas acesas presos a um projétil; somem com ele.
func rastro_cuspe(bola: Node3D, cor: Color) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.disable_fog = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _textura_macia()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.42
	q.material = m
	var p := CPUParticles3D.new()
	p.mesh = q
	p.amount = 14
	p.lifetime = 0.32
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, -2.0, 0)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.1
	p.scale_amount_curve = _murchar()
	p.color = Color(cor.r, cor.g, cor.b, 0.6)
	bola.add_child(p)
	var halo := MeshInstance3D.new()
	var qh := QuadMesh.new()
	qh.size = Vector2.ONE * 1.0
	var mh := m.duplicate() as StandardMaterial3D
	mh.vertex_color_use_as_albedo = false
	mh.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mh.albedo_color = Color(cor.r, cor.g, cor.b, 0.55)
	qh.material = mh
	halo.mesh = qh
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bola.add_child(halo)


## Lasca de pedra ou madeira: caco facetado, torto e com ponta (no lugar do cubo).
func _lasca(tam: float, m: Material) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.radial_segments = 4
	c.rings = 0
	c.top_radius = tam * 0.12
	c.bottom_radius = tam * 0.55
	c.height = tam * 1.7
	c.material = m
	return c


var _curva_murchar: Curve


## A faísca encolhe até sumir.
func _murchar() -> Curve:
	if _curva_murchar == null:
		_curva_murchar = Curve.new()
		_curva_murchar.add_point(Vector2(0.0, 1.0))
		_curva_murchar.add_point(Vector2(1.0, 0.15))
	return _curva_murchar


var _macia: GradientTexture2D


func _textura_macia() -> GradientTexture2D:
	if _macia != null:
		return _macia
	_macia = GradientTexture2D.new()
	_macia.fill = GradientTexture2D.FILL_RADIAL
	_macia.fill_from = Vector2(0.5, 0.5)
	_macia.fill_to = Vector2(1.0, 0.5)
	_macia.width = 64
	_macia.height = 64
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.5, Color(1, 1, 1, 0.55))
	_macia.gradient = g
	return _macia


func smoke(pos: Vector3, scale_factor: float = 1.0) -> void:
	burst(pos, Color(0.25, 0.23, 0.28, 0.9), int(16 * scale_factor), 2.5 * scale_factor, 0.35 * scale_factor, 0.9, 1.5)
	burst(pos, Color(1.0, 0.5, 0.15), int(6 * scale_factor), 4.0, 0.1, 0.6, -6.0)


## Brasas subindo sem parar (para o sino e a forja).
func embers(parent: Node3D, offset: Vector3, radius: float = 0.6, amount: int = 14) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 2.2
	p.add_to_group("particulas_fixas")  # para quando está fora da tela (particulas_fixas.gd)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = radius
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, 0.3, 0)
	# uma brasa tem uns 4 pixels na tela: com a malha padrão eram 4 mil triângulos em cada uma
	var mesh := SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	mesh.radial_segments = 8
	mesh.rings = 4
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
	p.add_to_group("brasas_no_ar")  # as da vila se apagam na chuva (fogos_vila.gd)
	parent.add_child(p)
	return p


var _mat_fogo: ShaderMaterial = null
var _malha_fogo: QuadMesh = null
## Materiais de fogo de outras cores (chave = cor em texto).
var _mats_fogo_cor := {}


## Malha e material da chama, para quem monta muitas de uma vez (fogo_no_mapa.gd): [malha, material].
func chama() -> Array:
	if _mat_fogo == null:
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.frequency = 0.022
		fn.fractal_octaves = 3
		var t := NoiseTexture2D.new()
		t.width = 256
		t.height = 256
		t.seamless = true
		t.generate_mipmaps = true
		t.noise = fn
		_mat_fogo = ShaderMaterial.new()
		_mat_fogo.shader = load("res://scripts/fogo.gdshader")
		_mat_fogo.set_shader_parameter("ruido", t)
		_malha_fogo = QuadMesh.new()
		_malha_fogo.size = Vector2(1.0, 1.0)
		_malha_fogo.center_offset = Vector3(0, 0.5, 0)
	return [_malha_fogo, _mat_fogo]


## Baforada macia virada para a câmera (fumaça de incêndio, vapor), com `tam` metros.
func malha_fumaca(tam: float, cor: Color) -> QuadMesh:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = load("res://assets/efeitos/fx_fumaca.png") if ResourceLoader.exists("res://assets/efeitos/fx_fumaca.png") else _textura_macia()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true  # sem isto a baforada não cresce e as que ainda não nasceram aparecem paradas
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = m
	return q


func curva_cresce(de: float, ate: float) -> Curve:
	var c := Curve.new()
	c.max_value = maxf(ate, 1.0)
	c.add_point(Vector2(0, de))
	c.add_point(Vector2(1, ate))
	return c


## Aparece depressa e some no fim.
func rampa_some(alfa: float) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.add_point(0.18, Color(1, 1, 1, alfa))
	g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0))
	return g


## Chama acesa e animada (fogo.gdshader) em `parent`: braseiros, tochas, fogueiras, forja.
## `tam` = altura da chama em metros. `luz` acende uma luz que tremula junto (alcance `alcance`).
## Todas as chamas dividem o mesmo material e a mesma malha (o movimento é do shader).
func fogo(parent: Node3D, offset: Vector3, tam: float = 0.8, luz: bool = false, alcance: float = 6.0, cor: Color = Color(1.0, 0.5, 0.15)) -> Node3D:
	if parent == null or not is_instance_valid(parent):
		return null
	chama()
	var mat := _mat_fogo
	if cor.b > cor.r:
		var chave := cor.to_html(false)
		if not _mats_fogo_cor.has(chave):
			var m2 := _mat_fogo.duplicate() as ShaderMaterial
			m2.set_shader_parameter("tinta", Vector3(cor.r, cor.g, cor.b))
			m2.set_shader_parameter("troca", 1.0)
			_mats_fogo_cor[chave] = m2
		mat = _mats_fogo_cor[chave]
	var raiz := Node3D.new()
	raiz.name = "Fogo"
	raiz.position = offset
	raiz.add_to_group("chamas")
	parent.add_child(raiz)
	var mi := MeshInstance3D.new()
	mi.mesh = _malha_fogo
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# afunda um tiquinho no braseiro
	mi.position = Vector3(0, -tam * 0.12, 0)
	mi.scale = Vector3(tam * 0.85, tam, 1.0)
	mi.extra_cull_margin = tam
	raiz.add_child(mi)
	if luz:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.58, 0.25)
		l.light_energy = 1.4
		l.omni_range = alcance
		l.position = Vector3(0, tam * 0.5, 0)
		l.set_script(_TremeLuz)
		raiz.add_child(l)
	return raiz


## Luz de fogo que tremula (energia sobe e desce devagar, cada uma num ritmo).
const _TremeLuz = preload("res://scripts/luz_fogo.gd")


var _textos_recentes: Array = []


## Texto que sobe e some (material coletado, brasa ganha).
func float_text(pos: Vector3, text: String, color: Color = Color(1, 0.9, 0.6)) -> void:
	if Rede.host() and not Rede.convidados().is_empty():
		Rede.a_todos(&"texto_flutuante", [pos, text, color])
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
	load("res://scripts/tema.gd").vestir_label3d(l, false)
	root.add_child(l)
	# textos que nascem juntos no mesmo lugar sobem em fila, um acima do outro (antes se embolavam)
	var agora := Time.get_ticks_msec() / 1000.0
	var fila := 0
	for r in _textos_recentes:
		if agora - float(r[1]) < 0.7 and Vector2(pos.x - r[0].x, pos.z - r[0].z).length() < 2.0:
			fila += 1
	_textos_recentes = _textos_recentes.filter(func(r): return agora - float(r[1]) < 0.7)
	_textos_recentes.append([pos, agora])
	l.global_position = pos + Vector3(randf_range(-0.15, 0.15), 1.8 + 0.55 * fila, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.4, 0), 0.9)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.8).set_delay(0.3)  # senão a letra some e fica o contorno
	tw.tween_callback(l.queue_free)


# ---------------------------------------------------------------- impacto

var _numeros_recentes: Array = []


## Número de dano que pula do alvo (só na tela de quem vê; não vai pela rede).
func numero(pos: Vector3, valor: float, forte: bool = false, eficacia: int = 0, cor: Color = Color.WHITE, nota: String = "") -> void:
	if not bool(Game.settings.get("numeros", true)):
		return
	var root := _scene()
	if root == null or not root is Node3D:
		return
	var l := Label3D.new()
	l.text = str(int(round(valor)))
	l.modulate = Color(1.0, 0.85, 0.35) if forte else Color(1.0, 0.97, 0.9)
	l.font_size = 52 if forte else 36
	if eficacia > 0:
		l.modulate = cor.lightened(0.15)
		l.font_size = 60 if forte else 46
	elif eficacia < 0:
		l.modulate = Color(0.66, 0.64, 0.62)
		l.font_size = 40 if forte else 30
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.outline_size = 12
	l.pixel_size = 0.01
	l.font = load("res://scripts/tema.gd").fonte(true, 700)
	l.outline_modulate = Color(0.25, 0.08, 0.02)
	root.add_child(l)
	# números que saem juntos ficam em faixas: um de cada lado do alvo (o meio é da barra de vida), e os
	# seguintes mais para fora e mais alto. Antes o lado era sorteado e "120" e "78" viravam "12078"
	var agora := Time.get_ticks_msec() / 1000.0
	_numeros_recentes = _numeros_recentes.filter(func(r): return agora - float(r[1]) < 0.55)
	var ocupadas := {}
	for r in _numeros_recentes:
		if Vector2(pos.x - r[0].x, pos.z - r[0].z).length() < 3.2:
			ocupadas[int(r[2])] = true
	var faixa := 0
	while ocupadas.has(faixa):
		faixa += 1
	_numeros_recentes.append([pos, agora, faixa])
	var lado := (0.95 + 0.25 * (faixa / 2 % 2)) * (1.0 if faixa % 2 == 0 else -1.0)
	l.global_position = pos + Vector3(lado, 1.3 + 0.62 * (faixa / 2), 0)
	l.scale = Vector3.ONE * 1.6
	if nota != "":
		var n := l.duplicate() as Label3D
		n.text = nota
		n.font_size = 26
		n.position = Vector3.ZERO
		n.scale = Vector3.ONE
		n.offset = Vector2(0, 40)
		l.add_child(n)
		var tn := n.create_tween().set_parallel()
		tn.tween_property(n, "modulate:a", 0.0, 0.3).set_delay(0.4)
		tn.tween_property(n, "outline_modulate:a", 0.0, 0.25).set_delay(0.4)
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.12)
	tw.parallel().tween_property(l, "global_position", l.global_position + Vector3(lado * 0.35, 0.9, 0), 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(0.4)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.25).set_delay(0.4)
	tw.tween_callback(l.queue_free)


## Faíscas do golpe no ponto do acerto, saindo para longe de quem bateu.
func faiscas(pos: Vector3, de: Vector3, cor: Color = Color(1.0, 0.8, 0.45), forte: bool = false) -> void:
	var root := _scene()
	if root == null or not root is Node3D:
		return
	var dir := pos - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.UP
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = 18 if forte else 10
	p.lifetime = 0.28
	p.explosiveness = 1.0
	p.direction = dir + Vector3(0, 0.4, 0)
	p.spread = 35.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 11.0 if forte else 8.0
	p.gravity = Vector3(0, -14, 0)
	# risco fino no sentido do voo (align_y): cápsula de 0,3 m que afina, no lugar da barrinha quadrada
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.016
	mesh.height = 0.32
	mesh.radial_segments = 5
	mesh.rings = 1
	p.scale_amount_curve = _murchar()
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 3.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = m
	p.mesh = mesh
	p.particle_flag_align_y = true
	root.add_child(p)
	p.global_position = pos
	p.emitting = true
	# clarão curto
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = 2.5 if forte else 1.4
	luz.omni_range = 3.5
	root.add_child(luz)
	luz.global_position = pos + Vector3(0, 0.3, 0)
	var tw := luz.create_tween()
	tw.tween_property(luz, "light_energy", 0.0, 0.12)
	tw.tween_callback(luz.queue_free)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)


## Pausa no acerto: congela a animação de quem bate e de quem apanha por um instante
## (não mexe no tempo do jogo, então vale no coop).
func pausa_acerto(nos: Array, segundos: float) -> void:
	for n in nos:
		if n == null or not is_instance_valid(n):
			continue
		for ap in n.find_children("*", "AnimationPlayer", true, false):
			ap.speed_scale = 0.0
			# ligado ao próprio AnimationPlayer: se o monstro sumir antes, a ligação some junto (sem lambda com nó solto)
			get_tree().create_timer(segundos, true, false, true).timeout.connect(ap.set.bind("speed_scale", 1.0))


# ---------------------------------------------------------------- câmera

var _abafador: AudioEffectLowPassFilter
var _abafando: Tween


## O mundo inteiro fica abafado, como debaixo d'água, para quem está a menos de `alcance` m de `pos`: fecha em `sobe` s,
## segura `fica` s e abre em `some` s.
func abafar(pos: Vector3, sobe: float, fica: float, some: float, alcance: float = 34.0) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null and cam.global_position.distance_to(pos) > alcance + 14.0:
		return
	var bus := AudioServer.get_bus_index("Master")
	if _abafador == null:
		_abafador = AudioEffectLowPassFilter.new()
		_abafador.cutoff_hz = 18000.0
		_abafador.resonance = 0.35
		AudioServer.add_bus_effect(bus, _abafador, 0)
	AudioServer.set_bus_effect_enabled(bus, 0, true)
	if _abafando != null:
		_abafando.kill()
	_abafando = create_tween()
	# em oitavas: assim o ouvido sente fechar por igual
	var oitava := func(k: float) -> void: _abafador.cutoff_hz = pow(2.0, k)
	_abafando.tween_method(oitava, log(_abafador.cutoff_hz) / log(2.0), 8.2, maxf(0.05, sobe)).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_abafando.tween_interval(fica)
	_abafando.tween_method(oitava, 8.2, 14.1, maxf(0.05, some)).set_ease(Tween.EASE_IN)
	_abafando.tween_callback(func() -> void: AudioServer.set_bus_effect_enabled(bus, 0, false))


## Tremor de câmera (e vibração do controle): 0.2 leve, 0.5 forte, 1.0 máximo.
func shake(amount: float) -> void:
	entrada.vibrar(amount)
	if not bool(Game.settings["tremor"]):
		return
	trauma = minf(1.0, trauma + amount)


## Um tranco só da câmera, para o lado `para` do mundo (`forca` 0 a 1); volta sozinho em ~0,3 s.
func tranco(para: Vector3, forca: float) -> void:
	entrada.vibrar(forca * 0.6)
	if bool(Game.settings["tremor"]):
		_tranco = (_tranco + Vector2(para.x, -para.z) * 0.9 * forca).limit_length(1.2)


## Câmera lenta curta: `dura` segundos de relógio parada em `escala` e outros tantos voltando. Só para quem joga
## sozinho: em grupo o tempo é de todos.
func camera_lenta(escala: float, dura: float) -> void:
	if not Rede.solo() or (_lenta != null and _lenta.is_running()):
		return
	var normal := Engine.time_scale
	Engine.time_scale = normal * escala
	_lenta = create_tween().set_ignore_time_scale()
	_lenta.tween_interval(dura)
	_lenta.tween_method(func(k: float) -> void: Engine.time_scale = normal * k, escala, 1.0, dura)


func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	trauma = maxf(0.0, trauma - delta * 1.8)
	shake_time += delta * 40.0
	_tranco *= exp(-9.0 * delta)
	var power := trauma * trauma
	cam.h_offset = sin(shake_time * 1.3) * 0.5 * power + _tranco.x
	cam.v_offset = cos(shake_time * 1.7) * 0.5 * power + _tranco.y
