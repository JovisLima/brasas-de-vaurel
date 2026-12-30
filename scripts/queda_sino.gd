## A quebra do Sino-Brasa, o fim da temporada perdida. Quando a vida dele acaba, a câmera chega perto, o bronze racha em três
## estalos com a brasa vazando, tudo se cala e ele estoura; a onda corre a vila do meio para fora e derruba o que estiver de pé
## (desmonte.gd), a luz que sobrou cresce até um clarão que toma a tela, e dele se sai já no lobby, onde o resumo da temporada
## abre por cima (diario.mostrar_no_lobby).
## Quando ela começa, XP, renome e diário já estão guardados na conta (main._on_bell_destroyed): aqui nada muda a partida.
## Coop: cada computador toca a sua (o convidado, quando a foto diz que a temporada acabou) e o anfitrião leva a sala toda ao
## lobby no fim do clarão. Só no jogo sozinho dá para pular. Com as Cenas desligadas nas Opções a câmera fica com o jogador.
extends Node

const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const B = preload("res://scripts/vfx_basico.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Desmonte = preload("res://scripts/desmonte.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")
const Util = preload("res://scripts/util.gd")

## Segundos desde o último golpe: os três estalos, o silêncio, a quebra, o clarão que começa e que enche a tela, a ida ao lobby.
const ESTALOS := [0.2, 1.15, 2.05]
const SILENCIO := 2.6
const QUEBRA := 3.3
const CLARAO := 8.0
const CHEIO := 9.0
const FIM := 9.8
## A onda sai do sino a esta velocidade (m/s) e derruba tudo até este raio (a muralha está a 25 m).
const ONDA := 10.5
const ALCANCE := 30.0
## O convidado espera o anfitrião por este tempo, na tela clara; depois vai sozinho.
const ESPERA := 20.0
## Quantos monstros viram cinza um a um; os outros somem no pó.
const CINZAS := 12
const PO := Color(0.62, 0.57, 0.5)
const BARRA := preload("res://scripts/barra_vida.gdshader")
## Os monstros queimam em brasa, sem o fio quase branco da magia: de longe ele vira uma mancha.
const CINZA := {"nucleo": Color(1.0, 0.55, 0.16), "energia": Color(0.85, 0.32, 0.08), "queimado": Color(0.09, 0.05, 0.03), "brasa": 0.9}

var main
var ativa := false
## Liga mesmo dentro das cenas de teste (que normalmente vão direto para o resumo).
var forcar := false
## A vila já caiu (o sino estourou).
var quebrou := false
## Nos testes: no lugar de ir ao lobby.
var ao_fim: Callable
var _t := 0.0
var _estalo := 0
var _calou := false
var _branca := false
var _foi := false
var _desmonte: Desmonte
var _pecas: Array = []   # [malha, s da onda, y do chão, altura]
var _somem: Array = []   # [nó, s da onda]
var _gente: Array = []   # [jogador ou monstro, s da onda]
var _pos: Vector3
var _camada: CanvasLayer
var _luz: ColorRect


## A sequência vale nesta partida? (as cenas de teste vão direto ao resumo)
func vale() -> bool:
	return forcar or not main.cenas.em_teste()


## Meio sino de vida: adianta o trabalho de repartir a vila, para a quebra não engasgar.
func adiantar() -> void:
	if _desmonte != null or not vale() or DisplayServer.get_name() == "headless":
		return
	_desmonte = Desmonte.new()
	_desmonte.preparar(_de_pe().map(func(p): return p[0]))


func comecar() -> void:
	if ativa:
		return
	ativa = true
	_t = 0.0
	_pos = main.bell.global_position
	# nada pode ficar aberto na frente: loja, inventário, votação de bênção, modo foto
	main.votacao.cancelar()
	main.ordem.cancelar()
	main.modo_foto.fechar()
	main.fechar_telas()
	get_tree().paused = false
	Musica.querer("")
	Fx.play("sentinela_sino", 0.0, 0.0, 0.72)
	main.bell.sem_placa()
	_so_a_vila()
	_montar_clarao()
	if DisplayServer.get_name() != "headless":
		adiantar()
		var malha: MeshInstance3D = main.bell.body_mesh
		_desmonte.preparar([malha], 0.42)
		_pecas = _de_pe()
	_juntar_gente()
	main.cenas.sem_pular = not Rede.solo()
	main.cenas.forcar = main.cenas.forcar or forcar
	main.cenas.tocar("quebra", _camera_acabou)


## A câmera terminou: ou a cena inteira, ou o jogador pulou (e vai direto ao clarão).
func _camera_acabou() -> void:
	if ativa and _t < CLARAO and main.cenas.deve_tocar():
		_quebrar()
		_t = CLARAO + 0.5


## Fora da cena o que é da luta: barras de vida, números de dano e os orbes que ficaram no chão.
func _so_a_vila() -> void:
	Fx.textos = false
	for mi: MeshInstance3D in main.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m != null and m.shader == BARRA:
			mi.layers = 0  # quem manda em `visible` é a própria barra
	_sem_orbes()


func _sem_orbes() -> void:
	if main.get("drops") == null:
		return
	for d in main.drops.drops.values():
		if is_instance_valid(d["no"]):
			d["no"].visible = false


func _exit_tree() -> void:
	Fx.textos = true
	if _desmonte != null:
		_desmonte.largar()
	# o anfitrião saiu no meio, ou o jogador fechou a sala: o resumo não se perde
	if ativa and not _foi:
		_guardar_resumo()


func _process(delta: float) -> void:
	if _desmonte != null and not quebrou:
		_desmonte.andar()
	if not ativa:
		return
	_t += minf(delta, 0.1)
	if _estalo < ESTALOS.size() and _t >= ESTALOS[_estalo]:
		_estalo += 1
		main.bell.estalar(_estalo)
	if not _calou and _t >= SILENCIO:
		_calou = true
		main.bell.prender_a_luz(QUEBRA - SILENCIO)
	if _t >= QUEBRA:
		_quebrar()
		var s := _t - QUEBRA
		if _desmonte != null:
			_desmonte.relogio(s)
		_passar_onda(s)
	if _t >= CLARAO:
		_clarear()
	if _t >= FIM:
		_ao_lobby()


# ---------------------------------------------------------------- a vila

## O que está de pé perto do sino: [malha, s até a onda chegar, y do chão, altura]. O resto que se vê (luz, chama, placa, vidro
## aceso) vai para `_somem`. O chão, as ruas e a grama ficam.
func _de_pe() -> Array:
	var r: Array = []
	_somem = []
	var sino: Vector3 = main.bell.global_position
	for n: Node3D in main.find_children("*", "VisualInstance3D", true, false):
		if n is MultiMeshInstance3D or n is DirectionalLight3D or n is Decal:
			continue
		var d := Util.flat_dist(n.global_position, sino)
		if d > ALCANCE + 8.0 or absf(n.global_position.y - sino.y) > 16.0 or not n.is_visible_in_tree():
			continue
		if _de_quem_anda(n) or main.bell.suporte.is_ancestor_of(n):
			continue
		if not n is MeshInstance3D:
			if d < ALCANCE and (n is Light3D or n is CPUParticles3D or n is SpriteBase3D or n is Label3D):
				_somem.append([n, d / ONDA])
			continue
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var caixa := mi.global_transform * mi.mesh.get_aabb()
		var meio := caixa.get_center()
		d = Util.flat_dist(meio, sino)
		if d > ALCANCE or maxf(caixa.size.x, caixa.size.z) > 14.0 or caixa.size.y > 16.0:
			continue
		if mi.skin != null or _tem_osso(mi):
			_somem.append([mi, d / ONDA])
		elif caixa.size.y > 0.3 and _de_pedra_ou_pau(mi):
			r.append([mi, d / ONDA, main.altura(meio), caixa.size.y])
		elif caixa.size.y > 0.3:
			_somem.append([mi, d / ONDA])
	return r


## Jogador, monstro ou bicho: o topo do ramo dele está num destes grupos.
func _de_quem_anda(n: Node) -> bool:
	while n != null and n != main:
		if n.is_in_group("players") or n.is_in_group("enemies"):
			return true
		n = n.get_parent()
	return false


func _tem_osso(n: Node) -> bool:
	while n != null and n != main:
		if n is Skeleton3D:
			return true
		n = n.get_parent()
	return false


func _de_pedra_ou_pau(mi: MeshInstance3D) -> bool:
	return mi.get_active_material(0) is BaseMaterial3D


func _juntar_gente() -> void:
	for grupo in ["enemies", "players"]:
		for e: Node3D in get_tree().get_nodes_in_group(grupo):
			var d := Util.flat_dist(e.global_position, _pos)
			if d < ALCANCE + 4.0 and absf(e.global_position.y - _pos.y) < 16.0:
				_gente.append([e, d / ONDA])
	_gente.sort_custom(func(a, b): return a[1] < b[1])


## O bronze estoura e cada construção recebe a hora em que a onda chega nela.
func _quebrar() -> void:
	if quebrou:
		return
	quebrou = true
	_so_a_vila()  # de novo: a luta seguiu enquanto o sino rachava
	main.bell.sumir_luz()
	Fx.play("estrondo", 6.0, 0.0, 0.55)
	Fx.play("sentinela_morte", 3.0, 0.0, 0.85)
	Fx.play("carapacu_desaba", 2.0, 0.0, 0.8)
	Fx.shake(1.0)
	Obra.quebra_sino(main, _pos, main.bell._bronze()[0], main.bell._bronze()[1], ALCANCE, ONDA)
	if _desmonte == null:
		return
	while not _desmonte.andar():  # o que ainda faltava repartir (quem pulou a cena)
		OS.delay_msec(1)
	var bronze: MeshInstance3D = main.bell.body_mesh
	main.bell.soltar_bronze()
	if not _desmonte.derrubar(bronze, _pos - Vector3(0, 1, 0), {"atraso": 0.0, "chao": _pos.y + 0.9, "topo": 5.0, "forca": 2.1, "toco": 0.0, "bloco": 0.42}):
		bronze.visible = false
	var nuvens := 0
	for p in _pecas:
		var mi: MeshInstance3D = p[0]
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		var caixa := mi.global_transform * mi.mesh.get_aabb()
		if not _desmonte.derrubar(mi, _pos, {"atraso": p[1], "chao": p[2], "topo": p[3], "forca": clampf(1.35 - p[1] * 0.2, 0.75, 1.3)}):
			_somem.append([mi, p[1]])
		if p[3] > 1.8 and maxf(caixa.size.x, caixa.size.z) > 1.8 and nuvens < C.n(34):
			nuvens += 1
			var meia := caixa.size * 0.4
			C.depois(main, p[1] + 0.12, func() -> void:
				B.nuvem(main, caixa.get_center(), PO, 9, 2.4, clampf(meia.length() * 0.42, 0.8, 1.7), 2.3, 0.5, 0.82, meia))


func _passar_onda(s: float) -> void:
	_sem_orbes()
	for i in range(_somem.size() - 1, -1, -1):
		var p: Array = _somem[i]
		if s >= float(p[1]) + 0.06:
			_somem.remove_at(i)
			if is_instance_valid(p[0]):
				(p[0] as Node3D).visible = false
	while not _gente.is_empty() and s >= float(_gente[0][1]):
		_levar(_gente.pop_front()[0])


## A onda pega alguém: o jogador cai; o monstro vira cinza junto com a vila.
var _virou_cinza := 0
func _levar(e) -> void:
	if not is_instance_valid(e) or not e.is_inside_tree():
		return
	if e.is_in_group("players"):
		if not e.dead:
			e.derrubado()
		return
	e.process_mode = Node.PROCESS_MODE_DISABLED
	e.health = 0.0  # o vigia que ainda lutava não acerta mais nele
	var corpo: Node3D = e.visual
	if corpo == null or DisplayServer.get_name() == "headless":
		return
	if e.get("is_colossus") == true or _virou_cinza < C.n(CINZAS):
		_virou_cinza += 1
		# o monstro fica com um corpo vazio no lugar: quem ainda o lê (HUD, barra de vida) não acha um nó apagado
		var vazio := Node3D.new()
		e.add_child(vazio)
		e.visual = vazio
		MagiaProfana.desintegrar(corpo, 1.2, Obra.SINO.merged(CINZA, true))
	else:
		corpo.visible = false


# ---------------------------------------------------------------- o clarão e a saída

func _montar_clarao() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 90
	add_child(_camada)
	_luz = ColorRect.new()
	_luz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_luz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/vfx/clarao_tela.gdshader")
	_luz.material = m
	_luz.visible = false
	_camada.add_child(_luz)


func _clarear() -> void:
	var m := _luz.material as ShaderMaterial
	if not _luz.visible:
		_luz.visible = true
		Fx.play("portal_passa", 3.0, 0.0, 0.7)
		Fx.play("mg_dobre", 2.0, 0.0, 0.7)
	var tela := get_viewport().get_visible_rect().size
	var cam: Camera3D = main.camera
	var alvo := _pos + Vector3(0, 2.0, 0)
	if not cam.is_position_behind(alvo):
		m.set_shader_parameter("centro", (cam.unproject_position(alvo) / tela).clamp(Vector2.ZERO, Vector2.ONE))
	m.set_shader_parameter("aspecto", tela.x / maxf(tela.y, 1.0))
	m.set_shader_parameter("quanto", clampf((_t - CLARAO) / (CHEIO - CLARAO), 0.0, 1.0))
	if _t >= CHEIO and not _branca:
		_branca = true
		_guardar_resumo()


## O que o lobby vai mostrar. Só agora, e não no golpe: o XP e as conquistas do convidado ainda estavam chegando.
func _guardar_resumo() -> void:
	main.diario.levar_ao_lobby()
	Game.clarao = _t >= CHEIO


func _ao_lobby() -> void:
	if _foi or (Rede.cliente() and _t < FIM + ESPERA):
		return
	_foi = true
	if ao_fim.is_valid():
		ao_fim.call()
		return
	main._ao_lobby()
