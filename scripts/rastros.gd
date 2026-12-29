## Marcas no chão: pegadas do jogador (e da montaria) na neve, no sal, na areia, na lama e nas cinzas, que
## afundam e somem aos poucos, material levantando ao correr, e as marcas grandes dos colossos.
## Roda em todo computador (anfitrião e convidados) olhando os bonecos que já estão na cena: nada vai pela rede.
## - O momento do passo vem do osso do pé (Skeleton3D.skeleton_updated, já com o corpo por código e o IK dos
##   pés por cima): a marca nasce quando o pé encosta, no lugar em que encostou. Quem crava as patas no mapa
##   (Carapaçu, patas_vivas.gd) avisa cada toque. Sem nada disso (aranha, montaria), sai uma marca a cada tantos metros.
## - Pegadas pequenas: um MultiMesh só (uma chamada de desenho), em anel: a mais velha dá lugar à nova.
##   A idade é contada no shader (pegada.gdshader); a CPU só escreve quando alguém pisa.
## - Marcas de colosso: uma malha por marca, que segue o relevo.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const PaisagemSonora = preload("res://scripts/paisagem_sonora.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes/base.gd")
const Malhas = preload("res://scripts/vfx_malhas.gd")
const SHADER := preload("res://scripts/pegada.gdshader")
const RELEVO := preload("res://assets/efeitos/fx_pegadas.png")

## Tipos de chão, na ordem do shader (no máximo 8). TERRA só marca com colosso; NEVE_SOLTA é a neve branca que
## o clima junta em cima de qualquer chão (PISO_CLIMA).
enum {NEVE, SAL, LAMA, CINZA, AREIA, TERRA, NEVE_SOLTA}
## Desenhos de fx_pegadas.png.
enum {BOTA, PATA, PE_COLOSSO, FUROS, ARRASTO}

const TIPO_PISO := {"passo_neve": NEVE, "passo_areia": SAL, "passo_lama": LAMA, "passo_cascalho": CINZA}
## O que o clima põe por cima do chão (main.clima.piso_em, se existir): -1 = não guarda marca; "" = vale o bioma.
const PISO_CLIMA := {"neve": NEVE_SOLTA, "lama": LAMA, "queimado": CINZA, "gelo": -1, "poca": -1}
## Quanto a marca dura (s), por tipo de chão. Tem de ser menor que CICLO.
const VIDA := [45.0, 30.0, 40.0, 26.0, 24.0, 60.0, 45.0]
const VIDA_COLOSSO := 75.0
## Volta do relógio do shader (os dados do MultiMesh têm pouca precisão: o tempo não pode crescer sem fim).
const CICLO := 128.0

## Por qualidade: pegadas guardadas, passos do paralaxe, distância em que aparecem, emissores, marcas de colosso.
const NIVEL := {
	"alta": {"pegadas": 900, "passos": 10, "longe": 60.0, "emissores": 8, "grandes": 28, "particulas": 1.0},
	"media": {"pegadas": 500, "passos": 6, "longe": 45.0, "emissores": 6, "grandes": 20, "particulas": 0.7},
	"baixa": {"pegadas": 220, "passos": 0, "longe": 30.0, "emissores": 3, "grandes": 12, "particulas": 0.45},
}
## Tamanho da célula da bota no chão (m): a sola ocupa perto de 2/3 dela.
const BOTA_TAM := Vector2(0.42, 0.58)
## Acima desta velocidade (m/s) o passo levanta material.
const CORRENDO := 5.4

## Colossos: [desenho, tamanho da célula (m) por unidade de escala, passo (m) por unidade de escala, afastamento
## do lado]. O Silêncio flutua e não deixa marca.
const COLOSSOS := {
	"eco": [PE_COLOSSO, Vector2(0.62, 0.78), 0.75, 0.22],
	"arauto": [BOTA, Vector2(0.52, 0.6), 0.75, 0.2],
	"sentinela": [PE_COLOSSO, Vector2(0.64, 0.72), 0.75, 0.29],
	"mae_lodo": [PATA, Vector2(0.45, 0.45), 0.6, 0.25],
	"carapacu": [FUROS, Vector2(0.75, 0.75), 0.4, 0.5],
	"tecelao": [FUROS, Vector2(0.7, 0.7), 0.4, 0.45],
}
## Furo de uma pata cravada (m) e fundura dele (vezes a da pegada).
const FURO_TAM := 1.3
const FURO_FUNDO := 2.4

