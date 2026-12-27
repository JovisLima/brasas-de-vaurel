## A vila muda com a partida:
## - manhã depois de um colosso vencido: festa (bandeirinhas na praça, papel picado, todos dançam);
## - dia de colosso: ao entardecer fecham as janelas e trancam as portas (e os moradores correm para casa);
## - noite comum: as janelas acendem e vão apagando uma a uma;
## - portão estragado na noite: o Bento conserta um por dia, um pouco (o conserto pago continua valendo).
## O que precisa ser igual para todos fica em Game.unlocks ("festa:<dia>", "conserto:<dia>:<portão>:<hora>"),
## que já vai no salvamento e na rede. O resto sai da hora do dia.
extends Node3D

const Util = preload("res://scripts/util.gd")

## Janelas e porta de cada casa do Tripo, em fração do modelo (1 = largura): x, y, z, largura, altura, redonda.
const JANELAS := {
	"pequena": [[-0.141, 0.197, 0.309, 0.076, 0.082, 0.0]],
	"dupla": [[-0.13, 0.444, 0.15, 0.05, 0.062, 0.0], [0.155, 0.444, 0.15, 0.05, 0.062, 0.0], [-0.183, 0.155, 0.18, 0.044, 0.06, 0.0], [0.217, 0.155, 0.182, 0.044, 0.06, 0.0]],
	"comprida": [[-0.205, 0.104, 0.148, 0.054, 0.054, 1.0], [-0.03, 0.101, 0.149, 0.054, 0.054, 1.0], [0.2, 0.244, 0.249, 0.04, 0.04, 1.0]],
}
const PORTAS := {"pequena": [0.112, 0.115, 0.335, 0.15], "dupla": [0.035, 0.105, 0.215, 0.14], "comprida": [0.2, 0.065, 0.262, 0.09]}
## Boca da chaminé (x, y, z) onde sai a fumaça.
const CHAMINES := {"pequena": [0.092, 0.83, 0.0], "dupla": [0.145, 0.905, 0.0]}
## Hora do dia em que as velas acendem; e o conserto do Bento: quanto da vida volta por dia e em quantos segundos.
const ACENDE := 0.8
const CONSERTO_VIDA := 0.35
const CONSERTO_CAIDO := 0.2
const CONSERTO_TEMPO := 70.0
const CORES_FESTA := [Color(0.72, 0.24, 0.18), Color(0.9, 0.66, 0.26), Color(0.3, 0.45, 0.52), Color(0.88, 0.8, 0.64), Color(0.45, 0.5, 0.28)]
const MADEIRA := Color(0.31, 0.21, 0.13)

var main
## Portão que o Bento conserta hoje (índice no grupo "portoes"; -1 nenhum) e a partir de quando (s do dia).
var conserto := -1
var conserto_desde := 0.0
var casas: Array = []  # [{janelas: [{mat, folha}], tranca, luz, fumaca, ordem}]
var _feito := 0.0
var _dia_visto := -1
var _enfeites: Node3D
var _papel: CPUParticles3D
var _fecha := 0.0


