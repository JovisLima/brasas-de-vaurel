## As chamas da vila e a chuva. Quando chove, fogueira, braseiros, tochas da estrada, forja, pira e torres vão se
## apagando, uma depois da outra, com chiado e vapor. Quando a chuva passa, os vigias reacendem as que ficam no
## alto com flechas de fogo (vigia.gd e arco_vigia.gd), e as do chão quem acende é quem usa (ACENDE), com uma tocha.
## O Sino-Brasa não se apaga nunca, e as lanternas dos postes são fechadas: a água não entra.
## Cada computador apaga as suas na mesma ordem, que sai do lugar de cada uma, e as do chão são acesas pelos
## moradores de cada um. Quem manda as flechas é o anfitrião: o convidado recebe o aviso de cada uma
## ("flecha_fogo") e confere pela foto lenta.
extends Node3D

const Util = preload("res://scripts/util.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const K = preload("res://scripts/vfx_cortes.gd")
const BRASA_FRIA = preload("res://scripts/brasa_fria.gdshader")

## Até onde (m do sino) a chama é da vila: a muralha e as tochas das pontes.
const ALCANCE := 62.0
## Chama com o pé acima disto (m) só se alcança com flecha.
const NO_ALTO := 2.2
## A chuva leva de APAGA_DE a APAGA_ATE segundos para apagar tudo; cada chama morre em MORRE s e pega em PEGA s.
const APAGA_DE := 1.0
const APAGA_ATE := 11.0
const MORRE := 1.1
const PEGA := 0.55
## Depois da chuva: quando os vigias pegam o arco, e quando as chamas do chão e as do alto que sobraram pegam
## sozinhas (vigia caído, ninguém por perto).
const FLECHAS_DE := 5.0
const CHAO_SOZINHA := 45.0
const ALTO_SOZINHA := 110.0
## Quem acabou as chamas do seu portão ajuda os outros depois deste tempo (s).
const AJUDA := 26.0
## Quem acende cada chama do chão: três moradores com a tocha, e o Ivo, quando volta para a forja.
const ACENDE := {"fogueira": "Zeca Lenha", "panela": "Rosa Sal", "pira": "Lia Funda", "forja": "ivo"}
## A que distância do meio do fogo a pessoa para, e quanto tempo segura a tocha nele (s).
const LONGE_DO_FOGO := {"fogueira": 1.25, "panela": 0.75, "pira": 1.6}
const TOCHA := 1.5
## Daqui para longe do jogador (m) nem vapor nem som.
const PERTO := 48.0


class Chama:
	extends RefCounted
	var id := 0
	## Malhas das chamas ([nó, escala]), brasas no ar e luzes deste fogo.
	var malhas: Array = []
	var brasas: Array = []
	var luzes: Array = []
	## O modelo do braseiro, se tem brasa pintada na textura: esfria junto (brasa_fria.gdshader).
	var peca: Pintada = null
	var pos := Vector3.ZERO
	var alta := false
	## Torre do jogador (structure.gd), se for a dela.
	var torre = null
	## Do chão: qual é, em ACENDE ("" = pega sozinha), e há quanto tempo a tocha está nela.
	var qual := ""
	var tocha := 0.0
	## Portão cujo vigia cuida dela.
	var setor := 0
	var acesa := true
	## 1 acesa, 0 apagada; passa um pouco de 1 quando pega.
	var forca := 1.0
	## Segundos de chuva até ela se apagar.
	var resiste := 0.0
	## Já tem flecha a caminho.
	var na_mira := false


class Pintada:
	extends RefCounted
	var malha: MeshInstance3D
	var passe: ShaderMaterial
	## As chamas que moram nesta peça (a portaria tem duas).
	var chamas: Array = []


var main
var chamas: Array[Chama] = []
var _pintadas: Array[Pintada] = []
## Segundos de chuva, e segundos desde que a chuva passou (as chamas ainda não voltaram todas).
var molha := 0.0
var seco := 0.0
var _chovia := false
var _vistos := {}
var _relogio := 0.0
var _som := 0.0
## Convidado: chamas diferentes das do anfitrião na última foto.
var _diferente := {}
var _malhas_rolo := {}


func _exit_tree() -> void:
	for c in chamas:
		c.peca = null


## A chuva está caindo de verdade (a do clima do mapa: engrossa e some junto com ela).
func chove() -> bool:
	return main != null and main.clima != null and main.clima.chuva >= 0.5


## Ainda há chama da vila apagada pela chuva?
func falta_acender() -> bool:
	return not chove() and chamas.any(func(c): return not c.acesa)


func _process(delta: float) -> void:
	if main == null or main.clima == null or main.moradores == null:
		return
	_som -= delta
	_relogio -= delta
	if _relogio <= 0.0:
		_relogio = 0.5
		_procurar()
	var agora := chove()
	if agora != _chovia:
		_chovia = agora
		molha = 0.0
		seco = 0.0
		if not agora and falta_acender() and main.state == "playing" and not Rede.cliente():
			main.aviso_para_todos("A chuva passou. Os vigias reacendem as chamas da vila.", false)
	if agora:
		molha += delta
		for c in chamas:
			if c.acesa and molha >= c.resiste:
				_apagar(c)
	elif chamas.any(func(c): return not c.acesa):
		seco += delta
		_acender_chao()
	for c in chamas:
		_mudar(c, delta)


## Partida carregada ou convidado que acabou de entrar: a chuva já vinha de antes.
func pular() -> void:
	_procurar()
	_chovia = chove()
	molha = 1000.0 if _chovia else 0.0
	seco = 0.0
	for c in chamas:
		c.acesa = not _chovia
		c.forca = 1.0 if c.acesa else 0.0
		c.na_mira = false
		_mostrar(c)
	for v in get_tree().get_nodes_in_group("vigias"):
		v.ensopar(1.0 if _chovia else 0.0)


# ---------------------------------------------------------------- achar as chamas

## Junta em cada Chama o fogo, as brasas e a luz do mesmo braseiro. Peça nova (torre erguida, portão melhorado)
## entra sozinha.
func _procurar() -> void:
	for c in chamas:
		if not _viva(c):
			c.peca = null  # um aponta para o outro: sem isto os dois nunca saem da memória
	chamas = chamas.filter(func(c): return _viva(c))
	if _vistos.size() > 2000:
		for id in _vistos.keys():
			if not is_instance_id_valid(id):
				_vistos.erase(id)
	for grupo in ["chamas", "brasas_no_ar"]:
		for n in get_tree().get_nodes_in_group(grupo):
			var id: int = n.get_instance_id()
			if _vistos.has(id) or not n.is_inside_tree():
				continue
			_vistos[id] = true
			var dono := _dono(n)
			if dono == null:
				continue
			_juntar(n, dono, grupo == "chamas")


## O modelo em volta da chama `n`: a primeira malha do Tripo que a envolve, subindo do braseiro até `dono`.
func _pintar(c: Chama, n: Node3D, dono: Node3D) -> void:
	c.peca = null
	var p := n.global_position
	var de: Node = n.get_parent()
	while de != null and de != dono.get_parent():
		for m in de.find_children("*", "MeshInstance3D", true, false):
			var mat := m.material_override as StandardMaterial3D
			if mat == null or mat.albedo_texture == null or not (m.global_transform * m.get_aabb()).grow(0.4).has_point(p):
				continue
			for q in _pintadas:
				if is_same(q.malha, m):
					c.peca = q
			if c.peca == null:
				c.peca = Pintada.new()
				c.peca.malha = m
				c.peca.passe = ShaderMaterial.new()
				c.peca.passe.shader = BRASA_FRIA
				c.peca.passe.set_shader_parameter("textura", mat.albedo_texture)
				_pintadas.append(c.peca)
			c.peca.chamas.append(c)
			return
		de = de.get_parent()


## Esfria (ou esquenta) a brasa pintada do modelo onde esta chama está.
func _esfriar(c: Chama) -> void:
	if c.peca == null or not is_instance_valid(c.peca.malha):
		if c.forca >= 1.0 or c.malhas.is_empty() or not is_instance_valid(c.malhas[0][0]) or DisplayServer.get_name() == "headless":
			return
		_pintadas = _pintadas.filter(func(q): return is_instance_valid(q.malha))
		var chama := (c.malhas[0][0] as Node3D).get_parent() as Node3D
		var dono := _dono(chama)
		if dono != null:
			_pintar(c, chama, dono)  # a primeira vez, ou a torre melhorou e trocou de modelo
		if c.peca == null:
			return
	var lista := PackedVector4Array()
	for k in 4:
		var o: Chama = c.peca.chamas[k] if k < c.peca.chamas.size() else null
		var p := onde(o) if o != null else Vector3.ZERO
		lista.append(Vector4(p.x, p.y, p.z, clampf(1.0 - o.forca, 0.0, 1.0) if o != null else 0.0))
	c.peca.passe.set_shader_parameter("chamas", lista)
	var frio: bool = c.peca.chamas.any(func(o): return o.forca < 1.0)
	if frio and c.peca.malha.material_overlay == null:
		c.peca.malha.material_overlay = c.peca.passe
	elif not frio and c.peca.malha.material_overlay == c.peca.passe:
		c.peca.malha.material_overlay = null


func _viva(c: Chama) -> bool:
	c.malhas = c.malhas.filter(func(p): return is_instance_valid(p[0]))
	c.brasas = c.brasas.filter(func(p): return is_instance_valid(p))
	c.luzes = c.luzes.filter(func(l): return is_instance_valid(l))
	return not (c.malhas.is_empty() and c.brasas.is_empty())


## O filho direto do mundo a que este fogo pertence, se for da vila; null se não for (monstro, jogador, sino, mapa).
func _dono(n: Node3D) -> Node3D:
	if Util.flat_dist(n.global_position, Vector3.ZERO) > ALCANCE:
		return null
	var d: Node = n
	while d != null and d.get_parent() != main:
		d = d.get_parent()
	if d == null:
		return null
	if d == main.vila_arte or d == main.forge or d == main.altar or d == main.pira.no or d == main.pesca.fogueira or d == main.moradores._cenario:
		return d
	if d.is_in_group("muralha") or d.is_in_group("structures") or d.has_meta("fogo_vila"):
		return d
	return null


func _juntar(n: Node3D, dono: Node3D, e_chama: bool) -> void:
	var p := n.global_position
	var minha: Chama = null
	for c in chamas:
		if (c.torre != null and is_same(c.torre, dono)) or (c.torre == null and c.pos.distance_to(p) < 1.3):
			minha = c
			break
	if minha == null:
		minha = Chama.new()
		minha.pos = p
		minha.torre = dono if dono.is_in_group("structures") else null
		# a torre nasce pequena e cresce; as tochas da ponte ficam do outro lado do muro; brasa sem chama não é alvo
		# de flecha
		minha.alta = minha.torre != null or (e_chama and (p.y > NO_ALTO or Vector2(p.x, p.z).length() > main.MURO_RAIO))
		if not minha.alta:
			minha.qual = "fogueira" if dono == main.pesca.fogueira else ("pira" if dono == main.pira.no else ("forja" if dono == main.forge else ("panela" if dono == main.moradores._cenario else "")))
		minha.id = (roundi(p.x * 2.0) + 500) * 2000 + roundi(p.z * 2.0) + 500
		var a := atan2(p.z, p.x)
		var portoes := get_tree().get_nodes_in_group("portoes")
		var perto := INF
		for i in portoes.size():
			var d := absf(angle_difference(a, atan2(portoes[i].dir.z, portoes[i].dir.x)))
			if d < perto:
				perto = d
				minha.setor = i
		# a ordem é a mesma em todos os computadores
		minha.resiste = lerpf(APAGA_DE, APAGA_ATE, fposmod(sin(float(minha.id) * 12.9898) * 43758.5453, 1.0))
		chamas.append(minha)
		if _chovia and molha > minha.resiste:
			minha.acesa = false
			minha.forca = 0.0
	if e_chama:
		var malha := n.get_child(0) as MeshInstance3D
		minha.malhas.append([malha, malha.scale])
	else:
		minha.brasas.append(n)
	# as luzes do mesmo braseiro
	for l in n.get_children() + n.get_parent().get_children():
		if l is OmniLight3D and not l in minha.luzes and l.global_position.distance_to(p) < 2.4:
			minha.luzes.append(l)
	if minha.forca < 1.0:
		_mostrar(minha)


## Onde a chama está agora (a da torre sobe quando ela melhora).
func onde(c: Chama) -> Vector3:
	if not c.malhas.is_empty() and is_instance_valid(c.malhas[0][0]):
		c.pos = (c.malhas[0][0] as Node3D).get_parent().global_position
	elif not c.brasas.is_empty() and is_instance_valid(c.brasas[0]):
		c.pos = (c.brasas[0] as Node3D).global_position
	return c.pos


# ---------------------------------------------------------------- apagar e acender

func _apagar(c: Chama) -> void:
	c.acesa = false
	c.na_mira = false
	var p := onde(c)
	if not _visto(c, p):
		return
	_vapor(p + Vector3(0, 0.15, 0))
	if _som <= 0.0 and Util.flat_dist(main.player.global_position, p) < 26.0:
		_som = 0.35
		Fx.play_em("chiado", p, 2.0, 0.14)  # quem ouve é a câmera, a 18 m, com o barulho da chuva por cima


## Pega fogo de novo. `sopro`: com fagulhas e som (flecha, tocha).
func acender(c: Chama, sopro: bool = true) -> void:
	c.na_mira = false
	if c.acesa or chove():
		return
	c.acesa = true
	var p := onde(c)
	if not sopro or not _visto(c, p):
		return
	Fx.play_em("acende", p, -2.0, 0.1)
	_labareda(p)


func _visto(c: Chama, p: Vector3) -> bool:
	if DisplayServer.get_name() == "headless" or main.player == null or c.malhas.is_empty():
		return false
	return Util.flat_dist(main.player.global_position, p) < PERTO and (c.malhas[0][0] as Node3D).get_parent().is_visible_in_tree()


func _mudar(c: Chama, delta: float) -> void:
	var alvo := 1.0 if c.acesa else 0.0
	if c.forca == alvo:
		return
	c.forca = move_toward(c.forca, alvo, delta / (PEGA if c.acesa else MORRE))
	_mostrar(c)


func _mostrar(c: Chama) -> void:
	var k := c.forca
	# acendendo, a chama passa do tamanho e assenta; apagando, murcha para os lados por último
	var alto := k * (1.0 + 0.45 * sin(k * PI)) if c.acesa else k * k
	var largo := lerpf(0.45, 1.0, k)
	for p in c.malhas:
		if is_instance_valid(p[0]):
			var m := p[0] as MeshInstance3D
			var e: Vector3 = p[1]
			m.visible = k > 0.02
			m.scale = Vector3(e.x * largo, e.y * maxf(alto, 0.02), e.z)
	for b in c.brasas:
		if is_instance_valid(b):
			b.emitting = k > 0.4
	for l in c.luzes:
		if is_instance_valid(l):
			l.visible = k > 0.3 and not (c.torre != null and is_instance_valid(c.torre) and c.torre.extinguished_left > 0.0)
	if c.torre != null and is_instance_valid(c.torre):
		c.torre.brasa_fria = not c.acesa
	_esfriar(c)


## As chamas ao alcance da mão que não têm dono, ou cujo dono não apareceu, pegam sozinhas.
func _acender_chao() -> void:
	for c in chamas:
		if c.acesa:
			continue
		if c.alta:
			if seco > ALTO_SOZINHA and not c.na_mira:
				acender(c)
		elif seco > CHAO_SOZINHA + c.resiste or (c.qual == "" and seco > 6.0 + c.resiste):
			acender(c)
		elif c.qual == "forja" and seco > 3.0 and not main.abrigo.cuida(main.ivo) and not main.ivo.caido:
			acender(c)


# ---------------------------------------------------------------- tocha dos moradores (moradores.gd)

func _da_pessoa(nome: String) -> Chama:
	if seco <= 1.0 or chove():
		return null
	for c in chamas:
		if not c.acesa and c.qual != "" and ACENDE[c.qual] == nome:
			return c
	return null


## Leva o morador até o fogo dele com a tocha na mão. false = não tem nada para acender.
func conduz(g: Dictionary, delta: float) -> bool:
	var c := _da_pessoa(String(g["nome"]))
	if c == null:
		return false
	var no: Node3D = g["no"]
	var lado := no.global_position - c.pos
	lado.y = 0.0
	var lugar: Vector3 = c.pos + (lado.normalized() if lado.length() > 0.1 else Vector3.BACK) * float(LONGE_DO_FOGO[c.qual])
	lugar.y = 0.0
	g["chegou"] = false
	var falta := lado.length() - float(LONGE_DO_FOGO[c.qual])
	# alguém parado bem no lugar dele: acende dali mesmo, mas só se já estiver do lado do fogo
	if falta > 0.25 and not (falta < 1.0 and main.multidao.ocupado(g["corpo"], lugar)):
		c.tocha = 0.0
		g["corpo"].firme = false
		main.multidao.andar(g["corpo"], lugar, 2.1, delta)
		var v: Vector2 = g["corpo"].vel
		if v.length() > 0.3:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(Vector3(v.x, 0, v.y).normalized()), clampf(delta * 9.0, 0.0, 1.0))
		main.moradores.animar(g, "walk")
		return true
	g["corpo"].firme = true
	no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(-lado.normalized()), clampf(delta * 9.0, 0.0, 1.0))
	main.moradores.animar(g, "idle")
	c.tocha += delta
	if c.tocha >= TOCHA:
		c.tocha = 0.0
		acender(c)
	return true


