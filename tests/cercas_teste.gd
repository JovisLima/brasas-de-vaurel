## Cercas e portões dos acampamentos, no mapa inteiro: (1) o jogador atravessa alguma cerca? (2) o vão de
## cada portão continua livre para ele entrar?
## Empurra o corpo do jogador (a cápsula dele, com a máscara dele) de um lado ao outro de cada peça.
## Uso: godot --headless --path . res://tests/cercas_teste.tscn -- <semente> [semente...]
extends Node

const Util = preload("res://scripts/util.gd")
const Solido = preload("res://scripts/acampamento_solido.gd")
const Tripo = preload("res://scripts/tripo.gd")
const PORTOES := ["acp_forte_portao", "cz_portao", "acf_portal"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://cercas_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://cercas_conta_%d.json" % OS.get_process_id()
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
	print("CERCAS ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


## Anda em passos de 0,25 m de `a` até `b` rente ao chão, como o jogador. Devolve quantos metros andou.
func _anda(main, a: Vector3, b: Vector3) -> float:
	var p = main.player
	var passos := int(a.distance_to(b) / 0.25)
	var passo := (b - a) / passos
	for i in passos:
		var de := a + passo * i
		var ate := de + passo
		de.y = main.altura(de) + 0.35
		ate.y = main.altura(ate) + 0.35
		if p.test_move(Transform3D(Basis.IDENTITY, de), ate - de):
			return i * 0.25
	return a.distance_to(b)


func _medir(main, s: String) -> int:
	main.player.collision_mask &= ~(1 | 32)  # o chão (o corpo já anda rente a ele) e os guardas não contam
	var conta := {}  # arquivo -> [medidas, passa]
	var ruins := 0
	for no in main.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var h: Node = no
		var nome := ""
		while h != main and h != null:
			if h.has_meta("arquivo") or String(h.name) in ["acf_muralha", "acf_portal"]:
				nome = String(h.get_meta("arquivo", h.name))
				break
			h = h.get_parent()
		if nome == "" or not main.is_ancestor_of(no):
			continue
		var portao := nome in PORTOES
		var cerca := nome in Solido.CERCAS or nome == "acf_muralha"
		if not portao and not cerca:
			continue
		var mi := no as MeshInstance3D
		var caixa: AABB = mi.mesh.get_aabb()
		var t := mi.global_transform
		var tam := caixa.size * t.basis.get_scale()
		var eixo := (t.basis.x if tam.x > tam.z else t.basis.z).normalized()
		var fora := Vector3(-eixo.z, 0, eixo.x)
		var meio := t * caixa.get_center()
		if not conta.has(nome):
			conta[nome] = [0, 0, 0]
		if portao:
			# algum caminho reto, perto do meio, atravessa o portão
			var livre := 0
			for k in range(-6, 7):
				var c: Vector3 = meio + eixo * (k * 0.2)
				if _anda(main, c - fora * 4.5, c + fora * 4.5) >= 8.9:
					livre += 1
			conta[nome][0] += 1
			if livre == 0:
				conta[nome][1] += 1
				ruins += 1
				print("   FECHADO ", nome, " em ", meio.round())
			conta[nome][2] += livre
			continue
		for k: float in [-0.35, 0.0, 0.35]:
			var c: Vector3 = meio + eixo * (maxf(tam.x, tam.z) * k)
			for lado: float in [1.0, -1.0]:
				conta[nome][0] += 1
				if _anda(main, c - fora * 1.5 * lado, c + fora * 1.5 * lado) >= 2.9:
					conta[nome][1] += 1
					ruins += 1
	print("semente %s: %d peças sólidas nos acampamentos" % [s, main.acamp_solido.solidas if "acamp_solido" in main else 0])
	for n in conta:
		print("   %-20s %s: %d de %d%s" % [n, "fechados" if n in PORTOES else "atravessa", conta[n][1], conta[n][0], "  (linhas livres: %d)" % conta[n][2] if n in PORTOES else ""])
	return ruins
