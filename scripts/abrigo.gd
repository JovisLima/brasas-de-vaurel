## De quem é cada casa da vila, e como se entra nela. Na chuva os moradores e os vendedores correm para casa, um
## de cada vez pela porta, e acendem a luz lá dentro; quem fica na rua são os vigias. É também por aqui que os
## moradores entram à noite e saem de manhã. Vendedor em casa não luta e não apanha, mas atende quem bate na porta.
## O anfitrião move os vendedores (o convidado recebe pela foto rápida). Os moradores seguem a hora do dia e o
## tempo, que já são iguais em todos os computadores, então cada um cuida dos seus.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

## Casa de cada um, na ordem de vila_arte.casas: morador pelo nome, vendedor pelo tipo (npc.kind). A ordem
## daqui é a ordem em que correm da chuva.
const LAR := {
	"Joca": 6, "ivo": 3, "Rosa Sal": 0, "nena": 1, "Bento Cardo": 2, "ilda": 4, "Lia Funda": 5,
	"pipa": 6, "Zeca Lenha": 3, "tito": 5, "Tia Odete": 6, "fia": 0, "quim": 4, "bia": 2,
}
## Porta de cada tipo de casa, medida no modelo (m): x, altura, z da folha, largura e até onde vai a parede na frente.
const PORTAS := {
	"pequena": [0.493, 1.01, 1.473, 0.66, 1.76],
	"dupla": [0.168, 1.01, 1.028, 0.672, 2.002],
	"comprida": [1.24, 0.81, 1.621, 0.558, 1.584],
}
const MADEIRA := Color(0.33, 0.215, 0.13)
## Quanto depois de a chuva apertar cada um corre para casa, e quanto depois de ela passar sai de novo (s).
const CORRE_DE := 1.5
const CORRE_CADA := 0.7
const SAI_DE := 2.0
const SAI_CADA := 0.8
## Velocidades (m/s): correndo para casa, pela porta e voltando para a banca.
const CORRIDA := 4.2
const CORRIDA_JEITO := {"idosa": 2.7, "crianca": 3.2}
const NA_PORTA := 1.5
const VOLTA := 2.0
## Quem demora mais que isto (s) para achar a porta entra de uma vez (nunca fica preso na rua).
const DESISTE := 30.0
const FASES := ["fora", "indo", "entrando", "dentro", "saindo", "voltando"]


class Casa:
	extends RefCounted
	var tipo := "pequena"
	var frente := Vector3.BACK
	## Pé da porta, do lado de dentro (onde a pessoa some).
	var dentro := Vector3.ZERO
	var altura := 1.0
	var aberta := 0.0
	var luz := 0.0
	## Segundos que a porta ainda fica aberta para um bicho da casa.
	var visita := 0.0
	var folha: Node3D
	var sala: MeshInstance3D
	var gente: Array = []


class Hospede:
	extends RefCounted
	var no: Node3D
	var corpo: Node3D
	## Colisão de quem tem (os vendedores).
	var forma: CollisionShape3D
	var base := Transform3D.IDENTITY
	var pessoa
	var casa: Casa
	var soleira := Vector3.ZERO
	## Tamanho com que passa pela porta (as casas da vila são menores que a gente).
	var cabe := 1.0
	var vez := 0
	var fase := "fora"
	var t := 0.0
	var de := Vector3.ZERO
	var dura := 1.0
	var anim := ""
	## Placa com o nome, que fica na porta enquanto o vendedor está em casa (a do segundo da casa, mais alta).
	var placa: Label3D
	var placa_y := 0.0
	## Só dos vendedores: o lugar certo dele na vila.
	var posto := Vector3.ZERO
	var giro := 0.0


var main
var casas: Array[Casa] = []
var _hospedes := {}
## Segundos desde que a chuva apertou (ou, negativo, desde que passou).
var _chuva := -1000.0
var _ataque := 0.0


func montar() -> void:
	name = "Abrigo"
	for c in main.vila_arte.casas:
		if c["tipo"] != "banca":
			casas.append(_montar_casa(c))


