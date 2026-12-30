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
	"serpente_sal", "marujo_sal", "mosquito", "sabotador", "portador_cinza",
	"sineiro_afundado", "isca_palida", "sineta", "revoada", "cicatriz_filhote"]
const PESADOS := ["bruto", "bruto_elite", "guardiao", "capitao", "besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo",
	"escorinha", "armadura_oca", "bruto_pedra", "besouro_gelo", "besouro_brasa", "besouro_musgo", "casco_coral",
	"ente_gelo", "ente_brasa", "ente_musgo", "vulcao", "tatu_rocha", "golem_minerio", "ieti", "tigre_gelo", "jacare_lodo", "abafador", "irma_calada",
	"arrasta_corrente", "porteiro_bronze", "vaza_bronze", "carcereiro", "enguia", "sineiro_mor", "isca_mae", "porteiro_rei", "cicatriz_velha"]
## Preparo mínimo do golpe do colosso (s), para dar tempo de ler o círculo e rolar para fora.
const PREPARO_COLOSSO := 1.0

## Meia-lua do golpe para quem não tem o corpo com esqueleto (o corpo novo solta a dele em vfx_golpes.gd). `alcance` em
## metros; `forte` = golpe carregado (varre em volta).
static func rastro(quem: Node3D, facing: Vector3, alcance: float, cor: Color, forte: bool) -> void:
	if quem == null or not quem.is_inside_tree():
		return
	var pal: Dictionary = load("res://scripts/vfx_basico.gd").viva_de(cor)
	var cortes: GDScript = load("res://scripts/vfx_cortes.gd")
	var onde := Transform3D(cortes.virado(facing), quem.global_position + Vector3(0, 0.95 if not forte else 0.7, 0))
	var meio := 2.75 if forte else 1.15
	cortes.arco(quem.get_parent(), onde, alcance + 0.25, meio, -meio, pal,
			{"tempo": 0.1 if forte else 0.06, "segura": 0.06, "some": 0.34 if forte else 0.24, "dupla": forte, "pontas": "chama"})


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
	var fundo := 1.6 if not colosso else 5.0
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
			if not colosso:
				fundo = maxf(fundo, float(c.altura) * 0.85)  # bicho grande deitado é mais alto que 1,6 m e ainda sumia aparecendo
			break
	if anim > 0.0:
		var tw2 := pivo.create_tween()
		tw2.tween_interval(anim + (0.6 if not colosso else 1.5))
		tw2.tween_property(pivo, "position:y", chao - fundo, 0.8 if not colosso else 2.0).set_ease(Tween.EASE_IN)
		tw2.tween_callback(pivo.queue_free)
		return
	var tw := pivo.create_tween()
	tw.tween_property(pivo, "rotation:x", -1.35, tempo).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.35 if not colosso else 1.2)
	tw.tween_property(pivo, "position:y", chao - fundo, 0.6 if not colosso else 1.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(pivo.queue_free)


## Tinta vermelha que entra pelas beiras da tela de quem apanhou (mais fundo quanto maior o golpe) e recua.
static func borda_de_dano(quem: Node, fracao: float) -> void:
	if quem == null or not quem.is_inside_tree():
		return
	var tree := quem.get_tree()
	var camada: CanvasLayer = tree.root.get_node_or_null("BordaDano")
	if camada == null:
		camada = CanvasLayer.new()
		camada.name = "BordaDano"
		camada.layer = 5
		var r := ColorRect.new()
		r.name = "R"
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = load("res://scripts/vfx/borda_dano.gdshader")
		sm.set_shader_parameter("ruidos", load("res://scripts/vfx_malhas.gd")._tex("vfx_ruidos"))
		r.material = sm
		camada.add_child(r)
		tree.root.add_child(camada)
	var rect: ColorRect = camada.get_node("R")
	var m := rect.material as ShaderMaterial
	var antes = m.get_shader_parameter("forca")
	var alvo := maxf(float(antes) if antes != null else 0.0, clampf(0.18 + fracao * 1.8, 0.18, 1.0))
	if rect.has_meta("tw") and (rect.get_meta("tw") as Tween).is_valid():
		(rect.get_meta("tw") as Tween).kill()
	# apanhando sem parar (frio, veneno), a mancha é a mesma: só muda depois de sumir
	if antes == null or float(antes) < 0.03:
		m.set_shader_parameter("semente", randf())
	rect.visible = true
	var tw := rect.create_tween()
	tw.tween_method(func(f: float) -> void: m.set_shader_parameter("forca", f), alvo, 0.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(rect.hide)
	rect.set_meta("tw", tw)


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
	Util.guardar_brilho(m)
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 0.0
	var tw := mi.create_tween()
	tw.tween_property(m, "emission_energy_multiplier", forca, maxf(0.05, tempo))
	mi.set_meta("tw_preparo", tw)


## Volta o corpo à cor normal (golpe saiu ou foi interrompido).
static func apagar_preparo(mi: MeshInstance3D) -> void:
	if mi != null and is_instance_valid(mi) and mi.has_meta("shader_preparo"):
		var tp = mi.get_meta("tw_preparo") if mi.has_meta("tw_preparo") else null
		if tp is Tween and tp.is_valid():
			tp.kill()
		(mi.material_override as ShaderMaterial).set_shader_parameter("preparo", 0.0)
		return
	var m := _material(mi)
	if m == null or not m.has_meta("brilho_base"):
		return
	var tw = mi.get_meta("tw_preparo") if mi.has_meta("tw_preparo") else null
	if tw is Tween and tw.is_valid():
		tw.kill()
	m.emission = m.get_meta("cor_brilho")
	m.emission_energy_multiplier = float(m.get_meta("brilho_base"))


static func _material(mi: MeshInstance3D) -> StandardMaterial3D:
	if mi == null or not is_instance_valid(mi) or not mi.is_inside_tree():
		return null
	return mi.material_override as StandardMaterial3D
