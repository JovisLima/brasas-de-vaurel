## Confere as rotas das barcas em muitos mapas de uma vez, sem montar o jogo (uns 4 s por mapa).
## Uso: godot --headless --path . res://tests/barca_rotas.tscn -- de=1 ate=10
extends Node

const Relevo = preload("res://scripts/relevo.gd")
const Travessia = preload("res://scripts/travessia.gd")
const Main = preload("res://scripts/main.gd")
const RotaCaravana = preload("res://scripts/rota_caravana.gd")
const Rota = preload("res://tests/patas_rota.gd")


class Mapa extends Node3D:
	const MAPA_RAIO := Main.MAPA_RAIO
	const MURO_RAIO := Main.MURO_RAIO
	var relevo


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
			var fora: Vector3 = ((r["ate"] - r["de"]) * Vector3(1, 0, 1)).normalized()
			var sobe := maxf(tr.ladeira(r["de"], -fora), tr.ladeira(r["ate"], fora))
			ruins += 1 if sobe > 1.1 else 0
			linha += "  %s %.0f m, vao %.0f%s%s" % [r["id"], r["caminho"][0].get_baked_length(), Vector2(r["de"].x - r["ate"].x, r["de"].z - r["ate"].z).length() - 29.0, " RASPA %.1f" % r["raso"] if ruim else "", (" ALTO %.1f" % alto if alto > 1.2 else "") + (" LADEIRA %.2f" % sobe if sobe > 0.75 else "")]
		print("mapa ", semente, ": ", rotas.size(), " de ", mapa.relevo.ilhas.size() + mapa.relevo.ilhotas.size(), linha)
		var rc := RotaCaravana.new(mapa, tr)
		var t0 := Time.get_ticks_msec()
		if rc.planejar(rotas):
			var anda := 0.0
			for i in rc.terra.size() - 1:
				anda += rc.terra[i].distance_to(rc.terra[i + 1])
			print("   caravana: cais a %.0f m da vila, mar %.0f m%s, a pé %.0f m, medido em %d ms" % [rc.cais.length(), rc.sai.get_baked_length(), " RASPA %.1f" % rc.raso if rc.raso > 0.0 else "", anda, Time.get_ticks_msec() - t0])
			ruins += 1 if rc.raso > 0.0 else 0
		else:
			ruins += 1
			print("   caravana: SEM LUGAR")
		tr.free()
		mapa.free()
	print("ROTAS OK" if ruins == 0 else "ROTAS: %d com defeito" % ruins)
	get_tree().quit(0 if ruins == 0 else 1)
