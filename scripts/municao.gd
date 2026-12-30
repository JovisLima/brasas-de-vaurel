## Munição das torres-brasa (main.municao): o que o Ivo fabrica e a tela da torre.
## - A torre nunca para de atirar: a munição comum não acaba, não se fabrica e não tem elemento (usuário, 29/12/2026:
##   "ficar abastecendo as torres é muito cansativo").
## - A de elemento é escolha: bate FORTE em quem tem fraqueza a ele e rende menos em quem resiste (elementos.gd). O Ivo
##   fabrica cada uma com um componente da terra do elemento, o jogador carrega (structure.gd: mun_tipo, municao), cada
##   tiro gasta uma e, quando acaba, a torre volta sozinha para a comum.
## - No estoque cada tipo é uma coisa só ("mun_fogo"). O que o Ivo faz vai para o Baú da Vila, que é de todos; carregar gasta
##   primeiro da mochila e o que faltar sai do baú, como as obras.
## Quem manda é o anfitrião; o convidado vê o tipo e os tiros de cada torre pela foto lenta (main.foto_lenta).
extends Node

const Util = preload("res://scripts/util.gd")
const Tema = preload("res://scripts/tema.gd")
const Elementos = preload("res://scripts/elementos.gd")

const TIPOS := ["fogo", "gelo", "agua", "raio", "terra", "sombra"]
## O que a torre atira sem munição de elemento.
const COMUM := "comum"
## O que sai de cada vez na forja e o que gasta.
const LOTES := {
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
## A comum já foi fabricada: 40 tiros por 3 madeira e 4 pedra. A que estava guardada num salvamento volta como material.
const ITEM_ANTIGO := "mun_comum"
const TROCA_ANTIGA := {"madeira": 3.0 / 40.0, "pedra": 4.0 / 40.0}

var main
## O que contar quando a temporada voltar de um salvamento do tempo em que a comum acabava ("" = nada).
var novidade := ""


static func item(tipo: String) -> String:
	return "mun_" + tipo


static func elemento(tipo: String) -> String:
	return tipo if Elementos.existe(tipo) else ""


## Quanto o tiro rende neste alvo além do que o elemento já dá em take_hit (que sozinho para em Elementos.FORTE).
static func bonus_no_alvo(tipo: String, el_do_alvo: String) -> float:
	return FORTE / Elementos.FORTE if Elementos.relacao(elemento(tipo), el_do_alvo) == 1 else 1.0


## A comum e a de fogo saem acesas do braseiro: com ele apagado pela chuva batem menos e não queimam.
static func usa_fogo(tipo: String) -> bool:
	return tipo in [COMUM, "fogo"]


## Salvamento do tempo em que a comum acabava, antes de ser lido: a que estava guardada (baú, mochilas e bolsas das
## montarias, também dos convidados) vira material no Baú da Vila, e as torres carregadas com ela ficam com a sem fim.
func converter_salvo(data: Dictionary) -> void:
	novidade = ""
	var bolsas: Array = [data.get("estoque", {}), data.get("mochila", {}), data.get("alforje", {})]
	for c in Dictionary(data.get("convidados", {})).values():
		bolsas.append_array([c.get("mochila", {}), c.get("alforje", {})])
	var n := 0
	for b in bolsas:
		n += int(b.get(ITEM_ANTIGO, 0))
		b.erase(ITEM_ANTIGO)
	var antigo := n > 0
	for c in data.get("construcoes", []):
		if String(c.get("tipo", "")) == "torre" and (not c.has("tiros") or (String(c.get("municao", COMUM)) == COMUM and int(c["tiros"]) > 0)):
			antigo = true
			c["municao"] = COMUM
			c["tiros"] = 0
	if n > 0:
		var volta := {}
		for k in TROCA_ANTIGA:
			volta[k] = ceili(n * float(TROCA_ANTIGA[k]))
			data["estoque"][k] = int(data["estoque"].get(k, 0)) + int(volta[k])
		novidade = "Agora a munição comum das torres não acaba. A que estava guardada virou material no Baú da Vila: %d de madeira e %d de pedra." % [volta["madeira"], volta["pedra"]]
	elif antigo:
		novidade = "Agora as torres nunca param de atirar: a munição comum não acaba. Para bater mais forte, o Ivo fabrica a de elemento."


func contar_novidade() -> void:
	if novidade != "":
		main.aviso_para_todos(novidade, false)
		novidade = ""


## O que o F faz numa torre, para a linha de baixo da tela.
func texto_prompt(s) -> String:
	var t := "F: munição da torre  ·  " + ("%s  ·  sem fim" % NOMES[COMUM] if s.mun_tipo == COMUM else "%d de %d  ·  %s" % [s.municao, s.mun_max(), NOMES[s.mun_tipo]])
	if main.torre_ferida(s):
		t += "\nPrecisa de conserto  (%d%%)" % int(100.0 * s.health / s.max_health)
	return t


# ---------------------------------------------------------------- forja do Ivo

func _ficha(tipo: String, dano: float, s = null) -> Dictionary:
	var el := elemento(tipo)
	var texto: Array = []
	if tipo == COMUM:
		texto.append(["Tiro", "Bate igual em qualquer alvo e deixa queimando por um instante."])
		texto.append(["Estoque", "Não acaba e não precisa ser fabricada."])
	elif tipo == "fogo":
		texto.append(["Tiro", "Queima pelo dobro do tempo."])
	else:
		texto.append(["Tiro", "Não depende do braseiro: na chuva continua com o dano inteiro."])
	if el != "":
		texto.append(["Componente", COMPONENTE[tipo]])
	var f := {"titulo": NOMES[tipo], "tipo": "Munição das torres" + ("  ·  %s" % Elementos.nome(el) if el != "" else ""), "elemento": el, "forte": FORTE, "texto": texto,
		"stats": [["Dano por tiro", roundf(dano), null, false, ""]]}
	if s != null and el != "":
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
			"grupo": "Munição das torres", "grupo_nota": "a comum não acaba; a de elemento bate mais forte na fraqueza", "ficha": _ficha(tipo, main.StructureScript.dano_do_nivel(1, main.dificuldade))})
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
	var usa_comum: bool = s.mun_tipo == COMUM
	var volta := _quadro(COMUM, "Usar: %s" % NOMES[COMUM], not usa_comum, carregar.bind(s, COMUM))
	volta.merge({"grupo": "Munição", "estado": "sem fim", "verbo": "Voltar à comum", "ficha": _ficha(COMUM, s.dano_do_tiro(), s)})
	if usa_comum:
		volta["selo"] = "uso"
		volta["ficha"]["nota"] = "É a que está na torre. Ela nunca para de atirar."
	else:
		volta["ficha"]["nota"] = "Os %d tiros que estão na torre voltam para o Baú da Vila." % s.municao
	opcoes.append(volta)
	for tipo in TIPOS:
		var tem: int = Game.total(item(tipo))
		var na_torre: bool = s.mun_tipo == tipo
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
		c["foco"] = true  # atirar ela atira sempre: quem apanhou quer é o conserto
		opcoes.append(c)
	opcoes.append(main._opt("Fechar", true, Callable()))
	var texto := "%s (nível %d de %d)  ·  " % [Game.TORRES[s.nivel() - 1]["nome"], s.nivel(), Game.TORRES.size()]
	texto += "%s  ·  sem fim" % NOMES[COMUM] if usa_comum else "%d de %d tiros  ·  %s" % [s.municao, s.mun_max(), NOMES[s.mun_tipo]]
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


## Põe na torre o quanto couber, ou a deixa com a comum. Trocar de tipo devolve ao Baú da Vila os tiros que estavam nela.
func carregar(s, tipo: String) -> void:
	if not is_instance_valid(s) or s.health <= 0.0:
		main.hud.toast("A torre caiu.")
		return
	var troca: bool = s.mun_tipo != tipo and s.municao > 0
	if tipo == COMUM:
		if troca:
			Game.add(item(s.mun_tipo), s.municao)
			s.definir_municao(COMUM, 0)
			Fx.play("construir")
			main.hud.toast("A torre voltou para a munição comum.")
		return
	var n := mini(Game.total(item(tipo)), s.mun_max() - (0 if troca else s.municao))
	if n <= 0 or not Game.pay_cost({item(tipo): n}):
		main.hud.toast("A torre está cheia." if s.municao >= s.mun_max() and not troca else "Falta munição. O Ivo fabrica na forja.")
		return
	if troca:
		Game.add(item(s.mun_tipo), s.municao)
	s.definir_municao(tipo, n if troca else s.municao + n)
	Fx.play("construir")
	main.hud.toast("Torre carregada: %d de %d tiros  ·  %s." % [s.municao, s.mun_max(), NOMES[tipo]])
