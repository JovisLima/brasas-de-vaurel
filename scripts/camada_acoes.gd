## Gestos do dia a dia no corpo do jogador (corpo.gd): pescar, construir, beber o frasco e reerguer um aliado.
## É um SkeletonModifier3D depois da camada de golpes e antes do suaviza_corpo.gd, que faz as passagens. A base vem
## de clipes capturados (Universal Animation Library, CC0); por cima, os braços vão por IK até onde o gesto pede
## (a boca, a linha, o aliado no chão) e o tronco se mexe um pouco antes das mãos.
## No coop o gesto vai pelo texto da animação ("acao:<nome>:<n>", player.gd). Nada aqui decide regra do jogo.
extends SkeletonModifier3D

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const VaraPesca = preload("res://scripts/vara_pesca.gd")

## "dur" = segundos (0: até alguém parar); "clipe" e "t" = [início, fim] nele (nos sem fim, vai e volta);
## "pernas" = false deixa as pernas no andar; "depois" = gesto que continua este; "usa" = o que vai na mão direita
## no lugar da arma ("" = mão livre; sem a chave a arma fica).
const ACOES := {
	"beber": {"dur": 1.25, "clipe": "Consume", "t": [0.05, 1.3], "pernas": false},
	"obra": {"dur": 1.35, "clipe": "Fixing_Kneeling", "t": [1.0, 2.35], "usa": "martelo"},
	"reergue": {"dur": 0.0, "clipe": "Fixing_Kneeling", "t": [0.9, 4.2], "usa": ""},
	"reergue_puxa": {"dur": 0.75, "clipe": "Fixing_Kneeling", "t": [4.4, 5.15], "usa": ""},
	"levanta": {"dur": 1.35, "clipe": "LayToIdle", "t": [0.0, 1.53], "usa": "", "arma_em": 0.9},
	"pesca_lanca": {"dur": 0.95, "clipe": "Idle", "t": [0.0, 0.95], "usa": "vara", "depois": "pesca_espera"},
	"pesca_espera": {"dur": 0.0, "clipe": "Idle", "t": [0.0, 2.4], "usa": "vara"},
	"pesca_fisgou": {"dur": 0.0, "clipe": "Idle", "t": [0.0, 2.4], "usa": "vara"},
	"pesca_puxa": {"dur": 1.6, "clipe": "Idle", "t": [0.0, 1.6], "usa": "vara"},
	"pesca_enguia": {"dur": 1.6, "clipe": "Idle", "t": [0.0, 1.6], "usa": "vara"},
	"pesca_recolhe": {"dur": 0.65, "clipe": "Idle", "t": [0.0, 0.65], "usa": "vara"},
}
## Instantes (s) em que o martelo bate na obra.
const MARTELADAS := [0.34, 0.68, 1.02]
## Curvas do martelo: [segundo, 1 = no alto, 0 = batendo]. Sobe devagar, desce de uma vez e quica um pouco.
const MARTELO := [[0.0, 0.35], [0.17, 1.0], [0.34, 0.0], [0.39, 0.1], [0.53, 1.0], [0.68, 0.0], [0.73, 0.1], [0.87, 1.0], [1.02, 0.0], [1.08, 0.12], [1.35, 0.4]]
## A linha sai da vara neste segundo do arremesso.
## Pesca: [segundo, inclinação da vara (graus: 0 em pé, + para a frente), mão direita, tronco (graus para a frente),
## giro do tronco (graus), quadril para a frente (m), quadril para baixo (m)].
const VARA := {
	"pesca_lanca": [
		[0.0, 42.0, Vector3(-0.14, 1.06, 0.36), 2.0, 0.0, 0.0, 0.0],
		[0.28, -38.0, Vector3(-0.23, 1.38, 0.02), -8.0, -18.0, -0.05, 0.02],
		[0.4, -52.0, Vector3(-0.24, 1.44, -0.03), -11.0, -22.0, -0.07, 0.03],
		[0.54, 58.0, Vector3(-0.13, 1.3, 0.46), 11.0, 10.0, 0.07, 0.04],
		[0.7, 62.0, Vector3(-0.11, 1.14, 0.45), 10.0, 8.0, 0.06, 0.03],
		[0.95, 48.0, Vector3(-0.12, 1.06, 0.37), 4.0, 1.0, 0.02, 0.01]],
	"pesca_espera": [
		[0.0, 48.0, Vector3(-0.12, 1.06, 0.37), 4.0, 1.0, 0.02, 0.01],
		[1.2, 46.0, Vector3(-0.12, 1.07, 0.37), 3.0, 2.0, 0.01, 0.01],
		[2.4, 49.0, Vector3(-0.12, 1.05, 0.37), 4.5, 0.0, 0.02, 0.015],
		[3.3, 47.0, Vector3(-0.12, 1.06, 0.37), 4.0, 0.5, 0.02, 0.01],
		[3.55, 36.0, Vector3(-0.12, 1.12, 0.34), 1.0, -2.0, 0.0, 0.01],
		[3.95, 50.0, Vector3(-0.12, 1.05, 0.38), 5.0, 1.0, 0.03, 0.015],
		[4.6, 48.0, Vector3(-0.12, 1.06, 0.37), 4.0, 1.0, 0.02, 0.01]],
	"pesca_fisgou": [
		[0.0, 58.0, Vector3(-0.12, 1.03, 0.42), 7.0, 2.0, 0.04, 0.03],
		[0.22, 30.0, Vector3(-0.13, 1.1, 0.33), -7.0, -5.0, -0.07, 0.06],
		[0.6, 36.0, Vector3(-0.13, 1.07, 0.35), -5.0, -2.0, -0.06, 0.05],
		[1.0, 30.0, Vector3(-0.13, 1.1, 0.33), -7.0, -5.0, -0.07, 0.06]],
	"pesca_puxa": [
		[0.0, 40.0, Vector3(-0.13, 1.04, 0.38), -2.0, -2.0, -0.03, 0.06],
		[0.1, 50.0, Vector3(-0.13, 1.0, 0.42), 5.0, 3.0, 0.02, 0.08],
		[0.32, -22.0, Vector3(-0.2, 1.36, 0.16), -13.0, -14.0, -0.09, 0.02],
		[0.6, -14.0, Vector3(-0.22, 1.3, 0.16), -7.0, -10.0, -0.06, 0.02],
		[0.95, 6.0, Vector3(-0.24, 1.14, 0.2), -1.0, -6.0, 0.0, 0.01],
		[1.6, 18.0, Vector3(-0.24, 1.06, 0.24), 1.0, -2.0, 0.0, 0.0]],
	"pesca_recolhe": [
		[0.0, 46.0, Vector3(-0.12, 1.05, 0.37), 4.0, 1.0, 0.02, 0.01],
		[0.22, 12.0, Vector3(-0.15, 1.2, 0.26), -4.0, -6.0, -0.03, 0.01],
		[0.65, 28.0, Vector3(-0.17, 1.08, 0.28), 1.0, -2.0, 0.0, 0.0]],
}
## Quanto (s) o tronco vai à frente das mãos nos gestos da pesca.
const TRONCO_ANTES := 0.04
## Beber: [segundo, onde a mão esquerda segura o frasco (x, y a partir do quadril da cintura ou da boca), 0 = cintura .. 1 = boca].
const GOLE := [[0.0, 0.0], [0.14, 0.06], [0.42, 1.0], [0.9, 1.0], [1.12, 0.12], [1.25, 0.0]]

