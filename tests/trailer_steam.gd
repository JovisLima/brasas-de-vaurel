## Trailer curto da Steam (~55 s), gravado pelo Movie Maker da Godot (imagem e som do jogo):
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver opengl3 --resolution 1920x1080 \
##   --fixed-fps 30 --write-movie <pasta>/trailer.avi res://tests/trailer_steam.tscn
## Depois: ffmpeg -i trailer.avi -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac -b:a 192k trailer.mp4
## Tudo o que aparece é o jogo rodando; só as cartelas de texto e a câmera são guiadas por aqui.
## Não grava nada na conta do jogador: usa arquivos de salvamento próprios.
extends Node

var main
var tela: CanvasLayer
var preto: ColorRect
var cartela: Label
var sub: Label
var _faixas: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Save.season_path = "user://trailer_temporada.json"
	Save.account_path = "user://trailer_conta.json"
	Save.account["tutorial"] = true
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	_montar_tela()
	_run.call_deferred()


func _montar_tela() -> void:
	tela = CanvasLayer.new()
	tela.layer = 90
	add_child(tela)
	for i in 2:
		var f := ColorRect.new()
		f.color = Color.BLACK
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tela.add_child(f)
		_faixas.append(f)
	preto = ColorRect.new()
	preto.color = Color.BLACK
	preto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(preto)
	cartela = _rotulo(64)
	sub = _rotulo(30)
	sub.add_theme_color_override("font_color", Color(0.92, 0.86, 0.76))
	_posicionar()


func _rotulo(tam: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.55))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.02))
	l.add_theme_constant_override("outline_size", tam / 5)
	var fonte := SystemFont.new()
	fonte.font_weight = 700
	l.add_theme_font_override("font", fonte)
	l.modulate.a = 0.0
	tela.add_child(l)
	return l


func _posicionar() -> void:
	var s := get_viewport().get_visible_rect().size
	var faixa := s.y * 0.1
	_faixas[0].position = Vector2.ZERO
	_faixas[0].size = Vector2(s.x, faixa)
	_faixas[1].position = Vector2(0, s.y - faixa)
	_faixas[1].size = Vector2(s.x, faixa)
	preto.size = s
	cartela.position = Vector2(0, s.y * 0.38)
	cartela.size = Vector2(s.x, s.y * 0.14)
	sub.position = Vector2(0, s.y * 0.53)
	sub.size = Vector2(s.x, s.y * 0.08)


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Escurece (ou clareia) a tela inteira.
func fundir(alvo: float, dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(preto, "modulate:a", alvo, dur)
	await tw.finished


## Frase sobre a imagem (ou sobre o preto), que entra e sai suave.
func frase(texto: String, dur: float, abaixo: String = "") -> void:
	cartela.text = texto
	sub.text = abaixo
	var tw := create_tween().set_parallel()
	tw.tween_property(cartela, "modulate:a", 1.0, 0.5)
	tw.tween_property(sub, "modulate:a", 1.0 if abaixo != "" else 0.0, 0.5)
	await espera(dur - 0.5)
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(cartela, "modulate:a", 0.0, 0.5)
	tw2.tween_property(sub, "modulate:a", 0.0, 0.5)


## Câmera de cinema: vai de um ponto a outro olhando de um alvo a outro.
func tomada(de: Vector3, ate: Vector3, olha_de: Vector3, olha_ate: Vector3, dur: float) -> void:
	main.camera_cena = true
	main.camera_foto = true  # sem placas de nome e balões no mundo durante as tomadas
	var cam: Camera3D = main.camera
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var kk := k * k * (3.0 - 2.0 * k)
		cam.global_position = de.lerp(ate, kk)
		cam.look_at(olha_de.lerp(olha_ate, kk)), 0.0, 1.0, dur)


func jogo() -> void:
	main.camera_cena = false
	main.camera_foto = false


func _dia(fracao: float) -> void:
	main.is_night = false
	main.phase_left = main.duracao_dia() * fracao


