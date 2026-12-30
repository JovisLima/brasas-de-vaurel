## Os golpes de cada colosso: o que ele faz, quando pode, onde pega, quanto dói e qual clipe toca.
## Quem escolhe e executa é scripts/luta_colosso.gd; o visual de cada um fica em scripts/vfx_golpes/<colosso>.gd; os
## clipes saem de tools/blender/golpes_colossos.py (o `bate` daqui é o mesmo de lá) e o desenho de cada golpe está em
## docs/vfx/colossos/conceito.md. Para um golpe novo: clipe, linha aqui, e as funções prepara_/acerta_ no visual.
extends RefCounted

const Util = preload("res://scripts/util.gd")

## Forma de uma zona de dano:
##   RODA: círculo de raio `a` (`b` = raio livre no meio). Com `vel`, um anel que abre de `b` até `a`.
##   LINHA: faixa de comprimento `a`, meia largura `b` no começo e `c` no fim (0 = igual). Com `vel`, a frente corre.
##   CONE: fatia de raio `a`, meio ângulo `b` (rad), raio livre `c`. Com `vel`, a frente corre do centro para fora.
enum { RODA, LINHA, CONE }
## Lugar de cada número de uma zona pronta (PackedFloat32Array: é ela que viaja pela rede).
enum { FORMA, X, Z, ANG, A, B, CC, T, VEL, DANO }
## Grossura da frente que corre (m): quem estiver nesta faixa atrás dela leva o golpe.
const FRENTE := 2.0

