## Os monstros comuns e quem atira neles, no estilo dos portais, das orbes e dos golpes. SÓ VISUAL: roda em cada máquina, nos
## lugares em que o jogo já desenhava. Os tempos são os de quem chama: o voo do cuspe e do tiro da torre leva o dano em
## `ao_cair` / `ao_chegar`, com ou sem tela.
##   nasce     um redemoinho escuro se abre no chão, a névoa corre para ele e o corpo sobe de dentro
##   morre     o golpe final: cacos dele que voam, fagulhas que sobem e o que sobra no chão
##   desfaz    o corpo caído vira cinza de baixo para cima, na cor dele (depois de Combate.cadaver)
##   cai       bicho sem brasa: pó do chão e pelo
##   prepara, garra, acertou    o golpe dele: a luz se junta, os três riscos no ar e o que fica em quem levou
##   cuspe     da boca ao estouro, em arco; pisca: o Vulto se dobra num ponto e abre em outro; tonto: estrelas em roda
##   tiro_torre, torre_apaga, flecha_sai, flecha_bate, golpe_amigo    quem defende a vila
##   espinhos_sobem, laco_aperta                                      as armadilhas
##   marca_queda, bate_queda                                          a estrela da Chuva de Brasas
##   poco              a boca de névoa no meio do ninho; colosso_chega: o colosso sobe dela; nevoa_do_corpo, brasas_de_chefe: o que eles soltam o tempo todo
## Cada monstro tem a cor dele (`paleta`): a do elemento da terra dele, ou brasa com fumaça roxa nos Enfumados da noite.
## Numa noite de 60: nada sai fora da câmera nem a mais de LONGE m (vfx_basico.gd), só LOTE por JANELA saem inteiros, e
## nenhum acende lâmpada de verdade.
extends RefCounted

const B = preload("res://scripts/vfx_basico.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Elementos = preload("res://scripts/elementos.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")
const VfxElementos = preload("res://scripts/vfx_elementos.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")

const CIMA := Vector3.UP
const LOTE := 4
const JANELA := 140  # ms
const TONTO_MINIMO := 0.45  # s: atordoo mais curto que isto não ganha estrelas
const TETO := 12  # suprema em cima da leva: daí em diante o corpo só cai e se apaga

## Enfumado da noite: brasa por dentro, a fumaça roxa dele por fora.
const NEVOA := {"nucleo": Color(1.0, 0.88, 0.64), "energia": Color(1.0, 0.42, 0.12), "borda": Color(0.2, 0.07, 0.09), "fumaca": Color(0.1, 0.085, 0.135),
	"acento": Color(0.6, 0.42, 0.85), "queimado": Color(0.05, 0.04, 0.07), "materia": "sombra"}
const LODO := {"nucleo": Color(0.94, 1.0, 0.7), "energia": Color(0.62, 0.72, 0.2), "borda": Color(0.13, 0.14, 0.05), "fumaca": Color(0.32, 0.3, 0.21),
	"acento": Color(0.82, 0.92, 0.42), "queimado": Color(0.07, 0.06, 0.03), "materia": "lodo", "materia_a": Color(0.08, 0.07, 0.03), "materia_b": Color(0.36, 0.33, 0.15)}
const ACO := {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.7, 0.8, 0.95), "borda": Color(0.14, 0.17, 0.24), "fumaca": Color(0.5, 0.48, 0.45),
	"acento": Color(0.92, 0.95, 1.0), "queimado": Color(0.08, 0.07, 0.07), "materia": "bronze", "materia_a": Color(0.16, 0.16, 0.18), "materia_b": Color(0.62, 0.63, 0.67)}
const CORDA := {"nucleo": Color(1.0, 0.94, 0.76), "energia": Color(0.86, 0.7, 0.42), "borda": Color(0.24, 0.17, 0.09), "fumaca": Color(0.6, 0.52, 0.4),
	"acento": Color(1.0, 0.85, 0.5), "materia": "fio"}

## O que fica no chão quando ele cai. Quem não está aqui sai pelo elemento.
const RESTO := {"sapinho": "lodo", "sapo_badalo": "lodo", "lodinho": "lodo", "jacare_lodo": "lodo", "mosquito": "lodo", "planta_boca": "lodo", "fungo_musgo": "lodo",
	"aranha_musgo": "lodo", "ferrao_sal": "cristal", "escorpiao_sal": "cristal", "marujo_sal": "cristal", "serpente_sal": "cristal",
	"caranguejo": "pedra", "lagosta": "pedra", "casco_coral": "pedra", "armadura_oca": "pedra", "capitao": "pedra"}
const RESTO_DO_ELEMENTO := {"fogo": "brasa", "gelo": "cristal", "agua": "agua", "terra": "pedra", "sombra": "cinza"}
## Quem bate com o punho, a cabeça ou o casco, em vez de garra e dente.
const PUNHO := ["bruto", "bruto_elite", "bruto_pedra", "ente_gelo", "ente_brasa", "ente_musgo", "vulcao", "escoria", "escorinha", "besouro_raiz", "besouro_gelo",
	"besouro_brasa", "besouro_musgo", "casco_coral", "tatu_rocha", "golem_minerio", "sapo_badalo", "guardiao", "ieti", "javali", "javali_gelo", "javali_brasa",
	"javali_musgo", "capitao", "armadura_oca"]

static var _pals := {}
static var _lotes := {}
static var _cache := {}


# ---------------------------------------------------------------- nascer e morrer

## O monstro que o main acabou de pôr no mapa (noite, chefinho) sai da névoa.
static func surge(e) -> void:
	if C.ok(e):
		nasce(_raiz(e), e.global_position, e.kind, _tam_de(e), e.visual if float(e.voo) <= 0.0 else null)


## Acabou: bicho cai, monstro se desmancha, quem só saiu da vista de todos some na névoa. Vem de enemy._die e, no convidado,
## de main._aplicar_inimigos. Quem morre pela magia profana tem a desintegração dela.
static func fim(e) -> void:
	_de_pe(e.visual)
	if not C.ok(e) or e.has_meta("morte_profana") or float(e.morte_profana) > 0.0:
		return
	var onde: Vector3 = e.global_position + CIMA * float(e.voo)
	if float(e.health) > 0.5:
		some(_raiz(e), onde, e.kind, _tam_de(e))
	elif e.bicho != "":
		cai(_raiz(e), onde, e.base_color, _tam_de(e))
	else:
		morre(_raiz(e), onde, e.kind, _tam_de(e))


## Morto enquanto ainda subia do redemoinho (`nasce`): o corpo acaba de sair na hora, senão cairia afundado no chão.
static func _de_pe(corpo) -> void:
	if corpo == null or not is_instance_valid(corpo) or not corpo.has_meta("subindo"):
		return
	var tw: Tween = corpo.get_meta("subindo")
	corpo.remove_meta("subindo")
	if tw.is_valid():
		tw.kill()
		corpo.position.y = 0.0


