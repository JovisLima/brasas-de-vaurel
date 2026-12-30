## Monstro longe da câmera anima em menos quadros (inimigo_tripo._hora_de_mexer, Vista.longe): aqui dois iguais fazem o
## mesmo roteiro, um de perto e um de longe, e o de longe não pode sair do tempo, dar pulo nem poupar golpe, dano ou morte.
## Com placa de vídeo (ou Vulkan por software) confere também a capa e o tecido dos trajes: indo para longe, passando do
## alcance e voltando, o pano não pode dar pulo.
## godot --headless --path . --fixed-fps 60 res://tests/longe_teste.tscn
extends Node3D

const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")
const Vista = preload("res://scripts/vista.gd")
const VJ = preload("res://scripts/visual_jogador.gd")
const Corpo = preload("res://scripts/corpo.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const CapaViva = preload("res://scripts/capa_viva.gd")
const PanoVivo = preload("res://scripts/pano_vivo.gd")
const TIPOS := ["enfumado", "rastejante", "bruto", "asa", "sapo_badalo"]

var falhas := 0
var cam := Camera3D.new()


func check(cond: bool, o_que: String) -> void:
	print("  ok   " if cond else "  FALHA ", o_que)
	if not cond:
		falhas += 1


func _ready() -> void:
	Game.settings["qualidade"] = "alta"  # na nuvem o jogo escolhe a Baixa
	add_child(cam)
	cam.fov = 50.0
	cam.far = 200.0
	_run.call_deferred()


func _run() -> void:
	_medida()
	var so := OS.get_environment("SO")  # monstros, trajes ou capa: só essa parte
	for k in TIPOS if so in ["", "monstros"] else []:
		await _par(k)
	if RenderingServer.get_rendering_device() != null:
		if so in ["", "trajes"]:
			await _trajes()
		if so in ["", "capa"]:
			await _pano()
	else:
		print("  (sem placa de vídeo: a capa não foi conferida)")
	Vista.foco = INF
	print("LONGE OK" if falhas == 0 else "LONGE FALHOU: %d" % falhas)
	get_tree().quit(0 if falhas == 0 else 1)


func _medida() -> void:
	var no := Node3D.new()
	add_child(no)
	Vista.foco = 18.0
	var antes := 0.0
	var sobe := true
	var degrau := 0.0
	for i in 500:
		no.position.z = -i * 0.1
		var v := Vista.longe(no)
		sobe = sobe and v >= antes
		degrau = maxf(degrau, v - antes)
		if is_equal_approx(i * 0.1, 18.0 + Vista.LONGE_DE):
			check(v == 0.0, "até %.0f m atrás do jogador tudo se mexe por inteiro" % Vista.LONGE_DE)
		antes = v
	check(sobe and antes == 1.0 and degrau < 0.02, "a troca sobe aos poucos, sem degrau (maior: %.3f em 10 cm)" % degrau)
	Vista.foco = INF
	check(Vista.longe(no) == 0.0, "cena, modo foto e lobby: por inteiro")
	no.free()


func _par(k: String) -> void:
	seed(5)
	var perto := InimigoTripo.criar(self, k, 1.0, 0.45)
	var longe := InimigoTripo.criar(self, k, 1.0, 0.45)
	perto.position = Vector3(-1, 0, -15)
	longe.position = Vector3(1, 0, -45)
	Vista.foco = 18.0
	for m in [perto, longe]:
		m._gesto_t = 99.0
		if m._ap != null:
			m._ap.seek(0.0, true)
	await get_tree().process_frame
	await get_tree().process_frame
	var ap := perto._ap as AnimationPlayer
	check(perto._cada == 1 and longe._cada == 3, "%s: perto por inteiro, longe em menos quadros" % k)
	var dif: float = perto._t - longe._t  # cada um nasce numa hora própria
	var atraso := 0.0
	var mexeu := 0
	var quadros := 0
	var quieto := 0
	var quietos := 0
	for passo in [["andar", 60], ["parado", 30], ["andar", 30], ["atacar", 40], ["dano", 40]]:
		for m in [perto, longe]:
			m.acao(passo[0])
		for i in passo[1]:
			var era: float = longe._t
			await get_tree().process_frame
			# os dois andam a mesma coisa no mundo (o ritmo da passada vem daí)
			perto.position.x += 0.03 if passo[0] == "andar" else 0.0
			longe.position.x += 0.03 if passo[0] == "andar" else 0.0
			if passo[0] == "atacar" and i > 2 and i < 15 or passo[0] == "dano" and i > 2 and i < 8:
				if longe._t == era:
					check(false, "%s: '%s' pulou quadro longe da câmera" % [k, passo[0]])
			elif passo[0] == "andar":
				quadros += 1
				mexeu += 1 if longe._t != era else 0
			elif passo[0] == "parado":
				quietos += 1
				quieto += 1 if longe._t != era else 0
			atraso = maxf(atraso, absf(perto._t - longe._t - dif))
			if ap != null and ap.current_animation == longe._ap.current_animation and passo[0] in ["atacar", "dano"] and ap.current_animation == passo[0]:
				var d := absf(ap.current_animation_position - longe._ap.current_animation_position)
				if d > 0.04:
					check(false, "%s: '%s' fora do tempo em %.3f s" % [k, passo[0], d])
	check(atraso <= Vista.ESPERA_MAX, "%s: o de longe nunca fica mais de %.0f ms atrás (%.0f)" % [k, Vista.ESPERA_MAX * 1000, atraso * 1000])
	check(mexeu < quadros * 0.6, "%s: andando, mexeu os ossos em %d de %d quadros" % [k, mexeu, quadros])
	check(quieto < quietos * 0.4, "%s: parado, em %d de %d" % [k, quieto, quietos])
	check(longe.morrer() == perto.morrer(), "%s: a morte dura o mesmo" % k)
	for i in 10:
		var era: float = longe._morte_t
		await get_tree().process_frame
		if longe._morte_t == era:
			check(false, "%s: a queda pulou quadro" % k)
	perto.free()
	longe.free()


## O mesmo jogador faz duas vezes a mesma corrida com voltas e paradas: com a câmera sempre perto, e com ela indo embora até
## além de CapaViva.LONGE e voltando. De longe um quadro
## leva o movimento de dois, então o salto conta por quadro de jogo; a volta depois de parado conta inteira.
func _trajes() -> void:
	RenderingServer.render_loop_enabled = false  # a conta é do processador: não precisa desenhar
	for traje in ["mitico", "feiticeiro"]:
		var p := await _corrida(false, traje)
		var v := await _corrida(true, traje)
		print("  traje %s: maior salto por quadro, perto %.3f m, indo e voltando %.3f m; quadros com conta %d e %d" % [traje, p[0], v[0], p[1], v[1]])
		check(v[1] < p[1] * 0.85, "%s: o tecido de longe faz menos contas" % traje)
		check(v[0] < p[0] * 1.5, "%s: e não dá pulo" % traje)
	RenderingServer.render_loop_enabled = true


func _pano() -> void:
	var perto := await _corrida(false)
	var vai := await _corrida(true)
	print("  pano: maior salto por quadro, perto %.3f m, indo e voltando %.3f m, ao voltar a andar %.3f m; quadros com conta %d e %d" % [perto[0], vai[0], vai[3], perto[1], vai[1]])
	check(vai[1] < perto[1] * 0.8, "a capa de longe faz menos contas")
	check(vai[2] <= 2, "além de %.0f m ela para" % CapaViva.LONGE)
	check(vai[0] < perto[0] * 1.5, "a capa não dá pulo ao se afastar")
	check(vai[3] < perto[0] * 2.0, "nem quando volta a andar")


## [maior salto num quadro (m), quadros em que o pano andou, quantos deles além de LONGE, salto ao voltar a andar (m)]
func _corrida(ida: bool, traje := "") -> Array:
	var raiz := CharacterBody3D.new()
	add_child(raiz)
	var visual := Node3D.new()
	raiz.add_child(visual)
	var m := VJ.montar(visual, VJ.normalizar({"sexo": "m", "cabelo": "cabelo_03", "cor": "castanho", "pele": "pele2"}), 1.85)
	Corpo.montar(m, raiz, Equipamento.punho(m))
	var capa: MeshInstance3D
	if traje == "":
		Equipamento.capa(m, "capa_vinho")
		capa = m.find_children("Capa", "MeshInstance3D", true, false)[0]
		capa._fase = Vector2.ZERO
	else:
		Equipamento.armadura(m, traje)
		capa = m.find_children("*", "MeshInstance3D", true, false).filter(func(x): return x.get_script() == PanoVivo and x.is_processing())[0]
	Vista.foco = 18.0
	var antes := PackedVector3Array()
	var r := [0.0, 0, 0, 0.0]
	var parado := 0
	for q in 420:
		# 7 s: 1 s perto, vai até 55 m, fica 1 s, volta
		var s := q / 60.0
		var d := 18.0 + (37.0 * (smoothstep(1.0, 3.0, s) - smoothstep(4.0, 6.0, s)) if ida else 0.0)
		raiz.position += Vector3(sin(s * 0.8), 0, cos(s * 0.8)) * -(5.0 if fmod(s, 1.6) < 1.0 else 0.0) / 60.0
		visual.rotation.y = s * 0.8
		cam.position = raiz.position + Vector3(0, 0.8, 0.6).normalized() * d
		cam.look_at(raiz.position)
		await get_tree().process_frame
		if traje == "":
			await RenderingServer.frame_post_draw
		var p := _pontos(capa)
		if q > 30:
			var maior := 0.0
			for k in p.size():
				maior = maxf(maior, p[k].distance_to(antes[k]))
			if parado > 5:
				r[3] = maxf(r[3], maior)
			else:
				r[0] = maxf(r[0], maior / (parado + 1))
			parado = 0 if maior > 0.0 else parado + 1
			r[1] += 1 if maior > 0.0 else 0
			r[2] += 1 if d > CapaViva.LONGE + 1.0 and maior > 0.0 else 0
		antes = p
	raiz.free()
	return r


func _pontos(capa: MeshInstance3D) -> PackedVector3Array:
	if capa.get_script() == PanoVivo:
		var de_agora := PackedVector3Array()
		for g in capa._grades:
			de_agora.append_array(g["desvio"])
		return de_agora
	var b := RenderingServer.get_rendering_device().texture_get_data(capa._gpu["pos"], 0).to_float32_array()
	var r := PackedVector3Array()
	for k in range(0, b.size(), 4 * 97):  # um ponto em cada 97 chega
		r.append(Vector3(b[k], b[k + 1], b[k + 2]))
	return r
