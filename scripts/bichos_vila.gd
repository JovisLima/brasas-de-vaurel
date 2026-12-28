## Bichos pequenos: galinhas ciscando, o cachorro da vila (Caramelo), o gato, corvos que levantam voo
## quando alguém chega perto e borboletas nas flores. É tudo enfeite: não têm vida, não entram na luta
## e não mandam nada pela rede. No coop cada computador anima os seus (o canteiro das galinhas, os
## lugares do gato e dos corvos são os mesmos, porque saem da semente do mundo).
extends Node3D

const Util = preload("res://scripts/util.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Bicho = preload("res://scripts/bicho_pequeno.gd")

const GALINHAS := 6
const TINTAS_GALINHA := [Color(1, 1, 1, 0), Color(0.98, 0.93, 0.84, 0.75), Color(1, 1, 1, 0), Color(0.42, 0.36, 0.38, 0.7), Color(0.85, 0.5, 0.32, 0.5), Color(0.95, 0.9, 0.8, 0.6)]
## Quanto as galinhas se afastam do canteiro e a que distância levam susto de quem corre.
const RAIO_CISCAR := 3.6
const SUSTO := 1.7
## Corvos: levantam quando alguém chega a tantos metros e voltam quando não há ninguém por perto.
const CORVO_SUSTO := 9.0
const CORVO_VOLTA := 22.0
const BORBOLETAS := 220
## Além desta distância do jogador a vila (e cada bando) nem é processada.
const LONGE := 75.0

var main
var canteiro := Vector3.ZERO
var galinhas: Array = []  # [{no, estado, t, alvo, vel, casa}]
var cao: Dictionary = {}
var gato: Dictionary = {}
var lugares_gato: Array = []
## Bandos de corvos: [{pos, aves: [{chao, voo, base, giro, t, ...}], estado, t}]
var bandos: Array = []
var borboletas: MultiMeshInstance3D
var _dia := 1.0
var _som := 0.0
var _pos_ant := {}
var _rapidos: Array = []


func montar() -> void:
	name = "BichosVila"
	set_meta("relevo", true)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 4409
	_montar_galinheiro(rng)
	_montar_cao_e_gato(rng)
	_montar_corvos(rng)
	_montar_borboletas(rng)


# ---------------------------------------------------------------- lugares

func _livre(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < main.MURO_RAIO - 1.8 and main.multidao.vao(p) > 0.12


func _montar_galinheiro(rng: RandomNumberGenerator) -> void:
	canteiro = main.moradores.canteiro_galinhas
	if canteiro == Vector3.INF:
		return
	for i in GALINHAS + 1:
		var galo := i == GALINHAS
		var a := rng.randf() * TAU
		var p := canteiro + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 2.6)
		if not _livre(p):
			p = canteiro
		var n := Bicho.criar(self, "galo" if galo else "galinha", rng.randf_range(0.9, 1.1), Color(1, 1, 1, 0) if galo else TINTAS_GALINHA[i % TINTAS_GALINHA.size()])
		n.position = p
		n.rotation.y = rng.randf() * TAU
		galinhas.append({"no": n, "estado": "cisca", "t": rng.randf_range(0.5, 4.0), "alvo": p, "vel": 0.0, "galo": galo})


func _montar_cao_e_gato(rng: RandomNumberGenerator) -> void:
	var perto_fogo: Vector3 = main.pesca.FOGUEIRA_POS
	var n := Bicho.criar(self, "cachorro")
	n.position = perto_fogo + Vector3(-1.6, 0, 1.4)
	cao = {"no": n, "estado": "parado", "t": 2.0, "alvo": n.position, "vel": 0.0, "trilha": [], "latiu": 0.0}
	# o gato troca de lugar ao sol: perto do fogo, na porta das casas e ao lado das bancas
	lugares_gato = [perto_fogo + Vector3(1.0, 0, 1.75)]
	for c in main.vila_arte.casas:
		var frente := Basis(Vector3.UP, float(c["giro"])) * Vector3(0, 0, 1)
		var fora := 1.9 if c["tipo"] == "banca" else float(main.vila_arte.TIPOS[c["tipo"]]["fundo"]) * 0.5 + 1.5
		var p: Vector3 = c["pos"] + frente * fora + frente.cross(Vector3.UP) * 1.0
		p.y = 0.0
		if _livre(p):
			lugares_gato.append(p)
	var i := rng.randi() % lugares_gato.size()
	var sentado := Bicho.criar(self, "gato_sentado")
	var em_pe := Bicho.criar(self, "gato")
	for g in [sentado, em_pe]:
		g.position = lugares_gato[i]
	em_pe.visible = false
	gato = {"no": em_pe, "sentado": sentado, "estado": "sentado", "t": rng.randf_range(15.0, 30.0), "vel": 0.0, "trilha": [], "miou": 0.0}


# ---------------------------------------------------------------- quem assusta

## Corpos que os bichos percebem: jogadores deste computador e do coop, com a velocidade medida.
func _medir_corpos(delta: float) -> void:
	_rapidos.clear()
	for p in [main.player] + main.remotos.values():
		if p == null or not is_instance_valid(p) or p.dead:
			continue
		var id: int = p.get_instance_id()
		var antes: Vector3 = _pos_ant.get(id, p.global_position)
		var v := Util.flat_dist(antes, p.global_position) / maxf(delta, 0.001)
		_pos_ant[id] = p.global_position
		_rapidos.append([p.global_position, v if v < 30.0 else 0.0])


func _mais_perto(pos: Vector3, correndo: bool = false) -> Array:
	var melhor := [Vector3.INF, 0.0, INF]
	for c in _rapidos:
		if correndo and float(c[1]) < 2.5:
			continue
		var d := Util.flat_dist(c[0], pos)
		if d < float(melhor[2]):
			melhor = [c[0], c[1], d]
	return melhor


func _process(delta: float) -> void:
	if main == null or main.player == null or not is_instance_valid(main.player) or delta <= 0.0:
		return
	_medir_corpos(delta)
	_som -= delta
	var eu: Vector3 = main.player.global_position
	var longe_daqui: bool = eu.y < -100.0  # na Fenda ou na Arena
	var h: float = main.moradores.hora()
	_dia = move_toward(_dia, 0.0 if main.is_night or main.state != "playing" and not main.preparo and h < 0.0 else 1.0, delta * 0.4)
	if borboletas != null:
		borboletas.visible = _dia > 0.02 and not longe_daqui
		(borboletas.material_override as ShaderMaterial).set_shader_parameter("dia", _dia)
	var na_vila := not longe_daqui and Util.flat_dist(eu, Vector3.ZERO) < LONGE
	visible = not longe_daqui
	if na_vila:
		_galinhas(delta, h)
		_cachorro(delta, h)
		_gato(delta)
	for b in bandos:
		if not longe_daqui and (Util.flat_dist(eu, b["pos"]) < LONGE or b["estado"] != "chao"):
			_bando(b, delta)


## Anda até `alvo`; devolve true quando chegou. Não atravessa casa nem banca.
func _ir(d: Dictionary, alvo: Vector3, vel: float, delta: float, chega: float = 0.12) -> bool:
	var n: Node3D = d["no"]
	var para := alvo - n.position
	para.y = 0.0
	if para.length() < chega:
		d["vel"] = 0.0
		return true
	var dir := para.normalized()
	var p := n.position + dir * minf(vel * delta, para.length())
	if not _livre(p) and _livre(n.position):
		d["vel"] = 0.0
		return true
	if is_same(d, cao) or is_same(d, gato):
		# cachorro e gato passam ao lado das pessoas, não por dentro
		p = main.multidao.fora_das_pessoas(p, 0.22)
	n.position = p
	n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(dir), clampf(delta * 9.0, 0.0, 1.0))
	d["vel"] = vel
	return false


