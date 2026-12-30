## Confere as rotas das barcas em muitos mapas de uma vez, sem montar o jogo (uns 4 s por mapa).
## Uso: godot --headless --path . res://tests/barca_rotas.tscn -- de=1 ate=10
## desenho=1 grava em user:// um mapa visto de cima com as rotas (1 ponto = 2 m).
extends Node

const Relevo = preload("res://scripts/relevo.gd")
const Travessia = preload("res://scripts/travessia.gd")
const Main = preload("res://scripts/main.gd")
const Rota = preload("res://tests/patas_rota.gd")


class Mapa extends Node3D:
	const MAPA_RAIO := Main.MAPA_RAIO
	const MURO_RAIO := Main.MURO_RAIO
	var relevo
	var regioes: Array


func _ready() -> void:
	var op := {"de": 1, "ate": 10}
	for a in OS.get_cmdline_user_args():
		op[a.get_slice("=", 0)] = int(a.get_slice("=", 1))
	var ruins := 0
	for semente in range(op["de"], op["ate"] + 1):
		var rng := RandomNumberGenerator.new()
		rng.seed = semente
		var tracado = Rota.Tracado.new(rng)
		var mapa := Mapa.new()
		mapa.regioes = tracado.regioes
		mapa.relevo = Relevo.new(tracado, semente)
		mapa.relevo.montar(tracado.trilhas, tracado.lagos)
		var tr := Travessia.new()
		tr.main = mapa
		var linha := ""
		var ini := Time.get_ticks_msec()
		tr.preparar()
		var rotas: Array = tr.rotas
		linha += "  (%d ms)" % (Time.get_ticks_msec() - ini)
		for r in rotas:
			var ruim: bool = r["raso"] > 0.0
			ruins += 1 if ruim else 0
			var alto := maxf(mapa.relevo.altura(r["de"]), mapa.relevo.altura(r["ate"])) - Relevo.MAR_NIVEL
			var sobe := maxf(tr.ladeira(r["de"], -r["dir_de"]), tr.ladeira(r["ate"], -r["dir_ate"]))
			ruins += 1 if sobe > 1.1 else 0
			var cruza := ""
			for o in rotas:
				if o != r and _cruzam(r["caminho"][0], o["caminho"][0]):
					cruza += " CRUZA " + o["id"]
			for lado in [["ate", "dir_ate"], ["de", "dir_de"]]:
				# dos cais das ilhas e dos que levam às ilhotas dá para chegar à região mais perto (o da vila fica na trilha)
				var bote: bool = r["dados"].get("bote", false)
				if bote == (lado[0] == "ate"):
					continue
				var pe: Vector3 = r[lado[0]] - r[lado[1]] * 7.0
				var anda := -1.0
				for i in mapa.relevo.terra_de(pe)["regioes"]:
					var m := _a_pe(mapa.relevo, pe, tracado.regioes[i]["centro"])
					anda = m if anda < 0.0 or m > 0.0 and m < anda else anda
				ruins += 1 if anda < 0.0 else 0
				cruza += " (a pé %.0f m)" % anda if anda > 0.0 else " SEM CAMINHO A PÉ"
			linha += "  %s %.0f m, vao %.0f%s%s" % [r["id"], r["caminho"][0].get_baked_length(), Vector2(r["de"].x - r["ate"].x, r["de"].z - r["ate"].z).length() - 29.0, " RASPA %.1f" % r["raso"] if ruim else "", (" ALTO %.1f" % alto if alto > 1.2 else "") + (" LADEIRA %.2f" % sobe if sobe > 0.75 else "")] + cruza
		print("mapa ", semente, ": ", rotas.size(), " de ", mapa.relevo.ilhas.size() + mapa.relevo.ilhotas.size(), linha)
		var rc = tr._sal
		if rc != null:
			var anda := 0.0
			for i in rc.terra.size() - 1:
				anda += rc.terra[i].distance_to(rc.terra[i + 1])
			print("   caravana: cais a %.0f m da vila, mar %.0f m%s, a pé %.0f m" % [rc.cais.length(), rc.sai.get_baked_length(), " RASPA %.1f" % rc.raso if rc.raso > 0.0 else "", anda])
			ruins += 1 if rc.raso > 0.0 else 0
			for o in rotas:
				if _cruzam(o["caminho"][0], rc.sai):
					var berco := INF
					for i in 2:
						var b0: Vector3 = o["caminho"][i].get_point_position(0)
						berco = minf(berco, b0.distance_to(rc.sai.get_closest_point(b0)))
					ruins += 1 if berco < 13.0 else 0
					print("   caravana CRUZA %s, a %.0f m da barca parada" % [o["id"], berco])
		else:
			ruins += 1
			print("   caravana: SEM LUGAR")
		if op.has("desenho"):
			_desenhar(mapa, tr, "user://rotas_%d.png" % semente)
		tr.free()
		mapa.free()
	print("ROTAS OK" if ruins == 0 else "ROTAS: %d com defeito" % ruins)
	get_tree().quit(0 if ruins == 0 else 1)


