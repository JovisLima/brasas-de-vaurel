## Vigia da vila: fica no posto ao lado de um portão e enfrenta os Enfumados que chegam perto. De dia, os treinados saem em
## ronda: para onde e quando, quem diz é patrulha.gd.
## Se cair, levanta no próximo amanhecer. Na chuva ele continua no posto e fica ensopado: ataca mais devagar até
## secar. Quando ela passa, finca a lança, pega o arco e reacende com flechas de fogo as chamas do alto (fogos_vila.gd).
extends CharacterBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const VidaNpc = preload("res://scripts/vida_npc.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArcoVigia = preload("res://scripts/arco_vigia.gd")
const Flecha = preload("res://scripts/flecha_fogo.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const PassoRelevo = preload("res://scripts/passo_relevo.gd")
const CaminhoFora = preload("res://scripts/caminho_fora.gd")
const Escala = preload("res://scripts/vigia_escala.gd")
const PoseEscalada = preload("res://scripts/pose_escalada.gd")

const VIDA := 140.0
const DANO := 14.0
const ALCANCE := 1.8
const RECARGA := 1.0
const RAIO_POSTO := 10.0
const VELOCIDADE := 4.2
## Fração da velocidade na volta ao posto: andando, em passo firme. Mais que isto e o veterano, de perna curta, passa a
## trotar (vida_npc.gd), primeiro na tela do convidado, onde a posição chega aos pulos.
const PASSO_POSTO := 0.3
## Correndo, a mão sobe e o cabo, preso no ângulo dela, entrava no ombro e na cabeça: a lança passa a apontar para cá
## (a frente do corpo é -Z).
const LANCA_CORRENDO := Vector3(-0.15, 0.7, -0.7)
const GRAVITY := 22.0
## Segundos de chuva até ficar ensopado, segundos até secar e quantas vezes mais devagar ele ataca molhado.
const MOLHA := 4.0
const SECA := 25.0
const LENTO := 1.5
## De onde ele atira as flechas de fogo: o meio da rua do portão, a esta distância (m) da muralha.
const RUA := 8.5
## De guarda, olha para a estrada: um ponto a esta distância (m) para fora do portão dele.
const ESTRADA := 6.0
## Meia grossura da portaria com o corpo dele (m): virar antes disto raspa no batente.
const GROSSURA := 1.6
## O corpo de cada nível de treino (também na ficha de _open_vigias, pela prévia 3D).
const MODELOS := ["npc_vigia_recruta", "npc_vigia_veterano", "npc_vigia_guarda_sino"]
## Lá fora: quem anda este tempo (s) e não sai do lugar (m) está preso, e por quanto tempo (s) ele desvia de lado.
const PRESO_TEMPO := 1.6
const PRESO_ANDOU := 0.6
const DESVIA := 0.8

var main
var post := Vector3.ZERO
var nome := "Vigia"
var pele := "criminal-masculine"
var max_health := VIDA
var health := VIDA
var hit_radius := 0.5
var dead := false
var visual: Node3D
var modelo: Node3D
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var lanca: Node3D
var nivel := 1
var dano := DANO
var pecas: Array = []
var alvo: Node3D
var ataque_cd := 0.0
var acao_left := 0.0
var procura_cd := 0.0
var _com_alvo := false
## Caído: segundos até levantar sozinho (e ao amanhecer levanta de qualquer jeito).
const LEVANTAR := 40.0
var levantar_left := 0.0
var placa: Label3D
## Lugar dele entre as pessoas da vila (multidao.gd), o portão que ele guarda e o número desse portão.
var corpo
var _portao
var _setor := 0
var _no_vao := false  # atravessando o portão
## 0 seco, 1 ensopado.
var molhado := 0.0
var _pingos: CPUParticles3D
## Arco na mão (arco_vigia.gd), a lança que ficou fincada no posto, para onde atira e o que fazer se desistir.
var arco
var _fincada: Node3D
var _para := Vector3.ZERO
var _desiste := Callable()
var _na_rua := false
## Golpes dados: o convidado repete a animação quando este número muda.
var golpes := 0
## Clipe do passo de agora (parado, andando ou correndo); o convidado toca o mesmo, que vem na foto.
var clipe := "idle"
## Como o Punho fica na mão (equipamento.gd) e quanto do jeito de correr com a lança já entrou (0 a 1).
var _na_mao := Transform3D.IDENTITY
var _corre := 0.0
var _passo: PassoRelevo  # anda com o chão lido da grade (scripts/passo_relevo.gd)
## Passando por cima de uma rocha (vigia_escala.gd) e a pose disso (pose_escalada.gd).
var escala: Escala
var _pose_escalada
var _marca := Vector3.INF
var _marca_t := 0.0
var _desvia_left := 0.0
var _desvia_lado := 1.0


func _ready() -> void:
	_passo = PassoRelevo.new(self)
	escala = Escala.new(self, main)
	add_to_group("vigias")
	add_to_group("village")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.7
	Util.collider(self, shape, Vector3(0, 0.85, 0))
	collision_layer = 4  # não empurra o jogador
	collision_mask = 1 | 16 | 32 | 64 | 256  # 256: as pedras (pedras.gd)
	visual = Node3D.new()
	add_child(visual)
	# modelo do Tripo conforme o treino (recruta, veterano e Guarda do Sino) e lança na mão
	placa = Util.sign_label(self, nome, Vector3(0, 2.2, 0))
	placa.pixel_size = 0.007
	set_nivel(nivel)
	placa.modulate = Color(0.9, 0.9, 0.8, 0.8)
	visual.rotation.y = _giro_do_posto()
	if main != null and main.get("multidao") != null:
		corpo = main.multidao.entrar(self, 0.38)


func _process(delta: float) -> void:
	_mudar_pegada(delta)
	if _pose_escalada != null:
		_pose_escalada.passar(delta)
	if main == null or main.get("fogos") == null:
		return
	var chove: bool = main.fogos.chove()
	var alvo_m := 1.0 if chove and not main.preparo else 0.0
	if molhado != alvo_m:
		ensopar(move_toward(molhado, alvo_m, delta / (MOLHA if chove else SECA)))
	if Rede.cliente():
		acao_left -= delta
	if arco != null:
		arco.passar(delta)
		if arco.atirando():
			var para := _para - global_position
			para.y = 0.0
			visual.rotation.y = lerp_angle(visual.rotation.y, _giro_do_arco(para), clampf(10.0 * delta, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	if corpo == null or main.fogos == null:
		return
	if _passo.pisando:
		velocity.y = 0.0
	elif not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.5
	if dead:
		corpo.fora = false
		corpo.firme = true
		velocity.x = 0.0
		velocity.z = 0.0
		_passo.andar(main)
		if not Rede.cliente():
			levantar_left -= delta
			if levantar_left <= 0.0:
				levantar()
		return
	ataque_cd -= delta
	acao_left -= delta
	procura_cd -= delta
	if procura_cd <= 0.0 or (_com_alvo and not _vivo(alvo)):
		alvo = _procurar()
		_com_alvo = alvo != null
		procura_cd = 0.4 if _com_alvo else 0.15  # sem ninguém por perto, não varre os monstros do mapa a cada passo
	var move := Vector3.ZERO
	corpo.pos = Vector2(global_position.x, global_position.z)
	corpo.firme = true
	if escala.ativa:
		_escalar(delta)
		return
	if _vivo(alvo):
		guardar_arco()
		var to: Vector3 = alvo.global_position - global_position
		to.y = 0.0
		var dist := to.length() - float(alvo.hit_radius)
		if dist > ALCANCE:
			corpo.firme = false
			move = _rumo(alvo.global_position, VELOCIDADE, delta, main.patrulha.vai_buscar(self, alvo))
		elif ataque_cd <= 0.0:
			_atacar()
		if dist > 3.0 and move.length() > 0.5:
			to = move  # ainda longe, dando a volta em alguma coisa: olha por onde anda
		if to.length() > 0.05:
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(to.normalized()), 10.0 * delta)
	elif _reacende():
		move = _reacender(delta)
	elif _em_ronda(delta):
		move = _rondar(delta)
	else:
		var back := post - global_position
		back.y = 0.0
		if back.length() > 0.8:
			# volta ao posto em passo firme, sem correr
			corpo.firme = false
			move = _rumo(post, VELOCIDADE * PASSO_POSTO, delta)
			if move.length() > 0.1:
				visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(move.normalized()), 6.0 * delta)
		else:
			guardar_arco()
			visual.rotation.y = lerp_angle(visual.rotation.y, _giro_do_posto(), 4.0 * delta)
			if health < max_health:
				health = minf(max_health, health + (12.0 if nivel >= 3 else 6.0) * delta)
	if _desvia_left > 0.0:
		_desvia_left -= delta
		move = move.rotated(Vector3.UP, _desvia_lado * PI * 0.5)
	velocity.x = move.x
	velocity.z = move.z
	_passo.andar(main)
	_ver_preso(move, delta)
	if acao_left <= 0.0:
		clipe = "idle"
		if move.length() > VELOCIDADE * (PASSO_POSTO + 0.1):
			clipe = "run"
		elif move.length() > 0.1:
			clipe = "walk"
		_tocar(clipe)
		var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
		if ap != null:
			ap.speed_scale = 1.15 if clipe == "walk" else 1.0


## Toca o clipe do passo; "escalar" é a pose feita por código, por cima do parado.
func _tocar(c: String) -> void:
	if c == "escalar" and _pose_escalada == null:
		_pose_escalada = PoseEscalada.dar(modelo, visual, 1.8)
		_pose_escalada.por_lanca("lanca_vigia_brasa" if nivel >= 3 else "lanca_vigia", [0.155, 0.235, 0.27][clampi(nivel, 1, 3) - 1])
	if _pose_escalada != null:
		_pose_escalada.fazer("escalar" if c == "escalar" else "")
		lanca.visible = not dead and c != "escalar" and (arco == null or arco.acao == "")
	Modelos.tocar(modelo, "idle" if c == "escalar" else c)


# ---------------------------------------------------------------- ronda

var _ronda

func _em_ronda(delta: float) -> bool:
	_ronda = main.patrulha.ordem(self, delta)
	return _ronda != null


## Vai para onde a ronda manda. Parado no fim da ponte, olha para longe.
func _rondar(delta: float) -> Vector3:
	guardar_arco()
	if _ronda.vel <= 0.0:
		visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(_portao.dir.rotated(Vector3.UP, 0.7 * sin(_ronda.espera))), 3.0 * delta)
		return Vector3.ZERO
	corpo.firme = false
	var move := _rumo(_ronda.destino, _ronda.vel, delta, true)
	if move.length() > 0.1:
		visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(move.normalized()), 8.0 * delta)
	return move


