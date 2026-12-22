## Moradores da vila: gente comum que anda entre a fogueira, as bancas e as tendas durante o dia,
## para um pouco, conversa com quem passa perto e se recolhe ao entardecer.
## Tudo sai da hora do dia (que o coop já sincroniza) e da semente do mundo, então cada jogador vê
## os moradores no mesmo lugar sem mandar nada pela rede.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")

const PARADA := Vector2(4.0, 9.0)
const RAIO_FALA := 5.5
## Fração do dia em que todos já foram para casa.
const RECOLHER := 0.9

## [nome, pele antiga, altura, tinta antiga, arquivo do Tripo, jeito de andar (PERFIS)]
const GENTE := [
	["Tia Odete", "adventurer", 1.6, Color(0.95, 0.85, 0.8), "npc_odete", "idosa"],
	["Bento Cardo", "criminal-masculine", 1.8, Color(0.8, 0.85, 0.7), "npc_bento", "adulto"],
	["Lia Funda", "skater-feminine", 1.65, Color(0.85, 0.8, 0.95), "npc_lia", "sossegada"],
	["Zeca Lenha", "skater-masculine", 1.85, Color(0.95, 0.8, 0.6), "npc_zeca", "firme"],
	["Rosa Sal", "cyborg-feminine", 1.7, Color(0.95, 0.92, 0.85), "npc_rosa", "apressada"],
	["Joca", "adventurer", 1.25, Color(0.9, 0.95, 0.8), "npc_joca", "crianca"],
]

## Jeito de andar: velocidade (m/s), ritmo da animação, quanto tempo fica parado (× PARADA) e,
## para as crianças, a chance de cada trecho ser uma corrida (com a velocidade e o ritmo da corrida).
const PERFIS := {
	"idosa": {"vel": 0.8, "ritmo": 0.7, "pausa": 1.7},
	"sossegada": {"vel": 1.15, "ritmo": 0.85, "pausa": 1.3},
	"adulto": {"vel": 1.4, "ritmo": 1.0, "pausa": 1.0},
	"firme": {"vel": 1.65, "ritmo": 1.15, "pausa": 0.9},
	"apressada": {"vel": 1.9, "ritmo": 1.3, "pausa": 0.6},
	"crianca": {"vel": 1.7, "ritmo": 1.35, "pausa": 0.5, "corre": 0.4, "vel_corre": 3.6, "ritmo_corre": 1.15},
}

const FALAS := {
	"manha": ["Bom dia! A névoa baixou um pouco hoje.", "Cedo assim e o Ivo já bate o malho.", "Dormi ouvindo o sino. Dá coragem.", "Vai sair? Volte antes do escuro."],
	"tarde": ["Precisamos de mais madeira pra muralha.", "Os vigias dizem que vem mais gente da névoa esta noite.", "Ouvi que a Nena faz couraça boa com couro de Bruto.", "O pão de hoje saiu queimado. Culpa da brasa.", "Já viu as Salinas? Brilham até doer os olhos."],
	"fim": ["O sol já cai. Vou fechar a janela.", "Mais uma noite... segure o portão por nós.", "Escuta o vento. Eles estão vindo.", "Acenda as torres antes da névoa subir."],
	"colosso": ["A terra tremeu ontem. É um colosso?", "Dizem que o colosso desta noite é maior que a muralha.", "Se o portão cair, eu me escondo no poço."],
	"incendio": ["Fogo! Tragam água!", "Me ajuda aqui, sozinho eu não dou conta!", "O enxofre acendeu tudo!", "Meu balde está furado, mas eu tento!"],
	"portao": ["Um portão caiu! Ainda bem que o Ivo sabe brigar.", "Quem vai consertar aquele portão?"],
}

var main
var pontos: Array[Vector3] = []
## Obstáculos que ninguém atravessa: [centro, raio] (o sino com a base, casas, bancas, oficinas, baús).
var obstaculos: Array = []
## Caminho já calculado entre dois pontos (chave i * 1000 + j): lista de Vector3 desviando dos obstáculos.
var _caminhos := {}
var gente: Array = []  # [{no, nome, casa, rota, fala_cd, balao, balao_t}]
## Quem está com o balão de fala aberto (um por vez).
var falando: Node3D = null


