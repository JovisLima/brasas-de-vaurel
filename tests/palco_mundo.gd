## Mostruário dos efeitos do mundo (scripts/vfx_mundo/*.gd): cada arquivo diz o que sabe mostrar em MOSTRA e mostra em
## `mostra(raiz, nome, pos)`. Aqui eles aparecem sem o mapa, em segundos, de dia ou de noite, com a luz do jogo.
##   export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
##   xvfb-run -a godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --resolution 960x600 \
##     res://tests/palco_mundo.tscn -- <pasta> [dia|noite] [por=6] [vao=3.7] [dist=0.66] [chao=vila] [depois=0.1,0.3,0.7] \
##     <arquivo>[:<nome>,<nome>...] ...
## Sem nomes, mostra tudo o que o arquivo tem. `por` = quantos cabem na mesma foto, `vao` = metros entre eles e `dist` = a
## câmera mais perto ou mais longe; cada arquivo já tem os seus (JEITO). filme=1 grava todos os quadros.
## Junta as fotos numa folha: python3 tools/folha_fotos.py <pasta>
##
## Sem tela, confere=1 solta um de cada vez e cobra as regras do estilo (partículas, luzes e o que sobra no mundo depois):
##   VFX_SEM_TELA=1 godot --headless --path . --fixed-fps 60 res://tests/palco_mundo.tscn -- /tmp/x confere=1 fx inimigos festa ...
## Com tela, custo=1 mede quanto cada um pesa para desenhar, a mais que o palco vazio, na distância do jogo. O número só serve para
## comparar um com o outro na mesma máquina: os primeiros da lista são o portal e a orbe (ref), para ter com o que comparar.
## `primeira` e `nasce` são os ms que o jogo para ao criá-lo, na primeira vez e nas outras; com aquece=1, passa antes pelo
## aquecimento da tela de carregar (scripts/vfx_mundo/aquece.gd) e a primeira tem de ficar igual às outras.
extends "res://tests/palco_golpes.gd"

## Quantos por foto, metros entre eles e a distância da câmera.
const JEITO := {"coleta": [3, 5.2, 1.0], "festa": [1, 0.0, 0.62], "fogo": [2, 8.0, 0.95], "obra": [2, 7.0, 0.95]}
const LARGOS := {"vila": [1, 0.0, 1.0], "vulcao": [1, 0.0, 7.0], "lava": [1, 0.0, 1.0], "muralha_volta": [1, 0.0, 1.3], "ergue_portaria": [1, 0.0, 1.2],
	"melhora_portaria": [1, 0.0, 1.2], "portaria": [1, 0.0, 1.0], "badalada": [1, 0.0, 1.3], "badalada_fraca": [1, 0.0, 1.3], "racha": [1, 0.0, 1.0], "quebra": [1, 0.0, 2.2], "pulso": [1, 0.0, 1.3],
	"colosso": [1, 0.0, 1.0], "poco": [1, 0.0, 1.0], "estrela": [1, 0.0, 0.8], "estrela_bate": [1, 0.0, 0.8], "baleia": [1, 0.0, 1.4], "smoke_colosso": [1, 0.0, 0.9]}
## Estes acontecem no próprio personagem; os outros da mesma caixa, ao lado dele.
const NO_CORPO := ["nivel", "aprende", "treino", "entra", "cura", "caiu", "levanta", "rola", "tombo"]
const SECO := ["balde", "apaga", "vapor", "banquete"]  # os efeitos da água que não precisam do lago
## Ficam ligados de propósito: quem os criou é que os apaga.
const FICAM := ["vila", "flecha", "tocha", "fogueira", "fogueira_azul", "fogueira_roxa", "forja", "brasas", "brasas_cor", "incendio", "chamine", "vapor", "vagalumes",
	"pontos_vivos", "lanterna", "vulcao", "lava", "cinzas_voando", "neve", "folhas", "corpo_enfumado", "corpo_vulto", "corpo_chefe", "pega", "apagando", "bau", "nasce", "nasce_gelo",
	"nasce_chefe", "prepara", "garra", "punho", "tonto", "arma_rara", "borda", "borda_leve", "rastro_geada", "rastro_fio", "rastro_luzes", "rastro_brasas", "rastro_sombra", "chamine_ruina", "poco"]
const GRANDES := ["colosso", "poco", "smoke_colosso", "desperta", "pira", "nivel", "badalada", "pulso", "bencao", "estrela", "estrela_bate", "ergue_portaria", "melhora_portaria", "portaria",
	"muralha_volta", "baleia", "vila", "vulcao", "lava", "reforja"]


class Mundo extends "res://tests/palco_golpes.gd".Palco:
	var estrelas_t := 0.0


var confere := false
var custo := false
var aquece := false
var _quadro_em := 0
var por := 0
var vao := 0.0
var dist := 0.0
var falhas := 0


func _process(_delta: float) -> void:
	pass


func _enquadrar() -> void:
	pass


