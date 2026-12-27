## Vídeo e conferência dos mascotes (scripts/mascote_corpo.gd) sem montar a partida: um morro, uma ponte e um dono de
## mentira que para, anda, corre em curva, sobe a ladeira, atravessa a ponte e para de novo.
## Vídeo (tela ou xvfb): godot --path . --write-movie saida.avi --fixed-fps 30 --resolution 960x540 \
##   res://tests/video_mascotes.tscn -- [perto|jogo] ruina silencio
## "curto" filma só parado, andando e correndo na ladeira. Conferência (sem tela): godot --headless --fixed-fps 60 --path . res://tests/video_mascotes.tscn -- conferir
extends Node3D

const Mascotes = preload("res://scripts/mascotes.gd")
const MascoteCorpo = preload("res://scripts/mascote_corpo.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const NaturezaViva = preload("res://scripts/natureza_viva.gd")
const Util = preload("res://scripts/util.gd")

## Trecho: [segundos, velocidade, giro em rad/s]
const ROTEIRO := [[2.5, 0.0, 0.0], [3.0, 2.4, 0.0], [2.0, 5.5, 0.0], [2.5, 5.5, 1.1], [2.0, 5.5, -1.2], [2.5, 3.0, 0.0], [12.0, 0.0, 0.0]]
const CURTO := [[1.0, 0.0, 0.0], [2.0, 2.4, 0.3], [3.0, 5.5, 0.35], [2.5, 0.0, 0.0]]
const PONTE := Rect2(-3.0, -46.0, 6.0, 14.0)
const PONTE_Y := 2.6
## Lago (só na conferência): centro, raio e altura da água.
const LAGO := Vector3(0, 0, 80)
const LAGO_RAIO := 8.0
const LAGO_NIVEL := -0.12
## Na terra plana em volta do lago (só na conferência): uma pedra de 1 m e um muro alto e estreito.
const PEDRA := Vector3(12.0, 1.1, 80.0)
const MURO := Rect2(-4.0, 92.2, 8.0, 1.6)
const MURO_Y := 5.0


class Chao:
	var pronto := true

	func altura_malha(p: Vector3) -> float:
		var d := Util.flat_dist(p, LAGO)
		if d < LAGO_RAIO + 10.0:
			return -1.1 * (1.0 - smoothstep(LAGO_RAIO - 2.6, LAGO_RAIO, d))
		var vale := -4.0 * smoothstep(-31.0, -34.0, p.z) * smoothstep(-47.0, -44.0, p.z)
		return 1.3 * sin(p.x * 0.35) * cos(p.z * 0.28) + 2.6 * smoothstep(-14.0, -30.0, p.z) + vale

	func nivel_lago(_i: int) -> float:
		return LAGO_NIVEL


class Clima:
	var estado_lago := "agua"
	var gelo := 0.0
	var seca := 0.0


class Fenda:
	var la := false

	func dentro(_p: Vector3) -> bool:
		return la


class Dono extends Node3D:
	var facing := Vector3(0, 0, -1)
	var peer_id := 1
	var mascote := ""
	var montado := false


var relevo := Chao.new()
var masmorra := Fenda.new()
var clima := Clima.new()
var lagos := [[LAGO, LAGO_RAIO]]
var natureza := NaturezaViva.new()
var is_night := false
var dono := Dono.new()
var masc: Node3D
var cam := Camera3D.new()
var rotulo := Label.new()
var perto := true
var roteiro := ROTEIRO
var _cam_giro := 0.6
var _erros: Array[String] = []


func no_lobby() -> bool:
	return false


func chao(p: Vector3) -> float:
	if PONTE.has_point(Vector2(p.x, p.z)):
		return maxf(PONTE_Y, relevo.altura_malha(p))
	return relevo.altura_malha(p)


func _ready() -> void:
	Game.settings["qualidade"] = "alta"
	natureza.main = self
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.45, 0.52, 0.58)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.8, 0.85, 0.95)
	amb.environment.ambient_light_energy = 0.42
	amb.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	amb.environment.glow_enabled = true
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-50, -40, 0)
	sol.light_energy = 0.75
	sol.shadow_enabled = true
	add_child(sol)
	_montar_chao()
	var corpo := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.28
	cap.height = 1.75
	corpo.mesh = cap
	corpo.position.y = 0.88
	dono.add_child(corpo)
	add_child(dono)
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	rotulo.position = Vector2(28, 20)
	rotulo.add_theme_font_size_override("font_size", 26)
	rotulo.add_theme_constant_override("outline_size", 6)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	add_child(rotulo)
	_rodar.call_deferred()


