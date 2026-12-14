## Assa as armaduras em peças na pele dos corpos do personagem criado (ver armadura_pele.gd): uma malha por
## corpo e armadura em assets/modelos/tripo/pele/. Rodar de novo quando mudar um corpo, um kit ou o encaixe.
## godot --headless --path . res://tests/assar_armaduras.tscn
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const ArmaduraPele = preload("res://scripts/armadura_pele.gd")


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ArmaduraPele.PASTA))
	var kits := []
	for f in DirAccess.get_files_at("res://assets/modelos/tripo/"):
		if f.begins_with("kit_") and f.ends_with(".glb"):
			var id := f.trim_prefix("kit_").trim_suffix(".glb")
			# só as armaduras (há kits de objetos com o mesmo prefixo); KITS=a,b assa só essas
			var so := OS.get_environment("KITS").split(",", false)
			if (Game.ARMORS.has(id) or Game.TRAJES.has(id)) and (so.is_empty() or id in so):
				kits.append(id)
	for sexo in VJ.SEXOS:
		var corpo := String(VJ.SEXOS[sexo]["arquivo"])
		for id in kits:
			var arq: String = ArmaduraPele.PASTA + "%s__%s.res" % [corpo, id]
			if FileAccess.file_exists(arq):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(arq))
			ArmaduraPele._pecas.erase(corpo + "|" + id)
			var p := Node3D.new()
			add_child(p)
			var m := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": ""}), 1.85)
			var t := Time.get_ticks_msec()
			Equipamento.armadura(m, id)
			var malha: ArrayMesh = ArmaduraPele._pecas.get(corpo + "|" + id, null)
			if malha != null:
				ResourceSaver.save(malha, arq, ResourceSaver.FLAG_COMPRESS)
				print("assada ", arq, " ", malha.get_surface_count(), " superfícies, ", Time.get_ticks_msec() - t, " ms")
			p.queue_free()
	get_tree().quit()
