## Enfumados: sobem da névoa à noite e atacam jogadores, construções e o Sino-Brasa.
## Tipos: enfumado (comum), rastejante (rápido), cuspidor (ataca de longe), bruto (resistente)
## e colosso (Carapaçu, o primeiro chefe). Guardas (is_guard) ficam num acampamento e só
## perseguem quem chega perto.
extends CharacterBody3D

signal died(enemy)

const Util = preload("res://scripts/util.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Combate = preload("res://scripts/combate.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Vista = preload("res://scripts/vista.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const VfxImpacto = preload("res://scripts/vfx_impacto.gd")
const VfxCortes = preload("res://scripts/vfx_cortes.gd")
const EstadosElementais = preload("res://scripts/estados_elementais.gd")
const PassoRelevo = preload("res://scripts/passo_relevo.gd")
const Elementos = preload("res://scripts/elementos.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")
const Perigo = preload("res://scripts/perigo.gd")

const GRAVITY := 22.0
const LEASH := 16.0

## Modelo de cada tipo: [arquivo, textura, altura em metros (antes da escala do tipo), altura no arquivo, tinta].
## Monstros do Quaternius (CC0); os tons acinzentados lembram que vêm da névoa.
const MODELOS := {
	"enfumado": ["Ghost", "Ghost", 1.5, 1.4, Color(0.7, 0.7, 0.8)],
	"rastejante": ["Crab", "Crab", 1.2, 1.57, Color(0.75, 0.65, 0.6)],
	"cuspidor": ["Cyclops", "Cyclops", 1.7, 1.67, Color(0.85, 0.7, 0.85)],
	"bruto": ["Yeti", "Yeti", 1.7, 1.67, Color(0.6, 0.6, 0.65)],
	"bruto_elite": ["Yeti", "Yeti", 1.7, 1.67, Color(1.0, 0.5, 0.3)],
	"pavio": ["Skull", "Skull", 1.6, 1.55, Color(0.75, 0.7, 0.65)],
	"lodinho": ["Slime", "", 1.2, 1.95, Color(0.32, 0.25, 0.13)],
	"carapacu": ["Crab", "Crab", 1.8, 1.57, Color(0.6, 0.5, 0.4)],
	"mae_lodo": ["Slime", "", 1.9, 1.95, Color(0.3, 0.23, 0.12)],
	"tecelao": ["Cthulhu", "Cthulhu", 1.7, 1.56, Color(0.6, 0.6, 0.68)],
	"arauto": ["Demon", "Demon", 1.8, 1.62, Color(0.95, 0.6, 0.4)],
	"silencio": ["Dragon", "", 1.9, 3.3, Color(0.1, 0.1, 0.13)],
	"guardiao": ["Bat", "Bat", 1.4, 1.75, Color(0.7, 0.55, 0.9)],
	"besouro_raiz": ["Bat", "Bat", 1.4, 1.75, Color(0.55, 0.45, 0.3)],
	"escoria": ["Yeti", "Yeti", 1.5, 1.67, Color(0.3, 0.25, 0.22)],
	"escorpiao_sal": ["Bat", "Bat", 1.3, 1.75, Color(0.8, 0.85, 0.95)],
	"sapo_badalo": ["Bat", "Bat", 1.5, 1.75, Color(0.45, 0.55, 0.35)],
	"capitao": ["Yeti", "Yeti", 1.9, 1.67, Color(0.5, 0.55, 0.65)],
	"vulto": ["Ghost", "Ghost", 1.6, 1.4, Color(0.35, 0.3, 0.5)],
	"asa": ["Bat", "Bat", 0.9, 1.75, Color(0.45, 0.42, 0.42)],
	"eco": ["Yeti", "Yeti", 1.8, 1.67, Color(0.68, 0.6, 0.5)],
	"sentinela": ["Demon", "Demon", 1.8, 1.62, Color(0.78, 0.72, 0.62)],
	# animais selvagens (Quaternius, CC0): [arquivo, textura, altura, altura no arquivo, tinta, giro do modelo]
	"carneiro": ["Sheep", "", 1.0, 4.3, Color.WHITE],
	"potro": ["Horse", "", 1.5, 6.6, Color.WHITE],
	"javali": ["Pig", "", 0.95, 4.6, Color(0.45, 0.32, 0.25)],
	"lhama": ["Llama", "", 1.5, 5.8, Color.WHITE],
	"lobo": ["Wolf", "", 1.05, 5.1, Color(0.8, 0.82, 0.88), -PI / 2.0],
	"urso_cinza": ["Yeti", "Yeti", 1.7, 1.67, Color(0.62, 0.58, 0.56)],
}

## Tamanho: "escala" vezes a altura do modelo (inimigo_tripo.TIPOS). Quem muda a "escala" acerta junto "raio" e "alcance",
## os dois na mesma conta: assim o corpo cresce e a luta continua à mesma distância da pele dele. Ao lado do personagem, todos
## em tests/fotos_tamanhos.tscn.
const KINDS := {
	"enfumado": {"vida": 60.0, "vel": Vector2(3.0, 3.8), "dano": 8.0, "alcance": 1.3, "raio": 0.7, "intervalo": 1.1, "preparo": 0.25, "aggro": 8.0, "escala": 1.2, "cor": Color(0.2, 0.18, 0.23), "brasa": 1},
	"rastejante": {"vida": 30.0, "vel": Vector2(5.0, 5.8), "dano": 5.0, "alcance": 1.25, "raio": 0.7, "intervalo": 0.8, "preparo": 0.15, "aggro": 10.0, "escala": 1.1, "cor": Color(0.26, 0.2, 0.17), "brasa": 1},
	"cuspidor": {"vida": 45.0, "vel": Vector2(2.6, 3.0), "dano": 10.0, "alcance": 8.0, "raio": 0.6, "intervalo": 2.4, "preparo": 0.55, "aggro": 12.0, "escala": 1.0, "cor": Color(0.3, 0.18, 0.26), "brasa": 2},
	"bruto": {"vida": 170.0, "vel": Vector2(2.2, 2.6), "dano": 20.0, "alcance": 1.6, "raio": 0.9, "intervalo": 1.6, "preparo": 0.45, "aggro": 7.0, "escala": 1.5, "cor": Color(0.16, 0.15, 0.15), "brasa": 3},
	# chefinho da última leva da noite: um Bruto com brasa por dentro
	"bruto_elite": {"vida": 520.0, "vel": Vector2(2.4, 2.8), "dano": 30.0, "alcance": 2.05, "raio": 1.25, "intervalo": 1.5, "preparo": 0.5, "aggro": 9.0, "escala": 2.15, "cor": Color(0.3, 0.12, 0.08), "brasa": 10},
	# boneco de treino (cenas de teste): não anda, não bate e não cai
	"boneco": {"vida": 1000.0, "vel": Vector2(0.0, 0.0), "dano": 0.0, "alcance": 0.0, "raio": 0.5, "intervalo": 99.0, "preparo": 0.0, "aggro": 0.0, "escala": 1.0, "cor": Color(0.8, 0.68, 0.38), "brasa": 0},
	"pavio": {"vida": 50.0, "vel": Vector2(3.6, 4.0), "dano": 6.0, "alcance": 1.2, "raio": 0.5, "intervalo": 1.2, "preparo": 0.3, "aggro": 5.0, "escala": 0.95, "cor": Color(0.55, 0.5, 0.45), "brasa": 2},
	# Ordem do Pavio Apagado: cada um tem o seu script em scripts/ordem/ (ver ordem.gd)
	"sabotador": {"vida": 95.0, "vel": Vector2(3.5, 3.8), "dano": 9.0, "alcance": 1.3, "raio": 0.55, "intervalo": 1.2, "preparo": 0.4, "aggro": 5.0, "escala": 1.0, "cor": Color(0.3, 0.27, 0.25), "brasa": 3},
	"abafador": {"vida": 230.0, "vel": Vector2(1.9, 2.1), "dano": 19.0, "alcance": 1.9, "raio": 0.85, "intervalo": 2.2, "preparo": 0.75, "aggro": 9.0, "escala": 1.0, "cor": Color(0.34, 0.33, 0.36), "brasa": 5},
	"portador_cinza": {"vida": 120.0, "vel": Vector2(2.7, 3.0), "dano": 9.0, "alcance": 8.0, "raio": 0.6, "intervalo": 2.8, "preparo": 0.6, "aggro": 11.0, "escala": 1.0, "cor": Color(0.45, 0.42, 0.4), "brasa": 4, "cuspe": Color(0.62, 0.58, 0.55)},
	"irma_calada": {"vida": 800.0, "vel": Vector2(3.3, 3.3), "dano": 15.0, "alcance": 3.0, "raio": 0.8, "intervalo": 2.1, "preparo": 0.7, "aggro": 26.0, "escala": 1.0, "cor": Color(0.36, 0.35, 0.4), "brasa": 0},
	# Vulto: some na névoa e reaparece atrás de quem ele caça (a partir da noite 5)
	"vulto": {"vida": 55.0, "vel": Vector2(3.0, 3.4), "dano": 12.0, "alcance": 1.3, "raio": 0.7, "intervalo": 1.3, "preparo": 0.3, "aggro": 13.0, "escala": 1.15, "cor": Color(0.2, 0.17, 0.3), "brasa": 2},
	# Asa-Fuligem: voa por cima da muralha e dos portões, direto para quem estiver perto ou para o Sino (noite 7)
	"asa": {"vida": 28.0, "vel": Vector2(5.0, 5.6), "dano": 6.0, "alcance": 1.6, "raio": 0.8, "intervalo": 1.0, "preparo": 0.2, "aggro": 16.0, "escala": 1.5, "cor": Color(0.24, 0.22, 0.22), "brasa": 1},
	"lodinho": {"vida": 70.0, "vel": Vector2(3.0, 3.6), "dano": 7.0, "alcance": 1.35, "raio": 0.8, "intervalo": 1.0, "preparo": 0.2, "aggro": 9.0, "escala": 1.25, "cor": Color(0.3, 0.26, 0.16), "brasa": 1},
	# Guardião da Fenda: chefe menor das masmorras na névoa (ver masmorra.gd)
	"guardiao": {"vida": 650.0, "vel": Vector2(3.0, 3.4), "dano": 22.0, "alcance": 2.6, "raio": 1.8, "intervalo": 1.6, "preparo": 0.5, "aggro": 14.0, "escala": 3.0, "cor": Color(0.3, 0.22, 0.4), "brasa": 10},
	# chefes da Fenda nas outras terras (o Guardião fica na Terra do Sino): mesma força, jeitos diferentes
	"besouro_raiz": {"vida": 760.0, "vel": Vector2(2.6, 3.0), "dano": 20.0, "alcance": 2.5, "raio": 1.8, "intervalo": 1.7, "preparo": 0.55, "aggro": 14.0, "escala": 2.6, "cor": Color(0.35, 0.28, 0.2), "brasa": 10},
	"escoria": {"vida": 680.0, "vel": Vector2(2.6, 3.0), "dano": 26.0, "alcance": 2.9, "raio": 2.1, "intervalo": 1.8, "preparo": 0.6, "aggro": 14.0, "escala": 2.8, "cor": Color(0.2, 0.15, 0.12), "brasa": 10},
	"escorpiao_sal": {"vida": 600.0, "vel": Vector2(3.4, 3.8), "dano": 20.0, "alcance": 2.9, "raio": 2.1, "intervalo": 1.3, "preparo": 0.4, "aggro": 14.0, "escala": 3.0, "cor": Color(0.75, 0.8, 0.9), "brasa": 10},
	"sapo_badalo": {"vida": 700.0, "vel": Vector2(2.8, 3.2), "dano": 22.0, "alcance": 3.0, "raio": 2.2, "intervalo": 1.7, "preparo": 0.5, "aggro": 14.0, "escala": 2.7, "cor": Color(0.35, 0.42, 0.28), "brasa": 10},
	# Capitão do acampamento: o elite de todo acampamento (panela na cabeça, tábua no peito)
	"capitao": {"vida": 520.0, "vel": Vector2(2.4, 2.8), "dano": 30.0, "alcance": 2.05, "raio": 1.25, "intervalo": 1.5, "preparo": 0.5, "aggro": 9.0, "escala": 1.65, "cor": Color(0.4, 0.45, 0.55), "brasa": 10},
	# colossos (chefes): ver boss.gd
	# colossos: 10 a 14 m de altura (o dobro do que eram até 22/12). Vida, dano e velocidade não mudaram; "raio" e
	# "alcance" cresceram só o que o corpo cresceu, para a luta continuar à mesma distância da pele dele.
	"carapacu": {"vida": 1500.0, "vel": Vector2(1.7, 1.7), "dano": 45.0, "alcance": 4.0, "raio": 3.4, "intervalo": 2.6, "preparo": 0.8, "aggro": 5.0, "escala": 6.0, "cor": Color(0.33, 0.27, 0.2), "brasa": 12, "chefe": true, "giro": 1.7},
	"mae_lodo": {"vida": 1300.0, "vel": Vector2(1.5, 1.5), "dano": 30.0, "alcance": 3.6, "raio": 3.7, "intervalo": 2.2, "preparo": 0.6, "aggro": 5.0, "escala": 6.4, "cor": Color(0.32, 0.27, 0.15), "brasa": 14, "chefe": true},
	"tecelao": {"vida": 1600.0, "vel": Vector2(1.4, 1.4), "dano": 35.0, "alcance": 4.3, "raio": 3.3, "intervalo": 2.4, "preparo": 0.7, "aggro": 6.0, "escala": 6.8, "cor": Color(0.42, 0.42, 0.46), "brasa": 16, "chefe": true, "giro": 2.2},
	"eco": {"vida": 1800.0, "vel": Vector2(1.6, 1.6), "dano": 40.0, "alcance": 4.3, "raio": 3.4, "intervalo": 2.4, "preparo": 0.7, "aggro": 6.0, "escala": 6.4, "cor": Color(0.42, 0.36, 0.3), "brasa": 16, "chefe": true},
	# animais selvagens: "bicho" diz o jeito (foge, revida, lobo = caça em bando à noite); "drop" o que deixam
	"carneiro": {"vida": 35.0, "vel": Vector2(2.4, 2.8), "dano": 0.0, "alcance": 1.0, "raio": 0.6, "intervalo": 2.0, "preparo": 0.3, "aggro": 0.0, "escala": 1.0, "cor": Color(0.9, 0.9, 0.88), "brasa": 0, "bicho": "foge", "drop": {"la": 2, "carne": 1}},
	"potro": {"vida": 60.0, "vel": Vector2(3.4, 4.0), "dano": 0.0, "alcance": 1.0, "raio": 0.8, "intervalo": 2.0, "preparo": 0.3, "aggro": 0.0, "escala": 1.0, "cor": Color(0.5, 0.33, 0.22), "brasa": 0, "bicho": "foge", "drop": {"carne": 2}},
	"javali": {"vida": 90.0, "vel": Vector2(3.6, 4.2), "dano": 11.0, "alcance": 1.2, "raio": 0.7, "intervalo": 1.3, "preparo": 0.3, "aggro": 0.0, "escala": 1.0, "cor": Color(0.4, 0.28, 0.2), "brasa": 0, "bicho": "revida", "drop": {"couro": 2, "carne": 1}},
	"lhama": {"vida": 55.0, "vel": Vector2(3.0, 3.6), "dano": 0.0, "alcance": 1.0, "raio": 0.7, "intervalo": 2.0, "preparo": 0.3, "aggro": 0.0, "escala": 1.0, "cor": Color(0.5, 0.36, 0.26), "brasa": 0, "bicho": "foge", "drop": {"pele_neve": 2, "carne": 1}},
	"lobo": {"vida": 70.0, "vel": Vector2(4.6, 5.2), "dano": 10.0, "alcance": 1.35, "raio": 0.75, "intervalo": 1.1, "preparo": 0.2, "aggro": 13.0, "escala": 1.15, "cor": Color(0.75, 0.76, 0.8), "brasa": 0, "bicho": "lobo", "drop": {"couro": 1, "carne": 1}},
	"urso_cinza": {"vida": 240.0, "vel": Vector2(2.4, 2.8), "dano": 24.0, "alcance": 1.7, "raio": 1.0, "intervalo": 1.6, "preparo": 0.45, "aggro": 0.0, "escala": 1.3, "cor": Color(0.3, 0.28, 0.28), "brasa": 0, "bicho": "revida", "drop": {"carne": 3, "enxofre": 1}},
	# comuns de cada bioma (ver LOCAIS_DA_TERRA): crias dos chefes da Fenda e variantes da terra.
	# "lento": segundos de lentidão que o golpe deixa em quem leva; "cuspe": cor da bola (atira de longe).
	"besourinho": {"vida": 38.0, "vel": Vector2(4.4, 5.0), "dano": 6.0, "alcance": 1.2, "raio": 0.7, "intervalo": 0.9, "preparo": 0.2, "aggro": 10.0, "escala": 0.85, "cor": Color(0.35, 0.28, 0.2), "brasa": 1, "lento": 1.2},
	"escorinha": {"vida": 120.0, "vel": Vector2(2.4, 2.8), "dano": 15.0, "alcance": 1.6, "raio": 0.95, "intervalo": 1.5, "preparo": 0.45, "aggro": 8.0, "escala": 1.25, "cor": Color(0.2, 0.15, 0.12), "brasa": 2},
	"ferrao_sal": {"vida": 42.0, "vel": Vector2(4.0, 4.6), "dano": 8.0, "alcance": 1.4, "raio": 0.75, "intervalo": 1.0, "preparo": 0.25, "aggro": 11.0, "escala": 1.0, "cor": Color(0.75, 0.8, 0.9), "brasa": 1, "lento": 2.0},
	"sapinho": {"vida": 50.0, "vel": Vector2(2.8, 3.3), "dano": 8.0, "alcance": 7.0, "raio": 0.8, "intervalo": 2.2, "preparo": 0.5, "aggro": 11.0, "escala": 0.9, "cor": Color(0.35, 0.42, 0.28), "brasa": 2, "cuspe": Color(0.45, 0.6, 0.25), "lento": 1.5},
	"rastejante_geada": {"vida": 40.0, "vel": Vector2(4.6, 5.4), "dano": 6.0, "alcance": 1.25, "raio": 0.7, "intervalo": 0.85, "preparo": 0.15, "aggro": 10.0, "escala": 1.15, "cor": Color(0.6, 0.75, 0.85), "brasa": 1, "lento": 1.5},
	"cuspidor_geada": {"vida": 55.0, "vel": Vector2(2.4, 2.8), "dano": 9.0, "alcance": 8.0, "raio": 0.6, "intervalo": 2.4, "preparo": 0.55, "aggro": 12.0, "escala": 1.0, "cor": Color(0.55, 0.7, 0.85), "brasa": 2, "cuspe": Color(0.6, 0.85, 1.0), "lento": 2.0},
	"armadura_oca": {"vida": 150.0, "vel": Vector2(2.0, 2.4), "dano": 16.0, "alcance": 1.65, "raio": 0.95, "intervalo": 1.6, "preparo": 0.5, "aggro": 8.0, "escala": 1.2, "cor": Color(0.45, 0.4, 0.34), "brasa": 2},
	"bruto_pedra": {"vida": 210.0, "vel": Vector2(2.0, 2.4), "dano": 20.0, "alcance": 1.6, "raio": 0.9, "intervalo": 1.7, "preparo": 0.5, "aggro": 7.0, "escala": 1.5, "cor": Color(0.4, 0.37, 0.33), "brasa": 3},
	# feras dos kits do usuário: andam em bando pelo mapa (exploracao.BANDOS) e em volta dos centros das
	# regiões. As de gelo deixam lento; entes e o Gigante-Vulcão andam sozinhos e rendem mais brasa.
	"lobo_gelo": {"vida": 62.0, "vel": Vector2(4.4, 5.0), "dano": 9.0, "alcance": 1.35, "raio": 0.8, "intervalo": 1.1, "preparo": 0.25, "aggro": 13.0, "escala": 1.15, "cor": Color(0.55, 0.7, 0.85), "brasa": 1, "lento": 1.0, "drop": {"couro": 1}},
	"javali_gelo": {"vida": 110.0, "vel": Vector2(3.6, 4.2), "dano": 13.0, "alcance": 1.3, "raio": 0.85, "intervalo": 1.4, "preparo": 0.4, "aggro": 10.0, "escala": 1.0, "cor": Color(0.55, 0.7, 0.85), "brasa": 2, "lento": 1.0, "drop": {"carne": 1}},
	"besouro_gelo": {"vida": 140.0, "vel": Vector2(2.4, 2.8), "dano": 15.0, "alcance": 1.7, "raio": 1.25, "intervalo": 1.6, "preparo": 0.45, "aggro": 9.0, "escala": 1.3, "cor": Color(0.55, 0.7, 0.85), "brasa": 2, "lento": 1.2},
	"ente_gelo": {"vida": 380.0, "vel": Vector2(1.9, 2.2), "dano": 26.0, "alcance": 2.0, "raio": 1.1, "intervalo": 1.8, "preparo": 0.6, "aggro": 9.0, "escala": 1.5, "cor": Color(0.55, 0.7, 0.85), "brasa": 6, "lento": 1.5},
	"cervo_gelo": {"vida": 110.0, "vel": Vector2(3.6, 4.4), "dano": 14.0, "alcance": 1.4, "raio": 0.85, "intervalo": 1.4, "preparo": 0.35, "aggro": 0.0, "escala": 1.0, "cor": Color(0.55, 0.7, 0.85), "brasa": 0, "bicho": "revida", "drop": {"couro": 2, "carne": 2}},
	"lobo_brasa": {"vida": 62.0, "vel": Vector2(4.4, 5.0), "dano": 9.0, "alcance": 1.35, "raio": 0.8, "intervalo": 1.1, "preparo": 0.25, "aggro": 13.0, "escala": 1.15, "cor": Color(0.3, 0.2, 0.16), "brasa": 1, "drop": {"couro": 1}},
	"javali_brasa": {"vida": 110.0, "vel": Vector2(3.6, 4.2), "dano": 13.0, "alcance": 1.3, "raio": 0.85, "intervalo": 1.4, "preparo": 0.4, "aggro": 10.0, "escala": 1.0, "cor": Color(0.3, 0.2, 0.16), "brasa": 2, "drop": {"carne": 1}},
	"besouro_brasa": {"vida": 140.0, "vel": Vector2(2.4, 2.8), "dano": 15.0, "alcance": 1.7, "raio": 1.25, "intervalo": 1.6, "preparo": 0.45, "aggro": 9.0, "escala": 1.3, "cor": Color(0.3, 0.2, 0.16), "brasa": 2},
	"ente_brasa": {"vida": 380.0, "vel": Vector2(1.9, 2.2), "dano": 26.0, "alcance": 2.0, "raio": 1.1, "intervalo": 1.8, "preparo": 0.6, "aggro": 9.0, "escala": 1.5, "cor": Color(0.3, 0.2, 0.16), "brasa": 6},
	"cervo_brasa": {"vida": 110.0, "vel": Vector2(3.6, 4.4), "dano": 14.0, "alcance": 1.4, "raio": 0.85, "intervalo": 1.4, "preparo": 0.35, "aggro": 0.0, "escala": 1.0, "cor": Color(0.3, 0.2, 0.16), "brasa": 0, "bicho": "revida", "drop": {"couro": 2, "carne": 2}},
	"lobo_musgo": {"vida": 62.0, "vel": Vector2(4.4, 5.0), "dano": 9.0, "alcance": 1.35, "raio": 0.8, "intervalo": 1.1, "preparo": 0.25, "aggro": 13.0, "escala": 1.15, "cor": Color(0.35, 0.38, 0.22), "brasa": 1, "drop": {"couro": 1}},
	"javali_musgo": {"vida": 110.0, "vel": Vector2(3.6, 4.2), "dano": 13.0, "alcance": 1.3, "raio": 0.85, "intervalo": 1.4, "preparo": 0.4, "aggro": 10.0, "escala": 1.0, "cor": Color(0.35, 0.38, 0.22), "brasa": 2, "drop": {"carne": 1}},
	"besouro_musgo": {"vida": 140.0, "vel": Vector2(2.4, 2.8), "dano": 15.0, "alcance": 1.7, "raio": 1.25, "intervalo": 1.6, "preparo": 0.45, "aggro": 9.0, "escala": 1.3, "cor": Color(0.35, 0.38, 0.22), "brasa": 2},
	"ente_musgo": {"vida": 380.0, "vel": Vector2(1.9, 2.2), "dano": 26.0, "alcance": 2.0, "raio": 1.1, "intervalo": 1.8, "preparo": 0.6, "aggro": 9.0, "escala": 1.5, "cor": Color(0.35, 0.38, 0.22), "brasa": 6},
	"cervo_musgo": {"vida": 110.0, "vel": Vector2(3.6, 4.4), "dano": 14.0, "alcance": 1.4, "raio": 0.85, "intervalo": 1.4, "preparo": 0.35, "aggro": 0.0, "escala": 1.0, "cor": Color(0.35, 0.38, 0.22), "brasa": 0, "bicho": "revida", "drop": {"couro": 2, "carne": 2}},
	"fungo_gelo": {"vida": 95.0, "vel": Vector2(2.4, 2.8), "dano": 12.0, "alcance": 1.4, "raio": 0.8, "intervalo": 1.5, "preparo": 0.4, "aggro": 9.0, "escala": 1.0, "cor": Color(0.55, 0.7, 0.85), "brasa": 2, "lento": 2.0},
	"fungo_musgo": {"vida": 95.0, "vel": Vector2(2.4, 2.8), "dano": 12.0, "alcance": 1.4, "raio": 0.8, "intervalo": 1.5, "preparo": 0.4, "aggro": 9.0, "escala": 1.0, "cor": Color(0.6, 0.52, 0.4), "brasa": 2, "lento": 1.2},
	"vulcao": {"vida": 460.0, "vel": Vector2(1.8, 2.1), "dano": 30.0, "alcance": 2.1, "raio": 1.3, "intervalo": 1.9, "preparo": 0.65, "aggro": 9.0, "escala": 1.6, "cor": Color(0.3, 0.2, 0.16), "brasa": 8},
	"caranguejo": {"vida": 80.0, "vel": Vector2(3.2, 3.8), "dano": 11.0, "alcance": 1.5, "raio": 1.1, "intervalo": 1.3, "preparo": 0.35, "aggro": 9.0, "escala": 1.2, "cor": Color(0.4, 0.42, 0.45), "brasa": 1},
	"lagosta": {"vida": 90.0, "vel": Vector2(2.8, 3.2), "dano": 13.0, "alcance": 1.6, "raio": 1.15, "intervalo": 1.4, "preparo": 0.4, "aggro": 9.0, "escala": 1.35, "cor": Color(0.75, 0.2, 0.15), "brasa": 2, "drop": {"carne": 1}},
	"casco_coral": {"vida": 160.0, "vel": Vector2(2.0, 2.4), "dano": 15.0, "alcance": 1.5, "raio": 1.0, "intervalo": 1.7, "preparo": 0.5, "aggro": 8.0, "escala": 1.0, "cor": Color(0.45, 0.43, 0.42), "brasa": 2},
	"peixe_homem": {"vida": 100.0, "vel": Vector2(3.6, 4.2), "dano": 13.0, "alcance": 1.3, "raio": 0.7, "intervalo": 1.2, "preparo": 0.35, "aggro": 12.0, "escala": 1.0, "cor": Color(0.25, 0.42, 0.4), "brasa": 2},
	"brumeiro": {"vida": 55.0, "vel": Vector2(3.2, 3.8), "dano": 9.0, "alcance": 1.4, "raio": 0.7, "intervalo": 1.3, "preparo": 0.3, "aggro": 12.0, "escala": 1.15, "cor": Color(0.55, 0.8, 0.82), "brasa": 1, "lento": 1.2},
	# caçadores de cada bioma (kits do Tripo de dezembro). "voa": altura do voo em metros (passa por cima de
	# tudo, como a Asa-Fuligem); "bote": de quão longe salta ou investe em linha reta depois do preparo;
	# velocidade zero = plantado no lugar.
	"aranha_musgo": {"vida": 85.0, "vel": Vector2(3.4, 4.0), "dano": 11.0, "alcance": 1.5, "raio": 1.1, "intervalo": 1.5, "preparo": 0.4, "aggro": 11.0, "escala": 1.25, "cor": Color(0.32, 0.36, 0.2), "brasa": 2, "lento": 1.8, "bote": 6.0},
	"planta_boca": {"vida": 120.0, "vel": Vector2(0.0, 0.0), "dano": 12.0, "alcance": 8.0, "raio": 0.8, "intervalo": 2.3, "preparo": 0.6, "aggro": 9.5, "escala": 1.0, "cor": Color(0.3, 0.42, 0.18), "brasa": 2, "cuspe": Color(0.6, 0.85, 0.25), "lento": 1.2},
	"espantalho": {"vida": 105.0, "vel": Vector2(3.0, 3.5), "dano": 14.0, "alcance": 1.6, "raio": 0.7, "intervalo": 1.4, "preparo": 0.45, "aggro": 9.0, "escala": 1.0, "cor": Color(0.55, 0.42, 0.24), "brasa": 2},
	"vespa": {"vida": 40.0, "vel": Vector2(4.6, 5.2), "dano": 8.0, "alcance": 1.45, "raio": 0.75, "intervalo": 1.4, "preparo": 0.35, "aggro": 12.0, "escala": 1.25, "cor": Color(0.7, 0.45, 0.12), "brasa": 1, "voa": 1.3, "bote": 5.0},
	"lagarto_gola": {"vida": 90.0, "vel": Vector2(3.8, 4.4), "dano": 12.0, "alcance": 1.3, "raio": 0.8, "intervalo": 1.3, "preparo": 0.35, "aggro": 11.0, "escala": 1.0, "cor": Color(0.7, 0.4, 0.22), "brasa": 2, "drop": {"couro": 1}},
	"abutre": {"vida": 60.0, "vel": Vector2(4.4, 5.0), "dano": 11.0, "alcance": 1.4, "raio": 0.8, "intervalo": 1.5, "preparo": 0.45, "aggro": 13.0, "escala": 1.0, "cor": Color(0.32, 0.22, 0.18), "brasa": 1, "voa": 1.5, "bote": 6.0},
	"tatu_rocha": {"vida": 170.0, "vel": Vector2(2.6, 3.0), "dano": 17.0, "alcance": 1.65, "raio": 1.2, "intervalo": 1.8, "preparo": 0.6, "aggro": 10.0, "escala": 1.2, "cor": Color(0.42, 0.4, 0.38), "brasa": 3, "bote": 8.0, "drop": {"pedra": 2}},
	"golem_minerio": {"vida": 390.0, "vel": Vector2(1.8, 2.1), "dano": 28.0, "alcance": 2.0, "raio": 1.2, "intervalo": 1.9, "preparo": 0.65, "aggro": 9.0, "escala": 1.4, "cor": Color(0.35, 0.36, 0.38), "brasa": 6, "drop": {"pedra": 5}},
	"salamandra": {"vida": 100.0, "vel": Vector2(2.8, 3.2), "dano": 13.0, "alcance": 7.0, "raio": 1.0, "intervalo": 2.2, "preparo": 0.5, "aggro": 11.0, "escala": 1.2, "cor": Color(0.2, 0.13, 0.1), "brasa": 3, "cuspe": Color(1.0, 0.45, 0.12)},
	"morcego_cinza": {"vida": 38.0, "vel": Vector2(4.8, 5.4), "dano": 8.0, "alcance": 1.5, "raio": 0.8, "intervalo": 1.2, "preparo": 0.35, "aggro": 13.0, "escala": 1.3, "cor": Color(0.25, 0.23, 0.23), "brasa": 1, "voa": 1.6},
	"serpente_sal": {"vida": 75.0, "vel": Vector2(3.2, 3.7), "dano": 13.0, "alcance": 1.95, "raio": 0.95, "intervalo": 1.5, "preparo": 0.4, "aggro": 10.0, "escala": 1.25, "cor": Color(0.88, 0.78, 0.76), "brasa": 2, "lento": 1.5, "bote": 4.5, "drop": {"sal": 1}},
	"marujo_sal": {"vida": 130.0, "vel": Vector2(2.4, 2.8), "dano": 17.0, "alcance": 1.7, "raio": 0.75, "intervalo": 1.6, "preparo": 0.5, "aggro": 9.0, "escala": 1.0, "cor": Color(0.8, 0.82, 0.8), "brasa": 2, "drop": {"sal": 2}},
	"ieti": {"vida": 390.0, "vel": Vector2(2.4, 2.8), "dano": 27.0, "alcance": 2.0, "raio": 1.2, "intervalo": 1.7, "preparo": 0.6, "aggro": 10.0, "escala": 1.4, "cor": Color(0.8, 0.88, 0.95), "brasa": 6, "lento": 1.5, "drop": {"pele_neve": 2}},
	"tigre_gelo": {"vida": 130.0, "vel": Vector2(4.4, 5.0), "dano": 16.0, "alcance": 1.65, "raio": 1.15, "intervalo": 1.5, "preparo": 0.45, "aggro": 13.0, "escala": 1.2, "cor": Color(0.68, 0.78, 0.88), "brasa": 3, "bote": 7.0, "drop": {"pele_neve": 1, "carne": 1}},
	"jacare_lodo": {"vida": 180.0, "vel": Vector2(2.8, 3.2), "dano": 19.0, "alcance": 1.85, "raio": 1.25, "intervalo": 1.7, "preparo": 0.5, "aggro": 9.0, "escala": 1.15, "cor": Color(0.3, 0.34, 0.2), "brasa": 3, "bote": 5.0, "drop": {"couro": 2, "carne": 1}},
	"mosquito": {"vida": 36.0, "vel": Vector2(4.4, 5.0), "dano": 7.0, "alcance": 1.45, "raio": 0.75, "intervalo": 1.3, "preparo": 0.35, "aggro": 12.0, "escala": 1.3, "cor": Color(0.3, 0.26, 0.3), "brasa": 1, "voa": 1.4, "lento": 1.0},
	# Fendas Profundas (DLC 1): só nascem lá (fendas_profundas.gd), do primeiro andar para o último
	"sineiro_afundado": {"vida": 90.0, "vel": Vector2(3.0, 3.6), "dano": 12.0, "alcance": 1.7, "raio": 0.65, "intervalo": 1.4, "preparo": 0.4, "aggro": 12.0, "escala": 1.0, "cor": Color(0.24, 0.25, 0.32), "brasa": 2},
	"arrasta_corrente": {"vida": 150.0, "vel": Vector2(2.6, 3.0), "dano": 14.0, "alcance": 1.8, "raio": 1.0, "intervalo": 1.8, "preparo": 0.5, "aggro": 12.0, "escala": 1.0, "cor": Color(0.62, 0.58, 0.5), "brasa": 3},
	"isca_palida": {"vida": 130.0, "vel": Vector2(3.8, 4.4), "dano": 18.0, "alcance": 1.6, "raio": 0.75, "intervalo": 1.5, "preparo": 0.4, "aggro": 9.0, "escala": 1.0, "cor": Color(0.22, 0.25, 0.34), "brasa": 3, "bote": 6.0},
	"porteiro_bronze": {"vida": 420.0, "vel": Vector2(1.8, 2.1), "dano": 28.0, "alcance": 2.0, "raio": 1.2, "intervalo": 2.0, "preparo": 0.65, "aggro": 10.0, "escala": 1.4, "cor": Color(0.36, 0.38, 0.32), "brasa": 6},
	"cicatriz": {"vida": 160.0, "vel": Vector2(4.6, 5.4), "dano": 17.0, "alcance": 1.4, "raio": 0.8, "intervalo": 1.2, "preparo": 0.3, "aggro": 14.0, "escala": 1.0, "cor": Color(0.75, 0.72, 0.66), "brasa": 3},
	"cicatriz_filhote": {"vida": 55.0, "vel": Vector2(5.0, 5.8), "dano": 10.0, "alcance": 1.2, "raio": 0.55, "intervalo": 1.1, "preparo": 0.3, "aggro": 14.0, "escala": 0.62, "cor": Color(0.75, 0.72, 0.66), "brasa": 1},
	"coro_fundo": {"vida": 240.0, "vel": Vector2(2.4, 2.8), "dano": 20.0, "alcance": 6.5, "raio": 0.8, "intervalo": 2.0, "preparo": 0.5, "aggro": 13.0, "escala": 1.1, "cor": Color(0.2, 0.24, 0.34), "brasa": 6},
	"vaza_bronze": {"vida": 330.0, "vel": Vector2(1.9, 2.2), "dano": 24.0, "alcance": 2.1, "raio": 1.1, "intervalo": 2.2, "preparo": 0.65, "aggro": 11.0, "escala": 1.35, "cor": Color(0.34, 0.33, 0.24), "brasa": 5},
	"sineta": {"vida": 45.0, "vel": Vector2(4.4, 5.6), "dano": 6.0, "alcance": 1.3, "raio": 0.5, "intervalo": 1.6, "preparo": 0.35, "aggro": 13.0, "escala": 0.8, "cor": Color(0.26, 0.3, 0.33), "brasa": 2},
	"enguia": {"vida": 210.0, "vel": Vector2(3.0, 3.4), "dano": 23.0, "alcance": 2.4, "raio": 0.95, "intervalo": 1.8, "preparo": 0.5, "aggro": 13.0, "escala": 1.3, "cor": Color(0.2, 0.28, 0.38), "brasa": 4},
	"revoada": {"vida": 38.0, "vel": Vector2(4.8, 5.6), "dano": 8.0, "alcance": 1.3, "raio": 0.55, "intervalo": 1.3, "preparo": 0.35, "aggro": 14.0, "escala": 0.9, "cor": Color(0.3, 0.36, 0.32), "brasa": 1, "voa": 1.3},
	"carcereiro": {"vida": 230.0, "vel": Vector2(2.5, 2.9), "dano": 18.0, "alcance": 2.2, "raio": 0.8, "intervalo": 1.8, "preparo": 0.5, "aggro": 12.0, "escala": 1.2, "cor": Color(0.3, 0.33, 0.32), "brasa": 4},
	"vidreiro": {"vida": 190.0, "vel": Vector2(2.2, 2.6), "dano": 17.0, "alcance": 8.0, "raio": 0.75, "intervalo": 2.4, "preparo": 0.55, "aggro": 14.0, "escala": 1.2, "cor": Color(0.24, 0.34, 0.5), "brasa": 6, "cuspe": Color(1.0, 0.56, 0.24)},
	# chefes dos andares 1 a 4 (o do 5 é o da terra onde a Fenda abriu)
	"sineiro_mor": {"vida": 1100.0, "vel": Vector2(2.6, 2.8), "dano": 26.0, "alcance": 2.8, "raio": 1.4, "intervalo": 1.9, "preparo": 0.65, "aggro": 20.0, "escala": 3.0, "cor": Color(0.24, 0.25, 0.32), "brasa": 14},
	"isca_mae": {"vida": 1300.0, "vel": Vector2(3.4, 3.7), "dano": 28.0, "alcance": 2.6, "raio": 1.5, "intervalo": 1.8, "preparo": 0.6, "aggro": 20.0, "escala": 2.7, "cor": Color(0.22, 0.25, 0.34), "brasa": 16, "bote": 9.0},
	"porteiro_rei": {"vida": 1500.0, "vel": Vector2(2.0, 2.2), "dano": 34.0, "alcance": 3.0, "raio": 1.9, "intervalo": 2.2, "preparo": 0.75, "aggro": 20.0, "escala": 2.5, "cor": Color(0.36, 0.38, 0.32), "brasa": 18, "bote": 10.0},
	"cicatriz_velha": {"vida": 1650.0, "vel": Vector2(4.0, 4.4), "dano": 32.0, "alcance": 2.6, "raio": 1.7, "intervalo": 1.6, "preparo": 0.55, "aggro": 20.0, "escala": 2.8, "cor": Color(0.75, 0.72, 0.66), "brasa": 20, "bote": 10.0},
	# guardião da Arena da Terra do Sino (ver exploracao.gd)
	"sentinela": {"vida": 1400.0, "vel": Vector2(1.9, 1.9), "dano": 32.0, "alcance": 4.3, "raio": 3.1, "intervalo": 2.2, "preparo": 0.6, "aggro": 6.0, "escala": 5.6, "cor": Color(0.45, 0.4, 0.34), "brasa": 14, "chefe": true},
	"arauto": {"vida": 2000.0, "vel": Vector2(1.9, 1.9), "dano": 50.0, "alcance": 4.3, "raio": 3.2, "intervalo": 2.4, "preparo": 0.7, "aggro": 6.0, "escala": 6.0, "cor": Color(0.5, 0.3, 0.18), "brasa": 18, "chefe": true},
	"silencio": {"vida": 2600.0, "vel": Vector2(1.6, 1.6), "dano": 60.0, "alcance": 4.7, "raio": 3.7, "intervalo": 2.6, "preparo": 0.9, "aggro": 6.0, "escala": 7.2, "cor": Color(0.06, 0.06, 0.08), "brasa": 30, "chefe": true},
}

## Comuns de cada terra: nos acampamentos e na Fenda daquela terra, os tipos da esquerda dão lugar aos
## da direita (Enfumados, Vultos, Pavios e Asas ficam: eles vêm da névoa, de todo lado). As regiões e as
## ruínas têm a lista própria em main.AREAS/REGIOES e ruinas.RUINAS.
const LOCAIS_DA_TERRA := {
	"sino": {"bruto": "armadura_oca"},
	"bosque": {"rastejante": "besourinho", "bruto": "bruto_pedra"},
	"cinzas": {"bruto": "escorinha"},
	"gelo": {"rastejante": ["rastejante_geada", "ferrao_sal"], "cuspidor": "cuspidor_geada"},
	"charco": {"cuspidor": "sapinho", "rastejante": ["sapinho", "lodinho"]},
}


## O tipo que aparece no lugar de `k` na terra `terra` (o próprio `k` se ela não troca). Quando a
## terra tem mais de um, `i` (a posição na tropa) escolhe, para misturar.
static func do_bioma(k: String, terra: String, i: int = 0) -> String:
	var v = LOCAIS_DA_TERRA.get(terra, {}).get(k, k)
	if v is Array:
		return String(v[i % v.size()])
	return String(v)


static func lista_do_bioma(lista: Array, terra: String) -> Array:
	var out: Array = []
	for i in lista.size():
		out.append(do_bioma(String(lista[i]), terra, i))
	return out


var main
var kind := "enfumado"
## Elemento dele (scripts/elementos.gd): decide que armas batem mais forte ou mais fraco. "" = nenhum.
var elemento := ""
var _eficacia_em := 0
var is_colossus := false
var is_guard := false
## Nasceu de dia (emboscada da Caravana, guardião das ruínas): até anoitecer fica por onde apareceu e não vai
## atacar a vila. De dia só ataca quem já vinha da noite (pedido de 23/12).
var emboscada := false
## Meia largura dos portões da vila (igual à do main; o raio da muralha é main.MURO_RAIO).
const MURO_PORTAO_MEIO := 3.4
var home := Vector3.ZERO
var max_health := 60.0
var health := 60.0
var speed := 3.4
var damage := 8.0
var reach := 1.2
var hit_radius := 0.6
var attack_interval := 1.1
var windup_time := 0.25
var aggro_range := 8.0
## De quem é a carne ou o couro que ele larga (drops.gd): "+1 carne de lobo".
const NOME_DO_BICHO := {"carneiro": "carneiro", "potro": "potro", "lhama": "lhama", "urso_cinza": "urso",
	"lobo": "lobo", "lobo_gelo": "lobo", "lobo_brasa": "lobo", "lobo_musgo": "lobo",
	"javali": "javali", "javali_gelo": "javali", "javali_brasa": "javali", "javali_musgo": "javali",
	"cervo_gelo": "cervo", "cervo_brasa": "cervo", "cervo_musgo": "cervo",
	"lagosta": "lagosta", "lagarto_gola": "lagarto", "ieti": "ieti", "tigre_gelo": "tigre", "jacare_lodo": "jacaré"}

var ember_drop := 1
## Morador de uma terra (perigo.gd): o grau dela, quanto rende o XP, o material a mais e o elemento do golpe que ele usa.
var grau := 0
var xp_vezes := 1.0
var tesouro := ""
var golpe_terra := ""
var _golpe_cd := 3.0
## Veterano: o elemento da aura ("" = não é). Decidido antes de entrar na árvore; vai na foto do coop.
var veterano := ""
## Brasa antes do corte da brasa dos comuns (main.BRASA_COMUNS): o orbe de XP segue o valor cheio.
var xp_brasa := -1
## Animal selvagem: "" (monstro), "foge", "revida" ou "lobo" (caça em bando à noite).
var bicho := ""
## Tempo que um animal que revida fica bravo depois de apanhar.
var bravo_left := 0.0
## Bando solto pelo mapa: enquanto tem jogador por perto, faz a ronda em volta deste ponto em vez de
## ficar parado como o guarda de acampamento (Vector3.INF = não faz ronda).
var ronda := Vector3.INF
const RONDA_RAIO := 9.0

var attack_cd := 0.0
var windup_left := 0.0
## Colosso: quanto ele anda enquanto prepara o golpe (fração da velocidade) e quanto tempo fica plantado.
var passo_preparo := 0.6
var parado_left := 0.0
## De onde veio o último golpe (o corpo tomba para o outro lado).
var ultimo_golpe_de := Vector3.ZERO
## > 0 enquanto leva o golpe da magia profana (hab_arma.gd): se morrer nele, se desintegra nesse tempo (s) em vez de tombar.
var morte_profana := 0.0
var retarget_cd := 0.0
var target: Node3D
var knockback := Vector3.ZERO
## Passo atual (sem o empurrão): chega na velocidade pedida em 1/ARRANCADA s, em vez de sair e parar de uma vez.
var _anda := Vector3.ZERO
const ARRANCADA := 8.0
## Rapidez com que o colosso volta a olhar para onde anda (1/s). Quem tem "giro" no KINDS (rad/s) nunca passa dele, e entra
## na volta aos poucos: seis patas de pedra não acompanham um pião.
const GIRO_COLOSSO := 2.6
var _girando := 0.0
## Depois do golpe o inimigo comum espera o corpo terminar; ao levar dano, freia (fração da velocidade que sobra).
const GOLPE_FIM := 0.3
const DANO_TEMPO := 0.45
const DANO_FOLGA := 0.9  # apanhando sem parar, freia só de novo depois disso
const FREIO_DANO := 0.15
var golpe_fim_left := 0.0
var _preparava := false
var dano_left := 0.0  # sentindo o golpe (reagir); no convidado quem desconta é main._process_convidado
var stuck_time := 0.0
var sidestep_left := 0.0
var sidestep_sign := 1.0
var stun_left := 0.0
var mark_left := 0.0
## Quem deixou o inimigo tonto ("fundidor", "sineiro", "armadilha"...), para os combos.
var tonto_de := ""
## Tempo restante dentro de um círculo de sal da Curandeira.
var no_sal_left := 0.0
## Lentidão (Lança de Sal-Cristal, Afundar do Malho): anda na metade/70% da velocidade.
var lento_left := 0.0
var lento_fator := 1.0
## O que os elementos fizeram nele: queimar, congelar... (estados_elementais.gd; nulo até o primeiro golpe com elemento).
var estados = null
var visual: Node3D
var body_mesh: MeshInstance3D
var base_color := Color(0.2, 0.18, 0.23)
var modelo: Node3D
var acao_left := 0.0
## Estado que muda a figura dele, em toda máquina (scripts/ordem/): vai na foto do coop. 0 = o de sempre.
var modo := 0
## Guarda parado no acampamento (pula a física até alguém chegar).
var _dormindo := false
## Vulto: tempo até poder sumir e reaparecer de novo.
var piscar_cd := 4.0
## Asa-Fuligem: altura do voo e balanço.
const ASA_ALTURA := 2.2
var _asa_t := 0.0
## Quem voa: altura do voo sobre o chão ("voa" em KINDS; 0 = anda).
var voo := 0.0
## Bote (KINDS "bote"): salto ou investida em linha reta para onde o alvo estava no fim do preparo.
const BOTE_VEL := 13.0
const BOTE_DESCANSO := 5.0
var bote := 0.0
var bote_cd := 0.0
var bote_left := 0.0
var _bote_dir := Vector3.ZERO
var _bote_pegou := []


## Folga entre o alto do corpo e a barra de vida (m).
const ACIMA_DA_CABECA := 0.7


func _ready() -> void:
	var k: Dictionary = KINDS[kind]
	is_colossus = bool(k.get("chefe", false))
	if elemento == "":
		elemento = Elementos.do_inimigo(kind)
	voo = ASA_ALTURA if kind == "asa" else float(k.get("voa", 0.0))
	bote = float(k.get("bote", 0.0))
	bote_cd = randf_range(0.0, BOTE_DESCANSO)
	_passo = PassoRelevo.new(self, 2 if is_colossus else 1)
	_vez_longe = get_instance_id() % PASSO_LONGE
	add_to_group("enemies")
	add_to_group("hittable")
	max_health = k["vida"]
	var v: Vector2 = k["vel"]
	speed = randf_range(v.x, v.y)
	damage = k["dano"]
	reach = k["alcance"]
	hit_radius = k["raio"]
	attack_interval = k["intervalo"]
	windup_time = k["preparo"]
	if not is_colossus and float(k["dano"]) > 0.0:
		# aviso do golpe com tempo de ver e rolar (antes, 0,15–0,3 s nos menores)
		windup_time = maxf(windup_time, PREPARO_MIN)
	if is_colossus:
		windup_time = maxf(windup_time, Combate.PREPARO_COLOSSO)
	aggro_range = k["aggro"]
	if not is_colossus:
		# Enfumados ficam na camada 32: os colossos passam por eles e por cima do cenário
		collision_layer = 32
		collision_mask = 1 | 16 | 32 | 64 | 128  # 128: portões (só os Enfumados batem neles)
		max_slides = 3  # chega para um canto; no aperto do portão, os 6 de fábrica só repetem a conta
		if voo > 0.0:
			collision_mask = 0  # voa: passa por cima de muros, portões, árvores e pedras
			_asa_t = randf() * TAU
	base_color = k["cor"]
	ember_drop = k["brasa"]
	bicho = String(k.get("bicho", ""))
	health = max_health
	attack_cd = randf_range(0.0, attack_interval)
	_realcar.call_deferred()

	var s: float = k["escala"] * (Perigo.VETERANO_TAM if veterano != "" else 1.0)
	var shape := CapsuleShape3D.new()
	shape.radius = (0.4 if is_colossus else 0.45) * s
	shape.height = 1.6 * s
	Util.collider(self, shape, Vector3(0, 0.8 * s, 0))

	visual = Node3D.new()
	add_child(visual)
	if veterano != "":
		Inimigos.veterano(self, veterano, s)
	if InimigoTripo.tem(kind):
		# modelos do Tripo (scripts/inimigo_tripo.gd)
		modelo = InimigoTripo.criar(visual, kind, s, windup_time)
		body_mesh = modelo.malha
		if kind == "bruto_elite":
			Inimigos.brasas_de_chefe(visual, s)
		return
	if MODELOS.has(kind):
		var md: Array = MODELOS[kind]
		modelo = Modelos.monstro(visual, md[0], md[1], float(md[2]) * s, float(md[3]), md[4], float(md[5]) if md.size() > 5 else PI)
		body_mesh = Modelos.malha(modelo)
		if kind == "silencio":
			modelo.position.y = 1.45 * float(md[2]) * s / float(md[3])  # o dragão tem os pés abaixo da origem
		elif kind == "bruto_elite":
			Inimigos.brasas_de_chefe(visual, s)
		return
	if kind == "boneco":
		# boneco de palha num poste
		Util.mesh(visual, Util.cyl(0.08, 0.08, 2.0, 8), Color(0.45, 0.32, 0.2), Vector3(0, 1.0, 0))
		body_mesh = Util.mesh(visual, Util.capsule(0.38, 1.0), base_color, Vector3(0, 1.3, 0))
		Util.mesh(visual, Util.sphere(0.26), base_color.lightened(0.1), Vector3(0, 2.05, 0))
		Util.mesh(visual, Util.box(Vector3(1.4, 0.12, 0.12)), Color(0.45, 0.32, 0.2), Vector3(0, 1.55, 0))
		Util.mesh(visual, Util.cyl(0.32, 0.32, 0.05, 16), Color(0.85, 0.25, 0.15), Vector3(0, 1.35, -0.4), 0.5).rotation.x = PI / 2.0
		return
	body_mesh = Util.mesh(visual, Util.capsule(0.45 * s, 1.6 * s), base_color, Vector3(0, 0.8 * s, 0))
	var ember := Color(1.0, 0.42, 0.1)
	Util.mesh(visual, Util.sphere(0.08 * s), ember, Vector3(-0.15 * s, 1.25 * s, -0.38 * s), 5.0)
	Util.mesh(visual, Util.sphere(0.08 * s), ember, Vector3(0.15 * s, 1.25 * s, -0.38 * s), 5.0)
	if is_colossus:
		return  # o visual dos colossos é montado em boss.gd
	match kind:
		"rastejante":
			visual.rotation.x = -0.35
			for side in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(0.6, 0.08, 0.08)), base_color, Vector3(0.35 * side, 0.3, 0))
		"cuspidor":
			# bolsa de brasa inchada na garganta
			Util.mesh(visual, Util.sphere(0.32), Color(0.9, 0.35, 0.15), Vector3(0, 1.0, -0.35), 2.0)
		"pavio":
			# humano encapuzado com um apagador de vela na mão
			Util.mesh(visual, Util.cyl(0.0, 0.5, 0.7, 8), Color(0.25, 0.22, 0.2), Vector3(0, 1.75, 0))
			Util.mesh(visual, Util.box(Vector3(0.08, 0.08, 1.0)), Color(0.4, 0.4, 0.42), Vector3(0.4, 1.0, -0.4))
		"bruto":
			for side in [-1.0, 1.0]:
				Util.mesh(visual, Util.box(Vector3(0.45, 1.1, 0.45)), base_color, Vector3(0.95 * side, 1.1, 0))
			Util.mesh(visual, Util.box(Vector3(1.4, 0.3, 0.9)), Color(0.35, 0.3, 0.28), Vector3(0, 2.1, 0))
		_:
			var wisp := Util.mesh(visual, Util.sphere(0.3), Color(0.35, 0.35, 0.4), Vector3(0, 1.7, 0.15))
			wisp.scale = Vector3(1.0, 0.6, 1.0)