## Sai da névoa em `pos`. `tam`: 1 o comum, 2 o chefinho. `corpo`: o visual dele, que sobe de dentro do redemoinho.
static func nasce(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0, corpo: Node3D = null) -> void:
	if not vale(raiz, pos, 2.4 * tam):
		return
	var pal := paleta(kind)
	var nevoa: Color = pal["nevoa"]
	var piso := _piso(raiz, pos)
	if corpo != null:
		corpo.position.y = -1.5 * tam
		var sobe := corpo.create_tween()
		sobe.tween_property(corpo, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		corpo.set_meta("subindo", sobe)
	K.redemoinho(raiz, piso, 1.25 * tam, M._com(pal, {"nucleo": (pal["energia"] as Color).lerp(pal["nucleo"], 0.18), "energia": nevoa.lightened(0.12), "borda": nevoa.darkened(0.72)}),
			{"abre": 0.16, "segura": 0.42, "some": 0.42, "voltas": 1.5, "torce": 1.9, "corpo": 0.92, "brilho": 1.7})
	var inteiro := _cabe("nasce") or tam > 1.5
	_fecha(raiz, piso + CIMA * 0.3 * tam, 1.9 * tam, nevoa, 16 if inteiro else 8, 0.6)
	if not inteiro:
		return
	var j := K.junta(raiz, Vector3.ZERO, 1.7 * tam, 0.5, pal, {"qtd": 11, "bola": false, "largo": 0.045 * sqrt(tam), "viagem": 0.32})
	if j != null:
		j.global_position = piso + CIMA * 0.6 * tam
	C.depois(raiz, 0.46, func() -> void:
		# ele está de pé: a névoa que sobrou se abre no pé dele e solta as fagulhas
		M.poeira(raiz, piso, 0.85 * tam, pal, {"qtd": 9, "alfa": 0.6, "sobe": 0.4, "dura": 0.85, "calor": 0.6, "cor": nevoa.lightened(0.1)})
		_fagulhas(raiz, piso + CIMA * 0.75 * tam, Vector3(0.3, 0.55, 0.3) * tam, pal["energia"], int(11 * tam), 0.42 * sqrt(tam), 0.95, 2.1))


## O golpe que acabou com ele: a estrela, os cacos do corpo e as fagulhas que escapam. O corpo caindo é de Combate.cadaver e o
## fim dele, de `desfaz`.
static func morre(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 2.0 * tam):
		return
	var pal := paleta(kind)
	var piso := _piso(raiz, pos)
	var peito := Vector3(pos.x, maxf(piso.y, pos.y) + 0.8 * tam, pos.z)
	var vez := _vez("morre")
	if vez > TETO and tam <= 1.5:
		return
	var inteiro := vez <= LOTE or tam > 1.5
	_fagulhas(raiz, peito, Vector3(0.28, 0.5, 0.28) * tam, pal["energia"], 15 if inteiro else 7, 0.48 * sqrt(tam), 1.05, 2.9)
	B.cinzas(raiz, peito, (pal["corpo"] as Color).lerp(pal["queimado"], 0.5), 9 if inteiro else 5, 0.4 * tam, 1.3)
	_resto(raiz, piso, pal, tam, inteiro)
	if inteiro:
		_sobe(raiz, peito - CIMA * 0.3 * tam, 0.45 * tam, pal["nevoa"], 7, 0.95)
		_estrela(raiz, peito, 0.8 * tam, pal, 0.13)


## Depois do tombo, o corpo se apaga de baixo para cima com a beira em brasa (vfx_dissolver.gdshader), e do corte saem a cinza,
## a fumaça e as fagulhas dele. Chamar logo depois de Combate.cadaver: com ou sem isto, é ele que leva o nó embora.
static func desfaz(e) -> void:
	var visual: Node3D = e.visual
	if e.bicho != "" or e.kind == "boneco" or visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	var kind: String = e.kind
	var tam := _tam_de(e)
	if not vale(visual, visual.global_position, 2.0 * tam):
		return
	var espera := 0.46  # o tombo de quem não tem esqueleto
	for c in visual.get_children():
		var ap = c.get("_ap")
		if ap is AnimationPlayer and ap.has_animation("morrer"):
			espera = maxf(espera, ap.get_animation("morrer").length * 0.8)
	C.depois(visual, espera, func() -> void: _apaga(visual, kind, tam, 0.95))


static func _apaga(visual: Node3D, kind: String, tam: float, dura: float) -> void:
	var raiz: Node = visual.get_tree().current_scene
	if raiz == null or visual.has_meta("desintegrando"):
		return
	visual.set_meta("desintegrando", true)
	# solto de quem o afundaria no chão no meio do caminho
	visual.reparent(raiz, true)
	var pal := paleta(kind)
	var malhas: Array[MeshInstance3D] = []
	var extras: Array[Node] = []
	MagiaProfana._coletar(visual, malhas, extras)
	var caixa := AABB(visual.global_position - Vector3(0.4, 0, 0.4) * tam, Vector3(0.8, 0.7, 0.8) * tam)
	var tem := false
	for mi in malhas:
		if mi.mesh == null:
			continue
		var b := MagiaProfana._caixa_ossos(mi)
		if b.size == Vector3.ZERO:
			b = mi.global_transform * mi.mesh.get_aabb()
		caixa = caixa.merge(b) if tem else b
		tem = true
	var tw := visual.create_tween().set_parallel(true)
	for mi in malhas:
		if mi.mesh == null:
			continue
		if mi.material_override != null:
			mi.material_override = MagiaProfana._dissolver_de(mi.material_override, pal)
		else:
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, MagiaProfana._dissolver_de(mi.get_active_material(i), pal))
		mi.material_overlay = null
		mi.set_instance_shader_parameter("progresso", 0.0)
		mi.set_instance_shader_parameter("altura_min", caixa.position.y - 0.02)
		mi.set_instance_shader_parameter("altura_max", caixa.end.y + 0.02)
		tw.tween_property(mi, "instance_shader_parameters/progresso", 1.0, dura).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for e in extras:
		if e is CPUParticles3D or e is GPUParticles3D:
			e.set("emitting", false)
		elif e is Light3D:
			tw.tween_property(e, "light_energy", 0.0, dura * 0.5)
	tw.chain().tween_callback(visual.queue_free)
	var vez := _vez("desfaz")
	if vez > TETO and tam <= 1.5:
		return
	var inteiro := vez <= LOTE or tam > 1.5
	var meio := Vector3(clampf(caixa.size.x, 0.4, 5.0), maxf(caixa.size.y, 0.3), clampf(caixa.size.z, 0.4, 5.0)) * 0.36
	var c := caixa.get_center()
	# a mancha fica quando ele já não está
	M.clarao(raiz, _piso(raiz, c), clampf(maxf(meio.x, meio.z) * 0.9, 0.4, 2.2), M._com(pal, {"nucleo": pal["queimado"], "energia": pal["queimado"], "borda": pal["queimado"]}), {"dura": 1.6, "sobe": dura * 0.8, "escurece": 0.6, "tinge": 0.0, "brilho": 0.0, "luz": 0.0})
	var p := _tufos("CinzaSobe", clampf(meio.length() * 0.95, 0.4, 2.4), 9 if inteiro else 5, 1.15)
	p.explosiveness = 0.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = meio
	p.spread = 25.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 1.3
	p.gravity = Vector3(0, 0.9, 0)
	p.tangential_accel_min = -0.8
	p.tangential_accel_max = 0.8
	p.scale_amount_curve = C.curva(0.6, 1.4)
	p.color_ramp = _rampa_nevoa(pal["nevoa"], 0.75)
	_solta(raiz, p, c)
	if inteiro:
		var f := _fagulhas(raiz, c, meio, pal["energia"], int(15 * sqrt(tam)), 0.42 * sqrt(tam), 1.0, 1.8)
		f.explosiveness = 0.0
		var q := B.cinzas(raiz, c, (pal["corpo"] as Color).lerp(pal["queimado"], 0.6), int(14 * sqrt(tam)), 0.3, 1.5)
		q.explosiveness = 0.0
		q.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		q.emission_box_extents = meio


## O que sobra dele no chão, pela matéria.
static func _resto(raiz: Node, piso: Vector3, pal: Dictionary, tam: float, inteiro: bool) -> void:
	var corpo: Color = pal["corpo"]
	var cacos := {"qtd": 8 if inteiro else 4, "tam": 0.13 * tam, "vel": 3.2 * sqrt(tam), "vida": 1.7, "chao": piso.y, "forma": "lasca",
		"cor_a": corpo.darkened(0.6), "cor_b": corpo.lightened(0.14)}
	match String(pal["resto"]):
		"cristal":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"forma": "cristal", "materia": "gelo"}))
			M.clarao(raiz, piso, 0.55 * tam, pal, {"dura": 0.8, "escurece": 0.35, "tinge": 0.35, "brilho": 0.35, "luz": 0.0})
		"pedra":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"materia": "pedra"}))
			M.poeira(raiz, piso, 0.75 * tam, pal, {"qtd": 7, "alfa": 0.45, "sobe": 0.3, "dura": 0.8, "calor": 0.2, "cor": pal["nevoa"]})
		"lodo":
			M.poca(raiz, piso, 0.85 * tam, LODO, {"vida": 2.6, "seca": 1.3, "bolhas": 0.4, "abre": 0.3})
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, LODO, M._com(cacos, {"forma": "gota", "materia": "lodo", "cor_a": corpo.darkened(0.65), "cor_b": corpo}))
		"agua":
			M.poca(raiz, piso, 0.8 * tam, pal, {"vida": 2.2, "seca": 1.2, "bolhas": 0.1, "abre": 0.3, "materia": "agua", "cor_a": Color(0.015, 0.06, 0.085), "cor_b": Color(0.1, 0.27, 0.34)})
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, {"forma": "gota", "materia": "agua", "qtd": 9 if inteiro else 5, "tam": 0.1 * tam, "vel": 3.6, "vida": 1.1,
					"cor_a": Color(0.04, 0.13, 0.17), "cor_b": Color(0.3, 0.52, 0.6)})
		"brasa":
			M.estilhacos(raiz, piso + CIMA * 0.6 * tam, 0.4 * tam, pal, M._com(cacos, {"materia": "magma"}))
			M.clarao(raiz, piso, 0.5 * tam, pal, {"dura": 0.7, "escurece": 0.5, "tinge": 0.15, "brilho": 0.45, "luz": 0.0})
		_:
			M.poeira(raiz, piso, 0.7 * tam, pal, {"qtd": 6, "alfa": 0.5, "sobe": 0.3, "dura": 0.8, "calor": 0.5, "cor": pal["nevoa"]})


## Bicho da mata que caiu: o chão levanta e o pelo voa.
static func cai(raiz: Node, pos: Vector3, cor: Color, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 1.6 * tam):
		return
	var piso := _piso(raiz, pos)
	var terra := M.cor_chao(raiz, piso).lerp(Color(0.46, 0.36, 0.25), 0.65)
	M.poeira(raiz, piso, 1.05 * tam, C.paleta(cor), {"qtd": 12, "alfa": 0.8, "sobe": 0.5, "dura": 1.0, "calor": 0.0, "cor": terra})
	pelo(raiz, piso + CIMA * 0.6 * tam, cor, 10)


