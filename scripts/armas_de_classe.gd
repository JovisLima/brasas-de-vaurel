## Armas de classe: cada classe tem a sua (Game.OFICIOS "arma"). Ela é a PRIMÁRIA: não se perde, não se troca nem se forja,
## e melhora sozinha quando a forja do Ivo sobe (EVOLUI). Toda arma que se ganhe, compre ou forje é a SECUNDÁRIA.
## Mão e cinto (player.weapon_id e player.arma_b) dizem só qual das duas está em uso: Tab troca, e uma delas é sempre a
## da classe. As regras de quem entra no lugar de quem estão em player.gd (equipar, receber_arma, firmar_arma_da_classe).
## Aqui: qual é de quem, quanto cada uma vale agora e a passiva de cada uma (só no anfitrião ou solo). Movimento, corte e
## efeito ficam em scripts/armas/<id>.gd (fichas.gd); a espada do Baluarte e o cajado do Mago são mais antigos e têm os
## deles em movimentos.gd, vfx_golpes.gd, mago.gd e tiro.gd.
##   marreta_fornalha  Fornalha: põe fogo a cada 3 acertos e fere mais quem queima
##   funda_batedor     Ricochete: a cada 3 pedras, uma quica nos vizinhos
##   cetro_sal         Sal que cura: a cada 4 acertos, você e o aliado mais ferido
##   bastao_andarilho  Pé na estrada: acertar dá velocidade
##   maca_sino         Ressonância: a cada 4 acertos o sino toca e adianta as habilidades
##   machado_gancho    Terreno armado: a cada 4 acertos, estacas em volta do alvo
##   harpa_bardo       Nota viva: a cada 5 notas, cura quem está perto
##   arco_caca         Primeira flecha: fere mais quem está com a vida cheia
extends RefCounted

const Util = preload("res://scripts/util.gd")

## Por nível da forja do Ivo: vezes o dano e quanto a mais de coleta. No nível 2 ela fica um pouco abaixo das raras; no 3,
## um pouco abaixo das lendárias, que ainda trazem as habilidades delas.
const EVOLUI := [{"dano": 1.0, "coleta": 0}, {"dano": 1.9, "coleta": 1}, {"dano": 2.6, "coleta": 2}]

const FORNALHA_CADA := 3
const FORNALHA_TEMPO := 3.0
const FORNALHA_MAIS := 1.25
const RICOCHETE_CADA := 3
const RICOCHETE_RAIO := 5.0
const RICOCHETE_DANO := 0.5
const SAL_CADA := 4
const SAL_RAIO := 9.0
const SAL_CURA := 0.04
## Pé na estrada: quem anda é o computador do jogador, então o bônus nasce em player._sentir_golpe.
const ESTRADA_VEL := 1.12
const ESTRADA_TEMPO := 2.5
const SINO_CADA := 4
const SINO_RAIO := 3.0
const SINO_TONTO := 0.7
const SINO_ADIANTA := 1.0
const ESTACAS_CADA := 4
const ESTACAS_RAIO := 2.2
const ESTACAS_DANO := 0.4
const ESTACAS_PRENDE := 1.0
const NOTA_CADA := 5
const NOTA_RAIO := 7.0
const NOTA_CURA := 0.03
const FLECHA_VIDA := 0.9
const FLECHA_MAIS := 1.5

static var _todas := {}


## A arma da classe `oficio`.
static func de(oficio: String) -> String:
	return String(Game.OFICIOS.get(oficio, {}).get("arma", "maos"))


## `id` é a arma de alguma classe? Essas não se forjam, não se sorteiam e não servem para as outras classes.
static func eh(id: String) -> bool:
	if _todas.is_empty():
		for of in Game.OFICIOS:
			_todas[de(of)] = of
	return _todas.has(id)


## Nível da forja do Ivo na partida de agora (1 fora dela).
static func forja() -> int:
	var main = Rede.main
	if main == null or not is_instance_valid(main) or not "oficinas" in main:
		return 1
	return clampi(int(main.oficinas["ivo"]), 1, EVOLUI.size())


## Dano e coleta de `id` agora: nas de classe, já com o nível da forja. `nivel` = 0 usa o da partida.
static func dano(id: String, nivel: int = 0) -> float:
	var d := float(Game.WEAPONS[id]["dano"])
	return roundf(d * float(EVOLUI[(nivel if nivel > 0 else forja()) - 1]["dano"])) if eh(id) else d


static func coleta(id: String, nivel: int = 0) -> int:
	var c := int(Game.WEAPONS[id]["coleta"])
	return c + int(EVOLUI[(nivel if nivel > 0 else forja()) - 1]["coleta"]) if eh(id) else c