var corpo
var vara: Node3D
var _nome := ""
var _n := -1
var _peso_pernas := 1.0
var _na_mao := {}  # nome -> nó da ferramenta na mão direita
var _frasco: Node3D
var _batidas := 0


static func prender(quem, sk: Skeleton3D) -> Node:
	if quem.camada == null or quem.punho == null:
		return null
	for nome in ACOES:
		if not quem.camada._clipes.has(ACOES[nome]["clipe"]):
			return null
	var c = load("res://scripts/camada_acoes.gd").new()
	c.name = "CamadaAcoes"
	c.corpo = quem
	sk.add_child(c)
	return c


## Chamado pelo Corpo quando o gesto muda (inclusive para nenhum): troca o que está nas mãos.
func trocou() -> void:
	var a: Dictionary = ACOES.get(corpo.acao, {})
	_batidas = 0
	if _nome == "" or corpo.vel < 0.4:
		_peso_pernas = 1.0
	_nome = corpo.acao
	var usa: String = String(a.get("usa", "arma"))
	(corpo.punho as Node3D).visible = usa == "arma" and not corpo.morto
	for k in _na_mao:
		(_na_mao[k] as Node3D).visible = k == usa
	if usa in ["martelo", "vara"]:
		_ferramenta(usa).visible = true
	if usa == "vara":
		if vara == null:
			vara = VaraPesca.new()
			vara.corpo = corpo
			vara.cabo = _na_mao["vara"]
			add_child(vara)
		vara.alvo = corpo.acao_ponto
		vara.modo(corpo.acao)
	elif vara != null:
		vara.modo("")
	if corpo.acao == "beber":
		_por_frasco().visible = true
	elif _frasco != null:
		_frasco.visible = false
	var mf = get_skeleton().get_node_or_null("MaoFechada") if get_skeleton() != null else null
	if mf != null:
		mf.gesto = {"arma": "", "": "abertas"}.get(usa, "duas" if usa == "vara" and not corpo.acao in ["pesca_puxa", "pesca_enguia"] else "direita")
		if corpo.acao == "beber":
			mf.gesto = "esquerda"


