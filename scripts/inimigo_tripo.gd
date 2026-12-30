## Visual dos inimigos do Tripo sem esqueleto: Rastejante (6 patas), Vulto (fumaça), Asa-Fuligem,
## Bruto, Bruto Brasa-Negra, Pavio Apagado, Guardião da Fenda, Cuspidor, Sentinela e os
## seis colossos (Carapaçu, Tecelão, Eco, Mãe-Lodo, Arauto e Silêncio). O balanço de pernas, braços e asas
## fica no shader (scripts/inimigo_tripo.gdshader); aqui fica o corpo (balanço, inclinação, bote)
## e o estado. Responde a Modelos.tocar_monstro() pelo método acao(), então funciona igual no coop.
extends Node3D

const SHADER := preload("res://scripts/inimigo_tripo.gdshader")
const GolpePorCima := preload("res://scripts/golpe_por_cima.gd")
const AsasAbertas := preload("res://scripts/asas_abertas.gd")
const CorrenteArauto := preload("res://scripts/corrente_arauto.gd")
const PatasVivas := preload("res://scripts/patas_vivas.gd")
const PesVivos := preload("res://scripts/pes_vivos.gd")
const QuatroPatas := preload("res://scripts/quatro_patas.gd")
const PortasSentinela := preload("res://scripts/portas_sentinela.gd")
const Vista := preload("res://scripts/vista.gd")
const Modelos := preload("res://scripts/modelos.gd")
const Camadas := preload("res://scripts/vfx_camadas.gd")
const Inimigos := preload("res://scripts/vfx_mundo/inimigos.gd")
const NevoaCorpo := preload("res://scripts/nevoa_corpo.gd")
const PASTA := "res://assets/modelos/tripo/"

