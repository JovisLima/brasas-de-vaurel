## Assa a barra da túnica de cada corpo do personagem criado (ver scripts/roupas.gd).
## Rodar de novo quando mudar um corpo ou as medidas SAIA_*.
## godot --headless --path . res://tests/assar_roupas.tscn
extends Node

const VJ = preload("res://scripts/visual_jogador.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const Roupas = preload("res://scripts/roupas.gd")


func _ready() -> void:
	for sexo in VJ.SEXOS:
		var corpo := String(VJ.SEXOS[sexo]["arquivo"])
		var p := Node3D.new()
		add_child(p)
		var m := VJ.montar(p, VJ.normalizar({"sexo": sexo, "cabelo": ""}), 1.85)
		var mi := Roupas.malha_do_corpo(m)
		var sk := mi.get_parent() as Skeleton3D
		var giro := Equipamento._giro_esqueleto(m, sk)
		var pre := Equipamento._prefixo_tripo(sk)
		var osso := func(nome: String) -> Vector3:
			return giro * sk.get_bone_global_rest(sk.find_bone(pre + nome)).origin
		for nome in ["saia", "saia_cinto"]:
			var malha := Roupas.fazer_saia(mi, Transform3D(giro, Vector3.ZERO) * mi.transform, osso, nome == "saia_cinto")
			var arq := Roupas.PASTA + "%s__%s.res" % [corpo, nome]
			print("assada ", arq, " erro=", ResourceSaver.save(malha, arq, ResourceSaver.FLAG_COMPRESS), " ", malha.get_aabb())
		p.queue_free()
	get_tree().quit()