# ---------------------------------------------------------------- galinhas

func _galinhas(delta: float, h: float) -> void:
	# à tardinha voltam para o canteiro e, de noite, dormem recolhidas
	var recolhe: bool = h < 0.0 or h >= main.moradores.RECOLHER
	var milho: Vector3 = main.moradores.onde_joga_milho()
	for g in galinhas:
		var n: Node3D = g["no"]
		n.visible = not recolhe
		if recolhe:
			n.position = canteiro
			continue
		g["t"] = float(g["t"]) - delta
		var susto := _mais_perto(n.position, true)
		var foge_de: Vector3 = susto[0] if float(susto[2]) < SUSTO else Vector3.INF
		if foge_de == Vector3.INF and not cao.is_empty() and float(cao["vel"]) > 2.5 and Util.flat_dist(cao["no"].position, n.position) < 1.1:
			foge_de = cao["no"].position
		if foge_de != Vector3.INF and g["estado"] != "foge":
			g["estado"] = "foge"
			g["t"] = randf_range(0.7, 1.2)
			var dir: Vector3 = (n.position - foge_de)
			dir.y = 0.0
			dir = (dir.normalized() if dir.length() > 0.05 else Vector3.RIGHT).rotated(Vector3.UP, randf_range(-0.7, 0.7))
			var alvo := n.position + dir * 3.2
			for k in 6:
				if _livre(alvo) and main.moradores._reta_livre(n.position, alvo):
					break
				dir = dir.rotated(Vector3.UP, 0.9)
				alvo = n.position + dir * 2.2
			g["alvo"] = alvo
			Bichos.penas(main, n.position + Vector3(0, 0.4, 0), 4, Color(0.86, 0.74, 0.58), 0.4)
			Bichos.terra(main, n.position, 0.4, -dir)
			_tocar("galinha_susto", n.position, -7.0, 0.7)
		n.agitar = 1.0 if g["estado"] == "foge" else 0.0
		match String(g["estado"]):
			"foge":
				n.abaixar = 0.0
				if _ir(g, g["alvo"], 3.0, delta) or float(g["t"]) <= 0.0:
					g["estado"] = "olha"
					g["t"] = randf_range(0.6, 1.4)
			"anda":
				n.abaixar = 0.0
				if _ir(g, g["alvo"], 0.75 if milho == Vector3.INF else 1.7, delta) or float(g["t"]) <= 0.0:
					g["estado"] = "cisca"
					g["t"] = randf_range(1.6, 5.0)
			_:
				g["vel"] = 0.0
				# cisca em pedaços: bica, levanta a cabeça, olha em volta
				n.abaixar = 1.0 if g["estado"] == "cisca" and fmod(float(g["t"]), 1.7) > 0.5 else 0.0
				if float(g["t"]) <= 0.0:
					g["estado"] = "anda" if randf() < 0.75 else "olha"
					g["t"] = randf_range(2.0, 5.0)
					var centro := milho if milho != Vector3.INF else canteiro
					var raio := 1.5 if milho != Vector3.INF else RAIO_CISCAR
					if h > 0.8:
						raio = 1.2
					var a := randf() * TAU
					var alvo := centro + Vector3(cos(a), 0, sin(a)) * randf_range(0.5, raio)
					g["alvo"] = alvo if _livre(alvo) and main.moradores._reta_livre(n.position, alvo) else n.position
					if randf() < 0.3:
						_tocar("galinha", n.position, -15.0, 2.5)
		n.mexer(delta, float(g["vel"]))


