## A aba Loja: os trajes de classe, os visuais de armadura e de armas, as capas e as pinturas, com o preço em Lascas de Sino, vistos no próprio
## personagem antes de comprar. Os visuais de conquista também aparecem, com o que falta fazer para ganhar. É a aba Personagem só com os enfeites.
extends "res://scripts/aba_personagem.gd"


func montar() -> void:
	super()
	secoes = ["traje", "conjunto", "pintura", "capa"]
	vendendo = true
	_titulo.text = "Loja de Vaurel"


func _secao_enfeite() -> void:
	super()
	if provando == "":
		_pe.add_child(Pecas.paragrafo(Game.com_teclas("Tudo aqui é só enfeite: não muda vida, defesa nem dano. {clicar} num para ver em você."), 16))
		_pe.add_child(Pecas.paragrafo("Toda partida rende Lascas de Sino, ganha ou perdida: 5, mais 1 por noite e 5 por colosso, e mais 20 na vitória.", 15))
