## Emotes e ping no mapa: para o grupo se entender sem voz.
## Teclas 1 a 4 mostram um balão sobre o personagem; V (ou o botão do meio do mouse) marca um ponto
## no chão onde está o cursor. Perto de Enfumados, a marca vira "Perigo!". As marcas aparecem no minimapa.
## Quem pede manda para o anfitrião, que repassa para todos (no jogo solo, aparece direto).
extends Node

const Util = preload("res://scripts/util.gd")

const EMOTES := [
	{"texto": "Aqui!", "cor": Color(1.0, 0.9, 0.45)},
	{"texto": "Socorro!", "cor": Color(1.0, 0.45, 0.35)},
	{"texto": "Vamos!", "cor": Color(0.55, 1.0, 0.6)},
	{"texto": "Valeu!", "cor": Color(0.6, 0.85, 1.0)},
]
const PINGS := {
	"aqui": {"texto": "Venham aqui!", "cor": Color(1.0, 0.85, 0.3)},
	"perigo": {"texto": "Perigo!", "cor": Color(1.0, 0.3, 0.2)},
}
const TEMPO_BALAO := 2.5
const TEMPO_PING := 7.0
const ESPERA := 0.8
## Distância máxima do jogador até a marca.
const ALCANCE_PING := 60.0
## Enfumado a menos disto da marca: ela vira "Perigo!".
const RAIO_PERIGO := 7.0

var main
## Marcas no chão: [{"pos": Vector3, "tipo": String, "t": float, "no": Node3D, "quem": int}]
var pings: Array = []
var _espera := 0.0


func _process(delta: float) -> void:
	if main == null:
		return
	_espera -= delta
	for pg in pings.duplicate():
		pg["t"] = float(pg["t"]) - delta
		if float(pg["t"]) <= 0.0:
			if is_instance_valid(pg["no"]):
				pg["no"].queue_free()
			pings.erase(pg)
	var livre: bool = main.hud.visible and not main.menu.is_open and not main.inventario.aberto and main.player != null and not main.player.dead
	if not livre:
		return
	for i in EMOTES.size():
		if Input.is_action_just_pressed("emote_%d" % (i + 1)):
			pedir_emote(i)
	# o botão do meio do Bardo é o acorde C: a marca dele fica na outra tecla (N)
	if Input.is_action_just_pressed("ping") and not (main.player.bardo.eh() and Input.is_action_just_pressed("acorde")):
		pedir_ping(ponto_do_cursor())


## Onde o cursor toca o chão (ou um pouco à frente do jogador, sem mouse).
func ponto_do_cursor() -> Vector3:
	var p = main.player
	var alvo: Vector3 = p.global_position + p.facing * 6.0
	var vp := get_viewport()
	if DisplayServer.get_name() != "headless" and main.camera != null and vp != null:
		var m := vp.get_mouse_position()
		var origem: Vector3 = main.camera.project_ray_origin(m)
		var dir: Vector3 = main.camera.project_ray_normal(m)
		if absf(dir.y) > 0.01:
			var k: float = (p.global_position.y - origem.y) / dir.y
			if k > 0.0:
				alvo = origem + dir * k
	var off: Vector3 = alvo - p.global_position
	off.y = 0.0
	if off.length() > ALCANCE_PING:
		alvo = p.global_position + off.normalized() * ALCANCE_PING
	alvo.y = p.global_position.y
	return alvo


func pedir_emote(i: int) -> void:
	if _espera > 0.0 or i < 0 or i >= EMOTES.size():
		return
	_espera = ESPERA
	if Rede.cliente():
		Rede.acao.rpc_id(1, "emote", [i])
	else:
		difundir("emote", 1, [i])


func pedir_ping(pos: Vector3) -> void:
	if _espera > 0.0:
		return
	_espera = ESPERA
	if Rede.cliente():
		Rede.acao.rpc_id(1, "ping", [pos])
	else:
		difundir("ping", 1, [pos])


