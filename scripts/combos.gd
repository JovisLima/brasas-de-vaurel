## Golpes de cada arma do jogador: a sequência do combo (botão direito), o ataque pesado (botão esquerdo) e o carregado
## (segurar o botão esquerdo). Aqui ficam só os números de jogo; o movimento está em movimentos.gd e o efeito em
## vfx_golpes.gd, com os mesmos nomes. Um golpe sem linha em GOLPES usa os valores de PADRAO.
##   "dano"    vezes o dano da arma          "tempo"   vezes a recarga da arma até o próximo golpe
##   "alcance" metros a mais (ou a menos)    "forma"   arco (cosseno em "arco"), linha ("largura" para cada lado), circulo
##                                                     ou tiro (projétil: os números dele estão em tiro.gd)
##   "tonto"   segundos que o alvo fica zonzo "anda"   quanto o jogador anda enquanto golpeia (1 = normal)
## O combo tem média 1 de dano por segundo; o pesado e o carregado trocam rapidez por área e por deixar o alvo zonzo.
extends RefCounted

## Golpe sem nome (testes, robôs e o boneco sem esqueleto): o de sempre, e o carregado que varre em volta.
const CARGA_DANO := 2.5
const CARGA_ALCANCE := 0.8
const SEM_NOME := {"dano": 1.0, "tempo": 1.0, "alcance": 0.0, "forma": "arco", "arco": 0.38, "largura": 0.8, "tonto": 0.0, "anda": 1.0}
const SEM_NOME_FORTE := {"dano": CARGA_DANO, "tempo": 1.5, "alcance": CARGA_ALCANCE, "forma": "arco", "arco": -0.3, "largura": 0.8, "tonto": 0.6, "anda": 1.0}
const PADRAO := {"dano": 1.0, "tempo": 1.0, "alcance": 0.0, "forma": "arco", "arco": 0.3, "largura": 0.8, "tonto": 0.0, "anda": 0.55}
const PADRAO_PESADO := {"dano": 1.9, "tempo": 1.75, "alcance": 0.35, "forma": "arco", "arco": 0.1, "largura": 1.1, "tonto": 0.35, "anda": 0.2}
const PADRAO_CARREGADO := {"dano": 2.5, "tempo": 1.6, "alcance": 0.8, "forma": "arco", "arco": -0.3, "largura": 1.4, "tonto": 0.6, "anda": 0.15}
## O que um golpe de tiro não diz (tiro.gd).
const PADRAO_TIRO := {"vel": 24.0, "raio": 0.3, "atravessa": 0, "quantos": 1, "abre": 0.0, "explode": 0.0, "explode_dano": 0.6, "tonto": 0.0}

