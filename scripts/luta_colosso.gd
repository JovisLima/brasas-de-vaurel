## A luta de um colosso: escolhe o golpe do kit dele (golpes_colossos.gd), vira o corpo e dá o passo para dentro do
## golpe, avisa no chão, bate, cuida das frentes que correm e das réplicas, e só então o devolve à caminhada até o sino.
## Decisão, dano e tempo só no anfitrião (ou solo); o convidado recebe prepara/acerta/para por Rede ("colosso_luta") e
## toca o mesmo clipe e o mesmo visual (scripts/vfx_golpes/).
extends RefCounted

const Golpes = preload("res://scripts/golpes_colossos.gd")
const Visual = preload("res://scripts/vfx_golpes/base.gd")
const Util = preload("res://scripts/util.gd")

## Quanto o corpo inteiro consegue virar no preparo (rad/s) e até quanto o tronco vira a mais. Quem não tem cintura traz no
## golpe o seu "vira" e leva o preparo quase inteiro para virar, em vez de dois terços dele.
const VIRA := 2.4
const TORCE := 0.5
const TORCE_MAX := 0.9
## Descanso dos golpes na fúria (fração).
const CD_FURIA := 0.68

var chefe: Node3D
var kit := {}
## Golpe em preparo ("" = nenhum) e o lado dele (1 = _d, -1 = _e).
var golpe := ""
var lado := 1.0
var ritmo := 1.0
## Direção e fração do passo que ele dá enquanto prepara.
var passo := Vector3.ZERO
var cds := {}
var ultimos: Array = []
## Zonas já soltas: {"z": zona, "t": s desde a pancada, "foi": [quem já levou]}.
var frentes: Array = []
## Outro módulo assumiu o arremesso e a pancada grande (golpes_elementais.gd nas variantes).
var troca_elemental := false
## Sequência: o golpe que emenda neste (campo "segue" do kit) assim que o corpo soltar.
var _proximo := ""
var _na_vila_agora := false
var _zonas: Array = []
var _yaw0 := 0.0
var _corpo := 0.0
var _tempo := 0.0
var _passou := 0.0
var _preparo: Node3D


func _init(dono: Node3D) -> void:
	chefe = dono
	kit = Golpes.kit(dono.kind)
	# começa sem despejar os grandes todos de uma vez
	for n in kit:
		cds[n] = float(kit[n].get("cd", 0.0)) * randf_range(0.45, 0.7)


## Tem kit próprio e modelo com esqueleto?
func tem() -> bool:
	return not kit.is_empty()


# ---------------------------------------------------------------- escolha (anfitrião)

## Tenta começar um golpe agora. `na_vila`: chegou no portão, na torre ou no Sino (bate mesmo sem ninguém por perto).
func tentar(na_vila: bool) -> bool:
	var vitima: Node3D = chefe._jogador_perto(40.0)
	var d := INF
	if vitima != null:
		d = Util.flat_dist(vitima.global_position, chefe.global_position) - float(vitima.hit_radius)
	var alvo: Node3D = vitima
	if na_vila and d > chefe.reach + 3.5:
		alvo = chefe.target
		if not chefe._alive(alvo):
			return false
		d = Util.flat_dist(_onde(alvo), chefe.global_position) - float(alvo.hit_radius)
	if alvo == null:
		return false
	var pode := _opcoes(d, alvo == chefe.target and not alvo.is_in_group("players"))
	if pode.is_empty():
		return false
	var nome := _sortear(pode)
	_na_vila_agora = not alvo.is_in_group("players")
	comecar(nome, alvo, bool(pode[nome]))
	return true


## Emenda o próximo da sequência, com o outro braço (ou pé), em quem estiver mais perto. Ninguém à mão: a sequência acaba.
func _emendar() -> void:
	var nome := _proximo
	_proximo = ""
	var g: Dictionary = kit[nome]
	var vitima: Node3D = chefe._jogador_perto(float(g["ate"]) + 6.0)
	if vitima == null:
		return
	var d := Util.flat_dist(vitima.global_position, chefe.global_position) - float(vitima.hit_radius)
	var metros := _metros(g)
	comecar(nome, vitima, metros > 0.0 and _tem_chao(metros) and d - metros >= float(g["de"]), -lado)


func _onde(alvo: Node3D) -> Vector3:
	return alvo.ponto_de_ataque(chefe.global_position) if "portao" in alvo and alvo.portao else alvo.global_position


