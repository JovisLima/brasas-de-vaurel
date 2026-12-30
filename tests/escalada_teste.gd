## Escalada no mapa de verdade: em cada encosta íngreme sorteada (e em algumas pedras), o jogador anda contra ela
## e tem de chegar no alto. Mede também a distância das mãos e dos pés até a superfície que se vê.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/escalada_teste.tscn -- [semente] [quantas]  (SORTEIO=n muda os lugares; SO=3,8 roda só essas encostas)
## Vídeo: xvfb-run godot --path . --rendering-driver opengl3 --resolution 960x540 --fixed-fps 60
##        res://tests/escalada_teste.tscn -- <semente> <quantas> <pasta>
extends Node

const RelevoScript = preload("res://scripts/relevo.gd")
const Pedras = preload("res://scripts/pedras.gd")
## Longe disto (m) da superfície a mão ou o pé preso conta como solto.
const SOLTO := 0.12

var main
var pl
var pasta := ""
var cam: Camera3D
var quadro := 0
var soltos := 0
var medidos := 0
var pior := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://escalada_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://escalada_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	Save.account["personagem"] = {"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}  # sem o personagem criado não há contato para medir
	_rodar.call_deferred()


func _rodar() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() > 0 else 424242)
	var quantas := int(a[1]) if a.size() > 1 else 40
	pasta = a[2] if a.size() > 2 else ""
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	for k in 3:
		await get_tree().physics_frame
	pl = main.player
	main.menu.close()
	main._choose_oficio(pl, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await get_tree().physics_frame
	main.cenas.pular()
	main.menu.close()
	main.phase_left = 99999.0
	if pasta != "":
		DirAccess.make_dir_recursive_absolute(pasta)
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		cam = Camera3D.new()
		add_child(cam)
		cam.far = 90.0
		main.hud.visible = false
		cam.make_current()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(OS.get_environment("SORTEIO")) if OS.has_environment("SORTEIO") else 7
	var so := OS.get_environment("SO").split(",", false)  # SO=3,8: só estas encostas
	var falhas := 0
	var feitas := 0
	for tentativa in 40000:
		if feitas >= quantas:
			break
		var ang := rng.randf() * TAU
		var p: Vector3 = Vector3(cos(ang), 0, sin(ang)) * sqrt(rng.randf()) * (main.MAPA_RAIO - 30.0)
		var enc := _encosta(p)
		if enc.is_empty() or not _cabe(enc["pe"]):
			continue
		feitas += 1
		if so.size() > 0 and not so.has(str(feitas)):
			continue
		if not await _subir(enc["pe"], enc["dir"], enc["alto"], "encosta %d (%.0f m)" % [feitas, enc["desnivel"]]):
			falhas += 1
	var pedras := 0
	for c in Pedras.copias(main):
		if pedras >= quantas / 4:
			break
		var caixa: AABB = c["t"] * (c["malha"] as Mesh).get_aabb()
		var m := caixa.get_center()
		var pe := Vector3(m.x, 0, caixa.end.z + 0.9)
		var alto: float = caixa.end.y - main.altura(m)
		if rng.randf() > 0.02 or alto < 2.0 or alto > 7.0 or absf(main.altura(pe) - main.altura(m)) > 0.5 or main.altura(pe) < RelevoScript.MAR_NIVEL + 1.0:
			continue
		pedras += 1
		await _subir(pe, Vector3(0, 0, -1), main.altura(m) + alto * 0.6, "pedra %s" % String(c["modelo"]).get_file())
	print("CONTATO: %d de %d apoios soltos (> %.2f m), pior %.2f m" % [soltos, medidos, SOLTO, pior])
	print("ESCALADA ", "OK" if falhas == 0 else "FALHOU", ": %d de %d encostas sem chegar no alto" % [falhas, feitas])
	get_tree().quit(0 if falhas == 0 else 1)


## Encosta que passa por `p` e não dá para subir andando: pé, direção de subida e altura do topo.
func _encosta(p: Vector3) -> Dictionary:
	var r = main.relevo
	if r.altura(p) < RelevoScript.MAR_NIVEL + 2.0 or r.normal(p).y > 0.68:
		return {}
	var n: Vector3 = r.normal(p)
	var dir := -Vector3(n.x, 0, n.z).normalized()
	var pe := p
	while r.normal(pe).y < 0.8 and pe.distance_to(p) < 40.0:
		pe -= dir * 0.5
	var topo := p
	while r.normal(topo).y < 0.8 and topo.distance_to(p) < 40.0:
		topo += dir * 0.5
	pe -= dir * 0.5
	if r.altura(pe) < RelevoScript.MAR_NIVEL + 1.0 or r.altura(topo) - r.altura(pe) < 2.0 or r.normal(pe).y < 0.8 or r.normal(topo).y < 0.8:
		return {}
	return {"pe": pe, "dir": dir, "alto": r.altura(topo) - 1.0, "desnivel": r.altura(topo) - r.altura(pe)}


## O jogador cabe ali de pé (não é embaixo de uma pedra)?
func _cabe(pe: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.45
	c.height = 2.2
	q.shape = c
	q.transform.origin = Vector3(pe.x, main.altura(pe) + 1.5, pe.z)
	q.collision_mask = pl.collision_mask
	return pl.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _subir(pe: Vector3, dir: Vector3, alto: float, nome: String) -> bool:
	pl.global_position = Vector3(pe.x, main.altura(pe) + 0.3, pe.z)
	pl.velocity = Vector3.ZERO
	pl.health = pl.max_health
	pl.dead = false
	pl.estamina = pl.ESTAMINA_MAX
	pl.set("_esgotado", false)
	for k in 20:
		await get_tree().physics_frame
	_andar(dir)
	var chegou := false
	var escalou := 0
	var trocas := 0
	var antes := false
	var t := 0.0
	var topo_y: float = pl.global_position.y
	var sem_subir := 0.0
	while t < 60.0 and not chegou and sem_subir < 5.0:
		await get_tree().physics_frame
		t += 1.0 / Engine.physics_ticks_per_second
		pl.health = pl.max_health
		if pl.escalando:
			escalou += 1
		if pl.escalando != antes:
			antes = pl.escalando
			trocas += 1
		chegou = pl.global_position.y > alto and not pl.escalando
		sem_subir += 0.0 if pl.pendurado else 1.0 / Engine.physics_ticks_per_second
		if pl.global_position.y > topo_y + 0.05:
			topo_y = pl.global_position.y
			sem_subir = 0.0
		_medir()
		if pasta != "":
			await _filmar(dir)
	if not chegou:
		for i in pl.get_slide_collision_count():
			var c = pl.get_slide_collision(i)
			print("   preso em ", c.get_collider().name, " camada ", c.get_collider().collision_layer, " normal ", c.get_normal(), " y do toque ", c.get_position().y - pl.global_position.y,
				" n ", pl._escala_n, " estamina ", pl.estamina, " vel ", pl.velocity)
	_andar(Vector3.ZERO)
	for k in (40 if pasta != "" else 5):
		await get_tree().physics_frame
		if pasta != "":
			await _filmar(dir)
	if not chegou:
		var cerca := _cerca(dir)
		if cerca != "":
			print("%s: parou na cerca do alto (%s), como deve ser, em %s" % [nome, cerca, pl.global_position.snapped(Vector3.ONE * 0.1)])
			return true
		print("   saiu de ", pe, " para ", dir, " ", pl._saiu_por, " sem ", pl._escala_sem)
	print("%s: %s em %.1f s, escalando %.1f s, %d trocas, em %s (y %.1f, alvo %.1f)" % [nome, "chegou" if chegou else "NÃO CHEGOU", t, escalou / 60.0, trocas,
		pl.global_position.snapped(Vector3.ONE * 0.1), pl.global_position.y, alto])
	return chegou


## O que segura o jogador lá em cima é uma cerca, como a paliçada de um acampamento? Cerca não se escala.
func _cerca(dir: Vector3) -> String:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = pl._capsula_escala()
	q.collision_mask = pl.collision_mask & ~32
	q.exclude = [pl.get_rid()]
	for alto in [0.9, 1.3]:
		q.transform.origin = pl.global_position + Vector3(0, alto, 0) + dir * 0.5
		for c in pl.get_world_3d().direct_space_state.intersect_shape(q, 8):
			if not pl._da_para_escalar(c["collider"]):
				return String((c["collider"] as Node).name)
	return ""


func _andar(dir: Vector3) -> void:
	for x in [["move_left", -dir.x], ["move_right", dir.x], ["move_up", -dir.z], ["move_down", dir.z]]:
		if x[1] > 0.0:
			Input.action_press(x[0], x[1])
		else:
			Input.action_release(x[0])


func _medir() -> void:
	var sk: Skeleton3D = pl.corpo._sk if pl.corpo != null else null
	var c = sk.get_node_or_null("ContatoEscalada") if sk != null else null
	if c == null or c._peso < 1.0 or c.final.is_empty():
		return
	for m in c.final:
		if c._apoio[m]["solto"]:
			continue
		var d: float = c.final[m]
		medidos += 1
		pior = maxf(pior, d)
		if d > SOLTO:
			soltos += 1


func _filmar(dir: Vector3) -> void:
	quadro += 1
	RenderingServer.render_loop_enabled = false  # só desenha os quadros que grava
	if quadro % 6 != 0:
		return
	var lado: Vector3 = dir.cross(Vector3.UP)
	cam.make_current()
	var p: Vector3 = pl.global_position + Vector3(0, 0.9, 0)
	cam.global_position = p + lado * 3.4 - dir * 2.2 + Vector3(0, 0.9, 0)
	cam.look_at(p)
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(pasta.path_join("q%05d.jpg" % (quadro / 6)), 0.9)