func _montar_casa(c: Dictionary) -> Casa:
	var p: Array = PORTAS[c["tipo"]]
	var raiz := Node3D.new()
	add_child(raiz)
	raiz.position = c["pos"]
	raiz.rotation.y = float(c["giro"])
	var casa := Casa.new()
	casa.tipo = String(c["tipo"])
	casa.frente = raiz.basis * Vector3.BACK
	casa.altura = float(p[1])
	casa.dentro = raiz.transform * Vector3(float(p[0]), 0, float(p[2]) - 0.45)
	var q := QuadMesh.new()
	q.size = Vector2(float(p[3]) * 1.12, float(p[1]) * 1.06)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/porta_vila.gdshader")
	casa.sala = MeshInstance3D.new()
	casa.sala.mesh = q
	casa.sala.material_override = mat
	casa.sala.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	casa.sala.position = Vector3(float(p[0]), float(p[1]) * 0.53, float(p[2]) + 0.05)
	casa.sala.visible = false
	raiz.add_child(casa.sala)
	# folha de tábuas presa do lado esquerdo do batente, abre para fora
	casa.folha = Node3D.new()
	raiz.add_child(casa.folha)
	casa.folha.position = Vector3(float(p[0]) - float(p[3]) * 0.54, 0, float(p[2]) + 0.09)
	var larga := float(p[3]) * 1.08 / 3.0
	for i in 3:
		var alta := float(p[1]) * (1.0 if i == 1 else 0.93)
		Util.mesh(casa.folha, Util.box(Vector3(larga * 0.96, alta, 0.05)), MADEIRA.lightened(0.05 * (i % 2)), Vector3(larga * (i + 0.5), alta * 0.5 + 0.02, 0))
	for y in [0.24, 0.74]:
		Util.mesh(casa.folha, Util.box(Vector3(larga * 2.7, 0.07, 0.03)), MADEIRA.darkened(0.45), Vector3(larga * 1.45, float(p[1]) * y, 0.035))
	Util.mesh(casa.folha, Util.sphere(0.035), Color(0.55, 0.42, 0.2), Vector3(larga * 2.75, float(p[1]) * 0.48, 0.05))
	casa.folha.visible = false
	return casa


func _casa_de(quem: String) -> Casa:
	return casas[int(LAR.get(quem, 0)) % casas.size()] if not casas.is_empty() else null


## Na frente da porta de `quem`: [lugar, para onde a casa olha]. Quem divide a casa espera um ao lado do outro.
func soleira(quem: String) -> Array:
	var c := _casa_de(quem)
	if c == null:
		return [Vector3(0, 0, 12.0), Vector3.BACK]
	var juntos: Array = LAR.keys().filter(func(k): return LAR[k] == LAR[quem])
	var lado := (juntos.find(quem) - (juntos.size() - 1) * 0.5) * 0.8
	var p: Array = PORTAS[c.tipo]
	return [c.dentro + c.frente * (float(p[4]) + 0.5 - float(p[2]) + 0.45) + c.frente.cross(Vector3.UP) * lado, c.frente]


## Onde a pessoa some, já do lado de dentro da porta de `quem`.
func la_dentro(quem: String) -> Vector3:
	return _casa_de(quem).dentro


## O bicho da casa vai passar (bichos_vila.gd): abre a porta de `quem`. false = tem gente nela, espera a vez.
func abrir(quem: String) -> bool:
	var c := _casa_de(quem)
	if c == null or c.gente.any(func(h): return h.fase in ["entrando", "saindo"]):
		return false
	c.visita = 0.3
	return true


# ---------------------------------------------------------------- quem entra e quando

func _vendedores() -> Array:
	return main.defesa.lutadores() + [main.ilda, main.pipa]


func _de(no: Node3D, quem: String, corpo: Node3D, altura: float) -> Hospede:
	if _hospedes.has(no):
		return _hospedes[no]
	var h := Hospede.new()
	h.no = no
	h.corpo = corpo
	h.base = corpo.transform
	h.casa = _casa_de(quem)
	h.soleira = soleira(quem)[0]
	h.cabe = clampf(h.casa.altura * 0.93 / altura, 0.4, 1.0)
	h.vez = LAR.keys().find(quem)
	h.pessoa = main.multidao.de(no)
	if h.pessoa == null:
		h.pessoa = main.multidao.entrar(no)
	for f in no.get_children():
		if f is CollisionShape3D:
			h.forma = f
	h.casa.gente.append(h)
	_hospedes[no] = h
	if h.forma != null:
		for f in no.get_children():
			if f is Label3D and h.placa == null:
				h.placa = f
				h.placa_y = f.position.y
	return h


func _do_vendedor(n) -> Hospede:
	if _hospedes.has(n):
		return _hospedes[n]
	var corpo: Node3D = n.visual.get_child(0)
	var mi := Modelos.malha(corpo)
	return _de(n, String(n.kind), corpo, (mi.get_aabb().size.y * corpo.scale.y) if mi != null else 1.7)


