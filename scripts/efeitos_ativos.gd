## O que está influenciando o personagem agora: ajudas (buffs) e males (debuffs), para a faixa de ícones do HUD
## (scripts/faixa_efeitos.gd). Só lê o estado do jogo; nada aqui muda regra.
## Efeito novo no jogador: acrescentar uma linha em `lista()`. No coop quem calcula é o anfitrião; se o
## contador não existe no convidado, ele precisa entrar em player.foto_efeitos().
extends RefCounted

const Util = preload("res://scripts/util.gd")
const Elementos = preload("res://scripts/elementos.gd")

## Bênçãos do Sino que valem para o personagem (as das torres, dos vigias e do Sino ficam de fora).
const ICONE_BENCAO := {
	"vigor": "icones/arvore/combate_c9", "passo_leve": "icones/arvore/galho_andarilho",
	"lamina_benta": "icones/arvore/combate_c6", "coleta_rapida": "icones/arvore/vila_v1", "brasa_farta": "icones/brasa",
}
const PERTO_DO_SINO := 9.5
const MAL_DO_ELEMENTO := {
	"fogo": ["Em chamas", "O fogo do colosso tira sua vida aos poucos. Role para apagar."],
	"agua": ["Encharcado", "Sua estamina volta na metade da velocidade."],
	"raio": ["Eletrocutado", "Você leva 20% mais dano."],
	"terra": ["Abalado", "Você causa 20% menos dano."],
	"sombra": ["Enfraquecido", "Toda cura vale a metade em você."],
}


## Cada efeito: id, nome, desc, icone (textura do tema), bom, resta (segundos; -1 = sem contagem),
## quando (até quando vale, se não há contagem) e canto (texto curto no ícone).
## Os males vêm primeiro; depois as ajudas com tempo e, no fim, as que duram.
static func lista(main, p) -> Array:
	if p == null or p.dead or main.state != "playing":
		return []
	var l := []
	_males(l, main, p)
	_ajudas(l, main, p)
	_duradouras(l, main, p)
	return l


static func _por(l: Array, id: String, bom: bool, nome: String, desc: String, icone: String, resta := -1.0, quando := "", canto := "") -> void:
	l.append({"id": id, "bom": bom, "nome": nome, "desc": desc, "icone": icone, "resta": resta, "quando": quando, "canto": canto})


static func _pct(fracao: float) -> int:
	return int(round(fracao * 100.0))


static func _num(v: float) -> String:
	return ("%.1f" % v).replace(".0", "").replace(".", ",")