const ARMAS := {
	"maos": {"combo": ["jab", "cruzado", "gancho", "uppercut"], "pesado": "soco_chao", "carregado": "soco_chao_forte"},
	"machado_madeira": {"combo": ["lenha_dir", "lenha_esq", "lenha_cima"], "pesado": "racha_tora", "carregado": "racha_tora_forte"},
	"machado_pedra": {"combo": ["talho_largo", "talho_reves", "talho_salto"], "pesado": "redemoinho", "carregado": "redemoinho_forte"},
	"martelo_pedra": {"combo": ["marreta_dir", "marreta_esq", "marretada"], "pesado": "estaca", "carregado": "estaca_forte"},
	"lanca_sal": {"combo": ["sal_estocada", "sal_alta", "sal_varrida"], "pesado": "sal_cravo", "carregado": "sal_cravo_forte"},
	"racha_nevoa": {"combo": ["raio_dir", "raio_esq", "raio_giro"], "pesado": "raio_roda", "carregado": "raio_roda_forte"},
	"lanca_mare": {"combo": ["mare_rasteira", "mare_molinete", "mare_estocada"], "pesado": "mare_onda", "carregado": "mare_onda_forte"},
	"lamina_sino": {"combo": ["sino_corte", "sino_sobe", "sino_giro", "sino_ponta"], "pesado": "sino_meia_lua", "carregado": "sino_meia_lua_forte"},
	"tenaz_carapacu": {"combo": ["tenaz_gancho", "tenaz_volta", "tenaz_esmaga"], "pesado": "tenaz_mordida", "carregado": "tenaz_mordida_forte"},
	"malho_lodo": {"combo": ["lodo_pendulo", "lodo_volta", "lodo_queda"], "pesado": "lodo_onda", "carregado": "lodo_onda_forte"},
	"fuso_cinza": {"combo": ["fuso_pica", "fuso_pica_alto", "fuso_roda", "fuso_broca"], "pesado": "fuso_trama", "carregado": "fuso_trama_forte"},
	"badalo_arauto": {"combo": ["badalo_dir", "badalo_esq", "badalo_cima"], "pesado": "badalo_gongo", "carregado": "badalo_gongo_forte"},
	"maca_fonte": {"combo": ["fonte_onda", "fonte_sobe", "fonte_cai"], "pesado": "fonte_jorro", "carregado": "fonte_jorro_forte"},
	"cetro_brasa_negra": {"combo": ["cetro_estocada", "cetro_varrida", "cetro_batida"], "pesado": "cetro_foice", "carregado": "cetro_foice_forte"},
	"espada_vigia": {"combo": ["vigia_corte", "vigia_reves", "vigia_escudada"], "pesado": "vigia_talho", "carregado": "vigia_talho_forte"},
	"espada_sal": {"combo": ["vigia_corte", "vigia_estocada", "vigia_escudada"], "pesado": "vigia_talho", "carregado": "vigia_talho_forte"},
	"montante_caldeira": {"combo": ["caldeira_dir", "caldeira_esq", "caldeira_queda"], "pesado": "caldeira_brecha", "carregado": "caldeira_brecha_forte"},
	"punhos_rocha": {"combo": ["rocha_direto", "rocha_cruzado", "rocha_gancho", "rocha_marreta"], "pesado": "rocha_palmas", "carregado": "rocha_palmas_forte"},
	"foice_nevoa": {"combo": ["foice_ceifa", "foice_volta", "foice_giro"], "pesado": "foice_guilhotina", "carregado": "foice_guilhotina_forte"},
	"ancora_mare": {"combo": ["ancora_dir", "ancora_giro", "ancora_queda"], "pesado": "ancora_cravo", "carregado": "ancora_cravo_forte"},
	"presas_eco": {"combo": ["presas_dir", "presas_esq", "presas_tesoura", "presas_giro"], "pesado": "presas_mergulho", "carregado": "presas_mergulho_forte"},
	"arco_sentinela": {"combo": ["arco_tiro", "arco_segundo", "arco_leque"], "pesado": "arco_perfura", "carregado": "arco_perfura_forte"},
	"cajado_aprendiz": {"combo": ["cajado_dir", "cajado_esq", "cajado_leque"], "pesado": "cajado_orbe", "carregado": "cajado_orbe_forte"},
	"cajado_triade": {"combo": ["cajado_dir", "cajado_esq", "cajado_leque"], "pesado": "cajado_orbe", "carregado": "cajado_orbe_forte"},
	# armas de classe (armas_de_classe.gd)
	"marreta_fornalha": {"combo": ["forja_bate", "forja_rebate", "forja_tempera"], "pesado": "forja_bigorna", "carregado": "forja_bigorna_forte"},
	"funda_batedor": {"combo": ["pedra_lado", "pedra_cima", "pedra_dupla"], "pesado": "pedra_rochedo", "carregado": "pedra_rochedo_forte"},
	"cetro_sal": {"combo": ["salina_dir", "salina_esq", "salina_semeia"], "pesado": "salina_flor", "carregado": "salina_flor_forte"},
	"bastao_andarilho": {"combo": ["estrada_varre", "estrada_gira", "estrada_ponta"], "pesado": "estrada_vento", "carregado": "estrada_vento_forte"},
	"maca_sino": {"combo": ["toque_dir", "toque_esq", "toque_alto"], "pesado": "toque_repique", "carregado": "toque_repique_forte"},
	"machado_gancho": {"combo": ["engate_dir", "engate_puxa", "engate_crava"], "pesado": "engate_arrasto", "carregado": "engate_arrasto_forte"},
	"harpa_bardo": {"combo": ["nota_dedo", "nota_volta", "nota_leque"], "pesado": "nota_cheia", "carregado": "nota_cheia_forte"},
	"arco_caca": {"combo": ["caca_tiro", "caca_rapido", "caca_dupla"], "pesado": "caca_certeira", "carregado": "caca_certeira_forte"},
}

