## Vida solta pelo mapa: lebres, esquilos, raposas, capivaras, pinguins, focas, lagartos, bandos de aves que
## levantam voo quando alguém chega, famílias de patos nos lagos, tubarões, golfinhos, baleia e cardumes no
## mar, bandos cruzando o céu e vaga-lumes. Tudo enfeite: não largam nada e não vão na rede (cada computador
## anima os seus). Os do chão podem ser caçados (golpear, atingir): o golpe da arma deste jogador os derruba e dá
## só um pouco de XP a ele; os outros do coop seguem vendo o bicho deles.
## Leve de propósito: só existem os grupos a menos de LARGA metros do jogador, cada espécie é uma MultiMesh
## (uma chamada de desenho) e as cinco texturas são divididas por todas. Os grupos saem da célula do mapa e
## da semente, então voltar ao mesmo lugar mostra os mesmos bichos.
## Bicho novo: peça em tools/blender/fauna_viva.json, linha em ESPECIES e nome na tabela do bioma.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")
const Barca = preload("res://scripts/barca.gd")
const PASTA := "res://assets/modelos/tripo/viva_%s.glb"

## kit e peça; tam = maior medida em metros (os miúdos são maiores que os de verdade, para aparecerem da câmera do jogo); modo e números do shader (viva.gdshader, unidades do arquivo);
## anda/foge em m/s; jeito = como age: "ave" (levanta voo), "pulo", "passo", "toca" (some no chão) ou "calmo"
## (só se afasta andando). voa = [peça voando, tamanho, tinta]. Ave sem modelo voando não pega o de outra: ganha o seu em tools/aves_em_fuga.py.
## pele = kit de onde vem a textura, quando não é o da peça.
const ESPECIES := {
	"lebre": {"kit": "terra", "tam": 0.88, "modo": 3, "anda": 1.0, "foge": 6.0, "jeito": "pulo", "alto": 0.24},
	"lebre_neve": {"kit": "terra", "peca": "lebre", "tam": 0.88, "modo": 3, "anda": 1.0, "foge": 6.0, "jeito": "pulo", "alto": 0.24, "tinta": Color(1.0, 1.0, 1.05, 0.8)},
	"esquilo": {"kit": "terra", "tam": 0.74, "modo": 3, "anda": 1.2, "foge": 5.0, "jeito": "pulo", "alto": 0.14},
	"raposa": {"kit": "terra", "tam": 1.3, "modo": 0, "pata_y": 0.3, "pescoco": Vector2(0.5, 0.2), "passo": 0.11, "anda": 0.9, "foge": 5.2, "jeito": "passo"},
	"raposa_neve": {"kit": "extremos", "tam": 0.95, "modo": 3, "anda": 0.0, "foge": 5.2, "jeito": "passo", "corre": "raposa_branca"},
	"raposa_branca": {"kit": "terra", "peca": "raposa", "tam": 1.25, "modo": 0, "pata_y": 0.3, "pescoco": Vector2(0.5, 0.2), "passo": 0.11, "tinta": Color(1.7, 1.7, 1.75, 0.85)},
	"ourico": {"kit": "terra", "tam": 0.62, "modo": 0, "pata_y": 0.1, "pescoco": Vector2(0.4, 0.3), "passo": 0.05, "anda": 0.45, "foge": 1.3, "jeito": "passo"},
	"rato": {"kit": "terra", "tam": 0.52, "modo": 0, "pata_y": 0.07, "pescoco": Vector2(0.2, 0.2), "passo": 0.05, "anda": 0.9, "foge": 3.6, "jeito": "toca"},
	"sapo_verde": {"kit": "terra", "tam": 0.55, "modo": 3, "anda": 0.8, "foge": 3.0, "jeito": "pulo", "alto": 0.3},
	"lagarto": {"kit": "terra", "tam": 0.95, "modo": 4, "passo": 0.09, "anda": 0.7, "foge": 4.2, "jeito": "toca"},
	"lontra": {"kit": "terra", "tam": 1.05, "modo": 3, "anda": 0.9, "foge": 3.4, "jeito": "pulo", "alto": 0.1},
	"siri": {"kit": "terra", "tam": 0.66, "modo": 5, "pata_y": 0.3, "anda": 0.6, "foge": 2.6, "jeito": "toca", "lado": true},
	"salamandra": {"kit": "extremos", "tam": 1.05, "modo": 4, "passo": 0.08, "anda": 0.5, "foge": 2.6, "jeito": "toca"},
	"besourao": {"kit": "extremos", "tam": 0.6, "modo": 4, "passo": 0.02, "anda": 0.35, "foge": 1.1, "jeito": "passo"},
	"foca": {"kit": "extremos", "tam": 1.7, "modo": 3, "anda": 0.5, "foge": 1.6, "jeito": "pulo", "alto": 0.1},
	"bode": {"kit": "extremos", "tam": 1.5, "modo": 0, "pata_y": 0.27, "pescoco": Vector2(0.45, 0.2), "passo": 0.09, "anda": 0.8, "foge": 5.0, "jeito": "passo"},
	"suricato": {"kit": "extremos", "tam": 0.9, "modo": 3, "anda": 0.0, "foge": 0.0, "jeito": "toca"},
	"tatu": {"kit": "extremos", "tam": 1.0, "modo": 0, "pata_y": 0.12, "pescoco": Vector2(0.25, 0.25), "passo": 0.05, "anda": 0.5, "foge": 2.4, "jeito": "passo"},
	"capivara": {"kit": "extremos", "tam": 1.35, "modo": 0, "pata_y": 0.2, "pescoco": Vector2(0.4, 0.2), "passo": 0.07, "anda": 0.55, "foge": 1.5, "jeito": "calmo"},
	"pinguim": {"kit": "aves_chao", "tam": 0.98, "modo": 1, "pata_y": 0.08, "pescoco": Vector2(0.72, 0.0), "passo": 0.06, "anda": 0.5, "foge": 1.9, "jeito": "calmo", "ginga": true, "nao_come": true},
	"coruja": {"kit": "extremos", "tam": 0.82, "modo": 1, "pata_y": 0.06, "pescoco": Vector2(0.66, 0.05), "anda": 0.0, "jeito": "ave", "nao_come": true, "voa": ["coruja_voando", 0.82, Color(1, 1, 1, 0)]},
	"azulao": {"kit": "aves_chao", "tam": 0.5, "modo": 1, "pata_y": 0.14, "pescoco": Vector2(0.52, 0.1), "passo": 0.05, "anda": 0.5, "jeito": "ave", "voa": ["azulao_voando", 0.8, Color(1, 1, 1, 0)]},
	"pintarroxo": {"kit": "aves_voo", "tam": 0.5, "modo": 1, "pata_y": 0.1, "pescoco": Vector2(0.52, 0.1), "passo": 0.05, "anda": 0.5, "jeito": "ave", "voa": ["pintarroxo_voando", 0.5, Color(1, 1, 1, 0)]},
	"gaivota": {"kit": "aves_chao", "tam": 0.74, "modo": 1, "pata_y": 0.22, "pescoco": Vector2(0.62, 0.15), "passo": 0.07, "anda": 0.6, "jeito": "ave", "voa": ["gaivota_voando", 1.4, Color(1, 1, 1, 0)]},
	"garca": {"kit": "aves_chao", "tam": 1.25, "modo": 1, "pata_y": 0.36, "pescoco": Vector2(0.66, 0.1), "passo": 0.09, "anda": 0.4, "jeito": "ave", "voa": ["garca_voando", 1.25, Color(1, 1, 1, 0)]},
	"flamingo": {"kit": "aves_chao", "tam": 1.45, "modo": 1, "pata_y": 0.42, "pescoco": Vector2(0.68, 0.1), "passo": 0.09, "anda": 0.4, "jeito": "ave", "voa": ["flamingo_voando", 1.45, Color(1, 1, 1, 0)]},
	"urubu": {"kit": "aves_chao", "tam": 1.05, "modo": 1, "pata_y": 0.14, "pescoco": Vector2(0.7, 0.15), "passo": 0.06, "anda": 0.4, "jeito": "ave", "voa": ["urubu_voando", 1.8, Color(1, 1, 1, 0)]},
	"pato": {"kit": "aves_chao", "tam": 0.85, "modo": 6, "pata_y": 0.12, "pescoco": Vector2(0.45, 0.25), "voa": ["pato_voando", 0.95, Color(1, 1, 1, 0)]},
	"pata": {"kit": "aves_chao", "tam": 0.78, "modo": 6, "pata_y": 0.14, "pescoco": Vector2(0.55, 0.25)},
	"patinho": {"kit": "aves_chao", "tam": 0.42, "modo": 6, "pata_y": 0.14, "pescoco": Vector2(0.55, 0.2)},
	"aguia_voando": {"kit": "aves_voo", "tam": 1.9, "modo": 2},
	"azulao_voando": {"kit": "aves_voo", "tam": 0.8, "modo": 2},
	"gaivota_voando": {"kit": "aves_voo", "tam": 1.15, "modo": 2},
	"urubu_voando": {"kit": "aves_voo", "tam": 1.8, "modo": 2},
	"pato_voando": {"kit": "aves_voo", "tam": 0.95, "modo": 2},
	"morcego_voando": {"kit": "aves_voo", "tam": 0.65, "modo": 2},
	# levantam voo com o próprio corpo (tools/aves_em_fuga.py): mesmo tamanho e mesma textura do que está no chão
	"flamingo_voando": {"kit": "fuga", "pele": "aves_chao", "tam": 1.45, "modo": 7, "asa": 1.42, "ombro": 0.64},
	"garca_voando": {"kit": "fuga", "pele": "aves_chao", "tam": 1.25, "modo": 7, "asa": 1.5, "ombro": 0.6},
	"coruja_voando": {"kit": "fuga", "pele": "extremos", "tam": 0.82, "modo": 7, "asa": 1.7, "ombro": 0.56},
	"pintarroxo_voando": {"kit": "fuga", "pele": "aves_voo", "tam": 0.5, "modo": 7, "asa": 1.6, "ombro": 0.56},
	# mar (viva_mar.gdshader)
	"tubarao": {"kit": "mar", "tam": 3.6, "mar": 0},
	"atum": {"kit": "mar", "tam": 1.25, "mar": 0},
	"peixe_azul": {"kit": "mar", "tam": 0.8, "mar": 0},
	"peixe_listrado": {"kit": "mar", "tam": 0.75, "mar": 0},
	"golfinho": {"kit": "mar", "tam": 2.3, "mar": 1},
	"baleia": {"kit": "mar", "tam": 10.5, "mar": 1},
	"tartaruga_mar": {"kit": "mar", "tam": 1.2, "mar": 2},
	"arraia": {"kit": "mar", "tam": 2.4, "mar": 2},
}

