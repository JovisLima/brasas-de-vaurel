## Mede se alguém da vila atravessa construção ou passa por dentro de outra pessoa: um dia inteiro de rotina, uma
## invasão (vendedores e vigias lutando) e um dia de chuva (todos correm para casa, as chamas se apagam, os vigias
## ficam molhados e depois reacendem tudo com flechas de fogo), e os vigias saindo e voltando pelos portões abertos. As
## formas sólidas são medidas aqui, das colisões do jogo, sem usar as contas de quem anda.
## Uso (relógio fixo; PARTE=dia,invasao,fogo,chuva,portao escolhe o que rodar):
##   godot --headless --fixed-fps 30 --path . res://tests/multidao_teste.tscn
extends Node

const Util = preload("res://scripts/util.gd")

## Dois corpos a menos disto (m, centro a centro) estão um dentro do outro.
const DENTRO_DE_OUTRO := 0.5
## Quanto (m) o centro do corpo pode entrar numa construção antes de contar.
const ENTROU := 0.05

var main
var falhas := 0
var formas: Array = []  # [centro, meio, giro, redonda, nome, colisão (null = só se vê)]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://teste_multidao_temporada.json"
	Save.account_path = "user://teste_multidao_conta.json"
	Save.delete_season()
	Save.account["personagem"] = {"nome": "Teste", "sexo": "f"}
	Save.account["resgatados"] = ["fia", "quim", "tito", "bia"]
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_run.call_deferred()


