## Qualidade gráfica (Opções): Alta, Média ou Baixa, para PCs mais fracos.
## - Alta (GTX 970, RX 480/580 para cima): como o jogo foi pensado, em resolução cheia, sombras em 4 faixas, brilho e
##   sombra de contato, com antisserrilhado forte (MSAA 4x + SMAA) e os modelos sempre na malha cheia (sem trocar por
##   versões mais simples de longe, que deixavam tudo com cara de "quadriculado"). Nas placas AMD Polaris (RX 580 e
##   parecidas) o MSAA fica desligado em todos os níveis: ver eh_polaris().
## - Média (GTX 960/1050, RX 470/570, 2 GB): resolução 3D menor com FSR, sem sombra de contato, sombras mais curtas,
##   miudezas mais perto e texturas dos modelos em até 1024.
## - Baixa (HD 7770, GTX 650 Ti, vídeo integrado, 1 GB): resolução 3D bem menor com FSR, sem brilho nem sombra de contato,
##   sombras simples e só bem perto, miudezas só em volta do jogador e texturas dos modelos em até 512.
## A interface (HUD e menus) fica sempre na resolução cheia, e chão e avisos de golpe na textura cheia em todo nível.
## Também por nível: tamanho do mapa de sombra do sol, sombra e alcance das luzes pontuais (fogueiras,
## tochas, brasas) e quantidade de partículas. Luzes e partículas que nascem depois (efeitos, drops)
## recebem o ajuste na hora em que entram na cena (classe Vigia, abaixo).
## Na primeira abertura do jogo o nível é escolhido pela placa de vídeo (sugerida()).
## Nível novo: uma linha em NIVEIS, NOMES e DADOS (e em rastros.NIVEL); quem pergunta se é o mais simples usa `atual() == "baixa"`.

const TexturasLeves = preload("res://scripts/texturas_leves.gd")

const NIVEIS := ["alta", "media", "baixa"]
const NOMES := {"alta": "Alta", "media": "Média", "baixa": "Baixa"}

## FSR: o 3D é desenhado menor e ampliado até a tela com nitidez. "auto" segue o nível ("escala" em DADOS); as outras
## valem em qualquer nível. São as frações dos modos de mesmo nome da AMD. É o FSR 1, que custa pouco nas placas fracas.
const FSR := {"auto": 0.0, "desligado": 1.0, "qualidade": 0.67, "equilibrado": 0.59, "desempenho": 0.5}

## "escala" = resolução 3D com o FSR no automático, "sombra" = distância da sombra do sol, "ssao" = sombra de contato,
## "brilho", "msaa" e "aa" = antisserrilhado (SMAA é mais nítido que o FXAA, que a Godot não recomenda junto do FSR),
## "lod" = limite de troca de malha (px; 0 = sempre cheia),
## "faixas" = faixas da sombra do sol nas cenas e no modo foto (4 = sombra perto mais nítida). No jogo a sombra é um
## mapa só, do tamanho do que a câmera vê (iluminacao.focar_sombra); "sombra" é o limite dela.
## "mapa_sol" = lado do mapa de sombra do sol/lua (px), "mapa_luz" = atlas das sombras das luzes pontuais,
## "sombra_filtro" = amostras por pixel na borda das sombras,
## "penumbra" = tamanho aparente do sol e da lua no céu, em graus (0 = sem penumbra, só o desfoque; ver iluminacao.gd),
## "luz_longe" = distância em que as luzes pontuais somem (0 = nunca), "luz_sombra" = luzes pontuais com sombra,
## "fogo_sombra" = fogueira grande e Sino fazem sombra dos personagens, "lanternas" = quantas acesas ao mesmo tempo,
## "miudos" = distância (do meio de um bloco de 32 m) em que capim e pedrinhas somem: tem de passar do que a câmera
## vê (~41 m no zoom normal, ~64 m todo aberto) mais 22 m, senão eles piscam na tela de quem anda.
## "particulas" = fração das partículas de cada efeito.
## "textura" = lado máximo das texturas dos modelos (0 = cheia; texturas_leves.gd, vale ao abrir o jogo),
## "nitidez" = quanto a textura pende para o tamanho maior (0 = o cálculo da placa; mais negativo = mais nítido, até
## cintilar; com FSR a Godot já soma a parte da escala), "aniso" = filtro da textura vista de lado.
const DADOS := {
	"alta": {"escala": 1.0, "sombra": 70.0, "miudos": 88.0, "ssao": true, "brilho": true, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_SMAA, "lod": 0.0, "faixas": 4,
		"mapa_sol": 8192, "mapa_luz": 4096, "sombra_filtro": RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, "penumbra": 0.6, "luz_longe": 0.0, "luz_sombra": true, "fogo_sombra": true,
		"lanternas": 7, "particulas": 1.0, "textura": 0, "nitidez": -0.6, "aniso": Viewport.ANISOTROPY_16X},
	"media": {"escala": 0.77, "sombra": 55.0, "miudos": 75.0, "ssao": false, "brilho": true, "msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_SMAA, "lod": 1.0, "faixas": 2,
		"mapa_sol": 4096, "mapa_luz": 2048, "sombra_filtro": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "penumbra": 0.5, "luz_longe": 55.0, "luz_sombra": true, "fogo_sombra": false,
		"lanternas": 5, "particulas": 0.75, "textura": 1024, "nitidez": -0.4, "aniso": Viewport.ANISOTROPY_8X},
	"baixa": {"escala": 0.59, "sombra": 40.0, "miudos": 63.0, "ssao": false, "brilho": false, "msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_SMAA, "lod": 2.0, "faixas": 2,
		"mapa_sol": 2048, "mapa_luz": 1024, "sombra_filtro": RenderingServer.SHADOW_QUALITY_SOFT_LOW, "penumbra": 0.0, "luz_longe": 32.0, "luz_sombra": false, "fogo_sombra": false,
		"lanternas": 3, "particulas": 0.5, "textura": 512, "nitidez": -0.2, "aniso": Viewport.ANISOTROPY_4X},
}