## Quem mora em cada bioma: [espécie, mínimo, máximo, peso, quando ("" sempre, "dia" ou "noite")].
const MORADORES := {
	"bosque": [["lebre", 1, 3, 3, ""], ["esquilo", 1, 3, 4, "dia"], ["azulao", 4, 8, 3, "dia"], ["pintarroxo", 3, 7, 3, "dia"], ["raposa", 1, 2, 2, ""], ["ourico", 1, 2, 2, ""], ["rato", 2, 4, 2, "noite"]],
	"campina": [["lebre", 2, 4, 4, ""], ["azulao", 5, 9, 3, "dia"], ["pintarroxo", 4, 8, 3, "dia"], ["raposa", 1, 2, 2, ""], ["ourico", 1, 2, 2, "noite"], ["rato", 2, 4, 2, ""]],
	"charco": [["sapo_verde", 3, 6, 5, ""], ["garca", 2, 4, 3, "dia"], ["capivara", 2, 4, 3, ""], ["lontra", 1, 3, 2, ""], ["rato", 2, 3, 1, "noite"]],
	"pedreira": [["bode", 2, 4, 4, ""], ["lagarto", 2, 4, 3, "dia"], ["tatu", 1, 2, 2, ""], ["besourao", 2, 5, 2, ""], ["azulao", 4, 7, 2, "dia"]],
	"canion": [["suricato", 3, 6, 4, "dia"], ["lagarto", 2, 4, 3, "dia"], ["urubu", 3, 5, 3, "dia"], ["tatu", 1, 2, 2, ""], ["bode", 2, 3, 2, ""], ["besourao", 2, 4, 1, ""]],
	"salinas": [["flamingo", 4, 7, 4, ""], ["siri", 3, 6, 3, ""], ["gaivota", 3, 6, 3, "dia"], ["lagarto", 1, 3, 2, "dia"]],
	"cinzas": [["salamandra", 2, 4, 4, ""], ["besourao", 3, 6, 4, ""], ["urubu", 2, 5, 3, "dia"]],
	"gelo": [["pinguim", 4, 8, 4, ""], ["raposa_neve", 1, 2, 2, ""], ["lebre_neve", 1, 3, 3, ""], ["coruja", 1, 1, 2, ""], ["bode", 2, 3, 1, ""]],
}
const NA_PRAIA := [["gaivota", 4, 8, 4, "dia"], ["siri", 3, 7, 4, ""]]
const NA_PRAIA_FRIA := [["foca", 2, 5, 4, ""], ["pinguim", 4, 8, 3, ""]]
## Quem fica com os pés na beira de cada lago; os patos nadam nos lagos dos outros biomas também.
const NA_BEIRA := {"salinas": ["flamingo", 5], "charco": ["garca", 3], "gelo": ["pinguim", 5], "bosque": ["lontra", 2]}
const SEM_PATOS := ["salinas", "gelo", "cinzas"]
## Bandos que cruzam o céu por baixo da câmera, por bioma: [peça, quantos, tinta]. À noite são morcegos.
const NO_CEU := {
	"bosque": ["pato_voando", 7], "campina": ["pato_voando", 7], "charco": ["gaivota_voando", 5], "salinas": ["gaivota_voando", 6],
	"pedreira": ["aguia_voando", 1], "gelo": ["aguia_voando", 1], "canion": ["urubu_voando", 3], "cinzas": ["urubu_voando", 3],
}
## No mar perto do jogador: [espécie, quantos, raio da volta, fundura, metros de mar aberto que precisa].
const NO_MAR := [
	["tubarao", 1, 7.0, 0.86, 9.0], ["golfinho", 3, 9.0, 0.7, 10.0], ["baleia", 1, 13.0, 1.6, 22.0], ["tartaruga_mar", 2, 4.0, 0.7, 5.0],
	["arraia", 2, 5.5, 1.0, 7.0], ["peixe_listrado", 8, 2.2, 0.4, 4.0], ["peixe_azul", 6, 2.6, 0.45, 4.0], ["atum", 7, 5.0, 0.7, 8.0],
]
const CORES_LUZ := {"bosque": Color(0.8, 1.0, 0.35), "campina": Color(1.0, 0.95, 0.4), "charco": Color(0.55, 1.0, 0.45), "gelo": Color(0.55, 0.8, 1.0), "salinas": Color(1.0, 0.75, 0.85)}

const CELULA := 25.0
## A câmera do jogo mostra uns 41 m para a frente e bem menos para os lados e para trás.
const ALCANCE := 46.0
const LARGA := 58.0
const VISTA := 20.0
## Quantos cabem de cada espécie ao mesmo tempo.
const TETO := 40
const VAGALUMES := 70
const VAGA_RAIO := 26.0
const SUSTO := 7.5
const VOLTA := 24.0
## Caça: a partir deste tamanho (m) o bicho aguenta dois golpes e vale mais XP; quanto tempo fica caído e em quanto
## tempo (s) outro grupo nasce no lugar de um que perdeu alguém.
const GRANDE := 1.2
const XP_CACA := Vector2i(1, 2)
const CAIDO := 3.0
const RENASCE := 390.0
## Ave levantando voo ainda é alcançada até esta altura do chão (m): pela arma na mão e pelo tiro.
const ALTO_GOLPE := 1.8
const ALTO_TIRO := 4.0

