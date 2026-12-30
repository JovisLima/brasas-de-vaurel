## Sons dos golpes do jogador: o assobio na hora em que a arma corta, o elemento quando ela chega e a energia subindo
## enquanto o ataque pesado é segurado. Saem dos avisos da coreografia (player.evento_do_golpe) em toda máquina que
## desenha o jogador; o som de acertar alguém continua no player.gd e o das habilidades em HabArma.SONS.
extends RefCounted

const Combos = preload("res://scripts/combos.gd")
const Elementos = preload("res://scripts/elementos.gd")

## arma -> [afinação do assobio, volume dele (dB), som do elemento, afinação dele]. Quanto mais pesada, mais grave.
const ARMAS := {
	"maos": [1.5, -5.0, "el_terra", 1.25],
	"machado_madeira": [1.0, 0.0, "el_terra", 1.1],
	"machado_pedra": [0.92, 0.0, "el_terra", 0.96],
	"martelo_pedra": [0.74, 2.0, "el_terra", 0.8],
	"lanca_sal": [1.25, -1.0, "el_gelo", 1.1],
	"racha_nevoa": [1.0, 0.0, "el_raio", 1.0],
	"lanca_mare": [1.15, 0.0, "el_agua", 1.0],
	"lamina_sino": [1.05, 0.0, "el_fogo", 1.0],
	"tenaz_carapacu": [0.9, 0.0, "el_gelo", 0.82],
	"malho_lodo": [0.68, 2.0, "el_lodo", 0.9],
	"fuso_cinza": [1.3, -1.0, "el_sombra", 1.2],
	"badalo_arauto": [0.82, 1.0, "el_sino", 0.8],
	"maca_fonte": [0.88, 1.0, "el_agua", 1.2],
	"cetro_brasa_negra": [1.1, 0.0, "el_sombra", 0.95],
	"cajado_aprendiz": [1.4, -3.0, "el_fogo", 1.2],
	"cajado_triade": [1.3, -3.0, "el_raio", 1.1],
	"espada_vigia": [1.15, -1.0, "el_terra", 1.3],
	"espada_sal": [1.2, -1.0, "el_gelo", 1.22],
	"montante_caldeira": [0.8, 2.0, "el_fogo", 0.82],
	"punhos_rocha": [1.3, -2.0, "el_terra", 0.9],
	"foice_nevoa": [0.95, 1.0, "el_sombra", 0.88],
	"ancora_mare": [0.7, 2.0, "el_agua", 0.78],
	"presas_eco": [1.4, -2.0, "el_raio", 1.2],
	"arco_sentinela": [1.45, -4.0, "el_gelo", 1.05],
	"marreta_fornalha": [0.76, 2.0, "el_fogo", 0.88],
	"funda_batedor": [1.25, -1.0, "el_terra", 1.15],
	"cetro_sal": [1.15, -1.0, "el_gelo", 1.28],
	"bastao_andarilho": [1.12, 0.0, "el_agua", 1.12],
	"maca_sino": [0.9, 1.0, "el_sino", 1.08],
	"machado_gancho": [0.96, 0.0, "metal", 0.8],
	"harpa_bardo": [1.5, -9.0, "harpa_e", 1.0],
	"arco_caca": [1.45, -4.0, "el_terra", 1.35],
}
## Volume pela força do golpe: combo, pesado, carregado.
const ASSOBIO := [-7.0, -4.0, -2.0]
const ELEMENTO := [-13.0, -8.0, -5.0]
const GRAVE := [1.0, 0.92, 0.84]
## Habilidades em que a arma também corta o ar -> afinação do assobio.
const HABILIDADES := {"corte_do_sino": 0.95, "sino_rachado": 0.8, "casco_partilhado": 0.9, "afundar": 0.7, "mare_de_lodo": 0.65, "dobre_do_arauto": 0.75,
	"orbe_profano": 0.95, "eclipse_profano": 0.75, "onda_de_choque": 0.75, "pele_de_bigorna": 0.85, "investida_escudo": 0.8, "rede": 0.85,
	"arrastao": 0.7, "mare_funda": 0.65, "passo_do_eco": 1.35, "coro_de_trovoes": 1.2}
## Arma de corda: no lugar do assobio, a corda estica enquanto o ataque pesado é segurado e estala no tiro -> afinação do estalo.
const DE_CORDA := {"arco_sentinela": 1.05, "arco_caca": 1.2}
## A harpa do Bardo toca em vez de cortar o ar: cada golpe é uma nota, pela afinação (dó, mi, sol, e o acorde nos pesados).
const NOTAS := {"nota_dedo": ["harpa_c", -8.0, 1.0], "nota_volta": ["harpa_c", -8.0, 1.26], "nota_leque": ["harpa_c", -7.0, 1.5],
	"nota_cheia": ["harpa_e", -5.0, 1.0], "nota_cheia_forte": ["harpa_ataque", -4.0, 1.0]}