## Cor do que sobe do chão, por tipo: [torrões, poeira].
const CORES := [
	[Color(0.93, 0.96, 1.0), Color(0.9, 0.95, 1.0, 0.42)],
	[Color(0.9, 0.87, 0.82), Color(0.88, 0.85, 0.8, 0.3)],
	[Color(0.13, 0.1, 0.07), Color(0.0, 0.0, 0.0, 0.0)],
	[Color(0.2, 0.18, 0.17), Color(0.36, 0.33, 0.32, 0.4)],
	[Color(0.86, 0.72, 0.48), Color(0.86, 0.74, 0.54, 0.3)],
	[Color(0.26, 0.2, 0.14), Color(0.5, 0.43, 0.34, 0.35)],
	[Color(0.95, 0.97, 1.0), Color(0.93, 0.96, 1.0, 0.42)],
]

var main
## Para os testes: quantas marcas já nasceram (pequenas e grandes).
var total := 0
var total_grandes := 0
var ultimo_tipo := -1

var _nivel := ""
var _n: Dictionary = NIVEL["alta"]
var _t := 0.0
var _mm: MultiMesh
var _mat: ShaderMaterial
var _mat_grande: ShaderMaterial
var _prox := 0
var _fim := PackedFloat32Array()   # quando cada pegada do anel vence (0 = vazia)
var _varre := 0
var _grandes: Array[MeshInstance3D] = []
var _torroes: Array[CPUParticles3D] = []
var _poeiras: Array[CPUParticles3D] = []
var _prox_p := 0
var _pes := {}                     # id do boneco -> Pes
var _procura := 0.0


## O que se sabe dos pés de um boneco.
class Pes extends RefCounted:
	var quem: Node3D
	var sk: Skeleton3D
	var ossos: Array = []        # por pé: [tornozelo, ponta ou -1]
	var colosso := ""
	var s := 1.0                 # tamanho perto do jogador (1,85 m)
	var baixo := [INF, INF]      # altura mais baixa de cada pé há pouco (o nível do pé apoiado)
	var no_ar := [true, true]
	var h_ant := [INF, INF]
	var ultima := [Vector3.INF, Vector3.INF]
	var desde := 0.0             # metros andados desde a última marca
	var pos := Vector3.INF
	var vel := 0.0
	var lado := 0
	var cb: Callable
	var patas: Node              # patas_vivas.gd ou pes_vivos.gd: avisa cada toque
	var pancada := -9.0          # quando soou a última pancada, o último toque leve e a última poeira das patas
	var toque := -9.0
	var poeira := -9.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_mat = _material(false)
	_mat_grande = _material(true)
	var pm := PlaneMesh.new()
	pm.size = Vector2.ONE
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = pm
	var mi := MultiMeshInstance3D.new()
	mi.name = "Pegadas"
	mi.multimesh = _mm
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2000, -200, -2000), Vector3(4000, 400, 4000))
	add_child(mi)
	_aplicar_nivel()


func _exit_tree() -> void:
	for k in _pes.keys():
		_soltar(k)