var main
var _semente := 0
## espécie -> {mm, mmi, n, min, max, tam}
var _desenho := {}
## célula -> grupo; e as células vazias ou de quem fugiu: célula -> hora em que pode voltar
var grupos := {}
var _vazias := {}
## Grupos da beira dos lagos: chave -> [lugar, espécie, quantos].
var _margens := {}
var lagos: Array = []
var mares: Array = []
## Barcas e cais perto do jogador, que os bichos do mar contornam (travessia.obstaculos_no_mar).
var _no_caminho: Array = []
var ceu: Dictionary = {}
var _t := 0.0
var _conta := 0.0
var _t_ceu := 12.0
var _corpos: Array = []
var _pos_ant := {}
var _vagas: MultiMesh
var _vagas_no: MultiMeshInstance3D
var _vagas_mat: ShaderMaterial
var _vagas_pos := PackedVector3Array()
var _vagas_forca := 0.0
var _vaga_i := 0
var _po_livre := 0  # ms: o próximo punhado de terra de quem foge
var _fracao := 1.0
var _quadro := 0
var _raio := PhysicsRayQueryParameters3D.new()
var _escondido := false


func montar() -> void:
	name = "FaunaViva"
	set_meta("relevo", true)
	_semente = int(main.semente)
	_raio.collision_mask = 64 | 256
	_fracao = 0.6 if Qualidade.atual() == "baixa" else 1.0
	_carregar()
	for i in main.lagos.size():
		_montar_lago(i)
	if not main.relevo.ilhas.is_empty():
		for linha in NO_MAR:
			var c := {"tipo": linha[0], "raio": linha[2], "fundo": linha[3], "aberto": linha[4], "centro": Vector3.INF, "t": randf() * 50.0, "aves": [], "some": 1.0, "espera": randf() * 3.0}
			for k in maxi(1, int(round(int(linha[1]) * _fracao))):
				c["aves"].append({"fase": randf(), "tam": randf_range(0.85, 1.15), "ciclo": randf() * TAU, "r": randf_range(0.55, 1.0), "y": -5.0})
			mares.append(c)
	_montar_vagalumes()


func _carregar() -> void:
	var pecas := {}
	for nome in ESPECIES:
		var d: Dictionary = ESPECIES[nome]
		var kit: String = d["kit"]
		var pele: String = d.get("pele", kit)
		for k in [kit, pele]:
			if not pecas.has(k):
				pecas[k] = load(PASTA % k).instantiate()
		var mi := pecas[kit].find_child(String(d.get("peca", nome)), true, false) as MeshInstance3D
		if mi == null:
			push_warning("fauna_viva: falta a peça de %s" % nome)
			continue
		var mat := ShaderMaterial.new()
		var dono := mi if pele == kit else pecas[pele].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var base := dono.get_active_material(0) as BaseMaterial3D
		if base != null:
			mat.set_shader_parameter("textura", base.albedo_texture)
		if d.has("mar"):
			mat.shader = preload("res://scripts/viva_mar.gdshader")
			mat.set_shader_parameter("modo", int(d["mar"]))
			mat.set_shader_parameter("nivel", RelevoScript.MAR_NIVEL)
			mat.set_shader_parameter("turva", 5.0 if float(d["tam"]) > 5.0 else 2.8)
		else:
			mat.shader = preload("res://scripts/viva.gdshader")
			for p in ["modo", "pata_y", "pescoco", "passo", "asa", "ombro"]:
				if d.has(p):
					mat.set_shader_parameter(p, d[p])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = mi.mesh
		mm.instance_count = TETO
		mm.visible_instance_count = 0
		var mmi := MultiMeshInstance3D.new()
		mmi.name = String(nome).capitalize().replace(" ", "")
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.visible = false
		# sombra só de quem é grande o bastante para ela aparecer
		if float(d["tam"]) < 0.6 or d.has("mar") or Qualidade.atual() == "baixa":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		if not d.has("mar"):
			Iluminacao.marcar_personagem(mmi)
		_desenho[nome] = {"mm": mm, "mmi": mmi, "n": 0, "min": Vector3.INF, "max": -Vector3.INF, "tam": float(d["tam"])}
	for k in pecas.values():
		k.free()


# ---------------------------------------------------------------- desenho

func _limpar() -> void:
	for d in _desenho.values():
		d["n"] = 0
		d["min"] = Vector3.INF
		d["max"] = -Vector3.INF


func _por(especie: String, pos: Vector3, base: Basis, escala: float, mov: Color, tinta: Color = Color(1, 1, 1, 0)) -> void:
	if _escondido:
		return
	var d: Dictionary = _desenho.get(especie, {})
	if d.is_empty() or int(d["n"]) >= TETO or escala <= 0.01:
		return
	var i: int = d["n"]
	var mm: MultiMesh = d["mm"]
	mm.set_instance_transform(i, Transform3D(base.scaled_local(Vector3.ONE * float(d["tam"]) * escala), pos))
	mm.set_instance_custom_data(i, mov)
	mm.set_instance_color(i, tinta)
	d["n"] = i + 1
	d["min"] = (d["min"] as Vector3).min(pos)
	d["max"] = (d["max"] as Vector3).max(pos)


func _mostrar() -> void:
	for d in _desenho.values():
		var n: int = d["n"]
		d["mmi"].visible = n > 0
		d["mm"].visible_instance_count = n
		if n > 0:
			var f: float = float(d["tam"]) * 1.8 + 0.3
			d["mmi"].custom_aabb = AABB(d["min"], d["max"] - d["min"]).grow(f)


static func _giro(dir: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(dir.x, dir.z))


# ---------------------------------------------------------------- a cada quadro

func _process(delta: float) -> void:
	if main == null or main.player == null or not is_instance_valid(main.player) or delta <= 0.0:
		return
	delta = minf(delta, 0.1)
	_t += delta
	var eu: Vector3 = main.player.global_position
	_limpar()
	if eu.y > -60.0:  # fora da Fenda e das Arenas
		_medir(delta)
		_conta -= delta
		if _conta <= 0.0:
			_conta = 0.5
			_povoar(eu)
		_quadro += 1
		var i := 0
		for g in grupos.values():
			i += 1
			# fora da tela não desenha e só pensa de vez em quando
			_escondido = Util.flat_dist(g["pos"], eu) > VISTA and not _na_tela(g["pos"])
			if _escondido:
				if (_quadro + i) % 6 == 0:
					for b in g["aves"]:
						_mexer(g, b, minf(delta * 6.0, 0.25))
				continue
			for b in g["aves"]:
				_mexer(g, b, delta)
		_escondido = false
		for l in lagos:
			if Util.flat_dist(l["centro"], eu) < LARGA:
				_mexer_lago(l, delta)
		_no_caminho = main.travessia.obstaculos_no_mar(eu, 75.0) if not mares.is_empty() else []
		for c in mares:
			_mexer_mar(c, eu, delta)
		_mexer_ceu(eu, delta)
	_mostrar()
	_vagalumes(eu, delta)


func _medir(delta: float) -> void:
	_corpos.clear()
	for p in [main.player] + main.remotos.values():
		if p == null or not is_instance_valid(p):
			continue
		var id: int = p.get_instance_id()
		var antes: Vector3 = _pos_ant.get(id, p.global_position)
		_pos_ant[id] = p.global_position
		_corpos.append([p.global_position, minf(Util.flat_dist(antes, p.global_position) / delta, 12.0)])


## O jogador mais perto: [posição, velocidade, distância].
func _perto(pos: Vector3) -> Array:
	var r := [Vector3.INF, 0.0, INF]
	for c in _corpos:
		var d := Util.flat_dist(c[0], pos)
		if d < float(r[2]):
			r = [c[0], c[1], d]
	return r


# ---------------------------------------------------------------- povoar

func _povoar(eu: Vector3) -> void:
	for k in grupos.keys():
		if Util.flat_dist(grupos[k]["pos"], eu) > LARGA:
			if grupos[k].get("cacado", false):
				_vazias[k] = _t + RENASCE
			grupos.erase(k)
	var n := int(ceil(ALCANCE / CELULA))
	var c0 := Vector2i(floori(eu.x / CELULA), floori(eu.z / CELULA))
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := c0 + Vector2i(dx, dz)
			if grupos.has(c) or float(_vazias.get(c, -1.0)) > _t:
				continue
			var g := _criar_grupo(c, eu)
			if g.is_empty():
				_vazias[c] = _t + (20.0 if main.is_night else 60.0)
			elif g.has("perto"):
				continue
			else:
				grupos[c] = g
	for k in _margens:
		var m: Array = _margens[k]
		var d := Util.flat_dist(m[0], eu)
		if not grupos.has(k) and float(_vazias.get(k, -1.0)) <= _t and d < ALCANCE and (_t < 2.0 or not _nasceria_a_vista(m[0], eu)):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("%d:%s" % [_semente, k])
			grupos[k] = _grupo(m[1], m[0], maxi(1, int(round(int(m[2]) * _fracao))), rng, "", 2.2)