func _montar_chao() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for area in [Rect2i(-60, -120, 120, 180), Rect2i(-36, 124, 72, 72)]:
		for iz in range(area.position.y, area.end.y):
			for ix in range(area.position.x, area.end.x):
				for d in [[0, 0], [1, 0], [0, 1], [1, 0], [1, 1], [0, 1]]:
					var p := Vector3((ix + d[0]) * 0.5, 0, (iz + d[1]) * 0.5)
					p.y = relevo.altura_malha(p)
					st.add_vertex(p)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sh := Shader.new()
	sh.code = "shader_type spatial; varying vec3 w; void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;} void fragment(){vec2 g=floor(w.xz/0.5); float k=mod(g.x+g.y,2.0); ALBEDO=mix(vec3(0.16,0.17,0.13),vec3(0.21,0.22,0.17),k); ROUGHNESS=1.0;}"
	mi.material_override = ShaderMaterial.new()
	mi.material_override.shader = sh
	add_child(mi)
	mi.create_trimesh_collision()
	_bloco(Vector3(PONTE.get_center().x, PONTE_Y, PONTE.get_center().y), Vector3(PONTE.size.x, 0.2, PONTE.size.y))
	_bloco(PEDRA, Vector3(1.0, PEDRA.y, 1.0))
	_bloco(Vector3(MURO.get_center().x, MURO_Y, MURO.get_center().y), Vector3(MURO.size.x, MURO_Y, MURO.size.y))


