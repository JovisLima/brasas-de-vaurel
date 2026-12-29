## Marcos: uma construção ou formação grande por bioma, alta o bastante para aparecer de longe e dar
## vontade de ir até lá. Cada um tem um baú no pé, uma luz que o destaca à noite e o nome anunciado na
## primeira vez que o jogador chega perto (daí em diante aparece no minimapa).
## Lugar sorteado pela semente (o mesmo no coop); a colisão é a da própria malha, então dá para passar
## por baixo dos arcos. Os baús entram em main.chests, como os outros (encher e abrir já funcionam).
extends Node

const Util = preload("res://scripts/util.gd")
const Tripo = preload("res://scripts/tripo.gd")
const Modelos = preload("res://scripts/modelos.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const ChestScript = preload("res://scripts/chest.gd")

## Por bioma: modelo, nome, altura em metros, raio do pé (chão livre), quanto enterra, cor da luz, tom
## [saturação, cor] e o que o baú dá; "giro" põe a frente do modelo em +Z e "tomba" o inclina (rad).
const MARCOS := {
	"campina": {"modelo": "mar_sino_gigante", "nome": "Sino Adormecido", "altura": 19.0, "raio": 12.0, "enterra": 1.8, "tomba": 0.78,
		"luz": Color(1.0, 0.72, 0.36), "tom": [0.62, Color(1.35, 1.25, 1.05)], "loot": {"brasa": Vector2i(5, 9), "madeira": Vector2i(6, 10)}},
	"bosque": {"modelo": "mar_carvalho_avo", "nome": "Carvalho-Avó", "altura": 28.0, "raio": 11.0, "enterra": 2.4,
		"luz": Color(1.0, 0.8, 0.45), "tom": [1.0, Color(1.9, 1.75, 1.35)], "loot": {"madeira": Vector2i(12, 18), "brasa": Vector2i(4, 7)}},
	"pedreira": {"modelo": "mar_gigante_pedra", "nome": "Gigante Inacabado", "altura": 24.0, "raio": 11.0, "enterra": 1.6, "giro": -PI / 2.0,
		"luz": Color(1.0, 0.76, 0.5), "loot": {"pedra": Vector2i(12, 18), "brasa": Vector2i(4, 7)}},
	"salinas": {"modelo": "mar_farol_sal", "nome": "Farol de Sal", "altura": 25.0, "raio": 9.0, "enterra": 0.7,
		"luz": Color(1.0, 0.85, 0.62), "tom": [1.0, Color(1.7, 1.6, 1.5)], "loot": {"sal": Vector2i(6, 10), "brasa": Vector2i(4, 7)}},
	"canion": {"modelo": "mar_rocha_arco", "nome": "Arco dos Ecos", "altura": 21.0, "raio": 14.0, "enterra": 1.6,
		"luz": Color(1.0, 0.68, 0.42), "tom": [0.5, Color(1.12, 0.8, 0.62)], "loot": {"pedra": Vector2i(10, 16), "brasa": Vector2i(5, 9)}},
	"cinzas": {"modelo": "mar_rocha_basalto", "nome": "Trono de Basalto", "altura": 20.0, "raio": 12.0, "enterra": 1.2,
		"luz": Color(1.0, 0.42, 0.14), "tom": [0.6, Color(1.0, 0.86, 0.8)], "loot": {"brasa": Vector2i(10, 16), "pedra": Vector2i(6, 10)}},
	"gelo": {"modelo": "mar_navio_gelo", "nome": "Navio Preso no Gelo", "altura": 21.0, "raio": 13.0, "enterra": 0.8,
		"luz": Color(0.55, 0.82, 1.0), "tom": [1.0, Color(1.45, 1.4, 1.35)], "loot": {"sal": Vector2i(4, 8), "brasa": Vector2i(6, 10), "madeira": Vector2i(6, 10)}},
	"charco": {"modelo": "mar_torre_afogada", "nome": "Torre Afogada", "altura": 22.0, "raio": 11.0, "enterra": 1.0,
		"luz": Color(0.62, 1.0, 0.6), "tom": [1.0, Color(2.0, 1.9, 1.6)], "loot": {"madeira": Vector2i(8, 12), "sal": Vector2i(4, 7), "brasa": Vector2i(4, 8)}},
}
## Distância (m) em que o marco é descoberto.
const DESCOBRE := 34.0
const TRIANGULOS := 14000

var main
## bioma -> {"pos", "no", "achado"}
var marcos := {}
var _t := 0.0


func montar() -> void:
	name = "Marcos"
	for r in main.regioes:
		var b := String(r["bioma"])
		if not MARCOS.has(b) or marcos.has(b) or not ResourceLoader.exists("res://assets/modelos/tripo/%s.glb" % MARCOS[b]["modelo"]):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d:marco:%s" % [main.semente, b])
		var p := _lugar(r, rng, float(MARCOS[b]["raio"]))
		if p != Vector3.INF:
			_erguer(b, p, rng)


## Chão plano do mesmo bioma, entre a beira da região e ~75 m dela, longe das trilhas, da rota do
## colosso e do que já está no mapa. Fica com o mais alto dos bons (aparece mais de longe).
func _lugar(r: Dictionary, rng: RandomNumberGenerator, raio: float) -> Vector3:
	var ocupados: Array = main.travessia.pontos_ocupados() + main.ruinas.pontos_ocupados() + main.exploracao.pontos_ocupados()
	var c: Vector3 = r["centro"]
	for aperto in [1.0, 0.7, 0.45]:
		var melhor := Vector3.INF
		var nota := -INF
		for tentativa in 500:
			var a := rng.randf() * TAU
			var d := float(r["raio"]) + rng.randf_range(raio + 4.0, 78.0 if aperto > 0.5 else 110.0)
			var p := c + Vector3(cos(a), 0, sin(a)) * d
			var v := Vector2(p.x, p.z).length()
			if v < main.PLATEAU_RADIUS + 45.0 or v > main.MAPA_RAIO - raio - 14.0:
				continue
			var pl = main.plateau_at(p)
			if pl == null or String(pl["bioma"]) != String(r["bioma"]):
				continue
			if main.dist_trilha(p) < raio + 7.0 * aperto or main.em_lago(p, raio + 4.0) or main.relevo.areia(p) > 0.1:
				continue
			if main.relevo.vulcao != Vector3.ZERO and Util.flat_dist(p, main.relevo.vulcao) < 85.0:
				continue
			var desnivel := _desnivel(p, raio)
			if desnivel > lerpf(4.5, 2.4, aperto) or main.altura(p) < RelevoScript.MAR_NIVEL + 2.5:
				continue
			if _na_rota(p, raio + 6.0):
				continue
			var livre := true
			for o in ocupados:
				if Util.flat_dist(p, o) < raio + 16.0 * aperto:
					livre = false
					break
			if not livre:
				continue
			var n: float = main.altura(p) - desnivel * 2.0
			if n > nota:
				nota = n
				melhor = p
		if melhor != Vector3.INF:
			return melhor
	return Vector3.INF


func _desnivel(p: Vector3, raio: float) -> float:
	var mi: float = main.altura(p)
	var ma := mi
	for i in 12:
		var a := TAU * i / 12.0
		var h: float = main.altura(p + Vector3(cos(a), 0, sin(a)) * raio * (0.55 if i % 2 == 0 else 0.95))
		mi = minf(mi, h)
		ma = maxf(ma, h)
	return ma - mi


## O colosso anda reto entre os pontos da rota (main.rota_do_ninho): nada grande no caminho.
func _na_rota(p: Vector3, folga: float) -> bool:
	for i in main.NINHOS.size():
		var rota: Array = main.rota_do_ninho(i)
		for k in rota.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2(rota[k].x, rota[k].z), Vector2(rota[k + 1].x, rota[k + 1].z))
			if q.distance_to(Vector2(p.x, p.z)) < folga:
				return true
	return false


