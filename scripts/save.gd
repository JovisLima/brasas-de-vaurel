## Autoload "Save": salvamento da temporada em andamento e a conta (renome, classes liberadas, cosméticos) entre temporadas.
extends Node

const Progressao = preload("res://scripts/progressao.gd")
const Classes = preload("res://scripts/classes.gd")

## Caminhos dos arquivos (o teste automático troca por arquivos próprios).
var season_path := "user://temporada.json"
var account_path := "user://conta.json"

## O que o renome destrava ("custo" = renome; sobe com todo o XP ganho em qualquer partida, ver progressao.gd):
## modificadores e cores. As classes novas se ganham por objetivos (classes.gd).
const UNLOCKS := [
	{"id": "cor_cobre", "tipo": "cor", "custo": 3, "nome": "Cor: Cobre", "cor": Color(0.75, 0.42, 0.2)},
	{"id": "nevoa_densa", "tipo": "mod", "custo": 10, "nome": "Modificador: Névoa Densa (+50% Enfumados, +25% de XP)"},
	{"id": "cor_cinza", "tipo": "cor", "custo": 15, "nome": "Cor: Cinza de Sino", "cor": Color(0.45, 0.45, 0.5)},
	{"id": "sino_fragil", "tipo": "mod", "custo": 18, "nome": "Modificador: Sino Frágil (sino com metade da vida, +25% de XP)"},
	{"id": "cor_brasa", "tipo": "cor", "custo": 22, "nome": "Cor: Brasa Viva", "cor": Color(0.85, 0.3, 0.12)},
	{"id": "cor_nevoa", "tipo": "cor", "custo": 30, "nome": "Cor: Névoa Funda", "cor": Color(0.35, 0.4, 0.58)},
]

## Renome: títulos pelo XP somado de todas as partidas (nunca se perde). Os títulos enfeitam a vila; o último
## ("enfeite" vazio) não põe nada nela, só libera as peças mais caras da loja (Game.CAPAS, Game.PINTURAS).
const RENOME := [
	{"renome": 0, "titulo": "Recém-chegado", "enfeite": "nenhum ainda"},
	{"renome": 5, "titulo": "Carregador de Brasa", "enfeite": "bandeirolas em volta do sino"},
	{"renome": 12, "titulo": "Guardião da Vila", "enfeite": "lanternas acesas no terreiro"},
	{"renome": 22, "titulo": "Sineiro de Vaurel", "enfeite": "estandartes nos portões"},
	{"renome": 35, "titulo": "Lenda da Névoa", "enfeite": ""},
]


## Renome da conta: o nível do jogador, que atravessa as partidas (o da classe recomeça no 1 em cada uma).
func renome() -> int:
	return Progressao.renome()


## Título de renome (1 a RENOME.size()) para um renome (padrão: o da conta).
func nivel_renome(r: int = -1) -> int:
	if r < 0:
		r = renome()
	var n := 1
	for i in RENOME.size():
		if r >= int(RENOME[i]["renome"]):
			n = i + 1
	return n


func titulo_renome(r: int = -1) -> String:
	return String(RENOME[nivel_renome(r) - 1]["titulo"])

