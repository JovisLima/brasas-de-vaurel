## Patas de um chefe de seis patas (Carapaçu; tipo=tecelao) no chão de verdade (scripts/patas_vivas.gd): em cada golpe, para todos os lados, andando, virando e na
## ladeira, mede quanto a ponta de uma pata pousada escorrega, quanto ela fica acima ou abaixo do chão e quantas estão no
## ar ao mesmo tempo. Também mede o tempo da conta.
## Por fim deixa ele parado e tonto: nenhuma pata pode dar passo.
##   godot --headless --path . --fixed-fps 60 res://tests/patas_vivas.tscn -- [tipo=tecelao] [ladeira=10] [estrada=0.6] [golpe,...]
extends Node3D

const P = preload("res://tests/palco_colossos.gd")

var tipo := "carapacu"
var palco
var c
var quem
var falhas := 0
var assenta := 1.4  # quanto ele leva, parado, para pôr todas as patas no lugar delas (s)
var _antes := {}
var _pior := {}
var _conta := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var so: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ladeira="):
			P.Palco.ladeira = float(a.substr(8))
		elif a.begins_with("estrada="):
			P.Palco.estrada = float(a.substr(8))
		elif a.begins_with("tipo="):
			tipo = a.substr(5)
		elif a != "ver":
			so = Array(a.split(","))
	palco = P.Palco.new()
	add_child(palco)
	Fx.world = palco
	var piso := StaticBody3D.new()
	var forma := CollisionShape3D.new()
	forma.shape = WorldBoundaryShape3D.new() if P.Palco.plano() else P.malha_do_morro().create_trimesh_shape()
	piso.add_child(forma)
	add_child(piso)
	_rodar.call_deferred(so)


func _novo() -> void:
	if c != null and is_instance_valid(c):
		c.queue_free()
		quem.queue_free()
		await get_tree().process_frame
	quem = P.Boneco.new()
	quem.add_to_group("players")
	palco.add_child(quem)
	palco.player = quem
	if palco.bell == null:
		palco.bell = P.Boneco.new()
		palco.add_child(palco.bell)
		palco.bell.global_position = P.no_morro(Vector3(0, 0, -55))
	c = P.Chefe.new()
	c.main = palco
	c.kind = tipo
	palco.add_child(c)
	palco.colossus = c
	c.global_position = Vector3.ZERO
	quem.global_position = P.no_morro(Vector3(0, 0, -30))
	c.attack_cd = 1e9
	_zerar()
	var sk: Skeleton3D = c.modelo.malha.get_node(c.modelo.malha.skeleton)
	sk.skeleton_updated.connect(_olhar.bind(sk))
	c.modelo.patas.pisou.connect(func(_o: Vector3, _i: int) -> void: _pior["passos"] += 1)


func _zerar() -> void:
	_antes.clear()
	_pior = {"escorrega": 0.0, "acima": 0.0, "abaixo": 0.0, "no_ar": 0, "passos": 0}


## A pose que aparece na tela, depois dos modificadores.
func _olhar(sk: Skeleton3D) -> void:
	var no_ar := 0
	_conta += 1
	for i in c.modelo.patas.patas.size():
		var p = c.modelo.patas.patas[i]
		var ponta: Vector3 = sk.global_transform * (sk.get_bone_global_pose(p.c) * p.ponta)
		var alto: float = ponta.y - palco.altura(ponta)
		if P.Palco.estrada != INF:  # agarrada na encosta a pique da estrada: vale o chão a um palmo dali
			var a: float = palco.altura(ponta + Vector3(0.25, 0, 0))
			var b: float = palco.altura(ponta - Vector3(0.25, 0, 0))
			alto = ponta.y - clampf(ponta.y, minf(a, b), maxf(a, b))
		var solta: bool = p.no_clipe or p.passo >= 0.0 or p.alto > 0.18
		if alto > 0.25:
			no_ar += 1
		if solta:
			_antes.erase(i)
			continue
		_pior["acima"] = maxf(_pior["acima"], alto)
		_pior["abaixo"] = maxf(_pior["abaixo"], -alto)
		if _antes.has(i):
			_pior["escorrega"] = maxf(_pior["escorrega"], Vector2(ponta.x - _antes[i].x, ponta.z - _antes[i].z).length())
		else:
			_antes[i] = ponta
	_pior["no_ar"] = maxi(_pior["no_ar"], no_ar)
	if _ver_tudo and _conta % 2 == 0:
		print("  t=%d " % Engine.get_process_frames(), c.modelo._ap.current_animation, " yaw %.2f " % c.visual.rotation.y, c.modelo.patas.patas.map(func(p): return "%d%s%s d%.2f v%.0f e%.2f f%.1f" % [p.grupo, "c" if p.no_clipe else "-", "p%.1f" % p.passo if p.passo >= 0 else "-", p.aqui.distance_to(p.ideal), p.vel.length(), p.esticada, p.falta]))


var _ver_tudo := false


func _passar(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _conferir(nome: String) -> void:
	var ruim: bool = _pior["escorrega"] > 0.35 or _pior["acima"] > 0.25 or _pior["abaixo"] > 0.2 or _pior["no_ar"] > 5
	if ruim:
		falhas += 1
	print("%s %-22s escorrega %.2f  acima %.2f  abaixo %.2f  no ar %d  passos %d" % ["RUIM" if ruim else "ok  ", nome, _pior["escorrega"], _pior["acima"], _pior["abaixo"], _pior["no_ar"], _pior["passos"]])


func _rodar(so: Array) -> void:
	await _novo()
	await _passar(6.0)
	_conferir("andar")
	for g in (so if not so.is_empty() else c.luta.kit.keys()):
		for graus: float in ([0.0, 45.0, -80.0, 150.0] if g not in ["furia", "invocar"] else [0.0]):
			await _novo()
			await _passar(1.0 + randf())
			var d := Vector3(0, 0, -6.0 if g not in ["geada", "blocos", "teia", "fusos"] else -12.0).rotated(Vector3.UP, c.visual.rotation.y + deg_to_rad(graus))
			quem.global_position = P.no_morro(c.global_position + d)
			# na estrada alta o alvo do lado está por cima do vão: vira e bate sem avançar
			c.luta.comecar(g, quem, c.luta._metros(c.luta.kit[g]) > 0.0 and P.Palco.estrada == INF)
			c.attack_cd = 1e9
			_ver_tudo = "ver" in OS.get_cmdline_user_args()
			await _passar(c.windup_left + 3.0)
			_ver_tudo = false
			_conferir("%s %.0f" % [g, graus])
	# tonto, o corpo balança por cima das patas e nenhuma delas dá passo no mesmo lugar
	await _novo()
	await _passar(2.0)
	c.stun_left = 3.2
	await _passar(assenta)
	_zerar()
	await _passar(3.0 - assenta)
	if _pior["passos"] > 0:
		falhas += 1
	_conferir("tonto (passos: 0)")
	# quanto custa
	var t0 := Time.get_ticks_usec()
	var sk: Skeleton3D = c.modelo.malha.get_node(c.modelo.malha.skeleton)
	for i in 600:
		c.modelo.patas._process_modification_with_delta(1.0 / 60.0)
	print("custo: %.0f us por quadro (%d ossos)" % [(Time.get_ticks_usec() - t0) / 600.0, sk.get_bone_count()])
	print("FALHAS: %d" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
