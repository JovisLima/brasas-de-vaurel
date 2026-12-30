## Autoload "Game": controles, estoque da vila e tabelas de dados (ofícios, receitas, melhorias).
extends Node

const IdiomaScript = preload("res://scripts/idioma.gd")

signal stock_changed

const START_STOCK := {"madeira": 0, "pedra": 0, "sal": 0, "brasa": 0, "peixe": 0, "enguia": 0, "escama": 0, "fio": 0, "cinza": 0, "gelo": 0, "enxofre": 0}
## Nome por extenso de cada coisa do estoque (para custos e avisos).
const NOMES_ESTOQUE := {"escama": "escama de geada", "fio": "fio de brasa", "cinza": "cinza-viva", "gelo": "gelo",
	"la": "lã de carneiro", "ambar": "âmbar",
	"couro": "couro", "cristal_eco": "cristal de eco", "ferro": "minério de ferro", "obsidiana": "obsidiana",
	"enxofre": "enxofre", "cristal_sal": "cristal de sal", "pele_neve": "pele de neve", "junco": "junco",
	"seiva_lodo": "seiva de lodo", "carne": "carne de caça",
	"mun_fogo": "munições de fogo", "mun_gelo": "munições de gelo", "mun_agua": "munições de água",
	"mun_raio": "munições de raio", "mun_terra": "munições de terra", "mun_sombra": "munições de sombra"}
## O que muda de nome conforme o bicho que largou ("carne de lobo"): só no aviso de quem pega, na mochila é uma coisa só.
const DO_BICHO := {"carne": "carne", "couro": "couro", "pele_neve": "pele"}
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
## A chance de cada golpe num recurso soltar também o material de lá cresce com o perigo da terra: perigo.gd MATERIAL.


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
## Golpes de mãos nuas numa árvore ou pedra para sair 1 material.
const GOLPES_MAOS := 3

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
	"serraria": {"nome": "Serraria", "recurso": "madeira", "qtd": 3, "intervalo": 40.0, "sino": 2},
	"pedreira": {"nome": "Pedreira", "recurso": "pedra", "qtd": 3, "intervalo": 40.0, "sino": 3},
}

## Ofícios (classes). "desc" é a passiva e "habilidade" a primeira habilidade [nome, o que faz]; a segunda é o nó "q2"
## da árvore (progressao.gd). "vida" multiplica a vida máxima; "recarga" é o tempo da primeira habilidade.
## "arma": a arma da classe. Ela é sempre a primária: ninguém a perde nem a troca, e melhora sozinha com a forja do Ivo
## (dano_da_arma). Qualquer outra arma que se ganhe vai para a secundária (scripts/armas_de_classe.gd).
## "modelo" (opcional): corpo emprestado de outra classe quando não há personagem criado.
const OFICIOS := {
	"baluarte": {
		"nome": "Baluarte",
		"papel": "Espada e escudo",
		"desc": "Leva 20% menos dano pela frente.",
		"habilidade": ["Investida de Escudo", "Avança com o escudo na frente, atropelando e atordoando quem estiver no caminho."],
		"vida": 1.15,
		"vel": 1.0,
		"recarga": 9.0,
		"cor": Color(0.42, 0.6, 0.72),
		"arma": "espada_vigia",
		"modelo": "fundidor",
	},
	"fundidor": {
		"nome": "Fundidor",
		"papel": "Linha de frente",
		"desc": "Tem 25% mais vida.",
		"habilidade": ["Onda de Choque", "Golpeia o chão: fere e atordoa os Enfumados por perto."],
		"vida": 1.25,
		"vel": 1.0,
		"recarga": 12.0,
		"cor": Color(0.75, 0.35, 0.2),
		"arma": "marreta_fornalha",
	},
	"batedor": {
		"nome": "Batedor",
		"papel": "Ataque à distância",
		"desc": "Anda 15% mais rápido.",
		"habilidade": ["Pedra de Funda", "Acerta o Enfumado mais perto à sua frente e o marca: ele leva 50% mais dano."],
		"vida": 0.9,
		"vel": 1.15,
		"recarga": 4.0,
		"cor": Color(0.85, 0.75, 0.3),
		"arma": "funda_batedor",
	},
	"curandeira": {
		"nome": "Curandeira-de-Sal",
		"papel": "Suporte",
		"desc": "Recupera vida devagar.",
		"habilidade": ["Círculo de Sal", "Cura quem está dentro dele e fere e empurra os Enfumados."],
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 20.0,
		"cor": Color(0.9, 0.88, 0.95),
		"arma": "cetro_sal",
	},
	"andarilho": {
		"nome": "Andarilho",
		"papel": "Exploração",
		"desc": "Anda 20% mais rápido.",
		"habilidade": ["Corrida na Névoa", "Por 3 segundos corre ainda mais e passa por cima da névoa sem cair."],
		"vida": 0.9,
		"vel": 1.2,
		"recarga": 10.0,
		"cor": Color(0.4, 0.6, 0.85),
		"arma": "bastao_andarilho",
	},
	"sineiro": {
		"nome": "Sineiro",
		"papel": "Suporte ofensivo",
		"desc": "Dá força a quem luta por perto, inclusive às torres.",
		"habilidade": ["Sino de Mão", "Por 8 segundos você e as torres por perto causam 40% mais dano, e os Enfumados em volta ficam tontos."],
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 26.0,
		"cor": Color(0.95, 0.6, 0.2),
		"arma": "maca_sino",
	},
	"armadilheiro": {
		"nome": "Armadilheiro",
		"papel": "Defesa da vila",
		"desc": "Ergue torres pela metade do custo e monta armadilhas de espinhos.",
		"habilidade": ["Armadilha Pronta", "Põe uma armadilha de graça na sua frente."],
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 12.0,
		"cor": Color(0.3, 0.55, 0.3),
		"arma": "machado_gancho",
	},
	"bardo": {
		"nome": "Bardo",
		"papel": "Suporte do grupo",
		"desc": "Quem anda perto de você bate 10% mais forte.",
		"habilidade": ["Canção de Vaurel", "Por 10 segundos o grupo em volta corre 15% mais, leva 15% menos dano e recupera vida."],
		"vida": 1.0,
		"vel": 1.0,
		"recarga": 24.0,
		"cor": Color(0.7, 0.45, 0.85),
		"arma": "harpa_bardo",
	},
	"cacador": {
		"nome": "Caçador",
		"papel": "Armadilhas de caça",
		"desc": "Causa 30% mais dano em Enfumados presos ou tontos.",
		"habilidade": ["Laço", "Arma um laço na sua frente (até 3 ao mesmo tempo): quem pisa fica preso e marcado."],
		"vida": 0.95,
		"vel": 1.05,
		"recarga": 7.0,
		"cor": Color(0.55, 0.4, 0.25),
		"arma": "arco_caca",
	},
	"mago": {
		"nome": "Mago",
		"papel": "Magia à distância",
		"desc": "Fogo, gelo e raio fazem efeito 50% mais rápido.",
		"habilidade": ["Roda dos Elementos", "Solta um poder por vez: Bola de Fogo, Fileira de Gelo e Relâmpago em Cadeia. O cajado atira no elemento do próximo; com outra arma na mão, os poderes saem mais fracos."],
		"vida": 0.85,
		"vel": 1.0,
		"recarga": 6.0,
		"cor": Color(0.5, 0.44, 0.88),
		"arma": "cajado_aprendiz",
		"modelo": "curandeira",
	},
}

