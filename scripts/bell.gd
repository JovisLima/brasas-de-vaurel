## Sino-Brasa: o coração da vila. Se a vida dele chegar a zero, a partida acaba.
extends StaticBody3D

signal destroyed

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const BarraMundo = preload("res://scripts/barra_mundo.gd")
const VfxCamadas = preload("res://scripts/vfx_camadas.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const RACHADO := preload("res://scripts/vfx/sino_rachado.gdshader")
## Um modelo do Tripo por nível (assets/modelos/tripo/vil_sino_n1..n3.glb), com a altura em metros.
const ALTURA_NIVEL := [5.0, 5.4, 5.8]

var max_health := 600.0
var health := 600.0
var hit_radius := 4.4
## Alcance do F: do pé da base (raio 4,5) até o alto dela. Menor que o raio de golpe, para não
## roubar a vez da forja e do Ivo, que ficam perto.
var raio_interacao := 3.2
var body_mesh: MeshInstance3D
var base_color := Color(0.9, 0.48, 0.16)
var glow: OmniLight3D
var level := 1
var pulse_cd := 0.0
var level_label: Label3D
var modelo: Node3D
## Peças que mostram o nível do sino (braseiros, estandartes, coroa de brasa).
var enfeites: Node3D
var _nivel_visual := 1
var _barra: Node3D
var _refeito := false  # o reforjo já foi mostrado
## O bronze separado da armação, só enquanto balança (ver badalar).
var _eixo: Node3D
var _balanco: Tween
var _malha_inteira: Mesh

const PULSE_INTERVAL := 3.0
const OLHAR := 0.1  # sem ninguém ao alcance, procura de novo depois disto (não a cada passo)
const PULSE_RADIUS := 8.5
## Base do sino (vil_praca do Tripo): diâmetro, altura do degrau de cima e raio do alto plano.
const BASE_DIAMETRO := 9.0
const BASE_ALTURA := 0.95
const BASE_TOPO_RAIO := 3.0
## (nomes antigos, usados por outros scripts)
const PATAMAR_RAIO := 4.5
const PATAMAR_ALTURA := BASE_ALTURA
## Onde o modelo do sino se apoia (no alto do patamar).
var suporte: Node3D
const PULSE_DAMAGE := 20.0


func _ready() -> void:
	add_to_group("village")
	# barra de vida 3D em cima do sino (só aparece quando ele está ferido)
	_barra = BarraMundo.criar(self, BASE_ALTURA + ALTURA_NIVEL[0] + 1.6, 3.2, Color(1.0, 0.62, 0.2))
	# base do sino do Tripo (vil_praca.glb: dois degraus de laje com o sol de brasa no meio). Dá para subir:
	# a colisão é um tronco de cone baixo (rampa suave por cima dos degraus), e o sino fica direto no alto
	var base := Tripo.objeto(self, "vil_praca", Vector3(BASE_DIAMETRO, 0, BASE_DIAMETRO))
	# as lajes laranja rachadas chamavam mais atenção que o próprio sino: um tom de pedra mais calmo
	for mi in base.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).material_override as StandardMaterial3D
		if m != null:
			m = m.duplicate()
			m.albedo_color = m.albedo_color * Color(0.8, 0.74, 0.72)
			(mi as MeshInstance3D).material_override = m
	var rampa := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector3(cos(a) * BASE_DIAMETRO * 0.5, 0.0, sin(a) * BASE_DIAMETRO * 0.5))
		pts.append(Vector3(cos(a) * BASE_TOPO_RAIO, BASE_ALTURA, sin(a) * BASE_TOPO_RAIO))
	rampa.points = pts
	Util.collider(self, rampa)
	# o sino (armação e bronze): só ele segura quem chega perto
	var corpo := CylinderShape3D.new()
	corpo.radius = 1.7
	corpo.height = 5.0
	Util.collider(self, corpo, Vector3(0, BASE_ALTURA + 2.5, 0))
	suporte = Node3D.new()
	suporte.position = Vector3(0, BASE_ALTURA - 0.04, 0)
	add_child(suporte)

	_montar_modelo()
	enfeites = Node3D.new()
	add_child(enfeites)

	glow = OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.25)
	glow.omni_range = 14.0
	glow.light_energy = 2.2
	glow.position = Vector3(0, PATAMAR_ALTURA + 2.0, 1.2)
	add_child(glow)
	Iluminacao.fogo(glow, true)
	level_label = Util.sign_label(self, "", Vector3(0, PATAMAR_ALTURA + 6.4, 0))
	Fx.embers(self, Vector3(0, PATAMAR_ALTURA + 1.2, 0), 1.2, 18)
	_refresh_label()