## Tufo de pelo que uma mordida ou um tombo arranca.
static func pelo(raiz: Node, pos: Vector3, cor: Color, qtd: int = 7) -> void:
	if not vale(raiz, pos):
		return
	var p := _tufos("Pelo", 0.42, qtd, 1.15)
	p.emission_sphere_radius = 0.25
	p.direction = CIMA
	p.spread = 80.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 2.8
	p.damping_min = 2.0
	p.damping_max = 3.2
	p.gravity = Vector3(0, -2.2, 0)
	p.scale_amount_curve = C.curva(0.55, 0.8)
	p.color_ramp = _rampa_nevoa(cor, 0.95)
	_solta(raiz, p, pos)
	B.cinzas(raiz, pos, cor.lightened(0.15), qtd, 0.35, 0.95)


## Saiu da vista de todos sem morrer: a névoa o leva.
static func some(raiz: Node, pos: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, pos, 2.0 * tam):
		return
	var pal := paleta(kind)
	_fecha(raiz, _piso(raiz, pos) + CIMA * 0.5 * tam, 1.2 * tam, pal["nevoa"], 10, 0.5)


# ---------------------------------------------------------------- o golpe deles

## Vai bater (enemy.mostrar_preparo): a luz corre para a garra, o punho ou a boca, e chega nela na hora do golpe.
static func prepara(e, tempo: float) -> void:
	e.set_meta("preparo_em", Time.get_ticks_msec())
	if tempo < 0.12 or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 30.0) or not _cabe("prepara", 3):
		return
	var s := _tam_de(e)
	var cospe: bool = e.kind == "cuspidor" or e.KINDS[e.kind].has("cuspe")
	var pal: Dictionary = B.viva_de(e.KINDS[e.kind].get("cuspe", Color(1.0, 0.45, 0.15))) if cospe else paleta(e.kind)
	K.junta(e.visual, Vector3(0, 1.05 * s, -0.45 * s) if cospe else Vector3(0, 0.9 * s, -0.4 * s), (0.75 if cospe else 0.95) * sqrt(s), tempo, pal,
			{"qtd": 12, "largo": 0.048 * sqrt(s), "viagem": minf(0.26, tempo * 0.6), "bola": cospe})


## O golpe passa no ar, na frente dele: três garras para quem tem garra, um risco grosso para quem bate com o corpo.
## `confere` (convidado): só se o preparo chegou ao fim; atordoado no meio, ele não bateu.
static func garra(e, confere: bool = false) -> void:
	if confere and Time.get_ticks_msec() - int(e.get_meta("preparo_em", 0)) < float(e.windup_time) * 800.0:
		return
	if e.kind == "cuspidor" or e.KINDS[e.kind].has("cuspe") or float(e.damage) <= 0.0 or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 34.0) or not _cabe("garra"):
		return
	var s := _tam_de(e)
	var pal := paleta(e.kind)
	var frente: Vector3 = -e.visual.global_basis.z * Vector3(1, 0, 1)
	if frente.length() < 0.05:
		return
	frente = frente.normalized()
	var punho: bool = e.kind in PUNHO
	var lado := -1.0 if randf() < 0.5 else 1.0
	var onde := K.de_frente(e.global_position + CIMA * 0.95 * s - frente * 0.15 * s, frente)
	# deitado e um pouco tombado: passa de um ombro para o quadril do outro lado
	var plano := Transform3D(Basis(frente.cross(CIMA) * -1.0, CIMA, frente).orthonormalized(), onde.origin)
	plano.basis = plano.basis * Basis(Vector3.FORWARD, lado * (0.5 if punho else 0.75))
	var raio := (float(e.reach) + float(e.hit_radius) * 0.6) * 0.95
	if punho:
		K.arco(_raiz(e), plano, raio, -1.05 * lado, 1.05 * lado, pal, {"pontas": "lasca", "dentes": 1.1, "grosso": 0.75, "fundo": 0.45, "corpo": 1.0, "tempo": 0.07, "segura": 0.03, "some": 0.18})
	else:
		_garras(_raiz(e), plano, raio, 1.05 * lado, 0.24 * sqrt(s), pal)


## Pétalas viradas para `eixo` (o normal é para cima), com a folha escura por trás.
static func _leque(raiz: Node, onde: Vector3, eixo: Vector3, raio: float, altura: float, pal: Dictionary, op: Dictionary = {}) -> void:
	eixo = eixo.normalized() if eixo.length() > 0.01 else CIMA
	var gira := Basis(Quaternion(CIMA, eixo)) if eixo.dot(CIMA) > -0.999 else Basis(Vector3.RIGHT, PI)
	op = M._com({"petalas": 1.0, "dupla": false}, op)
	if not C.baixa():
		var escura := M._com(pal, {"nucleo": pal["energia"], "energia": pal["borda"], "borda": (pal.get("fumaca", pal["borda"]) as Color).darkened(0.35)})
		var fora := M.petalas(raiz, onde, raio * 1.16, altura * 0.85, escura, M._com(op, {"brilho": 0.35, "corpo": 0.85, "atraso": 0.03, "dura": float(op.get("dura", 0.45)) * 1.15}))
		if fora != null:
			fora.global_basis = gira
	var no := M.petalas(raiz, onde, raio, altura, pal, op)
	if no != null:
		no.global_basis = gira


static func _estrela(raiz: Node, onde: Vector3, tam: float, pal: Dictionary, dura: float) -> void:
	var no := K.estrela(raiz, Vector3.ZERO, tam, pal, {"dura": dura, "giro": randf() * PI})
	if no != null:
		no.global_position = onde


## Três riscos finos lado a lado, o do meio mais comprido. Eles se afastam no plano do golpe e para fora dele: de qualquer
## lado que se olhe são três.
static func _garras(raiz: Node, plano: Transform3D, raio: float, meia_volta: float, vao: float, pal: Dictionary) -> void:
	for i in 3:
		var fora := i - 1
		var t := plano
		t.origin += plano.basis.y * vao * 0.7 * fora
		var volta: float = meia_volta * [0.86, 1.0, 0.74][i]
		K.arco(raiz, t, raio + vao * 1.15 * fora, -volta, volta, pal,
				{"pontas": "agulha", "dentes": 0.5, "grosso": 0.27, "fundo": 0.25, "corpo": 1.0, "tempo": 0.06, "segura": 0.05, "some": 0.22, "atraso": 0.012 * i})


## O golpe dele (enemy._strike) alcançou o alvo em `onde`, a `d` m da pele: a marca sai onde os dois se encostam.
static func pegou(e, onde: Vector3, d: float) -> void:
	if not C.ok(e):
		return
	var dir: Vector3 = (onde - e.global_position) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.05 else -e.visual.global_basis.z
	var s := _tam_de(e)
	acertou(_raiz(e), e.global_position + dir * maxf(d, 0.25) + CIMA * (clampf(1.05 * s, 0.7, 1.7) + float(e.voo)), dir, e.kind, s)


## Levou um golpe: pula um pouco do que ele é feito. A luz do golpe é de quem bateu (enemy.reagir).
static func fere(e, de: Vector3, _el: String = "") -> void:
	if e.is_colossus or not C.ok(e) or not vale(e, e.global_position, 0.5) or not _cabe("fere", 5):
		return
	var s := _tam_de(e)
	var pal := paleta(e.kind)
	var corpo: Color = pal["corpo"]
	var dir: Vector3 = (e.global_position - de) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.ZERO
	var o: Vector3 = e.global_position + CIMA * (0.95 * s + float(e.voo))
	var cacos := {"qtd": 4, "tam": 0.085 * sqrt(s), "vel": 3.6, "dir": dir * 0.8, "vida": 0.9, "chao": e.global_position.y, "cor_a": corpo.darkened(0.6), "cor_b": corpo.lightened(0.14)}
	match String(pal["resto"]):
		"cristal":
			M.estilhacos(_raiz(e), o, 0.25 * s, pal, M._com(cacos, {"forma": "cristal", "materia": "gelo"}))
		"pedra":
			M.estilhacos(_raiz(e), o, 0.25 * s, pal, M._com(cacos, {"forma": "lasca", "materia": "pedra"}))
		"lodo", "agua":
			M.estilhacos(_raiz(e), o, 0.25 * s, pal, M._com(cacos, {"forma": "gota", "materia": "lodo" if pal["resto"] == "lodo" else "agua", "qtd": 6}))
		"brasa":
			M.estilhacos(_raiz(e), o, 0.25 * s, pal, M._com(cacos, {"forma": "caco", "materia": "magma"}))
		_:
			if e.bicho != "":
				B.cinzas(_raiz(e), o, corpo, 5, 0.25 * s, 0.8)
			else:
				B.cinzas(_raiz(e), o, corpo.darkened(0.3), 5, 0.25 * s, 0.9)
				_fagulhas(_raiz(e), o, Vector3.ONE * 0.2 * s, pal["energia"], 4, 0.4, 0.6, 2.4)


