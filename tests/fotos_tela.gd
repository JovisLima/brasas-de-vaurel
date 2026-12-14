## Fotos da tela principal: solo e com a sala do coop aberta. Precisa de tela ou xvfb:
## godot --path . --rendering-driver opengl3 res://tests/fotos_tela.tscn -- <pasta de saída>
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var pasta := "user://"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://fotos_temporada.json"
	Save.account_path = "user://fotos_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		pasta = args[0]
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join(nome + ".png"))
	print("foto: ", nome)


func ir(pos: Vector3, s: float = 1.2) -> void:
	main.player.global_position = pos + Vector3(0, 1, 0)
	main.player.velocity = Vector3.ZERO
	await espera(s)


func _run() -> void:
	await espera(2.5)
	await foto("tela_01_principal")
	# sala aberta, com dois convidados (de mentira, só para a foto)
	Rede.hospedar(24699)
	for id in [5, 6]:
		main.criar_remoto(id)
	await espera(0.2)
	main.menu.close()
	var nomes := ["Bia do Charco", "Tavo"]
	var peles := ["skater-feminine", "criminal-masculine"]
	var i := 0
	for r in main.remotos.values():
		r.nome_lobby = nomes[i]
		r.vestir(peles[i], "")
		r.mostrar_nome(nomes[i])
		i += 1
	main.tela_principal.mostrar()
	await espera(2.5)
	await foto("tela_02_sala_coop")
	get_tree().quit(0)
