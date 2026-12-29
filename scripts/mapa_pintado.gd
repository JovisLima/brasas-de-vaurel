## O desenho por baixo dos ícones do minimapa (minimapa.gd): o chão pintado (mapa_chao.gdshader), o que é riscado por cima dele
## (trilhas, lagos, a vila com as casas, as árvores e pedras de cada terra) e as nuvens do que ninguém viu (mapa_nevoa.gdshader).
## Nada aqui é refeito a cada quadro: o mapa anda e aproxima movendo o nó, e os riscos só são desenhados de novo quando a
## vista troca, para o traço ter sempre a mesma grossura na tela.
extends Node2D

const RelevoScript = preload("res://scripts/relevo.gd")
const Tema = preload("res://scripts/tema.gd")
## Metros do centro até a beira do desenho: sobra além do mapa, para a vista de perto na beira não mostrar vazio.
const ABERTO := 800.0
## A cor de cada terra no mapa: mais viva que a do chão, e as claras longe da cor das nuvens.
const CORES := {
	"bosque": Color(0.23, 0.42, 0.22), "pedreira": Color(0.58, 0.53, 0.46), "salinas": Color(0.92, 0.85, 0.66), "campina": Color(0.53, 0.6, 0.29),
	"canion": Color(0.76, 0.48, 0.32), "cinzas": Color(0.33, 0.27, 0.29), "gelo": Color(0.76, 0.88, 0.95), "charco": Color(0.35, 0.43, 0.27),
}
const TINTA := Color(0.17, 0.11, 0.08)
const TERRA_BATIDA := Color(0.9, 0.77, 0.54)
const LAGO := Color(0.34, 0.6, 0.7)
## Folha de desenhos (tools/desenhos_do_mapa.py): uma linha por terra, na ordem de LINHAS, quatro desenhos em cada; a última
## linha começa pelo vulcão.
const LINHAS := ["bosque", "campina", "pedreira", "salinas", "canion", "cinzas", "gelo", "charco"]
const DESENHO_LADO := 96.0
## Quantos dos lugares sorteados de cada terra ganham desenho.
const CHEIO := {"bosque": 0.95, "campina": 0.42, "pedreira": 0.6, "salinas": 0.4, "canion": 0.55, "cinzas": 0.6, "gelo": 0.65, "charco": 0.7}
## Metros entre um lugar e outro.
const VAO := 17.0
## Lado dos desenhos na tela (pontos) na vila, de perto e no mapa inteiro, e um em quantos aparece em cada vista.
const LADOS := [30.0, 25.0, 25.0]
const UM_EM := [1, 1, 7]

var main
var _chao: TextureRect
var _riscos: Node2D
var _nevoa: TextureRect
var _visto_tex: ImageTexture
## Pontos da tela por metro com que os riscos foram feitos, e a vista (0 vila, 1 perto, 2 inteiro).
var _ref := 1.0
var _vista := 1
## [Vector2 lugar, int linha, int coluna, float tamanho, int ordem]
var _desenhos: Array = []
var _folha: Texture2D
var _casas := false


func _init(m) -> void:
	main = m
	_chao = _quadro("res://scripts/mapa_chao.gdshader")
	_riscos = Node2D.new()
	_riscos.draw.connect(_riscar)
	add_child(_riscos)
	_nevoa = _quadro("res://scripts/mapa_nevoa.gdshader")
	_folha = load("res://scripts/minimapa.gd").reduzivel(Tema.tex("mapa/desenhos"))
	_riscos.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_grades()
	_semear()


func _quadro(shader: String) -> TextureRect:
	var q := TextureRect.new()
	q.texture = _branco()
	q.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	q.stretch_mode = TextureRect.STRETCH_SCALE
	q.position = -Vector2(ABERTO, ABERTO)
	q.size = Vector2(ABERTO, ABERTO) * 2.0
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = load(shader)
	mt.set_shader_parameter("alcance", ABERTO)
	q.material = mt
	add_child(q)
	return q


static func _branco() -> ImageTexture:
	var img := Image.create_empty(4, 4, false, Image.FORMAT_L8)
	img.fill(Color.WHITE)
	return ImageTexture.create_from_image(img)


