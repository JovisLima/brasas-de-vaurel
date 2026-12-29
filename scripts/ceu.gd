## Um céu para cada clima (o desenho é do ceu.gdshader). A tabela CLIMAS diz como é cada um, de dia e de noite; a troca
## leva TROCA segundos. O horizonte continua sendo a cor da névoa, que vem do main (_update_lighting).
## Só visual: cada computador pinta o seu, a partir do tempo do dia que o anfitrião sorteou.
## Fotos de todos: tests/fotos_ceu.tscn.
extends RefCounted

const TROCA := 6.0
const HORA_NEUTRA := Color(0.64, 0.7, 0.76)

## Cores em pares [dia, noite]: "topo" (alto do céu), "nuvem" (lado claro), "sombra" (bojo). Sem "topo", ele sai do
## horizonte. "hora" = quanto a cor da manhã e da tarde (e do bioma) tinge as nuvens.
## "forma" e "jeito": ver o shader. "vel": quanto o desenho anda por segundo.
const PADRAO := {
	"forma": Vector4(0.55, 1.0, 0.4, 0.17), "jeito": Vector2(0.0, 0.0), "vel": 0.004, "hora": 0.8,
	"veu_alto": 0.0, "veu_forca": 0.0, "cortina": 0.0, "bancos": 0.0, "brasa": 0.0,
	"astro": 1.0, "astro_tam": 1.0, "halo": 0.3, "atravessa": 0.0, "estrelas": 1.0, "aurora": 0.0,
	"cor_sol": Color(1.0, 0.9, 0.74), "cor_lua": Color(0.86, 0.9, 1.0),
}
const CLIMAS := {
	# tempo limpo: nuvens soltas, sol, lua e estrelas
	"": {"nuvem": [Color(0.92, 0.88, 0.84), Color(0.3, 0.33, 0.47)], "sombra": [Color(0.61, 0.63, 0.71), Color(0.17, 0.19, 0.31)]},
	# teto branco e baixo, riscado pelo vento, sol de leite; à noite, rasgos com aurora
	"nevasca": {"forma": Vector4(0.8, 3.6, 0.72, 0.42), "jeito": Vector2(0.5, 0.0), "vel": 0.05, "hora": 0.45,
		"topo": [Color(0.5, 0.59, 0.72), Color(0.1, 0.14, 0.25)], "nuvem": [Color(0.93, 0.95, 0.98), Color(0.38, 0.45, 0.58)],
		"sombra": [Color(0.5, 0.58, 0.7), Color(0.18, 0.23, 0.35)], "veu_alto": 0.4, "veu_forca": 0.8,
		"astro_tam": 1.3, "halo": 0.4, "atravessa": 0.35, "estrelas": 0.6, "aurora": 0.9, "cor_sol": Color(0.75, 0.8, 0.86)},
	# fumaça em gomos, com o fogo do chão acendendo o bojo dela; sol vermelho
	"chuva_cinzas": {"forma": Vector4(0.75, 1.2, 0.95, 0.3), "jeito": Vector2(0.6, 0.7), "vel": 0.012, "hora": 0.3,
		"topo": [Color(0.2, 0.17, 0.145), Color(0.09, 0.07, 0.08)], "nuvem": [Color(0.42, 0.38, 0.325), Color(0.29, 0.23, 0.225)],
		"sombra": [Color(0.15, 0.125, 0.1), Color(0.1, 0.075, 0.08)], "brasa": 0.34, "veu_alto": 0.05, "veu_forca": 0.5,
		"astro_tam": 1.5, "halo": 0.3, "atravessa": 0.55, "estrelas": 0.0, "cor_sol": Color(1.0, 0.28, 0.1), "cor_lua": Color(0.9, 0.36, 0.2)},
	# camadas cinza-azuladas e panos de chuva lá longe
	"chuva": {"forma": Vector4(0.6, 2.0, 0.92, 0.4), "jeito": Vector2(0.5, 0.0), "vel": 0.014, "hora": 0.5,
		"topo": [Color(0.36, 0.42, 0.5), Color(0.12, 0.15, 0.22)], "nuvem": [Color(0.68, 0.73, 0.78), Color(0.31, 0.36, 0.46)],
		"sombra": [Color(0.29, 0.34, 0.42), Color(0.12, 0.15, 0.22)], "cortina": 0.8,
		"astro": 0.0, "estrelas": 0.0},
	# bojos escuros e roxos, com relâmpagos por dentro e raios no horizonte
	"trovoada": {"forma": Vector4(0.8, 1.1, 0.97, 0.3), "jeito": Vector2(0.55, 0.8), "vel": 0.02, "hora": 0.3,
		"topo": [Color(0.15, 0.16, 0.25), Color(0.07, 0.075, 0.14)], "nuvem": [Color(0.46, 0.48, 0.59), Color(0.31, 0.32, 0.47)],
		"sombra": [Color(0.12, 0.12, 0.2), Color(0.07, 0.07, 0.14)], "cortina": 0.85,
		"astro": 0.0, "estrelas": 0.0},
	# quase sem desenho: bancos deitados e o sol (ou a lua) como um disco pálido com halo
	"neblina": {"forma": Vector4(0.45, 3.0, 0.6, 0.6), "jeito": Vector2(0.3, 0.0), "vel": 0.004, "hora": 0.8,
		"topo": [Color(0.68, 0.72, 0.77), Color(0.19, 0.22, 0.31)], "nuvem": [Color(0.88, 0.9, 0.92), Color(0.34, 0.38, 0.49)],
		"sombra": [Color(0.62, 0.67, 0.73), Color(0.2, 0.23, 0.32)], "bancos": 0.8, "veu_alto": 0.5, "veu_forca": 0.55,
		"astro_tam": 1.25, "halo": 0.5, "atravessa": 0.75, "estrelas": 0.0, "cor_sol": Color(0.55, 0.53, 0.48), "cor_lua": Color(0.5, 0.54, 0.64)},
	# faixas de poeira correndo com o vento e uma parede ocre no horizonte
	"vendaval": {"forma": Vector4(1.1, 5.0, 0.7, 0.3), "jeito": Vector2(0.9, 0.0), "vel": 0.12, "hora": 0.4,
		"topo": [Color(0.42, 0.38, 0.36), Color(0.17, 0.145, 0.16)], "nuvem": [Color(0.86, 0.68, 0.45), Color(0.44, 0.35, 0.3)],
		"sombra": [Color(0.38, 0.28, 0.19), Color(0.2, 0.155, 0.145)], "veu_alto": 0.3, "veu_forca": 0.85,
		"astro_tam": 1.1, "halo": 0.35, "atravessa": 0.6, "estrelas": 0.3, "cor_sol": Color(1.0, 0.78, 0.46), "cor_lua": Color(0.8, 0.66, 0.5)},
}
const NUMEROS := ["hora", "veu_alto", "veu_forca", "cortina", "bancos", "brasa", "astro", "astro_tam", "halo", "atravessa", "estrelas", "aurora"]

