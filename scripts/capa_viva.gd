## Capa de tecido que se mexe ao vivo: vento, corrida, virada, parada, pulo, rolamento, golpes e montaria.
##
## O molde e a pose de descanso vêm do Blender (tools/blender/capa_tecido.py, modificador Cloth), em
## assets/modelos/capa/capa_molde.json. O movimento é calculado a cada quadro na placa de vídeo com o mesmo tipo de
## conta (scripts/capa_viva.glsl): por isso serve para qualquer animação, sem gravar nada por clipe. O processador
## só manda onde estão as costas e as cápsulas do corpo; a malha lê as posições de volta por textura.
##
## É só visual: cada jogador simula na própria tela, nada passa pela rede.
## Sem placa que calcule (testes sem tela, modo de compatibilidade), a capa fica na pose vestida no Blender, presa às costas.
extends MeshInstance3D

const Equipamento = preload("res://scripts/equipamento.gd")
const Costas = preload("res://scripts/costas.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Vista = preload("res://scripts/vista.gd")
const PASTA := "res://assets/modelos/capa/"
const COLUNAS := 29  # as mesmas de capa_viva.glsl
const LINHAS := 31
const CAPSULAS := 19
## A gola antiga era para um pescoço mais grosso: quanto encolhe em volta dele e o ponto que fica no lugar (m). O pano é
## vestido com as mesmas medidas: mudou aqui, muda GOLA em tools/blender/capa_tecido.py e refaz o molde.
const GOLA := Vector3(0.83, 0.92, 0.95)
const GOLA_MEIO := Vector3(0, 0.10, 0.03)
const GOLA_SOBE := Vector3(0, 0.014, 0)  # as alças das armaduras passam por baixo dela
## Quem monta joga a capa por cima da garupa: por tantos segundos, este vento a mais (m/s, eixos do modelo: -Z é para trás).
const MONTAR_SOPRO := 0.3
const MONTAR_VENTO := Vector3(0, 9.0, -13.0)
const LARG := COLUNAS * 2 - 1  # malha desenhada
const ALT := LINHAS * 2 - 1
const GROSSURA := 0.002  # metade da grossura do pano (m)
## Folga (m) de cada linha até a pose das costas, a partir da gola: o alto da capa acompanha o corpo, o resto é livre.
const FOLGAS := [0.0, 0.018, 0.036, 0.06, 0.09, 0.14, 0.2, 0.28]
## Jeito do tecido (lã encorpada) e de como o corpo o carrega.
static var jeito := {
	"peso": 11.0,
	"arrasto": 0.3,  # vento de frente (1/m): correndo a 5 m/s a capa sobe uns 30 graus; a 7, uns 45
	"parado": 0.5,  # ar parado (1/s): o balanço acaba sozinho
	"junto": 1.2,  # quanto o corpo leva o pano com ele (1/s): sem isto, o arranque joga a capa por cima da cabeça
	"alisa": 0.05,  # quanto os vizinhos se puxam por subpasso
	"enviesado": 0.15,
	"dobra": 6.0,
	"atrito": 0.5,
	"inercia": 0.55,  # quanto do arranque e da freada o pano sente (o jogo arranca quase na hora)
	"inercia_giro": 0.5,
	"suave": 0.06,  # s: amacia a velocidade do corpo
	"turbulencia": 0.16,
	"vento": 1.5,
	"ritmo": 600.0,  # subpassos por segundo; na qualidade baixa, a metade
	"sobe": 2.2,  # m/s: o mais depressa que o pano sobe em relação à gola
	"assenta": 45.0,  # peso a mais por metro acima da gola (1/s²): o que subiu volta logo para as costas
	"teto": 0.25,  # seno de quanto a capa pode subir acima da linha dos ombros, para trás
}
## O manto do Guarda do Sino é mais pesado: a corrida dele balança muito o tronco e jogava o pano leve de um lado para o outro.
const JEITO_GUARDA := {"peso": 14.0, "arrasto": 0.1, "parado": 1.2, "junto": 3.0, "sobe": 1.0}
const VEL_MAX := 14.0
const ACEL_MAX := 45.0
const GIRO_MAX := 12.0
const GROSSO := 0.012  # distância do pano às cápsulas (m)
const COURO := 0.02  # a mais nas cápsulas do tronco com armadura (m)
const PULO := 2.0  # andou mais que isso num quadro (teleporte): recomeça vestida
const NO_APOIO := 10.0
const TAMANHO := 4 * 5 + 9 + CAPSULAS * 6  # vec4 do buffer Quadro
const LONGE := 45.0  # da câmera (m): dali em diante não se vê o pano mexer
## No fundo da tela (Vista.longe = 1) o pano faz a conta da qualidade Baixa, com metade dos subpassos, e um quadro sim, um não.
const RITMO_LONGE := 0.5
const FATIA := 0.06  # altura das fatias em que a arma por cima do pano é medida (m)
const EM_VOLTA := 0.025  # o pano fica preso até esta distância dela, para os lados (m)
const SOB_A_ARMA := 0.008  # e o pouco que ele passa por fora das costas (m)
const CEDE := 0.06  # quanto ele pode ser empurrado para as costas por ela (m)
const RELEVO := 32  # casas, por lado, da grade das costas em que se mede até onde a armadura vai para trás
const RELEVO_CASA := 0.03  # lado de cada casa (m)
const RELEVO_DE := Vector2(-0.48, -0.54)  # canto de baixo da grade, no espaço das costas (m)
const RELEVO_ABRE := Vector2(0.042, 0.05)  # até onde vale cada ponta: o pano só tem um ponto a cada 2 a 4 cm (m)
const RELEVO_SOBRA := 0.008  # e a mais para trás: o pano desenhado é alisado entre os pontos (m)

## Corpo em que o pano esbarra: osso e deslocamento de cada ponta (m, eixos do modelo), os dois raios, a meia largura
## (zero = cápsula; senão uma placa de cantos redondos, como as costas e a palma da mão) e se a armadura engrossa. O
## tronco fica por último: é quem manda; os ombros vêm primeiro e valem até para o pano preso embaixo de uma arma, porque a
## omoplata sai do lugar quando o braço sobe. O do jogador é para um boneco de 1,85 m, medido nas malhas do corpo, da saia da
## túnica e das armaduras.
const DO_JOGADOR := [
	["LeftShoulder", Vector3(0.05, 0, -0.025), "LeftArm", Vector3(-0.02, 0, -0.015), 0.088, 0.098, Vector3.ZERO, true],
	["RightShoulder", Vector3(-0.05, 0, -0.025), "RightArm", Vector3(0.02, 0, -0.015), 0.088, 0.098, Vector3.ZERO, true],
	["LeftArm", Vector3(0, -0.02, -0.02), "LeftForeArm", Vector3(0, 0, 0), 0.1, 0.065, Vector3.ZERO, false],
	["RightArm", Vector3(0, -0.02, -0.02), "RightForeArm", Vector3(0, 0, 0), 0.1, 0.065, Vector3.ZERO, false],
	["LeftForeArm", Vector3(0, 0, 0), "LeftHand", Vector3(0, 0, 0), 0.062, 0.055, Vector3.ZERO, false],
	["RightForeArm", Vector3(0, 0, 0), "RightHand", Vector3(0, 0, 0), 0.062, 0.055, Vector3.ZERO, false],
	["LeftHand", Vector3(0, 0, 0.01), "LeftHandMiddle1", Vector3(0, 0, 0.01), 0.055, 0.1, Vector3(0, 0, 0.03), false],
	["RightHand", Vector3(0, 0, 0.01), "RightHandMiddle1", Vector3(0, 0, 0.01), 0.055, 0.1, Vector3(0, 0, 0.03), false],
	["Head", Vector3(0, 0.08, 0.01), "Head", Vector3(0, 0.12, 0.01), 0.13, 0.14, Vector3.ZERO, false],
	["LeftLeg", Vector3(0, 0, 0), "LeftFoot", Vector3(0, 0, 0), 0.098, 0.084, Vector3.ZERO, false],
	["RightLeg", Vector3(0, 0, 0), "RightFoot", Vector3(0, 0, 0), 0.098, 0.084, Vector3.ZERO, false],
	["LeftUpLeg", Vector3(0, -0.15, -0.005), "LeftLeg", Vector3(0, 0, 0), 0.12, 0.09, Vector3.ZERO, false],
	["RightUpLeg", Vector3(0, -0.15, -0.005), "RightLeg", Vector3(0, 0, 0), 0.12, 0.09, Vector3.ZERO, false],
	["LeftUpLeg", Vector3(-0.03, 0, -0.01), "LeftUpLeg", Vector3(0, -0.17, -0.015), 0.16, 0.2, Vector3.ZERO, false],
	["RightUpLeg", Vector3(0.03, 0, -0.01), "RightUpLeg", Vector3(0, -0.17, -0.015), 0.16, 0.2, Vector3.ZERO, false],
	["Hips", Vector3(0, 0.0, -0.03), "Spine2", Vector3(0, -0.1, -0.02), 0.135, 0.13, Vector3(0.08, 0, 0), true],
	["Spine2", Vector3(0, -0.1, -0.035), "Spine2", Vector3(0, 0.1, -0.035), 0.13, 0.13, Vector3(0.085, 0, 0), true],
]

const DO_GUARDA := [
	["LeftArm", Vector3(0.03, -0.06, 0), "LeftForeArm", Vector3(0, 0, 0), 0.11, 0.1, Vector3.ZERO, false],
	["RightArm", Vector3(-0.03, -0.06, 0), "RightForeArm", Vector3(0, 0, 0), 0.11, 0.1, Vector3.ZERO, false],
	["LeftForeArm", Vector3(0, 0, 0), "LeftHand", Vector3(0.03, -0.06, 0.02), 0.105, 0.09, Vector3.ZERO, false],
	["RightForeArm", Vector3(0, 0, 0), "RightHand", Vector3(-0.03, -0.06, 0.02), 0.105, 0.09, Vector3.ZERO, false],
	["LeftLeg", Vector3(0, 0, 0), "LeftFoot", Vector3(0, 0, 0), 0.115, 0.1, Vector3.ZERO, false],
	["RightLeg", Vector3(0, 0, 0), "RightFoot", Vector3(0, 0, 0), 0.115, 0.1, Vector3.ZERO, false],
	["LeftUpLeg", Vector3(0, 0, -0.01), "LeftLeg", Vector3(0, 0, 0), 0.14, 0.12, Vector3.ZERO, false],
	["RightUpLeg", Vector3(0, 0, -0.01), "RightLeg", Vector3(0, 0, 0), 0.14, 0.12, Vector3.ZERO, false],
	["Hips", Vector3(0, 0.04, -0.04), "Spine1", Vector3(0, -0.02, -0.05), 0.13, 0.14, Vector3(0.13, 0, 0), false],
	["Spine2", Vector3(0, -0.12, -0.06), "Spine2", Vector3(0, 0.1, -0.06), 0.14, 0.13, Vector3(0.17, 0, 0), false],
]

static var _moldes := {}
static var _malhas := {}
static var _texturas := {}
static var _programa := {}  # shader e pipeline, um só para todas as capas

var viva := false
var _cor := Color.WHITE
var _brilho := 0.0
var _sk: Skeleton3D
var _sk_local: Transform3D
var _costas := -1
var _pecas: Transform3D
var _montado_t := 0.0  # há quanto tempo ele está montado (s)
var _dono: Node  # o jogador, quando a capa é de um (para saber se está montado)
var _ossos := PackedInt32Array()  # os ossos usados, sem repetir
var _pontas := PackedInt32Array()  # por ponta de cápsula: qual deles
var _lugares := PackedVector3Array()  # e onde, no espaço do osso
var _raios := PackedFloat32Array()
var _larguras := PackedVector3Array()  # meia largura de cada cápsula, no espaço do osso da primeira ponta
var _pernas := PackedInt32Array()  # joelhos, pés e quadril
var _couro := 0.0
var _armadura: MeshInstance3D  # a vestida, que marca o relevo das costas (_relevo)
var _corpo := "m"
var _jeito := jeito
var _esbarra: Array = DO_JOGADOR
var _gpu: Dictionary = {}
var _dt := 0.0
var _quer := false
var _comecou := false
var _parou_longe := false  # parou por estar longe da câmera (LONGE): na volta segue da pose em que ficou, à vista de todos
var _pulou := false  # este quadro ficou para ser somado ao seguinte (Vista.longe)
var _calculada := false  # as texturas já têm uma pose dela
var _antes := Transform3D.IDENTITY
var _vel := Vector3.ZERO
var _giro := Vector3.ZERO
var _peito_antes := Transform3D.IDENTITY
var _caps_antes := PackedVector4Array()
var _costas_no: Node3D  # onde ficam as peças das costas
var _escudo: Node3D  # o do Baluarte, quando vai nas costas (escudo.gd), a aljava do vigia ou a harpa do Bardo, por cima da capa
var _apoio: Node3D  # o nó das costas (costas.gd), que segue a linha delas: as armas, o escudo e a harpa ficam nele
var _apoio_antes := Transform3D.IDENTITY
var _guardadas: Array = []  # as armas nas costas (equipamento.nas_costas), por cima da capa
var _apertam := PackedInt64Array([0, 0])  # quem mexe no molde: o escudo e a armadura (0 = sem), e as armas
var _fase := Vector2.ZERO
var _tempo := 0.0
var _dados := PackedVector4Array()


static func molde() -> Dictionary:
	if _moldes.is_empty() and ResourceLoader.exists(PASTA + "capa_molde.json"):
		_moldes = (load(PASTA + "capa_molde.json") as JSON).data
	return _moldes


## Veste a capa em `modelo` (personagem com ossos "mixamorig"). `corpo`: "m" ou "f" (jogador; vazio = pelo modelo) ou
## "guarda". Devolve o nó, ou null se faltar arquivo ou osso.
static func vestir(modelo: Node3D, cor: Color, brilho: float, corpo: String = "") -> MeshInstance3D:
	if corpo == "":
		corpo = "f" if String(modelo.get_meta("corpo", "")).ends_with("feminino") else "m"
	var d := molde()
	var costas := Equipamento.anexo(modelo, "UpperChest")
	if not d.has(corpo) or costas == null:
		return null
	var c: MeshInstance3D = (load("res://scripts/capa_viva.gd") as GDScript).new()
	c.name = "Capa"
	c._corpo = corpo
	if corpo == "guarda":
		c._esbarra = DO_GUARDA
		c._jeito = jeito.merged(JEITO_GUARDA, true)
	c._cor = cor
	c._brilho = brilho
	c.mesh = _malha_do_pano(c._corpo)
	c._pintar()
	var pele := Modelos.malha(modelo)
	if pele != null:
		c.layers = pele.layers  # as mesmas luzes do corpo
	c._sk = costas.get_parent().get_parent() as Skeleton3D
	c.viva = RenderingServer.get_rendering_device() != null and c._medir_corpo(modelo, costas)
	if c.viva:
		# no modelo, desfazendo a escala: dentro, 1 unidade = 1 metro
		modelo.add_child(c)
		c.scale = Vector3.ONE / modelo.scale.x
		c.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.9), Vector3(3.2, 3.6, 3.6))
		c._ligar()
	else:
		costas.add_child(c)
	return c


