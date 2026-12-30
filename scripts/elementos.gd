## Elementos de Vaurel: fogo, gelo, água, raio, terra e sombra. Só tabelas e contas (nada de nós nem de rede).
## - Toda arma tem um (Game.WEAPONS[id]["elemento"]), e a arma na mão dá o elemento a tudo o que o jogador causa.
## - Monstros da terra têm o da terra deles (DOS_INIMIGOS). Os Enfumados da noite não têm nenhum.
## - Cada colosso nasce com um (DOS_COLOSSOS). O tempo do dia troca por uma variante (DO_TEMPO), com aparência e
##   ataques próprios (scripts/golpes_elementais.gd): na chuva sobe o Carapaçu de Água, na nevasca o de Gelo...
##
## Vantagens: cada elemento é forte contra dois, perde para dois, resiste a si mesmo e empata com um. Uma arma
## qualquer contra um alvo qualquer dá ×1,0 na média: escolher bem ajuda, sem mudar a dificuldade geral.
##
## Efeitos: `kind_fx` junta o colosso e a variante ("carapacu:fogo") e vai no lugar de `kind` para
## VfxColossos e impactos; VfxColossos.paleta() entende os dois.
extends RefCounted

const ORDEM := ["fogo", "gelo", "agua", "raio", "terra", "sombra"]

## Dano no alvo em que o elemento é forte, e no que resiste a ele (o que vence o elemento, ou o mesmo elemento).
const FORTE := 1.4
const FRACO := 0.75
## Golpe sem elemento nenhum, mesmo saindo de uma arma: terceiro argumento de take_hit.
const NEUTRO := "neutro"

## "forte": quem ele vence. "motivo": por quê (fichas e bestiário). "golpes": o que o acúmulo faz no alvo
## (scripts/estados_elementais.gd). "cor": interface e números de dano.
const DADOS := {
	"fogo": {"nome": "Fogo", "forte": ["gelo", "sombra"], "motivo": "O fogo derrete o gelo e acaba com a sombra.", "golpes": "Golpes seguidos põem o alvo em chamas.", "cor": Color(1.0, 0.45, 0.16)},
	"gelo": {"nome": "Gelo", "forte": ["agua", "terra"], "motivo": "O gelo congela a água e racha a terra.", "golpes": "Golpes seguidos congelam o alvo (o colosso fica mais lento).", "cor": Color(0.6, 0.9, 1.0)},
	"agua": {"nome": "Água", "forte": ["fogo", "sombra"], "motivo": "A água apaga o fogo e lava a sombra.", "golpes": "Golpes seguidos encharcam: o alvo fica lento, e raio e gelo pegam nele em dobro.", "cor": Color(0.26, 0.62, 1.0)},
	"raio": {"nome": "Raio", "forte": ["agua", "gelo"], "motivo": "O raio corre pela água e estilhaça o gelo.", "golpes": "Golpes seguidos eletrocutam: o alvo leva mais dano e a descarga pula para quem está perto.", "cor": Color(1.0, 0.86, 0.3)},
	"terra": {"nome": "Terra", "forte": ["raio", "fogo"], "motivo": "A terra engole o raio e abafa o fogo.", "golpes": "Golpes seguidos abalam: o alvo fica tonto (o colosso demora mais a bater).", "cor": Color(0.8, 0.62, 0.36)},
	"sombra": {"nome": "Sombra", "forte": ["terra", "raio"], "motivo": "A sombra apodrece a terra e apaga o raio.", "golpes": "Golpes seguidos enfraquecem: o alvo machuca menos.", "cor": Color(0.7, 0.48, 1.0)},
}

## Elemento de nascença de cada colosso (tempo limpo).
const DOS_COLOSSOS := {
	"carapacu": "gelo", "tecelao": "fogo", "mae_lodo": "agua", "eco": "terra", "sentinela": "terra",
	"arauto": "raio", "silencio": "sombra",
}
## Nome curto do colosso na variante: "Carapaçu" + "de Água".
const NOME_VARIANTE := {
	"carapacu": "Carapaçu", "tecelao": "O Tecelão", "mae_lodo": "Mãe-Lodo", "eco": "Eco",
	"sentinela": "Sentinela", "arauto": "Arauto",
}
## Variante que cada tempo traz. A trovoada é uma chuva com raios (tempo.trovoada).
const DO_TEMPO := {"nevasca": "gelo", "chuva_cinzas": "fogo", "chuva": "agua", "neblina": "sombra", "vendaval": "terra"}