const GOLPES := {
	# mãos nuas: dois socos rápidos, gancho e uppercut que abre a guarda
	"jab": {"dano": 0.8, "tempo": 0.75, "arco": 0.5},
	"cruzado": {"dano": 0.95, "tempo": 0.9, "arco": 0.5, "alcance": 0.1},
	"gancho": {"dano": 1.0, "tempo": 1.0},
	"uppercut": {"dano": 1.3, "tempo": 1.35, "tonto": 0.25},
	"soco_chao": {"forma": "circulo", "alcance": 0.3},
	"soco_chao_forte": {"forma": "circulo", "alcance": 0.9},
	# machado de madeira: lenhador
	"lenha_dir": {"dano": 0.95, "tempo": 0.95},
	"lenha_esq": {"dano": 0.95, "tempo": 0.95},
	"lenha_cima": {"dano": 1.15, "tempo": 1.15, "arco": 0.55},
	"racha_tora": {"forma": "linha", "largura": 0.9, "alcance": 0.5},
	"racha_tora_forte": {"forma": "linha", "largura": 1.2, "alcance": 1.4},
	# machado de pedra: talhos largos
	"talho_largo": {"dano": 0.95, "tempo": 0.95, "arco": 0.0},
	"talho_reves": {"dano": 0.95, "tempo": 0.95, "arco": 0.1},
	"talho_salto": {"dano": 1.2, "tempo": 1.2, "arco": 0.4, "tonto": 0.2, "anda": 0.35},
	"redemoinho": {"forma": "circulo", "alcance": 0.4, "anda": 0.45},
	"redemoinho_forte": {"forma": "circulo", "alcance": 0.9, "anda": 0.45},
	# martelo de pedra: varre, volta e crava; o pesado levanta uma fila de rochas
	"marreta_dir": {"dano": 0.9, "tempo": 0.9, "arco": 0.05, "anda": 0.45},
	"marreta_esq": {"dano": 0.9, "tempo": 0.9, "arco": 0.05, "anda": 0.45},
	"marretada": {"dano": 1.25, "tempo": 1.25, "arco": 0.35, "tonto": 0.3, "anda": 0.3},
	"estaca": {"forma": "linha", "largura": 1.1, "alcance": 2.0},
	"estaca_forte": {"forma": "arco", "arco": 0.42, "alcance": 3.4},
	# lança de sal: ponta rápida e varrida
	"sal_estocada": {"dano": 0.9, "tempo": 0.9, "forma": "linha", "largura": 0.7},
	"sal_alta": {"dano": 0.9, "tempo": 0.9, "forma": "linha", "largura": 0.7},
	"sal_varrida": {"dano": 1.2, "tempo": 1.25, "arco": -0.1, "alcance": -0.2},
	"sal_cravo": {"forma": "linha", "largura": 1.0, "alcance": 1.2},
	"sal_cravo_forte": {"forma": "circulo", "alcance": 0.6},
	# racha-névoa: raio, três cortes de pressa
	"raio_dir": {"dano": 0.85, "tempo": 0.82},
	"raio_esq": {"dano": 0.85, "tempo": 0.82},
	"raio_giro": {"dano": 1.35, "tempo": 1.35, "forma": "circulo", "alcance": 0.1},
	"raio_roda": {"forma": "linha", "largura": 0.9, "alcance": 3.0},
	"raio_roda_forte": {"forma": "linha", "largura": 1.3, "alcance": 4.5},
	# lança da maré: rasteira, molinete e onda
	"mare_rasteira": {"dano": 0.95, "tempo": 0.95, "arco": -0.05, "alcance": -0.2},
	"mare_molinete": {"dano": 0.95, "tempo": 1.0, "forma": "circulo", "alcance": -0.7},
	"mare_estocada": {"dano": 1.1, "tempo": 1.05, "forma": "linha", "largura": 0.8, "alcance": 0.3},
	"mare_onda": {"forma": "linha", "largura": 1.4, "alcance": 1.6},
	"mare_onda_forte": {"arco": 0.3, "alcance": 2.4},
	# lâmina do sino quebrado: esgrima
	"sino_corte": {"dano": 0.9, "tempo": 0.9},
	"sino_sobe": {"dano": 0.9, "tempo": 0.9},
	"sino_giro": {"dano": 1.05, "tempo": 1.05, "forma": "circulo"},
	"sino_ponta": {"dano": 1.15, "tempo": 1.15, "forma": "linha", "largura": 0.7, "alcance": 0.7},
	"sino_meia_lua": {"arco": 0.25, "alcance": 1.4},
	"sino_meia_lua_forte": {"arco": 0.1, "alcance": 2.4},
	# tenaz do carapaçu: engancha, puxa e esmaga
	"tenaz_gancho": {"dano": 0.9, "tempo": 0.9},
	"tenaz_volta": {"dano": 0.9, "tempo": 0.9},
	"tenaz_esmaga": {"dano": 1.2, "tempo": 1.2, "arco": 0.45, "tonto": 0.3},
	"tenaz_mordida": {"arco": 0.35, "alcance": 0.8, "tonto": 0.6},
	"tenaz_mordida_forte": {"arco": 0.2, "alcance": 1.4, "tonto": 1.0},
	# malho do lodo: pêndulo pesado
	"lodo_pendulo": {"dano": 0.9, "tempo": 0.9, "arco": 0.1, "anda": 0.4},
	"lodo_volta": {"dano": 0.9, "tempo": 0.9, "arco": 0.0, "anda": 0.4},
	"lodo_queda": {"dano": 1.2, "tempo": 1.2, "forma": "circulo", "alcance": -0.2, "anda": 0.25},
	"lodo_onda": {"forma": "linha", "largura": 1.5, "alcance": 1.4},
	"lodo_onda_forte": {"forma": "circulo", "alcance": 1.6},
	# fuso de cinza: picadas, roda e broca
	"fuso_pica": {"dano": 0.7, "tempo": 0.68, "forma": "linha", "largura": 0.6},
	"fuso_pica_alto": {"dano": 0.75, "tempo": 0.72, "forma": "linha", "largura": 0.6},
	"fuso_roda": {"dano": 1.15, "tempo": 1.2, "arco": 0.2, "alcance": -0.2},
	"fuso_broca": {"dano": 1.4, "tempo": 1.4, "forma": "linha", "largura": 0.75, "alcance": 0.5},
	"fuso_trama": {"forma": "circulo", "alcance": 0.2},
	"fuso_trama_forte": {"forma": "circulo", "alcance": 1.0},
	# badalo do arauto: cada golpe é uma badalada
	"badalo_dir": {"dano": 0.92, "tempo": 0.92},
	"badalo_esq": {"dano": 0.92, "tempo": 0.92},
	"badalo_cima": {"dano": 1.16, "tempo": 1.16, "arco": 0.3, "tonto": 0.25},
	"badalo_gongo": {"forma": "circulo", "alcance": 0.6, "tonto": 0.6},
	"badalo_gongo_forte": {"forma": "circulo", "alcance": 1.4, "tonto": 1.0},
	# maça da fonte morna: arcos de água
	"fonte_onda": {"dano": 0.92, "tempo": 0.92, "arco": 0.1},
	"fonte_sobe": {"dano": 0.92, "tempo": 0.92},
	"fonte_cai": {"dano": 1.16, "tempo": 1.16, "arco": 0.35},
	"fonte_jorro": {"forma": "circulo", "alcance": 0.3},
	"fonte_jorro_forte": {"forma": "circulo", "alcance": 1.0},
	# cetro de brasa negra: bastão de combate
	"cetro_estocada": {"dano": 0.9, "tempo": 0.9, "forma": "linha", "largura": 0.75},
	"cetro_varrida": {"dano": 0.95, "tempo": 0.95, "arco": 0.0},
	"cetro_batida": {"dano": 1.15, "tempo": 1.15, "forma": "circulo", "alcance": -0.6, "tonto": 0.2},
	"cetro_foice": {"arco": 0.0, "alcance": 0.9},
	"cetro_foice_forte": {"arco": -0.2, "alcance": 1.6},
	# espadas de quem luta com escudo
	"vigia_corte": {"dano": 0.92, "tempo": 0.92},
	"vigia_reves": {"dano": 0.92, "tempo": 0.92},
	"vigia_estocada": {"dano": 0.95, "tempo": 0.92, "forma": "linha", "largura": 0.7, "alcance": 0.3},
	"vigia_escudada": {"dano": 1.15, "tempo": 1.16, "arco": 0.45, "alcance": -0.6, "tonto": 0.5},
	"vigia_talho": {"arco": 0.35, "alcance": 0.4},
	"vigia_talho_forte": {"arco": 0.1, "alcance": 1.0},
	# montante da caldeira: aço pesado, varridas largas e a brecha de lava no chão
	"caldeira_dir": {"dano": 0.92, "tempo": 0.92, "arco": 0.0, "anda": 0.4},
	"caldeira_esq": {"dano": 0.92, "tempo": 0.92, "arco": 0.05, "anda": 0.4},
	"caldeira_queda": {"dano": 1.22, "tempo": 1.2, "arco": 0.4, "alcance": 0.2, "tonto": 0.25, "anda": 0.25},
	"caldeira_brecha": {"forma": "linha", "largura": 1.2, "alcance": 2.6},
	"caldeira_brecha_forte": {"arco": 0.35, "alcance": 3.4},
	# punhos de rocha-viva: soco curto e pesado; o pesado bate palmas de pedra
	"rocha_direto": {"dano": 0.85, "tempo": 0.82, "arco": 0.4},
	"rocha_cruzado": {"dano": 0.9, "tempo": 0.86, "arco": 0.35},
	"rocha_gancho": {"dano": 1.0, "tempo": 1.0, "arco": 0.3, "tonto": 0.2},
	"rocha_marreta": {"dano": 1.3, "tempo": 1.36, "forma": "circulo", "alcance": 0.5, "tonto": 0.3, "anda": 0.3},
	"rocha_palmas": {"arco": 0.25, "alcance": 1.4, "tonto": 0.6},
	"rocha_palmas_forte": {"forma": "circulo", "alcance": 2.2, "tonto": 0.9},
	# foice da névoa: ceifa longe, com o gume para dentro
	"foice_ceifa": {"dano": 0.92, "tempo": 0.92, "arco": -0.05},
	"foice_volta": {"dano": 0.92, "tempo": 0.92, "arco": 0.05},
	"foice_giro": {"dano": 1.2, "tempo": 1.22, "forma": "circulo", "alcance": -0.3, "anda": 0.4},
	"foice_guilhotina": {"forma": "linha", "largura": 1.0, "alcance": 1.8},
	"foice_guilhotina_forte": {"forma": "circulo", "alcance": 0.9},
	# âncora da maré funda: o peso leva o corpo
	"ancora_dir": {"dano": 0.92, "tempo": 0.92, "arco": 0.0, "anda": 0.4},
	"ancora_giro": {"dano": 0.98, "tempo": 1.0, "forma": "circulo", "alcance": -0.1, "anda": 0.4},
	"ancora_queda": {"dano": 1.18, "tempo": 1.15, "arco": 0.3, "alcance": 0.3, "tonto": 0.3, "anda": 0.25},
	"ancora_cravo": {"forma": "circulo", "alcance": 0.7, "tonto": 0.5},
	"ancora_cravo_forte": {"forma": "circulo", "alcance": 1.7, "tonto": 0.8},
	# presas do eco: uma lâmina em cada mão
	"presas_dir": {"dano": 0.8, "tempo": 0.78},
	"presas_esq": {"dano": 0.8, "tempo": 0.78},
	"presas_tesoura": {"dano": 1.05, "tempo": 1.0, "arco": 0.35, "alcance": 0.2},
	"presas_giro": {"dano": 1.35, "tempo": 1.44, "forma": "circulo", "alcance": 0.1},
	"presas_mergulho": {"arco": 0.25, "alcance": 1.0},
	"presas_mergulho_forte": {"forma": "circulo", "alcance": 1.6},
	# arco da sentinela: dois tiros, três em leque, e a lança de gelo que atravessa todo mundo no pesado
	"arco_tiro": {"dano": 0.94, "tempo": 0.92, "forma": "tiro", "vel": 34.0, "raio": 0.3, "anda": 0.45},
	"arco_segundo": {"dano": 0.94, "tempo": 0.88, "forma": "tiro", "vel": 34.0, "raio": 0.3, "anda": 0.45},
	"arco_leque": {"dano": 0.54, "tempo": 1.2, "forma": "tiro", "alcance": -1.5, "vel": 32.0, "raio": 0.3, "quantos": 3, "abre": 10.0, "anda": 0.25},
	"arco_perfura": {"forma": "tiro", "alcance": 1.5, "vel": 40.0, "raio": 0.55, "atravessa": 99, "tonto": 0.35},
	"arco_perfura_forte": {"forma": "tiro", "alcance": 3.5, "vel": 40.0, "raio": 0.9, "atravessa": 99, "tonto": 0.6},
	# cajados: dois dardos, três em leque, e um orbe que estoura no pesado
	"cajado_dir": {"dano": 0.92, "tempo": 0.92, "forma": "tiro", "vel": 26.0, "raio": 0.35},
	"cajado_esq": {"dano": 0.92, "tempo": 0.92, "forma": "tiro", "vel": 26.0, "raio": 0.35},
	"cajado_leque": {"dano": 0.52, "tempo": 1.16, "forma": "tiro", "vel": 26.0, "raio": 0.3, "quantos": 3, "abre": 9.0},
	"cajado_orbe": {"forma": "tiro", "alcance": 0.0, "vel": 17.0, "raio": 0.45, "explode": 2.0, "explode_dano": 0.6, "tonto": 0.35},
	"cajado_orbe_forte": {"forma": "tiro", "alcance": 1.0, "vel": 17.0, "raio": 0.6, "explode": 3.0, "explode_dano": 0.7, "tonto": 0.6},
	# marreta de fornalha (Fundidor): bate, rebate de baixo para cima e a volta inteira que tempera o chão
	"forja_bate": {"dano": 0.92, "tempo": 0.92, "arco": 0.2, "anda": 0.4},
	"forja_rebate": {"dano": 0.92, "tempo": 0.92, "arco": 0.15, "anda": 0.4},
	"forja_tempera": {"dano": 1.2, "tempo": 1.22, "forma": "circulo", "alcance": -0.1, "tonto": 0.25, "anda": 0.3},
	"forja_bigorna": {"forma": "circulo", "alcance": 0.6, "tonto": 0.5},
	"forja_bigorna_forte": {"forma": "circulo", "alcance": 1.6, "tonto": 0.8},
	# funda (Batedor): gira do lado, por cima, solta duas; o pesado arremessa um rochedo que estoura
	"pedra_lado": {"dano": 0.94, "tempo": 0.92, "forma": "tiro", "vel": 27.0, "raio": 0.32, "anda": 0.55},
	"pedra_cima": {"dano": 0.94, "tempo": 0.9, "forma": "tiro", "vel": 27.0, "raio": 0.32, "anda": 0.55},
	"pedra_dupla": {"dano": 0.7, "tempo": 1.18, "forma": "tiro", "vel": 25.0, "raio": 0.3, "quantos": 2, "abre": 8.0, "anda": 0.35},
	"pedra_rochedo": {"forma": "tiro", "vel": 19.0, "raio": 0.5, "explode": 1.9, "explode_dano": 0.6, "tonto": 0.4},
	"pedra_rochedo_forte": {"forma": "tiro", "alcance": 1.0, "vel": 19.0, "raio": 0.7, "explode": 2.8, "explode_dano": 0.7, "tonto": 0.7},
	# cetro de sal (Curandeira): risca, volta e semeia um punhado de sal à frente; o pesado abre uma flor de cristal
	"salina_dir": {"dano": 0.92, "tempo": 0.92},
	"salina_esq": {"dano": 0.92, "tempo": 0.92, "arco": 0.15},
	"salina_semeia": {"dano": 1.18, "tempo": 1.18, "arco": 0.45, "alcance": 0.9},
	"salina_flor": {"forma": "circulo", "alcance": 0.7},
	"salina_flor_forte": {"forma": "circulo", "alcance": 1.6, "tonto": 0.8},
	# bastão do Andarilho: varre, gira com o corpo e fura de baixo; o pesado empurra uma lufada de névoa pela trilha
	"estrada_varre": {"dano": 0.92, "tempo": 0.92, "arco": -0.05, "alcance": -0.2},
	"estrada_gira": {"dano": 0.98, "tempo": 1.0, "forma": "circulo", "alcance": -0.5},
	"estrada_ponta": {"dano": 1.12, "tempo": 1.08, "forma": "linha", "largura": 0.8, "alcance": 0.5},
	"estrada_vento": {"forma": "linha", "largura": 1.3, "alcance": 2.4},
	"estrada_vento_forte": {"forma": "circulo", "alcance": 0.9},
	# maça-sino (Sineiro): dois toques e a badalada no chão; o pesado repica em volta
	"toque_dir": {"dano": 0.92, "tempo": 0.92, "arco": 0.15},
	"toque_esq": {"dano": 0.92, "tempo": 0.92, "arco": 0.15},
	"toque_alto": {"dano": 1.16, "tempo": 1.16, "arco": 0.35, "alcance": 0.2, "tonto": 0.3},
	"toque_repique": {"forma": "circulo", "alcance": 0.6, "tonto": 0.6},
	"toque_repique_forte": {"forma": "circulo", "alcance": 1.5, "tonto": 1.0},
	# machado-gancho (Armadilheiro): talha, engancha e puxa, crava; o pesado lança o gancho e arrasta a corrente
	"engate_dir": {"dano": 0.92, "tempo": 0.92, "arco": 0.1},
	"engate_puxa": {"dano": 0.94, "tempo": 0.94, "arco": 0.2, "alcance": 0.2},
	"engate_crava": {"dano": 1.14, "tempo": 1.14, "arco": 0.45, "tonto": 0.2},
	"engate_arrasto": {"forma": "linha", "largura": 1.0, "alcance": 2.8, "tonto": 0.5},
	"engate_arrasto_forte": {"arco": 0.3, "alcance": 3.2, "tonto": 0.8},
	# harpa (Bardo): uma corda, a volta da mão e a escala de três notas; o pesado é o acorde cheio, que estoura
	"nota_dedo": {"dano": 0.94, "tempo": 0.9, "forma": "tiro", "vel": 24.0, "raio": 0.35, "anda": 0.6},
	"nota_volta": {"dano": 0.94, "tempo": 0.9, "forma": "tiro", "vel": 24.0, "raio": 0.35, "anda": 0.6},
	"nota_leque": {"dano": 0.54, "tempo": 1.2, "forma": "tiro", "vel": 22.0, "raio": 0.32, "quantos": 3, "abre": 12.0, "anda": 0.4},
	"nota_cheia": {"forma": "tiro", "vel": 16.0, "raio": 0.5, "explode": 2.1, "explode_dano": 0.6, "tonto": 0.35},
	"nota_cheia_forte": {"forma": "tiro", "alcance": 1.0, "vel": 16.0, "raio": 0.7, "explode": 3.1, "explode_dano": 0.7, "tonto": 0.6},
	# arco de caça (Caçador): mirado, de quadril e dois de uma vez; o pesado atravessa quem estiver na linha
	"caca_tiro": {"dano": 0.94, "tempo": 0.92, "forma": "tiro", "vel": 36.0, "raio": 0.3, "anda": 0.5},
	"caca_rapido": {"dano": 0.86, "tempo": 0.82, "forma": "tiro", "vel": 36.0, "raio": 0.3, "anda": 0.6},
	"caca_dupla": {"dano": 0.74, "tempo": 1.2, "forma": "tiro", "vel": 34.0, "raio": 0.3, "quantos": 2, "abre": 6.0, "anda": 0.3},
	"caca_certeira": {"forma": "tiro", "alcance": 1.5, "vel": 44.0, "raio": 0.4, "atravessa": 3, "tonto": 0.3},
	"caca_certeira_forte": {"forma": "tiro", "alcance": 3.5, "vel": 48.0, "raio": 0.6, "atravessa": 99, "tonto": 0.6},
	# Bola de Fogo do Mago: não é golpe de arma nenhuma, só usa o mesmo voo (mago.gd). "cabeca": tamanho dela no desenho (m)
	"bola_de_fogo": {"forma": "tiro", "vel": 19.0, "raio": 0.5, "explode": 3.0, "explode_dano": 0.75, "cabeca": 0.62},
}