## Pegou em alguém: `onde` é o ponto do corpo (ou da madeira) e `dir`, para onde foi o golpe.
static func acertou(raiz: Node, onde: Vector3, dir: Vector3, kind: String, tam: float = 1.0) -> void:
	if not vale(raiz, onde, 0.5):
		return
	var pal := paleta(kind)
	dir = (dir * Vector3(1, 0, 1)).normalized() if (dir * Vector3(1, 0, 1)).length() > 0.02 else Vector3.FORWARD
	var s := sqrt(tam)
	M.faiscas(raiz, onde, 0.35 * s, pal, {"qtd": 7, "dir": dir * 0.9, "alto": 0.5, "vida": 0.34})
	if not _cabe("acertou"):
		return
	if kind in PUNHO:
		# o soco abre o ar para o lado de lá do corpo
		_leque(raiz, onde - dir * 0.1, dir + CIMA * 0.5, 0.95 * s, 0.42 * s, pal, {"pontas": "lasca", "boca": 0.2, "dura": 0.3, "corpo": 1.0})
		_estrela(raiz, onde, 0.9 * s, pal, 0.13)
		return
	# três riscos curvos que abraçam o corpo, de um ombro ao quadril do outro lado
	var volta := randf_range(0.55, 0.95) * (1.0 if randf() < 0.5 else -1.0)
	var plano := Transform3D(Basis(dir.cross(CIMA) * -1.0, CIMA, dir).orthonormalized(), onde - dir * 0.75 * s)
	plano.basis = plano.basis * Basis(Vector3.BACK, volta)
	var vira := signf(volta)
	_garras(raiz, plano, 1.05 * s, 0.9 * vira, 0.22 * s, pal)


## Tonto: três estrelas dão a volta por cima da cabeça enquanto durar.
static func tonto(e, tempo: float) -> void:
	if tempo < TONTO_MINIMO or not vale(e, e.global_position, 0.5) or _longe_da_camera(e, 34.0):
		return
	var velho = e.get_node_or_null("Tonto")
	if velho != null:
		if float(velho.resta) > tempo - 0.25:
			return
		velho.name = "TontoVelho"
		velho.queue_free()
	var s := _tam_de(e)
	var no := Roda.new()
	no.name = "Tonto"
	no.resta = tempo
	e.add_child(no)
	no.position = Vector3(0, 1.95 * s, 0)
	var pal := B.viva_de(Color(1.0, 0.78, 0.25))
	for i in 3:
		var a := TAU * i / 3.0
		K.estrela(no, Vector3(cos(a), 0.12 * (i - 1), sin(a)) * 0.42 * sqrt(s), 0.24 * sqrt(s), pal, {"dura": tempo + 0.15, "abre": 0.1, "cheia": true, "giro": a})


## Gira e some no fim (as estrelas de quem está tonto).
class Roda extends Node3D:
	var resta := 1.0

	func _process(delta: float) -> void:
		resta -= delta
		rotation.y += delta * 5.2
		if resta <= 0.0:
			queue_free()


# ---------------------------------------------------------------- cuspe e piscada

## A bola em arco de `de` a `ate`, em 0,7 s (o tempo de sempre). `ao_cair`: o dano, só no anfitrião.
static func cuspe(raiz: Node, de: Vector3, ate: Vector3, cor: Color, ao_cair := Callable()) -> void:
	var no := Node3D.new()
	no.name = "Cuspe"
	raiz.add_child(no)
	no.global_position = de
	if vale(raiz, de.lerp(ate, 0.5), de.distance_to(ate) * 0.5 + 2.5):
		B.cauda(no, cor, 0.25)
		_tinge_cuspe(no.get_node_or_null("Cauda"), cor)
		var pal := B.viva_de(cor)
		var rumo := (ate - de) * Vector3(1, 0, 1)
		_estrela(raiz, de, 0.7, pal, 0.14)
		M.faiscas(raiz, de, 0.25, pal, {"qtd": 6, "dir": (rumo.normalized() + CIMA * 0.8) * 0.9, "vida": 0.3})
	# 0,35 s até o alto e 0,35 s até o chão, na curva de uma bola de verdade
	var alto := 3.0
	var tw := no.create_tween()
	tw.tween_method(func(k: float) -> void: no.global_position = de.lerp(ate, k) + CIMA * alto * 4.0 * k * (1.0 - k), 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void: bate_cuspe(raiz, ate, cor))
	if ao_cair.is_valid():
		tw.tween_callback(ao_cair)
	tw.tween_callback(no.queue_free)


## O lodo é lama fosca, não luz verde; o pó do gelo corre em fios.
static func _tinge_cuspe(cauda: Node, cor: Color) -> void:
	if cauda == null:
		return
	var mat := cauda.dardo.material_override as ShaderMaterial
	match B._elemento_da_cor(cor):
		"gelo":
			mat.set_shader_parameter("fios", 1.0)
		"agua", "terra":
			mat.set_shader_parameter("cor_miolo", cor.lightened(0.4))
			mat.set_shader_parameter("cor_acento", cor.lightened(0.08))
			mat.set_shader_parameter("cor_luz", cor.darkened(0.25))
			mat.set_shader_parameter("cor_borda", cor.darkened(0.8))
			mat.set_shader_parameter("brilho", 0.85)


## Onde o cuspe cai: labareda, cristal, coroa de lodo ou sombra, pela cor dele. Pega 1,2 m, como a conta do anfitrião.
static func bate_cuspe(raiz: Node, onde: Vector3, cor: Color) -> void:
	if not vale(raiz, onde, 2.0):
		return
	var pal := B.viva_de(cor)
	var piso := _piso(raiz, onde)
	var inteiro := _cabe("cuspe")
	var el := B._elemento_da_cor(cor)
	if not el in ["agua", "terra"]:
		M.clarao(raiz, piso, 0.85, pal, {"dura": 0.42, "tinge": 0.55, "escurece": 0.45, "brilho": 0.6, "luz": 0.0})
	match el:
		"gelo":
			pal["materia"] = "gelo"
			M.petalas(raiz, piso, 1.15, 0.7, pal, {"pontas": "agulha", "dura": 0.34, "dupla": false, "corpo": 0.6})
			M.estilhacos(raiz, piso + CIMA * 0.2, 0.4, pal, {"forma": "cristal", "qtd": 7, "tam": 0.1, "vel": 3.4, "vida": 1.0, "chao": piso.y})
			if inteiro:
				M.flor(raiz, piso, 0.8, pal, {"qtd": 8, "altura": 0.6, "vazio": 0.3, "vida": 1.0})
				M.poeira(raiz, piso, 0.8, pal, {"qtd": 7, "alfa": 0.45, "sobe": 0.3, "cor": Color(0.6, 0.74, 0.86)})
		"agua", "terra":
			# lama: a língua é baixa, escura e lisa, e só o fio de cima pega a cor viva
			var lama := M._com(LODO, {"nucleo": cor.lightened(0.12), "energia": cor.darkened(0.38), "borda": cor.darkened(0.86),
					"materia_a": cor.darkened(0.82), "materia_b": cor.darkened(0.42)})
			M.petalas(raiz, piso, 0.8, 0.62, lama, {"pontas": "onda", "petalas": 1.0, "liso": 1.0, "riscos": Vector2(1.6, 0.25), "curva": 1.3, "dura": 0.4, "corpo": 1.0, "brilho": 0.25, "dupla": false})
			M.estilhacos(raiz, piso + CIMA * 0.25, 0.4, lama, {"forma": "gota", "qtd": 9, "tam": 0.11, "vel": 3.8, "vida": 0.9, "chao": piso.y})
			if inteiro:
				M.poca(raiz, piso, 1.05, lama, {"vida": 2.8, "seca": 1.3, "bolhas": 0.6, "abre": 0.25})
		_:
			M.petalas(raiz, piso, 1.2, 1.1, pal, {"pontas": "chama", "dura": 0.44, "corpo": 0.95, "dupla": false})
			M.estilhacos(raiz, piso + CIMA * 0.2, 0.35, pal, {"materia": "magma", "qtd": 6, "tam": 0.09, "vel": 3.4, "vida": 1.0, "chao": piso.y})
			B.nuvem(raiz, piso + CIMA * 0.5, NEVOA["fumaca"], 5, 1.2, 0.3, 0.8, 1.2, 0.7)
			if inteiro:
				M.cratera(raiz, piso, 0.95, pal, {"vida": 2.0, "brilho": 0.8})
	if not el in ["agua", "terra"]:
		B.fagulhas(raiz, piso + CIMA * 0.3, cor, 8 if inteiro else 5, 3.0, 0.08, 0.55, -2.0, 62.0)