func _cruzam(a: Curve3D, b: Curve3D) -> bool:
	for p in a.tessellate_even_length(5, 4.0):
		if p.distance_to(b.get_closest_point(p)) < 14.0:
			return true
	return false


## Quanto se anda de `de` até `ate` por chão que o jogador sobe (-1 = não dá).
func _a_pe(relevo, de: Vector3, ate: Vector3) -> float:
	const G := 2.0
	const N := 130
	var a := AStarGrid2D.new()
	a.region = Rect2i(-N, -N, N * 2 + 1, N * 2 + 1)
	a.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	a.update()
	for z in range(-N, N + 1):
		for x in range(-N, N + 1):
			var p := ate + Vector3(x, 0, z) * G
			a.set_point_solid(Vector2i(x, z), relevo.altura(p) < Relevo.MAR_NIVEL + 0.35 or relevo.inclinacao(p) > 0.25)
	var c := Vector2i(roundi((de.x - ate.x) / G), roundi((de.z - ate.z) / G))
	for o in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if a.is_in_boundsv(c + o) and not a.is_point_solid(c + o):
			a.set_point_solid(Vector2i.ZERO, false)
			var l := a.get_id_path(c + o, Vector2i.ZERO)
			return l.size() * G * 1.1 if l.size() > 0 else -1.0
	return -1.0


func _desenhar(mapa: Mapa, tr, arquivo: String) -> void:
	var n := int(Main.MAPA_RAIO)
	var im := Image.create(n, n, false, Image.FORMAT_RGB8)
	for y in n:
		for x in n:
			var h: float = mapa.relevo.altura(Vector3((x - n / 2.0) * 2.0, 0, (y - n / 2.0) * 2.0)) - Relevo.MAR_NIVEL
			im.set_pixel(x, y, Color(0.35, 0.45, 0.3).lerp(Color(0.8, 0.8, 0.7), clampf(h / 25.0, 0.0, 1.0)) if h > 0.0 else Color(0.2, 0.35, 0.55) if h < -0.6 else Color(0.4, 0.6, 0.7))
	var ponto := func(p: Vector3, cor: Color, r: int):
		im.fill_rect(Rect2i(int(p.x / 2.0 + n / 2.0) - r, int(p.z / 2.0 + n / 2.0) - r, r * 2 + 1, r * 2 + 1), cor)
	for t in mapa.relevo._trilhas:
		var d := 0.0
		while d < t["de"].distance_to(t["ate"]):
			ponto.call(mapa.relevo.ponto_trilha(t, d)[0], Color(0.5, 0.35, 0.2), 0)
			d += 2.0
	for r in tr.rotas:
		for i in 2:
			for p in (r["caminho"][i] as Curve3D).get_baked_points():
				ponto.call(p, [Color.YELLOW, Color.ORANGE][i], 0)
		ponto.call(r["de"], Color.RED, 2)
		ponto.call(r["ate"], Color.MAGENTA, 2)
	if tr._sal != null:
		for p in tr._sal.sai.get_baked_points():
			ponto.call(p, Color.WHITE, 0)
	im.save_png(arquivo)
