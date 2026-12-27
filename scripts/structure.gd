## Construções da vila: muro (bloqueia), torre-brasa (atira nos Enfumados) e as produtoras
## (Serraria e Pedreira), que rendem madeira ou pedra sozinhas para o estoque de todos.
extends StaticBody3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const MuralhaScript = preload("res://scripts/muralha.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

const TOWER_RANGE := 13.0
const TOWER_DAMAGE := 18.0
const TOWER_INTERVAL := 0.9
## Sem ninguém ao alcance, a torre olha de novo depois disto (varrer os monstros do mapa a cada passo pesava).
const OLHAR := 0.1
const TRAP_DAMAGE := 25.0
const TRAP_STUN := 1.0
const TRAP_RADIUS := 1.1
const TRAP_REARM := 1.2
## Laço do Caçador: prende e marca quem pisa, depois se solta.
const LACO_RAIO := 1.0
const LACO_PRESO := 3.0
const LACO_MARCA := 6.0

var kind := "muro"
var main
var max_health := 220.0
var health := 220.0
var hit_radius := 1.0
var body_mesh: MeshInstance3D
var base_color := Color.WHITE
var fire_cd := 0.0
var charges := 4
## Sino do Sineiro: torres causam +40% de dano enquanto durar.
var buff_left := 0.0
## Ordem do Pavio Apagado: torre apagada não atira.
var extinguished_left := 0.0
## A chuva apagou o braseiro (fogos_vila.gd): atira, mas sem fogo. O dano cai a DANO_FRIO e não queima.
var brasa_fria := false
const DANO_FRIO := 0.6
var flame: Node3D
var flame_light: OmniLight3D
var spikes: Node3D
## Produtoras: segundos até a próxima leva.
var prod_t := 0.0
var placa: Label3D
## Nível em que os enfeites foram montados (para não repetir).
var _nivel_visual := 0
var _desde := Time.get_ticks_msec()  # quando nasceu ou mudou de nível
## Nível desta torre (cada torre sobe sozinha, com V perto dela).
var nivel_torre := 1
## Torre-brasa do Tripo por nível (vil_torre_n1..n3.glb): largura e altura em metros (fundo segue a largura).
## Nível 1 torre de madeira em quatro pernas, nível 2 pedra e madeira com telhado, nível 3 torre alta de pedra.
const TORRE_TAM := [Vector3(2.3, 5.0, 2.3), Vector3(2.7, 5.6, 2.7), Vector3(2.4, 6.4, 2.4)]
## Onde fica o braseiro de cada torre, em fração da altura.
const TORRE_BRASEIRO := [0.9, 0.9, 0.84]
var modelo: Node3D
## Altura de onde a torre atira (o braseiro do modelo atual).
var topo := 3.35
## Quem ergueu (jogador) e o que a árvore dele dá a esta construção. Os valores ficam guardados aqui para
## valerem também depois de retomar um salvamento.
var dono = null
var bonus_dono := {}
var de_bolso := false
const BONUS := ["obra_vida", "espinho_dano", "espinho_tonto", "engenhocas", "bolso_vida", "bolso_dano", "laco_tempo"]


func set_dono(p, bolso: bool = false) -> void:
	dono = p
	de_bolso = bolso
	bonus("")


func bonus(chave: String) -> float:
	if dono != null and is_instance_valid(dono):
		for k in BONUS:
			var v: float = dono.talento(k)
			# a vida e a Torre de Bolso valem como foram erguidas; o resto acompanha a árvore do dono
			if not bonus_dono.has(k) or not k in ["obra_vida", "bolso_vida"]:
				bonus_dono[k] = v
	return float(bonus_dono.get(chave, 0.0))


func _ready() -> void:
	if Obra.em_jogo(main):
		_mostrar_obra.call_deferred()  # quem ergueu ainda vai pôr no lugar
	if kind == "armadilha":
		_build_trap()
		return
	if kind == "laco":
		_montar_laco()
		return
	add_to_group("village")
	add_to_group("structures")
	if Game.PRODUTORAS.has(kind):
		_montar_produtora()
	elif kind == "muro":
		base_color = Color(0.52, 0.37, 0.22)
		# trecho de muralha do Tripo no nível da muralha da vila (montado em aplicar_nivel)
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.4, 1.6, 0.5)
		Util.collider(self, shape, Vector3(0, 0.8, 0))
		hit_radius = 1.0
	else:
		max_health = 150.0
		base_color = Color(0.45, 0.44, 0.42)
		# torre-brasa do Tripo (o modelo do nível é montado em aplicar_nivel) com a chama no braseiro
		# chama pintada e animada no braseiro (Fx.fogo)
		flame = Fx.fogo(self, Vector3(0, topo - 0.2, 0), 1.0)
		var light := OmniLight3D.new()
		flame_light = light
		light.light_color = Color(1.0, 0.55, 0.2)
		light.omni_range = 8.0
		light.position = Vector3(0, topo, 0)
		add_child(light)
		var shape := CylinderShape3D.new()
		shape.radius = 0.8
		shape.height = 3.0
		Util.collider(self, shape, Vector3(0, 1.5, 0))
		hit_radius = 0.8
	health = max_health
	aplicar_nivel()
	scale = Vector3(0.2, 0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)  # sobe com as marteladas


