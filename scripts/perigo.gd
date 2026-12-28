## Perigo das terras: quanto mais longe da vila, mais fortes os monstros, mais veteranos entre eles e melhor o que deixam.
## Todas as terras também endurecem com os dias (a da vila também, para não perder a graça). Só vale para quem mora na
## terra (guardas, bandos, feras, ruínas, Fenda): as noites, os colossos e os chefes das Arenas têm a escala deles.
##
## O grau vem do bioma (GRAU). `fortalecer` põe a força num monstro que acabou de nascer e `amanhecer` acerta os que
## sobraram de ontem. O golpe próprio de cada terra está em golpes_terra.gd. Tudo no anfitrião; o convidado recebe a vida
## e a marca de veterano pela foto (main.foto_rapida).
extends RefCounted

## 0 = a terra da vila. Salinas e Pedreira são a entrada da Geleira e das Cinzas: um degrau mais leves que o fundo delas.
const GRAU := {"vila": 0, "campina": 0, "bosque": 1, "canion": 1, "charco": 2, "salinas": 2, "gelo": 3, "pedreira": 3, "cinzas": 4}
## Por grau: vida e dano dos monstros, XP e brasa que deixam, quanto rende cada baú.
const VIDA := [1.0, 1.2, 1.5, 1.85, 2.2]
const DANO := [1.0, 1.1, 1.25, 1.4, 1.55]
const XP := [1.0, 1.3, 1.7, 2.2, 2.8]
const BRASA := [1.0, 1.15, 1.3, 1.45, 1.6]
const BAU := [1.0, 1.25, 1.5, 1.8, 2.1]
## Chance de cada golpe num recurso soltar também o material do bioma (era Game.CHANCE_MATERIAL em toda parte).
const MATERIAL := [0.3, 0.32, 0.38, 0.44, 0.5]
## A cada dia, além da força que os Enfumados já ganham (main.forca_da_noite).
const VIDA_DIA := 0.03
const DANO_DIA := 0.01
const XP_DIA := 0.03
## A cada tantos dias o mapa mostra uma caveira a mais em cada terra.
const DIAS_CAVEIRA := 6
const CAVEIRAS_MAX := 5

## Veterano: um monstro comum mais forte, com a aura do elemento da terra, a caveira em cima e o golpe dela.
const VETERANO := [0.0, 0.05, 0.09, 0.13, 0.17]
const VETERANO_DIA := 0.01
## Na terra da vila eles só começam a aparecer neste dia.
const VETERANO_SINO := 6
const VETERANO_VIDA := 2.0
const VETERANO_DANO := 1.2
const VETERANO_TAM := 1.15
const VETERANO_PREMIO := 2.5
## Os grandes (Capitão, entes, golens, Ieti) não viram veteranos: já nascem com o golpe da terra.
const GRANDE := 350.0

## O elemento do golpe de cada terra.
const ELEMENTO := {"campina": "sombra", "bosque": "terra", "canion": "raio", "charco": "agua", "salinas": "agua",
	"gelo": "gelo", "pedreira": "terra", "cinzas": "fogo"}
## O material da terra que o veterano e os grandes deixam.
const TESOURO := {"campina": "couro", "bosque": "ambar", "canion": "cristal_eco", "charco": "seiva_lodo", "salinas": "cristal_sal",
	"gelo": "gelo", "pedreira": "ferro", "cinzas": "obsidiana"}
## Chance, por grau, de soltarem uma arma rara que o grupo ainda não tem. Só depois do primeiro colosso, como as do Ivo.
const ARMA_VETERANO := 0.008
const ARMA_GRANDE := 0.02


static func grau(bioma: String) -> int:
	return int(GRAU.get(bioma, 0))


## Bioma de um ponto. A Fenda e as Arenas ficam debaixo do mapa: a Fenda vale pela terra onde ela abriu.
static func bioma_em(main, pos: Vector3) -> String:
	if main.masmorra != null and main.masmorra.dentro(pos):
		pos = main.masmorra.entrada_pos
	var r = main.regiao_em(pos)
	return String(r.get("bioma", "")) if r != null else ""


## Caveiras de um lugar hoje: o grau dele e mais uma a cada DIAS_CAVEIRA dias.
static func caveiras(bioma: String, dia: int) -> int:
	if bioma == "" or bioma == "vila":
		return 0
	return mini(CAVEIRAS_MAX, grau(bioma) + caveiras_a_mais(dia))


static func caveiras_a_mais(dia: int) -> int:
	return maxi(0, dia - 1) / DIAS_CAVEIRA


## Caveiras da terra inteira: a do lugar mais perigoso dela.
static func caveiras_da_terra(main, id: String) -> int:
	var n := 0
	for t in main.TERRAS:
		if t["id"] == id:
			for i in t["regioes"]:
				n = maxi(n, caveiras(String(main.regioes[i]["bioma"]), main.day))
	return n