# ---------------------------------------------------------------- passivas

## Mexe no dano do golpe em cada alvo, antes de ele levar.
static func antes(p, alvo: Node3D, dmg: float) -> float:
	match String(p.weapon_id):
		"marreta_fornalha":
			if "queima_left" in alvo and float(alvo.queima_left) > 0.0:
				return dmg * FORNALHA_MAIS
		"arco_caca":
			if float(alvo.health) > float(alvo.max_health) * FLECHA_VIDA:
				_visual(p, "primeira_flecha", alvo.global_position, 1.0)
				return dmg * FLECHA_MAIS
	return dmg


## Depois que o golpe feriu todo mundo. `dmg` é o dano dele num alvo comum.
static func depois(p, acertos: Array, dmg: float) -> void:
	p.hit_count += 1
	var n: int = p.hit_count
	var alvo = acertos[0] if is_instance_valid(acertos[0]) else null
	match String(p.weapon_id):
		"marreta_fornalha":
			if n % FORNALHA_CADA == 0:
				for e in acertos:
					if _vivo(e):
						e.burn(FORNALHA_TEMPO, p)
						_visual(p, "fornalha", e.global_position, 1.0, FORNALHA_TEMPO)
		"funda_batedor":
			if n % RICOCHETE_CADA == 0 and alvo != null:
				var de: Vector3 = alvo.global_position
				var perto := _em_volta(p, de, RICOCHETE_RAIO).filter(func(e): return not e in acertos)
				perto.sort_custom(func(a, b): return Util.flat_dist(a.global_position, de) < Util.flat_dist(b.global_position, de))
				perto = perto.slice(0, 2)
				if perto.is_empty():
					return
				_visual(p, "ricochete", de, 1.0, 0.0, [perto.map(func(e): return e.global_position)])
				for e in perto:
					e.take_hit(dmg * RICOCHETE_DANO, p)
		"cetro_sal":
			if n % SAL_CADA == 0:
				var quem: Array = [p]
				var feridos := _aliados(p, SAL_RAIO).filter(func(q): return q != p and q.health < q.max_health)
				feridos.sort_custom(func(a, b): return a.health / a.max_health < b.health / b.max_health)
				quem += feridos.slice(0, 1)
				_curar(p, quem, SAL_CURA, "sal_que_cura")
		"maca_sino":
			if n % SINO_CADA == 0:
				_visual(p, "ressonancia", p.global_position, SINO_RAIO)
				for e in _em_volta(p, p.global_position, SINO_RAIO):
					e.stun(SINO_TONTO)
				p.skill_cd = maxf(0.0, p.skill_cd - SINO_ADIANTA)
				p.skill2_cd = maxf(0.0, p.skill2_cd - SINO_ADIANTA)
		"machado_gancho":
			if n % ESTACAS_CADA == 0 and alvo != null:
				var onde: Vector3 = alvo.global_position
				_visual(p, "estacas", onde, ESTACAS_RAIO)
				for e in _em_volta(p, onde, ESTACAS_RAIO):
					e.take_hit(dmg * ESTACAS_DANO, p)
					if _vivo(e):
						e.lentidao(ESTACAS_PRENDE, 0.6 if e.is_colossus else 0.05)  # o colosso não fica preso, só mais lento
		"harpa_bardo":
			if n % NOTA_CADA == 0:
				_curar(p, _aliados(p, NOTA_RAIO), NOTA_CURA, "nota_viva")


static func _curar(p, quem: Array, parte: float, tipo: String) -> void:
	var onde: Array = []
	for q in quem:
		if q.receber_cura(q.max_health * parte):
			onde.append(q.global_position)
	if not onde.is_empty():
		_visual(p, tipo, p.global_position, 1.0, 0.0, [onde])


static func _aliados(p, raio: float) -> Array:
	return p.get_tree().get_nodes_in_group("players").filter(func(q): return not q.dead and Util.flat_dist(q.global_position, p.global_position) <= raio)


static func _em_volta(p, onde: Vector3, raio: float) -> Array:
	return Util.no_andar(p.global_position, p.get_tree().get_nodes_in_group("enemies")).filter(func(e): return _vivo(e) and Util.flat_dist(e.global_position, onde) - float(e.hit_radius) < raio)


static func _vivo(e) -> bool:
	return is_instance_valid(e) and e.is_inside_tree() and float(e.health) > 0.0


static func _visual(p, tipo: String, onde: Vector3, raio: float, dura: float = 0.0, extra: Array = []) -> void:
	load("res://scripts/hab_arma.gd").visual(p.main, [tipo, onde, raio, Game.WEAPONS[p.weapon_id]["cor"], dura] + extra, true)
