## Ensaio de balanceamento: bots jogam uma temporada inteira no jogo de verdade (main.tscn, sem tela)
## e anotam, dia a dia, economia, dificuldade e o que deu errado. Serve para achar picos de dificuldade
## e economia quebrada; o relatório sai em JSON e é resumido por tools/relatorio_ensaio.py.
##
## Uso (Godot 4.6, sem tela):
##   godot --headless --path . res://tests/ensaio_bots.tscn -- --jogadores=1 --dificuldade=chama_firme --semente=1 --saida=/tmp/ensaio.json
## Opções: --jogadores=1..6  --dificuldade=<id de Game.DIFICULDADES>  --semente=N  --escala=6 (velocidade do tempo)
##         --dias=20 (para antes)  --saida=arquivo.json
##
## Como o bot joga (de propósito simples e "honesto"):
## - Anda em linha reta na velocidade do jogador (sem colisão: não fica preso em muro, rampa ou água).
##   Isso deixa o bot um pouco melhor que um jogador no deslocamento; o resto usa as regras reais do jogo.
## - De dia: compra a próxima melhoria da lista (arma, armadura, torres, portões, sino, oficinas...) quando
##   tem material; senão vai colher o material que mais falta, abre baús das regiões, faz o pedido do Quadro
##   de entrega, a Fenda (se já tem arma) e compra receitas/itens da Caravana. Guarda tudo no Baú da Vila.
## - De noite: guarda a mochila, fica perto do portão mais atacado e bate nos Enfumados com os golpes,
##   habilidades e o Frasco de Brasa do jogo. Em noite de colosso, vai ao encontro dele quando ele chega perto.
## - No coop, os outros bots são jogadores "remotos" no anfitrião (sem rede), cada um com um ofício.
extends Node

const PlayerScript_ref = preload("res://scripts/player.gd")
const OFICIOS_BOT := ["fundidor", "curandeira", "batedor", "sineiro", "armadilheiro", "andarilho"]
const AMOSTRA := 1.0  # segundos de jogo entre amostras

var main
var args := {}
var bots: Array = []  # [{p, papel, estado, alvo, ...}]
var rel := {}  # relatório
var dia_atual := {}
var _t_amostra := 0.0
var _ultimo_dia := 0
var _era_noite := false
var _inicio_real := 0
var _tempo_jogo := 0.0
var _fim := false
var _compras_feitas: Array = []
var _total_ant := {}
var _chefe_info := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--") and "=" in a:
			var kv := a.substr(2).split("=", true, 1)
			args[kv[0]] = kv[1]
	var semente := int(args.get("semente", "1"))
	seed(semente)
	Engine.time_scale = float(args.get("escala", "6"))
	Engine.max_physics_steps_per_frame = 16
	Save.season_path = "user://ensaio_temporada_%d.json" % semente
	Save.account_path = "user://ensaio_conta_%d.json" % semente
	Save.delete_season()
	for k in ["partidas", "feitos", "classes", "xp_conta"]:
		Save.account.erase(k)
	Save.account["oficio"] = "fundidor"
	Save.account["mods_ativos"] = []
	Save.account["tutorial"] = true
	for k in ["casa", "bau_pessoal", "resgatados", "recorde_sem_fim", "bestiario", "dificuldade"]:
		Save.account.erase(k)
	Game.settings["tudo_liberado"] = true  # para poder escolher qualquer dificuldade
	var limite := float(args.get("limite_real", "7000"))
	get_tree().create_timer(limite, true, false, true).timeout.connect(func():
		_terminar("tempo real esgotado"))
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	if main.get("rng") != null:
		main.rng.seed = semente
	_iniciar.call_deferred()


func _wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _iniciar() -> void:
	await _wait(0.3)
	var p = main.player
	main.dificuldade = String(args.get("dificuldade", Game.DIFICULDADE_PADRAO))
	main._choose_oficio(p, OFICIOS_BOT[0], true)
	await _wait(0.2)
	if main.menu.is_open:
		main.menu.close()
	# a bagagem de uma conta nova, escolhida no lobby: o machado e a lenha
	main._enter_preparo()
	main.escolher_item("machado")
	main.escolher_item("lenha")
	if main.menu.is_open:
		main.menu.close()
	var n := clampi(int(args.get("jogadores", "1")), 1, 6)
	rel = {"jogadores": n, "dificuldade": main.dificuldade, "semente": int(args.get("semente", "1")),
		"escala": Engine.time_scale, "dias": [], "compras": [], "colossos": [], "resultado": "", "dia_final": 0,
		"mortes": 0, "erros": []}
	_novo_dia()
	var lider := _novo_bot(p, 0)
	for i in range(1, n):
		var id := 100 + i
		main.criar_remoto(id)
		var rp = main.remotos[id]
		main._choose_oficio(rp, OFICIOS_BOT[i % OFICIOS_BOT.size()], false)
		rp.equipar("machado_pedra")  # a bagagem de cada um
		rp.apply_loadout(true)
		bots.append(_novo_bot(rp, i))
	bots.push_front(lider)
	_pegar_a_melhor()
	main.begin_season()
	await _wait(0.2)
	if main.camera_cena and main.cenas.has_method("pular"):
		main.cenas.pular()
	_inicio_real = Time.get_ticks_msec()
	_total_ant = _estoque_total()
	_novo_dia()
	print("ENSAIO começou: %d jogador(es), %s, semente %s" % [n, main.dificuldade, args.get("semente", "1")])


func _novo_bot(p, i: int) -> Dictionary:
	return {"p": p, "i": i, "estado": "", "alvo": null, "destino": Vector3.ZERO, "golpe_cd": 0.0, "morreu": false,
		"respawn": 0.0, "parado": 0.0, "ult_pos": p.global_position, "fenda": false}