func _rodar(pedidos: Array) -> void:
	seed(7)
	palco.queue_free()
	palco = Mundo.new()
	add_child(palco)
	palco.camera = cam
	Fx.world = palco
	_mostrar(filme)
	var lista: Array = []
	for a in pedidos:
		if a == "custo=1":
			custo = true
		elif a == "aquece=1":
			aquece = true
		elif a == "confere=1":
			confere = true
		elif a.begins_with("por="):
			por = int(a.substr(4))
		elif a.begins_with("vao="):
			vao = float(a.substr(4))
		elif a.begins_with("dist="):
			dist = float(a.substr(5))
		else:
			var arq: String = a.get_slice(":", 0)
			var nomes: Array = Array(a.get_slice(":", 1).split(",")) if ":" in a else load("res://scripts/vfx_mundo/%s.gd" % arq).MOSTRA
			for n in nomes:
				lista.append([arq, n])
	for i in 3:
		await get_tree().process_frame
	if custo:
		await _pesar([["ref", "portal"], ["ref", "orbe"]] + lista)
	elif confere:
		await _conferir(lista)
	else:
		await _fotografar(lista)
	print("PALCO FIM")
	get_tree().quit(1 if falhas > 0 else 0)


func _jeito(item: Array) -> Array:
	var j: Array = LARGOS.get(item[1], JEITO.get(item[0], [6, 3.7, 0.66]))
	return [por if por > 0 else j[0], vao if vao > 0.0 else j[1], dist if dist > 0.0 else j[2]]


## O personagem de verdade para os efeitos que nascem nele; o lago para os da água.
func _cenario(item: Array) -> void:
	if item[0] == "festa":
		com_alvo = false
		await _novo("martelo_pedra")
		p.facing = Vector3(0, 0, 1)
		p.visual.rotation.y = PI
		p.global_position = Vector3.ZERO if item[1] in NO_CORPO else Vector3(-1.9, 0, 0.7)
		if item[1] == "bau":
			var b = load("res://scripts/chest.gd").new()
			palco.add_child(b)
			b.opened = true
			b.glow.visible = false
	elif item[0] == "agua" and item[1] not in SECO:
		var lago := MeshInstance3D.new()
		var plano := PlaneMesh.new()
		plano.size = Vector2(40, 40)
		plano.subdivide_width = 24
		plano.subdivide_depth = 24
		lago.mesh = plano
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/agua.gdshader")
		lago.material_override = m
		palco.add_child(lago)
		lago.position.y = 0.75


## Milissegundos do último quadro na placa de vídeo. A placa de mentira (Vulkan por software) não sabe medir: vale o relógio.
func _tempo_do_quadro() -> float:
	var t := Time.get_ticks_usec()
	var relogio := (t - _quadro_em) / 1000.0
	_quadro_em = t
	if RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU:
		return relogio
	return RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())


## Tempo de desenho de cada efeito nos primeiros 1,2 s: a média e o pior trecho de três quadros. Cada um passa duas vezes e só a
## segunda conta: na primeira a placa ainda está montando os shaders dele. `modelos` segura as amostras (árvore, torre, monstro),
## que no jogo já estão carregadas.
func _pesar(lista: Array) -> void:
	var modelos := {}
	if aquece:
		var t := Time.get_ticks_msec()
		var no: Node = load("res://scripts/vfx_mundo/aquece.gd").tudo(palco, Vector3.ZERO)
		print("AQUECE em %d ms" % (Time.get_ticks_msec() - t))
		await _passar(0.3)
		no.queue_free()
		await _passar(0.3)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for item in lista:
		var primeira := 0.0
		for vez in 2:
			var antes := palco.get_children() + get_children()
			await _cenario(item)
			cam.global_position = Vector3(0, 12.5, 11.0) * maxf(1.0, float(_jeito(item)[2]) / 1.3)
			cam.look_at(Vector3(0, 0.6, 0))
			await _passar(0.2)
			_tempo_do_quadro()
			var base := 0.0
			for q in 12:
				await RenderingServer.frame_post_draw
				base += _tempo_do_quadro() / 12.0
			var nasce := Time.get_ticks_usec()
			if item[0] != "ref":
				_solta(item, Vector3.ZERO)
			elif item[1] == "portal":
				var portal: GDScript = load("res://scripts/portal_vfx.gd")
				portal.criar(palco, {"forma": portal.SOLTO, "meio": Vector2(0.86, 1.3), "cor": Color(1.0, 0.5, 0.2), "pos": Vector3(0, 1.62, 0), "piso": -1.62}).abrir(true)
			else:
				load("res://scripts/orbe_vfx.gd").criar(palco, "xp", {"pos": Vector3(0, 1.0, 0)})
			nasce = Time.get_ticks_usec() - nasce
			var tempos: Array = []
			for q in 72:
				await RenderingServer.frame_post_draw
				tempos.append(_tempo_do_quadro() - base)
			var pior := 0.0
			for q in range(1, 71):
				pior = maxf(pior, (tempos[q - 1] + tempos[q] + tempos[q + 1]) / 3.0)
			if vez == 0:
				primeira = nasce / 1000.0
			else:
				print("CUSTO %-28s primeira %6.2f  nasce %6.2f  média %6.2f  pico %6.2f  (palco %5.1f ms)" % ["%s:%s" % item, primeira, nasce / 1000.0, tempos.reduce(func(a, b): return a + b, 0.0) / tempos.size(), pior, base])
			for n in palco.find_children("*", "", true, false) + find_children("*", "", true, false):
				if n.scene_file_path.ends_with(".glb"):
					modelos[n.scene_file_path] = load(n.scene_file_path)
			_limpar(antes)
			await _passar(0.1)


