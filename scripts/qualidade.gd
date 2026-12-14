## Qualidade gráfica (Opções): Alta, Média ou Baixa, para PCs mais fracos.
## - Alta: como o jogo foi pensado (resolução cheia, sombras em 4 faixas, brilho e sombra de contato),
##   com antisserrilhado forte (MSAA 4x + SMAA) e os modelos sempre na malha cheia (sem trocar por versões
##   mais simples de longe, que deixavam tudo com cara de "quadriculado").
## - Média: resolução 3D a 85% (com FSR), sem sombra de contato, sombras mais curtas e miudezas mais perto.
## - Baixa: resolução 3D a 67% (com FSR), sem brilho nem sombra de contato, sem antisserrilhado,
##   sombras só bem perto e miudezas (capim, flores) só em volta do jogador.
## A interface (HUD e menus) fica sempre na resolução cheia.

const NIVEIS := ["alta", "media", "baixa"]
const NOMES := {"alta": "Alta", "media": "Média", "baixa": "Baixa"}

## escala 3D, distância da sombra do sol, distância das miudezas, sombra de contato, brilho, antisserrilhado
## "aa" = antisserrilhado de tela (SMAA é mais nítido que o FXAA), "lod" = limite de troca de malha (px; 0 = sempre cheia),
## "faixas" = faixas da sombra do sol (4 = sombra perto mais nítida).
const DADOS := {
	"alta": {"escala": 1.0, "sombra": 70.0, "miudos": 75.0, "ssao": true, "brilho": true, "msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_SMAA, "lod": 0.0, "faixas": 4},
	"media": {"escala": 0.85, "sombra": 55.0, "miudos": 55.0, "ssao": false, "brilho": true, "msaa": Viewport.MSAA_2X, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "lod": 1.0, "faixas": 2},
	"baixa": {"escala": 0.67, "sombra": 40.0, "miudos": 38.0, "ssao": false, "brilho": false, "msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_FXAA, "lod": 2.0, "faixas": 2},
}


static func atual() -> String:
	var q := String(Game.settings.get("qualidade", "alta"))
	return q if DADOS.has(q) else "alta"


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
	vp.msaa_3d = d["msaa"]
	vp.screen_space_aa = d["aa"]
	vp.mesh_lod_threshold = float(d["lod"])
	for nome_luz in ["sun", "lua"]:
		var l = main.get(nome_luz)
		if l is DirectionalLight3D:
			l.directional_shadow_max_distance = float(d["sombra"])
			l.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if int(d["faixas"]) == 4 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	# penumbra do sol e da lua (nítida no pé, macia longe do chão) e o desfoque da borda
	load("res://scripts/iluminacao.gd").aplicar(main.get("sun"), main.get("lua"))
	var env = main.get("env")
	if env is Environment and bool(Game.settings.get("pos", true)):
		if not bool(d["ssao"]):
			env.ssao_enabled = false
		if not bool(d["brilho"]):
			env.glow_enabled = false
	for n in main.get_tree().get_nodes_in_group("miudos"):
		(n as GeometryInstance3D).visibility_range_end = float(d["miudos"])
