## Exploração das cinco terras (main.TERRAS). Em cada terra, sorteados a cada partida (a mesma semente
## do mundo, então o convidado vê tudo no mesmo lugar):
## - 3 Pilares de Brasa: acesos com brasa, cada um marca no minimapa a região de uma peça do artefato;
##   com os três acesos, o minimapa mostra também o Portal do Guardião.
## - 3 peças do artefato da terra (uma delas guardada no acampamento grande).
## - O Portal do Guardião, com um mecanismo de 3 encaixes. Com as 3 peças encaixadas o portal abre
##   e leva à Arena, onde o chefe da terra espera (o colosso daquele bioma acordado mais cedo; na Terra
##   do Sino, a Sentinela do Sino Velho). Vencer na Arena dá a relíquia antes da hora e deixa o
##   colosso mais fraco quando ele subir à noite.
## - De 4 a 6 acampamentos de monstros (um grande, dois médios, o resto pequenos), cada um de um tipo
##   (saqueadores, toca, forte, círculo de pedras e os da terra: brasa, lodo, gelo), que voltam a cada amanhecer.
##   Grande: 10 a 18 guardas e um elite; médio: 8 e um elite; pequeno: 4 e um elite (ver TAMANHOS).
## O estado fica em Game.unlocks ("pilar:<terra>:<i>", "peca:<terra>:<i>", "encaixe:<terra>:<i>",
## "arena:<terra>"), que já vai no salvamento e na rede. Quem decide é o anfitrião (ou o jogo solo).
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const BossScript = preload("res://scripts/boss.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const Elementos = preload("res://scripts/elementos.gd")
const ArmaCaidaScript = preload("res://scripts/arma_caida.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")

const ARTEFATOS := {
	"sino": {"nome": "Coroa do Sino Velho", "do": "da Coroa do Sino Velho", "peca": "Lasca da Coroa", "cor": Color(1.0, 0.8, 0.4)},
	"bosque": {"nome": "Coração de Eco", "do": "do Coração de Eco", "peca": "Lasca de Eco", "cor": Color(0.8, 0.6, 1.0)},
	"cinzas": {"nome": "Tear de Brasa", "do": "do Tear de Brasa", "peca": "Fuso de Brasa", "cor": Color(1.0, 0.5, 0.2)},
	"gelo": {"nome": "Concha Estelar", "do": "da Concha Estelar", "peca": "Escama Estelar", "cor": Color(0.6, 0.85, 1.0)},
	"charco": {"nome": "Cálice do Lodo", "do": "do Cálice do Lodo", "peca": "Caco do Cálice", "cor": Color(0.6, 0.85, 0.4)},
}
const CUSTO_PILAR := {"brasa": 2}
## Tipos de acampamento: nome (no minimapa e no bestiário de lugares) e a tropa de cada um. Os guardas
## comuns saem da "tropa" em ordem (repetindo do começo quando acaba), e todo acampamento tem um elite.
## Cada um tem um visual próprio em _montar_acampamento.
const ACAMPAMENTOS := {
	"saqueadores": {"nome": "Acampamento de Saqueadores", "tropa": ["enfumado", "rastejante", "cuspidor", "enfumado", "bruto", "rastejante"]},
	"toca": {"nome": "Toca dos Rastejantes", "tropa": ["rastejante", "rastejante", "rastejante", "cuspidor"]},
	"forte": {"nome": "Forte de Paliçada", "tropa": ["bruto", "enfumado", "enfumado", "cuspidor"]},
	"circulo": {"nome": "Círculo de Névoa", "tropa": ["vulto", "vulto", "cuspidor", "enfumado"]},
	"brasa": {"nome": "Fogueira dos Pavios", "tropa": ["pavio", "pavio", "pavio", "bruto", "cuspidor"]},
	"lodo": {"nome": "Poça do Lodo", "tropa": ["lodinho", "lodinho", "rastejante", "lodinho", "cuspidor"]},
	"gelo": {"nome": "Abrigo da Geada", "tropa": ["cuspidor", "bruto", "enfumado", "cuspidor", "vulto"]},
}
## Tamanhos: quantos guardas comuns (sorteado entre os dois números, fixo pela semente do mundo) e até
## onde eles se espalham. Além deles, todo acampamento tem um elite. Na Terra do Sino, a primeira e mais
## perto da vila, o grande fica no lado de baixo (GRANDE_SINO).
const TAMANHOS := {
	"pequeno": {"guardas": Vector2i(4, 4), "raio": 6.0},
	"medio": {"guardas": Vector2i(8, 8), "raio": 8.5},
	"grande": {"guardas": Vector2i(10, 18), "raio": 11.0},
}
const GRANDE_SINO := Vector2i(10, 13)
const ELITE_ACAMPAMENTO := "capitao"
## Terra cujo acampamento "forte" usa o forte novo do kit acf_* (Ruína do Sino Velho).
const FORTE_PINTADO_TERRA := "sino"
const FortePintado = preload("res://scripts/forte_acampamento.gd")
## Tipos de acampamento que cada terra sorteia (o primeiro da lista, o da terra, aparece sempre).
const TIPOS_DA_TERRA := {
	"sino": ["saqueadores", "forte", "toca", "circulo"],
	"bosque": ["toca", "saqueadores", "forte", "circulo"],
	"cinzas": ["brasa", "forte", "saqueadores", "circulo"],
	"gelo": ["gelo", "circulo", "forte", "saqueadores"],
	"charco": ["lodo", "toca", "circulo", "saqueadores"],
}
## Quantos acampamentos em cada terra.
## Pedra em pé do Círculo de Névoa em cada terra: [peça, altura em relação à coluna quebrada].
const PEDRA_CIRCULO := {"gelo": ["rec_bloco_gelo", 0.9], "cinzas": ["cz_obelisco", 1.0], "charco": ["lg_coluna", 1.0], "bosque": ["lg_coluna", 1.0]}
const N_ACAMPAMENTOS := {"sino": 4, "bosque": 6, "cinzas": 6, "gelo": 6, "charco": 5}
## Animais selvagens de cada terra: [tipo, quantos no bando]. Voltam a cada amanhecer, como os acampamentos.
const FAUNA := {
	"sino": [["carneiro", 3], ["carneiro", 3], ["potro", 2], ["carneiro", 2], ["cervo_musgo", 2]],
	"bosque": [["javali", 2], ["javali", 2], ["lobo", 3], ["javali", 2], ["cervo_musgo", 3]],
	"cinzas": [["urso_cinza", 1], ["urso_cinza", 1], ["urso_cinza", 1], ["cervo_brasa", 2]],
	"gelo": [["lhama", 3], ["lhama", 3], ["lobo", 3], ["lhama", 2], ["cervo_gelo", 3]],
	"charco": [["javali", 2], ["javali", 2]],
}
## Bandos soltos entre os acampamentos, para o mapa não ficar vazio: [tipo, quantos], pelo bioma de onde
## o bando cai. Voltam a cada amanhecer, como os acampamentos. Os de um só são os grandes (mais raros).
const BANDOS := {
	"campina": [["espantalho", 2], ["lobo_musgo", 2], ["vespa", 3], ["javali_musgo", 2], ["brumeiro", 2], ["besouro_musgo", 1], ["lobo_musgo", 3]],
	"bosque": [["aranha_musgo", 2], ["lobo_musgo", 3], ["planta_boca", 2], ["fungo_musgo", 2], ["vespa", 3], ["javali_musgo", 2], ["besouro_musgo", 2], ["ente_musgo", 1]],
	"canion": [["lagarto_gola", 3], ["abutre", 2], ["besouro_musgo", 2], ["lobo_brasa", 3], ["tatu_rocha", 1], ["javali_brasa", 2], ["golem_minerio", 1]],
	"pedreira": [["tatu_rocha", 2], ["besouro_brasa", 2], ["golem_minerio", 1], ["javali_brasa", 2], ["lagarto_gola", 2], ["fungo_musgo", 2], ["abutre", 2], ["lobo_brasa", 3]],
	"cinzas": [["salamandra", 2], ["lobo_brasa", 3], ["morcego_cinza", 3], ["besouro_brasa", 2], ["ente_brasa", 1], ["javali_brasa", 2], ["vulcao", 1]],
	"salinas": [["marujo_sal", 2], ["serpente_sal", 2], ["caranguejo", 3], ["lagosta", 2], ["casco_coral", 2], ["brumeiro", 3]],
	"gelo": [["tigre_gelo", 1], ["lobo_gelo", 3], ["ieti", 1], ["fungo_gelo", 2], ["javali_gelo", 2], ["tigre_gelo", 2], ["besouro_gelo", 2], ["ente_gelo", 1]],
	"charco": [["jacare_lodo", 1], ["peixe_homem", 3], ["mosquito", 3], ["brumeiro", 3], ["planta_boca", 2], ["casco_coral", 2], ["fungo_musgo", 2], ["jacare_lodo", 2], ["lagosta", 2]],
}
## Bandos da beira do mar (areia), em qualquer terra.
const BANDOS_PRAIA := [["caranguejo", 3], ["marujo_sal", 2], ["peixe_homem", 2], ["lagosta", 2], ["serpente_sal", 1], ["caranguejo", 2]]
## Quantos bandos em cada terra: [no meio da terra, na praia].
const N_BANDOS := {"sino": [7, 3], "bosque": [11, 3], "cinzas": [11, 3], "gelo": [11, 3], "charco": [8, 4]}
const BANDO_DISTANCIA := 26.0
## Bandos a mais, postos onde o mapa ficou vazio: cada um começa pedindo VAZIO_DISTANCIA m livres de tudo
## que já tem lugar (acampamento, pilar, fauna, outro bando) e só depois aceita menos.
const N_BANDOS_VAZIO := {"sino": 4, "bosque": 7, "cinzas": 7, "gelo": 7, "charco": 5}
const VAZIO_DISTANCIA := 60.0
## As Arenas ficam bem abaixo do mar de névoa, uma ao lado da outra (ninguém chega andando).
const ARENA_Y := -150.0
const ARENA_RAIO := 20.0
## O chefe da Arena tem esta fração da vida do colosso.
const VIDA_ARENA := 0.75
## Vencido na Arena, o colosso sobe à noite com esta fração da vida.
const ENFRAQUECIDO := 0.7
## Segundos sem ninguém na Arena até o chefe voltar a dormir (e a luta recomeçar do zero).
const ESQUECE := 15.0
## Pedaço do minimapa que a pista de um pilar marca (raio em metros).
const PISTA_RAIO := 22.0
## Raio do disco de pedra do Portal do Guardião.
const PORTAL_RAIO := 4.6
## Quanto o portal pode virar para os lados (radianos): a câmera olha sempre do sul e o vórtice tem de aparecer.
const PORTAL_GIRO := 0.55
const RECOMPENSA_SINO := {"brasa": 20, "sal": 10}
## Ilhotas (relevo.ilhotas, de bote): o baú do náufrago, o ninho (guardas e um baú) e o santuário
## (uma Bênção do Sino de graça, uma vez por temporada: "segredo:<ilhota>" em Game.unlocks).
const LOOT_NAUFRAGO := {"brasa": Vector2i(10, 16), "sal": Vector2i(5, 9), "pedra": Vector2i(6, 10), "madeira": Vector2i(6, 10)}
const LOOT_NINHO := {"brasa": Vector2i(12, 20), "sal": Vector2i(3, 6)}
const GUARDAS_NINHO := ["bruto", "cuspidor", "cuspidor", "rastejante", "enfumado", "bruto_elite"]

var main
## Por terra: {"nome", "chefe", "pilares": [Ponto], "pecas": [Ponto], "pistas": [Vector3],
##   "portal": Ponto, "encaixes": [Node3D], "arena": Vector3, "saida": Ponto, "acampamentos": [{"pos", "tamanho", "tipo"}]}
var terras := {}
## Ilhotas montadas: [{"id", "tipo", "nome", "centro", "no"}].
var ilhotas: Array = []
## Chefe vivo em cada Arena (só no anfitrião).
var chefes := {}
## Passagem de cada forte, que fica livre de pedra e árvore (pedras.gd e acampamento_solido.gd): [de dentro, de fora].
var entradas: Array = []
## Poças dos acampamentos do lodo: [posição, raio]. O chão as pinta junto com os cantos (cantos.gd).
var pocas: Array = []
var _vazia := {}
## Último estado mostrado ("?" = nada ainda: a primeira passada tem de apagar o fogo dos pilares e os véus).
const NUNCA := "?"
var _estado := NUNCA
var _t := 0.0


class Ponto extends Node3D:
	var hit_radius := 1.6


func montar() -> void:
	var k := 0
	for t in main.TERRAS:
		main._andou(float(k) / main.TERRAS.size())
		var id := String(t["id"])
		var terra: Dictionary = {}
		for rt in main.relevo.terras:
			if rt["id"] == id:
				terra = rt
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s" % [main.semente, id])
		var d := {"nome": t["nome"], "chefe": t["chefe"], "pilares": [], "pecas": [], "pistas": [], "encaixes": [], "acampamentos": []}
		terras[id] = d
		var usados: Array = []
		# acampamentos primeiro (o grande guarda uma das peças): o tipo da terra primeiro, depois os
		# outros embaralhados, sem repetir enquanto der
		var tipos: Array = TIPOS_DA_TERRA.get(id, ["saqueadores"]).duplicate()
		var resto: Array = tipos.slice(1)
		for i in range(resto.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = resto[i]
			resto[i] = resto[j]
			resto[j] = tmp
		tipos = [tipos[0]] + resto
		var n_camp: int = N_ACAMPAMENTOS.get(id, 3)
		for ci in n_camp:
			var tam: String = "grande" if ci == 0 else ("medio" if ci <= 2 else "pequeno")
			var tipo: String = tipos[ci % tipos.size()]
			var pos := _sortear(terra, rng, usados, 40.0)
			if pos != Vector3.INF:
				# a toca, a laje e as poças são planas: em ladeira, metade enterrava e metade pairava
				pos = _no_plano(terra, pos, 5.0, 1.0, usados)
				# quantos guardas: rng próprio, para não mudar o resto do sorteio do mundo
				var rng_n := RandomNumberGenerator.new()
				rng_n.seed = hash("%d:%s:guardas:%d" % [main.semente, id, ci])
				var faixa: Vector2i = GRANDE_SINO if tam == "grande" and id == "sino" else TAMANHOS[tam]["guardas"]
				d["acampamentos"].append({"pos": pos, "tamanho": tam, "tipo": tipo, "n": rng_n.randi_range(faixa.x, faixa.y)})
				_montar_acampamento(id, pos, tam, rng, tipo)
		for i in 3:
			var pos: Vector3
			if i == 0 and not d["acampamentos"].is_empty():
				# junto do acampamento grande, do lado longe da trilha e da água
				var c: Vector3 = d["acampamentos"][0]["pos"]
				pos = Vector3.INF
				var a0 := rng.randf() * TAU
				for j in 8:
					var a := a0 + TAU * j / 8.0
					var q := c + Vector3(cos(a), 0, sin(a)) * 4.0
					if main.dist_trilha(q) >= 8.0 and main.relevo.dist_costa(q) < -10.0 and main.relevo.inclinacao(q) < 0.3:
						pos = q
						break
				if pos == Vector3.INF:
					pos = _sortear(terra, rng, usados, 46.0)
			else:
				pos = _sortear(terra, rng, usados, 46.0)
			if pos == Vector3.INF:
				continue
			d["pecas"].append(_peca(id, i, pos))
			var a := rng.randf() * TAU
			d["pistas"].append(pos + Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, PISTA_RAIO * 0.6))
		# objetivos no fim dos ramais (relevo._ramais): a trilha estreita leva até eles
		var fins: Array = []
		for rf in main.relevo.ramais_fins:
			if rf["terra"] == id:
				fins.append(rf["pos"])
		for i in 3:
			var pos := Vector3.INF
			if i < fins.size():
				pos = _perto_do_fim(terra, fins[i], usados)
			if pos == Vector3.INF:
				pos = _sortear(terra, rng, usados, 46.0)
			if pos != Vector3.INF:
				pos = _no_plano(terra, pos, 2.2, 0.7, usados)
				d["pilares"].append(_pilar(id, i, pos))
		var pp := Vector3.INF
		if fins.size() > 3:
			pp = _perto_do_fim(terra, fins[3], usados)
		if pp == Vector3.INF:
			pp = _sortear(terra, rng, usados, 46.0)
		if pp != Vector3.INF:
			pp = _no_plano(terra, pp, PORTAL_RAIO, 1.2, usados)
			d["portal"] = _portal(id, pp)
		d["fauna"] = []
		for f in FAUNA.get(id, []):
			var fp := _sortear(terra, rng, usados, 18.0)
			if fp != Vector3.INF:
				d["fauna"].append({"pos": fp, "tipo": f[0], "n": int(f[1])})
		d["bandos"] = _sortear_bandos(id, terra, usados)
		d["arena"] = Vector3(-240.0 + 120.0 * k, ARENA_Y, 140.0)
		_montar_arena(id, d)
		k += 1
	_montar_ilhotas()
	_atualizar()


## Um lugar firme logo depois do fim de um ramal (a trilha chega a uns 7 m dele: o objetivo não fica
## em cima do caminho). Vector3.INF se não houver.
func _perto_do_fim(terra: Dictionary, fim: Vector3, usados: Array) -> Vector3:
	for k in 16:
		var a := TAU * k / 16.0
		var p := fim + Vector3(cos(a), 0, sin(a)) * (7.0 + (k % 3) * 1.5)
		if main.relevo.dist_terra(p, terra) > -10.0 or main.altura(p) < RelevoScript.MAR_NIVEL + 2.0:
			continue
		if main.relevo.inclinacao(p) > 0.25 or main.em_lago(p, 4.0) or main.dist_trilha(p) < 6.5:
			continue
		var ok := true
		for o in usados:
			if Util.flat_dist(p, o) < 30.0:
				ok = false
		if ok:
			usados.append(p)
			return p
	return Vector3.INF


## O lugar sorteado olha só a inclinação no meio: na beira de um barranco, metade do portal ficava no ar, com o
## destaque escorrendo pela encosta. Procura o chão plano mais perto (até 40 m), sem sortear nada, para não
## mudar o resto do mapa; se não houver, fica no menos torto.
func _no_plano(terra: Dictionary, pos: Vector3, raio: float, folga: float, usados: Array) -> Vector3:
	var melhor := pos
	var menor: float = main.relevo.desnivel(pos, raio)
	if menor <= folga:
		return pos
	var ocupados: Array = main.travessia.pontos_ocupados() + main.ruinas.pontos_ocupados()
	for anel in range(1, 21):
		for k in 16:
			var p := pos + Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0)) * anel * 2.0
			var t: float = main.relevo.desnivel(p, raio)
			if t >= menor or main.altura(p) < RelevoScript.MAR_NIVEL + 2.0 or main.relevo.dist_terra(p, terra) > -10.0:
				continue
			if main.em_lago(p, 5.0) or main.dist_trilha(p) < 6.5 + raio * 0.5:
				continue
			if usados.any(func(o): return o != pos and Util.flat_dist(p, o) < 20.0) or ocupados.any(func(o): return Util.flat_dist(p, o) < 14.0):
				continue
			if main.regioes.any(func(g): return Util.flat_dist(p, g["centro"]) < float(g["raio"]) * 0.8) or main.relevo.rampas.any(func(g): return Util.flat_dist(p, g["pe"]) < 16.0):
				continue
			melhor = p
			menor = t
		if menor <= folga:
			break
	var i := usados.find(pos)
	if i >= 0:
		usados[i] = melhor
	return melhor