## O que ele faz com as mãos enquanto isso (pose_oficio.gd).
func acao(g: Dictionary) -> String:
	var c := _da_pessoa(String(g["nome"]))
	return "" if c == null else ("acender" if c.tocha > 0.0 else "tocha")


# ---------------------------------------------------------------- flechas dos vigias

## Uma chama do alto só se acende com o braseiro no lugar (portão desabado não tem mais o dele).
func _de_pe(c: Chama) -> bool:
	return not c.malhas.is_empty() and (c.malhas[0][0] as Node3D).get_parent().is_visible_in_tree()


## A próxima chama para o vigia do portão `setor`: as dele primeiro, depois ajuda os outros. null = acabou.
func proxima(setor: int, de: Vector3) -> Chama:
	if seco < FLECHAS_DE or chove():
		return null
	var melhor: Chama = null
	var nota := INF
	for c in chamas:
		if c.acesa or not c.alta or c.na_mira or (c.setor != setor and seco < AJUDA) or not _de_pe(c):
			continue
		# as torres dos jogadores antes de tudo: é delas que a defesa precisa
		var n := de.distance_to(onde(c)) + (60.0 if c.setor != setor else 0.0) - (100.0 if c.torre != null else 0.0)
		if n < nota:
			nota = n
			melhor = c
	return melhor


