## Colossos da temporada. Cada um tem um ponto fraco, como no roteiro:
## - Carapaçu: a concha absorve o dano até rachar; depois a carne fica exposta.
## - Mãe-Lodo: se divide em filhotes ao perder vida, a menos que esteja seca pelo fogo; deixa lama que atrasa.
## - Tecelão de Cinza: invulnerável enquanto houver fios-âncora; puxa Enfumados de qualquer lado.
## - Arauto de Ferrugem: o sino desafinado inverte os controles; afinar no Sino-Brasa (F) o deixa vulnerável.
## - Eco-de-Pedra: gigante da Garganta dos Ecos. Arremessa pedregulhos (círculo no chão antes de cair)
##   e carrega o Rugido-Eco; um golpe pelas costas durante a carga o deixa atordoado e exposto (dano em dobro).
##   Se ninguém interromper, a onda fere e atrasa todo mundo em volta.
## - O Silêncio (chefe final, noite 20): apaga as luzes e o som e luta em três atos.
##   Ato 1, o Véu: só pode ser ferido depois de tocar o sino reforjado 4 vezes (F); a Onda Muda
##   (círculo no chão) fere quem fica perto. Ato 2 (2/3 da vida), os Sinos Mudos: três sinos negros
##   brotam em volta dele; enquanto houver um de pé ele leva só 20% do dano e se refaz devagar, e
##   lágrimas de sombra caem sobre o grupo. Ato 3 (1/3 da vida), a Última Badalada: enfurece, o véu
##   volta (mais 2 toques do sino) e ele chama Enfumados. Mais vida no coop (+35% por jogador a mais).
## No tempo de um elemento (chuva, trovoada, nevasca, cinzas, neblina) sobe a variante dele: "Carapaçu de Água"
## (ver `variante` e scripts/elementos.gd).
## Os outros têm duas fases: com metade da vida eles se enfurecem (mais rápidos e fortes) e a defesa
## própria de cada um volta em parte. E todos têm um ponto fraco brilhando nas costas: golpes por trás
## dão +50% de dano, então vale cercar o colosso em vez de bater só de frente.
extends "res://scripts/enemy.gd"

const AnchorScript = preload("res://scripts/anchor.gd")
const MudScript = preload("res://scripts/mud.gd")
const GolpesColossos = preload("res://scripts/golpes_colossos.gd")
const MarcoScript = preload("res://scripts/marco.gd")
const PonteMagica = preload("res://scripts/ponte_magica.gd")
const RelevoScriptBoss = preload("res://scripts/relevo.gd")
const PeleElemental = preload("res://scripts/pele_elemental.gd")
const GolpesElementais = preload("res://scripts/golpes_elementais.gd")
const LutaColosso = preload("res://scripts/luta_colosso.gd")
const VfxGolpes = preload("res://scripts/vfx_golpes/base.gd")

const NAMES := {
	"carapacu": "Carapaçu", "mae_lodo": "Mãe-Lodo", "tecelao": "O Tecelão de Cinza",
	"arauto": "Arauto de Ferrugem", "silencio": "O Silêncio", "eco": "Eco-de-Pedra",
	"sentinela": "Sentinela do Sino Velho",
}

## Variante elemental que o tempo do dia trouxe ("" = o colosso de sempre). Muda o nome, as fraquezas, as cores dos
## efeitos (kind_fx) e a aparência. Quem cria o colosso põe antes do add_child; o convidado recebe em aplicar_rede.
var variante := "":
	set(v):
		if v == variante or (v != "" and not Elementos.existe(v)):
			return
		variante = v
		elemento = v if v != "" else Elementos.do_inimigo(kind)
		if is_inside_tree():
			PeleElemental.vestir(self)
			_cor_do_facho()

var shell_hp := 0.0
var shell_max := 400.0
var shell: Node3D
var dry_left := 0.0
var splits_done := 0
var divide_falta := false  # vai se dividir assim que acabar o golpe em curso
var mud_cd := 5.0
var anchors: Array = []
var summon_cd := 6.0
## Eco-de-Pedra: quanto falta para o Rugido-Eco sair e a janela em que fica exposto.
var eco_carga_left := 0.0
var exposto_left := 0.0
var toll_cd := 9.0
var tuned_left := 0.0
var shield := 0
var warn_cd := 0.0
## Caminho até o Sino-Brasa (pontos no chão). Enquanto houver pontos, o colosso caminha por eles,
## a não ser que um jogador chegue perto: aí ele se vira para lutar.
var rota: Array = []
## Ponte de magia sobre o mar (ponte_magica.gd) que ele está atravessando agora, e quando olhar de novo.
var _ponte: Node3D = null
var _ponte_cd := 0.0
var _olhou_o_mar := false
var marco: Node3D
var _facho: ShaderMaterial
var quedas := 0
## Tempo parado sem conseguir avançar na rota.
var _preso_t := 0.0
var _perto_do_ponto := INF  # o mais perto que chegou do próximo ponto da rota
var _saltos := 0  # seguidos, sem sair do lugar
var _saltou_a := INF  # distância até o ponto logo depois do último salto
const SALTO := 5.0
## 1 = normal; 2 = enfurecido (abaixo de metade da vida).
var fase := 1
var ponto_fraco: MeshInstance3D
const MULT_PONTO_FRACO := 1.5
const FASE2_VIDA := 0.5
## O Silêncio: vida em que começam os atos 2 e 3, e o que acontece neles.
const SILENCIO_ATO2 := 0.66
const SILENCIO_ATO3 := 0.33
const SINO_MUDO_REDUZ := 0.2
const SINO_MUDO_CURA := 0.004  # fração da vida por segundo enquanto houver Sino Mudo de pé
const SILENCIO_COOP := 0.35  # vida a mais por jogador além do primeiro
const ATOS := {1: "Ato 1: o Véu", 2: "Ato 2: os Sinos Mudos", 3: "Ato 3: a Última Badalada"}
var chamar_cd := 6.0
## Golpe que passa na frente do que ele estiver fazendo: a fúria e a troca de ato não esperam.
var interrompe := ""
## A forma mais forte, chamada para a prova final de um pet (mascotes.gd): mais vida e dano (main._spawn_boss), outro nome
## e o corpo aceso por dentro desde o começo.
var prova := false
const PROVA_ACESO := 0.45
## Quanto a fúria já acendeu o corpo (0 a 1): sobe na hora em que a animação dela estoura, não no golpe que a provocou.
var _furia_k := 0.0
var _virando := false
var _onda_avisada := false


