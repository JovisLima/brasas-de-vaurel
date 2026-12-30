## Como cada um se apresenta no coop durante a partida: nome, mascote, montarias, título e aparência da conta. O anfitrião põe os
## dele direto no personagem; o convidado manda os seus quando mudam, e o anfitrião repassa a todos na foto lenta.
## (Antes da partida quem mostra todo mundo é a tela do lobby: cena_lobby.gd e sala.gd.)
extends Node

const VisualJogador = preload("res://scripts/visual_jogador.gd")
const Visuais = preload("res://scripts/visuais.gd")
const NOME_PADRAO := "Viajante"
const MAX_NOME := 18

var main
var _enviado := ""
var _mascote_enviado := []
var _montarias_enviadas := "?"
var _titulo_enviado := "?"
var _visual_enviado := "?"


func nome_da_conta() -> String:
	var n := String(Save.account.get("nome", "")).strip_edges()
	return n if n != "" else NOME_PADRAO


func definir_nome(n: String) -> void:
	n = n.strip_edges().substr(0, MAX_NOME)
	Save.account["nome"] = n if n != "" else NOME_PADRAO
	Save.save_account()
	main.player.nome_lobby = nome_da_conta()


func _process(_delta: float) -> void:
	if main == null or main.player == null:
		return
	if not Rede.cliente():
		main.player.nome_lobby = nome_da_conta()
		main.player.titulo = main.conquistas.titulo_ativo()
		return
	# convidado: manda o nome para o anfitrião quando muda
	if not main.pronto_na_rede:
		return
	var n := nome_da_conta()
	if n != _enviado:
		_enviado = n
		Rede.acao.rpc_id(1, "lobby_nome", [n])
	var m: Array = [main.mascotes.ativo(), main.mascotes.fase(main.mascotes.ativo()), main.mascotes.prontos_da_conta()]
	if m != _mascote_enviado:
		_mascote_enviado = m
		main.player.mascote = m[0]
		main.player.mascote_fase = m[1]
		Rede.acao.rpc_id(1, "lobby_mascote", m)
	var tem: Array = main.montarias.da_conta()
	var ativa: String = main.montarias.ativa_da_conta()
	var resumo := "%s|%s" % [tem, ativa]
	if resumo != _montarias_enviadas:
		_montarias_enviadas = resumo
		Rede.acao.rpc_id(1, "montarias_conta", [tem, ativa])
	var t: String = main.conquistas.titulo_ativo()
	if t != _titulo_enviado:
		_titulo_enviado = t
		main.player.titulo = t
		Rede.acao.rpc_id(1, "lobby_titulo", [t])
	var acc: Dictionary = Save.account
	var vis := "%s|%s|%s|%s|%s|%s" % [acc.get("pele", "adventurer"), acc.get("cor", ""), acc.get("capa", ""), acc.get("pintura", ""), VisualJogador.codigo_da_conta(), Visuais.da_conta(main.player.oficio)]
	if vis != _visual_enviado:
		_visual_enviado = vis
		Rede.acao.rpc_id(1, "aparencia", Array(vis.split("|")))
