## Veste o colosso com o elemento do dia (boss.variante): troca a pele, faz cristais, rochas, corais, para-raios ou garras
## de sombra crescerem pelo corpo e prende nele chama, água, névoa, areia ou arcos de raio.
## SÓ VISUAL: roda igual em cada máquina (o sorteio é sempre o mesmo para o mesmo colosso e elemento) e não mexe em vida
## nem em dano. As malhas são montadas uma vez por colosso e elemento e ficam guardadas.
## Custo por colosso: corpo + 1 malha de peças + 1 de fitas (2 na Terra) e até 22 partículas.
##
##   vestir(boss)            com o colosso já na cena; de novo se a variante mudar ("" devolve a pele de sempre)
##   preparar(kind, el)      monta as malhas antes da hora (no amanhecer), para não travar quando ele nasce
##   preparar_aos_poucos     o mesmo, dividido em vários quadros
##
## Shaders em scripts/vfx/: colosso_corpo (pele), colosso_peca (peças), colosso_fita e colosso_fita_acesa (fitas).
extends Node3D

const Elementos = preload("res://scripts/elementos.gd")
const C = preload("res://scripts/vfx_camadas.gd")
const Basico := preload("res://scripts/vfx_basico.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const V = preload("res://scripts/vfx_malhas.gd")
const SH_CORPO := preload("res://scripts/vfx/colosso_corpo.gdshader")
const SH_PECA := preload("res://scripts/vfx/colosso_peca.gdshader")
const SH_CORPO_MORTE := preload("res://scripts/vfx/colosso_corpo_morte.gdshader")
const SH_PECA_MORTE := preload("res://scripts/vfx/colosso_peca_morte.gdshader")
const SH_FITA := preload("res://scripts/vfx/colosso_fita.gdshader")
const SH_FITA_ACESA := preload("res://scripts/vfx/colosso_fita_acesa.gdshader")

const NOME := "PeleElemental"
const ORDEM := ["fogo", "gelo", "agua", "raio", "terra", "sombra"]

## Cores da carne de cada elemento (a luz vem de Elementos.paleta). "part" = partículas soltas em volta.
const CARNE := {
	"fogo": {"a": Color(0.075, 0.05, 0.045), "b": Color(0.44, 0.35, 0.31), "calor": 0.55,
		"part": {"peca": "brasa", "tam": 0.5, "vida": 2.2, "sobe": 1.8, "grav": 0.8}},
	"gelo": {"a": Color(0.04, 0.17, 0.31), "b": Color(0.5, 0.74, 0.88), "calor": 0.25,
		"part": {"peca": "fagulha", "tam": 0.42, "vida": 3.0, "sobe": 0.2, "grav": -0.5}},
	"agua": {"a": Color(0.012, 0.07, 0.12), "b": Color(0.1, 0.36, 0.44), "calor": 0.2,
		"part": {"peca": "gota", "tam": 0.17, "vida": 1.1, "sobe": 0.8, "grav": -7.0}},
	"raio": {"a": Color(0.03, 0.03, 0.06), "b": Color(0.27, 0.27, 0.36), "calor": 0.7,
		"part": {"peca": "fagulha", "tam": 0.6, "vida": 0.5, "sobe": 2.5, "grav": -2.0}},
	"terra": {"a": Color(0.15, 0.1, 0.055), "b": Color(0.72, 0.52, 0.31), "calor": 0.22,
		"part": {"peca": "tufo", "cor": Color(0.62, 0.46, 0.29), "alfa": 0.5, "tam": 0.5, "vida": 1.5, "sobe": -0.6, "grav": -3.0}},
	"sombra": {"a": Color(0.014, 0.01, 0.022), "b": Color(0.12, 0.09, 0.17), "calor": 0.35,
		"part": {"peca": "tufo", "cor": Color(0.1, 0.07, 0.15), "alfa": 0.6, "tam": 0.5, "vida": 2.6, "sobe": 1.2, "grav": 0.5}},
}

## O que cresce em cada parte. "onde": alto (ombros, costas, alto da torre), braco, cabeca, baixo (por baixo dos braços),
## perna. "grupos" touceiras com "qtd" peças; "tam" = altura da peça maior como fração do colosso; "larg" = largura pela
## altura; "cima" puxa para cima (negativo, para baixo); "abre" = o quanto as de fora tombam.
const PECAS := {
	"gelo": [
		{"forma": "cristal", "onde": "alto", "grupos": 5, "qtd": [4, 6], "tam": [0.17, 0.27], "larg": 0.32, "cima": 0.45, "abre": 0.75},
		{"forma": "cristal", "onde": "costas", "grupos": 4, "qtd": [3, 5], "tam": [0.12, 0.19], "larg": 0.3, "cima": 0.5, "abre": 0.6},
		{"forma": "cristal", "onde": "cabeca", "grupos": 3, "qtd": [2, 3], "tam": [0.07, 0.12], "larg": 0.3, "cima": 0.7, "abre": 0.4},
		{"forma": "cristal", "onde": "braco", "grupos": 8, "qtd": [2, 4], "tam": [0.06, 0.11], "larg": 0.34, "cima": 0.1, "abre": 0.6},
		{"forma": "cristal", "onde": "perna", "grupos": 5, "qtd": [2, 3], "tam": [0.04, 0.07], "larg": 0.36, "cima": 0.2, "abre": 0.5},
		{"forma": "cristal", "onde": "baixo", "grupos": 9, "qtd": [2, 3], "tam": [0.05, 0.1], "larg": 0.2, "cima": -0.9, "abre": 0.1},
	],
	"fogo": [
		{"forma": "espinho", "onde": "alto", "grupos": 6, "qtd": [3, 5], "tam": [0.13, 0.21], "larg": 0.46, "cima": 0.4, "abre": 0.75},
		{"forma": "pedregulho", "onde": "alto", "grupos": 5, "qtd": [2, 4], "tam": [0.05, 0.085], "larg": 1.7, "cima": 0.2, "abre": 0.5},
		{"forma": "espinho", "onde": "costas", "grupos": 5, "qtd": [2, 4], "tam": [0.1, 0.17], "larg": 0.44, "cima": 0.35, "abre": 0.6},
		{"forma": "pedregulho", "onde": "braco", "grupos": 7, "qtd": [2, 3], "tam": [0.03, 0.055], "larg": 1.7, "cima": 0.1, "abre": 0.4},
		{"forma": "espinho", "onde": "braco", "grupos": 6, "qtd": [1, 3], "tam": [0.05, 0.09], "larg": 0.46, "cima": 0.0, "abre": 0.5},
		{"forma": "espinho", "onde": "cabeca", "grupos": 2, "qtd": [2, 3], "tam": [0.06, 0.1], "larg": 0.42, "cima": 0.6, "abre": 0.6},
		{"forma": "pedregulho", "onde": "perna", "grupos": 4, "qtd": [1, 3], "tam": [0.025, 0.04], "larg": 1.6, "cima": 0.1, "abre": 0.4},
	],
	"agua": [
		{"forma": "coral", "onde": "alto", "grupos": 5, "qtd": [4, 6], "tam": [0.12, 0.2], "larg": 0.13, "cima": 0.45, "abre": 0.9},
		{"forma": "coral", "onde": "costas", "grupos": 4, "qtd": [3, 5], "tam": [0.09, 0.15], "larg": 0.13, "cima": 0.4, "abre": 0.8},
		{"forma": "pedregulho", "onde": "braco", "grupos": 8, "qtd": [3, 5], "tam": [0.022, 0.04], "larg": 1.0, "cima": 0.0, "abre": 0.3},
		{"forma": "coral", "onde": "cabeca", "grupos": 2, "qtd": [3, 4], "tam": [0.06, 0.1], "larg": 0.13, "cima": 0.6, "abre": 0.8},
		{"forma": "pedregulho", "onde": "perna", "grupos": 6, "qtd": [2, 4], "tam": [0.02, 0.035], "larg": 1.0, "cima": 0.0, "abre": 0.3},
	],
	"raio": [
		{"forma": "cristal", "onde": "alto", "grupos": 6, "qtd": [3, 5], "tam": [0.2, 0.34], "larg": 0.19, "cima": 0.5, "abre": 0.8, "pontas": true},
		{"forma": "cristal", "onde": "costas", "grupos": 6, "qtd": [2, 4], "tam": [0.15, 0.25], "larg": 0.18, "cima": 0.3, "abre": 0.6, "pontas": true},
		{"forma": "cristal", "onde": "cabeca", "grupos": 2, "qtd": [2, 3], "tam": [0.09, 0.15], "larg": 0.18, "cima": 0.6, "abre": 0.7, "pontas": true},
		{"forma": "cristal", "onde": "braco", "grupos": 9, "qtd": [2, 3], "tam": [0.07, 0.13], "larg": 0.2, "cima": 0.0, "abre": 0.5, "pontas": true},
		{"forma": "cristal", "onde": "perna", "grupos": 5, "qtd": [1, 2], "tam": [0.04, 0.07], "larg": 0.22, "cima": 0.2, "abre": 0.5},
	],
	"terra": [
		{"forma": "bloco", "onde": "alto", "grupos": 7, "qtd": [3, 5], "tam": [0.07, 0.12], "larg": 1.5, "cima": 0.25, "abre": 0.7},
		{"forma": "pedregulho", "onde": "costas", "grupos": 5, "qtd": [2, 4], "tam": [0.08, 0.13], "larg": 1.0, "cima": 0.2, "abre": 0.5},
		{"forma": "espinho", "onde": "alto", "grupos": 3, "qtd": [2, 3], "tam": [0.12, 0.18], "larg": 0.5, "cima": 0.5, "abre": 0.6},
		{"forma": "bloco", "onde": "braco", "grupos": 8, "qtd": [2, 3], "tam": [0.05, 0.085], "larg": 1.1, "cima": 0.0, "abre": 0.4},
		{"forma": "pedregulho", "onde": "cabeca", "grupos": 2, "qtd": [2, 3], "tam": [0.04, 0.07], "larg": 1.0, "cima": 0.4, "abre": 0.5},
		{"forma": "bloco", "onde": "perna", "grupos": 5, "qtd": [2, 3], "tam": [0.04, 0.06], "larg": 1.1, "cima": 0.0, "abre": 0.4},
		{"forma": "solta", "onde": "volta", "grupos": 9, "qtd": [1, 2], "tam": [0.05, 0.1], "larg": 1.0},
	],
	"sombra": [
		{"forma": "garra", "onde": "costas", "grupos": 7, "qtd": [1, 2], "tam": [0.34, 0.52], "larg": 0.09, "cima": 0.5, "abre": 0.9},
		{"forma": "garra", "onde": "alto", "grupos": 5, "qtd": [2, 3], "tam": [0.13, 0.24], "larg": 0.12, "cima": 0.5, "abre": 0.8},
		{"forma": "garra", "onde": "cabeca", "grupos": 3, "qtd": [2, 2], "tam": [0.08, 0.14], "larg": 0.13, "cima": 0.5, "abre": 0.6},
		{"forma": "garra", "onde": "braco", "grupos": 8, "qtd": [1, 3], "tam": [0.06, 0.12], "larg": 0.14, "cima": 0.0, "abre": 0.5},
		{"forma": "garra", "onde": "perna", "grupos": 4, "qtd": [1, 2], "tam": [0.05, 0.08], "larg": 0.15, "cima": 0.1, "abre": 0.4},
	],
}

## Fitas (scripts/vfx/colosso_fita.gdshaderinc). "jeito": 0 chama, 1 água, 2 névoa, 3 arco, 4 tinta, 5 areia, 6 correnteza.
## "comp" e "larg" em metros num colosso de 12 m.
const FITAS := {
	"fogo": [
		{"jeito": 0, "onde": "alto", "qtd": 16, "comp": [1.8, 3.2], "larg": 0.62},
		{"jeito": 0, "onde": "costas", "qtd": 7, "comp": [1.4, 2.4], "larg": 0.55},
		{"jeito": 0, "onde": "braco", "qtd": 8, "comp": [0.9, 1.6], "larg": 0.42},
		{"jeito": 0, "onde": "cabeca", "qtd": 5, "comp": [1.0, 1.9], "larg": 0.42},
	],
	"gelo": [
		{"jeito": 2, "onde": "alto", "qtd": 8, "comp": [3.0, 5.0], "larg": 1.0},
		{"jeito": 2, "onde": "braco", "qtd": 8, "comp": [2.0, 3.5], "larg": 0.8},
	],
	"agua": [
		{"jeito": 1, "onde": "alto", "qtd": 9, "comp": [3.0, 5.5], "larg": 0.42},
		{"jeito": 1, "onde": "baixo", "qtd": 12, "comp": [2.0, 4.5], "larg": 0.34},
		{"jeito": 6, "onde": "volta", "qtd": 4, "comp": [2.6, 3.8], "larg": 0.42},
	],
	"raio": [
		{"jeito": 3, "onde": "pontas", "qtd": 16, "comp": [0.9, 1.6], "larg": 0.26},
		{"jeito": 3, "onde": "pele", "qtd": 8, "comp": [0.5, 0.9], "larg": 0.18},
	],
	"terra": [
		{"jeito": 5, "onde": "baixo", "qtd": 12, "comp": [2.0, 4.0], "larg": 0.2},
		{"jeito": 5, "onde": "alto", "qtd": 5, "comp": [2.5, 4.0], "larg": 0.22},
	],
	"sombra": [
		{"jeito": 4, "onde": "alto", "qtd": 12, "comp": [2.6, 4.4], "larg": 0.75},
		{"jeito": 4, "onde": "costas", "qtd": 6, "comp": [2.2, 3.8], "larg": 0.7},
		{"jeito": 4, "onde": "braco", "qtd": 7, "comp": [1.2, 2.2], "larg": 0.5},
	],
}
const ACESAS := [0, 3, 4]

## Arranjo próprio de um colosso, no lugar de PECAS e FITAS. Carapaçu: o elemento nasce em coroa no casco, em volta do pé do
## castelo ("casco"), e escorre pela beira dele ("beira"); torre, janelas, sino e rombo ficam à mostra. "fecha" = o quanto a
## garra se dobra para o castelo.
const PECAS_DE := {
	"carapacu": {
		"gelo": [
			{"forma": "cristal", "onde": "casco", "grupos": 8, "qtd": [4, 6], "tam": [0.2, 0.36], "larg": 0.3, "cima": 0.45, "abre": 0.65},
			{"forma": "cristal", "onde": "alto", "grupos": 5, "qtd": [2, 4], "tam": [0.06, 0.11], "larg": 0.3, "cima": 0.6, "abre": 0.5},
			{"forma": "cristal", "onde": "braco", "grupos": 9, "qtd": [2, 4], "tam": [0.05, 0.1], "larg": 0.32, "cima": 0.2, "abre": 0.6},
			{"forma": "cristal", "onde": "perna", "grupos": 9, "qtd": [2, 3], "tam": [0.05, 0.085], "larg": 0.32, "cima": 0.3, "abre": 0.5},
			{"forma": "cristal", "onde": "baixo", "grupos": 10, "qtd": [2, 3], "tam": [0.06, 0.12], "larg": 0.18, "cima": -0.9, "abre": 0.1},
		],
		"fogo": [
			{"forma": "espinho", "onde": "casco", "grupos": 8, "qtd": [3, 5], "tam": [0.17, 0.3], "larg": 0.44, "cima": 0.35, "abre": 0.7},
			{"forma": "espinho", "onde": "alto", "grupos": 4, "qtd": [1, 3], "tam": [0.06, 0.1], "larg": 0.42, "cima": 0.5, "abre": 0.5},
			{"forma": "espinho", "onde": "braco", "grupos": 9, "qtd": [1, 3], "tam": [0.05, 0.09], "larg": 0.46, "cima": 0.1, "abre": 0.5},
			{"forma": "espinho", "onde": "perna", "grupos": 8, "qtd": [1, 3], "tam": [0.045, 0.075], "larg": 0.46, "cima": 0.2, "abre": 0.5},
		],
		"agua": [
			{"forma": "galho", "onde": "casco", "grupos": 9, "qtd": [2, 4], "tam": [0.13, 0.22], "larg": 0.085, "cima": 0.45, "abre": 0.8},
			{"forma": "galho", "onde": "alto", "grupos": 4, "qtd": [1, 2], "tam": [0.06, 0.09], "larg": 0.09, "cima": 0.6, "abre": 0.7},
			{"forma": "galho", "onde": "braco", "grupos": 6, "qtd": [1, 3], "tam": [0.045, 0.075], "larg": 0.09, "cima": 0.2, "abre": 0.7},
			{"forma": "galho", "onde": "perna", "grupos": 7, "qtd": [1, 2], "tam": [0.045, 0.07], "larg": 0.09, "cima": 0.3, "abre": 0.7},
		],
		"raio": [
			{"forma": "cristal", "onde": "casco", "grupos": 9, "qtd": [2, 4], "tam": [0.22, 0.42], "larg": 0.15, "cima": 0.55, "abre": 0.5, "pontas": true},
			{"forma": "cristal", "onde": "alto", "grupos": 5, "qtd": [1, 2], "tam": [0.09, 0.17], "larg": 0.15, "cima": 0.7, "abre": 0.4, "pontas": true},
			{"forma": "cristal", "onde": "braco", "grupos": 9, "qtd": [2, 3], "tam": [0.06, 0.12], "larg": 0.18, "cima": 0.1, "abre": 0.5, "pontas": true},
			{"forma": "cristal", "onde": "perna", "grupos": 7, "qtd": [1, 2], "tam": [0.05, 0.09], "larg": 0.18, "cima": 0.3, "abre": 0.5},
		],
		"terra": [
			{"forma": "espinho", "onde": "casco", "grupos": 7, "qtd": [2, 4], "tam": [0.16, 0.3], "larg": 0.62, "cima": 0.4, "abre": 0.6},
			{"forma": "lasca", "onde": "casco", "grupos": 9, "qtd": [2, 4], "tam": [0.05, 0.1], "larg": 1.5, "cima": 0.2, "abre": 0.4},
			{"forma": "lasca", "onde": "alto", "grupos": 5, "qtd": [1, 3], "tam": [0.03, 0.055], "larg": 1.4, "cima": 0.3, "abre": 0.4},
			{"forma": "lasca", "onde": "braco", "grupos": 7, "qtd": [2, 3], "tam": [0.03, 0.05], "larg": 1.3, "cima": 0.0, "abre": 0.4},
			{"forma": "espinho", "onde": "perna", "grupos": 7, "qtd": [1, 3], "tam": [0.04, 0.07], "larg": 0.55, "cima": 0.2, "abre": 0.5},
			{"forma": "garra", "onde": "baixo", "grupos": 12, "qtd": [2, 3], "tam": [0.12, 0.26], "larg": 0.055, "cima": -0.8, "abre": 0.5, "fecha": 0.35},
		],
		"sombra": [
			{"forma": "garra", "onde": "casco", "grupos": 9, "qtd": [1, 2], "tam": [0.4, 0.66], "larg": 0.075, "cima": 0.35, "abre": 0.6, "fecha": 1.0},
			{"forma": "garra", "onde": "casco", "grupos": 7, "qtd": [2, 3], "tam": [0.12, 0.24], "larg": 0.1, "cima": 0.45, "abre": 0.8, "fecha": 0.5},
			{"forma": "garra", "onde": "alto", "grupos": 4, "qtd": [1, 2], "tam": [0.08, 0.14], "larg": 0.12, "cima": 0.6, "abre": 0.6},
			{"forma": "garra", "onde": "braco", "grupos": 8, "qtd": [1, 3], "tam": [0.06, 0.11], "larg": 0.14, "cima": 0.0, "abre": 0.5},
			{"forma": "garra", "onde": "perna", "grupos": 7, "qtd": [1, 2], "tam": [0.05, 0.09], "larg": 0.15, "cima": 0.1, "abre": 0.4},
		],
	},
}
const FITAS_DE := {
	"carapacu": {
		"fogo": [
			{"jeito": 0, "onde": "casco", "qtd": 20, "comp": [1.6, 3.2], "larg": 0.6},
			{"jeito": 0, "onde": "alto", "qtd": 7, "comp": [0.9, 1.7], "larg": 0.36},
			{"jeito": 0, "onde": "braco", "qtd": 8, "comp": [0.8, 1.4], "larg": 0.36},
			{"jeito": 0, "onde": "perna", "qtd": 6, "comp": [0.7, 1.1], "larg": 0.3},
		],
		"gelo": [
			{"jeito": 2, "onde": "beira", "qtd": 10, "comp": [3.0, 5.0], "larg": 1.0},
			{"jeito": 2, "onde": "braco", "qtd": 8, "comp": [2.0, 3.5], "larg": 0.8},
		],
		"agua": [
			{"jeito": 1, "onde": "beira", "qtd": 18, "comp": [6.0, 7.0], "larg": 0.42},
			{"jeito": 1, "onde": "baixo", "qtd": 7, "comp": [4.0, 5.0], "larg": 0.26},
		],
		"raio": [
			{"jeito": 3, "onde": "pontas", "qtd": 18, "comp": [0.7, 1.3], "larg": 0.24},
			{"jeito": 3, "onde": "pele", "qtd": 10, "comp": [0.4, 0.8], "larg": 0.17},
		],
		"terra": [
			{"jeito": 5, "onde": "baixo", "qtd": 12, "comp": [2.0, 4.0], "larg": 0.2},
			{"jeito": 5, "onde": "beira", "qtd": 6, "comp": [2.5, 4.0], "larg": 0.22},
		],
		"sombra": [
			{"jeito": 4, "onde": "casco", "qtd": 14, "comp": [2.0, 3.8], "larg": 0.7},
			{"jeito": 4, "onde": "alto", "qtd": 4, "comp": [1.0, 1.8], "larg": 0.4},
			{"jeito": 4, "onde": "braco", "qtd": 6, "comp": [1.0, 1.9], "larg": 0.42},
		],
	},
}

## Ajuste por colosso: "claro" = luminância das partes claras da pintura; "tam" encolhe as peças onde o corpo é fino;
## "volta" = raio do corpo (fração da altura), para o que gira em volta. "ruidos" = a textura dos veios, se não for a de
## todos; "teto" = de que altura (fração) para cima nada cresce; "nitido" = corpo de pintura nítida (ver o shader do corpo);
## "carne" = outras cores de CARNE; "arranjo" = usa as PECAS_DE e FITAS_DE de outro (no Tecelão a coroa nasce no casulo).
const CORPOS := {
	"carapacu": {"claro": 0.26, "tam": 0.62, "volta": 0.3, "ruidos": "vfx_ruidos_rocha", "teto": 0.84, "nitido": 1.0,
		"carne": {"terra": {"a": Color(0.11, 0.075, 0.045), "b": Color(0.5, 0.37, 0.24)}, "sombra": {"a": Color(0.028, 0.022, 0.044), "b": Color(0.27, 0.22, 0.37)}}},
	"tecelao": {"arranjo": "carapacu", "claro": 0.26, "tam": 0.56, "volta": 0.3, "teto": 0.9, "nitido": 1.0, "olho_brando": 1.0},
	"mae_lodo": {"claro": 0.085, "tam": 1.0, "volta": 0.32},
	"eco": {"claro": 0.3, "tam": 0.8, "volta": 0.36, "teto": 0.97, "nitido": 1.0, "olho_brando": 0.8},
	"sentinela": {"claro": 0.17, "tam": 1.0, "volta": 0.33},
	"arauto": {"claro": 0.15, "tam": 0.72, "volta": 0.3, "teto": 0.97, "nitido": 1.0, "olho_brando": 0.8},
}

static var _corpos := {}
static var _peles := {}

var _corpo: Node3D        # inimigo_tripo.gd
var _mat_corpo: ShaderMaterial
var _mats: Array[ShaderMaterial] = []
var _presas: Array[MeshInstance3D] = []
var _fitas: Array[MeshInstance3D] = []
var _mats_fita: Array[ShaderMaterial] = []
var _part: CPUParticles3D
var _corrente: MultiMeshInstance3D   # só o Arauto tem (corrente_arauto.gd)
var _ferro: Material
var _morrendo := false


static func vestir(boss) -> void:
	if boss == null or not is_instance_valid(boss) or not boss.is_inside_tree() or not CORPOS.has(boss.kind):
		return
	var corpo = boss.modelo
	if corpo == null or not ("malha" in corpo) or corpo.malha == null or not (corpo.malha.material_override is ShaderMaterial):
		return
	var velha: Node = corpo.get_node_or_null(NOME)
	if velha != null:
		velha.name = NOME + "Velha"
		velha._tirar()
	var mat := corpo.malha.material_override as ShaderMaterial
	if boss.variante == "":
		if velha != null:
			mat.shader = load("res://scripts/inimigo_tripo.gdshader")
			mat.remove_meta("morte")
		return
	var p := new()
	p.name = NOME
	corpo.add_child(p)
	p._montar(boss.kind, boss.variante, corpo)


## Deixa as malhas prontas. Precisa do modelo carregado uma vez: abre o .glb, lê e solta.
static func preparar(kind: String, el: String) -> void:
	if not CORPOS.has(kind) or not Elementos.existe(el) or _peles.has(kind + "|" + el):
		return
	var tripo = load("res://scripts/inimigo_tripo.gd")
	var d: Dictionary = tripo.dados(kind)
	var cena: Node = load(tripo.PASTA + String(d["arquivo"]) + ".glb").instantiate()
	var malha: MeshInstance3D = tripo._achar_malha(cena)
	if malha != null:
		_dados(kind, malha, d)
		_pele(kind, el)
	cena.free()


## O mesmo, sem parar o jogo: o modelo abre do disco em segundo plano e cada conta fica num quadro.
static func preparar_aos_poucos(kind: String, el: String, arvore: SceneTree) -> void:
	if not CORPOS.has(kind) or not Elementos.existe(el) or _peles.has(kind + "|" + el):
		return
	var tripo = load("res://scripts/inimigo_tripo.gd")
	var d: Dictionary = tripo.dados(kind)
	var arq: String = tripo.PASTA + String(d["arquivo"]) + ".glb"
	ResourceLoader.load_threaded_request(arq)
	while ResourceLoader.load_threaded_get_status(arq) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await arvore.process_frame
	var pacote := ResourceLoader.load_threaded_get(arq) as PackedScene
	if pacote == null:
		return
	await arvore.process_frame
	var cena: Node = pacote.instantiate()
	var malha: MeshInstance3D = tripo._achar_malha(cena)
	if malha != null:
		_dados(kind, malha, d)
		await arvore.process_frame
		_pele(kind, el)
	cena.free()


func _montar(kind: String, el: String, corpo: Node3D) -> void:
	_corpo = corpo
	var malha: MeshInstance3D = corpo.malha
	var d: Dictionary = _dados(kind, malha, corpo._d)
	var metros: float = corpo.altura / float(corpo._d["alt_arq"])
	var pal := Elementos.paleta(el)
	var carne := cores_da_carne(kind, el)
	corpo.cor_furia = pal["energia"]
	# o corpo: mesma cópia do material (quem pisca e prepara o golpe guarda a referência), outro shader
	malha.mesh = d["malha"]
	_mat_corpo = malha.material_override
	_mat_corpo.shader = SH_CORPO
	_mat_corpo.set_meta("morte", SH_CORPO_MORTE)
	var ruidos: Texture2D = V._tex(CORPOS[kind].get("ruidos", "vfx_ruidos"))
	var valores := {"ruidos": ruidos, "elemento": ORDEM.find(el), "cor_a": carne["a"], "cor_b": carne["b"],
			"cor_luz": pal["energia"], "cor_miolo": pal["nucleo"], "cor_acento": pal["acento"],
			"claro": float(CORPOS[kind]["claro"]), "nitido": float(CORPOS[kind].get("nitido", 0.0)), "metros": metros, "fraco": d["fraco"], "olho_brando": float(CORPOS[kind].get("olho_brando", 0.0))}
	for nome in valores:
		_mat_corpo.set_shader_parameter(nome, valores[nome])
	var pele: Dictionary = _pele(kind, el)
	# as peças
	var mp := ShaderMaterial.new()
	mp.shader = SH_PECA
	mp.set_shader_parameter("ruidos", ruidos)
	mp.set_shader_parameter("cor_luz", pal["energia"])
	mp.set_shader_parameter("cor_miolo", pal["nucleo"])
	V._por_materia(mp, pal, {}, self, Vector3.INF)
	mp.set_shader_parameter("metros", metros)
	mp.set_shader_parameter("calor_base", float(carne["calor"]))
	mp.set_shader_parameter("nitido", float(CORPOS[kind].get("nitido", 0.0)))
	if el == "terra":
		# a rocha do corpo não puxa a cor do chão do lugar: é a mesma em todo bioma
		mp.set_shader_parameter("cor_a", carne["a"])
		mp.set_shader_parameter("cor_b", carne["b"])
		mp.set_shader_parameter("musgo", 0.35)
		mp.set_shader_parameter("cor_musgo", pal["acento"] * Color(0.34, 0.42, 0.24))
	elif el == "agua":
		mp.set_shader_parameter("cor_ponta", pal["acento"])
		mp.set_shader_parameter("ponta", 0.9 if not CORPOS[kind].has("nitido") else 0.3)
		mp.set_shader_parameter("facetas", false)
	elif el == "raio":
		mp.set_shader_parameter("cor_ponta", pal["energia"])
		mp.set_shader_parameter("ponta", 1.6)
	mp.set_meta("morte", SH_PECA_MORTE)
	_mats.append(mp)
	_malha_presa(pele["pecas"], mp, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	# as fitas
	for acesa in [true, false]:
		var m: ArrayMesh = pele["acesas" if acesa else "fitas"]
		if m == null:
			continue
		var mf := ShaderMaterial.new()
		mf.shader = SH_FITA_ACESA if acesa else SH_FITA
		mf.set_shader_parameter("ruidos", V._tex("vfx_ruidos"))
		mf.set_shader_parameter("cor_miolo", pal["nucleo"])
		mf.set_shader_parameter("cor_luz", pal["energia"])
		mf.set_shader_parameter("cor_borda", pal["borda"])
		mf.set_shader_parameter("cor_fumaca", pal["fumaca"])
		mf.set_shader_parameter("presa", float(CORPOS[kind].get("nitido", 0.0)))
		mf.render_priority = 1
		_mats.append(mf)
		_mats_fita.append(mf)
		_fitas.append(_malha_presa(m, mf, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF))
	# a corrente do sino é desenhada fora do corpo: pega a cor e a luz do elemento, senão fica de ferro
	_corrente = corpo.find_child("Corrente", true, false) as MultiMeshInstance3D
	if _corrente != null:
		_ferro = _corrente.material_override
		var elo := _ferro.duplicate() as StandardMaterial3D
		elo.albedo_color = (carne["a"] as Color).lerp(carne["b"], 0.6)
		elo.emission_enabled = true
		elo.emission = pal["energia"]
		elo.emission_energy_multiplier = float(carne["calor"])
		_corrente.material_override = elo
	if not C.baixa():
		_soltas(carne["part"], pal, corpo.altura)
	# a placa de vídeo já prepara, escondido, o desenho da morte (senão ela trava bem na hora)
	for par in [[malha.mesh, _mat_corpo], [pele["pecas"], mp]]:
		var mi := MeshInstance3D.new()
		mi.mesh = par[0]
		mi.material_override = par[1].duplicate()
		mi.material_override.shader = par[1].get_meta("morte")
		mi.visible = false
		add_child(mi)
		get_tree().create_timer(2.0).timeout.connect(mi.queue_free)


func _malha_presa(m: Mesh, mat: Material, sombra: int) -> MeshInstance3D:
	var malha: MeshInstance3D = _corpo.malha
	var mi := MeshInstance3D.new()
	mi.name = "Pele"
	# sem o contorno escuro dos inimigos (Util.realcar): o casco dele não acompanha pedra solta nem fita
	mi.add_to_group("sem_realce")
	mi.mesh = m
	mi.skin = malha.skin
	mi.material_override = mat
	mi.cast_shadow = sombra as GeometryInstance3D.ShadowCastingSetting
	mi.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8), Vector3(1.6, 1.7, 1.6))
	malha.get_parent().add_child(mi)
	mi.transform = malha.transform
	mi.skeleton = mi.get_path_to(malha.get_node(malha.skeleton))
	_presas.append(mi)
	return mi


