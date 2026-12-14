## Fotos do lote 11 do Tripo no jogo (antes/depois): fauna, chefes da Fenda, capitão, mascotes, Brasalisco,
## Cogumelo, trajes de Geada/Brasa no corpo, Fenda (boca e caverna), Portal e chão da Arena, forte, cais,
## forja soterrada e vitória-régia. Precisa de tela ou xvfb:
## godot --path . res://tests/fotos_lote11.tscn -- <pasta de saída>
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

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


func _olhar(alvo: Vector3, dir: Vector3, longe: float, alt: float, mira_y: float = 1.0) -> void:
	dir.y = 0.0
	dir = dir.normalized()
	var p := alvo + dir * (longe + 4.0)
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
	e.set_physics_process(false)


## Sem a silhueta de raio-x: no renderizador das fotos ela cobre o personagem todo (ver fotos_armas_tripo).
func _sem_xray(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var o = (mi as MeshInstance3D).material_overlay
		if o is StandardMaterial3D:
			(mi as MeshInstance3D).material_overlay = o.next_pass


func _achar(meta: String, valor: String = "") -> Array:
	var r: Array = []
	for c in main.get_children():
		if c is Node3D and c.has_meta(meta) and (valor == "" or String(c.get_meta(meta)) == valor):
			r.append(c)
	return r


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[args.size() - 1]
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
	await _bichos()
	await _trajes()
	await _lugares()
	print("FOTOS LOTE11 OK")
	get_tree().quit()


## Uma fila de inimigos/bichos parados de frente para a câmera, andando no lugar.
func _fila(kinds: Array, onde: Vector3, passo: float, nome: String, longe: float, alt: float) -> void:
	_limpar_inimigos()
	var es: Array = []
	for i in kinds.size():
		if not main.EnemyScript.KINDS.has(kinds[i]):
			continue
		var p: Vector3 = onde + Vector3((i - (kinds.size() - 1) / 2.0) * passo, 0, -6.0)
		p.y = onde.y + 0.2
		var e = main._make_enemy(kinds[i], p)
		e.is_guard = true
		_parar(e)
		e.global_position = p
		e.visual.rotation.y = PI * 0.75 if i % 2 == 0 else PI * 1.25
		Modelos.tocar_monstro(e.modelo, "andar")
		es.append(e)
	main.player.global_position = onde + Vector3(0, 1, 40)
	main.camera_foto = true
	main.camera.global_position = onde + Vector3(0, alt, longe - 6.0)
	main.camera.look_at(onde + Vector3(0, 1.0, -6.0))
	await _esperar(1.0)
	await _foto(nome)
	await _esperar(0.17)
	await _foto(nome + "_b")


func _bichos() -> void:
	# no chão limpo da Arena da Terra do Sino (sem árvore na frente)
	var onde: Vector3 = main.exploracao.terras["sino"].get("arena", Vector3(-30, 0, -60)) + Vector3(0, 0, 8.0)
	main.player.global_position = onde + Vector3(0, 1, 0)
	# luz de estúdio: a Arena fica no fundo, à meia-luz
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 25, 0)
	sol.light_energy = 1.1
	main.add_child(sol)
	await _esperar(2.0)
	await _fila(["carneiro", "potro", "javali", "lhama", "lobo", "urso_cinza"], onde, 2.6, "fauna", 9.0, 3.2)
	await _fila(["besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo"], onde, 5.5, "chefes_fenda", 15.0, 5.0)
	await _fila(["capitao", "bruto_elite"], onde, 4.5, "capitao", 9.0, 3.2)
	_limpar_inimigos()
	# Brasalisco, Cogumelo e os 6 mascotes (domados, como seguem o jogador)
	var nos: Array = []
	var Bicho = load("res://scripts/bicho.gd")
	for i in 2:
		var b = Bicho.new()
		b.main = null
		b.especie = ["brasalisco", "cogumelo"][i]
		main.add_child(b)
		var p: Vector3 = onde + Vector3(-2.2 + 4.4 * i, 0, -5.0)
		p.y = onde.y
		b.global_position = p
		b.visual.rotation.y = PI * 0.7
		Modelos.tocar_monstro(b.modelo, "andar")
		nos.append(b)
	var ids := ["carapacu", "tecelao", "mae_lodo", "eco", "arauto", "silencio"]
	for i in ids.size():
		var m: Node3D = main.mascotes._criar(ids[i])
		var p: Vector3 = onde + Vector3((i - 2.5) * 1.3, 0, -2.0)
		p.y = onde.y
		m.global_position = p
		m.rotation.y = PI
		Modelos.tocar_monstro(m.get_meta("modelo"), "andar")
		nos.append(m)
	main.camera_foto = true
	main.player.global_position = onde + Vector3(0, 1, 40)
	main.camera.global_position = onde + Vector3(0, 2.6, 2.5)
	main.camera.look_at(onde + Vector3(0, 0.4, -3.5))
	await _esperar(1.0)
	await _foto("companheiros_mascotes")
	await _esperar(0.12)
	await _foto("companheiros_mascotes_b")
	for n in nos:
		n.queue_free()
	sol.queue_free()


