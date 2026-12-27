## Classes (no código, "ofícios"): quais já vêm liberadas, o que destrava cada uma das outras e os feitos da conta.
## Os feitos contam em qualquer partida, sozinho ou em grupo, e nunca se perdem. Quem conta é o anfitrião
## (progressao.feito), que manda a cada convidado o que é dele; cada computador guarda os seus na conta.
extends RefCounted

## Liberadas desde o começo, na ordem em que aparecem na seleção.
const INICIAIS := ["baluarte", "batedor", "armadilheiro"]
## Classe de quem nunca escolheu (ou cuja escolha está bloqueada).
const PADRAO := "baluarte"
## O que cada uma das outras pede, da mais rápida para a mais demorada. "feito" é o contador em
## Save.account["feitos"]; "falta" é o texto curto da barra de progresso ("12 de 150 de sal-cristal").
const OBJETIVOS := {
	"fundidor": {"feito": "colossos", "meta": 1, "texto": "Derrube o seu primeiro colosso", "falta": "%d de %d colosso", "icone": "espada"},
	"curandeira": {"feito": "sal", "meta": 150, "texto": "Recolha 150 de sal-cristal", "falta": "%d de %d de sal-cristal", "icone": "sal"},
	"cacador": {"feito": "abates", "meta": 300, "texto": "Derrube 300 inimigos", "falta": "%d de %d inimigos", "icone": "carne"},
	"andarilho": {"feito": "fendas", "meta": 3, "texto": "Vença 3 Fendas na Névoa", "falta": "%d de %d Fendas", "icone": "mapa"},
	"bardo": {"feito": "pedidos", "meta": 8, "texto": "Cumpra 8 pedidos do Quadro da vila", "falta": "%d de %d pedidos", "icone": "coracao"},
	"mago": {"feito": "colossos", "meta": 4, "texto": "Derrube 4 colossos", "falta": "%d de %d colossos", "icone": "brasa"},
	"sineiro": {"feito": "noites", "meta": 12, "texto": "Sobreviva a 12 noites na mesma partida", "falta": "%d de %d noites", "icone": "sino"},
}
## Feitos que guardam o melhor valor; os outros somam.
const MAIOR := ["noites"]
const COLOSSOS := ["carapacu", "tecelao", "eco", "mae_lodo", "arauto", "silencio"]


## Todas as classes, na ordem da seleção: as liberadas no começo e depois as dos objetivos.
static func ordem() -> Array:
	return INICIAIS + OBJETIVOS.keys()


## Os feitos da conta. Numa conta de antes dos objetivos, começa com o que dá para saber dela
## (bestiário e melhor noite), para ninguém perder o que já fez.
static func feitos() -> Dictionary:
	var f = Save.account.get("feitos")
	if not f is Dictionary:
		f = {"noites": int(Save.account.get("melhor_noite", 0)), "colossos": 0, "abates": 0}
		var livro = Save.account.get("bestiario")
		if livro is Dictionary:
			for id in livro:
				var campo := "colossos" if id in COLOSSOS else "abates"
				f[campo] = int(f[campo]) + int(livro[id])
		Save.account["feitos"] = f
	return f


## (quanto já fez, quanto precisa); nas classes sem objetivo, (0, 0).
static func progresso(id: String) -> Vector2i:
	if not OBJETIVOS.has(id):
		return Vector2i.ZERO
	var o: Dictionary = OBJETIVOS[id]
	var meta := int(o["meta"])
	return Vector2i(mini(int(feitos().get(o["feito"], 0)), meta), meta)


## Texto do andamento: "12 de 150 de sal-cristal".
static func falta(id: String) -> String:
	var p := progresso(id)
	return String(OBJETIVOS[id]["falta"]) % [p.x, p.y] if OBJETIVOS.has(id) else ""


static func liberada(id: String) -> bool:
	if not OBJETIVOS.has(id) or bool(Game.settings.get("tudo_liberado", false)):
		return true
	var p := progresso(id)
	return p.x >= p.y or id in Array(Save.account.get("classes", []))


## Soma um feito na conta e devolve as classes que ele acabou de liberar.
static func somar(campo: String, n: int) -> Array:
	var novas: Array = []
	if n <= 0:
		return novas
	var f := feitos()
	f[campo] = maxi(int(f.get(campo, 0)), n) if campo in MAIOR else int(f.get(campo, 0)) + n
	# a classe ganha fica na lista: mudar a meta depois não a tranca de novo
	var ganhas: Array = Save.account.get("classes", [])
	for id in OBJETIVOS:
		var p := progresso(id)
		if p.x >= p.y and not id in ganhas:
			ganhas.append(id)
			novas.append(id)
	Save.account["classes"] = ganhas
	return novas


## A próxima classe a conquistar: a que está mais perto de ser liberada ("" se já tem todas).
static func proxima() -> String:
	var melhor := ""
	var quanto := -1.0
	for id in OBJETIVOS:
		if liberada(id):
			continue
		var p := progresso(id)
		var u := float(p.x) / float(p.y)
		if u > quanto:
			quanto = u
			melhor = id
	return melhor