## Troca de variante: leva junto as malhas presas no corpo. (Não dá para soltar no tree_exiting: a morte tira o corpo do
## colosso e o põe solto no mundo para se desfazer, e as peças vão com ele.)
func _tirar() -> void:
	for mi in _presas:
		if is_instance_valid(mi):
			mi.queue_free()
	if is_instance_valid(_corrente):
		_corrente.material_override = _ferro
	queue_free()


## O que se solta do corpo, em volta dele (nada na Qualidade baixa): brasas, fagulhas, gotas ou tufos que recebem a luz.
func _soltas(q: Dictionary, pal: Dictionary, alt: float) -> void:
	var k := alt / 12.0
	var p: CPUParticles3D
	match q["peca"]:
		"tufo":
			p = Basico.nuvem_sempre(q["cor"], 20, 1.0, float(q["tam"]) * k, float(q["vida"]), 0.0, float(q["alfa"]))
			add_child(p)
		"gota":
			p = C.emissor(self, "gota", false, float(q["tam"]) * k, 20, float(q["vida"]))
			p.one_shot = false
			p.explosiveness = 0.0
			p.local_coords = false
			p.color_ramp = C.rampa(0.55, true)
			p.color_initial_ramp = C.sorteio([pal["energia"], pal["nucleo"], pal["fumaca"]], [0.6, 0.2, 0.2])
		_:
			p = Basico.fagulhas_sempre(pal["energia"], 20, 1.0, float(q["tam"]) * k, 1.0, float(q["vida"]), q["peca"] == "brasa")
			add_child(p)
	_part = p
	p.position = Vector3(0, alt * 0.5, 0)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(alt * 0.22, alt * 0.38, alt * 0.22)
	p.spread = 60.0
	var sobe := float(q["sobe"])
	p.direction = Vector3.UP if sobe >= 0.0 else Vector3.DOWN
	p.initial_velocity_min = absf(sobe) * 0.4
	p.initial_velocity_max = absf(sobe)
	p.gravity = Vector3(0, float(q["grav"]), 0)
	p.emitting = true