## Por tipo de inimigo: arquivo, altura em metros (antes da escala do tipo), altura no arquivo
## e os parâmetros do shader. Medidas em unidades do arquivo (a maior medida do modelo é 1).
const TIPOS := {
	# Os da noite, de tools/separar_noite.py (corpo) e tools/blender/noite.py (esqueleto, clipes e a máscara do que é fumaça).
	# "nevoa": corpo de fumaça de verdade (scripts/nevoa_corpo.gd). O Enfumado não tem pernas: corre cravando as garras no chão.
	"enfumado": {"arquivo": "ini_enfumado", "marcha": Vector2(0.667, 2.381), "altura": 1.5, "alt_arq": 0.981, "modo": 0, "olhos": 0, "forca_olhos": 3.0,
		"nevoa": {"brasa": 0.8, "encolhe": 0.046, "tam": 1.08}, "anda_com": ["clavicula", "braco", "mao", "dedos"]},
	"rastejante": {"arquivo": "ini_rastejante", "marcha": Vector2(0.453, 1.036), "altura": 1.0, "alt_arq": 0.691, "modo": 1, "olhos": 0, "forca_olhos": 3.0,
		"nevoa": {"brasa": 0.7, "cor_brasa": Color(0.5, 0.26, 0.95)}},
	"vulto": {"arquivo": "ini_vulto", "altura": 1.75, "alt_arq": 1.0, "modo": 3, "voa": 0.08, "olhos": 0, "forca_olhos": 3.0,
		"nevoa": {"brasa": 0.5, "cor_brasa": Color(0.5, 0.26, 0.95)}},
	"asa": {"arquivo": "ini_asa", "altura": 0.7, "alt_arq": 0.41, "modo": 2, "olhos": 1, "forca_olhos": 4.0},
	"bruto": {"clarear": 0.8, "arquivo": "ini_bruto", "marcha": Vector2(0.447, 1.098), "altura": 1.7, "alt_arq": 1.0, "modo": 0, "olhos": 0, "pesado": true},
	"bruto_elite": {"clarear": 0.8, "arquivo": "ini_bruto_negro", "marcha": Vector2(0.464, 1.123), "altura": 1.45, "alt_arq": 1.0, "modo": 0,
		"olhos": 1, "forca_olhos": 3.5, "pesado": true},
	"pavio": {"arquivo": "ini_pavio", "marcha": Vector2(0.409, 1.238), "altura": 1.75, "alt_arq": 1.0, "modo": 0, "olhos": 1, "forca_olhos": 3.0, "fumaca": true},
	# Ordem do Pavio Apagado (tools/separar_ordem.py e tools/blender/ordem_pavio.py): "lacos" = clipes que se repetem
	"sabotador": {"arquivo": "ord_sabotador", "marcha": Vector2(0.625, 2.0), "altura": 1.8, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "lacos": ["trabalhar", "escalar"]},
	"abafador": {"arquivo": "ord_abafador", "marcha": Vector2(0.346, 0.0), "altura": 2.3, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "pesado": true},
	"portador_cinza": {"arquivo": "ord_portador_cinza", "marcha": Vector2(0.294, 0.783), "altura": 1.85, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0},
	"irma_calada": {"arquivo": "ord_irma_calada", "marcha": Vector2(0.274, 0.977), "altura": 2.75, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "lacos": ["sinais"]},
	# chefe das Fendas, como os quatro de baixo (tools/separar_fendas.py e tools/blender/fendas.py)
	"guardiao": {"arquivo": "ini_guardiao", "marcha": Vector2(0.444, 1.074), "altura": 1.4, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 1.3, "contraluz": 0.14,
		"pesado": true},
	# colosso: caranguejo-ermitão com um castelo em ruínas por concha e um sino solto no alto da torre. Corpo, esqueleto e
	# clipes de tools/blender/chefes (corpo_carapacu.py, rig_carapacu.py) e golpes_carapacu.py.
	"carapacu": {"arquivo": "col_carapacu", "marcha": Vector2(0.213, 0.0), "altura": 1.8, "alt_arq": 0.864, "modo": 4,
		"pata_y": 0.36, "passo": 1.0, "ritmo": 2.4, "olhos": 2, "forca_olhos": 3.0, "cor_brilho": Color(0.42, 0.78, 1.0), "torre_y": 0.345, "inteira": Vector4(0.068, -0.11, 0.054, 0.745), "contraluz": 0.12,
		"brasa": Vector3(0.05, 0.312, -0.215), "brasa_pintada": true, "luz_furia": Vector3(0.0, 0.48, -0.004), "patas": [["pata1_d", "pata2_e", "pata3_d"], ["pata1_e", "pata2_d", "pata3_e"]]},
	# Cuspidor: sapo de pé com o papo aceso, que enche antes de cuspir
	"cuspidor": {"arquivo": "ini_cuspidor", "marcha": Vector2(0.472, 1.374), "altura": 1.7, "alt_arq": 0.955, "modo": 0, "olhos": 1, "forca_olhos": 2.0},
	# os que andam aos pulos de verdade (tools/separar_noite.py e tools/blender/noite.py): a cria da Mãe-Lodo e o filhote do
	# Sapo-Badalo, com o sininho no papo
	"lodinho": {"arquivo": "ini_lodinho", "marcha": Vector2(0.649, 2.286), "altura": 0.85, "alt_arq": 0.661, "modo": 5, "olhos": 1, "forca_olhos": 2.5},
	"sapinho": {"arquivo": "ini_sapinho", "marcha": Vector2(0.774, 2.773), "altura": 1.1, "alt_arq": 0.569, "modo": 5, "olhos": 1, "forca_olhos": 2.0},
	# Sentinela do Sino Velho (chefe da Arena da Terra do Sino): um templo que anda, com um sino de bronze no lugar da cabeça, portas no
	# peito e um sino velho atrás delas. Corpo e clipes de tools/blender/chefes (corpo_sentinela.py, rig_sentinela.py) e
	# golpes_sentinela.py; a brasa se vê pela brecha das costas. "portas": scripts/portas_sentinela.gd
	"sentinela": {"arquivo": "col_sentinela", "marcha": Vector2(0.183, 0.0), "altura": 1.8, "alt_arq": 0.981, "modo": 0,
		"ritmo": 3.0, "olhos": 3, "forca_olhos": 2.6, "contraluz": 0.1, "pesado": true, "portas": true,
		"brasa": Vector3(0.0, 0.6765, -0.1), "brasa_pintada": true, "brasa_osso": "peito", "luz_furia": Vector3(0.0, 0.6, 0.05), "luz_osso": "peito", "cor_furia": Color(1.0, 0.46, 0.14), "furia_forca": 0.7,
		"pes": [Vector3(0.165, 0.0, 0.085), Vector3(0.145, 0.0, -0.08)]},
	# Armadura Oca: a guarda de pedra vazia da Ruína do Sino Velho (o corpo antigo da Sentinela, bem menor)
	"armadura_oca": {"clarear": 0.2, "tinta": Color(0.74, 0.64, 0.5, 0.45), "arquivo": "che_sentinela", "marcha": Vector2(0.358, 0.966), "altura": 1.8, "alt_arq": 0.981, "modo": 0,
		"braco_x0": 0.18, "braco_x1": 0.21, "braco_y": 0.24, "ombro": Vector2(0.22, 0.7),
		"balanco_braco": 0.25, "quadril": 0.36, "passo": 0.3, "ritmo": 3.8, "olhos": 1, "forca_olhos": 3.0, "pesado": true},
	# Eco-de-Pedra: gigante de lajes do cânion, com um arco de pedra nas costas e a brasa na fenda delas. Corpo e clipes de
	# tools/blender/chefes (corpo_eco.py, rig_eco.py) e golpes_eco.py. "pes": a bola do pé e o calcanhar do lado "d", em descanso
	"eco": {"arquivo": "col_eco", "marcha": Vector2(0.173, 0.0), "altura": 1.8, "alt_arq": 0.981, "modo": 0,
		"ritmo": 3.0, "olhos": 3, "forca_olhos": 2.6, "contraluz": 0.14, "pesado": true,
		"brasa": Vector3(0.0, 0.68, -0.2), "brasa_pintada": true, "brasa_osso": "peito", "luz_furia": Vector3(0.0, 0.6, 0.05), "luz_osso": "peito", "cor_furia": Color(1.0, 0.42, 0.14), "furia_forca": 0.7,
		"pes": [Vector3(0.172, 0.0, 0.085), Vector3(0.145, 0.0, -0.09)]},
	# Arauto de Ferrugem: a armadura vazia com um sino no lugar do peito e o leque de trombetas acesas. Corpo e clipes de
	# tools/blender/chefes (corpo_arauto.py, rig_arauto.py) e golpes_arauto.py; a brasa se vê pela grade da fornalha das costas
	"arauto": {"arquivo": "col_arauto", "marcha": Vector2(0.173, 0.0), "altura": 1.8, "alt_arq": 0.982, "modo": 0,
		"ritmo": 3.0, "olhos": 1, "forca_olhos": 2.4, "contraluz": 0.14, "pesado": true, "corrente": true,
		"brasa": Vector3(0.0, 0.6, -0.175), "brasa_pintada": true, "brasa_osso": "peito", "luz_furia": Vector3(0.0, 0.62, 0.12), "luz_osso": "peito", "cor_furia": Color(1.0, 0.46, 0.14), "furia_forca": 0.7,
		"pes": [Vector3(0.205, 0.0, 0.075), Vector3(0.14, 0.0, -0.085)]},
	# Mãe-Lodo: a fera do charco, de quatro patas, com a coroa de raízes e as crias nas bolsas de seiva do lombo. Corpo e clipes de
	# tools/blender/chefes (corpo_mae_lodo.py, rig_mae_lodo.py) e golpes_mae_lodo.py. "quatro": a bola e o calcanhar da pata da
	# frente e da de trás, lado "d", em descanso; "anda_com": ossos que ficam com a passada nos golpes curtos (golpe_por_cima.gd);
	# "curva": quanto cada osso leva quando ela se curva para o alvo; "pe_do_golpe": golpes que acabam com a pata deles na frente
	"mae_lodo": {"arquivo": "col_mae_lodo", "marcha": Vector2(0.095, 0.0), "altura": 1.9, "alt_arq": 0.775, "modo": 0,
		"ritmo": 2.8, "olhos": 1, "forca_olhos": 0.9, "contraluz": 0.14, "pesado": true,
		"brasa": Vector3(0.0, 0.352, -0.062), "brasa_pintada": true, "brasa_osso": "bolsa_1", "luz_furia": Vector3(0.0, 0.33, 0.0), "luz_osso": "coluna", "cor_furia": Color(1.0, 0.62, 0.16), "furia_forca": 0.7,
		"quatro": [[Vector3(0.155, 0.0, 0.2), Vector3(0.145, 0.0, 0.122)], [Vector3(0.14, 0.0, -0.09), Vector3(0.128, 0.0, -0.19)]],
		"anda_com": ["clavicula", "braco", "mao", "coluna", "peito", "rabo", "bolsa"], "curva": {"coluna": 0.45, "peito": 0.35, "pescoco": 0.2}, "pe_do_golpe": ["pisar", "tapa"]},
	# Tecelão: aranha de osso com quatro garras à frente e a coroa de carretéis em brasa. Corpo e clipes de tools/blender/chefes
	# (corpo_tecelao.py, rig_tecelao.py) e golpes_tecelao.py; a brasa se vê pelo rasgo do casulo, atrás
	"tecelao": {"arquivo": "col_tecelao", "marcha": Vector2(0.176, 0.0), "altura": 1.7, "alt_arq": 0.869, "modo": 6,
		"pata_y": 0.36, "casco": Vector2(0.24, 0.3), "passo": 0.7, "ritmo": 3.0, "olhos": 1, "forca_olhos": 2.6, "contraluz": 0.16,
		"brasa": Vector3(0.012, 0.47, -0.317), "brasa_pintada": true, "brasa_osso": "abdome", "luz_furia": Vector3(0.01, 0.74, -0.08), "luz_osso": "tear",
		"patas": [["pata1_d", "pata2_e", "pata3_d"], ["pata1_e", "pata2_d", "pata3_e"]]},
	# O Silêncio: dragão de sombra em pé no ar, com as asas dobradas como um manto, um sino rachado no peito e a brasa num rasgo
	# das costas, entre as asas. Corpo e clipes de tools/blender/chefes (corpo_silencio.py, rig_silencio.py) e golpes_silencio.py; a
	# altura do voo está nos clipes. "desfia": de que ossos a sombra se solta (a ponta das asas, a tantos da junta)
	"silencio": {"arquivo": "col_silencio", "altura": 1.9, "alt_arq": 0.698, "modo": 3, "voa": 0.0,
		"ritmo": 3.0, "olhos": 4, "forca_olhos": 3.0, "cor_brilho": Color(0.66, 0.42, 1.0), "contraluz": 0.14,
		"brasa": Vector3(0.0, 0.429, -0.013), "brasa_pintada": true, "brasa_osso": "peito", "luz_furia": Vector3(0.0, 0.42, 0.1), "luz_osso": "peito", "cor_furia": Color(0.62, 0.42, 1.0), "furia_forca": 0.7,
		"desfia": {"dedo2_d_b": 0.14, "dedo2_e_b": 0.14}, "anda_com": ["cauda"], "inclina": 0.24},  # "inclina": ver _na_curva
	# Bichos do dia e companheiros de tools/separar_padrao.py (corpo) e tools/blender/padrao.py (esqueleto e clipes)
	"carneiro": {"arquivo": "fau_carneiro", "marcha": Vector2(0.43, 1.353), "altura": 1.0, "alt_arq": 0.774, "modo": 7, "olhos": 0, "forca_olhos": 0.0},
	"potro": {"arquivo": "fau_potro", "marcha": Vector2(0.581, 1.985), "altura": 1.5, "alt_arq": 0.664, "modo": 7, "olhos": 0, "forca_olhos": 0.0},
	"javali": {"arquivo": "fau_javali", "marcha": Vector2(0.484, 1.556), "altura": 0.95, "alt_arq": 0.611, "modo": 7, "olhos": 0, "forca_olhos": 0.0},
	"lhama": {"arquivo": "fau_lhama", "marcha": Vector2(0.484, 1.661), "altura": 1.5, "alt_arq": 0.913, "modo": 7, "olhos": 0, "forca_olhos": 0.0},
	"lobo": {"arquivo": "fau_lobo", "marcha": Vector2(0.645, 2.163), "altura": 0.95, "alt_arq": 0.54, "modo": 7, "olhos": 1, "forca_olhos": 1.0},
	"urso_cinza": {"arquivo": "fau_urso_cinza", "marcha": Vector2(0.433, 1.417), "altura": 1.25, "alt_arq": 0.635, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "pesado": true},
	# Brasalisco (companheiro): lagartixa de quatro patas com o rabo em chama
	"brasalisco": {"arquivo": "bic_brasalisco", "marcha": Vector2(0.444, 1.104), "altura": 1.45, "alt_arq": 0.529, "modo": 7, "olhos": 1, "forca_olhos": 1.2},
	# Cogumelo andante (companheiro, bicho.gd) e os mascotes dos colossos (mascote_corpo.gd): esqueleto de
	# tools/blender/mascotes/, brilho de tools/blender/acender_mascote.py
	"cogumelo": {"arquivo": "bic_cogumelo", "altura": 1.2, "alt_arq": 1.0, "modo": 5, "marcha": Vector2(0.234, 2.353), "olhos": 0, "forca_olhos": 1.7},
	"masc_carapacu": {"arquivo": "masc_carapacinho", "altura": 0.85, "alt_arq": 0.655, "modo": 5, "marcha": Vector2(0.234, 1.389), "olhos": 0, "forca_olhos": 0.9},
	"masc_tecelao": {"arquivo": "masc_tecelaozinho", "altura": 0.85, "alt_arq": 0.62, "modo": 5, "marcha": Vector2(0.242, 1.241), "olhos": 0, "forca_olhos": 1.0},
	"masc_mae_lodo": {"arquivo": "masc_lodinha", "altura": 0.72, "alt_arq": 0.39, "modo": 5, "marcha": Vector2(0.306, 2.083), "olhos": 1, "forca_olhos": 1.5},
	"masc_eco": {"arquivo": "masc_ecozinho", "altura": 1.15, "alt_arq": 0.9, "modo": 5, "marcha": Vector2(0.306, 2.206), "olhos": 1, "forca_olhos": 3.0},
	"masc_arauto": {"arquivo": "masc_badalinho", "altura": 1.2, "alt_arq": 1.0, "modo": 5, "marcha": Vector2(0.321, 2.7), "olhos": 1, "forca_olhos": 2.2},
	"masc_silencio": {"arquivo": "masc_silencinho", "altura": 0.8, "alt_arq": 0.5, "modo": 5, "voa": 0.0, "olhos": 0, "forca_olhos": 2.0},
	# o Silencinho grande, montaria (bicho.gd): o mesmo dragão. "bate_asas": as asas são do voo, ninguém as abre à parte;
	# "ritmo_max": asa grande bate devagar
	"silencinho": {"arquivo": "masc_silencinho", "altura": 2.6, "alt_arq": 0.5, "modo": 3, "voa": 0.12, "olhos": 0, "forca_olhos": 2.6, "contraluz": 0.08,
		"bate_asas": true, "ritmo_max": 1.15},
	# Ruína Andante (andarilha rara, ruina_andante.gd) e a miniatura dela: o mesmo arquivo nas duas
	"ruina_andante": {"arquivo": "and_ruina", "chamine": Vector3(0.2, 0.945, -0.028), "marcha": Vector2(0.302, 0.0), "altura": 7.0, "alt_arq": 0.938, "modo": 0,
		"braco_x0": 0.235, "braco_x1": 0.27, "braco_y": 0.18, "ombro": Vector2(0.19, 0.57),
		"balanco_braco": 0.2, "quadril": 0.3, "passo": 0.35, "ritmo": 2.2, "olhos": 1, "forca_olhos": 2.5, "pesado": true},
	"masc_ruina": {"arquivo": "and_ruina", "chamine": Vector3(0.2, 0.945, -0.028), "marcha": Vector2(0.302, 1.667), "altura": 1.2, "alt_arq": 0.938, "modo": 0,
		"braco_x0": 0.235, "braco_x1": 0.27, "braco_y": 0.18, "ombro": Vector2(0.19, 0.57),
		"balanco_braco": 0.3, "quadril": 0.3, "passo": 0.45, "ritmo": 6.0, "olhos": 1, "forca_olhos": 2.0},
	# chefes da Fenda por terra (o Guardião segue na Terra do Sino)
	"besouro_raiz": {"arquivo": "fen_besouro_raiz", "marcha": Vector2(0.46, 0.877), "altura": 1.5, "alt_arq": 0.791, "modo": 1, "olhos": 0, "forca_olhos": 0.9, "contraluz": 0.14},
	"escoria": {"arquivo": "fen_escoria", "marcha": Vector2(0.455, 0.95), "altura": 1.5, "alt_arq": 0.863, "modo": 0, "olhos": 3, "forca_olhos": 1.0, "contraluz": 0.14, "pesado": true,
		"brasa": Vector3(0.0, 0.67, -0.17), "brasa_pintada": true, "brasa_osso": "peito", "brasa_luz": 0.12, "chamine": Vector3(-0.036, 0.87, -0.04)},
	"escorpiao_sal": {"arquivo": "fen_escorpiao_sal", "marcha": Vector2(0.35, 1.537), "altura": 1.3, "alt_arq": 1.0, "modo": 1,
		"pata_y": 0.25, "casco": Vector2(0.2, 0.22), "passo": 0.9, "ritmo": 5.0, "olhos": 0, "forca_olhos": 0.6},
	"sapo_badalo": {"arquivo": "fen_sapo_badalo", "altura": 1.5, "alt_arq": 0.999, "modo": 5,
		"braco_x0": 2.0, "braco_x1": 2.1, "ritmo": 3.0, "olhos": 1, "forca_olhos": 2.0},
	# Capitão do acampamento (elite)
	"capitao": {"arquivo": "acp_chefinho", "marcha": Vector2(0.506, 1.216), "altura": 1.9, "alt_arq": 0.988, "modo": 0,
		"braco_x0": 0.2, "braco_x1": 0.26, "braco_y": 0.3, "ombro": Vector2(0.24, 0.7),
		"balanco_braco": 0.3, "quadril": 0.33, "passo": 0.4, "ritmo": 4.2, "olhos": 3, "forca_olhos": 2.5, "pesado": true},
	# kits do usuário (dezembro): feras de gelo, brasa e musgo, bichos da água e da névoa, montarias e
	# companheiros. Esqueleto e animações de tools/blender/kit_criaturas.py; "marcha" = metros (no tamanho
	# do arquivo) por segundo do "andar" e do "correr": o jogo escolhe entre os dois pela velocidade de
	# verdade e acerta o ritmo, para as patas não patinarem. 0 = não tem "correr".
	"lobo_gelo": {"arquivo": "kit_lobo_gelo", "altura": 1.15, "alt_arq": 0.561, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.699, 2.277)},
	"javali_gelo": {"arquivo": "kit_javali_gelo", "altura": 1.3, "alt_arq": 0.647, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.538, 1.667)},
	"cervo_gelo": {"arquivo": "kit_cervo_gelo", "altura": 2.1, "alt_arq": 1.0, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.572, 2.083)},
	"besouro_gelo": {"arquivo": "kit_besouro_gelo", "altura": 1.1, "alt_arq": 0.55, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.414, 1.062)},
	"ente_gelo": {"arquivo": "kit_ente_gelo", "altura": 1.8, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.568, 0.0), "pesado": true},
	"lobo_brasa": {"arquivo": "kit_lobo_brasa", "altura": 1.15, "alt_arq": 0.577, "modo": 7, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.699, 2.277)},
	"javali_brasa": {"arquivo": "kit_javali_brasa", "altura": 1.3, "alt_arq": 0.602, "modo": 7, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.538, 1.667)},
	"cervo_brasa": {"arquivo": "kit_cervo_brasa", "altura": 2.1, "alt_arq": 1.0, "modo": 7, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.572, 2.083)},
	"besouro_brasa": {"arquivo": "kit_besouro_brasa", "altura": 1.1, "alt_arq": 0.564, "modo": 1, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.414, 1.062)},
	"ente_brasa": {"arquivo": "kit_ente_brasa", "altura": 1.8, "alt_arq": 1.0, "modo": 0, "olhos": 1, "forca_olhos": 2.2, "fumaca": Vector3(0.02, 0.88, -0.08), "marcha": Vector2(0.568, 0.0), "pesado": true},
	"lobo_musgo": {"arquivo": "kit_lobo_musgo", "altura": 1.15, "alt_arq": 0.562, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.699, 2.277)},
	"javali_musgo": {"arquivo": "kit_javali_musgo", "altura": 1.3, "alt_arq": 0.67, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.538, 1.667)},
	"cervo_musgo": {"arquivo": "kit_cervo_musgo", "altura": 2.1, "alt_arq": 1.0, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.572, 2.083)},
	"besouro_musgo": {"arquivo": "kit_besouro_musgo", "altura": 1.1, "alt_arq": 0.587, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.414, 1.062)},
	"ente_musgo": {"arquivo": "kit_ente_musgo", "altura": 1.8, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.568, 0.0), "pesado": true},
	"fungo_gelo": {"arquivo": "kit_fungo_gelo", "altura": 1.9, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.55, 1.25)},
	"fungo_musgo": {"arquivo": "kit_fungo_musgo", "altura": 1.9, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.55, 1.25)},
	"vulcao": {"arquivo": "kit_vulcao", "altura": 1.9, "alt_arq": 1.0, "modo": 0, "olhos": 1, "forca_olhos": 2.2, "fumaca": Vector3(0.0, 0.86, -0.03), "marcha": Vector2(0.346, 0.0), "pesado": true},
	"peixe_homem": {"arquivo": "kit_peixe_homem", "altura": 1.9, "alt_arq": 1.0, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.65, 1.895)},
	"caranguejo": {"arquivo": "kit_caranguejo", "altura": 1.15, "alt_arq": 0.644, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.506, 1.307)},
	"lagosta": {"arquivo": "kit_lagosta", "altura": 0.66, "alt_arq": 0.33, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.387, 0.966)},
	"casco_coral": {"arquivo": "kit_casco_coral", "altura": 1.5, "alt_arq": 0.676, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.414, 1.062)},
	# caçadores de cada bioma (kits do Tripo de dezembro; esqueletos de tools/blender/kit_inimigos.py)
	"aranha_musgo": {"arquivo": "kit_aranha_musgo", "altura": 0.88, "alt_arq": 0.398, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.414, 1.108)},
	"planta_boca": {"arquivo": "kit_planta_boca", "altura": 2.0, "alt_arq": 0.976, "modo": 0, "olhos": 0, "forca_olhos": 0.0},
	"espantalho": {"arquivo": "kit_espantalho", "altura": 1.85, "alt_arq": 0.95, "modo": 0, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.6, 1.6)},
	"vespa": {"arquivo": "kit_vespa", "altura": 0.9, "alt_arq": 0.663, "modo": 2, "olhos": 0, "forca_olhos": 0.0},
	"lagarto_gola": {"arquivo": "kit_lagarto_gola", "altura": 1.25, "alt_arq": 0.527, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.5, 1.795)},
	"abutre": {"arquivo": "kit_abutre", "altura": 1.95, "alt_arq": 0.815, "modo": 2, "olhos": 0, "forca_olhos": 0.0},
	"tatu_rocha": {"arquivo": "kit_tatu_rocha", "altura": 1.05, "alt_arq": 0.426, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.43, 1.319)},
	"golem_minerio": {"arquivo": "kit_golem_minerio", "altura": 1.8, "alt_arq": 0.863, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.346, 0.0), "pesado": true},
	"salamandra": {"arquivo": "kit_salamandra", "altura": 0.85, "alt_arq": 0.322, "modo": 7, "olhos": 1, "forca_olhos": 2.2, "marcha": Vector2(0.4, 1.048)},
	"morcego_cinza": {"arquivo": "kit_morcego_cinza", "altura": 0.85, "alt_arq": 0.477, "modo": 2, "olhos": 0, "forca_olhos": 0.0},
	"serpente_sal": {"arquivo": "kit_serpente_sal", "altura": 1.35, "alt_arq": 0.684, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.6, 1.3)},
	"marujo_sal": {"arquivo": "kit_marujo_sal", "altura": 1.95, "alt_arq": 0.955, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.545, 1.261)},
	"ieti": {"arquivo": "kit_ieti", "altura": 1.8, "alt_arq": 0.891, "modo": 0, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.458, 1.123), "pesado": true},
	"tigre_gelo": {"arquivo": "kit_tigre_gelo", "altura": 1.05, "alt_arq": 0.399, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.581, 2.163)},
	"jacare_lodo": {"arquivo": "kit_jacare_lodo", "altura": 0.88, "alt_arq": 0.273, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.218, 0.462)},
	"mosquito": {"arquivo": "kit_mosquito", "altura": 0.85, "alt_arq": 0.767, "modo": 2, "olhos": 0, "forca_olhos": 0.0},
	# redemoinho de bruma com careta de madeira e rede de pesca (tools/separar_noite.py e tools/blender/noite.py)
	"brumeiro": {"arquivo": "ini_brumeiro", "altura": 1.55, "alt_arq": 0.85, "modo": 3, "olhos": 0, "forca_olhos": 3.0, "voa": 0.12,
		"nevoa": {"cor": Color(0.36, 0.44, 0.44), "cor_clara": Color(0.68, 0.84, 0.83), "cor_brasa": Color(0.35, 0.8, 0.78), "brasa": 0.2, "tam": 1.12}},
	# Fendas Profundas (DLC 1): só aparecem lá. Corpo de tools/separar_fundo.py, esqueleto e clipes de tools/blender/fundo.py.
	# O Porteiro tem o clipe "fechar": junta as folhas do portão na frente e fica assim.
	"sineiro_afundado": {"arquivo": "fun_sineiro", "marcha": Vector2(0.403, 1.261), "altura": 1.75, "alt_arq": 0.998, "modo": 0, "olhos": 1, "forca_olhos": 2.0},
	"arrasta_corrente": {"arquivo": "fun_arrasta", "marcha": Vector2(0.333, 0.927), "altura": 1.75, "alt_arq": 0.639, "modo": 1, "olhos": 1, "forca_olhos": 2.4},
	"isca_palida": {"arquivo": "fun_isca", "marcha": Vector2(0.458, 1.429), "altura": 2.0, "alt_arq": 0.998, "modo": 0, "olhos": 1, "forca_olhos": 3.2},
	"porteiro_bronze": {"arquivo": "fun_porteiro", "marcha": Vector2(0.312, 0.764), "altura": 2.1, "alt_arq": 0.98, "modo": 0, "olhos": 1, "forca_olhos": 2.8, "pesado": true},
	"cicatriz": {"arquivo": "fun_cicatriz", "marcha": Vector2(0.722, 2.969), "altura": 1.2, "alt_arq": 0.515, "modo": 7, "olhos": 1, "forca_olhos": 2.0},
	"coro_fundo": {"arquivo": "fun_coro", "altura": 2.3, "alt_arq": 1.006, "modo": 3, "voa": 0.05, "olhos": 1, "forca_olhos": 2.4},
	"vaza_bronze": {"arquivo": "fun_vaza", "marcha": Vector2(0.312, 0.709), "altura": 2.3, "alt_arq": 0.999, "modo": 0, "olhos": 1, "forca_olhos": 2.6, "pesado": true},
	"sineta": {"arquivo": "fun_sineta", "marcha": Vector2(0.606, 2.361), "altura": 1.45, "alt_arq": 0.984, "modo": 0, "olhos": 0, "forca_olhos": 0.0},
	# a Enguia tem "surgir" e "mergulhar": sobe pela beira da plataforma e some por ela
	"enguia": {"arquivo": "fun_enguia", "altura": 2.5, "alt_arq": 1.001, "modo": 0, "olhos": 0, "forca_olhos": 0.0},
	"revoada": {"arquivo": "fun_revoada", "altura": 1.15, "alt_arq": 0.722, "modo": 2, "olhos": 1, "forca_olhos": 2.4},
	# o Carcereiro lança a algema no clipe "prender"
	"carcereiro": {"arquivo": "fun_carcereiro", "marcha": Vector2(0.38, 1.03), "altura": 2.15, "alt_arq": 0.999, "modo": 0, "olhos": 1, "forca_olhos": 2.4},
	"vidreiro": {"arquivo": "fun_vidreiro", "marcha": Vector2(0.293, 0.833), "altura": 2.35, "alt_arq": 1.0, "modo": 0, "olhos": 1, "forca_olhos": 1.6},
	"cicatriz_filhote": {"arquivo": "fun_cicatriz", "marcha": Vector2(0.722, 2.969), "altura": 1.2, "alt_arq": 0.515, "modo": 7, "olhos": 1, "forca_olhos": 2.0},
	# os chefes dos andares 1 a 4 são os grandes de cada bando (o tamanho está em "escala", no enemy.gd)
	"sineiro_mor": {"arquivo": "fun_sineiro", "marcha": Vector2(0.403, 1.261), "altura": 1.75, "alt_arq": 0.998, "modo": 0, "olhos": 1, "forca_olhos": 2.6, "pesado": true},
	"isca_mae": {"arquivo": "fun_isca", "marcha": Vector2(0.458, 1.429), "altura": 2.0, "alt_arq": 0.998, "modo": 0, "olhos": 1, "forca_olhos": 3.6, "pesado": true},
	"porteiro_rei": {"arquivo": "fun_porteiro", "marcha": Vector2(0.312, 0.764), "altura": 2.1, "alt_arq": 0.98, "modo": 0, "olhos": 1, "forca_olhos": 3.2, "pesado": true},
	"cicatriz_velha": {"arquivo": "fun_cicatriz", "marcha": Vector2(0.722, 2.969), "altura": 1.2, "alt_arq": 0.515, "modo": 7, "olhos": 1, "forca_olhos": 2.6, "pesado": true},
	"tartaruga": {"arquivo": "kit_tartaruga", "altura": 1.55, "alt_arq": 0.539, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.332, 0.943)},
	"corcel": {"arquivo": "kit_corcel", "altura": 2.0, "alt_arq": 0.651, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.616, 2.556)},
	"draco": {"arquivo": "kit_draco", "altura": 2.0, "alt_arq": 0.525, "modo": 7, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.45, 1.639)},
	"eremita": {"arquivo": "kit_eremita", "altura": 0.65, "alt_arq": 0.633, "modo": 1, "olhos": 0, "forca_olhos": 0.0, "marcha": Vector2(0.469, 1.125)},
	"fiapo": {"arquivo": "kit_fiapo", "altura": 0.85, "alt_arq": 0.565, "modo": 5, "olhos": 0, "forca_olhos": 1.2, "voa": 0.0},  # quem voa é bicho.gd (_planar)
}