var account := {
	"oficio": Classes.PADRAO,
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
	_migrar_memorias()
	if String(account.get("id_conta", "")) == "":
		# um número qualquer desta instalação: no coop, o anfitrião reconhece quem caiu e voltou
		account["id_conta"] = "%08x%08x" % [randi(), randi()]


## Contas antigas: as Memórias juntadas viram XP do ofício escolhido (40 XP cada).
func _migrar_memorias() -> void:
	if not account.has("memorias"):
		return
	var m := int(account.get("memorias", 0))
	account.erase("memorias")
	if m > 0:
		var o := String(account.get("oficio", "fundidor"))
		if not account.get("progresso") is Dictionary:
			account["progresso"] = {}
		var pr: Dictionary = account["progresso"]
		if not pr.has(o):
			pr[o] = {"xp": 0, "arvore": []}
		pr[o]["xp"] = int(pr[o].get("xp", 0)) + m * 40
	save_account()


## Lê o arquivo; se ele sumiu ou está cortado (o PC desligou bem na hora de gravar), lê a cópia anterior.
func _read_json(path: String):
	for p in [path, path + COPIA]:
		if not FileAccess.file_exists(p):
			continue
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var leitor := JSON.new()
		if leitor.parse(f.get_as_text()) == OK and leitor.data is Dictionary:
			return leitor.data
		push_warning("Salvamento ilegível, tentando a cópia: %s" % p)
	return null


const COPIA := ".bak"

## Nunca grava por cima da única cópia: escreve ao lado, guarda o anterior como cópia e só então troca os nomes.
func _write_json(path: String, data) -> void:
	var novo := path + ".tmp"
	var f := FileAccess.open(novo, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "  "))
	var erro := f.get_error()
	f.close()
	if erro != OK:
		return  # disco cheio, por exemplo: o arquivo antigo continua valendo
	var final_abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) and _legivel(path):
		DirAccess.rename_absolute(final_abs, final_abs + COPIA)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(novo), final_abs)


