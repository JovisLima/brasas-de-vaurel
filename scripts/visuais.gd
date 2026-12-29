## Visuais que trocam a aparência do conjunto de armadura e das armas. Só enfeite, nunca poder: a armadura e a arma de
## verdade continuam valendo por baixo. Ficam na conta (Save.account "conjunto" e "pintura") e vão pela sala e pela
## fotografia do coop como a capa. Os trajes de classe ("classe") ficam em "trajes", um por classe. Parte se compra com Lascas de Sino (loja.gd), parte é prêmio de conquista (conquistas.gd).
##
## Um traje de classe é pano costurado por código (tools/costurar_roupas.py). Um conjunto é feito de peças das armaduras que o jogo já tem, com pintura e enfeites próprios:
## - a malha, assada por corpo em assets/modelos/tripo/pele/<corpo>__<id>.res (tests/assar_visuais.tscn);
## - a pintura das peças e das armas, em assets/modelos/tripo/conjuntos/ (tools/pintar_conjuntos.py);
## - a roupa de baixo, em assets/modelos/tripo/roupas/ (tools/pintar_roupas.py <id>).
## Traje novo: item aqui, em ROUPAS do costurar_roupas.py e do pintar_roupas.py e, se tiver bota de kit, no pintar_conjuntos.py.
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
	# os trajes das classes (tools/costurar_roupas.py). "tampa": o que some da pele debaixo do pano; "corte": o chapéu deixa o
	# cabelo à mostra dali para baixo (altura na testa e na nuca, do chão, no corpo de 1,9 m)
	"roupa_baluarte": {"nome": "Traje do Baluarte", "desc": "Tabardo com a torre da vila, por cima do acolchoado.", "preco": 90, "renome": 1, "classe": "baluarte",
		"pecas": {"luva": "traje_brasa", "bota": "traje_brasa"}, "enfeites": [], "panos": true, "corte": [1.80, 1.775]},
	"roupa_fundidor": {"nome": "Traje do Fundidor", "desc": "Avental de couro até a canela e manga arregaçada.", "preco": 90, "renome": 1, "classe": "fundidor",
		"pecas": {"luva": "traje_brasa", "bota": "traje_brasa"}, "enfeites": [], "panos": true, "corte": [1.80, 1.70]},
	"roupa_batedor": {"nome": "Traje do Batedor", "desc": "Túnica curta, lenço ao vento e pena no chapéu.", "preco": 90, "renome": 1, "classe": "batedor",
		"pecas": {"bota": "capa_charco"}, "enfeites": [], "panos": true, "corte": [1.815, 1.785]},
	"roupa_curandeira": {"nome": "Traje da Curandeira", "desc": "Duas saias, xale de lã e o ramo bordado no avental.", "preco": 90, "renome": 1, "classe": "curandeira",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"]},
	"roupa_andarilho": {"nome": "Traje do Andarilho", "desc": "Poncho listrado, cachecol grosso e chapéu de estrada.", "preco": 90, "renome": 1, "classe": "andarilho",
		"pecas": {"bota": "gibao_la"}, "enfeites": [], "panos": true, "corte": [1.82, 1.78]},
	"roupa_sineiro": {"nome": "Traje do Sineiro", "desc": "Manto até os pés, capuz fundo e sininhos na barra.", "preco": 90, "renome": 1, "classe": "sineiro",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"]},
	"roupa_armadilheiro": {"nome": "Traje do Armadilheiro", "desc": "Casaco cheio de bolsos, corda no quadril e gorro de orelheiras.", "preco": 90, "renome": 1, "classe": "armadilheiro",
		"pecas": {"bota": "gibao_casca"}, "enfeites": [], "panos": true},
	"roupa_bardo": {"nome": "Traje do Bardo", "desc": "Colete bordado, capa curta e pluma na boina.", "preco": 90, "renome": 1, "classe": "bardo",
		"pecas": {"bota": "manto_sal"}, "enfeites": [], "panos": true, "corte": [1.82, 1.77]},
	"roupa_cacador": {"nome": "Traje do Caçador", "desc": "Capuz e manto de folhas, que somem no meio do mato.", "preco": 90, "renome": 1, "classe": "cacador",
		"pecas": {"bota": "capa_charco"}, "enfeites": [], "panos": true},
	"roupa_mago": {"nome": "Traje do Mago", "desc": "Céu estrelado dos pés à ponta do chapéu.", "preco": 90, "renome": 1, "classe": "mago",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"], "corte": [1.82, 1.78]},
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


## Os trajes de classe, só dela, ou os conjuntos que servem a todas.
static func conjuntos(de_classe: bool) -> Dictionary:
	var r := {}
	for id in CONJUNTOS:
		if CONJUNTOS[id].has("classe") == de_classe:
			r[id] = CONJUNTOS[id]
	return r


## O que esta conta veste jogando da classe `oficio`: o traje dela, se foi escolhido, ou o conjunto de sempre.
static func da_conta(oficio: String) -> String:
	var traje := traje_da_conta(oficio)
	return traje if traje != "" else String(Save.account.get("conjunto", ""))


static func traje_da_conta(oficio: String) -> String:
	var t = Save.account.get("trajes", {})
	var id := String(t.get(oficio, "")) if t is Dictionary else ""
	return id if String(item(id).get("classe", "")) == oficio else ""


## Guarda a escolha. O traje fica com a classe dele, e volta sozinho quando ela for jogada; um conjunto (ou "", nenhum)
## tira o traje da classe `oficio`, a de agora.
static func escolher(id: String, oficio: String) -> void:
	var t = Save.account.get("trajes", {})
	var trajes: Dictionary = t.duplicate() if t is Dictionary else {}
	var classe := String(item(id).get("classe", ""))
	if classe != "":
		trajes[classe] = id
	else:
		trajes.erase(oficio)
		Save.account["conjunto"] = id
	Save.account["trajes"] = trajes


## Fica sem o traje da classe, com o conjunto de sempre.
static func tirar_traje(oficio: String) -> void:
	escolher(String(Save.account.get("conjunto", "")), oficio)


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