## Comuns dos biomas feitos de um modelo que já existe: [tipo de onde vem o modelo, o que muda].
## "tinta": cor (a) puxada sobre a textura pela luz dela, mantendo a pintura; "cor_brilho": tom
## dos olhos/brasa acesos; "clarear" como em TIPOS. As crias dos chefes da Fenda usam o modelo do
## chefe menor e com a pele um pouco mudada, para não parecer o chefe de longe.
const VARIANTES := {
	"besourinho": ["besouro_raiz", {"tris": 9500, "tinta": Color(0.72, 0.76, 0.45, 0.45), "clarear": 0.45}],
	"escorinha": ["escoria", {"tris": 9600, "tinta": Color(0.6, 0.42, 0.32, 0.35), "cor_brilho": Color(1.0, 0.55, 0.25), "forca_olhos": 2.2, "brasa": null, "chamine": null}],
	"ferrao_sal": ["escorpiao_sal", {"tinta": Color(0.95, 0.85, 0.72, 0.35), "cor_brilho": Color(1.0, 0.75, 0.5), "ritmo": 6.5}],
	"rastejante_geada": ["rastejante", {"tinta": Color(0.72, 0.9, 1.0, 0.8), "clarear": 0.7, "cor_brilho": Color(0.45, 0.8, 1.0)}],
	"cuspidor_geada": ["cuspidor", {"tinta": Color(0.62, 0.8, 1.0, 0.55), "clarear": 0.45, "cor_brilho": Color(0.45, 0.8, 1.0)}],
	"bruto_pedra": ["bruto", {"tinta": Color(0.58, 0.66, 0.4, 0.75), "cor_brilho": Color(0.75, 1.0, 0.55)}],
}

