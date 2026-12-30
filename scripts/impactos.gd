extends Node
## Coisas que caem do céu, marcadas no chão antes de cair:
## - pedregulhos que o Eco-de-Pedra arremessa (boss.gd);
## - a Onda Muda ("onda", só o círculo) e as lágrimas de sombra ("sombra") do Silêncio, o chefe final;
## - a Chuva de Brasas, evento raro de noite: estrelas de brasa caem perto dos jogadores, ferem quem
##   ficar no círculo (gente e Enfumados) e deixam um cristal que vale brasa para quem passar por cima.
## O anfitrião decide onde cai, o dano e quem pega o cristal; os convidados recebem só o efeito
## visual (Rede.efeito).

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const VfxElementos = preload("res://scripts/vfx_elementos.gd")
const GolpesElementais = preload("res://scripts/golpes_elementais.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const Inimigos = preload("res://scripts/vfx_mundo/inimigos.gd")

const CHUVA_INTERVALO := Vector2(2.2, 3.6)
const CHUVA_RAIO := 3.2
const CHUVA_ATRASO := 1.8
const CHUVA_DANO_JOGADOR := 22.0
const CHUVA_DANO_INIMIGO := 140.0
const CRISTAL_BRASA := 4
const CRISTAL_VIDA := 60.0
const CRISTAL_PEGA := 1.6

var main
var _chuva_t := 1.0
var _prox_id := 1
## id → {"no": Node3D, "pos": Vector3, "resta": float}
var cristais := {}
## Quantas estrelas caíram nesta noite (para os testes e o diário).
var estrelas := 0
var _caindo := 0


## Quantas coisas estão marcadas no chão esperando cair.
func _marcas_vivas() -> int:
	return _caindo


func chovendo() -> bool:
	return main.is_night and main.evento == "chuva_brasa" and main.state == "playing"


func _process(delta: float) -> void:
	if main == null or Rede.cliente() or main.preparo:
		return
	if chovendo():
		_chuva_t -= delta
		if _chuva_t <= 0.0:
			_chuva_t = randf_range(CHUVA_INTERVALO.x, CHUVA_INTERVALO.y)
			_soltar_estrela()
	else:
		estrelas = 0
	_pegar_cristais(delta)


## Escolhe um ponto perto de algum jogador (às vezes bem perto, para obrigar a rolar) e solta a estrela.
func _soltar_estrela() -> void:
	var vivos: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and not main.masmorra.dentro(p.global_position):
			vivos.append(p)
	if vivos.is_empty():
		return
	var p = vivos[randi() % vivos.size()]
	var a := randf() * TAU
	var r := randf_range(0.0, 3.0) if randf() < 0.35 else randf_range(4.0, 14.0)
	var pos: Vector3 = p.global_position + Vector3(cos(a), 0, sin(a)) * r
	if main.em_lago(pos, 1.0) or main.na_nevoa(pos):
		return
	estrelas += 1
	cair(pos, CHUVA_RAIO, CHUVA_ATRASO, "estrela", CHUVA_DANO_JOGADOR, CHUVA_DANO_INIMIGO)


## Marca o círculo e, depois do atraso, faz a coisa cair. Só o anfitrião (ou solo) chama.
func cair(pos: Vector3, raio: float, atraso: float, tipo: String, dano_jogador: float, dano_inimigo: float, quem: Node3D = null) -> void:
	pos.y = 0.0
	efeito("marca", pos, [tipo, raio, atraso])
	_caindo += 1
	await get_tree().create_timer(atraso, false).timeout
	_caindo -= 1
	if not is_instance_valid(main) or main.state != "playing":
		return
	if not is_instance_valid(quem):
		quem = null  # quem bateu morreu entre a marca e a queda: o golpe cai assim mesmo
	efeito("impacto", pos, [tipo, raio])
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, pos) < raio + float(p.hit_radius):
			p.take_damage(dano_jogador, quem)
	if dano_inimigo > 0.0:
		for e in get_tree().get_nodes_in_group("enemies"):
			if e != quem and not e.is_colossus and e.health > 0.0 and Util.flat_dist(e.global_position, pos) < raio + float(e.hit_radius):
				e.take_hit(dano_inimigo, null)
	if tipo == "estrela":
		var id := _prox_id
		_prox_id += 1
		cristais[id] = {"pos": pos, "resta": CRISTAL_VIDA}
		efeito("cristal", pos, [id])


