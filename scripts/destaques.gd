## Destaque do que se coleta ou se aciona para abrir portais e entrar em locais do mapa, para não se
## confundir com o cenário: anel do sino no chão, coluna de luz, fagulhas subindo e contorno aceso na peça.
## Some quando já foi usado (pilar aceso, peça pega, portal vencido...). O nome aparece de mais longe.
## Só visual: cada PC lê o mesmo estado que já vem da rede (Game.unlocks e as fotos da Fenda e das ruínas).
## Item novo → uma linha em montar(): nó, cor, raio do anel e a função que diz o nível
## (0 = apagado, FRACO = existe mas ainda falta algo, 1 = dá para usar).
extends Node

const Util = preload("res://scripts/util.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const CHAO = preload("res://scripts/destaque_chao.gdshader")
const FACHO = preload("res://scripts/destaque_facho.gdshader")

const BRASA := Color(1.0, 0.62, 0.22)
## Tom mais fundo onde a cor do artefato some no chão (azul-claro na neve).
const COR_DA_TERRA := {"gelo": Color(0.2, 0.58, 1.0)}
const FRACO := 0.4
## Nada é desenhado além disto (a câmera do jogo vê ~41 m; toda aberta, ~64 m).
const LONGE := 75.0
## De onde o nome do que está em destaque começa a aparecer (os outros: main.PLACA_LONGE).
const NOME_LONGE := 12.0
## A linha de fora do desenho do sino fica a esta fração da borda da imagem.
const BORDA := 0.82
const CONTORNO := 0.035

var main
## [{"alvo", "cor", "raio", "alto", "desvio", "sobe", "contorno", "quer": Callable, "aceso": Callable, "nivel", "no", "pos", "ativo"}]
var itens: Array = []
var _t := 0.0
static var _mats := {}


func montar() -> void:
	var ex = main.exploracao
	for id in ex.terras:
		var d: Dictionary = ex.terras[id]
		var cor: Color = COR_DA_TERRA.get(id, ex.ARTEFATOS[id]["cor"])
		for n in d["pilares"]:
			var i := int(n.get_meta("i"))
			_item(n, BRASA, 2.1, func(): return 0.0 if ex.pilar_aceso(id, i) else 1.0)
		for n in d["pecas"]:
			var i := int(n.get_meta("i"))
			_item(n, cor, 1.6, func(): return 0.0 if ex.peca_achada(id, i) else 1.0)
		if d.has("portal"):
			# aberto, o próprio portal chama a atenção (portal_vfx.gd): fica só a coluna de luz, para quem está longe
			_item(d["portal"], cor, 5.4, func(): return _nivel_portal(id), {"alto": 11.0, "aceso": func(): return ex.portal_aberto(id)})
	for il in ex.ilhotas:
		if il["no"] != null:
			var chave := "segredo:" + String(il["id"])
			_item(il["no"], Color(0.72, 0.6, 1.0), 2.8, func(): return 0.0 if Game.unlocks.has(chave) else 1.0)
	var ru = main.ruinas
	for id in ru.ruinas:
		var cor: Color = COR_DA_TERRA.get(id, ru.RUINAS[id]["cor"])
		for i in 3:
			_item(ru.ruinas[id]["lumes"][i], cor, 1.4, func():
				var r: Dictionary = ru.ruinas[id]
				return 1.0 if r["estado"] in ["quieta", "acesa"] and not r["acesos"][i] else 0.0)
		_item(ru.ruinas[id]["relicario"], cor, 1.7, func(): return 1.0 if ru.ruinas[id]["estado"] == "vencida" else 0.0, {"sobe": 0.2})
	var tr = main.travessia
	for id in tr.ilhas:
		var il: Dictionary = tr.ilhas[id]
		for k in ["cais_c", "cais_i"]:
			# no chão firme, na entrada do cais (o próprio cais fica sobre a água)
			_item(il[k], BRASA, 1.5, func(): return 0.0 if tr.balsa_pronta(id) else 1.0, {"desvio": il[k].get_meta("terra") * 1.8, "contorno": false})
		if il.has("portal_ilha"):
			_item(il["portal_ilha"], BRASA, 2.3, func(): return 0.0 if tr.portal_aceso(id) else 1.0)
	var ma = main.masmorra
	var roxo := Color(0.72, 0.48, 1.0)
	_item(ma.entrada, roxo, 3.0, func(): return 1.0 if ma.aberta() else 0.0, {"alto": 11.0, "aceso": func(): return true})
	_item(ma.bau, roxo, 1.4, func(): return 1.0 if ma.bau.visible else 0.0)


## Portal do Guardião: fraco enquanto faltam peças; aceso com peça para encaixar ou já aberto.
func _nivel_portal(id: String) -> float:
	var ex = main.exploracao
	if ex.arena_vencida(id):
		return 0.0
	return 1.0 if ex.portal_aberto(id) or ex.pecas_na_mao(id) > 0 else FRACO


func _item(alvo: Node3D, cor: Color, raio: float, quer: Callable, op: Dictionary = {}) -> void:
	itens.append({"alvo": alvo, "cor": cor, "raio": raio, "quer": quer, "alto": op.get("alto", 8.0), "desvio": op.get("desvio", Vector3.ZERO),
		"sobe": op.get("sobe", 0.0), "contorno": op.get("contorno", true), "aceso": op.get("aceso", func(): return false), "nivel": 0.0, "no": null, "pos": Vector3.INF, "ativo": false})


## Pontos do chão que têm de ficar à vista (o item e o anel em volta), para pedras.gd. A boca da Fenda muda de
## lugar a cada abertura e o que fica na caverna não tem relevo: ficam de fora.
func chao_livre() -> Array:
	var r: Array = []
	for it in itens:
		var c: Vector3 = it["alvo"].global_position + it["desvio"]
		if c.y < -100.0 or it["alvo"] == main.masmorra.entrada:
			continue
		var raio: float = it["raio"]
		r.append(Vector3(c.x, main.altura(c), c.z))
		var d := minf(1.0, raio)
		while d <= raio + 0.01:
			var n := maxi(8, int(TAU * d / 1.2))
			for k in n:
				var q := c + Vector3(cos(TAU * k / n), 0, sin(TAU * k / n)) * d
				r.append(Vector3(q.x, main.altura(q), q.z))
			d += maxf(0.3, minf(1.2, raio - d)) if d < raio else 1.0
	return r


## O nível que o item deste nó pede agora (para testes); -1 se ele não tem destaque.
func nivel_de(alvo: Node3D) -> float:
	for it in itens:
		if it["alvo"] == alvo:
			return it["quer"].call()
	return -1.0


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_t -= delta
	var confere := _t <= 0.0
	if confere:
		_t = 0.25
	var onde: Vector3 = main.camera.global_position if main.camera != null else main.player.global_position
	for it in itens:
		if confere:
			it["quero"] = float(it["quer"].call())
			_placa(it)
			var perto: bool = it["alvo"].global_position.distance_to(onde) < LONGE
			if it["quero"] > 0.0 and perto and (it["no"] == null or not it["pos"].is_equal_approx(it["alvo"].global_position)):
				_criar(it)
			if it["no"] != null:
				it["no"].visible = perto and (it["quero"] > 0.0 or it["nivel"] > 0.0)
			var sozinho: bool = it["aceso"].call()
			if it.get("sozinho", false) != sozinho:
				it["sozinho"] = sozinho
				if it["no"] != null:
					_aplicar(it)
		if it["no"] == null or is_equal_approx(it["nivel"], it["quero"]):
			continue
		it["nivel"] = move_toward(it["nivel"], it["quero"], delta * 1.6)
		_aplicar(it)


## O nome do que está em destaque aparece de mais longe (main._atualizar_placas lê o meta "longe").
func _placa(it: Dictionary) -> void:
	var ativo: bool = it["quero"] > 0.0
	if ativo == it["ativo"]:
		return
	it["ativo"] = ativo
	for l in it["alvo"].get_children():
		if l is Label3D:
			if ativo:
				l.set_meta("longe", NOME_LONGE)
			else:
				l.remove_meta("longe")


func _aplicar(it: Dictionary) -> void:
	var no: Node3D = it["no"]
	# o que já brilha sozinho dispensa anel, fagulhas e contorno
	var sozinho: bool = it.get("sozinho", false)
	(no.get_node("Anel") as MeshInstance3D).set_instance_shader_parameter("nivel", 0.0 if sozinho else it["nivel"])
	(no.get_node("Anel") as MeshInstance3D).visible = not sozinho
	(no.get_node("Facho") as MeshInstance3D).set_instance_shader_parameter("nivel", it["nivel"])
	(no.get_node("Fagulhas") as CPUParticles3D).emitting = it["quero"] >= 1.0 and not sozinho
	_contornar(it, it["contorno"] and it["quero"] >= 1.0 and not sozinho)


func _criar(it: Dictionary) -> void:
	if it["no"] != null:
		it["no"].queue_free()
	var alvo: Node3D = it["alvo"]
	var cor: Color = it["cor"]
	var raio: float = it["raio"]
	var no := Node3D.new()
	no.name = "Destaque"
	no.set_meta("relevo", true)
	main.add_child(no)
	it["pos"] = alvo.global_position
	it["no"] = no
	it["nivel"] = 0.0
	var pos: Vector3 = alvo.global_position + it["desvio"]
	var chao := Efeitos.malha_chao(main, Vector3(pos.x, alvo.global_position.y, pos.z), raio / BORDA)
	no.global_position = Vector3(pos.x, float(chao[1]) + float(it["sobe"]), pos.z)
	_malha(no, "Anel", chao[0], _material("chao", cor))
	var cil := CylinderMesh.new()
	cil.top_radius = raio * 0.62
	cil.bottom_radius = raio * 0.5
	cil.height = it["alto"]
	cil.radial_segments = 20
	cil.rings = 1
	cil.cap_top = false
	cil.cap_bottom = false
	_malha(no, "Facho", cil, _material("facho", cor)).position.y = float(it["alto"]) * 0.5
	# as fagulhas de quatro pontas dos portais e das orbes, subindo devagar em volta
	var p := CPUParticles3D.new()
	p.name = "Fagulhas"
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 1.3)
	p.mesh = q
	p.material_override = PortalVfx.material_fagulha()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.amount = C.n(9)
	p.lifetime = 2.6
	p.lifetime_randomness = 0.4
	p.particle_flag_align_y = true
	p.direction = Vector3.UP
	p.scale_amount_min = 0.3
	p.scale_amount_max = 0.6
	p.scale_amount_curve = C.curva(1.0, 0.0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.7
	p.emission_ring_height = 0.2
	p.spread = 8.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.3
	p.color = PortalVfx.clara(PortalVfx.viva(cor))
	p.color_ramp = C.rampa(0.95, true)
	p.position.y = 0.3
	no.add_child(p)


func _malha(pai: Node3D, nome: String, m: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nome
	mi.mesh = m
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("nivel", 0.0)
	pai.add_child(mi)
	return mi


## Contorno aceso nas peças do modelo (véus, fogo e runas são malhas simples: ficam de fora).
func _contornar(it: Dictionary, liga: bool) -> void:
	var m: Material = _material("contorno", it["cor"])
	for mi in it["alvo"].find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh is PrimitiveMesh:
			continue
		if liga and mi.material_overlay == null:
			mi.material_overlay = m
		elif not liga and mi.material_overlay == m:
			mi.material_overlay = null


static func _material(tipo: String, cor: Color) -> ShaderMaterial:
	var k := tipo + cor.to_html()
	if not _mats.has(k):
		var m := ShaderMaterial.new()
		match tipo:
			"chao":
				m.shader = CHAO
				m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
			"facho":
				m.shader = FACHO
				m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
			"contorno":
				m.shader = Util.CONTORNO
				m.set_shader_parameter("espessura", CONTORNO)
		m.set_shader_parameter("cor", cor)
		_mats[k] = m
	return _mats[k]