func boss_name() -> String:
	var nome := Elementos.nome_do_colosso(kind, NAMES[kind], variante)
	return "%s, desperto" % nome if prova else nome


func kind_fx() -> String:
	return Elementos.kind_fx(kind, variante)


## O facho que se vê de longe já diz qual elemento vem.
func _cor_do_facho() -> void:
	if _facho != null:
		_facho.set_shader_parameter("cor", Color(1.0, 0.42, 0.22) if variante == "" else Elementos.paleta(variante)["energia"])


## Golpes próprios deste colosso (golpes_colossos.gd): escolha, tempo, dano e rede.
var luta: LutaColosso


## Enfurecido: fase 2 dos colossos comuns, ato 3 do Silêncio.
func enfurecido() -> bool:
	return fase == (3 if kind == "silencio" else 2)


func _ready() -> void:
	super._ready()
	luta = LutaColosso.new(self)
	PeleElemental.vestir(self)
	if variante != "" and not Rede.cliente():
		elementais = GolpesElementais.new()
		elementais.name = "GolpesElementais"
		add_child(elementais)
		elementais.montar(self, variante)
	# sobe as margens do vau quando atravessa o mar
	floor_max_angle = deg_to_rad(65.0)
	var s: float = KINDS[kind]["escala"]
	aggro_range = 14.0
	if not rota.is_empty():
		marco = MarcoScript.new()
		main.add_child(marco)
		marco.global_position = rota[0]
	# facho de névoa acesa sobre o colosso: dá para ver de longe onde ele está
	# (começa acima da cabeça: em volta do corpo, o vermelho tingia o modelo inteiro)
	var facho := Util.mesh(self, Util.cyl(1.1, 1.7, 70.0, 16), Color.WHITE, Vector3(0, 35.0 + 2.2 * s, 0))
	_facho = ShaderMaterial.new()
	_facho.shader = load("res://scripts/facho.gdshader")
	_facho.set_shader_parameter("ruidos", VfxGolpes.Malhas._tex("vfx_ruidos"))
	facho.material_override = _facho
	_cor_do_facho()
	# sem tampas: de cima, o disco do pé aparecia como um corte reto
	(facho.mesh as CylinderMesh).cap_top = false
	(facho.mesh as CylinderMesh).cap_bottom = false
	(facho.mesh as CylinderMesh).rings = 14
	facho.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# ponto fraco: uma brasa exposta nas costas (o modelo olha para -Z, então as costas ficam em +Z).
	# Os colossos do Tripo trazem a brasa no próprio modelo (scripts/inimigo_tripo.gd).
	if not _tripo():
		ponto_fraco = Util.mesh(visual, Util.sphere(0.16 * s), Color(1.0, 0.5, 0.12), Vector3(0, 1.3 * s, 0.5 * s), 1.4)
	match kind:
		"carapacu":
			# uma torre em ruínas servindo de concha
			shell_hp = shell_max
			_montar_concha()
		"tecelao":
			if not Rede.cliente():
				(func():
					if not _retomado:
						_spawn_anchors()).call_deferred()
		"arauto":
			# o sino desafinado que ele carrega (o modelo do Tripo já tem)
			if not _tripo():
				Util.mesh(visual, Util.cyl(0.5, 0.9, 1.0), Color(0.6, 0.4, 0.2), Vector3(1.9, 3.4, -0.6), 0.5)
		"eco":
			# pedras do cânion grudadas nos ombros e nas costas, com veios de brasa (só sem o modelo do Tripo)
			for i in (0 if _tripo() else 5):
				var a := -1.0 + 0.5 * i
				var r := Util.mesh(visual, Util.box(Vector3(0.9, 0.7, 0.8)), Color(0.55, 0.46, 0.38), Vector3(a * 1.5, 4.6 + 0.3 * sin(i * 1.7), 0.6 + 0.2 * cos(i * 2.1)))
				r.rotation = Vector3(0.3 * sin(i), 0.5 * i, 0.2 * cos(i))
			if not _tripo():
				Util.mesh(visual, Util.box(Vector3(2.6, 0.12, 0.12)), Color(1.0, 0.45, 0.15), Vector3(0, 4.1, 0.9), 2.0)
		"sentinela":
			# armadura de pedra do Sino Velho com um badalo de bronze (só sem o modelo do Tripo)
			if not _tripo():
				Util.mesh(visual, Util.cyl(0.5, 0.9, 1.0), Color(0.75, 0.55, 0.25), Vector3(1.9, 3.2, -0.6), 0.8)
			for i in (0 if _tripo() else 4):
				var r := Util.mesh(visual, Util.box(Vector3(0.8, 0.5, 0.7)), Color(0.62, 0.58, 0.52), Vector3(-1.2 + 0.8 * i, 4.4, 0.4))
				r.rotation = Vector3(0.2 * i, 0.4 * i, 0.1)
		"silencio":
			shield = 4
			if _tripo():
				return  # o dragão já solta sombra da ponta das asas; o véu escuro esconderia o modelo
			var veil := Util.mesh(visual, Util.sphere(3.4), Color(0.0, 0.0, 0.0, 0.3), Vector3(0, 3.4, 0))
			var veil_mat := veil.material_override as StandardMaterial3D
			veil_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _pick_target() -> Node3D:
	if has_meta("arena"):
		# na Arena: só quem está lá dentro com ele
		var melhor: Node3D = null
		var dmin := 40.0
		for p in get_tree().get_nodes_in_group("players"):
			if p.dead or absf(p.global_position.y - global_position.y) > 20.0:
				continue
			var d := Util.flat_dist(p.global_position, global_position)
			if d < dmin:
				dmin = d
				melhor = p
		return melhor
	var portao = _portao_na_frente()
	if portao != null:
		return portao
	# fora da Arena o colosso só quer o Sino-Brasa: segue a rota até a vila e vai direto ao sino,
	# sem desviar para perseguir ninguém (quem estiver no caminho leva o golpe: _golpe_no_caminho)
	if not rota.is_empty() and is_instance_valid(marco):
		return marco
	if is_instance_valid(main.bell) and main.bell.health > 0.0:
		return main.bell
	return super._pick_target()