## Com o cenário pronto: na sombra da luz do Sino ficam só ele e quem anda (o alcance é o do Sino reforjado).
func sombra_da_luz(cenario: Node) -> void:
	Iluminacao.so_quem_se_mexe(glow, cenario, 18.0, suporte)


## Parte da vida máxima que cada golpe de colosso tira do Sino (nos jogadores o dano do colosso é o normal).
const DANO_COLOSSO := 0.2


func take_damage(amount: float, _from: Node3D = null) -> void:
	if health <= 0.0:
		return
	if _from != null and is_instance_valid(_from) and _from.get("is_colossus") == true:
		amount = max_health * DANO_COLOSSO
	elif int(get_meta("dobre_ate", 0)) > Time.get_ticks_msec():
		amount *= 0.7
	health = maxf(health - amount, 0.0)
	mostrar_golpe(_from, amount)
	glow.light_energy = 0.6 + 1.6 * health / max_health
	if health <= 0.0:
		destroyed.emit()


## O bronze levou um golpe de `de` (null no convidado, que só vê a vida cair). `quanto`: o dano, para o tamanho.
func mostrar_golpe(de = null, quanto: float = 20.0) -> void:
	piscar()
	if not Obra.em_jogo(get_parent()):
		return
	var onde: Vector3 = (de as Node3D).global_position if de != null and is_instance_valid(de) else Vector3.INF
	Obra.apanha_sino(get_parent(), self, onde, 0.7 + quanto / 60.0)


## Onde está o bronze, em metros acima do pé do sino: [boca, alto].
func _bronze() -> Array:
	var b: Array = BRONZE[clampi(level, 1, BRONZE.size()) - 1]
	return [BASE_ALTURA + float(b[0]), BASE_ALTURA + float(b[1])]


func mostrar_cura() -> void:
	if Obra.em_jogo(get_parent()):
		Obra.cura_sino(get_parent(), global_position, _bronze()[0], _bronze()[1])


## A bênção da noite foi escolhida (main.receber_bencao; no convidado, pela foto).
func mostrar_bencao() -> void:
	if Obra.em_jogo(get_parent()):
		Obra.bencao(get_parent(), global_position, BASE_ALTURA + float(ALTURA_NIVEL[clampi(level, 1, ALTURA_NIVEL.size()) - 1]))


func heal(amount: float) -> void:
	# a bênção Sino Vivo cura um fio por quadro: isso não se mostra
	if amount >= 40.0 and health < max_health * 0.97:
		mostrar_cura()
	health = minf(max_health, health + amount)
	glow.light_energy = 0.6 + 1.6 * health / max_health


func _refresh_label() -> void:
	var forged := "  ·  reforjado" if Game.fragments >= 4 else ""
	level_label.text = "Sino-Brasa  nível %d%s  (F)" % [level, forged]


## A vida máxima: a do nível, com o Sino Frágil (ou o Sino Trincado do Desafio), o reforjo e a Sentinela da Arena.
## Tudo o que muda a vida do sino passa por aqui, para um bônus não apagar o outro.
func vida_maxima() -> float:
	var v := float(Game.BELL_LEVELS[level - 1]["vida"])
	var m = Game.main_ref
	var desafio = m.get("desafio") if m != null and is_instance_valid(m) else null
	if desafio != null and desafio.ativo:
		if desafio.tem("sino_trincado"):
			v *= 0.5
	elif Save.mod_active("sino_fragil"):
		v *= 0.5
	if Game.fragments >= 4:
		v += REFORJO
	if Game.unlocks.has("arena:sino"):
		v *= SENTINELA
	return v


