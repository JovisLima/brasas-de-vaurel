## Desafio da Semana: uma temporada com regras especiais, igual para todo mundo naquela semana.
## A semana (ISO) decide a semente do mapa e duas regras; no fim, a pontuação entra no placar local.
## No coop vale o desafio do anfitrião; cada computador guarda o resultado no próprio placar.
extends Node

const REGRAS := {
	"dias_curtos": {"nome": "Dias Curtos", "desc": "o dia dura 30% menos"},
	"sem_muros": {"nome": "Sem Muros", "desc": "não dá para erguer muros (torres e armadilhas valem)"},
	"nevoa_apressada": {"nome": "Névoa Apressada", "desc": "a névoa sobe o dobro a cada noite"},
	"enfumados_duros": {"nome": "Enfumados Duros", "desc": "Enfumados com +40% de vida"},
	"sino_trincado": {"nome": "Sino Trincado", "desc": "o Sino-Brasa tem metade da vida"},
	"colheita_magra": {"nome": "Colheita Magra", "desc": "cada golpe de coleta rende metade (mínimo 1)"},
}
const POR_SEMANA := 2
## Quantas tentativas o placar de cada semana guarda.
const PLACAR := 10

var main
var ativo := false
var semana := ""
var regras: Array = []


## Semana ISO de uma data (segundos Unix), como "2026-S49".
static func semana_de(unix: int) -> String:
	var dia := int(floor(unix / 86400.0))
	var seg_0 := posmod(dia + 3, 7)  # 0 = segunda-feira (1/1/1970 foi quinta)
	var quinta := dia - seg_0 + 3
	var ano := int(Time.get_date_dict_from_unix_time(quinta * 86400)["year"])
	var jan1 := int(Time.get_unix_time_from_datetime_dict({"year": ano, "month": 1, "day": 1, "hour": 0, "minute": 0, "second": 0}) / 86400)
	return "%d-S%02d" % [ano, (quinta - jan1) / 7 + 1]


static func semana_atual() -> String:
	return semana_de(int(Time.get_unix_time_from_system()))


static func semente_de(sem: String) -> int:
	return int(hash("vaurel:" + sem) & 0x7fffffff)


static func regras_de(sem: String) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = semente_de(sem) + 7
	var ids: Array = REGRAS.keys()
	var escolha: Array = []
	while escolha.size() < POR_SEMANA:
		var id: String = ids[r.randi() % ids.size()]
		if not escolha.has(id):
			escolha.append(id)
	escolha.sort()
	return escolha


static func texto_regras(lista: Array) -> String:
	var l: PackedStringArray = []
	for id in lista:
		l.append("%s: %s" % [REGRAS[id]["nome"], REGRAS[id]["desc"]])
	return "\n".join(l)


func ativar(sem: String) -> void:
	ativo = sem != ""
	semana = sem
	regras = regras_de(sem) if ativo else []


func tem(id: String) -> bool:
	return ativo and regras.has(id)


## Pontos: 100 por noite, 400 por colosso, 1500 pela vitória e até 500 pela vida que sobrou no sino.
static func pontos(venceu: bool, noites: int, colossos: int, sino_frac: float) -> int:
	return noites * 100 + colossos * 400 + (1500 if venceu else 0) + int(500.0 * clampf(sino_frac, 0.0, 1.0) if venceu else 0)


## Guarda o resultado no placar da semana. Devolve [pontos, posição (1 = melhor)].
func registrar(venceu: bool, noites: int, colossos: int, sino_frac: float, jogadores: int) -> Array:
	var pts := pontos(venceu, noites, colossos, sino_frac)
	var todos: Dictionary = Save.account.get("desafios", {})
	var lista: Array = todos.get(semana, [])
	var data := Time.get_date_dict_from_system()
	var item := {"pontos": pts, "noites": noites, "colossos": colossos, "venceu": venceu, "jogadores": jogadores,
		"quando": "%02d/%02d" % [int(data["day"]), int(data["month"])], "regras": regras}
	lista.append(item)
	lista.sort_custom(func(a, b): return int(a["pontos"]) > int(b["pontos"]))
	var pos := lista.find(item) + 1
	if lista.size() > PLACAR:
		lista.resize(PLACAR)
	todos[semana] = lista
	Save.account["desafios"] = todos
	Save.save_account()
	return [pts, pos]


static func placar(sem: String) -> Array:
	var todos: Dictionary = Save.account.get("desafios", {})
	return todos.get(sem, [])


static func texto_placar(sem: String) -> String:
	var lista := placar(sem)
	if lista.is_empty():
		return "Ninguém tentou ainda neste computador. Seja o primeiro!"
	var l: PackedStringArray = []
	for i in lista.size():
		var it: Dictionary = lista[i]
		var quem := "solo" if int(it["jogadores"]) <= 1 else "grupo de %d" % int(it["jogadores"])
		l.append("%d. %d pontos  ·  %s  ·  %d noites, %d colossos  ·  %s  ·  %s" % [i + 1, int(it["pontos"]), "vitória" if bool(it["venceu"]) else "derrota", int(it["noites"]), int(it["colossos"]), quem, String(it["quando"])])
	return "\n".join(l)
