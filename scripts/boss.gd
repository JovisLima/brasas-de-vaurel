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
## Eco-de-Pedra: pedregulhos, Rugido-Eco (carga) e a janela em que fica exposto.
const ECO_RAIO := 15.5
const ECO_CARGA := 2.6
const ECO_DANO := 28.0
var pedra_cd := 4.0
var eco_cd := 9.0
var eco_carga_left := 0.0
var exposto_left := 0.0
var _anel_eco: MeshInstance3D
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
## Quanto a fúria já acendeu o corpo (0 a 1): sobe na hora em que a animação dela estoura, não no golpe que a provocou.
var _furia_k := 0.0
var _virando := false
var _onda_avisada := false


func boss_name() -> String:
	return Elementos.nome_do_colosso(kind, NAMES[kind], variante)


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
	var facho := Util.mesh(self, Util.cyl(0.8, 1.6, 70.0, 10), Color(1.0, 0.35, 0.2), Vector3(0, 35.0 + 2.2 * s, 0), 1.0)
	# coluna macia que some nas pontas e se mexe como fumaça (scripts/facho.gdshader)
	_facho = ShaderMaterial.new()
	_facho.shader = load("res://scripts/facho.gdshader")
	facho.material_override = _facho
	_cor_do_facho()
	# sem tampas: de cima, o disco do pé aparecia como um corte reto
	(facho.mesh as CylinderMesh).cap_top = false
	(facho.mesh as CylinderMesh).cap_bottom = false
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
				_spawn_anchors.call_deferred()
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
			# círculo do Rugido-Eco: chão escurecido até onde a onda chega e uma borda que pulsa
			_anel_eco = Util.mesh(main, Util.cyl(ECO_RAIO, ECO_RAIO, 0.04, 48), Color(0.1, 0.04, 0.12, 0.45), Vector3.ZERO)
			var ma := _anel_eco.material_override as StandardMaterial3D
			ma.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ma.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			var borda := MeshInstance3D.new()
			var toro := TorusMesh.new()
			toro.inner_radius = ECO_RAIO - 0.3
			toro.outer_radius = ECO_RAIO
			borda.mesh = toro
			borda.material_override = Util.mat(Color(0.85, 0.55, 1.0), 2.5)
			borda.scale = Vector3(1.0, 0.3, 1.0)
			_anel_eco.add_child(borda)
			_anel_eco.visible = false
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
				return  # o manto do Tripo já desfia fumaça; o véu escuro esconderia o modelo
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
	if luta.tem():
		if attack_cd <= 0.0 and livre() and not luta.tentar(false):
			attack_cd = 0.2
		return
	if has_meta("arena") or windup_left > 0.0 or attack_cd > 0.0 or stun_left > 0.0:
		return
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		if Util.flat_dist(p.global_position, global_position) - float(p.hit_radius) < reach + 1.5:
			attack_cd = attack_interval
			windup_left = windup_time
			_telegraph()
			return


# ---------------------------------------------------------------- golpes de perto e arremesso
# O colosso bate sem parar de avançar e nunca repete o mesmo golpe em seguida: soco e varrida (o braço por
# cima da passada), pisão curto (no próprio passo) e, de vez em quando, a pancada em área, com ele plantado
# e um círculo grande que demora a fechar. Todo golpe marca no chão onde vai cair.

