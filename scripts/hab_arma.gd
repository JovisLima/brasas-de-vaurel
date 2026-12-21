## Habilidades das armas lendárias: cada uma tem uma Especial (tecla C, com recarga) e uma Suprema
## (tecla Tab), que enche com os golpes (Game.SUPREMA_GOLPES). Umas são de dano, outras de suporte.
## Quem calcula é o anfitrião (ou o jogo solo); o visual vai para os convidados pelo sinal "fx_arma".
extends RefCounted

const Util = preload("res://scripts/util.gd")
const FonteScript = preload("res://scripts/fonte_cura.gd")
const Efeitos = preload("res://scripts/efeitos.gd")
const MagiaProfana = preload("res://scripts/magia_profana.gd")

## Cetro de Brasa Negra (magia profana). [0] = Especial "Orbe Profano", [1] = Suprema "Eclipse Profano".
## acumulo/alcance/vel em s, m, m/s; raio e dano do golpe; escala e raio do visual (conceito); desintegra = s.
const CETRO := "cetro_brasa_negra"
const PROFANO := [
	{"acumulo": 0.6, "alcance": 16.0, "vel": 18.0, "raio": 3.0, "dano": 2.2, "escala": 1.0, "raio_fx": 3.0, "desintegra": 1.4, "tremor": 0.25},
	{"acumulo": 1.0, "alcance": 16.0, "vel": 18.0, "raio": 4.5, "dano": 4.5, "escala": 2.0, "raio_fx": 4.5, "desintegra": 1.8, "tremor": 0.5},
]

