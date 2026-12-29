## Munição das torres-brasa (main.municao): o que o Ivo fabrica, a tela da torre e os avisos de torre vazia.
## - Cada torre guarda um tipo de munição por vez (structure.gd: mun_tipo, municao) e gasta uma por tiro. Vazia, não atira.
## - A comum não tem elemento. A de elemento bate FORTE em quem tem fraqueza a ele e rende menos em quem resiste
##   (elementos.gd); cada uma pede um componente da terra do elemento.
## - No estoque cada tipo é uma coisa só ("mun_fogo"). O que o Ivo faz vai para o Baú da Vila, que é de todos; carregar gasta
##   primeiro da mochila e o que faltar sai do baú, como as obras.
## - Torre nova já vem com INICIAL tiros; a Torre de Bolso e a de um salvamento de antes da munição vêm cheias.
## Quem manda é o anfitrião; o convidado vê o tipo e os tiros de cada torre pela foto lenta (main.foto_lenta).
extends Node

const Util = preload("res://scripts/util.gd")
const Tema = preload("res://scripts/tema.gd")
const Elementos = preload("res://scripts/elementos.gd")

const TIPOS := ["comum", "fogo", "gelo", "agua", "raio", "terra", "sombra"]
## O que sai de cada vez na forja e o que gasta.
const LOTES := {
	"comum": {"qtd": 40, "custo": {"madeira": 3, "pedra": 4}},
	"fogo": {"qtd": 20, "custo": {"enxofre": 2, "pedra": 2, "brasa": 1}},
	"gelo": {"qtd": 20, "custo": {"gelo": 2, "pedra": 2, "brasa": 1}},
	"agua": {"qtd": 20, "custo": {"seiva_lodo": 2, "pedra": 2, "brasa": 1}},
	"raio": {"qtd": 20, "custo": {"ambar": 2, "pedra": 2, "brasa": 1}},
	"terra": {"qtd": 20, "custo": {"ferro": 2, "pedra": 2, "brasa": 1}},
	"sombra": {"qtd": 20, "custo": {"obsidiana": 2, "pedra": 2, "brasa": 1}},
}
const NOMES := {"comum": "Munição comum", "fogo": "Munição de fogo", "gelo": "Munição de gelo", "agua": "Munição de água",
	"raio": "Munição de raio", "terra": "Munição de terra", "sombra": "Munição de sombra"}
## De onde vem o componente de cada uma.
const COMPONENTE := {
	"comum": "Madeira e pedra, de qualquer lugar.",
	"fogo": "O enxofre sai do Campo de Cinzas e cai na chuva de cinzas.",
	"gelo": "O gelo brota nas nevascas e às vezes cai dos Enfumados da Geleira.",
	"agua": "A seiva de lodo sai do Charco do Lodo.",
	"raio": "O âmbar sai das árvores do Bosque.",
	"terra": "O minério de ferro sai das pedras da Pedreira.",
	"sombra": "A obsidiana sai das pedras do Campo de Cinzas.",
}
## Dano da munição de elemento em quem tem fraqueza a ele. É mais que o das armas (Elementos.FORTE), porque ela se gasta.
const FORTE := 1.75
## Quanto a de fogo deixa o alvo queimando, em vezes o da torre (a comum queima o de sempre; as outras não queimam).
const QUEIMA_FOGO := 2.0
const INICIAL := 30
## Quantos segundos antes de anoitecer sai o aviso das torres vazias.
const ANTES_DA_NOITE := 45.0
## Abaixo desta fração a torre pede munição (ícone em cima dela e aviso da tarde).
const POUCA := 0.2
const ESPERA_AVISO := 8000  # ms entre dois avisos de torre que ficou sem munição no meio da luta

var main
## Salvamento de antes da munição: conta a novidade quando a temporada voltar.
var avisar_novidade := false
var _dia_avisado := -1
var _aviso_ms := -ESPERA_AVISO


static func item(tipo: String) -> String:
	return "mun_" + tipo


