## Tudo o que já dá para subir de nível ou habilitar agora, com o material que há na mochila e no Baú da Vila: a janela
## embaixo do objetivo (janela_icones.gd). Só lê o estado do jogo, em cada computador; nada aqui muda regra.
## As construções vêm da lista das setas (avisos_obras.gd). Melhoria nova no jogo: acrescentar uma linha em `lista()`.
extends RefCounted

const Tema = preload("res://scripts/tema.gd")
const Progressao = preload("res://scripts/progressao.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")

const VERDE := Color(0.5, 0.8, 0.36)
const AZUL := Color(0.45, 0.72, 0.95)
const OURO := Color(1.0, 0.75, 0.35)
## Quantas armas ou armaduras aparecem pelo nome nos detalhes.
const NOMES := 3


static func lista(main, p) -> Array:
	var l: Array = []
	if p == null or main.state != "playing" or main.preparo:
		return l
	var livres: int = Progressao.pontos_do_nivel(p.nivel) - Progressao.gastos(p.arvore)
	if livres > 0:
		_por(l, "arvore", "Árvore de habilidades", "Você tem %d ponto%s para gastar em habilidades." % [livres, "" if livres == 1 else "s"],
			"icones/arvore/galho_" + String(p.oficio), "{arvore}: abrir a árvore", "+%d" % livres, OURO)
	_obras(l, main)
	_vigias(l, main)
	_ivo_e_nena(l, main, p)
	_abrir(l, main, p)
	return l


## `onde`: os nós (ou pontos) do mapa que a câmera mostra quando se clica no ícone (espiada.gd).
static func _por(l: Array, id: String, nome: String, desc: String, icone: String, quando: String, canto := "", cor := VERDE, onde: Array = []) -> void:
	l.append({"id": id, "nome": nome, "desc": desc, "icone": icone, "quando": quando, "canto": canto, "cor": cor, "onde": onde})


# ---------------------------------------------------------------- subir de nível

static func _obras(l: Array, main) -> void:
	var grupos := {"torre": [], "portao": []}
	var feitas := {}
	for a in main.avisos_obras.lista:
		var no = a["no"]
		if not a["melhoria"] or not is_instance_valid(no):
			continue
		# a lista de avisos é de há pouco: a obra que acabou de chegar ao último nível não tem próximo
		# (o portão também é do grupo da muralha, mas sobe sozinho)
		var tem_prox: bool = no.is_in_group("portoes") or not no.is_in_group("lotes") and not no.is_in_group("muralha")
		if tem_prox and main.info_melhoria(no).get("prox", {}).is_empty():
			continue
		if no.is_in_group("portoes"):
			grupos["portao"].append(no)
		elif no.is_in_group("muralha"):
			var m: Dictionary = Game.MURALHA[mini(main.muralha_nivel, Game.MURALHA.size() - 1)]
			_por(l, "muralha", "Muralha da vila", _vira(m, main.custo_vila(m["custo"])), "icones/arvore/vila_v7", "{interact} num trecho do muro", "", VERDE, [no])
		elif no.is_in_group("lotes"):
			_lote(l, main, no)
		elif no.is_in_group("structures") and no.kind == "torre":
			grupos["torre"].append(no)
		elif no.is_in_group("structures"):
			# a Serraria e a Pedreira sobem juntas: um ícone só
			var pr: Dictionary = main.info_melhoria(no)["prox"]
			# a lista das setas atrasa um pouco: a obra que acabou de chegar ao último nível ainda está nela
			if not pr.is_empty() and not feitas.has("produtoras"):
				feitas["produtoras"] = true
				_por(l, "produtoras", "Serraria e Pedreira", _vira(pr, pr["custo"]), "mapa/serraria", "{melhorar} perto de uma delas", "", VERDE, main.avisos_obras.lista.filter(func(o): return o["melhoria"] and is_instance_valid(o["no"]) and o["no"].is_in_group("structures") and o["no"].kind != "torre").map(func(o): return o["no"]))
		else:
			var prox: Dictionary = main.info_melhoria(no)["prox"]
			if prox.is_empty():
				continue
			if no == main.bell:
				_por(l, "sino", "Sino-Brasa: nível %d" % (main.bell.level + 1), _vira(prox, prox["custo"]), "mapa/sino", "{melhorar} perto do Sino-Brasa", "", VERDE, [no])
			elif no == main.nena:
				_por(l, "curtume", "Curtume da Nena", _vira(prox, prox["custo"]), "mapa/curtume", "{melhorar} perto da Nena", "", VERDE, [no])
			else:
				_por(l, "forja", "Oficina do Ivo", _vira(prox, prox["custo"]), "mapa/forja", "{melhorar} perto do Ivo", "", VERDE, [no])
	_grupo(l, main, "torre", "Torres-brasa", grupos["torre"], "mapa/torre", "{melhorar} perto de cada torre")
	_grupo(l, main, "portao", "Portões da vila", grupos["portao"], "mapa/portao", "{melhorar} perto de cada portão")