## Som de cada efeito (tipo do visual -> [som em Fx, volume dB, afinação]). Toca em toda máquina que desenha o
## efeito (anfitrião e convidados), no lugar dele. Arquivos CC0 em assets/sons/mg_*.ogg (créditos em CREDITOS.md).
const SONS := {
	# Especiais e Supremas das lendárias
	"corte": ["mg_corte_brasa", 0.0, 1.0], "explosao": ["mg_explosao_brasa", 2.0, 1.0],
	"escudo": ["mg_casco", -1.0, 1.0], "muralha": ["mg_muralha", 1.0, 1.0],
	"afundar": ["mg_afundar", 0.0, 1.0], "mare_lodo": ["mg_mare_lodo", 2.0, 1.0],
	"fio_curador": ["mg_fio_curador", -2.0, 1.0], "tear": ["mg_tear", 0.0, 1.0], "cura": ["mg_fio_curador", -3.0, 1.0],
	"coragem": ["mg_coragem", -1.0, 1.0], "dobre": ["mg_dobre", 2.0, 1.0],
	"chuva": ["mg_chuva", -1.0, 1.0], "fonte": ["mg_fonte", -1.0, 1.0],
	# Cetro de Brasa Negra (magia profana)
	"profano_acumulo": ["mg_profano_acumulo", -2.0, 1.0], "profano_orbe": ["mg_profano_orbe", -2.0, 1.0],
	"profano_explosao": ["mg_profano_explosao", 2.0, 1.0], "profano_morte": ["mg_profano_morte", -3.0, 1.0],
	"chama_profana": ["mg_chama_profana", -8.0, 1.0],
	# passivas (comuns, raras e lendárias): mais baixas, porque saem a toda hora
	"chama": ["mg_chama", -9.0, 1.0], "gelo": ["mg_gelo", -6.0, 1.0], "sal": ["mg_sal", -6.0, 1.0],
	"critico": ["mg_critico", -4.0, 1.0], "fio": ["mg_fio", -7.0, 1.0], "respingo": ["mg_respingo", -5.0, 1.0],
	"badalada": ["mg_badalada", -3.0, 1.0], "onda_sal": ["mg_onda_sal", -4.0, 1.0],
}
## Último toque de cada som (ms), para vários alvos no mesmo golpe não empilharem o mesmo som.
static var _som_ms := {}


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
	if not p.remoto and p.weapon_id != CETRO:
		Fx.shake(0.5 if forte else 0.25)
	match p.weapon_id:
		"lamina_sino":
			if forte:
				_area_dano(p, pos, 6.0, dmg * 4.0, 0.0, 0.0, 3.0)
				visual(main, ["explosao", pos, 6.0, cor, 0.0], true)
			else:
				var fim: Vector3 = pos + p.facing * 8.0
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if _dist_linha(e.global_position, pos, fim) < 1.4 + float(e.hit_radius):
						e.take_hit(dmg * 1.6, p)
						e.burn(2.0)
						visual(main, ["chama", e.global_position, 1.0, cor, 2.0], true)
				visual(main, ["corte", pos, 8.0, cor, 0.0, p.facing], true)
		"tenaz_carapacu":
			if forte:
				for q in aliados(p, 8.0):
					q.esquiva_left = 3.0
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if not e.is_colossus and Util.flat_dist(e.global_position, pos) < 10.0:
						e.target = p
						e.retarget_cd = 3.0
				visual(main, ["muralha", pos, 8.0, cor, 3.0], true)
			else:
				for q in aliados(p, 7.0):
					q.protecao = 0.4
					q.protecao_left = 6.0
				visual(main, ["escudo", pos, 7.0, cor, 1.2], true)
		"malho_lodo":
			if forte:
				_area_dano(p, pos, 8.0, dmg * 3.0, 2.0, 0.0, 0.0)
				visual(main, ["mare_lodo", pos, 8.0, Color(0.55, 0.38, 0.2), 2.0], true)
			else:
				_area_dano(p, pos, 4.5, dmg * 1.4, 0.0, 3.0, 0.0)
				visual(main, ["afundar", pos, 4.5, Color(0.55, 0.38, 0.2), 0.0], true)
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
				visual(main, ["tear", pos, 9.0, cor, 0.0], true)
			else:
				for q in aliados(p, 8.0):
					q.health = minf(q.max_health, q.health + q.max_health * 0.25)
				visual(main, ["fio_curador", pos, 8.0, cor, 0.0], true)
		"badalo_arauto":
			if forte:
				for e in p.get_tree().get_nodes_in_group("enemies"):
					if Util.flat_dist(e.global_position, pos) - float(e.hit_radius) < 10.0:
						e.take_hit(dmg * 2.0, p)
						if is_instance_valid(e):
							e.stun(3.0)
				visual(main, ["dobre", pos, 10.0, cor, 3.0], true)
			else:
				for q in aliados(p, 9.0):
					q.buff_left = 8.0
				visual(main, ["coragem", pos, 9.0, Color(1.0, 0.75, 0.3), 0.0], true)
		"maca_fonte":
			if forte:
				fonte(main, pos, 7.0, 10.0, 14.0, 0.3, p)
			else:
				for q in aliados(p, 9.0):
					q.health = minf(q.max_health, q.health + q.max_health * 0.3)
					q.slow_left = 0.0
					q.confused_left = 0.0
				visual(main, ["chuva", pos, 9.0, cor, 1.2], true)
		CETRO:
			_orbe_profano(p, forte, dmg, cor)
	return true