var _vida_vista := -1.0


## A barrinha aparece quando a vida cai (vale no anfitrião e no convidado, que recebe a vida pela rede).
func _process(delta: float) -> void:
	if _vida_vista >= 0.0 and health < _vida_vista - 0.01 and health > 0.0:
		_mostrar_barra()
	_vida_vista = health
	if _de_onde_dura > 0.0:
		_deslizar(delta)
	_tempo_barra(delta)


func _physics_process(delta: float) -> void:
	# longe de todos ninguém vê o passo: anda um em cada PASSO_LONGE, com o tempo somado
	if not _perto_de_alguem:
		_tempo_longe += delta
		_vez_longe = (_vez_longe + 1) % PASSO_LONGE
		if _vez_longe != 0:
			return
		delta = _tempo_longe
	elif not is_colossus and _espera_a_vez(delta):
		return
	else:
		delta += _tempo_junto
		_tempo_junto = 0.0
	_tempo_longe = 0.0
	if main != null and main.relevo != null and not main.masmorra.dentro(global_position) and Vector2(global_position.x, global_position.z).length() < main.MAPA_RAIO - 0.5:
		var h_chao: float = main.altura(global_position)
		if global_position.y < h_chao - 0.4:
			global_position.y = h_chao + 0.1
			velocity.y = 0.0
	if estados != null:
		estados.passo(delta)
		if health <= 0.0:
			return
	if queima_left > 0.0:
		_queimar(delta)
		if health <= 0.0:
			return
	if kind == "boneco":
		# se recompõe sozinho depois de um tempo sem apanhar
		retarget_cd -= delta
		if retarget_cd <= 0.0:
			health = max_health
		return
	no_sal_left -= delta
	lento_left -= delta
	if voo > 0.0:
		_asa_t += delta
		velocity.y = (_chao() + voo + sin(_asa_t * 3.0) * 0.3 - global_position.y) * 4.0
	elif _passo.pisando:
		velocity.y = 0.0
	elif is_on_floor():
		velocity.y = -0.5
	else:
		velocity.y -= GRAVITY * delta
	if kind == "vulto":
		_piscar(delta)

	if stun_left > 0.0:
		stun_left -= delta
		# tonto: as pernas param e o balanço vai sumindo, em vez de voltar de uma vez
		visual.rotation.z = sin(stun_left * 30.0) * 0.12 * clampf(stun_left / 0.35, 0.0, 1.0)
		_anda = Vector3.ZERO
		Modelos.tocar_monstro(modelo, "parado")
		velocity.x = knockback.x
		velocity.z = knockback.z
		knockback = knockback.move_toward(Vector3.ZERO, 25.0 * delta)
		_mover(delta)
		if stun_left <= 0.0:
			visual.rotation.z = 0.0
		return

	if mark_left > 0.0:
		mark_left -= delta

	retarget_cd -= delta
	bravo_left -= delta
	if retarget_cd <= 0.0 or not _alive(target):
		retarget_cd = 0.5
		_perto_de_alguem = _ha_jogador_perto()
		var antes = target
		target = _pick_target()
		if target != antes and target != null and target.is_in_group("players") and not _desafiar():
			rugir()

	attack_cd -= delta
	var move := Vector3.ZERO
	# guarda parado no acampamento, sem ninguém por perto: não precisa de física (poupa a CPU)
	if is_guard and bicho == "" and not _alive(target) and windup_left <= 0.0 and knockback == Vector3.ZERO and health >= max_health:
		var em_casa := global_position - home
		em_casa.y = 0.0
		# longe de todos ele anda sem física (_mover) e is_on_floor() nunca fica verdadeiro: sem isso o
		# guarda longe nunca dormia
		if em_casa.length() <= 1.5 and ronda != Vector3.INF and _perto_de_alguem and randf() < delta * 0.22:
			_novo_ponto_da_ronda()
		elif em_casa.length() <= 1.5 and (_passo.no_chao() or not _perto_de_alguem):
			if not _dormindo:
				_dormindo = true
				Modelos.tocar_monstro(modelo, "parado")
			return
	_dormindo = false
	bote_cd -= delta
	if bote_left > 0.0:
		_no_bote(delta)
		return
	if golpe_terra != "":
		_tentar_golpe_da_terra(delta)

	if windup_left > 0.0:
		windup_left -= delta
		if windup_left <= 0.0:
			_strike()
		# o colosso não para para bater: segue andando (mais devagar) enquanto prepara o golpe
		if is_colossus:
			move = _passo_no_preparo()
	elif _alive(target):
		var onde: Vector3 = target.global_position
		var eh_portao: bool = "portao" in target and target.portao
		if eh_portao:
			onde = target.ponto_de_ataque(global_position)
		var caminho := onde if is_colossus or is_guard or eh_portao or voo > 0.0 else _rota(onde)
		if not is_colossus and voo <= 0.0:
			caminho = _subida(caminho)
		var to := caminho - global_position
		to.y = 0.0
		var dist := to.length()
		var target_radius: float = target.hit_radius
		if bote > 0.0 and bote_cd <= 0.0 and attack_cd <= 0.0 and caminho == onde and target.is_in_group("players") \
				and dist < bote and dist > reach + target_radius + 0.8:
			attack_cd = attack_interval
			bote_cd = BOTE_DESCANSO
			windup_left = windup_time
			_telegraph()
		elif caminho != onde:
			move = to.normalized() * speed * (lento_fator if lento_left > 0.0 else 1.0)
		elif dist > reach + target_radius:
			move = to.normalized() * speed * (lento_fator if lento_left > 0.0 else 1.0)
		elif attack_cd <= 0.0:
			attack_cd = attack_interval
			windup_left = windup_time
			_telegraph()
		if dist > 0.05:
			var quer := Util.yaw_for(to.normalized())
			if is_colossus:
				# pesado: vira devagar e só anda para onde já está olhando, em vez de deslizar de lado. Quem crava as patas
				# no chão (KINDS "giro") pode sair de lado, como caranguejo.
				var olha := cos(wrapf(quer - visual.rotation.y, -PI, PI))
				move *= smoothstep(-0.7, 0.45, olha) if KINDS[kind].has("giro") else smoothstep(-0.1, 0.75, olha)
				if parado_left > 0.0:
					_girando = 0.0
				elif KINDS[kind].has("giro"):
					var ate := float(KINDS[kind]["giro"])
					var falta := angle_difference(visual.rotation.y, quer)
					_girando = move_toward(_girando, clampf(falta * GIRO_COLOSSO, -ate, ate), ate * 4.0 * delta)
					visual.rotation.y += _girando * delta
				else:
					visual.rotation.y = lerp_angle(visual.rotation.y, quer, 1.0 - exp(-GIRO_COLOSSO * delta))
			else:
				visual.rotation.y = lerp_angle(visual.rotation.y, quer, 10.0 * delta)
	elif bicho != "" and _perigo() != Vector3.INF:
		# foge de quem chega perto (ou, ferido, de quem o caça)
		var fuga := global_position - _perigo()
		fuga.y = 0.0
		if fuga.length() > 0.01:
			move = fuga.normalized() * speed * 1.4
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(fuga.normalized()), 8.0 * delta)
	elif bicho != "" and Util.flat_dist(global_position, home) < 1.5 and randf() < delta * 0.15:
		# pasta: muda de lugar devagar em volta do ponto de origem
		var a := randf() * TAU
		home = get_meta("origem", home) + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 8.0)
		home.y = main.altura(home) if main != null and main.relevo != null else home.y
	elif is_guard:
		# volta para o acampamento
		var back := _para_casa() - global_position
		back.y = 0.0
		if back.length() > 1.5:
			move = back.normalized() * speed * (0.7 if ronda == Vector3.INF or back.length() > RONDA_RAIO * 2.0 else 0.4)
			visual.rotation.y = lerp_angle(visual.rotation.y, Util.yaw_for(back.normalized()), 6.0 * delta)
		elif health < max_health:
			health = minf(max_health, health + 10.0 * delta)

	if not is_guard and bicho == "" and not is_colossus and voo <= 0.0:
		_soltar_preso(delta, move != Vector3.ZERO)
	if sidestep_left > 0.0:
		sidestep_left -= delta
		move = move.rotated(Vector3.UP, sidestep_sign * 1.2)

	if parado_left > 0.0:
		parado_left -= delta
		_rugindo = _rugindo and parado_left > 0.0
		move = Vector3.ZERO
	# freia enquanto o golpe termina e enquanto sente o dano: sem isso o corpo deslizava no meio da animação
	dano_left -= delta
	golpe_fim_left -= delta
	if _preparava and windup_left <= 0.0:
		golpe_fim_left = GOLPE_FIM
	_preparava = windup_left > 0.0
	if not is_colossus:  # o colosso bate andando
		if golpe_fim_left > 0.0:
			move = Vector3.ZERO
		elif dano_left > 0.0:
			move *= FREIO_DANO
	_anda = _anda.move_toward(move, maxf(speed, 1.0) * ARRANCADA * delta)
	velocity.x = _anda.x + knockback.x
	velocity.z = _anda.z + knockback.z
	knockback = knockback.move_toward(Vector3.ZERO, 25.0 * delta)
	_mover(delta)
	acao_left -= delta
	if acao_left <= 0.0:
		Modelos.tocar_monstro(modelo, "andar" if move.length() > 0.1 else "parado")

	# desvia de árvores e pedras quando fica preso
	var real := _andou
	real.y = 0.0
	if _perto_de_alguem and move.length() > 0.1 and real.length() < speed * 0.25 and sidestep_left <= 0.0:
		stuck_time += delta
		if stuck_time > 0.4:
			stuck_time = 0.0
			sidestep_left = 0.7
			sidestep_sign = 1.0 if randf() < 0.5 else -1.0
	else:
		stuck_time = 0.0

	if global_position.y < _chao() - 14.0 and not (main != null and main.masmorra.dentro(global_position)):
		_remove()