## O portão fica no caminho dele e a portaria é menor que ele: chegando à muralha, para e bate até ela desabar,
## mesmo com as folhas abertas. Depois passa pelo vão, por cima do entulho.
func _portao_na_frente() -> Node3D:
	if rota.size() > 1 or main.masmorra.dentro(global_position):
		return null
	var raio := Vector2(global_position.x, global_position.z).length()
	if raio < main.MURO_RAIO or raio > main.MURO_RAIO + 40.0:
		return null
	var g = _portao_perto()
	return g if g != null and not g.caido() else null


## Raio do corpo sólido (m).
func shape_raio() -> float:
	return 0.4 * float(KINDS[kind]["escala"])


## A portaria desabou na frente dele: espera o entulho assentar antes de passar.
func esperar_queda(tempo: float) -> void:
	parado_left = maxf(parado_left, tempo)
	attack_cd = maxf(attack_cd, tempo)
	retarget_cd = 0.0


## Bate em quem estiver ao alcance enquanto anda, sem parar nem mudar de rumo.
func _golpe_no_caminho() -> void:
	if attack_cd <= 0.0 and livre() and not luta.tentar(false):
		attack_cd = 0.2


var golpe := ""
## Ataques da variante elemental (golpes_elementais.gd), no lugar do arremesso e da pancada em área. Null no colosso de
## sempre e nos convidados.
var elementais: Node


## No meio de um golpe grande (parado): não emenda outro.
func _ocupado() -> bool:
	return parado_left > 0.0 or eco_carga_left > 0.0


## Pode começar um golpe agora: nem preparando, nem se recompondo, nem tonto.
func livre() -> bool:
	return health > 0.0 and windup_left <= 0.0 and stun_left <= 0.0 and not _ocupado()


## Passo durante o preparo: nos golpes de corpo inteiro, é o do clipe, para dentro do golpe.
func _passo_no_preparo() -> Vector3:
	return luta.andar()


## Todas as máquinas: começou o golpe `nome`, que bate daqui a `tempo` s.
func golpe_visual(nome: String, tempo: float) -> void:
	Combate.brilho_preparo(body_mesh, tempo, 0.3 if nome == "rugido" else 0.12, VfxColossos.paleta(kind_fx())["energia"])
	if nome == "rugido" and not Rede.cliente():
		eco_carga_left = tempo
		_avisar_todos("O Eco-de-Pedra puxa o ar para o Rugido-Eco! Golpeie as costas dele para interromper, ou saia do círculo.")
	elif nome == "onda_muda" and not _onda_avisada and not Rede.cliente():
		_onda_avisada = true
		_avisar_todos("O Silêncio puxa o som do mundo: saia do círculo antes da Onda Muda!")


## Anfitrião: o golpe `nome` acabou de bater (o que ele faz além do dano).
func ao_bater(nome: String, zonas: Array = []) -> void:
	for q in GolpesColossos.pocas(luta.kit.get(nome, {}), zonas):
		_por_poca(q["pos"], q["raio"], q["vida"], q["t"])
	if nome == "rugido":
		eco_carga_left = 0.0
	elif nome == "invocar" and kind == "tecelao":
		_pescar()
	elif nome == "invocar" and kind == "silencio":
		_abrir_a_noite(zonas)
	elif nome == "toll":
		_toll()
	elif nome == "dividir":
		_split(zonas)


## Lentidão da poça (o desenho é de cada máquina).
func _por_poca(pos: Vector3, raio: float, vida: float, espera: float = 0.0) -> void:
	var mud = MudScript.new()
	mud.radius = raio
	mud.left = vida
	mud.espera = espera
	main.add_child(mud)
	mud.global_position = Vector3(pos.x, global_position.y, pos.z)


## O Tecelão puxa três Enfumados da névoa: cada um sobe do chão por uma linha.
func _pescar() -> void:
	for i in 3:
		if has_meta("arena"):
			var a := randf() * TAU
			_da_arena(main._make_enemy("enfumado", global_position + Vector3(cos(a), 0.3, sin(a)) * 6.0))
		else:
			main._spawn_enemy(false)
		var novo: Node3D = get_tree().get_nodes_in_group("enemies")[-1]
		if novo != self and main.get("impactos") != null:
			main.impactos.efeito("colosso_fio", novo.global_position, [kind_fx()])


## Anfitrião: o golpe `nome` pegou o jogador `p`.
func ao_acertar(nome: String, p: Node3D) -> void:
	if nome == "rugido":
		p.slow_left = maxf(p.slow_left, 2.5)


## Jogador mais perto dentro de `raio`, ou null.
func _jogador_perto(raio: float, longe_de: float = 0.0) -> Node3D:
	var melhor: Node3D = null
	var dmin := raio
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if p.dead:
			continue
		var d := Util.flat_dist(p.global_position, global_position) - float(p.hit_radius)
		if d < dmin and d >= longe_de:
			dmin = d
			melhor = p
	return melhor


## Quanto o corpo teria de virar para ficar de frente para `para`.
func _giro_ate(para: Vector3) -> float:
	para.y = 0.0
	return wrapf(Util.yaw_for(para.normalized()) - visual.rotation.y, -PI, PI) if para.length() > 0.1 else 0.0


func _telegraph() -> void:
	if _ocupado():
		windup_left = 0.0
		attack_cd = 0.2
		return
	if not luta.tentar(true):
		windup_left = 0.0
		attack_cd = 0.3


func _strike() -> void:
	Combate.apagar_preparo(body_mesh)
	luta.bater()