## A ferramenta fica no lugar da arma: +Y corre pelo cabo, da mão para a ponta (Equipamento.punho).
func _ferramenta(nome: String) -> Node3D:
	if _na_mao.has(nome):
		return _na_mao[nome]
	var no := Node3D.new()
	no.name = "Ferramenta_" + nome
	corpo.punho.get_parent().add_child(no)
	no.transform = Transform3D(corpo.punho_base, corpo.punho.position)
	if nome == "martelo":
		Tripo.peca(no, "arm_martelo_pedra", 0.62, Vector3(0, -0.16, 0))
	_na_mao[nome] = no
	return no


## Frasco de Brasa: barriga de vidro com a brasa dentro, gargalo e rolha de cobre, na palma esquerda.
func _por_frasco() -> Node3D:
	if _frasco != null:
		return _frasco
	_frasco = Node3D.new()
	_frasco.name = "Frasco"
	Equipamento.anexo(corpo.modelo, "LeftHand").add_child(_frasco)
	# o gargalo (+Y) sai do lado do polegar
	var mao: Basis = corpo._mao_esq_base(Vector3.UP)
	var y := (mao.inverse() * Vector3.UP).normalized()
	var x := y.cross(Vector3(0, 0, 1) if absf(y.z) < 0.9 else Vector3(1, 0, 0)).normalized()
	_frasco.transform = Transform3D(Basis(x, y, x.cross(y)), corpo._palma_esq)
	Util.mesh(_frasco, Util.sphere(0.07), Color(0.95, 0.32, 0.06), Vector3(0, -0.015, 0), 0.35)
	Util.mesh(_frasco, Util.cyl(0.02, 0.03, 0.08, 10), Color(0.8, 0.5, 0.28), Vector3(0, 0.075, 0))
	Util.mesh(_frasco, Util.cyl(0.027, 0.027, 0.02, 10), Color(0.62, 0.38, 0.2), Vector3(0, 0.115, 0))
	Util.mesh(_frasco, Util.cyl(0.0725, 0.0725, 0.014, 14), Color(0.45, 0.28, 0.15), Vector3(0, -0.015, 0))
	return _frasco


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null or corpo.acao == "":
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)
	if not corpo.pode_agir():
		corpo.parar_acao()
		return
	corpo.acao_t += dt
	var a: Dictionary = ACOES[corpo.acao]
	var dur := float(a["dur"])
	if dur > 0.0 and corpo.acao_t >= dur:
		if not a.has("depois"):
			corpo.parar_acao()
			return
		corpo.agir(String(a["depois"]), corpo.acao_ponto)
		a = ACOES[corpo.acao]
		dur = float(a["dur"])
	var t: float = corpo.acao_t
	var tt: Array = a["t"]
	var trecho := float(tt[1]) - float(tt[0])
	var tc := float(tt[0]) + (trecho * t / dur if dur > 0.0 else pingpong(t, trecho))
	var pernas: bool = a.get("pernas", true)
	_peso_pernas = move_toward(_peso_pernas, 0.0 if corpo.vel > 0.6 else 1.0, dt * 8.0)
	_do_clipe(sk, corpo.camada._clipes[a["clipe"]], tc, _peso_pernas if pernas else 0.0)
	if t >= float(a.get("arma_em", INF)):
		(corpo.punho as Node3D).visible = true
	match corpo.acao:
		"beber":
			_beber(t)
		"obra":
			_martelar(t)
		"reergue", "reergue_puxa":
			_reerguer(t)
		"levanta":
			pass
		_:
			_pescar(t)


