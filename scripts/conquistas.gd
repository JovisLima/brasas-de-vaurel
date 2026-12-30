## Conquistas e títulos: ficam na conta e valem para todas as temporadas. Cada conquista libera um título,
## que aparece embaixo do nome no lobby e na partida em grupo (escolha no lobby, em Personagem).
## Algumas dão também um visual de armadura ou de armas (visuais.gd, "conquista").
## Quase todas são conferidas no fim da temporada, pelo diário de quem jogou (cada um confere as suas).
extends Node

const Visuais = preload("res://scripts/visuais.gd")

## id -> [nome, como ganhar, título]
const LISTA := {
	"noite10": ["Noite Dez", "Chegar à noite 10 numa temporada.", "Sobrevivente"],
	"vitoria": ["O Sino Toca", "Vencer uma temporada calando o Silêncio.", "Calador do Silêncio"],
	"intocavel": ["Sem um Arranhão", "Vencer uma temporada sem cair nenhuma vez.", "Intocável"],
	"colossos3": ["Quebra-Colossos", "Ver 3 colossos caírem numa temporada.", "Quebra-Colossos"],
	"abates": ["Terror dos Enfumados", "Derrubar 150 inimigos numa temporada.", "Terror dos Enfumados"],
	"dano": ["Punho de Brasa", "Causar 20.000 de dano numa temporada.", "Punho de Brasa"],
	"coleta": ["Mão Calejada", "Coletar 600 de material numa temporada.", "Mão Calejada"],
	"obras": ["Mestre de Obras", "Erguer 25 construções numa temporada.", "Mestre de Obras"],
	"salvos": ["Anjo do Sino", "Levantar 5 aliados numa temporada.", "Anjo do Sino"],
	"grupo": ["Fogueira Cheia", "Terminar uma temporada com 3 ou mais jogadores.", "Companheiro de Fogueira"],
	"veterano": ["Veterano", "Jogar 10 temporadas.", "Veterano de Vaurel"],
	"mascote": ["Amigo dos Colossos", "Ganhar um mascote raro.", "Amigo dos Colossos"],
	"irma_calada": ["Sem uma Palavra", "Vencer o duelo com a Irmã Calada, na noite 19.", "Voz da Irmã Calada"],
	"calar": ["O Fundo da Névoa", "Terminar uma temporada calando o sino.", "Calador do Sino"],
	"sem_fim": ["Além da Névoa", "Chegar à noite 25 no Modo Sem Fim.", "Além da Névoa"],
}

var main


func ganhas() -> Array:
	var r = Save.account.get("conquistas", [])
	return r if r is Array else []


func tem(id: String) -> bool:
	return ganhas().has(id)


## Título escolhido (só vale se a conquista dele já foi ganha).
func titulo_ativo() -> String:
	var id := String(Save.account.get("titulo", ""))
	return String(LISTA[id][2]) if LISTA.has(id) and tem(id) else ""


func escolher_titulo(id: String) -> void:
	Save.account["titulo"] = id if (id == "" or tem(id)) else ""
	Save.save_account()


## Ganha uma conquista (se ainda não tinha). Devolve true se é nova.
func ganhar(id: String) -> bool:
	if not LISTA.has(id) or tem(id):
		return false
	var l: Array = ganhas().duplicate()
	l.append(id)
	Save.account["conquistas"] = l
	if String(Save.account.get("titulo", "")) == "":
		Save.account["titulo"] = id
	Save.save_account()
	Game.steam.conquista(id)
	if main != null and main.hud != null:
		var aviso := "Conquista: %s! Título liberado: %s." % [LISTA[id][0], LISTA[id][2]]
		for v in Visuais.premios(id):
			aviso += "\nVisual novo: %s." % Visuais.item(v)["nome"]
		main.hud.toast(aviso)
		Fx.play("sino", -4.0, 0.0)
	return true


## "  ·  visual Quebra-Colossos", se a conquista dá um.
static func _texto_premio(id: String) -> String:
	return "".join(Visuais.premios(id).map(func(v): return "  ·  visual %s" % Visuais.item(v)["nome"]))


## Confere o que dá para conferir a qualquer hora (conta e mascotes).
func conferir_conta() -> Array:
	var novas: Array = []
	if int(Save.account.get("temporadas", 0)) >= 10 and ganhar("veterano"):
		novas.append("veterano")
	if Array(Save.account.get("mascotes", [])).size() > 0 and ganhar("mascote"):
		novas.append("mascote")
	# o recorde guarda as noites vencidas: quem venceu a 24 chegou à 25
	if int(Save.account.get("recorde_sem_fim", 0)) >= 24 and ganhar("sem_fim"):
		novas.append("sem_fim")
	return novas


## Fim de temporada: confere pelo diário (`pacote`) a linha deste jogador (`peer`). Devolve as novas.
func conferir_temporada(pacote: Dictionary, peer: int) -> Array:
	var novas: Array = conferir_conta()
	var jog: Array = pacote.get("jogadores", [])
	var meu: Dictionary = {}
	for j in jog:
		if int(j.get("peer", -1)) == peer:
			meu = j["est"]
	if meu.is_empty() and jog.size() == 1:
		meu = jog[0]["est"]
	var venceu := bool(pacote.get("venceu", false))
	var regras := {
		"noite10": int(pacote.get("noites", 0)) >= 10,
		"vitoria": venceu,
		"intocavel": venceu and not meu.is_empty() and int(meu.get("quedas", 1)) == 0,
		"colossos3": int(pacote.get("colossos", 0)) >= 3,
		"abates": int(meu.get("abates", 0)) >= 150,
		"dano": int(meu.get("dano", 0)) >= 20000,
		"coleta": int(meu.get("coleta", 0)) >= 600,
		"obras": int(meu.get("obras", 0)) >= 25,
		"salvos": int(meu.get("salvos", 0)) >= 5,
		"grupo": jog.size() >= 3,
	}
	for id in regras:
		if regras[id] and ganhar(id):
			novas.append(id)
	return novas


func abrir(voltar: Callable) -> void:
	var ops: Array = []
	var atual := String(Save.account.get("titulo", ""))
	ops.append(main._opt("Sem título%s" % ("  (em uso)" if titulo_ativo() == "" else ""), titulo_ativo() != "", _escolher.bind("", voltar)))
	for id in LISTA:
		var c: Array = LISTA[id]
		if tem(id):
			var usando: bool = atual == id
			ops.append(main._opt("%s  ·  título \"%s\"%s%s" % [c[0], c[2], _texto_premio(id), "  (em uso)" if usando else ""], not usando, _escolher.bind(id, voltar), Color(1.0, 0.85, 0.5)))
		else:
			ops.append(main._opt("%s  ·  %s%s" % [c[0], c[1], _texto_premio(id)], false, Callable()))
	ops.append(main._opt("Voltar", true, voltar))
	main.menu.open("Conquistas e Títulos", "Conquistas: %d de %d. Cada uma libera um título, que aparece no lobby e em cima do seu personagem no coop, e algumas dão um visual de armadura ou de armas.\nTítulo em uso: %s" % [ganhas().size(), LISTA.size(), titulo_ativo() if titulo_ativo() != "" else "nenhum"], ops, false)


func _escolher(id: String, voltar: Callable) -> void:
	escolher_titulo(id)
	abrir(voltar)