static func elemento(tipo: String) -> String:
	return tipo if Elementos.existe(tipo) else ""


## Quanto o tiro rende neste alvo além do que o elemento já dá em take_hit (que sozinho para em Elementos.FORTE).
static func bonus_no_alvo(tipo: String, el_do_alvo: String) -> float:
	return FORTE / Elementos.FORTE if Elementos.relacao(elemento(tipo), el_do_alvo) == 1 else 1.0


## A comum e a de fogo saem acesas do braseiro: com ele apagado pela chuva batem menos e não queimam.
static func usa_fogo(tipo: String) -> bool:
	return tipo in ["comum", "fogo"]


## As torres de pé no mapa (sem as de bolso postas na Fenda e nas Arenas).
func torres() -> Array:
	return get_tree().get_nodes_in_group("structures").filter(func(s) -> bool: return s.kind == "torre" and s.health > 0.0 and not main.masmorra.dentro(s.global_position))


func vazias() -> int:
	return torres().filter(func(s) -> bool: return s.municao <= 0).size()


func pede(s) -> bool:
	return s.municao <= s.mun_max() * POUCA


## O jogador desta tela tem alguma munição para pôr em `s`?
func ha_para(_s) -> bool:
	return TIPOS.any(func(t) -> bool: return Game.total(item(t)) > 0)


func _process(_delta: float) -> void:
	if main == null or Rede.cliente() or main.state != "playing" or main.preparo or main.is_night:
		return
	if _dia_avisado != main.day and main.phase_left < ANTES_DA_NOITE:
		_dia_avisado = main.day
		var sem := vazias()
		var pouca := torres().filter(func(s) -> bool: return s.municao > 0 and pede(s)).size()
		if sem > 0:
			main.aviso_para_todos(("A noite vem aí e uma torre está sem munição. " if sem == 1 else "A noite vem aí e %d torres estão sem munição. " % sem) + "O Ivo fabrica na forja.", false)
		elif pouca > 0:
			main.aviso_para_todos(("A noite vem aí e uma torre está com pouca munição. " if pouca == 1 else "A noite vem aí e %d torres estão com pouca munição. " % pouca) + "O Ivo fabrica na forja.", false)


func contar_novidade() -> void:
	if avisar_novidade:
		avisar_novidade = false
		main.aviso_para_todos("Agora as torres gastam munição. As suas voltaram cheias; o Ivo fabrica mais na forja.", false)


## Uma torre deu o último tiro (structure._shoot).
func acabou(s) -> void:
	Fx.float_text(s.global_position + Vector3(0, float(s.topo) + 1.0, 0), "Sem munição!", Color(1.0, 0.5, 0.35))
	var agora := Time.get_ticks_msec()
	if agora - _aviso_ms < ESPERA_AVISO:
		return
	_aviso_ms = agora
	main.aviso_para_todos("Uma torre ficou sem munição e parou de atirar. {interact} perto dela para carregar.", false)


## O que o F faz numa torre, para a linha de baixo da tela.
func texto_prompt(s) -> String:
	var t := "F: carregar a torre  ·  sem munição, ela não atira" if s.municao <= 0 else "F: munição da torre  ·  %d de %d  ·  %s" % [s.municao, s.mun_max(), NOMES[s.mun_tipo]]
	if main.torre_ferida(s):
		t += "\nPrecisa de conserto  (%d%%)" % int(100.0 * s.health / s.max_health)
	return t


## Objetivo do dia quando há torre vazia ([] = nenhuma).
func objetivo() -> Array:
	var sem := vazias()
	if sem <= 0:
		return []
	return ["Abasteça as torres", ("Uma torre está sem munição e não atira. " if sem == 1 else "%d torres estão sem munição e não atiram. " % sem) + "O Ivo fabrica na forja. Depois chegue perto da torre e aperte {interact}."]


# ---------------------------------------------------------------- forja do Ivo