## raio do golpe (m; 0 = alcance do colosso + 3), dano nos jogadores (fração do dano do colosso), preparo
## (fração do preparo dele), quanto anda enquanto prepara, clipe e momento do clipe em que acerta.
const GOLPES := {
	"soco": {"raio": 2.4, "dano": 1.1, "preparo": 1.0, "passo": 0.7, "momento": 0.55},
	"varrida": {"raio": 3.6, "dano": 1.0, "preparo": 1.15, "passo": 0.7, "momento": 0.56},
	"pisao": {"raio": 3.4, "dano": 0.85, "preparo": 1.1, "passo": 0.8, "momento": 0.55},
	"area": {"raio": 0.0, "dano": 1.5, "preparo": 1.8, "passo": 0.0, "momento": 0.6},
}
## Quanto o corpo cresceu do centro até a pele: a varrida e o pisão caem isso mais à frente.
const CORPO := 1.4
const AREA_CD := 15.0
## Estes param para o golpe grande deles; entre um e outro batem com menos intervalo, para o dano somado
## continuar o mesmo (medido em tests/colosso_golpes).
const INTERVALO := {"eco": 0.78, "sentinela": 0.75}
## Estes já têm um golpe grande só deles (Rugido-Eco, badalada e Onda Muda).
const AREA_PROPRIA := ["eco", "sentinela", "silencio"]
## Quem atira em quem está longe. O Eco e a Sentinela têm os pedregulhos; o Silêncio, as lágrimas.
const ATIRAM := ["carapacu", "mae_lodo", "tecelao", "arauto"]
const LANCAR_CD := 8.0
const LANCAR_DANO := 0.6
const LANCAR_LONGE := 20.0
var golpe := ""
var _golpe_antes := ""
var _mao := "d"
var _golpe_em := Vector3.ZERO
var _golpe_raio := 0.0
var _area_cd := 7.0
var _lancar_cd := 4.0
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
	return luta.andar() if luta.tem() else super._passo_no_preparo()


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
			main._make_enemy("enfumado", global_position + Vector3(cos(a), 0.3, sin(a)) * 6.0)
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
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead:
			continue
		var d := Util.flat_dist(p.global_position, global_position) - float(p.hit_radius)
		if d < dmin and d >= longe_de:
			dmin = d
			melhor = p
	return melhor


## Sorteia o próximo golpe, sem repetir o último. `atras`: o alvo está nas costas dele (o soco não chega).
func _escolher_golpe(atras: bool) -> String:
	if _area_cd <= 0.0 and not kind in AREA_PROPRIA and elementais == null:
		_area_cd = AREA_CD * (1.0 if fase == 1 else 0.7)
		return "area"
	var pode: Array = ["varrida", "pisao"] if atras else ["soco", "varrida", "pisao"]
	pode.erase(_golpe_antes)
	return pode.pick_random()


## Onde ele vai estar daqui a `tempo`, andando com `passo` (fração da velocidade) até o alvo da rota.
func _onde_vai_estar(passo: float, tempo: float) -> Vector3:
	if not _alive(target):
		return global_position
	var rumo: Vector3 = target.global_position - global_position
	rumo.y = 0.0
	var falta := rumo.length() - reach - float(target.hit_radius)
	return global_position + rumo.normalized() * clampf(speed * passo * tempo, 0.0, maxf(falta, 0.0))


## Quanto o corpo teria de virar para ficar de frente para `para`.
func _giro_ate(para: Vector3) -> float:
	para.y = 0.0
	return wrapf(Util.yaw_for(para.normalized()) - visual.rotation.y, -PI, PI) if para.length() > 0.1 else 0.0


func _telegraph() -> void:
	if _ocupado():
		windup_left = 0.0
		attack_cd = 0.2
		return
	if luta.tem():
		if not luta.tentar(true):
			windup_left = 0.0
			attack_cd = 0.3
		return
	var vitima := _jogador_perto(reach + 1.5)
	var onde := global_position + Vector3.FORWARD.rotated(Vector3.UP, visual.rotation.y) * reach
	if vitima != null:
		onde = vitima.global_position
	elif _alive(target):
		onde = target.ponto_de_ataque(global_position) if "portao" in target and target.portao else target.global_position
	golpe = _escolher_golpe(absf(_giro_ate(onde - _onde_vai_estar(GOLPES["soco"]["passo"], windup_time))) > 1.7)
	_golpe_antes = golpe
	var g: Dictionary = GOLPES[golpe]
	windup_left = windup_time * float(g["preparo"])
	attack_cd = maxf(attack_cd * float(INTERVALO.get(kind, 1.0)), windup_left + 0.6)
	passo_preparo = float(g["passo"])
	_golpe_raio = float(g["raio"]) if float(g["raio"]) > 0.0 else reach + 3.0
	# o golpe cai num lugar marcado, medido de onde ele vai estar na hora da pancada. Se até lá ele passaria
	# de quem quer acertar, encurta o passo
	var braco: float = {"soco": reach + 1.2, "varrida": 1.8 + CORPO, "pisao": 1.4 + CORPO}.get(golpe, 0.0)
	var centro := _onde_vai_estar(passo_preparo, windup_left)
	if vitima != null:
		for k in 4:
			if Util.flat_dist(centro, onde) < braco + _golpe_raio * 0.6:
				break
			passo_preparo = passo_preparo * 0.5 if k < 3 else 0.0
			centro = _onde_vai_estar(passo_preparo, windup_left)
	var para := onde - centro
	para.y = 0.0
	var giro := _giro_ate(para)
	_golpe_em = centro + para.limit_length(braco)
	Combate.brilho_preparo(body_mesh, windup_left, 0.3 if golpe == "area" else 0.16)
	Combate.aviso_colosso(main, _golpe_em, _golpe_raio, windup_left, kind_fx())
	match golpe:
		"soco":
			# bate com o braço do lado de quem apanha; de frente, alterna
			_mao = "e" if giro > 0.35 else "d" if giro < -0.35 else ("e" if _mao == "d" else "d")
			_animar("soco_" + _mao, windup_left, giro, float(g["momento"]))
		"varrida":
			_animar("varrer", windup_left, giro, float(g["momento"]))
		"pisao":
			_animar("pisar", windup_left, giro, float(g["momento"]))
		"area":
			parado_left = windup_left + 0.45
			Fx.play_em("colosso", global_position, 2.0, 0.05, 0.6)
			_animar("atacar", windup_left, 0.0, float(g["momento"]), true)


