## A sala do lobby com dois jogos no mesmo computador, sem montar o mundo: achar o vizinho na rede de casa, convidar,
## aceitar, tirar da sala, voltar por um convite com um endereço que não responde e fechar a sala.
## Uso: godot --headless --path . res://tests/sala_teste.tscn   (abre o convidado sozinho; menos de 1 min)
extends "res://tests/lobby_teste.gd"

const PORTA := 24691
const LOG := "user://sala_convidada.log"

var cena
var tela
var _convidada := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_convidada = OS.get_cmdline_user_args().has("convidada")
	var quem := "Bia" if _convidada else "Ana"
	Save.account_path = "user://conta_teste_sala_%s.json" % quem
	Save.season_path = "user://temporada_teste_sala_%s.json" % quem
	Save.account.merge({"nome": quem, "oficio": "batedor" if _convidada else "baluarte", "usou_coop": false,
		"personagem": {"sexo": "f", "cabelo": "cabelo_08", "cor": "ruivo" if _convidada else "preto", "pele": "pele2"}}, true)
	get_tree().create_timer(150.0, true, false, true).timeout.connect(func():
		print("SALA FALHOU: tempo esgotado")
		get_tree().quit(2))
	cena = load("res://scenes/lobby.tscn").instantiate()
	add_child(cena)
	cena.porta = PORTA
	cena.vizinhos.destino = "127.0.0.1"
	tela = cena.tela
	if _convidada:
		await _bia()
	else:
		await _ana()
	Rede.sair()
	DirAccess.remove_absolute(Save.account_path)
	print("SALA OK" if falhas.is_empty() else "SALA FALHOU: %s" % ", ".join(falhas))
	get_tree().quit(0 if falhas.is_empty() else 1)


## Aperta um botão que está na tela pelo texto dele.
func apertar(onde: Node, texto: String) -> bool:
	for b in onde.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.disabled and String(b.get_meta("rotulo", b.text)).contains(texto):
			b.pressed.emit()
			return true
	print("  (não achei o botão \"", texto, "\")")
	return false


func gente() -> int:
	return cena.palco.bonecos.size()


func _ana() -> void:
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ProjectSettings.globalize_path(LOG), "res://tests/sala_teste.tscn", "--", "convidada"])
	var al = tela.paginas["lobby"]
	check(not cena.vizinhos.ligado(), "quem nunca jogou em grupo não abre porta nenhuma")
	check(apertar(al, "Convidar amigos") and Rede.host() and cena.vizinhos.ligado(), "Convidar amigos abre a sala e procura vizinhos")
	Rede.upnp_estado = "falhou"  # sem roteador aqui: segue como se a busca tivesse acabado
	tela.atualizar()
	check(await ate(func(): return cena.vizinhos.lista(false).size() == 1, 60.0) and cena.vizinhos.lista(false)[0][1]["nome"] == "Bia", "a vizinha aparece na lista")
	await espera(0.3)
	check(apertar(al, "Convidar"), "o painel oferece convidar a vizinha")
	check(await ate(func(): return Rede.sala.quantos() == 2, 30.0) and gente() == 2, "ela aceita e aparece no palco")
	var id := 0
	for i in Rede.sala.membros:
		if i != 1:
			id = i
	check(String(Rede.sala.nome(id)) == "Bia" and cena.palco.bonecos[id].oficio == "batedor", "com o nome e a classe dela")
	check(await ate(func(): return cena.vizinhos.lista(false).is_empty(), 10.0), "quem já está numa sala sai da lista de convite")
	await espera(0.5)
	tela._menu_de(id)
	check(apertar(cena.menu, "Tirar da sala"), "o anfitrião pode tirar alguém")
	check(await ate(func(): return Rede.sala.quantos() == 1 and gente() == 1, 10.0), "e o lugar dela fica vago")
	check(await ate(func(): return Rede.sala.quantos() == 2, 40.0), "ela volta por um convite copiado")
	await espera(1.0)
	cena.sair_da_sala()
	check(Rede.solo() and gente() == 1, "fechar a sala deixa o anfitrião sozinho no palco")
	check(await ate(func(): return not OS.is_process_running(pid), 30.0) and OS.get_process_exit_code(pid) == 0, "o lado da convidada passou")
	for l in FileAccess.get_file_as_string(LOG).split("\n"):
		if l.contains("  ok") or l.contains("FALHA") or l.contains("SCRIPT ERROR") or l.contains("SALA FALHOU"):
			print("    [convidada] ", l)
	DirAccess.remove_absolute(LOG)


func _bia() -> void:
	var al = tela.paginas["lobby"]
	al._ligar_vizinhos()
	var convite := func() -> bool: return is_instance_valid(al._convite) and al._convite.is_visible_in_tree()
	check(await ate(func(): return not cena.vizinhos.lista(true).is_empty(), 60.0), "a sala da Ana aparece na rede de casa")
	check(await ate(convite, 30.0) and textos(al._convite).contains("Ana chamou você para a sala."), "o convite aparece na tela")
	check(apertar(al._convite, "Aceitar"), "aceitar")
	check(await ate(func(): return Rede.sala.membros.has(Rede.meu_id()) and gente() == 2, 20.0) and Rede.sala.nome(1) == "Ana", "entra na sala da Ana")
	check(not cena.menu.is_open and tela.aba == "lobby", "sem nenhum menu por cima")
	await _preparando(int(Rede.sala.escolha.get("semente", -1)), "o do anfitrião, no convidado")
	check(PreparoMapa.atual().semente != cena.semente_nova, "e não o que ela jogaria sozinha")
	check(await ate(func(): return Rede.solo() and cena.menu.is_open, 30.0) and cena.menu.title_label.text == "Você não está mais na sala", "quem é tirado da sala fica sabendo")
	check(gente() == 1, "e volta a ficar sozinho no palco")
	cena.menu.close()
	# o convite copiado: o primeiro endereço não responde, o segundo é o da Ana
	var texto := "Vem jogar Vaurel: The Last Bell comigo!\nSala: %s\nNa mesma casa: %s" % [Rede.CodigoSala.codificar("192.0.2.1"), Rede.CodigoSala.codificar("127.0.0.1")]
	al._mostrar_convite("Você copiou um convite para uma sala.", cena.enderecos_de(texto))
	await espera(0.3)
	check(apertar(al._convite, "Aceitar") and cena.menu.is_open, "aceitar mostra que está entrando")
	check(await ate(func(): return Rede.sala.membros.has(Rede.meu_id()), 15.0), "um endereço que não responde passa a vez para o outro")
	check(not cena.menu.is_open, "o aviso de espera some ao entrar")
	check(await ate(Rede.solo, 20.0), "o anfitrião fecha a sala")
	await espera(0.3)
	check(gente() == 1 and textos(tela._avisos).contains("O anfitrião fechou a sala."), "e quem estava nela é avisado")


func textos(n: Node) -> String:
	var t := ""
	for c in n.find_children("*", "", true, false):
		if c is Label or c is Button or c is RichTextLabel:
			t += String(c.text) + "\n"
	return t
