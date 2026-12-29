## Qualidade gráfica (Opções): Alta, Média ou Baixa, para PCs mais fracos.
## - Alta: como o jogo foi pensado (resolução cheia, sombras em 4 faixas, brilho e sombra de contato),
##   com antisserrilhado forte (MSAA 4x + SMAA) e os modelos sempre na malha cheia (sem trocar por versões
##   mais simples de longe, que deixavam tudo com cara de "quadriculado"). Nas placas AMD Polaris (RX 580 e
##   parecidas) o MSAA fica desligado em todos os níveis: ver eh_polaris().
## - Média: resolução 3D a 85% (com FSR), sem sombra de contato, sombras mais curtas e miudezas mais perto.
## - Baixa: resolução 3D a 67% (com FSR), sem brilho nem sombra de contato, sem antisserrilhado,
##   sombras só bem perto e miudezas (capim, flores) só em volta do jogador.
## A interface (HUD e menus) fica sempre na resolução cheia.
## Também por nível: tamanho do mapa de sombra do sol, sombra e alcance das luzes pontuais (fogueiras,
## tochas, brasas) e quantidade de partículas. Luzes e partículas que nascem depois (efeitos, drops)
## recebem o ajuste na hora em que entram na cena (classe Vigia, abaixo).
## Na primeira abertura do jogo o nível é escolhido pela placa de vídeo (sugerida()).

## Quanto a textura pende para o tamanho maior (0 = o cálculo da placa; mais negativo = mais nítido, até cintilar).
const NITIDEZ := -0.6

const NIVEIS := ["alta", "media", "baixa"]
const NOMES := {"alta": "Alta", "media": "Média", "baixa": "Baixa"}

## escala 3D, distância da sombra do sol, distância das miudezas, sombra de contato, brilho, antisserrilhado
## "aa" = antisserrilhado de tela (SMAA é mais nítido que o FXAA), "lod" = limite de troca de malha (px; 0 = sempre cheia),
## "faixas" = faixas da sombra do sol nas cenas e no modo foto (4 = sombra perto mais nítida). No jogo a sombra é um
## mapa só, do tamanho do que a câmera vê (iluminacao.focar_sombra); "sombra" é o limite dela.
## "mapa_sol" = lado do mapa de sombra do sol/lua (px), "mapa_luz" = atlas das sombras das luzes pontuais,
## "luz_longe" = distância em que as luzes pontuais somem (0 = nunca), "luz_sombra" = luzes pontuais com sombra,
## "miudos" = distância (do meio de um bloco de 32 m) em que capim e pedrinhas somem: tem de passar do que a câmera
## vê (~41 m no zoom normal, ~64 m todo aberto) mais 22 m, senão eles piscam na tela de quem anda.
## "particulas" = fração das partículas de cada efeito.
const DADOS := {
	"alta": {"escala": 1.0, "sombra": 70.0, "miudos": 88.0, "ssao": true, "brilho": true, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_SMAA, "lod": 0.0, "faixas": 4,
		"mapa_sol": 8192, "mapa_luz": 4096, "luz_longe": 0.0, "luz_sombra": true, "particulas": 1.0},
	"media": {"escala": 0.85, "sombra": 55.0, "miudos": 75.0, "ssao": false, "brilho": true, "msaa": Viewport.MSAA_2X, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "lod": 1.0, "faixas": 2,
		"mapa_sol": 4096, "mapa_luz": 2048, "luz_longe": 55.0, "luz_sombra": true, "particulas": 0.75},
	"baixa": {"escala": 0.67, "sombra": 40.0, "miudos": 63.0, "ssao": false, "brilho": false, "msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "lod": 2.0, "faixas": 2,
		"mapa_sol": 2048, "mapa_luz": 1024, "luz_longe": 32.0, "luz_sombra": false, "particulas": 0.5},
}


static func atual() -> String:
	var q := String(Game.settings.get("qualidade", ""))
	if not DADOS.has(q):
		# primeira abertura (ou valor estranho): escolhe pela placa de vídeo e guarda
		q = sugerida()
		Game.settings["qualidade"] = q
	return q


## Nível inicial pela placa de vídeo: vídeo integrado ou placa de entrada começa na Baixa,
## placa dedicada antiga/média na Média, o resto na Alta. O jogador muda nas Opções quando quiser.
static func sugerida() -> String:
	var nome_placa := RenderingServer.get_video_adapter_name().to_lower()
	var tipo := RenderingServer.get_video_adapter_type()
	if tipo == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or tipo == RenderingDevice.DEVICE_TYPE_CPU:
		return "baixa"
	for fraca in ["intel", "uhd", "iris", "vega 3", "vega 6", "vega 8", "radeon(tm) graphics", "radeon graphics", "gt 7", "gt 10", "gtx 750", "gtx 950", "rx 550", "rx 560", "r7 ", "llvmpipe", "lavapipe", "swiftshader"]:
		if nome_placa.contains(fraca):
			return "baixa"
	for media in ["gtx 960", "gtx 970", "gtx 1050", "gtx 1060", "rx 470", "rx 570", "r9 ", "mx"]:
		if nome_placa.contains(media):
			return "media"
	return "alta"


## Placas AMD Polaris (RX 460 a 480, RX 540 a 590, RX 630/640 e Radeon Pro WX x100): MSAA junto com a sombra de
## contato (SSAO) apaga blocos de 8x8 pixels da cena, que ficam pretos. É defeito conhecido da Godot com o driver
## Vulkan da AMD (godotengine/godot#61415 e #102646); a saída indicada lá é desligar um dos dois. Fica o SSAO, que
## faz parte do visual estilizado, e sai o MSAA, que também é o mais pesado para essas placas.
static func eh_polaris(placa: String) -> bool:
	var re := RegEx.create_from_string("(?i)\\b(rx\\s*(4[678]0|5[4-9]0|6[34]0)|wx\\s*[2-7]1[05]0)(?!\\d)")
	return re.search(placa.replace("(TM)", "")) != null


