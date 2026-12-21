## Assa os cabelos e as barbas na pele dos corpos do personagem criado (ver visual_jogador._na_pele): uma malha
## por corpo e peça em assets/modelos/tripo/pele/. Rodar de novo quando mudar um corpo, um cabelo, uma barba ou
## o encaixe deles. PECAS=cabelo_03,barba_01 assa só essas.
## godot --headless --path . res://tests/assar_cabelos.tscn
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ArmaduraPele.PASTA))
	var so := OS.get_environment("PECAS").split(",", false)
	var pecas := []
	for id in VJ.CABELOS.keys() + VJ.BARBAS.keys():
		if String(id) != "" and (so.is_empty() or id in so):
			pecas.append(String(id))
	for sexo in VJ.SEXOS:
		var corpo := String(VJ.SEXOS[sexo]["arquivo"])
		for id in pecas:
			var arq: String = ArmaduraPele.PASTA + "%s__%s.res" % [corpo, id]
			if FileAccess.file_exists(arq):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
			ArmaduraPele._pecas.erase(corpo + "|" + id)
			var p := Node3D.new()
			add_child(p)
			var barba: bool = id.begins_with("barba")
			var t := Time.get_ticks_msec()
			VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": "" if barba else id, "barba": id if barba else ""}), 1.85)
			var malha: ArrayMesh = ArmaduraPele._pecas.get(corpo + "|" + id, null)
			if malha != null:
				ResourceSaver.save(malha, arq, ResourceSaver.FLAG_COMPRESS)
				print("assada ", arq, " ", malha.get_surface_count(), " superfícies, ", Time.get_ticks_msec() - t, " ms")
			else:
				print("FALHOU ", corpo, " ", id)
			p.queue_free()
	get_tree().quit()
