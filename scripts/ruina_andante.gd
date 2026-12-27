## Ruína Andante: o andarilho raro de Vaurel. Um pedaço de aldeia caída que se levantou e anda, com um
## sino rachado no peito e brasas nas janelas. Em alguns amanheceres ela surge no fim de uma estrada,
## cruza o mapa contornando a vila e vai embora por outra. É mansa: não luta e ninguém a ataca.
## Quem chega perto toca o sino do peito (E, uma vez por jogador em cada visita): ganha um punhado de
## material e uma chance muito baixa de levar a miniatura dela como mascote (mascotes.gd).
## Quem decide e move é o anfitrião (ou o jogo solo); o convidado recebe posição e estado na foto rápida.
extends Node3D

const Util = preload("res://scripts/util.gd")
const InimigoTripo = preload("res://scripts/inimigo_tripo.gd")

const NOME := "Ruína Andante"
const CHANCE := 0.15
const DIA_MINIMO := 3
const VEL_MIN := 1.8
const VEL_MAX := 3.4
## Parte do dia usada na travessia (o resto é folga para as paradas).
const FRACAO_DIA := 0.8
## Quanto ela fica parada quando alguém toca o sino.
const PAUSA := 5.0
## Raio do contorno em volta da vila (depois das pontes de pedra, antes do mar).
const CONTORNO := [96.0, 104.0, 112.0, 120.0, 128.0]
const PRESENTE := {"brasa": 6, "sal": 4}
const COR := Color(1.0, 0.62, 0.3)

## Alcance do E (main._nearest_station).
var hit_radius := 2.6
var main
var ativa := false
var regiao := ""
## Peers que já tocaram o sino nesta visita.
var tocaram: Array = []
var _rota := PackedVector3Array()
var _alvo := 1
var _vel := VEL_MIN
var _pausa := 0.0
var _modelo: Node3D
var _luz: OmniLight3D
var _t := 0.0
var _meia_volta := 0
## Convidado: posição e giro da última foto.
var _pos_rede := Vector3.ZERO
var _giro_rede := 0.0


func _ready() -> void:
	name = "RuinaAndante"
	visible = false


# ---------------------------------------------------------------- anfitrião

## Ao amanhecer: quase sempre nada; às vezes ela aparece.
func sortear() -> void:
	partir(false)
	if main.day >= DIA_MINIMO and main.rng.randf() < CHANCE:
		surgir()


## Devolve false se não achou caminho (a névoa engoliu as estradas).
func surgir() -> bool:
	var saidas: Array = []
	for t in main.relevo._trilhas:
		if t["vila"] and not main.na_nevoa(t["ate"]):
			saidas.append(t)
	if saidas.size() < 2:
		return false
	var i: int = main.rng.randi() % saidas.size()
	var j: int = (i + 1 + main.rng.randi() % (saidas.size() - 1)) % saidas.size()
	_rota = _montar_rota(saidas[i], saidas[j])
	if _rota.size() < 2:
		return false
	var comp := 0.0
	for k in range(1, _rota.size()):
		comp += _rota[k - 1].distance_to(_rota[k])
	_vel = clampf(comp / maxf(main.duracao_dia() * FRACAO_DIA, 1.0), VEL_MIN, VEL_MAX)
	_alvo = 1
	_pausa = 0.0
	tocaram = []
	regiao = _nome_regiao(_rota[0])
	var p := _rota[0]
	p.y = main.altura(p)
	global_position = p
	rotation.y = Util.yaw_for((_rota[1] - _rota[0]).normalized())
	_mostrar(true)
	main.aviso_para_todos("Algo enorme e manso caminha por %s, a %s.\nÉ a Ruína Andante! Alcance-a antes do anoitecer e toque o sino rachado no peito dela." % [regiao, main.rumo(Vector3.ZERO, p)], true)
	return true


## Para o salvamento: onde ela está, por onde segue e quem já tocou o sino.
func para_salvar() -> Dictionary:
	return {"pos": global_position, "rota": _rota, "alvo": _alvo, "vel": _vel, "tocaram": tocaram.duplicate(), "regiao": regiao} if ativa else {}