static func _vigias(l: Array, main) -> void:
	var podem: Array = main.get_tree().get_nodes_in_group("vigias").filter(func(v): return v.visible and not v.dead and main.avisos_obras.da_para_melhorar(v))
	_grupo(l, main, "vigias", "Treino dos vigias", podem, "vitrine/vigia_2", "{melhorar} perto de cada vigia")


## Várias iguais num ícone só. Nos detalhes, uma linha por nível: "2 × Torre de pedra: 16 pedra, 8 madeira, 4 brasa".
static func _grupo(l: Array, main, id: String, nome: String, nos: Array, icone: String, quando: String) -> void:
	nos = nos.filter(func(n) -> bool: return not (main.info_melhoria(n)["prox"] as Dictionary).is_empty())
	if nos.is_empty():
		return
	var conta := {}
	for n in nos:
		var prox: Dictionary = main.info_melhoria(n)["prox"]
		var chave := String(prox["nome"])
		if not conta.has(chave):
			conta[chave] = [0, prox["custo"], "\nAlcance de %d m (antes %d m)" % [roundi(main.StructureScript.alcance_do_nivel(n.nivel() + 1)), roundi(n.alcance_do_tiro())] if id == "torre" else ""]
		conta[chave][0] += 1
	var linhas: PackedStringArray = []
	for k in conta:
		linhas.append("%d × %s: %s" % [conta[k][0], k, Game.cost_str(conta[k][1])] + String(conta[k][2]))
	if nos.size() > 1:
		linhas.append("O custo é de cada um.")
	_por(l, id, nome, "\n".join(linhas), icone, quando, "×%d" % nos.size() if nos.size() > 1 else "", VERDE, nos)


## "Forja de pedra. Libera as armas raras." e o custo, na linha de baixo.
static func _vira(prox: Dictionary, custo: Dictionary) -> String:
	var linhas: PackedStringArray = []
	if prox.has("nome"):
		linhas.append("Vira: %s" % prox["nome"])
	if String(prox.get("desc", "")) != "":
		linhas.append(String(prox["desc"]))
	linhas.append("Custa %s" % Game.cost_str(custo))
	return "\n".join(linhas)


# ---------------------------------------------------------------- habilitar

static func _lote(l: Array, main, no) -> void:
	for kind in main.lotes:
		if main.lotes[kind] == no:
			var d: Dictionary = Game.PRODUTORAS[kind]
			_por(l, kind, String(d["nome"]), "Já pode funcionar: rende %s a cada %d s.\nCusta %s" % [Game.cost_str({d["recurso"]: int(d["qtd"])}), int(d["intervalo"]), Game.cost_str(main.build_cost(kind, main.player))],
				"mapa/" + kind, "{interact} no terreno dela", "", AZUL, [no])


## O que o Ivo e a Nena já podem fazer e é melhor do que o que o jogador usa.
static func _ivo_e_nena(l: Array, main, p) -> void:
	var dano := float(Game.WEAPONS.get(p.secundaria(), {}).get("dano", 0.0))  # a da classe não se troca
	# quem usa cajado procura outro cajado, e quem não usa não procura nenhum
	var de_tiro := func(id: String) -> bool: return id.begins_with("cajado")
	var armas: Array = Game.WEAPONS.keys().filter(func(id):
		var w: Dictionary = Game.WEAPONS[id]
		return not w.get("oculta", false) and not ArmasDeClasse.eh(id) and not w.has("chefe") and not Game.unlocks.has("arma:" + id) and float(w["dano"]) > dano \
			and int(w.get("oficina", 1)) <= int(main.oficinas["ivo"]) and main.tem_receita(id) and de_tiro.call(id) == (p.oficio == "mago") and Game.can_pay(w["custo"]))
	armas.sort_custom(func(a, b): return float(Game.WEAPONS[a]["dano"]) > float(Game.WEAPONS[b]["dano"]))
	_loja(l, "armas", "Armas melhores no Ivo", armas, Game.WEAPONS, "dano", "%s: dano %d, por %s", main.icone_arma(armas[0]) if not armas.is_empty() else "", "Fale com o Ivo ({interact})", main.ivo)
	var vida := float(Game.ARMORS[p.armor_id]["vida"])
	var roupas: Array = Game.ARMORS.keys().filter(func(id):
		var a: Dictionary = Game.ARMORS[id]
		return float(a["vida"]) > vida and (not a.has("requer") or Game.unlocks.has(a["requer"])) and int(a.get("oficina", 1)) <= int(main.oficinas["nena"]) \
			and main.tem_receita(id) and Game.can_pay(a["custo"]))
	roupas.sort_custom(func(a, b): return float(Game.ARMORS[a]["vida"]) > float(Game.ARMORS[b]["vida"]))
	_loja(l, "armaduras", "Armaduras melhores na Nena", roupas, Game.ARMORS, "vida", "%s: vida %d, por %s", main.icone_armadura(roupas[0]) if not roupas.is_empty() else "", "Fale com a Nena ({interact})", main.nena)
	for id in Game.TRAJES:
		var t: Dictionary = Game.TRAJES[id]
		if not p.trajes.has(id) and Game.can_pay(t["custo"]):
			_por(l, id, String(t["nome"]), "%s\nCusta %s" % [t["desc"], Game.cost_str(t["custo"])], "icones/" + String(t["material"]), "Fale com o Ivo ({interact})", "", AZUL, [main.ivo])


