## Coreografia dos golpes do jogador: o movimento próprio de cada golpe das armas e de cada habilidade.
## É um SkeletonModifier3D que roda depois das camadas de pose (corpo.gd, camada_golpes.gd) e antes do suaviza_corpo.gd.
## Os movimentos são escritos em quadros-chave (movimentos.gd): quadril, tronco, cabeça, mão direita, direção da arma,
## mão esquerda (e a arma dela, se houver), pés, giro do corpo inteiro e salto. Aqui eles viram curvas suaves e a pose sai por IK:
## - o quadril anda um pouco na frente do tronco, o tronco na frente da mão e a arma chega por último (o "chicote");
## - o fio da arma acompanha sozinho o plano do corte;
## - parado, o corpo inteiro faz o golpe; andando, só do tronco para cima (as pernas seguem no andar);
## - no fim a pose se mistura de volta com a que está nas camadas de baixo (guarda, andar).
## Só visual: quem decide dano e alcance é o player.gd, com os números de combos.gd.
extends SkeletonModifier3D

const Movimentos = preload("res://scripts/movimentos.gd")
const Combos = preload("res://scripts/combos.gd")

## Canais de cada quadro-chave, na ordem da tabela compilada. Ver movimentos.gd para o que cada um quer dizer.
enum {QX, QY, QZ, Q_GIRO, Q_INCL, Q_LADO, T_GIRO, T_INCL, T_LADO, C_GIRO, C_INCL, M_AZ, M_EL, M_R, A_AZ, A_EL, G_ROLA,
	E_X, E_Y, E_Z, CABO, SOLTA, PE_X, PE_Z, PE_Y, PE_G, PD_X, PD_Z, PD_Y, PD_G, GIRO, SALTO, B_AZ, B_EL, B_ROLA, CORDA, N_CANAIS}
## Nome no quadro-chave -> primeiro canal e quantos números ele leva.
const CHAVES := {"q": [QX, 3], "qg": [Q_GIRO, 1], "qi": [Q_INCL, 1], "ql": [Q_LADO, 1], "tg": [T_GIRO, 1], "ti": [T_INCL, 1], "tl": [T_LADO, 1],
	"cg": [C_GIRO, 1], "ci": [C_INCL, 1], "m": [M_AZ, 3], "a": [A_AZ, 2], "r": [G_ROLA, 1], "e": [E_X, 3], "cabo": [CABO, 1], "solta": [SOLTA, 1],
	"pe": [PE_X, 4], "pd": [PD_X, 4], "giro": [GIRO, 1], "salto": [SALTO, 1],
	"b": [B_AZ, 2], "br": [B_ROLA, 1], "corda": [CORDA, 1]}
## Quanto cada parte adianta (+) ou atrasa (-) no tempo, em segundos: é o que dá peso e solta o movimento.
const ADIANTA := {"quadril": 0.030, "tronco": 0.014, "mao": 0.0, "arma": -0.012, "esquerda": -0.02, "cabeca": -0.03, "pes": 0.02}
## Mistura de volta para a pose de baixo (s) quando o jogador anda no meio da volta, e quanto as pernas demoram para
## passar do golpe para o andar.
const PERNAS_ENTRA := 14.0
const PERNAS_SAI := 9.0
const VEL_ANDA := 0.55
## Pulso: quanto a mão dobra e o antebraço torce. O que passar disso a arma gira dentro da mão (os molinetes também),
## e assim a arma aponta sempre para onde o golpe pede, sem o pulso quebrar nem dar a volta de um quadro para o outro.
const DOBRA_PULSO := deg_to_rad(64.0)
const TORCE_PULSO := deg_to_rad(100.0)
const VEL_PULSO := 32.0
## Giro médio da arma (rad/s) na passagem de um golpe para o outro.
const GIRO_PASSAGEM := 15.0
## Em quantos segundos a pose do golpe freia quando começa a volta à guarda.
const FREIO := 0.05
## De que altura de "salto" (m) em diante os pés ficam onde o movimento põe, encolhidos no ar. Abaixo disso, o mais baixo pisa.
const SALTO_LIVRE := 0.06
## Quanto a ponta da arma pode entrar no chão (m); o golpe que crava tem a chave "crava".
const NO_CHAO := 0.06
## A que distância (m) do meio da cabeça a arma passa na volta à guarda.
const CABECA := 0.17
## Nas habilidades de classe a mão esquerda faz o gesto e o movimento não diz para onde vai a arma dela (punhal ou arco):
## ela fica em pé. No rumo do antebraço, atravessava o rosto sempre que a mão subia.
const EM_PE_ESQ := {"gemeas": Vector3(0.3, 0.94, 0.16), "arco": Vector3(-0.1, 0.98, 0.1), "harpa": Vector3(0.12, 0.98, 0.1)}
## Quanto o arco passa da mão, para cima e para baixo (nele, corpo.comprimento é o da flecha).
const MEIO_ARCO := 0.72

static var _feitos := {}

var corpo
var nome := ""
var _t := 0.0
var _peso := 0.0
var _peso_pernas := 1.0
var _golpe_n := -1
var _ult_evento := -1.0
var _tremor := 0.0
## A mão esquerda está no cabo da arma (mao_fechada.gd fecha os dedos).
var mao_esq := false
## Torção do antebraço e dobra do pulso em cada mão no quadro anterior (lado -> [radianos, rotação]).
var _pulsos := {}
## Giro da arma dentro da mão direita e, nas armas que usam as duas (corpo.arma_na_esq), dentro da esquerda.
var _na_mao := Quaternion.IDENTITY
var _na_mao_e := Quaternion.IDENTITY
## Quanto a mão direita puxa a corda do arco (0 = solta; arco_jogador.gd).
var corda := 0.0
## Passagem da pose que estava na tela até este movimento (ver _lembrar): quanto falta (1 = tudo), quanto dura, a pose
## guardada e as diferenças medidas no primeiro quadro.
var _nova := false
var _falta := 0.0
var _passou := 0.0
var _passagem := 0.1
var _teto_passagem := 0.1
var _saiu := {}
var _dif := {}
## Volta à guarda: osso (ou "arma") -> [rotação do golpe, rotação mostrada, peso] no quadro anterior.
var _volta := {}


static func prender(quem, sk: Skeleton3D) -> Node:
	Movimentos.nomes()  # monta a tabela já no carregamento: ela lê os arquivos das armas e travaria o primeiro golpe
	var c = load("res://scripts/coreografia.gd").new()
	c.name = "Coreografia"
	c.corpo = quem
	sk.add_child(c)
	return c


static func tem(golpe: String) -> bool:
	return Movimentos.tem(golpe)


## Movimento compilado: {"curvas": [[tempos, valores, inclinações] por canal], "dur", "acerto", "segura", ...}.
static func feito(golpe: String) -> Dictionary:
	if not _feitos.has(golpe):
		_feitos[golpe] = _compilar(Movimentos.de(golpe))
	return _feitos[golpe]


