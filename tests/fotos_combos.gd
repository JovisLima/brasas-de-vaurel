## Folhas dos golpes do jogador (coreografia.gd): cada foto é um golpe, com o boneco repetido em 9 instantes, visto de
## frente (em cima) e de lado (embaixo). Serve para acertar as poses de movimentos.gd sem abrir o jogo.
## ARMA=<id> xvfb-run godot --path . --rendering-driver opengl3 --resolution 1800x640 --fixed-fps 30 res://tests/fotos_combos.tscn -- <pasta> [m|f] [golpes,separados]
## Sem tela (--headless) confere os números de cada golpe: braço que não alcança, arma dentro do chão, pé que voa.
extends Node3D

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Combos = preload("res://scripts/combos.gd")
const Movimentos = preload("res://scripts/movimentos.gd")
const N := 9

var bonecos := []  # [raiz, corpo]
var cams := []


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var pasta := a[0] if a.size() > 0 else ""
	var sexo := a[1] if a.size() > 1 else "m"
	var arma := OS.get_environment("ARMA") if OS.get_environment("ARMA") != "" else "martelo_pedra"
	var golpes: Array = []
	if a.size() > 2:
		golpes = Array(a[2].split(","))
	else:
		golpes = (Combos.ARMAS[arma]["combo"] as Array).duplicate()
		golpes.append(Combos.ARMAS[arma]["pesado"])
		golpes.append(Combos.ARMAS[arma]["carregado"])
	var ver := pasta != "" and DisplayServer.get_name() != "headless"
	if ver:
		_cenario()
	for i in (N * 2 if ver else 1):
		_boneco(i, sexo, arma)
	for i in 3:
		await get_tree().process_frame
	var falhas := 0
	for g in golpes:
		if not Movimentos.tem(g):
			print("sem movimento: ", g)
			falhas += 1
			continue
		if ver:
			await _folha(g, pasta, arma)
		else:
			var i: int = (Combos.ARMAS[arma]["combo"] as Array).find(g)
			falhas += await _conferir(g, Combos.ARMAS[arma]["combo"][i - 1] if i > 0 else "")
	print("COMBOS OK" if falhas == 0 else "COMBOS: %d falhas" % falhas)
	get_tree().quit()


func _cenario() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.46, 0.5, 0.55)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.84)
	env.environment = e
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-55, 35, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.7
	cam.position = Vector3(0, 9.6, 16.0)
	add_child(cam)
	cam.look_at(Vector3(0, 0.72, 0.8))
	var chao := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 30)
	chao.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.38, 0.4)
	chao.material_override = m
	add_child(chao)


func _boneco(i: int, sexo: String, arma: String) -> void:
	var raiz := CharacterBody3D.new()
	var fila := i / N
	raiz.position = Vector3((i % N - (N - 1) * 0.5) * 1.78, 0, -2.0 if fila == 0 else 3.6)
	# de cima: frente para a câmera, um pouco virado; de baixo: de lado
	raiz.rotation.y = deg_to_rad(180.0 + 28.0 if fila == 0 else 90.0)
	add_child(raiz)
	var visual := Node3D.new()
	raiz.add_child(visual)
	var modelo := VJ.montar(visual, VJ.normalizar({"sexo": sexo, "cabelo": "cabelo_03" if sexo == "m" else "cabelo_08", "cor": "castanho", "pele": "pele2"}), 1.85)
	var punho := Equipamento.punho(modelo)
	Equipamento.arma(punho, arma)
	var c = Corpo.montar(modelo, raiz, punho)
	c.set_arma(arma)
	bonecos.append([raiz, c])