## Veteranos e grandes das terras distantes: de tempos em tempos plantam os pés e soltam o golpe da terra (golpes_terra.gd).
func _tentar_golpe_da_terra(delta: float) -> void:
	_golpe_cd -= delta
	if _golpe_cd > 0.0 or windup_left > 0.0 or parado_left > 0.0 or not _alive(target) or not target.is_in_group("players"):
		return
	var planta: float = main.golpes_terra.usar(self, target)
	if planta <= 0.0:
		_golpe_cd = 0.4  # longe demais ou é a vez de outro
		return
	_golpe_cd = randf_range(main.golpes_terra.DESCANSO[0], main.golpes_terra.DESCANSO[1])
	parado_left = maxf(parado_left, planta)
	attack_cd = maxf(attack_cd, planta + 0.3)
	acao_left = maxf(acao_left, planta)
	gesto_da_terra(planta)
	if Rede.host():
		Rede.a_todos(&"efeito", ["gesto_terra", global_position, [get_instance_id(), planta]])


## O corpo no golpe da terra, aqui e nos convidados (impactos.gd): quem sabe rugir ruge; os outros batem no chão.
func gesto_da_terra(tempo: float) -> void:
	Combate.brilho_preparo(body_mesh, tempo * 0.7, 0.35, Elementos.cor(golpe_terra if golpe_terra != "" else veterano))
	var tw := create_tween()
	tw.tween_interval(tempo)
	tw.tween_callback(func() -> void:
		if windup_left <= 0.0:
			Combate.apagar_preparo(body_mesh))
	if veterano == "" and modelo != null and modelo.has_method("especial") and modelo.especial("rugido", tempo, tempo * 0.85):
		Fx.play_em(voz(), global_position + Vector3(0, 1.6, 0), 1.0, 0.05, 0.62)
	else:
		Modelos.tocar_monstro(modelo, "atacar")
		rugir()