## Parte rápida do golpe [começo, fim], em segundos do movimento: onde a ponta da arma passa de 38% da maior velocidade.
## É nela que a meia-lua do corte nasce (vfx_cortes.gd). A chave "rastro" do movimento manda, se houver.
static func janela(golpe: String) -> Array:
	var f := feito(golpe)
	if f.has("rastro"):
		return f["rastro"]
	const PASSO := 0.01
	var acerto := float(f["acerto"])
	var de := maxf(0.0, acerto - 0.3)
	var ate := minf(float(f["dur"]), acerto + 0.16)
	var antes: Vector3 = arma_em(golpe, de, 1.0)[1]
	var vel := PackedFloat32Array([0.0])
	var maior := 0.0
	var t := de + PASSO
	while t <= ate:
		var p: Vector3 = arma_em(golpe, t, 1.0)[1]
		vel.append(p.distance_to(antes) / PASSO)
		if absf(t - acerto) < 0.09:
			maior = maxf(maior, vel[-1])
		antes = p
		t += PASSO
	var meio := clampi(int((acerto - de) / PASSO), 0, vel.size() - 1)
	for i in meio + 1:
		if vel[i] >= maior * 0.9:
			meio = i if de + i * PASSO > acerto - 0.09 else meio
	var a := meio
	while a > 0 and vel[a - 1] > maior * 0.38:
		a -= 1
	var b := meio
	while b < vel.size() - 1 and vel[b + 1] > maior * 0.38:
		b += 1
	f["rastro"] = [de + a * PASSO, maxf(de + b * PASSO, acerto + 0.02)]
	return f["rastro"]


## Avisos do movimento para os efeitos (player.evento_do_golpe → vfx_golpes.gd): [segundo, nome, ...]. Todo movimento
## tem "comeca", "corte" (a arma entrou na parte rápida) e "acerto"; a chave "eventos" acrescenta outros. O ataque
## pesado sendo segurado avisa "prepara".
static func eventos(golpe: String) -> Array:
	var f := feito(golpe)
	if not f.has("avisos"):
		var l: Array = [[0.0, "comeca"], [float(janela(golpe)[0]), "corte"], [float(f["acerto"]), "acerto"]]
		l.append_array(f.get("eventos", []))
		l.sort_custom(func(x, y) -> bool: return float(x[0]) < float(y[0]))
		f["avisos"] = l
	return f["avisos"]


static func _compilar(mv: Dictionary) -> Dictionary:
	var ts: Array = []
	var vs: Array = []
	for i in N_CANAIS:
		ts.append(PackedFloat32Array())
		vs.append(PackedFloat32Array())
	for q in mv["quadros"]:
		for k in q:
			if not CHAVES.has(k):
				continue
			var c: Array = CHAVES[k]
			var val = q[k]
			for j in int(c[1]):
				ts[int(c[0]) + j].append(float(q["t"]))
				vs[int(c[0]) + j].append(float(val[j]) if val is Array else float(val))
	var curvas: Array = []
	for i in N_CANAIS:
		curvas.append([ts[i], vs[i], _inclinacoes(ts[i], vs[i])])
	var r := mv.duplicate()
	r.erase("quadros")
	r["curvas"] = curvas
	r["dur"] = float(mv.get("dur", 0.6))
	r["acerto"] = float(mv.get("acerto", 0.2))
	# o último quadro é a guarda: a volta até ela é feita pela mistura (_voltar), com a guarda de verdade do corpo
	r["para"] = maxf(float(mv.get("volta", float(r["dur"]) * 0.7)), float(mv["quadros"][-2]["t"]) if mv["quadros"].size() > 1 else 0.0)
	# eixo do corte: em volta do que a arma gira entre o começo do golpe e o acerto; dele sai o lado do fio
	if not r.has("eixo"):
		var a := _direcao_em(curvas, float(r["acerto"]) - 0.055)
		var b := _direcao_em(curvas, float(r["acerto"]) + 0.015)
		var e := a.cross(b)
		r["eixo"] = e.normalized() if e.length() > 0.02 else Vector3.RIGHT
	# o mesmo para a lâmina da mão esquerda
	if not (ts[B_AZ] as PackedFloat32Array).is_empty() and not r.has("eixo_b"):
		var a := esfera(_valor(curvas[B_AZ], float(r["acerto"]) - 0.055), _valor(curvas[B_EL], float(r["acerto"]) - 0.055))
		var b := esfera(_valor(curvas[B_AZ], float(r["acerto"]) + 0.015), _valor(curvas[B_EL], float(r["acerto"]) + 0.015))
		var e := a.cross(b)
		r["eixo_b"] = e.normalized() if e.length() > 0.02 else r["eixo"]
	return r


## Inclinação em cada ponto (curva que não passa dos valores escritos: Fritsch–Carlson).
static func _inclinacoes(t: PackedFloat32Array, v: PackedFloat32Array) -> PackedFloat32Array:
	var n := t.size()
	var m := PackedFloat32Array()
	m.resize(n)
	if n < 2:
		return m
	var d := PackedFloat32Array()
	d.resize(n - 1)
	for i in n - 1:
		d[i] = (v[i + 1] - v[i]) / maxf(t[i + 1] - t[i], 0.0001)
	for i in range(1, n - 1):
		if d[i - 1] * d[i] <= 0.0:
			m[i] = 0.0
		else:
			var h0 := t[i] - t[i - 1]
			var h1 := t[i + 1] - t[i]
			var w1 := 2.0 * h1 + h0
			var w2 := h1 + 2.0 * h0
			m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i])
	return m


static func _valor(c: Array, t: float) -> float:
	var ts: PackedFloat32Array = c[0]
	var vs: PackedFloat32Array = c[1]
	var n := ts.size()
	if n == 0:
		return 0.0
	if t <= ts[0]:
		return vs[0]
	if t >= ts[n - 1]:
		return vs[n - 1]
	var i := mini(ts.bsearch(t, false) - 1, n - 2)
	var h := ts[i + 1] - ts[i]
	if h <= 0.0001:
		return vs[i + 1]
	var s := (t - ts[i]) / h
	var s2 := s * s
	var s3 := s2 * s
	var ms: PackedFloat32Array = c[2]
	return (2.0 * s3 - 3.0 * s2 + 1.0) * vs[i] + (s3 - 2.0 * s2 + s) * h * ms[i] + (-2.0 * s3 + 3.0 * s2) * vs[i + 1] + (s3 - s2) * h * ms[i + 1]


## Direção a partir de azimute (0 = frente, + = esquerda do personagem) e elevação em graus; a elevação pode passar
## de 90 (a arma aponta para trás por cima da cabeça).
static func esfera(az: float, el: float) -> Vector3:
	var a := deg_to_rad(az)
	var e := deg_to_rad(el)
	return Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))


static func _direcao_em(curvas: Array, t: float) -> Vector3:
	return esfera(_valor(curvas[A_AZ], t), _valor(curvas[A_EL], t))