## A planta (meias medidas), a altura e a matéria desta obra, para os efeitos dela.
func _medidas() -> Array:
	var n := nivel()
	if kind == "torre":
		var t: Vector3 = TORRE_TAM[n - 1]
		return [Vector2(t.x, t.z) * 0.5, t.y, "madeira" if n < 3 else "pedra"]
	if kind == "muro":
		var m: Vector3 = MuralhaScript.MURO_TAM[n - 1]
		return [Vector2(1.2, m.z * 0.5), m.y, "madeira" if n < 2 else "pedra"]
	return [Vector2(2.2, 1.6), 3.0, "madeira" if kind == "serraria" else "pedra"]


## Obra nova na partida (a que vem do salvamento, ou para quem acabou de entrar, já está pronta).
func _mostrar_obra() -> void:
	if not is_inside_tree():
		return
	if kind == "armadilha" or kind == "laco":
		Obra.arma(main, global_position, TRAP_RADIUS if kind == "armadilha" else LACO_RAIO, kind == "armadilha")
		return
	var m := _medidas()
	Obra.ergue(main, global_position, m[0], m[1], global_rotation.y, m[2])


## Subiu de nível. `_desde`: a que acabou de nascer já com um nível a mais só mostra que nasceu.
func _mostrar_melhora() -> void:
	if Time.get_ticks_msec() - _desde < 1000 or not Obra.em_jogo(main):
		return
	_desde = Time.get_ticks_msec()
	var m := _medidas()
	Obra.melhora(main, global_position, m[0], m[1], global_rotation.y)


## Vida que voltou (main._consertar_torre; no convidado, pela lista das construções).
func mostrar_conserto() -> void:
	if Time.get_ticks_msec() - _desde > 1000 and Obra.em_jogo(main):
		var m := _medidas()
		Obra.conserta(main, global_position, m[0], m[1], global_rotation.y, m[2])


## Levou um golpe de `de` (null no convidado, que só vê a vida cair).
func mostrar_golpe(de = null) -> void:
	Util.flash(body_mesh, base_color)
	if not Obra.em_jogo(main):
		return
	var m := _medidas()
	var onde: Vector3 = (de as Node3D).global_position if de != null and is_instance_valid(de) else Vector3.INF
	Obra.apanha(main, self, onde, m[2], minf(m[0].x, m[0].y), minf(1.2, m[1] * 0.4))


## Veio abaixo: chamado antes de a obra sair do mundo.
func mostrar_queda(de = null) -> void:
	if kind == "armadilha" or kind == "laco" or not Obra.em_jogo(main):
		return
	var m := _medidas()
	var onde: Vector3 = (de as Node3D).global_position if de != null and is_instance_valid(de) else Vector3.INF
	Obra.cai(main, global_position, m[0], m[1], global_rotation.y, m[2], kind == "torre" and flame != null and flame.visible, onde)


## Serraria (bancada, toras e tábuas) ou Pedreira (mó, pedras e picareta), com uma placa.
func _montar_produtora() -> void:
	var pd: Dictionary = Game.PRODUTORAS[kind]
	max_health = 260.0
	prod_t = float(pd["intervalo"])
	# chão de terra batida embaixo
	Util.mesh(self, Util.cyl(2.6, 2.6, 0.03, 20), Color(0.45, 0.35, 0.25), Vector3(0, 0.02, 0))
	if kind == "serraria":
		base_color = Color(0.55, 0.4, 0.25)
		# serraria do Tripo (vil_serraria.glb): bancada com serra, toras e tábuas
		body_mesh = Modelos.malha(Tripo.objeto(self, "vil_serraria", Vector3(4.4, 0, 0)))
	else:
		base_color = Color(0.55, 0.55, 0.58)
		# pedreira do Tripo (vil_pedreira.glb): mó, pedras cortadas e guindaste
		body_mesh = Modelos.malha(Tripo.objeto(self, "vil_pedreira", Vector3(4.4, 0, 0)))
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 2.0, 2.4)
	Util.collider(self, shape, Vector3(0, 1.0, 0))
	hit_radius = 1.5
	placa = Util.sign_label(self, "%s  ·  +%d %s" % [pd["nome"], int(pd["qtd"]), pd["recurso"]], Vector3(0, 5.0, 0))