func _tocar(som: String, pos: Vector3, vol: float, espera: float) -> void:
	if _som > 0.0:
		return
	_som = espera
	Fx.play_em(som, pos + Vector3(0, 0.3, 0), vol, 0.1)


# ---------------------------------------------------------------- cachorro

## O Caramelo anda atrás do Joca, recebe quem chega na vila abanando o rabo, late para inimigo
## dentro da muralha e, à noite, fica ao lado do fogo.
## Enfumado que o cachorro está vendo (conferido umas 7 vezes por segundo: passa por todos os monstros do mapa).
var _visto := Vector3.INF
var _visto_left := 0.0

func _cachorro(delta: float, h: float) -> void:
	if cao.is_empty() or _abrigar(cao, "Joca", delta):
		return
	var n: Node3D = cao["no"]
	cao["t"] = float(cao["t"]) - delta
	cao["latiu"] = float(cao["latiu"]) - delta
	var alvo := Vector3.INF
	var chega := 1.5
	var vel := 1.9
	n.agitar = 0.25
	n.abaixar = 0.0
	_visto_left -= delta
	if _visto_left <= 0.0:
		_visto_left = 0.15
		_visto = _inimigo_na_vila(n.position)
	var inimigo := _visto
	var gente := _mais_perto(n.position)
	var olhar := Vector3.INF
	if inimigo != Vector3.INF:
		# late de longe, sem encostar
		olhar = inimigo
		n.agitar = 0.0
		var d := Util.flat_dist(inimigo, n.position)
		if d < 4.5:
			alvo = n.position + (n.position - inimigo).normalized() * 3.0
			vel = 3.6
			chega = 0.2
		if float(cao["latiu"]) <= 0.0 and d < 16.0:
			cao["latiu"] = randf_range(0.7, 1.6)
			Fx.play_em("cao", n.position + Vector3(0, 0.5, 0), -3.0, 0.08)
	elif float(gente[2]) < 7.0 and String(cao["estado"]) != "cansou":
		# festa para o jogador por um tempo; depois volta para a vida dele
		if String(cao["estado"]) != "festa":
			cao["estado"] = "festa"
			cao["t"] = randf_range(8.0, 13.0)
			if float(cao["latiu"]) <= 0.0:
				cao["latiu"] = 20.0
				Fx.play_em("cao", n.position + Vector3(0, 0.5, 0), -7.0, 0.08, 1.12)
		alvo = gente[0]
		olhar = gente[0]
		vel = 3.4 if float(gente[2]) > 3.0 else 2.0
		n.agitar = 1.0
		if float(cao["t"]) <= 0.0:
			cao["estado"] = "cansou"
			cao["t"] = randf_range(18.0, 30.0)
	else:
		if String(cao["estado"]) == "festa" or (String(cao["estado"]) == "cansou" and float(cao["t"]) <= 0.0):
			cao["estado"] = "parado"
		var joca: Node3D = main.moradores.no_de("Joca")
		if h >= 0.0 and h < main.moradores.RECOLHER and joca != null and joca.visible:
			alvo = joca.global_position
			olhar = alvo
			vel = 1.9 if Util.flat_dist(alvo, n.position) < 3.5 else 3.8
		else:
			alvo = main.pesca.FOGUEIRA_POS + Vector3(-1.6, 0, 1.4)
			chega = 0.25
			olhar = main.pesca.FOGUEIRA_POS
			n.abaixar = 0.35
		if Util.flat_dist(n.position, n.get_meta("cheira", Vector3.ZERO)) > 6.0:
			n.set_meta("cheira", n.position)
		elif float(cao["vel"]) <= 0.0 and h >= 0.0:
			n.abaixar = 0.85 if fmod(Time.get_ticks_msec() * 0.001, 9.0) < 2.5 else 0.0
	_seguir(cao, alvo, vel, delta, chega)
	if float(cao["vel"]) <= 0.0 and olhar != Vector3.INF:
		var dir := olhar - n.position
		dir.y = 0.0
		if dir.length() > 0.1:
			n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(dir.normalized()), clampf(delta * 5.0, 0.0, 1.0))
	n.mexer(delta, float(cao["vel"]))