## Orbe Profano / Eclipse Profano. Só no anfitrião (ou solo): acúmulo na ponta do cetro, o orbe voa reto na
## direção `facing` (a lógica anda aqui; o visual voa igual em cada máquina com os mesmos de/ate/vel) e explode no
## primeiro inimigo ou no fim do alcance. Quem morre na explosão se desintegra (enemy.morte_profana).
static func _orbe_profano(p, forte: bool, dmg: float, cor: Color) -> void:
	var c: Dictionary = PROFANO[1 if forte else 0]
	var main = p.main
	var tree: SceneTree = p.get_tree()
	var dir: Vector3 = p.facing
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3(0, 0, 1)
	visual(main, ["profano_acumulo", p.global_position, float(c["escala"]), cor, float(c["acumulo"])], true)
	await tree.create_timer(float(c["acumulo"]), false).timeout
	if not is_instance_valid(p) or p.dead or not p.is_inside_tree() or not is_instance_valid(main):
		return
	var de := ponta_cetro(p)
	var ate: Vector3 = de + dir * float(c["alcance"])
	var vel := float(c["vel"])
	visual(main, ["profano_orbe", de, float(c["escala"]), cor, 0.0, ate, vel], true)
	# voo lógico (mesmo tempo do visual): para no primeiro inimigo que o orbe tocar
	var dur: float = float(c["alcance"]) / vel
	var raio_orbe: float = 0.25 * float(c["escala"]) + 0.2
	var t := 0.0
	var aqui := de
	var alvo = null
	while t < dur and alvo == null:
		await tree.process_frame
		if not is_instance_valid(main):
			return
		if tree.paused:
			continue
		t = minf(dur, t + main.get_process_delta_time())
		aqui = de.lerp(ate, t / dur)
		for e in tree.get_nodes_in_group("enemies"):
			if Util.flat_dist(e.global_position, aqui) < float(e.hit_radius) + raio_orbe:
				alvo = e
				break
	var centro: Vector3 = alvo.global_position if alvo != null else Vector3(aqui.x, main.altura(aqui) if main.has_method("altura") else aqui.y - 1.2, aqui.z)
	visual(main, ["profano_explosao", centro, float(c["raio_fx"]), cor, 0.0, aqui, float(c["escala"]), float(c["tremor"])], true)
	_area_profana(main, p if is_instance_valid(p) else null, centro, float(c["raio"]), dmg * float(c["dano"]), float(c["desintegra"]), cor)


## Dano da explosão profana: marca o inimigo antes do golpe para, se morrer nele, se desintegrar (anfitrião/solo)
## e avisa os convidados ("profano_morte") para eles trocarem o tombo pela desintegração também.
static func _area_profana(main, p, centro: Vector3, raio: float, dano: float, desintegra: float, cor: Color) -> void:
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if Util.flat_dist(e.global_position, centro) - float(e.hit_radius) > raio:
			continue
		var onde: Vector3 = e.global_position
		var colosso: bool = bool(e.get("is_colossus"))
		var marca: bool = "morte_profana" in e and not colosso
		var avisado := false
		if marca:
			e.morte_profana = desintegra
			# provável morte: avisa antes do golpe, para o aviso não chegar ao convidado depois da foto que remove o inimigo
			if float(e.health) <= dano:
				visual(main, ["profano_morte", onde, 1.0, cor, desintegra], true)
				avisado = true
		e.take_hit(dano, p)
		if not is_instance_valid(e) or e.health <= 0.0:
			if marca and not avisado:
				visual(main, ["profano_morte", onde, 1.0, cor, desintegra], true)
		elif marca:
			e.morte_profana = 0.0


## Ponta do cetro na mão de `p` (de onde o orbe sai); sem corpo, à frente do peito. Altura presa entre 0,9 e 1,9 m.
static func ponta_cetro(p) -> Vector3:
	var base: Vector3 = p.global_position
	var r: Vector3 = base + Vector3(0, 1.4, 0) + p.facing * 0.6
	var w = p.get("weapon")
	if w is Node3D and is_instance_valid(w) and (w as Node3D).is_inside_tree():
		r = (w as Node3D).to_global(Vector3(0, 0.95, 0))
	r.y = clampf(r.y, base.y + 0.9, base.y + 1.9)
	return r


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
	som(["fonte", pos, raio, Color(0.4, 1.0, 0.8), dur])
	if Rede.host():
		Rede.a_todos(&"sinal", ["fx_arma", 1, [["fonte", pos, raio, Color(0.4, 1.0, 0.8), dur]]])
	return f