## As grades do relevo viram textura inteiras, sem passar célula por célula.
func _grades() -> void:
	var rv = main.relevo
	if rv == null or not rv.pronto:
		return
	var mt := _chao.material as ShaderMaterial
	var lado: int = rv.lado
	mt.set_shader_parameter("passo", float(rv.PASSO))
	mt.set_shader_parameter("meio", float(rv.n))
	mt.set_shader_parameter("lado", float(lado))
	for g in [["altura", rv.alturas], ["costa", rv.cache_costa], ["praia", rv.cache_praia]]:
		if (g[1] as PackedFloat32Array).size() == lado * lado:
			mt.set_shader_parameter(g[0], _textura(g[1], lado, lado, Image.FORMAT_RF, Image.FORMAT_RH))
	# o shader conta com oito regiões, quatro em cada ponto da textura
	if int(rv.cache_passo) != 8 or rv.cache_dists.size() != lado * lado * 8:
		push_error("mapa pintado: esperava 8 regiões no relevo, vieram %d" % int(rv.cache_passo))
		return
	mt.set_shader_parameter("regioes", _textura(rv.cache_dists, lado * 2, lado, Image.FORMAT_RGBAF, Image.FORMAT_RGBAH))
	var cores := PackedVector3Array()
	for i in range(1, main.plateaus.size()):
		var c: Color = CORES.get(String(main.plateaus[i]["bioma"]), Color(0.5, 0.5, 0.4))
		cores.append(Vector3(c.r, c.g, c.b))
	mt.set_shader_parameter("cores", cores)


static func _textura(dados: PackedFloat32Array, larg: int, alt: int, de: Image.Format, para: Image.Format) -> ImageTexture:
	var img := Image.create_from_data(larg, alt, false, de, dados.to_byte_array())
	img.convert(para)
	return ImageTexture.create_from_image(img)


## O que o grupo já viu (minimapa.explorado): um byte por célula.
func mostrar_visto(explorado: PackedByteArray, lado: int, alcance: float) -> void:
	var img := Image.create_from_data(lado, lado, false, Image.FORMAT_R8, explorado)
	# com 1/255 num byte, o filtro da placa arredonda para 0 ou 1 e a beira da nuvem sai em degraus
	img.convert(Image.FORMAT_RH)
	if _visto_tex == null:
		_visto_tex = ImageTexture.create_from_image(img)
		var mt := _nevoa.material as ShaderMaterial
		mt.set_shader_parameter("visto", _visto_tex)
		mt.set_shader_parameter("celulas", float(lado))
		mt.set_shader_parameter("alcance_visto", alcance)
		mt.set_shader_parameter("raio_mapa", float(main.MAPA_RAIO))
	else:
		_visto_tex.update(img)


func engolir(raio: float) -> void:
	(_nevoa.material as ShaderMaterial).set_shader_parameter("raio_nevoa", raio)


## Põe o ponto `centro` do mundo em `meio` (no espaço do minimapa), com `escala` pontos por metro.
func acompanhar(centro: Vector2, meio: Vector2, escala: float) -> void:
	position = meio - centro * escala
	scale = Vector2.ONE * escala
	for q in [_chao, _nevoa]:
		(q.material as ShaderMaterial).set_shader_parameter("janela", Vector3(centro.x, centro.y, meio.x / escala * 1.02))


## A vista que vale agora e quantos pontos da tela ela dá por metro: mudou, risca de novo.
func ajustar(vista: int, por_metro: float) -> void:
	var tem_casas: bool = main.vila_arte != null and not main.vila_arte.casas.is_empty()
	if vista == _vista and is_equal_approx(por_metro, _ref) and tem_casas == _casas:
		return
	_vista = vista
	_ref = por_metro
	_casas = tem_casas
	_riscos.scale = Vector2.ONE / _ref
	_riscos.queue_redraw()


# ---------------------------------------------------------------- riscos

func _riscar() -> void:
	_riscar_lagos()
	_riscar_trilhas()
	if _vista < 2:
		_riscar_vila()
	_riscar_desenhos()
	_riscar_muralha()


func _p(w: Vector3) -> Vector2:
	return Vector2(w.x, w.z) * _ref


func _riscar_lagos() -> void:
	for l in main.lagos:
		var r := maxf(float(l[1]) * _ref, 4.5)
		var pts := PackedVector2Array()
		for k in 29:
			var a := TAU * k / 28.0
			pts.append(_p(l[0]) + Vector2(cos(a), sin(a)) * r * (1.0 + 0.07 * sin(a * 3.0 + l[0].x) + 0.05 * sin(a * 5.0 + l[0].z)))
		_riscos.draw_colored_polygon(pts.slice(0, 28), LAGO)
		_riscos.draw_polyline(pts, TINTA, clampf(r * 0.16, 1.0, 2.2), true)
		if r > 8.0:
			_riscos.draw_arc(_p(l[0]) + Vector2(0, r * 0.1), r * 0.55, PI * 1.15, PI * 1.7, 12, Color(0.8, 0.93, 0.95, 0.8), 1.6, true)