## O vigia `v` começa a puxar o arco para esta chama; o fogo pega quando a flecha chega nela.
func atirar(v, c: Chama) -> void:
	c.na_mira = true
	v.flechada(onde(c) + Vector3(0, 0.12, 0), acender.bind(c), func(): c.na_mira = false)
	if Rede.host() and not Rede.convidados().is_empty():
		Rede.a_todos(&"sinal", ["flecha_fogo", 1, [get_tree().get_nodes_in_group("vigias").find(v), c.id]])


## Convidado: o anfitrião avisou que o vigia `i` está atirando na chama `id`.
func atirar_rede(i: int, id: int) -> void:
	var vigias := get_tree().get_nodes_in_group("vigias")
	for c in chamas:
		if c.id == id and i >= 0 and i < vigias.size():
			atirar(vigias[i], c)
			return


# ---------------------------------------------------------------- coop

## Foto lenta: as do alto que continuam apagadas depois da chuva (na chuva cada um apaga as suas).
func foto() -> Array:
	if chove():
		return []
	return chamas.filter(func(c): return c.alta and not c.acesa).map(func(c): return c.id)


## Acerta as que ficaram diferentes das do anfitrião em duas fotos seguidas: entrou na partida depois da chuva,
## ou uma flecha se perdeu no caminho.
func aplicar_rede(apagadas: Array) -> void:
	for c in chamas:
		if not c.alta or chove() or c.na_mira or c.acesa != (c.id in apagadas):
			_diferente.erase(c.id)
		elif not _diferente.has(c.id):
			_diferente[c.id] = true
		else:
			_diferente.erase(c.id)
			c.acesa = not c.acesa
			c.forca = 1.0 if c.acesa else 0.0
			_mostrar(c)


