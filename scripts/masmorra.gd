## Masmorras na névoa: em alguns dias abre uma Fenda numa região de fora, por tempo limitado.
## Lá dentro, uma caverna curta com servos e o Guardião da Fenda; derrotados todos, aparece um baú raro.
## Ao fim do tempo (ou ao anoitecer) a Fenda fecha e quem estiver dentro é cuspido para fora.
## Quem decide é o anfitrião (ou o jogo solo); o convidado recebe o estado na fotografia lenta.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArmaCaidaScript = preload("res://scripts/arma_caida.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const PortalVfx = preload("res://scripts/portal_vfx.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const ProfundasScript = preload("res://scripts/fendas_profundas.gd")

## A caverna fica bem abaixo do mar de névoa, entre a vila e as regiões do norte (ninguém chega andando).
const CENTRO := Vector3(0, -150, -70)
const RAIO := 16.0
## Segundos que a Fenda fica aberta.
const TEMPO := 170.0
## Chance de abrir uma Fenda a cada amanhecer (a partir do dia 2).
const CHANCE := 0.55
const SERVOS := ["enfumado", "enfumado", "cuspidor", "rastejante"]
## A cinza-viva só vem daqui (e de alguns pedidos dos moradores): o Sino-Brasa pede ela para subir de nível.
const RECOMPENSA := {"brasa": 10, "sal": 8, "pedra": 8, "cinza": 3}
const COR_VEU := Color(0.62, 0.32, 1.0)
## Quanto a boca pode virar para os lados (radianos): a câmera olha do sul e a pedra alta tem de ficar atrás.
const GIRO := 0.55

var main
## fechada, aberta (com o Guardião vivo) ou vencida (baú raro à mostra).
var estado := "fechada"
var resta := 0.0
var entrada_pos := Vector3.ZERO
var regiao := ""
var bau_aberto := false
var vezes_vencida := 0
var vezes_aberta := 0
var entrada: Node3D
var saida: Node3D
var bau: Node3D
var inimigos: Array = []
var _avisou := false
## Os andares embaixo da caverna (DLC): null com a chave desligada, e aí nada deles existe no jogo.
var profundas = null


func _ready() -> void:
	_montar_caverna()
	if ProfundasScript.ligada():
		profundas = ProfundasScript.new()
		profundas.main = main
		add_child(profundas)
	entrada = _portal("Fenda na Névoa  (F)", "entrada")
	entrada.visible = false
	saida = _portal("Saída da Fenda  (F)", "saida")
	saida.global_position = CENTRO + Vector3(0, 0, RAIO - 1.8)
	bau = Ponto.new()
	bau.set_meta("tipo", "bau")
	main.add_child(bau)
	bau.global_position = CENTRO + Vector3(0, 0, -RAIO + 5.0)
	Tripo.peca(bau, "pr_bau_raro", 0.8)
	var brilho := OmniLight3D.new()
	brilho.light_color = Color(0.75, 0.55, 1.0)
	brilho.light_energy = 2.0
	brilho.omni_range = 6.0
	brilho.position = Vector3(0, 1.5, 0)
	bau.add_child(brilho)
	Util.sign_label(bau, "Baú Raro da Fenda  (F)", Vector3(0, 2.0, 0)).modulate = Color(0.85, 0.7, 1.0)
	bau.visible = false


func aberta() -> bool:
	return estado != "fechada"


## Está dentro da caverna ou de uma Arena das terras? (ali a névoa não sufoca e não há relevo)
func dentro(pos: Vector3) -> bool:
	return na_fenda(pos) or no_fundo(pos) or (pos.y < CENTRO.y + 50.0 and main != null and main.exploracao != null and main.exploracao.na_arena(pos))


## Está nas Fendas Profundas?
func no_fundo(pos: Vector3) -> bool:
	return profundas != null and profundas.dentro(pos)


## O tempo da superfície: metade enquanto o grupo inteiro está nas Fendas Profundas.
func ritmo() -> float:
	return profundas.ritmo() if profundas != null else 1.0


## Só a caverna da Fenda, sem as Arenas das terras.
func na_fenda(pos: Vector3) -> bool:
	return pos.y < CENTRO.y + 50.0 and Util.flat_dist(pos, CENTRO) < RAIO + 12.0


