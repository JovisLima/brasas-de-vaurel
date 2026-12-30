## O fim das Fendas Profundas, na arena do quinto andar: a porta que não abre, o barqueiro que espera diante dela depois que o
## chefe cai e a cena curta que liga com "Sob a Névoa". Atrás da porta toca o sino que se ouve desde o primeiro andar.
## O arco tem cinco vagas, uma por pedaço do sino antigo (pistas.gd): cada jogador vê acesas as que ele já tem na conta.
## Erguido e desmontado com o andar (fendas_profundas.gd). É o mesmo em toda máquina, sem nada pela rede.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Dialogos = preload("res://scripts/dialogos.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const VfxFundo = preload("res://scripts/vfx_mundo/fundo.gd")

const ALTO := 11.5
## Medidas do modelo (fração da altura): centro e raio do arco, por onde andam as vagas.
const ARCO_Y := 0.585
const ARCO_R := 0.352
const ARCO_Z := 0.084
const VAGAS := [150.0, 120.0, 90.0, 60.0, 30.0]
const LONGE := 240.0  # até onde a câmera enxerga durante a cena
const COR := Color(1.0, 0.4, 0.26)
const COR_SINO := Color(1.0, 0.78, 0.46)

var main
var barqueiro: Node3D
var _modelo: Node3D
var _vagas: Array = []  # {no, luz, id}
var _fresta: StandardMaterial3D
var _luz: OmniLight3D
var _t := 0.0
var _forca := 0.0  # o quanto a badalada ainda acende a fresta
var _tomada := -1
var _novos: Array = []  # pedaços que acabaram de entrar na conta e esperam a câmera
var _espera := 0.0


## A porta em pé no chão da arena, de frente para o meio dela.
static func erguer(quem_e_o_main, pos: Vector3, giro: float) -> Node3D:
	var f: Node3D = load("res://scripts/fim_do_fundo.gd").new()
	f.main = quem_e_o_main
	f.name = "PortaDoFundo"
	quem_e_o_main.add_child(f)
	f.global_position = pos
	f.rotation.y = giro
	return f


func _ready() -> void:
	Tripo.peca(self, "fun_porta_grande", ALTO, Vector3.ZERO, -PI / 2.0, 0)  # a frente do arquivo é +X
	var corpo := StaticBody3D.new()
	add_child(corpo)
	var forma := BoxShape3D.new()
	forma.size = Vector3(ALTO * 0.92, 8.0, 2.4)
	Util.collider(corpo, forma, Vector3(0, 4, -0.2))
	_por_fresta()
	for i in VAGAS.size():
		_por_vaga(i)
	barqueiro = Node3D.new()
	barqueiro.position = Vector3(-1.7, 0, 3.7)
	barqueiro.rotation.y = PI  # os personagens olham para -Z; ele fica de costas para a porta
	add_child(barqueiro)
	_modelo = Tripo.personagem(barqueiro, "npc_barqueiro", 1.8)
	Modelos.tocar(_modelo, "idle")
	Tripo.peca(barqueiro, "fun_lanterna", 1.05, Vector3(-0.85, 0, -0.15), 0.4, 0)
	var l := OmniLight3D.new()
	l.light_color = COR_SINO
	l.light_energy = 2.6
	l.omni_range = 6.5
	l.position = Vector3(-0.85, 0.95, -0.35)
	barqueiro.add_child(l)
	acender()


## A luz que vaza entre as duas folhas.
func _por_fresta() -> void:
	_fresta = StandardMaterial3D.new()
	_fresta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_fresta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_fresta.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_fresta.disable_fog = true
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.5, 0.58, 1.0])
	g.colors = PackedColorArray([Color.BLACK, Color(0.16, 0.03, 0.015), Color(1.0, 0.56, 0.34), Color(0.16, 0.03, 0.015), Color.BLACK])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	_fresta.albedo_texture = tex
	var q := QuadMesh.new()
	q.size = Vector2(0.9, ALTO * 0.84)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _fresta
	mi.position = Vector3(0, ALTO * 0.43, 0.34)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_luz = OmniLight3D.new()
	_luz.light_color = COR
	_luz.omni_range = 12.0
	_luz.position = Vector3(0, ALTO * 0.42, 2.4)
	add_child(_luz)
	# uma luz fria devolve o verde do bronze, que o vermelho do quinto andar apagava
	var fria := OmniLight3D.new()
	fria.light_color = Color(0.5, 0.86, 0.95)
	fria.light_energy = 2.4
	fria.omni_range = 9.0
	fria.position = Vector3(0, ALTO * 0.62, 4.2)
	add_child(fria)