## O Vulto se dobra num buraco em `de`, risca o ar e abre em `ate`.
static func pisca(raiz: Node, de: Vector3, ate: Vector3) -> void:
	var pal := paleta("vulto")
	var nevoa: Color = pal["nevoa"]
	var a := vale(raiz, de)
	var b := vale(raiz, ate)
	if a:
		var p := _piso(raiz, de + CIMA * 0.4)
		K.redemoinho(raiz, p, 1.05, M._com(pal, {"nucleo": pal["energia"], "energia": nevoa.lightened(0.15), "borda": Color(0.05, 0.03, 0.09)}),
				{"abre": 0.1, "segura": 0.16, "some": 0.34, "voltas": 2.2, "torce": 2.2, "corpo": 0.92})
		_fecha(raiz, p + CIMA * 0.6, 1.25, nevoa, 12, 0.36)
		var j := K.junta(raiz, Vector3.ZERO, 1.25, 0.26, pal, {"qtd": 11, "largo": 0.05, "viagem": 0.2, "bola": false})
		if j != null:
			j.global_position = p + CIMA * 0.9
	if a or b:
		K.estocada(raiz, de + CIMA * 1.0, ate + CIMA * 1.0, 0.24, pal, {"folhas": 2, "tempo": 0.1, "segura": 0.02, "some": 0.28})
	if b:
		var q := _piso(raiz, ate + CIMA * 0.4)
		M.petalas(raiz, q, 0.95, 1.7, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.5, "curva": 1.1, "sobe": 1.0, "dura": 0.46, "corpo": 0.95})
		B.nuvem(raiz, q + CIMA * 0.9, nevoa, 8, 1.9, 0.34, 0.8, 0.8, 0.85)
		_fagulhas(raiz, q + CIMA * 0.9, Vector3(0.35, 0.6, 0.35), pal["energia"], 14, 0.45, 0.8, 1.9)
		M.poeira(raiz, q, 0.8, pal, {"qtd": 7, "alfa": 0.6, "sobe": 0.35, "cor": nevoa.lightened(0.06)})


# ---------------------------------------------------------------- quem defende a vila

## A torre atira: clarão na boca, o risco e a bola de fogo (ou a pedra, com a brasa fria), e o que ela faz onde bate. `el`: o
## elemento da munição ("" = comum, que sai acesa do braseiro como a de fogo, só que menor). O voo
## leva 0,18 s, como sempre; `ao_chegar`: o dano, só no anfitrião.
static func tiro_torre(raiz: Node, de: Vector3, ate: Vector3, fria: bool, el: String = "", ao_chegar := Callable()) -> void:
	var no := Node3D.new()
	no.name = "TiroTorre"
	raiz.add_child(no)
	no.global_position = de
	var vai := ate - de
	var dir := vai.normalized() if vai.length() > 0.05 else Vector3.FORWARD
	no.look_at_from_position(de, de + dir, CIMA if absf(dir.y) < 0.98 else Vector3.RIGHT)
	var cor := "fogo" if el == "" else el
	var pal := Elementos.paleta(cor)
	var tam := 1.0 if el == "" else 1.3
	var ve := vale(raiz, de.lerp(ate, 0.5), vai.length() * 0.5 + 2.0)
	if ve and fria:
		M.solta(no, "pedregulho", 0.24, pal, {"materia": "pedra"})
		K.estocada(raiz, de, ate, 0.05, M._com(ACO, {"nucleo": Color(0.62, 0.57, 0.5), "energia": Color(0.4, 0.36, 0.31), "borda": Color(0.16, 0.14, 0.13)}),
				{"folhas": 2, "tempo": 0.17, "segura": 0.0, "some": 0.14, "brilho": 0.12})
		B.nuvem(raiz, de, pal["fumaca"], 3, 0.9, 0.22, 0.6, 0.8, 0.6)
	elif ve:
		var cauda := minf(2.6, vai.length() * 0.6)
		var d := VfxTiro.dardo(no, cor, 0.23 * tam, cauda, {"bola": 0.55, "ritmo": 1.4, "brilho": 1.15})
		var mat := d.material_override as ShaderMaterial
		no.create_tween().tween_method(func(k: float) -> void: mat.set_shader_parameter("cauda", minf(cauda, vai.length() * k)), 0.02, 1.0, 0.18)
		K.estocada(raiz, de, ate, 0.075 * tam, pal, {"folhas": 2, "tempo": 0.17, "segura": 0.0, "some": 0.2, "brilho": 0.75})
		if _cabe("torre", 6):
			_estrela(raiz, de + dir * 0.35, tam, pal, 0.14)
			_leque(raiz, de, dir, 0.45, 0.95 * tam, pal, {"pontas": PONTAS_TIRO.get(cor, "chama"), "boca": 0.4, "curva": 1.1, "dura": 0.26, "corpo": 0.9})
			M.faiscas(raiz, de + dir * 0.3, 0.3, pal, {"qtd": 8, "dir": dir * 1.2, "alto": 0.4, "vida": 0.35})
	var tw := no.create_tween()
	tw.tween_property(no, "global_position", ate, 0.18)
	if ao_chegar.is_valid():
		tw.tween_callback(ao_chegar)
	tw.tween_callback(func() -> void:
		if ve and vale(raiz, ate):
			_bate_tiro(raiz, ate, dir, fria, el)
		no.queue_free())


## Ponta das pétalas do tiro, por elemento.
const PONTAS_TIRO := {"gelo": "agulha", "raio": "agulha", "agua": "onda", "terra": "lasca"}

static func _bate_tiro(raiz: Node, onde: Vector3, dir: Vector3, fria: bool, el: String = "") -> void:
	if not el in ["", "fogo"]:
		VfxTiro.toque(raiz, el, onde - dir * 0.3, dir)
		_leque(raiz, onde - dir * 0.3, CIMA * 0.55 - dir, 1.1, 0.8, Elementos.paleta(el), {"pontas": PONTAS_TIRO.get(el, "chama"), "boca": 0.35, "dura": 0.36, "corpo": 0.9})
		return
	var pal := Elementos.paleta("fogo")
	var o := onde - dir * 0.3
	if fria:
		M.estilhacos(raiz, o, 0.3, pal, {"materia": "pedra", "qtd": 7, "tam": 0.09, "vel": 3.6, "dir": dir * -0.4, "vida": 0.9, "chao": onde.y - 1.0})
		B.nuvem(raiz, o, Color(0.5, 0.46, 0.4), 4, 1.3, 0.26, 0.6, 0.5, 0.6)
		return
	_leque(raiz, o, CIMA * 0.55 - dir, 1.0, 0.72, pal, {"pontas": "chama", "boca": 0.35, "dura": 0.4, "corpo": 0.95})
	_estrela(raiz, o, 1.0, pal, 0.12)
	M.faiscas(raiz, o, 0.4, pal, {"qtd": 9, "dir": dir * 0.8, "vida": 0.4})
	if _cabe("bate_torre"):
		B.nuvem(raiz, o + CIMA * 0.2, pal["fumaca"], 4, 1.1, 0.28, 0.8, 1.3, 0.7)
		M.estilhacos(raiz, o, 0.25, pal, {"materia": "magma", "qtd": 5, "tam": 0.08, "vel": 3.2, "dir": dir * -0.3, "vida": 0.9, "chao": onde.y - 1.0})


## O Pavio abafou a chama da torre: ela engasga, solta o último rolo e as brasas caem.
static func torre_apaga(raiz: Node, pos: Vector3) -> void:
	if not vale(raiz, pos):
		return
	var pal := Elementos.paleta("fogo")
	_fecha(raiz, pos, 1.0, NEVOA["fumaca"], 9, 0.4)
	C.depois(raiz, 0.28, func() -> void:
		B.nuvem(raiz, pos + CIMA * 0.2, Color(0.3, 0.28, 0.32), 9, 1.1, 0.42, 1.4, 1.5, 0.85)
		B.fagulhas(raiz, pos, pal["energia"], 11, 2.4, 0.08, 0.9, -7.0, 70.0)
		B.cinzas(raiz, pos, Color(0.1, 0.09, 0.1), 8, 0.35, 1.3))


## A corda solta a flecha de fogo: a chama do pano estica para a frente e deixa um anel no ar.
static func flecha_sai(raiz: Node, onde: Vector3, dir: Vector3) -> void:
	if not vale(raiz, onde):
		return
	var pal := Elementos.paleta("fogo")
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	_estrela(raiz, onde, 0.75, pal, 0.12)
	_leque(raiz, onde, dir, 0.3, 0.62, pal, {"pontas": "chama", "boca": 0.4, "curva": 1.1, "dura": 0.24, "corpo": 0.9})
	M.faiscas(raiz, onde, 0.2, pal, {"qtd": 7, "dir": dir * 1.3, "alto": 0.3, "vida": 0.35})


