## Fotos das armas de mão: vitrine com todas lado a lado (fio virado para a esquerda da foto = -X do
## punho = frente do golpe), cada arma na mão do jogador e as lanças dos vigias. Semente fixa.
## godot --path . --rendering-driver opengl3 --resolution 1600x900 res://tests/fotos_armas_tripo.tscn -- <pasta> [vitrine] [so=<id>,<id>]
## so=: na mão, fotografa só essas armas (e pula os vigias).
extends "res://tests/fotos_terras.gd"

const Equipamento = preload("res://scripts/equipamento.gd")
const ARMAS := ["machado_madeira", "machado_pedra", "martelo_pedra", "lanca_sal", "racha_nevoa", "lanca_mare",
	"lamina_sino", "tenaz_carapacu", "malho_lodo", "fuso_cinza", "badalo_arauto", "maca_fonte", "cetro_brasa_negra", "lanca_vigia", "lanca_vigia_brasa",
	"montante_caldeira", "punhos_rocha", "foice_nevoa", "ancora_mare", "presas_eco", "arco_sentinela"]


func _ready() -> void:
	seed(424242)
	super._ready()


func _run() -> void:
	var p = main.player
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	await espera(1.0)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	main.camera_foto = true
	main.camera_cena = true
	main.hud.visible = false
	main.nevoa_parede.visible = false
	main.nevoa_tampa.visible = false
	# vitrine: todas de pé numa fileira, vistas de lado
	var base := Vector3(300, 0, 300)
	base.y = main.altura(base) + 40.0
	var meio := (ARMAS.size() - 1) * 0.5
	var chao := Util.mesh(main, Util.box(Vector3(ARMAS.size() + 3, 0.2, 4)), Color(0.35, 0.33, 0.32), base + Vector3(meio, -0.1, 0))
	var vitrine: Array = []
	for i in ARMAS.size():
		var n := Node3D.new()
		vitrine.append(n)
		main.add_child(n)
		n.global_position = base + Vector3(i * 1.0, 0.65, 0)
		Equipamento.arma(n, ARMAS[i])
	cam(base + Vector3(meio, 1.6, 9.6 * ARMAS.size() / 15.0), base + Vector3(meio, 1.0, 0), 50.0)
	await espera(1.5)
	await foto("armas_00_vitrine")
	chao.queue_free()
	for n in vitrine:
		n.queue_free()
	if OS.get_cmdline_user_args().has("vitrine"):
		get_tree().quit()
		return
	# na mão do jogador, parado no ar sobre a vitrine (longe de árvores), visto de frente e de lado
	p.set_physics_process(false)
	var so: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("so="):
			so = a.substr(3).split(",")
	for i in ARMAS.size():
		var id: String = ARMAS[i]
		if id.begins_with("lanca_vigia") or (not so.is_empty() and not so.has(id)):
			continue
		p.weapon_id = id
		p.apply_loadout()
		p.global_position = base + Vector3(6.5, 0.0, 0)
		p.velocity = Vector3.ZERO
		p.visual.rotation.y = 0.0
		await espera(0.6)
		_sem_xray(p)
		_de_frente(p.visual, p.global_position)
		await espera(0.15)
		await foto("armas_%02d_%s" % [i + 1, id])
	p.set_physics_process(true)
	# vigias: recruta e Guarda do Sino
	var vs := get_tree().get_nodes_in_group("vigias")
	if not vs.is_empty() and so.is_empty():
		var v = vs[0]
		for nivel in [1, 3]:
			main.set_vigias(nivel)
			await espera(0.6)
			_de_frente(v.visual, v.global_position)
			await espera(0.15)
			await foto("armas_%d_vigia_nivel_%d" % [14 if nivel == 1 else 15, nivel])
	get_tree().quit()


## Câmera na frente e um pouco ao lado de quem segura a arma (o visual olha para -Z).
func _de_frente(visual: Node3D, c: Vector3) -> void:
	var f := Vector3(0, 0, -1).rotated(Vector3.UP, visual.global_rotation.y)
	var l := Vector3(-f.z, 0, f.x)
	cam(c + f * 2.4 + l * 2.2 + Vector3(0, 2.8, 0), c + Vector3(0, 1.0, 0), 45.0)


## A silhueta que aparece através das paredes usa teste de profundidade invertido, que o renderizador de
## compatibilidade (o das fotos, sem placa de vídeo) não tem: ela cobriria o personagem todo. Fica só o contorno.
func _sem_xray(n: Node) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var o = (mi as MeshInstance3D).material_overlay
		if o is StandardMaterial3D:
			(mi as MeshInstance3D).material_overlay = o.next_pass
