## Fotos dos modelos do Tripo dos lotes 9 e 10 no jogo (antes/depois): colossos, Sentinela, Cuspidor,
## Lodinho, Fio-âncora e as peças dos kits (acampamentos, pilares, peças, portal, arena, balsas, Pedra-Portal,
## ilhotas, baús, fogueira, objetos dos NPCs). Precisa de tela ou xvfb:
## godot --path . res://tests/fotos_lote10.tscn -- <pasta de saída>   (FOTOS=colossos ou FOTOS=pecas para só uma parte)
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const BossScript = preload("res://scripts/boss.gd")

const COLOSSOS := ["tecelao", "mae_lodo", "eco", "arauto", "silencio", "sentinela"]

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(424242)
	Save.season_path = "user://teste_temporada.json"
	Save.account_path = "user://teste_conta.json"
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func _foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func _esperar(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _limpar_inimigos() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()


## Leva o jogador para perto de `alvo` (carrega o que fica perto) e olha para ele de `dir`.
func _olhar(alvo: Vector3, dir: Vector3, longe: float, alt: float, mira_y: float = 1.0) -> void:
	dir.y = 0.0
	dir = dir.normalized()
	var p := alvo + dir * (longe + 4.0)  # atrás da câmera, para não tapar
	p.y = main.altura(p) + 1.0
	main.player.global_position = p
	main.camera_foto = true
	main.camera.global_position = alvo + dir * longe + Vector3(0, alt, 0)
	main.camera.look_at(alvo + Vector3(0, mira_y, 0))


func _parar(e) -> void:
	e.speed = 0.0
	e.retarget_cd = 999.0
	e.target = null
	e.attack_cd = 999.0
	if "acao_left" in e:
		e.acao_left = 999.0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
	var parte := OS.get_environment("FOTOS")
	await _esperar(0.5)
	main.menu.close()
	main.menu.close()
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	await _esperar(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = true
	main.teste_dev.imortal = true
	main.player.set_physics_process(false)
	main.env.fog_enabled = false
	main.hud.show_message("", 0.01)
	_limpar_inimigos()
	if parte != "pecas":
		await _colossos()
	if parte != "colossos":
		await _pecas()
	print("FOTOS LOTE10 OK")
	get_tree().quit()


func _colossos() -> void:
	var onde := Vector3(-30, 0, -60)  # campina aberta, sem árvore na frente
	onde.y = main.altura(onde) + 1.0
	main.player.global_position = onde
	main.player.facing = Vector3(0, 0, -1)
	main.player.visual.rotation.y = 0.0
	await _esperar(5.0)
	for k in COLOSSOS:
		_limpar_inimigos()
		var e = BossScript.new()
		e.main = main
		e.kind = k
		main.add_child(e)
		var p: Vector3 = onde + Vector3(0, 0, -8.0)
		p.y = main.altura(p) + 0.3
		e.global_position = p
		_parar(e)
		e.visual.rotation.y = 0.0  # olha para o jogador (+Z)... o modelo olha para -Z do visual
		e.visual.rotation.y = PI
		main.player.global_position = onde
		main.camera_foto = false
		Modelos.tocar_monstro(e.modelo, "andar")
		await _esperar(1.2)
		await _foto("col_%s_1_jogo" % k)
		var alvo: Vector3 = e.global_position
		main.camera_foto = true
		main.camera.global_position = alvo + Vector3(4.0, 4.0, 14.0)
		main.camera.look_at(alvo + Vector3(0, 2.8, 0))
		await _esperar(0.3)
		await _foto("col_%s_2_perto" % k)
		# costas: a brasa (ponto fraco)
		main.camera.global_position = alvo + Vector3(-5.0, 4.5, -13.0)
		main.camera.look_at(alvo + Vector3(0, 2.8, 0))
		await _esperar(0.3)
		await _foto("col_%s_3_costas" % k)
		# fase 2
		e.health = e.max_health * 0.45
		e._enfurecer()
		main.camera.global_position = alvo + Vector3(4.0, 4.0, 14.0)
		main.camera.look_at(alvo + Vector3(0, 2.8, 0))
		await _esperar(0.6)
		await _foto("col_%s_4_fase2" % k)
		if k == "tecelao":
			await _esperar(0.3)
			var ancoras := get_tree().get_nodes_in_group("anchors")
			if not ancoras.is_empty():
				var a: Node3D = ancoras[0]
				var para: Vector3 = (a.global_position - alvo)
				_olhar(a.global_position, para, 7.0, 3.0, 1.3)
				await _esperar(0.4)
				await _foto("col_tecelao_5_fio_ancora")
				_olhar(alvo, Vector3(0.5, 0, 1), 26.0, 14.0, 2.0)
				await _esperar(0.3)
				await _foto("col_tecelao_6_fios_de_cima")
			for a in ancoras:
				a.queue_free()
		for t in e.threads:
			t.queue_free()
		e.threads.clear()
		e._remove()
		e.queue_free()
		await _esperar(0.2)
	main.camera_foto = false
	# Cuspidor e Lodinho, na câmera do jogo e de perto
	_limpar_inimigos()
	main.player.global_position = onde
	var cs = main._make_enemy("cuspidor", onde + Vector3(-1.8, 0, -4.5))
	var lo = main._make_enemy("lodinho", onde + Vector3(1.8, 0, -4.5))
	for e in [cs, lo]:
		_parar(e)
		e.visual.rotation.y = 0.0
		Modelos.tocar_monstro(e.modelo, "andar")
	await _esperar(1.0)
	await _foto("ini_cuspidor_lodinho_1_jogo")
	main.camera_foto = true
	main.camera.global_position = onde + Vector3(0, 2.2, 1.5)
	main.camera.look_at(onde + Vector3(0, 0.6, -4.5))
	await _esperar(0.25)
	await _foto("ini_cuspidor_lodinho_2_perto")
	await _esperar(0.18)
	await _foto("ini_cuspidor_lodinho_3_pulo")
	_limpar_inimigos()
	main.camera_foto = false


func _achar(meta: String, valor: String = "") -> Array:
	var r: Array = []
	for c in main.get_children():
		if c is Node3D and c.has_meta(meta) and (valor == "" or String(c.get_meta(meta)) == valor):
			r.append(c)
	return r


func _pecas() -> void:
	main.player.visible = false
	# acampamentos: um de cada tipo que tiver tenda, totem ou paliçada
	var feitos := {}
	for raiz in _achar("acampamento"):
		var tipo := String(raiz.get_meta("acampamento"))
		if feitos.has(tipo) or not tipo in ["forte", "saqueadores"]:
			continue
		feitos[tipo] = true
		_olhar(raiz.global_position, Vector3(1, 0, 0.6), 18.0, 11.0, 0.5)
		await _esperar(1.2)
		await _foto("acampamento_%s" % tipo)
		# de perto, outra terra se der
	var por_terra := {}
	for raiz in _achar("acampamento"):
		var tipo := String(raiz.get_meta("acampamento"))
		if not tipo in ["forte", "saqueadores"]:
			continue
		var t: Dictionary = main.relevo.terra_de(raiz.global_position)
		var id := String(t.get("id", "?"))
		if por_terra.has(id) or main.na_nevoa(raiz.global_position):
			continue
		por_terra[id] = true
		_olhar(raiz.global_position, Vector3(-0.6, 0, 1), 12.0, 6.0, 1.0)
		await _esperar(1.0)
		await _foto("acampamento_terra_%s" % id)
	for tipo in ["pilar", "peca", "portal", "segredo"]:
		var lista := _achar("explora", tipo)
		if lista.is_empty():
			continue
		var n: Node3D = lista[0]
		var longe: float = {"pilar": 9.0, "peca": 4.0, "portal": 13.0, "segredo": 9.0}[tipo]
		_olhar(n.global_position, n.global_transform.basis.z + Vector3(0.4, 0, 0), longe, longe * 0.45, 1.2 if tipo != "pilar" else 2.2)
		await _esperar(1.0)
		await _foto("explora_%s" % tipo)
	# destroços do náufrago (ilhota com baú)
	for il in main.exploracao.ilhotas:
		if il["tipo"] == "bau":
			var c: Vector3 = il["centro"]
			c.y = main.altura(c)
			_olhar(c, Vector3(0.3, 0, 1), 14.0, 7.0, 0.5)
			await _esperar(1.0)
			await _foto("ilhota_destrocos")
			break
	# arena do chefe da Terra do Sino (colunas)
	var arena: Vector3 = main.exploracao.terras["sino"].get("arena", Vector3.ZERO)
	if arena != Vector3.ZERO:
		main.player.global_position = arena + Vector3(0, 1.0, 0)
		main.camera_foto = true
		main.camera.global_position = arena + Vector3(0, 9.0, 18.0)
		main.camera.look_at(arena + Vector3(0, 2.0, -6.0))
		await _esperar(1.0)
		await _foto("arena_colunas")
	# cais e balsa (inteira e furada), Pedra-Portal
	var cais := _achar("travessia")
	var balsa_ok := false
	var portal_ok := false
	for n in cais:
		var tipo := String(n.get_meta("travessia"))
		if not balsa_ok and tipo.begins_with("cais") and not String(n.get_meta("ilha")).begins_with("ilhota"):
			balsa_ok = true
			var frente: Vector3 = n.global_transform.basis.z
			_olhar(n.global_position - frente * 4.0, n.global_transform.basis.x + frente * 0.3, 11.0, 6.0, -0.5)
			await _esperar(1.0)
			await _foto("travessia_balsa")
		elif not portal_ok and tipo.begins_with("portal"):
			portal_ok = true
			_olhar(n.global_position, n.global_transform.basis.z + Vector3(0.3, 0, 0), 8.0, 3.0, 1.6)
			await _esperar(1.0)
			await _foto("travessia_pedra_portal")
	# vila: Ivo, Ilda, Pipa, baú da vila, fogueira da pesca
	main.player.global_position = Vector3(0, 1.0, 6.0)
	await _esperar(1.5)
	for par in [["ivo", main.ivo], ["ilda", main.ilda], ["pipa", main.pipa]]:
		var n: Node3D = par[1]
		if n == null:
			continue
		var frente: Vector3 = -n.global_transform.basis.z
		if n.has_method("get") and n.get("visual") != null:
			frente = -(n.visual as Node3D).global_transform.basis.z
		main.camera_foto = true
		main.camera.global_position = n.global_position + frente * 3.6 + Vector3(0.8, 1.8, 0)
		main.camera.look_at(n.global_position + Vector3(0, 1.1, 0))
		await _esperar(0.4)
		await _foto("npc_%s" % par[0])
	if main.pesca != null and main.pesca.fogueira != null:
		var f: Node3D = main.pesca.fogueira
		_olhar(f.global_position, Vector3(0.5, 0, 1), 5.0, 2.5, 0.3)
		await _esperar(0.6)
		await _foto("vila_fogueira")
	if not main.chests.is_empty():
		var ch: Node3D = main.chests[0]
		_olhar(ch.global_position, Vector3(0.6, 0, 1), 4.0, 2.2, 0.3)
		await _esperar(0.8)
		await _foto("bau")
	main.camera_foto = false