## A flecha de fogo crava: o fogo se abre, voa lasca da haste e a brasa cai.
static func flecha_bate(raiz: Node, onde: Vector3, dir: Vector3) -> void:
	if not vale(raiz, onde):
		return
	var pal := Elementos.paleta("fogo")
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.DOWN
	_estrela(raiz, onde, 0.85, pal, 0.14)
	_leque(raiz, onde - CIMA * 0.1, CIMA - dir * 0.45, 0.62, 0.9, pal, {"pontas": "chama", "boca": 0.42, "sobe": 1.0, "dura": 0.45, "corpo": 0.95})
	M.faiscas(raiz, onde, 0.4, pal, {"qtd": 11, "dir": -dir * 0.5 + CIMA * 0.6, "vida": 0.5})
	M.estilhacos(raiz, onde, 0.2, pal, {"materia": "pedra", "forma": "lasca", "qtd": 5, "tam": 0.07, "vel": 3.0, "vida": 0.9, "chao": onde.y - 0.9,
			"cor_a": Color(0.17, 0.11, 0.06), "cor_b": Color(0.52, 0.38, 0.23)})


## Mercador da vila que acerta o monstro com o que tem na mão.
static func golpe_amigo(raiz: Node, onde: Vector3, de: Vector3) -> void:
	if not vale(raiz, onde) or not _cabe("amigo"):
		return
	var pal := B.viva_de(Color(1.0, 0.72, 0.36))
	var dir := (onde - de) * Vector3(1, 0, 1)
	dir = dir.normalized() if dir.length() > 0.02 else Vector3.FORWARD
	var a := randf_range(-0.7, 0.7)
	var eixo := (CIMA.cross(dir) * cos(a) + CIMA * sin(a)) * (0.7 if randf() < 0.5 else -0.7)
	var o := onde - dir * 0.3
	K.estocada(raiz, o - eixo, o + eixo, 0.085, pal, {"folhas": 2, "tempo": 0.03, "segura": 0.03, "some": 0.17})
	_leque(raiz, o, dir + CIMA * 0.4, 0.5, 0.26, pal, {"pontas": "lasca", "boca": 0.2, "dura": 0.24, "corpo": 0.95})
	M.faiscas(raiz, o, 0.3, pal, {"qtd": 6, "dir": dir, "vida": 0.32})


# ---------------------------------------------------------------- armadilhas

## Os espinhos sobem: o aço risca o ar, a terra pula, e no Mestre das Engenhocas uma roda deles sai até onde pega.
static func espinhos_sobem(raiz: Node, pos: Vector3, alcance: float, mestre: bool) -> void:
	if not vale(raiz, pos, alcance):
		return
	var piso := pos
	K.aro(raiz, Transform3D(Basis.IDENTITY, piso + CIMA * 0.28), 0.25, alcance, ACO, {"pontas": "agulha", "dentes": 2.2, "largura": 0.55, "some": 0.26, "abaula": 0.2})
	M.poeira(raiz, piso, alcance * 0.8, ACO, {"qtd": 11, "alfa": 0.55, "sobe": 0.5, "dura": 0.8, "calor": 0.0})
	M.faiscas(raiz, piso + CIMA * 0.35, 0.5, ACO, {"qtd": 11, "dir": CIMA * 0.8, "vida": 0.4})
	var lista: Array = []
	var n := 9 if mestre else 5
	for i in n:
		var a := TAU * (i + randf() * 0.4) / n
		var d := Vector3(cos(a), 0, sin(a))
		lista.append({"pos": piso + d * (alcance * 0.78 if mestre else 0.45), "altura": randf_range(0.75, 1.05) if mestre else randf_range(0.6, 0.85), "largura": 0.16,
			"pende": d * (0.22 if mestre else 0.12), "atraso": 0.012 * i})
	M.espinhos(raiz, lista, ACO, {"vida": 0.55, "brilho": 0.5})


## O laço fecha no pé de quem pisou: a corda corre para o meio e o pó salta.
static func laco_aperta(raiz: Node, pos: Vector3, raio: float) -> void:
	if not vale(raiz, pos, raio):
		return
	var volta: Array = []
	var dobra: Array = []
	for i in 29:
		var a := TAU * i / 28.0
		volta.append(Vector3(cos(a), 0.0, sin(a)) * raio + CIMA * 0.12)
		dobra.append(Vector3(cos(a + 0.4), 0.0, sin(a + 0.4)) * raio * 0.8 + CIMA * (0.3 + 0.08 * sin(a * 3.0)))
	K.linhas(raiz, pos, [volta, dobra], CORDA, {"largo": 0.035, "corda": 1.0, "risca": 0.05, "segura": 0.2, "some": 0.3, "fecha": raio * 0.62, "gira": 0.6})
	M.poeira(raiz, pos, raio * 0.7, CORDA, {"qtd": 9, "alfa": 0.5, "sobe": 0.4, "dura": 0.8, "calor": 0.0})
	B.fagulhas(raiz, pos + CIMA * 0.35, CORDA["acento"], 7, 1.8, 0.07, 0.5, 0.4, 70.0)


# ---------------------------------------------------------------- a Chuva de Brasas

## O lugar marcado no chão, na medida exata de onde fere, e a estrela que desce em diagonal e bate em `atraso` s.
static func marca_queda(raiz: Node, pos: Vector3, tipo: String, raio: float, atraso: float) -> void:
	if not B.vale(raiz, pos, raio + 20.0):
		return
	VfxElementos.aviso(raiz, pos, "fogo" if tipo == "estrela" else "terra", atraso, {"re": raio})
	var pal := Elementos.paleta("fogo" if tipo == "estrela" else "terra")
	var cai := minf(0.95, atraso * 0.55)
	var de := pos + Vector3(randf_range(-12.0, -8.0), 27.0, randf_range(-8.0, 3.0))
	# a estrela acende no céu, treme e se solta
	var e := K.estrela(raiz, Vector3.ZERO, 3.4, B.viva_de(Color(1.0, 0.75, 0.3)), {"dura": atraso - cai + 0.15, "abre": (atraso - cai) * 0.7, "giro": 0.3})
	if e != null:
		e.global_position = de
	VfxElementos.Cometa.lancar(raiz, de, pos + CIMA * 0.2, atraso - cai, cai, raio * 0.26, pal)


static func bate_queda(raiz: Node, pos: Vector3, tipo: String, raio: float) -> void:
	if not B.vale(raiz, pos, raio):
		return
	var estrela := tipo == "estrela"
	var pal := Elementos.paleta("fogo" if estrela else "terra")
	M.impacto(raiz, pos, raio, pal, {"peso": 1.15, "clarao": {"luz": 0.0, "tinge": 0.8, "escurece": 0.5}, "petalas": {"altura": raio * 0.95, "pontas": "chama" if estrela else "lasca", "corpo": 0.95},
			"lajes": {"ergue": raio * 0.15, "vida": 1.3}, "estilhacos": {"qtd": 18, "tam": 0.22, "vel": 9.0, "alto": 1.3}, "poeira": {"qtd": 11}, "cratera": {"vida": 3.0}})
	_estrela(raiz, pos + CIMA * 0.8, raio * 0.75, pal, 0.2)
	B.fagulhas(raiz, pos + CIMA * 0.6, pal["energia"], 24, 6.0, 0.13, 1.1, 1.0, 62.0)
	B.nuvem(raiz, pos + CIMA * 0.8, pal["fumaca"], 9, 2.2, 0.6, 1.2, 1.6, 0.8)


# ---------------------------------------------------------------- colosso

## O poço no meio do ninho, que fica no mapa o tempo todo: a boca escura no chão e duas camadas de névoa que transbordam dela em
## rolos lentos. `raio`: até onde a última ponta de névoa chega. Devolve os materiais, para quem cuida da cor da hora.
static func poco(raiz: Node, centro: Vector3, raio: float = 7.6) -> Array:
	var mats := []
	for i in 2:
		var k := "poco%d" % i
		if not _cache.has(k):
			var m := ShaderMaterial.new()
			m.shader = load("res://scripts/vfx/nevoa_poco.gdshader")
			m.set_shader_parameter("ruidos", M._tex("vfx_ruidos"))
			m.set_shader_parameter("segue", 1.0)
			m.set_shader_parameter("boca", 1.0 - i)
			m.set_shader_parameter("alto", 0.1 + 0.75 * i)
			m.set_shader_parameter("semente", 0.37 * i)
			m.set_shader_parameter("voltas", 0.007 + 0.005 * i)
			m.set_meta("alfa", 0.54 - 0.16 * i)
			m.set_meta("claro", 0.3)  # de noite a névoa da hora é escura demais para se ver no chão
			m.set_shader_parameter("cor", Color(0.88, 0.9, 0.93, float(m.get_meta("alfa"))))
			_cache[k] = m
		mats.append(_cache[k])
		var r := raio * (1.0 - 0.3 * i)
		var mi := M._peca(raiz, "Poco%d" % i, M._grade(Vector2.ONE * r), _cache[k], centro, 0.0)
		mi.scale = Vector3(r, 1.0, r)
		mi.extra_cull_margin = 2.0  # o desenho sobe com o relevo
	return mats