const REFORJO := 400.0
const SENTINELA := 1.25


## Com os 4 fragmentos o sino é reforjado: mais vida e uma luz mais forte.
func reforge() -> void:
	max_health = vida_maxima()
	health = max_health
	glow.light_energy = 3.2
	glow.omni_range = 18.0
	_refresh_label()
	_brilho_reforjado()
	_mostrar_reforjo()


## Sobe o sino de nível, se houver material. Retorna true se deu certo.
## `custo`: o custo já ajustado ao número de jogadores (main.custo_vila); vazio = o da tabela.
func upgrade(custo: Dictionary = {}) -> bool:
	if level >= Game.BELL_LEVELS.size():
		return false
	var next: Dictionary = Game.BELL_LEVELS[level]
	if not Game.pay_cost(custo if not custo.is_empty() else next["custo"]):
		return false
	level += 1
	max_health = vida_maxima()
	health = max_health
	glow.light_energy = 2.2 if Game.fragments < 4 else 3.2
	_refresh_label()
	mostrar_nivel()
	var tw := create_tween()
	var esc: Vector3 = modelo.scale
	tw.tween_property(modelo, "scale", esc * 1.06, 0.15)
	tw.tween_property(modelo, "scale", esc, 0.25)
	return true


## Cada nível do sino tem o seu modelo do Tripo: nível 1 é o sino velho de bronze na armação de
## madeira, nível 2 o sino de cobre sobre pedra, nível 3 a armação de pedra com coroa e anel de brasa.
## O reforjado (4 fragmentos) acende o metal do sino com brilho de brasa.
func mostrar_nivel() -> void:
	_nivel_visual = level
	if modelo == null or int(modelo.get_meta("nivel", 0)) != level:
		var subiu := modelo != null and int(modelo.get_meta("nivel", 0)) < level
		_montar_modelo()
		if subiu and Obra.em_jogo(get_parent()):
			Obra.nivel_sino(get_parent(), global_position, _bronze()[0], _bronze()[1])
	_brilho_reforjado()
	_mostrar_reforjo()


## Os quatro fragmentos se juntam no bronze: uma vez só, e não ao retomar uma partida em que isso já aconteceu.
func _mostrar_reforjo() -> void:
	if _refeito or Game.fragments < 4:
		return
	_refeito = true
	if Obra.em_jogo(get_parent()):
		Obra.nivel_sino(get_parent(), global_position, _bronze()[0], _bronze()[1], true)


func _montar_modelo() -> void:
	_parar_balanco()
	if modelo != null:
		modelo.queue_free()
	var n := clampi(level, 1, ALTURA_NIVEL.size())
	# a frente do sino fica virada para a câmera (+Z)
	modelo = Tripo.objeto(suporte, "vil_sino_n%d" % n, Vector3(0, ALTURA_NIVEL[n - 1], 0))
	modelo.set_meta("nivel", level)
	modelo.set_meta("arquivo", "vil_sino_n%d" % n)
	body_mesh = Modelos.malha(modelo)
	_mat_racha = null
	_rachar(_quanto)


# ---------------------------------------------------------------- rachaduras

## Abaixo de cada fração da vida o bronze racha mais um tanto (de 0 a 1). Consertado, com uma folga, a rachadura se fecha.
const RACHAS := [[0.7, 0.3], [0.4, 0.52], [0.2, 0.74]]
const FOLGA_RACHA := 0.06
## Raio (m) até onde a malha é bronze e não armação, por nível (ver _e_bronze).
const RAIO_BRONZE := [1.12, 9.0, 1.1]
var _racha := 0       # quantas rachaduras há (0 a 3)
var _quanto := 0.0    # o que está desenhado
var _luz_racha := 1.0
var _mat_racha: ShaderMaterial
var _tw_racha: Tween
var _olhar_racha := 0.0