## Cada golpe:
##   clipe, lados (tem _d e _e), bate/quadros/solta (quadros a 30 por segundo: pancada, fim do clipe, quando volta a andar)
##   anda: fração da velocidade enquanto prepara (0 = plantado; os que andam têm a versão _p, sem sair do lugar)
##   de/ate: distância do alvo, da beira dele ao centro do colosso, na hora da pancada
##   cd: descanso só deste golpe (s; na fúria × 0,68) · peso: chance no sorteio (1) · fase: só a partir desta
##   grande: assim que pode, passa na frente do sorteio (com alguém entre de e ate)
##   vila: serve contra portão, torre e Sino · torce: até quanto o tronco vira (rad) · antecipa: s de mira adiantada
##   troca: nas variantes de elemento, dá lugar ao golpe do elemento (golpes_elementais.gd)
##   segue: golpe que emenda neste, com o outro lado, assim que o corpo solta (de `segue_fase` em diante) · corrente: só
##     sai emendado, nunca no sorteio
##   zonas: onde pega, medido de onde ele vai estar na pancada. `frente` e `lado` em metros (lado + = direita dele, na
##     versão _d; na _e espelha), `ang` rad a mais, `t` s depois da pancada, `em`: "vitima" (a partir de onde ela está) ou
##     "cada" (uma por jogador até `ate`; `frente` e `lado` a
##     partir dele). `no_ritmo` (no golpe): os `t` são do clipe e encurtam na fúria. `um_so` (no golpe): cada jogador leva só uma das zonas. Dano: `dano` é fração do dano do colosso; `fixo`, o valor (na fúria × 1,25);
##     0 = só marca um lugar, não pega ninguém.
##   poca: Vector2(raio, segundos) da poça de lodo que cada zona deixa (atrasa quem pisa: mud.gd)
const KITS := {
	"eco": {
		# o chão devolve a pancada: a mesma cratera, menor, brota sozinha mais à frente
		"soco": {"clipe": "soco", "lados": true, "bate": 30, "quadros": 52, "solta": 43, "anda": 1.0, "de": 2.6, "ate": 7.8, "vila": true,
			"segue": "rasteira", "segue_fase": 2, "zonas": [{"forma": RODA, "frente": 5.2, "lado": -0.35, "a": 2.5, "dano": 1.4},
				{"forma": RODA, "frente": 8.7, "lado": -0.35, "a": 1.8, "t": 0.7, "dano": 0.4}]},
		# ara a terra de um lado ao outro
		"rasteira": {"clipe": "varrer", "lados": true, "bate": 32, "quadros": 58, "solta": 45, "anda": 1.0, "de": 0.0, "ate": 7.4, "vila": true,
			"zonas": [{"forma": CONE, "frente": 0.0, "a": 7.4, "b": 1.05, "c": 1.4, "dano": 1.2}]},
		# o pisão manda uma fileira de lâminas de rocha pelo chão
		"fissura": {"clipe": "pisar", "lados": true, "bate": 30, "quadros": 50, "solta": 41, "anda": 1.0, "de": 1.5, "ate": 13.0, "cd": 4.5, "vila": true,
			"antecipa": 0.35, "zonas": [{"forma": LINHA, "frente": 2.2, "lado": 0.0, "a": 13.0, "b": 1.1, "c": 1.7, "vel": 20.0, "dano": 1.1}]},
		# as palmas empurram três paredes de ar e poeira
		"palmas": {"clipe": "palmas", "bate": 35, "quadros": 64, "solta": 50, "anda": 0.0, "de": 3.0, "ate": 16.0, "cd": 15.0, "peso": 1.4, "troca": true,
			"antecipa": 0.4, "zonas": [{"forma": CONE, "frente": 1.0, "a": 17.0, "b": 0.3, "c": 2.5, "vel": 26.0, "dano": 1.0}]},
		# arranca um bloco do chão e joga por cima da cabeça
		"pedregulho": {"clipe": "arremessar", "bate": 47, "quadros": 82, "solta": 62, "anda": 0.0, "de": 9.0, "ate": 30.0, "cd": 8.0, "troca": true,
			"antecipa": 1.1, "zonas": [{"forma": RODA, "em": "vitima", "a": 3.2, "t": 0.85, "fixo": 40.0}]},
		# puxa o ar por 2,6 s e solta: golpe nas costas durante a carga devolve o rugido (boss.gd, _interromper_eco)
		"rugido": {"clipe": "rugido", "bate": 78, "quadros": 112, "solta": 98, "anda": 0.0, "de": 0.0, "ate": 21.5, "cd": 19.0, "grande": true, "torce": 0.0,
			"zonas": [{"forma": RODA, "a": 15.5, "b": 1.0, "vel": 34.0, "fixo": 36.0}]},
		# fúria: bate no peito três vezes e crava os punhos no chão (boss._interromper)
		"furia": {"clipe": "furia", "bate": 60, "quadros": 98, "solta": 82, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
	"sentinela": {
		# de baixo para cima: uma coluna de cantaria brota onde o punho passou, balança e desaba
		"gancho": {"clipe": "gancho", "lados": true, "bate": 27, "quadros": 54, "solta": 44, "anda": 1.0, "de": 2.2, "ate": 7.4, "vila": true,
			"segue": "dois_punhos", "segue_fase": 2, "zonas": [{"forma": RODA, "frente": 4.8, "lado": -0.4, "a": 2.5, "dano": 1.3}]},
		# os dois punhos levantam a calçada em fila, e as lajes tombam como dominó
		"dois_punhos": {"clipe": "dois_punhos", "lados": true, "bate": 32, "quadros": 58, "solta": 46, "anda": 1.0, "de": 1.5, "ate": 10.0, "cd": 3.0, "vila": true,
			"antecipa": 0.2, "zonas": [{"forma": LINHA, "frente": 3.4, "a": 7.4, "b": 1.35, "c": 1.6, "vel": 17.0, "dano": 1.35}]},
		# três pisões de parada militar, um pé de cada vez
		"marcha": {"clipe": "marcha", "lados": true, "bate": 22, "quadros": 40, "solta": 25, "anda": 1.0, "de": 0.0, "ate": 6.0, "cd": 7.0, "peso": 1.3, "vila": true,
			"segue": "marcha_2", "zonas": [{"forma": RODA, "frente": 2.4, "lado": -0.25, "a": 3.7, "dano": 0.55}]},
		"marcha_2": {"clipe": "marcha_segue", "lados": true, "bate": 20, "quadros": 38, "solta": 23, "anda": 1.0, "de": 0.0, "ate": 6.0, "corrente": true,
			"segue": "marcha_3", "zonas": [{"forma": RODA, "frente": 2.4, "lado": -0.25, "a": 3.7, "dano": 0.55}]},
		"marcha_3": {"clipe": "marcha_segue", "lados": true, "bate": 20, "quadros": 38, "solta": 30, "anda": 1.0, "de": 0.0, "ate": 6.0, "corrente": true,
			"zonas": [{"forma": RODA, "frente": 2.4, "lado": -0.25, "a": 4.6, "dano": 0.7}]},
		# bate no próprio peito, que é um sino: o som varre tudo, menos as costas dele
		"badalada": {"clipe": "badalada", "bate": 40, "quadros": 88, "solta": 62, "anda": 0.0, "de": 0.0, "ate": 9.5, "cd": 13.0, "peso": 1.6,
			"zonas": [{"forma": CONE, "a": 10.5, "b": 2.62, "c": 1.0, "vel": 24.0, "dano": 1.4}]},
		# ergue com as mãos uma fileira de pilares, do meio para as pontas
		"muralha": {"clipe": "muralha", "bate": 34, "quadros": 72, "solta": 50, "anda": 0.0, "de": 5.0, "ate": 15.0, "cd": 9.0, "peso": 1.3, "antecipa": 0.5, "um_so": true,
			"zonas": [{"forma": LINHA, "em": "vitima", "ang": PI * 0.5, "a": 6.6, "b": 1.1, "vel": 26.0, "dano": 1.25},
				{"forma": LINHA, "em": "vitima", "ang": -PI * 0.5, "a": 6.6, "b": 1.1, "vel": 26.0, "dano": 1.25}]},
		# um bloco que se parte em três no ar
		"blocos": {"clipe": "blocos", "lados": true, "bate": 40, "quadros": 64, "solta": 52, "anda": 1.0, "de": 7.0, "ate": 26.0, "cd": 6.5, "troca": true, "antecipa": 0.9, "um_so": true,
			"zonas": [{"forma": RODA, "em": "vitima", "a": 2.3, "t": 0.72, "dano": 1.2},
				{"forma": RODA, "em": "vitima", "frente": 2.4, "lado": 3.3, "a": 2.3, "t": 0.84, "dano": 1.2},
				{"forma": RODA, "em": "vitima", "frente": 2.4, "lado": -3.3, "a": 2.3, "t": 0.96, "dano": 1.2}]},
		# fúria: rasga a fenda do peito e a ruína se ergue em volta (boss._interromper)
		"furia": {"clipe": "furia", "bate": 48, "quadros": 100, "solta": 80, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
	"carapacu": {
		# não tem cintura: é o corpo inteiro que vira para o alvo ("torce" 0), andando nas patas (patas_vivas.gd)
		# a pinça fechada desce como martelo e uma touceira de cristal brota da pancada
		"martelo": {"clipe": "martelo", "lados": true, "bate": 30, "quadros": 54, "solta": 44, "anda": 1.0, "de": 2.4, "ate": 7.8, "vila": true, "torce": 0.0, "vira": 3.3,
			"segue": "varredura", "segue_fase": 2, "zonas": [{"forma": RODA, "frente": 5.6, "lado": -0.9, "a": 2.6, "dano": 1.35}]},
		# as duas pinças abrem e se fecham na frente: o corte cruza e as lascas seguem em leque fino
		"tesoura": {"clipe": "tesoura", "bate": 29, "quadros": 56, "solta": 44, "anda": 1.0, "de": 1.5, "ate": 9.5, "cd": 4.0, "vila": true, "torce": 0.0, "vira": 3.3,
			"antecipa": 0.2, "zonas": [{"forma": CONE, "a": 10.5, "b": 0.32, "c": 3.0, "vel": 32.0, "dano": 1.25}]},
		# a pinça rala o chão de um lado ao outro e deixa uma crista de gelo atrás dela
		"varredura": {"clipe": "varrer", "lados": true, "bate": 32, "quadros": 60, "solta": 46, "anda": 1.0, "de": 0.0, "ate": 7.4, "cd": 2.5, "vila": true, "torce": 0.0, "vira": 3.3,
			"zonas": [{"forma": CONE, "a": 7.6, "b": 0.98, "c": 1.4, "dano": 1.15}]},
		# enterra a pinça e o frio corre por baixo da terra
		"geada": {"clipe": "geada", "lados": true, "bate": 36, "quadros": 82, "solta": 64, "anda": 0.0, "de": 5.0, "ate": 18.0, "cd": 9.0, "peso": 1.5, "torce": 0.0, "vira": 3.3,
			"antecipa": 0.5, "zonas": [{"forma": LINHA, "frente": 5.2, "lado": -0.7, "a": 16.0, "b": 1.3, "c": 1.9, "vel": 22.0, "dano": 1.4}]},
		# sobe nas pontas das patas e solta o casco: o chão congelado se parte em três anéis de placas
		"torre": {"clipe": "torre", "bate": 40, "quadros": 88, "solta": 68, "anda": 0.0, "de": 0.0, "ate": 8.0, "cd": 14.0, "peso": 1.5, "torce": 0.0, "vira": 3.3,
			"zonas": [{"forma": RODA, "a": 9.0, "b": 2.5, "vel": 26.0, "dano": 1.5}]},
		# crava as pinças, joga o casco para trás e para a frente, e três pedras das ameias voam
		"blocos": {"clipe": "lancar", "bate": 36, "quadros": 66, "solta": 52, "anda": 1.0, "de": 7.0, "ate": 26.0, "cd": 6.5, "troca": true, "antecipa": 0.9, "um_so": true, "torce": 0.0, "vira": 3.3,
			"zonas": [{"forma": RODA, "em": "vitima", "a": 2.2, "t": 0.78, "dano": 1.15},
				{"forma": RODA, "em": "vitima", "frente": -1.6, "lado": 3.4, "a": 2.2, "t": 0.9, "dano": 1.15},
				{"forma": RODA, "em": "vitima", "frente": 3.4, "lado": -1.8, "a": 2.2, "t": 1.02, "dano": 1.15}]},
		# fúria: chama as pedras de volta para a torre (boss._interromper)
		"furia": {"clipe": "rugido", "bate": 32, "quadros": 80, "solta": 62, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "vira": 3.3, "zonas": []},
	},
	"tecelao": {
		# como o Carapaçu, não tem cintura: é a aranha inteira que vira ("torce" 0), andando nas patas
		# o fio que pende da garra se desenrola rente ao chão e estala na ponta; furioso, volta com a outra
		"chicote": {"clipe": "chicote", "lados": true, "bate": 30, "quadros": 56, "solta": 45, "anda": 1.0, "torce": 0.0, "vira": 3.3, "de": 2.0, "ate": 11.0, "vila": true,
			"segue": "chicote_2", "segue_fase": 2, "antecipa": 0.25, "zonas": [{"forma": LINHA, "frente": 1.5, "lado": -0.4, "a": 10.0, "b": 0.9, "vel": 30.0, "dano": 1.5}]},
		"chicote_2": {"clipe": "chicote", "lados": true, "bate": 30, "quadros": 56, "solta": 45, "anda": 1.0, "torce": 0.0, "vira": 3.3, "de": 0.0, "ate": 12.0, "corrente": true,
			"antecipa": 0.25, "zonas": [{"forma": LINHA, "frente": 1.5, "lado": -0.4, "a": 10.0, "b": 0.9, "vel": 30.0, "dano": 1.2}]},
		# quatro agulhas, uma de cada garra, alinhavam a terra em zigue-zague; no fim ele puxa a linha e a costura arrebenta
		"costura": {"clipe": "costura", "bate": 26, "quadros": 68, "solta": 53, "anda": 1.0, "torce": 0.0, "vira": 3.3, "de": 1.5, "ate": 8.6, "cd": 4.0, "vila": true, "antecipa": 0.2, "no_ritmo": true,
			"zonas": [{"forma": RODA, "frente": 3.4, "lado": -1.5, "a": 1.5, "dano": 0.85}, {"forma": RODA, "frente": 4.6, "lado": 1.5, "a": 1.5, "t": 0.14, "dano": 0.85},
				{"forma": RODA, "frente": 5.8, "lado": -1.5, "a": 1.5, "t": 0.28, "dano": 0.85}, {"forma": RODA, "frente": 7.0, "lado": 1.5, "a": 1.5, "t": 0.42, "dano": 0.85},
				{"forma": LINHA, "frente": 2.4, "a": 5.8, "b": 1.7, "t": 0.83, "dano": 0.75}]},
		# destorce o corpo com um fio esticado em cada garra: uma roda de lâminas
		"varrer": {"clipe": "varrer", "lados": true, "bate": 30, "quadros": 62, "solta": 48, "anda": 1.0, "torce": 0.0, "vira": 3.3, "de": 0.0, "ate": 7.4, "cd": 5.0, "vila": true,
			"zonas": [{"forma": RODA, "a": 7.6, "b": 1.6, "dano": 1.5}]},
		# enrola um nó de fio entre as garras, joga para o alto e a rede cai aberta
		"teia": {"clipe": "teia", "bate": 40, "quadros": 86, "solta": 66, "anda": 0.0, "torce": 0.0, "vira": 3.3, "de": 3.5, "ate": 18.0, "cd": 14.0, "peso": 1.5, "troca": true, "antecipa": 0.6,
			"zonas": [{"forma": RODA, "em": "vitima", "a": 7.0, "t": 1.05, "dano": 1.7}]},
		# três fusos do tear se cravam em volta de quem está longe; a linha fecha o triângulo e o meio pega fogo
		"fusos": {"clipe": "lancar", "bate": 34, "quadros": 66, "solta": 50, "anda": 1.0, "torce": 0.0, "vira": 3.3, "de": 7.0, "ate": 26.0, "cd": 7.0, "troca": true, "antecipa": 0.9,
			"zonas": [{"forma": RODA, "em": "vitima", "frente": -2.8, "lado": 0.0, "a": 1.7, "t": 0.8, "dano": 0.85}, {"forma": RODA, "em": "vitima", "frente": 1.6, "lado": 2.7, "a": 1.7, "t": 0.92, "dano": 0.85},
				{"forma": RODA, "em": "vitima", "frente": 1.6, "lado": -2.7, "a": 1.7, "t": 1.04, "dano": 0.85}, {"forma": RODA, "em": "vitima", "a": 2.6, "t": 1.55, "dano": 1.15}]},
		# puxa quatro linhas da névoa: em cada ponta vem um Enfumado (boss._pescar; não entra no sorteio)
		"invocar": {"clipe": "invocar", "bate": 42, "quadros": 84, "solta": 62, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
		# fúria: estica os fios até o chão e põe fogo neles (boss._interromper)
		"furia": {"clipe": "rugido", "bate": 34, "quadros": 80, "solta": 62, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
	"arauto": {
		# o sino vem de cima e bate de boca no chão: o beiço de bronze se solta; furioso, emenda numa pisada
		"malho": {"clipe": "malho", "bate": 30, "quadros": 56, "solta": 45, "anda": 1.0, "de": 2.6, "ate": 8.2, "vila": true,
			"segue": "pisao", "segue_fase": 2, "zonas": [{"forma": RODA, "frente": 5.7, "lado": 0.9, "a": 2.7, "dano": 1.5}]},
		# solta o sino do cabo e o roda pela corrente, da direita para a esquerda, à altura do joelho
		"volteio": {"clipe": "varrer", "bate": 34, "quadros": 70, "solta": 52, "anda": 1.0, "de": 0.0, "ate": 8.5, "cd": 4.0, "vila": true,
			"zonas": [{"forma": CONE, "a": 8.4, "b": 1.05, "c": 1.6, "dano": 1.3}]},
		# pisa na sucata enterrada: as chapas em volta do pé se arrancam do chão e caem uma sobre a outra
		"pisao": {"clipe": "pisar", "lados": true, "bate": 25, "quadros": 50, "solta": 38, "anda": 1.0, "de": 0.0, "ate": 6.2, "cd": 3.0, "vila": true,
			"zonas": [{"forma": RODA, "frente": 2.6, "lado": -1.8, "a": 3.6, "dano": 1.1}]},
		# planta os pés e balança o sino três vezes: cada toque é uma roda de som que se atravessa rolando
		"dobre": {"clipe": "dobre", "bate": 42, "quadros": 136, "solta": 112, "anda": 0.0, "de": 0.0, "ate": 11.0, "cd": 22.0, "peso": 1.4, "troca": true, "no_ritmo": true,
			"zonas": [{"forma": RODA, "a": 13.0, "b": 1.5, "vel": 9.5, "dano": 0.5}, {"forma": RODA, "a": 13.0, "b": 1.5, "vel": 9.5, "t": 1.0, "dano": 0.5},
				{"forma": RODA, "a": 13.0, "b": 1.5, "vel": 9.5, "t": 2.0, "dano": 0.5}]},
		# leva a boca do sino ao rosto e grita por ele: o som corre reto e o chão desenha as notas
		"pregao": {"clipe": "pregao", "bate": 40, "quadros": 92, "solta": 72, "anda": 0.0, "de": 5.0, "ate": 20.0, "cd": 9.0, "peso": 1.5, "troca": true, "antecipa": 0.4,
			"zonas": [{"forma": LINHA, "frente": 3.5, "a": 18.0, "b": 1.1, "c": 2.0, "vel": 28.0, "dano": 1.3}]},
		# ergue o sino e o sacode fora do compasso: quem ouve de perto perde o rumo (boss._toll; não entra no sorteio)
		"toll": {"clipe": "badalar", "bate": 30, "quadros": 68, "solta": 48, "anda": 1.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
		# furioso, aponta para cima e baixa a maça: um sino enferrujado despenca sobre cada um, toca uma vez e racha
		"sinos": {"clipe": "invocar", "bate": 40, "quadros": 78, "solta": 56, "anda": 0.0, "de": 0.0, "ate": 24.0, "cd": 12.0, "peso": 1.6, "fase": 2,
			"zonas": [{"forma": RODA, "em": "cada", "a": 2.4, "t": 0.9, "dano": 1.1}]},
		# fúria: bate o sino da mão no sino do peito (boss._interromper)
		"furia": {"clipe": "furia", "bate": 52, "quadros": 94, "solta": 78, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
	"mae_lodo": {
		# a palma aberta estala no lodo: a coroa sobe em pontas e a poça fica; furiosa, emenda no abraço
		"tapa": {"clipe": "tapa", "lados": true, "bate": 30, "quadros": 56, "solta": 44, "anda": 1.0, "de": 2.2, "ate": 7.8, "vila": true, "poca": Vector2(1.9, 5.0),
			"segue": "abraco", "segue_fase": 2, "zonas": [{"forma": RODA, "frente": 5.0, "lado": -0.6, "a": 2.6, "dano": 1.3}]},
		# abre os braços e fecha rente ao chão: o lodo que ela junta sai empurrado numa parede
		"abraco": {"clipe": "abraco", "bate": 36, "quadros": 70, "solta": 54, "anda": 1.0, "de": 0.0, "ate": 7.8, "cd": 3.0, "vila": true,
			"zonas": [{"forma": CONE, "a": 8.0, "b": 0.61, "c": 1.2, "vel": 15.0, "dano": 1.2}]},
		# dá um pulinho e se joga de barriga: o anel de lodo abre, bate na beira e volta. Fica caída: é a hora de bater nela
		"barrigada": {"clipe": "barrigada", "bate": 40, "quadros": 116, "solta": 100, "anda": 0.0, "de": 0.0, "ate": 10.5, "cd": 16.0, "peso": 1.3, "torce": 0.0, "poca": Vector2(4.4, 3.5),
			"zonas": [{"forma": RODA, "frente": 5.6, "a": 6.6, "dano": 1.7}]},
		# enche o peito e cospe três vezes, sem parar de andar: em cima, à direita e à esquerda de quem ela olha
		"cuspe": {"clipe": "lancar", "bate": 32, "quadros": 82, "solta": 62, "anda": 1.0, "de": 7.0, "ate": 22.0, "cd": 8.0, "peso": 1.4, "troca": true, "antecipa": 0.5, "no_ritmo": true, "poca": Vector2(1.6, 5.0),
			"zonas": [{"forma": RODA, "em": "vitima", "a": 2.0, "t": 0.85, "dano": 0.8}, {"forma": RODA, "em": "vitima", "frente": 1.0, "lado": 2.8, "a": 2.0, "t": 1.18, "dano": 0.8},
				{"forma": RODA, "em": "vitima", "frente": -0.4, "lado": -2.8, "a": 2.0, "t": 1.52, "dano": 0.8}]},
		# enfia os braços no chão e bombeia três vezes: o lodo esguicha debaixo dos pés de cada um
		"geiser": {"clipe": "geiser", "bate": 34, "quadros": 126, "solta": 104, "anda": 0.0, "de": 0.0, "ate": 19.0, "cd": 14.0, "peso": 1.3, "troca": true, "no_ritmo": true, "antecipa": 0.25, "poca": Vector2(1.7, 4.0),
			"zonas": [{"forma": RODA, "em": "cada", "a": 2.0, "dano": 0.9}, {"forma": RODA, "em": "cada", "frente": 2.6, "lado": 2.0, "a": 2.0, "t": 0.8, "dano": 0.9},
				{"forma": RODA, "em": "cada", "frente": 0.4, "lado": -3.0, "a": 2.0, "t": 1.6, "dano": 0.9}]},
		# ergue um peso enorme acima da cabeça e o derruba: a onda corre alta pelo chão
		"onda": {"clipe": "onda", "bate": 54, "quadros": 104, "solta": 82, "anda": 0.0, "de": 3.0, "ate": 17.0, "cd": 12.0, "peso": 1.6, "fase": 2, "antecipa": 0.3, "poca": Vector2(3.1, 4.0),
			"zonas": [{"forma": LINHA, "frente": 4.0, "a": 14.0, "b": 4.0, "c": 5.0, "vel": 9.0, "dano": 1.5}]},
		# estremece até três bolhas saltarem do corpo: cada uma cai e vira um lodinho (boss._split; não entra no sorteio)
		"dividir": {"clipe": "dividir", "bate": 37, "quadros": 76, "solta": 56, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0,
			"zonas": [{"forma": RODA, "frente": 3.0, "lado": -4.2, "a": 1.2, "t": 0.6, "dano": 0.0}, {"forma": RODA, "frente": 3.0, "lado": 4.2, "a": 1.2, "t": 0.68, "dano": 0.0},
				{"forma": RODA, "frente": 6.2, "lado": 0.0, "a": 1.2, "t": 0.76, "dano": 0.0}]},
		# fúria: incha tremendo e estoura para cima (boss._interromper)
		"furia": {"clipe": "furia", "bate": 48, "quadros": 100, "solta": 78, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
	"silencio": {
		# a garra desce atravessada, do alto até rente ao chão do outro lado; do segundo ato em diante vem a outra mão atrás
		"garras": {"clipe": "garras", "lados": true, "bate": 28, "quadros": 56, "solta": 38, "anda": 1.0, "de": 1.5, "ate": 8.0, "vila": true, "segue": "garras_2", "segue_fase": 2,
			"zonas": [{"forma": CONE, "a": 7.4, "b": 0.78, "c": 1.0, "dano": 1.3}]},
		"garras_2": {"clipe": "garras", "lados": true, "bate": 28, "quadros": 56, "solta": 38, "anda": 1.0, "de": 1.5, "ate": 8.0, "corrente": true,
			"zonas": [{"forma": CONE, "a": 7.4, "b": 0.78, "c": 1.0, "dano": 1.2}]},
		# fecha as asas no corpo como um manto e as abre rodando: colado nele, por baixo delas, não pega
		"manto": {"clipe": "manto", "bate": 36, "quadros": 82, "solta": 52, "anda": 0.0, "de": 3.0, "ate": 9.6, "cd": 5.0, "torce": 0.0,
			"zonas": [{"forma": RODA, "a": 9.4, "b": 4.9, "dano": 1.4}]},
		# mergulha os braços na própria sombra e puxa três vezes: a mão sobe do chão em volta de cada um e se fecha
		"maos": {"clipe": "maos", "bate": 36, "quadros": 104, "solta": 73, "anda": 0.0, "de": 0.0, "ate": 19.0, "cd": 9.0, "peso": 1.3, "troca": true, "antecipa": 0.25, "no_ritmo": true,
			"zonas": [{"forma": RODA, "em": "cada", "a": 1.9, "dano": 0.8}, {"forma": RODA, "em": "cada", "lado": -2.9, "a": 1.9, "t": 0.5, "dano": 0.8},
				{"forma": RODA, "em": "cada", "lado": 2.9, "a": 1.9, "t": 1.0, "dano": 0.8}]},
		# rege: puxa o som do mundo para cima da boca aberta por dois segundos, engole e corta. A Onda Muda (saia do círculo)
		"onda_muda": {"clipe": "onda_muda", "bate": 66, "quadros": 114, "solta": 80, "anda": 0.0, "de": 0.0, "ate": 18.0, "cd": 14.0, "grande": true, "troca": true, "torce": 0.0,
			"zonas": [{"forma": RODA, "a": 12.5, "fixo": 34.0}]},
		# segundo ato: chora com as mãos no rosto, sem parar de deslizar; as lágrimas caem em volta de cada um
		"lagrimas": {"clipe": "lagrimas", "bate": 40, "quadros": 86, "solta": 62, "anda": 1.0, "de": 0.0, "ate": 26.0, "cd": 9.0, "peso": 1.4, "fase": 2, "antecipa": 0.5,
			"zonas": [{"forma": RODA, "em": "cada", "a": 2.6, "t": 0.6, "fixo": 24.0}, {"forma": RODA, "em": "cada", "frente": 3.4, "lado": 1.2, "a": 2.6, "t": 1.0, "fixo": 24.0},
				{"forma": RODA, "em": "cada", "frente": -1.6, "lado": -3.0, "a": 2.6, "t": 1.4, "fixo": 24.0}]},
		# terceiro ato: recua o pescoço, enche a boca de vazio e despeja a noite no chão, reto à frente
		"sopro": {"clipe": "sopro", "bate": 44, "quadros": 106, "solta": 80, "anda": 0.0, "de": 3.0, "ate": 18.0, "cd": 11.0, "peso": 1.6, "fase": 3, "um_so": true,
			"zonas": [{"forma": LINHA, "frente": 3.0, "a": 16.0, "b": 1.2, "c": 2.4, "vel": 26.0, "dano": 1.5}, {"forma": LINHA, "frente": 3.0, "a": 16.0, "b": 1.2, "c": 2.4, "t": 0.5, "vel": 40.0, "dano": 1.5}]},
		# abre o ar como uma cortina: um Enfumado sai de cada rasgo (boss._abrir_a_noite; não entra no sorteio)
		"invocar": {"clipe": "invocar", "bate": 38, "quadros": 82, "solta": 58, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0,
			"zonas": [{"forma": RODA, "frente": 4.5, "lado": -5.0, "a": 1.6, "dano": 0.0}, {"forma": RODA, "frente": 4.5, "lado": 5.0, "a": 1.6, "dano": 0.0}]},
		# muda o ato: desaba na própria sombra e se ergue dela (boss._silencio_process)
		"ato": {"clipe": "rugido", "bate": 42, "quadros": 92, "solta": 70, "anda": 0.0, "de": 0.0, "ate": 60.0, "corrente": true, "torce": 0.0, "zonas": []},
	},
}


## Kit do colosso (sem a variante de elemento), ou {} para quem ainda usa os golpes antigos.
static func kit(kind: String) -> Dictionary:
	return KITS.get(kind.get_slice(":", 0), {})


## Fração do clipe em que ele acerta.
static func momento(kind: String, clipe: String) -> float:
	var k := kit(kind)
	for n in k:
		if clipe.begins_with(String(k[n]["clipe"])):
			return float(k[n]["bate"]) / float(k[n]["quadros"])
	return 0.55


## Zonas prontas. `centro`: onde ele vai estar; `rumo`: para onde bate (sem altura); `lado`: 1 na versão _d, -1 na _e;
## `alvos`: posições (Vector3) para as zonas presas a alguém; `dano_dele`: o dano do colosso agora; `furia`: quanto o
## dano "fixo" cresce.
static func zonas(g: Dictionary, onde: Vector3, para: Vector3, lado: float, escala: float, alvos: Array, dano_dele: float, furia: float) -> Array:
	var r: Array = []
	var direita := Vector3(-para.z, 0, para.x)
	for z: Dictionary in g["zonas"]:
		var pontos: Array = [onde + (para * float(z.get("frente", 0.0)) + direita * float(z.get("lado", 0.0)) * lado) * escala]
		match String(z.get("em", "")):
			"vitima":
				pontos = [alvos[0] + pontos[0] - onde]
			"cada":
				pontos = alvos.map(func(a: Vector3) -> Vector3: return a + pontos[0] - onde)
		var d := para.rotated(Vector3.UP, -float(z.get("ang", 0.0)) * lado)
		var dano := float(z["fixo"]) * furia if z.has("fixo") else float(z.get("dano", 1.0)) * dano_dele
		for p: Vector3 in pontos:
			r.append(PackedFloat32Array([float(z["forma"]), p.x, p.z, atan2(d.z, d.x), float(z["a"]), float(z.get("b", 0.0)),
					float(z.get("c", 0.0)), float(z.get("t", 0.0)), float(z.get("vel", 0.0)), dano]))
	return r


## A zona pega quem está em `p` (corpo de raio `folga`) neste instante? `t`: segundos desde a pancada.
static func pega(z: PackedFloat32Array, p: Vector3, folga: float, t: float) -> bool:
	var passou := t - z[T]
	if passou < 0.0:
		return false
	var dx := p.x - z[X]
	var dz := p.z - z[Z]
	var frente := z[VEL] * passou
	match int(z[FORMA]):
		RODA:
			var d := sqrt(dx * dx + dz * dz)
			if z[VEL] > 0.0:
				var r := minf(z[B] + frente, z[A])
				return d - folga < r and d + folga > r - FRENTE
			return d - folga < z[A] and d + folga > z[B]
		LINHA:
			var co := cos(z[ANG])
			var se := sin(z[ANG])
			var longe := dx * co + dz * se
			var meia := lerpf(z[B], z[CC] if z[CC] > 0.0 else z[B], clampf(longe / z[A], 0.0, 1.0))
			if longe < -folga or longe - folga > z[A] or absf(dz * co - dx * se) - folga > meia:
				return false
			return z[VEL] <= 0.0 or (longe - folga < frente and longe + folga > frente - FRENTE)
		_:
			var d := sqrt(dx * dx + dz * dz)
			if d - folga > z[A] or d + folga < z[CC]:
				return false
			if d > folga and absf(wrapf(atan2(dz, dx) - z[ANG], -PI, PI)) > z[B] + asin(minf(1.0, folga / d)):
				return false
			return z[VEL] <= 0.0 or (d - folga < z[CC] + frente and d + folga > z[CC] + frente - FRENTE)


## Quando a zona termina (segundos depois da pancada).
static func fim(z: PackedFloat32Array) -> float:
	if z[VEL] <= 0.0:
		return z[T]
	var de := z[B] if int(z[FORMA]) == RODA else z[CC] if int(z[FORMA]) == CONE else 0.0
	return z[T] + (z[A] - de + FRENTE) / z[VEL]


static func centro(z: PackedFloat32Array) -> Vector3:
	return Vector3(z[X], 0, z[Z])


static func rumo(z: PackedFloat32Array) -> Vector3:
	return Vector3(cos(z[ANG]), 0, sin(z[ANG]))


## Poças que um golpe deixa (campo "poca"): [{pos, raio, vida, t}]. A lentidão (boss.gd) e o desenho saem daqui, iguais.
static func pocas(g: Dictionary, lista: Array) -> Array:
	var r: Array = []
	if not g.has("poca"):
		return r
	var q: Vector2 = g["poca"]
	for z: PackedFloat32Array in lista:
		if int(z[FORMA]) != LINHA:
			r.append({"pos": centro(z), "raio": q.x, "vida": q.y, "t": z[T]})
			continue
		# a frente que corre larga uma de cada lado, conforme passa
		var d := rumo(z)
		var n := maxi(1, int(z[A] / (q.x * 1.1)))
		for i in n:
			var longe := z[A] * (i + 0.6) / n
			var ao_lado := Vector3(-d.z, 0, d.x) * z[B] * (0.45 if i % 2 == 0 else -0.45)
			r.append({"pos": centro(z) + d * longe + ao_lado, "raio": q.x, "vida": q.y, "t": z[T] + longe / maxf(1.0, z[VEL])})
	return r