## Nível desta construção: muros seguem a muralha da vila, cada torre tem o seu e as produtoras o
## nível delas. Ajusta a vida máxima (mantendo a proporção) e monta os enfeites do nível.
func nivel() -> int:
	if kind == "torre":
		return clampi(nivel_torre, 1, Game.TORRES.size())
	if main == null:
		return 1
	if Game.PRODUTORAS.has(kind):
		return int(main.produtoras_nivel)
	if kind == "muro":
		return int(main.muralha_nivel)
	return 1


## Torre: sobe esta torre (só ela) para o nível `n`.
func set_nivel_torre(n: int) -> void:
	if kind != "torre":
		return
	nivel_torre = clampi(n, 1, Game.TORRES.size())
	aplicar_nivel()


func aplicar_nivel() -> void:
	if kind == "armadilha":
		return
	var n := nivel()
	var base_vida := 220.0
	if kind == "torre":
		base_vida = 150.0 * float(Game.TORRES[n - 1]["vida"])
	elif Game.PRODUTORAS.has(kind):
		base_vida = 260.0
	else:
		base_vida = 220.0 * float(Game.VIDA_MURO_NIVEL[n - 1])
	if kind in ["torre", "muro"]:
		base_vida *= 1.0 + bonus("obra_vida") + (bonus("bolso_vida") if de_bolso else 0.0)
	var frac := health / max_health if max_health > 0.0 else 1.0
	max_health = base_vida
	health = max_health * frac
	if Game.PRODUTORAS.has(kind) and placa != null:
		var pd: Dictionary = Game.PRODUTORAS[kind]
		placa.text = "%s  ·  +%d %s" % [pd["nome"], qtd_produzida(), pd["recurso"]]
	if kind == "torre" or kind == "muro":
		_montar_modelo(n)
	var subiu := _nivel_visual < n
	while _nivel_visual < n:
		_nivel_visual += 1
		_enfeitar(_nivel_visual)
	if subiu and kind != "muro":  # os muros sobem com a muralha, e a luz dela já corre a vila (main._set_muralha)
		_mostrar_melhora()


## Troca o modelo do Tripo da torre ou do muro quando o nível muda.
func _montar_modelo(n: int) -> void:
	if modelo != null and int(modelo.get_meta("nivel", 0)) == n:
		return
	if modelo != null:
		modelo.queue_free()
	if kind == "torre":
		var t: Vector3 = TORRE_TAM[n - 1]
		modelo = Tripo.objeto(self, "vil_torre_n%d" % n, t)
		modelo.set_meta("arquivo", "vil_torre_n%d" % n)
		topo = t.y * float(TORRE_BRASEIRO[n - 1])
		flame.position.y = topo - 0.2
		flame_light.position.y = topo + 0.3
	else:
		# muro erguido pelo jogador: o mesmo trecho da muralha, um pouco mais curto
		var tam: Vector3 = MuralhaScript.MURO_TAM[n - 1]
		modelo = Tripo.objeto(self, "vil_muro_n%d" % n, Vector3(2.4, tam.y, tam.z), PI)
		modelo.set_meta("arquivo", "vil_muro_n%d" % n)
	modelo.set_meta("nivel", n)
	body_mesh = Modelos.malha(modelo)


func _enfeitar(n: int) -> void:
	if n <= 1:
		return
	match kind:
		"torre":
			if n == 3:
				# braseiro maior e a pedra com veios de brasa
				var mat := body_mesh.material_override as StandardMaterial3D
				if mat != null:
					mat.emission_enabled = true
					mat.emission = Color(1.0, 0.45, 0.15)
					mat.emission_texture = mat.albedo_texture
					mat.emission_energy_multiplier = 0.08
					mat.set_meta("brilho_base", 0.08)
					mat.set_meta("cor_brilho", mat.emission)
				Fx.embers(self, Vector3(0, topo, 0), 0.4, 10)
				if flame != null:
					flame.scale = Vector3.ONE * 1.3
				if flame_light != null:
					flame_light.light_energy = 1.8
					flame_light.omni_range = 11.0
		"muro":
			pass
		_:
			if Game.PRODUTORAS.has(kind):
				# o que ela produz empilhado do lado, e um caixote
				var pilha := "pr_pilha_pedra" if kind == "pedreira" else "pr_pilha_madeira"
				Tripo.peca(self, pilha, 0.8, Vector3(-2.9, 0, -1.6), 0.3)
				Tripo.peca(self, "pr_caixote", 0.6, Vector3(2.9, 0, 0.8), 0.4)