## Habilidades com som já no começo do gesto: [som, volume, afinação].
const NO_COMECO := {"flecha_da_sentinela": ["arco_puxa", -6.0, 1.7], "chuva_de_vigilia": ["arco_puxa", -6.0, 1.6]}
## Habilidades em que a batida soa inteira, como a do ataque carregado: [[som, volume, afinação], ...]. O som do efeito
## (HabArma.SONS) toca no lugar dele e chega à câmera uns 8 dB mais baixo, menos que um golpe comum.
const NO_ACERTO := {
	"arrastao": [["el_agua", -5.0, 0.72]], "mare_funda": [["el_agua", -4.0, 0.6]],
	"passo_do_eco": [["el_raio", -8.0, 1.2]], "coro_de_trovoes": [["el_raio", -8.0, 0.9]],
	"flecha_da_sentinela": [["arco_solta", -3.0, 0.75], ["el_gelo", -5.0, 0.8]], "chuva_de_vigilia": [["arco_solta", -3.0, 0.85], ["el_gelo", -6.0, 1.05]],
}
## Quem está longe ouve pela distância (Fx.play_em); a câmera fica a uns 18 m, então o som sai mais forte de lá.
const LONGE := 6.0


## Aviso da coreografia: ev = [segundo, nome, ...].
static func evento(p, nome: String, ev: Array) -> void:
	var aviso := String(ev[1])
	if not Combos.GOLPES.has(nome):
		if aviso == "corte" and HABILIDADES.has(nome):
			_tocar(p, "golpe", -4.0, 0.08, float(HABILIDADES[nome]))
		elif aviso == "comeca" and NO_COMECO.has(nome):
			var c: Array = NO_COMECO[nome]
			_tocar(p, String(c[0]), float(c[1]), 0.05, float(c[2]))
		elif aviso == "acerto" and NO_ACERTO.has(nome):
			for c: Array in NO_ACERTO[nome]:
				_tocar(p, String(c[0]), float(c[1]), 0.05, float(c[2]))
		return
	if NOTAS.has(nome):
		if aviso == "acerto":
			_tocar(p, NOTAS[nome][0], NOTAS[nome][1], 0.0, NOTAS[nome][2])
		return
	var a: Array = ARMAS.get(String(p.weapon_id), ARMAS["maos"])
	var n := Combos.nivel(nome)
	var corda := float(DE_CORDA.get(String(p.weapon_id), 0.0))
	if corda > 0.0:
		if aviso == "prepara":
			_tocar(p, "arco_puxa", -8.0, 0.05, 1.5)
		elif aviso == "acerto":
			_tocar(p, "arco_solta", ASSOBIO[n], 0.06, corda * GRAVE[n])
	elif aviso == "corte":
		_tocar(p, "golpe", ASSOBIO[n] + float(a[1]), 0.1, float(a[0]) * GRAVE[n])
	if aviso == "acerto" and (n > 0 or _fecha_combo(p.arma_dos_golpes() if p.has_method("arma_dos_golpes") else String(p.weapon_id), nome)):
		# o Mago solta o elemento da vez, que nem sempre é o da arma
		var el: String = p.elemento_da_mao() if p.has_method("elemento_da_mao") else ""
		_tocar(p, String(a[2]) if el in ["", Elementos.da_arma(String(p.weapon_id))] else "el_" + el, ELEMENTO[n], 0.05, float(a[3]) * GRAVE[n])


## A energia subindo na arma, dentro da `carga` (VfxGolpes.Carga): some junto com ela.
static func preparo(p, carga: Node3D) -> Node:
	if not Fx.gravados.has("carga"):
		return null
	var som: Node
	if p.remoto:
		som = AudioStreamPlayer3D.new()
		som.unit_size = 7.0
		som.max_distance = 55.0
		som.volume_db = -10.0 + LONGE
	else:
		som = AudioStreamPlayer.new()
		som.volume_db = -10.0
	som.stream = Fx.gravados["carga"][0]
	som.pitch_scale = clampf(sqrt(float(ARMAS.get(String(p.weapon_id), ARMAS["maos"])[0])), 0.85, 1.15)
	carga.add_child(som)
	som.play()
	return som


## O último golpe do combo fecha com um toque do elemento.
static func _fecha_combo(arma: String, nome: String) -> bool:
	return Combos.ARMAS.has(arma) and String((Combos.ARMAS[arma]["combo"] as Array).back()) == nome


static func _tocar(p, som: String, volume: float, varia: float, tom: float) -> void:
	if p.remoto:
		Fx.play_em(som, p.global_position, volume + LONGE, varia, tom)
	else:
		Fx.play(som, volume, varia, tom)
