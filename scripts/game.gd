## Autoload "Game": controles, estoque da vila e tabelas de dados (ofícios, receitas, melhorias).
extends Node

signal stock_changed

const START_STOCK := {"madeira": 8, "pedra": 0, "sal": 0, "brasa": 0, "peixe": 0, "enguia": 0, "escama": 0, "fio": 0}
## Nome por extenso de cada coisa do estoque (para custos e avisos).
const NOMES_ESTOQUE := {"escama": "escama de geada", "fio": "fio de brasa", "la": "lã de carneiro", "ambar": "âmbar",
	"couro": "couro de cervo", "cristal_eco": "cristal de eco", "ferro": "minério de ferro", "obsidiana": "obsidiana",
	"enxofre": "enxofre", "cristal_sal": "cristal de sal", "pele_neve": "pele de cabra-da-neve", "junco": "junco",
	"seiva_lodo": "seiva de lodo", "carne": "carne de caça"}
## Materiais que só existem num bioma (para as armaduras e trajes). "fonte" é o recurso que, colhido
## naquele bioma, às vezes solta o material junto ("bicho" = só caçando os animais de lá).
const MATERIAIS_BIOMA := {
	"la": {"bioma": "campina", "fonte": "bicho"},
	"ambar": {"bioma": "bosque", "fonte": "madeira"},
	"couro": {"bioma": "bosque", "fonte": "bicho"},
	"cristal_eco": {"bioma": "canion", "fonte": "pedra"},
	"ferro": {"bioma": "pedreira", "fonte": "pedra"},
	"obsidiana": {"bioma": "cinzas", "fonte": "pedra"},
	"enxofre": {"bioma": "cinzas", "fonte": "sal"},
	"cristal_sal": {"bioma": "salinas", "fonte": "sal"},
	"pele_neve": {"bioma": "gelo", "fonte": "bicho"},
	"junco": {"bioma": "charco", "fonte": "madeira"},
	"seiva_lodo": {"bioma": "charco", "fonte": "sal"},
}
## Chance de cada golpe num recurso do bioma soltar também o material de lá.
const CHANCE_MATERIAL := 0.3


## Material exclusivo que sai de um recurso (madeira/pedra/sal) colhido neste bioma ("" se nenhum).
static func material_do_bioma(bioma: String, fonte: String) -> String:
	for k in MATERIAIS_BIOMA:
		if MATERIAIS_BIOMA[k]["bioma"] == bioma and MATERIAIS_BIOMA[k]["fonte"] == fonte:
			return k
	return ""
## Trajes de clima: protegem do frio da Geleira do Vento ou do calor do Campo de Cinzas.
## Sempre forjados pelo Ivo, com o material que cai do colosso do mesmo elemento.
const TRAJES := {
	"traje_geada": {"nome": "Traje de Geada", "protege": "frio", "material": "escama", "chefe": "Carapaçu",
		"custo": {"escama": 2, "pele_neve": 3, "madeira": 10, "sal": 6},
		"desc": "Lã grossa forrada com escamas do Carapaçu. O frio da Geleira não machuca."},
	"traje_brasa": {"nome": "Traje de Brasa", "protege": "calor", "material": "fio", "chefe": "Tecelão de Cinza",
		"custo": {"fio": 2, "obsidiana": 3, "pedra": 10, "sal": 6},
		"desc": "Pano tecido com fios de brasa do Tecelão. O calor do Campo de Cinzas não queima."},
}

## Força mínima de coleta para cada material (sal-cristal pede ferramenta de pedra).
const MIN_GATHER := {"madeira": 1, "pedra": 1, "sal": 3}

## Construções colocadas no mundo.
const COSTS := {
	"muro": {"madeira": 4},
	"torre": {"pedra": 6, "brasa": 2},
	"armadilha": {"madeira": 3, "pedra": 2},
	"serraria": {"madeira": 60, "pedra": 8},
	"pedreira": {"pedra": 60, "madeira": 12},
}
## Produtoras: constroem caro, mas rendem sozinhas para o estoque de todos.
## "sino" = nível do Sino-Brasa que libera a planta; "max" = quantas a vila pode ter.
const PRODUTORAS := {
	"serraria": {"nome": "Serraria", "recurso": "madeira", "qtd": 3, "intervalo": 25.0, "sino": 2, "max": 2, "tecla": "Z"},
	"pedreira": {"nome": "Pedreira", "recurso": "pedra", "qtd": 3, "intervalo": 25.0, "sino": 3, "max": 2, "tecla": "X"},
}

## Ofícios (classes). "vida" multiplica a vida máxima; "recarga" é o tempo da habilidade Q.
const OFICIOS := {
	"fundidor": {
		"nome": "Fundidor",
		"papel": "Linha de frente",
		"desc": "Mais 25% de vida. Q: onda de choque que fere e atordoa Enfumados por perto.",
		"vida": 1.25,
		"vel": 1.0,
		"recarga": 8.0,
		"cor": Color(0.75, 0.35, 0.2),
	},
	"batedor": {
		"nome": "Batedor",
		"papel": "Ataque à distância",
		"desc": "Anda 15% mais rápido. Q: funda que acerta o Enfumado mais perto na sua frente e o marca (leva +50% de dano).",
		"vida": 0.9,
		"vel": 1.15,
		"recarga": 4.0,
		"cor": Color(0.85, 0.75, 0.3),
	},
	"curandeira": {
		"nome": "Curandeira-de-Sal",
		"papel": "Suporte",
		"desc": "Recupera vida devagar. Q: círculo de sal que cura quem está dentro e fere e empurra Enfumados.",
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 14.0,
		"cor": Color(0.9, 0.88, 0.95),
	},
	"andarilho": {
		"nome": "Andarilho",
		"papel": "Exploração",
		"desc": "Anda 20% mais rápido. Q: corre sobre a névoa por 3 segundos, sem cair, mais rápido.",
		"vida": 0.9,
		"vel": 1.2,
		"recarga": 10.0,
		"cor": Color(0.4, 0.6, 0.85),
	},
	"sineiro": {
		"nome": "Sineiro",
		"papel": "Suporte ofensivo",
		"desc": "Q: toca o sino de mão. Você e as torres por perto causam +40% de dano por 8 s, e Enfumados perto ficam tontos.",
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 16.0,
		"cor": Color(0.95, 0.6, 0.2),
	},
	"armadilheiro": {
		"nome": "Armadilheiro",
		"papel": "Defesa da vila",
		"desc": "Torres pela metade do custo e armadilhas de espinhos (G). Q: armadilha grátis na sua frente.",
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 12.0,
		"cor": Color(0.3, 0.55, 0.3),
	},
	"bardo": {
		"nome": "Bardo",
		"papel": "Suporte do grupo",
		"desc": "Quem anda perto de você bate 10% mais forte. Q: Canção de Vaurel por 10 s: o grupo em volta corre 15% mais, leva 15% menos dano e recupera vida.",
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 18.0,
		"cor": Color(0.7, 0.45, 0.85),
	},
	"cacador": {
		"nome": "Caçador",
		"papel": "Armadilhas de caça",
		"desc": "+30% de dano em Enfumados presos ou tontos. Q: arma um laço na sua frente (até 3): quem pisa fica preso e marcado.",
		"vida": 0.95,
		"vel": 1.05,
		"recarga": 7.0,
		"cor": Color(0.55, 0.4, 0.25),
	},
}