static func dados() -> Dictionary:
	return DADOS[atual()]


static func atual() -> String:
	var q := String(Game.settings.get("qualidade", ""))
	if not DADOS.has(q):
		# primeira abertura (ou valor estranho): escolhe pela placa de vídeo e guarda
		q = sugerida()
		Game.settings["qualidade"] = q
	return q


## Nível inicial pela placa de vídeo. O jogador muda nas Opções quando quiser.
static func sugerida() -> String:
	var tipo := RenderingServer.get_video_adapter_type()
	if tipo == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU or tipo == RenderingDevice.DEVICE_TYPE_CPU:
		return "baixa"
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" and DisplayServer.get_name() != "headless":
		return "baixa"  # a placa não tem Vulkan nem Direct3D 12 (GTX 560 e mais antigas): a Godot abriu no modo simples
	return nivel_da_placa(RenderingServer.get_video_adapter_name())


## Placas dedicadas que não aguentam a Alta, pelo nome que o driver do Windows dá. Quem não está aqui começa na Alta:
## o recomendado é GTX 970 / GTX 780 Ti / RX 480 / R9 290. A primeira linha que servir vale.
const PLACAS := [
	["alta", "gtx 780 ti|r9 (290|295|390|fury|nano)|arc.* [ab][57]\\d\\d"],
	["baixa", "gt[xs]? ?[45]\\d\\d( |m|$)|\\bgt \\d|geforce \\d{3}m|gtx (6[456]0|7[45]\\d|950)|\\bmx ?\\d|quadro k?\\d{3,4}m?\\b|nvs"],
	["media", "gtx (6[789]0|7[678]0|960|9[678]0m|1050|1650)|gtx 1060 3gb|\\brtx a?[345]00\\b"],
	["baixa", "hd [2-7][0-8]\\d\\d|hd 8\\d\\d\\d|\\br[57] |rx (4[56]0|5[4-6]0|6[34]0)(?!\\d)|vega \\d\\b|radeon(\\(tm\\))? graphics|firepro"],
	["media", "hd 79\\d\\d|\\br9 |rx (470|570|6300|6400)(?!\\d)|arc.* a[13]\\d\\d"],
	["baixa", "intel(?!.*arc)|llvmpipe|lavapipe|swiftshader"],
]


static func nivel_da_placa(placa: String) -> String:
	var nome_placa := placa.to_lower().replace("(tm)", "").replace("(r)", "")
	while nome_placa.contains("  "):
		nome_placa = nome_placa.replace("  ", " ")
	for linha in PLACAS:
		if RegEx.create_from_string(linha[1]).search(nome_placa) != null:
			return linha[0]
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


## Resolução 3D em uso (1 = a da tela): a do nível, ou a que o jogador escolheu na opção do FSR.
static func escala() -> float:
	var f := float(FSR.get(String(Game.settings.get("fsr", "auto")), 0.0))
	return f if f > 0.0 else float(dados()["escala"])


## Lado máximo das texturas dos modelos para quem está abrindo o jogo com as opções `opcoes` (chamado por game.gd antes
## de o autoload Game existir, por isso não usa atual()).
static func textura_de(opcoes: Dictionary) -> int:
	var q := String(opcoes.get("qualidade", ""))
	return int(DADOS[q if DADOS.has(q) else sugerida()]["textura"])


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
	var esc := escala()
	# o FSR só existe no Forward+; no modo de compatibilidade a ampliação é a simples
	var tem_fsr := RenderingServer.get_current_rendering_method() == "forward_plus"
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if esc < 1.0 and tem_fsr else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = esc
	# textura de um tamanho meio passo acima: telha e tábua chegam nítidas na câmera do jogo, sem cintilar
	vp.texture_mipmap_bias = float(d["nitidez"])
	vp.anisotropic_filtering_level = d["aniso"]
	RenderingServer.directional_soft_shadow_filter_set_quality(d["sombra_filtro"])
	RenderingServer.positional_soft_shadow_filter_set_quality(d["sombra_filtro"])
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