## Estações que o F alcança (entrada, saída e baú).
func estacoes() -> Array:
	var l: Array = []
	if aberta():
		l.append(entrada)
		l.append(saida)
	if bau.visible:
		l.append(bau)
	if profundas != null:
		l.append_array(profundas.estacoes())
	return l


func eh_estacao(n) -> bool:
	return n == entrada or n == saida or n == bau or (profundas != null and profundas.eh_estacao(n))


const PROMPTS := {"entrada": "F: descer na Fenda na Névoa", "saida": "F: sair da Fenda", "bau": "F: abrir o baú raro"}


func texto_prompt(n) -> String:
	var t := String(n.get_meta("tipo"))
	return PROMPTS[t] if PROMPTS.has(t) else profundas.texto_prompt(n)


# ---------------------------------------------------------------- montagem

class Ponto extends Node3D:
	var hit_radius := 1.2


func _portal(texto: String, tipo: String) -> Node3D:
	var n := Ponto.new()
	n.set_meta("tipo", tipo)
	main.add_child(n)
	if tipo == "entrada":
		# lá fora: a boca da Fenda (buraco de pedra com cristais), o vazio deitado sobre o buraco
		var boca := Tripo.objeto(n, "ru_entrada_fenda", Vector3(4.6, 0, 0), 0.0, 6000)
		boca.name = "Boca"
		boca.set_meta("y", boca.position.y)
		PortalVfx.criar(n, {"forma": PortalVfx.VAZIO, "deitado": true, "meio": Vector2(1.12, 1.12), "cor": COR_VEU, "pos": Vector3(-0.36, 0.62, 0), "piso": -0.62, "alcance": 4.0}).fechou.connect(func(): n.visible = aberta())
	else:
		for lado in [-1.0, 1.0]:
			Tripo.objeto(n, "ru_rocha_caverna", Vector3(0, 2.8, 0), lado * 0.6 + (PI if lado < 0.0 else 0.0), 4000).position += Vector3(1.8 * lado, 0, 0)
		PortalVfx.criar(n, {"forma": PortalVfx.VAZIO, "meio": Vector2(1.25, 1.75), "cor": COR_VEU, "pos": Vector3(0, 1.85, 0.2), "piso": -1.85, "tras": 1.0})
	Util.sign_label(n, texto, Vector3(0, 3.4, 0)).modulate = Color(0.85, 0.7, 1.0)
	return n


func _montar_caverna() -> void:
	var chao := StaticBody3D.new()
	main.add_child(chao)
	chao.position = CENTRO
	var forma := CylinderShape3D.new()
	forma.radius = RAIO + 2.0
	forma.height = 30.0
	Util.collider(chao, forma, Vector3(0, -15, 0))
	Util.mesh(chao, Util.cyl(RAIO + 2.0, (RAIO + 2.0) * 0.6, 30.0, 40), Color(0.2, 0.18, 0.22), Vector3(0, -15.05, 0))
	Util.mesh(chao, Util.cyl(RAIO + 2.0, RAIO + 2.0, 0.1, 40), Color(0.44, 0.4, 0.47), Vector3(0, -0.05, 0))
	# paredes de rocha em volta (com colisão para ninguém cair)
	for i in 24:
		var a := TAU * i / 24.0
		var parede := BoxShape3D.new()
		parede.size = Vector3(4.6, 6.0, 1.0)
		var c := Util.collider(chao, parede, Vector3(cos(a), 0, sin(a)) * (RAIO + 0.6) + Vector3(0, 3, 0))
		c.rotation.y = -a + PI / 2.0
	# cristais de sal e brasa iluminam a caverna
	for i in 6:
		var a := TAU * i / 6.0 + 0.4
		var pos := Vector3(cos(a), 0, sin(a)) * (RAIO - 2.0)
		var cor := Color(1.0, 0.55, 0.2) if i % 2 == 0 else Color(0.6, 0.5, 1.0)
		# cristal de brasa, geodo e grupinho de cristais do Tripo
		var suporte := Node3D.new()
		chao.add_child(suporte)
		suporte.position = pos
		var qual: Array = [["rec_cristal_brasa", 1.8], ["nat_geodo", 1.4], ["rec_cristal_brasa", 1.5], ["nat_cristais_pequenos", 1.1]][i % 4]
		Tripo.objeto(suporte, qual[0], Vector3(0, qual[1], 0), a + PI, 1500)
		var luz := OmniLight3D.new()
		luz.light_color = cor
		luz.light_energy = 3.2
		luz.omni_range = 12.0
		luz.omni_attenuation = 1.3
		luz.position = pos + Vector3(0, 2.0, 0)
		chao.add_child(luz)
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		Tripo.peca(chao, "nat_cogumelos" if i % 2 == 0 else "nat_pedrinha", 0.8 if i % 2 == 0 else 0.6, Vector3(cos(a), 0, sin(a)) * (RAIO - 4.5 - (i % 3)), a, 1500)
	# rocha de caverna: sem o verde do topo
	Modelos.tingir(chao, Color(0.85, 0.75, 0.95))
	# paredes: rochas de caverna do Tripo (depois do tingir, já vêm com o tom certo)
	for i in 22:
		var a := TAU * i / 22.0
		if absf(angle_difference(a, PI / 2.0)) < 0.2:
			continue  # o vão da saída, ao sul
		var pedra := Tripo.objeto(chao, "ru_rocha_caverna", Vector3(0, 4.2 + 0.9 * (i % 3), 0), -a + PI / 2.0 + PI * (i % 2), 2500)
		pedra.position += Vector3(cos(a), 0, sin(a)) * (RAIO + 1.5)


