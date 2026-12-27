## Revisão do combate: o que dá peso aos golpes e deixa os ataques dos monstros legíveis.
## - rastro do golpe (arco de luz na frente do jogador; o carregado varre em volta);
## - corpo que tomba e afunda no chão quando o monstro morre (em vez de sumir na hora);
## - borda vermelha na tela quando o jogador apanha;
## - círculo no chão que se fecha durante a preparação do golpe do colosso.
## Tudo é só visual, roda em cada máquina e não muda nada do que o anfitrião calcula.

const Util = preload("res://scripts/util.gd")

## Quem é leve o bastante para ter o golpe interrompido por um acerto comum.
## Brutos, guardiões e elites só param com o golpe carregado; colossos nunca.
const LEVES := ["enfumado", "rastejante", "cuspidor", "pavio", "vulto", "asa", "lodinho",
	"besourinho", "ferrao_sal", "sapinho", "rastejante_geada", "cuspidor_geada",
	"lobo_gelo", "lobo_brasa", "lobo_musgo", "javali_gelo", "javali_brasa", "javali_musgo", "fungo_gelo", "fungo_musgo",
	"caranguejo", "lagosta", "peixe_homem", "brumeiro",
	"aranha_musgo", "planta_boca", "espantalho", "vespa", "lagarto_gola", "abutre", "salamandra", "morcego_cinza",
	"serpente_sal", "marujo_sal", "mosquito"]
const PESADOS := ["bruto", "bruto_elite", "guardiao", "capitao", "besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo",
	"escorinha", "armadura_oca", "bruto_pedra", "besouro_gelo", "besouro_brasa", "besouro_musgo", "casco_coral",
	"ente_gelo", "ente_brasa", "ente_musgo", "vulcao", "tatu_rocha", "golem_minerio", "ieti", "tigre_gelo", "jacare_lodo"]
## Preparo mínimo do golpe do colosso (s), para dar tempo de ler o círculo e rolar para fora.
const PREPARO_COLOSSO := 1.0

static var _arco_cache := {}


## Arco plano (leque) de `graus` de abertura, de raio interno ri a externo re, voltado para -Z.
static func _arco(graus: float, ri: float, re: float) -> ArrayMesh:
	var chave := "%d_%.2f_%.2f" % [int(graus), ri, re]
	if _arco_cache.has(chave):
		return _arco_cache[chave]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passos := maxi(6, int(graus / 10.0))
	var a0 := deg_to_rad(-graus * 0.5)
	var da := deg_to_rad(graus) / passos
	for i in passos:
		var a := a0 + da * i
		var b := a + da
		# a ponta do arco (o fim do movimento) fica mais forte
		var ka := float(i) / passos
		var kb := float(i + 1) / passos
		var p1 := Vector3(sin(a) * ri, 0, -cos(a) * ri)
		var p2 := Vector3(sin(a) * re, 0, -cos(a) * re)
		var p3 := Vector3(sin(b) * re, 0, -cos(b) * re)
		var p4 := Vector3(sin(b) * ri, 0, -cos(b) * ri)
		for par in [[p1, ka * 0.3], [p2, ka], [p3, kb], [p1, ka * 0.3], [p3, kb], [p4, kb * 0.3]]:
			st.set_color(Color(1, 1, 1, par[1]))
			st.add_vertex(par[0])
	var m := st.commit()
	_arco_cache[chave] = m
	return m


## Rastro do golpe do jogador. `alcance` em metros; `forte` = golpe carregado (varre em volta).
static func rastro(quem: Node3D, facing: Vector3, alcance: float, cor: Color, forte: bool) -> void:
	if quem == null or not quem.is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	mi.mesh = _arco(320.0 if forte else 130.0, maxf(0.3, alcance * 0.35), alcance + 0.25)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = cor
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quem.get_parent().add_child(mi)
	mi.global_position = quem.global_position + Vector3(0, 0.7 if not forte else 0.5, 0)
	mi.rotation.y = Util.yaw_for(facing)
	# o arco "corre" de um lado para o outro: gira um pouco enquanto some
	mi.rotation.y += deg_to_rad(25.0)
	var tw := mi.create_tween().set_parallel(true)
	tw.tween_property(mi, "rotation:y", mi.rotation.y - deg_to_rad(50.0 if not forte else 90.0), 0.16)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.2).set_delay(0.08)
	tw.chain().tween_callback(mi.queue_free)


## Cor do rastro pela raridade da arma.
static func cor_da_arma(dados: Dictionary, forte: bool) -> Color:
	if forte:
		return Color(1.0, 0.55, 0.2, 0.9)
	match String(dados.get("raridade", "comum")):
		"raro":
			return Color(0.45, 0.75, 1.0, 0.75)
		"lendario":
			return Color(1.0, 0.72, 0.25, 0.85)
	return Color(1.0, 0.92, 0.8, 0.8)


