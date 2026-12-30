extends Node
## Menu de teste do desenvolvedor (F1): pular noites, chamar colossos, ganhar material,
## ficar imortal, acelerar o tempo, teleportar e revelar o mapa. Serve para testar tudo em minutos.
## Só aparece em build de depuração (rodando pela Godot) ou com "Modo de teste" ligado nas Opções.
## No coop só o anfitrião usa (ele decide o mundo); os convidados recebem tudo pela rede normalmente.

const BossScript = preload("res://scripts/boss.gd")
const Elementos = preload("res://scripts/elementos.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const CHEFES := ["carapacu", "tecelao", "eco", "mae_lodo", "arauto", "silencio"]
const VELOCIDADES := [1.0, 2.0, 4.0, 8.0]

var main
## Jogadores e Sino não perdem vida.
var imortal := false
var sino_imortal := false
## Habilidade, especial e suprema sempre prontas.
var sem_recarga := false
## Noite (ou dia) escolhida no menu para pular.
var alvo := 2
## Elemento do próximo colosso chamado ("?" = o do tempo de hoje, "" = o de sempre).
var elemento := "?"
var _vel := 0


static func liberado() -> bool:
	return not versao_final() and (OS.is_debug_build() or bool(Game.settings.get("tudo_liberado", false)))


## Versão da loja: exportada com o recurso "final" (Exportar → Recursos → personalizados). Nela o menu F1 e o
## Modo de teste não existem; no executável de testes continuam nas Opções.
static func versao_final() -> bool:
	return OS.has_feature("final")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		if main.menu.is_open:
			main.menu.close()
		else:
			main.fechar_telas()
			abrir()


func _process(_delta: float) -> void:
	if main == null or Rede.cliente():
		return
	if imortal:
		for p in get_tree().get_nodes_in_group("players"):
			if not p.dead:
				p.health = p.max_health
	if sino_imortal and is_instance_valid(main.bell):
		main.bell.health = main.bell.max_health
	if sem_recarga:
		for p in get_tree().get_nodes_in_group("players"):
			p.skill_cd = 0.0
			p.pesado_cd = 0.0
			p.arma_cd = 0.0
			p.suprema_cd = 0.0
			p.furia = maxi(p.furia, Game.SUPREMA_GOLPES)


func abrir() -> void:
	if not liberado():
		return
	if Rede.cliente():
		main.hud.toast("No coop, só o anfitrião usa o menu de teste.")
		return
	if main.state != "playing" or not main.hud.visible:
		main.hud.toast("O menu de teste abre durante a partida.")
		return
	var fase := "noite" if main.is_night else "dia"
	var texto := "Dia %d, %s, %d s para acabar. Tempo ×%s. Nada daqui vale para conquistas de verdade: é só para testar." % [main.day, fase, int(main.phase_left), _num(VELOCIDADES[_vel])]
	var o: Array = []
	o.append(_opt("Pular para o %s" % ("dia seguinte" if main.is_night else "anoitecer"), _pular_fase))
	o.append(_opt("Escolher noite: %d   (−)" % alvo, _mudar_alvo.bind(-1)))
	o.append(_opt("Escolher noite: %d   (+)" % alvo, _mudar_alvo.bind(1)))
	o.append(_opt("Ir para a noite %d%s" % [alvo, ("  ·  colosso: " + _nome_chefe(main.chefe_da_noite(alvo))) if main.chefe_da_noite(alvo) != "" else ""], _ir_para_noite))
	o.append(_opt("Chamar um colosso agora  →", _menu_colossos))
	var vivo = main.colosso_da_vez()
	o.append(_opt("Enfurecer o colosso vivo (metade da vida)", _enfurecer_colosso, vivo != null and vivo.fase < (3 if vivo.kind == "silencio" else 2)))
	o.append(_opt("Derrotar o colosso vivo" if vivo != null else "Derrotar o colosso vivo (nenhum agora)", _derrotar_colosso, vivo != null))
	o.append(_opt("Ir até a Ruína Andante (o andarilho raro)", _ruina_andante))
	o.append(_opt("Ganhar um mascote  →", _menu_mascotes))
	o.append(_opt("Limpar todos os monstros", _limpar_monstros))
	o.append(_opt("Ganhar material (+200 de cada, +20 escama e fio)", _materiais))
	o.append(_opt("Liberar forja, curtume e relíquias (tudo nível máximo)", _liberar_oficinas))
	o.append(_opt("Pegar uma arma  →", _menu_armas))
	o.append(_opt("Imortal: %s" % _sim(imortal), _alternar.bind("imortal")))
	o.append(_opt("Sino indestrutível: %s" % _sim(sino_imortal), _alternar.bind("sino_imortal")))
	o.append(_opt("Habilidades sem recarga: %s" % _sim(sem_recarga), _alternar.bind("sem_recarga")))
	o.append(_opt("Velocidade do tempo: ×%s" % _num(VELOCIDADES[_vel]), _mudar_vel))
	o.append(_opt("Teleportar  →", _menu_teleporte))
	o.append(_opt("Evento da vez  →", _menu_eventos))
	o.append(_opt("Tempo do dia (neve, enxofre, chuva)  →", _menu_tempo))
	o.append(_opt("Revelar o mapa inteiro", _revelar_mapa))
	o.append(_opt("+1 nível na classe atual", _talentos))
	o.append(_opt("+10 níveis de renome e +500 Lascas na conta", _conta))
	o.append(_opt("Fechar", Callable()))
	main.menu.open("Menu de teste (F1)", texto, o)


func _opt(label: String, acao: Callable, ativo: bool = true) -> Dictionary:
	return {"label": label, "enabled": ativo, "action": acao, "cor": Color(1.0, 0.85, 0.55), "icone": ""}


static func _sim(b: bool) -> String:
	return "ligado" if b else "desligado"


static func _num(f: float) -> String:
	return str(int(f)) if is_equal_approx(f, round(f)) else str(f)


func _nome_chefe(kind: String) -> String:
	return String(BossScript.NAMES.get(kind, kind))


# ---------------------------------------------------------------- tempo

## De noite para o dia: sai só o colosso. Os Enfumados ficam e continuam atacando, como no jogo.
func _pular_fase() -> void:
	if main.is_night:
		_tirar_colosso()
		main._start_day()
	else:
		main._anoitecer()
		if main.ordem.cena.correndo:
			return  # o mosaico da Irmã Calada está na tela
	abrir.call_deferred()


func _mudar_alvo(passo: int) -> void:
	alvo = clampi(alvo + passo, 1, main.FINAL_NIGHT + (40 if main.sem_fim else 0))
	abrir.call_deferred()


## Vai direto para a noite escolhida: limpa o que está vivo, ajusta o dia e começa a noite
## (com o colosso dela, se houver). A névoa sobe até onde estaria naquela noite.
func _ir_para_noite() -> void:
	_limpar_noite()
	main.is_night = false
	main.day = alvo
	main.ordem.cena.passou = false
	main._anoitecer()
	main.hud.toast("Pulou para a noite %d." % alvo)


## Tira o colosso desta noite sem dar recompensa.
func _tirar_colosso() -> void:
	if not is_instance_valid(main.colossus):
		return
	if main.colossus.kind == "silencio":
		main._silence(false)
	main.colossus.queue_free()
	main.colossus = null
	main.hud.set_boss("")


## Tira os monstros e o colosso desta noite sem dar recompensa.
func _limpar_noite() -> void:
	_tirar_colosso()
	main.levas.clear()
	main.spawn_queue = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not main.masmorra.dentro(e.global_position):
			e.queue_free()


func _mudar_vel() -> void:
	_vel = (_vel + 1) % VELOCIDADES.size()
	Engine.time_scale = VELOCIDADES[_vel]
	abrir.call_deferred()


func _exit_tree() -> void:
	Engine.time_scale = 1.0


# ---------------------------------------------------------------- colossos e monstros

func _menu_colossos() -> void:
	var o: Array = [_opt("Elemento: %s  (mudar)" % _nome_elemento(), _mudar_elemento)]
	for k in CHEFES:
		var v: String = _variante_de(k)
		o.append(_opt(Elementos.nome_do_colosso(k, _nome_chefe(k), v), _chamar.bind(k), not is_instance_valid(main.colossus)))
	if is_instance_valid(main.colossus):
		o.append(_opt("Já há um colosso vivo: derrote-o primeiro.", Callable(), false))
	o.append(_opt("%s, na Arena dela  (leva você até lá)" % _nome_chefe("sentinela"), _arena.bind("sino")))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Chamar colosso", "Ele sai de um ninho e caminha até o Sino-Brasa, como numa noite de verdade.", o)


func _nome_elemento() -> String:
	return "o do tempo de hoje" if elemento == "?" else "o de sempre" if elemento == "" else Elementos.nome(elemento)


func _mudar_elemento() -> void:
	var ordem: Array = ["?", ""] + Elementos.ORDEM
	elemento = ordem[(ordem.find(elemento) + 1) % ordem.size()]
	_menu_colossos()


func _variante_de(kind: String) -> String:
	if elemento == "?":
		return Elementos.variante(kind, main.tempo)
	return elemento if Elementos.NOME_VARIANTE.has(kind) else ""


func _chamar(kind: String) -> void:
	if not main.is_night:
		main._start_night()
		_tirar_colosso()
	main._spawn_boss(kind, -1, _variante_de(kind))
	main.hud.show_message("%s emergiu da névoa em %s." % [main.colossus.boss_name(), main.NINHOS[main.ninho_atual]["nome"]], 4.0)


## A Sentinela não sai de ninho: espera na Arena da Terra do Sino. Abre o portal e entra, mesmo que ela já tenha caído.
func _arena(id: String) -> void:
	for k in 3:
		Game.unlocks["encaixe:%s:%d" % [id, k]] = true
	Game.unlocks.erase("arena:" + id)
	main.exploracao.entrar(main.player, id)


## Chama a andarilha rara (se for noite, amanhece antes) e leva você para perto dela.
func _ruina_andante() -> void:
	var ra = main.ruina_andante
	if main.is_night:
		_limpar_noite()
		main._start_day()
	if not ra.ativa and not ra.surgir():
		main.hud.toast("A névoa já engoliu as estradas: a Ruína Andante não tem por onde vir.")
		return
	_ir(ra.global_position - ra.global_basis.z * 5.0)


func _menu_mascotes() -> void:
	var o: Array = []
	for id in main.mascotes.MASCOTES:
		var m: Dictionary = main.mascotes.MASCOTES[id]
		o.append(_opt(String(m["nome"]), _mascote.bind(id)))
	var com: String = main.mascotes.ativo()
	o.append(_opt("Mais 3 essências para o mascote que está com você", _essencias, com != ""))
	o.append(_opt("Chamar O Silêncio na forma da prova final", _prova, not is_instance_valid(main.colossus)))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Ganhar um mascote", "Ele passa a acompanhar você e fica guardado na conta, como se tivesse vindo na sorte.", o)


func _mascote(id: String) -> void:
	if main.mascotes.tem(id):
		main.mascotes.escolher(id)
	else:
		main.mascotes.ganhar(id)


func _essencias() -> void:
	main.mascotes.dar_essencias(main.mascotes.ativo(), 3)


## Pula a espera e a dificuldade: ganha a montaria quem já tem as 10 essências.
func _prova() -> void:
	main.mascotes.prova = "silencio"
	_chamar("silencio")


## Tira as defesas (carapaça, fios, escudo, divisões) e derruba: o colosso cai com todas as recompensas.
## Deixa a vida no ponto da virada: a fúria (ou o próximo ato do Silêncio) sem precisar bater até lá.
func _enfurecer_colosso() -> void:
	var c = main.colosso_da_vez()
	if c == null:
		return
	_tirar_defesas(c)
	var vira: float = (BossScript.SILENCIO_ATO2 if c.fase == 1 else BossScript.SILENCIO_ATO3) if c.kind == "silencio" else BossScript.FASE2_VIDA
	c.health = minf(c.health, c.max_health * vira + 1.0)
	c.take_hit(40.0, null)


func _derrotar_colosso() -> void:
	var c = main.colosso_da_vez()
	if c == null:
		return
	_tirar_defesas(c)
	c.splits_done = 3
	c.take_hit(c.health * 4.0 + 99999.0, null)


func _tirar_defesas(c) -> void:
	if c.shell_hp > 0.0:
		c.shell_hp = 0.0
		c._crack_shell()
	for a in c.anchors:
		if is_instance_valid(a):
			a.queue_free()
	c.anchors.clear()
	c.shield = 0
	c.tuned_left = 1.0


func _limpar_monstros() -> void:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != main.colossus and e.health > 0.0:
			e.take_hit(e.health * 4.0 + 99999.0, null)
			n += 1
	main.spawn_queue = 0
	main.hud.toast("%d monstros derrubados." % n)
	abrir.call_deferred()


# ---------------------------------------------------------------- material e equipamento

func _materiais() -> void:
	for k in Game.stock:
		Game.add(k, 20 if k in ["escama", "fio"] else 200)
	main.hud.toast("Estoque cheio.")
	abrir.call_deferred()


func _liberar_oficinas() -> void:
	main.set_oficina("ivo", Game.OFICINAS["ivo"].size())
	main.set_oficina("nena", Game.OFICINAS["nena"].size())
	for k in main.BOSS_REWARDS:
		var r: Array = main.BOSS_REWARDS[k]
		if r[0] != "":
			Game.unlocks[r[0]] = true
	for id in Game.WEAPONS:
		if Game.WEAPONS[id].get("raridade", "") == "lendario":
			Game.unlocks["arma:" + id] = true
	main.hud.toast("Forja, curtume e relíquias liberados.")
	abrir.call_deferred()


func _menu_armas() -> void:
	var o: Array = []
	for id in Game.WEAPONS:
		if id == "maos" or (ArmasDeClasse.eh(id) and id != main.player.arma_da_classe()):
			continue  # a de outra classe ninguém segura
		var w: Dictionary = Game.WEAPONS[id]
		var rar: String = w.get("raridade", "comum")
		o.append(_opt("%s%s" % [w["nome"], ("  ·  " + Game.NOME_RARIDADE[rar]) if Game.NOME_RARIDADE[rar] != "" else ""], _pegar_arma.bind(id)))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Pegar arma", "Ela vira a sua secundária e já vem para a mão.", o)


func _pegar_arma(id: String) -> void:
	Game.unlocks["arma:" + id] = true
	main.player.equipar(id)
	if main.player.arma_b == id:
		main.player.equipar(id)  # ficou nas costas: aqui quem pede quer ver a arma
	main.hud.toast("Na mão: %s." % Game.WEAPONS[id]["nome"])


func _talentos() -> void:
	var of: String = main.player.oficio
	var P = main.ProgressaoScript
	main.progressao.ganhar(P.xp_total(P.nivel(of) + 1) - P.xp_de(of))
	abrir.call_deferred()


func _conta() -> void:
	# 10 níveis espalhados pelos ofícios que ainda não estão no máximo
	var P = main.ProgressaoScript
	for i in 10:
		for of in Game.OFICIOS:
			if P.nivel(of) < P.NIVEL_MAX:
				P._dados(of)["xp"] = P.xp_total(P.nivel(of) + 1)
				break
	main.progressao.carregar(main.player)
	Save.account["lascas"] = int(Save.account.get("lascas", 0)) + 500
	Save.save_account()
	main.hud.toast("+10 níveis de renome e +500 Lascas.")
	abrir.call_deferred()


# ---------------------------------------------------------------- truques

func _alternar(qual: String) -> void:
	set(qual, not bool(get(qual)))
	abrir.call_deferred()


func _menu_teleporte() -> void:
	var o: Array = [_opt("Vila (Sino-Brasa)", _ir.bind(Vector3(0, 0, 6)))]
	for r in main.regioes:
		o.append(_opt(String(r["nome"]), _ir.bind(r["centro"])))
	if main.masmorra.aberta():
		o.append(_opt("Entrada da Fenda", _ir.bind(main.masmorra.entrada_pos)))
	if is_instance_valid(main.colossus):
		var c: Vector3 = main.colossus.global_position
		o.append(_opt("Perto do colosso", _ir.bind(c + (Vector3.ZERO - c).normalized() * 12.0)))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Teleportar", "Leva só você.", o)


func _ir(pos: Vector3) -> void:
	pos.y = 0.5
	main.player.global_position = pos
	main.player.velocity = Vector3.ZERO
	main.hud.minimapa.revelar(pos, 40.0)


func _menu_eventos() -> void:
	var o: Array = []
	var fase := "noite" if main.is_night else "dia"
	for id in Game.EVENTOS:
		var ev: Dictionary = Game.EVENTOS[id]
		o.append(_opt("%s (%s)  ·  %s" % [ev["nome"], ev["fase"], ev["desc"]], _evento.bind(id), ev["fase"] == fase))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Evento da vez", "Só dá para pôr um evento da fase atual (%s)." % fase, o)


func _menu_tempo() -> void:
	var o: Array = [_opt("Tempo normal", _tempo_do_dia.bind(""))]
	for id in main.TempoScript.TIPOS:
		o.append(_opt(String(main.TempoScript.TIPOS[id]["nome"]), _tempo_do_dia.bind(id)))
	o.append(_opt(String(main.TempoScript.TROVOADA["nome"]), _tempo_do_dia.bind("trovoada")))
	o.append(_opt("Terminar a mudança do mapa agora", main.clima.pular))
	o.append(_opt("Voltar", abrir))
	main.menu.open("Tempo do dia", "O mapa muda aos poucos (uns 40 s). A última opção pula direto para o fim.", o)


func _tempo_do_dia(id: String) -> void:
	main.tempo.definir(id)
	main.hud.toast(main.tempo.texto() if id != "" else "Tempo normal.")


func _evento(id: String) -> void:
	main.definir_evento(id)
	if id == "caravana" and not main.caravana.aqui():
		main.caravana.iniciar()  # no painel de teste ele vem mesmo sem barca consertada
	main.hud.toast("Evento: %s." % Game.EVENTOS[id]["nome"])


func _revelar_mapa() -> void:
	var m = main.hud.minimapa
	for i in m.explorado.size():
		m.explorado[i] = 1
	m._nevoa_mudou = true
	main.hud.toast("Mapa revelado.")
	abrir.call_deferred()
