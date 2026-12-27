## O tempo do dia (tempo.gd) mudando o mapa: a nevasca assenta neve no chão, nas árvores e nos telhados e
## congela os lagos; a chuva de cinzas seca os lagos, ferve o mar e acende queimadas; a chuva molha tudo e
## deixa poças. Cada coisa cresce e some aos poucos, e o mapa volta ao normal quando o tempo muda.
## Aqui ficam só os valores (0 a 1) e quem depende deles: os shaders leem por variáveis globais
## (scripts/clima.gdshaderinc), o fogo está em incendios.gd e os peixes em peixes.gd.
## Coop: cada computador anima sozinho a partir do tempo do anfitrião; a fotografia lenta leva os valores
## (para quem entra no meio) e os focos de fogo da vila.
extends Node3D

const Util = preload("res://scripts/util.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const Qualidade = preload("res://scripts/qualidade.gd")

## Segundos para cada coisa chegar ao máximo e para sumir.
const NEVE_SOBE := 45.0
const NEVE_DESCE := 40.0
const CALOR_SOBE := 40.0
const CALOR_DESCE := 40.0
const CHUVA_SOBE := 35.0
const CHUVA_DESCE := 80.0
const QUEIMA_SOBE := 30.0
const QUEIMA_DESCE := 110.0
## Lado da textura de marcas (queimada, leito dos lagos, onde neva menos).
const LADO := 512
## O gelo só aguenta gente acima de um valor e só abre abaixo de outro (não fica piscando no limite).
## Quanto o que boia desce quando o calor seca o lago (m).
const FUNDO := 0.95
const GELO_FIRME := 0.85
const GELO_ABRE := 0.6

var main
var neve := 0.0
var calor := 0.0
var molhado := 0.0
var queimado := 0.0
## Derivados: água congelada, água seca, chuva caindo agora, mar fervendo.
var gelo := 0.0
var seca := 0.0
var chuva := 0.0
var fervura := 0.0

var _img: Image
var _tex: ImageTexture
var _x0 := 0.0
var _tam := 1.0
var _ruido_img: Image
## Corpos dos lagos: [CollisionShape3D, centro, raio]. "agua" (ninguém entra), "gelo" (piso) ou "seco" (aberto).
var _lagos: Array = []
var estado_lago := "agua"
var _vapor: Array[CPUParticles3D] = []
var _vapor_t := 0.0
var _recebeu := false


func montar() -> void:
	name = "ClimaMapa"
	set_meta("relevo", true)
	ArteFosca.neve_nos_objetos(false)
	_tam = main.MAPA_RAIO * 2.0 + 20.0
	_x0 = -_tam * 0.5
	_img = Image.create(LADO, LADO, false, Image.FORMAT_RGB8)
	_img.fill(Color(0, 0, 1))
	for r in main.regioes:
		if String(r["bioma"]) == "cinzas":
			# a lava derrete a neve que cai no Campo de Cinzas
			_pintar(r["centro"], float(r["raio"]) + 45.0, 0.5, 2, 0.25)
	for l in main.lagos:
		_pintar(l[0], float(l[1]) + 0.8, 0.8, 1, 1.0)
	_tex = ImageTexture.create_from_image(_img)
	RenderingServer.global_shader_parameter_set("clima_mapa", _tex)
	RenderingServer.global_shader_parameter_set("clima_area", Vector4(_x0, _x0, 1.0 / _tam, 1.0))
	for no in main.corpos_lagos:
		for c in no.get_children():
			if c is CollisionShape3D:
				_lagos.append([c, Vector3(no.position.x, 0, no.position.z), float((c.shape as CylinderShape3D).radius) + main.LAGO_BEIRA])
	_montar_vapor()
	_mandar()


func _exit_tree() -> void:
	# o menu e a próxima partida começam com o tempo limpo
	RenderingServer.global_shader_parameter_set("clima_estado", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("clima_agua", Vector4.ZERO)
	RenderingServer.global_shader_parameter_set("clima_area", Vector4.ZERO)
	ArteFosca.neve_nos_objetos(false)


## Pinta um círculo macio num canal da textura (0 = queimada, 1 = lago, 2 = neve). `miolo` = fração cheia.
func _pintar(centro: Vector3, raio: float, miolo: float, canal: int, valor: float) -> void:
	var px := _tam / LADO
	var cx := (centro.x - _x0) / px - 0.5
	var cz := (centro.z - _x0) / px - 0.5
	var r := raio / px
	for iz in range(maxi(0, int(cz - r)), mini(LADO, int(cz + r) + 2)):
		for ix in range(maxi(0, int(cx - r)), mini(LADO, int(cx + r) + 2)):
			var d := Vector2(ix - cx, iz - cz).length() / maxf(r, 0.01)
			var k := 1.0 - smoothstep(miolo, 1.0, d)
			if k <= 0.0:
				continue
			var c := _img.get_pixel(ix, iz)
			c[canal] = lerpf(c[canal], valor, k) if canal == 2 else maxf(c[canal], valor * k)
			_img.set_pixel(ix, iz, c)


## Troca as marcas de queimada (incendios.gd): lista de [centro, raio].
func marcar_queimadas(lista: Array) -> void:
	if _img == null:
		return
	var dados := _img.get_data()
	for i in range(0, dados.size(), 3):
		dados[i] = 0
	_img = Image.create_from_data(LADO, LADO, false, Image.FORMAT_RGB8, dados)
	for q in lista:
		_pintar(q[0], float(q[1]) * 1.25, 0.35, 0, 1.0)
	_tex.update(_img)


# ---------------------------------------------------------------- andamento

func _process(delta: float) -> void:
	if main == null or main.tempo == null:
		return
	avancar(delta)
	_vaporizar(delta)


func avancar(delta: float) -> void:
	var t: String = main.tempo.atual
	# um tempo só pega depois que o anterior soltou o mapa (neve e fogo não convivem)
	var a_neve := 1.0 if t == "nevasca" and calor < 0.25 else 0.0
	var a_calor := 1.0 if t == "chuva_cinzas" and neve < 0.25 else 0.0
	var derretendo := a_neve == 0.0 and neve > 0.02
	neve = move_toward(neve, a_neve, delta / (NEVE_SOBE if a_neve > neve else NEVE_DESCE))
	calor = move_toward(calor, a_calor, delta / (CALOR_SOBE if a_calor > calor else CALOR_DESCE))
	chuva = move_toward(chuva, 1.0 if t == "chuva" else 0.0, delta / 6.0)
	# a neve que derrete também molha o chão
	var a_molhado := 1.0 if t == "chuva" else (0.45 if derretendo and t != "nevasca" else 0.0)
	var desce := CHUVA_DESCE * (0.35 if calor > 0.1 or t == "nevasca" else 1.0)
	molhado = move_toward(molhado, a_molhado, delta / (CHUVA_SOBE if a_molhado > molhado else desce))
	var a_queima := 1.0 if a_calor > 0.0 and calor > 0.35 else (queimado if t == "chuva_cinzas" else 0.0)
	queimado = move_toward(queimado, a_queima, delta / (QUEIMA_SOBE if a_queima > queimado else QUEIMA_DESCE * (0.5 if molhado > 0.4 else 1.0)))
	_derivar()


func _derivar() -> void:
	gelo = smoothstep(0.35, 0.95, neve)
	seca = smoothstep(0.3, 1.0, calor)
	fervura = smoothstep(0.2, 0.8, calor)
	_mandar()
	ArteFosca.neve_nos_objetos(neve > 0.01)
	_acertar_lagos()
	for no in main.boiando:
		# o que boia desce com a água até o leito (a bacia tem perto de 1 m)
		no.position.y = no.get_meta("nivel") - FUNDO * seca


func _mandar() -> void:
	RenderingServer.global_shader_parameter_set("clima_estado", Vector4(neve, calor, molhado, queimado))
	RenderingServer.global_shader_parameter_set("clima_agua", Vector4(gelo, seca, chuva, fervura))


## Vai direto para o fim da transição (partida salva, menu de teste e fotos).
func pular() -> void:
	for i in 60:
		avancar(5.0)
	if main.incendios != null:
		main.incendios.atualizar(0.0)


# ---------------------------------------------------------------- lagos: gelo que aguenta, leito aberto

func _acertar_lagos() -> void:
	var quer := estado_lago
	if gelo > GELO_FIRME:
		quer = "gelo"
	elif seca > GELO_FIRME:
		quer = "seco"
	elif gelo < GELO_ABRE and seca < GELO_ABRE:
		quer = "agua"
	if quer == estado_lago:
		return
	var voltou_agua := quer == "agua"
	estado_lago = quer
	for l in _lagos:
		var cs: CollisionShape3D = l[0]
		var f := cs.shape as CylinderShape3D
		cs.set_deferred("disabled", quer == "seco")
		# congelado, o mesmo cilindro desce e vira piso no nível da água; senão volta a barrar a entrada
		f.set_deferred("radius", float(l[2]) + (0.3 if quer == "gelo" else -main.LAGO_BEIRA))
		cs.set_deferred("position", Vector3(0, -f.height * 0.5 + 0.02 if quer == "gelo" else 1.2, 0))
	if voltou_agua:
		_tirar_da_agua()


## O gelo abriu (ou a água voltou): quem estava em cima vai para a margem.
func _tirar_da_agua() -> void:
	var quem: Array = [main.player] if main.player != null else []
	if not Rede.cliente():
		quem.append_array(get_tree().get_nodes_in_group("enemies"))
	for l in _lagos:
		for n in quem:
			if not is_instance_valid(n) or n.get("is_colossus") == true:
				continue
			if Util.flat_dist(n.global_position, l[1]) > float(l[2]) + 0.6 or n.global_position.y < -60.0:
				continue
			var dir: Vector3 = n.global_position - l[1]
			dir.y = 0.0
			dir = dir.normalized() if dir.length() > 0.1 else Vector3.RIGHT
			var p: Vector3 = l[1] + dir * (float(l[2]) + 1.6)
			p.y = main.altura(p) + 0.3
			Fx.burst(n.global_position, Color(0.75, 0.88, 0.95), 14, 3.5, 0.1)
			n.global_position = p


# ---------------------------------------------------------------- consultas (pegadas, sons, pesca)

func _no_lago(pos: Vector3) -> bool:
	for l in _lagos:
		if Util.flat_dist(pos, l[1]) < float(l[2]):
			return true
	return false


## O que o clima fez com o chão neste ponto: "neve", "gelo", "poca", "lama" (lago seco), "queimado" ou
## "" (nada mudou, vale o bioma). Barata: pode ser chamada a cada passo.
func piso_em(pos: Vector3) -> String:
	if neve + calor + molhado + queimado < 0.05 or pos.y < -60.0:
		return ""
	if estado_lago != "agua" and _no_lago(pos):
		return "gelo" if estado_lago == "gelo" else "lama"
	var m := _marca(pos)
	if neve * m.b > 0.45:
		return "neve"
	if molhado > 0.3 and poca_em(pos) > 0.5:
		return "poca"
	if queimado > 0.4 and m.r > 0.42:
		return "queimado"
	return ""


func _marca(pos: Vector3) -> Color:
	if _img == null:
		return Color(0, 0, 1)
	var ix := int((pos.x - _x0) / _tam * LADO)
	var iz := int((pos.z - _x0) / _tam * LADO)
	if ix < 0 or iz < 0 or ix >= LADO or iz >= LADO:
		return Color(0, 0, 1)
	return _img.get_pixel(ix, iz)


func _ruido(u: float, v: float) -> float:
	if _ruido_img == null:
		_ruido_img = ArteFosca.ruido().get_image()  # a textura é gerada em segundo plano: pode demorar
		if _ruido_img == null:
			return 0.0
	var w := _ruido_img.get_width()
	return _ruido_img.get_pixel(int(fposmod(u, 1.0) * w) % w, int(fposmod(v, 1.0) * w) % w).r


## Quanto de poça há neste ponto (a mesma conta de clima_poca em clima.gdshaderinc).
func poca_em(pos: Vector3) -> float:
	if molhado < 0.02:
		return 0.0
	var fundo := _ruido(pos.x * 0.043 + 0.17, pos.z * 0.043 + 0.59) * 0.7 + _ruido(pos.x * 0.0137 + 0.71, pos.z * 0.0137 + 0.23) * 0.3
	var nivel := lerpf(0.74, 0.585, molhado)
	if fundo < nivel or (main.relevo != null and main.relevo.inclinacao(pos) > 0.25):
		return 0.0
	return smoothstep(nivel, nivel + 0.035, fundo)


# ---------------------------------------------------------------- vapor do mar fervendo e dos lagos secando

func _montar_vapor() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var fr := float(Qualidade.DADOS[Qualidade.atual()]["particulas"])
	for i in 4:
		var p := CPUParticles3D.new()
		p.amount = maxi(6, int(16 * fr))
		p.lifetime = 4.0
		p.local_coords = false
		p.emitting = false
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(6.0, 0.1, 6.0)
		p.direction = Vector3.UP
		p.spread = 18.0
		p.initial_velocity_min = 0.7
		p.initial_velocity_max = 1.5
		p.gravity = Vector3(0.25, 0.15, 0.1)
		p.mesh = Fx.malha_fumaca(3.2, Color(0.88, 0.87, 0.82, 0.3))
		p.scale_amount_curve = Fx.curva_cresce(0.45, 1.5)
		p.color_ramp = Fx.rampa_some(0.9)
		add_child(p)
		_vapor.append(p)


func _vaporizar(delta: float) -> void:
	if _vapor.is_empty():
		return
	_vapor_t -= delta
	if _vapor_t > 0.0:
		return
	_vapor_t = 1.2
	if fervura < 0.15 or main.player == null or not is_instance_valid(main.player):
		for p in _vapor:
			p.emitting = false
		return
	var eu: Vector3 = main.player.global_position
	for p in _vapor:
		var achou := false
		for t in 10:
			var a := randf() * TAU
			var q := eu + Vector3(cos(a), 0, sin(a)) * randf_range(6.0, 30.0)
			if main.relevo != null and main.relevo.no_mar(q, -3.0):
				q.y = RelevoScript.MAR_NIVEL + 0.3
				achou = true
			elif seca < 0.95:
				for l in main.lagos:
					if Util.flat_dist(eu, l[0]) < 32.0:
						q = Vector3(l[0].x, main.altura(l[0]) + 0.9, l[0].z)
						achou = true
						break
			if achou:
				p.global_position = q
				break
		p.emitting = achou


# ---------------------------------------------------------------- coop

func foto() -> Dictionary:
	return {"e": [snappedf(neve, 0.01), snappedf(calor, 0.01), snappedf(molhado, 0.01), snappedf(queimado, 0.01)],
		"f": main.incendios.foto() if main.incendios != null else []}


## Convidado: quem entra no meio começa de onde o anfitrião está; depois só corrige diferença grande.
func aplicar_rede(f: Dictionary) -> void:
	var e: Array = f.get("e", [])
	if e.size() == 4:
		var dif := maxf(maxf(absf(neve - float(e[0])), absf(calor - float(e[1]))), absf(molhado - float(e[2])))
		if not _recebeu or dif > 0.2:
			neve = float(e[0])
			calor = float(e[1])
			molhado = float(e[2])
			queimado = float(e[3])
			_derivar()
		_recebeu = true
	if main.incendios != null:
		main.incendios.aplicar_rede(f.get("f", []))
