## Fotos dos efeitos dos colossos (scripts/vfx_colossos.gd): preparo + pisão, golpe especial, troca de fase e
## morte com desintegração (2 instantes), para Carapaçu, Eco-de-Pedra e Arauto. Precisa de tela ou xvfb:
## xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 20 --resolution 960x540 res://tests/fotos_colossos_vfx.tscn -- <pasta>
## (--fixed-fps: no renderizador por software cada quadro leva ~1 s; sem ele os efeitos curtos pulam de uma vez)
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios. Sem tremor de câmera (fotos estáveis).
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const BossScript = preload("res://scripts/boss.gd")

var main
var pasta := "user://"
var n := 1
var onde := Vector3(-30, 0, -60)  # campina aberta (a mesma das fotos do Carapaçu)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	seed(11)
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
	await get_tree().create_timer(s, true, false, true).timeout


func foto(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(pasta.path_join("%02d_%s.png" % [n, nome]))
	print("foto: %02d_%s" % [n, nome])
	n += 1


func _colosso(kind: String):
	var e = BossScript.new()
	e.main = main
	e.kind = kind
	main.add_child(e)
	var p: Vector3 = onde + Vector3(0, 0, -9.0)
	p.y = main.altura(p) + 0.3
	e.global_position = p
	e.set_physics_process(false)
	var para: Vector3 = main.player.global_position - e.global_position
	para.y = 0.0
	e.visual.rotation.y = Util.yaw_for(para.normalized())
	Modelos.tocar_monstro(e.modelo, "parado")
	return e


## Câmera de lado e um pouco do alto, para ver o círculo no chão e o colosso inteiro.
func _camera(e, longe: float = 15.0, alt: float = 6.0) -> void:
	main.camera_foto = true
	var alvo: Vector3 = e.global_position + Vector3(0, 2.4, 0)
	var yaw: float = e.visual.rotation.y + 0.9
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	main.camera.global_position = alvo + frente * longe + Vector3(0, alt, 0)
	main.camera.look_at(alvo)


func _golpe(e, nome: String, com_aviso: bool) -> void:
	e._telegraph()
	await espera(e.windup_time * 0.75)
	if com_aviso:
		await foto("%s_preparo" % nome)
	await espera(e.windup_time * 0.25)
	e._strike()
	await espera(0.12)
	await foto("%s_golpe" % nome)
	await espera(2.5)


func _fase(e, nome: String) -> void:
	e.health = e.max_health * 0.45
	e._enfurecer()
	await espera(0.35)
	await foto("%s_fase2" % nome)
	await espera(3.0)


func _morte(e, nome: String, a: bool, b: bool) -> void:
	e.health = 0.0
	e._remove()
	await espera(1.4)
	if a:
		await foto("%s_morte_a_desintegra" % nome)
	await espera(1.6)
	if b:
		await foto("%s_morte_b_explosao" % nome)
	await espera(3.0)


func _run() -> void:
	var p = main.player
	Game.settings["tremor"] = false
	await espera(0.4)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.3)
	main.menu.close()
	main.begin_season()
	await espera(0.5)
	main.cenas.pular()
	main.menu.close()
	main.hud.visible = false
	main.teste_dev.imortal = true
	main.hud.show_message("", 0.01)
	main.phase_left = 9999.0
	onde.y = main.altura(onde) + 1.0
	p.global_position = onde
	p.velocity = Vector3.ZERO
	for e in get_tree().get_nodes_in_group("enemies"):
		e._remove()
		e.queue_free()
	await espera(3.0)

	# Carapaçu: preparo + pisão, concha rachando, fase 2, morte (2 instantes)
	var c = _colosso("carapacu")
	_camera(c)
	await espera(1.0)
	await _golpe(c, "carapacu", true)
	await _fase(c, "carapacu")
	await _morte(c, "carapacu", true, true)

	# Eco-de-Pedra: pisão, Rugido-Eco, fase 2, morte
	var ec = _colosso("eco")
	_camera(ec)
	await espera(1.0)
	await _golpe(ec, "eco", false)
	ec._rugido_eco()
	await espera(0.2)
	await foto("eco_rugido")
	await espera(2.5)
	await _fase(ec, "eco")
	await _morte(ec, "eco", true, false)

	# Arauto: sino, fase 2, morte
	var ar = _colosso("arauto")
	_camera(ar)
	await espera(1.0)
	ar._toll()
	await espera(0.25)
	await foto("arauto_sino")
	await espera(2.0)
	await _fase(ar, "arauto")
	await _morte(ar, "arauto", false, true)
	print("FOTOS COLOSSOS VFX OK")
	get_tree().quit(0)