## Quem pode ser usado: {nome: anda?}. Um golpe "grande" pronto passa na frente de todos.
func _opcoes(d: float, vila: bool) -> Dictionary:
	var pode := {}
	var grandes := {}
	for n in kit:
		var g: Dictionary = kit[n]
		if bool(g.get("corrente", false)) or chefe.fase < int(g.get("fase", 1)) or float(cds.get(n, 0.0)) > 0.0 or (troca_elemental and bool(g.get("troca", false))):
			continue
		if vila:
			if bool(g.get("vila", false)):
				pode[n] = false
			continue
		var anda := false
		var metros := _metros(g)
		if metros > 0.0 and _tem_chao(metros) and d - metros >= float(g["de"]) and d - metros <= float(g["ate"]):
			anda = true
		elif d < float(g["de"]) or d > float(g["ate"]):
			continue
		if bool(g.get("grande", false)):
			grandes[n] = anda
		else:
			pode[n] = anda
	return grandes if not grandes.is_empty() else pode


## Nunca repete o último; com três ou mais à mão, também não o penúltimo.
func _sortear(pode: Dictionary) -> String:
	var nomes: Array = pode.keys()
	for i in ultimos.size():
		if nomes.size() > (1 if i == 0 else 2):
			nomes.erase(ultimos[i])
	var soma := 0.0
	for n in nomes:
		soma += float(kit[n].get("peso", 1.0))
	var r := randf() * soma
	for n in nomes:
		r -= float(kit[n].get("peso", 1.0))
		if r <= 0.0:
			return n
	return nomes[-1]


func _ritmo_agora() -> float:
	return clampf(chefe.speed / maxf(0.1, float(chefe.KINDS[chefe.kind]["vel"].x)), 0.8, 1.5)


## Quanto ele avança durante o preparo deste golpe.
func _metros(g: Dictionary) -> float:
	return chefe.speed * float(g.get("anda", 0.0)) * float(g["bate"]) / 30.0 / _ritmo_agora()


## Cabe um passo de `metros` sem entrar no portão, no Sino ou sair da ponte?
func _tem_chao(metros: float) -> bool:
	if chefe._ponte != null and is_instance_valid(chefe._ponte):
		return false
	var alvo = chefe.target
	if not chefe._alive(alvo) or alvo.is_in_group("players"):
		return true
	return Util.flat_dist(_onde(alvo), chefe.global_position) - float(alvo.hit_radius) - chefe.reach > metros


# ---------------------------------------------------------------- golpe (anfitrião)

## `do_lado`: 1 ou -1 para escolher o braço; 0 = o do lado do alvo.
func comecar(nome: String, alvo: Node3D, anda: bool, do_lado: float = 0.0) -> void:
	var g: Dictionary = kit[nome]
	_proximo = ""
	ritmo = _ritmo_agora()
	_tempo = float(g["bate"]) / 30.0 / ritmo
	golpe = nome
	ultimos.push_front(nome)
	ultimos.resize(mini(ultimos.size(), 2))
	cds[nome] = float(g.get("cd", 0.0)) * (1.0 if not chefe.enfurecido() else CD_FURIA)
	var metros := _metros(g) if anda else 0.0
	var aqui := chefe.global_position
	var onde := _onde(alvo)
	if alvo.is_in_group("players"):
		onde += alvo.velocity * float(g.get("antecipa", 0.0))
	_yaw0 = chefe.visual.rotation.y
	# mira de onde ele vai estar na pancada: o passo muda o ângulo, então acerta em duas voltas
	var centro := aqui
	var tronco := 0.0
	var torce := float(g.get("torce", TORCE))
	for volta in 3:
		var para := onde - centro
		para.y = 0.0
		if para.length() < 0.5:
			para = Vector3.FORWARD.rotated(Vector3.UP, _yaw0)
		var giro := wrapf(Util.yaw_for(para.normalized()) - _yaw0, -PI, PI)
		tronco = clampf(giro * 0.5, -torce, torce)
		var cabe := float(g.get("vira", VIRA)) * _tempo * 0.62
		_corpo = clampf(giro - tronco, -cabe, cabe)
		if torce > 0.0:
			tronco = clampf(giro - _corpo, -TORCE_MAX, TORCE_MAX)
		passo = Vector3.FORWARD.rotated(Vector3.UP, _yaw0 + _corpo * 0.55)
		centro = aqui + passo * metros
	if metros <= 0.0:
		passo = Vector3.ZERO
	var rumo := Vector3.FORWARD.rotated(Vector3.UP, _yaw0 + _corpo + tronco)
	# o braço do lado do alvo; de frente, o do pé que está no chão
	lado = 1.0
	if bool(g.get("lados", false)):
		lado = 1.0 if tronco + _corpo * 0.5 > 0.45 else -1.0 if tronco + _corpo * 0.5 < -0.45 else (1.0 if chefe.modelo.fase_da_passada() < 0.5 else -1.0)
		if do_lado != 0.0:
			lado = do_lado
	var alvos: Array = []
	for z in g["zonas"]:
		if String(z.get("em", "")) == "cada":
			alvos = _de_cada_um(g)
	if alvos.is_empty():
		alvos = [onde]
	_zonas = Golpes.zonas(g, centro, rumo, lado, chefe.visual.scale.x, alvos, chefe.damage, 1.25 if chefe.enfurecido() else 1.0)
	if bool(g.get("no_ritmo", false)):
		for i in _zonas.size():
			var z: PackedFloat32Array = _zonas[i]
			z[Golpes.T] /= ritmo
			_zonas[i] = z
	_passou = 0.0
	chefe.golpe = nome
	chefe.windup_left = _tempo
	chefe.passo_preparo = 1.0 if metros > 0.0 else 0.0
	chefe.attack_cd = maxf(chefe.attack_interval, _tempo + _segura(g) + 0.35)
	var clipe := String(g["clipe"])
	if bool(g.get("lados", false)):
		clipe += "_d" if lado > 0.0 else "_e"
	if metros <= 0.0 and float(g.get("anda", 0.0)) > 0.0:
		clipe += "_p"
	var args := [nome, lado, ritmo, _tempo, _zonas, clipe, tronco, float(g["solta"]) / 30.0 / ritmo]
	mostrar_preparo(args)
	_mandar("prepara", args)