## Caixa que segura quem anda, com o tampo em `topo`.
func _bloco(topo: Vector3, tamanho: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = tamanho
	mi.mesh = bx
	mi.position = topo - Vector3(0, tamanho.y * 0.5, 0)
	add_child(mi)
	mi.create_convex_collision()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	await get_tree().physics_frame
	await get_tree().physics_frame
	if a.has("conferir"):
		for id in Mascotes.MASCOTES:
			await _conferir(id)
			await _conferir_lago(id)
			await _conferir_alto(id)
		natureza.free()
		print("MASCOTES OK" if _erros.is_empty() else "MASCOTES COM ERRO: %s" % ", ".join(_erros))
		get_tree().quit(0 if _erros.is_empty() else 1)
		return
	for id in a:
		if id == "perto" or id == "jogo":
			perto = id == "perto"
		elif id == "curto":
			roteiro = CURTO
		else:
			await _passear(id, func(_t): pass)
	get_tree().quit()


## Leva o dono pelo roteiro com o mascote atrás; `cada` recebe o tempo a cada quadro.
func _passear(id: String, cada: Callable) -> void:
	dono.position = Vector3(0, 0, 4)
	dono.position.y = chao(dono.position)
	dono.facing = Vector3(0, 0, -1)
	masc = MascoteCorpo.criar(self, id, Mascotes.MASCOTES[id], 0.75)
	masc.aparecer(dono)
	rotulo.text = Mascotes.MASCOTES[id]["nome"]
	var t := 0.0
	for trecho in roteiro:
		var resta: float = trecho[0]
		while resta > 0.0:
			await get_tree().process_frame
			var delta := get_process_delta_time()
			resta -= delta
			t += delta
			dono.facing = dono.facing.rotated(Vector3.UP, float(trecho[2]) * delta)
			dono.position += dono.facing * float(trecho[1]) * delta
			dono.position.y = chao(dono.position)
			masc.seguir(dono, delta)
			_filmar(delta)
			cada.call(t)
	masc.queue_free()
	masc = null


func _filmar(delta: float) -> void:
	if perto:
		_cam_giro += delta * 0.12
		var foco := masc.global_position + Vector3(0, 0.4, 0)
		cam.position = cam.position.lerp(foco + Vector3(sin(_cam_giro) * 2.6, 1.0, -cos(_cam_giro) * 2.6 * 0.8), 1.0 if cam.position == Vector3.ZERO else minf(1.0, delta * 12.0))
		cam.look_at(foco)
	else:
		cam.position = dono.position + Vector3(0, 9.0, 8.0)
		cam.look_at(dono.position + Vector3(0, 0.6, 0))


func _erro(id: String, texto: String) -> void:
	_erros.append("%s: %s" % [id, texto])
	print("ERRO ", _erros[-1])


## Com esqueleto e passo de verdade, sem flutuar nem afundar, perto do dono e sem tremer.
func _conferir(id: String) -> void:
	var voa: bool = float(Mascotes.MASCOTES[id].get("voa", 0.0)) > 0.0
	var m := {"longe": 0.0, "fora": 0.0, "baixo": INF, "trocas": 0, "antes": "", "correu": false, "luz_dia": false, "luz": 0.0}
	await _passear(id, func(t: float):
		m["luz_dia"] = m["luz_dia"] or (not is_night and masc._luz.visible)
		is_night = t > 22.0
		m["luz"] = masc._luz.light_energy
		m["longe"] = maxf(m["longe"], Util.flat_dist(masc.global_position, dono.global_position))
		var p := masc.global_position
		var folga := p.y - chao(p)
		if voa:
			m["baixo"] = minf(m["baixo"], folga)
		elif PONTE.grow(-1.0).has_point(Vector2(p.x, p.z)) or not PONTE.grow(1.5).has_point(Vector2(p.x, p.z)):
			m["fora"] = maxf(m["fora"], absf(folga))
		var ap: AnimationPlayer = masc.modelo._ap if masc.modelo is InimigoTripo else null
		if ap != null:
			if ap.current_animation != m["antes"]:
				m["trocas"] += 1
				m["antes"] = ap.current_animation
			m["correu"] = m["correu"] or ap.current_animation == "correr"
		if t > 14.6 and t < 14.7 and not voa and Util.flat_dist(p, dono.global_position) > 3.6:
			m["longe"] = 99.0)
	is_night = false
	var d: Dictionary = InimigoTripo.dados("masc_" + id)
	var tem_ap: bool = m["antes"] != ""
	print("%-9s longe %.1f  fora do chão %.2f  voo mínimo %.2f  trocas %d  correu %s" % [id, m["longe"], m["fora"], m["baixo"] if voa else 0.0, m["trocas"], m["correu"]])
	if not tem_ap:
		_erro(id, "sem esqueleto")
	if m["luz_dia"] or float(m["luz"]) < 0.5:
		_erro(id, "luz da noite acesa de dia ou apagada à noite (%.2f)" % m["luz"])
	if float(m["longe"]) > 6.0:
		_erro(id, "ficou %.1f m para trás" % m["longe"])
	if float(m["fora"]) > 0.25:
		_erro(id, "%.2f m fora do chão" % m["fora"])
	if voa and float(m["baixo"]) < 0.7:
		_erro(id, "voou a %.2f m do chão" % m["baixo"])
	if int(m["trocas"]) > 22:
		_erro(id, "pisca entre animações (%d trocas)" % m["trocas"])
	if tem_ap and not voa and not d.has("marcha"):
		_erro(id, "sem a velocidade da passada")


## Dono andando pela beira do lago, com o mascote do lado de dentro: na água ele boia, no gelo anda em cima, no leito seco pisa.
func _conferir_lago(id: String) -> void:
	var voa: bool = float(Mascotes.MASCOTES[id].get("voa", 0.0)) > 0.0
	for estado in ["agua", "gelo", "seco"]:
		clima.estado_lago = estado
		clima.seca = 1.0 if estado == "seco" else 0.0
		var a := 0.0
		masc = MascoteCorpo.criar(self, id, Mascotes.MASCOTES[id], 0.75)
		var baixo := INF
		var alto := -INF
		var dentro := 0.0
		var t := 0.0
		while t < 5.0:
			await get_tree().process_frame
			var delta := get_process_delta_time()
			t += delta
			a += 2.4 / 7.2 * delta
			dono.position = LAGO + Vector3(cos(a), 0, sin(a)) * 7.2
			dono.position.y = LAGO_NIVEL if estado == "gelo" else relevo.altura_malha(dono.position)
			dono.facing = Vector3(-sin(a), 0, cos(a))
			if t == delta:
				masc.aparecer(dono)
			masc.seguir(dono, delta)
			if t > 2.0:
				var piso: float = relevo.altura_malha(masc.global_position) if estado == "seco" else LAGO_NIVEL
				dentro = maxf(dentro, LAGO_RAIO - Util.flat_dist(masc.global_position, LAGO))
				baixo = minf(baixo, masc.global_position.y - piso)
				alto = maxf(alto, masc.global_position.y - piso)
		print("%-9s lago %s: de %.2f a %.2f m do piso, %.1f m para dentro" % [id, estado, baixo, alto, dentro])
		if dentro < 1.5:
			_erro(id, "não chegou a entrar no lago (%.1f m)" % dentro)
		var fundo := -0.5 if estado == "agua" else -0.12
		if voa and baixo < 0.9 or not voa and (baixo < fundo or alto > 0.12):
			_erro(id, "no lago (%s) ficou de %.2f a %.2f m do piso" % [estado, baixo, alto])
		masc.queue_free()
		masc = null
	clima.estado_lago = "agua"
	clima.seca = 0.0


## Dono em cima de uma pedra (o mascote espera no chão) e de um muro alto e estreito, virando para fora no meio (o mascote fica
## em cima dele). Na Fenda, com o dono pulando, o mascote não pula junto.
func _conferir_alto(id: String) -> void:
	if float(Mascotes.MASCOTES[id].get("voa", 0.0)) > 0.0:
		return
	var saiu := {"pedra": 0.0, "muro": 0.0, "fenda": 0.0}
	for onde in saiu:
		masc = MascoteCorpo.criar(self, id, Mascotes.MASCOTES[id], 0.75)
		dono.position = {"pedra": PEDRA + Vector3(3, 0, 0), "muro": Vector3(MURO.position.x + 1.0, 0.0, MURO.end.y + 2.0), "fenda": Vector3(12, 0, 80)}[onde]
		dono.position.y = 0.0
		dono.facing = Vector3(-1, 0, 0) if onde == "pedra" else Vector3(1, 0, 0)
		masc.aparecer(dono)
		masmorra.la = onde == "fenda"
		var t := 0.0
		while t < 8.0:
			await get_tree().process_frame
			var delta := get_process_delta_time()
			t += delta
			var piso := 0.0
			match onde:
				"pedra":
					if t > 1.0:
						dono.position = PEDRA
				"muro":
					piso = MURO_Y
					if t > 1.0:
						dono.position = Vector3(minf(MURO.position.x + 1.0 + (t - 1.0) * 2.0, 1.0), MURO_Y, MURO.get_center().y)
					if t > 4.5:
						dono.facing = Vector3(0, 0, 1 if t < 6.5 else -1)
				"fenda":
					dono.position.y = 1.2 * absf(sin(t * 3.0))
			masc.seguir(dono, delta)
			if t > 3.0:
				var q := masc.global_position
				saiu[onde] = maxf(saiu[onde], absf(q.y - piso))
				if onde == "muro":
					# o corpo também tem de estar sobre o tampo, e não no ar ao lado dele
					var perto_dele := Vector2(q.x, q.z).clamp(MURO.position, MURO.end)
					saiu[onde] = maxf(saiu[onde], perto_dele.distance_to(Vector2(q.x, q.z)))
		masc.queue_free()
		masc = null
		masmorra.la = false
	print("%-9s fora do piso: pedra %.2f  muro %.2f  fenda %.2f" % [id, saiu["pedra"], saiu["muro"], saiu["fenda"]])
	for onde in saiu:
		if saiu[onde] > 0.1:
			_erro(id, "%s: %.2f m fora do piso" % [onde, saiu[onde]])
