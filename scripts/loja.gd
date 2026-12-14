## Loja de Vaurel: capas e pinturas de arma (Game.CAPAS / Game.PINTURAS). Só enfeite, nunca poder.
## Paga com Lascas de Sino, que todo jogador ganha no fim de cada temporada (ganha ou perdida, no coop também).
## As peças melhores pedem um título de renome (Save.RENOME). Nada de dinheiro real.
extends Node

var main


func lascas() -> int:
	return int(Save.account.get("lascas", 0))


func compradas() -> Array:
	var r = Save.account.get("compras", [])
	return r if r is Array else []


func tem(id: String) -> bool:
	return compradas().has(id)


func item(id: String) -> Dictionary:
	if Game.CAPAS.has(id):
		return Game.CAPAS[id]
	return Game.PINTURAS.get(id, {})


func campo_de(id: String) -> String:
	return "capa" if Game.CAPAS.has(id) else "pintura"


## Lascas que a temporada rende: 5 + 1 por noite + 5 por colosso (+20 se venceu).
static func lascas_da_temporada(pacote: Dictionary) -> int:
	return 5 + int(pacote.get("noites", 0)) + 5 * int(pacote.get("colossos", 0)) + (20 if bool(pacote.get("venceu", false)) else 0)


func ganhar_da_temporada(pacote: Dictionary) -> int:
	var n := lascas_da_temporada(pacote)
	Save.account["lascas"] = lascas() + n
	Save.save_account()
	if main != null and main.hud != null:
		main.hud.toast("+%d Lascas de Sino para a Loja de Vaurel." % n)
	return n


## Por que não dá para comprar ("" = dá).
func motivo(id: String) -> String:
	var it := item(id)
	if it.is_empty():
		return "não existe"
	if tem(id):
		return "já é sua"
	if Save.nivel_renome() < int(it["renome"]):
		return "precisa do título %s" % Save.RENOME[int(it["renome"]) - 1]["titulo"]
	if lascas() < int(it["preco"]):
		return "faltam %d Lascas" % (int(it["preco"]) - lascas())
	return ""


func comprar(id: String) -> bool:
	if motivo(id) != "":
		return false
	Save.account["lascas"] = lascas() - int(item(id)["preco"])
	var l: Array = compradas().duplicate()
	l.append(id)
	Save.account["compras"] = l
	# já veste o que comprou
	Save.account[campo_de(id)] = id
	Save.save_account()
	if main != null and main.player != null:
		main._apply_cosmetic()
	Fx.play("bau")
	return true


func abrir(voltar: Callable, aba: String = "capa") -> void:
	var ops: Array = []
	ops.append(main._opt("[ Capas ]" if aba == "capa" else "Capas  →", aba != "capa", abrir.bind(voltar, "capa")))
	ops.append(main._opt("[ Pinturas de arma ]" if aba == "pintura" else "Pinturas de arma  →", aba != "pintura", abrir.bind(voltar, "pintura")))
	var tabela: Dictionary = Game.CAPAS if aba == "capa" else Game.PINTURAS
	var usando := String(Save.account.get(aba, ""))
	for id in tabela:
		var it: Dictionary = tabela[id]
		var cor: Color = it["cor"].lerp(Color.WHITE, 0.4)
		if tem(id):
			ops.append(main._opt("%s  ·  %s" % [it["nome"], "em uso" if usando == id else "vestir"], usando != id, _vestir.bind(id, voltar, aba), cor))
		else:
			var m := motivo(id)
			ops.append(main._opt("%s  ·  %d Lascas%s" % [it["nome"], int(it["preco"]), "" if m == "" else "  (%s)" % m], m == "", _comprar.bind(id, voltar, aba), cor))
	ops.append(main._opt("Voltar", true, voltar))
	main.menu.open("Loja de Vaurel", "Lascas de Sino: %d  ·  renome: %s\nSó enfeites: capas e pinturas de arma não dão poder. Cada temporada rende Lascas (5 + 1 por noite + 5 por colosso, +20 na vitória). As peças melhores pedem títulos de renome." % [lascas(), Save.titulo_renome()], ops, false)


func _comprar(id: String, voltar: Callable, aba: String) -> void:
	if comprar(id):
		main.hud.toast("Comprou: %s!" % item(id)["nome"])
	abrir(voltar, aba)


func _vestir(id: String, voltar: Callable, aba: String) -> void:
	Save.account[aba] = id
	Save.save_account()
	if main.player != null:
		main._apply_cosmetic()
	abrir(voltar, aba)