static func evitar_msaa() -> bool:
	return RenderingServer.get_current_rendering_driver_name() == "vulkan" and eh_polaris(RenderingServer.get_video_adapter_name())


static func nome() -> String:
	return NOMES[atual()]


static func proxima() -> void:
	Game.settings["qualidade"] = NIVEIS[(NIVEIS.find(atual()) + 1) % NIVEIS.size()]


## Aplica na hora. `main` é a cena do jogo (tem env e sun).
static func aplicar(main: Node) -> void:
	if main == null or not main.is_inside_tree():
		return
	var d: Dictionary = DADOS[atual()]
	var vp := main.get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if float(d["escala"]) < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = float(d["escala"])
	# textura de um tamanho meio passo acima: telha e tábua chegam nítidas na câmera do jogo, sem cintilar
	vp.texture_mipmap_bias = NITIDEZ
	var sem_msaa := evitar_msaa()
	vp.msaa_3d = Viewport.MSAA_DISABLED if sem_msaa else d["msaa"]
	# sem o MSAA, o SMAA (mais nítido) cuida das bordas em todos os níveis
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if sem_msaa else d["aa"]
	vp.mesh_lod_threshold = float(d["lod"])
	var luz: GDScript = load("res://scripts/iluminacao.gd")
	# em faixas; com a câmera do jogo, main._focar_vista troca logo depois pela sombra só no que aparece
	luz.abrir_sombra(main.get("sun"), main.get("lua"))
	# penumbra do sol e da lua (nítida no pé, macia longe do chão) e o desfoque da borda
	luz.aplicar(main.get("sun"), main.get("lua"))
	var env = main.get("env")
	if env is Environment and bool(Game.settings.get("pos", true)):
		if not bool(d["ssao"]):
			env.ssao_enabled = false
		if not bool(d["brilho"]):
			env.glow_enabled = false
	for n in main.get_tree().get_nodes_in_group("miudos"):
		(n as GeometryInstance3D).visibility_range_end = float(d["miudos"])
	var sem_sombra := atual() == "baixa"
	for n in main.get_tree().get_nodes_in_group("miudos_sombra"):
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if sem_sombra else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	RenderingServer.directional_shadow_atlas_set_size(int(d["mapa_sol"]), true)
	vp.positional_shadow_atlas_size = int(d["mapa_luz"])
	# luzes e partículas que já estão na cena; as que vierem depois passam pelo Vigia
	var vigia: Node = main.get_node_or_null("QualidadeVigia")
	if vigia == null:
		vigia = Vigia.new()
		vigia.name = "QualidadeVigia"
		main.add_child(vigia)
	_ajustar_arvore(main.get_tree().root, d)


static func _ajustar_arvore(no: Node, d: Dictionary) -> void:
	ajustar_no(no, d)
	for c in no.get_children():
		_ajustar_arvore(c, d)


## Ajusta uma luz pontual ou um emissor de partículas ao nível atual. Guarda o valor original
## (meta) para voltar quando o jogador sobe a qualidade.
static func ajustar_no(no: Node, d: Dictionary) -> void:
	if no is OmniLight3D or no is SpotLight3D:
		var l := no as Light3D
		if not l.has_meta("q_sombra"):
			l.set_meta("q_sombra", l.shadow_enabled)
			l.set_meta("q_fade", [l.distance_fade_enabled, l.distance_fade_begin, l.distance_fade_length])
		l.shadow_enabled = bool(l.get_meta("q_sombra")) and bool(d["luz_sombra"])
		var orig: Array = l.get_meta("q_fade")
		var longe := float(d["luz_longe"])
		if longe <= 0.0:
			l.distance_fade_enabled = orig[0]
			l.distance_fade_begin = orig[1]
			l.distance_fade_length = orig[2]
		else:
			l.distance_fade_enabled = true
			var fim := longe
			if bool(orig[0]):
				fim = minf(longe, float(orig[1]) + float(orig[2]))
			l.distance_fade_length = minf(10.0, fim * 0.3)
			l.distance_fade_begin = fim - l.distance_fade_length
	elif no is GPUParticles3D or no is GPUParticles2D:
		if not no.has_meta("q_ratio"):
			no.set_meta("q_ratio", no.amount_ratio)
		no.amount_ratio = float(no.get_meta("q_ratio")) * float(d["particulas"])


## Fica na cena do jogo e ajusta cada luz/partícula nova (efeitos, drops, fogueiras construídas).
class Vigia extends Node:
	## o próprio qualidade.gd (classe interna não enxerga as funções estáticas de fora)
	var q: GDScript = load("res://scripts/qualidade.gd")

	func _enter_tree() -> void:
		get_tree().node_added.connect(_novo)

	func _exit_tree() -> void:
		if get_tree().node_added.is_connected(_novo):
			get_tree().node_added.disconnect(_novo)

	func _novo(no: Node) -> void:
		if no is Light3D or no is GPUParticles3D or no is GPUParticles2D:
			# adiado: quem criou costuma ligar sombra/quantidade logo depois do add_child
			# (pelo id: o nó pode sumir antes do fim do quadro)
			_depois.call_deferred(no.get_instance_id())

	func _depois(id: int) -> void:
		var no := instance_from_id(id) as Node
		if no != null and no.is_inside_tree() and not (no is DirectionalLight3D):
			q.ajustar_no(no, q.DADOS[q.atual()])