func restaurar(d: Dictionary) -> void:
	if main.is_night or d.is_empty() or PackedVector3Array(d["rota"]).size() < 2:
		return
	_rota = PackedVector3Array(d["rota"])
	_alvo = clampi(int(d["alvo"]), 1, _rota.size() - 1)
	_vel = float(d["vel"])
	_pausa = 0.0
	regiao = String(d["regiao"])
	global_position = d["pos"]
	rotation.y = Util.yaw_for((_rota[_alvo] - global_position).normalized())
	_mostrar(true)
	tocaram = Array(d["tocaram"]).filter(func(p): return int(p) == 1)  # convidado que volta recebe outro número


## Vem pela estrada `ida` até perto da vila, contorna e sai pela estrada `volta`.
func _montar_rota(ida: Dictionary, volta: Dictionary) -> PackedVector3Array:
	var melhor := PackedVector3Array()
	var melhor_custo := INF
	for raio in CONTORNO:
		var chega := _trecho(ida, raio)
		var sai := _trecho(volta, raio)
		if chega.is_empty() or sai.is_empty():
			continue
		chega.reverse()
		var a0 := atan2(chega[-1].z, chega[-1].x)
		var a1 := atan2(sai[0].z, sai[0].x)
		for sentido in [1.0, -1.0]:
			var giro := fposmod((a1 - a0) * sentido, TAU)
			var arco := PackedVector3Array()
			var passos := maxi(2, int(giro * raio / 4.0))
			for k in range(1, passos):
				var a: float = a0 + sentido * giro * k / passos
				arco.append(Vector3(cos(a), 0, sin(a)) * raio)
			var custo: float = giro * raio * 0.05 + _estorvo(arco)
			if custo < melhor_custo:
				melhor_custo = custo
				melhor = chega.duplicate()
				melhor.append_array(arco)
				melhor.append_array(sai)
	return melhor


## Pontos da estrada, da altura do contorno até o fim (de dentro para fora).
func _trecho(t: Dictionary, raio: float) -> PackedVector3Array:
	var r := PackedVector3Array()
	var d := 0.0
	while d <= float(t["comp"]):
		var p: Vector3 = main.relevo.ponto_trilha(t, d)[0]
		if p.length() >= raio:
			r.append(p)
		d += 4.0
	return r


## Quanto atrapalha o contorno: água pesa muito, árvores e pedras de coleta pesam um pouco.
func _estorvo(pontos: PackedVector3Array) -> float:
	var custo := 0.0
	for p in pontos:
		if main.em_lago(p, 2.0):
			custo += 40.0
	for r in main.get_tree().get_nodes_in_group("recursos"):
		var c: Vector3 = r.global_position
		if absf(Vector2(c.x, c.z).length() - 112.0) > 24.0:
			continue
		for p in pontos:
			if Util.flat_dist(c, p) < 3.0:
				custo += 3.0
				break
	return custo


func _nome_regiao(p: Vector3) -> String:
	var nome := ""
	var perto := INF
	for r in main.regioes:
		var d := Util.flat_dist(r["centro"], p)
		if d < perto:
			perto = d
			nome = r["nome"]
	return nome


## Anoiteceu, chegou ao fim da estrada ou o dia virou: ela se desmancha em poeira.
func partir(avisar: bool = true) -> void:
	if not ativa:
		return
	_mostrar(false)
	if avisar:
		main.aviso_para_todos("A Ruína Andante voltou a ser só pedra e telha. Quem sabe outro dia.", false)


func interagir(who) -> void:
	if not ativa:
		return
	var peer := int(who.peer_id) if who != main.player else Rede.meu_id()
	if tocaram.has(peer):
		main.hud.toast("O sino rachado ainda vibra. Você já o tocou nesta visita.")
		return
	tocaram.append(peer)
	_pausa = PAUSA
	_badalar()
	for k in PRESENTE:
		Game.coletar(who, k, int(PRESENTE[k]))
	main.hud.toast("O sino rachado canta baixinho. A Ruína Andante deixa cair: %s." % Game.cost_str(PRESENTE))
	main.mascotes.sortear_para(who, "ruina", main.mascotes.CHANCE, main.rng)