## Salto/investida em andamento: segue reto, fere uma vez cada jogador que encostar e para no obstáculo.
func _no_bote(delta: float) -> void:
	bote_left -= delta
	velocity.x = _bote_dir.x * BOTE_VEL
	velocity.z = _bote_dir.z * BOTE_VEL
	_mover(delta)
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p in _bote_pegou:
			continue
		if Util.flat_dist(p.global_position, global_position) < hit_radius + float(p.hit_radius) + 0.3 and absf(p.global_position.y - global_position.y) < 3.0:
			_bote_pegou.append(p)
			p.take_damage(damage, self)
			_deixar_lento(p)
	var real := get_real_velocity()
	if voo <= 0.0 and is_on_wall() and Vector2(real.x, real.z).length() < BOTE_VEL * 0.3:
		bote_left = 0.0
	if bote_left <= 0.0:
		_anda = Vector3.ZERO
		golpe_fim_left = GOLPE_FIM


## Próximo ponto da ronda do bando: perto da origem e em chão firme (nada de mar, lago ou paredão).
func _novo_ponto_da_ronda() -> void:
	for i in 4:
		var a := randf() * TAU
		var p := ronda + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, RONDA_RAIO)
		if main != null and main.relevo != null:
			if main.relevo.no_mar(p, 1.0) or main.em_lago(p, 1.0) or main.relevo.inclinacao(p) > 0.4:
				continue
			p.y = main.altura(p)
			if absf(p.y - ronda.y) > 3.0:
				continue
		home = p
		return