func _riscar_trilhas() -> void:
	var larg: float = [clampf(3.4 * _ref, 5.0, 14.0), 4.6, 2.7][_vista]
	for beira in [true, false]:
		for t in main.relevo._trilhas:
			var fina: bool = t.get("ramal", false)
			var l := larg * (0.62 if fina else 1.0)
			for pedaco in _em_terra(t["pts"]):
				var pts: PackedVector2Array = pedaco
				if beira:
					_riscos.draw_polyline(pts, Color(TINTA, 0.62), l + 2.2, true)
				elif fina:
					_tracejar(pts, TERRA_BATIDA, l)
				else:
					_riscos.draw_polyline(pts, TERRA_BATIDA, l, true)


## Os pontos da trilha (na tela), separados onde ela entra no mar: dali em diante quem leva é a barca.
func _em_terra(pts: PackedVector2Array) -> Array:
	var r: Array = []
	var agora := PackedVector2Array()
	var costa: PackedFloat32Array = main.relevo.cache_costa
	var n: int = main.relevo.n
	var lado: int = main.relevo.lado
	for i in pts.size():
		var cel := clampi(roundi(pts[i].y / 2.0) + n, 0, lado - 1) * lado + clampi(roundi(pts[i].x / 2.0) + n, 0, lado - 1)
		if cel < costa.size() and costa[cel] > 1.0:
			if agora.size() > 1:
				r.append(agora)
			agora = PackedVector2Array()
		else:
			agora.append(pts[i] * _ref)
	if agora.size() > 1:
		r.append(agora)
	return r


func _tracejar(pts: PackedVector2Array, cor: Color, larg: float) -> void:
	var passo := larg * 2.6
	var agora := PackedVector2Array([pts[0]])
	var falta := passo
	var cheio := true
	for i in range(1, pts.size()):
		var de := pts[i - 1]
		var resta := de.distance_to(pts[i])
		while resta >= falta and falta > 0.0:
			de = de.move_toward(pts[i], falta)
			resta -= falta
			agora.append(de)
			if cheio and agora.size() > 1:
				_riscos.draw_polyline(agora, cor, larg, true)
			agora = PackedVector2Array([de])
			cheio = not cheio
			falta = passo if cheio else passo * 0.55
		falta -= resta
		agora.append(pts[i])
	if cheio and agora.size() > 1:
		_riscos.draw_polyline(agora, cor, larg, true)


## A praça, as ruas até os portões e as casas vistas de cima.
func _riscar_vila() -> void:
	var pedra := Color(0.75, 0.67, 0.54)
	var raio := float(main.MURO_RAIO)
	_riscos.draw_circle(Vector2.ZERO, raio * _ref, Color(0.56, 0.58, 0.38), true, -1.0, true)
	for passada in 2:
		for r in main.relevo.rampas:
			var d := Vector2(r["dir"].x, r["dir"].z)
			_riscos.draw_line(d * 4.0 * _ref, d * raio * _ref, TINTA.lerp(pedra, 0.35) if passada == 0 else pedra, (5.0 if passada == 0 else 4.2) * _ref, true)
		_riscos.draw_circle(Vector2.ZERO, (9.4 if passada == 0 else 9.0) * _ref, TINTA.lerp(pedra, 0.35) if passada == 0 else pedra, true, -1.0, true)
	if _vista == 0:
		# as lajes da praça, em volta do Sino
		for k in [4.2, 6.6]:
			_riscos.draw_arc(Vector2.ZERO, k * _ref, 0.0, TAU, 48, Color(TINTA, 0.22), 1.4, true)
	if not _casas:
		return
	for c in main.vila_arte.casas:
		var banca: bool = c["tipo"] == "banca"
		var m: Dictionary = {"largura": 3.0, "fundo": 1.9} if banca else main.vila_arte.TIPOS[c["tipo"]]
		_telhado(_p(c["pos"]), -float(c["giro"]), Vector2(m["largura"], m["fundo"]) * _ref * 1.08, Color(0.82, 0.72, 0.5) if banca else Color(0.75, 0.38, 0.24))


