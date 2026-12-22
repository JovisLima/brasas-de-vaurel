## Mede a dificuldade de domar cada montaria (doma.gd) com jogadores simulados, sem montar o mapa.
## godot --headless --path . res://tests/doma_dificuldade.tscn [-- <especie> ...]
extends Node

const Doma = preload("res://scripts/doma.gd")
const VEZES := 60
const DT := 1.0 / 60.0
## [quadros de atraso para ver a barra, segundos para apertar na empinada, chance de perder a empinada]
const JOGADORES := {"parado": [0, 9.0, 0.0], "iniciante": [26, 0.75, 0.35], "médio": [17, 0.55, 0.12], "bom": [11, 0.35, 0.03]}


func _ready() -> void:
	seed(7)
	var especies: Array = Array(OS.get_cmdline_user_args())
	if especies.is_empty():
		especies = Doma.GENIO.keys()
	for esp in especies:
		for quem in JOGADORES:
			var domou := 0
			var tempo := 0.0
			for k in VEZES:
				var r := _uma(esp, JOGADORES[quem], quem == "parado")
				tempo += r[1]
				domou += int(r[0])
			print("doma ", esp, " · ", quem, ": ", domou * 100 / VEZES, "% das tentativas, ", snappedf(tempo / VEZES, 0.1), " s cada")
	get_tree().quit()


func _uma(esp: String, j: Array, parado: bool) -> Array:
	var d := Doma.new()
	d.preparar(esp)
	var visto: Array = []
	var t := 0.0
	var na_empinada := 0.0
	var perde := false
	var eixo := 0.0
	var fim := ""
	while fim == "" and t < 100.0:
		visto.append(d.equilibrio + d._vel * 0.25)
		if visto.size() > int(j[0]) + 1:
			visto.pop_front()
		if not parado:
			var tende: float = visto[0]
			eixo = 0.0 if absf(tende) < 0.12 else -signf(tende)
		if d.empinando > 0.0:
			if na_empinada == 0.0:
				perde = randf() < float(j[2])
			na_empinada += DT
		else:
			na_empinada = 0.0
		fim = d.passo(DT, eixo, na_empinada >= float(j[1]) and not perde)
		t += DT
	d.free()
	return [fim == "domou", t]
