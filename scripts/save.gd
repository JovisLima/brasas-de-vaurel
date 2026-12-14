## Autoload "Save": salvamento da temporada em andamento e a conta (Memórias) entre temporadas.
extends Node

## Caminhos dos arquivos (o teste automático troca por arquivos próprios).
var season_path := "user://temporada.json"
var account_path := "user://conta.json"

## O que as Memórias destravam. Nunca é poder bruto: ofícios, modificadores e cores.
const UNLOCKS := [
	{"id": "curandeira", "tipo": "oficio", "custo": 10, "nome": "Ofício: Curandeira-de-Sal"},
	{"id": "cor_cobre", "tipo": "cor", "custo": 15, "nome": "Cor: Cobre", "cor": Color(0.75, 0.42, 0.2)},
	{"id": "bardo", "tipo": "oficio", "custo": 20, "nome": "Ofício: Bardo"},
	{"id": "andarilho", "tipo": "oficio", "custo": 25, "nome": "Ofício: Andarilho"},
	{"id": "cacador", "tipo": "oficio", "custo": 35, "nome": "Ofício: Caçador"},
	{"id": "nevoa_densa", "tipo": "mod", "custo": 30, "nome": "Modificador: Névoa Densa (+50% Enfumados, +50% Memórias)"},
	{"id": "sineiro", "tipo": "oficio", "custo": 40, "nome": "Ofício: Sineiro"},
	{"id": "cor_cinza", "tipo": "cor", "custo": 50, "nome": "Cor: Cinza de Sino", "cor": Color(0.45, 0.45, 0.5)},
	{"id": "sino_fragil", "tipo": "mod", "custo": 60, "nome": "Modificador: Sino Frágil (sino com metade da vida, +50% Memórias)"},
	{"id": "cor_brasa", "tipo": "cor", "custo": 80, "nome": "Cor: Brasa Viva", "cor": Color(0.85, 0.3, 0.12)},
	{"id": "cor_nevoa", "tipo": "cor", "custo": 120, "nome": "Cor: Névoa Funda", "cor": Color(0.35, 0.4, 0.58)},
]

## Renome: títulos pelo total de Memórias juntadas (nunca se gastam). Cada título enfeita a vila no hub.
const RENOME := [
	{"memorias": 0, "titulo": "Recém-chegado", "enfeite": "nenhum ainda"},
	{"memorias": 20, "titulo": "Carregador de Brasa", "enfeite": "bandeirolas em volta do sino"},
	{"memorias": 50, "titulo": "Guardião da Vila", "enfeite": "lanternas acesas no terreiro"},
	{"memorias": 90, "titulo": "Sineiro de Vaurel", "enfeite": "estandartes nos portões"},
	{"memorias": 140, "titulo": "Lenda da Névoa", "enfeite": "uma estátua de brasa na vila"},
]


## Nível de renome (1 a RENOME.size()) para um total de Memórias.
func nivel_renome(memorias: int = -1) -> int:
	if memorias < 0:
		memorias = int(account["memorias"])
	var n := 1
	for i in RENOME.size():
		if memorias >= int(RENOME[i]["memorias"]):
			n = i + 1
	return n


func titulo_renome(memorias: int = -1) -> String:
	return String(RENOME[nivel_renome(memorias) - 1]["titulo"])
## Ofícios liberados desde o começo.
const STARTING_OFICIOS := ["fundidor", "batedor", "armadilheiro"]

var account := {
	"memorias": 0,
	"temporadas": 0,
	"vitorias": 0,
	"melhor_noite": 0,
	"mods_ativos": [],
	"cor": "",
}


func _ready() -> void:
	var data = _read_json(account_path)
	if data is Dictionary:
		for k in data:
			account[k] = data[k]


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _write_json(path: String, data) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data, "  "))


# ---------------------------------------------------------------- conta

func save_account() -> void:
	_write_json(account_path, account)


func is_unlocked(id: String) -> bool:
	if bool(Game.settings.get("tudo_liberado", false)):
		return true
	if id in STARTING_OFICIOS:
		return true
	for u in UNLOCKS:
		if u["id"] == id:
			return int(account["memorias"]) >= int(u["custo"])
	return true