func _process(delta: float) -> void:
	if _mat_corpo == null:
		return
	if _morrendo:
		var f := float(_mats_fita[0].get_shader_parameter("forca")) - delta * 2.0 if not _mats_fita.is_empty() else 0.0
		for m in _mats_fita:
			m.set_shader_parameter("forca", maxf(f, 0.0))
		if f <= 0.0:
			set_process(false)
		return
	if _corpo.malha.material_override != _mat_corpo:
		# a morte trocou os materiais para desfazer o corpo: as fitas voltam com o delas e se apagam em meio segundo
		_morrendo = true
		for i in _fitas.size():
			_fitas[i].material_override = _mats_fita[i]
			_mats_fita[i].set_shader_parameter("forca", 1.0)
		if _part != null:
			_part.emitting = false
		return
	var est = _mat_corpo.get_shader_parameter("est")
	var prep = _mat_corpo.get_shader_parameter("preparo")
	var dor = _mat_corpo.get_shader_parameter("brilho")
	for m in _mats:
		m.set_shader_parameter("est", est if est != null else Vector3.ZERO)
		m.set_shader_parameter("preparo", prep if prep != null else 0.0)
		m.set_shader_parameter("apanhou", dor if dor != null else 0.0)


# ---------------------------------------------------------------- montagem (uma vez por colosso e elemento)

