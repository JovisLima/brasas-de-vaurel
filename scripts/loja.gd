## Loja de Vaurel: capas, pinturas de arma (Game.CAPAS / Game.PINTURAS) e os visuais de armadura e de armas (visuais.gd).
## Só enfeite, nunca poder. Alguns visuais não se vendem: são prêmio de conquista.
## Paga com Lascas de Sino, que todo jogador ganha no fim de cada temporada (ganha ou perdida, no coop também).
## As peças melhores pedem um título de renome (Save.RENOME). Nada de dinheiro real. A tela é a aba_loja.gd.
extends Node

const Visuais = preload("res://scripts/visuais.gd")
const Progressao = preload("res://scripts/progressao.gd")

var main


func lascas() -> int:
	return int(Save.account.get("lascas", 0))


func compradas() -> Array:
	var r = Save.account.get("compras", [])
	return r if r is Array else []


func tem(id: String) -> bool:
	var c := String(Visuais.item(id).get("conquista", ""))
	return compradas().has(id) if c == "" else main.conquistas.tem(c)


func item(id: String) -> Dictionary:
	if Game.CAPAS.has(id):
		return Game.CAPAS[id]
	return Game.PINTURAS.get(id, Visuais.item(id))


## Onde o enfeite fica na conta.
func campo_de(id: String) -> String:
	if Visuais.CONJUNTOS.has(id):
		return "conjunto"
	return "capa" if Game.CAPAS.has(id) else "pintura"


## Lascas que a temporada rende: 5 + 1 por noite + 5 por colosso (+20 se venceu).
static func lascas_da_temporada(pacote: Dictionary) -> int:
	if bool(pacote.get("sem_fim", false)):
		# as 20 noites e os colossos da temporada já foram pagos na vitória: aqui só o que veio depois dela (como o XP)
		return maxi(0, int(pacote.get("noites", 0)) - 21) + 5 * int(pacote.get("chefes_sem_fim", 0))
	return 5 + int(pacote.get("noites", 0)) + 5 * int(pacote.get("colossos", 0)) + (20 if bool(pacote.get("venceu", false)) else 0)


func ganhar_da_temporada(pacote: Dictionary) -> int:
	var n := lascas_da_temporada(pacote)
	Save.account["lascas"] = lascas() + n
	Save.save_account()
	if n > 0 and main != null and main.hud != null:
		main.hud.toast("+%d Lascas de Sino para a Loja de Vaurel." % n)
	return n


## Por que não dá para comprar ("" = dá).
func motivo(id: String) -> String:
	var it := item(id)
	if it.is_empty():
		return "não existe"
	if tem(id):
		return "já é seu" if Visuais.eh(id) else "já é sua"
	if it.has("conquista"):
		return "é prêmio de conquista"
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
	if Visuais.CONJUNTOS.has(id):
		Visuais.escolher(id, Progressao.oficio_escolhido())
	else:
		Save.account[campo_de(id)] = id
	Save.save_account()
	if main != null and main.player != null:
		main._apply_cosmetic()
	Fx.play("bau")
	return true


static var _amostras := {}

## Desenho pequeno do enfeite na cor dele: uma capa ou uma lâmina.
func amostra(id: String) -> Texture2D:
	if not _amostras.has(id):
		_amostras[id] = _desenhar(item(id)["cor"], float(item(id)["brilho"]) > 0.0, campo_de(id))
	return _amostras[id]


static func _desenhar(cor: Color, brilha: bool, campo: String) -> Texture2D:
	const T := 48
	var im := Image.create(T, T, false, Image.FORMAT_RGBA8)
	for y in T:
		for x in T:
			var u := (x + 0.5) / T
			var w := (y + 0.5) / T
			var meia: float
			var c := cor
			if campo == "capa":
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