## O Guarda do Sino: no modelo dele a capa é da mesma malha do corpo. Troca pela malha sem ela (tirada no Blender, com o
## mesmo esqueleto e a mesma pintura) e veste a de tecido, presa por dentro do capuz.
static func vestir_guarda(modelo: Node3D) -> void:
	var corpo := Modelos.malha(modelo)
	if corpo == null or not ResourceLoader.exists(PASTA + "guarda_sem_capa.glb") or vestir(modelo, Color.WHITE, 0.0, "guarda") == null:
		return
	var sem: Node3D = load(PASTA + "guarda_sem_capa.glb").instantiate()
	# no mapa, a malha leve de quem mora na vila (como Tripo.personagem); na prévia da interface, a cheia
	var malha: Mesh = Modelos.malha(sem).mesh
	corpo.mesh = malha if Vista.em_previa(modelo) else Modelos.leve(malha, Tripo.TRIS_GENTE)
	corpo.skin = Modelos.malha(sem).skin
	sem.free()


# ---------------------------------------------------------------- montagem

## Malha desenhada: duas faces (fora e forro) e a beirada, com o dobro de pontos do molde. Nos vértices vai a pose
## vestida no Blender; CUSTOM0 = ponto na textura das posições e o lado.
static func _malha_do_pano(corpo: String) -> ArrayMesh:
	if _malhas.has(corpo):
		return _malhas[corpo]
	var p: Array = molde()[corpo]["vestido"]
	var gr: Array = []
	for j in LINHAS:
		var l := PackedVector3Array()
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 3
			l.append(Vector3(p[k], p[k + 1], p[k + 2]))
		gr.append(_alisar(l))
	var pts: Array = []  # [linha][coluna] já com o dobro
	for j in ALT:
		var l := PackedVector3Array()
		l.resize(LARG)
		pts.append(l)
	for i in LARG:
		var col := PackedVector3Array()
		for j in LINHAS:
			col.append(gr[j][i])
		col = _alisar(col)
		for j in ALT:
			pts[j][i] = col[j]
	var n := LARG * ALT
	var v := PackedVector3Array()
	var nor := PackedVector3Array()
	var tan := PackedFloat32Array()
	var uv := PackedVector2Array()
	var cus := PackedFloat32Array()
	for lado in [1.0, -1.0]:
		for j in ALT:
			for i in LARG:
				var dx: Vector3 = pts[j][mini(i + 1, LARG - 1)] - pts[j][maxi(i - 1, 0)]
				var dy: Vector3 = pts[mini(j + 1, ALT - 1)][i] - pts[maxi(j - 1, 0)][i]
				var nn := dx.cross(dy).normalized()
				v.append(pts[j][i] + nn * GROSSURA * lado)
				nor.append(nn * lado)
				var tg := dx.normalized()
				tan.append_array(PackedFloat32Array([tg.x, tg.y, tg.z, lado]))
				uv.append(Vector2(float(i) / (LARG - 1), float(j) / (ALT - 1)))
				cus.append_array(PackedFloat32Array([float(i), float(j), lado, 0.0]))
	# na Godot a face da frente é a de volta horária
	var ix := PackedInt32Array()
	for j in ALT - 1:
		for i in LARG - 1:
			var a := j * LARG + i
			ix.append_array(PackedInt32Array([a, a + LARG, a + 1, a + 1, a + LARG, a + LARG + 1]))
			ix.append_array(PackedInt32Array([n + a, n + a + 1, n + a + LARG, n + a + 1, n + a + LARG + 1, n + a + LARG]))
	for i in LARG - 1:  # beira da gola e da barra
		var b := (ALT - 1) * LARG + i
		ix.append_array(PackedInt32Array([i, i + 1, n + i, i + 1, n + i + 1, n + i, b, n + b, b + 1, b + 1, n + b, n + b + 1]))
	for j in ALT - 1:  # beiras do lado
		var a := j * LARG
		var b := a + LARG - 1
		ix.append_array(PackedInt32Array([a, n + a, a + LARG, n + a, n + a + LARG, a + LARG, b, b + LARG, n + b, n + b, b + LARG, n + b + LARG]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_CUSTOM0] = cus
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	_malhas[corpo] = m
	return m


## Curva macia (B-spline) por uma fileira de pontos, com o dobro deles: a mesma da saída de capa_viva.glsl.
static func _alisar(l: PackedVector3Array) -> PackedVector3Array:
	var n := l.size()
	var r := PackedVector3Array()
	for o in n * 2 - 1:
		var b := mini(o / 2, n - 2)
		var f := o * 0.5 - b
		var a := l[b - 1] if b > 0 else l[0] * 2.0 - l[1]
		var d := l[b + 2] if b + 2 < n else l[n - 1] * 2.0 - l[n - 2]
		r.append((a * pow(1.0 - f, 3.0) + l[b] * (4.0 - 6.0 * f * f + 3.0 * f * f * f)
				+ l[b + 1] * (1.0 + 3.0 * f + 3.0 * f * f - 3.0 * f * f * f) + d * f * f * f) / 6.0)
	return r


## A gola de cobre com o broche, dura, presa às costas. É a mesma da capa antiga, cortada no Blender.
func gola(costas: Node3D) -> void:
	if not ResourceLoader.exists(PASTA + "capa_gola.glb"):
		return
	var g: Node3D = load(PASTA + "capa_gola.glb").instantiate()
	g.name = "Gola"
	costas.add_child(g)
	g.transform = Transform3D(Basis.from_scale(GOLA), GOLA_MEIO - GOLA_MEIO * GOLA + GOLA_SOBE) * g.transform
	var mi := g.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var m := mi.get_active_material(0).duplicate() as StandardMaterial3D
	ArteFosca.foscar(m, true)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.rim_enabled = true
	m.rim = 0.3
	m.rim_tint = 0.75
	m.albedo_color = _cor
	if _brilho > 0.0:
		m.emission_enabled = true
		m.emission = _cor
		m.emission_energy_multiplier = _brilho * 0.35
		m.set_meta("brilho_base", _brilho * 0.35)
	mi.material_override = m


## Uma imagem da pasta da capa com mipmaps: as opções de importação não vão para o Git, e sem eles o pano cintila de longe.
static func _textura(arquivo: String) -> Texture2D:
	if not _texturas.has(arquivo) and ResourceLoader.exists(PASTA + arquivo):
		var img := (load(PASTA + arquivo) as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps(arquivo == "capa_pano_rugas.png")
		_texturas[arquivo] = ImageTexture.create_from_image(img)
	return _texturas.get(arquivo)


func _pintar() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/capa_viva.gdshader")
	m.set_shader_parameter("pintura", _textura("capa_guarda_cor.jpg" if _corpo == "guarda" else "capa_pano_cor.jpg"))
	m.set_shader_parameter("rugas", _textura("capa_pano_rugas.png"))
	m.set_shader_parameter("cor", _cor)
	m.set_shader_parameter("brilho", _brilho)
	var a = ArteFosca.atual()
	m.set_shader_parameter("rugosidade", a.rugosidade_personagens)
	m.set_shader_parameter("especular", a.especular_personagens)
	material_override = m


## Pano encharcado de chuva, de 0 a 1: mais escuro e com brilho de água.
func molhar(quanto: float) -> void:
	var m := material_override as ShaderMaterial
	var a = ArteFosca.atual()
	m.set_shader_parameter("cor", _cor * Color.WHITE.lerp(Color(0.6, 0.64, 0.7), quanto))
	m.set_shader_parameter("rugosidade", lerpf(a.rugosidade_personagens, 0.42, quanto))
	m.set_shader_parameter("especular", lerpf(a.especular_personagens, 0.45, quanto))


## Silhueta da cor `cor` onde algo tampa o jogador (Util.realcar chama no lugar da comum, que não anda com o pano).
func silhueta(cor: Color) -> void:
	if cor.a <= 0.0:
		material_overlay = null
		return
	var x := ShaderMaterial.new()
	x.shader = load("res://scripts/capa_silhueta.gdshader")
	x.set_shader_parameter("cor", cor)
	x.render_priority = 1
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/capa_marca.gdshader")
	m.next_pass = x
	material_overlay = m
	_ligar_texturas(m)
	_ligar_texturas(x)


func _ligar_texturas(m: ShaderMaterial) -> void:
	if not _gpu.is_empty():
		m.set_shader_parameter("viva", true)
		m.set_shader_parameter("posicoes", _gpu["tp"])
		m.set_shader_parameter("normais", _gpu["tn"])


## Prende as cápsulas nos ossos pela pose de descanso. Falso se o esqueleto não for do tipo esperado.
func _medir_corpo(modelo: Node3D, costas: Node3D) -> bool:
	var pre := Equipamento._prefixo_tripo(_sk)
	_costas = _sk.find_bone(pre + "Spine2")
	if _costas < 0:
		return false
	_pecas = costas.transform
	_costas_no = costas
	# esqueleto -> modelo em metros (nada entre os dois se mexe)
	var t := Transform3D.IDENTITY
	var n: Node = _sk
	while n != null and n != modelo:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	_sk_local = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * modelo.scale.x), Vector3.ZERO) * t
	var alto := 0.95 if _corpo == "f" else 1.0
	for c in _esbarra:
		for p in 2:
			var osso := _sk.find_bone(pre + String(c[p * 2]))
			if osso < 0 and p == 1:
				osso = _sk.find_bone(pre + String(c[0]))  # corpo sem dedos: fica na mão
			if osso < 0:
				return false
			var rep := _sk_local * _sk.get_bone_global_rest(osso)
			_pontas.append(_usar(osso))
			_lugares.append(rep.affine_inverse() * (rep.origin + (c[p * 2 + 1] as Vector3) * alto))
			_raios.append(float(c[4 + p]) * alto)
			if p == 0:
				_larguras.append(rep.basis.inverse() * ((c[6] as Vector3) * alto))
	for nome in ["LeftLeg", "RightLeg", "LeftFoot", "RightFoot", "Hips"]:
		_pernas.append(_usar(_sk.find_bone(pre + nome)))
	_dono = modelo.get_parent()
	while _dono != null and not "montado" in _dono:
		_dono = _dono.get_parent()
	_dados.resize(TAMANHO)
	return true


