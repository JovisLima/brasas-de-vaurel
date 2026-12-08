## Estradas em 3D nas trilhas: uma faixa de malha que segue cada trilha (relevo._trilhas) e
## acompanha o relevo ponto a ponto, um pouco acima do chão, com o meio abaulado e um meio-fio de
## pedra (ou um barranco baixo de terra) dos dois lados. O desenho é de estrada.gdshader: calçamento
## de pedras nos biomas de pedra e terra batida com sulcos de roda nos outros, na cor de cada bioma.
## Só cenário: a colisão continua sendo a do relevo. Tudo sai do relevo (o mesmo no coop).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")

## Largura da pista (metros), sem o meio-fio.
const LARGURA := 4.2
## Passo ao longo da estrada (metros) e quanto a pista fica acima do chão.
const PASSO := 1.0
const ELEVA := 0.07
## Tamanho dos pedaços de malha (para o motor não desenhar o que está fora da tela).
const PEDACO := 48.0
const LONGE := 320.0

## Por bioma: [cor da pedra/terra, quanto é calçamento (0 = terra batida, 1 = pedras),
## tábuas (passarela de madeira do Charco), rachaduras (crosta de sal / gelo)].
const BIOMAS := {
	"vila": [Color(0.62, 0.58, 0.52), 1.0, 0.0, 0.0],
	"campina": [Color(0.63, 0.59, 0.52), 1.0, 0.0, 0.0],
	"pedreira": [Color(0.56, 0.55, 0.53), 1.0, 0.0, 0.0],
	"canion": [Color(0.74, 0.54, 0.4), 0.85, 0.0, 0.0],
	"cinzas": [Color(0.34, 0.32, 0.32), 1.0, 0.0, 0.0],
	"gelo": [Color(0.74, 0.8, 0.86), 0.75, 0.0, 0.6],
	"salinas": [Color(0.86, 0.82, 0.74), 0.0, 0.0, 1.0],
	"bosque": [Color(0.44, 0.37, 0.28), 0.0, 0.0, 0.0],
	"charco": [Color(0.46, 0.34, 0.22), 0.0, 1.0, 0.0],
}

var main
## Quantos metros de estrada e triângulos foram montados (para os testes).
var metros := 0.0
var triangulos := 0
static var _material: ShaderMaterial


static func material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://scripts/estrada.gdshader")
		_material.set_shader_parameter("ruido", _ruido())
		_material.set_shader_parameter("largura", LARGURA)
	return _material


static func _ruido() -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	var n := FastNoiseLite.new()
	n.frequency = 0.02
	t.noise = n
	return t


## O bioma de um ponto (a região mais perto, com a divisa torcida do chão).
func bioma(p: Vector3) -> String:
	var ds: Array = main.relevo.dists_biomas(p)
	if ds.is_empty():
		return "campina"
	var melhor := 0
	for i in ds.size():
		if ds[i] < ds[melhor]:
			melhor = i
	return main.plateaus[melhor + 1]["bioma"]


func montar(m, pai: Node3D) -> void:
	main = m
	var raiz := Node3D.new()
	raiz.name = "Estradas"
	pai.add_child(raiz)
	var i := 0
	for t in main.relevo._trilhas:
		_estrada(raiz, t, i)
		i += 1


