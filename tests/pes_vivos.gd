## Os pés dos colossos de duas pernas (scripts/pes_vivos.gd) e de quatro (tipo=mae_lodo, scripts/quatro_patas.gd) no chão de
## verdade. O roteiro é o de patas_vivas.gd: cada golpe do kit para todos os lados, andando, virando e na ladeira; mede quanto um
## pé pousado escorrega, quanto a bola dele fica acima do chão, quanto a sola entra nele e se saem do chão juntos (os dois, ou
## mais de três das quatro patas por um décimo de segundo, fora dos golpes em que ela pula). Por fim fica tonto: nenhum pé pode
## dar passo.
##   godot --headless --path . --fixed-fps 60 res://tests/pes_vivos.tscn -- [tipo=eco] [ladeira=10] [ver] [golpe,...]
extends "res://tests/patas_vivas.gd"


var _voo: Array[int] = []  # quantos no ar nos últimos quadros


func _init() -> void:
	tipo = "eco"
	assenta = 1.7  # um pé de cada vez


func _olhar(sk: Skeleton3D) -> void:
	var no_ar := 0
	var antes := _pior.duplicate()
	for i in c.modelo.patas.pes.size():
		var p = c.modelo.patas.pes[i]
		var pe := sk.global_transform * sk.get_bone_global_pose(p.c)
		var bola: Vector3 = pe * p.bola
		var salto: Vector3 = pe * p.salto
		var alto: float = bola.y - palco.altura(bola)
		var alto_salto: float = salto.y - palco.altura(salto)
		if minf(alto, alto_salto) > 0.25:
			no_ar += 1
		if p.no_clipe or p.passo >= 0.0:
			_antes.erase(i)
			continue
		_pior["acima"] = maxf(_pior["acima"], alto)
		_pior["abaixo"] = maxf(_pior["abaixo"], maxf(-alto, -alto_salto))
		if _antes.has(i):
			_pior["escorrega"] = maxf(_pior["escorrega"], Vector2(bola.x - _antes[i].x, bola.z - _antes[i].z).length())
		else:
			_antes[i] = bola
	_voo.push_front(no_ar)
	_voo.resize(6 if c.modelo.patas.pes.size() == 4 else 1)  # a fera girando no lugar troca as patas num pulinho
	_pior["no_ar"] = maxi(_pior["no_ar"], _voo.min())
	if _ver_tudo:
		for q: String in ["escorrega", "acima", "abaixo"]:
			if _pior[q] > maxf(antes[q], 0.2):
				print("   >> %s %.2f" % [q, _pior[q]])
		print("  t=%.2f %s %.2f giro %.1f desce %.2f " % [c.windup_left, c.modelo._ap.current_animation, c.modelo._ap.current_animation_position, c.modelo.patas._giro, c.modelo.patas._desce],
			c.modelo.patas.pes.map(func(p): return "%s d%.2f v%.0f e%.2f f%.1f a%.2f" % ["c" if p.no_clipe else "p%.1f" % p.passo if p.passo >= 0 else "-", p.aqui.distance_to(p.ideal), p.vel.length(), p.esticada, p.falta, p.alto]))


func _conferir(nome: String) -> void:
	var fera: bool = c.modelo.patas.pes.size() == 4  # patas de 2,3 m, a perna toda esticada numa barrigada na encosta
	var ruim: bool = _pior["escorrega"] > 0.3 or _pior["acima"] > (0.4 if fera else 0.3) or _pior["abaixo"] > 0.35 \
			or _pior["no_ar"] > (1 if not fera else 4 if nome.begins_with("barrigada") else 3)
	if ruim:
		falhas += 1
	print("%s %-22s escorrega %.2f  acima %.2f  abaixo %.2f  no ar %d  passos %d" % ["RUIM" if ruim else "ok  ", nome, _pior["escorrega"], _pior["acima"], _pior["abaixo"], _pior["no_ar"], _pior["passos"]])
