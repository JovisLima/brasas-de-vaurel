## A aba Loja: as capas e as pinturas de arma, com o preço em Lascas de Sino, vistas no próprio personagem antes de
## comprar. É a aba Personagem só com os enfeites.
extends "res://scripts/aba_personagem.gd"


func montar() -> void:
	super()
	secoes = ["capa", "pintura"]
	vendendo = true
	_titulo.text = "Loja de Vaurel"


func _secao_enfeite() -> void:
	super()
	if provando == "":
		_pe.add_child(Pecas.paragrafo(Game.com_teclas("Capas e pinturas são só enfeite. {clicar} numa para ver em você."), 16))
		_pe.add_child(Pecas.paragrafo("Toda partida rende Lascas de Sino, ganha ou perdida: 5, mais 1 por noite e 5 por colosso, e mais 20 na vitória.", 15))