func _usar(osso: int) -> int:
	var k := _ossos.find(osso)
	if k < 0:
		k = _ossos.size()
		_ossos.append(osso)
	return k


# ---------------------------------------------------------------- a cada quadro

func _ligar() -> void:
	_sk.skeleton_updated.connect(_pose_pronta)
	_sk.child_order_changed.connect(_ver_trajes)
	_costas_no.child_order_changed.connect(_ver_trajes)
	_ver_trajes()
	_fase = Vector2(randf(), randf()) * TAU  # dois guardas lado a lado não balançam iguais
	_criar_na_placa()


## O que ele leva junto com a capa: a armadura (malhas "Pele_*" do kit) engrossa o tronco, e por cima do pano, nas
## costas, podem estar as armas guardadas e o escudo, a aljava ou a harpa.
func _ver_trajes() -> void:
	_couro = 0.0
	_armadura = null
	_escudo = null
	if _apoio == null and is_instance_valid(_sk) and _sk.has_node(Costas.NOME):
		_apoio = _sk.get_node(Costas.NOME)
		_apoio.child_order_changed.connect(_ver_trajes)
	for nome in ["Escudo", "Aljava", "Harpa"]:
		for onde in [_apoio, _costas_no]:
			if _escudo == null and is_instance_valid(onde):
				_escudo = onde.get_node_or_null(nome)
	_guardadas = Equipamento.guardadas(_sk, true) if is_instance_valid(_sk) else []
	if is_instance_valid(_sk):
		for c in _sk.get_children():
			if String(c.name).begins_with("Pele_") and not c.is_queued_for_deletion():
				_couro = COURO
				_armadura = c


