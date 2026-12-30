## Pedras do cenário, no mapa inteiro: (1) dá para entrar nelas? (2) alguma sai do chão no trajeto dos
## colossos ou no meio das estradas? (3) alguma ficou com a colisão provisória, uma coluna que não se vê?
## (1) De quatro lados, compara onde começa a pedra que se vê (a malha) com onde a colisão segura o
## jogador, na altura do corpo. "Entra" = passa mais de FUNDO m para dentro da pedra.
## Uso: godot --headless --path . res://tests/pedras_teste.tscn -- <semente> [semente...]
extends Node

const Util = preload("res://scripts/util.gd")
const Pedras = preload("res://scripts/pedras.gd")
const FUNDO := 0.7
## Fração das pedras que ainda pode falhar (frestas entre paredões encostados, pontas finas).
const TOLERA := 0.03


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://pedras_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://pedras_conta_%d.json" % OS.get_process_id()
	Save.account["tutorial"] = true
	Save.account["guiada_feita"] = true
	_rodar.call_deferred()


func _rodar() -> void:
	var falhas := 0
	for s in OS.get_cmdline_user_args():
		seed(int(s))
		var main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		await get_tree().physics_frame
		await get_tree().physics_frame
		falhas += _medir(main, s)
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	print("PEDRAS ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _medir(main, s: String) -> int:
	var esp: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var malhas := {}
	var conta := {}  # modelo -> [medidas, entra, parede invisível, na rota, exemplo]
	var caminhos := Pedras.Caminhos.new(main)
	var total := 0
	var entra := 0
	var na_rota := 0
	for c in Pedras.copias(main) + Pedras.avulsas(main):
		var mesh: Mesh = c["malha"]
		var t: Transform3D = c["t"]
		if t.basis.get_scale().x < 0.01:
			continue
		if not malhas.has(mesh):
			malhas[mesh] = mesh.generate_triangle_mesh()
		var tm: TriangleMesh = malhas[mesh]
		var nome: String = c["modelo"]
		if not conta.has(nome):
			conta[nome] = [0, 0, 0, 0, Vector3.ZERO]
		var reg: Array = conta[nome]
		if not c["mms"].is_empty() and Pedras.invade(main, c, caminhos) > Pedras.SOBRA:
			reg[3] += 1
			reg[4] = t.origin
			na_rota += 1
		var caixa: AABB = t * mesh.get_aabb()
		var meio := caixa.get_center()
		var chao: float = main.altura(meio)
		var y := chao + 0.8
		if not Pedras.segura(main, c) or chao < main.relevo.MAR_NIVEL:
			continue
		var pior := 0.0
		var oco := 0.0
		var viu := false
		var inv := t.affine_inverse()
		for k in 4:
			var d := Vector3(cos(k * PI / 2.0), 0, sin(k * PI / 2.0))
			var raio := absf(d.x) * caixa.size.x * 0.5 + absf(d.z) * caixa.size.z * 0.5 + 1.5
			var de := Vector3(meio.x, y, meio.z) - d * raio
			# o jogador vem pelo chão: só vale o lado em que o chão está na mesma altura
			if absf(main.altura(de) - chao) > 0.6:
				continue
			var h := tm.intersect_segment(inv * de, inv * Vector3(meio.x, y, meio.z))
			if h.is_empty():
				continue
			var visto: float = de.distance_to(t * (h["position"] as Vector3))
			var q := PhysicsRayQueryParameters3D.create(de, Vector3(meio.x, y, meio.z) + d * 0.5, main.player.collision_mask)
			q.hit_from_inside = true
			var f := esp.intersect_ray(q)
			var bate: float = raio + 0.5 if f.is_empty() else de.distance_to(f["position"])
			viu = true
			pior = maxf(pior, bate - visto)
			oco = maxf(oco, visto - bate) if not f.is_empty() and bate > 0.05 else oco
		if not viu:
			continue
		reg[0] += 1
		total += 1
		if pior > FUNDO:
			reg[1] += 1
			entra += 1
		if oco > 1.0:
			reg[2] += 1
	# a pedra que se colhe nasce num cilindro provisório de 3 m: todos têm de virar a forma dela ou sumir
	var colunas := 0
	for it in main.coleta.itens:
		var col: CollisionShape3D = it["col"]
		if col != null and is_instance_valid(col) and col.get_parent().name == "Rochas" and col.shape is CylinderShape3D:
			colunas += 1
	var nomes := conta.keys()
	nomes.sort_custom(func(a, b): return conta[a][1] + conta[a][3] > conta[b][1] + conta[b][3])
	print("semente %s: %d pedras medidas, em %d dá para entrar, %d no trajeto, %d com coluna invisível" % [s, total, entra, na_rota, colunas])
	for n in nomes:
		print("   %-34s medidas %5d  entra %5d  folga %4d  trajeto %4d %s" % [n.trim_prefix("tripo/"), conta[n][0], conta[n][1], conta[n][2], conta[n][3], conta[n][4].round() if conta[n][3] > 0 else ""])
	return int(entra > total * TOLERA) + int(na_rota > 0) + int(colunas > 0)