## Mão (onde segura) e ponta da arma no espaço do modelo, sem esqueleto: para desenhar o corte no plano certo.
## O peito é aproximado pelo quadril e pela inclinação do tronco.
## Nos golpes da mão esquerda ("mao": "esq") é a arma dela; `lado` pede uma das duas.
static func arma_em(golpe: String, t: float, comprimento: float, lado: String = "") -> Array:
	var f := feito(golpe)
	if (lado if lado != "" else String(f.get("mao", ""))) == "esq":
		var cs: Array = f["curvas"]
		var pega := livre_em(golpe, t)
		return [pega, pega + Basis(Vector3.UP, deg_to_rad(_valor(cs[GIRO], t))) * esfera(_valor(cs[B_AZ], t), _valor(cs[B_EL], t)) * comprimento]
	var c: Array = f["curvas"]
	var r := Basis(Vector3.UP, deg_to_rad(_valor(c[GIRO], t)))
	var incl := deg_to_rad(_valor(c[T_INCL], t))
	var peito := Vector3(_valor(c[QX], t), 0.918 + _valor(c[QY], t) + _valor(c[SALTO], t), _valor(c[QZ], t)) \
			+ Basis(Vector3.UP, deg_to_rad(_valor(c[T_GIRO], t))) * Vector3(0, 0.47 * cos(incl), 0.47 * sin(incl))
	var mao := peito + esfera(_valor(c[M_AZ], t), _valor(c[M_EL], t)) * _valor(c[M_R], t)
	var d := esfera(_valor(c[A_AZ], t), _valor(c[A_EL], t))
	return [r * mao, r * (mao + d * comprimento)]


## Onde está a mão esquerda livre (o soco de esquerda) no segundo `t`, no espaço do personagem.
static func livre_em(golpe: String, t: float) -> Vector3:
	var c: Array = feito(golpe)["curvas"]
	var incl := deg_to_rad(_valor(c[T_INCL], t))
	var tronco := Basis(Vector3.UP, deg_to_rad(_valor(c[T_GIRO], t)))
	var ombro := Vector3(_valor(c[QX], t), 0.918 + _valor(c[QY], t) + _valor(c[SALTO], t), _valor(c[QZ], t)) + tronco * Vector3(0.17, 0.52 * cos(incl), 0.5 * sin(incl))
	return Basis(Vector3.UP, deg_to_rad(_valor(c[GIRO], t))) * (ombro + tronco * Vector3(_valor(c[E_X], t), _valor(c[E_Y], t), _valor(c[E_Z], t)))


# ---------------------------------------------------------------- andamento

## Chamado pelo Corpo quando um golpe com coreografia começa. `inicio` = segundos do movimento já feitos (o preparo do
## ataque pesado continua de onde estava).
func comecar(golpe: String, inicio: float = 0.0) -> void:
	nome = golpe
	_t = inicio
	_ult_evento = inicio - 0.0001 if inicio > 0.0 else -1.0
	_peso = 1.0
	_peso_pernas = 0.0 if corpo.vel > VEL_ANDA * 2.0 else 1.0
	_golpe_n = corpo.golpe_n
	_trocou(mistura())


## Outro movimento começou: em `dur` segundos o corpo sai da pose que estava na tela e entra nele.
func _trocou(dur: float) -> void:
	_nova = true
	_passagem = maxf(dur, 0.03)
	_teto_passagem = maxf(_passagem, float(feito(nome)["acerto"]) / ritmo * 0.78 if _t <= 0.0 else 0.0)
	_volta.clear()


## Velocidade em que o movimento toca (1 = como foi escrito).
var ritmo := 1.0


func ativa() -> bool:
	return nome != "" and _peso > 0.0


func preparando() -> bool:
	return corpo.preparo >= 0.0 and corpo.preparo_nome != "" and not corpo.em_golpe()


## A parte rápida do golpe (o rastro da arma só aparece nela).
func no_rastro() -> bool:
	var t: float = corpo.golpe_t * ritmo + float(corpo.golpe_ini)
	var r := janela(corpo.golpe)
	return t >= float(r[0]) and t <= float(r[1])


## Quanto do preparo ainda faltava quando o botão do ataque pesado soltou (s, já no ritmo do golpe).
func falta_preparo() -> float:
	return maxf(0.0, float(feito(corpo.golpe).get("segura", 0.0)) - float(corpo.golpe_ini)) / ritmo


## Quanto o jogador anda neste golpe (1 = normal): o golpe de pernas plantadas não anda.
func anda() -> float:
	var f := feito(corpo.golpe)
	if Combos.nivel(corpo.golpe) > 0 or float(f.get("anda", 1.0)) <= 0.0:
		return 0.0 if corpo.golpe_t * ritmo + float(corpo.golpe_ini) < float(f.get("prox", f["dur"])) else 0.6
	return float(Combos.golpe(corpo.golpe)["anda"]) if Combos.GOLPES.has(corpo.golpe) else float(f.get("anda", 1.0))


## Quanto dura a passagem da pose anterior até o começo deste golpe (suaviza_corpo.gd): acaba antes de a arma chegar.
func mistura() -> float:
	return clampf(float(feito(corpo.golpe)["acerto"]) / ritmo * 0.6, 0.05, 0.14)


func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or corpo == null:
		return
	var dt: float = delta * (corpo.ap.speed_scale if corpo.ap != null else 1.0)  # a pausa do acerto vale aqui também
	var golpeando: bool = corpo.em_golpe() and corpo.golpe_na_coreo
	var preparando: bool = not golpeando and corpo.preparo >= 0.0 and corpo.preparo_nome != ""
	if preparando:
		if nome != corpo.preparo_nome or _golpe_n >= 0:
			nome = corpo.preparo_nome
			_golpe_n = -1
			_t = 0.0
			_peso = 1.0
			_peso_pernas = 0.0 if corpo.vel > VEL_ANDA * 2.0 else 1.0
			_trocou(0.14)
			_avisar([0.0, "prepara"])
		_t = minf(corpo.preparo, float(feito(nome).get("segura", 0.3)))
		_tremor = smoothstep(0.35, 0.9, corpo.preparo)
	elif golpeando:
		_tremor = move_toward(_tremor, 0.0, dt * 10.0)
		_t = corpo.golpe_t * ritmo + float(corpo.golpe_ini)
	else:
		nome = ""
		_peso = 0.0
		_nova = false
		_falta = 0.0
		corda = 0.0
		corpo.no_ar = false
		if _na_mao_e != Quaternion.IDENTITY:
			_por_na_mao_esq(_na_mao_e.slerp(Quaternion.IDENTITY, clampf(dt * 18.0, 0.0, 1.0)) if _na_mao_e.get_angle() > 0.02 else Quaternion.IDENTITY)
		if _na_mao != Quaternion.IDENTITY:
			# cortado no meio (esquiva): a arma volta à pegada normal
			_por_na_mao(_na_mao.slerp(Quaternion.IDENTITY, clampf(dt * 18.0, 0.0, 1.0)) if _na_mao.get_angle() > 0.02 else Quaternion.IDENTITY)
		return
	var f := feito(nome)
	# volta à guarda: a pose se mistura com a de baixo depois de "solta" (e mais cedo se o jogador anda)
	var dur: float = f["dur"]
	var volta := float(f.get("volta", dur * 0.7))
	_peso = 1.0 if preparando else 1.0 - smoothstep(volta, dur, _t)
	var andando: bool = (corpo.vel > VEL_ANDA and (preparando or float(f.get("anda", 1.0)) > 0.0)) or corpo.caindo()
	_peso_pernas = move_toward(_peso_pernas, 0.0 if andando else 1.0, dt * (PERNAS_SAI if andando else PERNAS_ENTRA))
	_pose(sk, f["curvas"], f, dt)
	corda = _valor(f["curvas"][CORDA], _t) * _peso
	if golpeando:
		_soltar_eventos()