func qtd_produzida() -> int:
	var pn: Dictionary = Game.PRODUTORAS_NIVEL[clampi(nivel(), 1, Game.PRODUTORAS_NIVEL.size()) - 1]
	return int(pn["qtd"])


func _intervalo_producao() -> float:
	var pn: Dictionary = Game.PRODUTORAS_NIVEL[clampi(nivel(), 1, Game.PRODUTORAS_NIVEL.size()) - 1]
	return float(pn["intervalo"])


func _produzir(delta: float) -> void:
	if main == null or main.state != "playing" or main.preparo:
		return
	prod_t -= delta
	if prod_t > 0.0:
		return
	var pd: Dictionary = Game.PRODUTORAS[kind]
	prod_t = _intervalo_producao()
	# cada produtora precisa de um morador resgatado trabalhando nela
	var com_gente: bool = main.produtora_tem_morador(self)
	if placa != null:
		placa.text = "%s  ·  +%d %s" % [pd["nome"], qtd_produzida(), pd["recurso"]] if com_gente else "%s  ·  parada: falta um morador" % pd["nome"]
	if not com_gente:
		return
	Game.add(String(pd["recurso"]), qtd_produzida())
	Fx.float_text(global_position + Vector3(0, 3.0, 0), "+%d %s" % [qtd_produzida(), pd["recurso"]], Color(0.85, 0.65, 0.4) if kind == "serraria" else Color(0.8, 0.82, 0.88))


## Armadilha de espinhos: não bloqueia nem é alvo; fere e atordoa quem pisa. Tem poucos usos.
func _build_trap() -> void:
	add_to_group("traps")
	max_health = 1.0
	health = 1.0
	hit_radius = TRAP_RADIUS
	base_color = Color(0.4, 0.32, 0.22)
	body_mesh = Util.mesh(self, Util.cyl(1.0, 1.1, 0.12, 16), base_color, Vector3(0, 0.06, 0))
	spikes = Node3D.new()
	add_child(spikes)
	for i in 7:
		var a := TAU * i / 7.0
		var r := 0.0 if i == 0 else 0.6
		Util.mesh(spikes, Util.cyl(0.0, 0.1, 0.5, 6), Color(0.75, 0.75, 0.78), Vector3(cos(a) * r, 0.3, sin(a) * r))
	spikes.position.y = -0.3


## Laço de corda no chão, com uma estaca: discreto, de um uso só.
func _montar_laco() -> void:
	add_to_group("traps")
	max_health = 1.0
	health = 1.0
	hit_radius = LACO_RAIO
	base_color = Color(0.62, 0.5, 0.32)
	spikes = Node3D.new()
	add_child(spikes)
	# laço de corda com estaca e sininho (assets/modelos/tripo/vil_laco.glb)
	var laco := Tripo.objeto(spikes, "vil_laco", Vector3(1.7, 0, 0))
	body_mesh = Modelos.malha(laco)


## Inimigos no mesmo andar que esta obra (a Fenda e as Arenas ficam 150 m embaixo do mapa).
func _inimigos() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e): return absf(e.global_position.y - global_position.y) < 40.0)


func _laco_process() -> void:
	if health <= 0.0:
		return
	for e in _inimigos():
		var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
		if d < LACO_RAIO - 0.3:
			e.stun(LACO_PRESO + bonus("laco_tempo"), "laco")
			e.mark(LACO_MARCA)
			Fx.float_text(e.global_position + Vector3(0, 2.0, 0), "Preso!", Color(0.95, 0.8, 0.5))
			health = 0.0
			Fx.play("pano", 0.0, 0.1)
			Inimigos.laco_aperta(main, global_position, LACO_RAIO)
			remove_from_group("traps")
			var tw := spikes.create_tween()
			tw.tween_property(spikes, "scale", Vector3(0.3, 1.0, 0.3), 0.15)
			tw.tween_callback(queue_free)
			return