var mat: ShaderMaterial
var _de := ""
var _para := ""
var _passa := 1.0
var _anda_a := Vector2.ZERO
var _anda_b := Vector2.ZERO
var _anda := 0.0


func _init(material: ShaderMaterial) -> void:
	mat = material
	mat.shader = load("res://scripts/ceu.gdshader")
	_desenhos()


static func _tem(clima: String, chave: String):
	return CLIMAS[clima].get(chave, PADRAO.get(chave))


## Termina na hora a troca em curso e fica com o céu de `clima` (fotos e testes).
func pular(clima: String) -> void:
	_de = clima
	_para = clima
	_passa = 1.0
	_desenhos()


func _desenhos() -> void:
	for l in [["a", _de], ["b", _para]]:
		mat.set_shader_parameter("forma_" + l[0], _tem(l[1], "forma"))
		mat.set_shader_parameter("jeito_" + l[0], _tem(l[1], "jeito"))


## A cada quadro. `clima` = tempo.codigo(); `luz` = {"horizonte": cor da névoa, "hora": cor do céu nesta hora e bioma,
## "noite": 0 a 1, "aberto": falso na Fenda, "sol" e "lua": para onde ficam}.
func andar(delta: float, clima: String, luz: Dictionary) -> void:
	if not CLIMAS.has(clima):
		clima = ""
	# uma troca por vez: a próxima espera esta acabar
	if clima != _para and _passa >= 1.0:
		_de = _para
		_para = clima
		_passa = 0.0
		_anda_a = _anda_b
		_anda_b = Vector2(randf(), randf()) * 60.0  # nunca o mesmo desenho de nuvens
		_desenhos()
	_passa = minf(_passa + delta / TROCA, 1.0)
	var s := smoothstep(0.0, 1.0, _passa)
	_anda_a.x -= float(_tem(_de, "vel")) * delta
	_anda_b.x -= float(_tem(_para, "vel")) * delta
	_anda -= lerpf(_tem(_de, "vel"), _tem(_para, "vel"), s) * delta
	mat.set_shader_parameter("passa", s)
	mat.set_shader_parameter("anda", _anda)
	mat.set_shader_parameter("anda_a", _anda_a)
	mat.set_shader_parameter("anda_b", _anda_b)
	var v := {}
	for k in NUMEROS:
		v[k] = lerpf(_tem(_de, k), _tem(_para, k), s)
		if k != "hora":
			mat.set_shader_parameter(k, v[k])
	for k in ["cor_sol", "cor_lua"]:
		mat.set_shader_parameter(k, (_tem(_de, k) as Color).lerp(_tem(_para, k), s))
	var noite: float = luz["noite"]
	var hor: Color = luz["horizonte"]
	mat.set_shader_parameter("noite", noite)
	mat.set_shader_parameter("aberto", 1.0 if luz["aberto"] else 0.0)
	mat.set_shader_parameter("cor_horizonte", hor)
	mat.set_shader_parameter("dir_sol", luz["sol"])
	mat.set_shader_parameter("dir_lua", luz["lua"])
	# a manhã, a tarde e o bioma tingem o céu; de noite não há o que tingir
	var h: Color = luz["hora"]
	var tinta := Color.WHITE.lerp(Color(h.r / HORA_NEUTRA.r, h.g / HORA_NEUTRA.g, h.b / HORA_NEUTRA.b), float(v["hora"]) * (1.0 - noite))
	for par in [["topo", "cor_topo"], ["nuvem", "cor_nuvem"], ["sombra", "sombra_nuvem"]]:
		var c := _cor(_de, par[0], noite, hor, tinta).lerp(_cor(_para, par[0], noite, hor, tinta), s)
		mat.set_shader_parameter(par[1], c.clamp())


static func _cor(clima: String, chave: String, noite: float, hor: Color, tinta: Color) -> Color:
	var par = CLIMAS[clima].get(chave)
	if par == null:  # alto do céu limpo: o horizonte, mais fundo e azul
		return hor.darkened(0.28).lerp(Color(0.32, 0.46, 0.66), 0.35 * (1.0 - noite))
	return (par[0] as Color).lerp(par[1], noite) * tinta


## Relâmpago no céu: `forca` de 0 a 1.
func relampago(forca: float) -> void:
	mat.set_shader_parameter("raio", forca)


## Onde e com que desenho o próximo raio aparece.
func mirar_raio(para_onde: Vector2, semente: float) -> void:
	mat.set_shader_parameter("raio_dir", para_onde.normalized())
	mat.set_shader_parameter("raio_semente", semente)