## Uma vaga do arco: o buraco escuro com aro de bronze e, para quem já o achou, o pedaço do sino dentro.
func _por_vaga(i: int) -> void:
	var a := deg_to_rad(VAGAS[i])
	var no := Node3D.new()
	no.position = Vector3(cos(a) * ARCO_R, ARCO_Y + sin(a) * ARCO_R, ARCO_Z) * ALTO
	add_child(no)
	var fundo := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.56
	disco.bottom_radius = 0.56
	disco.height = 0.06
	disco.radial_segments = 24
	disco.rings = 1
	fundo.mesh = disco
	fundo.rotation.x = PI / 2.0
	fundo.material_override = _tinta(Color(0.05, 0.06, 0.065), 0.0)
	no.add_child(fundo)
	var aro := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.5
	t.outer_radius = 0.68
	t.rings = 28
	t.ring_segments = 8
	aro.mesh = t
	aro.rotation.x = PI / 2.0
	aro.material_override = _tinta(Color(0.27, 0.31, 0.26), 0.35)
	no.add_child(aro)
	var pedaco := Tripo.peca(no, "fun_pedaco", 0.72, Vector3(0, -0.36, 0.14), 0.0, 0)
	var luz := OmniLight3D.new()
	luz.light_color = COR_SINO
	luz.light_energy = 1.6
	luz.omni_range = 2.6
	luz.position = Vector3(0, 0, 0.8)
	pedaco.add_child(luz)
	_vagas.append({"no": no, "pedaco": pedaco, "id": main.pistas.PEDACOS.values()[i]})


func _tinta(cor: Color, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.metallic = metal
	m.roughness = 0.75
	return m


## As vagas dos pedaços que esta conta já tem.
func acender() -> void:
	var meus: Array = main.pistas.meus_pedacos()
	for v in _vagas:
		v["pedaco"].visible = v["id"] in meus


## O pedaço `id` acabou de entrar na conta: a câmera sobe até o arco, que a tela do jogo não alcança, e ele entra na vaga.
func encaixar(id: String) -> void:
	_novos.append(id)
	_espera = 0.6


func _mostrar_novo() -> void:
	var id: String = _novos[0]
	for v in _vagas:
		if v["id"] == id:
			v["pedaco"].visible = false
			main.fechar_telas()
			filmar([_olhar_o_arco(4.6, "\"%s\"" % main.pistas.frase())], acender)
			if main.cenas.ativo:
				Festa.encaixe(main, to_global(Vector3(0, 3.0, 5.0)), v["no"].global_position + global_basis.z * 0.3, COR_SINO)
				get_tree().create_timer(0.6).timeout.connect(acender)
	_novos.clear()


## O sino atrás da porta: a fresta acende, a porta treme e solta pó.
func badalar(volume: float) -> void:
	_forca = 1.0
	Fx.play_colosso("sino_fundo", to_global(Vector3(0, 5, -4)), volume, 0.0)
	Fx.shake(0.14)
	for x in [-3.2, 0.0, 3.2]:
		M.poeira(main, to_global(Vector3(x, 0.1, 1.6)), 1.5, VfxFundo.BRONZE, {"qtd": 7, "alfa": 0.4, "sobe": 0.7, "calor": 0.0, "dura": 1.6})


func _process(delta: float) -> void:
	_t += delta
	_forca = maxf(0.0, _forca - delta / 3.5)
	var pulsa := 0.42 + 0.1 * sin(_t * 1.1) + 0.9 * _forca * (0.75 + 0.25 * sin(_t * 17.0))
	_fresta.albedo_color = Color(pulsa, pulsa, pulsa)
	_luz.light_energy = 2.2 * pulsa
	if not _novos.is_empty() and not main.cenas.ativo:
		_espera -= delta
		if _espera <= 0.0:
			_mostrar_novo()
	if barqueiro.visible and is_instance_valid(main.player) and not main.cenas.ativo:
		# acompanha com o corpo quem chega perto
		var d := to_local(main.player.global_position) - barqueiro.position
		if Vector2(d.x, d.z).length() < 7.0:
			barqueiro.rotation.y = lerp_angle(barqueiro.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-3.0 * delta))
	if not main.cenas.ativo or main.cenas.tipo != "fundo":
		_tomada = -1
	elif _tomada != main.cenas._i:
		_tomada = main.cenas._i
		if _tomadas.size() > 1 and String(_tomadas[_tomada][5]) == Dialogos.FUNDO_CENA[1]:
			badalar(2.0)