func _na_tela(p: Vector3) -> bool:
	return main.camera != null and main.camera.is_inside_tree() and main.camera.is_position_in_frustum(p)


func _nasceria_a_vista(p: Vector3, eu: Vector3) -> bool:
	var d := Util.flat_dist(p, eu)
	return d < 14.0 or (d < 38.0 and _na_tela(Vector3(p.x, main.altura(p), p.z)))


func _chao_bom(p: Vector3, folga: float) -> bool:
	if Vector2(p.x, p.z).length() > main.MAPA_RAIO - 8.0 or main.em_lago(p, 0.6) or not main._livre(p, folga):
		return false
	var y: float = main.altura(p)
	if y < RelevoScript.MAR_NIVEL + 0.35:
		return false
	# árvore, pedra ou parede em cima do ponto (64 = cenário, 256 = pedras que só seguram o jogador)
	_raio.from = Vector3(p.x, y + 7.0, p.z)
	_raio.to = Vector3(p.x, y + 0.15, p.z)
	return get_world_3d().direct_space_state.intersect_ray(_raio).is_empty()


## O grupo que mora na célula, {} se ela fica vazia ou {"perto"} se está na vista e deve esperar.
func _criar_grupo(c: Vector2i, eu: Vector3) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%d" % [_semente, c.x, c.y])
	if rng.randf() > 0.62:
		return {}
	var pos := Vector3.INF
	for k in 5:
		var q := Vector3((c.x + rng.randf_range(0.12, 0.88)) * CELULA, 0, (c.y + rng.randf_range(0.12, 0.88)) * CELULA)
		if Vector2(q.x, q.z).length() > main.MURO_RAIO + 6.0 and _chao_bom(q, 1.6) and main.dist_trilha(q) > 3.0 and main.relevo.inclinacao(q) < 0.16:
			pos = q
			break
	if pos == Vector3.INF:
		return {}
	# não nasce na frente de quem está olhando
	if _t > 2.0 and _nasceria_a_vista(pos, eu):
		return {"perto": true}
	var bioma: String = main.estradas.bioma(pos)
	var lista: Array = MORADORES.get(bioma, MORADORES["campina"])
	if main.relevo.areia(pos) > 0.5:
		lista = NA_PRAIA_FRIA if bioma == "gelo" else NA_PRAIA
	var quando := "noite" if main.is_night else "dia"
	var soma := 0
	for l in lista:
		if l[4] == "" or l[4] == quando:
			soma += int(l[3])
	var x := rng.randi_range(1, maxi(soma, 1))
	for l in lista:
		if l[4] != "" and l[4] != quando:
			continue
		x -= int(l[3])
		if x <= 0:
			return _grupo(l[0], pos, maxi(1, int(round(rng.randi_range(l[1], l[2]) * _fracao))), rng, l[4])
	return {}


func _grupo(tipo: String, pos: Vector3, quantos: int, rng: RandomNumberGenerator, quando := "", espalha := 0.0) -> Dictionary:
	pos.y = main.altura(pos)
	var g := {"pos": pos, "tipo": tipo, "aves": [], "quando": quando}
	var raio := espalha if espalha > 0.0 else 0.9 + 0.55 * sqrt(quantos) * clampf(float(ESPECIES[tipo]["tam"]) * 1.15, 0.7, 2.0)
	for i in quantos:
		var p := pos
		for k in 6:
			var a := rng.randf() * TAU
			p = pos + Vector3(cos(a), 0, sin(a)) * raio * sqrt(rng.randf())
			if _chao_bom(p, 0.7):
				break
		p.y = main.altura(p)
		g["aves"].append({"pos": p, "casa": p, "rumo": rng.randf() * TAU, "vel": 0.0, "estado": "parado", "t": rng.randf_range(0.5, 5.0),
			"tam": rng.randf_range(0.86, 1.14), "andar": 0.0, "baixa": 0.0, "come": false, "ciclo": rng.randf() * TAU, "atraso": rng.randf_range(0.0, 0.45),
			"giro": rng.randf_range(-0.7, 0.7), "alto": rng.randf_range(6.0, 10.0), "some": 0.0, "nrm": main.relevo.normal(p), "nrm_em": p})
	return g


# ---------------------------------------------------------------- bichos do chão

## Quem foge levanta terra: um punhado na arrancada e outros enquanto corre, poucos no mapa todo.
func _po_da_fuga(b: Dictionary, d: Dictionary, quer: float, delta: float) -> void:
	b["po"] = float(b.get("po", 0.0)) - delta
	if quer < 2.4 or float(b["po"]) > 0.0 or Time.get_ticks_msec() < _po_livre:
		return
	b["po"] = 0.42
	_po_livre = Time.get_ticks_msec() + 160
	Bichos.terra(main, b["pos"], clampf(float(d["tam"]) * 0.55, 0.32, 0.85), -(b["dir"] as Vector3))