## Na chuva o cachorro e o gato também correm para casa, a de `quem`, e saem quando ela passa. true = é o que
## ele está fazendo agora.
func _abrigar(d: Dictionary, quem: String, delta: float) -> bool:
	var n: Node3D = d["no"]
	var quer: bool = main.fogos.chove()
	var fase := String(d.get("abrigo", ""))
	if fase == "" and not quer:
		return false
	var porta: Vector3 = main.abrigo.soleira(quem)[0]
	d["vel"] = 0.0
	match fase:
		"":
			d["trilha"] = []
			fase = "indo"
		"indo":
			if not quer:
				fase = ""
			elif _seguir(d, porta, 3.8, delta, 0.45):
				fase = "entra"
		"entra", "sai":
			if main.abrigo.abrir(quem):
				var para: Vector3 = (main.abrigo.la_dentro(quem) if fase == "entra" else porta) - n.position
				para.y = 0.0
				d["vel"] = 1.4
				n.position += para.limit_length(1.4 * delta)
				if para.length() > 0.08:
					n.rotation.y = lerp_angle(n.rotation.y, Util.yaw_for(para.normalized()), clampf(delta * 9.0, 0.0, 1.0))
				else:
					fase = "dentro" if fase == "entra" else ""
		"dentro":
			if not quer:
				fase = "sai"
	d["abrigo"] = fase
	n.visible = fase != "dentro"
	n.agitar = 0.0
	n.abaixar = 0.0
	n.mexer(delta, float(d["vel"]))
	return true


