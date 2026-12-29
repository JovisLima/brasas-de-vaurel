## Tempo do dia: às vezes o dia amanhece com nevasca, chuva de cinzas, chuva, neblina densa ou vendaval, que vale até o
## próximo amanhecer. Dentro da muralha da vila fica todo mundo abrigado.
## O anfitrião sorteia; os convidados recebem o tempo pela foto do mundo.
## O tempo do dia dá o elemento do colosso da noite (scripts/elementos.gd): por isso, em dia de colosso ele quase
## sempre vira. A trovoada é a chuva com raios: `atual` continua "chuva" (o mapa molha igual) e `trovoada` fica ligada.
extends Node

const Util = preload("res://scripts/util.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const Elementos = preload("res://scripts/elementos.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const VfxElementos = preload("res://scripts/vfx_elementos.gd")
const M = preload("res://scripts/vfx_malhas.gd")
const Agua = preload("res://scripts/vfx_mundo/agua.gd")

const TIPOS := {
	"nevasca": {"nome": "Nevasca", "desde": 3, "clima": "frio",
		"desc": "Fora da muralha faz frio (sem o Traje de Geada, perde vida) e todos andam 15% mais devagar. A neve cobre o mapa e os lagos congelam: dá para andar em cima.",
		"neblina": 2.2, "ceu": Color(0.8, 0.84, 0.9)},
	"chuva_cinzas": {"nome": "Chuva de Cinzas", "desde": 6, "clima": "calor",
		"desc": "Cai cinza quente: fora da muralha, sem o Traje de Brasa, perde vida. Cada Enfumado deixa +1 brasa. Os lagos secam e o fogo pega no mato e na vila: apague com {interact}.",
		"neblina": 1.8, "ceu": Color(0.75, 0.55, 0.45)},
	"chuva": {"nome": "Chuva", "desde": 3, "clima": "",
		"desc": "Apaga as queimadas e também as chamas da vila: as torres atiram sem fogo, com menos dano. Os moradores vão para casa e os vigias, molhados, atacam mais devagar.",
		"neblina": 1.6, "ceu": Color(0.68, 0.73, 0.8)},
	"neblina": {"nome": "Neblina Densa", "desde": 2, "clima": "",
		"desc": "Quase não se vê nada, mas os Enfumados também enxergam pouco: dá para passar perto sem ser notado.",
		"neblina": 5.0, "ceu": Color(0.78, 0.8, 0.84)},
	"vendaval": {"nome": "Vendaval de Poeira", "desde": 4, "clima": "",
		"desc": "O vento levanta a terra seca e descobre os veios: cada golpe de ferramenta numa pedra rende +1.",
		"neblina": 3.4, "ceu": Color(1.14, 0.87, 0.53)},
}
const TROVOADA := {"nome": "Trovoada", "ceu": Color(0.52, 0.55, 0.66),
	"desc": "Chuva com raios: apaga as queimadas e as chamas da vila, como qualquer chuva, mas o que sobe da névoa num dia assim vem carregado."}
const CHANCE := 0.4
const CHANCE_COLOSSO := 0.8
## Segundos entre um relâmpago e outro na trovoada.
const RELAMPAGOS := Vector2(8.0, 20.0)
## Vida por segundo que a nevasca e a chuva de cinzas tiram fora da muralha, sem o traje certo.
const DANO := 1.5
## Riscos de chuva na qualidade Alta (Média 75%, Baixa 50%).
const PINGOS := 3600
const COR_CHUVA := Color(0.72, 0.8, 0.88)
const VEL_NEVASCA := 0.85
## Para onde o vendaval sopra (m/s): o rumo do vento que já balança as árvores (fosco_corpo.gdshaderinc).
const VENTO := Vector3(13.0, -0.6, 9.5)
## Grãos de areia e lençóis de poeira do vendaval na qualidade Alta.
const GRAOS := 1500
const LENCOIS := 28
const COR_POEIRA := Color(0.8, 0.63, 0.41)
const COR_AREIA := Color(0.95, 0.79, 0.54)
const FLOCOS := 3000
## O que cai em cada tempo (parâmetros do flocos.gdshader). A neve corre com o vento; a cinza desce devagar, com brasa na beira.
const QUEDAS := {
	"nevasca": {"cor": Color(0.93, 0.96, 1.0), "vento": Vector3(5.0, -3.1, 2.4), "tamanho": Vector2(0.08, 0.19), "balanca": 0.5, "cinza": 0.0},
	"chuva_cinzas": {"cor": Color(0.27, 0.245, 0.24), "vento": Vector3(0.9, -1.15, 0.5), "tamanho": Vector2(0.08, 0.2), "balanca": 0.7, "cinza": 1.0},
}
const BANCOS := 16
const COR_BRUMA := Color(0.8, 0.82, 0.85)
const COR_BRUMA_NOITE := Color(0.23, 0.26, 0.36)
## Fração dos relâmpagos que cai à vista.
const RAIO_PERTO := 0.45
const AGGRO_NEBLINA := 0.55

var main
var atual := ""
## Chuva com raios (só com `atual` == "chuva").
var trovoada := false
var _ultimo := ""
var _raio_em := 6.0
var _clarao: DirectionalLight3D
var _t := 0.0
## Neve ou cinza que cai (flocos.gdshader) e os bancos de bruma da neblina densa.
var _flocos: MultiMeshInstance3D
var _nevando := 0.0
var _qual_floco := ""
var _bruma: MultiMeshInstance3D
var _enevoa := 0.0
var _qual_bruma := ""
## Falso na Fenda, que é coberta: lá dentro não cai nada.
var _aberto := true
var _chuva: MultiMeshInstance3D
var _areia: MultiMeshInstance3D
var _lencois: MultiMeshInstance3D
## Força do vendaval agora, de 0 a 1 (a grama também se curva por ela).
var sopro := 0.0
var _claro := 1.0


func _ready() -> void:
	_montar_chuva()
	_montar_poeira()
	_flocos = _desenho("res://scripts/flocos.gdshader", FLOCOS, {"ruidos": load("res://assets/efeitos/vfx_ruidos.png")})
	_bruma = _desenho("res://scripts/poeira_vento.gdshader", BANCOS, {"vento": Vector3(1.0, 0.0, 0.6), "corre": 0.12,
		"caixa": Vector3(64.0, 1.5, 52.0), "ruidos": load("res://assets/efeitos/vfx_ruidos.png")})
	# clarão dos relâmpagos: apagado (e fora da conta de luz) entre um e outro
	_clarao = DirectionalLight3D.new()
	_clarao.light_color = Color(0.72, 0.8, 1.0)
	_clarao.rotation_degrees = Vector3(-55.0, 130.0, 0)
	_clarao.shadow_enabled = false
	_clarao.visible = false
	add_child(_clarao)


## A chuva: PINGOS riscos num desenho só, movidos pelo shader (chuva.gdshader).
func _montar_chuva() -> void:
	_chuva = _desenho("res://scripts/chuva.gdshader", PINGOS)


## O vendaval: grãos que correm de lado (o desenho da chuva, deitado) e lençóis de poeira por cima do chão.
func _montar_poeira() -> void:
	_areia = _desenho("res://scripts/chuva.gdshader", GRAOS, {"queda": VENTO, "caixa": Vector3(46.0, 9.0, 38.0),
		"grosso": 0.035, "tamanho": Vector2(0.3, 0.9), "opaco": 0.9})
	_lencois = _desenho("res://scripts/poeira_vento.gdshader", LENCOIS, {"vento": VENTO,
		"ruidos": load("res://assets/efeitos/vfx_ruidos.png")})


## `qtd` cópias de uma folha num desenho só; quem as espalha e move é o shader, em volta de `centro`.
func _desenho(shader: String, qtd: int, valores: Dictionary = {}) -> MultiMeshInstance3D:
	var folha := QuadMesh.new()
	var mat := ShaderMaterial.new()
	mat.shader = load(shader)
	for k in valores:
		mat.set_shader_parameter(k, valores[k])
	folha.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = folha
	mm.instance_count = qtd
	var d := MultiMeshInstance3D.new()
	d.multimesh = mm
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# o shader põe as cópias em volta do jogador: a caixa real não é a delas
	d.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 1000, 10000))
	d.visible = false
	add_child(d)
	return d