func _folha(g: String, pasta: String, arma: String) -> void:
	var f: Dictionary = bonecos[0][1].coreo.feito(g)
	var ac: float = f["acerto"]
	var volta := float(f.get("volta", 0.7 * float(f["dur"])))
	var ts := [0.0, ac * 0.3, ac * 0.55, ac * 0.8, ac, ac + 0.05, ac + 0.11, lerpf(ac + 0.11, volta, 0.6), lerpf(volta, float(f["dur"]), 0.45)]
	if float(f.get("segura", 0.0)) > 0.0:
		var se: float = f["segura"]
		ts = [0.0, se * 0.5, se, lerpf(se, ac, 0.4), lerpf(se, ac, 0.75), ac, ac + 0.07, volta, lerpf(volta, float(f["dur"]), 0.45)]
	for b in bonecos:
		b[1].golpear(false, false, g)
	for q in 9:
		RenderingServer.render_loop_enabled = q >= 7
		for i in bonecos.size():
			bonecos[i][1].golpe_t = maxf(0.0, float(ts[i % N]) / bonecos[i][1].coreo.ritmo - 1.0 / 30.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_jpg("%s/%s_%s.jpg" % [pasta, arma, g], 0.9)
	print("folha ", g, " tempos ", ts.map(func(x): return snappedf(x, 0.01)), " ritmo %.2f" % bonecos[0][1].coreo.ritmo)


## Confere o golpe instante a instante, com o corpo de verdade, emendado no golpe anterior do combo.
func _conferir(g: String, antes: String) -> int:
	var c = bonecos[0][1]
	var f: Dictionary = c.coreo.feito(g)
	c.cancelar_golpe()
	for q in 20:
		await get_tree().process_frame
	if antes != "":
		c.golpear(false, false, antes)
		while c.golpe_t * c.coreo.ritmo < float(c.coreo.feito(antes)["prox"]):
			await get_tree().process_frame
	c.golpear(false, false, g)
	var avisos := {}
	var dur: float = f["dur"]
	var ponta0 := Vector3.ZERO
	var rapido := 0.0
	var rapido_t := 0.0
	var pes := 1.0
	var torto := [0.0, 0.0]  # arma longe da direção pedida (graus) e quando
	var solto := [0.0, 0.0]  # arma rápida fora do golpe (m/s) e quando
	var v0 := 0.0
	var passagem: float = c.coreo.mistura() * c.coreo.ritmo + 0.02
	for q in int(dur * 60.0) + 1:
		var t := q / 60.0
		await get_tree().process_frame
		c.golpe_t = maxf(0.0, t / c.coreo.ritmo - get_process_delta_time())
		await c._sk.skeleton_updated
		var pose: Dictionary = _medidas(c)
		for k in pose["avisos"]:
			if not avisos.has(k):
				avisos[k] = [t, t]
			avisos[k][1] = t
		var ponta: Vector3 = pose["ponta"]
		pes = minf(pes, pose["pes"])
		var cv: Array = f["curvas"]
		var gira := Basis(Vector3.UP, deg_to_rad(c.coreo._valor(cv[c.coreo.GIRO], t)))
		var ta: float = t + float(c.coreo.ADIANTA["arma"])
		var pede: Vector3 = gira * c.coreo.esfera(c.coreo._valor(cv[c.coreo.A_AZ], ta), c.coreo._valor(cv[c.coreo.A_EL], ta))
		if t > passagem and t < float(f.get("volta", dur)) and not c.tipo in Corpo.PULSO_RETO:  # luva e arco não têm fio a alinhar
			var longe := rad_to_deg(pede.angle_to(pose["dir"]))
			if longe > torto[0]:
				torto = [longe, t]
		if q > 0:
			var v := ponta.distance_to(ponta0) * 60.0
			if v > rapido:
				rapido = v
				rapido_t = t
			if (t < float(f["acerto"]) - 0.2 or t > float(f["acerto"]) + 0.15) and minf(v, v0) > solto[0]:
				solto = [minf(v, v0), t]
			v0 = v
		ponta0 = ponta
	if torto[0] > 36.0:  # a ponta que bate no chão sobe um pouco
		avisos["arma torta %.0f°" % torto[0]] = torto[1]
	if solto[0] > 50.0:
		avisos["arma solta %.0f m/s" % solto[0]] = solto[1]
	print("%-22s acerto %.2f, ponta mais rápida %.1f m/s em %.2f, fora do golpe %.0f em %.2f, torta %.0f° em %.2f, pé mais baixo %.3f%s" % [g, f["acerto"], rapido, rapido_t,
		solto[0], solto[1], torto[0], torto[1], pes, "" if avisos.is_empty() else "  " + str(avisos)])
	return 1 if not avisos.is_empty() else 0


func _medidas(c) -> Dictionary:
	var av: Array = []
	var dir: Vector3 = (c._base("RightHand") * c.punho.transform.basis.y).normalized()
	var mao: Vector3 = c._pos("RightHand") + c._base("RightHand") * c.punho.position
	var ponta := mao + dir * float(c.comprimento)
	if ponta.y < -0.14 - float(c.coreo.feito(c.golpe).get("crava", 0.0) if c.golpe != "" else 0.0):
		av.append("ponta no chão %.2f" % snappedf(ponta.y, 0.1))
	if mao.y < 0.03:
		av.append("mão no chão")
	for l in ["Left", "Right"]:
		if c._pos(l + "Foot").y < 0.04:
			av.append("pé %s enterrado" % l)
		if c._pos(l + "Leg").y < 0.05:
			av.append("joelho %s no chão" % l)
	return {"ponta": ponta, "dir": dir, "pes": minf(c._pos("LeftFoot").y, c._pos("RightFoot").y), "avisos": av}