func montar() -> void:
	for g in gente:
		if is_instance_valid(g["no"]):
			g["no"].queue_free()
	gente.clear()
	pontos.clear()
	_caminhos.clear()
	_livre_grade = PackedByteArray()
	_montar_obstaculos()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(main.semente) + 7771
	var tentativas := 0
	while pontos.size() < 12 and tentativas < 400:
		tentativas += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(6.0, main.MURO_RAIO - 4.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if main._livre(p, 2.2) and _longe_dos_pontos(p, 3.5) and _fora_dos_obstaculos(p, 0.4):
			pontos.append(p)
	if pontos.size() < 3:
		return
	for i in GENTE.size():
		var d: Array = GENTE[i]
		var no := Node3D.new()
		no.name = "Morador_%d" % i
		main.add_child(no)
		var modelo := Tripo.personagem(no, String(d[4]), float(d[2]))  # modelo do Tripo de cada morador
		var placa := Util.sign_label(no, String(d[0]), Vector3(0, float(d[2]) + 0.35, 0))
		placa.pixel_size = 0.006
		placa.modulate = Color(0.95, 0.92, 0.85, 0.75)
		var balao := Util.sign_label(no, "", Vector3(0, float(d[2]) + 0.8, 0))
		# balão pequeno, com quebra de linha; quem mostra e esconde é _falar (fora do grupo das placas)
		balao.remove_from_group("placas")
		balao.pixel_size = 0.0075
		balao.font_size = 40
		balao.outline_size = 14
		balao.outline_modulate = Color(0.18, 0.1, 0.06)
		balao.modulate = Color(1.0, 0.95, 0.82)
		balao.no_depth_test = true
		balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		balao.width = 520.0
		balao.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		balao.visible = false
		# rota do dia: uma sequência de pontos sorteada só desta pessoa
		var rota: Array = []
		var r2 := RandomNumberGenerator.new()
		r2.seed = int(main.semente) * 31 + i * 977
		var perfil: Dictionary = PERFIS[String(d[5])]
		# sorteio só do jeito (corridas da criança), separado para não mudar a rota de ninguém
		var r3 := RandomNumberGenerator.new()
		r3.seed = int(main.semente) * 53 + i * 131
		for k in 40:
			var corre := r3.randf() < float(perfil.get("corre", 0.0))
			rota.append([r2.randi() % pontos.size(), r2.randf_range(PARADA.x, PARADA.y) * float(perfil["pausa"]), corre])
		var casa_i := r2.randi() % pontos.size()
		var casa: Vector3 = pontos[casa_i]
		gente.append({"no": no, "modelo": modelo, "nome": String(d[0]), "casa": casa, "casa_i": casa_i, "rota": rota, "fala_cd": rng.randf_range(2.0, 6.0), "balao": balao, "balao_t": 0.0, "anim": "", "perfil": String(d[5])})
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
## [posição, andando, direção, correndo, índice do último ponto alcançado]
func onde(g: Dictionary, t_dia: float) -> Array:
	var de_i := int(g.get("casa_i", 0))
	var t := 0.0
	for passo in g["rota"]:
		var alvo_i := int(passo[0])
		var corre: bool = passo.size() > 2 and bool(passo[2])
		var trilha := caminho(de_i, alvo_i)
		var comp := _comprimento(trilha)
		var anda := comp / float(passo_de(g, corre)["vel"])
		if t_dia < t + anda:
			var pd := _no_caminho(trilha, comp * (t_dia - t) / maxf(anda, 0.01))
			return [pd[0], true, pd[1], corre, de_i]
		t += anda
		de_i = alvo_i
		if t_dia < t + float(passo[1]):
			return [pontos[de_i], false, Vector3.ZERO, false, de_i]
		t += float(passo[1])
	return [pontos[de_i], false, Vector3.ZERO, false, de_i]


# ---------------------------------------------------------------- desvio dos obstáculos

func _montar_obstaculos() -> void:
	obstaculos.clear()
	if main.bell != null:
		obstaculos.append([Vector3(main.bell.global_position.x, 0, main.bell.global_position.z), float(main.bell.PATAMAR_RAIO) + 0.8])
	if main.vila_arte != null:
		for c in main.vila_arte.casas:
			var r := 1.7
			if String(c["tipo"]) != "banca":
				var t: Dictionary = main.vila_arte.TIPOS[c["tipo"]]
				r = Vector2(float(t["largura"]), float(t["fundo"])).length() * 0.5 + 0.5
			obstaculos.append([Vector3(c["pos"].x, 0, c["pos"].z), r])
	for n in [main.forge, main.altar, main.ilda, main.voz, main.tobias, main.pipa, main.quadro, main.bau_partida, main.espelho, main.bau_vila] + main.chests:
		if n != null and is_instance_valid(n) and n is Node3D and Util.flat_dist(n.global_position, Vector3.ZERO) < main.MURO_RAIO:
			obstaculos.append([Vector3(n.global_position.x, 0, n.global_position.z), 1.6])


func _fora_dos_obstaculos(p: Vector3, folga: float) -> bool:
	for o in obstaculos:
		if Util.flat_dist(p, o[0]) < float(o[1]) + folga:
			return false
	return true


## Caminho de um ponto a outro, desviando dos obstáculos: A* numa grade de meio metro dentro da muralha,
## depois esticado (corta os cantos onde a linha reta está livre). Fica guardado por par de pontos.
const GRADE := 0.5
var _livre_grade := PackedByteArray()
var _gn := 0
var _astar: AStarGrid2D


func caminho(i: int, j: int) -> Array:
	var chave := i * 1000 + j
	if not _caminhos.has(chave):
		_caminhos[chave] = _a_estrela(pontos[i], pontos[j])
	return _caminhos[chave]


func _montar_grade() -> void:
	_gn = int(ceil(main.MURO_RAIO / GRADE)) * 2 + 1
	_livre_grade.resize(_gn * _gn)
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _gn, _gn)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for iz in _gn:
		for ix in _gn:
			var p := _ponto_da_celula(ix, iz)
			var livre: bool = Vector2(p.x, p.z).length() < main.MURO_RAIO - 1.5 and _fora_dos_obstaculos(p, 0.0)
			_livre_grade[iz * _gn + ix] = 1 if livre else 0
			_astar.set_point_solid(Vector2i(ix, iz), not livre)