## Leva um desenho para `centro`, com `forca` de 0 a 1 (0 = escondido).
func _levar(d: MultiMeshInstance3D, qtd: int, centro: Vector3, forca: float, cor: Color) -> void:
	d.visible = forca > 0.01 and _aberto
	if not d.visible:
		return
	d.multimesh.visible_instance_count = int(qtd * float(Qualidade.DADOS[Qualidade.atual()]["particulas"]))
	var mat := (d.multimesh.mesh as QuadMesh).material as ShaderMaterial
	mat.set_shader_parameter("centro", centro)
	mat.set_shader_parameter("forca", forca)
	mat.set_shader_parameter("cor", cor)


## Neve e cinza chegam e vão embora aos poucos; a que está caindo termina de cair antes da outra.
func _nevar(delta: float) -> void:
	var quer := atual if QUEDAS.has(atual) else ""
	if quer != "" and quer != _qual_floco and _nevando <= 0.01:
		_qual_floco = quer
		var mat := (_flocos.multimesh.mesh as QuadMesh).material as ShaderMaterial
		for k in QUEDAS[quer]:
			mat.set_shader_parameter(k, QUEDAS[quer][k])
	_nevando = move_toward(_nevando, 1.0 if quer != "" and quer == _qual_floco else 0.0, delta * 0.5)
	if _qual_floco != "":
		_levar(_flocos, FLOCOS, main.player.global_position + Vector3(0, 5.5, -1.0), _nevando, QUEDAS[_qual_floco]["cor"])