## Escreve o clipe nos ossos: tronco e braços inteiros; quadril e pernas conforme `pernas` (0 = as do andar).
func _do_clipe(sk: Skeleton3D, c: Dictionary, t: float, pernas: float) -> void:
	var an: Animation = c["anim"]
	var rot: Dictionary = c["rot"]
	var o: Dictionary = corpo._o
	var hip: int = o["Hips"]
	var esp: int = o["Spine"]
	var q_hip_clipe := an.rotation_track_interpolate(rot[hip], t)
	if pernas > 0.0:
		sk.set_bone_pose_rotation(hip, sk.get_bone_pose_rotation(hip).slerp(q_hip_clipe, pernas))
		if int(c["pos"]) >= 0:
			sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip).lerp(an.position_track_interpolate(int(c["pos"]), t), pernas))
		for nome in corpo.camada.PERNAS:
			if rot.has(o[nome]):
				sk.set_bone_pose_rotation(o[nome], sk.get_bone_pose_rotation(o[nome]).slerp(an.rotation_track_interpolate(rot[o[nome]], t), pernas))
	# o tronco segue a direção do clipe no mundo, mesmo com o quadril no ritmo da corrida
	sk.set_bone_pose_rotation(esp, (sk.get_bone_pose_rotation(hip).inverse() * q_hip_clipe * an.rotation_track_interpolate(rot[esp], t)).normalized())
	for nome in corpo.camada.TRONCO:
		if rot.has(o[nome]):
			sk.set_bone_pose_rotation(o[nome], an.rotation_track_interpolate(rot[o[nome]], t))


## Valor da coluna `k` da tabela no instante t, por uma curva que passa pelos pontos sem parar em cada um.
static func curva(tab: Array, t: float, k: int = 1) -> Variant:
	var i := 0
	while i < tab.size() - 2 and t > float(tab[i + 1][0]):
		i += 1
	var a: Array = tab[i]
	var b: Array = tab[i + 1]
	var ant: Array = tab[maxi(i - 1, 0)]
	var dep: Array = tab[mini(i + 2, tab.size() - 1)]
	var d := float(b[0]) - float(a[0])
	var u := clampf((t - float(a[0])) / d, 0.0, 1.0)
	var u2 := u * u
	var u3 := u2 * u
	# tangentes por segundo; nas pontas da tabela a curva começa e acaba parada
	var ma = (b[k] - ant[k]) / (float(b[0]) - float(ant[0])) * d if i > 0 else a[k] * 0.0
	var mb = (dep[k] - a[k]) / (float(dep[0]) - float(a[0])) * d if i < tab.size() - 2 else a[k] * 0.0
	return a[k] * (2.0 * u3 - 3.0 * u2 + 1.0) + ma * (u3 - 2.0 * u2 + u) + b[k] * (3.0 * u2 - 2.0 * u3) + mb * (u3 - u2)


## Inclina (para a frente) e gira o tronco por cima da pose, repartido pela coluna; a cabeça desfaz uma parte.
func _tronco(incl: float, giro: float) -> void:
	for par in [["Spine", 0.3], ["Spine1", 0.35], ["Spine2", 0.35], ["Head", -0.6]]:
		var p: float = par[1]
		corpo._por_base(par[0], Basis(Vector3.UP, giro * p) * Basis(Vector3.RIGHT, incl * p) * (corpo._base(par[0]) as Basis))


