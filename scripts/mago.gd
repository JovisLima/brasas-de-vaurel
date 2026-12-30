## Mago, a classe do cajado. Aqui ficam o estado e as regras dela; o player.gd guarda um destes em `mago` e só chama
## nos momentos certos:
##   elemento()   o elemento da vez, que também é o dos dardos do cajado (player.elemento_da_mao)
##   lancar()     primeira habilidade, Roda dos Elementos: solta o poder da vez e passa para o próximo
##   conjurar_r() segunda habilidade, Conjunção: os três de uma vez, onde a mira mandar
##   no_tiro()    o que a classe e a árvore mudam nos dardos
##   mira()       medidas da mira de cada poder, as mesmas do dano (mira_disparo.gd)
## Quem decide dano e efeito é o anfitrião (ou o jogo solo). O convidado só vira a própria Roda e desenha a própria Bola
## de Fogo na hora; o resto chega pelos visuais de HabArma (vfx_mago.gd) e pela fotografia (foto/aplicar).
extends RefCounted

const Util = preload("res://scripts/util.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const Tiro = preload("res://scripts/tiro.gd")
const Combos = preload("res://scripts/combos.gd")
const MiraDisparo = preload("res://scripts/mira_disparo.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Estados = preload("res://scripts/estados_elementais.gd")

const CLASSE := "mago"
## A ordem da Roda e o nome do poder de cada elemento (HUD e fichas).
const ORDEM := ["fogo", "gelo", "raio"]
const PODER := {"fogo": "Bola de Fogo", "gelo": "Fileira de Gelo", "raio": "Relâmpago em Cadeia"}
## Passiva: fogo, gelo e raio do Mago enchem a medida do efeito mais depressa (estados_elementais._somar).
const FORCA := 1.5
## Dano dos poderes: vezes o da arma na mão.
const BOLA := "bola_de_fogo"  # os números do voo estão em combos.gd
const BOLA_ALCANCE := 12.0
const BOLA_DANO := 2.2
const GELO_ALCANCE := 9.0
const GELO_MEIA := 1.3
const GELO_VEL := 30.0
const GELO_DANO := 1.5
const RAIO_ALCANCE := 12.0
const RAIO_COS := 0.8
const RAIO_DANO := 1.9
const RAIO_PULO := 5.0        # m entre um alvo e o próximo
const RAIO_PULO_DANO := 1.2
const RAIO_SALTOS := 3
const RAIO_TONTO := 0.35
## Conjunção: alcance, raio, quando cada elemento cai (s) e quanto fere.
const R_ALCANCE := 12.0
const R_PERTO := 7.0          # onde ela cai sem mira nenhuma
const R_RAIO := 5.0
const R_TEMPOS := [0.55, 1.25, 2.0]
const R_DANO := [2.5, 1.0, 1.5]
const R_PUXA := 0.3           # s antes do gelo
const R_JOGA := 7.0           # o raio do fim joga para fora do círculo (m/s: 1 m)
## Galho Tormenta.
const CHAO_TIQUE := 0.5
const CHAO_DANO := 0.4        # do dano da arma, por segundo
const ESTOURO_RAIO := 2.5
const ESTOURO_DANO := 0.5
const ECO_ESPERA := 0.45
## Os poderes saem inteiros do cajado e do cetro; com outra arma na mão, mais fracos. O Mago também atira com o cetro, com
## os golpes do cajado; de longe ele fere menos do que de perto.
const SEM_CAJADO := 0.6
const CETRO := "cetro_brasa_negra"
const CETRO_COMO := "cajado_triade"
const CETRO_DANO := 0.78

var p  # player.gd
var proximo := 0
## A que distância a Conjunção cai: a mira escolhe, e o convidado manda junto com a direção.
var mira_dist := R_PERTO
var _previu_ms := -10000
var _fileiras: Array = []
var _estourando := false


func _init(quem) -> void:
	p = quem


func eh() -> bool:
	return p.oficio == CLASSE


func elemento() -> String:
	return ORDEM[proximo % ORDEM.size()]


## Atira com o que tem na mão (cajado ou cetro)? O arco não conta: a flecha dele tem o elemento e a passiva dele.
func atira() -> bool:
	return eh() and (String(p.weapon_id).begins_with("cajado_") or p.weapon_id == CETRO)


## Dano da arma na mão para um poder.
func dano_base() -> float:
	return dano_da_arma() * p.damage_mult() * (1.0 if atira() else SEM_CAJADO)


func dano_da_arma() -> float:
	return ArmasDeClasse.dano(p.weapon_id) * (CETRO_DANO if eh() and p.weapon_id == CETRO else 1.0)


## O que a classe e a árvore mudam no golpe de tiro `nome` (g é uma cópia dos números dele).
func no_tiro(g: Dictionary, nome: String) -> void:
	g["el"] = elemento()
	if Combos.nivel(nome) == 0:
		g["atravessa"] = int(g["atravessa"]) + int(p.talento("atravessa"))
	elif p.talento("empurra") > 0.0:
		g["empurra"] = p.talento("empurra")


# ---------------------------------------------------------------- mira

func mira(acao: String) -> Dictionary:
	if acao == "skill2":
		return {"forma": "alvo", "alcance": R_ALCANCE, "dist": clampf(mira_dist, 1.0, R_ALCANCE), "meia": 0.12, "raio": raio_r(), "cor": Color(0.82, 0.78, 1.0)}
	var el := elemento()
	var cor := Elementos.cor(el)
	match el:
		"fogo":
			return {"forma": "faixa", "alcance": BOLA_ALCANCE, "meia": float(Combos.golpe(BOLA)["raio"]), "raio": raio_da_bola(), "cor": cor}
		"gelo":
			return {"forma": "faixa", "alcance": GELO_ALCANCE, "meia": meia_do_gelo(), "cor": cor}
	return _mira_do_raio()


func _mira_do_raio() -> Dictionary:
	return {"forma": "leque", "alcance": RAIO_ALCANCE, "cos": RAIO_COS, "max": 1, "saltos": RAIO_SALTOS + int(p.talento("raio_saltos")), "pulo": RAIO_PULO, "cor": Elementos.cor("raio")}


func raio_da_bola() -> float:
	return float(Combos.golpe(BOLA)["explode"]) + p.talento("bola_raio")


func meia_do_gelo() -> float:
	return GELO_MEIA * (1.0 + p.talento("gelo_largo"))


func raio_r() -> float:
	return R_RAIO + p.talento("conj_raio")


# ---------------------------------------------------------------- Roda dos Elementos (E)

func lancar() -> void:
	var el := elemento()
	_virar()
	if Rede.cliente():
		_previu_ms = Time.get_ticks_msec()
		if el == "fogo":
			_bola(1.0)
		return
	conjurar(el, 1.0)
	if p.talento("eco") > 0.0:
		p.get_tree().create_timer(ECO_ESPERA, false).timeout.connect(_ecoar.bind(elemento(), p.talento("eco")))


func _virar() -> void:
	proximo = (proximo + 1) % ORDEM.size()
	if not Rede.cliente():
		HabArma.visual(p.main, ["mago_vez", p.global_position, 1.0, Elementos.cor(elemento()), 0.0, p.peer_id, proximo], true)


## Eco (fim da Tormenta): o próximo elemento sai atrás, mais fraco, sem virar a Roda outra vez.
func _ecoar(el: String, f: float) -> void:
	if is_instance_valid(p) and p.is_inside_tree() and not p.dead and eh():
		conjurar(el, f, true)


## Anfitrião ou solo: solta o poder de `el` com `f` do dano, para onde o Mago olha.
func conjurar(el: String, f: float, eco: bool = false) -> void:
	match el:
		"fogo":
			_bola(f, eco)
		"gelo":
			_fileira(f)
		_:
			_cadeia(f)


func _bola(f: float, eco: bool = false) -> void:
	var g: Dictionary = Combos.golpe(BOLA).duplicate()
	g["el"] = "fogo"
	g["explode"] = raio_da_bola()
	g["eco"] = eco
	if p.talento("empurra") > 0.0:
		g["empurra"] = p.talento("empurra")
	if Rede.cliente():
		Tiro.soltar(p, BOLA, g, BOLA_ALCANCE, true, 0.0)
		return
	g["ao_acertar"] = _queimou
	g["ao_estourar"] = _estourou
	Tiro.soltar(p, BOLA, g, BOLA_ALCANCE, true, dano_base() * BOLA_DANO * f)


func _queimou(alvos: Array, dano: float, op: Dictionary) -> bool:
	for t in alvos:
		ferir(t, dano * float(op.get("fracao", 1.0)), "fogo")
	if not p.remoto and not bool(op.get("quieto", false)):
		p._sentir_golpe(true)
	return not alvos.is_empty()


## A Bola de Fogo estourou em `centro`: com Chão em Chamas, o lugar continua queimando.
func _estourou(centro: Vector3) -> void:
	var dura: float = p.talento("chao_fogo")
	if dura <= 0.0:
		return
	var r := raio_da_bola()
	HabArma.visual(p.main, ["mago_chao", centro, r, Elementos.cor("fogo"), dura], true)
	_queimar_chao(centro, r, dura, dano_base() * CHAO_DANO * CHAO_TIQUE)


func _queimar_chao(centro: Vector3, r: float, falta: float, dano: float) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	for t in _em_volta(centro, r):
		ferir(t, dano, "fogo", false, false)
	if falta - CHAO_TIQUE > 0.01:
		p.get_tree().create_timer(CHAO_TIQUE, false).timeout.connect(_queimar_chao.bind(centro, r, falta - CHAO_TIQUE, dano))


func _fileira(f: float) -> void:
	var dir: Vector3 = _plano(p.facing)
	_fileiras.append({"de": p.global_position, "dir": dir, "meia": meia_do_gelo(), "t": 0.0, "dano": dano_base() * GELO_DANO * f, "ja": []})
	HabArma.visual(p.main, ["mago_fileira", p.global_position, GELO_ALCANCE, Elementos.cor("gelo"), GELO_ALCANCE / GELO_VEL, dir, meia_do_gelo()], true)


## O gelo corre pelo chão: cada inimigo leva quando a ponta passa por ele.
func _correr_gelo(delta: float) -> void:
	for l in _fileiras.duplicate():
		l["t"] += delta
		var ate: Vector3 = l["de"] + l["dir"] * minf(float(l["t"]) * GELO_VEL, GELO_ALCANCE)
		for t in Tiro.feriveis(p.get_tree(), l["de"]):
			if t in l["ja"] or Util.dist_linha(t.global_position, l["de"], ate) > float(l["meia"]) + float(t.hit_radius):
				continue
			(l["ja"] as Array).append(t)
			ferir(t, float(l["dano"]), "gelo", true, false)
		if float(l["t"]) * GELO_VEL >= GELO_ALCANCE:
			_fileiras.erase(l)


func _cadeia(f: float) -> void:
	var dir: Vector3 = _plano(p.facing)
	var alvos: Array = MiraDisparo.cadeia(p.inimigos(), p.global_position, dir, _mira_do_raio())
	var pontos: Array = alvos.map(func(e): return e.global_position)
	if pontos.is_empty():
		# ninguém na frente: o raio cai no chão, e o Mago vê que saiu
		pontos = [_no_chao(p.global_position + dir * RAIO_ALCANCE * 0.6)]
	HabArma.visual(p.main, ["mago_cadeia", p.global_position, 1.0, Elementos.cor("raio"), 0.0, dir, p.peer_id, pontos], true)
	for i in alvos.size():
		if ferir(alvos[i], dano_base() * (RAIO_DANO if i == 0 else RAIO_PULO_DANO) * f, "raio"):
			alvos[i].stun(RAIO_TONTO + p.talento("raio_tonto"), CLASSE)
	if not p.remoto and not alvos.is_empty():
		p._sentir_golpe(true)


# ---------------------------------------------------------------- Conjunção (R)

## Anfitrião ou solo: o meteoro cai, o gelo prende e o raio fecha, no mesmo lugar.
func conjurar_r() -> void:
	var centro := _no_chao(p.global_position + _plano(p.facing) * clampf(mira_dist, 1.0, R_ALCANCE))
	var r := raio_r()
	var dano := dano_base()
	HabArma.visual(p.main, ["mago_conjuncao", centro, r, Elementos.cor("raio"), 0.0, p.global_position, R_TEMPOS, p.talento("conj_puxa") > 0.0], true)
	for i in R_TEMPOS.size():
		p.get_tree().create_timer(float(R_TEMPOS[i]), false).timeout.connect(_cair.bind(ORDEM[i], centro, r, dano * float(R_DANO[i])))
	if p.talento("conj_puxa") > 0.0:
		p.get_tree().create_timer(float(R_TEMPOS[1]) - R_PUXA, false).timeout.connect(_puxar.bind(centro, r))


func _cair(el: String, centro: Vector3, r: float, dano: float) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	for t in _em_volta(centro, r):
		if ferir(t, dano, el, true, false) and el == "raio":
			t.stun(RAIO_TONTO + p.talento("raio_tonto"), CLASSE)
			Tiro.empurrar(t, centro, R_JOGA)


## Olho da Tormenta: antes do gelo, quem está no círculo é arrastado para o meio.
func _puxar(centro: Vector3, r: float) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	for e in _em_volta(centro, r):
		if not e.is_in_group("enemies") or e.is_colossus:
			continue
		var para: Vector3 = (centro - e.global_position) * Vector3(1, 0, 1)
		# o empurrão perde força sozinho: v² / 50 é quanto ele anda
		e.knockback = para.normalized() * sqrt(50.0 * maxf(0.0, para.length() - 0.6))


# ---------------------------------------------------------------- ferir

## Dano de um poder com o elemento dele e o efeito na hora. Devolve true se o alvo é inimigo e ficou de pé.
## `empurra` false: o golpe não joga para longe do Mago (o gelo prende no lugar, e o chão em chamas não expulsa ninguém).
func ferir(t, dano: float, el: String, efeito: bool = true, empurra: bool = true) -> bool:
	if not is_instance_valid(t):
		return false
	if not t.is_in_group("enemies"):
		t.take_hit(dano, p)
		return false
	var andava: Vector3 = t.knockback
	Estados.vem_efeito = efeito
	t.take_hit(dano, p, el)
	Estados.vem_efeito = false
	if not is_instance_valid(t) or t.health <= 0.0:
		return false
	if not empurra:
		t.knockback = andava
	if efeito:
		Estados.por(t, el, p, p.talento("gelo_tempo") if el == "gelo" else 0.0)
	return true


func _em_volta(centro: Vector3, r: float) -> Array:
	return Tiro.feriveis(p.get_tree(), centro).filter(func(t): return Util.flat_dist(t.global_position, centro) - float(t.hit_radius) <= r)


## Quanto o dano de `el` conta para o efeito do elemento (estados_elementais._somar).
func forca_elemental(el: String) -> float:
	return FORCA if eh() and el in ORDEM else 1.0


## Última Centelha: quem o Mago derruba estoura no elemento do golpe `el` e fere os vizinhos; quem cai no estouro não
## estoura de novo.
func derrubou(e, el: String) -> void:
	if p.talento("estouro") > 0.0 and not _estourando:
		_estourar_corpo.call_deferred(e.global_position, el if el in ORDEM else elemento())


func _estourar_corpo(onde: Vector3, el: String) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	HabArma.visual(p.main, ["mago_estouro", onde, ESTOURO_RAIO, Elementos.cor(el), 0.0, el], true)
	_estourando = true
	for t in _em_volta(onde, ESTOURO_RAIO):
		if t.is_in_group("enemies"):
			ferir(t, dano_base() * ESTOURO_DANO, el, false)
	_estourando = false


static func _plano(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.01 else Vector3.FORWARD


## O ponto no chão do mapa, na água ou na ponte do colosso; em cima de construção ou na Fenda, na altura dos pés do Mago.
func _no_chao(q: Vector3) -> Vector3:
	if absf(p.global_position.y - Efeitos.altura_chao(p.main, p.global_position)) < 1.2:
		q.y = Efeitos.superficie(p.main, q)
	return q


# ---------------------------------------------------------------- a cada passo, coop

## Contadores, no anfitrião (ou solo).
func contar(delta: float) -> void:
	if not _fileiras.is_empty():
		_correr_gelo(delta)


## Caiu ou trocou de classe.
func parar() -> void:
	_fileiras.clear()
	if not eh():
		proximo = 0


func ativo() -> bool:
	return eh() and proximo != 0


func foto() -> Array:
	return [proximo]


## Convidado: a Roda que o anfitrião conta. Logo depois de lançar, a daqui já virou e a foto ainda é a de antes.
func aplicar(f: Array) -> void:
	if Time.get_ticks_msec() - _previu_ms > 700:
		proximo = int(f[0]) % ORDEM.size() if f.size() > 0 else 0
