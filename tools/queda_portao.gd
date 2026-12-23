## Simula a queda da portaria quebrada por tools/fraturar_portao.py e grava onde cada pedaço está em cada quadro.
## O colosso vem de fora (+Z do arquivo) e empurra para dentro; os pedaços são levados para os lados até o meio
## ficar livre (LIVRE), que é por onde ele passa. O que teimar em ficar no caminho afunda no chão.
## godot --headless --path . res://tools/queda_portao.tscn -- <cacos.glb> <saida.json>
extends Node3D

const FPS := 24
const TEMPO := 4.6
## Meia largura (m) que tem de ficar livre: metade do colosso mais largo (Carapaçu enfurecido).
const LIVRE := 4.9
## Até onde os montes vão para os lados: encostam no muro que ficou de pé.
const PAREDE := 8.9

var corpos: Array[RigidBody3D] = []
var meio := {}  # meia largura de cada pedaço (raio)


func _ready() -> void:
	_rodar.call_deferred()


func _rodar() -> void:
	var args := OS.get_cmdline_user_args()
	Engine.physics_ticks_per_second = 240
	seed(3)
	var doc := GLTFDocument.new()
	var est := GLTFState.new()
	doc.append_from_file(args[0], est)
	var cena := doc.generate_scene(est)
	_plano(Vector3.UP, 0.0, 0.55)
	for l in [-1.0, 1.0]:
		_plano(Vector3(-l, 0, 0), -PAREDE, 0.2)
	_plano(Vector3(0, 0, 1), -3.4, 0.2)
	_plano(Vector3(0, 0, -1), -3.0, 0.2)
	for n in cena.find_children("*", "Node3D", true, false):
		var malha: Mesh = n.mesh.get_mesh() if n is ImporterMeshInstance3D else n.mesh if n is MeshInstance3D else null
		if malha == null:
			continue
		var b := RigidBody3D.new()
		b.name = n.name
		var f := CollisionShape3D.new()
		f.shape = malha.create_convex_shape(true, true)
		b.add_child(f)
		var t := malha.get_aabb().size
		b.mass = maxf(t.x * t.y * t.z * 0.5, 0.05) * 20.0
		meio[b] = t.length() * 0.42
		var m := PhysicsMaterial.new()
		m.friction = 0.5
		m.bounce = 0.05
		b.physics_material_override = m
		b.linear_damp = 0.05
		b.angular_damp = 0.4
		b.can_sleep = false
		b.continuous_cd = true
		add_child(b)
		b.position = n.position
		corpos.append(b)
	await get_tree().physics_frame
	# a pancada: em cima voa mais, cada torre tomba para o seu lado
	for b in corpos:
		var p := b.position
		var alto := clampf(p.y / 6.0, 0.0, 1.0)
		var lado := signf(p.x) if absf(p.x) > 0.3 else (1.0 if randf() < 0.5 else -1.0)
		b.linear_velocity = Vector3(lado * randf_range(0.2, 1.8), 1.2 * alto, -randf_range(1.0, 5.5) * (0.6 + 0.5 * alto))
		b.angular_velocity = Vector3(-randf_range(0.5, 3.0), randf_range(-1.5, 1.5), -lado * randf_range(0.3, 2.2))
	var quadros := int(TEMPO * FPS) + 1
	var r := {}
	for b in corpos:
		r[String(b.name)] = []
	var por_quadro := 240 / FPS
	for q in quadros:
		for b in corpos:
			var k := b.quaternion
			r[String(b.name)].append([b.position.x, b.position.y, b.position.z, k.x, k.y, k.z, k.w])
		for i in por_quadro:
			var t := float(q) / FPS
			for b in corpos:
				# para fora do caminho, cada vez mais fraco quando está quase livre
				var falta: float = LIVRE + 0.45 + float(meio[b]) - absf(b.position.x)
				if falta > 0.0 and t < 3.6:
					var lado := signf(b.position.x) if absf(b.position.x) > 0.05 else 1.0
					var quer := lado * minf(falta * 2.2, 5.0)
					b.apply_central_force(Vector3((quer - b.linear_velocity.x) * 7.0 * smoothstep(0.25, 1.1, t), 0, 0) * b.mass)
				elif t >= 3.2:
					b.linear_damp = 4.0
					b.angular_damp = 6.0
			await get_tree().physics_frame
	# conferência: quem ainda invade o meio afunda
	var some := {}
	for b in corpos:
		var menor := INF
		for v in (b.get_child(0).shape as ConvexPolygonShape3D).points:
			menor = minf(menor, absf((b.transform * v).x))
		if menor < LIVRE - 0.3:
			some[String(b.name)] = true
			var l: Array = r[String(b.name)]
			var n := int(0.9 * FPS)
			for i in n:
				l[l.size() - n + i][1] -= 2.2 * pow(float(i + 1) / n, 2.0)
		print("%s x=%.2f y=%.2f z=%.2f livre até %.2f%s" % [b.name, b.position.x, b.position.y, b.position.z, menor, "  AFUNDA" if some.has(String(b.name)) else ""])
	var arq := FileAccess.open(args[1], FileAccess.WRITE)
	arq.store_string(JSON.stringify({"fps": FPS, "quadros": quadros, "cacos": r, "some": some}))
	arq.close()
	print("AFUNDAM %d de %d" % [some.size(), corpos.size()])
	get_tree().quit()


func _plano(normal: Vector3, d: float, atrito: float) -> void:
	var s := StaticBody3D.new()
	var f := CollisionShape3D.new()
	var w := WorldBoundaryShape3D.new()
	w.plane = Plane(normal, d)
	f.shape = w
	s.add_child(f)
	var m := PhysicsMaterial.new()
	m.friction = atrito
	s.physics_material_override = m
	add_child(s)