func _process(delta: float) -> void:
	if not viva:
		return
	_dt += delta
	_quer = true
	# a pose final só existe depois dos ajustes do esqueleto (skeleton_updated); se ele não avisar (boneco parado), anda
	# do mesmo jeito no fim do quadro
	_fim_do_quadro.call_deferred(2)


func _fim_do_quadro(falta: int) -> void:
	if falta > 0:
		_fim_do_quadro.call_deferred(falta - 1)
	elif _quer:
		_passo()


func _pose_pronta() -> void:
	if _quer:
		_passo()


func _a_vista() -> bool:
	_parou_longe = false
	if not is_visible_in_tree():
		return false
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return true
	var p := global_position + Vector3(0, 1, 0)
	_parou_longe = cam.projection == Camera3D.PROJECTION_PERSPECTIVE and cam.global_position.distance_to(p) > LONGE
	return not _parou_longe and _no_quadro(cam, p)


func _no_quadro(cam: Camera3D, p: Vector3) -> bool:
	return cam.is_position_in_frustum(p) or cam.is_position_in_frustum(p + Vector3(0, 1.2, 0)) or cam.is_position_in_frustum(p - Vector3(0, 1.2, 0)) \
			or cam.is_position_in_frustum(p + cam.global_basis.x * 1.4) or cam.is_position_in_frustum(p - cam.global_basis.x * 1.4)


