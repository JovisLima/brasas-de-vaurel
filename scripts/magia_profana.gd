## Magia profana do Cetro de Brasa Negra (Especial "Orbe Profano" / Suprema "Eclipse Profano"), com as peças das outras
## habilidades (vfx_malhas.gd, vfx_cortes.gd). SÓ VISUAL: roda em cada máquina, não mexe em vida nem em dano (a lógica
## fica no anfitrião, em hab_arma.gd).
## `escala` 1 = Orbe: núcleo escuro com três línguas de luz, que estoura em espinhos; 2 = Eclipse: sol preto com coroa,
## que abre um buraco de luz negra e se fecha em cima de si mesmo.
## `desintegrar` serve também à morte dos colossos (vfx_colossos.gd).
extends RefCounted

const Efeitos = preload("res://scripts/efeitos.gd")
const Elementos = preload("res://scripts/elementos.gd")
const VfxCamadas = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const G = preload("res://scripts/vfx_golpes.gd")
const SH_DISSOLVER = preload("res://scripts/vfx_dissolver.gdshader")

const CIMA := Vector3.UP
## Do meio do quadro até a beira, em metros, para `escala` 1 e 2.
const TAM_ORBE := 0.62
const TAM_SOL := 1.15
## Quanto o sol preto sobe acima da ponta do cetro enquanto se junta.
const SOL_ALTO := 1.25

static var _cache := {}


# ---------------------------------------------------------------- API

## Força que se junta na ponta do cetro de `alvo` e anda com ela; sem corpo, em `offset` (local dele). Some ao fim de
## `dur`: daí em diante é o orbe.
static func acumulo(raiz: Node, alvo: Node3D, offset: Vector3, dur: float = 0.6, escala: float = 1.0) -> Node3D:
	if not _ok(raiz) or not _ok(alvo):
		return null
	var sol := escala > 1.5
	var pal := _pal()
	var no := Acumulo.new()
	no.name = "AcumuloProfano"
	no.ponta = alvo
	no.offset = offset
	var corpo = alvo.get("corpo")
	if corpo != null and corpo.punho is Node3D and (corpo.punho as Node3D).is_inside_tree():
		no.ponta = corpo.punho
		no.offset = Vector3(0, float(corpo.comprimento) * 0.95, 0)
	no.dura = dur
	no.alto = SOL_ALTO if sol else 0.0
	raiz.add_child(no)
	no.bola = _bola(no, TAM_SOL if sol else TAM_ORBE, sol)
	if sol:
		var pes := alvo.global_position
		K.circulo(raiz, pes, 2.9, "lua", pal, {"partes": 8.0, "abre": dur * 0.55, "segura": dur * 0.45, "some": 0.4, "enche": 0.3, "gira": 0.12})
		var fios: Array = []
		for i in 9:
			var a := TAU * i / 9.0
			var p: Array = []
			for j in 11:
				var k := j / 10.0
				var r := 2.7 * pow(1.0 - k, 0.7) + 0.15
				p.append(Vector3(sin(a + k * 1.4) * r, 0.1 + 3.3 * k * k, cos(a + k * 1.4) * r))
			fios.append(p)
		K.linhas(raiz, pes, fios, pal, {"largo": 0.07, "risca": dur * 0.42, "rabo": 0.55, "segura": 0.0, "some": 0.15, "intervalo": dur * 0.035, "afina": 0.35})
	return no


## O orbe voa reto de `de` até `ate` a `vel` m/s e se apaga ao chegar (quem chama dispara `explosao`). Para cortar antes,
## `apagar_orbe(no)`.
static func orbe(raiz: Node, de: Vector3, ate: Vector3, vel: float = 18.0, escala: float = 1.0) -> Node3D:
	if not _ok(raiz) or de.distance_to(ate) < 0.05:
		return null
	var sol := escala > 1.5
	var pal := _pal()
	var no := Voo.new()
	no.name = "OrbeProfano"
	no.de = de
	no.ate = ate
	no.tempo = de.distance_to(ate) / maxf(0.1, vel)
	no.pal = pal
	no.sol = sol
	raiz.add_child(no)
	no.global_position = de
	no.bola = _bola(no, TAM_SOL if sol else TAM_ORBE, sol)
	# a cauda: três fitas de luz torcidas que correm atrás dele
	var fitas: Array = []
	for i in 3:
		fitas.append(K.helice(0.42 if sol else 0.24, 0.02, 3.6 if sol else 2.3, 1.1, TAU * i / 3.0, 0.0))
	no.cauda = K.linhas(no, K.de_frente(de, de - ate), fitas, pal, {"largo": 0.15 if sol else 0.09, "risca": 0.08, "segura": no.tempo, "some": 0.15, "gira": 2.2, "afina": 0.6})
	return no


