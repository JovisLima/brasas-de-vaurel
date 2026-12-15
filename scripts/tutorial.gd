## Tutorial curto no hub, guiado pela Pipa Faísca (aprendiz de sineira).
## Roda só na preparação, para o jogador local. Na primeira temporada a Pipa se oferece sozinha;
## depois dá para repetir falando com ela. Cada passo termina por um evento do main ou por uma checagem.
extends Node

const PASSOS := [
	{"id": "coletar", "texto": "Golpeie uma árvore ou pedra (Espaço ou clique) para juntar material.",
		"feito": "Isso! Tudo o que você coleta vai para o estoque da vila."},
	{"id": "ivo", "texto": "Fale com Ivo Malho, o ferreiro (E), para ver as armas.",
		"feito": "Ivo forja armas e a Nena faz armaduras. As oficinas deles melhoram com material."},
	{"id": "muro", "texto": "Aperte B para erguer um muro (%s).",
		"feito": "Muros seguram os Enfumados longe do Sino-Brasa. T ergue uma torre-brasa."},
	{"id": "bau", "texto": "Abra o Baú da Partida (E) e escolha o que levar.",
		"feito": "Boa escolha. O Espelho d'Água, ao lado, muda sua aparência."},
	{"id": "sino", "texto": "Toque o Sino-Brasa (E) para começar o Dia 1.",
		"feito": "À noite, proteja o sino. Quando um colosso surgir, siga a seta do minimapa e vá ao encontro dele!"},
]

var main
## Passo atual (-1 = tutorial parado).
var passo := -1
var _base_material := 0
var _base_muros := 0


func ativo() -> bool:
	return passo >= 0


func comecar() -> void:
	passo = 0
	_iniciar_passo()


func parar() -> void:
	passo = -1
	main.hud.set_objetivo("")


func concluir() -> void:
	parar()
	Save.account["tutorial"] = true
	Save.save_account()


func texto_atual() -> String:
	if not ativo():
		return ""
	var t: String = PASSOS[passo]["texto"]
	if PASSOS[passo]["id"] == "muro":
		t = t % Game.cost_text("muro")
	return "Pipa (%d/%d): %s" % [passo + 1, PASSOS.size(), t]


func _iniciar_passo() -> void:
	_base_material = int(Game.stock.get("madeira", 0)) + int(Game.stock.get("pedra", 0))
	_base_muros = _contar_muros()
	main.hud.set_objetivo(texto_atual())


func _contar_muros() -> int:
	var n := 0
	for s in main.get_tree().get_nodes_in_group("structures"):
		if s.kind == "muro":
			n += 1
	return n


## Avisos do main: "ivo", "bau", "sino".
func evento(id: String) -> void:
	if ativo() and PASSOS[passo]["id"] == id:
		_avancar()


func _avancar() -> void:
	var p: Dictionary = PASSOS[passo]
	Fx.play("bau")
	main.hud.toast("Pipa: " + String(p["feito"]))
	passo += 1
	if passo >= PASSOS.size():
		concluir()
	else:
		_iniciar_passo()


func _process(_delta: float) -> void:
	if not ativo() or main == null:
		return
	if not main.preparo and PASSOS[passo]["id"] != "sino":
		parar()
		return
	match PASSOS[passo]["id"]:
		"coletar":
			if int(Game.stock.get("madeira", 0)) + int(Game.stock.get("pedra", 0)) > _base_material:
				_avancar()
		"muro":
			if _contar_muros() > _base_muros:
				_avancar()