## Um passo por cima da rocha.
func _escalar(delta: float) -> void:
	var olha := escala.andar(delta)
	visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(olha), 10.0 * delta)
	clipe = "escalar" if escala.na_parede else "walk"
	_tocar(clipe)
	if not escala.ativa:
		main.patrulha.de(self).trilha.pontos.clear()
		_marca_t = 0.0


## Lá fora, encostou numa rocha que está no caminho ou não consegue sair do lugar: passa por cima dela, se for rocha;
## senão, desvia de lado e procura outro caminho.
func _ver_preso(move: Vector3, delta: float) -> void:
	if move.length() < 0.5 or not main.patrulha.fora_da_vila(global_position):
		_marca_t = 0.0
		_marca = global_position
		return
	_marca_t += delta
	var depois: Vector3 = main.patrulha.depois_da_rocha(self)
	if depois != Vector3.INF and _na_rocha(move):
		escala.comecar(depois)
		return
	if Util.flat_dist(global_position, _marca) > PRESO_ANDOU:
		_marca_t = 0.0
		_marca = global_position
	elif _marca_t > PRESO_TEMPO:
		_marca_t = 0.0
		if _na_rocha(move):
			escala.comecar(global_position + move)
		else:
			_desvia_left = DESVIA
			_desvia_lado = -_desvia_lado
			main.patrulha.de(self).trilha.pontos.clear()


