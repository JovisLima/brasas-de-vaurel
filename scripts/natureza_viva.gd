## A natureza sente quem passa: arbustos e juncos cedem e balançam em volta dos corpos (jogadores,
## Enfumados, animais), soltando folhas; a água dos lagos e da beira do mar abre em anéis e respinga
## quando alguém entra; e de vez em quando um peixe pula. Só visual: cada computador faz o seu, com
## as posições que já tem.
## Os arbustos leem os corpos de quatro variáveis globais de shader (vida_corpo_0..3: x, z, raio, tremor),
## usadas em fosco_corpo.gdshaderinc.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const RelevoScript = preload("res://scripts/relevo.gd")

const CORPOS := 4
const ANEIS := 28
## Tamanho da célula do índice de arbustos (metros).
const CELULA := 8.0
## Peixe: espera entre pulos (segundos) e distância do jogador.
const PEIXE_ESPERA := Vector2(7.0, 18.0)
const PEIXE_PERTO := 26.0

var main
## Arbustos espalhados pelo mapa: célula -> [[posição, raio], ...]. Preenchido pelo main._decorate.
var arbustos := {}
var _aneis: MultiMesh
var _vivos: Array = []  # [{t, dura}] por anel
var _prox := 0
## Por corpo: posição anterior, se estava na água, contagem do próximo anel e o arbusto em que está.
var _corpos := {}
var _eco := Vector3.ZERO
var _tremor_eco := 0.0
var _peixe: Node3D
var _peixe_t := 5.0
var _pulo := {}
## Para os testes.
var folhas_soltas := 0
var entradas_na_agua := 0


func montar() -> void:
	name = "NaturezaViva"
	set_meta("relevo", true)
	var q := PlaneMesh.new()
	q.size = Vector2(2.0, 2.0)
	_aneis = MultiMesh.new()
	_aneis.transform_format = MultiMesh.TRANSFORM_3D
	_aneis.use_custom_data = true
	_aneis.mesh = q
	_aneis.instance_count = ANEIS
	for i in ANEIS:
		_aneis.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -60, 0)))
		_aneis.set_instance_custom_data(i, Color(1, 0, 0, 0))
		_vivos.append({"t": 1.0, "dura": 0.0, "forca": 0.0})
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = _aneis
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/onda_agua.gdshader")
	m.render_priority = 3
	mmi.material_override = m
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# os anéis andam com os corpos: a caixa cobre o mapa inteiro
	mmi.custom_aabb = AABB(Vector3(-main.MAPA_RAIO, -30, -main.MAPA_RAIO), Vector3(main.MAPA_RAIO * 2.0, 60, main.MAPA_RAIO * 2.0))
	add_child(mmi)


## Chamado pelo main._decorate para cada moita de arbustos já posta no mapa.
func guardar_arbustos(lista: Array) -> void:
	for t in lista:
		var tr: Transform3D = t
		var k := Vector2i(floori(tr.origin.x / CELULA), floori(tr.origin.z / CELULA))
		if not arbustos.has(k):
			arbustos[k] = []
		arbustos[k].append([tr.origin, tr.basis.get_scale().x * 0.5])


## Altura da superfície da água neste ponto, ou -INF se é terra seca.
func nivel_da_agua(p: Vector3) -> float:
	for i in main.lagos.size():
		var l: Array = main.lagos[i]
		if Util.flat_dist(p, l[0]) < float(l[1]) + 0.4:
			return main.relevo.nivel_lago(i)
	if p.y < RelevoScript.MAR_NIVEL + 0.1 and p.y > RelevoScript.MAR_NIVEL - 12.0:
		return RelevoScript.MAR_NIVEL
	return -INF