func _material(grande: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.render_priority = -20 if grande else -19  # embaixo dos avisos e efeitos no chão
	var chao := ChaoScript.material()
	m.set_shader_parameter("relevo", _relevo())
	for par in [["t_neve", "gelo"], ["t_sal", "salinas"], ["t_lama", "charco"], ["t_cinza", "cinzas"]]:
		m.set_shader_parameter(par[0], chao.get_shader_parameter("t%d" % ChaoScript.CAMADAS.find(par[1])))
	m.set_shader_parameter("escala", 1.0 / ChaoScript.METROS)
	m.set_shader_parameter("ciclo", CICLO)
	m.set_shader_parameter("grande", grande)
	m.set_shader_parameter("puxa", 0.16 if grande else 0.05)
	return m


## O desenho com mipmaps feitos aqui: os .import não vão para o repositório e o padrão da Godot não os cria
## (sem eles as pegadas cintilam de longe).
static var _relevo_tex: ImageTexture
static func _relevo() -> Texture2D:
	if _relevo_tex == null:
		var img := RELEVO.get_image()
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		_relevo_tex = ImageTexture.create_from_image(img)
	return _relevo_tex


## Segue a Qualidade gráfica (muda na hora quando o jogador troca nas Opções).
func _aplicar_nivel() -> void:
	var q := Qualidade.atual()
	if q == _nivel:
		return
	_nivel = q
	_n = NIVEL[q]
	_mm.instance_count = 0
	_mm.instance_count = int(_n["pegadas"])
	_fim.resize(int(_n["pegadas"]))
	for i in _fim.size():
		_vazia(i)
	_prox = 0
	_varre = 0
	for m in [_mat, _mat_grande]:
		m.set_shader_parameter("passos", int(_n["passos"]))
	_mat.set_shader_parameter("longe", float(_n["longe"]))
	_mat_grande.set_shader_parameter("longe", float(_n["longe"]) * 2.0)
	for p in _torroes + _poeiras:
		p.queue_free()
	_torroes.clear()
	_poeiras.clear()
	_prox_p = 0
	for i in int(_n["emissores"]):
		_torroes.append(emissor(false, float(_n["particulas"])))
		_poeiras.append(emissor(true, float(_n["particulas"])))
		add_child(_torroes[-1])
		add_child(_poeiras[-1])


func _vazia(i: int) -> void:
	_fim[i] = 0.0
	_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), Vector3(0, -150, 0)))
	_mm.set_instance_custom_data(i, Color(0, 0, 0, 0))


func _process(delta: float) -> void:
	if main == null:
		return
	_t += delta
	var agora := fmod(_t, CICLO) / CICLO
	_mat.set_shader_parameter("agora", agora)
	_mat_grande.set_shader_parameter("agora", agora)
	# apaga as vencidas aos poucos (antes que o relógio do shader dê a volta e elas reapareçam)
	for k in 12:
		_varre = (_varre + 1) % _fim.size()
		if _fim[_varre] > 0.0 and _fim[_varre] < _t:
			_vazia(_varre)
	while not _grandes.is_empty() and float(_grandes[0].get_meta("fim")) < _t:
		_grandes.pop_front().queue_free()
	_procura -= delta
	if _procura <= 0.0:
		_procura = 0.4
		_aplicar_nivel()
		_procurar()
	for id in _pes.keys():
		var p: Pes = _pes[id]
		if not is_instance_valid(p.quem) or not p.quem.is_inside_tree():
			_soltar(id)
			continue
		_andar(p, delta)


# ---------------------------------------------------------------- quem pisa

func _procurar() -> void:
	for j in get_tree().get_nodes_in_group("players"):
		_seguir(j, "")
	for e in Util.inimigos_a_vista(main):
		if e.get("is_colossus") == true and COLOSSOS.has(String(e.kind)):
			_seguir(e, String(e.kind))