## Em cada computador, pela vida que ele vê: o convidado racha junto, sem mensagem a mais.
func _process(delta: float) -> void:
	_olhar_racha -= delta
	if _olhar_racha > 0.0 or health <= 0.0:
		return
	_olhar_racha = 0.15
	var f := health / maxf(max_health, 1.0)
	var alvo := 0
	for i in RACHAS.size():
		if f < float(RACHAS[i][0]) + (FOLGA_RACHA if _racha > i else 0.0):
			alvo = i + 1
	if alvo == _racha:
		return
	var piorou := alvo > _racha
	_racha = alvo
	var ate: float = RACHAS[alvo - 1][1] if alvo > 0 else 0.0
	if not Obra.em_jogo(get_parent()):  # a partida salva já veio com ele rachado
		_rachar(ate)
		return
	_abrir_racha(ate, 0.35 if piorou else 1.2)
	if piorou:
		Fx.play_em("sentinela_laje", global_position, 2.0, 0.05, 1.15)
		Fx.play_em("el_sino", global_position, 0.0, 0.05, 0.7)
		Obra.racha_sino(get_parent(), global_position, _bronze()[0], _bronze()[1], 0.6 + 0.2 * alvo)
		if alvo >= 2 and get_parent().get("queda") != null:
			get_parent().queda.adiantar()


func _abrir_racha(ate: float, dur: float) -> void:
	if _tw_racha != null:
		_tw_racha.kill()
	_tw_racha = create_tween()
	_tw_racha.tween_method(_rachar, _quanto, ate, dur).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)


## Desenha o bronze rachado até `quanto`. O passe entra logo depois do material do sino, e não no fim: os seguintes são o fosco
## e a neve, que a arte_fosca troca por conta própria.
func _rachar(quanto: float) -> void:
	_quanto = quanto
	var base := body_mesh.material_override if body_mesh != null else null
	if base == null:
		return
	if quanto <= 0.0:
		if _mat_racha != null and base.next_pass == _mat_racha:
			base.next_pass = _mat_racha.next_pass
		_mat_racha = null
		return
	if _mat_racha == null:
		var n := clampi(level, 1, ALTURA_NIVEL.size())
		_mat_racha = ShaderMaterial.new()
		_mat_racha.shader = RACHADO
		_mat_racha.set_shader_parameter("no_sino", Projection(suporte.global_transform.affine_inverse() * body_mesh.global_transform))
		_mat_racha.set_shader_parameter("bronze", Vector4(BRONZE[n - 1][0], BRONZE[n - 1][1], EIXO_Z[n - 1], RAIO_BRONZE[n - 1]))
		_mat_racha.next_pass = base.next_pass
		base.next_pass = _mat_racha
	_mat_racha.set_shader_parameter("quanto", quanto)
	_mat_racha.set_shader_parameter("luz", _luz_racha)


## A quebra (queda_sino.gd): o estalo `n` (1 a 3) rasga o bronze mais um pedaço e a brasa de dentro vaza mais forte.
func estalar(n: int) -> void:
	_racha = RACHAS.size()
	_luz_racha = 0.9 + 0.7 * n
	_abrir_racha(maxf(_quanto, [0.62, 0.82, 1.0][n - 1]), 0.4)
	Fx.play("sentinela_laje", -1.0 + 2.0 * n, 0.04, 1.2 - 0.12 * n)
	Fx.play("el_sino", 1.0 + n, 0.0, 0.8 - 0.1 * n)
	Fx.shake(0.22 + 0.16 * n)
	piscar(COR_BADALADA, 0.12 + 0.05 * n, 0.22)
	glow.light_energy = 1.2 + 0.9 * n
	Obra.racha_sino(get_parent(), global_position, _bronze()[0], _bronze()[1], 0.7 + 0.3 * n)


