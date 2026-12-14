## Habilidades das armas lendárias: cada uma tem uma Especial (tecla C, com recarga) e uma Suprema
## (tecla Tab), que enche com os golpes (Game.SUPREMA_GOLPES). Umas são de dano, outras de suporte.
## Quem calcula é o anfitrião (ou o jogo solo); o visual vai para os convidados pelo sinal "fx_arma".
extends RefCounted

const Util = preload("res://scripts/util.gd")
const FonteScript = preload("res://scripts/fonte_cura.gd")


## Tenta usar a Especial (forte = false) ou a Suprema (forte = true). Devolve true se saiu.
static func usar(p, forte: bool) -> bool:
	var w: Dictionary = Game.WEAPONS.get(p.weapon_id, {})
	if not w.has("especial") or p.dead:
		return false
	if forte:
		if p.furia < Game.SUPREMA_GOLPES:
			return false
		p.furia = 0
	else:
		if p.arma_cd > 0.0:
			return false
		p.arma_cd = float(w["especial"]["recarga"])
	var main = p.main
	var dmg: float = float(w["dano"]) * p.damage_mult()
	var pos: Vector3 = p.global_position
	var cor: Color = w["cor"]
	var nome: String = w["suprema" if forte else "especial"]["nome"]
	Fx.float_text(pos + Vector3(0, 2.6, 0), nome + "!", cor.lightened(0.3))
	Fx.play("sino" if forte else "habilidade", 0.0 if forte else -2.0, 0.05)
	if not p.remoto:
		Fx.shake(0.5 if forte else 0.25)
	match p.weapon_id:
		"lamina_sino":
			if forte:
				_area_dano(p, pos, 6.0, dmg * 4.0, 0.0, 0.0, 3.0)
				visual(main, ["anel", pos, 6.0, cor, 0.0], true)
				visual(main, ["anel", pos, 3.5, Color(1.0, 0.85, 0.4), 0.0], true)
			else:
				var fim: Vector3 = pos + p.facing * 8.0
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if _dist_linha(e.global_position, pos, fim) < 1.4 + float(e.hit_radius):
						e.take_hit(dmg * 1.6, p)
						e.burn(2.0)
				visual(main, ["corte", pos, 8.0, cor, 0.0, p.facing], true)
		"tenaz_carapacu":
			if forte:
				for q in aliados(p, 8.0):
					q.esquiva_left = 3.0
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if not e.is_colossus and Util.flat_dist(e.global_position, pos) < 10.0:
						e.target = p
						e.retarget_cd = 3.0
				visual(main, ["anel", pos, 8.0, cor, 0.0], true)
				visual(main, ["escudo", pos, 8.0, cor, 3.0], true)
			else:
				for q in aliados(p, 7.0):
					q.protecao = 0.4
					q.protecao_left = 6.0
				visual(main, ["escudo", pos, 7.0, cor, 1.2], true)
		"malho_lodo":
			if forte:
				_area_dano(p, pos, 8.0, dmg * 3.0, 2.0, 0.0, 0.0)
				visual(main, ["anel", pos, 8.0, Color(0.55, 0.38, 0.2), 0.0], true)
			else:
				_area_dano(p, pos, 4.5, dmg * 1.4, 0.0, 3.0, 0.0)
				visual(main, ["anel", pos, 4.5, Color(0.55, 0.38, 0.2), 0.0], true)
		"fuso_cinza":
			if forte:
				for q in p.get_tree().get_nodes_in_group("players"):
					if q.dead and Util.flat_dist(q.global_position, pos) < 9.0:
						q.revivido_n += 1
						q.levantar()
						if main.diario != null:
							main.diario.anotar(p, "salvos", 1)
				for q in aliados(p, 9.0):
					q.health = minf(q.max_health, q.health + q.max_health * 0.6)
				visual(main, ["cura", pos, 9.0, cor, 0.0], true)
			else:
				for q in aliados(p, 8.0):
					q.health = minf(q.max_health, q.health + q.max_health * 0.25)
				visual(main, ["cura", pos, 8.0, cor, 0.0], true)
		"badalo_arauto":
			if forte:
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if Util.flat_dist(e.global_position, pos) - float(e.hit_radius) < 10.0:
						e.take_hit(dmg * 2.0, p)
						if is_instance_valid(e):
							e.stun(3.0)
				visual(main, ["anel", pos, 10.0, cor, 0.0], true)
				visual(main, ["anel", pos, 6.0, cor, 0.0], true)
			else:
				for q in aliados(p, 9.0):
					q.buff_left = 8.0
				visual(main, ["cura", pos, 9.0, Color(1.0, 0.75, 0.3), 0.0], true)
		"maca_fonte":
			if forte:
				fonte(main, pos, 7.0, 10.0, 14.0, 0.3, p)
			else:
				for q in aliados(p, 9.0):
					q.health = minf(q.max_health, q.health + q.max_health * 0.3)
					q.slow_left = 0.0
					q.confused_left = 0.0
				visual(main, ["chuva", pos, 9.0, cor, 1.2], true)
	return true


