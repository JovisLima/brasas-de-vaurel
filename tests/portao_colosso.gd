## O colosso chega ao portão: para, bate até a portaria desabar, espera o entulho e passa pelo vão até o sino.
## Num campo de teste com um pedaço da muralha (sem o mapa): segundos por colosso. Confere que ele não atravessa
## a portaria de pé, que nada fica no meio do vão, que ele passa sem saltos e que o conserto põe tudo de volta.
## Depois ("comuns") um bando de monstros comuns faz o mesmo: zera a vida do portão, a portaria desaba inteira,
## eles saem de baixo do entulho e entram pelo vão.
## Teste:  godot --headless --path . --fixed-fps 60 res://tests/portao_colosso.tscn -- [tipos...]
## Fotos:  xvfb-run -a godot --path . --fixed-fps 30 --resolution 960x540 res://tests/portao_colosso.tscn -- fotos=<pasta> [tipos...]
## Vídeo:  o mesmo com --write-movie x.avi e "video" no lugar de fotos=
extends Node3D

const BossScript = preload("res://scripts/boss.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const MuralhaScript = preload("res://scripts/muralha.gd")
const TIPOS := ["carapacu", "tecelao", "eco", "mae_lodo", "arauto", "silencio"]


class SemFogo:
	func perda_por_foto(_alvo) -> float:
		return 0.0


class Palco extends Node3D:
	const MURO_RAIO := 25.0
	var state := "playing"
	var relevo = null
	var tempo = null
	var caravana = null
	var tobias = null
	var bestiario = null
	var diario = null
	var drops = null
	var hud := Aviso.new()
	var masmorra := Fora.new()
	var incendios := SemFogo.new()
	var bell: Node3D
	var player = null
	var colossus = null
	var impactos
	var inimigos_rede := {}
	var is_night := true
	var avisos: Array = []

	func altura(_p) -> float:
		return 0.0

	func _spawn_enemy(_x) -> void:
		pass

	func portao_caiu(g) -> void:
		avisos.append(g.nome)

	func aviso_para_todos(t, _g) -> void:
		avisos.append(t)

	func protecao_da_obra(_n) -> float:
		return 1.0


class Fora extends RefCounted:
	func dentro(_p) -> bool:
		return false


class Aviso extends RefCounted:
	var desvio := Callable()

	func toast(_t) -> void:
		pass

	func show_message(_t, _s) -> void:
		pass


class Sino extends Node3D:
	var health := 1e9
	var hit_radius := 4.4

	func take_damage(_d, _q = null) -> void:
		pass


var palco: Palco
var portao
var falhas := 0
var pasta := ""
var video := false
var cam: Camera3D
var _n := 0


func _ready() -> void:
	_rodar.call_deferred()


func ver(ok: bool, texto: String) -> void:
	print(("ok      " if ok else "FALHOU  ") + texto)
	if not ok:
		falhas += 1


func _foto(nome: String) -> void:
	if pasta == "":
		return
	await RenderingServer.frame_post_draw
	_n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [pasta, _n, nome])


func _montar() -> void:
	palco = Palco.new()
	add_child(palco)
	var piso := StaticBody3D.new()
	var f := CollisionShape3D.new()
	f.shape = WorldBoundaryShape3D.new()
	piso.add_child(f)
	palco.add_child(piso)
	palco.bell = Sino.new()
	palco.add_child(palco.bell)
	var impactos = load("res://scripts/impactos.gd").new()
	impactos.main = palco
	palco.impactos = impactos
	palco.add_child(impactos)
	impactos.set_process(false)
	# a muralha como em main._build_walls, só o lado do portão (que fica em +Z)
	var passo: float = MuralhaScript.LARGURA / Palco.MURO_RAIO
	var a := PI * 0.5 - passo * 7.3
	while a < PI * 0.5 + passo * 7.0:
		var meio := a + passo * 0.5
		if absf(angle_difference(meio, PI * 0.5)) * Palco.MURO_RAIO >= MuralhaScript.PORTAO_MEIO:
			_trecho(Vector3(cos(meio), 0, sin(meio)), false)
		a += passo
	portao = _trecho(Vector3(0, 0, 1), true)