func _process(delta: float) -> void:
	if not ativa or main == null:
		return
	_t += delta
	var antes := global_position
	if Rede.cliente():
		if global_position.distance_to(_pos_rede) > 15.0:
			global_position = _pos_rede
		var f := clampf(delta * 8.0, 0.0, 1.0)
		global_position = global_position.lerp(_pos_rede, f)
		rotation.y = lerp_angle(rotation.y, _giro_rede, f)
	elif main.is_night or main.state != "playing":
		partir(main.state == "playing")
		return
	else:
		_caminhar(delta)
	if not ativa:
		return
	var andou := Util.flat_dist(antes, global_position) > 0.2 * delta
	_modelo.acao("andar" if andou else "parado")
	_luz.light_energy = 0.8 + 0.18 * sin(_t * 2.1) + 0.1 * sin(_t * 5.3)
	_pisada(andou)


func _caminhar(delta: float) -> void:
	_pausa -= delta
	if _pausa > 0.0:
		return
	var para := _rota[_alvo] - global_position
	para.y = 0.0
	while para.length() < 0.8:
		_alvo += 1
		if _alvo >= _rota.size():
			partir()
			return
		para = _rota[_alvo] - global_position
		para.y = 0.0
	var p := global_position + para.normalized() * minf(_vel * delta, para.length())
	# o pé acompanha o relevo sem dar solavanco
	p.y = lerpf(global_position.y, main.altura(p), clampf(delta * 5.0, 0.0, 1.0))
	global_position = p
	rotation.y = lerp_angle(rotation.y, Util.yaw_for(para.normalized()), clampf(delta * 1.8, 0.0, 1.0))


# ---------------------------------------------------------------- visual

func _mostrar(sim: bool) -> void:
	if sim == ativa:
		return
	ativa = sim
	if sim:
		if _modelo == null:
			_montar()
		_t = 0.0
	if DisplayServer.get_name() != "headless":
		Fx.burst(global_position + Vector3(0, 2.0, 0), Color(0.62, 0.55, 0.47, 0.8), 26, 3.5, 0.8, 1.6, 0.6)
	visible = sim
	process_mode = Node.PROCESS_MODE_INHERIT


func _montar() -> void:
	_modelo = InimigoTripo.criar(self, "ruina_andante", 1.0, 0.4)
	_luz = OmniLight3D.new()
	_luz.position = Vector3(0, _modelo.altura * 0.55, -_modelo.altura * 0.32)
	_luz.light_color = COR
	_luz.omni_range = 6.5
	_luz.shadow_enabled = false
	add_child(_luz)
	Fx.embers(self, Vector3(0, _modelo.altura * 0.8, 0), 1.2, 12)


## Cada pé que chega ao chão faz um baque surdo e levanta poeira.
func _pisada(andou: bool) -> void:
	# com esqueleto, as duas pisadas caem no começo e no meio do clipe
	var meia := int(_modelo.fase_da_passada() * 2.0) if andou else _meia_volta
	if meia == _meia_volta:
		return
	_meia_volta = meia
	if not andou:
		return
	var lado := -1.0 if meia == 0 else 1.0
	var pe := global_position + global_basis.x * lado * 0.9 - global_basis.z * 0.8
	pe.y = main.altura(pe) + 0.2
	if Util.flat_dist(pe, main.player.global_position) > 60.0:
		return
	Fx.play_em("impacto_pesado", pe, -8.0, 0.06, 0.6)
	Fx.burst(pe, Color(0.6, 0.53, 0.45, 0.6), 7, 1.6, 0.4, 0.9, 0.4)


func _badalar() -> void:
	var peito := global_position + Vector3(0, _modelo.altura * 0.55, 0) - global_basis.z * 1.6
	Fx.play_em("sino", peito, 3.0, 0.02, 0.62)
	Fx.burst(peito, COR, 30, 4.5, 0.11, 1.1, -3.0)


# ---------------------------------------------------------------- E e rede

func estacoes() -> Array:
	return [self] if ativa else []


func texto_prompt() -> String:
	return "O sino rachado ainda vibra" if tocaram.has(Rede.meu_id()) else "F: tocar o sino rachado"


func foto() -> Array:
	return [global_position, rotation.y, tocaram] if ativa else []


func aplicar_rede(d: Array) -> void:
	if d.size() < 3:
		_mostrar(false)
		return
	_pos_rede = d[0]
	_giro_rede = float(d[1])
	if not ativa:
		global_position = _pos_rede
		rotation.y = _giro_rede
		tocaram = Array(d[2])
		_mostrar(true)
	elif Array(d[2]).size() > tocaram.size():
		_badalar()
	tocaram = Array(d[2])