## O corpo em que o pano esbarra agora, três vec4 por cápsula, no espaço do modelo: as pontas (w = raio) e a meia
## largura. `cheio` encolhe os raios.
func _capsulas_agora(cheio: float) -> PackedVector4Array:
	var poses: Array[Transform3D] = []
	for o in _ossos:
		poses.append(_sk_local * _sk.get_bone_global_pose(o))
	var caps := PackedVector4Array()
	for i in _larguras.size():
		var a := poses[_pontas[i * 2]]
		var mais: float = _couro if _esbarra[i][7] else 0.0
		caps.append(_v4(a * _lugares[i * 2], (_raios[i * 2] + mais) * cheio))
		caps.append(_v4(poses[_pontas[i * 2 + 1]] * _lugares[i * 2 + 1], (_raios[i * 2 + 1] + mais) * cheio))
		caps.append(_v4(a.basis * _larguras[i], 0.0))
	var quadril := poses[_pernas[4]].origin
	if _dono != null and _dono.montado and _montado_t < MONTAR_SOPRO:
		pass  # acabou de montar: o pano ainda está subindo para cair por cima da garupa
	elif _dono != null and _dono.montado:
		# sentado: o lombo da montaria, atrás dele
		caps.append(_v4(quadril + Vector3(0, -0.36, -0.3), 0.3))
		caps.append(_v4(quadril + Vector3(0, -0.4, -1.0), 0.3))
		# e a carga amarrada na sela, com o vão até as costas cheio: sem isso o pano caía entre as duas
		var rolo: Vector4 = _dono.corpo.rolo_sela if _dono.corpo != null else Vector4.ZERO
		if rolo.w > 0.0:
			caps.append(Vector4.ZERO)
			caps.append(_v4(quadril + Vector3(0, rolo.x + 0.07, -0.16), rolo.w))
			caps.append(_v4(quadril + Vector3(0, rolo.x, -rolo.y), rolo.w))
			caps.append(_v4(Vector3(rolo.z, 0, 0), 0.0))
			return caps
	else:
		# o vão entre as pernas: sem isto a barra entra no meio delas
		caps.append(_v4(quadril + Vector3(0, -0.1, 0), 0.055 * cheio))
		caps.append(_v4((poses[_pernas[0]].origin + poses[_pernas[1]].origin + (poses[_pernas[2]].origin + poses[_pernas[3]].origin) * 0.6) / 3.2, 0.055 * cheio))
	caps.append(Vector4.ZERO)
	return caps