func _seguir(quem: Node3D, colosso: String) -> void:
	var id := quem.get_instance_id()
	var modelo = quem.get("modelo")
	var p: Pes = _pes.get(id)
	if p != null:
		# trocou de corpo (armadura, ofício, personagem)? pega o esqueleto novo
		if p.sk == null or (is_instance_valid(p.sk) and p.sk.is_inside_tree()):
			return
		_soltar(id)
	p = Pes.new()
	p.quem = quem
	p.colosso = colosso
	if colosso != "":
		p.s = float(quem.KINDS[colosso]["escala"])
	_pes[id] = p
	if not (modelo is Node3D):
		return
	if modelo.get("patas") != null:
		p.patas = modelo.patas
		p.cb = (_pe if p.patas.has_method("aponta") else _pata).bind(id)
		p.patas.pisou.connect(p.cb)
		return
	var pares := [["LeftFoot", "LeftToeBase"], ["RightFoot", "RightToeBase"]] if colosso == "" else [["pe_e", ""], ["pe_d", ""]]
	for sk in (modelo as Node3D).find_children("*", "Skeleton3D", true, false):
		var ossos := []
		for par in pares:
			var a := _osso(sk, par[0])
			if a >= 0:
				ossos.append([a, _osso(sk, par[1]) if par[1] != "" else -1])
		if ossos.size() == 2:
			p.sk = sk
			p.ossos = ossos
			p.cb = _pisar.bind(id)
			# depois de todos os modificadores: é a pose que aparece na tela
			sk.skeleton_updated.connect(p.cb)
			return


func _osso(sk: Skeleton3D, nome: String) -> int:
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with(nome):
			return i
	return -1


func _soltar(id: int) -> void:
	var p: Pes = _pes[id]
	if p.sk != null and is_instance_valid(p.sk) and p.sk.skeleton_updated.is_connected(p.cb):
		p.sk.skeleton_updated.disconnect(p.cb)
	if p.patas != null and is_instance_valid(p.patas) and p.patas.pisou.is_connected(p.cb):
		p.patas.pisou.disconnect(p.cb)
	_pes.erase(id)


## Pode marcar agora? (vivo, no chão, perto de quem olha)
func _vale(p: Pes) -> bool:
	var q := p.quem
	if not q.is_visible_in_tree():
		return false
	if p.colosso == "":
		if q.dead or q.mist_left > 0.0:
			return false
		if q.corpo != null and is_instance_valid(q.corpo) and q.corpo.rolando > 0.0:
			return false
	elif float(q.health) <= 0.0:
		return false
	var cam := get_viewport().get_camera_3d()
	var longe := float(_n["longe"]) * (2.0 if p.colosso != "" else 1.0)
	if cam != null and cam.global_position.distance_to(q.global_position) > longe + 10.0:
		return false
	return absf(q.global_position.y - float(main.altura(q.global_position))) < 0.6 or _ponte(p, q.global_position) != null


## A ponte de magia (ponte_magica.gd) em que este colosso está pisando em `pos`, ou null.
func _ponte(p: Pes, pos: Vector3) -> Node3D:
	var ponte = p.quem.get("_ponte") if p.colosso != "" else null
	return ponte if ponte != null and is_instance_valid(ponte) and ponte.altura_em(pos) > float(main.altura(pos)) else null


## Velocidade e metros andados. Sem pés no esqueleto (ou se o passo se perdeu num quadro lento),
## a marca sai pela distância.
func _andar(p: Pes, delta: float) -> void:
	var pos := p.quem.global_position
	if p.pos == Vector3.INF:
		p.pos = pos
		return
	var d := Util.flat_dist(pos, p.pos)
	p.pos = pos
	if d > 4.0:
		p.desde = 0.0
		return  # teletransporte
	if delta > 0.0:
		p.vel = lerpf(p.vel, d / delta, minf(1.0, delta * 10.0))
	p.desde += d
	if p.patas != null:
		return
	var montado: bool = p.colosso == "" and p.quem.montado
	var passo := 2.6 * p.s
	if montado:
		if main.montarias.voando(p.quem.peer_id):
			return
		passo = 0.75
	elif p.sk == null:
		passo = 0.8 if p.colosso == "" else float(COLOSSOS[p.colosso][2]) * p.s
	if p.desde < passo:
		return
	p.desde = 0.0
	if not _vale(p):
		return
	p.lado = 1 - p.lado
	var frente := _frente(p)
	var l := -1.0 if p.lado == 0 else 1.0
	var dir := Vector3(-frente.z, 0, frente.x)
	if montado:
		# a montaria: pata da frente de um lado com a de trás do outro
		for f in [1.0, -1.0]:
			_marcar(p, pos + dir * 0.32 * l * f + frente * 0.5 * f, frente, p.lado if f > 0.0 else 1 - p.lado, PATA)
	elif p.colosso == "":
		_marcar(p, pos + dir * 0.13 * l, frente, p.lado, BOTA)
	else:
		_marcar(p, pos + dir * float(COLOSSOS[p.colosso][3]) * p.s * l, frente, p.lado, int(COLOSSOS[p.colosso][0]))


