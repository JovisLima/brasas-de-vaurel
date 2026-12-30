## A natureza sente quem passa: arbustos e juncos cedem e balançam em volta dos corpos (jogadores,
## Enfumados, animais), soltando folhas; e a água dos lagos e da beira do mar abre em anéis e respinga
## quando alguém entra. Só visual: cada computador faz o seu, com
## as posições que já tem.
## Os arbustos leem os corpos de quatro variáveis globais de shader (vida_corpo_0..3: x, z, raio, tremor),
## usadas em fosco_corpo.gdshaderinc.
extends Node3D

const Util = preload("res://scripts/util.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")
const ClimaMapa = preload("res://scripts/clima_mapa.gd")

const CORPOS := 4
const ANEIS := 28
## Tamanho da célula do índice de arbustos (metros).
const CELULA := 8.0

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
	m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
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
	# lago congelado ou seco (clima que muda o mapa): não há água para mexer
	var clima = main.get("clima")
	if clima != null and (float(clima.get("gelo")) > 0.4 or float(clima.get("seca")) > 0.7):
		return -INF
	for i in main.lagos.size():
		var l: Array = main.lagos[i]
		if Util.flat_dist(p, l[0]) < float(l[1]) + 0.4:
			return main.relevo.nivel_lago(i)
	if p.y < RelevoScript.MAR_NIVEL + 0.1 and p.y > RelevoScript.MAR_NIVEL - 12.0:
		return RelevoScript.MAR_NIVEL
	return -INF


## Altura em que pisa um bicho que acompanha o jogador, dado o chão `chao` embaixo dele: no lago congelado, o gelo; na água,
## boia com `calado` metros do corpo de molho (INF = a água não segura); no resto, o próprio chão.
func pisar(p: Vector3, chao: float, calado: float) -> float:
	for i in main.lagos.size():
		var l: Array = main.lagos[i]
		if Util.flat_dist(p, l[0]) > float(l[1]) + 0.4:
			continue
		var nivel: float = main.relevo.nivel_lago(i)
		if main.clima == null:
			return maxf(chao, nivel - calado)
		if main.clima.estado_lago == "gelo":
			return maxf(chao, nivel)
		return maxf(chao, nivel - ClimaMapa.FUNDO * main.clima.seca - calado)
	return maxf(chao, RelevoScript.MAR_NIVEL - calado)


## Monstros que podem mexer água e moitas perto do jogador (a lista é refeita 5 vezes por segundo).
var _vizinhos: Array = []
var _vizinhos_left := 0.0
const BANDO := 14
const VEZES := 4
const ESPERA := 0.09  # s: com o jogo lento, confere antes da vez


func _process(delta: float) -> void:
	if main == null or main.player == null or not is_instance_valid(main.player) or delta <= 0.0:
		return
	var eu: Vector3 = main.player.global_position
	_animar_aneis(delta)
	if eu.y < -100.0:
		return
	var lista: Array = [main.player] + main.remotos.values()
	_vizinhos_left -= delta
	if _vizinhos_left <= 0.0:
		_vizinhos_left = 0.2
		var inimigos: Array = main.inimigos_rede.values() if Rede.cliente() else get_tree().get_nodes_in_group("enemies")
		_vizinhos = inimigos.filter(func(e): return is_instance_valid(e) and Util.flat_dist(e.global_position, eu) < 32.0)
	for e in _vizinhos:
		if is_instance_valid(e) and Util.flat_dist(e.global_position, eu) < 28.0:
			lista.append(e)
	var perto: Array = []
	var vistos := {}
	var quadro := Engine.get_process_frames()
	for c in lista:
		if c == null or not is_instance_valid(c):
			continue
		var p: Vector3 = c.global_position
		var d := Util.flat_dist(p, eu)
		if d > 40.0:
			continue
		var id: int = c.get_instance_id()
		vistos[id] = true
		var s: Dictionary = _corpos.get(id, {"pos": p, "vel": 0.0, "agua": false, "t": 0.0, "moita": null, "folha": 0.0, "junto": 0.0})
		_corpos[id] = s
		var raio := clampf(float(c.hit_radius) if c.get("hit_radius") != null else 0.5, 0.45, 3.0)
		# num bando os monstros se revezam: cada um confere água e moita um quadro em cada VEZES, com o tempo somado
		var passou: float = float(s["junto"]) + delta
		if lista.size() > BANDO and not c.is_in_group("players") and passou < ESPERA and (id / 2 + quadro) % VEZES != 0:
			s["junto"] = passou
		else:
			s["junto"] = 0.0
			var v := Util.flat_dist(p, s["pos"]) / passou
			s["vel"] = lerpf(float(s["vel"]), v if v < 30.0 else 0.0, clampf(passou * 10.0, 0.0, 1.0))
			s["pos"] = p
			_na_agua(s, p, raio, passou)
			_na_moita(s, p, raio, passou)
		perto.append([d, p, raio + 0.55, clampf(float(s["vel"]) / 4.0, 0.0, 1.0)])
	for id in _corpos.keys():
		if not vistos.has(id):
			_corpos.erase(id)
	_mandar_corpos(perto, eu, delta)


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
		Bichos.folhas(main, p + alto, 5, {"alto": alto.y})
		Fx.play_em("mato", p + Vector3(0, 0.5, 0), -9.0, 0.15)
	s["moita"] = achou


# ---------------------------------------------------------------- água

func _na_agua(s: Dictionary, p: Vector3, raio: float, delta: float) -> void:
	var nivel := nivel_da_agua(p)
	# lago congelado ou seco (clima_mapa.gd) não espirra nem faz anel
	var tem_agua: bool = main.clima == null or main.clima.estado_lago == "agua"
	var dentro := tem_agua and nivel > -INF and p.y < nivel - 0.05
	var vel := float(s["vel"])
	if dentro and not s["agua"]:
		entradas_na_agua += 1
		anel(Vector3(p.x, nivel, p.z), 1.5 + raio, 1.0)
		if vel > 1.0:
			Fx.play_em("agua", p, -8.0, 0.12)
			Agua.respingo(main, Vector3(p.x, nivel, p.z), clampf(0.35 + raio * 0.5 + vel * 0.07, 0.4, 2.0), {"aneis": false})
	s["agua"] = dentro
	if not dentro:
		return
	s["t"] = float(s["t"]) - delta
	if float(s["t"]) <= 0.0:
		var anda := vel > 0.6
		s["t"] = 0.3 if anda else 1.5
		anel(Vector3(p.x, nivel, p.z), (1.2 if anda else 0.9) + raio, 0.85 if anda else 0.4)
		if vel > 3.0:
			Agua.passo(main, Vector3(p.x, nivel, p.z))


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