## O que barra o passo dele é uma rocha (e nada além dela)?
func _na_rocha(move: Vector3) -> bool:
	var sim := false
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var n := c.get_normal()
		if n.y > 0.7 or n.dot(move) > -0.1 * move.length():
			continue
		if not CaminhoFora.rocha(c.get_collider()):
			return false
		sim = true
	return sim


## O giro de quem está de guarda: para a estrada, pelo vão do próprio portão.
func _giro_do_posto() -> float:
	if main == null or not _achar_portao():
		return visual.rotation.y
	return Util.yaw_for((_portao.dir * (main.MURO_RAIO + ESTRADA) - post).normalized())


## Entra e sai do jeito de correr com a lança, na mesma mistura do braço (mais depressa, ela voltava ao ângulo da mão
## com o braço ainda alto e pegava no rosto). Vale o clipe que está tocando de verdade: quem anda depressa demais
## também corre (vida_npc.gd), e no convidado o clipe vem pela rede.
func _mudar_pegada(delta: float) -> void:
	var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
	if ap == null:
		return
	var antes := _corre
	_corre = move_toward(_corre, 1.0 if ap.current_animation == "run" else 0.0, delta * ap.speed_scale / VidaNpc.MISTURA)
	if _corre <= 0.0 and antes > 0.0:
		lanca.transform = _na_mao