## O colosso sobe do poço de névoa (ou volta dele): o mesmo redemoinho de quem nasce à noite, do tamanho dele e com a luz dele
## nos braços; a névoa de longe corre para dentro, o chão racha e ela estoura para fora.
static func colosso_chega(raiz: Node, pos: Vector3, pal: Dictionary, raio: float = 6.5) -> void:
	if not B.vale(raiz, pos, raio * 5.0):
		return
	var piso := _piso(raiz, pos)
	var nevoa: Color = NEVOA["fumaca"]
	M.clarao(raiz, piso, raio * 0.95, _escura(pal), {"dura": 1.5, "sobe": 0.3, "escurece": 0.8, "tinge": 0.35, "brilho": 0.2, "luz": 0.0})
	K.redemoinho(raiz, piso, raio * 1.1, M._com(pal, {"nucleo": (pal["energia"] as Color).lerp(pal["nucleo"], 0.18), "energia": nevoa.lightened(0.12), "borda": nevoa.darkened(0.72)}),
			{"abre": 0.45, "segura": 0.45, "some": 0.45, "bracos": 6.0, "voltas": 0.8, "torce": 2.3, "corpo": 0.94, "brilho": 0.95})
	_fecha(raiz, piso + CIMA * raio * 0.26, raio * 1.6, nevoa.lightened(0.05), 34, 0.95, 0.4)
	var j := K.junta(raiz, Vector3.ZERO, raio * 1.15, 0.85, pal, {"qtd": 20, "largo": 0.075, "viagem": 0.42, "brilho": 0.75, "bola": false})
	if j != null:
		j.global_position = piso + CIMA * raio * 0.3
	C.depois(raiz, 0.8, func() -> void:
		M.onda(raiz, piso, Vector3.RIGHT, 1.0, raio * 1.7, PI, pal, {"vel": 15.0, "altura": raio * 0.34, "rabo": 2.0})
		M.jato(raiz, piso, raio * 0.62, raio * 0.75, pal, {"dura": 1.0})
		M.lajes(raiz, piso, raio * 0.8, pal, {"vida": 1.8, "ergue": raio * 0.13})
		M.cratera(raiz, piso, raio * 1.15, pal, {"vida": 3.4})
		M.poeira(raiz, piso, raio, pal, {"qtd": 18, "sobe": 1.6, "dura": 1.6})
		B.fagulhas(raiz, piso + CIMA * raio * 0.3, pal["energia"], 26, 7.0, 0.2, 1.4, 2.0, 55.0))


# ---------------------------------------------------------------- o que eles soltam o tempo todo

## Névoa que escorre do corpo e fica para trás quando ele anda. `raio` e `tam` (de um tufo) em metros. Quem chama põe na cena.
static func nevoa_do_corpo(cor: Color, raio: float, tam: float, qtd: int, alfa: float, sobe: float = 0.25) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Nevoa"
	p.amount = maxi(1, qtd)
	p.lifetime = 1.6
	p.lifetime_randomness = 0.25
	p.preprocess = p.lifetime  # já nasce com o ciclo cheio
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio
	p.direction = CIMA
	p.spread = 35.0
	p.initial_velocity_min = 0.15
	p.initial_velocity_max = 0.45
	p.gravity = Vector3(0, sobe, 0)
	p.tangential_accel_min = -0.5
	p.tangential_accel_max = 0.5
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.25
	p.scale_amount_curve = C.curva(0.55, 1.5)
	p.mesh = M.tufo(snappedf(tam, 0.05))
	p.color_ramp = _rampa_nevoa(cor, alfa)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# liga no fim do quadro: quem cria o monstro só o põe no lugar depois de `add_child`, e o ciclo cheio nascia no meio da vila
	p.emitting = false
	p.ready.connect(func() -> void: p.set_deferred("emitting", true), CONNECT_ONE_SHOT)
	return p


## O chefinho da noite: brasas que sobem em roda e a névoa quente que ele arrasta.
static func brasas_de_chefe(visual: Node3D, s: float) -> void:
	Fx.embers(visual, Vector3(0, 1.4 * s, 0), 0.7 * s, 18)
	var p := nevoa_do_corpo(Color(0.115, 0.05, 0.05), 0.45 * s, 0.85 * s, C.n(9), 0.8, 0.5)
	p.position = Vector3(0, 0.25 * s, 0)
	visual.add_child(p)


## Veterano das terras distantes (perigo.gd): fagulhas e névoa na cor do elemento e uma caveirinha em cima da cabeça.
static func veterano(e, el: String, s: float) -> void:
	var pal := Elementos.paleta(el)
	Fx.embers(e.visual, Vector3(0, 0.9 * s, 0), 0.55 * s, C.n(10)).color = Elementos.cor(el)
	var p := nevoa_do_corpo(pal["borda"], 0.5 * s, 0.8 * s, C.n(7), 0.6, 0.35)
	p.position = Vector3(0, 0.3 * s, 0)
	e.visual.add_child(p)
	if DisplayServer.get_name() == "headless":
		return
	var sel := Sprite3D.new()
	sel.name = "Caveira"
	sel.texture = load("res://assets/interface/mapa/caveira.png")
	sel.pixel_size = 0.42 / 48.0
	sel.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sel.modulate = Color.WHITE.lerp(Elementos.cor(el), 0.35)
	sel.render_priority = 2
	sel.position = Vector3(0, e.altura_do_corpo() + e.ACIMA_DA_CABECA + 0.37, 0)  # logo acima da barra de vida
	e.add_child(sel)


# ---------------------------------------------------------------- ajudantes

static func _raiz(e) -> Node:
	return e.main if e.main != null else e.get_parent()


## Cores de cada monstro: as do elemento dele ou as do Enfumado, com "corpo" (a cor da pele) e "resto" (o que ele deixa).
static func paleta(kind: String) -> Dictionary:
	if not _pals.has(kind):
		var el := Elementos.do_inimigo(kind)
		var resto := String(RESTO.get(kind, RESTO_DO_ELEMENTO.get(el, "cinza")))
		var p: Dictionary = (LODO if resto == "lodo" else (NEVOA if el == "" else Elementos.paleta(el))).duplicate()
		var todos: Dictionary = load("res://scripts/enemy.gd").KINDS
		p["corpo"] = todos[kind]["cor"] if todos.has(kind) else p["borda"]
		p["resto"] = resto
		# a fumaça clara dos elementos (gelo, terra, água) vira algodão no sol: aqui ela puxa para a borda escura
		var f: Color = p["fumaca"]
		p["nevoa"] = f.lerp(p["borda"], clampf(f.get_luminance() * 1.3 - 0.1, 0.0, 0.7)) if f.get_luminance() > 0.06 else f.lightened(0.04)
		_pals[kind] = p
	return _pals[kind]


## Vale desenhar? Com tela, a menos de vfx_basico.LONGE m e dentro do que a câmera vê (com `raio` m de folga).
static func vale(raiz: Node, pos: Vector3, raio: float = 1.0) -> bool:
	if not B.vale(raiz, pos, raio):
		return false
	var cam := raiz.get_viewport().get_camera_3d()
	if cam == null:
		return true
	for plano in cam.get_frustum():
		if plano.distance_to(pos) > raio + 1.5:
			return false
	return true


## Ainda cabe um efeito inteiro de `qual` nesta janela?
static func _cabe(qual: String, lote: int = LOTE) -> bool:
	return _vez(qual) <= lote


## Quantos de `qual` já saíram nesta janela, com este.
static func _vez(qual: String) -> int:
	var agora := Time.get_ticks_msec()
	var l: Array = _lotes.get(qual, [0, 0])
	if agora - int(l[0]) > JANELA:
		l = [agora, 0]
	l[1] = int(l[1]) + 1
	_lotes[qual] = l
	return int(l[1])


static func _longe_da_camera(no: Node3D, d: float) -> bool:
	var cam := no.get_viewport().get_camera_3d()
	return cam != null and cam.global_position.distance_to(no.global_position) > d


## Escala do corpo dele (1 = o Enfumado, 1,6 m).
static func _tam_de(e) -> float:
	return clampf(float(e.KINDS[e.kind].get("escala", 1.0)), 0.55, 2.4)


static func _piso(raiz: Node, pos: Vector3) -> Vector3:
	return Vector3(pos.x, B._chao(raiz, pos + CIMA * 0.6), pos.z)


## Paleta de coisa apagada: a mancha no chão fica escura, com um fio de cor.
static func _escura(pal: Dictionary) -> Dictionary:
	var f: Color = pal["fumaca"]
	return M._com(pal, {"nucleo": (pal["energia"] as Color).darkened(0.2), "energia": f.darkened(0.35), "borda": f.darkened(0.7)})


