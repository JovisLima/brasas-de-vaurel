## Coleta no cenário: toda árvore dá madeira, toda pedra dá pedra e todo sal-cristal dá sal, também os
## que são só enfeite do mapa (desenhados aos milhares num MultiMesh, sem nó próprio).
## Cada enfeite colhível fica registrado aqui com a posição e as cópias dele nos MultiMesh. O golpe do
## jogador (player._attack, no anfitrião) pergunta se acertou algum; ao esgotar, a cópia some e a colisão
## sai, e depois de um tempo ele volta. Os paredões e agulhas gigantes (fixo) dão pedra mas não somem:
## só param de dar até descansar.
## Coop: o anfitrião manda na foto lenta a lista dos que estão esgotados; o convidado esconde e mostra.
extends Node

const Util = preload("res://scripts/util.gd")

const CELULA := 10.0
const GOLPES := {"madeira": 4, "pedra": 5, "sal": 4}
const VOLTA := 90.0
const POR_GOLPE := 2

var main
## [{"pos", "tipo", "raio", "fixo", "golpes", "volta", "refs": [[MultiMesh, i, Transform3D]], "col": CollisionShape3D}]
var itens: Array = []
var _grade := {}
## ids esgotados, esperando a hora de voltar
var _esgotados := {}


## Tipo de recurso de um modelo de enfeite ("" quando não é colhível).
static func tipo_do_modelo(modelo: String) -> String:
	if modelo.contains("rec_sal") or modelo.contains("rec_enxofre"):
		return "sal"
	for k in ["arvore", "pinheiro", "nat_toco", "tree", "carvalho", "macieira", "zimbro", "acacia", "salgueiro", "mangue"]:
		if modelo.contains(k):
			return "madeira"
	for k in ["rocha", "pedra_neve", "pedra_lava", "nat_kr_lava", "nat_kr_neve", "nat_kr_areia", "nat_coluna", "veio_ferro", "obsidiana", "bloco_gelo", "cristal_eco"]:
		if modelo.contains(k):
			return "pedra"
	if modelo.begins_with("tripo/pai_"):
		return "pedra"
	return ""


## Registra um enfeite. Devolve o id (ou -1 quando o modelo não dá nada).
func registrar(modelo: String, pos: Vector3, raio: float) -> int:
	var tipo := tipo_do_modelo(modelo)
	if tipo == "":
		return -1
	var id := itens.size()
	itens.append({"pos": Vector3(pos.x, 0.0, pos.z), "tipo": tipo, "raio": clampf(raio, 0.4, 3.5), "fixo": modelo.begins_with("tripo/pai_"),
		"golpes": GOLPES[tipo], "volta": 0.0, "refs": [], "col": null})
	var c := _celula(pos)
	if not _grade.has(c):
		_grade[c] = []
	_grade[c].append(id)
	return id


func ligar_colisao(id: int, col: CollisionShape3D) -> void:
	if id >= 0:
		itens[id]["col"] = col


## Depois do Modelos.multi: as cópias de cada enfeite (refs alinhado com os transforms enviados).
func ligar_copias(ids: Array, refs: Array) -> void:
	for k in mini(ids.size(), refs.size()):
		var id := int(ids[k])
		if id >= 0:
			itens[id]["refs"].append_array(refs[k])


func _celula(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELULA), floori(p.z / CELULA))


## O enfeite colhível mais perto dentro do alcance e na frente do golpe (-1 se nenhum).
func alvo(de: Vector3, frente: Vector3, alcance: float, forte: bool) -> int:
	var c := _celula(de)
	var melhor := -1
	var melhor_d := INF
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for id in _grade.get(c + Vector2i(dx, dz), []):
				var it: Dictionary = itens[id]
				if int(it["golpes"]) <= 0:
					continue
				var to: Vector3 = it["pos"] - Vector3(de.x, 0.0, de.z)
				var d := to.length() - float(it["raio"])
				if d > alcance:
					continue
				if to.length() > 0.3 and frente.dot(to.normalized()) < (-0.3 if forte else 0.2):
					continue
				if d < melhor_d:
					melhor_d = d
					melhor = id
	return melhor


## Golpe de um jogador (só no anfitrião). Devolve true se colheu algo.
func golpe(quem: Node3D, alcance: float, forte: bool) -> bool:
	if quem.global_position.y < -100.0:
		return false  # Fenda e Arenas: as árvores do mapa ficam 150 m acima
	var id := alvo(quem.global_position, quem.facing, alcance, forte)
	if id < 0:
		return false
	var it: Dictionary = itens[id]
	var tipo: String = it["tipo"]
	var qtd := POR_GOLPE
	# mãos nuas: GOLPES_MAOS socos para soltar 1 material (o sal-cristal não quebra na mão)
	if String(quem.get("weapon_id")) == "maos":
		if tipo == "sal":
			if quem == main.player:
				main.hud.toast("O sal-cristal só quebra com ferramenta de pedra ou melhor.")
			return true
		it["socos"] = int(it.get("socos", 0)) + (2 if forte else 1)
		if int(it["socos"]) < Game.GOLPES_MAOS:
			_soco(it, tipo, int(it["socos"]))
			return true
		it["socos"] = 0
		qtd = 1
	elif "gather" in quem:
		qtd = int(quem.gather)
		if qtd < int(Game.MIN_GATHER[tipo]):
			if quem == main.player:
				main.hud.toast("O sal-cristal só quebra com ferramenta de pedra ou melhor.")
			return true
	if qtd > 1 or String(quem.get("weapon_id")) != "maos":
		if main.evento == "colheita":
			qtd *= 2
		if main.tem_bencao("coleta_rapida"):
			qtd += 1
		if main.desafio.tem("colheita_magra"):
			qtd = maxi(1, qtd / 2)
		if tipo == "pedra":
			qtd += main.tempo.pedra_extra()
	it["golpes"] = int(it["golpes"]) - 1
	var pos: Vector3 = it["pos"]
	pos.y = main.altura(pos)
	var lasca := Color(0.55, 0.38, 0.2) if tipo == "madeira" else (Color(0.95, 0.82, 0.9) if tipo == "sal" else Color(0.5, 0.5, 0.53))
	Fx.play(tipo)
	Fx.burst(pos + Vector3(0, 1.0, 0), lasca, 8, 4.0, 0.12, 0.6)
	Fx.float_text(pos, "+%d %s" % [qtd, tipo], Color(0.9, 0.95, 0.8))
	Game.coletar(quem, tipo, qtd)
	_material_do_bioma(pos, tipo, quem)
	if main.diario != null:
		main.diario.anotar(quem, "coleta", qtd)
	_tremer(it)
	if int(it["golpes"]) <= 0:
		it["volta"] = VOLTA
		_esgotados[id] = true
		if not bool(it["fixo"]):
			_mostrar(it, false)
	return true