func _process(delta: float) -> void:
	if main == null or main.player == null or not is_instance_valid(main.player) or delta <= 0.0:
		return
	var eu: Vector3 = main.player.global_position
	_animar_aneis(delta)
	if eu.y < -100.0:
		return
	var lista: Array = [main.player] + main.remotos.values()
	var inimigos: Array = main.inimigos_rede.values() if Rede.cliente() else get_tree().get_nodes_in_group("enemies")
	for e in inimigos:
		if is_instance_valid(e) and Util.flat_dist(e.global_position, eu) < 28.0:
			lista.append(e)
	var perto: Array = []
	var vistos := {}
	for c in lista:
		if c == null or not is_instance_valid(c):
			continue
		var p: Vector3 = c.global_position
		var d := Util.flat_dist(p, eu)
		if d > 40.0:
			continue
		var id: int = c.get_instance_id()
		vistos[id] = true
		var s: Dictionary = _corpos.get(id, {"pos": p, "vel": 0.0, "agua": false, "t": 0.0, "moita": null, "folha": 0.0})
		var v := Util.flat_dist(p, s["pos"]) / delta
		s["vel"] = lerpf(float(s["vel"]), v if v < 30.0 else 0.0, clampf(delta * 10.0, 0.0, 1.0))
		s["pos"] = p
		_corpos[id] = s
		var raio := clampf(float(c.hit_radius) if c.get("hit_radius") != null else 0.5, 0.45, 3.0)
		perto.append([d, p, raio + 0.55, clampf(float(s["vel"]) / 4.0, 0.0, 1.0)])
		_na_agua(s, p, raio, delta)
		_na_moita(s, p, raio, delta)
	for id in _corpos.keys():
		if not vistos.has(id):
			_corpos.erase(id)
	_mandar_corpos(perto, eu, delta)
	_pular_peixe(eu, delta)


## Os três corpos mais perto do jogador e um "eco" dele, que chega atrasado e faz a moita balançar
## mais um pouco depois que ele passou.
func _mandar_corpos(perto: Array, eu: Vector3, delta: float) -> void:
	perto.sort_custom(func(a, b): return a[0] < b[0])
	for i in CORPOS - 1:
		var v := Vector4(0, 0, 0, 0)
		if i < perto.size():
			var c: Array = perto[i]
			v = Vector4(c[1].x, c[1].z, c[2], c[3])
		RenderingServer.global_shader_parameter_set("vida_corpo_%d" % i, v)
	_eco = eu if _eco.distance_to(eu) > 8.0 else _eco.lerp(eu, clampf(delta * 1.8, 0.0, 1.0))
	_tremor_eco = clampf(Util.flat_dist(_eco, eu) / 1.6, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("vida_corpo_%d" % (CORPOS - 1), Vector4(_eco.x, _eco.z, 0.9 * _tremor_eco, _tremor_eco * 0.8))


# ---------------------------------------------------------------- arbustos

func _na_moita(s: Dictionary, p: Vector3, raio: float, delta: float) -> void:
	s["folha"] = float(s["folha"]) - delta
	var achou = null
	var k := Vector2i(floori(p.x / CELULA), floori(p.z / CELULA))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for a in arbustos.get(k + Vector2i(dx, dz), []):
				if Util.flat_dist(a[0], p) < float(a[1]) * 0.8 + raio * 0.6:
					achou = a
	if achou != null and float(s["vel"]) > 1.2 and (not is_same(achou, s["moita"]) or float(s["folha"]) <= 0.0) and float(s["folha"]) < 0.55:
		s["folha"] = 0.9
		folhas_soltas += 1
		var alto := Vector3(0, minf(float(achou[1]) * 1.1, 1.1), 0)
		Fx.burst(p + alto, Color(0.45, 0.5, 0.26), 4, 1.7, 0.06, 0.8, -3.0)
		Fx.play_em("mato", p + Vector3(0, 0.5, 0), -9.0, 0.15)
	s["moita"] = achou


# ---------------------------------------------------------------- água

func _na_agua(s: Dictionary, p: Vector3, raio: float, delta: float) -> void:
	var nivel := nivel_da_agua(p)
	var dentro := nivel > -INF and p.y < nivel - 0.05
	var vel := float(s["vel"])
	if dentro and not s["agua"]:
		entradas_na_agua += 1
		anel(Vector3(p.x, nivel, p.z), 1.5 + raio, 1.0)
		if vel > 1.0:
			Fx.play_em("agua", p, -8.0, 0.12)
			Fx.burst(Vector3(p.x, nivel + 0.1, p.z), Color(0.8, 0.87, 0.88), 9, 2.6, 0.06, 0.5, -9.0)
	s["agua"] = dentro
	if not dentro:
		return
	s["t"] = float(s["t"]) - delta
	if float(s["t"]) <= 0.0:
		var anda := vel > 0.6
		s["t"] = 0.3 if anda else 1.5
		anel(Vector3(p.x, nivel, p.z), (1.2 if anda else 0.9) + raio, 0.85 if anda else 0.4)
		if vel > 3.0:
			Fx.burst(Vector3(p.x, nivel + 0.05, p.z), Color(0.8, 0.87, 0.88), 3, 1.8, 0.05, 0.4, -9.0)


## Um anel na água: `tam` = raio em metros quando some.
func anel(p: Vector3, tam: float, forca: float) -> void:
	var b := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(tam, 1.0, tam))
	_aneis.set_instance_transform(_prox, Transform3D(b, p + Vector3(0, 0.07, 0)))
	_vivos[_prox] = {"t": 0.0, "dura": 0.9 + tam * 0.35, "forca": forca}
	_aneis.set_instance_custom_data(_prox, Color(0, forca, 0, 0))
	_prox = (_prox + 1) % ANEIS