func _passo() -> void:
	_quer = false
	var simples := Vista.longe(self) if _calculada and is_inside_tree() else 0.0
	if simples >= 1.0 and not _pulou and _dt + get_process_delta_time() <= Vista.ESPERA_MAX:
		_pulou = true  # este quadro se soma ao seguinte
		return
	_pulou = false
	var dt := minf(_dt, 0.05)
	_dt = 0.0
	if dt <= 0.0 or not is_inside_tree() or _gpu.is_empty():
		return
	# fora da vista o pano não anda; mas a primeira conta sai sempre, senão as posições ficam com o lixo que estava na
	# memória da placa e a capa de quem está longe aparece rasgada pelo mapa inteiro
	var parou_longe := _parou_longe
	if not _a_vista() and _calculada:
		_comecou = false
		return
	var apertam := PackedInt64Array([_escudo.get_instance_id() if is_instance_valid(_escudo) and _escudo.visible else 0,
			_armadura.get_instance_id() if is_instance_valid(_armadura) else 0])
	for g in _guardadas:
		if g.visible:
			apertam.append(g.get_instance_id())
	if apertam != _apertam:
		_apertam = apertam
		RenderingServer.call_on_render_thread(_trocar_molde.bind(_gpu, _dados_do_molde()))
	var t := global_transform
	var volta := t.basis.orthonormalized().transposed()  # mundo -> eixos do modelo
	var recomeca := not _comecou or t.origin.distance_to(_antes.origin) > PULO
	var segue := not _comecou and parou_longe and _calculada
	var peito := _sk_local * _sk.get_bone_global_pose(_costas) * _pecas
	var apoio: Transform3D = _sk_local * _apoio.quadro() if is_instance_valid(_apoio) else peito
	var cima := volta * Vector3.UP
	# deitado de costas, o pano fica estendido no chão por baixo dele: o corpo sai do caminho
	var cheio := 1.0 - smoothstep(0.35, 0.75, peito.basis.z.normalized().dot(cima))
	var caps := _capsulas_agora(cheio)
	if recomeca:
		_antes = t
		_peito_antes = peito
		_apoio_antes = apoio
		_caps_antes = caps
		_vel = Vector3.ZERO
		_giro = Vector3.ZERO
	# velocidade e giro do corpo, amaciados
	var macio: float = 1.0 - exp(-dt / float(_jeito["suave"]))
	_vel += (((t.origin - _antes.origin) / dt - _vel) * macio).limit_length(ACEL_MAX * dt)
	var q := (volta * _antes.basis.orthonormalized()).get_rotation_quaternion()
	if q.w < 0.0:
		q = -q
	var w := q.get_axis() * q.get_angle() / dt if q.get_angle() > 1e-5 else Vector3.ZERO
	_giro += (w.limit_length(GIRO_MAX) - _giro) * macio
	var n := clampi(ceili(dt * float(_jeito["ritmo"]) * (RITMO_LONGE if Qualidade.atual() == "baixa" else lerpf(1.0, RITMO_LONGE, simples))), 4, 16)
	var h := dt / n
	var vl := volta * _vel
	var inercia: float = _jeito["inercia"]
	var g := _giro * float(_jeito["inercia_giro"]) * h
	var gira := Basis(g.normalized(), g.length()) if g.length() > 1e-7 else Basis.IDENTITY
	var ds := vl * inercia * h
	_tempo += dt
	# o mesmo vento das árvores (fosco_corpo.gdshaderinc)
	var sopro := 0.6 + 0.4 * sin(_tempo * 0.35 + t.origin.x * 0.02 + t.origin.z * 0.015)
	var vento := volta * (Vector3(0.8, 0.0, 0.6) * float(_jeito["vento"]) * sopro)
	var corre := (vento - vl).length()
	_montado_t = _montado_t + dt if _dono != null and _dono.montado else 0.0
	if _montado_t > 0.0 and _montado_t < MONTAR_SOPRO:
		vento += MONTAR_VENTO  # ao subir na sela ele joga a capa para trás
	vento -= vl * (1.0 - inercia)  # o vento da corrida vem inteiro, mesmo com a inércia pela metade
	_fase += Vector2(1.4 + 1.5 * corre, 2.1 + 2.4 * corre) * dt
	var peso := volta * Vector3(0, -float(_jeito["peso"]), 0)
	# na ordem do bloco Quadro de capa_viva.glsl
	var d := _dados
	_mat(d, 0, _peito_antes)
	_mat(d, 4, peito)
	d[8] = _v4(gira.x, 0.0)
	d[9] = _v4(gira.y, 0.0)
	d[10] = _v4(gira.z, 0.0)
	d[11] = _v4(ds, h)
	d[12] = _v4(peso, n)
	d[13] = _v4(vento, 0.2 + float(_jeito["turbulencia"]) * corre)
	d[14] = Vector4(_jeito["arrasto"], _jeito["parado"], _jeito["alisa"], 1.0 if recomeca and not segue else 0.0)
	d[15] = _v4(vl * inercia, _jeito["junto"])
	d[16] = Vector4(_fase.x, _fase.y, caps.size() / 3, 1.0)
	d[17] = _v4(cima, 0.0)
	d[18] = Vector4(0.0, _jeito["enviesado"], _jeito["dobra"], _jeito["atrito"])
	d[19] = Vector4(VEL_MAX, _jeito["teto"], GROSSO, cheio)
	d[20] = Vector4(_jeito["sobe"], _jeito["assenta"], 0.0, 0.0)
	_mat(d, 21, _apoio_antes)
	_mat(d, 25, apoio)
	for i in caps.size():
		var k := 29 + i / 3 * 6 + i % 3
		d[k] = _caps_antes[i] if i < _caps_antes.size() else caps[i]
		d[k + 3] = caps[i]
	RenderingServer.call_on_render_thread(_despachar.bind(_gpu, d.to_byte_array()))
	_antes = t
	_peito_antes = peito
	_apoio_antes = apoio
	_caps_antes = caps
	_comecou = true
	_calculada = true


static func _v4(v: Vector3, w: float) -> Vector4:
	return Vector4(v.x, v.y, v.z, w)


static func _mat(d: PackedVector4Array, i: int, t: Transform3D) -> void:
	d[i] = _v4(t.basis.x, 0.0)
	d[i + 1] = _v4(t.basis.y, 0.0)
	d[i + 2] = _v4(t.basis.z, 0.0)
	d[i + 3] = _v4(t.origin, 1.0)


# ---------------------------------------------------------------- placa de vídeo

func _criar_na_placa() -> void:
	_gpu = {"pronta": false, "tp": Texture2DRD.new(), "tn": Texture2DRD.new()}
	_ligar_texturas(material_override as ShaderMaterial)
	if not _programa.has("fecha"):
		_programa["fecha"] = true
		get_tree().root.tree_exiting.connect(func(): RenderingServer.call_on_render_thread(_fechar))
	RenderingServer.call_on_render_thread(_montar_na_placa.bind(_gpu, _dados_do_molde()))


