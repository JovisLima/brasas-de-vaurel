## Acabamento fosco de um bioma (ver arte_fosca.gd e assets/arte/arte_fosca.tres).
## Cada campo aparece no Inspector da Godot ao abrir o arquivo .tres e clicar no bioma.
@tool
extends Resource

## Nome do bioma, igual às chaves de main.BIOMAS (vila, campina, bosque, pedreira, salinas, canion, cinzas, gelo, charco).
@export var bioma := ""

@export_group("Acabamento")
## Rugosidade das superfícies deste bioma (pedra, solo, madeira, vegetação). Fosco: 0,85–0,95.
@export_range(0.5, 1.0, 0.01) var rugosidade := 0.9
## Brilho especular. Fosco: 0,08–0,16 (acima de 0,25 começa a parecer plástico).
@export_range(0.0, 0.5, 0.01) var especular := 0.12

@export_group("Cobertura (o que assenta por cima)")
## Cor do que cobre as faces viradas para cima: musgo, cinza, geada, poeira de sal ou de cânion.
@export var cobertura_cor := Color(0.36, 0.42, 0.24)
## Quanto a cobertura aparece (0 = nada, 1 = tudo que está virado para cima).
@export_range(0.0, 1.0, 0.01) var cobertura_forca := 0.3

@export_group("Quebra de repetição")
## Quanto o tom varia em manchas grandes presas ao mundo (world_pos.xz): esconde cópias iguais lado a lado.
@export_range(0.0, 0.6, 0.01) var variacao_forca := 0.18
## Claridade geral dos objetos neste bioma (1 = como vieram; menos escurece, mais clareia).
@export_range(0.6, 1.4, 0.01) var claridade := 1.0