func check(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas += 1


func quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _run() -> void:
	await quadros(8)
	main._choose_oficio(main.player, "fundidor", true)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.teste_dev.imortal = true
	main.player.global_position = Vector3(0, 0.3, 9.0)
	await quadros(5)
	_medir_formas()
	print("%d construções medidas" % formas.size())
	var parte := OS.get_environment("PARTE")
	if parte == "" or "dia" in parte:
		await _um_dia()
	if parte == "" or "invasao" in parte:
		await _invasao()
	if parte == "" or "fogo" in parte:
		await _fogo()
	if parte == "" or "chuva" in parte:
		await _chuva()
	if parte == "" or "portao" in parte:
		await _portao()
	print("MULTIDAO OK" if falhas == 0 else "MULTIDAO FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _medir_formas() -> void:
	for cs in main.find_children("*", "CollisionShape3D", true, false):
		var c := cs as CollisionShape3D
		var co := c.get_parent() as CollisionObject3D
		var p := c.global_position
		if co == null or not co is StaticBody3D or c.disabled or co.collision_layer == 0 or p.y < -3.0 or Vector2(p.x, p.z).length() > 27.5:
			continue
		# gente (camada 16) não é construção; o quadro e as trancas dos portões são
		if co.is_in_group("npcs") and String(co.get("kind")) != "quadro":
			continue
		var s := c.shape
		var nome := String(co.get("kind")) if co.get("kind") != null else String(co.name)
		if s is BoxShape3D:
			formas.append([Vector2(p.x, p.z), Vector2(s.size.x, s.size.z) * 0.5, c.global_rotation.y, false, nome, c])
		elif s is CylinderShape3D or s is CapsuleShape3D:
			formas.append([Vector2(p.x, p.z), Vector2(s.radius, 0), 0.0, true, nome, c])
	# o que se vê e não tem colisão: o curtume da Nena, a banca da Fia e o banco do Tito
	for par in [[main.nena, "vil_curtume", Vector2(1.3, 1.1)], [main.resgates.nos.get("fia"), "vil_banca", Vector2(1.0, 0.8)]]:
		if par[0] == null:
			continue
		for f in par[0].visual.get_children():
			if f is Node3D and String(f.name).begins_with(par[1]):
				formas.append([Vector2(f.global_position.x, f.global_position.z), par[2], f.global_rotation.y, false, par[1], null])
	# na base do sino dá para subir (rampa); o que ninguém atravessa é o próprio sino
	formas.append([Vector2.ZERO, Vector2(1.7, 0), 0.0, true, "sino", null])


## Distância (m) de um ponto até a construção; negativa = dentro.
func _dist(f: Array, p: Vector2) -> float:
	var q: Vector2 = p - f[0]
	if f[3]:
		return q.length() - float(f[1].x)
	q = q.rotated(float(f[2]))
	var d := q.abs() - (f[1] as Vector2)
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length() + minf(maxf(d.x, d.y), 0.0)


## Quem está na rua agora (quem está em casa ou passando pela porta não conta).
func _pessoas() -> Array:
	var l: Array = []
	for g in main.moradores.gente:
		if g["no"].visible and not main.abrigo.dentro(g["no"]):
			l.append([String(g["nome"]), g["no"]])
	for n in main.defesa.lutadores() + [main.ilda, main.pipa]:
		if n.visible and not main.abrigo.dentro(n):
			l.append([String(n.kind), n])
	for v in get_tree().get_nodes_in_group("vigias"):
		l.append([v.nome, v])
	return l


## Andando de costas: o corpo virado mais de 110 graus para longe de onde vai, por mais de 0,4 s (menos que isso é a
## meia-volta de quem estava olhando para outro lado).
func _de_costas(conta: Dictionary, quem: Array, anda: Vector2) -> void:
	var no: Node3D = quem[1]
	var giro: float = no.visual.rotation.y if no.is_in_group("vigias") else no.rotation.y
	var frente := Vector2(-sin(giro), -cos(giro))
	var dt := get_process_delta_time()
	if anda.length() / maxf(dt, 0.001) < 0.8 or frente.dot(anda.normalized()) > -0.34:
		conta["virado"][quem[0]] = 0.0
		return
	conta["virado"][quem[0]] = float(conta["virado"].get(quem[0], 0.0)) + dt
	if conta["virado"][quem[0]] > 0.4:
		conta["costas"][quem[0]] = int(conta["costas"].get(quem[0], 0)) + 1


## Um quadro: soma quem está dentro de quem e de quê. Devolve quantas pessoas apareceram.
func _olhar(conta: Dictionary) -> int:
	var l := _pessoas()
	var ps: PackedVector2Array = []
	for q in l:
		ps.append(Vector2(q[1].global_position.x, q[1].global_position.z))
	for i in l.size():
		for j in range(i + 1, l.size()):
			var d := ps[i].distance_to(ps[j])
			if d < DENTRO_DE_OUTRO:
				var k := "%s + %s" % [l[i][0], l[j][0]]
				conta["gente"][k] = int(conta["gente"].get(k, 0)) + 1
				conta["perto"] = minf(conta["perto"], d)
		if conta.has("antes") and conta["antes"].has(l[i][0]):
			conta["salto"] = maxf(conta["salto"], ps[i].distance_to(conta["antes"][l[i][0]]))
		if conta["onde"].has(l[i][0]) and ps[i].distance_to(conta["onde"][l[i][0]]) < 1.0:
			_de_costas(conta, l[i], ps[i] - conta["onde"][l[i][0]])
		conta["onde"][l[i][0]] = ps[i]
		var piso := 0.95 * clampf((4.5 - ps[i].length()) / 1.5, 0.0, 1.0)
		if (l[i][1] as Node3D).global_position.y < piso - 0.3:
			var k := "%s enterrado na base do sino" % l[i][0]
			conta["casa"][k] = int(conta["casa"].get(k, 0)) + 1
		for f in formas:
			if is_instance_valid(f[5]) and f[5].disabled:
				continue  # o portão se abriu ou desabou: já não está ali
			var df := _dist(f, ps[i])
			if df < -ENTROU:
				var k := "%s em %s" % [l[i][0], f[4]]
				conta["casa"][k] = int(conta["casa"].get(k, 0)) + 1
				conta["fundo"] = minf(conta["fundo"], df)
				if OS.get_environment("DETALHE") != "":
					print("    %.3f %s %s em %s" % [main.moradores.hora(), k, ps[i], f[0]])
	conta["quadros"] += 1
	return l.size()


## Manhã sem ninguém atacando e com os portões de pé. O fim do dia já solta a primeira leva da noite: sem isto ela
## derrubava os portões e prendia os vigias na luta durante a parte seguinte.
func _em_paz(hora: float) -> void:
	main.is_night = false
	main.levas.clear()
	main.spawn_queue = 0
	for e in main.atacantes():
		e._remove()
	for p in get_tree().get_nodes_in_group("portoes"):
		p.reerguer()
	main.phase_left = main.duracao_dia() * (1.0 - hora)


func _nova() -> Dictionary:
	return {"gente": {}, "casa": {}, "perto": INF, "fundo": 0.0, "quadros": 0, "salto": 0.0, "onde": {}, "virado": {}, "costas": {}}


func _soma(d: Dictionary) -> int:
	var s := 0
	for k in d:
		s += int(d[k])
	return s


func _relata(titulo: String, c: Dictionary) -> void:
	print("%s: %d quadros; dentro de outra pessoa %d vezes (mais perto %.2f m), dentro de construção %d vezes (até %.2f m)" % [
		titulo, c["quadros"], _soma(c["gente"]), c["perto"], _soma(c["casa"]), -c["fundo"]])
	check(_soma(c["costas"]) == 0, "ninguém anda de costas: %s (%s)" % [titulo, c["costas"]])
	for grupo in ["gente", "casa"]:
		var ks: Array = c[grupo].keys()
		ks.sort_custom(func(a, b): return c[grupo][a] > c[grupo][b])
		for k in ks.slice(0, 12):
			print("     %5d  %s" % [c[grupo][k], k])


func _um_dia() -> void:
	main.day = 2
	main.is_night = false
	main.phase_left = main.duracao_dia() - 0.1
	var c := _nova()
	Engine.time_scale = 2.0
	while not main.is_night and c["quadros"] < 5000:
		await get_tree().process_frame
		if main.moradores.hora() < 0.0:
			break
		_olhar(c)
	Engine.time_scale = 1.0
	_relata("Um dia de rotina", c)
	check(_soma(c["gente"]) == 0, "ninguém passa por dentro de ninguém na rotina")
	check(_soma(c["casa"]) == 0, "ninguém atravessa construção na rotina")


func _invasao() -> void:
	_em_paz(0.45)
	await quadros(20)
	var c := _nova()
	# monstros nos quatro lados, do lado de dentro: os vendedores cruzam a vila atrás deles
	for volta in 3:
		for k in 5:
			var a := TAU * (k + 0.37 * volta) / 5.0
			var e = main._make_enemy("enfumado", Vector3(cos(a), 0, sin(a)) * (9.0 + 4.5 * (k % 3)) + Vector3(0, 0.4, 0))
			e.is_guard = false
			e.max_health = 400.0
			e.health = 400.0
		for i in 420:
			await get_tree().process_frame
			if i % 2 == 0:
				_olhar(c)
		for e in get_tree().get_nodes_in_group("enemies"):
			if Vector2(e.global_position.x, e.global_position.z).length() < 27.0 and not e.is_guard:
				e._remove()
		for i in 300:
			await get_tree().process_frame
			if i % 2 == 0:
				_olhar(c)
	_relata("Invasão", c)
	check(_soma(c["gente"]) == 0, "ninguém passa por dentro de ninguém na invasão")
	check(_soma(c["casa"]) == 0, "ninguém atravessa construção na invasão")


# ---------------------------------------------------------------- queimada

## Uma casa pega fogo: os moradores correm ao poço, enchem o balde, jogam a água e voltam.
func _fogo() -> void:
	_em_paz(0.3)
	await quadros(20)
	var c := _nova()
	main.tempo.definir("chuva_cinzas")
	main.clima.pular()
	var baldes: int = main.brigada.jogados
	await _ate(func(): return false, 40.0, c)
	check(main.brigada.jogados - baldes >= 5, "os moradores jogam baldes no fogo (%d)" % (main.brigada.jogados - baldes))
	main.tempo.definir("")
	main.clima.pular()
	await _ate(func(): return main.moradores.gente.all(func(g): return not g.has("brigada")), 20.0, c)
	_relata("Queimada", c)


# ---------------------------------------------------------------- chuva

## Roda até `pronto` valer (ou `limite` segundos), olhando os encontrões. Devolve quantos segundos levou.
func _ate(pronto: Callable, limite: float, c: Dictionary) -> float:
	var t := 0.0
	while t < limite and not pronto.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		_olhar(c)
	return t


func _todos_em_casa() -> bool:
	return main.moradores.gente.all(func(g): return main.abrigo.dentro(g["no"]) and not g["no"].visible) \
		and (main.defesa.lutadores() + [main.ilda, main.pipa]).all(func(n): return main.abrigo.dentro(n) and not n.visual.get_child(0).visible)


func _chuva() -> void:
	main.day = 3
	_em_paz(0.3)
	Game.add("madeira", 400)
	Game.add("pedra", 400)
	Game.add("brasa", 100)
	var base: Node3D = get_tree().get_nodes_in_group("bases_torre")[0]
	main._build_on_base(main.player, base)
	var vendedores: Array = main.defesa.lutadores() + [main.ilda, main.pipa]
	var bancas: Array = vendedores.map(func(n): return n.global_position)
	var vigias := get_tree().get_nodes_in_group("vigias")
	await quadros(60)
	var torre = get_tree().get_first_node_in_group("structures")
	var chamas: Array = main.fogos.chamas
	print("%d chamas na vila, %d no alto" % [chamas.size(), chamas.filter(func(x): return x.alta).size()])
	check(chamas.size() >= 20 and chamas.all(func(x): return x.acesa), "antes da chuva todas as chamas estão acesas")
	check(chamas.any(func(x): return x.torre == torre), "a torre construída entra na conta")
	var c := _nova()
	main.tempo.definir("chuva")
	var t: float = await _ate(func(): return chamas.all(func(x): return x.forca <= 0.0), 40.0, c)
	check(chamas.all(func(x): return not x.acesa and x.malhas.all(func(m): return not m[0].visible)), "a chuva apagou todas (%.0f s)" % t)
	check(torre.brasa_fria, "torre sem fogo")
	t += await _ate(_todos_em_casa, 60.0, c)
	check(_todos_em_casa(), "moradores e vendedores dentro de casa (%.0f s)" % t)
	await _ate(func(): return false, 4.0, c)
	check(main.vila_viva.casas.all(func(x): return x["luz"].visible and x["luz"].light_energy > 0.9), "luzes acesas em todas as casas")
	check(vigias.all(func(v): return v.ensopado()), "os vigias estão molhados")
	# monstros dentro da vila: só os vigias lutam, e mais devagar
	var v = vigias[0]
	var e = main._make_enemy("enfumado", v.post + (Vector3.ZERO - v.post).normalized() * 2.0 + Vector3(0, 0.4, 0))
	e.max_health = 9000.0
	e.health = 9000.0
	var antes: int = v.golpes
	await _ate(func(): return v.golpes > antes, 6.0, c)
	antes = v.golpes
	await _ate(func(): return false, 7.4, c)
	check(v.golpes - antes >= 4 and v.golpes - antes <= 5, "vigia molhado bate a cada 1,5 s (%d golpes em 7,4 s)" % (v.golpes - antes))
	check(not main.defesa.ativa and _todos_em_casa(), "ninguém mais sai para lutar na chuva")
	e._remove()
	_relata("Correndo da chuva", c)
	check(_soma(c["gente"]) == 0, "ninguém passa por dentro de ninguém correndo da chuva")
	check(_soma(c["casa"]) == 0, "ninguém atravessa construção correndo da chuva")
	# a chuva passa: os vigias reacendem o alto com flechas, os moradores o chão
	c = _nova()
	var flechas := {}
	var altas: int = chamas.filter(func(x): return x.alta).size()
	main.tempo.definir("")
	t = await _ate(func():
		for x in chamas:
			if x.na_mira:
				flechas[x.id] = true
		return chamas.all(func(x): return x.acesa), 130.0, c)
	check(chamas.all(func(x): return x.acesa), "todas acesas de novo (%.0f s depois da chuva)" % t)
	check(flechas.size() == altas, "todas as do alto com flecha (%d de %d)" % [flechas.size(), altas])
	check(not torre.brasa_fria, "a torre voltou a ter fogo")
	await _ate(func(): return vigias.all(func(x): return x.arco == null or x.arco.acao == "") and vendedores.all(func(n): return not main.abrigo.cuida(n)) and vigias.all(func(x): return not x.ensopado()), 40.0, c)
	check(vigias.all(func(x): return x.arco != null and x.arco.acao == "" and x.lanca.visible), "todos usaram o arco e pegaram a lança de volta")
	check(vigias.all(func(x): return not x.ensopado()), "os vigias secaram")
	var fora := 0.0
	for i in vendedores.size():
		fora = maxf(fora, vendedores[i].global_position.distance_to(bancas[i]))
	check(fora < 0.02, "cada vendedor voltou para o lugar (diferença de até %.2f m)" % fora)
	check(main.moradores.gente.all(func(g): return g["no"].visible), "moradores de volta à rua")
	_relata("Depois da chuva", c)
	check(_soma(c["gente"]) == 0, "ninguém passa por dentro de ninguém depois da chuva")
	check(_soma(c["casa"]) == 0, "ninguém atravessa construção depois da chuva")


# ---------------------------------------------------------------- portões

## Um monstro do lado de fora de cada portão aberto: os vigias saem, lutam e voltam pelo meio do vão.
func _portao() -> void:
	_em_paz(0.3)
	var lados: Array = []
	var fora: Array = []
	for p in get_tree().get_nodes_in_group("portoes"):
		p.definir_aberto(true)
		lados.append_array(formas.filter(func(f): return f[5] in p._lados))
		var e = main._make_enemy("enfumado", p.dir * (main.MURO_RAIO + 4.0) + p.dir.cross(Vector3.UP) * 3.0 + Vector3(0, 0.4, 0))
		e.max_health = 9000.0
		e.health = 9000.0
		e.set_physics_process(false)  # parado ali: solto, ele entraria e o vigia não precisaria sair
		fora.append(e)
	var vigias := get_tree().get_nodes_in_group("vigias")
	var saiu := {}
	var perto := [INF]
	var c := _nova()
	var olha := func() -> void:
		for v in vigias:
			var q := Vector2(v.global_position.x, v.global_position.z)
			if q.length() > main.MURO_RAIO + 1.0:
				saiu[v] = true
			for f in lados:
				perto[0] = minf(perto[0], _dist(f, q))
	await _ate(func():
		olha.call()
		return saiu.size() == vigias.size(), 20.0, c)
	for e in fora:
		if is_instance_valid(e):
			e._remove()
	await _ate(func():
		olha.call()
		return vigias.all(func(v): return Util.flat_dist(v.global_position, v.post) < 0.9), 20.0, c)
	check(saiu.size() == vigias.size() and vigias.all(func(v): return Util.flat_dist(v.global_position, v.post) < 0.9), "os vigias saem pelo portão aberto e voltam ao posto (%d de %d)" % [saiu.size(), vigias.size()])
	check(perto[0] > 0.7, "eles passam pelo meio do vão, sem raspar no batente (o centro do corpo a %.2f m dele)" % perto[0])
	check(_soma(c["gente"]) == 0 and _soma(c["casa"]) == 0, "ninguém atravessa ninguém nem construção nos portões")