func mod_active(id: String) -> bool:
	return id in account["mods_ativos"] and is_unlocked(id)


func toggle_mod(id: String) -> void:
	var mods: Array = account["mods_ativos"]
	if id in mods:
		mods.erase(id)
	else:
		mods.append(id)
	save_account()


## Fim de temporada (vitória ou derrota): calcula e guarda as Memórias ganhas.
func end_season(won: bool, nights: int, bosses: int, mult_dificuldade: float = 1.0) -> int:
	var gained := nights + bosses * 5 + (20 if won else 0)
	var mult := mult_dificuldade
	for m in ["nevoa_densa", "sino_fragil"]:
		if mod_active(m):
			mult += 0.5
	gained = int(round(gained * mult))
	account["memorias"] = int(account["memorias"]) + gained
	account["temporadas"] = int(account["temporadas"]) + 1
	if won:
		account["vitorias"] = int(account["vitorias"]) + 1
	account["melhor_noite"] = maxi(int(account["melhor_noite"]), nights)
	save_account()
	delete_season()
	return gained


## Fim do Modo Sem Fim (as Memórias da vitória já foram dadas): 2 por noite extra e 5 por colosso.
## Devolve [memórias ganhas, se bateu o recorde].
func fim_sem_fim(noite: int, chefes: int, mult_dificuldade: float = 1.0) -> Array:
	var extras := maxi(0, noite - 20)
	var gained := int(round((extras * 2 + chefes * 5) * mult_dificuldade))
	account["memorias"] = int(account.get("memorias", 0)) + gained
	var recorde := noite > int(account.get("recorde_sem_fim", 0))
	if recorde:
		account["recorde_sem_fim"] = noite
	account["melhor_noite"] = maxi(int(account.get("melhor_noite", 0)), noite)
	save_account()
	delete_season()
	return [gained, recorde]


# ---------------------------------------------------------------- temporada

func has_season() -> bool:
	return FileAccess.file_exists(season_path)


func load_season():
	return _read_json(season_path)


func delete_season() -> void:
	if has_season():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(season_path))


## Salva a temporada: dia, estoque, recompensas, sino, jogador e construções.
## Ao amanhecer salva o começo do dia. Com `meio`, salva o momento exato: hora, onde o jogador está,
## a noite em andamento (levas que faltam, Enfumados vivos e o colosso) e o pedido do dia.
func save_season(main, meio: bool = false) -> void:
	var structures: Array = []
	for s in main.get_tree().get_nodes_in_group("structures"):
		structures.append({"tipo": s.kind, "x": s.global_position.x, "z": s.global_position.z, "rot": s.rotation.y, "vida": s.health})
	for t in main.get_tree().get_nodes_in_group("traps"):
		structures.append({"tipo": t.kind, "x": t.global_position.x, "z": t.global_position.z, "rot": t.rotation.y, "vida": 1.0})
	var p = main.player
	var data := {
		"versao": 1,
		"dia": main.day,
		"estoque": Game.stock,
		"fragmentos": Game.fragments,
		"recompensas": Game.unlocks.keys(),
		"sino_nivel": main.bell.level,
		"sino_vida": main.bell.health,
		"oficio": p.oficio,
		"arma": p.weapon_id,
		"armadura": p.armor_id,
		"talento_pontos": p.talento_pontos,
		"traje": p.traje,
		"trajes": p.trajes,
		"talentos": p.talentos,
		"vida": p.health,
		"construcoes": structures,
		"muralha": main.muralha_nivel,
		"torres": main.torres_nivel,
		"produtoras": main.produtoras_nivel,
		"oficinas": main.oficinas,
		"vigias": main.vigias_nivel,
		"evento": main.evento,
		"tempo": main.tempo.atual,
		"bencaos": main.bencaos,
		"dificuldade": main.dificuldade,
		"sem_fim": main.sem_fim,
		"sem_fim_chefes": main.sem_fim_chefes,
		"explorado": main.hud.minimapa.salvar_nevoa(),
	}
	if meio:
		data["versao"] = 2
		data.merge(main.foto_do_meio(), true)
	_write_json(season_path, data)
