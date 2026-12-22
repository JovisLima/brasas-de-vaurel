## Moradores que largam a rotina para ajudar a apagar os incêndios da vila. A ajuda é bem pequena de
## propósito: apagar de verdade é trabalho dos jogadores. Cada computador move os moradores sozinho
## (é só visual); quem conta a ajuda é o anfitrião.
## moradores.gd chama conduz() para cada um; se devolver true, o morador já foi movido e animado aqui.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Quantos moradores vão para cada foco e quanto cada um apaga por segundo (o jogador apaga 1 por E, de 4).
const POR_FOCO := 2
const AJUDA := 0.008
## Segundos entre um balde e outro.
const BALDE := 2.4

var main
## Quantos estão jogando água agora (para os testes).
var ajudando := 0
var _conta := 0


func _process(delta: float) -> void:
	ajudando = _conta
	_conta = 0
	if Rede.cliente() or main == null or main.incendios == null:
		return
	for q in main.incendios.vila.duplicate():
		var n := int(q.get("baldes", 0))
		q["baldes"] = 0
		if n > 0:
			main.incendios.jogar_agua(q, AJUDA * n * delta)


func _foco_de(g: Dictionary) -> Dictionary:
	if main.incendios == null or main.incendios.vila.is_empty():
		return {}
	# cada morador tem o seu lugar na fila: os primeiros vão para o primeiro foco, e assim por diante
	var i: int = main.moradores.gente.find(g)
	var k := int(i / float(POR_FOCO))
	var l: Array = main.incendios.vila
	return l[k] if i >= 0 and k < l.size() else {}


func conduz(g: Dictionary, delta: float) -> bool:
	var foco := _foco_de(g)
	var b: Dictionary = g.get("brigada", {})
	if foco.is_empty() and b.is_empty():
		return false
	var no: Node3D = g["no"]
	var pos := no.global_position
	var m = main.moradores
	var alvo: Vector3
	var id := 0
	if foco.is_empty():
		# acabou: volta andando para onde a rotina diz que estaria
		alvo = m.onde(g, m.hora() * main.duracao_dia())[0]
		if Util.flat_dist(pos, alvo) < 2.0:
			g.erase("brigada")
			return false
	else:
		id = int(foco["id"])
		var lado: float = -0.45 if m.gente.find(g) % 2 == 0 else 0.45
		var para_centro: Vector3 = (-foco["pos"] as Vector3)
		para_centro.y = 0.0
		alvo = foco["pos"] + para_centro.normalized().rotated(Vector3.UP, lado) * (float(foco["raio"]) + 1.5)
	if int(b.get("id", -1)) != id or b.is_empty():
		var trilha: Array = m._a_estrela(pos, alvo)
		b = {"id": id, "trilha": trilha, "andou": 0.0, "comp": m._comprimento(trilha), "balde": randf_range(0.5, BALDE)}
		g["brigada"] = b
	var anim := "idle"
	if float(b["andou"]) < float(b["comp"]) - 0.05:
		b["andou"] = float(b["andou"]) + 2.6 * delta
		var pd: Array = m._no_caminho(b["trilha"], float(b["andou"]))
		no.global_position = Vector3(pd[0].x, main.altura(pd[0]), pd[0].z)
		if (pd[1] as Vector3).length() > 0.1:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(pd[1]), 8.0 * delta)
		anim = "run"
	elif foco.is_empty():
		g.erase("brigada")
		return false
	else:
		var dir: Vector3 = foco["pos"] - no.global_position
		dir.y = 0.0
		no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(dir.normalized()), 8.0 * delta)
		foco["baldes"] = int(foco.get("baldes", 0)) + 1
		_conta += 1
		b["balde"] = float(b["balde"]) - delta
		if float(b["balde"]) < 0.7:
			anim = "attack"
		if float(b["balde"]) <= 0.0:
			b["balde"] = BALDE * randf_range(0.85, 1.2)
			if main.player != null and Util.flat_dist(main.player.global_position, pos) < 30.0:
				Fx.burst(pos + Vector3(0, 1.1, 0) + dir.normalized() * 0.9, Color(0.6, 0.78, 0.88), 8, 3.0, 0.08, 0.5)
	if anim != g["anim"]:
		g["anim"] = anim
		Modelos.tocar(g["modelo"], anim)
		var ap := (g["modelo"] as Node).get_node_or_null("Anim") as AnimationPlayer
		if ap != null:
			ap.speed_scale = 1.0
	return true