## Quanto da entrada do forte fica livre, por dentro e por fora do portão (m).
const ENTRADA_DENTRO := 4.0
const ENTRADA_FORA := 6.0
## Quanto as peças do acampamento se afastam do centro depois de postas, por tamanho.
const ABRE := {"pequeno": 0.85, "medio": 1.0, "grande": 1.3}


## Raio da muralha do forte (o mesmo do forte antigo depois de abrir: pequeno 8,1 m, médio 11, grande 16,3).
static func raio_forte(tam: String) -> float:
	var n_tam: int = {"pequeno": 1, "medio": 2, "grande": 3}[tam]
	return (8.0 + n_tam * 1.5) * float(ABRE[tam])


## Um ponto bom dentro da terra: chão firme, longe da água, das trilhas, das rampas, das regiões
## (acampamento e baú do meio) e dos outros pontos já sorteados. Vector3.INF se não achar.
func _sortear(terra: Dictionary, rng: RandomNumberGenerator, usados: Array, dist_min: float) -> Vector3:
	# bem espalhados (achar tudo leva a percorrer a terra); se não couber, aperta aos poucos
	for f in [1.0, 0.75, 0.5, 0.3]:
		var p := _sortear_uma(terra, rng, usados, dist_min * f)
		if p != Vector3.INF:
			return p
	return Vector3.INF