## Depois que o clipe põe a mão no lugar do quadro: correndo, o cabo gira dentro dela para apontar para a frente.
func _lanca_correndo() -> void:
	if _corre <= 0.0:
		return
	lanca.transform = _na_mao
	var solta := lanca.global_basis.orthonormalized()
	var cabo := (visual.global_basis * LANCA_CORRENDO).normalized()
	var fio := (solta.x - cabo * solta.x.dot(cabo)).normalized()
	var certa := Basis(fio, cabo, fio.cross(cabo))
	lanca.global_basis = Basis(solta.get_rotation_quaternion().slerp(certa.get_rotation_quaternion(), _corre))


func _vivo(t) -> bool:
	return t != null and is_instance_valid(t) and float(t.health) > 0.0 and t.is_in_group("enemies")


## Velocidade para chegar a `pos` sem entrar em ninguém nem nas construções. Do outro lado da muralha, passa pelo
## vão do portão dele, se estiver aberto ou caído. Fechado, com `abre` ele o abre para passar; sem isso, encosta nele e
## bate através das folhas.
func _rumo(pos: Vector3, vel: float, delta: float, abre: bool = false) -> Vector3:
	var aqui := Util.flat_dist(global_position, Vector3.ZERO)
	var la := Util.flat_dist(pos, Vector3.ZERO)
	var ir := pos
	var livre := _passagem_livre()
	if not livre and abre and _portao != null and (aqui > main.MURO_RAIO) != (la > main.MURO_RAIO):
		var frente: Vector3 = _portao.to_global(Vector3(_portao.ARCO_X, 0, 0)) + _portao.dir * 2.4 * signf(aqui - main.MURO_RAIO)
		if Util.flat_dist(global_position, frente) < 1.6:
			main.patrulha.abrir(self, _portao)
			livre = _passagem_livre()
		ir = frente
		if not livre and Util.flat_dist(global_position, frente) < 0.5:
			return Vector3.ZERO
	if not livre:
		_no_vao = false
	else:
		var meio: Vector3 = _portao.to_global(Vector3(_portao.ARCO_X, 0, 0))
		var saida: Vector3 = _portao.dir * (1.0 if la > main.MURO_RAIO else -1.0)
		var passou := (global_position - meio).dot(saida)
		var torto := absf((global_position - meio).dot(saida.cross(Vector3.UP)))
		if (aqui > main.MURO_RAIO) != (la > main.MURO_RAIO):
			_no_vao = true
		elif _no_vao and (passou > GROSSURA or torto > 1.3):
			_no_vao = false
			if passou > GROSSURA:
				_portao.passou(self)
		if _no_vao:
			# primeiro se alinha com o vão, depois vai reto até sair da portaria do outro lado
			ir = meio + saida * 2.4 * (1.0 if torto < (0.7 if passou < -GROSSURA else 1.3) else -1.0)
	if aqui > main.MURO_RAIO and Util.flat_dist(ir, Vector3.ZERO) > main.MURO_RAIO and Util.flat_dist(global_position, ir) > 0.8:
		ir = main.patrulha.passo(self, ir)
	var lim: float = main.MURO_RAIO - main.multidao.DENTRO
	var v: Vector2 = main.multidao.rumo(corpo, ir, vel, delta, aqui > lim or la > lim)
	return Vector3(v.x, 0, v.y)


func _passagem_livre() -> bool:
	return _achar_portao() and (_portao.aberto or _portao.caido())


func _achar_portao() -> bool:
	if _portao == null:
		var portoes := get_tree().get_nodes_in_group("portoes")
		for i in portoes.size():
			if _portao == null or Util.flat_dist(portoes[i].global_position, post) < Util.flat_dist(_portao.global_position, post):
				_portao = portoes[i]
				_setor = i
	return _portao != null