## Vai até o alvo desviando das casas (o mesmo caminho dos moradores); refaz o caminho de vez em quando.
func _seguir(d: Dictionary, alvo: Vector3, vel: float, delta: float, chega: float) -> bool:
	var n: Node3D = d["no"]
	if alvo == Vector3.INF or Util.flat_dist(alvo, n.position) <= chega:
		d["vel"] = 0.0
		return true
	d["refaz"] = float(d.get("refaz", 0.0)) - delta
	if float(d["refaz"]) <= 0.0 or (d["trilha"] as Array).is_empty():
		d["refaz"] = 0.7
		# fora da muralha ele espera na beira: não passa pelo portão
		var ate := alvo
		var r := Vector2(ate.x, ate.z).length()
		if r > main.MURO_RAIO - 2.5:
			ate = ate * ((main.MURO_RAIO - 2.5) / r)
		ate.y = 0.0
		d["trilha"] = main.moradores._a_estrela(n.position, ate).slice(1)
	if (d["trilha"] as Array).is_empty():
		d["vel"] = 0.0
		return true
	if _ir(d, d["trilha"][0], vel, delta, 0.15):
		(d["trilha"] as Array).pop_front()
	return false


func _inimigo_na_vila(pos: Vector3) -> Vector3:
	if not main.is_night:
		return Vector3.INF
	var melhor := Vector3.INF
	var md := 18.0
	var lista: Array = main.inimigos_rede.values() if Rede.cliente() else get_tree().get_nodes_in_group("enemies")
	for e in lista:
		if not is_instance_valid(e) or e.is_guard or Util.flat_dist(e.global_position, Vector3.ZERO) > main.MURO_RAIO + 4.0:
			continue
		var d := Util.flat_dist(e.global_position, pos)
		if d < md:
			md = d
			melhor = e.global_position
	return melhor


# ---------------------------------------------------------------- gato