# ---------------------------------------------------------------- relógio

func _physics_process(delta: float) -> void:
	if bots.is_empty() or _fim or main == null:
		return
	if main.menu.is_open:
		_resolver_menu()
	if main.camera_cena and main.cenas.has_method("pular"):
		main.cenas.pular()
	if get_tree().paused:
		return
	_tempo_jogo += delta
	if main.state != "playing":
		_terminar("vitória" if main.state == "won" else "derrota")
		return
	if main.day != _ultimo_dia:
		_fechar_dia()
		_novo_dia()
	if main.is_night != _era_noite:
		_era_noite = main.is_night
		if main.is_night:
			_comeco_noite()
		else:
			_fim_noite()
	if main.day > int(args.get("dias", "999")):
		_terminar("parou no dia %d" % main.day)
		return
	for b in bots:
		_cerebro(b, delta)
	_t_amostra -= delta
	if _t_amostra <= 0.0:
		_t_amostra = AMOSTRA
		_amostrar()
		if args.has("depurar") and int(_tempo_jogo) % 10 == 0:
			for b in bots:
				var p = b["p"]
				print("    bot%d %s pos %s alvo %s hp %d arma %s mochila %s" % [b["i"], b["estado"], p.global_position.snapped(Vector3.ONE), b["alvo"].global_position.snapped(Vector3.ONE) if b["alvo"] is Node3D and is_instance_valid(b["alvo"]) else "-", p.health, p.weapon_id, Game.mochila(p)])


## Fecha menus que o jogo abre sozinho (votação das bênçãos, avisos, conversa).
func _resolver_menu() -> void:
	if main.votacao.ativa():
		var pref := ["lamina_benta", "vigor", "brasa_farta", "coleta_rapida", "sino_vivo", "torres_ardentes", "vigias_fortes", "passo_leve"]
		var escolha := 0
		var melhor := 99
		for i in main.votacao.opcoes.size():
			var r := pref.find(String(main.votacao.opcoes[i]))
			if r >= 0 and r < melhor:
				melhor = r
				escolha = i
		var nome: String = main.votacao.opcoes[escolha]
		for b in bots:
			main.votacao.votar(1 if b["i"] == 0 else int(b["p"].peer_id), escolha)
		_anotar_compra("bênção", nome, {})
	if main.menu.is_open:
		main.menu.close()


# ---------------------------------------------------------------- cérebro

func _cerebro(b: Dictionary, delta: float) -> void:
	var p = b["p"]
	if not is_instance_valid(p):
		return
	b["golpe_cd"] -= delta
	if p.dead:
		if not b["morreu"]:
			b["morreu"] = true
			b["respawn"] = p.RESPAWN_COOP if p.remoto else p.RESPAWN_TIME
			rel["mortes"] += 1
			dia_atual["mortes"] += 1
			if main.is_night:
				dia_atual["mortes_noite"] += 1
		if p.remoto:
			b["respawn"] -= delta
			if b["respawn"] <= 0.0:
				p._respawn()
		return
	b["morreu"] = false
	# o bot anda sem colidir com o cenário (senão fica preso em muro, rampa e beira de lago);
	# o chão vem do relevo do jogo
	p.collision_mask = 0
	p.velocity = Vector3.ZERO
	if not main.masmorra.dentro(p.global_position):
		p.global_position.y = main.altura(p.global_position) + 0.05
	if p.remoto:
		# no anfitrião sem rede ninguém desconta as recargas dos remotos
		p.skill_cd -= delta
		p.skill2_cd -= delta
		p.frasco_cd -= delta
	# vida baixa: Frasco de Brasa
	if p.health < p.max_health * 0.35 and p.frasco > 0 and p.frasco_cd <= 0.0:
		p.usar_frasco()
	if main.masmorra.dentro(p.global_position):
		_na_fenda(b, delta)
		return
	if main.is_night:
		_noite(b, delta)
	else:
		_dia(b, delta)


