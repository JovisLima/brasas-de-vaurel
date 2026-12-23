## Teste dos 16 inimigos dos kits de dezembro: todos no mapa, com animação, ferem o jogador, dão o bote,
## voam na altura certa e caem ao morrer.
## Uso: godot --headless --path . res://tests/inimigos_kits_teste.tscn   (termina com "INIMIGOS OK" ou as falhas)
extends Node

## Sem argumentos testa todos; com nomes, só esses.
var novos := ["aranha_musgo", "planta_boca", "espantalho", "vespa", "lagarto_gola", "abutre", "tatu_rocha", "golem_minerio",
	"salamandra", "morcego_cinza", "serpente_sal", "marujo_sal", "ieti", "tigre_gelo", "jacare_lodo", "mosquito"]

var main
var p
var falhas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not OS.get_cmdline_user_args().is_empty():
		novos = Array(OS.get_cmdline_user_args())
	Save.season_path = "user://inimigos_teste_temporada.json"
	Save.account_path = "user://inimigos_teste_conta.json"
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(ok: bool, nome: String) -> void:
	print("  ok  " if ok else "FALHA ", nome)
	if not ok:
		falhas.append(nome)


func _run() -> void:
	await get_tree().create_timer(0.5).timeout
	p = main.player
	main.menu.close()
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await get_tree().create_timer(0.5).timeout
	main.cenas.pular()
	main.menu.close()
	var conta := {}
	var bandos := 0
	for id in main.exploracao.terras:
		var tipos := {}
		for b in main.exploracao.terras[id]["bandos"]:
			bandos += 1
			tipos[b["tipo"]] = int(tipos.get(b["tipo"], 0)) + int(b["n"])
			conta[b["tipo"]] = true
		print("  ", id, ": ", tipos)
	for g in main.guards:
		conta[g["tipo"]] = true
	print("  %d bandos, %d guardas" % [bandos, main.guards.size()])
	for k in novos:
		check(conta.has(k), "%s aparece no mapa" % k)
		check(not main.bestiario.pagina(k).is_empty(), "%s no bestiário" % k)
	# descampado plano, sem mais ninguém
	for e in get_tree().get_nodes_in_group("enemies"):
		e.free()
	main.guards.clear()
	p.set_physics_process(false)
	var lugar := _descampado()
	Engine.time_scale = 3.0
	for k in novos:
		await _um(k, lugar)
	print("INIMIGOS OK" if falhas.is_empty() else "INIMIGOS FALHOU: %s" % [falhas])
	get_tree().quit(0 if falhas.is_empty() else 1)


## Um ponto longe da vila com 14 m de chão quase plano e sem obstáculo em linha reta.
func _descampado() -> Vector3:
	for i in 4000:
		var a := i * 2.4
		var q := Vector3(cos(a), 0, sin(a)) * (100.0 + fmod(i * 1.7, 120.0))
		if main.relevo.no_mar(q, 4.0) or main.em_lago(q, 16.0):
			continue
		var h: float = main.altura(q)
		var plano := true
		for d in [Vector3(12, 0, 0), Vector3(6, 0, 0), Vector3(6, 0, 3), Vector3(6, 0, -3)]:
			plano = plano and absf(main.altura(q + d) - h) < 0.6
		if not plano:
			continue
		var de := Vector3(q.x, h + 1.0, q.z)
		var livre := true
		for z in [-1.2, 0.0, 1.2]:
			var raio := PhysicsRayQueryParameters3D.create(de + Vector3(0, 0, z), Vector3(q.x + 12.0, main.altura(q + Vector3(12, 0, 0)) + 1.0, q.z + z))
			livre = livre and main.get_world_3d().direct_space_state.intersect_ray(raio).is_empty()
		if livre:
			return Vector3(q.x, h, q.z)
	return Vector3(0, main.altura(Vector3.ZERO), 0)


func _um(k: String, lugar: Vector3) -> void:
	p.global_position = lugar + Vector3(0, 0.1, 0)
	p.dead = false
	p.health = p.max_health
	var info: Dictionary = preload("res://scripts/enemy.gd").KINDS[k]
	var bote := float(info.get("bote", 0.0))
	var longe := bote if bote > 0.0 else 5.0
	var q := lugar + Vector3(longe, 0, 0)
	q.y = main.altura(q) + 0.3 + float(info.get("voa", 0.0))
	var e = main._make_enemy(k, q)
	await get_tree().physics_frame
	var ap = e.find_children("*", "AnimationPlayer", true, false)
	check(ap.size() > 0 and ["parado", "andar", "atacar", "dano", "morrer"].all(func(x): return ap[0].has_animation(x)), "%s com as animações" % k)
	e.bote_cd = 0.0
	e.attack_cd = 0.0
	e.target = p
	var deu_bote := false
	var feriu := false
	var alto := 0.0
	var ini := Time.get_ticks_msec()
	while Time.get_ticks_msec() - ini < 5000 and not (feriu and (deu_bote or bote <= 0.0)):
		await get_tree().physics_frame
		deu_bote = deu_bote or e.bote_left > 0.0
		alto = maxf(alto, e.global_position.y - main.altura(e.global_position))
		if p.health < p.max_health:
			feriu = true
			p.health = p.max_health
	check(feriu, "%s fere o jogador" % k)
	if bote > 0.0:
		check(deu_bote, "%s dá o bote" % k)
	var voa := float(info.get("voa", 0.0))
	if voa > 0.0:
		check(alto > voa * 0.6 and alto < voa + 1.5, "%s voa a %.1f m" % [k, alto])
	var visual: Node3D = e.visual
	e.take_hit(99999.0, p)
	await get_tree().create_timer(1.3, true, true).timeout
	if is_instance_valid(visual):
		check(absf(visual.global_position.y - main.altura(visual.global_position)) < 0.7, "%s cai no chão ao morrer" % k)
	if is_instance_valid(e):
		e.free()
