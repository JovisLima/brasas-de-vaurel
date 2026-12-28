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
extends "res://tests/palco_golpes.gd"

## Quantos por foto, metros entre eles e a distância da câmera.
const JEITO := {"coleta": [3, 5.2, 1.0], "festa": [1, 0.0, 0.62], "fogo": [2, 8.0, 0.95], "obra": [2, 7.0, 0.95]}
const LARGOS := {"vila": [1, 0.0, 1.0], "vulcao": [1, 0.0, 7.0], "lava": [1, 0.0, 1.0], "muralha_volta": [1, 0.0, 1.3], "ergue_portaria": [1, 0.0, 1.2],
	"melhora_portaria": [1, 0.0, 1.2], "portaria": [1, 0.0, 1.0], "badalada": [1, 0.0, 1.3], "badalada_fraca": [1, 0.0, 1.3], "pulso": [1, 0.0, 1.3],
	"colosso": [1, 0.0, 1.0], "estrela": [1, 0.0, 0.8], "estrela_bate": [1, 0.0, 0.8], "baleia": [1, 0.0, 1.4], "smoke_colosso": [1, 0.0, 0.9]}
## Estes acontecem no próprio personagem; os outros da mesma caixa, ao lado dele.
const NO_CORPO := ["nivel", "aprende", "treino", "entra", "cura", "caiu", "levanta", "rola", "tombo"]
const SECO := ["balde", "apaga", "vapor", "banquete"]  # os efeitos da água que não precisam do lago
## Ficam ligados de propósito: quem os criou é que os apaga.
const FICAM := ["vila", "flecha", "tocha", "fogueira", "fogueira_azul", "fogueira_roxa", "forja", "brasas", "brasas_cor", "incendio", "chamine", "vapor", "vagalumes",
	"pontos_vivos", "lanterna", "vulcao", "lava", "cinzas_voando", "neve", "folhas", "corpo_enfumado", "corpo_vulto", "corpo_chefe", "pega", "apagando", "bau", "nasce", "nasce_gelo",
	"nasce_chefe", "prepara", "garra", "punho", "tonto", "arma_rara", "borda", "borda_leve", "rastro_geada", "rastro_fio", "rastro_luzes", "rastro_brasas", "rastro_sombra", "chamine_ruina"]
const GRANDES := ["colosso", "smoke_colosso", "desperta", "pira", "nivel", "badalada", "pulso", "bencao", "estrela", "estrela_bate", "ergue_portaria", "melhora_portaria", "portaria",
	"muralha_volta", "baleia", "vila", "vulcao", "lava", "reforja"]


class Mundo extends "res://tests/palco_golpes.gd".Palco:
	var relevo = null
	var estrelas_t := 0.0


var confere := false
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
		if a == "confere=1":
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
	if confere:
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