static func chance_veterano(g: int, dia: int) -> float:
	if g == 0 and dia < VETERANO_SINO:
		return 0.0
	return float(VETERANO[g]) + VETERANO_DIA * clampi(dia - 1, 0, 10)


static func chance_material(main, pos: Vector3) -> float:
	return float(MATERIAL[grau(bioma_em(main, pos))])


## Quanto rende uma faixa de achados num lugar de grau `g`.
static func achados(faixas: Dictionary, g: int) -> Dictionary:
	var r := {}
	for k in faixas:
		var v = faixas[k]
		r[k] = Vector2i((Vector2(v) * float(BAU[g])).round()) if v is Vector2i else int(round(float(v) * float(BAU[g])))
	return r


# ---------------------------------------------------------------- os monstros

## Este tipo pode nascer veterano? Bicho manso, animal e grande não.
static func pode_veterano(def: Dictionary) -> bool:
	return not def.has("bicho") and not def.has("chefe") and float(def["dano"]) > 0.0 and float(def["vida"]) < GRANDE


static func eh_grande(def: Dictionary) -> bool:
	return not def.has("bicho") and not def.has("chefe") and float(def["vida"]) >= GRANDE


## Quanto os dias pesam na vida e no dano de quem mora na terra.
static func _dos_dias(main) -> Vector2:
	var d := float(maxi(0, int(main.day) - 1))
	var noite: float = main.forca_da_noite()
	return Vector2(noite * (1.0 + VIDA_DIA * d), noite * (1.0 + DANO_DIA * d))


## Um morador da terra acabou de nascer (main.novo_guarda), já com a dificuldade e a força da noite.
static func fortalecer(main, e, bioma: String) -> void:
	var g := grau(bioma)
	var noite: float = main.forca_da_noite()
	var dias := _dos_dias(main)
	var vet: bool = e.veterano != ""
	e.max_health *= float(VIDA[g]) * dias.x / noite * (VETERANO_VIDA if vet else 1.0)
	e.health = e.max_health
	e.damage *= float(DANO[g]) * dias.y / noite * (VETERANO_DANO if vet else 1.0)
	e.set_meta("dias", dias)
	e.grau = g
	var premio := (VETERANO_PREMIO if vet else 1.0)
	e.xp_vezes = float(XP[g]) * (1.0 + XP_DIA * maxi(0, main.day - 1)) * premio
	if e.ember_drop > 0:
		var b := float(e.ember_drop) * float(BRASA[g]) * premio
		e.ember_drop = int(b) + (1 if randf() < b - floorf(b) else 0)
	var grande := eh_grande(e.KINDS[e.kind])
	# na terra da vila os grandes só aprendem o golpe quando os veteranos chegam
	if (vet or grande) and (g > 0 or main.day >= VETERANO_SINO) and not main.masmorra.dentro(e.global_position):
		e.golpe_terra = String(ELEMENTO.get(bioma, ""))
	if vet or grande:
		e.tesouro = String(TESOURO.get(bioma, ""))


## De manhã: quem sobrou de ontem acorda tão forte quanto os que chegam hoje (a parte da vida que falta continua faltando).
static func amanhecer(main, e) -> void:
	if not e.has_meta("dias"):
		return
	var antes: Vector2 = e.get_meta("dias")
	var agora := _dos_dias(main)
	e.max_health *= agora.x / antes.x
	e.health *= agora.x / antes.x
	e.damage *= agora.y / antes.y
	e.set_meta("dias", agora)


## O que veteranos e grandes deixam além da brasa e do XP (enemy._die, no anfitrião).
static func premio(main, e) -> void:
	if e.tesouro == "" or main.drops == null or main.masmorra.dentro(e.global_position):
		return
	main.drops.largar(e.tesouro, 1 + e.grau / 2, e.global_position + Vector3(0.6, 0, 0.3))
	if e.grau <= 0 or (Game.fragments <= 0 and not main.sem_fim):
		return
	var chance: float = (ARMA_VETERANO if e.veterano != "" else ARMA_GRANDE) * e.grau
	if main.rng.randf() >= chance:
		return
	var id := arma_rara(main)
	if id == "":
		return
	Game.unlocks["arma:" + id] = true
	main._soltar_arma(id, e.global_position)
	main.aviso_para_todos("Um inimigo de %s deixou cair uma arma rara: %s!" % [main.nome_do_lugar(e.global_position), Game.WEAPONS[id]["nome"]], false)


## Uma rara que o grupo ainda não tem ("" se já tem todas). As lendárias continuam só com os chefes e a forja.
static func arma_rara(main) -> String:
	var livres: Array = []
	for id in Game.WEAPONS:
		var w: Dictionary = Game.WEAPONS[id]
		if String(w.get("raridade", "comum")) == "raro" and not w.has("chefe") and not Game.unlocks.has("arma:" + id):
			livres.append(id)
	return "" if livres.is_empty() else String(livres[main.rng.randi() % livres.size()])
