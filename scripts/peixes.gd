## Peixes à vista nos lagos e na beira do mar. Nadam em voltas e às vezes saltam; quando a água congela vão
## parando até ficarem presos no gelo (no mar, numa placa em volta do cardume: mar.gdshader); com o lago seco ficam no leito, pulando; com o mar fervendo saltam sem parar.
## Só enfeite: cada computador move os seus, e só os do lado do jogador. A pesca é outra coisa (pesca.gd).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const Barca = preload("res://scripts/barca.gd")

const VER := 48.0
const TAMANHO := 0.62
const TRIS := 500
## Segundos para o gelo fechar em volta de um cardume do mar que acabou de chegar.
const GELO_MAR := 5.0

var main
## {centro, raio, nivel, mar, mmi, t (tempo de nado), gelo (0 a 1), peixes: [{fase, r, vel, tam, salto}]}
var cardumes: Array = []
var _t := 0.0
var _malha: Mesh
var _mat: ShaderMaterial
var _esc := 1.0
var _eixo_x := true
var _mar_t := 0.0
var _deriva := Vector2.ZERO


func montar() -> void:
	name = "Peixes"
	set_meta("relevo", true)
	if DisplayServer.get_name() == "headless":
		return
	_preparar_malha()
	if _malha == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 4471
	var fr := 0.5 if Qualidade.atual() == "baixa" else 1.0
	for i in main.lagos.size():
		var l: Array = main.lagos[i]
		_cardume(l[0], float(l[1]) - 1.6, main.relevo.nivel_lago(i), false, int((4 + float(l[1])) * fr), rng)
	if not main.relevo.ilhas.is_empty():
		for k in 2:
			_cardume(Vector3(9999, 0, 0), 5.0, RelevoScript.MAR_NIVEL, true, int(9 * fr), rng)


func _preparar_malha() -> void:
	var tmp: Node3D = load("res://assets/modelos/tripo/bic_sardela.glb").instantiate()
	var mi := Modelos.malha(tmp)
	if mi != null:
		_malha = Modelos.leve(mi.mesh, TRIS)
		var cx := mi.mesh.get_aabb()
		_eixo_x = cx.size.x >= cx.size.z
		var comp := maxf(cx.size.x, cx.size.z)
		_esc = TAMANHO / maxf(comp, 0.001)
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/peixe.gdshader")
		var base := mi.get_active_material(0) as StandardMaterial3D
		if base != null:
			_mat.set_shader_parameter("textura", base.albedo_texture)
		_mat.set_shader_parameter("meio", comp * 0.5)
		_mat.set_shader_parameter("eixo_x", 1.0 if _eixo_x else 0.0)
	tmp.free()


func _cardume(centro: Vector3, raio: float, nivel: float, mar: bool, quantos: int, rng: RandomNumberGenerator) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _malha
	mm.instance_count = quantos
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(-raio, -2, -raio) * 1.3, Vector3(raio * 2.0, 5, raio * 2.0) * 1.3)
	mmi.visible = false
	add_child(mmi)
	mmi.global_position = Vector3(centro.x, nivel, centro.z)
	var peixes: Array = []
	for i in quantos:
		peixes.append({"fase": rng.randf(), "r": rng.randf_range(0.25, 0.85), "vel": rng.randf_range(0.5, 1.0) * (1.0 if rng.randf() < 0.6 else -1.0),
			"tam": rng.randf_range(0.8, 1.35), "no_ar": false})
	cardumes.append({"centro": centro, "raio": raio, "nivel": nivel, "mar": mar, "mmi": mmi, "t": rng.randf() * 60.0, "gelo": 0.0, "peixes": peixes})


func _process(delta: float) -> void:
	if cardumes.is_empty() or main == null or main.player == null or not is_instance_valid(main.player):
		return
	_t += delta
	var eu: Vector3 = main.player.global_position
	_mar_t -= delta
	if _mar_t <= 0.0:
		_mar_t = 1.0
		for c in cardumes:
			if c["mar"]:
				_achar_mar(c, eu)
	_gelar(delta)
	for c in cardumes:
		var ver: bool = Util.flat_dist(c["centro"], eu) < VER and eu.y > -60.0
		c["mmi"].visible = ver
		if ver:
			_mover(c, delta)


## O lago congela inteiro; no mar aberto o gelo só fecha onde há placa, então cada cardume ganha a sua.
func _gelar(delta: float) -> void:
	var gelo: float = main.clima.gelo
	var placas := PackedVector4Array()
	for c in cardumes:
		if not c["mar"]:
			c["gelo"] = gelo
			continue
		c["gelo"] = minf(gelo, move_toward(float(c["gelo"]), gelo, delta / GELO_MAR))
		placas.append(Vector4(c["centro"].x, c["centro"].z, c["raio"], c["gelo"]))
	if placas.is_empty():
		return
	# as placas balançam de leve e levam junto os peixes presos
	_deriva = Vector2(sin(_t * 0.13), cos(_t * 0.11)) * 0.28
	var mat := ChaoScript.material_mar()
	mat.set_shader_parameter("cardumes", placas)
	mat.set_shader_parameter("deriva", _deriva)