func _erguer(b: String, p: Vector3, rng: RandomNumberGenerator) -> void:
	var d: Dictionary = MARCOS[b]
	var raio: float = d["raio"]
	var chao: float = main.altura(p)
	for i in 8:
		var a := TAU * i / 8.0
		chao = minf(chao, main.altura(p + Vector3(cos(a), 0, sin(a)) * raio * 0.6))
	var corpo := StaticBody3D.new()
	corpo.name = "Marco_" + b
	corpo.collision_layer = 64
	corpo.collision_mask = 0
	corpo.set_meta("relevo", true)
	main.add_child(corpo)
	corpo.global_position = Vector3(p.x, chao - float(d["enterra"]), p.z)
	# de frente para a trilha mais perto, com um desvio pequeno
	var para := _trilha_perto(p) - p
	corpo.rotation.y = atan2(para.x, para.z) + rng.randf_range(-0.35, 0.35)
	var n := Tripo.objeto(corpo, d["modelo"], Vector3(0, d["altura"], 0), float(d.get("giro", 0.0)), TRIANGULOS)
	if d.has("tomba"):
		n.transform = Transform3D(Basis(Vector3.RIGHT, d["tomba"]) * Basis(Vector3.BACK, float(d["tomba"]) * 0.45), Vector3.ZERO) * n.transform
	if d.has("tom"):
		Tripo.tom(n, d["tom"][0], d["tom"][1])
	var mi := Tripo._malha(n)
	if mi != null:
		mi.visibility_range_end = 0.0
		var forma := Modelos.leve(mi.mesh, 3000).create_trimesh_shape()
		forma.backface_collision = true
		var cs := CollisionShape3D.new()
		cs.shape = forma
		corpo.add_child(cs)
		cs.global_transform = Transform3D(mi.global_transform.basis.orthonormalized(), mi.global_transform.origin)
		# a forma não aceita escala no nó: vai nos próprios vértices
		var esc: Vector3 = mi.global_transform.basis.get_scale()
		var faces: PackedVector3Array = forma.get_faces()
		for i in faces.size():
			faces[i] *= esc
		forma.set_faces(faces)
	var luz := OmniLight3D.new()
	luz.light_color = d["luz"]
	luz.light_energy = 1.8
	luz.omni_range = raio + 9.0
	luz.shadow_enabled = false
	luz.distance_fade_enabled = true
	luz.distance_fade_begin = 90.0
	luz.distance_fade_length = 30.0
	corpo.add_child(luz)
	luz.position = Vector3(0, float(d["enterra"]) + 4.0, raio * 0.75)
	# baú no pé, do lado da trilha
	var frente := corpo.global_transform.basis.z
	var pb := p + frente * (raio + 0.5)
	var chest = ChestScript.new()
	chest.loot = main.Perigo.achados(d["loot"], main.Perigo.grau(b))
	main.add_child(chest)
	chest.set_meta("relevo", true)
	chest.global_position = Vector3(pb.x, main.altura(pb), pb.z)
	chest.rotation.y = corpo.rotation.y
	main.chests.append(chest)
	marcos[b] = {"pos": Vector3(p.x, main.altura(p), p.z), "no": corpo, "achado": false}