# ---------------------------------------------------------------- anfitrião

## Ao amanhecer: talvez abra uma Fenda hoje.
func sortear() -> void:
	if profundas != null and profundas.em_uso():
		return  # há gente lá embaixo: a Fenda fica como está até eles voltarem
	if aberta():
		fechar()
	# a primeira Fenda nunca passa do dia 3 (o Sino precisa da cinza-viva)
	if main.guiada.adiar("fenda"):
		return
	if main.day >= 2 and (main.rng.randf() < CHANCE or (main.day >= 3 and vezes_aberta == 0)):
		abrir()


func abrir() -> void:
	vezes_aberta += 1
	var areas: Array = []
	for i in main.AREAS.size():
		var r: Dictionary = main.regioes[i]
		if not main.na_nevoa(r["centro"]):
			areas.append(r)
	if areas.is_empty():
		return
	if aberta():
		fechar()
	var area: Dictionary = areas[main.rng.randi() % areas.size()]
	var dir: Vector3 = area["dir"]
	var lado := Vector3(-dir.z, 0, dir.x)
	entrada_pos = area["centro"] + dir * 7.0 + lado * 9.0
	regiao = area["nome"]
	estado = "aberta"
	resta = TEMPO
	bau_aberto = false
	_avisou = false
	_aplicar_visual()
	for c in main.get_tree().get_nodes_in_group("enemies"):
		if dentro(c.global_position):
			c.queue_free()
	var chefe := _povoar()
	main.aviso_para_todos("Uma Fenda na Névoa se abriu em %s, a %s!\nLá dentro, %s guarda um baú raro. Ela fecha em %d s." % [regiao, main.rumo(Vector3.ZERO, entrada_pos), CHEFES[chefe], int(TEMPO)], true)


## Os servos e o chefe da caverna. Devolve qual é o chefe.
func _povoar() -> String:
	inimigos = []
	# servos do bioma da terra onde a Fenda abriu (EnemyScript.LOCAIS_DA_TERRA)
	var terra := String(main.relevo.terra_de(entrada_pos).get("id", "")) if main.relevo != null else ""
	var servos: Array = EnemyScript.lista_do_bioma(SERVOS, terra)
	for i in servos.size():
		var a := TAU * i / servos.size()
		inimigos.append(_guarda(servos[i], CENTRO + Vector3(cos(a), 0, sin(a) * 0.6 - 0.3) * 7.0))
	var chefe := chefe_da_terra(entrada_pos)
	inimigos.append(_guarda(chefe, CENTRO + Vector3(0, 0, -RAIO + 6.0)))
	return chefe


## Para o salvamento: "Continuar" traz de volta a Fenda de hoje (com os guardas inteiros) ou o baú que faltava abrir.
func para_salvar() -> Dictionary:
	return {"foto": foto().slice(0, 5), "abertas": vezes_aberta, "vencidas": vezes_vencida}


func restaurar(d: Dictionary) -> void:
	vezes_aberta = int(d.get("abertas", 0))
	vezes_vencida = int(d.get("vencidas", 0))
	var f: Array = d.get("foto", [])
	if main.is_night or f.size() < 5 or String(f[0]) == "fechada":
		return
	aplicar_rede(f)
	_avisou = false
	if estado == "aberta":
		_povoar()