## Fim do orbe (quando ele acerta algo antes de chegar): para e se fecha.
static func apagar_orbe(no: Node3D) -> void:
	if no == null or not is_instance_valid(no) or no.has_meta("apagando"):
		return
	no.set_meta("apagando", true)
	no.set_process(false)
	for c in no.get_children():
		c.visible = false
	no.get_tree().create_timer(0.1, false).timeout.connect(no.queue_free)


## O orbe estoura no chão em `pos`. `raio`: o mesmo do dano.
static func explosao(raiz: Node, pos: Vector3, raio: float = 2.0, escala: float = 1.0) -> void:
	if not _ok(raiz):
		return
	var pal := G.com_chao(_pal(), raiz, pos)
	var no := Node3D.new()
	no.name = "ExplosaoProfana"
	raiz.add_child(no)
	no.global_position = pos
	no.get_tree().create_timer(3.5, false).timeout.connect(no.queue_free)
	if escala > 1.5:
		_eclipse(no, pos, raio, pal)
	else:
		_espinhos(no, pos, raio, pal)


## Orbe: três línguas de luz se abrem em roda e uma flor de espinhos negros rebenta do chão, de dentro para fora.
static func _espinhos(no: Node3D, pos: Vector3, raio: float, pal: Dictionary) -> void:
	M.impacto(no, pos, raio * 0.6, pal, {"clarao": M._com(G.CHAO, {"raio2": raio * 0.8, "escurece": 0.8}), "peso": 0.9, "petalas": {"pontas": "agulha"}, "lajes": false,
			"cratera": {"vida": 1.9}, "poeira": {"cor": pal["fumaca"], "alfa": 0.6}})
	M.flor(no, pos, raio * 0.78, pal, {"qtd": 17, "altura": raio * 0.62, "pende": 0.95, "vazio": 0.12, "aneis": 2, "onda": 0.1, "vida": 0.75, "some": 0.45, "brilho": 0.9})
	var giro := randf() * TAU
	for i in 3:
		var a := giro + TAU * i / 3.0
		K.arco(no, Transform3D(Basis.IDENTITY, pos + CIMA * (0.9 + 0.12 * i)), raio * 0.95, a, a + 1.75, pal, {"pontas": "chama", "dentes": 1.6, "grosso": 0.9, "fundo": 0.7, "lambe": 0.8,
				"tempo": 0.09, "some": 0.34, "folhas": 1, "corpo": 1.0})