func _trecho(d: Vector3, eh_portao: bool):
	var m = MuralhaScript.new()
	m.main = palco
	m.portao = eh_portao
	m.dir = d
	m.nome = "Portão de teste" if eh_portao else ""
	palco.add_child(m)
	m.global_position = d * Palco.MURO_RAIO
	m.rotation.y = MuralhaScript.Util.yaw_for(d)
	return m


func _luz() -> void:
	cam = Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	cam.position = Vector3(17.0, 12.0, 11.0)
	cam.look_at(Vector3(0, 4.0, 25.0))
	var amb := WorldEnvironment.new()
	amb.environment = Environment.new()
	amb.environment.background_mode = Environment.BG_COLOR
	amb.environment.background_color = Color(0.5, 0.56, 0.62)
	amb.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.environment.ambient_light_color = Color(0.85, 0.88, 1.0)
	amb.environment.ambient_light_energy = 0.5
	add_child(amb)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-48, 150, 0)
	sol.light_energy = 1.0
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	chao.mesh = pm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.36, 0.36, 0.26)
	mt.roughness = 1.0
	chao.material_override = mt
	add_child(chao)


func _rodar() -> void:
	seed(4)
	Game.settings["tremor"] = false
	var tipos: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("fotos="):
			pasta = a.trim_prefix("fotos=")
			DirAccess.make_dir_recursive_absolute(pasta)
		elif a == "video":
			video = true
		else:
			tipos.append(a)
	if pasta != "" or video:
		_luz()
	_montar()
	await get_tree().physics_frame
	for t in (tipos if not tipos.is_empty() else TIPOS + ["comuns"]):
		if t == "comuns":
			await _comuns()
		else:
			await _passar(t)
	if not video:
		_convidado()
	print("PORTAO ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func _nascer(tipo: String, z: float):
	var c = BossScript.new()
	c.main = palco
	c.kind = tipo
	c.rota = [Vector3(0, 0, Palco.MURO_RAIO - 4.0)]
	palco.add_child(c)
	c.global_position = Vector3(0, 0.1, z)
	palco.colossus = c
	return c


func _passar(tipo: String) -> void:
	portao.reerguer()
	var c = _nascer(tipo, Palco.MURO_RAIO + (8.0 if video else 14.0))
	if video:
		portao.health = portao.max_health * 0.4  # vídeo curto: faltam três golpes
	var t := 0.0
	var caiu_em := -1.0
	var mais_perto := INF
	var saltos := 0
	var fotos := {0.4: "caindo", 1.1: "no_chao", 4.0: "passando", 7.0: "no_vao"}
	while t < 90.0 and c.global_position.z > Palco.MURO_RAIO - 8.0:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		saltos = maxi(saltos, c._saltos)
		if not portao.desabado:
			mais_perto = minf(mais_perto, c.global_position.z - Palco.MURO_RAIO)
		elif caiu_em < 0.0:
			caiu_em = t
		for k in fotos.keys():
			if caiu_em >= 0.0 and t - caiu_em >= k:
				await _foto(tipo + "_" + fotos[k])
				fotos.erase(k)
	ver(caiu_em > 0.0, "%s: derruba a portaria aos %.0f s (parou a %.1f m dela)" % [tipo, caiu_em, mais_perto])
	ver(mais_perto > 1.3 + float(c.shape_raio()), "%s: não entra na portaria de pé" % tipo)
	ver(c.global_position.z <= Palco.MURO_RAIO - 8.0 and saltos == 0, "%s: passa pelo vão em %.0f s, sem saltos" % [tipo, t - caiu_em])
	ver(absf(c.global_position.x) < 1.5, "%s: passa pelo meio (%.1f m do eixo)" % [tipo, c.global_position.x])
	c._soltar_sinos_mudos()  # solta as âncoras todas: a do Tecelão ficava no vão e desviava os próximos
	c.queue_free()
	await get_tree().physics_frame
	# nada de pé nem deitado no meio
	var invade := 0
	for m in get_tree().get_nodes_in_group("muralha"):
		if m.portao:
			continue
		for k in [-1.3, 1.3]:
			if absf((m.visual.global_transform * Vector3(k, 0, 0)).x) < MuralhaScript.LIVRE - 0.6:
				invade += 1
	ver(invade == 0, "%s: muro fora do vão (%d pontas dentro)" % [tipo, invade])
	ver(portao.vida_rede() == -1.0, "o convidado recebe -1 no portão")
	portao.reerguer()
	ver(portao.portaria.visible and not portao.desabado and get_tree().get_nodes_in_group("muralha").all(func(m): return not m.tombado and not m.caido()), "conserto põe portaria e muro de volta")


## Um bando comum, sem colosso: a vida do portão acaba e a portaria inteira desaba.
func _comuns() -> void:
	portao.reerguer()
	portao.health = portao.max_health * 0.4  # poupa tempo
	palco.avisos.clear()
	var bando: Array = []
	for i in 12:
		var e = EnemyScript.new()
		e.main = palco
		e.kind = ["enfumado", "bruto", "rastejante", "cuspidor"][i % 4]
		palco.add_child(e)
		e.global_position = Vector3(-4.4 + 0.8 * i, 0.1, Palco.MURO_RAIO + 5.0 + (i % 3) * 1.4)
		bando.append(e)
	var t := 0.0
	var caiu_em := -1.0
	var embaixo := 0
	var entrou_em := {}
	var ocupado := false
	var fotos := {0.25: "caindo", 0.8: "recuo", 2.0: "no_chao", 4.0: "entrando", 5.5: "no_vao"}
	while t < 60.0 and (caiu_em < 0.0 or t - caiu_em < 14.0):
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if caiu_em < 0.0 and portao.desabado:
			caiu_em = t
		if caiu_em < 0.0:
			continue
		if t - caiu_em > 0.5 and t - caiu_em < 1.8:
			# enquanto os pedaços caem ninguém fica debaixo deles
			embaixo = maxi(embaixo, bando.filter(func(e): return absf(e.global_position.z - Palco.MURO_RAIO) < 2.6).size())
			ocupado = ocupado or portao.em_cima() != null
		for e in bando:
			if e.global_position.z < Palco.MURO_RAIO - 6.0 and not entrou_em.has(e):
				entrou_em[e] = t - caiu_em
		for k in fotos.keys():
			if t - caiu_em >= k:
				await _foto("comuns_" + fotos[k])
				fotos.erase(k)
	ver(caiu_em > 0.0 and portao.caido() and not portao.portaria.visible, "comuns: a portaria inteira desaba quando a vida acaba (%.0f s)" % caiu_em)
	ver(palco.avisos == [portao.nome], "comuns: um aviso só da queda (%s)" % [palco.avisos])
	ver(embaixo == 0, "comuns: ninguém debaixo do entulho enquanto ele cai (%d)" % embaixo)
	ver(ocupado, "comuns: com monstro nos escombros a portaria não pode ser reerguida")
	var tempos: Array = entrou_em.values()
	ver(entrou_em.size() == bando.size() and tempos.min() > 2.0, "comuns: esperam assentar e entram pelo vão (%d de %d, de %.1f a %.1f s)" % [entrou_em.size(), bando.size(), tempos.min() if not tempos.is_empty() else 0.0, tempos.max() if not tempos.is_empty() else 0.0])
	ver(portao.em_cima() == null, "comuns: depois que passam, dá para reerguer")
	for e in bando:
		e.queue_free()
	await get_tree().physics_frame
	portao.reerguer()
	ver(portao.portaria.visible and not portao.desabado and not portao.caido(), "comuns: o conserto põe a portaria de volta")


## O convidado repete a queda e o conserto só pela vida que recebe.
func _convidado() -> void:
	portao.aplicar_vida(300.0)
	ver(not portao.desabado and portao.portaria.visible, "convidado: portão ferido, de pé")
	portao.aplicar_vida(-1.0)
	ver(portao.desabado and not portao.portaria.visible, "convidado: portaria desaba")
	portao.aplicar_vida(300.0)
	ver(not portao.desabado and portao.portaria.visible, "convidado: portão de volta")
	portao.aplicar_vida(-1.0, true)
	ver(portao.desabado and portao.ruina.get_child(0).get_node("ruina").visible, "convidado que entra depois já vê a ruína no chão")
	portao.aplicar_vida(300.0)