## Na neblina densa, bancos de bruma rasteira passam devagar; na nevasca, a neve solta corre rente ao chão com o vento.
func _enevoar(delta: float) -> void:
	_enevoa = move_toward(_enevoa, 0.75 if atual == "neblina" else 0.5 if atual == "nevasca" else 0.0, delta * 0.2)
	if atual != "" and atual != _qual_bruma and _enevoa < 0.05:
		_qual_bruma = atual
		var mat := (_bruma.multimesh.mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("vento", QUEDAS["nevasca"]["vento"] if atual == "nevasca" else Vector3(1.0, 0.0, 0.6))
		mat.set_shader_parameter("corre", 0.55 if atual == "nevasca" else 0.12)
	_levar(_bruma, BANCOS, main.player.global_position + Vector3(0, -0.2, 0), _enevoa, COR_BRUMA_NOITE.lerp(COR_BRUMA, _claro * 2.0 - 1.0))


## A chuva acompanha o jogador e engrossa junto com o clima do mapa.
func _chover() -> void:
	var f: float = main.clima.chuva if main.clima != null else (1.0 if atual == "chuva" else 0.0)
	_levar(_chuva, PINGOS, main.player.global_position + Vector3(0, 6.0, -1.0), f, COR_CHUVA)


## O vendaval chega e vai embora aos poucos, e a poeira escurece junto com a noite.
func _ventar(delta: float) -> void:
	sopro = move_toward(sopro, 1.0 if atual == "vendaval" else 0.0, delta * 0.35)
	_claro = move_toward(_claro, 0.5 if main.is_night else 1.0, delta * 0.3)
	var aqui: Vector3 = main.player.global_position
	_levar(_areia, GRAOS, aqui + Vector3(0, 4.2, -1.0), sopro, COR_AREIA * _claro)
	_levar(_lencois, LENCOIS, aqui, sopro, COR_POEIRA * _claro)


## Trovoada: de vez em quando o céu clareia (dois pulsos curtos e fracos) e o trovão chega depois. Às vezes o raio cai ali
## perto, à vista, e o trovão vem quase junto. Só visual e som, cada computador com o seu.
func _relampejar(delta: float) -> void:
	if not trovoada or not _chuva.visible or main.montando:
		return
	_raio_em -= delta
	if _raio_em > 0.0:
		return
	_raio_em = randf_range(RELAMPAGOS.x, RELAMPAGOS.y)
	_clarao.visible = true
	# o raio desenhado no céu cai mais ou menos para onde a câmera olha
	var olha: Vector3 = -main.camera.global_basis.z
	main.ceu_pintado.mirar_raio(Vector2(olha.x, olha.z).rotated(randf_range(-0.7, 0.7)), randf() * 50.0)
	var tw := _clarao.create_tween()
	tw.tween_property(_clarao, "light_energy", 0.9, 0.05).from(0.0)
	tw.tween_property(_clarao, "light_energy", 0.25, 0.09)
	tw.tween_property(_clarao, "light_energy", 0.65, 0.05)
	tw.tween_property(_clarao, "light_energy", 0.0, 0.5)
	tw.tween_callback(_clarao.hide)
	var perto := randf() < RAIO_PERTO and _raio_cai()
	get_tree().create_timer(randf_range(0.1, 0.25) if perto else randf_range(0.5, 2.0), false).timeout.connect(func(): Fx.play("trovao", -4.0 if perto else -7.0, 0.12))


## Um raio que cai à vista do jogador, fora da vila e longe dele o bastante para não parecer golpe. Falso: não achou lugar.
func _raio_cai() -> bool:
	var eu: Vector3 = main.player.global_position
	for i in 6:
		var a := randf_range(-1.0, 1.0)
		var p := eu + Vector3(sin(a), 0, -cos(a)) * randf_range(7.5, 11.0)
		if Util.flat_dist(p, Vector3.ZERO) < main.MURO_RAIO + 3.0:
			continue
		var chao: float = main.altura(p)
		p.y = maxf(chao, RelevoScript.MAR_NIVEL)
		var pal := Elementos.paleta("raio")
		VfxElementos.raio(main, p, pal, {"de": Vector3(randf_range(-5.0, 5.0), 18.0, randf_range(-7.0, -1.0)), "largo": 0.85, "torto": 1.7, "dura": 0.42})
		if p.y > chao + 0.05:
			Agua.respingo(main, p, 2.4)
		else:
			M.clarao(main, p, 2.0, pal, {"luz": 0.0, "tinge": 0.75, "dura": 0.55})
			M.faiscas(main, p + Vector3(0, 0.3, 0), 1.6, pal, {"qtd": 14, "cor_luz": pal["acento"]})
			M.poeira(main, p, 1.4, pal, {"qtd": 8, "atraso": 0.05})
		return true
	return false


func nome() -> String:
	return String(_dados()["nome"]) if TIPOS.has(atual) else ""


func texto() -> String:
	return "Tempo: %s. %s" % [_dados()["nome"], _dados()["desc"]] if TIPOS.has(atual) else ""


func _dados() -> Dictionary:
	return TROVOADA if trovoada else TIPOS[atual]


## O tempo de agora como `definir` o entende (salvamento e coop): "trovoada" no lugar de "chuva" com raios.
func codigo() -> String:
	return "trovoada" if trovoada else atual


## Anfitrião: sorteia o tempo do dia que começa (nunca o mesmo duas vezes seguidas). Em dia de colosso valem todos,
## para o colosso da noite poder vir em qualquer elemento.
func sortear(dia: int, rng: RandomNumberGenerator) -> void:
	var de_colosso: bool = main != null and String(main.chefe_da_noite(dia)) in Elementos.NOME_VARIANTE
	if rng.randf() >= (CHANCE_COLOSSO if de_colosso else CHANCE):
		definir("")
		return
	var ops: Array = []
	for id in TIPOS:
		if (de_colosso or dia >= int(TIPOS[id]["desde"])) and id != _ultimo:
			ops.append(id)
			if id == "chuva":
				ops.append("trovoada")
	definir(ops[rng.randi() % ops.size()] if not ops.is_empty() else "")


## `id`: um de TIPOS, "trovoada" ou "" (tempo limpo).
func definir(id: String) -> void:
	trovoada = id == "trovoada"
	if trovoada:
		id = "chuva"
	if id != "" and not TIPOS.has(id):
		id = ""
	atual = id
	if id != "":
		_ultimo = id


## Quanto a neblina engrossa (1 = normal).
func neblina() -> float:
	return float(TIPOS[atual]["neblina"]) if TIPOS.has(atual) else 1.0


## Força do relâmpago agora, de 0 a 1 (o céu clareia junto com o mapa).
func relampago() -> float:
	return clampf(_clarao.light_energy / 0.9, 0.0, 1.0) if _clarao.visible else 0.0


## Cor da névoa e do horizonte neste tempo. O desenho do céu de cada um está em scripts/ceu.gd.
func ceu(base: Color) -> Color:
	return base * _dados()["ceu"] if TIPOS.has(atual) else base


func vel() -> float:
	return VEL_NEVASCA if atual == "nevasca" else 1.0


func aggro() -> float:
	return AGGRO_NEBLINA if atual == "neblina" else 1.0


func brasa_extra() -> int:
	return 1 if atual == "chuva_cinzas" else 0


## Pedra a mais por golpe de ferramenta numa rocha.
func pedra_extra() -> int:
	return 1 if atual == "vendaval" else 0


## O clima (frio/calor) que o tempo traz para este ponto: só fora da muralha da vila.
func clima_em(pos: Vector3) -> String:
	if not TIPOS.has(atual):
		return ""
	if Util.flat_dist(pos, Vector3.ZERO) < main.MURO_RAIO + 1.0:
		return ""
	return String(TIPOS[atual]["clima"])


func _process(delta: float) -> void:
	if main == null or main.player == null:
		return
	var aqui: Vector3 = main.player.global_position
	_aberto = not main.masmorra.dentro(aqui)
	_chover()
	_ventar(delta)
	_nevar(delta)
	_enevoar(delta)
	_relampejar(delta)
	if Rede.cliente() or main.state != "playing" or main.preparo or atual == "":
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.mist_left > 0.0 or main.masmorra.dentro(p.global_position):
			continue
		var c := clima_em(p.global_position)
		if c == "" or main.protegido(p, c) or main.pets.segura(p, c) or main.clima_em(p.global_position) != "":
			continue  # dentro de um bioma frio/quente, quem manda é o clima do bioma
		p.take_damage(DANO)