## Animais: os que fogem nunca atacam; os que revidam só depois de apanhar; os lobos caçam à noite.
func _alvo_do_bicho() -> Node3D:
	var bravo: bool = bravo_left > 0.0 or (bicho == "lobo" and main != null and main.is_night)
	if bicho == "lobo" and not bravo:
		return _presa()
	if bicho == "foge" or not bravo:
		return null
	var best: Node3D = null
	var best_d := 16.0 if bravo_left > 0.0 else aggro_range
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if p.dead or Util.flat_dist(p.global_position, home) > LEASH + 10.0:
			continue
		var d := Util.flat_dist(p.global_position, global_position)
		if d < best_d:
			best_d = d
			best = p
	return best


## Lobo de dia: persegue um carneiro ou uma lhama por perto. Cansa depois de CACA_TEMPO e, se alcança,
## dá uma mordida e se dá por satisfeito (a mordida nunca mata: o rebanho é dos jogadores).
const CACA_RAIO := 20.0
const CACA_TEMPO := 11.0
var _fome_em := 0.0
var _caca_ate := 0.0


func _presa() -> Node3D:
	var agora := Time.get_ticks_msec() / 1000.0
	if main == null or not _perto_de_alguem or agora < _fome_em:
		return null
	if _alive(target) and "bicho" in target and target.bicho == "foge":
		if agora > _caca_ate or Util.flat_dist(global_position, home) > CACA_RAIO + LEASH:
			_saciar(randf_range(14.0, 24.0))
			return null
		return target
	var best: Node3D = null
	var best_d := CACA_RAIO
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not e.kind in ["carneiro", "lhama"] or not _alive(e) or e.health < e.max_health * 0.5:
			continue
		var d := Util.flat_dist(e.global_position, global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		_caca_ate = agora + CACA_TEMPO
	return best


func _saciar(tempo: float) -> void:
	_fome_em = Time.get_ticks_msec() / 1000.0 + tempo
	target = null


## O animal levou a mordida de um lobo.
func mordido(de: Node3D) -> void:
	health = maxf(health - 8.0, max_health * 0.3)
	Util.flash(body_mesh, base_color)
	Inimigos.pelo(main, global_position + Vector3(0, 0.8, 0), base_color)
	var sai := global_position - de.global_position
	sai.y = 0.0
	knockback = sai.normalized() * 6.0
	_balir(true)


var _balido_em := 0.0
func _balir(ja: bool = false) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if kind != "carneiro" or (agora < _balido_em and not ja):
		return
	_balido_em = agora + randf_range(3.0, 6.0)
	Fx.play_em("carneiro", global_position + Vector3(0, 0.8, 0), -6.0, 0.12)


## De quem um animal que foge está fugindo (Vector3.INF se de ninguém).
func _perigo() -> Vector3:
	if bicho != "foge" and not (bicho != "" and health < max_health * 0.3):
		return Vector3.INF
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < 9.0:
			return p.global_position
	if bicho == "foge" and _perto_de_alguem:
		for g in main.guards if main != null else []:
			var l = g["no"]
			if g["tipo"] == "lobo" and is_instance_valid(l) and l.target != null and Util.flat_dist(l.global_position, global_position) < 9.0:
				_balir()
				return l.global_position
	return Vector3.INF


func _alive(t) -> bool:
	return t != null and is_instance_valid(t) and float(t.health) > 0.0


func _pick_target() -> Node3D:
	if bicho != "":
		return _alvo_do_bicho()
	var best: Node3D = null
	var best_d := aggro_range
	if main != null and main.tempo != null and not main.is_night:
		best_d *= main.tempo.aggro()  # na neblina eles enxergam pouco
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if p.dead:
			continue
		if is_guard and Util.flat_dist(p.global_position, home) > LEASH:
			continue
		var d := Util.flat_dist(p.global_position, global_position)
		if d < best_d:
			best_d = d
			best = p
	# Caravana do Sal: os Enfumados vão atrás do Tobias durante a escolta
	if best == null and not is_guard and main != null and main.caravana != null and main.caravana.a_caminho():
		var tob = main.tobias
		if Util.flat_dist(tob.global_position, global_position) < aggro_range + 8.0:
			return tob
	if best != null and kind == "asa":
		return best
	if best != null and not is_guard:
		return _portao_no_caminho(best.global_position, best)
	if emboscada and main != null and main.is_night:
		emboscada = false  # anoiteceu: vai com os outros
	if best != null or is_guard or emboscada:
		return best
	# Ordem do Pavio Apagado: vai direto apagar as torres
	if kind == "pavio":
		best_d = INF
		for s in get_tree().get_nodes_in_group("structures"):
			if s.kind == "torre" and s.extinguished_left <= 0.0 and not s.brasa_fria:
				var d: float = Util.flat_dist(s.global_position, global_position)
				if d < best_d:
					best_d = d
					best = s
		if best != null:
			return best
	# torres no caminho (os monstros não batem nos muros, só nas torres e nos portões)
	best_d = 2.5
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind != "torre" or float(s.health) <= 0.0:
			continue
		var d: float = Util.flat_dist(s.global_position, global_position) - float(s.hit_radius)
		if d < best_d:
			best_d = d
			best = s
	if best != null:
		return best
	if is_instance_valid(main.bell):
		if kind == "asa":
			return main.bell
		return _portao_no_caminho(main.bell.global_position, main.bell)
	return null


## Anfitrião: passa para o estado `n` (os convidados recebem pela foto e chamam mostrar_modo).
func mudar_modo(n: int) -> void:
	if n != modo:
		var antes := modo
		modo = n
		mostrar_modo(antes)


## A figura acompanha o `modo` (`antes`: o de que ele vem). Só visual: roda em cada máquina.
func mostrar_modo(_antes: int) -> void:
	pass


## Torres e vigias não veem quem anda escondido (o Pavio, da torre; o Sabotador, dos dois).
func escondido() -> bool:
	return false


## Vulto: quando a presa está a meia distância, some numa nuvem e reaparece atrás dela.
func _piscar(delta: float) -> void:
	piscar_cd -= delta
	if piscar_cd > 0.0 or stun_left > 0.0 or not _alive(target) or not target.is_in_group("players"):
		return
	var d := Util.flat_dist(target.global_position, global_position)
	if d < 3.5 or d > 14.0:
		return
	piscar_cd = randf_range(5.5, 7.5)
	var frente: Vector3 = target.facing if "facing" in target else Vector3.FORWARD
	frente.y = 0.0
	if frente.length() < 0.1:
		frente = Vector3.FORWARD
	var destino: Vector3 = target.global_position - frente.normalized() * 1.9
	destino.y = global_position.y
	if main != null and (main.em_lago(destino, 0.5) or _dentro_da_vila(destino) != _dentro_da_vila(global_position)):
		return
	desenhar_piscar(global_position, destino)
	if Rede.host():
		Rede.a_todos(&"efeito", ["piscar", global_position, [destino]])
	global_position = destino
	velocity = Vector3.ZERO
	attack_cd = minf(attack_cd, 0.35)


static func desenhar_piscar(de: Vector3, ate: Vector3) -> void:
	Inimigos.pisca(Fx._scene(), de, ate)
	Fx.play_em("sombra", ate, -4.0)


## Muro (trecho da muralha ou muro erguido pelos jogadores): os monstros não batem neles.
func _so_muro(n) -> bool:
	if n.is_in_group("muralha"):
		return not n.portao
	return n.is_in_group("structures") and n.kind == "muro"


## Altura do chão debaixo de mim (0 sem o mapa).
func _chao() -> float:
	return main.altura(global_position) if main != null and main.has_method("altura") else 0.0


## A vila fica no alto do penhasco: quem está embaixo e quer chegar lá em cima (ou o contrário)
## vai primeiro até a rampa (ou a passarela) mais perto e sobe por ela.
## Longe de todos os jogadores, o monstro anda sem física (segue o relevo pela altura da grade):
## move_and_slide no chão de relevo custa caro, e bichos e guardas longe não precisam dele.
const LONGE_SEM_FISICA := 70.0
var _perto_de_alguem := true
const PASSO_LONGE := 4
var _vez_longe := 0
var _tempo_longe := 0.0
## Perto dos jogadores e da vila: física com o chão lido da grade (scripts/passo_relevo.gd).
var _passo: PassoRelevo


func _ha_jogador_perto() -> bool:
	if main == null or is_colossus or kind == "asa":  # a Asa vem à vila: sempre por inteiro
		return true
	if main.masmorra != null and main.masmorra.dentro(global_position):
		return true
	# perto da vila sempre com física: muralha, portões e torres precisam segurar
	if Vector2(global_position.x, global_position.z).length() < main.MURO_RAIO + 30.0:
		return true
	for p in get_tree().get_nodes_in_group("players"):
		if Util.flat_dist(p.global_position, global_position) < LONGE_SEM_FISICA:
			return true
	return false


## Bando grande (o aperto da noite no portão ou no sino): cada monstro anda um passo em cada RODIZIO, com o tempo somado, e os
## vizinhos se revezam. O passo da física é a conta mais cara do ataque: com 60 Enfumados ele tomava 10 dos 16 ms de cada
## passo e, com o quadro atrasado, a Godot repetia tudo até 8 vezes por quadro (9 FPS na noite 9, 29/12). Por isso também
## ninguém anda duas vezes no mesmo quadro da tela. A velocidade, os tempos e o dano não mudam: só quantas vezes a conta é
## feita. Quem está no bote, levando tranco ou é colosso anda sempre por inteiro.
const RODIZIO := 2
const RODIZIO_PRESO := 3  # empurrando os da frente sem sair do lugar, ou fora da tela
const BANDO := 14  # até tantos andando perto, todo mundo anda por inteiro
const MULTIDAO := 55  # a cada tantos no bando, um passo a mais de espera: a conta para de crescer com a multidão
const JUNTO_MAX := 0.1  # s: num quadro muito lento, anda de novo para não atravessar nada de um salto
static var rodizio := true  # os testes desligam, para comparar
static var _bando := 0
static var _bando_conta := 0
static var _bando_quadro := -1
var _tempo_junto := 0.0
var _quadro_andou := -1
var _de_onde := Vector3.ZERO  # quanto o desenho ainda está atrás do corpo
var _de_onde_t := 0.0
var _de_onde_dura := 0.0
var _modelo_pos := Vector3.INF


## Verdadeiro no passo em que este monstro espera a vez dele (o tempo fica somado para o próximo).
func _espera_a_vez(delta: float) -> bool:
	var agora := Engine.get_physics_frames()
	if agora != _bando_quadro:
		_bando_quadro = agora
		_bando = _bando_conta
		Vista.bando = _bando if rodizio else 0
		_bando_conta = 0
	if not _dormindo:
		_bando_conta += 1
	if not rodizio or _bando <= BANDO or bote_left > 0.0 or knockback != Vector3.ZERO or main == null:
		return false
	var cada := RODIZIO + _bando / MULTIDAO
	if stuck_time > 0.0 or (modelo != null and modelo.get("_na_tela") == false):
		cada += RODIZIO_PRESO - RODIZIO
	var junto := _tempo_junto + delta
	if junto < JUNTO_MAX and ((agora + _vez_longe) % cada != 0 and junto < delta * (cada - 0.5) or _quadro_andou == Engine.get_process_frames()):
		_tempo_junto = junto
		return true
	_quadro_andou = Engine.get_process_frames()
	return false


## Entre um passo e outro do rodízio o desenho desliza até o corpo, em vez de andar aos pulinhos.
func _deslizar(delta: float) -> void:
	_de_onde_t += delta
	var falta := 1.0 - _de_onde_t / _de_onde_dura
	if falta <= 0.0:
		_de_onde_dura = 0.0
		modelo.position = _modelo_pos
		return
	modelo.position = _modelo_pos + visual.basis.inverse() * (_de_onde * falta)


func _mover(delta: float) -> void:
	if (_perto_de_alguem and _solto_left <= 0.0) or main == null or main.relevo == null:
		var passo_fis := get_physics_process_delta_time()
		var vezes := delta / passo_fis if delta > passo_fis * 1.5 and _perto_de_alguem and not is_colossus else 1.0
		var antes := global_position
		velocity *= vezes  # a física conta um passo só: o tempo somado entra na velocidade
		if voo > 0.0:
			move_and_slide()
		else:
			_passo.andar(main)
		velocity /= vezes
		_andou = get_real_velocity() / vezes
		if vezes > 1.0 and modelo != null and modelo.get("_na_tela") != false:
			if _modelo_pos == Vector3.INF:
				_modelo_pos = modelo.position
			_de_onde = antes - global_position
			_de_onde_t = 0.0
			_de_onde_dura = delta
			modelo.position = _modelo_pos + visual.basis.inverse() * _de_onde
		return
	_andou = Vector3.ZERO
	var passo := Vector3(velocity.x, 0.0, velocity.z) * delta
	var novo := global_position + passo
	# não entra no mar nem nos lagos andando sem física
	if voo <= 0.0 and (main.relevo.no_mar(novo, 0.5) or main.em_lago(novo, 0.5)):
		velocity = Vector3.ZERO
		return
	novo.y = main.altura(novo) + 0.05 + voo
	global_position = novo


## Preso num barranco, na beira de um lago ou do lado de fora do muro da passarela: quem anda PRESO_TEMPO segundos
## seguidos e quase não sai do lugar anda mais PRESO_SOLTO sem física, seguindo o relevo; e, se não há jogador por
## perto para ver, volta ao pé da rampa. Sem isso um ou dois de cada noite nunca chegavam, e agora o ataque só
## acaba quando o último cai.
const PRESO_TEMPO := 5.0
const PRESO_ANDOU := 2.5
const PRESO_SOLTO := 1.6
## Na frente do portão, até esta distância (m além da muralha) e entre os muros da passarela (meia largura dela),
## quem está parado está na fila para bater.
const FILA_LONGE := 18.0
const FILA_LADO := 2.8
var _solto_left := 0.0
var _andou := Vector3.ZERO  # a velocidade de verdade no último passo
var _marca := Vector3.INF
var _marca_t := 0.0


func _soltar_preso(delta: float, andando: bool) -> void:
	_solto_left -= delta
	_marca_t += delta
	if andando and _marca_t < PRESO_TEMPO:
		return
	var parou := andando and Util.flat_dist(global_position, _marca) < PRESO_ANDOU
	_marca_t = 0.0
	_marca = global_position
	if not parou or target.is_in_group("players") or _na_fila() or main == null or main.relevo == null:
		return
	if main.masmorra != null and main.masmorra.dentro(global_position):
		return  # na Fenda e nas Arenas não há relevo para seguir: solto, ele subia para a superfície
	if _perto_de_alguem:
		_solto_left = PRESO_SOLTO
	else:
		global_position = main.pe_de_rampa(global_position)


func _na_fila() -> bool:
	if not ("portao" in target and target.portao):
		return false
	var d: Vector3 = global_position - target.global_position
	return d.dot(target.dir) < FILA_LONGE and absf(d.dot(target.dir.cross(Vector3.UP))) < FILA_LADO


## Por onde o guarda volta para casa (nas Fendas Profundas há abismo no meio: bicho_fundo.gd).
func _para_casa() -> Vector3:
	return home


func _subida(dest: Vector3) -> Vector3:
	if main == null or main.relevo == null or (main.masmorra != null and main.masmorra.dentro(global_position)):
		return dest
	var eu_alto: bool = main.relevo.no_alto(global_position)
	if eu_alto == main.relevo.no_alto(dest):
		return dest
	var melhor = null
	var melhor_d := INF
	for r in main.relevo.rampas:
		var d := Util.flat_dist(global_position, r["pe"] if not eu_alto else r["topo"])
		# perto da reta da rampa conta como já estar nela
		var a := Vector2(r["topo"].x, r["topo"].z)
		var b := Vector2(r["pe"].x, r["pe"].z)
		var q := Vector2(global_position.x, global_position.z)
		var ab := b - a
		var meio := a + ab * clampf((q - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		if q.distance_to(meio) < 3.0:
			# a passarela tem 6 m de largura e barranco dos lados: segue pelo meio dela, porque quem ia rente
			# à beira enroscava no degrau e não subia mais
			var p := meio + ((b if eu_alto else a) - meio).limit_length(5.0) + (q - meio).limit_length(1.4)
			return Vector3(p.x, dest.y, p.y)
		d += Util.flat_dist(dest, r["topo"] if not eu_alto else r["pe"]) * 0.5
		if d < melhor_d:
			melhor_d = d
			melhor = r
	if melhor == null:
		return dest
	return melhor["pe"] if not eu_alto else melhor["topo"]


func _dentro_da_vila(p: Vector3) -> bool:
	return Vector2(p.x, p.z).length() < main.MURO_RAIO


## Se `alvo` está do outro lado da muralha, o portão mais perto (de pé) vira o alvo.
func _portao_no_caminho(onde: Vector3, alvo: Node3D) -> Node3D:
	if main == null or (main.masmorra != null and main.masmorra.dentro(global_position)):
		return alvo
	if _dentro_da_vila(global_position) == _dentro_da_vila(onde):
		return alvo
	var g = _portao_perto()
	# portão aberto: passa direto (os Enfumados entram); fechado: bate nele
	if g != null and not g.caido() and g.get("aberto") != true:
		return g
	return alvo


func _portao_perto():
	var melhor = null
	var melhor_d := INF
	for g in get_tree().get_nodes_in_group("portoes"):
		var d := Util.flat_dist(g.global_position, global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = g
	return melhor


## Para onde andar para chegar em `dest`: se a muralha está no meio, passa pelo portão mais perto
## (primeiro até a frente dele, do meu lado; depois atravessa).
func _rota(dest: Vector3) -> Vector3:
	if main == null or (main.masmorra != null and main.masmorra.dentro(global_position)):
		return dest
	var eu_dentro := _dentro_da_vila(global_position)
	if eu_dentro == _dentro_da_vila(dest):
		return dest if eu_dentro else _volta_da_mureta(dest)
	var g = _portao_perto()
	if g == null:
		return dest
	var dir: Vector3 = g.dir
	var lado := dir.cross(Vector3.UP).normalized()
	var lateral := absf(global_position.dot(lado))
	var radial := Vector2(global_position.x, global_position.z).length()
	var sinal := -1.0 if eu_dentro else 1.0
	# alinhado com o vão (na portaria desabada ele é bem mais largo) e perto da muralha: atravessa
	var meio: float = g.LIVRE - 1.2 if g.desabado else MURO_PORTAO_MEIO * 0.7
	if lateral < meio and absf(radial - main.MURO_RAIO) < 4.0 and global_position.dot(dir) > 0.0:
		return dir * (main.MURO_RAIO - 3.0 * sinal)
	return dir * (main.MURO_RAIO + 3.0 * sinal)


## O jogador passou para o outro lado do muro baixo da estrada: por cima dele só o golpe alcança; para chegar lá, pelo vão ao
## lado do portão (vila_arte.pelo_vao).
func _volta_da_mureta(dest: Vector3) -> Vector3:
	if main.vila_arte == null or main.relevo == null or Util.flat_dist(global_position, dest) <= reach + float(target.hit_radius):
		return dest
	if not main.relevo.no_alto(global_position) or not main.relevo.no_alto(dest):
		return dest
	return main.vila_arte.pelo_vao(global_position, dest)


## A portaria desabou na minha frente: espero o entulho assentar antes de entrar. Cada um no seu tempo, para o
## bando não sair todo junto.
func esperar_queda(tempo: float) -> void:
	parado_left = maxf(parado_left, tempo * randf_range(0.75, 1.2))
	retarget_cd = 0.0
	if randf() < 0.4:
		rugir()


## Os colossos têm os golpes deles: ver _telegraph e _strike em boss.gd.
## Quanto o colosso anda enquanto prepara o golpe.
func _passo_no_preparo() -> Vector3:
	if not _alive(target):
		return Vector3.ZERO
	var rumo: Vector3 = target.global_position - global_position
	rumo.y = 0.0
	return rumo.normalized() * speed * passo_preparo if rumo.length() > reach + float(target.hit_radius) else Vector3.ZERO


func _telegraph() -> void:
	acao_left = windup_time + 0.4
	mostrar_preparo()


var _tw_preparo: Tween

## O gesto e o brilho que avisam o golpe (o convidado chama pela foto, main._aplicar_inimigos).
func mostrar_preparo() -> void:
	Modelos.tocar_monstro(modelo, "atacar")
	Combate.brilho_preparo(body_mesh, windup_time, 0.35)
	Inimigos.prepara(self, windup_time)
	if not (modelo != null and modelo.has_method("animado") and modelo.animado()):
		# só quem não tem animação de golpe se encolhe; pedra e casco não amassam
		_tw_preparo = visual.create_tween()
		_tw_preparo.tween_property(visual, "scale", Vector3(1.15, 0.85, 1.15), windup_time)


func _strike() -> void:
	Combate.apagar_preparo(body_mesh)
	var tw := visual.create_tween()
	tw.tween_property(visual, "scale", Vector3.ONE, 0.08)
	if kind == "cuspidor" or KINDS[kind].has("cuspe"):
		if _alive(target):
			_spit(_ate_onde_cospe(target))
		return
	if bote > 0.0 and _alive(target) and target.is_in_group("players"):
		var ate: Vector3 = target.global_position - global_position
		ate.y = 0.0
		if ate.length() > reach + float(target.hit_radius) + 0.6:
			_bote_dir = ate.normalized()
			_bote_pegou.clear()
			bote_left = minf(ate.length() + 1.0, bote + 1.0) / BOTE_VEL
			visual.rotation.y = Util.yaw_for(_bote_dir)
			return
	Inimigos.garra(self)
	var lunge := visual.position + Vector3(0, 0, -0.4).rotated(Vector3.UP, visual.rotation.y)
	tw.parallel().tween_property(visual, "position", lunge, 0.06)
	tw.tween_property(visual, "position", Vector3.ZERO, 0.12)
	if _alive(target):
		var onde: Vector3 = target.global_position
		if "portao" in target and target.portao:
			onde = target.ponto_de_ataque(global_position)
		var d: float = Util.flat_dist(onde, global_position) - float(target.hit_radius)
		if d < reach + 0.6 and absf(onde.y - global_position.y) < Util.ANDAR:
			Inimigos.pegou(self, onde, d)
			if Rede.host():
				Rede.a_todos(&"efeito", ["pegou", onde, [get_instance_id(), d]])
			if kind == "pavio" and "extinguished_left" in target and target.kind == "torre":
				target.extinguish(15.0)
				retarget_cd = 0.0
			elif bicho == "lobo" and target.has_method("mordido"):
				target.mordido(self)
				_saciar(randf_range(35.0, 60.0))
			else:
				target.take_damage(damage, self)
				_deixar_lento(target)


## Golpe de quem prende (raiz, ferrão de sal, geada, lodo): o jogador anda mais devagar por um tempo.
## Roda no anfitrião; slow_left vai na fotografia do jogador para o convidado.
func _deixar_lento(n) -> void:
	var s := float(KINDS[kind].get("lento", 0.0))
	if s > 0.0 and n != null and is_instance_valid(n) and n.is_in_group("players") and "slow_left" in n:
		n.slow_left = maxf(float(n.slow_left), s)


## O `kind` que vai para os efeitos (VfxColossos, impactos). A variante elemental do colosso vai junto (boss.gd).
func kind_fx() -> String:
	return kind


## Cospe uma bola de brasa em arco; fere quem estiver perto do ponto de queda.
## Quanto o alvo pode ter recuado durante o preparo e ainda assim o cuspe ir até ele.
const FOLGA_DO_CUSPE := 4.0

## Onde o cuspe cai. O alvo pode mudar no meio do preparo: ele mirava no portão, o vigia abriu para sair e o alvo passou a
## ser o Sino, a 30 m. Fora do alcance, a bola cai no fim dele.
func _ate_onde_cospe(alvo: Node3D) -> Vector3:
	var de := global_position
	var ate := alvo.global_position
	var maximo := reach + float(alvo.hit_radius) + FOLGA_DO_CUSPE
	return de.lerp(ate, minf(1.0, maximo / maxf(Util.flat_dist(de, ate), 0.01)))


func _spit(at: Vector3) -> void:
	var from := global_position + Vector3(0, 1.1, 0)
	var land := at + Vector3(0, 0.3, 0)
	var cor: Color = KINDS[kind].get("cuspe", Color(1.0, 0.45, 0.15))
	desenhar_cuspe(main, from, land, cor, _spit_land.bind(land, damage, float(KINDS[kind].get("lento", 0.0))))
	if Rede.host():
		Rede.a_todos(&"efeito", ["cuspe", from, [land, cor]])


## A bola em arco, com rastro e som, em cada máquina. Ela mesma estoura no chão e some, mesmo que quem cuspiu já tenha
## morrido. `ao_cair`: o dano (só no anfitrião).
static func desenhar_cuspe(raiz: Node, from: Vector3, land: Vector3, cor: Color, ao_cair := Callable()) -> void:
	Fx.play_em("cuspe", from, 0.0)
	Inimigos.cuspe(raiz, from, land, cor, ao_cair)


func _spit_land(land: Vector3, dmg: float, lento: float = 0.0) -> void:
	for group in ["players", "village"]:
		for n in Util.no_andar(land, get_tree().get_nodes_in_group(group)):
			var d: float = Util.flat_dist(n.global_position, land) - float(n.hit_radius)
			if d < 1.2 and float(n.health) > 0.0 and not _so_muro(n):
				n.take_damage(dmg, self if n.is_in_group("players") else null)
				if lento > 0.0 and n.is_in_group("players") and "slow_left" in n:
					n.slow_left = maxf(float(n.slow_left), lento)


## Fogo (torres, pulso do sino, Martelo-Brasa). Só importa para alguns colossos.
func lentidao(seconds: float, fator: float = 0.7) -> void:
	lento_fator = minf(fator, lento_fator) if lento_left > 0.0 else fator
	lento_left = maxf(lento_left, seconds)


## Vida por segundo do fogo que a arma, a torre ou o sino deixa. É pouco: a queimadura forte é a da medida de fogo
## (estados_elementais.gd). Quem é de fogo não queima.
const QUEIMA_PASSIVA := 3.0
var queima_left := 0.0
var _queima_tique := 0.0
var _queima_de: WeakRef = null


## `de`: o jogador que pôs fogo (o abate conta para ele).
func burn(seconds: float, de = null) -> void:
	if health <= 0.0 or elemento == "fogo":
		return
	if queima_left <= 0.0:
		_queima_tique = 1.0
	queima_left = maxf(queima_left, seconds)
	_queima_de = weakref(de) if de != null else _queima_de


func _queimar(delta: float) -> void:
	queima_left -= delta
	_queima_tique -= delta
	if _queima_tique <= 0.0:
		_queima_tique += 1.0
		var de = _queima_de.get_ref() if _queima_de != null else null
		arder(QUEIMA_PASSIVA, de if health <= QUEIMA_PASSIVA else null)
	if queima_left <= 0.0:
		_queima_de = null


## Quanto da vida dele o fogo já levou: vai na foto, para o convidado não confundir a queimadura com um golpe.
var ardido := 0.0
var _ardendo := false

## Queimadura: leva a vida e mostra o número, sem o freio, o tranco e o impacto da arma de quem está por perto.
func arder(dano: float, de: Node3D = null) -> void:
	var antes := health
	_ardendo = true
	take_hit(dano, de, Elementos.NEUTRO)
	_ardendo = false
	ardido += maxf(0.0, antes - maxf(health, 0.0))


func mostrar_ardor(dano: float) -> void:
	Fx.numero(global_position + Vector3(0, 3.0 if is_colossus else 1.0, 0), dano)


## Atordoa o Enfumado (o colosso sofre só metade do tempo).
func stun(seconds: float, origem: String = "") -> void:
	if health <= 0.0:
		return
	tonto_de = origem
	bote_left = 0.0
	var t := seconds * (0.5 if is_colossus else 1.0)
	stun_left = maxf(stun_left, t)
	if not is_colossus:
		Inimigos.tonto(self, stun_left)
		if Rede.host() and stun_left >= Inimigos.TONTO_MINIMO:
			Rede.a_todos(&"efeito", ["tonto", global_position, [get_instance_id(), stun_left]])
	windup_left = 0.0
	if _rugindo:
		_rugindo = false
		parado_left = 0.0
		modelo.largar_gesto("rugido")
	visual.position = Vector3.ZERO
	_fim_do_preparo()


## Tonto ou interrompido no preparo: o corpo volta ao tamanho, o brilho apaga e o gesto do golpe para onde está.
func _fim_do_preparo() -> void:
	if _tw_preparo != null and _tw_preparo.is_valid():
		_tw_preparo.kill()
	visual.scale = Vector3.ONE
	Combate.apagar_preparo(body_mesh)
	if not is_colossus and acao_left > 0.0:
		acao_left = 0.0
		if modelo != null and modelo.has_method("largar_gesto"):
			modelo.largar_gesto("atacar")
		Modelos.tocar_monstro(modelo, "parado")


## Colosso ou chefe (chefinho da noite, guardiões e os grandes de cada terra).
func eh_chefe() -> bool:
	return is_colossus or (kind != "boneco" and float(KINDS[kind]["vida"]) >= 400.0)


## Marca o alvo (Batedor, Caçador e Tenaz): ele leva +50% de dano enquanto durar. O alvo riscado nos pés aparece em toda a sala.
func mark(seconds: float) -> void:
	mark_left = seconds
	main.PlayerScript.HabArma.visual(main, ["alvo", global_position, maxf(1.0, hit_radius * 1.4), Color(1.0, 0.85, 0.3), seconds], true)


## Combo entre ofícios que o golpe de `oficio` dispara agora ("" = nenhum).
func combo_para(oficio: String) -> String:
	for id in Game.COMBOS:
		var c: Dictionary = Game.COMBOS[id]
		if c["quem"] != oficio:
			continue
		var ok := false
		match String(c["estado"]):
			"tonto_armadilha":
				ok = stun_left > 0.0 and tonto_de in ["armadilha", "laco"]
			"tonto":
				ok = stun_left > 0.0 and tonto_de != oficio and tonto_de in ["fundidor", "sineiro", "baluarte", "mago"]
			"marcado":
				ok = mark_left > 0.0
			"sal":
				ok = no_sal_left > 0.0
		if ok:
			return id
	return ""


func _aplicar_combo(id: String, from: Node3D) -> float:
	var c: Dictionary = Game.COMBOS[id]
	Fx.float_text(global_position + Vector3(0, 1.6, 0), "Combo: %s!" % c["nome"], Color(1.0, 0.85, 0.3))
	Fx.play("habilidade", -4.0)
	Game.add("brasa", Game.COMBO_BRASA)
	if main != null:
		main.combos_feitos += 1
	match id:
		"sal_na_ferida":
			from.receber_cura(12.0)
		"badalada":
			Util.ring(main, global_position, Color(1.0, 0.75, 0.3), 4.0)
			for e in get_tree().get_nodes_in_group("enemies"):
				if e != self and Util.flat_dist(e.global_position, global_position) < 4.0:
					e.take_hit(20.0, null)
		"rasteira":
			stun(1.2)
		"contraponto":
			for p in get_tree().get_nodes_in_group("players"):
				if not p.dead and Util.flat_dist(p.global_position, from.global_position) < 6.0:
					p.receber_cura(6.0)
	return float(c["mult"])


const PREPARO_MIN := 0.42
const BARRA_SHADER = preload("res://scripts/barra_vida.gdshader")
## Barrinha de vida (aparece ao levar dano e some depois de um tempo sem apanhar).
var _barra: MeshInstance3D
var _barra_t := 0.0
var _selos: Array[Sprite3D] = []


## Casco do clarão do acerto (os colossos têm casco mais grosso) e as malhas que o recebem. Parado não há contorno: o
## estilo pictórico não usa linha de desenho animado.
var _contorno: ShaderMaterial
var _contornadas: Array = []
var _clarao_tw: Tween


## Clarão do acerto: 0,15 s de luz em volta do corpo, um quadro quase branco e depois a cor do elemento, afinando.
func _clarao(forte: bool, el: String = "") -> void:
	if _contorno == null:
		return
	if _clarao_tw != null and _clarao_tw.is_valid():
		_clarao_tw.kill()
	var esp := (0.05 if is_colossus else 0.022) * (2.6 if forte else 1.9)
	var quente := Color(1.0, 0.93, 0.75)
	var viva := quente
	_por_contorno(_contorno)
	if el != "":
		var pal := Elementos.paleta(el)
		quente = pal["nucleo"]
		viva = pal["energia"]
		VfxCortes.contorno(visual, pal, 0.15, 1.0 if forte else 0.65)
	_contorno.set_shader_parameter("cor", quente)
	_contorno.set_shader_parameter("espessura", esp)
	# o Tween é do corpo e nada nele chama este nó: no golpe que mata o inimigo sai do mundo na hora, e quem apaga o clarão é o
	# corpo que ficou caindo
	var casco := _contorno
	var malhas := _contornadas
	_clarao_tw = visual.create_tween()
	_clarao_tw.tween_interval(0.05 if forte else 0.035)
	_clarao_tw.tween_callback(casco.set_shader_parameter.bind("cor", viva))
	_clarao_tw.tween_method(func(k: float): casco.set_shader_parameter("espessura", k), esp, 0.004, 0.11)
	_clarao_tw.tween_callback(func():
		for mi in malhas:
			if is_instance_valid(mi) and mi.material_overlay == casco:
				mi.material_overlay = null)


## O contorno só fica nas malhas enquanto o clarão aparece. Parado ele tinha espessura zero, não se via, e mesmo assim
## fazia cada inimigo ser desenhado duas vezes, na tela e na sombra.
func _por_contorno(material: ShaderMaterial) -> void:
	for mi in _contornadas:
		if is_instance_valid(mi) and (mi.material_overlay == null or mi.material_overlay == _contorno):
			mi.material_overlay = material


func _realcar() -> void:
	if visual == null or not is_inside_tree() or kind == "boneco":
		return
	_contorno = Util.realcar(visual, Color(1.0, 0.93, 0.75), 0.0)
	for mi in visual.find_children("*", "MeshInstance3D", true, false):
		if mi.material_overlay == _contorno:
			_contornadas.append(mi)
	_por_contorno(null)


## Até onde o corpo dele sobe, em metros: a barra de vida e a caveira do veterano ficam logo acima, no lobo e no Bruto.
func altura_do_corpo() -> float:
	var s: float = float(KINDS[kind]["escala"]) * (Perigo.VETERANO_TAM if veterano != "" else 1.0)
	return s * (float(InimigoTripo.dados(kind)["altura"]) if InimigoTripo.tem(kind) else 1.7)


func _mostrar_barra() -> void:
	if is_colossus or kind == "boneco" or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return  # colossos têm a barra grande da HUD (e sem tela não há o que desenhar)
	if _barra == null:
		_barra = MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 0.13)
		_barra.mesh = q
		var m := ShaderMaterial.new()
		m.shader = BARRA_SHADER
		_barra.material_override = m
		_barra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_barra)
		var s: float = KINDS[kind]["escala"]
		_barra.position = Vector3(0, altura_do_corpo() + ACIMA_DA_CABECA, 0)
		_barra.scale = Vector3.ONE * clampf(0.7 + 0.25 * s, 0.8, 1.4)
		# do lado da vida, o elemento dele, que diz que arma usar; no chefe, o rosto, com o elemento num selo
		if kind in Elementos.CHEFES:
			_por_selo(Elementos.icone_da_vida(kind, elemento), 0.42, Vector2(-0.7, 0.0))
			_por_selo(Elementos.selo_da_vida(kind, elemento), 0.24, Vector2(-0.88, -0.13))
		else:
			_por_selo(Elementos.icone_da_vida(kind, elemento), 0.3, Vector2(-0.647, 0.0))
	_barra.visible = true
	(_barra.material_override as ShaderMaterial).set_shader_parameter("cheio", clampf(health / maxf(max_health, 1.0), 0.0, 1.0))
	(_barra.material_override as ShaderMaterial).set_shader_parameter("alfa", 1.0)
	_barra_t = 3.5


## O rosto do chefe é grande, para a barra do alto: encolhido aqui sem mipmaps (que a arte da interface não tem), ele chuvisca.
static var _rostos := {}
static func _icone_3d(nome: String) -> Texture2D:
	var t: Texture2D = load("res://assets/interface/icones/%s.png" % nome)
	if t.get_width() <= 64:
		return t
	if not _rostos.has(nome):
		var im := t.get_image()
		im.generate_mipmaps()
		_rostos[nome] = ImageTexture.create_from_image(im)
	return _rostos[nome]


## Ícone redondo preso à barrinha: `lado` e `onde` em larguras da barra, a partir do meio dela.
func _por_selo(nome: String, lado: float, onde: Vector2) -> void:
	if nome == "":
		return
	var s := Sprite3D.new()
	s.texture = _icone_3d(nome)
	s.pixel_size = lado / s.texture.get_width()
	s.offset = onde / s.pixel_size
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	s.no_depth_test = true
	s.render_priority = 2 + _selos.size()
	_barra.add_child(s)
	_selos.append(s)


func _tempo_barra(delta: float) -> void:
	if _barra == null or not _barra.visible:
		return
	_barra_t -= delta
	(_barra.material_override as ShaderMaterial).set_shader_parameter("cheio", clampf(health / maxf(max_health, 1.0), 0.0, 1.0))
	if _barra_t < 0.5:
		(_barra.material_override as ShaderMaterial).set_shader_parameter("alfa", maxf(_barra_t / 0.5, 0.0))
	for s in _selos:
		s.modulate.a = clampf(_barra_t / 0.5, 0.0, 1.0)
	if _barra_t <= 0.0 or health <= 0.0:
		_barra.visible = false


## `el`: elemento do golpe, quando não é o da arma na mão de quem bateu (torre = "fogo", habilidade com elemento próprio).
func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	if health <= 0.0:
		return
	el = Elementos.do_golpe(from, el)
	amount *= Elementos.mult(el, elemento)
	if from != null and is_instance_valid(from) and from.is_in_group("players") and "oficio" in from:
		var combo := combo_para(from.oficio)
		if combo != "":
			amount *= _aplicar_combo(combo, from)
	if mark_left > 0.0:
		amount *= 1.5
	if estados != null:
		amount *= estados.leva()
	# bestiário com a dica liberada: quem conhece o inimigo bate mais forte
	if main != null and main.bestiario != null and from != null and is_instance_valid(from) and from.is_in_group("players"):
		amount *= main.bestiario.bonus_dano(kind)
	# árvore de habilidades e Caçador: mais dano em chefes, marcados e presos ou tontos
	var de_jogador: bool = from != null and is_instance_valid(from) and from.is_in_group("players") and from.has_method("bonus_no_alvo")
	if de_jogador:
		amount *= from.bonus_no_alvo(self)
	if kind == "boneco":
		health = maxf(1.0, health - amount)
		EstadosElementais.bateu(self, el, amount, from)
		retarget_cd = 3.0
		Util.flash(body_mesh, base_color)
		Fx.float_text(global_position + Vector3(0, 2.4, 0), "%d" % int(round(amount)), Elementos.cor(el) if el != "" else Color(1.0, 0.85, 0.5))
		return
	if main != null and main.diario != null and from != null and is_instance_valid(from):
		main.diario.anotar(from, "dano", minf(amount, health))
		if health - amount <= 0.0:
			main.diario.anotar(from, "abates", 1)
	health -= amount
	if health <= 0.0 and de_jogador and bicho == "":
		from.derrubou(self, el)
	if from != null and is_instance_valid(from):
		ultimo_golpe_de = from.global_position
	Util.flash(body_mesh, base_color)
	Inimigos.fere(self, from.global_position if from != null and is_instance_valid(from) else global_position, el)
	reagir(amount, from.global_position if from != null and is_instance_valid(from) else global_position, amount >= 60.0, el)
	_interromper_preparo(from, amount)
	if from != null and is_instance_valid(from) and not is_colossus:
		var away := global_position - from.global_position
		away.y = 0.0
		if away.length() > 0.01:
			knockback = away.normalized() * (4.0 if kind in Combate.PESADOS else 8.0)
		if "health" in from and not (is_guard and from.is_in_group("village")):
			target = from
			if not _desafiou and health > 0.0 and from.is_in_group("players"):
				_desafiar()  # puxado de longe antes de ver alguém: ruge agora, e não no meio da luta
			retarget_cd = 1.5
			if bicho == "revida" or bicho == "lobo":
				bravo_left = 8.0
				retarget_cd = 0.0
	if health <= 0.0:
		_die()
	else:
		EstadosElementais.bateu(self, el, amount, from)


## Jogador que está em "de" (quem bateu), para o impacto saber a arma. Nulo se foi torre, vigia ou magia.
func _jogador_em(de: Vector3):
	var melhor = null
	var md := 1.5
	for p in get_tree().get_nodes_in_group("players"):
		var d: float = Util.flat_dist(p.global_position, de)
		if d < md and "weapon_id" in p:
			md = d
			melhor = p
	return melhor


## Reação ao golpe: tomba para trás, pausa a animação um instante, faíscas e o número do dano, na cor do elemento
## `el` (maior quando ele é forte contra este inimigo, apagado quando este resiste).
## Roda no anfitrião (no take_hit) e no convidado (quando a vida cai na foto; lá o elemento sai da arma de quem está perto).
var _reacao_tw: Tween
func reagir(dano: float, de: Vector3, forte: bool = false, el: String = "?") -> void:
	if not is_inside_tree() or visual == null:
		return
	if _ardendo:
		mostrar_ardor(dano)
		return
	var alto := 3.0 if is_colossus else 1.0
	# só golpe corpo a corpo (habilidades em área e a magia do cetro têm o efeito delas)
	var quem = _jogador_em(de) if Util.flat_dist(global_position, de) < 4.5 + float(hit_radius) else null
	if el == "?":
		el = Elementos.do_golpe(quem)
	var rel := Elementos.relacao(el, elemento)
	Fx.numero(global_position + Vector3(0, alto, 0), dano, forte, rel, Elementos.cor(el), _nota_eficacia(rel))
	if quem != null:
		# impacto pela arma de quem bateu (vfx_impacto.gd): estrela, risco ou anel, faíscas, lascas e poeira
		VfxImpacto.golpe(main if main != null else get_parent(), global_position + Vector3(0, 0.9 * alto, 0), de,
				global_position, quem.arma_dos_golpes(), forte, kind in Combate.PESADOS or is_colossus, 1.6 if is_colossus else 1.0, el)
	else:
		Fx.faiscas(global_position + Vector3(0, 0.9 * alto, 0), de, Color(1.0, 0.8, 0.45) if el == "" else Elementos.paleta(el)["energia"], forte)
	if not is_colossus and dano_left < DANO_TEMPO - DANO_FOLGA:
		dano_left = DANO_TEMPO
	if modelo != null and modelo.has_method("acao"):
		modelo.acao("dano" if dano_left > 0.0 else "dano_andando")
	_clarao(forte, el)
	if is_colossus:
		return  # sem a pausa do acerto: ela prendia as pernas e atrasava o golpe dele em relação ao dano
	Fx.pausa_acerto([modelo], 0.1 if forte else 0.06)
	if _reacao_tw != null and _reacao_tw.is_valid():
		_reacao_tw.kill()
	visual.rotation.x = 0.0
	_reacao_tw = visual.create_tween()
	_reacao_tw.tween_property(visual, "rotation:x", -0.35 if forte else -0.2, 0.05)
	_reacao_tw.tween_property(visual, "rotation:x", 0.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## "Eficaz!" ou "Resistiu" junto do número, no máximo a cada 2,5 s por inimigo ("" = só o número).
func _nota_eficacia(rel: int) -> String:
	var agora := Time.get_ticks_msec()
	if rel == 0 or agora < _eficacia_em:
		return ""
	_eficacia_em = agora + 2500
	return "Eficaz!" if rel > 0 else "Resistiu"


## Grunhido do monstro (com intervalo, para não virar barulho). Toca para todos pela posição.
var _rugido_cd := 0.0
func rugir() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora < _rugido_cd:
		return
	_rugido_cd = agora + randf_range(4.0, 7.0)
	if is_colossus:
		Fx.play_colosso(voz(), global_position + Vector3(0, 9, 0), -2.0, 0.08, 0.85)
	else:
		Fx.play_em(voz(), global_position + Vector3(0, 1, 0), -6.0, 0.12)


## Chefe humanoide que vê o primeiro jogador: planta os pés e ruge para ele antes de vir (clipe "rugido" no modelo:
## tools/gesto_nos_brutos.py). Só para o primeiro (visto, ou que acertou de longe), e nunca com ele já em cima. Os colossos
## têm o deles (boss.gd).
const DESAFIO := 1.5
const DESAFIO_FIRME := DESAFIO * 0.85  # até aqui os pés ficam plantados; daí ele já sai andando, com o fim do clipe ou não
const DESAFIO_PERTO := 3.5
var _desafiou := false
## Está parado por causa do rugido: a tontura corta (stun).
var _rugindo := false


func _desafiar() -> bool:
	if _desafiou:
		return false
	_desafiou = true
	if is_colossus or windup_left > 0.0 or stun_left > 0.0 or not mostrar_desafio(Util.flat_dist(target.global_position, global_position)):
		return false
	_rugindo = true
	parado_left = maxf(parado_left, DESAFIO_FIRME)
	attack_cd = maxf(attack_cd, DESAFIO)
	if main != null and Rede.host():
		Rede.a_todos(&"efeito", ["chefe_ruge", global_position, [get_instance_id()]])
	return true


## O gesto e a voz, aqui e nos convidados (impactos.gd). false se o modelo não tiver o clipe ou se o alvo estiver perto demais.
func mostrar_desafio(dist: float = INF) -> bool:
	if dist < DESAFIO_PERTO or modelo == null or not modelo.has_method("especial") or not modelo.especial("rugido", DESAFIO, DESAFIO_FIRME):
		return false
	_rugido_cd = Time.get_ticks_msec() / 1000.0 + randf_range(4.0, 7.0)
	var boca := global_position + Vector3(0, 1.6, 0)
	var tw := create_tween()  # a boca abre um instante depois de ele recolher os braços
	tw.tween_interval(DESAFIO * 0.17)
	tw.tween_callback(func() -> void:
		Fx.play_em(voz(), boca, 3.0, 0.05, 0.62)
		Fx.play_em(voz(), boca, -3.0, 0.05, 0.45)
		if main != null and is_instance_valid(main.player) and Util.flat_dist(main.player.global_position, boca) < 14.0:
			Fx.shake(0.22))
	return true


func voz() -> String:
	if is_colossus:
		return kind + "_voz" if Fx.gravados.has(kind + "_voz") else "colosso"
	match kind:
		"bruto", "bruto_elite", "capitao", "escoria", "besouro_raiz", "escorinha", "armadura_oca", "bruto_pedra", \
		"ente_gelo", "ente_brasa", "ente_musgo", "vulcao", "besouro_gelo", "besouro_brasa", "besouro_musgo", "casco_coral", \
		"golem_minerio", "tatu_rocha", "ieti", "jacare_lodo", "abafador":
			return "bruto"
		"sapo_badalo", "sapinho", "peixe_homem", "fungo_gelo", "fungo_musgo", "planta_boca", "salamandra":
			return "lodo"
		"cuspidor", "cuspidor_geada":
			return "lodo"
		"pavio", "brumeiro", "espantalho", "marujo_sal", "sabotador", "portador_cinza":
			return "sombra"
	return "monstro"


## Golpe que interrompe a preparação do ataque: os leves param com qualquer acerto de jogador,
## os pesados só com golpe forte (carregado ou de 60+); colossos nunca.
func _interromper_preparo(from: Node3D, amount: float) -> void:
	if windup_left <= 0.0 or is_colossus or health <= 0.0:
		return
	if from == null or not is_instance_valid(from) or not from.is_in_group("players"):
		return
	var pesado := kind in Combate.PESADOS
	if pesado and amount < 60.0:
		return
	if not pesado and not (kind in Combate.LEVES):
		return
	# golpe fraco não corta o preparo (senão o grupo inteiro nunca consegue bater): precisa de ~1/3 da vida
	if not pesado and amount < max_health * 0.33:
		return
	windup_left = 0.0
	attack_cd = maxf(attack_cd, attack_interval * 0.6)
	_fim_do_preparo()
	if modelo != null and modelo.has_method("acao"):
		modelo.acao("dano")
	Fx.float_text(global_position + Vector3(0, 1.8 * (1.6 if pesado else 1.0), 0), "Interrompido!", Color(0.75, 0.9, 1.0))


func _die() -> void:
	if not is_colossus:  # o colosso tem a morte dele (vfx_golpes/<colosso>.gd, `morre`)
		Fx.play_em(voz(), global_position + Vector3(0, 1, 0), -2.0, 0.1, 0.8)
	var no_chao: bool = main != null and main.drops != null and not Rede.cliente()
	if no_chao and tesouro != "":
		Perigo.premio(main, self)
	var drop: Dictionary = KINDS[kind].get("drop", {})
	if not drop.is_empty():
		# animais: o material também fica no chão até alguém pegar (sem orbe extra)
		for k in drop:
			if no_chao and not is_colossus:
				main.drops.largar(k, int(drop[k]), global_position, String(NOME_DO_BICHO.get(kind, "")))
			else:
				Game.add(k, int(drop[k]))
		if not no_chao:
			Fx.float_text(global_position + Vector3(0, 0.5, 0), "+%s" % Game.cost_str(drop), Color(1.0, 0.85, 0.6))
	if ember_drop <= 0:
		if no_chao and not drop.is_empty():
			main.drops.largar("xp", int(4 * xp_vezes), global_position)
		elif no_chao and xp_brasa > 0:
			main.drops.largar("xp", int((4 + 2 * xp_brasa) * xp_vezes), global_position)
		Inimigos.fim(self)
		_remove()
		return
	if not is_colossus and no_chao:
		# a brasa e o orbe de XP ficam no chão até alguém pegar (ver drops.gd)
		main.drops.inimigo_caiu(global_position, ember_drop, int((4 + 2 * (xp_brasa if xp_brasa > 0 else ember_drop)) * xp_vezes))
	else:
		Game.add("brasa", ember_drop)
		Fx.float_text(global_position, "+%d brasa" % ember_drop, Color(1.0, 0.65, 0.3))
	if not is_colossus:  # o colosso tem o som e a poeira da morte dele (VfxColossos.morte)
		Fx.play("morte")
		Inimigos.fim(self)
	_remove()


func _remove() -> void:
	if not is_in_group("enemies"):
		return
	remove_from_group("enemies")
	remove_from_group("hittable")
	died.emit(self)
	if health <= 0.0 and kind != "boneco":
		if Rede.host():
			main.anotar_morte(get_instance_id())
		if morte_profana > 0.0 and not is_colossus:
			MagiaProfana.desintegrar(visual, morte_profana)
		elif is_colossus:
			# colosso: cada um cai e se desfaz do seu jeito (o convidado faz o mesmo em main._aplicar_inimigos)
			VfxColossos.morte(visual, kind_fx(), main)
		else:
			Combate.cadaver(visual, ultimo_golpe_de, is_colossus, main.altura(global_position) if main != null and voo > 0.0 else INF)
			Inimigos.desfaz(self)
	queue_free()