## Chefe da Fenda pela terra onde ela abriu (o Guardião na Terra do Sino e onde não houver terra).
const CHEFE_TERRA := {"bosque": "besouro_raiz", "cinzas": "escoria", "gelo": "escorpiao_sal", "charco": "sapo_badalo"}
const CHEFES := {"guardiao": "o Guardião da Fenda", "besouro_raiz": "o Besouro-Raiz", "escoria": "a Escória Viva",
	"escorpiao_sal": "o Escorpião de Sal-Gema", "sapo_badalo": "o Sapo-Badalo"}


func chefe_da_terra(pos: Vector3) -> String:
	if main.relevo == null:
		return "guardiao"
	var t: Dictionary = main.relevo.terra_de(pos)
	return CHEFE_TERRA.get(String(t.get("id", "")), "guardiao")


func _guarda(kind: String, pos: Vector3):
	var e = main.novo_guarda(kind, pos + Vector3(0, 0.3, 0))
	e.home = pos
	return e


func fechar() -> void:
	if not aberta():
		return
	for p in main.get_tree().get_nodes_in_group("players"):
		if na_fenda(p.global_position):
			sair(p)
	for e in inimigos:
		if is_instance_valid(e):
			e.queue_free()
	inimigos = []
	for grupo in ["armas_caidas", "structures", "traps"]:
		for d in main.get_tree().get_nodes_in_group(grupo):
			if na_fenda(d.global_position):
				d.queue_free()
	estado = "fechada"
	if profundas != null:
		profundas.fechar_porta()
	_aplicar_visual()
	main.aviso_para_todos("A Fenda na Névoa se fechou.", false)


func entrar(who) -> void:
	if not aberta():
		return
	_teleportar(who, CENTRO + Vector3(0, 0.5, RAIO - 4.0))
	Fx.play("noite", -6.0, 0.0)


func sair(who) -> void:
	var fora := entrada_pos + (Vector3.ZERO - entrada_pos).normalized() * 2.5
	_teleportar(who, fora + Vector3(0, 0.5, 0))


func _teleportar(who, pos: Vector3) -> void:
	who.ir_para(pos)
	if who.remoto:
		Rede.teleportar.rpc_id(who.peer_id, pos)


func abrir_bau(who) -> void:
	if estado != "vencida" or bau_aberto:
		return
	bau_aberto = true
	bau.visible = false
	var premio: Dictionary = main.Perigo.achados(RECOMPENSA, main.Perigo.grau(main.Perigo.bioma_em(main, entrada_pos)))
	for k in premio:
		Game.add(k, premio[k])
	main.progressao.dar_xp_todos(main.ProgressaoScript.XP["fenda"], "fendas")
	var txt := "Baú raro: +%s." % Game.cost_str(premio)
	var arma := _arma_rara()
	if arma != "":
		Game.unlocks["arma:" + arma] = true
		var d = ArmaCaidaScript.new()
		d.arma = arma
		main.add_child(d)
		d.global_position = bau.global_position + Vector3(0, 0, 2.0)
		txt += "\nE uma arma: %s! Pegue com {interact} (ou depois com o Ivo)." % Game.WEAPONS[arma]["nome"]
	Fx.play("bau")
	_festa_do_bau(who)
	main.aviso_para_todos(txt, false)


## O baú raro abre em luz roxa e as orbes do prêmio vão para quem o abriu.
func _festa_do_bau(quem = null) -> void:
	Festa.bau(main, bau.global_position, {"cor": Color(0.74, 0.52, 1.0), "tipos": RECOMPENSA.keys(), "quem": quem, "alto": 0.75})


## Uma arma rara ou lendária (das que o Ivo forja) que o grupo ainda não tem.
func _arma_rara() -> String:
	var livres: Array = []
	for id in Game.WEAPONS:
		var w: Dictionary = Game.WEAPONS[id]
		if String(w.get("raridade", "comum")) != "comum" and not w.has("chefe") and not Game.unlocks.has("arma:" + id) \
				and (String(w.get("raridade", "")) != "lendario" or Game.fragments >= 3 or main.sem_fim):
			livres.append(id)
	if livres.is_empty():
		return ""
	return livres[main.rng.randi() % livres.size()]