func _dia(b: Dictionary, delta: float) -> void:
	var p = b["p"]
	# quem é atacado revida
	var perto = _inimigo_perto(p.global_position, 5.0, true)
	if perto != null:
		_lutar(b, perto, delta)
		return
	var lider: bool = b["i"] == 0
	# Enfumados que sobraram da noite perto da vila: limpar antes de sair
	var invasor = _inimigo_perto(Vector3.ZERO, 40.0, false)
	if invasor != null and not main.masmorra.dentro(invasor.global_position):
		_lutar(b, invasor, delta)
		return
	# Caravana do Sal (dias pares): escoltar o Tobias até a vila
	if main.caravana.a_caminho() and (b["i"] == 1 or bots.size() == 1) and main.phase_left > 40.0:
		var t: Vector3 = main.tobias.global_position
		var e_t = _inimigo_perto(t, 14.0, false)
		if e_t != null:
			_lutar(b, e_t, delta)
		else:
			_ir(b, t, 3.0, delta)
		dia_atual["escolta"] = true
		return
	var fim_do_dia: bool = main.phase_left < 35.0
	var cheia := Game.espacos_usados(p) >= Game.MOCHILA_ESPACOS - 1
	for k in Game.mochila(p):
		if int(Game.mochila(p)[k]) >= Game.MOCHILA_PILHA - 4:
			cheia = true
	if b["estado"] != "esperar" and (fim_do_dia or cheia):
		b["estado"] = "guardar"
	match String(b["estado"]):
		"guardar":
			if _ir(b, main.bau_vila.global_position, 2.5, delta):
				Game.guardar_tudo(p)
				b["estado"] = ""
				if lider:
					_abrir_portoes()
					_comprar()
				if fim_do_dia:
					b["estado"] = "esperar"
			return
		"esperar":
			_ir(b, _posto(b), 1.5, delta)
			return
		"fenda":
			if not main.masmorra.aberta() or main.masmorra.estado == "vencida":
				b["estado"] = ""
				return
			if _ir(b, main.masmorra.entrada_pos, 1.6, delta):
				main.masmorra.entrar(p)
				b["fenda"] = true
				dia_atual["fenda"] = true
			return
		"bau_regiao":
			var c = b["alvo"]
			if c == null or not is_instance_valid(c) or c.opened:
				b["estado"] = ""
				return
			if _ir(b, c.global_position, 1.6, delta):
				var txt: String = c.open_chest(p)
				dia_atual["baus"] += 1
				b["estado"] = ""
			return
		"visitar":
			if not main.missoes.ativo():
				b["estado"] = ""
				return
			if _ir(b, main.missoes.atual["pos"], 4.0, delta):
				b["estado"] = ""
			return
		"colher":
			var r = b["alvo"]
			if r == null or not is_instance_valid(r) or r.hits_left <= 0 or not r.visible:
				b["estado"] = ""
				return
			if _ir(b, r.global_position, minf(float(Game.WEAPONS[p.weapon_id]["alcance"]), p.TIRO_COLHE) * 0.7 + float(r.hit_radius), delta):
				_bater(b, r.global_position)
			return
	# decidir o que fazer agora
	if lider:
		_comprar()
	if lider and main.masmorra.aberta() and main.masmorra.estado != "vencida" and p.weapon_id != "maos" \
			and main.phase_left > 110.0 and not main.na_nevoa(main.masmorra.entrada_pos):
		b["estado"] = "fenda"
		return
	if main.missoes.ativo() and String(main.missoes.atual["tipo"]) == "visitar" and b["i"] == bots.size() - 1 \
			and main.phase_left > 80.0:
		b["estado"] = "visitar"
		return
	var c = _bau_perto(p.global_position, 70.0)
	if c != null:
		b["estado"] = "bau_regiao"
		b["alvo"] = c
		return
	var tipo := _material_que_falta(b)
	var r = _recurso_perto(p, tipo)
	if r == null:
		r = _recurso_perto(p, "")
	if r != null:
		b["estado"] = "colher"
		b["alvo"] = r
	else:
		_ir(b, _posto(b), 2.0, delta)


func _noite(b: Dictionary, delta: float) -> void:
	var p = b["p"]
	if Game.espacos_usados(p) > 0 and Util_dist(p.global_position, Vector3.ZERO) < 30.0:
		if _ir(b, main.bau_vila.global_position, 2.5, delta):
			Game.guardar_tudo(p)
		return
	var colosso = main.colossus
	if is_instance_valid(colosso) and colosso.health > 0.0 and _cuidar_do_colosso(b, colosso, delta):
		return
	var alvo = _inimigo_perto(p.global_position, 14.0, false)
	if alvo == null:
		alvo = _inimigo_perto(Vector3.ZERO, 32.0, false)
	if alvo != null:
		_lutar(b, alvo, delta)
	else:
		_ir(b, _posto(b), 2.0, delta)


## O ponto fraco de cada colosso, do jeito que o jogo explica nos avisos:
## Tecelão = cortar os fios-âncora; Arauto = afinar no Sino-Brasa; Silêncio = tocar o sino reforjado
## e, no ato 2, quebrar os Sinos Mudos em volta dele.
## No coop, metade do grupo segura os Enfumados na vila e a outra cuida do colosso.
func _cuidar_do_colosso(b: Dictionary, c, delta: float) -> bool:
	var p = b["p"]
	if bots.size() >= 3 and b["i"] % 2 == 1:
		return false
	var perto_da_vila := Util_dist(c.global_position, Vector3.ZERO) < 90.0
	var tem_ancora: bool = c.kind == "tecelao" or (c.kind == "silencio" and c.shield <= 0)
	match String(c.kind if tem_ancora and c._anchors_alive() > 0 else ("arauto" if c.kind == "silencio" else c.kind)):
		"tecelao", "silencio":
			var ancora = null
			var md := INF
			for a in c.anchors:
				if is_instance_valid(a):
					var d := Util_dist(a.global_position, p.global_position)
					if d < md:
						md = d
						ancora = a
			if ancora != null:
				if _ir(b, ancora.global_position, float(Game.WEAPONS[p.weapon_id]["alcance"]) * 0.7 + 0.8, delta):
					_bater(b, ancora.global_position)
				return true
		"arauto", "silencio":
			var precisa: bool = (c.kind == "arauto" and c.tuned_left <= 0.0 and Util_dist(c.global_position, Vector3.ZERO) < 45.0) \
				or (c.kind == "silencio" and c.shield > 0 and Util_dist(c.global_position, Vector3.ZERO) < 70.0)
			if precisa and b["i"] == 0:
				if _ir(b, main.bell.global_position, 4.5, delta):
					var msg: String = c.bell_action()
					if msg != "":
						dia_atual["sino_tocado"] = int(dia_atual.get("sino_tocado", 0)) + 1
				return true
	if perto_da_vila or bots.size() >= 3:
		_lutar(b, c, delta)
		return true
	return false


func _na_fenda(b: Dictionary, delta: float) -> void:
	var p = b["p"]
	var m = main.masmorra
	if m.estado == "vencida":
		if not m.bau_aberto:
			if _ir(b, m.bau.global_position, 1.6, delta):
				m.abrir_bau(p)
				dia_atual["fenda_vencida"] = true
		else:
			m.sair(p)
			b["estado"] = ""
		return
	var alvo = null
	var md := INF
	for e in m.inimigos:
		if is_instance_valid(e) and e.health > 0.0:
			var d := Util_dist(e.global_position, p.global_position)
			if d < md:
				md = d
				alvo = e
	if alvo == null:
		if main.phase_left < 20.0 or not m.aberta():
			m.sair(p)
			b["estado"] = ""
		return
	if main.phase_left < 12.0:
		m.sair(p)
		b["estado"] = ""
		return
	_lutar(b, alvo, delta)