func _sortear_uma(terra: Dictionary, rng: RandomNumberGenerator, usados: Array, dist_min: float) -> Vector3:
	var formas: Array = terra["formas"]
	var ocupados: Array = main.travessia.pontos_ocupados() + main.ruinas.pontos_ocupados()
	for tentativa in 600:
		var f: Array = formas[rng.randi() % formas.size()]
		var u := rng.randf()
		var base: Vector3 = (f[0] as Vector3).lerp(f[1], u)
		var raio: float = lerpf(float(f[2]), float(f[3]), u)
		var a := rng.randf() * TAU
		var p := base + Vector3(cos(a), 0, sin(a)) * sqrt(rng.randf()) * raio
		p.y = 0.0
		if main.relevo.dist_terra(p, terra) > -14.0:
			continue
		if Vector2(p.x, p.z).length() < 70.0 or Vector2(p.x, p.z).length() > main.MAPA_RAIO - 20.0:
			continue
		if main.altura(p) < RelevoScript.MAR_NIVEL + 2.0 or main.relevo.inclinacao(p) > 0.22 or main.relevo.areia(p) > 0.3:
			continue
		if main.dist_trilha(p) < 8.0 or main.em_lago(p, 5.0):
			continue
		var ok := true
		for r in main.regioes:
			if Util.flat_dist(p, r["centro"]) < float(r["raio"]) * 0.8:
				ok = false
		for rp in main.relevo.rampas:
			if Util.flat_dist(p, rp["pe"]) < 16.0:
				ok = false
		for o in ocupados:
			if Util.flat_dist(p, o) < 14.0:
				ok = false
		for o in usados:
			if Util.flat_dist(p, o) < dist_min:
				ok = false
		if not ok:
			continue
		usados.append(p)
		return p
	return Vector3.INF


## Bandos soltos de uma terra: [{"pos", "tipo", "n"}]. Sorteio próprio, no fim, para não mexer no
## lugar de nada que já existia no mapa; o tipo sai do bioma do ponto, na vez de cada um da lista.
func _sortear_bandos(id: String, terra: Dictionary, usados: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s:bandos" % [main.semente, id])
	var r: Array = []
	var vez := {}
	var quantos: Array = N_BANDOS.get(id, [0, 0])
	var normais := int(quantos[0])
	for i in normais + int(N_BANDOS_VAZIO.get(id, 0)):
		var p := _sortear(terra, rng, usados, BANDO_DISTANCIA if i < normais else VAZIO_DISTANCIA)
		if p == Vector3.INF:
			break
		var pl = main.plateau_at(p)
		var bioma := String(pl["bioma"]) if pl != null else ""
		if not BANDOS.has(bioma):
			continue
		var lista: Array = BANDOS[bioma]
		if not vez.has(bioma):
			vez[bioma] = rng.randi() % lista.size()
		var b: Array = lista[int(vez[bioma]) % lista.size()]
		vez[bioma] += 1
		r.append({"pos": p, "tipo": b[0], "n": int(b[1])})
	var praia: Array = []
	for i in int(quantos[1]):
		var p := _sortear_praia(terra, rng, praia)
		if p != Vector3.INF:
			var b: Array = BANDOS_PRAIA[(i + rng.randi() % 2) % BANDOS_PRAIA.size()]
			r.append({"pos": p, "tipo": b[0], "n": int(b[1])})
	return r


## Um ponto de areia firme na costa da terra, longe da vila e dos outros bandos de praia.
func _sortear_praia(terra: Dictionary, rng: RandomNumberGenerator, usados: Array) -> Vector3:
	var formas: Array = terra["formas"]
	for tentativa in 400:
		var f: Array = formas[rng.randi() % formas.size()]
		var u := rng.randf()
		var base: Vector3 = (f[0] as Vector3).lerp(f[1], u)
		var a := rng.randf() * TAU
		var p := base + Vector3(cos(a), 0, sin(a)) * lerpf(float(f[2]), float(f[3]), u) * rng.randf_range(0.8, 1.05)
		p.y = 0.0
		var d := Vector2(p.x, p.z).length()
		if d < 90.0 or d > main.MAPA_RAIO - 15.0 or main.relevo.areia(p) < 0.4:
			continue
		if main.altura(p) < RelevoScript.MAR_NIVEL + 0.8 or main.relevo.inclinacao(p) > 0.3 or main.em_lago(p, 4.0):
			continue
		var ok := true
		for o in usados:
			if Util.flat_dist(p, o) < 45.0:
				ok = false
		if ok:
			usados.append(p)
			return p
	return Vector3.INF


## Lugares que o cenário e os recursos não podem cobrir.
func pontos_ocupados() -> Array:
	var r: Array = []
	for id in terras:
		var d: Dictionary = terras[id]
		for n in d["pilares"] + d["pecas"]:
			r.append(n.global_position)
		if d.has("portal"):
			r.append(d["portal"].global_position)
		for c in d["acampamentos"]:
			r.append(c["pos"])
			var cinzas_kit: bool = id == "cinzas" and c["tipo"] in ["forte", "saqueadores"]
			if (c["tipo"] == "forte" and id == FORTE_PINTADO_TERRA) or cinzas_kit:
				# o forte novo ocupa o círculo todo (e a volta das ruínas de fora): pontos a cada 1,4 m,
				# para nenhuma árvore, pedra ou recurso nascer dentro da muralha ou na fogueira
				# (o acampamento das Cinzas também, desde que ficou maior)
				var rf := raio_forte(String(c["tamanho"])) + 4.0
				if cinzas_kit:
					rf = raio_cinzas({"pequeno": 1, "medio": 2, "grande": 3}[String(c["tamanho"])]) + 2.0
				var passo := 1.4
				var nf := int(rf / passo)
				for ix in range(-nf, nf + 1):
					for iz in range(-nf, nf + 1):
						var q := Vector3(ix * passo, 0, iz * passo)
						if q.length() <= rf:
							r.append(c["pos"] + q)
	for il in ilhotas:
		r.append(il["centro"])
	return r


## Está numa das Arenas (debaixo do mapa)?
func na_arena(pos: Vector3) -> bool:
	return terra_da_arena(pos) != ""


## A terra dona da Arena onde fica este ponto ("" fora delas).
func terra_da_arena(pos: Vector3) -> String:
	if pos.y > ARENA_Y + 50.0:
		return ""
	for id in terras:
		if terras[id].has("arena") and Util.flat_dist(pos, terras[id]["arena"]) < ARENA_RAIO + 12.0:
			return id
	return ""


func estacoes() -> Array:
	var r: Array = []
	for id in terras:
		var d: Dictionary = terras[id]
		for n in d["pilares"]:
			r.append(n)
		for n in d["pecas"]:
			if not peca_achada(id, int(n.get_meta("i"))):
				r.append(n)
		if d.has("portal"):
			r.append(d["portal"])
			r.append(d["saida"])
	for il in ilhotas:
		if il["tipo"] == "segredo":
			r.append(il["no"])
	return r


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("explora")


func pilar_aceso(id: String, i: int) -> bool:
	return Game.unlocks.has("pilar:%s:%d" % [id, i])


func peca_achada(id: String, i: int) -> bool:
	return Game.unlocks.has("peca:%s:%d" % [id, i])


func encaixada(id: String, i: int) -> bool:
	return Game.unlocks.has("encaixe:%s:%d" % [id, i])


func portal_aberto(id: String) -> bool:
	for i in 3:
		if not encaixada(id, i):
			return false
	return true


func arena_vencida(id: String) -> bool:
	return Game.unlocks.has("arena:" + id)


## O colosso deste tipo já foi vencido numa Arena (sobe mais fraco à noite)?
func chefe_vencido(kind: String) -> bool:
	for id in terras:
		if terras[id]["chefe"] == kind and arena_vencida(id):
			return true
	return false


func pecas_na_mao(id: String) -> int:
	var n := 0
	for i in 3:
		if peca_achada(id, i) and not encaixada(id, i):
			n += 1
	return n


func pilares_acesos(id: String) -> int:
	var n := 0
	for i in 3:
		if pilar_aceso(id, i):
			n += 1
	return n


func texto_prompt(n) -> String:
	var id := String(n.get_meta("terra"))
	if n.get_meta("explora") == "segredo":
		return "Santuário Afogado (já respondeu)" if Game.unlocks.has("segredo:" + id) else "F: tocar o sininho do Santuário Afogado"

	var art: Dictionary = ARTEFATOS[id]
	match String(n.get_meta("explora")):
		"pilar":
			return "Pilar de Brasa aceso" if pilar_aceso(id, int(n.get_meta("i"))) else "F: acender o Pilar de Brasa (%s)" % Game.cost_str(CUSTO_PILAR)
		"peca":
			return "F: pegar %s" % art["peca"]
		"portal":
			if arena_vencida(id):
				return "Portal do Guardião (o guardião já caiu)"
			if portal_aberto(id):
				return "F: entrar na Arena (%s)" % terras[id]["nome"]
			if pecas_na_mao(id) > 0:
				return "F: encaixar %d peça(s) %s" % [pecas_na_mao(id), art["do"]]
			return "Portal do Guardião: faltam peças %s" % art["do"]
		"saida":
			return "F: sair da Arena"
	return ""


func interagir(who, n) -> void:
	var id := String(n.get_meta("terra"))
	if n.get_meta("explora") == "segredo":
		_santuario(id)
		return
	var d: Dictionary = terras[id]
	var art: Dictionary = ARTEFATOS[id]
	match String(n.get_meta("explora")):
		"pilar":
			var i := int(n.get_meta("i"))
			if pilar_aceso(id, i):
				main.menu.open("Pilar de Brasa", "O pilar arde. %s" % _texto_pistas(id), [main._opt("Fechar", true, Callable())])
				return
			main.menu.open("Pilar de Brasa", "Um pilar antigo de %s, com um braseiro apagado no alto.\nAceso, ele mostra no mapa onde procurar uma peça %s. Com os três acesos, mostra também o Portal do Guardião.\nCusta %s." % [d["nome"], art["do"], Game.cost_str(CUSTO_PILAR)], [
				main._opt("Acender o pilar", Game.can_pay(CUSTO_PILAR), acender.bind(id, i), Color(1.0, 0.6, 0.3)),
				main._opt("Agora não", true, Callable()),
			])
		"peca":
			pegar(id, int(n.get_meta("i")))
		"portal":
			if arena_vencida(id):
				main.menu.open("Portal do Guardião", "%s está completo e o guardião (%s) já caiu." % [art["nome"], d["nome"]], [main._opt("Fechar", true, Callable())])
				return
			if portal_aberto(id):
				main.menu.open("Portal do Guardião", "%s brilha inteiro no mecanismo. Do outro lado, o guardião (%s) espera: %s.\nQuem entrar luta com ele na Arena." % [art["nome"], d["nome"], _nome_chefe(id)], [
					main._opt("Entrar na Arena", true, entrar.bind(who, id), Color(1.0, 0.7, 0.4)),
					main._opt("Ainda não", true, Callable()),
				])
				return
			var tem := 0
			for i in 3:
				if encaixada(id, i):
					tem += 1
			if pecas_na_mao(id) > 0:
				main.menu.open("Portal do Guardião", "Um arco de pedra com três encaixes vazios. As peças %s que o grupo achou cabem neles (%d de 3 encaixadas)." % [art["do"], tem], [
					main._opt("Encaixar as peças", true, encaixar.bind(id), art["cor"]),
					main._opt("Agora não", true, Callable()),
				])
				return
			main.menu.open("Portal do Guardião", "Um arco de pedra com três encaixes (%d de 3 com peça). Faltam peças %s, espalhadas por %s.\nOs Pilares de Brasa mostram onde procurar (%d de 3 acesos)." % [tem, art["do"], d["nome"], pilares_acesos(id)], [main._opt("Entendi", true, Callable())])
		"saida":
			sair(who, id)


## Santuário Afogado: um sininho velho entre pedras. Tocado, o Sino-Brasa responde com uma bênção
## que o grupo ainda não tem (uma vez por ilhota e por temporada).
func _santuario(id: String) -> void:
	if Game.unlocks.has("segredo:" + id):
		main.menu.open("Santuário Afogado", "O sininho está mudo. Ele já respondeu nesta temporada.", [main._opt("Fechar", true, Callable())])
		return
	var livres: Array = []
	for b in Game.BENCAOS:
		if not main.tem_bencao(b):
			livres.append(b)
	Game.unlocks["segredo:" + id] = true
	Fx.play("sino", 4.0, 0.0)
	if livres.is_empty():
		Game.add("brasa", 20)
		main.aviso_para_todos("O sininho do santuário tocou: o Sino-Brasa já tinha todas as bênçãos e mandou 20 brasas.", true)
	else:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s:bencao" % [main.semente, id])
		main.receber_bencao(String(livres[rng.randi() % livres.size()]))
	_atualizar()


func _texto_pistas(id: String) -> String:
	var n := pilares_acesos(id)
	if n >= 3:
		return "Os três pilares ardem: o minimapa mostra onde estão as peças e o Portal do Guardião."
	return "O minimapa marca onde procurar %d peça(s). Acenda os três para achar o Portal do Guardião." % n


func _nome_chefe(id: String) -> String:
	return BossScript.NAMES.get(terras[id]["chefe"], "o guardião")


func acender(id: String, i: int) -> void:
	if pilar_aceso(id, i) or not Game.pay_cost(CUSTO_PILAR):
		return
	Game.unlocks["pilar:%s:%d" % [id, i]] = true
	Fx.play("forja")
	var txt := "Um Pilar de Brasa de %s acendeu (%d de 3): o minimapa marca onde procurar uma peça %s." % [terras[id]["nome"], pilares_acesos(id), ARTEFATOS[id]["do"]]
	if pilares_acesos(id) >= 3:
		txt = "Os três Pilares de Brasa de %s ardem! O minimapa mostra o Portal do Guardião, a %s da vila." % [terras[id]["nome"], main.rumo(Vector3.ZERO, terras[id]["portal"].global_position)]
	main.aviso_para_todos(txt, pilares_acesos(id) >= 3)
	_atualizar()


func pegar(id: String, i: int) -> void:
	if peca_achada(id, i):
		return
	Game.unlocks["peca:%s:%d" % [id, i]] = true
	Fx.play("bau")
	var achadas := 0
	for k in 3:
		if peca_achada(id, k):
			achadas += 1
	main.aviso_para_todos("%s encontrada (%d de 3)! Leve ao Portal do Guardião (%s)." % [ARTEFATOS[id]["peca"], achadas, terras[id]["nome"]], achadas >= 3)
	_atualizar()


func encaixar(id: String) -> void:
	var n := 0
	for i in 3:
		if peca_achada(id, i) and not encaixada(id, i):
			Game.unlocks["encaixe:%s:%d" % [id, i]] = true
			n += 1
	if n == 0:
		return
	Fx.play("construir")
	if portal_aberto(id):
		Fx.play("sino", 0.0, 0.0)
		Fx.shake(0.4)
		main.aviso_para_todos("%s está completo! O Portal do Guardião (%s) se abriu: %s espera na Arena." % [ARTEFATOS[id]["nome"], terras[id]["nome"], _nome_chefe(id)], true)
	else:
		main.aviso_para_todos("Peça encaixada no Portal do Guardião (%s)." % terras[id]["nome"], false)
	_atualizar()


func entrar(who, id: String) -> void:
	if not portal_aberto(id) or arena_vencida(id):
		return
	var d: Dictionary = terras[id]
	_teleportar(who, d["arena"] + Vector3(0, 0.5, ARENA_RAIO - 4.0))
	Fx.play("noite", -6.0, 0.0)
	_acordar(id)


func sair(who, id: String) -> void:
	var portal: Node3D = terras[id]["portal"]
	var frente := portal.global_transform.basis.z
	_teleportar(who, portal.global_position + frente * 3.0 + Vector3(0, 0.6, 0))


func _teleportar(who, pos: Vector3) -> void:
	if not na_arena(pos):
		pos.y = maxf(pos.y, main.altura(pos) + 0.6)
	who.ir_para(pos)
	if who.remoto:
		Rede.teleportar.rpc_id(who.peer_id, pos)


## O chefe acorda na Arena quando alguém entra (no anfitrião).
func _acordar(id: String) -> void:
	if Rede.cliente() or arena_vencida(id):
		return
	if is_instance_valid(chefes.get(id)):
		return
	var d: Dictionary = terras[id]
	var e = BossScript.new()
	e.main = main
	e.kind = d["chefe"]
	e.variante = Elementos.variante(e.kind, main.tempo)
	e.set_meta("arena", id)
	e.is_guard = true
	e.home = d["arena"] + Vector3(0, 0, -6.0)
	main.add_child(e)
	e.global_position = e.home + Vector3(0, 0.4, 0)
	main._aplicar_dificuldade(e)
	e.max_health *= VIDA_ARENA
	e.health = e.max_health
	e.died.connect(main._on_enemy_died)
	e.died.connect(_chefe_caiu.bind(id))
	chefes[id] = e
	_vazia[id] = 0.0
	Festa.desperta(main, d["arena"] + Vector3(0, 0, -6.0), VfxColossos.paleta(e.kind_fx()), 5.5)
	main.aviso_para_todos("%s acordou na Arena (%s)!" % [e.boss_name(), d["nome"]], true)


func _chefe_caiu(e, id: String) -> void:
	if e.health > 0.0 or arena_vencida(id):
		return
	Game.unlocks["arena:" + id] = true
	_sumir_chamados.call_deferred(id, true)
	var d: Dictionary = terras[id]
	Fx.play("sino", 2.0, 0.0)
	Fx.shake(0.8)
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["colosso"], "colossos")
	var txt := "%s caiu na Arena (%s)!" % [e.boss_name(), d["nome"]]
	if d["chefe"] == "sentinela":
		for k in RECOMPENSA_SINO:
			Game.add(k, int(RECOMPENSA_SINO[k]))
		main.bell.max_health = main.bell.vida_maxima()
		main.bell.health = main.bell.max_health
		txt += "\nA %s volta ao Sino-Brasa: o sino fica 25%% mais resistente. +%s." % [ARTEFATOS[id]["nome"], Game.cost_str(RECOMPENSA_SINO)]
	else:
		Game.add("brasa", 15)
	var arma_id: String = main.arma_do_chefe(String(d["chefe"]))
	if arma_id != "":
		Game.unlocks["arma:" + arma_id] = true
		if main.oficinas["ivo"] >= 3:
			var a = ArmaCaidaScript.new()
			a.arma = arma_id
			main.add_child(a)
			a.global_position = d["arena"] + Vector3(0, 0.2, 0)
			txt += "\nDeixou cair uma arma lendária: %s! Pegue com {interact} (ou depois com o Ivo)." % Game.WEAPONS[arma_id]["nome"]
		else:
			txt += "\nDeixou a relíquia: %s. O Ivo forja a lendária na forja nível 3." % Game.WEAPONS[arma_id]["nome"]
	if d["chefe"] != "sentinela":
		var mat: String = main._material_do_chefe(String(d["chefe"]))
		if mat != "":
			txt += "\n" + mat.strip_edges()
		txt += "\nQuando %s subir da névoa à noite, virá enfraquecido." % e.boss_name()
	main.aviso_para_todos(txt, true)
	_atualizar()