func _strike() -> void:
	Combate.apagar_preparo(body_mesh)
	if luta.tem():
		luta.bater()
		return
	if golpe == "":
		golpe = "area"
		_golpe_em = global_position
		_golpe_raio = reach + 3.0
	var grande := golpe == "area"
	Fx.play("estrondo", 0.0 if grande else -7.0)
	Fx.shake(0.6 if grande else 0.25)
	_vfx_colosso("varrida" if golpe == "varrida" else "golpe", _golpe_raio, _golpe_em)
	var dano_j := damage * float(GOLPES[golpe]["dano"])
	for p in get_tree().get_nodes_in_group("players"):
		if _alive(p) and Util.flat_dist(p.global_position, _golpe_em) - float(p.hit_radius) < _golpe_raio:
			p.take_damage(dano_j, self)
	# portões, torres e o Sino sentem qualquer golpe igual, em volta dele todo: o cerco não muda com o sorteio
	for n in get_tree().get_nodes_in_group("village"):
		if _alive(n) and not _so_muro(n) and Util.flat_dist(n.global_position, global_position) - float(n.hit_radius) < reach + 2.5:
			n.take_damage(damage, self)
	golpe = ""


## Ninguém ao alcance do braço, mas alguém por perto: arranca um pedaço do elemento dele e atira, andando.
func _atirar_longe(delta: float) -> void:
	if luta.tem() or not kind in ATIRAM or Rede.cliente() or main.impactos == null or elementais != null:
		return
	_lancar_cd -= delta
	if _lancar_cd > 0.0 or windup_left > 0.0 or stun_left > 0.0 or _ocupado() or _jogador_perto(reach + 1.5) != null:
		return
	var p := _jogador_perto(LANCAR_LONGE)
	if p == null:
		return
	_lancar_cd = LANCAR_CD if fase == 1 else LANCAR_CD * 0.7
	attack_cd = maxf(attack_cd, 1.0)
	var para := p.global_position - global_position
	_animar("lancar", 0.8, wrapf(Util.yaw_for(para) - visual.rotation.y, -PI, PI), 0.6)
	main.impactos.cair(p.global_position + p.velocity * 0.6, 2.4, 1.7, "pedra", damage * LANCAR_DANO, 40.0, self, kind_fx())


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
	if luta.tem():
		eco_carga_left = 0.0
		parado_left = 0.0
		Combate.apagar_preparo(body_mesh)
		luta.parar()
		return
	golpe = ""
	if _tripo():
		modelo.parar_golpe()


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
		Fx.smoke(global_position + Vector3(0, 2.0, 0), 3.0)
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
		_ponte.desfazer()
	if is_instance_valid(marco):
		marco.queue_free()
	if is_instance_valid(_anel_eco):
		_anel_eco.queue_free()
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
## Roda no anfitrião e nos convidados (só depende da posição do colosso).
func _ponte_no_mar(delta: float) -> void:
	_ponte_cd -= delta
	if _ponte_cd > 0.0 or main == null or main.relevo == null or main.relevo.ilhas.is_empty():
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
	if relevo.no_mar(global_position):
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
	if not relevo.no_mar(global_position + dir * olhar):
		return
	# acha onde a terra volta (três metros seguidos fora do mar)
	var inicio := global_position + dir * maxf(0.5, olhar - 2.5)
	var t := olhar
	var seco := 0
	while t < 320.0:
		if relevo.no_mar(global_position + dir * t):
			seco = 0
		else:
			seco += 1
			if seco >= 3:
				break
		t += 1.0
	if t >= 320.0:
		return
	var fim := global_position + dir * (t + 2.0)
	inicio.y = main.altura(inicio)
	fim.y = main.altura(fim)
	var base := RelevoScriptBoss.MAR_NIVEL + 0.9
	inicio.y = maxf(inicio.y, base) - PonteMagica.ESPESSURA * 0.5
	fim.y = maxf(fim.y, base) - PonteMagica.ESPESSURA * 0.5
	var p = PonteMagica.new()
	p.de = inicio
	p.ate = fim
	p.cor = Color(KINDS[kind].get("cor", Color(1.0, 0.5, 0.2))).lerp(Color(1.0, 0.55, 0.2), 0.5)
	main.add_child(p)
	_ponte = p


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_ponte_no_mar(delta)
	if health <= 0.0:
		return
	_seguir_rota()
	luta.processar(delta)
	_golpe_no_caminho()
	_area_cd -= delta
	_atirar_longe(delta)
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
				if luta.tem():
					luta.comecar("invocar", self, false)
				else:
					_especial("invocar")
					_pescar()
		"arauto":
			toll_cd -= delta
			if toll_cd <= 0.0 and livre():
				toll_cd = 10.0 if fase == 1 else 6.0
				if luta.tem():
					luta.comecar("toll", self, false)
				else:
					_especial("badalar")
					_toll()
		"eco":
			_eco_process(delta)
		"sentinela":
			_sentinela_process(delta)
		"silencio":
			_silencio_process(delta)