func _animar_aneis(delta: float) -> void:
	for i in ANEIS:
		var a: Dictionary = _vivos[i]
		if float(a["dura"]) <= 0.0:
			continue
		a["t"] = float(a["t"]) + delta / float(a["dura"])
		if float(a["t"]) >= 1.0:
			a["dura"] = 0.0
			_aneis.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3(0, -60, 0)))
		else:
			_aneis.set_instance_custom_data(i, Color(float(a["t"]), float(a["forca"]), 0, 0))


## De vez em quando uma sardela pula no lago mais perto.
func _pular_peixe(eu: Vector3, delta: float) -> void:
	if not _pulo.is_empty():
		var t := float(_pulo["t"]) + delta / 0.85
		_pulo["t"] = t
		if t >= 1.0:
			_peixe.visible = false
			anel(_pulo["ate"], 1.2, 0.9)
			Fx.play_em("passo_agua", _pulo["ate"], -9.0, 0.1)
			_pulo = {}
			return
		var de: Vector3 = _pulo["de"]
		var p := de.lerp(_pulo["ate"], t) + Vector3(0, 4.0 * 0.75 * t * (1.0 - t) - 0.1, 0)
		_peixe.position = p
		_peixe.rotation = Vector3(lerpf(0.9, -0.9, t), Util.yaw_for((_pulo["ate"] - de).normalized()), 0)
		return
	_peixe_t -= delta
	if _peixe_t > 0.0:
		return
	_peixe_t = randf_range(PEIXE_ESPERA.x, PEIXE_ESPERA.y)
	for i in main.lagos.size():
		var l: Array = main.lagos[i]
		if Util.flat_dist(l[0], eu) > PEIXE_PERTO or float(l[1]) < 4.5:
			continue
		if _peixe == null:
			_peixe = Node3D.new()
			add_child(_peixe)
			Tripo.objeto(_peixe, "bic_sardela", Vector3(0, 0, 0.55), PI, 900)
		var a := randf() * TAU
		var centro: Vector3 = Vector3(l[0].x, main.relevo.nivel_lago(i), l[0].z)
		var de: Vector3 = centro + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, float(l[1]) - 3.0)
		var b := randf() * TAU
		_pulo = {"de": de, "ate": de + Vector3(cos(b), 0, sin(b)) * 1.1, "t": 0.0}
		_peixe.visible = true
		_peixe.position = de
		anel(de, 0.9, 0.8)
		return