## O cardume do mar acompanha o jogador: quando fica longe, reaparece num trecho de mar perto dele.
func _achar_mar(c: Dictionary, eu: Vector3) -> void:
	if Util.flat_dist(c["centro"], eu) < 40.0:
		return
	for k in 14:
		var a := randf() * TAU
		var q := eu + Vector3(cos(a), 0, sin(a)) * randf_range(14.0, 36.0)
		if main.relevo.no_mar(q, -7.0) and Vector2(q.x, q.z).length() < main.MAPA_RAIO - 12.0:
			q.y = 0.0
			c["centro"] = q
			c["gelo"] = 0.0
			for p in c["peixes"]:
				p.erase("onde")
			c["mmi"].global_position = Vector3(q.x, RelevoScript.MAR_NIVEL, q.z)
			return


func _mover(c: Dictionary, delta: float) -> void:
	var clima = main.clima
	var mar: bool = c["mar"]
	var gelo: float = c["gelo"]
	var seca: float = clima.seca if not mar else 0.0
	var ferve: float = clima.fervura if mar else 0.0
	var no_seco := smoothstep(0.8, 0.97, seca)
	c["t"] = float(c["t"]) + delta * (1.0 - no_seco) * (1.0 - gelo) * (1.0 + 2.2 * ferve)
	var mm: MultiMesh = c["mmi"].multimesh
	var raio: float = c["raio"]
	var i := -1
	var no_caminho: Array = main.travessia.obstaculos_no_mar(c["centro"], raio + 14.0) if mar else []
	for p in c["peixes"]:
		i += 1
		var fase: float = p["fase"]
		var pos := _nado(p, float(c["t"]), raio, seca)
		var frente := (_nado(p, float(c["t"]) + 0.1, raio, seca) - pos)
		if mar:
			# contorna a barca e o cais; os lugares do mundo ficam em p["onde"]
			var meio: Vector3 = c["centro"] * Vector3(1, 0, 1)
			var antes: Vector3 = p.get("onde", meio + pos)
			pos = Barca.contornar(p, meio + pos, no_caminho, 0.5, 1.5, delta) - meio
			if p.has("onde") and (meio + pos).distance_to(antes) > 0.1 * delta:
				frente = meio + pos - antes
		var rumo := atan2(frente.x, frente.z)
		# fundo do lago neste ponto, para ninguém entrar no chão
		var leito := -2.0 if mar else float(main.altura(c["centro"] + pos)) - float(c["nivel"])
		var y := maxf(-0.2 - 0.12 * lerpf(sin(_t * 0.7 + fase * 20.0), sin(fase * 20.0), gelo) - 0.94 * seca, leito + 0.08)
		var tomba := 0.0
		var arfa := 0.0
		var submerso := 1.0 - smoothstep(0.7, 0.92, seca)
		# salto fora d'água: raro na água calma, o tempo todo no mar fervendo, nunca sob o gelo
		var ciclo := lerpf(11.0 + 12.0 * fase, 1.5 + fase, ferve)
		var u := fposmod(_t / ciclo + fase * 7.0, 1.0) * ciclo
		var dur := 0.95
		var no_ar := u < dur and gelo < 0.15 and seca < 0.3
		if no_ar:
			var k := u / dur
			y = lerpf(-0.25, 0.0, sin(k * PI)) + sin(k * PI) * (0.75 + 0.3 * fase)
			arfa = lerpf(-0.9, 0.9, k)
			submerso = 0.0 if y > 0.0 else 1.0
		if no_ar != bool(p["no_ar"]):
			p["no_ar"] = no_ar
			if Util.flat_dist(c["centro"], main.player.global_position) < 26.0:
				Agua.respingo(main, c["centro"] + pos + Vector3(0, float(c["nivel"]), 0), 0.4 if no_ar else 0.75)
		if no_seco > 0.0:
			# no seco: deitado de lado, pula, gira e cai de novo
			var per := 0.9 + 1.1 * fase
			var v := _t / per + fase * 5.0
			var n := floorf(v)
			var w := v - n
			var pulo := sin(minf(w / 0.42, 1.0) * PI) if w < 0.42 else 0.0
			y = lerpf(y, leito + 0.09 + pulo * (0.28 + 0.25 * fase), no_seco)
			rumo += (n * 1.7 + (w / 0.42 if w < 0.42 else 1.0) * 1.7) * no_seco
			tomba = (PI * 0.5 * (1.0 if int(n) % 2 == 0 else -1.0) + pulo * 0.7) * no_seco
			arfa = pulo * 0.5 * sin(n * 2.1)
		var b := Basis(Vector3.UP, rumo) * Basis(Vector3.RIGHT, arfa) * Basis(Vector3.BACK, tomba)
		if _eixo_x:
			# no modelo a cabeça fica em -X
			b = b * Basis(Vector3.UP, PI * 0.5)
		if mar:
			pos += Vector3(_deriva.x, 0, _deriva.y) * gelo
		mm.set_instance_transform(i, Transform3D(b.scaled_local(Vector3.ONE * _esc * float(p["tam"])), Vector3(pos.x, y, pos.z)))
		mm.set_instance_color(i, Color(submerso, maxf(no_seco, ferve * 0.8), fase, gelo))


## Caminho do peixe: voltas tortas em redor do meio. Com a seca todos se juntam onde ainda há água.
func _nado(p: Dictionary, t: float, raio: float, seca: float) -> Vector3:
	var fase: float = p["fase"]
	var r: float = raio * float(p["r"]) * (1.0 + 0.22 * sin(t * 0.31 + fase * 17.0)) * lerpf(1.0, 0.7, seca)
	var a: float = fase * TAU * 3.0 + t * float(p["vel"]) / maxf(r, 1.2) + 0.5 * sin(t * 0.43 + fase * 9.0)
	return Vector3(cos(a) * r, 0, sin(a) * r * 0.85)