## Legibilidade: borda fria em todos os inimigos e um mínimo de claridade nas texturas escuras.
const CONTRALUZ := 0.28
const CONTRALUZ_KIT := 0.08
const CONTRALUZ_NOITE := 0.6
const DO_JOGADOR := ["brasalisco", "corcel", "tartaruga", "draco", "silencinho", "cogumelo", "eremita", "fiapo"]
const CLAREAR_MIN := 0.35
const CLAREAR_AMIGO := 0.25

## Limite de triângulos dos bichos que vêm aos montes: na câmera do jogo ficam iguais à malha cheia (fotos lado a lado em
## tests/malhas_leves.tscn) e pesam metade ou menos na tela e na sombra. Fora da lista, malha cheia: colossos, chefes, o
## Capitão e a Ruína Andante. Se a versão leve de um bicho abre buracos, a malha dele está descosturada: soldar com
## tools/soldar_costuras_glb.py antes de pôr o limite. As crias das Fendas têm o seu próprio limite ("tris", em VARIANTES).
const TRIS := {
	"ini_enfumado": 7500, "ini_rastejante": 6500, "ini_vulto": 7000, "ini_asa": 5500, "ini_bruto": 7500, "ini_bruto_negro": 7500,
	"ini_pavio": 6500, "ini_cuspidor": 6000, "ini_lodinho": 6000, "ini_sapinho": 6500, "ini_brumeiro": 7000,
	"fau_carneiro": 5800, "fen_escorpiao_sal": 9900, "fen_sapo_badalo": 9900,
}

## Companheiros que andam com o jogador, além dos mascotes ("masc_").
const AMIGOS := ["cogumelo", "eremita", "fiapo"]

## Morte: a que altura do chão o osso do tronco descansa com o corpo deitado de verdade (fração da altura do bicho). O clipe
## "morrer" apoia o corpo no ponto mais baixo da malha, que podia ser o galho do chifre, o rabo, a asa ou a antena, e o tronco
## ficava boiando (37 cm no cervo); _deitar() desce o corpo até aqui durante a queda, e o galho entra na terra. Por arquivo, ou
## por tipo em quem tem TOMBO. Quem não está aqui já deita certo. Medida e escrita por tools/medir_mortes.py.
const DEITADO := {
	"ini_rastejante": 0.446, "ini_cuspidor": 0.214, "ini_bruto": 0.168, "ini_bruto_negro": 0.104, "ini_pavio": 0.066, "ord_abafador": 0.167,
	"ord_irma_calada": 0.021, "ini_guardiao": 0.155, "fen_escorpiao_sal": 0.076, "sapo_badalo": 0.313, "acp_chefinho": 0.122, "fau_potro": 0.138,
	"fau_javali": 0.182, "fau_lobo": 0.205, "armadura_oca": 0.156, "kit_lobo_gelo": 0.161, "kit_javali_gelo": 0.223, "kit_ente_gelo": 0.054,
	"kit_cervo_gelo": 0.127, "kit_lobo_brasa": 0.193, "kit_javali_brasa": 0.254, "kit_besouro_brasa": 0.427, "kit_ente_brasa": 0.064, "kit_cervo_brasa": 0.165,
	"kit_lobo_musgo": 0.268, "kit_javali_musgo": 0.251, "kit_cervo_musgo": 0.186, "kit_caranguejo": 0.288, "kit_lagosta": 0.525, "kit_casco_coral": 0.239,
	"kit_peixe_homem": 0.120, "aranha_musgo": 0.356, "planta_boca": 0.033, "kit_espantalho": 0.101, "kit_vespa": 0.240, "kit_lagarto_gola": 0.189,
	"kit_abutre": 0.133, "kit_golem_minerio": 0.151, "kit_salamandra": 0.388, "kit_morcego_cinza": 0.130, "kit_marujo_sal": 0.104, "kit_tigre_gelo": 0.204,
	"kit_jacare_lodo": 0.440, "kit_mosquito": 0.247,
}

## Quem o clipe não derruba: a Armadura Oca terminava ajoelhada (o clipe é o da Sentinela antiga, que se desmancha no fim), o
## Sapo-Badalo não tem clipe e a planta não murchava; na Aranha é só um acerto para o chão não cortar perna. "gira" = tombo
## final em graus, para trás (x) e para o lado (y); "achata" = largura e altura finais; "tempo" = de que segundo a que
## segundo ele cai; "para" = segundo em que o clipe congela (a armadura cai dura). Mudou aqui, rode tools/medir_mortes.py.
const TOMBO := {
	"armadura_oca": {"gira": Vector2(75, 12), "tempo": Vector2(0.3, 1.05), "para": 0.5},
	"sapo_badalo": {"gira": Vector2(112, 16), "tempo": Vector2(0.0, 0.85)},
	"planta_boca": {"gira": Vector2(-25, 0), "achata": Vector2(1.1, 0.45), "tempo": Vector2(0.5, 1.3)},
	"aranha_musgo": {"gira": Vector2(0, 25)},
}

static var _materiais := {}
static var _noite := 0.0
static var _amigo: Shader

var kind := ""
var malha: MeshInstance3D
var altura := 1.5
var preparo := 0.3
var _d: Dictionary
var _corpo: Node3D
var _t := 0.0
var _fase := 0.0
var _andar := 0.0
var _andar_alvo := 0.0
var _golpe := 0.0
## Tranco para trás ao apanhar (fração da altura).
var _tranco := 0.0
var _tw: Tween
## Colosso: luz da brasa nas costas (ponto fraco) e o quanto ela pulsa na fase 2.
var _luz: OmniLight3D
var _nevoa: MeshInstance3D  # os tufos de quem é de fumaça (NevoaCorpo)
var _fumo: CPUParticles3D  # fumaça do Vulto, do Pavio, do Ente de Brasa e do Vulcão
var _susto_ate := 0.0  # `_t` em que o "dano" solta as pernas (SUSTO)
var _furia := 0.0
## Fendas da concha (Carapaçu): 0 = inteira, 1 = aberta, mais que isso no estouro; e o osso do castelo, com que elas andam.
var _rachada := 0.0
var _rachada_quer := 0.0
var _castelo := -1
## A luz que acende dentro do castelo na fúria e sai pelas janelas ("luz_furia" em TIPOS), e a cor dela (a do elemento, se tiver).
var _luz_furia: OmniLight3D
var cor_furia := Color.WHITE
## Ossos do lombo, onde o cavaleiro senta (ver assento).
var _ossos_lombo: Array[int] = []
## Montaria com asas: abre as asas para o cavaleiro caber (criado na primeira vez que alguém monta).
var _asas: AsasAbertas
## Passos: fase somada pela velocidade medida (o pé acompanha o chão em vez de deslizar).
var _ciclo := 0.0
var _passo_k := 1.0
var _vel := 0.0
var _chao_ant := Vector3.INF
## Modelo com esqueleto e animações feitas no Blender (tools/blender): quando o .glb traz um
## AnimationPlayer com "andar", o movimento vem das animações e o shader só pinta (rig = true).
var _ap: AnimationPlayer
## Ação longa tocando (atacar, dano, especiais): quando acaba, volta a andar ou ficar parado.
var _acao_rig := ""
## Golpes da cintura para cima, com as pernas andando (colossos). Criado no primeiro golpe.
var _por_cima: SkeletonModifier3D
## Patas ou pés que pisam no mapa (scripts/patas_vivas.gd em quem tem "patas", scripts/pes_vivos.gd em quem tem "pes",
## scripts/quatro_patas.gd em quem tem "quatro").
var patas: SkeletonModifier3D
## As portas do peito da Sentinela e o sino atrás delas (scripts/portas_sentinela.gd), em quem tem "portas".
var portas: SkeletonModifier3D
## Golpe de corpo inteiro tocando (golpe_inteiro): quanto falta para ele poder sair andando e para destravar.
var _inteiro := false
var _solta_left := 0.0
var _trava_left := 0.0
## Gestos de descanso que este bicho tem (farejar, uivar, fuçar, pastar) e quanto falta para o próximo.
var _gestos: Array[String] = []
var _gesto_t := 5.0
## Velocidade de verdade no chão, medida quadro a quadro (ver _acertar_passada).
var _vel_chao := 0.0
var _pos_ant := Vector3.INF
## Queda do corpo morto (ver morrer e _deitar): segundos desde a morte, quanto ela dura, as linhas de TOMBO e DEITADO dele
## (INF = o clipe já deita certo), o esqueleto e o caminho dele até o corpo.
var _morte_t := 0.0
var _morte_dura := 0.0
var _tombo := {}
var _deitado := INF
var _esq_morto: Skeleton3D
var _ate_corpo := Transform3D.IDENTITY
## Fração do "atacar" em que o golpe acerta (GOLPE em tools/blender/anim_criaturas.py).
const GOLPE_RIG := 0.55
const MISTURA := 0.18
## Bicho pequeno na caça mexe as patas mais depressa que os grandes (que param em 2,2), para não deslizar.
const RITMO_MIUDO := 4.0
## Clipes de descanso (tools/blender/anim_fluida.py): tocam de vez em quando em quem está parado e em paz.
const GESTOS := ["farejar", "uivar", "fucar", "pastar", "gesto", "gesto_b"]
## Clipes que qualquer outra ação corta no meio.
const LEVES := ["farejar", "uivar", "fucar", "pastar", "gesto", "gesto_b", "empinar"]
## Quanto o "dano" segura as pernas de quem está andando: um pouco menos do que o golpe freia o inimigo (Enemy.DANO_TEMPO),
## para elas já estarem na passada quando ele arranca. O resto do clipe, que a pausa de cada acerto estica, arrastava os pés.
const SUSTO := 0.4


static func tem(k: String) -> bool:
	return TIPOS.has(k) or VARIANTES.has(k)


## Parâmetros do tipo `k` (as variantes partem do tipo de origem e trocam só o que pedem).
static func dados(k: String) -> Dictionary:
	if TIPOS.has(k):
		return TIPOS[k]
	var v: Array = VARIANTES[k]
	var d: Dictionary = (TIPOS[v[0]] as Dictionary).duplicate()
	d.merge(v[1], true)
	return d


## Monta o modelo do tipo `k` dentro de `parent`. `escala` é a escala do tipo (KINDS[k]["escala"]).
static func criar(parent: Node3D, k: String, escala: float, tempo_preparo: float) -> Node3D:
	var n: Node3D = new()
	n.kind = k
	n._d = dados(k)
	n.altura = float(n._d["altura"]) * escala
	n.cor_furia = n._d.get("cor_furia", n._d.get("cor_brilho", Color.WHITE))
	n.preparo = tempo_preparo
	n.name = "Tripo_" + k
	parent.add_child(n)
	n._montar()
	return n


