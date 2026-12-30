## Diário da temporada: o anfitrião (ou o jogo solo) anota o que cada jogador fez (dano, abates, coleta,
## obras, aliados levantados e quedas). No fim da temporada, ganha ou perdida, o diário aparece para todos
## com os destaques ("Mais dano", "Mais coleta"...). O último fica na conta e dá para rever no lobby, em Carreira.
## A tela que aparece no fim (XP, barra do nível, conquistas e o que liberou) fica em fim_temporada.gd.
extends Node

const FimTemporadaScript = preload("res://scripts/fim_temporada.gd")

## [campo, nome no diário, nome do destaque]
const CAMPOS := [
	["dano", "dano", "Mais dano causado"],
	["abates", "abates", "Mais Enfumados derrubados"],
	["coleta", "coleta", "Mais material coletado"],
	["obras", "obras", "Mais construções"],
	["salvos", "levantou", "Mais aliados levantados"],
	["quedas", "caiu", ""],
]

var main
## Último diário fechado (nesta tela).
var ultimo: Dictionary = {}
## Tela do fim da temporada.
var tela
## A tela deste fim já apareceu (daí em diante é a pausa que a traz de volta)?
var mostrou := false


func _ready() -> void:
	tela = FimTemporadaScript.new()
	tela.main = main
	tela.diario = self
	add_child(tela)


static func vazio() -> Dictionary:
	return {"dano": 0, "abates": 0, "coleta": 0, "obras": 0, "salvos": 0, "quedas": 0}


## Anfitrião: soma `valor` no campo do jogador `p` (ignora quem não é jogador).
func anotar(p, campo: String, valor: float) -> void:
	if Rede.cliente() or p == null or not is_instance_valid(p) or not p.is_in_group("players") or not "diario" in p:
		return
	p.diario[campo] = float(p.diario.get(campo, 0)) + valor
	if main.progressao != null:
		main.progressao.anotado(p, campo, valor)


func _jogadores() -> Array:
	var r: Array = [main.player]
	for id in main.remotos:
		if is_instance_valid(main.remotos[id]):
			r.append(main.remotos[id])
	return r


## Anfitrião: fecha o diário no fim da temporada, mostra e manda para os convidados.
func fechar(venceu: bool, noites: int, colossos: int) -> void:
	if Rede.cliente():
		return
	var jog: Array = []
	for p in _jogadores():
		var d: Dictionary = {}
		for c in CAMPOS:
			d[c[0]] = int(round(float(p.diario.get(c[0], 0))))
		jog.append({"nome": String(p.nome_lobby), "oficio": String(p.oficio), "peer": int(p.peer_id) if p != main.player else Rede.meu_id(), "est": d,
			"xp": int(p.get_meta("xp_temporada", 0)), "nivel": int(p.nivel)})
	var pacote := {"venceu": venceu, "noites": noites, "colossos": colossos, "dia": main.day, "jogadores": jog,
		"dificuldade": String(main.dificuldade), "sem_fim": bool(main.sem_fim), "chefes_sem_fim": int(main.sem_fim_chefes), "bonus_fim": int(main.progressao.bonus_fim) if main.progressao != null else 0}
	if Rede.host():
		Rede.a_todos(&"sinal", ["diario", 1, [pacote]])
	receber(pacote)


## Guarda na conta e abre o diário (no anfitrião e em cada convidado).
func receber(pacote: Dictionary) -> void:
	ultimo = pacote.duplicate(true)
	ultimo["meu_peer"] = Rede.meu_id()  # fora da sala o número muda: guarda qual linha é a deste jogador
	Save.account["ultimo_diario"] = ultimo
	Save.save_account()
	mostrou = false
	if Rede.cliente():
		# o anfitrião conta a temporada na conta dele (main.gd); aqui, na do convidado, sem apagar a partida solo dele
		var venceu := bool(pacote.get("venceu", false))
		var noites := int(pacote.get("noites", 0)) - (0 if venceu else 1)
		if bool(pacote.get("sem_fim", false)) and not venceu:
			Save.fim_sem_fim(noites, false)
		else:
			Save.end_season(venceu, noites, false)
	if main != null and main.conquistas != null:
		main.conquistas.conferir_temporada(ultimo, Rede.meu_id())
	if main != null and main.loja != null:
		main.loja.ganhar_da_temporada(ultimo)
	if is_inside_tree():
		_abrir_daqui_a(3.0)