func _frente(p: Pes) -> Vector3:
	var v = p.quem.get("visual")
	var f: Vector3 = -(v as Node3D).global_basis.z if v is Node3D else Vector3.FORWARD
	f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## O esqueleto acabou de montar a pose: algum pé encostou?
func _pisar(id: int) -> void:
	var p: Pes = _pes.get(id)
	if p == null or not is_instance_valid(p.quem) or not p.sk.is_inside_tree():
		return
	if p.colosso == "" and p.quem.montado:
		return
	var dt := get_process_delta_time()
	var vale := -1
	for i in 2:
		var g := p.sk.global_transform
		var torn: Vector3 = g * p.sk.get_bone_global_pose(p.ossos[i][0]).origin
		var ponta := torn
		if int(p.ossos[i][1]) >= 0:
			ponta = g * p.sk.get_bone_global_pose(p.ossos[i][1]).origin
		# altura sobre o corpo ou sobre o chão embaixo do pé (com o IK o pé acompanha a ladeira): a menor
		var h := minf(ponta.y - p.quem.global_position.y, ponta.y - float(main.altura(ponta)))
		p.baixo[i] = minf(float(p.baixo[i]) + dt * (0.12 if p.colosso == "" else 0.04 * p.s), h)
		var sobe := h - float(p.baixo[i])
		var parou := h >= float(p.h_ant[i])  # desceu e não desce mais: apoiou, mesmo um pouco acima do normal
		p.h_ant[i] = h
		if sobe > (0.07 if p.colosso == "" else 0.035) * p.s:
			p.no_ar[i] = true
		elif p.no_ar[i] and (parou or sobe < (0.03 if p.colosso == "" else 0.015) * p.s):
			p.no_ar[i] = false
			if p.ultima[i] != Vector3.INF and Util.flat_dist(ponta, p.ultima[i]) < 0.5 * p.s:
				continue  # mexeu o pé no lugar
			if vale < 0:
				vale = 1 if _vale(p) else 0
			if vale == 0:
				continue
			p.ultima[i] = ponta
			p.desde = 0.0
			var frente := _frente(p)
			var onde := ponta
			if p.colosso == "":
				var f2 := Vector3(ponta.x - torn.x, 0, ponta.z - torn.z)
				if f2.length() > 0.03 and f2.normalized().dot(frente) > 0.3:
					frente = f2.normalized()
				onde = torn.lerp(ponta, 0.6)
			_marcar(p, onde, frente, i, BOTA if p.colosso == "" else int(COLOSSOS[p.colosso][0]))


## Uma pata cravou: cada ponta fura o chão no lugar dela. São seis, quase sempre aos trios, e no trote de quem vira depressa
## passam de quinze por segundo: a pancada funda sai uma vez por trio, as outras só estalam, e a poeira tem descanso.
func _pata(onde: Vector3, qual: int, id: int) -> void:
	var p: Pes = _pes.get(id)
	if p == null or not is_instance_valid(p.quem) or not _vale(p):
		return
	var forte := _t - p.pancada > 0.55
	if forte:
		p.pancada = _t
		VfxGolpes.passo(main, p.colosso, onde)
	elif _t - p.toque > 0.09:
		p.toque = _t
		VfxGolpes.toque(main, p.colosso, onde)
	var ponte := _ponte(p, onde)
	if ponte != null:
		ponte.pisada(onde, 1.0 if forte else 0.5)  # na laje não fica marca: ela acende
		return
	var tipo := tipo_em(onde, true)
	if tipo < 0:
		return
	ultimo_tipo = tipo
	_marca(onde, Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU), qual % 2, ARRASTO, tipo, Vector2.ONE * FURO_TAM * randf_range(0.88, 1.12), FURO_FUNDO)
	if _t - p.poeira > 0.1 or p.vel > 0.5 and qual % 3 == 0:
		p.poeira = _t
		_levantar(onde, _frente(p), tipo, 2.4, 0.7)