## Animação de golpe aqui e nos convidados. `corpo`: o corpo inteiro (ele está plantado); senão, por cima da
## passada. `ate`: segundos até acertar. `solta`: nos golpes do kit, em quantos segundos ele já pode sair andando.
func _animar(clipe: String, ate: float, giro: float = 0.0, momento: float = 0.55, corpo: bool = false, solta: float = 0.0) -> void:
	animar_golpe(clipe, ate, giro, momento, corpo, solta)
	if Rede.host():
		Rede.a_todos(&"efeito", ["colosso_anim", global_position, [get_instance_id(), clipe, ate, giro, momento, corpo, solta]])


func animar_golpe(clipe: String, ate: float, giro: float, momento: float, corpo: bool, solta: float) -> void:
	if not _tripo():
		Modelos.tocar_monstro(modelo, "atacar")
	elif corpo:
		modelo.especial(clipe, ate / momento, solta)
	else:
		modelo.golpe_andando(clipe, ate, giro, momento)


func stun(seconds: float, origem: String = "") -> void:
	super.stun(seconds, origem)
	eco_carga_left = 0.0
	parado_left = 0.0
	luta.parar()
	if elementais != null:
		elementais.interromper()
	if enfurecido() and not _virando and health > 0.0:
		visual.scale = Vector3.ONE * 1.1  # o tamanho da fúria (a tontura dos outros volta ao normal)


# ---------------------------------------------------------------- corpo sem trancos
## O modelo segue a altura do corpo com um instante de atraso: degrau do terreno vira subida, não pulo.
var _alt_visual := INF
## Quanto o modelo ainda está atrás do corpo depois de sair de um buraco (_saltar).
var _atraso := Vector3.ZERO
var _atraso_vel := 0.0


func _firmar_visual(delta: float) -> void:
	_atraso = _atraso.move_toward(Vector3.ZERO, _atraso_vel * delta)
	var y := global_position.y
	if _alt_visual == INF or absf(_alt_visual - y) > 4.0:
		_alt_visual = y
	_alt_visual = clampf(lerpf(_alt_visual, y, 1.0 - exp(-7.0 * delta)), y - 0.6, y + 0.6)
	visual.position.y = _alt_visual - y + _atraso.y
	visual.position.x = _atraso.x
	visual.position.z = _atraso.z
	if eco_carga_left > 0.0:
		visual.position.x += sin(eco_carga_left * 40.0) * 0.05


## Avança no caminho; se cair na névoa, sobe de novo no próximo ponto.
func _seguir_rota() -> void:
	if main.masmorra.dentro(global_position):
		return
	if global_position.y < main.altura(global_position) - 8.0:
		var volta: Vector3 = rota[0] if not rota.is_empty() else main.bell.global_position + Vector3(0, 0, 8)
		global_position = Vector3(volta.x, main.altura(volta) + 0.5, volta.z)
		velocity = Vector3.ZERO
		quedas += 1
		Inimigos.colosso_chega(main, global_position, VfxColossos.paleta(kind_fx()), 4.5)
	if rota.is_empty():
		return
	# preso num buraco ou numa margem íngreme: mede o quanto avançou até o próximo ponto, não a velocidade (no
	# fundo de uma vala ele escorrega de um lado para o outro sem sair do lugar). Cada salto que não resolve
	# deixa o seguinte mais comprido
	var falta := Util.flat_dist(global_position, rota[0])
	if target != marco or falta < _perto_do_ponto - 1.0:
		if falta < _saltou_a - SALTO * 2.0:
			_saltos = 0  # andou bem depois do último salto
		_perto_do_ponto = falta
		_preso_t = 0.0
	elif stun_left <= 0.0 and windup_left <= 0.0 and not _ocupado():
		_preso_t += get_physics_process_delta_time()
		if _preso_t > 3.0:
			_preso_t = 0.0
			_saltos = mini(_saltos + 1, 6)
			_saltar(minf(SALTO * _saltos, falta))
			_saltou_a = Util.flat_dist(global_position, rota[0])
	# o braço comprido o faz parar antes do ponto: conta como chegado de onde ele pararia
	if Util.flat_dist(global_position, rota[0]) < reach + float(marco.hit_radius) + 0.5:
		rota.pop_front()
		_perto_do_ponto = INF
		_saltos = 0
		_saltou_a = INF
		if rota.is_empty():
			if is_instance_valid(marco):
				marco.queue_free()
			retarget_cd = 0.0
		else:
			marco.global_position = rota[0]


func _exit_tree() -> void:
	if luta != null:
		VfxGolpes.cancela(luta._preparo)
	if _ponte != null and is_instance_valid(_ponte):
		_ponte.desfazer(8.0 if health <= 0.5 else 0.0)  # morto, o corpo dele ainda se desfaz em cima dela
	if is_instance_valid(marco):
		marco.queue_free()
	if kind == "silencio":
		_soltar_sinos_mudos()


## Sobe `passo` metros à frente, na direção do próximo ponto da rota (se ali é mar, no primeiro chão depois).
func _saltar(passo: float) -> void:
	var rumo: Vector3 = rota[0] - global_position
	rumo.y = 0.0
	var ate := rumo.length()
	rumo = rumo.normalized()
	var d := passo
	while d < minf(passo + 30.0, ate) and main.relevo != null and main.relevo.no_mar(global_position + rumo * d):
		d += 1.0
	if main.relevo != null and main.relevo.no_mar(global_position + rumo * d):
		d = minf(SALTO, ate)  # mar largo: só chega na beira, e a ponte faz o resto
	var pulo := global_position + rumo * d
	var antes := visual.global_position
	global_position = Vector3(pulo.x, main.altura(pulo) + 0.15, pulo.z)
	velocity = Vector3.ZERO
	# o corpo já está lá na frente; o modelo vem atrás a passo largo, em vez de aparecer de repente
	_alt_visual = global_position.y
	_atraso = antes - global_position
	_atraso_vel = maxf(5.0, _atraso.length() / 2.5)