## Menus do E (anfitrião; para o convidado, o main desvia o menu pela rede).
func interagir(who, n) -> void:
	match String(n.get_meta("tipo")):
		"entrada":
			var txt := "Uma rachadura na névoa desce para uma caverna. O Guardião da Fenda vive lá, com seus servos.\nDerrote todos para abrir o baú raro. A Fenda fecha em %d s (ou ao anoitecer), e quem ficar lá dentro é cuspido para fora." % int(ceil(resta))
			if estado == "vencida":
				txt = "O Guardião já caiu. %s\nA Fenda fecha em %d s." % ["O baú raro ainda espera lá embaixo." if not bau_aberto else "O baú já foi aberto.", int(ceil(resta))]
			main.menu.open("Fenda na Névoa", txt, [
				main._opt("Descer na Fenda", true, entrar.bind(who), Color(0.85, 0.7, 1.0)),
				main._opt("Ainda não", true, Callable()),
			])
		"saida":
			main.menu.open("Saída da Fenda", "Voltar para %s?" % regiao, [
				main._opt("Subir de volta", true, sair.bind(who)),
				main._opt("Ficar", true, Callable()),
			])
		"bau":
			abrir_bau(who)
		_:
			if profundas != null:
				profundas.interagir(who, n)


func _process(delta: float) -> void:
	if main == null or Rede.cliente() or not aberta():
		return
	if main.state != "playing" or (profundas != null and profundas.em_uso()):
		return
	resta -= delta
	if estado == "aberta":
		var vivos := 0
		for e in inimigos:
			if is_instance_valid(e) and e.health > 0.0:
				vivos += 1
		if vivos == 0:
			estado = "vencida"
			vezes_vencida += 1
			_aplicar_visual()
			Fx.play("sino", 0.0, 0.0)
			main.aviso_para_todos("O Guardião da Fenda caiu! O baú raro está aberto para quem chegar.", true)
			if profundas != null:
				profundas.abrir_porta()
	if resta <= 20.0 and not _avisou:
		_avisou = true
		main.aviso_para_todos("A Fenda na Névoa fecha em 20 s!", false)
	if resta <= 0.0 or main.is_night:
		fechar()


func _aplicar_visual() -> void:
	var veu = entrada.get_node("Veu")
	var mudou: bool = veu.aberto != aberta()
	if aberta():
		entrada.global_position = entrada_pos + Vector3(0, main.altura(entrada_pos), 0)
		entrada.rotation.y = clampf(wrapf(Util.yaw_for((-entrada_pos).normalized()), -PI, PI), -GIRO, GIRO)
	veu.abrir(aberta())
	# com alguém perto o vazio fecha aos poucos e as pedras afundam com ele; só então a boca some
	entrada.visible = aberta() or veu.visible
	if mudou and veu.acordado():
		_mexer_boca(aberta())
	saida.visible = aberta()
	saida.get_node("Veu").abrir(aberta(), false)
	bau.visible = estado == "vencida" and not bau_aberto


## As pedras da boca sobem do chão quando a Fenda abre e afundam quando ela fecha.
func _mexer_boca(sobe: bool) -> void:
	var boca: Node3D = entrada.get_node("Boca")
	var y: float = boca.get_meta("y")
	if sobe:
		boca.position.y = y - 1.4
	Fx.play_em("pedra", entrada.global_position, -2.0, 0.05, 0.6)
	Festa.fenda(main, entrada.global_position, sobe)
	var tw := boca.create_tween()
	tw.tween_property(boca, "position:y", y if sobe else y - 1.6, 0.8 if sobe else 0.7).set_trans(Tween.TRANS_BACK if sobe else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if sobe else Tween.EASE_IN)
	if not sobe:
		tw.tween_callback(func(): boca.position.y = y)


# ---------------------------------------------------------------- rede

func foto() -> Array:
	var f := [estado, entrada_pos, resta, bau_aberto, regiao]
	if profundas != null:
		f.append(profundas.foto())
	return f


func aplicar_rede(d: Array) -> void:
	if d.size() < 5:
		return
	var mudou: bool = String(d[0]) != estado or bool(d[3]) != bau_aberto or Vector3(d[1]) != entrada_pos
	estado = String(d[0])
	entrada_pos = d[1]
	resta = float(d[2])
	if bool(d[3]) and not bau_aberto and bau.visible:
		_festa_do_bau()
	bau_aberto = bool(d[3])
	regiao = String(d[4])
	if mudou:
		_aplicar_visual()
	if profundas != null and d.size() > 5:
		profundas.aplicar_rede(d[5])
