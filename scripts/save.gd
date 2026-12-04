## Autoload "Save": salvamento da temporada em andamento e a conta (Memórias) entre temporadas.
extends Node

## Caminhos dos arquivos (o teste automático troca por arquivos próprios).
var season_path := "user://temporada.json"
var account_path := "user://conta.json"

## O que as Memórias destravam. Nunca é poder bruto: ofícios, modificadores e cores.
const UNLOCKS := [
	{"id": "curandeira", "tipo": "oficio", "custo": 10, "nome": "Ofício: Curandeira-de-Sal"},
	{"id": "cor_cobre", "tipo": "cor", "custo": 15, "nome": "Cor: Cobre", "cor": Color(0.75, 0.42, 0.2)},
	{"id": "andarilho", "tipo": "oficio", "custo": 25, "nome": "Ofício: Andarilho"},
	{"id": "nevoa_densa", "tipo": "mod", "custo": 30, "nome": "Modificador: Névoa Densa (+50% Enfumados, +50% Memórias)"},
	{"id": "sineiro", "tipo": "oficio", "custo": 40, "nome": "Ofício: Sineiro"},
	{"id": "cor_cinza", "tipo": "cor", "custo": 50, "nome": "Cor: Cinza de Sino", "cor": Color(0.45, 0.45, 0.5)},
	{"id": "sino_fragil", "tipo": "mod", "custo": 60, "nome": "Modificador: Sino Frágil (sino com metade da vida, +50% Memórias)"},
]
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
func end_season(won: bool, nights: int, bosses: int) -> int:
	var gained := nights + bosses * 5 + (20 if won else 0)
	var mult := 1.0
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


# ---------------------------------------------------------------- temporada

func has_season() -> bool:
	return FileAccess.file_exists(season_path)


func load_season():
	return _read_json(season_path)


func delete_season() -> void:
	if has_season():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(season_path))


## Salva ao amanhecer: dia, estoque, recompensas, sino, jogador e construções.
func save_season(main) -> void:
	var structures: Array = []
	for s in main.get_tree().get_nodes_in_group("structures"):
		structures.append({"tipo": s.kind, "x": s.global_position.x, "z": s.global_position.z, "rot": s.rotation.y, "vida": s.health})
	for t in main.get_tree().get_nodes_in_group("traps"):
		structures.append({"tipo": "armadilha", "x": t.global_position.x, "z": t.global_position.z, "rot": t.rotation.y, "vida": 1.0})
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
		"vida": p.health,
		"construcoes": structures,
		"muralha": main.muralha_nivel,
		"oficinas": main.oficinas,
		"vigias": main.vigias_nivel,
		"evento": main.evento,
		"bencaos": main.bencaos,
	}
	_write_json(season_path, data)