# ---------------------------------------------------------------- ações

func _lutar(b: Dictionary, e, delta: float) -> void:
	var p = b["p"]
	var w: Dictionary = Game.WEAPONS[p.weapon_id]
	var alcance := float(w["alcance"]) * 0.85 + float(e.hit_radius)
	if _ir(b, e.global_position, alcance, delta):
		# habilidade do ofício quando há gente em volta (ou é um colosso)
		if p.skill_cd <= 0.0 and (e.is_colossus or _contar_inimigos(p.global_position, 5.0) >= 2):
			_virar(p, e.global_position)
			p._use_skill()
		elif p.skill2_cd <= 0.0 and p.has_method("_use_skill2") and Progressao_tem_q2(p) and e.is_colossus:
			p._use_skill2()
		_bater(b, e.global_position)


func Progressao_tem_q2(p) -> bool:
	return p.nivel >= 3 and main.ProgressaoScript.tem_q2(p.oficio, p.arvore)


func _bater(b: Dictionary, onde: Vector3) -> void:
	var p = b["p"]
	if b["golpe_cd"] > 0.0 or p._golpe_pendente:
		return
	_virar(p, onde)
	b["golpe_cd"] = p._recarga_golpe(false) + 0.06
	p._attack(false)


func _virar(p, onde: Vector3) -> void:
	var to: Vector3 = (onde - p.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.05:
		p.facing = to.normalized()
		p.visual.rotation.y = atan2(-p.facing.x, -p.facing.z)


## Anda em linha reta até perto de `dest`. Devolve true quando já chegou.
func _ir(b: Dictionary, dest: Vector3, raio: float, delta: float) -> bool:
	var p = b["p"]
	var to: Vector3 = (dest - p.global_position) * Vector3(1, 0, 1)
	var d := to.length()
	if d <= raio:
		return true
	var vel: float = PlayerScript_ref.SPEED * float(p.speed_mult)
	if main.evento == "vento":
		vel *= 1.2
	if main.tem_bencao("passo_leve"):
		vel *= 1.1
	if p.slow_left > 0.0 and p.armor_id != "capa_charco":
		vel *= 0.5
	if main.tempo != null:
		vel *= main.tempo.vel()
	var passo := minf(d - raio * 0.5, vel * delta)
	var novo: Vector3 = p.global_position + to / d * passo
	if not main.masmorra.dentro(novo):
		novo.y = main.altura(novo) + 0.05
	p.global_position = novo
	p.velocity = Vector3.ZERO
	p.facing = to / d
	if p.remoto:
		p.alvo_pos = novo
	return false


func _posto(b: Dictionary) -> Vector3:
	# perto do portão mais pressionado (ou um portão por bot)
	var portoes: Array = get_tree().get_nodes_in_group("portoes")
	if portoes.is_empty():
		return Vector3(0, 0, 6)
	var g = portoes[b["i"] % portoes.size()]
	if main.is_night:
		var mais := -1
		for pt in portoes:
			var n := _contar_inimigos(pt.global_position, 14.0)
			if n > mais:
				mais = n
				g = pt
	return g.global_position * 0.82


func _abrir_portoes() -> void:
	for g in get_tree().get_nodes_in_group("portoes"):
		if not g.aberto and not g.caido():
			g.definir_aberto(true)


# ---------------------------------------------------------------- compras (líder)

## Lista de compras em ordem de prioridade: [rótulo, custo, Callable que compra, condição extra].
func _plano() -> Array:
	var p = main.player
	var l: Array = []
	var arma := func(id: String):
		return [ "arma:" + id, Game.WEAPONS[id]["custo"], func(): main._craft(p, "arma", id); _armar_todos(id),
			_arma_melhor(id) and main.tem_receita(id) and int(Game.WEAPONS[id].get("oficina", 1)) <= int(main.oficinas["ivo"]) ]
	var armadura := func(id: String):
		var a: Dictionary = Game.ARMORS[id]
		return [ "armadura:" + id, a["custo"], func(): main._craft(p, "armadura", id); _vestir_todos(id),
			float(a["vida"]) > float(Game.ARMORS[p.armor_id]["vida"]) and int(a.get("oficina", 1)) <= int(main.oficinas["nena"])
			and main.tem_receita(id) and (not a.has("requer") or Game.unlocks.has(a["requer"])) ]
	l.append(arma.call("machado_madeira"))
	l.append(armadura.call("gibao_casca"))
	l.append(arma.call("machado_pedra"))
	l.append(["torre", main.custo_vila(Game.COSTS["torre"]), func(): _erguer_torre(), _bases_livres() > 2])
	l.append(["munição", main.municao.LOTES["comum"]["custo"], func(): _abastecer(), _tiros_faltando() > 0 and Game.total("mun_comum") < 40])
	l.append(armadura.call("couraca_pedra"))
	l.append(["sino:2", main.custo_vila(Game.BELL_LEVELS[1]["custo"]) if main.bell.level < 2 else {}, func(): main._upgrade_bell(false), main.bell.level == 1])
	l.append(["torre", main.custo_vila(Game.COSTS["torre"]), func(): _erguer_torre(), _bases_livres() > 0])
	l.append(arma.call("martelo_pedra"))
	l.append(["portão:2", main.custo_vila(Game.PORTOES[1]["custo"]), func(): _subir_portao(2), _portoes_abaixo(2) > 0])
	l.append(["oficina:ivo2", main.custo_vila(Game.OFICINAS["ivo"][1]["custo"]), func(): main._melhorar_oficina(p, "ivo", false); _pegar_a_melhor(),
		int(main.oficinas["ivo"]) == 1 and main.colossos_para_oficina(Game.OFICINAS["ivo"][1]) == 0])
	l.append(["oficina:nena2", main.custo_vila(Game.OFICINAS["nena"][1]["custo"]), func(): main._melhorar_oficina(p, "nena", false),
		int(main.oficinas["nena"]) == 1 and main.colossos_para_oficina(Game.OFICINAS["nena"][1]) == 0])
	l.append(arma.call("racha_nevoa"))
	l.append(armadura.call("manto_sal"))
	l.append(armadura.call("carapaca"))
	l.append(["muralha:2", main.custo_vila(Game.MURALHA[1]["custo"]), func(): main._upgrade_muralha(), int(main.muralha_nivel) == 1])
	l.append(["vigias:2", main.custo_vila(Game.TREINO_VIGIAS[1]["custo"]), func(): _treinar_vigias(2), _vigias_abaixo(2) > 0])
	l.append(["torre:2", main.custo_vila(Game.TORRES[1]["custo"]), func(): _subir_torre(2), _torres_abaixo(2) > 0 and Game.fragments >= 1])
	l.append(["sino:3", main.custo_vila(Game.BELL_LEVELS[2]["custo"]), func(): main._upgrade_bell(false), main.bell.level == 2])
	l.append(["portão:3", main.custo_vila(Game.PORTOES[2]["custo"]), func(): _subir_portao(3), _portoes_abaixo(3) > 0 and Game.fragments >= 1])
	l.append(["oficina:nena3", main.custo_vila(Game.OFICINAS["nena"][2]["custo"]), func(): main._melhorar_oficina(p, "nena", false),
		int(main.oficinas["nena"]) == 2 and main.colossos_para_oficina(Game.OFICINAS["nena"][2]) == 0])
	l.append(armadura.call("couraca_brasa"))
	l.append(["oficina:ivo3", main.custo_vila(Game.OFICINAS["ivo"][2]["custo"]), func(): main._melhorar_oficina(p, "ivo", false); _pegar_a_melhor(),
		int(main.oficinas["ivo"]) == 2 and main.colossos_para_oficina(Game.OFICINAS["ivo"][2]) == 0])
	l.append(arma.call("lamina_sino"))
	l.append(["vigias:3", main.custo_vila(Game.TREINO_VIGIAS[2]["custo"]), func(): _treinar_vigias(3), _vigias_abaixo(3) > 0])
	l.append(["muralha:3", main.custo_vila(Game.MURALHA[2]["custo"]), func(): main._upgrade_muralha(), int(main.muralha_nivel) == 2])
	l.append(["torre:3", main.custo_vila(Game.TORRES[2]["custo"]), func(): _subir_torre(3), _torres_abaixo(3) > 0 and Game.fragments >= 2])
	return l


func _arma_melhor(id: String) -> bool:
	return _dano_da_secundaria(main.player) < float(Game.WEAPONS[id]["dano"])


func _dano_da_secundaria(p) -> float:
	return float(Game.WEAPONS.get(p.secundaria(), {}).get("dano", 0.0))


## A arma comprada é a secundária: cada bot luta com a mais forte das duas (a da classe melhora com a forja).
func _pegar_a_melhor() -> void:
	const DeClasse = preload("res://scripts/armas_de_classe.gd")
	for b in bots:
		var p = b["p"]
		if p.arma_b != "" and DeClasse.dano(p.arma_b) > DeClasse.dano(p.weapon_id):
			p.equipar(p.arma_b)


## A próxima compra que ainda está liberada (com ou sem material).
func _proxima_compra() -> Array:
	for item in _plano():
		if bool(item[3]) and not (item[1] as Dictionary).is_empty():
			return item
	return []


func _comprar() -> void:
	_carregar_torres()
	# o lucro de pedidos de entrega e da Caravana vem antes
	if main.missoes.ativo() and String(main.missoes.atual["tipo"]) == "entregar":
		var custo := {String(main.missoes.atual["alvo"]): int(main.missoes.atual["qtd"])}
		if Game.can_pay(custo, main.player):
			main.missoes.entregar(main.player)
			dia_atual["pedido"] = true
			_anotar_compra("pedido", String(main.missoes.atual["alvo"]), custo)
	if main.caravana.estado == "chegou":
		for i in range(main.caravana.ofertas.size() - 1, -1, -1):
			var o: Dictionary = main.caravana.ofertas[i]
			if String(o["tipo"]) in ["receita", "sino"] and Game.can_pay(o["custo"], main.player):
				_anotar_compra("caravana:" + String(o["tipo"]), String(o.get("id", "")), o["custo"])
				main.caravana.comprar(main.player, i)
				if main.menu.is_open:
					main.menu.close()
	# conserto da muralha e dos portões (barato) quando algo caiu ou está pela metade
	var ferido := false
	for m in get_tree().get_nodes_in_group("muralha"):
		if m.caido() or float(m.health) < float(m.max_health) * 0.6:
			ferido = true
	var conserto: Dictionary = main.custo_conserto() if main.has_method("custo_conserto") else Game.CONSERTO_MURALHA
	if ferido and Game.can_pay(conserto, main.player):
		main._repair_muralha()
		_anotar_compra("conserto", "muralha", conserto)
	for k in 4:
		var item := _proxima_compra()
		if item.is_empty():
			_oferecer_sobra({})
			return
		if not Game.can_pay(item[1], main.player):
			# guarda o que a próxima compra pede e oferece só o que passar disso
			_oferecer_sobra(item[1])
			return
		var antes := _estoque_total()
		(item[2] as Callable).call()
		if main.menu.is_open:
			main.menu.close()
		var depois := _estoque_total()
		var gastou := false
		for r in antes:
			if int(depois.get(r, 0)) < int(antes[r]):
				gastou = true
		if not gastou:
			rel["erros"].append("dia %d: compra %s não gastou nada (bloqueada?)" % [main.day, item[0]])
			return
		_anotar_compra("compra", String(item[0]), item[1])


## Vila no máximo: o que passar da reserva vai para a Pira de Oferenda (buff da equipe por 2 dias).
const RESERVA_PIRA := {"madeira": 200, "pedra": 200, "sal": 150, "brasa": 150}
func _oferecer_sobra(guardar: Dictionary) -> void:
	if main.get("pira") == null:
		return
	# guarda também o que as próximas 4 compras do plano vão pedir (antes, a pira comia o dinheiro
	# dos vigias e do Sino e a vila caía na noite 7 da Noite sem Fim)
	var futuro := {}
	var n_fut := 0
	for item in _plano():
		if not bool(item[3]) or (item[1] as Dictionary).is_empty():
			continue
		for r in item[1]:
			futuro[r] = int(futuro.get(r, 0)) + int(item[1][r])
		n_fut += 1
		if n_fut >= 4:
			break
	for volta in 40:
		var deu := false
		for k in RESERVA_PIRA:
			var lote: int = int(main.pira.LOTE[k])
			var reserva: int = maxi(int(RESERVA_PIRA[k]), int(guardar.get(k, 0)) + int(futuro.get(k, 0)))
			if main.pira.aceita() and Game.total(k, main.player) >= reserva + lote:
				var acesas0: int = main.pira.acesas
				main.pira.oferecer(k, lote)
				if main.menu.is_open:
					main.menu.close()
				dia_atual["pira"] = int(dia_atual.get("pira", 0)) + lote * int(main.pira.VALOR[k])
				if main.pira.acesas > acesas0:
					_anotar_compra("pira", String(main.pira.ativas[-1][0]), {})
				deu = true
		if not deu:
			return


func _anotar_compra(tipo: String, o_que: String, custo: Dictionary) -> void:
	var c := {"dia": main.day, "noite": main.is_night, "t": snappedf(_tempo_jogo, 0.1), "tipo": tipo, "item": o_que, "custo": custo}
	rel["compras"].append(c)
	dia_atual["compras"].append(o_que)
	print("  [dia %d] %s: %s %s" % [main.day, tipo, o_que, Game.cost_str(custo)])


func _armar_todos(id: String) -> void:
	for b in bots:
		var p = b["p"]
		if p != main.player and float(Game.WEAPONS[id]["dano"]) > _dano_da_secundaria(p):
			# no coop cada um compra a sua: cobra de novo (o primeiro já foi pago em _craft)
			if Game.pay_cost(Game.WEAPONS[id]["custo"], main.player):
				p.equipar(id)
	_pegar_a_melhor()


func _vestir_todos(id: String) -> void:
	for b in bots:
		var p = b["p"]
		if p != main.player and float(Game.ARMORS[id]["vida"]) > float(Game.ARMORS[p.armor_id]["vida"]):
			if Game.pay_cost(Game.ARMORS[id]["custo"], main.player):
				p.armor_id = id
				p.apply_loadout()


func _bases_livres() -> int:
	var n := 0
	for base in get_tree().get_nodes_in_group("bases_torre"):
		if base.visible:
			n += 1
	return n


func _erguer_torre() -> void:
	for base in get_tree().get_nodes_in_group("bases_torre"):
		if base.visible:
			main._build_on_base(main.player, base)
			main._refresh_bases()
			return


func _torres() -> Array:
	return get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre")


## Tiros que as torres pedem para passar a noite (metade do que cabe nelas).
func _tiros_faltando() -> int:
	var n := 0
	for s in _torres():
		n += maxi(0, int(s.mun_max() * 0.5) - s.municao)
	return n


func _abastecer() -> void:
	main.municao.fabricar(main.player, "comum")
	main.menu.close()
	_carregar_torres()


## Completa as torres com a munição comum que houver no baú.
func _carregar_torres() -> void:
	for s in _torres():
		if s.municao < s.mun_max() and Game.total("mun_comum") > 0:
			main.municao.carregar(s, "comum")


func _torres_abaixo(n: int) -> int:
	return _torres().filter(func(s): return int(s.nivel()) < n).size()


func _subir_torre(n: int) -> void:
	for s in _torres():
		if int(s.nivel()) < n and Game.pay_cost(main.custo_vila(Game.TORRES[n - 1]["custo"]), main.player):
			s.set_nivel_torre(n)
			return


func _portoes_abaixo(n: int) -> int:
	return get_tree().get_nodes_in_group("portoes").filter(func(g): return int(g.level) < n).size()


func _subir_portao(n: int) -> void:
	for g in get_tree().get_nodes_in_group("portoes"):
		if int(g.level) < n and Game.pay_cost(main.custo_vila(Game.PORTOES[n - 1]["custo"]), main.player):
			g.set_level(n, false)
			return


func _vigias_abaixo(n: int) -> int:
	return get_tree().get_nodes_in_group("vigias").filter(func(v): return int(v.nivel) < n).size()


func _treinar_vigias(n: int) -> void:
	for v in get_tree().get_nodes_in_group("vigias"):
		if int(v.nivel) < n:
			main._treinar_vigia(v)
			return


## Material que mais falta para as próximas compras (soma das 3 próximas, em proporção).
func _material_que_falta(b: Dictionary) -> String:
	var p = b["p"]
	var pode_sal: bool = int(p.gather) >= int(Game.MIN_GATHER["sal"]) and p.weapon_id != "maos"
	var precisa := {}
	var n := 0
	for item in _plano():
		if not bool(item[3]) or (item[1] as Dictionary).is_empty():
			continue
		for k in item[1]:
			precisa[k] = int(precisa.get(k, 0)) + int(item[1][k])
		n += 1
		if n >= 3:
			break
	var pior := ""
	var falta_max := 0.0
	for k in ["madeira", "pedra", "sal"]:
		if not precisa.has(k) or (k == "sal" and not pode_sal):
			continue
		var falta := float(int(precisa[k]) - Game.total(k, main.player)) / float(int(precisa[k]))
		if falta > falta_max:
			falta_max = falta
			pior = k
	if pior == "":
		# só falta brasa/cinza/material raro (vem dos Enfumados, baús e pedidos): colhe o que estiver mais baixo
		var lista := ["madeira", "pedra", "sal"] if pode_sal else ["madeira", "pedra"]
		lista.sort_custom(func(a, c): return Game.total(a, main.player) < Game.total(c, main.player))
		return lista[b["i"] % 2] if bots.size() > 1 else lista[0]
	return pior


# ---------------------------------------------------------------- buscas

func _recurso_perto(p, tipo: String):
	var melhor = null
	var md := INF
	var pode_sal: bool = int(p.gather) >= int(Game.MIN_GATHER["sal"]) and p.weapon_id != "maos"
	for r in get_tree().get_nodes_in_group("recursos"):
		if not is_instance_valid(r) or r.hits_left <= 0 or not r.visible:
			continue
		if tipo != "" and r.kind != tipo:
			continue
		if r.kind == "sal" and not pode_sal:
			continue
		if main.na_nevoa(r.global_position) or main.dano_clima(r.global_position) > 0.0:
			continue
		if _ocupado_por_outro(p, r):
			continue
		var d := Util_dist(r.global_position, p.global_position)
		if d < md:
			md = d
			melhor = r
	return melhor


func _ocupado_por_outro(p, r) -> bool:
	for b in bots:
		if b["p"] != p and b["alvo"] == r and b["estado"] == "colher":
			return true
	return false


func _bau_perto(pos: Vector3, raio: float):
	for c in main.chests:
		if is_instance_valid(c) and not c.opened and Util_dist(c.global_position, pos) < raio and not main.na_nevoa(c.global_position) \
				and main.dano_clima(c.global_position) <= 0.0:
			return c
	return null


func _inimigo_perto(pos: Vector3, raio: float, so_quem_ataca: bool):
	var melhor = null
	var md := raio
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.health <= 0.0 or e.kind == "boneco" or main.masmorra.dentro(e.global_position):
			continue
		if e.bicho == "foge" or (e.bicho != "" and not so_quem_ataca):
			continue
		if so_quem_ataca and not (e.target is Node and e.target != null and e.target.is_in_group("players")):
			continue
		var d := Util_dist(e.global_position, pos)
		if d < md:
			md = d
			melhor = e
	return melhor


func _contar_inimigos(pos: Vector3, raio: float) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.health > 0.0 and e.bicho == "" and Util_dist(e.global_position, pos) < raio:
			n += 1
	return n


static func Util_dist(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# ---------------------------------------------------------------- telemetria

func _estoque_total() -> Dictionary:
	var t := {}
	for k in Game.stock:
		t[k] = int(Game.stock[k])
	for q in Game.mochilas:
		var m: Dictionary = Game.mochilas[q]
		for k in m:
			t[k] = int(t.get(k, 0)) + int(m[k])
	return t


func _novo_dia() -> void:
	_ultimo_dia = main.day
	for b in bots:
		b["estado"] = ""
	dia_atual = {"dia": main.day, "evento_dia": main.evento, "evento_noite": "", "compras": [], "ganho": {}, "gasto": {},
		"estoque_amanhecer": _estoque_total(), "mortes": 0, "mortes_noite": 0, "baus": 0, "pedido": false, "fenda": false,
		"fenda_vencida": false, "inimigos_noite": 0, "abatidos_noite": 0, "sobraram": 0, "sino_min": 1.0, "sino_dano": 0.0,
		"portoes_caidos": 0, "portao_min": 1.0, "vida_min_jog": 1.0, "chefe": main.chefe_da_noite(main.day),
		"forca_noite": main.forca_da_noite(), "nivel": int(main.player.nivel), "arma": main.player.weapon_id,
		"armadura": main.player.armor_id, "sino_nivel": int(main.bell.level), "torres": _torres().size(),
		"pico_inimigos": 0, "t_real_s": 0.0, "escolta": false, "caravana": "", "sino_tocado": 0}


func _fechar_dia() -> void:
	dia_atual["estoque_fim"] = _estoque_total()
	dia_atual["t_real_s"] = (Time.get_ticks_msec() - _inicio_real) / 1000.0
	rel["dias"].append(dia_atual)
	_gravar()
	var d := dia_atual
	print("DIA %d | %s | arma %s | inimigos %d (abatidos %d, sobraram %d, pico %d) | sino mín %.0f%% | portões caídos %d | mortes %d | estoque %s | %.0f s reais" % [
		d["dia"], d["chefe"] if d["chefe"] != "" else "-", d["arma"], d["inimigos_noite"], d["abatidos_noite"], d["sobraram"], d["pico_inimigos"],
		100.0 * float(d["sino_min"]), d["portoes_caidos"], d["mortes"], Game.cost_str(d["estoque_fim"]), d["t_real_s"]])


var _inimigos_conectados := {}
var _sino_ant := 0.0
var _chefe_t0 := 0.0


func _comeco_noite() -> void:
	dia_atual["evento_noite"] = main.evento
	dia_atual["inimigos_noite"] = 0
	_sino_ant = main.bell.health
	get_tree().node_added.connect(_no_novo) if not get_tree().node_added.is_connected(_no_novo) else null
	if is_instance_valid(main.colossus):
		_chefe_t0 = _tempo_jogo
		_chefe_info = {"kind": String(main.colossus.kind), "dia": main.day, "vida": main.colossus.max_health,
			"t_ate_vila": -1.0, "t_morte": -1.0, "sino_dano": 0.0, "mortes": 0, "arma": main.player.weapon_id}
		main.colossus.died.connect(_chefe_caiu)


func _fim_noite() -> void:
	var sobra := 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e.is_queued_for_deletion() and e.health > 0.0 and e.bicho == "" and not e.is_guard and not main.masmorra.dentro(e.global_position):
			sobra += 1
	dia_atual["sobraram"] = sobra


func _no_novo(n: Node) -> void:
	if not main.is_night or not n.has_method("take_hit") or not n.is_in_group("enemies") and not ("kind" in n and "is_guard" in n):
		return
	_conectar_inimigo.call_deferred(n)


func _conectar_inimigo(n) -> void:
	if not is_instance_valid(n) or not n.is_in_group("enemies") or n.is_guard or n.bicho != "" or n.is_colossus:
		return
	if _inimigos_conectados.has(n.get_instance_id()):
		return
	_inimigos_conectados[n.get_instance_id()] = true
	dia_atual["inimigos_noite"] += 1
	n.died.connect(func(_e): if main.is_night: dia_atual["abatidos_noite"] += 1)


func _chefe_caiu(e) -> void:
	if e.health > 0.0:
		return
	_chefe_info["t_morte"] = snappedf(_tempo_jogo - _chefe_t0, 0.1)
	_chefe_info["sino_dano"] = snappedf(dia_atual["sino_dano"], 1.0)
	_chefe_info["mortes"] = dia_atual["mortes_noite"]
	rel["colossos"].append(_chefe_info.duplicate())
	print("  colosso %s caiu em %.0f s de jogo" % [_chefe_info["kind"], _chefe_info["t_morte"]])


func _amostrar() -> void:
	if String(main.caravana.estado) in ["caminho", "chegou", "fugiu"] and dia_atual["caravana"] != "chegou" and dia_atual["caravana"] != "fugiu":
		dia_atual["caravana"] = String(main.caravana.estado)
	var b = main.bell
	var f := float(b.health) / float(b.max_health)
	dia_atual["sino_min"] = minf(dia_atual["sino_min"], f)
	if b.health < _sino_ant:
		dia_atual["sino_dano"] += _sino_ant - b.health
	_sino_ant = b.health
	var caidos := 0
	for g in get_tree().get_nodes_in_group("portoes"):
		if g.caido():
			caidos += 1
		dia_atual["portao_min"] = minf(dia_atual["portao_min"], float(g.health) / maxf(1.0, float(g.max_health)))
	dia_atual["portoes_caidos"] = maxi(dia_atual["portoes_caidos"], caidos)
	for bb in bots:
		var p = bb["p"]
		dia_atual["vida_min_jog"] = minf(dia_atual["vida_min_jog"], float(p.health) / float(p.max_health))
	if main.is_night:
		dia_atual["pico_inimigos"] = maxi(dia_atual["pico_inimigos"], _contar_inimigos(Vector3.ZERO, 120.0))
	if is_instance_valid(main.colossus) and _chefe_info.get("t_ate_vila", 0.0) < 0.0 and Util_dist(main.colossus.global_position, Vector3.ZERO) < 45.0:
		_chefe_info["t_ate_vila"] = snappedf(_tempo_jogo - _chefe_t0, 0.1)
	# ganhos e gastos do dia (pela diferença do estoque)
	var agora := _estoque_total()
	for k in agora:
		var dlt := int(agora[k]) - int(_total_ant.get(k, 0))
		if dlt > 0:
			dia_atual["ganho"][k] = int(dia_atual["ganho"].get(k, 0)) + dlt
		elif dlt < 0:
			dia_atual["gasto"][k] = int(dia_atual["gasto"].get(k, 0)) - dlt
	_total_ant = agora


func _gravar() -> String:
	var saida := String(args.get("saida", "user://ensaio.json"))
	var f := FileAccess.open(saida, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(rel, "  "))
		f.close()
	return saida


func _terminar(motivo: String) -> void:
	if _fim:
		return
	_fim = true
	if not dia_atual.is_empty():
		_fechar_dia()
	rel["resultado"] = motivo
	rel["dia_final"] = main.day if main != null else 0
	rel["fragmentos"] = Game.fragments
	rel["bencaos"] = main.bencaos.duplicate() if main != null else []
	rel["nivel_final"] = int(main.player.nivel) if main != null else 0
	rel["tempo_jogo_s"] = snappedf(_tempo_jogo, 1.0)
	rel["tempo_real_s"] = (Time.get_ticks_msec() - _inicio_real) / 1000.0
	if is_instance_valid(main.colossus) and not _chefe_info.is_empty() and _chefe_info.get("t_morte", -1.0) < 0.0:
		_chefe_info["vida_restante"] = main.colossus.health
		rel["colossos"].append(_chefe_info.duplicate())
	var saida := _gravar()
	print("ENSAIO FIM: %s no dia %d (%d fragmentos, %d mortes, %.0f s de jogo em %.0f s reais) -> %s" % [
		motivo, rel["dia_final"], Game.fragments, rel["mortes"], _tempo_jogo, rel["tempo_real_s"], saida])
	get_tree().paused = false
	get_tree().quit(0)