func _mexer(g: Dictionary, b: Dictionary, delta: float) -> void:
	var tipo: String = g["tipo"]
	var d: Dictionary = ESPECIES[tipo]
	var jeito: String = d["jeito"]
	var estado: String = b["estado"]
	b["t"] = float(b["t"]) - delta
	if estado == "morto":
		_caido(g, b, d, delta)
		return
	if jeito == "ave" and estado in ["voa", "fora", "pousa"]:
		_voar(g, b, d, delta)
		return
	var perto := _perto(b["pos"])
	var susto := SUSTO * (1.0 if float(perto[1]) > 3.0 else 0.62)
	if jeito == "calmo":
		susto *= 0.45
	elif float(d["tam"]) < 0.6 and jeito != "ave":
		susto *= 0.7
	if estado != "foge" and estado != "toca" and float(perto[2]) < susto:
		_assustar(g, b, jeito, perto[0])
		estado = b["estado"]
		if estado == "voa":
			_voar(g, b, d, delta)
			return
	var quer := 0.0
	match estado:
		"parado":
			if float(b["t"]) <= 0.0:
				b["come"] = randf() < 0.5 and not d.has("nao_come")
				b["t"] = randf_range(1.2, 4.5)
				if float(d.get("anda", 0.0)) > 0.0 and randf() < 0.55:
					var a := randf() * TAU
					b["alvo"] = b["casa"] + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, 2.8)
					b["estado"] = "anda"
				elif randf() < 0.4:
					b["vira"] = float(b["rumo"]) + randf_range(-1.3, 1.3)
			if b.has("vira"):
				b["rumo"] = rotate_toward(float(b["rumo"]), float(b["vira"]), delta * 3.0)
		"anda":
			quer = float(d["anda"])
			var para: Vector3 = b["alvo"] - b["pos"]
			para.y = 0.0
			if para.length() < 0.15 or float(b["t"]) < -4.0 or not _andar(b, para.normalized(), quer, delta, 6.0):
				b["estado"] = "parado"
				b["t"] = randf_range(1.0, 5.0)
				b.erase("vira")
		"foge":
			quer = float(d["foge"])
			var dir: Vector3 = b["dir"]
			_po_da_fuga(b, d, quer, delta)
			if not _andar(b, dir, quer, delta, 10.0):
				b["dir"] = dir.rotated(Vector3.UP, randf_range(0.7, 1.4) * (1.0 if float(b["giro"]) > 0.0 else -1.0))
			if jeito == "toca" and float(b["t"]) <= 0.0:
				b["estado"] = "toca"
				b["t"] = randf_range(7.0, 12.0)
				Bichos.terra(main, b["pos"], 0.85, -(b["dir"] as Vector3))
			elif float(b["t"]) <= 0.0:
				if float(perto[2]) > SUSTO + 2.0:
					b["estado"] = "parado"
					b["casa"] = b["pos"]
					b["t"] = randf_range(1.0, 3.0)
				else:
					_assustar(g, b, jeito, perto[0])
		"toca":
			b["some"] = move_toward(float(b["some"]), 1.0, delta * 5.0)
			if float(b["t"]) <= 0.0 and float(perto[2]) > SUSTO + 3.0:
				b["estado"] = "sai"
		"sai":
			b["some"] = move_toward(float(b["some"]), 0.0, delta * 2.0)
			if float(b["some"]) <= 0.0:
				b["estado"] = "parado"
	b["vel"] = move_toward(float(b["vel"]), quer, delta * 14.0)
	var vel: float = b["vel"]
	var tam: float = float(b["tam"])
	b["andar"] = move_toward(float(b["andar"]), 1.0 if quer > 0.0 else 0.0, delta * 6.0)
	b["baixa"] = move_toward(float(b["baixa"]), 1.0 if b["come"] and estado == "parado" else 0.0, delta * 3.0)
	var y := 0.0
	var arfa := 0.0
	if int(d["modo"]) == 3:
		# aos pulos: um arco por ciclo, com a pressa pedindo pulos mais compridos
		var alto := float(d.get("alto", 0.15)) * clampf(0.6 + vel * 0.12, 0.6, 1.3)
		if float(b["andar"]) > 0.01:
			b["ciclo"] = fmod(float(b["ciclo"]) + delta * TAU * clampf(1.6 + vel * 0.28, 1.6, 3.4), TAU)
			y = maxf(sin(float(b["ciclo"])), 0.0) * alto * float(b["andar"])
			arfa = -cos(float(b["ciclo"])) * 0.3 * float(b["andar"]) if sin(float(b["ciclo"])) > 0.0 else 0.0
	else:
		var passo_m := maxf(float(d.get("passo", 0.08)) * float(d["tam"]) * tam * 4.0, 0.05)
		b["ciclo"] = fmod(float(b["ciclo"]) + delta * minf(vel / passo_m * TAU, 26.0), TAU * 8.0)
	var some: float = b["some"]
	if some >= 1.0:
		return
	var pos: Vector3 = b["pos"]
	if (b["nrm_em"] as Vector3).distance_squared_to(pos) > 0.12:
		b["nrm_em"] = pos
		b["nrm"] = main.relevo.normal(pos)
	var base := _giro_no_chao(float(b["rumo"]), b["nrm"], 0.35 if int(d["modo"]) == 1 else 0.85)
	if d.get("lado", false) and quer > 0.0:
		base = base * Basis(Vector3.UP, PI * 0.5)  # siri anda de lado
	if arfa != 0.0:
		base = base * Basis(Vector3.RIGHT, arfa)
	var mov := Color(b["andar"], b["baixa"], b["ciclo"], float(b["andar"]) if d.get("ginga", false) else 0.0)
	var qual := tipo
	if estado == "foge" and d.has("corre"):
		qual = d["corre"]
	_por(qual, pos + Vector3(0, y - some * float(d["tam"]) * 0.6, 0), base, tam * (1.0 - some * 0.6), mov, ESPECIES[qual].get("tinta", Color(1, 1, 1, 0)))


static func _giro_no_chao(rumo: float, nrm: Vector3, quanto: float) -> Basis:
	var up := Vector3.UP.lerp(nrm, quanto).normalized()
	var f := Vector3(sin(rumo), 0, cos(rumo))
	var x := up.cross(f).normalized()
	return Basis(x, up, x.cross(up))


## Um passo; devolve false se bateu em árvore, pedra, água ou degrau.
func _andar(b: Dictionary, dir: Vector3, vel: float, delta: float, vira: float) -> bool:
	var pos: Vector3 = b["pos"]
	var p := pos + dir * vel * delta
	var y: float = main.altura(p)
	# olha um pouco adiante, para não parar com o focinho dentro da pedra
	var adiante := pos + dir * maxf(vel * delta, 0.5)
	if not _chao_bom(adiante, 0.75) or absf(main.altura(adiante) - pos.y) > 0.75:
		# quem já começou num canto apertado pode sair dele
		if _chao_bom(pos, 0.75):
			return false
	p.y = y
	b["pos"] = p
	b["rumo"] = rotate_toward(float(b["rumo"]), atan2(dir.x, dir.z), delta * vira)
	return true


func _assustar(g: Dictionary, b: Dictionary, jeito: String, de: Vector3) -> void:
	var dir: Vector3 = b["pos"] - de
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
	b.erase("vira")
	if jeito == "ave":
		# um viu, o bando inteiro levanta
		var bando: Vector3 = g["pos"] - de
		bando.y = 0.0
		bando = bando.normalized() if bando.length() > 0.1 else dir
		for o in g["aves"]:
			if o["estado"] in ["voa", "fora", "pousa", "morto"]:
				continue
			o["estado"] = "voa"
			o["t"] = 0.0
			o["voo"] = -float(o["atraso"])
			o["dir"] = bando
			o["de"] = o["pos"]
		var grande := float(ESPECIES[g["tipo"]]["tam"]) > 0.6
		Fx.play_em("asas", g["pos"] + Vector3(0, 0.8, 0), -4.0 if grande else -10.0, 0.1, 1.0 if grande else 1.5)
		Bichos.penas(main, g["pos"] + Vector3(0, 0.7, 0), 5 if grande else 3, Color(0.62, 0.58, 0.52), 0.7)
		return
	b["dir"] = dir.rotated(Vector3.UP, float(b["giro"]))
	b["estado"] = "foge"
	b["t"] = randf_range(0.5, 1.1) if jeito == "toca" else randf_range(1.2, 2.2)
	if jeito == "calmo":
		b["t"] = 1.0


# ---------------------------------------------------------------- caça

## Golpe de arma na mão de `quem` (o jogador deste computador). `acerta(para, raio)`: a forma do golpe, a partir dele.
func golpear(quem: Node3D, acerta: Callable) -> void:
	var de := quem.global_position
	atingir(func(q: Vector3, raio: float) -> bool: return acerta.call((q - de) * Vector3(1, 0, 1), raio), de)


## Fere todo bicho do chão em que `pega(pos, raio)` vale. `de`: de onde veio, para ele cair para o outro lado.
func atingir(pega: Callable, de: Vector3, tiro: bool = false) -> void:
	if main.state != "playing" or main.preparo:
		return
	for g in grupos.values():
		if absf((g["pos"] as Vector3).y - de.y) > 25.0 or Util.flat_dist(g["pos"], de) > LARGA:
			continue
		var d: Dictionary = ESPECIES[g["tipo"]]
		for b in g["aves"]:
			if b["estado"] in ["morto", "fora", "pousa"] or float(b["some"]) > 0.6:
				continue
			var pos: Vector3 = b["pos"]
			var alto: float = pos.y - main.altura(pos)
			if alto > (ALTO_TIRO if tiro else ALTO_GOLPE):
				continue
			if pega.call(pos, maxf(float(d["tam"]) * float(b["tam"]) * 0.4, 0.3)) and _descansou(b):
				_ferir(g, b, d, de)


## O mesmo golpe, ou a mesma flecha de um quadro para o outro, não conta duas vezes no mesmo bicho.
func _descansou(b: Dictionary) -> bool:
	if _t < float(b.get("ferido", -1.0)):
		return false
	b["ferido"] = _t + 0.25
	return true


func _ferir(g: Dictionary, b: Dictionary, d: Dictionary, de: Vector3) -> void:
	var grande := float(d["tam"]) >= GRANDE
	var pos: Vector3 = b["pos"]
	b["golpes"] = int(b.get("golpes", 0)) + 1
	Fx.play_em("impacto", pos, -8.0)
	if d["jeito"] == "ave":
		Bichos.penas(main, pos + Vector3(0, 0.4, 0), 5, Color(0.62, 0.58, 0.52), 0.7)
	else:
		Bichos.terra(main, pos, 0.5 if not grande else 0.9, (pos - de).normalized() * Vector3(1, 0, 1))
	var morre: bool = int(b["golpes"]) >= (2 if grande else 1)
	if morre:
		b["estado"] = "morto"
		b["t"] = CAIDO
		b["cai"] = 0.0
		b["queda"] = maxf(pos.y - main.altura(pos), 0.0)
		b["vel"] = 0.0
		g["cacado"] = true
		var xp := XP_CACA.y if grande else XP_CACA.x
		main.progressao.xp_local(xp)
		Fx.float_text(pos + Vector3(0, 0.9, 0), "+%d XP" % xp, Color(0.55, 0.95, 1.0))
	# o resto do grupo (e quem sobreviveu ao golpe) foge
	for o in g["aves"]:
		if not o["estado"] in ["morto", "foge", "toca", "voa", "fora", "pousa"]:
			_assustar(g, o, d["jeito"], de)


