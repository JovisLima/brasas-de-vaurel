## Mede cada clipe de golpe dos colossos no tamanho do jogo: onde ficam as mãos, os pés e a cabeça na hora da pancada (em
## metros, com o colosso olhando para -Z: x negativo = direita da tela dele, z negativo = à frente).
##   godot --headless --path . res://tests/medir_golpes.tscn -- <colosso> [clipe@quadro ...]
## Sem clipes, mede todos no quadro da pancada do kit (scripts/golpes_colossos.gd).
extends Node3D

const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Enemy = preload("res://scripts/enemy.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var kind: String = args[0] if not args.is_empty() else "eco"
	var m = InimigoTripo.criar(self, kind, float(Enemy.KINDS[kind]["escala"]), 0.7)
	await get_tree().process_frame
	var esq := m.malha.get_node(m.malha.skeleton) as Skeleton3D
	print("altura ", m.altura, "  metros por unidade ", m.altura / float(m._d["alt_arq"]))
	for pedido in args.slice(1):
		var p := String(pedido).split("@")
		if not m._ap.has_animation(p[0]):
			print(p[0], " não existe")
			continue
		for q in (p[1].split(",") if p.size() > 1 else PackedStringArray(["0"])):
			m._ap.play(p[0], 0.0)
			m._ap.seek(float(q) / 30.0, true)
			m._ap.pause()
			await get_tree().process_frame
			var linha := "%s@%s  " % [p[0], q]
			for osso in ["mao_d", "mao_e", "pe_d", "pe_e", "cabeca", "peito"]:
				var i := esq.find_bone(osso)
				if i >= 0:
					var o := (esq.global_transform * esq.get_bone_global_pose(i))
					linha += "%s (%.2f %.2f %.2f)  " % [osso, o.origin.x, o.origin.y, o.origin.z]
			print(linha)
	get_tree().quit()