func _ficha(tipo: String, dano: float, s = null) -> Dictionary:
	var el := elemento(tipo)
	var texto: Array = []
	if tipo == "comum":
		texto.append(["Tiro", "Bate igual em qualquer alvo e deixa queimando por um instante."])
	elif tipo == "fogo":
		texto.append(["Tiro", "Queima pelo dobro do tempo."])
	else:
		texto.append(["Tiro", "Não depende do braseiro: na chuva continua com o dano inteiro."])
	texto.append(["Componente", COMPONENTE[tipo]])
	var f := {"titulo": NOMES[tipo], "tipo": "Munição das torres" + ("  ·  %s" % Elementos.nome(el) if el != "" else ""), "elemento": el, "forte": FORTE, "texto": texto,
		"stats": [["Dano por tiro", roundf(dano), null, false, ""]]}
	if s != null:
		f["stats"].append(["Cabem na torre", s.mun_max(), null, false, ""])
	if el != "" and el in _fraquezas_da_noite():
		f["nota"] = "É a fraqueza do colosso desta noite."
	return f


## Os elementos que batem forte no colosso que está no mapa ou que sobe esta noite.
func _fraquezas_da_noite() -> Array:
	if is_instance_valid(main.colossus):
		return Elementos.fraquezas(String(main.colossus.elemento))
	var kind: String = main.chefe_da_noite(main.day)
	if kind == "":
		return []
	var v := Elementos.variante(kind, main.get("tempo"))
	return Elementos.fraquezas(v if v != "" else Elementos.do_inimigo(kind))


func _quadro(tipo: String, label: String, pode: bool, acao: Callable) -> Dictionary:
	var el := elemento(tipo)
	var o: Dictionary = main._opt(label, pode, acao, Color.WHITE if el == "" else Elementos.cor(el), item(tipo))
	o.merge({"nome": NOMES[tipo], "forma": "quadro", "imagem": item(tipo), "elemento": el})
	return o


## Os quadros da munição na loja do Ivo.
func opcoes_da_forja(who) -> Array:
	var l: Array = []
	for tipo in TIPOS:
		var lote: Dictionary = LOTES[tipo]
		var pode: bool = Game.can_pay(lote["custo"])
		var o := _quadro(tipo, "%s  ·  %d tiros  ·  %s" % [NOMES[tipo], int(lote["qtd"]), Game.cost_str(lote["custo"])], pode, fabricar.bind(who, tipo))
		o.merge({"custo": lote["custo"], "recebe": {item(tipo): int(lote["qtd"])}, "verbo": "Fabricar %d" % int(lote["qtd"]), "estado": "tem %d" % Game.total(item(tipo)),
			"grupo": "Munição das torres", "grupo_nota": "sem munição, a torre não atira", "ficha": _ficha(tipo, main.StructureScript.dano_do_nivel(1, main.dificuldade))})
		l.append(o)
	return l


func fabricar(who, tipo: String) -> void:
	var lote: Dictionary = LOTES[tipo]
	if not Game.pay_cost(lote["custo"]):
		main.hud.toast("Falta material.")
		return
	Game.add(item(tipo), int(lote["qtd"]))
	Fx.play("forja")
	main.hud.toast("O Ivo pôs %d tiros no Baú da Vila: %s." % [int(lote["qtd"]), NOMES[tipo]])
	main._open_forge(who, "arma")


# ---------------------------------------------------------------- tela da torre