## Tomba de lado, fica no chão um instante e some na terra.
func _caido(g: Dictionary, b: Dictionary, d: Dictionary, delta: float) -> void:
	if float(b["some"]) >= 1.0:
		return
	var tam: float = b["tam"]
	b["cai"] = minf(float(b["cai"]) + delta * 4.0, 1.0)
	b["queda"] = maxf(float(b["queda"]) - delta * 7.0, 0.0)
	if float(b["t"]) <= 0.0:
		b["some"] = minf(float(b["some"]) + delta * 1.5, 1.0)
	var k := smoothstep(0.0, 1.0, float(b["cai"]))
	var pos: Vector3 = b["pos"]
	# deitado, o corpo se apoia no flanco e não no meio dele
	pos.y = main.altura(pos) + float(b["queda"]) + float(d["tam"]) * tam * (0.13 * k - 0.45 * float(b["some"]))
	var base := _giro_no_chao(float(b["rumo"]), main.relevo.normal(pos), 0.85) * Basis(Vector3.BACK, PI * 0.5 * k * signf(float(b["giro"]) + 0.001))
	_por(g["tipo"], pos, base, tam, Color(0, 0, b["ciclo"], 0), d.get("tinta", Color(1, 1, 1, 0)))


# ---------------------------------------------------------------- voo

func _voar(g: Dictionary, b: Dictionary, d: Dictionary, delta: float) -> void:
	var voa: Array = d["voa"]
	var tam: float = float(b["tam"]) * float(voa[1]) / float(ESPECIES[voa[0]]["tam"])
	var de: Vector3 = b["de"]
	# quem voa com o próprio corpo sai da pose em que estava e volta a ela ao pousar, sem salto
	var proprio := int(ESPECIES[voa[0]]["modo"]) == 7
	match String(b["estado"]):
		"voa":
			b["voo"] = float(b["voo"]) + delta
			var t: float = b["voo"]
			if t < 0.0:
				_por(g["tipo"], de, Basis(Vector3.UP, float(b["rumo"])), float(b["tam"]), Color(0, 0, 0, 0))
				return
			var curva := float(b["giro"])
			var dir: Vector3 = (b["dir"] as Vector3).rotated(Vector3.UP, curva * 0.7 + t * 0.16 * signf(curva))
			var p := de + dir * (2.6 * t + 1.0 * t * t)
			var estica := smoothstep(0.0, 0.7, t) if proprio else 1.0
			p.y = de.y + 0.15 * estica + float(b["alto"]) * (1.0 - exp(-t * 0.7)) + 0.5 * t
			b["pos"] = p
			if t > 6.0:
				b["estado"] = "fora"
				b["t"] = randf_range(14.0, 22.0)
				return
			b["ciclo"] = fmod(float(b["ciclo"]) + delta * (26.0 if float(voa[1]) < 0.81 else 13.0), TAU * 8.0)
			var bate := 1.0 if t < 3.0 or fmod(t + float(b["atraso"]) * 5.0, 2.2) < 1.3 else 0.12
			b["andar"] = move_toward(float(b["andar"]), bate, delta * 4.0)
			var base := _giro(dir)
			if proprio:
				base = Basis(Vector3.UP, lerp_angle(float(b["rumo"]), atan2(dir.x, dir.z), smoothstep(0.0, 0.5, t)))
			base = base * Basis(Vector3.RIGHT, -0.5 * exp(-t * 0.8) * estica) * Basis(Vector3.BACK, -0.3 * signf(curva) * estica)
			_por(voa[0], p, base, tam * clampf((6.0 - t) * 1.5, 0.0, 1.0), Color(0, estica, b["ciclo"], b["andar"]), voa[2])
		"fora":
			var perto := _perto(g["pos"])
			if float(b["t"]) <= 0.0 and float(perto[2]) > VOLTA and not (main.is_night and g["quando"] == "dia"):
				b["estado"] = "pousa"
				b["voo"] = -float(b["atraso"]) * 2.5
				b["pos"] = b["casa"]
				b["de"] = b["casa"]
		"pousa":
			b["voo"] = float(b["voo"]) + delta
			var k := clampf(float(b["voo"]) / 3.8, 0.0, 1.0)
			if float(b["voo"]) < 0.0:
				return
			var dir := Vector3.FORWARD.rotated(Vector3.UP, float(b["giro"]) * 3.0)
			if k >= 1.0:
				b["estado"] = "parado"
				b["t"] = randf_range(0.5, 3.0)
				b["rumo"] = atan2(dir.x, dir.z)
				b["andar"] = 0.0
				return
			var q := 1.0 - k
			b["ciclo"] = fmod(float(b["ciclo"]) + delta * (24.0 if float(voa[1]) < 0.81 else 12.0), TAU * 8.0)
			var aberta := 1.0 - smoothstep(0.84, 1.0, k) if proprio else 1.0
			_por(voa[0], de - dir * 22.0 * q + Vector3(0, float(b["alto"]) * q * q + 0.15 * aberta, 0), _giro(dir) * Basis(Vector3.RIGHT, -0.4 * smoothstep(0.7, 1.0, k) * aberta),
				tam * minf(k * 6.0, 1.0), Color(0, aberta, b["ciclo"], 1.0 if k > 0.65 else 0.25), voa[2])


# ---------------------------------------------------------------- lagos

func _montar_lago(i: int) -> void:
	var l: Array = main.lagos[i]
	var centro: Vector3 = l[0]
	var raio := float(l[1])
	var bioma: String = "campina" if Vector2(centro.x, centro.z).length() < 90.0 else main.estradas.bioma(centro)
	var rng := RandomNumberGenerator.new()
	rng.seed = _semente + 991 * (i + 1)
	var d := {"centro": centro, "raio": maxf(raio - 1.7, 1.2), "nivel": main.relevo.nivel_lago(i), "patos": [], "foge": Vector3.ZERO, "t": rng.randf() * 60.0, "some": 0.0, "anel": 0.0, "sentido": 1.0 if rng.randf() < 0.5 else -1.0}
	if not bioma in SEM_PATOS:
		d["patos"].append({"tipo": "pata", "atras": 0.0, "fora": 0.62, "tam": 1.0, "ciclo": 0.0})
		for k in rng.randi_range(3, 5):
			d["patos"].append({"tipo": "patinho", "atras": 0.75 + 0.45 * k, "fora": 0.62, "tam": rng.randf_range(0.85, 1.1), "ciclo": rng.randf() * 6.0})
		for k in 1 if raio < 6.0 else 2:
			d["patos"].append({"tipo": "pato", "atras": 9.0 + 7.0 * k, "fora": 0.35 + 0.4 * k, "tam": rng.randf_range(0.95, 1.05), "ciclo": rng.randf() * 6.0})
		lagos.append(d)
	if NA_BEIRA.has(bioma):
		# grupo fixo na margem: entra na lista dos grupos quando o jogador chega perto
		var a := rng.randf() * TAU
		for k in 12:
			var p := centro + Vector3(cos(a), 0, sin(a)) * (raio + 1.6)
			if _chao_bom(p, 1.0):
				_margens[Vector2i(100000 + i, 0)] = [p, NA_BEIRA[bioma][0], NA_BEIRA[bioma][1]]
				break
			a += TAU / 12.0


