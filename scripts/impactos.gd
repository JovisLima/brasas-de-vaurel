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
const VfxColossos = preload("res://scripts/vfx_colossos.gd")
const VfxElementos = preload("res://scripts/vfx_elementos.gd")
const GolpesElementais = preload("res://scripts/golpes_elementais.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")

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
func cair(pos: Vector3, raio: float, atraso: float, tipo: String, dano_jogador: float, dano_inimigo: float, quem: Node3D = null, kind: String = "") -> void:
	pos.y = 0.0
	efeito("marca", pos, [tipo, raio, atraso, kind] if kind != "" else [tipo, raio, atraso])
	_caindo += 1
	await get_tree().create_timer(atraso, false).timeout
	_caindo -= 1
	if not is_instance_valid(main) or main.state != "playing":
		return
	if not is_instance_valid(quem):
		quem = null  # quem bateu morreu entre a marca e a queda: o golpe cai assim mesmo
	efeito("impacto", pos, [tipo, raio, kind] if kind != "" else [tipo, raio])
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
			_marca(pos, String(args[0]), float(args[1]), float(args[2]), String(args[3]) if args.size() > 3 else "")
		"colosso":
			# golpes dos colossos (boss.gd/enemy.gd): [acao, raio, kind]
			VfxColossos.rede(main, pos, args)
		"elemento":
			# ataques das variantes elementais (golpes_elementais.gd): o desenho e o empurrão da água
			VfxElementos.mostrar(main, pos, args)
			GolpesElementais.empurrar(main, pos, args)
		"impacto":
			var estrela := String(args[0]) == "estrela"
			var cor := Color(1.0, 0.55, 0.15) if estrela else Color(0.62, 0.55, 0.48)
			if String(args[0]) in ["onda", "sombra"]:
				cor = Color(0.5, 0.38, 0.85)
			if args.size() > 2:
				cor = VfxColossos.cor_aviso(String(args[2]))
			Fx.burst(pos + Vector3(0, 0.6, 0), cor, 26, 7.0, 0.18, 0.7)
			Fx.smoke(pos + Vector3(0, 0.5, 0), 1.6)
			Util.ring(main, pos, cor, float(args[1]) * 1.2)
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
		"eco_carga":
			if Rede.cliente() and is_instance_valid(main.colossus) and main.colossus.kind == "eco":
				main.colossus.eco_carga_left = main.colossus.ECO_CARGA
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


## Círculo vermelho no chão que se fecha até a hora da queda, e a pedra/estrela descendo do céu.
func _marca(pos: Vector3, tipo: String, raio: float, atraso: float, kind: String = "") -> void:
	var raiz := Node3D.new()
	main.add_child(raiz)
	if not main.masmorra.dentro(pos):
		pos.y = main.altura(pos)
	raiz.global_position = pos + Vector3(0, 0.06, 0)
	var estrela := tipo == "estrela"
	# miolo escuro e borda clara que se fecha: lê bem em qualquer chão (cânion laranja, neve, cinzas)
	var disco := Util.mesh(raiz, Util.cyl(raio, raio, 0.04, 28), Color(0.08, 0.03, 0.03, 0.5), Vector3.ZERO)
	var m := disco.material_override as StandardMaterial3D
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var cor_borda := Color(1.0, 0.85, 0.3) if estrela else Color(1.0, 0.35, 0.2)
	if kind != "":
		# golpe de colosso: borda na cor do elemento dele + chão aceso e energia puxada para o centro
		cor_borda = VfxColossos.cor_aviso(kind)
		VfxColossos.aviso(main, pos, raio, atraso, kind)
	elif tipo in ["onda", "sombra"]:
		cor_borda = Color(0.55, 0.4, 0.95)
		VfxColossos.escuridao(main, pos, raio, atraso)
	var fora := MeshInstance3D.new()
	var toro := TorusMesh.new()
	toro.inner_radius = raio - 0.11
	toro.outer_radius = raio
	fora.mesh = toro
	fora.material_override = Util.mat(cor_borda, 2.0)
	raiz.add_child(fora)
	fora.scale = Vector3(1.0, 0.3, 1.0)
	var dentro := MeshInstance3D.new()
	var toro2 := TorusMesh.new()
	toro2.inner_radius = 1.0 - clampf(0.12 / raio, 0.01, 0.12)
	toro2.outer_radius = 1.0
	dentro.mesh = toro2
	dentro.material_override = Util.mat(cor_borda, 2.5)
	raiz.add_child(dentro)
	dentro.scale = Vector3(0.05, 0.3, 0.05)
	if tipo == "golpe" or tipo == "onda":
		# golpe do colosso: o círculo é grande e pega encosta; as bordas aparecem por cima do chão
		raiz.global_position += Vector3(0, 0.3, 0)
		for anel in [fora, dentro]:
			var ma := anel.material_override as StandardMaterial3D
			ma.no_depth_test = true
			ma.render_priority = 1
	if kind != "":
		# cor do colosso: menos emissão para a cor não estourar em branco de dia
		for anel in [fora, dentro]:
			(anel.material_override as StandardMaterial3D).emission_energy_multiplier = 0.35
	for anel in [fora, dentro]:
		var mt := anel.material_override as StandardMaterial3D
		mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mt.albedo_color.a = 0.8
		mt.emission_energy_multiplier = minf(mt.emission_energy_multiplier, 0.9)
	var tw := dentro.create_tween()
	tw.tween_property(dentro, "scale", Vector3(raio, 0.3, raio), atraso)
	# o que cai (o golpe do colosso só marca o chão)
	var bola: MeshInstance3D
	if tipo == "golpe" or tipo == "onda":
		pass
	elif tipo == "sombra":
		bola = Util.mesh(raiz, Util.sphere(0.6), Color(0.18, 0.12, 0.3), Vector3(0, 30.0, 0), 1.2)
	elif estrela:
		bola = Util.mesh(raiz, Util.sphere(0.45), Color(1.0, 0.75, 0.3), Vector3(0, 40.0, 0), 6.0)
		Fx.embers(bola, Vector3.ZERO, 0.4, 16)
	else:
		# o arremesso dos colossos vem na cor do que cada um atira (gelo, lodo, brasa, ferrugem)
		var cor_bola := Color(0.5, 0.45, 0.4) if kind == "" else Color(VfxColossos.paleta(kind)["energia"]).darkened(0.25)
		bola = Util.mesh(raiz, Util.sphere(0.9), cor_bola, Vector3(0, 30.0, 0))
		bola.scale = Vector3(1.0, 0.8, 1.1)
	if bola != null:
		var tb := bola.create_tween()
		tb.tween_property(bola, "position:y", 0.3, atraso).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	get_tree().create_timer(atraso + 0.05, false).timeout.connect(raiz.queue_free)


## Cristal de brasa que a estrela deixa no chão.
func _cristal(pos: Vector3) -> Node3D:
	var raiz := Node3D.new()
	main.add_child(raiz)
	if not main.masmorra.dentro(pos):
		pos.y = main.altura(pos)
	raiz.global_position = pos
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