func _process(delta: float) -> void:
	_t += delta
	if int(_t * 2.0) != int((_t - delta) * 2.0):
		_atualizar()
	if Rede.cliente() or main == null:
		return
	# ninguém na Arena: depois de um tempo o chefe volta a dormir
	for id in chefes.keys():
		var e = chefes[id]
		if not is_instance_valid(e):
			chefes.erase(id)
			continue
		var alguem := false
		for p in main.get_tree().get_nodes_in_group("players"):
			if not p.dead and Util.flat_dist(p.global_position, terras[id]["arena"]) < ARENA_RAIO + 6.0 and p.global_position.y < ARENA_Y + 40.0:
				alguem = true
		_vazia[id] = 0.0 if alguem else float(_vazia.get(id, 0.0)) + delta
		if _vazia[id] > ESQUECE:
			chefes.erase(id)
			e.queue_free()
			_sumir_chamados(id, false)


## Os Enfumados e Lodinhos que o chefe da Arena chamou não ficam lá depois dele (nem sobem para a vila).
func _sumir_chamados(id: String, morrem: bool) -> void:
	for n in main.get_tree().get_nodes_in_group("enemies"):
		if String(n.get_meta("da_arena", "")) != id or n.health <= 0.0:
			continue
		if morrem:
			Festa.levado(main, n.global_position, clampf(float(n.hit_radius) * 1.4, 0.7, 1.6))
		n.queue_free()


## Mostra o que mudou (pilar aceso, peça pega, encaixes, portal aberto). Lê só Game.unlocks,
## então serve igual para o convidado, que recebe os desbloqueios pela rede.
func _atualizar() -> void:
	var e := ""
	for k in Game.unlocks:
		var s := String(k)
		if s.begins_with("pilar:") or s.begins_with("peca:") or s.begins_with("encaixe:") or s.begins_with("arena:") or s.begins_with("segredo:"):
			e += s + ";"
	if e == _estado:
		return
	var primeira := _estado == NUNCA  # o jogo acabou de montar: o que já estava aberto aparece aberto, sem festa
	_estado = e
	var festa := not primeira
	for id in terras:
		var d: Dictionary = terras[id]
		for n in d["pilares"]:
			var aceso := pilar_aceso(id, int(n.get_meta("i")))
			if aceso and not n.get_node("Fogo").visible and festa and _de_perto(n):
				Festa.pilar(main, n.global_position)
			n.get_node("Fogo").visible = aceso
			n.get_node("Luz").visible = aceso
		for n in d["pecas"]:
			var pega := peca_achada(id, int(n.get_meta("i")))
			if pega and n.visible and festa and _de_perto(n):
				Festa.artefato(main, n.global_position, ARTEFATOS[id]["cor"], id)
			n.visible = not pega
		for i in d["encaixes"].size():
			var no_vao: Node3D = d["encaixes"][i].get_node("Peca")
			if encaixada(id, i) and not no_vao.visible and festa and _de_perto(no_vao):
				var frente: Vector3 = d["portal"].global_basis.z
				Festa.encaixe(main, no_vao.global_position + frente * 2.6 - Vector3(0, 0.2, 0), no_vao.global_position, ARTEFATOS[id]["cor"])
			no_vao.visible = encaixada(id, i)
		if d.has("portal"):
			var aberto := portal_aberto(id) and not arena_vencida(id)
			d["portal"].get_node("Veu").abrir(aberto, not primeira)
	for il in ilhotas:
		if il["no"] != null:
			var mudo: bool = Game.unlocks.has("segredo:" + String(il["id"]))
			if mudo and il["no"].get_node("Luz").visible and festa and _de_perto(il["no"]):
				Festa.badalada(main, il["no"].global_position, Color(1.0, 0.78, 0.4), 4.5, 1.6)
			il["no"].get_node("Luz").visible = not mudo