## Chegou na beira do mar: conjura uma ponte de magia até a outra terra; do outro lado, ela some.
## Só onde ele pensa (anfitrião ou solo): o convidado recebe as pontas em aplicar_rede e monta a dele. O guardião da Arena
## fica fora: ela é debaixo do mapa, e o mar que há por cima não é caminho dele.
func _ponte_no_mar(delta: float) -> void:
	_ponte_cd -= delta
	if _ponte_cd > 0.0 or has_meta("arena") or main == null or main.relevo == null or main.relevo.ilhas.is_empty():
		return
	_ponte_cd = 0.25
	var relevo = main.relevo
	if _ponte != null and is_instance_valid(_ponte):
		# passou do fim (ou se afastou muito): desfaz
		var ate: Vector3 = _ponte.ate
		var de: Vector3 = _ponte.de
		var eixo := Vector2(ate.x - de.x, ate.z - de.z)
		var k := Vector2(global_position.x - de.x, global_position.z - de.z).dot(eixo.normalized())
		if k > eixo.length() - 1.0 or Util.flat_dist(global_position, (de + ate) * 0.5) > eixo.length() * 0.5 + 25.0:
			_ponte.desfazer()
			_ponte = null
		return
	# partida retomada no meio da travessia: ele nasce em cima do mar, e a ponte já está de pé
	var no_meio: bool = relevo.no_mar(global_position) and not _olhou_o_mar
	_olhou_o_mar = true
	if relevo.no_mar(global_position) and not no_meio:
		return
	# para onde ele vai: o próximo ponto da rota, ou o Sino
	var alvo_r: Vector3 = rota[0] if not rota.is_empty() else main.bell.global_position
	var dir := alvo_r - global_position
	dir.y = 0.0
	if dir.length() < 1.0:
		return
	dir = dir.normalized()
	var s: float = KINDS[kind]["escala"]
	var olhar := 2.5 + 1.2 * s
	if not no_meio and not relevo.no_mar(global_position + dir * olhar):
		return
	var t := _terra_firme(dir, 0.0 if no_meio else olhar)
	var atras := _terra_firme(-dir, 0.0) + 0.5 if no_meio else -maxf(0.5, olhar - 2.5)
	if t < 0.0 or (no_meio and atras < 0.5):
		return
	var inicio := global_position - dir * atras
	var fim := global_position + dir * (t + 2.0)
	inicio.y = main.altura(inicio)
	fim.y = main.altura(fim)
	var base := RelevoScriptBoss.MAR_NIVEL + 0.9
	inicio.y = maxf(inicio.y, base)
	fim.y = maxf(fim.y, base)
	_conjurar_ponte(inicio, fim, 60.0 if no_meio else 0.0)
	if no_meio:
		global_position.y = _ponte.altura_em(global_position) + 0.1
		velocity = Vector3.ZERO


## A quantos metros dele, para `dir`, a terra volta (três metros seguidos fora do mar); -1 se não volta. Olha a partir de `de`.
func _terra_firme(dir: Vector3, de: float) -> float:
	var t := de
	var seco := 0
	while t < 320.0:
		seco = 0 if main.relevo.no_mar(global_position + dir * t) else seco + 1
		if seco >= 3:
			return t
		t += 1.0
	return -1.0


## `idade`: segundos que ela já tem (0 = sobe agora).
func _conjurar_ponte(de: Vector3, ate: Vector3, idade: float) -> void:
	_ponte = PonteMagica.new()
	_ponte.de = de
	_ponte.ate = ate
	_ponte.pal = VfxColossos.paleta(kind_fx())
	_ponte.idade = idade
	main.add_child(_ponte)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_ponte_no_mar(delta)
	if health <= 0.0:
		return
	_seguir_rota()
	luta.processar(delta)
	_golpe_no_caminho()
	if elementais != null:
		elementais.passo(delta)
	_firmar_visual(delta)
	warn_cd -= delta
	dry_left -= delta
	tuned_left -= delta
	if interrompe != "" and stun_left <= 0.0 and not Rede.cliente():
		_interromper()
	match kind:
		"mae_lodo":
			mud_cd -= delta
			if mud_cd <= 0.0:
				# o lodo que pinga dela enquanto anda (os golpes deixam as poças deles: campo "poca" do kit)
				mud_cd = 15.0 if fase == 1 else 7.0
				_por_poca(global_position, 2.6, 14.0)
				if main.get("impactos") != null:
					main.impactos.efeito("colosso_poca", global_position, [kind_fx(), 2.6, 14.0])
			if divide_falta and livre():
				divide_falta = false
				luta.comecar("dividir", self, false)
		"tecelao":
			summon_cd -= delta
			if summon_cd <= 0.0 and _anchors_alive() > 0 and livre():
				# três a cada 12 s: o mesmo tanto que dois a cada 8 s, com menos paradas
				summon_cd = 12.0
				luta.comecar("invocar", self, false)
		"arauto":
			toll_cd -= delta
			if toll_cd <= 0.0 and livre():
				toll_cd = 10.0 if fase == 1 else 6.0
				luta.comecar("toll", self, false)
		"eco":
			exposto_left -= delta
			eco_carga_left = windup_left if luta.golpe == "rugido" else 0.0
		"silencio":
			_silencio_process(delta)


func burn(seconds: float, de = null) -> void:
	super.burn(seconds, de)
	if kind == "mae_lodo":
		if dry_left <= 0.0:
			_evento("seca")
		dry_left = maxf(dry_left, seconds)


## Um momento da luta que não é golpe, aqui e nos convidados: o desenho está em scripts/vfx_golpes/<colosso>.gd, `acontece`.
func _evento(qual: String) -> void:
	VfxGolpes.evento(self, qual)
	if Rede.host():
		Rede.a_todos(&"efeito", ["colosso_evento", global_position, [get_instance_id(), qual]])


## Modelo do Tripo animado por shader (o Carapaçu): a concha é a própria torre do modelo.
func _tripo() -> bool:
	return modelo != null and modelo.has_method("estado")


## Concha rachada e fase 2 no modelo do Tripo (anfitrião e convidados, ver aplicar_rede).
func _visual_estado() -> void:
	if _tripo() and not _virando:
		modelo.estado(maxf(_furia_k, PROVA_ACESO if prova else 0.0), 1.0 if kind == "carapacu" and shell_hp <= 0.0 else 0.0)


