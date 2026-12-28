## O que está acontecendo agora e dá para aproveitar ou enfrentar: a janela embaixo do relógio (janela_icones.gd).
## Só lê o estado que cada computador já tem (o convidado recebe tudo pela rede); nada aqui muda regra.
## Evento novo no jogo: acrescentar uma linha em `lista()`.
extends RefCounted

const Elementos = preload("res://scripts/elementos.gd")
const Detalhe = preload("res://scripts/detalhe_hud.gd")

const PERIGO := Color(0.95, 0.36, 0.28)
const CHANCE := Color(1.0, 0.75, 0.35)
const MAGIA := Color(0.72, 0.52, 1.0)
const TEMPO := Color(0.6, 0.76, 0.95)
const ICONE_EVENTO := {"colheita": "icones/madeira", "vento": "icones/arvore/andarilho_o1", "mare": "icones/elem_sombra",
	"lua_cinza": "icones/cinza", "calmaria": "icones/coracao", "chuva_brasa": "icones/brasa"}
const ICONE_TEMPO := {"nevasca": "icones/elem_gelo", "chuva_cinzas": "icones/enxofre", "chuva": "icones/elem_agua",
	"trovoada": "icones/elem_raio", "neblina": "icones/arvore/andarilho_o6", "vendaval": "icones/pedra"}


static func lista(main) -> Array:
	var l: Array = []
	if main.state != "playing":
		return l
	# o que não espera vem primeiro
	if main.vila_sob_ataque():
		_por(l, "ataque", "Vila sob ataque", main.texto_ataque_de_dia(), "mapa/perigo", "", str(main.ataque_de_dia), PERIGO)
	if not main.is_night and not main.preparo and main.chefe_da_noite(main.day) != "":
		_por(l, "colosso", "Colosso esta noite", main.previsao_do_colosso(), "mapa/ninho", "Ele sobe ao anoitecer", "", PERIGO)
	for id in main.ruinas.ruinas:
		var d: Dictionary = main.ruinas.ruinas[id]
		if d["estado"] == "acesa":
			_por(l, "ruina_" + String(id), String(main.ruinas.RUINAS[id]["nome"]), "Acenda os 3 lumes antes que o tempo acabe e derrube os guardiões.",
				"mapa/ruina", "Faltam %s" % Detalhe.relogio(d["resta"]), str(int(ceil(d["resta"]))), PERIGO)
	_fenda(l, main)
	_caravana(l, main)
	if main.resgates.perdido != "":
		_por(l, "perdido", "Morador perdido", "%s está no meio dos Enfumados. Limpe o lugar e leve para a vila: a lanterna no mapa mostra onde." % main.resgates.PESSOAS[main.resgates.perdido]["nome"],
			"mapa/perdido", "Só até o anoitecer", "", CHANCE)
	if main.ruina_andante.ativa and not main.ruina_andante.tocaram.has(Rede.meu_id()):
		_por(l, "andante", "Ruína Andante", "O andarilho raro está cruzando o mapa. Chegue perto e toque o sino do peito dele ({interact}) para ganhar um presente.",
			"mapa/andante", "Até ela ir embora", "", CHANCE)
	for id in main.exploracao.terras:
		if main.exploracao.portal_aberto(id) and not main.exploracao.arena_vencida(id):
			_por(l, "arena_" + String(id), "Arena aberta", "%s: o portal está aberto e %s espera na Arena." % [main.exploracao.terras[id]["nome"], main.exploracao._nome_chefe(id)],
				"mapa/portal", "Até vencer o guardião", "", MAGIA)
	_pedido(l, main)
	# a Caravana Fora de Hora já aparece como caravana
	if ICONE_EVENTO.has(main.evento):
		var ev: Dictionary = Game.EVENTOS[main.evento]
		_por(l, "evento", String(ev["nome"]), String(ev["desc"]), ICONE_EVENTO[main.evento], "Até o amanhecer" if ev["fase"] == "noite" else "Até o anoitecer", "", MAGIA)
	if main.tempo.atual != "":
		_por(l, "tempo", main.tempo.nome(), String(main.tempo._dados()["desc"]), ICONE_TEMPO[main.tempo.codigo()], "Até o próximo amanhecer", "", TEMPO)
	if main.desafio.ativo:
		var regras: PackedStringArray = []
		for r in main.desafio.regras:
			regras.append("%s: %s" % [main.desafio.REGRAS[r]["nome"], main.desafio.REGRAS[r]["desc"]])
		_por(l, "desafio", "Desafio da Semana", "\n".join(regras), "mapa/marco", "Até o fim da temporada", "", TEMPO)
	return l


static func _por(l: Array, id: String, nome: String, desc: String, icone: String, quando: String, canto: String, cor: Color) -> void:
	l.append({"id": id, "nome": nome, "desc": desc, "icone": icone, "quando": quando, "canto": canto, "cor": cor})


static func _fenda(l: Array, main) -> void:
	var f = main.masmorra
	if not f.aberta():
		return
	var desc := "Desça, vença os servos e o Guardião da Fenda e abra o baú raro."
	if f.bau_aberto:
		desc = "O baú raro já foi aberto. Saia antes que ela feche."
	elif f.regiao != "":
		desc = "Em %s.\n" % f.regiao + desc
	_por(l, "fenda", "Fenda na Névoa", desc, "mapa/fenda", "Fecha em %s" % Detalhe.relogio(f.resta), Detalhe.relogio(f.resta).trim_suffix(" s"), MAGIA)


static func _caravana(l: Array, main) -> void:
	var c = main.caravana
	if c.estado == "chegando":
		_por(l, "caravana", "Caravana do Sal", "Tobias vem de barca pelo mar. Espere por ele no Cais do Sal e escolte-o até a vila.", "mapa/caravana", "Ele já vai desembarcar", "", CHANCE)
	elif c.a_caminho():
		var desc := "Tobias vem a pé do Cais do Sal até a vila. Proteja-o das emboscadas até ele chegar."
		if not c.puxada():
			desc += "\nEle anda mais depressa com alguém montado por perto."
		var pct := int(100.0 * c.vida / c.VIDA)
		_por(l, "caravana", "Caravana do Sal", desc, "mapa/caravana", "Vida da caravana: %d%%" % pct, "%d%%" % pct, CHANCE)
	elif c.estado == "chegou":
		_por(l, "caravana", "Caravana do Sal", "Tobias está na vila com itens raros para vender. Fale com ele ({interact}).", "mapa/caravana", "Até amanhã de manhã", "", CHANCE)


static func _pedido(l: Array, main) -> void:
	var m = main.missoes
	if not m.ativo():
		return
	var canto := ""
	var desc: String = m.texto()
	match String(m.atual["tipo"]):
		"cacar":
			canto = "%d/%d" % [int(m.atual["prog"]), int(m.atual["qtd"])]
		"entregar":
			var tem := mini(Game.total(m.atual["alvo"]), int(m.atual["qtd"]))
			canto = "%d/%d" % [tem, int(m.atual["qtd"])]
	_por(l, "pedido", "Pedido do dia", "%s\nRecompensa: %s" % [desc, Game.cost_str(m.recompensa())], "mapa/quadro", "Até o próximo amanhecer", canto, CHANCE)