## O arquivo termina como um salvamento inteiro? (um cortado não pode virar a cópia de segurança)
func _legivel(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_length() < 2:
		return false
	f.seek(f.get_length() - 1)
	return f.get_8() == 125  # "}"


# ---------------------------------------------------------------- conta

func save_account() -> void:
	_write_json(account_path, account)


func is_unlocked(id: String) -> bool:
	if bool(Game.settings.get("tudo_liberado", false)):
		return true
	if Game.OFICIOS.has(id):
		return Classes.liberada(id)
	for u in UNLOCKS:
		if u["id"] == id:
			return renome() >= int(u["custo"])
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


## Fim de temporada (vitória ou derrota): guarda as marcas da conta. O XP do personagem é dado
## pela progressão (main.progressao.fim_de_temporada), para cada jogador na própria conta.
## No Desafio da Semana, a temporada salva é outra e fica onde está: `apagar` é false.
func end_season(won: bool, nights: int, apagar := true) -> void:
	account["temporadas"] = int(account["temporadas"]) + 1
	if won:
		account["vitorias"] = int(account["vitorias"]) + 1
	account["melhor_noite"] = maxi(int(account["melhor_noite"]), nights)
	save_account()
	if apagar:
		delete_season()


## Fim do Modo Sem Fim: guarda o recorde. Devolve se bateu o recorde.
func fim_sem_fim(noite: int, apagar := true) -> bool:
	var recorde := noite > int(account.get("recorde_sem_fim", 0))
	if recorde:
		account["recorde_sem_fim"] = noite
	account["melhor_noite"] = maxi(int(account.get("melhor_noite", 0)), noite)
	save_account()
	if apagar:
		delete_season()
	return recorde


# ---------------------------------------------------------------- temporada

func has_season() -> bool:
	return FileAccess.file_exists(season_path) or FileAccess.file_exists(season_path + COPIA)


func load_season():
	return _read_json(season_path)


func delete_season() -> void:
	for p in [season_path, season_path + COPIA, season_path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


## Salva a temporada: dia, estoque, recompensas, sino, jogador e construções.
## Ao amanhecer salva o começo do dia. Com `meio`, salva o momento exato: hora, onde o jogador está,
## a noite em andamento (levas que faltam, Enfumados vivos e o colosso) e o pedido do dia.
func save_season(main, meio: bool = false) -> void:
	main.pets.entregar_tudo()
	var structures: Array = []
	for s in main.get_tree().get_nodes_in_group("structures"):
		if main.masmorra.dentro(s.global_position):
			continue  # torre de bolso posta na Fenda ou numa Arena: ao continuar ela apareceria no mapa
		structures.append({"tipo": s.kind, "x": s.global_position.x, "z": s.global_position.z, "rot": s.rotation.y, "vida": s.health, "nivel": int(s.nivel_torre), "bonus": s.bonus_dono, "bolso": s.de_bolso, "conta": s.conta_dono})
		if s.kind == "torre":
			structures[-1].merge({"municao": s.mun_tipo, "tiros": s.municao})
	for t in main.get_tree().get_nodes_in_group("traps"):
		if main.masmorra.dentro(t.global_position):
			continue
		structures.append({"tipo": t.kind, "x": t.global_position.x, "z": t.global_position.z, "rot": t.rotation.y, "vida": 1.0, "bonus": t.bonus_dono})
	var p = main.player
	var data := {
		"versao": 1,
		# raio da muralha: salvamentos sem isto são da vila menor (ajuste_vila.gd)
		"vila_raio": main.MURO_RAIO,
		# lugar das coisas dentro da vila (planta_vila.gd): 2 = só o sino no centro
		"vila_planta": 2,
		"dia": main.day,
		"estoque": Game.stock,
		"fragmentos": Game.fragments,
		"recompensas": Game.unlocks.keys(),
		"sino_nivel": main.bell.level,
		"sino_vida": main.bell.health,
		"oficio": p.oficio,
		# nível e árvore são desta partida (progressao.gd)
		"partida": Progressao.partida_id,
		# o mapa é sorteado por ela: "Continuar" monta o mesmo mundo
		"semente": main.semente,
		"progresso": Progressao.xp_e_arvore(p.oficio),
		"diario": p.diario,
		"arma": p.weapon_id,
		"arma_b": p.arma_b,
		# a segunda habilidade pode levar minutos (Torre de Bolso): continuar não a devolve pronta
		"r_falta": maxf(0.0, p.skill2_cd),
		"armadura": p.armor_id,
		"traje": p.traje,
		"trajes": p.trajes,
		"vida": p.health,
		"construcoes": structures,
		"muralha": main.muralha_nivel,
		"torres": main.torres_nivel,
		"produtoras": main.produtoras_nivel,
		"oficinas": main.oficinas,
		"vigias": main.vigias_nivel,
		# cada portão e cada vigia tem o seu nível (na ordem em que a vila monta)
		"portoes_niveis": main.get_tree().get_nodes_in_group("portoes").map(func(g): return int(g.level)),
		"vigias_niveis": main.get_tree().get_nodes_in_group("vigias").map(func(v): return int(v.nivel)),
		# vida de cada portão (fração; -1 = a portaria desabou) e os monstros da noite que ainda atacam a vila
		"portoes_vida": main.get_tree().get_nodes_in_group("portoes").map(func(g): return -1.0 if g.desabado else g.health / g.max_health),
		"inimigos": main.foto_atacantes(),
		"mochila": Game.mochila(p),
		"alforje": Game.alforje(p),
		"evento": main.evento,
		"tempo": main.tempo.codigo(),
		"bencaos": main.bencaos,
		"bichos": main.montarias.para_salvar(),
		# sem isto, o salvamento é de antes de a montaria ficar na conta (main._montarias_na_conta)
		"montarias_conta": true,
		"montarias_livres": main.montarias.livres.get(p.peer_id, []),
		"pira": main.pira.foto() if main.pira != null else [],
		"dificuldade": main.dificuldade,
		"sem_fim": main.sem_fim,
		# etapa da primeira temporada guiada (-1 = não está valendo)
		"guiada": main.guiada.foto(),
		"sem_fim_chefes": main.sem_fim_chefes,
		"explorado": main.hud.minimapa.salvar_nevoa(),
		"baus": main.chests.map(func(c): return bool(c.opened)),
		# o que os convidados levavam: quem voltar à partida recebe de volta (main.guardar_convidado)
		"convidados": main.convidados_para_salvar(),
		# tem Vector3 dentro, que o JSON viraria texto: vai como var_to_str
		"do_dia": var_to_str({"caravana": main.caravana.para_salvar(), "fenda": main.masmorra.para_salvar(),
			"perdido": main.resgates.para_salvar(), "ruina_andante": main.ruina_andante.para_salvar()}),
	}
	if meio:
		data["versao"] = 2
		data.merge(main.foto_do_meio(), true)
	_write_json(season_path, data)