## O corpo cresce um pouco, acende e ganha a aura quando a animação da fúria (ou do ato) estoura. Anfitrião: _enfurecer;
## convidado: aplicar_rede.
func _virar_fase() -> void:
	_virando = true
	var g: Dictionary = luta.kit.get("ato" if kind == "silencio" else "furia", {})
	var t := create_tween()
	t.tween_interval(float(g.get("bate", 0.0)) / 30.0 / luta._ritmo_agora())
	t.tween_callback(func() -> void:
		_virando = false
		VfxColossos.aura(self))
	t.tween_property(visual, "scale", Vector3.ONE * 1.1, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_method(func(k: float) -> void:
		_furia_k = k
		_visual_estado(), 0.0, 1.0, 0.5)


## Larga o golpe em curso e começa o que não pode esperar. Só no anfitrião (ou solo).
func _interromper() -> void:
	luta.parar()
	windup_left = 0.0
	parado_left = 0.0
	luta.comecar(interrompe, self, false)
	interrompe = ""


## Convidado no coop: fase e concha vêm do anfitrião em boss_info().
func aplicar_rede(info: Dictionary) -> void:
	variante = String(info.get("variante", ""))
	prova = bool(info.get("prova", false))
	var f := int(info.get("fase", fase))
	var concha := bool(info.get("concha", shell_hp > 0.0))
	var enf_antes := enfurecido()
	fase = f
	if enfurecido() and not enf_antes:
		_virar_fase()
	shell_hp = shell_max if concha else 0.0
	_visual_estado()
	# a ponte sobre o mar: as mesmas pontas; quem entrou no meio da travessia já a encontra de pé
	var pontas: Array = info.get("ponte", [])
	if _ponte != null and (pontas.is_empty() or not (pontas[0] as Vector3).is_equal_approx(_ponte.de)):
		_ponte.desfazer()
		_ponte = null
	if _ponte == null and not pontas.is_empty():
		_conjurar_ponte(pontas[0], pontas[1], pontas[2] if float(pontas[2]) > 1.5 else 0.0)


## Para o salvamento: os fios-âncora (ou Sinos Mudos) que ainda estão de pé.
func foto_ancoras() -> Array:
	return anchors.filter(func(a): return is_instance_valid(a) and a.health > 0.0).map(func(a): return [a.global_position.x, a.global_position.z, a.health, a.tipo])


## Temporada salva no meio da luta: a fase, a concha, as divisões e as âncoras voltam como estavam, sem refazer a
## fúria nem o aviso dela. Salvamento antigo só tem a fase: o resto sai dela e da vida.
var _retomado := false
func retomar(d: Dictionary) -> void:
	_retomado = true  # os fios do Tecelão nascem com atraso (_ready): os salvos valem no lugar deles
	fase = maxi(1, int(d.get("fase", 1)))
	shield = int(d.get("escudo", shield))
	if enfurecido():
		speed *= 1.25
		damage *= 1.2
		attack_interval *= 0.8
		_virar_fase()
	if kind == "carapacu":
		shell_hp = float(d.get("concha", 0.0 if fase > 1 else shell_max))
		if shell_hp <= 0.0 and is_instance_valid(shell):
			shell.queue_free()
		_visual_estado()
	splits_done = int(d.get("divisoes", clampi(int((1.0 - health / maxf(max_health, 1.0)) / 0.25), 0, 3)))
	if not d.has("ancoras"):
		if kind == "tecelao" and fase == 1:
			_retomado = false  # salvamento antigo na primeira fase: os três fios de sempre
		return
	for a in d["ancoras"]:
		_por_ancora(Vector3(float(a[0]), 0, float(a[1])), String(a[3])).health = float(a[2])


func _montar_concha() -> void:
	if _tripo():
		_visual_estado()
		return
	if is_instance_valid(shell):
		shell.queue_free()
	shell = Node3D.new()
	visual.add_child(shell)
	# a concha é uma torre em ruínas coberta de geada: o Carapaçu é o colosso do frio
	var tower := Util.mesh(shell, Util.cyl(1.0, 1.7, 3.2, 8), Color(0.62, 0.68, 0.75), Vector3(0, 3.4, 0.6))
	tower.rotation.x = 0.5
	for i in 4:
		Util.mesh(shell, Util.box(Vector3(0.5, 0.6, 0.5)), Color(0.55, 0.6, 0.68), Vector3(-0.8 + 0.55 * i, 5.0, -0.1))
	# cristais de gelo espetados na concha
	for i in 7:
		var a := TAU * i / 7.0
		var c := Util.mesh(shell, Util.cyl(0.0, 0.22, 1.1, 5), Color(0.7, 0.9, 1.0), Vector3(cos(a) * 1.3, 3.0 + 0.5 * sin(a * 2.0), 0.6 + sin(a) * 1.1), 0.5)
		c.rotation = Vector3(sin(a) * 0.6, 0.0, -cos(a) * 0.6)
	shell.position = Vector3(0, 1.6, 0.4)  # em cima do caranguejo


## O golpe veio pelas costas do colosso?
func pelas_costas(from: Node3D) -> bool:
	if from == null or not is_instance_valid(from):
		return false
	var para_atacante: Vector3 = from.global_position - global_position
	para_atacante.y = 0.0
	if para_atacante.length() < 0.1:
		return false
	var yaw := visual.rotation.y
	var frente := Vector3(-sin(yaw), 0, -cos(yaw))
	return frente.dot(para_atacante.normalized()) < -0.35


func take_hit(amount: float, from: Node3D, el: String = "") -> void:
	if health <= 0.0:
		return
	el = Elementos.do_golpe(from, el)
	if el == "fogo":
		burn(2.0)
	if from != null and from.is_in_group("players") and pelas_costas(from):
		amount *= MULT_PONTO_FRACO
		Fx.float_text(global_position + Vector3(0, 2.0, 0), "Ponto fraco!", Color(1.0, 0.6, 0.2))
	match kind:
		"carapacu":
			if shell_hp > 0.0:
				# a concha é do mesmo elemento: a arma certa quebra mais rápido
				shell_hp -= amount * Elementos.mult(el, elemento)
				amount *= 0.25
				if shell_hp <= 0.0:
					_crack_shell()
		"tecelao":
			if _anchors_alive() > 0:
				_warn("Corte os fios-âncora na borda antes de atacar o Tecelão!")
				Util.flash(body_mesh, base_color)
				return
		"arauto":
			amount *= 2.0 if tuned_left > 0.0 else 0.5
		"eco":
			if eco_carga_left > 0.0 and from != null and from.is_in_group("players") and pelas_costas(from):
				_interromper_eco()
			if exposto_left > 0.0:
				amount *= 2.0
		"silencio":
			if shield > 0:
				_warn("Toque o sino reforjado ({interact} no Sino-Brasa) para romper o Silêncio!")
				return
			if _anchors_alive() > 0:
				amount *= SINO_MUDO_REDUZ
				_warn("Os Sinos Mudos protegem o Silêncio: quebre os sinos negros em volta dele!")
	super.take_hit(amount, from, el)
	if kind == "silencio":
		if health <= 0.0:
			_soltar_sinos_mudos()
		else:
			if fase == 1 and health <= max_health * SILENCIO_ATO2:
				_ato_dois()
			if fase == 2 and health <= max_health * SILENCIO_ATO3:
				_enfurecer()
	elif fase == 1 and health > 0.0 and health <= max_health * FASE2_VIDA:
		_enfurecer()
	if kind == "mae_lodo" and health > 0.0:
		var threshold := max_health * (0.75 - 0.25 * splits_done)
		if splits_done < 3 and health <= threshold:
			splits_done += 1
			if dry_left > 0.0:
				_warn("O fogo secou a Mãe-Lodo: ela não conseguiu se dividir.")
			else:
				divide_falta = true


## Fase 2: o colosso se enfurece e a defesa de cada um volta em parte.
func _enfurecer() -> void:
	fase = 3 if kind == "silencio" else 2
	speed *= 1.25
	damage *= 1.2
	attack_interval *= 0.8
	# cada um se enfurece do seu jeito: é um golpe do kit, com animação, efeito e som próprios
	interrompe = "ato" if kind == "silencio" else "furia"
	_virar_fase()
	var texto := "%s se enfureceu!" % boss_name()
	match kind:
		"carapacu":
			# junta pedras de novo: meia concha para quebrar
			shell_hp = maxf(shell_hp, shell_max * 0.5)
			_montar_concha()
			texto += " Ele juntou uma nova concha de pedra."
		"mae_lodo":
			texto += " Ela espalha lama mais rápido."
		"tecelao":
			if not Rede.cliente():
				_spawn_anchors()
			texto += " Novos fios-âncora prendem o Tecelão. Corte-os de novo!"
		"arauto":
			texto += " O sino dele toca mais vezes."
		"eco":
			texto += " Os pedregulhos caem mais rápido e o rugido vem mais vezes."
		"silencio":
			shield = 2
			chamar_cd = 5.0
			texto = "%s\nO Silêncio se enfureceu e o véu voltou: toque o sino reforjado mais 2 vezes.\nEle chama os Enfumados para perto." % ATOS[3]
			_anunciar(texto)
			return
	# aviso para todos, mesmo quando o golpe veio de um convidado
	var desvio: Callable = main.hud.desvio
	main.hud.desvio = Callable()
	main.hud.toast(texto)
	main.hud.desvio = desvio
	if Rede.host():
		Rede.a_todos(&"aviso", [texto, false, 0.0])


func _warn(text: String) -> void:
	if warn_cd > 0.0:
		return
	warn_cd = 3.0
	main.hud.toast(text)


func _crack_shell() -> void:
	_evento("concha")
	if is_instance_valid(shell):
		shell.queue_free()
	_visual_estado()
	_avisar_todos("A concha do Carapaçu rachou! A carne está exposta.")


## As três bolhas saltam do corpo; cada uma vira um Lodinho onde cai.
func _split(zonas: Array) -> void:
	_avisar_todos("A Mãe-Lodo se dividiu! Use fogo (torres, Martelo-Brasa, sino) para secá-la.")
	for z: PackedFloat32Array in zonas:
		var onde := GolpesColossos.centro(z)
		get_tree().create_timer(z[GolpesColossos.T], false, true).timeout.connect(func() -> void:
			if is_inside_tree() and main != null:
				_da_arena(main._make_enemy("lodinho", Vector3(onde.x, global_position.y + 0.3, onde.z))))


## Quem ele chama na Arena é de lá: não vai atrás da vila e some com ele (exploracao.gd).
func _da_arena(e) -> void:
	if has_meta("arena") and e != null:
		e.is_guard = true
		e.home = home
		e.set_meta("da_arena", get_meta("arena"))


func _spawn_anchors(tipo: String = "") -> void:
	var base_angle := randf() * TAU
	for i in 3:
		var a := base_angle + TAU * i / 3.0
		# os fios ficam presos em volta do ninho de onde ele subiu; os do Tecelão, no caminho dele, entre
		# a saída da região e a beira do platô da vila (ensaio de balanceamento: no ninho, a ~470 m, e
		# depois no centro da região, a ~285 m, quem joga sozinho deixava a vila sem ninguém por tempo demais)
		var centro := global_position
		if kind == "tecelao" and fase == 1 and not has_meta("arena") and rota.size() > 5:
			centro = (rota[4] as Vector3).lerp(rota[5], 0.5)
		var r := 12.0 if not has_meta("arena") else 9.0
		if tipo == "mudo":
			r = 14.5
		_por_ancora(centro + Vector3(cos(a) * r, 0, sin(a) * r), tipo)


func _por_ancora(onde: Vector3, tipo: String) -> Node3D:
	var anchor = AnchorScript.new()
	anchor.tipo = tipo
	main.add_child(anchor)
	if not has_meta("arena"):
		onde.y = main.altura(onde)
	anchor.global_position = onde
	anchors.append(anchor)
	return anchor


func _anchors_alive() -> int:
	var n := 0
	for a in anchors:
		if is_instance_valid(a):
			n += 1
	return n


## Golpe pelas costas durante a carga: o rugido volta para dentro dele.
func _interromper_eco() -> void:
	eco_carga_left = 0.0
	parado_left = 0.0
	exposto_left = 5.0
	stun(8.0)  # colosso fica metade do tempo: 4 s
	_evento("engasga")
	_avisar_todos("O rugido voltou para dentro do Eco-de-Pedra! Ele está tonto e exposto: dano em dobro.")


func _avisar_todos(texto: String) -> void:
	var desvio: Callable = main.hud.desvio
	main.hud.desvio = Callable()
	main.hud.toast(texto)
	main.hud.desvio = desvio
	if Rede.host():
		Rede.a_todos(&"aviso", [texto, false, 0.0])


## Arauto: o sino desafinado inverte os controles de quem está perto.
func _toll() -> void:
	var texto := "O sino desafinado confundiu você! Afine-o no Sino-Brasa ({interact})."
	for p in Util.no_andar(global_position, get_tree().get_nodes_in_group("players")):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < 25.0:
			p.confused_left = 3.0
			if p == main.player:
				main.hud.toast(texto)
			elif p.remoto and Rede.host():
				Rede.aviso.rpc_id(int(p.peer_id), texto, false, 0.0)


## Chamado quando um jogador usa o Sino-Brasa durante a luta.
func bell_action() -> String:
	match kind:
		"arauto":
			tuned_left = 6.0
			stun(4.0)
			_evento("afinado")
			return "Você afinou o sino do Arauto! Ele fica vulnerável por alguns segundos."
		"silencio":
			if shield > 0:
				shield -= 1
				stun(2.0)
				_evento("toque" if shield > 0 else "rompe")
				if shield == 0:
					return "O Silêncio se rompeu! Agora ele pode ser ferido."
				if main.ordem.calar():
					return "O sino segura a voz. Faltam %d silêncios." % shield
				return "O sino ecoa. Faltam %d toques." % shield
			return ""
	return ""


func boss_status() -> String:
	var extra := ""
	match kind:
		"carapacu":
			if shell_hp > 0.0:
				extra = "  ·  concha %d%%" % int(100.0 * shell_hp / shell_max)
		"mae_lodo":
			if dry_left > 0.0:
				extra = "  ·  seca"
		"tecelao":
			var n := _anchors_alive()
			if n > 0:
				extra = "  ·  %d fios-âncora" % n
		"arauto":
			if tuned_left > 0.0:
				extra = "  ·  afinado"
		"eco":
			if eco_carga_left > 0.0:
				extra = "  ·  carregando o rugido"
			elif exposto_left > 0.0:
				extra = "  ·  exposto"
		"silencio":
			extra = "  ·  " + String(ATOS.get(fase, ""))
			if shield > 0:
				extra += "  ·  faltam %d toques do sino" % shield
			var mudos := _anchors_alive()
			if mudos > 0:
				extra += "  ·  %d Sinos Mudos" % mudos
			return "%s  %d / %d%s" % [boss_name(), int(health), int(max_health), extra]
	if enfurecido():
		extra += "  ·  enfurecido"
	return "%s  %d / %d%s" % [boss_name(), int(health), int(max_health), extra]


## Dados do colosso para a barra do topo do HUD (vão também para os convidados no coop).
func boss_info() -> Dictionary:
	var st := boss_status()
	var cab := "%s  %d / %d" % [boss_name(), int(health), int(max_health)]
	var info := {"nome": boss_name(), "kind": kind, "elemento": elemento, "variante": variante, "vida": health, "max": max_health, "fase": fase, "fases": 3 if kind == "silencio" else 2, "concha": shell_hp > 0.0, "extra": st.substr(cab.length())}
	if prova:
		info["prova"] = true
	if _ponte != null:
		info["ponte"] = [_ponte.de, _ponte.ate, _ponte.idade]
	return info


# ---------------------------------------------------------------- O Silêncio (chefe final)

## Onda Muda, lágrimas de sombra, Sinos Mudos e Enfumados chamados. Só no anfitrião (ou solo):
## os convidados recebem os círculos e as quedas por impactos.gd e o ato por boss_info().
func _silencio_process(delta: float) -> void:
	if Rede.cliente():
		return
	if _anchors_alive() > 0:
		health = minf(max_health, health + max_health * SINO_MUDO_CURA * delta)
	if stun_left > 0.0 or health <= 0.0:
		return
	if fase == 3:
		chamar_cd -= delta
		if chamar_cd <= 0.0 and livre():
			chamar_cd = 9.0 if prova else 12.0
			luta.comecar("invocar", self, false)


## Ato 3: um Enfumado sai de cada rasgo que ele abriu no ar.
func _abrir_a_noite(zonas: Array) -> void:
	for z: PackedFloat32Array in zonas:
		var onde := GolpesColossos.centro(z)
		get_tree().create_timer(0.55, false, true).timeout.connect(func() -> void:
			if is_inside_tree() and main != null:
				var pos := Vector3(onde.x, global_position.y + 0.3, onde.z)
				if not has_meta("arena"):
					pos.y = main.altura(pos) + 0.3
				_da_arena(main._make_enemy("enfumado", pos)))


## Ato 2: os Sinos Mudos brotam em volta do Silêncio.
func _ato_dois() -> void:
	fase = 2
	interrompe = "ato"
	if not Rede.cliente():
		_spawn_anchors("mudo")
	_anunciar("%s\nTrês sinos negros calam o Sino-Brasa. Enquanto houver um de pé, o Silêncio quase não sente dor e se refaz.\nQuebre os Sinos Mudos!" % ATOS[2])


## Aviso grande no meio da tela para todos.
func _anunciar(texto: String) -> void:
	main.aviso_para_todos(texto, true)


func _soltar_sinos_mudos() -> void:
	for a in anchors:
		if is_instance_valid(a):
			a.queue_free()
	anchors.clear()