## Trajes: o jogador na Geleira com o Traje de Geada e nas Cinzas com o de Brasa.
func _trajes() -> void:
	var p = main.player
	p.visible = true
	p.armor_id = "couraca_ferro"
	p._build_armor()
	for par in [["traje_geada", "frio"], ["traje_brasa", "calor"]]:
		p.trajes.append(par[0])
		p.traje = par[0]
		var lugar := Vector3.ZERO
		for r in main.plateaus:
			if r == null or not r.has("centro"):
				continue
			if main.clima_em(r["centro"]) == par[1]:
				lugar = r["centro"]
				break
		if lugar == Vector3.ZERO:
			continue
		lugar += Vector3(5.0, 0, 7.0)  # fora da laje da ruína
		lugar.y = main.altura(lugar) + 0.1
		p.global_position = lugar
		p.visual.rotation.y = PI
		main.camera_foto = true
		main.camera.global_position = lugar + Vector3(1.2, 2.2, 4.2)
		main.camera.look_at(lugar + Vector3(0, 1.0, 0))
		await _esperar(1.2)
		if p.has_method("_conferir_traje"):
			p._conferir_traje(1.0)
		await _esperar(0.3)
		_sem_xray(p)
		await _foto("traje_%s" % par[1])
	p.visible = false


func _lugares() -> void:
	main.player.visible = false
	# Fenda: a boca lá fora e a caverna por dentro
	var mas = main.masmorra
	mas.abrir()
	_limpar_inimigos()
	await _esperar(0.3)
	_olhar(mas.entrada.global_position, Vector3(0.4, 0, 1), 7.0, 5.0, 0.3)
	await _esperar(1.2)
	await _foto("fenda_entrada")
	var c: Vector3 = mas.CENTRO
	main.player.global_position = c + Vector3(0, 1.0, 0)
	main.camera_foto = true
	main.camera.global_position = c + Vector3(0, 11.0, mas.RAIO - 1.0)
	main.camera.look_at(c + Vector3(0, 1.0, -4.0))
	await _esperar(1.0)
	await _foto("fenda_caverna")
	mas.fechar()
	# Portal do Guardião e Arena
	var lista := _achar("explora", "portal")
	if not lista.is_empty():
		var n: Node3D = lista[0]
		_olhar(n.global_position, n.global_transform.basis.z + Vector3(0.4, 0, 0), 14.0, 5.5, 2.0)
		await _esperar(1.0)
		await _foto("portal_guardiao")
	var arena: Vector3 = main.exploracao.terras["sino"].get("arena", Vector3.ZERO)
	if arena != Vector3.ZERO:
		main.player.global_position = arena + Vector3(0, 1.0, 0)
		main.camera_foto = true
		main.camera.global_position = arena + Vector3(0, 16.0, 22.0)
		main.camera.look_at(arena + Vector3(0, 0.0, -3.0))
		await _esperar(1.0)
		await _foto("arena_chao")
	# forte de paliçada (portão e torres)
	for raiz in _achar("acampamento", "forte"):
		var fora: Vector3 = raiz.global_position + Vector3(1, 0, 0)
		_olhar(raiz.global_position, Vector3(1, 0, 0.35), 22.0, 10.0, 1.0)
		await _esperar(1.2)
		await _foto("acampamento_forte")
		break
	# cais e balsa
	for n in _achar("travessia"):
		var tipo := String(n.get_meta("travessia"))
		if tipo.begins_with("cais") and not String(n.get_meta("ilha")).begins_with("ilhota"):
			var frente: Vector3 = n.global_transform.basis.z
			_olhar(n.global_position - frente * 3.5, n.global_transform.basis.x + frente * 0.3, 12.0, 5.0, -0.5)
			await _esperar(1.0)
			await _foto("travessia_cais")
			break
	# forja soterrada (ruína das Cinzas)
	if main.ruinas != null:
		var rc: Vector3 = main.ruinas.centro_de("cinzas")
		rc.y = main.altura(rc)
		_olhar(rc + Vector3(0, 0, -6.0), Vector3(0.3, 0, 1), 11.0, 5.0, 1.2)
		await _esperar(1.2)
		await _foto("ruina_forja_soterrada")
	# lago com folhas (vitória-régia)
	for lg in main.lagos:
		var lc: Vector3 = lg[0]
		var lr: float = lg[1]
		if lr >= 5.0:
			continue  # os lagos com folhas têm de 3,5 a 5 m
		lc.y = main.altura(lc + Vector3(lr + 2.0, 0, 0))
		_olhar(lc, Vector3(1, 0, 0.5), lr + 4.0, 5.0, -0.5)
		await _esperar(1.2)
		await _foto("lago_vitoria_regia")
		break
	main.camera_foto = false