func burn(seconds: float) -> void:
	if kind == "mae_lodo":
		if dry_left <= 0.0:
			Fx.burst(global_position + Vector3(0, 2.0, 0), Color(1.0, 0.6, 0.2), 10, 3.0, 0.15, 0.6)
		dry_left = maxf(dry_left, seconds)


## Modelo do Tripo animado por shader (o Carapaçu): a concha é a própria torre do modelo.
func _tripo() -> bool:
	return modelo != null and modelo.has_method("estado")


## Concha rachada e fase 2 no modelo do Tripo (anfitrião e convidados, ver aplicar_rede).
func _visual_estado() -> void:
	if _tripo() and not _virando:
		modelo.estado(_furia_k, 1.0 if kind == "carapacu" and shell_hp <= 0.0 else 0.0)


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
	var f := int(info.get("fase", fase))
	var concha := bool(info.get("concha", shell_hp > 0.0))
	var rachou := kind == "carapacu" and shell_hp > 0.0 and not concha
	var enf_antes := enfurecido()
	fase = f
	if enfurecido() and not enf_antes:
		_virar_fase()
	shell_hp = shell_max if concha else 0.0
	if rachou:
		VfxColossos.concha(main, global_position, kind_fx())
	_visual_estado()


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
				_warn("Toque o sino reforjado (F no Sino-Brasa) para romper o Silêncio!")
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
	Fx.play("estrondo")
	Fx.shake(0.5)
	VfxColossos.concha(main, global_position, kind_fx())
	if is_instance_valid(shell):
		shell.queue_free()
	_visual_estado()
	main.hud.toast("A concha do Carapaçu rachou! A carne está exposta.")