## Lê o modelo: a malha do corpo com a pose de repouso guardada (CUSTOM0/1) e os pontos da pele por região.
static func _dados(kind: String, malha: MeshInstance3D, d: Dictionary) -> Dictionary:
	if _corpos.has(kind):
		return _corpos[kind]
	var a := malha.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var o: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	a[Mesh.ARRAY_CUSTOM0] = v.to_byte_array().to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = n.to_byte_array().to_float32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {},
			(Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	# o osso de cada vaga da pele
	var pele := malha.skin
	var esq := malha.get_node_or_null(malha.skeleton) as Skeleton3D
	var ossos := PackedStringArray()
	for i in pele.get_bind_count():
		var nome := String(pele.get_bind_name(i))
		if nome == "" and esq != null:
			nome = esq.get_bone_name(pele.get_bind_bone(i))
		ossos.append(nome)
	var alt := float(d["alt_arq"])
	var teto := float(CORPOS[kind].get("teto", 9.0)) * alt
	var fraco: Vector3 = d.get("brasa", Vector3(0, -9, 0))
	var reg := {"alto": PackedInt32Array(), "costas": PackedInt32Array(), "braco": PackedInt32Array(), "cabeca": PackedInt32Array(),
		"baixo": PackedInt32Array(), "perna": PackedInt32Array(), "pele": PackedInt32Array(), "casco": PackedInt32Array(), "beira": PackedInt32Array()}
	var tronco := -1
	for i in ossos.size():
		if ossos[i] == "peito" or (tronco < 0 and ossos[i] == "corpo"):
			tronco = i
	# o rosto fica livre: nada grande cresce na frente nem dos lados da cabeça
	var rosto := Vector3(0, -9, 0)
	var iq := ossos.find("cabeca")
	if iq >= 0:
		var soma := Vector3.ZERO
		var conta := 0
		for i in range(0, v.size(), 3):
			if o[i * 4] == iq and w[i * 4] > 0.6:
				soma += v[i]
				conta += 1
		if conta > 0:
			rosto = soma / conta
	for i in v.size():
		var p := v[i]
		var ate_fraco := p.distance_squared_to(fraco)
		if ate_fraco < 0.011 or p.y > teto:
			continue  # a brasa das costas fica livre: é onde se bate
		var maior := 0
		for j in range(1, 4):
			if w[i * 4 + j] > w[i * 4 + maior]:
				maior = j
		var osso := ossos[o[i * 4 + maior]]
		var nn := n[i]
		var h := p.y / alt
		if osso.begins_with("olho") or osso.begins_with("maca") or osso.begins_with("fuso"):
			continue
		reg["pele"].append(i)
		var braco := osso.begins_with("braco") or osso.begins_with("mao") or osso.begins_with("garra")
		if osso == "cabeca":
			if nn.y > 0.3 and nn.z < 0.35:
				reg["cabeca"].append(i)
		elif braco:
			if nn.y < -0.45 and h > 0.15:
				reg["baixo"].append(i)
			elif nn.y > -0.1 and h > 0.2 and (absf(nn.x) > 0.3 or nn.y > 0.3):
				reg["braco"].append(i)
		elif osso.begins_with("perna") or osso.begins_with("pata") or osso.begins_with("pe_") or osso == "pe":
			if nn.y > 0.0 and h > 0.08:
				reg["perna"].append(i)
		else:
			if osso in ["corpo", "abdome"] and h > 0.3 and ate_fraco > 0.03 and not (absf(p.x) < 0.11 and p.z > 0.05):
				# o casco do Carapaçu (e o casulo do Tecelão): a parte de cima, em volta do castelo, e a beira, de onde o que é líquido cai (os olhos ficam livres)
				if nn.y > 0.2:
					reg["casco"].append(i)
				elif nn.y > -0.4:
					reg["beira"].append(i)
			var no_rosto := p.distance_squared_to(rosto) < 0.024 and p.z > rosto.z - 0.05
			if nn.z < -0.35 and h > 0.34 and nn.y > -0.3 and ate_fraco > 0.026:
				reg["costas"].append(i)
			if nn.y > 0.12 and nn.z < 0.3 and h > 0.5 and not no_rosto:
				reg["alto"].append(i)
			elif nn.y < -0.5 and h > 0.25:
				reg["baixo"].append(i)
	_corpos[kind] = {"malha": m, "v": v, "n": n, "o": o, "w": w, "reg": reg, "fraco": fraco, "alt": alt, "tronco": maxi(tronco, 0)}
	return _corpos[kind]


## As cores do corpo de um colosso num elemento (também das pedras que se soltam dele).
static func cores_da_carne(kind: String, el: String) -> Dictionary:
	return CARNE[el].merged(CORPOS[kind].get("carne", {}).get(el, {}), true)


static func _pele(kind: String, el: String) -> Dictionary:
	var k := kind + "|" + el
	if _peles.has(k):
		return _peles[k]
	var d: Dictionary = _corpos[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var mt := Monte.new()
	mt.pe_fino = CORPOS[kind].has("nitido")
	var pontas: Array = []
	var esc := float(CORPOS[kind]["tam"])
	for g in PECAS_DE.get(CORPOS[kind].get("arranjo", kind), PECAS)[el]:
		_grupo(d, g, mt, rng, esc, float(CORPOS[kind]["volta"]), pontas)
	var acesas := Tiras.new()
	var foscas := Tiras.new()
	for f in FITAS_DE.get(CORPOS[kind].get("arranjo", kind), FITAS)[el]:
		_grupo_fitas(d, f, acesas if int(f["jeito"]) in ACESAS else foscas, rng, float(CORPOS[kind]["volta"]), pontas, 2 if CORPOS[kind].has("nitido") else 1)
	_peles[k] = {"pecas": mt.malha(), "acesas": acesas.malha(), "fitas": foscas.malha()}
	return _peles[k]


## Sorteia pontos da pele de uma região, longe uns dos outros.
static func _pontos(d: Dictionary, onde: String, qtd: int, rng: RandomNumberGenerator, longe: float) -> Array:
	var todos: PackedInt32Array = d["reg"].get(onde, PackedInt32Array())
	var v: PackedVector3Array = d["v"]
	var r: Array = []
	if todos.is_empty():
		return r
	for tentativa in qtd * 28:
		var i := todos[rng.randi() % todos.size()]
		# um de cada lado do corpo, para a silhueta não pender
		var ok := signf(v[i].x) == (1.0 if r.size() % 2 == 0 else -1.0) or tentativa % 28 > 20
		for j in r:
			if not ok or v[j].distance_to(v[i]) < longe:
				ok = false
				break
		if ok:
			r.append(i)
			if r.size() >= qtd:
				break
		if tentativa % 28 == 27:
			longe *= 0.93
	return r


static func _grupo(d: Dictionary, g: Dictionary, mt: Monte, rng: RandomNumberGenerator, esc: float, volta: float, pontas: Array) -> void:
	var v: PackedVector3Array = d["v"]
	var n: PackedVector3Array = d["n"]
	var tam: Array = g["tam"]
	var larg := float(g["larg"])
	if String(g["onde"]) == "volta":
		# pedras soltas no ar em volta dos ombros
		for i in int(g["grupos"]):
			var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / float(g["grupos"]) + 0.6
			var r := volta * rng.randf_range(1.0, 1.4)
			var h := float(d["alt"]) * rng.randf_range(0.5, 1.02)
			for j in rng.randi_range(int(g["qtd"][0]), int(g["qtd"][1])):
				var t := rng.randf_range(float(tam[0]), float(tam[1])) * (1.0 if j == 0 else 0.45)
				var p := Vector3(cos(a) * r, h, sin(a) * r) + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.06 * j
				mt.peca("pedregulho", p, Vector3(rng.randf_range(-1, 1), 1, rng.randf_range(-1, 1)).normalized(), t, larg, [int(d["tronco"]), 0, 0, 0], [1.0, 0.0, 0.0, 0.0], rng, 2.0)
		return
	var centros := _pontos(d, g["onde"], int(g["grupos"]), rng, 0.17)
	var regiao: PackedInt32Array = d["reg"].get(g["onde"], PackedInt32Array())
	for ci in centros.size():
		var c: int = centros[ci]
		var maior := rng.randf_range(float(tam[0]), float(tam[1])) * esc
		var qtd := rng.randi_range(int(g["qtd"][0]), int(g["qtd"][1]))
		var perto := maior * clampf(larg * 1.3, 0.25, 0.8)
		var usados: Array = [c]
		for tentativa in 160:
			if usados.size() >= qtd:
				break
			var i := regiao[rng.randi() % regiao.size()]
			var dist := v[i].distance_to(v[c])
			if dist < perto and dist > perto * 0.35 and n[i].dot(n[c]) > 0.0:
				usados.append(i)
		for j in usados.size():
			var i: int = usados[j]
			var t := maior if j == 0 else maior * rng.randf_range(0.36, 0.68)
			var cima := float(g.get("cima", 0.0))
			var dir := (n[i] * (1.0 - absf(cima) * 0.6) + Vector3(0, cima, 0)).normalized()
			if j > 0:
				dir = (dir + (v[i] - v[c]).normalized() * float(g.get("abre", 0.5))).normalized()
			dir = (dir + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.12).normalized()
			var ossos := [d["o"][i * 4], d["o"][i * 4 + 1], d["o"][i * 4 + 2], d["o"][i * 4 + 3]]
			var pesos := [d["w"][i * 4], d["w"][i * 4 + 1], d["w"][i * 4 + 2], d["w"][i * 4 + 3]]
			match String(g["forma"]):
				"garra":
					# curva para fora e volta para a frente, como perna de aranha
					var fora := Vector3(signf(v[i].x + 0.001) * 0.6, 0.0, 0.15)
					var puxa := (fora - dir * 0.2 + Vector3(0, -0.75, 0.75)) * 0.9
					if g.has("fecha"):  # abraça o castelo (ou, para baixo, a barriga): costela em vez de perna
						puxa = (Vector3(-v[i].x, 0.0, -0.08 - v[i].z).normalized() * 0.8 + Vector3(0, 0.35 * signf(cima), 0)) * float(g["fecha"])
					var ponta := mt.garra(v[i], dir, t, t * larg, puxa, ossos, pesos, rng, 1.0)
					pontas.append([ponta, ossos, pesos])
				"coral":
					mt.coral(v[i], dir, t, t * larg, ossos, pesos, rng)
				"galho":
					mt.galho(v[i] - dir * t * 0.05, dir, t * 0.6, t * larg, ossos, pesos, rng, rng.randf(), 0.0, 2)
				_:
					mt.peca(g["forma"], v[i], dir, t, larg * rng.randf_range(0.85, 1.2), ossos, pesos, rng, 0.0)
					if g.get("pontas", false):
						pontas.append([v[i] + dir * t * 0.95, ossos, pesos])


static func _grupo_fitas(d: Dictionary, f: Dictionary, tr: Tiras, rng: RandomNumberGenerator, volta: float, pontas: Array, trechos: int) -> void:
	var v: PackedVector3Array = d["v"]
	var n: PackedVector3Array = d["n"]
	var j := int(f["jeito"])
	var qtd := int(f["qtd"])
	var larg := float(f["larg"])
	var comp := func() -> float: return rng.randf_range(float(f["comp"][0]), float(f["comp"][1]))
	if j == 6:
		for i in qtd:
			var h := float(d["alt"]) * lerpf(0.3, 0.82, (i + 0.5) / qtd)
			tr.fita(Vector3(0, h, 0), Vector3.UP, [int(d["tronco"]), 0, 0, 0], [1.0, 0.0, 0.0, 0.0], (i + 0.3) / qtd, volta * 12.0 * rng.randf_range(1.05, 1.3), 6, larg * rng.randf_range(0.8, 1.3), 34)
		return
	if String(f["onde"]) == "pontas":
		for i in qtd:
			if pontas.size() < 2:
				return
			var a: Array = pontas[rng.randi() % pontas.size()]
			var melhor: Array = []
			for t in 8:
				var b: Array = pontas[rng.randi() % pontas.size()]
				var dist: float = a[0].distance_to(b[0])
				if dist > 0.08 and (melhor.is_empty() or dist < a[0].distance_to(melhor[0])):
					melhor = b
			if not melhor.is_empty():
				tr.arco(a, melhor, rng.randf(), comp.call(), larg * rng.randf_range(0.8, 1.2), 12 * trechos)
		return
	for i in _pontos(d, f["onde"], qtd, rng, 0.09):
		var ossos := [d["o"][i * 4], d["o"][i * 4 + 1], d["o"][i * 4 + 2], d["o"][i * 4 + 3]]
		var pesos := [d["w"][i * 4], d["w"][i * 4 + 1], d["w"][i * 4 + 2], d["w"][i * 4 + 3]]
		if j == 3:
			# arco curto de um ponto da pele a outro ali perto
			for t in 60:
				var k: int = d["reg"]["pele"][rng.randi() % d["reg"]["pele"].size()]
				var dist := v[i].distance_to(v[k])
				if dist > 0.1 and dist < 0.22:
					var o2 := [d["o"][k * 4], d["o"][k * 4 + 1], d["o"][k * 4 + 2], d["o"][k * 4 + 3]]
					var w2 := [d["w"][k * 4], d["w"][k * 4 + 1], d["w"][k * 4 + 2], d["w"][k * 4 + 3]]
					tr.arco([v[i] + n[i] * 0.02, ossos, pesos], [v[k] + n[k] * 0.02, o2, w2], rng.randf(), comp.call(), larg, 12 * trechos)
					break
			continue
		tr.fita(v[i] - n[i] * 0.004, n[i], ossos, pesos, rng.randf(), comp.call(), j, larg * rng.randf_range(0.75, 1.25), (7 if j != 2 else 5) * trechos)


## Junta peças numa malha só, com os ossos do ponto da pele onde cada uma nasce.
class Monte extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var r := PackedFloat32Array()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var i := PackedInt32Array()
	var pe_fino := false  # a parte enterrada afina: onde a pele faz curva ela aparece, e cortada reta parece encostada, não brotada
	static var _fontes := {}

	func _fonte(forma: String) -> Dictionary:
		var chave := forma + "|fino" if pe_fino else forma
		if not _fontes.has(chave):
			var a := (load("res://assets/efeitos/malhas/%s.res" % forma) as Mesh).surface_get_arrays(0)
			var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			if forma.begins_with("pedregulho") or forma.begins_with("lasca") or forma == "bloco":
				# as redondas vêm centradas: viram "pé em −0,35 e topo em 1", como espinho e cristal
				var meio := 0.9 if forma == "pedregulho" else 0.5
				for k in vs.size():
					vs[k] = Vector3(vs[k].x / meio * 0.5, vs[k].y / meio * 0.675 + 0.325, vs[k].z / meio * 0.5)
			else:
				for k in vs.size():
					var l := (0.55 if pe_fino and vs[k].y < 0.0 else 1.0) / 0.55
					vs[k] = Vector3(vs[k].x * l, vs[k].y, vs[k].z * l)
			_fontes[chave] = {"v": vs, "n": a[Mesh.ARRAY_NORMAL], "c": a[Mesh.ARRAY_COLOR], "i": a[Mesh.ARRAY_INDEX]}
		return _fontes[chave]

	## `tam` = altura fora da pele, `larg` = largura pela altura (fração do colosso). `solta` = 2: flutua.
	func peca(forma: String, p: Vector3, dir: Vector3, tam: float, larg: float, ossos: Array, pesos: Array, rng: RandomNumberGenerator, solta: float) -> void:
		if forma in ["cristal", "lasca"]:
			forma += "_%d" % (rng.randi() % 3)
		elif forma == "espinho":
			forma += "_%d" % (rng.randi() % 4)
		var f := _fonte(forma)
		var lado := dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
		if lado.length() < 0.5:
			lado = dir.cross(Vector3.RIGHT).normalized()
		var frente := lado.cross(dir)
		var l := tam * larg
		# rocha não é bola nem dado: cada uma com os lados de um jeito
		var torto := 0.0 if forma.begins_with("cristal") else 0.3
		var b := Basis(lado * l * rng.randf_range(1.0 - torto, 1.0 + torto), dir * tam, frente * l * rng.randf_range(1.0 - torto, 1.0 + torto))
		var de := v.size()
		var vs: PackedVector3Array = f["v"]
		var novos: PackedVector3Array = Transform3D(b, p) * vs
		v.append_array(novos)
		var bn := Basis(lado, dir, frente)
		n.append_array(Transform3D(bn, Vector3.ZERO) * (f["n"] as PackedVector3Array))
		var cs: PackedColorArray = f["c"]
		var sorte := rng.randf()
		var jeito := solta + clampf(sorte, 0.02, 0.98) if solta > 0.0 else 0.0
		for k in vs.size():
			c.append(Color(cs[k].r, cs[k].g, cs[k].b, sorte))
			u.append(Vector2(clampf((vs[k].y + 0.35) / 1.35, 0.0, 1.0), jeito))
			_por(novos[k], l, ossos, pesos)
		for k in f["i"]:
			i.append(de + k)

	func _por(p: Vector3, l: float, ossos: Array, pesos: Array) -> void:
		r.append(p.x)
		r.append(p.y)
		r.append(p.z)
		r.append(l * 12.0)
		o.append(ossos[0])
		o.append(ossos[1])
		o.append(ossos[2])
		o.append(ossos[3])
		w.append(pesos[0])
		w.append(pesos[1])
		w.append(pesos[2])
		w.append(pesos[3])

	## Tubo que afina e curva (garra de sombra, galho de coral). `puxa` muda a direção ao longo do caminho.
	func tubo(p: Vector3, dir: Vector3, comp: float, raio: float, puxa: Vector3, ossos: Array, pesos: Array, sorte: float, solta: float, segs: int, lados: int, bojo: float, h0: float, h1: float) -> Vector3:
		var de := v.size()
		var pos := p - dir * comp * 0.06
		var rumo := dir
		var lado := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		for s in segs + 1:
			var k := float(s) / segs
			var frente := lado.cross(rumo).normalized()
			lado = rumo.cross(frente).normalized()
			var esp := raio * (pow(1.0 - k, 0.8) + bojo * (0.55 + 0.5 * sin(k * 9.0 + sorte * 20.0)) * (1.0 - k * 0.2))
			for l in lados:
				var a := TAU * l / lados + k * 1.6
				var fora := lado * cos(a) + frente * sin(a)
				var q := pos + fora * maxf(esp, raio * 0.04)
				v.append(q)
				n.append(fora)
				c.append(Color(1.0, 0.5, lerpf(h0, h1, k), sorte))
				u.append(Vector2(lerpf(h0, h1, k), solta))
				_por(q, 0.02, ossos, pesos)
			pos += rumo * comp / segs
			rumo = (rumo + puxa * k / segs * 2.2).normalized()
		for s in segs:
			for l in lados:
				var a0 := de + s * lados + l
				var a1 := de + s * lados + (l + 1) % lados
				i.append_array(PackedInt32Array([a0, a1, a0 + lados, a1, a1 + lados, a0 + lados]))
		if bojo > 0.0:
			# ponta redonda
			var topo := v.size()
			v.append(pos)
			n.append(rumo)
			c.append(Color(1.0, 0.5, h1, sorte))
			u.append(Vector2(h1, solta))
			_por(pos, 0.02, ossos, pesos)
			for l in lados:
				i.append_array(PackedInt32Array([de + segs * lados + l, de + segs * lados + (l + 1) % lados, topo]))
		return pos

	func garra(p: Vector3, dir: Vector3, comp: float, raio: float, puxa: Vector3, ossos: Array, pesos: Array, rng: RandomNumberGenerator, solta: float) -> Vector3:
		return tubo(p, dir, comp, raio, puxa, ossos, pesos, rng.randf(), rng.randf_range(0.02, 0.98) if solta > 0.0 else 0.0, 11, 5, 0.0, 0.0, 1.0)

	func coral(p: Vector3, dir: Vector3, comp: float, raio: float, ossos: Array, pesos: Array, rng: RandomNumberGenerator) -> void:
		var sorte := rng.randf()
		var torto := Vector3(rng.randf_range(-1, 1), rng.randf_range(0, 1), rng.randf_range(-1, 1)) * 0.5
		tubo(p, dir, comp, raio, torto, ossos, pesos, sorte, 0.0, 6, 6, 0.42, 0.0, 1.0)
		for g in 3:
			var k := 0.3 + 0.2 * g
			var lado := dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
			tubo(p + dir * comp * k, (dir * 0.6 + lado).normalized(), comp * rng.randf_range(0.3, 0.5), raio * 0.7, dir * 0.8, ossos, pesos, sorte, 0.0, 4, 5, 0.42, k, 1.0)

	## Coral de galhos: cada um engrossa um nada no nó, procura a luz lá em cima, acaba redondo e se abre em outros dois ou três.
	func galho(p: Vector3, dir: Vector3, comp: float, raio: float, ossos: Array, pesos: Array, rng: RandomNumberGenerator, sorte: float, pe: float, nivel: int) -> void:
		var de := v.size()
		var pos := p
		var rumo := dir
		var lado := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var puxa := Vector3(rng.randf_range(-0.6, 0.6), 0.5, rng.randf_range(-0.6, 0.6))
		var topo := lerpf(pe, 1.0, 0.45) if nivel > 0 else 1.0
		var nos: Array = []
		for s in 6:
			var k := s / 5.0
			var frente := lado.cross(rumo).normalized()
			lado = rumo.cross(frente).normalized()
			var esp := raio * lerpf(1.0, 0.72, k) * (1.0 + 0.16 * sin(k * 11.0 + sorte * 30.0 + nivel)) * (0.62 if s == 5 else 1.0)
			for l in 6:
				var a := TAU * l / 6.0
				var fora := lado * cos(a) + frente * sin(a)
				var q := pos + fora * esp
				v.append(q)
				n.append((fora + rumo * (0.9 if s == 5 else 0.0)).normalized())
				c.append(Color(1.0, 0.5, lerpf(pe, topo, k), sorte))
				u.append(Vector2(lerpf(pe, topo, k), 0.0))
				_por(q, 0.02, ossos, pesos)
			nos.append([pos, rumo, lado, frente])
			if s < 5:
				pos += rumo * comp / 5.0
				rumo = (rumo + puxa * 0.16).normalized()
		for s in 5:
			for l in 6:
				var a0 := de + s * 6 + l
				var a1 := de + s * 6 + (l + 1) % 6
				i.append_array(PackedInt32Array([a0, a1, a0 + 6, a1, a1 + 6, a0 + 6]))
		var ponta := v.size()
		v.append(pos + rumo * raio * 0.42)
		n.append(rumo)
		c.append(Color(1.0, 0.5, topo, sorte))
		u.append(Vector2(topo, 0.0))
		_por(pos, 0.02, ossos, pesos)
		for l in 6:
			i.append_array(PackedInt32Array([de + 30 + l, de + 30 + (l + 1) % 6, ponta]))
		if nivel <= 0:
			return
		var giro := rng.randf() * TAU
		for g in rng.randi_range(2, 3):
			var no: Array = nos[mini(2 + g, 5)]
			var a := giro + g * 2.4
			var para: Vector3 = (no[2] * cos(a) + no[3] * sin(a)) * rng.randf_range(0.6, 0.95) + no[1]
			galho(no[0], para.normalized(), comp * rng.randf_range(0.5, 0.75), raio * 0.74, ossos, pesos, rng, sorte, lerpf(pe, topo, (2 + g) / 5.0), nivel - 1)

	func malha() -> ArrayMesh:
		if v.is_empty():
			return null
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV2] = u
		a[Mesh.ARRAY_CUSTOM0] = r
		a[Mesh.ARRAY_BONES] = o
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m


## Fitas: todos os vértices nascem no ponto da pele; quem as estica é o shader.
class Tiras extends RefCounted:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var r := PackedFloat32Array()
	var o := PackedInt32Array()
	var w := PackedFloat32Array()
	var i := PackedInt32Array()

	func _linha(p: Vector3, nn: Vector3, k: float, s: float, comp: float, jeito: int, larg: float, ossos: Array, pesos: Array) -> void:
		for lado in [-1.0, 1.0]:
			v.append(p)
			n.append(nn)
			u.append(Vector2(lado, k))
			r.append_array(PackedFloat32Array([s, comp, float(jeito), larg]))
			o.append_array(PackedInt32Array(ossos))
			w.append_array(PackedFloat32Array(pesos))

	func _costura(de: int, segs: int) -> void:
		for s in segs:
			var a := de + s * 2
			i.append_array(PackedInt32Array([a, a + 2, a + 1, a + 1, a + 2, a + 3]))

	func fita(p: Vector3, nn: Vector3, ossos: Array, pesos: Array, s: float, comp: float, jeito: int, larg: float, segs: int) -> void:
		var de := v.size()
		for k in segs + 1:
			_linha(p, nn, float(k) / segs, s, comp, jeito, larg, ossos, pesos)
		_costura(de, segs)

	## De um ponto a outro: os ossos dos dois se misturam no caminho, então o arco acompanha os braços.
	func arco(a: Array, b: Array, s: float, comp: float, larg: float, segs: int) -> void:
		var de := v.size()
		var rumo: Vector3 = (b[0] - a[0]).normalized()
		for k in segs + 1:
			var t := float(k) / segs
			var soma := {}
			for j in 4:
				soma[a[1][j]] = float(soma.get(a[1][j], 0.0)) + float(a[2][j]) * (1.0 - t)
				soma[b[1][j]] = float(soma.get(b[1][j], 0.0)) + float(b[2][j]) * t
			var ordem: Array = soma.keys()
			ordem.sort_custom(func(x, y): return soma[x] > soma[y])
			var os := [0, 0, 0, 0]
			var ps := [0.0, 0.0, 0.0, 0.0]
			var tot := 0.0
			for j in mini(4, ordem.size()):
				os[j] = int(ordem[j])
				ps[j] = float(soma[ordem[j]])
				tot += ps[j]
			for j in 4:
				ps[j] = ps[j] / maxf(tot, 0.0001)
			_linha((a[0] as Vector3).lerp(b[0], t), rumo, t, s, comp, 3, larg, os, ps)
		_costura(de, segs)

	func malha() -> ArrayMesh:
		if v.is_empty():
			return null
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_CUSTOM0] = r
		a[Mesh.ARRAY_BONES] = o
		a[Mesh.ARRAY_WEIGHTS] = w
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		return m