## Está em casa, ou passando pela porta?
func dentro(no: Node3D) -> bool:
	return _hospedes.has(no) and _hospedes[no].fase in ["entrando", "dentro", "saindo"]


## É daqui que esta pessoa está sendo movida (defesa.gd não mexe nela).
func cuida(no: Node3D) -> bool:
	return _hospedes.has(no) and _hospedes[no].fase != "fora"


## A chuva já apertou (ou ainda não passou) para esta pessoa?
func _quer(h: Hospede) -> bool:
	if _chuva >= 0.0:
		return _chuva >= CORRE_DE + CORRE_CADA * h.vez
	return h.fase != "fora" and h.fase != "voltando" and -_chuva < SAI_DE + SAI_CADA * h.vez


## Partida carregada ou convidado que acabou de entrar: a chuva já vinha de antes, todos já estão onde deviam.
func pular() -> void:
	_chuva = 1000.0 if main.fogos.chove() else -1000.0
	for g in main.moradores.gente:
		conduz(g, main.is_night, true, 0.0)
	if Rede.cliente():
		return
	for n in _vendedores():
		_pronto(_do_vendedor(n), main.fogos.chove() and not n.get("caido") == true)


func _process(delta: float) -> void:
	if main == null or main.fogos == null:
		return
	var chove: bool = main.fogos.chove()
	if chove != (_chuva >= 0.0):
		_chuva = 0.0 if chove else -0.001
	_chuva += delta if chove else -delta
	_ataque = _ataque + delta if main.vila_sob_ataque() else 0.0  # os monstros da noite que continuam de dia
	_mexer_portas(delta)


# ---------------------------------------------------------------- moradores (moradores.gd chama para cada um)

## `em_casa`: a rotina já quer a pessoa em casa; `ja`: sem cena, direto no lugar. true = quem move é o abrigo.
func conduz(g: Dictionary, em_casa: bool, ja: bool, delta: float) -> bool:
	var no: Node3D = g["no"]
	var h := _de(no, String(g["nome"]), g["modelo"], float(main.moradores.GENTE[int(g["indice"])][2]))
	var quer: bool = em_casa or _quer(h) or _ataque > 0.4 * int(g["indice"]) + 0.3
	if ja:
		_mudar(h, "dentro" if quer else "fora")
		no.visible = not quer
		if quer:
			no.global_position = h.casa.dentro
		return quer
	var antes := h.fase
	# quem volta no fim do dia já está na porta; na chuva, no susto ou atrasado, corre
	var corre: bool = not em_casa or Util.flat_dist(no.global_position, h.soleira) > 3.0
	if not _passo(h, quer, delta, float(CORRIDA_JEITO.get(String(g["perfil"]), CORRIDA)) if corre else 0.0):
		if antes != "fora":
			g["chegou"] = false
		return false
	no.visible = h.fase != "dentro"
	main.moradores.animar(g, h.anim)
	return true


## O que o morador faz com as mãos a caminho de casa (pose_oficio.gd).
func acao(g: Dictionary) -> String:
	var h: Hospede = _hospedes.get(g["no"])
	if h == null or not h.fase in ["indo", "entrando"]:
		return ""
	return "medo" if _ataque > 0.0 else ("chuva" if _chuva >= 0.0 else "")


# ---------------------------------------------------------------- vendedores

func _physics_process(delta: float) -> void:
	if main == null or main.defesa == null or main.fogos == null or casas.is_empty() or Rede.cliente() or main.state != "playing":
		return
	for n in _vendedores():
		var h := _do_vendedor(n)
		if n.get("caido") == true:
			continue  # caído na rua: vai para casa quando levantar
		if float(n.get("levantando_left")) > 0.0:
			continue
		var antes := h.fase
		var quer := _quer(h)
		if antes == "fora" and quer:
			_sair_da_banca(n, h)
		if antes == "voltando":
			_voltar(n, h, quer, delta)
		elif _passo(h, quer, delta, CORRIDA):
			_tocar(h)
		elif antes != "fora":
			_mudar(h, "voltando")
		if h.fase != "fora":
			n.prender_banca()


## Guarda onde é a banca: o vendedor pode estar longe dela, lutando.
func _sair_da_banca(n, h: Hospede) -> void:
	var d: Dictionary = main.defesa._dados(n)
	h.posto = d["casa"] if d["fora"] else n.global_position
	h.giro = float(d["giro"]) if d["fora"] else n.rotation.y
	d["alvo"] = null
	d["fora"] = false
	n.prender_banca()