# ---------------------------------------------------------------- desenho

## Rolos que sobem uma vez e se rasgam (Fx.malha_fumaca): a luz da cena bate neles. `junto` 1 = saem todos de uma vez.
func _rolos(no: Node3D, tam: float, cor: Color, qtd: int, vida: float, junto: float, alfa: float, brasa: float = 0.0) -> CPUParticles3D:
	var chave := "%.2f|%s|%.2f" % [tam, cor.to_html(false), brasa]
	if not _malhas_rolo.has(chave):
		_malhas_rolo[chave] = Fx.malha_fumaca(tam, cor, brasa)
	var r := CPUParticles3D.new()
	r.mesh = _malhas_rolo[chave]
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.one_shot = true
	r.emitting = false
	r.amount = C.n(qtd)
	r.lifetime = vida
	r.explosiveness = junto
	r.direction = Vector3.UP
	r.angle_min = -180.0
	r.angle_max = 180.0
	r.scale_amount_min = 0.75
	r.scale_amount_max = 1.25
	r.scale_amount_curve = C.curva(0.4, 1.45)
	r.color_ramp = C.rampa(alfa, true)
	no.add_child(r)
	return r


## Vapor de fogo apagado: um sopro claro que sobe e se abre, um fio de fumaça escura que demora mais e as últimas brasas
## que saltam da lenha molhada.
func _vapor(p: Vector3) -> void:
	var no := C.temporario(main, p, "VaporDaChuva", 3.4)
	var claro := _rolos(no, 1.15, Color(0.6, 0.635, 0.65), 9, 1.5, 0.55, 0.62)
	claro.spread = 28.0
	claro.initial_velocity_min = 0.9
	claro.initial_velocity_max = 2.0
	claro.gravity = Vector3(0.35, 0.5, 0.1)
	claro.damping_min = 0.6
	claro.damping_max = 1.2
	claro.emitting = true
	var fio := _rolos(no, 0.75, Color(0.33, 0.32, 0.315), 7, 2.6, 0.0, 0.6)
	fio.spread = 7.0
	fio.initial_velocity_min = 0.7
	fio.initial_velocity_max = 1.1
	fio.gravity = Vector3(0.3, 0.15, 0.1)
	fio.emitting = true
	_brasas_saltam(no, C.n(6), 1.1, 2.4, 0.8)