## Festa só para quem está por perto: ao continuar um jogo salvo, muita coisa muda de uma vez longe daqui.
func _de_perto(n: Node3D) -> bool:
	return main.player != null and Util.flat_dist(n.global_position, main.player.global_position) < 45.0


# ---------------------------------------------------------------- minimapa

## Pistas e marcos no minimapa (chamado pelo minimapa.gd).
func desenhar(mm) -> void:
	var pulso := 0.5 + 0.5 * absf(sin(Time.get_ticks_msec() / 400.0))
	for il in ilhotas:
		if not mm.visto(il["centro"]):
			continue
		match String(il["tipo"]):
			"bau":
				mm.icone("bau", il["centro"])
			"ninho":
				mm.icone("ninho", il["centro"])
			"segredo":
				var usado := Game.unlocks.has("segredo:" + String(il["id"]))
				mm.icone("segredo", il["centro"], false, false, Color(0.7, 0.7, 0.7, 0.6) if usado else Color.WHITE)
	for id in terras:
		var d: Dictionary = terras[id]
		var cor: Color = ARTEFATOS[id]["cor"]
		for n in d["pilares"]:
			if pilar_aceso(id, int(n.get_meta("i"))) or mm.visto(n.global_position):
				mm.icone("pilar" if pilar_aceso(id, int(n.get_meta("i"))) else "pilar_apagado", n.global_position)
		# cada pilar aceso mostra a região de uma peça
		for i in mini(d["pecas"].size(), d["pistas"].size()):
			if not pilar_aceso(id, i) or peca_achada(id, i):
				continue
			mm.arco(d["pistas"][i], PISTA_RAIO, Color(cor.r, cor.g, cor.b, 0.5 + 0.4 * pulso), 1.5)
			mm.icone("peca", d["pistas"][i], true, false, Color(1, 1, 1, 0.75))
		for n in d["pecas"]:
			if n.visible and mm.visto(n.global_position) and Util.flat_dist(n.global_position, main.player.global_position) < 40.0:
				mm.icone("peca", n.global_position, false, true)
		if d.has("portal") and not arena_vencida(id) and (pilares_acesos(id) >= 3 or mm.visto(d["portal"].global_position)):
			var ab := portal_aberto(id)
			mm.icone("portal", d["portal"].global_position, ab, ab, Color.WHITE if ab else Color(0.72, 0.7, 0.7))
		for c in d["acampamentos"]:
			if mm.visto(c["pos"]):
				mm.icone("acampamento", c["pos"], false, false, Color.WHITE, {"pequeno": 0.75, "medio": 0.9, "grande": 1.1}[c["tamanho"]])


# ---------------------------------------------------------------- acampamentos

## Recoloca os guardas que faltam (no começo e a cada amanhecer, junto com os das regiões).
func povoar_acampamentos(rng: RandomNumberGenerator) -> void:
	for il in ilhotas:
		if il["tipo"] != "ninho" or main.na_nevoa(il["centro"]):
			continue
		var chave_n := "ilhota:%s" % il["id"]
		var vivos_n := 0
		for g in main.guards:
			if g["area"] is String and g["area"] == chave_n and is_instance_valid(g["no"]):
				vivos_n += 1
		for j in range(vivos_n, GUARDAS_NINHO.size()):
			var a := rng.randf() * TAU
			var pos: Vector3 = il["centro"] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, 8.0)
			pos.y = main.altura(pos) + 0.3
			var e = main._make_enemy(GUARDAS_NINHO[j], pos)
			e.is_guard = true
			e.home = pos
			main.guards.append({"area": chave_n, "tipo": GUARDAS_NINHO[j], "no": e})
	var feitas := 0
	for id in terras:
		main._andou(float(feitas) / terras.size())
		feitas += 1
		var d: Dictionary = terras[id]
		for fi in d["fauna"].size():
			var f: Dictionary = d["fauna"][fi]
			if main.na_nevoa(f["pos"]):
				continue
			var chave_f := "fauna:%s:%d" % [id, fi]
			var vivos := 0
			for g in main.guards:
				if g["area"] is String and g["area"] == chave_f and is_instance_valid(g["no"]):
					vivos += 1
			for j in range(vivos, int(f["n"])):
				var a := rng.randf() * TAU
				var pos: Vector3 = f["pos"] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 5.0)
				pos.y = main.altura(pos) + 0.3
				var e = main._make_enemy(String(f["tipo"]), pos)
				e.is_guard = true
				e.home = pos
				e.set_meta("origem", f["pos"])
				main.guards.append({"area": chave_f, "tipo": f["tipo"], "no": e})
		for bi in d["bandos"].size():
			var b: Dictionary = d["bandos"][bi]
			if main.na_nevoa(b["pos"]):
				continue
			var chave_b := "bando:%s:%d" % [id, bi]
			var vivos_b := 0
			for g in main.guards:
				if g["area"] is String and g["area"] == chave_b and is_instance_valid(g["no"]):
					vivos_b += 1
			for j in range(vivos_b, int(b["n"])):
				var a := TAU * j / float(b["n"]) + rng.randf_range(-0.4, 0.4)
				var pos: Vector3 = b["pos"] + Vector3(cos(a), 0, sin(a)) * (rng.randf_range(1.8, 3.5) if int(b["n"]) > 1 else 0.0)
				pos.y = main.altura(pos) + 0.3
				var e = main._make_enemy(String(b["tipo"]), pos)
				e.is_guard = true
				e.home = pos
				e.ronda = Vector3(b["pos"].x, main.altura(b["pos"]), b["pos"].z)
				main.guards.append({"area": chave_b, "tipo": b["tipo"], "no": e})
		for ci in d["acampamentos"].size():
			var c: Dictionary = d["acampamentos"][ci]
			if main.na_nevoa(c["pos"]):
				continue
			var chave := "%s:%d" % [id, ci]
			var tem := 0
			for g in main.guards:
				if g["area"] is String and g["area"] == chave and is_instance_valid(g["no"]):
					tem += 1
			var lista := guardas_do_acampamento(c, id)
			var raio: float = TAMANHOS[c["tamanho"]]["raio"]
			for j in range(tem, lista.size()):
				var a := TAU * j / float(lista.size()) + rng.randf_range(-0.3, 0.3)
				# o elite fica perto do meio; os outros em volta, do anel de dentro ao de fora
				var r := rng.randf_range(2.5, 3.5) if lista[j] == ELITE_ACAMPAMENTO else rng.randf_range(3.0, raio)
				var pos: Vector3 = c["pos"] + Vector3(cos(a), 0, sin(a)) * r
				# acampamento na beira de um paredão: chega o guarda para dentro até achar chão no nível do meio
				var y0: float = main.altura(c["pos"])
				for t in 4:
					if absf(main.altura(pos) - y0) < 2.0 and main.relevo.inclinacao(pos) < 0.45:
						break
					r *= 0.6
					pos = c["pos"] + Vector3(cos(a), 0, sin(a)) * r
				pos.y = main.altura(pos) + 0.3
				var e = main._make_enemy(lista[j], pos)
				e.is_guard = true
				e.home = pos
				main.guards.append({"area": chave, "tipo": lista[j], "no": e})


## Guardas de um acampamento: os comuns da tropa do tipo e, por último, o elite.
## Na terra `terra`, os comuns dão lugar aos daquele bioma (EnemyScript.LOCAIS_DA_TERRA).
func guardas_do_acampamento(c: Dictionary, terra: String = "") -> Array:
	var tropa: Array = ACAMPAMENTOS[c.get("tipo", "saqueadores")]["tropa"]
	var n: int = int(c.get("n", TAMANHOS[c["tamanho"]]["guardas"].x))
	var lista: Array = []
	for j in n:
		lista.append(EnemyScript.do_bioma(String(tropa[j % tropa.size()]), terra, j))
	lista.append(ELITE_ACAMPAMENTO)
	return lista


# ---------------------------------------------------------------- montagem

func _montar_ilhotas() -> void:
	ilhotas.clear()
	for il in main.relevo.ilhotas:
		var c: Vector3 = il["centro"]
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:%s" % [main.semente, il["id"]])
		var d := {"id": il["id"], "tipo": il["tipo"], "nome": il["nome"], "centro": c, "no": null}
		match String(il["tipo"]):
			"bau":
				# destroços de um barco e o baú do náufrago
				var raiz := Node3D.new()
				raiz.set_meta("relevo", true)
				main.add_child(raiz)
				raiz.global_position = Vector3(c.x, main.altura(c), c.z)
				raiz.rotation.y = rng.randf() * TAU
				# destroços do Tripo: casco partido, tábuas e caixas
				Tripo.peca(raiz, "ilh_destrocos", 2.6, Vector3(-3.0, 0, -1.5), 0.7, 5000)
				_bau_da_ilhota(c + Vector3(1.5, 0, 0), LOOT_NAUFRAGO)
			"ninho":
				var raiz := Node3D.new()
				raiz.set_meta("relevo", true)
				main.add_child(raiz)
				raiz.global_position = Vector3(c.x, main.altura(c), c.z)
				for k in 8:
					var a := TAU * k / 8.0 + rng.randf_range(-0.2, 0.2)
					var sp := Vector3(cos(a), 0, sin(a)) * rng.randf_range(9.0, 11.0)
					# estacas com crânio e totens pintados (kit do Meshy) em volta do ninho
					if k % 3 == 2:
						Tripo.peca(raiz, "acp_totem", 2.4, sp, rng.randf() * TAU)
					else:
						Tripo.peca(raiz, "acp_estaca_cranio", 2.2, sp, a + PI / 2.0)
				# fogo de névoa pintado e animado (antes era um cone roxo liso)
				Fx.fogo(raiz, Vector3(0, 0.1, 0), 1.3, false, 6.0, Color(0.6, 0.45, 1.0))
				_bau_da_ilhota(c + Vector3(0, 0, 3.0), LOOT_NINHO)
			"segredo":
				var n := _no(String(il["id"]), "segredo", c)
				n.hit_radius = 2.2
				# santuário do Tripo: pedras em roda e o sininho velho no meio
				Tripo.peca(n, "ilh_santuario", 2.8, Vector3.ZERO, rng.randf() * TAU)
				var luz := OmniLight3D.new()
				luz.name = "Luz"
				luz.light_color = Color(0.7, 0.6, 1.0)
				luz.light_energy = 1.6
				luz.omni_range = 8.0
				luz.position = Vector3(0, 2.5, 0)
				n.add_child(luz)
				Util.sign_label(n, "Santuário Afogado", Vector3(0, 3.4, 0)).modulate = Color(0.8, 0.75, 1.0)
				d["no"] = n
		ilhotas.append(d)


