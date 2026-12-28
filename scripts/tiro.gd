## Golpe à distância: o projétil das armas de tiro ("forma": "tiro" em combos.gd), do arco e do cajado.
## Cada máquina voa o seu, com os mesmos números, então nada viaja pela rede quadro a quadro:
##   soltar(p, ...)   quem atirou: no anfitrião (ou solo) o projétil fere; no convidado ele é só o desenho, na hora
##   visual(main, a)  os outros computadores: chega por HabArma.visual, tipo "tiro"
## O dano passa por player._acertar, o mesmo caminho do corpo a corpo. O desenho fica em vfx_tiro.gd, por arma.
##
## Números do golpe em GOLPES (combos.gd), com o que falta vindo de PADRAO_TIRO:
##   "vel"        m/s                          "raio"      quanto o projétil encosta para os lados (m)
##   "atravessa"  inimigos além do primeiro    "quantos"   projéteis por golpe
##   "abre"       graus entre um e outro       "explode"   raio do estouro no fim do voo ou no primeiro alvo (0 = não)
##   "explode_dano"  parte do dano em quem está em volta     "empurra"  velocidade do empurrão do estouro (m/s)
##   "el"         elemento, quando não é o da arma                   "eco"       true = quem atirou não desenhou este
##   "ao_acertar" Callable(alvos, dano, op) -> bool no lugar de player._acertar, para poder que não é golpe da arma
##   "ao_estourar" Callable(centro), depois do estouro
## Quem muda isso por classe ou árvore é player.dados_do_tiro.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Combos = preload("res://scripts/combos.gd")
const Combate = preload("res://scripts/combate.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const VfxTiro = preload("res://scripts/vfx_tiro.gd")

## O que vai para os outros computadores, nesta ordem.
const NA_REDE := ["vel", "raio", "atravessa", "quantos", "abre", "explode", "el", "eco"]
## Altura em que o projétil chega ao alvo, a partir do chão (m).
const PEITO := 1.05
## O voo mais longo possível (s): guarda contra número errado.
const VIDA := 4.0
## De quanto em quanto (m) o chão do voo é medido.
const MEDE := 1.0
## Acertos do mesmo golpe mais juntos que isto (ms) valem um tremor e um som só.
const JUNTOS := 90

var main
var p = null            # quem atirou (pode sair da partida no meio do voo)
var arma := ""
var nome := ""
var g := {}
var forte := false
var dano := 0.0
var fere := false       # anfitrião ou solo
var meu := false        # atirado neste computador: quem sente o acerto
var dir := Vector3.FORWARD
var alcance := 10.0
var leva := {}          # o que os projéteis do mesmo golpe dividem: {"acertou": bool, "quando": ms do último acerto}
var _de := Vector3.ZERO
var _alto := PEITO
var _andou := 0.0
var _t := 0.0
var _falta := 0         # quantos ainda atravessa
var _ja: Array = []
var _outros: Array = [] # o que não é inimigo mas leva golpe (fios-âncora, Sinos Mudos)
var _piso := PackedFloat32Array()  # o chão do voo, a cada MEDE metros; vazio = voo reto na altura de quem atirou
var _chao0 := 0.0


# ---------------------------------------------------------------- de onde sai

## Golpe de tiro de `quem`. `dmg` = 0 no convidado: ali é só o desenho.
static func soltar(quem, nome_golpe: String, dados: Dictionary, ate: float, com_forca: bool, dmg: float) -> void:
	var rumo := _plano(quem.facing)
	_leque(quem.main, quem, String(quem.weapon_id), nome_golpe, dados, ate, rumo, com_forca, dmg)
	if Rede.host():
		var nums: Array = NA_REDE.map(func(k): return dados.get(k, ""))
		Rede.a_todos(&"sinal", ["fx_arma", 1, [["tiro", quem.global_position, ate, Color.WHITE, 0.0, rumo, nome_golpe, String(quem.weapon_id), quem.peer_id, nums]]])


## Outro jogador atirou: a = ["tiro", de, alcance, cor, 0, rumo, golpe, arma, peer, números]. Quem atirou já desenhou o seu.
static func visual(m, a: Array) -> void:
	var peer := int(a[8])
	var dados := Combos.golpe(String(a[6])).duplicate()
	for i in mini(NA_REDE.size(), (a[9] as Array).size()):
		dados[NA_REDE[i]] = a[9][i]
	if peer == Rede.meu_id() and not (dados.get("eco") is bool and dados["eco"]):
		return
	_leque(m, m.jogador_por_peer(peer), String(a[7]), String(a[6]), dados, float(a[2]), _plano(a[5]), Combos.nivel(String(a[6])) > 0, 0.0, a[1])


static func _leque(m, quem, id_arma: String, nome_golpe: String, dados: Dictionary, ate: float, rumo: Vector3, com_forca: bool, dmg: float, onde := Vector3.INF) -> void:
	if m == null or not is_instance_valid(m) or not (m as Node).is_inside_tree():
		return
	var fere_aqui: bool = dmg > 0.0 and not Rede.cliente()
	var existe: bool = quem != null and is_instance_valid(quem)
	var pe: Vector3 = quem.global_position if existe else onde
	var mao: Vector3 = VfxTiro.saida(quem, id_arma) if existe else pe + Vector3(0, 1.3, 0) + rumo * 0.6
	var n := maxi(1, int(dados.get("quantos", 1)))
	var junto := {"acertou": false, "quando": -JUNTOS}
	for i in n:
		var t = load("res://scripts/tiro.gd").new()
		t.name = "Tiro"
		t.main = m
		t.p = quem if existe else null
		t.arma = id_arma
		t.nome = nome_golpe
		t.g = dados
		t.forte = com_forca
		t.dano = dmg
		t.fere = fere_aqui
		t.meu = existe and quem == m.get("player")
		t.dir = rumo.rotated(Vector3.UP, deg_to_rad(float(dados.get("abre", 0.0)) * (i - (n - 1) * 0.5)))
		t.alcance = ate
		t.leva = junto
		t._falta = int(dados.get("atravessa", 0))
		t._partir(pe, mao)


static func _plano(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


func _partir(pe: Vector3, mao: Vector3) -> void:
	_de = pe
	_chao0 = pe.y
	_medir_chao()
	_alto = clampf(mao.y - pe.y, 0.7, 2.1)
	# a arma está um pouco ao lado do corpo: o projétil sai dela e fecha na linha da mira
	set_meta("lado", (mao - pe) * Vector3(1, 0, 1))
	main.add_child(self)
	global_position = _lugar(0.0)
	look_at(global_position + dir, Vector3.UP)
	if fere:
		_outros = feriveis(get_tree(), pe).filter(func(h): return not h.is_in_group("enemies"))
	VfxTiro.voo(self)


## Onde o projétil está depois de `d` metros: sai da ponta da arma e, em 2,5 m, já está na linha da mira.
func _lugar(d: float) -> Vector3:
	var lado: Vector3 = get_meta("lado")
	var k := smoothstep(0.0, 2.5, d)
	var q := _de + dir * maxf(d, 0.0)
	var na_mao := _de + lado + dir * d
	q = na_mao.lerp(q, k)
	return Vector3(q.x, _chao_do_voo(d) + lerpf(_alto, PEITO, smoothstep(0.0, 4.0, d)), q.z)


## Onde há mar, lago ou desfiladeiro no caminho, o projétil passa por cima: um buraco conta na altura do lado mais baixo dele.
## Sem isso a flecha para o colosso na ponte descia até o fundo do mar e subia do outro lado.
func _medir_chao() -> void:
	if not main.has_method("altura") or absf(_de.y - Efeitos.altura_chao(main, _de)) > 1.2:
		return
	var antes := PackedFloat32Array()  # o ponto mais alto até ali
	for i in ceili(alcance / MEDE) + 2:
		_piso.append(Efeitos.superficie(main, _de + dir * MEDE * i))
		antes.append(maxf(_piso[i], antes[i - 1] if i > 0 else -INF))
	var depois := -INF
	for i in range(_piso.size() - 1, -1, -1):
		depois = maxf(depois, _piso[i])
		_piso[i] = minf(antes[i], depois)


func _chao_do_voo(d: float) -> float:
	if _piso.is_empty():
		return _chao0
	var k := clampf(d / MEDE, 0.0, _piso.size() - 1.001)
	return lerpf(_piso[int(k)], _piso[int(k) + 1], fposmod(k, 1.0))


# ---------------------------------------------------------------- voo

func _process(delta: float) -> void:
	if not is_instance_valid(main):
		queue_free()
		return
	_t += delta
	var antes := _andou
	_andou = minf(alcance, _andou + float(g.get("vel", 24.0)) * delta)
	# o primeiro trecho começa no próprio corpo: quem está colado também leva
	var de := _de + dir * antes if antes > 0.0 else _de
	var ate := _de + dir * _andou
	if meu and main.fauna_viva != null:
		main.fauna_viva.atingir(func(q: Vector3, r: float) -> bool: return Util.dist_linha(q, de, ate) < float(g.get("raio", 0.3)) + r, _de, true)
	for t in _no_trecho(de, ate):
		_ja.append(t)
		global_position = _lugar(maxf(0.0, ((t.global_position as Vector3) - _de).dot(dir) - float(t.hit_radius)))
		if float(g.get("explode", 0.0)) > 0.0:
			_estourar(t)
			return
		_bater(t)
		if _falta <= 0:
			_sumir()
			return
		_falta -= 1
	global_position = _lugar(_andou)
	if _andou >= alcance or _t > VIDA:
		if float(g.get("explode", 0.0)) > 0.0:
			_estourar(null)
		else:
			VfxTiro.impacto(self, null)
			_sumir()


## Quem o projétil toca entre dois pontos, do mais perto para o mais longe.
func _no_trecho(de: Vector3, ate: Vector3) -> Array:
	var l: Array = []
	for t in _alvos():
		if not is_instance_valid(t) or t in _ja or not t.is_inside_tree() or float(t.get("health") if "health" in t else 1.0) <= 0.0:
			continue
		if Util.dist_linha(t.global_position, de, ate) < float(g.get("raio", 0.3)) + float(t.hit_radius):
			l.append([((t.global_position as Vector3) - _de).dot(dir), t])
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.map(func(par): return par[1])


## Tudo o que leva golpe de luta no andar de `onde`: inimigos, fios-âncora, Sinos Mudos. Árvore e pedra não.
static func feriveis(arvore: SceneTree, onde: Vector3) -> Array:
	return Util.no_andar(onde, arvore.get_nodes_in_group("hittable")).filter(func(h): return not h.is_in_group("recursos"))


func _alvos() -> Array:
	return Util.no_andar(_de, Util.inimigos_a_vista(main)) + _outros


func _bater(t) -> void:
	VfxTiro.impacto(self, t)
	_ferir([t], {"extra": _ja.size() > 1})


## Estoura em `t` (ou no ponto onde o voo acabou): ele leva o golpe inteiro e quem está em volta, uma parte.
func _estourar(t) -> void:
	var r := float(g["explode"])
	var centro: Vector3 = (t.global_position if t != null and float(t.hit_radius) < 1.5 else global_position)
	centro.y = Efeitos.superficie(main, centro) if not _piso.is_empty() else _chao0
	VfxTiro.estouro(self, centro, r)
	if meu and main.fauna_viva != null:
		main.fauna_viva.atingir(func(q: Vector3, raio: float) -> bool: return Util.flat_dist(q, centro) - raio <= r, centro)
	if t != null:
		_ferir([t])
	var volta: Array = _alvos().filter(func(e): return is_instance_valid(e) and e != t and e.is_inside_tree() and float(e.get("health") if "health" in e else 1.0) > 0.0 \
			and Util.flat_dist(e.global_position, centro) - float(e.hit_radius) <= r)
	if not volta.is_empty():
		_ferir(volta, {"fracao": float(g.get("explode_dano", 0.6))})
	if fere and float(g.get("empurra", 0.0)) > 0.0:
		for e in ([t] if t != null else []) + volta:
			empurrar(e, centro, float(g["empurra"]))
	if fere and _tem("ao_estourar"):
		(g["ao_estourar"] as Callable).call(centro)
	_sumir()


func _ferir(alvos: Array, op: Dictionary = {}) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return  # quem atirou saiu da partida no meio do voo
	if not fere:
		if meu and not bool(leva["acertou"]):
			leva["acertou"] = true
			p._sentir_golpe(forte)
		return
	var agora := Time.get_ticks_msec()
	op["segue"] = bool(leva["acertou"])
	op["quieto"] = agora - int(leva["quando"]) < JUNTOS
	op["onde"] = global_position
	op["arma"] = arma
	var acertou: bool = false
	if _tem("ao_acertar"):
		acertou = (g["ao_acertar"] as Callable).call(alvos, dano, op)
	else:
		acertou = p._acertar(alvos, dano, g, forte, String(g.get("el", "")), op)
	if acertou:
		leva["acertou"] = true
		leva["quando"] = agora


## O golpe traz esta função, e quem a emprestou ainda existe?
func _tem(chave: String) -> bool:
	return g.has(chave) and (g[chave] as Callable).is_valid()


## Joga o inimigo para longe de `centro` (colosso não sai do lugar, e os pesados saem metade). 12 m/s dão uns 3 m.
static func empurrar(e, centro: Vector3, vel: float) -> void:
	if not is_instance_valid(e) or not "knockback" in e or bool(e.get("is_colossus")) or float(e.health) <= 0.0:
		return
	var fora: Vector3 = (e.global_position - centro) * Vector3(1, 0, 1)
	if fora.length() < 0.05:
		fora = Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
	e.knockback = fora.normalized() * vel * (0.7 if String(e.kind) in Combate.PESADOS else 1.0)


## O corpo do projétil some; o rastro e as faíscas terminam sozinhos.
func _sumir() -> void:
	set_process(false)
	VfxTiro.fim(self)
	queue_free()