func _trap_process(delta: float) -> void:
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	var hit := false
	for e in _inimigos():
		var d: float = Util.flat_dist(e.global_position, global_position) - float(e.hit_radius)
		if d < TRAP_RADIUS - 0.4:
			hit = true
			break
	if not hit:
		return
	# Mestre das Engenhocas: os espinhos alcançam todos em volta
	var alcance := 3.0 if bonus("engenhocas") > 0.0 else TRAP_RADIUS - 0.4
	mostrar_disparo(alcance)
	if Rede.host():
		Rede.a_todos(&"efeito", ["armadilha", global_position, [get_instance_id(), alcance]])
	for e in _inimigos():
		if Util.flat_dist(e.global_position, global_position) - float(e.hit_radius) < alcance:
			e.take_hit(TRAP_DAMAGE * (1.0 + bonus("espinho_dano")), null)
			e.stun(TRAP_STUN + bonus("espinho_tonto"), "armadilha")
	charges -= 1
	fire_cd = TRAP_REARM
	if charges <= 0:
		get_tree().create_timer(0.45, false).timeout.connect(queue_free)


## Os espinhos sobem e descem (e o anel do Mestre das Engenhocas).
func mostrar_disparo(alcance: float) -> void:
	Inimigos.espinhos_sobem(main, global_position, maxf(alcance, TRAP_RADIUS), alcance > TRAP_RADIUS)
	var tw := spikes.create_tween()
	tw.tween_property(spikes, "position:y", 0.0, 0.05)
	tw.tween_property(spikes, "position:y", -0.3, 0.4)


func _physics_process(delta: float) -> void:
	if kind == "armadilha":
		_trap_process(delta)
		return
	if kind == "laco":
		_laco_process()
		return
	if Game.PRODUTORAS.has(kind):
		_produzir(delta)
		return
	if kind != "torre":
		return
	buff_left -= delta
	if extinguished_left > 0.0:
		extinguished_left -= delta
		if extinguished_left <= 0.0:
			mostrar_apagada(false)
		return
	fire_cd -= delta
	if fire_cd > 0.0:
		return
	var alvos: Array = []
	var longe := TOWER_RANGE * float(Game.TORRES[nivel() - 1]["alcance"])
	for e in _inimigos():
		# Os Pavios andam encobertos de cinza: as torres não os enxergam.
		if e.kind == "pavio":
			continue
		var d := Util.flat_dist(global_position, e.global_position)
		if d < longe:
			alvos.append([d, e])
	if alvos.is_empty():
		fire_cd = OLHAR
		return
	fire_cd = TOWER_INTERVAL
	alvos.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(2 if bonus("engenhocas") > 0.0 else 1, alvos.size()):
		_shoot(alvos[i][1])


func _shoot(target: Node3D) -> void:
	var de := global_position + Vector3(0, topo, 0)
	var ate := target.global_position + Vector3(0, 1.0, 0)
	desenhar_tiro(main, de, ate, brasa_fria, _bolt_hit.bind(target))
	if Rede.host():
		Rede.a_todos(&"efeito", ["tiro_torre", de, [ate, brasa_fria]])


## A bola de fogo da torre (convidado: só ela, sem dano). Some por conta própria: a torre pode cair no meio do voo.
static func desenhar_tiro(raiz: Node, de: Vector3, ate: Vector3, fria: bool, ao_chegar := Callable()) -> void:
	Inimigos.tiro_torre(raiz, de, ate, fria, ao_chegar)


func _bolt_hit(target) -> void:
	if is_instance_valid(target):
		var tn: Dictionary = Game.TORRES[nivel() - 1]
		var dmg: float = TOWER_DAMAGE * float(tn["dano"]) * (1.4 if buff_left > 0.0 else 1.0) * (1.5 if Game.unlocks.has("resina") else 1.0) * (1.3 if main != null and main.tem_bencao("torres_ardentes") else 1.0) * (main.resgates.mult_torre() if main != null else 1.0) * (1.0 + (bonus("bolso_dano") if de_bolso else 0.0)) * (1.0 + (main.coracao_da_vila() if main != null else 0.0))
		if brasa_fria:
			dmg *= DANO_FRIO
		else:
			target.burn(float(tn["queima"]))
		target.take_hit(dmg, self, "" if brasa_fria else "fogo")


func extinguish(seconds: float) -> void:
	extinguished_left = seconds
	mostrar_apagada(true)


## O Pavio apagou a chama (ou ela voltou). O convidado recebe na lista das construções.
func mostrar_apagada(sim: bool) -> void:
	if flame == null or flame.visible != sim:
		return
	flame.visible = not sim
	flame_light.visible = not sim and not brasa_fria
	if sim:
		Inimigos.torre_apaga(main, global_position + Vector3(0, topo, 0))


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	health -= amount * (main.protecao_da_obra(self) if main != null else 1.0)
	if health > 0.0:
		mostrar_golpe(_from)
	else:
		mostrar_queda(_from)
		remove_from_group("village")
		remove_from_group("structures")
		queue_free()