func _gato(delta: float) -> void:
	if gato.is_empty() or lugares_gato.is_empty():
		return
	var n: Node3D = gato["no"]
	var s: Node3D = gato["sentado"]
	gato["t"] = float(gato["t"]) - delta
	gato["miou"] = float(gato["miou"]) - delta
	if String(gato["estado"]) != "sentado" and _abrigar(gato, "Rosa Sal", delta):
		return
	if String(gato["estado"]) == "sentado":
		s.mexer(delta, 0.0)
		var perto := _mais_perto(s.position)
		if float(perto[2]) < 2.4 and float(gato["miou"]) <= 0.0:
			gato["miou"] = randf_range(14.0, 30.0)
			Fx.play_em("gato", s.position + Vector3(0, 0.4, 0), -9.0, 0.08)
		var corre := _mais_perto(s.position, true)
		if float(gato["t"]) <= 0.0 or float(corre[2]) < 1.0 or main.fogos.chove():
			gato["estado"] = "anda"
			gato["pressa"] = float(corre[2]) < 1.0
			gato["alvo"] = lugares_gato[randi() % lugares_gato.size()]
			gato["trilha"] = []
			n.position = s.position
			n.rotation = s.rotation
			s.visible = false
			n.visible = true
		return
	var chegou := _seguir(gato, gato["alvo"], 3.6 if gato.get("pressa", false) else 1.0, delta, 0.2)
	n.mexer(delta, float(gato["vel"]))
	if chegou:
		gato["estado"] = "sentado"
		gato["t"] = randf_range(20.0, 45.0)
		s.position = n.position
		# senta de frente para o meio da praça
		s.rotation.y = Util.yaw_for((-n.position).normalized()) + randf_range(-0.6, 0.6)
		n.visible = false
		s.visible = true


# ---------------------------------------------------------------- corvos

func _montar_corvos(rng: RandomNumberGenerator) -> void:
	var lugares: Array = []
	if main.encontros != null:
		for c in main.encontros.acampamentos:
			lugares.append(c["pos"])
	# e na beira das trilhas, longe da vila
	for t in main.relevo._trilhas:
		if not t.has("pts") or float(t["comp"]) < 40.0:
			continue
		var em: Array = main.relevo.ponto_trilha(t, float(t["comp"]) * rng.randf_range(0.35, 0.8))
		var lado := Vector3(-em[1].z, 0, em[1].x) * (1.0 if rng.randf() < 0.5 else -1.0)
		lugares.append(em[0] + lado * rng.randf_range(4.0, 6.0))
	for pos in lugares:
		if bandos.size() >= 14:
			break
		if main.plateau_at(pos) == null or main.em_lago(pos, 2.0) or main.altura(pos) < main.relevo.MAR_NIVEL + 1.5:
			continue
		var raiz := Node3D.new()
		raiz.set_meta("relevo", true)
		add_child(raiz)
		var b := {"pos": pos, "aves": [], "estado": "chao", "t": 0.0, "no": raiz}
		for i in rng.randi_range(3, 5):
			var a := rng.randf() * TAU
			var p: Vector3 = pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 3.0)
			p.y = main.altura(p)
			var chao := Bicho.criar(raiz, "corvo", rng.randf_range(0.9, 1.1))
			chao.position = p
			chao.rotation.y = rng.randf() * TAU
			var voo := Bicho.criar(raiz, "corvo_voando", chao.tam / 0.52)
			voo.visible = false
			voo.definir_ciclo(rng.randf() * TAU)
			b["aves"].append({"chao": chao, "voo": voo, "base": p, "t": rng.randf_range(0.0, 3.0), "cisca": false,
				"atraso": rng.randf_range(0.0, 0.5), "giro": rng.randf_range(-0.6, 0.6), "alto": rng.randf_range(9.0, 14.0)})
		bandos.append(b)