func _trilha_perto(p: Vector3) -> Vector3:
	var melhor := Vector3.ZERO
	var dm := INF
	for t in main.relevo._trilhas:
		for q in t["pts"]:
			var dq := Vector2(p.x, p.z).distance_to(q)
			if dq < dm:
				dm = dq
				melhor = Vector3(q.x, 0, q.y)
	return melhor


## Lugares que árvores, pedras, recursos e cantos não podem cobrir (o pé todo de cada marco).
func pontos_ocupados() -> Array:
	var r: Array = []
	for b in marcos:
		var p: Vector3 = marcos[b]["pos"]
		var raio: float = float(MARCOS[b]["raio"]) + 1.0
		var n := int(raio / 2.4)
		for ix in range(-n, n + 1):
			for iz in range(-n, n + 1):
				var q := Vector3(ix * 2.4, 0, iz * 2.4)
				if q.length() <= raio:
					r.append(p + q)
	return r


## Partida retomada: o que já estava descoberto no minimapa não é achado de novo.
func retomar() -> void:
	for b in marcos:
		if main.hud.minimapa.visto(marcos[b]["pos"]):
			marcos[b]["achado"] = true


func _process(delta: float) -> void:
	_t += delta
	if _t < 0.5:
		return
	_t = 0.0
	if main == null or main.player == null or not is_instance_valid(main.player) or main.state != "playing" or main.preparo:
		return
	for b in marcos:
		var m: Dictionary = marcos[b]
		if not m["achado"] and Util.flat_dist(main.player.global_position, m["pos"]) < DESCOBRE:
			m["achado"] = true
			main.hud.toast("Você encontrou: %s" % MARCOS[b]["nome"])


## No minimapa, os marcos já encontrados, cada um com o seu desenho.
func desenhar(mm) -> void:
	for b in marcos:
		if marcos[b]["achado"]:
			mm.icone("marco", marcos[b]["pos"], false, false, Color.WHITE, 1.15, {"desenho": "marco_" + String(b), "rotulo": tr(String(MARCOS[b]["nome"]))})
