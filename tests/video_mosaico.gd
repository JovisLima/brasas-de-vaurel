## Vídeo ou fotos do mosaico da Irmã Calada (scripts/mosaico.gd), sem montar o jogo: as pinturas, as falas, a trilha e três
## jogadores de exemplo no último quadro.
## Vídeo com som: xvfb-run godot --path . --rendering-method forward_plus --resolution 1280x720 --fixed-fps 30 \
##   --write-movie saida.avi res://tests/video_mosaico.tscn
## Fotos: ... res://tests/video_mosaico.tscn -- <pasta> [en] [t=3,9.5,26] [quantos=1]
## O vídeo também aceita de=20 (começa nesse segundo) e quantos. armas=cajado_aprendiz,montante_caldeira troca as armas deles.
extends CanvasLayer

const Mosaico = preload("res://scripts/mosaico.gd")
const VJ = preload("res://scripts/visual_jogador.gd")

## Os momentos das fotos (s): cada quadro com as falas dele, a página inteira e a queima.
const MOMENTOS := [0.75, 6.6, 14.0, 20.2, 26.4, 28.2, 28.95]
const GRUPO := [
	[{"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2", "barba": "barba_01"}, "fundidor", "machado_pedra", "couraca_ferro", ""],
	[{"sexo": "f", "cabelo": "cabelo_08", "cor": "ruivo", "pele": "pele1"}, "cacador", "arco_caca", "gibao_casca", ""],
	[{"sexo": "m", "cabelo": "cabelo_01", "cor": "preto", "pele": "pele3"}, "batedor", "lanca_sal", "nenhuma", "ceifador"],
	[{"sexo": "f", "cabelo": "cabelo_05", "cor": "loiro", "pele": "pele2"}, "curandeira", "cetro_sal", "manto_sal", ""],
	[{"sexo": "m", "cabelo": "cabelo_02", "cor": "branco", "pele": "pele1"}, "baluarte", "espada_vigia", "couraca_pedra", ""],
	[{"sexo": "f", "cabelo": "cabelo_03", "cor": "preto", "pele": "pele3"}, "bardo", "harpa_bardo", "", "roupa_andarilho"],
]


static func grupo(quantos: int) -> Array:
	var l: Array = []
	for g in GRUPO.slice(0, quantos):
		l.append({"personagem": VJ.codigo(VJ.normalizar(g[0])), "oficio": g[1], "arma": g[2], "armadura": g[3], "conjunto": g[4], "capa": "", "pintura": "", "cinto": "", "pele": "adventurer", "tinta": Color.WHITE})
	return l


func _ready() -> void:
	var opcoes := {"quantos": "3"}
	var pasta := ""
	for a in OS.get_cmdline_user_args():
		if "=" in a:
			opcoes[a.get_slice("=", 0)] = a.get_slice("=", 1)
		elif a == "en":
			Game.settings["idioma"] = "en"
			Game.apply_settings()
		else:
			pasta = a
	Game.settings["qualidade"] = "alta"
	var m = Mosaico.new()
	add_child(m)
	m.acabou.connect(func(): get_tree().quit())
	var g := grupo(int(opcoes["quantos"]))
	var armas: PackedStringArray = String(opcoes.get("armas", "")).split(",", false)
	for i in mini(armas.size(), g.size()):
		g[i]["arma"] = armas[i]
	m.tocar(g)
	if pasta == "":
		m._ir(float(opcoes.get("de", 0.0)))
		return
	m.set_process(false)
	m._som.stop()
	DirAccess.make_dir_recursive_absolute(pasta)
	var quando: Array = MOMENTOS if not opcoes.has("t") else Array(String(opcoes["t"]).split(",")).map(func(x): return float(x))
	for t in quando:
		m._t = t
		for q in 24:  # os bonecos chegam ao lugar e à pose
			m._dirigir(1.0 / 30.0)
			m._desenhar()
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(pasta.path_join("mosaico_%04.1f.png" % t))
	get_tree().quit()