func _solta(item: Array, pos: Vector3) -> void:
	if item[0] == "agua" and item[1] not in SECO:
		pos.y += 0.75
	load("res://scripts/vfx_mundo/%s.gd" % item[0]).mostra(palco, item[1], pos)


func _fotografar(lista: Array) -> void:
	var g := 0
	var i := 0
	while i < lista.size():
		var j := _jeito(lista[i])
		var leva: Array = [lista[i]]
		while leva.size() < int(j[0]) and i + leva.size() < lista.size():
			var outro: Array = lista[i + leva.size()]
			if outro[0] != lista[i][0] or int(_jeito(outro)[0]) != int(j[0]) or (outro[1] in SECO) != (lista[i][1] in SECO):
				break
			leva.append(outro)
		i += leva.size()
		var antes := palco.get_children() + get_children()
		await _cenario(leva[0])
		var filas := ceili(leva.size() / 3.0)
		cam.global_position = Vector3(0, 7.0 + 2.2 * filas, 8.5 + 1.8 * filas) * float(j[2])
		cam.look_at(Vector3(0, 0.6, 0.2))
		await get_tree().process_frame
		for k in leva.size():
			var fila := k / 3
			var na_fila := mini(3, leva.size() - fila * 3)
			_solta(leva[k], Vector3((k % 3 - (na_fila - 1) * 0.5) * float(j[1]), 0, (fila - (filas - 1) * 0.5) * float(j[1]) * 1.15))
		var agora := 0.0
		for s in instantes:
			if s < 0.0:
				continue
			await _passar(float(s) - agora)
			agora = float(s)
			await _foto("%s_%s_%02d_%s_%04d" % ["noite" if noite else "dia", leva[0][0], g, leva[0][1] if leva.size() == 1 else "leva", int(float(s) * 1000)])
		await _passar(0.3)
		_limpar(antes)
		await _passar(0.05)
		print("PALCO %02d %s: %s" % [g, leva[0][0], " ".join(leva.map(func(x): return x[1]))])
		g += 1


## Tudo o que a leva pôs no mundo, inclusive o que ela pendurou na própria cena (os corpos que caem).
func _limpar(antes: Array) -> void:
	for n in palco.get_children() + get_children():
		if n not in antes:
			n.queue_free()


## Partículas, luzes e nós de cada efeito, contados no instante de maior movimento, e o que ficou no mundo 7 s depois.
func _conferir(lista: Array) -> void:
	for item in lista:
		var antes := palco.get_children() + get_children()
		await _cenario(item)
		await get_tree().process_frame
		await get_tree().process_frame
		var base := _contar()
		_solta(item, Vector3.ZERO)
		var pico := [0, 0, 0]
		for q in 90:
			await get_tree().process_frame
			var c := _contar()
			for k in 3:
				pico[k] = maxi(pico[k], c[k] - base[k])
		await _passar(7.0)
		var sobra: int = _contar()[2] - base[2]
		var teto := 150 if item[1] in GRANDES else 64
		var ruim: Array = []
		if pico[0] > teto and item[0] != "fogo":
			ruim.append("%d partículas (até %d)" % [pico[0], teto])
		if pico[1] > 2 and item[1] != "vila":
			ruim.append("%d luzes (até 2)" % pico[1])
		if sobra > 0 and item[1] not in FICAM:
			ruim.append("sobraram %d nós" % sobra)
		print("CONFERE %-28s partículas %4d  luzes %d  nós %3d  sobra %3d%s" % ["%s:%s" % item, pico[0], pico[1], pico[2], sobra, "" if ruim.is_empty() else "   FALHOU " + ", ".join(ruim)])
		falhas += 0 if ruim.is_empty() else 1
		_limpar(antes)
		await get_tree().process_frame
		await get_tree().process_frame
	print("CONFERE %d efeitos, %d fora da regra" % [lista.size(), falhas])


func _contar() -> Array:
	var c := [0, 0, 0]
	var fila: Array = [palco]
	while not fila.is_empty():
		var n: Node = fila.pop_back()
		if n is AudioStreamPlayer3D or n.has_meta("cenario") or n.is_queued_for_deletion():
			continue  # as vozes de som ficam no mundo de propósito
		c[2] += 1
		if n is GPUParticles3D or n is CPUParticles3D:
			if n.emitting:
				c[0] += n.amount
		elif n is Light3D and n.visible and n.light_energy > 0.01:
			c[1] += 1
		fila.append_array(n.get_children())
	return c