static func _males(l: Array, main, p) -> void:
	var pos: Vector3 = p.global_position
	var na_fenda: bool = main.masmorra.dentro(pos)
	if p.confused_left > 0.0:
		_por(l, "confuso", false, "Desorientado", "O sino desafinado troca os lados: você anda para o contrário.", "icones/arvore/sineiro_o6", p.confused_left)
	if p.slow_left > 0.0 and p.armor_id != "capa_charco":
		_por(l, "lento", false, "Lentidão", "Você anda %d%% mais devagar." % _pct(1.0 - p.vel_lento()), "icones/arvore/batedor_o9", p.slow_left)
	if p.calado_left > 0.0:
		_por(l, "calado", false, "Calado", "A Irmã Calada levou a sua voz: nenhuma habilidade sai.", "icones/arvore/sineiro_o6", p.calado_left)
	if main.ordem.silencio_em(pos):
		_por(l, "abafado", false, "Abafado", "No círculo do Abafador as habilidades demoram mais que o dobro para voltar. Saia dele, ou atordoe o Abafador para quebrá-lo.", "icones/arvore/sineiro_o6")
	# o que os ataques dos colossos elementais deixam (estados_elementais.gd)
	for el in p.males:
		var texto: Array = MAL_DO_ELEMENTO.get(el, [])
		if not texto.is_empty():
			_por(l, "mal_" + String(el), false, String(texto[0]), String(texto[1]), "icones/" + Elementos.icone(el), float(p.males[el]))
	# a corrida na névoa livra do frio, do calor, do fogo e da névoa
	if p.mist_left <= 0.0:
		var clima: String = main.clima_em(pos)
		var do_tempo: String = main.tempo.clima_em(pos) if not na_fenda else ""
		if main.pets.tem(p, "carapacu") and main.pets.no_calor(p) and main.pets.folego(p) > 0.0:
			_por(l, "carapacinho", true, "Fôlego do Carapacinho", "Ele segura o calor por você: nada queima até o tempo acabar. O fôlego dele volta fora do calor.", "icones/gelo", main.pets.folego(p))
		elif clima != "" and not main.protegido(p, clima):
			var perde := int(round(main.dano_clima(pos) * (1.0 - main.resistencia_clima(p))))
			var desc := "Você perde %d de vida por segundo e não se cura. O Traje de Geada protege." if clima == "frio" \
				else "Você perde %d de vida por segundo e não se cura. O Traje de Brasa protege."
			_clima(l, clima, desc % perde, "Enquanto estiver nesta terra", "-%d/s" % perde)
		elif clima == "" and do_tempo != "" and not main.protegido(p, do_tempo):
			var perde_t := _num(main.tempo.DANO)
			var desc_t := "Você perde %s de vida por segundo fora da muralha. O Traje de Geada protege." if do_tempo == "frio" \
				else "Você perde %s de vida por segundo fora da muralha. O Traje de Brasa protege."
			_clima(l, do_tempo, desc_t % perde_t, "Até entrar na vila ou o tempo mudar", "-%s/s" % perde_t)
		if main.na_nevoa(pos) and not na_fenda:
			_por(l, "sufoco", false, "Névoa sufocante", "A névoa engoliu esta terra: você perde %d de vida por segundo." % int(main.NEVOA_DANO),
				"icones/arvore/andarilho_o6", -1.0, "Até voltar para perto da vila", "-%d/s" % int(main.NEVOA_DANO))
		if main.incendios.forca() >= 0.5 and not main.protegido(p, "calor") and main.incendios.no_fogo(pos):
			_por(l, "fogo", false, "Queimando", "O fogo tira %d de vida por segundo. Saia de perto das chamas." % int(main.incendios.DANO),
				"icones/arvore/fundidor_o4", -1.0, "Enquanto encostar no fogo", "-%d/s" % int(main.incendios.DANO))
	if main.tempo.atual == "nevasca":
		_por(l, "nevasca", false, "Nevasca", "A neve deixa todos %d%% mais lentos." % _pct(1.0 - main.tempo.vel()), "icones/arvore/vila_v4", -1.0, "Até o tempo mudar")
	var pesado := Game.fator_peso(p)
	if pesado > 0.0:
		_por(l, "carga", false, "Carga pesada", "Com %d kg na mochila, você anda %d%% mais devagar e rola mais lento. Montado, o peso não atrapalha, e {buscar} manda o seu pet levar uma parte ao Baú da Vila." % [roundi(Game.peso(p)), maxi(1, _pct(pesado * Game.PESO_LENTO))],
			"mapa/bau", -1.0, "Até ficar com menos de %d kg" % int(Game.peso_leve(p)))
	if p._esgotado:
		_por(l, "sem_folego", false, "Sem fôlego", "Você esgotou a estamina e só volta a correr com 25% dela.", "icones/arvore/vila_v6", -1.0, "Até recuperar o fôlego")
	if main.desafio.tem("colheita_magra"):
		_por(l, "colheita_magra", false, "Colheita Magra", "Cada golpe de coleta rende metade.", "icones/machado", -1.0, "Enquanto durar o Desafio da Semana")


static func _clima(l: Array, clima: String, desc: String, quando: String, canto: String) -> void:
	_por(l, clima, false, "Frio" if clima == "frio" else "Calor", desc, "icones/gelo" if clima == "frio" else "icones/enxofre", -1.0, quando, canto)


