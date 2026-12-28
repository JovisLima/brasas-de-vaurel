## Os pés dos colossos de duas pernas no chão de verdade (scripts/pes_vivos.gd). O roteiro é o de patas_vivas.gd: cada golpe do
## kit para todos os lados, andando, virando e na ladeira; mede quanto um pé pousado escorrega, quanto a bola dele fica acima
## do chão, quanto a sola entra nele e se os dois saem do chão juntos. Por fim fica tonto: nenhum pé pode dar passo.
##   godot --headless --path . --fixed-fps 60 res://tests/pes_vivos.tscn -- [tipo=eco] [ladeira=10] [golpe,...]
extends "res://tests/patas_vivas.gd"


func _init() -> void:
	tipo = "eco"
	assenta = 1.7  # um pé de cada vez


func _olhar(sk: Skeleton3D) -> void:
	var no_ar := 0
	for i in 2:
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
	_pior["no_ar"] = maxi(_pior["no_ar"], no_ar)


func _conferir(nome: String) -> void:
	var ruim: bool = _pior["escorrega"] > 0.3 or _pior["acima"] > 0.3 or _pior["abaixo"] > 0.35 or _pior["no_ar"] > 1
	if ruim:
		falhas += 1
	print("%s %-22s escorrega %.2f  acima %.2f  abaixo %.2f  no ar %d  passos %d" % ["RUIM" if ruim else "ok  ", nome, _pior["escorrega"], _pior["acima"], _pior["abaixo"], _pior["no_ar"], _pior["passos"]])