## Movimento (movimentos_hab.gd) da Especial e da Suprema de cada lendária e das duas habilidades de cada classe.
## "" = o movimento não vem daqui (o salto do Andarilho é o corpo inteiro que voa: player._saltar).
const LENDARIAS := {
	"lamina_sino": ["corte_do_sino", "sino_rachado"],
	"tenaz_carapacu": ["casco_partilhado", "muralha_carapaca"],
	"malho_lodo": ["afundar", "mare_de_lodo"],
	"fuso_cinza": ["fio_curador", "tear_da_vida"],
	"badalo_arauto": ["toque_de_coragem", "dobre_do_arauto"],
	"maca_fonte": ["chuva_morna", "nascente"],
	"cetro_brasa_negra": ["orbe_profano", "eclipse_profano"],
	"ancora_mare": ["arrastao", "mare_funda"],
	"presas_eco": ["passo_do_eco", "coro_de_trovoes"],
	"arco_sentinela": ["flecha_da_sentinela", "chuva_de_vigilia"],
}
const OFICIOS := {
	"fundidor": ["onda_de_choque", "pele_de_bigorna"],
	"batedor": ["funda", "chuva_de_pedras"],
	"curandeira": ["circulo_de_sal", "socorro_da_mare"],
	"andarilho": ["passo_de_nevoa", ""],
	"sineiro": ["badalada", "dobre_protetor"],
	"armadilheiro": ["armar", "erguer_torre"],
	"bardo": ["cancao", "refrao"],
	"cacador": ["laco", "rede"],
	"baluarte": ["investida_escudo", "muralha_viva"],
	"mago": ["roda_dos_elementos", "conjuncao"],
}