static func _ajudas(l: Array, main, p) -> void:
	if p.esquiva_left > p.ROLL_TIME + 0.05:
		_por(l, "intocavel", true, "Muralha de Carapaça", "Nenhum golpe machuca você.", "icones/arvore/combate_c3", p.esquiva_left)
	if p.buff_left > 0.0:
		_por(l, "coragem", true, "Coragem", "Você causa %d%% mais dano." % _pct(p.BELL_BUFF - 1.0), "icones/arvore/sineiro_o4", p.buff_left)
	if p.pele_left > 0.0:
		_por(l, "pele", true, "Pele de Bigorna", "Você leva %d%% menos dano." % _pct(p.protecao), "icones/arvore/fundidor_o10", p.pele_left)
	elif p.baluarte.muralha_left > 0.0:
		_por(l, "muralha", true, "Muralha Viva", "Você e os aliados por perto levam %d%% menos dano." % _pct(p.protecao), "icones/arvore/baluarte_o3", p.baluarte.muralha_left)
	elif p.protecao_left > 0.0 and p.protecao > 0.0:
		_por(l, "protecao", true, "Proteção", "Você leva %d%% menos dano." % _pct(p.protecao), "icones/escudo", p.protecao_left)
	if p.escudo_left > 0.0:
		_por(l, "escudo", true, "Escudo de aliado", "Você leva %d%% menos dano. Não soma com outra proteção: vale a maior." % _pct(p.ESCUDO_ALIADO), "icones/arvore/fundidor_o9", p.escudo_left)
	if p.mist_left > 0.0:
		_por(l, "nevoa", true, "Corrida na névoa", "Você anda 40% mais rápido, e frio, calor, fogo e névoa não machucam.", "icones/arvore/andarilho_o3", p.mist_left)
	if p.cancao_left > 0.0:
		_por(l, "cancao", true, "Canção de Vaurel", "Você anda %d%% mais rápido, ganha %d%% de defesa e recupera %s de vida por segundo." % [_pct(p.CANCAO_VEL - 1.0), _pct(p.CANCAO_DEFESA), _num(p.cancao_cura)],
			"icones/arvore/bardo_o7", _resta_da_cancao(p))
	if p.hino_left > 0.0:
		_por(l, "hino", true, "Hino de Vaurel", "Você causa %d%% mais dano." % 20, "icones/arvore/bardo_o10", _resta_da_cancao(p))
	if p.refrao_guerra_left > 0.0:
		_por(l, "refrao", true, "Refrão de Guerra", "Você causa %d%% mais dano." % 15, "icones/arvore/bardo_o9", p.refrao_guerra_left)
	if p.bardo.ataque_left > 0.0:
		_por(l, "harmonia_ataque", true, "Harmonia de Ataque", "Você causa %d%% mais dano." % _pct(p.bardo.ATAQUE), "icones/espada", p.bardo.ataque_left)
	if p.bardo.defesa_left > 0.0:
		_por(l, "harmonia_defesa", true, "Harmonia de Defesa", "Você leva %d%% menos dano. Soma com outras proteções." % _pct(p.bardo.DEFESA), "icones/arvore/bardo_o3", p.bardo.defesa_left)
	if p.revide_left > 0.0 and p.talento("revide") > 0.0:
		_por(l, "revide", true, "Rolar e Revidar", "Você causa %d%% mais dano." % _pct(p.talento("revide")), "icones/arvore/baluarte_c7" if p.oficio == "baluarte" else "icones/arvore/combate_c7", p.revide_left)
	if p.baluarte.contra_left > 0.0:
		_por(l, "contragolpe", true, "Contragolpe", "Seu próximo golpe causa %d%% mais dano." % _pct(p.talento("contragolpe")), "icones/arvore/baluarte_c6", p.baluarte.contra_left)
	if p.baluarte.danca_left > 0.0 and p.baluarte.danca > 0:
		_por(l, "danca", true, "Dança de Aço", "Você causa %d%% mais dano. Continue acertando para aumentar." % _pct(p.talento("danca") * p.baluarte.danca), "icones/arvore/baluarte_c10", p.baluarte.danca_left, "", "x%d" % p.baluarte.danca)
	if p.abates_left > 0.0 and p.abates_seguidos > 0 and p.talento("furia_abate") > 0.0:
		_por(l, "furia", true, "Fúria de Vaurel", "Você causa %d%% mais dano. Derrube mais inimigos para aumentar." % _pct(p.talento("furia_abate") * p.abates_seguidos), "icones/arvore/combate_c10", p.abates_left, "", "x%d" % p.abates_seguidos)
	if p.pouso_left > 0.0 and p.talento("pouso_dano") > 0.0:
		_por(l, "pouso", true, "Pouso Firme", "Você causa %d%% mais dano." % _pct(p.talento("pouso_dano")), "icones/arvore/andarilho_o9", p.pouso_left)
	if main.pesca.RECEITAS.has(p.refeicao):
		var r: Dictionary = main.pesca.RECEITAS[p.refeicao]
		_por(l, "refeicao", true, String(r["nome"]), String(r["desc"]), "icones/comida_" + String(p.refeicao), p.refeicao_left)
	# áreas de cura em que o jogador está (player.na_area)
	if p.areas.has("sal"):
		_por(l, "sal", true, "Círculo de Sal", _cura(p.areas["sal"][1]), "icones/arvore/curandeira_o6", -1.0, "Enquanto estiver no círculo")
	if p.areas.has("fonte"):
		_por(l, "fonte", true, "Fonte Morna", _cura(p.areas["fonte"][1]), "icones/arma_maca_fonte", -1.0, "Enquanto estiver na fonte")
	if p.areas.has("cogumelo"):
		_por(l, "cogumelo", true, "Companheiro de luz", _cura(p.areas["cogumelo"][1]), "icones/arvore/curandeira_o2", -1.0, "Enquanto o companheiro estiver perto")


static func _cura(v: float) -> String:
	return "Você recupera %s de vida por segundo." % _num(v)


## A canção se renova enquanto o bardo canta: a contagem é a dele, não a do embalo.
static func _resta_da_cancao(p) -> float:
	var resta := -1.0
	for b in p.get_tree().get_nodes_in_group("players"):
		if b.cantando_left > 0.0 and Util.flat_dist(b.global_position, p.global_position) < b.raio_cancao() + 1.0:
			resta = maxf(resta, b.cantando_left)
	return resta