func _voltar(n, h: Hospede, quer: bool, delta: float) -> void:
	if quer:
		_mudar(h, "indo")
		return
	# monstro na vila: quem luta larga a volta e vai (defesa.gd continua daqui)
	if main.defesa.ativa and n.luta():
		var d: Dictionary = main.defesa._dados(n)
		d["casa"] = h.posto
		d["giro"] = h.giro
		d["fora"] = true
		d["anim"] = ""
		_mudar(h, "fora")
		return
	if Util.flat_dist(n.global_position, h.posto) > 0.12 and h.t < DESISTE:
		h.t += delta
		h.pessoa.firme = false
		main.multidao.andar(h.pessoa, h.posto, VOLTA, delta)
		_virar(h, delta)
		h.anim = "walk"
	else:
		_na_banca(h)
		h.anim = "idle"
	_tocar(h)


func _na_banca(h: Hospede) -> void:
	h.no.global_position = h.posto
	h.no.rotation.y = h.giro
	h.no.soltar_banca()
	main.defesa._dados(h.no)["anim"] = ""
	_mudar(h, "fora")


func _tocar(h: Hospede) -> void:
	Modelos.tocar(h.corpo, h.anim)


func _tocar_parado(h: Hospede) -> void:
	h.anim = "idle"
	_tocar(h)


# ---------------------------------------------------------------- o caminho de um hóspede

## Um passo de quem vai para casa, está nela ou sai. `vel` 0 = no passo de sempre. false = está na rua, por conta dele.
func _passo(h: Hospede, quer: bool, delta: float, vel: float) -> bool:
	match h.fase:
		"fora", "voltando":
			if not quer:
				return false
			_mudar(h, "indo")
		"indo":
			if not quer:
				_mudar(h, "fora")
				return false
			_ir(h, delta, vel)
		"entrando":
			h.t += delta
			_na_porta(h, h.t / h.dura, delta)
			if h.t >= h.dura:
				_mudar(h, "dentro")
		"dentro":
			if not quer and _porta_vaga(h):
				h.de = h.soleira
				_mudar(h, "saindo")
				_na_porta(h, 1.0, 1.0)
		"saindo":
			h.t += delta
			_na_porta(h, 1.0 - h.t / h.dura, delta)
			if h.t >= h.dura:
				_mudar(h, "fora")
				return false
	return true


## Vai até a frente da porta e espera a vez.
func _ir(h: Hospede, delta: float, vel: float) -> void:
	h.t += delta
	h.anim = "idle"
	h.pessoa.firme = false
	var d := Util.flat_dist(h.no.global_position, h.soleira)
	var vaga := _porta_vaga(h)
	if d < 0.25 or (d < 1.0 and main.multidao.ocupado(h.pessoa, h.soleira)) or h.t > DESISTE:
		if vaga:
			h.de = h.no.global_position if d < 1.0 else h.soleira
			_mudar(h, "entrando")
		return
	if not vaga and d < 1.3:
		return
	main.multidao.andar(h.pessoa, h.soleira, vel if vel > 0.0 else 1.2, delta)
	_virar(h, delta)
	h.anim = "run" if vel > 0.0 else "walk"


func _virar(h: Hospede, delta: float) -> void:
	var v: Vector2 = h.pessoa.vel
	if v.length() > 0.3:
		h.no.rotation.y = lerp_angle(h.no.rotation.y, Util.yaw_for(Vector3(v.x, 0, v.y).normalized()), clampf(delta * 9.0, 0.0, 1.0))


func _porta_vaga(h: Hospede) -> bool:
	for o in h.casa.gente:
		if o != h and o.fase in ["entrando", "saindo"]:
			return false
	return true


## Passando pela porta: 0 na frente dela, 1 já dentro.
func _na_porta(h: Hospede, f: float, delta: float) -> void:
	# espera a folha abrir
	var k := clampf(f, 0.0, 1.0)
	h.no.global_position = h.de.lerp(h.casa.dentro, k)
	var tam := lerpf(1.0, h.cabe, smoothstep(0.0, 0.62, k))
	h.corpo.transform = Transform3D(h.base.basis.scaled(Vector3.ONE * tam), h.base.origin * tam)
	var olha: Vector3 = -h.casa.frente if h.fase == "entrando" else h.casa.frente
	h.no.rotation.y = lerp_angle(h.no.rotation.y, Util.yaw_for(olha), clampf(delta * 12.0, 0.0, 1.0))
	h.anim = "walk"