static var _cache := {}


## Nome do golpe da arma. forca: 0 = combo (na posição i), 1 = pesado, 2 = carregado. "" se a arma não tem tabela.
static func nome(arma: String, forca: int, i: int = 0) -> String:
	var a: Dictionary = ARMAS.get(arma, {})
	if a.is_empty():
		return ""
	match forca:
		1:
			return a["pesado"]
		2:
			return a["carregado"]
	var c: Array = a["combo"]
	return c[posmod(i, c.size())]


## 0 = golpe do combo, 1 = pesado, 2 = carregado.
static func nivel(golpe_nome: String) -> int:
	for arma in ARMAS:
		if ARMAS[arma]["pesado"] == golpe_nome:
			return 1
		if ARMAS[arma]["carregado"] == golpe_nome:
			return 2
	return 0


## Números do golpe, já com o padrão do nível dele. "" devolve o golpe sem nome.
static func golpe(golpe_nome: String, forte: bool = false) -> Dictionary:
	if golpe_nome == "":
		return SEM_NOME_FORTE if forte else SEM_NOME
	if not _cache.has(golpe_nome):
		var d: Dictionary = [PADRAO, PADRAO_PESADO, PADRAO_CARREGADO][nivel(golpe_nome)].duplicate()
		if eh_tiro(golpe_nome):
			d.merge(PADRAO_TIRO, true)
			d["alcance"] = 0.0
		d.merge(GOLPES.get(golpe_nome, {}), true)
		_cache[golpe_nome] = d
	return _cache[golpe_nome]