## Anfitrião ou solo: mostra aqui e repassa para todos os convidados.
func difundir(tipo: String, peer: int, args: Array) -> void:
	if tipo == "ping":
		var pos: Vector3 = args[0]
		var perigo := false
		for e in main.get_tree().get_nodes_in_group("enemies"):
			if Util.flat_dist(e.global_position, pos) < RAIO_PERIGO:
				perigo = true
				break
		args = [pos, "perigo" if perigo else "aqui"]
	aplicar(tipo, peer, args)
	if Rede.host():
		Rede.a_todos(&"sinal", [tipo, peer, args])


func aplicar(tipo: String, peer: int, args: Array) -> void:
	match tipo:
		"emote":
			var p = main.jogador_por_peer(peer)
			if p != null:
				_balao(p, int(args[0]))
		"ping":
			_marcar(args[0], String(args[1]), peer)
		"bestiario":
			main.bestiario.registrar(String(args[0]))
		"mascote":
			main.mascotes.ganhar(String(args[0]))
		"fx_arma":
			main.PlayerScript.HabArma.visual(main, Array(args[0]))
		"diario":
			main.diario.receber(Dictionary(args[0]))
		"xp":
			main.progressao.receber_xp(int(args[0]), args.size() > 1)
		"feitos":
			for campo in Dictionary(args[0]):
				main.progressao.receber_feito(String(campo), int(args[0][campo]))
		"arvore":
			main.progressao.abrir_arvore()
		"flecha_fogo":
			main.fogos.atirar_rede(int(args[0]), int(args[1]))


func balao_de(p) -> Label3D:
	return p.get_node_or_null("Balao") as Label3D


func _balao(p, i: int) -> void:
	var antigo := balao_de(p)
	if antigo != null:
		antigo.name = "BalaoVelho"
		antigo.queue_free()
	var e: Dictionary = EMOTES[i]
	var b := Util.sign_label(p, String(e["texto"]), Vector3(0, 2.8, 0))
	b.remove_from_group("placas")
	b.name = "Balao"
	b.modulate = e["cor"]
	b.font_size = 64
	b.outline_size = 14
	b.no_depth_test = true
	var tw := b.create_tween()
	tw.tween_property(b, "position:y", 3.1, 0.25).from(2.6)
	tw.tween_interval(TEMPO_BALAO - 0.75)
	tw.tween_property(b, "modulate:a", 0.0, 0.5)
	tw.tween_callback(b.queue_free)
	Fx.play("bau", -10.0, 0.2)


func _marcar(pos: Vector3, tipo: String, peer: int) -> void:
	var info: Dictionary = PINGS.get(tipo, PINGS["aqui"])
	var cor: Color = info["cor"]
	var n := Node3D.new()
	main.add_child(n)
	if not main.masmorra.dentro(pos):
		pos.y = main.altura(pos)
	n.global_position = pos
	var facho := Util.mesh(n, Util.cyl(0.12, 0.25, 4.0, 10), cor, Vector3(0, 2.0, 0), 2.0)
	var fm := facho.material_override as StandardMaterial3D
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color.a = 0.45
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var anel := Util.mesh(n, Util.cyl(1.2, 1.2, 0.05, 24), cor, Vector3(0, 0.05, 0), 1.5)
	var tw := anel.create_tween().set_loops()
	tw.tween_property(anel, "scale", Vector3(1.6, 1, 1.6), 0.6).from(Vector3(0.6, 1, 0.6))
	var quem := "Você" if peer == Rede.meu_id() else ("Anfitrião" if peer == 1 else "Aliado")
	var l := Util.sign_label(n, "%s: %s" % [quem, info["texto"]], Vector3(0, 4.6, 0))
	l.remove_from_group("placas")
	l.modulate = cor
	l.no_depth_test = true
	pings.append({"pos": pos, "tipo": tipo, "t": TEMPO_PING, "no": n, "quem": peer})
	Fx.play("sino", -14.0, 0.0)