func _pegar_cristais(delta: float) -> void:
	for id in cristais.keys():
		var c: Dictionary = cristais[id]
		c["resta"] = float(c["resta"]) - delta
		var quem = null
		for p in get_tree().get_nodes_in_group("players"):
			if not p.dead and Util.flat_dist(p.global_position, c["pos"]) < CRISTAL_PEGA:
				quem = p
				break
		if quem == null and float(c["resta"]) > 0.0:
			continue
		cristais.erase(id)
		efeito("cristal_some", c["pos"], [id, quem != null])
		if quem != null:
			Game.add("brasa", CRISTAL_BRASA)
			if main.diario != null:
				main.diario.anotar(quem, "coleta", CRISTAL_BRASA)
			var texto := "Cristal de brasa: +%d brasa." % CRISTAL_BRASA
			if quem == main.player:
				main.hud.toast(texto)
			elif quem.remoto and Rede.host():
				Rede.aviso.rpc_id(quem.peer_id, texto, false, 0.0)


# ---------------------------------------------------------------- visual (em todas as máquinas)

## Mostra aqui e manda para os convidados.
func efeito(tipo: String, pos: Vector3, args: Array) -> void:
	efeito_local(tipo, pos, args)
	if Rede.host():
		Rede.a_todos(&"efeito", [tipo, pos, args])


var _nos_cristal := {}


func efeito_local(tipo: String, pos: Vector3, args: Array) -> void:
	match tipo:
		"marca":
			_marca(pos, String(args[0]), float(args[1]), float(args[2]))
		"elemento":
			# ataques das variantes elementais (golpes_elementais.gd): o desenho e o empurrão da água
			VfxElementos.mostrar(main, pos, args)
			GolpesElementais.empurrar(main, pos, args)
		"impacto":
			Inimigos.bate_queda(main, _no_chao(pos), String(args[0]), float(args[1]))
			Fx.play_em("estrondo", pos, -4.0)
			if is_instance_valid(main.player) and Util.flat_dist(main.player.global_position, pos) < 12.0:
				Fx.shake(0.35)
		"anel":
			Util.ring(main, pos, Color(0.95, 0.6, 0.3), float(args[0]))
			Fx.play_em("estrondo", pos, 2.0)
		"colosso_anim":
			# animação de golpe do colosso no convidado (boss._animar): [id, clipe, até o golpe, giro, momento, corpo inteiro, solta]
			var c = main.inimigos_rede.get(int(args[0]))
			if c != null and is_instance_valid(c) and c.is_colossus:
				c.animar_golpe(String(args[1]), float(args[2]), float(args[3]), float(args[4]), bool(args[5]), float(args[6]))
		"gesto_terra":
			# veterano ou grande soltando o golpe da terra (enemy._tentar_golpe_da_terra): [id, tempo]
			var gt = main.inimigos_rede.get(int(args[0]))
			if gt != null and is_instance_valid(gt):
				gt.gesto_da_terra(float(args[1]))
		"chefe_ruge":
			# o chefe viu um jogador e rugiu (enemy._desafiar): [id]
			var cr = main.inimigos_rede.get(int(args[0]))
			if cr != null and is_instance_valid(cr):
				cr.mostrar_desafio()
			else:  # ele acabou de nascer e a primeira foto dele ainda não chegou: ruge quando chegar (main._aplicar_inimigos)
				main.rugidos_rede[int(args[0])] = Time.get_ticks_msec()
		"colosso_luta":
			# golpe do kit do colosso no convidado (luta_colosso.gd): [id, "prepara"/"acerta"/"para", números]
			var cl = main.inimigos_rede.get(int(args[0]))
			if cl != null and is_instance_valid(cl) and cl.is_colossus:
				cl.luta.da_rede(String(args[1]), args[2])
		"colosso_poca":
			# lodo que pinga da Mãe-Lodo enquanto ela anda: [colosso com a variante, raio, segundos]
			preload("res://scripts/vfx_malhas.gd").poca(main, pos, float(args[1]), VfxColossos.paleta(String(args[0])), {"vida": float(args[2]), "seca": 2.5, "bolhas": 0.45})
		"colosso_fio":
			# Enfumado puxado do chão por uma linha do Tecelão: [colosso com a variante]
			preload("res://scripts/vfx_golpes/tecelao.gd").puxado(main, pos, VfxColossos.paleta(String(args[0])))
		"colosso_evento":
			# momento da luta que não é golpe, no convidado (boss._evento): [id, nome]
			var ce = main.inimigos_rede.get(int(args[0]))
			if ce != null and is_instance_valid(ce) and ce.is_colossus:
				ce.VfxGolpes.evento(ce, String(args[1]))
		"cuspe":
			# bola do cuspidor no convidado (enemy._spit): [onde cai, cor]
			main.EnemyScript.desenhar_cuspe(main, pos, args[0], args[1])
		"tiro_torre":
			# tiro da torre-brasa no convidado (structure._shoot): [até onde, sem fogo, munição]
			preload("res://scripts/structure.gd").desenhar_tiro(main, pos, args[0], bool(args[1]), String(args[2]))
		"armadilha":
			# espinhos que subiram, no convidado (structure._trap_process): [id, alcance]
			var arm = main.estruturas_rede.get(int(args[0]))
			if is_instance_valid(arm):
				arm.mostrar_disparo(float(args[1]))
		"pulso_sino":
			# pulso do Sino de nível 3 (bell._physics_process): [raio]
			preload("res://scripts/vfx_mundo/obra.gd").pulso(main, pos, float(args[0]))
		"tonto":
			# estrelas do inimigo tonto, no convidado (enemy.stun): [id, segundos]
			var et = main.inimigos_rede.get(int(args[0]))
			if et != null and is_instance_valid(et):
				Inimigos.tonto(et, float(args[1]))
		"pegou":
			# o golpe do inimigo pegou, no convidado (enemy._strike): em `pos`; [id, distância]
			var ep = main.inimigos_rede.get(int(args[0]))
			if ep != null and is_instance_valid(ep):
				Inimigos.pegou(ep, pos, float(args[1]))
		"piscar":
			# o Vulto some numa nuvem e reaparece noutra (enemy._piscar): [onde reaparece]
			main.EnemyScript.desenhar_piscar(pos, args[0])
		"fundo":
			# tudo o que acontece nas Fendas Profundas (fendas_profundas.gd): [qual, números]
			if main.masmorra.profundas != null:
				main.masmorra.profundas.desenhar(String(args[0]), pos, args[1])
		"ordem":
			# gestos e golpes da Ordem do Pavio Apagado (ordem.gd): [qual, números]
			main.ordem.desenhar(String(args[0]), pos, args[1])
		"cristal":
			_nos_cristal[int(args[0])] = _cristal(pos)
		"cristal_some":
			var no = _nos_cristal.get(int(args[0]))
			_nos_cristal.erase(int(args[0]))
			if is_instance_valid(no):
				if bool(args[1]):
					var quem = null
					for p in get_tree().get_nodes_in_group("players"):
						if quem == null or Util.flat_dist(p.global_position, pos) < Util.flat_dist(quem.global_position, pos):
							quem = p
					OrbeVfx.estourar(main, no.global_position + Vector3(0, 0.75, 0), "brasa", 2.3, quem)
					Fx.play_em("orbe_brasa", pos, 2.0, 0.05, 0.8)
				no.queue_free()