## As três bolhas saltam do corpo; cada uma vira um Lodinho onde cai.
func _split(zonas: Array) -> void:
	main.hud.toast("A Mãe-Lodo se dividiu! Use fogo (torres, Martelo-Brasa, sino) para secá-la.")
	for z: PackedFloat32Array in zonas:
		var onde := GolpesColossos.centro(z)
		get_tree().create_timer(z[GolpesColossos.T], false, true).timeout.connect(func() -> void:
			if is_inside_tree() and main != null:
				main._make_enemy("lodinho", Vector3(onde.x, global_position.y + 0.3, onde.z)))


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
		var anchor = AnchorScript.new()
		anchor.tipo = tipo
		main.add_child(anchor)
		var ap := centro + Vector3(cos(a) * r, 0, sin(a) * r)
		if not has_meta("arena"):
			ap.y = main.altura(ap)
		anchor.global_position = ap
		anchors.append(anchor)


func _anchors_alive() -> int:
	var n := 0
	for a in anchors:
		if is_instance_valid(a):
			n += 1
	return n


## Eco-de-Pedra: pedregulhos em quem está por perto e o Rugido-Eco.
func _eco_process(delta: float) -> void:
	exposto_left -= delta
	if luta.tem():
		eco_carga_left = windup_left if luta.golpe == "rugido" else 0.0
		return
	if is_instance_valid(_anel_eco):
		_anel_eco.visible = eco_carga_left > 0.0
		if _anel_eco.visible:
			_anel_eco.global_position = global_position + Vector3(0, 0.08, 0)
			# fica todo do tamanho da onda e pisca mais rápido perto do fim da carga
			var k := 1.0 - eco_carga_left / ECO_CARGA
			_anel_eco.get_child(0).visible = fmod(k * k * 12.0, 1.0) < 0.6
	if Rede.cliente():
		eco_carga_left -= delta
		return
	if eco_carga_left > 0.0:
		eco_carga_left -= delta
		if eco_carga_left <= 0.0:
			_rugido_eco()
		return
	if stun_left > 0.0 or windup_left > 0.0:
		return  # termina o golpe antes de começar outro
	pedra_cd -= delta
	if pedra_cd <= 0.0:
		pedra_cd = 6.0 if fase == 1 else 3.8
		_arremessar()
	eco_cd -= delta
	if eco_cd <= 0.0 and _alguem_perto(ECO_RAIO + 6.0):
		eco_cd = 14.0 if fase == 1 else 10.0
		eco_carga_left = ECO_CARGA
		parado_left = ECO_CARGA + 0.4
		_animar("rugido", ECO_CARGA, 0.0, 0.83, true)  # o rugido da animação sai aos 83%
		Fx.play_em("colosso", global_position, 2.0, 0.05, 0.6)
		if main.impactos != null:
			main.impactos.efeito("eco_carga", global_position, [])
		_avisar_todos("O Eco-de-Pedra puxa o ar para o Rugido-Eco! Golpeie as costas dele para interromper, ou saia do círculo.")


## Sentinela do Sino Velho: arremessa pedras e, de tempos em tempos, bate o badalo no chão; um
## círculo avisa antes, e quem ficar dentro quando ele bater leva dano e é jogado longe.
const BADALADA_RAIO := 10.5
func _sentinela_process(delta: float) -> void:
	if Rede.cliente() or stun_left > 0.0 or windup_left > 0.0 or _ocupado():
		return
	pedra_cd -= delta
	if pedra_cd <= 0.0:
		pedra_cd = 7.0 if fase == 1 else 4.5
		_arremessar()
	toll_cd -= delta
	if toll_cd <= 0.0 and _alguem_perto(BADALADA_RAIO + 4.0):
		toll_cd = 10.0 if fase == 1 else 6.5
		# círculo de preparo na cor da Sentinela, fechando até a badalada (também nos convidados)
		Combate.aviso_colosso(main, global_position, BADALADA_RAIO, 1.3, kind_fx())
		Fx.play_em("sino", global_position, 0.0, 0.05, 0.7)
		parado_left = 1.7
		_animar("badalar", 1.3, 0.0, 0.72, true)  # os punhos batem no chão aos 72% da animação
		_avisar_todos("A Sentinela ergue o badalo: saia do círculo!")
		var centro := global_position
		get_tree().create_timer(1.3).timeout.connect(func():
			if not is_instance_valid(self) or health <= 0.0:
				return
			Fx.play_em("estrondo", centro, 4.0)
			Fx.shake(0.5)
			_vfx_colosso("badalada", BADALADA_RAIO, centro)
			for p in get_tree().get_nodes_in_group("players"):
				if not p.dead and Util.flat_dist(p.global_position, centro) < BADALADA_RAIO:
					p.take_damage(26.0 * (1.25 if fase == 2 else 1.0), self))