## Um telhado de duas águas: a de cá clara, a de lá escura.
func _telhado(q: Vector2, giro: float, tam: Vector2, cor: Color) -> void:
	var u := Vector2.RIGHT.rotated(giro) * tam.x / 2.0
	var v := Vector2.DOWN.rotated(giro) * tam.y / 2.0
	var caixa := PackedVector2Array([q - u - v, q + u - v, q + u + v, q - u + v])
	var sombra := PackedVector2Array()
	for p in caixa:
		sombra.append(p + Vector2(0.09, 0.13) * tam.y)
	_riscos.draw_colored_polygon(sombra, Color(TINTA, 0.35))
	# a luz do mapa vem de cima e da esquerda
	var luz := v.normalized().dot(Vector2(0.6, 0.8))
	_riscos.draw_colored_polygon(PackedVector2Array([q - u - v, q + u - v, q + u, q - u]), cor.lightened(0.16) if luz > 0.0 else cor.darkened(0.24))
	_riscos.draw_colored_polygon(PackedVector2Array([q - u, q + u, q + u + v, q - u + v]), cor.darkened(0.24) if luz > 0.0 else cor.lightened(0.16))
	caixa.append(caixa[0])
	_riscos.draw_polyline(caixa, TINTA, clampf(tam.y * 0.09, 1.0, 2.2), true)
	if tam.y > 5.0:
		_riscos.draw_line(q - u, q + u, Color(TINTA, 0.7), 1.2, true)


func _riscar_muralha() -> void:
	var r := float(main.MURO_RAIO) * _ref
	var g: float = [clampf(1.9 * _ref, 5.0, 11.0), 4.6, 2.4][_vista]
	_riscos.draw_arc(Vector2.ZERO, r, 0.0, TAU, 128, TINTA, g + 2.6, true)
	_riscos.draw_arc(Vector2.ZERO, r, 0.0, TAU, 128, Color(0.72, 0.66, 0.58), g, true)
	if _vista == 0:
		# as ameias
		for k in 64:
			var a := TAU * k / 64.0
			var d := Vector2(cos(a), sin(a))
			_riscos.draw_line(d * (r - g * 0.42), d * (r + g * 0.42), Color(TINTA, 0.5), 1.4, true)


# ---------------------------------------------------------------- desenhos

## Sorteia os lugares das árvores e pedras de cada terra (pela semente do mapa), longe das trilhas, da água e da vila.
func _semear() -> void:
	var rv = main.relevo
	if rv == null or not rv.pronto or rv.cache_costa.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 4177
	var n: int = rv.n
	var lado: int = rv.lado
	var ate := int(float(main.MAPA_RAIO) / VAO)
	var biomas: Array = []
	for i in range(1, main.plateaus.size()):
		biomas.append(String(main.plateaus[i]["bioma"]))
	for iz in range(-ate, ate + 1):
		for ix in range(-ate, ate + 1):
			var q := (Vector2(ix, iz) + Vector2(rng.randf_range(-0.38, 0.38), rng.randf_range(-0.38, 0.38))) * VAO
			var sorte := rng.randf()
			var qual := rng.randi() % 10
			var tam := rng.randf_range(0.82, 1.2)
			var d := q.length()
			if d < 46.0 or d > float(main.MAPA_RAIO) - 8.0:
				continue
			var cel := (roundi(q.y / rv.PASSO) + n) * lado + roundi(q.x / rv.PASSO) + n
			if rv.cache_mar[cel] > 0.05 or rv.cache_costa[cel] > 0.0 or rv.cache_praia[cel] > 0.2:
				continue
			var perto := 0
			for k in biomas.size():
				if rv.cache_dists[cel * biomas.size() + k] < rv.cache_dists[cel * biomas.size() + perto]:
					perto = k
			var b: String = biomas[perto]
			var w := Vector3(q.x, 0, q.y)
			if sorte > float(CHEIO.get(b, 0.0)) or main.dist_trilha(w) < 11.0 or main.em_lago(w, 7.0):
				continue
			if rv.vulcao != Vector3.ZERO and w.distance_to(rv.vulcao) < 55.0:
				continue
			# as árvores repetem mais que a pedra grande
			_desenhos.append([q, LINHAS.find(b), [0, 1, 1, 1, 2, 2, 2, 3, 3, 0][qual], tam, rng.randi() % 1000])
	if rv.vulcao != Vector3.ZERO:
		_desenhos.append([Vector2(rv.vulcao.x, rv.vulcao.z), LINHAS.size(), 0, 2.4, 0])
	# de cima para baixo, para o da frente cobrir o de trás
	_desenhos.sort_custom(func(a, b): return a[0].y < b[0].y)


func _riscar_desenhos() -> void:
	if _folha == null:
		return
	var um_em: int = UM_EM[_vista]
	for d in _desenhos:
		if int(d[4]) % um_em != 0 or int(d[1]) < 0:
			continue
		var l: float = LADOS[_vista] * float(d[3])
		_riscos.draw_texture_rect_region(_folha, Rect2(d[0] * _ref - Vector2(l * 0.5, l * 0.8), Vector2(l, l)),
			Rect2(Vector2(d[2], d[1]) * DESENHO_LADO, Vector2(DESENHO_LADO, DESENHO_LADO)))