func _bando(b: Dictionary, delta: float) -> void:
	var perto := _mais_perto(b["pos"])
	b["t"] = float(b["t"]) + delta
	match String(b["estado"]):
		"chao":
			var assusta: bool = float(perto[2]) < CORVO_SUSTO * (1.0 if float(perto[1]) > 2.5 else 0.6)
			for av in b["aves"]:
				var c: Node3D = av["chao"]
				av["t"] = float(av["t"]) - delta
				if float(av["t"]) <= 0.0:
					av["cisca"] = randf() < 0.55
					av["t"] = randf_range(0.8, 3.2)
					if randf() < 0.3:
						c.rotation.y += randf_range(-1.2, 1.2)
					if randf() < 0.05:
						Fx.play_em("corvo", c.global_position, -14.0, 0.1)
				c.abaixar = 1.0 if av["cisca"] else 0.0
				c.mexer(delta, 0.0)
			if assusta:
				levantar(b, perto[0])
		"voando":
			var todos := true
			for av in b["aves"]:
				var t := float(b["t"]) - float(av["atraso"])
				var v: Node3D = av["voo"]
				var c: Node3D = av["chao"]
				if t < 0.0:
					todos = false
					continue
				if c.visible:
					c.visible = false
					v.visible = true
				# sobe em curva, para longe de quem assustou, e some no alto
				var dir: Vector3 = (b["dir"] as Vector3).rotated(Vector3.UP, float(av["giro"]) + t * 0.18 * signf(float(av["giro"])))
				var longe := 3.0 * t + 1.1 * t * t
				var p: Vector3 = av["base"] + dir * minf(longe, 60.0)
				p.y = av["base"].y + float(av["alto"]) * (1.0 - exp(-t * 0.75)) + 0.2
				if v.position.distance_to(p) > 0.001 and t > 0.03:
					v.rotation.y = Util.yaw_for(dir)
					v.rotation.x = 0.5 * exp(-t * 0.8)
				v.position = p
				v.agitar = 1.0 if t < 3.5 or fmod(t, 2.4) < 1.2 else 0.15
				v.mexer(delta, 0.0)
				v.visible = t < 7.0
				if t < 7.0:
					todos = false
			if todos:
				b["estado"] = "fora"
				b["t"] = 0.0
		"fora":
			if float(b["t"]) > 12.0 and float(perto[2]) > CORVO_VOLTA and not main.is_night:
				b["estado"] = "pousando"
				b["t"] = 0.0
		"pousando":
			var chegou := true
			for av in b["aves"]:
				var t := float(b["t"]) - float(av["atraso"]) * 2.0
				var k := clampf(t / 4.0, 0.0, 1.0)
				var v: Node3D = av["voo"]
				var c: Node3D = av["chao"]
				if k >= 1.0:
					v.visible = false
					c.visible = true
					continue
				chegou = false
				var dir := Vector3.FORWARD.rotated(Vector3.UP, float(av["giro"]) * 3.0)
				v.visible = t > 0.0
				v.position = av["base"] - dir * 26.0 * (1.0 - k) + Vector3(0, float(av["alto"]) * (1.0 - k) * (1.0 - k) + 0.15, 0)
				v.rotation = Vector3(0, Util.yaw_for(dir), 0)
				v.agitar = 1.0 if k > 0.7 else 0.2
				v.mexer(delta, 0.0)
				c.rotation.y = Util.yaw_for(dir)
			if chegou:
				b["estado"] = "chao"
				b["t"] = 0.0


func levantar(b: Dictionary, de: Vector3) -> void:
	b["estado"] = "voando"
	b["t"] = 0.0
	var dir: Vector3 = b["pos"] - de
	dir.y = 0.0
	b["dir"] = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
	Fx.play_em("asas", b["pos"] + Vector3(0, 1.0, 0), -2.0, 0.08)
	Fx.play_em("corvo", b["pos"] + Vector3(0, 1.5, 0), -5.0, 0.1)


# ---------------------------------------------------------------- borboletas

func _montar_borboletas(rng: RandomNumberGenerator) -> void:
	var flores: PackedVector3Array = main.flores
	if flores.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lado in [-1.0, 1.0]:
		var q := []
		for c in [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]:
			q.append([Vector2(c[0], c[1]), Vector3(lado * c[0] * 0.17, 0, (0.5 - c[1]) * 0.26)])
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_uv(q[i][0])
			st.set_normal(Vector3.UP)
			st.add_vertex(q[i][1])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = mini(BORBOLETAS, flores.size())
	for i in mm.instance_count:
		var p := flores[rng.randi() % flores.size()]
		p.y = main.altura(p)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, p))
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf_range(0.4, 1.3), rng.randf(), 0.0))
	borboletas = MultiMeshInstance3D.new()
	borboletas.name = "Borboletas"
	borboletas.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/borboleta.gdshader")
	borboletas.material_override = m
	borboletas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	borboletas.extra_cull_margin = 4.0
	add_child(borboletas)