## Elemento dos monstros (quem não está aqui não tem: Enfumados, Rastejantes, Cuspidores, Pavios, animais...).
const DOS_INIMIGOS := {
	# Geleira
	"lobo_gelo": "gelo", "javali_gelo": "gelo", "besouro_gelo": "gelo", "ente_gelo": "gelo", "cervo_gelo": "gelo",
	"fungo_gelo": "gelo", "rastejante_geada": "gelo", "cuspidor_geada": "gelo", "ieti": "gelo", "tigre_gelo": "gelo",
	# Cinzas
	"lobo_brasa": "fogo", "javali_brasa": "fogo", "besouro_brasa": "fogo", "ente_brasa": "fogo", "cervo_brasa": "fogo",
	"vulcao": "fogo", "escorinha": "fogo", "escoria": "fogo", "salamandra": "fogo", "morcego_cinza": "fogo", "bruto_elite": "fogo",
	# Bosque, Pedreira e Cânion
	"lobo_musgo": "terra", "javali_musgo": "terra", "besouro_musgo": "terra", "ente_musgo": "terra", "cervo_musgo": "terra",
	"fungo_musgo": "terra", "besourinho": "terra", "besouro_raiz": "terra", "bruto_pedra": "terra", "aranha_musgo": "terra",
	"planta_boca": "terra", "tatu_rocha": "terra", "golem_minerio": "terra", "lagarto_gola": "terra",
	"armadura_oca": "terra",
	# Charco, praias e Salinas
	"caranguejo": "agua", "lagosta": "agua", "casco_coral": "agua", "peixe_homem": "agua", "sapinho": "agua",
	"sapo_badalo": "agua", "lodinho": "agua", "jacare_lodo": "agua", "serpente_sal": "agua", "marujo_sal": "agua",
	"ferrao_sal": "agua", "escorpiao_sal": "agua", "mosquito": "agua",
	# vindos da névoa
	"vulto": "sombra", "brumeiro": "sombra", "guardiao": "sombra", "irma_calada": "sombra",
}

## Paletas (chaves de vfx_camadas + as que VfxColossos usa). "materia" escolhe a textura e o brilho das peças 3D.
const PALETAS := {
	"fogo": {"nucleo": Color(1.0, 0.88, 0.6), "energia": Color(1.0, 0.4, 0.08), "borda": Color(0.42, 0.08, 0.02),
		"fumaca": Color(0.2, 0.16, 0.15), "acento": Color(1.0, 0.72, 0.25), "aviso": Color(1.0, 0.36, 0.1),
		"queimado": Color(0.07, 0.03, 0.02), "detrito": "brasa", "detrito_cor": Color(0.42, 0.24, 0.16),
		"materia": "magma"},
	"gelo": {"nucleo": Color(0.94, 1.0, 1.0), "energia": Color(0.48, 0.84, 1.0), "borda": Color(0.1, 0.28, 0.46),
		"fumaca": Color(0.74, 0.84, 0.92), "acento": Color(0.8, 0.97, 1.0), "aviso": Color(0.5, 0.88, 1.0),
		"queimado": Color(0.08, 0.16, 0.24), "detrito": "cristal_sal", "detrito_cor": Color(0.8, 0.95, 1.0),
		"materia": "gelo"},
	"agua": {"nucleo": Color(0.84, 1.0, 1.0), "energia": Color(0.1, 0.52, 0.86), "borda": Color(0.03, 0.15, 0.3),
		"fumaca": Color(0.58, 0.72, 0.78), "acento": Color(0.42, 0.95, 0.9), "aviso": Color(0.14, 0.62, 1.0),
		"queimado": Color(0.02, 0.08, 0.13), "detrito": "gota", "detrito_cor": Color(0.62, 0.88, 1.0),
		"materia": "agua"},
	"raio": {"nucleo": Color(1.0, 1.0, 1.0), "energia": Color(0.62, 0.72, 1.0), "borda": Color(0.12, 0.12, 0.34),
		"fumaca": Color(0.3, 0.32, 0.42), "acento": Color(1.0, 0.88, 0.4), "aviso": Color(1.0, 0.85, 0.3),
		"queimado": Color(0.05, 0.05, 0.09), "detrito": "faisca", "detrito_cor": Color(1.0, 0.95, 0.7),
		"materia": "raio"},
	"terra": {"nucleo": Color(1.0, 0.9, 0.68), "energia": Color(0.78, 0.55, 0.3), "borda": Color(0.24, 0.16, 0.09),
		"fumaca": Color(0.56, 0.47, 0.36), "acento": Color(0.72, 0.7, 0.36), "aviso": Color(0.86, 0.62, 0.3),
		"queimado": Color(0.1, 0.07, 0.04), "detrito": "brasa", "detrito_cor": Color(0.44, 0.36, 0.27),
		"materia": "pedra"},
	"sombra": {"nucleo": Color(0.92, 0.84, 1.0), "energia": Color(0.52, 0.28, 0.92), "borda": Color(0.07, 0.03, 0.13),
		"fumaca": Color(0.06, 0.05, 0.09), "acento": Color(0.85, 0.36, 0.8), "aviso": Color(0.62, 0.36, 1.0),
		"queimado": Color(0.02, 0.01, 0.04), "detrito": "brasa", "detrito_cor": Color(0.16, 0.11, 0.22),
		"materia": "sombra"},
}


