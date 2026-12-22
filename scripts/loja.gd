## Loja de Vaurel: capas e pinturas de arma (Game.CAPAS / Game.PINTURAS). Só enfeite, nunca poder.
## Paga com Lascas de Sino, que todo jogador ganha no fim de cada temporada (ganha ou perdida, no coop também).
## As peças melhores pedem um título de renome (Save.RENOME). Nada de dinheiro real.
extends Node

const VisualJogador = preload("res://scripts/visual_jogador.gd")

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
		var o: Dictionary
		if tem(id):
			o = main._opt("%s  ·  %s" % [it["nome"], "em uso" if usando == id else "vestir"], usando != id, _vestir.bind(id, voltar, aba), cor)
		else:
			var m := motivo(id)
			o = main._opt("%s  ·  %d Lascas%s" % [it["nome"], int(it["preco"]), "" if m == "" else "  (%s)" % m], m == "", _comprar.bind(id, voltar, aba), cor)
		o["em_uso"] = usando == id
		vitrine(o, aba, id)
		ops.append(o)
	ops.append(main._opt("Voltar", true, voltar))
	main.menu.open("Loja de Vaurel", "Lascas de Sino: %d  ·  renome: %s\nSó enfeites: capas e pinturas de arma não dão poder. Cada temporada rende Lascas (5 + 1 por noite + 5 por colosso, +20 na vitória). As peças melhores pedem títulos de renome." % [lascas(), Save.titulo_renome()], ops, false)


## Põe na opção `o` do menu a amostra de cor e o personagem do jogador vestindo o enfeite `id` ("" = nenhum).
func vitrine(o: Dictionary, aba: String, id: String) -> void:
	var acc: Dictionary = Save.account
	var v := {}
	if main != null and main.player != null:
		v = main._visual_de(main.player)
	v.merge({"personagem": VisualJogador.codigo_da_conta(), "pele": acc.get("pele", "adventurer"), "capa": acc.get("capa", ""), "pintura": acc.get("pintura", "")}, true)
	v[aba] = id
	if aba == "pintura":
		v["item"] = "arma"
		# de mãos vazias não dá para ver a pintura
		if String(v.get("arma", "")) in ["", "maos"]:
			v["arma"] = "machado_pedra"
	o["previa"] = v
	o["de_costas"] = aba == "capa"
	if id != "":
		o["imagem"] = _amostra(item(id)["cor"], float(item(id)["brilho"]) > 0.0, aba)


## Desenho pequeno do enfeite na cor dele: uma capa ou uma lâmina.
static func _amostra(cor: Color, brilha: bool, aba: String) -> Texture2D:
	const T := 30
	var im := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for y in T:
		for x in T:
			var u := (x + 0.5) / T
			var w := (y + 0.5) / T
			var meia: float
			var c := cor
			if aba == "capa":
				# estreita no ombro, abre embaixo, com três dobras
				meia = lerpf(0.2, 0.42, smoothstep(0.05, 0.95, w)) if w > 0.08 and w < 0.93 + 0.03 * sin(u * 25.0) else 0.0
				c = cor.darkened(0.28 * (0.5 + 0.5 * sin((u - 0.5) / maxf(meia, 0.01) * 8.0)))
			else:
				meia = 0.13 * smoothstep(0.02, 0.24, w) if w < 0.7 else (0.27 if w < 0.77 else (0.06 if w < 0.97 else 0.0))
				c = cor.lightened(0.25) if u < 0.5 else cor.darkened(0.2)
				if w >= 0.7:
					c = Color(0.45, 0.32, 0.2)
			var d := absf(u - 0.5)
			if d < meia:
				im.set_pixel(x, y, c.lightened(0.15) if brilha else c)
			elif d < meia + 0.05 and meia > 0.0:
				im.set_pixel(x, y, Color(1.0, 0.7, 0.3, 0.8) if brilha else Color(0.05, 0.04, 0.05, 0.8))
	return ImageTexture.create_from_image(im)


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