## O corpo do monstro tomba para trás e afunda no chão, solto da lógica (que já pode sumir).
static func cadaver(visual: Node3D, de: Vector3, colosso: bool, altura_chao: float = INF) -> void:
	if visual == null or not is_instance_valid(visual) or not visual.is_inside_tree():
		return
	var raiz: Node = visual.get_tree().current_scene
	if raiz == null:
		return
	var origem := visual.global_position
	# cai para longe de quem deu o último golpe
	var longe := origem - de
	longe.y = 0.0
	var pivo := Node3D.new()
	raiz.add_child(pivo)
	pivo.global_position = origem
	if longe.length() > 0.05:
		pivo.rotation.y = Util.yaw_for(longe.normalized())
	visual.reparent(pivo, true)
	var tempo := 1.4 if colosso else 0.45
	# com esqueleto (tools/blender), a própria animação de morte derruba o bicho; depois ele afunda
	var anim := 0.0
	# quem morre voando despenca até o chão enquanto a animação roda
	var chao := minf(altura_chao, origem.y)
	if origem.y - chao > 0.6 and not colosso:
		var queda := pivo.create_tween()
		queda.tween_property(pivo, "position:y", chao, sqrt((origem.y - chao) / 8.0)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		chao = origem.y
	for c in visual.get_children():
		if c.has_method("morrer"):
			anim = c.morrer()
			break
	if anim > 0.0:
		var tw2 := pivo.create_tween()
		tw2.tween_interval(anim + (0.6 if not colosso else 1.5))
		tw2.tween_property(pivo, "position:y", chao - (1.6 if not colosso else 5.0), 0.8 if not colosso else 2.0).set_ease(Tween.EASE_IN)
		tw2.tween_callback(pivo.queue_free)
		return
	var tw := pivo.create_tween()
	tw.tween_property(pivo, "rotation:x", -1.35, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35 if not colosso else 1.2)
	tw.tween_property(pivo, "position:y", chao - (1.6 if not colosso else 5.0), 0.6 if not colosso else 1.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(pivo.queue_free)


## Borda vermelha na tela do jogador que apanhou (mais forte quanto maior o golpe).
static func borda_de_dano(quem: Node, fracao: float) -> void:
	if quem == null or not quem.is_inside_tree():
		return
	var tree := quem.get_tree()
	var camada: CanvasLayer = tree.root.get_node_or_null("BordaDano")
	if camada == null:
		camada = CanvasLayer.new()
		camada.name = "BordaDano"
		camada.layer = 5
		var r := TextureRect.new()
		r.name = "R"
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		var g := Gradient.new()
		g.set_color(0, Color(0.6, 0.0, 0.0, 0.0))
		g.add_point(0.45, Color(0.6, 0.0, 0.0, 0.0))
		g.set_color(g.get_point_count() - 1, Color(0.65, 0.02, 0.0, 0.85))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 1.0)
		gt.width = 256
		gt.height = 256
		r.texture = gt
		r.modulate.a = 0.0
		camada.add_child(r)
		tree.root.add_child(camada)
	var rect: TextureRect = camada.get_node("R")
	var alvo := clampf(0.35 + fracao * 2.5, 0.35, 1.0)
	rect.modulate.a = maxf(rect.modulate.a, alvo)
	var tw := rect.create_tween()
	tw.tween_property(rect, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)


## Círculo no chão do golpe do colosso, que se fecha até a hora do impacto.
## `kind` (opcional): borda na cor do colosso e a camada extra de VfxColossos.aviso (em todas as máquinas).
static func aviso_colosso(main: Node3D, pos: Vector3, raio: float, tempo: float, kind: String = "") -> void:
	if main == null or main.get("impactos") == null:
		return
	main.impactos.efeito("marca", pos, ["golpe", raio, tempo, kind] if kind != "" else ["golpe", raio, tempo])


## O corpo do monstro esquenta (brilho vermelho) enquanto prepara o golpe: é a hora de rolar.
static func brilho_preparo(mi: MeshInstance3D, tempo: float, forca: float = 0.35, cor: Color = Color(1.0, 0.3, 0.08)) -> void:
	if mi != null and is_instance_valid(mi) and mi.has_meta("shader_preparo"):
		# inimigos do Tripo com shader próprio (inimigo_tripo.gd): acende pelo parâmetro "preparo"
		var ts := mi.create_tween()
		var sm := mi.material_override as ShaderMaterial
		sm.set_shader_parameter("cor_preparo", Vector3(cor.r, cor.g, cor.b))
		ts.tween_method(func(v: float): sm.set_shader_parameter("preparo", v), 0.0, forca, maxf(0.05, tempo))
		mi.set_meta("tw_preparo", ts)
		return
	var m := _material(mi)
	if m == null:
		return
	if not m.has_meta("brilho_base"):
		m.set_meta("brilho_base", m.emission_energy_multiplier if m.emission_enabled else 0.0)
		m.set_meta("cor_brilho", m.emission if m.emission_enabled else Color.WHITE)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 0.0
	var tw := mi.create_tween()
	tw.tween_property(m, "emission_energy_multiplier", forca, maxf(0.05, tempo))
	mi.set_meta("tw_preparo", tw)


## Volta o corpo à cor normal (golpe saiu ou foi interrompido).
static func apagar_preparo(mi: MeshInstance3D) -> void:
	if mi != null and is_instance_valid(mi) and mi.has_meta("shader_preparo"):
		var tp = mi.get_meta("tw_preparo", null)
		if tp is Tween and tp.is_valid():
			tp.kill()
		(mi.material_override as ShaderMaterial).set_shader_parameter("preparo", 0.0)
		return
	var m := _material(mi)
	if m == null or not m.has_meta("brilho_base"):
		return
	var tw = mi.get_meta("tw_preparo", null)
	if tw is Tween and tw.is_valid():
		tw.kill()
	m.emission = m.get_meta("cor_brilho")
	m.emission_energy_multiplier = float(m.get_meta("brilho_base"))


static func _material(mi: MeshInstance3D) -> StandardMaterial3D:
	if mi == null or not is_instance_valid(mi) or not mi.is_inside_tree():
		return null
	return mi.material_override as StandardMaterial3D