func _soltar_eventos() -> void:
	var antes := _ult_evento
	_ult_evento = maxf(antes, _t)
	for ev in eventos(nome):
		if float(ev[0]) > antes and float(ev[0]) <= _t:
			_avisar(ev)


func _avisar(ev: Array) -> void:
	if corpo.dono != null and corpo.dono.has_method("evento_do_golpe"):
		corpo.dono.evento_do_golpe(nome, ev)


# ---------------------------------------------------------------- pose

func _pose(sk: Skeleton3D, c: Array, f: Dictionary, dt: float) -> void:
	var t := _t
	var para: float = f["para"]
	if t > para:
		t = para + FREIO * (1.0 - exp((para - t) / FREIO))  # depois do golpe a pose para, e a mistura leva à guarda
	var tq := t + float(ADIANTA["quadril"])
	var tt := t + float(ADIANTA["tronco"])
	var tm := t + float(ADIANTA["mao"])
	var ta := t + float(ADIANTA["arma"])
	var te := t + float(ADIANTA["esquerda"])
	var tp := t + float(ADIANTA["pes"])
	var tc := t + float(ADIANTA["cabeca"])
	var gira := Basis(Vector3.UP, deg_to_rad(_valor(c[GIRO], t)))
	var salto := _valor(c[SALTO], t)
	corpo.no_ar = salto * smoothstep(0.0, 1.0, _peso_pernas) * _peso > 0.03  # andando as pernas não pulam: os pés seguem no chão
	# pose de baixo: para onde o corpo volta no fim
	var o: Dictionary = corpo._o
	var antes := {}
	for n in corpo.OSSOS:
		antes[n] = sk.get_bone_pose_rotation(o[n])
	var hip: int = o["Hips"]
	var hip_antes := sk.get_bone_pose_position(hip)
	var guarda_d := {}
	var guarda_e := {}
	if _peso < 1.0:
		guarda_d = _ler_braco(sk, "Right", Quaternion.IDENTITY)
		guarda_e = _ler_braco(sk, "Left", Quaternion.IDENTITY)
	if _nova:
		_lembrar(sk)
	else:
		_passou += dt
		_falta = 1.0 - smoothstep(0.0, 1.0, _passou / _passagem) if not _saiu.is_empty() else 0.0

	# ---- quadril
	var ms := Time.get_ticks_msec()
	var tremor := Vector3(sin(ms * 0.043), sin(ms * 0.037 + 1.3), sin(ms * 0.031 + 2.1)) * 0.006 * _tremor
	if corpo.tipo == "funda" and preparando():
		# a mão que faz a funda rodar acompanha o giro num círculo pequeno
		var funda = corpo.punho.get_node_or_null("Funda") if corpo.punho != null else null
		if funda != null:
			tremor += Vector3(-cos(funda.angulo), 0, sin(funda.angulo)) * 0.055
	var pernas := smoothstep(0.0, 1.0, _peso_pernas)
	if _peso_pernas > 0.0:
		var q_quadril := gira * Basis(Vector3.UP, deg_to_rad(_valor(c[Q_GIRO], tq))) * Basis(Vector3.RIGHT, deg_to_rad(_valor(c[Q_INCL], tq))) \
				* Basis(Vector3.BACK, -deg_to_rad(_valor(c[Q_LADO], tq)))
		var desloca := Vector3(_valor(c[QX], tq), _valor(c[QY], tq), _valor(c[QZ], tq))
		corpo._por_base("Hips", q_quadril * (corpo._b("Hips") as Basis), (corpo._p("Hips") as Vector3) + gira * desloca + Vector3(0, salto, 0))
		sk.set_bone_pose_rotation(hip, (antes["Hips"] as Quaternion).slerp(sk.get_bone_pose_rotation(hip), pernas))
	var hip_p := hip_antes.lerp(sk.get_bone_pose_position(hip), pernas * _peso)
	if _falta > 0.0:
		if _nova:
			_dif["quadril"] = (_saiu["quadril"] as Vector3) - hip_p
		hip_p += (_dif["quadril"] as Vector3) * _falta
	sk.set_bone_pose_position(hip, hip_p)
	_assentar(sk, "Hips", antes, _peso)

	# ---- coluna: do quadril de verdade até o peito pedido
	var peito := gira * Basis(Vector3.UP, deg_to_rad(_valor(c[T_GIRO], tt))) * Basis(Vector3.RIGHT, deg_to_rad(_valor(c[T_INCL], tt))) \
			* Basis(Vector3.BACK, -deg_to_rad(_valor(c[T_LADO], tt)))
	var qh := ((corpo._base("Hips") as Basis) * (corpo._b("Hips") as Basis).inverse()).get_rotation_quaternion()
	var qp := peito.get_rotation_quaternion()
	for par in [["Spine", 0.3], ["Spine1", 0.68], ["Spine2", 1.0]]:
		corpo._por_base(par[0], Basis(qh.slerp(qp, par[1])) * (corpo._b(par[0]) as Basis))
		_assentar(sk, par[0], antes, _peso)
	# ---- cabeça: olha para a frente do golpe, dentro do que o pescoço aguenta
	var cab := gira * Basis(Vector3.UP, deg_to_rad(_valor(c[C_GIRO], tc))) * Basis(Vector3.RIGHT, deg_to_rad(_valor(c[C_INCL], tc)))
	var qc := cab.get_rotation_quaternion()
	var ang := qp.angle_to(qc)
	if ang > deg_to_rad(72.0):
		qc = qp.slerp(qc, deg_to_rad(72.0) / ang)
	corpo._por_base("Neck", Basis(qp.slerp(qc, 0.45)) * (corpo._b("Neck") as Basis))
	_assentar(sk, "Neck", antes, _peso)
	corpo._por_base("Head", Basis(qc) * (corpo._b("Head") as Basis))
	_assentar(sk, "Head", antes, _peso)
	peito = (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse()
	for lado in ["Left", "Right"]:
		corpo._por_base(lado + "Shoulder", peito * (corpo._b(lado + "Shoulder") as Basis))

	# ---- pernas
	for lado in ["Left", "Right"]:
		if _peso_pernas > 0.0:
			var i0 := PE_X if lado == "Left" else PD_X
			var s := 1.0 if lado == "Left" else -1.0
			var base: Vector3 = corpo._p(lado + "Foot")
			var alto := maxf(0.0, _valor(c[i0 + 2], tp))
			var giro_pe := Basis(Vector3.UP, deg_to_rad(_valor(c[i0 + 3], tp)))
			var alvo := gira * (base + Vector3(_valor(c[i0], tp), alto, _valor(c[i0 + 1], tp))) + Vector3(0, salto, 0)
			var pe_b := gira * giro_pe * Basis(Vector3.RIGHT, minf(alto * 4.2, 0.75))
			var joelho := gira * giro_pe * Vector3(0.16 * s, 0.0, 1.0).normalized()
			corpo._perna(lado, alvo, joelho, pe_b * (corpo._b(lado + "Foot") as Basis))
		for n in [lado + "UpLeg", lado + "Leg", lado + "Foot", lado + "ToeBase"]:
			if _peso_pernas > 0.0:
				sk.set_bone_pose_rotation(o[n], (antes[n] as Quaternion).slerp(sk.get_bone_pose_rotation(o[n]), pernas))
			_assentar(sk, n, antes, _peso)
		if _peso < 1.0 or _falta > 0.0:
			_firmar(lado)
	# sem salto, o pé mais baixo encosta no chão: com o quadril alto e os dois calcanhares erguidos a perna não alcançava, e
	# o corpo inteiro ficava no ar
	var sobra := minf(_sola("Left"), _sola("Right")) * pernas * (1.0 - smoothstep(0.0, SALTO_LIVRE, salto))
	if sobra > 0.0:
		sk.set_bone_pose_position(hip, sk.get_bone_pose_position(hip) - corpo._a_inv * Vector3(0, sobra, 0) / corpo._k)

	# ---- braço direito e arma. As duas pontas do golpe (sair da pose anterior e voltar à guarda) são feitas na mão e na
	# arma, não nas juntas: a mão contorna o peito e a arma gira direto de uma posição para a outra.
	var centro: Vector3 = ((corpo._pos("LeftArm") as Vector3) + (corpo._pos("RightArm") as Vector3)) * 0.5
	var segura := centro + gira * esfera(_valor(c[M_AZ], tm), _valor(c[M_EL], tm)) * _valor(c[M_R], tm) * (0.94 if corpo.pulso_reto() else 1.0) + tremor
	segura = _caminho(segura, centro, "Right", guarda_d, peito.z)
	var polo := _polo("Right", segura, guarda_d)
	_ombro("Right", segura)
	_assentar(sk, "RightShoulder", antes, _peso)
	var fim := 1.0 - smoothstep(0.45, 1.0, 1.0 - _peso)  # no fim da volta as juntas também entram na pose de baixo
	if corpo.pulso_reto():
		# mãos nuas, luvas e a mão da corda do arco: punho reto no antebraço
		corpo._braco("Right", segura, polo, null)
		for n in ["RightArm", "RightForeArm", "RightHand"]:
			_assentar(sk, n, antes, fim)
	else:
		var dir := gira * esfera(_valor(c[A_AZ], ta), _valor(c[A_EL], ta))
		var fio := (gira * (f["eixo"] as Vector3)).cross(dir)
		if fio.length() < 0.05:
			fio = gira * Vector3(0, 1, 0)
		fio = Basis(dir.normalized(), deg_to_rad(_valor(c[G_ROLA], ta))) * fio.normalized()
		# a mão que deixaria a arma onde o golpe pede, com a pegada normal
		var mao := (corpo._base_da_mao(dir, fio) as Basis).get_rotation_quaternion()
		if _peso < 1.0:
			mao = _voltar("arma", guarda_d["mao"], mao, _peso)
		if _falta > 0.0:
			mao = _sair("arma", _saiu["Right"]["mao"], mao)
		mao = _fora_da_cabeca(mao, segura, maxf(4.0 * _peso * (1.0 - _peso), 4.0 * _falta * (1.0 - _falta)))
		mao = _fora_do_chao(mao, segura, float(f.get("crava", NO_CHAO)))
		_segurar("Right", segura, Basis(mao), polo, corpo.tipo in ["lamina", "machado", "gemeas", "montante", "foice"], dt)
		for n in ["RightArm", "RightForeArm", "RightHand"]:
			_assentar(sk, n, antes, fim)
		_por_na_mao(((corpo._base("RightHand") as Basis).get_rotation_quaternion().inverse() * mao).normalized())

	# ---- braço esquerdo
	# arma de uma mão só ganha a esquerda no cabo quando o movimento pede (tem a chave "solta")
	var solta := clampf(_valor(c[SOLTA], te), 0.0, 1.0) if corpo.duas_maos() or not (c[SOLTA][0] as PackedFloat32Array).is_empty() else 1.0
	# a guarda parada das armas de duas mãos tem as duas no cabo; andando ele leva a arma só com a direita, e a esquerda larga
	# o cabo na volta (presa nele, ela cruzava o peito e só soltava no último instante, de uma vez)
	solta = lerpf(1.0 - corpo.influence if corpo.duas_maos() else 1.0, solta, _peso)
	mao_esq = solta < 0.5
	var arma_e = null
	if solta >= 1.0:
		var alvo_l := _mao_solta(c, te, gira)
		alvo_l = _caminho(alvo_l, corpo._pos("LeftArm"), "Left", guarda_e, peito.z)
		_ombro("Left", alvo_l)
		_assentar(sk, "LeftShoulder", antes, _peso)
		if corpo.arma_na_esq():
			arma_e = _arma_esquerda(c, f, ta, gira, alvo_l, guarda_e, dt)
		else:
			corpo._braco("Left", alvo_l, _polo("Left", alvo_l, guarda_e), null)
	else:
		var onde := _valor(c[CABO], ta)
		if _peso < 1.0:
			onde = lerpf(corpo.LANCA_MAO_ESQ_GENTE if corpo.familia() == "lanca" else float(corpo.MAO_ESQ.get(corpo.tipo, 0.0)), onde, _peso)
		if _falta > 0.0 and _saiu.has("onde"):
			onde = lerpf(onde, _saiu["onde"], _falta)
		var livre := _caminho(_mao_solta(c, te, gira), corpo._pos("LeftArm"), "Left", guarda_e, peito.z)
		_mao_no_cabo(sk, antes, onde, solta, livre, guarda_e, dt)
	for n in ["LeftArm", "LeftForeArm", "LeftHand"]:
		_assentar(sk, n, antes, fim)
	if corpo.arma_na_esq():
		_por_na_mao_esq(((corpo._base("LeftHand") as Basis).get_rotation_quaternion().inverse() * (arma_e as Quaternion)).normalized() if arma_e != null
			else _na_mao_e.slerp(Quaternion.IDENTITY, clampf(dt * 18.0, 0.0, 1.0)))
	_nova = false


## Braço esquerdo com a arma dele: o canal "b" diz para onde ela aponta (sem ele, em pé e longe do rosto). Devolve a mão que
## a deixaria assim com a pegada normal.
func _arma_esquerda(c: Array, f: Dictionary, ta: float, gira: Basis, onde: Vector3, guarda: Dictionary, dt: float) -> Quaternion:
	var dita := not (c[B_AZ][0] as PackedFloat32Array).is_empty()
	var dir := gira * (esfera(_valor(c[B_AZ], ta), _valor(c[B_EL], ta)) if dita else EM_PE_ESQ[corpo.tipo] as Vector3)
	var fio := (gira * (f.get("eixo_b", Vector3.RIGHT) as Vector3)).cross(dir)
	var dois_lados := 0.0
	if not dita and corpo.tipo == "arco":
		# o arco sobra para baixo da mão: com ela alta ele atravessa o braço e vira a barriga para longe do rosto, com ela
		# baixa passa por fora da perna
		dois_lados = MEIO_ARCO
		var rumo := (onde - (corpo._pos("Spine2") as Vector3)).normalized()
		var alta := maxf(rumo.y, 0.0)
		dir -= rumo * alta
		fio = (gira * Vector3(0, 0, 1)).lerp((onde - (corpo._pos("Head") as Vector3)).normalized(), alta)
		onde += gira * Vector3(0.12, 0.0, 0.0) * clampf(((corpo._pos("LeftArm") as Vector3).y - onde.y) / 0.3, 0.0, 1.0) * _peso * (1.0 - _falta)
	if fio.length() < 0.05:
		fio = gira * Vector3(0, 0, 1)
	fio = Basis(dir.normalized(), deg_to_rad(_valor(c[B_ROLA], ta))) * fio.normalized()
	var mao := (corpo._base_da_mao_esq(dir, fio) as Basis).get_rotation_quaternion()
	if _peso < 1.0:
		mao = _voltar("arma_e", guarda["mao"], mao, _peso)
	if _falta > 0.0:
		mao = _sair("arma_e", _saiu["Left"]["mao"], mao)
	if not dita:
		mao = _fora_da_cabeca(mao, onde, 1.0, corpo.punho_esq_base, dois_lados)
	mao = _fora_do_chao(mao, onde, float(f.get("crava", NO_CHAO)), corpo.punho_esq_base, dois_lados)
	_segurar("Left", onde, Basis(mao), _polo("Left", onde, guarda), corpo.tipo == "gemeas" and dita, dt)
	return mao


func _mao_solta(c: Array, te: float, gira: Basis) -> Vector3:
	return (corpo._pos("LeftArm") as Vector3) + gira * Basis(Vector3.UP, deg_to_rad(_valor(c[T_GIRO], te))) * Vector3(_valor(c[E_X], te), _valor(c[E_Y], te), _valor(c[E_Z], te))


# ---------------------------------------------------------------- emendas: sair da pose que estava na tela, voltar à guarda

## Guarda a pose que estava na tela no quadro anterior: os giros dos ossos, as mãos, a arma e onde a esquerda segurava.
func _lembrar(sk: Skeleton3D) -> void:
	_saiu = {}
	_dif = {}
	_passou = 0.0
	_falta = 0.0
	_pulsos.clear()
	var s = corpo.suaviza
	var n := sk.get_bone_count()
	if s == null or s._saida.size() != n:
		return
	var hip: int = corpo._o["Hips"]
	var agora: Array[Quaternion] = []
	var hip_agora := sk.get_bone_pose_position(hip)
	for i in n:
		agora.append(sk.get_bone_pose_rotation(i))
		sk.set_bone_pose_rotation(i, s._saida[i])
	sk.set_bone_pose_position(hip, s._saida_quadril)
	_saiu = {"giros": s._saida.duplicate(), "quadril": s._saida_quadril, "Right": _ler_braco(sk, "Right", _na_mao), "Left": _ler_braco(sk, "Left", _na_mao_e)}
	for lado in ["Right", "Left"]:
		_pulsos[lado] = _saiu[lado]["pulso"]
	if corpo.punho != null and corpo.duas_maos():
		var cabo := (Basis(_saiu["Right"]["mao"]) * (corpo.pegada() as Basis)).y.normalized()
		var v := (_saiu["Left"]["pega"] as Vector3) - (_saiu["Right"]["pega"] as Vector3)
		if (v - cabo * v.dot(cabo)).length() < 0.09:
			_saiu["onde"] = v.dot(cabo)
	for i in n:
		sk.set_bone_pose_rotation(i, agora[i])
	sk.set_bone_pose_position(hip, hip_agora)
	_falta = 1.0


## Lê um braço da pose que está no esqueleto: onde a mão segura, como ela está (com a arma na pegada normal), para onde
## o cotovelo aponta e quanto o pulso está torcido e dobrado.
func _ler_braco(sk: Skeleton3D, lado: String, na_mao: Quaternion) -> Dictionary:
	var ombro: Vector3 = corpo._pos(lado + "Arm")
	var cot: Vector3 = corpo._pos(lado + "ForeArm")
	var pulso: Vector3 = corpo._pos(lado + "Hand")
	var mao: Basis = corpo._base(lado + "Hand")
	var eixo := (pulso - ombro).normalized()
	var polo := (cot - ombro) - eixo * (cot - ombro).dot(eixo)
	polo = polo.normalized() if polo.length() > 0.02 else _cotovelo(lado, pulso)
	var guardados := {}
	for n in [lado + "Arm", lado + "ForeArm", lado + "Hand"]:
		guardados[n] = sk.get_bone_pose_rotation(corpo._o[n])
	corpo._braco(lado, pulso, polo, null)
	var reta: Basis = corpo._base(lado + "Hand")
	var q := (reta.inverse() * mao).get_rotation_quaternion()
	var torce := wrapf(2.0 * atan2(q.y, q.w), -PI, PI)
	var dobra := ((Basis((reta * Vector3.UP).normalized(), torce) * reta).inverse() * mao).get_rotation_quaternion()
	for n in guardados:
		sk.set_bone_pose_rotation(corpo._o[n], guardados[n])
	return {"pega": pulso + mao * _pega(lado), "mao": (mao.get_rotation_quaternion() * na_mao).normalized(), "polo": polo,
		"pulso": [torce, dobra if dobra.w >= 0.0 else -dobra]}


## Do pulso até onde a mão segura (eixos do osso da mão).
func _pega(lado: String) -> Vector3:
	if lado == "Left" and corpo.arma_na_esq():
		return (corpo.punho_esq as Node3D).position
	if corpo.punho == null or corpo.pulso_reto():
		return Vector3.ZERO
	if lado == "Right":
		return (corpo.punho as Node3D).position
	return corpo._palma_esq if corpo.duas_maos() or mao_esq else Vector3.ZERO


## Rotação `q` do golpe misturada com a da pose de baixo (`peso` 1 = só o golpe). Parte do que estava na tela no quadro
## anterior e chega sempre mais perto: misturar direto as duas mudava de lado quando elas passavam de meia volta.
func _voltar(chave: String, baixo: Quaternion, q: Quaternion, peso: float) -> Quaternion:
	var r := baixo.slerp(q, peso)
	if _volta.has(chave):
		var ant: Array = _volta[chave]
		var andou := (q * (ant[0] as Quaternion).inverse()).normalized()
		r = baixo.slerp((Quaternion.IDENTITY.slerp(andou, peso) * (ant[1] as Quaternion)).normalized(), clampf(peso / maxf(ant[2], 0.0001), 0.0, 1.0))
	_volta[chave] = [q, r.normalized(), peso]
	return r.normalized()


## Rotação `q` do golpe com o que ainda falta para sair da que estava na tela.
func _sair(chave: String, tela: Quaternion, q: Quaternion) -> Quaternion:
	if _nova or not _dif.has(chave):  # trocar da luva para uma arma no meio da passagem traz juntas que ela não tinha
		var d := (tela * q.inverse()).normalized()
		_dif[chave] = d if d.w >= 0.0 else -d
		if chave.begins_with("arma"):
			# a arma tem muito chão pela frente: a passagem estica um pouco para ela não chicotear
			_passagem = maxf(_passagem, minf((_dif[chave] as Quaternion).get_angle() / GIRO_PASSAGEM, _teto_passagem))
	return (Quaternion.IDENTITY.slerp(_dif[chave], _falta) * q).normalized()


func _assentar(sk: Skeleton3D, osso: String, antes: Dictionary, peso: float) -> void:
	var i: int = corpo._o[osso]
	var q := sk.get_bone_pose_rotation(i)
	if peso < 1.0:
		q = _voltar(osso, antes[osso], q, peso)
	if _falta > 0.0:
		q = _sair(osso, _saiu["giros"][i], q)
	sk.set_bone_pose_rotation(i, q)


## Quanto a mão se afasta do peito no meio das emendas, nas armas largas: a guarda do espadão e as unhas da âncora raspavam nele.
const FOLGA := {"montante": 0.9, "ancora": 0.9}


## Onde a mão está neste instante: do lugar que o golpe pede para a guarda (na volta) e a partir de onde ela estava na
## tela (no começo), contornando `centro` pela frente do corpo, do lado dela.
func _caminho(pedida: Vector3, centro: Vector3, lado: String, guarda: Dictionary, frente: Vector3) -> Vector3:
	var v := pedida - centro
	var fora := frente + Vector3(0.6 if lado == "Left" else -0.6, 0.0, 0.0)
	var folga := float(FOLGA.get(corpo.tipo, 0.0)) if lado == "Right" else 0.0
	if _peso < 1.0:
		v = _em_volta(v, (guarda["pega"] as Vector3) - centro, 1.0 - _peso, fora) * (1.0 + folga * _peso * (1.0 - _peso))
	if _falta > 0.0:
		v = _em_volta(v, (_saiu[lado]["pega"] as Vector3) - centro, _falta, fora) * (1.0 + folga * _falta * (1.0 - _falta))
	return centro + v


## De `a` até `b` em arco, passando por `fora` quando os dois são quase opostos. Sempre em volta do centro: em linha reta, a mão
## que ia de trás para a frente passava por ele e trocava de lado num quadro.
static func _em_volta(a: Vector3, b: Vector3, u: float, fora: Vector3) -> Vector3:
	var de := a.normalized()
	var ate := b.normalized()
	var meio := (de + ate + fora * (6.0 * smoothstep(0.0, 1.0, 0.5 - 0.5 * de.dot(ate)))).normalized()
	return de.slerp(meio, u).slerp(meio.slerp(ate, u), u) * lerpf(a.length(), b.length(), u)


## Para onde o cotovelo aponta, com as mesmas duas emendas.
func _polo(lado: String, alvo: Vector3, guarda: Dictionary) -> Vector3:
	var p := _cotovelo(lado, alvo)
	if _peso < 1.0:
		p = _meio(p, guarda["polo"], 1.0 - _peso)
	if _falta > 0.0:
		p = _meio(p, _saiu[lado]["polo"], _falta)
	return p


static func _meio(a: Vector3, b: Vector3, u: float) -> Vector3:
	var p := a.lerp(b, u)
	return p.normalized() if p.length() > 0.15 else a


# ---------------------------------------------------------------- braços

## No meio das emendas o pé pode passar do chão: sobe até a altura do descanso.
func _firmar(lado: String) -> void:
	var pe: Vector3 = corpo._pos(lado + "Foot")
	var piso: float = (corpo._p(lado + "Foot") as Vector3).y
	if pe.y > piso - 0.015:
		return
	var coxa: Vector3 = corpo._pos(lado + "UpLeg")
	var joelho: Vector3 = (corpo._pos(lado + "Leg") as Vector3) - (coxa + pe) * 0.5
	corpo._perna(lado, Vector3(pe.x, piso - 0.01, pe.z), joelho.normalized() if joelho.length() > 0.02 else Vector3(0, 0, 1), corpo._base(lado + "Foot"))


## A que altura (m) a sola está do chão: 0 com a ponta ou o calcanhar no lugar do descanso.
func _sola(lado: String) -> float:
	return minf((corpo._pos(lado + "Foot") as Vector3).y - (corpo._p(lado + "Foot") as Vector3).y, (corpo._pos(lado + "ToeBase") as Vector3).y - (corpo._p(lado + "ToeBase") as Vector3).y)


## A clavícula acompanha um pouco o braço: o ombro sobe quando a mão sobe e vai à frente quando ela estica.
func _ombro(lado: String, alvo: Vector3) -> void:
	var base: Vector3 = corpo._pos(lado + "Shoulder")
	var junta: Vector3 = corpo._pos(lado + "Arm")
	var de := (junta - base).normalized()
	var para := (alvo - junta).normalized()
	var ang := de.angle_to(para)
	if ang < 0.01:
		return
	var eixo := de.cross(para)
	if eixo.length() < 0.001:
		return
	corpo._por_base(lado + "Shoulder", Basis(eixo.normalized(), minf(ang * 0.2, deg_to_rad(22.0))) * (corpo._base(lado + "Shoulder") as Basis))


## Para onde o cotovelo aponta: para baixo e para fora com a mão baixa; para a frente e para fora com ela no alto.
func _cotovelo(lado: String, alvo: Vector3) -> Vector3:
	var s := -1.0 if lado == "Right" else 1.0
	var ombro: Vector3 = corpo._pos(lado + "Arm")
	var tronco := (corpo._base("Spine2") as Basis) * (corpo._b("Spine2") as Basis).inverse()
	var d := tronco.inverse() * (alvo - ombro).normalized()
	var alto := smoothstep(0.25, 0.85, d.y)
	var tras := smoothstep(0.1, 0.8, -d.z)
	var polo := Vector3(0.62 * s, -0.72, -0.32).lerp(Vector3(0.62 * s, 0.1, 0.78), alto)
	polo = polo.lerp(Vector3(0.75 * s, -0.55 + 0.6 * alto, -0.35 + 0.8 * alto), tras)
	# mão do outro lado do corpo: o cotovelo sobe para fora do peito
	var cruza := smoothstep(0.15, 0.7, -d.x * s)
	polo = polo.lerp(Vector3(0.45 * s, -0.35, 0.75), cruza)
	return tronco * polo.normalized()


## Põe o braço com a mão segurando o ponto `segura`. `mao` é a mão que deixaria a arma como o golpe pede com a pegada
## normal; `exata` = lâmina (os dedos do lado do fio), senão a mão gira em volta do cabo até o pulso ficar o mais reto
## possível.
func _segurar(lado: String, segura: Vector3, mao: Basis, polo: Vector3, exata: bool, dt: float) -> void:
	var pega := _pega(lado)
	var cabo_na_mao: Vector3 = (corpo.punho_base as Basis).orthonormalized().y if lado == "Right" \
			else ((corpo.punho_esq_base as Basis).orthonormalized().y if corpo.arma_na_esq() else _cabo_na_esq())
	var antes: Array = _pulsos.get(lado, [])
	var feita := mao
	var torce := 0.0
	var dobra := Quaternion.IDENTITY
	for passada in 2:
		corpo._braco(lado, segura - feita * pega, polo, null)
		var reta: Basis = corpo._base(lado + "Hand")
		var quer := mao
		if not exata:
			quer = Basis(_arco(reta * cabo_na_mao, mao * cabo_na_mao)) * reta
		# torção em volta do osso da mão: vai para o antebraço, pelo lado em que ele já estava enquanto der
		var q := (reta.inverse() * quer).get_rotation_quaternion()
		torce = 2.0 * atan2(q.y, q.w)
		var ref := float(antes[0]) if not antes.is_empty() else 0.0
		var perto := ref + wrapf(torce - ref, -PI, PI)
		if absf(perto) > TORCE_PULSO + 0.6:
			perto = wrapf(torce, -PI, PI)
		torce = clampf(perto, -TORCE_PULSO, TORCE_PULSO)
		if not antes.is_empty():
			torce = move_toward(ref, torce, VEL_PULSO * dt)
		var gira_b := Basis((reta * Vector3.UP).normalized(), torce)
		corpo._por_base(lado + "ForeArm", gira_b * (corpo._base(lado + "ForeArm") as Basis))
		reta = gira_b * reta
		# dobra do pulso
		dobra = _no_maximo((reta.inverse() * quer).get_rotation_quaternion(), DOBRA_PULSO)
		if not antes.is_empty():
			var passo := _no_maximo((antes[1] as Quaternion).inverse() * dobra, VEL_PULSO * dt)
			dobra = ((antes[1] as Quaternion) * passo).normalized()
		feita = (reta * Basis(dobra)).orthonormalized()
		corpo._por_base(lado + "Hand", feita)
	_pulsos[lado] = [torce, dobra]


## O cabo visto da mão esquerda fechada nele (eixos do osso da mão).
var _cabo_esq := Vector3.ZERO
func _cabo_na_esq() -> Vector3:
	if _cabo_esq == Vector3.ZERO:
		_cabo_esq = ((corpo._mao_esq_base(Vector3(0, 0, 1)) as Basis).inverse() * Vector3(0, 0, 1)).normalized()
	return _cabo_esq


## Menor rotação que leva a direção `de` até `para`.
static func _arco(de: Vector3, para: Vector3) -> Quaternion:
	var a := de.normalized()
	var b := para.normalized()
	if a.dot(b) < -0.9995:
		var fora := a.cross(Vector3.UP)
		return Quaternion((fora if fora.length() > 0.01 else a.cross(Vector3.RIGHT)).normalized(), PI)
	return Quaternion(a, b) if a.dot(b) < 0.99999 else Quaternion.IDENTITY


## A mesma rotação, com o ângulo limitado.
static func _no_maximo(q: Quaternion, limite: float) -> Quaternion:
	if q.w < 0.0:
		q = -q
	var a := q.get_angle()
	return q if a <= limite or a < 0.0001 else Quaternion.IDENTITY.slerp(q, limite / a)


## A arma não atravessa o chão: gira para cima até a ponta encostar nele.
## `dois_lados` > 0: a arma passa isso da mão para cima e para baixo, e vale a ponta de baixo.
func _fora_do_chao(mao: Quaternion, segura: Vector3, fundo: float, pegada = null, dois_lados := 0.0) -> Quaternion:
	var d := (Basis(mao) * ((pegada if pegada != null else corpo.pegada()) as Basis)).y.normalized()
	var comprido: float = maxf(corpo.comprimento, 0.1)
	if dois_lados > 0.0:
		comprido = dois_lados
		d *= -signf(d.y)
	if segura.y + d.y * comprido >= -fundo:
		return mao
	var plano := Vector3(d.x, 0.0, d.z)
	if plano.length() < 0.05:
		return mao
	var sobe := clampf((-fundo - segura.y) / comprido, -0.99, 0.99)
	return (_arco(d, plano.normalized() * sqrt(1.0 - sobe * sobe) + Vector3(0, sobe, 0)) * mao).normalized()


## Entre o golpe e a guarda a arma gira pelo caminho mais curto, que às vezes passa pela cabeça: ali ela abre e contorna.
## `dois_lados`: como em _fora_do_chao, e vale a ponta do lado da cabeça.
func _fora_da_cabeca(mao: Quaternion, segura: Vector3, peso: float, pegada = null, dois_lados := 0.0) -> Quaternion:
	if peso <= 0.0:
		return mao
	var d := (Basis(mao) * ((pegada if pegada != null else corpo.pegada()) as Basis)).y.normalized()
	var meio: Vector3 = (corpo._pos("Head") as Vector3) + (corpo._base("Head") as Basis) * (corpo._b("Head") as Basis).inverse() * Vector3(0, 0.1, 0.02)
	var v := meio - segura
	var longe := v.length()
	if longe < CABECA or longe > (dois_lados if dois_lados > 0.0 else float(corpo.comprimento)) + CABECA:
		return mao
	v /= longe
	if dois_lados > 0.0 and d.dot(v) < 0.0:
		d = -d
	var falta := asin(CABECA / longe) - d.angle_to(v)
	if falta <= 0.0:
		return mao
	var fora := d - v * d.dot(v)
	if fora.length() < 0.02:
		fora = (corpo._base("Head") as Basis) * (corpo._b("Head") as Basis).inverse() * Vector3(0, 0, 1)
	return (Quaternion(v.cross(fora).normalized(), falta * minf(peso * 2.0, 1.0)) * mao).normalized()


## Gira a arma dentro da mão direita.
func _por_na_mao(q: Quaternion) -> void:
	_na_mao = q
	var p := corpo.punho as Node3D
	if p != null:
		p.basis = Basis(q) * (corpo.pegada() as Basis)


func _por_na_mao_esq(q: Quaternion) -> void:
	_na_mao_e = q
	if corpo.punho_esq != null:
		(corpo.punho_esq as Node3D).basis = Basis(q) * (corpo.punho_esq_base as Basis)


## Mão esquerda no cabo, a `onde` metros da direita. Se o braço não alcança, a arma vem inteira para perto do corpo, em
## vez de a mão largar o cabo. `solta` (0..1) já é quanto ela saiu do cabo a caminho de `livre`.
func _mao_no_cabo(sk: Skeleton3D, antes: Dictionary, onde: float, solta: float, livre: Vector3, guarda: Dictionary, dt: float) -> void:
	var p := corpo.punho as Node3D
	if p == null:
		return
	var base: Basis = corpo._base("RightHand")
	var cabo: Vector3 = (base * p.transform.basis.y).normalized()
	var pulso_d: Vector3 = corpo._pos("RightHand")
	var ponto: Vector3 = pulso_d + base * p.position + cabo * onde
	_ombro("Left", ponto.lerp(livre, solta))
	_assentar(sk, "LeftShoulder", antes, _peso)
	var ombro: Vector3 = corpo._pos("LeftArm")
	var alcance: float = (float(corpo._len["LeftBraco"]) + float(corpo._len["LeftAntebraco"])) * 0.985 + 0.03
	var longe := ponto.distance_to(ombro) - alcance
	if longe > 0.0 and _peso > 0.0:
		var puxa := (ombro - ponto).normalized() * longe * (1.0 - solta) * _peso
		ponto += puxa
		var antebraco: Basis = corpo._base("RightForeArm")
		corpo._braco("Right", pulso_d + puxa, _cotovelo("Right", pulso_d + puxa), null)
		var d := (corpo._base("RightForeArm") as Basis).y
		corpo._por_base("RightForeArm", Basis(_arco(antebraco.y, d)) * antebraco)
		corpo._por_base("RightHand", base)
	_segurar("Left", ponto, corpo._mao_esq_base(cabo), _polo("Left", ponto, guarda), false, dt)
	if solta > 0.0:
		var feita: Basis = corpo._base("LeftHand")
		var alvo: Vector3 = (corpo._pos("LeftHand") as Vector3).lerp(livre, solta)
		corpo._braco("Left", alvo, _cotovelo("Left", alvo), null)
		corpo._por_base("LeftHand", feita.slerp(corpo._base("LeftHand"), solta))