static func existe(el: String) -> bool:
	return DADOS.has(el)


static func nome(el: String) -> String:
	return String(DADOS[el]["nome"]) if DADOS.has(el) else ""


## Cor do elemento na interface (e no número de dano); branco quente para quem não tem.
static func cor(el: String) -> Color:
	return DADOS[el]["cor"] if DADOS.has(el) else Color(1.0, 0.97, 0.9)


static func paleta(el: String) -> Dictionary:
	return PALETAS.get(el, PALETAS["fogo"])


## Ícone do elemento (textura do tema).
static func icone(el: String) -> String:
	return "elem_" + el if DADOS.has(el) else ""


## Chefes: ao lado da vida vai o rosto deles (icones/chefe_<tipo>.png, de tests/assar_chefes.tscn), com o elemento num selo.
const CHEFES := ["carapacu", "tecelao", "mae_lodo", "eco", "sentinela", "arauto", "silencio", "irma_calada", "bruto_elite", "capitao",
	"guardiao", "besouro_raiz", "escoria", "escorpiao_sal", "sapo_badalo", "sineiro_mor", "isca_mae", "porteiro_rei", "cicatriz_velha"]

## O que vai ao lado da barra de vida de um inimigo: o rosto do chefe ou o elemento de quem não é chefe ("" = nada).
## `var_el`: a variante do colosso (boss.variante), que tem rosto próprio (chefe_<tipo>_<elemento>).
static func icone_da_vida(kind: String, el: String, var_el: String = "") -> String:
	if not kind in CHEFES:
		return icone(el)
	return "chefe_" + kind + ("_" + var_el if var_el != "" and NOME_VARIANTE.has(kind) else "")


## O selo pequeno por cima do rosto do chefe: o elemento dele ("" = nada).
static func selo_da_vida(kind: String, el: String) -> String:
	return icone(el) if kind in CHEFES else ""


# ---------------------------------------------------------------- vantagens

## Quem bate com `atk` em `alvo`: 1 = forte, -1 = o alvo resiste, 0 = normal (ou um dos dois sem elemento).
static func relacao(atk: String, alvo: String) -> int:
	if not DADOS.has(atk) or not DADOS.has(alvo):
		return 0
	if alvo in DADOS[atk]["forte"]:
		return 1
	if atk == alvo or atk in DADOS[alvo]["forte"]:
		return -1
	return 0


static func mult(atk: String, alvo: String) -> float:
	match relacao(atk, alvo):
		1:
			return FORTE
		-1:
			return FRACO
	return 1.0