func _bau_da_ilhota(pos: Vector3, loot: Dictionary) -> void:
	var chest = main.ChestScript.new()
	chest.loot = loot
	main.add_child(chest)
	chest.set_meta("relevo", true)
	chest.global_position = Vector3(pos.x, main.altura(pos), pos.z)
	main.chests.append(chest)


func _no(id: String, tipo: String, pos: Vector3) -> Ponto:
	var n := Ponto.new()
	n.set_meta("explora", tipo)
	n.set_meta("terra", id)
	n.set_meta("relevo", true)
	main.add_child(n)
	pos.y = main.altura(pos)
	n.global_position = pos
	return n


func _montar_acampamento(id: String, pos: Vector3, tam: String, rng: RandomNumberGenerator, tipo: String = "saqueadores") -> void:
	var raiz := Node3D.new()
	raiz.set_meta("relevo", true)
	raiz.set_meta("acampamento", tipo)
	main.add_child(raiz)
	raiz.global_position = Vector3(pos.x, main.altura(pos), pos.z)
	raiz.rotation.y = rng.randf() * TAU
	var n_tam := {"pequeno": 1, "medio": 2, "grande": 3}[tam] as int
	if tipo == "forte":
		var r := raio_cinzas(n_tam) * float(ABRE[tam]) if id == "cinzas" else raio_forte(tam)
		var dentro := raiz.to_global(Vector3(r - ENTRADA_DENTRO, 0, 0))
		var fora := raiz.to_global(Vector3(r + ENTRADA_FORA, 0, 0))
		entradas.append([Vector2(dentro.x, dentro.z), Vector2(fora.x, fora.z)])
	if tipo == "forte" and id == FORTE_PINTADO_TERRA:
		# forte da Terra do Sino (Ruína do Sino Velho): portal de pedra e madeira, muralha mista, torres,
		# forja e fogueira com o kit acf_* (scripts/forte_acampamento.gd); já sai no tamanho final e no chão
		FortePintado.montar(main, raiz, raio_forte(tam), n_tam, rng, id)
		return
	if id == "cinzas" and (tipo == "forte" or tipo == "saqueadores"):
		# Campo de Cinzas: acampamento com o kit acampss.fbx (cz_*), como na arte de referência
		_acamp_cinzas(raiz, rng, n_tam, tipo == "forte", float(ABRE[tam]))
		tipo = "pronto"
	match tipo:
		"toca":
			# buraco no chão entre pedras grandes, ossos espalhados, sem fogo
			Util.moldar(Util.buraco(raiz, 3.0, Color(0.1, 0.08, 0.06)), main.relevo.altura_malha, 0.04)
			for i in 4 + n_tam * 2:
				var a := TAU * i / float(4 + n_tam * 2) + rng.randf_range(-0.2, 0.2)
				Tripo.objeto(raiz, "rec_rocha_a" if i % 2 == 0 else "rec_rocha_b", Vector3(0, rng.randf_range(1.2, 2.6), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 6.5)
			_ossos(raiz, rng, 6 + n_tam * 3, 2.5, 8.0)
			_luz(raiz, Color(0.6, 0.45, 0.3), 1.0, 1.0)
		"forte":
			# paliçada em volta, portão aberto, fogueira e bandeira no meio
			var raio := 8.0 + n_tam * 1.5
			var postes := int(TAU * raio * float(ABRE[tam]) / 2.6)  # já no raio final: sem vão entre as peças
			for i in postes:
				var a := TAU * i / float(postes)
				if absf(angle_difference(a, 0.0)) < 0.5:
					continue  # entrada (o portão do forte)
				Tripo.peca(raiz, "acp_palicada", 1.5, Vector3(cos(a), 0, sin(a)) * raio, -a + PI / 2.0, 1200)
			# portão de paliçada aberto e torres de vigia dos dois lados, por dentro
			Tripo.objeto(raiz, "acp_forte_portao", Vector3(raio * 1.05, 0, 0), PI / 2.0, 4000).position += Vector3(raio, 0, 0)
			for lado in [-1.0, 1.0]:
				Tripo.peca(raiz, "acp_torre", 5.0 + n_tam * 0.5, Vector3(cos(0.95 * lado), 0, sin(0.95 * lado)) * (raio - 1.6), -PI / 2.0, 5000)
			_fogueira(raiz, Color(1.0, 0.5, 0.15))
			Tripo.peca(raiz, "acp_estandarte", 3.2, Vector3(0, 0, -3.0), 0.0)
			# o totem da terra guarda a entrada
			Tripo.peca(raiz, "acp_totem_" + id, 2.2, Vector3(raio - 1.0, 0, 2.2), -PI / 2.0, 0)
			for i in n_tam:
				var a := TAU * i / float(n_tam) + 1.0
				Tripo.peca(raiz, "acp_tenda_" + id, 2.4, Vector3(cos(a), 0, sin(a)) * (raio - 3.5), -a - PI / 2.0, 0)
			_saque(raiz, rng, n_tam, raio - 3.0)
		"circulo":
			# pedras em pé em roda (as de cada terra), fogo roxo de névoa no meio
			var pedra: Array = PEDRA_CIRCULO.get(id, ["nat_coluna", 1.0])
			var n_col := 5 + n_tam
			for i in n_col:
				var a := TAU * i / float(n_col)
				var em_pe := Tripo.objeto(raiz, pedra[0], Vector3(0, rng.randf_range(2.2, 4.2) * float(pedra[1]), 0), rng.randf() * TAU, 2500)
				em_pe.position += Vector3(cos(a), 0, sin(a)) * 6.5
				if id == "cinzas":
					Tripo.tom(em_pe, 1.0, Color(2.0, 1.9, 1.9))  # o obelisco negro sumia no chão escuro
			# laje redonda de pedras (kit do Meshy) e o fogo de névoa pintado em cima
			Tripo.objeto(raiz, "kit_disco_pedra", Vector3(3.6, 0, 3.6), rng.randf() * TAU)
			Fx.fogo(raiz, Vector3(0, 0.5, 0), 1.5, false, 6.0, Color(0.6, 0.45, 1.0))
			_luz(raiz, Color(0.65, 0.5, 1.0), 2.0, 11.0)
			_estacas(raiz, rng, 2 + n_tam, 9.0, 11.0)
		"brasa":
			# árvores queimadas e fogueiras em roda de pedras, a do meio maior (eram discos lisos acesos, que de longe
			# viravam pratos brancos)
			for i in 3 + n_tam:
				var a := rng.randf() * TAU
				Tripo.objeto(raiz, "nat_arvore_queimada", Vector3(0, rng.randf_range(4.0, 6.5), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(6.0, 10.0)
			for i in 1 + n_tam:
				var a := TAU * i / float(1 + n_tam) + 0.4
				var largo := 2.6 if i == 0 else 1.7
				# pedras e chama num nó só: cada filho da raiz pousa no relevo do lugar dele
				var fogueira := Node3D.new()
				raiz.add_child(fogueira)
				fogueira.position = Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else 3.5)
				Tripo.objeto(fogueira, "cz_fogueira", Vector3(largo, 0, 0), a * 2.0)
				Fx.fogo(fogueira, Vector3(0, largo * 0.12, 0), largo * 0.58, false, 6.0, Color(1.0, 0.5, 0.15))
			_luz(raiz, Color(1.0, 0.45, 0.15), 2.2, 12.0)
		"lodo":
			# poças de lodo de tamanhos diferentes, com troncos podres e cogumelos. Quem pinta as poças é o próprio chão
			# (cantos.gd), como no resto do Charco: eram discos lisos por cima da terra
			for i in 2 + n_tam:
				var a := TAU * i / float(2 + n_tam) + rng.randf_range(-0.4, 0.4)
				var r := rng.randf_range(1.2, 2.2)
				var pp := Vector3(cos(a), 0, sin(a)) * (0.0 if i == 0 else rng.randf_range(2.5, 4.5) * float(ABRE[tam]))
				pocas.append([raiz.to_global(pp), r])
			for i in 3 + n_tam:
				var a := rng.randf() * TAU
				Tripo.objeto(raiz, "nat_tronco", Vector3(0, 0.9, 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(5.5, 8.0)
			for i in 4 + n_tam * 2:
				var a := rng.randf() * TAU
				Tripo.objeto(raiz, "nat_cogumelos", Vector3(0, rng.randf_range(0.5, 1.1), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.5, 9.0)
			_luz(raiz, Color(0.5, 0.9, 0.3), 1.2, 9.0)
		"gelo":
			# santuário da Geleira (kit acamp.fbx, ag_*): roda de pilares de gelo, barraca, fogueira com pedras de neve,
			# caixotes e muros de blocos de neve; pinheiros por fora
			var n_pil := 6 + n_tam * 2
			for i in n_pil:
				var a := TAU * i / float(n_pil)
				if absf(angle_difference(a, 0.0)) < 0.35:
					continue  # entrada do santuário
				var pil := Tripo.objeto(raiz, "rec_bloco_gelo", Vector3(1.3, rng.randf_range(3.2, 4.4), 1.3), rng.randf() * TAU)
				pil.position += Vector3(cos(a), 0, sin(a)) * 7.5
			Tripo.objeto(raiz, "ag_fogueira", Vector3(2.4, 0, 0), rng.randf() * TAU)
			Fx.fogo(raiz, Vector3(0, 0.35, 0), 1.2, false, 6.0, Color(1.0, 0.55, 0.2))
			_luz(raiz, Color(1.0, 0.6, 0.3), 1.6, 9.0)
			Tripo.objeto(raiz, "ag_barraca", Vector3(3.6, 0, 0), PI * 0.5).position += Vector3(-3.6, 0, -2.4)
			Tripo.objeto(raiz, "ag_caixotes", Vector3(2.0, 0, 0), PI * 0.3).position += Vector3(-2.8, 0, 3.0)
			# os sacos de dormir enrolados ficam junto da barraca (o arquivo se chama "muro de gelo", mas é a trouxa do kit)
			Tripo.objeto(raiz, "ag_muro_gelo", Vector3(1.0, 0, 0), PI * 0.42).position += Vector3(-3.1, 0, 0.35)
			for i in 1 + n_tam:
				_muro_de_gelo(raiz, PI * 0.75 + i * 0.6, 10.0, i)
			# a luz azulada das runas no gelo
			_luz(raiz, Color(0.5, 0.8, 1.0), 1.0, 12.0)
			for i in 2 + n_tam:
				var a := rng.randf() * TAU
				Tripo.objeto(raiz, "nat_arvore4", Vector3(0, rng.randf_range(5.0, 7.0), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(11.0, 14.0)
			_ossos(raiz, rng, 2 + n_tam, 2.0, 5.0)
		"gelo_antigo":
			# abrigo de pedras com neve e pinheiros, fogueira azulada
			for i in 3 + n_tam:
				var a := TAU * i / float(3 + n_tam) + rng.randf_range(-0.3, 0.3)
				Tripo.objeto(raiz, "nat_pedra_neve", Vector3(0, rng.randf_range(1.4, 2.6), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(5.0, 7.0)
			for i in 2 + n_tam:
				var a := rng.randf() * TAU
				Tripo.objeto(raiz, "nat_arvore4", Vector3(0, rng.randf_range(5.0, 7.0), 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(9.0, 12.0)
			_fogueira(raiz, Color(0.45, 0.75, 1.0))
			_ossos(raiz, rng, 4 + n_tam * 2, 2.0, 6.0)
		"pronto":
			pass
		_:
			# saqueadores: tendas, fogueira e estacas com crânios de névoa marcando o território
			_fogueira(raiz, Color(1.0, 0.5, 0.15))
			for i in n_tam:
				var a := TAU * i / float(n_tam) + 0.6
				var tp := Vector3(cos(a), 0, sin(a)) * 6.0
				Tripo.peca(raiz, "acp_tenda_" + id, 2.4 if i % 2 == 0 else 2.0, tp, -a - PI / 2.0, 0)  # 0: malha cheia, a leve perde a entrada
			Tripo.peca(raiz, "acp_totem_" + id, 2.2, Vector3(0, 0, 3.4), PI, 0)
			_saque(raiz, rng, n_tam, 4.0)
			_estacas(raiz, rng, 2 + n_tam * 2, 8.0, 10.0)
			if tam == "grande":
				Tripo.peca(raiz, "acp_estandarte", 3.2, Vector3(0, 0, -3.5), 0.0)
				for i in 4:
					var a := TAU * i / 4.0 + 0.3
					Tripo.peca(raiz, "acp_palicada", 1.5, Vector3(cos(a), 0, sin(a)) * 11.0, -a, 1200)
	# o grande se abre mais (cabem até 19 guardas) e o pequeno fica mais junto
	var abre: float = ABRE[tam]
	for c in raiz.get_children():
		if c is Node3D and (c as Node3D).position.length() > 1.5:
			var q: Vector3 = (c as Node3D).position
			(c as Node3D).position = Vector3(q.x * abre, q.y, q.z * abre)
	# tudo que foi posto fora do centro acompanha o relevo
	for c in raiz.get_children():
		if c is Node3D and (c as Node3D).position.length() > 1.5:
			var g: Vector3 = (c as Node3D).global_position
			(c as Node3D).position.y += main.altura(g) - raiz.global_position.y
			if String(c.name).begins_with("Pele"):
				main.relevo.deitar(c)


## Trecho de muro do santuário da Geleira, na direção `a` do meio: três blocos de gelo com neve em cima, juntos e em
## alturas diferentes. Um nó só, para os blocos não se separarem quando o acampamento abre (ABRE); enterrado um pouco
## porque o chão ali não é plano.
func _muro_de_gelo(raiz: Node3D, a: float, dist: float, i: int) -> void:
	var no := Node3D.new()
	no.name = "MuroDeGelo%d" % i
	raiz.add_child(no)
	no.position = Vector3(cos(a) * dist, -0.25, sin(a) * dist)
	no.rotation.y = -a + PI / 2.0
	for k in 3:
		# altura e lado virado para fora trocam de bloco para bloco e de muro para muro
		var alto: float = [1.55, 2.0, 1.4][(k + i) % 3]
		var torto: float = [0.09, -0.05, 0.07][k]
		var b := Tripo.objeto(no, "rec_bloco_gelo", Vector3(1.22, alto, 1.15), PI / 2.0 * (k + i * 2) + torto, 1500)
		b.position += Vector3((k - 1) * 1.1, 0, torto)


## Acampamento do Campo de Cinzas (kit acampss.fbx): cerca de estacas com espinhos em roda (no forte, com
## portão e muro de ossos), obeliscos com crânio e runas, pilares com braseiro, tendas de couro, totem de
## chifres, baú, tapete de pele, fogueira em roda de pedras e pilhas de ossos.
## Raio do acampamento do Campo de Cinzas (pequeno 15 m, médio 18,5, grande 22): antes 9,5–12,5 m, ficava
## pequeno perto do mapa. As peças também saem ~35% maiores (CINZAS_ESC).
static func raio_cinzas(n_tam: int) -> float:
	return 11.5 + n_tam * 3.5


const CINZAS_ESC := 1.35


func _acamp_cinzas(raiz: Node3D, rng: RandomNumberGenerator, n_tam: int, forte: bool, abre: float) -> void:
	var raio := raio_cinzas(n_tam)
	var k := CINZAS_ESC
	# cerca em roda: no forte fecha tudo (menos a entrada); nos outros, só pedaços
	var seg := 3.6 * k
	var n := int(TAU * raio * (abre if forte else 1.0) / seg)  # o forte fecha no raio final
	for i in n:
		var a := TAU * (i + 0.5) / float(n)
		if absf(angle_difference(a, 0.0)) < 0.4:
			continue  # entrada
		if not forte and i % 3 == 2:
			continue
		var arq := "cz_cerca_espinhos" if i % 4 != 1 else "cz_muro_escuro"
		Tripo.objeto(raiz, arq, Vector3(seg + 0.3, 0, 0), -a + PI / 2.0, 3000).position += Vector3(cos(a), 0, sin(a)) * raio
	if forte:
		Tripo.objeto(raiz, "cz_portao", Vector3(4.6 * k, 0, 0), PI / 2.0, 4000).position += Vector3(raio, 0, 0)
		for lado in [-1.0, 1.0]:
			Tripo.objeto(raiz, "cz_muro_ossos", Vector3(0, 2.6 * k, 0), -0.0, 4500).position += Vector3(cos(0.42 * lado), 0, sin(0.42 * lado)) * (raio + 0.8)
	# obeliscos e pilares de braseiro marcando a roda
	var n_marcos := 4 + n_tam * 2
	for i in n_marcos:
		var a := TAU * i / float(n_marcos) + 0.7
		if absf(angle_difference(a, 0.0)) < 0.35:
			a += 0.45  # fora do vão da entrada
		var p := Vector3(cos(a), 0, sin(a)) * (raio - 1.6)
		if i % 2 == 0:
			Tripo.objeto(raiz, "cz_obelisco", Vector3(0, rng.randf_range(5.5, 7.5) * k, 0), -a - PI / 2.0, 3000).position += p
		else:
			# pilar e fogo num nó só: cada filho da raiz pousa no relevo do lugar dele, e a chama saía da bacia na encosta
			var pilar := Node3D.new()
			raiz.add_child(pilar)
			pilar.position = p
			pilar.rotation.y = -a - PI / 2.0
			Tripo.objeto(pilar, "cz_pilar_braseiro", Vector3(0, 4.6 * k, 0), 0.0, 3100)
			# a bacia fica na frente do pilar, virada para o meio (medida na malha)
			Fx.fogo(pilar, Vector3(0.04, 0.549, 0.155) * 4.6 * k + Vector3(0, 0.07, 0), 0.75, false, 4.0, Color(1.0, 0.5, 0.15))
	for i in 1 + n_tam / 2:
		var a := rng.randf() * TAU
		Tripo.objeto(raiz, "cz_pedra_correntes", Vector3(0, 2.8 * k, 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * (raio - 4.5)
	# meio: fogueira grande, tapetes de pele, tendas em roda, totens, baú e ossos
	Tripo.objeto(raiz, "cz_fogueira", Vector3(1.9 * k, 0, 0), rng.randf() * TAU)
	Fx.fogo(raiz, Vector3(0, 0.3, 0), 1.5, false, 6.0, Color(1.0, 0.5, 0.15))
	_luz(raiz, Color(1.0, 0.55, 0.25), 1.8, 12.0)
	for i in 1 + n_tam / 2:
		var a := rng.randf() * TAU
		var pele := Node3D.new()
		pele.name = "Pele%d" % i
		raiz.add_child(pele)
		Tripo.objeto(pele, "cz_tapete", Vector3(2.8 * k, 0, 0), rng.randf() * TAU)
		pele.position = Vector3(cos(a), 0.02, sin(a)) * rng.randf_range(3.0, 4.5)
	var n_tendas := 2 + n_tam
	for i in n_tendas:
		var a := TAU * (i + 0.5) / float(n_tendas) + 0.2
		var d := raio - 5.5 + rng.randf_range(-1.0, 1.0)
		Tripo.objeto(raiz, "cz_tenda", Vector3(3.4 * k, 0, 0), -a - PI / 2.0, 4000).position += Vector3(cos(a), 0, sin(a)) * d
	for i in 1 + n_tam / 2:
		var a := rng.randf() * TAU
		Tripo.objeto(raiz, "cz_totem", Vector3(0, 3.2 * k, 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(4.0, 6.0)
	Tripo.objeto(raiz, "cz_bau", Vector3(1.3 * k, 0, 0), 0.5).position += Vector3(-3.6, 0, 1.8)
	for i in 3 + n_tam * 2:
		var a := rng.randf() * TAU
		Tripo.objeto(raiz, "cz_ossos", Vector3(1.4 * k, 0, 0), rng.randf() * TAU).position += Vector3(cos(a), 0, sin(a)) * rng.randf_range(3.0, raio - 2.0)


func _fogueira(raiz: Node3D, cor: Color) -> void:
	Tripo.peca(raiz, "acp_fogueira", 0.75)
	# chama pintada e animada (Fx.fogo); a da Geleira sai azulada
	Fx.fogo(raiz, Vector3(0, 0.2, 0), 1.3, false, 6.0, cor)
	_luz(raiz, cor.lerp(Color(1.0, 0.6, 0.3), 0.3), 1.6, 9.0)


func _luz(raiz: Node3D, cor: Color, forca: float, alcance: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = cor
	luz.light_energy = forca
	luz.omni_range = alcance
	luz.position = Vector3(0, 1.5, 0)
	raiz.add_child(luz)
	if alcance >= 8.0:
		load("res://scripts/iluminacao.gd").fogo(luz, true)


## O que os monstros juntaram: caixotes saqueados, armas roubadas e o caldeirão (mais coisa quanto maior).
func _saque(raiz: Node3D, rng: RandomNumberGenerator, n_tam: int, raio: float) -> void:
	var pecas: Array = [["acp_caixotes", 1.1], ["acp_rack_armas", 1.6], ["acp_caldeirao", 1.1]]
	for i in mini(n_tam, 3):
		var a := TAU * i / 3.0 + 2.2 + rng.randf_range(-0.2, 0.2)
		Tripo.peca(raiz, pecas[i][0], pecas[i][1], Vector3(cos(a), 0, sin(a)) * raio, -a - PI / 2.0)


func _estacas(raiz: Node3D, rng: RandomNumberGenerator, n: int, de: float, ate: float) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var sp := Vector3(cos(a), 0, sin(a)) * rng.randf_range(de, ate)
		var no := Node3D.new()
		raiz.add_child(no)
		no.position = sp
		# estaca com crânio de chifres (kit do Meshy); uma em cada quatro é um totem pintado
		if i % 4 == 3:
			Tripo.peca(no, "acp_totem", 2.1, Vector3.ZERO, rng.randf() * TAU)
		else:
			Tripo.peca(no, "acp_estaca_cranio", 1.9, Vector3.ZERO, a + PI / 2.0)


func _ossos(raiz: Node3D, rng: RandomNumberGenerator, n: int, de: float, ate: float) -> void:
	for i in n:
		var a := rng.randf() * TAU
		var no := Node3D.new()
		raiz.add_child(no)
		no.position = Vector3(cos(a), 0, sin(a)) * rng.randf_range(de, ate)
		# monte de ossos e terra (kit do Meshy)
		Tripo.peca(no, "lev_acp_ossos", rng.randf_range(0.3, 0.5), Vector3.ZERO, rng.randf() * TAU)


func _pilar(id: String, i: int, pos: Vector3) -> Ponto:
	var n := _no(id, "pilar", pos)
	n.set_meta("i", i)
	n.hit_radius = 2.0
	# pilar do Tripo com o braseiro no alto (o fogo acende por cima dele)
	Tripo.peca(n, "are_pilar_brasa", 3.138, Vector3.ZERO, float(i))
	var fogo := Node3D.new()
	fogo.name = "Fogo"
	n.add_child(fogo)
	# chama pintada e animada no braseiro (antes eram três cones lisos)
	Fx.fogo(fogo, Vector3(0.116, 2.98, 0).rotated(Vector3.UP, float(i)), 1.1)
	var luz := OmniLight3D.new()
	luz.name = "Luz"
	luz.light_color = Color(1.0, 0.55, 0.25)
	luz.light_energy = 2.4
	luz.omni_range = 12.0
	luz.position = Vector3(0, 3.8, 0)
	n.add_child(luz)
	Util.sign_label(n, "Pilar de Brasa", Vector3(0, 4.8, 0)).modulate = Color(1.0, 0.75, 0.5)
	return n


func _peca(id: String, i: int, pos: Vector3) -> Ponto:
	var n := _no(id, "peca", pos)
	n.set_meta("i", i)
	n.hit_radius = 1.4
	var cor: Color = ARTEFATOS[id]["cor"]
	Tripo.objeto(n, "rel_laje_a", Vector3(1.7, 0, 0), 0.0, 1500)
	# a peça do artefato (Tripo) flutua sobre a pedra
	var lasca := Tripo.peca(n, "art_peca_" + id, 0.45, Vector3(0, 1.1, 0), 0.6)
	lasca.rotation.x = 0.25
	var t := lasca.create_tween().set_loops()
	t.tween_property(lasca, "position:y", 1.24, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(lasca, "position:y", 1.1, 1.2).set_trans(Tween.TRANS_SINE)
	# dentro da bolha das orbes, na cor da terra; a peça é o símbolo
	OrbeVfx.criar(n, "", {"cor": cor, "pos": Vector3(0, 1.4, 0), "escala": 1.7, "miolo": false})
	Util.sign_label(n, ARTEFATOS[id]["peca"], Vector3(0, 2.2, 0)).modulate = cor
	return n


## Portal do Guardião: arco de pedra, véu que acende quando abre e o mecanismo de 3 encaixes na frente.
func _portal(id: String, pos: Vector3) -> Ponto:
	var n := _no(id, "portal", pos)
	n.hit_radius = 3.2
	# de frente para a câmera (que olha sempre do sul), só um pouco virado para a vila: de lado o vórtice sumia
	n.rotation.y = clampf(wrapf(Util.yaw_for(Vector3(-pos.x, 0, -pos.z).normalized()), -PI, PI), -PORTAL_GIRO, PORTAL_GIRO)
	VilaArteScript.largo_no_relevo(n, 4.8, main.relevo.altura_malha)
	# portal do Tripo: o arco olha para +Z (para os encaixes); o bloco é fundo, então vai um pouco para trás
	Tripo.objeto(n, "are_portal", Vector3(0, 5.0, 0), 0.0, 8000).position += Vector3(0, 0, -1.7)
	# o vórtice enche o vão do arco, na cor do artefato da terra (portal_vfx.gd); nasce fechado
	PortalVfx.criar(n, {"forma": PortalVfx.ARCO, "meio": Vector2(0.97, 1.44), "cor": ARTEFATOS[id]["cor"], "pos": Vector3(0.03, 1.93, 0.52), "piso": -1.73, "alcance": 5.0})
	for i in 3:
		var e := Node3D.new()
		n.add_child(e)
		e.position = Vector3(-1.8 + 1.8 * i, 0, 2.6)
		Tripo.peca(e, "are_encaixe", 0.55, Vector3.ZERO, PI)
		# a peça encaixada aparece em cima, girando devagar
		var p := Tripo.peca(e, "art_peca_" + id, 0.4, Vector3(0, 0.75, 0))
		p.name = "Peca"
		p.create_tween().set_loops().tween_property(p, "rotation:y", TAU, 6.0).from(0.0)
		terras[id]["encaixes"].append(e)
	Util.sign_label(n, "Portal do Guardião · %s" % ARTEFATOS[id]["nome"], Vector3(0, 5.6, 0)).modulate = Color(1.0, 0.85, 0.55)
	return n


func _montar_arena(id: String, d: Dictionary) -> void:
	var c: Vector3 = d["arena"]
	var chao := StaticBody3D.new()
	main.add_child(chao)
	chao.position = c
	var forma := CylinderShape3D.new()
	forma.radius = ARENA_RAIO + 2.0
	forma.height = 30.0
	Util.collider(chao, forma, Vector3(0, -15, 0))
	Util.mesh(chao, Util.cyl(ARENA_RAIO + 2.0, (ARENA_RAIO + 2.0) * 0.6, 30.0, 48), Color(0.22, 0.19, 0.2), Vector3(0, -15.15, 0))
	Util.mesh(chao, Util.cyl(ARENA_RAIO + 2.0, ARENA_RAIO + 2.0, 0.1, 48), Color(0.36, 0.32, 0.3), Vector3(0, -0.15, 0))
	var cor: Color = ARTEFATOS[id]["cor"]
	# runa no meio, no tom do artefato
	# chão da Arena do Tripo (laje redonda com a runa no meio), tingido de leve pela cor do artefato
	var piso := Tripo.objeto(chao, "are_piso", Vector3(ARENA_RAIO * 2.0 + 1.0, 0.12, ARENA_RAIO * 2.0 + 1.0))
	# a face das lajes fica na altura em que se pisa (o modelo tem 0,09 m até ela): mais alta, escondia os pés e tudo o que
	# os golpes desenham no chão; e um pouco acima dos discos, senão eles aparecem pelas frestas
	piso.position.y -= 0.09
	Modelos.tingir(piso, Color.WHITE.lerp(cor, 0.18))
	# colunas em volta, tochas e uma parede invisível
	for i in 16:
		var a := TAU * i / 16.0
		var pos := Vector3(cos(a), 0, sin(a)) * (ARENA_RAIO + 0.8) - Vector3(0, 0.1, 0)
		if i == 4:
			continue  # a saída, ao sul
		if i % 4 != 2:
			Tripo.peca(chao, "are_coluna" if i % 2 == 0 else "ru_pilar", 4.2 if i % 2 == 0 else 2.6, pos, -a + PI / 2.0)
		else:
			# pilar com bacia: a tocha precisa de onde arder (boiava ao lado da coluna do sino)
			Tripo.peca(chao, "are_pilar_brasa", 3.9, pos, -a + PI / 2.0)
			var luz := OmniLight3D.new()
			luz.light_color = cor
			luz.light_energy = 2.0
			luz.omni_range = 14.0
			luz.position = pos * 0.9 + Vector3(0, 4.0, 0)
			chao.add_child(luz)
			Fx.fogo(chao, pos + Vector3(0.14, 3.7, 0).rotated(Vector3.UP, -a + PI / 2.0), 1.3, false, 6.0, cor)
	for i in 28:
		var a := TAU * i / 28.0
		var parede := BoxShape3D.new()
		parede.size = Vector3(5.0, 8.0, 1.0)
		var cl := Util.collider(chao, parede, Vector3(cos(a), 0, sin(a)) * (ARENA_RAIO + 0.6) + Vector3(0, 4, 0))
		cl.rotation.y = -a + PI / 2.0
	var geral := OmniLight3D.new()
	geral.light_color = Color(1.0, 0.85, 0.7)
	geral.light_energy = 1.2
	geral.omni_range = ARENA_RAIO * 1.6
	geral.position = Vector3(0, 10.0, 0)
	chao.add_child(geral)
	Util.sign_label(chao, "Arena · %s" % d["nome"], Vector3(0, 6.0, -ARENA_RAIO + 2.0)).modulate = cor
	# saída
	var s := Ponto.new()
	s.hit_radius = 1.8
	s.set_meta("explora", "saida")
	s.set_meta("terra", id)
	main.add_child(s)
	s.global_position = c + Vector3(0, 0, ARENA_RAIO - 1.5)
	for lado in [-1.0, 1.0]:
		Tripo.objeto(s, "ru_rocha_caverna", Vector3(0, 2.8, 0), lado * 0.6 + (PI if lado < 0.0 else 0.0), 4000).position += Vector3(1.8 * lado, 0, 0)
	PortalVfx.criar(s, {"forma": PortalVfx.SOLTO, "meio": Vector2(1.25, 1.75), "cor": cor, "pos": Vector3(0, 1.85, 0.2), "piso": -1.85, "tras": 1.0}).abrir(true, false)
	Util.sign_label(s, "Saída da Arena  (F)", Vector3(0, 3.4, 0)).modulate = cor
	d["saida"] = s
