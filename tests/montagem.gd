## Mede a montagem do mapa e tira a impressão digital dele, para saber se uma mudança de desempenho mexeu no mapa.
##   godot --headless --path . res://tests/montagem.tscn -- semente=4242 saida=/tmp/a.txt
## - `saida=`: uma linha por parte do mapa; comparar o arquivo de antes e o de depois com diff.
## - `preparado=1`: adianta antes o que o lobby adianta (preparo_mapa.gd); `jogar_em=3000` aperta JOGAR no meio disso.
## - `vezes=2`: monta de novo, já com os modelos na memória. `lista=1`: refaz scripts/preparo_lista.gd.
extends Node

const MainScript = preload("res://scripts/main.gd")
const PreparoMapa = preload("res://scripts/preparo_mapa.gd")
const LISTA := "res://scripts/preparo_lista.gd"

var linhas: PackedStringArray = []
var _malhas := {}


func _arg(nome: String, padrao: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(nome + "="):
			return a.trim_prefix(nome + "=")
	return padrao


## Na frente dos carregadores da Godot só para anotar o que a montagem pede do disco, na ordem. Nunca carrega nada.
class Escuta extends ResourceFormatLoader:
	var vistos := {}
	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray(["glb", "fbx", "png", "jpg", "jpeg", "webp", "res", "tres"])
	func _recognize_path(caminho: String, _tipo: StringName) -> bool:
		if caminho.begins_with("res://assets/"):
			vistos[caminho] = true
		return false


func _ready() -> void:
	var semente := int(_arg("semente", "4242"))
	var escuta := Escuta.new()
	if _arg("lista", "") != "":
		ResourceLoader.add_resource_format_loader(escuta, true)
	await get_tree().process_frame
	if _arg("preparado", "") != "":
		var t0 := Time.get_ticks_msec()
		PreparoMapa.pedir(semente)
		var p := PreparoMapa.atual()
		var falta := int(_arg("jogar_em", "600000"))  # aperta JOGAR no meio do preparo, depois de tantos ms
		while not p.acabou() and Time.get_ticks_msec() - t0 < falta:
			await get_tree().process_frame
		print("PREPARO: %d ms, conta %.2f, leitura %.2f" % [Time.get_ticks_msec() - t0, p._ensaio.andamento, p.lido()])
	for v in int(_arg("vezes", "1")):
		seed(1)
		Game.partida = {"tipo": "nova", "semente": semente, "id": "teste", "dificuldade": Game.DIFICULDADE_PADRAO, "itens": []}
		MainScript.medidas = []
		var t := Time.get_ticks_msec()
		var main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		var total := Time.get_ticks_msec() - t
		var antes := t
		for m in MainScript.medidas:
			print("  %.3f  %6d ms  até %s" % [m[0], m[1] - antes, m[2]])
			antes = m[1]
		print("MONTAGEM %d: %d ms" % [v + 1, total])
		if v == 0 and _arg("saida", "") != "":
			_digital(main)
			var f := FileAccess.open(_arg("saida", ""), FileAccess.WRITE)
			f.store_string("\n".join(linhas) + "\n")
			f.close()
		if v == 0 and _arg("lista", "") != "":
			_gravar_lista(escuta.vistos.keys())
		main.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().quit()


## Só os arquivos pedidos direto: as pinturas de dentro de um .glb vêm com ele.
func _gravar_lista(vistos: Array) -> void:
	var de_dentro := {}
	for c in vistos:
		for d in ResourceLoader.get_dependencies(c):
			de_dentro[String(d).get_slice("::", String(d).get_slice_count("::") - 1)] = true
	var texto := FileAccess.get_file_as_string(LISTA)
	texto = texto.left(texto.find("= [") + 3) + "\n"
	var n := 0
	for c in vistos:
		if not de_dentro.has(c):
			texto += "\t\"%s\",\n" % c
			n += 1
	var f := FileAccess.open(LISTA, FileAccess.WRITE)
	f.store_string(texto + "]\n")
	f.close()
	print("LISTA: %d arquivos" % n)


func _digital(main) -> void:
	var rv = main.relevo
	linhas.append("rng %d" % main.rng.state)
	for nome in ["alturas", "cache_dists", "cache_mar", "cache_praia", "cache_costa"]:
		linhas.append("relevo.%s %d" % [nome, hash(rv.get(nome))])
	for nome in ["_trilhas", "ramais_fins", "rampas", "terras", "ilhas", "ilhotas", "_lagos"]:
		linhas.append("relevo.%s %d" % [nome, hash(var_to_str(rv.get(nome)))])
	for nome in ["pontas", "pontes", "lagos", "plateaus", "regioes", "flores"]:
		linhas.append("main.%s %d" % [nome, hash(var_to_str(main.get(nome)))])
	linhas.append("coleta %d" % main.coleta.itens.size())
	for i in main.get_child_count():
		var c: Node = main.get_child(i)
		if c is CanvasLayer:
			continue
		var partes: PackedStringArray = []
		_no(c, partes)
		linhas.append("%d %s %s n=%d %d" % [i, c.get_class(), "" if String(c.name).begins_with("@") else String(c.name), partes.size(), hash("\n".join(partes))])


func _no(n: Node, partes: PackedStringArray) -> void:
	var s := n.get_class()
	if n is Node3D:
		s += str((n as Node3D).transform)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		s += _malha((n as MeshInstance3D).mesh)
	if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
		var mm := (n as MultiMeshInstance3D).multimesh
		s += "%d %s" % [mm.instance_count, _malha(mm.mesh)]
	if n.has_meta("copias"):
		s += str(hash(var_to_bytes(n.get_meta("copias"))))
	if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
		var f := (n as CollisionShape3D).shape
		for p in f.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and not String(p["name"]).begins_with("resource") and p["name"] != "script":
				s += str(hash(f.get(p["name"])))
	partes.append(s)
	for c in n.get_children():
		_no(c, partes)


func _malha(m: Mesh) -> String:
	if m == null:
		return "-"
	if not _malhas.has(m):
		var h := str(m.get_aabb())
		for s in m.get_surface_count():
			for a in m.surface_get_arrays(s):
				h += str(hash(a))
		_malhas[m] = str(hash(h))
	return _malhas[m]
