## Moradores da vila: gente comum que anda entre a fogueira, as bancas e as tendas durante o dia,
## para um pouco, conversa com quem passa perto e se recolhe ao entardecer.
## Tudo sai da hora do dia (que o coop já sincroniza) e da semente do mundo, então cada jogador vê
## os moradores no mesmo lugar sem mandar nada pela rede.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")

const VELOCIDADE := 1.5
const PARADA := Vector2(4.0, 9.0)
const RAIO_FALA := 5.5
## Fração do dia em que todos já foram para casa.
const RECOLHER := 0.9

const GENTE := [
	["Tia Odete", "adventurer", 1.6, Color(0.95, 0.85, 0.8)],
	["Bento Cardo", "criminal-masculine", 1.8, Color(0.8, 0.85, 0.7)],
	["Lia Funda", "skater-feminine", 1.65, Color(0.85, 0.8, 0.95)],
	["Zeca Lenha", "skater-masculine", 1.85, Color(0.95, 0.8, 0.6)],
	["Rosa Sal", "cyborg-feminine", 1.7, Color(0.95, 0.92, 0.85)],
	["Joca", "adventurer", 1.25, Color(0.9, 0.95, 0.8)],
]

const FALAS := {
	"manha": ["Bom dia! A névoa baixou um pouco hoje.", "Cedo assim e o Ivo já bate o malho.", "Dormi ouvindo o sino. Dá coragem.", "Vai sair? Volte antes do escuro."],
	"tarde": ["Precisamos de mais madeira pra muralha.", "Os vigias dizem que vem mais gente da névoa esta noite.", "Ouvi que a Nena faz couraça boa com couro de Bruto.", "O pão de hoje saiu queimado. Culpa da brasa.", "Já viu as Salinas? Brilham até doer os olhos."],
	"fim": ["O sol já cai. Vou fechar a janela.", "Mais uma noite... segure o portão por nós.", "Escuta o vento. Eles estão vindo.", "Acenda as torres antes da névoa subir."],
	"colosso": ["A terra tremeu ontem. É um colosso?", "Dizem que o colosso desta noite é maior que a muralha.", "Se o portão cair, eu me escondo no poço."],
	"portao": ["Um portão caiu! Ainda bem que o Ivo sabe brigar.", "Quem vai consertar aquele portão?"],
}

var main
var pontos: Array[Vector3] = []
var gente: Array = []  # [{no, nome, casa, rota, fala_cd, balao, balao_t}]


func montar() -> void:
	for g in gente:
		if is_instance_valid(g["no"]):
			g["no"].queue_free()
	gente.clear()
	pontos.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 7771
	var tentativas := 0
	while pontos.size() < 12 and tentativas < 400:
		tentativas += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, main.MURO_RAIO - 4.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if main._livre(p, 2.2) and _longe_dos_pontos(p, 3.5):
			pontos.append(p)
	if pontos.size() < 3:
		return
	for i in GENTE.size():
		var d: Array = GENTE[i]
		var no := Node3D.new()
		no.name = "Morador_%d" % i
		main.add_child(no)
		var modelo := Modelos.personagem(no, "character-medium", String(d[1]), float(d[2]), d[3])
		var placa := Util.sign_label(no, String(d[0]), Vector3(0, float(d[2]) + 0.35, 0))
		placa.pixel_size = 0.006
		placa.modulate = Color(0.95, 0.92, 0.85, 0.75)
		var balao := Util.sign_label(no, "", Vector3(0, float(d[2]) + 0.8, 0))
		balao.pixel_size = 0.011
		balao.font_size = 40
		balao.outline_size = 14
		balao.outline_modulate = Color(0.18, 0.1, 0.06)
		balao.modulate = Color(1.0, 0.95, 0.82)
		balao.no_depth_test = true
		balao.visible = false
		# rota do dia: uma sequência de pontos sorteada só desta pessoa
		var rota: Array = []
		var r2 := RandomNumberGenerator.new()
		r2.seed = int(main.semente) * 31 + i * 977
		for k in 40:
			rota.append([r2.randi() % pontos.size(), r2.randf_range(PARADA.x, PARADA.y)])
		var casa: Vector3 = pontos[r2.randi() % pontos.size()]
		gente.append({"no": no, "modelo": modelo, "nome": String(d[0]), "casa": casa, "rota": rota, "fala_cd": rng.randf_range(2.0, 6.0), "balao": balao, "balao_t": 0.0, "anim": ""})
		no.global_position = casa