static var _fatias := {}  # de cada arma, medidas uma vez


## A arma por cima do pano, medida na malha em fatias ao longo do cabo: a altura da primeira e, de cada uma, de que lado
## a que lado ela vai e as duas faces dela (m, nos eixos dela).
static func _fatiar(id: String) -> Array:
	if _fatias.has(id):
		return _fatias[id]
	var c := Node3D.new()
	Equipamento.arma(c, id)  # fora da árvore ela é só a peça: o orbe do cajado faz o brilho dele ao entrar
	_fatias[id] = _em_fatias(c)
	c.free()
	return _fatias[id]


static func _em_fatias(c: Node3D) -> Array:
	var caixa := Equipamento.caixa(c)
	var fatias: Array = []
	for i in int(caixa.size.y / FATIA) + 1:
		fatias.append([INF, -INF, INF, -INF])
	for mi in c.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.visible:
			continue
		var t := Tripo._ate_raiz(mi, c)
		for s in mi.mesh.get_surface_count():
			for v in t * (mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var f: Array = fatias[clampi(int((v.y - caixa.position.y) / FATIA), 0, fatias.size() - 1)]
				f[0] = minf(f[0], v.x)
				f[1] = maxf(f[1], v.x)
				f[2] = minf(f[2], v.z)
				f[3] = maxf(f[3], v.z)
	return [caixa.position.y, fatias]


static func _na_fatia(medida: Array, p: Vector3) -> bool:
	var f: Array = medida[1][clampi(int((p.y - float(medida[0])) / FATIA), 0, medida[1].size() - 1)]
	return p.x > f[0] - EM_VOLTA and p.x < f[1] + EM_VOLTA


static var _relevos := {}  # por corpo e malha de armadura


## Até onde a armadura vestida vai para trás em cada casa da grade das costas (m), medido na malha dela em repouso. O pano
## se apoia aí (capa_viva.glsl): sem isso os cristais e espinhos dos lados das costas furavam a capa, e engrossar o tronco
## inteiro até a ponta deles faria dela uma prancha.
func _relevo() -> PackedFloat32Array:
	var r := PackedFloat32Array()
	r.resize(RELEVO * RELEVO)
	if _apertam[1] == 0:
		return r
	var chave := [_corpo, _armadura.mesh.get_instance_id()]
	if _relevos.has(chave):
		return _relevos[chave]
	var para := (_sk_local * _sk.get_bone_global_rest(_costas) * _pecas).affine_inverse() * _sk_local * _armadura.transform
	for s in _armadura.mesh.get_surface_count():
		if not (_armadura.mesh as ArrayMesh).surface_get_name(s).get_slice("|", 0) in ["peitoral", "cinto"]:
			continue
		for v: Vector3 in para * (_armadura.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if v.z > -0.08:
				continue
			var de := ((Vector2(v.x, v.y) - RELEVO_ABRE - RELEVO_DE) / RELEVO_CASA - Vector2(0.5, 0.5)).ceil().max(Vector2.ZERO)
			var ate := ((Vector2(v.x, v.y) + RELEVO_ABRE - RELEVO_DE) / RELEVO_CASA - Vector2(0.5, 0.5)).floor().min(Vector2.ONE * (RELEVO - 1))
			for y in range(int(de.y), int(ate.y) + 1):
				for x in range(int(de.x), int(ate.x) + 1):
					r[y * RELEVO + x] = maxf(r[y * RELEVO + x], RELEVO_SOBRA - v.z)
	# em volta das pontas ele desce a 45 graus: caindo a pique, a beira do pano se enganchava na última e ficava dobrada
	for sentido: int in [1, -1]:
		for n in r.size():
			var k := n if sentido > 0 else r.size() - 1 - n
			for v: Vector2i in [Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]:
				var a := Vector2i(k % RELEVO, k / RELEVO) + v * sentido
				if a == a.clamp(Vector2i.ZERO, Vector2i.ONE * (RELEVO - 1)):
					r[k] = maxf(r[k], r[a.y * RELEVO + a.x] - RELEVO_CASA * v.length())
	_relevos[chave] = r
	return r


## Repouso e molde num buffer só: vec4 repouso[], vec4 plano[], float relevo[] (ver capa_viva.glsl). Com o escudo ou armas
## por cima, a parte do pano que fica embaixo deles não sai do lugar e anda com o nó das costas (folga + NO_APOIO).
func _dados_do_molde() -> PackedByteArray:
	var com_escudo := _apertam[0] != 0
	# das costas em que o pano foi vestido (corpo reto) para o nó em que as peças ficam
	var ao_apoio := Transform3D.IDENTITY
	if is_instance_valid(_apoio):
		ao_apoio = _apoio.quadro_reto().affine_inverse() * _sk.get_bone_global_rest(_costas) * _pecas
	var escudo := ao_apoio.affine_inverse() * _escudo.transform if com_escudo else Transform3D.IDENTITY
	var sob := Equipamento.caixa(_escudo) if com_escudo else AABB()
	var fundo := sob.position.z * 0.75 - 0.005  # as beiras do escudo curvam para as costas de quem o leva
	sob = sob.grow(-0.02)
	# a harpa não enche a caixa dela: do lado das cordas o pano fica solto, senão o cotovelo o atravessa
	var harpa: Array = _em_fatias(_escudo) if com_escudo and _escudo.name == "Harpa" else []
	var armas: Array = []  # de cada uma: do anexo das costas para ela, de que lado (+Z ou -Z) é a face de fora e as fatias
	for g in _guardadas:
		if g.visible:
			var para_ela := (g.get_child(0) as Node3D).transform.affine_inverse() * ao_apoio
			armas.append([para_ela, -signf(para_ela.basis.z.z)] + _fatiar(String(g.get_meta("arma"))))
	var relevo := _relevo()
	var chao := PackedFloat32Array()
	if is_instance_valid(_apoio):
		var m: Node3D = _apoio.corpo.modelo
		chao = Costas.relevo(_corpo, String(m.get_meta("armadura", "")))
	else:
		chao.resize(Costas.LINHAS * Costas.COLUNAS)
		chao.fill(Costas.NADA)
	var p: Array = molde()[_corpo]["vestido"]
	var pl: Array = molde()[_corpo]["plano"]
	var fio := PackedFloat32Array()  # de cada ponto até a gola, pelo fio em pé
	fio.resize(COLUNAS)
	var a := PackedFloat32Array()
	for j in LINHAS:
		var folga: float = FOLGAS[j] if j < FOLGAS.size() else -1.0
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 3
			var q := Vector3(p[k], p[k + 1], p[k + 2])
			var casa := Vector2i((Vector2(q.x, q.y) - RELEVO_DE) / RELEVO_CASA).clamp(Vector2i.ZERO, Vector2i.ONE * (RELEVO - 1))
			var armadura := -relevo[casa.y * RELEVO + casa.x]
			if j == 0:
				# a borda presa não se mexe sozinha: sai já daqui da frente da beira da armadura, sem largar a gola
				q.z = clampf(armadura, q.z - 0.022, q.z)
			var preso := folga
			if com_escudo:
				var e := escudo.affine_inverse() * q
				if e.x > sob.position.x and e.x < sob.end.x and e.y > sob.position.y and e.y < sob.end.y \
						and (harpa.is_empty() or _na_fatia(harpa, e)):
					q = escudo * Vector3(e.x, e.y, minf(e.z, fundo))
					if j > 0:
						q.z = minf(q.z, armadura)  # sem ela aparecer por entre as cordas da harpa
					preso = 0.008
			var solto := q.z
			for arma in armas if j > 0 else []:
				var e: Vector3 = arma[0] * q
				var f := int(floorf((e.y - float(arma[2])) / FATIA))
				if f < 0 or f >= arma[3].size():
					continue
				var fatia: Array = arma[3][f]
				if e.x > fatia[0] - EM_VOLTA and e.x < fatia[1] + EM_VOLTA:
					var dentro: float = fatia[2] if arma[1] > 0.0 else -fatia[3]
					q.z = clampf(q.z + e.z * arma[1] - (dentro - GROSSO), q.z, solto + CEDE)
					preso = 0.008
			if j > 0 and preso == 0.008:
				q = ao_apoio * q
				# embaixo da arma o pano não esbarra no corpo: fica, já daqui, por fora do que se mediu nas costas
				var c := Costas._casa(q)
				if c >= 0 and chao[c] != Costas.NADA:
					q.z = minf(q.z, -chao[c] - SOB_A_ARMA)
				preso += NO_APOIO
			a.append_array([q.x, q.y, q.z, preso])
	for j in LINHAS:
		for i in COLUNAS:
			var k := (j * COLUNAS + i) * 2
			if j > 0:
				var c := k - COLUNAS * 2
				fio[i] += Vector2(pl[k], pl[k + 1]).distance_to(Vector2(pl[c], pl[c + 1]))
			a.append_array([pl[k], pl[k + 1], 0.0 if j == 0 else 1.0, fio[i]])
	return (a + relevo).to_byte_array()


static func _montar_na_placa(g: Dictionary, dados: PackedByteArray) -> void:
	var rd := RenderingServer.get_rendering_device()
	if not _programa.has("pipeline"):
		var sh := rd.shader_create_from_spirv((load("res://scripts/capa_viva.glsl") as RDShaderFile).get_spirv())
		_programa["shader"] = sh
		_programa["pipeline"] = rd.compute_pipeline_create(sh)
	var n := COLUNAS * LINHAS
	g["molde"] = rd.storage_buffer_create(dados.size(), dados)
	var zero := PackedByteArray()
	zero.resize(n * 16 * 3)
	g["estado"] = rd.storage_buffer_create(zero.size(), zero)
	g["quadro"] = rd.storage_buffer_create(TAMANHO * 16)
	for t in [["pos", RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT], ["nor", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT]]:
		var f := RDTextureFormat.new()
		f.format = t[1]
		f.width = LARG
		f.height = ALT
		f.usage_bits = RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT
		g[t[0]] = rd.texture_create(f, RDTextureView.new())
	var us: Array[RDUniform] = []
	for i in 5:
		var u := RDUniform.new()
		u.binding = i
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_STORAGE_BUFFER if i < 3 else RenderingDevice.UNIFORM_TYPE_IMAGE
		u.add_id(g[["molde", "estado", "quadro", "pos", "nor"][i]])
		us.append(u)
	g["conjunto"] = rd.uniform_set_create(us, _programa["shader"], 0)
	(g["tp"] as Texture2DRD).texture_rd_rid = g["pos"]
	(g["tn"] as Texture2DRD).texture_rd_rid = g["nor"]
	g["pronta"] = true


static func _trocar_molde(g: Dictionary, dados: PackedByteArray) -> void:
	if g.get("pronta", false):
		RenderingServer.get_rendering_device().buffer_update(g["molde"], 0, dados.size(), dados)


static func _despachar(g: Dictionary, dados: PackedByteArray) -> void:
	if not g.get("pronta", false):
		return
	var rd := RenderingServer.get_rendering_device()
	rd.buffer_update(g["quadro"], 0, dados.size(), dados)
	var cl := rd.compute_list_begin()
	rd.compute_list_bind_compute_pipeline(cl, _programa["pipeline"])
	rd.compute_list_bind_uniform_set(cl, g["conjunto"], 0)
	rd.compute_list_dispatch(cl, 1, 1, 1)
	rd.compute_list_end()


static func _soltar(g: Dictionary) -> void:
	if not g.get("pronta", false):
		return
	g["pronta"] = false
	(g["tp"] as Texture2DRD).texture_rd_rid = RID()
	(g["tn"] as Texture2DRD).texture_rd_rid = RID()
	var rd := RenderingServer.get_rendering_device()
	if rd.uniform_set_is_valid(g["conjunto"]):
		rd.free_rid(g["conjunto"])
	for k in ["molde", "estado", "quadro", "pos", "nor"]:
		rd.free_rid(g[k])


## Ao fechar o jogo.
static func _fechar() -> void:
	if _programa.has("pipeline"):
		RenderingServer.get_rendering_device().free_rid(_programa["shader"])  # leva junto o pipeline e os conjuntos
	_programa = {}


func _notification(o_que: int) -> void:
	if o_que == NOTIFICATION_PREDELETE and not _gpu.is_empty():
		RenderingServer.call_on_render_thread(_soltar.bind(_gpu))