## O aviso no chão, na medida do que fere, e a estrela (ou pedra) que desce até a hora da queda.
func _marca(pos: Vector3, tipo: String, raio: float, atraso: float) -> void:
	Inimigos.marca_queda(main, _no_chao(pos), tipo, raio, atraso)


func _no_chao(pos: Vector3) -> Vector3:
	return pos if main.masmorra.dentro(pos) else Vector3(pos.x, Efeitos.altura_chao(main, pos), pos.z)


## Cristal de brasa que a estrela deixa no chão.
func _cristal(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	main.add_child(raiz)
	raiz.global_position = _no_chao(pos)
	# cristal de brasa do Tripo (rec_cristal_brasa.glb), que brilha
	var cr := Tripo.objeto(raiz, "rec_cristal_brasa", Vector3(0, 1.1, 0), 0.0, 1500)
	var mi := Modelos.malha(cr)
	if mi != null and mi.material_override is StandardMaterial3D:
		var m := mi.material_override as StandardMaterial3D
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color(1.0, 0.55, 0.25)
		m.emission_energy_multiplier = 0.8
	# dentro da bolha das orbes, maior que a das que caem dos inimigos: este vale mais
	OrbeVfx.criar(raiz, "brasa", {"pos": Vector3(0, 0.75, 0), "escala": 2.3, "miolo": false})
	var tw := raiz.create_tween().set_loops()
	tw.tween_property(raiz, "rotation:y", TAU, 3.0).from(0.0)
	return raiz


## O anfitrião manda os cristais que estão no chão para quem acabou de entrar.
func foto() -> Array:
	var r: Array = []
	for id in cristais:
		r.append([id, cristais[id]["pos"]])
	return r