## Árvore de talentos: cada ofício tem 2 caminhos de 3 níveis. Escolhe-se um caminho por ofício (no Altar).
## Pontos: +1 a cada amanhecer e +1 por colosso derrubado. "mods" somam por nível:
## dano/vida/vel/recarga em fração (recarga negativa = habilidade volta mais rápido), defesa em fração, coleta em unidades.
const TALENTOS := {
	"fundidor": {
		"a": {"nome": "Muralha Viva", "niveis": [
			{"nome": "Couro de Bigorna", "desc": "+10% de vida", "mods": {"vida": 0.1}},
			{"nome": "Pé Firme", "desc": "+8% de defesa", "mods": {"defesa": 0.08}},
			{"nome": "Coração de Forja", "desc": "+15% de vida e +5% de defesa", "mods": {"vida": 0.15, "defesa": 0.05}}]},
		"b": {"nome": "Martelo Rubro", "niveis": [
			{"nome": "Braço Quente", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Onda Curta", "desc": "onda de choque volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Golpe de Fornalha", "desc": "+15% de dano", "mods": {"dano": 0.15}}]},
	},
	"batedor": {
		"a": {"nome": "Olho de Falcão", "niveis": [
			{"nome": "Mira Calma", "desc": "funda volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Pedra Afiada", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Tiro de Mestre", "desc": "+12% de dano e funda 15% mais rápida", "mods": {"dano": 0.12, "recarga": -0.15}}]},
		"b": {"nome": "Pés Ligeiros", "niveis": [
			{"nome": "Passo Largo", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
			{"nome": "Mão Leve", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
			{"nome": "Vento nas Costas", "desc": "+8% de velocidade e +10% de vida", "mods": {"vel": 0.08, "vida": 0.1}}]},
	},
	"curandeira": {
		"a": {"nome": "Sal Bento", "niveis": [
			{"nome": "Sal Fino", "desc": "círculo de sal volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Mão Morna", "desc": "+10% de vida", "mods": {"vida": 0.1}},
			{"nome": "Bênção da Maré", "desc": "círculo 20% mais rápido e +5% de defesa", "mods": {"recarga": -0.2, "defesa": 0.05}}]},
		"b": {"nome": "Sal Ardente", "niveis": [
			{"nome": "Cristal Cortante", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Colheita de Sal", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
			{"nome": "Salmoura Viva", "desc": "+15% de dano", "mods": {"dano": 0.15}}]},
	},
	"andarilho": {
		"a": {"nome": "Passo de Névoa", "niveis": [
			{"nome": "Bruma Curta", "desc": "corrida na névoa volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Pernas de Ponte", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
			{"nome": "Filho da Névoa", "desc": "+8% de velocidade e corrida 15% mais rápida", "mods": {"vel": 0.08, "recarga": -0.15}}]},
		"b": {"nome": "Batedor de Trilhas", "niveis": [
			{"nome": "Mochila Funda", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
			{"nome": "Couro de Estrada", "desc": "+12% de vida", "mods": {"vida": 0.12}},
			{"nome": "Lâmina de Viagem", "desc": "+12% de dano", "mods": {"dano": 0.12}}]},
	},
	"sineiro": {
		"a": {"nome": "Badalo Longo", "niveis": [
			{"nome": "Corda Leve", "desc": "sino de mão volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Eco do Sino", "desc": "+10% de vida", "mods": {"vida": 0.1}},
			{"nome": "Sino-Mestre", "desc": "sino 20% mais rápido", "mods": {"recarga": -0.2}}]},
		"b": {"nome": "Sino de Guerra", "niveis": [
			{"nome": "Toque Firme", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Bronze no Peito", "desc": "+8% de defesa", "mods": {"defesa": 0.08}},
			{"nome": "Dobre Final", "desc": "+15% de dano", "mods": {"dano": 0.15}}]},
	},
	"armadilheiro": {
		"a": {"nome": "Mãos de Mola", "niveis": [
			{"nome": "Molas Prontas", "desc": "armadilha grátis volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Bolsos de Ferro", "desc": "+1 de coleta por golpe", "mods": {"coleta": 1}},
			{"nome": "Oficina Ambulante", "desc": "armadilha grátis 20% mais rápida", "mods": {"recarga": -0.2}}]},
		"b": {"nome": "Espreita de Bruma", "niveis": [
			{"nome": "Faca de Armadilha", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Couro Curtido", "desc": "+12% de vida", "mods": {"vida": 0.12}},
			{"nome": "Bote Certeiro", "desc": "+12% de dano e +5% de velocidade", "mods": {"dano": 0.12, "vel": 0.05}}]},
	},
	"bardo": {
		"a": {"nome": "Voz Longa", "niveis": [
			{"nome": "Fôlego Fundo", "desc": "canção volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Peito de Fole", "desc": "+10% de vida", "mods": {"vida": 0.1}},
			{"nome": "Refrão Sem Fim", "desc": "canção 20% mais rápida", "mods": {"recarga": -0.2}}]},
		"b": {"nome": "Toada de Guerra", "niveis": [
			{"nome": "Compasso Firme", "desc": "+8% de dano", "mods": {"dano": 0.08}},
			{"nome": "Passo de Dança", "desc": "+6% de velocidade", "mods": {"vel": 0.06}},
			{"nome": "Grito de Brasa", "desc": "+12% de dano e +5% de defesa", "mods": {"dano": 0.12, "defesa": 0.05}}]},
	},
	"cacador": {
		"a": {"nome": "Laço Ligeiro", "niveis": [
			{"nome": "Nó Rápido", "desc": "laço volta 15% mais rápido", "mods": {"recarga": -0.15}},
			{"nome": "Pés de Mato", "desc": "+5% de velocidade", "mods": {"vel": 0.05}},
			{"nome": "Mão de Corda", "desc": "laço 20% mais rápido", "mods": {"recarga": -0.2}}]},
		"b": {"nome": "Olho de Presa", "niveis": [
			{"nome": "Faca Curva", "desc": "+10% de dano", "mods": {"dano": 0.1}},
			{"nome": "Couro de Caça", "desc": "+10% de vida", "mods": {"vida": 0.1}},
			{"nome": "Golpe de Misericórdia", "desc": "+15% de dano", "mods": {"dano": 0.15}}]},
	},
}

## Armas feitas na forja. "coleta" é quanto material cada golpe tira de árvores e rochas.
const WEAPONS := {
	"machado_madeira": {"nome": "Machado de Madeira", "dano": 20.0, "alcance": 2.4, "recarga": 0.4, "coleta": 2, "custo": {}, "cor": Color(0.6, 0.45, 0.3), "tamanho": 1.0,
		"habilidade": "Passiva · Mão leve: golpes 10% mais rápidos."},
	"machado_pedra": {"nome": "Machado de Pedra", "dano": 28.0, "alcance": 2.4, "recarga": 0.4, "coleta": 3, "custo": {"madeira": 8, "pedra": 6}, "cor": Color(0.62, 0.63, 0.67), "tamanho": 1.15,
		"habilidade": "Passiva · Fio firme: 12% de chance de derrubar o alvo por um instante."},
	"martelo_pedra": {"nome": "Martelo-Brasa", "dano": 38.0, "alcance": 2.9, "recarga": 0.6, "coleta": 3, "custo": {"madeira": 6, "pedra": 10, "brasa": 3}, "cor": Color(1.0, 0.5, 0.18), "tamanho": 1.5,
		"habilidade": "Passiva · Brasa: o golpe deixa o alvo queimando por 3 s."},
	"lanca_sal": {"nome": "Lança de Sal-Cristal", "dano": 34.0, "alcance": 3.6, "recarga": 0.35, "coleta": 4, "custo": {"madeira": 8, "sal": 8, "brasa": 4}, "cor": Color(0.95, 0.8, 0.88), "tamanho": 1.4,
		"habilidade": "Passiva · Sal na ferida: o alvo fica 30% mais lento por 1,5 s."},
	# raras: Ivo faz quando a forja dele chega ao nível 2 (depois do 1º colosso)
	"racha_nevoa": {"nome": "Machado Racha-Névoa", "dano": 48.0, "alcance": 2.6, "recarga": 0.4, "coleta": 4, "custo": {"madeira": 10, "pedra": 12, "sal": 6, "brasa": 8}, "cor": Color(0.55, 0.8, 1.0), "tamanho": 1.3,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Racha-Névoa: 25% de chance de atordoar quem leva o golpe."},
	"lanca_mare": {"nome": "Lança Maré-de-Sal", "dano": 44.0, "alcance": 3.8, "recarga": 0.4, "coleta": 4, "custo": {"madeira": 10, "sal": 12, "brasa": 8}, "cor": Color(0.45, 0.8, 1.0), "tamanho": 1.5,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Maré: cada golpe solta uma onda de sal que fere tudo numa linha à frente."},
	# lendárias: só na forja nível 3 (depois do 3º colosso). Uma o Ivo faz; as outras vêm da relíquia que cada colosso deixa
	"lamina_sino": {"nome": "Lâmina do Primeiro Sino", "dano": 60.0, "alcance": 2.8, "recarga": 0.38, "coleta": 4, "custo": {"pedra": 16, "sal": 14, "brasa": 24}, "cor": Color(1.0, 0.55, 0.15), "tamanho": 1.4,
		"raridade": "lendario", "oficina": 3, "habilidade": "Passiva · Brasa do Sino: 20% de chance de golpe crítico com o dobro do dano.", "tipo": "dano",
		"especial": {"nome": "Corte do Sino", "desc": "um corte de brasa voa 8 m à frente e fere tudo na linha (dano ×1,6).", "recarga": 12.0},
		"suprema": {"nome": "Sino Rachado", "desc": "explosão de brasa em 6 m: dano ×4 e queima."}},
	"tenaz_carapacu": {"nome": "Tenaz do Carapaçu", "dano": 54.0, "alcance": 2.7, "recarga": 0.45, "coleta": 4, "custo": {}, "cor": Color(0.35, 0.75, 0.68), "tamanho": 1.3,
		"raridade": "lendario", "chefe": "carapacu", "habilidade": "Passiva · Pinça: marca quem leva o golpe (+50% de dano de todos por 4 s).", "tipo": "suporte",
		"especial": {"nome": "Casco Partilhado", "desc": "você e os aliados a até 7 m levam 40% menos dano por 6 s.", "recarga": 16.0},
		"suprema": {"nome": "Muralha de Carapaça", "desc": "você e os aliados a até 8 m ficam intocáveis por 3 s e os Enfumados em volta vêm atrás de você."}},
	"malho_lodo": {"nome": "Malho de Lodo Seco", "dano": 64.0, "alcance": 2.9, "recarga": 0.65, "coleta": 4, "custo": {}, "cor": Color(0.5, 0.36, 0.2), "tamanho": 1.6,
		"raridade": "lendario", "chefe": "mae_lodo", "habilidade": "Passiva · Respingo: o golpe espirra lodo em brasa e fere metade em volta do alvo.", "tipo": "dano",
		"especial": {"nome": "Afundar", "desc": "pancada no chão em 4,5 m: dano ×1,4 e lentidão por 3 s.", "recarga": 12.0},
		"suprema": {"nome": "Maré de Lodo", "desc": "onda de lodo em 8 m: dano ×3 e atordoa por 2 s."}},
	"fuso_cinza": {"nome": "Fuso de Cinza", "dano": 56.0, "alcance": 3.2, "recarga": 0.38, "coleta": 3, "custo": {}, "cor": Color(0.7, 0.45, 1.0), "tamanho": 1.4,
		"raridade": "lendario", "chefe": "tecelao", "habilidade": "Passiva · Fio da vida: recupera 15% do dano causado como vida.", "tipo": "suporte",
		"especial": {"nome": "Fio Curador", "desc": "cura 25% da vida de você e dos aliados a até 8 m.", "recarga": 15.0},
		"suprema": {"nome": "Tear da Vida", "desc": "levanta os aliados caídos a até 9 m e cura 60% de todos em volta."}},
	"badalo_arauto": {"nome": "Badalo do Arauto", "dano": 58.0, "alcance": 2.8, "recarga": 0.45, "coleta": 3, "custo": {}, "cor": Color(0.95, 0.7, 0.25), "tamanho": 1.4,
		"raridade": "lendario", "chefe": "arauto", "habilidade": "Passiva · Badalada: a cada 5 golpes, um toque atordoa e fere tudo em volta.", "tipo": "suporte",
		"especial": {"nome": "Toque de Coragem", "desc": "você e os aliados a até 9 m batem 40% mais forte por 8 s.", "recarga": 16.0},
		"suprema": {"nome": "Dobre do Arauto", "desc": "atordoa por 3 s e fere (dano ×2) tudo a até 10 m."}},
	"maca_fonte": {"nome": "Maça da Fonte Morna", "dano": 50.0, "alcance": 2.7, "recarga": 0.45, "coleta": 3, "custo": {"pedra": 14, "sal": 20, "brasa": 22}, "cor": Color(0.35, 0.95, 0.75), "tamanho": 1.4,
		"raridade": "lendario", "oficina": 3, "tipo": "suporte",
		"habilidade": "Passiva · Fonte Morna: a cada 4 golpes, brota uma fonte que cura quem está nela (7 de vida/s por 5 s).",
		"especial": {"nome": "Chuva Morna", "desc": "cura 30% da vida de você e dos aliados a até 9 m e tira lentidão e confusão.", "recarga": 14.0},
		"suprema": {"nome": "Nascente", "desc": "uma fonte grande por 10 s: cura 14 de vida/s e quem está dentro leva 30% menos dano."}},
}
## Golpes que enchem a Suprema das lendárias.
const SUPREMA_GOLPES := 24
const NOME_RARIDADE := {"comum": "", "raro": "Rara", "lendario": "Lendária"}

## Armaduras. "vida" é a vida máxima base; "defesa" reduz o dano recebido.
## "oficina": nível do curtume da Nena que a libera.
const ARMORS := {
	"nenhuma": {"nome": "Roupa de viagem", "vida": 100.0, "defesa": 0.0, "custo": {}},
	"gibao_casca": {"nome": "Gibão de Casca", "vida": 140.0, "defesa": 0.0, "custo": {"madeira": 10}},
	"gibao_la": {"nome": "Gibão de Lã", "vida": 165.0, "defesa": 0.05, "custo": {"madeira": 8, "la": 4}},
	"couraca_pedra": {"nome": "Couraça de Pedra", "vida": 190.0, "defesa": 0.2, "custo": {"madeira": 6, "pedra": 14, "brasa": 4}},
	"capa_charco": {"nome": "Capa do Charco", "vida": 210.0, "defesa": 0.22, "custo": {"junco": 8, "seiva_lodo": 4, "madeira": 6}, "oficina": 2,
		"habilidade": "Lama e veneno não te atrasam."},
	"manto_sal": {"nome": "Manto de Sal", "vida": 230.0, "defesa": 0.3, "custo": {"pedra": 6, "sal": 12, "cristal_sal": 4, "brasa": 6}, "oficina": 2},
	"couraca_ferro": {"nome": "Couraça de Ferro", "vida": 250.0, "defesa": 0.33, "custo": {"ferro": 8, "couro": 4, "pedra": 6}, "oficina": 2},
	"armadura_eco": {"nome": "Armadura de Eco", "vida": 290.0, "defesa": 0.38, "custo": {"cristal_eco": 8, "ferro": 6, "ambar": 4, "brasa": 10}, "oficina": 3,
		"raridade": "raro", "habilidade": "Quem te acerta de perto fica tonto por 1 s (1 vez a cada 4 s)."},
	"carapaca": {"nome": "Armadura de Carapaça", "vida": 280.0, "defesa": 0.4, "custo": {"pedra": 10, "sal": 8, "brasa": 12}, "requer": "carapaca"},
	"couraca_brasa": {"nome": "Couraça Brasa-Viva", "vida": 260.0, "defesa": 0.35, "custo": {"pedra": 10, "obsidiana": 6, "enxofre": 4, "brasa": 16}, "oficina": 3,
		"raridade": "raro", "habilidade": "Queima quem te acerta de perto (8 de dano por golpe)."},
}

## Oficinas dos NPCs: o ferreiro Ivo (armas) e a curtidora Nena (armaduras). Índice 0 = nível 1.
const OFICINAS := {
	"ivo": [
		{"nome": "Bigorna de campanha", "custo": {}},
		{"nome": "Forja de pedra", "custo": {"madeira": 14, "pedra": 16, "brasa": 8}, "colossos": 1, "desc": "Libera as armas raras."},
		{"nome": "Forja de brasa viva", "custo": {"pedra": 24, "sal": 12, "brasa": 24}, "colossos": 3, "desc": "Libera as lendárias: a Lâmina do Primeiro Sino e as relíquias dos colossos."},
	],
	"nena": [
		{"nome": "Varal de couro", "custo": {}},
		{"nome": "Curtume", "custo": {"madeira": 14, "pedra": 6, "sal": 3}, "colossos": 1, "desc": "Libera o Manto de Sal."},
		{"nome": "Tear de sal e brasa", "custo": {"pedra": 12, "sal": 10, "brasa": 12}, "colossos": 2, "desc": "Libera a Couraça Brasa-Viva."},
	],
}

## Treino dos vigias (todos juntos). Índice 0 = nível 1.
## Modos de dificuldade (escolhidos no sino, na preparação). "memorias": multiplica as Memórias do fim
## da temporada; "brasa": brasa extra por Enfumado. "libera": Memórias juntadas para destravar.
const DIFICULDADES := {
	"brasa_fraca": {"nome": "Brasa Fraca", "vida": 0.7, "dano": 0.7, "quantidade": 0.75, "memorias": 0.75, "brasa": 0, "libera": 0,
		"desc": "Para aprender: Enfumados mais fracos e em menor número. Menos Memórias."},
	"chama_firme": {"nome": "Chama Firme", "vida": 1.0, "dano": 1.0, "quantidade": 1.0, "memorias": 1.0, "brasa": 0, "libera": 0,
		"desc": "O jogo como foi pensado."},
	"sino_rachado": {"nome": "Sino Rachado", "vida": 1.35, "dano": 1.25, "quantidade": 1.3, "memorias": 1.5, "brasa": 1, "libera": 20,
		"desc": "Enfumados e colossos mais duros e numerosos. +50% Memórias e +1 brasa por Enfumado."},
	"noite_sem_fim": {"nome": "Noite sem Fim", "vida": 1.75, "dano": 1.5, "quantidade": 1.6, "memorias": 2.2, "brasa": 2, "libera": 60,
		"desc": "Para veteranos. Tudo bem mais forte. +120% Memórias e +2 brasa por Enfumado."},
}
const DIFICULDADE_PADRAO := "chama_firme"

## Bênçãos do Sino: depois de cada colosso o grupo vota numa delas; vale até o fim da temporada.
const BENCAOS := {
	"vigor": {"nome": "Vigor do Sino", "desc": "+20% de vida máxima para todos."},
	"passo_leve": {"nome": "Passo Leve", "desc": "Todos andam 10% mais rápido."},
	"lamina_benta": {"nome": "Lâmina Benta", "desc": "+15% de dano em todos os golpes."},
	"coleta_rapida": {"nome": "Mãos de Ferreiro", "desc": "Cada golpe de coleta tira +1 material."},
	"brasa_farta": {"nome": "Brasa Farta", "desc": "Cada Enfumado deixa +1 brasa."},
	"torres_ardentes": {"nome": "Torres Ardentes", "desc": "Torres-brasa causam +30% de dano."},
	"vigias_fortes": {"nome": "Vigias Abençoados", "desc": "Vigias com +50% de vida e de dano."},
	"sino_vivo": {"nome": "Sino Vivo", "desc": "O Sino-Brasa recupera 2 de vida por segundo."},
}

## Combos entre ofícios: um ofício prepara o inimigo, outro aproveita. Quem prepara e quem bate
## precisam ser ofícios diferentes, então os combos aparecem quando o grupo mistura ofícios no coop.
## "estado": tonto_armadilha (preso na armadilha), tonto (atordoado pelo Fundidor ou Sineiro),
## marcado (funda do Batedor), sal (dentro do círculo da Curandeira).
const COMBOS := {
	"esmagar": {"nome": "Esmagar", "estado": "tonto_armadilha", "quem": "fundidor", "mult": 2.0,
		"desc": "Armadilheiro ou Caçador prende, Fundidor esmaga: dano x2."},
	"sal_na_ferida": {"nome": "Sal na Ferida", "estado": "tonto_armadilha", "quem": "curandeira", "mult": 1.5,
		"desc": "Armadilheiro ou Caçador prende, Curandeira bate: dano x1,5 e ela recupera 12 de vida."},
	"tiro_certeiro": {"nome": "Tiro Certeiro", "estado": "tonto", "quem": "batedor", "mult": 2.0,
		"desc": "Fundidor ou Sineiro atordoa, Batedor acerta: dano x2."},
	"badalada": {"nome": "Badalada", "estado": "marcado", "quem": "sineiro", "mult": 1.5,
		"desc": "Batedor marca, Sineiro bate: dano x1,5 e o eco fere quem está em volta."},
	"emboscada": {"nome": "Emboscada", "estado": "marcado", "quem": "armadilheiro", "mult": 1.75,
		"desc": "Batedor marca, Armadilheiro bate: dano x1,75."},
	"rasteira": {"nome": "Rasteira de Névoa", "estado": "sal", "quem": "andarilho", "mult": 1.75,
		"desc": "Curandeira prende no sal, Andarilho bate: dano x1,75 e derruba (atordoa)."},
	"contraponto": {"nome": "Contraponto", "estado": "tonto", "quem": "bardo", "mult": 1.5,
		"desc": "Fundidor ou Sineiro atordoa, Bardo bate: dano x1,5 e cura 6 de vida de quem está perto."},
	"abate_certo": {"nome": "Abate Certo", "estado": "sal", "quem": "cacador", "mult": 1.5,
		"desc": "Curandeira prende no sal, Caçador bate: dano x1,5 (e ainda soma o bônus de presa)."},
}
## Brasa extra para o estoque a cada combo.
const COMBO_BRASA := 1

## Eventos aleatórios: cada temporada sorteia alguns dias e noites diferentes (a partir do dia 2).
## "fase": quando pode acontecer. Noites de colosso não têm evento.
const EVENTOS := {
	"colheita": {"nome": "Colheita Farta", "fase": "dia", "desc": "Árvores e pedras rendem o dobro hoje."},
	"vento": {"nome": "Vento de Cauda", "fase": "dia", "desc": "Todos andam 20% mais rápido hoje."},
	"caravana": {"nome": "Caravana Fora de Hora", "fase": "dia", "desc": "Tobias Quatro-Pés chegou hoje, com contrato novo."},
	"mare": {"nome": "Maré de Névoa", "fase": "noite", "desc": "Metade a mais de Enfumados, mas cada um deixa +1 brasa."},
	"lua_cinza": {"nome": "Lua de Cinza", "fase": "noite", "desc": "Enfumados com +30% de vida, mas a noite é 25% mais curta."},
	"calmaria": {"nome": "Calmaria", "fase": "noite", "desc": "A névoa está mansa: metade dos Enfumados esta noite."},
	# raro: sorteado à parte, com chance pequena (CHANCE_EVENTO_RARO), a partir da noite 4
	"chuva_brasa": {"nome": "Chuva de Brasas", "fase": "noite", "raro": true, "desc": "Evento raro! Estrelas de brasa caem do céu. Saia dos círculos vermelhos e pegue os cristais que elas deixam (+4 brasa cada). Os Enfumados também se queimam."},
}
const CHANCE_EVENTO_RARO := 0.07
const EVENTO_RARO_DESDE := 4
const CHANCE_EVENTO_DIA := 0.45
const CHANCE_EVENTO_NOITE := 0.35

const TREINO_VIGIAS := [
	{"nome": "Recrutas", "vida": 140.0, "dano": 14.0, "custo": {}},
	{"nome": "Veteranos", "vida": 220.0, "dano": 22.0, "custo": {"madeira": 10, "pedra": 10, "brasa": 6}, "desc": "Elmo, ombreiras e escudo de ferro."},
	{"nome": "Guarda do Sino", "vida": 320.0, "dano": 32.0, "custo": {"pedra": 14, "sal": 6, "brasa": 12}, "desc": "Lança de brasa e capa vermelha; curam mais rápido no posto."},
]

## Itens do Baú da Partida (escolhidos na preparação, antes do Dia 1).
## "memorias": quantas Memórias a conta precisa ter juntado para o item aparecer.
const ITENS_INICIAIS := {
	"lenha": {"nome": "Feixe de lenha", "desc": "+12 madeira", "estoque": {"madeira": 12}, "memorias": 0},
	"pedras": {"nome": "Saco de pedras", "desc": "+10 pedra", "estoque": {"pedra": 10}, "memorias": 0},
	"brasas": {"nome": "Brasas guardadas", "desc": "+6 brasa", "estoque": {"brasa": 6}, "memorias": 0},
	"machado": {"nome": "Machado de Pedra", "desc": "começa com ele na mão", "arma": "machado_pedra", "memorias": 0},
	"gibao": {"nome": "Gibão de Casca", "desc": "começa vestindo", "armadura": "gibao_casca", "memorias": 0},
	"sal": {"nome": "Cristais de sal", "desc": "+5 sal-cristal", "estoque": {"sal": 5}, "memorias": 15},
	"muralha": {"nome": "Pedras de cantaria", "desc": "a muralha já começa de pedra (nível 2)", "muralha": 2, "memorias": 35},
	"braseiro": {"nome": "Braseiro cheio", "desc": "+15 brasa", "estoque": {"brasa": 15}, "memorias": 55},
	"lanca": {"nome": "Lança de Sal-Cristal", "desc": "começa com ela na mão", "arma": "lanca_sal", "memorias": 70},
	"manto": {"nome": "Manto de Sal", "desc": "começa vestindo", "armadura": "manto_sal", "memorias": 100},
}
## Quantos itens dá para levar: 2, e 3 depois de 30 Memórias juntadas.
const ITENS_MEMORIAS_3 := 30

## Personalização (Espelho d'Água, na preparação). Ficam salvas na conta.
const PELES := {
	"adventurer": "Viajante",
	"criminal-masculine": "Contrabandista",
	"skater-feminine": "Mensageira",
	"skater-masculine": "Mensageiro",
	"cyborg-feminine": "Funileira",
}
## Tons de roupa grátis; Cobre e Cinza de Sino vêm das Memórias (ver save.gd).
const TINTAS := {
	"": {"nome": "Natural", "cor": Color(1, 1, 1)},
	"musgo": {"nome": "Musgo", "cor": Color(0.55, 0.75, 0.5)},
	"anil": {"nome": "Anil", "cor": Color(0.55, 0.65, 0.95)},
	"vinho": {"nome": "Vinho", "cor": Color(0.85, 0.45, 0.5)},
	"areia": {"nome": "Areia", "cor": Color(0.95, 0.85, 0.6)},
}

## Cosméticos da Loja de Vaurel: só enfeite, nunca poder. Pagos com Lascas de Sino (ganhas em toda temporada)
## e alguns pedem um título de renome (nível em Save.RENOME). "brilho" > 0 faz a peça brilhar.
const CAPAS := {
	"capa_la": {"nome": "Capa de Lã Crua", "cor": Color(0.78, 0.7, 0.58), "preco": 20, "renome": 1, "brilho": 0.0},
	"capa_musgo": {"nome": "Capa de Musgo", "cor": Color(0.32, 0.5, 0.3), "preco": 35, "renome": 1, "brilho": 0.0},
	"capa_sal": {"nome": "Capa das Salinas", "cor": Color(0.92, 0.88, 0.95), "preco": 50, "renome": 2, "brilho": 0.0},
	"capa_vinho": {"nome": "Capa de Vinho", "cor": Color(0.5, 0.12, 0.16), "preco": 60, "renome": 2, "brilho": 0.0},
	"capa_nevoa": {"nome": "Capa da Névoa Funda", "cor": Color(0.3, 0.33, 0.55), "preco": 90, "renome": 3, "brilho": 0.6},
	"capa_brasa": {"nome": "Capa Brasa-Viva", "cor": Color(0.85, 0.3, 0.1), "preco": 140, "renome": 4, "brilho": 1.6},
	"capa_lenda": {"nome": "Manto da Lenda", "cor": Color(1.0, 0.78, 0.3), "preco": 220, "renome": 5, "brilho": 1.2},
}
const PINTURAS := {
	"pintura_carvao": {"nome": "Pintura de Carvão", "cor": Color(0.16, 0.15, 0.16), "preco": 25, "renome": 1, "brilho": 0.0},
	"pintura_cobre": {"nome": "Pintura de Cobre", "cor": Color(0.8, 0.45, 0.22), "preco": 40, "renome": 2, "brilho": 0.0},
	"pintura_gelo": {"nome": "Pintura de Gelo-Azul", "cor": Color(0.55, 0.85, 1.0), "preco": 80, "renome": 3, "brilho": 1.0},
	"pintura_brasa": {"nome": "Pintura de Brasa", "cor": Color(1.0, 0.45, 0.12), "preco": 120, "renome": 4, "brilho": 1.6},
	"pintura_ouro": {"nome": "Pintura de Ouro do Sino", "cor": Color(1.0, 0.82, 0.35), "preco": 200, "renome": 5, "brilho": 1.2},
}

## Muralha da vila: custo para chegar a cada nível (índice 0 = nível 1, já pronto) e do conserto.
const MURALHA := [
	{"nome": "Paliçada", "custo": {}},
	{"nome": "Muralha de pedra", "custo": {"madeira": 10, "pedra": 20}},
	{"nome": "Muralha de pedra-brasa", "custo": {"pedra": 24, "sal": 6, "brasa": 12}},
]
const CONSERTO_MURALHA := {"madeira": 8}
## Vida dos muros que os jogadores erguem, por nível da muralha da vila.
const VIDA_MURO_NIVEL := [1.0, 1.6, 2.3]

## Torres-brasa da vila (todas juntas). Índice 0 = nível 1. "colossos": quantos precisam ter caído.
const TORRES := [
	{"nome": "Torre-brasa", "custo": {}, "dano": 1.0, "vida": 1.0, "alcance": 1.0, "queima": 2.0},
	{"nome": "Torre de pedra", "custo": {"pedra": 40, "madeira": 20, "brasa": 8}, "colossos": 1, "dano": 1.5, "vida": 1.7, "alcance": 1.15, "queima": 2.0,
		"desc": "+50% de dano, +70% de vida e alcance maior."},
	{"nome": "Torre brasa-viva", "custo": {"pedra": 60, "madeira": 30, "sal": 8, "brasa": 20}, "colossos": 2, "dano": 2.1, "vida": 2.4, "alcance": 1.3, "queima": 4.0,
		"desc": "Dano dobrado, vida bem maior, alcance ainda maior e queima por mais tempo."},
]
## Serraria e Pedreira (todas juntas): o nível 2 rende mais e mais rápido. Gasta o que elas produzem.
const PRODUTORAS_NIVEL := [
	{"nome": "Bancada simples", "custo": {}, "qtd": 3, "intervalo": 25.0},
	{"nome": "Bancada de mestre", "custo": {"madeira": 90, "pedra": 90}, "qtd": 5, "intervalo": 20.0,
		"desc": "Serraria e Pedreira rendem 5 a cada 20 s (antes 3 a cada 25 s)."},
]

## Níveis do Sino-Brasa. O índice 0 é o nível 1 (inicial).
const BELL_LEVELS := [
	{"vida": 600.0, "custo": {}, "desc": ""},
	{"vida": 900.0, "custo": {"pedra": 10, "brasa": 8}, "desc": "Vida 900 e o sino se recupera por completo."},
	{"vida": 1300.0, "custo": {"pedra": 15, "sal": 8, "brasa": 15}, "desc": "Vida 1300 e um pulso de brasa fere Enfumados perto do sino."},
]

const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"attack": [KEY_SPACE, KEY_J],
	"interact": [KEY_E],
	"skill": [KEY_Q],
	"build_wall": [KEY_B],
	"build_tower": [KEY_T],
	"build_trap": [KEY_G],
	"build_serraria": [KEY_Z],
	"build_pedreira": [KEY_X],
	"dash": [KEY_SHIFT],
	"montar": [KEY_F],
	"emote_1": [KEY_1],
	"emote_2": [KEY_2],
	"emote_3": [KEY_3],
	"emote_4": [KEY_4],
	"ping": [KEY_V],
	"bestiario": [KEY_L],
	"ajuda": [KEY_H],
	"restart": [KEY_R],
	"arma_especial": [KEY_C],
	"arma_suprema": [KEY_TAB],
	"modo_foto": [KEY_P],
}

## Controle de videogame: [ação, botão] e [ação, eixo, direção].
const JOY_BUTTONS := [
	["attack", JOY_BUTTON_A], ["interact", JOY_BUTTON_X], ["skill", JOY_BUTTON_Y],
	["build_wall", JOY_BUTTON_RIGHT_SHOULDER], ["build_tower", JOY_BUTTON_LEFT_SHOULDER],
	["build_trap", JOY_BUTTON_B], ["pause", JOY_BUTTON_START], ["bestiario", JOY_BUTTON_BACK],
	["build_serraria", JOY_BUTTON_LEFT_STICK], ["build_pedreira", JOY_BUTTON_RIGHT_STICK],
	["ping", JOY_BUTTON_DPAD_UP], ["emote_2", JOY_BUTTON_DPAD_DOWN],
	["arma_especial", JOY_BUTTON_DPAD_RIGHT], ["arma_suprema", JOY_BUTTON_DPAD_LEFT],
]
const JOY_AXES := [
	["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0],
	["dash", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["montar", JOY_AXIS_TRIGGER_LEFT, 1.0],
]

## Ações que dá para trocar de tecla no menu Controles, com o nome que aparece lá.
const NOMES_ACOES := [
	["move_up", "Andar para cima"], ["move_down", "Andar para baixo"], ["move_left", "Andar para a esquerda"], ["move_right", "Andar para a direita"],
	["attack", "Atacar"], ["interact", "Falar e interagir"], ["skill", "Habilidade"], ["dash", "Rolar"], ["montar", "Montar"],
	["build_wall", "Erguer muro"], ["build_tower", "Erguer torre-brasa"], ["build_trap", "Armadilha"],
	["build_serraria", "Erguer serraria"], ["build_pedreira", "Erguer pedreira"],
	["arma_especial", "Especial da arma lendária"], ["arma_suprema", "Suprema da arma lendária"],
	["ping", "Marcar no mapa"], ["bestiario", "Bestiário"], ["modo_foto", "Modo foto"], ["ajuda", "Mostrar controles"],
	["emote_1", "Emote 1"], ["emote_2", "Emote 2"], ["emote_3", "Emote 3"], ["emote_4", "Emote 4"],
]
## Nome dos botões do controle (padrão Xbox).
const JOY_NOMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
## Tamanhos do texto e da interface (%).
const TAMANHOS_TEXTO := [100, 115, 130, 150]

const CONFIG_PATH := "user://opcoes.cfg"

var stock: Dictionary = START_STOCK.duplicate()
## Fragmentos do Sino-Mãe recuperados dos colossos nesta temporada (4 reforjam o sino).
var fragments := 0
## Recompensas dos colossos: "carapaca" (armadura), "resina" (torres mais fortes), "gancho" (rolamento mais longo e mais frequente).
var unlocks := {}
## Opções do jogador, salvas em disco.
var settings := {"volume": 80, "musica": 80, "tela_cheia": false, "tremor": true, "numeros": true, "tudo_liberado": false, "placas_sempre": false, "visual": true, "pos": true, "ultimo_ip": "127.0.0.1",
	"texto": 100, "teclas": {}}
## true quando o último toque veio do controle (os avisos mostram os botões dele).
var usando_controle := false
## Ação esperando a tecla nova no menu Controles ("" = nenhuma) e o que fazer depois.
var capturando := ""
var _depois_captura: Callable = Callable()
## Quando true, o próximo carregamento da cena pula o menu principal (usado ao reiniciar).
var skip_title := false
## Semana do Desafio que a próxima temporada vai jogar ("" = temporada normal). Sobrevive ao recarregar a cena.
var desafio_semana := ""


func _ready() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in ACTIONS[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", click)
	var meio := InputEventMouseButton.new()
	meio.button_index = MOUSE_BUTTON_MIDDLE
	InputMap.action_add_event("ping", meio)
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause", esc)
	for row in JOY_BUTTONS:
		var jb := InputEventJoypadButton.new()
		jb.button_index = row[1]
		InputMap.action_add_event(row[0], jb)
	for row in JOY_AXES:
		var ja := InputEventJoypadMotion.new()
		ja.axis = row[1]
		ja.axis_value = row[2]
		InputMap.action_add_event(row[0], ja)
	load_settings()
	_aplicar_teclas()
	apply_settings()


## Tecla principal (física) de uma ação, ou 0.
func tecla_principal(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return int(ev.physical_keycode)
	return 0


## Nome da tecla (ou do botão do controle, se é ele que está em uso) de uma ação, para os avisos.
func tecla(action: String) -> String:
	if usando_controle:
		for ev in InputMap.action_get_events(action):
			if ev is InputEventJoypadButton and JOY_NOMES.has(ev.button_index):
				return JOY_NOMES[ev.button_index]
			if ev is InputEventJoypadMotion and ev.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
				return "LT" if ev.axis == JOY_AXIS_TRIGGER_LEFT else "RT"
	var k := tecla_principal(action)
	if k == 0:
		return "?"
	return nome_da_tecla(k)


static func nome_da_tecla(k: int) -> String:
	var nomes := {KEY_SPACE: "Espaço", KEY_SHIFT: "Shift", KEY_UP: "↑", KEY_DOWN: "↓", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_TAB: "Tab", KEY_CTRL: "Ctrl", KEY_ALT: "Alt"}
	if nomes.has(k):
		return nomes[k]
	return OS.get_keycode_string(k)


## Troca a tecla principal de uma ação. Se outra ação usava essa tecla, ela fica com a tecla antiga (troca).
func remapear(action: String, nova: int, salvar: bool = true) -> void:
	var antiga := tecla_principal(action)
	if antiga == nova:
		return
	for outra in ACTIONS:
		if outra != action and tecla_principal(outra) == nova:
			_trocar_principal(outra, antiga)
			settings["teclas"][outra] = antiga
	_trocar_principal(action, nova)
	settings["teclas"][action] = nova
	if salvar:
		save_settings()


func _trocar_principal(action: String, nova: int) -> void:
	var eventos := InputMap.action_get_events(action)
	var trocou := false
	for ev in eventos:
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
			if not trocou:
				trocou = true
				if nova != 0:
					var novo := InputEventKey.new()
					novo.physical_keycode = nova
					InputMap.action_add_event(action, novo)
			else:
				# as teclas extras (setas) voltam depois da principal, se não forem a nova
				if int(ev.physical_keycode) != nova:
					InputMap.action_add_event(action, ev)
	if not trocou and nova != 0:
		var ev2 := InputEventKey.new()
		ev2.physical_keycode = nova
		InputMap.action_add_event(action, ev2)


func _aplicar_teclas() -> void:
	var t = settings.get("teclas", {})
	if not t is Dictionary:
		settings["teclas"] = {}
		return
	for action in t:
		if ACTIONS.has(action):
			_trocar_principal(action, int(t[action]))


## Volta todas as teclas ao padrão.
func restaurar_teclas() -> void:
	for action in ACTIONS:
		_trocar_principal(action, int(ACTIONS[action][0]))
	settings["teclas"] = {}
	save_settings()


## Espera a próxima tecla para `action` (Esc cancela) e chama `depois`.
func capturar(action: String, depois: Callable) -> void:
	capturando = action
	_depois_captura = depois


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		usando_controle = true
	elif event is InputEventKey or event is InputEventMouseButton:
		usando_controle = false
	if capturando != "" and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var a := capturando
		capturando = ""
		if event.physical_keycode != KEY_ESCAPE:
			remapear(a, int(event.physical_keycode))
		if _depois_captura.is_valid():
			_depois_captura.call_deferred()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	for k in settings:
		settings[k] = cfg.get_value("opcoes", k, settings[k])
	# o visual estilizado vale para a partida inteira: só muda ao reiniciar o jogo
	preload("res://scripts/visual.gd").ligado = bool(settings.get("visual", true))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	for k in settings:
		cfg.set_value("opcoes", k, settings[k])
	cfg.save(CONFIG_PATH)


func apply_settings() -> void:
	var vol := int(settings["volume"])
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, vol <= 0)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(vol, 1) / 100.0))
	var mus := AudioServer.get_bus_index("Musica")
	if mus >= 0:
		var vm := int(settings.get("musica", 80))
		AudioServer.set_bus_mute(mus, vm <= 0)
		AudioServer.set_bus_volume_db(mus, linear_to_db(maxf(vm, 1) / 100.0))
	var tam := int(settings.get("texto", 100))
	if not tam in TAMANHOS_TEXTO:
		tam = 100
		settings["texto"] = 100
	if is_inside_tree():
		get_tree().root.content_scale_factor = tam / 100.0
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(settings["tela_cheia"]) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


func reset() -> void:
	stock = START_STOCK.duplicate()
	fragments = 0
	unlocks = {}
	stock_changed.emit()


func add(kind: String, amount: int) -> void:
	stock[kind] = int(stock.get(kind, 0)) + amount
	stock_changed.emit()


func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if int(stock.get(k, 0)) < int(cost[k]):
			return false
	return true


func pay_cost(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for k in cost:
		stock[k] = int(stock.get(k, 0)) - int(cost[k])
	stock_changed.emit()
	return true


func cost_str(cost: Dictionary) -> String:
	if cost.is_empty():
		return "grátis"
	var parts: PackedStringArray = []
	for k in cost:
		parts.append("%d %s" % [cost[k], NOMES_ESTOQUE.get(k, k)])
	return ", ".join(parts)


func cost_text(item: String) -> String:
	return cost_str(COSTS[item])