func _mexer_lago(l: Dictionary, delta: float) -> void:
	var clima = main.clima
	var sem_agua: bool = clima != null and (clima.gelo > 0.25 or clima.seca > 0.45)
	l["some"] = move_toward(float(l["some"]), 1.0 if sem_agua or main.is_night else 0.0, delta * 0.4)
	if float(l["some"]) >= 1.0:
		return
	var centro: Vector3 = l["centro"]
	var raio: float = l["raio"]
	# quem chega na margem empurra a família para o outro lado
	var perto := _perto(centro)
	var empurra := Vector3.ZERO
	var medo := 0.0
	if float(perto[2]) < raio + 5.0:
		empurra = centro - (perto[0] as Vector3)
		empurra.y = 0.0
		medo = clampf((raio + 5.0 - float(perto[2])) / 4.0, 0.0, 1.0)
		empurra = empurra.normalized() * raio * 0.55 * medo
	l["foge"] = (l["foge"] as Vector3).move_toward(empurra, delta * 1.3)
	l["t"] = float(l["t"]) + delta * 0.45 * (1.0 + 1.6 * medo)
	l["anel"] = float(l["anel"]) - delta
	var faz_anel: bool = float(l["anel"]) <= 0.0
	if faz_anel:
		l["anel"] = 0.8
	for p in l["patos"]:
		var tt: float = float(l["t"]) - float(p["atras"])
		var aqui := _volta_lago(l, p, tt)
		var frente := _volta_lago(l, p, tt + 0.2) - aqui
		p["ciclo"] = fmod(float(p["ciclo"]) + delta * 6.0, TAU * 8.0)
		# de vez em quando enfia a cabeça na água
		var come := smoothstep(0.93, 0.98, sin(_t * 0.35 + float(p["atras"]) * 3.0)) * (1.0 - medo)
		var onde := centro + aqui + Vector3(0, float(l["nivel"]) - float(ESPECIES[p["tipo"]]["tam"]) * 0.2, 0)
		_por(p["tipo"], onde, _giro(frente), float(p["tam"]) * (1.0 - float(l["some"])), Color(1, come, p["ciclo"], 0))
		if faz_anel and p["tipo"] != "patinho" and main.natureza != null and Util.flat_dist(onde, main.player.global_position) < 24.0:
			main.natureza.anel(Vector3(onde.x, float(l["nivel"]), onde.z), 0.7, 0.35)


func _volta_lago(l: Dictionary, p: Dictionary, t: float) -> Vector3:
	var raio: float = l["raio"]
	var r := raio * float(p["fora"]) * (1.0 + 0.25 * sin(t * 0.37))
	var a := float(l["sentido"]) * t / maxf(raio * float(p["fora"]), 1.0) + 0.35 * sin(t * 0.53)
	var q: Vector3 = Vector3(cos(a) * r, 0, sin(a) * r) + l["foge"]
	return q if q.length() < raio else q.normalized() * raio


# ---------------------------------------------------------------- mar

func _mexer_mar(c: Dictionary, eu: Vector3, delta: float) -> void:
	var centro: Vector3 = c["centro"]
	var longe := centro == Vector3.INF or Util.flat_dist(centro, eu) > 46.0
	var clima = main.clima
	# mar fervendo ou congelado: ninguém à vista
	var ruim: bool = clima != null and (clima.fervura > 0.2 or clima.gelo > 0.35)
	# a baleia não cabe entre a barca e a costa: mergulha e aparece noutro lugar
	var espanta: bool = c["tipo"] == "baleia" and not longe and _barca_perto(centro, float(c["raio"]) + 13.0)
	if espanta and float(c["some"]) >= 1.0:
		c["centro"] = Vector3.INF
		return
	c["some"] = move_toward(float(c["some"]), 1.0 if longe or ruim or espanta else 0.0, delta * 0.7)
	c["espera"] = float(c["espera"]) - delta
	if longe and float(c["espera"]) <= 0.0:
		c["espera"] = randf_range(1.5, 3.0)
		_achar_mar(c, eu)
	if float(c["some"]) >= 1.0 or c["centro"] == Vector3.INF:
		return
	centro = c["centro"]
	c["t"] = float(c["t"]) + delta
	var tipo: String = c["tipo"]
	var raio: float = c["raio"]
	var vel: float = {"tubarao": 1.7, "golfinho": 3.4, "baleia": 1.5, "tartaruga_mar": 0.7, "arraia": 1.0, "atum": 2.6}.get(tipo, 0.9)
	var nivel: float = RelevoScript.MAR_NIVEL
	for b in c["aves"]:
		var fase: float = b["fase"]
		var r := raio * (float(b["r"]) if tipo != "golfinho" else 0.85 + 0.15 * float(b["r"]))
		var solto := 0.35 if tipo in ["golfinho", "atum", "peixe_listrado", "peixe_azul"] else TAU
		var a := fase * solto * 2.0 + float(c["t"]) * vel / raio + 0.2 * sin(float(c["t"]) * 0.4 + fase * 9.0)
		var pos := centro + Vector3(cos(a) * r, 0, sin(a) * r * 0.8)
		var a2 := a + 0.03
		var dir := centro + Vector3(cos(a2) * r, 0, sin(a2) * r * 0.8) - pos
		var antes: Vector3 = b.get("onde", pos)
		pos = Barca.contornar(b, pos, _no_caminho, float(ESPECIES[tipo]["tam"]) * 0.5, vel, delta)
		if b.has("onde"):
			# desviado, o rumo é o do caminho que ele faz de verdade
			var anda := pos - antes
			var quer := atan2(anda.x, anda.z) if anda.length() > 0.15 * delta else float(b.get("rumo", atan2(dir.x, dir.z)))
			b["rumo"] = rotate_toward(float(b.get("rumo", atan2(dir.x, dir.z))), quer, delta * 4.0)
			dir = Vector3(sin(b["rumo"]), 0, cos(b["rumo"]))
		else:
			b.erase("rumo")
		var fundo: float = c["fundo"]
		var y := -fundo - 0.15 * sin(float(c["t"]) * 0.6 + fase * 11.0)
		var arfa := 0.0
		var forca := 0.7
		if tipo == "golfinho":
			# salta em arco, um depois do outro
			var u := fposmod(float(c["t"]) / 5.2 + fase * 0.35, 1.0) * 5.2
			if u < 1.35:
				var k := u / 1.35
				y = lerpf(-fundo, -0.35, sin(k * PI)) + sin(k * PI) * 1.75
				arfa = lerpf(-0.95, 0.95, k)
		elif tipo == "baleia":
			# dorme embaixo, sobe para respirar e, às vezes, mostra o rabo ao descer
			var u := fposmod(float(c["t"]) / 16.0 + fase, 1.0)
			var sobe := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.42, 0.62, u))
			y = lerpf(-3.4, -0.75, sobe)
			arfa = -0.22 * smoothstep(0.0, 0.1, u) * (1.0 - smoothstep(0.12, 0.24, u)) + 0.42 * smoothstep(0.42, 0.5, u) * (1.0 - smoothstep(0.54, 0.68, u))
			forca = 0.45
			if u > 0.2 and not b.get("soprou", false):
				b["soprou"] = true
				var topo := pos + dir.normalized() * 2.6
				if float(c["some"]) < 0.3:
					Agua.baleia(main, Vector3(topo.x, nivel, topo.z))
					Fx.play_em("agua", topo, -9.0, 0.1, 0.6)
			elif u < 0.1:
				b["soprou"] = false
		elif tipo == "tubarao":
			forca = 0.8
			y += 0.12 * sin(float(c["t"]) * 0.25)
		elif tipo == "arraia" or tipo == "tartaruga_mar":
			forca = 0.8
		var fora := y > -0.1
		if fora != bool(b.get("fora", false)):
			b["fora"] = fora
			if tipo == "golfinho" and float(c["some"]) < 0.3:
				Agua.respingo(main, Vector3(pos.x, nivel, pos.z), 1.0 if fora else 1.5)
		# o fundo do mar pode ser raso perto da praia (o relevo, não main.altura: ela conta o convés e o tablado do cais)
		var leito: float = main.relevo.altura(pos) + float(ESPECIES[tipo]["tam"]) * 0.12 - nivel
		y = maxf(y, leito)
		b["some"] = move_toward(float(b.get("some", 0.0)), 1.0 if leito > -0.12 else 0.0, delta * 2.0)
		b["ciclo"] = fmod(float(b["ciclo"]) + delta * {"baleia": 1.3, "tartaruga_mar": 2.2, "arraia": 2.4, "tubarao": 3.6, "golfinho": 6.0}.get(tipo, 9.0), TAU * 8.0)
		b["lugar"] = Vector3(pos.x, nivel + y, pos.z)
		_por(tipo, b["lugar"], _giro(dir) * Basis(Vector3.RIGHT, arfa), float(b["tam"]), Color(forca, maxf(c["some"], b["some"]), b["ciclo"], 0))


