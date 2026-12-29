## O que da HUD aparece agora. O que é urgente (vida, habilidades, Sino, relógio, mapa, colosso, avisos) fica sempre; o resto
## entra na hora em que serve e sai sozinho. Segurar "ver_tudo" (Alt; no controle, RB + Select) mostra tudo, e "Informações na tela" nas Opções desliga
## esta arrumação. Só mexe na tela de cada um. Bloco novo na HUD: decidir a regra dele em `passo`.
extends RefCounted

const Movimento = preload("res://scripts/movimento.gd")

## Quanto cada coisa fica na tela depois de mudar (s).
const OBJETIVO_S := 10.0
const ESTOQUE_S := 6.0
const MELHORIA_S := 10.0
const EVENTO_S := 8.0
const EQUIPAMENTO_S := 8.0
## A dica das teclas, no canto, a cada vez que se entra na partida.
const DICA_S := 90.0
## Eventos que não pedem nada de quem está lutando: de noite só aparecem quando mudam.
const DE_DIA := ["pedido", "desafio", "tempo"]
## Mochila com esta parte dos espaços ocupada já merece o aviso.
const MOCHILA_CHEIA := 0.75

var hud
var relogio := 0.0
## Espaços da HUD que agora ficam de fora ({espaço: true}); hud.mostrar_aos_poucos respeita.
var fora := {}
## A dica das teclas cabe agora?
var dica := true
var _ate := {}
var _antes := {}
var _quer := {}


func _init(a_hud) -> void:
	hud = a_hud


## Deixa `bloco` na tela por mais `s` segundos.
func acordar(bloco: String, s: float) -> void:
	_ate[bloco] = maxf(float(_ate.get(bloco, 0.0)), relogio + s)


func acordado(bloco: String) -> bool:
	return relogio < float(_ate.get(bloco, 0.0))


## Acorda o bloco quando `valor` é outro.
func mudou(bloco: String, valor, s: float) -> void:
	if not _antes.has(bloco) or _antes[bloco] != valor:
		_antes[bloco] = valor
		acordar(bloco, s)


func tudo() -> bool:
	return bool(Game.settings.get("hud_completa", false)) or Input.is_action_pressed("ver_tudo")


## Depois de a HUD receber o estado `d` (hud.set_estado). Sem os campos novos, vale um dia calmo na vila.
func passo(d: Dictionary) -> void:
	var completa := tudo()
	var perigo: bool = d["fase"] == "Noite" or bool(d.get("perigo", false))
	var na_vila: bool = d.get("na_vila", true)
	var novato: bool = hud.aos_poucos

	# objetivo: o título fica; a explicação só quando muda. A de quem está aprendendo não sai.
	var titulo: String = hud.objetivo_titulo.text
	mudou("objetivo", titulo if perigo else titulo + hud.objetivo_padrao.text, OBJETIVO_S)
	hud.explicar_objetivo(completa or novato or not bool(d.get("jogando", true)) or acordado("objetivo"))

	# estoque: de dia; na luta, quando muda ou diante de algo da vila que pode pedir material
	ver(hud.stock_box, completa or not perigo or acordado("estoque") or (na_vila and hud.prompt_label.text != ""))
	ver(hud.mochila_label, completa or novato or Game.fator_peso(null) > 0.0 or Game.espacos_usados(null) >= Game.MOCHILA_ESPACOS * MOCHILA_CHEIA)

	# melhorias: de dia na vila, que é onde se gasta; fora dela, só quando surge uma nova
	var ids := {}
	for e in d.get("melhorias", []):
		ids[e["id"]] = true
		if not (_antes.get("melhorias", {}) as Dictionary).has(e["id"]):
			acordar("melhorias", MELHORIA_S)
	_antes["melhorias"] = ids
	hud.janela_melhorias.guardar(not (completa or acordado("ver_melhorias") or not perigo and (na_vila or acordado("melhorias"))))

	# eventos: de noite, só os que mudam a luta
	var eventos: Array = d.get("eventos", [])
	for e in eventos:
		if e["id"] in DE_DIA:
			mudou("evento_" + String(e["id"]), String(e["nome"]) + String(e["canto"]), EVENTO_S)
	if perigo and not completa and not acordado("ver_eventos"):
		eventos = eventos.filter(func(e): return not e["id"] in DE_DIA or acordado("evento_" + String(e["id"])))
	hud.janela_eventos.atualizar(eventos)

	# o que veste e come: o efeito já está na faixa de ícones, então o espaço aparece ao trocar
	fora.clear()
	for s in [hud.slot_armadura, hud.slot_traje, hud.slot_comida]:
		if s.dica != "":
			mudou("espaco_%d" % s.get_instance_id(), s.dica, EQUIPAMENTO_S)
		if not completa and (s.dica == "" or not acordado("espaco_%d" % s.get_instance_id())):
			fora[s] = true
	if not completa and (perigo or int(d.get("pontos", 0)) <= 0):
		fora[hud.slot_arvore] = true

	dica = completa or novato or hud.help.visible or relogio < DICA_S
	hud.ver_dica()


## Mostra ou esconde com uma passagem curta.
func ver(n: Control, sim: bool) -> void:
	if _quer.get(n, n.visible) == sim:
		return
	_quer[n] = sim
	if sim:
		n.visible = true
		Movimento.clarear(n)
	else:
		Movimento.sair(n, func() -> void:
			n.visible = false
			n.modulate.a = 1.0)