## Armas feitas na forja. "coleta" é quanto material cada golpe tira de árvores e rochas. "elemento": o que a arma
## causa (scripts/elementos.gd: fogo, gelo, agua, raio, terra ou sombra); toda arma tem um, só as mãos nuas não.
const WEAPONS := {
	## Começo da partida: sem ferramenta. Bate fraco e, em árvore ou pedra, leva GOLPES_MAOS golpes para tirar 1 material.
	## "oculta": não aparece na forja.
	"maos": {"nome": "Mãos nuas", "dano": 8.0, "alcance": 1.7, "recarga": 0.42, "coleta": 0, "custo": {}, "cor": Color(0.85, 0.7, 0.55), "tamanho": 1.0, "oculta": true,
		"habilidade": "Passiva · Sem ferramenta: 3 golpes numa árvore ou pedra para tirar 1 material. Pegue galhos e pedrinhas do chão ({interact})."},
	# armas de classe: uma por classe (OFICIOS "arma"), só dela. O dano e a coleta daqui são os da forja nível 1
	"espada_vigia": {"nome": "Espada de Vigia", "dano": 20.0, "alcance": 2.3, "recarga": 0.38, "coleta": 1, "custo": {}, "cor": Color(0.72, 0.76, 0.82), "tamanho": 1.0, "elemento": "terra",
		"habilidade": "Passiva · Fio de Vigia: 10% de chance de golpe crítico com o dobro do dano."},
	"marreta_fornalha": {"elemento": "fogo", "nome": "Marreta da Fornalha", "dano": 27.0, "alcance": 2.7, "recarga": 0.56, "coleta": 1, "custo": {}, "cor": Color(1.0, 0.46, 0.16), "tamanho": 1.5,
		"habilidade": "Passiva · Fornalha: a cada 3 golpes que acertam, o alvo pega fogo por 3 s. Quem já está queimando leva 25% mais dano."},
	"funda_batedor": {"elemento": "terra", "nome": "Funda do Batedor", "dano": 14.0, "alcance": 11.0, "recarga": 0.46, "coleta": 1, "custo": {}, "cor": Color(0.85, 0.72, 0.4), "tamanho": 1.0,
		"habilidade": "Passiva · Ricochete: as pedras acertam a até 11 m. A cada 3 que acertam, uma quica em até 2 inimigos por perto com metade do dano."},
	"cetro_sal": {"elemento": "gelo", "nome": "Cetro de Sal", "dano": 18.0, "alcance": 2.5, "recarga": 0.4, "coleta": 1, "custo": {}, "cor": Color(0.96, 0.78, 0.82), "tamanho": 1.2,
		"habilidade": "Passiva · Sal que cura: a cada 4 golpes que acertam, você e o aliado mais ferido a até 9 m recuperam 4% da vida."},
	"bastao_andarilho": {"elemento": "agua", "nome": "Bastão do Andarilho", "dano": 17.0, "alcance": 3.1, "recarga": 0.36, "coleta": 1, "custo": {}, "cor": Color(0.55, 0.72, 0.95), "tamanho": 1.4,
		"habilidade": "Passiva · Pé na estrada: cada golpe que acerta te deixa 12% mais rápido por 2,5 s."},
	"maca_sino": {"elemento": "raio", "nome": "Maça-Sino", "dano": 21.0, "alcance": 2.6, "recarga": 0.46, "coleta": 1, "custo": {}, "cor": Color(0.98, 0.74, 0.3), "tamanho": 1.3,
		"habilidade": "Passiva · Ressonância: a cada 4 golpes que acertam, o sino toca, atordoa por 0,7 s quem está a até 3 m e adianta suas habilidades em 1 s."},
	"machado_gancho": {"elemento": "terra", "nome": "Machado-Gancho", "dano": 19.0, "alcance": 2.4, "recarga": 0.4, "coleta": 2, "custo": {}, "cor": Color(0.55, 0.68, 0.4), "tamanho": 1.0,
		"habilidade": "Passiva · Terreno armado: a cada 4 golpes que acertam, estacas brotam em volta do alvo, ferem e prendem por 1 s."},
	"harpa_bardo": {"elemento": "raio", "nome": "Harpa de Vaurel", "dano": 14.0, "alcance": 10.5, "recarga": 0.48, "coleta": 1, "custo": {}, "cor": Color(0.86, 0.62, 1.0), "tamanho": 1.0,
		"habilidade": "Passiva · Nota viva: as notas acertam a até 10 m. A cada 5 que acertam, você e quem está a até 7 m recuperam 3% da vida."},
	"arco_caca": {"elemento": "terra", "nome": "Arco de Caça", "dano": 16.0, "alcance": 11.5, "recarga": 0.52, "coleta": 1, "custo": {}, "cor": Color(0.62, 0.72, 0.36), "tamanho": 1.3,
		"habilidade": "Passiva · Primeira flecha: acerta a até 11 m e fere 50% mais quem ainda está com quase toda a vida."},
	"machado_madeira": {"elemento": "terra", "nome": "Machado de Madeira", "dano": 20.0, "alcance": 2.4, "recarga": 0.4, "coleta": 2, "custo": {"madeira": 5, "pedra": 3}, "cor": Color(0.6, 0.45, 0.3), "tamanho": 1.0,
		"habilidade": "Passiva · Mão leve: golpes 10% mais rápidos."},
	"machado_pedra": {"elemento": "terra", "nome": "Machado de Pedra", "dano": 28.0, "alcance": 2.4, "recarga": 0.4, "coleta": 3, "custo": {"madeira": 8, "pedra": 6}, "cor": Color(0.62, 0.63, 0.67), "tamanho": 1.15,
		"habilidade": "Passiva · Fio firme: 12% de chance de derrubar o alvo por um instante."},
	"martelo_pedra": {"elemento": "fogo", "nome": "Martelo-Brasa", "dano": 38.0, "alcance": 2.9, "recarga": 0.6, "coleta": 3, "custo": {"madeira": 6, "pedra": 10, "brasa": 3}, "cor": Color(1.0, 0.5, 0.18), "tamanho": 1.5,
		"habilidade": "Passiva · Brasa: o golpe deixa o alvo queimando por 3 s."},
	"lanca_sal": {"elemento": "gelo", "nome": "Lança de Sal-Cristal", "dano": 34.0, "alcance": 3.6, "recarga": 0.35, "coleta": 4, "custo": {"madeira": 8, "sal": 8, "brasa": 4}, "cor": Color(0.95, 0.8, 0.88), "tamanho": 1.4,
		"habilidade": "Passiva · Sal na ferida: o alvo fica 30% mais lento por 1,5 s."},
	# raras: Ivo faz quando a forja dele chega ao nível 2 (depois do 1º colosso)
	"racha_nevoa": {"elemento": "raio", "nome": "Machado Racha-Névoa", "dano": 48.0, "alcance": 2.6, "recarga": 0.4, "coleta": 4, "custo": {"madeira": 10, "pedra": 12, "sal": 6, "brasa": 8}, "cor": Color(0.55, 0.8, 1.0), "tamanho": 1.3,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Racha-Névoa: 25% de chance de atordoar quem leva o golpe."},
	"lanca_mare": {"elemento": "agua", "nome": "Lança Maré-de-Sal", "dano": 44.0, "alcance": 3.8, "recarga": 0.4, "coleta": 4, "custo": {"madeira": 10, "sal": 12, "brasa": 8}, "cor": Color(0.45, 0.8, 1.0), "tamanho": 1.5,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Maré: cada golpe que acerta solta uma onda de sal que fere tudo numa linha à frente."},
	"espada_sal": {"nome": "Espada de Sal-Cristal", "dano": 46.0, "alcance": 2.6, "recarga": 0.38, "coleta": 3, "custo": {"madeira": 6, "pedra": 10, "sal": 10, "brasa": 8}, "cor": Color(0.72, 0.9, 1.0), "tamanho": 1.2, "elemento": "gelo",
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Corte de Sal: a cada 4 golpes que acertam, estilhaços de sal ferem e atrasam quem está em volta do alvo."},
	# cajados: o golpe é um dardo do elemento (tiro.gd). Na mão do Mago, o elemento é o da vez da Roda (mago.gd)
	"cajado_aprendiz": {"elemento": "fogo", "nome": "Cajado de Aprendiz", "dano": 15.0, "alcance": 11.0, "recarga": 0.5, "coleta": 1, "custo": {}, "cor": Color(1.0, 0.55, 0.2), "tamanho": 1.3,
		"habilidade": "Passiva · Dardo de magia: os golpes acertam a até 11 m. Na mão do Mago, eles mudam de elemento junto com a Roda."},
	"cajado_triade": {"elemento": "raio", "nome": "Cajado da Tríade", "dano": 34.0, "alcance": 11.5, "recarga": 0.5, "coleta": 3, "custo": {"madeira": 12, "pedra": 4, "sal": 10, "brasa": 8}, "cor": Color(0.7, 0.82, 1.0), "tamanho": 1.4,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Tríade: a cada 3 golpes que acertam, uma centelha pula para outro inimigo a até 6 m, com 60% do dano."},
	# lendárias: só na forja nível 3 (depois do 3º fragmento do Sino). Uma o Ivo faz; as outras vêm da relíquia que cada colosso deixa
	"lamina_sino": {"elemento": "fogo", "nome": "Lâmina do Primeiro Sino", "dano": 60.0, "alcance": 2.8, "recarga": 0.38, "coleta": 4, "custo": {"pedra": 16, "sal": 14, "brasa": 24}, "cor": Color(1.0, 0.55, 0.15), "tamanho": 1.4,
		"raridade": "lendario", "oficina": 3, "habilidade": "Passiva · Brasa do Sino: 20% de chance de golpe crítico com o dobro do dano.", "tipo": "dano",
		"especial": {"nome": "Corte do Sino", "desc": "um corte de brasa voa 8 m à frente e fere tudo na linha (dano ×1,6).", "recarga": 12.0},
		"suprema": {"nome": "Sino Rachado", "desc": "explosão de brasa em 6 m: dano ×4 e queima.", "recarga": 30.0}},
	"tenaz_carapacu": {"elemento": "gelo", "nome": "Tenaz do Carapaçu", "dano": 54.0, "alcance": 2.7, "recarga": 0.45, "coleta": 4, "custo": {}, "cor": Color(0.35, 0.75, 0.68), "tamanho": 1.3,
		"raridade": "lendario", "chefe": "carapacu", "habilidade": "Passiva · Pinça: marca quem leva o golpe (+50% de dano de todos por 4 s).", "tipo": "suporte",
		"especial": {"nome": "Casco Partilhado", "desc": "você e os aliados a até 7 m levam 40% menos dano por 6 s.", "recarga": 22.0},
		"suprema": {"nome": "Muralha de Carapaça", "desc": "você e os aliados a até 8 m ficam intocáveis por 3 s e os Enfumados em volta vêm atrás de você.", "recarga": 60.0}},
	"malho_lodo": {"elemento": "terra", "nome": "Malho de Lodo Seco", "dano": 64.0, "alcance": 2.9, "recarga": 0.65, "coleta": 4, "custo": {}, "cor": Color(0.5, 0.36, 0.2), "tamanho": 1.6,
		"raridade": "lendario", "chefe": "mae_lodo", "habilidade": "Passiva · Respingo: o golpe espirra lodo em brasa e fere metade em volta do alvo.", "tipo": "dano",
		"especial": {"nome": "Afundar", "desc": "pancada no chão em 4,5 m: dano ×1,4 e lentidão por 3 s.", "recarga": 12.0},
		"suprema": {"nome": "Maré de Lodo", "desc": "onda de lodo em 8 m: dano ×3 e atordoa por 2 s.", "recarga": 35.0}},
	"fuso_cinza": {"elemento": "sombra", "nome": "Fuso de Cinza", "dano": 56.0, "alcance": 3.2, "recarga": 0.38, "coleta": 3, "custo": {}, "cor": Color(0.7, 0.45, 1.0), "tamanho": 1.4,
		"raridade": "lendario", "chefe": "tecelao", "habilidade": "Passiva · Fio da vida: recupera 15% do dano causado como vida.", "tipo": "suporte",
		"especial": {"nome": "Fio Curador", "desc": "cura 25% da vida de você e dos aliados a até 8 m.", "recarga": 22.0},
		"suprema": {"nome": "Tear da Vida", "desc": "levanta os aliados caídos a até 9 m e cura 60% de todos em volta.", "recarga": 60.0}},
	"badalo_arauto": {"elemento": "raio", "nome": "Badalo do Arauto", "dano": 58.0, "alcance": 2.8, "recarga": 0.45, "coleta": 3, "custo": {}, "cor": Color(0.95, 0.7, 0.25), "tamanho": 1.4,
		"raridade": "lendario", "chefe": "arauto", "habilidade": "Passiva · Badalada: a cada 5 golpes que acertam, um toque atordoa e fere tudo em volta.", "tipo": "suporte",
		"especial": {"nome": "Toque de Coragem", "desc": "você e os aliados a até 9 m batem 40% mais forte por 8 s.", "recarga": 26.0},
		"suprema": {"nome": "Dobre do Arauto", "desc": "atordoa por 3 s e fere (dano ×2) tudo a até 10 m.", "recarga": 45.0}},
	"maca_fonte": {"elemento": "agua", "nome": "Maça da Fonte Morna", "dano": 50.0, "alcance": 2.7, "recarga": 0.45, "coleta": 3, "custo": {"pedra": 14, "sal": 20, "brasa": 22}, "cor": Color(0.35, 0.95, 0.75), "tamanho": 1.4,
		"raridade": "lendario", "oficina": 3, "tipo": "suporte",
		"habilidade": "Passiva · Fonte Morna: a cada 4 golpes que acertam, brota uma fonte que cura quem está nela (7 de vida/s por 5 s).",
		"especial": {"nome": "Chuva Morna", "desc": "cura 30% da vida de você e dos aliados a até 9 m e tira lentidão e confusão.", "recarga": 22.0},
		"suprema": {"nome": "Nascente", "desc": "uma fonte grande por 10 s: cura 14 de vida/s e quem está dentro leva 30% menos dano.", "recarga": 45.0}},
	# magia profana (scripts/magia_profana.gd): Especial e Suprema são um orbe que voa e explode (hab_arma.gd)
	"cetro_brasa_negra": {"elemento": "sombra", "nome": "Cetro de Brasa Negra", "dano": 54.0, "alcance": 3.2, "recarga": 0.4, "coleta": 3, "custo": {"pedra": 14, "sal": 16, "brasa": 26}, "cor": Color(0.6, 0.3, 0.88), "tamanho": 1.4,
		"raridade": "lendario", "oficina": 3, "tipo": "dano",
		"habilidade": "Passiva · Brasa Negra: golpes que acertam deixam o alvo queimando em roxo por 2 s.",
		"especial": {"nome": "Orbe Profano", "desc": "um orbe de brasa negra voa 16 m à frente e explode no primeiro inimigo: dano ×2,2 em 3 m.", "recarga": 10.0},
		"suprema": {"nome": "Eclipse Profano", "desc": "um orbe enorme voa à frente e explode: dano ×4,5 em 4,5 m. Quem morre se desfaz em cinza.", "recarga": 30.0}},
	# uma por elemento, cada uma de um tipo que as outras não têm (scripts/armas_elementais.gd: passivas e habilidades)
	"montante_caldeira": {"elemento": "fogo", "nome": "Montante da Caldeira", "dano": 58.0, "alcance": 3.1, "recarga": 0.58, "coleta": 3, "custo": {"madeira": 8, "pedra": 18, "brasa": 14}, "cor": Color(1.0, 0.42, 0.12), "tamanho": 1.6,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Caldeira: a cada 3 golpes que acertam, a lava transborda no alvo, fere em volta e deixa queimando."},
	"punhos_rocha": {"elemento": "terra", "nome": "Punhos de Rocha-Viva", "dano": 40.0, "alcance": 2.0, "recarga": 0.34, "coleta": 4, "custo": {"pedra": 26, "sal": 4, "brasa": 8}, "cor": Color(0.85, 0.62, 0.32), "tamanho": 1.2,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Casca de Pedra: a cada 4 socos que acertam, você leva 30% menos dano por 4 s."},
	"foice_nevoa": {"elemento": "sombra", "nome": "Foice da Névoa", "dano": 47.0, "alcance": 3.4, "recarga": 0.44, "coleta": 3, "custo": {"madeira": 14, "pedra": 8, "sal": 8, "brasa": 8}, "cor": Color(0.62, 0.36, 0.95), "tamanho": 1.5,
		"raridade": "raro", "oficina": 2, "habilidade": "Passiva · Ceifa: +50% de dano em quem está com menos de 35% da vida. Quem cai pela foice te devolve 6 de vida."},
	"ancora_mare": {"elemento": "agua", "nome": "Âncora da Maré Funda", "dano": 62.0, "alcance": 2.9, "recarga": 0.6, "coleta": 4, "custo": {"madeira": 12, "pedra": 20, "sal": 16, "brasa": 22}, "cor": Color(0.25, 0.75, 0.88), "tamanho": 1.6,
		"raridade": "lendario", "oficina": 3, "tipo": "dano",
		"habilidade": "Passiva · Peso da Maré: a cada 4 golpes que acertam, a maré puxa para perto quem está a até 5 m e deixa mais lento por 2 s.",
		"especial": {"nome": "Arrastão", "desc": "arremessa a âncora 10 m à frente e puxa de volta quem ela pegou: dano ×1,8 e atordoa por 1 s.", "recarga": 11.0},
		"suprema": {"nome": "Maré Funda", "desc": "um redemoinho de 8 m prende e puxa por 2,5 s; no fim a onda quebra e atordoa: dano ×4,5 ao todo.", "recarga": 40.0}},
	"presas_eco": {"elemento": "raio", "nome": "Presas do Eco", "dano": 46.0, "alcance": 2.5, "recarga": 0.3, "coleta": 3, "custo": {}, "cor": Color(0.55, 0.75, 1.0), "tamanho": 1.2,
		"raridade": "lendario", "chefe": "eco", "tipo": "dano",
		"habilidade": "Passiva · Eco: cada golpe que acerta ecoa em raio e fere até 2 inimigos por perto com 35% do dano; sozinho, o alvo leva mais 20%.",
		"especial": {"nome": "Passo do Eco", "desc": "atravessa 7 m num relâmpago e corta tudo no caminho: dano ×2. O eco repete o corte logo depois, com metade.", "recarga": 12.0},
		"suprema": {"nome": "Coro de Trovões", "desc": "seis ecos seus golpeiam em 7 m à volta: dano ×5 ao todo.", "recarga": 35.0}},
	"arco_sentinela": {"elemento": "gelo", "nome": "Arco da Sentinela", "dano": 50.0, "alcance": 11.5, "recarga": 0.52, "coleta": 3, "custo": {}, "cor": Color(0.5, 0.85, 1.0), "tamanho": 1.4,
		"raridade": "lendario", "chefe": "sentinela", "tipo": "dano",
		"habilidade": "Passiva · Vigília: a flecha fere mais quanto mais longe o alvo (até +40% a 12 m) e deixa mais lento por 1 s.",
		"especial": {"nome": "Flecha da Sentinela", "desc": "uma flecha enorme de gelo atravessa 16 m e estoura no fim: dano ×2,2, congela por 1,5 s.", "recarga": 11.0},
		"suprema": {"nome": "Chuva de Vigília", "desc": "flechas de gelo caem por 3 s em 6 m, onde está o inimigo da mira: dano ×4,5 ao todo.", "recarga": 30.0}},
}
## Golpes que enchem a Suprema das lendárias. Ela sai com os golpes juntos e a recarga dela ("recarga") no fim.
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
		{"nome": "Forja de brasa viva", "custo": {"pedra": 24, "sal": 12, "brasa": 24}, "colossos": 3, "desc": "Libera as lendárias: a Lâmina do Primeiro Sino, a Maça da Fonte Morna, o Cetro de Brasa Negra, a Âncora da Maré Funda e as relíquias dos colossos."},
	],
	"nena": [
		{"nome": "Varal de couro", "custo": {}},
		{"nome": "Curtume", "custo": {"madeira": 14, "pedra": 6, "sal": 3}, "colossos": 1, "desc": "Libera o Manto de Sal, a Couraça de Ferro e a Capa do Charco."},
		{"nome": "Tear de sal e brasa", "custo": {"pedra": 12, "sal": 10, "brasa": 12}, "colossos": 2, "desc": "Libera a Armadura de Eco e a Couraça Brasa-Viva (esta com a receita da Caravana)."},
	],
}

## Treino dos vigias (todos juntos). Índice 0 = nível 1.
## Modos de dificuldade (escolhidos no lobby). "xp": multiplica o XP do personagem;
## "brasa": brasa extra por Enfumado. "libera": renome (soma dos níveis dos ofícios) para destravar.
## "essencia": chance de o colosso deixar essência para quem já tem o pet dele; "prova": a prova final do pet vale aqui (mascotes.gd).
const DIFICULDADES := {
	"brasa_fraca": {"nome": "Brasa Fraca", "vida": 0.7, "dano": 0.7, "quantidade": 0.75, "xp": 0.75, "brasa": 0, "libera": 0, "essencia": 0.33,
		"desc": "Para aprender: Enfumados mais fracos e em menor número. Menos XP."},
	"chama_firme": {"nome": "Chama Firme", "vida": 1.0, "dano": 1.0, "quantidade": 1.0, "xp": 1.0, "brasa": 0, "libera": 0, "essencia": 0.33,
		"desc": "O jogo como foi pensado."},
	"sino_rachado": {"nome": "Sino Rachado", "vida": 1.35, "dano": 1.25, "quantidade": 1.3, "xp": 1.5, "brasa": 1, "libera": 6, "essencia": 0.4, "prova": true,
		"desc": "Enfumados e colossos mais duros e numerosos. +50% de XP e +1 brasa por Enfumado."},
	"noite_sem_fim": {"nome": "Noite sem Fim", "vida": 1.5, "dano": 1.5, "quantidade": 1.35, "xp": 2.2, "brasa": 2, "libera": 18, "essencia": 0.5, "prova": true,
		"desc": "Para veteranos. Tudo bem mais forte. +120% de XP e +2 brasa por Enfumado."},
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
		"desc": "Baluarte, Fundidor, Sineiro ou Mago atordoa, Batedor acerta: dano x2."},
	"badalada": {"nome": "Badalada", "estado": "marcado", "quem": "sineiro", "mult": 1.5,
		"desc": "Batedor marca, Sineiro bate: dano x1,5 e o eco fere quem está em volta."},
	"emboscada": {"nome": "Emboscada", "estado": "marcado", "quem": "armadilheiro", "mult": 1.75,
		"desc": "Batedor marca, Armadilheiro bate: dano x1,75."},
	"rasteira": {"nome": "Rasteira de Névoa", "estado": "sal", "quem": "andarilho", "mult": 1.75,
		"desc": "Curandeira prende no sal, Andarilho bate: dano x1,75 e derruba (atordoa)."},
	"contraponto": {"nome": "Contraponto", "estado": "tonto", "quem": "bardo", "mult": 1.5,
		"desc": "Baluarte, Fundidor, Sineiro ou Mago atordoa, Bardo bate: dano x1,5 e cura 6 de vida de quem está perto."},
	"quebra_guarda": {"nome": "Quebra-Guarda", "estado": "marcado", "quem": "baluarte", "mult": 1.5,
		"desc": "Batedor ou Caçador marca, Baluarte bate: dano x1,5."},
	"abate_certo": {"nome": "Abate Certo", "estado": "sal", "quem": "cacador", "mult": 1.5,
		"desc": "Curandeira prende no sal, Caçador bate: dano x1,5 (e ainda soma o bônus de presa)."},
	"para_raios": {"nome": "Para-Raios", "estado": "tonto", "quem": "mago", "mult": 1.5,
		"desc": "Baluarte, Fundidor ou Sineiro atordoa, Mago acerta: dano x1,5."},
}
## Brasa extra para o estoque a cada combo.
const COMBO_BRASA := 1

## Eventos aleatórios: cada temporada sorteia alguns dias e noites diferentes (a partir do dia 2).
## "fase": quando pode acontecer. Noites de colosso não têm evento.
const EVENTOS := {
	"colheita": {"nome": "Colheita Farta", "fase": "dia", "desc": "Árvores e pedras rendem o dobro hoje."},
	"vento": {"nome": "Vento de Cauda", "fase": "dia", "desc": "Todos andam 20% mais rápido hoje."},
	"caravana": {"nome": "Caravana Fora de Hora", "fase": "dia", "desc": "Tobias Quatro-Pés vem hoje, com contrato novo."},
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
	{"nome": "Recruta", "vida": 140.0, "dano": 14.0, "custo": {}},
	{"nome": "Veterano", "vida": 220.0, "dano": 22.0, "custo": {"madeira": 4, "pedra": 4, "brasa": 3}, "desc": "Elmo, ombreiras e escudo de ferro. De dia vai até a ponte e volta, batendo no que achar."},
	{"nome": "Guarda do Sino", "vida": 320.0, "dano": 32.0, "custo": {"pedra": 6, "sal": 3, "brasa": 5}, "desc": "Lança de brasa e capa vermelha; cura mais rápido no posto. De dia ronda os muros por fora e, de noite, vai atrás dos Cuspidores mesmo quando são muitos."},
]

## Bagagem: o que dá para levar para a partida (o anfitrião escolhe no lobby).
## "renome": renome (soma dos níveis dos ofícios) para o item aparecer.
const ITENS_INICIAIS := {
	"lenha": {"nome": "Feixe de lenha", "desc": "+12 madeira", "estoque": {"madeira": 12}, "renome": 0},
	"pedras": {"nome": "Saco de pedras", "desc": "+10 pedra", "estoque": {"pedra": 10}, "renome": 0},
	"brasas": {"nome": "Brasas guardadas", "desc": "+6 brasa", "estoque": {"brasa": 6}, "renome": 0},
	"machado": {"nome": "Machado de Pedra", "desc": "começa com ele na secundária", "arma": "machado_pedra", "renome": 0},
	"gibao": {"nome": "Gibão de Casca", "desc": "começa vestindo", "armadura": "gibao_casca", "renome": 0},
	"sal": {"nome": "Cristais de sal", "desc": "+5 sal-cristal", "estoque": {"sal": 5}, "renome": 4},
	"muralha": {"nome": "Pedras de cantaria", "desc": "a muralha já começa de pedra (nível 2)", "muralha": 2, "renome": 9},
	"braseiro": {"nome": "Braseiro cheio", "desc": "+15 brasa", "estoque": {"brasa": 15}, "renome": 14},
	"lanca": {"nome": "Lança de Sal-Cristal", "desc": "começa com ela na secundária", "arma": "lanca_sal", "renome": 18},
	"manto": {"nome": "Manto de Sal", "desc": "começa vestindo", "armadura": "manto_sal", "renome": 25},
}
## Quantos itens dá para levar: 2, e 3 a partir de renome 8.
const ITENS_RENOME_3 := 8

## Personalização (aba Personagem do lobby). Ficam salvas na conta.
const PELES := {
	"adventurer": "Viajante",
	"criminal-masculine": "Contrabandista",
	"skater-feminine": "Mensageira",
	"skater-masculine": "Mensageiro",
	"cyborg-feminine": "Funileira",
}
## Tons de roupa grátis; Cobre e Cinza de Sino vêm do renome (ver save.gd).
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
## Conserto de uma torre quase no chão, por nível dela; ferida pela metade custa a metade (main.custo_conserto_torre).
const CONSERTO_TORRE := {"pedra": 4, "madeira": 2}
## Portões: cada um sobe sozinho (V perto dele). A vida de cada nível está em muralha.gd (VIDA_PORTAO).
const PORTOES := [
	{"nome": "Portão de madeira", "custo": {}},
	{"nome": "Portão de ferro", "custo": {"madeira": 10, "pedra": 16, "brasa": 4}, "desc": "Cintas de ferro e pontas: vida 850 (antes 480)."},
	{"nome": "Portão de brasa", "custo": {"pedra": 20, "sal": 5, "brasa": 10}, "colossos": 1, "desc": "Ferro com veios de brasa: vida 1300 e 15% menos dano."},
]
## Vida dos muros que os jogadores erguem, por nível da muralha da vila.
const VIDA_MURO_NIVEL := [1.0, 1.6, 2.3]

## "dano_sem_fim": o dano na dificuldade Noite sem Fim, se for outro (pedido de 29/12: 14, 22 e 32 por tiro; nela, 18, 27 e 38).
## O alcance do nível 2 passa de onde os Cuspidores param para atirar no portão (até 17,4 m da torre de lá; tests/alcance_torres).
## Torres-brasa: cada torre sobe sozinha (V perto dela). Índice 0 = nível 1. "colossos": quantos precisam ter caído.
const TORRES := [
	{"nome": "Torre-brasa", "custo": {}, "dano": 0.78, "dano_sem_fim": 1.0, "vida": 1.0, "alcance": 1.0, "queima": 2.0, "municao": 60},
	{"nome": "Torre de pedra", "custo": {"pedra": 16, "madeira": 8, "brasa": 4}, "colossos": 1, "dano": 1.22, "dano_sem_fim": 1.5, "vida": 1.7, "alcance": 1.4, "queima": 2.0, "municao": 80,
		"desc": "+50% de dano, +70% de vida, alcance de 18 m (antes 13 m) e lugar para 80 tiros de elemento."},
	{"nome": "Torre brasa-viva", "custo": {"pedra": 24, "madeira": 12, "sal": 4, "brasa": 8, "enxofre": 3}, "colossos": 2, "dano": 1.78, "dano_sem_fim": 2.1, "vida": 2.4, "alcance": 1.55, "queima": 4.0, "municao": 100,
		"desc": "Dano e vida bem maiores, alcance de 20 m (antes 18 m), lugar para 100 tiros de elemento e queima por mais tempo. O enxofre vem da chuva de cinzas e do Campo de Cinzas."},
]
## Serraria e Pedreira (todas juntas): o nível 2 rende mais e mais rápido. Gasta o que elas produzem.
const PRODUTORAS_NIVEL := [
	{"nome": "Bancada simples", "custo": {}, "qtd": 3, "intervalo": 40.0},
	{"nome": "Bancada de mestre", "custo": {"madeira": 90, "pedra": 90}, "qtd": 5, "intervalo": 32.0,
		"desc": "Serraria e Pedreira rendem 5 a cada 32 s (antes 3 a cada 40 s)."},
]

## Níveis do Sino-Brasa. O índice 0 é o nível 1 (inicial).
const BELL_LEVELS := [
	{"vida": 600.0, "custo": {}, "desc": ""},
	{"vida": 900.0, "custo": {"pedra": 10, "brasa": 8, "cinza": 2}, "desc": "Vida 900, o sino se recupera por completo e o Frasco de Brasa ganha +1 carga."},
	{"vida": 1300.0, "custo": {"pedra": 15, "sal": 8, "brasa": 15, "cinza": 3}, "desc": "Vida 1300, um pulso de brasa fere Enfumados perto do sino e o Frasco de Brasa ganha +1 carga."},
]

## Teclas e botões do mouse de cada ação; o primeiro é o principal (o que aparece nos avisos e no menu Controles).
## Número positivo = tecla física; negativo = botão do mouse (-MOUSE_BUTTON_RIGHT é o botão direito).
const ACTIONS := {
	"move_up": [KEY_W, KEY_UP],
	"move_down": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	# combo da arma (segurar repete) e ataque pesado (segurar carrega)
	"attack": [-MOUSE_BUTTON_LEFT, KEY_SPACE, KEY_J],
	"ataque_pesado": [-MOUSE_BUTTON_RIGHT, KEY_U],
	"trocar_arma": [KEY_TAB],
	"interact": [KEY_F],
	"skill": [KEY_E],
	"skill2": [KEY_R],
	"arvore": [KEY_K],
	"frasco": [KEY_CTRL],
	"build_wall": [KEY_B],
	"build_tower": [KEY_T],
	"build_trap": [KEY_G],
	"dash": [KEY_SHIFT],
	"montar": [KEY_X],
	"buscar": [KEY_Z],
	# longe do 1 e do 2, que são da arma lendária: um dedo a mais no meio da luta não vira emote
	"emote_1": [KEY_5],
	"emote_2": [KEY_6],
	"emote_3": [KEY_7],
	"emote_4": [KEY_8],
	"ping": [KEY_N, -MOUSE_BUTTON_MIDDLE],
	"melhorar": [KEY_V],
	"inventario": [KEY_I],
	"retorno": [KEY_Y],
	"bestiario": [KEY_L],
	"ajuda": [KEY_H],
	"ver_tudo": [KEY_ALT],
	"restart": [KEY_ENTER, KEY_KP_ENTER],
	"mapa": [KEY_M],
	"arma_especial": [KEY_1],
	"arma_suprema": [KEY_2],
	# só o Bardo: o acorde C da harpa (para as outras classes o botão do meio marca no mapa)
	"acorde": [-MOUSE_BUTTON_MIDDLE],
	"modo_foto": [KEY_P],
}
## Muda quando o padrão das teclas muda de lugar: as trocas salvas antes disso são refeitas (_migrar_teclas).
const VERSAO_CONTROLES := 3
## Ações que mudaram de tecla em cada versão. 2 (26/12): E e R, Tab troca a arma, F interage. 3 (30/12): combo no botão
## esquerdo, pesado no direito, arma lendária no 1 e no 2, emotes do 5 ao 8.
const TECLAS_MUDADAS := {
	2: ["attack", "ataque_pesado", "trocar_arma", "interact", "skill", "skill2", "montar", "arma_especial", "arma_suprema"],
	3: ["attack", "ataque_pesado", "arma_especial", "arma_suprema", "emote_1", "emote_2", "emote_3", "emote_4"],
}

## Controle de videogame: [ação, botão] e [ação, eixo, direção].
const JOY_BUTTONS := [
	["attack", JOY_BUTTON_A], ["interact", JOY_BUTTON_X], ["skill", JOY_BUTTON_Y],
	["build_wall", JOY_BUTTON_RIGHT_SHOULDER], ["build_tower", JOY_BUTTON_LEFT_SHOULDER],
	# o B é a armadilha do Armadilheiro e o acorde do Bardo: cada um só vale para a própria classe
	["build_trap", JOY_BUTTON_B], ["acorde", JOY_BUTTON_B], ["pause", JOY_BUTTON_START], ["skill2", JOY_BUTTON_BACK],
	["ping", JOY_BUTTON_DPAD_UP], ["frasco", JOY_BUTTON_DPAD_DOWN],
	["arma_especial", JOY_BUTTON_DPAD_RIGHT], ["arma_suprema", JOY_BUTTON_DPAD_LEFT],
	["restart", JOY_BUTTON_START], ["efeitos", JOY_BUTTON_RIGHT_STICK],
	# no controle o ataque pesado é segurar o A (player.gd), como o golpe carregado de antes
	["trocar_arma", JOY_BUTTON_LEFT_STICK],
	# nos menus: a Godot não liga nenhum botão do controle a confirmar e a voltar, e nada se escolhia com ele
	["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B],
]
## O controle não tem botão para tudo: com LB ou RB segurado, estes valem outra ação até soltar.
## [ação, o que se segura, botão]. O A e o B, de lutar, ficam de fora: quem ergue uma torre no meio da briga não abre nada.
const JOY_COMBOS := [
	["melhorar", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_X], ["arvore", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_Y],
	["mapa", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_UP], ["retorno", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_DOWN],
	["bestiario", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_LEFT], ["inventario", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_DPAD_RIGHT],
	["ajuda", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_BACK], ["modo_foto", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_START],
	["emote_1", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_UP], ["emote_2", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_RIGHT],
	["emote_3", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_DOWN], ["emote_4", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_DPAD_LEFT],
	["ver_melhorias", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_STICK], ["ver_eventos", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_RIGHT_STICK],
	["ver_tudo", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_BACK], ["buscar", JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_LEFT_STICK],
	["zoom_mais", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_X], ["zoom_menos", JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_Y],
]
## Por isso LB e RB erguem torre e muro no toque, ao soltar: segurados, ou usados numa combinação, não erguem nada.
const JOY_TOQUES := {JOY_BUTTON_LEFT_SHOULDER: "build_tower", JOY_BUTTON_RIGHT_SHOULDER: "build_wall"}
const JOY_TOQUE_MS := 500
const JOY_AXES := [
	["move_left", JOY_AXIS_LEFT_X, -1.0], ["move_right", JOY_AXIS_LEFT_X, 1.0],
	["move_up", JOY_AXIS_LEFT_Y, -1.0], ["move_down", JOY_AXIS_LEFT_Y, 1.0],
	["dash", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["montar", JOY_AXIS_TRIGGER_LEFT, 1.0],
	# analógico direito: mira do golpe
	["mira_esq", JOY_AXIS_RIGHT_X, -1.0], ["mira_dir", JOY_AXIS_RIGHT_X, 1.0],
	["mira_cima", JOY_AXIS_RIGHT_Y, -1.0], ["mira_baixo", JOY_AXIS_RIGHT_Y, 1.0],
]

## Ações que dá para trocar de tecla no menu Controles, com o nome que aparece lá.
const NOMES_ACOES := [
	["move_up", "Andar para cima"], ["move_down", "Andar para baixo"], ["move_left", "Andar para a esquerda"], ["move_right", "Andar para a direita"],
	["attack", "Combo da arma"], ["ataque_pesado", "Ataque pesado"], ["trocar_arma", "Trocar de arma"], ["interact", "Falar e interagir"], ["skill", "Habilidade"], ["skill2", "Segunda habilidade"], ["acorde", "Acorde da harpa (Bardo)"], ["frasco", "Frasco de Brasa (cura)"], ["arvore", "Árvore de habilidades"], ["dash", "Rolar"], ["montar", "Montar"], ["buscar", "Mandar o pet ao Baú da Vila"],
	["build_wall", "Erguer muro"], ["build_tower", "Erguer torre-brasa"], ["build_trap", "Armadilha"],
	["arma_especial", "Especial da arma lendária"], ["arma_suprema", "Suprema da arma lendária"],
	["melhorar", "Melhorar (torre, portão, vigia, NPC)"], ["inventario", "Inventário"], ["retorno", "Voltar para a vila (emergência)"],
	["ping", "Marcar no mapa"], ["mapa", "Minimapa perto/longe"], ["bestiario", "Bestiário"], ["modo_foto", "Modo foto"], ["ajuda", "Mostrar controles"], ["ver_tudo", "Ver tudo na tela (segure)"],
	["emote_1", "Emote 1"], ["emote_2", "Emote 2"], ["emote_3", "Emote 3"], ["emote_4", "Emote 4"],
]
## Nome dos botões do controle (padrão Xbox).
const JOY_NOMES := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_START: "Start", JOY_BUTTON_BACK: "Select",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "↑", JOY_BUTTON_DPAD_DOWN: "↓", JOY_BUTTON_DPAD_LEFT: "←", JOY_BUTTON_DPAD_RIGHT: "→",
}
## Teclas dos menus e das cenas, que não se trocam: [no teclado, no controle]. Servem para `tecla` e `com_teclas`.
const TECLAS_FIXAS := {"ui_accept": ["Enter", "A"], "ui_cancel": ["Esc", "B"], "avancar": ["Espaço", "A"],
	"escolher": ["Setas ou mouse", "Direcional"], "abas": ["Q e E", "LB e RB"], "rolar": ["PgUp e PgDn", "Analógico direito"], "clicar": ["Clique", "Aperte A"],
	"qualquer": ["Clique ou aperte qualquer tecla", "Aperte qualquer botão"]}
## Nome dos botões do mouse nos avisos e no menu Controles (os números são do MouseButton da Godot).
const MOUSE_NOMES := {MOUSE_BUTTON_LEFT: "Botão esquerdo", MOUSE_BUTTON_RIGHT: "Botão direito", MOUSE_BUTTON_MIDDLE: "Botão do meio",
	MOUSE_BUTTON_XBUTTON1: "Botão lateral 1", MOUSE_BUTTON_XBUTTON2: "Botão lateral 2"}
const MOUSE_CURTOS := {MOUSE_BUTTON_LEFT: "Esq.", MOUSE_BUTTON_RIGHT: "Dir.", MOUSE_BUTTON_MIDDLE: "Meio",
	MOUSE_BUTTON_XBUTTON1: "Lat. 1", MOUSE_BUTTON_XBUTTON2: "Lat. 2"}
## Tamanhos do texto e da interface (%).
const TAMANHOS_TEXTO := [100, 115, 130, 150]

const CONFIG_PATH := "user://opcoes.cfg"

var stock: Dictionary = START_STOCK.duplicate()
## Fragmentos do Sino-Mãe recuperados dos colossos nesta temporada (4 reforjam o sino).
var fragments := 0
## Recompensas dos colossos: "carapaca" (armadura), "resina" (torres mais fortes), "gancho" (rolamento mais longo e mais frequente).
var unlocks := {}
## Opções do jogador, salvas em disco.
var settings := {"volume": 80, "musica": 80, "tela_cheia": false, "tremor": true, "numeros": true, "tudo_liberado": false, "placas_sempre": false, "hud_completa": false, "visual": true, "pos": true, "ultimo_ip": "127.0.0.1",
	"texto": 100, "teclas": {}, "controles_versao": 1, "brilho": 100, "brilho_noite": 100,
	"qualidade": "", "fsr": "auto", "fps_max": 0, "vsync": true, "mostrar_fps": false, "idioma": "pt", "enviar_erros": false}
## Limites de FPS nas Opções > Gráficos (0 = sem limite). 30 ajuda PCs fracos a manter o ritmo estável.
const LIMITES_FPS := [0, 30, 60, 90, 120, 144]
## Relatório de erros e contador de FPS (scripts/diagnostico.gd).
var diagnostico: Node
## Conquistas e situação na Steam (scripts/loja_steam.gd); não faz nada sem a Steam.
var steam: Node
## Brilho da tela inteira e brilho só da noite (e da Fenda), em %, nas Opções.
const BRILHOS_TELA := [80, 90, 100, 110, 120, 130]
const BRILHOS_NOITE := [50, 75, 100, 125, 150, 200]
## O nome das teclas na tela mudou: trocou de teclado para controle (ou o contrário), ou de tecla nas Opções.
signal teclas_mudaram
## true quando o último toque veio do controle (os avisos mostram os botões dele).
var usando_controle := false:
	set(sim):
		if usando_controle != sim:
			usando_controle = sim
			teclas_mudaram.emit()
## LB e RB apertados agora, na ordem, e quando cada um desceu (some daqui quando vira combinação).
var _joy_segurados: Array = []
var _joy_desceu := {}
## Ação esperando a tecla nova no menu Controles ("" = nenhuma) e o que fazer depois.
var capturando := ""
var _depois_captura: Callable = Callable()
## O jogo tem duas cenas: o lobby (a tela de antes da partida) e a partida (scripts/main.gd).
const CENA_LOBBY := "res://scenes/lobby.tscn"
const CENA_PARTIDA := "res://scenes/main.tscn"
## A partida que o lobby mandou montar ({} = nenhuma, e a cena da partida volta para o lobby): "tipo" ("nova",
## "continuar", "desafio" ou "convidado"), "id", "semente", "dificuldade", "itens" (a Bagagem) e "dados" (o
## salvamento, para continuar).
var partida := {}
## Recado para mostrar assim que o lobby abrir (a sala fechou, a partida foi salva...).
var recado_lobby := ""
## O fim da temporada que o lobby abre assim que montar ({} = nenhum). Ver queda_sino.gd e diario.mostrar_no_lobby.
var fim_no_lobby := {}
## A próxima tela de carregar é só o clarão do Sino-Brasa, que some para mostrar o que vier.
var clarao := false
## Semana do Desafio que a próxima temporada vai jogar ("" = temporada normal). Sobrevive ao recarregar a cena.
var desafio_semana := ""


## Antes de tudo: o tamanho das texturas dos modelos tem de estar decidido quando o primeiro modelo carregar.
func _init() -> void:
	load_settings()
	var q: GDScript = load("res://scripts/qualidade.gd")
	q.TexturasLeves.ligar(q.textura_de(settings))


func _exit_tree() -> void:
	IdiomaScript.desligar()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # o menu pausa o jogo, e a tela "Nova tecla" ficava sem ouvir tecla nenhuma
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for codigo in ACTIONS[action]:
			InputMap.action_add_event(action, _evento(codigo))
	if not InputMap.has_action("pause"):
		InputMap.add_action("pause")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	InputMap.action_add_event("pause", esc)
	# só no controle: com o mouse, basta passar por cima dos ícones
	for acao in ["efeitos", "ver_melhorias", "ver_eventos"]:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
	for row in JOY_BUTTONS:
		if not JOY_TOQUES.has(row[1]):
			InputMap.action_add_event(row[0], _botao_joy(row[1]))
	# roda do mouse: aproxima e afasta a câmera
	for z in [["zoom_mais", MOUSE_BUTTON_WHEEL_UP], ["zoom_menos", MOUSE_BUTTON_WHEEL_DOWN]]:
		if not InputMap.has_action(z[0]):
			InputMap.add_action(z[0])
		var roda := InputEventMouseButton.new()
		roda.button_index = z[1]
		InputMap.action_add_event(z[0], roda)
	for row in JOY_AXES:
		if not InputMap.has_action(row[0]):
			InputMap.add_action(row[0], 0.3)
		var ja := InputEventJoypadMotion.new()
		ja.device = -1  # qualquer controle ligado, não só o primeiro
		ja.axis = row[1]
		ja.axis_value = row[2]
		InputMap.action_add_event(row[0], ja)
	load_settings()
	_migrar_teclas()
	_aplicar_teclas()
	apply_settings()
	diagnostico = preload("res://scripts/diagnostico.gd").new()
	diagnostico.name = "Diagnostico"
	add_child(diagnostico)
	steam = preload("res://scripts/loja_steam.gd").new()
	steam.name = "Steam"
	add_child(steam)


## Evento de um código de ACTIONS (tecla física ou, se negativo, botão do mouse).
static func _evento(codigo: int) -> InputEvent:
	if codigo < 0:
		var b := InputEventMouseButton.new()
		b.button_index = -codigo as MouseButton
		return b
	var k := InputEventKey.new()
	k.physical_keycode = codigo as Key
	return k


## Código (o mesmo de ACTIONS) de um evento de teclado ou mouse; 0 para os outros.
static func _codigo(ev: InputEvent) -> int:
	if ev is InputEventKey:
		return int(ev.physical_keycode)
	if ev is InputEventMouseButton:
		return -int(ev.button_index)
	return 0


## Tecla física (ou botão do mouse, negativo) principal de uma ação, ou 0.
func tecla_principal(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if _codigo(ev) != 0:
			return _codigo(ev)
	return 0


## Nome da tecla (ou do botão do controle, se é ele que está em uso) de uma ação, para os avisos.
func tecla(action: String) -> String:
	if usando_controle:
		var b := botao_do_controle(action)
		if b != "":
			return b
	if TECLAS_FIXAS.has(action):
		return TECLAS_FIXAS[action][0]
	var k := tecla_principal(action)
	if k == 0:
		return "?"
	return nome_da_tecla(k)


## O mesmo nome, curto, para os espaços das habilidades: "Meio" em vez de "Botão do meio", "LB+Y" em vez de "LB + Y".
func tecla_curta(action: String) -> String:
	if not usando_controle:
		var k := tecla_principal(action)
		if MOUSE_CURTOS.has(-k):
			return MOUSE_CURTOS[-k]
	return tecla(action).replace(" + ", "+")


## Como a ação sai no controle ("X", "LB + X", "RT"), ou "" se ela não existe nele.
func botao_do_controle(action: String) -> String:
	for row in JOY_BUTTONS:
		if row[0] == action:
			return JOY_NOMES[row[1]]
	for row in JOY_COMBOS:
		if row[0] == action:
			return "%s + %s" % [JOY_NOMES[row[1]], JOY_NOMES[row[2]]]
	for row in JOY_AXES:
		if row[0] == action:
			return {JOY_AXIS_TRIGGER_LEFT: "LT", JOY_AXIS_TRIGGER_RIGHT: "RT", JOY_AXIS_LEFT_X: "Analógico esquerdo", JOY_AXIS_LEFT_Y: "Analógico esquerdo"}.get(row[1], "Analógico direito")
	if action == "ataque_pesado":
		return "Segurar %s" % botao_do_controle("attack")
	return TECLAS_FIXAS[action][1] if TECLAS_FIXAS.has(action) else ""


## Os quatro emotes de uma vez: "1/2/3/4", ou o que se segura no controle.
func teclas_dos_emotes() -> String:
	if usando_controle:
		return "%s + direcional" % botao_do_controle("emote_1").get_slice(" + ", 0)
	return "%s/%s/%s/%s" % [tecla("emote_1"), tecla("emote_2"), tecla("emote_3"), tecla("emote_4")]


## Troca cada "{ação}" do texto pela tecla ou botão que ela tem agora. Quem faz isso é a tela (hud.gd, menu.gd...), na
## hora de mostrar: no coop o texto viaja com a marca, e cada jogador lê a tecla dele. No en.po a marca é um %s.
func com_teclas(texto: String) -> String:
	var i := texto.find("{")
	while i >= 0:
		var f := texto.find("}", i)
		if f < 0:
			break
		var acao := texto.substr(i + 1, f - i - 1)
		if ACTIONS.has(acao) or TECLAS_FIXAS.has(acao) or acao == "pause":
			texto = texto.left(i) + tecla(acao) + texto.substr(f + 1)
		i = texto.find("{", i + 1)
	return texto


static func nome_da_tecla(k: int) -> String:
	if k < 0:
		return MOUSE_NOMES.get(-k, "Botão %d do mouse" % -k)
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
	_acertar_extras()
	settings["teclas"][action] = nova
	teclas_mudaram.emit()
	if salvar:
		save_settings()


## Põe `nova` como principal; as extras do padrão (setas, Espaço e J no combo) continuam, menos a que virou principal.
func _trocar_principal(action: String, nova: int) -> void:
	var controle: Array = []
	for ev in InputMap.action_get_events(action):
		if _codigo(ev) == 0:
			controle.append(ev)
		InputMap.action_erase_event(action, ev)
	if nova != 0:
		InputMap.action_add_event(action, _evento(nova))
	for i in range(1, (ACTIONS[action] as Array).size()):
		var extra := int(ACTIONS[action][i])
		if extra != nova:
			InputMap.action_add_event(action, _evento(extra))
	for ev in controle:
		InputMap.action_add_event(action, ev)


## A tecla que virou principal de uma ação deixa de ser a extra de outra (Rolar no Espaço não pode atacar junto).
func _acertar_extras() -> void:
	var dona := {}
	for action in ACTIONS:
		_trocar_principal(action, tecla_principal(action))  # devolve as extras tiradas por uma troca antiga
		dona[tecla_principal(action)] = action
	for action in ACTIONS:
		for ev in InputMap.action_get_events(action):
			var outra := String(dona.get(_codigo(ev), action))
			# o acorde é só do Bardo: nas outras classes o botão do meio segue marcando no mapa (comunicacao.gd)
			if _codigo(ev) != 0 and outra != action and not (action == "ping" and outra == "acorde"):
				InputMap.action_erase_event(action, ev)


## Trocas salvas antes dos controles novos: as das ações que mudaram de lugar caem, e também as que agora
## ficariam com a mesma tecla de outra ação.
func _migrar_teclas() -> void:
	var de := int(settings.get("controles_versao", 1))
	if de >= VERSAO_CONTROLES:
		return
	settings["controles_versao"] = VERSAO_CONTROLES
	var mudadas: Array = []
	for v in TECLAS_MUDADAS:
		if v > de:
			mudadas.append_array(TECLAS_MUDADAS[v])
	var t = settings.get("teclas", {})
	var fica := {}
	if t is Dictionary:
		var usadas := mudadas.map(func(a): return int(ACTIONS[a][0]))
		for action in t:
			if ACTIONS.has(action) and not action in mudadas and not int(t[action]) in usadas:
				fica[action] = int(t[action])
	settings["teclas"] = fica
	save_settings()


func _aplicar_teclas() -> void:
	var t = settings.get("teclas", {})
	if not t is Dictionary:
		settings["teclas"] = {}
		return
	for action in t:
		if ACTIONS.has(action):
			_trocar_principal(action, int(t[action]))
	# quem já usava a tecla destas para outra ação antes de elas existirem: elas ficam com a que a outra largou
	for nova_acao in ["acorde", "buscar"]:
		if t.has(nova_acao):
			continue
		var usadas := {}
		for action in ACTIONS:
			if action != nova_acao:
				usadas[tecla_principal(action)] = action
		var padrao := int(ACTIONS[nova_acao][0])
		if usadas.has(padrao):
			for nova in [int(ACTIONS[usadas[padrao]][0]), KEY_Z, KEY_O, KEY_9, KEY_0]:
				if not usadas.has(nova):
					t[nova_acao] = nova
					_trocar_principal(nova_acao, nova)
					save_settings()
					break
	_acertar_extras()


## Volta todas as teclas ao padrão.
func restaurar_teclas() -> void:
	for action in ACTIONS:
		_trocar_principal(action, int(ACTIONS[action][0]))
	settings["teclas"] = {}
	teclas_mudaram.emit()
	save_settings()


## Espera a próxima tecla ou botão do mouse para `action` (Esc, ou B no controle, cancela) e chama `depois`.
func capturar(action: String, depois: Callable) -> void:
	capturando = action
	_depois_captura = depois


func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		usando_controle = true
		_combinar(event)
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		usando_controle = true
	elif event is InputEventKey or event is InputEventMouseButton:
		usando_controle = false
	if capturando == "" or not event.is_pressed() or event.is_echo():
		return
	var teclou: bool = event is InputEventKey or (event is InputEventMouseButton and MOUSE_NOMES.has(event.button_index))
	if teclou or event.is_action_pressed("ui_cancel"):  # no controle, o B desiste como o Esc
		get_viewport().set_input_as_handled()
		var a := capturando
		capturando = ""
		if teclou and _codigo(event) != KEY_ESCAPE:
			remapear(a, _codigo(event))
		if _depois_captura.is_valid():
			_depois_captura.call_deferred()


static func _botao_joy(b: int) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.device = -1  # qualquer controle ligado, não só o primeiro
	ev.button_index = b as JoyButton
	return ev


## LB e RB: o toque ergue torre ou muro; segurados, mudam o que os botões de JOY_COMBOS fazem.
func _combinar(ev: InputEventJoypadButton) -> void:
	var b := int(ev.button_index)
	# o que soltou com a janela fora de foco não mandou aviso
	_joy_segurados = _joy_segurados.filter(func(m): return m != b and Input.is_joy_button_pressed(ev.device, m))
	if not JOY_TOQUES.has(b):
		if not ev.pressed:
			_por_camada(b)
		elif _combo_de(b) != "":
			_joy_desceu.clear()
		return
	if ev.pressed:
		_joy_segurados.append(b)
		_joy_desceu[b] = Time.get_ticks_msec()
	elif _joy_desceu.has(b):
		if Time.get_ticks_msec() - int(_joy_desceu[b]) < JOY_TOQUE_MS:
			Input.action_press(JOY_TOQUES[b])
			Input.action_release(JOY_TOQUES[b])
		_joy_desceu.erase(b)
	# o botão que já estava apertado só muda de ação quando soltar: o que se segura (mirar, levantar) não é cortado
	for row in JOY_COMBOS:
		if not Input.is_joy_button_pressed(ev.device, row[2]):
			_por_camada(row[2])


## Uma tela ficou com o botão antes de ele chegar aqui: o LB ou RB segurado já fez parte de uma combinação e, ao soltar,
## não ergue nada.
func usou_botao() -> void:
	_joy_desceu.clear()


## A ação que o botão `b` tem com o LB ou RB que está segurado; "" = a de sempre.
func _combo_de(b: int) -> String:
	for row in JOY_COMBOS:
		if not _joy_segurados.is_empty() and row[1] == _joy_segurados.back() and row[2] == b:
			return row[0]
	return ""


func _por_camada(b: int) -> void:
	var combo := _combo_de(b)
	for row in JOY_BUTTONS:
		if row[1] == b:
			_ligar_botao(row[0], b, combo == "")
	for row in JOY_COMBOS:
		if row[2] == b:
			_ligar_botao(row[0], b, row[0] == combo)


func _ligar_botao(action: String, b: int, sim: bool) -> void:
	var ev := _botao_joy(b)
	if InputMap.action_has_event(action, ev) == sim:
		return
	if sim:
		InputMap.action_add_event(action, ev)
	else:
		InputMap.action_erase_event(action, ev)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_PATH) != OK:
		return
	# lê tudo o que está salvo (antes só lia o que já tinha valor padrão, e qualidade/zoom/cenas
	# voltavam ao padrão a cada abertura do jogo)
	if cfg.has_section("opcoes"):
		for k in cfg.get_section_keys("opcoes"):
			settings[k] = cfg.get_value("opcoes", k, settings.get(k))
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
	Engine.max_fps = int(settings.get("fps_max", 0))
	# idioma: português é o padrão; o inglês liga a tradução da Godot (scripts/idioma.gd)
	var idioma := String(settings.get("idioma", "pt"))
	if not idioma in IdiomaScript.CODIGOS:
		idioma = "pt"
		settings["idioma"] = "pt"
	if idioma != IdiomaScript.atual():
		IdiomaScript.aplicar(idioma)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if bool(settings.get("vsync", true)) else DisplayServer.VSYNC_DISABLED)
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if bool(settings["tela_cheia"]) else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)


func reset() -> void:
	stock = START_STOCK.duplicate()
	mochilas = {}
	alforjes = {}
	alforje_espacos = {}
	fragments = 0
	unlocks = {}
	stock_changed.emit()


## Põe no Baú da Vila (o estoque de todos). Recompensas, produtoras, trocas e o que não tem dono vêm para cá.
func add(kind: String, amount: int) -> void:
	stock[kind] = int(stock.get(kind, 0)) + amount
	stock_changed.emit()


# ---------------------------------------------------------------- mochila de cada jogador e Baú da Vila
## Cada jogador carrega uma mochila com MOCHILA_ESPACOS quadradinhos, um por material, até MOCHILA_PILHA
## de cada. O que ele colhe vai para a mochila; o Baú da Vila (o `stock`) é um só para a partida inteira
## (no coop, de todos). Para construir, forjar ou melhorar, gasta primeiro da mochila e o que faltar sai do baú.
## A montaria é uma extensão da mochila: o alforje dela tem quadradinhos próprios, conforme o bicho (bicho.ESPECIES
## "bolsa"), e o que vai nele não pesa no jogador. Quem diz quantos espaços valem agora é montarias.gd.
## Quem manda é o anfitrião (ou o jogo solo); o convidado recebe as mochilas e os alforjes pela foto rápida.

## Mochila de cada jogador: id do jogador na rede (1 no solo e no anfitrião) -> {material: quantidade}.
var mochilas := {}
const MOCHILA_ESPACOS := 16
const MOCHILA_PILHA := 60
## Alforje da montaria de cada jogador (mesmo formato das mochilas) e quantos quadradinhos ele tem agora (0 = sem
## montaria, ou nível baixo demais para usá-la). O que já estava dentro continua valendo mesmo sem espaço.
var alforjes := {}
var alforje_espacos := {}
## Peso (kg) de uma unidade de cada material na mochila; o que não está aqui pesa PESO_COMUM.
const PESO := {"madeira": 1.0, "pedra": 1.5, "ferro": 2.0, "obsidiana": 1.5, "cristal_sal": 1.0, "cristal_eco": 1.0, "gelo": 1.0,
	"la": 0.3, "junco": 0.3, "ambar": 0.3}
const PESO_COMUM := 0.5
## Até PESO_LEVE o jogador anda normal; daí até PESO_MAXIMO fica cada vez mais lento, e acima disso não piora mais.
const PESO_LEVE := 100.0
const PESO_MAXIMO := 260.0
## Com o peso máximo: quanto da velocidade ele perde, quanto o rolamento demora a mais e quanto a recarga dele cresce.
const PESO_LENTO := 0.35
const PESO_ROLA_DUR := 0.5
const PESO_ROLA_CD := 1.0
## Quadradinhos do Baú da Vila (um por material, sem limite de quantidade).
const BAU_ESPACOS := 40
## A cena do jogo (main.gd), para saber quem está agindo e largar no chão o que não cabe.
var main_ref = null


## Id da mochila de `quem` (um jogador). null = o jogador desta tela.
func chave(quem) -> int:
	if quem != null and is_instance_valid(quem) and "remoto" in quem and bool(quem.remoto):
		return int(quem.peer_id)
	return Rede.meu_id()


## Quem está agindo agora (o convidado cuja ação o anfitrião executa, ou o jogador desta tela).
func _quem_agora():
	if main_ref != null and is_instance_valid(main_ref) and main_ref.has_method("ator"):
		return main_ref.ator()
	return null


func mochila(quem = null) -> Dictionary:
	var id := chave(quem)
	if not mochilas.has(id):
		mochilas[id] = {}
	return mochilas[id]


func alforje(quem = null) -> Dictionary:
	var id := chave(quem)
	if not alforjes.has(id):
		alforjes[id] = {}
	return alforjes[id]


func espacos_alforje(quem = null) -> int:
	return int(alforje_espacos.get(chave(quem), 0))


## Quantos quadradinhos de uma bolsa estão ocupados.
static func ocupados(bolsa: Dictionary) -> int:
	var n := 0
	for k in bolsa:
		if int(bolsa[k]) > 0:
			n += 1
	return n


func espacos_usados(quem = null) -> int:
	return ocupados(mochila(quem))


## Tudo o que `quem` leva: mochila e alforje somados.
func carregado(quem = null) -> Dictionary:
	var r := mochila(quem).duplicate()
	var a := alforje(quem)
	for k in a:
		r[k] = int(r.get(k, 0)) + int(a[k])
	return r


static func _vaga(bolsa: Dictionary, espacos: int, kind: String) -> int:
	var tem := int(bolsa.get(kind, 0))
	if tem <= 0 and ocupados(bolsa) >= espacos:
		return 0
	return maxi(0, MOCHILA_PILHA - tem)


func cabe_na_mochila(quem, kind: String) -> int:
	return _vaga(mochila(quem), MOCHILA_ESPACOS, kind)


func cabe_no_alforje(quem, kind: String) -> int:
	var espacos := espacos_alforje(quem)
	return _vaga(alforje(quem), espacos, kind) if espacos > 0 else 0


## Quanto ainda cabe de `kind` com `quem` (na mochila e na montaria).
func cabe(quem, kind: String) -> int:
	return cabe_na_mochila(quem, kind) + cabe_no_alforje(quem, kind)


## Põe até `n` de `kind` nas bolsas de `quem`; devolve quanto entrou. Vai para a mochila enquanto ela está leve; depois
## para a montaria, que não sente o peso; e só então o resto pesa na mochila.
func _por_nas_bolsas(quem, kind: String, n: int) -> int:
	var m := mochila(quem)
	var a := alforje(quem)
	var cabe_a := cabe_no_alforje(quem, kind)
	var na_m := mini(n, cabe_na_mochila(quem, kind))
	if cabe_a > 0:
		na_m = mini(na_m, maxi(0, floori((peso_leve(quem) - peso(quem)) / peso_de(kind))))
	var no_a := mini(n - na_m, cabe_a)
	if na_m > 0:
		m[kind] = int(m.get(kind, 0)) + na_m
	if no_a > 0:
		a[kind] = int(a.get(kind, 0)) + no_a
	var resto := mini(n - na_m - no_a, cabe_na_mochila(quem, kind))
	if resto > 0:
		m[kind] = int(m.get(kind, 0)) + resto
	return na_m + no_a + maxi(0, resto)


static func _tirar(bolsa: Dictionary, kind: String, n: int) -> int:
	n = mini(n, int(bolsa.get(kind, 0)))
	if n <= 0:
		return 0
	bolsa[kind] = int(bolsa[kind]) - n
	if int(bolsa[kind]) <= 0:
		bolsa.erase(kind)
	return n


static func peso_de(kind: String) -> float:
	return float(PESO.get(kind, PESO_COMUM))


## Quilos na mochila de `quem` (o alforje quem carrega é a montaria).
func peso(quem = null) -> float:
	var t := 0.0
	var m := mochila(quem)
	for k in m:
		t += peso_de(k) * int(m[k])
	return t


## 0 = leve, 1 = o mais pesado que faz diferença.
func fator_peso(quem = null) -> float:
	return clampf((peso(quem) - peso_leve(quem)) / (PESO_MAXIMO - PESO_LEVE), 0.0, 1.0)


## Até quantos quilos `quem` anda normal: PESO_LEVE e o que a Ruininha leva para ele (pets.gd).
func peso_leve(quem = null) -> float:
	if main_ref == null or not is_instance_valid(main_ref) or main_ref.get("pets") == null:
		return PESO_LEVE
	return PESO_LEVE + main_ref.pets.alivio(quem if quem != null else main_ref.player)


## Passa entre a mochila e o alforje ("montaria" ou "mochila" = para onde vai; `amount` < 0 = o quanto couber).
func passar(quem, para: String, kind: String, amount: int = -1) -> int:
	var de := mochila(quem) if para == "montaria" else alforje(quem)
	var ate := alforje(quem) if para == "montaria" else mochila(quem)
	var n := mini(int(de.get(kind, 0)), cabe_no_alforje(quem, kind) if para == "montaria" else cabe_na_mochila(quem, kind))
	if amount >= 0:
		n = mini(n, amount)
	if n <= 0:
		return 0
	_tirar(de, kind, n)
	ate[kind] = int(ate.get(kind, 0)) + n
	stock_changed.emit()
	return n


## A montaria foi embora ou deu lugar a outra com `espacos` quadradinhos: tira e devolve o que não cabe mais.
func tirar_sobra_do_alforje(quem, espacos: int) -> Dictionary:
	var a := alforje(quem)
	var sobra := {}
	for k in a.keys().slice(espacos):
		sobra[k] = int(a[k])
		a.erase(k)
	if not sobra.is_empty():
		stock_changed.emit()
	return sobra


## O que sobraria sem lugar se o alforje de `quem` ficasse só com `espacos` quadradinhos e o excesso fosse para a mochila.
func sobra_na_troca(quem, espacos: int) -> Dictionary:
	var a := alforje(quem)
	var m := mochila(quem).duplicate()
	var sobra := {}
	for k in a.keys().slice(espacos):
		var entra := mini(int(a[k]), _vaga(m, MOCHILA_ESPACOS, k))
		if entra > 0:
			m[k] = int(m.get(k, 0)) + entra
		if int(a[k]) > entra:
			sobra[k] = int(a[k]) - entra
	return sobra


## `quem` colheu `amount` de `kind`: vai para a mochila ou para a montaria. O que não couber cai no chão aos pés dele
## (ou vai para o baú, se não houver chão). Devolve quanto ele levou.
func coletar(quem, kind: String, amount: int) -> int:
	if amount <= 0:
		return 0
	if quem == null or not is_instance_valid(quem) or not quem.is_in_group("players"):
		add(kind, amount)
		return 0
	var entra := _por_nas_bolsas(quem, kind, amount)
	if entra > 0:
		if kind == "sal" and main_ref != null and is_instance_valid(main_ref) and main_ref.get("progressao") != null:
			main_ref.progressao.feito(quem, "sal", entra)
	var sobra := amount - entra
	if sobra > 0:
		var drops = main_ref.get("drops") if main_ref != null and is_instance_valid(main_ref) else null
		if drops != null and drops.has_method("largar"):
			var a := randf() * TAU
			drops.largar(kind, sobra, quem.global_position + Vector3(cos(a), 0, sin(a)) * 1.3)
		else:
			add(kind, sobra)
		if main_ref != null and is_instance_valid(main_ref) and main_ref.has_method("aviso_mochila_cheia"):
			main_ref.aviso_mochila_cheia(quem, kind)
	stock_changed.emit()
	return entra


## Mochila + montaria + baú.
func total(kind: String, quem = null) -> int:
	if quem == null:
		quem = _quem_agora()
	return int(mochila(quem).get(kind, 0)) + int(alforje(quem).get(kind, 0)) + int(stock.get(kind, 0))


func can_pay(cost: Dictionary, quem = null) -> bool:
	if quem == null:
		quem = _quem_agora()
	for k in cost:
		if total(k, quem) < int(cost[k]):
			return false
	return true


## Gasta primeiro da mochila de quem está agindo, depois da montaria dele; o que faltar sai do Baú da Vila.
func pay_cost(cost: Dictionary, quem = null) -> bool:
	if quem == null:
		quem = _quem_agora()
	if not can_pay(cost, quem):
		return false
	for k in cost:
		var falta := int(cost[k])
		for bolsa in [mochila(quem), alforje(quem)]:
			falta -= _tirar(bolsa, k, falta)
		if falta > 0:
			stock[k] = int(stock.get(k, 0)) - falta
	stock_changed.emit()
	return true


## Mochila (ou montaria, com `da_montaria`) → baú (`amount` < 0 = tudo daquele material).
func guardar(quem, kind: String, amount: int = -1, da_montaria := false) -> int:
	var m := alforje(quem) if da_montaria else mochila(quem)
	var n := int(m.get(kind, 0)) if amount < 0 else mini(amount, int(m.get(kind, 0)))
	if n <= 0:
		return 0
	if int(stock.get(kind, 0)) <= 0 and espacos_bau() >= BAU_ESPACOS:
		return 0
	_tirar(m, kind, n)
	stock[kind] = int(stock.get(kind, 0)) + n
	stock_changed.emit()
	return n


## Guarda no baú a mochila inteira e o que a montaria carrega. Devolve quantos itens foram guardados.
func guardar_tudo(quem) -> int:
	var n := 0
	for k in mochila(quem).keys():
		n += guardar(quem, k)
	for k in alforje(quem).keys():
		n += guardar(quem, k, -1, true)
	return n


## Baú → mochila e montaria (`amount` < 0 = o quanto couber).
func retirar(quem, kind: String, amount: int = -1) -> int:
	var tem := int(stock.get(kind, 0))
	var n := mini(tem, cabe(quem, kind))
	if amount >= 0:
		n = mini(n, amount)
	if n <= 0:
		return 0
	stock[kind] = tem - n
	_por_nas_bolsas(quem, kind, n)
	stock_changed.emit()
	return n


## Quadradinhos do baú ocupados.
func espacos_bau() -> int:
	var n := 0
	for k in stock:
		if int(stock[k]) > 0:
			n += 1
	return n


## Nome de um material do estoque para um título ou rótulo ("Minério de ferro").
func nome_material(k: String) -> String:
	var n := String(NOMES_ESTOQUE.get(k, k))
	return n.left(1).to_upper() + n.substr(1)


func cost_str(cost: Dictionary) -> String:
	if cost.is_empty():
		return "grátis"
	var parts: PackedStringArray = []
	for k in cost:
		parts.append("%d %s" % [cost[k], NOMES_ESTOQUE.get(k, k)])
	return ", ".join(parts)


func cost_text(item: String) -> String:
	return cost_str(COSTS[item])