func _run() -> void:
	var p = main.player
	preto.modulate.a = 1.0
	await espera(0.3)
	main._choose_oficio(p, "fundidor", true)
	main.menu.close()
	await espera(0.2)
	main.menu.close()
	main.begin_season()
	main.menu.close()
	main.hud.show_message("", 0.01)
	main.hud.visible = false
	var td = main.teste_dev
	td.imortal = true
	td.sino_imortal = true
	td._materiais()
	td._liberar_oficinas()
	await espera(0.1)
	main.menu.close()
	p.weapon_id = "lamina_sino"
	p.apply_loadout()
	main.raio_nevoa = main.NEVOA_INICIO
	main._ajustar_nevoa_visual()
	var sino: Vector3 = main.bell.global_position
	var ninho: Vector3 = main.regioes[main.AREAS.size()]["centro"]
	var para_ninho := Vector3(ninho.x, 0, ninho.z).normalized()

	# 0-7 s: o mar de névoa e a vila
	_dia(0.15)
	tomada(para_ninho * 150.0 + Vector3(0, 45, 0), para_ninho * 60.0 + Vector3(0, 24, 0), Vector3.ZERO, sino, 7.5)
	await espera(1.5)
	fundir(0.0, 1.5)
	await frase("Sobre um mar de névoa", 3.0)
	await frase("arde a última chama de Vaurel.", 3.0)

	# 7-12 s: o Sino-Brasa
	tomada(sino + Vector3(10, 3.5, 10), sino + Vector3(-10, 5.0, 10), sino + Vector3(0, 2.0, 0), sino + Vector3(0, 2.8, 0), 5.0)
	await frase("Proteja o Sino-Brasa.", 4.8)

	# 12-19 s: jogo: colher, forjar
	var bosque: Vector3 = main.regioes[0]["centro"]
	p.global_position = bosque + Vector3(0, 1, 6)
	_dia(0.45)
	jogo()
	main.hud.visible = true
	Input.action_press("move_up")
	await espera(1.2)
	Input.action_release("move_up")
	for i in 5:
		p._attack()
		await espera(0.42)
	frase("Colete.", 1.6)
	await espera(0.6)
	p.global_position = Vector3(-4.0, 1, 3.0)
	await espera(0.3)
	main._open_forge(p, "arma")
	frase("Forje.", 1.8)
	await espera(2.0)
	main.menu.close()

	# 19-26 s: a noite chega e os Enfumados batem no portão
	main.hud.visible = false
	_dia(0.02)
	main.try_build("torre", Vector3(-6, 0, -16), Vector3.FORWARD, null, true)
	main.try_build("torre", Vector3(6, 0, -16), Vector3.FORWARD, null, true)
	tomada(Vector3(14, 10, -6), Vector3(9, 7, -11), Vector3(0, 1, -24), Vector3(0, 1, -20), 7.0)
	await espera(1.0)
	frase("Toda noite, a névoa sobe.", 2.8)
	for i in 12:
		var e = main._make_enemy(["enfumado", "enfumado", "bruto", "cuspidor", "rastejante", "vulto"][i % 6], Vector3(-8 + 1.5 * i, 0.5, -34 - (i % 3) * 2.0))
		e.max_health = 9999.0
		e.health = 9999.0
	await espera(3.2)
	await frase("Erga torres. Segure os portões.", 2.6)
	td._limpar_noite()

	# 26-34 s: Carapaçu na Geleira
	var geleira: Vector3 = main.regioes[main.AREAS.size() + 2]["centro"]
	_dia(0.1)
	main._spawn_boss("carapacu", 2)
	var b = main.colossus
	b.rota = []
	if is_instance_valid(b.marco):
		b.marco.queue_free()
	b.global_position = geleira + Vector3(0, 0.3, 0)
	p.global_position = geleira + Vector3(1.5, 1, 8)
	tomada(geleira + Vector3(-16, 9, 17), geleira + Vector3(-8, 7, 16), geleira + Vector3(0, 3, 0), geleira + Vector3(0, 4, 0), 4.0)
	frase("Enfrente os colossos", 3.8)
	await espera(4.0)
	jogo()
	main.hud.visible = true
	Input.action_press("move_up")
	await espera(0.6)
	Input.action_release("move_up")
	for i in 7:
		p._attack()
		await espera(0.5)
	td._limpar_noite()

	# 34-41 s: Eco-de-Pedra
	var canion: Vector3 = main.regioes[main.AREAS.size()]["centro"]
	_dia(0.12)
	main._spawn_boss("eco", 0)
	b = main.colossus
	b.rota = []
	if is_instance_valid(b.marco):
		b.marco.queue_free()
	b.global_position = canion + Vector3(0, 0.3, 0)
	b.pedra_cd = 99.0
	b.eco_cd = 99.0
	p.global_position = canion + Vector3(1.0, 1, 7.0)
	main.hud.visible = false
	tomada(canion + Vector3(12, 13, 20), canion + Vector3(5, 10, 16), canion + Vector3(0, 2, 2), canion + Vector3(0, 2.5, 4), 3.4)
	frase("antes que cheguem ao sino.", 2.8)
	await espera(0.8)
	for k in 3:
		main.impactos.cair(p.global_position + Vector3(-5 + 5.0 * k, 0, 1.5 - 2.0 * (k % 2)), 2.8, 1.6, "pedra", 0.0, 0.0, b)
	await espera(2.4)
	jogo()
	main.hud.visible = true
	p.global_position = canion + Vector3(-0.5, 1, -4.0)
	b.eco_carga_left = b.ECO_CARGA
	await espera(1.3)
	for i in 3:
		p._attack()
		await espera(0.45)
	await espera(1.2)
	td._limpar_noite()

	# 41-47 s: Chuva de Brasas
	main.hud.visible = false
	main.definir_evento("chuva_brasa")
	_dia(0.03)  # o fim do entardecer: as estrelas brilham e ainda dá para ver o chão
	p.global_position = Vector3(4, 1, 30)
	tomada(Vector3(4, 16, 46), Vector3(4, 13, 42), Vector3(4, 0, 30), Vector3(4, 0, 31), 6.0)
	for k in 8:
		main.impactos.cair(p.global_position + Vector3(randf_range(-11, 11), 0, randf_range(-6, 8)), 3.2, 1.4, "estrela", 0.0, 0.0)
		await espera(0.35)
	frase("Sobreviva a vinte noites.", 3.0)
	await espera(3.2)
	main.definir_evento("")
	td._limpar_noite()

	# 47-56 s: a vila no fim da tarde e o título
	_dia(0.08)
	main.is_night = false
	tomada(sino + Vector3(26, 15, 34), sino + Vector3(16, 11, 22), sino + Vector3(-2, 2, 0), sino + Vector3(-1.5, 3, 0), 9.0)
	await espera(2.0)
	await frase("Sozinho ou com até 5 amigos.", 3.0)
	cartela.add_theme_font_size_override("font_size", 120)
	frase("VAUREL: THE LAST BELL", 4.5, "Sobrevivência e defesa em coop, de 1 a 6 jogadores")
	await espera(3.8)
	await fundir(1.0, 1.2)
	await espera(0.5)
	get_tree().quit()