## Efeitos visuais: [tipo, pos, raio, cor, duração, (direção ou ponto)]. `difundir`: o anfitrião manda para os convidados.
## As texturas pintadas ficam em assets/efeitos (scripts/efeitos.gd); a cor de cada arma tinge as brancas.
static func visual(main, a: Array, difundir: bool = false) -> void:
	if difundir and Rede.host():
		Rede.a_todos(&"sinal", ["fx_arma", 1, [a]])
	var tipo := String(a[0])
	var pos: Vector3 = a[1]
	var raio := float(a[2])
	var cor: Color = a[3]
	var dur := float(a[4]) if a.size() > 4 else 0.0
	var claro := cor.lightened(0.35)
	som(a)
	match tipo:
		# --- genéricos ---
		"anel":
			Efeitos.chao(main, pos, "anel_choque", raio, 0.55, claro, true, 0.15)
			Efeitos.particulas(main, pos + Vector3(0, 0.6, 0), "faisca", claro, int(10 + raio * 3), 2.5 + raio * 0.8, 0.35, 0.6, -6.0, true)
		"impacto":
			Efeitos.folha(main, pos + Vector3(0, 1.0, 0), "impacto_4x4", raio * 2.2, 0.32, claro, true)
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "faisca", claro, 8, 5.0, 0.3, 0.35, -10.0, true)
		"critico":
			Efeitos.folha(main, pos + Vector3(0, 1.1, 0), "impacto_4x4", 2.6, 0.3, Color(1.0, 0.8, 0.35), true)
			Efeitos.imagem(main, pos + Vector3(0, 1.3, 0), "estrela", 2.4, 0.4, Color(1.0, 0.75, 0.3), true, 0.3)
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "faisca", Color(1.0, 0.65, 0.2), 14, 6.0, 0.35, 0.45, -10.0, true)
		"chama":
			var alvo = _perto(main, pos)
			if alvo != null:
				Efeitos.presa(alvo, "chama_4x4", 1.0, 1.8, maxf(1.0, dur), Color.WHITE, false, 0.0, true, "fx_chama")
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "brasa", Color(1.0, 0.6, 0.2), 6, 2.0, 0.25, 0.8, 1.5, true, 0.4)
		"tonto":
			var alvo2 = _perto(main, pos)
			if alvo2 != null:
				Efeitos.presa(alvo2, "tontura", _cabeca(alvo2), 1.3, maxf(0.6, dur), claro, true, 1.2, false, "fx_tonto")
		"gelo":
			Efeitos.imagem(main, pos + Vector3(0, 1.1, 0), "floco_gelo", 1.6, 0.45, claro, true, 0.2)
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "floco_gelo", claro, 8, 4.0, 0.3, 0.5, -6.0)
			Efeitos.particulas(main, pos + Vector3(0, 0.6, 0), "fumaca", Color(0.8, 0.9, 1.0, 0.6), 4, 1.2, 1.0, 0.8, 0.5)
			visual(main, ["tonto", pos, 1.0, cor, dur])
		"sal":
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "cristal_sal", claro, 7, 3.5, 0.35, 0.6, -9.0)
			Efeitos.chao(main, pos, "anel_choque", 1.2, 0.35, claro, true, 0.3)
		"marca":
			var alvo3 = _perto(main, pos)
			if alvo3 != null:
				Efeitos.presa(alvo3, "marca_pinca", _cabeca(alvo3) + 0.5, 1.1, maxf(1.0, dur), claro, true, 0.0, false, "fx_marca")
		"respingo":
			Efeitos.folha(main, pos + Vector3(0, 0.9, 0), "respingo_lodo_4x4", raio * 1.3, 0.5)
			Efeitos.chao(main, pos, "lodo", raio, 0.9, Color(1, 1, 1, 0.9), false, 0.3)
			Efeitos.particulas(main, pos + Vector3(0, 0.5, 0), "lodo", Color.WHITE, 8, 4.0, 0.35, 0.55, -12.0)
		"fio":
			var ate: Vector3 = a[5]
			Efeitos.fio(main, pos, ate, claro, 0.5)
			Efeitos.imagem(main, ate + Vector3(0, 1.3, 0), "brilho", 1.2, 0.4, claro, true)
		"onda_sal":
			var dir: Vector3 = a[5]
			Efeitos.faixa(main, pos - dir * 0.5, dir, raio, "onda_sal", 1.6, 2.4, 0.4, Color(1, 1, 1, 0.95), false, 0.6)
			Efeitos.particulas(main, pos + dir * raio * 0.5 + Vector3(0, 0.6, 0), "gota", claro, 10, 3.0, 0.25, 0.5, -10.0, false, 1.2)
		"badalada":
			Efeitos.chao(main, pos, "onda_sino", raio, 0.6, Color(claro, 0.6), true, 0.2)
			Efeitos.chao(main, pos, "anel_choque", raio, 0.45, claro, true, 0.1)
		# --- Especiais e Supremas ---
		"corte":
			var d: Vector3 = a[5]
			Efeitos.faixa(main, pos, d, raio, "corte_arco", 2.8, 2.0, 0.35, claro, true)
			Efeitos.faixa(main, pos - d * 1.2, d, raio, "rastro", 1.2, 3.4, 0.38, cor, true)
			for i in 3:
				Efeitos.particulas(main, pos + d * raio * (0.3 + i * 0.3) + Vector3(0, 1.0, 0), "faisca", claro, 8, 4.0, 0.3, 0.45, -8.0, true)
				Efeitos.particulas(main, pos + d * raio * (0.3 + i * 0.3) + Vector3(0, 1.0, 0), "brasa", cor, 5, 2.0, 0.25, 0.8, 1.0, true)
		"explosao":
			Efeitos.folha(main, pos + Vector3(0, 1.8, 0), "explosao_brasa_4x4", raio * 1.1, 0.9)
			Efeitos.chao(main, pos, "rachadura", raio * 0.9, 2.2, Color.WHITE, false, 0.3, 0.0, 0.12)
			Efeitos.chao(main, pos, "anel_choque", raio, 0.5, claro, true, 0.1)
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "brasa", cor, 30, 7.0, 0.3, 1.0, -5.0, true, 1.0)
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "fumaca", Color(0.4, 0.37, 0.35, 0.7), 8, 2.0, 1.8, 1.4, 0.8, false, 2.0)
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, pos) < raio:
					Efeitos.presa(e, "chama_4x4", 1.0, 1.8, 3.0, Color.WHITE, false, 0.0, true, "fx_chama")
		"escudo", "muralha":
			Efeitos.chao(main, pos, "anel_choque", raio, 0.5, claro, true, 0.15)
			for q in main.get_tree().get_nodes_in_group("players"):
				if not q.dead and Util.flat_dist(q.global_position, pos) < raio:
					Efeitos.bolha_casco(q, cor, maxf(1.5, dur), 1.35 if tipo == "muralha" else 1.15)
					if tipo == "muralha":
						Efeitos.feixe(main, q.global_position, claro, 4.0, 1.0)
			if tipo == "muralha":
				Efeitos.chao(main, pos, "circulo_cura", raio * 0.6, maxf(1.0, dur), Color(cor, 0.45), true, 0.4, 0.15)
		"afundar":
			Efeitos.chao(main, pos, "rachadura", raio, 1.6, Color(0.85, 0.7, 0.55), false, 0.3, 0.0, 0.12)
			Efeitos.folha(main, pos + Vector3(0, 1.0, 0), "respingo_lodo_4x4", raio * 0.9, 0.55)
			Efeitos.particulas(main, pos + Vector3(0, 0.5, 0), "lodo", Color.WHITE, 14, 5.0, 0.4, 0.6, -12.0, false, raio * 0.4)
			Efeitos.particulas(main, pos + Vector3(0, 0.6, 0), "fumaca", Color(0.5, 0.42, 0.33, 0.6), 8, 1.5, 1.4, 1.1, 0.5, false, raio * 0.5)
		"mare_lodo":
			Efeitos.chao(main, pos, "anel_choque", raio, 0.6, Color(0.75, 0.55, 0.32), false, 0.1)
			Efeitos.chao(main, pos, "lodo", raio * 0.8, 1.4, Color(1, 1, 1, 0.9), false, 0.2)
			for i in 8:
				var ang := TAU * i / 8.0
				var ponto: Vector3 = pos + Vector3(cos(ang), 0, sin(ang)) * raio * 0.75
				Efeitos.folha(main, ponto + Vector3(0, 0.9, 0), "respingo_lodo_4x4", 2.4, 0.55)
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, pos) < raio:
					visual(main, ["tonto", e.global_position, 1.0, Color(0.9, 0.75, 0.5), dur])
		"cura", "chuva", "fio_curador", "tear":
			Efeitos.chao(main, pos, "circulo_cura", raio, 1.2, Color(claro, 0.45), true, 0.3, 0.1)
			Efeitos.chao(main, pos, "ondinhas", raio * 0.7, 1.0, Color(claro, 0.4), true, 0.2)
			for q in main.get_tree().get_nodes_in_group("players"):
				if q.dead and tipo != "tear":
					continue
				if Util.flat_dist(q.global_position, pos) >= raio:
					continue
				var qp: Vector3 = q.global_position
				Efeitos.particulas(main, qp + Vector3(0, 1.0, 0), "estrela", claro, 8, 2.0, 0.3, 0.8, 1.5, true, 0.5)
				if tipo == "chuva":
					Efeitos.particulas(main, qp + Vector3(0, 4.0, 0), "gota", claro, 14, 1.0, 0.25, 0.7, -14.0, false, 1.2, 20.0)
				elif tipo in ["fio_curador", "tear"]:
					Efeitos.fio(main, pos, qp, claro, 0.7)
				if tipo == "tear":
					Efeitos.feixe(main, qp, claro, 5.0, 1.4)
		"coragem":
			Efeitos.chao(main, pos, "onda_sino", raio, 0.8, Color(claro, 0.55), true, 0.2)
			for q in main.get_tree().get_nodes_in_group("players"):
				if not q.dead and Util.flat_dist(q.global_position, pos) < raio:
					Efeitos.feixe(main, q.global_position, claro, 3.2, 0.9)
					Efeitos.particulas(main, q.global_position + Vector3(0, 0.8, 0), "brasa", claro, 10, 2.0, 0.25, 1.0, 2.0, true, 0.5)
		"dobre":
			Efeitos.chao(main, pos, "onda_sino", raio * 0.6, 0.55, Color(claro, 0.55), true, 0.15)
			Efeitos.chao(main, pos, "onda_sino", raio, 0.8, Color(claro, 0.55), true, 0.1)
			Efeitos.chao(main, pos, "anel_choque", raio, 0.5, claro, true, 0.1)
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, pos) - float(e.hit_radius) < raio:
					Efeitos.folha(main, e.global_position + Vector3(0, 1.0, 0), "impacto_4x4", 2.0, 0.3, claro, true)
					visual(main, ["tonto", e.global_position, 1.0, cor, dur])
		# --- Cetro de Brasa Negra (magia profana, scripts/magia_profana.gd) ---
		"chama_profana":
			var alvo4 = _perto(main, pos)
			if alvo4 != null:
				Efeitos.presa(alvo4, "chama_4x4", 1.0, 1.6, maxf(1.0, dur), Color(0.85, 0.62, 1.0, 1.0), true, 0.0, true, "fx_chama_profana")
			Efeitos.particulas(main, pos + Vector3(0, 1.0, 0), "faisca", MagiaProfana.ENERGIA, 5, 2.0, 0.2, 0.6, 1.5, true, 0.4)
		"profano_acumulo":
			# preso em quem conjura (o jogador mais perto de `pos`), na ponta do cetro; raio = escala
			var q = _jogador_perto(main, pos)
			if q != null:
				MagiaProfana.acumulo(main, q, q.to_local(ponta_cetro(q)), dur, raio)
		"profano_orbe":
			var o := MagiaProfana.orbe(main, pos, a[5], float(a[6]), raio)
			if o != null:
				o.add_to_group("orbe_profano")
		"profano_explosao":
			# [tipo, centro no chão, raio do visual, cor, 0, onde o orbe estava, escala, tremor]
			var onde: Vector3 = a[5] if a.size() > 5 else pos
			var esc := float(a[6]) if a.size() > 6 else 1.0
			var perto = null
			var dm := 4.0 + 2.0 * esc
			for o2 in main.get_tree().get_nodes_in_group("orbe_profano"):
				var d2: float = (o2 as Node3D).global_position.distance_to(onde)
				if d2 < dm and not o2.has_meta("apagando"):
					dm = d2
					perto = o2
			if perto != null:
				MagiaProfana.apagar_orbe(perto)
			MagiaProfana.explosao(main, pos, raio, esc)
			var nos: Array = []
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if Util.flat_dist(e.global_position, pos) < raio + 1.0:
					nos.append(e.get("modelo"))
			Fx.pausa_acerto(nos, 0.06 * esc + 0.02)
			var eu = main.get("player")
			if eu != null and is_instance_valid(eu) and Util.flat_dist(eu.global_position, pos) < 18.0:
				Fx.shake(float(a[7]) if a.size() > 7 else 0.25)
		"profano_morte":
			# convidado: o inimigo da foto que morreu na magia troca o tombo pela desintegração (main._aplicar_inimigos)
			var rede = main.get("inimigos_rede")
			if rede is Dictionary and not Rede.host():
				var melhor = null
				var md := 2.5
				for id in rede:
					var e2 = rede[id]
					if is_instance_valid(e2) and Util.flat_dist(e2.global_position, pos) < md:
						md = Util.flat_dist(e2.global_position, pos)
						melhor = e2
				if melhor != null:
					melhor.set_meta("morte_profana", dur)
		"fonte":
			var f = FonteScript.new()
			f.main = main
			f.raio = raio
			f.duracao = dur
			f.so_visual = true
			main.add_child(f)
			f.global_position = Vector3(pos.x, pos.y + 0.02, pos.z)


