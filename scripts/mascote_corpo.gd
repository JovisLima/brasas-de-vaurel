## O corpo de um mascote no mundo: monta o modelo e segue o dono. Quem anda pisa no chão de verdade (ladeira, ponte,
## Fenda), espera o dono se afastar, acelera e freia; as passadas saem da velocidade
## ("marcha" em inimigo_tripo.gd), então o pé não patina. Quem voa plana à altura do ombro do dono, faz curva inclinado
## e, com o dono parado, dá uma volta em torno dele. No lobby fica no lugar que o palco dá. Cada computador move os seus,
## nada vai pela rede; o que ele faz pelo dono, e quando sai para levar carga, está em pets.gd.
extends Node3D

const Modelos = preload("res://scripts/modelos.gd")
const Util = preload("res://scripts/util.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Bichos = preload("res://scripts/vfx_mundo/bichos.gd")

## Lugar ao lado do dono (metros): para o lado e para trás. Com o dono em cima de alguma coisa (ponte, muralha, telhado,
## pedra), vale o mais perto destes que tenha onde pisar na altura dele; sem nenhum, fica embaixo, no chão atrás dele.
const LADO := 1.35
const ATRAS := 1.0
const FILA := 1.7
const NO_ALTO := [Vector2(0, FILA), Vector2(LADO, 0.4), Vector2(-LADO, 0.4), Vector2(0, 1.0)]
const DEGRAU := 1.3
const DEGRAU_SOBE := 0.7
## Velocidade máxima de subida e descida de quem anda (m/s): subir num muro vira um pulo.
const PULO := 14.0
## Anda quando o lugar dele fica a mais de COMECA metros e para a PARA: com um limite só, piscava entre andar e parar.
const COMECA := 0.95
const PARA := 0.22
const FORCA := 3.2
const ACEL := 20.0
const VEL_MAX := 9.5
## Mais longe que isto do dono (viagem, queda, Fenda), aparece ao lado dele.
const LONGE := 16.0
## Com o dono parado, só troca de lugar se ficou mais longe que isto dele (ou em cima dele).
const FOLGA_LONGE := 3.4
const FOLGA_PERTO := 0.85
## Na água, quem anda boia com esta parte do corpo de molho.
const CALADO := 0.32
## Quem voa: a cada tantos segundos com o dono parado, uma volta em torno dele.
const RONDA_ESPERA := 7.0
const RONDA_RAIO := 2.3
const RONDA_VEL := 2.6
## No escuro (noite, Fenda), uma luz fraca um palmo acima das costas mostra o corpo e o chão em volta: na cor "luz" dele
## ou, sem ela, no "brilho".
const LUZ_ALCANCE := 3.4
const LUZ_FORCA := 0.5
## A do Tecelãozinho, na tela do dono: é a utilidade dele (pets.gd).
const LUZ_FIADA := {"alcance": 14.0, "forca": 6.0, "alto": 2.8, "cai": 0.7}

## Com as essências ele cresce (mascotes.PORTE): fica um pouco mais longe do dono, na proporção de AFASTA, e quem voa sobe
## SOBE metros. Na última fase brilha por conta própria: olhos e veios mais fortes, rastro mais cheio e a luz acesa também de dia.
## No lobby cresce só metade, para não tapar as pessoas.
const AFASTA := 0.75
const SOBE := 0.4
const BRILHO_OLHOS := 1.7
const BRILHO_LUZ := {"escuro": 1.2, "dia": 0.35}

var main
var id := ""
var fase := 0
var porte := 1.0
var _folga := 1.0
var modelo: Node3D
## Altura do voo em metros (0 = anda no chão).
var voa := 0.0
## Muitas patas ou quatro: o corpo acompanha a ladeira. Bípede fica em pé.
var deita := false
var _pivo: Node3D
var _altura := 0.8
var _vel := Vector3.ZERO
var _andando := false
var _no_alto_s := 0.0
var _na_ponte := false
## Dono no alto: altura do piso no lugar escolhido (-INF = nenhum), e se o mascote está em cima de algo que não é o relevo.
var _piso_lugar := -INF
var _na_laje := false
var _no_ar := false
var _fora: Array[RID] = []
var _t := randf() * 20.0
var _parado_s := 0.0
var _ronda := -1.0
var _giro_vel := 0.0
var _dono_ant := Vector3.INF
var _dono_vel := 0.0
var _giro_ronda := 0.0
var _sino_s := 0.0
var _luz: OmniLight3D
## Foi levar carga ao Baú da Vila e ainda não voltou.
var fora := false


static func criar(quem_manda, qual: String, dados: Dictionary, altura_reserva: float, qual_fase := 0, qual_porte := 1.0) -> Node3D:
	var n: Node3D = new()
	n.main = quem_manda
	n.id = qual
	n.fase = qual_fase
	n.porte = lerpf(1.0, qual_porte, 0.5) if quem_manda.no_lobby() else qual_porte
	n._folga = 1.0 + (n.porte - 1.0) * AFASTA
	n.voa = float(dados.get("voa", 0.0))
	if n.voa > 0.0:
		n.voa += (n.porte - 1.0) * SOBE
	n.deita = bool(dados.get("deita", false))
	n.set_meta("id", qual)
	quem_manda.add_child(n)
	n._montar(dados, altura_reserva)
	return n


func _montar(dados: Dictionary, altura_reserva: float) -> void:
	_pivo = Node3D.new()
	add_child(_pivo)
	if InimigoTripo.tem("masc_" + id):
		modelo = InimigoTripo.criar(_pivo, "masc_" + id, porte, 0.3)
	else:
		var md: Array = main.EnemyScript.MODELOS[id]
		modelo = Modelos.monstro(_pivo, md[0], md[1], altura_reserva * porte, float(md[3]), md[4])
	set_meta("modelo", modelo)
	if InimigoTripo.tem("masc_" + id):
		_altura = float(InimigoTripo.dados("masc_" + id)["altura"]) * porte
	if dados.has("rastro"):
		var rastro := Bichos.rastro(dados["rastro"], dados["brilho"])
		rastro.position = Vector3(0, 0.45 * porte, 0)
		if fase >= 2:
			rastro.amount = int(rastro.amount * 1.8)
		_pivo.add_child(rastro)
	_por_luz(dados.get("luz", dados["brilho"]))
	if fase >= 2 and modelo is InimigoTripo and modelo.malha != null:
		var mat: ShaderMaterial = modelo.malha.material_override
		mat.set_shader_parameter("forca_olhos", float(InimigoTripo.dados("masc_" + id)["forca_olhos"]) * BRILHO_OLHOS)


func _por_luz(cor: Color) -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = Color(cor / maxf(cor.r, maxf(cor.g, cor.b)), 1.0).lerp(Color.WHITE, 0.12)
	_luz.omni_range = LUZ_ALCANCE
	_luz.light_specular = 0.2
	_luz.light_energy = 0.0
	_luz.visible = false
	_luz.position = Vector3(0, _altura + 0.3, 0)
	add_child(_luz)


func _iluminar(p, delta: float) -> void:
	var escuro: bool = main.is_night or main.masmorra.dentro(global_position)
	var fia: bool = id == "tecelao" and p == main.get("player")
	_luz.omni_range = LUZ_FIADA["alcance"] if fia else LUZ_ALCANCE * porte
	_luz.omni_attenuation = LUZ_FIADA["cai"] if fia else 1.0
	_luz.position.y = _altura + (LUZ_FIADA["alto"] if fia else 0.3)
	var forca: float = (BRILHO_LUZ["escuro"] if fase >= 2 else LUZ_FORCA) if escuro else BRILHO_LUZ["dia"] if fase >= 2 else 0.0
	if fia and escuro:
		forca = LUZ_FIADA["forca"]
	_luz.light_energy = move_toward(_luz.light_energy, forca, delta * (3.0 if fia else 0.5))
	_luz.visible = _luz.light_energy > 0.0


## Põe o mascote no lugar dele de uma vez (acabou de nascer ou ficou para trás).
func aparecer(p) -> void:
	if main.no_lobby():
		_posar(p, INF)
		return
	_na_ponte = _no_alto_s > 0.9
	_ignorar(p)
	global_position = _lugar(p)
	global_position.y = _chao(p) + voa
	rotation.y = Util.yaw_for(p.facing)
	_vel = Vector3.ZERO


## Sai correndo (ou voando) para a vila com a carga e some; `quando` é o estado que pets.gd dá ("parte" ou "fora").
func levar_carga(delta: float, quando: String) -> void:
	if fora:
		return
	if quando == "fora":
		fora = true
		visible = false
		Bichos.montaria_vai(main, global_position, id, 0.8)
		return
	var para: Vector3 = (main.bau_vila.global_position - global_position) * Vector3(1, 0, 1)
	_vel = _vel.move_toward(para.normalized() * VEL_MAX if para.length() > 1.5 else Vector3.ZERO, ACEL * delta)
	global_position += _vel * delta
	var chao := _terreno(global_position, global_position.y - voa, _calado()) + voa
	global_position.y = lerpf(global_position.y, chao, clampf(delta * 8.0, 0.0, 1.0))
	if _vel.length() > 0.3:
		rotation.y = lerp_angle(rotation.y, Util.yaw_for(_vel.normalized()), clampf(delta * 9.0, 0.0, 1.0))
	Modelos.tocar_monstro(modelo, "andar" if _vel.length() > 0.3 else "parado")


## Voltou da vila: aparece ao lado do dono.
func voltar(p) -> void:
	fora = false
	visible = true
	aparecer(p)
	Bichos.montaria_chega(main, global_position, id, 0.9)


func seguir(p, delta: float) -> void:
	if delta <= 0.0:
		return
	_t += delta
	if main.no_lobby():
		_posar(p, delta)
		return
	_iluminar(p, delta)
	var pos: Vector3 = p.global_position
	if _dono_ant != Vector3.INF:
		_dono_vel = lerpf(_dono_vel, minf(Util.flat_dist(pos, _dono_ant) / delta, 30.0), clampf(delta * 8.0, 0.0, 1.0))
	_dono_ant = pos
	_parado_s = _parado_s + delta if _dono_vel < 0.4 else 0.0
	_ignorar(p)
	# pulo dura menos de um segundo; ponte, muralha e telhado seguram o dono no alto
	_no_alto_s = _no_alto_s + delta if not main.masmorra.dentro(pos) and pos.y - _terreno(pos, pos.y) > 0.7 else 0.0
	_ver_ponte(p)
	if Util.flat_dist(global_position, pos) > LONGE or absf(global_position.y - pos.y) > LONGE * 2.0:
		aparecer(p)
		return
	if voa > 0.0:
		_voar(p, delta)
	else:
		_andar(p, delta)


## Lobby: parado no lugar dele, virado um pouco para o meio; gira junto quando se arrasta o personagem.
func _posar(p, delta: float) -> void:
	var lugar: Vector3 = main.palco.lugar_do_mascote(p, voa > 0.0)
	if voa > 0.0:
		lugar += Vector3(sin(_t * 0.6) * 0.1, sin(_t * 1.1) * 0.08, cos(_t * 0.43) * 0.1)
	global_position = lugar
	var olha: float = Util.yaw_for(p.facing) - signf(lugar.x) * main.palco.MASCOTE_GIRO
	rotation.y = lerp_angle(rotation.y, olha, 1.0 - exp(-delta * 9.0))
	Modelos.tocar_monstro(modelo, "parado")


# ---------------------------------------------------------------- onde fica o chão e o lugar dele

## O corpo do dono não conta como piso.
func _ignorar(p) -> void:
	if p is CollisionObject3D and (_fora.is_empty() or _fora[0] != p.get_rid()):
		_fora = [p.get_rid()]


## Altura do chão desenhado em `pos` (ou do gelo do lago). A Fenda não tem mapa: vale o piso que segura o dono. Com
## `calado`, a água também segura o mascote (natureza_viva.pisar).
func _terreno(pos: Vector3, do_dono: float, calado := INF) -> float:
	if main.masmorra.dentro(pos) or main.relevo == null or not main.relevo.pronto:
		var h := Util.piso(self, pos, do_dono + DEGRAU, do_dono - 8.0, _fora)
		return h if h > -INF else do_dono
	return main.natureza.pisar(pos, main.relevo.altura_malha(pos), calado)


## Quanto do corpo entra na água: quem voa passa por cima dela.
func _calado() -> float:
	return 0.0 if voa > 0.0 else _altura * CALADO


## O dono está em cima de alguma coisa (ponte, muralha, pedra)? Depois que ele desce, continua valendo até o mascote
## também pisar na terra.
func _no_alto() -> bool:
	return _na_ponte


func _ver_ponte(p) -> void:
	if _no_alto_s > 0.9:
		_na_ponte = true
	elif _na_ponte and (main.masmorra.dentro(p.global_position) or global_position.y - voa - _terreno(global_position, p.global_position.y, _calado()) < 0.6):
		_na_ponte = false


func _chao(p) -> float:
	var do_dono: float = p.global_position.y
	_na_laje = false
	_no_ar = false
	if not _no_alto():
		return _terreno(global_position, do_dono, _calado())
	if voa > 0.0:
		return do_dono
	var terra := _terreno(global_position, do_dono, _calado())
	var chao := maxf(terra, Util.piso(self, global_position, maxf(do_dono, global_position.y) + DEGRAU, terra + 0.1, _fora))
	_na_laje = chao > terra
	# subindo com o dono, ou cortando por fora da beira: vai pelo ar até o lugar que tem piso
	if _piso_lugar - chao > DEGRAU_SOBE:
		_na_laje = true
		_no_ar = true
		return _piso_lugar
	return chao


func _lugar(p) -> Vector3:
	var frente: Vector3 = p.facing
	var lado := Vector3(-frente.z, 0, frente.x)
	var longe := (1.35 if p.get("montado") == true else 1.0) * _folga
	if not _no_alto():
		return p.global_position + (lado * LADO - frente * ATRAS) * longe
	var melhor: Vector3 = p.global_position - frente * FILA * longe
	if voa > 0.0:
		return melhor
	_piso_lugar = -INF
	var menos := INF
	for v in NO_ALTO:
		var q: Vector3 = p.global_position + (lado * v.x - frente * v.y) * longe
		var d := Util.flat_dist(q, global_position)
		if d >= menos:
			continue
		var h := Util.piso(self, q, q.y + DEGRAU, q.y - DEGRAU, _fora)
		if h > -INF and h < q.y + DEGRAU_SOBE:
			menos = d
			melhor = q
			_piso_lugar = h if h > _terreno(q, h) + 0.15 else -INF
	return melhor


# ---------------------------------------------------------------- quem anda

func _andar(p, delta: float) -> void:
	var alvo := _lugar(p)
	var para := (alvo - global_position) * Vector3(1, 0, 1)
	var d := para.length()
	var do_dono := Util.flat_dist(global_position, p.global_position)
	if _andando or _no_ar:
		_andando = d > PARA
	elif _dono_vel > 0.6 or do_dono > FOLGA_LONGE or do_dono < FOLGA_PERTO * _folga or (_no_alto() and d > COMECA):
		_andando = d > COMECA
	var quer := Vector3.ZERO
	if _andando:
		quer = para / maxf(d, 0.001) * clampf(d * FORCA, 0.35, maxf(VEL_MAX, _dono_vel * 1.25))
		# o caminho passa por dentro do dono: desvia para o lado em que já está
		var fora: Vector3 = (global_position - p.global_position) * Vector3(1, 0, 1)
		if do_dono < 1.1 * _folga and do_dono > 0.01 and fora.dot(quer) < 0.0:
			var n: Vector3 = fora / do_dono
			quer = (quer - n * quer.dot(n)) + n * 0.8
	_vel = _vel.move_toward(quer, ACEL * delta)
	global_position += _vel * delta
	global_position.y += clampf((_chao(p) - global_position.y) * clampf(delta * 16.0, 0.0, 1.0), -PULO * delta, PULO * delta)
	var rapido := _vel.length()
	if rapido > 0.25:
		rotation.y = lerp_angle(rotation.y, Util.yaw_for(_vel / rapido), clampf(delta * 7.0, 0.0, 1.0))
	if deita:
		_deitar_na_ladeira(delta)
	Modelos.tocar_monstro(modelo, "andar" if rapido > 0.2 else "parado")
	if id == "arauto":
		_badalar(rapido, delta)


## O corpo de quem tem quatro patas ou mais acompanha a inclinação do chão embaixo dele.
func _deitar_na_ladeira(delta: float) -> void:
	var alvo := Vector3.ZERO
	if not _na_laje and not main.masmorra.dentro(global_position):
		var R := 0.4 * porte
		var f := -global_basis.z * R
		var l := global_basis.x * R
		var q := global_position
		var k := _calado()
		var arfa := atan2(_terreno(q + f, q.y, k) - _terreno(q - f, q.y, k), 2.0 * R)
		var tomba := atan2(_terreno(q + l, q.y, k) - _terreno(q - l, q.y, k), 2.0 * R)
		alvo = Vector3(clampf(arfa, -0.7, 0.7), 0.0, clampf(tomba, -0.7, 0.7))
	_pivo.rotation = _pivo.rotation.lerp(alvo, clampf(delta * 9.0, 0.0, 1.0))


## Badalinho: o sino do peito toca baixinho, um pouco desafinado, quando ele corre.
func _badalar(rapido: float, delta: float) -> void:
	_sino_s -= delta
	if rapido < 3.2 or _sino_s > 0.0:
		return
	_sino_s = randf_range(1.5, 2.6)
	Fx.play_em("sino", global_position + Vector3(0, 0.6, 0), -20.0, 0.12, 2.3)


# ---------------------------------------------------------------- quem voa

func _voar(p, delta: float) -> void:
	var alvo := _lugar(p)
	if _parado_s > RONDA_ESPERA and not _no_alto():
		# com o dono parado, uma volta inteira em torno dele e volta a pairar
		if _ronda < 0.0:
			var de: Vector3 = global_position - p.global_position
			_ronda = 0.0
			_giro_ronda = atan2(de.z, de.x)
		_ronda += delta * RONDA_VEL / RONDA_RAIO
		if _ronda > TAU + 0.6:
			_ronda = -1.0
			_parado_s = -randf_range(4.0, 9.0)
		else:
			var a := _giro_ronda + _ronda + 0.35
			alvo = p.global_position + Vector3(cos(a), 0, sin(a)) * RONDA_RAIO * _folga
	else:
		_ronda = -1.0
		# parado no ar ninguém fica imóvel: passeia devagar em volta do lugar dele
		alvo += Vector3(sin(_t * 0.6), 0, cos(_t * 0.43)) * 0.32
	# olha um pouco adiante: morro à frente, já sobe
	var chao := maxf(_chao(p), p.global_position.y - 0.4)
	if not _no_alto():
		chao = maxf(chao, _terreno(global_position + _vel * 0.35, chao, 0.0))
	var alto := chao + voa + sin(_t * 1.1) * 0.08
	if _ronda >= 0.0:
		alto += 0.35 * sin(clampf(_ronda / TAU, 0.0, 1.0) * PI)
	alvo.y = alto
	var quer := (alvo - global_position) * Vector3(2.6, 3.6, 2.6)
	var teto := maxf(VEL_MAX, _dono_vel * 1.3)
	if quer.length() > teto:
		quer = quer.normalized() * teto
	_vel = _vel.lerp(quer, 1.0 - exp(-delta * 4.5))
	global_position += _vel * delta
	var plano := Vector3(_vel.x, 0, _vel.z)
	var rapido := plano.length()
	_andando = rapido > (0.55 if _andando else 1.0)
	var antes := rotation.y
	if _andando:
		rotation.y = lerp_angle(rotation.y, Util.yaw_for(plano / rapido), 1.0 - exp(-delta * 5.0))
	else:
		rotation.y = lerp_angle(rotation.y, Util.yaw_for(p.facing), 1.0 - exp(-delta * 1.6))
	# curva: tomba para dentro dela; subida e descida: levanta ou abaixa o peito
	_giro_vel = lerpf(_giro_vel, angle_difference(antes, rotation.y) / delta, 1.0 - exp(-delta * 7.0))
	_pivo.rotation.z = lerpf(_pivo.rotation.z, clampf(_giro_vel * (0.05 + rapido * 0.05), -0.75, 0.75), 1.0 - exp(-delta * 6.0))
	_pivo.rotation.x = lerpf(_pivo.rotation.x, clampf(_vel.y * 0.14, -0.45, 0.45), 1.0 - exp(-delta * 6.0))
	Modelos.tocar_monstro(modelo, "andar" if _andando else "parado")
	if _andando and modelo != null and modelo.has_method("ritmo"):
		modelo.ritmo(0.85 + rapido * 0.07 + maxf(_vel.y, 0.0) * 0.25)