## Inimigo mais próximo do posto (não vai longe da vila atrás de ninguém) ou, lá fora, dele mesmo. Os que
## sobraram da leva ele vai buscar onde estiverem (patrulha.investida).
func _procurar() -> Node3D:
	var p = main.patrulha
	var melhor: Node3D = p.investida(self)
	if melhor != null:
		return melhor
	var melhor_d := RAIO_POSTO
	var centro := post
	var la_fora: bool = p.fora_da_vila(global_position)
	if la_fora:
		melhor_d = p.vista(self)
		centro = global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		var d := Util.flat_dist(e.global_position, centro)
		if d >= melhor_d or e.is_guard and not (la_fora and p.hostil(e)) or e.escondido():
			continue
		# por último: procurar chão livre em volta é caro, e são centenas de criaturas no mapa
		if la_fora and not p.alcanca(e.global_position):
			continue
		melhor_d = d
		melhor = e
	return melhor


func _atacar() -> void:
	ataque_cd = RECARGA * (LENTO if ensopado() else 1.0)
	_golpear()
	alvo.take_hit(dano, self)


func _golpear() -> void:
	golpes += 1
	var lento := LENTO if ensopado() else 1.0
	acao_left = (0.8 if modelo.has_meta("npc_clipes") else 0.45) * lento  # o golpe inteiro, sem cortar no meio
	for v in modelo.find_children("Vida", "SkeletonModifier3D", true, false):
		v.golpe_lento = lento
	Modelos.tocar(modelo, "attack", 0.05)


# ---------------------------------------------------------------- chuva

func ensopado() -> bool:
	return molhado > 0.3


## Roupa e metal encharcados: mais escuros e com brilho de água, pingando.
func ensopar(quanto: float) -> void:
	var antes := ensopado()
	molhado = quanto
	if antes != ensopado():
		_rotular()
	var m := body_mesh.material_override as StandardMaterial3D if body_mesh != null else null
	if m == null or DisplayServer.get_name() == "headless":
		return
	if not m.has_meta("seco"):
		m.set_meta("seco", [m.albedo_color, m.roughness, m.metallic_specular])
	var seco: Array = m.get_meta("seco")
	m.albedo_color = (seco[0] as Color) * Color.WHITE.lerp(Color(0.6, 0.64, 0.7), quanto)
	m.roughness = lerpf(float(seco[1]), 0.34, quanto)
	m.metallic_specular = lerpf(float(seco[2]), 0.6, quanto)
	var capa := modelo.find_child("Capa", true, false)
	if capa != null:
		capa.molhar(quanto)  # o manto do Guarda do Sino é outra malha
	if _pingos == null and quanto > 0.0:
		_pingos = C.emissor(visual, "gota", false, 0.05, C.n(12), 0.5)
		_pingos.one_shot = false
		_pingos.explosiveness = 0.0
		_pingos.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_pingos.emission_box_extents = Vector3(0.3, 0.45, 0.22)
		_pingos.position.y = 1.0
		_pingos.direction = Vector3.DOWN
		_pingos.spread = 8.0
		_pingos.angle_min = 0.0
		_pingos.angle_max = 0.0
		_pingos.initial_velocity_min = 0.1
		_pingos.initial_velocity_max = 0.4
		_pingos.gravity = Vector3(0, -8.0, 0)
		_pingos.color = Color(0.72, 0.82, 0.92, 0.85)
		_pingos.color_ramp = C.rampa(0.9)
	if _pingos != null:
		_pingos.emitting = quanto > 0.12


func _rotular() -> void:
	if placa != null:
		placa.text = "%s  ·  %s" % [nome, Game.TREINO_VIGIAS[nivel - 1]["nome"]] + ("  ·  molhado" if ensopado() else "")


# ---------------------------------------------------------------- flechas de fogo

## Depois da chuva, sem monstro por perto: ainda há chama do alto para ele acender?
func _reacende() -> bool:
	if main.preparo or not main.fogos.falta_acender() or not _achar_portao() or main.patrulha.fora_da_vila(global_position):
		return false
	return (arco != null and arco.atirando()) or main.fogos.proxima(_setor, global_position) != null


