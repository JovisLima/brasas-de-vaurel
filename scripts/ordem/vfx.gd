## Desenhos e sons da Ordem do Pavio Apagado. Só visual: roda em cada máquina (ordem.gd chama aqui e, pela rede, nos
## convidados). Tudo sai das peças de sempre (vfx_malhas, vfx_cortes); as cores são de cinza e lua, sem brasa.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")

const PAL := {"nucleo": Color(0.93, 0.95, 1.0), "energia": Color(0.6, 0.65, 0.8), "borda": Color(0.1, 0.1, 0.15), "fumaca": Color(0.34, 0.33, 0.36),
	"acento": Color(0.8, 0.83, 0.96), "aviso": Color(0.74, 0.78, 0.95), "queimado": Color(0.04, 0.04, 0.06), "materia": "sombra"}
## O Portador guarda a última brasa da cinza: a única coisa quente da Ordem.
const BRASA := {"nucleo": Color(1.0, 0.86, 0.62), "energia": Color(0.95, 0.45, 0.16), "borda": Color(0.2, 0.12, 0.1), "fumaca": Color(0.42, 0.4, 0.4),
	"acento": Color(1.0, 0.66, 0.3), "queimado": Color(0.05, 0.04, 0.04), "materia": "sombra"}
## O círculo do Abafador fica de pé a luta inteira: apagado, para não passar por magia de alguém do grupo.
const SURDO := {"nucleo": Color(0.42, 0.45, 0.6), "energia": Color(0.22, 0.24, 0.36), "borda": Color(0.05, 0.05, 0.09), "fumaca": Color(0.2, 0.2, 0.25), "materia": "sombra"}
const CIMA := Vector3.UP


## O círculo onde nada soa, que anda com o Abafador. Fica até quem chamou o apagar.
static func silencio(raiz: Node, pos: Vector3, raio: float) -> Node3D:
	return K.circulo(raiz, pos, raio, "lua", SURDO, {"partes": 12, "traco": 0.05, "abre": 0.7, "segura": 36000.0, "some": 0.6, "gira": 0.02, "enche": 0.3, "brilho": 0.6})


static func silencio_some(no: Node3D) -> void:
	if is_instance_valid(no) and no.is_inside_tree():
		K.prolonga(no, 0.7)


## Os punhos forrados batem no chão: um aro que corre para dentro, e o som vai com ele.
static func abafa(raiz: Node, pos: Vector3, raio: float) -> void:
	if not Inimigos.vale(raiz, pos, raio):
		return
	M.aneis(raiz, [{"pos": pos + CIMA * 0.5, "de": raio * 0.96, "ate": 0.6, "vida": 0.55}], PAL, {"cinta": 1.0, "corpo": 0.7})
	M.poeira(raiz, pos, 2.2, PAL, {"qtd": C.n(10), "alfa": 0.5, "calor": 0.1})


## A cinza sai do turíbulo e entra em cada irmão: `quem` são os pontos onde eles estão.
static func bencao(raiz: Node, pos: Vector3, raio: float, quem: Array) -> void:
	Fx.play_em("mg_sal", pos, -9.0, 0.06, 0.7)
	if not Inimigos.vale(raiz, pos, raio):
		return
	M.aneis(raiz, [{"pos": pos + CIMA * 0.7, "de": 0.5, "ate": raio, "vida": 0.6}], BRASA, {"cinta": 0.9, "corpo": 0.55})
	M.poeira(raiz, pos, raio * 0.5, BRASA, {"qtd": C.n(12), "alfa": 0.45, "calor": 0.35})
	for q: Vector3 in quem:
		M.faiscas(raiz, q + CIMA * 0.6, 0.8, BRASA, {"qtd": C.n(10), "alto": 1.2, "gravidade": -1.0, "vida": 0.8, "vel": 2.0})