## O golpe solta um projétil (tiro.gd)?
static func eh_tiro(golpe_nome: String) -> bool:
	return String((GOLPES.get(golpe_nome, {}) as Dictionary).get("forma", "")) == "tiro"


## A arma bate de longe (o primeiro golpe do combo é um tiro)?
static func de_tiro(arma: String) -> bool:
	return eh_tiro(nome(arma, 0))


## Movimento da habilidade ligada a `acao` ("skill", "skill2", "arma_especial", "arma_suprema"); "" se não há um.
static func habilidade(acao: String, arma: String, oficio: String) -> String:
	var l: Array = LENDARIAS.get(arma, []) if acao.begins_with("arma_") else OFICIOS.get(oficio, [])
	return "" if l.is_empty() else String(l[1 if acao in ["arma_suprema", "skill2"] else 0])


## Segundos até o próximo golpe poder sair.
static func recarga(arma: String, golpe_nome: String, forte: bool = false) -> float:
	return float(Game.WEAPONS.get(arma, {}).get("recarga", 0.45)) * float(golpe(golpe_nome, forte)["tempo"]) * (0.9 if arma == "machado_madeira" else 1.0)


## O golpe é desta arma? (o anfitrião confere o nome que o convidado manda)
static func da_arma(arma: String, golpe_nome: String) -> bool:
	var a: Dictionary = ARMAS.get(arma, {})
	return not a.is_empty() and (golpe_nome in a["combo"] or golpe_nome == a["pesado"] or golpe_nome == a["carregado"])


## O alvo (já no plano do chão, a partir de quem bate) está dentro do golpe? `raio` é o corpo do alvo.
static func acerta(g: Dictionary, frente: Vector3, ate: Vector3, raio: float, alcance: float) -> bool:
	var d := ate.length()
	if d - raio > alcance:
		return false
	match String(g["forma"]):
		"circulo":
			return true
		"linha", "tiro":
			var z := frente.dot(ate)
			return z > -raio * 0.5 and absf(frente.x * ate.z - frente.z * ate.x) <= float(g["largura"]) + raio
	return d <= 0.3 or frente.dot(ate / maxf(d, 0.001)) >= float(g["arco"])