## Elementos que batem forte em `el` (as fraquezas dele).
static func fraquezas(el: String) -> Array:
	return ORDEM.filter(func(a): return relacao(a, el) == 1)


## Elementos a que `el` resiste (ele mesmo incluído).
static func resistencias(el: String) -> Array:
	return ORDEM.filter(func(a): return relacao(a, el) == -1)


## Quem resiste a uma arma do elemento `el` (os alvos em que ela rende menos).
static func resistem_a(el: String) -> Array:
	return ORDEM.filter(func(a): return relacao(el, a) == -1)


## Ficha da arma: em quem ela bate mais e em quem rende menos, com a porcentagem.
static func texto_arma(el: String) -> String:
	if not DADOS.has(el):
		return ""
	return ("+%d%% de dano em alvos de %s. −%d%% em alvos de %s." % [roundi((FORTE - 1.0) * 100.0), nomes(DADOS[el]["forte"]),
		roundi((1.0 - FRACO) * 100.0), nomes(resistem_a(el))]) + "\n" + String(DADOS[el]["golpes"])


## Bestiário: "Elemento: Gelo. Fraqueza: Fogo e Raio. Resiste a Gelo, Água e Terra."
static func texto_alvo(el: String) -> String:
	if not DADOS.has(el):
		return "Sem elemento: todas as armas batem igual."
	return "Elemento: %s. Fraqueza: %s. Resiste a %s." % [nome(el), nomes(fraquezas(el)), nomes(resistencias(el))]


## "Fogo e Raio".
static func nomes(lista: Array) -> String:
	var n: Array = lista.map(func(e): return nome(e))
	if n.size() <= 1:
		return "".join(PackedStringArray(n))
	return "%s e %s" % [", ".join(PackedStringArray(n.slice(0, -1))), n[-1]]


# ---------------------------------------------------------------- quem tem qual

static func da_arma(id: String) -> String:
	return String(Game.WEAPONS.get(id, {}).get("elemento", ""))


static func do_inimigo(kind: String) -> String:
	return String(DOS_COLOSSOS.get(kind, DOS_INIMIGOS.get(kind, "")))


## Elemento de um golpe: o que veio dito ("raio"), senão o da arma na mão de quem bateu.
static func do_golpe(de, dito: String = "") -> String:
	if dito != "":
		return dito
	if de != null and is_instance_valid(de):
		if de.has_method("elemento_da_mao"):
			return String(de.elemento_da_mao())
		if "weapon_id" in de:
			return da_arma(String(de.weapon_id))
	return ""


# ---------------------------------------------------------------- variantes dos colossos

## Variante que o tempo de agora traz para este colosso ("" = o colosso de sempre). O Silêncio não muda: ele
## apaga até o clima.
static func variante(kind: String, tempo) -> String:
	if tempo == null or not NOME_VARIANTE.has(kind):
		return ""
	if String(tempo.atual) == "chuva" and tempo.trovoada:
		return "raio"
	return String(DO_TEMPO.get(String(tempo.atual), ""))


## "Carapaçu de Água" (ou `normal`, o nome de sempre, sem variante).
static func nome_do_colosso(kind: String, normal: String, var_el: String) -> String:
	if var_el == "" or not NOME_VARIANTE.has(kind):
		return normal
	return "%s de %s" % [NOME_VARIANTE[kind], nome(var_el)]


## O `kind` que vai para os efeitos: "carapacu:fogo" na variante, "carapacu" no de sempre.
static func kind_fx(kind: String, var_el: String) -> String:
	return kind if var_el == "" else "%s:%s" % [kind, var_el]


## Aviso do amanhecer: qual colosso vem e o que funciona contra ele. "Carapaçu de Água vem aí: use Gelo ou Raio."
static func previsao(kind: String, normal: String, var_el: String) -> String:
	var el := var_el if var_el != "" else do_inimigo(kind)
	var f := fraquezas(el)
	if var_el != "":
		return "%s vem aí: use %s ou %s." % [nome_do_colosso(kind, normal, var_el), nome(f[0]), nome(f[1])]
	return "%s é de %s: use %s ou %s." % [normal, nome(el), nome(f[0]), nome(f[1])]
