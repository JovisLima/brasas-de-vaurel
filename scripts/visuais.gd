## Visuais que trocam a aparência do conjunto de armadura e das armas. Só enfeite, nunca poder: a armadura e a arma de
## verdade continuam valendo por baixo. Ficam na conta (Save.account "conjunto" e "pintura") e vão pela sala e pela
## fotografia do coop como a capa. Parte se compra com Lascas de Sino (loja.gd), parte é prêmio de conquista (conquistas.gd).
##
## Um conjunto é feito de peças das armaduras que o jogo já tem, com pintura e enfeites próprios:
## - a malha, assada por corpo em assets/modelos/tripo/pele/<corpo>__<id>.res (tests/assar_visuais.tscn);
## - a pintura das peças e das armas, em assets/modelos/tripo/conjuntos/ (tools/pintar_conjuntos.py);
## - a roupa de baixo, em assets/modelos/tripo/roupas/ (tools/pintar_roupas.py <id>).
## Visual novo: item aqui, em CONJUNTOS e ARMAS do pintar_conjuntos.py e em ROUPAS do pintar_roupas.py; os três, na ordem.
## Arma nova: item em CABECA do pintar_conjuntos.py. Sem a pintura, ela aparece como é.
extends RefCounted

const PASTA := "res://assets/modelos/tripo/conjuntos/"
const MINIATURAS := "res://assets/interface/visuais/"

## "preco" e "renome": vende na loja, como as capas (Game.CAPAS). "conquista": prêmio dela (conquistas.gd).
## "pecas": peça -> armadura de onde ela vem. "enfeites": o que a assadura faz a mais (tests/assar_visuais.gd).
const CONJUNTOS := {
	"vigilia": {"nome": "Vigília do Sino", "desc": "Bronze polido e pano carmim da antiga guarda.", "preco": 100, "renome": 2,
		"pecas": {"elmo": "couraca_ferro", "peitoral": "couraca_ferro", "cinto": "couraca_pedra", "ombreira": "traje_brasa", "luva": "couraca_ferro", "bota": "couraca_pedra"},
		"enfeites": ["crista", "tabardo"]},
	"rastreador": {"nome": "Rastreador da Névoa", "desc": "Capuz, lã clara e uma galhada para quem caça na bruma.", "preco": 160, "renome": 3,
		"pecas": {"elmo": "manto_sal", "peitoral": "gibao_la", "cinto": "capa_charco", "ombreira": "capa_charco", "luva": "capa_charco", "bota": "gibao_la"},
		"enfeites": ["galhada"]},
	"quebra_colossos": {"nome": "Quebra-Colossos", "desc": "Osso e casca dos colossos que você viu cair.", "conquista": "colossos3",
		"pecas": {"elmo": "carapaca", "peitoral": "armadura_eco", "cinto": "carapaca", "ombreira": "carapaca", "luva": "carapaca", "bota": "carapaca"},
		"enfeites": ["chifres", "tabardo"]},
	"silencio": {"nome": "Calador do Silêncio", "desc": "Aço da noite e um aro partido do Sino-Mãe.", "conquista": "vitoria",
		"pecas": {"elmo": "couraca_brasa", "peitoral": "traje_brasa", "cinto": "armadura_eco", "ombreira": "armadura_eco", "luva": "couraca_brasa", "bota": "couraca_brasa"},
		"enfeites": ["aro", "tabardo"]},
	# as roupas de tecido, uma por classe
	"roupa_sineiro": {"nome": "Manto do Sineiro", "desc": "Lã cor de açafrão, capuz fundo e sininhos na barra.", "preco": 120, "renome": 2, "classe": "sineiro",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"]},
}
## Visuais das armas: vestem todas as armas, o escudo e a harpa. Ocupam o lugar da pintura ("pintura" na conta).
const ARMAS := {
	"arma_vigilia": {"nome": "Armas da Vigília", "desc": "Bronze, couro cor de vinho e amarras carmim.", "de": "vigilia", "preco": 70, "renome": 2},
	"arma_rastreador": {"nome": "Armas do Rastreador", "desc": "Aço de névoa em cabo de couro cinza.", "de": "rastreador", "preco": 110, "renome": 3},
	"arma_colossos": {"nome": "Armas de Osso", "desc": "Lâminas talhadas em osso de colosso.", "de": "quebra_colossos", "conquista": "dano"},
	"arma_silencio": {"nome": "Armas do Silêncio", "desc": "Aço da noite com ouro velho.", "de": "silencio", "conquista": "irma_calada"},
}

static var _texturas := {}


static func eh(id: String) -> bool:
	return CONJUNTOS.has(id) or ARMAS.has(id)


static func item(id: String) -> Dictionary:
	return CONJUNTOS.get(id, ARMAS.get(id, {}))


## Os visuais que uma conquista dá.
static func premios(conquista: String) -> Array:
	return (CONJUNTOS.keys() + ARMAS.keys()).filter(func(id): return item(id).get("conquista", "") == conquista)


## O que vestir por cima da armadura `real`: o conjunto escolhido, ou ela mesma.
static func veste(conjunto: String, real: String) -> String:
	return conjunto if CONJUNTOS.has(conjunto) else real


## A pintura de uma peça do conjunto; os enfeites têm a deles.
static func textura_da_peca(id: String, peca: String) -> Texture2D:
	return _ler("%s__%s" % [id, CONJUNTOS[id]["pecas"].get(peca, "enfeites")])


static func miniatura(id: String) -> Texture2D:
	var arq := MINIATURAS + id + ".png"
	return load(arq) if ResourceLoader.exists(arq) else null


## Com os tamanhos menores prontos (mipmaps): as opções de importação não vão para o Git, e sem eles cintila de longe.
static func _ler(nome: String) -> Texture2D:
	if not _texturas.has(nome):
		var arq := PASTA + nome + ".jpg"
		if not ResourceLoader.exists(arq):
			_texturas[nome] = null
		else:
			var t := load(arq) as Texture2D
			var img := t.get_image()
			if not img.has_mipmaps():  # no executável já vem com eles, e comprimida: ocupa bem menos na placa
				if img.is_compressed():
					img.decompress()
				img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
			_texturas[nome] = t
	return _texturas[nome]


## Troca a pintura das `malhas` de uma arma pela do visual `id`. A forma, o relevo e o brilho do elemento dela ficam.
static func pintar_arma(malhas: Array, id: String) -> void:
	for mi in malhas:
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		var modelo := _modelo_de(mi)
		if m == null or m.albedo_texture == null or modelo == "":
			continue
		var t := _ler("%s__%s" % [ARMAS[id]["de"], modelo])
		if t == null:
			continue
		var nova := m.duplicate() as StandardMaterial3D
		nova.albedo_texture = t
		nova.albedo_color = Color.WHITE
		if nova.emission_texture != null:
			nova.emission_texture = t
		mi.material_override = nova


## "arm_espada_vigia" para uma malha que veio desse arquivo.
static func _modelo_de(n: Node) -> String:
	if n.has_meta("modelo"):
		return String(n.get_meta("modelo"))
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path.get_file().get_basename()
		n = n.get_parent()
	return ""