## O fogo pegando: labaredas que abrem em volta, a estrela curta no meio, brasas que saltam e caem, e um bafo escuro atrás
## para aparecer de dia.
func _labareda(p: Vector3) -> void:
	var pal := C.paleta(Color(1.0, 0.5, 0.15))
	var no := C.temporario(main, p, "FogoPegou", 2.0)
	C.luz(no, Vector3(0, 0.5, 0), pal["energia"], 2.6, 5.0, 0.28)
	var bafo := _rolos(no, 0.95, Color(0.2, 0.17, 0.155), 6, 0.95, 0.9, 0.6, 0.9)
	bafo.spread = 40.0
	bafo.initial_velocity_min = 0.8
	bafo.initial_velocity_max = 1.8
	bafo.gravity = Vector3(0.2, 0.6, 0)
	bafo.emitting = true
	M.linguas(no, 0.32, 0.8, pal, {"qtd": 6, "tam": 0.62, "dura": 0.6, "ritmo": 0.42})
	K.estrela(no, Vector3(0, 0.45, 0), 0.8, pal, {"dura": 0.22, "giro": randf() * PI})
	_brasas_saltam(no, C.n(16), 2.0, 4.6, 0.9)


## Brasas (Fx.malha_brasa) que saltam uma vez, abrem e caem.
func _brasas_saltam(no: Node3D, qtd: int, vel_de: float, vel_ate: float, vida: float) -> void:
	var f := CPUParticles3D.new()
	f.mesh = Fx.malha_brasa()
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.one_shot = true
	f.emitting = false
	f.amount = maxi(2, qtd)
	f.lifetime = vida
	f.lifetime_randomness = 0.4
	f.explosiveness = 0.92
	f.particle_flag_align_y = true
	f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 0.18
	f.direction = Vector3.UP
	f.spread = 62.0
	f.initial_velocity_min = vel_de
	f.initial_velocity_max = vel_ate
	f.gravity = Vector3(0, -7.0, 0)
	f.scale_amount_min = 0.45
	f.scale_amount_max = 1.05
	f.scale_amount_curve = C.curva(1.0, 0.25)
	f.color_ramp = Fx._rampa_brasa
	no.add_child(f)
	f.emitting = true