## O instante de silêncio antes do estouro: a luz se recolhe e volta toda para dentro do bronze.
func prender_a_luz(dur: float) -> void:
	Fx.play("carga", 2.0, 0.0, 0.6)
	var tw := create_tween()
	tw.tween_property(glow, "light_energy", 0.3, dur * 0.4)
	tw.tween_property(glow, "light_energy", 7.0, dur * 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	var luz := create_tween()
	luz.tween_method(func(v: float) -> void:
		_luz_racha = v
		if _mat_racha != null:
			_mat_racha.set_shader_parameter("luz", v), _luz_racha, 5.0, dur).set_ease(Tween.EASE_IN)
	Obra.prende_sino(get_parent(), global_position, _bronze()[0], _bronze()[1], dur)


## Nome e barra de vida saem da frente da câmera.
func sem_placa() -> void:
	level_label.visible = false
	if _barra != null:  # sem tela não há barra
		_barra.process_mode = Node.PROCESS_MODE_DISABLED
		_barra.visible = false


func sumir_luz() -> void:
	for n in find_children("*", "CPUParticles3D", true, false):
		n.visible = false
	create_tween().tween_property(glow, "light_energy", 0.0, 0.5)


## A malha volta a ser uma só, sem o vaivém da badalada, para se partir.
func soltar_bronze() -> void:
	_parar_balanco()


# ---------------------------------------------------------------- badalada

## Por nível: quantos graus o bronze balança e a altura do eixo no modelo (no nível 2 ele fica apoiado nos pilares).
const BALANCO := [[23.0, 4.0], [4.0, 2.15], [22.0, 4.1]]
## O bronze não fica bem no meio do modelo: o z do eixo dele, por nível, medido em fatias de cada malha.
const EIXO_Z := [-0.24, 0.0, -0.08]
const VAIVEM_S := 2.2
const BALANCO_S := 7.0
## Quando o badalo bate: na ponta do primeiro balanço, e outra vez, mais fraco, na ponta seguinte.
const BATIDA_S := VAIVEM_S * 0.25
const COR_BADALADA := Color(1.0, 0.66, 0.3)
## Por nível: onde começa a boca e onde acaba a coroa do bronze, em metros no modelo (os mesmos cortes de _e_bronze).
const BRONZE := [[1.0, 3.92], [2.16, 5.3], [0.98, 4.05]]
## Nível -> [malha da armação, malha do bronze].
static var _partes := {}


## O Sino-Brasa toca: o bronze balança, o som corre a vila e uma onda de brasa sai dele. Só visual e som.
func badalar() -> void:
	_balancar()
	VfxCamadas.depois(self, BATIDA_S, _soar.bind(1.0))
	VfxCamadas.depois(self, BATIDA_S + VAIVEM_S * 0.5, _soar.bind(0.4))


func _soar(forca: float) -> void:
	Fx.play("sino", lerpf(-14.0, 5.0, forca), 0.0, 0.82)
	Fx.shake(0.32 * forca)
	piscar(COR_BADALADA, 0.3 * forca, 0.9)
	Obra.badalada(get_parent(), global_position, _bronze()[0], _bronze()[1], forca)


func _balancar() -> void:
	if DisplayServer.get_name() == "headless" or modelo == null:
		return
	_parar_balanco()
	var n := clampi(level, 1, ALTURA_NIVEL.size())
	var no_suporte := suporte.global_transform.affine_inverse() * body_mesh.global_transform
	if not _partes.has(n):
		_partes[n] = _separar(body_mesh.mesh, no_suporte, n)
	_malha_inteira = body_mesh.mesh
	body_mesh.mesh = _partes[n][0]
	_eixo = Node3D.new()
	_eixo.position = Vector3(0, BALANCO[n - 1][1], EIXO_Z[n - 1])
	suporte.add_child(_eixo)
	var bronze := MeshInstance3D.new()
	bronze.mesh = _partes[n][1]
	bronze.material_override = body_mesh.material_override  # o mesmo: piscar e reforjar valem para os dois
	bronze.layers = body_mesh.layers
	_eixo.add_child(bronze)
	bronze.transform = _eixo.transform.affine_inverse() * no_suporte
	var graus: float = BALANCO[n - 1][0]
	_balanco = create_tween()
	_balanco.tween_method(func(t: float) -> void:
		var forca := exp(-t / 2.6) * smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(BALANCO_S * 0.75, BALANCO_S, t))
		_eixo.rotation.x = deg_to_rad(graus) * sin(TAU * t / VAIVEM_S) * forca, 0.0, BALANCO_S, BALANCO_S)
	_balanco.tween_callback(_parar_balanco)