## Vai até o meio da rua do portão e acende uma chama por flecha.
func _reacender(delta: float) -> Vector3:
	_pegar_arco()
	if arco.atirando():
		return Vector3.ZERO
	var rua: Vector3 = _portao.dir * (main.MURO_RAIO - RUA)
	var falta := Util.flat_dist(global_position, rua)
	if falta < 0.4 or (falta < 1.5 and main.multidao.ocupado(corpo, rua)):
		_na_rua = true
	elif falta > 1.6:
		_na_rua = false
	if not _na_rua:
		corpo.firme = false
		var move := _rumo(rua, VELOCIDADE * 0.72, delta)
		if move.length() > 0.1:
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(move.normalized()), 8.0 * delta)
		return move
	var c = main.fogos.proxima(_setor, global_position)
	if c == null:
		return Vector3.ZERO
	var para: Vector3 = main.fogos.onde(c) - global_position
	para.y = 0.0
	var giro := _giro_do_arco(para)
	visual.rotation.y = lerp_angle(visual.rotation.y, giro, clampf(9.0 * delta, 0.0, 1.0))
	if absf(angle_difference(visual.rotation.y, giro)) < 0.35:
		main.fogos.atirar(self, c)
	return Vector3.ZERO


## Quem atira fica de lado, com o ombro esquerdo para o alvo.
func _giro_do_arco(para: Vector3) -> float:
	return Util.yaw_for(para.normalized()) - ArcoVigia.DE_LADO


## Puxa o arco e solta a flecha em `para`. `chegou` roda quando ela chega; `desiste`, se ele larga o arco antes.
func flechada(para: Vector3, chegou: Callable, desiste: Callable) -> void:
	_pegar_arco()
	_para = para
	_desiste = desiste
	var ombro := global_position + Vector3(0, 1.5, 0)
	var v := Flecha.voo(main, ombro, para)
	arco.atirar(Flecha.mira(ombro, para, v[0], v[1]), func(de: Vector3) -> void:
		_desiste = Callable()
		Fx.play_em("arco_solta", de, -3.0, 0.08)
		Fx.play_em("flecha_fogo", de.lerp(para, 0.4), -4.0, 0.08)
		if DisplayServer.get_name() != "headless":
			Inimigos.flecha_sai(main, de, (para - de) * Vector3(1, 0, 1) + Vector3(0, 4.0 * float(v[0]), 0))
			Flecha.soltar(main, de, para, v[0], v[1])
		C.depois(main.fogos, v[1], chegou))
	Fx.play_em("arco_puxa", ombro, -1.0, 0.08)


## Troca a lança pelo arco: ela fica fincada ao lado do posto.
func _pegar_arco() -> void:
	if arco == null:
		arco = ArcoVigia.dar(modelo, visual, 1.8, [0.155, 0.235, 0.27][clampi(nivel, 1, 3) - 1])
	if arco.acao != "":
		return
	arco.levar(true)
	_na_rua = false
	lanca.visible = false
	if _fincada == null:
		_fincada = Node3D.new()
		main.add_child(_fincada)
		_fincada.global_position = Vector3(post.x, 0.42, post.z)
		_fincada.rotation = Vector3(0.07, post.x, -0.05)
		Equipamento.arma(_fincada, "lanca_vigia_brasa" if nivel >= 3 else "lanca_vigia")
	_fincada.visible = true


func guardar_arco() -> void:
	if arco == null or arco.acao == "":
		return
	arco.levar(false)
	lanca.visible = not dead
	if _fincada != null:
		_fincada.queue_free()
		_fincada = null
	if _desiste.is_valid():
		_desiste.call()
	_desiste = Callable()


# ---------------------------------------------------------------- coop

## Foto rápida: só de quem está fora do descanso (inclui quem chegou ao posto e ainda se vira para a estrada).
func foto() -> Array:
	if not dead and (_vivo(alvo) or escala.ativa or (arco != null and arco.acao != "") or Vector2(velocity.x, velocity.z).length() > 0.1
			or absf(angle_difference(visual.rotation.y, _giro_do_posto())) > 0.02):
		return [global_position, visual.rotation.y, golpes, arco != null and arco.acao != "", clipe]
	return []


func aplicar_foto(f: Array) -> void:
	if f.is_empty():
		clipe = "idle"
		guardar_arco()
		return
	set_meta("alvo", f[0])
	set_meta("giro", float(f[1]))
	if int(f[2]) != golpes:
		_golpear()
		golpes = int(f[2])
	if bool(f[3]):
		_pegar_arco()
	else:
		guardar_arco()
	clipe = String(f[4])


