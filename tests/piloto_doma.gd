## Joga o minigame de domar (doma.gd) pelas ações de verdade, para os testes: segura contra o balanço e aperta
## Interagir quando o bicho empina. Devolve true se acabou dono do bicho.
extends RefCounted


## `segura` = false só assiste (para ver o jogador cair).
static func jogar(main, b, segura: bool = true, limite: float = 240.0) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000.0)
	var de := Time.get_ticks_msec()
	var quadros := 0
	var vida: float = main.player.health
	var confianca := 0.0
	while main.doma.bicho == b and Time.get_ticks_msec() < fim:
		quadros += 1
		confianca = main.doma.confianca
		if segura:
			var tende: float = main.doma.equilibrio + main.doma._vel * 0.25
			_acao("move_left", tende > 0.08)
			_acao("move_right", tende < -0.08)
			_acao("interact", main.doma.empinando > 0.0 and main.doma.empinando < 0.7)
		await main.get_tree().process_frame
	for a in ["move_left", "move_right", "interact"]:
		_acao(a, false)
	var seg := (Time.get_ticks_msec() - de) / 1000.0
	print("DOMA tentativa ", b.domando_n if is_instance_valid(b) else 0, ": ", snappedf(seg, 0.1), " s, ", quadros, " quadros, confiança ", snappedf(confianca, 0.01), ", vida ", roundi(vida), " -> ", roundi(main.player.health), ", em ", main.player.global_position.round())
	# o último aperto não pode virar outra coisa
	while main.doma.ativa():
		await main.get_tree().process_frame
	return is_instance_valid(b) and b.dono == main.player.peer_id


static func _acao(nome: String, sim: bool) -> void:
	if sim and not Input.is_action_pressed(nome):
		Input.action_press(nome)
	elif not sim and Input.is_action_pressed(nome):
		Input.action_release(nome)