## Uma trilha inteira: os pontos do meio, o bioma de cada um (suavizado para a troca de
## calçamento ser gradual) e a malha, cortada onde a trilha entra no mar (vau).
func _estrada(raiz: Node3D, t: Dictionary, indice: int) -> void:
	var de: Vector3 = t["de"]
	var ate: Vector3 = t["ate"]
	var frente := ate - de
	frente.y = 0.0
	var comp := frente.length()
	if comp < 4.0:
		return
	frente /= comp
	var inicio := 0.0
	if t["vila"]:
		# as estradas da vila já são calçadas até o fim das pontes (vila_arte)
		inicio = maxf(0.0, VilaArteScript.ESTRADA_FIM - 1.5 - Vector2(de.x, de.z).length())
	var n := int((comp - inicio) / PASSO)
	var cores: Array = []
	var tipos: Array = []  # [pedras, tábuas, rachaduras]
	for k in n + 1:
		var p := de + frente * (inicio + k * PASSO)
		var b: Array = BIOMAS.get(bioma(p), BIOMAS["campina"])
		cores.append(b[0])
		tipos.append(Vector3(b[1], b[2], b[3]))
	# média móvel de ±10 m: a troca de bioma vira uma passagem, não um corte
	var cs: Array = []
	var ps: Array = []
	for k in cores.size():
		var c := Color(0, 0, 0)
		var s := Vector3.ZERO
		var q := 0
		for j in range(maxi(0, k - 10), mini(cores.size(), k + 11)):
			c += cores[j]
			s += tipos[j]
			q += 1
		cs.append(c / float(q))
		ps.append(s / float(q))
	var lado := Vector3(-frente.z, 0, frente.x)
	var trecho: Array = []
	for k in n + 1:
		var andado := inicio + k * PASSO
		var p := de + frente * andado
		var seco: bool = main.altura(p) > RelevoScript.MAR_NIVEL + 0.35 and not main.em_lago(p, 0.5)
		if seco:
			# as pontas afinam e afundam (a estrada some no chão em vez de acabar num corte)
			var ponta := minf(minf(k, n - k) * PASSO / 4.0, 1.0)
			if t["vila"]:
				ponta = minf(n - k, 4.0) / 4.0
			trecho.append([p, andado, cs[k], ps[k], ponta])
		if (not seco or k == n or trecho.size() * PASSO >= PEDACO) and trecho.size() >= 2:
			_malha(raiz, trecho, lado, indice)
			# o próximo pedaço começa onde este acabou (sem fresta)
			trecho = [trecho[-1]] if seco else []
		elif not seco:
			trecho.clear()


## Corte da estrada: [distância do meio (metros, + = lado), altura acima do chão].
## O meio-fio e o barranco têm altura misturada pelo calçamento (pedra alta, terra baixa).
func _perfil(pedras: float) -> Array:
	var m := LARGURA * 0.5
	var guia := lerpf(0.05, 0.17, pedras)
	var r: Array = [[-m - 0.7, -0.12], [-m - 0.22, guia], [-m - 0.02, guia], [-m + 0.06, ELEVA - 0.01]]
	var passos := 8
	for i in range(1, passos):
		var x := -m + 0.06 + (2.0 * (m - 0.06)) * float(i) / float(passos)
		var u := x / m
		r.append([x, ELEVA + 0.05 * (1.0 - u * u)])
	r += [[m - 0.06, ELEVA - 0.01], [m + 0.02, guia], [m + 0.22, guia], [m + 0.7, -0.12]]
	return r


func _malha(raiz: Node3D, trecho: Array, lado: Vector3, indice: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var colunas := 0
	var folga := 0.004 * float(indice % 4)  # estradas que se cruzam não piscam uma na outra
	for ponto in trecho:
		var p: Vector3 = ponto[0]
		var tipo: Vector3 = ponto[3]
		var pedras := tipo.x
		var ponta: float = ponto[4]
		var perfil := _perfil(pedras)
		colunas = perfil.size()
		for c in perfil:
			var x: float = c[0] * lerpf(0.55, 1.0, ponta)
			var q := p + lado * x
			var y: float = main.altura(q) + (float(c[1]) + folga) * ponta - 0.08 * (1.0 - ponta)
			st.set_color(ponto[2])
			st.set_custom(0, Color(pedras, ponta, tipo.y, tipo.z))
			st.set_uv(Vector2(c[0], ponto[1]))
			st.add_vertex(Vector3(q.x, y, q.z))
	for k in trecho.size() - 1:
		for c in colunas - 1:
			var a := k * colunas + c
			var b := a + colunas
			# ordem dos vértices com a face para cima (a normal gerada aponta para o céu)
			st.add_index(a)
			st.add_index(b)
			st.add_index(a + 1)
			st.add_index(a + 1)
			st.add_index(b)
			st.add_index(b + 1)
	st.generate_normals()
	st.generate_tangents()
	var malha := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	mi.material_override = material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = LONGE
	raiz.add_child(mi)
	metros += (trecho.size() - 1) * PASSO
	triangulos += (trecho.size() - 1) * (colunas - 1) * 2
