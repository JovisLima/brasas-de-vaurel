## Bardo, a classe da harpa. Cada habilidade dele soa um acorde, e três acordes na ordem certa dão uma Harmonia ao grupo.
## Aqui ficam o estado e as regras; o player.gd guarda um destes em `bardo` e chama nos momentos certos:
##   C  botão do meio (ação "acorde"): nota atirada no inimigo da mira
##   D  segunda habilidade (R): toque que cura quem está perto; sai junto do Refrão quando ele está pronto
##   E  habilidade (E): onda de notas à frente; sai junto da Canção quando ela está pronta
##   C C E = Harmonia de Ataque, C C D = Harmonia de Cura, C D E = Harmonia de Defesa
## Quem decide dano, cura e bônus é o anfitrião (ou o jogo solo). O convidado toca o movimento, conta os próprios acordes
## para a tela e avisa ("acorde"); os bônus voltam para ele na fotografia (foto/aplicar) e os visuais, por HabArma.
## A harpa no corpo e os movimentos são da camada_harpa.gd.
extends RefCounted

const Util = preload("res://scripts/util.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const HabArma = preload("res://scripts/hab_arma.gd")
const MiraDisparo = preload("res://scripts/mira_disparo.gd")

const CLASSE := "bardo"
## Acorde de cada ação e, em segundos, quanto ele demora para soar de novo.
const ACAO := {"acorde": "c", "skill2": "d", "skill": "e"}
const RECARGA := {"c": 0.9, "d": 5.0, "e": 5.0}
## A habilidade grande que leva o acorde junto quando está pronta.
const GRANDE := {"skill": "cancao", "skill2": "refrao"}
const HARMONIAS := {"ataque": "cce", "cura": "ccd", "defesa": "cde"}
const NOMES := {"ataque": "Harmonia de Ataque", "cura": "Harmonia de Cura", "defesa": "Harmonia de Defesa"}
## Cor de cada acorde, na tela e no mundo.
const CORES := {"c": Color(1.0, 0.76, 0.3), "d": Color(0.45, 0.9, 0.55), "e": Color(0.74, 0.55, 1.0)}
const CORES_HARMONIA := {"ataque": Color(1.0, 0.62, 0.35), "cura": Color(0.6, 1.0, 0.62), "defesa": Color(0.72, 0.84, 1.0)}
const FECHA := 0.16
## Segundos sem tocar até a sequência se perder.
const LEMBRA := 8.0
## Bônus das Harmonias: segundos, dano a mais, dano a menos e vida (fração da máxima) na hora.
const DURA := 12.0
const ATAQUE := 0.15
const DEFESA := 0.15
const CURA := 0.12
## C: alcance, meio-ângulo (cosseno) da mira, dano (vezes o da arma) e segundos de voo.
const NOTA_ALCANCE := 11.0
const NOTA_COS := 0.8
const NOTA_DANO := 0.6
const NOTA_VOO := 0.2
## D: alcance e vida (fração da máxima).
const TOQUE_RAIO := 7.0
const TOQUE_CURA := 0.04
## E: alcance, meio-ângulo (cosseno), dano (vezes o da arma) e lentidão.
const ONDA_ALCANCE := 6.5
const ONDA_COS := 0.5
const ONDA_DANO := 0.8
const ONDA_LENTO := 1.5

var p  # player.gd
## Acordes soados que ainda contam ("", "c", "cc", "cd"...).
var tocados := ""
var _some := 0.0
var cd := {"c": 0.0, "d": 0.0, "e": 0.0}
## Harmonias em cima deste jogador (de qualquer classe).
var ataque_left := 0.0
var defesa_left := 0.0
## Última Harmonia fechada e quantas já foram, para a tela piscar.
var fechou := ""
var fechou_n := 0


func _init(quem) -> void:
	p = quem


func eh() -> bool:
	return p.oficio == CLASSE


## Como os acordes funcionam, com as teclas de agora (ficha da classe e menu de controles).
static func explica() -> String:
	var r: String = TranslationServer.translate("%s toca o acorde C e atira uma nota no inimigo; %s toca o D e %s toca o E. Três na ordem certa dão uma Harmonia ao grupo: C C E ataque, C C D cura, C D E defesa.") % [
		TranslationServer.translate(Game.tecla("acorde")), TranslationServer.translate(Game.tecla("skill2")), TranslationServer.translate(Game.tecla("skill"))]
	for seq in HARMONIAS.values():
		var letras := " ".join(String(seq).to_upper().split(""))
		r = r.replace(letras, letras.replace(" ", "\u00a0"))  # a linha não quebra no meio da sequência
	return r


# ---------------------------------------------------------------- tocar

## O movimento que `acao` faz agora: a habilidade grande, se `grande_pronta`, ou só o acorde ("" = nada pronto).
func golpe(acao: String, grande_pronta: bool) -> String:
	if GRANDE.has(acao) and grande_pronta:
		return GRANDE[acao]
	var letra: String = ACAO[acao]
	return "acorde_" + letra if cd[letra] <= 0.0 else ""


## Segundos até o acorde de `acao` poder soar de novo.
func falta(acao: String) -> float:
	return float(cd[ACAO[acao]])


## O acorde soa: o efeito dele e mais um na sequência.
func tocar(letra: String) -> void:
	if not cd.has(letra):
		return
	if Rede.cliente():
		cd[letra] = RECARGA[letra]
		Rede.acao.rpc_id(1, "acorde", [letra, p.facing])
		somar(letra)
		return
	# meio segundo de folga: o relógio do convidado anda um pouco na frente. Se o anfitrião engasgou mais do que isso, o
	# acorde sai sem efeito mas conta, para a sequência ser a mesma nos dois
	if cd[letra] > 0.5:
		somar(letra)
		return
	cd[letra] = RECARGA[letra]
	match letra:
		"c":
			_nota()
		"d":
			_toque()
		"e":
			_onda()
	somar(letra)


func _dano(vezes: float) -> float:
	return ArmasDeClasse.dano(p.weapon_id) * p.damage_mult() * vezes


## C: a nota voa até o inimigo mais na mira; sem ninguém, some no ar.
func _nota() -> void:
	var alvos := MiraDisparo.no_leque(_inimigos(), p.global_position, p.facing, NOTA_ALCANCE, NOTA_COS, 1)
	var de: Vector3 = p.global_position + Vector3(0, 1.2, 0)
	var alvo = null if alvos.is_empty() else alvos[0]
	var ate: Vector3 = de + p.facing * NOTA_ALCANCE * 0.8 if alvo == null else alvo.global_position + Vector3(0, 1.0, 0)
	HabArma.visual(p.main, ["acorde_c", p.global_position, 1.0, Color.WHITE, NOTA_VOO, p.facing, ate, alvo != null], true)
	if alvo != null:
		p.get_tree().create_timer(NOTA_VOO, false).timeout.connect(_nota_chega.bind(alvo, _dano(NOTA_DANO)))


func _nota_chega(alvo, dano: float) -> void:
	if is_instance_valid(alvo) and is_instance_valid(p) and alvo.health > 0.0:
		alvo.take_hit(dano, p)


## D: quem está perto recupera um pouco de vida.
func _toque() -> void:
	HabArma.visual(p.main, ["acorde_d", p.global_position, TOQUE_RAIO, Color.WHITE, 0.0, p.facing], true)
	for q in HabArma.aliados(p, TOQUE_RAIO):
		q.curar(TOQUE_CURA)


## E: as notas varrem a frente e atrasam quem elas pegam.
func _onda() -> void:
	HabArma.visual(p.main, ["acorde_e", p.global_position, ONDA_ALCANCE, Color.WHITE, 0.0, p.facing], true)
	var dano := _dano(ONDA_DANO)
	for e in _inimigos():
		var para: Vector3 = (e.global_position - p.global_position) * Vector3(1, 0, 1)
		var d := para.length()
		if d - float(e.hit_radius) > ONDA_ALCANCE or (d > 1.0 and p.facing.dot(para / d) < ONDA_COS):
			continue
		e.take_hit(dano, p)
		if is_instance_valid(e) and e.health > 0.0:
			e.lentidao(ONDA_LENTO)


## Os vivos que estão no mesmo andar que ele: a Fenda e as Arenas ficam embaixo do mapa.
func _inimigos() -> Array:
	return Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")).filter(func(e): return e.health > 0.0)


# ---------------------------------------------------------------- Harmonias

## Mais um acorde na sequência. Valem os últimos que ainda podem virar uma Harmonia; a que fecha limpa tudo.
func somar(letra: String) -> void:
	tocados = (tocados + letra).right(3)
	_some = LEMBRA
	for nome in HARMONIAS:
		if tocados == HARMONIAS[nome]:
			tocados = ""
			fechou = nome
			fechou_n += 1
			if not Rede.cliente():
				_harmonia(nome)
			return
	while tocados != "" and seguintes().is_empty():
		tocados = tocados.substr(1)


## O que falta para cada Harmonia que começa pelos acordes já soados: {nome: "restante"}.
func seguintes() -> Dictionary:
	var r := {}
	for nome in HARMONIAS:
		if String(HARMONIAS[nome]).begins_with(tocados):
			r[nome] = String(HARMONIAS[nome]).substr(tocados.length())
	return r


func _harmonia(nome: String) -> void:
	var raio: float = p.raio_cancao()
	p.get_tree().create_timer(FECHA, false).timeout.connect(_harmonia_soa.bind(nome, raio))
	for q in HabArma.aliados(p, raio):
		match nome:
			"ataque":
				q.bardo.ataque_left = DURA
			"defesa":
				q.bardo.defesa_left = DURA
			"cura":
				q.curar(CURA)


## O efeito e o som vêm um instante depois do último acorde, para os dois se ouvirem.
func _harmonia_soa(nome: String, raio: float) -> void:
	if not is_instance_valid(p) or not p.is_inside_tree():
		return
	HabArma.visual(p.main, ["harmonia_" + nome, p.global_position, raio, Color.WHITE, DURA], true)
	Fx.float_text(p.global_position + Vector3(0, 2.6, 0), NOMES[nome] + "!", CORES_HARMONIA[nome])


## Quanto o dano deste jogador sobe e quanto do dano que ele leva passa.
func forca() -> float:
	return 1.0 + ATAQUE if ataque_left > 0.0 else 1.0


func passa() -> float:
	return 1.0 - DEFESA if defesa_left > 0.0 else 1.0


# ---------------------------------------------------------------- a cada passo

## Recarga e memória dos acordes: no computador de quem toca e no anfitrião.
## `recarga`: quanto do passo conta para os acordes voltarem (menos no círculo do Abafador).
func passo(delta: float, recarga: float) -> void:
	for letra in cd:
		cd[letra] = maxf(0.0, cd[letra] - recarga)
	if tocados != "":
		_some -= delta
		if _some <= 0.0:
			tocados = ""


## Bônus, no anfitrião (ou solo).
func contar(delta: float) -> void:
	ataque_left = maxf(0.0, ataque_left - delta)
	defesa_left = maxf(0.0, defesa_left - delta)


## Caiu, renasceu ou trocou de classe: nada continua.
func parar() -> void:
	tocados = ""
	ataque_left = 0.0
	defesa_left = 0.0
	if not is_instance_valid(p.visual):
		return
	for nome in HARMONIAS:
		var aura = p.visual.get_node_or_null("Aura_harmonia_" + nome)  # vfx_habilidades.aura
		if aura != null:
			aura.apagar()


## O que o HUD mostra (hud.gd, Harmonias). "soa": a tecla de cada acorde toca agora, sozinho ou com a habilidade grande.
func para_a_tela() -> Dictionary:
	return {"tocados": tocados, "soa": {"c": cd["c"] <= 0.0, "d": golpe("skill2", p.tem_q2() and p.skill2_cd <= 0.0) != "",
		"e": golpe("skill", p.skill_ready()) != ""}, "fechou": fechou, "fechou_n": fechou_n}


# ---------------------------------------------------------------- coop

func ativo() -> bool:
	return maxf(ataque_left, defesa_left) > 0.0


func foto() -> Array:
	return [ataque_left, defesa_left]


func aplicar(f: Array) -> void:
	var tem := f.size() >= 2
	ataque_left = float(f[0]) if tem else 0.0
	defesa_left = float(f[1]) if tem else 0.0