## Toca o som do efeito `a` (mesmo formato do visual) no lugar dele. Efeitos pequenos (passiva da Maça,
## raio < 5 m) saem mais baixos; o acúmulo do Cetro acelera para caber no tempo da carga.
static func som(a: Array) -> void:
	var tipo := String(a[0])
	if not SONS.has(tipo):
		return
	var agora := Time.get_ticks_msec()
	if agora - int(_som_ms.get(tipo, -1000)) < 90:
		return
	_som_ms[tipo] = agora
	var s: Array = SONS[tipo]
	var vol := float(s[1])
	var tom := float(s[2])
	var raio := float(a[2]) if a.size() > 2 else 1.0
	var dur := float(a[4]) if a.size() > 4 else 0.0
	if tipo == "fonte" and raio < 5.0:
		vol -= 6.0
	elif tipo == "profano_acumulo" and dur > 0.0:
		tom = clampf(1.0 / dur, 0.9, 1.5)
	Fx.play_em(String(s[0]), a[1], vol, 0.05, tom)


## O inimigo mais perto de `pos` (para prender chama, tontura e marca nele, também no convidado).
static func _perto(main, pos: Vector3):
	var melhor = null
	var md := 1.6
	for e in main.get_tree().get_nodes_in_group("enemies"):
		var d := Util.flat_dist(e.global_position, pos)
		if d < md:
			md = d
			melhor = e
	return melhor


## O jogador mais perto de `pos` (quem conjurou), a até 2 m.
static func _jogador_perto(main, pos: Vector3):
	var melhor = null
	var md := 2.0
	for q in main.get_tree().get_nodes_in_group("players"):
		var d := Util.flat_dist(q.global_position, pos)
		if d < md:
			md = d
			melhor = q
	return melhor


## Altura do topo da cabeça do inimigo (pela grossura dele: o Enfumado tem raio 0,6).
static func _cabeca(e) -> float:
	return clampf(float(e.get("hit_radius")) / 0.6, 0.6, 5.0) * 2.0 + 0.3