## Convidado: segue a posição e o clipe que vieram do anfitrião. (Escolhido aqui pela distância até o alvo, o clipe
## trocava a cada foto e a corrida recomeçava do zero umas onze vezes por segundo.)
func seguir_rede(k: float) -> void:
	if not has_meta("alvo"):
		return
	global_position = global_position.lerp(get_meta("alvo"), k)
	if arco == null or not arco.atirando():
		visual.rotation.y = lerp_angle(visual.rotation.y, float(get_meta("giro")), k)
	if not dead and acao_left <= 0.0:
		_tocar(clipe)


func take_damage(amount: float, _from: Node3D = null) -> void:
	if dead:
		return
	if int(get_meta("dobre_ate", 0)) > Time.get_ticks_msec():
		amount *= 0.7
	health -= amount
	Util.flash(body_mesh, base_color)
	if health <= 0.0:
		health = 0.0
		dead = true
		levantar_left = LEVANTAR
		remove_from_group("village")
		guardar_arco()
		if _pose_escalada != null:
			_pose_escalada.fazer("")
		if main != null and not Rede.cliente():
			escala.parar()
			main.patrulha.caiu(self)
		Modelos.tocar(modelo, "death", 0.05)
		lanca.visible = false
		if main != null and not Rede.cliente():
			main.aviso_para_todos("%s caiu. Levanta em %d s." % [nome, int(LEVANTAR)], false)


## Chamado ao amanhecer e quando acaba o tempo caído: levanta ali mesmo, com a vida cheia.
func levantar() -> void:
	health = max_health
	if dead:
		dead = false
		levantar_left = 0.0
		add_to_group("village")
		lanca.visible = true
		var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
		if ap != null and ap.has_animation("levantar"):
			acao_left = ap.get_animation("levantar").length
			Modelos.tocar(modelo, "levantar", 0.2)
		else:
			Modelos.tocar(modelo, "idle", 0.2)
		Obra.levanta(main, self)


static func lanca_do_nivel(n: int) -> String:
	return "lanca_vigia_brasa" if n >= 3 else "lanca_vigia"


## Treino dos vigias (1 a 3): mais vida e dano, e equipamento novo à vista.
func set_nivel(n: int) -> void:
	var antes := max_health
	nivel = n
	var info: Dictionary = Game.TREINO_VIGIAS[n - 1]
	_rotular()
	var forca := 1.5 if main != null and main.tem_bencao("vigias_fortes") else 1.0
	max_health = float(info["vida"]) * forca
	dano = float(info["dano"]) * forca
	if not dead:
		health = minf(max_health, health + (max_health - antes))
	var arquivo: String = MODELOS[clampi(n, 1, 3) - 1]
	if modelo == null or String(modelo.get_meta("arquivo", "")) != arquivo:
		if modelo != null:
			guardar_arco()
			arco = null
			_pose_escalada = null
			modelo.queue_free()
		modelo = Tripo.personagem(visual, arquivo, 1.8)
		modelo.set_meta("arquivo", arquivo)
		body_mesh = Modelos.malha(modelo)
		lanca = Equipamento.punho(modelo)
		_na_mao = lanca.transform
		Tripo._esqueleto(modelo).skeleton_updated.connect(_lanca_correndo)
		VidaNpc.armar(modelo)
		if n >= 3:
			load("res://scripts/capa_viva.gd").vestir_guarda(modelo)  # capa de tecido que se mexe
	Equipamento.arma(lanca, lanca_do_nivel(n))
	# a roupa de cada nível já vem no modelo do Tripo: sem peças de armadura por cima
	for p in pecas:
		if is_instance_valid(p):
			p.queue_free()
	pecas = []
	if molhado > 0.0:
		ensopar(molhado)  # subiu de nível no meio da chuva: o modelo novo também está molhado
	if dead:
		# caído, o modelo novo também nasce deitado e sem a lança
		lanca.visible = false
		Modelos.tocar(modelo, "death", 0.0)
		var ap := modelo.get_node_or_null("Anim") as AnimationPlayer
		if ap != null and ap.current_animation != "":
			ap.advance(ap.current_animation_length)