## Tufos que nascem em roda e correm para o meio, em parafuso, subindo um pouco: a névoa se juntando.
## `tufo`: tamanho de cada um, em raios (o centro dele fica a uns 0,4 do tamanho do chão, senão o chão o corta reto).
static func _fecha(raiz: Node, pos: Vector3, raio: float, cor: Color, qtd: int, dura: float, tufo: float = 0.62) -> void:
	var p := _tufos("NevoaFecha", raio * tufo, qtd, dura)
	p.explosiveness = 0.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = CIMA
	p.emission_ring_height = raio * 0.12
	p.emission_ring_radius = raio
	p.emission_ring_inner_radius = raio * 0.72
	p.spread = 25.0
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	var puxa := 2.0 * raio / (dura * dura)
	p.radial_accel_min = -puxa * 1.05
	p.radial_accel_max = -puxa * 0.8
	p.tangential_accel_min = puxa * 0.35
	p.tangential_accel_max = puxa * 0.6
	p.gravity = Vector3(0, 0.9 * raio / dura, 0)
	p.scale_amount_curve = C.curva(1.05, 0.55)
	p.color_ramp = _rampa_nevoa(cor, 0.85)
	_solta(raiz, p, pos)


## Tufos que largam o corpo e sobem se abrindo: ele virando fumaça.
static func _sobe(raiz: Node, pos: Vector3, raio: float, cor: Color, qtd: int, dura: float) -> void:
	var p := _tufos("CinzaSobe", raio * 1.35, qtd, dura)
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = raio * 0.8
	p.spread = 30.0
	p.initial_velocity_min = raio * 1.6
	p.initial_velocity_max = raio * 4.2
	p.damping_min = raio * 1.0
	p.damping_max = raio * 2.4
	p.tangential_accel_min = -raio * 1.6
	p.tangential_accel_max = raio * 1.6
	p.gravity = Vector3(0, raio * 1.4, 0)
	p.scale_amount_curve = C.curva(0.7, 1.45)
	p.color_ramp = _rampa_nevoa(cor, 0.88)
	_solta(raiz, p, pos)


## Fagulhas dos portais que saem do volume de um corpo e sobem se apagando.
static func _fagulhas(raiz: Node, pos: Vector3, meio: Vector3, cor: Color, qtd: int, tam: float, vida: float, vel: float) -> CPUParticles3D:
	var p := B.fagulhas_sempre(cor, qtd, 0.1, tam, vel, vida)
	p.one_shot = true
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = meio
	p.spread = 32.0
	p.damping_min = vel * 0.3
	p.damping_max = vel * 0.7
	p.emitting = false
	_solta(raiz, p, pos)
	return p


static func _tufos(nome: String, tam: float, qtd: int, dura: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = nome
	p.mesh = M.tufo(snappedf(clampf(tam, 0.3, 8.0), 0.1))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.one_shot = true
	p.emitting = false
	p.amount = C.n(maxi(3, qtd))
	p.lifetime = dura
	p.lifetime_randomness = 0.25
	p.direction = CIMA
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.anim_speed_min = 1.0
	p.anim_speed_max = 1.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.3
	return p


static func _solta(raiz: Node, p: CPUParticles3D, pos: Vector3) -> void:
	raiz.add_child(p)
	p.global_position = pos
	p.emitting = true
	B._solta_depois(p, p.lifetime * 2.0 + 0.2)


## Entra depressa, escurece e some.
static func _rampa_nevoa(cor: Color, a: float) -> Gradient:
	var k := "%s|%.2f" % [cor.to_html(false), a]
	if not _cache.has(k):
		var g := Gradient.new()
		g.set_color(0, Color(cor.lightened(0.1), 0.0))
		g.set_color(1, Color(cor.darkened(0.4), 0.0))
		g.add_point(0.2, Color(cor.lightened(0.06), a))
		g.add_point(0.68, Color(cor.darkened(0.15), a * 0.85))
		_cache[k] = g
	return _cache[k]


# ---------------------------------------------------------------- mostruário (tests/palco_mundo.tscn)

const MOSTRA := ["nasce", "nasce_gelo", "nasce_chefe", "morre", "morre_fogo", "morre_gelo", "morre_lodo", "morre_pedra", "morre_agua", "morre_sombra", "animal",
	"prepara", "garra", "punho", "acertou", "pancada", "cuspe_fogo", "cuspe_gelo", "cuspe_lodo", "pisca", "tonto", "torre", "torre_fria", "torre_fogo", "torre_gelo", "torre_agua", "torre_raio", "torre_terra", "torre_sombra", "torre_apaga",
	"flecha_sai", "flecha_bate", "amigo", "armadilha", "armadilha_mestre", "laco", "estrela", "estrela_bate", "poco", "colosso", "corpo_enfumado", "corpo_vulto", "corpo_chefe"]


static func mostra(raiz: Node, nome: String, pos: Vector3) -> void:
	var peito := pos + CIMA
	match nome:
		"nasce", "nasce_gelo", "nasce_chefe":
			var k: String = {"nasce": "enfumado", "nasce_gelo": "cuspidor_geada", "nasce_chefe": "bruto_elite"}[nome]
			nasce(raiz, pos, k, 1.9 if nome == "nasce_chefe" else 1.0, _boneco(raiz, k, pos).visual)
		"morre", "morre_fogo", "morre_gelo", "morre_lodo", "morre_pedra", "morre_agua", "morre_sombra":
			var k: String = {"morre": "enfumado", "morre_fogo": "lobo_brasa", "morre_gelo": "lobo_gelo", "morre_lodo": "lodinho", "morre_pedra": "bruto_pedra",
					"morre_agua": "peixe_homem", "morre_sombra": "vulto"}[nome]
			var e = _boneco(raiz, k, pos)
			morre(raiz, pos, k, _tam_de(e))
			e.Combate.cadaver(e.visual, pos + Vector3(1.0, 0, 1.5), false)
			desfaz(e)
			e.queue_free()
		"animal":
			cai(raiz, pos, Color(0.5, 0.36, 0.26))
		"prepara", "garra", "punho", "tonto":
			var e = _boneco(raiz, "bruto" if nome == "punho" else "rastejante" if nome == "garra" else "enfumado", pos)
			match nome:
				"prepara":
					prepara(e, 0.5)
				"tonto":
					tonto(e, 2.0)
				_:
					garra(e)
		"acertou":
			acertou(raiz, peito, Vector3(1, 0, 0.3), "enfumado")
		"pancada":
			acertou(raiz, peito, Vector3(1, 0, 0.3), "bruto_pedra", 1.5)
		"cuspe_fogo", "cuspe_gelo", "cuspe_lodo":
			var cor: Color = {"cuspe_fogo": Color(1.0, 0.45, 0.15), "cuspe_gelo": Color(0.6, 0.85, 1.0), "cuspe_lodo": Color(0.45, 0.6, 0.25)}[nome]
			cuspe(raiz, pos + Vector3(-4.0, 1.1, 0.5), pos + Vector3(0.6, 0.3, 0.0), cor)
		"pisca":
			pisca(raiz, pos + Vector3(-2.2, 0, 0.4), pos + Vector3(2.0, 0, -0.2))
		"torre", "torre_fria", "torre_fogo", "torre_gelo", "torre_agua", "torre_raio", "torre_terra", "torre_sombra":
			var el := nome.trim_prefix("torre").trim_prefix("_")
			tiro_torre(raiz, pos + Vector3(-5.0, 4.0, -1.0), peito, el == "fria", el if Elementos.existe(el) else "")
		"torre_apaga":
			torre_apaga(raiz, pos + CIMA * 1.6)
		"flecha_sai":
			flecha_sai(raiz, peito + CIMA * 0.4, Vector3(1, 0.5, 0.2))
		"flecha_bate":
			flecha_bate(raiz, peito, Vector3(1, -0.6, 0.1))
		"amigo":
			golpe_amigo(raiz, peito, pos + Vector3(-1.5, 1, 0.3))
		"armadilha", "armadilha_mestre":
			espinhos_sobem(raiz, pos, 3.0 if nome == "armadilha_mestre" else 1.4, nome == "armadilha_mestre")
		"laco":
			laco_aperta(raiz, pos, 1.3)
		"estrela":
			marca_queda(raiz, pos, "estrela", 3.2, 1.8)
			C.depois(raiz, 1.8, func() -> void: bate_queda(raiz, pos, "estrela", 3.2))
		"estrela_bate":
			bate_queda(raiz, pos, "estrela", 3.2)
		"poco":
			poco(raiz, pos)
		"colosso":
			colosso_chega(raiz, pos, load("res://scripts/vfx_colossos.gd").paleta("eco"))
		"corpo_enfumado", "corpo_vulto", "corpo_chefe":
			_boneco(raiz, {"corpo_enfumado": "enfumado", "corpo_vulto": "vulto", "corpo_chefe": "bruto_elite"}[nome], pos)


## Um monstro de verdade parado no palco (sem pensar nem bater), para dar o tamanho.
static func _boneco(raiz: Node, kind: String, pos: Vector3):
	var e = load("res://scripts/enemy.gd").new()
	e.kind = kind
	raiz.add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	e.visual.rotation.y = -0.9
	return e