func _montar() -> void:
	_fase = randf() * TAU
	_ciclo = randf() * TAU
	_t = randf() * 10.0
	_vez = int(_t)  # de longe, cada um na sua vez: o trabalho não cai todo no mesmo quadro
	_corpo = Node3D.new()
	add_child(_corpo)
	var m: Node3D = load(PASTA + String(_d["arquivo"]) + ".glb").instantiate()
	m.rotation.y = PI  # o arquivo olha para +Z; o jogo usa -Z
	m.scale = Vector3.ONE * (altura / float(_d["alt_arq"]))
	_corpo.add_child(m)
	malha = _achar_malha(m)
	_ap = _achar_ap(m)
	if _ap != null and not _ap.has_animation("andar"):
		_ap = null
	if _ap != null:
		for nome in ["parado", "andar", "correr"] + Array(_d.get("lacos", [])):
			if _ap.has_animation(nome):
				_ap.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
		for nome in GESTOS:
			if _ap.has_animation(nome):
				_gestos.append(nome)
		_gesto_t = randf_range(2.0, 12.0)
		_ap.animation_finished.connect(_fim_acao)
		_ap.play("parado" if _ap.has_animation("parado") else "andar")
		_ap.seek(randf() * _ap.current_animation_length, true)
	if malha != null:
		var teto := int(_d.get("tris", TRIS.get(String(_d["arquivo"]), 0)))
		if teto > 0 and not Vista.em_previa(self):
			malha.mesh = Modelos.leve(malha.mesh, teto)
		# cópia por inimigo: os valores de cada um (passos, golpe, brilho) vão em uniforms do material
		malha.material_override = _material_para(malha, kind, _d, _ap != null).duplicate()
		malha.material_override.set_shader_parameter("est", Vector3(_fase, 0.0, 0.0))
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		# o preparo do golpe (Combate.brilho_preparo) acende pelo parâmetro "preparo" do shader
		malha.set_meta("shader_preparo", true)
		if _d.has("nevoa"):
			_nevoa = NevoaCorpo.vestir(malha, _d["nevoa"])
	if _d.has("desfia"):
		_desfiar(_d["desfia"])
	elif _d.get("fumaca", false):
		_fumaca()
	if _d.get("chamine") != null:
		_chamine(_d["chamine"])
	if _d.get("corrente", false) and malha != null and _ap != null:
		CorrenteArauto.prender(_corpo, malha.get_node_or_null(malha.skeleton) as Skeleton3D)
	if _ap != null and malha != null and not Vista.em_previa(self):
		var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D
		if _d.has("patas"):
			patas = PatasVivas.prender(esq, "corpo", _d["patas"])
		elif _d.has("pes"):
			patas = PesVivos.prender_pes(esq, _d["pes"][0], _d["pes"][1])
		elif _d.has("quatro"):
			patas = QuatroPatas.prender_fera(esq, _d["quatro"])
		if _d.get("portas", false):
			portas = PortasSentinela.prender(esq)
	if _d.get("brasa") != null:
		# a brasa fica nas costas: a luz dela mostra de longe onde bater
		_luz = OmniLight3D.new()
		var b: Vector3 = _d["brasa"]
		var onde := Vector3(-b.x, b.y, -b.z) * (altura / float(_d["alt_arq"]))
		_luz.position = onde
		_luz.light_color = Color(1.0, 0.45, 0.15)
		_luz.omni_range = altura * 0.55
		_luz.light_energy = 1.6 * float(_d.get("brasa_luz", 1.0))
		_luz.shadow_enabled = false
		if _d.get("brasa_pintada", false):
			_luz.position.z += altura * 0.035  # um palmo para fora do rombo, para pegar as pedras da beira
			_luz.omni_attenuation = 1.8  # forte nas pedras do rombo e fraca no chão: laranja ralo na neve azulada vira rosa
			_fagulhas(onde, _d.get("brasa_osso", ""))
		else:
			_brasa_cravada(onde)
		_prender(_luz, _d.get("brasa_osso", ""))


## O ponto fraco dos colossos: um caroço de magma cravado nas costas, com lascas acesas em
## volta, no mesmo material das peças dos golpes (scripts/vfx_malhas.gd).
func _brasa_cravada(onde: Vector3) -> void:
	var caixa: Script = load("res://scripts/vfx_malhas.gd")
	var pal := {"nucleo": Color(1.0, 0.86, 0.55), "energia": Color(1.0, 0.42, 0.1), "borda": Color(0.32, 0.09, 0.03),
		"fumaca": Color(0.2, 0.15, 0.13), "acento": Color(1.0, 0.65, 0.2), "materia": "magma"}
	var no := Node3D.new()
	no.name = "Brasa"
	no.position = onde
	_prender(no)
	var crosta := {"calor": 1.0, "cor_a": Color(0.27, 0.13, 0.08), "cor_b": Color(0.66, 0.33, 0.14)}
	var miolo: MeshInstance3D = caixa.solta(no, "pedregulho", altura * 0.1, pal, crosta)
	miolo.rotation = Vector3(0.4, 0.9, 0.2)
	for i in 6:
		var a := TAU * i / 6.0 + 0.35 * (i % 2)
		var lasca: MeshInstance3D = caixa.solta(no, "espinho_%d" % (i % 4), altura * (0.078 if i % 2 == 0 else 0.056), pal, crosta)
		var fora := Vector3(cos(a), sin(a), 0.75 if i % 2 == 0 else 1.1).normalized()  # as costas olham para +Z
		lasca.transform = Transform3D(Basis(Quaternion(Vector3.UP, fora)).scaled_local(Vector3(0.55, 1.0, 0.55) * lasca.scale), Vector3(cos(a), sin(a), 0.0) * altura * 0.022)
		lasca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Quando a brasa já vem no corpo (um rombo na muralha, com o fogo pintado: pintura_brasa no shader), aqui só sobem as
## fagulhas dela. Nenhuma na Qualidade baixa.
func _fagulhas(onde: Vector3, osso := "") -> void:
	var camadas: Script = load("res://scripts/vfx_camadas.gd")
	if camadas.baixa():
		return
	var no := Node3D.new()
	no.name = "Brasa"
	no.position = onde
	var p: CPUParticles3D = camadas.emissor(no, "brasa", true, altura * 0.012, 12, 2.0)
	p.one_shot = false
	p.explosiveness = 0.0
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.035, 0.07, 0.01) * altura
	p.direction = Vector3(0.0, 0.8, 0.6)
	p.spread = 24.0
	p.initial_velocity_min = altura * 0.04
	p.initial_velocity_max = altura * 0.13
	p.gravity = Vector3(0.0, altura * 0.08, 0.0)
	p.color_ramp = camadas.rampa(0.9, true)
	p.color_initial_ramp = camadas.sorteio([Color(1.0, 0.45, 0.1), Color(1.0, 0.75, 0.35)], [0.7, 0.3])
	p.ready.connect(p.set_emitting.bind(true), CONNECT_ONE_SHOT)  # o corpo ainda não está na cena
	_prender(no, osso)


## Põe `no` (posição no espaço do corpo) preso ao peito, para a brasa ir junto quando o colosso se curva
## ou cai, ou a outro osso. Sem esqueleto, fica no corpo.
func _prender(no: Node3D, em: String = "") -> void:
	var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D if malha != null and _ap != null else null
	var osso := -1
	if esq != null:
		for nome in [em, "peito", "corpo"]:
			if osso < 0:
				osso = esq.find_bone(nome)
	if osso < 0:
		_corpo.add_child(no)
		return
	var ate := esq.get_bone_global_rest(osso)
	var n: Node3D = esq
	while n != _corpo:
		ate = n.transform * ate
		n = n.get_parent_node_3d()
	var preso := BoneAttachment3D.new()
	preso.bone_name = esq.get_bone_name(osso)
	esq.add_child(preso)
	no.transform = ate.affine_inverse() * no.transform
	preso.add_child(no)


static func _achar_ap(n: Node) -> AnimationPlayer:
	if n is AnimationPlayer:
		return n
	for c in n.get_children():
		var r := _achar_ap(c)
		if r != null:
			return r
	return null


static func _achar_malha(n: Node) -> MeshInstance3D:
	if n is MeshInstance3D:
		return n
	for c in n.get_children():
		var r := _achar_malha(c)
		if r != null:
			return r
	return null


## O shader dos mascotes e companheiros: o mesmo, e ainda marca na tela (stencil 1) onde eles aparecem. A silhueta do
## jogador (silhueta.gdshader) não pinta ali: sem isso ela saía em cima do mascote que passa na frente dele.
static func shader_amigo() -> Shader:
	if _amigo == null:
		_amigo = Shader.new()
		_amigo.code = SHADER.code.replace("shader_type spatial;", "shader_type spatial;\nstencil_mode write, compare_always, 1;")
	return _amigo


## Um material por tipo (o que muda de um para outro do mesmo tipo vai nos parâmetros de instância).
static func _material_para(mi: MeshInstance3D, k: String, d: Dictionary, rig: bool = false) -> ShaderMaterial:
	if _materiais.has(k):
		return _materiais[k]
	var amigo := k.begins_with("masc_") or k in AMIGOS
	var mat := ShaderMaterial.new()
	mat.shader = shader_amigo() if amigo else SHADER
	mat.set_shader_parameter("rig", rig)
	var base := mi.get_active_material(0) as StandardMaterial3D
	if base != null:
		mat.set_shader_parameter("textura", base.albedo_texture)
		mat.set_shader_parameter("relevo", base.normal_texture)
	for p in ["modo", "braco_x0", "braco_x1", "braco_y", "ombro", "eixo_braco", "balanco_braco",
			"quadril", "passo", "pata_y", "casco", "cauda_y", "ritmo", "olhos", "forca_olhos",
			"garra_z", "garra_y", "garra_x", "torre_y", "inteira", "clarear", "tinta", "cor_brilho"]:
		if d.has(p):
			mat.set_shader_parameter(p, d[p])
	# kits e bichos do dia têm muito relevo (pelo, lã, casca): a borda cheia cobriria a pintura
	var luz := CONTRALUZ_KIT if String(d.get("arquivo", "")).left(4) in ["kit_", "fau_"] else CONTRALUZ
	# mascote não precisa saltar do chão como um inimigo: fica com a cor pintada, escura onde é escura
	mat.set_meta("contraluz", float(d.get("contraluz", CONTRALUZ_KIT if amigo else luz)))
	_borda_fria(k, mat)
	mat.set_shader_parameter("clarear", float(d.get("clarear", CLAREAR_AMIGO)) if amigo else maxf(float(d.get("clarear", 0.0)), CLAREAR_MIN))
	_materiais[k] = mat
	return mat


## De noite, montarias e companheiros ganham a borda fria do jogador (player.gd BORDA_NOITE): no chão escuro só a sela aparecia.
static func luar(noite: float) -> void:
	if is_equal_approx(noite, _noite):
		return
	_noite = noite
	for k in _materiais:
		_borda_fria(k, _materiais[k])


static func _borda_fria(k: String, mat: ShaderMaterial) -> void:
	var c := float(mat.get_meta("contraluz"))
	mat.set_shader_parameter("contraluz", lerpf(c, maxf(c, CONTRALUZ_NOITE), _noite) if k in DO_JOGADOR or k.begins_with("masc_") else c)


## O Silêncio: a ponta das asas se desfaz em sombra, que escorre dela e fica para trás quando ele desliza.
## `pontas`: {osso: a que distância da junta dele ela sai, na medida do arquivo}.
func _desfiar(pontas: Dictionary) -> void:
	var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D if malha != null and _ap != null else null
	if esq == null:
		return
	for osso: String in pontas:
		if esq.find_bone(osso) < 0:
			continue
		var p := Inimigos.nevoa_do_corpo(Color(0.045, 0.035, 0.08), 0.012 * altura, 0.085 * altura, Camadas.n(48), 0.45, -0.05 * altura)
		p.lifetime = 0.9
		p.direction = Vector3.DOWN
		p.initial_velocity_min = 0.02 * altura
		p.initial_velocity_max = 0.08 * altura
		p.scale_amount_curve = Camadas.curva(1.2, 0.3)
		add_child(p)
		var ba := BoneAttachment3D.new()
		esq.add_child(ba)
		ba.bone_name = osso
		var leva := RemoteTransform3D.new()
		leva.update_rotation = false
		leva.update_scale = false
		leva.position.y = float(pontas[osso])
		ba.add_child(leva)
		leva.remote_path = leva.get_path_to(p)