## Você e os aliados vivos a até `raio`.
static func aliados(p, raio: float) -> Array:
	var r: Array = []
	for q in p.get_tree().get_nodes_in_group("players"):
		if not q.dead and Util.flat_dist(q.global_position, p.global_position) < raio:
			r.append(q)
	return r


static func _area_dano(p, centro: Vector3, raio: float, dano: float, atordoa: float, lento: float, queima: float) -> void:
	for e in p.get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, centro) - float(e.hit_radius) > raio:
			continue
		e.take_hit(dano, p)
		if not is_instance_valid(e) or e.health <= 0.0:
			continue
		if atordoa > 0.0:
			e.stun(atordoa)
		if lento > 0.0:
			e.lentidao(lento, 0.5)
		if queima > 0.0:
			e.burn(queima)


static func _dist_linha(x: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := Vector2(b.x - a.x, b.z - a.z)
	var ax := Vector2(x.x - a.x, x.z - a.z)
	var t := clampf(ax.dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return (ax - ab * t).length()


## Fonte de cura no chão (passiva e Suprema da Maça). Vai para os convidados como visual.
static func fonte(main, pos: Vector3, raio: float, dur: float, cura: float, protecao: float, dono = null) -> Node3D:
	var f = FonteScript.new()
	f.main = main
	f.raio = raio
	f.duracao = dur
	f.cura = cura
	f.protecao = protecao
	main.add_child(f)
	f.global_position = Vector3(pos.x, pos.y + 0.02, pos.z)
	if Rede.host():
		Rede.sinal.rpc("fx_arma", 1, [["fonte", pos, raio, Color(0.4, 1.0, 0.8), dur]])
	return f


## Efeitos visuais: [tipo, pos, raio, cor, duração, (direção)]. `difundir`: o anfitrião manda para os convidados.
static func visual(main, a: Array, difundir: bool = false) -> void:
	if difundir and Rede.host():
		Rede.sinal.rpc("fx_arma", 1, [a])
	var tipo := String(a[0])
	var pos: Vector3 = a[1]
	var raio := float(a[2])
	var cor: Color = a[3]
	match tipo:
		"anel":
			Util.ring(main, pos, cor, raio)
			Fx.burst(pos + Vector3(0, 0.5, 0), cor, int(14 + raio * 4), 2.0 + raio * 0.8, 0.14, 0.7)
		"cura", "chuva":
			Util.ring(main, pos, cor, raio)
			Fx.burst(pos + Vector3(0, 1.0, 0), cor.lightened(0.3), int(18 + raio * 3), 3.0, 0.1, 0.9)
			for q in main.get_tree().get_nodes_in_group("players"):
				if not q.dead and Util.flat_dist(q.global_position, pos) < raio:
					Fx.burst(q.global_position + Vector3(0, 1.4, 0), cor.lightened(0.4), 10, 2.0, 0.08, 0.6)
		"escudo":
			Util.ring(main, pos, cor, raio)
			for q in main.get_tree().get_nodes_in_group("players"):
				if not q.dead and Util.flat_dist(q.global_position, pos) < raio:
					var bolha := Util.mesh(q, Util.sphere(1.1), Color(cor, 0.25), Vector3(0, 1.0, 0), 1.0)
					var m := bolha.material_override as StandardMaterial3D
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					var tw := bolha.create_tween()
					tw.tween_interval(maxf(0.6, float(a[4])))
					tw.tween_property(bolha, "scale", Vector3.ONE * 0.1, 0.25)
					tw.tween_callback(bolha.queue_free)
		"corte":
			var dir: Vector3 = a[5]
			var lamina := Util.mesh(main, Util.box(Vector3(2.2, 0.08, 0.5)), cor, pos + Vector3(0, 1.0, 0), 4.0)
			lamina.rotation.y = Util.yaw_for(dir) + PI / 2.0
			var tw2 := lamina.create_tween()
			tw2.tween_property(lamina, "global_position", pos + dir * raio + Vector3(0, 1.0, 0), 0.3)
			tw2.tween_callback(lamina.queue_free)
			Fx.burst(pos + dir * raio * 0.5 + Vector3(0, 1.0, 0), cor, 18, 4.0, 0.1, 0.5)
		"fonte":
			var f = FonteScript.new()
			f.main = main
			f.raio = raio
			f.duracao = float(a[4])
			f.so_visual = true
			main.add_child(f)
			f.global_position = Vector3(pos.x, pos.y + 0.02, pos.z)
