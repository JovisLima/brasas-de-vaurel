## A vida dos portais de energia (portal_vfx.gd), num lugar só:
##  - perto do jogador deste PC eles acordam (fagulhas, luz no chão, luz e zumbido); longe só fica o véu;
##  - quem atravessa faz as duas pontas pulsarem. Ninguém avisa: cada PC percebe pelo salto do jogador até
##    a frente de um portal, então vale no solo, no anfitrião e no convidado, sem mensagem nova na rede;
##  - para quem atravessou, o vórtice cobre a tela por um instante e a câmera já aparece do outro lado (antes
##    ela atravessava o mapa voando);
##  - a volta à vila (tecla Y) abre um portal deitado debaixo do jogador e outro na chegada;
##  - ao montar o mapa, tira as árvores que ficariam entre a câmera e um portal (abrir_vista).
## Só visual e som: nenhuma regra mora aqui.
extends Node

const Util = preload("res://scripts/util.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const TELA = preload("res://scripts/portal_tela.gdshader")

## Até onde um portal fica acordado (a câmera do jogo vê uns 41 m).
const ACORDA := 46.0
const DORME := 52.0
const ZUMBIDO := 24.0
const ZUMBIDO_DB := -9.0
## Um passo maior que isto num quadro só é travessia, se o jogador chega a até PERTO m de um portal.
const SALTO := 9.0
const PERTO := 6.5
const TELA_DURA := 0.6
## Volta à vila: a cor da brasa do Sino e a metade da largura do portal.
const BRASA := Color(1.0, 0.5, 0.2)
const VOLTA_MEIO := 1.35
## Onde os jogadores aparecem na vila (player.spawn_point e main._novo_jogador), para reconhecer a volta dos outros.
const CHEGADA := Vector3(0, 0, 6.5)
## Faixa sem árvore na frente de um portal em pé: até VISTA m para o sul (de onde a câmera olha) e LADO para cada lado.
const VISTA := 7.0
const LADO := 3.4

var main
var _t := 0.0
## Jogador -> [posição, estava caído] no quadro anterior.
var _onde := {}
var _som: AudioStreamPlayer3D
var _camada: CanvasLayer
var _mat: ShaderMaterial
var _fecha := 0.0


func _ready() -> void:
	_som = AudioStreamPlayer3D.new()
	# quem ouve é a câmera, uns 18 m atrás do jogador
	_som.unit_size = 10.0
	_som.max_distance = ZUMBIDO + 22.0
	_som.volume_db = -60.0
	add_child(_som)


## A copa de uma árvore logo ao sul tapava o portal inteiro. Chamado uma vez, com o mapa pronto e antes de
## pedras.montar. As árvores saem como as que a névoa engole: continuam na lista, então o sorteio do mapa, o
## salvamento e o coop não mudam.
func abrir_vista() -> void:
	var portais: Array[Vector3] = []
	for v in get_tree().get_nodes_in_group(PortalVfx.GRUPO):
		if main.is_ancestor_of(v) and not v.deitado and v.global_position.y > -50.0:
			portais.append(v.global_position)
	for r in get_tree().get_nodes_in_group("recursos"):
		if main.is_ancestor_of(r) and r.kind == "madeira" and _tapa(r.global_position, portais):
			r.engolir()
	for it in main.coleta.itens:
		if it["tipo"] == "madeira" and not it["refs"].is_empty() and _tapa(it["pos"], portais):
			main.coleta.tirar(it)


func _tapa(arvore: Vector3, portais: Array[Vector3]) -> bool:
	return portais.any(func(p: Vector3): return absf(arvore.x - p.x) < LADO and arvore.z > p.z - 0.5 and arvore.z - p.z < VISTA)


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		_acordar()
	_zumbir(delta)
	for p in get_tree().get_nodes_in_group("players"):
		var agora: Vector3 = p.global_position
		var antes: Array = _onde.get(p, [agora, true])
		_onde[p] = [agora, p.dead]
		if not antes[1] and not p.dead and agora.distance_to(antes[0]) > SALTO:
			_atravessou(p, antes[0], agora)
	if _fecha > 0.0:
		_fecha = maxf(_fecha - delta / TELA_DURA, 0.0)
		_mat.set_shader_parameter("fecha", _fecha)
		_camada.visible = _fecha > 0.0


func _acordar() -> void:
	for p in _onde.keys():
		if not is_instance_valid(p):
			_onde.erase(p)
	var aqui: Vector3 = main.player.global_position
	for v in get_tree().get_nodes_in_group(PortalVfx.GRUPO):
		v.por_perto(v.global_position.distance_to(aqui) < (DORME if v.acordado() else ACORDA))


## Um zumbido só, no portal aberto mais perto.
func _zumbir(delta: float) -> void:
	var v = perto_de(main.player.global_position, ZUMBIDO, true)
	if v != null and v.com_som:
		if not _som.playing:
			_som.stream = Fx.em_laco("portal_zumbido")
			if _som.stream == null:
				return
			_som.play()
		_som.global_position = v.global_position
		_som.pitch_scale = v.tom
		_som.volume_db = move_toward(_som.volume_db, ZUMBIDO_DB, delta * 40.0)
	elif _som.playing:
		_som.volume_db = move_toward(_som.volume_db, -60.0, delta * 40.0)
		if _som.volume_db <= -59.0:
			_som.stop()


## O portal à vista (ou só os abertos) mais perto de `pos`, até `raio` m; null se não há.
func perto_de(pos: Vector3, raio: float, so_aberto := false):
	var melhor = null
	for v in get_tree().get_nodes_in_group(PortalVfx.GRUPO):
		if (so_aberto and not v.aberto) or not v.is_visible_in_tree():
			continue
		var d: float = v.global_position.distance_to(pos)
		if d < raio:
			raio = d
			melhor = v
	return melhor


func _atravessou(p, de: Vector3, para: Vector3) -> void:
	var b = perto_de(para, PERTO)
	if b == null:
		# outro jogador voltou à vila com o Y: aqui só se vê o salto
		if p != main.player and main.state == "playing" and not main.preparo and Util.flat_dist(para, CHEGADA) < 3.0 and Util.flat_dist(de, Vector3.ZERO) > main.MURO_RAIO:
			_relampago(de)
			_relampago(para)
		return
	var a = perto_de(de, PERTO)
	if a != null and a != b:
		a.atravessar()
	if p == main.player:
		b.por_perto(true)
		_cobrir(a if a != null else b)
	b.atravessar()


## O vórtice na tela, na cor do portal, e a câmera já no lugar.
func _cobrir(v) -> void:
	if main.camera_foto or main.camera_cena or main.camera_palco:
		return
	main.camera.global_position = main.player.global_position + main.CAMERA_OFFSET * main.zoom_cam + Vector3(0, 0.8, 0)
	if _camada == null:
		_camada = CanvasLayer.new()
		_camada.layer = -1  # por cima do mundo, por baixo do HUD
		add_child(_camada)
		_mat = ShaderMaterial.new()
		_mat.shader = TELA
		_mat.set_shader_parameter("energia", PortalVfx.energia())
		var pano := ColorRect.new()
		pano.material = _mat
		pano.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pano.set_anchors_preset(Control.PRESET_FULL_RECT)
		_camada.add_child(pano)
	var tela: Vector2 = get_viewport().get_visible_rect().size
	_mat.set_shader_parameter("proporcao", tela.x / maxf(tela.y, 1.0))
	_mat.set_shader_parameter("cor", v.cor)
	_mat.set_shader_parameter("cor_clara", v.cor_clara)
	_mat.set_shader_parameter("cor_media", PortalVfx.media(v.cor, 0.4))
	_mat.set_shader_parameter("cor_funda", PortalVfx.media(v.cor, 0.07))
	_mat.set_shader_parameter("fecha", 1.0)
	_fecha = 1.0
	_camada.visible = true


# ---------------------------------------------------------------- volta à vila (tecla Y)

## O portal se abre no chão, debaixo do jogador, no tempo que falta para partir. Quem chama guarda o nó e o
## fecha com encerrar().
func partida(pos: Vector3, dur: float) -> Node3D:
	var v := _no_chao(pos)
	v.abrir(true, true, dur)
	return v


## Já aberto onde o jogador vai aparecer; fecha sozinho.
func chegada(pos: Vector3) -> void:
	var v := _no_chao(pos)
	v.abrir(true, false)
	_encerrar_em(v, 1.1)


func encerrar(v) -> void:
	if not is_instance_valid(v) or not v.aberto:
		return
	v.fechou.connect(v.get_parent().queue_free, CONNECT_ONE_SHOT)
	v.abrir(false)


## Portal que abre e fecha num instante.
func _relampago(pos: Vector3) -> void:
	var v := _no_chao(pos)
	v.por_perto(pos.distance_to(main.player.global_position) < ACORDA)
	v.abrir(true, true, 0.25)
	v.atravessar()
	_encerrar_em(v, 0.9)


func _encerrar_em(v: Node3D, seg: float) -> void:
	var tw := v.create_tween()
	tw.tween_interval(seg)
	tw.tween_callback(encerrar.bind(v))


## Portal deitado e inclinado como o chão dali.
func _no_chao(pos: Vector3) -> Node3D:
	var base := Node3D.new()
	base.name = "PortalNoChao"
	main.add_child(base)
	var y := func(d: Vector3) -> float: return main.altura(pos + d)
	var r := VOLTA_MEIO
	var normal := Vector3(y.call(Vector3(-r, 0, 0)) - y.call(Vector3(r, 0, 0)), 2.0 * r, y.call(Vector3(0, 0, -r)) - y.call(Vector3(0, 0, r))).normalized()
	base.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, normal)), Vector3(pos.x, y.call(Vector3.ZERO), pos.z) + normal * 0.12)
	var v := PortalVfx.criar(base, {"forma": PortalVfx.SOLTO, "deitado": true, "meio": Vector2(r, r), "cor": BRASA, "alcance": 3.6, "luz_alcance": 6.0})
	v.por_perto(true)
	return v