func montar() -> void:
	name = "VilaViva"
	set_meta("relevo", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 5519
	for c in main.vila_arte.casas:
		if c["tipo"] != "banca":
			_casa(c, rng)
	_montar_enfeites(rng)


# ---------------------------------------------------------------- o que acontece hoje

func festa_hoje() -> bool:
	return Game.unlocks.has("festa:%d" % int(main.day)) and not main.preparo


## Vem colosso esta noite.
func medo_hoje() -> bool:
	return not main.preparo and String(main.chefe_da_noite(int(main.day))) != ""


## Anfitrião: um colosso caiu. A festa é na manhã seguinte.
func colosso_caiu() -> void:
	Game.unlocks["festa:%d" % (int(main.day) + (1 if main.is_night else 0))] = true


## Anfitrião, ao amanhecer: escolhe o portão mais estragado para o Bento. Se a vila ainda está sob ataque, só
## quando o último atacante cai, e a rota dele muda dali em diante (3 s de folga para chegar aos convidados).
func _escolher_conserto() -> void:
	for k in Game.unlocks.keys():
		if String(k).begins_with("conserto:"):
			Game.unlocks.erase(k)
	var portoes := get_tree().get_nodes_in_group("portoes")
	var pior := 0.98
	var qual := -1
	for i in portoes.size():
		var f: float = portoes[i].health / maxf(portoes[i].max_health, 1.0)
		if f < pior:
			pior = f
			qual = i
	if qual >= 0:
		var agora: float = main.duracao_dia() - main.phase_left
		Game.unlocks["conserto:%d:%d:%d" % [int(main.day), qual, 0 if agora < 3.0 else int(agora) + 3]] = true


func _ler_conserto() -> int:
	for k in Game.unlocks:
		if String(k).begins_with("conserto:"):
			var p := String(k).split(":")
			if int(p[1]) == int(main.day):
				conserto_desde = float(p[3]) if p.size() > 3 else 0.0
				return int(p[2])
	return -1


func _process(delta: float) -> void:
	if main == null or main.bell == null:
		return
	if not Rede.cliente() and main.state == "playing" and not main.preparo and not main.is_night and not main.vila_sob_ataque() \
			and _dia_visto != int(main.day):
		_dia_visto = int(main.day)
		_feito = 0.0
		_escolher_conserto()
	conserto = _ler_conserto()
	if conserto >= 0 and not Rede.cliente() and not main.is_night:
		_consertar(delta)
	_mudar_casas(delta)
	var festa: bool = festa_hoje() and not main.is_night and main.state == "playing"
	if _enfeites != null and _enfeites.visible != (festa or _forcar_festa):
		_enfeites.visible = festa or _forcar_festa
	if _papel != null:
		_papel.emitting = _enfeites.visible and (_forcar_festa or main.moradores.hora() < main.moradores.FESTA_ATE)


## Só para as fotos e testes.
var _forcar_festa := false


## A vida volta aos poucos enquanto o Bento trabalha. Portão caído fica de pé, fraco, no fim do serviço.
func _consertar(delta: float) -> void:
	var g = get_tree().get_nodes_in_group("portoes")[conserto]
	var no: Node3D = main.moradores.no_de("Bento") if main.moradores != null else null
	if no == null or _feito >= CONSERTO_TEMPO:
		return
	# só conta depois que ele chega (a posição vem da hora do dia, mesmo com o jogador na Fenda)
	if _feito <= 0.0 and Util.flat_dist(no.global_position, g.global_position) > 4.0:
		return
	# chovendo ele está em casa, e continua de onde parou quando a chuva passar
	if main.abrigo.cuida(no):
		return
	if g.em_cima() != null:
		return  # monstro nos escombros: espera ele sair
	_feito += delta
	if g.caido():
		if _feito >= CONSERTO_TEMPO:
			g.reerguer()
			g.health = g.max_health * CONSERTO_CAIDO
			main.aviso_para_todos("Bento Cardo pôs o %s de pé. Está fraco: reforce antes da noite." % g.nome, false)
	else:
		g.health = minf(g.health + g.max_health * CONSERTO_VIDA * delta / CONSERTO_TEMPO, g.max_health)


# ---------------------------------------------------------------- casas

func _casa(c: Dictionary, rng: RandomNumberGenerator) -> void:
	var tipo := String(c["tipo"])
	var t: Dictionary = main.vila_arte.TIPOS[tipo]
	var w := float(t["largura"])
	# o modelo é encaixado na planta: x e altura pela largura, z pelo fundo
	var ez: float = float(t["fundo"]) / {"pequena": 0.91, "dupla": 0.952, "comprida": 0.582}[tipo]
	var raiz := Node3D.new()
	add_child(raiz)
	raiz.position = c["pos"]
	raiz.rotation.y = float(c["giro"])
	var d := {"janelas": [], "ordem": rng.randf(), "tranca": null, "luz": null, "fumaca": null}
	for j in JANELAS[tipo]:
		var tam := Vector2(float(j[3]), float(j[4])) * w
		var pos := Vector3(float(j[0]) * w, float(j[1]) * w, float(j[2]) * ez)
		var q := QuadMesh.new()
		q.size = tam
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/janela_vila.gdshader")
		mat.set_shader_parameter("forma", float(j[5]))
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(0, 0, 0.02)
		mi.visible = false
		raiz.add_child(mi)
		# folhas de madeira: ficam abertas dos lados e fecham na frente do vidro
		var folhas: Array = []
		for s in [-1.0, 1.0]:
			var eixo := Node3D.new()
			raiz.add_child(eixo)
			eixo.position = pos + Vector3(s * tam.x * 0.6, 0, 0.06)
			var folha := Util.mesh(eixo, Util.box(Vector3(tam.x * 0.62, tam.y * 1.24, 0.035)), MADEIRA, Vector3(-s * tam.x * 0.31, 0, 0))
			folha.rotation.z = rng.randf_range(-0.02, 0.02)
			for y in [-0.36, 0.36]:
				Util.mesh(eixo, Util.box(Vector3(tam.x * 0.6, 0.05, 0.05)), MADEIRA.darkened(0.3), Vector3(-s * tam.x * 0.31, y * tam.y, 0.02))
			folhas.append([eixo, s])
		d["janelas"].append({"mi": mi, "mat": mat, "folhas": folhas})
	var p: Array = PORTAS[tipo]
	var tranca := Node3D.new()
	raiz.add_child(tranca)
	tranca.position = Vector3(float(p[0]) * w, float(p[1]) * w, float(p[2]) * ez + 0.04)
	for i in 2:
		var tabua := Util.mesh(tranca, Util.box(Vector3(float(p[3]) * w * 1.45, 0.13, 0.05)), MADEIRA.lightened(0.08 * i), Vector3(0, (float(i) - 0.5) * float(p[3]) * w * 0.7, 0.03 * i))
		tabua.rotation.z = 0.12 - 0.22 * i
	tranca.visible = false
	d["tranca"] = tranca
	var luz := OmniLight3D.new()
	luz.light_color = Color(1.0, 0.6, 0.28)
	luz.omni_range = 4.2
	luz.light_energy = 0.0
	luz.visible = false
	luz.position = Vector3(0, 1.3, float(p[2]) * ez + 0.9)
	raiz.add_child(luz)
	d["luz"] = luz
	if CHAMINES.has(tipo):
		var b: Array = CHAMINES[tipo]
		d["fumaca"] = _fumaca(raiz, Vector3(float(b[0]) * w, float(b[1]) * w, float(b[2]) * ez))
	casas.append(d)


## A fumaça não recebe luz: escurece junto com a noite, senão brilha branca no escuro.
const FUMACA_NOITE := Color(0.34, 0.36, 0.5)


func _fumaca(pai: Node3D, pos: Vector3) -> CPUParticles3D:
	var f := CPUParticles3D.new()
	f.amount = 9
	f.lifetime = 4.5
	f.preprocess = 4.0
	f.position = pos
	f.direction = Vector3(0.35, 1, 0.2)
	f.spread = 9.0
	f.gravity = Vector3(0.12, 0.05, 0.08)
	f.initial_velocity_min = 0.45
	f.initial_velocity_max = 0.7
	f.angle_min = -180.0
	f.angle_max = 180.0
	f.angular_velocity_min = -12.0
	f.angular_velocity_max = 12.0
	f.scale_amount_min = 0.7
	f.scale_amount_max = 1.1
	var cresce := Curve.new()
	cresce.add_point(Vector2(0, 0.35))
	cresce.add_point(Vector2(1, 1.0))
	f.scale_amount_curve = cresce
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	g.colors = PackedColorArray([Color(0.62, 0.58, 0.56, 0.0), Color(0.66, 0.62, 0.6, 0.3), Color(0.74, 0.71, 0.7, 0.0)])
	f.color_ramp = g
	var q := QuadMesh.new()
	q.size = Vector2(1.15, 1.15)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Fx._textura_macia()
	q.material = m
	f.mesh = q
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.visibility_range_end = 70.0
	f.add_to_group("particulas_fixas")
	pai.add_child(f)
	return f


## Quanto cada casa está acesa agora: 0 a 1. No fim do dia acendem; à noite apagam uma a uma.
func acesa(ordem: float) -> float:
	if main.state != "playing" or main.preparo:
		return 0.0
	if main.is_night:
		if medo_hoje():
			return 0.0
		var n := clampf(1.0 - float(main.phase_left) / main.NIGHT_LENGTH, 0.0, 1.0)
		# a última fica acesa quase até de manhã
		return clampf((0.15 + ordem * 0.75 - n) * 12.0, 0.0, 1.0)
	var h: float = main.moradores.hora()
	if medo_hoje():
		return 0.0
	return clampf((h - ACENDE - ordem * 0.08) * 14.0, 0.0, 1.0)


var _casas_left := 0.0
func _mudar_casas(delta: float) -> void:
	var h: float = main.moradores.hora() if main.moradores != null else 0.3
	var tranca: bool = main.state == "playing" and medo_hoje() and (main.is_night or h > main.moradores.MEDO + 0.08)
	var fechava := _fecha
	_fecha = move_toward(_fecha, 1.0 if tranca else 0.0, delta * 0.7)
	# com as folhas paradas, só as luzes mudam, e devagar: 10 vezes por segundo bastam
	_casas_left -= delta
	if _fecha == fechava and _casas_left > 0.0:
		return
	_casas_left = 0.1
	for i in casas.size():
		var c: Dictionary = casas[i]
		# na chuva quem entrou acende a luz lá dentro, a qualquer hora (abrigo.gd)
		var a := maxf(acesa(float(c["ordem"])), main.abrigo.luz_da_casa(i))
		var f := clampf(_fecha * 1.6 - float(c["ordem"]) * 0.6, 0.0, 1.0)
		for j in c["janelas"]:
			j["mi"].visible = a > 0.01
			j["mat"].set_shader_parameter("aceso", a)
			for e in j["folhas"]:
				# aberta, a folha encosta na parede do lado de fora
				(e[0] as Node3D).rotation.y = float(e[1]) * lerpf(2.95, 0.0, smoothstep(0.0, 1.0, f))
		c["tranca"].visible = f >= 1.0
		var l: OmniLight3D = c["luz"]
		l.visible = a > 0.01
		l.light_energy = 1.1 * a * (1.0 - 0.75 * f)
		if c["fumaca"] != null:
			c["fumaca"].emitting = not tranca
			((c["fumaca"].mesh as QuadMesh).material as StandardMaterial3D).albedo_color = Color.WHITE.lerp(FUMACA_NOITE, main._noite_luz)


# ---------------------------------------------------------------- festa

## Mastros em volta da praça com cordões de bandeirinhas entre eles, e papel picado.
func _montar_enfeites(rng: RandomNumberGenerator) -> void:
	_enfeites = Node3D.new()
	add_child(_enfeites)
	_enfeites.visible = false
	var mastros: Array = []
	var n := 12
	for i in n:
		for k in 12:
			var a := TAU * (float(i) + 0.5) / n + floorf((k + 1) * 0.5) * 0.05 * (1.0 if k % 2 == 0 else -1.0)
			var p: Vector3 = Vector3(cos(a), 0, sin(a)) * (main.vila_arte.PRACA_RAIO + 0.7 + 0.25 * k)
			if main.moradores._fora_dos_obstaculos(p, 0.35) and not main.vila_arte.na_rua(p, 1.7):
				mastros.append(p)
				break
	var alto := 3.7
	for p in mastros:
		var m := Util.mesh(_enfeites, Util.cyl(0.05, 0.075, alto + 0.2, 7), MADEIRA.lightened(0.12), p + Vector3(0, alto * 0.5, 0))
		m.rotation.y = rng.randf() * TAU
		Util.mesh(_enfeites, Util.sphere(0.1), CORES_FESTA[1], p + Vector3(0, alto + 0.12, 0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cor := 0
	for i in mastros.size():
		var a: Vector3 = mastros[i] + Vector3(0, alto, 0)
		var b: Vector3 = mastros[(i + 1) % mastros.size()] + Vector3(0, alto, 0)
		var comp := a.distance_to(b)
		if comp > 12.0:
			continue
		var lado := (b - a).normalized()
		var frente := lado.cross(Vector3.UP).normalized()
		var passos := maxi(4, int(comp / 0.55))
		var barriga := comp * 0.085
		var antes := a
		for k in range(1, passos + 1):
			var u := float(k) / passos
			var p := a.lerp(b, u) - Vector3(0, barriga * 4.0 * u * (1.0 - u), 0)
			# cordão
			_quad(st, antes, p, 0.025, frente, Color(0.36, 0.28, 0.2))
			# bandeirinha (triângulo) pendurada no meio de cada pedaço
			var m := (antes + p) * 0.5
			var c: Color = CORES_FESTA[cor % CORES_FESTA.size()]
			cor += 1
			for v in [[m - lado * 0.19, 0.0], [m + lado * 0.19, 0.0], [m + Vector3(0, -0.46, 0), 1.0]]:
				st.set_color(c)
				st.set_uv(Vector2(0.5, float(v[1])))
				st.set_normal(frente)
				st.add_vertex(v[0])
			antes = p
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/bandeirinha.gdshader")
	mi.material_override = mat
	_enfeites.add_child(mi)
	_papel = CPUParticles3D.new()
	_papel.amount = 70
	_papel.lifetime = 6.0
	_papel.preprocess = 4.0
	_papel.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_papel.emission_sphere_radius = 7.0
	_papel.position = Vector3(0, 9.0, 0)
	_papel.direction = Vector3(0, -1, 0)
	_papel.spread = 40.0
	_papel.gravity = Vector3(0.15, -0.55, 0.1)
	_papel.initial_velocity_min = 0.3
	_papel.initial_velocity_max = 0.9
	_papel.particle_flag_rotate_y = true
	_papel.angle_min = 0.0
	_papel.angle_max = 360.0
	_papel.angular_velocity_min = 90.0
	_papel.angular_velocity_max = 260.0
	var pq := QuadMesh.new()
	pq.size = Vector2(0.11, 0.07)
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.cull_mode = BaseMaterial3D.CULL_DISABLED
	pm.roughness = 1.0
	pq.material = pm
	_papel.mesh = pq
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
	g.colors = PackedColorArray(CORES_FESTA)
	_papel.color_initial_ramp = g
	_papel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_papel.emitting = false
	_enfeites.add_child(_papel)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, meia: float, frente: Vector3, c: Color) -> void:
	var up := Vector3(0, meia, 0)
	for v in [a - up, b - up, b + up, a - up, b + up, a + up]:
		st.set_color(c)
		st.set_uv(Vector2.ZERO)
		st.set_normal(frente)
		st.add_vertex(v)
