## Vídeo ou fotos da cinemática de abertura, sem montar o jogo (só as pinturas, os textos e a trilha).
## Vídeo com som: xvfb-run godot --path . --rendering-driver opengl3 --resolution 1280x720 --fixed-fps 30 \
##   --write-movie saida.avi res://tests/video_cinematica.tscn
## Fotos: ... res://tests/video_cinematica.tscn -- <pasta> [en]   (três por cena; "en" = textos em inglês)
extends CanvasLayer

const Cinematica = preload("res://scripts/cinematica.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("en"):
		Game.settings["idioma"] = "en"
		Game.apply_settings()
	var cine = Cinematica.new()
	add_child(cine)
	cine.acabou.connect(func(): get_tree().quit())
	cine.tocar()
	if args.is_empty():
		return
	cine.set_process(false)
	cine._som.stop()
	for n in cine.CENAS.size():
		if n > 0:
			cine._i = n
			cine._entrar(cine._montar(n) if cine._seguinte.is_empty() else cine._seguinte)
		var dura := float(cine.CENAS[n]["dura"])
		var momentos := [1.0, dura * 0.6, dura - 0.55]
		if cine.CENAS[n].has("pagina"):
			momentos = [0.45, 2.3, dura * 0.7]
		elif n == cine.CENAS.size() - 1:
			momentos = [4.0, 9.5, dura - 0.55]
		for k in momentos.size():
			cine._t = momentos[k]
			if cine._t > dura - cine.TROCA and not cine.CENAS[n].has("corte") and n < cine.CENAS.size() - 1 and cine._seguinte.is_empty():
				cine._seguinte = cine._montar(n + 1)
			cine._desenhar()
			for q in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(args[0].path_join("cine_%d_%d.png" % [n + 1, k + 1]))
	get_tree().quit()