# ---------------------------------------------------------------- a cena

var _tomadas: Array = []


## Passa `lista` em cenas.gd. O mundo de cima fica fora da vista: olhando para o alto, o mar de névoa apareceria por baixo.
func filmar(lista: Array, ao_fim := Callable()) -> void:
	_tomadas = lista
	var cam: Camera3D = main.camera
	var longe := cam.far
	cam.far = LONGE
	main.cenas.tocar("fundo", func() -> void:
		cam.far = longe
		if ao_fim.is_valid():
			ao_fim.call())


func tomadas() -> Array:
	return _tomadas


func _olhar_o_arco(dura: float, frase: String) -> Array:
	var o := global_position
	var n := global_basis.z
	return [o + n * 13.0 + Vector3.UP * 9.6, o + n * 14.5 + Vector3.UP * 8.4, o + Vector3.UP * 8.6, o + Vector3.UP * 7.6, dura, frase]


## O chefe caiu. Quem já viu a cena inteira nesta conta vê só a porta.
func cena() -> void:
	filmar(_cena())


func _cena() -> Array:
	var o := global_position
	var n := global_basis.z
	var l := global_basis.x
	var cima := Vector3.UP
	var b := barqueiro.global_position
	var falta: int = VAGAS.size() - main.pistas.meus_pedacos().size()
	var fecho := Dialogos.FUNDO_PORTA_CHEIA if falta <= 0 else Dialogos.FUNDO_PORTA
	var porta := [o + n * 7.8 - l * 3.4 + cima * 1.5, o + n * 6.8 - l * 2.6 + cima * 2.1, o + cima * 5.2, o + cima * 6.6, 4.8, Dialogos.FUNDO_CENA[1]]
	var arco := [o + n * 12.0 + cima * 9.0, o + n * 20.0 + cima * 6.0, o + cima * 8.6, o + cima * 5.2, 6.0, fecho]
	if bool(Save.account.get("viu_porta_funda", false)):
		return [porta, arco]
	Save.account["viu_porta_funda"] = true
	Save.save_account()
	# de cima, como no mapa: a arena pequena pendurada sobre a cidade e a Ferida
	var meio := o + n * 14.0
	return [
		[o + n * 23.0 + cima * 7.4, o + n * 16.0 + cima * 4.4, o + cima * 4.6, o + cima * 5.0, 4.8, Dialogos.FUNDO_CENA[0]],
		porta,
		[b + n * 3.6 - l * 0.2 + cima * 1.65, b + n * 2.9 - l * 0.4 + cima * 1.7, b + l * 0.35 + cima * 1.25, b + l * 0.3 + cima * 1.3, 5.2, Dialogos.FUNDO_CENA[2]],
		[b - n * 2.2 + l * 1.25 + cima * 2.1, b - n * 1.9 + l * 1.0 + cima * 2.2, meio + cima * 0.6, meio + cima * 0.6, 5.6, Dialogos.FUNDO_CENA[3]],
		[meio + Vector3(0, 17.0, 19.0), meio + Vector3(0, 34.0, 37.0), meio, meio - cima * 5.0, 6.4, Dialogos.FUNDO_CENA[4]],
		arco,
	]


# ---------------------------------------------------------------- depois da cena

## Só na tela de quem perguntou.
func conversar() -> void:
	var op: Array = []
	for par in Dialogos.FUNDO_CONVERSA:
		op.append(main._opt(par[0], true, _responder.bind(par[1])))
	op.append(main._opt("Até a próxima", true, Callable()))
	main.menu.open("Barqueiro", "\"%s\"" % Dialogos.FUNDO_OI, op)


func _responder(texto: String) -> void:
	main.menu.open("Barqueiro", "\"%s\"" % texto, [main._opt("Perguntar outra coisa", true, conversar), main._opt("Até a próxima", true, Callable())])


func ler() -> void:
	filmar([_olhar_o_arco(3.0, "")], _ler)


func _ler() -> void:
	main.menu.open("A porta do fundo", "Duas folhas de bronze, com um sino em relevo partido ao meio pela fresta. Não há fechadura nem argola. No arco, cinco vagas.\n\n%s" % main.pistas.lista(), [main._opt("Afastar-se", true, Callable())])
