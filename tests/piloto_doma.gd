## Joga o minigame de domar (doma.gd) pelas ações de verdade, para os testes: segura contra o balanço e aperta
## Interagir quando o bicho empina. Devolve true se acabou dono do bicho.
extends RefCounted


## `segura` = false só assiste (para ver o jogador cair).
static func jogar(main, b, segura: bool = true, limite: float = 240.0) -> bool:
	var fim := Time.get_ticks_msec() + int(limite * 1000.0)
	while main.doma.bicho == b and Time.get_ticks_msec() < fim:
		if segura:
			var tende: float = main.doma.equilibrio + main.doma._vel * 0.25
			_acao("move_left", tende > 0.08)
			_acao("move_right", tende < -0.08)
			_acao("interact", main.doma.empinando > 0.0 and main.doma.empinando < 0.7)
		await main.get_tree().process_frame
	for a in ["move_left", "move_right", "interact"]:
		_acao(a, false)
	# o último aperto não pode virar outra coisa
	while main.doma.ativa():
		await main.get_tree().process_frame
	return is_instance_valid(b) and main.player.montado


static func _acao(nome: String, sim: bool) -> void:
	if sim and not Input.is_action_pressed(nome):
		Input.action_press(nome)
	elif not sim and Input.is_action_pressed(nome):
		Input.action_release(nome)