## F perto de uma torre: escolher a munição e, se ela apanhou, consertar.
func abrir(s) -> void:
	var opcoes: Array = []
	var cheia: bool = s.municao >= s.mun_max()
	var foco := _sugestao(s)
	for tipo in TIPOS:
		var tem: int = Game.total(item(tipo))
		var na_torre: bool = s.mun_tipo == tipo and s.municao > 0
		var entra := mini(tem, s.mun_max() - (s.municao if na_torre else 0))
		var o := _quadro(tipo, "Carregar: %s  ·  %d tiros" % [NOMES[tipo], entra], entra > 0, carregar.bind(s, tipo))
		o.merge({"grupo": "Munição", "estado": "tem %d" % tem, "verbo": "Completar com %d" % entra if na_torre else "Carregar %d" % entra})
		var f := _ficha(tipo, s.dano_do_tiro(), s)
		if na_torre:
			o["selo"] = "uso"
			o["estado"] = "na torre: %d" % s.municao
		if entra > 0:
			o["custo"] = {item(tipo): entra}
			if s.municao > 0 and not na_torre:
				f["nota"] = "%sOs %d tiros que estão na torre voltam para o Baú da Vila." % [String(f.get("nota", "")) + ("\n" if f.has("nota") else ""), s.municao]
		elif tem <= 0 and not (na_torre and cheia):
			f["aviso"] = "Você não tem esta munição. O Ivo fabrica na forja: %s." % Game.cost_str(LOTES[tipo]["custo"])
		else:
			f["aviso"] = "A torre está cheia."
		if tipo == foco:
			o["foco"] = true
		o["ficha"] = f
		opcoes.append(o)
	if main.torre_ferida(s):
		var custo: Dictionary = main.custo_conserto_torre(s)
		var c: Dictionary = main._cartao("Consertar a torre  ·  %s" % Game.cost_str(custo), Game.can_pay(custo), main._consertar_torre.bind(s), "torre_%d" % s.nivel(), {
			"nome": "Consertar a torre", "verbo": "Consertar", "grupo": "Obras", "estado": "vida em %d%%" % int(100.0 * s.health / s.max_health), "custo": custo,
			"ficha": {"titulo": "Consertar a torre", "tipo": "Conserto", "stats": [["Vida", roundf(s.max_health), roundf(s.health), false, "", s.max_health]], "nota": "A vida da torre volta inteira."}})
		if foco == "" or s.municao * 2 > s.mun_max():
			c["foco"] = true  # com tiro de sobra, quem apanhou quer é o conserto
		opcoes.append(c)
	opcoes.append(main._opt("Fechar", true, Callable()))
	var texto := "%s (nível %d de %d)  ·  " % [Game.TORRES[s.nivel() - 1]["nome"], s.nivel(), Game.TORRES.size()]
	texto += "sem munição: ela não atira." if s.municao <= 0 else "%d de %d tiros  ·  %s" % [s.municao, s.mun_max(), NOMES[s.mun_tipo]]
	texto += "  ·  alcance de %d m" % roundi(s.alcance_do_tiro())
	var prev: String = main.previsao_do_colosso()
	if prev != "":
		texto += "\n" + prev
	main.menu.open("Torre-brasa", texto, opcoes)


## A munição em que o cursor começa: a fraqueza do colosso da noite, a que já está na torre ou a primeira que houver ("" = nenhuma).
func _sugestao(s) -> String:
	var tem := TIPOS.filter(func(t) -> bool: return Game.total(item(t)) > 0)
	if tem.is_empty():
		return ""
	for t in _fraquezas_da_noite():
		if t in tem:
			return t
	return s.mun_tipo if s.mun_tipo in tem else tem[0]


## Põe na torre o quanto couber. Trocar de tipo devolve ao Baú da Vila os tiros que estavam nela.
func carregar(s, tipo: String) -> void:
	if not is_instance_valid(s) or s.health <= 0.0:
		main.hud.toast("A torre caiu.")
		return
	var troca: bool = s.mun_tipo != tipo and s.municao > 0
	var n := mini(Game.total(item(tipo)), s.mun_max() - (0 if troca else s.municao))
	if n <= 0 or not Game.pay_cost({item(tipo): n}):
		main.hud.toast("A torre está cheia." if s.municao >= s.mun_max() and not troca else "Falta munição. O Ivo fabrica na forja.")
		return
	if troca:
		Game.add(item(s.mun_tipo), s.municao)
	s.definir_municao(tipo, n if troca else s.municao + n)
	Fx.play("construir")
	main.hud.toast("Torre carregada: %d de %d tiros  ·  %s." % [s.municao, s.mun_max(), NOMES[tipo]])
