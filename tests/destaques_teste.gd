## O que abre portais e locais está à vista? Conta as pedras do cenário por cima de um item em destaque
## ou do anel dele (pedras.gd deve ter encolhido ou tirado todas) e os portais e pilares em chão torto.
## Uso: godot --headless --path . res://tests/destaques_teste.tscn -- <semente> [semente...]
extends Node

const Pedras = preload("res://scripts/pedras.gd")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://destaques_temporada_%d.json" % OS.get_process_id()
	Save.account_path = "user://destaques_conta_%d.json" % OS.get_process_id()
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
	print("DESTAQUES ", "OK" if falhas == 0 else "FALHOU (%d)" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _medir(main, s: String) -> int:
	var lugares := Pedras._grade(main.destaques.chao_livre())
	var ruins := 0
	for c in Pedras.copias(main):
		if (c["t"] as Transform3D).basis.get_scale().x < 0.01:
			continue
		var sai := Pedras.cobre(c, lugares)
		if sai > Pedras.SOBRA:
			ruins += 1
			print("  cobre: %s até %.1f m em %s" % [c["modelo"], sai, (c["t"] as Transform3D).origin.round()])
	# o portal não pode ficar na beira de um barranco
	var ex = main.exploracao
	for id in ex.terras:
		var d: Dictionary = ex.terras[id]
		var tortos := []
		if d.has("portal"):
			tortos.append(["portal", main.relevo.desnivel(d["portal"].global_position, ex.PORTAL_RAIO), 2.5])
		for n in d["pilares"]:
			tortos.append(["pilar", main.relevo.desnivel(n.global_position, 2.2), 1.5])
		for t in tortos:
			if t[1] > t[2]:
				ruins += 1
				print("  torto: %s de %s, %.1f m de desnível" % [t[0], id, t[1]])
	print("semente %s: %d itens em destaque, %d problemas; pedras encolhidas %d, tiradas %d" % [s, main.destaques.itens.size(), ruins, main.pedras.encolhidas, main.pedras.tiradas])
	return ruins