func _material_do_bioma(pos: Vector3, tipo: String, quem = null) -> void:
	var pl = main.plateau_at(pos)
	if pl == null:
		return
	var mat := Game.material_do_bioma(String(pl["bioma"]), tipo)
	if mat == "" or randf() > Game.CHANCE_MATERIAL:
		return
	Game.coletar(quem, mat, 1)
	Fx.float_text(pos + Vector3(0, 0.6, 0), "+1 %s" % Game.NOMES_ESTOQUE[mat], Color(1.0, 0.85, 0.5))


## Soco que ainda não soltou material: lasquinha, som baixo e a contagem (1/3, 2/3).
func _soco(it: Dictionary, tipo: String, n: int) -> void:
	var pos: Vector3 = it["pos"]
	pos.y = main.altura(pos)
	var lasca := Color(0.55, 0.38, 0.2) if tipo == "madeira" else Color(0.5, 0.5, 0.53)
	Fx.play(tipo, -8.0)
	Fx.burst(pos + Vector3(0, 1.0, 0), lasca, 3, 2.5, 0.08, 0.4)
	Fx.float_text(pos, "%d/%d" % [n, Game.GOLPES_MAOS], Color(0.85, 0.85, 0.8))
	_tremer(it)


## Balancinho da cópia no golpe (achata e volta).
func _tremer(it: Dictionary) -> void:
	for r in it["refs"]:
		var mm: MultiMesh = r[0]
		var i: int = r[1]
		var t: Transform3D = r[2]
		var achatado := Transform3D(t.basis.scaled(Vector3(1.06, 0.93, 1.06)), t.origin)
		mm.set_instance_transform(i, achatado)
	get_tree().create_timer(0.1).timeout.connect(func():
		if int(it["golpes"]) > 0 or bool(it["fixo"]):
			for r in it["refs"]:
				(r[0] as MultiMesh).set_instance_transform(int(r[1]), r[2]))


func _mostrar(it: Dictionary, de_pe: bool) -> void:
	for r in it["refs"]:
		var t: Transform3D = r[2]
		(r[0] as MultiMesh).set_instance_transform(int(r[1]), t if de_pe else Transform3D(Basis().scaled(Vector3.ONE * 0.0001), t.origin))
	var col: CollisionShape3D = it["col"]
	if col != null and is_instance_valid(col):
		col.set_deferred("disabled", not de_pe)


## Tira um enfeite do mapa de vez: some, não dá recurso nem volta (o id dele continua valendo).
func tirar(it: Dictionary) -> void:
	_mostrar(it, false)
	it["golpes"] = 0
	it["refs"] = []
	if it["col"] != null and is_instance_valid(it["col"]):
		it["col"].queue_free()
	it["col"] = null


## Guarda o transform já assentado no relevo de cada cópia (chamado depois do _assentar).
func fixar_transforms() -> void:
	for it in itens:
		for r in it["refs"]:
			r[2] = (r[0] as MultiMesh).get_instance_transform(int(r[1]))


func _process(delta: float) -> void:
	if Rede.modo == "cliente":
		return
	for id in _esgotados.keys():
		var it: Dictionary = itens[id]
		it["volta"] = float(it["volta"]) - delta
		if float(it["volta"]) <= 0.0:
			it["golpes"] = GOLPES[it["tipo"]]
			_esgotados.erase(id)
			if not bool(it["fixo"]):
				_mostrar(it, true)


## Coop: ids dos enfeites esgotados (os que sumiram).
func foto() -> Array:
	var l: Array = []
	for id in _esgotados:
		if not bool(itens[id]["fixo"]):
			l.append(id)
	return l


func aplicar_rede(esgotados: Array) -> void:
	var fora := {}
	for id in esgotados:
		if int(id) >= 0 and int(id) < itens.size():
			fora[int(id)] = true
	# voltaram
	for id in _esgotados.keys():
		if not fora.has(id):
			_esgotados.erase(id)
			itens[id]["golpes"] = GOLPES[itens[id]["tipo"]]
			_mostrar(itens[id], true)
	# sumiram
	for id in fora:
		if not _esgotados.has(id):
			_esgotados[id] = true
			itens[id]["golpes"] = 0
			_mostrar(itens[id], false)