## Um pé de colosso (pes_vivos.gd) ou uma pata da fera (quatro_patas.gd) pousou. Virando depressa ele troca os pés sem parar: a pancada funda tem
## descanso, a marca não.
func _pe(onde: Vector3, qual: int, id: int) -> void:
	var p: Pes = _pes.get(id)
	if p == null or not is_instance_valid(p.quem) or not _vale(p):
		return
	var forte := _t - p.pancada > 0.45
	if forte:
		p.pancada = _t
	else:
		VfxGolpes.toque(main, p.colosso, onde)
	_marcar(p, onde, p.patas.aponta(qual), qual % 2, int(COLOSSOS[p.colosso][0]), forte)


# ---------------------------------------------------------------- o chão

## Tipo de chão que guarda marca neste ponto, ou -1 (pedra, grama, madeira, água, estrada calçada ou de gelo).
func tipo_em(pos: Vector3, colosso: bool = false) -> int:
	var no_chao := Vector3(pos.x, main.altura(pos), pos.z)
	var piso: String = PaisagemSonora.piso(main, no_chao)
	if piso == "passo_agua":
		return -1
	var clima = main.get("clima")
	if clima != null and clima.has_method("piso_em"):
		var coberto := String(clima.piso_em(no_chao))
		if PISO_CLIMA.has(coberto):
			return int(PISO_CLIMA[coberto])
	if not colosso and float(main._peso_trilha(no_chao)) > 0.5:
		return -1
	if main.relevo != null and float(main.relevo.areia(no_chao)) > 0.5:
		return AREIA
	if TIPO_PISO.has(piso):
		return int(TIPO_PISO[piso])
	return TERRA if colosso else -1


func _marcar(p: Pes, pos: Vector3, frente: Vector3, lado: int, desenho: int, forte: bool = true) -> void:
	var colosso := p.colosso != ""
	if colosso:
		if forte:
			VfxGolpes.passo(main, p.colosso, pos)
		var ponte := _ponte(p, pos)
		if ponte != null:
			ponte.pisada(pos)  # na laje não fica marca: ela acende
			return
	var tipo := tipo_em(pos, colosso)
	if tipo < 0:
		return
	ultimo_tipo = tipo
	var correndo := smoothstep(CORRENDO, 7.0, p.vel)
	if colosso:
		_marca_grande(pos, frente, lado, desenho, tipo, (COLOSSOS[p.colosso][1] as Vector2) * p.s)
		_levantar(pos, frente, tipo, p.s, 0.8)
		return
	var tam := BOTA_TAM if desenho == BOTA else Vector2(0.48, 0.52)
	_marca(pos, frente, lado, desenho, tipo, tam * randf_range(0.96, 1.04), lerpf(0.85, 1.0, correndo))
	if correndo > 0.0:
		_levantar(pos, frente, tipo, 1.0, correndo)


## Plano do triângulo do chão neste ponto (a malha do chão é a grade do relevo, cortada na mesma diagonal
## de main._montar_chao): devolve [altura, normal].
func _plano(pos: Vector3) -> Array:
	var r = main.relevo
	var passo: float = r.PASSO
	var x0 := floorf(pos.x / passo) * passo
	var z0 := floorf(pos.z / passo) * passo
	var fx := (pos.x - x0) / passo
	var fz := (pos.z - z0) / passo
	var b: float = r.altura(Vector3(x0 + passo, 0, z0))
	var c: float = r.altura(Vector3(x0, 0, z0 + passo))
	var dx: float
	var dz: float
	var y: float
	if fx + fz <= 1.0:
		var a: float = r.altura(Vector3(x0, 0, z0))
		dx = b - a
		dz = c - a
		y = a + dx * fx + dz * fz
	else:
		var d: float = r.altura(Vector3(x0 + passo, 0, z0 + passo))
		dx = d - c
		dz = d - b
		y = d - dx * (1.0 - fx) - dz * (1.0 - fz)
	return [y, Vector3(-dx, passo, -dz).normalized()]


