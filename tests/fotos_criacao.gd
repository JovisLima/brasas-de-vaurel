## Fotos da criação de personagem (primeira tela sem personagem), de várias escolhas, da tela principal (lobby)
## depois de criar e do personagem criado na partida.
## godot --path . --resolution 1600x900 res://tests/fotos_criacao.tscn -- <pasta>
extends "res://tests/fotos_terras.gd"


func _ready() -> void:
	seed(424242)
	Save.account.erase("personagem")
	super._ready()


## A silhueta raio-x (para quando algo tapa o jogador) cobre o corpo todo no lavapipe: tira para a foto.
func _sem_xray() -> void:
	await get_tree().process_frame
	for mi in main.player.modelo.find_children("*", "MeshInstance3D", true, false):
		var o = (mi as MeshInstance3D).material_overlay
		if o is StandardMaterial3D:
			(mi as MeshInstance3D).material_overlay = o.next_pass


func foto(nome: String) -> void:
	await _sem_xray()
	await super.foto(nome)


func _run() -> void:
	var p = main.player
	var tp = main.tela_principal
	var cri = tp.criacao
	await espera(1.5)
	await foto("criacao_01_primeira_tela")
	cri.nome_edit.text = "Aurora"
	var poses := [
		["02_feminina_trancas", {"sexo": "f", "cabelo": "cabelo_11", "cor": "ruivo", "pele": "pele1"}, "batedor"],
		["03_feminina_coque", {"sexo": "f", "cabelo": "cabelo_09", "cor": "loiro", "pele": "pele5"}, "fundidor"],
		["04_masculino_cacheado", {"sexo": "m", "cabelo": "cabelo_04", "cor": "preto", "pele": "pele4"}, "fundidor"],
		["05_masculino_arrepiado", {"sexo": "m", "cabelo": "cabelo_02", "cor": "nevoa", "pele": "pele1"}, "batedor"],
		["06_feminina_longo", {"sexo": "f", "cabelo": "cabelo_07", "cor": "brasa", "pele": "pele3"}, "fundidor"],
	]
	for po in poses:
		cri.escolha = po[1].duplicate()
		if Save.is_unlocked(po[2]):
			cri.oficio = po[2]
		cri._aplicar()
		await espera(0.8)
		await foto("criacao_" + po[0])
	cri._girar_boneco(1.0)
	cri._girar_boneco(1.0)
	await espera(0.6)
	await foto("criacao_07_de_lado")
	cri._confirmar()
	await espera(2.0)
	await foto("criacao_08_tela_principal_depois_de_criar")
	tp.abrir_criacao()
	await espera(1.0)
	await foto("criacao_09_editar_personagem")
	cri._voltar()
	await espera(0.5)
	main.begin_season()
	main.menu.close()
	await espera(6.0)
	main.hud.show_message("", 0.01)
	main.teste_dev.imortal = true
	main.is_night = false
	main.phase_left = main.duracao_dia() * 0.3
	await espera(1.0)
	await foto("criacao_10_na_partida")
	main.camera_foto = true
	main.camera_cena = true
	var pp: Vector3 = p.global_position
	var f: Vector3 = p.visual.global_transform.basis.z
	f.y = 0
	f = f.normalized()
	cam(pp + f * 3.2 + Vector3(0, 1.6, 0), pp + Vector3(0, 1.0, 0), 45.0)
	await espera(0.6)
	await foto("criacao_11_na_partida_de_perto")
	get_tree().quit()
