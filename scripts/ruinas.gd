## Ruínas no fundo da Geleira do Vento e do Campo de Cinzas: só dá para explorar com o traje certo.
## Cada ruína tem 3 lumes. Acender o primeiro acorda os guardiões e começa a contagem: acenda os 3 antes
## que o tempo acabe (senão eles se apagam). Com os 3 acesos e os guardiões no chão, o relicário abre:
## brasa, sal e uma arma rara que o grupo ainda não tem. Uma vez por temporada cada uma.
## Quem decide é o anfitrião (ou o jogo solo); o convidado recebe o estado na fotografia lenta.
extends Node

const Util = preload("res://scripts/util.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArmaCaidaScript = preload("res://scripts/arma_caida.gd")
const OrbeVfx = preload("res://scripts/orbe_vfx.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")

const RUINAS := {
	"gelo": {"nome": "Santuário de Gelo", "lume": "Lume de Gelo-Azul", "ninho": 2, "cor": Color(0.55, 0.8, 1.0),
		"guardas": ["cuspidor_geada", "cuspidor_geada", "bruto", "rastejante_geada"], "coluna": "nat_coluna", "tom": Color(1.35, 1.6, 1.8)},
	"cinzas": {"nome": "Forja Soterrada", "lume": "Fole da Forja", "ninho": 1, "cor": Color(1.0, 0.55, 0.25),
		"guardas": ["escorinha", "escorinha", "rastejante", "rastejante"], "coluna": "cz_pilar_braseiro", "tom": Color(0.62, 0.57, 0.57)},
}
## Segundos para acender os 3 lumes depois do primeiro.
const TEMPO := 30.0
const RAIO_LUMES := 6.5
const RECOMPENSA := {"brasa": 18, "sal": 10}

var main
## id -> {"estado": quieta|acesa|vencida|saqueada, "acesos": [bool x3], "resta": float, "centro", "lumes", "relicario", "guardas"}
var ruinas := {}


class Ponto extends Node3D:
	var hit_radius := 1.0


func _ready() -> void:
	for id in RUINAS:
		_montar(id)


## Centro da ruína: ao lado do Poço de Névoa do ninho do bioma, no fundo dele.
func centro_de(id: String) -> Vector3:
	var ninho: Dictionary = main.regioes[main.AREAS.size() + int(RUINAS[id]["ninho"])]
	var dir: Vector3 = ninho["dir"]
	return ninho["centro"] + Vector3(-dir.z, 0, dir.x) * 12.0 - dir * 3.0


func _montar(id: String) -> void:
	var def: Dictionary = RUINAS[id]
	var c := centro_de(id)
	var raiz := Node3D.new()
	main.add_child(raiz)
	raiz.global_position = c
	# colunas quebradas em roda e o relicário no meio
	# (eram pilares de castelo da Kenney, que flutuavam no relevo e pareciam caixotes laranja)
	for i in 6:
		var a := TAU * i / 6.0 + 0.3
		var alto := 1.0 if i % 2 == 0 else 0.6
		var pe := Node3D.new()
		raiz.add_child(pe)
		var onde := c + Vector3(cos(a), 0, sin(a)) * 9.5
		# a raiz é assentada no relevo pelo main depois; cada coluna corrige o desnível até ela
		pe.position = Vector3(onde.x - c.x, main.altura(onde) - main.altura(c) - 0.2, onde.z - c.z)
		# coluna e piso com a cara do bioma: pedra de gelo na Geleira, pilares negros com braseiro nas Cinzas
		if def["coluna"] == "nat_coluna":
			Tripo.tom(Tripo.objeto(pe, "nat_coluna", Vector3(1.6, 4.2 * alto, 1.6), a, 1500), 0.0, def["tom"])
		else:
			# malha inteira (3 mil triângulos): a versão leve dela sai cheia de buracos
			Tripo.tom(Tripo.objeto(pe, def["coluna"], Vector3(0, 4.2 * alto, 0), a, 3100), 1.0, Color(2.0, 1.9, 1.9))
	var laje := Tripo.objeto(raiz, "rel_laje_a", Vector3(4.2, 0.4, 4.2), 0.0, 3000)
	laje.position.y -= 0.25
	Tripo.tom(laje, 0.0, def["tom"])
	if id == "cinzas":
		# a forja soterrada da vila que existia ali, meio enterrada na cinza, atrás do relicário
		var fo := Node3D.new()
		raiz.add_child(fo)
		var onde_f := c + Vector3(0, 0, -6.0)
		fo.position = Vector3(0, main.altura(onde_f) - main.altura(c) - 0.3, -6.0)
		Tripo.objeto(fo, "ru_forja_soterrada", Vector3(0, 3.4, 0), 0.0, 6000)
		var brasa := OmniLight3D.new()
		brasa.light_color = Color(1.0, 0.5, 0.2)
		brasa.light_energy = 1.6
		brasa.omni_range = 6.0
		brasa.position = Vector3(0, 1.2, 1.2)
		fo.add_child(brasa)
	var lumes: Array = []
	for i in 3:
		var a := TAU * i / 3.0 + PI / 2.0
		var l := Ponto.new()
		l.set_meta("ruina", id)
		l.set_meta("lume", i)
		main.add_child(l)
		l.global_position = c + Vector3(cos(a), 0, sin(a)) * RAIO_LUMES
		Tripo.peca(l, "ru_lume", 1.43, Vector3.ZERO, a)
		var luz := OmniLight3D.new()
		luz.name = "Luz"
		luz.light_color = def["cor"]
		luz.light_energy = 3.0
		luz.omni_range = 7.0
		luz.position = Vector3(0, 1.4, 0)
		luz.visible = false
		l.add_child(luz)
		# acesa, a orbe paira em cima dos carvões da bacia (a 1,4 m)
		var chama := OrbeVfx.criar(l, "lume", {"cor": def["cor"], "pos": Vector3(0, 2.1, 0), "escala": 1.7})
		chama.name = "Chama"
		chama.visible = false
		Util.sign_label(l, "%s  (F)" % def["lume"], Vector3(0, 3.0, 0)).modulate = def["cor"]
		lumes.append(l)
	var rel := Ponto.new()
	rel.hit_radius = 1.4
	rel.set_meta("ruina", id)
	rel.set_meta("lume", -1)
	main.add_child(rel)
	rel.global_position = c
	Tripo.peca(rel, "pr_bau_raro", 0.85)
	var brilho := OmniLight3D.new()
	brilho.light_color = def["cor"]
	brilho.light_energy = 2.5
	brilho.omni_range = 6.0
	brilho.position = Vector3(0, 1.5, 0)
	rel.add_child(brilho)
	Util.sign_label(rel, "Relicário  (F)", Vector3(0, 1.8, 0)).modulate = def["cor"]
	rel.visible = false
	Util.sign_label(raiz, def["nome"], Vector3(0, 4.5, 0)).modulate = def["cor"]
	ruinas[id] = {"estado": "quieta", "acesos": [false, false, false], "resta": 0.0, "centro": c, "lumes": lumes, "relicario": rel, "guardas": []}


## Pontos que o cenário e os recursos espalhados devem deixar livres.
func pontos_ocupados() -> Array[Vector3]:
	var r: Array[Vector3] = []
	for id in RUINAS:
		var c := centro_de(id)
		r.append(c)
		for raio in [3.5, 6.5, 9.5]:
			for i in 10:
				var a := TAU * i / 10.0
				r.append(c + Vector3(cos(a), 0, sin(a)) * raio)
	return r


func estacoes() -> Array:
	var r: Array = []
	for id in ruinas:
		var d: Dictionary = ruinas[id]
		if d["estado"] == "quieta" or d["estado"] == "acesa":
			for i in 3:
				if not d["acesos"][i]:
					r.append(d["lumes"][i])
		elif d["estado"] == "vencida":
			r.append(d["relicario"])
	return r


func eh_estacao(n) -> bool:
	return n != null and n.has_meta("ruina")


func texto_prompt(n) -> String:
	var id := String(n.get_meta("ruina"))
	if int(n.get_meta("lume")) < 0:
		return "F: abrir o relicário de %s" % RUINAS[id]["nome"]
	return "F: acender o %s" % RUINAS[id]["lume"]


func interagir(_who, n) -> void:
	var id := String(n.get_meta("ruina"))
	var i := int(n.get_meta("lume"))
	if i < 0:
		abrir_relicario(id)
	else:
		acender(id, i)


func acender(id: String, i: int) -> void:
	var d: Dictionary = ruinas[id]
	if d["estado"] != "quieta" and d["estado"] != "acesa":
		return
	if d["acesos"][i]:
		return
	d["acesos"][i] = true
	Fx.play("forja")
	if d["estado"] == "quieta":
		d["estado"] = "acesa"
		d["resta"] = TEMPO
		_acordar_guardas(id)
		main.aviso_para_todos("%s despertou! Acenda os 3 lumes em %d s e derrube os guardiões." % [RUINAS[id]["nome"], int(TEMPO)], false)
	_aplicar_visual(id)
	_conferir(id)


func _acordar_guardas(id: String) -> void:
	var d: Dictionary = ruinas[id]
	var guardas: Array = RUINAS[id]["guardas"]
	# quem sobrou da tentativa anterior continua valendo: só entram os que faltam
	for k in range(mini(_guardas_vivos(id), guardas.size()), guardas.size()):
		var a := TAU * k / guardas.size()
		var pos: Vector3 = d["centro"] + Vector3(cos(a), 0, sin(a)) * 3.5
		pos.y = 0.3
		var e = main.novo_guarda(guardas[k], pos)  # guardam a ruína: não vão atrás da vila
		Festa.surge(main, Vector3(pos.x, main.altura(pos), pos.z))
		d["guardas"].append(e)


func _guardas_vivos(id: String) -> int:
	var n := 0
	for e in ruinas[id]["guardas"]:
		if is_instance_valid(e) and e.health > 0.0:
			n += 1
	return n


func _conferir(id: String) -> void:
	var d: Dictionary = ruinas[id]
	if d["estado"] == "acesa" and not d["acesos"].has(false) and _guardas_vivos(id) == 0:
		d["estado"] = "vencida"
		_aplicar_visual(id)
		Fx.play("sino", -2.0, 0.0)
		main.aviso_para_todos("O relicário de %s se abriu!" % RUINAS[id]["nome"], false)


func abrir_relicario(id: String) -> void:
	var d: Dictionary = ruinas[id]
	if d["estado"] != "vencida":
		return
	d["estado"] = "saqueada"
	Game.unlocks["ruina:" + id] = true  # vai no salvamento: cada relicário é um por temporada
	_aplicar_visual(id)
	var premio: Dictionary = main.Perigo.achados(RECOMPENSA, main.Perigo.grau(main.Perigo.bioma_em(main, d["centro"])))
	for k in premio:
		Game.add(k, premio[k])
	var txt := "Relicário de %s: +%s." % [RUINAS[id]["nome"], Game.cost_str(premio)]
	var arma: String = main.masmorra._arma_rara()
	if arma != "":
		Game.unlocks["arma:" + arma] = true
		var a = ArmaCaidaScript.new()
		a.arma = arma
		main.add_child(a)
		a.global_position = d["relicario"].global_position + Vector3(0, 0, 2.2)
		txt += "\nE uma arma: %s! Pegue com {interact} (ou depois com o Ivo)." % Game.WEAPONS[arma]["nome"]
	else:
		Game.add("brasa", 10)
		txt += "\nE mais 10 de brasa."
	Fx.play("bau")
	main.aviso_para_todos(txt, false)


## Temporada salva: o relicário que já foi aberto continua vazio.
func retomar() -> void:
	for id in ruinas:
		if Game.unlocks.has("ruina:" + id):
			ruinas[id]["estado"] = "saqueada"
			_aplicar_visual(id)


func _process(delta: float) -> void:
	if main == null or Rede.cliente() or main.state != "playing":
		return
	for id in ruinas:
		var d: Dictionary = ruinas[id]
		if d["estado"] != "acesa":
			continue
		if not d["acesos"].has(false):
			_conferir(id)
			continue
		d["resta"] = float(d["resta"]) - delta
		if float(d["resta"]) <= 0.0:
			d["acesos"] = [false, false, false]
			d["estado"] = "quieta"
			d["guardas"] = d["guardas"].filter(func(e): return is_instance_valid(e) and e.health > 0.0)
			_aplicar_visual(id)
			main.aviso_para_todos("Os lumes de %s se apagaram. Tente de novo, mais rápido." % RUINAS[id]["nome"], false)


func _aplicar_visual(id: String) -> void:
	var d: Dictionary = ruinas[id]
	for i in 3:
		var l: Node3D = d["lumes"][i]
		l.get_node("Luz").visible = d["acesos"][i]
		var chama: Node3D = l.get_node("Chama")
		if d["acesos"][i] and not chama.visible:
			chama.nascer()
			Festa.lume(main, l.global_position + Vector3(0, 1.3, 0), RUINAS[id]["cor"])
		chama.visible = d["acesos"][i]
	if d["estado"] == "saqueada" and d["relicario"].visible:
		Festa.relicario(main, d["relicario"].global_position, RUINAS[id]["cor"])
	d["relicario"].visible = d["estado"] == "vencida"


# ---------------------------------------------------------------- rede

func foto() -> Array:
	var r: Array = []
	for id in RUINAS:
		var d: Dictionary = ruinas[id]
		r.append([id, d["estado"], d["acesos"], d["resta"]])
	return r


func aplicar_rede(f: Array) -> void:
	for item in f:
		var id := String(item[0])
		if not ruinas.has(id):
			continue
		var d: Dictionary = ruinas[id]
		d["estado"] = String(item[1])
		d["acesos"] = Array(item[2]).duplicate()
		d["resta"] = float(item[3])
		_aplicar_visual(id)