## A tranca do portão cede: lascas de madeira e ferro.
static func tranca(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("bate_porta", pos, 2.0, 0.05, 0.8)
	Fx.play_em("metal", pos, 0.0, 0.05, 0.6)
	if Inimigos.vale(raiz, pos, 3.0):
		var pal := M._com(Inimigos.ACO, {"materia": "madeira"})
		M.estilhacos(raiz, pos + CIMA * 1.1, 1.3, pal, {"qtd": C.n(14)})
		M.faiscas(raiz, pos + CIMA * 1.1, 1.2, BRASA, {"qtd": C.n(16)})


## Um dente do pé de cabra na tranca, enquanto ele trabalha.
static func alavanca(raiz: Node, pos: Vector3) -> void:
	Fx.play_em("metal", pos, -7.0, 0.12, 0.75)
	if Inimigos.vale(raiz, pos, 1.0):
		M.faiscas(raiz, pos, 0.5, BRASA, {"qtd": C.n(6), "vel": 3.0, "vida": 0.35})


# ---------------------------------------------------------------- a Irmã Calada

## Ela se desfaz em cinza num lugar e se junta noutro. Sem som.
static func passo(raiz: Node, de: Vector3, ate: Vector3) -> void:
	for p: Vector3 in [de, ate]:
		if Inimigos.vale(raiz, p, 2.0):
			M.poeira(raiz, p, 1.3, PAL, {"qtd": C.n(16), "alfa": 0.7, "sobe": 1.7, "dura": 1.0, "calor": 0.1, "cor": Color(0.3, 0.3, 0.35)})
			K.redemoinho(raiz, Inimigos._piso(raiz, p), 1.5, PAL, {"abre": 0.12, "segura": 0.25, "some": 0.35})


static func aviso_varrida(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, meio: float, tempo: float) -> void:
	M.aviso(raiz, PackedFloat32Array([2.0, pos.x, pos.z, atan2(rumo.z, rumo.x), raio, meio, 0.0]), tempo, PAL, {"beirada": 1.0})


static func varrida(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, meio: float) -> void:
	if not Inimigos.vale(raiz, pos, raio):
		return
	var onde := Transform3D(K.virado(rumo), pos + CIMA * 1.0)
	K.arco(raiz, onde, raio, meio, -meio, PAL, {"tempo": 0.1, "segura": 0.06, "some": 0.36, "dupla": true})
	M.poeira(raiz, pos + rumo * raio * 0.5, raio * 0.6, PAL, {"qtd": C.n(8), "alfa": 0.4, "calor": 0.05})


## Onde o silêncio vai cair, debaixo de cada jogador.
static func marca(raiz: Node, pos: Vector3, raio: float, tempo: float) -> void:
	M.aviso(raiz, PackedFloat32Array([0.0, pos.x, pos.z, 0.0, raio, 0.0, 0.0]), tempo, PAL, {"desenho": 9})


static func calou(raiz: Node, pos: Vector3, raio: float) -> void:
	if Inimigos.vale(raiz, pos, raio):
		M.petalas(raiz, pos, raio * 0.8, 2.4, PAL)
		M.poeira(raiz, pos, raio * 0.7, PAL, {"qtd": C.n(9), "alfa": 0.55, "sobe": 1.2, "calor": 0.05})


## Um eco de cinza dela: aparece ao lado do jogador, varre em `tempo` s e se desfaz.
static func eco(raiz: Node, pos: Vector3, rumo: Vector3, raio: float, meio: float, tempo: float) -> void:
	aviso_varrida(raiz, pos, rumo, raio, meio, tempo)
	if not C.ok(raiz) or DisplayServer.get_name() == "headless":
		return
	var no := Node3D.new()
	no.name = "EcoDeCinza"
	raiz.add_child(no)
	no.global_position = pos
	no.rotation.y = Util.yaw_for(rumo)
	var modelo: Node3D = InimigoTripo.criar(no, "irma_calada", 0.94, tempo)
	transparente(modelo, 0.55)
	modelo.acao("atacar")
	M.poeira(raiz, pos, 1.0, PAL, {"qtd": C.n(10), "alfa": 0.6, "sobe": 1.4, "calor": 0.05})
	C.depois(no, tempo, func() -> void: varrida(raiz, pos, rumo, raio, meio))
	C.depois(no, tempo + 0.35, func() -> void:
		M.poeira(raiz, pos, 1.1, PAL, {"qtd": C.n(12), "alfa": 0.6, "sobe": 1.6, "calor": 0.05})
		no.queue_free())


## Todas as malhas debaixo de `no` ficam `quanto` transparentes (0 = inteiras). Transparente não faz sombra.
static func transparente(no: Node, quanto: float) -> void:
	for g: GeometryInstance3D in no.find_children("*", "GeometryInstance3D", true, false):
		g.transparency = quanto
		if g is MeshInstance3D:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if quanto <= 0.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