## Ruína Andante e Ruininha: a lareira ainda está acesa, e um fio de fumaça sai da chaminé (`boca`, no arquivo) e fica no ar.
func _chamine(boca: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "Chamine"
	p.amount = Camadas.n(9)
	p.lifetime = 2.3
	p.lifetime_randomness = 0.2
	p.preprocess = p.lifetime
	p.local_coords = false
	p.emitting = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.mesh = Fx.malha_fumaca(snappedf(0.26 * altura, 0.02), Color.WHITE, 0.45)
	p.direction = Vector3.UP
	p.spread = 9.0
	p.initial_velocity_min = 0.13 * altura
	p.initial_velocity_max = 0.2 * altura
	p.gravity = Vector3(0.03, 0.01, 0.02) * altura
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.scale_amount_min = 0.75
	p.scale_amount_max = 1.2
	p.scale_amount_curve = Camadas.curva(0.5, 1.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	g.colors = PackedColorArray([Color(0.2, 0.18, 0.18, 0.0), Color(0.26, 0.24, 0.24, 0.75), Color(0.5, 0.48, 0.47, 0.0)])
	p.color_ramp = g
	add_child(p)
	# espera o osso chegar no lugar: no primeiro quadro a baforada saía entre os pés
	if is_inside_tree():
		get_tree().create_timer(0.1).timeout.connect(p.set_emitting.bind(true))
	else:
		p.emitting = true
	var leva := RemoteTransform3D.new()
	leva.update_rotation = false
	leva.update_scale = false
	leva.position = Vector3(-boca.x, boca.y, -boca.z) * (altura / float(_d["alt_arq"]))
	_prender(leva)
	leva.remote_path = leva.get_path_to(p)


## Fumaça que fica para trás quando ele anda: o fiozinho que sobe da ponta do capuz do Pavio, ou o que sai da `boca` de outros.
func _fumaca() -> void:
	var p := Inimigos.nevoa_do_corpo(Color(0.22, 0.2, 0.19), 0.07 * altura, 0.26 * altura, 6, 0.65, 0.7)
	_fumo = p
	if _d["fumaca"] is Vector3:
		# sai da copa do Ente de Brasa ou da boca do Vulcão, e vai junto quando ele se curva
		var boca: Vector3 = _d["fumaca"]
		p.position = Vector3(-boca.x, boca.y, -boca.z) * (altura / float(_d["alt_arq"]))
		_prender(p)
		return
	p.position = Vector3(0, 0.95 * altura, 0)
	add_child(p)


## Quanto o pé avança num meio ciclo (em unidades do arquivo) e quantas vezes a fase do shader gira
## por volta de `_ciclo` (as patas usam ciclo * 1.6). 0 = não tem pernas (flutua, voa ou pula).
func _passada() -> Vector2:
	var passo := float(_d.get("passo", 1.0))
	match int(_d["modo"]):
		0:
			return Vector2(2.0 * float(_d.get("quadril", 0.25)) * sin(passo), 1.0)
		1, 6:
			return Vector2(2.0 * passo * 0.09, 1.6)
		7:
			return Vector2(2.0 * passo * 0.1, 1.6)
		4:
			return Vector2(2.0 * passo * 0.045, 1.6)
	return Vector2.ZERO


## Mede a velocidade de verdade e soma a fase dos passos: o ritmo sobe com a velocidade (até 1,8×
## o natural) e, se ainda faltar, a passada estica (até 2,6×). Assim o pé no chão anda junto com ele.
func _passos(delta: float, ritmo: float) -> void:
	var p := global_position
	if _pos_ant != Vector3.INF and delta > 0.0:
		var d := Vector2(p.x - _pos_ant.x, p.z - _pos_ant.z).length()
		if d < 5.0:
			_vel = lerpf(_vel, d / delta, minf(1.0, delta * 8.0))
	_pos_ant = p
	var pa := _passada()
	var escala := altura / float(_d["alt_arq"])
	if pa.x <= 0.0 or _vel < 0.15:
		_ciclo += delta * ritmo
		_passo_k = move_toward(_passo_k, 1.0, delta * 2.0)
		return
	var alcance := pa.x * escala
	# fase (no shader) necessária para o pé avançar o mesmo que o corpo: meia volta = um passo
	var fase_s := _vel * PI / alcance
	var ritmo_ef := clampf(fase_s / pa.y, ritmo * 0.6, ritmo * 1.8)
	_ciclo += delta * ritmo_ef
	_passo_k = lerpf(_passo_k, clampf(fase_s / (ritmo_ef * pa.y), 1.0, 2.6), minf(1.0, delta * 4.0))


## Quem voa batendo asas ("inclina" em TIPOS) se deita para dentro da volta, tanto mais quanto mais depressa vira.
var _rumo_ant := INF
var _deita := 0.0


func _na_curva(delta: float) -> float:
	var rumo := global_rotation.y
	var giro := angle_difference(_rumo_ant, rumo) / delta if _rumo_ant != INF and delta > 0.0 else 0.0
	_rumo_ant = rumo
	_deita = lerpf(_deita, clampf(giro * float(_d["inclina"]), -0.2, 0.2), 1.0 - exp(-2.5 * delta))
	return _deita


## Fora da tela, o monstro comum não move os ossos (72 esqueletos que ninguém via custavam 3 ms por quadro). Os grandes
## (chefes e colossos) e a montaria com alguém em cima (o cavaleiro segue o lombo dela) animam sempre. Ao voltar para a
## tela, a animação pula o tempo que passou.
const GRANDE := 4.0
var _na_tela := true
var _olhar_left := 0.0
var _fora_ms := 0
var _montado := false
## Longe da câmera (Vista.longe) ele se mexe um quadro sim, um não, e parado no fundo da tela um em cada três, com o tempo
## somado: a pose é a mesma, só chega em menos quadros. Andando, um em três faria o pé tremer no chão: só na Baixa.
## Golpe, preparo, dano e morte vão sempre por inteiro.
var _cada := 1
const BANDO_CHEIO := 40  # monstros andando perto dos jogadores
var _vez := 0
var _junta := 0.0


## Falso no quadro em que este bicho de longe não se mexe. Desde a primeira vez que espaça, é daqui que o AnimationPlayer anda.
func _hora_de_mexer(delta: float) -> bool:
	_vez += 1
	_junta += delta
	if _cada > 1 and (_acao_rig == "" or _acao_rig in LEVES) and _golpe == 0.0 and _tranco == 0.0:
		if _ap != null and _ap.callback_mode_process != AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
			_ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var cada := 2 if _andar_alvo > 0.5 and not Camadas.baixa() else _cada
		if _vez % cada != 0 and _junta + delta <= Vista.ESPERA_MAX:
			return false
	if _ap != null and _ap.callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL:
		_ap.advance(_junta)
	return true


func _conferir_vista(delta: float) -> bool:
	_olhar_left -= delta
	if _olhar_left <= 0.0:
		_olhar_left = 0.2
		var sempre := altura > GRANDE or _montado
		var ve := sempre or Vista.ve(self)
		_cada = 1 if sempre or not ve else 1 + ceili(Vista.longe(self) * 1.999)
		if _cada == 1 and ve and not sempre and Vista.bando > BANDO_CHEIO:
			_cada = 2  # no meio da multidão ninguém nota: quadro sim, quadro não
		if ve != _na_tela:
			_na_tela = ve
			if not ve:
				_fora_ms = Time.get_ticks_msec()
			var passou := minf((Time.get_ticks_msec() - _fora_ms) / 1000.0, 5.0)
			_morte_t += passou
			if _ap != null:
				_ap.active = ve
				if ve:
					_ap.advance(passou)
	return _na_tela


func _process(delta: float) -> void:
	if not _conferir_vista(delta) or not _hora_de_mexer(delta):
		return
	delta = _junta
	_junta = 0.0
	if _acao_rig == "morrer":
		_deitar(delta)
		if _nevoa != null:
			_nevoa.seguir(delta, smoothstep(0.12, 0.8, _morte_t / maxf(_morte_dura, 0.1)))
		return
	if _nevoa != null:
		_nevoa.seguir(delta)
	_t += delta
	_andar = move_toward(_andar, _andar_alvo, delta * 3.0)
	var ritmo: float = float(_d.get("ritmo", 5.0))
	_passos(delta, ritmo)
	var g := maxf(_golpe, 0.0)
	var recua := maxf(-_golpe, 0.0)
	if _ap != null:
		# com esqueleto o corpo todo vem da animação; aqui só o tranco ao apanhar e a brasa
		_corpo.position = Vector3(0, 0, _tranco * altura)
		if int(_d["modo"]) == 3:
			_corpo.position.y = altura * float(_d.get("voa", 0.07))  # flutua; o balanço vem da animação
		if _d.has("inclina"):
			_corpo.rotation.z = _na_curva(delta)
		if _luz != null:
			_luz.light_energy = float(_d.get("brasa_luz", 1.0)) * (1.6 + _furia * (2.0 + 1.0 * sin(_t * 5.0)) + sin(_t * 2.3) * 0.25)
		if _luz_furia != null:
			_luz_furia.light_energy = _furia * float(_d.get("furia_forca", 1.0)) * (5.0 + 1.2 * sin(_t * 5.0) + 0.8 * sin(_t * 13.0))
		if malha != null:
			malha.material_override.set_shader_parameter("mov", Vector4(0.0, _golpe, 0.0, 1.0))
		if _rachada != _rachada_quer:
			_abrir_fendas(delta)
		if _inteiro:
			_cuidar_do_golpe(delta)
		if patas != null:
			patas.golpe = _acao_rig != ""
		if _d.has("marcha"):
			_acertar_passada(delta)
		if not _gestos.is_empty():
			_descansar(delta)
		return
	match int(_d["modo"]):
		0:
			# bípede: sobe e desce a cada passo e ginga de um lado para o outro
			var pesado: bool = _d.get("pesado", false)
			var pulo := absf(sin(_ciclo)) * (0.025 if pesado else 0.035) * _andar
			_corpo.position.y = altura * (pulo + sin(_t * 1.6 + _fase) * 0.006)
			_corpo.rotation.z = sin(_ciclo) * (0.05 if pesado else 0.035) * _andar
			_corpo.rotation.x = -0.08 * _andar - 0.22 * g + 0.14 * recua
			# o preparo torce o tronco para trás e o golpe destorce para a frente (lê de qualquer ângulo)
			_corpo.rotation.y = 0.35 * recua - 0.2 * g
			_corpo.position.z = -0.16 * altura * g
		1:
			# seis patas: o casco chacoalha rente ao chão; no bote, empina e avança
			_corpo.position.y = altura * (absf(sin(_ciclo * 1.6)) * 0.03 * _andar + 0.08 * recua)
			_corpo.rotation.z = sin(_ciclo * 1.6) * 0.04 * _andar
			_corpo.rotation.x = 0.25 * recua - 0.15 * g
			_corpo.position.z = -0.35 * altura * g
		2:
			# alado: sobe a cada batida de asa (a altura do voo vem do enemy.gd)
			_corpo.position.y = altura * sin(_t * ritmo * 2.4 - 0.6) * 0.05
			_corpo.rotation.x = -0.25 * _andar - 0.4 * g + 0.2 * recua
			_corpo.position.z = -0.4 * altura * g
		4:
			# colosso: a torre pesa; cada passo é um tranco curto e o corpo balança devagar
			var passo := absf(sin(_ciclo * 1.6))
			_corpo.position.y = altura * (passo * 0.012 * _andar + sin(_t * 0.9 + _fase) * 0.004 + 0.03 * recua)
			_corpo.rotation.z = sin(_ciclo * 0.8) * 0.025 * _andar
			_corpo.rotation.x = 0.12 * recua - 0.1 * g
			_corpo.position.z = -0.12 * altura * g
		5:
			# bolha: pula andando, amassa ao cair e estica no ar; parada, só respira
			var pulo := absf(sin(_ciclo))
			var amassa := (1.0 - pulo) * 0.18 * _andar + sin(_t * 2.0 + _fase) * 0.03 * (1.0 - _andar)
			_corpo.position.y = altura * pulo * 0.18 * _andar
			_corpo.scale = Vector3(1.0 + amassa, 1.0 - amassa + 0.25 * g, 1.0 + amassa)
			_corpo.rotation.x = -0.1 * _andar - 0.3 * g + 0.15 * recua
			_corpo.position.z = -0.3 * altura * g
		7:
			# quatro patas: o lombo sobe e desce a cada passada; no bote, abaixa e avança
			_corpo.position.y = altura * (absf(sin(_ciclo * 1.6)) * 0.025 * _andar + sin(_t * 1.4 + _fase) * 0.004)
			_corpo.rotation.z = sin(_ciclo * 1.6) * 0.03 * _andar
			_corpo.rotation.x = 0.06 * _andar * sin(_ciclo * 3.2) + 0.12 * recua - 0.08 * g
			_corpo.position.z = -0.15 * altura * g
		6:
			# Tecelão: o corpo desliza sobre as patas, quase sem sacudir
			_corpo.position.y = altura * (absf(sin(_ciclo * 1.6)) * 0.01 * _andar + sin(_t * 1.1 + _fase) * 0.008)
			_corpo.rotation.z = sin(_ciclo * 0.8) * 0.02 * _andar
			_corpo.rotation.x = 0.1 * recua - 0.12 * g
			_corpo.position.z = -0.12 * altura * g
		3:
			_corpo.position.z = 0.0
			# fumaça: flutua um palmo acima do chão, balançando
			_corpo.position.y = altura * (float(_d.get("voa", 0.07)) + sin(_t * 2.2 + _fase) * 0.035)
			_corpo.rotation.z = sin(_t * 1.3 + _fase) * 0.05
			_corpo.rotation.x = -0.12 * _andar + sin(_t * 1.9 + _fase) * 0.03 - 0.1 * g
	_corpo.position.z += _tranco * altura
	if _luz != null:
		_luz.light_energy = float(_d.get("brasa_luz", 1.0)) * (1.6 + _furia * (2.0 + 1.0 * sin(_t * 5.0)) + sin(_t * 2.3) * 0.25)
	if malha != null:
		malha.material_override.set_shader_parameter("mov", Vector4(_andar, _golpe, _ciclo, _passo_k))


## Colosso: fase 2 (mais brilho na brasa) e concha rachada (fendas em brasa na torre, só o Carapaçu).
func estado(furia: float, rachada: float) -> void:
	_furia = furia
	if portas != null:
		portas.abrir(furia)
	if furia > 0.0 and _luz_furia == null and _d.has("luz_furia") and _ap != null:
		_acender_por_dentro()
	if rachada != _rachada_quer:
		_rachada_quer = rachada
		if rachada > 0.0:
			_rachada = 2.6  # estoura acesa e assenta
			_levar_fendas(true)
	if malha != null:
		malha.material_override.set_shader_parameter("est", Vector3(_fase, furia, _rachada))


func _acender_por_dentro() -> void:
	var b: Vector3 = _d["luz_furia"]
	_luz_furia = OmniLight3D.new()
	_luz_furia.position = Vector3(-b.x, b.y, -b.z) * (altura / float(_d["alt_arq"]))
	_luz_furia.light_color = cor_furia
	_luz_furia.omni_range = altura * 0.3
	_luz_furia.light_energy = 0.0
	_luz_furia.shadow_enabled = false
	_prender(_luz_furia, _d.get("luz_osso", "torre_a"))


func _abrir_fendas(delta: float) -> void:
	_rachada = lerpf(_rachada, _rachada_quer, 1.0 - exp(-3.0 * delta))
	if absf(_rachada - _rachada_quer) < 0.01:
		_rachada = _rachada_quer
		if _rachada <= 0.0:
			_levar_fendas(false)
	malha.material_override.set_shader_parameter("est", Vector3(_fase, _furia, _rachada))


## Com a concha rachada, o shader precisa saber onde cada pedra do castelo fica em repouso, senão o desenho das fendas
## escorre pela parede quando o corpo se mexe.
func _levar_fendas(sim: bool) -> void:
	var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D if malha != null and _ap != null else null
	if esq == null:
		return
	_castelo = esq.find_bone("torre_a")
	if _castelo < 0 or sim == esq.skeleton_updated.is_connected(_fendas_na_pedra):
		return
	if sim:
		esq.skeleton_updated.connect(_fendas_na_pedra)
	else:
		esq.skeleton_updated.disconnect(_fendas_na_pedra)


func _fendas_na_pedra() -> void:
	var esq := malha.get_node(malha.skeleton) as Skeleton3D
	malha.material_override.set_shader_parameter("repouso", esq.get_bone_global_rest(_castelo) * esq.get_bone_global_pose(_castelo).affine_inverse())


## Estados vindos de Modelos.tocar_monstro(): andar, parado, atacar. Do Enemy.reagir(): dano (o golpe freou o bicho) e
## dano_andando (ele não freou: colosso, ou quem apanha sem parar).
func acao(nome: String) -> void:
	if _ap != null:
		_acao_animada(nome)
		return
	match nome:
		"andar":
			_andar_alvo = 1.0
		"parado":
			_andar_alvo = 0.0
		"atacar":
			# recolhe (braços para trás, asas fechando, patas da frente no alto) durante o preparo,
			# crava para a frente na hora do golpe e volta
			if _tw != null and _tw.is_valid():
				_tw.kill()
			_tw = create_tween()
			_tw.tween_property(self, "_golpe", -0.85, maxf(0.15, preparo - 0.05)).set_trans(Tween.TRANS_SINE)
			_tw.tween_property(self, "_golpe", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_tw.tween_interval(0.12)
			_tw.tween_property(self, "_golpe", 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		"dano", "dano_andando":
			var tw := create_tween()
			tw.tween_property(self, "_tranco", 0.1, 0.06)
			tw.tween_property(self, "_tranco", 0.0, 0.18)


## Tem esqueleto e animações do Blender?
func animado() -> bool:
	return _ap != null


## Com esqueleto: andar e parado são laços; atacar, dano e as especiais tocam uma vez e voltam.
func _acao_animada(nome: String) -> void:
	match nome:
		"andar", "parado":
			_andar_alvo = 1.0 if nome == "andar" else 0.0
			if nome == "andar" and (_acao_rig in LEVES or _acao_rig == "dano" and _t > _susto_ate):
				_acao_rig = ""  # larga o gesto (ou o fim do susto) e sai andando
			if _acao_rig != "":
				return  # termina o golpe antes de voltar a andar
			if nome == "andar" and _ap.current_animation == "correr":
				return  # _acertar_passada decide entre andar e correr
			var alvo := nome if _ap.has_animation(nome) else "andar"
			if alvo == "parado":
				_ap.speed_scale = 1.0  # tira o ritmo da montaria
			if _ap.current_animation != alvo:
				_ap.play(alvo, MISTURA * (1.0 if _ap.current_animation == "dano" else 2.0), _vel_laco(alvo))
		"atacar":
			# o golpe da animação cai no fim do preparo do jogo (windup), seja ele curto ou longo
			var a := _ap.get_animation("atacar") if _ap.has_animation("atacar") else null
			if a == null:
				return
			var vel := clampf(a.length * GOLPE_RIG / maxf(0.15, preparo), 0.6, 2.5)
			_tocar_uma("atacar", vel)
		"dano", "dano_andando":
			# sem freio, só da cintura para cima: com o clipe inteiro as pernas paravam e o bicho escorregava pelo chão
			var colosso := altura > 8.0
			var de_cima := nome == "dano_andando" and (_andar_alvo > 0.5 or colosso)
			if not de_cima:  # o tranco leva os pés junto (no colosso eram 70 cm a cada golpe)
				var tw := create_tween()
				tw.tween_property(self, "_tranco", 0.06, 0.06)
				tw.tween_property(self, "_tranco", 0.0, 0.18)
			# não corta o golpe nem uma especial no meio
			if (_acao_rig == "" or _acao_rig in LEVES) and (_por_cima == null or not _por_cima.tocando()) and _ap.has_animation("dano"):
				if de_cima and _torcedor() != null:
					_por_cima.tocar(_ap.get_animation("dano"), 1.0)
				else:
					_tocar_uma("dano", 1.0)
					_susto_ate = _t + SUSTO
		_:
			especial(nome)


## O clipe (de "lacos" em TIPOS) que toca sem parar no lugar do andar, como escalar ou trabalhar; "" volta ao de sempre.
func laco(nome: String) -> void:
	if _ap == null or not (nome == "" or _ap.has_animation(nome)):
		return
	if nome != "":
		_tocar_uma(nome, 1.0)
	elif _acao_rig in Array(_d.get("lacos", [])):
		_fim_acao(_acao_rig)


## Especiais dos colossos (rugido, arremessar, badalar, invocar...). Devolve false se não tiver.
func especial(nome: String, duracao: float = 0.0, solta: float = 0.0) -> bool:
	if _ap == null or not _ap.has_animation(nome):
		return false
	var vel := 1.0
	if duracao > 0.0:
		vel = clampf(_ap.get_animation(nome).length / duracao, 0.4, 3.0)
	_tocar_uma(nome, vel)
	if solta > 0.0:
		# golpe do kit: depois de `solta` s ele pode sair andando antes de o clipe acabar (_cuidar_do_golpe)
		_inteiro = true
		_solta_left = solta
		_trava_left = 0.0
	return true


## Fração do clipe em que o pé crava no chão no "pisar" (um pé no começo do ciclo, o outro no meio).
const PISA := [0.0, 0.5]
## Golpe sem clipe próprio: usa o "atacar", com este braço de fora ("" = os dois).
const SEM_CLIPE := {"soco_d": "_e", "soco_e": "_d", "varrer": "", "lancar": "", "pisar": "", "badalar": "", "invocar": ""}


## Golpe do colosso sem parar de andar: `nome` entra por cima da passada e acerta (em `golpe` do clipe) daqui a
## `ate` segundos, com o tronco virado `giro` rad para o alvo. O "pisar" troca a passada por uma de joelho alto,
## acertada para o pé cravar na hora. false se o modelo não tiver o clipe.
func golpe_andando(nome: String, ate: float, giro: float = 0.0, golpe: float = GOLPE_RIG) -> bool:
	if _ap == null or malha == null:
		return false
	var sem := ""
	var varre := false
	if not _ap.has_animation(nome):
		# sem clipe próprio (o Silêncio não tem estes; quem tem muitas patas não tem "pisar"): tira do "atacar"
		if not SEM_CLIPE.has(nome) or not _ap.has_animation("atacar"):
			return false
		sem = SEM_CLIPE[nome]
		varre = nome == "varrer"
		golpe = GOLPE_RIG
		nome = "atacar"
	var a := _ap.get_animation(nome)
	if nome == "pisar":
		var vel := maxf(0.7, _ap.speed_scale if _ap.current_animation == "andar" else 1.0)
		var antes := ate * vel / a.length  # quanto do ciclo passa até o golpe
		var agora := _ap.current_animation_position / a.length if _ap.current_animation == "andar" else 0.0
		var melhor := 0.0
		var perto := INF
		for p in PISA:
			var ini := fposmod(p - antes, 1.0)
			var d := absf(wrapf(ini - agora, -0.5, 0.5))
			if d < perto:
				perto = d
				melhor = ini
		_acao_rig = nome
		_ap.speed_scale = vel
		a.loop_mode = Animation.LOOP_LINEAR
		_ap.play(nome, MISTURA * 1.5)
		_ap.seek(melhor * a.length, true)
		# depois de cravar, volta à passada comum
		get_tree().create_timer(ate + 0.25, false).timeout.connect(func():
			if _acao_rig == "pisar":
				_fim_acao(&"pisar"))
		return true
	if _torcedor() == null:
		return false
	_por_cima.tocar(a, clampf(a.length * golpe / maxf(0.15, ate), 0.4, 2.5), giro, sem, varre)
	return true


## Golpe de corpo inteiro do colosso (tools/blender/golpes_colossos.py), no tempo do clipe × `vel`. O pé crava no chão
## enquanto o corpo passa por cima, então quem chama anda na velocidade em que o clipe foi feito. `giro`: quanto o
## tronco vira a mais (rad), chegando lá junto com a pancada, em `ate` s. Depois de `solta` s ele já pode sair andando.
## Modelo sem o clipe: usa o golpe por cima da passada.
func golpe_inteiro(nome: String, vel: float, giro: float, ate: float, solta: float) -> bool:
	if _ap == null or malha == null:
		return false
	if not _ap.has_animation(nome) and _ap.has_animation(nome.trim_suffix("_p")):
		nome = nome.trim_suffix("_p")  # quem flutua faz o mesmo gesto parado ou andando
	if not _ap.has_animation(nome):
		return golpe_andando(nome.trim_suffix("_p"), ate, giro)
	if _torcedor() != null:
		_por_cima.parar()
		_por_cima.torcer(giro, ate)
	_acao_rig = nome
	_inteiro = true
	_solta_left = solta
	_trava_left = 0.0
	_ap.speed_scale = 1.0
	_ap.play(nome, 0.22, vel)
	_ap.seek(0.0, true)
	return true


func _torcedor() -> SkeletonModifier3D:
	if _por_cima == null:
		var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D
		if esq != null:
			_por_cima = GolpePorCima.new()
			_por_cima.curva = _d.get("curva", {})
			_por_cima.anda_com = _d.get("anda_com", [])
			esq.add_child(_por_cima)
			if _d.has("quatro"):
				esq.move_child(_por_cima, 0)  # as patas da frente saem do peito: só depois de ele se curvar é que elas pisam
	return _por_cima


## Congela o corpo por um instante na pancada (o peso do golpe).
func travar(tempo: float) -> void:
	if _inteiro and _acao_rig != "":
		_trava_left = tempo
		_ap.speed_scale = 0.0


## Fase da passada (0 a 1; 0 = o pé esquerdo dele, "d", acabou de pisar na frente). Parado: um lado ao acaso.
func fase_da_passada() -> float:
	if _ap != null and _ap.current_animation == "andar":
		return _ap.current_animation_position / _ap.current_animation_length
	return randf()


## Golpes que terminam com o pé do mesmo lado na frente; nos outros é o pé contrário. Quem tem outros traz "pe_do_golpe" em TIPOS.
const PE_DO_GOLPE := ["pisar"]


func _cuidar_do_golpe(delta: float) -> void:
	if _trava_left > 0.0:
		_trava_left -= delta
		if _trava_left <= 0.0:
			_ap.speed_scale = 1.0
		return
	_solta_left -= delta
	if _solta_left > 0.0 or _andar_alvo < 0.5:
		return
	# já pode andar e alguém mandou: emenda na passada com o pé certo na frente
	var nome := _acao_rig
	_largar_golpe(0.55)
	if not _ap.has_animation("andar"):
		return
	var fase := 0.0 if (_d.get("pe_do_golpe", PE_DO_GOLPE) as Array).any(func(p: String) -> bool: return nome.begins_with(p)) else 0.5
	if "_e" in nome:
		fase = fposmod(fase + 0.5, 1.0)
	_ap.play("andar", 0.42)
	_ap.seek(fase * _ap.current_animation_length, true)


func _largar_golpe(volta: float) -> void:
	_inteiro = false
	_acao_rig = ""
	_trava_left = 0.0
	_ap.speed_scale = 1.0
	if _por_cima != null:
		_por_cima.torcer(0.0, volta)


## Interrompido (atordoado): o braço volta para a passada; no golpe de corpo inteiro, ele leva o tranco.
func parar_golpe() -> void:
	if _por_cima != null:
		_por_cima.parar()
	if _inteiro:
		_largar_golpe(0.3)
		if _ap.has_animation("dano"):
			_tocar_uma("dano", 1.0)
	if _acao_rig == "pisar":
		_fim_acao(&"pisar")


func _tocar_uma(nome: String, vel: float) -> void:
	if _inteiro:
		_largar_golpe(0.3)
	if _por_cima != null:
		_por_cima.parar()  # a ação de corpo inteiro manda
	_acao_rig = nome
	if _d.has("marcha"):
		_ap.speed_scale = 1.0  # tira o ritmo da passada
	_ap.play(nome, MISTURA, vel)
	_ap.seek(0.0, true)
	_junta = 0.0
	_fora_ms = Time.get_ticks_msec()  # começou agora: se estiver fora da tela, não pula o tempo de antes


## Corta no meio o gesto `nome` (de especial), se ainda é o que está tocando.
func largar_gesto(nome: String) -> void:
	if _acao_rig == nome:
		_fim_acao(nome)


func _fim_acao(nome: StringName) -> void:
	if String(nome) != _acao_rig or _acao_rig == "morrer":
		return
	if _inteiro:
		_largar_golpe(0.55)
	_acao_rig = ""
	var volta := "andar" if _andar_alvo > 0.5 else "parado"
	if not _ap.has_animation(volta):
		volta = "andar"
	_ap.play(volta, MISTURA * 1.5, _vel_laco(volta))


## Parado há alguns segundos (quem luta nunca fica tanto): fareja, uiva, fuça ou pasta, e espera de novo.
func _descansar(delta: float) -> void:
	if _andar_alvo > 0.5 or _acao_rig != "":
		_gesto_t = maxf(_gesto_t, randf_range(3.5, 10.0))
		return
	_gesto_t -= delta
	if _gesto_t <= 0.0:
		_gesto_t = randf_range(3.5, 10.0)
		_tocar_uma(_gestos.pick_random(), 1.0)


## Montaria: quanto o ponto `ponto` do lombo (no espaço deste nó, com o bicho em descanso) saiu do lugar e girou na
## pose de agora, para o cavaleiro ir junto com a sela no trote, no galope e na empinada. O lombo fica entre os
## ossos do quadril e do peito e leva metade de cada um.
func assento(ponto: Vector3) -> Transform3D:
	var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D if malha != null and _ap != null else null
	if esq == null:
		return Transform3D.IDENTITY
	if _ossos_lombo.is_empty():
		for nome in ["quadril", "peito"]:
			if esq.find_bone(nome) >= 0:
				_ossos_lombo.append(esq.find_bone(nome))
	if _ossos_lombo.is_empty():
		return Transform3D.IDENTITY
	var ate := global_transform.affine_inverse() * esq.global_transform
	var giros: Array[Quaternion] = []
	var onde := Vector3.ZERO
	for osso in _ossos_lombo:
		var saiu := ate * esq.get_bone_global_pose(osso) * esq.get_bone_global_rest(osso).affine_inverse() * ate.affine_inverse()
		giros.append(saiu.basis.get_rotation_quaternion())
		onde += saiu * ponto / _ossos_lombo.size()
	return Transform3D(Basis(giros[0].slerp(giros[-1], 0.5)), onde - ponto)


## Com cavaleiro na sela, as asas (se tiver) abrem para os lados e não atravessam as pernas dele.
func com_cavaleiro(sim: bool) -> void:
	if sim != _montado:
		_montado = sim
		_olhar_left = 0.0
	if _d.get("bate_asas", false):
		return
	if _asas == null:
		var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D if sim and malha != null and _ap != null else null
		if esq == null or esq.find_bone("asa_d_a") < 0:
			return
		_asas = AsasAbertas.new()
		esq.add_child(_asas)
	_asas.aberta = sim


## Passadas medidas ("marcha"): vê quanto o bicho andou de verdade, troca entre andar e correr (com folga
## para não ficar piscando de um para o outro) e põe a animação no ritmo do chão. Serve igual para
## inimigo, bicho, montaria e para o convidado, que só recebe posições.
func _acertar_passada(delta: float) -> void:
	var p := global_position
	if _chao_ant != Vector3.INF and delta > 0.0:
		var v := Vector2(p.x - _chao_ant.x, p.z - _chao_ant.z).length() / delta
		if v < 40.0:  # mais que isso é teletransporte
			_vel_chao = lerpf(_vel_chao, v, clampf(delta * 8.0, 0.0, 1.0))
	_chao_ant = p
	if _acao_rig != "" or _andar_alvo < 0.5:
		return
	var passo: Vector2 = _d["marcha"] * (altura / float(_d["alt_arq"]))
	var meio := sqrt(passo.x * passo.y)
	var correndo := _ap.current_animation == "correr"
	var quer := "correr" if passo.y > 0.0 and _vel_chao > meio * (0.9 if correndo else 1.15) else "andar"
	if _ap.current_animation != quer:
		_ap.play(quer, MISTURA * 2.0)
	_ap.speed_scale = clampf(_vel_chao / (passo.y if quer == "correr" else passo.x), 0.3 if altura > 8.0 else 0.5, RITMO_MIUDO if altura < 1.6 else 2.2)


## Passada mais rápida ou mais lenta conforme a velocidade (montaria: 1 = trote normal).
func ritmo(fator: float) -> void:
	if _ap == null or _acao_rig != "" or _ap.current_animation != "andar" or _d.has("marcha"):
		return
	_ap.speed_scale = clampf(fator, 0.6, float(_d.get("ritmo_max", 2.2)))


## Velocidade da passada por tipo ("vel_anim" em TIPOS), para os pés não patinarem.
func _vel_laco(nome: String) -> float:
	return float(_d.get("vel_anim", 1.0)) if nome == "andar" else 1.0


## Morte animada (Combate.cadaver): devolve quanto tempo dura, ou 0 se não tiver nem a animação nem o tombo dele.
func morrer() -> float:
	var clipe := _ap != null and _ap.has_animation("morrer")
	_tombo = TOMBO.get(kind, {})
	if not clipe and _tombo.is_empty():
		return 0.0
	_deitado = float(DEITADO.get(kind, DEITADO.get(String(_d["arquivo"]), INF)))
	_acao_rig = "morrer"
	_morte_t = 0.0
	_morte_dura = float((_tombo.get("tempo", Vector2.ZERO) as Vector2).y)
	_fora_ms = Time.get_ticks_msec()  # morreu fora da tela: ao entrar nela, pula só o tempo da queda
	if _fumo != null:
		_fumo.emitting = false  # não é do corpo: ficava soltando fumaça no ar, em pé, depois de ele cair
	if not clipe:
		return _morte_dura
	if _por_cima != null:
		_por_cima.parar()
	if patas != null:
		patas.soltar(0.5)
	if portas != null:
		portas.largar()
	if not _tombo.has("para"):
		_morte_dura = maxf(_morte_dura, _ap.get_animation("morrer").length)
	_esq_morto = malha.get_node_or_null(malha.skeleton) as Skeleton3D
	if _esq_morto != null:
		_ate_corpo = _corpo.global_transform.affine_inverse() * _esq_morto.global_transform
	if _d.has("marcha"):
		_ap.speed_scale = 1.0
	_ap.play("morrer", MISTURA)
	_ap.seek(0.0, true)
	_junta = 0.0
	return _morte_dura


## A queda, quadro a quadro: o tronco sai da altura que tem no clipe e termina encostado no chão (DEITADO), tombando ou
## achatando quem precisa (TOMBO). O resto do bicho (galho, asa, antena) vai junto e pode entrar na terra.
func _deitar(delta: float) -> void:
	_morte_t += delta
	var voa := altura * float(_d.get("voa", 0.07)) if int(_d["modo"]) == 3 else 0.0
	_corpo.position = Vector3(0, voa, _tranco * altura)
	if is_inf(_deitado):
		return
	if _tombo.has("para") and _morte_t >= float(_tombo["para"]) and _ap.is_playing():
		_ap.seek(float(_tombo["para"]), true)
		_ap.pause()
	var tempo: Vector2 = _tombo.get("tempo", Vector2(0.45, 0.7) * _morte_dura)
	var k := clampf((_morte_t - tempo.x) / (tempo.y - tempo.x), 0.0, 1.0)
	k = k * k if _tombo.has("gira") else smoothstep(0.0, 1.0, k)  # quem tomba acelera até bater no chão
	var meio := _ate_corpo * _esq_morto.get_bone_global_pose(_esq_morto.get_parentless_bones()[0]).origin if _esq_morto != null else Vector3(0, altura * 0.5, 0)
	var gira: Vector2 = _tombo.get("gira", Vector2.ZERO)
	var eixo := Vector3(gira.x, 0, gira.y)
	var tam := Vector2.ONE.lerp(_tombo.get("achata", Vector2.ONE), k)
	_corpo.basis = Basis.from_scale(Vector3(tam.x, tam.y, tam.x)) * (Basis(eixo.normalized(), deg_to_rad(eixo.length()) * k) if eixo != Vector3.ZERO else Basis.IDENTITY)
	_corpo.position.y = lerpf(voa + meio.y, _deitado * altura, k) - (_corpo.basis * meio).y