## Desloca o quadril sem tirar os pés do lugar.
func _quadril(frente: float, baixo: float) -> void:
	var pes := {}
	for lado in ["Left", "Right"]:
		pes[lado] = [corpo._pos(lado + "Foot"), corpo._base(lado + "Foot")]
	corpo._por_base("Hips", corpo._base("Hips"), corpo._pos("Hips") + Vector3(0, -baixo, frente))
	for lado in pes:
		corpo._perna(lado, pes[lado][0], Vector3(0.12 if lado == "Left" else -0.12, 0, 1).normalized(), pes[lado][1])


## A mão direita leva o cabo do que está nela ao ponto `p`, apontando para `dir`.
func _direita(p: Vector3, dir: Vector3, fio: Vector3) -> void:
	var cot := Vector3(-0.55, -0.6, -0.55).normalized()
	corpo._braco("Right", p, cot, null)
	var mao: Basis = corpo._base_da_mao(dir, fio)
	if corpo._pulso_gente:
		# gira o cabo na mão até o pulso ficar o mais reto possível; conta exata, porque a do corpo.gd anda de 10 em
		# 10 graus e aqui o movimento é lento o bastante para se ver o degrau
		var neutro: Basis = corpo._base("RightForeArm") * corpo._b("RightForeArm").inverse() * corpo._b("RightHand")
		var q := (mao * neutro.inverse()).get_rotation_quaternion()
		var eixo := dir.normalized()
		mao = Basis(eixo, -wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(eixo), q.w), -PI, PI)) * mao
	corpo._braco("Right", corpo._pulso(p, mao), cot, mao, corpo.PULSO_CONJURAR)


## A mão esquerda fecha no ponto `p`, com o polegar para `dir`.
func _esquerda(p: Vector3, dir: Vector3, cot := Vector3(0.6, -0.65, -0.45)) -> void:
	var mao: Basis = corpo._mao_esq_base(dir)
	corpo._braco("Left", p - mao * corpo._palma_esq, cot.normalized(), mao, corpo.PULSO_CONJURAR)


# ---------------------------------------------------------------- gestos

func _pescar(t: float) -> void:
	var tab: Array = VARA.get("pesca_puxa" if corpo.acao == "pesca_enguia" else corpo.acao, VARA["pesca_espera"])
	var fim := float(tab[-1][0])
	var tv := fmod(t, fim) if corpo.acao == "pesca_espera" else t
	if corpo.acao == "pesca_fisgou":
		tv = t if t < 0.22 else 0.22 + fmod(t - 0.22, fim - 0.22)
	var tremor := 0.0
	if corpo.acao == "pesca_fisgou":
		tremor = sin(t * 38.0) * 0.6 + sin(t * 23.0) * 0.4
	var ta := minf(tv + TRONCO_ANTES, fim)
	_quadril(curva(tab, ta, 5), curva(tab, ta, 6))
	_tronco(deg_to_rad(curva(tab, ta, 3) + tremor * 0.5), deg_to_rad(curva(tab, ta, 4)))
	var ang := deg_to_rad(curva(tab, tv, 1) + tremor * 1.6)
	var mao: Vector3 = curva(tab, tv, 2)
	# na volta da vara para trás ela passa por cima do ombro direito, não pela cabeça
	var dir := Vector3(-0.22 * smoothstep(0.3, -0.6, ang), cos(ang), sin(ang)).normalized()
	_direita(mao, dir, Vector3(0, -sin(ang), cos(ang)))
	if corpo.acao in ["pesca_puxa", "pesca_enguia"]:
		# solta a carretilha, estica a mão para receber o peixe e o mostra
		var vai := smoothstep(0.3, 0.62, t)
		var mostra := smoothstep(0.74, 1.0, t) * (1.0 - smoothstep(1.35, 1.6, t))
		var pega := (mao - dir * 0.17).lerp(Vector3(0.24, 1.2, 0.46), vai).lerp(Vector3(0.24, 1.36, 0.42), mostra)
		_esquerda(pega, dir.slerp(Vector3(-0.2, 0.95, 0.2).normalized(), vai))
	else:
		_esquerda(mao - dir * 0.17, dir)