func _barca_perto(p: Vector3, raio: float) -> bool:
	return get_tree().get_nodes_in_group("barcas").any(func(b): return b.visible and Util.flat_dist(b.global_position, p) < raio)


func _achar_mar(c: Dictionary, eu: Vector3) -> void:
	if eu.y > RelevoScript.MAR_NIVEL + 16.0 and main.relevo.dist_costa(eu) < -60.0:
		return
	var folga: float = c["aberto"]
	for k in 18:
		var a := randf() * TAU
		var q := eu + Vector3(cos(a), 0, sin(a)) * randf_range(13.0, 24.0 + folga * 0.6)
		if main.relevo.dist_costa(q) < folga or Vector2(q.x, q.z).length() > main.MAPA_RAIO - 14.0:
			continue
		# a volta inteira tem de caber na água
		var cabe := true
		for j in 6:
			var w := TAU / 6.0 * j
			if main.altura(q + Vector3(cos(w), 0, sin(w)) * float(c["raio"])) > RelevoScript.MAR_NIVEL - 0.7:
				cabe = false
				break
		if c["tipo"] == "baleia" and _barca_perto(q, float(c["raio"]) + 20.0):
			cabe = false
		for o in mares:
			if o != c and o["centro"] != Vector3.INF and Util.flat_dist(o["centro"], q) < (float(o["raio"]) + float(c["raio"])) * 0.7:
				cabe = false
				break
		if cabe:
			c["centro"] = Vector3(q.x, 0, q.z)
			for b in c["aves"]:
				b.erase("onde")
				b.erase("rumo")
			return


# ---------------------------------------------------------------- céu

## De tempos em tempos um bando passa por cima do jogador, abaixo da câmera, e a sombra dele cruza o chão.
func _mexer_ceu(eu: Vector3, delta: float) -> void:
	if ceu.is_empty():
		_t_ceu -= delta
		if _t_ceu > 0.0 or Util.flat_dist(eu, Vector3.ZERO) < main.MURO_RAIO:
			return
		_t_ceu = randf_range(22.0, 45.0)
		if main.clima != null and main.clima.chuva + main.clima.neve > 0.6:
			return
		var linha: Array = ["morcego_voando", 7] if main.is_night else NO_CEU.get(main.estradas.bioma(eu), ["gaivota_voando", 4])
		var dir := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		var lado := Vector3(-dir.z, 0, dir.x)
		ceu = {"tipo": linha[0], "dir": dir, "de": eu - dir * 38.0 + lado * randf_range(-9.0, 9.0) + Vector3(0, randf_range(5.0, 7.0), 0), "t": 0.0, "aves": []}
		for i in int(linha[1]):
			# em V: um na ponta e os outros abrindo para os dois lados
			var fila := (i + 1) / 2
			var s := 1.0 if i % 2 == 0 else -1.0
			ceu["aves"].append({"desl": lado * s * fila * 1.25 - dir * fila * 1.1, "ciclo": randf() * TAU, "fase": randf() * TAU, "tam": randf_range(0.92, 1.08)})
		return
	ceu["t"] = float(ceu["t"]) + delta
	var tipo: String = ceu["tipo"]
	var t: float = ceu["t"]
	var plana := tipo in ["aguia_voando", "urubu_voando"]
	var morcego := tipo == "morcego_voando"
	var vel := 5.5 if plana else 8.5
	for b in ceu["aves"]:
		var f: float = b["fase"]
		var p: Vector3 = ceu["de"] + ceu["dir"] * vel * t + b["desl"]
		var dir: Vector3 = ceu["dir"]
		var bate := 1.0
		if plana:
			# sobe em volta no ar quente, quase sem bater asa
			var w := t * 0.5 + f
			p = ceu["de"] + ceu["dir"] * 4.6 * t + Vector3(cos(w), 0.12 * sin(w * 0.7), sin(w)) * 6.0
			dir = (ceu["dir"] * 4.6 + Vector3(-sin(w), 0, cos(w)) * 3.0).normalized()
			bate = 0.75 if fmod(t + f, 7.0) < 1.4 else 0.06
		elif morcego:
			p += Vector3(sin(t * 3.1 + f) * 1.2, sin(t * 4.3 + f * 2.0) * 0.6, cos(t * 2.7 + f) * 1.2)
			dir = (dir + Vector3(cos(t * 3.1 + f), 0, -sin(t * 2.7 + f)) * 0.45).normalized()
		else:
			p.y += 0.2 * sin(t * 1.3 + f)
		# acompanha o relevo sem raspar no chão
		p.y = maxf(p.y, main.altura(p) + 3.0)
		b["ciclo"] = fmod(float(b["ciclo"]) + delta * (22.0 if morcego else (8.0 if plana else 11.0)), TAU * 8.0)
		_por(tipo, p, _giro(dir) * Basis(Vector3.BACK, 0.35 if plana else 0.0), float(b["tam"]), Color(0, 0, b["ciclo"], bate))
	if t * vel > 90.0:
		ceu = {}


# ---------------------------------------------------------------- vaga-lumes

func _montar_vagalumes() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_vagas = MultiMesh.new()
	_vagas.transform_format = MultiMesh.TRANSFORM_3D
	_vagas.use_colors = true
	_vagas.use_custom_data = true
	_vagas.mesh = q
	_vagas.instance_count = int(VAGALUMES * _fracao)
	for i in _vagas.instance_count:
		_vagas_pos.append(Vector3.INF)
		_vagas.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, -90, 0)))
		_vagas.set_instance_custom_data(i, Color(randf(), randf_range(0.16, 0.3), 0, 0))
		_vagas.set_instance_color(i, Color(0, 0, 0))
	_vagas_no = MultiMeshInstance3D.new()
	_vagas_no.name = "VagaLumes"
	_vagas_no.multimesh = _vagas
	_vagas_mat = ShaderMaterial.new()
	_vagas_mat.shader = preload("res://scripts/vagalume.gdshader")
	_vagas_no.material_override = _vagas_mat
	_vagas_no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vagas_no.visible = false
	add_child(_vagas_no)


## Os pontos ficam parados no mundo; quem ficou longe do jogador reaparece do outro lado, fora da vista.
func _vagalumes(eu: Vector3, delta: float) -> void:
	var quer: float = main._noite_luz if main.is_night and eu.y > -60.0 else 0.0
	if main.clima != null:
		quer *= 1.0 - clampf(main.clima.chuva + main.clima.fervura, 0.0, 1.0)
	_vagas_forca = move_toward(_vagas_forca, quer, delta * 0.5)
	_vagas_no.visible = _vagas_forca > 0.01
	if not _vagas_no.visible:
		return
	_vagas_mat.set_shader_parameter("forca", _vagas_forca * 1.5)
	_vagas_no.custom_aabb = AABB(eu - Vector3.ONE * VAGA_RAIO * 1.3, Vector3.ONE * VAGA_RAIO * 2.6)
	for k in 10:
		_vaga_i = (_vaga_i + 1) % _vagas.instance_count
		var p := _vagas_pos[_vaga_i]
		if p != Vector3.INF and Util.flat_dist(p, eu) < VAGA_RAIO:
			continue
		var a := randf() * TAU
		var primeira := p == Vector3.INF
		p = eu + Vector3(cos(a), 0, sin(a)) * VAGA_RAIO * (sqrt(randf()) if primeira else randf_range(0.85, 0.99))
		var cor := Color(0, 0, 0)
		if main.plateau_at(p) != null or main.em_lago(p):
			cor = CORES_LUZ.get(main.estradas.bioma(p), Color(0, 0, 0))
		p.y = main.altura(p) + randf_range(0.7, 2.2)
		_vagas_pos[_vaga_i] = p
		_vagas.set_instance_transform(_vaga_i, Transform3D(Basis.IDENTITY, p))
		_vagas.set_instance_color(_vaga_i, cor)