func _dados(vida: float, tipo: int, desenho: int, lado: int, forca: float) -> Color:
	return Color(fmod(_t, CICLO) / CICLO, vida, tipo + 8 * desenho, forca if lado == 1 else -forca)


func _marca(pos: Vector3, frente: Vector3, lado: int, desenho: int, tipo: int, tam: Vector2, forca: float) -> void:
	var pl := _plano(pos)
	var n: Vector3 = pl[1]
	var z := -(frente - n * frente.dot(n)).normalized()
	var x := n.cross(z)
	var vida: float = VIDA[tipo] * randf_range(0.9, 1.1)
	_mm.set_instance_transform(_prox, Transform3D(Basis(x * tam.x, n, z * tam.y), Vector3(pos.x, float(pl[0]) + 0.01, pos.z)))
	_mm.set_instance_custom_data(_prox, _dados(vida, tipo, desenho, lado, forca))
	_fim[_prox] = _t + vida
	_prox = (_prox + 1) % _fim.size()
	total += 1


## Marca grande: grade que segue o relevo, virada para a frente do colosso.
func _marca_grande(pos: Vector3, frente: Vector3, lado: int, desenho: int, tipo: int, tam: Vector2) -> void:
	var base := Basis(Vector3(-frente.z, 0, frente.x), Vector3.UP, -frente)
	var y0 := float(_plano(pos)[0])
	# na estrada a pista fica um pouco acima do relevo (estrada.gd ELEVA + abaulado)
	var sobe := 0.03 + 0.03 * clampf(float(main._peso_trilha(Vector3(pos.x, y0, pos.z))) * 1.5, 0.0, 1.0)
	var n := 6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in n + 1:
		for i in n + 1:
			var uv := Vector2(float(i) / n, float(j) / n)
			var l := Vector3(uv.x - 0.5, 0, uv.y - 0.5)
			var w := pos + base * Vector3(l.x * tam.x, 0, l.z * tam.y)
			var pl := _plano(w)
			var nm: Vector3 = base.inverse() * (pl[1] as Vector3)
			st.set_uv(uv)
			# a malha tem lado 1 e a escala entra no nó: a normal vai com a escala desfeita
			st.set_normal(Vector3(nm.x * tam.x, nm.y, nm.z * tam.y).normalized())
			st.add_vertex(Vector3(l.x, float(pl[0]) - y0 + sobe, l.z))
	for j in n:
		for i in n:
			var k := j * (n + 1) + i
			for v in [k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1]:
				st.add_index(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mat_grande
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = Transform3D(Basis(base.x * tam.x, base.y, base.z * tam.y), Vector3(pos.x, y0, pos.z))
	var c := _dados(VIDA_COLOSSO, tipo, desenho, lado, 1.0)
	mi.set_instance_shader_parameter("dados", Vector4(c.r, c.g, c.b, c.a))
	mi.set_meta("fim", _t + VIDA_COLOSSO)
	add_child(mi)
	_grandes.append(mi)
	if _grandes.size() > int(_n["grandes"]):
		_grandes.pop_front().queue_free()
	total_grandes += 1


# ---------------------------------------------------------------- o que sobe do chão

## Emissor que fica pronto e é disparado de novo a cada passo (sem criar nó por passo): o pó é o tufo que recebe a luz da
## cena (vfx/po_solto.gdshader) e os torrões são pedrinhas de verdade. `quanto`: parte das partículas (qualidade).
static func emissor(poeira: bool, quanto: float = 1.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.local_coords = false
	p.explosiveness = 0.95
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.angle_min = -180.0
	p.angle_max = 180.0
	var some := Gradient.new()
	var cresce := Curve.new()
	cresce.max_value = 2.0
	if poeira:
		p.amount = maxi(1, int(round(5 * quanto)))
		p.lifetime = 0.9
		p.lifetime_randomness = 0.3
		p.gravity = Vector3(0, -0.35, 0)
		p.damping_min = 1.2
		p.damping_max = 2.0
		p.anim_speed_min = 1.0
		p.anim_speed_max = 1.0
		p.mesh = Malhas.tufo(0.85)
		some.set_color(0, Color(1, 1, 1, 0.95))
		cresce.add_point(Vector2(0, 0.45))
		cresce.add_point(Vector2(1, 1.5))
	else:
		p.amount = maxi(2, int(round(12 * quanto)))
		p.lifetime = 0.55
		p.gravity = Vector3(0, -9.0, 0)
		p.mesh = _torrao()
		p.particle_flag_rotate_y = true
		p.angular_velocity_min = -400.0
		p.angular_velocity_max = 400.0
		some.set_color(0, Color.WHITE)
		some.add_point(0.8, Color.WHITE)
		cresce.add_point(Vector2(0, 1.0))
		cresce.add_point(Vector2(0.75, 0.9))
		cresce.add_point(Vector2(1, 0.0))
	some.set_color(some.get_point_count() - 1, Color(1, 1, 1, 0.0 if poeira else 1.0))
	p.color_ramp = some
	p.scale_amount_curve = cresce
	return p


## Torrão de terra ou de neve: caco torto de oito faces, fosco, da cor do chão.
static var _malha_torrao: ArrayMesh
static func _torrao() -> Mesh:
	if _malha_torrao == null:
		var alto := Vector3(0.008, 0.03, -0.006)
		var baixo := Vector3(-0.007, -0.026, 0.008)
		var roda := [Vector3(0.042, 0.006, 0.012), Vector3(-0.004, -0.007, 0.038), Vector3(-0.036, 0.009, -0.007), Vector3(0.01, -0.004, -0.043)]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 4:
			for f in [[alto, roda[(k + 1) % 4], roda[k]], [baixo, roda[k], roda[(k + 1) % 4]]]:
				st.set_normal((f[2] - f[0]).cross(f[1] - f[0]).normalized())
				for v in f:
					st.add_vertex(v)
		_malha_torrao = st.commit()
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.0
		m.metallic_specular = 0.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_malha_torrao.surface_set_material(0, m)
	return _malha_torrao


## Solta os dois emissores num passo em `pos` (o chão). `s`: tamanho de quem pisa (1 = gente); `forca` 0 a 1.
static func dispara(torroes: CPUParticles3D, po: CPUParticles3D, tipo: int, pos: Vector3, frente: Vector3, s: float, forca: float) -> void:
	for par in [[torroes, CORES[tipo][0], 3.2, 45.0], [po, CORES[tipo][1], 1.0, 60.0]]:
		var p: CPUParticles3D = par[0]
		var cor: Color = par[1]
		if cor.a <= 0.0:
			continue
		var k := sqrt(s)
		p.global_position = pos + Vector3(0, 0.06 * s, 0)
		# o pé empurra o chão para trás e para cima
		p.direction = (Vector3.UP * 1.1 - frente * (0.9 if s <= 1.0 else 0.0)).normalized()
		p.spread = float(par[3]) if s <= 1.0 else 85.0
		p.emission_sphere_radius = 0.07 if s <= 1.0 else 0.3 * s
		p.initial_velocity_min = float(par[2]) * 0.4 * forca * k
		p.initial_velocity_max = float(par[2]) * forca * k
		p.scale_amount_min = 0.6 * (1.0 if s <= 1.0 else s)
		p.scale_amount_max = 1.3 * (1.0 if s <= 1.0 else s)
		p.color = Color(cor, cor.a * lerpf(0.5, 1.0, forca))
		p.restart()


func _levantar(pos: Vector3, frente: Vector3, tipo: int, s: float, forca: float) -> void:
	if _torroes.is_empty():
		return
	_prox_p = (_prox_p + 1) % _torroes.size()
	dispara(_torroes[_prox_p], _poeiras[_prox_p], tipo, Vector3(pos.x, float(_plano(pos)[0]), pos.z), frente, s, forca)