## Só vale para o fim de agora: a espera de uma vitória que seguiu no Modo Sem Fim não abre a tela do fim seguinte antes da hora.
func _abrir_daqui_a(s: float) -> void:
	var deste := ultimo
	get_tree().create_timer(s).timeout.connect(func() -> void:
		if is_same(deste, ultimo):
			_abrir_no_fim(), CONNECT_ONE_SHOT)


func _abrir_no_fim() -> void:
	if main.state == "playing" or mostrou or main.queda.ativa:  # o Sino quebrou: o resumo abre no lobby
		return
	# espera a cena final, a votação ou outro menu terminar
	if main.menu.is_open or (main.cenas != null and main.cenas.ativo):
		_abrir_daqui_a(1.0)
		return
	mostrou = true
	main.fechar_telas()  # no coop o inventário podia estar aberto, na frente desta tela
	abrir()


## O Sino quebrou e daqui se vai ao lobby: guarda o resumo deste jogador, que só esta cena sabe fazer, e deixa para abrir lá.
func levar_ao_lobby() -> void:
	if ultimo.is_empty() or mostrou:
		return
	mostrou = true
	if main.linha_do_fim != "":
		ultimo["linha"] = main.linha_do_fim
	tela.guardar_meu(ultimo)
	Game.fim_no_lobby = ultimo


## No lobby: a temporada que acabou de cair abre com a animação inteira, como abriria na partida.
func mostrar_no_lobby() -> void:
	ultimo = Game.fim_no_lobby
	Game.fim_no_lobby = {}
	mostrou = true
	tela.abrir(ultimo, func(): pass, true)


## Pausa com a temporada acabada: é nesta tela que se joga de novo ou se volta ao lobby.
func reabrir() -> void:
	if mostrou:
		tela.reabrir()
	elif not ultimo.is_empty():
		_abrir_no_fim()


func tem_ultimo() -> bool:
	return Save.account.get("ultimo_diario", {}) is Dictionary and not Dictionary(Save.account.get("ultimo_diario", {})).is_empty()


## Destaques: [[título, nome, valor]] para cada campo em que alguém fez mais (só no coop).
static func destaques(pacote: Dictionary) -> Array:
	var r: Array = []
	var jog: Array = pacote.get("jogadores", [])
	if jog.size() < 2:
		return r
	for c in CAMPOS:
		if String(c[2]) == "":
			continue
		var melhor = null
		var mv := 0
		for j in jog:
			var v := int(Dictionary(j["est"]).get(c[0], 0))
			if v > mv:
				mv = v
				melhor = j
		if melhor != null:
			r.append([String(c[2]), String(melhor["nome"]), mv])
	return r


static func texto(pacote: Dictionary) -> String:
	var cab := "%s na noite %d  ·  colossos derrubados: %d" % ["Vitória" if bool(pacote.get("venceu", false)) else "O Sino se apagou", int(pacote.get("noites", 0)), int(pacote.get("colossos", 0))]
	var linhas: Array = [cab, ""]
	for j in pacote.get("jogadores", []):
		var e: Dictionary = j["est"]
		var of_nome: String = Game.OFICIOS.get(String(j["oficio"]), {"nome": "?"})["nome"]
		var partes: Array = []
		for c in CAMPOS:
			partes.append("%s %d" % [c[1], int(e.get(c[0], 0))])
		linhas.append("%s (%s): %s" % [j["nome"], of_nome, "  ·  ".join(partes)])
	var dest := destaques(pacote)
	if not dest.is_empty():
		linhas.append("")
		for d in dest:
			linhas.append("★ %s: %s (%d)" % [d[0], d[1], int(d[2])])
	return "\n".join(linhas)


func abrir(voltar: Callable = Callable()) -> void:
	var pacote: Dictionary = ultimo if not ultimo.is_empty() else Dictionary(Save.account.get("ultimo_diario", {}))
	if pacote.is_empty():
		return
	if voltar.is_valid() and not pacote.has("meu"):
		# diário antigo, de antes da tela nova: mostra o texto
		main.menu.open("Diário da Temporada", texto(pacote), [main._opt("Voltar", true, voltar)], false)
		return
	tela.abrir(pacote, voltar)
