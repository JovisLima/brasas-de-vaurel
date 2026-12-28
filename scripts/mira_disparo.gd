## Indicador de mira das habilidades de disparo: segurar a tecla mostra no chão por onde o disparo passa, onde ele
## para e quem ele acerta; soltar dispara (player._passo_da_mira). Só quem mira vê: nada disto vai para a rede.
## As medidas e a escolha dos alvos vêm das mesmas contas do dano, para o desenho nunca mentir.
## `dados` (HabArma.mira_de ou player.dados_da_mira):
##   forma "faixa": alcance, meia (meia largura do acerto) e, se explode no primeiro inimigo, raio da explosão; se atravessa
##                  todos e explode no fim, "estoura" (raio)
##   forma "leque": alcance, cos (meio ângulo) e max (quantos alvos no máximo); com "saltos" e "pulo" (m), dali ele
##                  passa para os vizinhos (cadeia)
##   forma "alvo":  um lugar no chão a "dist" metros, com "raio"; a mira escolhe também a distância (até "alcance")
extends MeshInstance3D

const Util = preload("res://scripts/util.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Relevo = preload("res://scripts/relevo.gd")
const SHADER = preload("res://scripts/mira_chao.gdshader")
const CELULA := 0.9
const MAX_ANEIS := 12
const ABRE_DUR := 0.12

var _abre := 0.0
var _mat: ShaderMaterial
var _saindo := false


func _init() -> void:
	name = "MiraDisparo"
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.render_priority = 2
	material_override = _mat


## Quem o disparo acerta saindo de `de` para `dir`: {"alvos": [...], "fim": Vector3, "comp": metros até parar,
## "parou": bool}. No leque os alvos vêm do mais alinhado e perto para o mais longe.
static func prever(inimigos: Array, de: Vector3, dir: Vector3, dados: Dictionary) -> Dictionary:
	var alcance := float(dados["alcance"])
	var r := {"alvos": [], "fim": de + dir * alcance, "comp": alcance, "parou": false}
	var vivos: Array = inimigos.filter(func(e): return e.health > 0.0)
	if String(dados["forma"]) == "leque":
		r["alvos"] = cadeia(vivos, de, dir, dados) if dados.has("saltos") else no_leque(vivos, de, dir, alcance, float(dados["cos"]), int(dados["max"]))
		return r
	if String(dados["forma"]) == "alvo":
		var centro := de + dir * float(dados["dist"])
		r.merge({"fim": centro, "comp": float(dados["dist"]), "parou": true}, true)
		r["alvos"] = vivos.filter(func(e): return Util.flat_dist(e.global_position, centro) - float(e.hit_radius) <= float(dados["raio"]))
		return r
	var meia := float(dados["meia"])
	if not dados.has("raio"):
		var estoura := float(dados.get("estoura", 0.0))
		r["alvos"] = vivos.filter(func(e): return Util.dist_linha(e.global_position, de, r["fim"]) < meia + float(e.hit_radius) \
				or (estoura > 0.0 and Util.flat_dist(e.global_position, r["fim"]) - float(e.hit_radius) < estoura))
		return r
	# explode no primeiro que tocar: distância andada até encostar no círculo do inimigo
	var primeiro = null
	for e in vivos:
		var para: Vector3 = (e.global_position - de) * Vector3(1, 0, 1)
		var ao_longo := para.dot(dir)
		var toque := meia + float(e.hit_radius)
		var fora := para.length_squared() - ao_longo * ao_longo
		if fora >= toque * toque:
			continue
		var meio := sqrt(toque * toque - fora)
		if ao_longo + meio < 0.0 or ao_longo - meio > float(r["comp"]):
			continue
		r["comp"] = maxf(0.0, ao_longo - meio)
		primeiro = e
	if primeiro != null:
		r["parou"] = true
		r["fim"] = primeiro.global_position
	var fim: Vector3 = r["fim"]
	r["alvos"] = vivos.filter(func(e): return Util.flat_dist(e.global_position, fim) - float(e.hit_radius) <= float(dados["raio"]))
	return r


## Inimigos num leque à frente. Vale mais quem está perto da linha da mira: cada metro para o lado conta como 1,5 m.
static func no_leque(inimigos: Array, de: Vector3, dir: Vector3, alcance: float, cos_meio: float, maximo: int) -> Array:
	var lista: Array = []
	for e in inimigos:
		var para: Vector3 = (e.global_position - de) * Vector3(1, 0, 1)
		var d := para.length()
		if d > 0.01 and d < alcance and dir.dot(para / d) > cos_meio:
			lista.append([d + 1.5 * (para - dir * para.dot(dir)).length(), e])
	lista.sort_custom(func(a, b): return a[0] < b[0])
	return lista.slice(0, maximo).map(func(par): return par[1])


## O mais alinhado do leque e, dele, até "saltos" vizinhos: sempre o mais perto que ainda não levou, a até "pulo" metros.
static func cadeia(inimigos: Array, de: Vector3, dir: Vector3, dados: Dictionary) -> Array:
	var vivos: Array = inimigos.filter(func(e): return is_instance_valid(e) and e.health > 0.0)
	var r := no_leque(vivos, de, dir, float(dados["alcance"]), float(dados["cos"]), 1)
	while not r.is_empty() and r.size() <= int(dados["saltos"]):
		var de_quem = r[-1]
		var melhor = null
		var md := INF
		for e in vivos:
			var d: float = Util.flat_dist(e.global_position, de_quem.global_position) - float(e.hit_radius) - float(de_quem.hit_radius)
			if d < minf(md, float(dados["pulo"])) and not e in r:
				md = d
				melhor = e
		if melhor == null:
			break
		r.append(melhor)
	return r


## Redesenha para a posição e a direção de agora. Devolve o que `prever` calculou.
func mostrar(p, dir: Vector3, dados: Dictionary, delta: float) -> Dictionary:
	_abre = minf(1.0, _abre + delta / ABRE_DUR)
	var de: Vector3 = p.global_position
	var v := prever(p.inimigos(), de, dir, dados)
	var lado := Vector3(dir.z, 0, -dir.x)
	var leque := String(dados["forma"]) == "leque"
	var alcance := float(dados["alcance"])
	var meia := float(dados.get("meia", 0.0))
	var raio := float(dados.get("raio", dados.get("estoura", 0.0)))
	var fim := _plano(v["fim"] - de, lado, dir)
	var area := Rect2(-meia, -meia, meia * 2.0, alcance + meia * 2.0)
	if leque:
		var larg := alcance * sqrt(1.0 - pow(float(dados["cos"]), 2.0))
		area = Rect2(-larg, 0.0, larg * 2.0, alcance)
	elif raio > 0.0:
		area = area.merge(Rect2(fim - Vector2(raio, raio), Vector2(raio, raio) * 2.0))
	var aneis := PackedVector3Array()
	for e in v["alvos"]:
		if aneis.size() >= MAX_ANEIS:
			break
		var c := _plano(e.global_position - de, lado, dir)
		var ra := float(e.hit_radius) + 0.25
		aneis.append(Vector3(c.x, c.y, ra))
		area = area.merge(Rect2(c - Vector2(ra, ra), Vector2(ra, ra) * 2.0))
	var n := aneis.size()
	aneis.resize(MAX_ANEIS)
	for par in [["forma", 1 if leque else 0], ["alcance", alcance], ["meia", meia], ["cos_meio", float(dados.get("cos", 0.0))],
			["raio", raio], ["fim", fim], ["comp", float(v["comp"])], ["cor", dados["cor"]], ["n_alvos", n], ["alvos", aneis],
			["abre", ease(_abre, 0.4)]]:
		_mat.set_shader_parameter(par[0], par[1])
	mesh = _malha(p.main, de, dir, lado, area.grow(0.3))
	global_transform = Transform3D(Basis(lado, Vector3.UP, dir), de)
	return v


func aberta() -> bool:
	return _abre >= 1.0


static func _plano(v: Vector3, lado: Vector3, dir: Vector3) -> Vector2:
	return Vector2(v.dot(lado), v.dot(dir))


## Grade que acompanha o relevo, o mar e a ponte do colosso; em cima de construção ou na Fenda fica plana na altura dos pés.
static func _malha(main, de: Vector3, dir: Vector3, lado: Vector3, area: Rect2) -> ArrayMesh:
	var segue: bool = main != null and absf(de.y - Efeitos.altura_chao(main, de)) < 1.2
	var nx := clampi(ceili(area.size.x / CELULA), 1, 40) if segue else 1
	var nz := clampi(ceili(area.size.y / CELULA), 1, 40) if segue else 1
	var pontos := PackedVector3Array()
	var normais := PackedVector3Array()
	var indices := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var x := area.position.x + area.size.x * i / nx
			var z := area.position.y + area.size.y * j / nz
			var y := 0.14
			if segue:
				y += maxf(Efeitos.altura_chao(main, de + lado * x + dir * z), Relevo.MAR_NIVEL) - de.y
			pontos.append(Vector3(x, y, z))
			normais.append(Vector3.UP)
			if i < nx and j < nz:
				var k := j * (nx + 1) + i
				indices.append_array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1])
	var m := []
	m.resize(Mesh.ARRAY_MAX)
	m[Mesh.ARRAY_VERTEX] = pontos
	m[Mesh.ARRAY_NORMAL] = normais
	m[Mesh.ARRAY_INDEX] = indices
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m)
	return am


## Some: acende e apaga ao disparar, ou só apaga ao cancelar.
func sair(disparou: bool) -> void:
	if _saindo:
		return
	_saindo = true
	var dur := 0.22 if disparou else 0.1
	if disparou:
		_mat.set_shader_parameter("clarao", 1.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("forca", v), 1.0, 0.0, dur)
	tw.tween_method(func(v: float): _mat.set_shader_parameter("clarao", v), 1.0 if disparou else 0.0, 0.0, dur)
	tw.chain().tween_callback(queue_free)