static func _loja(l: Array, id: String, nome: String, ids: Array, tabela: Dictionary, atributo: String, linha: String, icone: String, quando: String, quem) -> void:
	if ids.is_empty():
		return
	var linhas: PackedStringArray = []
	for k in ids.slice(0, NOMES):
		linhas.append(linha % [tabela[k]["nome"], int(tabela[k][atributo]), Game.cost_str(tabela[k]["custo"])])
	if ids.size() > NOMES:
		linhas.append("E mais %d na loja." % (ids.size() - NOMES))
	_por(l, id, nome, "\n".join(linhas), "icones/" + icone, quando, "×%d" % ids.size() if ids.size() > 1 else "", AZUL, [quem])


## Lugares do mapa que esperam só o material ou as peças.
static func _abrir(l: Array, main, p) -> void:
	for id in main.exploracao.terras:
		if main.exploracao.portal_aberto(id) or range(3).any(func(i): return not main.exploracao.peca_achada(id, i)):
			continue
		_por(l, "guardiao_" + String(id), "Portal do Guardião", "%s: as três peças já estão com você. Encaixe no portal para abrir a Arena." % main.exploracao.terras[id]["nome"],
			"mapa/portal", "{interact} no portal", "", AZUL, [main.exploracao.terras[id]["portal"]])
	# na primeira temporada, uma coisa de cada vez
	if main.guiada.novato():
		return
	var torre: Dictionary = main.build_cost("torre", p)
	var livres: Array = main.get_tree().get_nodes_in_group("bases_torre").filter(func(b): return b.visible)
	var bases := livres.size()
	if bases > 0 and Game.can_pay(torre):
		_por(l, "bases", "Torre nova", "Lugares livres para uma torre: %d\nCada uma custa %s" % [bases, Game.cost_str(torre)], "icones/arvore/vila_v3", "{interact} numa base ao lado dos portões", "×%d" % bases if bases > 1 else "", AZUL, livres)
	var barcos := {false: 0, true: 0}
	var cais: Array = []
	var pedras: PackedStringArray = []
	var nas_ilhas: Array = []
	var t = main.travessia
	for id in t.ilhas:
		if not t.balsa_pronta(id):
			if Game.can_pay(t.custo(id)):
				barcos[bool(t.ilhas[id].get("bote", false))] += 1
				cais.append(t.ilhas[id]["cais_c"])
		elif t.ilhas[id].has("portal_ilha") and not t.portal_aceso(id) and Game.can_pay(t.CUSTO_PORTAL):
			pedras.append("%s: %s" % [t.ilhas[id]["nome"], Game.cost_str(t.CUSTO_PORTAL)])
			nas_ilhas.append(t.ilhas[id]["portal_ilha"])
	var linhas: PackedStringArray = []
	if barcos[false] > 0:
		linhas.append("Barcas para as terras: %d, cada uma por %s" % [barcos[false], Game.cost_str(t.CUSTO_BARCA)])
	if barcos[true] > 0:
		linhas.append("Barcas para as ilhotas: %d, cada uma por %s" % [barcos[true], Game.cost_str(t.CUSTO_ILHOTA)])
	if not linhas.is_empty():
		_por(l, "barcos", "Barcas para consertar", "\n".join(linhas), "mapa/barca", "{interact} no cais", "", AZUL, cais)
	if not pedras.is_empty():
		_por(l, "pedras_portal", "Pedra-Portal para acender", "\n".join(pedras), "mapa/portal", "{interact} na pedra da ilha", "", AZUL, nas_ilhas)