## Onde cada jogador ao alcance vai estar (no máximo 6), o mais perto primeiro.
func _de_cada_um(g: Dictionary) -> Array:
	var r: Array = []
	for p in Util.no_andar(chefe.global_position, chefe.get_tree().get_nodes_in_group("players")):
		if not p.dead and Util.flat_dist(p.global_position, chefe.global_position) < float(g["ate"]):
			r.append(p.global_position + p.velocity * float(g.get("antecipa", 0.0)))
	return r.slice(0, 6)


## Quanto fica plantado depois da pancada (s).
func _segura(g: Dictionary) -> float:
	return maxf(0.0, float(g["solta"]) - float(g["bate"])) / 30.0 / ritmo


## Velocidade do passo durante o preparo (boss._passo_no_preparo).
func andar() -> Vector3:
	return passo * chefe.speed if golpe != "" else Vector3.ZERO


func bater() -> void:
	if golpe == "":
		return
	var nome := golpe
	golpe = ""
	chefe.golpe = ""
	passo = Vector3.ZERO
	chefe.parado_left = maxf(chefe.parado_left, _segura(kit[nome]))
	var juntos: Array = []
	for z in _zonas:
		if z[Golpes.DANO] <= 0.0:
			continue
		frentes.append({"z": z, "t": 0.0, "foi": juntos if bool(kit[nome].get("um_so", false)) else [], "golpe": nome})
	var args := [nome, lado, ritmo, _zonas]
	mostrar_acerto(args)
	_mandar("acerta", args)
	_frentes(0.0)
	_na_vila()
	chefe.ao_bater(nome, _zonas)
	# no portão e no Sino não emenda: o cerco continua no passo de sempre
	var segue := String(kit[nome].get("segue", ""))
	if segue != "" and not _na_vila_agora and chefe.fase >= int(kit[nome].get("segue_fase", 1)):
		_proximo = segue


## Portões, torres e o Sino sentem qualquer golpe igual, em volta dele todo: o cerco não muda com o sorteio.
func _na_vila() -> void:
	for n in chefe.get_tree().get_nodes_in_group("village"):
		if chefe._alive(n) and not chefe._so_muro(n) and Util.flat_dist(n.global_position, chefe.global_position) - float(n.hit_radius) < chefe.reach + 2.5:
			n.take_damage(chefe.damage, chefe)


## A cada passo da física, no anfitrião.
func processar(delta: float) -> void:
	for n in cds:
		cds[n] = float(cds[n]) - delta
	if golpe != "" and chefe.windup_left > 0.0:
		_passou += delta
		var k := _passou / _tempo
		chefe.visual.rotation.y = _yaw0 + _corpo * (smoothstep(0.02, 0.92, k) if kit[golpe].has("vira") else smoothstep(0.06, 0.72, k))
	elif _proximo != "" and chefe.livre():
		_emendar()
	_frentes(delta)