func _alguem_perto(raio: float) -> bool:
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < raio:
			return true
	return false


## Um pedregulho em cada jogador por perto (até 30 m), com o círculo no chão antes de cair.
func _arremessar() -> void:
	if main.impactos == null or elementais != null:
		return
	var n := 0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or Util.flat_dist(p.global_position, global_position) > 30.0:
			continue
		var mira: Vector3 = p.global_position + p.velocity * 0.6
		main.impactos.cair(mira, 2.8, 1.6, "pedra", 30.0 * (1.2 if fase == 2 else 1.0), 60.0, self)
		n += 1
	if n > 0:
		# arranca a pedra e atira sem parar de andar
		_animar("lancar", 0.8, 0.0, 0.6)


## Animação especial do colosso (invocar, dividir, badalar), por cima da passada, aqui e nos convidados.
func _especial(nome: String) -> void:
	_animar(nome, 1.1, 0.0, 0.6)


## A onda do Rugido-Eco: fere e atrasa todo mundo dentro do círculo.
func _rugido_eco() -> void:
	Fx.play_em("estrondo", global_position, 4.0)
	Fx.shake(0.6)
	# onda de som, poeira e rachadura (vfx_colossos.gd); o convidado recebe pelo Rede.efeito ("colosso")
	_vfx_colosso("rugido", ECO_RAIO)
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < ECO_RAIO:
			p.take_damage(ECO_DANO * (1.25 if fase == 2 else 1.0), self)
			p.slow_left = maxf(p.slow_left, 2.5)


## Golpe pelas costas durante a carga: o rugido volta para dentro dele.
func _interromper_eco() -> void:
	eco_carga_left = 0.0
	parado_left = 0.0
	exposto_left = 5.0
	stun(8.0)  # colosso fica metade do tempo: 4 s
	Fx.burst(global_position + Vector3(0, 3.0, 0), Color(1.0, 0.6, 0.25), 24, 6.0, 0.15, 0.7)
	Fx.play_em("estrondo", global_position, 0.0, 0.05, 1.4)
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
	if not luta.tem():
		Fx.play("sino", 4.0, 0.3)
		_vfx_colosso("badalo", 20.0)
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead and Util.flat_dist(p.global_position, global_position) < 25.0:
			p.confused_left = 3.0
	main.hud.toast("O sino desafinado confundiu você! Afine-o no Sino-Brasa (F).")


## Chamado quando um jogador usa o Sino-Brasa durante a luta.
func bell_action() -> String:
	match kind:
		"arauto":
			tuned_left = 6.0
			stun(4.0)
			return "Você afinou o sino do Arauto! Ele fica vulnerável por alguns segundos."
		"silencio":
			if shield > 0:
				shield -= 1
				stun(2.0)
				Util.ring(main, global_position, Color(1.0, 0.8, 0.4), 6.0)
				if shield == 0:
					return "O Silêncio se rompeu! Agora ele pode ser ferido."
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
	return {"nome": boss_name(), "kind": kind, "elemento": elemento, "variante": variante, "vida": health, "max": max_health, "fase": fase, "fases": 3 if kind == "silencio" else 2, "concha": shell_hp > 0.0, "extra": st.substr(cab.length())}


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
			chamar_cd = 12.0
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
				main._make_enemy("enfumado", pos))


## Ato 2: os Sinos Mudos brotam em volta do Silêncio.
func _ato_dois() -> void:
	fase = 2
	interrompe = "ato"
	if not Rede.cliente():
		_spawn_anchors("mudo")
	_anunciar("%s\nTrês sinos negros calam o Sino-Brasa. Enquanto houver um de pé, o Silêncio quase não sente dor e se refaz.\nQuebre os Sinos Mudos!" % ATOS[2])


## Aviso grande no meio da tela para todos.
func _anunciar(texto: String) -> void:
	main.hud.show_message(texto, 6.0)
	if Rede.host():
		Rede.a_todos(&"aviso", [texto, true, 6.0])


func _soltar_sinos_mudos() -> void:
	for a in anchors:
		if is_instance_valid(a):
			a.queue_free()
	anchors.clear()