func _celula(p: Vector3) -> Vector2i:
	var m := (_gn - 1) / 2
	return Vector2i(clampi(roundi(p.x / GRADE) + m, 0, _gn - 1), clampi(roundi(p.z / GRADE) + m, 0, _gn - 1))


func _ponto_da_celula(ix: int, iz: int) -> Vector3:
	var m := (_gn - 1) / 2
	return Vector3((ix - m) * GRADE, 0, (iz - m) * GRADE)


func _livre_c(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _gn and c.y < _gn and _livre_grade[c.y * _gn + c.x] == 1


## A* da Godot (AStarGrid2D, rápido) na grade; depois estica o caminho.
func _a_estrela(a: Vector3, b: Vector3) -> Array:
	if _livre_grade.is_empty():
		_montar_grade()
	var ca := _celula(a)
	var cb := _celula(b)
	if _reta_livre(a, b) or not _livre_c(ca) or not _livre_c(cb):
		return [a, b]
	var ids := _astar.get_id_path(ca, cb)
	if ids.is_empty():
		return [a, b]
	var bruto: Array = [a]
	for k in range(1, ids.size() - 1):
		bruto.append(_ponto_da_celula(ids[k].x, ids[k].y))
	bruto.append(b)
	# esticar: de cada ponto, pula para o mais longe que se vê em linha reta
	var liso: Array = [a]
	var at := 0
	while at < bruto.size() - 1:
		var prox := at + 1
		for q in range(bruto.size() - 1, at, -1):
			if _reta_livre(bruto[at], bruto[q]):
				prox = q
				break
		liso.append(bruto[prox])
		at = prox
	return liso


func _reta_livre(a: Vector3, b: Vector3) -> bool:
	var l := Util.flat_dist(a, b)
	var n := maxi(1, int(l / (GRADE * 0.5)))
	for k in n + 1:
		var p := a.lerp(b, float(k) / n)
		if not _fora_dos_obstaculos(p, 0.0):
			return false
	return true


func _comprimento(trilha: Array) -> float:
	var s := 0.0
	for k in range(1, trilha.size()):
		s += Util.flat_dist(trilha[k - 1], trilha[k])
	return s


## [posição, direção] a uma distância ao longo do caminho.
func _no_caminho(trilha: Array, d: float) -> Array:
	for k in range(1, trilha.size()):
		var a: Vector3 = trilha[k - 1]
		var b: Vector3 = trilha[k]
		var l := Util.flat_dist(a, b)
		if d <= l or k == trilha.size() - 1:
			var f := clampf(d / maxf(l, 0.01), 0.0, 1.0)
			return [a.lerp(b, f), (b - a).normalized()]
		d -= l
	return [trilha[-1], Vector3.ZERO]


## Animação, ritmo e velocidade de quem anda (ou corre, se for criança) com o jeito dessa pessoa.
func passo_de(g: Dictionary, correndo: bool) -> Dictionary:
	var pf: Dictionary = PERFIS.get(String(g.get("perfil", "adulto")), PERFIS["adulto"])
	if correndo and pf.has("vel_corre"):
		return {"anim": "run", "ritmo": float(pf["ritmo_corre"]), "vel": float(pf["vel_corre"])}
	return {"anim": "walk", "ritmo": float(pf["ritmo"]), "vel": float(pf["vel"])}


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
		# fogo na vila: larga a rotina e vai ajudar a apagar (brigada.gd)
		if main.brigada != null and main.brigada.conduz(g, delta):
			_falar(g, h, delta)
			continue
		var andando := false
		var correndo := false
		var dir := Vector3.ZERO
		var pos: Vector3
		if h >= RECOLHER - 0.06:
			# entardecer: vai para casa e some lá dentro
			var de: Array = onde(g, (RECOLHER - 0.06) * dur)
			var f := clampf((h - (RECOLHER - 0.06)) / 0.06, 0.0, 1.0)
			# volta pelo caminho (desviando) do último ponto até a casa
			var trilha: Array = [Vector3(de[0])] + caminho(int(de[4]), int(g.get("casa_i", 0)))
			var pd := _no_caminho(trilha, _comprimento(trilha) * f)
			pos = pd[0]
			andando = f < 1.0
			dir = pd[1]
			if h >= RECOLHER:
				no.visible = false
				continue
		else:
			var r: Array = onde(g, h * dur)
			pos = r[0]
			andando = r[1]
			dir = r[2]
			correndo = r[3]
		no.global_position = no.global_position.lerp(pos, clampf(delta * 8.0, 0.0, 1.0)) if no.global_position.distance_to(pos) < 3.0 else pos
		# tela principal: ninguém passa na frente do personagem posando para a câmera
		if main.camera_palco and main.player != null and Util.flat_dist(no.global_position, main.player.global_position) < 4.5:
			no.visible = false
			continue
		if andando and dir.length() > 0.1:
			no.rotation.y = lerp_angle(no.rotation.y, Util.yaw_for(dir), 8.0 * delta)
		var ps := passo_de(g, correndo)
		var anim: String = String(ps["anim"]) if andando else "idle"
		if anim != g["anim"]:
			g["anim"] = anim
			Modelos.tocar(g["modelo"], anim)
			var ap := (g["modelo"] as Node).get_node_or_null("Anim") as AnimationPlayer
			if ap != null:
				# a idosa respira devagar até parada; a criança não para quieta
				ap.speed_scale = float(ps["ritmo"]) if andando else clampf(float(ps["ritmo"]), 0.8, 1.2)
		_falar(g, h, delta)


func _falar(g: Dictionary, h: float, delta: float) -> void:
	var balao: Label3D = g["balao"]
	var longe: bool = main.player == null or Util.flat_dist(main.player.global_position, g["no"].global_position) > RAIO_FALA + 3.0
	if g["balao_t"] > 0.0:
		g["balao_t"] -= delta
		if g["balao_t"] <= 0.0 or longe or not main.hud.visible:
			g["balao_t"] = 0.0
			balao.visible = false
			balao.text = ""
			if falando == g["no"]:
				falando = null
	g["fala_cd"] -= delta
	if g["fala_cd"] > 0.0 or main.player == null or not main.hud.visible:
		return
	# uma fala por vez, e só de quem está mais perto do jogador
	if falando != null and is_instance_valid(falando):
		return
	if Util.flat_dist(main.player.global_position, g["no"].global_position) > RAIO_FALA or _mais_perto() != g:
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
	falando = g["no"]


## O morador visível mais perto do jogador.
func _mais_perto() -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_d := INF
	for g in gente:
		var no: Node3D = g["no"]
		if not is_instance_valid(no) or not no.visible:
			continue
		var d := Util.flat_dist(main.player.global_position, no.global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = g
	return melhor


## Uma fala que combina com a hora e com o que está acontecendo na vila.
func fala(h: float) -> String:
	var grupo := "tarde"
	if h < 0.25:
		grupo = "manha"
	elif h > 0.7:
		grupo = "fim"
	if main.incendios != null and not main.incendios.vila.is_empty():
		grupo = "incendio"
	elif main.defesa != null and main.defesa.portao_caido() and randf() < 0.7:
		grupo = "portao"
	elif main.chefe_da_noite(int(main.day)) != "" and randf() < 0.5:
		grupo = "colosso"
	var l: Array = FALAS[grupo]
	return String(l[randi() % l.size()])
