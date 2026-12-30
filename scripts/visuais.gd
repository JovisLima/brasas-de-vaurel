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
const LUZ_DO_TRAJE := 1.3  # quanto acendem as runas, os olhos e as gemas dos trajes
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
	# os trajes sombrios (tools/roupas_sombrias.py): feitos por código, como os das classes, mas servem a todas.
	# "mascara": esconde a barba, o bigode e o que mais for do rosto. "ar": o que sai dos ombros (Equipamento._ar_do_traje):
	# fumaça desta cor ("fumo") e fagulhas ("fagulha"; "brasa" as faz laranja)
	"assassino": {"nome": "Assassino das Sombras", "desc": "Capuz, máscara e couro escuro, com uma fumaça roxa que não larga os ombros.", "preco": 300, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fumo": Color(0.20, 0.13, 0.30, 0.42)}},
	"cacador_noturno": {"nome": "Caçador Noturno", "desc": "Couro de quem caça sem luz, aljava cheia e dois olhos claros no fundo do capuz.", "preco": 260, "renome": 3,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true},
	"algoz": {"nome": "Algoz Escarlate", "desc": "Costelas de osso dourado, chifres nos ombros e a faixa vermelha de quem não erra.", "preco": 300, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true},
	"tecno": {"nome": "Tecno-Sombra", "desc": "Couro preto cortado por runas azuis, do capuz à ponta da bota.", "preco": 320, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fagulha": Color(0.35, 0.9, 1.0)}},
	"ceifador": {"nome": "Ceifador Espectral", "desc": "A caveira debaixo do capuz, de olhos verdes, com o manto em tiras.", "preco": 320, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fumo": Color(0.12, 0.46, 0.27, 0.40), "fagulha": Color(0.3, 1.0, 0.55)}},
	"cavaleiro": {"nome": "Cavaleiro Sombrio", "desc": "Aço polido por cima do casaco gasto, com gola de pele e quatro lâminas em cada ombro.", "preco": 300, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true},
	"espreitador": {"nome": "Espreitador do Vazio", "desc": "Cristal roxo nos ombros e o olho do vazio aceso no peito.", "preco": 340, "renome": 5,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fumo": Color(0.17, 0.10, 0.32, 0.42), "fagulha": Color(0.68, 0.42, 1.0)}},
	"alquimista": {"nome": "Alquimista das Sombras", "desc": "Dois botijões nas costas, vidro verde no cinto e couro remendado.", "preco": 280, "renome": 3,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fumo": Color(0.44, 0.56, 0.16, 0.34)}},
	"feiticeiro": {"nome": "Feiticeiro das Sombras", "desc": "Manto bordado de roxo e uma estola de runas que nunca apaga.", "preco": 320, "renome": 4,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fumo": Color(0.24, 0.12, 0.40, 0.45)}},
	"mitico": {"nome": "Lendário Mítico", "desc": "Armadura preta de veios de ouro, asas nos ombros e brasa nos olhos. O mais raro da loja.", "preco": 500, "renome": 6,
		"pecas": {}, "enfeites": [], "panos": true, "mascara": true, "ar": {"fagulha": Color(1.0, 0.62, 0.2), "brasa": true}},
	# os trajes das classes (tools/costurar_roupas.py). "tampa": o que some da pele debaixo do pano; "corte": o chapéu deixa o
	# cabelo à mostra dali para baixo (altura na testa e na nuca, do chão, no corpo de 1,9 m)
	"roupa_baluarte": {"nome": "Traje do Baluarte", "desc": "Tabardo com a torre da vila, por cima do acolchoado.", "preco": 90, "renome": 1, "classe": "baluarte",
		"pecas": {"luva": "traje_brasa", "bota": "traje_brasa"}, "enfeites": [], "panos": true, "corte": [1.825, 1.806]},
	"roupa_fundidor": {"nome": "Traje do Fundidor", "desc": "Avental de couro até a canela e manga arregaçada.", "preco": 90, "renome": 1, "classe": "fundidor",
		"pecas": {"luva": "traje_brasa", "bota": "traje_brasa"}, "enfeites": [], "panos": true, "corte": [1.825, 1.747]},
	"roupa_batedor": {"nome": "Traje do Batedor", "desc": "Túnica curta, lenço ao vento e pena no chapéu.", "preco": 90, "renome": 1, "classe": "batedor",
		"pecas": {"bota": "capa_charco"}, "enfeites": [], "panos": true, "corte": [1.836, 1.813]},
	"roupa_curandeira": {"nome": "Traje da Curandeira", "desc": "Duas saias, xale de lã e o ramo bordado no avental.", "preco": 90, "renome": 1, "classe": "curandeira",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"]},
	"roupa_andarilho": {"nome": "Traje do Andarilho", "desc": "Poncho listrado, cachecol grosso e chapéu de estrada.", "preco": 90, "renome": 1, "classe": "andarilho",
		"pecas": {"bota": "gibao_la"}, "enfeites": [], "panos": true, "corte": [1.84, 1.81]},
	"roupa_sineiro": {"nome": "Traje do Sineiro", "desc": "Manto até os pés, capuz fundo e sininhos na barra.", "preco": 90, "renome": 1, "classe": "sineiro",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"]},
	"roupa_armadilheiro": {"nome": "Traje do Armadilheiro", "desc": "Casaco cheio de bolsos, corda no quadril e gorro de orelheiras.", "preco": 90, "renome": 1, "classe": "armadilheiro",
		"pecas": {"bota": "gibao_casca"}, "enfeites": [], "panos": true},
	"roupa_bardo": {"nome": "Traje do Bardo", "desc": "Colete bordado, capa curta e pluma na boina.", "preco": 90, "renome": 1, "classe": "bardo",
		"pecas": {"bota": "manto_sal"}, "enfeites": [], "panos": true, "corte": [1.84, 1.802]},
	"roupa_cacador": {"nome": "Traje do Caçador", "desc": "Capuz e manto de folhas, que somem no meio do mato.", "preco": 90, "renome": 1, "classe": "cacador",
		"pecas": {"bota": "capa_charco"}, "enfeites": [], "panos": true},
	"roupa_mago": {"nome": "Traje do Mago", "desc": "Céu estrelado dos pés à ponta do chapéu.", "preco": 90, "renome": 1, "classe": "mago",
		"pecas": {}, "enfeites": [], "panos": true, "tampa": ["saia"], "corte": [1.84, 1.81]},
}
## Visuais das armas: vestem todas as armas, o escudo e a harpa. Ocupam o lugar da pintura ("pintura" na conta).
const ARMAS := {
	"arma_vigilia": {"nome": "Armas da Vigília", "desc": "Bronze, couro cor de vinho e amarras carmim.", "de": "vigilia", "preco": 70, "renome": 2},
	"arma_rastreador": {"nome": "Armas do Rastreador", "desc": "Aço de névoa em cabo de couro cinza.", "de": "rastreador", "preco": 110, "renome": 3},
	"arma_colossos": {"nome": "Armas de Osso", "desc": "Lâminas talhadas em osso de colosso.", "de": "quebra_colossos", "conquista": "dano"},
	"arma_silencio": {"nome": "Armas do Silêncio", "desc": "Aço da noite com ouro velho.", "de": "silencio", "conquista": "irma_calada"},
	# com forma própria (FORMAS), e não só outra pintura
	"arma_sombria": {"nome": "Arsenal Sombrio", "desc": "Aço negro e cristal roxo. Cada arma ganha uma forma nova.", "de": "arma_sombria", "formas": true, "preco": 320, "renome": 4},
}
## O Arsenal Sombrio: que malha (assets/modelos/tripo/arm_sombrio_<nome>.glb, de tools/arsenal_do_tripo.py) entra no lugar de
## cada arma: [nome, comprimento, altura da mão, x do cabo], em metros, como em Equipamento.ARMA_TRIPO. A ponta fica onde
## estava a da arma de verdade, para o golpe alcançar o que se vê. Com três valores: [nome, escala, altura], no lugar da peça antiga.
const FORMAS := {
	"arm_espada_vigia": ["espada", 1.0, 0.16, 0.0], "arm_espada_sal": ["espada", 1.07, 0.165, 0.0], "arm_lamina_sino": ["montante", 1.14, 0.19, 0.0],
	"arm_montante_caldeira": ["montante", 1.62, 0.31, 0.0],
	"arm_lanca_sal": ["lanca", 1.64, 0.37, 0.0], "arm_lanca_mare": ["lanca", 1.80, 0.41, 0.0], "arm_fuso_cinza": ["lanca", 1.56, 0.37, 0.0],
	"arm_cajado_aprendiz": ["cajado", 1.6, 0.77, -0.018], "arm_cajado_triade": ["cajado", 1.68, 0.90, -0.019], "arm_bastao_andarilho": ["cajado", 1.62, 0.42, -0.018],
	"arm_cetro_sal": ["cetro", 0.90, 0.20, 0.0], "arm_maca_fonte": ["cetro_sombrio", 0.90, 0.22, 0.0], "arm_cetro_brasa_negra": ["cetro_longo", 1.56, 0.37, 0.0],
	"arm_presas_eco": ["adaga", 0.78, 0.175, 0.0], "arm_tenaz_carapacu": ["tenaz", 0.98, 0.26, 0.0],
	"arm_machado_madeira": ["machado", 0.84, 0.21, 0.004], "arm_machado_pedra": ["machado", 0.92, 0.23, 0.004],
	"arm_racha_nevoa": ["machado_duplo", 0.98, 0.25, 0.0], "arm_machado_gancho": ["machado", 0.88, 0.22, 0.004],
	"arm_martelo_pedra": ["martelo", 1.11, 0.25, 0.0], "arm_malho_lodo": ["martelo", 1.15, 0.26, 0.0], "arm_marreta_fornalha": ["martelo", 1.11, 0.25, 0.0],
	"arm_maca_sino": ["maca", 0.94, 0.23, 0.0], "arm_badalo_arauto": ["maca", 0.94, 0.23, 0.0],
	"arm_foice_nevoa": ["foice", 1.78, 0.56, -0.386], "arm_ancora_mare": ["ancora", 1.5, 0.6, 0.0],
	"arm_arco_caca": ["arco_caca", 1.39, 0.695, 0.024], "arm_arco_sentinela": ["arco_sentinela", 1.46, 0.74, 0.044],
	"arm_punhos_rocha": ["punhos", 1.40, -0.30], "arm_harpa_bardo": ["harpa", 1.0, 0.0],
	"arm_escudo_vigia": ["escudo", 1.0, 0.0], "arm_escudo_sino": ["escudo", 1.0, 0.0], "arm_escudo_ambar": ["escudo", 1.0, 0.0],
}

## Onde a corda prende nos arcos sombrios (ver ARCOS em arco_jogador.gd).
const CORDAS := {
	"arm_arco_sentinela": {"cima": Vector2(-0.175, 0.62), "baixo": Vector2(-0.175, -0.62), "solta": -0.18, "eixo": 0.02, "corda": Color(0.80, 0.64, 1.0)},
	"arm_arco_caca": {"cima": Vector2(-0.142, 0.575), "baixo": Vector2(-0.142, -0.575), "solta": -0.15, "eixo": 0.02, "corda": Color(0.80, 0.64, 1.0)},
}
const MANOPLA := [0.56, Vector3(0.034, 0.13, 0.008), 0.62]  # tamanho (m); os nós dos dedos no osso da mão e na altura da malha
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


## O que acende num traje (runas, olhos, gemas); null se nada acende.
static func brilho_do_traje(id: String) -> Texture2D:
	return _ler("%s__brilho" % id)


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


## Troca a pintura das `malhas` de uma arma pela do visual `id`. A forma, o relevo e o brilho do elemento dela ficam, a
## não ser que o visual traga formas próprias ("formas").
static func pintar_arma(malhas: Array, id: String) -> void:
	for mi in malhas:
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		var modelo := _modelo_de(mi)
		if m == null or m.albedo_texture == null or modelo == "":
			continue
		if ARMAS[id].get("formas", false) and _dar_forma(mi, modelo, m):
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


## A manopla vai calçada: presa ao osso da mão (+Y para os dedos, polegar para fora, palma em +Z), e não à empunhadura.
## Na malha, os dedos olham para +Y, as costas da mão para +Z e o polegar para +X. Diz se achou a mão.
static func _calcar(mi: MeshInstance3D) -> bool:
	var ate := Transform3D.IDENTITY
	var n: Node = mi.get_parent()
	while n is Node3D and not n is BoneAttachment3D:
		ate = (n as Node3D).transform * ate
		n = n.get_parent()
	if not n is BoneAttachment3D or not (n as BoneAttachment3D).bone_name.ends_with("Hand"):
		return false
	var s := -1.0 if (n as BoneAttachment3D).bone_name.ends_with("LeftHand") else 1.0
	var y := Vector3(0.14 * s, 1.0, -0.11).normalized()  # entre a linha da mão e a do antebraço
	var z := (Vector3(0, 0, -1) - y * -y.z).normalized()
	var x := y.cross(z) * -s  # espelhada na direita
	mi.transform = ate.affine_inverse() * Transform3D(Basis(x, y, z).scaled_local(Vector3.ONE * MANOPLA[0]), MANOPLA[1] * Vector3(s, 1, 1)) * Transform3D(Basis.IDENTITY, Vector3(0, -MANOPLA[2], 0))
	return true


## Põe a malha do Arsenal Sombrio no lugar da de `modelo`, com a mão no cabo novo.
static func _dar_forma(mi: MeshInstance3D, modelo: String, m: StandardMaterial3D) -> bool:
	var f: Array = FORMAS.get(modelo, [])
	var pedra := modelo == "arm_funda" and mi.name == "Pedra"
	if pedra:
		f = ["pedra"]
	if f.is_empty() or not ResourceLoader.exists(RAIZ_FORMAS % f[0]):
		return false
	var nova := _forma(f[0])
	var caixa := mi.mesh.get_aabb()
	var arco := modelo.begins_with("arm_arco_") and mi.has_meta("modelo")
	if arco:  # as duas metades, que dobram (arco_jogador.gd)
		var a = load("res://scripts/arco_jogador.gd")
		mi.mesh = a.metades("sombrio_" + modelo, nova[0], float(f[2]) / float(f[1]))[mi.get_parent().get_index()]
		var dono := mi.get_parent().get_parent()
		if mi.get_parent().get_index() == 1 and dono.has_method("trocar_corda"):
			dono.trocar_corda(CORDAS[modelo])
	elif pedra:  # a funda viva muda a escala da peça a cada quadro: aqui é a malha que vem do tamanho da antiga
		if not _formas.has("pedra_na_bolsa"):
			var st := SurfaceTool.new()
			st.append_from(nova[0], 0, Transform3D(Basis.from_scale(Vector3.ONE * caixa.size.y), Vector3(caixa.get_center().x, caixa.position.y, caixa.get_center().z)))
			_formas["pedra_na_bolsa"] = st.commit()
		mi.mesh = _formas["pedra_na_bolsa"]
	else:
		mi.mesh = nova[0]
	if f.size() > 3:
		var na_mao := Transform3D(Basis.from_scale(Vector3.ONE * float(f[1])), Vector3(-float(f[3]), -float(f[2]), 0))
		var n: Node = mi.get_parent()
		var ate := Transform3D.IDENTITY
		if not arco:
			while n is Node3D:  # até o nó que a arma tem na mão
				ate = (n as Node3D).transform * ate
				if n.scene_file_path != "":
					break
				n = n.get_parent()
		mi.transform = ate.affine_inverse() * na_mao
	elif f[0] == "punhos" and _calcar(mi):
		pass
	elif not pedra:
		var k: float = caixa.size.y * float(f[1])
		mi.transform = mi.transform * Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(caixa.get_center().x, caixa.position.y + caixa.size.y * float(f[2]), caixa.get_center().z))
	var mat := m.duplicate() as StandardMaterial3D
	mat.albedo_texture = nova[1]
	mat.albedo_color = Color(0.80, 0.80, 0.83)
	mat.normal_enabled = nova[2] != null
	mat.normal_texture = nova[2]
	mat.emission_enabled = true
	mat.emission = Color.BLACK
	mat.emission_texture = _ler("arma_sombria__%s_brilho" % f[0])  # só os cristais e as runas
	mat.emission_energy_multiplier = 1.1
	mi.material_override = mat
	return true


const RAIZ_FORMAS := "res://assets/modelos/tripo/arm_sombrio_%s.glb"
static var _formas := {}


## [malha, pintura, relevo] de uma forma, lida uma vez só.
static func _forma(nome: String) -> Array:
	if not _formas.has(nome):
		var n: Node = load(RAIZ_FORMAS % nome).instantiate()
		var mi := n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		var m := mi.mesh.surface_get_material(0) as StandardMaterial3D
		_formas[nome] = [mi.mesh, m.albedo_texture, m.normal_texture]
		n.free()
	return _formas[nome]


## "arm_espada_vigia" para uma malha que veio desse arquivo.
static func _modelo_de(n: Node) -> String:
	if n.has_meta("modelo"):
		return String(n.get_meta("modelo"))
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path.get_file().get_basename()
		n = n.get_parent()
	return ""