static func _duradouras(l: Array, main, p) -> void:
	var pos: Vector3 = p.global_position
	if not main.is_night and is_instance_valid(main.bell) and Util.flat_dist(pos, main.bell.global_position) < PERTO_DO_SINO and not main.sem_cura_clima(p):
		_por(l, "sino", true, "Calor do Sino-Brasa", _cura(p.SINO_CURA), "icones/sino", -1.0, "De dia, perto do Sino")
	if p.perto_de_bardo():
		_por(l, "toada", true, "Toada do bardo", "Você causa %d%% mais dano." % _pct(p.TOADA_DANO - 1.0), "icones/arvore/galho_bardo", -1.0, "Enquanto houver um bardo por perto")
	if p.talento("defensor") > 0.0 and p.dentro_da_vila():
		_por(l, "defensor", true, "Defensor da Vila", "Você causa %d%% mais dano e leva %d%% menos." % [_pct(p.talento("defensor")), _pct(p.talento("defensor"))], "icones/arvore/vila_v9", -1.0, "Dentro da muralha")
	if p.montado:
		_montaria(l, main, p)
	if main.pets.volta_em(p) > 0.0:
		_por(l, "buscar", true, "Pet a caminho", "%s foi levar a sua carga ao Baú da Vila. Enquanto não volta, ele não ajuda você." % main.pets.nome_do_pet(p, main.pets.viagens[p.peer_id]["qual"]), "mapa/bau", main.pets.volta_em(p))
	if Game.TRAJES.has(p.traje):
		var clima: String = main.clima_em(pos)
		if clima == "" and not main.masmorra.dentro(pos):
			clima = main.tempo.clima_em(pos)
		if clima != "" and main.protegido(p, clima):
			_por(l, "traje", true, String(Game.TRAJES[p.traje]["nome"]), "O frio não machuca você." if clima == "frio" else "O calor não machuca você.", "icones/escama" if clima == "frio" else "icones/fio", -1.0, "Enquanto vestir o traje")
	if p.blessing_day == main.day:
		_por(l, "eco", true, "Bênção do Eco", "Você causa %d%% mais dano." % 25, "icones/arvore/andarilho_o5", -1.0, "Até o amanhecer")
	if main.evento == "vento":
		_por(l, "vento", true, "Vento de Cauda", "Todos andam 20% mais rápido hoje.", "icones/arvore/andarilho_o1", -1.0, "Até o anoitecer")
	elif main.evento == "colheita":
		_por(l, "colheita", true, "Colheita Farta", "Árvores e pedras rendem o dobro hoje.", "icones/madeira", -1.0, "Até o anoitecer")
	var da_pira := {}
	for a in main.pira.ativas:
		da_pira[String(a[0])] = int(a[1])
	for id in ICONE_BENCAO:
		if not main.tem_bencao(id):
			continue
		var dias: int = 0 if main.bencaos.has(id) else int(da_pira.get(id, 0))
		var quando := "Até o fim da temporada"
		if dias == 1:
			quando = "Até o próximo amanhecer"
		elif dias > 1:
			quando = "Por mais %d amanheceres" % dias
		_por(l, "bencao_" + id, true, String(Game.BENCAOS[id]["nome"]), String(Game.BENCAOS[id]["desc"]), ICONE_BENCAO[id], -1.0, quando)
	if main.resgates.bonus_vel() > 0.0:
		_por(l, "tito", true, "Botas do Tito Sola", "Você anda %d%% mais rápido." % _pct(main.resgates.bonus_vel()), "icones/arvore/vila_v2", -1.0, "Enquanto o Tito morar na vila")
	if main.resgates.bonus_vida() > 0.0:
		_por(l, "bia", true, "Chá da Bia Erva-Doce", "Você tem %d%% mais vida máxima." % _pct(main.resgates.bonus_vida()), "icones/arvore/curandeira_o5", -1.0, "Enquanto a Bia morar na vila")


static func _montaria(l: Array, main, p) -> void:
	var b = main.montarias.debaixo_de(p.peer_id)
	var desc := "Você anda %d%% mais rápido." % _pct(main.montarias.dado_da_montaria(p.peer_id, "vel", p.VEL_MONTADO) - 1.0)
	var casco: float = main.montarias.dado_da_montaria(p.peer_id, "casco", 1.0)
	if casco < 1.0:
		desc += "\n" + "Você leva %d%% menos dano." % _pct(1.0 - casco)
	_por(l, "montaria", true, b.nome() if b != null else "Montado", desc, "mapa/montaria", -1.0, "Enquanto estiver montado")