func _longe_dos_pontos(p: Vector3, d: float) -> bool:
	for q in pontos:
		if Util.flat_dist(p, q) < d:
			return false
	return true


## Fração do dia (0 de manhã, 1 no anoitecer); -1 à noite ou fora da temporada.
func hora() -> float:
	if main == null or main.is_night or main.state != "playing":
		return -1.0
	if main.preparo:
		return 0.35
	var dur: float = main.duracao_dia()
	return clampf(1.0 - float(main.phase_left) / maxf(dur, 1.0), 0.0, 1.0)


## Onde a pessoa está e se está andando, só pelo tempo do dia (igual em todos os jogadores).
func onde(g: Dictionary, t_dia: float) -> Array:
	var pos: Vector3 = g["casa"]
	var t := 0.0
	for passo in g["rota"]:
		var alvo: Vector3 = pontos[int(passo[0])]
		var anda := Util.flat_dist(pos, alvo) / VELOCIDADE
		if t_dia < t + anda:
			var f := (t_dia - t) / maxf(anda, 0.01)
			return [pos.lerp(alvo, f), true, (alvo - pos).normalized()]
		t += anda
		pos = alvo
		if t_dia < t + float(passo[1]):
			return [pos, false, Vector3.ZERO]
		t += float(passo[1])
	return [pos, false, Vector3.ZERO]


func _process(delta: float) -> void:
	if gente.is_empty():
		return
	var h := hora()
	var dur: float = main.duracao_dia() if main != null else 240.0
	for g in gente:
		var no: Node3D = g["no"]
		if not is_instance_valid(no):
			continue
		if h < 0.0 or (main.masmorra != null and main.player != null and main.masmorra.dentro(main.player.global_position)):
			no.visible = false
			continue
		no.visible = true
		var andando := false
		var dir := Vector3.ZERO
		var pos: Vector3
		if h >= RECOLHER - 0.06:
			# entardecer: vai para casa e some lá dentro
			var de: Array = onde(g, (RECOLHER - 0.06) * dur)
			var f := clampf((h - (RECOLHER - 0.06)) / 0.06, 0.0, 1.0)
			pos = Vector3(de[0]).lerp(g["casa"], f)
			andando = f < 1.0
			dir = (Vector3(g["casa"]) - Vector3(de[0])).normalized()
			if h >= RECOLHER:
				no.visible = false
				continue
		else:
			var r: Array = onde(g, h * dur)
			pos = r[0]
			andando = r[1]
			dir = r[2]
		no.global_position = no.global_position.lerp(pos, clampf(delta * 8.0, 0.0, 1.0)) if no.global_position.distance_to(pos) < 3.0 else pos
		if andando and dir.length() > 0.1:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(dir), 8.0 * delta)
		var anim := "run" if andando else "idle"
		if anim != g["anim"]:
			g["anim"] = anim
			Modelos.tocar(g["modelo"], anim)
			var ap := (g["modelo"] as Node).get_node_or_null("Anim") as AnimationPlayer
			if ap != null:
				ap.speed_scale = 0.6 if andando else 1.0
		_falar(g, h, delta)


func _falar(g: Dictionary, h: float, delta: float) -> void:
	var balao: Label3D = g["balao"]
	if g["balao_t"] > 0.0:
		g["balao_t"] -= delta
		if g["balao_t"] <= 0.0:
			balao.visible = false
	g["fala_cd"] -= delta
	if g["fala_cd"] > 0.0 or main.player == null:
		return
	if Util.flat_dist(main.player.global_position, g["no"].global_position) > RAIO_FALA:
		return
	# uma fala por vez: com vários moradores juntos na praça os balões se encavalavam
	for outro in gente:
		if outro != g and outro["balao_t"] > 0.0:
			g["fala_cd"] = randf_range(2.0, 5.0)
			return
	g["fala_cd"] = randf_range(14.0, 24.0)
	balao.text = fala(h)
	balao.visible = true
	g["balao_t"] = 4.5


## Uma fala que combina com a hora e com o que está acontecendo na vila.
func fala(h: float) -> String:
	var grupo := "tarde"
	if h < 0.25:
		grupo = "manha"
	elif h > 0.7:
		grupo = "fim"
	if main.defesa != null and main.defesa.portao_caido() and randf() < 0.7:
		grupo = "portao"
	elif main.chefe_da_noite(int(main.day)) != "" and randf() < 0.5:
		grupo = "colosso"
	var l: Array = FALAS[grupo]
	return String(l[randi() % l.size()])
