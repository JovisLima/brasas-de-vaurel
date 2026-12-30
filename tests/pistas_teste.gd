## As pistas da história no mapa de verdade (pistas.gd): o sino do fundo toca sozinho na noite dele, uma vez só e do lado do
## mar, espera o colosso cair, e a frase do barqueiro muda a cada viagem.
## Uso: godot --headless --path . --fixed-fps 60 res://tests/pistas_teste.tscn [-- semente=<n>]
extends "res://tests/barca_teste.gd"


func _run() -> void:
	await get_tree().create_timer(2.0).timeout
	tr = main.travessia
	p = main.player
	if main.menu.is_open:
		main.menu.close()
	if main.preparo:
		main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	var pst = main.pistas
	Save.account.erase("pedacos_sino")
	var noites: Array = range(1, 21).filter(pst.noite_de_sino)
	print("semente ", main.semente, "  noites ", noites, "  mar ", pst._para_o_mar())
	ver(noites.size() == 7 or noites.size() == 6, "cerca de uma noite em cada três")
	for noite in [noites[0], noites[0] + 1 if not (noites[0] + 1) in noites else noites[0] + 2]:
		var tem: bool = noite in noites
		var antes: int = pst.toques
		main.is_night = false
		await get_tree().physics_frame
		await get_tree().physics_frame
		main.day = noite
		main.is_night = true
		main.phase_left = main.NIGHT_LENGTH - 5.0
		main.levas.clear()
		var levou := await ate(func(): return pst.toques > antes, pst.HORA.y + 15.0)
		if tem:
			ver(absf(levou - pst.hora(noite)) < 1.0, "na noite %d ele toca aos %.0f s" % [noite, levou])
			ver(Fx.players_colosso.any(func(a): return a.playing and a.stream != null and String(a.stream.resource_path).contains("sino_fundo")), "e o som está tocando")
			await ate(func(): return pst.toques > antes + 1, 15.0)
			ver(pst.toques == antes + 1, "uma vez só")
		else:
			ver(levou < 0.0, "na noite %d ele não toca" % noite)
	main.is_night = false
	# o barqueiro
	var id := "bosque"
	await pronta(id)
	var c: Dictionary = tr.ilhas[id]
	c["lado"] = 1
	var falas := {}
	for i in 6:
		tr._falar(p, id)
		var t1: String = main.menu.info.text
		main.menu.close()
		tr._falar(p, id)
		ver(main.menu.info.text == t1, "a mesma frase se abrir de novo") if i == 0 else null
		falas[t1.get_slice("\n", 1)] = true
		main.menu.close()
		pst.prosa += 1
	for f in falas:
		print("     ", f)
	ver(falas.size() == 5, "cinco frases, uma por viagem")
	print("PISTAS OK" if falhas.is_empty() else "PISTAS FALHOU: %d\n  %s" % [falhas.size(), "\n  ".join(falhas)])
	get_tree().quit(0 if falhas.is_empty() else 1)