func _frentes(delta: float) -> void:
	if frentes.is_empty():
		return
	var vivos: Array = []
	for p in Util.no_andar(chefe.global_position, chefe.get_tree().get_nodes_in_group("players")):
		if chefe._alive(p):
			vivos.append(p)
	for f in frentes:
		f["t"] += delta
		var z: PackedFloat32Array = f["z"]
		for p in vivos:
			if p in f["foi"] or not Golpes.pega(z, p.global_position, float(p.hit_radius), f["t"]):
				continue
			f["foi"].append(p)  # quem rolou por dentro também: a frente já passou por ele
			p.take_damage(z[Golpes.DANO], chefe)
			chefe.ao_acertar(f["golpe"], p)
	frentes = frentes.filter(func(f: Dictionary) -> bool: return f["t"] <= Golpes.fim(f["z"]) + 0.001)


## Tonto ou caído no meio do preparo: o golpe não sai (o que já saiu continua correndo).
func parar() -> void:
	var estava := golpe != ""
	_proximo = ""
	golpe = ""
	chefe.golpe = ""
	passo = Vector3.ZERO
	if estava:
		mostrar_parada()
		_mandar("para", [])


func _mandar(o_que: String, args: Array) -> void:
	if Rede.host():
		Rede.a_todos(&"efeito", ["colosso_luta", chefe.global_position, [chefe.get_instance_id(), o_que, args]])


# ---------------------------------------------------------------- visual (todas as máquinas)

func da_rede(o_que: String, args: Array) -> void:
	match o_que:
		"prepara":
			mostrar_preparo(args)
		"acerta":
			mostrar_acerto(args)
		"para":
			mostrar_parada()


func mostrar_preparo(args: Array) -> void:
	Visual.cancela(_preparo)
	chefe.golpe_visual(String(args[0]), float(args[3]))
	if chefe._tripo():
		chefe.modelo.golpe_inteiro(String(args[5]), float(args[2]), float(args[6]), float(args[3]), float(args[7]))
	_preparo = Visual.preparar(chefe, String(args[0]), float(args[1]), float(args[2]), float(args[3]), args[4])


func mostrar_acerto(args: Array) -> void:
	_preparo = null  # daqui em diante ele termina sozinho
	if chefe._tripo():
		chefe.modelo.travar(0.09)
	Visual.acertar(chefe, String(args[0]), float(args[1]), float(args[2]), args[3])
	var j = chefe.main.get("player") if chefe.main != null else null
	if is_instance_valid(j) and "empurrao" in j:
		var t := Tranco.new()
		t.jogador = j
		t.zonas = args[3].filter(func(z: PackedFloat32Array) -> bool: return z[Golpes.DANO] > 0.0)
		t.lado = float(args[1])
		t.um_so = bool(kit.get(String(args[0]), {}).get("um_so", false))
		chefe.main.add_child(t)


func mostrar_parada() -> void:
	Visual.cancela(_preparo)
	_preparo = null
	if chefe._tripo():
		chefe.modelo.parar_golpe()


## O tranco de quem leva o golpe: ele é jogado para onde a pancada ia, e a câmera vai junto. Quem manda na posição de um
## jogador é a máquina dele, então cada uma cuida só do seu, com as mesmas zonas da mensagem. Rolar escapa.
class Tranco extends Node:
	## Velocidade (m/s) com que ele sai, da pancada fraca à mais forte: uns 0,4 a 1,4 m de chão (player.gd freia).
	const JOGA := Vector2(4.5, 8.5)
	var jogador: Node3D
	var zonas: Array
	var lado := 1.0
	var um_so := false
	var _t := 0.0

	func _physics_process(delta: float) -> void:
		var faltam: Array = []
		for z in zonas:
			if is_instance_valid(jogador) and not jogador.dead and Golpes.pega(z, jogador.global_position, float(jogador.hit_radius), _t):
				if jogador.esquiva_left <= 0.0:
					_joga(z)
				if um_so:
					faltam.clear()
					break
			elif _t <= Golpes.fim(z):
				faltam.append(z)
		zonas = faltam
		_t += delta
		if zonas.is_empty():
			queue_free()

	func _joga(z: PackedFloat32Array) -> void:
		var para := Vector3(cos(z[Golpes.ANG]), 0, sin(z[Golpes.ANG]))
		var fora: Vector3 = jogador.global_position - Golpes.centro(z)
		fora.y = 0.0
		if int(z[Golpes.FORMA]) != Golpes.LINHA and fora.length() > 0.3:
			para = fora.normalized()
			if int(z[Golpes.FORMA]) == Golpes.CONE and z[Golpes.VEL] <= 0.0:  # varrida: vai com o braço
				para = (para * 0.5 + Vector3(-para.z, 0, para.x) * lado).normalized()
		var forca := clampf(z[Golpes.DANO] / (float(jogador.max_health) * 0.3), 0.35, 1.0)
		jogador.empurrao = para * lerpf(JOGA.x, JOGA.y, forca)
		Fx.tranco(para, forca)