## Eclipse: o sol preto incha até quase o tamanho do dano, a coroa arde em volta, e ele se fecha num ponto.
static func _eclipse(no: Node3D, pos: Vector3, raio: float, pal: Dictionary) -> void:
	var meio := pos + CIMA * raio * 0.5
	var sol := _bola(no, raio * 1.25, true)
	sol.global_position = meio
	sol.scale = Vector3.ONE * 0.3
	var tw := sol.create_tween()
	tw.tween_property(sol, "scale", Vector3.ONE * 1.12, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(sol, "scale", Vector3.ONE, 0.12)
	tw.tween_interval(0.34)
	tw.tween_property(sol, "scale", Vector3.ONE * 0.02, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(sol.queue_free)
	var ponto := no.to_local(meio)
	K.junta(no, ponto, raio * 1.1, 0.45, pal, {"qtd": 34, "largo": 0.09, "viagem": 0.24, "bola": false, "atraso": 0.3})
	K.estrela(no, ponto, raio * 0.75, pal, {"dura": 0.32, "atraso": 0.74, "comprida": 1.6})
	M.petalas(no, pos, raio * 0.8, raio * 0.95, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.8, "curva": 1.1, "sobe": 0.9, "dura": 0.62, "corpo": 1.0, "cor_miolo": pal["energia"]})
	K.aro(no, Transform3D(Basis.IDENTITY, pos + CIMA * 0.25), 0.8, raio * 1.3, pal, {"pontas": "agulha", "largura": 1.3, "some": 0.45, "dupla": 1.0})
	K.aro(no, Transform3D(Basis.IDENTITY, pos + CIMA * 0.3), raio * 1.2, 0.4, pal, {"pontas": "chama", "largura": 1.1, "some": 0.4, "atraso": 0.5})
	M.clarao(no, pos, raio * 0.75, pal, M._com(G.CHAO, {"raio2": raio, "escurece": 1.0, "tinge": 0.6, "dura": 1.3}))
	M.cratera(no, pos, raio * 1.15, pal, {"abre": 0.25, "vida": 3.0, "brilho": 1.2})
	M.estilhacos(no, pos, raio * 0.5, pal, {"qtd": 18, "tam": 0.2, "vel": 6.5})
	M.poeira(no, pos, raio * 0.95, pal, {"qtd": 18, "cor": pal["fumaca"], "alfa": 0.7, "tam": 1.4, "atraso": 0.05, "sobe": 1.2})


## Desintegração (morte pela magia): troca os materiais das malhas de `visual` pelo vfx_dissolver preservando
## textura/cor, come o corpo de baixo para cima em `dur` s (Especial 1,4; Suprema 1,8), solta cinzas roxas que
## sobem e no fim faz queue_free do `visual`. Use NO LUGAR de Combate.cadaver. O `visual` é solto da lógica aqui
## (reparent para a cena), então o nó do inimigo já pode sumir.
## `pal` (opcional) troca as cores: chaves de VfxCamadas.paleta + "queimado" (faixa queimada); vazio = sombra.
static func desintegrar(visual: Node3D, dur: float = 1.4, pal: Dictionary = {}) -> void:
	if visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	var raiz: Node = visual.get_tree().current_scene
	if raiz == null:
		return
	if visual.has_meta("desintegrando"):
		return
	visual.set_meta("desintegrando", true)
	if visual.get_parent() != raiz:
		visual.reparent(raiz, true)
	var malhas: Array[MeshInstance3D] = []
	var extras: Array[Node] = []
	_coletar(visual, malhas, extras)
	var caixa := AABB(visual.global_position - Vector3(0.5, 0, 0.5), Vector3(1, 2, 1))
	var tem := false
	for mi in malhas:
		if mi.mesh == null:
			continue
		var b: AABB = _caixa_ossos(mi)
		if b.size == Vector3.ZERO:
			b = mi.global_transform * mi.mesh.get_aabb()
		caixa = b if not tem else caixa.merge(b)
		tem = true
	var hmin := caixa.position.y - 0.02
	var hmax := caixa.end.y + 0.02
	for mi in malhas:
		if mi.mesh == null:
			continue
		if mi.material_override != null:
			# mantém material_override (scripts do corpo ainda podem escrever parâmetros nele sem erro)
			mi.material_override = _dissolver_de(mi.material_override, pal)
		else:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, _dissolver_de(mi.get_active_material(s), pal))
		# o contorno (Util.realcar, material_overlay) desenharia o corpo inteiro por cima dos buracos
		mi.material_overlay = null
		mi.set_instance_shader_parameter("progresso", 0.0)
		mi.set_instance_shader_parameter("altura_min", hmin)
		mi.set_instance_shader_parameter("altura_max", hmax)
	var tw := visual.create_tween().set_parallel(true)
	for mi in malhas:
		tw.tween_property(mi, "instance_shader_parameters/progresso", 1.0, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# fumaças/luzes do próprio corpo param
	for e in extras:
		if e is CPUParticles3D or e is GPUParticles3D:
			e.set("emitting", false)
		elif e is Light3D:
			tw.tween_property(e, "light_energy", 0.0, dur * 0.5)
	tw.chain().tween_callback(visual.queue_free)
	# animação de morte, se o corpo tiver (tools/blender)
	for c in visual.get_children():
		if c.has_method("morrer"):
			c.morrer()
			break
	_cinzas(raiz, caixa, dur, pal)


# ---------------------------------------------------------------- partes

static func _cinzas(raiz: Node, caixa: AABB, dur: float, pal: Dictionary = {}) -> void:
	pal = M._com(_pal(), pal)
	var negro: Color = pal["fumaca"]
	var borda: Color = pal["borda"]
	var k := clampf(maxf(caixa.size.x, caixa.size.z), 0.5, 4.0)
	var centro := caixa.get_center()
	var base := Vector3(centro.x, caixa.position.y, centro.z)
	var ext := Vector3(caixa.size.x * 0.35, 0.05, caixa.size.z * 0.35)
	var emissores: Array[CPUParticles3D] = []
	# fumaça negra + faíscas roxas/âmbar nascendo na altura do corte e subindo 2–3 m (≤ 40 vivas)
	emissores.append(VfxCamadas.emissor(raiz, "fumaca", false, 0.35 * k, VfxCamadas.n(16), 1.3))
	emissores.append(VfxCamadas.emissor(raiz, "faisca", true, 0.1 * k, VfxCamadas.n(22), 1.1))
	emissores[0].color_initial_ramp = VfxCamadas.sorteio([Color(negro, 0.7), Color(borda, 0.55)], [0.75, 0.25])
	emissores[0].color_ramp = VfxCamadas.rampa(1.0, true)
	emissores[0].scale_amount_curve = VfxCamadas.curva(0.6, 1.5)
	emissores[1].color_initial_ramp = VfxCamadas.sorteio([pal["energia"], pal["acento"]], [0.88, 0.12])
	emissores[1].color_ramp = VfxCamadas.rampa(0.55)
	for e in emissores:
		e.one_shot = false
		e.explosiveness = 0.0
		e.local_coords = false
		e.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		e.emission_box_extents = ext
		e.spread = 20.0
		e.initial_velocity_min = 1.2
		e.initial_velocity_max = 2.0
		e.gravity = Vector3(0, 0.4, 0)
		e.global_position = base
		e.emitting = true
		var tw := e.create_tween()
		tw.tween_property(e, "global_position:y", caixa.end.y, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_callback(e.set.bind("emitting", false))
		tw.tween_interval(1.5)
		tw.tween_callback(e.queue_free)
	# sombra de cinzas no chão, some ~1 s depois do corpo
	Efeitos.chao(raiz, base, "brilho", k * 0.6, dur + 1.0, Color(negro, 0.6), false, 0.5, 0.0, 0.5)


# ---------------------------------------------------------------- ajudantes

static func _ok(raiz) -> bool:
	return raiz != null and is_instance_valid(raiz) and raiz.is_inside_tree() and Efeitos.tex("brilho") != null


static func _pal() -> Dictionary:
	return Elementos.paleta("sombra")


## O orbe ou o sol, sempre de frente para a câmera (`tam`: meia largura em metros).
static func _bola(pai: Node3D, tam: float, sol: bool) -> MeshInstance3D:
	var m := M._mat("orbe_sombra", _pal(), {})
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("modo", 1 if sol else 0)
	var mi := MeshInstance3D.new()
	mi.name = "Bola"
	mi.mesh = M._quadro()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3.ONE * -tam * 1.5, Vector3.ONE * tam * 3.0)
	mi.sorting_offset = 1.2
	pai.add_child(mi)
	return mi


## Textura de ruído (pedaços grandes, sem emenda), gerada uma vez e guardada. Sem asset novo.
static func ruido() -> Texture2D:
	if not _cache.has("ruido"):
		var fn := FastNoiseLite.new()
		fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		fn.seed = 7
		fn.frequency = 0.025
		fn.fractal_type = FastNoiseLite.FRACTAL_FBM
		fn.fractal_octaves = 3
		var img: Image = fn.get_seamless_image(128, 128)
		img.generate_mipmaps()
		_cache["ruido"] = ImageTexture.create_from_image(img)
	return _cache["ruido"]


## Malha com esqueleto: a caixa da malha (pose de repouso) não bate com o corpo de verdade (os ossos escalam e
## movem os vértices). Mede pelos ossos, com folga para a carne em volta. AABB vazia se não tiver esqueleto.
static func _caixa_ossos(mi: MeshInstance3D) -> AABB:
	if mi.skin == null:
		return AABB()
	var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if sk == null or sk.get_bone_count() < 2:
		return AABB()
	var cx := AABB(sk.global_transform * sk.get_bone_global_pose(0).origin, Vector3.ZERO)
	for i in sk.get_bone_count():
		cx = cx.expand(sk.global_transform * sk.get_bone_global_pose(i).origin)
	var folga := maxf(0.15, cx.size.y * 0.12)
	return cx.grow(folga)


static func _coletar(n: Node, malhas: Array[MeshInstance3D], extras: Array[Node]) -> void:
	if n is MeshInstance3D:
		malhas.append(n)
	elif n is CPUParticles3D or n is GPUParticles3D or n is Light3D:
		extras.append(n)
	for c in n.get_children():
		_coletar(c, malhas, extras)


## Material de dissolução que imita `src` (StandardMaterial3D ou ShaderMaterial com "textura"/"albedo...").
## Em cache por textura+cor: inimigos iguais dividem o mesmo material (progresso/alturas são por instância).
static func _dissolver_de(src: Material, pal: Dictionary = {}) -> ShaderMaterial:
	if src is ShaderMaterial and src.has_meta("morte"):
		# pele que sabe se desfazer (colossos elementais): continua a mesma, com o shader da morte dela
		var pele := src.duplicate() as ShaderMaterial
		pele.shader = src.get_meta("morte")
		return pele
	var tex: Texture2D = null
	var cor := Color.WHITE
	var vc := false
	var uvs := Vector2.ONE
	var uvo := Vector2.ZERO
	var corte := 0.0
	if src is BaseMaterial3D:
		var b := src as BaseMaterial3D
		tex = b.albedo_texture
		cor = b.albedo_color
		vc = b.vertex_color_use_as_albedo
		uvs = Vector2(b.uv1_scale.x, b.uv1_scale.y)
		uvo = Vector2(b.uv1_offset.x, b.uv1_offset.y)
		if b.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			corte = b.alpha_scissor_threshold if b.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR else 0.3
	elif src is ShaderMaterial:
		var sm := src as ShaderMaterial
		for nome in ["textura", "albedo_texture", "texture_albedo", "textura_albedo", "albedo_tex"]:
			var v = sm.get_shader_parameter(nome)
			if v is Texture2D:
				tex = v
				break
		for nome in ["cor", "albedo", "albedo_color", "cor_base"]:
			var v = sm.get_shader_parameter(nome)
			if v is Color:
				cor = v
				break
	pal = M._com(_pal(), pal)
	var c_borda: Color = pal["energia"]
	var c_miolo: Color = pal["nucleo"]
	var c_queimado: Color = pal["queimado"]
	var k := "dis|%d|%s|%s|%s|%s|%.2f|%s" % [tex.get_instance_id() if tex != null else 0, cor.to_html(), vc, uvs, uvo, corte, c_borda.to_html()]
	if not _cache.has(k):
		var m := ShaderMaterial.new()
		m.shader = SH_DISSOLVER
		m.set_shader_parameter("usar_textura", tex != null)
		if tex != null:
			m.set_shader_parameter("textura", tex)
		m.set_shader_parameter("cor_original", cor)
		m.set_shader_parameter("usar_cor_vertice", vc)
		m.set_shader_parameter("uv_escala", uvs)
		m.set_shader_parameter("uv_desloc", uvo)
		m.set_shader_parameter("corte_alfa", corte)
		m.set_shader_parameter("ruido", ruido())
		m.set_shader_parameter("cor_borda", c_borda)
		m.set_shader_parameter("cor_miolo_borda", c_miolo)
		m.set_shader_parameter("cor_queimado", c_queimado)
		_cache[k] = m
	return _cache[k]


# ---------------------------------------------------------------- nós

## Acompanha a ponta do cetro enquanto a força se junta; o sol sobe acima dela e desce no arremesso.
class Acumulo extends Node3D:
	var ponta: Node3D
	var offset := Vector3.ZERO
	var dura := 0.6
	var alto := 0.0
	var bola: MeshInstance3D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t >= dura or not is_instance_valid(ponta) or not ponta.is_inside_tree():
			set_process(false)
			queue_free()
			return
		var k := _t / dura
		global_position = ponta.to_global(offset) + CIMA * alto * smoothstep(0.0, 0.4, k) * (1.0 - smoothstep(0.82, 1.0, k))
		bola.scale = Vector3.ONE * lerpf(0.1, 1.0, k * k * (3.0 - 2.0 * k)) * (1.0 + 0.06 * sin(_t * 40.0))
		(bola.material_override as ShaderMaterial).set_shader_parameter("vida", smoothstep(0.0, 0.25, k))


class Voo extends Node3D:
	const PASSO := 1.3
	var de := Vector3.ZERO
	var ate := Vector3.ZERO
	var tempo := 1.0
	var pal := {}
	var sol := false
	var bola: MeshInstance3D
	var cauda: Node3D
	var _t := 0.0
	var _dado := 0.8

	func _process(delta: float) -> void:
		_t += delta
		var k := minf(1.0, _t / tempo)
		global_position = de.lerp(ate, k)
		# por onde passa, o chão responde: labareda escura embaixo do sol, um sopro de cinza embaixo do orbe
		var andou := de.distance_to(ate) * k
		if _dado <= andou:
			_dado += PASSO
			var q := global_position
			var t := Efeitos._terreno(get_parent())
			q.y = float(t.altura(q)) if t != null and M._segue(get_parent(), Vector3(q.x, float(t.altura(q)), q.z)) else de.y - 1.3
			M.poeira(get_parent(), q, 0.6, pal, {"qtd": 2, "tam": 0.6, "alfa": 0.5, "cor": pal["fumaca"]})
			if sol:
				M.petalas(get_parent(), q, 0.7, 1.15, pal, {"pontas": "chama", "petalas": 1.0, "boca": 0.6, "sobe": 1.0, "dura": 0.5, "dupla": false})
		if k >= 1.0:
			(load("res://scripts/magia_profana.gd") as GDScript).call("apagar_orbe", self)