func _mudar(h: Hospede, fase: String) -> void:
	if fase == h.fase:
		return
	h.fase = fase
	h.t = 0.0
	h.pessoa.trilha.clear()
	h.pessoa.fora = fase in ["entrando", "dentro", "saindo"]
	h.dura = maxf(Util.flat_dist(h.de, h.casa.dentro) / NA_PORTA, 0.5)
	h.corpo.visible = fase != "dentro"
	if h.forma != null:
		# ninguém tromba com quem está em casa
		h.forma.set_deferred("disabled", h.pessoa.fora)
	if h.placa != null:
		h.placa.position.y = h.placa_y
	if fase == "dentro" and h.forma != null:
		# atende na porta
		h.no.global_position = h.soleira
		h.no.rotation.y = Util.yaw_for(h.casa.frente)
		if h.placa != null:
			h.placa.position.y = 2.3 + 0.4 * h.casa.gente.filter(func(o): return o.placa != null).find(h)
	if not fase in ["entrando", "saindo"]:
		h.corpo.transform = h.base


## Direto para o fim, sem cena.
func _pronto(h: Hospede, em_casa: bool) -> void:
	var n = h.no
	if em_casa:
		if h.fase == "fora":
			_sair_da_banca(n, h)
		_mudar(h, "dentro")
	elif h.fase != "fora":
		_na_banca(h)
		_tocar_parado(h)


# ---------------------------------------------------------------- portas e luzes

func _mexer_portas(delta: float) -> void:
	for c in casas:
		c.visita -= delta
		var passa: bool = c.visita > 0.0
		var tem := false
		for h in c.gente:
			passa = passa or h.fase in ["entrando", "saindo"]
			tem = tem or h.fase == "dentro"
		var antes := c.aberta
		c.aberta = move_toward(c.aberta, 1.0 if passa else 0.0, delta * (5.0 if passa else 2.6))
		if c.aberta != antes:
			if antes == 0.0:
				_som("porta_abre", c)
			elif c.aberta == 0.0:
				_som("porta_fecha", c)
			c.folha.visible = c.aberta > 0.01
			c.sala.visible = c.aberta > 0.01
			c.folha.rotation.y = -2.1 * smoothstep(0.0, 1.0, c.aberta)
			(c.sala.material_override as ShaderMaterial).set_shader_parameter("aberta", smoothstep(0.0, 0.7, c.aberta))
		c.luz = move_toward(c.luz, 1.0 if tem and _chuva >= 0.0 else 0.0, delta * 0.9)


func _som(qual: String, c: Casa) -> void:
	if main.player != null and Util.flat_dist(main.player.global_position, c.dentro) < 24.0:
		Fx.play_em(qual, c.dentro + Vector3(0, 0.8, 0), -4.0, 0.1)


## Luz acesa por causa da chuva (0 a 1) na casa `i` (vila_viva.gd soma com a do fim do dia).
func luz_da_casa(i: int) -> float:
	return casas[i].luz if i < casas.size() else 0.0


# ---------------------------------------------------------------- coop

## Só quem está fora do lugar: [tipo, posição, giro, fase, tempo da fase, animação].
func foto() -> Array:
	var l: Array = []
	for n in _vendedores():
		var h: Hospede = _hospedes.get(n)
		if h != null and h.fase != "fora":
			l.append([String(n.kind), n.global_position, n.rotation.y, FASES.find(h.fase), h.t, h.anim])
	return l


func aplicar_rede(l: Array) -> void:
	var vistos := {}
	for r in l:
		vistos[String(r[0])] = r
	for n in _vendedores():
		var h := _do_vendedor(n)
		var r = vistos.get(String(n.kind))
		if r == null:
			if h.fase != "fora":
				_na_banca(h)
				_tocar_parado(h)
			continue
		if h.fase == "fora":
			_sair_da_banca(n, h)
		var fase: String = FASES[int(r[3])]
		if fase != h.fase:
			h.de = r[1] if fase == "entrando" else h.soleira
			_mudar(h, fase)
		h.t = float(r[4])
		h.anim = String(r[5])
		n.global_position = r[1]
		if fase in ["entrando", "saindo"]:
			var f := h.t / h.dura
			_na_porta(h, f if fase == "entrando" else 1.0 - f, 0.0)
		n.rotation.y = float(r[2])
		n.prender_banca()
		if h.anim != "" and n.get("caido") != true and float(n.get("levantando_left")) <= 0.0:
			_tocar(h)