func _martelar(t: float) -> void:
	var alto: float = curva(MARTELO, t)
	_tronco(deg_to_rad(lerpf(9.0, -5.0, curva(MARTELO, minf(t + 0.05, 1.35)))), deg_to_rad(-10.0 * alto))
	var ombro: Vector3 = corpo._pos("RightArm")
	var mao := ombro + Vector3(0.06, -0.46, 0.42).lerp(Vector3(-0.04, 0.1, 0.2), alto)
	# a cabeça do martelo atrasa em relação à mão e chega junto na batida
	var ang := deg_to_rad(lerpf(100.0, -30.0, curva(MARTELO, maxf(t - 0.025, 0.0))))
	_direita(mao, Vector3(0.05, cos(ang), sin(ang)).normalized(), Vector3(0, -sin(ang), cos(ang)))
	while _batidas < MARTELADAS.size() and t >= float(MARTELADAS[_batidas]):
		_batidas += 1
		var no: Node3D = _na_mao["martelo"]
		if no.is_inside_tree():
			Fx.burst(no.global_transform * Vector3(0, 0.42, 0) - Vector3(0, 0.12, 0), Color(0.85, 0.68, 0.42), 7, 2.2, 0.05, 0.35)
			if corpo.dono != null and corpo.dono.get("remoto") != true:
				Fx.play("construir", -12.0, 0.18)


func _beber(t: float) -> void:
	var g := clampf(curva(GOLE, t), 0.0, 1.06)
	var gole := smoothstep(0.75, 1.0, g)
	var cab: Basis = corpo._b("Head")
	corpo._por_base("Head", Basis(Vector3.RIGHT, -0.34 * gole) * (corpo._base("Head") as Basis).slerp(cab, 0.6))
	var boca: Vector3 = corpo._pos("Head") + corpo._base("Head") * cab.inverse() * Vector3(0, -0.1, 0.14)
	var em_pe := Vector3(0.1, 0.98, 0.15).normalized()
	# engolindo o frasco sobe e desce um nada
	var vira := Vector3(-0.2, -0.3 - 0.06 * sin(t * 17.0) * gole, -0.93).normalized()
	var dir := em_pe.slerp(vira, smoothstep(0.35, 1.0, g))
	var cintura: Vector3 = corpo._pos("Hips") + Vector3(0.24, 0.04, 0.16)
	var no_meio := Vector3(0.12, -0.02, 0.16) * sin(PI * clampf(g, 0.0, 1.0))  # o caminho faz uma curva, não uma reta
	_esquerda(cintura.lerp(boca - vira * 0.13, g) + no_meio, dir, Vector3(0.75, -0.6, -0.1))


func _reerguer(t: float) -> void:
	var m: Node3D = corpo.modelo
	var alvo: Vector3 = m.global_basis.orthonormalized().inverse() * (corpo.acao_ponto - m.global_position)
	alvo.x = clampf(alvo.x, -0.3, 0.3)
	alvo.z = clampf(alvo.z, 0.35, 0.75)
	alvo.y = clampf(alvo.y, 0.16, 0.5)
	if corpo.acao == "reergue":
		# as duas mãos no peito do aliado, empurrando no ritmo do tronco
		var p := 0.5 - 0.5 * cos(t * TAU * 1.5)
		_tronco(deg_to_rad(8.0 + 6.0 * p), 0.0)
		var baixo := Vector3(0, -0.05 * p, 0)
		_esquerda(alvo + Vector3(0.09, 0.05, 0) + baixo, Vector3(-0.8, 0.2, 0.55))
		corpo._braco("Right", alvo + Vector3(-0.09, 0.1, -0.05) + baixo, Vector3(-0.6, -0.4, -0.6).normalized(), null)
	else:
		# puxa o aliado pela mão enquanto fica em pé
		var u := smoothstep(0.0, 0.55, t)
		var mao := (alvo + Vector3(-0.05, 0.1, 0)).lerp(Vector3(-0.16, 1.12, 0.42), u)
		_tronco(deg_to_rad(lerpf(10.0, -7.0, u) * (1.0 - smoothstep(0.5, 0.75, t))), deg_to_rad(-14.0) * sin(PI * u))
		corpo._braco("Right", mao, Vector3(-0.6, -0.5, -0.6).normalized(), null)