func _parar_balanco() -> void:
	if _balanco != null:
		_balanco.kill()
		_balanco = null
	if _eixo != null:
		_eixo.queue_free()
		_eixo = null
		body_mesh.mesh = _malha_inteira


## O modelo é uma malha só (armação, panos e bronze): reparte os triângulos pelo lugar de cada um.
static func _separar(malha: Mesh, no_suporte: Transform3D, n: int) -> Array:
	var armacao := ArrayMesh.new()
	var bronze := ArrayMesh.new()
	for sup in malha.get_surface_count():
		var dados := malha.surface_get_arrays(sup)
		var pontos: PackedVector3Array = no_suporte * (dados[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var indices: PackedInt32Array = dados[Mesh.ARRAY_INDEX]
		var de_bronze := PackedByteArray()
		de_bronze.resize(pontos.size())
		for i in pontos.size():
			de_bronze[i] = int(_e_bronze(n, pontos[i]))
		var fora := PackedInt32Array()
		var dentro := PackedInt32Array()
		for i in range(0, indices.size(), 3):
			var a := indices[i]
			var b := indices[i + 1]
			var c := indices[i + 2]
			var alvo := dentro if de_bronze[a] + de_bronze[b] + de_bronze[c] == 3 else fora
			alvo.append(a)
			alvo.append(b)
			alvo.append(c)
		for par in [[armacao, fora], [bronze, dentro]]:
			if (par[1] as PackedInt32Array).is_empty():
				continue
			var d := dados.duplicate()
			d[Mesh.ARRAY_INDEX] = par[1]
			(par[0] as ArrayMesh).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)
	return [armacao, bronze]


## O ponto (em metros, a partir do pé do modelo) é do bronze? Medido em cada modelo do Tripo.
static func _e_bronze(n: int, p: Vector3) -> bool:
	if n == 2:
		return p.y > 2.16
	# o limite fica no meio do vão que separa o bronze da armação e dos panos em cada altura
	var y := p.y
	var raio := Vector2(p.x, p.z - EIXO_Z[n - 1]).length()
	if n == 3:
		return y > 0.98 and y < 4.03 and raio < (1.1 if y < 3.5 else 0.6)
	if y < 1.0 or y > 3.92:
		return false
	if y < 2.15:
		return raio < (0.9 if y < 1.35 else 1.12)
	return raio < (0.775 if y < 3.05 else (0.62 if y < 3.2 else (0.5 if y < 3.3 else 0.4)))


## Altura (m) em que a corrente do sino caído se partiu: dali para cima os elos vêm com lascas da trave que os prendia.
const ELO_PARTIDO := 3.74

## O sino de outra vila, caído e meio enterrado (Ruína do Sino Velho): só o bronze do modelo do nível 1, azinhavrado.
static func caido(pai: Node3D) -> Node3D:
	var inteiro := Tripo.objeto(pai, "vil_sino_n1", Vector3(0, ALTURA_NIVEL[0], 0))
	var malha := Modelos.malha(inteiro)
	var no_pai := pai.global_transform.affine_inverse() * malha.global_transform
	if not _partes.has(1):
		_partes[1] = _separar(malha.mesh, no_pai, 1)
	var sino := Node3D.new()
	pai.add_child(sino)
	var bronze := MeshInstance3D.new()
	var dados := (_partes[1][1] as ArrayMesh).surface_get_arrays(0)
	var pontos: PackedVector3Array = no_pai * (dados[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var indices := PackedInt32Array()
	for i in range(0, (dados[Mesh.ARRAY_INDEX] as PackedInt32Array).size(), 3):
		var tri := (dados[Mesh.ARRAY_INDEX] as PackedInt32Array).slice(i, i + 3)
		if maxf(pontos[tri[0]].y, maxf(pontos[tri[1]].y, pontos[tri[2]].y)) < ELO_PARTIDO:
			indices.append_array(tri)
	dados[Mesh.ARRAY_INDEX] = indices
	var so_ele := SurfaceTool.new()
	so_ele.create_from_arrays(dados)
	so_ele.deindex()
	so_ele.index()  # joga fora os vértices da armação, que esticavam a caixa da peça
	bronze.mesh = so_ele.commit()
	var mat := (malha.material_override if malha.material_override != null else malha.get_active_material(0)).duplicate() as StandardMaterial3D
	mat.albedo_color *= Color(0.8, 0.95, 0.86)
	bronze.material_override = mat
	sino.add_child(bronze)
	bronze.transform = Transform3D(Basis.IDENTITY, Vector3(0, -2.3, -EIXO_Z[0])) * no_pai  # o giro é em volta do meio do bronze
	sino.position = Vector3(0, 0.62, 0)
	sino.rotation = Vector3(0.0, 0.5, 1.82)  # deitado sobre a borda e a coroa, um palmo dentro da terra
	inteiro.queue_free()
	return sino


## Pisca claro ao levar dano (ou ao tocar) e volta ao brilho de sempre (com ou sem o reforjado).
func piscar(cor: Color = Color.WHITE, forca: float = 0.8, dur: float = 0.15) -> void:
	var mat := body_mesh.material_override as StandardMaterial3D
	if mat == null:
		return
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission = cor
	var tw := create_tween()
	tw.tween_property(mat, "emission_energy_multiplier", 0.0, dur).from(forca)
	tw.tween_callback(_brilho_reforjado)


func _brilho_reforjado() -> void:
	var mat := body_mesh.material_override as StandardMaterial3D
	if mat == null:
		return
	if Game.fragments >= 4:
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.55, 0.25)
		mat.emission_texture = mat.albedo_texture
		mat.emission_energy_multiplier = 0.12
	return


func _physics_process(delta: float) -> void:
	if level < 3 or health <= 0.0:
		return
	if not _na_onda.is_empty():
		_onda_passa(delta)
	pulse_cd -= delta
	if pulse_cd > 0.0:
		return
	var targets: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		var d := Util.flat_dist(e.global_position, global_position)
		if d < PULSE_RADIUS:
			targets.append([e, d / PULSE_RADIUS * ONDA_ABRE])
	if targets.is_empty():
		pulse_cd = OLHAR
		return
	pulse_cd = PULSE_INTERVAL
	Obra.pulso(get_parent(), global_position, PULSE_RADIUS)
	if Rede.host():
		Rede.a_todos(&"efeito", ["pulso_sino", global_position, [PULSE_RADIUS]])
	targets.sort_custom(func(a, b): return a[1] < b[1])
	_na_onda = targets
	_onda_t = 0.0
	_onda_passa(delta)


## A onda do pulso queima cada um quando chega nele, do sino para fora, junto com o aro que se vê. Todos no mesmo passo, com
## 100 monstros na praça, eram 100 golpes, números e labaredas de uma vez: uma engasgada de 40 ms a cada pulso.
const ONDA_ABRE := 0.3
var _na_onda: Array = []  # [monstro, s até a onda chegar], do mais perto ao mais longe
var _onda_t := 0.0


func _onda_passa(delta: float) -> void:
	_onda_t += delta
	while not _na_onda.is_empty() and float(_na_onda[0][1]) <= _onda_t:
		var e = _na_onda.pop_front()[0]
		if is_instance_valid(e) and not e.is_queued_for_deletion():
			e.burn(2.0)
			e.take_hit(PULSE_DAMAGE, null, "fogo")
